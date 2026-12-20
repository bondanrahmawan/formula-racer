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
	if ids.is_empty(): ids = Race.COURSE_PATHS.keys()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://cameras_test.cfg"
	race.profile.circuit = ids[0]
	race.profile.options.grid_size = 22
	if ultra: race.profile.options.detail = Race.ULTRA
	root.add_child(race)
	race.set_spectate(true)
	for id in ids:
		if race.profile.circuit!=id: race.select_circuit(id,false)
		race.start_session("race")
		race.countdown = 0
		race.grid_intro = 0
		check(race.track.circuit_id==id and race.cars.size()==22 and race.driver_lines.size()==22,"grid")
		while race.warmup.busy: await process_frame
		var first := race.cars[0].s
		for tick in range(65): await physics_frame
		check(race.cars[0].s>first,"race start")
		paused = true
		var car := race.cars[race.watch_car]
		var speed := car.speed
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
				3: check(local.z<0.0 and local.y>1.2,"T-cam")
			car.speed = 85.0
			race.update_camera(1.0,true)
			check(race.camera.fov==65 and start.is_equal_approx(race.camera.global_transform),"stable at speed")
			car.speed = speed
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				race.update_camera(1.0/60.0,false)
				await RenderingServer.frame_post_draw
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
