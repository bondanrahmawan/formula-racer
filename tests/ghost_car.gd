extends SceneTree

# The Time Trial ghost on Monza. A personal best is made up from a steady 50 m/s with the car
# recorded 3 m right of the centreline; the player's car then drives itself across the line. The
# ghost appears only once the timed lap starts, stands where the made-up lap had reached at the same
# lap time and on its recorded line, fades beside the player's car, follows the racing line for a
# lap saved without its line, goes once the made-up lap has finished, and stays away with the
# option off or in a race. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const GhostCar := preload("res://src/race/ghost_car.gd")
const Telemetry := preload("res://src/race/telemetry.gd")
const PACE := 50.0
const LANE := 3.0
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func axes(command: Vector3) -> void:
	for pair in [[JOY_AXIS_LEFT_X,command.x],[JOY_AXIS_TRIGGER_RIGHT,command.y],[JOY_AXIS_TRIGGER_LEFT,command.z]]:
		var event := InputEventJoypadMotion.new()
		event.axis = pair[0]
		event.axis_value = pair[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()

# Drives the player's car with the rivals' driving for up to seconds, or until done says so.
func drive(seconds: float, done := func() -> bool: return false) -> void:
	for tick in range(roundi(seconds*60.0)):
		axes(race.rival_input(race.cars[0]))
		await physics_frame
		if done.call(): return

# A made-up personal best on this track: a time every TRACE_BIN metres at PACE, and telemetry with
# lane LANE, or none when lanes is false.
func made_up_best(lanes: bool) -> void:
	var track := race.track
	var times := PackedFloat32Array()
	for k in range(floori(track.length_m/Race.TRACE_BIN)+1): times.append(k*Race.TRACE_BIN/PACE)
	race.profile.best = times[times.size()-1]
	race.profile.best_traces[race.profile.circuit] = times
	var data := Telemetry.empty()
	if not lanes: data.erase("lane")
	for k in range(floori(track.length_m/Telemetry.BIN)+1):
		for channel: String in data:
			var values: PackedFloat32Array = data[channel]
			values.append(LANE if channel=="lane" else 1.0)
			data[channel] = values
	race.profile.best_telemetry[race.profile.circuit] = data

# The ghost's station, searched for near where the made-up lap has it at this lap time.
func ghost_station() -> float:
	var clock := race.clocks[0]
	var expected := Track.LINE+(clock.lap-1)*race.track.length_m+(race.elapsed-clock.lap_start)*PACE
	return race.track.progress(race.ghost.position,expected)

func run() -> void:
	var d := GhostCar.distance_at(PackedFloat32Array([0.0,1.0,3.0]),2.0,10.0)
	check(is_equal_approx(d,15.0),"the ghost's distance comes from the reference lap's times (15 m at 2 s)")
	check(is_nan(GhostCar.distance_at(PackedFloat32Array([0.0,1.0,3.0]),3.5,10.0)),"the ghost has nowhere to be once the reference lap has finished")
	race = load("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.grid_size = 22
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.weather = 0
	race.apply_options()
	race.set_weather(false)
	race.select_circuit("monza",false)
	check(race.profile.options.ghost,"the ghost is on by default")
	made_up_best(true)
	race.start_session("trial")
	check(race.cars.filter(func(car): return car.visible).size()==1,"single time trial entrant")
	var wheel := race.ghost.parts[0].get_child(0) as MeshInstance3D
	check(wheel.mesh==race.cars[0].steering.mesh and wheel.material_override==race.ghost.look,"ghost steering follows the transparent body")
	while race.countdown>0: await physics_frame
	await drive(1.0)
	check(not race.ghost.visible,"no ghost on the out-lap before timing starts")
	await drive(60.0,func() -> bool: return race.clocks[0].lap>=1 and race.elapsed-race.clocks[0].lap_start>4.0)
	var clock := race.clocks[0]
	var track := race.track
	check(clock.lap>=1 and race.ghost.visible,"the ghost drives once the timed lap starts")
	var lap_time := race.elapsed-clock.lap_start
	var expected := Track.LINE+(clock.lap-1)*track.length_m+lap_time*PACE
	var station := ghost_station()
	print("lap time %.2f s: ghost at station %.1f, expected %.1f; player at %.1f" % [lap_time,station,expected,race.cars[0].s])
	check(absf(fposmod(station-expected+track.length_m*0.5,track.length_m)-track.length_m*0.5)<PACE/60.0+2.0,"the ghost stands where the reference lap had reached at this lap time")
	var across := (race.ghost.position-track.road(station)).dot(track.across(station))
	check(absf(across-LANE)<0.3,"the ghost drives on the reference lap's recorded line (%.2f m)" % across)
	var up := track.surface_up(station)
	var height := (race.ghost.position-track.road(station,across)).dot(up)
	check(height>-0.1 and height<0.4,"the ghost sits on the road (%.2f m)" % height)
	check(race.ghost.alpha>0.3,"a ghost away from the player's car is clearly seen")
	# Beside the player's car it fades.
	race.ghost.follow(track,race.best_trace(),Race.TRACE_BIN,PackedFloat32Array(),Telemetry.BIN,(race.cars[0].s-Track.LINE-(clock.lap-1)*track.length_m)/PACE,Track.LINE+(clock.lap-1)*track.length_m,race.cars[0])
	check(race.ghost.alpha<0.15,"a ghost beside the player's car fades")
	# A lap saved without its line: the ghost follows the racing line.
	made_up_best(false)
	await drive(0.2)
	station = ghost_station()
	across = (race.ghost.position-track.road(station)).dot(track.across(station))
	check(race.ghost.visible and absf(across-track.line_at(station))<0.3,"a lap saved without its line is driven along the racing line")
	# Once the reference lap has finished, the ghost goes.
	var times: PackedFloat32Array = race.profile.best_traces["monza"]
	for k in range(times.size()): times[k] *= 0.02
	race.profile.best_traces["monza"] = times
	await drive(0.2)
	check(not race.ghost.visible,"the ghost goes once the reference lap has finished")
	made_up_best(true)
	race.profile.options.ghost = false
	await drive(0.2)
	check(not race.ghost.visible,"no ghost with the option off")
	race.profile.options.ghost = true
	race.start_session("race")
	check(race.cars.size()==22,"ghost exclusion with 22 cars")
	while race.countdown>0: await physics_frame
	await drive(2.0)
	check(not race.ghost.visible,"no ghost in a race")
	axes(Vector3.ZERO)
	print("Ghost checks finished with %d failures" % failures)
	quit(1 if failures>0 else 0)
