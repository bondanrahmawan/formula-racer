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
	var edges := ids.has("--edges")
	ids.erase("--edges")
	if ids.is_empty(): ids = Race.COURSE_PATHS.keys()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://pavement_test.cfg"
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
		print(id," grid ready ",race.cars.size())
		while race.warmup.busy:
			if race.world_frozen: race.menu_command("resume")
			await process_frame
		var first := race.cars[0].s
		for tick in range(65):
			if race.world_frozen: race.menu_command("resume")
			await physics_frame
		check(race.cars[0].s>first,"race start")
		check_surface()
		if DisplayServer.get_name()!="headless":
			paused = true
			race.hud.hide()
			race.guide.hide()
			var station: float = race.track.bends[0].x-80.0
			race.camera.global_position = race.track.road(station)+Vector3.UP*1.5
			race.camera.look_at(race.track.road(station+11))
			await capture()
			if edges: await inspect_edges()
			paused = false
	race.queue_free()
	await process_frame
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func capture() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(768,432)
	print("VIEW:",Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.9)))

func inspect_edges() -> void:
	var track := race.track
	var seen := {}
	for i in track.centres.size()-1:
		var s := i*Track.STEP
		for side: float in [-1.0,1.0]:
			var cell := track.boundaries.at(s,side)
			var edge := track.edge_at(s,side)
			if not seen.has("kerb") and cell.width>0.8 and track.kerb_width(s+4,side)>0.8:
				seen.kerb = true
				race.camera.look_at_from_position(track.road(s,side*(edge-1.1))+Vector3.UP*0.9,
					track.road(s+4,side*(edge+0.45)))
				await capture()
			if not seen.has("drain") and cell.layers.w==Track.Boundary.Ground.DRAIN and cell.ends.w-cell.ends.z>0.18:
				seen.drain = true
				var lane := side*(cell.ends.w-0.12)
				race.camera.look_at_from_position(track.verge_floor(s,lane-side*1.7)+Vector3.UP,
					track.verge_floor(s+2,lane))
				await capture()
			if seen.size()==2: return

func check_surface() -> void:
	var track := race.track
	var profile := track.pavement_profile
	var map := race.surface_map
	var material: ShaderMaterial = track.pavement_materials[Track.Pavement.ASPHALT]
	check(material.get_shader_parameter("paving")==profile.texture and material.get_shader_parameter("residue")==map.residue_texture,"surface textures")
	var joints := profile.texture.get_image()
	check(joints.get_width()==2 and joints.get_height()==profile.mix_at.size(),"surface profile dimensions")
	var cuts := 0
	for i in range(1,profile.mix_at.size()):
		var join := joints.get_pixel(1,i)
		check(joints.get_pixel(1,i-1).g==join.r,"matching seam across mesh segments")
		if profile.mix_at[i]!=profile.mix_at[i-1]:
			cuts += 1
			check(join.r==1.0 and absf(profile.lift[i])>0,"visible cut on physical resurfacing joint")
	check(cuts>=2,"resurfaced section")
	check(not track.barrier_materials.is_empty(),"barrier finish")
	for finish: ShaderMaterial in track.barrier_materials.values():
		check(finish.get_shader_parameter("wet")==track.wet,"barrier weather")
	var repeat := Track.PavementProfile.new(track)
	check(profile.lift==repeat.lift and profile.mix_at==repeat.mix_at,"repeatable joints and materials")
	check(profile.mix_at.count(profile.mix_at[0])<profile.mix_at.size() and profile.lift[0]==profile.lift[-1],"resurfacing and lap seam")
	var highest: float = Array(profile.lift).max()
	check(highest>0.003 and highest<=0.016,"joint height")
	var station := profile.lift.find(highest)*Track.STEP
	var point := track.road(station)
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.3,point-Vector3.UP*0.3,1)
	var hit := track.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty() and absf(hit.position.y-point.y)<0.002,"visible joint matches wheel collision")
	var traffic := false
	var shade := 0.0
	var corner := 0
	for row in range(map.rows):
		if absf(map.outside[row])>absf(map.outside[corner]): corner = row
		shade = maxf(shade,map.residue.get_pixel(map.centre,row).g)
		for x in range(2*map.centre+1):
			if map.cells.get_pixel(x,row).r>0: traffic = true
	check(traffic,"race traffic deposits rubber")
	check(shade>0 and map.water(Color(0,0,0,0),0.25,0.6,shade)>map.water(Color(0,0,0,0),0.25,0.6),"shelter slows drying")
	var side := int(signf(map.outside[corner]))
	var x := map.centre
	map.cross_row(corner,0,0,0,45)
	check(map.cells.get_pixel(x+3*side,corner).g>map.cells.get_pixel(x-3*side,corner).g,"marbles collect outside")
	var row := int(map.rows*0.43)
	map.cross_row(row,-2,0,0,45)
	map.cross_row(row,0,0,0,45,1)
	map.cross_row(row,2,0,0,45,0,1)
	var normal := map.cells.get_pixel(x-2,row).r
	check(map.cells.get_pixel(x,row).r>normal and map.cells.get_pixel(x+2,row).r>normal,"braking and spin deposits")
	map.cross_row(row,1,0,0,30,0,0,0.8)
	var soil := map.residue_at(row/map.rows_per_metre,1).r
	check(soil>0 and map.grip(Color(0,0,0,0),0,soil)<1,"transferred debris reduces grip")
	map.advance(30,true,1)
	check(map.residue_at(row/map.rows_per_metre,1).r<soil,"rain washes dirt")
	track.set_wet(true)
	for finish: ShaderMaterial in track.barrier_materials.values():
		check(finish.get_shader_parameter("wet")==true,"barriers receive rain")
	track.set_wet(race.wet)
	print(track.circuit_id," cars=",race.cars.size()," peak_mm=",snappedf(highest*1000,0.1)," shade=",snappedf(shade,0.01)," failures=",failures)
