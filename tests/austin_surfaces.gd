extends SceneTree

# Inspect the actual apron triangles, including the diagonal overlay and
# tapers. The road UV gives the wheel query's lane and station in metres.
const Austin := preload("res://src/tracks/austin.gd")
const Ground := Austin.Boundary.Ground
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures<=8: push_error(label)

func run() -> void:
	var track := Austin.new()
	root.add_child(track)
	var apron: ShaderMaterial = track.pavement_materials[Austin.Pavement.APRON]
	for enabled in [false,true,false]:
		track.set_ultra_scenery(enabled)
		check(track.ultra_extras.visible==enabled,"Austin scenery visibility")
		check((apron.get_shader_parameter("ultra_detail")==true)==enabled,"Austin apron preset")
	check(apron.get_shader_parameter("use_ultra_paint")==true,"Austin pigments enabled")
	var counts := [0,0,0,0,0]
	for item in track.road_meshes.get_children():
		if not item is MeshInstance3D or item.mesh.surface_get_material(0)!=apron: continue
		var arrays: Array = item.mesh.surface_get_arrays(0)
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0,indices.size(),3):
			var ink := roundi(colours[indices[i]].a*5.0)
			if ink==5: continue
			var a := uv[indices[i]]
			var b := uv[indices[i+1]]
			var c := uv[indices[i+2]]
			if absf((b-a).cross(c-a))<0.001: continue
			var centre := (a+b+c)/3.0
			var cell := track.boundaries.at(centre.y,centre.x)
			var ground := cell.surface(absf(centre.x),fposmod(centre.y,track.STEP)/track.STEP)
			var valid := ground in [Ground.ASPHALT,Ground.DIRTY] if ink==Austin.Ink.PAVING else ground==Ground.PAINT
			check(valid,"Pigment %d on ground %d at %s" % [ink,ground,centre])
			counts[ink] += 1
	for ink in Austin.Ink.values(): check(counts[ink]>0,"Missing pigment %d"%ink)
	print("Austin apron triangles by pigment ",counts," failures ",failures)
	quit(1 if failures else 0)
