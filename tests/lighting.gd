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

# Read the render buffers directly. Mesh.get_faces() rounds positions
# when it builds the triangle mesh, before the wing offsets are applied.
func surface_vertices(mesh: Mesh, surface: int) -> PackedVector3Array:
	var arrays := mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if arrays[Mesh.ARRAY_INDEX]==null: return points
	var result := PackedVector3Array()
	for index in arrays[Mesh.ARRAY_INDEX]: result.append(points[index])
	return result

func check_car_shadows() -> void:
	var checked := {}
	for car in race.cars:
		var shadow := car.body_shadow
		var joined := car.intact_body
		check(joined.visible and joined.layers==1 and joined.mesh.get_surface_count()==3,"intact body uses three surfaces")
		check(joined.get_surface_override_material(0)==car.paint_material,"joined paint keeps the car material")
		check(shadow.visible and shadow.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,"intact car uses one body shadow")
		check(shadow.visibility_range_end==car.shell.visibility_range_end,"matching shadow distance")
		for part in [car.shell,car.front_wing_part,car.rear_wing_part]:
			check(part.layers==0,"intact body has no overlapping parts")
			check(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no duplicate shadow")
		if checked.has(car.team):
			check(checked[car.team]==shadow.mesh,"teammates share the shadow mesh")
			continue
		checked[car.team] = shadow.mesh
		var shell := car.shell.mesh.surface_get_arrays(0)
		var distant := car.far_body.mesh.surface_get_arrays(0)
		var colours: PackedColorArray = shell[Mesh.ARRAY_COLOR]
		var merged: PackedColorArray = distant[Mesh.ARRAY_COLOR]
		var indices: PackedInt32Array = distant[Mesh.ARRAY_INDEX]
		check(indices.size()>merged.size(),"distant paint reuses vertices")
		var shaded := false
		var matches := true
		for i in colours.size():
			var tint := colours[i]
			if tint.r<0.9: shaded = true
			if absf(tint.r-merged[i].r)>0.005: matches = false
		check(shaded and matches and car.paint_material.vertex_color_use_as_albedo,"shell shading survives the distance change")
		check(merged.size()>colours.size() and merged[-1]==Color.WHITE,"wing paint stays at full strength")
		var paint := PackedVector3Array()
		var trim := PackedVector3Array()
		for part: MeshInstance3D in [car.shell,car.front_wing_part,car.rear_wing_part]:
			for surface in part.mesh.get_surface_count():
				var faces := surface_vertices(part.mesh,surface)
				if surface==0: paint.append_array(part.transform*faces)
				else: trim.append_array(part.transform*faces)
		check(shadow.mesh.get_surface_count()==1 and surface_vertices(shadow.mesh,0)==paint+trim,"body and wing triangles retained")
		check(surface_vertices(joined.mesh,0)==paint,"joined paint keeps the original triangles")
		check(surface_vertices(joined.mesh,1)==surface_vertices(car.shell.mesh,1)+car.front_wing_part.transform*surface_vertices(car.front_wing_part.mesh,1),"joined carbon keeps the original triangles")
		check(surface_vertices(joined.mesh,2)==surface_vertices(car.shell.mesh,2)+car.rear_wing_part.transform*surface_vertices(car.rear_wing_part.mesh,1),"joined accents keep the original triangles")
	var car := race.cars[0]
	car.front_wing = 0.1
	car.show_wings()
	check(not car.intact_body.visible and car.shell.layers==1 and car.front_wing_part.layers==1,"damage restores separate meshes")
	check(not car.body_shadow.visible and car.front_wing_part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,"bent wing casts its own shadow")
	car.repair_front_wing()
	check(car.body_shadow.visible,"repair restores shared shadow")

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
		check_car_shadows()
		while race.warmup.busy:
			if race.world_frozen: race.menu_command("resume")
			await process_frame
		var first := race.cars[0].s
		for tick in range(65):
			if race.world_frozen: race.menu_command("resume")
			await physics_frame
		check(race.cars[0].s>first,"race start")
		race.effects.update_contacts(race.cars,race.camera.global_position)
		var contacts := race.effects.contacts.multimesh
		var floors := 0
		var tyres := 0
		for car in race.cars:
			if not car.visible or car.global_position.distance_squared_to(race.camera.global_position)>10000: continue
			tyres += car.wheel_grounded.count(true)
			if car.wheel_grounded.has(false): continue
			floors += 1
		check(floors>0 and contacts.visible_instance_count==tyres+floors,"grounded tyres and floor shadows")
		# The headless renderer does not retain individual MultiMesh transforms.
		if DisplayServer.get_name()!="headless":
			var elongated := 0
			for i in contacts.visible_instance_count:
				if contacts.get_instance_transform(i).basis.z.length()>4.0: elongated += 1
			check(elongated==floors,"floor shadow dimensions")
		var light := race.track.illumination
		var mat: ShaderMaterial = race.track.pavement_materials[Track.Pavement.ASPHALT]
		check(light.shade!=null and mat.get_shader_parameter("shade_map")==light.shade,"baked shade")
		if id=="monaco":
			check(mat.get_shader_parameter("tunnel")==Vector2(race.track.get("tunnel_start"),race.track.get("tunnel_end")),"portal positions")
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
		for step in range(0,race.track.mast_heads.size(),7):
			var view := race.track.mast_heads[step]+Vector3(13,-9,6)
			var distances: Array[float] = []
			for head in race.track.mast_heads:
				var d := head.distance_squared_to(view)
				if d<14400.0: distances.append(d)
			distances.sort()
			var heads := race.track.nearest_heads(view)
			check(heads.size()==mini(distances.size(),4),"nearest light count")
			for k in range(mini(heads.size(),distances.size())):
				check(heads[k].distance_squared_to(view)==distances[k],"nearest light distance")
		check(mat.get_shader_parameter("fixture_map")==light.lights and race.night,"night texture")
		var field := light.spill.get_image()
		var extent := Vector2(light.bounds.size)*light.metres
		for head in race.track.mast_heads:
			var uv := (Vector2(head.x,head.z)-light.origin)/extent
			check(field.get_pixelv(Vector2i(uv*Vector2(field.get_size()))).r>0,"light reaches mast")
		for receiver: ShaderMaterial in race.track.barrier_materials.values()+race.track.ground_materials.values()+[race.track.tree_material,mat]:
			check(receiver.get_shader_parameter("night") and receiver.get_shader_parameter("lamp_field")==light.spill,"night spill")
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
		print(id," cars=",race.cars.size()," lamps=",light.fixtures.size()," contrast=",snappedf(high-low,0.01)," failures=",failures)
		if colour and DisplayServer.get_name()!="headless":
			paused = true
			race.hud.hide()
			race.guide.hide()
			race.profile.options.time_of_day = 1
			race.refresh_night()
			var position: float = race.track.bends[0].x-80
			if id=="spa": position = Track.LINE+830
			if id=="suzuka": position = race.track.bends[1].x+25
			if id=="monaco": position = race.track.get("tunnel_start")+65.0
			if id=="abu_dhabi": position = Track.LINE+50.0
			var lane := 13.5 if id=="abu_dhabi" else 0.0
			var eye := race.track.road(position,lane)+Vector3.UP*1.12
			race.camera.look_at_from_position(eye,race.track.road(position+28,lane)+Vector3.UP*1.12)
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
	if id in ["monaco","abu_dhabi"]:
		var floor_patch := img.get_region(Rect2i(img.get_width()*2/5,img.get_height()*3/4,img.get_width()/5,img.get_height()/8))
		floor_patch.resize(1,1,Image.INTERPOLATE_LANCZOS)
		var road := floor_patch.get_pixel(0,0).get_luminance()
		print(id," ",state," road=",road)
		check(road>0.075 and road<0.65,"covered road visible in "+state)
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
