extends VehicleBody3D

const MASS_KG := 675.0
const WHEEL_RADIUS := 0.34
const GEAR_LIMITS := [12.5, 21.5, 31.5, 42.0, 55.0, 70.0]
var s := 0.0
var lane := 0.0
var home_lane := 0.0
var pace := 1.0
var speed := 0.0
var gear := 1
var wheel_angle := 0.0
var drive_grip := 1.0
var gas := 0.0
var slipped := 0.0
var wheels: Array[VehicleWheel3D] = []
var engine_voice := AudioStreamPlayer3D.new()
var tire_voice := AudioStreamPlayer3D.new()
var impact_voice := AudioStreamPlayer3D.new()
var engine_gain := 0.8
var effects_gain := 0.8
var curb_phase := 0.0
var rear_lamp: MeshInstance3D
var lamp_on := StandardMaterial3D.new()
var lamp_off := StandardMaterial3D.new()

func setup(paint: Color, engine_sample: AudioStreamWAV, tire_sample: AudioStreamWAV, impact_sample: AudioStreamWAV) -> void:
	mass = MASS_KG
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0,0.20,-0.04)
	continuous_cd = true
	can_sleep = false
	var chassis := CollisionShape3D.new()
	var collider := BoxShape3D.new()
	collider.size = Vector3(1.87,0.42,4.2)
	chassis.shape = collider
	chassis.position.y = 0.47
	add_child(chassis)
	var body := StandardMaterial3D.new()
	body.albedo_color = paint
	body.metallic = 0.27
	body.roughness = 0.38
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color("#1c2228")
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("#222326")
	var stripe := StandardMaterial3D.new()
	stripe.albedo_color = Color("#f6edcf")
	part(Vector3(1.31,0.12,3.45),Vector3(0,0.26,-0.1),carbon)
	part(Vector3(0.63,0.46,1.94),Vector3(0,0.53,-0.47),body)
	tapered_body(Vector3(0,0.43,1.03),0.50,0.21,1.48,0.23,body)
	part(Vector3(0.08,0.02,1.35),Vector3(0,0.555,1.05),stripe)
	for side in [-1.0,1.0]:
		tapered_body(Vector3(side*0.48,0.46,-0.34),0.17,0.43,1.55,0.29,body)
		part(Vector3(0.07,0.35,0.43),Vector3(side*0.93,0.37,1.8),body)
		part(Vector3(0.08,0.43,0.53),Vector3(side*0.79,0.88,-1.67),body)
		part(Vector3(0.06,0.40,0.14),Vector3(side*0.34,0.62,-1.66),carbon)
	part(Vector3(1.81,0.10,0.42),Vector3(0,0.25,1.8),carbon)
	part(Vector3(1.57,0.13,0.46),Vector3(0,1.03,-1.67),body)
	part(Vector3(0.63,0.19,0.66),Vector3(0,0.77,0.06),carbon)
	var helmet := SphereMesh.new()
	helmet.radius = 0.19
	helmet.height = 0.35
	helmet.radial_segments = 12
	helmet.rings = 5
	helmet.material = stripe
	var head := MeshInstance3D.new()
	head.mesh = helmet
	head.position = Vector3(0,0.88,0.02)
	add_child(head)
	tapered_body(Vector3(0,0.82,-0.75),0.12,0.38,0.99,0.33,body)
	for x in [-0.48,-0.24,0,0.24,0.48]:
		part(Vector3(0.032,0.15,0.52),Vector3(x,0.28,-1.63),carbon)
	lamp_on.albedo_color = Color("#ff472f")
	lamp_on.emission_enabled = true
	lamp_on.emission = Color("#fa3928")
	lamp_off.albedo_color = Color("#66302a")
	rear_lamp = part(Vector3(0.20,0.14,0.07),Vector3(0,0.53,-1.79),lamp_off)
	var tire := CylinderMesh.new()
	tire.top_radius = WHEEL_RADIUS
	tire.bottom_radius = WHEEL_RADIUS
	tire.height = 0.32
	tire.radial_segments = 16
	tire.rings = 0
	tire.material = rubber
	var hub := CylinderMesh.new()
	hub.top_radius = 0.17
	hub.bottom_radius = 0.17
	hub.height = 0.025
	hub.rings = 0
	hub.radial_segments = 12
	hub.material = carbon
	for z in [1.28,-1.30]:
		for x in [-0.87,0.87]:
			var wheel := VehicleWheel3D.new()
			wheel.position = Vector3(x,0.49,z)
			wheel.wheel_radius = WHEEL_RADIUS
			wheel.wheel_rest_length = 0.16
			wheel.suspension_travel = 0.12
			wheel.suspension_stiffness = 42.0
			wheel.suspension_max_force = 11000.0
			wheel.damping_compression = 2.2
			wheel.damping_relaxation = 2.9
			wheel.wheel_roll_influence = 0.12
			wheel.wheel_friction_slip = 2.5
			wheel.use_as_steering = z > 0
			wheel.use_as_traction = z < 0
			add_child(wheel)
			wheels.append(wheel)
			var visible_tire := MeshInstance3D.new()
			visible_tire.mesh = tire
			visible_tire.rotation.z = PI/2.0
			wheel.add_child(visible_tire)
			var rim := MeshInstance3D.new()
			rim.mesh = hub
			rim.position.x = signf(x)*0.163
			rim.rotation.z = PI/2.0
			wheel.add_child(rim)
	for voice in [engine_voice,tire_voice,impact_voice]:
		add_child(voice)
		voice.max_distance = 65
		voice.unit_size = 6
	engine_voice.stream = engine_sample
	engine_voice.volume_db = -15
	tire_voice.stream = tire_sample
	tire_voice.volume_db = -70
	impact_voice.stream = impact_sample
	contact_monitor = true
	max_contacts_reported = 3
	body_entered.connect(on_contact)

func on_contact(_body: Node) -> void:
	if speed>3.5 and not impact_voice.playing and effects_gain>0:
		impact_voice.volume_db = linear_to_db(effects_gain*clampf(speed/38,0.09,0.7))
		impact_voice.pitch_scale = 0.95
		impact_voice.play()

func tapered_body(at: Vector3, rear_width: float, front_width: float, length: float, height: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 4
	mesh.rings = 0
	mesh.top_radius = front_width / sqrt(2.0)
	mesh.bottom_radius = rear_width / sqrt(2.0)
	mesh.height = length
	mesh.material = mat
	var segment := MeshInstance3D.new()
	segment.mesh = mesh
	segment.transform = Transform3D(Basis(Vector3.RIGHT,PI/2)*Basis().scaled(Vector3(1,1,height/maxf(front_width,rear_width)))*Basis(Vector3.UP,PI/4),at)
	add_child(segment)

func part(size: Vector3, at: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	shape.material = mat
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = at
	add_child(node)
	return node

func place(at: Vector3, ahead: Vector3, station: float, offset: float) -> void:
	transform = Transform3D(Basis(Vector3.UP,atan2(ahead.x,ahead.z)),at+Vector3.UP*0.08)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	s = station
	lane = offset
	home_lane = offset
	speed = 0.0
	gear = 1
	wheel_angle = 0.0
	steering = 0.0
	engine_force = 0.0
	brake = 26.0
	curb_phase = 0
	gas = 0
	slipped = 0

func drive(turn_right: float, throttle: float, pedal: float, dt: float) -> void:
	var forward := global_transform.basis.z
	speed = maxf(0,linear_velocity.dot(forward))
	gas = throttle
	var off_road := absf(lane) > 9.55
	drive_grip = 0.63 if off_road else 1.0
	var steer_limit := lerpf(0.50,0.15,clampf(speed/48.0,0,1))
	wheel_angle = move_toward(wheel_angle,-turn_right * steer_limit,dt*1.8)
	steering = wheel_angle
	var new_gear := 1
	while new_gear < GEAR_LIMITS.size() and speed > float(GEAR_LIMITS[new_gear-1]):
		new_gear += 1
	gear = new_gear
	engine_force = throttle * maxf(350,2000.0-speed*23.0) * drive_grip
	brake = pedal * 28.0
	var aero := speed*speed
	apply_central_force(Vector3.DOWN*aero*0.70 - linear_velocity*(3.5+speed*0.42))
	var skid := 1.0
	for wheel in wheels:
		wheel.wheel_friction_slip = 2.5 * drive_grip
		if wheel.is_in_contact():
			skid = minf(skid,wheel.get_skidinfo())
	slipped = clampf(1.0-skid,0,1)
	rear_lamp.material_override = lamp_on if pedal > 0.15 else lamp_off

func update_audio(on_curb := false, dt := 0.016667) -> void:
	if not engine_voice.playing:
		engine_voice.play()
		tire_voice.play()
	var low := 0.0 if gear==1 else float(GEAR_LIMITS[gear-2])*0.66
	var revs := clampf(inverse_lerp(low,GEAR_LIMITS[gear-1],speed),0,1)
	engine_voice.pitch_scale = 0.72 + revs*1.25 + gas*0.11
	engine_voice.volume_db = -18.0 + gas*4.0 + linear_to_db(maxf(engine_gain,0.00001))
	tire_voice.volume_db = linear_to_db(maxf(0.0003,slipped*clampf(speed/14.0,0,1)*0.32*effects_gain))
	if on_curb and speed>3:
		curb_phase += speed*dt
		if curb_phase>=2.0 and not impact_voice.playing and effects_gain>0:
			curb_phase = 0
			impact_voice.pitch_scale = 1.85
			impact_voice.volume_db = linear_to_db(effects_gain*0.17)
			impact_voice.play()
	else:
		curb_phase = 0
