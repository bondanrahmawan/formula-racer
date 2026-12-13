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

func race_result(sequence: int, circuit: String, finish: Variant) -> Dictionary:
	return {
		"id":"%032x" % sequence,"sequence":sequence,"started_at":100.0,"timestamp":200.0+sequence,
		"mode":"quick_race","round":null,"circuit":circuit,"team":0,"power_unit":"standard",
		"difficulty":0,"field_size":6,"grid_position":5,"scheduled_laps":1,"completed_laps":1,
		"weather":0,"wet_start":false,"wet_end":false,"finish_position":finish,
		"raw_finish_seconds":null if finish==null else 90.0,"retirement":"engine" if finish==null else "",
		"penalty_seconds":0.0,"pit_stops":0,"lap_times":PackedFloat32Array([90.0]),"lap_valid":[true]
	}

func round_result(round: int) -> Dictionary:
	return {"round":round,"circuit":Profile.SEASON[round-1],"team":0,"leader":5,"previous":-1,
		"start":5,"finish":4,"stops":0,"penalty":0.0,"points":3,"total":3}

func run() -> void:
	var profile := Profile.new()
	profile.file = "user://driver_award_history_%d.cfg" % OS.get_process_id()
	check_award_totals(profile)
	check_championship_history(profile)
	for suffix: String in ["",".bak",".new",".bak.new"]:
		var path := profile.file+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failures else 0)

func check_award_totals(profile: Profile) -> void:
	var oldest := race_result(1,"monza",4)
	oldest["driver_of_the_day"] = true
	profile.commit_player_race(oldest)
	profile.commit_player_race(oldest)
	check(profile.player_race_totals.driver_of_the_day==1 and profile.player_race_totals.wins==0,
		"a player award counts once and is independent of a race win")
	var retired := race_result(2,"monza",null)
	retired["driver_of_the_day"] = true
	profile.commit_player_race(retired)
	check(profile.last_player_race.get("driver_of_the_day",false)==false and profile.player_race_totals.driver_of_the_day==1,
		"a retired driver's result is retained without its invalid award")
	for sequence in range(3,23):
		var ordinary := race_result(sequence,"spa",4)
		ordinary["driver_of_the_day"] = false
		profile.commit_player_race(ordinary)
	var latest := race_result(23,"spa",4)
	latest["driver_of_the_day"] = true
	profile.commit_player_race(latest)
	profile.save_driver()
	profile.load_driver()
	profile.commit_player_race(oldest)
	profile.commit_player_race(latest)
	check(profile.player_race_totals.get("driver_of_the_day")==2 and profile.player_circuit_totals.monza.get("driver_of_the_day")==1
		and profile.player_circuit_totals.spa.get("driver_of_the_day")==1 and profile.player_race_history[-1].sequence>oldest.sequence
		and profile.last_player_race.get("driver_of_the_day")==true and profile.player_race_history[1].get("driver_of_the_day")==false,
		"saved race flags and lifetime awards survive reload, history eviction, and commit retries")

	var cfg := ConfigFile.new()
	var legacy := race_result(1,"monza",1)
	var invalid := race_result(2,"spa",2)
	invalid["driver_of_the_day"] = 1
	var totals := {"recorded":2,"wins":1,"podiums":2,"dnf":0,"best_finish":1,"driver_of_the_day":3}
	var legacy_circuit := {"recorded":1,"wins":1,"podiums":1,"dnf":0,"best_finish":1}
	cfg.set_value("player_races","history",[invalid,legacy])
	cfg.set_value("player_races","totals",totals)
	cfg.set_value("player_races","circuits",{"monza":legacy_circuit})
	check(cfg.save(profile.file)==OK,"legacy and malformed award fixtures are written")
	profile.load_driver()
	check(profile.player_race_history.size()==2 and not profile.last_player_race.has("driver_of_the_day")
		and profile.player_race_totals.wins==1 and profile.player_race_totals.get("driver_of_the_day",0)==0
		and profile.player_circuit_totals.monza==legacy_circuit,
		"ordinary career data survives old saves and malformed award metadata")

func check_championship_history(profile: Profile) -> void:
	var final_round := round_result(Profile.SEASON.size())
	final_round["driver_of_the_day_team"] = 5
	var no_award := round_result(2)
	no_award["driver_of_the_day_team"] = -1
	var player_award := round_result(3)
	player_award["driver_of_the_day_team"] = player_award.team
	var invalid := round_result(4)
	invalid["driver_of_the_day_team"] = Profile.Teams.NAMES.size()
	var retired := round_result(5)
	retired["finish"] = 0
	retired["driver_of_the_day_team"] = retired.team
	profile.championship_history = [[round_result(1),no_award,player_award,invalid,retired,final_round]]
	profile.options.team = 2
	profile.options.grid_size = 2
	profile.reset_season()
	profile.save_driver()
	profile.load_driver()
	var rounds: Array = profile.championship_history[0]
	check(profile.championship_history.size()==2 and not profile.season_teams.has(final_round.driver_of_the_day_team)
		and rounds[-1].driver_of_the_day_team==5 and rounds[2].driver_of_the_day_team==0,
		"a completed championship keeps player and rival awards when the next field changes")
	check(rounds.size()==6 and not rounds[0].has("driver_of_the_day_team") and rounds[1].driver_of_the_day_team==-1
		and not rounds[3].has("driver_of_the_day_team") and not rounds[4].has("driver_of_the_day_team"),
		"championship rounds accept old saves and discard invalid awards without losing the round")
