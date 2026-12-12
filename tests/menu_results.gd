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
	race.award_points()
	await settle()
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
	scroll_stick(1.0)
	var round_scroll := menu.scroll.scroll_vertical
	choose("history")
	await settle()
	menu.scroll.scroll_vertical = 0
	key(KEY_PAGEDOWN)
	check(menu.page=="history" and menu.scroll.scroll_vertical>0,"the season History report is scrollable by keyboard")
	menu.back()
	await settle()
	check(round_scroll>0 and menu.scroll.scroll_vertical==round_scroll and focus_is("history") and fixed(menu.find_row("home")),
		"Back from History restores the Finale's report position and invoking action")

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
	race.set_physics_process(false)
	race.set_process(false)
	menu = race.menu
	await settle()
	check(Vector2i(root.get_visible_rect().size)==VIEWPORT_SIZE,"results layout is checked at 1280 × 720")
	await check_trial()
	await check_other_modes()
	await check_championship()
	quit(1 if failures else 0)
