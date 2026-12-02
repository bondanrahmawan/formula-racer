extends Node3D

const Track := preload("res://track.gd")
const Car := preload("res://car.gd")
const Sound := preload("res://motor_sound.gd")
const Display := preload("res://race_display.gd")
const PAINT := ["#e86643","#ffce58","#2f9597","#d8e7ea","#5661a2","#9c425b"]
var track := Track.new()
var cars: Array[Car] = []
var camera := Camera3D.new()
var hud := Display.new()
var countdown := 3.0
var elapsed := 0.0
var finished := false
var results := {}
var input_steer := 0.0
var camera_direction := Vector3.FORWARD
var frozen_result := 0

const Profile := preload("res://driver_profile.gd")
const Menu := preload("res://race_menu.gd")
const Timing := preload("res://lap_timing.gd")
const RACE_LAPS := 3
const PACE := [1.0,0.99,1.035,0.97,1.015,1.0]
const DRIVERS := ["You","Sol","Vale","Reed","Luca","Mika"]
var profile := Profile.new()
var menu := Menu.new()
var clocks: Array[Timing] = []
var mode := "race"
var session_active := false
var message := ""
var message_until := 0.0
var final_saved := false
var classification_clock := 0.0

func _ready() -> void:
	profile.load_driver()
	add_child(track)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var air := ProceduralSkyMaterial.new()
	air.sky_top_color = Color("#6e9eaf")
	air.sky_horizon_color = Color("#e9dfbd")
	air.ground_horizon_color = air.sky_horizon_color
	sky.sky_material = air
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ebeee2")
	env.ambient_light_energy = 0.75
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-31,0)
	sun.light_energy = 1.05
	add_child(sun)
	var motor := Sound.loop_sample(false)
	var tires := Sound.loop_sample(true)
	var impact := Sound.impact_sample()
	for color: String in PAINT:
		var car := Car.new()
		car.setup(Color(color),motor,tires,impact)
		add_child(car)
		car.pace = PACE[cars.size()]
		cars.append(car)
		var shadow := MeshInstance3D.new()
		var pad := PlaneMesh.new()
		pad.size = Vector2(1.95,4.24)
		pad.material = track.material(Color("#313239"))
		shadow.mesh = pad
		car.add_child(shadow)
		shadow.position.y = 0.09
	add_child(camera)
	camera.fov = 65
	camera.far = 1050
	camera.current = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(hud)
	hud.set_course(track.centres)
	menu.profile = profile
	add_child(menu)
	menu.requested.connect(menu_command)
	menu.settings_changed.connect(apply_options)
	Input.joy_connection_changed.connect(controller_changed)
	apply_options()
	reset_grid()
	open_home()

func apply_options() -> void:
	profile.bind_controls()
	get_viewport().scaling_3d_scale = 1.0 if profile.options.detail else 0.72
	var window_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if profile.options.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name()!="headless" and DisplayServer.window_get_mode()!=window_mode:
		DisplayServer.window_set_mode(window_mode)
	for car in cars:
		car.engine_gain = float(profile.options.engine)
		car.effects_gain = float(profile.options.effects)

func open_home() -> void:
	session_active = false
	get_tree().paused = true
	hud.visible = false
	menu.notice = ""
	menu.show_page("home")

func start_session(kind: String) -> void:
	mode = kind
	menu.mode = mode
	menu.visible = false
	menu.notice = ""
	hud.visible = true
	session_active = true
	get_tree().paused = false
	reset_grid()

func reset_grid() -> void:
	countdown = 3.0
	elapsed = 0
	finished = false
	frozen_result = 0
	final_saved = false
	classification_clock = 0
	results.clear()
	clocks.clear()
	input_steer = 0
	message = ""
	message_until = 0
	for i in range(cars.size()):
		var car := cars[i]
		var enabled := mode!="trial" or i==0
		car.visible = enabled
		car.freeze = not enabled
		car.collision_layer = 2 if enabled else 0
		car.collision_mask = 3 if enabled else 0
		car.engine_voice.stop()
		car.tire_voice.stop()
		car.impact_voice.stop()
		var station := Track.START+floori(i/2.0)*8.0+(2.8 if i%2==1 else 0.0)
		var offset := -2.4 if i%2==0 else 2.4
		if mode=="trial" and i==0:
			station = Track.LINE-12
			offset = 0
		car.place(track.road(station,offset),track.direction(station),station,offset)
		var clock := Timing.new()
		clock.last_legal = station
		clocks.append(clock)
	camera_direction = track.direction(cars[0].s)
	update_camera(1.0,true)
	refresh_hud()

func open_pause() -> void:
	if session_active and not menu.visible:
		get_tree().paused = true
		menu.show_page("pause")

func controller_changed(_device: int,connected: bool) -> void:
	if not connected:
		open_pause()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and session_active:
		open_pause()

func menu_command(action: String) -> void:
	match action:
		"race","trial","sprint": start_session(action)
		"restart": start_session(mode)
		"resume","recover":
			menu.visible = false
			get_tree().paused = false
			if action=="recover": recover(0)
		"end_trial": finish_session()
		"home": open_home()
		"quit": get_tree().quit()

func _input(event: InputEvent) -> void:
	if not session_active or menu.visible or (event is InputEventKey and event.echo):
		return
	if event.is_action_pressed("key_restart") or event.is_action_pressed("pad_restart"):
		start_session(mode)
	elif event.is_action_pressed("key_recover") or event.is_action_pressed("pad_recover"):
		if countdown<=0: recover(0)
	elif (event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_BACK):
		open_pause()
	elif event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START:
		if mode=="sprint": start_session(mode)
		else: open_pause()
	else:
		return
	get_viewport().set_input_as_handled()

func driver(dt: float) -> Vector3:
	var digital := Input.get_axis("key_left","key_right")
	var sensitivity := float(profile.options.sensitivity)
	input_steer = move_toward(input_steer,digital,3.7*dt*sensitivity)
	var stick := Input.get_axis("pad_left","pad_right")
	var turn := input_steer if is_zero_approx(stick) else clampf(stick*sensitivity,-1,1)
	return Vector3(turn,maxf(Input.get_action_strength("key_gas"),Input.get_action_strength("pad_gas")),
		maxf(Input.get_action_strength("key_brake"),Input.get_action_strength("pad_brake")))

func rival_input(car: Car) -> Vector3:
	var preferred := car.home_lane
	var target_speed := track.target_speed(car.s)*car.pace
	for other in cars:
		if other == car or not other.visible:
			continue
		var gap := wrapf(other.s-car.s,-track.length_m/2,track.length_m/2)
		if gap >= -4.0 and gap < 19 and absf(other.lane-car.lane) < 3.1:
			var side := -1.0 if other.lane > 0 else 1.0
			if absf(other.lane-car.lane)>0.65:
				side = signf(car.lane-other.lane)
			var passing_lane := clampf(other.lane+side*3.3,-5.7,5.7)
			if lane_available(car, other, passing_lane):
				preferred = passing_lane
			var closing_speed := maxf(0,car.speed-other.speed)
			if gap > 0 and gap < 5.6+closing_speed*0.8 and absf(other.lane-car.lane) < 1.9:
				target_speed = minf(target_speed,maxf(0,other.speed-0.7))
	var lookahead := clampf(5+car.speed*0.37,6,16)
	var aim := track.road(car.s+lookahead,preferred)
	var local := car.to_local(aim)
	var error := atan2(-local.x,local.z)
	return Vector3(clampf(error/0.38,-1,1),clampf((target_speed-car.speed)*0.42,0,1),clampf((car.speed-target_speed)*0.40,0,1))

func lane_available(car: Car, obstacle: Car, lane: float) -> bool:
	for other in cars:
		if other.visible and other!=car and other!=obstacle and absf(wrapf(other.s-car.s,-track.length_m/2,track.length_m/2))<10 and absf(other.lane-lane)<2.3:
			return false
	return true

func recover(i: int) -> void:
	if countdown>0 or clocks[i].finished_at>=0:
		return
	var car := cars[i]
	var timing := clocks[i]
	var base := minf(timing.last_legal,car.s)
	if mode!="sprint":
		base = minf(base,Track.LINE+timing.next_gate*track.length_m/Timing.GATES-1.0)
	# Rejoin behind earned progress, clear of both nearby cars and approaching traffic.
	for back in [3,12,24,40,55]:
		var station := base-float(back)
		for side in [-5.8,5.8]:
			var spot := track.road(station,side)
			var clear := true
			for other in cars:
				if other==car or not other.visible: continue
				var ahead := wrapf(station-other.s,-track.length_m/2,track.length_m/2)
				if spot.distance_to(other.position)<8 or (ahead>=0 and ahead<other.speed*1.1+6 and absf(other.lane-side)<3):
					clear = false
					break
			if not clear: continue
			var original_lane := car.home_lane
			car.place(spot,track.direction(station),station,side)
			car.home_lane = original_lane
			timing.last_legal = station
			timing.valid = false
			timing.off_time = 0
			timing.stalled = 0
			if i==0:
				camera_direction = track.direction(station)
				update_camera(1,true)
				notify_driver("Back on track" if mode!="trial" else "Back on track · lap invalid")
			return
	if i==0: notify_driver("Traffic approaching · retry recovery")

func notify_driver(value: String) -> void:
	message = value
	message_until = elapsed+2.5

func update_progress(i: int,dt: float) -> void:
	var car := cars[i]
	var clock := clocks[i]
	var previous := car.s
	car.s = track.progress(car.position,previous)
	var centre := track.road(car.s)
	var right := track.road(car.s,1)-centre
	car.lane = (car.position-centre).dot(right)
	var planar := Vector2(car.position.x-centre.x,car.position.z-centre.z)
	var outside := planar.length_squared()>9.56*9.56
	if clock.finished_at>=0 or countdown>0:
		return
	if outside:
		clock.off_time += dt
		if clock.valid and mode=="trial" and i==0:
			notify_driver("Track limits · lap invalid")
		clock.valid = false
	if (outside and (clock.off_time>1.25 or planar.length_squared()>18*18)) or (clock.off_time>0 and car.s-clock.last_legal>9.0) or car.position.y < -1.0:
		recover(i)
		return
	if outside:
		if i>0: clock.stalled += dt
		return
	# A gate missed in the runoff must be crossed on the circuit.
	var gate := Track.LINE+clock.next_gate*track.length_m/Timing.GATES
	if mode!="sprint" and car.s>gate+1.0 and previous>=gate:
		recover(i)
		return
	clock.off_time = 0
	clock.last_legal = car.s
	if mode=="sprint":
		if previous<Track.FINISH and car.s>=Track.FINISH:
			clock.finished_at = elapsed-dt+dt*(Track.FINISH-previous)/(car.s-previous)
		return
	if clock.advance(previous,car.s,Track.LINE,track.length_m,elapsed,dt):
		if mode=="race" and clock.lap>RACE_LAPS:
			clock.finished_at = clock.lap_start
		if mode=="trial" and clock.lap>1:
			if clock.last_was_valid:
				var label := "Lap   "+Profile.clock_time(clock.last_lap)
				if profile.best<=0 or clock.last_lap<profile.best:
					profile.best = clock.last_lap
					profile.save_driver()
					label = "Personal best   "+Profile.clock_time(profile.best)
				notify_driver(label if not profile.save_error else "Lap recorded in memory · save failed")
			else: notify_driver("New timed lap")
	if i>0:
		var reversed := car.global_transform.basis.z.dot(track.direction(car.s)) < -0.35
		if car.speed<1 or reversed: clock.stalled += dt
		else: clock.stalled = 0
		if clock.stalled>4.0: recover(i)

func ordered_grid() -> Array[int]:
	var order: Array[int] = []
	for i in range(1 if mode=="trial" else cars.size()):
		order.append(i)
	order.sort_custom(func(a: int,b: int) -> bool:
		var ta := clocks[a].finished_at
		var tb := clocks[b].finished_at
		if ta>=0 and tb>=0: return ta<tb if ta!=tb else a<b
		if ta>=0 or tb>=0: return ta>=0
		var da := clocks[a].classified_distance(cars[a].s,Track.LINE,track.length_m)
		var db := clocks[b].classified_distance(cars[b].s,Track.LINE,track.length_m)
		if mode=="sprint":
			da = cars[a].s
			db = cars[b].s
		return da>db if da!=db else a<b
	)
	return order

func _physics_process(dt: float) -> void:
	if not session_active: return
	countdown = maxf(0,countdown-dt)
	if countdown<=0: elapsed += dt
	for i in range(cars.size()):
		if cars[i].visible: update_progress(i,dt)
	var arrivals := false
	for i in range(cars.size()):
		var car := cars[i]
		if not car.visible: continue
		var command := Vector3(0,0,1)
		if countdown<=0 and clocks[i].finished_at<0:
			command = driver(dt) if i==0 else rival_input(car)
		if clocks[i].finished_at>=0:
			if not results.has(i): arrivals = true
			# Cars clear the finish without becoming stationary obstacles.
			car.collision_layer = 0
			car.collision_mask = 1
			if i!=0 and elapsed-clocks[i].finished_at>1.5:
				car.visible = false
				car.freeze = true
				car.engine_voice.stop()
				car.tire_voice.stop()
		car.drive(command.x,command.y,command.z,dt)
		if car.visible and DisplayServer.get_name()!="headless": car.update_audio(track.has_curb(car.s) and absf(car.lane)>7.6 and absf(car.lane)<10.3,dt)
	if arrivals:
		var order := ordered_grid()
		for i in order:
			if clocks[i].finished_at>=0: results[i] = order.find(i)+1
	if not finished and results.has(0):
		finished = true
		frozen_result = results[0]
		finish_session()
	elif finished and menu.page=="results":
		classification_clock += dt
		if arrivals or classification_clock>=0.5:
			classification_clock = 0
			update_results()
		if results.size()==cars.size() or elapsed-clocks[0].finished_at>60:
			update_results()
			get_tree().paused = true
	refresh_hud()

func finish_session() -> void:
	finished = true
	if mode=="trial":
		menu.summary = "%d completed laps" % maxi(0,clocks[0].lap-1)
		menu.report = "Session best    "+Profile.clock_time(clocks[0].session_best)+"\nPersonal best    "+Profile.clock_time(profile.best)
		get_tree().paused = true
	else:
		menu.summary = "P%d of %d    ·    %s" % [frozen_result,cars.size(),Profile.clock_time(clocks[0].finished_at)]
		if mode=="race" and not final_saved:
			profile.last_race = "Last race    "+menu.summary
			profile.save_driver()
			final_saved = true
		update_results()
	hud.visible = false
	menu.show_page("results")

func update_results() -> void:
	var rows := PackedStringArray()
	var order := ordered_grid()
	for place in range(order.size()):
		var i := order[place]
		var t := clocks[i].finished_at
		var status := Profile.clock_time(t) if t>=0 else "On course"
		if t<0 and clocks[0].finished_at>=0 and elapsed-clocks[0].finished_at>=60:
			status = "Did not finish"
		rows.append("%d    %-7s     %s" % [place+1,DRIVERS[i],status])
	menu.report = "\n".join(rows)
	if menu.page=="results" and is_instance_valid(menu.details):
		menu.details.text = menu.report

func _process(dt: float) -> void:
	if session_active: update_camera(dt,false)

func update_camera(dt: float, snap: bool) -> void:
	var car := cars[0]
	var pose := car.global_transform if snap else car.get_global_transform_interpolated()
	var heading := pose.basis.z
	heading.y = 0
	if heading.length_squared()>0.1:
		var blend := 1.0 if snap else 1.0-exp(-8.0*dt)
		camera_direction = camera_direction.lerp(heading.normalized(),blend).normalized()
	camera.global_position = pose.origin-camera_direction*7.6+Vector3.UP*3.1
	camera.look_at(pose.origin+camera_direction*10.0+Vector3.UP*0.75)

func refresh_hud() -> void:
	if clocks.is_empty() or not hud.visible: return
	var player := cars[0]
	var clock := clocks[0]
	var lap_label := "LAP %d / %d" % [clampi(clock.lap,1,RACE_LAPS),RACE_LAPS]
	var pos_label := "P%d / 6" % (ordered_grid().find(0)+1)
	if mode=="trial":
		pos_label = "TIME TRIAL"
		lap_label = "OUT LAP" if clock.lap==0 else "LAP %d" % clock.lap
	if mode=="sprint": lap_label = "SPRINT"
	var banner := ""
	if countdown>0: banner = str(ceili(countdown))
	elif elapsed<0.8: banner = "GO"
	elif message_until>elapsed: banner = message
	elif player.speed>2 and player.global_transform.basis.z.dot(track.direction(player.s))< -0.5: banner = "Wrong way"
	var timing := elapsed-clock.lap_start if mode=="trial" else elapsed
	hud.update_map(cars,elapsed)
	var record := ""
	if mode=="trial":
		record = "INVALID LAP" if not clock.valid else "BEST  "+Profile.clock_time(profile.best)
	elif clock.last_lap>0:
		record = "LAST LAP  "+Profile.clock_time(clock.last_lap)
	hud.controller_sprint = mode=="sprint"
	hud.show_race(pos_label,lap_label,Profile.clock_time(timing),record,banner,player.speed,player.gear)
