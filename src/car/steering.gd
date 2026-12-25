extends RefCounted

const Body := preload("res://src/car/car_body.gd")
const CENTRE := Vector3(0,0.697,0.429)
static var shared: ArrayMesh

static func build() -> MeshInstance3D:
	var wheel := MeshInstance3D.new()
	if shared==null: shared = make_mesh()
	wheel.mesh = shared
	wheel.position = CENTRE
	wheel.extra_cull_margin = 0.18
	wheel.visibility_range_end = 14.0
	wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://src/car/steering.gdshader")
	wheel.material_override = finish
	return wheel

static func turn(wheel: MeshInstance3D, road_angle: float) -> void:
	wheel.material_override.set_shader_parameter("turn",-road_angle*4.2)

static func readout(wheel: MeshInstance3D, gear: int, speed: float, rpm: float) -> void:
	wheel.material_override.set_shader_parameter("telemetry",Vector3(gear,roundf(absf(speed)*3.6),rpm))

static func oval(st: SurfaceTool, centre: Vector3, size: Vector3, roll := 0.0) -> void:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 12
	shape.rings = 6
	Body.primitive(st,shape,Transform3D(Basis(Vector3.BACK,roll).scaled_local(size),centre))

static func dial(st: SurfaceTool, at: Vector3, radius: float, paint: Color) -> void:
	st.set_color(Color("#12161b"))
	Body.bar(st,at,at-Vector3.BACK*0.007,radius+0.002,12)
	st.set_color(paint)
	Body.bar(st,at-Vector3.BACK*0.007,at-Vector3.BACK*0.012,radius,12)

static func make_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var black := Color("#1b2028")
	var seam := Color("#b6bdc3")
	st.set_color(black)
	Body.block(st,Body.section(0.015,0,-0.064,0.069,0.111,0.023),Body.section(-0.013,0,-0.064,0.069,0.111,0.023))
	st.set_color(Color("#404650"))
	Body.box(st,Vector3(0.143,0.084,0.009),Vector3(0,0.019,-0.016))
	# Alpha marks the instrument panel in the shared opaque material.
	st.set_color(Color(0,0,0,0))
	Body.box(st,Vector3(0.135,0.077,0.004),Vector3(0,0.019,-0.022))
	for side: float in [-1,1]:
		st.set_color(black)
		oval(st,Vector3(side*0.131,0,0),Vector3(0.042,0.163,0.051),side*0.06)
		for end: float in [-1,1]:
			Body.bar(st,Vector3(side*0.081,end*0.046,0),Vector3(side*0.134,end*0.062,0),0.018,10)
		st.set_color(seam)
		Body.box(st,Vector3(0.034,0.105,0.004),Vector3(side*0.111,0,0.035))
		var caps := ["#ff4135","#36baff","#f3df32"] if side>0 else ["#56e685","#ff9f21","#b5b4ff"]
		for j in 3:
			dial(st,Vector3(side*0.086,0.045-j*0.024,-0.013),0.008,Color(caps[j]))
		# Gloves wrap around the handles. The thumbs sit inside the rim.
		st.set_color(Color("#222837"))
		oval(st,Vector3(side*0.147,0.001,-0.021),Vector3(0.075,0.106,0.088),side*0.18)
		Body.bar(st,Vector3(side*0.15,-0.021,-0.036),Vector3(side*0.17,-0.12,-0.22),0.038,12)
		st.set_color(Color("#c6cbd4"))
		oval(st,Vector3(side*0.147,0,-0.047),Vector3(0.064,0.09,0.042),side*0.18)
		for j in 4:
			oval(st,Vector3(side*0.14,0.033-j*0.021,0.014),Vector3(0.056,0.021,0.052))
		st.set_color(Color("#343d4a"))
		oval(st,Vector3(side*0.119,0.015,-0.036),Vector3(0.027,0.071,0.039),side*0.68)
		st.set_color(Color(1,1,1,0.5))
		Body.bar(st,Vector3(side*0.158,-0.034,-0.062),Vector3(side*0.161,-0.039,-0.073),0.045,12)
		for j in 3:
			Body.bar(st,Vector3(side*(0.135+j*0.01),0.011,-0.068),Vector3(side*(0.142+j*0.01),-0.016,-0.068),0.002,4)
	for i in 3:
		var centre := Vector3((i-1)*0.051,-0.043,-0.013)
		dial(st,centre,0.014,Color(["#29bbd4","#f45626","#f6cb39"][i]))
		st.set_color(black)
		Body.bar(st,centre-Vector3.BACK*0.012,centre-Vector3.BACK*0.02,0.011,10)
		st.set_color(Color.WHITE)
		Body.bar(st,centre-Vector3.BACK*0.021,centre+Vector3((i-1)*0.007,0.009,-0.021),0.0017,4)
		for tick in 11:
			var a := (tick-5)*0.45
			Body.box(st,Vector3(0.002,0.002,0.002),centre+Vector3(sin(a)*0.018,cos(a)*0.018,-0.001))
	st.index()
	return st.commit()
