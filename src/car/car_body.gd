extends RefCounted

const Teams := preload("res://src/data/team_grid.gd")
const PAINT_SURFACE := 0
static var team_meshes := {}

static func get_mesh(team := 0) -> ArrayMesh:
	if team_meshes.has(team): return team_meshes[team]
	var shape: Vector3 = Teams.SHAPE[team]
	var body := SurfaceTool.new()
	var carbon := SurfaceTool.new()
	var stripe := SurfaceTool.new()
	for surface in [body,carbon,stripe]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	box_part(Vector3(1.31,0.12,3.45),Vector3(0,0.26,-0.1),carbon)
	box_part(Vector3(0.63,0.46,1.94),Vector3(0,0.53,-0.47),body)
	tapered_body(Vector3(0,0.43,1.03),0.50,shape.x,1.48,0.23,body)
	box_part(Vector3(0.08,0.02,1.35),Vector3(0,0.555,1.05),stripe)
	for side in [-1.0,1.0]:
		tapered_body(Vector3(side*0.48,0.46,-0.34),0.17,shape.y,1.55,0.29,body)
		box_part(Vector3(0.14,0.035,1.0),Vector3(side*0.47,0.56,-0.31),stripe)
		box_part(Vector3(0.07,0.35,0.43),Vector3(side*0.93,0.37,1.8),body)
		box_part(Vector3(0.08,0.43,0.53),Vector3(side*0.79,0.88,-1.67),body)
		box_part(Vector3(0.06,0.40,0.14),Vector3(side*0.34,0.62,-1.66),carbon)
	box_part(Vector3(1.81,0.10,0.42),Vector3(0,0.25,1.8),carbon)
	box_part(Vector3(1.57,0.13,0.46),Vector3(0,1.03,-1.67),stripe)
	box_part(Vector3(0.63,0.19,0.66),Vector3(0,0.77,0.06),carbon)
	var helmet := SphereMesh.new()
	helmet.radius = 0.19
	helmet.height = 0.35
	helmet.radial_segments = 12
	helmet.rings = 5
	stripe.append_from(helmet,0,Transform3D(Basis.IDENTITY,Vector3(0,0.88,0.02)))
	tapered_body(Vector3(0,0.82,-0.75),0.12,0.38,0.99,shape.z,body)
	for x in [-0.48,-0.24,0,0.24,0.48]:
		box_part(Vector3(0.032,0.15,0.52),Vector3(x,0.28,-1.63),carbon)

	var carbon_mat := StandardMaterial3D.new()
	carbon_mat.albedo_color = Color("#1c2228")
	carbon.set_material(carbon_mat)
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(Teams.ACCENT[team])
	stripe.set_material(stripe_mat)
	var shared_mesh := body.commit()
	carbon.commit(shared_mesh)
	stripe.commit(shared_mesh)
	team_meshes[team] = shared_mesh
	return shared_mesh

static func tapered_body(at: Vector3, rear_width: float, front_width: float, length: float, height: float, surface: SurfaceTool) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 4
	mesh.rings = 0
	mesh.top_radius = front_width / sqrt(2.0)
	mesh.bottom_radius = rear_width / sqrt(2.0)
	mesh.height = length
	var orientation := Basis(Vector3.RIGHT,PI/2)*Basis().scaled(Vector3(1,1,height/maxf(front_width,rear_width)))*Basis(Vector3.UP,PI/4)
	surface.append_from(mesh,0,Transform3D(orientation,at))

static func box_part(size: Vector3, at: Vector3, surface: SurfaceTool) -> void:
	var box := BoxMesh.new()
	box.size = size
	surface.append_from(box,0,Transform3D(Basis.IDENTITY,at))
