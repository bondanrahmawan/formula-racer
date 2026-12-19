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
	race.profile.options.grid_size = 6
	race.apply_options()
	race.select_circuit("monza",false)
	race.start_session("race")
	race.rival_mistakes = false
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
	print("Decision failures ",failures)
	quit(1 if failures else 0)
