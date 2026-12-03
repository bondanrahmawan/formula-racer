extends Node3D

# Batch the whole garage row. Each bay has its own frame so the row follows the lane.
var boxes: Array[Transform3D] = []
var tints: Array[Color] = []
var tyres: Array[Transform3D] = []
var strips: Array[Transform3D] = []

func piece(frame: Transform3D, at: Vector3, size: Vector3, tint: Color) -> void:
	boxes.append(frame*Transform3D(Basis.from_scale(size),at))
	tints.append(tint)

func bay(frame: Transform3D, width: float, index: int, accent: Color) -> void:
	var steel := Color("#414a50")
	var shell := Color("#ccd0cb")
	var marker := Color("#d7aa4b") if index==0 else accent
	piece(frame,Vector3(3.4,-1.0,0),Vector3(8.0,2.0,width),Color("#8c9291"))
	piece(frame,Vector3(7.2,2.0,0),Vector3(0.25,4.0,width),Color("#566165"))
	for side: float in [-1.0,1.0]:
		piece(frame,Vector3(3.7,1.95,side*(width/2-0.12)),Vector3(7.4,3.9,0.22),shell)
	piece(frame,Vector3(3.7,4.0,0),Vector3(7.6,0.24,width),steel)
	piece(frame,Vector3(0.1,3.72,0),Vector3(0.27,0.5,width),marker)
	piece(frame,Vector3(3.9,4.72,0),Vector3(6.8,1.30,width),shell)
	piece(frame,Vector3(0.44,4.74,0),Vector3(0.13,0.85,width-0.5),Color("#3e5963"))
	for z: float in [-0.25,0.0,0.25]:
		piece(frame,Vector3(0.34,4.75,z*width),Vector3(0.12,0.94,0.09),shell)
	piece(frame,Vector3(3.75,5.45,0),Vector3(7.55,0.18,width),shell)
	strips.append(frame*Transform3D(Basis.from_scale(Vector3(0.22,0.08,width*0.72)),Vector3(1.0,3.50,0)))
	# Tool chest, worktop and telemetry screen stay inside the service opening.
	piece(frame,Vector3(4.0,0.58,-width*0.26),Vector3(1.0,1.16,1.65),marker)
	piece(frame,Vector3(4.0,1.20,-width*0.26),Vector3(1.12,0.10,1.76),steel)
	for y: float in [0.42,0.73,1.02]:
		piece(frame,Vector3(3.48,y,-width*0.26),Vector3(0.04,0.045,1.25),shell)
	piece(frame,Vector3(6.94,2.05,0),Vector3(0.15,0.82,1.42),Color("#202c30"))
	for level in range(3):
		tyres.append(frame*Transform3D(Basis.IDENTITY,Vector3(2.2,0.17+level*0.35,width*0.30)))
	var number := Label3D.new()
	number.text = "BOX 01" if index==0 else "%02d"%(index+1)
	number.font_size = 64
	number.pixel_size = 0.009
	number.outline_size = 5
	number.transform = frame*Transform3D(Basis(Vector3.UP,-PI/2),Vector3(-0.06,3.72,0))
	add_child(number)

func finish() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var panel := BoxMesh.new()
	panel.material = paint
	batch(panel,boxes,tints)
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.19
	wheel.outer_radius = 0.52
	wheel.rings = 14
	wheel.ring_segments = 6
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("#292c31")
	rubber.roughness = 0.96
	wheel.material = rubber
	batch(wheel,tyres,[])
	var lamp := BoxMesh.new()
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color("#fff2cf")
	lamp.material = light
	batch(lamp,strips,[])
	boxes.clear()
	tints.clear()
	tyres.clear()
	strips.clear()

func batch(mesh: Mesh, poses: Array[Transform3D], colors: Array) -> void:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = not colors.is_empty()
	instances.mesh = mesh
	instances.instance_count = poses.size()
	for i in range(poses.size()):
		instances.set_instance_transform(i,poses[i])
		if instances.use_colors: instances.set_instance_color(i,colors[i])
	var item := MultiMeshInstance3D.new()
	item.multimesh = instances
	add_child(item)
