extends "res://tests/pit_stops.gd"

# Rolling field in standing water. Use the same simulated controller as the
# isolated passes, with the player sixth and other drivers racing and pitting.
var entered := false
var grid_min := 22
var closest := INF
var closest_pitting := INF
var water_min := 1.0
var ticks_in_control := 0
var previous_d := -INF
var entry_speed := 0.0
var limit_speed := 0.0
var other_contacts := 0
var over_limit_m := 0.0
var spacing := 18.0
# Metres before the pit lane where the player starts.
var run_up := 180.0
var rival_entries := {}
var samples := []

func begin() -> void:
	circuits = OS.get_cmdline_user_args()
	if circuits.is_empty(): circuits = ["monza","monaco","barcelona","interlagos","interlagos:18:450"]
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.persist = false
	race.profile.file = "user://wet_entry_%d.cfg" % Time.get_ticks_usec()
	race.profile.options.grid_size = 22
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	physics_frame.connect(step)
	next_circuit()

func next_circuit() -> void:
	index += 1
	if index>=circuits.size():
		print("Wet traffic finished with %d failures" % failures)
		quit(1 if failures else 0)
		return
	var scenario: PackedStringArray = circuits[index].split(":")
	spacing = float(scenario[1]) if scenario.size()>1 else 18.0
	run_up = float(scenario[2]) if scenario.size()>2 else 180.0
	race.select_circuit(scenario[0],false)
	race.set_weather(true)
	race.start_rng.seed = 1
	race.start_session("race")
	race.grid_intro = 0.0
	entered = false
	grid_min = 22
	closest = INF
	closest_pitting = INF
	water_min = 1.0
	ticks_in_control = 0
	previous_d = -INF
	entry_speed = 0.0
	limit_speed = 0.0
	contacts = 0
	other_contacts = 0
	rival_entries.clear()
	samples.clear()
	over_limit_m = 0.0
	ticks = 0
	print("== ",circuits[index]," grid ",race.cars.size())

func struck(other: Node, closing: float, i: int) -> void:
	if ticks==0 or not (other is Race.Car or other is StaticBody3D): return
	if other is Race.Car and i<race.cars.find(other):
		var j := race.cars.find(other)
		print("IMPACT ",i,"/",j," frame ",ticks," phases ",race.pit_phase[i],"/",race.pit_phase[j])
		for snap in samples:
			var a: Vector3 = snap[i]
			var b: Vector3 = snap[j]
			print("gap %.2f lanes %.2f %.2f speeds %.2f %.2f" % [b.x-a.x,a.y,b.y,a.z,b.z])
	if i==0:
		contacts += 1
		print("Player contact ",other.name," d=",race.track.pit_approach(race.cars[0].s)," closing m/s=",closing)
	elif other!=race.cars[0] and (other is StaticBody3D or i<race.cars.find(other)):
		other_contacts += 1
		if other_contacts<=3: print("Rival contact ",i," with ",other.name," d=",race.track.pit_approach(race.cars[i].s)," closing m/s=",closing)

func stage_field() -> void:
	var track := race.track
	check(race.cars.size()==22 and race.player_drives(0),"player and full grid")
	var wets := 0
	for i in range(race.cars.size()):
		var car := race.cars[i]
		if not car.struck.is_connected(struck): car.struck.connect(struck.bind(i))
		var slot := 5 if i==0 else (i-1 if i<=5 else i)
		var s := Track.LINE+track.length_m+track.pit_from-run_up+(5-slot)*spacing
		var lane := track.line_at(s)
		# A called car has already begun to move across.
		if i in [2,4,6,9,12]: lane = race.pit_path(s,s-Track.LINE-track.length_m-track.pit_from)*track.pit_side
		car.place(track.road(s,lane),track.direction(s),s,lane,track.surface_up(s))
		car.launch_at(minf(38.0,track.target_speed(s)*0.75))
		race.clocks[i].last_legal = s
		race.clocks[i].lap = 1
		while race.clocks[i].next_station(Track.LINE,track.length_m)<=s:
			race.clocks[i].next_gate += 1
		if car.compound==Tyres.WET: wets += 1
		if i in [2,4,6,9,12]: race.pit_called[i] = true
	check(wets==22 and race.wet,"22 cars on full wets in rain")
	check(race.book_pit(Tyres.WET),"booked wet tyres")
	race.cars[0].wear.fill(0.35)

# The isolated passes' driver, slowed for the tyres and the water as rivals are: at Monaco the way
# in follows a hairpin, which must be braked for on standing water.
func entry_controls(car: Race.Car, d: float) -> Vector3:
	var controls := super(car,d)
	var look := clampf(car.speed*0.35,9.0,18.0)
	var pace := car.condition_pace()*(1.0-Race.PIT_WET_MARGIN*race.line_wetness)
	var speed := minf(race.track.target_speed(car.s+look)*0.85*pace,sqrt(33.33**2+22.0*maxf(0.0,-d-30.0)))
	var pedal := (speed-car.speed)*0.4
	return Vector3(controls.x,clampf(pedal,0,1),clampf(-pedal,0,1))

func step() -> void:
	if race.countdown>0.0 or index>=circuits.size(): return
	if ticks==0: stage_field()
	ticks += 1
	if ticks%10==0:
		var snap := PackedVector3Array()
		for c in race.cars: snap.append(Vector3(c.s,c.lane,c.speed))
		samples.append(snap)
		if samples.size()>7: samples.pop_front()
	var track := race.track
	var player := race.cars[0]
	var d := track.pit_approach(player.s)
	var active := 0
	for i in range(race.cars.size()):
		var car := race.cars[i]
		if car.visible and not car.freeze and not race.clocks[i].out_of_race(): active += 1
		if i>0 and race.pit_phase[i]==1 and not rival_entries.has(i) and track.pit_approach(car.s)>=track.pit_limit_start():
			rival_entries[i] = car.speed*3.6
		if i==0 or d< -50.0 or d>track.pit_taper: continue
		var gap := player.position.distance_to(car.position)
		if race.pit_phase[i]>0: closest_pitting = minf(closest_pitting,gap)
		else: closest = minf(closest,gap)
	if active<grid_min:
		for i in range(race.cars.size()):
			if race.clocks[i].out_of_race(): print("Car ",i," out: ",race.clocks[i].retired," at player d=",d)
	grid_min = mini(grid_min,active)
	water_min = minf(water_min,minf(player.wetness,player.line_wetness))
	if not entered and race.pit_phase[0]==0:
		# The simulated driver also watches slower traffic on the way in, cars crossing over included.
		var command := entry_controls(player,d)
		for i in range(1,race.cars.size()):
			var other := race.cars[i]
			var gap := race.gap_to(player,other)
			if gap<=0.0 or gap>20.0 or absf(player.lane-other.lane)>4.5: continue
			var pedal := (other.speed+gap-Race.PIT_GAP-player.speed)*0.4
			command.y = minf(command.y,maxf(0.0,pedal))
			command.z = maxf(command.z,minf(1.0,-pedal))
		axes(command)
		if d>Race.PIT_ENTRY_TRIGGER: ticks_in_control += 1
		if d>track.pit_taper:
			check(false,"missed entrance")
			next_circuit()
			return
	elif not entered:
		entered = true
		print("Active at handoff ",active)
		entry_speed = player.speed*3.6
		print("Handoff d=%.2f m, lane=%.2f m, road edge=%.2f m, speed=%.1f km/h" % [d,player.lane*track.pit_side,track.half_width,entry_speed])
		check(ticks_in_control>0 and race.pit_phase[0]==1 and track.inside_pit_entry(player.s,player.lane),"manual approach then physical handoff")
		axes(Vector3.ZERO)
	if previous_d<track.pit_limit_start() and d>=track.pit_limit_start(): limit_speed = player.speed*3.6
	if d>=track.pit_limit_start() and d<minf(track.pit_limit_end(),track.pit_length()-track.pit_taper*0.4) and player.speed*3.6>80.0:
		over_limit_m += d-maxf(previous_d,track.pit_limit_start())
	previous_d = d
	if ticks%600==0: print("  simulated seconds ",ticks/60.0," d=",snappedf(d,0.1)," phase=",race.pit_phase[0])
	if entered and race.pit_phase[0]==0 or ticks>60*100:
		var clock := race.clocks[0]
		print("Active min %d water min %.3f nearest racing %.1f m pitting %.1f m limit line %.2f km/h stops %d strikes %d recoveries %d player contacts %d other contacts %d" % [grid_min,water_min,closest,closest_pitting,limit_speed,clock.stops,clock.strikes,clock.recoveries,contacts,other_contacts])
		check(grid_min==22 and water_min>=Tyres.STANDING_WATER and race.wet,"full active grid and standing water")
		print("Rival speeds at line in km/h ",rival_entries)
		check(rival_entries.size()==5 and rival_entries.values().max()<=80.0,"five called rivals cross at or below 80 km/h")
		check(closest<35.0 and closest_pitting<40.0,"nearby racing and pitting traffic")
		print("Distance above 80 km/h within restricted lane %.2f m" % over_limit_m)
		check(limit_speed>0.0 and limit_speed<=80.0 and over_limit_m==0.0,"at most 80 km/h from limit line")
		check(clock.stops==1 and player.compound==Tyres.WET and player.average_wear()<0.05,"one service on fresh wets")
		check(contacts==0 and clock.strikes==0 and clock.recoveries==0,"clean player run")
		check(other_contacts==0,"no rival contacts")
		check(race.pit_phase[0]==0 and d>=track.pit_length()-1.0 and race.player_drives(0),"manual control at exit")
		next_circuit()
