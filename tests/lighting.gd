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
	var colour := ids.has("--colour")
	ids.erase("--colour")
	var rain := ids.has("--rain")
	ids.erase("--rain")
	var detail := 1
	for flag in ["--low","--high","--ultra"]:
		if ids.has(flag):
			detail = {"--low":0,"--high":2,"--ultra":Race.ULTRA}[flag]
			ids.erase(flag)
	if ids.is_empty(): ids = Race.COURSE_PATHS.keys()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://lighting_test.cfg"
	race.profile.circuit = ids[0]
	race.profile.options.grid_size = 22
	race.profile.options.detail = detail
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
		var day := Vector3(race.env.tonemap_exposure,race.env.adjustment_contrast,race.env.adjustment_saturation)
		check(day.z>1.0 and dry<1.0/venue.visibility,"clear daylight")
		check(race.air.get_shader_parameter("clear_day")==1.0 and race.track.tree_material.get_shader_parameter("clear_day")==1.0,"sky and foliage daylight")
		race.sky_wetness = 0.5
		race.apply_weather_light()
		check(race.env.fog_density>dry and race.sun.light_energy>0.32,"rain transition")
		var halfway := race.env.adjustment_saturation
		race.sky_wetness = 1.0
		race.apply_weather_light()
		var rainy := Vector3(race.env.tonemap_exposure,race.env.adjustment_contrast,race.env.adjustment_saturation)
		check(day.x>rainy.x and day.y>rainy.y and day.z>halfway and halfway>rainy.z,"daylight fades into rain")
		check(race.air.get_shader_parameter("clear_day")==0.0 and mat.get_shader_parameter("sun_fraction")==0.0,"overcast surfaces")
		race.sky_wetness = 0.0
		race.profile.options.time_of_day = 2
		race.refresh_night()
		check(rainy.is_equal_approx(Vector3(race.env.tonemap_exposure,race.env.adjustment_contrast,race.env.adjustment_saturation)),"night grade")
		check(race.track.tree_material.get_shader_parameter("clear_day")==0.0 and mat.get_shader_parameter("night"),"night surfaces")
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
		if colour and DisplayServer.get_name()!="headless":
			paused = true
			race.hud.hide()
			race.guide.hide()
			race.profile.options.time_of_day = 1
			race.refresh_night()
			var position: float = race.track.bends[0].x-80
			if id=="spa": position = Track.LINE+830
			if id=="suzuka": position = race.track.bends[1].x+25
			var eye := race.track.road(position)+Vector3.UP*1.12
			race.camera.look_at_from_position(eye,race.track.road(position+28)+Vector3.UP*1.12)
			race.track.update_lights(eye)
			await measure_view(id,"day")
			if rain:
				race.set_weather(true)
				await measure_view(id,"rain")
				race.set_weather(false)
				race.profile.options.time_of_day = 2
				race.refresh_night()
				await measure_view(id,"night")
			race.profile.options.time_of_day = 0
			race.refresh_night()
			paused = false
			await physics_frame
			await RenderingServer.frame_post_draw
		elif DisplayServer.get_name()!="headless":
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

func measure_view(id: String, state: String) -> void:
	# Allow the incremental sky reflections to settle after a weather change.
	for frame in range(16): await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var brightness := 0.0
	var chroma := 0.0
	var clipped := 0
	var samples := 0
	for y in range(0,img.get_height(),4):
		for x in range(0,img.get_width(),4):
			var c := img.get_pixel(x,y)
			brightness += c.get_luminance()
			chroma += c.v-minf(c.r,minf(c.g,c.b))
			if minf(c.r,minf(c.g,c.b))>=0.99: clipped += 1
			samples += 1
	print("%s %s detail=%d brightness=%.3f chroma=%.3f white=%.3f%%"%[id,state,race.profile.options.detail,brightness/samples,chroma/samples,100.0*clipped/samples])
	if state=="day": check(clipped<0.01*samples,"daylight highlight detail")
	img.resize(512,288)
	print("VIEW:",Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.92)))
