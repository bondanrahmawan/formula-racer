extends Node3D

const Teams := preload("res://src/data/team_grid.gd")
# Team colour roles of the pieces that take the colours of the team using a box.
const BASE := 0
const ACCENT := 1
# Batch the whole garage row. Each bay has its own frame so the row follows the lane.
var boxes: Array[Transform3D] = []
var tints: Array[Color] = []
var tyres: Array[Transform3D] = []
var strips: Array[Transform3D] = []
var screens: Array[Transform3D] = []
# Pieces in team colours: [instance, bay, role] for the garage row and for the paddock trucks.
var teamed: Array[Vector3i] = []
var truck_teamed: Array[Vector3i] = []
var truck_boxes: Array[Transform3D] = []
var truck_tints: Array[Color] = []
var panels: MultiMesh
var trucks: MultiMesh
var labels: Array[Label3D] = []
var painted: Array = []

func piece(frame: Transform3D, at: Vector3, size: Vector3, tint: Color, bay := -1, role := BASE) -> void:
	if bay>=0: teamed.append(Vector3i(boxes.size(),bay,role))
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
	piece(frame,Vector3(0.1,3.72,0),Vector3(0.27,0.5,width),marker,index,BASE)
	piece(frame,Vector3(0.09,3.43,0),Vector3(0.25,0.08,width),shell,index,ACCENT)
	piece(frame,Vector3(3.9,4.72,0),Vector3(6.8,1.30,width),shell)
	piece(frame,Vector3(0.44,4.74,0),Vector3(0.13,0.85,width-0.5),Color("#3e5963"))
	for z: float in [-0.25,0.0,0.25]:
		piece(frame,Vector3(0.34,4.75,z*width),Vector3(0.12,0.94,0.09),shell)
	piece(frame,Vector3(3.75,5.45,0),Vector3(7.55,0.18,width),shell)
	strips.append(frame*Transform3D(Basis.from_scale(Vector3(0.22,0.08,width*0.72)),Vector3(1.0,3.50,0)))
	# Tool chest, worktop and telemetry screen stay inside the service opening.
	piece(frame,Vector3(4.0,0.58,-width*0.26),Vector3(1.0,1.16,1.65),marker,index,BASE)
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
	labels.append(number)

# The team's stand on the pit wall in front of its box: a desk of screens on the wall top under
# an awning on two posts. frame stands on the pit wall's line at road level, +X toward the
# garages; the wall is 0.9 m high and 0.5 m thick. Nothing reaches more than 0.4 m into the
# pit lane, and only the awning, above the cars, more than that toward the track.
func stand(frame: Transform3D, index: int, accent: Color) -> void:
	var steel := Color("#414a50")
	for z: float in [-1.55,1.55]:
		piece(frame,Vector3(0.1,1.75,z),Vector3(0.1,1.7,0.1),steel)
	piece(frame,Vector3(-0.3,2.66,0),Vector3(1.4,0.12,3.7),accent,index,BASE)
	piece(frame,Vector3(-0.98,2.55,0),Vector3(0.05,0.2,3.7),Color("#ccd0cb"),index,ACCENT)
	piece(frame,Vector3(0,1.02,0),Vector3(0.5,0.08,3.1),steel)
	for z: float in [-0.75,0.0,0.75]:
		piece(frame,Vector3(0.1,1.32,z),Vector3(0.07,0.42,0.6),Color("#1d2529"))
		screens.append(frame*Transform3D(Basis.from_scale(Vector3(0.02,0.34,0.52)),Vector3(0.06,1.32,z)))

func finish() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var panel := BoxMesh.new()
	panel.material = paint
	panels = batch(panel,boxes,tints,self)
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.19
	wheel.outer_radius = 0.52
	wheel.rings = 14
	wheel.ring_segments = 6
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("#292c31")
	rubber.roughness = 0.96
	wheel.material = rubber
	batch(wheel,tyres,[],self)
	var lamp := BoxMesh.new()
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color("#fff2cf")
	lamp.material = light
	batch(lamp,strips,[],self)
	var glass := BoxMesh.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("#5d8fa8")
	glass.material = glow
	batch(glass,screens,[],self)
	boxes.clear()
	tints.clear()
	tyres.clear()
	strips.clear()
	screens.clear()
	if not painted.is_empty(): paint_teams(painted)

# A piece of a paddock truck or motorhome in the colours of the team using bay index.
func truck_piece(pose: Transform3D, index: int, role: int) -> void:
	truck_teamed.append(Vector3i(truck_boxes.size(),index,role))
	truck_boxes.append(pose)
	truck_tints.append(Color("#efece3"))

func finish_paddock(parent: Node) -> void:
	if truck_boxes.is_empty(): return
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var panel := BoxMesh.new()
	panel.material = paint
	trucks = batch(panel,truck_boxes,truck_tints,parent)
	truck_boxes.clear()
	truck_tints.clear()
	if not painted.is_empty(): paint_teams(painted)

# Dresses each box in the team using it: the field's cars in order, then the teams not racing.
func paint_teams(teams: Array) -> void:
	painted = teams.duplicate()
	var order := teams.duplicate()
	for team in range(Teams.NAMES.size()):
		if not order.has(team): order.append(team)
	for k in range(labels.size()):
		labels[k].text = str(Teams.NAMES[order[k%order.size()]]).to_upper()
	for pair: Array in [[panels,teamed],[trucks,truck_teamed]]:
		var instances: MultiMesh = pair[0]
		if instances==null: continue
		for part: Vector3i in pair[1]:
			var team: int = order[part.y%order.size()]
			instances.set_instance_color(part.x,Color(Teams.BASE[team] if part.z==BASE else Teams.ACCENT[team]))

func batch(mesh: Mesh, poses: Array[Transform3D], colors: Array, parent: Node) -> MultiMesh:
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
	parent.add_child(item)
	return instances
