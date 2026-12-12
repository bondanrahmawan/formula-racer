extends SceneTree

const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	var profile_file := "user://player_race_result_%d.cfg" % OS.get_process_id()
	race.profile.file = profile_file
	race.profile.persist = false
	root.add_child(race)
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.qualifying = false
	race.profile.options.laps = 1
	race.select_circuit("monza",false)
	race.menu_command("race")
	var restarted_id: String = race.player_race_start.id
	race.menu_command("restart")
	check(race.profile.last_player_race.is_empty() and race.player_race_start.id!=restarted_id,
		"restarting gives the new attempt its own ID without recording the abandoned Quick Race")

	var player := race.clocks[0]
	for gate in range(player.GATES+1):
		var station := player.next_station(0.0,1000.0)
		if gate==player.GATES: player.valid = false
		player.advance(station-1.0,station+1.0,0.0,1000.0,1.0+89.0*station/1000.0,1.0/60.0)
	race.pit_phase[0] = 2
	race.pit_timer[0] = 0.01
	player.lap = 1
	race.update_pit(0,1.0/60.0)
	player.lap = 2
	player.finished_at = 90.0
	player.penalty = 3.0
	race.finish_session()
	check(race.profile.last_player_race.is_empty() and race.menu.find_row("lap_details")==null,
		"provisional classification does not open a debrief or record a result")
	for i in range(1,race.clocks.size()):
		race.clocks[i].finished_at = 90.0+i*2.0
	race._physics_process(1.0/60.0)
	var quick := race.profile.last_player_race
	check(quick.get("finish_position")==2 and quick.get("raw_finish_seconds")==90.0 and quick.get("penalty_seconds")==3.0,
		"the raw winner is classified P2 after penalties, and the raw time is preserved")
	check(race.menu.summary.begins_with("P2") and page_labels().has("P%d grid → P2 finish" % quick.grid_position),
		"the finalized Results headline and grid-to-finish line show the penalty-adjusted place")
	check(quick.get("lap_times")==PackedFloat32Array([89.0]) and quick.get("lap_valid")==[false] and quick.get("pit_stops")==1,
		"the result preserves the player's lap data and stop count")
	var splits: PackedFloat32Array = quick.get("lap_sectors",[PackedFloat32Array()])[0]
	check(splits.size()==3 and is_equal_approx(splits[0]+splits[1]+splits[2],89.0)
		and quick.get("pit_laps")==PackedInt32Array([1]),"the timing gates and pit service capture the completed lap details")
	race.menu.find_row("lap_details").pressed.emit()
	check(race.menu.page=="lap_details" and page_labels().has("Invalid") and page_labels().has("Stop")
		and page_labels().has("Corrected 1:33.000   ·   Raw 1:30.000   ·   Penalty 3.000 s   ·   Stops 1"),
		"final Results opens the debrief with corrected time, raw time, penalty and a marked invalid pit lap")
	race.menu.back()
	check(race.menu.page=="results" and root.gui_get_focus_owner()==race.menu.find_row("lap_details"),
		"Back restores focus to the Results debrief button")
	race.finalize_player_race(race.player_race_snapshot(),[0,1,2,3],false,"retired")
	check(race.profile.last_player_race==quick,"finalizing the same race twice leaves its record intact")

	race.open_home()
	race.profile.best_laps["monza"] = 91.0
	race.profile.best_laps["monza"+Profile.HYBRID_RECORDS] = 83.0
	race.profile.options.hybrid = true
	race.menu.open("circuits")
	race.menu.find_row("circuit_stats").pressed.emit()
	var labels := page_labels()
	check(labels.has("Time Trial PB   ·   2026 Hybrid   ·   "+Profile.clock_time(83.0))
		and labels.has("P2") and labels.has(str(quick.field_size)) and labels.has(Profile.SKILL_NAMES[quick.difficulty])
		and labels.has(Time.get_date_string_from_unix_time(int(quick.timestamp))),
		"circuit stats show the selected power-unit PB and dated, classified race context")
	var history_key := "race_"+str(quick.id)
	race.menu.find_row(history_key).pressed.emit()
	check(race.menu.page=="lap_details" and page_labels().has("Best clean lap —   ·   Mean completed lap 1:29.000"),
		"the retained result opens its own debrief and excludes the invalid lap from the clean best")
	race.menu.back()
	check(race.menu.page=="circuit_stats" and root.gui_get_focus_owner()==race.menu.find_row(history_key),
		"Back restores the retained result's action")
	var legacy := quick.duplicate(true)
	legacy.erase("lap_sectors")
	race.menu.open_lap_details(legacy)
	check(page_labels().has("Invalid") and page_labels().has("1:29.000") and page_labels().has("—"),
		"older results display lap time and validity with missing sector splits")
	race.open_home()
	race.menu.open("driver")
	check(page_labels().has("1 recorded   ·   0 wins   ·   1 podiums   ·   0 DNF   ·   Best P2"),
		"the Driver page shows lifetime totals")
	race.profile.options.hybrid = false
	race.open_home()
	race.menu_command("watch_race")
	check(race.player_race_start.is_empty() and race.profile.last_player_race==quick,"spectating creates no player race record")
	race.open_home()
	race.menu_command("championship")
	var abandoned_id: String = race.player_race_start.id
	race.clocks[0].sectors[0] = 31.0
	check(race.score_left_round() and race.profile.last_player_race.get("id")==abandoned_id
		and race.profile.last_player_race.get("retirement")=="abandoned",
		"leaving a running championship scores one retirement with that round's ID")
	race.menu.open_lap_details(race.profile.last_player_race)
	check(page_labels().has("No laps completed.") and page_labels().has("Incomplete") and page_labels().has("0:31.000"),
		"a zero-lap retirement still shows the observed sector from the incomplete lap")
	race.next_round()
	var interrupted_id: String = race.player_race_start.id
	race.clocks[0].lap_times.append(90.0)
	race.clocks[0].lap_clean.append(true)
	race.clocks[0].lap_sectors.append(PackedFloat32Array([30.0,32.0,28.0]))
	race.mark_running_round()
	race.profile.persist = true
	race.profile.save_driver()
	var loaded := Profile.new()
	loaded.file = profile_file
	loaded.load_driver()
	check(loaded.last_player_race==race.profile.last_player_race,"a finalized record survives a profile reload")
	loaded.persist = false
	race.profile = loaded
	check(race.score_interrupted_round().begins_with("Retired") and loaded.last_player_race.get("id")==interrupted_id
		and loaded.last_player_race.get("retirement")=="interrupted" and loaded.last_player_race.get("completed_laps")==1,
		"recovery scores the same round ID and keeps the available lap checkpoint")
	race.menu.open_lap_details(loaded.last_player_race)
	check(page_labels().has("Best clean lap 1:30.000   ·   Mean completed lap 1:30.000") and page_labels().has("0:32.000"),
		"the reloaded checkpoint retains measured sectors and calculates clean best and mean pace")
	check(race.score_interrupted_round().is_empty(),"the recovered round cannot be counted again")
	race.open_home()
	race.next_round()
	var finished_id: String = race.player_race_start.id
	race.clocks[0].finished_at = 90.0
	race.clocks[0].penalty = 3.0
	race.clocks[1].finished_at = 92.0
	race.mark_running_round()
	check(race.score_interrupted_round().begins_with("Round") and loaded.last_player_race.get("id")==finished_id
		and loaded.last_player_race.get("finish_position")==2 and loaded.last_player_race.get("retirement")=="",
		"a finished Championship driver retains the checkpoint's penalty-adjusted place on recovery")
	for suffix in ["",".bak",".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_file+suffix))
	quit(1 if failures else 0)

func page_labels() -> Array:
	return race.menu.column.find_children("*","Label",true,false).map(func(label: Label) -> String: return label.text)
