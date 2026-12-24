extends SceneTree

const Race := preload("res://src/race/race.gd")
const Menu := preload("res://src/race/race_menu.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const VIEWPORT_SIZE := Vector2i(1280,720)
const ORDER := [0,1,2,3,4,5,6,7,8,9,10]

var race: Race
var menu: Menu
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func settle() -> void:
	for frame in range(6): await process_frame

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func scroll_stick(direction: float) -> void:
	for value in [direction,0.0]:
		var event := InputEventJoypadMotion.new()
		event.axis = JOY_AXIS_RIGHT_Y
		event.axis_value = value
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func fixed(item: Control) -> bool:
	return item!=null and item.is_visible_in_tree() and not menu.scroll.is_ancestor_of(item) \
		and root.get_visible_rect().encloses(item.get_global_rect())

func focus_is(row: String) -> bool:
	var item := menu.find_row(row)
	return item!=null and root.gui_get_focus_owner()==item

func choose(row: String) -> void:
	var item := menu.find_row(row)
	if item==null:
		check(false,"missing "+row+" on "+menu.page)
		return
	item.grab_focus()
	item.pressed.emit()

func check_trial() -> void:
	race.start_session("trial")
	race.finish_session()
	menu.report = "Sector\tBest lap\tBest sector\n1\t0:20.000\t0:19.999\n"
	for lap in range(1,29): menu.report += "\nLap %d · 1:24.000" % lap
	menu.graph = {"reference":{},"best":{"speed":PackedFloat32Array([30.0,34.0,35.0])},"length":6.0}
	for sample in range(int(race.replay.RATE*2)+1):
		race.replay.record(race.cars,1.0/race.replay.RATE)
	menu.picture_ready = true
	menu.show_page("results")
	await settle()
	check(focus_is("restart") and menu.find_row("restart").text=="Drive again","Time Trial opens on Drive again")
	check(fixed(menu.summary_row) and fixed(menu.find_row("restart")) and fixed(menu.find_row("telemetry"))
		and fixed(menu.find_row("podium_picture")) and fixed(menu.find_row("results_picture")),
		"the summary, Drive again, telemetry and both picture actions are visible at 720p")
	check(menu.scroll.scroll_vertical==0,"initial focus leaves the report at the beginning")
	var summary_area := menu.summary_row.get_global_rect()
	var primary_area := menu.find_row("restart").get_global_rect()
	key(KEY_PAGEDOWN)
	var from_keyboard := menu.scroll.scroll_vertical
	scroll_stick(1.0)
	check(from_keyboard>0 and menu.scroll.scroll_vertical>from_keyboard and focus_is("restart"),
		"Page Down and the right stick scroll the report without taking focus from Drive again")
	key(KEY_PAGEUP)
	check(menu.scroll.scroll_vertical<from_keyboard*2,"Page Up can return towards the start")
	choose("telemetry")
	var telemetry_scroll := menu.scroll.scroll_vertical
	check(telemetry_scroll>from_keyboard and menu.summary_row.get_global_rect()==summary_area
		and menu.find_row("restart").get_global_rect()==primary_area,"View telemetry reveals the graph while the pinned elements stay put")

	choose("replay")
	check(race.replay.playing and not menu.visible,"Watch replay opens the recorded clip")
	race.replay.stop()
	await settle()
	check(focus_is("replay") and menu.scroll.scroll_vertical==telemetry_scroll,
		"returning from replay restores its action and the report position")
	race.open_home()

func check_other_modes() -> void:
	race.start_session("qualify")
	race.finish_qualifying()
	check(focus_is("start_race") and menu.find_row("restart")!=null,"qualifying opens on Start race with Qualify again available")
	race.open_home()

	race.start_school(0)
	race.end_school(false,"Off the track")
	check(focus_is("restart"),"an unsuccessful school run opens on Retry")
	race.start_school(0)
	race.clocks[0].finished_at = float(race.challenges[0].target)-0.1
	race.end_school(true)
	check(focus_is("school_next") and menu.find_row("restart")!=null,"a school pass opens on Next challenge and keeps Retry available")
	race.open_home()

	race.start_session("race")
	menu.guest = true
	var exit := menu.session_exit
	menu.session_exit = func() -> String: return "leave_shared_race"
	menu.summary = "P2 of 11"
	menu.show_page("results")
	await settle()
	var waiting := menu.report_header.get_children().any(func(child: Node) -> bool:
		return child is Label and child.text.contains("Waiting for the host") and fixed(child)
	)
	check(waiting and menu.find_row("restart")==null and fixed(menu.find_row("leave_shared_race")),
		"a guest sees the waiting status and Leave race without a restart action")
	menu.session_exit = exit
	menu.guest = false
	race.open_home()

func check_watched_award() -> void:
	race.profile.options.qualifying = true
	race.start_spectating()
	var leader := race.grid_order[2]
	var clock := race.clocks[leader]
	clock.finished_at = 90.0
	clock.lap_times.append(90.0)
	clock.lap_clean.append(true)
	clock.session_best = 90.0
	race.elapsed = 100.0
	race.finish_session()
	race._physics_process(1.0/60.0)
	await settle()
	var award := menu.driver_of_the_day
	check(award.get("driver")==leader and award.get("start")==3 and award.get("finish")==1
		and award.get("name")==race.driver_name(leader) and menu.report.count("DOTD")==1,
		"the watched race honours the actual finisher from qualifying P3 over projected cars")
	check(award_visible(),"the watched award is visible when the provisional report updates")
	check(not race.radio.speaking,"watching an award does not trigger the player's radio")
	check(race.profile.last_player_race.is_empty(),"a watched award leaves player records untouched")
	race.open_home()

func award_visible() -> bool:
	var card_visible := false
	var badges := 0
	for label: Label in menu.details.find_children("*","Label",true,false):
		if label.text==Menu.DOTD_BADGE: badges += 1
		if label.text=="DRIVER OF THE DAY" and label.is_visible_in_tree():
			card_visible = menu.scroll.get_global_rect().encloses(label.get_parent().get_global_rect())
	return card_visible and badges==1

func check_championship() -> void:
	race.profile.options.qualifying = false
	race.next_round()
	race.finished = true
	race.clocks[0].finished_at = 100.0
	race.clocks[1].retired = "suspension"
	race.results = {0:1,1:11}
	race.update_results()
	menu.show_page("results")
	await settle()
	check(menu.driver_of_the_day.is_empty() and not menu.report.contains("DOTD"),
		"provisional results do not carry over the watched race award")
	check(fixed(menu.awaiting_row) and menu.awaiting_row.text.contains("Waiting for 9 cars")
		and menu.details.find_children("*","Label",true,false).any(func(cell: Label) -> bool: return cell.text=="DNF"),
		"the full-grid report keeps provisional status visible and marks a retired car DNF")
	var driver_cells := menu.details.find_children("*","Label",true,false).filter(func(cell: Label) -> bool:
		return cell.text==race.profile.shown_name()
	)
	check(not driver_cells.is_empty() and menu.scroll.get_global_rect().encloses(driver_cells[0].get_global_rect()),
		"the long driver name fits the 720p classification")
	check(menu.find_row("championship")==null and menu.find_row("home")==null and not menu.key_hints.text.contains("ESC / B"),
		"provisional championship results offer no advancement or exit")
	key(KEY_ESCAPE)
	race.menu_command("championship")
	race.menu_command("home")
	check(menu.page=="results" and race.profile.season_round==1 and not race.awarded,
		"Back and stale menu commands leave provisional points and round untouched")

	for i in range(2,ORDER.size()):
		race.clocks[i].finished_at = 100.0+float(i)
		race.results[i] = i
	for clock in race.clocks:
		if clock.finished_at>=0:
			clock.lap_times.append(clock.finished_at)
			clock.lap_clean.append(true)
	race._physics_process(1.0/60.0)
	await settle()
	check(menu.driver_of_the_day.get("driver")==0 and menu.report.count("DOTD")==1
		and race.profile.season_points[0]==10,
		"the championship winner earns one award badge and the standard ten points")
	check(award_visible(),"the championship award fits at 720p with a long driver name")
	check(race.radio.speaking and not race.radio.visible,"the engineer announces the award without reopening the radio panel")
	race.radio.dismiss()
	race.finalize_driver_of_the_day(race.ordered_grid())
	check(not race.radio.speaking,"a repeated classification cannot repeat the announcement")
	check(race.profile.championship_history[-1][-1].get("driver_of_the_day_team")==race.team_ids[0]
		and race.profile.last_player_race.get("driver_of_the_day")==true
		and race.profile.player_race_totals.get("driver_of_the_day")==1
		and race.profile.player_circuit_totals.monza.get("driver_of_the_day")==1,
		"one settled round credits the team, player, career and circuit exactly once")
	check(focus_is("championship") and fixed(menu.find_row("championship")) and menu.find_row("home")!=null
		and menu.find_row("championship").text.contains(Profile.CIRCUITS.spa),"after scoring, Next round names Spa and the exit returns")

	for round in range(2,Profile.SEASON.size()+1): race.score_round(round,ORDER,false)
	race.current_round = Profile.SEASON.size()
	race.update_results()
	menu.show_page("results")
	check(focus_is("finale") and menu.find_row("championship")==null,"the last scored round offers the Finale instead of advancing")
	choose("finale")
	await settle()
	check(menu.page=="season_final" and menu.scroll.scroll_vertical==0 and fixed(menu.heading) and fixed(menu.summary_row)
		and focus_is("home") and fixed(menu.find_row("home")) and fixed(menu.find_row("history")),
		"the finale opens on the standings with a fixed header, History and exit")
	check(menu.season_report.begins_with("Pos\tDriver\tPoints\tWins\tPodiums\n")
		and menu.season_report.contains("%d\t%s" % [Profile.SEASON.size(),Profile.CIRCUITS[Profile.SEASON[-1]]]),
		"the complete picture source includes the standings and all round podiums")
	var awards := menu.season_awards_report(race.profile.championship_history[-1])
	check(not awards.is_empty() and awards.contains(race.profile.shown_name()) and menu.season_report.contains(awards),
		"the championship finale includes the season's Driver of the Day totals")
	scroll_stick(1.0)
	var round_scroll := menu.scroll.scroll_vertical
	choose("history")
	await settle()
	var recipients := menu.details.find_children("*","Label",true,false).filter(func(cell: Label) -> bool:
		return cell.text==race.profile.shown_name()+" (you)"
	)
	check(recipients.size()==1 and recipients[0].get_global_rect().end.x<=menu.scroll.get_global_rect().end.x,
		"the archived round names the recipient inside the 720p history panel")
	menu.scroll.scroll_vertical = 0
	key(KEY_PAGEDOWN)
	check(menu.page=="history" and menu.scroll.scroll_vertical>0,"the season History report is scrollable by keyboard")
	menu.back()
	await settle()
	check(round_scroll>0 and menu.scroll.scroll_vertical==round_scroll and focus_is("history") and fixed(menu.find_row("home")),
		"Back from History restores the Finale's report position and invoking action")

func check_finish_camera(with_podium: bool) -> void:
	race.open_home()
	race.podium_on = with_podium
	race.profile.options.grid_size = 22
	race.profile.options.laps = 1
	race.start_spectating()
	race.countdown = 0.0
	race.grid_intro = 0.0
	race.elapsed = 108.0
	for i in race.cars.size():
		var clock := race.clocks[i]
		clock.finished_at = 90.0+i*0.5
		clock.lap_times.append(clock.finished_at)
		clock.lap_clean.append(true)
	var before := menu.builds
	race._physics_process(1.0/60.0)
	check(race.results.size()==22 and race.finished and not menu.visible and menu.builds==before,
		"22 finishers classified without building a hidden page")
	for tick in 32: race._physics_process(1.0/60.0)
	var grid := menu.classification_grid
	check(not menu.visible and grid.get_child_count()==23*7,
		"the finish camera prepares a header and 22 hidden rows")
	var first := grid.get_child(1)
	var report := menu.report
	race.elapsed = race.finish_reveal
	race._physics_process(1.0/60.0)
	if with_podium:
		check(race.podium.playing and race.podium.figures.size()==3 and not menu.visible and menu.builds==before,
			"the settled field goes straight to the podium")
		report = menu.report
		race.podium.finish()
	await settle()
	check(menu.visible and menu.page=="results" and menu.builds==before+1 and not report.is_empty() and menu.report==report,
		"the finish camera reveals the same report in one page build")
	check(grid.get_child(1)==first and menu.details.is_ancestor_of(first),
		"the visible results use the prepared cells")
	race.clocks[0].stops = 2
	race.update_results()
	check(grid.get_child(1)==first and menu.details.find_children("*","Label",true,false).any(
		func(cell: Label) -> bool: return cell.text.contains("2 stops")),
		"late notes update in place without rebuilding the classification")

func run() -> void:
	root.size = VIEWPORT_SIZE
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://menu_results_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.circuit = "monza"
	race.profile.driver_name = Profile.clean_name("Alexandra Grand Tour")
	race.profile.options.grid_size = ORDER.size()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	root.add_child(race)
	race.profile.season_order = Profile.SEASON.duplicate()
	# Keep the results page visible for layout checks with a renderer too.
	race.podium_on = false
	race.set_physics_process(false)
	race.set_process(false)
	menu = race.menu
	await settle()
	check(Vector2i(root.get_visible_rect().size)==VIEWPORT_SIZE,"results layout is checked at 1280 × 720")
	await check_trial()
	await check_other_modes()
	await check_watched_award()
	await check_championship()
	await check_finish_camera(false)
	await check_finish_camera(true)
	quit(1 if failures else 0)
