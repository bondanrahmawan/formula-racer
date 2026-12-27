extends SceneTree

# The red flag in 22-car races at Monza. First every car is driven by the computer: two cars
# crash out together, the field slows without passing, lines up on the grid in race order,
# repaired and on new tyres, and races on. Then a road blocked by two wrecks stops a race with
# a lapped car, and a pile-up in the last two laps brings out the safety car instead. Last, a
# race with a driver: the restart's tyre page and the clutch start. Nothing here saves.
# godot --headless --path . --fixed-fps 60 --quit-after 60000 -s tests/red_flag.gd
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Tyres := preload("res://src/car/tyres.gd")
const RaceControl := preload("res://src/race/race_control.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Online := preload("res://src/race/online.gd")
const DT := 1.0/60
var race: Race
var failures := 0

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func wait(seconds: float) -> void:
	for k in range(roundi(seconds/DT)): await physics_frame

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://red_flag_disposable.cfg"
	race.profile.persist = false
	race.profile.options.grid_size = 22
	race.profile.options.laps = 5
	for sound in ["engine","effects","music"]: race.profile.options[sound] = 0.0
	root.add_child(race)
	race.random_faults = false
	race.start_rng.seed = 1
	race.set_weather(false)
	race.select_circuit("monza",false)
	await physics_frame
	race.menu_command("watch_race")
	race.race_laps = 5
	check(race.cars.size()==22 and race.watching(),"22 cars, all driven by the computer")
	while race.countdown>0: await physics_frame
	await pile_up()
	await blocked_road()
	await late_pile_up()
	await driven_race()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func running() -> Array[int]:
	var out: Array[int] = []
	for i: int in race.ordered_grid():
		if not race.clocks[i].out_of_race(): out.append(i)
	return out

# Crashes the running cars at these places in the race order.
func crash(places: Array) -> Array[int]:
	var order := running()
	var out: Array[int] = []
	for place: int in places:
		out.append(order[place])
		race.cars[order[place]].retire("accident")
	return out

func until_grid() -> void:
	for k in range(900):
		if race.countdown>0: return
		await physics_frame

func pile_up() -> void:
	var control := race.control
	await wait(25.0)
	check(control.state==RaceControl.GREEN and running().size()==22,"all 22 cars race under green")
	var one := crash([8])
	await physics_frame
	await physics_frame
	check(control.state==RaceControl.SAFETY_CAR,"one crashed car brings out the safety car")
	race.clocks[running()[0]].penalty = 5.0
	var penalised := running()[0]
	# The next crashes where the first stands.
	var gap := absf(race.cars[running()[8]].s-race.cars[one[0]].s)
	var second := crash([8])
	await physics_frame
	await physics_frame
	check(gap<300.0 and control.state==RaceControl.RED,"a second within 10 s and 300 m stops the race (%.0f m apart)" % gap)
	check(not control.safety_car.visible,"the safety car goes away under the red flag")
	check(control.flag_text(race.cars[0]).begins_with("RED FLAG"),"the driver's display shows the red flag")
	var before := control.red_order.duplicate()
	check(before.size()==20 and not before.has(second[0]),"race control holds the order of the 20 cars left")
	var lap: int = race.clocks[before[0]].lap
	var fuel: float = race.cars[before[3]].fuel
	var penalties := 0.0
	for clock in race.clocks: penalties += clock.penalty
	var wear: float = race.cars[before[3]].average_wear()
	await wait(6.0)
	var fastest := 0.0
	for i in running(): fastest = maxf(fastest,race.cars[i].speed)
	check(fastest<40.0,"every car has slowed after 6 s (fastest %.0f km/h)" % (fastest*3.6))
	var red_at := race.elapsed
	await until_grid()
	check(race.countdown>0 and race.elapsed-red_at<3.0,"the field goes to the grid about 8 s after the flag")
	check_grid(before,lap)
	check(race.clocks[penalised].penalty>=5.0,"a penalty stays")
	var kept: float = race.cars[before[3]].fuel
	check(kept<=fuel and kept>fuel-1.0 and wear>0.0,"fuel stays as it was")
	var hidden := true
	for i in one+second: hidden = hidden and not race.cars[i].visible and race.cars[i].collision_layer==0
	check(hidden and control.hazards.is_empty() and control.debris.is_empty() and control.state==RaceControl.GREEN,"the wrecks and flags are gone")
	var times: float = race.elapsed
	while race.countdown>0: await physics_frame
	check(race.elapsed-times<0.1,"the race clock waits for the lights")
	await wait(12.0)
	var moving := 0
	for i in before:
		if race.cars[i].speed>20.0: moving += 1
	check(moving==20,"all 20 cars race away from the restart (%d)" % moving)
	await wait(45.0)
	var even := true
	for i in running(): even = even and race.clocks[i].lap==lap+1 and race.clocks[i].lap_times.size()==lap and race.clocks[i].lap_clean.size()==lap
	check(even,"every car starts lap %d after the restart" % (lap+1))
	check(race.clocks[before[0]].fastest_lap()==0.0 and race.mean_lap(before[0])==0.0,"the interrupted lap sets no lap time")
	var after := 0.0
	for clock in race.clocks: after += clock.penalty
	print("INFO penalties before the grid %.0f s, 45 s after the restart %.0f s, cars out %d" % [penalties,after,22-running().size()])
	check(running().size()==20 and control.state==RaceControl.GREEN,"the restart runs clean")

func check_grid(order: Array, lap: int) -> void:
	var straight := true
	var right := true
	var fresh := true
	for place in range(order.size()):
		var car := race.cars[order[place]]
		if place>0:
			var ahead := race.cars[order[place-1]]
			right = right and fposmod(ahead.s-car.s,race.track.length_m)<12.0
		straight = straight and absf(absf(car.lane)-2.4)<0.2 and car.speed<0.5 and car.linear_velocity.length()<0.5
		fresh = fresh and car.average_wear()<0.001 and not car.needs_repair() and race.tyre_suits(car.compound) and race.pit_phase[order[place]]==0
	check(right and running()==order,"the grid stands in race order")
	check(straight,"every car stands in its painted slot")
	check(fresh,"every car has been repaired and has new tyres")
	check(race.clocks[order[0]].lap==lap and race.cars[order[0]].s<Track.LINE+lap*race.track.length_m,"the leader restarts at the end of lap %d" % lap)

# Two wrecks across the road, with a car one lap down.
func blocked_road() -> void:
	var control := race.control
	var track := race.track
	var order := running()
	var last: int = order[-1]
	var clock := race.clocks[last]
	# One lap less for the last car, in both its distance and its laps.
	race.cars[last].s -= track.length_m
	clock.lap -= 1
	clock.next_gate -= clock.GATES
	clock.last_legal -= track.length_m
	clock.lap_times.remove_at(0)
	clock.lap_clean.remove_at(0)
	clock.cut_laps.clear()
	await wait(1.0)
	order = running()
	check(order[-1]==last and race.clocks[last].lap==race.clocks[order[0]].lap-1,"the last car is a lap down")
	var station: float = race.cars[last].s-600.0
	var width := track.edge_at(station,1.0)+track.edge_at(station,-1.0)
	var wrecks: Array[int] = [order[10],order[11]]
	for k in range(2):
		var car := race.cars[wrecks[k]]
		var lane := -track.edge_at(station,-1.0)+width*(0.27 if k==0 else 0.73)
		var home := floorf(car.s/track.length_m)*track.length_m
		car.place(track.road(station,lane),track.across(station),home+fposmod(station,track.length_m),lane,track.surface_up(station))
		car.retire("engine")
	await wait(1.0)
	check(control.state!=RaceControl.RED,"two broken cars are first given time to roll clear")
	await wait(1.5)
	check(control.state==RaceControl.RED,"two wrecks across a %.0f m road stop the race" % width)
	var before := control.red_order.duplicate()
	await until_grid()
	var front := race.clocks[before[0]]
	check(before.size()==18 and before[-1]==last and clock.lap==front.lap-1,"the lapped car restarts at the back, still a lap down")
	check(race.cars[before[0]].s-race.cars[last].s>track.length_m,"its distance is a lap less too")
	var level := true
	for i in running(): level = level and race.clocks[i].lap_times.size()==race.clocks[i].lap-1
	check(level,"every car has one time for each completed lap")
	while race.countdown>0: await physics_frame
	await wait(30.0)
	check(running().size()==18 and clock.lap==front.lap-1,"the race goes on from the second restart")

func late_pile_up() -> void:
	var control := race.control
	race.race_laps = race.clocks[running()[0]].lap+1
	crash([4,5,6])
	await physics_frame
	await physics_frame
	check(control.state==RaceControl.SAFETY_CAR,"with two laps to go a pile-up brings out the safety car")
	race.race_laps += 5
	check(control.can_stop_race(),"the same race with more laps to go could stop")
	race.online_setup = {"seed":1}
	check(not control.can_stop_race(),"an online race never stops")
	race.online_setup = {}
	# The field standing still behind one wreck is a blocked road, however wide the gap.
	control.clear_course()
	var wreck := race.cars[crash([0])[0]]
	await physics_frame
	await physics_frame
	control.state = RaceControl.GREEN
	wreck.linear_velocity = Vector3.ZERO
	wreck.speed = 0.0
	var queue := running()
	for k in range(queue.size()):
		var car := race.cars[queue[k]]
		car.s = wreck.s-20.0-10.0*k
		car.speed = 0.0
	check(not control.road_blocked(),"cars that have just stopped behind a wreck are given time")
	race.clocks[race.cars.find(wreck)].retired_at -= 10.0
	check(control.road_blocked(),"the field standing still behind one wreck counts as a blocked road")

func driven_race() -> void:
	var control := race.control
	race.menu_command("home")
	race.set_spectate(false)
	race.profile.options.manual_launch = true
	race.profile.options.formation = false
	race.start_session("race")
	race.race_laps = 5
	check(race.player_drives(0) and not race.watching() and race.manual_start,"a driver starts a race with the clutch")
	while race.countdown>0: await physics_frame
	await wait(12.0)
	crash([3,4,5])
	await physics_frame
	await physics_frame
	check(control.state==RaceControl.RED and not race.can_order_pit(),"the pile-up stops the driver's race and closes pit orders")
	race.refresh_hud()
	check(race.hud.flag_panel.visible or race.manual_start,"the flag card shows the red flag once the driver has launched")
	check(control.flag_text(race.cars[0]).begins_with("RED FLAG") and race.radio.visible and race.radio.body.text.begins_with("RED FLAG"),"the driver is told about the red flag (%s)" % race.radio.body.text)
	print("red flag: still held on the clutch ",race.manual_start)
	await until_grid()
	check(paused and race.menu.visible and race.menu.page=="pit_tyres" and race.menu.find_row("box_hard")!=null,"the tyre page opens on the grid")
	check(race.menu.restart_note.contains("to go"),"it says where the driver restarts: "+race.menu.restart_note)
	var held: float = race.countdown
	await wait(1.0)
	check(race.countdown==held,"the lights wait for the choice")
	race.menu_command("box_hard")
	check(not paused and not race.menu.visible and race.cars[0].compound==Tyres.HARD and not race.pit_called[0],"the chosen tyres are fitted at once")
	check(race.manual_start and race.menu.restart_note.is_empty() and race.start_banner().contains("standing restart"),"the clutch start is ready again")
	var place := race.start_place
	while race.countdown>0: await physics_frame
	await wait(10.0)
	var away := 0
	for i in running():
		if race.cars[i].speed>20.0: away += 1
	check(away>=17 and race.start_place==place,"the rivals leave the restart and places gained still count from the start (%d away)" % away)
	# A driver who is out has no race to restart.
	crash([2,3,4])
	await physics_frame
	await physics_frame
	check(control.state==RaceControl.RED,"a second pile-up stops the race again")
	race.cars[0].retire("engine")
	await wait(0.2)
	check(control.state!=RaceControl.RED,"a red flag ends when the driver is out")
