extends SceneTree

# The hybrid over whole laps (Phase 3 of docs/HYBRID_POWER_UNIT_PLAN.md): the player's car alone
# on a circuit, driven by the rivals' logic, with the hybrid and active aero on. On power circuits
# braking alone cannot give back what a lap deploys; super-clipping makes up the rest, the lap's
# harvest allowance holds, and the store settles from lap to lap.
# Optional circuit ids after "--" replace the default Monza and Las Vegas.
const Race := preload("res://src/race/race.gd")
const Car := preload("res://src/car/car.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const LAPS := 3
var failures := 0
var race: Race
var circuits: Array = ["monza","las_vegas"]
var index := -1
var ticks := 0
var lap_seen := 0
# Per lap: energy stored by source and deployed, in MJ, and the store at the line.
var laps := []
var last_harvest := PackedFloat64Array([0,0,0,0])
var most_harvested := 0.0

func _initialize() -> void:
	begin.call_deferred()

func begin() -> void:
	if not OS.get_cmdline_user_args().is_empty(): circuits = Array(OS.get_cmdline_user_args())
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.grid_size = 1
	# The race plans for the hybrid the car runs as.
	race.profile.options.hybrid = true
	race.profile.options.laps = LAPS
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	physics_frame.connect(step)
	next_circuit.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)

func next_circuit() -> void:
	index += 1
	if index>=circuits.size():
		print("FAILURES ",failures)
		quit(1 if failures else 0)
		return
	race.select_circuit(circuits[index],false)
	race.start_session("race")
	var car := race.cars[0]
	laps = []
	lap_seen = race.clocks[0].lap
	ticks = 0
	most_harvested = 0.0
	for k in range(4): last_harvest[k] = car.harvested[k]
	print("== %s  %.0f m, harvest allowance %.2f MJ a lap" % [circuits[index],race.track.length_m,car.power_unit.harvest_cap/1e6])

func step() -> void:
	if index<0 or index>=circuits.size() or race.track==null or race.cars.is_empty(): return
	ticks += 1
	var car := race.cars[0]
	var command := race.rival_input(car)
	axis(JOY_AXIS_LEFT_X,command.x)
	axis(JOY_AXIS_TRIGGER_RIGHT,command.y)
	axis(JOY_AXIS_TRIGGER_LEFT,command.z)
	Input.flush_buffered_events()
	if car.power_unit: most_harvested = maxf(most_harvested,car.power_unit.harvested_lap)
	var clock = race.clocks[0]
	if clock.lap!=lap_seen:
		lap_seen = clock.lap
		if clock.lap>=2: record_lap(car,clock)
		if clock.lap>LAPS:
			report()
			next_circuit.call_deferred()
			return
	if ticks>60*60*8:
		push_error("%s: the car did not finish %d laps" % [circuits[index],LAPS])
		failures += 1
		next_circuit.call_deferred()

# A lap just ended: its energy by source, what it deployed and the store at the line. The
# deployed counter has already restarted, so it is read from the lap's final tick.
var deployed_before := 0.0
func record_lap(car: Car, clock) -> void:
	var gained := PackedFloat64Array()
	for k in range(4):
		gained.append((car.harvested[k]-last_harvest[k])/1e6)
		last_harvest[k] = car.harvested[k]
	var deployed: float = (car.deployed_total-deployed_before)/1e6
	deployed_before = car.deployed_total
	laps.append({"time":clock.last_lap,"gained":gained,"deployed":deployed,"store":car.power_unit.stored/1e6,"most":most_harvested/1e6})
	most_harvested = 0.0
	var row: Dictionary = laps[-1]
	print("  lap %d  %s  braking %.2f  overrun %.2f  part throttle %.2f  super-clip %.2f  deployed %.2f MJ  store at the line %.2f MJ  most harvested in the lap %.2f MJ" % [laps.size(),Profile.clock_time(row.time),gained[0],gained[1],gained[2],gained[3],deployed,row.store,row.most])

func report() -> void:
	var id: String = circuits[index]
	var car := race.cars[0]
	check(laps.size()>=2,"%s the car completes its laps" % id)
	if laps.size()<2: return
	var flying: Dictionary = laps[1]
	var cap: float = car.power_unit.harvest_cap/1e6
	check(flying.gained[0]<flying.deployed,"%s braking alone gives back less than a lap deploys" % id)
	check(flying.gained[3]>0.0,"%s super-clipping makes up part of the lap's energy" % id)
	var most := 0.0
	for row in laps: most = maxf(most,row.most)
	check(most<=cap+0.001,"%s the store never takes more than the lap's allowance" % id)
	check(absf(laps[-1].store-laps[-2].store)<Car.PowerUnit.STORE_WINDOW/1e6*0.25,"%s the store settles from lap to lap" % id)
