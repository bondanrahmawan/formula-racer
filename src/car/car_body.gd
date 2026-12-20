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
# Ultra graphics draws the cars with a more detailed, brick-built model (race.gd sets this before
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
		carbon_mat.albedo_color = Color("#272b2e")
		carbon_mat.roughness = 0.46
		carbon_mat.metallic_specular = 0.40
		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = Color(Teams.ACCENT[team])
		stripe_mat.roughness = 0.24
		stripe_mat.clearcoat_enabled = true
		stripe_mat.clearcoat = 0.6
		team_looks[team] = [carbon_mat,stripe_mat]
	return team_looks[team]

# Keep each mesh's indexing scheme consistent. Ultra indexes all faces at commit.
static func detailed_box(size: Vector3, at: Vector3, surface: SurfaceTool) -> void:
	box(surface,size,at)

static func steering_wheel(carbon: SurfaceTool, stripe: SurfaceTool, body: SurfaceTool, wheel_box: Callable) -> void:
	wheel_box.call(Vector3(0.22,0.095,0.035),Vector3(0,0.80,0.315),carbon)
	for side: float in [-1.0,1.0]:
		wheel_box.call(Vector3(0.045,0.13,0.055),Vector3(side*0.123,0.80,0.31),carbon)
		wheel_box.call(Vector3(0.014,0.014,0.008),Vector3(side*0.085,0.831,0.296),stripe)
		wheel_box.call(Vector3(0.014,0.014,0.008),Vector3(side*0.085,0.808,0.296),body)
		wheel_box.call(Vector3(0.008,0.058,0.012),Vector3(side*0.057,0.807,0.294),carbon)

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
	for side: float in [-1.0,1.0]:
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
	# Leave a sightline over the tub from visor height.
	box_part(Vector3(0.57,0.045,0.69),Vector3(0,0.77,0.07),carbon)
	steering_wheel(carbon,stripe,body,box_part)
	# Airbox intake opening above the driver's head.
	box_part(Vector3(0.24,0.15,0.10),Vector3(0,0.92,-0.27),carbon)
	# Cockpit halo: central front pillar and curved twin hoop arms.
	strut_part(Vector3(0,0.76,0.46),Vector3(0,0.99,0.34),0.032,carbon)
	for side: float in [-1.0,1.0]:
		strut_part(Vector3(0,0.99,0.34),Vector3(side*0.255,1.035,0.31),0.036,carbon)
		strut_part(Vector3(side*0.255,1.035,0.31),Vector3(side*0.25,0.98,0.06),0.036,carbon)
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

	# The floor: a wedge plate from the splitter out to full width, rising into the diffuser,
	# with fins under the back.
	run(carbon,[section(1.02,0.0,0.215,0.285,0.15),section(0.55,0.0,0.215,0.285,0.64),section(-1.40,0.0,0.215,0.285,0.64)])
	block(carbon,section(-1.40,0.0,0.215,0.285,0.60),section(-1.82,0.0,0.30,0.345,0.50))
	for x in [-0.48,-0.24,0.0,0.24,0.48]:
		box(carbon,Vector3(0.016,0.12,0.40),Vector3(x,0.33,-1.62))
	# The tub with its dark cockpit opening, and the nose, which narrows and drops onto the
	# front wing with the accent along its crown.
	run(body,[section(0.50,0.0,0.285,0.73,0.29,0.05),section(-0.40,0.0,0.285,0.73,0.30,0.05)])
	run(carbon,[section(0.38,0.0,0.70,0.742,0.10),section(0.22,0.0,0.70,0.742,0.19),section(-0.24,0.0,0.70,0.742,0.19)])
	var nose_z := [0.48,0.75,1.25,1.62,1.86]
	var nose_top := [0.70,0.62,0.50,0.41,0.345]
	var nose_low := [0.30,0.30,0.27,0.24,0.235]
	var nose_half := [0.25,0.215,shape.x*0.6+0.015,shape.x*0.48,shape.x*0.36]
	var nose := []
	for k in range(nose_z.size()):
		nose.append(section(nose_z[k],0.0,nose_low[k],nose_top[k],nose_half[k],0.06-k*0.008,nose_half[k]*0.82))
	run(body,nose)
	var line := []
	for z: float in [0.80,1.25,1.62,1.78]:
		var crown := knot(nose_z,nose_top,z)
		line.append(section(z,0.0,crown-0.01,crown+0.012,0.035))
	run(stripe,line)

	# Behind the cockpit the body tapers to the gearbox, under an engine cover that rises into
	# the airbox over the driver's head. The fin stands on the cover.
	run(body,[section(-0.38,0.0,0.285,0.73,0.30,0.05),section(-1.00,0.0,0.285,0.60,0.22,0.05),section(-1.55,0.0,0.30,0.47,0.10,0.03)])
	var intake_top := 0.90+shape.z*0.30
	run(body,[section(-0.17,0.0,0.70,intake_top-0.02,0.14,0.05),section(-0.46,0.0,0.70,intake_top,0.15,0.05),
		section(-1.00,0.0,0.55,0.52+shape.z*0.5,0.10,0.04),section(-1.48,0.0,0.42,0.52,0.05,0.02)])
	var intake_at := (0.73+intake_top-0.02)*0.5
	bar(carbon,Vector3(0,intake_at,-0.162),Vector3(0,intake_at,-0.176),0.065,8)
	var fin_top := 0.86+shape.z*0.40+trim.w*0.35
	run(stripe,[section(-0.50,0.0,intake_top-0.04,intake_top+0.005,0.008),section(-0.95,0.0,0.62,fin_top,0.008),section(-1.42,0.0,0.50,fin_top,0.008)])
	# Camera pod on the airbox.
	bar(stripe,Vector3(0,intake_top-0.01,-0.28),Vector3(0,intake_top+0.04,-0.28),0.012,4)
	box(stripe,Vector3(0.12,0.03,0.05),Vector3(0,intake_top+0.05,-0.28))

	# The driver: a helmet with a dark visor band, behind the steering wheel.
	var head := Vector3(0,0.875,0.02)
	ball(stripe,head,0.16,10,6)
	for k in range(4):
		var ends: Array[PackedVector3Array] = []
		for angle: float in [deg_to_rad(-60.0+k*30.0),deg_to_rad(-30.0+k*30.0)]:
			var out := Vector3(sin(angle),0.0,cos(angle))
			ends.append(PackedVector3Array([head+out*0.12+Vector3(0,-0.015,0),head+out*0.168+Vector3(0,-0.015,0),
				head+out*0.168+Vector3(0,0.05,0),head+out*0.12+Vector3(0,0.05,0)]))
		block(carbon,ends[0],ends[1])
	steering_wheel(carbon,stripe,body,detailed_box)
	# The halo, from bars held by clips: a pillar ahead of the driver and a hoop round the cockpit.
	var crown_at := Vector3(0,0.965,0.33)
	bar(carbon,Vector3(0,0.72,0.47),crown_at,0.017)
	box(carbon,Vector3(0.05,0.05,0.05),crown_at)

	var pod_z := [0.42,-0.30,-0.75,-1.25]
	var pod_top := [0.60,0.62,0.48,0.36]
	var pod_in := [0.28,0.28,0.25,0.17]
	var pod_out := [0.29+shape.y*0.60,0.29+shape.y*0.60,0.29+shape.y*0.30,0.30]
	var pod_bevel := [0.07,0.07,0.04,0.03]
	for side: float in [-1.0,1.0]:
		var bend := Vector3(side*0.245,1.035,0.31)
		var corner := Vector3(side*0.26,0.975,0.02)
		bar(carbon,crown_at,bend,0.022)
		bar(carbon,bend,corner,0.022)
		bar(carbon,corner,Vector3(side*0.285,0.74,-0.22),0.022)
		box(carbon,Vector3(0.045,0.045,0.045),bend)
		box(carbon,Vector3(0.045,0.045,0.045),corner)
		# Wing mirror on a bar.
		bar(carbon,Vector3(side*0.27,0.70,0.36),Vector3(side*0.43,0.755,0.36),0.012,4)
		box(body,Vector3(0.12,0.06,0.05),Vector3(side*0.48,0.765,0.355))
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
		for z: float in [-0.30,-0.75]:
			if z>flash_end: flash_z.append(z)
		flash_z.append(flash_end)
		var flash := []
		for z: float in flash_z:
			var inner := knot(pod_z,pod_in,z)
			var outer := knot(pod_z,pod_out,z)
			var top := knot(pod_z,pod_top,z)
			flash.append(section(z,side*(inner+outer)*0.5,top-0.01,top+0.014,minf(0.06,((outer-inner)*0.5-knot(pod_z,pod_bevel,z))*0.8)))
		run(stripe,flash)
		# Studs left open along the floor's edge and on the floor behind the pod.
		for k in range(9): stud(carbon,Vector3(side*0.61,0.285,0.40-k*0.125))
		for z: float in [-0.70,-0.825,-0.95,-1.075,-1.20]:
			for x: float in [0.485,0.61]:
				if x-0.04>knot(pod_z,pod_out,z): stud(carbon,Vector3(side*x,0.285,z))
		# Swan-neck struts carry the rear wing.
		bar(carbon,Vector3(side*0.10,0.50,-1.63),Vector3(side*0.10,0.985,-1.63),0.02)
	# Crash structure and beam wing under the rear wing.
	block(carbon,section(-1.50,0.0,0.44,0.53,0.07,0.02),section(-1.86,0.0,0.46,0.52,0.045,0.015))
	plate_x(carbon,-0.48,0.48,blade(Vector2(-1.72,0.565),0.17,0.035,0.30))

	# Front wing, around its own point: a full-width main plane, two flaps a side that step up
	# toward the tips, and endplates with a sloped top.
	plate_x(nose_carbon,-0.92,0.92,blade(Vector2(0.03,-0.095),0.36,0.045,0.0))
	for side: float in [-1.0,1.0]:
		for step in range(2):
			var rise := 0.025*step
			var to := side*(0.60 if step==0 else 0.92)
			plate_x(nose_paint,side*(0.14 if step==0 else 0.60),to,blade(Vector2(-0.12,-0.045+rise),0.20,0.035,0.30))
			plate_x(nose_paint,side*(0.20 if step==0 else 0.60),to,blade(Vector2(-0.235,0.015+rise),0.15,0.03,0.55))
		plate_x(nose_paint,side*0.92,side*0.95,[Vector2(0.24,-0.125),Vector2(0.24,-0.04),Vector2(0.08,0.06),Vector2(-0.30,0.13),Vector2(-0.30,-0.125)])
		box(nose_carbon,Vector3(0.10,0.02,0.34),Vector3(side*0.88,-0.13,-0.02))

	# Rear wing: a main plane and a flap, cut into the team's spans, between flat endplates.
	for span in range(5):
		var into: SurfaceTool = tail_stripe if rear_pattern[span]=="X" else tail_paint
		if span==0 or span==4:
			var x := -0.79 if span==0 else 0.79
			plate_x(into,x-0.02,x+0.02,[Vector2(0.26,-0.28),Vector2(0.26,0.08+trim.y),Vector2(0.14,0.20+trim.y),
				Vector2(-0.30,0.20+trim.y),Vector2(-0.30,-0.28)])
			continue
		var from := -trim.x*0.5
		var to := trim.x*0.5
		var rise := 0.0
		if span!=2:
			rise = trim.y
			from = -0.77 if span==1 else trim.x*0.5
			to = -trim.x*0.5 if span==1 else 0.77
		plate_x(into,from,to,blade(Vector2(0.05,0.045+rise),0.32,0.045,0.10))
		plate_x(into,from,to,blade(Vector2(-0.145,0.135+rise),0.17,0.035,0.52))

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

# A wing element's outline in (z, y): a plate of the given chord and thickness about its middle,
# its front edge sloped like a brick slope, pitched so its back edge rises.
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
