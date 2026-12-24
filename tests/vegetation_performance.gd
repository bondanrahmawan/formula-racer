extends "res://tests/scenery_performance.gd"

# Moving 22-car render benchmark. Pass circuit ids and optionally --wet or --ultra.
# The cars follow identical stations on each run. Use scenery_performance.gd live=
# separately to include physics and AI.
func run() -> void:
	var ids := Array(OS.get_cmdline_user_args())
	var rain := ids.has("--wet")
	var ultra := ids.has("--ultra")
	ids.erase("--wet")
	ids.erase("--ultra")
	if ids.is_empty(): ids = Race.COURSE_PATHS.keys()
	seed(1)
	AudioServer.set_bus_mute(0,true)
	root.size = size
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://vegetation_benchmark_%d.cfg" % OS.get_process_id()
	race.profile.circuit = ids[0]
	race.profile.options.grid_size = 22
	race.profile.options.detail = Race.ULTRA if ultra else 1
	race.profile.options.frame_limit = 3
	race.profile.options.fullscreen = false
	root.add_child(race)
	race.set_spectate(true)
	viewport_rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid,true)
	for id in ids:
		if race.profile.circuit!=id: race.select_circuit(id,false)
		race.set_weather(rain)
		race.start_rng.seed = 1
		race.qualifying_rng.seed = 1
		race.start_session("race")
		race.countdown = 0
		race.grid_intro = 0
		while race.warmup.busy:
			if race.world_frozen: race.menu_command("resume")
			await process_frame
		if race.track.circuit_id!=id or race.cars.size()!=22 or race.wet!=rain or root.size!=size:
			quit(1)
			return
		paused = true
		# Isolate rendering from the inactive-window limiter in automation.
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		race.hud.hide()
		race.guide.hide()
		race.camera.fov = 73.0
		race.camera.near = 0.35
		var meshes := {}
		for car in race.cars:
			for piece in car.spin_nodes[0].get_children():
				meshes[piece.mesh] = true
		var scenery := race.track.scenery
		print("COST ",id," meshes=",meshes.size()," batches=",scenery.drawn.size()," footprints=",scenery.box_footprints.size()," scratch_bytes=",scenery.box_heights.size()*4+scenery.box_footprints.size()*16," static_bytes=",OS.get_static_memory_usage()," video_bytes=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
		var sample := Sample.new()
		var sheet := Image.create(960,180,false,Image.FORMAT_RGB8)
		for j in 3:
			var start: float = SECTORS.dense[j] if id=="spa" else race.track.length_m*(0.14+0.31*j)
			var previous := 0
			for frame in range(-16,60):
				place_view(start+frame*1.1)
				race.track.update_lights(race.camera.global_position)
				await process_frame
				var now := Time.get_ticks_usec()
				if frame>=0: sample.add((now-previous)*0.001,viewport_rid)
				previous = now
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(320,180,Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img,Rect2i(0,0,320,180),Vector2i(j*320,0))
		if Engine.max_fps!=0:
			printerr("Window focus changed during sample")
			quit(1)
			return
		sample.report(id,"moving22")
		print("VIEW:",Marshalls.raw_to_base64(sheet.save_jpg_to_buffer(0.95)))
		paused = false
		await process_frame
	quit()
