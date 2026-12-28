extends SceneTree

# A blocked pit entry with the full field. Twenty-one cars are called in while one car stands
# where they drive in: a wreck in the entry, a wreck in the lane, the player's own wreck, a car
# still in the race left standing in the entry, and a car making its own stop that is knocked
# round against the pit wall. Every other car must make its stop, without a long wait.
# godot --headless --fixed-fps 60 --path . --quit-after 60000 -s tests/pit_blocked.gd -- [circuit] [case ...]
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const CASES := ["wreck_entry","wreck_lane","player_wreck","parked","knocked_round"]
# Seconds a car may stand still on its way in or out, and seconds for the whole field to stop.
const STILL_LIMIT := 14.0
const TIME_LIMIT := 150.0
# A lane longer than this many metres (Barcelona's) adds the time its extra length takes at pit speed.
const LIMIT_LANE := 870.0
# Seconds added where every car files into the lane slowly: at Monaco it leaves the road straight
# after a hairpin, at about 30 km/h, and runs 340 m further than the boxes need. At Spa it leaves in
# the Bus Stop, and its own bends allow about 48 km/h. At Zandvoort the way out runs 385 m past the
# last box and slows to about 65 km/h round the inside of Tarzan.
const SLOW_WAY_IN := {"monaco":10.0,"spa":10.0,"zandvoort":10.0}
const SPACING := 35.0
# The shortest way in, in metres, the places of the cars standing in it are set for.
const ENTRY_LENGTH := 55.0
# The race ends 60 s after the player retires: by PLAYER_LIMIT seconds this many
# cars are past the wreck.
const PLAYER_LIMIT := 55.0
const PLAYER_PAST := 4
var race: Race
var circuit := "suzuka"
var cases: Array = []
var at := -1
var failures := 0
var running := false
var staged := false
var blocker := 0
var started := 0.0
var still := PackedFloat32Array()
var worst := 0.0
var gone_at := -1.0
var stopped_at := -1.0
var out_of_step := false

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func begin() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): circuit = args[0]
	cases = Array(args.slice(1)) if args.size()>1 else CASES
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://pit_blocked_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.options.grid_size = 22
	for key in ["engine","effects","music"]: race.profile.options[key] = 0.0
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	race.set_weather(false)
	race.select_circuit(circuit,false)
	race.profile.options.laps = 12
	physics_frame.connect(step)
	next_case()

func next_case() -> void:
	at += 1
	if at>=cases.size():
		print("Blocked pit entry finished with %d failures" % failures)
		quit(1 if failures else 0)
		return
	race.start_rng.seed = 1
	race.pit_rng.seed = 1
	if cases[at]=="player_wreck": race.start_session("race")
	else: race.menu_command("watch_race")
	check(race.cars.size()==22 and race.spectate==(cases[at]!="player_wreck"),"%s 22 cars on the grid" % cases[at])
	still.resize(22)
	still.fill(0.0)
	worst = 0.0
	gone_at = -1.0
	stopped_at = -1.0
	out_of_step = false
	staged = false
	running = true

func put(i: int, d: float, out: float, yaw: float) -> void:
	var track := race.track
	var s := Track.LINE+track.pit_from+d
	var lane := out*track.pit_side
	# Where the pit lane follows its own path, away from the road, out is measured along that path.
	race.cars[i].place(track.pit_road(s,lane),track.pit_direction(s).rotated(Vector3.UP,yaw),s,lane,track.surface_up(s))
	race.cars[i].on_pit_route = track.pit_stretch(s)!=null
	race.clocks[i].restart_in_lap(1,s,race.elapsed)

# The field runs up to the pit entry in line, called in, with the blocking car already there.
func stage() -> void:
	staged = true
	started = race.elapsed
	blocker = 0 if cases[at] in ["player_wreck","parked"] else 21
	var place := 0
	for i in range(22):
		if i==blocker: continue
		put(i,-500.0-place*SPACING,race.track.line_at(Track.LINE+race.track.pit_from-500.0-place*SPACING)*race.track.pit_side,0.0)
		race.pit_called[i] = true
		place += 1
	var car := race.cars[blocker]
	# A short way in, as at Monaco, has the standing car as far through it as a long one does.
	var short := minf(1.0,race.track.pit_taper/ENTRY_LENGTH)
	match cases[at]:
		"wreck_entry","player_wreck":
			put(blocker,30.0*short,race.track.pit_join+1.0,1.2)
			car.retire("accident")
		"wreck_lane":
			put(blocker,race.track.pit_taper+15.0,13.3,1.3)
			car.retire("suspension")
		"parked":
			put(blocker,45.0*short,race.track.pit_join+1.5,1.2)
			car.freeze = true
		"knocked_round":
			put(blocker,race.track.pit_taper+15.0,13.4,1.5*race.track.pit_side)
			race.pit_phase[blocker] = 1

func time_limit() -> float:
	return TIME_LIMIT+maxf(0.0,race.track.pit_length()-LIMIT_LANE)/Track.PIT_SPEED+SLOW_WAY_IN.get(circuit,0.0)

func step() -> void:
	if not running or race.countdown>0: return
	if not staged:
		if race.elapsed>1.0: stage()
		return
	var car := race.cars[blocker]
	var wreck := not race.clocks[blocker].retired.is_empty()
	if wreck:
		if stopped_at<0 and car.speed<0.5: stopped_at = race.elapsed
		if gone_at<0 and not car.visible: gone_at = race.elapsed
		var flagged := race.control.hazards.any(func(h: Dictionary) -> bool: return h.kind=="car" and h.car==blocker)
		if race.elapsed>started+0.5 and flagged!=car.visible: out_of_step = true
	var waiting := []
	var past := 0
	for i in range(22):
		if i==blocker and cases[at]!="knocked_round": continue
		if race.clocks[i].out_of_race(): continue
		var d := race.track.pit_approach(race.cars[i].s)
		var held := race.pit_phase[i]!=2 and race.cars[i].speed<0.7 and d>-300.0
		still[i] = still[i]+1.0/60.0 if held else 0.0
		worst = maxf(worst,still[i])
		if race.clocks[i].stops>0 or race.pit_phase[i]>0 and d>race.track.pit_taper: past += 1
		if race.clocks[i].stops<1 or race.pit_phase[i]>0: waiting.append(i)
	var out: bool = cases[at]=="player_wreck"
	if not waiting.is_empty() and race.elapsed-started<(PLAYER_LIMIT if out else time_limit()): return
	running = false
	var name := "%s %s" % [circuit,cases[at]]
	print("  %.0f s for the field to stop, longest standing still on the way %.1f s" % [race.elapsed-started,worst])
	if out: check(past>=PLAYER_PAST,"%s %d or more cars get past in %.0f s (%d)" % [name,PLAYER_PAST,PLAYER_LIMIT,past])
	else: check(waiting.is_empty(),"%s every other car makes its stop %s" % [name,str(waiting)])
	check(worst<=STILL_LIMIT,"%s no car stands still over %d s (%.1f)" % [name,roundi(STILL_LIMIT),worst])
	if wreck:
		check(gone_at>0 and gone_at-stopped_at<Race.RaceControl.PIT_WRECK_CLEAR+1.0,"%s marshals take the wreck away within %.0f s of it stopping (%.1f)" % [name,Race.RaceControl.PIT_WRECK_CLEAR+1.0,gone_at-stopped_at])
		check(not out_of_step,"%s its flag stays exactly as long as the wreck" % name)
	elif cases[at]=="parked": check(car.visible and race.clocks[0].retired.is_empty(),"%s the standing car is left alone" % name)
	race.menu_command("home")
	next_case.call_deferred()
