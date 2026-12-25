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
var glazing: Array[Transform3D] = []
var reflections: Array[Color] = []
var roofs: Array[Transform3D] = []
var panels: MultiMesh
var trucks: MultiMesh
var engineers_mm: MultiMesh
var crew_mm: MultiMesh
var labels: Array[Label3D] = []
var painted: Array = []
# Pit-wall engineers and dynamic pit-box crew (8 active stop mechanics + 2 inside-garage mechanics per bay).
var engineer_poses: Array[Transform3D] = []
var engineer_tints: Array[Color] = []
var engineer_teamed: Array[Vector3i] = []
var bay_frames: Array[Transform3D] = []
var crew_poses: Array[Transform3D] = []
var crew_tints: Array[Color] = []
var crew_teamed: Array[Vector3i] = []
var bay_blends := PackedFloat32Array()
var bay_last_states := PackedInt32Array()
const CREW_PER_BAY := 10
# Local offsets in bay frame (+X into garage, -X toward pit box at x = -2.25, Z along pit lane).
const CREW_IDLE := [
	Vector3(0.55,0,-2.35), Vector3(0.55,0,-0.80), Vector3(0.55,0,0.80), Vector3(0.55,0,2.35),
	Vector3(0.75,0,-3.10), Vector3(0.75,0,3.10), Vector3(1.15,0,-1.40), Vector3(1.15,0,1.40),
	Vector3(2.85,0,-1.75), Vector3(3.65,0,1.55)
]
const CREW_READY := [
	Vector3(-1.15,0,-1.85), Vector3(-1.15,0,1.85), Vector3(-3.35,0,-1.85), Vector3(-3.35,0,1.85),
	Vector3(-2.25,0,-3.35), Vector3(-2.25,0,3.35), Vector3(-0.95,0,-0.45), Vector3(-0.95,0,0.45),
	Vector3(2.85,0,-1.75), Vector3(3.65,0,1.55)
]
const CREW_SERVICE := [
	Vector3(-1.28,0,-1.55), Vector3(-1.28,0,1.55), Vector3(-3.22,0,-1.55), Vector3(-3.22,0,1.55),
	Vector3(-2.25,0,-2.95), Vector3(-2.25,0,2.95), Vector3(-1.18,0,-0.35), Vector3(-1.18,0,0.35),
	Vector3(2.85,0,-1.75), Vector3(3.65,0,1.55)
]
const CREW_RELEASE := [
	Vector3(-0.55,0,-2.15), Vector3(-0.55,0,2.15), Vector3(-3.65,0,-2.25), Vector3(-3.65,0,2.25),
	Vector3(-0.75,0,-3.10), Vector3(-0.75,0,3.10), Vector3(-0.45,0,-0.65), Vector3(-0.45,0,0.65),
	Vector3(2.85,0,-1.75), Vector3(3.65,0,1.55)
]

func piece(frame: Transform3D, at: Vector3, size: Vector3, tint: Color, bay := -1, role := BASE) -> void:
	if bay>=0: teamed.append(Vector3i(boxes.size(),bay,role))
	boxes.append(frame*Transform3D(Basis.from_scale(size),at))
	tints.append(tint)

func bay(frame: Transform3D, width: float, index: int, accent: Color, venue = null) -> void:
	var steel := Color("#414a50")
	var shell := Color("#ccd0cb")
	if venue!=null:
		shell = shell.lerp(venue.accent,0.11)
		var trim: Color = venue.accent
		piece(frame,Vector3(6.76,2.17,0),Vector3(0.17,0.20,width-0.6),trim)
		for k in 3:
			piece(frame,Vector3(6.35,0.65,(k-1)*width*0.21),Vector3(0.88,1.30,width*0.19),steel)
			piece(frame,Vector3(5.89,0.93,(k-1)*width*0.21),Vector3(0.05,0.07,width*0.15),shell)
		piece(frame,Vector3(3.68,3.47,width*0.30),Vector3(6.38,0.09,0.12),steel)
		piece(frame,Vector3(6.79,1.78,width*0.30),Vector3(0.12,3.36,0.12),steel)
	var interior := Color("#232a2f")
	var marker := Color("#d7aa4b") if index==0 else accent
	piece(frame,Vector3(3.4,-1.0,0),Vector3(8.0,2.0,width),Color("#7c8281"))
	# Deep recessed interior back wall and dark ceiling soffit give open garages real depth.
	piece(frame,Vector3(7.2,2.0,0),Vector3(0.25,4.0,width),interior)
	piece(frame,Vector3(3.7,3.82,0),Vector3(7.1,0.14,width-0.44),interior)
	for side: float in [-1.0,1.0]:
		piece(frame,Vector3(3.7,1.95,side*(width/2-0.12)),Vector3(7.4,3.9,0.22),shell)
		piece(frame,Vector3(3.9,1.90,side*(width/2-0.26)),Vector3(6.8,3.6,0.06),interior)
	piece(frame,Vector3(3.7,4.0,0),Vector3(7.6,0.24,width),steel)
	piece(frame,Vector3(0.1,3.72,0),Vector3(0.27,0.5,width),marker,index,BASE)
	piece(frame,Vector3(0.09,3.43,0),Vector3(0.25,0.08,width),shell,index,ACCENT)
	# Overhead F1 pit-box gantry boom cantilevered out over the service box.
	piece(frame,Vector3(-1.35,3.38,0),Vector3(2.8,0.16,0.28),steel)
	piece(frame,Vector3(-2.68,3.22,0),Vector3(0.24,0.34,1.35),marker,index,BASE)
	piece(frame,Vector3(-2.78,3.02,0),Vector3(0.08,0.08,1.15),shell,index,ACCENT)
	strips.append(frame*Transform3D(Basis.from_scale(Vector3(0.12,0.06,0.95)),Vector3(-2.55,3.06,0)))
	gallery(frame,width,index,shell,steel,venue)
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
	bay_frames.append(frame)
	bay_blends.append(0.0)
	bay_last_states.append(0)
	for m in range(CREW_PER_BAY):
		crew_teamed.append(Vector3i(crew_poses.size(),index,BASE if m<8 else ACCENT))
		var yaw := -PI*0.5 if m<8 else (PI*0.35 if m==8 else -PI*0.65)
		crew_poses.append(frame*Transform3D(Basis(Vector3.UP,yaw),CREW_IDLE[m]))
		crew_tints.append(marker)

# The team's stand on the pit wall in front of its box: a desk of screens on the wall top under
# an awning on two posts. frame stands on the pit wall's line at road level, +X toward the
# garages; the wall is 0.9 m high and 0.5 m thick. Nothing reaches more than 0.4 m into the
# pit lane, and only the awning, above the cars, more than that toward the track.
# The terrace sits on the existing slab. +X runs away from the pit lane.
func gallery(frame: Transform3D,width: float,index: int,shell: Color,steel: Color,venue) -> void:
	var spec: Vector4 = venue.gallery if venue!=null else Vector4(5,1.4,0.2,4)
	var trim: Color = venue.accent if venue!=null else steel
	var divisions := int(spec.x)
	var setback := spec.y
	var span := (width-0.4)/divisions
	var service := index%int(spec.w)==0
	var rise := spec.z*(0.60 if service else 1.0)
	var eave := 6.72
	piece(frame,Vector3((7.4+setback)*0.5,5.4,0),Vector3(7.4-setback,2.56,width),shell)
	piece(frame,Vector3(setback-0.09,6.53,0),Vector3(0.32,0.38,width),steel)
	piece(frame,Vector3(0.04,4.21,0),Vector3(0.22,0.2,width),trim)
	piece(frame,Vector3(0.07,5.15,0),Vector3(0.07,0.07,width),steel)
	piece(frame,Vector3(0.07,4.74,0),Vector3(0.04,0.04,width),steel)
	for j in divisions+1:
		var z := (j-divisions*0.5)*span
		piece(frame,Vector3(setback-0.14,5.28,z),Vector3(0.19,2.24,0.09),steel)
		piece(frame,Vector3(0.07,4.65,z),Vector3(0.07,1.04,0.07),steel)
		if j==divisions: break
		var centre := z+span*0.5
		if service and j==0:
			piece(frame,Vector3(setback-0.13,5.22,centre),Vector3(0.23,2.2,span),trim)
			for h in 5:
				piece(frame,Vector3(setback-0.27,5.36+h*0.13,centre),Vector3(0.11,0.065,span*0.74),steel)
		else:
			glazing.append(frame*Transform3D(Basis.from_scale(Vector3(0.06,1.94,span-0.06)),Vector3(setback-0.05,5.33,centre)))
			reflections.append(Color("#405d70").lerp(Color("#8097a3"),0.11*posmod(index*3+j*7,5)))
	for side: float in [-1.0,1.0]:
		var z := side*(width*0.5-0.12)
		piece(frame,Vector3(0.34,5.41,z),Vector3(0.18,2.62,0.2),shell)
		piece(frame,Vector3(setback*0.5,5.15,z),Vector3(setback,0.08,0.07),steel)
	# Inclined canopy with a deep folded edge and shaded soffit.
	var reach := setback+0.62
	var pitch := Basis(Vector3.BACK,-atan2(rise,reach))
	roofs.append(frame*Transform3D(pitch.scaled_local(Vector3(Vector2(reach,rise).length(),0.2,width)),Vector3(setback-reach*0.5,eave+rise*0.5,0)))
	piece(frame,Vector3(-0.60,eave+rise-0.04,0),Vector3(0.14,0.31,width),shell)
	piece(frame,Vector3(-0.59,eave+rise-0.23,0),Vector3(0.13,0.08,width),trim)
	piece(frame,Vector3((7.55+setback)*0.5,eave,0),Vector3(7.55-setback,0.20,width),shell)
	if service:
		piece(frame,Vector3(4.6,7.22,0),Vector3(2.5,0.84,width*0.46),steel)
		piece(frame,Vector3(4.6,7.68,0),Vector3(2.68,0.1,width*0.48),shell)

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
		# Seated race engineer under the pit-wall awning facing the monitors (+X).
		engineer_teamed.append(Vector3i(engineer_poses.size(),index,BASE))
		engineer_poses.append(frame*Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(-0.34,0.82,z)))
		engineer_tints.append(accent)

func finish() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.78
	var panel := BoxMesh.new()
	panel.material = paint
	panels = batch(panel,boxes,tints,self)
	var window_mesh := BoxMesh.new()
	var pane := StandardMaterial3D.new()
	pane.vertex_color_use_as_albedo = true
	pane.vertex_color_is_srgb = true
	pane.roughness = 0.14
	pane.metallic_specular = 0.85
	window_mesh.material = pane
	batch(window_mesh,glazing,reflections,self)
	var sheet := BoxMesh.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#a4b1b7")
	metal.metallic = 0.54
	metal.roughness = 0.38
	sheet.material = metal
	batch(sheet,roofs,[],self)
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
	if not engineer_poses.is_empty():
		engineers_mm = batch(crew_figure_mesh(true),engineer_poses,engineer_tints,self)
	if not crew_poses.is_empty():
		crew_mm = batch(crew_figure_mesh(false),crew_poses,crew_tints,self)
	boxes.clear()
	tints.clear()
	tyres.clear()
	strips.clear()
	screens.clear()
	engineer_poses.clear()
	engineer_tints.clear()
	crew_poses.clear()
	crew_tints.clear()
	if not painted.is_empty(): paint_teams(painted)

# Clean low-poly pit crew / race engineer figure: dark boots/visor baked in vertex colour,
# overalls and helmet left white so instance colour dresses each team in one MultiMesh draw.
static func crew_figure_mesh(seated: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	var dark := Color(0.24,0.26,0.29)
	var visor := Color(0.12,0.14,0.17)
	var suit := Color.WHITE
	var parts: Array = []
	if seated:
		parts = [
			[Vector3(0.42,0.52,0.26),Vector3(0,0.32,0),suit],
			[Vector3(0.24,0.25,0.25),Vector3(0,0.72,0),Color(0.88,0.76,0.66)],
			[Vector3(0.28,0.11,0.12),Vector3(0,0.75,0.0),visor],
			[Vector3(0.12,0.28,0.12),Vector3(-0.24,0.34,0.12),suit],
			[Vector3(0.12,0.28,0.12),Vector3(0.24,0.34,0.12),suit],
		]
	else:
		parts = [
			[Vector3(0.16,0.74,0.18),Vector3(-0.11,0.37,0),dark],
			[Vector3(0.16,0.74,0.18),Vector3(0.11,0.37,0),dark],
			[Vector3(0.46,0.62,0.28),Vector3(0,1.03,0),suit],
			[Vector3(0.13,0.48,0.14),Vector3(-0.29,1.00,0.06),suit],
			[Vector3(0.13,0.48,0.14),Vector3(0.29,1.00,0.06),suit],
			[Vector3(0.27,0.28,0.29),Vector3(0,1.50,0),suit],
			[Vector3(0.23,0.09,0.06),Vector3(0,1.51,0.14),visor],
		]
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for part: Array in parts:
		var sz: Vector3 = part[0]
		var pos: Vector3 = part[1]
		var col: Color = part[2]
		for index in indices:
			surface.set_color(col)
			surface.set_normal(normals[index])
			surface.add_vertex(vertices[index]*sz+pos)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.72
	surface.set_material(mat)
	surface.index()
	return surface.commit()

# Smoothly moves each bay's 8 pit-stop mechanics between idle (0), ready (1), servicing (2),
# and release (3). Does zero matrix work when all bays are settled and idle.
func update_crew(bay_states: PackedInt32Array, dt: float, clock: float) -> void:
	if crew_mm==null or bay_frames.is_empty(): return
	var n := mini(bay_frames.size(),bay_states.size())
	for b in range(n):
		var st := bay_states[b]
		var target := 1.0 if st>0 else 0.0
		var prev := bay_blends[b]
		var moving := not is_equal_approx(prev,target) or st!=bay_last_states[b] or st==2
		if not moving: continue
		var rate := 3.5 if st>0 else 2.2
		var next_b := move_toward(prev,target,dt*rate)
		bay_blends[b] = next_b
		bay_last_states[b] = st
		var frame := bay_frames[b]
		var base_idx := b*CREW_PER_BAY
		for m in range(8):
			if st==0:
				# Return from the actual release or service pose, including crouch and yaw.
				var idx := base_idx+m
				var idle := frame*Transform3D(Basis(Vector3.UP,-PI*0.5),CREW_IDLE[m])
				var from := crew_mm.get_instance_transform(idx)
				var weight := 1.0-next_b/prev if prev>0.0 else 1.0
				crew_mm.set_instance_transform(idx,idle if next_b==0.0 else from.interpolate_with(idle,weight))
				continue
			var idle_pos: Vector3 = CREW_IDLE[m]
			var goal: Vector3 = CREW_READY[m] if st==1 else (CREW_SERVICE[m] if st==2 else (CREW_RELEASE[m] if st==3 else idle_pos))
			var pos: Vector3 = idle_pos.lerp(goal,next_b)
			var crouch := 1.0
			var yaw := -PI*0.5
			if st==2:
				var work := 0.5+0.5*sin(clock*13.0+float(m)*1.7)
				crouch = 0.78+0.08*work if m<6 else 0.94
				if m<4:
					yaw = -PI*0.5 if pos.x>-2.25 else PI*0.5
				elif m==4:
					yaw = 0.0
				elif m==5:
					yaw = PI
			elif st==1:
				if m==2 or m==3: yaw = PI*0.5
			var basis := Basis(Vector3.UP,yaw).scaled(Vector3(1.0,crouch,1.0))
			crew_mm.set_instance_transform(base_idx+m,frame*Transform3D(basis,pos))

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
	paint.roughness = 0.78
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
	for pair: Array in [[panels,teamed],[trucks,truck_teamed],[engineers_mm,engineer_teamed],[crew_mm,crew_teamed]]:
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
	# Crew poses are already animated every render frame. Physics interpolation
	# would read back an older pose when the crew starts walking back.
	if is_same(poses,crew_poses):
		item.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	item.multimesh = instances
	parent.add_child(item)
	return instances
