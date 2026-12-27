extends SceneTree

# How the field of 22 handles overheating engines in a race. Three rivals get cooling damage:
# one it can manage, one behind another car, and one whose cooling is destroyed and who has to
# retire in its box, after which its team-mate can still stop there.
# godot --headless --fixed-fps 60 --path . --quit-after 60000 -s tests/engine_heat.gd -- [circuit]
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const MANAGED := 4
const BROKEN := 8
const TIME_LIMIT := 700.0
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func run() -> void:
	var args := OS.get_cmdline_user_args()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://engine_heat_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.options.grid_size = 22
	for key in ["engine","effects","music"]: race.profile.options[key] = 0.0
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	race.set_weather(false)
	race.select_circuit(args[0] if not args.is_empty() else "monza",false)
	race.profile.options.laps = 8
	race.start_rng.seed = 1
	race.menu_command("watch_race")
	check(race.cars.size()==22 and race.spectate,"22 cars race")
	while race.countdown>0: await physics_frame
	coasting()
	calls()
	await field()
	print("Engine heat checks finished with %d failures" % failures)
	quit(1 if failures else 0)

# A hot car lifts before the point where a cool one does.
func coasting() -> void:
	var car := race.cars[MANAGED]
	var from := car.s
	var speed := car.speed
	var cool := 0
	var hot := 0
	car.speed = 70.0
	for k in range(0,int(race.track.length_m),20):
		car.s = Track.LINE+k
		if race.speed_for(MANAGED,car.s)<car.speed: continue
		car.engine_heat = 0.26
		if race.coasts(MANAGED): cool += 1
		car.engine_heat = 0.6
		if race.coasts(MANAGED): hot += 1
	car.s = from
	car.speed = speed
	car.engine_heat = 0.0
	print("  coasting points at 70 m/s: %d at 26%% heat, %d at 60%%" % [cool,hot])
	check(hot>cool,"a rival lifts earlier the hotter its engine runs")

func calls() -> void:
	var lap := race.clocks[MANAGED].lap
	var car := race.cars[MANAGED]
	for test: Array in [[0.3,0.7,2,true,"a team calls in an engine that would not last another lap"],
			[0.7,0.75,2,false,"an engine heating slowly races on"],[0.8,0.7,2,false,"a cooling engine races on"],
			[0.3,0.7,race.race_laps,false,"nobody is called in on the last lap"]]:
		race.called_heat[MANAGED] = test[0]
		car.engine_heat = test[1]
		race.clocks[MANAGED].lap = test[2]
		race.heat_call(MANAGED)
		check((race.pit_retire[MANAGED]==1)==test[3] and race.pit_called[MANAGED]==test[3],test[4])
		race.pit_called[MANAGED] = false
	race.pit_retire[MANAGED] = 0
	race.called_heat[MANAGED] = 0.0
	race.clocks[MANAGED].lap = lap
	car.engine_heat = 0.0

func field() -> void:
	race.cars[MANAGED].cooling = 0.55
	race.cars[BROKEN].cooling = 1.0
	var mate := -1
	for i in range(22):
		if i!=BROKEN and race.pit_slot[i]==race.pit_slot[BROKEN]: mate = i
	var peak := 0.0
	var lap := 0
	var flagged := false
	var boxed := false
	var gone_at := -1.0
	var worst_healthy := 0.0
	var clock := race.clocks[BROKEN]
	while race.elapsed<TIME_LIMIT and not race.finished:
		await physics_frame
		peak = maxf(peak,race.cars[MANAGED].engine_heat)
		if race.clocks[BROKEN].lap>lap:
			lap = race.clocks[BROKEN].lap
			print("  lap %d at %.0f s: managed %.2f, broken %.2f" % [lap,race.elapsed,race.cars[MANAGED].engine_heat,race.cars[BROKEN].engine_heat])
		for i in range(22):
			if race.cars[i].cooling==0.0: worst_healthy = maxf(worst_healthy,race.cars[i].engine_heat)
		if clock.retired.is_empty(): continue
		if gone_at<0:
			if race.in_box(BROKEN): boxed = true
			if race.control.hazards.any(func(h: Dictionary) -> bool: return h.kind=="car" and h.car==BROKEN): flagged = true
			if not race.cars[BROKEN].visible:
				gone_at = race.elapsed
				race.pit_called[mate] = true
		elif race.clocks[mate].stops>0 and race.pit_phase[mate]==0: break
	print("  broken car: retired '%s' at %.0f s, gone %.1f s later; managed car peak heat %.2f, retired '%s'" % [clock.retired,clock.retired_at,gone_at-clock.retired_at,peak,race.clocks[MANAGED].retired])
	check(clock.retired=="engine" and boxed,"a car whose cooling is destroyed retires in its box")
	check(not flagged,"a retirement in the box brings out no yellow flag")
	check(gone_at>0 and gone_at-clock.retired_at<Race.RaceControl.PIT_WRECK_CLEAR+0.5 and race.pit_phase[BROKEN]==0,"the crew clears the box within %.1f s" % (Race.RaceControl.PIT_WRECK_CLEAR+0.5))
	check(race.clocks[mate].stops>0,"its team-mate can stop there afterwards")
	check(race.clocks[MANAGED].retired.is_empty() and peak>0.0,"a rival with moderate damage nurses its engine and races on")
	check(worst_healthy==0.0,"intact cars never heat up in traffic")
