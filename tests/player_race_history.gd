extends SceneTree

const Profile := preload("res://src/data/driver_profile.gd")
const Stats := preload("res://src/data/player_race_stats.gd")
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
	var rates := Stats.lifetime(profile.player_race_totals)
	var spa_rates := Stats.lifetime(profile.player_circuit_totals.spa)
	check(is_equal_approx(rates.win_pct,100.0/23) and is_equal_approx(rates.podium_pct,200.0/23)
		and is_equal_approx(rates.dnf_pct,100.0/23) and is_equal_approx(rates.finish_pct,2200.0/23)
		and is_equal_approx(spa_rates.podium_pct,100.0/22)
		and Stats.recent(profile.player_race_history,"monza").samples==0,
		"lifetime rates use saved totals even after qualifying results leave the recent window")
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
	check_recent_stats()
	check_race_lengths()
	check_individual_stats()
	quit(1 if failures else 0)


func check_recent_stats() -> void:
	var win := result(3,"monza",1)
	win.merge({"grid_position":4,"pit_stops":1,"penalty_seconds":2.5,"wet_end":true},true)
	var dnf := result(2,"monza",null)
	dnf.merge({"grid_position":2,"pit_stops":2,"penalty_seconds":1.5,"team":1,"wet_start":true},true)
	var loss := result(1,"spa",6)
	loss.merge({"grid_position":1,"difficulty":2,"power_unit":"hybrid"},true)
	var history: Array[Dictionary] = [win,dnf,loss]
	var before := history.duplicate(true)
	var recent := Stats.recent(history)
	check(recent.samples==3 and recent.classified==2 and is_equal_approx(recent.mean_grid,7.0/3)
		and recent.mean_finish==3.5 and recent.net_positions_gained==-2 and recent.mean_stops==1.0
		and recent.total_penalty_seconds==4.0,"recent averages, gains, and penalties use the applicable races")
	check(recent.form[0].id==win.id and recent.form[1].positions_gained==null
		and recent.form[2].positions_gained==-5 and history==before,"recent form preserves newest-first order without mutating rows")
	var filtered := Stats.recent(history,"monza")
	var groups: Dictionary = filtered.breakdowns
	check(filtered.samples==2 and filtered.mean_grid==3.0 and filtered.mean_finish==1.0
		and filtered.net_positions_gained==3 and filtered.mean_stops==1.5 and filtered.total_penalty_seconds==4.0,
		"circuit filtering applies to every headline metric")
	check(groups.difficulty[0]=={"samples":2,"wins":1,"podiums":1,"dnf":1,"mean_finish":1.0}
		and groups.team[1].mean_finish==null and groups.power_unit.standard.samples==2
		and not groups.power_unit.has("hybrid") and groups.conditions["Dry → Wet"].wins==1
		and groups.conditions["Wet → Dry"].dnf==1 and recent.breakdowns.conditions["Dry → Dry"].mean_finish==6.0,
		"breakdowns count results by difficulty, team, power unit and direction of weather change")
	var empty := Stats.recent(history,"imola")
	var all_dnf := Stats.recent([dnf])
	check(Stats.lifetime({}).finish_pct==null and empty.mean_grid==null and empty.mean_stops==null
		and empty.total_penalty_seconds==0.0 and empty.form.is_empty() and empty.breakdowns.team.is_empty()
		and all_dnf.mean_finish==null and all_dnf.net_positions_gained==null,
		"empty samples and all-DNF history preserve unavailable values")


func check_race_lengths() -> void:
	var kept := func(laps: int) -> bool:
		var row := result(1,"monza",1)
		row.scheduled_laps = laps
		return Profile._valid_player_race(row)
	check((Profile.LAP_CHOICES+[2,5]).all(kept) and not kept.call(4),
		"races over every offered length, and the retired two and five laps, stay in the history")

func check_individual_stats() -> void:
	var row := result(1,"monza",null)
	row.completed_laps = 3
	row.scheduled_laps = 5
	row.lap_times = PackedFloat32Array([90.0,50.0,94.0])
	row.lap_valid = [true,false,true]
	row.lap_sectors = [PackedFloat32Array([30,31,29]),PackedFloat32Array([10,20,20]),PackedFloat32Array([24,40,30])]
	row.partial_sectors = PackedFloat32Array([21,22,0])
	var race := Stats.individual(row)
	check(race.positions_gained==null and race.clean_laps==2 and race.consistency_seconds==2.0
		and race.best_sectors==[24.0,31.0,29.0] and race.ideal_lap_seconds==84.0,
		"a DNF still reports population variation and combines sectors from clean completed laps")
	row.finish_position = 5
	row.lap_sectors[0][2] = 0
	row.lap_sectors[2][2] = 0
	race = Stats.individual(row)
	check(race.positions_gained==0 and race.best_sectors==[24.0,31.0,null] and race.ideal_lap_seconds==null,
		"zero gain remains available and an unmeasured sector leaves ideal lap unavailable")
	row.erase("lap_sectors")
	check(Stats.individual(row).consistency_seconds==2.0 and Stats.individual(row).best_sectors==[null,null,null]
		and Stats.individual(result(1,"monza",2)).consistency_seconds==null,
		"legacy races still calculate consistency when at least two clean laps exist")
