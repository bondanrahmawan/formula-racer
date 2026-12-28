extends SceneTree

# Pit stops. On every circuit the pit lane clears the scenery and the bends, and the player's
# car, sent in on worn tyres, drives in under the limit, stops at its own box, leaves on new
# tyres without touching anything and loses a realistic time against the same run without a
# stop. Then an eight-lap race at Monza: rivals plan their own stops, nobody stops on the last
# lap, the player's called stop works in traffic and every car finishes. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const RUN_UP := 300.0
const RUN_OUT := 150.0
const RACE_LAPS := 8
var race: Race
var circuits: Array = Profile.CIRCUITS.keys()
var entry_only := "--entry-only" in OS.get_cmdline_user_args()
var index := -1
var failures := 0
var phase := ""
var ticks := 0
var started := -1.0
var plain_time := 0.0
var box_error := NAN
var lane_in_pit := 0.0
var lane_outside := 0.0
var fastest_in_lane := 0.0
var contacts := 0
var strikes := 0
var stop_laps := []
var wear_report := []
const Tyres := Race.Tyres

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	if not entry_only and not OS.get_cmdline_user_args().is_empty(): circuits = OS.get_cmdline_user_args()
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	# This suite checks that whole races run without recoveries, so the rivals' deliberate
	# mistakes are off here; tests/rival_mistakes.gd covers those.
	race.rival_mistakes = false
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.grid_size = 22
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	for car in race.cars: car.struck.connect(func(other: Node, _closing: float) -> void: if other is StaticBody3D or other is Race.Car: contacts += 1)
	race.menu.show_page("race_options")
	press_menu("Starting tyres")
	race.start_session("race")
	check(race.cars[0].compound==Tyres.HARD and race.cars[0].tyre_grip()<1.0,"the chosen hard set changes starting grip")
	race.start_session("trial")
	check(race.cars[0].compound==Tyres.SOFT and race.cars[0].wear_per_metre==0.0,"time trials use the fixed reference tyres")
	race.profile.options.start_tyre = Tyres.SOFT
	physics_frame.connect(step)
	next_circuit()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func press_menu(prefix: String) -> void:
	for item in race.menu.column.get_children():
		if item is Button and item.text.begins_with(prefix):
			item.pressed.emit()
			return
	check(false,"missing menu button "+prefix)

func next_circuit() -> void:
	index += 1
	if index>=circuits.size():
		if not OS.get_cmdline_user_args().is_empty():
			print("Pit passes finished with %d failures" % failures)
			quit(1 if failures else 0)
			return
		start_long_race()
		return
	var id: String = circuits[index]
	race.select_circuit(id,false)
	print("== ",id)
	check_entry(id)
	if entry_only:
		await process_frame
		next_circuit()
		return
	check_layout(id)
	begin_pass("plain")

func check_entry(id: String) -> void:
	race.start_session("race")
	check(race.cars.size()==22,id+" entry checks use 22 cars")
	var car := race.cars[0]
	var track := race.track
	var start := Track.LINE+track.pit_from
	var side := track.pit_side
	race.pit_called[0] = true
	for d in [-150.0,-0.1,0.0,track.pit_taper*0.4,track.pit_taper+1.0]:
		car.s = start+d
		car.linear_velocity = track.direction(car.s)*30.0
		car.lane = track.edge_at(car.s,side)*side
		race.update_pit(0,0.016)
	check(race.pit_phase[0]==0 and race.pit_called[0] and race.clocks[0].pit_entry_laps.is_empty(),id+" missed entry keeps the booking")
	var at := track.pit_taper*0.8
	car.s = start+track.length_m+at
	car.linear_velocity = track.direction(car.s)*20.0
	for out in [-Track.PIT_FAST,track.pit_divider(at)-0.1,track.paved_pit_side(car.s)+0.1]:
		car.lane = out*side
		race.update_pit(0,0.016)
	check(race.pit_phase[0]==0,id+" the opposite side, divider exterior and runoff stay manual")
	car.lane = track.pit_lane_at(at)
	car.linear_velocity = -track.direction(car.s)*10.0
	race.update_pit(0,0.016)
	check(race.pit_phase[0]==0,id+" reverse travel stays manual")
	car.linear_velocity *= -1.0
	race.update_pit(0,0.016)
	check(race.pit_phase[0]==1 and not race.pit_called[0],id+" next lap entry accepts the booking")
	race.pit_phase[0] = 0
	race.update_pit(0,0.016)
	check(race.pit_phase[0]==Race.PIT_THROUGH,id+" unbooked entry skips service")
	car.s = start+track.length_m+track.pit_length()
	race.update_pit(0,0.016)
	check(race.pit_phase[0]==0 and race.clocks[0].stops==0,id+" drive through releases control")

# The pit lane follows the road through bends no tighter than it can, keeps its boxes on the
# level part, and no scenery stands in it apart from the pit wall.
func check_layout(id: String) -> void:
	var track := race.track
	var span := track.pit_length()
	var tightest := INF
	for k in range(int(span/Track.STEP)):
		var s := Track.LINE+track.pit_from+k*Track.STEP
		if track.pit_stretch(s)!=null: continue
		# Only a lane on the inside of a bend can fold.
		var turn := (track.road(s)-track.road(s-6)).cross(track.road(s+6)-track.road(s)).y
		if turn*track.pit_side>0.0: continue
		tightest = minf(tightest,Track.bend_radius(track.road(s-6),track.road(s),track.road(s+6)))
	print("  pit lane ",roundi(span)," m from ",roundi(track.pit_from)," to +",roundi(track.pit_to)," m; tightest road radius beside it ",roundi(tightest)," m")
	# The lane's paved edge keeps a radius of 18 m or more; at Zandvoort it runs round the inside of Tarzan.
	check(tightest>Track.PIT_EDGE+18.0,"%s the pit lane does not fold in a bend" % id)
	# A lane on its own path turns no tighter than its walls and a car need.
	if track.pit_route!=null:
		for stretch in track.pit_route.stretches:
			var bend := INF
			for k in range(3,stretch.points.size()-3):
				bend = minf(bend,Track.bend_radius(stretch.points[k-3],stretch.points[k],stretch.points[k+3]))
			print("  own path from ",roundi(stretch.start)," to ",roundi(stretch.end)," m; tightest radius ",roundi(bend)," m")
			check(bend>14.0,"%s the pit lane's own path does not fold in a bend" % id)
	check(track.pit_box_at(0)>=track.pit_taper+20.0 and track.pit_box_at(10)<=span-track.pit_taper,"%s every box is on the level part of the lane" % id)
	var blocked := []
	var line_point := track.road(Track.LINE)
	# Boxes left as nodes and those drawn in the scenery batch, each as a unit cube's pose.
	var poses: Array[Transform3D] = []
	for child in track.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh:
			poses.append(child.global_transform*Transform3D(Basis.from_scale(child.mesh.size),Vector3.ZERO))
	for pose in track.scenery.box_poses: poses.append(track.global_transform*pose)
	for pose in poses:
		var size: Vector3 = pose.basis.get_scale()
		if size.x>200 or pose.origin.distance_to(line_point)>span+150: continue
		if is_equal_approx(size.x,0.5) and is_equal_approx(size.y,0.9): continue
		for corner in [Vector3(-1,-1,-1),Vector3(1,-1,-1),Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(0,-1,0)]:
			var world: Vector3 = pose*(0.5*corner)
			if track.pit_route!=null:
				var near: Vector2 = track.pit_route.nearest(world.x,world.z)
				if near.x<4.2 and world.y<near.y+2.0:
					blocked.append("%s at %s, %.1f m from the lane's own path" % [size,world,near.x])
					break
			var s := nearest_station(world)
			var d := track.pit_progress(s)
			if d<0.0 or d>span or track.pit_stretch(s)!=null: continue
			var centre := track.road(s)
			# Roofs can overhang the lane without obstructing a car.
			if world.y>centre.y+2.0: continue
			var lane := (world-centre).dot(track.road(s,1)-centre)*track.pit_side
			# At its ends the lane narrows and runs in to the road, and scenery may stand beyond it.
			if lane>minf(Track.PIT_WALL+0.4,track.pit_divider(d)+0.2) and lane<Track.PIT_EDGE-Track.PIT_FAST+absf(track.pit_lane_at(d)):
				blocked.append("%s at %d m, %.1f m out" % [size,roundi(d),lane])
				break
	check(blocked.is_empty(),"%s no scenery stands in the pit lane %s" % [id,str(blocked.slice(0,3))])

func nearest_station(world: Vector3) -> float:
	var best := INF
	var station := 0.0
	var points := race.track.centres
	for i in range(0,points.size(),2):
		var gap := Vector2(points[i].x-world.x,points[i].z-world.z).length_squared()
		if gap<best:
			best = gap
			station = i*Track.STEP
	return race.track.progress(world,station)

func begin_pass(kind: String) -> void:
	phase = kind
	ticks = 0
	started = -1.0
	box_error = NAN
	lane_in_pit = 0.0
	lane_outside = 0.0
	fastest_in_lane = 0.0
	race.profile.options.laps = 3
	race.start_session("race")
	for k in range(1,race.cars.size()):
		var other := race.cars[k]
		other.visible = false
		other.freeze = true
		other.collision_layer = 0
		other.collision_mask = 0

func axes(command: Vector3) -> void:
	for pair in [[JOY_AXIS_LEFT_X,command.x],[JOY_AXIS_TRIGGER_RIGHT,command.y],[JOY_AXIS_TRIGGER_LEFT,command.z]]:
		var event := InputEventJoypadMotion.new()
		event.axis = pair[0]
		event.axis_value = pair[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()

# Approach on the racing line, brake for 120 km/h and steer through the opening.
# Send these inputs through the controller bindings while the player has control.
func entry_controls(car: Race.Car, d: float) -> Vector3:
	var track := race.track
	var look := clampf(car.speed*0.35,9.0,18.0)
	var ahead := d+look
	var lane := lerpf(track.line_at(car.s+look),track.pit_join*track.pit_side,smoothstep(track.pit_cross_from+5.0,0.0,ahead))
	if ahead>0.0:
		lane = lerpf(track.pit_join,Track.PIT_FAST,smoothstep(0.0,minf(65.0,track.pit_taper),ahead))*track.pit_side
	var target := car.to_local(track.road(car.s+look,lane))
	var speed := minf(track.target_speed(car.s+look)*0.85,sqrt(33.33**2+22.0*maxf(0.0,-d-30.0)))
	var pedal := (speed-car.speed)*0.4
	return Vector3(car.aim_turn(atan2(-target.x,target.z)),clampf(pedal,0,1),clampf(-pedal,0,1))

func step() -> void:
	if phase=="" or race.track==null: return
	ticks += 1
	var player := race.cars[0]
	var approach := race.track.pit_approach(player.s)
	if race.pit_called[0] and approach>Race.PIT_ENTRY_TRIGGER and approach<race.track.pit_taper:
		axes(entry_controls(player,approach))
	else:
		axes(race.rival_input(player))
	if phase=="race":
		race_step()
		return
	if race.countdown>0: return
	var track := race.track
	var from := Track.LINE+track.pit_from-RUN_UP
	if started<0:
		var lane := track.line_at(from)
		# Placed square to the road surface, as the race places cars; the run-up can start in a banked bend.
		player.place(track.road(from,lane),track.direction(from),from,lane,track.surface_up(from))
		player.launch_at(track.target_speed(from)*0.9)
		race.clocks[0].last_legal = from
		contacts = 0
		strikes = 0
		if phase=="stop":
			player.wear.fill(0.6)
			race.call_pit()
			press_menu("Stay out")
			check(not paused and not race.pit_called[0],"staying out resumes driving")
			race.call_pit()
			press_menu("Soft")
			race.call_pit()
			check(not race.pit_called[0],"a second pit call cancels before entry")
			race.call_pit()
			press_menu("Hard")
			check(player.compound==Tyres.SOFT and race.next_compound[0]==Tyres.HARD,"calling a compound leaves the mounted set in place")
		started = race.elapsed
		return
	var d := track.pit_approach(player.s)
	if race.clocks[0].strikes>strikes:
		strikes = race.clocks[0].strikes
		print(phase," strike at ",d," m, lane ",player.lane," m, speed ",player.speed*3.6," km/h")
	if race.pit_phase[0]==2 and is_nan(box_error): box_error = d-race.box_of(0)
	if race.pit_phase[0]>0: lane_in_pit = maxf(lane_in_pit,player.lane*track.pit_side)
	elif d<-1.0 or d>track.pit_length(): lane_outside = maxf(lane_outside,absf(player.lane))
	if race.pit_phase[0]>0 and d>track.pit_limit_start()+3.0 and d<minf(track.pit_limit_end(),track.pit_length()-track.pit_taper*0.5): fastest_in_lane = maxf(fastest_in_lane,player.speed)
	if player.s>Track.LINE+track.pit_to+RUN_OUT:
		var taken := race.elapsed-started
		var id: String = circuits[index]
		if phase=="plain":
			plain_time = taken
			check(race.clocks[0].stops==0 and race.pit_phase[0]==0,"%s no stop unless one is called" % id)
			begin_pass("stop")
		else:
			var lost := taken-plain_time
			print("  run without a stop ",snappedf(plain_time,0.01)," s, with a stop ",snappedf(taken,0.01)," s: ",snappedf(lost,0.1)," s lost; stopped ",snappedf(box_error,0.1)," m from the box; ",snappedf(fastest_in_lane*3.6,1)," km/h at most in the lane")
			check(race.clocks[0].stops==1,"%s the called stop is made once" % id)
			check(player.compound==Tyres.HARD and player.average_wear()<0.05,"%s the car leaves on new tyres" % id)
			check(absf(box_error)<2.0,"%s the car stops at its own box" % id)
			check(fastest_in_lane<Track.PIT_SPEED+0.5,"%s the car keeps to 80 km/h in the lane" % id)
			check(lane_in_pit<Track.PIT_EDGE-1.0,"%s the car stays inside the paved pit lane" % id)
			# The lane's speed limit makes a faster car lose more: the 2026 hybrid at real speed loses
			# a few seconds more than the engine-only car (Portimão, the longest lane: 31.7 s, 35.3 s
			# with the hybrid).
			check(lost>10.0 and lost<37.0,"%s a stop costs 10 to 37 s" % id)
			check(contacts==0,"%s the stop touches nothing" % id)
			check(race.clocks[0].recoveries==0 and race.clocks[0].strikes==0,"%s the stop breaks no track limits" % id)
			check(race.pit_phase[0]==0,"%s control returns after the pit exit" % id)
			next_circuit()
		return
	if race.elapsed-started>240.0:
		check(false,"%s the run reaches the pit exit within 240 s" % circuits[index])
		next_circuit()

func start_long_race() -> void:
	print("== monza, %d-lap race" % RACE_LAPS)
	race.select_circuit("monza",false)
	race.profile.options.laps = RACE_LAPS
	phase = "race"
	ticks = 0
	wear_report = []
	race.start_session("race")
	check(race.cars.size()==22,"22 cars in the long race")
	stop_laps = []
	for i in range(race.cars.size()): stop_laps.append([])

func race_step() -> void:
	var clock := race.clocks[0]
	for i in range(race.cars.size()):
		if race.pit_phase[i]==2 and (stop_laps[i].is_empty() or stop_laps[i][-1]!=race.clocks[i].lap):
			stop_laps[i].append(race.clocks[i].lap)
	if clock.lap==4 and not race.pit_called[0] and race.pit_phase[0]==0 and race.clocks[0].stops==0:
		race.call_pit()
		press_menu("Hard")
	if wear_report.size()<clock.lap and clock.lap>=1:
		wear_report.append(snappedf(race.cars[0].average_wear(),0.01))
	var all_done := true
	for c in race.clocks:
		if c.finished_at<0: all_done = false
	if all_done or ticks>60*1500:
		print("  player tyre wear at each lap start: ",wear_report)
		for i in range(race.cars.size()):
			print("  ",race.driver_name(i),"  stops on laps ",stop_laps[i],"  finished ",Profile.clock_time(race.clocks[i].total_time()),"  recoveries ",race.clocks[i].recoveries)
		check(all_done,"every car finishes %d laps" % RACE_LAPS)
		var rivals_stopping := 0
		var last_lap_stop := false
		for i in range(race.cars.size()):
			if i>0 and race.clocks[i].stops>0: rivals_stopping += 1
			if stop_laps[i].has(RACE_LAPS) or stop_laps[i].has(RACE_LAPS+1): last_lap_stop = true
		check(race.clocks[0].stops==1,"the player's called stop is made in traffic")
		check(rivals_stopping>=1,"rivals stop on worn soft tyres")
		check(race.cars[3].compound==Tyres.HARD and race.clocks[3].stops==0,"the hard-start rival finishes eight laps on its original set")
		check(not last_lap_stop,"nobody stops on the last lap")
		var recoveries := 0
		for c in race.clocks: recoveries += c.recoveries
		check(recoveries==0,"no car needs a recovery")
		check(race.menu.report.contains("1 stop"),"the results show the stops")
		quit(1 if failures else 0)
