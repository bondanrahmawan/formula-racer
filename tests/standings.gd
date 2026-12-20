extends SceneTree

# The championship standings page. With no round scored it is not offered. After rounds are
# scored, Championship details offers it with the player's place and points, and it lists every driver
# by points with the gap to the leader, wins and podiums, the player marked, and the next round.
# Back returns to the row that opened it. During a championship round the pause menu offers it
# too, and Back returns to the pause menu. After the last round it shows the final table and the
# champion. Nothing here saves.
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

func texts() -> String:
	var all := PackedStringArray()
	for item in race.menu.column.find_children("*","Label",true,false): all.append(item.text)
	for item in race.menu.column.find_children("*","Button",true,false): all.append(item.text)
	return "\n".join(all)

func press(prefix: String) -> void:
	for item in race.menu.rows():
		if item.text.begins_with(prefix):
			item.grab_focus()
			item.pressed.emit()
			return
	check(false,"missing menu row "+prefix)

func open_details() -> void:
	race.menu.show_page("home")
	race.menu.find_row("championship_details").pressed.emit()
	check(race.menu.page=="championship_details","Home opens Championship details")

func run() -> void:
	race = load("res://src/race/race.tscn").instantiate()
	var profile = race.profile
	profile.file = "user://standings_disposable_%d.cfg" % Time.get_ticks_usec()
	profile.persist = false
	root.add_child(race)
	profile.options = Profile.DEFAULTS.duplicate()
	profile.options.grid_size = 11
	profile.options.engine = 0.0
	profile.options.effects = 0.0
	profile.options.music = 0.0
	profile.championship_history.clear()
	profile.last_season = ""
	race.apply_options()
	profile.reset_season()
	open_details()
	check(race.menu.find_row("standings")==null,"no standings are offered before a round is scored")

	# Three rounds: rival 2 wins twice, the player wins once.
	race.current_round = 1
	race.score_round(1,[2,0,1,3,4,5],false)
	race.score_round(2,[0,2,3,1,4,5],false)
	race.score_round(3,[2,1,0,4,3,5],false)
	open_details()
	var row := ""
	for caption in race.menu.captions():
		if caption.begins_with("Championship standings"): row = caption
	print(row)
	check(row.contains("P2") and row.contains("22 points"),"Championship details offers the standings with your place and points")
	press("Championship standings")
	check(race.menu.page=="standings","it opens the standings")
	var page := texts()
	print(page)
	var names: Array[String] = []
	for i in profile.standings(): names.append(race.menu.standings_name(i))
	check(page.contains("After round 3 of %d" % Profile.SEASON.size()) and page.contains("Next   "+Profile.CIRCUITS[Profile.SEASON[3]]),"it says how many rounds are scored and which is next")
	check(page.find(names[0])<page.find(names[1]) and page.find(names[1])<page.find(names[2]),"drivers are listed by points")
	check(page.contains("\nYou\n") and page.contains("You are P2, 5 points behind the leader."),"the player is listed under their name, with the gap to the leader")
	profile.driver_name = "Kim"
	race.menu.show_page("standings")
	check(texts().contains("Kim   ·   you"),"a named player is marked as you")
	profile.driver_name = ""
	open_details()
	press("Championship standings")
	check(page.contains("Wins") and page.contains("Podiums"),"the table shows wins and podiums")
	press("Back")
	check(race.menu.page=="championship_details" and root.gui_get_focus_owner()==race.menu.find_row("standings"),"Back returns to the standings row in Championship details")
	race.menu.back()
	check(race.menu.page=="home" and root.gui_get_focus_owner()==race.menu.find_row("championship_details"),"Back returns to Championship details on Home")

	race.start_session("race")
	race.championship = true
	race.menu.championship = true
	var order: Array[int] = []
	order.assign(range(race.cars.size()))
	var before: Array = profile.season_places.duplicate(true)
	var projection := race.projected_championship(order)
	check(projection.contains("PROJECTED P1 · 32 PTS") and projection.contains("TIED"),"equal points and places use the projected finishing order")
	for i in order:
		race.cars[i].s = 1000.0-100.0*i
		race.cars[i].speed = 50.0
	race.clocks[0].penalty = 5.0
	check(race.projected_championship(order).contains("PROJECTED P2 · 27 PTS"),"live penalties can reverse the projected championship")
	race.clocks[0].penalty = 0.0
	race.elapsed = 10.0
	race.countdown = 0.0
	race.hud.visible = true
	race.refresh_hud()
	check(race.hud.gap_label.text.contains("PROJECTED P"),"the championship HUD shows the projection alongside race gaps")
	race.championship = false
	race.refresh_hud()
	check(not race.hud.gap_label.text.contains("PROJECTED"),"quick race keeps the ordinary gap panel")
	race.championship = true
	race.clocks[2].retired = "engine"
	order.erase(2)
	order.append(2)
	check(race.projected_championship(order).contains("PROJECTED P1 · 32 PTS"),"a retired championship leader earns no points")
	race.clocks[2].retired = ""
	check(profile.season_points[0]==22 and profile.season_places==before,"projections leave championship scores unchanged")
	race.open_pause()
	check(Array(race.menu.captions()).any(func(caption: String) -> bool: return caption.begins_with("Championship standings")),"the pause menu of a championship round offers the standings")
	press("Championship standings")
	check(race.menu.page=="standings" and texts().contains("After round 3"),"and opens them")
	press("Back")
	check(race.menu.page=="pause","Back returns to the pause menu")
	race.championship = false
	race.menu.championship = false
	press("Resume")

	for round in range(4,Profile.SEASON.size()+1): race.score_round(round,[2,1,0,3,4,5],false)
	open_details()
	check(Array(race.menu.captions()).any(func(caption: String) -> bool: return caption.begins_with("Last championship standings")),"after the last round Championship details offers the final standings")
	press("Last championship standings")
	check(texts().contains("Final standings   ·   Champion   "+race.menu.standings_name(2)),"they show the champion")
	print("Standings checks finished with %d failures" % failures)
	quit(1 if failures>0 else 0)
