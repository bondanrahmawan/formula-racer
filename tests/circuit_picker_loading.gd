extends SceneTree

# Run with --quit-after. Exercises the offline picker; circuit_loading.gd measures the
# synchronous API separately. Frame intervals include normal frame pacing and test overhead.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Track := preload("res://src/tracks/track.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func run() -> void:
	root.size = Vector2i(1280,720)
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://picker_loading_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.circuit = "monza"
	race.profile.options.grid_size = 6
	race.profile.options.weather = 0
	race.profile.options.detail = 1
	race.profile.options.qualifying = false
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.hybrid_forced = false
	root.add_child(race)
	race.menu.open("circuits","circuit")
	var previous_disable_3d := root.disable_3d
	for frame in range(6): await process_frame
	var original_track := race.track.get_instance_id()
	var miami := race.menu.find_row("circuit_miami")
	miami.grab_focus()
	for frame in range(4): await process_frame
	var original_scroll := race.menu.scroll.scroll_vertical
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.physical_keycode = KEY_ESCAPE
	var cancel := InputEventJoypadButton.new()
	cancel.button_index = JOY_BUTTON_B
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = race.circuit_cancel.get_global_rect().get_center()
	click.global_position = click.position
	for event in [escape,cancel,click]:
		miami.pressed.emit()
		check(race.circuit_loading and race.circuit_cancel.is_visible_in_tree(),"the loading screen offers cancellation")
		event.pressed = true
		root.push_input(event)
		event.pressed = false
		root.push_input(event)
		for frame in range(4): await process_frame
		check(not race.circuit_loading and race.track.get_instance_id()==original_track and race.profile.circuit=="monza",
			"Back cancels without changing the loaded track or selection")
		check(root.gui_get_focus_owner()==miami and race.menu.focused_circuit=="miami" and race.menu.scroll.scroll_vertical==original_scroll,
			"cancel restores the preview and scroll at the end of the grid")
	race.menu.requested.emit("circuit_spa")
	await process_frame
	await process_frame
	race.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await process_frame
	await process_frame
	check(not race.circuit_loading and not race.circuit_loading_layer.visible,"interrupted loading is cleared")
	check(race.profile.circuit=="monza" and race.track.get_script().resource_path==Race.COURSE_PATHS.monza,"interruption retains the original circuit")
	check(root.disable_3d==previous_disable_3d,"interruption restores the viewport")
	check(race.menu.visible and race.menu.page=="circuits" and paused,"interruption restores the picker")
	race.menu.close_page()
	check(race.menu.page=="home","menu remains usable after interruption")
	race.menu.open("circuits","circuit")
	var started := Time.get_ticks_usec()
	race.menu.requested.emit("circuit_spa")
	var longest := Time.get_ticks_usec()-started
	check(race.circuit_loading and race.circuit_loading_layer.visible,"loading overlay is shown")
	check(race.profile.circuit=="monza" and race.track.get_script().resource_path==Race.COURSE_PATHS.monza,"old circuit remains active while loading")
	var phases := {}
	phases[race.circuit_loading_label.text] = true
	# A repeated selection must not start a second load or leave the loading page.
	var repeated_at := Time.get_ticks_usec()
	race.menu.requested.emit("circuit_spa")
	race.menu.requested.emit("circuit_suzuka")
	race.menu.requested.emit("race")
	longest = maxi(longest,Time.get_ticks_usec()-repeated_at)
	check(not race.session_active,"race request is ignored while loading")
	var frames := 0
	var previous := Time.get_ticks_usec()
	while Time.get_ticks_usec()-started<120000000:
		await process_frame
		var now := Time.get_ticks_usec()
		longest = maxi(longest,now-previous)
		previous = now
		frames += 1
		if race.circuit_loading:
			check(race.circuit_loading_layer.visible,"loading overlay stays visible")
			check(race.profile.circuit=="monza" and race.track.get_script().resource_path==Race.COURSE_PATHS.monza,"old circuit remains active until commit")
			phases[race.circuit_loading_label.text] = true
		if race.menu.page=="home" and race.profile.circuit=="spa" and race.track.get_script().resource_path==Race.COURSE_PATHS.spa:
			break
	var total := Time.get_ticks_usec()-started
	print("picker spa: %.2f ms total, %.2f ms longest main-thread interval, %d process frames" % [total/1000.0,longest/1000.0,frames])
	check(frames>1,"picker load advances over multiple frames")
	check(phases.size()>1,"loading progress changes across phases")
	check(not race.circuit_loading and not race.circuit_loading_layer.visible,"loading overlay is cleared")
	check(race.menu.page=="home","picker returns to its parent page")
	check(race.menu.visible and paused,"home menu is visible and the tree is paused")
	check(race.profile.circuit=="spa" and race.track.get_script().resource_path==Race.COURSE_PATHS.spa,"selected circuit and profile agree")
	check(race.cars.size()==6 and race.driver_plans.size()==6,"six-car grid and plans ready")
	race.menu.requested.emit("race")
	check(race.session_active and race.mode=="race","race starts after picker load")
	for i in range(race.cars.size()):
		check(is_equal_approx(race.cars[i].s,Track.grid_station(race.grid_slot(i))),"race grid slot %d" % i)
	print("FAILURES ",failures)
	race.queue_free()
	quit(1 if failures else 0)
