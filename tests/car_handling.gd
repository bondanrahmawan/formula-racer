extends SceneTree

# One car on flat ground: speed, braking, keyboard steering, curb, grass and rest checks.
# Inputs follow the keyboard path: steering builds toward full lock at 3.7 per second.
const Car := preload("res://src/car/car.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const DT := 1.0/60
var car: Car
var failures := 0
var keyboard := 0.0
var aids_on := {"steering":true,"traction":true,"abs":true,"stability":true}
var aids_off := {"steering":false,"traction":false,"abs":false,"stability":false}

func _initialize() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30000,1,30000)
	shape.shape = box
	shape.position = Vector3(0,-0.5,0)
	ground.add_child(shape)
	root.add_child(ground)
	build_curb()
	car = Car.new()
	car.setup(Color.RED,{"engine":Sound.engine_sample(true),"engine_off":Sound.engine_sample(false),"exhaust":Sound.exhaust_sample(),"curb":Sound.curb_sample(),"shift":Sound.shift_sample(),"pop":Sound.pop_sample(),"tires":Sound.tire_sample(),"impact":Sound.impact_sample()})
	root.add_child(car)
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func build_curb() -> void:
	# The circuit curb profile: a 4 cm ridge across 1.04 m, here along the -Z axis at x = 3 m.
	var faces := PackedVector3Array()
	for z in range(0,-1200,-4):
		var a := Vector3(3.0,0.001,z)
		var b := Vector3(3.52,0.04,z)
		var c := Vector3(4.04,0.001,z)
		var a2 := a+Vector3(0,0,-4)
		var b2 := b+Vector3(0,0,-4)
		var c2 := c+Vector3(0,0,-4)
		faces.append_array(PackedVector3Array([a,b,a2,b,b2,a2,b,c,b2,c,c2,b2]))
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(faces)
	var holder := CollisionShape3D.new()
	holder.shape = mesh
	var body := StaticBody3D.new()
	body.add_child(holder)
	root.add_child(body)

func reset(start_speed: float, heading := Vector3.FORWARD, at := Vector3.ZERO) -> void:
	car.place(at,heading,0,0)
	await physics_frame
	await physics_frame
	car.linear_velocity = car.global_transform.basis.z*start_speed
	for i in range(4): car.spin[i] = start_speed/Car.WHEEL_RADIUS
	# Start in the gear the automatic box would hold at this speed.
	var wheel_rpm := absf(start_speed)/Car.WHEEL_RADIUS*60.0/TAU
	while car.gear<Car.GEAR_RATIOS.size() and wheel_rpm*Car.GEAR_RATIOS[car.gear-1]>Car.UPSHIFT_RPM: car.gear += 1
	keyboard = 0.0

func tick(steer_key: float, throttle: float, pedal: float, lane := 0.0) -> void:
	# The race's keyboard filter: input builds toward the key at 3.7 per second.
	keyboard = move_toward(keyboard,steer_key,3.7*DT)
	car.lane = lane
	car.drive(keyboard,throttle,pedal,DT)
	await physics_frame

func hold(target: float) -> Vector2:
	return Vector2(clampf((target-car.speed)*0.5,0,1),clampf((car.speed-target)*0.3,0,1))

func run() -> void:
	car.aids = aids_on.duplicate()
	# Launch and top speed.
	await reset(0)
	var t := 0.0
	var to_100 := -1.0
	var launch_slip := 0.0
	var top_gear := 1
	while t<50.0:
		await tick(0,1,0)
		t += DT
		if t<2.0: launch_slip = maxf(launch_slip,maxf(car.slip_ratios[2],car.slip_ratios[3]))
		if to_100<0 and car.speed>=100/3.6: to_100 = t
		top_gear = maxi(top_gear,car.gear)
	var top := car.speed
	print("0-100 km/h ",snappedf(to_100,0.01)," s   top speed ",snappedf(top*3.6,0.1)," km/h   top gear ",top_gear,"   launch rear slip ratio ",snappedf(launch_slip,0.01))
	check(top>66 and top<76,"top speed between 238 and 274 km/h")
	check(top_gear==Car.GEAR_RATIOS.size(),"automatic gearbox reaches top gear")
	check(to_100>0 and to_100<4.5,"0-100 km/h in under 4.5 s")
	check(launch_slip<0.35,"traction control limits launch wheelspin")
	# Braking from top speed with anti-lock brakes.
	t = 0.0
	var start := car.speed
	var lowest_slip := 0.0
	var brake_drift := 0.0
	while car.speed>1.0 and t<10.0:
		await tick(0,0,1)
		t += DT
		if t>0.15:
			for i in range(4): lowest_slip = minf(lowest_slip,car.slip_ratios[i])
		brake_drift = maxf(brake_drift,absf(car.body_slip))
	var decel := (start-1.0)/t
	print("braking ",snappedf(start*3.6,1)," km/h to 4 km/h in ",snappedf(t,0.01)," s, mean ",snappedf(decel,0.1)," m/s2, lowest slip ratio ",snappedf(lowest_slip,0.02))
	check(decel>12.0,"brakes average more than 12 m/s2 from top speed")
	check(lowest_slip>-0.35,"anti-lock brakes keep the wheels turning")
	check(brake_drift<0.05,"straight-line braking stays straight")
	# A parked car neither creeps nor jitters.
	await reset(0)
	for i in range(30): await tick(0,0,0)
	var parked := car.global_position
	for i in range(300): await tick(0,0,0)
	var creep := parked.distance_to(car.global_position)
	print("parked drift over 5 s ",snappedf(creep*1000,0.1)," mm")
	check(creep<0.02,"a parked car moves less than 2 cm in 5 s")
	# Full keyboard lock at speed must not spin the car.
	for target in [20.0,40.0,60.0]:
		var result: Vector3 = await step_steer(target)
		print("full lock at ",target," m/s: peak lateral ",snappedf(result.x,0.1)," m/s2, largest body slip ",snappedf(rad_to_deg(result.y),0.1)," deg, heading turned ",snappedf(rad_to_deg(result.z),1)," deg")
		check(result.y<0.15,"full keyboard lock at %d m/s does not spin" % target)
		check(result.x>12.0,"full keyboard lock at %d m/s corners at over 12 m/s2" % target)
	# Slalom: full left and full right lock, three times.
	await reset(40)
	var slalom := 0.0
	for i in range(60): await tick(0,hold(40).x,hold(40).y)
	for turn in range(6):
		for i in range(72):
			var pedals := hold(40)
			await tick(1.0 if turn%2==0 else -1.0,pedals.x,pedals.y)
			slalom = maxf(slalom,absf(car.body_slip))
	print("slalom at 40 m/s: largest body slip ",snappedf(rad_to_deg(slalom),0.1)," deg")
	check(slalom<0.15,"full-lock slalom at 40 m/s does not spin")
	# Riding across the curb ridge at 40 m/s, 6 degrees to the road.
	await reset(40,Vector3(sin(deg_to_rad(6)),0,-cos(deg_to_rad(6))))
	var curb_slip := 0.0
	var curb_rise := 0.0
	var base_height := car.global_position.y
	for i in range(150):
		var pedals := hold(40)
		await tick(0,pedals.x,pedals.y)
		curb_slip = maxf(curb_slip,absf(car.body_slip))
		curb_rise = maxf(curb_rise,car.global_position.y-base_height)
	print("curb crossing: largest body slip ",snappedf(rad_to_deg(curb_slip),0.1)," deg, body rise ",snappedf(curb_rise*100,0.1)," cm, final x ",snappedf(car.global_position.x,0.1)," m")
	check(car.global_position.x>5.0,"the car crosses the curb")
	check(curb_slip<0.06 and curb_rise<0.08,"crossing the curb leaves the car settled")
	# Grass: more drag, less grip, still no spin.
	await reset(30)
	for i in range(120): await tick(0,0,0)
	var road_coast := 30.0-car.speed
	await reset(30)
	for i in range(120): await tick(0,0,0,12.0)
	var grass_coast := 30.0-car.speed
	await reset(25)
	var grass_slip := 0.0
	var grass_lateral := 0.0
	var grass_window: Array[Vector3] = []
	for i in range(180):
		var pedals := hold(25)
		await tick(1.0,pedals.x,pedals.y,12.0)
		grass_slip = maxf(grass_slip,absf(car.body_slip))
		grass_lateral = maxf(grass_lateral,sideways(grass_window))
	print("coasting 2 s from 30 m/s loses ",snappedf(road_coast,0.01)," m/s on road, ",snappedf(grass_coast,0.01)," m/s on grass; grass full lock at 25 m/s: lateral ",snappedf(grass_lateral,0.1)," m/s2, body slip ",snappedf(rad_to_deg(grass_slip),0.1)," deg")
	check(grass_coast>road_coast+2.0,"grass costs over 2 m/s more speed than the road in 2 s")
	check(grass_slip<0.2,"full lock on grass does not spin")
	# Rolling backwards at 5 m/s, then braking.
	await reset(-5)
	t = 0.0
	while car.linear_velocity.length()>0.1 and t<4.0:
		await tick(0,0,1)
		t += DT
	print("rolling backwards: stopped in ",snappedf(t,0.01)," s")
	check(t<2.0 and car.global_transform.basis.y.y>0.95,"a car rolling backwards brakes to a stop upright")
	# Without aids, for comparison only.
	car.aids = aids_off.duplicate()
	var bare: Vector3 = await step_steer(40.0)
	print("aids off, full lock at 40 m/s: peak lateral ",snappedf(bare.x,0.1)," m/s2, largest body slip ",snappedf(rad_to_deg(bare.y),0.1)," deg (not checked)")
	quit(1 if failures else 0)

func step_steer(target: float) -> Vector3:
	await reset(target)
	for i in range(60):
		var pedals := hold(target)
		await tick(0,pedals.x,pedals.y)
	var start_heading := car.global_transform.basis.z
	var lateral := 0.0
	var worst := 0.0
	var window: Array[Vector3] = []
	for i in range(240):
		var pedals := hold(target)
		await tick(1.0,pedals.x,pedals.y)
		worst = maxf(worst,absf(car.body_slip))
		lateral = maxf(lateral,sideways(window))
	var turned := start_heading.signed_angle_to(car.global_transform.basis.z,Vector3.UP)
	return Vector3(lateral,worst,absf(turned))

func sideways(window: Array[Vector3]) -> float:
	# Sideways acceleration in m/s2: the velocity change across the car, averaged over 0.5 s.
	window.append(car.linear_velocity)
	if window.size()>31: window.pop_front()
	if window.size()<31: return 0.0
	return absf((window[30]-window[0]).dot(car.global_transform.basis.x))/0.5
