extends SceneTree

# Recharging the hybrid's store (Phase 3 of docs/HYBRID_POWER_UNIT_PLAN.md), one car on flat
# ground: braking regen through brake-by-wire on the rear axle, harvest on the overrun, the
# engine running above demand at part throttle, and super-clipping flat out at speed. Braking
# must stop the car as the engine-only car does whether the store takes energy or not, and the
# hand-back from regen to the friction brakes when the store fills must not lock the rears.
const Car := preload("res://src/car/car.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const PowerUnit := preload("res://src/car/power_unit.gd")
const DT := 1.0/60
const START := 250.0/3.6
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

func reset(start_speed := 0.0) -> void:
	car.place(Vector3.ZERO,Vector3.FORWARD,0,0)
	car.set_tyre_temperature(Car.Tyres.window_centre(car.compound))
	await physics_frame
	await physics_frame
	car.brake_heat = 0.0
	if start_speed>0.0: car.launch_at(start_speed)

func tick(throttle: float, pedal: float) -> void:
	car.drive(0,throttle,pedal,DT)
	await physics_frame

# Energy stored from each source since the last call, in megajoules.
var last_harvest := PackedFloat64Array([0,0,0,0])
func harvest_since() -> PackedFloat64Array:
	var gained := PackedFloat64Array()
	for k in range(4):
		gained.append((car.harvested[k]-last_harvest[k])/1e6)
		last_harvest[k] = car.harvested[k]
	return gained

# Full braking from START to a stop. Returns the distance, the energy stored, the largest rear
# lock-up (lowest slip ratio), the largest body slip and the brake heat reached.
func stop() -> Dictionary:
	await reset(START)
	harvest_since()
	var start := car.global_position
	var lowest := 0.0
	var drift := 0.0
	var heat := 0.0
	var peak_kw := 0.0
	var t := 0.0
	while car.speed>1.0 and t<10.0:
		await tick(0,1)
		t += DT
		if t>0.15: lowest = minf(lowest,minf(car.slip_ratios[2],car.slip_ratios[3]))
		drift = maxf(drift,absf(car.body_slip))
		heat = maxf(heat,car.brake_heat)
		peak_kw = maxf(peak_kw,-car.ers_power/1000.0)
	return {"distance":start.distance_to(car.global_position),"stored":harvest_since()[Car.HARVEST_BRAKING],"lowest":lowest,"drift":drift,"heat":heat,"peak_kw":peak_kw}

func describe(name: String, r: Dictionary) -> void:
	print("%s: %.1f m, stored %.3f MJ, regen peak %.0f kW, rear slip %.2f, body slip %.2f deg, brake heat %.2f" % [name,r.distance,r.stored,r.peak_kw,r.lowest,rad_to_deg(r.drift),r.heat])

func run() -> void:
	car.aids = {"steering":true,"traction":true,"abs":true,"stability":true}
	await braking()
	await handover()
	await overrun()
	await part_throttle()
	await super_clip()
	await standing_clip()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func braking() -> void:
	car.set_hybrid(false)
	var engine_only := await stop()
	describe("engine-only car",engine_only)
	car.set_hybrid(true)
	car.power_unit.reset(true)
	var full := await stop()
	describe("hybrid, full store",full)
	car.power_unit.reset(false)
	var empty := await stop()
	describe("hybrid, empty store",empty)
	car.power_unit.reset(false)
	car.power_unit.harvested_lap = car.power_unit.harvest_cap
	var capped := await stop()
	describe("hybrid, lap allowance used",capped)
	check(full.stored==0.0 and capped.stored==0.0,"a full store or a used lap allowance takes nothing")
	check(empty.stored>0.2,"braking from 250 km/h charges an empty store")
	check(empty.peak_kw<=PowerUnit.K_POWER/1000.0*1.01,"regen stays within the MGU-K's power")
	# The 2026 chassis brakes harder than the engine-only car; the MGU-K must not change that:
	# against the same car with a full store, which takes nothing.
	for r in [empty,capped]:
		check(absf(r.distance-full.distance)<full.distance*0.02,"braking distance within 2%% of the hybrid that harvests nothing (%.1f m)" % r.distance)
	for r in [full,empty,capped]:
		check(r.lowest>-0.35 and r.drift<0.05,"anti-lock brakes keep the rears turning and the car straight (%.1f m)" % r.distance)
	check(empty.heat<full.heat,"brakes heat less when the MGU-K takes part of the braking")

# The store fills part-way through each stop, so regen hands back to the friction brakes while
# braking hard. Twenty stops from 250 km/h, starting a little further from full each time.
func handover() -> void:
	car.set_hybrid(true)
	var lowest := 0.0
	var drift := 0.0
	var spread := Vector2(INF,0.0)
	for k in range(20):
		car.power_unit.reset(false)
		car.power_unit.stored = PowerUnit.STORE_WINDOW-0.02e6*(k+1)
		var r := await stop()
		lowest = minf(lowest,r.lowest)
		drift = maxf(drift,r.drift)
		spread = Vector2(minf(spread.x,r.distance),maxf(spread.y,r.distance))
	print("store filling mid-stop, 20 stops: %.1f to %.1f m, lowest rear slip %.2f, largest body slip %.2f deg" % [spread.x,spread.y,lowest,rad_to_deg(drift)])
	check(lowest>-0.35,"the hand-back to the friction brakes never locks the rears")
	check(drift<0.05,"the hand-back to the friction brakes keeps the car straight")
	check(spread.y-spread.x<spread.x*0.03,"the hand-back changes the stopping distance by under 3%")

# Coasting off the throttle from 200 km/h for 3 s: the MGU-K takes the engine braking's place, so
# the car slows as it does with a full store, when only the engine brakes it.
func overrun() -> void:
	var lost := []
	car.set_hybrid(true)
	for charging in [false,true]:
		car.power_unit.reset(not charging)
		await reset(200.0/3.6)
		harvest_since()
		for k in range(180): await tick(0,0)
		lost.append(200.0/3.6-car.speed)
	var gained := harvest_since()[Car.HARVEST_OVERRUN]
	print("coasting 3 s from 200 km/h: with a full store the hybrid loses %.2f m/s, charging %.2f m/s and stores %.3f MJ" % [lost[0],lost[1],gained])
	check(gained>0.0,"coasting charges the store")
	check(absf(lost[1]-lost[0])<lost[0]*0.05,"coasting slows the hybrid as much as engine braking does")

# Holding 160 km/h on part throttle: the engine runs above what the road needs and the MGU-K
# stores the rest, while the car holds its speed.
func part_throttle() -> void:
	car.set_hybrid(true)
	car.power_unit.reset(false)
	await reset(160.0/3.6)
	harvest_since()
	var ice := 0.0
	var ticks := 0
	var lowest := INF
	var highest := 0.0
	for k in range(300):
		var throttle := clampf(0.4+(160.0/3.6-car.speed)*0.3,0.06,0.85)
		await tick(throttle,0)
		if k>=120:
			ice += car.ice_power
			ticks += 1
			lowest = minf(lowest,car.speed)
			highest = maxf(highest,car.speed)
	var gained := harvest_since()[Car.HARVEST_PART]
	var road := (Car.DRAG_LINEAR*car.speed+Car.DRAG_SQUARE*car.speed*car.speed)*car.speed
	print("holding 160 km/h: engine %.0f kW against about %.0f kW of air drag, %.3f MJ stored, speed %.1f to %.1f km/h" % [ice/ticks/1000.0,road/1000.0,gained,lowest*3.6,highest*3.6])
	check(gained>0.0,"part throttle charges the store")
	check(ice/ticks>road*1.2,"at part throttle the engine runs above what the road needs")
	check(highest-lowest<3.0/3.6,"the car holds its speed while the engine charges the store")

# Flat out for 10 s on a long straight with the flaps open, from 225 km/h, the store at 60% and
# held there by the map's plan, with the deployment map set by hand: where a joule buys much time
# (high value) the MGU-K deploys, where it buys little it harvests (super-clipping) and the car
# runs slower, and in between it does neither. An armed Manual Override, and Boost under
# qualifying rules, deploy whatever the map says; under race rules Boost adds at most
# PowerUnit.BOOST_RACE_POWER to what the map gives (the real +150 kW limit).
func super_clip() -> void:
	car.set_hybrid(true)
	car.set_active_aero(true)
	var cases := {"deploy":[1.0,false,false,true],"clip":[1e-7,false,false,true],"neither":[1e-3,false,false,true],"clip, Boost":[1e-7,true,false,false],"clip, Override":[1e-7,false,true,true],"clip, race Boost":[1e-7,true,false,true],"neither, race Boost":[1e-3,true,false,true]}
	var tops := {}
	var clipped := {}
	var gained := 0.0
	for name in cases:
		var setting: Array = cases[name]
		car.power_unit.configure(not setting[3])
		car.power_unit.reset(false)
		await reset(225.0/3.6)
		car.aero_zone = true
		car.map_value = setting[0]
		car.map_price = 1e-3
		car.power_unit.boost = setting[1]
		car.power_unit.set_override(setting[2])
		harvest_since()
		var deployed := car.deployed_total
		for k in range(600):
			car.power_unit.stored = PowerUnit.STORE_WINDOW*0.6
			car.map_target = car.power_unit.stored
			await tick(1,0)
		var since := harvest_since()
		clipped[name] = since[Car.HARVEST_CLIP]
		if name=="clip": gained = since[Car.HARVEST_CLIP]
		tops[name] = car.speed
		print("  map %s: %.1f km/h, clipped %.3f MJ, deployed %.3f MJ" % [name,car.speed*3.6,since[Car.HARVEST_CLIP],(car.deployed_total-deployed)/1e6])
	car.power_unit.boost = false
	car.power_unit.set_override(false)
	car.map_value = -1.0
	car.aero_zone = false
	car.set_active_aero(false)
	check(gained>0.0,"super-clipping charges the store at full throttle where the map says")
	check(tops.clip<tops.neither-3.0/3.6 and tops.neither<tops.deploy-3.0/3.6,"deploying is fastest, super-clipping slowest")
	check(clipped.neither==0.0 and clipped.deploy==0.0,"the MGU-K clips only where the map says")
	car.power_unit.configure()
	check(clipped["clip, Boost"]==0.0 and tops["clip, Boost"]>tops.deploy-1.0/3.6,"Boost in qualifying deploys whatever the map says")
	check(clipped["clip, race Boost"]==0.0 and tops["clip, race Boost"]<tops["neither, race Boost"]-1.0/3.6,"race Boost lifts a clipping car by at most its limit")
	check(tops["neither, race Boost"]>tops.neither+1.0/3.6 and tops["neither, race Boost"]<tops.deploy-1.0/3.6,"race Boost adds its limit, short of full deployment")
	check(clipped["clip, Override"]==0.0 and tops["clip, Override"]>=tops.deploy-0.5/3.6,"an armed Manual Override deploys whatever the map says, to a higher speed")

# Pulling away from a standstill where the map says clip: the engine sits at idle revs, where a
# full CLIP_POWER of harvest would outpull it and roll the car backwards. Clipping takes only
# its share of the engine's torque, so the car still drives forward.
func standing_clip() -> void:
	car.set_hybrid(true)
	car.power_unit.configure(false)
	car.power_unit.reset(false)
	await reset()
	car.map_value = 1e-7
	car.map_price = 1e-3
	harvest_since()
	var start := car.global_position
	var lowest := 0.0
	for k in range(120):
		car.power_unit.stored = PowerUnit.STORE_WINDOW*0.6
		car.map_target = car.power_unit.stored
		await tick(1,0)
		lowest = minf(lowest,car.linear_velocity.dot(car.global_transform.basis.z))
	var moved := (car.global_position-start).dot(car.global_transform.basis.z)
	var clipped := harvest_since()[Car.HARVEST_CLIP]
	print("  standing start, map clipping: %.1f m in 2 s, %.1f km/h, slowest %.2f m/s" % [moved,car.speed*3.6,lowest])
	car.map_value = -1.0
	car.power_unit.configure()
	check(lowest>-0.05 and moved>5.0,"a clipping map never drives a standing car backwards")
	check(clipped==0.0 or car.speed>Car.CLIP_MIN_SPEED,"no super-clipping while pulling away below %d km/h" % roundi(Car.CLIP_MIN_SPEED*3.6))
