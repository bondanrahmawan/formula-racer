extends SceneTree

# Exercise live changes on a full grid, including a circuit loaded with Ultra active.
const Race := preload("res://src/race/race.gd")
const Woodland := Race.Track.Woodland
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(race.profile.circuit+" "+label)

func settings() -> Array:
	var env := race.env
	return [root.scaling_3d_scale,root.msaa_3d,env.tonemap_exposure,env.tonemap_mode,
		env.adjustment_contrast,env.adjustment_saturation,env.ambient_light_color,
		env.ambient_light_energy,env.fog_density,env.fog_light_color,env.glow_enabled,
		race.sun.light_color,race.sun.shadow_enabled,race.sun.directional_shadow_max_distance]

func check_materials(on: bool) -> void:
	var track := race.track
	var materials := track.pavement_materials.values()+track.ground_materials.values()+track.barrier_materials.values()
	materials.append_array([race.air,track.board_material,track.tree_material])
	for mat: ShaderMaterial in materials:
		check((mat.get_shader_parameter("ultra_detail")==true)==on,"material "+mat.shader.resource_path)
	var firs := 0
	for item in track.scenery.drawn:
		if item.material_override!=track.tree_material: continue
		var mesh := item.multimesh.mesh
		if mesh==Woodland.spruce or mesh==Woodland.crowns.conifer:
			check((mesh==Woodland.spruce)==on,"conifer model")
			firs += 1
	if track.circuit_id=="spa": check(firs>0,"Spa forest")
	check(track.ultra_extras.visible==on,"Ultra scenery")

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://ultra_graphics_test.cfg"
	race.profile.options.merge({"grid_size":22,"detail":2,"weather":0,"time_of_day":1},true)
	race.profile.circuit = "spa"
	root.add_child(race)
	race.set_spectate(true)
	for id in ["spa","monaco","bahrain"]:
		if id!="spa": race.select_circuit(id,false)
		race.set_weather(false)
		race.start_session("race")
		check(race.track.circuit_id==id and race.cars.size()==22,"grid")
		print(id," cars=",race.cars.size())
		check_materials(id!="spa")
		var saved := []
		for detail in [0,1,2,3,2,1,0,3]:
			race.profile.options.detail = detail
			race.apply_options()
			await process_frame
			check_materials(detail==3)
			if detail==3:
				check(race.env.tonemap_exposure<saved[2][2],"dedicated daylight grade")
			elif saved.size()==detail:
				saved.append(settings())
			else:
				check(settings()==saved[detail],"restore preset "+str(detail))
	print("FAILURES ",failures)
	quit(1 if failures else 0)
