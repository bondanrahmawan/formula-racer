extends SceneTree

const Menu := preload("res://src/race/race_menu.gd")
const Profile := preload("res://src/data/driver_profile.gd")

var menu: Menu
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func run() -> void:
	root.size = Vector2i(1280,720)
	menu = Menu.new()
	menu.profile = Profile.new()
	menu.profile.persist = false
	root.add_child(menu)
	menu.live = func() -> bool: return true
	menu.show_page("pause")
	await check_settings_navigation()
	choose("controls")
	choose("remap")

	var binding := menu.find_row("pads:aero")
	binding.grab_focus()
	await process_frame
	await process_frame
	var scroll_position := menu.scroll.scroll_vertical
	binding.pressed.emit()
	check(scroll_position>0 and menu.help.visible and menu.help.text.contains("straight mode")
		and root.get_visible_rect().encloses(menu.help.get_global_rect())
		and root.get_visible_rect().encloses(menu.key_hints.get_global_rect())
		and menu.key_hints.text=="ESC / START   CANCELS",
		"the bottom binding's capture prompt and cancellation shortcuts are visible over a live race")

	press_pad(JOY_BUTTON_B)
	check(menu.capture=="aero" and menu.help.text.contains("already operates manual override")
		and menu.profile.pads.aero==Profile.PADS.aero,
		"B is treated as a binding during capture and its conflict appears in the footer")
	press_pad(JOY_BUTTON_BACK)
	check(menu.capture=="aero" and menu.help.text.contains("reserved"),"a reserved control leaves capture armed for another try")
	press_pad(JOY_BUTTON_START)
	check(menu.capture.is_empty() and menu.page=="remap" and root.gui_get_focus_owner()==binding
		and menu.scroll.scroll_vertical==scroll_position and menu.key_hints.text.contains("ESC / B   BACK"),
		"Start cancels and keeps the same binding focused at the same scroll position")

	var keyboard_binding := menu.find_row("keys:aero")
	keyboard_binding.pressed.emit()
	press_key(KEY_UP)
	check(menu.capture=="aero" and menu.help.text.contains("reserved"),"an arrow key shows a reserved-key error in the footer")
	press_key(KEY_ESCAPE)
	check(menu.capture.is_empty() and root.gui_get_focus_owner()==keyboard_binding
		and menu.profile.keys.aero==Profile.KEYS.aero,"Escape cancels keyboard capture without changing the assignment")
	keyboard_binding.pressed.emit()
	press_key(KEY_G)
	binding.pressed.emit()
	press_pad(JOY_BUTTON_DPAD_DOWN)
	check(menu.capture.is_empty() and menu.profile.keys.aero==KEY_G and menu.profile.pads.aero==JOY_BUTTON_DPAD_DOWN
		and keyboard_binding.text==menu.profile.binding_name("keys","aero")
		and binding.text==menu.profile.binding_name("pads","aero") and root.gui_get_focus_owner()==binding,
		"valid keyboard and controller assignments update the existing rows and end capture")

	menu.find_row("restore").pressed.emit()
	check(menu.page=="restore_controls" and root.gui_get_focus_owner()==menu.find_row("keep_controls"),
		"restoring both devices asks first and focuses Keep bindings")
	press_key(KEY_ESCAPE)
	check(menu.page=="remap" and root.gui_get_focus_owner()==menu.find_row("restore")
		and menu.profile.keys.aero==KEY_G and menu.profile.pads.aero==JOY_BUTTON_DPAD_DOWN,
		"canceling restore preserves both custom bindings and focuses Restore defaults")
	menu.find_row("restore").pressed.emit()
	menu.find_row("confirm_restore").pressed.emit()
	check(menu.page=="remap" and root.gui_get_focus_owner()==menu.find_row("restore")
		and menu.profile.keys==Profile.KEYS and menu.profile.pads==Profile.PADS,
		"confirming restore resets both devices and returns to Restore defaults")
	press_key(KEY_ESCAPE)
	check(menu.page=="controls" and root.gui_get_focus_owner()==menu.find_row("remap"),
		"Back from remapping returns to the focused Remap link in Controls")
	press_key(KEY_ESCAPE)
	check(menu.page=="settings" and root.gui_get_focus_owner()==menu.find_row("controls"),
		"Back from Controls restores focus to its category link in Settings")

	await check_calibration()
	await check_driver_focus()
	menu.profile.championship_history = [[{"round":1,"team":0,"total":25,"circuit":"monza",
		"start":2,"finish":1,"stops":1,"penalty":0,"points":25,"leader":0,"previous":-1}],[]]
	menu.show_page("driver")
	choose("history")
	check(menu.page=="history" and menu.history_index==0,"Driver opens the latest recorded season")
	choose("next_season")
	check(menu.history_index==1,"history can show the new season before round one")
	menu.back()
	check(menu.page=="driver" and root.gui_get_focus_owner()==menu.find_row("history"),"history returns to Driver")
	menu.show_page("credits")
	for _frame in range(6): await process_frame
	check(menu.credits_text.scroll_vertical==0 and menu.column.size.y<=menu.scroll.size.y,
		"Credits starts at the beginning and fits at 720p")
	choose("licenses")
	for _frame in range(6): await process_frame
	check(menu.page=="licenses" and menu.credits_text.text.contains(Engine.get_license_text())
		and menu.column.size.y<=menu.scroll.size.y,"licenses fit separately and include the engine notice")
	press_key(KEY_PAGEDOWN)
	check(menu.credits_text.scroll_vertical>0,"Page Down scrolls licenses")
	press_pad(JOY_BUTTON_LEFT_SHOULDER)
	check(menu.credits_text.scroll_vertical==0,"left shoulder pages back to the start")
	menu.back()
	check(menu.page=="credits" and root.gui_get_focus_owner()==menu.find_row("licenses"),"Back restores Licenses focus")
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func check_settings_navigation() -> void:
	choose("settings")
	await check_settings_fit(["driving_aids","controls","audio","graphics","hud","back"])
	var categories := {
		"driving_aids":["steering_aid","traction_aid","abs","stability_aid","aero_aid","racing_line","back"],
		"controls":["sensitivity","dead_zone","vibration","remap","calibrate","back"],
		"audio":["engine","radio_volume","radio_frequency","effects","music","back"],
		"graphics":["detail","fullscreen","frame_limit","camera","field_of_view","camera_shake","frame_rates","back"],
		"hud":["fps_counter","wall_clock","name_tags","ghost","back"],
	}
	for category: String in categories:
		choose(category)
		check(menu.page==category and menu.live_status.visible,"Settings opens "+category+" with its live race warning")
		await check_settings_fit(categories[category])
		if category=="audio":
			var voice := menu.find_row("radio_volume")
			voice.grab_focus()
			var previous: float = menu.profile.options.radio_volume
			var next: float = menu.stepped(menu.option_values("radio_volume"),previous,1)
			press_key(KEY_RIGHT)
			check(is_equal_approx(menu.profile.options.radio_volume,next) and menu.find_row("radio_volume")==voice
				and voice.has_focus() and menu.row_text(voice).ends_with("%d%%" % roundi(next*100)),
				"Audio edits the current engineer volume in place and keeps focus")
			press_key(KEY_LEFT)
			var frequency := menu.find_row("radio_frequency")
			frequency.grab_focus()
			check(menu.row_text(frequency).ends_with("Balanced"),"Radio frequency defaults to Balanced")
			press_key(KEY_RIGHT)
			check(menu.profile.options.radio_frequency==2 and frequency.has_focus()
				and menu.row_text(frequency).ends_with("Detailed"),"Audio changes radio frequency in place")
			press_key(KEY_RIGHT)
			check(menu.profile.options.radio_frequency==0 and menu.row_text(frequency).ends_with("Essential"),
				"Radio frequency wraps from Detailed to Essential")
		press_key(KEY_ESCAPE)
		check(menu.page=="settings" and root.gui_get_focus_owner()==menu.find_row(category),
			"Back restores the "+category+" link in Settings")
	press_key(KEY_ESCAPE)
	check(menu.page=="pause" and root.gui_get_focus_owner()==menu.find_row("settings"),
		"Back from Settings restores its link in Pause")
	press_pad(JOY_BUTTON_A)
	check(menu.page=="settings" and root.gui_get_focus_owner()==menu.find_row("hud"),
		"Reopening Settings from Pause with A focuses the last category")

# A controller with a worn brake that rests at 30%: Controls warns of it, and Calibrate pedals
# measures both triggers and saves them for that controller, after which the car reads the brake
# from its rest.
func check_calibration() -> void:
	menu.profile.bind_controls()
	menu.show_page("calibrate")
	check(menu.find_row("calibration_start")==null and menu.find_row("back")!=null,"with no controller, Calibrate pedals asks for one")
	menu.pedals.test_guid = "test-pad"
	trigger(JOY_AXIS_TRIGGER_LEFT,0.3)
	trigger(JOY_AXIS_TRIGGER_RIGHT,0.0)
	menu.show_page("controls")
	var warned := false
	menu.pedals.watch(0.3,false)
	menu.pedals.watch(0.1,false)
	menu.show_page("controls")
	for item in menu.column.get_children():
		if item is Label and item.text.contains("brake trigger rests at 30%"): warned = true
	check(warned,"Controls warns of a brake trigger resting at 30%")
	choose("calibrate")
	check(menu.page=="calibrate" and menu.pedal_meters.size()==2 and menu.find_row("calibration_start")!=null,"Calibrate pedals shows both pedals and Start calibration")
	choose("calibration_start")
	await wait_step("gas",3.0)
	check(menu.calibration_step=="gas" and absf(menu.calibration_readings.brake_rest-0.3)<0.01 and menu.calibration_readings.gas_rest==0.0,"released triggers record their rests: brake 30%, throttle 0%")
	trigger(JOY_AXIS_TRIGGER_RIGHT,0.97)
	await process_frame
	trigger(JOY_AXIS_TRIGGER_RIGHT,0.0)
	await wait_step("brake",1.0)
	trigger(JOY_AXIS_TRIGGER_LEFT,1.0)
	await process_frame
	trigger(JOY_AXIS_TRIGGER_LEFT,0.3)
	await wait_step("done",1.0)
	check(menu.calibration_step=="done" and is_equal_approx(menu.calibration_readings.gas_full,0.97) and menu.calibration_readings.brake_full==1.0
		and menu.calibration_status.text.contains("does not return fully") and root.gui_get_focus_owner()==menu.find_row("calibration_save"),
		"pressing each trigger fully and letting go records its full reading and offers Save")
	choose("calibration_save")
	check(menu.profile.pedal_calibration.has("test-pad") and menu.pedals.calibrated and menu.calibration_status.text.contains("Saved")
		and menu.find_row("calibration_clear")!=null,"Save keeps the readings for this controller")
	check(menu.pedals.value("brake")==0.0,"after calibration the brake resting at 30% gives no brake")
	trigger(JOY_AXIS_TRIGGER_RIGHT,0.97)
	check(menu.pedals.value("gas")==1.0,"a throttle that presses to 97% gives full throttle")
	trigger(JOY_AXIS_TRIGGER_RIGHT,0.0)
	check(Profile.checked_calibration({"test-pad":menu.profile.pedal_calibration["test-pad"],"bad":{"gas_rest":0.5,"gas_full":0.6,"brake_rest":0.0,"brake_full":1.0},7:{}})=={"test-pad":menu.profile.pedal_calibration["test-pad"]},
		"a saved calibration loads back, and one with too little travel is dropped")
	# Saved to a file of its own (no player data is touched) and loaded back.
	var folder := "user://calibration_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(folder)
	var saved := Profile.new()
	saved.file = folder.path_join("driver.cfg")
	saved.pedal_calibration = menu.profile.pedal_calibration.duplicate(true)
	saved.save_driver()
	saved.flush_io()
	var loaded := Profile.new()
	loaded.file = saved.file
	loaded.load_driver()
	var same: bool = loaded.pedal_calibration.keys()==menu.profile.pedal_calibration.keys()
	if same:
		for reading: String in menu.profile.pedal_calibration["test-pad"]:
			same = same and absf(float(loaded.pedal_calibration["test-pad"][reading])-float(menu.profile.pedal_calibration["test-pad"][reading]))<0.0001
	check(same,"the calibration is saved in the profile and loads back")
	for name in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	choose("calibration_clear")
	check(not menu.profile.pedal_calibration.has("test-pad") and not menu.pedals.calibrated,"Clear saved calibration forgets the controller")
	press_key(KEY_ESCAPE)
	check(menu.page=="controls" and root.gui_get_focus_owner()==menu.find_row("calibrate"),"Back from Calibrate pedals returns to its link in Controls")
	trigger(JOY_AXIS_TRIGGER_LEFT,0.0)
	menu.pedals.test_guid = ""
	menu.pedals.use_controller("")

func wait_step(step: String, seconds: float) -> void:
	var waited := 0
	while menu.calibration_step!=step and waited<seconds*240:
		await process_frame
		waited += 1

func trigger(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func check_settings_fit(expected: Array) -> void:
	for _frame in range(6): await process_frame
	var buttons := menu.rows()
	var keys := buttons.map(func(item: Button) -> String: return item.get_meta("key"))
	var clip := menu.scroll.get_global_rect().intersection(root.get_visible_rect())
	check(keys==expected and menu.scroll.scroll_vertical==0
		and buttons.all(func(item: Button) -> bool: return clip.encloses(item.get_global_rect())),
		"All "+menu.page+" choices and Back fit in the 720p viewport without scrolling")

func choose(key: String) -> void:
	var item := menu.find_row(key)
	if item==null:
		check(false,"Missing "+key+" on "+menu.page)
		return
	item.grab_focus()
	press_key(KEY_ENTER)

func check_driver_focus() -> void:
	menu.show_page("driver")
	var entry := root.gui_get_focus_owner() as LineEdit
	check(entry!=null and entry.get_meta("key","")=="driver_name","Driver starts with its name field focused")
	press_key(KEY_K,"K".unicode_at(0))
	await process_frame
	check(menu.profile.driver_name=="K","the focused name can be edited with the keyboard")
	press_pad(JOY_BUTTON_B)
	check(menu.page=="driver" and entry!=null and not entry.is_editing(),"B closes name editing before leaving Driver")
	press_pad(JOY_BUTTON_A)
	check(entry!=null and entry.is_editing(),"A opens name editing on a focused field")
	press_key(KEY_TAB)
	var said := root.gui_get_focus_owner() as LineEdit
	check(said!=null and said.get_meta("key","")=="spoken_name","Tab moves from the name to how it is said")
	press_key(KEY_TAB)
	check(root.gui_get_focus_owner()==menu.find_row("recent_performance"),"Tab moves from how the name is said to performance")
	press_key(KEY_ENTER)
	check(menu.page=="recent_performance","Enter opens the focused performance page")
	press_key(KEY_ESCAPE)
	check(menu.page=="driver" and root.gui_get_focus_owner()==menu.find_row("recent_performance"),
		"Back from performance restores focus to the link")

func press_key(code: Key, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = unicode
	event.pressed = true
	root.push_input(event)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	root.push_input(release)

func press_pad(code: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = true
	root.push_input(event)
	var release := event.duplicate() as InputEventJoypadButton
	release.pressed = false
	root.push_input(release)
