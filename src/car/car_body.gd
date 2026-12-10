extends RefCounted

const Teams := preload("res://src/data/team_grid.gd")
const PAINT_SURFACE := 0
# The wings are separate meshes, built around these points in car space, so damage can bend
# or remove them; each has the paint as its first surface.
const FRONT_WING_AT := Vector3(0,0.30,1.8)
const REAR_WING_AT := Vector3(0,0.95,-1.67)
# Accent placement across the rear wing in team-grid order. From left to right:
# endplate, outer span, centre span, outer span, endplate. X uses the team accent.
const REAR_PATTERN := ["X...X",".X.X.","..X..","X.X.X","XX...","..XXX",
	".XXX.","X..XX","XX.XX","XXX..",".X.XX"]
static var team_meshes := {}
static var front_wings := {}
static var rear_wings := {}

static func get_front_wing(team := 0) -> ArrayMesh:
	get_mesh(team)
	return front_wings[team]

static func get_rear_wing(team := 0) -> ArrayMesh:
	get_mesh(team)
	return rear_wings[team]

static func get_mesh(team := 0) -> ArrayMesh:
	if team_meshes.has(team): return team_meshes[team]
	# Wing centre span, tip rise, sidepod flash length and dorsal fin height in metres.
	const LIVERY := [Vector4(0.70,0.07,0.80,0.20),Vector4(0.96,0.03,1.28,0.10),
		Vector4(0.44,0.13,0.66,0.24),Vector4(1.12,0.04,0.52,0.14),Vector4(0.62,0.10,1.05,0.25),
		Vector4(0.82,0.12,0.72,0.16),Vector4(1.00,0.06,1.22,0.18),Vector4(0.50,0.04,0.92,0.15),
		Vector4(0.56,0.11,1.12,0.27),Vector4(0.88,0.08,0.98,0.12),Vector4(1.22,0.10,0.64,0.22)]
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
	box_part(Vector3(1.31,0.12,3.45),Vector3(0,0.26,-0.1),carbon)
	box_part(Vector3(0.63,0.46,1.94),Vector3(0,0.53,-0.47),body)
	tapered_body(Vector3(0,0.43,1.03),0.50,shape.x,1.48,0.23,body)
	box_part(Vector3(0.08,0.02,1.35),Vector3(0,0.555,1.05),stripe)
	for side in [-1.0,1.0]:
		tapered_body(Vector3(side*0.48,0.46,-0.34),0.17,shape.y,1.55,0.29,body,12)
		var flash := BoxMesh.new()
		flash.size = Vector3(shape.y*0.53,0.034,trim.z)
		stripe.append_from(flash,0,Transform3D(Basis(Vector3.UP,side*0.09),Vector3(side*0.48,0.61,-0.30)))
		var tip := (1.57-trim.x)*0.5
		var outer := 1 if side<0 else 3
		var endplate := 0 if side<0 else 4
		box_part(Vector3(tip,0.15,0.46),Vector3(side*(trim.x+tip)*0.5,1.03+trim.y,-1.67)-REAR_WING_AT,tail_stripe if rear_pattern[outer]=="X" else tail_paint)
		box_part(Vector3(0.07,0.35,0.43),Vector3(side*0.93,0.37,1.8)-FRONT_WING_AT,nose_paint)
		box_part(Vector3(0.08,0.43,0.53),Vector3(side*0.79,0.88,-1.67)-REAR_WING_AT,tail_stripe if rear_pattern[endplate]=="X" else tail_paint)
		box_part(Vector3(0.06,0.40,0.14),Vector3(side*0.34,0.62,-1.66),carbon)
	box_part(Vector3(1.81,0.10,0.42),Vector3(0,0.25,1.8)-FRONT_WING_AT,nose_carbon)
	box_part(Vector3(trim.x,0.16,0.46),Vector3(0,1.03,-1.67)-REAR_WING_AT,tail_stripe if rear_pattern[2]=="X" else tail_paint)
	box_part(Vector3(0.63,0.19,0.66),Vector3(0,0.77,0.06),carbon)
	# Airbox intake opening above the driver's head.
	box_part(Vector3(0.24,0.15,0.10),Vector3(0,0.92,-0.27),carbon)
	# Cockpit halo: central front pillar and curved twin hoop arms.
	strut_part(Vector3(0,0.76,0.46),Vector3(0,0.99,0.28),0.042,carbon)
	for side in [-1.0,1.0]:
		strut_part(Vector3(0,0.99,0.28),Vector3(side*0.25,0.98,0.06),0.044,carbon)
		strut_part(Vector3(side*0.25,0.98,0.06),Vector3(side*0.28,0.82,-0.22),0.044,carbon)
		# Wing mirror stalk and housing.
		strut_part(Vector3(side*0.31,0.68,0.34),Vector3(side*0.46,0.75,0.35),0.022,carbon)
		box_part(Vector3(0.13,0.065,0.08),Vector3(side*0.48,0.76,0.35),body)
	var helmet := SphereMesh.new()
	helmet.radius = 0.19
	helmet.height = 0.35
	helmet.radial_segments = 12
	helmet.rings = 5
	stripe.append_from(helmet,0,Transform3D(Basis.IDENTITY,Vector3(0,0.88,0.02)))
	# Dark visor across the front of the helmet.
	box_part(Vector3(0.26,0.075,0.11),Vector3(0,0.90,0.155),carbon)
	tapered_body(Vector3(0,0.82,-0.75),0.12,0.38,0.99,shape.z,body)
	tapered_body(Vector3(0,0.90,-1.07),0.055,0.09,0.69,trim.w+0.16,stripe)
	for x in [-0.48,-0.24,0,0.24,0.48]:
		box_part(Vector3(0.032,0.15,0.52),Vector3(x,0.28,-1.63),carbon)

	var carbon_mat := StandardMaterial3D.new()
	carbon_mat.albedo_color = Color("#252a30")
	carbon_mat.roughness = 0.54
	carbon_mat.metallic_specular = 0.36
	carbon.set_material(carbon_mat)
	nose_carbon.set_material(carbon_mat)
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(Teams.ACCENT[team])
	stripe_mat.roughness = 0.24
	stripe_mat.clearcoat_enabled = true
	stripe_mat.clearcoat = 0.6
	stripe.set_material(stripe_mat)
	tail_stripe.set_material(stripe_mat)
	var shared_mesh := body.commit()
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

static func tapered_body(at: Vector3, rear_width: float, front_width: float, length: float, height: float, surface: SurfaceTool, radial_segments := 4) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = radial_segments
	mesh.rings = 0
	var diameter_factor := 1.0/sqrt(2.0) if radial_segments==4 else 0.5
	mesh.top_radius = front_width*diameter_factor
	mesh.bottom_radius = rear_width*diameter_factor
	mesh.height = length
	var orientation := Basis(Vector3.RIGHT,PI/2)*Basis().scaled(Vector3(1,1,height/maxf(front_width,rear_width)))*Basis(Vector3.UP,PI/4)
	surface.append_from(mesh,0,Transform3D(orientation,at))

static func box_part(size: Vector3, at: Vector3, surface: SurfaceTool) -> void:
	var box := BoxMesh.new()
	box.size = size
	surface.append_from(box,0,Transform3D(Basis.IDENTITY,at))

static func strut_part(from: Vector3, to: Vector3, width: float, surface: SurfaceTool) -> void:
	var span := to-from
	var length := span.length()
	if length<0.001: return
	var box := BoxMesh.new()
	box.size = Vector3(width,width,length)
	var dir := span/length
	var up := Vector3.UP if absf(dir.y)<0.95 else Vector3.FORWARD
	var basis := Basis.looking_at(-dir,up)
	surface.append_from(box,0,Transform3D(basis,(from+to)*0.5))
