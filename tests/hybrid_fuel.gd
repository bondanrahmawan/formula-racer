extends SceneTree

# Fuel follows engine work (Phase 4 of docs/HYBRID_POWER_UNIT_PLAN.md): a two-lap race with every
# car a hybrid, the player's car alone and driven by the rivals' logic. The fuel a flying lap
# burns is measured against the circuit's estimate, which sets the start fuel: the estimate must
# cover the lap within the race's 2% margin without loading much more than it needs, the car must
# finish with fuel left, and the fuel a lap needs must differ from circuit to circuit.
# Every circuit by default; optional circuit ids after "--" run only those. Runs much faster with
# --fixed-fps 60, which keeps the 60 Hz physics but stops waiting for real time.
const Race := preload("res://src/race/race.gd")
const Car := preload("res://src/car/car.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const LAPS := 2
# The estimate may load at most this much more than a flying lap burns.
const MOST_OVER := 1.12
var failures := 0
var race: Race
var circuits: Array = Profile.CIRCUITS.keys()
var index := -1
var ticks := 0
var lap_seen := 0
var used_before := 0.0
var lap_used := []
var estimate := 0.0
var start_fuel := 0.0
# Per circuit: [id, estimate a lap, flying lap's fuel].
var results := []
# Whether the HUD warned of low fuel during the race, and what it said with the tank dry.
var warned := false
var dry_note := ""

func _initialize() -> void:
	begin.call_deferred()

func begin() -> void:
	if not OS.get_cmdline_user_args().is_empty(): circuits = Array(OS.get_cmdline_user_args())
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	race.hybrid_cars = true
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	# Every session starts with the hybrid from the Power unit option.
	race.profile.options.hybrid = true
	race.profile.options.grid_size = 1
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
		finish()
		return
	race.select_circuit(circuits[index],false)
	race.start_session("race")
	var car := race.cars[0]
	estimate = race.track.hybrid_fuel_per_lap(race.track.speed_limits)
	start_fuel = car.fuel
	lap_used = []
	used_before = car.fuel_used
	lap_seen = race.clocks[0].lap
	ticks = 0
	warned = false
	dry_note = ""
	check(car.power_unit!=null and car.active_aero,"%s every car is a hybrid with active aero" % circuits[index])
	print("== %s  %.0f m, estimate %.2f kg a lap, start fuel %.2f kg" % [circuits[index],race.track.length_m,estimate,start_fuel])

func step() -> void:
	if index<0 or index>=circuits.size() or race.track==null or race.cars.is_empty(): return
	ticks += 1
	var car := race.cars[0]
	var command := race.rival_input(car)
	axis(JOY_AXIS_LEFT_X,command.x)
	axis(JOY_AXIS_TRIGGER_RIGHT,command.y)
	axis(JOY_AXIS_TRIGGER_LEFT,command.z)
	Input.flush_buffered_events()
	var clock = race.clocks[0]
	if race.fuel_warning(car,clock)==" · LOW": warned = true
	if ticks==600:
		var kept := car.fuel
		car.fuel = 0.0
		dry_note = race.fuel_warning(car,clock)
		car.fuel = kept
	if clock.lap!=lap_seen:
		lap_seen = clock.lap
		if clock.lap>=2:
			lap_used.append(car.fuel_used-used_before)
			used_before = car.fuel_used
			print("  lap %d  %s  fuel %.2f kg, %.2f kg left" % [lap_used.size(),Profile.clock_time(clock.last_lap),lap_used[-1],car.fuel])
		if clock.lap>LAPS:
			report(car)
			next_circuit.call_deferred()
			return
	if ticks>60*60*8:
		push_error("%s: the car did not finish %d laps" % [circuits[index],LAPS])
		failures += 1
		next_circuit.call_deferred()

func report(car: Car) -> void:
	var id: String = circuits[index]
	check(lap_used.size()==LAPS,"%s the car completes its laps" % id)
	if lap_used.size()<LAPS: return
	var flying: float = lap_used[-1]
	results.append([id,estimate,flying])
	check(estimate*1.02>=flying,"%s the estimate within 2%% covers a flying lap (%.2f against %.2f kg)" % [id,estimate*1.02,flying])
	check(estimate<=flying*MOST_OVER,"%s the estimate loads at most %d%% more than a flying lap burns" % [id,roundi((MOST_OVER-1.0)*100.0)])
	check(car.fuel>0.0,"%s the car finishes with fuel left (%.2f kg)" % [id,car.fuel])
	check(not warned,"%s the HUD never warns of low fuel on a clean race" % id)
	check(dry_note==" · OUT","%s the HUD says the tank is dry when it is" % id)

func finish() -> void:
	if results.size()>=2:
		var least := INF
		var most := 0.0
		for row in results:
			least = minf(least,row[2])
			most = maxf(most,row[2])
		print("fuel a flying lap: %.2f to %.2f kg" % [least,most])
		check(most>least*1.2,"the fuel a lap needs differs by circuit")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
