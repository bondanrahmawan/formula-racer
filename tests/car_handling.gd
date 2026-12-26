extends SceneTree

# One car on flat ground: speed, braking, keyboard steering, curb, grass and rest checks.
# Inputs follow the keyboard path: steering builds toward full lock at 3.7 per second.
const Car := preload("res://src/car/car.gd")
const Track := preload("res://src/tracks/track.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const DT := 1.0/60
var car: Car
var failures := 0
var keyboard := 0.0
# Slipstream and wake shares applied on every tick, as the race sets them.
var air_tow := 0.0
var air_wake := 0.0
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
	# Every run starts on tyres in the middle of their temperature window, so runs compare.
	car.set_tyre_temperature(Car.Tyres.window_centre(car.compound))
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
	car.tow = air_tow
	car.wake = air_wake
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
	# The rivals' speed plan (track.gd) uses measured limits; they must match this car.
	var planned_brake := 0.0
	var v := start
	while v>1.0:
		v -= (Track.CAR_BRAKING+Track.CAR_BRAKING_AERO*v*v+v*(Car.DRAG_LINEAR+Car.DRAG_SQUARE*v)/Car.MASS_KG)*0.001
		planned_brake += 0.001
	print("plan against car: top speed ",snappedf(Track.CAR_TOP_SPEED*3.6,0.1)," vs ",snappedf(top*3.6,0.1)," km/h; braking ",snappedf(planned_brake,0.01)," vs ",snappedf(t,0.01)," s")
	check(absf(top-Track.CAR_TOP_SPEED)<Track.CAR_TOP_SPEED*0.03,"the plan's top speed is within 3% of the car's")
	check(absf(t-planned_brake)<planned_brake*0.12,"the plan's braking from top speed takes within 12% of the car's time")
	# Full keyboard lock at speed must not spin the car.
	for target in [20.0,40.0,60.0]:
		var result: Vector3 = await step_steer(target)
		var planned_lateral: float = Track.CAR_LATERAL+Track.CAR_LATERAL_AERO*target*target
		print("  plan's cornering at ",target," m/s: ",snappedf(planned_lateral,0.1)," m/s2")
		check(absf(result.x-planned_lateral)<planned_lateral*0.10,"the plan's cornering at %d m/s is within 10%% of the car's" % target)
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
	# Thin air at 2240 m (80% of sea-level density): less drag, so a higher top speed, and less
	# downforce, so less grip in a fast bend. The turbo engine keeps its power.
	car.aids = aids_on.duplicate()
	var sea_level: Vector3 = await step_steer(60.0)
	var sea_top := await top_speed_from(55.0)
	car.air_density = 0.80
	var thin: Vector3 = await step_steer(60.0)
	var thin_top := await top_speed_from(55.0)
	car.air_density = 1.0
	print("air at 80%: top speed ",snappedf(sea_top*3.6,0.1)," -> ",snappedf(thin_top*3.6,0.1)," km/h, full lock at 60 m/s peak lateral ",snappedf(sea_level.x,0.1)," -> ",snappedf(thin.x,0.1)," m/s2")
	check(thin_top>sea_top+1.0,"thinner air raises the top speed")
	check(thin.x<sea_level.x-0.5,"thinner air lowers grip in a fast bend")
	# Slipstream and dirty air: full effect close behind and in line, none far back or to the side.
	check(Car.air_shares(4.0,0.0).is_equal_approx(Vector2(Car.TOW_DRAG,Car.WAKE_DOWNFORCE)),"right behind another car, the slipstream and wake are at full strength")
	check(Car.air_shares(Car.TOW_RANGE+10.0,0.0)==Vector2.ZERO and Car.air_shares(10.0,3.0)==Vector2.ZERO,"no slipstream far behind or to the side")
	check(Car.air_shares(30.0,0.0).x>0.0 and Car.air_shares(30.0,0.0).y==0.0,"at 30 m the slipstream remains and the wake has gone")
	air_tow = Car.TOW_DRAG
	var towed_top := await top_speed_from(55.0)
	air_tow = 0.0
	air_wake = Car.WAKE_DOWNFORCE
	var waked: Vector3 = await step_steer(60.0)
	air_wake = 0.0
	print("slipstream: top speed ",snappedf(sea_top*3.6,0.1)," -> ",snappedf(towed_top*3.6,0.1)," km/h; dirty air at 60 m/s: peak lateral ",snappedf(sea_level.x,0.1)," -> ",snappedf(waked.x,0.1)," m/s2")
	check(towed_top>sea_top+1.5,"a full slipstream raises the top speed")
	check(waked.x<sea_level.x-0.5,"dirty air lowers grip in a fast bend")
	var plan_60 := Track.CAR_LATERAL_AERO*3600.0
	var predicted_wake := 1.0-Track.CAR_WAKE_LOSS*Car.WAKE_DOWNFORCE*plan_60/(Track.CAR_LATERAL+plan_60)
	print("dirty air keeps ",snappedf(waked.x/sea_level.x*100,0.1),"% of the cornering grip at 60 m/s; the rivals' model says ",snappedf(predicted_wake*100,0.1),"%")
	check(absf(waked.x/sea_level.x-predicted_wake)<0.03,"the rivals' dirty-air model is within 3% of the car's")
	# Dirty air hits the front wing hardest, so the balance moves rearward.
	await reset(60.0)
	air_wake = Car.WAKE_DOWNFORCE
	for i in range(120): await tick(0,hold(60).x,hold(60).y)
	var waked_front := car.aero_front
	air_wake = 0.0
	print("aero front share in full dirty air at 60 m/s: ",snappedf(waked_front,0.001))
	check(waked_front<Car.DOWNFORCE_FRONT_SHARE-0.07,"dirty air moves the aero balance rearward")
	# Wind: drag and downforce follow the speed through the air. The car runs along -Z, so a
	# headwind blows toward +Z. The plan's top speed in wind (track.gd) must match the car's.
	var model := Track.new()
	for blow: float in [-5.0,5.0]:
		car.wind = Vector3(0,0,-blow)
		var windy_top := await top_speed_from(55.0)
		var windy_turn: Vector3 = await step_steer(60.0)
		car.wind = Vector3.ZERO
		var planned_top := sea_top*model.model_top_speed(blow)/model.model_top_speed(0.0)
		var label := "tailwind" if blow>0 else "headwind"
		print("5 m/s ",label,": top speed ",snappedf(windy_top*3.6,0.1)," km/h (plan ",snappedf(planned_top*3.6,0.1),"), full lock at 60 m/s peak lateral ",snappedf(windy_turn.x,0.1)," m/s2")
		check(absf(windy_top-planned_top)<planned_top*0.015,"in a 5 m/s %s the plan's top speed is within 1.5%% of the car's" % label)
		if blow<0:
			check(windy_top<sea_top-1.0 and windy_turn.x>sea_level.x+0.5,"a headwind lowers the top speed and adds grip in a fast bend")
		else:
			check(windy_top>sea_top+1.0 and windy_turn.x<sea_level.x-0.5,"a tailwind raises the top speed and costs grip in a fast bend")
	model.free()
	# Ride-height aero: on a straight the aero runs at its design ride heights; braking dives
	# the nose and moves the balance forward.
	await reset(60.0)
	for i in range(120): await tick(0,hold(60).x,hold(60).y)
	var cruise := Vector2(car.aero_front,car.aero_scale)
	var dive := 0.0
	for i in range(60):
		await tick(0,0,1)
		dive = maxf(dive,car.aero_front)
	print("aero at 60 m/s: front share ",snappedf(cruise.x,0.001),", total ",snappedf(cruise.y,0.001),"; braking moves the front share to ",snappedf(dive,0.001))
	check(absf(cruise.x-Car.DOWNFORCE_FRONT_SHARE)<0.03 and absf(cruise.y-1.0)<0.03,"on a straight the aero balance and total stay near their design values")
	check(dive>Car.DOWNFORCE_FRONT_SHARE+0.01,"braking moves the aero balance forward")
	# Surfaces: without a curb the grass starts at the road edge, and wheels are placed across
	# the road even when the car is sideways.
	await reset(0)
	car.curb_beside = true
	for i in range(3): await tick(0,0,0,8.3)
	var with_curb := car.wheel_surface.duplicate()
	car.curb_beside = false
	for i in range(3): await tick(0,0,0,8.3)
	var without_curb := car.wheel_surface.duplicate()
	car.curb_beside = true
	print("wheel surfaces 8.3 m right of the centreline: with a curb ",with_curb,", without ",without_curb)
	check(with_curb[1]==1 and without_curb[1]==2 and without_curb[0]==0,"the strip beyond the road edge is curb only where a curb is")
	# The road runs along -Z, so its right is +X; the car faces +X, across the road.
	await reset(0,Vector3.RIGHT)
	car.road_right = Vector3.RIGHT
	for i in range(3): await tick(0,0,0,7.7)
	var sideways_surfaces := car.wheel_surface.duplicate()
	car.road_right = Vector3.ZERO
	print("car across the road, centre 7.7 m right: wheel surfaces ",sideways_surfaces)
	check(sideways_surfaces[0]==1 and sideways_surfaces[1]==1 and sideways_surfaces[2]==0 and sideways_surfaces[3]==0,"a sideways car's front wheels reach the curb and its rear wheels stay on the road")
	await steering_aid_lock()
	await setups()
	quit(1 if failures else 0)

# The plan's braking time in seconds from a speed to 1 m/s, for a setup.
func planned_stop(from: float, setup: Dictionary) -> float:
	var seconds := 0.0
	var v := from
	while v>1.0:
		v -= (CarSetup.brake_keep(setup)*(Track.CAR_BRAKING+Track.CAR_BRAKING_AERO*v*v)+v*(Car.DRAG_LINEAR+Car.DRAG_SQUARE*CarSetup.drag(setup)*v)/Car.MASS_KG)*0.001
		seconds += 0.001
	return seconds

func stop_from(from: float) -> float:
	await reset(from)
	var t := 0.0
	while (t==0.0 or car.speed>1.0) and t<10.0:
		await tick(0,0,1)
		t += DT
	return t

# Setups (car_setup.gd) against the plan's scaled limits: the least and most wing, the brake
# balance furthest forward, and long gears in a slipstream.
func setups() -> void:
	car.aids = aids_on.duplicate()
	for wing in [1,CarSetup.WINGS]:
		var setup := CarSetup.make(wing)
		car.set_setup(setup)
		var top := await top_speed_from(55.0)
		var turn: Vector3 = await step_steer(60.0)
		var planned_top := minf(Track.CAR_TOP_SPEED*pow(CarSetup.drag(setup),-1.0/3.0),Track.GEARED_TOP_SPEED)
		var planned_turn := Track.CAR_LATERAL+Track.CAR_LATERAL_AERO*CarSetup.downforce(setup)*3600.0
		print("wing %d: top speed %.1f m/s (plan %.1f), full lock at 60 m/s %.1f m/s2 (plan %.1f)" % [wing,top,planned_top,turn.x,planned_turn])
		check(absf(top-planned_top)<planned_top*0.03,"wing %d: the plan's top speed is within 3%% of the car's" % wing)
		check(absf(turn.x-planned_turn)<planned_turn*0.10,"wing %d: the plan's cornering at 60 m/s is within 10%% of the car's" % wing)
	var forward := CarSetup.make(CarSetup.BASE_WING,CarSetup.STANDARD,CarSetup.BALANCES[-1])
	car.set_setup(forward)
	var forward_stop := await stop_from(68.0)
	var usual := CarSetup.make(CarSetup.BASE_WING,CarSetup.STANDARD,CarSetup.USUAL_BALANCE)
	car.set_setup(usual)
	var usual_stop := await stop_from(68.0)
	print("braking 68 m/s to 1: %d%% front %.2f s (plan %.2f), %d%% front %.2f s (plan %.2f)" % [roundi(CarSetup.BALANCES[-1]*100),forward_stop,planned_stop(68.0,forward),roundi(CarSetup.USUAL_BALANCE*100),usual_stop,planned_stop(68.0,usual)])
	check(forward_stop>usual_stop+0.1,"brakes far forward stop the car later")
	check(absf(forward_stop-planned_stop(68.0,forward))<planned_stop(68.0,forward)*0.12 and absf(usual_stop-planned_stop(68.0,usual))<planned_stop(68.0,usual)*0.12,"the plan's braking for a brake balance is within 12% of the car's")
	air_tow = Car.TOW_DRAG
	car.set_setup(CarSetup.base())
	var standard_tow := await top_speed_from(60.0)
	car.set_setup(CarSetup.make(CarSetup.BASE_WING,CarSetup.LONG))
	var long_tow := await top_speed_from(60.0)
	air_tow = 0.0
	print("in a full slipstream: standard gears %.1f m/s, long gears %.1f m/s (limit %.1f)" % [standard_tow,long_tow,Track.GEARED_TOP_SPEED/CarSetup.GEARING_SCALE[CarSetup.LONG]])
	check(long_tow>standard_tow+2.0,"long gears run on to a higher speed in a slipstream")
	car.set_setup(CarSetup.base())

# With the steering aid, holding full lock in a steady bend must corner at least 95% as hard as
# the best partial lock, and the aids' cornering estimate must stay within 10% of that best.
func steering_aid_lock() -> void:
	car.aids = aids_on.duplicate()
	for v in [15.0,30.0,50.0,65.0]:
		var best := 0.0
		var full := Vector2.ZERO
		for turn in [0.5,0.6,0.7,0.8,0.9,1.0]:
			var steady := await steady_corner(v,turn)
			best = maxf(best,steady.x)
			if turn==1.0: full = steady
		print("steering aid at %d m/s: full lock %.1f m/s2, best partial lock %.1f m/s2, aids' estimate %.1f m/s2" % [v,full.x,best,full.y])
		check(full.x>=best*0.95,"steering aid full lock at %d m/s corners within 5%% of the best lock" % v)
		check(absf(full.y-best)<=best*0.10,"aids' cornering estimate at %d m/s is within 10%% of the car's" % v)
	car.aids = aids_on.duplicate()

# Sideways acceleration in m/s2 (x) and the aids' cornering estimate (y), averaged over the last
# second of four seconds at a steady steering input, holding the speed.
func steady_corner(target: float, turn: float) -> Vector2:
	await reset(target)
	var result := Vector2.ZERO
	for i in range(240):
		var pedals := hold(target)
		car.lane = 0.0
		car.drive(turn,pedals.x,pedals.y,DT)
		await physics_frame
		if i>=180: result += Vector2(absf(car.lateral_accel),car.cornering_accel())/60.0
	return result

func top_speed_from(start_speed: float) -> float:
	await reset(start_speed)
	for i in range(60*40): await tick(0,1,0)
	return car.speed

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
