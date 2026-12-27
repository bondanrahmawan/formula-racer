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
	root.size = Vector2i(1280,720)
	race = preload("res://src/race/race.tscn").instantiate()
	var profile_file := "user://player_race_result_%d.cfg" % OS.get_process_id()
	race.profile.file = profile_file
	race.profile.persist = false
	root.add_child(race)
	race.random_faults = false
	race.profile.season_order = Profile.SEASON.duplicate()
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
	race.profile.options.radio_volume = 0.0
	race.finish_session()
	check(race.profile.last_player_race.is_empty() and race.menu.find_row("lap_details")==null,
		"provisional classification does not open a debrief or record a result")
	for i in range(1,race.clocks.size()):
		race.clocks[i].finished_at = 90.0+i*2.0
		race.clocks[i].lap_times.append(race.clocks[i].finished_at)
		race.clocks[i].lap_clean.append(true)
	race._physics_process(1.0/60.0)
	check(race.menu.driver_of_the_day.get("driver")==1 and race.menu.report.count("DOTD")==1,
		"the clean AI winner beats the penalized player for Driver of the Day")
	var quick := race.profile.last_player_race
	check(not race.radio.speaking and not quick.get("driver_of_the_day",false)
		and race.profile.player_race_totals.get("driver_of_the_day",0)==0,
		"a rival's award respects muted radio and leaves player award totals unchanged")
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
	check(race.menu.driver_of_the_day.get("driver")==1 and race.menu.report.count("DOTD")==1,
		"returning from lap details preserves a single award")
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
	check(labels.has("LIFETIME RACES AT THIS CIRCUIT   ·   DRIVER OF THE DAY ×0"),
		"circuit records include the award count even before a first award")
	check(labels.has("Time Trial PB   ·   2026 Hybrid   ·   "+Profile.clock_time(83.0))
		and labels.has("P2") and labels.has(str(quick.field_size)) and labels.has(Profile.SKILL_NAMES[quick.difficulty])
		and labels.has(Time.get_date_string_from_unix_time(int(quick.timestamp))),
		"circuit stats show the selected power-unit PB and dated, classified race context")
	check(labels.has("Win 0.0%   ·   Podium 100.0%   ·   DNF 0.0%   ·   Finish 100.0%"),
		"circuit stats show rates from the circuit's lifetime counts")
	race.menu.find_row("recent_performance").pressed.emit()
	check(page_labels().has("Monza") and page_labels().has("1 of 1 retained results match this circuit   ·   Latest 20 races kept across all circuits"),
		"circuit stats open a recent view scoped to the previewed circuit")
	race.menu.back()
	check(race.menu.page=="circuit_stats" and root.gui_get_focus_owner()==race.menu.find_row("recent_performance"),
		"Back from recent performance restores focus to the circuit action")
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
	check(page_labels().has("Clean-lap consistency (std. dev.) —   ·   Clean laps 0")
		and page_labels().has("Best S1 —   ·   S2 —   ·   S3 —   ·   Theoretical ideal lap —"),
		"older results leave unavailable consistency and theoretical lap measurements blank")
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
	race.set_physics_process(false)
	race.set_process(false)
	await check_performance_menu(quick)
	await check_long_debrief(quick)
	for suffix in ["",".bak",".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_file+suffix))
	quit(1 if failures else 0)

func page_labels() -> Array:
	return race.menu.pane.find_children("*","Label",true,false).map(func(label: Label) -> String: return label.text)

func check_long_debrief(quick: Dictionary) -> void:
	var row := quick.duplicate(true)
	row.merge({"mode":"championship","round":1,"team":3,"power_unit":"hybrid","weather":3,
		"wet_start":false,"wet_end":true,"grid_position":5,"finish_position":2,
		"scheduled_laps":8,"completed_laps":8},true)
	row.lap_times = PackedFloat32Array([90,94,89,92,91,93,87,95])
	row.lap_valid = [true,true,false,false,false,false,false,false]
	row.lap_sectors = [PackedFloat32Array([30,31,29]),PackedFloat32Array([24,40,30])]
	for i in range(2,8): row.lap_sectors.append(PackedFloat32Array([21,22,row.lap_times[i]-43]))
	race.menu.profile.options.team = 0
	race.menu.profile.options.hybrid = false
	race.menu.profile.options.weather = 1
	race.menu.show_page("results")
	race.menu.open_lap_details(row)
	await process_frame
	await process_frame
	var labels := page_labels()
	check(labels.has("Monza   ·   Championship · Round 1")
		and labels.has("Ferrari   ·   2026 Hybrid   ·   Weather setting Changing   ·   Actual Dry → Wet")
		and labels.has("P5 grid → P2 finish   ·   Positions gained +3   ·   %d cars   ·   8/8 laps" % row.field_size),
		"the debrief uses the stored race context and classified position gain")
	check(labels.has("Clean-lap consistency (std. dev.) 2.000 s   ·   Clean laps 2")
		and labels.has("Best S1 0:24.000   ·   S2 0:31.000   ·   S3 0:29.000   ·   Theoretical ideal lap 1:24.000"),
		"the debrief reports population variation and ideal pace using clean completed laps")
	check(labels.has("8") and race.menu.column.size.y<=race.menu.scroll.size.y
		and root.gui_get_focus_owner()==race.menu.find_row("back"),"the eight-lap debrief and Back fit at 720p")
	row.finish_position = null
	row.raw_finish_seconds = null
	row.retirement = "engine"
	row.completed_laps = 7
	row.lap_times.resize(7)
	row.lap_valid.resize(7)
	row.lap_sectors.resize(7)
	row.partial_sectors = PackedFloat32Array([0,20,0])
	race.menu.show_page("lap_details")
	labels = page_labels()
	check(labels.has("Incomplete") and labels.has("0:20.000")
		and labels.has("Best S1 0:24.000   ·   S2 0:31.000   ·   S3 0:29.000   ·   Theoretical ideal lap 1:24.000")
		and labels.filter(func(label: String) -> bool: return label.contains("Positions gained")).is_empty(),
		"retirement leaves gain unavailable and keeps partial splits visible outside the theoretical lap")

func check_performance_menu(quick: Dictionary) -> void:
	var menu := race.menu
	menu.profile = Profile.new()
	menu.profile.persist = false
	menu.show_page("driver")
	check(page_labels().has("Win —   ·   Podium —   ·   DNF —   ·   Finish —"),
		"empty lifetime rates show unavailable values")
	menu.find_row("recent_performance").pressed.emit()
	check(page_labels().has("No recent race results in this view.") and root.gui_get_focus_owner()==menu.find_row("back"),
		"an empty recent view focuses Back and has no empty selectors")
	menu.back()
	for i in range(1,22):
		var row := quick.duplicate(true)
		row.merge({"id":"%032x" % i,"sequence":i,"team":i%Profile.Teams.NAMES.size(),
			"circuit":"spa" if i%4==1 else "monza","difficulty":i%Profile.SKILL_NAMES.size(),
			"power_unit":"hybrid" if i%2 else "standard","wet_start":i%4>=2,"wet_end":i%2==1},true)
		menu.profile.commit_player_race(row)
	menu.show_page("driver")
	menu.find_row("recent_performance").pressed.emit()
	var grid: int = quick.grid_position
	check(page_labels().has("All circuits") and page_labels().has("20 retained results   ·   Latest 20 races kept across all circuits")
		and page_labels().has("20 classified   ·   Mean stops 1.0   ·   Total penalties 60.000 s")
		and page_labels().has("Mean grid P%.1f   ·   Mean finish P2.0   ·   Net positions gained %+d" % [grid,20*(grid-2)])
		and page_labels().has("Spa-Francorchamps"),
		"Driver opens global form and summary using only the retained window")
	var page_choice := menu.find_row("performance_page")
	page_choice.grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	key.pressed = true
	root.push_input(key)
	check(menu.row_text(menu.find_row("performance_page")).ends_with("2 of 3")
		and root.gui_get_focus_owner()==menu.find_row("performance_page"),"Right advances form and preserves pagination focus")
	var race_key := "race_%032x" % 13
	menu.find_row(race_key).grab_focus()
	menu.find_row(race_key).pressed.emit()
	check(menu.page=="lap_details" and menu.lap_detail_result.sequence==13,"form opens the selected race on page two")
	menu.back()
	check(menu.page=="recent_performance" and menu.performance_page==1 and root.gui_get_focus_owner()==menu.find_row(race_key),
		"lap details returns to the same form page and race")
	menu.find_row("performance_view").grab_focus()
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_RIGHT
	pad.pressed = true
	root.push_input(pad)
	check(page_labels().has("Expert") and page_labels().has("Mean finish")
		and root.gui_get_focus_owner()==menu.find_row("performance_view"),"D-pad switches to difficulty with focus preserved")
	menu.find_row("performance_view").pressed.emit()
	check(page_labels().has("McLaren") and menu.row_text(menu.find_row("performance_page")).ends_with("1 of 2"),
		"team breakdown paginates all teams and starts on its first page")
	menu.find_row("performance_page").pressed.emit()
	check(page_labels().has("Cadillac") and not page_labels().has("McLaren"),"team pagination exposes the remaining teams")
	menu.find_row("performance_view").pressed.emit()
	check(page_labels().has("Standard") and page_labels().has("2026 Hybrid"),"power-unit breakdown names each recorded unit")
	menu.find_row("performance_view").pressed.emit()
	check(page_labels().has("Dry → Dry") and page_labels().has("Dry → Wet") and page_labels().has("Wet → Dry")
		and page_labels().has("Wet → Wet"),"conditions breakdown distinguishes all four start and end combinations")
	menu.find_row("performance_view").pressed.emit()
	await process_frame
	await process_frame
	check(menu.column.size.y<=menu.scroll.size.y,"eight form rows and pagination fit inside the 720p scroll area")
	menu.back()
	check(menu.page=="driver" and root.gui_get_focus_owner()==menu.find_row("recent_performance"),
		"Back from recent performance restores focus to the Driver action")
	menu.focused_circuit = "monza"
	menu.open_circuit_stats()
	menu.find_row("recent_performance").pressed.emit()
	race_key = "race_%032x" % 20
	menu.find_row(race_key).pressed.emit()
	menu.back()
	check(menu.performance_circuit=="monza" and root.gui_get_focus_owner()==menu.find_row(race_key),
		"lap details preserves the circuit filter and selected race")
	menu.back()
	menu.find_row("older").pressed.emit()
	await process_frame
	await process_frame
	check(page_labels().has("Results 7–12 of 15") and root.gui_get_focus_owner()==menu.find_row("older")
		and menu.find_row("newer").get_parent()==menu.find_row("older").get_parent()
		and menu.column.size.y<=menu.scroll.size.y,"the middle circuit results page fits both paging controls at 720p")
	menu.find_row("older").pressed.emit()
	check(page_labels().has("Results 13–15 of 15") and root.gui_get_focus_owner()==menu.find_row("newer"),
		"circuit results move focus to the available direction at the last page")
	menu.find_row("newer").pressed.emit()
	menu.find_row("newer").pressed.emit()
	check(page_labels().has("Results 1–6 of 15") and root.gui_get_focus_owner()==menu.find_row("older"),
		"circuit results move focus to the available direction at the first page")
