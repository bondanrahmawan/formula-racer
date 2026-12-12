extends SceneTree

const Profile := preload("res://src/data/driver_profile.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func result(index: int, circuit: String, finish: Variant) -> Dictionary:
	return {
		"id":"%032x" % index, "sequence":index, "started_at":100.0, "timestamp":200.0+index,
		"mode":"quick_race", "round":null, "circuit":circuit, "team":0,
		"power_unit":"standard", "difficulty":0, "field_size":6, "grid_position":5,
		"scheduled_laps":1, "completed_laps":1, "weather":0, "wet_start":false, "wet_end":false,
		"finish_position":finish, "retirement":"engine" if finish==null else "",
		"raw_finish_seconds":null if finish==null else 90.0, "penalty_seconds":0.0, "pit_stops":0,
		"lap_times":PackedFloat32Array([89.0]), "lap_valid":[true]
	}

func run() -> void:
	var profile := Profile.new()
	profile.file = "user://player_race_history_%d.cfg" % OS.get_process_id()
	var cfg := ConfigFile.new()
	cfg.set_value("monza","last_race","Old Quick Race text")
	cfg.set_value("championship","history",[[{"finish":1}]])
	cfg.save(profile.file)
	profile.load_driver()
	check(profile.player_race_history.is_empty() and profile.player_race_totals.recorded==0
		and profile.player_circuit_totals.is_empty() and profile.last_race=="Old Quick Race text",
		"a legacy profile loads with empty stats and keeps its existing summary")

	var oldest := result(1,"monza",1)
	profile.commit_player_race(oldest)
	profile.commit_player_race(result(2,"spa",null))
	for i in range(3,24):
		profile.commit_player_race(result(i,"spa",3 if i==3 else 5))
	check(profile.player_race_history.size()==20 and profile.last_player_race.id==result(23,"spa",5).id
		and profile.player_race_history[-1].id==result(4,"spa",5).id,"only the latest 20 results are retained in newest-first order")
	var overall := {"recorded":23,"wins":1,"podiums":2,"dnf":1,"best_finish":1}
	var spa := {"recorded":22,"wins":0,"podiums":1,"dnf":1,"best_finish":3}
	check(profile.player_race_totals==overall and profile.player_circuit_totals.spa==spa
		and profile.player_circuit_totals.monza.best_finish==1,"lifetime and per-circuit totals retain all classified events")
	profile.save_driver()
	profile.save_driver()
	var loaded := Profile.new()
	loaded.file = profile.file
	loaded.load_driver()
	loaded.commit_player_race(oldest)
	loaded.commit_player_race(profile.last_player_race)
	check(loaded.player_race_history==profile.player_race_history and loaded.player_race_totals==overall
		and loaded.player_circuit_totals==profile.player_circuit_totals,
		"history and counters survive reload and reject retries even after the original record ages out")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile.file))
	loaded.load_driver()
	check(loaded.player_race_history==profile.player_race_history and loaded.player_race_totals==overall,
		"the backup restores history, counters, and the committed sequence together")

	cfg.clear()
	var bad_laps := result(24,"spa",1)
	bad_laps.lap_valid = ["true"]
	var bad_time := result(25,"spa",1)
	bad_time.raw_finish_seconds = -1.0
	cfg.set_value("player_races","history",[bad_laps,bad_time,"broken",profile.last_player_race,profile.last_player_race])
	cfg.set_value("player_races","totals",{"recorded":-1})
	cfg.set_value("player_races","circuits",{"spa":spa,"unknown":overall})
	cfg.save(profile.file)
	loaded.load_driver()
	check(loaded.player_race_history==[profile.last_player_race]
		and loaded.player_race_totals==Profile.empty_player_race_totals() and loaded.player_circuit_totals=={"spa":spa},
		"malformed or duplicate rows are skipped and valid saved counters load without reconstructing missing stats")
	for suffix in ["",".bak",".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile.file+suffix))
	quit(1 if failures else 0)
