extends SceneTree

# Gravel traps and race control. First a car on open ground: gravel slows a coasting car much
# more than grass, and paved run-off drives like road. Then a race at Monza: retirements and
# debris raise yellow flags, passing under them is a penalty, debris can puncture a tyre until
# it is cleared, the virtual safety car holds a speed delta, the safety car queues the field
# and calls worn cars in, and a car stopped in the gravel is stuck there. Nothing here saves.
const Car := preload("res://src/car/car.gd")
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const RaceControl := preload("res://src/race/race_control.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const DT := 1.0/60
const AREA := Vector3(50000,0,0)
var failures := 0
var made: Array[Node] = []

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
	await open_ground()
	for node in made: node.queue_free()
	made.clear()
	await physics_frame
	await circuit()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

# Speed after coasting 2 s from 30 m/s with every wheel 12 m right of the centreline.
func coast(car: Car, runoff: float, paved: bool) -> float:
	car.place(AREA,Vector3(0,0,1),0,12.0)
	car.prepare(0.0,0.0,0.0)
	car.lane = 12.0
	car.runoff_side = runoff
	car.runoff_paved = paved
	await physics_frame
	await physics_frame
	car.launch_at(30.0)
	for k in range(120):
		car.drive(0,0,0,DT)
		await physics_frame
	return car.speed

func open_ground() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(4000,1,4000)
	shape.shape = form
	ground.add_child(shape)
	ground.position = AREA+Vector3(0,-0.5,0)
	root.add_child(ground)
	made.append(ground)
	var car := Car.new()
	car.setup(Color.RED,{"engine":Sound.engine_sample(true),"engine_off":Sound.engine_sample(false),"exhaust":Sound.exhaust_sample(),"curb":Sound.curb_sample(),"shift":Sound.shift_sample(),"pop":Sound.pop_sample(),"tires":Sound.tire_sample(),"impact":Sound.impact_sample()})
	root.add_child(car)
	made.append(car)
	car.paved_pit_side = 0.0
	var on_grass := await coast(car,-1.0,false)
	var grass_surface := car.wheel_surface.duplicate()
	var on_gravel := await coast(car,1.0,false)
	var gravel_surface := car.wheel_surface.duplicate()
	var on_paved := await coast(car,1.0,true)
	var paved_surface := car.wheel_surface.duplicate()
	print("speed after coasting 2 s from 30 m/s: grass %.1f, gravel %.1f, paved run-off %.1f m/s; surfaces %s %s %s" % [on_grass,on_gravel,on_paved,grass_surface,gravel_surface,paved_surface])
	check(gravel_surface.count(Car.GRAVEL)==4 and grass_surface.count(Car.GRASS)==4 and paved_surface.count(Car.ROAD)==4,"run-off on the car's side is gravel, or road where it is paved; the other side is grass")
	check(on_gravel<on_grass-4.0,"a gravel trap slows a car much more than grass")
	check(on_paved>on_grass+2.0,"paved run-off slows a car no more than road")

# A station on a straight, after from: the direction changes little over the next 200 m.
func straight_after(track: Track, from: float) -> float:
	var s := from
	while s<from+track.length_m:
		if track.direction(s).dot(track.direction(s+200.0))>0.995 and track.direction(s).dot(track.direction(s+100.0))>0.998: return s
		s += 10.0
	return from

func circuit() -> void:
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.grid_size = 22
	race.profile.options.laps = 5
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	race.select_circuit("bahrain",false)
	await physics_frame
	check(race.track.runoff_paved and race.track.runoff_sides.count(0.0)<race.track.runoff_sides.size(),"bahrain's run-off is paved")
	race.select_circuit("monza",false)
	await physics_frame
	var track := race.track
	var gravel := 0
	var trap := -1.0
	var trap_lane := 0.0
	for i in range(track.runoff_sides.size()):
		var s := i*Track.STEP
		var side := track.runoff_at(s)
		if side==0: continue
		var area := track.boundaries.at(s,side)
		if area.layers.z!=Track.Boundary.Ground.DEEP: continue
		gravel += 1
		if trap<0 and area.ends.z-area.ends.y>4.0:
			trap = s+Track.STEP*2
			trap_lane = side*(area.ends.y+area.ends.z)*0.5
	check(not track.runoff_paved and gravel>20,"monza has gravel traps (%d m)" % roundi(gravel*Track.STEP))
	var control := race.control
	race.start_session("race")
	while race.countdown>0: await physics_frame
	check(race.cars.size()==22,"22 cars on the grid")
	await wait(2.0)
	var player := race.cars[0]
	# A mechanical retirement shows yellow flags but needs no safety car.
	race.cars[2].retire("engine")
	await wait(0.1)
	check(control.state==RaceControl.GREEN and control.yellow_at(race.cars[2].s) and control.yellow_at(race.cars[2].s-150.0) and not control.yellow_at(race.cars[2].s+60.0),"a car that stops shows yellow flags from 200 m before it")
	check(control.hazards.size()>=1 and control.hazards[0].flag.visible,"a marshal waves a yellow flag before the hazard")
	check(control.rival_speed(race.cars[2].s,50.0)<50.0,"rivals slow in a yellow zone")
	check(not race.straight_mode_allowed(2),"race control closes Straight Mode in a yellow zone")
	await wait(9.0)
	check(race.cars[2].visible,"a stopped car stays until marshals clear it")
	control.reset()
	check(race.straight_mode_allowed(0),"Straight Mode is open under green on a dry road")
	race.line_wetness = 0.5
	check(not race.straight_mode_allowed(0),"race control closes Straight Mode on a wet road")
	race.line_wetness = 0.0
	# Passing: green racing is free; a yellow zone, unless the car ahead is crawling, is not.
	var saved := [race.cars[0].s,race.cars[1].s]
	var penalty := race.clocks[0].penalty
	pass_once(race,20.0)
	check(race.clocks[0].penalty==penalty,"passing under green is no penalty")
	control.add_hazard(FAR+50.0,0.0,30.0,"debris")
	pass_once(race,20.0)
	check(race.clocks[0].penalty==penalty and control.return_due.has(Vector2i(0,1)),"passing in a yellow zone opens a return window")
	check(control.flag_text(race.cars[0]).begins_with("GIVE POSITION BACK"),"the dashboard asks for the position back")
	race.cars[0].speed = 20.0
	race.cars[1].s = FAR+3.0
	control.judge_passes()
	check(control.return_due.is_empty() and race.clocks[0].penalty==penalty,"handing it back under yellow costs nothing")
	race.cars[1].s = saved[1]
	control.previous_s[1] = saved[1]
	pass_once(race,20.0)
	control.return_due[Vector2i(0,1)].deadline = race.elapsed
	race.cars[1].speed = 20.0
	control.judge_passes()
	check(race.clocks[0].penalty==penalty+Race.PENALTY_SECONDS,"keeping a place gained under yellow is a penalty")
	race.cars[1].s = saved[1]
	control.previous_s[1] = saved[1]
	pass_once(race,5.0)
	check(race.clocks[0].penalty==penalty+Race.PENALTY_SECONDS,"passing a crawling car in a yellow zone is allowed")
	# Lapped-car regression: leader lapping a backmarker inside a yellow zone must still be penalised.
	var lap_len := track.length_m
	control.previous_s.resize(race.cars.size())
	for i in range(race.cars.size()): control.previous_s[i] = race.cars[i].s
	control.previous_s[0] = FAR+lap_len-2.0
	control.previous_s[1] = FAR
	race.cars[0].s = FAR+lap_len+2.0
	race.cars[1].s = FAR+0.5
	race.cars[1].speed = 20.0
	var p_before_lap := race.clocks[0].penalty
	control.judge_passes()
	control.return_due[Vector2i(0,1)].deadline = race.elapsed
	control.judge_passes()
	check(race.clocks[0].penalty==p_before_lap+Race.PENALTY_SECONDS,"leader lapping a backmarker in a yellow zone is a penalty")
	# Lapped car passing the Safety Car must still be penalised.
	race.cars[1].s = saved[1]
	control.previous_s[1] = saved[1]
	control.state = RaceControl.SAFETY_CAR
	control.safety_car.visible = true
	control.sc_s = FAR+lap_len+50.0
	control.previous_s[1] = FAR
	race.cars[1].s = FAR+0.5
	pass_once(race,20.0)
	check(control.return_due.has(Vector2i(0,1)),"illegal pass opens a return window")
	var pass_speed := race.cars[0].speed
	race.cars[0].speed = 20.0
	race.cars[1].s = FAR+3.0
	control.judge_passes()
	race.cars[0].speed = pass_speed
	check(control.return_due.is_empty(),"returning the position cancels the penalty")
	race.cars[1].s = saved[1]
	control.previous_s[1] = saved[1]
	pass_once(race,20.0)
	control.return_due[Vector2i(0,1)].deadline = race.elapsed
	control.judge_passes()
	check(race.clocks[0].penalty==p_before_lap+2.0*Race.PENALTY_SECONDS,"keeping an illegal gain costs a penalty")
	race.cars[1].s = saved[1]
	control.previous_s[1] = saved[1]
	control.sc_s = FAR+lap_len
	control.passed_sc.clear()
	# Both advance one metre, with the lapped car already half a metre ahead.
	var p_before_sc := race.clocks[0].penalty
	control.previous_s[0] = FAR-0.5
	race.cars[0].s = FAR+0.5
	control.judge_passes(control.sc_s-1.0)
	check(race.clocks[0].penalty==p_before_sc and not control.passed_sc.has(0),"keeping the same lead over a moving safety car is no pass")
	control.previous_s[0] = FAR-2.0
	race.cars[0].s = FAR+2.0
	control.judge_passes(control.sc_s-1.0)
	check(race.clocks[0].penalty==p_before_sc+Race.PENALTY_SECONDS,"a lapped car passing the safety car is a penalty")
	race.cars[0].s = saved[0]
	race.cars[1].s = saved[1]
	control.reset()
	check_yellow(race)
	check_rules(race)
	# Debris on a straight far ahead of the field, in the paths of the player's front wheels.
	var s := straight_after(track,track.LINE+1500.0)
	put(race,s,0.0)
	await wait(0.1)
	var wheel_lanes := []
	for w in range(2): wheel_lanes.append((player.wheel_contact[w]-track.road(player.s)).dot(track.across(player.s)))
	control.add_debris(player.global_position,player)
	var heap: Dictionary = control.debris[0]
	for p in range(heap.pieces.size()):
		heap.pieces[p].position = track.road(s+15.0+p*5.0,wheel_lanes[p%2])+Vector3.UP*0.03
	check(control.yellow_at(s+10.0),"debris on the road shows yellow flags")
	player.launch_at(25.0)
	await wait(2.0)
	print("debris: wheel strikes %d, punctures %s" % [heap.struck.size(),player.punctured])
	check(heap.struck.size()>=6,"the tyres run over the debris pieces")
	check(player.punctured.has(true) and announced(race,"Puncture"),"debris punctures a tyre")
	heap.until = race.elapsed
	for hazard in control.hazards: hazard.until = race.elapsed
	await wait(0.1)
	check(control.debris.is_empty() and control.hazards.is_empty() and not is_instance_valid(heap.pieces[0]),"marshals clear the debris")
	player.fit_new_tyres(player.compound)
	# The virtual safety car: a speed delta for the driver, a speed limit for the rivals.
	control.add_hazard(player.s,0.0,30.0,"car")
	control.deploy(RaceControl.VSC)
	await wait(0.1)
	race.refresh_hud()
	check(control.state==RaceControl.VSC and race.hud.flag_panel.visible and race.hud.flag_label.text.contains("VSC"),"the flag card shows the virtual safety car and its delta")
	check(control.rival_speed(s+400.0,90.0)<=control.vsc_speed(s+400.0),"rivals keep to the VSC speed")
	check(not race.straight_mode_allowed(0) and race.cars.all(func(other: Car) -> bool: return not other.aero_zone),"Straight Mode is closed under the virtual safety car")
	penalty = race.clocks[0].penalty
	control.vsc_delta = -0.9
	player.speed = control.vsc_speed(player.s)*3.0
	control.update_flags(0.5)
	check(race.clocks[0].penalty==penalty+Race.PENALTY_SECONDS and announced(race,"VSC delta"),"driving too fast under the VSC is a penalty")
	for hazard in control.hazards: hazard.until = race.elapsed
	await wait(0.2)
	check(control.state==RaceControl.VSC and control.ending and announced(race,"VSC ENDING"),"the VSC ends once the hazard is cleared")
	await wait(RaceControl.VSC_ENDING+0.3)
	check(control.state==RaceControl.GREEN and race.message.contains("GREEN"),"racing resumes after the VSC")
	# Restart from the grid so the safety car can join at this pit exit.
	race.start_session("race")
	race.grid_intro = 0
	while race.countdown>0: await physics_frame
	await wait(2.0)
	player = race.cars[0]
	check(race.cars.size()==22,"22 cars before accident")
	# The safety car, with the player out of the way so a rival leads.
	player.visible = false
	player.freeze = true
	player.collision_layer = 0
	player.collision_mask = 0
	for w in range(4): race.cars[4].wear[w] = 0.4
	race.pit_called[4] = false
	race.cars[5].retire("accident")
	await wait(0.1)
	check(control.return_due.is_empty(),"no green-flag pass carried into deployment")
	var behind := true
	for i in range(1,race.cars.size()):
		if race.cars[i].visible and not race.clocks[i].out_of_race() and race.cars[i].s>=control.sc_s: behind = false
	check(control.state==RaceControl.SAFETY_CAR and control.safety_car.visible and behind,"an accident brings the safety car out ahead of the field")
	check(race.pit_called[4],"a rival on worn tyres stops under the safety car")
	check(not race.straight_mode_allowed(1) and race.cars.all(func(other: Car) -> bool: return not other.visible or not other.aero_zone),"Straight Mode is closed behind the safety car")
	race.refresh_hud()
	check(race.hud.flag_panel.visible and race.hud.flag_label.text.contains("SAFETY CAR"),"the flag card shows the safety car")
	var rival_penalties := 0.0
	for i in range(1,race.cars.size()): rival_penalties += race.clocks[i].penalty
	# How long the leader needs depends on where the lap the safety car comes out: from a slow
	# chicane it starts well behind. Allow up to 35 s, inside the 40 s the crash takes to clear.
	var waited := 0
	while waited<35:
		await wait(1.0)
		waited += 1
		if waited>=20 and control.sc_s-race.cars[control.leader()].s<60.0: break
	var leader := control.leader()
	var queued := true
	var after := 0.0
	for i in range(1,race.cars.size()):
		after += race.clocks[i].penalty
		if race.cars[i].visible and not race.clocks[i].out_of_race() and race.pit_phase[i]==0 and race.cars[i].s>=control.sc_s: queued = false
	print("safety car: leader %d is %.0f m behind it after %d s" % [leader,control.sc_s-race.cars[leader].s,waited])
	check(queued and after==rival_penalties,"no rival passes the safety car or another car under it")
	check(control.sc_s-race.cars[leader].s<60.0,"the leader catches the safety car")
	# A car on the safety car's line ahead of it: first slow and moving, then stopped. The
	# safety car follows the first and drives around the second, never touching either.
	player.visible = true
	player.freeze = false
	player.collision_layer = 2
	player.collision_mask = 3
	var ahead_s := control.sc_s+50.0
	put(race,ahead_s,track.line_at(ahead_s))
	await physics_frame
	player.launch_at(12.0)
	var closest := INF
	var touched := false
	for k in range(roundi(4.0/DT)):
		await physics_frame
		closest = minf(closest,control.safety_car.global_position.distance_to(player.global_position))
		touched = touched or touches(player,control.safety_car)
	print("safety car behind a slow car: closest %.1f m, touched %s, car at %.1f m/s" % [closest,touched,player.speed])
	check(closest>6.0 and not touched,"the safety car follows a slow car ahead without hitting it")
	ahead_s = control.sc_s+40.0
	put(race,ahead_s,track.line_at(ahead_s))
	closest = INF
	touched = false
	var went_by := false
	for k in range(roundi(15.0/DT)):
		await physics_frame
		closest = minf(closest,control.safety_car.global_position.distance_to(player.global_position))
		touched = touched or touches(player,control.safety_car)
		if control.sc_s>player.s+15.0:
			went_by = true
			break
	print("safety car past a stopped car: passed %s, closest %.1f m, touched %s" % [went_by,closest,touched])
	check(went_by and closest>2.8 and not touched,"the safety car drives around a stopped car without hitting it")
	player.visible = false
	player.freeze = true
	player.collision_layer = 0
	player.collision_mask = 0
	for hazard in control.hazards: hazard.until = race.elapsed
	await wait(0.1)
	check(not control.ending,"clearing hazards alone does not release a split field")
	control.ending = true
	var entry := control.sc_s
	while track.pit_approach(entry)<-110.0 or track.pit_approach(entry)>-100.0: entry += 2.0
	control.sc_s = entry
	for k in range(600):
		if control.sc_gone and not control.returning: break
		await physics_frame
	check(not control.beacon.visible,"amber lights go out during withdrawal")
	check(control.sc_gone and not control.safety_car.visible and control.state==RaceControl.SAFETY_CAR,"the safety car leaves at the pit entry and no one passes until the line")
	# Isolate the line detector. safety_train.gd drives the complete restart.
	var first := control.leader()
	var station := race.cars[first].s
	control.previous_s[first] = control.next_line(station)-0.5
	race.cars[first].s = control.previous_s[first]+1.0
	control.update_flags(DT)
	race.cars[first].s = station
	check(control.state==RaceControl.GREEN and not control.restart_lines.has(first),"racing resumes at the line")
	control.reset()
	# Stuck in the gravel: the player stops in a gravel trap and retires, under the VSC.
	player.visible = true
	player.freeze = false
	player.collision_layer = 2
	player.collision_mask = 3
	check(trap>=0,"Monza has a deep gravel area wide enough for a stopped car")
	if trap<0: return
	put(race,trap,trap_lane)
	var recoveries := race.clocks[0].recoveries
	await wait(0.5)
	check(race.clocks[0].beached>0.0,"the stopped car has started the gravel timer")
	player.linear_velocity = player.global_transform.basis.x*4.0
	race.update_progress(0,DT)
	check(race.clocks[0].beached==0.0,"sliding sideways resets the gravel timer")
	player.linear_velocity = Vector3.ZERO
	await wait(Race.BEACHED_AFTER+1.0)
	print("gravel at station %d: player surfaces %s, retired '%s'" % [roundi(trap),player.wheel_surface,race.clocks[0].retired])
	check(race.clocks[0].retired=="beached" and race.clocks[0].recoveries==recoveries,"a car stopped in a gravel trap is stuck there and retires")
	check(control.state==RaceControl.VSC,"a car stuck in the gravel brings out the virtual safety car")
	check(race.message.contains("stuck in the gravel"),"the driver is told why the race ended")

# Scripted snapshots keep the full grid and isolate decisions from the physics tick.
# The driver's side of a yellow zone: the warning, the speed rule, a car that spun without
# retiring, and which light panels flash.
func check_yellow(race: Race) -> void:
	var c := race.control
	var track := race.track
	var player := race.cars[0]
	var clock := race.clocks[0]
	var kept := [player.s,player.speed,player.lane,clock.penalty]
	var at := straight_after(track,track.LINE+1500.0)
	# Announced 250 m before the zone, which starts 200 m before the hazard.
	player.s = at-600.0
	player.speed = 60.0
	c.add_hazard(at,3.0,30.0,"car",3)
	c.hazards[0].car = -1
	c.watch_yellow(DT)
	check(not c.yellow_told and c.flag_text(player)=="","no warning 400 m before the zone")
	player.s = at-400.0
	c.watch_yellow(DT)
	check(c.yellow_told and announced(race,"stopped car ahead on the right"),"the driver is told what is ahead and on which side (%s)" % race.message)
	check(race.radio.pending_calls.has("race_control"),"the engineer calls the yellow flag")
	check(c.flag_text(player)=="YELLOW FLAG AHEAD  200 m","the dashboard counts down to the zone (%s)" % c.flag_text(player))
	# Flat out through the zone: one penalty, after the grace time.
	player.s = at-150.0
	player.speed = track.target_speed(player.s)
	check(c.flag_text(player)=="YELLOW FLAG - SLOW DOWN","the dashboard asks for less speed")
	for i in range(ceili(1.4/DT)): c.watch_yellow(DT)
	check(clock.penalty==kept[3],"time to slow down is not penalised")
	for i in range(ceili(3.0/DT)): c.watch_yellow(DT)
	check(clock.penalty==kept[3]+Race.PENALTY_SECONDS,"driving flat out through a yellow zone is one penalty")
	# At the rivals' speed for the zone there is none.
	player.s = at-600.0
	c.watch_yellow(DT)
	player.s = at-150.0
	player.speed = c.rival_speed(player.s,track.target_speed(player.s))
	check(c.flag_text(player)=="YELLOW FLAG - NO PASSING","slow enough, the dashboard says no passing")
	for i in range(ceili(4.0/DT)): c.watch_yellow(DT)
	check(clock.penalty==kept[3]+Race.PENALTY_SECONDS,"the speed the rivals keep in the zone is allowed")
	c.reset()
	# A zone that appears around the car allows twice the time.
	player.speed = track.target_speed(player.s)
	c.add_hazard(at,0.0,30.0,"debris")
	for i in range(ceili(2.8/DT)): c.watch_yellow(DT)
	check(clock.penalty==kept[3]+Race.PENALTY_SECONDS,"a zone that appears around the car allows longer to slow down")
	c.reset()
	# A car that spun and sits on the road, still in the race.
	player.speed = 0.0
	player.lane = 0.0
	var clock_time := race.elapsed
	race.elapsed += 20.0
	c.watch_stopped()
	check(c.hazards.is_empty(),"a car that only just stopped shows no flag")
	race.elapsed += 1.1
	c.watch_stopped()
	check(c.hazards.size()==1 and c.yellow_at(player.s-150.0),"a spun car on the road shows yellow flags")
	c.watch_yellow(DT)
	check(c.flag_text(player)=="" and not c.yellow_told,"the driver is not warned about their own stopped car")
	c.assess_stopped()
	check(c.state==RaceControl.GREEN,"a spun car alone needs no safety car")
	var zones := c.panel_zones()
	track.update_flag_panels(1,0.0,zones)
	var share: Vector2 = track.flag_panel_material.get_shader_parameter("zones")[0]
	check(zones.size()==1 and fposmod((player.s-100.0)/track.length_m-share.x,1.0)<share.y and fposmod((player.s+1500.0)/track.length_m-share.x,1.0)>share.y,"only the panels before the hazard flash yellow")
	player.speed = 20.0
	c.update(DT)
	check(c.hazards.is_empty(),"the flags go in when the car drives off")
	race.elapsed = clock_time
	player.s = kept[0]
	player.speed = kept[1]
	player.lane = kept[2]
	clock.penalty = kept[3]
	c.reset()

func check_rules(race: Race) -> void:
	var c := race.control
	var first := c.leader()
	var lead := race.cars[first]
	var saved_lap := race.clocks[first].lap
	var saved_s := race.cars[0].s
	var saved_speed := race.cars[0].speed
	var saved_pit := race.pit_phase[first]
	var saved_penalty := race.clocks[0].penalty
	c.deploy(RaceControl.SAFETY_CAR)
	c.add_hazard(lead.s,0,20,"car")
	c.add_hazard(lead.s+50,1,30,"car")
	race.clocks[first].lap = race.race_laps
	c.update_flags(DT)
	check(not c.ending and c.hazards.size()==2,"last lap with two active hazards stays neutral")
	c.vsc_delta = -0.95
	race.cars[0].speed = 240
	c.update_train(first,0.5)
	check(c.vsc_penalised and race.clocks[0].penalty>saved_penalty,"catch-up speed delta applies to the driver")
	race.cars[0].speed = saved_speed
	race.clocks[0].penalty = saved_penalty
	race.clocks[first].lap = saved_lap
	c.reset()
	# An engine failure on the line is more dangerous than a car off the road.
	var stopped := race.cars[2]
	var old_lane := stopped.lane
	var old_speed := stopped.speed
	stopped.speed = 0
	stopped.lane = race.track.line_at(stopped.s)
	c.add_hazard(stopped.s,stopped.lane,20,"car",2)
	c.assess_stopped()
	check(c.state==RaceControl.SAFETY_CAR,"a stopped car blocking the racing line escalates to a safety car")
	stopped.speed = old_speed
	stopped.lane = old_lane
	c.reset()
	check_duration(race,first)
	var saved_laps := race.race_laps
	race.race_laps = 12
	c.deploy(RaceControl.SAFETY_CAR)
	c.exiting = false
	c.sc_s = lead.s+20
	race.cars[0].s = lead.s-race.track.length_m-20
	c.update_train(first,DT)
	check(c.released.has(0) and not c.restricted(0,race.cars[0].s),"a lapped driver receives permission on a clear track")
	race.cars[0].s = c.sc_s-race.track.length_m+14
	c.update_train(first,DT)
	check(c.released.is_empty() and c.restricted(0,race.cars[0].s),"permission ends once past the safety car")
	race.cars[0].s = saved_s
	c.sc_gone = true
	race.pit_phase[first] = 1
	c.previous_s.resize(race.cars.size())
	for i in range(race.cars.size()): c.previous_s[i] = race.cars[i].s
	var original := lead.s
	c.previous_s[first] = Track.LINE+race.track.length_m-0.5
	lead.s = c.previous_s[first]+1.0
	c.update_flags(DT)
	check(c.state==RaceControl.SAFETY_CAR,"leader crossing in pit lane cannot release the field")
	lead.s = original
	race.pit_phase[first] = saved_pit
	race.race_laps = saved_laps
	c.reset()

# Exercise both race-length boundaries and the last safe approach with a split grid.
func check_duration(race: Race, first: int) -> void:
	var c := race.control
	var lead := race.cars[first]
	var original := lead.s
	var saved_s := race.cars[0].s
	var saved_laps := race.race_laps
	var length := race.track.length_m
	var saved_time := race.elapsed
	race.elapsed = 60.0
	for laps in [5,6,8,10,11,20,21]:
		race.race_laps = laps
		lead.s = Track.LINE+50.0
		c.deploy(RaceControl.SAFETY_CAR)
		c.exiting = false
		c.sc_s = lead.s+20.0
		race.cars[0].s = lead.s-length-20.0
		c.update_train(first,DT)
		check(c.released.has(0)==(laps>10),"unlapping eligibility for %d laps" % laps)
		c.reset()
		c.deploy(RaceControl.SAFETY_CAR)
		c.exiting = false
		var earliest := 2 if laps>=21 else 1
		var latest := 1 if laps<=5 else (3 if laps>=21 else 2)
		var approach := Track.LINE+race.track.pit_from-350.0
		c.sc_s = approach+length
		lead.s = c.sc_s-90.0
		c.update_train(first,DT)
		check(c.ending==(latest==1),"split queue on the first approach in %d laps" % laps)
		c.ending = false
		c.sc_s = approach+length*latest
		lead.s = c.sc_s-90.0
		c.update_train(first,DT)
		check(c.ending,"last allowed return despite a straggler in %d laps" % laps)
		c.add_hazard(lead.s,0,40,"car")
		c.update_train(first,DT)
		check(not c.ending,"an uncleared incident overrides the limit in %d laps" % laps)
		c.reset()
		lead.s = Track.LINE+50.0
		c.deploy(RaceControl.SAFETY_CAR)
		c.exiting = false
		c.sc_s = approach+length
		lead.s = c.sc_s-20.0
		race.cars[0].s = saved_s
		c.ready_since = race.elapsed-31.0
		c.update_train(first,DT)
		check(c.ending==(earliest==1),"earliest return in %d laps" % laps)
		c.reset()
	race.elapsed = saved_time
	lead.s = original
	race.cars[0].s = saved_s
	race.race_laps = saved_laps

# Whether the car is in contact with the body this physics tick.
func touches(car: Car, body: Object) -> bool:
	var state := PhysicsServer3D.body_get_direct_state(car.get_rid())
	if state==null: return false
	for k in range(state.get_contact_count()):
		if state.get_contact_collider_object(k)==body: return true
	return false

# Moves the player to station s, with the lap's timing gates up to there counted as crossed.
func put(race: Race, s: float, lane: float) -> void:
	var track := race.track
	race.cars[0].place(track.road(s,lane),track.direction(s),s,lane)
	var clock := race.clocks[0]
	clock.last_legal = s
	while clock.next_station(Track.LINE,track.length_m)<s: clock.next_gate += 1

# Car 0 passes car 1 between two ticks, far from every other car: car 1 moving at the given
# speed. The callers put both cars' stations back.
const FAR := 100000.0
func pass_once(race: Race, speed: float) -> void:
	var control := race.control
	var base := FAR
	control.previous_s.resize(race.cars.size())
	for i in range(race.cars.size()): control.previous_s[i] = race.cars[i].s
	control.previous_s[0] = base-2.0
	control.previous_s[1] = base
	race.cars[0].s = base+2.0
	race.cars[1].s = base+0.5
	race.cars[1].speed = speed
	control.judge_passes()

# Whether the driver has been told or is about to be: on the banner or waiting for it, or by the
# engineer. News the flag card shows does not wait for the banner.
func announced(race: Race, text: String) -> bool:
	var said: Array = [race.message,race.radio.body.text]+race.banner_queue
	for call in race.radio.pending_calls.values(): said.append(call.message)
	return said.any(func(line: String) -> bool: return line.contains(text))
