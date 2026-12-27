extends SceneTree

# Rival mistakes and driven qualifying at Monza. A rival's chance of a mistake rises in the
# wet, on worn, cold or overheated tyres and with damage; a late brake costs time or runs the
# car wide, a lock-up stops the front wheels turning, and too much throttle out of a bend in
# the rain slides the car. Then qualifying: the rivals leave the pit exit one after another
# behind the driver, drive their own flying laps, and the grid comes from those laps.
# Nothing here saves.
const Car := preload("res://src/car/car.gd")
const Tyres := preload("res://src/car/tyres.gd")
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const DT := 1.0/60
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

func wait(seconds: float) -> void:
	for k in range(roundi(seconds/DT)):
		await physics_frame

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.laps = 3
	race.profile.options.grid_size = 2
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	race.select_circuit("monza",false)
	await physics_frame
	await chances()
	await forced_mistakes()
	race.profile.options.grid_size = 6
	race.apply_options()
	await qualifying()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func chances() -> void:
	race.start_session("race")
	var car := race.cars[1]
	var base := race.mistake_chance(1)
	race.line_wetness = 1.0
	var wet := race.mistake_chance(1)
	race.line_wetness = 0.0
	car.wear.fill(0.7)
	var worn := race.mistake_chance(1)
	car.wear.fill(0.0)
	car.set_tyre_temperature(40.0)
	var cold := race.mistake_chance(1)
	car.set_tyre_temperature(Tyres.window_centre(car.compound))
	car.front_wing = 1.0
	var damaged := race.mistake_chance(1)
	car.front_wing = 0.0
	print("mistake chance per braking zone: dry %.4f, wet %.4f, worn %.4f, cold tyres %.4f, no front wing %.4f" % [base,wet,worn,cold,damaged])
	check(base>0.0 and wet>base*2.0 and worn>base*1.3 and cold>base*1.3 and damaged>base*1.3,"mistakes are more likely in the wet, on worn or cold tyres and with damage")
	race.profile.options.rival_skill = 3
	var expert := race.mistake_chance(1)
	race.profile.options.rival_skill = 0
	var easy := race.mistake_chance(1)
	race.profile.options.rival_skill = 1
	check(easy>base and expert<base,"easier rivals make more mistakes")
	check(race.mistake_chance(0)==0.0,"the driver's own car makes no rival mistakes")

# The rival drives from the grid to the far end of the first chicane, with the driver's car out
# of the way; returns the time it takes. A mistake of the given kind is forced at the first
# braking zone, or none when kind is -1. Also returns the rival's widest lane and the most it
# slid or locked its front wheels.
func first_chicane(kind: int, water := 0.0) -> Dictionary:
	race.set_weather(water>0.5)
	race.start_session("race")
	var player := race.cars[0]
	player.visible = false
	player.freeze = true
	player.collision_layer = 0
	player.collision_mask = 0
	# Isolate the selected error from the random draws of a fresh race.
	race.mistake_rng.seed = 404
	race.forced_mistake = kind
	var rival := race.cars[1]
	var finish: float = race.track.bends[0].y+150.0
	while race.countdown>0: await physics_frame
	var start := race.elapsed
	var widest := 0.0
	var locked := 0.0
	var slide := 0.0
	var made := race.mistakes[1]
	while rival.s<finish and race.elapsed-start<60.0:
		await physics_frame
		widest = maxf(widest,absf(rival.lane))
		if rival.speed>10.0 and rival.wheel_grounded[0]:
			locked = maxf(locked,1.0-rival.spin[0]*Car.WHEEL_RADIUS/rival.speed)
		var heading := rival.global_transform.basis.z
		if rival.speed>8.0:
			slide = maxf(slide,heading.angle_to(rival.linear_velocity.normalized()))
	race.forced_mistake = -1
	return {"time":race.elapsed-start,"widest":widest,"locked":locked,"slide":slide,"made":race.mistakes[1]-made,"recoveries":race.clocks[1].recoveries}

func forced_mistakes() -> void:
	var clean: Dictionary = await first_chicane(-1)
	var late: Dictionary = await first_chicane(Race.LATE_BRAKE)
	var lock: Dictionary = await first_chicane(Race.LOCK_UP)
	print("to the end of the first chicane: clean %s; late brake %s; lock-up %s" % [clean,late,lock])
	check(clean.made==0 and late.made==1 and lock.made==1,"a forced mistake is made once")
	check(late.time>clean.time+0.3 or late.widest>clean.widest+2.0 or late.recoveries>0,"braking too late costs time or runs the car wide")
	check(lock.locked>clean.locked+0.3,"a lock-up stops the front wheels turning")
	var wet_clean: Dictionary = await first_chicane(-1,1.0)
	var wet_spin: Dictionary = await first_chicane(Race.EXIT_SLIDE,1.0)
	print("in the rain: clean %s; too much throttle on the exit %s" % [wet_clean,wet_spin])
	check(wet_spin.made==1 and wet_spin.slide>wet_clean.slide+0.05,"too much throttle out of a wet bend slides the car")
	check(wet_spin.recoveries==0 and wet_spin.time<wet_clean.time+4.0,"driver catches the wet slide without a reset")
	race.set_weather(false)

func qualifying() -> void:
	race.profile.options.qualifying = true
	race.start_session("qualify")
	var visible := 0
	for car in race.cars:
		if car.visible: visible += 1
	check(visible==1,"qualifying starts with the driver alone on track")
	while race.countdown>0: await physics_frame
	# The driver's lap, driven by the rival logic. The rivals leave the start behind it.
	var first_at := roundi(Race.QUALIFYING_GAP*1.5*60)
	var second_at := roundi(Race.QUALIFYING_GAP*2.5*60)
	var first := 0
	var limit := 60*400
	var ticks := 0
	while not race.menu.visible and ticks<limit:
		if ticks==first_at or ticks==second_at:
			var count := 0
			for car in race.cars:
				if car.visible: count += 1
			if ticks==first_at: first = count
			else: visible = count
		var command := race.rival_input(race.cars[0])
		for pair in [[JOY_AXIS_LEFT_X,command.x],[JOY_AXIS_TRIGGER_RIGHT,command.y],[JOY_AXIS_TRIGGER_LEFT,command.z]]:
			var event := InputEventJoypadMotion.new()
			event.axis = pair[0]
			event.axis_value = pair[1]
			Input.parse_input_event(event)
		Input.flush_buffered_events()
		await physics_frame
		ticks += 1
	print("cars on track %.0f s after the start: %d, %.0f s after: %d" % [Race.QUALIFYING_GAP*1.5,first,Race.QUALIFYING_GAP*2.5,visible])
	check(first==2 and visible==3,"rivals join one after another")
	print("after the driver's lap: ",race.menu.summary)
	check(race.menu.page=="results" and race.menu.summary.contains("provisional"),"the driver's lap shows a provisional grid while rivals are still out")
	check(not race.cars[0].visible,"the driver's car leaves the track after its lap")
	ticks = 0
	while not race.qualifying_final and ticks<60*240:
		await physics_frame
		ticks += 1
	print(race.menu.report)
	check(race.qualifying_final and paused,"qualifying ends when every rival has set a time")
	var driven := true
	for i in range(1,race.cars.size()):
		var t: float = race.qualifying_times.get(i,0.0)
		if t<=0.0 or not is_equal_approx(t,race.clocks[i].session_best): driven = false
	check(driven,"every rival's grid time is a lap it drove")
	var estimate := race.track.estimate_lap()
	var close := true
	for i in range(1,race.cars.size()):
		if absf(race.qualifying_times[i]/estimate-1.0)>0.12: close = false
	check(close,"rival laps are within 12% of the planned lap")
	var sorted := true
	for k in range(1,race.grid_order.size()):
		var a: float = race.qualifying_times[race.grid_order[k-1]]
		var b: float = race.qualifying_times[race.grid_order[k]]
		if a>0.0 and b>0.0 and a>b: sorted = false
	check(sorted and race.grid_order.size()==race.cars.size(),"the grid follows the lap times")
	paused = false
	# Ending qualifying early keeps the laps already set and estimates the rest.
	race.start_session("qualify")
	while race.countdown>0: await physics_frame
	await wait(5.0)
	race.menu_command("end_qualifying")
	check(race.qualifying_final and race.grid_order.size()==race.cars.size(),"ending qualifying early still sets a full grid")
	paused = false
