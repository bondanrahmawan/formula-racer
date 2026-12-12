extends SceneTree

# The polish features on all circuits and in every mode: the racing-line guide, start
# lights and reaction time, live gaps and the lap delta, the driving school, the speed view
# and camera shake, sparks from contact, the driver's name and car colour, rival name tags,
# the menu showroom, music, crowd and wind. Only a test profile file of its own is written.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const Guide := preload("res://src/race/racing_guide.gd")
const TEST_FILE := "user://polish_test_driver.cfg"
const LIMIT_TICKS := 60*420
var race: Race
var failures := 0
var phase := "showroom"
var ticks := 0
var showroom_start := Vector3.ZERO
var lamp_counts: Array[int] = []
var gantry_lit := 0
var tags_seen := false
var fastest_fov := 0.0
var fastest_speed := 0.0
var gaps_seen := ""
var bursts_before := 0
var deltas_seen := 0
var delta_label_seen := false
var school_step := 0
var launch_speed := -1.0

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func axes(steer: float, gas: float, brake: float) -> void:
	for pair in [[JOY_AXIS_LEFT_X,steer],[JOY_AXIS_TRIGGER_RIGHT,gas],[JOY_AXIS_TRIGGER_LEFT,brake]]:
		var event := InputEventJoypadMotion.new()
		event.axis = pair[0]
		event.axis_value = pair[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func drive_player() -> void:
	var command := race.rival_input(race.cars[0])
	axes(command.x,command.y,command.z)

func buttons() -> Array:
	return Array(race.menu.captions())

func begin() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://polish_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	root.add_child(race)
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.profile.best_laps.clear()
	race.profile.best_traces.clear()
	race.profile.school_best.clear()
	race.profile.driver_name = ""
	# Hard rivals plan with the same grip as the player's plan, so the test driver can pass.
	race.profile.options.rival_skill = 2
	race.profile.options.laps = 1
	race.apply_options()
	race.start_rng.seed = 1
	race.set_weather(false)
	race.select_circuit("monza",false)
	if OS.get_cmdline_user_args().has("menu_only"):
		check_menu_pages()
		print("Menu failures: ",failures)
		quit(1 if failures else 0)
		return
	check_profile()
	check_sounds()
	check_circuits()
	check_guide()
	check_menu_pages()
	race.menu_command("home")
	check(race.cars.slice(1).all(func(car: Node3D) -> bool: return not car.visible) and race.cars[0].visible,"the menu shows the player's car alone")
	check(race.camera.global_position.distance_to(race.cars[0].global_position)<9.0,"the menu camera looks at the car from close by")
	check(race.music_wanted,"menu music plays on the main menu")
	showroom_start = race.camera.global_position
	physics_frame.connect(step)

func check_profile() -> void:
	check(Profile.clean_name("  Ana\tMaria Lopez Garcia ")=="AnaMaria Lop","names keep printable characters and at most 12 of them")
	check(Profile.clean_name("\n ")=="","a blank name stays empty")
	check(not Profile.valid_trace(PackedFloat32Array([0.0,1.0,0.5])),"a lap trace that runs backwards is ignored")
	var saved := Profile.new()
	saved.file = TEST_FILE
	saved.driver_name = "Ana"
	saved.options.team = 3
	saved.options.racing_line = 1
	var trace := PackedFloat32Array()
	for k in range(40): trace.append(k*0.2)
	saved.best_traces["monza"] = trace
	saved.school_best["spa"] = [12.5,0.0,141.25]
	# The 2026 hybrid's records are kept apart from the engine-only car's.
	saved.circuit = "monza"
	saved.best = 81.0
	saved.options.hybrid = true
	saved.best = 70.5
	saved.best_traces[saved.record_key("monza")] = trace
	saved.options.hybrid = false
	saved.save_driver()
	var loaded := Profile.new()
	loaded.file = TEST_FILE
	loaded.load_driver()
	check(loaded.driver_name=="Ana" and loaded.shown_name()=="Ana","the driver's name is saved")
	check(loaded.options.team==3 and loaded.options.racing_line==1,"team and racing line are saved")
	check(loaded.best_traces.get("monza",PackedFloat32Array())==trace,"the personal-best lap trace is saved")
	loaded.circuit = "monza"
	var engine_best := loaded.best
	loaded.options.hybrid = true
	check(engine_best==81.0 and loaded.best==70.5 and loaded.best_traces.get(loaded.record_key("monza"),PackedFloat32Array())==trace,"the hybrid's best lap and trace are saved apart from the engine-only car's")
	loaded.options.hybrid = false
	loaded.circuit = "spa"
	check(loaded.school_times()==[12.5,0.0,141.25],"driving-school best times are saved per circuit")
	for suffix in ["",".bak",".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE+suffix))

func check_sounds() -> void:
	var music := Sound.music_sample()
	check(music.loop_mode==AudioStreamWAV.LOOP_FORWARD and music.data.size()==Sound.RATE*8*2,"the menu music is an 8 s loop")
	var crowd := Sound.crowd_sample()
	var wind := Sound.wind_sample()
	check(crowd.loop_mode==AudioStreamWAV.LOOP_FORWARD and wind.loop_mode==AudioStreamWAV.LOOP_FORWARD,"crowd and wind sounds loop")
	# The first and last samples of a loop meet without a jump.
	for clip in [music,crowd,wind]:
		var first: int = clip.data.decode_s16(0)
		var last: int = clip.data.decode_s16(clip.data.size()-2)
		check(absi(first-last)<6000,"a loop joins without a click (%d to %d)" % [last,first])

func check_circuits() -> void:
	for id in Profile.CIRCUITS.keys():
		race.select_circuit(id,false)
		race.build_challenges()
		var corners := race.track.slow_corners(race.player_plan)
		var ordered := true
		for challenge in race.challenges:
			if challenge.finish<=challenge.start or challenge.target<=0: ordered = false
		print(id,": ",corners.size()," slow corners, school targets ",race.challenges.map(func(c: Dictionary) -> float: return c.target)," s")
		check(corners.size()>=3,"%s has slow corners for the school" % id)
		check(race.challenges.size()==3 and ordered,"%s has three school challenges with targets" % id)
		check(race.track.crowd_spots.size()>=1 and race.crowd_voices.size()==race.track.crowd_spots.size(),"%s has a crowd by the stands" % id)
		check(race.track.start_lamps.size()==5,"%s has five start lights on the gantry" % id)
		check(race.guide.mesh!=null and race.guide.visible,"%s draws the racing line" % id)

	race.select_circuit("monza",false)

func check_guide() -> void:
	var rival_lap := race.track.estimate_lap()
	var plan := race.track.speed_plan(0.9,0.84)
	check(is_equal_approx(rival_lap,race.track.estimate_lap()),"the player's plan leaves the rivals' plan unchanged")
	var kinds := Guide.classify(race.track,plan)
	var counts := [0,0,0]
	for kind in kinds: counts[kind] += 1
	print("Racing line at Monza: accelerate ",counts[0]*2," m, corner ",counts[1]*2," m, brake ",counts[2]*2," m")
	check(counts[0]>0 and counts[1]>0 and counts[2]>0,"the line shows accelerating, cornering and braking")
	# The braking part begins before the first corner's boards and ends before its apex.
	var corner: float = race.track.slow_corners(plan)[0]
	var braking_before := false
	for back in range(10,120,2):
		if kinds[floori(fposmod(corner-back,race.track.length_m)/Track.STEP)]==2: braking_before = true
	check(braking_before,"the line is red on the way into the first corner")
	var full := race.guide.mesh.get_faces().size()
	race.profile.options.racing_line = 1
	race.apply_options()
	check(race.guide.mesh!=null and race.guide.mesh.get_faces().size()<full,"Braking shows only the braking and cornering parts")
	race.profile.options.racing_line = 0
	race.apply_options()
	check(not race.guide.visible,"the racing line can be switched off")
	race.profile.options.racing_line = 2
	race.apply_options()
	var dry_faces := race.guide.mesh.get_faces().size()
	race.set_weather(true)
	race.refresh_guide()
	var wet_kinds := Guide.classify(race.track,race.player_plan)
	var wet_brake := 0
	for kind in wet_kinds:
		if kind==2: wet_brake += 1
	check(wet_brake>counts[2],"braking zones are longer in the rain")
	race.set_weather(false)
	race.refresh_guide()
	check(race.guide.mesh.get_faces().size()==dry_faces,"the dry line comes back")

func check_menu_pages() -> void:
	var menu := race.menu
	menu.show_page("settings")
	var options_by_category := {"driving_aids":"Racing line    Full","graphics":"Camera shake    On",
		"hud":"Rival name tags    On","audio":"Menu music    40%"}
	for category: String in options_by_category:
		menu.find_row(category).pressed.emit()
		var title: String = options_by_category[category]
		check(buttons().has(title),"Settings offers "+title)
		menu.back()
	race.menu.show_page("driver")
	check(race.menu.column.get_children().any(func(item: Node) -> bool: return item is LineEdit),"the Driver page takes a name")
	race.menu.show_page("teams")
	check(buttons().has("McLaren") and buttons().has("Cadillac"),"the team picker offers the team cars")
	menu.show_page("home")
	menu.find_row("more").pressed.emit()
	check(buttons().any(func(text: String) -> bool: return text.begins_with("Driving school")),"More ways to drive offers the driving school")
	menu.back()
	check_menu_structure()
	race.profile.options.team = 2
	race.apply_options()
	check(race.cars[0].paint_material.albedo_color==Color(Profile.Teams.BASE[2]),"the selected team supplies the player's car")
	check(race.team_ids.count(2)==1,"rivals represent other teams")
	race.profile.driver_name = "Ana"

# Quick Race and its options are adjacent. Choice rows step both ways in place and Back
# returns to the row that opened the page.
func check_menu_structure() -> void:
	var menu := race.menu
	var keys := menu.rows().map(func(item: Button) -> String: return item.get_meta("key"))
	check(keys==["race","circuit","race_options","championship","championship_details","trial","more","online","garage","driver","settings","credits","quit"],"the main menu keeps launch actions and destinations in a stable order")
	menu.find_row("race_options").grab_focus()
	menu.find_row("race_options").pressed.emit()
	check(menu.page=="race_options","Race options opens its own page")
	var laps: int = race.profile.options.laps
	var row: Button = menu.find_row("laps")
	row.grab_focus()
	menu.step_row(row,1)
	check(race.profile.options.laps==Profile.LAP_CHOICES[(Profile.LAP_CHOICES.find(laps)+1)%Profile.LAP_CHOICES.size()] and menu.find_row("laps")==row and row.has_focus(),"a choice steps forward in place, keeping focus")
	menu.step_row(row,-1)
	check(race.profile.options.laps==laps and menu.row_text(row)=="Race laps    %d" % laps,"a choice steps back")
	check(menu.help.text.contains("championship round"),"the help line explains the focused choice")
	check(is_equal_approx(menu.stepped([0.05,0.12,0.20,0.30],0.15,1),0.20) and is_equal_approx(menu.stepped([0.05,0.12,0.20,0.30],0.15,-1),0.12) and is_equal_approx(menu.stepped([0.05,0.12,0.20,0.30],0.35,1),0.05),"a saved value between the choices steps to the nearest one that way")
	menu.back()
	check(menu.page=="home" and menu.row_text(root.gui_get_focus_owner()).begins_with("Race options"),"Back returns to the row that opened the page")
	menu.show_page("settings")
	var categories := menu.rows().map(func(item: Button) -> String: return item.get_meta("key"))
	check(categories==["driving_aids","controls","audio","graphics","hud","back"],"Settings offers five category pages")
	check(menu.find_row("rival_skill")==null,"rival skill sits with the race options")
	menu.show_page("setup")
	check(menu.find_row("back")!=null,"the Car setup page has a Back row")
	menu.show_page("home")

func step() -> void:
	ticks += 1
	match phase:
		"showroom": showroom_step()
		"lights": lights_step()
		"trial": trial_step()
		"school": school_step_tick()

func showroom_step() -> void:
	if ticks==30:
		check(race.camera.global_position.distance_to(showroom_start)>0.01,"the menu camera circles the car while the game is paused")
		race.menu_command("race")
		check(race.mode=="race" and not race.music_wanted and race.ambience_on,"a race stops the menu music and starts the crowd and wind")
		check(race.countdown_total>=3.2 and race.countdown_total<=4.2,"the lights stay on for a random hold of 0.2 to 1.2 s")
		phase = "lights"
		ticks = 0

func lights_step() -> void:
	var player := race.cars[0]
	if race.countdown>0:
		lamp_counts.append(race.lit_lamps())
		if lamp_counts.size()==2:
			print("Start banner: ",race.hud.signal_label.text)
			check(race.hud.signal_label.text==race.air_report and race.air_report.begins_with("Air ") and race.air_report.contains("°C"),"the start banner gives the air temperature and wind while the lights count down")
		var lit := 0
		for lamp in race.track.start_lamps:
			if lamp.material_override==race.track.lamp_lit: lit += 1
		gantry_lit = maxi(gantry_lit,lit)
		axes(0,0,0)
		return
	if race.elapsed<0.3:
		if lamp_counts.size()>0 and lamp_counts[-1]!=-1:
			var rising := true
			for k in range(1,lamp_counts.size()):
				if lamp_counts[k]<lamp_counts[k-1]: rising = false
			check(rising and lamp_counts.min()==0 and lamp_counts.max()==5,"the five lights come on one by one")
			check(lamp_counts.count(5)>=12,"all five stay on before they go out")
			check(gantry_lit==5,"the lights on the gantry follow the HUD")
			check(race.lit_lamps()==0 and race.hud.start_panel.visible,"all lights go out at the start")
			lamp_counts.append(-1)
		axes(0,0,0)
		return
	drive_player()
	# Ticks since the lights went out.
	var since := roundi(race.elapsed*60.0)
	if since==25:
		print("Reaction ",snappedf(race.reaction,0.01)," s")
		check(race.reaction>=0.29 and race.reaction<0.35 and race.message.begins_with("Reaction"),"the reaction time from lights out to throttle is shown")
	fastest_fov = maxf(fastest_fov,race.fov_now)
	fastest_speed = maxf(fastest_speed,race.cars[0].speed)
	for tag in race.name_tags:
		if tag.visible: tags_seen = true
	if since==300:
		gaps_seen = race.hud.gap_label.text
		print("Gaps at 5 s: ",gaps_seen.replace("\n"," / "))
		var last := race.ordered_grid().find(0)==race.cars.size()-1
		check(race.hud.gap_panel.visible and (gaps_seen.contains("AHEAD") or gaps_seen.contains("LEADING")) and (gaps_seen.contains("BEHIND") or last),"the HUD shows the gaps ahead and behind")
		var seconds := gaps_seen.split("\n")[0].split("    ")
		if gaps_seen.contains("AHEAD"): check(float(seconds[2].trim_suffix(" S"))>=0 and float(seconds[2].trim_suffix(" S"))<10,"the gap ahead is a plausible number of seconds")
		# For one reading, count the nearest car behind (or, with none behind, the car ahead) as
		# 15 m behind the player: the gap behind is then the time the player took over those 15 m.
		var order := race.ordered_grid()
		var place := order.find(0)
		var other := race.cars[order[place+1]] if place+1<order.size() else race.cars[order[place-1]]
		var kept := other.s
		other.s = race.cars[0].s-15.0
		var reading := race.live_gaps()
		other.s = kept
		var behind_line := Array(reading.split("\n")).filter(func(row: String) -> bool: return row.begins_with("BEHIND"))
		var expected := 15.0/maxf(race.cars[0].speed,1.0)
		print("Gap with a car 15 m behind: ",reading.replace("\n"," / "),"    expected about ",snappedf(expected,0.01)," s")
		check(behind_line.size()==1 and absf(float(str(behind_line[0]).split("    ")[2].trim_suffix(" S"))-expected)<0.3,"the gap behind is the time the player took over the distance between them")
	if since==365:
		check(race.start_reported and race.message.begins_with("Start"),"the places gained or lost at the start are shown")
	if since==720:
		# The chase view is 65 degrees at rest and widens by up to 10 degrees with speed; it eases
		# toward its target, so it may trail the top speed by a little.
		var wanted_fov := 65.0+10.0*clampf((fastest_speed-18.0)/52.0,0.0,1.0)
		print("Widest view ",snappedf(fastest_fov,0.1)," degrees at up to ",snappedf(fastest_speed*3.6,1)," km/h (",snappedf(wanted_fov,0.1)," expected)")
		check(fastest_speed>30.0 and fastest_fov>66.5 and absf(fastest_fov-wanted_fov)<1.0,"the view widens with speed")
		check(tags_seen,"rival names float over nearby cars")
		race.profile.options.name_tags = false
		race.update_tags()
		check(race.name_tags.all(func(tag: Label3D) -> bool: return not tag.visible),"rival name tags can be switched off")
		race.profile.options.name_tags = true
		player.impact = 1.0
		race.update_camera(1.0/60.0,false)
		check(race.shake_offset.length()>0.05,"a hard impact shakes the camera")
		race.profile.options.camera_shake = false
		race.update_camera(1.0/60.0,false)
		check(race.shake_offset==Vector3.ZERO,"camera shake can be switched off")
		race.profile.options.camera_shake = true
		player.impact = 0.0
		# A rival slows in front of the player, who keeps full throttle into it.
		bursts_before = race.effects.bursts
		var station := player.s+12.0
		var rival := race.cars[1]
		rival.place(race.track.road(station,player.lane),race.track.direction(station),station,player.lane)
		rival.linear_velocity = race.track.direction(station)*8.0
		player.linear_velocity = race.track.direction(player.s)*30.0
	if since>720 and since<840:
		axes(0,1,0)
	if since==840:
		print("Spark bursts from the contact: ",race.effects.bursts-bursts_before,", with debris: ",race.effects.debris_bursts)
		check(race.effects.bursts>bursts_before,"a hard hit throws sparks")
		check(race.effects.debris_bursts>0,"a hard hit throws pieces of carbon")
		var before := race.effects.bursts
		race.contact_burst(race.cars[2],3.0,player)
		check(race.effects.bursts==before,"a light touch throws no sparks")
		race.contact_burst(race.cars[3],9.0,player)
		race.contact_burst(race.cars[3],9.0,player)
		check(race.effects.bursts==before+1,"one touch throws one burst")
		race.clocks[0].finished_at = race.elapsed
		race.update_results()
		check(race.menu.report.contains("Ana"),"the driver's name appears in the results")
		race.menu_command("home")
		race.profile.best_laps.clear()
		race.profile.best_traces.clear()
		race.menu_command("trial")
		check(race.countdown_total==3.0,"Time Trial keeps a fixed three-second start")
		phase = "trial"
		ticks = 0
	if ticks>LIMIT_TICKS: fail("the race phase ends within %d s" % (LIMIT_TICKS/60))

func trial_step() -> void:
	drive_player()
	if not is_nan(race.delta):
		deltas_seen += 1
		if race.hud.gap_label.text.begins_with("DELTA"): delta_label_seen = true
	if race.clocks[0].lap>=3:
		var trace: PackedFloat32Array = race.profile.best_traces.get("monza",PackedFloat32Array())
		print("Best-lap trace: ",trace.size()," points; delta shown on ",deltas_seen," ticks; laps ",race.clocks[0].last_lap," and best ",race.clocks[0].session_best)
		check(trace.size()>=floori(race.track.length_m/race.TRACE_BIN)-2 and Profile.valid_trace(trace),"a personal-best lap saves its trace")
		check(absf(trace[trace.size()-1]-race.profile.best)<1.0,"the trace ends near the lap time")
		check(deltas_seen>60*20 and delta_label_seen,"the second lap shows the delta to the best lap")
		# Telemetry: the personal-best lap keeps the car data, it survives a reload, and the
		# Time Trial results draw it as a graph.
		var data: Dictionary = race.profile.best_telemetry.get("monza",{})
		var valid := Race.Telemetry.valid(data,race.track.length_m)
		var fastest := 0.0
		var braked := 0.0
		var cornering := 0.0
		if valid:
			for value in data.speed: fastest = maxf(fastest,value)
			for value in data.brake: braked = maxf(braked,value)
			for value in data.lateral_g: cornering = maxf(cornering,absf(value))
		print("Best-lap telemetry: ",Race.Telemetry.samples(data)," samples; top speed ",snappedf(fastest*3.6,0.1)," km/h, most brake ",snappedf(braked,0.01),", most lateral ",snappedf(cornering,0.01)," g")
		check(valid and fastest>40.0 and braked>0.3 and cornering>1.0,"a personal-best lap saves its telemetry: speed, brake and cornering")
		# The race here saves nothing; a test profile of its own writes the file and reads it back.
		var writer := Profile.new()
		writer.file = TEST_FILE
		writer.best_telemetry["monza"] = data
		var written := writer.save_telemetry()
		var reloaded := Profile.new()
		reloaded.file = TEST_FILE
		reloaded.load_telemetry()
		check(written and Race.Telemetry.valid(reloaded.best_telemetry.get("monza"),race.track.length_m),"the personal-best telemetry is read back from its file")
		for suffix in ["",".new"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(writer.telemetry_file()+suffix))
		var graph := race.telemetry_graph()
		check(not graph.is_empty() and (graph.planned as PackedFloat32Array).size()==Race.Telemetry.samples(graph.best),"the Time Trial graph has the best lap and the planned speed")
		race.menu.mode = "trial"
		race.menu.graph = graph
		race.menu.show_page("results")
		check(race.menu.column.get_children().any(func(item: Node) -> bool: return item is Race.Menu.TelemetryGraph),"the results page draws the telemetry graph")
		# Against a personal best 0.2 s slower at every mark, the graph's time line sits 0.2 s ahead.
		check((graph.delta as PackedFloat32Array).is_empty(),"without a personal best the graph has no time line")
		var kept_reference := race.trial_reference
		race.trial_reference = PackedFloat32Array()
		for value in race.session_trace: race.trial_reference.append(value+0.2)
		var against := race.telemetry_graph()
		var gaps: PackedFloat32Array = against.delta
		check(gaps.size()==race.session_trace.size() and gaps.size()>10 and absf(gaps[gaps.size()/2]+0.2)<0.001,"the graph's time line is the session best's time minus the personal best's")
		race.menu.graph = against
		race.menu.show_page("results")
		check(race.menu.column.get_children().any(func(item: Node) -> bool: return item is Race.Menu.TelemetryGraph and item.custom_minimum_size.y>250),"the graph grows a panel for the time line")
		race.trial_reference = kept_reference
		# Samples fall exactly on each 2 m mark: between ticks at 1 m (10 m/s) and 3 m (20 m/s)
		# the 2 m sample reads 15 m/s.
		var recorder := Race.Telemetry.new()
		var probe := race.cars[0]
		var kept_speed := probe.speed
		probe.speed = 10.0
		recorder.record(probe,1.0,-1.0)
		probe.speed = 20.0
		recorder.record(probe,3.0,1.0)
		probe.speed = kept_speed
		var sampled: PackedFloat32Array = recorder.lap.speed
		print("Telemetry samples between ticks: ",sampled)
		check(sampled.size()==2 and is_equal_approx(sampled[0],10.0) and is_equal_approx(sampled[1],15.0),"telemetry samples are interpolated to each 2 m mark")
		race.menu_command("home")
		race.menu_command("school_menu")
		check(race.menu.page=="school" and buttons().filter(func(text: String) -> bool: return text.contains("target")).size()==3,"the school page lists three challenges with targets")
		race.menu_command("school_0")
		phase = "school"
		ticks = 0
	elif ticks>LIMIT_TICKS: fail("two Time Trial laps end within %d s" % (LIMIT_TICKS/60))

func school_step_tick() -> void:
	var results := race.menu.visible and race.menu.page=="results"
	if not results:
		if race.countdown>0: axes(0,0,0)
		else: drive_player()
		if school_step==0 and roundi(race.elapsed*60.0)==60:
			var before := race.cars[0].global_position
			race.recover(0)
			race.open_pause()
			check(race.cars[0].global_position==before and not buttons().has("Return car to track"),"a school challenge has no return to the track")
			race.menu_command("resume")
		if school_step==1 and race.countdown<=0 and launch_speed<0:
			launch_speed = race.cars[0].speed
			print("Rolling start at ",snappedf(launch_speed*3.6,0.1)," km/h, planned ",snappedf(race.challenges[1].speed*3.6,0.1))
			check(absf(launch_speed-race.challenges[1].speed)<1.5,"a rolling challenge starts at its planned speed")
		if school_step==1 and race.elapsed>2.0:
			var car := race.cars[0]
			car.global_position = race.track.road(car.s,11.5)+Vector3.UP*0.3
	else:
		axes(0,0,0)
		print("School challenge ",race.school_index+1,": ",race.menu.summary,"    ",race.menu.report.replace("\n"," / "))
		match school_step:
			0:
				check(race.menu.summary.begins_with("Passed"),"the first-corner challenge is passed by a driver on the plan")
				check(race.profile.school_times()[0]>0,"the challenge time is kept as the best")
				check(buttons().has("Next challenge") and buttons().has("Retry") and root.gui_get_focus_owner()==race.menu.find_row("school_next"),"a pass focuses the next challenge and offers a retry")
				race.menu_command("school_next")
			1:
				check(race.menu.summary.begins_with("Off the track"),"leaving the track ends a challenge")
				check(race.profile.school_times()[1]==0,"a failed run keeps no time")
				check(root.gui_get_focus_owner()==race.menu.find_row("restart"),"a failed run focuses Retry")
				race.menu_command("school_2")
			2:
				check(race.menu.summary.begins_with("Passed"),"the clean-lap challenge is passed by a driver on the plan")
				check(not buttons().has("Next challenge"),"the last challenge offers no next one")
				race.menu_command("home")
				check(race.music_wanted and not race.ambience_on,"the main menu brings the music back and stops the crowd")
				quit(1 if failures else 0)
				return
		school_step += 1
		ticks = 0
	if ticks>LIMIT_TICKS: fail("the school challenge ends within %d s" % (LIMIT_TICKS/60))

func fail(description: String) -> void:
	check(false,description)
	quit(1)
