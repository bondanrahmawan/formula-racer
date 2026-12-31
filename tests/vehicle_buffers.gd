extends SceneTree

# Compare builds on the same machine with --headless --fixed-fps 60 --quit-after 4000
# --script res://tests/vehicle_buffers.gd. Timings run from the physics_frame signal to the
# next process_frame signal, covering the physics step but excluding trace hashing; they can
# include other engine work in that interval. Hashes are for same-machine A/B comparison.
# For native parity, run --full with --native-wheels and --script-wheels
# separately. Use the same --wet and --hybrid options on both runs.
# --full --interleave compares adjacent ticks in ABBA order under the same load.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const WARMUP := 120
const SAMPLES := 600
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failures += 1

func run() -> void:
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://vehicle_buffers_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.circuit = "monza"
	var args := OS.get_cmdline_user_args()
	var full := args.has("--full")
	var interleave := args.has("--interleave")
	if interleave and (not full or args.has("--script-wheels") or args.has("--native-wheels")):
		printerr("Use --full --interleave without forcing a solver.")
		quit(1)
		return
	race.profile.options.detail = Race.ULTRA if full else 1
	race.profile.options.weather = 0
	race.profile.options.grid_size = 22 if full else 2
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.hybrid_forced = args.has("--hybrid")
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	for size in ([22] if full else [2,6,11]):
		prepare(race,size)
		if args.has("--script-wheels"):
			for car in race.cars: car.native_wheels = false
		if args.has("--native-wheels") or interleave:
			check(race.cars.all(func(c): return c.native_wheels),"native solver active on every car")
			if failures:
				quit(1)
				return
		check(race.cars.size()==size and race.team_ids.size()==size,"grid resized to %d" % size)
		for tick in range(WARMUP): await physics_frame
		if args.has("--native-wheels") or interleave:
			check(race._batched_traffic,"native traffic active")
			if full:
				check(race._scan_ready and not race._projection.is_empty(),"native rival scan and projection active")
		var start_position: Vector3 = race.cars[0].global_position
		var timings := PackedFloat64Array()
		var paired: Array[Array] = [[],[]]
		var trace := HashingContext.new()
		trace.start(HashingContext.HASH_SHA256)
		for tick in range(SAMPLES):
			await physics_frame
			var use_native := tick%4==1 or tick%4==2
			if interleave:
				for car in race.cars: car.native_wheels = use_native
			var tick_started := Time.get_ticks_usec()
			await process_frame
			timings.append((Time.get_ticks_usec()-tick_started)/1000.0)
			if interleave:
				check(race._batched_traffic==use_native,"expected traffic path at tick %d" % tick)
				paired[int(use_native)].append(timings[-1])
			var snapshot := []
			for i in range(race.cars.size()):
				var car = race.cars[i]
				snapshot.append([car.global_transform,car.linear_velocity,car.angular_velocity,
					car.s,car.speed,car.fuel,car.fuel_used,race.clocks[i].lap,car.car_contacts,
					car.wheel_grounded,car.wheel_contact,car.wheel_normal,car.wheel_surface,
					car.wheel_slide,car.spin,car.spring,car.wear,car.loads,car.slip_ratios,
					car.brake_heat,car.traction_cut,car.bump,car.ice_power,car.ers_power,
					car.rpm,car.delivered_load,car.regen_brake,car.regen_share,car.ers_source,
					car.harvested,car.deployed_total,car.power_unit.state() if car.power_unit else null])
			trace.update(var_to_bytes(snapshot))
		timings.sort()
		if interleave:
			for path in range(2):
				var samples := paired[path]
				samples.sort()
				print("cars=%d native=%s ticks=%d median=%.3f ms p95=%.3f ms p99=%.3f ms" % [
					size,bool(path),samples.size(),samples[samples.size()/2],
					samples[ceili(samples.size()*0.95)-1],samples[ceili(samples.size()*0.99)-1]])
		check(race.cars[0].global_position.distance_to(start_position)>1.0,"cars move during sampled race")
		print("cars=%d ticks=%d physics median=%.3f ms p99=%.3f ms trace_sha256=%s" % [size,SAMPLES,timings[SAMPLES/2],timings[ceili(SAMPLES*0.99)-1],trace.finish().hex_encode()])
	if full:
		print("FAILURES ",failures)
		quit(1 if failures else 0)
		return
	# Reuse the same pool after growing it, then test independent contact outputs.
	prepare(race,2)
	check(race.cars.size()==2 and race.car_pool.size()>=11,"grid shrinks after growing")
	for i in range(2,race.car_pool.size()):
		check(race.car_pool[i].freeze and race.car_pool[i].collision_layer==0,"inactive pooled car is isolated")
	race.countdown = 30.0
	for tick in range(120): await physics_frame
	var car = race.cars[0]
	car.place(Vector3(0,1000,0),Vector3.FORWARD,0.0,0.0)
	for tick in range(10): await physics_frame
	check(not race.cars[0].wheel_grounded.has(true) and race.cars[1].wheel_grounded.has(true),"one airborne car does not overwrite the other's ground contacts")
	print("FAILURES ",failures)
	race.queue_free()
	quit(1 if failures else 0)

func prepare(race: Race, size: int) -> void:
	race.profile.options.grid_size = size
	race.configure_grid()
	race.set_spectate(true)
	race.set_weather(OS.get_cmdline_user_args().has("--wet"))
	race.qualifying_rng.seed = 101
	race.start_rng.seed = 102
	race.pit_rng.seed = 103
	race.pace_rng.seed = 104
	race.mistake_rng.seed = 105
	race.start_session("race")
	race.countdown = 0.0
	race.grid_intro = 0.0
