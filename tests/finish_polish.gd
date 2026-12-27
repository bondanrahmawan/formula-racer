extends SceneTree

# The finishing work: championship scoring and its tie-break, retiring from a round, results
# held until every car is classified, controller Start pausing everywhere, control hints that
# follow the device, the side-by-side markers, the circuit picker and first focus, the results
# tables and Time Trial debrief, sector timing, frame settings, the export setup, the logo and
# menu sounds, the landmarks, a round the game ended during, and a season whose field or team
# changed. Only a scratch file is saved.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Timing := preload("res://src/race/lap_timing.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const TEST_FILE := "user://finish_polish_test_driver.cfg"
var race: Race
var failures := 0
var phase := ""
var ticks := 0

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func buttons() -> Array:
	return Array(race.menu.captions())

func press(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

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

func fresh_profile() -> void:
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.profile.options.laps = 1
	race.profile.season_order = Profile.SEASON.duplicate()
	race.profile.season_round = 0
	race.profile.season_points = Profile.new_places()[0]
	race.profile.season_places = Profile.new_places()
	race.profile.last_season = ""
	race.profile.best_laps.clear()
	race.profile.best_traces.clear()
	race.profile.player_race_history.clear()
	race.apply_options()

func begin() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://finish_polish_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	root.add_child(race)
	race.random_faults = false
	race.profile.season_order = Profile.SEASON.duplicate()
	fresh_profile()
	race.select_circuit("monza",false)
	race.start_rng.seed = 1
	if OS.get_cmdline_user_args().has("safeguards_only"):
		check_season_change()
		race.profile.options.qualifying = false
		race.menu_command("championship")
		phase = "retire"
		physics_frame.connect(step)
		return
	if OS.get_cmdline_user_args().has("stats_only"):
		check_menu()
		quit(1 if failures else 0)
		return
	check_team_preview()
	if OS.get_cmdline_user_args().has("selector_only"):
		quit(1 if failures else 0)
		return
	check_team_grid()
	race.select_circuit("monza",false)
	check_tie_break()
	check_menu()
	check_timing()
	check_tables()
	check_settings()
	check_landmarks()
	check_interrupted()
	check_season_change()
	race.select_circuit("monza",false)
	race.menu_command("home")
	race.menu_command("championship")
	phase = "retire"
	physics_frame.connect(step)

func open_team_picker() -> void:
	var menu := race.menu
	if menu.page!="garage":
		menu.show_page("home")
		menu.find_row("garage").pressed.emit()
	menu.find_row("team").pressed.emit()

func check_team_preview() -> void:
	var player := race.cars[0]
	var roster := race.team_ids.duplicate()
	var saved_team: int = race.profile.options.team
	for mode in [Window.MODE_WINDOWED,Window.MODE_MAXIMIZED]:
		if DisplayServer.get_name()!="headless":
			root.mode = mode
			if mode==Window.MODE_WINDOWED: root.size = Vector2i(1013,637)
		var before := root.size
		var old_mode := root.mode
		open_team_picker()
		var rows := race.menu.column.get_children().filter(func(row: Node) -> bool: return row is Button)
		var team := (saved_team+1)%Profile.Teams.NAMES.size()
		rows[team].mouse_entered.emit()
		check(player.shell.mesh==player.Body.get_mesh(team),"hover previews the team's bodywork")
		rows[(team+1)%Profile.Teams.NAMES.size()].grab_focus()
		check(player.paint_material.albedo_color==Color(Profile.Teams.BASE[(team+1)%Profile.Teams.NAMES.size()]),"moving focus changes the showroom livery")
		check(race.profile.options.team==saved_team and race.team_ids==roster,"browsing preserves the saved team and entrants")
		race.menu.back()
		check(player.shell.mesh==player.Body.get_mesh(saved_team),"Back restores the selected team car")
		open_team_picker()
		rows = race.menu.column.get_children().filter(func(row: Node) -> bool: return row is Button)
		rows[team].pressed.emit()
		check(race.team_ids[0]==team and race.menu.page=="garage","confirming commits the previewed team and returns to the garage")
		if DisplayServer.get_name()!="headless":
			race.apply_options()
			check(old_mode==mode and root.mode==old_mode and root.size==before,"the selector preserves the window size and mode")
		open_team_picker()
		rows = race.menu.column.get_children().filter(func(row: Node) -> bool: return row is Button)
		rows[saved_team].pressed.emit()

func check_team_grid() -> void:
	const Teams = Profile.Teams
	for team in range(Teams.NAMES.size()):
		open_team_picker()
		for item in race.menu.column.get_children():
			if item is Button and item.text==Teams.NAMES[team]:
				item.pressed.emit()
				break
		check(race.team_ids[0]==team and race.menu.page=="garage","choose "+Teams.NAMES[team]+" from the garage")
	race.menu.show_page("race_options")
	for step_index in range(10):
		for item in race.menu.column.get_children():
			if item is Button and item.text.begins_with("Cars including you"):
				item.pressed.emit()
				break
		var count: int = race.profile.options.grid_size
		check(count in Teams.FIELDS and Teams.valid(race.team_ids,count,2) and race.cars.size()==count,"two cars a team at most for a field of %d cars" % count)
	race.profile.options.grid_size = 11
	race.profile.options.qualifying = true
	race.menu_command("race")
	race.finish_qualifying()
	check(race.grid_order.size()==11,"qualifying ranks eleven entrants")
	race.menu_command("start_race")
	check(race.cars.all(func(car: Node3D) -> bool: return car.visible),"all qualified cars take the start")
	race.menu_command("home")
	race.profile.options.qualifying = false
	race.menu_command("championship")
	check(race.cars.size()==11 and race.clocks.size()==11,"eleven cars start the championship")
	for car in race.cars:
		check(car.s<Track.LINE,"every grid slot starts behind the timing line")
	race.menu_command("home")
	race.profile.options.grid_size = 2
	race.profile.options.team = 0
	race.menu_command("race")
	check(race.cars.size()==2,"a two-car quick race uses its own field")
	race.menu_command("home")
	race.menu_command("championship")
	check(race.menu.page=="new_season" and not race.session_active,"continuing after the field changed asks first")
	race.menu_command("championship_continue")
	check(race.cars.size()==11 and race.team_ids[0]==10,"continuing the season restores all teams and the player seat")
	race.menu_command("home")
	var saved := race.profile
	var original_file := saved.file
	saved.file = TEST_FILE
	saved.persist = true
	saved.save_driver()
	var loaded := Profile.new()
	loaded.file = TEST_FILE
	loaded.load_driver()
	check(loaded.season_teams==saved.season_teams and loaded.season_points==saved.season_points and loaded.season_places==saved.season_places,"championship field and results survive a reload")
	var legacy := ConfigFile.new()
	legacy.set_value("championship","round",3)
	legacy.set_value("championship","points",[10,7,5,3,2,1])
	legacy.save(TEST_FILE)
	loaded = Profile.new()
	loaded.file = TEST_FILE
	loaded.load_driver()
	check(loaded.season_round==3 and loaded.season_teams.size()==6 and loaded.season_points[1]==7,"a legacy six-car season retains its round and points")
	saved.persist = false
	saved.file = original_file
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(TEST_FILE+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE+suffix))
	fresh_profile()

func check_tie_break() -> void:
	var profile := race.profile
	profile.season_points = [12,0,0,12,0,12,0,0,0,0,0]
	profile.season_places = Profile.new_places()
	profile.season_places[0] = [1,0,1,0,0,0,0,0,0,0,0]
	profile.season_places[3] = [1,1,0,0,0,0,0,0,0,0,0]
	profile.season_places[5] = [1,0,1,0,0,0,0,0,0,0,0]
	profile.season_last_order = [5,1,2,3,4,0,6,7,8,9,10]
	var table := profile.standings()
	check(table[0]==3,"equal points go to the driver with more of the next-best finishes")
	check(table[1]==5 and table[2]==0,"identical finishes go to the driver ahead in the latest round")
	profile.reset_season()
	check(profile.season_round==1 and profile.season_points.max()==0 and profile.season_places[3][0]==0,"a new championship clears points and finishes")
	profile.season_round = 0

func check_menu() -> void:
	race.menu.show_page("home")
	check(race.menu.first_button.text.begins_with("Quick Race"),"Quick Race has first focus on the main menu")
	check(race.menu.column.get_child(0) is Control and not race.menu.column.get_child(0) is Label,"the main menu shows the logo")
	race.profile.season_round = 3
	race.menu.visible = false
	race.menu.show_page("home")
	check(root.gui_get_focus_owner()==race.menu.find_row("championship") and race.menu.rows()[3]==race.menu.find_row("championship"),"a championship in progress has first focus and keeps its place")
	race.profile.season_round = 0
	race.menu.show_page("circuits")
	var shown := buttons()
	check(shown.size()==Profile.CIRCUITS.size()+3 and shown[0].begins_with("Monza") and shown[0].contains("Selected")
		and race.menu.find_row("circuit_jump")!=null and race.menu.find_row("circuit_stats").text.begins_with("Stats for Monza"),
		"the circuit picker lists every circuit, marks the selection and offers Jump, Stats and Back")
	check(race.menu.outlines.size()==Profile.CIRCUITS.size() and race.menu.outlines.values().all(func(points: PackedVector2Array) -> bool: return points.size()>20),"every circuit has an outline")
	var before := race.track.get_instance_id()
	var spa := race.menu.find_row("circuit_spa")
	spa.grab_focus()
	var stats := race.menu.find_row("circuit_stats")
	check(stats.text.begins_with("Stats for Spa"),"the stats action follows circuit focus")
	stats.grab_focus()
	press(JOY_BUTTON_A)
	check(race.menu.page=="circuit_stats" and race.menu.stats_circuit=="spa" and race.profile.circuit=="monza"
		and race.track.get_instance_id()==before,"opening focused-circuit stats with controller A builds no track and keeps the selection")
	check(race.menu.column.get_children().any(func(node: Node) -> bool: return node is Label and node.text=="No recent race results for this circuit."),
		"circuit stats have an empty-results state")
	key(KEY_ESCAPE)
	check(race.menu.page=="circuits" and root.gui_get_focus_owner()==race.menu.find_row("circuit_spa")
		and race.menu.card_name.text==Profile.CIRCUITS.spa,"Back restores focus and the original circuit preview")
	race.menu.find_row("circuit_suzuka").grab_focus()
	press(JOY_BUTTON_Y)
	check(race.menu.page=="circuit_stats" and race.menu.stats_circuit=="suzuka","controller Y opens stats directly from a later circuit row")
	press(JOY_BUTTON_B)
	check(race.menu.page=="circuits" and root.gui_get_focus_owner()==race.menu.find_row("circuit_suzuka"),
		"controller B restores the circuit focused when its stats opened")
	key(KEY_S)
	check(race.menu.page=="circuit_stats" and race.menu.stats_circuit=="suzuka","the S key opens the same focused circuit stats")
	key(KEY_ESCAPE)
	race.menu_command("circuit_monza")
	check(race.track.get_instance_id()==before and race.menu.page=="home","choosing the current circuit loads nothing")
	race.menu_command("circuit_spa")
	check(race.profile.circuit=="spa" and race.track.length_m>7000,"choosing a circuit loads it once")
	race.select_circuit("monza",false)
	check(Sound.ui_sample("move").data.size()>0 and Sound.ui_sample("confirm").data.size()>0,"the menu has sounds")
	check(str(ProjectSettings.get_setting("gui/theme/custom_font",""))=="res://assets/ui_font.tres","the interface uses the game font")

func check_timing() -> void:
	# A 2000 m lap at 50 m/s from the line at 0: gates every 100 m.
	var clock := Timing.new()
	var t := 0.0
	var s := -10.0
	var dt := 0.1
	for k in range(900):
		t += dt
		var previous := s
		s += 5.0
		clock.advance(previous,s,0.0,2000.0,t,dt)
	check(clock.lap_times.size()==2 and absf(clock.lap_times[0]-40.0)<0.01,"each completed lap time is kept")
	check(absf(clock.best_sectors[0]-14.0)<0.01 and absf(clock.best_sectors[1]-14.0)<0.01 and absf(clock.best_sectors[2]-12.0)<0.01,"sectors split the lap at 35% and 70%")
	check(absf(clock.ideal_lap()-40.0)<0.01 and absf(clock.fastest_lap()-40.0)<0.01,"the ideal and fastest laps add up")
	clock.lap_times[0] = 38.0
	clock.lap_clean[0] = false
	check(clock.fastest_lap()==40.0,"a quicker invalid lap cannot replace a clean lap")
	clock.lap_clean[1] = false
	check(clock.fastest_lap()==0.0,"no fastest lap when all laps are invalid")

func check_tables() -> void:
	race.mode = "trial"
	race.start_session("trial")
	var clock := race.clocks[0]
	clock.session_best = 61.0
	clock.best_lap_sectors = PackedFloat32Array([21.0,22.0,18.0])
	clock.best_sectors = PackedFloat32Array([20.8,22.0,18.0])
	race.profile.best = 61.5
	var bins := floori(race.track.length_m/Race.TRACE_BIN)
	race.trial_reference = PackedFloat32Array()
	race.session_trace = PackedFloat32Array()
	for k in range(bins):
		var along := float(k)/bins
		race.trial_reference.append(61.5*along)
		# The session lap loses 0.4 s around a fifth of the lap, then gains 0.9 s later on.
		race.session_trace.append(61.0*along+0.4*smoothstep(0.18,0.24,along)-0.9*smoothstep(0.6,0.68,along))
	race.trial_reference_best = 61.5
	var debrief := race.trial_debrief()
	print(debrief.replace("\t"," | "))
	check(debrief.contains("Ideal lap") and debrief.contains("Sector\tBest lap\tBest sector\tTo personal best"),"the Time Trial debrief has the ideal lap and a sector table")
	check(debrief.contains("Most time gained") and debrief.contains("Most time lost"),"the debrief names where time was gained and lost")
	race.finish_session()
	check(race.menu.page=="results" and not race.menu.details.find_children("*","GridContainer",true,false).is_empty(),"the results draw the sector table as a grid")
	race.menu_command("home")
	race.start_session("race")
	for i in range(race.cars.size()):
		race.clocks[i].finished_at = 100.0+i*2.5
		race.clocks[i].lap_times = PackedFloat32Array([100.0+i*2.5])
		race.clocks[i].lap_clean.append(i==0)
	race.clocks[2].lap_times = PackedFloat32Array([98.0])
	race.clocks[4].penalty = 5.0
	race.elapsed = 120.0
	race.menu.show_page("results")
	race.update_results()
	print(race.menu.report.replace("\t"," | "))
	check(race.menu.report.contains("+2.500") and race.menu.report.contains("fastest lap") and race.menu.report.contains("incl. +5 s"),"race results show gaps, the fastest lap and penalties")
	var grid: GridContainer = race.menu.details.find_children("*","GridContainer",true,false)[0]
	var time_cell: Label = grid.get_child(grid.columns*2+2)
	check(grid.columns==7 and time_cell.horizontal_alignment==HORIZONTAL_ALIGNMENT_RIGHT,"result times line up in a right-aligned column")
	check(race.menu.report.contains("Top"+race.menu.CELL_BREAK+"km/h") and race.menu.report.contains("Avg"+race.menu.CELL_BREAK+"km/h") and race.menu.report.contains("\t"+race.kmh(race.track.length_m/100.0,1)+"\t"),"race results show each car's top and average speed")
	race.clocks[0].penalty = 4.0
	race.clocks[1].finished_at = -1.0
	race.update_results()
	check(race.menu.summary_row.text.begins_with("P1 of "),"the headline shows the provisional leader")
	race.clocks[1].finished_at = 102.5
	race.update_results()
	check(race.menu.summary_row.text.begins_with("P2 of "),"a later finisher ahead on corrected time updates the visible headline")
	race.hand_to_remote(2)
	var report: Dictionary = JSON.parse_string(JSON.stringify(race.timing(0)))
	race.apply_timing(2,report)
	check(race.clocks[2].fastest_lap()==100.0,"a remote clean lap qualifies for fastest lap")
	report.erase("clean")
	race.apply_timing(2,report)
	check(race.clocks[2].fastest_lap()==0.0,"missing remote validity cannot reuse an earlier clean flag")
	race.hand_to_ai(2)
	race.clocks[0].lap_clean[0] = false
	race.update_results()
	check(not race.menu.report.contains("fastest lap"),"results omit the award when nobody drove a clean lap")
	race.menu_command("home")

func check_settings() -> void:
	race.profile.options.frame_limit = 2
	race.profile.options.fps_counter = true
	race.apply_options()
	check(Engine.max_fps==60 and race.hud.fps_enabled,"the frame limit and frame counter apply")
	race.menu.show_page("settings")
	race.menu.find_row("graphics").pressed.emit()
	check(buttons().has("Frame limit    60 FPS"),"Graphics offers the frame limit")
	race.menu.back()
	race.menu.find_row("hud").pressed.emit()
	check(buttons().has("Frame counter    On"),"HUD offers the frame counter")
	check(buttons().has("Clock    On") and race.wall_clock.visible,"HUD offers the clock, on by default")
	race.profile.options.wall_clock = false
	race.apply_options()
	check(not race.wall_clock.visible,"turning the clock off hides it")
	race.profile.options.wall_clock = true
	race.apply_options()
	check(race.wall_clock.visible and race.wall_clock.time_label.text.length()==5,"the clock shows hours and minutes")
	race.profile.options.frame_limit = 0
	race.profile.options.fps_counter = false
	race.apply_options()
	check(Engine.max_fps==0,"VSync leaves the frame rate uncapped by the engine")
	check(str(ProjectSettings.get_setting("application/config/icon",""))=="res://assets/icon.svg" and FileAccess.file_exists("res://assets/icon.ico") and FileAccess.file_exists("res://export_presets.cfg"),"the game has an icon and a Windows export preset")

func check_landmarks() -> void:
	for id in ["imola","interlagos","silverstone"]:
		race.select_circuit(id,false)
		# Landmarks are merged into the scenery, so the track keeps where each one stands.
		var marks: Array[Vector3] = race.track.landmark_spots
		print(id," landmarks: ",marks.size())
		check(marks.size()>=2,"%s has a landmark at a braking approach" % id)
		var clear := marks.all(func(spot: Vector3) -> bool: return race.track.clear_of_road(spot,12.0))
		check(clear,"%s landmarks stand clear of the road" % id)

func check_interrupted() -> void:
	var saved := Profile.new()
	saved.file = TEST_FILE
	saved.season_round = 3
	saved.running_round = 3
	saved.running_order = [2,0,1,3,4,5,6,7,8,9,10]
	saved.save_driver()
	var loaded := Profile.new()
	loaded.file = TEST_FILE
	loaded.load_driver()
	check(loaded.running_round==3 and loaded.running_order==[2,0,1,3,4,5,6,7,8,9,10] and not loaded.running_finished,"a running championship race is kept in the save")
	for suffix in ["",".bak",".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE+suffix))
	var profile := race.profile
	profile.season_round = 3
	profile.season_points = Profile.new_places()[0]
	profile.season_places = Profile.new_places()
	profile.running_round = 3
	profile.running_order = [2,0,1,3,4,5,6,7,8,9,10]
	profile.running_finished = false
	var notice := race.score_interrupted_round()
	check(notice.begins_with("Retired from round 3") and profile.season_points==[0,7,10,5,3,2,1,0,0,0,0] and profile.season_round==4 and profile.running_round==0,"a race the game ended during is scored as a retirement on the next launch")
	check(race.score_interrupted_round()=="" and profile.season_points[2]==10,"that round is scored only once")
	profile.season_points = Profile.new_places()[0]
	profile.running_round = 4
	profile.running_finished = true
	race.score_interrupted_round()
	check(profile.season_points==[7,5,10,3,2,1,0,0,0,0,0] and profile.season_round==5,"a player who had finished keeps the place")
	profile.running_round = 2
	check(race.score_interrupted_round()=="" and profile.season_round==5,"a mark from another round is ignored")
	profile.season_round = 0
	profile.season_points = Profile.new_places()[0]
	profile.season_places = Profile.new_places()
	profile.running_round = 0

# A season keeps the field and team it started with. Continuing it after Race options or Team
# car changed offers a new championship; leaving a round's qualifying keeps its weather; and
# after leaving a championship the display no longer names the round.
func check_season_change() -> void:
	var profile := race.profile
	var menu := race.menu
	var options := profile.options.duplicate()
	profile.options.grid_size = 11
	profile.options.qualifying = true
	profile.options.weather = 2
	profile.season_round = 0
	race.menu_command("home")
	race.menu_command("championship")
	check(race.mode=="qualify" and race.current_round==1 and race.hud.circuit_label.text.contains("ROUND 1"),"a round's display names the round")
	var weather := [race.session_wet,race.session_air_offset,race.session_wind]
	var same := true
	for attempt in range(5):
		race.menu_command("home")
		race.menu_command("championship")
		same = same and race.current_round==1 and weather==[race.session_wet,race.session_air_offset,race.session_wind]
	check(same,"leaving a round's qualifying keeps the round and its weather")
	race.menu_command("home")
	race.menu_command("trial")
	check(not race.hud.circuit_label.text.contains("ROUND"),"after the championship the display shows only the circuit")
	race.menu_command("home")
	check(not profile.season_differs(),"unchanged options continue the season")
	profile.options.grid_size = 22
	check(profile.season_differs() and menu.championship_hint().contains("11 cars"),"a changed field is told on the Championship row")
	race.menu_command("championship")
	check(menu.page=="new_season" and not race.session_active and Array(menu.captions()).any(func(text: String) -> bool: return text.begins_with("New championship") and text.contains("22 cars")),"continuing after a field change offers a new championship")
	menu.back()
	check(menu.page=="home" and profile.season_round==1 and profile.season_teams.size()==11,"Back from the offer keeps the season")
	race.menu_command("championship_continue")
	check(race.session_active and race.current_round==1 and race.cars.size()==11,"Continue keeps the season's field")
	race.menu_command("home")
	profile.options.team = (int(profile.season_teams[0])+1)%Profile.Teams.NAMES.size()
	race.menu_command("championship")
	check(menu.page=="new_season","a changed team also offers a new championship")
	menu.find_row("championship_new").grab_focus()
	press(JOY_BUTTON_A)
	check(menu.page=="replace_season_confirm" and root.gui_get_focus_owner()==menu.find_row("keep_season"),"replacing a season defaults to keeping it")
	press(JOY_BUTTON_B)
	check(menu.page=="new_season" and root.gui_get_focus_owner()==menu.find_row("championship_new") and profile.season_teams.size()==11,"cancel keeps the original field and returns to the replacement row")
	press(JOY_BUTTON_A)
	if menu.page!="replace_season_confirm":
		check(false,"the season replacement confirmation can be reopened")
		return
	menu.find_row("replace_season_confirm").grab_focus()
	press(JOY_BUTTON_A)
	check(race.current_round==1 and race.cars.size()==22 and race.team_ids[0]==profile.options.team and profile.season_points.size()==22,"New championship starts with the options' field and team")
	race.menu_command("home")
	profile.options = options
	profile.season_round = 0
	profile.season_points = Profile.new_places()[0]
	profile.season_places = Profile.new_places()
	profile.round_weather = {}
	race.apply_options()
	race.menu_command("home")

func step() -> void:
	ticks += 1
	match phase:
		"retire":
			if ticks==60*7:
				check(race.countdown<=0 and race.session_active,"the championship round is racing")
				race.open_pause()
				race.menu.find_row("retire").grab_focus()
				press(JOY_BUTTON_A)
				check(race.menu.page=="retire_confirm" and root.gui_get_focus_owner()==race.menu.find_row("keep_racing"),"retirement defaults to keeping the round")
				key(KEY_ESCAPE)
				check(race.menu.page=="pause" and root.gui_get_focus_owner()==race.menu.find_row("retire") and race.profile.season_round==1 and not race.awarded,"cancel retirement restores pause without scoring")
				press(JOY_BUTTON_A)
				if race.menu.page!="retire_confirm":
					check(false,"retirement can be reopened")
					finish()
					return
				race.menu.find_row("retire_confirm").grab_focus()
				press(JOY_BUTTON_A)
				var points: Array = race.profile.season_points
				check(points[0]==0 and points.reduce(func(a,b): return a+b)==28,"retiring scores nothing and the rivals score by running order")
				check(race.profile.season_round==2 and race.menu.notice.begins_with("Retired"),"retiring moves the championship on")
				if OS.get_cmdline_user_args().has("safeguards_only"):
					finish()
					return
				fresh_profile()
				race.select_circuit("monza",false)
				race.menu_command("championship")
				phase = "close"
				ticks = 0
		"close":
			if ticks==60*7:
				check(race.countdown<=0 and race.session_active,"the second championship round is racing")
				check(race.profile.running_round==1 and race.profile.running_order.size()==11 and not race.profile.running_finished,"the running championship race is marked for saving")
				race.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
				check(race.profile.running_round==0,"scoring the round clears the mark")
				var points: Array = race.profile.season_points
				check(race.awarded and points[0]==0 and points.reduce(func(a,b): return a+b)==28 and race.profile.season_round==2,"closing the window mid-race scores the round as a retirement")
				race.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
				check(race.profile.season_points.reduce(func(a,b): return a+b)==28,"a second close request scores nothing more")
				race.open_home()
				race.profile.season_round = 0
				race.select_circuit("monza",false)
				race.menu_command("championship")
				phase = "classify"
				ticks = 0
		"classify":
			# The start takes up to 5.85 s: the grid shot and a countdown of random length.
			if ticks==60*6:
				race.hud.using_pad = false
				key(KEY_W)
				check(not race.hud.using_pad,"a key press switches the hints to the keyboard")
				press(JOY_BUTTON_A)
				check(race.hud.using_pad,"a controller button switches the hints to the controller")
				race.refresh_hud()
				check(race.hud.inputs_label.text.contains("Start  Pause"),"the controller hints name Start for pause")
				place_beside(2.9)
				check(race.hud.side_right.visible and not race.hud.side_left.visible,"a car alongside on the right lights the right marker")
				place_beside(-2.9)
				check(race.hud.side_left.visible and not race.hud.side_right.visible,"a car alongside on the left lights the left marker")
				race.cars[1].place(race.track.road(race.cars[0].s+40,0),race.track.direction(race.cars[0].s+40),race.cars[0].s+40,0)
				race.refresh_hud()
				check(not race.hud.side_left.visible and not race.hud.side_right.visible,"the markers clear when no car is alongside")
				# The player crosses the line: the results wait for the rivals.
				race.clocks[0].finished_at = race.elapsed
			if ticks==60*6+30:
				check(race.finished and not race.menu.visible and race.finish_reveal>race.elapsed,"the camera stays on the finish before the results")
			# The results open 2.8 s after the finish.
			if ticks==60*9+30:
				check(race.finished and race.menu.visible and race.menu.page=="results","the player's finish opens the results")
				check(race.menu.awaiting.begins_with("Waiting for 10 cars") and not buttons().has("Main menu") and not buttons().any(func(text: String) -> bool: return text.begins_with("Next round")),"the results offer no exit until every car is classified")
				race.menu.back()
				check(race.menu.visible and race.menu.page=="results" and race.session_active and not race.awarded,"going back does not leave unscored results")
			if ticks>60*9+30 and race.awarded:
				check(buttons().any(func(text: String) -> bool: return text.begins_with("Next round")) and buttons().has("Main menu"),"once every car is classified the round is scored and the exits return")
				check(race.profile.season_places[0][0]==1,"the finishing places are counted for the tie-break")
				race.menu_command("home")
				race.profile.season_round = 0
				race.menu_command("sprint")
				phase = "sprint"
				ticks = 0
			elif ticks>60*200:
				check(false,"the round is classified within 200 s")
				finish()
		"sprint":
			if ticks==2:
				race.refresh_hud()
				check(race.hud.inputs_label.text.contains("Throttle"),"the driving controls are shown before the start")
			if ticks==60*6:
				press(JOY_BUTTON_START)
				check(race.menu.visible and race.menu.page=="pause" and race.countdown<=0,"controller Start pauses the sprint instead of restarting it")
				race.menu_command("resume")
				finish()

func place_beside(lane_offset: float) -> void:
	var player := race.cars[0]
	var station := player.s
	var lane := player.lane+lane_offset
	race.cars[1].place(race.track.road(station,lane),race.track.direction(station),station,lane)
	race.refresh_hud()

func finish() -> void:
	race.profile.persist = false
	quit(1 if failures else 0)
