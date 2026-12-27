extends SceneTree

const Race := preload("res://src/race/race.gd")
const RaceControl := preload("res://src/race/race_control.gd")
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else:
		failures += 1
		push_error(label)

func place(i: int, station: float, lane: float, speed: float) -> void:
	var car := race.cars[i]
	car.visible = true
	car.s = station
	car.lane = lane
	car.speed = speed
	car.position = race.track.road(station,lane)

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.profile.persist = false
	race.profile.options = Race.Profile.DEFAULTS.duplicate()
	race.profile.options.grid_size = 22
	race.apply_options()
	race.select_circuit("monza",false)
	race.start_session("race")
	check(race.cars.size()==22,"22 cars on grid")
	race.rival_mistakes = false
	race.random_faults = false
	for car in race.cars: car.visible = false
	var driver := race.cars[0]
	place(0,100,0,50)
	place(1,115,0.5,45)
	place(2,125,-0.5,45)
	race.rival_input(driver)
	check(race.passing[0]==1,"Nearest blocker takes priority over later grid entries")
	var side := race.pass_side[0]
	place(1,115,-0.5,45)
	race.rival_input(driver)
	check(race.passing[0]==1 and race.pass_side[0]==side,"Moving target does not reverse the pass")
	place(2,108,-0.5+side*3.4,45)
	race.rival_input(driver)
	check(race.passing[0]==-1,"Abort when a third car fills the opening")
	race.cars[2].visible = false
	for skill in range(4):
		race.profile.options.rival_skill = skill
		for distance in [18,24,30,34]:
			race.passing[0] = -1
			place(1,100+distance,0,45)
			race.rival_input(driver)
			check((race.passing[0]==1)==(distance<=[18,24,30,34][skill]),"Skill %d attack at %d m" % [skill,distance])
	race.control.state = RaceControl.VSC
	race.rival_input(driver)
	check(race.passing[0]==-1,"Virtual safety car cancels a pass")
	race.control.state = RaceControl.GREEN
	var approach := 0.0
	for station in range(100,2000,5):
		if absf(race.track.turn_ahead(station,150))>0.25 and race.speed_for(0,station+120)<64:
			approach = station
			break
	check(approach>0,"Found braking zone")
	place(0,approach,0,80)
	place(1,approach-10,0,83)
	for skill in range(4):
		race.profile.options.rival_skill = skill
		race.defended[0] = -1
		race.rival_bias[0] = 0
		race.elapsed += 10.0
		for frame in range(30):
			race.rival_input(driver)
			race.elapsed += 1.0/60
		check(absf(race.rival_bias[0])>1.0 if skill>0 else is_zero_approx(race.rival_bias[0]),"Skill %d defensive movement after half a second" % skill)
		for frame in range(180):
			race.rival_input(driver)
			race.elapsed += 1.0/60
		check(is_zero_approx(race.rival_bias[0]),"Skill %d returns to line without defending twice" % skill)
	var inside := signf(race.track.turn_ahead(approach,150))
	place(1,approach+16,inside*1.6,70)
	race.rival_input(driver)
	check(race.passing[0]==1 and race.pass_side[0]==-inside,"Expert takes the outside when the inside is covered")
	check_pit_strategy()
	check_drivers()
	print("Decision failures ",failures)
	quit(1 if failures else 0)

func check_pit_strategy() -> void:
	race.start_session("race")
	check(race.cars.size()==22,"22 cars on grid")
	race.set_weather(false)
	race.control.state = RaceControl.GREEN
	race.race_laps = 9
	var length := race.track.length_m
	var s := Race.Track.LINE+3*length+race.track.pit_from+Race.PIT_ENTRY_TRIGGER-120.0
	for car in race.cars: car.visible = false
	place(1,s,0,50)
	race.clocks[1].lap = 3
	race.tyre_metres[1] = s-Race.Track.LINE
	race.cars[1].compound = Race.Tyres.SOFT
	race.cars[1].wear.fill(0.42)
	race.plan_stop(1)
	check(not race.pit_called[1],"with nobody to attack the rival waits for soft tyres to last")
	place(0,s+40,0,50)
	race.cars[0].compound = Race.Tyres.SOFT
	race.plan_stop(1)
	check(not race.pit_called[1],"a rival with fresh soft tyres is too fast for an early switch to hards")
	race.cars[0].wear.fill(0.5)
	race.countdown = 0.0
	race.clocks[1].next_gate = 3*Race.Timing.GATES
	race.cars[1].s = s-1.0
	race.cars[1].position = race.track.road(s+1.0,0)
	race.update_progress(1,1.0/60)
	check(race.pit_called[1] and race.next_compound[1]==Race.Tyres.HARD,"a close worn rival prompts an early stop on hards")
	race.pit_called[1] = false
	place(2,s-(race.radio.pit_loss(1)-1.0)*50,0,50)
	race.plan_stop(1)
	check(not race.pit_called[1],"traffic at the exit cancels the early stop")
	race.race_laps = 8
	race.plan_stop(1)
	check(not race.pit_called[1],"traffic delays a routine stop when another lap is safe")
	place(0,s+180,0,50)
	race.pit_phase[0] = 1
	place(2,s+180-(race.radio.pit_loss(0)-1.0)*50,0,50)
	race.plan_stop(1)
	check(not race.pit_called[1],"stay out when the opponent entering the pits will meet traffic")
	race.cars[2].visible = false
	race.plan_stop(1)
	check(race.pit_called[1],"a clear exit allows the routine stop")
	race.pit_called[1] = false
	race.cars[2].visible = true
	race.cars[1].wear.fill(0.8)
	race.plan_stop(1)
	check(race.pit_called[1],"urgent tyre wear takes priority over traffic")
	race.pit_called[1] = false
	race.race_laps = 3
	race.plan_stop(1)
	check(not race.pit_called[1],"no tactical stop on the last lap")

func check_drivers() -> void:
	race.profile.options.rival_skill = 1
	race.start_session("race")
	check(race.cars.size()==22,"22 cars on grid")
	race.countdown = 0
	race.set_weather(false)
	for car in race.cars: car.visible = false
	var rival := race.cars[1]
	place(1,100,0,50)
	rival.basis = Basis.looking_at(race.track.direction(100),Vector3.UP,true)
	var base := race.mistake_chance(1)
	place(0,88,0,50)
	for frame in range(120): race.rival_input(rival)
	check(race.pressure[1]>0.9 and race.mistake_chance(1)>base,"sustained pursuit increases risk without a closing speed")
	race.pit_phase[0] = 1
	for frame in range(200): race.rival_input(rival)
	check(is_zero_approx(race.pressure[1]),"pressure fades when the pursuer pits")
	race.pit_phase[0] = 0
	race.mistake_kind[1] = Race.LOCK_UP
	rival.aids.abs = false
	race.control.state = RaceControl.VSC
	race.rival_input(rival)
	check(rival.aids.abs and race.mistake_kind[1]<0 and race.pressure[1]==0,"neutralization cancels mistakes and pressure")
	race.control.state = RaceControl.GREEN
	# Swap driver IDs in the same car so the team plan, pace and traffic stay fixed.
	var first: int = race.driver_ids[1]
	var teammate := first+Race.Teams.NAMES.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var first_variation := absf(race.pace_variation(1,rng)-1)
	race.driver_ids[1] = teammate
	rng.seed = 12
	check(absf(race.pace_variation(1,rng)-1)>first_variation,"less consistent teammate varies more with the same random draw")
	place(0,130,0,45)
	race.driver_ids[1] = 2
	race.rival_input(rival)
	check(race.passing[1]==0,"aggressive driver commits to an opening at 30 m")
	race.passing[1] = -1
	race.driver_ids[1] = 21
	race.rival_input(rival)
	check(race.passing[1]<0,"cautious driver waits in the same car")
	race.cars[0].visible = false
	rival.front_scrub = 0.7
	var healthy := race.rival_input(rival)
	rival.wear.fill(0.9)
	check(race.rival_input(rival).y<healthy.y,"worn tyres elicit gentler throttle during scrub")
	rival.wear.fill(0)
	rival.front_scrub = 0
	var braking := false
	var cooling := false
	for s in range(100,1200,5):
		place(1,s,0,55)
		race.driver_ids[1] = 2
		var bold := race.rival_input(rival)
		rival.brake_heat = 0.97
		var hot := race.rival_input(rival)
		rival.brake_heat = 0
		cooling = cooling or hot.y<bold.y or hot.z>bold.z
		race.driver_ids[1] = 21
		braking = braking or race.rival_input(rival).z>bold.z+0.05
	check(braking,"braking confidence changes pedal timing")
	check(cooling,"hot brakes prompt an earlier lift or brake")
	# A constant corner plan removes any difference in brake preview distance.
	var saved := race.driver_plans[1]
	var corner := saved.duplicate()
	corner.fill(48.0)
	race.driver_plans[1] = corner
	place(1,100,0,48.0*rival.pace*rival.condition_pace())
	race.line_wetness = 0.9
	race.driver_ids[1] = 14
	var rain := race.rival_input(rival)
	race.driver_ids[1] = 15
	check(race.rival_input(rival).z>rain.z,"wet skill changes actual driving commands")
	race.line_wetness = 0
	race.driver_plans[1] = saved
	race.driver_ids[1] = first
	place(1,100,race.track.edge_at(100,1)+1.0,8)
	race.clocks[1].off_time = 0.2
	place(0,42,race.track.limits_at(42).y,72)
	for frame in range(30): race.rival_input(rival)
	check(race.clear_time[1]==0 and race.rejoining[1]==1 and race.passing[1]<0,"off-track driver yields to fast traffic 58 m behind")
	race.cars[0].visible = false
	for frame in range(30): race.rival_input(rival)
	check(race.clear_time[1]>0.35 and race.rival_input(rival).x<0,"driver steers back after traffic clears")
	race.clocks[1].off_time = 0
	place(1,100,0,0)
	rival.basis = Basis.looking_at(-race.track.direction(100),Vector3.UP,true)
	place(0,80,0,55)
	check(race.rival_input(rival).z>0.5,"spun driver holds the brakes for approaching traffic")
	race.cars[0].visible = false
	check(race.rival_input(rival).y>0,"spun driver turns around when clear")
	race.set_spectate(true)
	race.mistake_kind[0] = Race.LOCK_UP
	race.cars[0].aids.abs = false
	race.end_mistake(0)
	check(race.mistake_kind[0]<0 and race.cars[0].aids.abs,"spectated lead driver restores aids after a mistake")
	race.mistake_kind[1] = Race.EXIT_SLIDE
	rival.aids.traction = false
	rival.aids.stability = false
	var previous_seed := race.mistake_rng.seed
	race.start_session("race")
	check(race.cars.size()==22,"22 cars on grid")
	check(rival.aids.traction and rival.aids.stability and race.rejoining[1]==0,"restart clears the slide and restores the driver aids")
	check(previous_seed!=race.mistake_rng.seed,"offline restarts vary the mistake sequence")
