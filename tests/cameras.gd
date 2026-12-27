extends SceneTree

const Race := preload("res://src/race/race.gd")
const Track := Race.Track
var failures := 0
var race: Race

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(race.profile.circuit+" "+label)

func run() -> void:
	var ids := Array(OS.get_cmdline_user_args())
	var ultra := ids.has("--ultra")
	ids.erase("--ultra")
	var complete := ids.has("--race")
	ids.erase("--race")
	var timing := ids.has("--timing") or complete
	ids.erase("--timing")
	var wet := ids.has("--wet")
	ids.erase("--wet")
	if ids.is_empty(): ids = Race.COURSE_PATHS.keys()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://cameras_test.cfg"
	race.profile.circuit = ids[0]
	race.profile.options.grid_size = 22
	race.profile.options.detail = Race.ULTRA if ultra else 1
	race.profile.options.fullscreen = false
	if complete: race.profile.options.laps = 1
	if timing:
		race.profile.options.frame_limit = 3
		race.profile.options.camera = 2
	root.add_child(race)
	race.set_spectate(true)
	for id in ids:
		if race.profile.circuit!=id: race.select_circuit(id,false)
		race.set_weather(wet)
		race.start_rng.seed = 1
		race.qualifying_rng.seed = 1
		race.start_session("race")
		race.countdown = 0
		race.grid_intro = 0
		check(race.track.circuit_id==id and race.cars.size()==22 and race.driver_lines.size()==22,"grid")
		while race.warmup.busy:
			if race.world_frozen: race.menu_command("resume")
			await process_frame
		var first := race.cars[0].s
		for tick in range(0 if complete else 65):
			if race.world_frozen: race.menu_command("resume")
			await physics_frame
		if complete:
			await measure_cockpit(id,wet,true)
			continue
		check(race.cars[0].s>first,"race start")
		if timing: await measure_cockpit(id,wet)
		paused = true
		var car := race.cars[race.watch_car]
		var speed := car.speed
		# The game turns the steering wheel only of cars within 15 m of the camera (car.gd).
		var close := race.cars.filter(func(entry) -> bool: return entry.global_position.distance_to(race.camera.global_position)<14.0)
		check(close.has(car),"watched car is close to the camera")
		for entry in close:
			var instrument: ShaderMaterial = entry.steering.material_override
			check(is_equal_approx(instrument.get_shader_parameter("turn"),-entry.wheel_angle*4.2),"hands follow steering")
		car.reset_physics_interpolation()
		for mount in range(4):
			race.profile.options.camera = mount
			race.profile.options.field_of_view = 65
			race.update_camera(1.0,true)
			var start := race.camera.global_transform
			check(start.is_finite() and (-start.basis.z).dot(car.global_basis.z)>0.94,"view direction")
			var local := car.to_local(start.origin)
			match mount:
				0: check(local.z<-6.0,"chase")
				1: check(local.z>1.0 and local.y<0.8,"nose")
				2: check(local.z<0.2 and local.y<1.0,"cockpit")
				3: check(local.z<0.0 and local.y>1.1,"T-cam")
			car.speed = 85.0
			race.update_camera(1.0,true)
			if mount==2:
				var telemetry: Vector3 = car.steering.material_override.get_shader_parameter("telemetry")
				check(telemetry.is_equal_approx(Vector3(car.gear,306,car.rpm)),"wheel telemetry")
			check(race.camera.fov==65 and start.is_equal_approx(race.camera.global_transform),"stable at speed")
			car.speed = speed
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				race.update_camera(1.0/60.0,false)
				await RenderingServer.frame_post_draw
				if mount>=2:
					var mirrors := race.camera.get_node("Mirrors") as Race.DrivingView.Mirrors
					check(mirrors.visible==(mount==2),"mirror visibility")
					if mount==2:
						var rear := mirrors.viewport.get_texture().get_image()
						check(rear!=null and not rear.is_empty() and mirrors.rear.global_basis.z.dot(car.global_basis.z)>0.99,"rear camera")
				var img := root.get_texture().get_image()
				img.resize(640,360)
				print("VIEW:",Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.83)))
			race.profile.options.field_of_view = 54
			race.update_camera(1.0,true)
			check(race.camera.fov==54,"adjustable perspective")
		race.replay.track = race.track
		race.replay.place_cameras()
		check(not race.track.brake_references.is_empty(),"braking references")
		for station in range(0,int(race.track.length_m),25):
			var idx := race.replay.camera_index(station)
			check(idx==race.replay.camera_index(station+race.track.length_m),"TV lap seam")
			check(race.replay.positions_tv[idx].distance_to(race.track.road(station))<190.0,"TV reach")
		print(id," cars=",race.cars.size()," shots=",race.replay.positions_tv.size()," failures=",failures)
		paused = false
	race.queue_free()
	await process_frame
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func measure_cockpit(id: String, wet: bool, complete := false) -> void:
	var sample := preload("res://tests/scenery_performance.gd").Sample.new()
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	race.profile.options.camera = 2
	race.profile.options.field_of_view = 65
	race.update_camera(1.0,true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var first := race.cars[race.watch_car].s
	var previous := Time.get_ticks_usec()
	var progress := 0
	var frame := 0
	var late := 0
	var peak := 0.0
	var capped := 0
	var recovering := 0
	while not race.finished and race.elapsed<420.0 and (complete or frame<420):
		await process_frame
		var now := Time.get_ticks_usec()
		if race.world_frozen and not race.finished: race.menu_command("resume")
		# Focus changes during automation trigger the 12 FPS menu limiter.
		# Exclude the capped interval and its catch-up frames from render timing.
		if Engine.max_fps!=0:
			Engine.max_fps = 0
			recovering = 3
		if recovering>0:
			capped += 1
			recovering -= 1
		elif frame>=60 or complete:
			var ms := (now-previous)*0.001
			sample.add(ms,viewport)
			if ms>1000.0/60: late += 1
			peak = maxf(peak,ms)
		frame += 1
		if complete and race.elapsed>=progress:
			var car := race.cars[race.watch_car]
			print(id," elapsed_s=",int(race.elapsed)," station_m=",int(car.s)," speed_kmh=",int(absf(car.speed)*3.6)," results=",race.results.size())
			progress += 15
		previous = now
	if complete:
		var projected := 0
		var retired := 0
		for clock in race.clocks:
			if clock.projected: projected += 1
			if not clock.retired.is_empty(): retired += 1
		print(id," classified=",race.results.size()," projected=",projected," retired=",retired," excluded_limiter_frames=",capped," slow_frames=",late," peak_ms=",peak," memory_bytes=",OS.get_static_memory_usage())
		check(race.finished and race.race_laps==1 and race.results.size()==22 and projected+retired<22,"full race classified")
	check(race.cars.size()==22 and race.wet==wet and root.size==Vector2i(1280,720),"live conditions")
	check(race.cars[race.watch_car].s!=first and race.camera.has_node("Mirrors"),"moving cockpit")
	if sample.intervals.is_empty():
		check(false,"missing frame samples")
		return
	sample.report(id,"cockpit")
