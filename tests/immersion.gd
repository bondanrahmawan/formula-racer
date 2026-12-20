extends SceneTree

const Car := preload("res://src/car/car.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const Effects := preload("res://src/race/driving_effects.gd")
const Replay := preload("res://src/race/replay.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
	else: print("PASS ",label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	var car := Car.new()
	car.setup(Color.RED,{"engine":Sound.engine_sample(true),"engine_off":Sound.engine_sample(false),"exhaust":Sound.exhaust_sample(),"curb":Sound.curb_sample(),"shift":Sound.shift_sample(),"pop":Sound.pop_sample(),"tires":Sound.tire_sample(),"impact":Sound.impact_sample()})
	car.freeze = true
	root.add_child(car)
	var effects := Effects.new()
	root.add_child(effects)
	await physics_frame
	car.prepare(10,0,0)
	var cold := car.brake_efficiency()
	car.brake_heat = 0.4
	var warm := car.brake_efficiency()
	car.brake_heat = 1.0
	check(warm>cold and cold>car.brake_efficiency(),"cold brakes and overheating both reduce torque")
	car.speed = 55
	car.wheel_grounded[0] = true
	car._long_speed[0] = 40
	car.spin[0] = 40/Car.WHEEL_RADIUS
	car.wheel_slide[0] = 2
	car.brake_pedal = 1
	car.wheel_contact[0] = Vector3(1,0,1)
	car.update_tread(0.25)
	effects.update_car(car)
	check(car.flat_spot[0]==0 and not effects.dust.has(car),"sideways scrub alone produces no lock smoke or flat spot")
	car.spin[0] = 0
	car.wheel_slide[0] = 0
	effects.hold[car][0] = 0
	car.wheel_normal[0] = Vector3.UP
	car.wheel_contact[0].z += 0.7
	car.update_tread(0.25)
	effects.update_car(car)
	check(effects.mark_pool_counts.has(1),"a locked tyre marks the road independently of the slide threshold")
	check(car.flat_spot[0]>0 and effects.dust[car].emitting and effects.dust[car].global_position.x==1,"locked tyre smokes at its contact patch")
	car.spin[0] = 40/Car.WHEEL_RADIUS
	car.update_tread(0.1)
	check(car.flat_strength>0 and is_equal_approx(car.flat_hz,40/(Car.WHEEL_RADIUS*TAU)),"thump follows wheel rotation after brake release")
	car.wheel_surface[0] = Car.GRAVEL
	car.update_tread(0.2)
	car.wheel_surface[0] = Car.ROAD
	car.update_tread(0.1)
	var dirty := car.tread_grip(0,0)
	check(car.grit>0 and car.debris[0]>0,"stones remain after returning to asphalt")
	car.update_tread(2.0)
	check(car.tread_grip(0,0)>dirty and car.grit==0 and car.flat_strength>0,"rolling cleans the tread but leaves the flat spot")
	car.wheel_surface[0] = Car.GRASS
	car.update_tread(0.2)
	check(car.debris[0]>0 and car.grit==0,"grass dirties the tread without the rattle of stones")
	car.wheel_surface[0] = Car.ROAD
	car.fit_new_tyres(car.compound)
	check(car.flat_strength==0 and car.flat_spot[0]==0 and car.brake_heat==1,"tyre service clears vibration and retains disc heat")
	car.wetness = 0.9
	effects.update_car(car)
	check(not effects.spray.has(car),"dry line suppresses spray")
	car.wheel_water[0] = 0.85
	effects.update_car(car)
	check(effects.spray[car].emitting,"wheel in standing water throws spray")
	car.wheel_grounded[0] = false
	effects.update_car(car)
	check(not effects.spray[car].emitting,"airborne wheels stop throwing spray")
	car.wheel_nodes[0].position.y = 0.38
	car.lane = 5
	effects.update_car(car,Vector3.ZERO,true)
	check(effects.spray[car].emitting,"remote wheel height and lane recover spray off line")
	car.lane = 0
	effects.update_car(car,Vector3.ZERO,true)
	check(not effects.spray[car].emitting,"remote dry line suppresses spray")
	car.wheel_grounded[0] = true
	car.wheel_surface[0] = Car.CURB
	car.spring[0] = 0.06
	effects.update_car(car)
	check(not effects.floor_spark_at.has(car),"kerb alone cannot trigger sparks")
	car.position.y = -0.09
	effects.update_car(car)
	check(effects.floor_spark_at.has(car),"skid contact triggers sparks")
	var replay := Replay.new()
	root.add_child(replay)
	replay.view = 1
	car.rpm = 6000
	car.delivered_load = 1
	replay.record([car],1.0/Replay.RATE)
	car.rpm = 9000
	car.delivered_load = 0
	car.impact = 0.8
	replay.record([car],1.0/Replay.RATE)
	car.rpm = 3000
	replay.play(null,[car])
	check(replay.motor.playing and replay.motor.pitch_scale==2 and replay.motor.volume_db>replay.coast.volume_db,"replay uses recorded RPM and load")
	replay.show_frame(1.0/Replay.RATE)
	check(replay.hit.playing and replay.motor.pitch_scale==3 and replay.coast.volume_db>replay.motor.volume_db,"replay follows impact and throttle lift")
	replay.stop()
	check(not replay.motor.playing and not replay.hit.playing,"replay voices stop on exit")
	replay.clear()
	car.speed = 60
	car.grit = 1
	car.rub = 0.7
	car.kerb_level = 0.2
	car.kerb_pitch = 1.5
	car.floor_struck_ms = Time.get_ticks_msec()
	replay.record([car],1.0/Replay.RATE)
	car.shifts += 1
	for k in range(2): replay.record([car],1.0/Replay.RATE)
	replay.play(null,[car])
	var heard := func(key: String) -> bool: return replay.surfaces[key].playing
	check(["wind","gravel","rub","kerb","floor"].all(heard) and not heard.call("grass"),"replay carries wind, stones, barrier, kerb and floor sounds")
	check(not replay.shift.playing,"a replay does not open with a gear change")
	replay.show_frame(1.0/Replay.RATE)
	check(replay.shift.playing,"replay sounds the recorded gear change")
	replay.stop()
	check(not replay.surfaces.values().any(func(voice: AudioStreamPlayer) -> bool: return voice.playing),"replay surface sounds stop on exit")
	car.grit = 0
	car.rub = 0
	car.kerb_level = 0
	var ahead := Car.doppler(Vector3(0,0,60),Vector3(0,0,-40))
	var behind := Car.doppler(Vector3(0,0,-60),Vector3(0,0,-40))
	check(ahead>1.1 and behind<0.92 and is_equal_approx(Car.doppler(Vector3(0,0,60),Vector3.ZERO),1.0),"a passing car's note falls as it goes by")
	check(Sound.gravel_sample().get_length()>0 and Sound.flat_sample().get_length()>0,"debris and flat spot audio generated")
	var race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://immersion_test.cfg"
	race.profile.persist = false
	race.profile.options.grid_size = 22
	root.add_child(race)
	race.profile.options.camera = 2
	race.profile.options.camera_shake = true
	race.countdown = 0
	race.grid_intro = 0
	var driver: Car = race.cars[0]
	driver.long_accel = -30
	driver.lateral_accel = 20
	driver.bump = 1
	race.update_camera(0.1,false)
	check(race.head_offset.z>0 and race.head_offset.x<0 and race.shake_offset.y>0.015,"onboard braking, lateral load and compression move the camera")
	driver.long_accel = 20
	race.update_camera(0.3,false)
	check(race.head_offset.z<0,"acceleration moves the viewpoint back")
	race.profile.options.camera_shake = false
	race.update_camera(0.1,false)
	check(race.head_offset==Vector3.ZERO and race.shake_offset==Vector3.ZERO,"camera switch suppresses movement")
	driver.flat_strength = 0.8
	driver.flat_hz = 20
	driver.speed = 42
	driver.grit = 1
	race.profile.options.effects = 1
	race.update_wind()
	check(race.flat_voice.pitch_scale==2 and race.gravel_voice.volume_db>-20,"surface audio tracks spin and stones")
	race.profile.options.effects = 0
	race.update_wind()
	check(race.flat_voice.volume_db<-80 and race.gravel_voice.volume_db<-80,"effects volume mutes tyre noise")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
