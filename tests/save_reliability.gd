extends SceneTree

# All paths live in a new per-process directory under user://; no player data is touched.
const Profile := preload("res://src/data/driver_profile.gd")
const Telemetry := preload("res://src/race/telemetry.gd")
var failures := 0
var scratch := ""

class DelayedProfile extends Profile:
	var started := Semaphore.new()
	var release := Semaphore.new()
	var delayed := false
	func _write_save(request: Dictionary) -> bool:
		if not delayed:
			delayed = true
			started.post()
			release.wait()
		return super._write_save(request)

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func fresh_profile(name: String) -> Profile:
	var profile := Profile.new()
	profile.file = scratch.path_join(name+".cfg")
	return profile

func lap(value: float) -> Dictionary:
	var data := Telemetry.empty()
	for channel: String in Telemetry.ALL_CHANNELS:
		var samples := PackedFloat32Array()
		samples.resize(20)
		samples.fill(value)
		data[channel] = samples
	return data

func run() -> void:
	scratch = "user://save_reliability_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var made := DirAccess.make_dir_absolute(ProjectSettings.globalize_path(scratch))
	check(made==OK,"create isolated scratch directory")
	if made!=OK:
		quit(1)
		return
	failure_and_retry()
	ordered_saves()
	legacy_recovery()
	corrupt_recovery()
	uncommitted_stage()
	mismatched_laps()
	grouped_failure_and_retry()
	retry_after_newer_no_telemetry_lap()
	cleanup()
	quit(1 if failures else 0)

func failure_and_retry() -> void:
	var profile := fresh_profile("missing/driver")
	profile.driver_name = "Retry"
	profile.best_telemetry = {"monza":lap(3.0)}
	profile.save_driver_async()
	profile.save_telemetry_async()
	profile.flush_io()
	check(profile.save_error and not FileAccess.file_exists(profile.file),"failed asynchronous driver write reports failure after flush")
	check(profile.driver_save_error and profile.telemetry_save_error,"driver and telemetry failures are tracked separately")
	check(profile.driver_name=="Retry" and profile.best_telemetry.monza.speed[0]==3.0,"failed writes retain the in-memory data for retry")
	check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(scratch.path_join("missing")))==OK,"create missing target directory for retry")
	profile.save_driver_async()
	profile.flush_io()
	check(not profile.driver_save_error and profile.telemetry_save_error and profile.save_error,"driver success does not hide an outstanding telemetry failure")
	profile.retry_failed_io()
	profile.flush_io()
	var loaded := fresh_profile("missing/driver")
	loaded.load_driver()
	check(not profile.save_error and not profile.telemetry_save_error and loaded.driver_name=="Retry","retry clears failures and reloads the saved profile")
	check(loaded.best_telemetry.get("monza",{}).get("speed",PackedFloat32Array())==lap(3.0).speed,"retry reloads telemetry")

func ordered_saves() -> void:
	var profile := DelayedProfile.new()
	profile.file = scratch.path_join("ordered.cfg")
	var completions: Array = []
	profile.save_completed.connect(func(generation: int, kind: String, ok: bool): completions.append([generation,kind,ok]))
	var issued: Array = []
	var first_started := false
	for i in range(1,4):
		profile.driver_name = "Generation%d" % i
		profile.season_round = i
		profile.best_telemetry = {"monza":lap(float(i))}
		issued.append(profile.save_driver_async())
		if i==1:
			for attempt in range(1000):
				if profile.started.try_wait():
					first_started = true
					break
				OS.delay_msec(1)
		issued.append(profile.save_telemetry_async())
	check(first_started,"first generation is held while later saves are queued")
	profile.release.post()
	profile.flush_io()
	check(completions.size()==6 and completions.map(func(row): return row[0])==issued and completions.all(func(row): return row[2]),"flush delivers successful completions in request order")
	var loaded := fresh_profile("ordered")
	loaded.load_driver()
	check(loaded.driver_name=="Generation3" and loaded.season_round==3,"flush commits the newest queued driver generation")
	check(loaded.best_telemetry.get("monza",{}).get("speed",PackedFloat32Array())==lap(3.0).speed,"flush commits the newest queued telemetry generation")
	var backup := ConfigFile.new()
	check(backup.load(profile.file+".bak")==OK and backup.get_value("driver","name","")=="Generation2","driver backup retains the preceding queued generation")
	var telemetry_backup := FileAccess.open(profile.telemetry_file()+".bak",FileAccess.READ)
	var prior: Variant = telemetry_backup.get_var() if telemetry_backup!=null else null
	check(prior is Dictionary and prior.get("monza",{}).get("speed",PackedFloat32Array())==lap(2.0).speed,"telemetry backup retains the preceding queued generation")

func legacy_recovery() -> void:
	var profile := fresh_profile("legacy")
	var cfg := ConfigFile.new()
	cfg.set_value("driver","name","Legacy")
	cfg.set_value("monza","last_race","Old result")
	check(cfg.save(profile.file+".bak")==OK,"create legacy backup fixture")
	var stage := FileAccess.open(profile.file+".new",FileAccess.WRITE)
	stage.store_string("[truncated")
	stage.close()
	profile.load_driver()
	check(profile.driver_name=="Legacy" and profile.last_race=="Old result","legacy backup survives an incomplete staged replacement")
	var empty := FileAccess.open(profile.file,FileAccess.WRITE)
	empty.close()
	var empty_loaded := fresh_profile("legacy")
	empty_loaded.load_driver()
	check(empty_loaded.driver_name=="Legacy" and empty_loaded.last_race=="Old result","an empty primary does not hide a valid legacy backup")
	profile.driver_name = "New"
	profile.save_driver()
	var loaded := fresh_profile("legacy")
	loaded.load_driver()
	check(loaded.driver_name=="New" and loaded.last_race=="Old result","saving after legacy recovery preserves existing data")

func corrupt_recovery() -> void:
	var profile := fresh_profile("corrupt")
	profile.driver_name = "Old"
	profile.best_telemetry = {"monza":lap(4.0)}
	profile.save_driver()
	profile.save_telemetry()
	profile.driver_name = "New"
	profile.best_telemetry = {"monza":lap(5.0)}
	profile.save_driver()
	profile.save_telemetry()
	var complete := FileAccess.get_file_as_bytes(profile.file)
	var driver := FileAccess.open(profile.file,FileAccess.WRITE)
	driver.store_buffer(complete.slice(0,complete.size()-Profile.DRIVER_FOOTER.to_utf8_buffer().size()))
	driver.close()
	var telemetry := FileAccess.open(profile.telemetry_file(),FileAccess.WRITE)
	telemetry.store_8(255)
	telemetry.close()
	var loaded := fresh_profile("corrupt")
	loaded.load_driver()
	check(loaded.driver_name=="Old","a truncated driver primary recovers the previous verified generation")
	check(loaded.best_telemetry.get("monza",{}).get("speed",PackedFloat32Array())==lap(4.0).speed,"a truncated telemetry primary recovers the previous verified generation")

func uncommitted_stage() -> void:
	var profile := fresh_profile("staged")
	profile.driver_name = "Committed"
	profile.best_telemetry = {"monza":lap(6.0)}
	profile.save_driver()
	profile.save_telemetry()
	var stage := ConfigFile.new()
	stage.set_value("driver","name","Uncommitted")
	stage.save(profile.file+".new")
	var telemetry_stage := FileAccess.open(profile.telemetry_file()+".new",FileAccess.WRITE)
	telemetry_stage.store_var({"monza":lap(7.0)})
	telemetry_stage.close()
	var loaded := fresh_profile("staged")
	loaded.load_driver()
	check(loaded.driver_name=="Committed","a staged driver generation is not promoted before commit")
	check(loaded.best_telemetry.get("monza",{}).get("speed",PackedFloat32Array())==lap(6.0).speed,"staged telemetry is not promoted before commit")

func mismatched_laps() -> void:
	var profile := fresh_profile("laps")
	profile.circuit = "monza"
	profile.best = 90.0
	profile.save_personal_best_async(lap(10.0))
	profile.circuit = "spa"
	profile.best = 95.0
	profile.save_personal_best_async(lap(20.0))
	profile.flush_io()
	var old_telemetry := FileAccess.get_file_as_bytes(profile.telemetry_file())
	profile.circuit = "monza"
	profile.best = 80.0
	profile.save_personal_best_async(lap(30.0))
	profile.flush_io()
	# Simulate a restart with the new profile but the previous telemetry generation.
	var target := FileAccess.open(profile.telemetry_file(),FileAccess.WRITE)
	target.store_buffer(old_telemetry)
	target.close()
	var loaded := fresh_profile("laps")
	loaded.load_driver()
	check(loaded.best_laps.get("monza")==80.0 and not loaded.best_telemetry.has("monza"),"telemetry from a different personal-best lap is not attached to the new time")
	check(loaded.best_telemetry.get("spa",{}).get("speed",PackedFloat32Array())==lap(20.0).speed,"a mismatched lap does not discard unrelated telemetry")

func grouped_failure_and_retry() -> void:
	var profile := fresh_profile("grouped_failure")
	profile.best = 90.0
	profile.save_personal_best_async(lap(11.0))
	profile.flush_io()
	var previous := FileAccess.get_file_as_bytes(profile.telemetry_file())
	var blocked := ProjectSettings.globalize_path(profile.file+".new")
	check(DirAccess.make_dir_absolute(blocked)==OK,"create a directory blocking only the driver stage")
	profile.best = 80.0
	profile.save_personal_best_async(lap(12.0))
	profile.flush_io()
	check(profile.driver_save_error and profile.telemetry_save_error,"a failed grouped driver save also reports the dependent telemetry failure")
	check(FileAccess.get_file_as_bytes(profile.telemetry_file())==previous,"dependent telemetry cannot replace the last committed lap when the driver save fails")
	check(DirAccess.remove_absolute(blocked)==OK,"remove the driver stage obstruction")
	profile.retry_failed_io()
	profile.flush_io()
	var loaded := fresh_profile("grouped_failure")
	loaded.load_driver()
	check(not profile.save_error and loaded.best==80.0 and loaded.best_telemetry.get("monza",{}).get("speed",PackedFloat32Array())==lap(12.0).speed,"retry commits and reloads the matching personal-best pair")

func retry_after_newer_no_telemetry_lap() -> void:
	var profile := fresh_profile("newer_no_telemetry")
	profile.best = 90.0
	profile.save_personal_best_async(lap(13.0))
	profile.flush_io()
	var blocked := ProjectSettings.globalize_path(profile.telemetry_file()+".new")
	check(DirAccess.make_dir_absolute(blocked)==OK,"create a directory blocking telemetry staging")
	profile.best = 85.0
	profile.save_personal_best_async(lap(14.0))
	profile.flush_io()
	check(profile.telemetry_save_error,"telemetry replacement failure is retained for retry")
	profile.best = 80.0
	profile.save_personal_best_async({})
	profile.flush_io()
	check(DirAccess.remove_absolute(blocked)==OK,"remove the telemetry stage obstruction")
	profile.retry_failed_io()
	profile.flush_io()
	var loaded := fresh_profile("newer_no_telemetry")
	loaded.load_driver()
	check(not profile.save_error and loaded.best==80.0 and not loaded.best_telemetry.has("monza"),"retry after a newer lap without telemetry never restores the stale lap")

func cleanup() -> void:
	# Only enumerate the newly created scratch directory and its one known child.
	for folder in [scratch.path_join("missing"),scratch]:
		var dir := DirAccess.open(folder)
		if dir==null: continue
		for name in dir.get_files():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(name)))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
