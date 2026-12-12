extends SceneTree

const Race := preload("res://src/race/race.gd")
const Menu := preload("res://src/race/race_menu.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const VIEWPORT_SIZE := Vector2i(1280,720)
var race: Race
var menu: Menu
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS ",message)
	else:
		push_error(message)
		failures += 1

func tap(event: InputEvent) -> void:
	event.set("pressed",true)
	root.push_input(event)
	var release := event.duplicate()
	release.set("pressed",false)
	root.push_input(release)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	tap(event)

func pad(code: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	tap(event)

func move_mouse(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	root.push_input(event)

func click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = point
	event.global_position = point
	tap(event)

func settle() -> void:
	for frame in range(6):
		await process_frame

func focus_is(row: String) -> bool:
	var focused := root.gui_get_focus_owner()
	return focused!=null and focused.get_meta("key","")==row

func fully_visible(item: Control) -> bool:
	if item==null or not item.is_visible_in_tree(): return false
	var area := item.get_global_rect()
	return root.get_visible_rect().encloses(area) and (not menu.scroll.is_ancestor_of(item)
		or menu.scroll.get_global_rect().encloses(area))

func add_miami_results() -> void:
	for sequence in range(1,9):
		race.profile.commit_player_race({
			"id":"%032x" % sequence, "sequence":sequence, "started_at":100.0, "timestamp":200.0+sequence,
			"mode":"quick_race", "round":null, "circuit":"miami", "team":0,
			"power_unit":"standard", "difficulty":0, "field_size":6, "grid_position":5,
			"scheduled_laps":1, "completed_laps":1, "weather":0, "wet_start":false, "wet_end":false,
			"finish_position":4, "retirement":"", "raw_finish_seconds":90.0, "penalty_seconds":0.0, "pit_stops":0,
			"lap_times":PackedFloat32Array([89.0]), "lap_valid":[true]
		})

func run() -> void:
	root.size = VIEWPORT_SIZE
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://menu_picker_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.circuit = "monza"
	root.add_child(race)
	add_miami_results()
	menu = race.menu
	var track_before := race.track.get_instance_id()
	menu.open("circuits","circuit")
	await settle()
	check(Vector2i(root.get_visible_rect().size)==VIEWPORT_SIZE,"picker uses a 1280 × 720 viewport")
	var monza := menu.find_row("circuit_monza")
	var grid := monza.get_parent() as GridContainer
	var keys := grid.get_children().map(func(item: Node) -> String: return item.get_meta("key"))
	var calendar := Profile.SEASON.map(func(id: String) -> String: return "circuit_"+id)
	check(grid.columns==2 and keys==calendar and focus_is("circuit_monza"),"two calendar columns open on the selected circuit")
	check(monza.text.contains("Selected") and menu.card_outline.points.size()>20,"the selection has a text mark and an outline preview")
	click(monza.get_global_rect().get_center(),MOUSE_BUTTON_RIGHT)
	check(menu.page=="circuit_stats" and menu.stats_circuit=="monza","right-click opens Stats directly from a left-column circuit")
	key(KEY_ESCAPE)
	await settle()
	for shortcut in ["keyboard","controller"]:
		if shortcut=="keyboard": key(KEY_J)
		else: pad(JOY_BUTTON_X)
		check(menu.page=="circuit_jump","Jump by name opens from the "+shortcut+" shortcut")
		key(KEY_ESCAPE)
		await settle()
		check(focus_is("circuit_monza"),"canceling the shortcut returns to Monza")

	menu.find_row("circuit_jump").grab_focus()
	key(KEY_ENTER)
	await settle()
	check(menu.page=="circuit_jump" and focus_is("jump_abu_dhabi") and menu.rows().all(fully_visible),
		"the alphabetical jump shows every destination and Back at 720p")
	for step in range(4): key(KEY_DOWN)
	check(focus_is("jump_miami"),"keyboard reaches Miami in the alphabetical jump")
	key(KEY_ENTER)
	await settle()
	check(menu.page=="circuits" and focus_is("circuit_miami") and menu.focused_circuit=="miami"
		and menu.scroll.scroll_vertical>0 and fully_visible(menu.find_row("circuit_miami")),"jump scrolls the calendar to Miami and previews it")
	check(menu.find_row("circuit_monza").text.contains("Selected") and not menu.find_row("circuit_miami").text.contains("Selected"),
		"browsing leaves the selection marked on Monza")
	check(menu.card_best.text.contains("Selected · Monza"),"the card names the selected track even when its row is off screen")

	pad(JOY_BUTTON_DPAD_DOWN)
	check(focus_is("circuit_jump"),"Down from unpaired Miami reaches the fixed actions")
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_B)
	await settle()
	check(focus_is("circuit_jump") and menu.focused_circuit=="miami","canceling the jump restores Jump and the Miami preview")
	pad(JOY_BUTTON_DPAD_UP)
	check(focus_is("circuit_miami"),"Up from the fixed actions returns to the previewed circuit")
	var stats := menu.find_row("circuit_stats")
	check(fully_visible(stats) and not menu.scroll.is_ancestor_of(stats) and fully_visible(menu.find_row("back")),
		"Miami leaves Stats and Back fully visible outside the list")
	pad(JOY_BUTTON_DPAD_RIGHT)
	check(focus_is("circuit_stats") and stats.text.begins_with("Stats for Miami"),"Right reaches fixed Stats without changing the preview")
	pad(JOY_BUTTON_DPAD_LEFT)
	check(focus_is("circuit_miami"),"Left from Stats returns to Miami")
	var picker_scroll := menu.scroll.scroll_vertical
	pad(JOY_BUTTON_DPAD_RIGHT)
	pad(JOY_BUTTON_A)
	check(menu.page=="circuit_stats" and menu.stats_circuit=="miami","controller confirm opens Miami stats")
	menu.find_row("older").grab_focus()
	pad(JOY_BUTTON_A)
	await settle()
	var older_result := "race_%032x" % 2
	menu.find_row(older_result).grab_focus()
	pad(JOY_BUTTON_A)
	check(menu.page=="lap_details" and menu.lap_detail_result.sequence==2,"an older Miami result opens Lap details")
	pad(JOY_BUTTON_B)
	await settle()
	check(menu.page=="circuit_stats" and menu.circuit_results_page==1 and focus_is(older_result),
		"Back restores the exact result and older stats page")
	pad(JOY_BUTTON_B)
	await settle()
	check(menu.page=="circuits" and focus_is("circuit_miami") and menu.focused_circuit=="miami"
		and menu.scroll.scroll_vertical==picker_scroll,"Back restores Miami focus, preview and scroll")

	var miami := menu.find_row("circuit_miami").get_global_rect().get_center()
	var stats_position := stats.get_global_rect().get_center()
	move_mouse(miami)
	move_mouse(Vector2(stats_position.x,miami.y))
	move_mouse(stats_position)
	click(stats_position)
	check(menu.page=="circuit_stats" and menu.stats_circuit=="miami","mouse opens fixed Stats while Miami stays previewed")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(menu.page=="home" and focus_is("circuit"),"keyboard Back restores the Home circuit shortcut")
	check(race.profile.circuit=="monza" and race.track.get_instance_id()==track_before and not race.circuit_loading,
		"jumping, previewing and opening stats do not select or load a circuit")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
