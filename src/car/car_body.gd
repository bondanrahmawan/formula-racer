extends RefCounted

const Teams := preload("res://src/data/team_grid.gd")
const PAINT_SURFACE := 0
# The wings are separate meshes, built around these points in car space, so damage can bend
# or remove them; each has the paint as its first surface.
const FRONT_WING_AT := Vector3(0,0.30,2.5)
const REAR_WING_AT := Vector3(0,0.67,-2.09)
# Accent placement across the rear wing in team-grid order. From left to right:
# endplate, outer span, centre span, outer span, endplate. X uses the team accent.
const REAR_PATTERN := ["X...X",".X.X.","..X..","X.X.X","XX...","..XXX",
	".XXX.","X..XX","XX.XX","XXX..",".X.XX"]
static var team_meshes := {}
static var front_wings := {}
static var rear_wings := {}
# Ultra graphics draws the cars with a more detailed, brick-built model (race.gd sets this before
# dressing them). Both models share the paint, carbon and accent materials.
static var detailed := false
static var detailed_meshes := {}
static var detailed_fronts := {}
static var detailed_rears := {}
static var team_looks := {}

# The near shadow uses the same body and wing positions as the distant
# mesh, before tyres are added. The four live tyres cast their own shadows.
static var body_shadows := {}
static var intact_meshes := {}

static func intact_mesh(team: int) -> ArrayMesh:
	return intact_meshes[team*2+int(detailed)]

static func body_shadow(team: int) -> ArrayMesh:
	return body_shadows[team*2+int(detailed)]

static func make_shadow(paint: Array, trim: Array) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for data: Array in [paint,trim]:
		var points: PackedVector3Array = data[0]
		for index in data[3]: surface.add_vertex(points[index])
	surface.index()
	return surface.commit()

static var far_meshes := {}
static var _far_mat: StandardMaterial3D = null

# The whole car as one mesh, for a car too far away to see its parts move: the same body, wings
# and tyres, with the paint as the first surface and everything else, coloured by vertex, as the
# second. tyres holds the four tyres' meshes and places where each stands.
static func get_far_mesh(team: int, tyres: Array[Mesh], places: Array[Transform3D]) -> ArrayMesh:
	var key := team*2+int(detailed)
	if far_meshes.has(key): return far_meshes[key]
	var paint: Array = [PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedInt32Array()]
	var rest: Array = [PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedInt32Array()]
	var carbon: Array = [PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedInt32Array()]
	var stripe: Array = [PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedInt32Array()]
	var local_points := PackedVector3Array()
	var look := team_look(team)
	for part: Array in [[get_mesh(team),Vector3.ZERO],[get_front_wing(team),FRONT_WING_AT],[get_rear_wing(team),REAR_WING_AT]]:
		var mesh: ArrayMesh = part[0]
		for s in range(mesh.get_surface_count()):
			var accent: bool = mesh.surface_get_material(s)==look[1]
			add_far(paint if s==PAINT_SURFACE else rest,mesh,s,Transform3D(Basis.IDENTITY,part[1]),look[1].albedo_color if accent else FAR_CARBON)
			if s!=PAINT_SURFACE:
				add_far(stripe if accent else carbon,mesh,s,Transform3D(Basis.IDENTITY,part[1]),Color.WHITE)
				if not accent: local_points.append_array(mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	# Near cars retain all three original materials. The carbon weave is
	# evaluated relative to its original part, including on the front wing.
	var near_body := ArrayMesh.new()
	append_surface(near_body,paint)
	append_surface(near_body,carbon,local_points)
	append_surface(near_body,stripe)
	if _joined_carbon==null:
		_joined_carbon = look[0].duplicate()
		_joined_carbon.set_shader_parameter("joined",true)
	near_body.surface_set_material(1,_joined_carbon)
	near_body.surface_set_material(2,look[1])
	intact_meshes[key] = near_body
	body_shadows[key] = make_shadow(paint,rest)
	for i in range(tyres.size()): add_far(rest,tyres[i],0,places[i],Color.WHITE,true)
	if _far_mat==null:
		_far_mat = StandardMaterial3D.new()
		_far_mat.vertex_color_use_as_albedo = true
		_far_mat.vertex_color_is_srgb = true
		_far_mat.roughness = 0.43
		_far_mat.metallic_specular = 0.36
	var whole := ArrayMesh.new()
	append_surface(whole,paint)
	append_surface(whole,rest)
	whole.surface_set_material(1,_far_mat)
	far_meshes[key] = whole
	return whole

static func append_surface(mesh: ArrayMesh, data: Array, local_points := PackedVector3Array()) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data[0]
	arrays[Mesh.ARRAY_NORMAL] = data[1]
	arrays[Mesh.ARRAY_COLOR] = data[2]
	arrays[Mesh.ARRAY_INDEX] = data[3]
	var flags := 0
	if not local_points.is_empty():
		arrays[Mesh.ARRAY_CUSTOM0] = local_points.to_byte_array().to_float32_array()
		flags = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)

# The carbon shader's base colour.
const FAR_CARBON := Color(0.145,0.163,0.18)
static func add_far(into: Array, mesh: Mesh, surface: int, at: Transform3D, tint: Color, tyre := false) -> void:
	# Keep shared vertices when joining the distant car's parts.
	var arrays := mesh.surface_get_arrays(surface)
	var offset: int = into[0].size()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in indices.size(): indices[i] += offset
	into[3].append_array(indices)
	var points: PackedVector3Array = at*(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var normals: PackedVector3Array = Transform3D(at.basis,Vector3.ZERO)*(arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	var tints := PackedColorArray()
	tints.resize(points.size())
	if surface==PAINT_SURFACE and not tyre:
		# The wings have no baked shade. Their team paint stays at full strength.
		if arrays[Mesh.ARRAY_COLOR]!=null: tints = arrays[Mesh.ARRAY_COLOR]
		else: tints.fill(Color.WHITE)
	elif tyre:
		# Match the tyre shader's sidewall and tread without its fine scrub marks.
		for i in points.size():
			var rubber := lerpf(0.139,0.115,smoothstep(0.18,0.78,absf(normals[i].x)))
			tints[i] = Color(rubber,rubber,rubber*1.04)
	else:
		tints.fill(tint)
	into[0].append_array(points)
	into[1].append_array(normals)
	into[2].append_array(tints)

static func get_front_wing(team := 0) -> ArrayMesh:
	get_mesh(team)
	return (detailed_fronts if detailed else front_wings)[team]

static func get_rear_wing(team := 0) -> ArrayMesh:
	get_mesh(team)
	return (detailed_rears if detailed else rear_wings)[team]

# Wing centre span, tip rise, sidepod flash length and dorsal fin height in metres.
const LIVERY := [Vector4(0.49,0.035,0.96,0.20),Vector4(0.67,0.015,1.54,0.10),
	Vector4(0.31,0.065,0.79,0.24),Vector4(0.78,0.02,0.62,0.14),Vector4(0.43,0.05,1.26,0.25),
	Vector4(0.57,0.06,0.86,0.16),Vector4(0.70,0.03,1.46,0.18),Vector4(0.35,0.02,1.10,0.15),
	Vector4(0.39,0.055,1.34,0.27),Vector4(0.62,0.04,1.18,0.12),Vector4(0.85,0.05,0.77,0.22)]

static var _carbon_mat: ShaderMaterial = null
static var _joined_carbon: ShaderMaterial
# The carbon and accent materials of a team, shared by its meshes: [carbon, accent].
static func team_look(team: int) -> Array:
	if not team_looks.has(team):
		if _carbon_mat==null:
			_carbon_mat = ShaderMaterial.new()
			_carbon_mat.shader = preload("res://src/car/carbon.gdshader")
		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = Color(Teams.ACCENT[team])
		stripe_mat.roughness = 0.24
		stripe_mat.clearcoat_enabled = true
		stripe_mat.clearcoat = 0.6
		team_looks[team] = [_carbon_mat,stripe_mat]
	return team_looks[team]

# Both car meshes use the same seating envelope and mirror glass positions.
const MIRROR := Vector3(0.38,0.69,0.82)

static func cockpit(carbon: SurfaceTool, body: SurfaceTool, fine: bool) -> void:
	box(carbon,Vector3(0.41,0.028,0.36),Vector3(0,0.601,0.32))
	var crown := Vector3(0,0.975,0.485)
	var foot := Vector3(0,0.59,0.615)
	bar(carbon,Vector3(0,0.58,0.61),Vector3(0,0.70,0.44),0.033,8)
	bar(carbon,foot,crown,0.016,8)
	bar(carbon,foot,foot.lerp(crown,0.14),0.032,8)
	for side: float in [-1,1]:
		var prev := crown
		var count := 10 if fine else 6
		for k in range(1,count+1):
			var a := k*1.95/count
			var point := Vector3(side*0.301*sin(a),0.975-0.13*pow(a/1.95,4),0.485-0.474*(1.0-cos(a)))
			bar(carbon,prev,point,0.022,8 if fine else 6)
			prev = point
		var anchor := Vector3(side*0.275,0.72,-0.225)
		bar(carbon,prev,anchor,0.024)
		bar(carbon,anchor,anchor.lerp(prev,0.37),0.035)
		box(body,Vector3(0.065,0.087,0.65),Vector3(side*0.248,0.66,0.125))
		bar(carbon,Vector3(side*0.24,0.71,-0.18),Vector3(side*0.24,0.709,0.43),0.046,8)
		var mirror := MIRROR*Vector3(side,1,1)
		bar(carbon,Vector3(side*0.265,0.66,0.39),mirror+Vector3(0,-0.046,0.021),0.011)
		bar(carbon,Vector3(side*0.21,0.60,0.80),mirror+Vector3(0,-0.046,0.021),0.009)
		block(body,section(mirror.z+0.073,mirror.x,mirror.y-0.022,mirror.y+0.022,0.055,0.009),
			section(mirror.z+0.009,mirror.x,mirror.y-0.04,mirror.y+0.04,0.091,0.012))
		box(carbon,Vector3(0.166,0.068,0.009),mirror+Vector3(0,0,0.005))
		# Pushrod and inner pivot above the lower wishbones.
		bar(carbon,Vector3(side*0.17,0.53,1.25),Vector3(side*0.66,0.345,1.68),0.013)
		bar(carbon,Vector3(side*0.16,0.52,1.24),Vector3(side*0.20,0.52,1.24),0.026)
		# Floor edge and rear suspension pickup.
		bar(carbon,Vector3(side*0.674,0.292,0.49),Vector3(side*0.674,0.292,-1.20),0.012,4)
		bar(carbon,Vector3(side*0.13,0.45,-1.95),Vector3(side*0.60,0.36,-1.72),0.017,4)
		bar(carbon,Vector3(side*0.26,0.34,-1.10),Vector3(side*0.60,0.36,-1.72),0.017,4)

# The parts both car meshes build alike: floor, tub, nose, engine cover and rear wing mounts.
static func hull(body: SurfaceTool, carbon: SurfaceTool, stripe: SurfaceTool, shape: Vector3, trim: Vector4, fine: bool) -> void:
	# The floor: a wedge plate from the splitter out to full width, narrowing between the rear
	# tyres and rising into the diffuser, with fins under the back.
	var deck := 0.285 if fine else 0.31
	run(carbon,[section(1.15,0.0,0.215,deck,0.15),section(0.60,0.0,0.215,deck,0.67),section(-1.22,0.0,0.215,deck,0.67),
		section(-1.33,0.0,0.215,deck,0.54),section(-1.80,0.0,0.215,deck,0.54),section(-2.24,0.0,0.30,0.345,0.50)])
	for x in [-0.48,-0.24,0.0,0.24,0.48]:
		box(carbon,Vector3(0.016 if fine else 0.03,0.12,0.40),Vector3(x,0.33,-2.04))
	# The tub with its dark cockpit opening, and the nose, which narrows and drops onto the
	# front wing with the accent along its crown.
	run(body,[section(0.50,0.0,0.285,0.60,0.29,0.05),section(-0.44,0.0,0.285,0.60,0.30,0.05)])
	run(carbon,[section(0.38,0.0,0.58,0.612,0.10),section(0.22,0.0,0.58,0.612,0.19),section(-0.24,0.0,0.58,0.612,0.19)])
	var nose_z := [0.48,0.88,1.66,2.22,2.60]
	var nose_top := [0.69,0.64,0.53,0.41,0.335]
	var nose_low := [0.285,0.285,0.28,0.25,0.235]
	var nose_half := [0.25,0.215,shape.x*0.6+0.015,shape.x*0.48,shape.x*0.36]
	var nose := []
	for k: int in (range(5) if fine else [0,2,4]):
		nose.append(section(nose_z[k],0.0,nose_low[k],nose_top[k],nose_half[k],0.06-k*0.008,nose_half[k]*0.82))
	run(body,nose)
	if not fine:
		nose_z = [0.48,1.66,2.60]
		nose_top = [0.69,0.53,0.335]
	var line := []
	for z: float in ([0.95,1.66,2.22,2.50] if fine else [0.95,1.66,2.50]):
		var crown := knot(nose_z,nose_top,z)
		line.append(section(z,0.0,crown-0.01,crown+0.012,0.035))
	run(stripe,line)
	# Behind the cockpit the body tapers to the gearbox, under an engine cover that rises into
	# the airbox over the driver's head. The fin stands on the cover.
	run(body,[section(-0.41,0.0,0.285,0.70,0.30,0.05),section(-1.29,0.0,0.285,0.57,0.22,0.05),section(-1.97,0.0,0.30,0.46,0.10,0.03)])
	var top := intake_top(shape)
	run(body,[section(-0.17,0.0,0.62,top-0.02,0.14,0.05),section(-0.53,0.0,0.62,top,0.15,0.05),
		section(-1.29,0.0,0.52,0.52+shape.z*0.5,0.10,0.04),section(-1.90,0.0,0.42,0.50,0.05,0.02)])
	bar(carbon,Vector3(0,top-0.085,-0.162),Vector3(0,top-0.085,-0.176),0.055,8)
	var fin_top := 0.70+shape.z*0.30+trim.w*0.35
	run(stripe,[section(-0.58,0.0,top-0.04,top+0.005,0.008),section(-1.22,0.0,0.60,fin_top,0.008),section(-1.66,0.0,0.48,fin_top-0.05,0.008)])
	# Crash structure, beam wing and the swan-neck struts that carry the rear wing.
	block(carbon,section(-1.92,0.0,0.43,0.52,0.07,0.02),section(-2.28,0.0,0.45,0.51,0.045,0.015))
	plate_x(carbon,-0.50,0.50,blade(Vector2(-2.14,0.555),0.17,0.035,0.30))
	for side: float in [-1.0,1.0]: bar(carbon,Vector3(side*0.10,0.46,-2.05),Vector3(side*0.10,0.705,-2.05),0.02)

# The top of the airbox, the highest part of the body.
static func intake_top(shape: Vector3) -> float:
	return 0.92+shape.z*0.30

static func get_mesh(team := 0) -> ArrayMesh:
	if detailed: return get_detailed_mesh(team)
	if team_meshes.has(team): return team_meshes[team]
	var trim: Vector4 = LIVERY[team]
	var rear_pattern: String = REAR_PATTERN[team]
	var shape: Vector3 = Teams.SHAPE[team]
	var body := SurfaceTool.new()
	var carbon := SurfaceTool.new()
	var stripe := SurfaceTool.new()
	var nose_paint := SurfaceTool.new()
	var nose_carbon := SurfaceTool.new()
	var tail_paint := SurfaceTool.new()
	var tail_stripe := SurfaceTool.new()
	for surface in [body,carbon,stripe,nose_paint,nose_carbon,tail_paint,tail_stripe]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	hull(body,carbon,stripe,shape,trim,false)
	for side: float in [-1.0,1.0]:
		tapered_body(Vector3(side*0.45,0.46,-0.57),0.17,shape.y,2.0,0.29,body,12)
		var flash := BoxMesh.new()
		flash.size = Vector3(shape.y*0.53,0.034,trim.z)
		primitive(stripe,flash,Transform3D(Basis(Vector3.UP,side*0.07),Vector3(side*0.45,0.60,-0.40)))
		var outer := 1 if side<0 else 3
		var endplate := 0 if side<0 else 4
		rear_planes(tail_stripe if rear_pattern[outer]=="X" else tail_paint,side*trim.x*0.5,side*0.53,trim.y)
		box(nose_paint,Vector3(0.05,0.31,0.54),Vector3(side*0.925,0.34,2.5)-FRONT_WING_AT)
		box(tail_stripe if rear_pattern[endplate]=="X" else tail_paint,Vector3(0.05,0.47,0.55),Vector3(side*0.53,0.66,-2.10)-REAR_WING_AT)
	plate_x(nose_carbon,-0.91,0.91,blade(Vector2(0.04,-0.073),0.45,0.045,0.06))
	for side: float in [-1,1]:
		plate_x(nose_paint,0.12*side,0.91*side,blade(Vector2(-0.13,-0.015),0.23,0.028,0.30))
		plate_x(nose_carbon,0.23*side,0.91*side,blade(Vector2(-0.26,0.045),0.15,0.023,0.46))
	rear_planes(tail_stripe if rear_pattern[2]=="X" else tail_paint,-trim.x*0.5,trim.x*0.5,0.0)
	cockpit(carbon,body,false)
	var helmet := SphereMesh.new()
	helmet.radius = 0.15
	helmet.height = 0.29
	helmet.radial_segments = 12
	helmet.rings = 5
	primitive(stripe,helmet,Transform3D(Basis.IDENTITY,Vector3(0,0.755,0.02)))
	# Dark visor across the front of the helmet.
	box(carbon,Vector3(0.21,0.065,0.09),Vector3(0,0.775,0.13))

	for surface in [body,carbon,stripe,nose_paint,nose_carbon,tail_paint,tail_stripe]:
		surface.index()
	var carbon_mat: ShaderMaterial = team_look(team)[0]
	var stripe_mat: StandardMaterial3D = team_look(team)[1]
	carbon.set_material(carbon_mat)
	nose_carbon.set_material(carbon_mat)
	stripe.set_material(stripe_mat)
	tail_stripe.set_material(stripe_mat)
	var shared_mesh := painted_shell(body)
	carbon.commit(shared_mesh)
	stripe.commit(shared_mesh)
	team_meshes[team] = shared_mesh
	var front := nose_paint.commit()
	nose_carbon.commit(front)
	front_wings[team] = front
	var rear := tail_paint.commit()
	tail_stripe.commit(rear)
	rear_wings[team] = rear
	return shared_mesh

# Work on the indexed shell once per team. Blend adjoining bevels without rounding
# square corners or changing the silhouette, triangle order or shadow geometry.
static func painted_shell(body: SurfaceTool) -> ArrayMesh:
	var arrays := body.commit_to_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var joined := {}
	for i in points.size():
		if not joined.has(points[i]): joined[points[i]] = []
		joined[points[i]].append(normals[i])
	var shade := PackedColorArray()
	shade.resize(points.size())
	for i in points.size():
		var point := points[i]
		var normal := normals[i]
		var blended := normal
		for neighbour: Vector3 in joined[point]:
			if normal.dot(neighbour)>0.56 and not normal.is_equal_approx(neighbour):
				blended += neighbour*0.52
		normals[i] = blended.normalized()
		# The floor shades the bottom of the tub and the inner sides of the pods.
		var floor_shade := 1.0-smoothstep(0.28,0.54,point.y)
		var inner := maxf(0.0,-normal.x*signf(point.x))
		shade[i] = Color.WHITE.darkened((0.21*floor_shade+0.12*inner)*(1.0-smoothstep(0.6,1.15,point.z)))
	arrays[Mesh.ARRAY_COLOR] = shade
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func tapered_body(at: Vector3, rear_width: float, front_width: float, length: float, height: float, surface: SurfaceTool, radial_segments := 4) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = radial_segments
	mesh.rings = 0
	var diameter_factor := 1.0/sqrt(2.0) if radial_segments==4 else 0.5
	mesh.top_radius = front_width*diameter_factor
	mesh.bottom_radius = rear_width*diameter_factor
	mesh.height = length
	var orientation := Basis(Vector3.RIGHT,PI/2)*Basis().scaled(Vector3(1,1,height/maxf(front_width,rear_width)))*Basis(Vector3.UP,PI/4)
	primitive(surface,mesh,Transform3D(orientation,at))

# Emit primitive triangles in the same order as the hand-shaped panels before indexing.
static func primitive(surface: SurfaceTool, mesh: PrimitiveMesh, pose: Transform3D) -> void:
	var arrays := mesh.get_mesh_arrays()
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normal_basis := pose.basis.inverse().transposed()
	for i in arrays[Mesh.ARRAY_INDEX]:
		surface.set_normal((normal_basis*normals[i]).normalized())
		surface.add_vertex(pose*points[i])

# The detailed model, built the way the brick-built F1 sets are: flat-sided blocks, slopes and
# wedge plates, bars held by clips, and studs left open on the floor. Every face is flat, so it
# keeps the plain model's low-poly look. It has the same surfaces (paint first; the rear wing's
# second surface is the accent) around the same wing points, so paint, accents, damage, replays
# and the ghost treat both models alike.
static func get_detailed_mesh(team: int) -> ArrayMesh:
	if detailed_meshes.has(team): return detailed_meshes[team]
	var trim: Vector4 = LIVERY[team]
	var rear_pattern: String = REAR_PATTERN[team]
	var shape: Vector3 = Teams.SHAPE[team]
	var body := SurfaceTool.new()
	var carbon := SurfaceTool.new()
	var stripe := SurfaceTool.new()
	var nose_paint := SurfaceTool.new()
	var nose_carbon := SurfaceTool.new()
	var tail_paint := SurfaceTool.new()
	var tail_stripe := SurfaceTool.new()
	for surface in [body,carbon,stripe,nose_paint,nose_carbon,tail_paint,tail_stripe]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	hull(body,carbon,stripe,shape,trim,true)
	# Camera pod on the airbox.
	var top := intake_top(shape)
	bar(stripe,Vector3(0,top-0.01,-0.28),Vector3(0,top+0.03,-0.28),0.012,4)
	box(stripe,Vector3(0.12,0.03,0.05),Vector3(0,top+0.04,-0.28))

	# The driver: a helmet with a dark visor band, behind the steering wheel.
	var head := Vector3(0,0.76,0.02)
	ball(stripe,head,0.14,10,6)
	for k in range(4):
		var ends: Array[PackedVector3Array] = []
		for angle: float in [deg_to_rad(-60.0+k*30.0),deg_to_rad(-30.0+k*30.0)]:
			var out := Vector3(sin(angle),0.0,cos(angle))
			ends.append(PackedVector3Array([head+out*0.105+Vector3(0,-0.013,0),head+out*0.148+Vector3(0,-0.013,0),
				head+out*0.148+Vector3(0,0.044,0),head+out*0.105+Vector3(0,0.044,0)]))
		block(carbon,ends[0],ends[1])
	cockpit(carbon,body,true)

	var pod_z := [0.42,-0.42,-0.94,-1.65]
	var pod_top := [0.60,0.62,0.48,0.36]
	var pod_in := [0.28,0.28,0.25,0.17]
	var pod_out := [0.29+shape.y*0.60,0.29+shape.y*0.60,0.29+shape.y*0.30,0.30]
	var pod_bevel := [0.07,0.07,0.04,0.03]
	for side: float in [-1.0,1.0]:
		# Sidepod: a block beside the driver with a dark inlet, stepping down and in toward the
		# rear wheel, with the accent flash along its top.
		var pod := []
		for k in range(pod_z.size()):
			pod.append(section(pod_z[k],side*(pod_in[k]+pod_out[k])*0.5,0.285,pod_top[k],(pod_out[k]-pod_in[k])*0.5,pod_bevel[k]))
		run(body,pod)
		var inlet_from: float = pod_in[0]+0.04
		var inlet_to: float = pod_out[0]-0.03
		box(carbon,Vector3(inlet_to-inlet_from,0.19,0.012),Vector3(side*(inlet_from+inlet_to)*0.5,0.455,0.426))
		var flash_end := 0.36-trim.z
		var flash_z := [0.36]
		for z: float in [-0.42,-0.94]:
			if z>flash_end: flash_z.append(z)
		flash_z.append(flash_end)
		var flash := []
		for z: float in flash_z:
			var inner := knot(pod_z,pod_in,z)
			var outer := knot(pod_z,pod_out,z)
			var crown := knot(pod_z,pod_top,z)
			flash.append(section(z,side*(inner+outer)*0.5,crown-0.01,crown+0.014,minf(0.06,((outer-inner)*0.5-knot(pod_z,pod_bevel,z))*0.8)))
		run(stripe,flash)
		# Studs left open along the floor's edge and on the floor behind the pod.
		for k in range(10): stud(carbon,Vector3(side*0.63,0.285,0.40-k*0.125))
		for z: float in [-0.85,-0.965,-1.08,-1.19]:
			for x: float in [0.505,0.63]:
				if x-0.04>knot(pod_z,pod_out,z): stud(carbon,Vector3(side*x,0.285,z))

	# Front wing, around its own point: a full-width main plane, two flaps a side that step up
	# toward the tips, and endplates with a sloped top.
	plate_x(nose_carbon,-0.92,0.92,blade(Vector2(0.0375,-0.095),0.45,0.045,0.0))
	for side: float in [-1.0,1.0]:
		for step in range(2):
			var rise := 0.025*step
			var to := side*(0.60 if step==0 else 0.92)
			plate_x(nose_paint,side*(0.14 if step==0 else 0.60),to,blade(Vector2(-0.15,-0.045+rise),0.25,0.035,0.30))
			plate_x(nose_paint,side*(0.20 if step==0 else 0.60),to,blade(Vector2(-0.285,0.025+rise),0.18,0.03,0.52))
		plate_x(nose_paint,side*0.92,side*0.95,[Vector2(0.30,-0.125),Vector2(0.30,-0.04),Vector2(0.10,0.06),Vector2(-0.375,0.13),Vector2(-0.375,-0.125)])
		box(nose_carbon,Vector3(0.10,0.02,0.43),Vector3(side*0.88,-0.13,-0.025))

	# Rear wing: a main plane and a flap, cut into the team's spans, between flat endplates.
	for span in range(5):
		var into: SurfaceTool = tail_stripe if rear_pattern[span]=="X" else tail_paint
		if span==0 or span==4:
			var x := -0.54 if span==0 else 0.54
			plate_x(into,x-0.015,x+0.015,[Vector2(0.26,-0.28),Vector2(0.26,0.08+trim.y),Vector2(0.14,0.20+trim.y),
				Vector2(-0.30,0.20+trim.y),Vector2(-0.30,-0.28)])
			continue
		var from := -trim.x*0.5
		var to := trim.x*0.5
		var rise := 0.0
		if span!=2:
			rise = trim.y
			from = -0.53 if span==1 else trim.x*0.5
			to = -trim.x*0.5 if span==1 else 0.53
		rear_planes(into,from,to,rise)

	for surface in [body,carbon,stripe,nose_paint,nose_carbon,tail_paint,tail_stripe]:
		surface.index()
	carbon.set_material(team_look(team)[0])
	nose_carbon.set_material(team_look(team)[0])
	stripe.set_material(team_look(team)[1])
	tail_stripe.set_material(team_look(team)[1])
	var mesh := painted_shell(body)
	carbon.commit(mesh)
	stripe.commit(mesh)
	detailed_meshes[team] = mesh
	var front := nose_paint.commit()
	nose_carbon.commit(front)
	detailed_fronts[team] = front
	var rear := tail_paint.commit()
	tail_stripe.commit(rear)
	detailed_rears[team] = rear
	return mesh

# A cross-section across the car at z: from low to top, half as wide as half (base at the
# bottom, if given), its top corners cut off by bevel.
static func section(z: float, x: float, low: float, top: float, half: float, bevel := 0.0, base := -1.0) -> PackedVector3Array:
	if base<0.0: base = half
	var points := PackedVector3Array([Vector3(x-base,low,z),Vector3(x+base,low,z),Vector3(x+half,top-bevel,z)])
	if bevel>0.0: points.append_array(PackedVector3Array([Vector3(x+half-bevel,top,z),Vector3(x-half+bevel,top,z)]))
	points.append(Vector3(x-half,top-bevel,z))
	return points

# Blocks joining each cross-section to the next, so each length shows its own flat faces.
static func run(surface: SurfaceTool, sections: Array) -> void:
	for i in range(sections.size()-1): block(surface,sections[i],sections[i+1])

# A solid between two outlines of the same number of points: flat sides and flat ends.
static func block(surface: SurfaceTool, front: PackedVector3Array, rear: PackedVector3Array) -> void:
	var count := front.size()
	var middle := Vector3.ZERO
	for k in range(count): middle += front[k]+rear[k]
	middle /= count*2.0
	for k in range(count):
		var k2 := (k+1)%count
		flat(surface,[front[k],front[k2],rear[k2],rear[k]],middle)
	flat(surface,Array(front),middle)
	flat(surface,Array(rear),middle)

# One flat face through points in order round it, facing away from inside.
static func flat(surface: SurfaceTool, points: Array, inside: Vector3) -> void:
	var p: Array[Vector3] = []
	for q: Vector3 in points:
		if p.is_empty() or not q.is_equal_approx(p[-1]): p.append(q)
	if p.size()>3 and p[0].is_equal_approx(p[-1]): p.pop_back()
	if p.size()<3: return
	var centre := Vector3.ZERO
	for q in p: centre += q
	centre /= p.size()
	var normal := Vector3.ZERO
	for k in range(p.size()): normal += (p[k]-centre).cross(p[(k+1)%p.size()]-centre)
	if normal.is_zero_approx(): return
	normal = normal.normalized()
	if normal.dot(centre-inside)<0.0: normal = -normal
	for k in range(1,p.size()-1):
		facing(surface,[p[0],p[k],p[k+1]],[normal,normal,normal],normal)

static func box(surface: SurfaceTool, size: Vector3, at: Vector3) -> void:
	var h := size*0.5
	block(surface,section(at.z+h.z,at.x,at.y-h.y,at.y+h.y,h.x),section(at.z-h.z,at.x,at.y-h.y,at.y+h.y,h.x))

# A straight bar of a few flat sides.
static func bar(surface: SurfaceTool, from: Vector3, to: Vector3, radius: float, sides := 6) -> void:
	var along := (to-from).normalized()
	var side := along.cross(Vector3.UP if absf(along.y)<0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(along)
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for k in range(sides):
		var angle := TAU*(k+0.5)/sides
		var offset := (side*cos(angle)+up*sin(angle))*radius
		a.append(from+offset)
		b.append(to+offset)
	block(surface,a,b)

# A stud standing on a plate's top at its foot.
static func stud(surface: SurfaceTool, at: Vector3) -> void:
	bar(surface,at,at+Vector3(0,0.024,0),0.03,8)

# A ball of flat faces.
static func ball(surface: SurfaceTool, at: Vector3, radius: float, around: int, rings: int) -> void:
	for r in range(rings):
		for k in range(around):
			var quad := []
			for corner: Vector2i in [Vector2i(r,k),Vector2i(r,k+1),Vector2i(r+1,k+1),Vector2i(r+1,k)]:
				var lat := PI*corner.x/rings-PI*0.5
				var lon := TAU*corner.y/around
				quad.append(at+Vector3(cos(lat)*cos(lon),sin(lat),cos(lat)*sin(lon))*radius)
			flat(surface,quad,at)

# A slotted flap and trailing lip share the main plane's team colour and damage transform.
static func rear_planes(surface: SurfaceTool, left: float, right: float, rise: float) -> void:
	plate_x(surface,left,right,blade(Vector2(0.05,0.045+rise),0.32,0.045,0.10))
	plate_x(surface,left,right,blade(Vector2(-0.145,0.135+rise),0.17,0.035,0.52))
	plate_x(surface,left,right,blade(Vector2(-0.221,0.18+rise),0.032,0.012,0.98))

static func blade(at: Vector2, chord: float, thickness: float, pitch: float) -> Array:
	var back := Vector2(-cos(pitch),sin(pitch))
	var up := Vector2(sin(pitch),cos(pitch))
	var half := chord*0.5
	var t := thickness*0.5
	return [at-back*half-up*t,at+back*half-up*t,at+back*half+up*t,at-back*(half-thickness)+up*t,at-back*half]

# A plate across the car from one x to another with an outline in (z, y).
static func plate_x(surface: SurfaceTool, from: float, to: float, outline: Array) -> void:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for p: Vector2 in outline:
		a.append(Vector3(from,p.y,p.x))
		b.append(Vector3(to,p.y,p.x))
	block(surface,a,b)

# The value at z on straight lines through values at the given points along the car.
static func knot(zs: Array, values: Array, z: float) -> float:
	for i in range(zs.size()-1):
		var share := inverse_lerp(float(zs[i]),float(zs[i+1]),z)
		if share>=0.0 and share<=1.0: return lerpf(values[i],values[i+1],share)
	return values[0] if absf(z-zs[0])<absf(z-zs[-1]) else values[-1]

# One triangle facing out: Godot shows the side from which p, q, r make (r-p)×(q-p) point at
# the viewer.
static func facing(surface: SurfaceTool, points: Array, normals: Array, out: Vector3) -> void:
	var order := [0,1,2]
	if (points[2]-points[0]).cross(points[1]-points[0]).dot(out)<0.0: order = [0,2,1]
	for k: int in order:
		surface.set_normal(normals[k])
		surface.add_vertex(points[k])
