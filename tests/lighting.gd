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
	var rain := ids.has("--rain")
	ids.erase("--rain")
	var ultra := ids.has("--ultra")
	ids.erase("--ultra")
	if ids.is_empty(): ids = Race.COURSE_PATHS.keys()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://lighting_test.cfg"
	race.profile.circuit = ids[0]
	race.profile.options.grid_size = 22
	if ultra: race.profile.options.detail = Race.ULTRA
	root.add_child(race)
	race.set_spectate(true)
	for id in ids:
		if race.profile.circuit!=id: race.select_circuit(id,false)
		race.set_weather(false)
		race.start_session("race")
		race.countdown = 0
		race.grid_intro = 0
		check(race.track.circuit_id==id and race.cars.size()==22 and race.driver_lines.size()==22,"grid")
		print(id," grid ready ",race.cars.size())
		while race.warmup.busy:
			if race.world_frozen: race.menu_command("resume")
			await process_frame
		var first := race.cars[0].s
		for tick in range(65):
			if race.world_frozen: race.menu_command("resume")
			await physics_frame
		check(race.cars[0].s>first,"race start")
		race.effects.update_contacts(race.cars,race.camera.global_position)
		check(race.effects.contacts.multimesh.visible_instance_count>0,"grounded tyres")
		var light := race.track.illumination
		var mat: ShaderMaterial = race.track.pavement_materials[Track.Pavement.ASPHALT]
		check(light.shade!=null and mat.get_shader_parameter("shade_map")==light.shade,"baked shade")
		var venue := Track.CircuitLight.mood(id)
		race.profile.options.time_of_day = 1
		race.refresh_night()
		check(race.sun.rotation_degrees.distance_to(venue.sun_rot)<0.01 and race.env.fog_enabled,"local daylight")
		var dry := race.env.fog_density
		race.sky_wetness = 0.5
		race.apply_weather_light()
		check(race.env.fog_density>dry and race.sun.light_energy>0.32,"rain transition")
		race.sky_wetness = 0.0
		race.profile.options.time_of_day = 2
		race.refresh_night()
		check(light.fixtures.size()==race.track.mast_heads.size() and light.fixtures.size()>0,"placed lamps")
		check(mat.get_shader_parameter("fixture_map")==light.lights and race.night,"night texture")
		var data := light.lights.get_image()
		var low := 1.0
		var high := 0.0
		for y in data.get_height():
			var power := data.get_pixel(4,y).r
			low = minf(low,power)
			high = maxf(high,power)
		check(high-low>0.2,"individual light pools")
		race.profile.options.time_of_day = 0
		race.refresh_night()
		print(id," lamps=",light.fixtures.size()," contrast=",snappedf(high-low,0.01)," failures=",failures)
		if DisplayServer.get_name()!="headless":
			paused = true
			if rain: race.set_weather(true)
			race.hud.hide()
			race.guide.hide()
			var station: float = race.track.bends[0].x-80.0
			if id=="las_vegas": station = race.track.LINE+3500
			elif rain and race.night:
				var approach := race.track.road(station)+Vector3.UP*1.5
				race.track.update_lights(approach)
				var nearby := 0
				for head in race.track.mast_heads:
					if head.distance_to(approach)<100: nearby += 1
				print(id," approach lamps=",nearby)
				check(mat.get_shader_parameter("lit_heads")==mini(nearby,4),"approach reflections match actual fixture coverage")
				station = light.fixtures[light.fixtures.size()/2].x-42.0
			race.camera.global_position = race.track.road(station)+Vector3.UP*1.5
			race.camera.look_at(race.track.road(station+11))
			race.track.update_lights(race.camera.global_position)
			if rain and race.night:
				print(id," nearby=",mat.get_shader_parameter("lit_heads")," water=",mat.get_shader_parameter("wetness"))
				check(mat.get_shader_parameter("lit_heads")>0,"nearby lamps")
				check(mat.get_shader_parameter("wetness")==1.0,"wet pavement")
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(768,432)
			print("VIEW:",Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.9)))
			paused = false
	race.queue_free()
	await process_frame
	print("FAILURES ",failures)
	quit(1 if failures else 0)
