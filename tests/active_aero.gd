extends SceneTree

# Active aerodynamics in the car (Phase 2A of docs/HYBRID_POWER_UNIT_PLAN.md): one hybrid car on
# flat ground. Straight Mode must give back the engine-only car's top speed when the store never
# runs out, the flaps must close quickly under braking without costing braking distance or
# stability, the aids must see the car's real grip in both modes, and the flaps must open only
# where and when they are allowed to.
const Car := preload("res://src/car/car.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const PowerUnit := preload("res://src/car/power_unit.gd")
const DT := 1.0/60
# Real 2026 cars reach about 330 to 350 km/h on the longest straights with the flaps open, short
# of where the MGU-K's taper ends (355 km/h).
const REAL_TOP := Vector2(330.0,355.0)/3.6
var car: Car
var failures := 0
var keyboard := 0.0

func _initialize() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30000,1,30000)
	shape.shape = box
	shape.position = Vector3(0,-0.5,0)
	ground.add_child(shape)
	root.add_child(ground)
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

# The car at rest, or rolling straight ahead at a speed, on tyres in their window.
func reset(start_speed := 0.0) -> void:
	car.place(Vector3.ZERO,Vector3.FORWARD,0,0)
	car.set_tyre_temperature(Car.Tyres.window_centre(car.compound))
	await physics_frame
	await physics_frame
	if start_speed>0.0: car.launch_at(start_speed)
	keyboard = 0.0

func tick(steer_key: float, throttle: float, pedal: float) -> void:
	# The race's keyboard filter: input builds toward the key at 3.7 per second.
	keyboard = move_toward(keyboard,steer_key,3.7*DT)
	car.drive(keyboard,throttle,pedal,DT)
	await physics_frame

func run() -> void:
	car.aids = {"steering":true,"traction":true,"abs":true,"stability":true}
	car.set_hybrid(true)
	car.set_active_aero(true)
	await top_speed()
	await braking()
	await cornering()
	await opening_rules()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

# Flat out for 50 s with the store kept full, in Corner Mode and then with the flaps open.
func top_speed() -> void:
	var tops := []
	for zone in [false,true]:
		await reset()
		car.aero_zone = zone
		for k in range(3000):
			car.power_unit.stored = PowerUnit.STORE_WINDOW
			await tick(0,1,0)
		tops.append(car.speed)
		print("store kept full, %s: top speed %.1f km/h, flaps %.2f, MGU-K %.0f kW" % ["Straight Mode" if zone else "Corner Mode",car.speed*3.6,car.flap,car.ers_power/1000.0])
	check(car.flap==1.0,"flat out in a zone the flaps open fully")
	check(tops[1]>REAL_TOP.x and tops[1]<REAL_TOP.y,"in Straight Mode with deployment that never runs out, the top speed is a real 2026 car's")
	check(tops[1]>tops[0]+5.0/3.6,"Straight Mode adds top speed")

# Braking from 240 km/h to 4 km/h, from Corner Mode and with the flaps open at the brake point.
func braking() -> void:
	var results := []
	for open in [false,true]:
		await reset(240.0/3.6)
		car.aero_zone = open
		if open:
			for k in range(30): await tick(0,1,0)
		var flaps_at_start := car.flap
		var start := car.global_position
		var t := 0.0
		var closed_at := -1.0
		var drift := 0.0
		car.aero_zone = false
		while car.speed>1.0 and t<10.0:
			await tick(0,0,1)
			t += DT
			if closed_at<0.0 and car.flap<=0.0: closed_at = t
			drift = maxf(drift,absf(car.body_slip))
		results.append({"distance":start.distance_to(car.global_position),"closed":closed_at,"flaps":flaps_at_start,"drift":drift})
		print("braking from 240 km/h, flaps %.2f at the brake point: %.1f m, flaps closed after %.2f s, largest body slip %.2f deg" % [flaps_at_start,results[-1].distance,closed_at,rad_to_deg(drift)])
	check(results[1].flaps==1.0,"the flaps were open at the brake point")
	check(results[1].closed>0.0 and results[1].closed<=Car.FLAP_TIME+DT*1.5,"the flaps close within their travel time of the brake pedal")
	# The flaps take FLAP_TIME to close; at the 2026 car's 5 g braking that first 0.3 s with less
	# downforce and drag costs several metres.
	check(absf(results[1].distance-results[0].distance)<results[0].distance*0.12,"braking with the flaps closing takes within 12% of the Corner Mode distance")
	check(results[1].drift<0.05,"braking with the flaps closing stays straight")

# Full keyboard lock at 60 m/s with the flaps held in each mode: the aids' estimate of the
# cornering grip must be within 10% of what the car does.
func cornering() -> void:
	var peaks := []
	car.set_active_aero(false)
	for held in [0.0,1.0]:
		await reset(60.0)
		car.flap = held
		var peak := 0.0
		var estimate := 0.0
		for k in range(180):
			var throttle := clampf((60.0-car.speed)*0.5,0.0,1.0)
			await tick(1.0,throttle,0.0)
			if k>60 and absf(car.lateral_accel)>peak:
				peak = absf(car.lateral_accel)
				estimate = car.cornering_accel()
		peaks.append(peak)
		print("full lock at 60 m/s, flaps %.0f: peak lateral %.1f m/s2, aids' estimate %.1f m/s2" % [held,peak,estimate])
		check(absf(estimate-peak)<peak*0.10,"with the flaps at %.0f the aids' cornering estimate is within 10%% of the car's" % held)
	check(peaks[1]<peaks[0]*0.95,"Straight Mode has clearly less cornering grip")
	car.set_active_aero(true)

# The flaps open only in a zone, with the assist or on request, and close on a lift, on
# steering and on wing damage.
func opening_rules() -> void:
	await reset(50.0)
	car.aero_zone = false
	for k in range(30): await tick(0,1,0)
	check(car.flap==0.0,"outside a zone the flaps stay closed")
	car.aero_zone = true
	car.aero_assist = false
	for k in range(30): await tick(0,1,0)
	check(car.flap==0.0,"with the assist off the flaps wait for the driver")
	car.aero_request = true
	for k in range(30): await tick(0,1,0)
	check(car.flap==1.0,"the driver's request opens the flaps in a zone")
	await tick(0,0.2,0)
	for k in range(30): await tick(0,1,0)
	check(car.flap==0.0 and not car.aero_request,"a lift closes the flaps and ends the request")
	car.aero_assist = true
	for k in range(30): await tick(0,1,0)
	check(car.flap==1.0,"with the assist on the flaps open by themselves in a zone")
	for k in range(30): await tick(1.0,1,0)
	check(car.flap<1.0,"steering into a bend closes the flaps")
	await reset(50.0)
	car.aero_zone = true
	car.front_wing = Car.FLAP_WING_DAMAGE
	for k in range(30): await tick(0,1,0)
	check(car.flap==0.0,"a damaged wing keeps the flaps closed")
	car.repair_front_wing()
	await reset()
	car.set_active_aero(false)
	car.aero_zone = true
	for k in range(30): await tick(0,1,0)
	check(car.flap==0.0,"without active aero the flaps never move")
