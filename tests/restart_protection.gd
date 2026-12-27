extends SceneTree

# One press must not restart a race, or stop a car that is driving on the road. Run with
# --fixed-fps 60 so a hold takes the same number of frames on every machine.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func pad(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func frames(count: int) -> void:
	for k in range(count): await process_frame

func tap(code: Key) -> void:
	key(code,true)
	await frames(6)
	key(code,false)
	await frames(2)

func attempt() -> int:
	return race.clocks[0].get_instance_id()

func focus_is(row: String) -> bool:
	return root.gui_get_focus_owner()==race.menu.find_row(row)

func choose(row: String) -> void:
	race.menu.find_row(row).pressed.emit()

func go() -> void:
	race.grid_intro = 0.0
	race.countdown = 0.0

# The player's car on the start straight at a speed, clear of the grid.
func drive_at(speed: float, lane := 0.0) -> void:
	var car := race.cars[0]
	var station := race.start_station(0)-300.0
	car.place(race.track.road(station,lane),race.track.direction(station),station,lane,race.track.surface_up(station))
	race.clocks[0].last_legal = station
	race.clocks[0].off_time = 0.0
	if speed>0: car.launch_at(speed)
	await physics_frame
	await physics_frame

func run() -> void:
	root.size = Vector2i(1280,720)
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://restart_protection_%d.cfg" % OS.get_process_id()
	race.profile.persist = false
	root.add_child(race)
	race.random_faults = false
	race.profile.season_order = Profile.SEASON.duplicate()
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.profile.options.qualifying = false
	race.profile.options.grid_size = 22
	race.apply_options()
	race.select_circuit("monza",false)
	race.menu_command("race")
	check(race.cars.size()==22,"the full grid of 22 cars is racing")
	go()
	await frames(5)
	await check_restart_hold()
	await check_pause_restart()
	await check_recover()
	await check_pit_stop()
	await check_finished_race()
	await check_other_modes()
	await check_championship()
	await check_leaving()
	print("failures ",failures)
	quit(1 if failures else 0)

func check_restart_hold() -> void:
	var before := attempt()
	await tap(KEY_R)
	check(attempt()==before,"one press of R does not restart the race")
	check(race.hud.hold_panel.visible and race.hud.hold_label.text=="Hold R to restart","a press says to hold R")
	await frames(100)
	check(not race.hud.hold_panel.visible,"the hint goes away")
	pad(JOY_BUTTON_X,true)
	await frames(6)
	pad(JOY_BUTTON_X,false)
	await frames(60)
	check(attempt()==before,"one press of X does not restart the race")
	key(KEY_R,true)
	await frames(30)
	check(attempt()==before and race.hud.hold_bar.size.x>100.0 and race.hud.hold_bar.size.x<250.0,"the bar fills while R is held")
	await frames(30)
	var second := attempt()
	check(second!=before,"holding R restarts the race")
	await frames(90)
	check(attempt()==second,"R held on after a restart does not restart again")
	key(KEY_R,false)
	await frames(2)
	pad(JOY_BUTTON_X,true)
	await frames(60)
	pad(JOY_BUTTON_X,false)
	await frames(2)
	check(attempt()!=second,"holding X restarts the race")
	# A pause drops a hold that has not finished.
	var third := attempt()
	key(KEY_R,true)
	await frames(30)
	race.open_pause()
	await frames(5)
	race.menu_command("resume")
	await frames(40)
	check(attempt()==third,"pausing cancels a hold")
	key(KEY_R,false)
	go()
	await frames(3)

func check_pause_restart() -> void:
	var before := attempt()
	race.open_pause()
	choose("restart")
	check(race.menu.page=="restart_confirm" and attempt()==before and focus_is("keep_racing"),
		"Restart session asks first and defaults to Keep racing")
	choose("keep_racing")
	check(race.menu.page=="pause" and attempt()==before and focus_is("restart"),"Keep racing goes back to the pause menu")
	race.menu_command("restart_confirm")
	check(attempt()==before,"an old confirmation cannot restart the race")
	choose("restart")
	choose("restart_confirm")
	check(attempt()!=before and not race.menu.visible and not paused,"confirming restarts the race")
	go()
	await frames(3)

func check_recover() -> void:
	await drive_at(50.0)
	var clock := race.clocks[0]
	await tap(KEY_F)
	check(clock.recoveries==0 and race.cars[0].speed>30.0,"one press of F does not stop a car at speed on the road")
	check(race.hud.hold_label.text=="Hold F to return to track","the press says to hold F")
	await drive_at(50.0)
	key(KEY_F,true)
	await frames(60)
	check(clock.recoveries==1,"holding F returns a car at speed")
	await frames(60)
	key(KEY_F,false)
	await frames(2)
	check(clock.recoveries==1,"F held on returns the car once")
	await drive_at(0.0)
	await tap(KEY_F)
	check(clock.recoveries==2,"one press returns a stopped car")
	await drive_at(25.0,-12.0)
	check(clock.off_time>0,"the car is off the road")
	await tap(KEY_F)
	check(clock.recoveries==3,"one press returns a car off the road")
	await drive_at(50.0)
	race.open_pause()
	choose("recover")
	check(race.menu.page=="recover_confirm" and focus_is("keep_driving") and clock.recoveries==3,"the pause menu asks before stopping a car at speed")
	choose("keep_driving")
	check(race.menu.page=="pause" and focus_is("recover"),"Keep driving goes back to the pause menu")
	choose("recover")
	choose("recover_confirm")
	check(clock.recoveries==4 and not paused and not race.menu.visible,"confirming returns the car")
	await drive_at(0.0)
	race.open_pause()
	choose("recover")
	check(clock.recoveries==5 and not race.menu.visible,"the pause menu returns a stopped car at once")

func check_pit_stop() -> void:
	var clock := race.clocks[0]
	await drive_at(0.0)
	race.pit_phase[0] = 2
	race.pit_timer[0] = 60.0
	var before := clock.recoveries
	key(KEY_F,true)
	await frames(60)
	key(KEY_F,false)
	check(clock.recoveries==before and race.pit_phase[0]==2,"F is ignored during a pit stop, even held")
	check(race.hud.hold_label.text=="No return to track during a pit stop","the press says why")
	race.open_pause()
	choose("recover")
	check(race.menu.page=="recover_confirm" and race.menu.confirmation_message.contains("pit stop"),"the pause menu warns that the stop ends")
	race.menu.back()
	race.menu.back()
	# Traffic on both sides of the road refuses the return: the stop must go on.
	var station := race.cars[0].s
	for i in [1,2]:
		var side := -5.8 if i==1 else 5.8
		race.cars[i].visible = true
		race.cars[i].s = station-90.0
		race.cars[i].lane = side
		race.cars[i].speed = 150.0
	race.recover(0)
	check(clock.recoveries==before and race.pit_phase[0]==2,"a return refused for traffic keeps the pit stop")
	race.pit_phase[0] = 0
	await frames(2)

func check_finished_race() -> void:
	race.start_session("race")
	go()
	await frames(3)
	var before := attempt()
	var player := race.clocks[0]
	player.finished_at = 90.0
	player.lap = 2
	race.finish_session()
	check(race.result_pending() and race.menu.page=="results","the finished race is not saved while others drive")
	key(KEY_R,true)
	key(KEY_R,false)
	check(attempt()==before and race.menu.page=="restart_confirm" and race.menu.confirmation_message.contains("not saved"),"R on unsaved results asks first")
	check(focus_is("keep_racing") and race.menu.find_row("keep_racing").text=="Keep this result","it defaults to keeping the result")
	choose("keep_racing")
	race.menu.back()
	check(race.session_active and race.menu.page=="leave_confirm" and race.menu.confirmation_message.contains("not saved"),"Back on unsaved results asks before leaving")
	choose("keep_racing")
	choose("home")
	check(race.menu.page=="leave_confirm" and focus_is("keep_racing"),"Main menu on unsaved results asks first")
	await frames(40)
	check(race.menu.page=="leave_confirm","the question stays open while the others race")
	for i in range(1,race.clocks.size()): race.clocks[i].finished_at = 90.0+i*2.0
	race._physics_process(1.0/60.0)
	check(not race.result_pending() and race.menu.page=="results","saving the result closes the question")
	check(race.profile.last_player_race.get("finish_position")==1,"the finished race is recorded")
	race.podium.stop()
	race.menu.show_page("results")
	choose("restart")
	check(attempt()!=before and not race.menu.visible,"Race again starts at once when the result is saved")

# A championship race may be restarted until its round is scored, and always asks.
func check_championship() -> void:
	race.profile.options.qualifying = true
	race.menu_command("championship")
	check(race.mode=="qualify" and race.can_restart_session(),"championship qualifying restarts as before")
	race.menu_command("end_qualifying")
	choose("start_race")
	check(race.championship and race.mode=="race" and race.cars.size()==22,"22 cars race the championship round")
	go()
	await frames(5)
	var round := race.current_round
	var grid := race.grid_order.duplicate()
	var wet := race.session_wet
	var points: Array = race.profile.season_points.duplicate()
	var history: Array = race.profile.championship_history.duplicate(true)
	var last_race: Dictionary = race.profile.last_player_race.duplicate(true)
	var records := str(race.profile.lap_records)
	var before := attempt()
	await tap(KEY_R)
	check(attempt()==before and not race.menu.visible,"one press of R does nothing to a championship race")
	key(KEY_R,true)
	await frames(60)
	check(attempt()==before and paused and race.menu.page=="restart_confirm" and focus_is("keep_racing"),"holding R in a championship race asks first")
	await frames(60)
	check(attempt()==before and race.menu.page=="restart_confirm","R held on does not answer the question")
	choose("keep_racing")
	check(attempt()==before and not race.menu.visible and not paused,"Keep racing after a hold goes straight back to the track")
	await frames(60)
	check(not race.menu.visible,"R still held does not ask again")
	key(KEY_R,false)
	await frames(2)
	race.open_pause()
	choose("restart")
	check(race.menu.page=="restart_confirm" and focus_is("keep_racing"),"the pause menu asks before restarting a championship race")
	choose("keep_racing")
	check(race.menu.page=="pause" and attempt()==before and focus_is("restart"),"Keep racing goes back to the pause menu it came from")
	race.menu_command("resume")
	key(KEY_R,true)
	await frames(60)
	key(KEY_R,false)
	choose("restart_confirm")
	check(attempt()!=before and not race.menu.visible and not paused and race.mode=="race","confirming restarts the championship race")
	check(race.current_round==round and race.grid_order==grid and race.session_wet==wet,"the round, grid and starting weather stay")
	go()
	await frames(3)
	# Out after damage: the round is not scored while others race.
	before = attempt()
	race.clocks[0].retired = "suspension"
	race.finish_session()
	check(race.menu.page=="results" and not race.awarded and race.menu.find_row("restart")!=null,"a championship retirement offers a restart until it is scored")
	choose("restart")
	check(race.menu.page=="restart_confirm" and attempt()==before and race.menu.find_row("keep_racing").text=="Keep this result","it asks before dropping the result")
	choose("restart_confirm")
	check(attempt()!=before and race.clocks[0].retired.is_empty() and not race.menu.visible,"confirming restarts after a retirement")
	go()
	await frames(3)
	before = attempt()
	race.clocks[0].road_best[0] = 60.0
	race.clocks[0].finished_at = 90.0
	race.finish_session()
	key(KEY_R,true)
	key(KEY_R,false)
	check(race.menu.page=="restart_confirm" and attempt()==before,"R on an unscored championship result asks first")
	choose("restart_confirm")
	check(attempt()!=before,"confirming restarts after a finish")
	check(race.profile.season_round==round and race.profile.season_points==points and race.profile.championship_history==history,"the dropped attempts score nothing")
	check(race.profile.last_player_race==last_race and str(race.profile.lap_records)==records,"the dropped attempts leave no result or lap record")
	check(race.profile.running_round==round and not race.profile.running_finished,"closing the game now would retire from the new attempt, not score the old one")
	go()
	await frames(3)
	race.clocks[0].finished_at = 90.0
	race.finish_session()
	choose("restart")
	for i in range(1,race.clocks.size()): race.clocks[i].finished_at = 90.0+i*2.0
	before = attempt()
	race._physics_process(1.0/60.0)
	check(race.awarded and race.menu.page!="restart_confirm" and race.profile.season_round==round+1,"scoring the round closes the question")
	check(race.profile.season_points[0]==int(points[0])+25,"the win scores once")
	race.podium.stop()
	race.menu.show_page("results")
	check(race.menu.find_row("restart")==null and not race.can_restart_session(),"a scored round offers no restart")
	race.menu_command("restart")
	race.menu_command("restart_confirm")
	check(attempt()==before and race.awarded,"a scored round cannot be restarted")
	race.open_home()
	race.profile.options.qualifying = false

func check_leaving() -> void:
	race.start_session("race")
	go()
	await frames(3)
	var before := attempt()
	race.open_pause()
	choose("home")
	check(race.menu.page=="leave_confirm" and race.session_active and focus_is("keep_racing"),"Main menu asks before leaving a race")
	choose("keep_racing")
	check(race.menu.page=="pause" and attempt()==before and focus_is("home"),"Keep racing goes back to the pause menu's Main menu row")
	race.menu_command("leave_confirm")
	check(race.session_active,"an old confirmation cannot leave the race")
	choose("home")
	choose("leave_confirm")
	check(not race.session_active and race.menu.page=="home","confirming leaves for the main menu")
	race.start_session("qualify")
	go()
	await frames(3)
	race.open_pause()
	choose("home")
	check(race.menu.page=="leave_confirm" and race.session_active,"Main menu asks before leaving qualifying")
	choose("leave_confirm")
	race.start_session("trial")
	go()
	await frames(3)
	race.open_pause()
	choose("home")
	check(not race.session_active and race.menu.page=="home","Time Trial leaves at once")
	race.menu_command("championship")
	if race.mode=="qualify": race.menu_command("end_qualifying")
	go()
	await frames(3)
	race.clocks[0].finished_at = 90.0
	race.finish_session()
	for i in range(1,race.clocks.size()): race.clocks[i].finished_at = 90.0+i*2.0
	race._physics_process(1.0/60.0)
	race.podium.stop()
	race.menu.show_page("results")
	check(race.championship and race.awarded and not race.result_pending(),"a scored championship round is saved")
	choose("home")
	check(not race.session_active and race.menu.page=="home","Main menu leaves a scored championship round at once")
	race.menu_command("watch_race")
	await frames(3)
	race.open_pause()
	choose("home")
	check(not race.session_active and race.menu.page=="home","a watched race leaves at once")
	race.set_spectate(false)

func check_other_modes() -> void:
	race.start_session("qualify")
	go()
	await frames(3)
	var before := attempt()
	race.open_pause()
	choose("restart")
	check(race.menu.page=="restart_confirm" and attempt()==before,"qualifying asks before restarting")
	race.menu_command("home")
	choose("restart_confirm")
	check(attempt()!=before and race.mode=="qualify","confirming restarts qualifying")
	race.start_session("trial")
	go()
	await frames(3)
	before = attempt()
	await tap(KEY_R)
	check(attempt()==before,"one press does not restart Time Trial")
	race.open_pause()
	choose("restart")
	check(attempt()!=before and not race.menu.visible,"Time Trial restarts from the pause menu at once")
