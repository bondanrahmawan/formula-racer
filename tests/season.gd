extends SceneTree

# Who gets a contact penalty, then a one-lap championship over all rounds. In round one
# the player leaves the track three times for a track-limits penalty, and the race burns fuel
# and wears the tyres. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const LIMIT_TICKS := 60*300
var race: Race
var failures := 0
var ticks := 0
var start_fuel := 0.0
var rounds_seen := 0
var off_track_at := [60*6,60*8,60*10]
var returning := -1
var left_from := Vector3.ZERO

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func begin() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.random_faults = false
	race.profile.season_order = Profile.SEASON.duplicate()
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.profile.options.laps = 1
	race.profile.season_round = 0
	race.profile.season_points = Profile.new_places()[0]
	race.profile.last_season = ""
	race.profile.pit_order = []
	race.apply_options()
	check(race.pit_slot==PackedInt32Array(range(race.cars.size())),"before any finished championship the boxes follow the grid")
	# A fixed start-light hold keeps the start, and so the contacts in it, the same every run.
	race.start_rng.seed = 1
	judge_contacts()
	race.menu_command("home")
	race.menu_command("championship")
	check(race.championship and race.current_round==1 and race.profile.circuit=="monza" and race.mode=="race","Championship starts round one at Monza")
	start_fuel = race.cars[0].fuel
	print("Fuel for one lap plus margin: ",snappedf(start_fuel,0.01)," kg")
	check(is_equal_approx(race.cars[0].mass,race.cars[0].MASS_KG+start_fuel),"the fuel load adds to the car's mass")
	physics_frame.connect(step)

func place(i: int, station: float, lane: float, along: float, across: float) -> void:
	var car := race.cars[i]
	var right := (race.track.road(station,1)-race.track.road(station)).normalized()
	car.place(race.track.road(station,lane),race.track.direction(station),station,lane)
	car.linear_velocity = race.track.direction(station)*along+right*across

func judge_contacts() -> void:
	race.select_circuit("monza",false)
	race.start_session("race")
	race.countdown = 0
	# Sol runs into the back of Vale at 10 m/s more.
	place(2,300,0.0,20,0)
	place(1,295.6,0.3,30,0)
	race.judge_contact(race.cars[2],race.cars[1])
	check(race.clocks[1].penalty==5 and race.clocks[2].penalty==0,"running into the back of a car costs 5 s")
	race.judge_contact(race.cars[1],race.cars[2])
	check(race.clocks[1].penalty==5,"one touch is judged once")
	# Reed moves sideways into Luca, who drives straight.
	place(3,500,-2.5,25,3.0)
	place(4,500.5,-0.6,25,0)
	race.judge_contact(race.cars[4],race.cars[3])
	check(race.clocks[3].penalty==5 and race.clocks[4].penalty==0,"moving sideways into a car costs 5 s")
	# Mika and the player brush side by side with neither turning in: a racing incident.
	place(5,700,-1.0,30,0.3)
	place(0,700.8,0.9,30,-0.2)
	race.judge_contact(race.cars[0],race.cars[5])
	check(race.clocks[5].penalty==0 and race.clocks[0].penalty==0,"a side-by-side brush is a racing incident")

func drive_player() -> void:
	var command := race.rival_input(race.cars[0])
	for pair in [[JOY_AXIS_LEFT_X,command.x],[JOY_AXIS_TRIGGER_RIGHT,command.y],[JOY_AXIS_TRIGGER_LEFT,command.z]]:
		var event := InputEventJoypadMotion.new()
		event.axis = pair[0]
		event.axis_value = pair[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func step() -> void:
	ticks += 1
	drive_player()
	var player := race.cars[0]
	if race.current_round==1:
		# Move the player just past the left road edge for two ticks, three times, then back
		# to the same spot so the move cannot land on another car. The pit lane, which counts
		# as track, runs on the right.
		if off_track_at.has(ticks):
			left_from = player.global_position
			player.global_position = race.track.road(player.s,-10.8)+Vector3.UP*0.3
			returning = ticks+2
		elif ticks==returning:
			player.global_position = left_from
		if ticks==60*11:
			check(race.clocks[0].strikes==3 and race.clocks[0].penalty==5,"the third time off the track costs 5 s")
	if race.finished and race.awarded and paused:
		rounds_seen += 1
		var total := 0
		for points in race.profile.season_points: total += points
		print("Round %d at %s: " % [race.current_round,race.profile.circuit],race.menu.summary,"    points ",race.profile.season_points)
		check(total==28*rounds_seen,"round %d hands out 28 points" % race.current_round)
		if race.current_round==1:
			var tread := 1.0-(player.wear[0]+player.wear[1]+player.wear[2]+player.wear[3])*0.25
			print("After one lap: fuel ",snappedf(player.fuel,0.01)," kg, tyre life ",snappedf(tread*100,0.1),"%, rear wear ",snappedf(player.wear[2],0.001))
			check(player.fuel<start_fuel-3.0 and player.fuel>0,"a lap burns fuel without running dry")
			check(tread<0.9 and tread>0.7,"a lap wears the tyres")
			check(race.menu.report.contains("incl. +5 s"),"the results show the penalty")
			check(race.profile.season_round==2,"the championship moves to round two")
			var next_round := race.menu.find_row("championship")
			check(next_round!=null and next_round.text.contains("Next round") and next_round.text.contains("Spa-Francorchamps"),"the results offer the next round at Spa-Francorchamps")
		if race.profile.season_round>0:
			race.menu_command("championship")
			ticks = 0
		else:
			check(rounds_seen==Profile.SEASON.size(),"the championship ends after the final round")
			check(race.menu.report.contains("Champion"),"the final results name the champion")
			check(race.profile.last_season.begins_with("Last championship"),"the season result is kept")
			var table: Array[int] = race.profile.standings()
			var ranked := table.map(func(i: int) -> int: return int(race.profile.season_teams[i]))
			print("Final standings by team ",ranked)
			check(race.profile.pit_order==ranked,"the final standings set next season's pit box order")
			race.menu_command("home")
			var start: Button = race.menu.find_row("championship")
			var first_round := "Round 1/%d" % Profile.SEASON.size()
			var shows_round: bool = race.menu.column.find_children("*","Label",true,false).any(func(item: Label) -> bool: return item.text.begins_with(first_round))
			check(start!=null and not start.disabled and start.text=="Start championship" and shows_round,"a new championship can start from the main menu")
			race.configure_grid()
			var first_box: int = race.team_ids.find(ranked[0])
			check(race.pit_slot[first_box]==0,"the champions take the first pit box")
			check(race.pit_slot[0]==table.find(0),"the player's box follows their championship place (P%d)" % (table.find(0)+1))
			var track := race.track
			var lane: float = (track.PIT_BOX-1.4+track.PIT_EDGE-0.15)*0.5*track.pit_side
			var box_centre: Vector3 = track.road(track.LINE+track.pit_from+race.box_of(0),lane)
			var marked: AABB = track.player_box.get_aabb()
			check((marked.position+marked.size*0.5).distance_to(box_centre)<0.3,"the gold marking moves to the player's box")
			quit(1 if failures else 0)
	elif ticks>LIMIT_TICKS:
		check(false,"round %d finishes within %d s" % [race.current_round,LIMIT_TICKS/60])
		quit(1)
