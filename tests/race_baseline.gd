extends SceneTree

# Run with --resolution 1280x720 --quit-after 4000 -s tests/race_baseline.gd
# Use -- --cap60 for the capped comparison. Headless runs only check correctness.
# Use --quit-after 36000 and -- --full-lap to sample past the start through every corner.
# Add --high after the separator for native resolution instead of Ultra supersampling.
# Add --suzuka or --silverstone to switch from Spa.
const Race := preload("res://src/race/race.gd")
const Stats := preload("res://src/race/frame_stats.gd")
const Car := Race.Car
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else:
		failures += 1
		push_error(label)

func run() -> void:
	seed(1)
	var rain := OS.get_cmdline_user_args().has("--wet")
	var night := OS.get_cmdline_user_args().has("--night")
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://race_baseline_disposable.cfg"
	race.profile.persist = false
	var circuit := "suzuka" if OS.get_cmdline_user_args().has("--suzuka") else "spa"
	if OS.get_cmdline_user_args().has("--silverstone"): circuit = "silverstone"
	race.profile.circuit = circuit
	var options := race.profile.options
	options.grid_size = 22
	options.detail = 2 if OS.get_cmdline_user_args().has("--high") else Race.ULTRA
	options.time_of_day = 2 if night else 1
	options.weather = 0
	options.frame_limit = 2 if OS.get_cmdline_user_args().has("--cap60") else 3
	race.hybrid_forced = false
	root.add_child(race)
	race.random_faults = false
	AudioServer.set_bus_mute(0,true)
	race.set_spectate(true)
	race.set_weather(rain)
	race.start_rng.seed = 102
	race.qualifying_rng.seed = 101
	race.start_session("race")
	check(race.cars.size()==22 and race.track.circuit_id==circuit and race.wet==rain and race.night==night,"%s wet=%s night=%s, %d cars" % [circuit,race.wet,race.night,race.cars.size()])
	while race.warmup.busy: await process_frame
	race.grid_intro = 0.0
	race.countdown = 0.5
	while race.elapsed<1.0: await physics_frame
	if DisplayServer.get_name()!="headless":
		await measure(race)
	await physics_frame
	check_car(race)
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func measure(race: Race) -> void:
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	var gpu := PackedFloat64Array()
	var cpu := PackedFloat64Array()
	var calls := 0
	var frames := 0
	var start := race.cars[0].s
	var full_lap := OS.get_cmdline_user_args().has("--full-lap")
	race.close_frame_stats()
	print("MEASURING pid=",OS.get_process_id())
	while race.elapsed<12.0 or (full_lap and race.cars[0].s<start+race.track.length_m and race.elapsed<420.0):
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
		calls += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		frames += 1
		if not race.window_focused or paused:
			check(false,"benchmark lost focus or paused")
			return
	check(race.cars.size()==22 and race.cars[0].s>start+50.0,"full grid moving during sample")
	var record := race.frame_stats.take()
	check(not record.is_empty(),"recorded rendered frames")
	if record.is_empty(): return
	var part := Stats.whole_lap(record)
	var figures := Stats.figures(part)
	if full_lap:
		var corners := Stats.slowest_corners(record)
		check(race.cars[0].s>=start+race.track.length_m and corners.size()==record.names.size(),"sampled every corner of a full lap")
		for row: Array in corners:
			print("%s frames=%d fps=%.2f late_pct=%.2f" % [row[0],row[1].frames,row[1].average,100.0*row[1].late])
	gpu.sort()
	cpu.sort()
	print("RENDER median_cpu_ms=%.3f median_gpu_ms=%.3f" % [cpu[frames/2],gpu[frames/2]])
	print("BASELINE ",race.frame_stats.setting," frames=%d fps=%.2f p99_ms=%.2f late_pct=%.2f mean_draw_calls=%.1f" % [
		part.frames,figures.average,Stats.share_usec(part,0.99)/1000.0,figures.late*100.0,float(calls)/frames])

func check_car(race: Race) -> void:
	var car := race.cars[1]
	var dt := 1.0/60.0
	car.linear_velocity = car.global_basis.z*20.0
	car.fuel = 0.00001
	car.burn_per_metre = 0.01
	car.fuel_used = 0.0
	car.drive(0,1,0,dt)
	car.drive(0,1,0,dt)
	check(car.fuel==0 and absf(car.fuel_used-0.00001)<1e-10,"empty tank stops adding fuel use")
	# Change suspension travel out of view, then return with unchanged hub heights.
	car.global_position += Vector3.UP*10.0
	car.drive(0,0,0,dt,false,20000.0)
	var expected := Car.ReplayBody.wishbone(car.wheel_nodes[0].position,0)
	check(not car.wishbones[0].transform.is_equal_approx(expected),"distant suspension has moved")
	car.drive(0,0,0,dt,false,100.0*100.0)
	check(car.wishbones[0].transform.is_equal_approx(expected),"near suspension follows stationary hub")
	race.hand_to_remote(1)
	var state := car.snapshot(0.0)
	for i in 4: state.look[5+3*i] = Car.MOUNTS[i].y-0.1
	car.show_state(state)
	car.reset_physics_interpolation()
	var only_remote: Array[Car] = [car]
	var mesh := race.effects.contacts.multimesh
	race.effects.update_contacts(only_remote,car.global_position,[race.remotes[1]])
	check(mesh.visible_instance_count==5,"remote suspension restores four tyre shadows and the floor")
	race.effects.update_contacts(only_remote,car.global_position-Vector3.BACK*8.0,[race.remotes[1]],Vector3.BACK)
	check(mesh.visible_instance_count==0,"shadow fully behind the camera is excluded")
	race.effects.update_contacts(only_remote,car.global_position-Vector3.BACK,[race.remotes[1]],Vector3.BACK)
	check(mesh.visible_instance_count==5,"shadow crossing the camera plane is retained")
	if DisplayServer.get_name()!="headless":
		var hub := car.global_transform*car.wheel_nodes[0].position
		var point := hub-car.global_basis.y*(Car.WHEEL_RADIUS-0.029)
		check(mesh.get_instance_transform(0).origin.distance_to(point)<0.002,"remote shadow follows the transmitted hub")
	car.wheel_grounded.fill(true)
	for i in 4: state.look[5+3*i] = Car.MOUNTS[i].y-Car.SPRING_LENGTH
	car.show_state(state)
	race.effects.update_contacts(only_remote,car.global_position,[race.remotes[1]])
	check(mesh.visible_instance_count==0,"airborne remote ignores stale local contacts")
