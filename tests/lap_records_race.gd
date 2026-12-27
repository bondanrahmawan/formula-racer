extends SceneTree

# A driven championship round with 22 cars: qualifying, then a race. Every record must be a clean
# lap that a car drove. "rain" after "--" runs it wet. Run with --fixed-fps 60. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const ROUND := 12
const LIMIT_TICKS := 60*600
var race: Race
var failures := 0
var ticks := 0
var stage := "qualify"
var group := ""

func _initialize() -> void:
	begin.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func begin() -> void:
	var rain := OS.get_cmdline_user_args().has("rain")
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	root.add_child(race)
	race.random_faults = false
	race.profile.season_order = Profile.SEASON.duplicate()
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.merge({"grid_size":22,"laps":1,"qualifying":true,"rival_skill":3,"weather":1 if rain else 0},true)
	race.profile.lap_records.clear()
	race.profile.championship_history = []
	race.profile.reset_season()
	race.profile.season_round = ROUND
	race.start_rng.seed = 1
	group = Profile.record_group("standard",3,rain)
	race.menu_command("championship")
	check(race.mode=="qualify" and race.cars.size()==22,"22 cars qualify at "+race.profile.circuit)
	physics_frame.connect(step)

func drive_player() -> void:
	var command := race.rival_input(race.cars[0])
	for pair in [[JOY_AXIS_LEFT_X,command.x],[JOY_AXIS_TRIGGER_RIGHT,command.y],[JOY_AXIS_TRIGGER_LEFT,command.z]]:
		var event := InputEventJoypadMotion.new()
		event.axis = pair[0]
		event.axis_value = pair[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()

# The fastest clean lap in the clocks, of the player or of the rivals.
func fastest(own: bool) -> float:
	var best := 0.0
	for i in range(race.clocks.size()):
		var lap := race.clocks[i].fastest_lap()
		if (i==0)==own and lap>0 and (best<=0 or lap<best): best = lap
	return best

func compare(kind: String) -> void:
	for own: bool in [true,false]:
		var kept := race.profile.lap_record(race.profile.circuit,group,kind,"you" if own else "rival")
		var driven := fastest(own)
		print("%s %s: driven %.3f, kept %s" % [kind,"player" if own else "rivals",driven,str(kept)])
		check((kept.is_empty() and driven<=0) or (not kept.is_empty() and is_equal_approx(kept[0],driven)),
			"%s keeps the %s fastest clean lap" % [kind,"player's" if own else "rivals'"])
	check(not race.profile.lap_record(race.profile.circuit,group,kind,"rival").is_empty(),kind+" recorded a rival's lap")

func step() -> void:
	ticks += 1
	if ticks>LIMIT_TICKS:
		check(false,stage+" finishes in time")
		quit(1)
		return
	if stage=="qualify":
		if not race.qualifying_done[0]: drive_player()
		# Ends it with some rivals still without a lap, which are given estimates.
		if race.qualifying_done[0] and race.clocks.slice(1).filter(func(clock) -> bool: return clock.fastest_lap()>0).size()>=3:
			race.finish_qualifying()
			compare("qualify")
			stage = "race"
			ticks = 0
			race.menu_command("start_race")
	elif stage=="race":
		if not race.finished: drive_player()
		if race.awarded:
			compare("race")
			check(race.profile.lap_records[race.profile.circuit].keys()==[group],"the laps count for the road they were driven on")
			check(race.profile.championship_history[-1][-1].difficulty==3,"the round keeps its difficulty")
			print("announced ",race.menu.new_records.map(race.menu.new_record_text))
			quit(1 if failures else 0)
