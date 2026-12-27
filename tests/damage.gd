extends SceneTree

# Car damage. First a car on open ground away from any circuit: head-on hits into a barrier at
# rising speeds, a glancing scrape along one, a rear-end between two cars, and what bent
# suspension, lost downforce, a flat tyre and an overheating engine do. Then the game on its
# circuits: tyre walls stand clear of the road, a car can run into the run-off and hit them,
# the player's car is not put back for time off the road or a shortcut while a rival is,
# retired cars are classified and score nothing, and a pit stop changes a broken front wing. Nothing here saves.
const Car := preload("res://src/car/car.gd")
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const RaceControl := preload("res://src/race/race_control.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const DT := 1.0/60
# The open-ground tests run far from where a circuit is built.
const AREA := Vector3(50000,0,0)
var failures := 0
var sounds := {}
var made: Array[Node] = []
var strongest := 0.0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func box(size: Vector3, at: Vector3, barrier: bool) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	shape.shape = form
	body.add_child(shape)
	body.position = at
	if barrier: body.add_to_group(Car.BARRIER_GROUP)
	root.add_child(body)
	made.append(body)

func new_car() -> Car:
	var car := Car.new()
	car.setup(Color.RED,sounds)
	root.add_child(car)
	made.append(car)
	return car

# A fresh car standing at a point, facing a direction, then rolling at a speed.
func start(car: Car, at: Vector3, heading: Vector3, speed: float) -> void:
	car.place(at,heading,0,0)
	car.prepare(0.0,0.0,0.0)
	await physics_frame
	await physics_frame
	car.launch_at(speed)

# Drives the cars for a time: steer, throttle and brake each from 0 to 1, or a target speed
# to hold when hold is above 0.
func drive(cars: Array, seconds: float, steer := 0.0, throttle := 0.0, pedal := 0.0, hold := 0.0) -> void:
	for k in range(roundi(seconds/DT)):
		for car: Car in cars:
			var gas := throttle
			var brake := pedal
			if hold>0.0:
				gas = clampf((hold-car.speed)*0.5,0,1)
				brake = clampf((car.speed-hold)*0.3,0,1)
			car.drive(steer,gas,brake,DT)
		await physics_frame

func head_on(car: Car, speed: float) -> void:
	# The barrier's face is at z = 20; the car's nose starts 2.5 m short of it.
	await start(car,AREA+Vector3(0,0,20-2.5-2.1),Vector3(0,0,1),speed)
	await drive([car],1.2)

func run() -> void:
	sounds = {"engine":Sound.engine_sample(true),"engine_off":Sound.engine_sample(false),"exhaust":Sound.exhaust_sample(),"curb":Sound.curb_sample(),"shift":Sound.shift_sample(),"pop":Sound.pop_sample(),"tires":Sound.tire_sample(),"impact":Sound.impact_sample()}
	box(Vector3(4000,1,4000),AREA+Vector3(0,-0.5,0),false)
	box(Vector3(40,2,1),AREA+Vector3(0,1,20.5),true)
	box(Vector3(1,2,800),AREA+Vector3(203.5,1,300),true)
	var car := new_car()
	await open_ground(car)
	for node in made: node.queue_free()
	made.clear()
	await physics_frame
	await circuits()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func open_ground(car: Car) -> void:
	# Head-on hits: the nose takes the wing first, then the suspension; about 80 km/h of
	# velocity change ends the race.
	await head_on(car,3.0)
	print("3 m/s into the barrier: hit %.1f m/s, front wing %.2f, suspension %s" % [car.hardest_hit,car.front_wing,car.suspension])
	check(car.front_wing>0.1 and car.front_wing<0.45 and car.suspension[0]==0.0 and car.retired.is_empty(),"a 3 m/s nose tap bends the front wing and nothing else")
	check(car.front_wing_part.visible,"a bent wing stays on the car")
	await head_on(car,9.0)
	print("9 m/s into the barrier: hit %.1f m/s, front wing %.2f, suspension %s" % [car.hardest_hit,car.front_wing,car.suspension])
	check(car.front_wing>=Car.WING_LOST and not car.front_wing_part.visible,"a 9 m/s nose hit breaks the front wing off")
	check(car.suspension[0]>0.0 and car.suspension[0]<0.6 and car.suspension[1]>0.0 and car.retired.is_empty(),"a 9 m/s nose hit bends both front arms a little")
	await head_on(car,13.0)
	print("13 m/s into the barrier: hit %.1f m/s, suspension %s, retired '%s'" % [car.hardest_hit,car.suspension,car.retired])
	check(car.suspension[0]>0.4 and car.retired.is_empty(),"a 13 m/s nose hit badly bends the front suspension but the car runs")
	await head_on(car,26.0)
	print("26 m/s into the barrier: hit %.1f m/s, retired '%s'" % [car.hardest_hit,car.retired])
	check(car.retired=="accident","a 26 m/s hit retires the car")
	await drive([car],1.0,0.0,1.0)
	check(car.delivered_load==0.0,"a retired car's engine gives no power")
	# A glancing scrape at 180 km/h, 6 degrees into a barrier on the car's left.
	strongest = 0.0
	car.struck.connect(on_struck)
	await start(car,AREA+Vector3(200,0,0),Vector3(sin(0.105),0,cos(0.105)),50.0)
	await drive([car],1.0)
	car.struck.disconnect(on_struck)
	print("6 degree scrape at 50 m/s: strongest contact %.1f m/s, front wing %.2f, suspension %s, floor %.2f" % [strongest,car.front_wing,car.suspension,car.floor_damage])
	check(strongest>0.5 and strongest<12.0,"a glancing scrape counts the sideways speed it loses, not the car's whole speed")
	check(car.retired.is_empty() and car.suspension[1]==0.0 and car.suspension[3]==0.0,"a scrape on the left leaves the right side intact")
	check(car.suspension[0]+car.suspension[2]+car.floor_damage>0.0,"a scrape on the left damages the left side")
	# A rear-end: the car behind closes at 12 m/s.
	var ahead := new_car()
	await start(ahead,AREA+Vector3(600,0,8),Vector3(0,0,1),10.0)
	await start(car,AREA+Vector3(600,0,0),Vector3(0,0,1),22.0)
	ahead.launch_at(10.0)
	await drive([car,ahead],1.0)
	print("rear-end at 12 m/s closing: behind front wing %.2f, ahead rear wing %.2f" % [car.front_wing,ahead.rear_wing])
	check(car.front_wing>0.4 and ahead.rear_wing>0.2,"a rear-end breaks the front wing behind and the rear wing ahead")
	check(car.retired.is_empty() and ahead.retired.is_empty(),"both cars of a 12 m/s rear-end keep running")
	ahead.queue_free()
	made.erase(ahead)
	# A bent front-left arm turns that wheel out, so the car pulls left (+X).
	await start(car,AREA+Vector3(-300,0,0),Vector3(0,0,1),40.0)
	await drive([car],3.0,0.0,0.0,0.0,40.0)
	var straight_drift := car.global_position.x-(AREA.x-300)
	await start(car,AREA+Vector3(-300,0,0),Vector3(0,0,1),40.0)
	car.bend(0,0.7)
	await drive([car],3.0,0.0,0.0,0.0,40.0)
	var bent_drift := car.global_position.x-(AREA.x-300)
	print("sideways drift over 3 s at 40 m/s: intact %.2f m, bent front-left arm %.2f m" % [straight_drift,bent_drift])
	check(absf(straight_drift)<0.3 and bent_drift>1.0,"bent suspension pulls the car toward its side")
	# Cornering at 45 m/s with full lock: no front wing means less grip and less speed.
	var intact_turn := await corner(car,0.0)
	var wingless_turn := await corner(car,1.0)
	print("cornering at 45 m/s: intact %.1f m/s2, no front wing %.1f m/s2" % [intact_turn,wingless_turn])
	check(wingless_turn<intact_turn*0.93,"losing the front wing costs cornering grip")
	car.front_wing = 1.0
	var limit_without := car.cornering_accel()
	car.front_wing = 0.0
	check(limit_without<car.cornering_accel(),"the driving aids allow for the lost downforce")
	# A flat tyre and its repair.
	car.prepare(0.0,0.0,0.0)
	car.punctured[3] = true
	check(is_equal_approx(car.wheel_keep(3),Car.PUNCTURE_GRIP) and car.damage_pace()<0.61 and car.needs_repair(),"a flat tyre keeps 30% grip, so the car is nursed to the pits")
	check(car.damage_text().contains("PUNCTURE RR"),"the driver is told which tyre is flat")
	car.fit_new_tyres(car.compound)
	check(not car.punctured.has(true),"new tyres fix a puncture")
	# Cooling damage: the engine runs hot and then fails.
	await start(car,AREA+Vector3(-900,0,-1500),Vector3(0,0,1),60.0)
	car.cooling = 1.0
	await drive([car],5.0,0.0,1.0)
	var heat := car.engine_heat
	print("engine heat after 5 s flat out with broken cooling: %.3f" % heat)
	check(heat>0.03 and car.retired.is_empty(),"broken cooling heats the engine")
	car.engine_heat = 0.98
	await drive([car],4.0,0.0,1.0)
	check(car.retired=="engine","an overheated engine fails")
	# Lifting cools it, less the worse the damage; the air behind another car heats it further.
	var lifted := await heat_change(car,0.5,0.0,0.0)
	var broken := await heat_change(car,1.0,0.0,0.0)
	var clear := await heat_change(car,0.5,0.0,1.0)
	var close := await heat_change(car,0.5,Car.WAKE_DOWNFORCE,1.0)
	print("engine heat change over 3 s from 0.50: half-damaged cooling lifting %.4f, destroyed cooling lifting %.4f, half-damaged flat out %.4f, the same behind another car %.4f" % [lifted,broken,clear,close])
	check(lifted<0.0 and broken<0.0 and lifted<broken*1.5,"lifting cools an overheating engine, less with worse damage")
	check(clear>0.0 and close>clear*1.5,"following closely heats a damaged car's engine faster")
	var traffic := await heat_change(car,0.0,Car.WAKE_DOWNFORCE,1.0)
	check(traffic<=0.0,"an intact car's engine does not overheat behind another car")
	car.engine_heat = 0.0
	car.cooling = 0.0
	car.wake = 0.0
	await ers_faults(car)

# The hybrid's ERS sits in the floor beside the driver: side hits damage it, a hard one shuts it
# down and the car runs on its engine alone, and only a hit close to breaking the car destroys it.
# An overheating engine shuts it down too.
func ers_faults(car: Car) -> void:
	var side := Vector3(0.9,0,0)
	var push := Vector3(-1,0,0)
	await start(car,AREA+Vector3(-900,0,-1500),Vector3(0,0,1),60.0)
	car.take_hit(side,push,0.0,8.0,null)
	check(car.ers_fault==0.0,"the engine-only car has no ERS to damage")
	car.set_hybrid(true)
	await start(car,AREA+Vector3(-900,0,-1500),Vector3(0,0,1),60.0)
	car.take_hit(side,push,0.0,8.0,null)
	print("ERS after an 8 m/s side hit: %.2f" % car.ers_fault)
	check(car.ers_fault>0.05 and car.ers_working() and car.damage_text().contains("ERS "),"an 8 m/s side hit damages the ERS, which keeps working")
	await drive([car],1.0,0.0,1.0)
	check(car.ers_power>0.0,"a damaged ERS still deploys")
	car.take_hit(side,push,8.0,14.0,null)
	print("ERS after a 14 m/s side hit: %.2f, retired '%s'" % [car.ers_fault,car.retired])
	check(not car.ers_working() and car.retired.is_empty() and car.damage_text().contains("ERS FAILED"),"a 14 m/s side hit shuts the ERS down and the car runs on")
	var stored := car.power_unit.stored
	await drive([car],1.0,0.0,1.0)
	check(car.ers_power==0.0 and car.delivered_load>0.0 and car.power_unit.stored==stored,"with the ERS down the engine drives alone and nothing is stored or deployed")
	car.take_hit(side,push,14.0,21.0,null)
	check(car.retired=="ERS","a 21 m/s side hit destroys the ERS and retires the car")
	await start(car,AREA+Vector3(-900,0,-1500),Vector3(0,0,1),60.0)
	check(car.ers_working() and car.retired.is_empty(),"a new session starts with a working ERS")
	car.cooling = 1.0
	car.engine_heat = Car.ERS_HEAT-0.01
	await drive([car],4.0,0.0,1.0)
	print("engine heat %.3f, ERS %.2f, retired '%s'" % [car.engine_heat,car.ers_fault,car.retired])
	check(not car.ers_working() and car.retired.is_empty(),"an overheating engine shuts the ERS down before the engine fails")
	car.set_hybrid(false)

# How much the engine heat changes from 0.5 over 3 s from 60 m/s.
func heat_change(car: Car, damage: float, dirty_air: float, throttle: float) -> float:
	await start(car,AREA+Vector3(-900,0,-1500),Vector3(0,0,1),60.0)
	car.cooling = damage
	car.wake = dirty_air
	car.engine_heat = 0.5
	await drive([car],3.0,0.0,throttle)
	return car.engine_heat-0.5

func on_struck(_other: Node, closing: float) -> void:
	strongest = maxf(strongest,closing)

# Mean sideways acceleration over the second half of 3 s at full right lock, at 45 m/s.
func corner(car: Car, wing: float) -> float:
	await start(car,AREA+Vector3(-600,0,-600),Vector3(0,0,1),45.0)
	car.front_wing = wing
	var total := 0.0
	var samples := 0
	for k in range(180):
		car.drive(1.0,clampf((45.0-car.speed)*0.5,0,1),clampf((car.speed-45.0)*0.3,0,1),DT)
		await physics_frame
		if k>=90:
			total += absf(car.lateral_accel)
			samples += 1
	return total/samples

func wait(race: Race, seconds: float) -> void:
	for k in range(roundi(seconds/DT)):
		await physics_frame

# A straight stretch: the direction changes little over the next 200 m.
func straight_after(track: Track, from: float) -> float:
	var s := from
	while s<track.length_m:
		if track.direction(s).dot(track.direction(s+200.0))>0.995 and track.direction(s).dot(track.direction(s+100.0))>0.998: return s
		s += 10.0
	return from

func circuits() -> void:
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.random_faults = false
	race.profile.season_order = Profile.SEASON.duplicate()
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.laps = 3
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	# Tyre walls stand on every circuit but Monaco, clear of every part of the road.
	for id in ["monza","spa","suzuka","monaco"]:
		race.select_circuit(id,false)
		await physics_frame
		var walls := race.track.get_node_or_null("TyreWalls")
		var barriers := race.get_tree().get_nodes_in_group(Car.BARRIER_GROUP).filter(func(node: Node) -> bool: return race.track.is_ancestor_of(node))
		if id=="monaco":
			check(walls==null and barriers.size()>0,"monaco has steel rails and no tyre walls")
			continue
		check(walls!=null,"%s has tyre walls" % id)
		if walls==null: continue
		var body: StaticBody3D = walls.get_child(0)
		var faces: PackedVector3Array = (body.get_child(0).shape as ConcavePolygonShape3D).get_faces()
		var close := 0
		for k in range(0,faces.size(),3):
			if not race.track.clear_of_road(faces[k],Track.BARRIER-1.6): close += 1
		print("%s: %d m of tyre wall, %d barrier bodies" % [id,roundi(faces.size()/6.0*Track.STEP*2.0),barriers.size()])
		check(body.is_in_group(Car.BARRIER_GROUP) and faces.size()>6*200,"%s tyre walls damage the cars that hit them" % id)
		check(close==0,"%s tyre walls stay clear of the road" % id)
	# A car can leave the road at speed without being put back at once, and hits the wall.
	race.select_circuit("monza",false)
	race.start_session("trial")
	while race.countdown>0: await physics_frame
	var track := race.track
	var player := race.cars[0]
	var clock := race.clocks[0]
	# Clear of the pit lane, which runs on the right of the start straight.
	var s := straight_after(track,track.LINE+track.pit_to+60.0)
	player.place(track.road(s,12.0),track.across(s),s,12.0)
	clock.last_legal = s
	await physics_frame
	player.launch_at(12.0)
	await wait(race,1.2)
	print("monza, 12 m/s from the run-off into the right tyre wall at station %d: front wing %.2f, suspension %s, recoveries %d" % [roundi(s),player.front_wing,player.suspension,clock.recoveries])
	check(player.front_wing>0.4,"a car that runs off the road hits the tyre wall and breaks its wing")
	check(clock.recoveries==0,"a car off the road is not put back while it is still moving")
	await wait(race,9.0)
	check(clock.off_time>8.0 and clock.recoveries==0,"the player's car is not put back for time spent off the road, moving or stopped")
	race.recover(0)
	check(clock.recoveries==1 and player.front_wing>0.4,"Return to track puts the car back, still damaged")
	# The player's car is not put back for a shortcut: progress along the lap beyond the distance
	# driven.
	s = straight_after(track,s+300.0)
	player.place(track.road(s,12.0),track.direction(s),s,12.0)
	clock.last_legal = s
	await physics_frame
	player.launch_at(30.0)
	await wait(race,0.5)
	var before := clock.recoveries
	check(clock.off_time>0.3,"a car running beside the road is not put back while it keeps moving")
	player.place(track.road(s+60.0,12.0),track.direction(s+60.0),s+60.0,12.0)
	await wait(race,0.1)
	check(clock.recoveries==before,"the player's car is not put back for a jump along the lap off the road")
	# The player's car drives past a timing gate off the road and is not put back when it rejoins.
	var gate := clock.next_station(Track.LINE,track.length_m)
	var along := gate-10.0
	player.place(track.road(along),track.direction(along),along,0.0)
	await wait(race,0.1)
	var gates_before := clock.next_gate
	before = clock.recoveries
	player.place(track.road(along,-12.0),track.direction(along),along,-12.0)
	await physics_frame
	player.launch_at(25.0)
	await wait(race,1.5)
	check(player.s>gate+5.0 and clock.recoveries==before,"the player's car passes a timing gate off the road")
	player.place(track.road(player.s),track.direction(player.s),player.s,0.0)
	await wait(race,0.5)
	print("gate at station %d passed off the road: gates %d to %d, recoveries %d to %d" % [roundi(gate),gates_before,clock.next_gate,before,clock.recoveries])
	check(clock.next_gate==gates_before+1 and clock.recoveries==before,"a gate passed off the road counts for the player, who rejoins where they are")
	# Retirements in a race.
	race.start_session("race")
	while race.countdown>0: await physics_frame
	await wait(race,2.0)
	# A rival off the road for over 8 seconds is still put back, and so is a rival's shortcut.
	var rival := race.cars[1]
	rival.place(track.road(rival.s,12.0),track.direction(rival.s),rival.s,12.0)
	race.clocks[1].off_time = 8.1
	before = race.clocks[1].recoveries
	await wait(race,0.1)
	check(race.clocks[1].recoveries==before+1,"a rival off the road for over 8 seconds is put back")
	var cut := rival.s+20.0
	rival.place(track.road(cut,12.0),track.direction(cut),cut,12.0)
	race.clocks[1].off_time = 0.5
	race.clocks[1].off_travel = 0.0
	race.clocks[1].last_legal = cut-20.0
	before = race.clocks[1].recoveries
	await wait(race,0.1)
	check(race.clocks[1].recoveries==before+1,"a rival's shortcut is still put back")
	race.cars[2].retire("engine")
	await wait(race,0.1)
	check(race.clocks[2].retired=="engine" and race.message.contains("retired"),"a rival's retirement is reported")
	check(race.ordered_grid()[-1]==2,"a retired car is classified behind the running cars")
	# Marshals clear a stopped car after RaceControl.CAR_CLEAR seconds.
	await wait(race,RaceControl.CAR_CLEAR+0.5)
	check(not race.cars[2].visible and race.cars[2].collision_layer==0,"a retired car is taken off the track")
	race.update_results()
	check(race.menu.report.contains("\tDNF\t") and race.menu.report.replace(race.menu.CELL_BREAK," ").contains("engine failure"),"the results show why a car retired")
	# The damage the player sees, and the stops it calls for.
	player.front_wing = 0.5
	race.refresh_hud()
	check(race.hud.condition_label.text.contains("FRONT WING 50%"),"the dashboard shows the damage")
	race.cars[3].front_wing = 0.5
	await wait(race,0.1)
	check(race.pit_called[3],"a rival with a broken wing calls a stop")
	var real_s := player.s
	player.s = track.LINE+track.pit_from+race.box_of(0)
	race.pit_phase[0] = 1
	race.update_pit(0,DT)
	check(race.pit_phase[0]==2 and is_equal_approx(race.pit_total[0]-race.pit_extra[0],Race.PIT_SERVICE+Race.WING_CHANGE),"a stop with a damaged wing takes %.1f s" % (Race.PIT_SERVICE+Race.WING_CHANGE))
	race.pit_timer[0] = 0.0001
	race.update_pit(0,DT)
	check(player.front_wing==0.0 and player.front_wing_part.visible and race.clocks[0].stops==1,"the stop fits a new front wing")
	race.pit_phase[0] = 0
	player.s = real_s
	# Retired cars score nothing; the others keep their places' points.
	race.profile.reset_season()
	var points_before: Array = race.profile.season_points.duplicate()
	race.score_round(1,[0,1,3,4,5,2],false,[2])
	var gained := 0
	for i in range(6): gained += race.profile.season_points[i]-points_before[i]
	check(race.profile.season_points[2]==points_before[2] and gained==27,"a retired car scores nothing and the finishers score by place")
	# A round the game closed during keeps its retirements.
	race.profile.reset_season()
	race.profile.running_round = race.profile.season_round
	race.profile.running_order = [1,0,3,4,5,2]
	race.profile.running_finished = true
	race.profile.running_out = [2]
	race.score_interrupted_round()
	check(race.profile.season_points[2]==0 and race.profile.season_points[0]==7,"a round scored after the game closed still gives retired cars nothing")
	# The player retires: the race ends for them with the reason.
	player.retire("suspension")
	await wait(race,0.1)
	check(race.finished and race.results.has(0) and race.message.contains("broken suspension"),"the player's retirement ends their race")
	await wait(race,3.5)
	print("results summary: ",race.menu.summary)
	check(race.menu.page=="results" and race.menu.summary.contains("Retired"),"the results say the player retired")
	# A minute after the player retires the results are made final: the rivals still running
	# are given the finish their pace would bring, over the full race distance.
	race.clocks[1].lap_times = PackedFloat32Array([100.0,90.0,92.0])
	race.clocks[0].retired_at -= 61.0
	await wait(race,0.1)
	var running := 0
	var projected := 0
	for i in range(1,race.cars.size()):
		if not race.clocks[i].retired.is_empty(): continue
		running += 1
		if race.clocks[i].projected and race.clocks[i].finished_at>race.elapsed: projected += 1
	check(running>0 and projected==running,"every rival still running is given a projected finish (%d of %d)" % [projected,running])
	var left: float = Track.LINE+race.race_laps*track.length_m-race.cars[1].s
	check(absf(race.clocks[1].finished_at-race.elapsed-left/track.length_m*91.0)<0.01,"a projection runs the distance left at the mean lap after the first")
	var field := 0.0
	var timed := 0
	var lapless := -1
	for i in range(race.cars.size()):
		if race.mean_lap(i)>0:
			field += race.mean_lap(i)
			timed += 1
		elif race.clocks[i].projected: lapless = i
	field /= timed
	if lapless>0:
		left = Track.LINE+race.race_laps*track.length_m-race.cars[lapless].s
		check(absf(race.clocks[lapless].finished_at-race.elapsed-left/track.length_m*field)<0.01,"a car yet to complete a lap is projected at the field's mean lap")
	check(race.results.size()==race.cars.size() and race.ordered_grid().find(0)>=running,"every car is classified, the retired player behind the runners")
	print("projected results:\n",race.menu.report.replace(race.menu.CELL_BREAK," "))
	check(race.menu.report.contains("projected") and not race.menu.report.contains("Lap ") and race.menu.report.contains("\tDNF\t"),"the results mark projected times and keep the retirements")
