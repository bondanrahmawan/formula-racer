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
	race.profile.file = "user://venue_test.cfg"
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
		var track := race.track
		check_vegetation(track)
		check_scale_and_visibility(track)
		for car in race.cars:
			check(car.tyre_mesh==race.cars[0].tyre_mesh and car.hub_mesh==race.cars[0].hub_mesh and car.opposite_hub_mesh==race.cars[0].opposite_hub_mesh,"shared wheel meshes")
			for spinner in car.spin_nodes:
				check(spinner.get_child(1).material_override==car.wheel_finish and spinner.get_child(1).mesh.get_surface_count()==1,"independent tyre and brake finish")
		var venue := track.venue
		check(venue.GALLERIES.has(id),"pit gallery profile")
		var garages := track.garages
		check(garages.bay_frames.size()==11 and garages.roofs.size()==11,"canopy on every pit box")
		check(garages.glazing.size()>=33 and garages.glazing.size()==garages.reflections.size(),"recessed glazing")
		for roof: Transform3D in garages.roofs:
			check(roof.is_finite() and roof.basis.determinant()>0,"canopy geometry")
		var roles := {}
		for site in venue.sites:
			roles[site.role] = roles.get(site.role,0)+1
			var side := signf(site.lane)
			check(absf(site.lane)>track.wall_at(site.s,side)+1.5,"wall clearance")
			check(track.clear_of_road(site.position,track.half_width+1.0),"road clearance")
			check(track.tunnel_cover(site.s)==0 and not track.in_pits(site.position,8.0),"tunnel or pit overlap")
			check(not track.boundaries.at(site.s,side).protected_exit,"blocked exit")
			check(track.on_dry_ground(site.position),"water overlap")
		check(roles.has("terrace") and roles.has("shelter"),"hospitality and shelter coverage")
		check(roles.has("post"),"marshal coverage")
		check(roles.has("medical") and roles.has("crane") and roles.has("tow"),"recovery coverage")
		check(roles.has("power") and roles.has("photo"),"support equipment")
		check(track.boundaries.access_s<0 or venue.gates==2,"recovery gates")
		check(track.scenery.drawn.size()>0 and track.garages!=null,"batched scenery and garages")
		print(id," cars=",race.cars.size()," ",roles," shrubs=",venue.understory," gates=",venue.gates," failures=",failures)
		if DisplayServer.get_name()!="headless":
			paused = true
			race.hud.hide()
			race.guide.hide()
			var crane: Dictionary = venue.sites[0]
			var garage: Transform3D = track.garages.bay_frames[5]
			var positions := [
				[track.road(crane.s-19)+Vector3.UP*1.6,crane.position+Vector3.UP*2.2],
				[garage*Vector3(-11,1.58,-4),garage*Vector3(1,2.3,1)]]
			var stand := track.find_child("Grandstand*",true,false) as Node3D
			if stand!=null:
				positions.append([stand.global_transform*Vector3(-17,2.0,-13),stand.global_transform*Vector3(2,4,0)])
			if venue.terrace_view!=Transform3D.IDENTITY:
				positions.append([venue.terrace_view*Vector3(-19,0.4,-12),venue.terrace_view*Vector3(4,4,0)])
			for shot in positions:
				race.camera.look_at_from_position(shot[0],shot[1])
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

func check_vegetation(track: Track) -> void:
	var plants := 0
	var patches := 0
	var stones := 0
	var far := 0
	for item in track.scenery.drawn:
		var mm := item.multimesh
		if mm.mesh.resource_name in ["VergeGrass","VergeStone"]:
			if mm.mesh.resource_name=="VergeGrass": patches += mm.instance_count
			else: stones += mm.instance_count
			check(item.get_parent()==track.scenery.extras and item.visibility_range_end<=150,"ground cover distance and detail")
			if DisplayServer.get_name()=="headless": continue
			for i in mm.instance_count:
				var pos := item.global_transform*mm.get_instance_transform(i).origin
				check(track.clear_of_road(pos,track.half_width+0.5) and not track.in_pits(pos,1.0),"verge clearance")
		elif item.material_override==track.tree_material:
			if mm.mesh==track.scenery.far_woodland_mesh: far += mm.instance_count
			elif item.visibility_range_begin==0: plants += mm.instance_count
	check(plants>0,"missing vegetation")
	check(far>0 or track.tree_mix.size()==1 and track.tree_mix.has("bush"),"missing distant crowns")
	var grassy := not track.boundaries.street or track.circuit_id=="melbourne"
	check((patches>0)==grassy,"natural verge coverage")
	check((stones>0)==(track.circuit_id in ["bahrain","abu_dhabi"]),"desert stones")

func check_scale_and_visibility(track: Track) -> void:
	var cells := {}
	var minimum := INF
	var maximum := 0.0
	for edges: Vector2 in track.profile_edges.edges:
		minimum = minf(minimum,edges.y-edges.x)
		maximum = maxf(maximum,edges.y-edges.x)
	check(minimum>4.0 and maximum<35.0,"road width in metres")
	for item in track.scenery.drawn:
		if item.material_override!=track.tree_material: continue
		if item.multimesh.mesh!=track.scenery.far_woodland_mesh and not track.scenery.near_woodland_meshes.has(item.multimesh.mesh): continue
		if item.visibility_range_begin==0 and item.visibility_range_end==Track.Woodland.BUSH_REACH: continue
		var key := Vector2(item.position.x,item.position.z)
		var box := item.custom_aabb if item.custom_aabb.has_volume() else item.multimesh.get_aabb()
		var centre := item.position+box.get_center()
		var reach := maxf(item.visibility_range_begin,item.visibility_range_end)
		if not cells.has(key): cells[key] = [centre,reach,0,0]
		var cell: Array = cells[key]
		if DisplayServer.get_name()!="headless":
			check(centre.distance_to(cell[0])<0.01 and reach==cell[1],"matching tree visibility thresholds")
			check(box.grow(0.001).encloses(item.multimesh.get_aabb()),"all tree instances inside culling bounds")
		cell[2 if item.visibility_range_begin==0 else 3] += item.multimesh.instance_count
	for cell: Array in cells.values(): check(cell[2]==cell[3],"matching tree populations")
	print(track.circuit_id," width_m=",snappedf(minimum,0.01),"..",snappedf(maximum,0.01)," tree_cells=",cells.size())
