extends Node3D

# Race control: hazards on the circuit and the flags they bring. A hazard is a stopped or
# retired car, or wing debris on the road; each one shows waving yellow flags from 200 m
# before it to 30 m after it, where no car may pass another and every car must slow down. A
# car that has spun and sits on the road shows them too. In a race, a car that retires
# from an accident brings out the safety car, and one stuck in a gravel trap the virtual
# safety car. A pile-up or a blocked road stops an offline race with the red flag: it restarts
# from the grid in race order. Wing debris can puncture a tyre that runs over it until marshals clear it.

const Car := preload("res://src/car/car.gd")
const Track := preload("res://src/tracks/track.gd")
const Tyres := preload("res://src/car/tyres.gd")

enum { GREEN, VSC, SAFETY_CAR, RED }
# The yellow zone around a hazard, in metres before and after it.
const YELLOW_BEFORE := 200.0
const YELLOW_AFTER := 30.0
# The driver is warned, and the light panels flash, this far before the zone.
const YELLOW_WARNING := 250.0
# In a zone the driver must stay below this share of the circuit's target speed (never below
# VSC_LEAST m/s). YELLOW_GRACE seconds above it in one zone are allowed for slowing down, then
# one penalty follows; a zone that appears around the car or right ahead allows as much again.
const YELLOW_LIMIT := 0.94
const YELLOW_GRACE := 1.5
# Seconds to hand back a position gained under a yellow flag or the safety car.
const RETURN_TIME := 5.0
# A car slower than STOPPED_SPEED m/s for STOPPED_AFTER seconds on the road is a hazard until
# it moves off faster than STOPPED_CLEAR; one flag serves every such car within STOPPED_APART
# metres. The start itself does not count, for LAUNCH_TIME seconds.
const STOPPED_SPEED := 3.0
const STOPPED_AFTER := 1.0
const STOPPED_CLEAR := 5.0
const STOPPED_APART := 30.0
const LAUNCH_TIME := 6.0
# Seconds until marshals have cleared debris, a car that stopped, and a crashed car.
const DEBRIS_CLEAR := 30.0
const CAR_CLEAR := 25.0
const CRASH_CLEAR := 40.0
# A retired car that has stopped where cars drive in or out of the pits closes the pit lane to
# everyone, so marshals take it away first, PIT_WRECK_CLEAR seconds after it stops.
const PIT_WRECK_CLEAR := 5.0
var pit_wrecks := {}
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
# The red flag: RED_CARS cars crash out on the road within RED_WITHIN seconds and RED_APART
# metres of each other, or wrecks block the road: those within WRECKS_APART metres along it leave
# no gap of RED_GAP metres, or HELD_CARS cars stand still in the HELD_RANGE metres before a
# wreck HELD_AFTER seconds after it stopped. Two cars are a big crash here: none crashed out
# together in 16 races of the full field, and 30 forced pile-ups never put out three. With
# RED_LAPS laps or fewer to go the safety car comes out instead. Cars slow to RED_SHARE of the
# circuit's target speed for RED_HOLD seconds, then line up on the grid.
const RED_CARS := 2
const RED_WITHIN := 10.0
const RED_APART := 300.0
const RED_GAP := 2.5
const WRECKS_APART := 15.0
const HELD_CARS := 8
const HELD_RANGE := 250.0
const HELD_AFTER := 8.0
const RED_LAPS := 2
const RED_HOLD := 8.0
const RED_SHARE := 0.4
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
# Hazards: {s, lane, until, kind ("car" retired, "stopped" still racing, or "debris"), car
# (index or -1), flag (Node3D)}.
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

# Seconds the driver has spent too fast in this yellow zone, and whether that was penalised;
# whether the zone has been announced.
var yellow_fast := 0.0
var yellow_penalised := false
var yellow_told := false
# When each running car came to a stop on the road, and the race time of the last start.
var halted_since := {}
var started_at := 0.0
# The race order and each car's distance when the red flag came out, and when the field goes to
# the grid.
var red_order: Array[int] = []
var red_distance := {}
var red_until := 0.0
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

func clear_course() -> void:
	for hazard in hazards:
		if is_instance_valid(hazard.flag): hazard.flag.queue_free()
		if hazard.has("crew"): hazard.crew.queue_free()
	hazards.clear()
	pit_wrecks.clear()
	for heap in debris:
		for piece in heap.pieces:
			if is_instance_valid(piece): piece.queue_free()
	debris.clear()

func reset() -> void:
	clear_course()
	state = GREEN
	clear_train()
	ending = false
	sc_gone = false
	sc_entering = false
	passed_sc.clear()
	previous_s.clear()
	restart_lap = -100
	yellow_fast = 0.0
	yellow_penalised = false
	yellow_told = false
	halted_since.clear()
	started_at = 0.0
	red_order.clear()
	red_distance.clear()
	vsc_delta = VSC_DELTA_START
	vsc_penalised = false
	hide_safety_car()
	rng.seed = 7

# Seconds a retired car stays where it stopped before marshals have taken it away.
static func clear_after(reason: String) -> float:
	return CRASH_CLEAR if reason=="accident" else CAR_CLEAR

# The race time at which marshals have taken retired car i away.
func cleared_at(i: int) -> float:
	var clock = race.clocks[i]
	return minf(clock.retired_at+clear_after(clock.retired),float(pit_wrecks.get(i,INF)))

# Notes when each retired car standing in the pit lane, its entry or its exit will be gone, and
# keeps its hazard's time the same.
func watch_pit_wrecks() -> void:
	for hazard in hazards:
		if hazard.kind!="car" or hazard.car<0: continue
		var i: int = hazard.car
		var car: Car = race.cars[i]
		var blocks: bool = car.visible and car.speed<=1.0 and race.blocks_pits(car)
		if blocks==pit_wrecks.has(i): continue
		if blocks: pit_wrecks[i] = race.elapsed+PIT_WRECK_CLEAR
		else: pit_wrecks.erase(i)
		hazard.until = cleared_at(i)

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

# Metres from station s to the next yellow zone ahead: 0 inside one, INF without one. The flag
# a stopped car brings out is for the others, so own leaves out that car's.
func yellow_ahead(s: float, own := -1) -> float:
	var nearest := INF
	for hazard in hazards:
		if hazard.kind=="stopped" and hazard.car==own: continue
		var to_start := fposmod(float(hazard.s)-YELLOW_BEFORE-s,length_m())
		if to_start>length_m()-YELLOW_BEFORE-YELLOW_AFTER: return 0.0
		nearest = minf(nearest,to_start)
	return nearest

# The fastest the driver may go at station s in a yellow zone, in m/s.
func yellow_speed(s: float) -> float:
	return maxf(VSC_LEAST,YELLOW_LIMIT*race.track.target_speed(s))

# Where the light panels flash yellow: each zone's first station and length, in metres.
func panel_zones() -> PackedVector2Array:
	var zones := PackedVector2Array()
	for hazard in hazards:
		zones.append(Vector2(snappedf(float(hazard.s)-YELLOW_BEFORE-YELLOW_WARNING,5.0),YELLOW_BEFORE+YELLOW_WARNING+YELLOW_AFTER))
	return zones

# Warns the driver before a yellow zone and penalises driving through it too fast.
func watch_yellow(dt: float) -> void:
	if state!=GREEN or race.watching() or not eligible(0):
		yellow_fast = 0.0
		yellow_penalised = false
		yellow_told = false
		return
	var player: Car = race.cars[0]
	var ahead := yellow_ahead(player.s,0)
	if ahead>YELLOW_WARNING:
		yellow_told = false
	elif not yellow_told and player.speed>SLOW_CAR:
		yellow_told = true
		race.notify_driver("YELLOW FLAG · %s, slow down, no passing" % hazard_place(player.s))
	if ahead>0.0:
		# Extra time given for a sudden zone lasts until that zone is behind.
		yellow_fast = minf(yellow_fast,0.0) if ahead<=YELLOW_WARNING else 0.0
		yellow_penalised = false
	elif player.speed>yellow_speed(player.s):
		yellow_fast += dt
		if yellow_fast>YELLOW_GRACE and not yellow_penalised:
			yellow_penalised = true
			race.add_penalty(0,"too fast under yellow flags")

# What the next hazard after station s is and which side of the road it is on.
func hazard_place(s: float) -> String:
	var nearest := INF
	var text := "hazard ahead"
	for hazard in hazards:
		if hazard.kind=="stopped" and hazard.car==0: continue
		var distance := fposmod(float(hazard.s)-s,length_m())
		if distance>=nearest: continue
		nearest = distance
		text = "debris ahead" if hazard.kind=="debris" else "stopped car ahead"
		if absf(hazard.lane)>1.5: text += " on the right" if hazard.lane>0 else " on the left"
	return text

# A car that has spun or stalled on the road without retiring. The safety car and the VSC slow
# the whole lap already, so this applies under green only.
func watch_stopped() -> void:
	if not racing_session() or state!=GREEN or race.elapsed-started_at<LAUNCH_TIME:
		halted_since.clear()
		return
	for i in range(race.cars.size()):
		var car: Car = race.cars[i]
		if car.speed>STOPPED_SPEED or not eligible(i) or absf(car.lane)>race.track.edge_at(car.s,car.lane):
			if not halted_since.is_empty(): halted_since.erase(i)
			continue
		if not halted_since.has(i): halted_since[i] = race.elapsed
		if race.elapsed-halted_since[i]<STOPPED_AFTER: continue
		var covered := false
		for hazard in hazards:
			if absf(wrapf(float(hazard.s)-car.s,-length_m()/2,length_m()/2))<STOPPED_APART: covered = true
		if not covered: add_hazard(car.s,car.lane,INF,"stopped",i)

# Whether a stopped car's flag is no longer needed: it drove off, left the road or retired.
func moved_off(i: int) -> bool:
	var car: Car = race.cars[i]
	return state!=GREEN or not eligible(i) or car.speed>STOPPED_CLEAR or absf(car.lane)>race.track.edge_at(car.s,car.lane)+2.0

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
	elif state==RED: target = minf(target,maxf(VSC_LEAST,RED_SHARE*race.track.target_speed(s)))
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
	# Its crew takes a car that retires in its own box into the garage: no flag, no marshals.
	if race.in_box(i):
		pit_wrecks[i] = race.elapsed+PIT_WRECK_CLEAR
		return
	add_hazard(car.s,car.lane,clear_after(reason),"car",i)
	if race.mode!="race" or state==RED: return
	if piled_up(car) and can_stop_race():
		red_flag()
		return
	var first := leader()
	var last_lap: bool = first<0 or race.clocks[first].lap>=race.race_laps
	if last_lap: return
	if reason=="accident" and absf(car.lane)<=race.track.edge_at(car.s,car.lane)+2.0: deploy(SAFETY_CAR)
	elif reason in ["beached","accident"]: deploy(VSC)

# Whether enough cars have just crashed out on the road around this one to stop the race.
func piled_up(car: Car) -> bool:
	var crashed := 0
	for j in range(race.cars.size()):
		var other: Car = race.cars[j]
		var clock = race.clocks[j]
		if not clock.retired in ["accident","suspension"] or not other.visible or race.elapsed-clock.retired_at>RED_WITHIN: continue
		if absf(wrapf(other.s-car.s,-length_m()/2,length_m()/2))>RED_APART: continue
		if absf(other.lane)<=race.track.edge_at(other.s,other.lane)+2.0: crashed += 1
	return crashed>=RED_CARS

# Whether wrecks standing side by side leave no gap a car can drive through, or the field
# stands still behind one.
func road_blocked() -> bool:
	var track: Track = race.track
	var wrecks: Array[Car] = []
	for hazard in hazards:
		if hazard.kind!="car": continue
		var car: Car = race.cars[hazard.car]
		if car.visible and car.speed<=2.0 and race.elapsed-race.clocks[hazard.car].retired_at>=2.0: wrecks.append(car)
	for at in wrecks:
		var spans: Array[Vector2] = []
		for car in wrecks:
			if absf(wrapf(car.s-at.s,-length_m()/2,length_m()/2))>WRECKS_APART: continue
			var along := absf(car.global_transform.basis.z.dot(track.direction(car.s)))
			var half := 0.95*along+2.6*sqrt(maxf(0.0,1.0-along*along))
			spans.append(Vector2(car.lane-half,car.lane+half))
		spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x<b.x)
		var clear_from := -track.edge_at(at.s,-1.0)
		var widest := 0.0
		for span in spans:
			widest = maxf(widest,span.x-clear_from)
			clear_from = maxf(clear_from,span.y)
		if maxf(widest,track.edge_at(at.s,1.0)-clear_from)<RED_GAP: return true
		if absf(at.lane)>track.edge_at(at.s,at.lane) or race.elapsed-race.clocks[race.cars.find(at)].retired_at<HELD_AFTER: continue
		var held := 0
		for i in range(race.cars.size()):
			var car: Car = race.cars[i]
			if race.clocks[i].out_of_race() or race.pit_phase[i]!=0 or car.speed>3.0: continue
			var before := wrapf(at.s-car.s,-length_m()/2,length_m()/2)
			if before>0.0 and before<HELD_RANGE: held += 1
		if held>=HELD_CARS: return true
	return false

# Only a race on this computer alone can stop, while its driver and another car still race.
func race_can_restart() -> bool:
	if race.mode!="race" or race.finished or race.online.role!=race.Online.Role.OFF or not race.online_setup.is_empty(): return false
	if race.clocks[0].out_of_race() and not race.spectate: return false
	var running := 0
	for clock in race.clocks:
		if not clock.out_of_race(): running += 1
	return running>=2

func can_stop_race() -> bool:
	var first := leader()
	return race_can_restart() and first>=0 and race.clocks[first].lap<=race.race_laps-RED_LAPS

# Stops the race. The order counts from this moment; a place still owed goes back.
func red_flag() -> void:
	red_order.clear()
	red_distance.clear()
	for i: int in race.ordered_grid():
		if race.clocks[i].out_of_race(): continue
		red_order.append(i)
		red_distance[i] = race.clocks[i].classified_distance(race.cars[i].s,Track.LINE,length_m())
	for pair in return_due:
		var passer := red_order.find(pair.x)
		var passed := red_order.find(pair.y)
		if passer<0 or passed<0 or passer>passed or not is_zero_approx(return_due[pair].offset): continue
		red_order.insert(passed+1,pair.x)
		red_order.remove_at(passer)
		red_distance[pair.x] = red_distance[pair.y]
	clear_train()
	hide_safety_car()
	ending = false
	sc_gone = false
	sc_entering = false
	passed_sc.clear()
	previous_s.clear()
	state = RED
	red_until = race.elapsed+RED_HOLD
	race.notify_driver("RED FLAG · race stopped, slow down, no passing")

# Marshals have cleared the circuit and the field stands on the grid.
func ready_to_restart(first_lap: int) -> void:
	clear_course()
	clear_train()
	previous_s.clear()
	halted_since.clear()
	state = GREEN
	restart_lap = first_lap

# Allow a mechanical retirement time to pull off before judging obstruction.
func assess_stopped() -> void:
	if race.mode!="race" or hazards.is_empty() or state==RED: return
	if can_stop_race() and road_blocked():
		red_flag()
		return
	if state==SAFETY_CAR: return
	var blocked := 0
	for hazard in hazards:
		if hazard.kind!="car" or absf(hazard.lane)>race.track.edge_at(hazard.s,hazard.lane): continue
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
	# A zone that appears where the driver has no room left to slow allows more time.
	var player: Car = race.cars[0]
	var to_zone := wrapf(s-YELLOW_BEFORE-player.s,-length_m()/2,length_m()/2)
	if to_zone<=player.speed*YELLOW_GRACE and to_zone>=-YELLOW_BEFORE-YELLOW_AFTER: yellow_fast = minf(yellow_fast,-YELLOW_GRACE)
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
	if hazard.get("_flag_s",NAN)!=at:
		hazard._flag_s = at
		flag.position = track.road(at,-track.edge_at(at,-1)-2.6)
		var ahead := track.direction(at)
		hazard._flag_yaw = atan2(-ahead.x,-ahead.z)
	flag.rotation.y = float(hazard._flag_yaw)+0.5*sin(race.elapsed*7.0)

func deploy(kind: int) -> void:
	if kind==SAFETY_CAR:
		if state==SAFETY_CAR and not sc_gone:
			ending = false
			sc_entering = false
			return
		# A place gained under a yellow flag is still owed.
		var owed := {}
		for pair in return_due:
			if return_due[pair].reason==YELLOW_PASS: owed[pair] = return_due[pair]
		clear_train()
		return_due.merge(owed)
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
	sc_s = start_station+fposmod(exit_s-start_station,length_m())-track.pit_merge()
	if sc_s<start_station+20.0: sc_s += length_m()
	sc_lane = track.pit_lane_at(track.pit_progress(sc_s))
	sc_offset = 0.0
	sc_speed = Track.PIT_SPEED
	exiting = true
	safety_car.visible = true
	safety_car.collision_layer = 0
	if DisplayServer.get_name()!="headless" and race.profile.options.engine>0:
		if motor.stream==null: motor.stream = race.sounds.engine_low if race.sounds.has("engine_low") else preload("res://src/car/motor_sound.gd").engine_sample(true,true)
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
			lane = lerpf(lane,track.pit_join*track.pit_side,smoothstep(track.pit_cross_from,-20.0,d))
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
	watch_pit_wrecks()
	# Hazards follow a retired car until it stops; marshals clear them in time.
	for k in range(hazards.size()-1,-1,-1):
		var hazard: Dictionary = hazards[k]
		if hazard.car>=0 and race.cars[hazard.car].visible:
			hazard.s = race.cars[hazard.car].s
			hazard.lane = race.cars[hazard.car].lane
		if elapsed>=float(hazard.until) or (hazard.kind=="stopped" and moved_off(hazard.car)):
			if is_instance_valid(hazard.flag): hazard.flag.queue_free()
			if hazard.has("crew"): hazard.crew.queue_free()
			hazards.remove_at(k)
		else: place_flag(hazard)
	update_debris(elapsed)
	if returning: drive_pit(dt)
	assess_stopped()
	watch_stopped()
	if racing_session():
		watch_yellow(dt)
		var previous_sc_s := sc_s
		update_flags(dt)
		judge_passes(previous_sc_s)

func update_flags(dt: float) -> void:
	var elapsed: float = race.elapsed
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
			var first := leader(true)
			if not sc_gone:
				move_safety_car(dt)
				update_train(first,dt)
			elif first>=0 and hazards.is_empty() and crossed_line(first):
				for i in range(race.cars.size()):
					if i!=first and eligible(i) and not crossed_line(i) and wrapf(race.cars[i].s-Track.LINE,-length_m()*0.5,length_m()*0.5)<0.0:
						restart_lines[i] = next_line(race.cars[i].s)
				go_green()
		RED:
			if not race_can_restart():
				state = GREEN
				if not race.finished: deploy(SAFETY_CAR)
			elif elapsed>=red_until:
				race.red_flag_restart()
				return
	if state!=GREEN and state!=RED and elapsed>=strategy_at:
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
		if race.cars[i].speed>0.5 or not eligible(i):
			if not stopped_since.is_empty(): stopped_since.erase(i)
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

const YELLOW_PASS := "overtaking under yellow flags"

# A position gained under the safety car or a yellow flag can be handed back within RETURN_TIME
# seconds. A pass under the VSC is penalised at once.
func judge_passes(previous_sc_s: float = sc_s) -> void:
	# The order is already settled when the race is stopped.
	if state==RED: return
	var cars: Array = race.cars
	if previous_s.size()!=cars.size():
		previous_s.resize(cars.size())
		for i in range(cars.size()): previous_s[i] = cars[i].s
		return
	if not restart_lines.is_empty():
		for i in restart_lines.keys():
			if not eligible(i) or cars[i].s>=restart_lines[i]:
				restart_lines.erase(i)
				if i==0 and eligible(i) and not race.watching(): race.notify_driver("GREEN FLAG - racing resumes")
	if not return_due.is_empty():
		for pair in return_due.keys():
			if not eligible(pair.y):
				return_due.erase(pair)
			elif cars[pair.x].s<cars[pair.y].s+return_due[pair].offset:
				# Keep the exemption through the reverse crossing on this tick.
				return_due[pair].returned = true
			elif return_due[pair].reason==YELLOW_PASS and cars[pair.y].speed<SLOW_CAR:
				# The car it passed has since slowed to a crawl and may be passed.
				return_due.erase(pair)
			elif race.elapsed>=return_due[pair].deadline or not eligible(pair.x):
				race.add_penalty(pair.x,return_due[pair].reason)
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
	var local_only := state==GREEN and restart_lines.is_empty() and return_due.is_empty() and not sc_out
	for a in racing:
		if released.has(a): continue
		var a_s: float = cars[a].s
		var a_prev: float = previous_s[a]
		var check_a := not local_only or no_passing(a_s)
		if check_a:
			for b in racing:
				if a==b or released.has(b) or return_due.has(Vector2i(b,a)): continue
				var b_s: float = cars[b].s
				var before: float = fposmod(a_prev-previous_s[b]+half_len,len_m)-half_len
				var now: float = fposmod(a_s-b_s+half_len,len_m)-half_len
				if before<0.0 and now>0.0 and now<PASS_WINDOW and cars[b].speed>=SLOW_CAR and restricted(a,b_s):
					var behind_sc: bool = state==SAFETY_CAR or restart_lines.has(a)
					if behind_sc or state==GREEN:
						return_due[Vector2i(a,b)] = {"deadline":race.elapsed+RETURN_TIME,"offset":roundf((a_s-b_s)/len_m)*len_m,
							"reason":"overtaking under the safety car" if behind_sc else YELLOW_PASS}
						if a==0: race.notify_driver("SAFETY CAR - give position back" if behind_sc else "YELLOW FLAG - give position back")
					else: race.add_penalty(a,"overtaking under the VSC")
		if sc_out and not passed_sc.has(a):
			var ahead: float = fposmod(a_s-sc_s+half_len,len_m)-half_len
			var was: float = fposmod(a_prev-previous_sc_s+half_len,len_m)-half_len
			if was<0.0 and ahead>=0.0 and ahead<PASS_WINDOW:
				passed_sc[a] = true
				race.add_penalty(a,"passing the safety car")
	for pair in return_due.keys():
		if return_due[pair].get("returned",false): return_due.erase(pair)
	for i in range(cars.size()): previous_s[i] = cars[i].s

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
		RED: return "RED FLAG - SLOW DOWN, NO PASSING"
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
	var ahead := yellow_ahead(car.s,i)
	if ahead>YELLOW_WARNING: return ""
	if ahead>0.0: return "YELLOW FLAG AHEAD  %.0f m" % (ceilf(ahead/10.0)*10.0)
	return "YELLOW FLAG - SLOW DOWN" if car.speed>yellow_speed(car.s) else "YELLOW FLAG - NO PASSING"
