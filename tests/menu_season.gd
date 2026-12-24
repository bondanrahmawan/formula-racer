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
		and profile.circuit==profile.season_order[0] and profile.circuit!="spa" and profile.season_points==Profile.new_places()[0],
		"Confirming starts round one with the selected options and resets the active points")
	check(profile.championship_history==[recorded_rounds,[]],"The completed rounds remain in Championship history")

func recorded_season(count: int, points: int) -> Array:
	var rows := []
	for round in range(1,count+1):
		rows.append({"round":round,"circuit":Profile.SEASON[round-1],"team":0,"leader":0,"previous":-1,"start":1,"finish":1,
			"stops":1,"penalty":0.0,"points":points,"total":points*round})
	return rows

func check_deletion() -> void:
	var profile := race.profile
	race.open_home()
	var first := recorded_season(13,25)
	var second := recorded_season(1,18)
	var third := recorded_season(3,15)
	profile.championship_history = [first.duplicate(true),second.duplicate(true),third.duplicate(true)]
	profile.season_round = 4
	profile.player_race_totals.recorded = 17
	profile.lap_records = {"spa":{}}
	var totals: Dictionary = profile.player_race_totals.duplicate(true)
	var records: Dictionary = profile.lap_records.duplicate(true)
	var points: Array = profile.season_points.duplicate()
	profile.persist = true
	choose("championship_details")
	choose("history")
	check(menu.history_index==2 and menu.find_row("delete_season")==null,"The season in progress has no delete button")
	race.menu_command("delete_season")
	check(menu.page=="history" and not profile.delete_season(2) and profile.championship_history.size()==3,"The season in progress is refused by the race and the profile")
	choose("previous_season")
	check(menu.history_index==1 and menu.find_row("delete_season")!=null and not focus_is("delete_season"),"An earlier season offers deletion without focusing it")
	race.session_active = true
	menu.show_page("history")
	check(menu.find_row("delete_season")==null,"No season can be deleted during a session")
	race.session_active = false
	menu.show_page("history")

	choose("delete_season")
	check(menu.page=="delete_season_confirm" and focus_is("keep_season") and menu.confirmation_message.contains("season 2 (1 round)")
		and menu.confirmation_message.contains("move up one number"),"Deletion asks first, names the season and defaults to Keep season")
	choose("keep_season")
	check(menu.page=="history" and menu.history_index==1 and focus_is("delete_season") and profile.championship_history.size()==3,"Keep season changes nothing")
	race.menu_command("delete_season_confirm")
	check(profile.championship_history.size()==3,"Deletion needs its confirmation page")
	choose("delete_season")
	menu.back()
	check(menu.page=="history" and profile.championship_history.size()==3,"Back also keeps the season")

	choose("delete_season")
	profile.championship_history[1][0].points = 1
	choose("delete_season_confirm")
	check(menu.page=="history" and profile.championship_history.size()==3,"A confirmation opened before the history changed is rejected")
	profile.championship_history[1][0].points = 18

	choose("delete_season")
	choose("delete_season_confirm")
	check(profile.championship_history==[first,third] and menu.page=="history" and menu.history_index==1
		and not focus_is("delete_season"),"Confirming removes only that season and shows the one in its place")
	check(profile.season_round==4 and profile.season_points==points and profile.player_race_totals==totals and profile.lap_records==records,
		"The season in progress, career totals and lap records are unchanged")
	var loaded := Profile.new()
	loaded.file = profile.file
	loaded.load_driver()
	check(loaded.championship_history==[first,third] and loaded.season_round==4,"The deletion is saved")
	menu.back()
	check(menu.page=="championship_details" and focus_is("history"),"Back still returns to the page that opened the history")

	profile.season_round = 0
	profile.season_points[0] = 45
	profile.last_season = "Last championship    P1 · 45 points"
	menu.show_page("championship_details")
	choose("history")
	choose("delete_season")
	choose("delete_season_confirm")
	check(profile.championship_history==[first] and menu.rounds_scored()==0 and profile.last_season=="",
		"Deleting the last finished season also removes its final standings")
	choose("delete_season")
	check(not menu.confirmation_message.contains("move up"),"The latest season has none after it to renumber")
	choose("delete_season_confirm")
	check(profile.championship_history.is_empty() and menu.page=="championship_details" and menu.find_row("history")==null
		and root.gui_get_focus_owner()!=null,"Deleting the only season leaves the empty history")
	profile.reset_season()
	check(profile.championship_history==[[]] and profile.season_round==1 and not profile.can_delete_season(0),"A new championship starts after everything is deleted")
	profile.persist = false
	profile.flush_io()
	for suffix in ["",".bak",".new",".bak.new"]:
		if FileAccess.file_exists(profile.file+suffix): DirAccess.remove_absolute(profile.file+suffix)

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
	race.profile.season_order = Profile.SEASON.duplicate()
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
	check_deletion()
	print("Championship menu failures: ",failures)
	quit(1 if failures else 0)
