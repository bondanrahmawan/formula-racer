extends SceneTree

# Hold the first driver write while two record laps are queued. The timeout is only
# a deadlock guard. Success requires the main thread to release the writer itself.
const Profile := preload("res://src/data/driver_profile.gd")
const Telemetry := preload("res://src/race/telemetry.gd")
const HYBRID := "monza"+Profile.HYBRID_RECORDS
var failures := 0
var scratch := ""

class GatedProfile extends Profile:
	var started := Semaphore.new()
	var release := Semaphore.new()
	var timed_out := false
	var first := true

	func _write_save(request: Dictionary) -> bool:
		if first:
			first = false
			started.post()
			var deadline := Time.get_ticks_msec()+10000
			while not release.try_wait():
				if Time.get_ticks_msec()>deadline:
					timed_out = true
					break
				OS.delay_msec(1)
		return super._write_save(request)

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func reload_profile(path: String) -> Profile:
	var loaded := Profile.new()
	loaded.file = path
	loaded.load_driver()
	return loaded

func lap(seed_value: int) -> Dictionary:
	var data := Telemetry.empty()
	for i in range(Telemetry.ALL_CHANNELS.size()):
		var values := PackedFloat32Array()
		values.resize(2048)
		values.fill(seed_value*32+i)
		values[0] = -values[1]
		data[Telemetry.ALL_CHANNELS[i]] = values
	return data

func fill(profile: Profile) -> void:
	profile.driver_name = "Queued"
	profile.season_round = 2
	profile.running_round = 2
	profile.season_points[0] = 10
	profile.season_places[0][0] = 1
	profile.running_details = {"start":1,"stops":1,"penalty":0.0,"player_result":{"sequence":7}}
	profile.championship_history = [[{"circuit":"monza","round":1,"team":0,"leader":0,
		"start":1,"finish":1,"stops":0,"points":10,"total":10,"previous":-1,
		"penalty":0.0,"podium":[0,1,2]}]]
	profile.school_best.monza = [1.0,2.0,3.0]
	profile.setups.monza = Profile.CarSetup.make(3)
	var index := 0
	for course: String in Profile.CIRCUITS:
		for id: String in [course,course+Profile.HYBRID_RECORDS]:
			index += 1
			profile.best_laps[id] = 80.0+index
			var trace := PackedFloat32Array()
			trace.resize(2048)
			for i in range(trace.size()): trace[i] = i*0.03125
			trace[-1] = profile.best_laps[id]
			profile.best_traces[id] = trace
			profile.best_telemetry[id] = lap(index)
	profile.options.hybrid = true
	profile.options.radio_frequency = 2

func queued_records() -> void:
	var profile := GatedProfile.new()
	profile.file = scratch.path_join("queued.cfg")
	profile.save_driver_async()
	var deadline := Time.get_ticks_msec()+10000
	while not profile.started.try_wait():
		if Time.get_ticks_msec()>deadline:
			check(false,"first write reached the gate")
			profile.release.post()
			profile.flush_io()
			return
		OS.delay_msec(1)
	fill(profile)
	profile.options.hybrid = false
	var classic := lap(1)
	var started := Time.get_ticks_usec()
	var first := profile.save_personal_best_async(classic)
	var classic_us := Time.get_ticks_usec()-started
	classic.speed[0] = 99999.0
	profile.options.hybrid = true
	var hybrid := lap(2)
	started = Time.get_ticks_usec()
	var second := profile.save_personal_best_async(hybrid)
	var hybrid_us := Time.get_ticks_usec()-started
	print("Filled profile enqueue (us) classic=",classic_us," hybrid=",hybrid_us)
	check(first>0 and second>first and profile.driver_save_pending and profile.telemetry_save_pending,
		"both laps enqueue while the first write is blocked")
	profile.driver_name = "Later"
	profile.options.hybrid = false
	profile.options.radio_frequency = 0
	profile.season_places[0][0] = 42
	profile.season_points[0] = 42
	profile.running_details.player_result.sequence = 42
	profile.championship_history[0][0].podium.reverse()
	profile.school_best.monza[1] = 42.0
	profile.setups.monza.wing = 9
	for channel: String in Telemetry.ALL_CHANNELS: hybrid[channel][0] = 99999.0
	for id: String in profile.best_laps:
		profile.best_laps[id] = 999.0
		profile.best_traces[id][10] = 999.0
		for channel: String in Telemetry.ALL_CHANNELS:
			profile.best_telemetry[id][channel][0] = 99999.0
	profile.release.post()
	profile.flush_io()
	check(not profile.timed_out and not profile.save_error and not profile.driver_save_pending and not profile.telemetry_save_pending,
		"flush completes both saves without waiting for the deadlock guard")
	var loaded := reload_profile(profile.file)
	var expected := Profile.new()
	fill(expected)
	check(loaded.driver_name==expected.driver_name and loaded.options==expected.options and loaded.school_best==expected.school_best and loaded.setups==expected.setups,
		"settings and circuit overrides reflect enqueue time")
	check(loaded.season_points==expected.season_points and loaded.season_places==expected.season_places and loaded.championship_history==expected.championship_history and loaded.running_details==expected.running_details,
		"nested championship history and unfinished round survive immediate exit")
	check(loaded.best_laps==expected.best_laps and loaded.best_traces==expected.best_traces,
		"every classic and hybrid lap time and ghost trace reloads intact")
	check(loaded.best_telemetry==expected.best_telemetry,"all telemetry samples match on every circuit and power unit")
	var ids := loaded._telemetry_laps
	check(ids.has("monza") and ids.has(HYBRID) and ids.monza!=ids[HYBRID],"power units have independent lap identifiers")
	loaded.best = 74.0
	loaded.save_personal_best_async({})
	loaded.flush_io()
	var updated := reload_profile(profile.file)
	check(not loaded.save_error and updated.best==74.0 and not updated.best_telemetry.has(HYBRID) and updated.best_telemetry.get("monza")==expected.best_telemetry.monza,
		"new record without telemetry suppresses only the stale hybrid lap")

func legacy_record() -> void:
	var profile := Profile.new()
	profile.file = scratch.path_join("legacy.cfg")
	var cfg := ConfigFile.new()
	cfg.set_value("monza","best",90.0)
	check(cfg.save(profile.file)==OK,"create a driver file without lap IDs or footer")
	var data := lap(3)
	for channel: String in Telemetry.ALL_CHANNELS:
		if not Telemetry.CHANNELS.has(channel): data.erase(channel)
	var out := FileAccess.open(profile.telemetry_file(),FileAccess.WRITE)
	out.store_var({"monza":data})
	out.close()
	profile.load_driver()
	check(profile.options.radio_frequency==1,"legacy driver files default to Balanced radio frequency")
	profile.options.hybrid = true
	profile.best = 80.0
	profile.save_personal_best_async(lap(4))
	profile.flush_io()
	var loaded := reload_profile(profile.file)
	check(not profile.save_error and loaded.best_laps.get("monza")==90.0 and loaded.best_telemetry.get("monza")==data and loaded.best_telemetry.get(HYBRID)==lap(4),
		"legacy untagged channels survive saving a new hybrid record")

func run() -> void:
	scratch = "user://personal_best_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var path := ProjectSettings.globalize_path(scratch)
	if DirAccess.make_dir_absolute(path)!=OK:
		push_error("Could not make isolated test directory")
		quit(1)
		return
	queued_records()
	legacy_record()
	for name in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	check(DirAccess.remove_absolute(path)==OK,"remove isolated test files")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
