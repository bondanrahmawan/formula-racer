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
		"controls":["sensitivity","dead_zone","vibration","remap","back"],
		"audio":["engine","radio_volume","radio_frequency","effects","music","back"],
		"graphics":["detail","fullscreen","frame_limit","camera_shake","back"],
		"hud":["fps_counter","name_tags","ghost","back"],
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
	check(root.gui_get_focus_owner()==menu.find_row("recent_performance"),"Tab moves from the name to performance")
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
