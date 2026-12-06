extends SceneTree

# Replays on Monza. A race is driven for a few seconds, then paused: the pause menu offers a replay
# of the last seconds, which moves the cars back to where they were, watches the player's car
# from beside the road, and on Escape puts every car back exactly as it was, returns to the pause
# menu and lets the race carry on. A new session forgets the old replay. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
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

func menu_rows() -> Array[String]:
	var rows: Array[String] = []
	for item in race.menu.column.get_children():
		if item is Button: rows.append(item.text)
	return rows

func press_menu(prefix: String) -> void:
	for item in race.menu.column.get_children():
		if item is Button and item.text.begins_with(prefix):
			item.pressed.emit()
			return
	check(false,"missing menu button "+prefix)

func run() -> void:
	race = load("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.apply_options()
	race.set_weather(false)
	race.select_circuit("monza",false)
	race.start_rng.seed = 1
	race.start_session("race")
	while race.countdown>0: await physics_frame
	race.open_pause()
	check(not menu_rows().any(func(row: String) -> bool: return row.begins_with("Replay")),"no replay is offered before there is anything to show")
	press_menu("Resume")
	for tick in range(60*6):
		axes(race.rival_input(race.cars[0]))
		await physics_frame
	axes(Vector3.ZERO)
	race.open_pause()
	check(menu_rows().any(func(row: String) -> bool: return row.begins_with("Replay last 30 seconds")),"the pause menu offers a replay of the last seconds")
	var kept: Array[Transform3D] = []
	for car in race.cars: kept.append(car.global_transform)
	var first: Transform3D = race.replay.frames[0].poses[0]
	press_menu("Replay")
	check(race.replay.playing and race.replay.camera.current and not race.menu.visible and not race.hud.visible,"the replay plays through its own camera with the menu and dashboard hidden")
	check(race.cars[0].global_position.distance_to(first.origin)<0.5,"the replay starts where the player's car was at the start of the kept seconds")
	while race.replay.playing and race.replay.clock<3.0: await process_frame
	print("replay clock %.2f s, player moved %.1f m" % [race.replay.clock,race.cars[0].global_position.distance_to(first.origin)])
	check(race.replay.playing and race.cars[0].global_position.distance_to(first.origin)>5.0,"the cars move through the replay")
	var camera := race.replay.camera
	var toward := (race.cars[0].global_position-camera.global_position)
	check(toward.normalized().dot(-camera.global_transform.basis.z)>0.98 and toward.length()<400.0,"the replay camera watches the player's car from beside the road (%.0f m)" % toward.length())
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	Input.flush_buffered_events()
	await process_frame
	check(not race.replay.playing,"Escape ends the replay")
	var restored := true
	for i in range(race.cars.size()):
		if not race.cars[i].global_transform.is_equal_approx(kept[i]): restored = false
	check(restored,"every car is put back exactly where it was")
	check(race.menu.visible and race.menu.page=="pause" and race.camera.current and race.hud.visible,"the pause menu, race camera and dashboard come back")
	var s: float = race.cars[0].s
	press_menu("Resume")
	for tick in range(60):
		axes(race.rival_input(race.cars[0]))
		await physics_frame
	axes(Vector3.ZERO)
	check(race.cars[0].s>s+10.0,"the race carries on after the replay")
	race.start_session("race")
	check(not race.replay.has_frames(),"a new session forgets the last one's replay")
	print("Replay checks finished with %d failures" % failures)
	quit(1 if failures>0 else 0)
