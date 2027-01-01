extends SceneTree

# Replays on Monza. A race is driven for a few seconds, then paused: the pause menu offers a replay
# of the last seconds, which moves copies of the cars from where they were, watches the player's
# car from beside the road, and on Escape leaves every car exactly as it was, returns to the pause
# menu and lets the race carry on. A replay watched from the results after the player finishes
# leaves the rivals racing to the line. Left and Right change to chase and onboard views, holding Down
# plays slowly, and a heavy hit is kept to watch again from the pause menu. A new session forgets
# the old replay. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Car := preload("res://src/car/car.gd")
const Tyres := preload("res://src/car/tyres.gd")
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

func axes(command: Vector3) -> void:
	for pair in [[JOY_AXIS_LEFT_X,command.x],[JOY_AXIS_TRIGGER_RIGHT,command.y],[JOY_AXIS_TRIGGER_LEFT,command.z]]:
		var event := InputEventJoypadMotion.new()
		event.axis = pair[0]
		event.axis_value = pair[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func drive(seconds: float) -> void:
	for tick in range(roundi(seconds*60)):
		axes(race.rival_input(race.cars[0]))
		await physics_frame
	axes(Vector3.ZERO)

func tap(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func menu_rows() -> Array[String]:
	var rows: Array[String] = []
	for item in race.menu.rows(): rows.append(item.text)
	return rows

func press_menu(prefix: String) -> void:
	for item in race.menu.rows():
		if item.text.begins_with(prefix):
			item.grab_focus()
			item.pressed.emit()
			return
	check(false,"missing menu button "+prefix)

func live_cars_hidden() -> bool:
	for car in race.cars:
		if car.intact_body.layers!=race.replay.LIVE_LAYER: return false
		if not car.intact_body.visible and car.shell.layers!=race.replay.LIVE_LAYER: return false
	return race.replay.camera.cull_mask & race.replay.LIVE_LAYER==0

# The player finishes while the rivals are still racing; the replay watched from the results
# leaves the race running, so the rivals carry on to the line and the results fill in.
func replay_after_finish() -> void:
	while race.countdown>0: await physics_frame
	await drive(8)
	race.clocks[0].finished_at = race.elapsed
	while race.menu.page!="results" or not race.menu.visible: await physics_frame
	await drive(0.5)
	check(not paused and race.results.size()<race.cars.size(),"the results show while rivals are still racing")
	var stations: Array[float] = []
	for car in race.cars: stations.append(car.s)
	var started: float = race.elapsed
	press_menu("Watch replay")
	check(race.replay.playing and not paused,"a replay from the results leaves the race running")
	while race.replay.playing and race.elapsed-started<2.0: await process_frame
	var moved := 0
	for i in range(1,race.cars.size()):
		if race.cars[i].s>stations[i]+20.0: moved += 1
	print("race ran %.1f s during the replay, %d rivals moved on" % [race.elapsed-started,moved])
	check(race.replay.playing and moved==race.cars.size()-1,"the rivals race on while the replay plays")
	check(live_cars_hidden(),"and are kept out of the replay's picture")
	# Dynamically spawned rival dust and debris during active replay must also get LIVE_LAYER and restore on stop().
	var rival_car: Car = race.cars[1]
	var dyn_dust := race.effects.dust_for(rival_car)
	race.control.add_debris(rival_car.global_position,rival_car)
	var dyn_debris_piece: MeshInstance3D = race.control.debris[race.control.debris.size()-1].pieces[0]
	check(dyn_dust.layers==race.replay.LIVE_LAYER and dyn_debris_piece.layers==race.replay.LIVE_LAYER,"dynamically spawned rival dust and debris during replay stay on LIVE_LAYER")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	Input.flush_buffered_events()
	await process_frame
	check(not race.replay.playing and race.menu.visible and race.menu.page=="results","Escape ends it back at the results, without pausing the race")
	check(root.gui_get_focus_owner()==race.menu.find_row("replay"),"returning to the results restores Watch replay focus")
	check(dyn_dust.layers==1 and dyn_debris_piece.layers==1 and race.effects.active_layer==1 and race.control.active_layer==1,"stopping replay restores dynamically spawned dust and debris back to layer 1")

# F12 holds the replay still while a video is prepared, at the video's own frame limit. Y on a
# controller before the first picture calls it off, and no file is left.
func video_key() -> void:
	var video: Race.Replay.Video = race.replay.video
	if not Race.Replay.Video.available():
		print("SKIP the video key: native/bin/formula_video.dll is not built")
		return
	video.folder = ProjectSettings.globalize_path("user://replay_key_test")
	press_f12()
	var at: float = race.replay.clock
	for tick in range(3): await process_frame
	check(video.active and video.holding() and race.replay.clock==at,"F12 holds the replay while a video is prepared")
	check(Engine.max_fps==60 and video.visible and not race.replay.layer.visible,"at the video's frame rate, under a note and without the replay's labels")
	press_y()
	await process_frame
	check(race.replay.playing and not video.active and not video.visible and race.replay.layer.visible,"Y on a controller calls the video off and the replay plays on")
	check(Engine.max_fps!=60 and not DirAccess.dir_exists_absolute(video.folder),"with the frame limit back and no file left")

func press_f12() -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_F12
		event.pressed = down
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func press_y() -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_Y
		event.pressed = down
		Input.parse_input_event(event)
	Input.flush_buffered_events()

# The live car can be on its jacks when playback starts, even when
# the recorded frame shows a completely different part of the stop.
func check_service(car: Car) -> void:
	var fitted := PackedFloat32Array()
	fitted.resize(Car.REPLAY_FLOATS)
	car.write_replay_look(fitted,0)
	var initial_height := car.shell.position.y
	car.jack_up(0.105)
	for wheel in car.spin_nodes:
		wheel.position.x = 0.68
		wheel.hide()
	var service := fitted.duplicate()
	car.write_replay_look(service,0)
	var copy := car.replay_body()
	copy.pose(fitted,fitted,0.0,0)
	check(copy.spinners.all(func(w): return w.visible and w.position.x==0.0),"playing an earlier frame restores all four wheels")
	check(is_equal_approx(copy.steering.get_parent().position.y,initial_height),"the recorded chassis is off the jacks")
	copy.free()
	car.lower_car()
	copy = car.replay_body()
	copy.pose(service,service,0.0,0)
	check(copy.spinners.all(func(w): return not w.visible and is_equal_approx(w.position.x,0.68)),"service removes wheels even after the live stop ends")
	check(is_equal_approx(copy.steering.get_parent().position.y,initial_height+0.105),"replay restores chassis lift")
	check(copy.links[0].visibility_range_end==0 and copy.spinners[0].get_child(1).visibility_range_end==0 and copy.lamp.visibility_range_end==0,"TV zoom keeps links, rims and lamp at long range")
	copy.free()

func run() -> void:
	race = load("res://src/race/race.tscn").instantiate()
	race.profile.options.grid_size = 22
	root.add_child(race)
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.grid_size = 22
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.apply_options()
	race.set_weather(false)
	race.select_circuit("monza",false)
	race.start_rng.seed = 1
	race.start_session("race")
	check(race.cars.size()==22,"replay records 22 cars")
	check_service(race.cars[0])
	while race.countdown>0: await physics_frame
	check(root.get_viewport().get_camera_3d()==race.camera and not race.replay.listener.is_current(),"the live race is heard from the race camera, not the replay's silent listener")
	race.open_pause()
	check(not menu_rows().any(func(row: String) -> bool: return row.begins_with("Replay")),"no replay is offered before there is anything to show")
	press_menu("Resume")
	for tick in range(60*6):
		axes(race.rival_input(race.cars[0]))
		await physics_frame
	axes(Vector3.ZERO)
	race.open_pause()
	check(menu_rows().any(func(row: String) -> bool: return row.begins_with("Replay last 30 seconds")),"the pause menu offers a replay of the last seconds")
	var kept: Array[Transform3D] = []
	for car in race.cars: kept.append(car.global_transform)
	var first: Transform3D = race.replay.frames[0].poses[0]
	# The car is now wingless, on other tyres and with glowing brakes; the replay shows it as it was.
	var player: Car = race.cars[0]
	var was_compound: int = player.compound
	player.front_wing = 1.0
	player.show_wings()
	player.compound = (was_compound+1)%Tyres.COLOURS.size()
	player.wheel_finish.stripe = Tyres.COLOURS[player.compound]
	player.wheel_finish.glow = 3.0
	press_menu("Replay")
	check(race.replay.playing and race.replay.camera.current and not race.menu.visible and not race.hud.visible,"the replay plays through its own camera with the menu and dashboard hidden")
	check(race.replay.listener.is_current(),"the replay is heard from its listener far above the circuit")
	await video_key()
	check(race.replay.puppets[0].global_position.distance_to(first.origin)<0.5,"the replay starts where the player's car was at the start of the kept seconds")
	var body = race.replay.puppets[0]
	check(body.front_wing.visible and not player.front_wing_part.visible,"the replay shows the front wing the car still had then, not the damage since")
	check(body.wheel_finish.stripe==Tyres.COLOURS[was_compound] and body.wheel_finish.glow<1.0,"and the tyres and cool brakes it had then")
	var turns: Array[float] = []
	var steers: Array[float] = []
	var shown_glow := 0.0
	while race.replay.playing and race.replay.clock<3.0:
		await process_frame
		turns.append(body.spinners[0].rotation.x)
		steers.append(body.wheels[0].rotation.y)
		shown_glow = maxf(shown_glow,body.wheel_finish.glow)
	check(turns.max()-turns.min()>1.0 and steers.max()-steers.min()>0.01,"the wheels turn and steer as they did")
	check(player.wheel_finish.glow==3.0 and shown_glow<3.0,"the car's own brakes are not touched by the replay")
	print("replay clock %.2f s, player moved %.1f m" % [race.replay.clock,race.replay.puppets[0].global_position.distance_to(first.origin)])
	check(race.replay.playing and race.replay.puppets[0].global_position.distance_to(first.origin)>5.0,"the cars move through the replay")
	check(live_cars_hidden(),"the replay moves copies of the cars; the cars themselves stay put, out of its camera's sight")
	var camera := race.replay.camera
	var toward := (race.replay.puppets[0].global_position-camera.global_position)
	check(toward.normalized().dot(-camera.global_transform.basis.z)>0.98 and toward.length()<400.0,"the replay camera watches the player's car from beside the road (%.0f m)" % toward.length())
	tap("ui_right")
	await process_frame
	var car_basis: Basis = race.replay.puppets[0].global_transform.basis
	var behind: Vector3 = camera.global_position-race.replay.puppets[0].global_position
	check(race.replay.VIEWS[race.replay.view]=="CHASE" and behind.length()<10.0 and behind.dot(car_basis.z)<-4.0,"Right changes to a chase view behind the car (%.1f m)" % behind.length())
	tap("ui_right")
	await process_frame
	var onboard: Vector3 = camera.global_position-race.replay.puppets[0].global_position
	check(race.replay.VIEWS[race.replay.view]=="T-CAM" and onboard.length()<1.6 and (-camera.global_transform.basis.z).dot(race.replay.puppets[0].global_transform.basis.z)>0.95,"and again to an onboard view looking ahead (%.1f m)" % onboard.length())
	tap("ui_right")
	await process_frame
	var steering: MeshInstance3D = race.replay.puppets[0].steering
	var display: Vector3 = steering.material_override.get_shader_parameter("telemetry")
	check(race.replay.view==3 and display.x>=1 and display.z>0 and steering.material_override!=race.cars[0].steering.material_override,"cockpit reads independent recorded instruments")
	tap("ui_left")
	tap("ui_left")
	tap("ui_left")
	await process_frame
	check(race.replay.view==0,"Left goes back to the TV cameras")
	var before := race.replay.clock
	# The engine clock also works with fixed-rate headless frames.
	var playback_time := 0.0
	Input.action_press("ui_down")
	for frame in range(20):
		playback_time += race.replay.get_process_delta_time()
		await process_frame
	var rate := (race.replay.clock-before)/maxf(playback_time,0.001)
	Input.action_release("ui_down")
	print("slow motion rate %.2f" % rate)
	check(absf(rate-race.replay.SLOW)<0.01,"holding Down plays the replay slowly")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	Input.flush_buffered_events()
	await process_frame
	check(not race.replay.playing,"Escape ends the replay")
	check(not race.replay.listener.is_current() and not race.replay.listener.is_inside_tree(),"its listener leaves, so the live race is heard again")
	var restored := true
	for i in range(race.cars.size()):
		if not race.cars[i].global_transform.is_equal_approx(kept[i]): restored = false
	check(restored,"every car is still exactly where it was")
	player.front_wing = 0.0
	player.show_wings()
	player.compound = was_compound
	player.wheel_finish.stripe = Tyres.COLOURS[was_compound]
	check(race.replay.puppets.is_empty() and player.intact_body.layers==1 and player.intact_body.visible and player.shell.layers==0,"the copies go and only the intact body is drawn for the race camera again")
	check(race.menu.visible and race.menu.page=="pause" and race.camera.current and race.hud.visible,"the pause menu, race camera and dashboard come back")
	check(root.gui_get_focus_owner()==race.menu.find_row("replay"),"returning to pause restores the selected replay")
	var s: float = race.cars[0].s
	press_menu("Resume")
	for tick in range(60):
		axes(race.rival_input(race.cars[0]))
		await physics_frame
	axes(Vector3.ZERO)
	check(race.cars[0].s>s+10.0,"the race carries on after the replay")
	race.contact_burst(race.cars[1],6.0,race.cars[0])
	await drive(5)
	check(not race.replay.has_crash(),"a light knock is not kept as a crash")
	race.contact_burst(race.cars[1],15.0,race.cars[0])
	var hit_station: float = race.cars[0].s
	await drive(2)
	check(not race.replay.has_crash(),"a heavy hit waits for the seconds after it")
	await drive(3)
	check(race.replay.has_crash(),"then keeps the seconds around it")
	var kept_frames: Array[Dictionary] = race.replay.crash
	var kept_stations := [kept_frames[0].stations[0],kept_frames[-1].stations[0]]
	print("crash kept %d frames, %.0f to %.0f m, hit at %.0f m" % [kept_frames.size(),kept_stations[0],kept_stations[1],hit_station])
	check(kept_frames.size()>=race.replay.RATE*10.0 and kept_stations[0]<hit_station and kept_stations[1]>hit_station,"the kept crash runs from before the hit to after it")
	race.open_pause()
	check(menu_rows().has("Replay the last crash"),"the pause menu offers the crash")
	press_menu("Replay the last crash")
	check(race.replay.playing and race.replay.reel==race.replay.crash,"and plays it")
	tap("ui_cancel")
	await process_frame
	check(not race.replay.playing and race.menu.page=="pause","Escape ends it back at the pause menu")
	check(root.gui_get_focus_owner()==race.menu.find_row("replay_crash"),"returning from a crash restores the crash replay action")
	press_menu("Resume")
	race.start_session("race")
	check(not race.replay.has_frames() and not race.replay.has_crash(),"a new session forgets the last one's replay and crash")
	await replay_after_finish()
	print("Replay checks finished with %d failures" % failures)
	quit(1 if failures>0 else 0)
