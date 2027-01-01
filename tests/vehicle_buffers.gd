extends SceneTree

# Compare builds on the same machine with --headless --fixed-fps 60 --quit-after 4000
# --script res://tests/vehicle_buffers.gd. Timings run from the physics_frame signal to the
# next process_frame signal, covering the physics step but excluding trace hashing; they can
# include other engine work in that interval. Hashes are for same-machine A/B comparison.
# For native parity, run --full with --native-wheels and --script-wheels
# separately. Use the same --wet and --hybrid options on both runs.
# --full --interleave compares adjacent ticks in ABBA order under the same load.
# --full --interleave-contacts keeps the native drivetrain and grid on for
# both paths, alternating only the contact and dry surface calculations.
# Add --check-native-grid to --full --native-wheels to verify the paired solver
# and the live/replay mesh handoff after recording the timed trace.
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
	var contacts := args.has("--interleave-contacts")
	var interleave := args.has("--interleave") or contacts
	if interleave and args.has("--check-native-grid"):
		printerr("Run --check-native-grid separately on a fully native trace.")
		quit(1)
		return
	if contacts and args.has("--interleave"):
		printerr("Select one interleaved comparison.")
		quit(1)
		return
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
			if contacts: check(race.cars.all(func(c): return c._has_dry_slot),"native contacts available")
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
			if contacts:
				for car in race.cars: car._has_contact_slot = use_native
			elif interleave:
				for car in race.cars: car.native_wheels = use_native
			var tick_started := Time.get_ticks_usec()
			await process_frame
			timings.append((Time.get_ticks_usec()-tick_started)/1000.0)
			if interleave:
				check(race._batched_traffic==(contacts or use_native),"expected traffic path at tick %d" % tick)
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
				print("cars=%d %s=%s ticks=%d median=%.3f ms p95=%.3f ms p99=%.3f ms" % [
					size,"native_contacts" if contacts else "native",bool(path),samples.size(),samples[samples.size()/2],
					samples[ceili(samples.size()*0.95)-1],samples[ceili(samples.size()*0.99)-1]])
		check(race.cars[0].global_position.distance_to(start_position)>1.0,"cars move during sampled race")
		print("cars=%d ticks=%d physics median=%.3f ms p99=%.3f ms trace_sha256=%s" % [size,SAMPLES,timings[SAMPLES/2],timings[ceili(SAMPLES*0.99)-1],trace.finish().hex_encode()])
	if full:
		if args.has("--check-native-grid"): check_native_grid(race)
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

func check_force_limits(car: Race.Car) -> void:
	const T := Race.Car.T
	# Reuse each driver's live tuning, with low speed, reverse and rolling
	# cases that can be missed in a flying-lap trace.
	for speed: float in [-1.0,-0.01,0.0,0.01,1.0,52.0]:
		var data := car._tyres.duplicate()
		for w in 4:
			data[T.LONG_SPEED+w] = speed
			data[T.SIDE_SPEED+w] = speed*0.1
			data[T.SPIN+w] = 0.0 if w<2 else speed*2.0/data[T.RADIUS]
		var raw: PackedFloat64Array = ClassDB.class_call_static(&"FormulaWheels",&"drivetrain",data)
		var slot := [data]
		ClassDB.class_call_static(&"FormulaWheels",&"force_slot",slot)
		var limited: PackedFloat64Array = slot[0]
		for w in 4:
			if data[T.SURFACE+w]<0.0: continue
			var along := raw[T.LONG_SUM+w]/data[T.STEPS]
			var across := raw[T.SIDE_SUM+w]/data[T.STEPS]
			var cap := data[T.CORNER_MASS]*absf(data[T.SIDE_SPEED+w])/data[T.FULL_DT]
			var spin := Vector2(raw[T.SPIN+w],0.0).x
			if along*speed<0 and absf(spin*data[T.RADIUS])<=absf(speed):
				var stop := data[T.CORNER_MASS]*absf(speed)/data[T.FULL_DT]
				along = clampf(along,-stop,stop)
			check(limited[T.LONG_SUM+w]==along and limited[T.SIDE_SUM+w]==clampf(across,-cap,cap),
				"native force limits match script")

static func read_vector(data: PackedFloat64Array, k: int) -> Vector3:
	return Vector3(data[k],data[k+1],data[k+2])

func check_contacts(car: Race.Car, index: int) -> void:
	const T := Race.Car.T
	var data := car._tyres
	check(car._has_contact_slot and data[T.RAY_CAR]==index,"native contact row matches driver")
	var centre := read_vector(data,T.CENTRE)
	var velocity := read_vector(data,T.VELOCITY)
	var rate := read_vector(data,T.ROTATION_RATE)
	for i in 4:
		if not car.wheel_grounded[i]:
			check(car._long_speed[i]==0.0 and car._side_speed[i]==0.0,"airborne wheel speeds reset")
			continue
		var n := car.wheel_normal[i]
		var heading := read_vector(data,T.HEADING+3*i)
		var forward := (heading-n*heading.dot(n)).normalized()
		var left := n.cross(forward)
		var point := velocity+rate.cross(car.wheel_contact[i]-centre)
		check(car._long_speed[i]==point.dot(forward) and car._side_speed[i]==point.dot(left),
			"contact speeds match script")
		var force := forward*data[T.LONG_SUM+i]+left*data[T.SIDE_SUM+i]
		check(force==read_vector(data,T.WORLD_FORCE+3*i),"world force matches script")

func check_dry_map(race: Race, car: Race.Car) -> void:
	const T := Race.Car.T
	var road := race.surface_map
	var state := car._tyres.duplicate()
	state[T.DRY_MASK] = 15
	state[T.ROWS] = road.rows
	state[T.WIDTH] = road.width
	state[T.ROWS_PER_METRE] = road.rows_per_metre
	for station: float in [-0.01,0.0,car.s,car.s+race.track.length_m]:
		for i in 4:
			state[T.STATION+i] = station
			state[T.LANE+i] = [-100.0,car.lane-0.62,car.lane+0.62,100.0][i]
			state[T.SURFACE+i] = Race.Car.ROAD
			state[T.GRIP_MUL+i] = 1.0
		var slot := [state]
		ClassDB.class_call_static(&"FormulaWheels",&"dry_contact_slot",slot,race._wheel_rays,road.cell_bytes)
		var result: PackedFloat64Array = slot[0]
		for i in 4:
			var expected := Vector2(road.sample_dry_grip(station,state[T.LANE+i]),0.0).x
			check(result[T.GRIP_MUL+i]==expected,"dry grip matches at lap wrap and lane boundaries")

func check_aero(race: Race, car: Race.Car, index: int) -> void:
	const T := Race.Car.T
	const WR := Race.Car.WheelLayout.WheelRays
	var data := car._tyres.duplicate()
	var rays := race._wheel_rays
	check(car._has_aero_slot and car.aero_front==data[T.AERO_FRONT] and car.aero_scale==data[T.AERO_SCALE],
		"native aerodynamic balance applied")
	var velocity := read_vector(data,T.VELOCITY)
	var air := velocity-read_vector(data,T.WIND)
	var up := read_vector(rays,WR.BASIS_Y+index*3)
	var speed := air.dot(read_vector(rays,WR.BASIS_Z+index*3))
	for damage: float in [0.0,0.33,1.0]:
		data[T.FLOOR_DAMAGE] = damage
		data[T.FRONT_DAMAGE] = damage*0.75
		data[T.REAR_DAMAGE] = damage*0.5
		data[T.FLAP] = damage
		var slot := [data]
		ClassDB.class_call_static(&"FormulaWheels",&"aero_slot",slot,rays)
		var result: PackedFloat64Array = slot[0]
		var down := data[T.DOWNFORCE]*data[T.DF_SCALE]*data[T.DENSITY]*(1.0-data[T.WAKE])*lerpf(1.0,data[T.STRAIGHT_DOWN],damage)*speed*speed
		var height := Vector2.ZERO
		for axle in 2:
			var weight := data[T.WEIGHT_FRONT] if axle==0 else 1.0-data[T.WEIGHT_FRONT]
			var share := data[T.DF_FRONT] if axle==0 else 1.0-data[T.DF_FRONT]
			var settled := data[T.REST_HEIGHT]-(data[T.MASS]*data[T.GRAVITY]*weight+down*share)*0.5/data[T.SPRING_FRONT+axle]
			var total := 0.0
			var wheels := 0
			for w in range(axle*2,axle*2+2):
				if car.wheel_grounded[w]:
					total += car.spring[w]
					wheels += 1
			if wheels>0: height[axle] = total/wheels-settled
		var scale := clampf(1.0-data[T.RIDE_GAIN]*(height.x+height.y)*0.5,1.0-data[T.RIDE_LIMIT],1.0+data[T.RIDE_LIMIT])
		var front := data[T.DF_FRONT]+clampf(data[T.PITCH_SHIFT]*(height.y-height.x),-data[T.PITCH_LIMIT],data[T.PITCH_LIMIT])-data[T.WAKE_BALANCE]*data[T.WAKE]
		down *= scale*(1.0-data[T.FLOOR_LOSS]*damage)
		var nose := -up*down*front*(1.0-data[T.WING_F]*data[T.FRONT_DAMAGE])
		var tail := -up*down*(1.0-front)*(1.0-data[T.WING_R]*data[T.REAR_DAMAGE])
		var keep := 1.0-data[T.DRAG_F]*data[T.FRONT_DAMAGE]-data[T.DRAG_R]*data[T.REAR_DAMAGE]
		var drag := -velocity*data[T.LINEAR_DRAG]-air*air.length()*data[T.SQUARE_DRAG]*data[T.DRAG_SCALE]*data[T.DENSITY]*(1.0-data[T.TOW])*keep*lerpf(1.0,data[T.STRAIGHT_DRAG],damage)
		check(result[T.AERO_SCALE]==scale and result[T.AERO_FRONT]==front and nose==read_vector(result,T.NOSE)
			and tail==read_vector(result,T.TAIL) and drag==read_vector(result,T.DRAG_VECTOR),"ride height and damaged aero forces match")

func check_native_grid(race: Race) -> void:
	const C := Race.Car.WheelLayout.Corner
	const WR := Race.Car.WheelLayout.WheelRays
	check(race._has_grid_slot and race._has_native_plan,"native grid buffers and planner loaded")
	for j in race.cars.size(): check_aero(race,race.cars[j],j)
	# Rebuild inputs only, after timing. Check both sides of the shared
	# snapshot against the actual grid, including the vertical basis.
	var dt := 1.0/60.0
	var ground := race._prepare_rays(dt)
	check(ground,"native ground enabled")
	if ground:
		race.update_air(dt)
		var rays := race._wheel_rays
		for j in race.cars.size():
			var car := race.cars[j]
			check((rays[WR.ACTIVE+j]!=0)==(car.visible and not race.is_remote(j)),"ray activity matches driver")
			if rays[WR.ACTIVE+j]==0: continue
			var pose := car.global_transform
			for axis in 3:
				var k := j*3+axis
				check(rays[WR.POS+k]==pose.origin[axis] and rays[WR.BASIS_X+k]==pose.basis.x[axis]
					and rays[WR.BASIS_Y+k]==pose.basis.y[axis] and rays[WR.BASIS_Z+k]==pose.basis.z[axis]
					and rays[WR.POS+k]==race._traffic[Race.Traffic.POS+k],"traffic and suspension share car pose")
			for wheel in 4:
				check(rays[WR.PREVIOUS+j*4+wheel]==car.spring[wheel],"ray uses latest spring length")
	for i in race.cars.size():
		check_contacts(race.cars[i],i)
		if not race.wet and ground: check_dry_map(race,race.cars[i])
		var station := race.cars[i].s
		var length := race.track.length_m
		for s: float in [station,-0.01,0.0,length-0.01,length,station+length]:
			var t := fposmod(s,length)/Race.Track.STEP
			check(race.track.limits_at(s)==race.track.limits_at_sample(t),"road limits match across lap wrap")
		var style: Vector4 = Race.Teams.TRAITS[race.driver_ids[i]]
		check(race._driver_previews[race.driver_ids[i]]==0.12+(0.5-style.x)*0.09,"driver preview matches")
	for car in race.cars:
		check(car._has_drive_slot and car._has_force_slot and not car._corner.is_empty(),"native car buffers loaded")
		if car._has_force_slot: check_force_limits(car)
		if car._corner.is_empty(): continue
		var speed := car.speed
		car._sample_cornering()
		var data := car._corner.duplicate()
		data[C.MASS] = car.mass
		data[C.GRIP_F] = car._aim_grip.x
		data[C.GRIP_R] = car._aim_grip.y
		data[C.DOWN_F] = car._aim_down.x
		data[C.DOWN_R] = car._aim_down.y
		data[C.DRAG] = car._aim_drag
		var lean := car._aim_lean
		for angle: float in [0.0,0.099,0.1,0.28,lean]:
			car._aim_lean = angle
			data[C.LEAN] = angle
			for v: float in [0.0,5.0,35.0,81.0,speed]:
				data[C.AIM_SPEED] = v
				data[C.DRIVE_SPEED] = v+0.125
				var pair: PackedFloat64Array = ClassDB.class_call_static(&"FormulaWheels",&"corner_pair",data)
				car.speed = v
				check(car.axle_cornering(true)==Vector2(pair[C.AIM_F],pair[C.AIM_R]),"aim loads match")
				car.speed = v+0.125
				check(car.axle_cornering(true)==Vector2(pair[C.DRIVE_F],pair[C.DRIVE_R]),"drive loads match")
		car.speed = speed
		var batched := car._parts_batched
		var hub_pose := car.wheel_nodes[0].transform
		car.set_parts_batched(true)
		check(car.wheel_nodes[0].top_level and car.wheel_nodes[0].transform==hub_pose,
			"batching preserves the local wheel pose")
		for hub in car.wheel_nodes:
			check(hub.physics_interpolation_mode==Node.PHYSICS_INTERPOLATION_MODE_OFF,
				"hidden hubs rely on interpolated car pose")
			var expected := Transform3D(Basis(Vector3.UP,hub.rotation.y),hub.position)
			check(hub.transform.is_equal_approx(expected),"local hub matches original steering transform")
		var body := car.replay_body()
		check(not body.wheels[0].top_level and not body.links[0].top_level and not body.lamp.top_level
			and body.wheels[0].transform.is_equal_approx(hub_pose),"replay parts follow the replay body")
		check(body.lamp.visible and body.links[0].visible and body.spinners[0].get_child(0).visible
			and body.spinners[0].get_child(1).visible,"batched parts restored for replay")
		body.free()
		car.set_parts_batched(batched)
		if not batched:
			check(not car.wheel_nodes[0].top_level and car.wheel_nodes[0].transform==hub_pose,
				"unbatching restores hub hierarchy and local pose")
			check(car.wheel_nodes[0].physics_interpolation_mode==Node.PHYSICS_INTERPOLATION_MODE_INHERIT,
				"unbatched hubs inherit interpolation again")
	print("Native grid parity checks on %d cars" % race.cars.size())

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
