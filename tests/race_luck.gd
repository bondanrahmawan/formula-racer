extends SceneTree

# The luck of a race with 22 cars: how often cars break down at random, the player's at the same
# odds as any other, how much pit stops vary by crew, stop and race, what each fault does to a
# car, and that rivals carrying one race on.
# godot --headless --fixed-fps 60 --path . --quit-after 60000 -s tests/race_luck.gd -- [circuit]
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const RACES := 3000
const LAPS := 12
const STOPS := 40
const DT := 1.0/60.0
const TIME_LIMIT := 600.0
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func run() -> void:
	var args := OS.get_cmdline_user_args()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://race_luck_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.options.grid_size = 22
	for key in ["engine","effects","music"]: race.profile.options[key] = 0.0
	root.add_child(race)
	race.rival_mistakes = false
	race.set_weather(false)
	race.select_circuit(args[0] if not args.is_empty() else "monza",false)
	race.profile.options.laps = 3
	race.start_session("race")
	check(race.cars.size()==22 and race.has_player_radio(),"the player races 21 rivals")
	every_race()
	odds()
	stops()
	stuck_nut()
	player_faults()
	await field()
	print("Race luck checks finished with %d failures" % failures)
	quit(1 if failures else 0)

func every_race() -> void:
	var chances := []
	var days := []
	for k in range(2):
		race.start_session("race")
		chances.append(race.fault_chance.duplicate())
		days.append(race.pit_day.duplicate())
	check(chances[0]!=chances[1] and days[0]!=days[1],"a second race draws other luck")

func odds() -> void:
	var faults := 0
	var own := 0
	var hit := 0
	var low := INF
	var high := 0.0
	race.fault_rng.seed = 1
	for k in range(RACES):
		race.draw_luck()
		for i in range(22):
			low = minf(low,race.fault_chance[i])
			high = maxf(high,race.fault_chance[i])
			for lap in range(LAPS):
				race.roll_fault(i)
				if is_inf(race.fault_at[i]): continue
				faults += 1
				if i==0: own += 1
				if race.fault_at[i]<race.cars[i].s or race.fault_at[i]>race.cars[i].s+race.track.length_m: hit += 1
	var per_race := faults/float(RACES)
	var mine := own/float(RACES)
	var rival := (faults-own)/float(RACES*21)
	print("  %d laps: %.2f faults per race of 22 cars; the player %.1f%% of races, a rival %.1f%%; chance per lap %.2f%% to %.2f%%" % [LAPS,per_race,mine*100,rival*100,low*100,high*100])
	check(per_race>0.9 and per_race<1.25,"about one car in 22 breaks down in %d laps" % LAPS)
	check(absf(mine-rival)<0.013,"the player's car breaks down as often as a rival's")
	check(low>=Race.FAULT_CHANCE*0.5-1e-6 and high<=Race.FAULT_CHANCE*2.0+1e-6 and high>low*3.0,"a car's risk runs from half to double the normal one")
	check(hit==0,"a fault comes on the lap it was drawn for")
	race.random_faults = false
	race.fault_chance.fill(1.0)
	race.roll_fault(3)
	check(is_inf(race.fault_at[3]),"tests can switch the faults off")
	race.random_faults = true
	race.draw_luck()

# Sends a car's stop through the same step as in a race.
func stop(i: int) -> float:
	race.cars[i].s = Track.LINE+race.track.pit_from+race.box_of(i)
	race.cars[i].lane = Track.PIT_BOX*race.track.pit_side
	race.cars[i].speed = 0.0
	race.pit_phase[i] = 1
	race.update_pit(i,DT)
	assert(race.pit_phase[i]==2)
	race.pit_phase[i] = 0
	return race.pit_total[i]

func stops() -> void:
	race.pit_rng.seed = 1
	var s := race.cars[0].s
	var lane := race.cars[0].lane
	var clean := []
	var averages := []
	var slow := 0
	var stuck := 0
	var longest := 0.0
	var made := 0
	for k in range(RACES/10):
		race.draw_luck()
		var sum := 0.0
		var count := 0
		for n in range(STOPS):
			var time := stop(0)
			made += 1
			longest = maxf(longest,time)
			if race.pit_delay[0]>=Race.STUCK_NUT.x: stuck += 1
			elif race.pit_delay[0]>0.0: slow += 1
			else:
				clean.append(time)
				sum += time
				count += 1
		averages.append(sum/count)
	race.cars[0].s = s
	race.cars[0].lane = lane
	clean.sort()
	averages.sort()
	print("  clean stops %.2f to %.2f s, median %.2f; a crew's average %.2f to %.2f s by race; slow %.1f%%, stuck nut 1 in %.0f, longest %.1f s" % [clean[0],clean[-1],clean[clean.size()/2],averages[0],averages[-1],100.0*slow/made,float(made)/stuck,longest])
	check(clean[0]>=2.1 and clean[-1]<=3.5,"a clean stop takes 2.1 to 3.5 s")
	check(averages[-1]-averages[0]>0.6,"the same crew has good and bad days")
	check(slow>made*0.10 and slow<made*0.15,"about one stop in eight is slow")
	check(made/stuck>50 and made/stuck<100 and longest<=23.5,"about one stop in 70 has a stuck wheel nut")
	race.draw_luck()
	var mate := range(1,22).filter(func(i: int) -> bool: return race.pit_slot[i]==race.pit_slot[0])[0] as int
	check(race.pit_slow_chance[mate]==race.pit_slow_chance[0] and race.pit_day[mate]!=race.pit_day[0],"team-mates share a crew but not their own marks")

# A whole stop with a jammed wheel nut, as the player hears it.
func stuck_nut() -> void:
	while race.pit_delay[0]<Race.STUCK_NUT.x: stop(0)
	race.pit_phase[0] = 2
	var told := -1.0
	var time := 0.0
	race.message = ""
	while race.pit_phase[0]==2 and time<40.0:
		race.update_pit(0,DT)
		time += DT
		if told<0.0 and race.message.begins_with("Wheel nut stuck"): told = time
	print("  stuck nut: told after %.1f s, released after %.1f s of %.1f: %s" % [told,time,race.pit_total[0],race.message])
	check(told>2.0 and told<3.0,"the player hears about a stuck nut while waiting")
	check(absf(time-race.pit_total[0])<0.1 and race.message.contains("stuck wheel nut"),"the car leaves once the wheel is on, and the message says why it took so long")
	race.start_session("race")

func player_faults() -> void:
	var car := race.cars[0]
	for test: Array in [[Race.Fault.COOLING,"Cooling leak","COOLING"],[Race.Fault.ERS,"Electric power","ERS FAILED"],[Race.Fault.BRAKES,"Brakes are failing","BRAKE WEAR"]]:
		car.repair_all()
		car.brake_wear = 0.0
		race.radio.pending_calls.clear()
		race.forced_fault = test[0]
		race.break_down(0)
		var call: Dictionary = race.radio.pending_calls.get("fault",{})
		print("  ",call.get("message","no call")," | ",car.damage_text()," | ",race.radio.damage_report())
		check(call.get("message","").begins_with(test[1]) and car.damage_text().contains(test[2]) and car.retired.is_empty(),"the engineer and the panel report it: %s" % test[2])
	car.repair_all()
	car.brake_wear = 0.0
	race.forced_fault = Race.Fault.ENGINE
	race.break_down(0)
	check(car.retired=="engine","a failed engine ends the race")
	race.forced_fault = -1

# Three laps with a third of the field each carrying a leak, no electric power or bad brakes.
func field() -> void:
	race.start_rng.seed = 1
	race.menu_command("watch_race")
	# Only car 0 can draw a fault, and does on its first lap.
	race.fault_chance.fill(0.0)
	race.fault_chance[0] = 1.0
	race.forced_fault = Race.Fault.ENGINE
	while race.countdown>0: await physics_frame
	var off := PackedInt32Array()
	off.resize(22)
	var recovered := 0
	var broken := false
	while race.elapsed<TIME_LIMIT and not race.finished:
		await physics_frame
		if not broken and race.clocks[21].lap>=1 and race.elapsed>20.0:
			broken = true
			for i in range(1,22):
				race.forced_fault = 1+i%3
				race.break_down(i)
				# Leaks from the smallest to the worst, and the worst brakes.
				if i%3==0: race.cars[i].cooling = lerpf(Race.FAULT_LEAK.x,Race.FAULT_LEAK.y,(i/3-1)/6.0)
				if i%3==2: race.cars[i].brake_wear = Race.FAULT_BRAKES.y
			race.forced_fault = Race.Fault.ENGINE
		for i in range(22): if race.clocks[i].off_time>0.0: off[i] += 1
	var names := ["leak","electric","brakes"]
	var finished := [0,0,0]
	for i in range(1,22):
		if race.clocks[i].retired.is_empty(): finished[i%3] += 1
		print("  car %d %s: '%s' off track %.1f s, cooling damage %.2f, engine heat %.2f, brakes %.2f, last lap %.1f s" % [i,names[i%3],race.clocks[i].retired,off[i]*DT,race.cars[i].cooling,race.cars[i].engine_heat,race.cars[i].brake_wear,race.clocks[i].last_lap])
	print("  finished: %d of 7 with a leak, %d of 7 without electric power, %d of 7 with bad brakes" % finished)
	print("  car 0: '%s' on lap %d, stopped at %.0f of %.0f m" % [race.clocks[0].retired,race.clocks[0].lap,race.cars[0].s-Track.LINE,race.track.length_m])
	check(race.clocks[0].retired=="engine" and race.clocks[0].lap==1,"a car that draws a fault as its lap starts breaks down on that lap")
	check(finished[1]>=6 and finished[2]>=6,"rivals with no electric power or bad brakes race on")
