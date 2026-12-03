extends Node3D

const Track := preload("res://track.gd")
const COURSE_SCRIPTS := {"cima":Track, "monza":preload("res://monza.gd"), "spa":preload("res://spa.gd"), "suzuka":preload("res://suzuka.gd"), "imola":preload("res://imola.gd"), "interlagos":preload("res://interlagos.gd"), "silverstone":preload("res://silverstone.gd")}
const Car := preload("res://car.gd")
const Sound := preload("res://motor_sound.gd")
const Display := preload("res://race_display.gd")
const Effects := preload("res://driving_effects.gd")
const PAINT := ["#e86643","#ffce58","#2f9597","#d8e7ea","#5661a2","#9c425b"]
var track: Track
var cars: Array[Car] = []
var camera := Camera3D.new()
var hud := Display.new()
var countdown := 3.0
var elapsed := 0.0
var finished := false
var results := {}
var input_steer := 0.0
var camera_direction := Vector3.FORWARD
var frozen_result := 0
var effects := Effects.new()
var sun := DirectionalLight3D.new()
var shadow_pads: Array[MeshInstance3D] = []
# Controller vibration in use: weak (high-frequency) and strong (low-frequency) motor, 0 to 1.
var rumble := Vector2.ZERO
var rumble_sent := Vector2.ZERO
var rumble_age := 0
# The nose camera sits above the front of the cockpit and looks along the car.
const NOSE_EYE := Vector3(0,0.98,0.45)

const Profile := preload("res://driver_profile.gd")
const Menu := preload("res://race_menu.gd")
const Timing := preload("res://lap_timing.gd")
# Quick Race length, set from Settings when a race starts.
var race_laps := 3
# Qualifying: drivers by grid position from pole, and each driver's time (0 means no time).
var grid_order: Array[int] = []
var qualifying_times := {}
var qualifying_rng := RandomNumberGenerator.new()
# A clean rival lap takes this much longer than the planned lap; measured on all four circuits.
const RIVAL_LAP_FACTOR := 1.03
# Race condition: fuel burnt and tyre wear per lap at racing speed, whatever the circuit's
# length, so that longer races end on heavier-worn tyres and start heavier.
const FUEL_PER_LAP_KG := 6.0
const WEAR_PER_LAP := 0.10
# Penalties: seconds added to the race time, and how many times off the track earn the first.
const PENALTY_SECONDS := 5.0
const STRIKES_BEFORE_PENALTY := 3
# Championship: a round is in progress, which round it is, and whether its points are counted.
var championship := false
var current_round := 0
var awarded := false
var judged := {}
# Weather for the current session; "Random" rain comes up this often.
var wet := false
const RAIN_CHANCE := 0.35
var env: Environment
var air: ProceduralSkyMaterial
var rain := CPUParticles3D.new()
var rain_voice := AudioStreamPlayer.new()
# Each driver's share of the planned speed; the player's entry is unused.
const PACE := [1.0,0.995,1.015,0.985,1.008,1.0]
# Rival skill levels: share of the car's measured grip and braking, and random pace change per lap.
const SKILL_GRIP := [0.72,0.82,0.90,0.95]
const SKILL_BRAKING := [0.66,0.76,0.84,0.90]
const SKILL_WOBBLE := [0.025,0.015,0.008,0.004]
var rival_bias := PackedFloat32Array([0,0,0,0,0,0])
var lap_pace := PackedFloat32Array([1,1,1,1,1,1])
var defended := PackedInt32Array([-1,-1,-1,-1,-1,-1])
var pace_rng := RandomNumberGenerator.new()
var planned_skill := -1
const DRIVERS := ["You","Sol","Vale","Reed","Luca","Mika"]
var profile := Profile.new()
var menu := Menu.new()
var clocks: Array[Timing] = []
var mode := "race"
var session_active := false
var message := ""
var message_until := 0.0
var final_saved := false
var classification_clock := 0.0
const Guide := preload("res://racing_guide.gd")
var guide := Guide.new()
var guide_key := ""
# The player's own speed plan, for the racing-line guide and the driving-school targets.
const PLAYER_GRIP := 0.90
const PLAYER_BRAKING := 0.84
var player_plan := PackedFloat32Array()
# Start lights: a lamp lights every LAMP_STEP seconds; in a race or sprint all five then stay
# lit for a random hold before they go out together.
const LAMP_STEP := 0.5
var countdown_total := 3.0
var start_rng := RandomNumberGenerator.new()
var reaction := -1.0
var throttle_at_out := false
var start_place := 0
var start_reported := true
# Live timing: each car's race time at every GAP_BIN metres of its distance, and the
# player's lap time at every TRACE_BIN metres of the lap, compared with the best lap.
const GAP_BIN := 5.0
const TRACE_BIN := 10.0
var passes: Array[PackedFloat32Array] = []
var lap_trace := PackedFloat32Array()
var session_trace := PackedFloat32Array()
var trace_lap := -1
var delta := NAN
# Camera: the view widens with speed; curbs, grass and impacts shake it.
var fov_now := 65.0
var shake_time := 0.0
var shake_offset := Vector3.ZERO
# Driving school: the challenges on the selected circuit and the one being driven. A target
# is the player's planned time with this much to spare.
const SCHOOL_MARGIN := 1.12
var challenges: Array[Dictionary] = []
var school_index := 0
# Pairs of cars, or a car and a barrier, that threw sparks, with the time, so one touch throws one burst.
var spark_pairs := {}
# Rival name tags, the menu showroom, menu music, crowd and wind.
var name_tags: Array[Label3D] = []
var orbit := 0.6
var showroom_clock := 0.0
var music_voice := AudioStreamPlayer.new()
var wind_voice := AudioStreamPlayer.new()
var crowd_voices: Array[AudioStreamPlayer3D] = []
var crowd_stream: AudioStreamWAV

func _ready() -> void:
	profile.load_driver()
	qualifying_rng.randomize()
	start_rng.randomize()
	load_circuit()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	air = ProceduralSkyMaterial.new()
	sky.sky_material = air
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	build_rain()
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-48,-31,0)
	sun.light_energy = 1.05
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 140
	sun.shadow_bias = 0.06
	add_child(sun)
	add_child(effects)
	add_child(guide)
	var sounds := {"engine":Sound.engine_sample(true),"engine_off":Sound.engine_sample(false),"shift":Sound.shift_sample(),"pop":Sound.pop_sample(),"tires":Sound.tire_sample(),"impact":Sound.impact_sample()}
	for color: String in PAINT:
		var car := Car.new()
		car.setup(Color(color),sounds)
		add_child(car)
		car.pace = PACE[cars.size()]
		car.touched.connect(judge_contact.bind(car))
		car.struck.connect(contact_burst.bind(car))
		cars.append(car)
		if cars.size()>1:
			var tag := Label3D.new()
			tag.text = str(DRIVERS[cars.size()-1]).to_upper()
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.no_depth_test = true
			tag.font_size = 44
			tag.pixel_size = 0.011
			tag.outline_size = 10
			tag.modulate = Color("#fff2d2")
			tag.outline_modulate = Color("#132c30")
			tag.position = Vector3(0,1.75,0)
			tag.visible = false
			car.add_child(tag)
			name_tags.append(tag)
		var shadow := MeshInstance3D.new()
		var pad := PlaneMesh.new()
		pad.size = Vector2(1.95,4.24)
		pad.material = track.material(Color("#313239"))
		shadow.mesh = pad
		car.add_child(shadow)
		shadow.position.y = 0.09
		shadow_pads.append(shadow)
	add_child(camera)
	camera.fov = 65
	camera.far = 1050
	camera.current = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(hud)
	hud.set_course(track.centres,Profile.CIRCUITS[profile.circuit])
	wind_voice.stream = Sound.wind_sample()
	add_child(wind_voice)
	music_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music_voice)
	# The showroom camera moves while the tree is paused; process_frame still fires then.
	get_tree().process_frame.connect(showroom_frame)
	menu.profile = profile
	add_child(menu)
	menu.requested.connect(menu_command)
	menu.settings_changed.connect(apply_options)
	Input.joy_connection_changed.connect(controller_changed)
	apply_options()
	set_weather(false)
	reset_grid()
	open_home()

func load_circuit() -> void:
	if is_instance_valid(track):
		for voice in crowd_voices: voice.stop()
		remove_child(track)
		track.free()
	track = COURSE_SCRIPTS[profile.circuit].new()
	track.wet = wet
	add_child(track)
	planned_skill = -1
	plan_rivals()
	guide_key = ""
	refresh_guide()
	build_crowd()

# The guide and the school targets use the player's plan for the current weather.
func refresh_guide() -> void:
	var key := "%d %d %d" % [track.get_instance_id(),int(wet),int(profile.options.racing_line)]
	if key==guide_key: return
	guide_key = key
	var grip := Car.WET_GRIP if wet else 1.0
	player_plan = track.speed_plan(PLAYER_GRIP*grip,PLAYER_BRAKING*grip)
	guide.build(track,player_plan,int(profile.options.racing_line))

func build_crowd() -> void:
	if crowd_stream==null: crowd_stream = Sound.crowd_sample()
	crowd_voices.clear()
	for spot in track.crowd_spots:
		var voice := AudioStreamPlayer3D.new()
		voice.stream = crowd_stream
		voice.position = spot
		voice.unit_size = 22
		voice.max_distance = 260
		voice.volume_db = linear_to_db(maxf(float(profile.options.effects),0.00001))
		track.add_child(voice)
		crowd_voices.append(voice)
		if ambience_on and DisplayServer.get_name()!="headless": voice.play()

func plan_rivals() -> void:
	var skill := int(profile.options.rival_skill)
	var key := skill*10+int(wet)
	if key==planned_skill: return
	planned_skill = key
	var grip := Car.WET_GRIP if wet else 1.0
	track.plan_speeds(SKILL_GRIP[skill]*grip,SKILL_BRAKING[skill]*grip)

func select_circuit(id: String, save: bool) -> void:
	profile.circuit = id
	if save: profile.save_driver()
	load_circuit()
	grid_order.clear()
	hud.set_course(track.centres,Profile.CIRCUITS[profile.circuit])
	reset_grid()
	if not session_active: show_showroom()

func apply_options() -> void:
	profile.bind_controls()
	get_viewport().scaling_3d_scale = 1.0 if profile.options.detail else 0.72
	# Standard graphics casts real shadows; Low keeps a dark pad under each car instead.
	sun.shadow_enabled = profile.options.detail==1 and not wet
	for pad in shadow_pads: pad.visible = profile.options.detail!=1
	if not profile.options.vibration: stop_rumble()
	var window_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if profile.options.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name()!="headless" and DisplayServer.window_get_mode()!=window_mode:
		DisplayServer.window_set_mode(window_mode)
	for car in cars:
		car.engine_gain = float(profile.options.engine)
		car.effects_gain = float(profile.options.effects)
	rain_voice.volume_db = linear_to_db(maxf(float(profile.options.effects)*0.45,0.00001))
	for voice in crowd_voices: voice.volume_db = linear_to_db(maxf(float(profile.options.effects),0.00001))
	if is_instance_valid(track):
		plan_rivals()
		refresh_guide()
	if not cars.is_empty(): cars[0].set_paint(Color(Profile.PAINTS[int(profile.options.paint)]))
	update_music()
	# Rivals always drive with every aid; the player chooses in Settings.
	if not cars.is_empty():
		cars[0].aids = {"steering":profile.options.steering_aid,"traction":profile.options.traction_aid,"abs":profile.options.abs,"stability":profile.options.stability_aid}

func open_home() -> void:
	if championship and finished and mode=="race" and not awarded: award_points()
	session_active = false
	rain_voice.stop()
	stop_ambience()
	championship = false
	menu.championship = false
	stop_rumble()
	grid_order.clear()
	get_tree().paused = true
	hud.visible = false
	menu.notice = ""
	menu.show_page("home")
	show_showroom()
	update_music()

# The menu shows the player's car alone before the start gantry, with the camera circling it.
func show_showroom() -> void:
	for i in range(1,cars.size()): cars[i].visible = false
	for tag in name_tags: tag.visible = false
	var car := cars[0]
	car.visible = true
	var station := Track.LINE-16.0
	car.place(track.road(station),track.direction(station),station,0.0)
	car.stop_audio()
	hud.visible = false
	menu.backdrop.color = Color("#10282e26")
	showroom_clock = Time.get_ticks_msec()/1000.0
	showroom_frame()

func showroom_frame() -> void:
	if session_active or not menu.visible or cars.is_empty() or not is_instance_valid(track): return
	var now := Time.get_ticks_msec()/1000.0
	orbit = fmod(orbit+clampf(now-showroom_clock,0.0,0.1)*0.22,TAU)
	showroom_clock = now
	var centre := cars[0].global_position+Vector3.UP*0.55
	camera.fov = 50
	camera.global_position = centre+Vector3(cos(orbit)*6.4,1.6,sin(orbit)*6.4)
	camera.look_at(centre)
	# Shift the view so the car sits right of the menu panel.
	camera.global_position -= camera.global_transform.basis.x*2.3
	if wet: rain.global_position = centre+Vector3.UP*16.0

# Headless runs (the tests) only record that music is wanted: a stream still playing at exit
# there leaves its playback object behind.
var music_wanted := false

func update_music() -> void:
	var level := float(profile.options.music)
	music_wanted = level>0 and not session_active and menu.visible
	if music_wanted and DisplayServer.get_name()!="headless":
		if music_voice.stream==null: music_voice.stream = Sound.music_sample()
		music_voice.volume_db = linear_to_db(level*0.55)
		if not music_voice.playing: music_voice.play()
	else:
		music_voice.stop()

var ambience_on := false

func start_ambience() -> void:
	ambience_on = true
	if DisplayServer.get_name()=="headless": return
	for voice in crowd_voices: voice.play()
	wind_voice.volume_db = -80
	wind_voice.play()

func stop_ambience() -> void:
	ambience_on = false
	for voice in crowd_voices: voice.stop()
	wind_voice.stop()

# Rushing air rises with the square of the player's speed.
func update_wind() -> void:
	var car := cars[0]
	var rush := clampf((car.speed-10.0)/60.0,0.0,1.0)
	var level := rush*rush*float(profile.options.effects)*0.55
	wind_voice.volume_db = linear_to_db(maxf(level,0.00001))
	wind_voice.pitch_scale = 0.75+0.55*rush

func start_session(kind: String) -> void:
	mode = kind
	race_laps = int(profile.options.laps)
	menu.mode = mode
	menu.visible = false
	menu.notice = ""
	menu.backdrop.color = Color("#10282e80")
	hud.visible = true
	session_active = true
	get_tree().paused = false
	if wet and not rain_voice.playing and DisplayServer.get_name()!="headless": rain_voice.play()
	update_music()
	start_ambience()
	reset_grid()

func reset_grid() -> void:
	countdown_total = 3.0+(start_rng.randf_range(0.2,1.2) if mode=="race" or mode=="sprint" else 0.0)
	countdown = countdown_total
	reaction = -1.0
	throttle_at_out = false
	start_reported = mode!="race"
	passes.clear()
	lap_trace = PackedFloat32Array()
	session_trace = PackedFloat32Array()
	trace_lap = -1
	delta = NAN
	spark_pairs.clear()
	elapsed = 0
	finished = false
	frozen_result = 0
	final_saved = false
	classification_clock = 0
	awarded = false
	judged.clear()
	results.clear()
	clocks.clear()
	input_steer = 0
	rival_bias.fill(0.0)
	lap_pace.fill(1.0)
	defended.fill(-1)
	pace_rng.seed = 2026
	message = ""
	message_until = 0
	effects.clear()
	stop_rumble()
	var solo := mode=="trial" or mode=="qualify" or mode=="school"
	for i in range(cars.size()):
		var car := cars[i]
		var enabled := not solo or i==0
		car.visible = enabled
		car.freeze = not enabled
		car.collision_layer = 2 if enabled else 0
		car.collision_mask = 3 if enabled else 0
		car.stop_audio()
		# Slot 0 is the back of the grid and slot 5 is pole.
		var slot := i
		if mode=="race" and grid_order.size()==cars.size():
			slot = cars.size()-1-grid_order.find(i)
		var station := Track.START+floori(slot/2.0)*8.0+(2.8 if slot%2==1 else 0.0)
		var offset := -2.4 if slot%2==0 else 2.4
		if mode=="trial" and i==0:
			station = Track.LINE-12
			offset = 0
		if mode=="qualify" and i==0:
			station = qualifying_start()
			offset = track.line_at(station)
		if mode=="school" and i==0:
			station = challenges[school_index].start
			offset = track.line_at(station)
		car.place(track.road(station,offset),track.direction(station),station,offset)
		var times := PackedFloat32Array()
		times.resize(maxi(floori(station/GAP_BIN)+1,1))
		times.fill(0.0)
		passes.append(times)
		# Races start with fuel for the distance and new tyres; other sessions carry a
		# light, fixed load and do not wear tyres, so their lap times compare.
		if mode=="race":
			car.prepare(FUEL_PER_LAP_KG*(race_laps*1.02+0.1),FUEL_PER_LAP_KG/track.length_m,WEAR_PER_LAP/track.length_m)
		else:
			car.prepare(FUEL_PER_LAP_KG,0.0,0.0)
		var clock := Timing.new()
		clock.last_legal = station
		clocks.append(clock)
	camera_direction = track.direction(cars[0].s)
	update_camera(1.0,true)
	refresh_hud()

# All five lights are out: the reaction clock starts, and a rolling school start gets its speed.
func lights_out() -> void:
	reaction = -1.0
	throttle_at_out = driver(0.0).y>0.5
	start_place = ordered_grid().find(0)+1
	if mode=="school" and challenges[school_index].speed>0:
		cars[0].launch_at(challenges[school_index].speed)

func lit_lamps() -> int:
	if countdown<=0: return 0
	return clampi(floori((countdown_total-countdown)/LAMP_STEP),0,5)

# Each car's race time at every GAP_BIN metres it covers for the first time.
func record_passes(i: int, previous: float, dt: float) -> void:
	var s := cars[i].s
	var times := passes[i]
	while times.size()*GAP_BIN<=s and s>previous:
		var mark := times.size()*GAP_BIN
		times.append(maxf(elapsed-dt+dt*clampf((mark-previous)/(s-previous),0.0,1.0),times[times.size()-1]))
	passes[i] = times

static func time_at(times: PackedFloat32Array, distance: float, bin: float) -> float:
	var k := floori(distance/bin)
	if k<0 or k+1>=times.size(): return NAN
	return lerpf(times[k],times[k+1],distance/bin-k)

# Seconds the car ahead is up the road and the car behind is down it, in race order.
func live_gaps() -> String:
	var order := ordered_grid()
	var place := order.find(0)
	var player := cars[0]
	var rows := PackedStringArray()
	if place==0: rows.append("LEADING")
	else:
		var ahead := order[place-1]
		var when := time_at(passes[ahead],player.s,GAP_BIN)
		if not is_nan(when): rows.append("AHEAD    %s    %.1f S" % [driver_name(ahead).to_upper(),elapsed-when])
	if place+1<order.size():
		var behind := order[place+1]
		if clocks[behind].finished_at<0 and cars[behind].visible:
			var when := time_at(passes[0],cars[behind].s,GAP_BIN)
			if not is_nan(when): rows.append("BEHIND    %s    %.1f S" % [driver_name(behind).to_upper(),elapsed-when])
	return "\n".join(rows)

# The player's lap time at every TRACE_BIN metres, and the delta to the best lap's.
func record_lap(previous: float, dt: float) -> void:
	var clock := clocks[0]
	delta = NAN
	if clock.lap<1: return
	if clock.lap!=trace_lap:
		if trace_lap>=1 and clock.last_was_valid and clock.last_lap>0 and is_equal_approx(clock.last_lap,clock.session_best):
			session_trace = lap_trace
		trace_lap = clock.lap
		lap_trace = PackedFloat32Array([0.0])
	var base := Track.LINE+(clock.lap-1)*track.length_m
	var d := cars[0].s-base
	var before := previous-base
	while lap_trace.size()*TRACE_BIN<=d and d>before:
		var mark := lap_trace.size()*TRACE_BIN
		var crossing := elapsed-dt+dt*clampf((mark-before)/(d-before),0.0,1.0)
		lap_trace.append(maxf(crossing-clock.lap_start,lap_trace[lap_trace.size()-1]))
	var reference := best_trace()
	if clock.valid and reference.size()>0:
		var then := time_at(reference,d,TRACE_BIN)
		if not is_nan(then): delta = (elapsed-clock.lap_start)-then

# The saved personal-best lap when it covers this circuit, otherwise this session's best lap.
func best_trace() -> PackedFloat32Array:
	var saved: PackedFloat32Array = profile.best_traces.get(profile.circuit,PackedFloat32Array())
	if saved.size()>=floori(track.length_m/TRACE_BIN)-2: return saved
	return session_trace

func driver_name(i: int) -> String:
	return profile.shown_name() if i==0 else str(DRIVERS[i])

# Driving school: three challenges built from the circuit's own corners and the player's plan.
func build_challenges() -> void:
	refresh_guide()
	var corners := track.slow_corners(player_plan)
	if corners.is_empty(): corners.append(Track.LINE+track.length_m*0.25)
	challenges.clear()
	add_challenge("First corner","Brake at the boards","Standing start. Brake at the marker boards and carry speed out of the first corner.",Track.LINE-12.0,false,corners[0]+80.0)
	var first := corners[mini(1,corners.size()-1)]
	var last := corners[mini(3,corners.size()-1)]
	add_challenge("Corner sequence","Link the corners","Rolling start. Brake in a straight line, turn in late and use all the road on the way out.",first-140.0,true,last+80.0)
	add_challenge("Clean lap","One clean lap","Rolling start. One full lap without leaving the track.",Track.LINE-60.0,true,Track.LINE-60.0+track.length_m)

func plan_speed(station: float) -> float:
	var n := player_plan.size()
	return player_plan[floori(fposmod(station,track.length_m)/Track.STEP)%n]

func add_challenge(title: String, cue: String, brief: String, start: float, rolling: bool, finish: float) -> void:
	var speed := plan_speed(start)*0.95 if rolling else 0.0
	var target := ceilf(track.estimate_run(player_plan,start,finish-start,speed)*SCHOOL_MARGIN*10.0)/10.0
	challenges.append({"title":title,"cue":cue,"brief":brief,"start":start,"speed":speed,"finish":finish,"target":target})

func open_school() -> void:
	if session_active: open_home()
	if wet: set_weather(false)
	build_challenges()
	var bests := profile.school_times()
	menu.school_list = []
	for k in range(challenges.size()):
		var challenge := challenges[k]
		menu.school_list.append({"title":challenge.title,"brief":challenge.brief,"target":challenge.target,"best":bests[k]})
	menu.show_page("school")

func start_school(index: int) -> void:
	if session_active: open_home()
	set_weather(false)
	build_challenges()
	school_index = clampi(index,0,challenges.size()-1)
	start_session("school")

func school_progress(previous: float, outside: bool, dt: float) -> void:
	var car := cars[0]
	var challenge := challenges[school_index]
	if outside or car.position.y<track.road(car.s).y-1.0:
		end_school(false,"Off the track    ·    keep the car between the curbs")
	elif car.s>=challenge.finish:
		clocks[0].finished_at = elapsed-dt+dt*clampf((challenge.finish-previous)/maxf(car.s-previous,0.001),0.0,1.0)
		end_school(true)
	elif elapsed>challenge.target*2.0+5.0:
		end_school(false,"Out of time")

func end_school(completed: bool, reason := "") -> void:
	finished = true
	stop_rumble()
	var challenge := challenges[school_index]
	var t := clocks[0].finished_at
	var target: float = challenge.target
	var bests: Array = profile.school_times().duplicate()
	if completed and (bests[school_index]<=0 or t<bests[school_index]):
		bests[school_index] = t
		profile.school_best[profile.circuit] = bests
		profile.save_driver()
	if completed and t<=target: menu.summary = "Passed    ·    %s" % Profile.clock_time(t)
	elif completed: menu.summary = "Missed by %.2f s    ·    %s" % [t-target,Profile.clock_time(t)]
	else: menu.summary = reason
	menu.report = "Challenge %d    %s\nTarget    %s\nBest    %s" % [school_index+1,challenge.title,Profile.clock_time(target),Profile.clock_time(bests[school_index])]
	menu.school_next = school_index+1<challenges.size()
	hud.visible = false
	get_tree().paused = true
	menu.show_page("results")

# Sparks fly where a car hits another car or a barrier at more than 4 m/s.
func contact_burst(body: Node, closing: float, car: Car) -> void:
	if not session_active or closing<4.0: return
	var barrier := body is StaticBody3D and body.get_parent() is MeshInstance3D
	if not (body is Car or barrier): return
	var key := "%d %d" % [mini(car.get_instance_id(),body.get_instance_id()),maxi(car.get_instance_id(),body.get_instance_id())]
	if spark_pairs.has(key) and elapsed-float(spark_pairs[key])<0.3: return
	spark_pairs[key] = elapsed
	var at := car.global_position+Vector3.UP*0.4
	if body is Car: at = car.global_position.lerp(body.global_position,0.5)+Vector3.UP*0.4
	elif body is Node3D: at = car.global_position+(body.global_position-car.global_position).limit_length(1.0)+Vector3.UP*0.4
	effects.burst(at,car.linear_velocity,clampf((closing-4.0)/14.0,0.1,1.0))

# The qualifying run starts at the slowest point of the last corner before the line.
func qualifying_start() -> float:
	var slowest := Track.LINE-12.0
	var lowest := INF
	for back in range(60,420,2):
		var station := Track.LINE-float(back)
		var limit := track.target_speed(station)
		if limit<lowest-0.5:
			lowest = limit
			slowest = station
	return slowest

func finish_qualifying() -> void:
	finished = true
	stop_rumble()
	qualifying_times.clear()
	qualifying_times[0] = clocks[0].session_best
	var wobble: float = SKILL_WOBBLE[int(profile.options.rival_skill)]
	for i in range(1,cars.size()):
		qualifying_times[i] = track.estimate_lap()*RIVAL_LAP_FACTOR/PACE[i]*(1.0+qualifying_rng.randf_range(-wobble,wobble))
	grid_order.clear()
	for i in range(cars.size()): grid_order.append(i)
	grid_order.sort_custom(func(a: int,b: int) -> bool:
		var ta: float = qualifying_times[a]
		var tb: float = qualifying_times[b]
		if ta>0 and tb>0: return ta<tb
		if ta>0 or tb>0: return ta>0
		return a<b
	)
	var place := grid_order.find(0)+1
	var own: float = qualifying_times[0]
	menu.summary = "Grid position P%d    ·    %s" % [place,Profile.clock_time(own) if own>0 else "No valid lap"]
	var rows := PackedStringArray()
	for position in range(grid_order.size()):
		var i := grid_order[position]
		var t: float = qualifying_times[i]
		rows.append("%d    %-7s     %s" % [position+1,driver_name(i),Profile.clock_time(t) if t>0 else "No time"])
	menu.report = "\n".join(rows)
	hud.visible = false
	get_tree().paused = true
	menu.show_page("results")

func stop_rumble() -> void:
	rumble = Vector2.ZERO
	if rumble_sent!=Vector2.ZERO:
		for device in Input.get_connected_joypads(): Input.stop_joy_vibration(device)
	rumble_sent = Vector2.ZERO

# Curbs buzz the weak motor, grass and impacts shake the strong one, and slides add to both.
func update_rumble() -> void:
	var car := cars[0]
	rumble = Vector2.ZERO
	if profile.options.vibration and countdown<=0 and clocks[0].finished_at<0:
		var curb := 0
		var grass := 0
		for i in range(4):
			if not car.wheel_grounded[i]: continue
			if car.wheel_surface[i]==1: curb += 1
			elif car.wheel_surface[i]==2: grass += 1
		var moving := clampf(car.speed/20.0,0,1)
		rumble.x = minf(1.0,curb*0.16*moving+car.slipped*0.35*moving)
		rumble.y = minf(1.0,grass*0.10*moving+car.slipped*0.15*moving+car.impact)
	rumble_age += 1
	if rumble==Vector2.ZERO:
		if rumble_sent!=Vector2.ZERO: stop_rumble()
		return
	if rumble.distance_to(rumble_sent)>0.06 or rumble_age>=6:
		rumble_age = 0
		rumble_sent = rumble
		for device in Input.get_connected_joypads():
			Input.start_joy_vibration(device,rumble.x,rumble.y,0.15)

func toggle_camera() -> void:
	profile.options.camera = 1-int(profile.options.camera)
	profile.save_driver()
	update_camera(1.0,true)

# Dry, rain, or rain by chance, as Weather asks; a session keeps its weather through restarts
# and from qualifying into the race.
func roll_weather() -> void:
	var choice := int(profile.options.weather)
	set_weather(choice==1 or (choice==2 and qualifying_rng.randf()<RAIN_CHANCE))

func set_weather(value: bool) -> void:
	wet = value
	air.sky_top_color = Color("#56646b") if wet else Color("#6e9eaf")
	air.sky_horizon_color = Color("#9fa7a6") if wet else Color("#e9dfbd")
	air.ground_horizon_color = air.sky_horizon_color
	env.ambient_light_color = Color("#c3cbcf") if wet else Color("#ebeee2")
	env.ambient_light_energy = 0.62 if wet else 0.75
	env.fog_enabled = wet
	env.fog_light_color = Color("#9aa3a5")
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.3
	sun.light_energy = 0.32 if wet else 1.05
	sun.shadow_enabled = profile.options.detail==1 and not wet
	rain.emitting = wet
	rain.visible = wet
	if wet and session_active and DisplayServer.get_name()!="headless": rain_voice.play()
	elif not wet: rain_voice.stop()
	effects.wet = wet
	for car in cars: car.weather_grip = Car.WET_GRIP if wet else 1.0
	if is_instance_valid(track):
		track.set_wet(wet)
		plan_rivals()

# Falling streaks in a box around the camera, drawn as thin quads that turn to face it.
func build_rain() -> void:
	rain.amount = 1400
	rain.lifetime = 0.75
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(24,0.5,24)
	rain.direction = Vector3(0.05,-1,0)
	rain.spread = 3
	rain.initial_velocity_min = 24
	rain.initial_velocity_max = 28
	rain.gravity = Vector3.ZERO
	rain.emitting = false
	rain.visible = false
	var streak := QuadMesh.new()
	streak.size = Vector2(0.025,0.7)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	look.albedo_color = Color(0.85,0.9,0.95,0.32)
	# Drops passing right by the camera would show as thick bars, so they fade out up close.
	look.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	look.distance_fade_min_distance = 1.5
	look.distance_fade_max_distance = 5.0
	streak.material = look
	rain.mesh = streak
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	rain_voice.stream = Sound.rain_sample()
	add_child(rain_voice)

func open_pause() -> void:
	if session_active and not menu.visible:
		stop_rumble()
		get_tree().paused = true
		menu.show_page("pause")

func controller_changed(_device: int,connected: bool) -> void:
	if not connected:
		open_pause()

# Streams still playing at exit keep their playback objects alive, so stop every sound first.
func _exit_tree() -> void:
	music_voice.stop()
	rain_voice.stop()
	stop_ambience()
	for car in cars: car.stop_audio()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and session_active:
		open_pause()

func menu_command(action: String) -> void:
	if action.begins_with("school_") and action.trim_prefix("school_").is_valid_int():
		start_school(int(action.trim_prefix("school_")))
		return
	match action:
		"change_circuit":
			var circuits := Profile.CIRCUITS.keys()
			select_circuit(circuits[(circuits.find(profile.circuit)+1)%circuits.size()],true)
			menu.show_page("home")
		"race":
			if grid_order.is_empty(): roll_weather()
			start_session("qualify" if profile.options.qualifying and grid_order.is_empty() else "race")
		"start_race": start_session("race")
		"trial","sprint":
			roll_weather()
			start_session(action)
		"change_laps":
			var choices := Profile.LAP_CHOICES
			profile.options.laps = choices[(choices.find(int(profile.options.laps))+1)%choices.size()]
			profile.save_driver()
			menu.focus_after = "Race laps"
			menu.show_page("home")
		"change_weather":
			profile.options.weather = (int(profile.options.weather)+1)%Profile.WEATHER_NAMES.size()
			profile.save_driver()
			roll_weather()
			menu.focus_after = "Weather"
			menu.show_page("home")
		"toggle_qualifying":
			profile.options.qualifying = not profile.options.qualifying
			profile.save_driver()
			menu.focus_after = "Qualifying"
			menu.show_page("home")
		"end_qualifying":
			menu.visible = false
			finish_qualifying()
		"restart":
			if not (championship and mode=="race"): start_session(mode)
		"championship": next_round()
		"school_menu": open_school()
		"school_next": start_school(school_index+1)
		"resume","recover":
			menu.visible = false
			get_tree().paused = false
			if action=="recover": recover(0)
		"end_trial": finish_session()
		"home": open_home()
		"quit": get_tree().quit()

func _input(event: InputEvent) -> void:
	if not session_active or menu.visible or (event is InputEventKey and event.echo):
		return
	if event.is_action_pressed("key_restart") or event.is_action_pressed("pad_restart"):
		if not (championship and mode=="race"): start_session(mode)
	elif event.is_action_pressed("key_recover") or event.is_action_pressed("pad_recover"):
		if countdown<=0: recover(0)
	elif event.is_action_pressed("key_camera") or event.is_action_pressed("pad_camera"):
		toggle_camera()
	elif (event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_BACK):
		open_pause()
	elif event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START:
		if mode=="sprint": start_session(mode)
		else: open_pause()
	else:
		return
	get_viewport().set_input_as_handled()

func driver(dt: float) -> Vector3:
	var digital := Input.get_axis("key_left","key_right")
	var sensitivity := float(profile.options.sensitivity)
	input_steer = move_toward(input_steer,digital,3.7*dt*sensitivity)
	var stick := Input.get_axis("pad_left","pad_right")
	var turn := input_steer if is_zero_approx(stick) else clampf(stick*sensitivity,-1,1)
	return Vector3(turn,maxf(Input.get_action_strength("key_gas"),Input.get_action_strength("pad_gas")),
		maxf(Input.get_action_strength("key_brake"),Input.get_action_strength("pad_brake")))

func rival_input(car: Car, dt := 1.0/60.0) -> Vector3:
	# Rivals follow the racing line. They pass on the inside of the next bend, keep a car's
	# width of room when alongside, and cover the inside once a lap before a braking zone.
	var index := cars.find(car)
	var half := track.length_m/2
	var line_here := track.line_at(car.s)
	var target_speed := track.target_speed(car.s+car.speed*0.12)*car.pace*lap_pace[index]*car.condition_pace()
	var bend := track.turn_ahead(car.s,150.0)
	var inside := signf(bend) if absf(bend)>0.25 else 0.0
	var braking_ahead := track.target_speed(car.s+120.0)<car.speed*0.8
	var pass_lane := NAN
	var defend_lane := NAN
	# A car overlapping alongside bounds the lanes this car may use, so both leave a car's width.
	var lowest := -Track.LINE_LIMIT
	var highest := Track.LINE_LIMIT
	for other in cars:
		if other==car or not other.visible: continue
		var gap := wrapf(other.s-car.s,-half,half)
		var apart := other.lane-car.lane
		if absf(gap)<6.5 and absf(apart)<3.2:
			var other_left := apart<0.0 if absf(apart)>0.1 else index>cars.find(other)
			if other_left: lowest = maxf(lowest,other.lane+3.0)
			else: highest = minf(highest,other.lane-3.0)
		if gap>0 and gap<28 and absf(apart)<2.6:
			var closing := car.speed-other.speed
			if closing>0.3 or gap<10:
				var side := inside
				if side==0.0: side = -signf(apart) if absf(apart)>0.3 else (1.0 if other.lane<0 else -1.0)
				for attempt in [side,-side]:
					var lane := clampf(other.lane+attempt*3.4,-Track.LINE_LIMIT,Track.LINE_LIMIT)
					if absf(lane-other.lane)>2.8 and lane_available(car,other,lane):
						pass_lane = lane
						break
			# Too close behind and not clear to one side: drop back to the car ahead's speed.
			# Hold about 7 m nose to nose, more when closing fast and more again on a wet road.
			if absf(apart)<2.3:
				target_speed = minf(target_speed,maxf(0.0,other.speed+(gap-7.0/car.weather_grip-maxf(closing,0.0)*0.9/car.weather_grip)*0.8))
		elif gap<0 and gap>-18 and other.speed>car.speed+0.5 and inside!=0.0 and braking_ahead and defended[index]!=clocks[index].lap:
			defend_lane = clampf(inside*4.5,-Track.LINE_LIMIT,Track.LINE_LIMIT)
	var chosen := line_here
	if not is_nan(pass_lane): chosen = pass_lane
	elif not is_nan(defend_lane) and lane_available(car,null,defend_lane):
		chosen = defend_lane
		defended[index] = clocks[index].lap
	rival_bias[index] = move_toward(rival_bias[index],chosen-line_here,dt*3.0)
	var lookahead := clampf(5+car.speed*0.37,6,30)
	var line_ahead := track.line_at(car.s+lookahead)
	if lowest>highest:
		# Squeezed between two cars: hold the middle and drop back.
		lowest = (lowest+highest)/2
		highest = lowest
		target_speed *= 0.94
	rival_bias[index] = clampf(rival_bias[index],lowest-line_ahead,highest-line_ahead)
	if absf(rival_bias[index])>1.5: target_speed *= 0.96
	var aim_lane := clampf(line_ahead+rival_bias[index],-Track.LINE_LIMIT,Track.LINE_LIMIT)
	var aim := track.road(car.s+lookahead,aim_lane)
	var local := car.to_local(aim)
	var error := atan2(-local.x,local.z)
	return Vector3(clampf(error/0.38,-1,1),clampf((target_speed-car.speed)*0.42,0,1),clampf((car.speed-target_speed)*0.40,0,1))

func lane_available(car: Car, obstacle: Car, lane: float) -> bool:
	for other in cars:
		if other.visible and other!=car and other!=obstacle and absf(wrapf(other.s-car.s,-track.length_m/2,track.length_m/2))<10 and absf(other.lane-lane)<2.3:
			return false
	return true

func recover(i: int) -> void:
	# A school challenge ends when the car leaves the track, so it has no recovery.
	if countdown>0 or clocks[i].finished_at>=0 or mode=="school":
		return
	var car := cars[i]
	var timing := clocks[i]
	var base := minf(timing.last_legal,car.s)
	if mode!="sprint":
		base = minf(base,Track.LINE+timing.next_gate*track.length_m/Timing.GATES-1.0)
	# Rejoin behind earned progress, clear of both nearby cars and approaching traffic.
	for back in [3,12,24,40,55]:
		var station := base-float(back)
		for side in [-5.8,5.8]:
			var spot := track.road(station,side)
			var clear := true
			for other in cars:
				if other==car or not other.visible: continue
				var ahead := wrapf(station-other.s,-track.length_m/2,track.length_m/2)
				if spot.distance_to(other.position)<8 or (ahead>=0 and ahead<other.speed*1.1+6 and absf(other.lane-side)<3):
					clear = false
					break
			if not clear: continue
			var original_lane := car.home_lane
			car.place(spot,track.direction(station),station,side)
			car.home_lane = original_lane
			rival_bias[i] = 0.0
			timing.last_legal = station
			timing.recoveries += 1
			timing.valid = false
			timing.off_time = 0
			timing.stalled = 0
			if i==0:
				camera_direction = track.direction(station)
				update_camera(1,true)
				notify_driver("Back on track · lap invalid" if mode=="trial" or mode=="qualify" else "Back on track")
			return
	if i==0: notify_driver("Traffic approaching · retry recovery")

func add_penalty(i: int, reason: String) -> void:
	clocks[i].penalty += PENALTY_SECONDS
	if i==0: notify_driver("+%d s penalty · %s" % [roundi(PENALTY_SECONDS),reason])

# Decides who caused a touch between two racing cars: the car behind when it runs into the
# back of the one ahead, or the car that moved sideways into the other. Anything else is a
# racing incident. Each pair is judged at most once every 3 seconds.
func judge_contact(other: Node, car: Car) -> void:
	if mode!="race" or countdown>0 or not (other is Car): return
	var a := cars.find(car)
	var b := cars.find(other)
	if a<0 or b<0 or clocks[a].finished_at>=0 or clocks[b].finished_at>=0: return
	var key := mini(a,b)*10+maxi(a,b)
	if judged.has(key) and elapsed-float(judged[key])<3.0: return
	judged[key] = elapsed
	var gap := wrapf(cars[b].s-cars[a].s,-track.length_m/2,track.length_m/2)
	var rear := a if gap>0 else b
	var front := b if gap>0 else a
	var closing := cars[rear].linear_velocity.dot(track.direction(cars[rear].s))-cars[front].linear_velocity.dot(track.direction(cars[front].s))
	if absf(cars[front].lane-cars[rear].lane)<1.3 and closing>2.5:
		add_penalty(rear,"hitting the car ahead")
		return
	var right := (track.road(cars[a].s,1)-track.road(cars[a].s)).normalized()
	var toward_b := cars[a].linear_velocity.dot(right)*signf(cars[b].lane-cars[a].lane)
	var toward_a := cars[b].linear_velocity.dot(right)*signf(cars[a].lane-cars[b].lane)
	if toward_b>1.5 and toward_b>toward_a+1.0: add_penalty(a,"moving into another car")
	elif toward_a>1.5 and toward_a>toward_b+1.0: add_penalty(b,"moving into another car")

# Starts the championship, or the next round of the one in progress.
func next_round() -> void:
	if championship and finished and mode=="race" and not awarded: award_points()
	if profile.season_round==0:
		profile.season_round = 1
		profile.season_points = [0,0,0,0,0,0]
	championship = true
	current_round = profile.season_round
	roll_weather()
	select_circuit(Profile.SEASON[current_round-1],true)
	hud.set_course(track.centres,"%s   ·   Round %d of %d" % [Profile.CIRCUITS[profile.circuit],current_round,Profile.SEASON.size()])
	menu.championship = true
	start_session("qualify" if profile.options.qualifying else "race")

# Adds this round's points by finishing order, then moves the championship on.
func award_points() -> void:
	awarded = true
	var order := ordered_grid()
	for place in range(order.size()):
		profile.season_points[order[place]] += Profile.POINTS[place]
	if current_round>=Profile.SEASON.size():
		var table := standings()
		profile.last_season = "Last championship    P%d · %d points" % [table.find(0)+1,profile.season_points[0]]
		profile.season_round = 0
	else:
		profile.season_round = current_round+1
	profile.save_driver()
	update_results()
	if menu.visible and menu.page=="results": menu.show_page("results")

func standings() -> Array[int]:
	var table: Array[int] = [0,1,2,3,4,5]
	table.sort_custom(func(x: int,y: int) -> bool:
		var px: int = profile.season_points[x]
		var py: int = profile.season_points[y]
		return px>py if px!=py else x<y
	)
	return table

func notify_driver(value: String) -> void:
	message = value
	message_until = elapsed+2.5

func update_progress(i: int,dt: float) -> void:
	var car := cars[i]
	var clock := clocks[i]
	var previous := car.s
	car.s = track.progress(car.position,previous)
	var centre := track.road(car.s)
	var right := track.road(car.s,1)-centre
	car.lane = (car.position-centre).dot(right)
	var planar := Vector2(car.position.x-centre.x,car.position.z-centre.z)
	var outside := planar.length_squared()>9.56*9.56
	if clock.finished_at>=0 or countdown>0:
		return
	record_passes(i,previous,dt)
	if mode=="school":
		school_progress(previous,outside,dt)
		return
	# In a race, each time off the track is a strike; the third and every later one costs time.
	if mode=="race" and outside and not clock.was_outside:
		clock.strikes += 1
		if clock.strikes>=STRIKES_BEFORE_PENALTY: add_penalty(i,"track limits")
		elif i==0: notify_driver("Track limits · strike %d of %d" % [clock.strikes,STRIKES_BEFORE_PENALTY])
	clock.was_outside = outside
	if outside:
		clock.off_time += dt
		if clock.valid and (mode=="trial" or mode=="qualify") and i==0:
			notify_driver("Track limits · lap invalid")
		clock.valid = false
	if (outside and (clock.off_time>1.25 or planar.length_squared()>18*18)) or (clock.off_time>0 and car.s-clock.last_legal>9.0) or car.position.y < centre.y-1.0:
		recover(i)
		return
	if outside:
		if i>0: clock.stalled += dt
		return
	# A gate missed in the runoff must be crossed on the circuit.
	var gate := Track.LINE+clock.next_gate*track.length_m/Timing.GATES
	if mode!="sprint" and car.s>gate+1.0 and previous>=gate:
		recover(i)
		return
	clock.off_time = 0
	clock.last_legal = car.s
	if mode=="sprint":
		if previous<track.sprint_finish and car.s>=track.sprint_finish:
			clock.finished_at = elapsed-dt+dt*(track.sprint_finish-previous)/(car.s-previous)
		return
	if clock.advance(previous,car.s,Track.LINE,track.length_m,elapsed,dt):
		if i>0:
			var wobble: float = SKILL_WOBBLE[int(profile.options.rival_skill)]
			lap_pace[i] = 1.0+pace_rng.randf_range(-wobble,wobble)
		if mode=="race" and clock.lap>race_laps:
			clock.finished_at = clock.lap_start
		if mode=="qualify" and i==0 and clock.lap>1:
			if clock.last_was_valid:
				finish_qualifying()
				return
			notify_driver("Lap invalid · keep going for another flying lap")
		if mode=="trial" and clock.lap>1:
			if clock.last_was_valid and wet:
				notify_driver("Wet lap   %s · personal bests are set in the dry" % Profile.clock_time(clock.last_lap))
			elif clock.last_was_valid:
				var label := "Lap   "+Profile.clock_time(clock.last_lap)
				if profile.best<=0 or clock.last_lap<profile.best:
					profile.best = clock.last_lap
					profile.best_traces[profile.circuit] = lap_trace.duplicate()
					profile.save_driver()
					label = "Personal best   "+Profile.clock_time(profile.best)
				notify_driver(label if not profile.save_error else "Lap recorded in memory · save failed")
			else: notify_driver("New timed lap")
	if i==0 and (mode=="trial" or mode=="qualify"): record_lap(previous,dt)
	if i>0:
		var reversed := car.global_transform.basis.z.dot(track.direction(car.s)) < -0.35
		if car.speed<1 or reversed: clock.stalled += dt
		else: clock.stalled = 0
		if clock.stalled>4.0: recover(i)

func ordered_grid() -> Array[int]:
	var order: Array[int] = []
	for i in range(1 if mode=="trial" or mode=="qualify" or mode=="school" else cars.size()):
		order.append(i)
	order.sort_custom(func(a: int,b: int) -> bool:
		var ta := clocks[a].finished_at
		var tb := clocks[b].finished_at
		if ta>=0 and tb>=0:
			ta += clocks[a].penalty
			tb += clocks[b].penalty
			return ta<tb if ta!=tb else a<b
		if ta>=0 or tb>=0: return ta>=0
		var da := clocks[a].classified_distance(cars[a].s,Track.LINE,track.length_m)
		var db := clocks[b].classified_distance(cars[b].s,Track.LINE,track.length_m)
		if mode=="sprint":
			da = cars[a].s
			db = cars[b].s
		return da>db if da!=db else a<b
	)
	return order

func _physics_process(dt: float) -> void:
	if not session_active: return
	var counting := countdown>0
	countdown = maxf(0,countdown-dt)
	if counting and countdown<=0: lights_out()
	if countdown<=0: elapsed += dt
	for i in range(cars.size()):
		if cars[i].visible: update_progress(i,dt)
	var arrivals := false
	for i in range(cars.size()):
		var car := cars[i]
		if not car.visible: continue
		var command := Vector3(0,0,1)
		if countdown<=0 and clocks[i].finished_at<0:
			command = driver(dt) if i==0 else rival_input(car)
			if i==0 and reaction<0 and not throttle_at_out and command.y>0.5 and elapsed<3.0:
				reaction = elapsed
				notify_driver("Reaction   %.2f s" % reaction)
		if clocks[i].finished_at>=0:
			if not results.has(i): arrivals = true
			# Cars clear the finish without becoming stationary obstacles.
			car.collision_layer = 0
			car.collision_mask = 1
			if i!=0 and elapsed-clocks[i].finished_at>1.5:
				car.visible = false
				car.freeze = true
				car.stop_audio()
		car.drive(command.x,command.y,command.z,dt)
		effects.update_car(car)
		if car.visible and DisplayServer.get_name()!="headless": car.update_audio(track.has_curb(car.s) and absf(car.lane)>7.6 and absf(car.lane)<10.3,dt)
	update_rumble()
	update_wind()
	if not start_reported and elapsed>=6.0 and not finished:
		start_reported = true
		var gained := start_place-(ordered_grid().find(0)+1)
		if gained>0: notify_driver("Start   +%d %s" % [gained,"place" if gained==1 else "places"])
		elif gained<0: notify_driver("Start   %d %s" % [gained,"place" if gained==-1 else "places"])
		else: notify_driver("Start   position held")
	if arrivals:
		var order := ordered_grid()
		for i in order:
			if clocks[i].finished_at>=0: results[i] = order.find(i)+1
	if not finished and results.has(0):
		finished = true
		frozen_result = results[0]
		finish_session()
	elif finished and menu.page=="results" and mode!="school":
		classification_clock += dt
		if arrivals or classification_clock>=0.5:
			classification_clock = 0
			update_results()
		if results.size()==cars.size() or elapsed-clocks[0].finished_at>60:
			update_results()
			if mode=="race":
				profile.last_race = "Last race · %d %s    %s" % [race_laps,"lap" if race_laps==1 else "laps",menu.summary]
				profile.save_driver()
			if championship and mode=="race" and not awarded: award_points()
			get_tree().paused = true
	refresh_hud()

func finish_session() -> void:
	finished = true
	stop_rumble()
	if mode=="trial":
		menu.summary = "%d completed laps" % maxi(0,clocks[0].lap-1)
		menu.report = "Session best    "+Profile.clock_time(clocks[0].session_best)+"\nPersonal best    "+Profile.clock_time(profile.best)
		get_tree().paused = true
	else:
		menu.summary = "P%d of %d    ·    %s" % [frozen_result,cars.size(),Profile.clock_time(clocks[0].total_time())]
		if mode=="race" and not final_saved:
			profile.last_race = "Last race · %d %s    %s" % [race_laps,"lap" if race_laps==1 else "laps",menu.summary]
			profile.save_driver()
			final_saved = true
		update_results()
	hud.visible = false
	menu.show_page("results")

func update_results() -> void:
	var rows := PackedStringArray()
	var order := ordered_grid()
	for place in range(order.size()):
		var i := order[place]
		var t := clocks[i].total_time()
		var status := Profile.clock_time(t) if t>=0 else "On course"
		if t<0 and clocks[0].finished_at>=0 and elapsed-clocks[0].finished_at>=60:
			status = "Did not finish"
		if clocks[i].penalty>0:
			status += "   incl. +%d s" % roundi(clocks[i].penalty)
		rows.append("%d    %-7s     %s" % [place+1,driver_name(i),status])
	if mode=="race" and clocks[0].finished_at>=0:
		menu.summary = "P%d of %d    ·    %s" % [order.find(0)+1,cars.size(),Profile.clock_time(clocks[0].total_time())]
		if menu.page=="results" and menu.column.get_child_count()>2:
			var line: Variant = menu.column.get_child(2)
			if line is Label: line.text = menu.summary
	if championship and mode=="race":
		menu.season_next = ""
		if awarded:
			rows.append("")
			rows.append("Championship after round %d of %d" % [current_round,Profile.SEASON.size()])
			var table := standings()
			for place in range(table.size()):
				var points: int = profile.season_points[table[place]]
				rows.append("%d    %-7s     %d %s" % [place+1,driver_name(table[place]),points,"point" if points==1 else "points"])
			if profile.season_round==0:
				rows.append("")
				rows.append("Champion    "+driver_name(table[0]))
			else:
				menu.season_next = Profile.CIRCUITS[Profile.SEASON[profile.season_round-1]]
		else:
			rows.append("")
			rows.append("Points are added when every car is classified.")
			if current_round<Profile.SEASON.size(): menu.season_next = Profile.CIRCUITS[Profile.SEASON[current_round]]
	menu.report = "\n".join(rows)
	if menu.page=="results" and is_instance_valid(menu.details):
		menu.details.text = menu.report

func _process(dt: float) -> void:
	if session_active:
		update_camera(dt,false)
		update_tags()
	if wet and session_active: rain.global_position = camera.global_position+camera_direction*10.0+Vector3.UP*16.0

# Rival names float over the cars near the player in a race.
func update_tags() -> void:
	var shown := bool(profile.options.name_tags) and (mode=="race" or mode=="sprint") and clocks.size()==cars.size()
	for k in range(name_tags.size()):
		var car := cars[k+1]
		var tag := name_tags[k]
		var distance := car.global_position.distance_to(cars[0].global_position)
		tag.visible = shown and car.visible and clocks[k+1].finished_at<0 and distance>3.0 and distance<45.0
		var fade := clampf((45.0-distance)/12.0,0.0,1.0)
		tag.modulate.a = fade
		tag.outline_modulate.a = fade

func camera_shake(dt: float) -> Vector3:
	if not profile.options.camera_shake or countdown>0: return Vector3.ZERO
	var car := cars[0]
	var rough := 0.0
	for i in range(4):
		if not car.wheel_grounded[i]: continue
		if car.wheel_surface[i]==1: rough += 0.010
		elif car.wheel_surface[i]==2: rough += 0.018
	var amount := rough*clampf(car.speed/25.0,0.0,1.0)+car.impact*0.14
	if amount<0.0005: return Vector3.ZERO
	shake_time += dt
	return Vector3(sin(shake_time*37.0)+0.6*sin(shake_time*23.0+0.7),sin(shake_time*43.0+1.3)+0.5*sin(shake_time*29.0),0.0)*amount

func update_camera(dt: float, snap: bool) -> void:
	var car := cars[0]
	var pose := car.global_transform if snap else car.get_global_transform_interpolated()
	var nose := int(profile.options.camera)==1
	# The view widens with speed, which makes speed easier to judge.
	var rush := clampf((car.speed-18.0)/52.0,0.0,1.0)
	var wanted := 72.0+rush*7.0 if nose else 65.0+rush*10.0
	fov_now = wanted if snap else lerpf(fov_now,wanted,1.0-exp(-3.0*dt))
	camera.fov = fov_now
	shake_offset = Vector3.ZERO if snap else camera_shake(dt)
	if nose:
		var eye := pose*NOSE_EYE
		camera.near = 0.05
		camera.global_position = eye
		camera.look_at(eye+pose.basis.z*10.0,pose.basis.y)
		camera.global_position += camera.global_transform.basis*shake_offset
		camera_direction = Vector3(pose.basis.z.x,0,pose.basis.z.z).normalized()
		return
	camera.near = 0.05
	var heading := pose.basis.z
	heading.y = 0
	if heading.length_squared()>0.1:
		var blend := 1.0 if snap else 1.0-exp(-8.0*dt)
		camera_direction = camera_direction.lerp(heading.normalized(),blend).normalized()
	camera.global_position = pose.origin-camera_direction*7.6+Vector3.UP*3.1
	camera.look_at(pose.origin+camera_direction*10.0+Vector3.UP*0.75)
	camera.global_position += camera.global_transform.basis*shake_offset

func refresh_hud() -> void:
	if clocks.is_empty() or not hud.visible: return
	var player := cars[0]
	var clock := clocks[0]
	var lap_label := "LAP %d / %d" % [clampi(clock.lap,1,race_laps),race_laps]
	var pos_label := "P%d / %d" % [ordered_grid().find(0)+1,cars.size()]
	if mode=="trial":
		pos_label = "TIME TRIAL"
		lap_label = "OUT LAP" if clock.lap==0 else "LAP %d" % clock.lap
	if mode=="qualify":
		pos_label = "QUALIFYING"
		lap_label = "OUT LAP" if clock.lap==0 else "FLYING LAP"
	if mode=="sprint": lap_label = "SPRINT"
	if mode=="school":
		pos_label = "SCHOOL"
		lap_label = "CHALLENGE %d" % (school_index+1)
	var banner := ""
	if countdown>0: banner = str(challenges[school_index].cue) if mode=="school" else ""
	elif elapsed<0.8: banner = "GO"
	elif message_until>elapsed: banner = message
	elif player.speed>2 and player.global_transform.basis.z.dot(track.direction(player.s))< -0.5: banner = "Wrong way"
	var timing := elapsed-clock.lap_start if mode=="trial" or mode=="qualify" else elapsed
	hud.show_start_lights(lit_lamps(),countdown>0 or elapsed<1.0)
	track.set_start_lights(lit_lamps())
	if mode=="race" and elapsed>4.0 and clock.finished_at<0: hud.show_gaps(live_gaps())
	elif (mode=="trial" or mode=="qualify") and not is_nan(delta):
		hud.show_gaps("DELTA    %s%.2f S\nTO BEST LAP" % ["+" if delta>=0 else "-",absf(delta)],hud.BEHIND_RED if delta>0.005 else hud.AHEAD_GREEN)
	else: hud.show_gaps("")
	hud.update_map(cars,elapsed)
	var record := ""
	if mode=="trial":
		record = "INVALID LAP" if not clock.valid else "BEST  "+Profile.clock_time(profile.best)
	elif mode=="qualify":
		record = "INVALID LAP" if not clock.valid else ""
	elif mode=="school":
		record = "TARGET  "+Profile.clock_time(challenges[school_index].target)
	elif clock.last_lap>0:
		record = "LAST LAP  "+Profile.clock_time(clock.last_lap)
	hud.controller_sprint = mode=="sprint"
	var condition := "RAIN" if wet else ""
	if mode=="race":
		# Tyre life left, as the average of the four tyres.
		var tread := 1.0-(player.wear[0]+player.wear[1]+player.wear[2]+player.wear[3])*0.25
		condition = ("RAIN     " if wet else "")+"TYRES %d%%     FUEL %.1f KG" % [roundi(tread*100.0),player.fuel]
		if clock.penalty>0: condition += "     PENALTY +%d S" % roundi(clock.penalty)
	hud.show_race(pos_label,lap_label,Profile.clock_time(timing),record,banner,player.speed,player.gear,player.rpm,condition)
