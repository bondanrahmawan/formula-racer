extends Node3D

const STEEL := Color("#455460")
const CONCRETE := Color("#aaa99e")
const SHIRTS := [Color("#e7ded1"),Color("#474f60"),Color("#b94038"),Color("#447c9c"),Color("#d9a74f")]
const SKIN := [Color("#dfa985"),Color("#ad7657"),Color("#885b46"),Color("#edc4a3")]

var parts: Array[Transform3D] = []
var colors: Array[Color] = []
var heads: Array[Transform3D] = []
var skin: Array[Color] = []

func piece(at: Vector3,size: Vector3,color: Color) -> void:
	parts.append(Transform3D(Basis.from_scale(size),at))
	colors.append(color)

# Local +X goes away from the track and +Z runs along the seating rows.
func populate(length_m: float,rows: int,accent: Color,covered: bool,seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var depth := rows*1.45
	var columns := floori((length_m-1.0)/0.86)
	for row in range(rows):
		var x := row*1.45
		var y := 1.05+row*0.72
		piece(Vector3(x,y/2.0-0.5,0),Vector3(1.45,y+1,length_m),CONCRETE)
		for col in range(columns):
			var z := (col-(columns-1)*0.5)*0.86
			if absf(z)<0.85: continue
			piece(Vector3(x,y+0.11,z),Vector3(0.50,0.22,0.66),accent)
			if rng.randf()<0.15: continue
			var h := rng.randf_range(0.44,0.61)
			var shirt: Color = accent if rng.randf()<0.32 else SHIRTS[rng.randi_range(0,SHIRTS.size()-1)]
			piece(Vector3(x-0.23,y+0.20,z),Vector3(0.47,0.20,0.35),Color("#424955"))
			piece(Vector3(x,y+0.27+h/2,z),Vector3(0.31,h,0.44),shirt)
			heads.append(Transform3D(Basis.from_scale(Vector3(0.25,0.29,0.24)),Vector3(x,y+h+0.40,z)))
			skin.append(SKIN[rng.randi_range(0,SKIN.size()-1)])
		piece(Vector3(x-0.90,y-0.29,0),Vector3(0.36,0.14,1.4),Color("#c8bf9d"))
	var back := depth-0.9
	var top := 1.05+(rows-1)*0.72
	for z: float in [-length_m*0.47,0.0,length_m*0.47]:
		var rail_height := top+3.0 if covered else top+1.0
		piece(Vector3(back,rail_height/2,z),Vector3(0.14,rail_height,0.14),STEEL)
		if covered:
			piece(Vector3((back-1.1)/2.0,top+2.84,z),Vector3(back+1.1,0.23,0.16),STEEL)
			var brace := Basis(Vector3.BACK,deg_to_rad(-32.0)).scaled_local(Vector3(2.6,0.16,0.15))
			parts.append(Transform3D(brace,Vector3(back-1.0,top+2.11,z)))
			colors.append(STEEL)
		piece(Vector3(-0.67,1.55,z),Vector3(0.08,1.0,0.08),STEEL)
	piece(Vector3(-0.67,2.03,0),Vector3(0.09,0.09,length_m),STEEL)
	piece(Vector3(back,top+1.0,0),Vector3(0.10,0.10,length_m),STEEL)
	if covered:
		piece(Vector3(depth*0.5-0.8,top+3.03,0),Vector3(depth+0.7,0.18,length_m),Color("#d9d8ce"))
		piece(Vector3(-1.10,top+2.94,0),Vector3(0.16,0.34,length_m),accent)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	var boxes := BoxMesh.new()
	boxes.material = mat
	add_batch(boxes,parts,colors)
	var head := SphereMesh.new()
	head.radius = 0.5
	head.height = 1.0
	head.radial_segments = 6
	head.rings = 2
	head.material = mat
	add_batch(head,heads,skin)
	parts.clear()
	colors.clear()
	heads.clear()
	skin.clear()

func add_batch(mesh: Mesh,poses: Array[Transform3D],tints: Array[Color]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in range(poses.size()):
		batch.set_instance_transform(i,poses[i])
		batch.set_instance_color(i,tints[i])
	var item := MultiMeshInstance3D.new()
	item.multimesh = batch
	add_child(item)
