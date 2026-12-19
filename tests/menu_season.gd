extends SceneTree

const Race := preload("res://src/race/race.gd")
const Menu := preload("res://src/race/race_menu.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const VIEWPORT_SIZE := Vector2i(1280,720)
const FINISH_ORDER := [0,1,2,3,4,5]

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

func choose(key: String) -> void:
	var row := menu.find_row(key)
	if row==null:
		check(false,"Missing "+key+" on "+menu.page)
		return
	row.grab_focus()
	row.pressed.emit()

func focus_is(key: String) -> bool:
	var focused := root.gui_get_focus_owner()
	return focused!=null and focused.get_meta("key","")==key

func details_contain(fragment: String) -> bool:
	for child in menu.column.get_children():
		if child is Label and child.text.contains(fragment): return true
	return false

func check_details_layout() -> void:
	check(Vector2i(root.get_visible_rect().size)==VIEWPORT_SIZE,"Championship Details uses a 1280 × 720 viewport")
	for key in ["championship","round_setup","race_options","season_calendar","standings","history","championship_new","back"]:
		var row := menu.find_row(key)
		check(row!=null and menu.scroll.get_global_rect().encloses(row.get_global_rect()),key+" is visible at 720p")
	check(focus_is("championship") and details_contain(Profile.CIRCUITS.spa),"Details opens on the launch for the scheduled round")
	check(details_contain("Locked field and team · 11 cars") and details_contain("Round options · 3 laps"),
		"Details shows the locked field separately from round options")

func check_details_navigation() -> void:
	for target in ["season_calendar","standings","history"]:
		choose(target)
		check(menu.page==target,"Details opens "+target)
		menu.back()
		check(menu.page=="championship_details" and focus_is(target),"Back restores "+target+" in Details")
	choose("race_options")
	check(menu.heading.text=="Round options" and details_contain("Spa") and details_contain("free play"),
		"the round editor identifies the upcoming circuit and shared settings")
	check(menu.page=="race_options" and menu.find_row("grid_size")==null and menu.find_row("qualifying")!=null,
		"Active round options expose adjustable choices")
	check(menu.shown_value("time_of_day")=="Circuit default","Round options identify the scheduled circuit's default time")
	choose("qualifying")
	menu.back()
	check(menu.page=="championship_details" and focus_is("race_options") and details_contain("Qualifying first"),
		"Changing qualifying updates the round summary and Back restores Edit round options")

func check_replacement() -> void:
	var profile := race.profile
	var old_points: int = profile.season_points[0]
	check(not profile.season_differs() and old_points>0,"The active season has scored points and matches the selected field")
	choose("championship_new")
	check(menu.page=="replace_season_confirm" and focus_is("keep_season"),"Starting over with matching options defaults to Keep season")
	check(menu.confirmation_message.contains(Profile.CIRCUITS.spa) and menu.confirmation_message.contains("%d points" % old_points)
		and menu.confirmation_message.contains("Championship history"),"Confirmation names the next circuit, dropped points and retained history")
	choose("keep_season")
	race.menu_command("replace_season_confirm")
	check(menu.page=="championship_details" and focus_is("championship_new") and profile.season_round==2
		and profile.season_points[0]==old_points and not race.session_active,"Keeping the season restores focus and preserves progress")

	choose("championship_new")
	race.score_round(2,FINISH_ORDER,false)
	choose("replace_season_confirm")
	check(menu.page=="championship_details" and focus_is("championship_new") and profile.season_round==3
		and profile.season_points[0]>old_points and not race.session_active,"A confirmation opened before the season advanced is rejected")

	profile.options.grid_size = 22
	menu.refresh()
	choose("championship")
	check(menu.page=="new_season" and focus_is("championship_continue"),"The field mismatch still opens review with Continue focused")
	choose("championship_new")
	profile.options.grid_size = 11
	choose("replace_season_confirm")
	check(menu.page=="new_season" and focus_is("championship_new") and profile.season_round==3
		and not race.session_active,"Changing the replacement field invalidates a mismatch confirmation")
	menu.back()

	var recorded_rounds: Array = profile.championship_history[0].duplicate(true)
	choose("championship_new")
	choose("replace_season_confirm")
	check(race.championship and race.session_active and race.current_round==1 and race.mode=="qualify"
		and profile.circuit==Profile.SEASON[0] and profile.season_points==Profile.new_places()[0],
		"Confirming starts round one with the selected options and resets the active points")
	check(profile.championship_history==[recorded_rounds,[]],"The completed rounds remain in Championship history")

func run() -> void:
	root.size = VIEWPORT_SIZE
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://menu_season_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.circuit = "monza"
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	root.add_child(race)
	menu = race.menu
	choose("championship_details")
	check(menu.find_row("championship")!=null and menu.find_row("championship_new")==null,"A fresh profile offers its first season")
	choose("race_options")
	check(menu.find_row("grid_size")!=null,"Starting field size is adjustable before a season begins")
	menu.back()
	menu.back()

	race.profile.reset_season()
	race.score_round(1,FINISH_ORDER,false)
	menu.show_page("home")
	choose("championship_details")
	for frame in range(6): await process_frame
	check_details_layout()
	check_details_navigation()
	check_replacement()
	print("Championship menu failures: ",failures)
	quit(1 if failures else 0)
