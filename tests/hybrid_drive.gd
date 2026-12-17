extends SceneTree

# The hybrid power unit in the car (Phase 2 of docs/HYBRID_POWER_UNIT_PLAN.md): one car on flat
# ground, flat out from a standstill, engine-only and then with the hybrid on a full and an empty
# store. Checks the engine and MGU-K power limits, traction control with the extra torque, the
# shift fill, that the gearbox does not change straight back down after an upshift, and that an
# empty store leaves a slower but drivable car.
const Car := preload("res://src/car/car.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const PowerUnit := preload("res://src/car/power_unit.gd")
const DT := 1.0/60
var car: Car
var failures := 0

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

func reset() -> void:
	car.place(Vector3.ZERO,Vector3.FORWARD,0,0)
	car.set_tyre_temperature(Car.Tyres.window_centre(car.compound))
	await physics_frame
	await physics_frame

# Flat out from a standstill for seconds, on straight ground. keep_full refills the store every
# tick, to see the car with deployment that never runs out. Returns what the run measured.
func flat_out(seconds: float, keep_full := false, throttle := 1.0) -> Dictionary:
	await reset()
	var result := {"to_100":-1.0,"to_200":-1.0,"empty_at":-1.0,"launch_slip":0.0,"ice_kw":0.0,"ers_kw":0.0,"shift_fill_kw":0.0,"lowest_store":INF,"above_taper_kw":0.0,"shifts_back":0}
	var t := 0.0
	var gear := car.gear
	var upshift_at := -INF
	while t<seconds:
		if keep_full and car.power_unit: car.power_unit.stored = PowerUnit.STORE_WINDOW
		car.drive(0,throttle,0,DT)
		await physics_frame
		t += DT
		if car.gear>gear: upshift_at = t
		elif car.gear<gear and t-upshift_at<0.5: result.shifts_back += 1
		gear = car.gear
		if t<2.0: result.launch_slip = maxf(result.launch_slip,maxf(car.slip_ratios[2],car.slip_ratios[3]))
		if result.to_100<0 and car.speed>=100/3.6: result.to_100 = t
		if result.to_200<0 and car.speed>=200/3.6: result.to_200 = t
		result.ice_kw = maxf(result.ice_kw,car.ice_power/1000.0)
		result.ers_kw = maxf(result.ers_kw,car.ers_power/1000.0)
		if car.shift_timer>0: result.shift_fill_kw = maxf(result.shift_fill_kw,car.ers_power/1000.0)
		if car.speed>PowerUnit.TAPER_ZERO+0.5: result.above_taper_kw = maxf(result.above_taper_kw,car.ers_power/1000.0)
		if car.power_unit:
			result.lowest_store = minf(result.lowest_store,car.power_unit.stored)
			if result.empty_at<0 and car.power_unit.stored<=0.0: result.empty_at = t
	result.top = car.speed
	return result

func describe(name: String, r: Dictionary) -> void:
	print("%s: 0-100 %.2f s, 0-200 %.2f s, top %.1f km/h, peak engine %.0f kW, peak MGU-K %.0f kW, store empty at %.1f s, lowest store %.2f MJ, launch slip %.2f" % [name,r.to_100,r.to_200,r.top*3.6,r.ice_kw,r.ers_kw,r.empty_at,r.lowest_store/1e6,r.launch_slip])

func run() -> void:
	car.aids = {"steering":true,"traction":true,"abs":true,"stability":true}
	car.set_hybrid(false)
	var engine_only := await flat_out(50.0)
	describe("engine only",engine_only)
	check(is_equal_approx(car.ice_scale,1.0) and car.ers_power==0.0,"with the hybrid off the car is the engine-only car")
	car.set_hybrid(true)
	print("hybrid engine at %.3f of the engine-only torque curve (%.0f kW peak before scaling)" % [car.ice_scale,Car.engine_peak_power()/1000.0])
	var full := await flat_out(50.0)
	describe("hybrid, full store",full)
	car.power_unit.reset(false)
	var empty := await flat_out(50.0)
	car.power_unit.reset(false)
	describe("hybrid, empty store",empty)
	var endless := await flat_out(50.0,true)
	describe("hybrid, store kept full",endless)
	car.power_unit.reset()
	var part := await flat_out(8.0,false,0.6)
	print("hybrid at 60%% throttle for 8 s: peak MGU-K %.0f kW, store %.2f of full" % [part.ers_kw,car.power_unit.charge()])

	check(full.ice_kw<=PowerUnit.ICE_POWER/1000.0*1.01 and endless.ice_kw<=PowerUnit.ICE_POWER/1000.0*1.01,"the hybrid's engine stays within its power")
	check(full.ers_kw<=PowerUnit.K_POWER/1000.0*1.01 and full.ers_kw>PowerUnit.K_POWER/1000.0*0.9,"the MGU-K reaches its power and stays within it")
	# With no deployment map (no circuit) the MGU-K deploys whenever the car is flat out.
	check(full.lowest_store>=0.0 and full.empty_at>0.0,"flat out, the store runs down to empty and no further")
	check(endless.above_taper_kw==0.0,"the MGU-K gives nothing above the taper's end")
	check(full.launch_slip<0.35,"traction control limits launch wheelspin with the MGU-K's torque")
	check(engine_only.shifts_back==0 and full.shifts_back==0 and empty.shifts_back==0 and endless.shifts_back==0,"flat out, no upshift is followed by a change back down within half a second")
	check(full.shift_fill_kw>0.0,"the MGU-K keeps driving through a gear change")
	check(full.to_200>0.0 and full.to_200<=engine_only.to_200*1.05,"on a full store the hybrid reaches 200 km/h about as fast as the engine-only car")
	check(empty.to_200<0.0 or empty.to_200>full.to_200*1.15,"on an empty store the hybrid is clearly slower")
	check(empty.to_100>0.0 and empty.to_100<6.0 and empty.top>190/3.6,"on an empty store the car is still drivable")
	check(part.ers_kw==0.0,"part throttle does not deploy")
	check(absf(full.top-empty.top)<empty.top*0.02,"once the store runs out, the car holds the same speed as on an empty store")
	check(endless.top>empty.top+5.0,"deployment that never runs out gives a higher top speed")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
