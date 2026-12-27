extends SceneTree

# Deployment maps and modes on the road (Phase 5 of docs/HYBRID_POWER_UNIT_PLAN.md), every car a
# hybrid, the player's car driven by the rivals' logic:
# - Balanced: over 10 laps on Monza, Monaco, Suzuka, Las Vegas and Hungaroring, on tyres that do
#   not wear, the store at the line stays within 5% of the window.
# - Modes: on Monza and Monaco, a flying lap in each mode from a full store; Qualifying is the
#   fastest and ends with the store empty.
# - Manual Override arms only from lap 3, under green flags, two laps after a restart, out of
#   yellow zones, in races, and within a second of the car ahead at a detection point.
# Runs much faster with --fixed-fps 60.
const Race := preload("res://src/race/race.gd")
const Car := preload("res://src/car/car.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const PowerUnit := preload("res://src/car/power_unit.gd")
const RaceControl := preload("res://src/race/race_control.gd")
const BALANCED_LAPS := 10
const BALANCED_CIRCUITS := ["monza","monaco","suzuka","las_vegas","hungaroring"]
const MODE_CIRCUITS := ["monza","monaco"]
const MODE_NAMES := ["Harvest","Balanced","Push","Qualifying"]
var failures := 0
var race: Race
# Each run: [circuit, "balanced" or "modes"].
var runs := []
var index := -1
var ticks := 0
var lap_seen := 0
var line_store := []
var line_times := []
# In a "modes" run, the mode of the flying lap under way (-1 before the first).
var flying := -1
var mode_times := []
var mode_ends := []
var override_seen := false

func _initialize() -> void:
	begin.call_deferred()

func begin() -> void:
	# Circuit ids after -- run only those circuits.
	var only := OS.get_cmdline_user_args()
	for id in BALANCED_CIRCUITS:
		if only.is_empty() or id in only: runs.append([id,"balanced"])
	for id in MODE_CIRCUITS:
		if only.is_empty() or id in only: runs.append([id,"modes"])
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
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	override_rules()
	physics_frame.connect(step)
	next_run.call_deferred()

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

# Manual Override's conditions, checked on a two-car race at Monza: the player's car with
# another 20 m ahead, as it passes the first detection point.
func override_rules() -> void:
	race.profile.options.grid_size = 2
	race.profile.options.laps = 10
	race.select_circuit("monza",false)
	race.start_session("race")
	var car := race.cars[0]
	var other := race.cars[1]
	var point: Vector3 = race.track.override_points[0]
	var clock = race.clocks[0]
	print("Monza Override detection points: ",race.track.override_points)
	# Whether the player is offered Override (it arms only when the player uses it).
	var arms := func(lap: int, ahead := 20.0) -> bool:
		race.override_offer = -1.0
		clock.lap = lap
		race.clocks[1].lap = lap
		car.power_unit.set_override(false)
		car.s = point.x+1.0
		car.speed = 60.0
		other.s = point.x+1.0+ahead
		other.global_position = car.global_position+car.global_transform.basis.z*ahead
		race.update_hybrid(0,point.x-1.0)
		return race.override_offer>=0.0 and not car.power_unit.override_armed
	check(not arms.call(2),"Override is off on lap 2")
	check(arms.call(3),"Override is offered from lap 3 within a second of the car ahead")
	race.control.state = RaceControl.VSC
	check(not arms.call(3),"Override is off under the virtual safety car")
	race.control.state = RaceControl.SAFETY_CAR
	check(not arms.call(3),"Override is off under the safety car")
	race.control.state = RaceControl.GREEN
	race.control.restart_lap = 2
	check(not arms.call(3),"Override is off on the lap after a restart")
	check(arms.call(4),"Override is offered two laps after a restart")
	race.control.restart_lap = -100
	race.control.hazards.append({"s":point.x+50.0,"lane":0.0,"clear":30.0,"kind":"test","flag":null})
	check(not arms.call(3),"Override is off in a yellow zone")
	race.control.hazards.clear()
	check(not arms.call(3,300.0),"Override needs the car ahead within a second")
	race.mode = "practice"
	check(not arms.call(3),"Override is off outside races")
	race.mode = "race"
	check(arms.call(3),"the player is offered Override and it waits for the Override control")
	var press := InputEventAction.new()
	press.action = "key_override"
	press.pressed = true
	race.energy_control(press)
	check(car.power_unit.override_armed and race.override_offer<0.0,"the Override control uses the offer")
	car.power_unit.set_override(false)
	arms.call(3)
	car.s = point.z+1.0
	race.update_hybrid(0,point.z-1.0)
	check(race.override_offer<0.0,"an unused offer ends where its straight ends")
	car.power_unit.set_override(true)
	race.update_hybrid(0,point.z-1.0)
	car.s = point.z+1.0
	race.update_hybrid(0,point.z-1.0)
	check(not car.power_unit.override_armed,"Override ends where its straight ends")
	race.profile.options.grid_size = 1

func next_run() -> void:
	index += 1
	if index>=runs.size():
		print("FAILURES ",failures)
		quit(1 if failures else 0)
		return
	var id: String = runs[index][0]
	race.profile.options.laps = BALANCED_LAPS+1 if runs[index][1]=="balanced" else 5
	race.select_circuit(id,false)
	race.start_session("race")
	# The tyres do not wear, so the car's pace stays what the maps planned for: worn tyres that
	# cannot take the MGU-K's power leave energy in the store, which is the tyres, not the maps.
	race.cars[0].wear_per_metre = 0.0
	lap_seen = race.clocks[0].lap
	ticks = 0
	line_store = []
	line_times = []
	flying = -1
	mode_times = []
	mode_ends = []
	override_seen = false
	print("== %s, %s" % [id,runs[index][1]])

func step() -> void:
	if index<0 or index>=runs.size() or race.track==null or race.cars.is_empty(): return
	ticks += 1
	var car := race.cars[0]
	var command := race.rival_input(car)
	axis(JOY_AXIS_LEFT_X,command.x)
	axis(JOY_AXIS_TRIGGER_RIGHT,command.y)
	axis(JOY_AXIS_TRIGGER_LEFT,command.z)
	Input.flush_buffered_events()
	var unit := car.power_unit
	override_seen = override_seen or unit.override_armed or race.override_offer>=0.0
	var clock = race.clocks[0]
	if clock.lap!=lap_seen:
		lap_seen = clock.lap
		if clock.lap>=2: line_crossed(unit,clock)
		if clock.lap>race.profile.options.laps:
			report()
			next_run.call_deferred()
			return
	if ticks>60*60*40:
		push_error("%s: the car did not finish its laps" % runs[index][0])
		failures += 1
		next_run.call_deferred()

func line_crossed(unit: PowerUnit, clock) -> void:
	if runs[index][1]=="balanced":
		line_store.append(unit.stored)
		line_times.append(clock.last_lap)
		print("  lap %d  %s  store at the line %.3f MJ" % [line_times.size(),Profile.clock_time(clock.last_lap),unit.stored/1e6])
		return
	# Modes: lap 1 is the start; then each mode in turn has a flying lap from a full store.
	if flying>=0 and flying<4:
		mode_times.append(clock.last_lap)
		mode_ends.append(unit.stored)
		print("  %s lap %s  store at the end %.3f MJ" % [MODE_NAMES[flying],Profile.clock_time(clock.last_lap),unit.stored/1e6])
	flying += 1
	if flying<4:
		unit.mode = flying as PowerUnit.Mode
		unit.stored = PowerUnit.STORE_WINDOW
		unit.lap_start = unit.stored

func report() -> void:
	var id: String = runs[index][0]
	check(not override_seen,"%s Override never arms with no car ahead" % id)
	if runs[index][1]=="balanced":
		check(line_store.size()>=BALANCED_LAPS,"%s the car completes %d laps" % [id,BALANCED_LAPS])
		if line_store.size()<2: return
		# Over the flying laps: lap 1, from a standing start, spends less and ends fuller.
		var flying_laps := line_store.slice(1)
		var furthest: float = flying_laps.max()-flying_laps.min()
		var level: float = flying_laps.reduce(func(sum,stored): return sum+stored,0.0)/flying_laps.size()
		print("  store at the line moves by up to %.3f MJ (%.1f%% of the window) over %d flying laps; it settles %+.3f MJ from the planned level" % [furthest/1e6,furthest/PowerUnit.STORE_WINDOW*100.0,flying_laps.size(),(level-PowerUnit.STORE_WINDOW*0.5)/1e6])
		check(furthest<=PowerUnit.STORE_WINDOW*0.05,"%s in Balanced mode the store at the line stays within 5%%" % id)
		return
	check(mode_times.size()==4,"%s a flying lap in every mode" % id)
	if mode_times.size()<4: return
	var quickest := mode_times.find(mode_times.min())
	check(quickest==PowerUnit.Mode.QUALIFYING,"%s Qualifying is the fastest lap" % id)
	check(mode_ends[PowerUnit.Mode.QUALIFYING]<PowerUnit.STORE_WINDOW*0.05,"%s a Qualifying lap ends with the store empty" % id)
	check(mode_times[PowerUnit.Mode.HARVEST]==mode_times.max(),"%s Harvest is the slowest lap" % id)
