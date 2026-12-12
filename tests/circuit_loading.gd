extends SceneTree

# Run with --quit-after and optionally pass circuit IDs after -- (default: spa monza spa).
# Times include synchronous construction, then the wait to the next rendered frame (or process
# frame with the headless renderer). Each run starts from an isolated, non-persisting profile.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Track := preload("res://src/tracks/track.gd")
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func run() -> void:
	var circuits := Array(OS.get_cmdline_user_args())
	if circuits.is_empty(): circuits = ["spa","monza","spa"]
	for id in circuits:
		if not Race.COURSE_PATHS.has(id):
			push_error("Unknown circuit: %s" % id)
			quit(1)
			return
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://circuit_loading_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.options.grid_size = 6
	race.profile.options.weather = 0
	race.profile.options.detail = 1
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.circuit = circuits[0]
	race.hybrid_forced = false
	var started := Time.get_ticks_usec()
	root.add_child(race)
	var elapsed := Time.get_ticks_usec()-started
	await report(circuits[0],"initial add_child",started,elapsed)
	for i in range(1,circuits.size()):
		started = Time.get_ticks_usec()
		race.select_circuit(circuits[i],false)
		elapsed = Time.get_ticks_usec()-started
		await report(circuits[i],"select_circuit",started,elapsed)
	print("FAILURES ",failures)
	race.queue_free()
	quit(1 if failures else 0)

func report(id: String, operation: String, started: int, elapsed: int) -> void:
	await process_frame
	if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw
	var frame_elapsed := Time.get_ticks_usec()-started
	print("%s %s: synchronous %.2f ms, through %s frame %.2f ms" % [id,operation,elapsed/1000.0,"process" if DisplayServer.get_name()=="headless" else "rendered",frame_elapsed/1000.0])
	await physics_frame
	await process_frame
	check(race.profile.circuit==id and race.track.get_script().resource_path==Race.COURSE_PATHS[id],id+" track")
	check(not race.session_wet and race.wetness==0.0 and race.profile.options.detail==1,id+" dry Standard")
	check(race.cars.size()==6 and race.team_ids.size()==6,id+" six-car grid")
	check(race.driver_plans.size()==6 and race.driver_lines.size()==6,id+" six driver plans")
	for plan in race.driver_plans: check(not plan.is_empty(),id+" nonempty plan")
	check(is_equal_approx(race.cars[0].s,Track.LINE-16.0),id+" showroom station")
	for i in range(1,race.cars.size()):
		check(is_equal_approx(race.cars[i].s,Track.grid_station(race.grid_slot(i))),id+" rival grid slot")
	race.reset_grid()
	for i in range(race.cars.size()):
		check(is_equal_approx(race.cars[i].s,Track.grid_station(race.grid_slot(i))),id+" reset grid slot")
	race.show_showroom()
	var at: Vector3 = race.track.road(Track.grid_station(0),0.0)
	var up: Vector3 = race.track.surface_up(Track.grid_station(0))
	var query := PhysicsRayQueryParameters3D.create(at+up*20.0,at-up*20.0,1)
	var hit := race.track.get_world_3d().direct_space_state.intersect_ray(query)
	check(not hit.is_empty() and race.track.is_ancestor_of(hit.get("collider")),id+" track collision available")
