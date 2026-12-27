extends SceneTree

const Race := preload("res://src/race/race.gd")
const Flags := preload("res://src/race/race_control.gd")
var hits := 0

func _initialize() -> void:
	run.call_deferred()

func contact(other: Node, race: Race, i: int) -> void:
	if other==race.control.safety_car:
		hits += 1
		print("SC contact ",race.elapsed," car ",i," station ",race.cars[i].s," speed ",race.cars[i].speed," SC ",race.control.sc_s," speed ",race.control.sc_speed)
	elif other is StaticBody3D:
		print("Track contact ",race.elapsed," car ",i," at ",race.cars[i].s," body ",other.name)
	elif other is RigidBody3D and i<race.cars.find(other):
		print("Contact ",race.elapsed," cars ",i," ",race.cars.find(other)," at ",race.cars[i].s)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): args = PackedStringArray(["monza","1","dry","1"])
	var render := args.size()>4 and args[4]=="render"
	if render: AudioServer.set_bus_mute(0,true)
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://safety_train_test.cfg"
	root.add_child(race)
	race.random_faults = false
	race.profile.options.grid_size = 22
	var full := args.size()>4 and args[4]=="eight"
	var unlap := args.size()>4 and args[4]=="unlap"
	race.profile.options.laps = 8 if full else (21 if unlap else 5)
	race.profile.options.frame_limit = 3
	race.profile.options.rival_skill = int(args[1])
	race.profile.options.engine = 0.8 if render else 0.0
	race.profile.options.music = 0
	race.profile.options.effects = 0
	race.apply_options()
	race.select_circuit(args[0],false)
	race.set_weather(args[2]=="wet")
	race.set_spectate(true)
	race.start_rng.seed = 1
	race.start_session("race")
	race.grid_intro = 0
	var c := race.control
	for i in range(race.cars.size()): race.cars[i].body_entered.connect(contact.bind(race,i))
	while race.countdown>0: await physics_frame
	print(args," grid=",race.cars.size()," wet=",race.session_wet," skill=",race.profile.options.rival_skill)
	if race.cars.size()!=22 or race.session_wet!=(args[2]=="wet"):
		quit(1)
		return
	if DisplayServer.get_name()=="headless": race.set_process(false)
	while race.elapsed<float(args[3]): await physics_frame
	var backmarker := -1
	var length := race.track.length_m
	if unlap:
		# Seed a one-lap deficit without moving a body. All subsequent timing and
		# motion, including the extra lap, come from the ordinary physics loop.
		var order := race.ordered_grid()
		backmarker = order[2]
		for i in order:
			if i==backmarker: continue
			race.cars[i].s += length
			race.clocks[i].last_legal += length
			race.clocks[i].next_gate += race.clocks[i].GATES
			race.clocks[i].lap += 1
		print("unlap car=",backmarker," length=",length)
	c.add_hazard(race.cars[0].s,10,40,"car")
	c.deploy(Flags.SAFETY_CAR)
	if full:
		await eight_laps(race)
		return
	if render:
		while c.collected_at<0 and race.elapsed<60: await physics_frame
		var start := Time.get_ticks_usec()
		var frames := Engine.get_frames_drawn()
		for k in range(600): await physics_frame
		var fps := (Engine.get_frames_drawn()-frames)*1000000.0/(Time.get_ticks_usec()-start)
		print("window=",DisplayServer.window_get_size()," fps=",fps," motor=",c.motor.playing," collected=",c.collected_at," SC contacts=",hits)
		quit(0 if c.motor.playing and c.collected_at>=0 and hits==0 else 1)
		return
	var before := 0
	for car in race.cars: before += car.car_contacts
	var collected := false
	var returned := false
	var compressed := false
	var best_gap := INF
	var individual := false
	var released_at := -INF
	var passed := false
	var joined := false
	var laps := 0
	var gates := 0
	var valid := true
	for tick in range(36000):
		await physics_frame
		if tick%1800==0:
			print("t=%.1f leader=%.0f sc=%.0f exit=%s collected=%.1f ending=%s gone=%s" % [race.elapsed,race.cars[c.leader()].s,c.sc_s,c.exiting,c.collected_at,c.ending,c.sc_gone])
		if backmarker>=0:
			var car := race.cars[backmarker]
			var clock := race.clocks[backmarker]
			var lead := c.leader()
			var deficit := race.cars[lead].s-car.s
			if c.released.has(backmarker) and released_at==-INF:
				released_at = car.s
				laps = clock.lap
				gates = clock.next_gate
				valid = deficit>length and race.clocks[lead].lap==laps+1
				print("wave release t=",race.elapsed," deficit=",deficit)
			if c.catching_tail.has(backmarker) and not passed:
				passed = released_at!=-INF and car.s+length>c.sc_s+12.0 and deficit<length and c.restricted(backmarker,car.s)
				print("wave passed t=",race.elapsed," deficit=",deficit)
			if tick%600==0 and not joined:
				print("wave t=",race.elapsed," deficit=",deficit," lane=",car.lane," speed=",car.speed)
			if passed and not joined and not c.catching_tail.has(backmarker):
				var tail := INF
				for j in range(22):
					if j!=backmarker: tail = minf(tail,race.cars[j].s-car.s)
				joined = tail>0.0 and tail<=40.0 and clock.lap==race.clocks[lead].lap and clock.lap>laps and clock.next_gate-gates>=clock.GATES and car.s-released_at>=length
				print("wave tail t=",race.elapsed," distance=",car.s-released_at," gap=",tail," gates=",clock.next_gate-gates," joined=",joined)
				if not joined:
					quit(1)
					return
			if (c.ending and not joined) or (released_at!=-INF and not passed and not c.released.has(backmarker)):
				print("unlap incomplete t=",race.elapsed)
				quit(1)
				return
		if c.collected_at>=0: collected = true
		if collected and not c.sc_gone and tick%30==0:
			var gaps: Array[float] = [0.0]
			for i in range(race.cars.size()):
				if c.eligible(i): gaps.append(c.gap_to_safety_car(race.cars[i]))
			gaps.sort()
			var widest := 0.0
			for i in range(1,gaps.size()): widest = maxf(widest,gaps[i]-gaps[i-1])
			best_gap = minf(best_gap,widest)
			if c.field_together(): compressed = true
		if c.returning: returned = true
		if not c.restart_lines.is_empty(): individual = true
		if c.state==Flags.GREEN and c.restart_lines.is_empty(): break
	var contacts := -before
	var penalties := 0.0
	for car in race.cars: contacts += car.car_contacts
	for clock in race.clocks: penalties += clock.penalty
	print("best largest gap (m)=",best_gap)
	print("end t=",race.elapsed," SC hits=",hits," contact events=",contacts," penalty seconds=",penalties," collected=",collected," compressed=",compressed," returned=",returned," individual=",individual," green=",c.state==Flags.GREEN)
	if backmarker>=0: valid = valid and joined and passed and compressed and c.return_due.is_empty()
	quit(0 if valid and contacts==0 and hits==0 and collected and returned and individual and c.state==Flags.GREEN and c.restart_lines.is_empty() and penalties==0 else 1)

# Run through classification, observing the real timing line and any later deployments.
func eight_laps(race: Race) -> void:
	var c := race.control
	var length := race.track.length_m
	var start := race.cars[c.leader()].s
	var start_time := race.elapsed
	var green := false
	var queued := false
	var returned := false
	var valid := race.race_laps==8 and race.cars.size()==22
	var contacts := 0
	var penalties := 0.0
	for car in race.cars: contacts += car.car_contacts
	for clock in race.clocks: penalties += clock.penalty
	print("start t=",start_time," laps=",race.race_laps," grid=",race.cars.size()," station=",start)
	for tick in range(90000):
		await physics_frame
		if not c.released.is_empty() or not c.catching_tail.is_empty(): valid = false
		if tick%1800==0:
			var first := race.ordered_grid()[0]
			print("t=%.1f lap=%d state=%d ending=%s" % [race.elapsed,race.clocks[first].lap,c.state,c.ending])
		if not green:
			queued = queued or c.collected_at>=0
			returned = returned or c.returning
			if c.state==Flags.GREEN:
				green = true
				var distance := (race.cars[c.leader()].s-start)/length
				for car in race.cars: contacts -= car.car_contacts
				for clock in race.clocks: penalties -= clock.penalty
				print("restart t=",race.elapsed," neutral laps=",distance," seconds=",race.elapsed-start_time," contacts=",-contacts," SC hits=",hits," penalties=",-penalties)
				valid = valid and distance>0 and distance<=1.001 and queued and returned and c.hazards.is_empty() and contacts==0 and penalties==0
		if race.finished: break
	var finishers := 0
	var completed := 0
	for clock in race.clocks:
		if clock.finished_at>=0: finishers += 1
		completed = maxi(completed,clock.lap_times.size())
	print("finish t=",race.elapsed," finished=",race.finished," completed laps=",completed," finishers=",finishers," SC hits=",hits)
	quit(0 if valid and green and race.finished and completed==8 and hits==0 else 1)
