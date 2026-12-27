extends SceneTree

# Race options on Monza: rival skill changes the plan, the lap count cycles, a qualifying lap
# sets the grid, and a one-lap race finishes after one lap. Then the driving feedback:
# shadows, the nose camera, shift lights, skid marks, dust and controller vibration. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const LIMIT_TICKS := 60*420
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

func mean_square(stream: AudioStreamWAV) -> float:
	var data := stream.data
	var energy := 0.0
	for offset in range(0,data.size(),2):
		energy += pow(data.decode_s16(offset)/32768.0,2)
	return energy/(data.size()/2)

func check_rain_audio() -> void:
	var stream := race.rain_voice.stream as AudioStreamWAV
	var data := stream.data
	var previous := data.decode_s16(data.size()-2)
	var max_step := 0
	for offset in range(0,data.size(),2):
		var sample := data.decode_s16(offset)
		max_step = maxi(max_step,absi(sample-previous))
		previous = sample
	var rms := sqrt(mean_square(stream))
	check(rms>0.04 and max_step/32768.0<2.0*rms,"rain stays audible without sharp sample jumps, including the loop seam")
	# Rain hiss sits where hearing is most sensitive and the motor's firing note where it is
	# least, so compare loudness-weighted power rather than plain RMS.
	var rain_power := weighted_power(stream,1.0)*pow(db_to_linear(race.rain_voice.volume_db),2)
	var car := race.cars[0]
	var minimum_margin := INF
	for view in [0,1]:
		for rpm in [car.IDLE_RPM,5500.0,9000.0]:
			for load_value in [0.0,1.0]:
				car.rpm = rpm
				car.gas = load_value
				car.delivered_load = load_value
				car.update_audio(false,1.0,view==1)
				var motor_power := 0.0
				for voice: AudioStreamPlayer3D in [car.engine_low_voice,car.engine_voice,car.engine_off_voice,car.exhaust_voice]:
					if voice.stream==null: continue
					motor_power += weighted_power(voice.stream,voice.pitch_scale)*pow(db_to_linear(voice.volume_db),2)
				minimum_margin = minf(minimum_margin,linear_to_db(sqrt(motor_power/rain_power)))
	car.stop_audio()
	check(minimum_margin>=6.0,"engine leads rain by at least 6 dB of weighted loudness at idle, coasting and full load in both cameras (minimum %.1f dB)" % minimum_margin)

# Mean square after two high-pass stages near 400 Hz of playback frequency, a rough stand-in
# for how much quieter low notes sound. A raised pitch moves the content above the cut.
func weighted_power(stream: AudioStreamWAV, pitch: float) -> float:
	var data := stream.data
	var a := exp(-TAU*400.0/(stream.mix_rate*pitch))
	var x1 := 0.0
	var y1 := 0.0
	var z := 0.0
	var y2 := 0.0
	var energy := 0.0
	for offset in range(0,data.size(),2):
		var x := data.decode_s16(offset)/32768.0
		y1 = a*(y1+x-x1)
		x1 = x
		y2 = a*(y2+y1-z)
		z = y1
		energy += y2*y2
	return energy/(data.size()/2)

# Measure the third harmonic relative to the firing note, independent of volume.
func third_harmonic_db(car: Race.Car) -> float:
	var streams := [car.engine_low_voice,car.engine_voice,car.engine_off_voice]
	var real_part := Vector2.ZERO
	var imag_part := Vector2.ZERO
	for voice: AudioStreamPlayer3D in streams:
		var stream := voice.stream as AudioStreamWAV
		var data := stream.data
		var gain := db_to_linear(voice.volume_db)/32768.0
		for frame in range(stream.mix_rate/5):
			var phase := TAU*frame*car.Sound.ENGINE_NOTE/stream.mix_rate
			var value := data.decode_s16(frame*2)*gain
			real_part += Vector2(cos(phase),cos(3.0*phase))*value
			imag_part += Vector2(sin(phase),sin(3.0*phase))*value
	return linear_to_db(Vector2(real_part.y,imag_part.y).length()/Vector2(real_part.x,imag_part.x).length())

func check_driving_audio() -> void:
	var car := race.cars[0]
	var low_air := mean_square(race.wind_voice.stream)
	var upper_air := mean_square(race.fast_wind_voice.stream)
	var powered := car.engine_voice.stream.data as PackedByteArray
	var low := car.engine_low_voice.stream.data as PackedByteArray
	var coast := car.engine_off_voice.stream.data as PackedByteArray
	var exhaust := car.exhaust_voice.stream.data as PackedByteArray
	var minimum_margin := INF
	for view in [0,1]:
		race.profile.options.camera = view
		var previous := -INF
		for speed_kmh in [0,160,220,249,270,295]:
			car.speed = speed_kmh/3.6
			car.launch_at(car.speed)
			race.update_wind()
			if speed_kmh>=220:
				check(race.fast_wind_voice.volume_db>previous,"upper airflow rises at %d km/h in view %d" % [speed_kmh,view])
			previous = race.fast_wind_voice.volume_db
			var wind_power := low_air*pow(db_to_linear(race.wind_voice.volume_db),2)+upper_air*pow(db_to_linear(previous),2)
			for load_value in [0.0,0.5,1.0]:
				car.delivered_load = load_value
				car.update_audio(false,1.0,view==1)
				var on_gain := db_to_linear(car.engine_voice.volume_db)
				var low_gain := db_to_linear(car.engine_low_voice.volume_db)
				var off_gain := db_to_linear(car.engine_off_voice.volume_db)
				var high_gain := db_to_linear(car.exhaust_voice.volume_db)
				var energy := 0.0
				for offset in range(0,powered.size(),2):
					var sample := powered.decode_s16(offset)*on_gain+low.decode_s16(offset)*low_gain+coast.decode_s16(offset)*off_gain+exhaust.decode_s16(offset)*high_gain
					energy += pow(sample/32768.0,2)
				var motor_power := energy/(powered.size()/2)
				minimum_margin = minf(minimum_margin,linear_to_db(sqrt(motor_power/wind_power)))
	check(minimum_margin>=6.0,"engine leads combined wind by at least 6 dB across road speeds, loads and cameras (minimum %.1f dB)" % minimum_margin)
	car.rpm = 4600
	car.delivered_load = 1.0
	car.update_audio(false,1.0)
	var low_harmonic := third_harmonic_db(car)
	car.delivered_load = 0.35
	car.update_audio(false,1.0)
	var part_harmonic := third_harmonic_db(car)
	car.rpm = 7400
	car.delivered_load = 1.0
	car.update_audio(false,1.0)
	var mid_harmonic := third_harmonic_db(car)
	check(low_harmonic>mid_harmonic+6.0,"base tone changes through the rev range: third harmonic %.1f dB low, %.1f dB mid relative to firing note" % [low_harmonic,mid_harmonic])
	check(low_harmonic>part_harmonic+3.0,"opening the throttle strengthens the third harmonic at the same low RPM (partial load %.1f dB)" % part_harmonic)
	car.rpm = 5200
	car.gas = 0.0
	car.delivered_load = 0.0
	car.update_audio(false,1.0)
	car.gas = 0.85
	car.delivered_load = car.gas
	for tick in range(4): car.update_audio(false,1.0/60.0)
	var pickup_level := car.exhaust_voice.volume_db
	car.update_audio(false,1.0)
	var held_level := car.exhaust_voice.volume_db
	car.gas = 0.65
	car.delivered_load = car.gas
	car.update_audio(false,0.05)
	check(pickup_level>held_level+6.0 and car.exhaust_voice.volume_db<held_level-3.0,"collector sharpens on pickup, settles at held throttle and softens on a small lift at fixed RPM")
	car.delivered_load = 1.0
	car.rpm = 6800
	car.update_audio()
	var soft_exhaust := car.exhaust_voice.volume_db
	car.rpm = 9300
	car.update_audio()
	check(car.exhaust_voice.volume_db>soft_exhaust+12,"exhaust harmonics strengthen near the upshift")
	var powered_level := car.engine_voice.volume_db
	car.shift_timer = car.SHIFT_TIME
	car.delivered_load = 0.0
	car.update_audio()
	check(car.engine_voice.volume_db<powered_level-10,"the gear cut drops the powered note within one physics tick")
	car.shift_timer = 0
	check(car.engine_voice.panning_strength==0 and race.cars[1].engine_voice.panning_strength>0,"the driver motor stays centred and rivals keep directional sound")
	car.wheel_grounded[0] = true
	car.wheel_surface[0] = car.CURB
	car.kerb_roughness[0] = 1.0
	car.update_audio(true)
	check(car.curb_voice.playing and not car.impact_voice.playing,"a grounded wheel on the curb rumbles independently of collisions")
	car.wheel_grounded[0] = false
	car.kerb_roughness[0] = 0.0
	car.update_audio(true)
	check(not car.curb_voice.playing,"leaving the curb stops the rumble")
	car.delivered_load = 1
	car.update_audio(false,1)
	var full_spool := car.spool
	car.delivered_load = 0
	car.update_audio(false,car.SHIFT_TIME)
	check(full_spool>0.9 and car.spool<full_spool and car.spool>0.5,"turbo winds down across the shift cut")
	car.wheel_grounded.fill(false)
	race.update_wind()
	var airborne := race.road_voice.volume_db
	car.wheel_grounded.fill(true)
	car.wheel_surface.fill(car.ROAD)
	race.update_wind()
	var paved := race.road_voice.volume_db
	car.wheel_surface.fill(car.GRAVEL)
	race.update_wind()
	check(paved>airborne+30 and race.road_voice.volume_db>paved+5,"rolling sound follows wheel contact and surface")
	car.wheel_surface.fill(car.ROAD)
	car.stop_audio()
	race.profile.options.camera = 0

func begin() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://race_options_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.options.grid_size = 22
	root.add_child(race)
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.grid_size = 22
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.apply_options()
	check_rain_audio()
	check_driving_audio()
	# A fixed start-light hold keeps every run the same.
	race.start_rng.seed = 1
	race.select_circuit("monza",false)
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
	race.menu.step_option("laps")
	check(race.profile.options.laps==8,"the lap setting cycles to the next choice")
	check(quick_race_summary().contains("8 laps"),"the home page shows the chosen lap count")
	while race.profile.options.laps!=1:
		race.menu.step_option("laps")
	check(race.profile.options.qualifying==false,"qualifying is off by default")
	race.menu.step_option("qualifying")
	check(race.profile.options.qualifying==true,"qualifying can be switched on")
	race.menu_command("race")
	check(race.mode=="qualify","Quick Race starts with qualifying when it is on")
	var visible := 0
	for car in race.cars:
		if car.visible: visible += 1
	check(visible==1,"only the player drives in qualifying")
	check(race.cars[0].s<Track.LINE-40,"the qualifying run starts before the line")
	check(race.sun.shadow_enabled,"Standard graphics uses real shadows")
	check(not race.env.glow_enabled and race.get_viewport().msaa_3d==Viewport.MSAA_DISABLED,"Standard graphics keeps MSAA and glow off")
	race.profile.options.detail = 2
	race.apply_options()
	check(race.sun.shadow_enabled and race.env.glow_enabled and race.env.tonemap_mode==Environment.TONE_MAPPER_AGX and race.get_viewport().msaa_3d==Viewport.MSAA_2X,"High graphics adds MSAA, AgX tone mapping and glow")
	check(not race.cars[0].Body.detailed and race.sun.directional_shadow_max_distance==180.0 and race.get_viewport().scaling_3d_scale==1.0,"High graphics keeps Ultra's extras off")
	race.profile.options.detail = 3
	race.apply_options()
	var far_trees := false
	for item in race.track.scenery.drawn:
		if item.material_override==race.track.tree_material and item.visibility_range_end==race.track.FAR_TREES: far_trees = true
	check(race.get_viewport().msaa_3d==Viewport.MSAA_4X and race.env.glow_enabled and race.sun.shadow_enabled \
		and race.sun.directional_shadow_max_distance==race.ULTRA_SHADOW and race.sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,"Ultra graphics adds 4x MSAA and far shadows")
	check(race.get_viewport().scaling_3d_scale==race.ULTRA_SCALE,"Ultra graphics draws the 3D scene above the screen's resolution")
	check(race.cars[0].shell.mesh==race.cars[0].Body.get_detailed_mesh(race.cars[0].team) and race.cars[0].tyre_mesh.radial_segments==32,"Ultra graphics draws the detailed car")
	var wheels_match := true
	for car in race.cars:
		for w in car.spin_nodes.size():
			var spinner: Node3D = car.spin_nodes[w]
			if spinner.get_child(0).mesh!=(race.cars[0].tyre_mesh if w<2 else race.cars[0].rear_tyre_mesh) or spinner.get_child(1).material_override!=car.wheel_finish or spinner.get_child(1).mesh!=(car.hub_mesh if car.MOUNTS[w].x>0 else car.opposite_hub_mesh):
				wheels_match = false
	check(wheels_match and race.cars.size()==22,"Ultra switches all 22 cars to shared wheels with separate brakes and tyre markings")
	check(far_trees or race.track.scenery.drawn.all(func(item): return item.material_override!=race.track.tree_material),"Ultra graphics draws detailed trees farther out")
	race.profile.options.detail = 0
	race.apply_options()
	check(not race.sun.shadow_enabled and not race.env.glow_enabled,"Low graphics casts no sun shadows")
	race.profile.options.detail = 1
	race.apply_options()
	check(race.camera.global_position.distance_to(race.cars[0].global_position)>5,"the chase camera starts behind the car")
	race.toggle_camera()
	var nose := Race.DrivingView.Mount.NOSE
	var eye: Vector3 = race.cars[0].global_transform*Race.DrivingView.EYES[nose]
	check(race.profile.options.camera==nose and race.camera.global_position.is_equal_approx(eye),"the camera button switches to the nose view")
	race.toggle_camera()
	check(race.profile.options.camera==2,"the next view is inside the cockpit")
	race.toggle_camera()
	check(race.profile.options.camera==3,"the next view is above the helmet")
	race.toggle_camera()
	check(race.profile.options.camera==0 and race.camera.global_position.distance_to(race.cars[0].global_position)>5,"the fourth press returns to the chase view")
	race.menu.step_option("field_of_view")
	race.update_camera(1.0,true)
	check(race.camera.fov==66 and race.menu.shown_value("field_of_view")=="66 degrees","the menu changes the fixed driving angle")
	race.menu.step_option("field_of_view",-1)
	if OS.get_cmdline_user_args().has("settings_only"):
		print("Settings failures ",failures)
		quit(1 if failures else 0)
		return
	physics_frame.connect(step)

func quick_race_summary() -> String:
	for item in race.menu.column.find_children("*","Label",true,false):
		if item.get_meta("key","")=="quick_summary": return item.text
	return ""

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
			check(race.grid_order.size()==race.cars.size() and race.cars.size()==22,"qualifying orders all 22 drivers")
			check(race.menu.find_row("start_race")!=null,"the qualifying result offers Start race")
			var place := race.grid_order.find(0)
			race.menu_command("start_race")
			check(race.mode=="race" and race.race_laps==1,"the race starts with the chosen one lap")
			var furthest := race.cars[0]
			var nearest := race.cars[0]
			for car in race.cars:
				if car.s>furthest.s: furthest = car
				if car.s<nearest.s: nearest = car
			check(furthest==race.cars[race.grid_order[0]],"the fastest qualifier starts on pole")
			check(nearest==race.cars[race.grid_order[-1]],"the slowest qualifier starts at the back")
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
			check(most_lights==race.hud.lights.size(),"all shift lights come on before an upshift")
			axes(0,0,0)
			phase = "settle"
			ticks = 0
		elif ticks>LIMIT_TICKS:
			check(false,"the one-lap race finishes within %d s" % (LIMIT_TICKS/60))
			quit(1)
	elif phase=="settle":
		# The result is recorded once every car has finished, or 60 s after the player's finish.
		if not race.profile.last_race.is_empty() or ticks>60*90:
			check(race.profile.last_race.contains("1 lap "),"the race summary names the lap count")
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
	elif phase=="slide":
		var launching := ticks<60*6
		# A short lift at high revs before the turn.
		var lifting := ticks>60*5.3 and ticks<60*5.8
		# Full lock to the left: the pit lane, which is paved, runs on the right of the straight.
		axes(0.0 if launching else -1.0,0.0 if lifting else 1.0,0.0)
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
			race.menu.step_option("weather")
			check(race.profile.options.weather==1 and race.wet,"Weather switches to rain")
			check(quick_race_summary().contains("Rain"),"the main menu shows the rain choice")
			print("Planned rival lap at Monza: dry ",snappedf(dry_plan,0.01)," s, wet ",snappedf(race.track.estimate_lap(),0.01)," s")
			# Monza is mostly straights, where the wet road costs little.
			check(race.track.estimate_lap()>dry_plan*1.05,"rivals plan slower laps in the rain")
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
			print("panel after 8 s on a wet road: ",race.hud.condition_label.text,", station ",roundi(race.cars[0].s),", lane ",snappedf(race.cars[0].lane,0.1))
			check(race.hud.condition_label.text.begins_with("RAIN"),"the HUD shows rain")
			race.menu_command("home")
			race.menu.step_option("weather")
			check(race.profile.options.weather==2,"Weather offers random rain")
			axes(0,0,0)
			quit(1 if failures else 0)
