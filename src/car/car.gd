extends RigidBody3D

# A raycast car: each wheel has its own spring and damper, and a tyre whose grip
# rises to a peak and then falls gently as it slides. Braking or accelerating while
# cornering shares one grip limit. Car space: +Z is forward, +X is the car's left.
const Tyres := preload("res://src/car/tyres.gd")
const Body := preload("res://src/car/car_body.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const MASS_KG := 675.0
const WHEEL_RADIUS := 0.34
const WHEELBASE := 2.58
const GRAVITY := 9.81
# Suspension mounts: front left, front right, rear left, rear right.
const MOUNTS: Array[Vector3] = [Vector3(0.87,0.49,1.28),Vector3(-0.87,0.49,1.28),Vector3(0.87,0.49,-1.30),Vector3(-0.87,0.49,-1.30)]
# Suspension in metres, newtons per metre and newton-seconds per metre.
const SPRING_LENGTH := 0.18
const FRONT_SPRING := 58000.0
const REAR_SPRING := 64000.0
const BUMP_DAMPING := 3200.0
const REBOUND_DAMPING := 4200.0
# Anti-roll bars resist a left-right travel difference, in newtons per metre.
const FRONT_ANTI_ROLL := 22000.0
const REAR_ANTI_ROLL := 12000.0
const BUMP_STOP_LENGTH := 0.04
const BUMP_STOP_RATE := 250000.0
# Tyres. Peak grip is GRIP × load; it falls slightly as load rises.
const GRIP := 1.95
const REAR_GRIP_BIAS := 1.12
const LOAD_SENSITIVITY := 0.10
const NOMINAL_LOAD := 1700.0
const PEAK_SLIP_RATIO := 0.10
const PEAK_SLIP_ANGLE := 0.12
const SLIDING_GRIP := 0.80
const ROLLING_RESISTANCE := 0.015
const SLIP_REFERENCE_SPEED := 3.0
const WHEEL_INERTIA := 1.2
const SUBSTEPS := 4
# Engine and gearbox. Ratios are engine turns per wheel turn.
const GEAR_RATIOS: Array[float] = [13.5,10.9,8.75,7.04,5.67,4.57]
const ENGINE_INERTIA := 0.08
const IDLE_RPM := 3000.0
const UPSHIFT_RPM := 9300.0
const DOWNSHIFT_RPM := 5800.0
const LIMITER_RPM := 9800.0
# Engine speed in rpm against torque in newton-metres at full throttle.
const TORQUE_CURVE: Array[Vector2] = [Vector2(3000,270),Vector2(5000,350),Vector2(7000,390),Vector2(8500,385),Vector2(9500,340),Vector2(9800,0)]
const DRIVELINE_EFFICIENCY := 0.92
const DIFF_LOCKING := 45.0
const SHIFT_TIME := 0.06
# Stability aid: brake torque in newton-metres per rad/s of excess yaw rate, and its cap.
const STABILITY_GAIN := 2500.0
const STABILITY_BRAKE := 1600.0
# Brakes: total torque in newton-metres at full pedal.
const BRAKE_TORQUE := 5200.0
const BRAKE_FRONT_SHARE := 0.60
# Air: drag force = velocity × (DRAG_LINEAR + DRAG_SQUARE × speed); downforce = DOWNFORCE × speed².
const DRAG_LINEAR := 3.5
const DRAG_SQUARE := 0.835
const DOWNFORCE := 1.5
const DOWNFORCE_FRONT_SHARE := 0.40
# Ride height: the aero is set up for the ride heights the car settles at on a straight at
# each speed. Riding lower makes more downforce and higher less, RIDE_GAIN per metre of the
# average difference; the nose dropping below the tail moves the balance forward,
# PITCH_SHIFT of the total per metre. Both are capped.
const RIDE_GAIN := 3.0
const RIDE_LIMIT := 0.10
const PITCH_SHIFT := 2.0
const PITCH_LIMIT := 0.06
# Share of the car's weight on the front axle, from the centre of mass between the axles.
const FRONT_WEIGHT := 1.18/2.58
# Slipstream and dirty air behind another car: up to TOW_DRAG less air drag, fading to none
# TOW_RANGE metres behind, and up to WAKE_DOWNFORCE less downforce, fading by WAKE_RANGE.
# Both are full up to AIR_NEAR metres behind and within AIR_WIDTH metres to the side, and
# gone beyond AIR_EDGE to the side.
const TOW_DRAG := 0.30
const TOW_RANGE := 50.0
const WAKE_DOWNFORCE := 0.25
const WAKE_RANGE := 25.0
const AIR_NEAR := 5.0
const AIR_WIDTH := 1.2
const AIR_EDGE := 2.6
# Surfaces by distance from the centreline in metres.
const CURB_START := 8.5
const ROAD_EDGE := 9.55
const CURB_GRIP := 0.95
const GRASS_GRIP := 0.62
const GRASS_DRAG := 0.18
# A fully worn tyre has this much less grip than a new one, before the cliff.
const WEAR_GRIP_LOSS := 0.14
# Past this much wear the tyre falls off a cliff: up to CLIFF_GRIP_LOSS more grip is lost by
# the time it is fully worn.
const CLIFF_WEAR := Tyres.CLIFF
const CLIFF_GRIP_LOSS := 0.14
# Share of dry grip on a wet road.
const WET_GRIP := 0.72

var s := 0.0
var lane := 0.0
var home_lane := 0.0
var pace := 1.0
var speed := 0.0
var gear := 1
var rpm := IDLE_RPM
var wheel_angle := 0.0
var gas := 0.0
var front_scrub := 0.0
var slipped := 0.0
var body_slip := 0.0
var aids := {"steering":true,"traction":true,"abs":true,"stability":true}
var spin := PackedFloat32Array([0,0,0,0])
var spring := PackedFloat32Array([SPRING_LENGTH,SPRING_LENGTH,SPRING_LENGTH,SPRING_LENGTH])
var slip_ratios := PackedFloat32Array([0,0,0,0])
var loads := PackedFloat32Array([0,0,0,0])
var turned := PackedFloat32Array([0,0,0,0])
var wheel_nodes: Array[Node3D] = []
var spin_nodes: Array[Node3D] = []
var shift_timer := 0.0
var traction_cut := 1.0
# Engine loops share firing pitch and follow the power delivered to the wheels.
var engine_voice := AudioStreamPlayer3D.new()
var engine_off_voice := AudioStreamPlayer3D.new()
var shift_voice := AudioStreamPlayer3D.new()
var pop_voice := AudioStreamPlayer3D.new()
var tire_voice := AudioStreamPlayer3D.new()
var impact_voice := AudioStreamPlayer3D.new()
var exhaust_voice := AudioStreamPlayer3D.new()
var curb_voice := AudioStreamPlayer3D.new()
var load_mix := 0.0
var heard_shifts := 0
var held_gas := 0.0
var shift_sounds := 0
var pop_sounds := 0
var engine_gain := 0.8
var effects_gain := 0.8
var delivered_load := 0.0
var player_audio := false
var tunnel_bus: StringName
var tunnel_delay: AudioEffectDelay
var car_contacts := 0
signal touched(other: Node)
# Any contact, with the closing speed in m/s; the race throws sparks from the harder ones.
signal struck(other: Node, closing: float)
var shell := MeshInstance3D.new()
var paint_material := StandardMaterial3D.new()
# Read by the effects: each wheel's ground contact, combined slip (1 is peak grip) and
# surface (0 road, 1 curb, 2 grass), the latest impact strength from 0 to 1, and gear shifts.
var wheel_grounded := [false,false,false,false]
var wheel_contact := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var wheel_normal := PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
var wheel_slide := PackedFloat32Array([0,0,0,0])
var wheel_surface := PackedInt32Array([0,0,0,0])
var impact := 0.0
# Race condition: fuel in kilograms adds to the mass; tyre wear runs from 0 (new) to 1.
var fuel := 0.0
var burn_per_metre := 0.0
var wear := PackedFloat32Array([0,0,0,0])
var compound := Tyres.SOFT
var sidewall := StandardMaterial3D.new()
var wear_per_metre := 0.0
# Paved width to the right of the centreline beside this car, in metres: the pit lane and
# its approaches drive like road. 0 where there is only the road.
var paved_right := 0.0
# 1 in the dry, WET_GRIP in the rain; the race sets it for every car.
var weather_grip := 1.0
# Share of sea-level air density at the circuit; downforce and air drag scale with it.
var air_density := 1.0
# The race sets these each tick: the road's level direction to the driver's right (zero off a
# circuit, where the car's own right is used), whether a curb lines the road beside the car,
# and the share of drag (tow) and downforce (wake) lost to a car ahead.
var road_right := Vector3.ZERO
var curb_beside := true
var tow := 0.0
var wake := 0.0
# For telemetry: the brake pedal, the acceleration along and across the car in m/s², and the
# aero's current front share and total relative to the design ride height.
var brake_pedal := 0.0
var long_accel := 0.0
var lateral_accel := 0.0
var last_velocity := Vector3.ZERO
var aero_front := DOWNFORCE_FRONT_SHARE
var aero_scale := 1.0
var shifts := 0
var last_shift_up := true
var rain_flash := 0.0
var rear_lamp: MeshInstance3D
var lamp_on := StandardMaterial3D.new()
var lamp_off := StandardMaterial3D.new()

func setup(paint: Color, sounds: Dictionary) -> void:
	mass = MASS_KG
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	# 45% of the weight on the front axle.
	center_of_mass = Vector3(0,0.20,-0.12)
	continuous_cd = true
	can_sleep = false
	# Tyres and air provide all resistance; Godot's default damping would add hidden drag.
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.0
	var chassis := CollisionShape3D.new()
	var collider := BoxShape3D.new()
	collider.size = Vector3(1.87,0.42,4.2)
	chassis.shape = collider
	chassis.position.y = 0.47
	add_child(chassis)
	var body := paint_material
	body.albedo_color = paint
	body.metallic = 0.27
	body.roughness = 0.38
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color("#1c2228")
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("#222326")
	shell.mesh = Body.get_mesh()
	shell.set_surface_override_material(Body.PAINT_SURFACE,body)
	add_child(shell)
	lamp_on.albedo_color = Color("#ff472f")
	lamp_on.emission_enabled = true
	lamp_on.emission = Color("#fa3928")
	lamp_off.albedo_color = Color("#66302a")
	rear_lamp = part(Vector3(0.28,0.19,0.08),Vector3(0,0.53,-1.88),lamp_off)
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
	var stripe := TorusMesh.new()
	stripe.inner_radius = WHEEL_RADIUS*0.79
	stripe.outer_radius = WHEEL_RADIUS*0.87
	stripe.rings = 16
	stripe.ring_segments = 4
	sidewall.albedo_color = Tyres.COLOURS[compound]
	stripe.material = sidewall
	for mount in MOUNTS:
		var holder := Node3D.new()
		holder.position = mount-Vector3(0,SPRING_LENGTH,0)
		add_child(holder)
		var spinner := Node3D.new()
		holder.add_child(spinner)
		var visible_tire := MeshInstance3D.new()
		visible_tire.mesh = tire
		visible_tire.rotation.z = PI/2.0
		spinner.add_child(visible_tire)
		var rim := MeshInstance3D.new()
		rim.mesh = hub
		rim.position.x = signf(mount.x)*0.163
		rim.rotation.z = PI/2.0
		spinner.add_child(rim)
		var marking := MeshInstance3D.new()
		marking.mesh = stripe
		marking.position.x = signf(mount.x)*0.161
		marking.rotation.z = PI/2.0
		marking.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spinner.add_child(marking)
		wheel_nodes.append(holder)
		spin_nodes.append(spinner)
	for voice in [engine_voice,engine_off_voice,shift_voice,pop_voice,tire_voice,impact_voice,exhaust_voice,curb_voice]:
		add_child(voice)
		voice.max_distance = 65
		voice.unit_size = 6
	tire_voice.max_db = -16
	curb_voice.max_db = -14
	if player_audio:
		# The camera moves between the nose and chase positions. Keep the driver's motor centred.
		for voice in [engine_voice,engine_off_voice,exhaust_voice,shift_voice,pop_voice]:
			voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
			voice.attenuation_filter_db = 0
			voice.panning_strength = 0
	else:
		for voice in [engine_voice,engine_off_voice,exhaust_voice,shift_voice,pop_voice]:
			voice.max_db = -14
	exhaust_voice.stream = sounds.exhaust
	exhaust_voice.volume_db = -80
	curb_voice.stream = sounds.curb
	curb_voice.volume_db = -80
	engine_voice.stream = sounds.engine
	engine_voice.volume_db = -15
	engine_off_voice.stream = sounds.engine_off
	engine_off_voice.volume_db = -80
	shift_voice.stream = sounds.shift
	pop_voice.stream = sounds.pop
	tire_voice.stream = sounds.tires
	tire_voice.volume_db = -70
	impact_voice.stream = sounds.impact
	contact_monitor = true
	max_contacts_reported = 3
	body_entered.connect(on_contact)

func on_contact(body: Node) -> void:
	if body is RigidBody3D:
		car_contacts += 1
		touched.emit(body)
	var relative := linear_velocity
	if body is RigidBody3D: relative -= body.linear_velocity
	struck.emit(body,relative.length())
	impact = maxf(impact,clampf((relative.length()-2.0)/25.0,0.15,1.0))
	if speed>3.5 and not impact_voice.playing and effects_gain>0:
		impact_voice.volume_db = linear_to_db(effects_gain*clampf(speed/38,0.09,0.7))
		impact_voice.pitch_scale = 0.95
		impact_voice.play()

func set_team(team: int) -> void:
	shell.mesh = Body.get_mesh(team)
	paint_material.albedo_color = Color(Body.Teams.BASE[team])

# Sets the car rolling straight ahead at a speed, in the gear that suits it.
func launch_at(value: float) -> void:
	linear_velocity = global_transform.basis.z*value
	last_velocity = linear_velocity
	speed = value
	for i in range(4): spin[i] = value/WHEEL_RADIUS
	var wheel_rpm := value/WHEEL_RADIUS*60.0/TAU
	gear = 1
	while gear<GEAR_RATIOS.size() and wheel_rpm*GEAR_RATIOS[gear-1]>UPSHIFT_RPM-300:
		gear += 1
	rpm = maxf(IDLE_RPM,wheel_rpm*GEAR_RATIOS[gear-1])

# Sets the fuel load and the burn and wear rates for a session, on new tyres.
func prepare(fuel_kg: float, burn: float, wear_rate: float, starting_compound := Tyres.SOFT) -> void:
	fuel = fuel_kg
	burn_per_metre = burn
	wear_per_metre = wear_rate
	fit_new_tyres(starting_compound)
	mass = MASS_KG+fuel

# Share of grip a tyre with this much wear has lost.
static func wear_loss(amount: float) -> float:
	var cliff := clampf((amount-CLIFF_WEAR)/(1.0-CLIFF_WEAR),0.0,1.0)
	return WEAR_GRIP_LOSS*amount+CLIFF_GRIP_LOSS*cliff*cliff

# Share of new-tyre grip left, averaged over the four tyres.
func tyre_grip() -> float:
	return Tyres.GRIP[compound]*(1.0-(wear_loss(wear[0])+wear_loss(wear[1])+wear_loss(wear[2])+wear_loss(wear[3]))*0.25)

# Average wear of the four tyres, 0 new to 1 fully worn.
func average_wear() -> float:
	return (wear[0]+wear[1]+wear[2]+wear[3])*0.25

func fit_new_tyres(new_compound: int) -> void:
	compound = new_compound
	sidewall.albedo_color = Tyres.COLOURS[compound]
	wear.fill(0.0)

# How much slower than the speed plan this car can corner: worn tyres grip less, and fuel
# adds weight that the tyres carry but the downforce does not help with.
func condition_pace() -> float:
	return sqrt(tyre_grip())*(1.0-0.5*fuel/MASS_KG)

func part(size: Vector3, at: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	shape.material = mat
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = at
	add_child(node)
	return node

# up is the road surface's upward direction, so a car set down on a banked bend sits level with it.
func place(at: Vector3, ahead: Vector3, station: float, offset: float, up := Vector3.UP) -> void:
	transform = Transform3D(Basis.looking_at(ahead,up,true),at+up*0.01)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	s = station
	lane = offset
	home_lane = offset
	speed = 0.0
	gear = 1
	rpm = IDLE_RPM
	wheel_angle = 0.0
	delivered_load = 0.0
	gas = 0
	slipped = 0
	front_scrub = 0.0
	body_slip = 0
	shift_timer = 0
	traction_cut = 1.0
	impact = 0
	tow = 0.0
	wake = 0.0
	brake_pedal = 0.0
	long_accel = 0.0
	lateral_accel = 0.0
	last_velocity = Vector3.ZERO
	aero_front = DOWNFORCE_FRONT_SHARE
	aero_scale = 1.0
	for i in range(4):
		spin[i] = 0
		spring[i] = SPRING_LENGTH
		slip_ratios[i] = 0
		loads[i] = 0
		wheel_grounded[i] = false
		wheel_slide[i] = 0
		wheel_surface[i] = 0

static func engine_torque(engine_rpm: float) -> float:
	if engine_rpm<=TORQUE_CURVE[0].x: return TORQUE_CURVE[0].y
	for i in range(1,TORQUE_CURVE.size()):
		if engine_rpm<=TORQUE_CURVE[i].x:
			var a := TORQUE_CURVE[i-1]
			var b := TORQUE_CURVE[i]
			return lerpf(a.y,b.y,(engine_rpm-a.x)/(b.x-a.x))
	return 0.0

# Shares of drag (x) and downforce (y) a car loses with another car ahead metres in front of
# it and side metres to one side.
static func air_shares(ahead: float, side: float) -> Vector2:
	if ahead<=0.0 or side>=AIR_EDGE: return Vector2.ZERO
	var across := clampf((AIR_EDGE-side)/(AIR_EDGE-AIR_WIDTH),0.0,1.0)
	var drag := TOW_DRAG*clampf((TOW_RANGE-ahead)/(TOW_RANGE-AIR_NEAR),0.0,1.0)
	var down := WAKE_DOWNFORCE*clampf((WAKE_RANGE-ahead)/(WAKE_RANGE-AIR_NEAR),0.0,1.0)
	return Vector2(drag,down)*across

static func tyre_force(slip_ratio: float, slip_tan: float, peak: float) -> Vector3:
	# x: force along the wheel, y: force to the wheel's left, z: combined slip where 1 is peak grip.
	var sx := slip_ratio/PEAK_SLIP_RATIO
	var sy := slip_tan/tan(PEAK_SLIP_ANGLE)
	var combined := sqrt(sx*sx+sy*sy)
	if combined<0.000001: return Vector3.ZERO
	var share := combined*(2.0-combined)
	if combined>1.0:
		share = SLIDING_GRIP+(1.0-SLIDING_GRIP)*exp(-(combined-1.0)*2.0)
	var total := peak*share
	return Vector3(total*sx/combined,-total*sy/combined,combined)

# Horizontal cornering acceleration the tyres allow at the current speed, in m/s². On a banked
# road (the wheels' average contact normal leans) the slope carries part of the turn and adds
# load. The aids use it as a ceiling, so it assumes the bend turns toward the low side.
func cornering_accel() -> float:
	var friction := GRIP*Tyres.GRIP[compound]*weather_grip
	var aero := friction*DOWNFORCE*air_density*(1.0-wake)*speed*speed/MASS_KG
	var normal := Vector3.ZERO
	for i in range(4):
		if wheel_grounded[i]: normal += wheel_normal[i]
	# Only the sideways lean counts; a climb or a descent tilts the normal along the car.
	var lean := 0.0
	var across := Vector3(global_transform.basis.x.x,0,global_transform.basis.x.z)
	if normal.length_squared()>0.01 and across.length_squared()>0.01:
		normal = normal.normalized()
		lean = atan2(absf(normal.dot(across.normalized())),normal.y)
	# A curb's bevel leans the wheels about 4 degrees; anything under about 6 counts as flat.
	if lean<0.1: return friction*GRAVITY+aero
	return (friction*GRAVITY*cos(lean)+GRAVITY*sin(lean)+aero)/maxf(cos(lean)-friction*sin(lean),0.5)

func steer_limit() -> float:
	if aids.steering:
		# Full lock asks the front tyres for just over their peak grip at this speed.
		var grip_accel := cornering_accel()*0.92
		return minf(0.45,PEAK_SLIP_ANGLE+WHEELBASE*grip_accel/maxf(speed*speed,1.0))
	return lerpf(0.45,0.10,clampf(speed/70.0,0,1))

func drive(turn_right: float, throttle: float, pedal: float, dt: float) -> void:
	var frame := global_transform.basis
	var forward := frame.z
	var left := frame.x
	var up := frame.y
	var velocity := linear_velocity
	var forward_speed := velocity.dot(forward)
	speed = maxf(0,forward_speed)
	impact = move_toward(impact,0.0,dt*4.0)
	body_slip = 0.0
	if forward_speed>3.0:
		body_slip = atan2(velocity.dot(left),forward_speed)
	if dt>0.0:
		var change := (velocity-last_velocity)/dt
		long_accel = clampf(change.dot(forward),-80.0,80.0)
		lateral_accel = clampf(change.dot(left),-80.0,80.0)
	last_velocity = velocity
	gas = throttle
	brake_pedal = pedal
	var target := -turn_right*steer_limit()
	if aids.stability and absf(body_slip)>0.06:
		# Steer toward the direction of travel once the car slides beyond about 3.4 degrees.
		target += (body_slip-signf(body_slip)*0.06)*0.9
	wheel_angle = move_toward(wheel_angle,clampf(target,-0.5,0.5),dt*2.4)
	shift(dt)
	var command := throttle
	if aids.stability and absf(body_slip)>0.10:
		command *= clampf(1.0-(absf(body_slip)-0.10)*6.0,0.0,1.0)
	# The stability aid compares the yaw rate with the rate the steering asks for, capped by
	# grip, and brakes the outside front wheel when the car rotates faster than that.
	var corrective := PackedFloat32Array([0,0,0,0])
	if aids.stability and speed>5.0:
		var yaw := angular_velocity.dot(up)
		var grip_accel := cornering_accel()
		var wanted := clampf(speed*wheel_angle/WHEELBASE,-grip_accel/speed,grip_accel/speed)
		var excess := 0.0
		if yaw>0: excess = yaw-maxf(wanted,0.0)
		else: excess = -yaw+minf(wanted,0.0)
		if excess>0.05:
			var torque := minf(STABILITY_BRAKE,(excess-0.05)*STABILITY_GAIN)
			# Yawing left (positive) is slowed by the right front wheel, and the reverse.
			corrective[1 if yaw>0 else 0] = torque
			command *= clampf(1.0-(excess-0.05)*3.0,0.0,1.0)
	var space := get_world_3d().direct_space_state
	var centre := global_transform*center_of_mass
	var grounded := [false,false,false,false]
	var contacts := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
	var normals := PackedVector3Array([up,up,up,up])
	var lengths := PackedFloat32Array([SPRING_LENGTH,SPRING_LENGTH,SPRING_LENGTH,SPRING_LENGTH])
	for i in range(4):
		var mount := global_transform*MOUNTS[i]
		var query := PhysicsRayQueryParameters3D.create(mount,mount-up*(SPRING_LENGTH+WHEEL_RADIUS),1,[get_rid()])
		var hit := space.intersect_ray(query)
		if hit.is_empty(): continue
		grounded[i] = true
		contacts[i] = hit.position
		normals[i] = hit.normal
		lengths[i] = maxf(0.0,mount.distance_to(hit.position)-WHEEL_RADIUS)
	# Spring, damper, bump stop and anti-roll bar loads.
	for i in range(4):
		loads[i] = 0.0
		if not grounded[i]: continue
		var rate := FRONT_SPRING if i<2 else REAR_SPRING
		var closing := (spring[i]-lengths[i])/dt
		var force := rate*(SPRING_LENGTH-lengths[i])+closing*(BUMP_DAMPING if closing>0 else REBOUND_DAMPING)
		if lengths[i]<BUMP_STOP_LENGTH: force += BUMP_STOP_RATE*(BUMP_STOP_LENGTH-lengths[i])
		loads[i] = force
	for axle in [0,2]:
		if grounded[axle] and grounded[axle+1]:
			var roll := (lengths[axle]-lengths[axle+1])*(FRONT_ANTI_ROLL if axle==0 else REAR_ANTI_ROLL)
			loads[axle] -= roll
			loads[axle+1] += roll
	for i in range(4):
		spring[i] = lengths[i]
		loads[i] = maxf(0.0,loads[i])
		if grounded[i]: apply_force(up*loads[i],global_transform*MOUNTS[i]-global_position)
	# Air. Each axle's ride height is compared with where its springs settle on a straight at
	# this speed, under its share of the weight and of the downforce.
	var downforce := DOWNFORCE*air_density*(1.0-wake)*forward_speed*forward_speed
	var heights := Vector2.ZERO
	for axle in [0,1]:
		var settled := SPRING_LENGTH
		if axle==0: settled -= (mass*GRAVITY*FRONT_WEIGHT+downforce*DOWNFORCE_FRONT_SHARE)*0.5/FRONT_SPRING
		else: settled -= (mass*GRAVITY*(1.0-FRONT_WEIGHT)+downforce*(1.0-DOWNFORCE_FRONT_SHARE))*0.5/REAR_SPRING
		var wheels := 0
		var total := 0.0
		for i in [axle*2,axle*2+1]:
			if grounded[i]:
				wheels += 1
				total += lengths[i]
		heights[axle] = total/wheels-settled if wheels>0 else 0.0
	aero_scale = clampf(1.0-RIDE_GAIN*(heights.x+heights.y)*0.5,1.0-RIDE_LIMIT,1.0+RIDE_LIMIT)
	aero_front = DOWNFORCE_FRONT_SHARE+clampf(PITCH_SHIFT*(heights.y-heights.x),-PITCH_LIMIT,PITCH_LIMIT)
	downforce *= aero_scale
	apply_force(-up*downforce*aero_front,frame*Vector3(0,0.3,1.28))
	apply_force(-up*downforce*(1.0-aero_front),frame*Vector3(0,0.3,-1.30))
	apply_central_force(-velocity*(DRAG_LINEAR+velocity.length()*DRAG_SQUARE*air_density*(1.0-tow)))
	# Tyres. Wheel spin is integrated in substeps; body forces are their average.
	var axis_forward := PackedVector3Array([forward,forward,forward,forward])
	var axis_left := PackedVector3Array([left,left,left,left])
	var long_speed := PackedFloat32Array([0,0,0,0])
	var side_speed := PackedFloat32Array([0,0,0,0])
	var peak := PackedFloat32Array([0,0,0,0])
	var resist := PackedFloat32Array([0,0,0,0])
	for i in range(4):
		if not grounded[i]: continue
		var heading := forward.rotated(up,wheel_angle) if i<2 else forward
		var n := normals[i]
		var wf := (heading-n*heading.dot(n)).normalized()
		var wl := n.cross(wf)
		axis_forward[i] = wf
		axis_left[i] = wl
		var point_velocity := velocity+angular_velocity.cross(contacts[i]-centre)
		long_speed[i] = point_velocity.dot(wf)
		side_speed[i] = point_velocity.dot(wl)
		# The wheel's distance from the centreline is measured across the road, so it stays
		# right when the car is sliding sideways.
		var across_road := road_right if road_right!=Vector3.ZERO else -left
		var signed_lane := lane+(contacts[i]-global_position).dot(across_road)
		var wheel_lane := absf(signed_lane)
		var surface := 1.0
		resist[i] = ROLLING_RESISTANCE*loads[i]
		wheel_surface[i] = 0
		if signed_lane>CURB_START and signed_lane<paved_right:
			pass
		elif wheel_lane>ROAD_EDGE or (wheel_lane>CURB_START and not curb_beside):
			# Where no curb lines the road, the grass starts at the road's edge.
			surface = GRASS_GRIP
			resist[i] += GRASS_DRAG*loads[i]
			wheel_surface[i] = 2
		elif wheel_lane>CURB_START:
			surface = CURB_GRIP
			wheel_surface[i] = 1
		var sensitivity := clampf(1.0-LOAD_SENSITIVITY*(loads[i]/NOMINAL_LOAD-1.0),0.6,1.2)
		peak[i] = GRIP*Tyres.GRIP[compound]*surface*sensitivity*loads[i]*(REAR_GRIP_BIAS if i>=2 else 1.0)*(1.0-wear_loss(wear[i]))*weather_grip
	var ratio := GEAR_RATIOS[gear-1]
	var sum_long := PackedFloat32Array([0,0,0,0])
	var sum_side := PackedFloat32Array([0,0,0,0])
	var most_slip := 0.0
	var h := dt/SUBSTEPS
	var dry := burn_per_metre>0 and fuel<=0.0
	for step in range(SUBSTEPS):
		var wheel_rpm := (spin[2]+spin[3])*0.5*60.0/TAU
		rpm = maxf(IDLE_RPM,wheel_rpm*ratio)
		delivered_load = 0.0 if shift_timer>0 or dry else command*traction_cut
		var torque := delivered_load*engine_torque(rpm)
		if wheel_rpm*ratio>IDLE_RPM: torque -= (1.0-command)*(30.0+rpm*0.004)
		var axle_torque := torque*ratio*DRIVELINE_EFFICIENCY
		var lock := clampf(DIFF_LOCKING*(spin[2]-spin[3])*0.5,-absf(axle_torque)*0.4-60.0,absf(axle_torque)*0.4+60.0)
		for i in range(4):
			var inertia := WHEEL_INERTIA
			var drive_torque := 0.0
			if i>=2:
				inertia += ENGINE_INERTIA*ratio*ratio*0.5
				drive_torque = axle_torque*0.5+(-lock if i==2 else lock)
			var brake := pedal*BRAKE_TORQUE*(BRAKE_FRONT_SHARE if i<2 else 1.0-BRAKE_FRONT_SHARE)*0.5+corrective[i]
			if aids.abs and slip_ratios[i]<-PEAK_SLIP_RATIO*1.3: brake *= 0.35
			if not grounded[i]:
				spin[i] = move_toward(spin[i]+h*drive_torque/inertia,0.0,h*(brake+5.0)/inertia)
				slip_ratios[i] = (spin[i]*WHEEL_RADIUS-forward_speed)/maxf(absf(forward_speed),SLIP_REFERENCE_SPEED)
				continue
			var reference := maxf(absf(long_speed[i]),SLIP_REFERENCE_SPEED)
			var force := tyre_force((spin[i]*WHEEL_RADIUS-long_speed[i])/reference,side_speed[i]/reference,peak[i])
			# Implicit step: the tyre's restoring torque is treated as stiff so the wheel never oscillates.
			var stiffness := WHEEL_RADIUS*WHEEL_RADIUS*peak[i]*2.0/(PEAK_SLIP_RATIO*reference)
			var effective := inertia+h*stiffness
			var rolling := resist[i]*WHEEL_RADIUS*signf(spin[i])
			var free_spin := spin[i]+h*(drive_torque-force.x*WHEEL_RADIUS-rolling)/effective
			spin[i] = move_toward(free_spin,0.0,h*brake/effective)
			slip_ratios[i] = (spin[i]*WHEEL_RADIUS-long_speed[i])/reference
			force = tyre_force(slip_ratios[i],side_speed[i]/reference,peak[i])
			sum_long[i] += force.x
			sum_side[i] += force.y
			most_slip = maxf(most_slip,force.z)
			if step==SUBSTEPS-1: wheel_slide[i] = force.z
		# Traction control trims engine torque within the substep where the rear wheels pass peak slip.
		var rear_slip := maxf(slip_ratios[2],slip_ratios[3])
		var allowed := 1.0
		if aids.traction and rear_slip>PEAK_SLIP_RATIO*1.1:
			allowed = clampf(1.0-(rear_slip-PEAK_SLIP_RATIO*1.1)*8.0,0.05,1.0)
		traction_cut = allowed if allowed<traction_cut else move_toward(traction_cut,1.0,h*2.5)
	# Apply the averaged tyre forces. At very low speed each force is limited to what
	# stops that corner of the car within one tick, so a parked car does not creep or jitter.
	var corner_mass := MASS_KG*0.25
	var scrub := 0.0
	for i in range(4):
		if not grounded[i]: continue
		if i<2 and wheel_surface[i]!=2:
			var lateral := absf(side_speed[i])/maxf(absf(long_speed[i]),SLIP_REFERENCE_SPEED)
			scrub = maxf(scrub,smoothstep(0.55,1.14,lateral/tan(PEAK_SLIP_ANGLE)))
		var along := sum_long[i]/SUBSTEPS
		var across := sum_side[i]/SUBSTEPS
		across = clampf(across,-corner_mass*absf(side_speed[i])/dt,corner_mass*absf(side_speed[i])/dt)
		# Only a braked or rolling wheel (turning slower than the ground) is limited; a driven one is not.
		if along*long_speed[i]<0 and absf(spin[i]*WHEEL_RADIUS)<=absf(long_speed[i]):
			along = clampf(along,-corner_mass*absf(long_speed[i])/dt,corner_mass*absf(long_speed[i])/dt)
		apply_force(axis_forward[i]*along+axis_left[i]*across,contacts[i]-global_position)
	front_scrub = move_toward(front_scrub,scrub,dt*(13.0 if scrub>front_scrub else 6.0))
	slipped = clampf((most_slip-0.9)*2.0,0,1)
	for i in range(4):
		wheel_grounded[i] = grounded[i]
		wheel_contact[i] = contacts[i]
		wheel_normal[i] = normals[i]
		if not grounded[i]: wheel_slide[i] = 0
	# Fuel burns with distance and throttle. Tyres wear with distance, much faster when sliding.
	var travelled := velocity.length()*dt
	if burn_per_metre>0:
		fuel = maxf(0.0,fuel-travelled*burn_per_metre*(0.35+0.65*throttle))
		if absf(mass-(MASS_KG+fuel))>0.2: mass = MASS_KG+fuel
	if wear_per_metre>0:
		for i in range(4):
			if grounded[i]:
				var slide := minf(wheel_slide[i],3.0)
				wear[i] = minf(1.0,wear[i]+travelled*wear_per_metre*Tyres.WEAR[compound]*(0.5+0.5*slide*slide))
	for i in range(4):
		var length := lengths[i] if grounded[i] else SPRING_LENGTH
		wheel_nodes[i].position = MOUNTS[i]-Vector3(0,length,0)
		if i<2: wheel_nodes[i].rotation.y = wheel_angle
		turned[i] = fposmod(turned[i]+spin[i]*dt,TAU)
		spin_nodes[i].rotation.x = turned[i]
	rain_flash = fmod(rain_flash+dt,0.46)
	rear_lamp.material_override = lamp_on if pedal>0.15 or (weather_grip<1.0 and rain_flash<0.29) else lamp_off

func shift(dt: float) -> void:
	shift_timer = maxf(0,shift_timer-dt)
	var wheel_rpm := (spin[2]+spin[3])*0.5*60.0/TAU
	if gear<GEAR_RATIOS.size() and wheel_rpm*GEAR_RATIOS[gear-1]>UPSHIFT_RPM:
		gear += 1
		shift_timer = SHIFT_TIME
		shifts += 1
		last_shift_up = true
	elif gear>1 and wheel_rpm*GEAR_RATIOS[gear-1]<DOWNSHIFT_RPM and wheel_rpm*GEAR_RATIOS[gear-2]<UPSHIFT_RPM-400:
		gear -= 1
		shift_timer = SHIFT_TIME*0.5
		shifts += 1
		last_shift_up = false

func set_tunnel_echo(amount: float) -> void:
	if amount <= 0.0:
		if tunnel_delay != null: clear_tunnel_echo()
		return
	if tunnel_delay == null:
		tunnel_bus = StringName("TunnelEngine%d" % get_instance_id())
		AudioServer.add_bus()
		var index := AudioServer.bus_count-1
		AudioServer.set_bus_name(index,tunnel_bus)
		tunnel_delay = AudioEffectDelay.new()
		tunnel_delay.tap1_delay_ms = 58
		tunnel_delay.tap2_delay_ms = 107
		tunnel_delay.tap1_pan = -0.25
		tunnel_delay.tap2_pan = 0.30
		AudioServer.add_bus_effect(index,tunnel_delay)
		for voice in [engine_voice,engine_off_voice,exhaust_voice,shift_voice,pop_voice]:
			voice.bus = tunnel_bus
	tunnel_delay.tap1_level_db = linear_to_db(maxf(0.0001,0.26*amount))
	tunnel_delay.tap2_level_db = linear_to_db(maxf(0.0001,0.13*amount))

func clear_tunnel_echo() -> void:
	for voice in [engine_voice,engine_off_voice,exhaust_voice,shift_voice,pop_voice]:
		voice.bus = &"Master"
	var index := AudioServer.get_bus_index(tunnel_bus)
	if index > 0: AudioServer.remove_bus(index)
	tunnel_delay = null

func _exit_tree() -> void:
	if tunnel_delay != null: clear_tunnel_echo()

func stop_audio() -> void:
	for voice in [engine_voice,engine_off_voice,shift_voice,pop_voice,tire_voice,impact_voice,exhaust_voice,curb_voice]:
		voice.stop()
	set_tunnel_echo(0.0)
	heard_shifts = shifts
	held_gas = 0.0
	load_mix = 0.0

func update_audio(curbed_section := false, dt := 0.016667, nose_view := false) -> void:
	if not engine_voice.playing:
		engine_voice.play()
		engine_off_voice.play()
		exhaust_voice.play()
		tire_voice.play()
	var pitch := clampf(rpm/Sound.ENGINE_NOTE_RPM,0.85,3.4)
	engine_voice.pitch_scale = pitch
	engine_off_voice.pitch_scale = pitch
	exhaust_voice.pitch_scale = pitch
	load_mix = move_toward(load_mix,delivered_load,dt*(45.0 if shift_timer>0 else 14.0))
	var level := linear_to_db(maxf(engine_gain,0.00001))
	var revs := clampf((rpm-IDLE_RPM)/(LIMITER_RPM-IDLE_RPM),0,1)
	var perspective := (0.0 if nose_view else 1.5) if player_audio else -12.0
	level += perspective
	engine_voice.volume_db = -7.0+revs*2.0+level+linear_to_db(maxf(load_mix,0.00001))
	engine_off_voice.volume_db = -8.0+revs*2.0+level+linear_to_db(maxf(1.0-load_mix,0.00001))
	var resonance := smoothstep(6800.0,UPSHIFT_RPM,rpm)*load_mix
	var exhaust_focus := (-4.0 if nose_view else 1.5) if player_audio else 0.0
	exhaust_voice.volume_db = -13.0+exhaust_focus+level+linear_to_db(maxf(resonance,0.00001))
	if shifts!=heard_shifts:
		heard_shifts = shifts
		if engine_gain>0:
			shift_voice.pitch_scale = 1.0 if last_shift_up else 0.85
			shift_voice.volume_db = level+(3.0 if player_audio else 0.0)-(9.0 if last_shift_up else 13.0)
			shift_voice.play()
			shift_sounds += 1
	# Lifting sharply at high revs pops the exhaust.
	if held_gas>0.7 and gas<0.2 and rpm>6000 and not pop_voice.playing and engine_gain>0:
		pop_voice.pitch_scale = randf_range(0.9,1.15)
		pop_voice.volume_db = level-10.0
		pop_voice.play()
		pop_sounds += 1
	held_gas = gas if gas>held_gas else move_toward(held_gas,gas,dt*2.5)
	var tyre_mix := slipped*0.16
	if player_audio:
		tyre_mix = maxf(tyre_mix,front_scrub*(0.24 if nose_view else 0.14))
		tire_voice.pitch_scale = 0.84+front_scrub*0.34
	tire_voice.volume_db = linear_to_db(maxf(0.00001,tyre_mix*clampf(speed/14.0,0,1)*effects_gain))
	var wheels := 0
	if curbed_section and speed>3.0 and effects_gain>0:
		for i in range(4):
			if wheel_grounded[i] and wheel_surface[i]==1: wheels += 1
	if wheels==0:
		if curb_voice.playing: curb_voice.stop()
		return
	curb_voice.pitch_scale = speed/40.0
	var strength := (0.08+0.04*wheels)*smoothstep(3.0,32.0,speed)
	curb_voice.volume_db = linear_to_db(strength*effects_gain)
	if not curb_voice.playing: curb_voice.play()
