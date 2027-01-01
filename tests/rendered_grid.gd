extends SceneTree

# Run with rendering enabled. Headless mode bypasses both mirrors and wheel batching.
# godot --audio-driver Dummy --quit-after 1500 -s tests/rendered_grid.gd
const Race := preload("res://src/race/race.gd")
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func draw() -> void:
	await process_frame
	await RenderingServer.frame_post_draw

func check_preview() -> void:
	var car := race.cars[0]
	for wheel in car.spin_nodes:
		for part: MeshInstance3D in [wheel.get_child(0),wheel.get_child(1)]:
			check(part.is_visible_in_tree() and part.layers==1,"visible showroom tyre and rim")
	check(car.wishbones[0].is_visible_in_tree() and car.rear_lamp.is_visible_in_tree(),"visible showroom links and lamp")
	check(race.effects.contacts.multimesh.visible_instance_count==0,"empty track has no contact shadows")

func run() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("This test requires a rendered window.")
		quit(1)
		return
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://rendered_grid_test.cfg"
	race.profile.persist = false
	race.profile.options.grid_size = 22
	race.profile.circuit = "monza"
	root.add_child(race)
	await draw()
	check_preview()
	race.menu.show_page("teams")
	await draw()
	check_preview()
	race.start_spectating()
	check(race.cars.size()==22,"22 cars on track")
	while race.warmup.busy: await process_frame
	race.set_start_clock(-0.05)
	while race.elapsed<2.0: await process_frame
	race.profile.options.camera = Race.DrivingView.Mount.COCKPIT
	race.update_camera(1.0,true)
	await draw()
	var tyres := race.effects.parts.front_tyres.multimesh
	var start := tyres.get_instance_transform(0).origin
	var before := race.cars[0].global_position
	var time := race.elapsed
	while race.elapsed-time<0.35: await process_frame
	await draw()
	check(tyres.visible_instance_count==44,"cockpit draws the front wheels of all 22 cars")
	check(before.distance_to(race.cars[0].global_position)>0.5 and start.distance_to(tyres.get_instance_transform(0).origin)>0.5,"cockpit wheels follow moving cars")
	for i in race.cars.size():
		var car := race.cars[i]
		var hub := car.get_global_transform_interpolated()*car.wheel_nodes[0].position
		check(tyres.get_instance_transform(i*2).origin.distance_to(hub)<0.1,"front wheel follows car %d" % i)
	race.profile.options.camera = Race.DrivingView.Mount.CHASE
	race.update_camera(1.0,true)
	await draw()
	check(tyres.visible_instance_count>0,"chase restores the forward field")
	race.open_pause()
	race.open_home()
	await draw()
	check_preview()
	print("Rendered grid cars=",race.cars.size()," failures=",failures)
	quit(1 if failures else 0)

