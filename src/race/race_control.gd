extends Node3D

# Race control: hazards on the circuit and the flags they bring. A hazard is a stopped or
# retired car, or wing debris on the road; each one shows waving yellow flags from 200 m
# before it to 30 m after it, where no car may pass another. In a race, a car that retires
# from an accident brings out the safety car, and one stuck in a gravel trap the virtual
# safety car. Wing debris can puncture a tyre that runs over it until marshals clear it.

const Car := preload("res://src/car/car.gd")
const Track := preload("res://src/tracks/track.gd")
const Tyres := preload("res://src/car/tyres.gd")

enum { GREEN, VSC, SAFETY_CAR }
# The yellow zone around a hazard, in metres before and after it.
const YELLOW_BEFORE := 200.0
const YELLOW_AFTER := 30.0
# Seconds until marshals have cleared debris, a car that stopped, and a crashed car.
const DEBRIS_CLEAR := 30.0
const CAR_CLEAR := 25.0
const CRASH_CLEAR := 40.0
# Under the virtual safety car each car must stay slower than this share of the circuit's
# target speed (never below VSC_LEAST m/s); the driver's delta starts at VSC_DELTA_START
# seconds and one penalty follows when it drops below VSC_DELTA_LIMIT. The VSC ending phase
# lasts VSC_ENDING seconds.
const VSC_SHARE := 0.6
const VSC_LEAST := 16.0
const VSC_DELTA_START := 1.5
const VSC_DELTA_MOST := 2.0
const VSC_DELTA_LIMIT := -1.0
const VSC_ENDING := 5.0
# Cruise speed follows the circuit plan, capped in slow bends.
const SC_SHARE := 0.6
const SC_SLOWEST := 16.0
const SC_FASTEST := 45.0
const SC_CORNER := 0.75
const SC_ACCEL := 8.0
# It plans its braking at SC_BRAKE m/s² over the whole stopping distance. It watches cars up
# to SC_LOOK metres ahead: one in its path it follows, stopping SC_ROOM metres behind it
# (centre to centre) with SC_REACTION seconds to react; one slower than SLOW_CAR it drives
# around SC_PASS_LANE metres to the side. A car more than SC_PATH metres to the side is out
# of its path.
const SC_BRAKE := 5.0
const SC_LOOK := 150.0
const SC_ROOM := 9.0
const SC_REACTION := 0.3
const SC_PASS_LANE := 3.4
const SC_PATH := 2.6
# Rivals drive at these shares of their pace: catching the queue behind the safety car, and
# through a yellow zone.
const SC_FIELD_SHARE := 0.8
const YELLOW_SHARE := 0.88
# Under a rival's tyre wear this, a stop under the safety car or VSC is not worth it.
const CHEAP_STOP_WEAR := 0.30
# A pass counts when the cars are this close; a car slower than SLOW_CAR m/s may be passed.
const PASS_WINDOW := 30.0
const SLOW_CAR := 8.0
# A wheel within DEBRIS_REACH metres of a debris piece punctures with this chance, once per
# wheel and piece.
const DEBRIS_REACH := 0.5
const DEBRIS_PUNCTURE := 0.35

var race: Node
var state := GREEN
# The safety car or VSC is ending: it comes in this lap, or racing resumes after VSC_ENDING.
var ending := false
var ending_at := 0.0
# Hazards: {s, lane, until, kind ("car" or "debris"), car (index or -1), flag (Node3D)}.
var hazards: Array[Dictionary] = []
# Debris: {pieces (Array of Node3D), until, struck (Dictionary)}.
var debris: Array[Dictionary] = []
var vsc_delta := VSC_DELTA_START
var vsc_penalised := false
# The safety car, kinematic, with its station, speed and lane; it has gone into the pit lane
# once gone is true, and racing resumes when the leader next crosses the line.
var safety_car := AnimatableBody3D.new()
var lamp_bar: MeshInstance3D
var lamp_on := StandardMaterial3D.new()
var lamp_off := StandardMaterial3D.new()
var sc_s := 0.0
var sc_speed := 0.0
var sc_lane := 0.0
# Metres beside its line the safety car drives to go around a stopped car.
var sc_offset := 0.0
var sc_gone := false
var sc_entering := false
var exiting := false
var returning := false
var collected_at := -1.0
var ready_since := -1.0
var first_restart_line := 0.0

# Count the lap ending at the first timing line after deployment, excluding the grid start.
func return_lap() -> int:
	return 1+roundi((next_line(sc_s)-first_restart_line)/length_m())

func earliest_return() -> int:
	return 2 if race.race_laps>=21 else 1

func latest_return() -> int:
	return 1 if race.race_laps<=5 else earliest_return()+1

var restart_lines := {}
var return_due := {}
var stopped_since := {}
var released := {}
# A driver past the safety car can catch the tail but cannot pass it.
var catching_tail := {}
var catch_until := 0.0
var wave_done := false
var wave_until := 0.0
var player_gap := INF
var closing_warned := false
var strategy_at := 0.0
var stop_lights: Array[MeshInstance3D] = []
var beacon := OmniLight3D.new()
var motor := AudioStreamPlayer3D.new()
var brake_mat := StandardMaterial3D.new()

func clear_train() -> void:
	stopped_since.clear()
	catching_tail.clear()
	restart_lines.clear()
	released.clear()
	return_due.clear()
	wave_done = false
	exiting = false
	returning = false
	player_gap = INF
	closing_warned = false
	collected_at = -1.0
	ready_since = -1.0
	strategy_at = 0.0
# The leader's lap when racing last resumed after a safety car or VSC (Manual Override waits
# two laps after it).
var restart_lap := -100
var passed_sc: Dictionary = {}
var previous_s := PackedFloat32Array()
var rng := RandomNumberGenerator.new()
var active_layer := 1

func set_active_layer(layer: int) -> void:
	active_layer = layer
	_apply_layer(self,layer)

static func _apply_layer(node: Node, layer: int) -> void:
	if node is VisualInstance3D:
		node.layers = layer
	for child in node.get_children():
		_apply_layer(child,layer)

func _ready() -> void:
	build_safety_car()
	add_child(safety_car)
	hide_safety_car()
	rng.seed = 7

func build_safety_car() -> void:
	safety_car.sync_to_physics = false
	safety_car.add_to_group(Track.BARRIER_GROUP)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.95,1.2,4.6)
	shape.shape = box
	shape.position.y = 0.7
	safety_car.add_child(shape)
	part(Vector3(1.95,0.62,4.6),Vector3(0,0.55,0),Color("#c9ccd2"))
	part(Vector3(1.6,0.48,2.1),Vector3(0,1.08,-0.35),Color("#2a3038"))
	part(Vector3(1.97,0.10,4.62),Vector3(0,0.42,0),Color("#1f5f9e"))
	for x in [-0.86,0.86]:
		for z in [-1.45,1.45]:
			var wheel := MeshInstance3D.new()
			var tire := CylinderMesh.new()
			tire.top_radius = 0.34
			tire.bottom_radius = 0.34
			tire.height = 0.26
			tire.radial_segments = 12
			tire.rings = 0
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color("#1d1e21")
			tire.material = rubber
			wheel.mesh = tire
			wheel.rotation.z = PI/2
			wheel.position = Vector3(x,0.34,z)
			safety_car.add_child(wheel)
	lamp_on.albedo_color = Color("#ffb21e")
	lamp_on.emission_enabled = true
	lamp_on.emission = Color("#ff9d00")
	lamp_on.emission_energy_multiplier = 3.0
	lamp_off.albedo_color = Color("#7a5a20")
	lamp_bar = part(Vector3(1.2,0.12,0.26),Vector3(0,1.38,-0.4),Color.WHITE)
	lamp_bar.material_override = lamp_on
	part(Vector3(1.82,0.08,0.32),Vector3(0,1.02,-2.10),Color("#161f29"))
	part(Vector3(1.45,0.2,0.06),Vector3(0,0.52,2.31),Color("#111721"))
	brake_mat.albedo_color = Color.RED
	brake_mat.emission_enabled = true
	brake_mat.emission = Color.RED
	brake_mat.emission_energy_multiplier = 4.0
	for side in [-1,1]:
		part(Vector3(0.11,0.25,0.14),Vector3(side*0.64,0.92,-2.1),Color.BLACK)
		part(Vector3(0.5,0.12,0.08),Vector3(side*0.68,0.74,2.31),Color.WHITE)
		part(Vector3(0.21,0.12,0.23),Vector3(side*1.0,1.0,0.54),Color.BLACK)
		stop_lights.append(part(Vector3(0.62,0.14,0.08),Vector3(side*0.62,0.74,-2.31),Color("#800610")))
	beacon.position = Vector3(0,1.58,-0.4)
	beacon.light_color = Color("#ff9800")
	beacon.omni_range = 9.0
	beacon.light_energy = 5.0
	safety_car.add_child(beacon)
	motor.max_distance = 100.0
	motor.unit_size = 6.0
	safety_car.add_child(motor)

func part(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	piece.mesh = mesh
	piece.position = at
	safety_car.add_child(piece)
	return piece

func hide_safety_car() -> void:
	motor.stop()
	safety_car.visible = false
	safety_car.collision_layer = 0
	safety_car.collision_mask = 0
	safety_car.position = Vector3(0,-200,0)

func reset() -> void:
	for hazard in hazards:
		if is_instance_valid(hazard.flag): hazard.flag.queue_free()
		if hazard.has("crew"): hazard.crew.queue_free()
	hazards.clear()
	for heap in debris:
		for piece in heap.pieces:
			if is_instance_valid(piece): piece.queue_free()
	debris.clear()
	state = GREEN
	clear_train()
	ending = false
	sc_gone = false
	sc_entering = false
	passed_sc.clear()
	previous_s.clear()
	restart_lap = -100
	vsc_delta = VSC_DELTA_START
	vsc_penalised = false
	hide_safety_car()
	rng.seed = 7

# Seconds a retired car stays where it stopped before marshals have taken it away.
static func clear_after(reason: String) -> float:
	return CRASH_CLEAR if reason=="accident" else CAR_CLEAR

func racing_session() -> bool:
	return race.mode=="race" or race.mode=="sprint"

func length_m() -> float:
	return race.track.length_m

# Whether station s lies in a yellow zone.
func yellow_at(s: float) -> bool:
	var half := length_m()/2
	for hazard in hazards:
		var d := wrapf(s-float(hazard.s),-half,half)
		if d>=-YELLOW_BEFORE and d<=YELLOW_AFTER: return true
	return false

# Whether a car at station s may not pass another racing car.
func no_passing(s: float) -> bool:
	return state!=GREEN or yellow_at(s)

func safety_car_out() -> bool:
	return state==SAFETY_CAR and safety_car.visible and not sc_gone and not exiting

# The fastest a car may drive at station s under the virtual safety car, in m/s.
func vsc_speed(s: float) -> float:
	return maxf(VSC_LEAST,VSC_SHARE*race.track.target_speed(s))

# A rival's target speed under the flags, from the speed it would otherwise drive at.
func rival_speed(s: float, target: float) -> float:
	if state==VSC: target = minf(target,vsc_speed(s))
	elif state==SAFETY_CAR and not sc_gone: target *= SC_FIELD_SHARE
	if yellow_at(s): target *= YELLOW_SHARE
	return target

func leader(on_track := false) -> int:
	var best := -1
	for i in range(race.cars.size()):
		var car: Car = race.cars[i]
		if not car.visible or race.clocks[i].out_of_race(): continue
		if on_track and race.pit_phase[i]!=0: continue
		if best<0 or car.s>race.cars[best].s: best = i
	return best

# A car retired: it is a hazard until cleared, and in a race an accident brings out the
# safety car and a car stuck in the gravel the virtual safety car. Not on the last lap: then
# the yellow flags are enough.
func car_retired(i: int) -> void:
	if not racing_session(): return
	var car: Car = race.cars[i]
	var reason: String = race.clocks[i].retired
	add_hazard(car.s,car.lane,clear_after(reason),"car",i)
	if race.mode!="race": return
	var first := leader()
	var last_lap: bool = first<0 or race.clocks[first].lap>=race.race_laps
	if last_lap: return
	if reason=="accident" and absf(car.lane)<=race.track.edge_at(car.s,car.lane)+2.0: deploy(SAFETY_CAR)
	elif reason in ["beached","accident"]: deploy(VSC)

# Allow a mechanical retirement time to pull off before judging obstruction.
func assess_stopped() -> void:
	if race.mode!="race" or hazards.is_empty() or state==SAFETY_CAR: return
	var blocked := 0
	for hazard in hazards:
		if hazard.car<0 or absf(hazard.lane)>race.track.edge_at(hazard.s,hazard.lane): continue
		var car: Car = race.cars[hazard.car]
		if not car.visible or car.speed>2.0 or race.elapsed-race.clocks[hazard.car].retired_at<2.0: continue
		blocked += 1
		if absf(car.lane-race.track.line_at(car.s))<2.6: blocked += 1
	if blocked==0: return
	var first := leader()
	if first<0 or race.clocks[first].lap>=race.race_laps: return
	if blocked>=2: deploy(SAFETY_CAR)
	elif state==GREEN: deploy(VSC)

func add_hazard(s: float, lane: float, clear: float, kind: String, car := -1) -> void:
	var flag := yellow_flag()
	add_child(flag)
	hazards.append({"s":s,"lane":lane,"until":race.elapsed+clear,"kind":kind,"car":car,"flag":flag})
	if kind=="car":
		var crew := Node3D.new()
		add_child(crew)
		hazards.back().crew = crew
		for x in [-0.55,0.55]:
			for piece in [Vector3(0.44,1.4,0.34),Vector3(0.29,0.29,0.29),Vector3(0.46,0.12,0.36)]:
				var mesh := BoxMesh.new()
				mesh.size = piece
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color("#ff601a") if piece.y>1.0 else Color.WHITE
				mesh.material = mat
				var body := MeshInstance3D.new()
				body.mesh = mesh
				body.layers = active_layer
				body.position = Vector3(x,0.7 if piece.y>1.0 else (1.55 if piece.y>0.2 else 1.12),0)
				crew.add_child(body)
	place_flag(hazards[hazards.size()-1])

# A marshal's waving yellow flag on a pole.
func yellow_flag() -> Node3D:
	var flag := Node3D.new()
	var pole := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.08,3.0,0.08)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color("#b9b5a6")
	mesh.material = grey
	pole.mesh = mesh
	pole.position = Vector3(0,1.5,0)
	pole.layers = active_layer
	flag.add_child(pole)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("#ffd400")
	cloth.emission_enabled = true
	cloth.emission = Color("#ffd400")
	cloth.emission_energy_multiplier = 0.4
	for x in range(4):
		var strip := MeshInstance3D.new()
		var piece := BoxMesh.new()
		piece.size = Vector3(0.26,0.8,0.05)
		piece.material = cloth
		strip.mesh = piece
		strip.position = Vector3(0.17+x*0.25,2.55,0.08*sin(x*1.4))
		strip.layers = active_layer
		flag.add_child(strip)
	return flag

func place_flag(hazard: Dictionary) -> void:
	var at: float = float(hazard.s)-YELLOW_BEFORE
	var track: Track = race.track
	var flag: Node3D = hazard.flag
	if hazard.kind=="car":
		var crew: Node3D = hazard.crew
		var left: float = hazard.until-race.elapsed
		crew.visible = left<10.0
		if crew.visible:
			var side := 1.0 if hazard.lane>=0 else -1.0
			var distance := track.edge_at(hazard.s-3.0,side)+2.0+minf(4.0,absf(left-5.0))
			crew.position = track.road(hazard.s-3.0,side*distance)+Vector3.UP*0.04
			crew.rotation.y = race.elapsed*0.8
	flag.position = track.road(at,-track.edge_at(at,-1)-2.6)
	var ahead := track.direction(at)
	flag.rotation.y = atan2(-ahead.x,-ahead.z)+0.5*sin(race.elapsed*7.0)

func deploy(kind: int) -> void:
	if kind==SAFETY_CAR:
		if state==SAFETY_CAR and not sc_gone:
			ending = false
			sc_entering = false
			return
		clear_train()
		# Car positions for this tick were driven under the previous flag.
		# Record the completed order after every car has updated its progress.
		if state==GREEN: previous_s.clear()
		vsc_delta = VSC_DELTA_START
		vsc_penalised = false
		state = SAFETY_CAR
		ending = false
		sc_gone = false
		sc_entering = false
		passed_sc.clear()
		send_out_safety_car()
		race.notify_driver("SAFETY CAR · reduce speed and hold position")
	else:
		if state==SAFETY_CAR: return
		if state!=VSC:
			vsc_delta = VSC_DELTA_START
			vsc_penalised = false
			race.notify_driver("VIRTUAL SAFETY CAR · keep the delta positive")
		state = VSC
		ending = false

# Hold in the pit lane for the leader when the incident is mid-lap.
func send_out_safety_car() -> void:
	var first := maxi(0,leader())
	var track: Track = race.track
	var start_station: float = race.cars[first].s
	first_restart_line = next_line(maxf(Track.LINE,start_station))
	var exit_s := Track.LINE+track.pit_to
	sc_s = start_station+fposmod(exit_s-start_station,length_m())-track.pit_taper
	if sc_s<start_station+20.0: sc_s += length_m()
	sc_lane = track.pit_lane_at(track.pit_progress(sc_s))
	sc_offset = 0.0
	sc_speed = Track.PIT_SPEED
	exiting = true
	safety_car.visible = true
	safety_car.collision_layer = 0
	if DisplayServer.get_name()!="headless" and race.profile.options.engine>0:
		if motor.stream==null: motor.stream = preload("res://src/car/motor_sound.gd").engine_sample(true,true)
		motor.play()
	pose_sc(false)
	safety_car.reset_physics_interpolation()

func pose_sc(braking: bool) -> void:
	var track: Track = race.track
	var up := track.surface_up(sc_s)
	safety_car.global_transform = Transform3D(Basis.looking_at(track.direction(sc_s),up,true),track.road(sc_s,sc_lane)+up*0.02)
	beacon.visible = not ending and not returning and fmod(race.elapsed,0.5)<0.25
	lamp_bar.material_override = lamp_on if beacon.visible else lamp_off
	for light in stop_lights: light.material_override = brake_mat if braking else null
	if motor.playing:
		motor.pitch_scale = 0.48+sc_speed*0.012
		motor.volume_db = linear_to_db(float(race.profile.options.engine)*0.45)

func drive_pit(dt: float) -> void:
	var track: Track = race.track
	if exiting:
		var first := leader(true)
		if first<0: return
		var distance: float = sc_s-race.cars[first].s
		if distance>260.0: return
		if distance<12.0:
			sc_s += length_m()
			return
	sc_speed = move_toward(sc_speed,Track.PIT_SPEED,15.0*dt)
	sc_s += sc_speed*dt
	var d := track.pit_progress(sc_s)
	sc_lane = track.pit_lane_at(minf(d,track.pit_length()))
	if exiting and d>=track.pit_length():
		for car: Car in race.cars:
			if car.visible and absf(wrapf(car.s-sc_s,-length_m()/2,length_m()/2))<14.0:
				sc_s -= sc_speed*dt
				return
		exiting = false
		safety_car.collision_layer = 2
	elif returning and d>=track.pit_taper:
		returning = false
		hide_safety_car()
		return
	pose_sc(returning)

func sc_target(s: float) -> float:
	var target: float = race.track.target_speed(s)
	return minf(clampf(SC_SHARE*target,SC_SLOWEST,SC_FASTEST),SC_CORNER*target)

# The fastest the safety car may go at station s from the given speed and still brake at
# SC_BRAKE to its target speed everywhere within its stopping distance, in m/s.
func sc_planned(s: float, speed: float) -> float:
	var best := sc_target(s)
	var reach := speed*speed/(2.0*SC_BRAKE)+10.0
	var d := 5.0
	while d<=reach:
		var target := sc_target(s+d)
		best = minf(best,sqrt(target*target+2.0*SC_BRAKE*d))
		d += 5.0
	return best

# Sets sc_offset to drive around the nearest car stopped or crawling on the safety car's line,
# and returns the fastest the safety car may go and still stop behind the nearest car in its
# path, in m/s (INF when its path is clear).
func sc_traffic_limit() -> float:
	var track: Track = race.track
	var half := length_m()/2
	# A stopped car still counts until the safety car is a car's length past it, so it does
	# not swing back into it.
	var nearest_slow := INF
	var offset := 0.0
	for car: Car in race.cars:
		if not car.visible or car.speed>=SLOW_CAR: continue
		var along := wrapf(car.s-sc_s,-half,half)
		if along<=-6.0 or along>SC_LOOK or along>=nearest_slow: continue
		var line := track.line_at(car.s)
		if absf(car.lane-line)>=SC_PATH: continue
		var chosen := NAN
		for lane in [car.lane+SC_PASS_LANE,car.lane-SC_PASS_LANE]:
			if absf(lane)<=track.edge_at(car.s,lane)-Track.LINE_MARGIN and (is_nan(chosen) or absf(lane-line)<absf(chosen-line)): chosen = lane
		if is_nan(chosen): continue
		nearest_slow = along
		offset = chosen-line
	sc_offset = offset
	var limit := INF
	var reaction := 10.0*SC_REACTION
	for car: Car in race.cars:
		if not car.visible: continue
		var along := wrapf(car.s-sc_s,-half,half)
		if along<=0.0 or along>SC_LOOK: continue
		# Close by, the path is where the safety car is now; farther on, where it is heading.
		var path := lerpf(sc_lane,track.line_at(car.s)+sc_offset,clampf(along/40.0,0.0,1.0))
		if absf(car.lane-path)>=SC_PATH: continue
		var ahead_speed := maxf(car.speed,0.0)
		var room := along-SC_ROOM
		limit = minf(limit,maxf(0.0,sqrt(maxf(0.0,reaction*reaction+ahead_speed*ahead_speed+20.0*room))-reaction))
	return limit

func move_safety_car(dt: float) -> void:
	var track: Track = race.track
	if exiting:
		drive_pit(dt)
		return
	var traffic := sc_traffic_limit()
	var wanted := minf(sc_planned(sc_s,sc_speed),traffic)
	if not ending: wanted = minf(wanted,32.0 if collected_at<0 else 38.0)
	if not catching_tail.is_empty(): wanted = minf(wanted,26.0)
	if race.line_wetness>0.1: wanted = minf(wanted,32.0)
	if sc_entering: wanted = minf(wanted,sqrt(Track.PIT_SPEED**2+20.0*maxf(0.0,-track.pit_approach(sc_s))))
	var braking := wanted<sc_speed-0.1
	# It brakes harder than it plans to, so it keeps to the plan.
	var braking_rate := 15.0 if traffic<=wanted or sc_entering else SC_BRAKE*1.1
	sc_speed = move_toward(sc_speed,wanted,(SC_ACCEL if wanted>sc_speed else braking_rate)*dt)
	sc_s += sc_speed*dt
	var lane := track.clamp_lane(sc_s,track.line_at(sc_s)+sc_offset)
	if ending:
		# It comes in at the pit entry: across to the pit lane's side, then off the circuit.
		var d := track.pit_approach(sc_s)
		if d>-100.0 and d<-20.0: sc_entering = true
		if sc_entering:
			lane = lerpf(lane,track.pit_join*track.pit_side,smoothstep(-100.0,-20.0,d))
			if d>=0.0 and d<track.pit_length():
				sc_gone = true
				returning = true
				safety_car.collision_layer = 0
				sc_lane = track.pit_lane_at(d)
				pose_sc(true)
				race.notify_driver("SAFETY CAR - leader controls the pace")
				return
	sc_lane = move_toward(sc_lane,lane,dt*3.0)
	pose_sc(braking)

# Metres from a car to the safety car ahead of it; INF when it is not out or is behind.
func gap_to_safety_car(car: Car) -> float:
	if not safety_car_out(): return INF
	var gap := wrapf(sc_s-car.s,-length_m()/2,length_m()/2)
	return gap if gap>0.0 else INF

func update(dt: float) -> void:
	var elapsed: float = race.elapsed
	# Hazards follow a retired car until it stops; marshals clear them in time.
	for k in range(hazards.size()-1,-1,-1):
		var hazard: Dictionary = hazards[k]
		if hazard.car>=0 and race.cars[hazard.car].visible:
			hazard.s = race.cars[hazard.car].s
			hazard.lane = race.cars[hazard.car].lane
		if elapsed>=float(hazard.until):
			if is_instance_valid(hazard.flag): hazard.flag.queue_free()
			if hazard.has("crew"): hazard.crew.queue_free()
			hazards.remove_at(k)
		else: place_flag(hazard)
	update_debris(elapsed)
	if returning: drive_pit(dt)
	assess_stopped()
	if racing_session():
		var previous_sc_s := sc_s
		update_flags(dt)
		judge_passes(previous_sc_s)

func update_flags(dt: float) -> void:
	var elapsed: float = race.elapsed
	var first := leader(true)
	match state:
		VSC:
			var player: Car = race.cars[0]
			# The delta is the player's to keep; spectating, no one at this computer drives.
			if not race.spectate and not race.clocks[0].out_of_race() and race.pit_phase[0]==0:
				vsc_delta = minf(vsc_delta+dt*(1.0-player.speed/vsc_speed(player.s)),VSC_DELTA_MOST)
				if vsc_delta<VSC_DELTA_LIMIT and not vsc_penalised:
					vsc_penalised = true
					race.add_penalty(0,"VSC delta")
			if not hazards.is_empty(): ending = false
			elif not ending:
				ending = true
				ending_at = elapsed
				race.notify_driver("VSC ENDING")
			elif ending and elapsed-ending_at>=VSC_ENDING:
				go_green()
		SAFETY_CAR:
			if not sc_gone:
				move_safety_car(dt)
				update_train(first,dt)
			elif first>=0 and hazards.is_empty() and crossed_line(first):
				for i in range(race.cars.size()):
					if i!=first and eligible(i) and not crossed_line(i):
						restart_lines[i] = next_line(race.cars[i].s)
				go_green()
	if state!=GREEN and elapsed>=strategy_at:
		strategy_at = elapsed+1.0
		stops_under_flags()

func eligible(i: int) -> bool:
	return race.cars[i].visible and not race.clocks[i].out_of_race() and race.pit_phase[i]==0

func next_line(s: float) -> float:
	return s+length_m()-fposmod(s-Track.LINE,length_m())

func crossed_line(i: int) -> bool:
	return previous_s.size()>i and race.cars[i].s>=next_line(previous_s[i]) and race.cars[i].s-previous_s[i]<5.0

func restricted(i: int, s: float) -> bool:
	return restart_lines.has(i) or (no_passing(s) and not released.has(i))

func stranded(i: int) -> bool:
	return stopped_since.has(i) and race.elapsed-stopped_since[i]>3.0

func update_train(first: int, dt: float) -> void:
	for i in range(race.cars.size()):
		if race.cars[i].speed>0.5 or not eligible(i): stopped_since.erase(i)
		elif not stopped_since.has(i): stopped_since[i] = race.elapsed
	if first<0 or sc_gone: return
	var lead: Car = race.cars[first]
	var gap := gap_to_safety_car(lead)
	var now: float = race.elapsed
	if gap<40.0 and collected_at<0:
		collected_at = now
		race.notify_driver("SAFETY CAR - field forming")
	if not race.watching() and eligible(0):
		var player: Car = race.cars[0]
		player_gap = gap_to_safety_car(player)
		for j in range(1,race.cars.size()):
			if eligible(j):
				player_gap = minf(player_gap,fposmod(race.cars[j].s-player.s,length_m()))
		if not ending and not released.has(0) and not catching_tail.has(0) and (collected_at<0 or player_gap>40.0):
			var limit := maxf(VSC_LEAST,rival_speed(player.s,race.track.target_speed(player.s)))
			vsc_delta = minf(VSC_DELTA_MOST,vsc_delta+dt*(1.0-player.speed/limit))
			if vsc_delta<0 and not closing_warned:
				closing_warned = true
				race.notify_driver("SAFETY CAR - reduce speed")
			if vsc_delta<VSC_DELTA_LIMIT and not vsc_penalised:
				vsc_penalised = true
				race.add_penalty(0,"safety car delta")
	if not hazards.is_empty():
		ready_since = -1.0
		released.clear()
		catching_tail.clear()
		if not sc_entering: ending = false
		return
	if ending or exiting: return
	var approach: float = race.track.pit_approach(sc_s)
	var lap := return_lap()
	var last_window: bool = lap>=latest_return() or race.clocks[first].lap==race.race_laps-1
	# Leave a clear stretch for the lights-out signal before steering towards the pits.
	# On the last available approach, stragglers cannot delay another lap.
	var due: bool = last_window and approach>=-500.0 and approach<=-160.0
	if collected_at<0 and not due: return
	# Only release lapped traffic trapped in the train, on a clear course.
	if race.race_laps>10 and not wave_done and not last_window and race.clocks[first].lap<race.race_laps-1:
		wave_done = true
		wave_until = now+30.0
		for i in range(race.cars.size()):
			if eligible(i) and lead.s-race.cars[i].s>=length_m()-gap and gap_to_safety_car(race.cars[i])<400.0:
				released[i] = true
				if i==0 and not race.watching(): race.notify_driver("SAFETY CAR - you may now overtake")
	for i in released.keys():
		if not eligible(i):
			released.erase(i)
		elif wrapf(race.cars[i].s-sc_s,-length_m()/2,length_m()/2)>12.0:
			released.erase(i)
			catching_tail[i] = true
			catch_until = now+race.track.estimate_lap()*3.0
			if i==0 and not race.watching(): race.notify_driver("SAFETY CAR - catch the queue, no passing")
		elif now>=wave_until:
			released.erase(i)
	for i in catching_tail.keys():
		if not eligible(i) or now>=catch_until or stranded(i) or at_tail(i):
			catching_tail.erase(i)
	if race.clocks[first].lap>=race.race_laps or approach> -160.0: return
	if due:
		released.clear()
		catching_tail.clear()
	else:
		if lap<earliest_return() or gap>60.0 or not released.is_empty() or not catching_tail.is_empty(): return
		if ready_since<0: ready_since = now
		if now-ready_since<30.0 and not field_together(): return
	ending = true
	race.notify_driver("SAFETY CAR IN THIS LAP")

func at_tail(i: int) -> bool:
	var behind := gap_to_safety_car(race.cars[i])
	if behind==INF: return false
	var tail := 0.0
	for j in range(race.cars.size()):
		if j==i or not eligible(j) or catching_tail.has(j) or released.has(j): continue
		var distance := gap_to_safety_car(race.cars[j])
		if distance<behind: tail = maxf(tail,distance)
	return behind-tail<=40.0

func field_together() -> bool:
	var gaps: Array[float] = []
	for i in range(race.cars.size()):
		if eligible(i) and not race.cars[i].needs_repair():
			gaps.append(gap_to_safety_car(race.cars[i]))
	gaps.sort()
	var last := 0.0
	for gap in gaps:
		if gap-last>40.0: return false
		last = gap
	return true

func go_green() -> void:
	state = GREEN
	var first := leader()
	released.clear()
	catching_tail.clear()
	restart_lap = race.clocks[first].lap if first>=0 else 0
	ending = false
	if not returning: hide_safety_car()
	if restart_lines.has(0) and not race.watching():
		race.notify_driver("SAFETY CAR - hold position to the line")
	else: race.notify_driver("GREEN FLAG · racing resumes")

# Under the safety car or VSC the field is slow, so a stop costs less: a rival on worn
# tyres with at least two laps left boxes now.
func stops_under_flags() -> void:
	for i in range(0 if race.spectate else 1,race.cars.size()):
		var car: Car = race.cars[i]
		var clock = race.clocks[i]
		if not car.visible or clock.out_of_race() or race.pit_called[i] or race.pit_phase[i]>0: continue
		var laps_left: int = race.race_laps-clock.lap+1
		if laps_left<2 or car.average_wear()<CHEAP_STOP_WEAR: continue
		if car.average_wear()<0.39 and race.tyre_suits(car.compound):
			var loss: float = race.radio.pit_loss(i)
			var lost := 0
			for j in range(race.cars.size()):
				if i==j or not eligible(j) or race.pit_called[j]: continue
				var behind: float = car.s-race.cars[j].s
				if behind>0 and behind<loss*maxf(20.0,car.speed): lost += 1
			if lost>laps_left*3: continue
		race.next_compound[i] = race.suited_tyre(Tyres.SOFT if laps_left-1<=Tyres.estimated_laps(Tyres.SOFT) else Tyres.HARD)
		race.pit_called[i] = true

# A safety-car position can be returned within five seconds. Yellow and VSC passes are immediate.
func judge_passes(previous_sc_s: float = sc_s) -> void:
	var cars: Array = race.cars
	if previous_s.size()!=cars.size():
		previous_s.resize(cars.size())
		for i in range(cars.size()): previous_s[i] = cars[i].s
		return
	for i in restart_lines.keys():
		if not eligible(i) or cars[i].s>=restart_lines[i]:
			restart_lines.erase(i)
			if i==0 and eligible(i) and not race.watching(): race.notify_driver("GREEN FLAG - racing resumes")
	for pair in return_due.keys():
		if not eligible(pair.y):
			return_due.erase(pair)
		elif cars[pair.x].s<cars[pair.y].s+return_due[pair].offset:
			# Keep the exemption through the reverse crossing on this tick.
			return_due[pair].returned = true
		elif race.elapsed>=return_due[pair].deadline or not eligible(pair.x):
			race.add_penalty(pair.x,"overtaking under the safety car")
			return_due.erase(pair)
	if state==GREEN and hazards.is_empty() and restart_lines.is_empty() and return_due.is_empty():
		for i in range(cars.size()): previous_s[i] = cars[i].s
		return
	var len_m := length_m()
	var half_len := len_m*0.5
	var racing: Array[int] = []
	for i in range(cars.size()):
		if cars[i].visible and not race.clocks[i].out_of_race() and race.pit_phase[i]==0 and cars[i].s-previous_s[i]<5.0 and cars[i].s>=previous_s[i]-0.5:
			racing.append(i)
	var sc_out := safety_car_out()
	for a in racing:
		for b in racing:
			if a==b or released.has(a) or released.has(b) or return_due.has(Vector2i(b,a)): continue
			var before: float = fposmod(previous_s[a]-previous_s[b]+half_len,len_m)-half_len
			var now: float = fposmod(cars[a].s-cars[b].s+half_len,len_m)-half_len
			if before<0.0 and now>0.0 and now<PASS_WINDOW and cars[b].speed>=SLOW_CAR and restricted(a,cars[b].s):
				if state==SAFETY_CAR or restart_lines.has(a):
					return_due[Vector2i(a,b)] = {"deadline":race.elapsed+5.0,"offset":roundf((cars[a].s-cars[b].s)/len_m)*len_m}
					if a==0: race.notify_driver("SAFETY CAR - give position back")
				else: race.add_penalty(a,pass_reason())
		if sc_out and not released.has(a) and not passed_sc.has(a):
			var ahead: float = fposmod(cars[a].s-sc_s+half_len,len_m)-half_len
			var was: float = fposmod(previous_s[a]-previous_sc_s+half_len,len_m)-half_len
			if was<0.0 and ahead>=0.0 and ahead<PASS_WINDOW:
				passed_sc[a] = true
				race.add_penalty(a,"passing the safety car")
	for pair in return_due.keys():
		if return_due[pair].get("returned",false): return_due.erase(pair)
	for i in range(cars.size()): previous_s[i] = cars[i].s

func pass_reason() -> String:
	match state:
		SAFETY_CAR: return "overtaking under the safety car"
		VSC: return "overtaking under the VSC"
	return "overtaking under yellow flags"

# A wing that breaks off leaves carbon pieces where it fell. On the road in a race they are
# a hazard under yellow flags until cleared; anywhere, they can puncture a tyre.
func add_debris(at: Vector3, car: Car) -> void:
	var track: Track = race.track
	var s := track.progress(at,car.s)
	var lane := (at-track.road(s)).dot(track.across(s))
	var heading := car.linear_velocity.normalized() if car.linear_velocity.length()>1.0 else track.direction(s)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#1c2228")
	var pieces: Array[Node3D] = []
	for k in range(4):
		var along := rng.randf_range(0.5,6.0)
		var spot_s := s+along
		var spot_lane := lane+rng.randf_range(-1.2,1.2)+heading.dot(track.across(s))*along*0.3
		var ground := track.road(spot_s,spot_lane) if absf(spot_lane)<track.edge_at(spot_s,spot_lane)+1.1 else track.verge_floor(spot_s,spot_lane)
		var piece := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(rng.randf_range(0.25,0.6),0.03,rng.randf_range(0.15,0.35))
		mesh.material = mat
		piece.mesh = mesh
		piece.position = ground+Vector3.UP*0.03
		piece.rotation.y = rng.randf_range(-PI,PI)
		piece.layers = active_layer
		add_child(piece)
		pieces.append(piece)
	debris.append({"pieces":pieces,"until":race.elapsed+DEBRIS_CLEAR,"struck":{}})
	if racing_session() and absf(lane)<track.edge_at(s,lane)+1.1:
		add_hazard(s,lane,DEBRIS_CLEAR,"debris")

func update_debris(elapsed: float) -> void:
	for k in range(debris.size()-1,-1,-1):
		var heap: Dictionary = debris[k]
		if elapsed>=float(heap.until):
			for piece in heap.pieces:
				if is_instance_valid(piece): piece.queue_free()
			debris.remove_at(k)
			continue
		for car in race.cars:
			if not car.visible or car.speed<2.0: continue
			for p in range(heap.pieces.size()):
				var piece: Node3D = heap.pieces[p]
				if car.global_position.distance_squared_to(piece.position)>9.0: continue
				for w in range(4):
					if not car.wheel_grounded[w] or car.punctured[w]: continue
					if car.wheel_contact[w].distance_to(piece.position)>DEBRIS_REACH: continue
					var key := "%d %d %d" % [car.get_instance_id(),w,p]
					if heap.struck.has(key): continue
					heap.struck[key] = true
					if rng.randf()<DEBRIS_PUNCTURE:
						car.punctured[w] = true
						if car==race.cars[0]: race.notify_driver("Puncture · debris")

# The flag state for the driver's display; empty under green.
func flag_text(car: Car) -> String:
	var i: int = race.cars.find(car)
	for pair in return_due:
		if pair.x==i: return "GIVE POSITION BACK  %.1f s" % (return_due[pair].deadline-race.elapsed)
	if restart_lines.has(i): return "NO PASSING TO LINE"
	match state:
		SAFETY_CAR:
			if sc_gone: return "LEADER CONTROLS PACE - HOLD POSITION"
			if ending: return "SAFETY CAR IN THIS LAP"
			if released.has(i): return "SAFETY CAR - YOU MAY OVERTAKE"
			if catching_tail.has(i): return "CATCH THE QUEUE - NO PASSING"
			if race.watching() or not eligible(i): return "SAFETY CAR"
			if player_gap<9.0: return "SAFETY CAR - INCREASE GAP"
			if collected_at>=0 and player_gap<=40.0: return "SAFETY CAR - MAINTAIN GAP %.0f m" % player_gap
			return "SAFETY CAR - %s  %+.1f s" % ["REDUCE SPEED" if vsc_delta<0 else "CATCH QUEUE",vsc_delta]
		VSC: return "VSC ENDING" if ending else "VSC  DELTA %s%.1f" % ["+" if vsc_delta>=0 else "-",absf(vsc_delta)]
	return "YELLOW FLAG" if yellow_at(car.s) else ""
