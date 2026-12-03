extends SceneTree

# Race options on Cima: rival skill changes the plan, the lap count cycles, a qualifying lap
# sets the grid, and a one-lap race finishes after one lap. Then the driving feedback:
# shadows, the nose camera, shift lights, skid marks, dust and controller vibration. Nothing here saves.
const Race := preload("res://race.gd")
const Track := preload("res://track.gd")
const Profile := preload("res://driver_profile.gd")
const LIMIT_TICKS := 60*150
var race: Race
var failures := 0
var phase := "qualify"
var ticks := 0
var saw_out_lap := false
var saw_flying_lap := false
var most_lights := 0
var dust_seen := false
var rumble_seen := Vector2.ZERO
var spray_seen := false

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func begin() -> void:
	race = preload("res://race.tscn").instantiate()
	root.add_child(race)
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.apply_options()
	# A fixed start-light hold keeps every run the same.
	race.start_rng.seed = 1
	race.select_circuit("cima",false)
	var planned := []
	for skill in range(Profile.SKILL_NAMES.size()):
		race.profile.options.rival_skill = skill
		race.apply_options()
		planned.append(race.track.estimate_lap())
	print("Planned rival laps by skill: ",planned)
	check(planned[0]>planned[1] and planned[1]>planned[2] and planned[2]>planned[3],"each higher rival skill plans a faster lap")
	race.profile.options.rival_skill = 1
	race.apply_options()
	check(race.profile.options.laps==3,"races default to three laps")
	race.menu_command("change_laps")
	check(race.profile.options.laps==5,"the lap setting cycles to the next choice")
	check(race.menu.column.get_children().any(func(item: Node) -> bool: return item is Button and item.text.begins_with("Quick Race   ·   5 laps")),"the home page shows the chosen lap count")
	while race.profile.options.laps!=1:
		race.menu_command("change_laps")
	check(race.profile.options.qualifying==false,"qualifying is off by default")
	race.menu_command("toggle_qualifying")
	check(race.profile.options.qualifying==true,"qualifying can be switched on")
	race.menu_command("race")
	check(race.mode=="qualify","Quick Race starts with qualifying when it is on")
	var visible := 0
	for car in race.cars:
		if car.visible: visible += 1
	check(visible==1,"only the player drives in qualifying")
	check(race.cars[0].s<Track.LINE-40,"the qualifying run starts before the line")
	check(race.sun.shadow_enabled and not race.shadow_pads[0].visible,"Standard graphics uses real shadows")
	race.profile.options.detail = 0
	race.apply_options()
	check(not race.sun.shadow_enabled and race.shadow_pads[0].visible,"Low graphics uses the shadow pad")
	race.profile.options.detail = 1
	race.apply_options()
	check(race.camera.global_position.distance_to(race.cars[0].global_position)>5,"the chase camera starts behind the car")
	race.toggle_camera()
	check(race.profile.options.camera==1 and race.camera.global_position.distance_to(race.cars[0].global_position)<1.5,"the camera button switches to the nose view")
	race.toggle_camera()
	check(race.profile.options.camera==0 and race.camera.global_position.distance_to(race.cars[0].global_position)>5,"pressing it again returns to the chase view")
	physics_frame.connect(step)

func axes(steer: float, gas: float, brake: float) -> void:
	for pair in [[JOY_AXIS_LEFT_X,steer],[JOY_AXIS_TRIGGER_RIGHT,gas],[JOY_AXIS_TRIGGER_LEFT,brake]]:
		var event := InputEventJoypadMotion.new()
		event.axis = pair[0]
		event.axis_value = pair[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()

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
	if phase=="qualify":
		drive_player()
		var shown: String = race.hud.race_label.text
		if shown.contains("OUT LAP"): saw_out_lap = true
		if shown.contains("FLYING LAP"): saw_flying_lap = true
		if race.menu.visible and race.menu.page=="results":
			check(saw_out_lap and saw_flying_lap,"the HUD shows the out lap and then the flying lap")
			var own: float = race.qualifying_times.get(0,0.0)
			print("Qualifying ",race.menu.summary)
			print(race.menu.report)
			check(own>0,"a clean flying lap sets a qualifying time")
			check(race.grid_order.size()==6,"qualifying orders all six drivers")
			check(race.menu.column.get_children().any(func(item: Node) -> bool: return item is Button and item.text=="Start race"),"the qualifying result offers Start race")
			var place := race.grid_order.find(0)
			race.menu_command("start_race")
			check(race.mode=="race" and race.race_laps==1,"the race starts with the chosen one lap")
			var furthest := race.cars[0]
			var nearest := race.cars[0]
			for car in race.cars:
				if car.s>furthest.s: furthest = car
				if car.s<nearest.s: nearest = car
			check(furthest==race.cars[race.grid_order[0]],"the fastest qualifier starts on pole")
			check(nearest==race.cars[race.grid_order[5]],"the slowest qualifier starts at the back")
			print("Player grid position P",place+1)
			phase = "race"
			ticks = 0
		elif ticks>LIMIT_TICKS:
			check(false,"qualifying finishes within %d s" % (LIMIT_TICKS/60))
			quit(1)
	elif phase=="race":
		drive_player()
		var lit := 0
		for lamp in race.hud.lights:
			if lamp.color!=race.hud.LIGHT_OFF: lit += 1
		most_lights = maxi(most_lights,lit)
		if ticks==60*5:
			check(race.hud.race_label.text.contains("LAP 1 / 1"),"the HUD counts laps out of the chosen total")
		if race.finished and race.results.has(0):
			check(race.clocks[0].lap==2,"the player finishes after one lap")
			check(race.profile.last_race.contains("1 lap "),"the race summary names the lap count")
			check(most_lights==race.hud.lights.size(),"all shift lights come on before an upshift")
			race.menu_command("home")
			check(race.grid_order.is_empty(),"returning to the menu clears the qualifying grid")
			# Traction control off: a full-throttle launch spins the rear wheels, then full
			# lock at speed slides the car off the road.
			race.profile.options.traction_aid = false
			race.profile.options.stability_aid = false
			race.apply_options()
			race.menu_command("trial")
			phase = "slide"
			ticks = 0
		elif ticks>LIMIT_TICKS:
			check(false,"the one-lap race finishes within %d s" % (LIMIT_TICKS/60))
			quit(1)
	elif phase=="slide":
		var launching := ticks<60*6
		# A short lift at high revs before the turn.
		var lifting := ticks>60*5.3 and ticks<60*5.8
		axes(0.0 if launching else 1.0,0.0 if lifting else 1.0,0.0)
		# Headless runs skip the sound update, so the test drives it.
		race.cars[0].update_audio(false,1.0/60.0)
		# The countdown takes the first 3 s.
		if ticks==60*6:
			check(race.effects.mark_count>0,"wheelspin at launch leaves skid marks")
			check(race.cars[0].shift_sounds>0,"gear changes play the shift sound")
			check(race.cars[0].pop_sounds>0,"lifting at high revs plays the exhaust pops")
			print("Engine sound layers after the launch: on load ",snappedf(race.cars[0].engine_voice.volume_db,0.1)," dB, off load ",snappedf(race.cars[0].engine_off_voice.volume_db,0.1)," dB, pitch ",snappedf(race.cars[0].engine_voice.pitch_scale,0.01))
			print("Skid mark pieces after the launch: ",race.effects.mark_count)
		for puff in race.effects.dust.values():
			if puff.emitting: dust_seen = true
		rumble_seen = Vector2(maxf(rumble_seen.x,race.rumble.x),maxf(rumble_seen.y,race.rumble.y))
		if ticks==60*12:
			print("Strongest vibration: weak motor ",snappedf(rumble_seen.x,0.01),", strong motor ",snappedf(rumble_seen.y,0.01))
			check(dust_seen,"running onto the grass raises dust")
			check(rumble_seen.x>0.1 and rumble_seen.y>0.1,"slides and grass drive both vibration motors")
			race.menu_command("restart")
			check(race.effects.mark_count==0,"a restart clears the skid marks")
			axes(0,0,0)
			# Rain: the same launch on a wet road.
			race.menu_command("home")
			var dry_plan := race.track.estimate_lap()
			check(race.profile.options.weather==0 and not race.wet,"the weather is dry by default")
			race.menu_command("change_weather")
			check(race.profile.options.weather==1 and race.wet,"Weather switches to rain")
			check(race.menu.column.get_children().any(func(item: Node) -> bool: return item is Button and item.text.begins_with("Weather    Rain")),"the main menu shows the rain choice")
			print("Planned rival lap at Cima: dry ",snappedf(dry_plan,0.01)," s, wet ",snappedf(race.track.estimate_lap(),0.01)," s")
			check(race.track.estimate_lap()>dry_plan*1.08,"rivals plan slower laps in the rain")
			race.menu_command("trial")
			check(race.wet and is_equal_approx(race.cars[0].weather_grip,race.cars[0].WET_GRIP),"the car has wet grip in the rain")
			check(race.rain.emitting and not race.sun.shadow_enabled,"rain falls under an overcast sky")
			phase = "rain"
			ticks = 0
	elif phase=="rain":
		axes(0.0,1.0,0.0)
		for cloud in race.effects.spray.values():
			if cloud.emitting: spray_seen = true
		if ticks==60*8:
			check(race.effects.mark_count==0,"wheelspin on a wet road leaves no rubber marks")
			check(spray_seen,"a car at speed throws spray in the rain")
			check(race.hud.condition_label.text=="RAIN","the HUD shows rain")
			race.menu_command("home")
			race.menu_command("change_weather")
			check(race.profile.options.weather==2,"Weather offers random rain")
			axes(0,0,0)
			quit(1 if failures else 0)
