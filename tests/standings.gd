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
	race.profile.season_order = Profile.SEASON.duplicate()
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
	race.championship = true
	race.awarded = false
	var projection := race.projected_championship(order)
	check(projection.place==1 and projection.points==32 and projection.lead==0,"equal points and places use the projected finishing order")
	for i in order:
		race.cars[i].s = 1000.0-100.0*i
		race.cars[i].speed = 50.0
	race.clocks[0].penalty = 5.0
	projection = race.projected_championship(order)
	check(projection.place==2 and projection.points==27 and projection.lead<0,"live penalties can reverse the projected championship")
	race.clocks[0].penalty = 0.0
	race.elapsed = 10.0
	race.countdown = 0.0
	race.hud.visible = true
	race.refresh_hud()
	check(not race.hud.gap_label.text.contains("PTS") and race.hud.gap_label.text.count("\n")<2,"the gap panel shows only the gaps in a championship round")
	check(race.radio.answer(10)==spoken_projection(),"the engineer gives the projected championship: "+race.radio.answer(10))
	check_race_hud()
	race.championship = false
	check(race.radio.answer(10)=="This race doesn't count towards a championship.","outside a championship the engineer has no projection")
	race.championship = true
	race.clocks[2].retired = "engine"
	order.erase(2)
	order.append(2)
	projection = race.projected_championship(order)
	check(projection.place==1 and projection.points==32,"a retired championship leader earns no points")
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

func spoken_projection() -> String:
	var now := race.projected_championship(race.ordered_grid())
	return "As it stands, P%d in the championship on %d points, %s." % [now.place,now.points,race.radio.championship_margin(now.lead,now.rival)]

# The race's own calls on the display: gap colours, control hints, the lap clock and the banner.
func check_race_hud() -> void:
	var hud := race.hud
	race.gap_trends.clear()
	race.gap_color(1,2.0,true)
	check(race.gap_color(1,2.05,true)==hud.CREAM,"a gap that holds stays plain")
	check(race.gap_color(1,1.8,true)==hud.AHEAD_GREEN,"closing on the car ahead is green")
	check(race.gap_color(1,2.1,true)==hud.BEHIND_RED,"the car ahead pulling away is red")
	race.gap_color(2,2.0,false)
	check(race.gap_color(2,1.8,false)==hud.BEHIND_RED,"the car behind closing is red")
	check(race.gap_color(2,2.1,false)==hud.AHEAD_GREEN,"the car behind dropping back is green")
	race.elapsed += race.GAP_HOLD+1.0
	check(race.gap_color(2,2.1,false)==hud.CREAM,"the colour goes once the gap has held")
	race.elapsed = 100.0
	race.clocks[0].lap_start = 60.0
	race.cars[0].speed = 50.0
	race.countdown = 0.0
	race.grid_intro = 0.0
	race.control.started_at = 0.0
	race.refresh_hud()
	check(hud.clock_label.text==Profile.clock_time(40.0),"a race times the lap under way: "+hud.clock_label.text)
	check(not hud.inputs_panel.visible and not hud.circuit_label.visible,"the hints and the circuit are hidden while racing")
	race.cars[0].speed = 0.0
	race.refresh_hud()
	check(hud.inputs_panel.visible and hud.inputs_label.text!="","the hints show for a stopped car")
	race.cars[0].speed = 50.0
	race.message = "GREEN FLAG - racing resumes"
	race.message_until = race.elapsed+2.5
	race.refresh_hud()
	check(hud.flag_label.text==race.message and hud.flag_panel.visible and not hud.message_panel.visible,"a green flag shows on the flag card only")
	race.message = "Save failed"
	race.clocks[0].penalty = 5.0
	race.refresh_hud()
	check(not hud.flag_panel.visible and hud.signal_label.text=="Save failed" and hud.message_panel.visible,"other news keeps the banner")
	check(hud.penalty_panel.visible and hud.penalty_label.text=="PENALTY +5 S" and not hud.condition_text.contains("PENALTY"),"a penalty has its own card")
	race.clocks[0].penalty = 0.0
	race.message_until = 0.0
	race.clocks[0].lap_start = 0.0
	race.elapsed = 10.0
	race.refresh_hud()
	check(not hud.penalty_panel.visible,"the penalty card goes with the penalty")
