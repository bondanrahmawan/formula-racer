extends SceneTree

const Race := preload("res://src/race/race.gd")
var failures := 0
var race: Race

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else:
		failures += 1
		push_error(label)

func run() -> void:
	AudioServer.set_bus_mute(0,true)
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://atmosphere_test.cfg"
	race.profile.circuit = "monza"
	root.add_child(race)
	race.random_faults = false
	race.profile.options.grid_size = 22
	race.profile.options.formation = true
	race.profile.options.manual_launch = true
	race.profile.options.cooldown_lap = true
	race.profile.options.camera = 1
	race.profile.options.frame_limit = 3
	race.profile.options.radio_volume = 0
	race.profile.options.music = 0
	race.profile.options.effects = 0
	race.apply_options()
	race.start_session("race")
	race.grid_intro = 0
	var car := race.cars[0]
	print("grid=",race.cars.size())
	check(race.cars.size()==22 and race.formation,"formation starts before lights")
	var fuel := car.fuel
	var lead := race.cars[21]
	var initial := lead.s
	var full := "full" in OS.get_cmdline_user_args()
	var limit := 18000 if full else 540
	var rendered := DisplayServer.get_name()!="headless"
	var started := 0
	for tick in range(limit):
		if rendered and tick==100: started = Time.get_ticks_usec()
		if not race.formation: break
		if full:
			var aim := car.to_local(race.track.road(car.s+6+car.speed*0.4,race.track.line_at(car.s+6+car.speed*0.4)*0.65))
			var steer := car.aim_turn(atan2(-aim.x,aim.z))
			Input.action_press("key_gas")
			Input.action_press("key_left",maxf(-steer,0))
			Input.action_press("key_right",maxf(steer,0))
		if tick%1200==1199: print("progress ",tick," rear ",car.s," lead ",lead.s," contacts ",car.car_contacts)
		await physics_frame
	if rendered and not full:
		var seconds := (Time.get_ticks_usec()-started)/1000000.0
		print("rendered ",root.get_texture().get_size()," frames per second ",(limit-100)/seconds)
	for key in ["key_gas","key_left","key_right"]: Input.action_release(key)
	check(race.elapsed==0 and race.clocks[0].lap==0 and car.fuel==fuel,"untimed formation preserves fuel")
	if full: check(not race.formation,"completed formation lap")
	else: check(lead.s>initial+20,"pole car leaves the grid")
	var heat := lead.tyre_temp[0]
	if race.formation: race.end_formation()
	check(lead.s==race.start_station(21) and lead.tyre_temp[0]==heat,"regroup retains tyre heat")
	Input.action_press("key_brake")
	Input.action_press("key_gas")
	for tick in range(60): await physics_frame
	check(car.rpm>6000 and car.speed<0.5 and car.clutch==0,"engine revs with clutch held")
	race.countdown = 0.01
	await physics_frame
	Input.action_release("key_brake")
	for tick in range(65): await physics_frame
	Input.action_release("key_gas")
	check(car.speed>3 and car.clutch==1 and not race.manual_start,"release drives the wheels")
	race.set_physics_process(false)
	race.cheer(race.crowd_voices[0].global_position)
	race.update_crowd(0.2)
	check(race.cheer_voice!=null and race.cheer_voice.pitch_scale>1,"crowd swells")
	race.update_crowd(3)
	check(race.cheer_voice==null,"crowd settles")
	var rival := race.cars[1]
	rival.set_player_audio(false)
	rival.speed = 40
	rival.wheel_grounded[0] = true
	rival.wheel_surface[0] = rival.CURB
	rival.kerb_roughness[0] = 1
	rival.update_audio(true,1.0/60,false,rival.global_position+Vector3.RIGHT*100)
	race.replay.record(race.cars,1.0/race.replay.RATE)
	var recorded = race.replay._ring_slot(race.replay.ring_count-1)
	check(rival.audio_culled and recorded.cues[1].x>0,"replay retains distant kerb rumble")
	rival.s = car.s+20
	race.clocks[1].off_time = 0.4
	race.radio.read_road(1)
	check(race.radio.pending_calls.has("opening"),"radio warns of a rejoin")
	race.wetness = 0.9
	race.sky_wetness = 0
	rival.position = car.position+car.global_basis.z*6
	rival.speed = 50
	rival.wheel_water.fill(1)
	race.update_lens(car)
	if rendered: await RenderingServer.frame_post_draw
	check(race.hud.lens_values.z>0.5,"spray wets the visor after rain stops")
	race.pit_phase[0] = 2
	car.s = Race.Track.LINE+race.track.pit_from+race.box_of(0)
	race.pit_total[0] = 2.6
	race.pit_timer[0] = 1.7
	race.events.service(race,0.35,0)
	if rendered: await RenderingServer.frame_post_draw
	check(not race.events.guns[0][0].playing,"muted pit service does not start wheel gun playback")
	check(car.service_lift>0.1 and not car.spin_nodes[0].visible,"jack and remove wheel")
	race.pit_timer[0] = 0.45
	race.events.service(race,0.35,0)
	check(car.spin_nodes[0].visible and car.spin_nodes[0].position.x==0,"new wheel seated")
	race.pit_phase[0] = 3
	race.events.service(race,0.35,0)
	check(car.service_lift==0 and car.spin_nodes[3].visible,"lower before release")
	race.pit_phase[0] = 0
	if rendered:
		var garage = race.track.garages
		var states := PackedInt32Array([3])
		garage.update_crew(states,1.0,0)
		var release: Vector3 = garage.crew_mm.get_instance_transform(0).origin
		states[0] = 0
		garage.update_crew(states,0.1,0)
		var between: Vector3 = garage.crew_mm.get_instance_transform(0).origin
		garage.update_crew(states,1.0,0)
		var idle: Vector3 = garage.crew_mm.get_instance_transform(0).origin
		check(release.distance_to(idle)>0.1 and between.distance_to(release)>0.01 and between.distance_to(idle)>0.01,"pit crew walk back after release")
	car.brake_heat = 1
	car.brake_pedal = 1
	car.speed = 50
	car.stress_brakes(10)
	race.radio.mechanical_warning(car)
	check(car.retired=="" and race.radio.pending_calls.has("disc_wear"),"warning precedes failure")
	car.stress_brakes(15)
	check(car.retired=="brakes","sustained overheating fails brakes")
	race.profile.options.formation = false
	race.profile.options.manual_launch = false
	race.start_session("race")
	race.grid_intro = 0
	race.countdown = 0
	race.elapsed = 100
	race.profile.last_race = "Previous result"
	race.clocks[0].finished_at = 100
	race._physics_process(1.0/60)
	check(race.profile.last_race=="Previous result","provisional finish preserves previous result")
	check(race.cooling_lap and race.finished and not race.menu.visible,"flag retains player control")
	race.open_pause()
	check(paused and race.menu.visible,"cooldown can pause")
	race.menu_command("resume")
	check(not paused and not race.menu.visible,"cooldown resumes")
	race.pit_phase[0] = Race.PIT_THROUGH
	car.s = race.return_entry-race.track.length_m+race.track.pit_taper
	race.return_input(0.016)
	check(race.pit_phase[0]==Race.PIT_THROUGH,"cooldown keeps control during a drive through")
	car.s = race.return_entry-race.track.length_m+race.track.pit_length()
	race.return_input(0.016)
	check(race.pit_phase[0]==0,"cooldown gives control back at pit exit")
	car.s = race.return_entry-80
	race.return_input(0.016)
	check(race.pit_phase[0]==0,"cooldown approach stays manual")
	car.s = race.return_entry+race.track.pit_taper*0.7
	car.linear_velocity = race.track.direction(car.s)*20.0
	car.lane = 0.0
	race.return_input(0.016)
	check(race.pit_phase[0]==0,"cooldown stays manual on the straight")
	car.lane = race.track.pit_lane_at(race.track.pit_taper*0.7)
	race.return_input(0.016)
	check(race.pit_phase[0]==1,"physical entry engages cooldown pit assist")
	car.s = race.return_entry+race.box_of(0)
	car.speed = 0
	race.return_input(0.016)
	race._physics_process(1.0/60)
	check(race.menu.visible and race.menu.page=="results" and race.clocks[0].finished_at==100,"box ends return without changing time")
	race.clocks[0].penalty = 5.0
	for i in range(1,race.cars.size()):
		race.clocks[i].finished_at = 100.0+3*i
	race.settle_results(false)
	check(race.profile.last_race.contains("P2 of 22"),"settled result includes late penalty")
	race.queue_free()
	for frame in range(24): await process_frame
	print("FAILURES ",failures)
	quit(1 if failures else 0)
