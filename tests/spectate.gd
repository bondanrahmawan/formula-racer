extends SceneTree

# Watch a race at Monza: one lap with four cars and qualifying on. The rival AI drives every car,
# car 0 too, with its team's name, style and every aid; the camera, HUD and controls are the
# watching ones, and the grid comes from each car's estimated qualifying lap. The race runs to
# the flag with no input, ends once every car is classified, and its results name the winner
# without touching the Quick Race's last result. The main menu gives car 0 back to the player.
# Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const LIMIT_TICKS := 60*240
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

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.laps = 1
	race.profile.options.grid_size = 4
	race.profile.options.qualifying = true
	race.profile.options.weather = 0
	# The player's own choices, which the AI in car 0 must not take.
	race.profile.options.steering_aid = false
	race.profile.options.abs = false
	race.profile.driver_name = "Tester"
	race.apply_options()
	race.start_rng.seed = 1
	race.select_circuit("monza",false)
	race.profile.last_race = "Previous Monza result"
	await physics_frame
	check(race.drivers[0]==Race.Driver.LOCAL and not race.watching(),"the player drives car 0 before watching")

	race.menu_command("watch_race")
	await physics_frame
	check(race.spectate and race.watching() and race.menu.spectating,"Watch a race spectates")
	check(race.mode=="race" and not race.championship,"a watched race is a Quick Race, not a championship round")
	var all_ai := true
	for i in range(race.cars.size()): all_ai = all_ai and race.is_ai(i)
	check(all_ai and not race.player_drives(0),"the rival AI drives every car, car 0 too")
	check(race.driver_name(0)==Race.Teams.driver(race.driver_ids[0]),"car 0 carries its driver's name, not the player's")
	check(not race.cars[0].aids.values().has(false) and race.cars[0].aero_assist,"the AI in car 0 has every aid whatever the player's settings")
	check(race.driver_lines[0]!=race.track.line,"the AI in car 0 drives its team's own line")
	# The estimated laps themselves are cleared with the session's other timing at the start.
	var gridded := race.grid_order.duplicate()
	gridded.sort()
	check(gridded==range(race.cars.size()),"with qualifying on, every car has a grid place from its estimated lap: %s" % str(race.grid_order))
	var pole := race.grid_order[0]
	check(race.watch_car==pole,"the camera starts on the car on pole")

	while race.grid_intro>0: await physics_frame
	await process_frame
	if race.watch_car==0: race.watch_next(1)
	race.update_tags()
	check(race.own_tag.visible and race.own_tag.text==race.driver_name(0).to_upper(),"car 0 carries its name tag on the grid: "+race.own_tag.text)
	while race.countdown>0: await physics_frame
	for t in range(60*8): await physics_frame
	check(race.cars[0].speed>20.0 and race.clocks[0].lap>=1,"car 0 races off the line with no input (%.0f m/s)" % race.cars[0].speed)
	var before := race.watch_car
	race.watch_next(1)
	check(race.watch_car!=before,"Right moves the camera to another car")
	race.watch_next(-1)
	check(race.watch_car==before,"Left moves it back")

	var ticks := 0
	var told := false
	while not (race.finished and paused) and ticks<LIMIT_TICKS:
		await physics_frame
		ticks += 1
		if race.message.ends_with(" wins"): told = true
	check(race.finished and paused,"the watched race reaches its results (%d ticks)" % ticks)
	check(told,"the banner names the winner at the flag")
	check(race.results.size()==race.cars.size(),"every car is classified")
	var order := race.ordered_grid()
	check(race.menu.summary.begins_with("Winner    "+race.driver_name(order[0])),"the summary names the winner: "+race.menu.summary)
	check(not race.menu.report.contains("Your laps"),"the results list no laps as the player's")
	check(race.profile.last_race=="Previous Monza result","the Quick Race's last result stays the player's")

	race.menu_command("home")
	await process_frame
	check(not race.spectate and not race.watching() and not race.menu.spectating,"the main menu ends spectating")
	check(race.drivers[0]==Race.Driver.LOCAL and race.driver_name(0)=="Tester","the player drives car 0 again")
	check(not race.own_tag.visible,"the player's own car carries no tag again")
	check(race.cars[0].aids.steering==false and race.cars[0].aids.abs==false,"the player's own aids come back")
	race.menu_command("watch_race")
	while race.countdown>0: await physics_frame
	for t in range(120): await physics_frame
	race.clocks[0].finished_at = race.elapsed
	race.clocks[0].penalty = Race.PENALTY_SECONDS
	await physics_frame
	check(not race.winner_told and not race.message.ends_with(" wins"),"a five-second penalty leaves the first finisher's win undecided")
	for t in range(119): await physics_frame
	race.clocks[1].finished_at = race.elapsed
	await physics_frame
	check(race.message.ends_with(race.driver_name(1)+" wins"),"the car finishing two seconds later wins on adjusted time")
	for i in range(2,race.cars.size()): race.clocks[i].finished_at = race.elapsed
	await physics_frame
	check(race.menu.summary.begins_with("Winner    "+race.driver_name(1)),"the final classification agrees with the banner")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
