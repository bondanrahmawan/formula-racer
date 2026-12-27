extends SceneTree

const Race := preload("res://src/race/race.gd")
const Track := Race.Track
var failures := 0
var race: Race

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(race.profile.circuit+" "+label)

# Sounds of damage, barriers and a noisy rival, each heard once and silenced with the effects.
func check_damage(audio, car) -> void:
	var rival: Race.Car = race.cars[(race.watch_car+1)%22]
	var saved := rival.global_transform
	race.pit_phase[race.watch_car] = 0
	rival.global_position = car.global_position+Vector3.RIGHT*12
	rival.speed = 40
	rival.grit = 1
	rival.rub = 0.8
	car.rub = 0.9
	car.speed = 50
	audio.scan = 0
	audio.update(race,car,0.3,1.0)
	check(audio.voices.rub.playing,"dragging along a barrier")
	check(audio.rival==rival and audio.voices.rival_gravel.playing and audio.voices.rival_rub.playing,"rival on stones and a barrier")
	check(not audio.voices.puncture.playing and not audio.voices.snap.playing and not audio.voices.fail.playing,"no damage, no damage sound")
	var wing: float = car.front_wing
	car.punctured[0] = true
	car.wheel_grounded[0] = true
	car.spin[0] = 120
	car.front_wing = 1.0
	car.retired = "engine"
	audio.update(race,car,0.02,1.0)
	check(audio.voices.puncture.playing and audio.voices.snap.playing and audio.voices.fail.playing and audio.voices.flap.playing,"puncture, wing and engine failure")
	for key in ["puncture","snap","fail"]: audio.voices[key].stop()
	audio.update(race,car,0.02,1.0)
	check(not audio.voices.puncture.playing and not audio.voices.snap.playing and not audio.voices.fail.playing,"damage is heard once")
	audio.update(race,car,0.02,0.0)
	check(not audio.voices.rub.playing and not audio.voices.flap.playing and not audio.voices.rival_gravel.playing,"damage sounds mute")
	car.punctured[0] = false
	car.front_wing = wing
	car.retired = ""
	car.rub = 0
	rival.grit = 0
	rival.rub = 0
	rival.global_transform = saved

func run() -> void:
	var ids := Array(OS.get_cmdline_user_args())
	var ultra := ids.has("--ultra")
	ids.erase("--ultra")
	if ids.is_empty(): ids = Race.COURSE_PATHS.keys()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://acoustics_test.cfg"
	race.profile.circuit = ids[0]
	race.profile.options.grid_size = 22
	if ultra: race.profile.options.detail = Race.ULTRA
	AudioServer.set_bus_mute(0,true)
	root.add_child(race)
	race.set_spectate(true)
	for id in ids:
		if race.profile.circuit!=id: race.select_circuit(id,false)
		race.start_session("race")
		race.countdown = 0
		race.grid_intro = 0
		check(race.track.circuit_id==id and race.cars.size()==22 and race.driver_lines.size()==22,"grid")
		print(id," grid ready ",race.cars.size())
		while race.warmup.busy:
			if race.world_frozen: race.menu_command("resume")
			await process_frame
		var capture := AudioEffectCapture.new()
		var rendered := DisplayServer.get_name()!="headless"
		if rendered:
			Race.Car._ensure_tunnel_bus()
			AudioServer.add_bus_effect(AudioServer.get_bus_index(Race.Car.TUNNEL_BUS),capture)
		var first := race.cars[0].s
		for tick in range(65):
			if race.world_frozen: race.menu_command("resume")
			await physics_frame
		check(race.cars[0].s>first,"race start")
		if rendered:
			var samples := capture.get_buffer(capture.get_frames_available())
			var peak_audio := 0.0
			for frame in samples: peak_audio = maxf(peak_audio,frame.length())
			print("reflected bus frames=",samples.size()," peak=",peak_audio)
			check(peak_audio>0.001,"engine audible through acoustic bus")
			AudioServer.remove_bus_effect(AudioServer.get_bus_index(Race.Car.TUNNEL_BUS),2)
		var track := race.track
		var map := track.acoustics
		check(map!=null,"acoustic map")
		if map==null: continue
		var peak := Vector4.ZERO
		var low := 1.0
		var high := 0.0
		var covered := 0.0
		var open := 0.0
		for i in range(map.zones.size()-1):
			var station := i/map.scale
			var zone := map.at(station)
			peak = peak.max(zone)
			var wind := map.exposure_at(station)
			if wind>high: open = station
			if wind<low: covered = station
			low = minf(low,wind)
			high = maxf(high,wind)
		check(peak.y>0.1 and peak.z>0.5 and high-low>0.25,"stands, roof and wind shelter")
		check(map.at(-1).is_equal_approx(map.at(track.length_m-1)),"lap wrap")
		var car := race.cars[race.watch_car]
		var audio := race.track_audio
		if audio.voices.is_empty(): audio.start()
		check(audio.voices.pa.stream!=null,"announcement loaded")
		var original := car.s
		car.s = open
		audio.update(race,car,0.5,1.0)
		var dry := audio.reflection
		car.s = covered
		car.speed = 35
		car.wheel_grounded.fill(true)
		car.wheel_water.fill(0.8)
		car.on_paint[0] = 1
		car.wheel_surface[1] = car.GRASS
		audio.update(race,car,0.5,1.0)
		check(car.tunnel_active and dry.distance_to(audio.reflection)>0.15,"reflection contrast")
		check(audio.voices.grass.playing and audio.voices.water.playing and audio.voices.paint.playing,"wheel layers")
		if id in ["monaco","miami"]:
			var other := race.cars[(race.watch_car+1)%22]
			var saved := other.global_transform
			var saved_s := other.s
			var saved_speed := other.speed
			var saved_at := car.global_position
			car.global_position = track.crowd_spots[0]
			other.global_position = car.global_position+Vector3.RIGHT*125
			other.s = car.s+500
			other.speed = 45
			audio.next_pa = 0
			race.control.add_hazard(original,0,5,"car",0)
			race.control.hazards.back().crew.global_position = car.global_position
			race.effects.floor_spark_at[car] = Time.get_ticks_msec()
			audio.previous_bump = 0
			car.bump = 0.9
			audio.update(race,car,1.0/60.0,1.0)
			check(audio.scrape>0.0 and audio.scrape<0.5,"floor scrape swells in")
			race.effects.floor_spark_at[car] = Time.get_ticks_msec()
			car.bump = 0.9
			audio.previous_bump = 0
			audio.update(race,car,0.3,1.0)
			check(audio.voices.pa.playing and audio.voices.motor.playing and audio.voices.diesel.playing,"stand, distant engine and recovery")
			check(audio.voices.spring.playing and audio.voices.floor.playing,"compression and floor")
			car.global_position = saved_at
			other.global_position = car.to_global(Vector3(0,0,8))
			other.wheel_water.fill(1)
			race.wetness = 1
			race.sky_wetness = 0
			race.update_lens(car)
			check(race.hud.lens.visible and race.hud.lens_values.y>0.5,"wet wake")
			other.wheel_water.fill(0)
			race.update_lens(car)
			# With nothing to draw the lens is hidden and keeps the values it last drew.
			check(not race.hud.lens.visible or race.hud.lens_values.y==0,"dry wake")
			other.global_transform = saved
			other.s = saved_s
			other.speed = saved_speed
			if id=="monaco":
				car.s = (track.get("tunnel_start")+track.get("tunnel_end"))*0.5
				audio.update(race,car,0.5,1.0)
				check(audio.reflection.z>0.9,"sustained tunnel")
		race.pit_phase[race.watch_car] = 2
		race.pit_timer[race.watch_car] = 0.4
		audio.update(race,car,0.1,1.0)
		check(not audio.voices.has("wrench"),"only the crew's own guns sound in the pits")
		audio.update(race,car,0.1,0.0)
		check(not audio.voices.water.playing,"mute")
		check_damage(audio,car)
		audio.stop()
		check(not car.tunnel_active and car.engine_voice.bus==&"Master","reset")
		car.s = original
		print(id," cars=",race.cars.size()," peaks=",peak," exposure=",low,"..",high," failures=",failures)
	race.queue_free()
	for tick in range(6): await process_frame
	await process_frame
	print("FAILURES ",failures)
	quit(1 if failures else 0)
