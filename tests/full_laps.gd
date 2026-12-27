extends SceneTree

# Every car, the player included, drives one full Quick Race lap on each circuit.
# The player follows the rival driving logic through controller axis events. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Suzuka := preload("res://src/tracks/suzuka.gd")
const LIMIT_SECONDS := 420
var race: Race
var circuits: Array = Profile.CIRCUITS.keys()
var index := -1
var ticks := 0
var failures := 0
var widest_lane := 0.0
var beyond_edge := 0.0
var count := 22
var widest_at := ""
var seen_recoveries := []
var top_speed := 0.0
var top_gear := 1
var highest := -INF
var lowest := INF
var crossed_over := false
var crossed_under := false
var opening_contacts := 0
var order := []
var passes := 0
var all_passes := 0
var worn := false
var rain := false

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	# Optional circuit ids after "--" run only those circuits, each from a fresh start.
	# "skill=N" picks the rival skill level, 0 Easy to 3 Expert; the default is Medium.
	# "worn" runs every car on 60% worn tyres with fuel for eight laps, the hardest condition.
	# "rain" runs on a wet track.
	var chosen: Array = []
	var skill := 1
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("skill="): skill = int(argument.trim_prefix("skill="))
		elif argument.begins_with("cars="): count = int(argument.trim_prefix("cars="))
		elif argument=="worn": worn = true
		elif argument=="rain": rain = true
		else: chosen.append(argument)
	if not chosen.is_empty():
		circuits = chosen
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	# This suite checks the rivals' own lines, so their deliberate mistakes are off here;
	# tests/rival_mistakes.gd covers those.
	race.rival_mistakes = false
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.rival_skill = skill
	race.profile.options.grid_size = count
	print("Rival skill ",Profile.SKILL_NAMES[skill],"  worn tyres and full tank" if worn else "","  rain" if rain else "")
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.apply_options()
	race.set_weather(rain)
	# A fixed start-light hold keeps every run the same.
	race.start_rng.seed = 1
	physics_frame.connect(step)
	next_circuit()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func next_circuit() -> void:
	index += 1
	if index>=circuits.size():
		# One lap is a small sample for one circuit, so overtaking is checked over the whole run.
		print("Place changes over all circuits: ",all_passes)
		# The pack-racing benchmark was set for the six-car field. A head-to-head
		# race can finish cleanly in grid order when the leader is faster.
		if race.cars.size()>=6:
			check(all_passes>=circuits.size(),"cars change places at least once a lap on average")
		quit(1 if failures else 0)
		return
	var id: String = circuits[index]
	var started := Time.get_ticks_msec()
	race.select_circuit(id,false)
	print("== ",id,"  lap ",race.track.length_m," m  built in ",Time.get_ticks_msec()-started," ms  planned lap ",Profile.clock_time(race.track.estimate_lap()))
	var narrowest := INF
	var where := 0.0
	var points := race.track.centres
	for i in range(points.size()-1):
		var radius := Track.bend_radius(points[posmod(i-1,points.size()-1)],points[i],points[i+1])
		if radius<narrowest:
			narrowest = radius
			where = i*Track.STEP
	print("Tightest centreline radius ",snappedf(narrowest,0.1)," m at station ",where)
	check(narrowest>=race.track.half_width+1.05,"%s inside road and curb edges do not fold" % id)
	race.start_session("race")
	check(race.cars.size()==count,"%s grid has %d cars" % [id,count])
	for car in race.cars:
		car.car_contacts = 0
		if worn:
			car.prepare(Race.FUEL_PER_LAP_KG*8.26,0.0,0.0)
			car.wear.fill(0.6)
	order = []
	passes = 0
	ticks = 0
	widest_lane = 0
	beyond_edge = 0
	seen_recoveries.resize(race.cars.size())
	seen_recoveries.fill(0)
	top_speed = 0
	top_gear = 1
	highest = -INF
	lowest = INF
	crossed_over = false
	crossed_under = false

func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)

func step() -> void:
	if index>=circuits.size() or race.track==null: return
	ticks += 1
	var command := race.rival_input(race.cars[0])
	axis(JOY_AXIS_LEFT_X,command.x)
	axis(JOY_AXIS_TRIGGER_RIGHT,command.y)
	axis(JOY_AXIS_TRIGGER_LEFT,command.z)
	Input.flush_buffered_events()
	var id: String = circuits[index]
	if ticks%1200==0: print(id," elapsed seconds ",ticks/60.0," player station ",race.cars[0].s)
	if ticks==60*12:
		opening_contacts = 0
		for car in race.cars: opening_contacts += car.car_contacts
	var done := true
	if race.countdown<=0:
		var now := []
		for i in range(race.cars.size()):
			for j in range(i+1,race.cars.size()):
				now.append(race.cars[i].s>race.cars[j].s)
		if not order.is_empty():
			for k in range(now.size()):
				if now[k]!=order[k]: passes += 1
		order = now
	for i in range(race.cars.size()):
		var car := race.cars[i]
		beyond_edge = maxf(beyond_edge,absf(car.lane)-race.track.edge_at(car.s,car.lane)-race.track.kerb_width(car.s,car.lane))
		if absf(car.lane)>widest_lane:
			widest_lane = absf(car.lane)
			widest_at = "%s at station %d" % [race.driver_name(i),roundi(fposmod(car.s,race.track.length_m))]
		if race.clocks[i].recoveries>seen_recoveries[i]:
			seen_recoveries[i] = race.clocks[i].recoveries
			print("  recovery: ",race.driver_name(i)," returned at station ",roundi(fposmod(car.s,race.track.length_m)))
		top_speed = maxf(top_speed,car.speed)
		top_gear = maxi(top_gear,car.gear)
		if race.clocks[i].lap<2: done = false
	var player := race.cars[0]
	highest = maxf(highest,player.position.y)
	lowest = minf(lowest,player.position.y)
	if id=="suzuka":
		var course: Variant = race.track
		var crossing: Vector3 = course.road(course.bridge_station)
		for car in race.cars:
			# Racing lines and side-by-side cars can pass up to the road edge from the crossing point.
			if Vector2(car.position.x-crossing.x,car.position.z-crossing.z).length()<race.track.half_width+2.5:
				if car.position.y>course.road(course.bridge_station).y-0.6: crossed_over = true
				elif car.position.y<course.road(course.under_station).y+1.5: crossed_under = true
	if done or ticks>60*LIMIT_SECONDS:
		report(id,done)
		next_circuit()

func report(id: String, done: bool) -> void:
	for i in range(race.cars.size()):
		var clock: Variant = race.clocks[i]
		print("  ",race.driver_name(i),"  lap ",Profile.clock_time(clock.last_lap),"  laps started ",clock.lap,"  recoveries ",clock.recoveries,"  station ",snappedf(race.cars[i].s,0.1))
	print("  top speed ",snappedf(top_speed*3.6,1)," km/h  top gear ",top_gear,"  widest lane ",snappedf(widest_lane,0.1)," m (",widest_at,")  player height ",snappedf(lowest,0.1)," to ",snappedf(highest,0.1)," m")
	var contacts := 0
	for car in race.cars: contacts += car.car_contacts
	print("  car-to-car contacts ",contacts,"  in the first 12 s ",opening_contacts,"  place changes ",passes)
	check(done,"%s every car completes a full lap within %d s" % [id,LIMIT_SECONDS])
	# Each touch counts once for each car involved.
	check(contacts<=12,"%s rivals leave room: at most six car-to-car touches in a lap" % id)
	all_passes += passes
	var recoveries := 0
	for clock in race.clocks: recoveries += clock.recoveries
	check(recoveries==0,"%s no car needs a recovery" % id)
	check(beyond_edge<0.05,"%s every car stays on the road or curb" % id)
	check(top_gear>=5,"%s cars reach fifth gear or higher" % id)
	if id=="spa":
		check(highest-lowest>70,"%s player climbs the mapped height range" % id)
	if id=="imola":
		check(highest-lowest>28,"%s player climbs from Tosa to Piratella and back" % id)
	if id=="bahrain":
		check(highest-lowest>15,"%s player climbs from the line to Turn 4 and Turn 13" % id)
	if id=="spielberg":
		check(highest-lowest>55,"%s player climbs from the line to Turn 3 and back" % id)
	if id=="austin":
		check(highest-lowest>25,"%s player climbs to Turn 1 and drops to Turn 20" % id)
	if id=="hungaroring":
		check(highest-lowest>33,"%s player drops into the valley after Turn 3 and climbs back" % id)
	if id=="barcelona":
		check(highest-lowest>24,"%s player climbs from Turn 1 to Turn 12" % id)
	if id=="montreal":
		check(highest-lowest<1.5,"%s player stays level on the island" % id)
	if id=="zandvoort":
		check(highest-lowest>6,"%s player rides the dunes and the banking" % id)
	if id=="interlagos":
		check(highest-lowest>36,"%s player drops to the Lago and climbs back to the line" % id)
	if id=="suzuka":
		check(crossed_over and crossed_under,"%s cars use both levels of the crossover" % id)
