extends SceneTree

# The podium after a race: who stands on it, that it plays once the results are final, that a
# key skips it, and that the results and the next session follow. Nothing is saved.
const Profile := preload("res://src/data/driver_profile.gd")
var race: Node
var failures := 0
var phase := ""
var ticks := 0

func _initialize() -> void:
	call_deferred("begin")

func buttons() -> Array:
	return Array(race.menu.captions())

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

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

func begin() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://podium_disposable_%d.cfg" % OS.get_process_id()
	race.profile.persist = false
	root.add_child(race)
	race.profile.season_order = Profile.SEASON.duplicate()
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.laps = 1
	race.profile.season_round = 0
	race.apply_options()
	race.select_circuit("monza",false)
	check(not race.podium_on,"headless runs leave the podium out unless a test turns it on")
	race.podium_on = true
	check_entries()
	race.start_session("race")
	phase = "race"
	physics_frame.connect(step)

# The top three that are still classified stand on the podium, in finishing order.
func check_entries() -> void:
	race.start_session("race")
	var count: int = race.cars.size()
	for i in range(count):
		race.clocks[i].finished_at = 100.0+(count-i)*1.5
	race.clocks[count-1].finished_at = -1.0
	race.clocks[count-1].retired = "engine"
	race.elapsed = 120.0
	check(race.start_podium() and race.podium.playing,"a race with classified cars starts the podium")
	check(not race.menu.visible and not race.hud.visible and race.bay.visible,"the podium hides the menu and the race display and shows the bay")
	check(race.podium.figures.size()==3 and race.podium.cars.size()==3,"three drivers and their cars are on the podium")
	var winner: String = race.driver_name(count-2)
	check(race.podium.name_tags[0].text==winner,"the winner stands on the top step, a retired car is left off")
	race.podium.animate(race.podium.DURATION*0.5)
	check(race.podium.trophy.visible and race.podium.figures[0].visible,"the winner lifts the trophy")
	race.podium.finish()
	check(not race.podium.playing and not race.podium.visible and not race.bay.visible,"the podium ends and leaves the bay")
	check(race.menu.visible and race.menu.page=="results","the results follow the podium")
	race.menu_command("home")
	race.profile.options.grid_size = 2
	race.apply_options()
	race.start_session("race")
	race.clocks[0].finished_at = 90.0
	race.clocks[1].retired = "accident"
	check(race.start_podium() and race.podium.figures.size()==1 and race.podium.steps[1].visible==false,"a field with one classified car shows one step")
	race.podium.finish()
	race.menu_command("home")
	race.profile.options.grid_size = Profile.DEFAULTS.grid_size
	race.apply_options()
	check_finale()
	check_scored_podium()
	race.start_session("trial")
	check(not race.start_podium(),"Time Trial has no podium")
	race.menu_command("home")
	race.profile.options.grid_size = Profile.DEFAULTS.grid_size
	race.apply_options()

# After the last round's race podium, the season's top three take the podium with their points.
func check_finale() -> void:
	race.start_session("race")
	var count: int = race.cars.size()
	race.championship = true
	race.menu.championship = true
	race.current_round = Profile.SEASON.size() - 1
	race.awarded = true
	race.profile.season_teams = race.team_ids.duplicate()
	race.profile.season_points = range(count)
	race.profile.season_points.fill(0)
	race.profile.season_points[2] = 180
	race.profile.season_points[0] = 150
	race.profile.season_points[4] = 120
	race.profile.season_places = Profile.new_places(count)
	race.profile.season_last_order = range(count)
	for i in range(count): race.clocks[i].finished_at = 100.0+i*1.5
	check(race.start_podium() and not race.podium.finale and not race.finale_due,"a round before the last has the race podium and no finale")
	race.podium.finish()
	check(race.menu.visible and race.menu.page=="results","without a finale the results follow the race podium")
	check(not buttons().has("Championship finale   ›"),"a round before the last offers no finale")
	race.current_round = Profile.SEASON.size()
	# The season so far: one round saved before the top three were kept, then scored rounds.
	race.profile.championship_history = [[
		{"round":1,"circuit":Profile.SEASON[0],"team":race.team_ids[0],"start":1,"finish":2,"stops":0,"penalty":0.0,"points":7,"total":7,"previous":-1,"leader":race.team_ids[2]},
		{"round":2,"circuit":Profile.SEASON[1],"team":race.team_ids[0],"start":1,"finish":1,"stops":0,"penalty":0.0,"points":10,"total":17,"previous":race.team_ids[2],"leader":race.team_ids[0],"podium":[race.team_ids[0],race.team_ids[2],race.team_ids[4]]}]]
	race.update_results()
	check(race.start_podium() and not race.podium.finale and race.finale_due,"the last round's race podium comes first")
	race.podium.finish()
	check(not race.podium.playing and race.menu.visible and race.menu.page=="results" and race.menu.report.contains("Championship after round"),"the race results follow the last round's podium, before the finale")
	check(buttons()[0]=="Championship finale   ›","the race results offer the championship finale first")
	race.menu_command("finale")
	check(race.podium.playing and race.podium.finale and not race.menu.visible and race.bay.visible,"the championship finale plays from the race results")
	check(race.podium.name_tags[0].text==race.driver_name(2)+"   ·   180 pts" and race.podium.name_tags[1].text.ends_with("150 pts") and race.podium.name_tags[2].text.ends_with("120 pts"),"the season's top three stand on the finale podium with their points")
	check(race.podium.subtitle.text.contains("Champion "+race.driver_name(2)) and race.podium.title.text=="CHAMPIONSHIP","the finale names the champion")
	race.podium.animate(race.podium.DURATION)
	check(race.podium.playing and race.podium.trophy.scale.x>1.0,"the finale runs longer than a race podium, with a bigger trophy")
	race.podium.finish()
	check(not race.podium.playing and race.menu.visible and race.menu.page=="season_final" and not race.bay.visible,"the championship table follows the finale")
	var table: String = race.menu.season_report
	print(table.replace("	"," | "))
	check(table.contains("Round	Circuit	P1	P2	P3") and table.contains("2	%s	%s	%s	%s" % [Profile.CIRCUITS[Profile.SEASON[1]],race.profile.shown_name(),race.driver_name(2),race.driver_name(4)]),"the championship table lists each round's top three")
	check(table.contains("1	%s	—	—	—" % Profile.CIRCUITS[Profile.SEASON[0]]),"a round saved without its top three shows dashes")
	check(table.begins_with("Pos	Driver	Points	Wins	Podiums\n1	%s	180" % race.driver_name(2)) and race.menu.summary.begins_with("Champion "+race.driver_name(2)),"the championship table opens with the final standings and names the champion")
	check(not buttons().has("Championship finale   ›") and buttons().has("Main menu"),"the finale is not offered twice")
	check_pictures()
	race.menu.back()
	check(not race.session_active and race.menu.page=="home","Back from the championship table goes to the main menu")
	race.profile.season_round = 0
	race.profile.championship_history = []

# Save podium picture keeps a clean picture of the podium; F12 during the show does not skip it.
func check_pictures() -> void:
	var folder := OS.get_user_data_dir().path_join("podium_test_pictures")
	race.podium.picture_dir = folder
	var corner: Button = race.menu.picture_button
	check(not corner.visible,"without a picture there is nothing to save")
	var picture := Image.create(32,18,false,Image.FORMAT_RGBA8)
	picture.fill(Color("#ffcb64"))
	race.podium_picture = picture
	race.menu.picture_ready = true
	race.menu.show_page(race.menu.page)
	check(corner.visible and race.menu.find_row("podium_picture")!=null,
		"the corner camera and the accessible Save podium picture action are both available")
	check(corner.text=="" and corner.icon!=null and corner.focus_mode==Control.FOCUS_NONE,"the corner button shows only its camera icon")
	var style: StyleBoxFlat = corner.get_theme_stylebox("normal")
	check(style.bg_color.a<0.5,"the corner button is see-through")
	var right_edge := corner.offset_right
	corner.mouse_entered.emit()
	check(corner.text.begins_with("Save podium picture") and corner.offset_right==right_edge and corner.offset_left<right_edge-100.0,"pointing at it names it, widening to the left in the corner")
	corner.mouse_exited.emit()
	check(corner.text=="","the name goes when the pointer leaves")
	corner.pressed.emit()
	var saved: String = race.last_picture_path
	check(FileAccess.file_exists(saved) and saved.get_file().begins_with("championship-"),"the picture is saved as a PNG named after the show")
	check(race.menu.picture_note=="Saved  "+saved.get_file(),"the note names only the file")
	var loaded := Image.load_from_file(saved)
	check(loaded!=null and loaded.get_size()==Vector2i(32,18),"the saved picture is the clean podium picture")
	check(race.menu.picture_label.visible and race.menu.picture_label.text==race.menu.picture_note,"where the picture went shows under the button")
	key(KEY_F12)
	check(race.last_picture_path!=saved and FileAccess.file_exists(race.last_picture_path) and race.menu.page=="season_final","F12 saves another picture without overwriting the first or leaving the page")
	var sheet: Button = race.menu.results_button
	check(sheet.visible and sheet.text=="" and sheet.icon!=null and sheet.offset_top>corner.offset_top+40.0,"a second corner button, under the camera, saves the results with the podium")
	sheet.mouse_entered.emit()
	check(sheet.text.begins_with("Save results picture") and sheet.offset_right==right_edge,"pointing at it names it")
	sheet.mouse_exited.emit()
	var shifted := InputEventKey.new()
	shifted.physical_keycode = KEY_F12
	shifted.keycode = KEY_F12
	shifted.shift_pressed = true
	shifted.pressed = true
	Input.parse_input_event(shifted)
	Input.flush_buffered_events()
	check(race.menu.picture_note=="The picture could not be saved." and race.menu.page=="season_final","Shift+F12 asks for the results picture, which a headless run cannot draw")
	check(race.podium.save_picture(picture,"results").get_file().begins_with("championship-results-"),"the results picture is named apart from the podium picture")
	race.menu.show_page("pause")
	check(not corner.visible and not sheet.visible,"the corner buttons are only on the results and the championship table")
	race.menu.show_page("season_final")
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

# Scoring a round keeps its top three by team, leaving out a car that retired.
func check_scored_podium() -> void:
	var count: int = race.profile.season_teams.size()
	race.profile.season_round = 1
	race.profile.season_points = range(count)
	race.profile.season_points.fill(0)
	race.profile.season_places = Profile.new_places(count)
	race.profile.championship_history = [[]]
	race.score_round(1,[3,0,1,2,4,5].slice(0,count),false,[3])
	var row: Dictionary = race.profile.championship_history[-1][-1]
	check(row.podium==[race.profile.season_teams[0],race.profile.season_teams[1],race.profile.season_teams[2]],"a scored round keeps its top three, without a retired car")
	race.profile.season_round = 0
	race.profile.championship_history = []

func step() -> void:
	ticks += 1
	match phase:
		"race":
			# After the start every car crosses the line together; the results then wait for none.
			if ticks==60*7:
				for i in range(race.cars.size()): race.clocks[i].finished_at = race.elapsed-i*0.1
			if race.podium.playing:
				check(race.finished and race.get_tree().paused,"the podium plays once the results are final, with the race paused")
				check(race.podium.award_car!=null and race.podium.award_name.text==race.menu.driver_of_the_day.name,
					"the ceremony opens with the same award recipient as the final results")
				phase = "skip"
				ticks = 0
			elif ticks>60*40:
				check(false,"the podium starts within 40 s")
				finish()
		"skip":
			if ticks==2:
				key(KEY_SPACE)
				check(race.podium.playing,"a key at the very start does not skip the podium")
			if ticks==40:
				key(KEY_F12)
				check(race.podium.playing and race.podium.taking,"F12 takes a picture without skipping the podium")
				check(race.podium.hint_layer.visible==false,"the key hint is hidden for the picture")
				race.open_pause()
				check(race.podium.playing and not race.menu.visible,"leaving the window during the podium does not open the pause menu over it")
			if ticks==60:
				key(KEY_SPACE)
				check(race.podium.playing and race.podium.award_car==null,"skipping the award reveals the normal podium")
			if ticks==105:
				key(KEY_SPACE)
				check(not race.podium.playing and race.menu.page=="results" and race.menu.visible,"a key skips the podium to the results")
				race.menu_command("home")
				check(not race.podium.visible and not race.session_active,"leaving the results clears the podium")
				finish()

func finish() -> void:
	quit(1 if failures else 0)
