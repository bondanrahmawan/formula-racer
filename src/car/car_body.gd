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
# Ultra graphics draws the cars with a smooth, more detailed model (race.gd sets this before
# dressing them). Both models share the paint, carbon and accent materials.
static var detailed := false
static var detailed_meshes := {}
static var detailed_fronts := {}
static var detailed_rears := {}
static var team_looks := {}

static func get_front_wing(team := 0) -> ArrayMesh:
	get_mesh(team)
	return (detailed_fronts if detailed else front_wings)[team]

static func get_rear_wing(team := 0) -> ArrayMesh:
	get_mesh(team)
	return (detailed_rears if detailed else rear_wings)[team]

# Wing centre span, tip rise, sidepod flash length and dorsal fin height in metres.
const LIVERY := [Vector4(0.70,0.07,0.80,0.20),Vector4(0.96,0.03,1.28,0.10),
	Vector4(0.44,0.13,0.66,0.24),Vector4(1.12,0.04,0.52,0.14),Vector4(0.62,0.10,1.05,0.25),
	Vector4(0.82,0.12,0.72,0.16),Vector4(1.00,0.06,1.22,0.18),Vector4(0.50,0.04,0.92,0.15),
	Vector4(0.56,0.11,1.12,0.27),Vector4(0.88,0.08,0.98,0.12),Vector4(1.22,0.10,0.64,0.22)]

# The carbon and accent materials of a team, shared by its meshes: [carbon, accent].
static func team_look(team: int) -> Array:
	if not team_looks.has(team):
		var carbon_mat := StandardMaterial3D.new()
		carbon_mat.albedo_color = Color("#252a30")
		carbon_mat.roughness = 0.54
		carbon_mat.metallic_specular = 0.36
		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = Color(Teams.ACCENT[team])
		stripe_mat.roughness = 0.24
		stripe_mat.clearcoat_enabled = true
		stripe_mat.clearcoat = 0.6
		team_looks[team] = [carbon_mat,stripe_mat]
	return team_looks[team]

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

	var carbon_mat: StandardMaterial3D = team_look(team)[0]
	var stripe_mat: StandardMaterial3D = team_look(team)[1]
	carbon.set_material(carbon_mat)
	nose_carbon.set_material(carbon_mat)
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

# The detailed model: the same car drawn as smooth lofts and aerofoils, in the same surfaces
# (paint first; the rear wing's second surface is the accent) and around the same wing points,
# so paint, accents, damage, replays and the ghost treat both models alike.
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

	# Sections run nose to tail as [z, centre x, centre y, half width, half height].
	var nose := fill_sections([[1.80,0.0,0.315,shape.x*0.36,0.050],[1.62,0.0,0.345,shape.x*0.45,0.068],
		[1.25,0.0,0.405,shape.x*0.52+0.01,0.095],[0.85,0.0,0.465,0.195,0.130],[0.48,0.0,0.515,0.255,0.165]],3)
	loft(body,nose,24,2.5)
	var tub := fill_sections([[0.50,0.0,0.515,0.255,0.165],[0.15,0.0,0.555,0.300,0.200],[-0.30,0.0,0.550,0.312,0.215],
		[-0.90,0.0,0.525,0.285,0.205],[-1.35,0.0,0.470,0.200,0.150],[-1.58,0.0,0.450,0.120,0.100]],3)
	loft(body,tub,28,2.9)
	var cover := fill_sections([[-0.16,0.0,0.815,0.125,shape.z*0.42],[-0.30,0.0,0.815,0.155,shape.z*0.46],
		[-0.70,0.0,0.770,0.130,shape.z*0.42],[-1.10,0.0,0.680,0.085,0.130],[-1.50,0.0,0.585,0.045,0.070]],3)
	loft(body,cover,22,2.3)
	for side in [-1.0,1.0]:
		var pod := sidepod_sections(shape.y,side)
		loft(body,pod,26,3.0)
		# The dark radiator inlet, just ahead of the pod's blunt front.
		loft(carbon,[[0.452,side*0.505,0.515,shape.y*0.35,0.095],[0.440,side*0.505,0.515,shape.y*0.35,0.095]],20,3.0)
		# The accent flash lies along the pod's crown.
		var flash := []
		for k in range(9):
			var at := sample_sections(pod,lerpf(0.36,0.36-trim.z,k/8.0))
			flash.append([at[0],at[1],at[2]+at[4]*0.955,at[3]*0.46,0.018])
		loft(stripe,flash,12,2.2)
		# Wing mirror stalk and housing.
		tube(carbon,PackedVector3Array([Vector3(side*0.28,0.70,0.36),Vector3(side*0.38,0.745,0.36),Vector3(side*0.45,0.755,0.35)]),0.011,6)
		loft(body,[[0.395,side*0.480,0.765,0.050,0.028],[0.365,side*0.480,0.765,0.066,0.036],[0.325,side*0.480,0.765,0.062,0.033]],14,2.6)
		# Halo: from the front pillar up and round over the cockpit to its rear mount.
		tube(carbon,curve_through([Vector3(0,0.715,0.50),Vector3(0,0.86,0.42),Vector3(side*0.012,0.965,0.315),
			Vector3(side*0.13,0.990,0.215),Vector3(side*0.235,0.985,0.07),Vector3(side*0.275,0.955,-0.06),Vector3(side*0.285,0.865,-0.19)],4),0.024,10)
		# Turning vanes ahead of the pods and fences along the floor's edge.
		for vane in range(3):
			solid_box(Vector3(0.010,0.085-vane*0.012,0.20),Vector3(side*(0.335+vane*0.065),0.325-vane*0.006,0.66-vane*0.05),carbon)
		solid_box(Vector3(0.012,0.055,1.10),Vector3(side*0.655,0.335,-0.30),carbon)
		# Slim swan-neck struts carry the rear wing from above its main plane.
		tube(carbon,curve_through([Vector3(side*0.11,0.50,-1.60),Vector3(side*0.11,0.78,-1.58),Vector3(side*0.11,0.99,-1.56),
			Vector3(side*0.11,1.075,-1.60),Vector3(side*0.11,1.040,-1.655)],4),0.014,8)
	# The floor: narrow at the splitter, wide under the pods, rising into the diffuser.
	loft(carbon,fill_sections([[1.02,0.0,0.235,0.140,0.035],[0.62,0.0,0.245,0.420,0.045],[0.35,0.0,0.255,0.640,0.050],
		[-1.00,0.0,0.255,0.655,0.050],[-1.45,0.0,0.275,0.560,0.050],[-1.78,0.0,0.315,0.500,0.030]],2),20,7.0)
	for x in [-0.48,-0.24,0.0,0.24,0.48]:
		solid_box(Vector3(0.014,0.15,0.50),Vector3(x,0.28,-1.63),carbon)
	# Crash structure and beam wing under the rear wing.
	loft(carbon,[[-1.50,0.0,0.480,0.065,0.070],[-1.85,0.0,0.500,0.045,0.045]],14,2.6)
	aerofoil(carbon,-0.48,0.48,Vector3(0,0.565,-1.72),0.17,0.14,-0.06,0.30)
	# Cockpit opening, airbox intake and steering wheel.
	loft(carbon,fill_sections([[0.40,0.0,0.700,0.085,0.030],[0.20,0.0,0.748,0.185,0.030],[-0.02,0.0,0.758,0.205,0.030],[-0.22,0.0,0.760,0.150,0.030]],3),20,2.4)
	loft(carbon,[[-0.150,0.0,0.830+shape.z*0.18,0.088,0.062],[-0.165,0.0,0.830+shape.z*0.18,0.088,0.062]],16,2.4)
	solid_box(Vector3(0.20,0.085,0.02),Vector3(0,0.775,0.235),carbon)
	# Camera pod above the intake.
	tube(stripe,PackedVector3Array([Vector3(0,0.815+shape.z*0.46,-0.27),Vector3(0,0.860+shape.z*0.46,-0.27)]),0.012,6)
	loft(stripe,[[-0.22,0.0,0.868+shape.z*0.46,0.040,0.014],[-0.27,0.0,0.868+shape.z*0.46,0.052,0.018],[-0.33,0.0,0.868+shape.z*0.46,0.040,0.013]],12,2.4)
	var helmet := SphereMesh.new()
	helmet.radius = 0.165
	helmet.height = 0.33
	helmet.radial_segments = 24
	helmet.rings = 12
	add_mesh(stripe,helmet,Transform3D(Basis.IDENTITY,Vector3(0,0.875,0.02)))
	# The visor: a dark band round the front of the helmet.
	loft(carbon,[[0.176,0.0,0.893,0.060,0.026],[0.150,0.0,0.893,0.112,0.034],[0.095,0.0,0.893,0.152,0.036],[0.040,0.0,0.893,0.168,0.030]],18,2.4)
	# The accent line down the nose, lying on its crown.
	var line := []
	for k in range(9):
		var at := sample_sections(nose,lerpf(1.70,0.62,k/8.0))
		line.append([at[0],0.0,at[2]+at[4]*0.965,0.036,0.014])
	loft(stripe,line,10,2.2)
	# The dorsal fin stands on the engine cover and runs back level.
	var fin_top := 0.860+shape.z*0.40
	var fin := []
	for k in range(7):
		var at := sample_sections(cover,lerpf(-0.50,-1.44,k/6.0))
		var foot: float = at[2]+at[4]*0.80
		var crest := maxf(foot+0.02,fin_top+trim.w*0.35*smoothstep(0.0,1.0,k/6.0))
		fin.append([at[0],0.0,(foot+crest)*0.5,0.009,(crest-foot)*0.5])
	loft(stripe,fin,12,9.0)

	# Front wing, around its own point: a full-width main plane and two flaps a side.
	aerofoil(nose_carbon,-0.905,0.905,Vector3(0,-0.075,0.04),0.34,0.12,-0.05,0.04)
	for side in [-1.0,1.0]:
		aerofoil(nose_paint,side*0.15,side*0.905,Vector3(0,-0.025,-0.115),0.20,0.12,-0.07,0.26)
		aerofoil(nose_paint,side*0.19,side*0.905,Vector3(0,0.035,-0.225),0.15,0.12,-0.07,0.46)
		loft(nose_paint,[[0.25,side*0.93,-0.015,0.016,0.085],[0.10,side*0.93,0.020,0.018,0.130],[-0.18,side*0.93,0.065,0.018,0.170],[-0.28,side*0.93,0.075,0.016,0.150]],10,7.0)
		solid_box(Vector3(0.10,0.014,0.34),Vector3(side*0.885,-0.125,-0.02),nose_carbon)

	# Rear wing: a main plane and a flap, cut into the team's spans, between shaped endplates.
	for span in range(5):
		var into: SurfaceTool = tail_stripe if rear_pattern[span]=="X" else tail_paint
		if span==0 or span==4:
			var x := -0.79 if span==0 else 0.79
			loft(into,[[0.25,x,-0.045,0.018,0.170],[0.10,x,-0.060,0.020,0.215],[-0.20,x,-0.065,0.020,0.225],[-0.29,x,-0.055,0.018,0.200]],12,7.0)
			continue
		var from := -trim.x*0.5
		var to := trim.x*0.5
		var rise := 0.0
		if span!=2:
			rise = trim.y
			from = -0.785 if span==1 else trim.x*0.5
			to = -trim.x*0.5 if span==1 else 0.785
		aerofoil(into,from,to,Vector3(0,0.045+rise,0.05),0.32,0.13,-0.09,0.10)
		aerofoil(into,from,to,Vector3(0,0.135+rise,-0.145),0.17,0.12,-0.08,0.52)

	for surface in [body,carbon,stripe,nose_paint,nose_carbon,tail_paint,tail_stripe]:
		surface.index()
	carbon.set_material(team_look(team)[0])
	nose_carbon.set_material(team_look(team)[0])
	stripe.set_material(team_look(team)[1])
	tail_stripe.set_material(team_look(team)[1])
	var mesh := body.commit()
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

# A sidepod: blunt at its inlet, full beside the driver, drawn in low and narrow ahead of the
# rear wheel.
static func sidepod_sections(width: float, side: float) -> Array:
	return fill_sections([[0.445,side*0.505,0.510,width*0.42,0.125],[0.30,side*0.515,0.500,width*0.50,0.145],
		[-0.10,side*0.500,0.475,width*0.49,0.150],[-0.55,side*0.440,0.430,width*0.38,0.125],
		[-0.95,side*0.350,0.385,width*0.24,0.090],[-1.25,side*0.270,0.360,width*0.12,0.055]],3)

# A box or primitive added as plain triangles, so it mixes with the lofts in one surface.
static func solid_box(size: Vector3, at: Vector3, surface: SurfaceTool) -> void:
	var box := BoxMesh.new()
	box.size = size
	add_mesh(surface,box,Transform3D(Basis.IDENTITY,at))

static func add_mesh(surface: SurfaceTool, mesh: Mesh, pose: Transform3D) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in indices:
		surface.set_normal((pose.basis*normals[i]).normalized())
		surface.add_vertex(pose*vertices[i])

# The given sections with more between them, on a smooth curve through them.
static func fill_sections(sections: Array, steps: int) -> Array:
	var result := []
	for i in range(sections.size()-1):
		var before: Array = sections[maxi(i-1,0)]
		var from: Array = sections[i]
		var to: Array = sections[i+1]
		var after: Array = sections[mini(i+2,sections.size()-1)]
		for k in range(steps):
			var share := float(k)/steps
			var section := []
			for j in range(5): section.append(cubic_interpolate(float(from[j]),float(to[j]),float(before[j]),float(after[j]),share))
			# Straight in length, so sections keep their order.
			section[0] = lerpf(from[0],to[0],share)
			result.append(section)
	result.append(sections[-1].duplicate())
	return result

# The section at a distance along a loft whose sections run from high z to low.
static func sample_sections(sections: Array, z: float) -> Array:
	for i in range(sections.size()-1):
		if z<=sections[i][0] and z>=sections[i+1][0]:
			var share := inverse_lerp(sections[i][0],sections[i+1][0],z)
			var section := []
			for j in range(5): section.append(lerpf(sections[i][j],sections[i+1][j],share))
			return section
	var end: Array = (sections[0] if z>sections[0][0] else sections[-1]).duplicate()
	end[0] = z
	return end

static func curve_through(points: Array, steps: int) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in range(points.size()-1):
		var before: Vector3 = points[maxi(i-1,0)]
		var after: Vector3 = points[mini(i+2,points.size()-1)]
		for k in range(steps):
			result.append((points[i] as Vector3).cubic_interpolate(points[i+1],before,after,float(k)/steps))
	result.append(points[-1])
	return result

# One triangle facing out: Godot shows the side from which p, q, r make (r-p)×(q-p) point at
# the viewer.
static func facing(surface: SurfaceTool, points: Array, normals: Array, out: Vector3) -> void:
	var order := [0,1,2]
	if (points[2]-points[0]).cross(points[1]-points[0]).dot(out)<0.0: order = [0,2,1]
	for k: int in order:
		surface.set_normal(normals[k])
		surface.add_vertex(points[k])

static func facing_quad(surface: SurfaceTool, p: Array, n: Array, out: Vector3) -> void:
	facing(surface,[p[0],p[1],p[2]],[n[0],n[1],n[2]],out)
	facing(surface,[p[1],p[3],p[2]],[n[1],n[3],n[2]],out)

# A closed tube of rounded cross-sections along the car: squareness 2 is an ellipse, higher
# values are squarer.
static func loft(surface: SurfaceTool, sections: Array, segments: int, squareness: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for s: Array in sections:
		var ring := PackedVector3Array()
		for k in range(segments):
			var angle := TAU*k/segments
			var c := cos(angle)
			var h := sin(angle)
			ring.append(Vector3(s[1]+signf(c)*pow(absf(c),2.0/squareness)*s[3],s[2]+signf(h)*pow(absf(h),2.0/squareness)*s[4],s[0]))
		rings.append(ring)
	skin(surface,rings)

# A round tube along a path.
static func tube(surface: SurfaceTool, path: PackedVector3Array, radius: float, segments: int) -> void:
	var rings: Array[PackedVector3Array] = []
	var side := Vector3.ZERO
	for i in range(path.size()):
		var along := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		# Carry the last ring's side along the path, so the tube does not twist.
		if side==Vector3.ZERO: side = along.cross(Vector3.UP if absf(along.y)<0.9 else Vector3.RIGHT)
		side = (side-along*side.dot(along)).normalized()
		var up := side.cross(along)
		var ring := PackedVector3Array()
		for k in range(segments):
			var angle := TAU*k/segments
			ring.append(path[i]+(side*cos(angle)+up*sin(angle))*radius)
		rings.append(ring)
	skin(surface,rings)

# A wing element from one x to another: chord and pitch about its middle at, thickness and
# camber as shares of the chord. Negative camber presses down; pitch raises the trailing edge.
static func aerofoil(surface: SurfaceTool, from: float, to: float, at: Vector3, chord: float, thickness: float, camber: float, pitch: float) -> void:
	const POINTS := 8
	var profile := PackedVector2Array()
	for k in range(POINTS*2):
		var upper := k<POINTS
		var t := (float(k)/POINTS) if upper else 1.0-float(k-POINTS)/POINTS
		# Points crowd toward the rounded leading edge.
		t = 1.0-cos(t*PI*0.5) if t<1.0 else 1.0
		var half := 5.0*thickness*(0.2969*sqrt(t)-0.1260*t-0.3516*t*t+0.2843*t*t*t-0.1015*t*t*t*t)
		var y := camber*4.0*t*(1.0-t)+(half if upper else -half)
		profile.append(Vector2(0.5-t,y)*chord)
	var rings: Array[PackedVector3Array] = []
	for x: float in [from,to]:
		var ring := PackedVector3Array()
		for p in profile:
			ring.append(Vector3(x,at.y+p.y*cos(pitch)-p.x*sin(pitch),at.z+p.x*cos(pitch)+p.y*sin(pitch)))
		rings.append(ring)
	skin(surface,rings)

# Joins rings of equal size into a closed solid with smooth sides and flat ends.
static func skin(surface: SurfaceTool, rings: Array[PackedVector3Array]) -> void:
	var count := rings[0].size()
	var middles := PackedVector3Array()
	for ring in rings:
		var middle := Vector3.ZERO
		for p in ring: middle += p
		middles.append(middle/count)
	var normals: Array[PackedVector3Array] = []
	for r in range(rings.size()):
		var ahead := rings[mini(r+1,rings.size()-1)]
		var behind := rings[maxi(r-1,0)]
		var line := PackedVector3Array()
		for k in range(count):
			var around := rings[r][(k+1)%count]-rings[r][(k+count-1)%count]
			var normal := around.cross(ahead[k]-behind[k]).normalized()
			var out := rings[r][k]-middles[r]
			if normal.dot(out)<0.0: normal = -normal
			line.append(normal if normal!=Vector3.ZERO else out.normalized())
		normals.append(line)
	for r in range(rings.size()-1):
		for k in range(count):
			var k2 := (k+1)%count
			var out := normals[r][k]+normals[r][k2]+normals[r+1][k]+normals[r+1][k2]
			facing_quad(surface,[rings[r][k],rings[r][k2],rings[r+1][k],rings[r+1][k2]],
				[normals[r][k],normals[r][k2],normals[r+1][k],normals[r+1][k2]],out)
	for end: int in [0,rings.size()-1]:
		var out := (middles[end]-middles[1 if end==0 else end-1]).normalized()
		for k in range(count):
			facing(surface,[middles[end],rings[end][k],rings[end][(k+1)%count]],[out,out,out],out)
