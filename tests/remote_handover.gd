extends SceneTree

# Cars driven at another computer, at Monza with three cars. First the rival AI drives car 1 and
# its states are recorded. Then, in the same race again, a player at another computer has taken
# car 1 between races: it waits on its grid slot, then follows the recorded states as they arrive
# 30 times a second, drawn a tenth of a second behind, while this computer times it and runs none
# of the rival AI's plans for it. When the states stop it carries on briefly, waits, and the
# rival AI takes it back and races on. A rival is also handed over and back mid-race. A car driven
# elsewhere is struck: it gives way, the car that struck it feels the hit, and it is drawn back to
# where its player has it, with no damage of its own here. A new field gives every car back to
# the AI. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const RemoteDriver := preload("res://src/race/remote_driver.gd")
const DT := 1.0/60
# Seconds of the AI's driving recorded, and when the remote player's states stop.
const RECORD := 30.0
const STOP := 20.0
# States reach this computer this long after they were sent, every other tick.
const LATENCY := 0.05
var failures := 0
var race: Race

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func lights_out() -> void:
	while race.countdown>0: await physics_frame

# Metres a car drives along its path in this many seconds.
func driven(car: Race.Car, seconds: float) -> float:
	var path := 0.0
	var last := car.global_position
	for t in range(roundi(seconds/DT)):
		await physics_frame
		path += car.global_position.distance_to(last)
		last = car.global_position
	return path

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.laps = 3
	race.profile.options.grid_size = 3
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	race.select_circuit("monza",false)
	await physics_frame
	check(race.drivers==PackedInt32Array([Race.Driver.LOCAL,Race.Driver.AI,Race.Driver.AI]),"the player drives car 0 and the rival AI the others")
	race.hand_to_remote(0)
	check(race.drivers[0]==Race.Driver.LOCAL,"the player's own car cannot be handed to another computer")
	unit_checks()
	var recording := await record()
	await remote_race(recording)
	await midrace_handover()
	await contact()
	await new_field()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

# Blending and carrying on, without a race.
func unit_checks() -> void:
	var buffer := RemoteDriver.new()
	var a := {"time":1.0,"pose":Transform3D(Basis(),Vector3(0,0,0)),"velocity":Vector3(0,0,10),"angular":Vector3.ZERO,"look":race.cars[1].look(),"rpm":5000.0,"gear":3,"throttle":1.0,"brake":0.0,"steer":0.0}
	var b := a.duplicate()
	b.time = 1.1
	b.pose = Transform3D(Basis(Vector3.UP,0.2),Vector3(0,0,1))
	buffer.push(b)
	buffer.push(a)
	var middle := buffer.sample(1.05)
	check((middle.pose as Transform3D).origin.is_equal_approx(Vector3(0,0,0.5)),"a state between two received ones is blended, whatever order they came in")
	check(is_equal_approx((middle.pose as Transform3D).basis.get_euler().y,0.1),"the heading is blended too")
	var ahead := buffer.sample(1.2)
	check(is_equal_approx((ahead.pose as Transform3D).origin.z,2.0),"past the newest state the car carries on at its speed")
	var waiting := buffer.sample(3.0)
	check(is_equal_approx((waiting.pose as Transform3D).origin.z,3.5) and (waiting.velocity as Vector3)==Vector3.ZERO,"after a quarter of a second without news it waits")

# The rival AI drives car 1 for RECORD seconds from the lights.
func record() -> Dictionary:
	race.start_session("race")
	await lights_out()
	var states: Array[Dictionary] = []
	var stations := PackedFloat32Array()
	var travelled := 0.0
	# Car 2 with the AI in car 1, to compare with the race where car 1 is remote.
	var other_path := 0.0
	var other_last := race.cars[2].global_position
	while race.elapsed<RECORD:
		await physics_frame
		var state := race.cars[1].snapshot(race.elapsed)
		if not states.is_empty(): travelled += (state.pose as Transform3D).origin.distance_to((states[-1].pose as Transform3D).origin)
		states.append(state)
		stations.append(race.cars[1].s)
		if race.elapsed<STOP+1.0:
			other_path += race.cars[2].global_position.distance_to(other_last)
		other_last = race.cars[2].global_position
	print("recorded %d states, %.0f m; car 2 drove %.0f m in the first %.0f s" % [states.size(),travelled,other_path,STOP+1.0])
	check(travelled>1000.0,"the rival AI drives car 1 well away from the grid")
	return {"states":states,"stations":stations,"other_path":other_path}

func remote_race(recording: Dictionary) -> void:
	var states: Array[Dictionary] = recording.states
	var stations: PackedFloat32Array = recording.stations
	# A player at another computer takes car 1 between races.
	race.hand_to_remote(1)
	race.start_session("race")
	var car := race.cars[1]
	check(race.is_remote(1) and not car.freeze and car.gravity_scale==0.0,"the remote player's car can be pushed, and has no gravity of its own, from the new session's start")
	await physics_frame
	var grid := car.global_position
	check(grid.distance_to((states[0].pose as Transform3D).origin)<0.5,"it waits on its own grid slot")
	await lights_out()
	var sent := 0
	var worst := 0.0
	var worst_station := 0.0
	var other := race.cars[2]
	var other_path := 0.0
	var other_last := other.global_position
	var touches := 0
	other.touched.connect(func(body: Node) -> void: if body==car: touches += 1)
	while race.elapsed<STOP+1.0:
		# States arrive LATENCY after they were sent, 30 times a second, until STOP.
		while sent<states.size() and float(states[sent].time)<=minf(race.elapsed-LATENCY,STOP):
			race.receive_remote(1,states[sent])
			sent += 2
		await physics_frame
		other_path += other.global_position.distance_to(other_last)
		other_last = other.global_position
		# The car chases the state drawn for this tick, and the physics step then carries it one
		# tick on, as it does every car: it stands where the state one tick later has it.
		var shown := race.elapsed-Race.REMOTE_DELAY+DT
		var k := roundi((shown-float(states[0].time))/DT)
		if shown>0.2 and shown<STOP-0.1 and k>=1 and k<states.size() and absf(float(states[k].time)-shown)<DT*0.5:
			worst = maxf(worst,car.global_position.distance_to((states[k].pose as Transform3D).origin))
			# In the slow chicanes a few centimetres across the road move the measured progress
			# by most of a metre; the car's lap times come from its own computer.
			worst_station = maxf(worst_station,absf(wrapf(car.s-stations[k],-race.track.length_m/2,race.track.length_m/2)))
	print("drawn %.3f m from the recorded path at worst; timed %.2f m from the recorded station at worst" % [worst,worst_station])
	check(worst<0.25,"the car is drawn on the path its player drove, a tenth of a second behind")
	check(worst_station<1.0,"this computer measures its progress round the lap from where it is drawn")
	check(race.mistakes[1]==0 and not race.pit_called[1] and race.pit_phase[1]==0,"none of the rival AI's plans run for it")
	print("the other rival drove %.0f m meanwhile, against %.0f m with the AI in car 1; %d contacts with car 1" % [other_path,recording.other_path,touches])
	check(other_path>float(recording.other_path)*0.9,"the other rival races on as it does beside the AI")
	# The states stopped at STOP: the car carried on a little, then waited.
	var held := car.global_position
	await physics_frame
	var newest: Dictionary = race.remotes[1].states[-1]
	var beyond := (newest.pose as Transform3D).origin.distance_to(car.global_position)
	var speed := (newest.velocity as Vector3).length()
	print("waiting %.1f m past the last state received, at %.0f m/s then" % [beyond,speed])
	check(car.global_position.distance_to(held)<0.01 and absf(beyond-speed*RemoteDriver.EXTRAPOLATE)<speed*0.05+0.5,"without news it carries on a quarter of a second, then waits")
	# Its player has gone: the rival AI drives on.
	race.hand_to_ai(1)
	check(race.is_ai(1) and not car.freeze and car.freeze_mode==RigidBody3D.FREEZE_MODE_STATIC,"the rival AI takes the car back")
	check(car.linear_velocity.distance_to(newest.velocity)<0.5,"at the speed last received for it")
	var recoveries := race.clocks[1].recoveries
	var path := await driven(car,15.0)
	print("rival AI drove %.0f m in 15 s after taking over, at %.0f m/s" % [path,car.speed])
	check(path>700.0 and car.speed>20.0,"and races on")
	check(race.clocks[1].recoveries==recoveries and race.clocks[1].retired.is_empty(),"without leaving the track")

# A racing rival is handed to another computer and straight back.
func midrace_handover() -> void:
	var car := race.cars[2]
	var speed := car.speed
	race.hand_to_remote(2)
	check(race.is_remote(2) and not car.freeze and car.gravity_scale==0.0,"a rival's car can be handed over mid-race")
	for t in range(60): await physics_frame
	var held := car.global_position
	for t in range(10): await physics_frame
	check(car.global_position.distance_to(held)<0.01,"with no states it waits where it was drawn")
	race.hand_to_ai(2)
	var recoveries := race.clocks[2].recoveries
	var path := await driven(car,10.0)
	print("mid-race: handed over at %.0f m/s; rival AI then drove %.0f m in 10 s" % [speed,path])
	check(path>300.0 and car.speed>20.0 and race.clocks[2].recoveries==recoveries,"and back to the rival AI, which races on")

# The player's car, standing on the grid all race, is sent at 12 m/s into a rival driven
# elsewhere, whose player holds it still 6 m ahead.
func contact() -> void:
	var car := race.cars[2]
	var player := race.cars[0]
	race.hand_to_remote(2)
	var spot := Transform3D(player.global_basis,player.global_position+player.global_basis.z*6.0)
	var still: Dictionary = car.snapshot(race.race_clock())
	still.pose = spot
	still.velocity = Vector3.ZERO
	still.angular = Vector3.ZERO
	race.receive_remote(2,still)
	for t in range(30): await physics_frame
	check(car.global_position.distance_to(spot.origin)<0.05,"the rival driven elsewhere stands where its player holds it")
	player.linear_velocity = player.global_basis.z*12.0
	var pushed := 0.0
	var slowest := 12.0
	for t in range(60):
		await physics_frame
		pushed = maxf(pushed,car.global_position.distance_to(spot.origin))
		slowest = minf(slowest,player.linear_velocity.dot(player.global_basis.z))
	print("struck: pushed %.2f m at most; the striking car slowed to %.1f m/s" % [pushed,slowest])
	check(pushed>0.1,"it gives way when struck")
	check(slowest<8.0,"the car that strikes it feels the hit")
	# Pulled apart, the two cars no longer touch, and the struck car goes back.
	player.global_position -= player.global_basis.z*4.0
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	for t in range(60): await physics_frame
	check(car.global_position.distance_to(spot.origin)<0.1,"then it is drawn back to where its player has it (%.2f m off)" % car.global_position.distance_to(spot.origin))
	check(car.damage_text()=="" and not car.needs_repair(),"its damage is its own computer's to judge")
	race.hand_to_ai(2)

# A new field starts with the rival AI in every car but the player's.
func new_field() -> void:
	race.hand_to_remote(1)
	race.profile.options.grid_size = 4
	race.start_session("race")
	check(race.drivers==PackedInt32Array([Race.Driver.LOCAL,Race.Driver.AI,Race.Driver.AI,Race.Driver.AI]),"a new field gives every car back to the rival AI")
	var kinematic := false
	for car in race.cars: kinematic = kinematic or car.freeze_mode==RigidBody3D.FREEZE_MODE_KINEMATIC
	check(not kinematic,"and none stays a frozen remote car")
	await lights_out()
	for t in range(120): await physics_frame
	check(race.cars[1].speed>5.0,"the car the remote player had is driven by the AI again")
