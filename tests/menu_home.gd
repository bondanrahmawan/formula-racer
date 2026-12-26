extends SceneTree

const Race := preload("res://src/race/race.gd")
const Menu := preload("res://src/race/race_menu.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
const VIEWPORT_SIZE := Vector2i(1280,720)
const HOME_ROWS := ["race","circuit","race_options","championship","championship_details",
	"trial","more","online","garage","driver","settings","credits","quit"]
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

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	tap(event)

func pad(code: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	tap(event)

func tap(event: InputEvent) -> void:
	event.set("pressed",true)
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.set("pressed",false)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func settle() -> void:
	for frame in range(6):
		await process_frame

func focus_is(row: String) -> bool:
	var focused := root.gui_get_focus_owner()
	return focused!=null and focused.get_meta("key","")==row

func focus_row(row: String) -> bool:
	var item := menu.find_row(row)
	if item==null:
		check(false,"missing row "+row+" in "+menu.page)
		return false
	item.grab_focus()
	return true

func fully_visible(item: Control) -> bool:
	if item==null or not item.is_visible_in_tree(): return false
	var area := item.get_global_rect()
	if not root.get_visible_rect().encloses(area): return false
	return not menu.scroll.is_ancestor_of(item) or menu.scroll.get_global_rect().encloses(area)

func summary_label(row: String) -> Label:
	for item in menu.column.find_children("*","Label",true,false):
		if item.get_meta("key","")==row: return item
	return null

func check_home_geometry(context: String) -> void:
	var keys := menu.rows().map(func(item: Button) -> String: return item.get_meta("key"))
	check(keys==HOME_ROWS,context+" shows the full set of Home destinations")
	var clipped := PackedStringArray()
	for item in menu.rows():
		if not fully_visible(item): clipped.append(item.get_meta("key"))
	check(clipped.is_empty(),context+" shows all Home rows at 720p"+("" if clipped.is_empty() else " (clipped: "+", ".join(clipped)+")"))
	check(menu.scroll.scroll_vertical==0,context+" opens at the top")
	for row in ["settings","credits","quit"]:
		var item := menu.find_row(row)
		check(item!=null and not menu.scroll.is_ancestor_of(item),context+" keeps "+row+" outside the scrolling list")
	check(fully_visible(menu.help) and fully_visible(menu.key_hints),context+" keeps the help and input hints on screen")

func start_with_pad(row: String, mode: String) -> void:
	if not focus_row(row): return
	pad(JOY_BUTTON_A)
	check(race.session_active and race.mode==mode and not menu.visible,"one confirm on "+row+" starts "+mode)

func check_navigation() -> void:
	key(KEY_DOWN)
	check(focus_is("circuit"),"Down from Quick Race reaches Change circuit")
	key(KEY_RIGHT)
	check(focus_is("race_options"),"Right reaches the paired Race options")
	key(KEY_ENTER)
	check(menu.page=="race_options","Enter opens Race options")
	key(KEY_ESCAPE)
	check(menu.page=="home" and focus_is("race_options"),"Escape restores Race options on Home")
	pad(JOY_BUTTON_DPAD_LEFT)
	check(focus_is("circuit"),"Controller Left returns to Change circuit")
	pad(JOY_BUTTON_A)
	check(menu.page=="circuits","Controller A opens the circuit picker")
	pad(JOY_BUTTON_B)
	check(menu.page=="home" and focus_is("circuit"),"Controller B restores Change circuit on Home")

	if not focus_row("driver"): return
	key(KEY_DOWN)
	check(focus_is("settings"),"Down from the body reaches fixed Settings")
	pad(JOY_BUTTON_DPAD_RIGHT)
	check(focus_is("credits"),"Controller Right reaches fixed Credits")
	pad(JOY_BUTTON_A)
	check(menu.page=="credits","Controller A opens Credits")
	pad(JOY_BUTTON_B)
	check(menu.page=="home" and focus_is("credits"),"Controller B restores focus to fixed Credits")
	pad(JOY_BUTTON_DPAD_LEFT)
	key(KEY_ENTER)
	check(menu.page=="settings","Enter opens fixed Settings")
	if not focus_row("audio"): return
	key(KEY_ENTER)
	check(menu.page=="audio" and menu.find_row("radio_volume")!=null,"audio settings are directly editable")
	key(KEY_ESCAPE)
	check(menu.page=="settings" and focus_is("audio"),"Escape restores the Audio category")
	key(KEY_ESCAPE)
	check(menu.page=="home" and focus_is("settings"),"Escape restores focus to fixed Settings")
	key(KEY_ESCAPE)
	check(menu.page=="home" and focus_is("settings") and not menu.key_hints.text.to_lower().contains("back"),"Home keeps focus and does not advertise Back")

func check_modes() -> void:
	if not focus_row("race"): return
	key(KEY_ENTER)
	check(race.session_active and race.mode=="race" and not menu.visible,"one Enter starts an offline Quick Race")
	race.menu_command("home")
	race.profile.options.qualifying = true
	menu.refresh()
	var launch := menu.find_row("race")
	check(launch!=null and launch.text.contains("Start qualifying"),"Quick Race names qualifying before launch")
	start_with_pad("race","qualify")
	race.menu_command("home")
	race.profile.options.qualifying = false
	start_with_pad("trial","trial")
	race.menu_command("home")
	if not focus_row("more"): return
	pad(JOY_BUTTON_A)
	check(menu.page=="more" and menu.find_row("school")!=null,"More ways to drive includes Driving school")
	start_with_pad("sprint","sprint")
	race.menu_command("home")
	if not focus_row("more"): return
	pad(JOY_BUTTON_A)
	start_with_pad("watch_race","race")
	check(race.spectate,"Watch a race gives the grid to AI")
	race.menu_command("home")
	if not focus_row("more"): return
	pad(JOY_BUTTON_A)
	if not focus_row("school"): return
	pad(JOY_BUTTON_A)
	check(menu.page=="school" and menu.find_row("school_0")!=null,"Driving school opens its challenges")
	pad(JOY_BUTTON_B)
	check(menu.page=="more" and focus_is("school"),"Back restores Driving school in More ways to drive")
	pad(JOY_BUTTON_A)
	start_with_pad("school_0","school")
	if race.mode!="school" or not race.session_active: return
	race.end_school(false,"Challenge not completed")
	if not focus_row("school_menu"): return
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_B)
	check(menu.page=="more" and focus_is("school"),"Returning to Driving school from results keeps More as its parent")
	pad(JOY_BUTTON_B)
	check(menu.page=="home" and focus_is("more"),"Back restores More ways to drive on Home")

func run() -> void:
	root.size = VIEWPORT_SIZE
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://menu_home_%d/driver.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.circuit = "monza"
	root.add_child(race)
	race.profile.season_order = Profile.SEASON.duplicate()
	menu = race.menu
	await settle()
	check(Vector2i(root.get_visible_rect().size)==VIEWPORT_SIZE,"Home uses a 1280 × 720 viewport")
	check(focus_is("race"),"a fresh profile focuses Quick Race")
	check_home_geometry("Fresh Home")
	check_navigation()
	check_modes()

	race.menu_command("home")
	race.profile.reset_season()
	race.score_round(1,[2,1,3,0,4,5],false)
	menu.visible = false
	# Exercise the longest free-play circuit label without replacing the real track.
	race.profile.circuit = "austin"
	menu.show_page("home")
	await settle()
	check(focus_is("championship"),"an active season focuses Continue championship")
	check_home_geometry("Active-season Home")
	var quick := summary_label("quick_summary")
	var season := summary_label("season_summary")
	check(fully_visible(quick) and quick.text.contains(Profile.CIRCUITS.austin) and quick.text.contains("11 cars")
		and quick.text.contains("3 laps") and quick.text.contains("Dry") and quick.text.contains(Profile.Teams.NAMES[0]),
		"Quick Race shows the long free-play circuit, field, laps, weather and team")
	check(fully_visible(season) and season.text.contains("Round 2") and season.text.contains(Profile.CIRCUITS.spa),
		"Continue championship separately shows round two at Spa")
	if focus_row("driver"):
		key(KEY_ENTER)
		if focus_row("circuit_records"):
			key(KEY_ENTER)
			check(menu.page=="circuit_stats" and menu.stats_circuit=="austin","Driver opens the selected circuit's records")
			key(KEY_ESCAPE)
			check(menu.page=="driver" and focus_is("circuit_records"),"Back restores the circuit records link")
			key(KEY_ESCAPE)
	# A different grid must trigger the review flow even when launched from Details.
	race.profile.options.grid_size = 22
	menu.refresh()
	if focus_row("championship_details"):
		key(KEY_ENTER)
		if focus_row("season_calendar"):
			key(KEY_ENTER)
			await settle()
			check(menu.page=="season_calendar" and menu.column.size.y<=menu.scroll.size.y,"the season calendar fits at 720p")
			key(KEY_ESCAPE)
			check(menu.page=="championship_details" and focus_is("season_calendar"),"Back restores Calendar in Championship details")
		if focus_row("round_setup"):
			key(KEY_ENTER)
			key(KEY_RIGHT)
			check(race.profile.setups.get("spa",{}).get("wing")==CarSetup.CIRCUIT_WINGS.spa+1 and race.profile.circuit=="austin",
				"the round editor changes Spa without replacing the selected circuit")
			key(KEY_ESCAPE)
		if focus_row("championship"):
			key(KEY_ENTER)
			check(menu.page=="new_season" and not race.session_active,"a field mismatch opens season review from Details")
			if focus_row("championship_new"):
				key(KEY_ENTER)
				check(menu.page=="replace_season_confirm" and focus_is("keep_season"),"replacement still defaults to keeping the season")
				key(KEY_ESCAPE)
				key(KEY_ESCAPE)
				check(menu.page=="championship_details" and focus_is("championship") and race.profile.season_round==2,"canceling returns to Details and preserves the current round")
		key(KEY_ESCAPE)
	race.profile.options.grid_size = 11
	menu.refresh()
	focus_row("championship")
	race.profile.persist = true
	race.profile.save_driver()
	race.profile.persist = false
	await settle()
	check(fully_visible(menu.retry_save_button) and fully_visible(menu.find_row("settings"))
		and fully_visible(menu.help) and focus_is("championship"),
		"a save failure leaves Retry, Settings and the focused row's help accessible")
	race.profile.circuit = "monza"
	pad(JOY_BUTTON_A)
	check(race.session_active and race.championship and race.current_round==2 and race.profile.circuit=="spa",
		"one confirm on Continue championship starts the scheduled round")
	check(race.cars[0].car_setup.wing==CarSetup.CIRCUIT_WINGS.spa+1 and race.cars[1].car_setup.wing==CarSetup.CIRCUIT_WINGS.spa,
		"the scheduled setup reaches the player's car while the rivals retain the circuit default")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
