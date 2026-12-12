extends SceneTree

const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Online := preload("res://src/race/online.gd")
const Tyres := Race.Tyres
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS ",message)
	else:
		push_error(message)
		failures += 1

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func pad(index: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	race._input(event)

func menu_text() -> String:
	var labels := PackedStringArray()
	for child in race.menu.column.get_children():
		if child is Label: labels.append(child.text)
	return "\n".join(labels)

func check_offline() -> void:
	var menu := race.menu
	race.call_pit()
	check(paused and menu.visible and menu.page=="pit_tyres" and root.gui_get_focus_owner()==menu.find_row("resume"),"pit strategy pauses offline and focuses Stay out")
	var summary := menu_text()
	check(summary.contains("Hard fitted · 37% wear") and summary.contains("Damp · Drying") and summary.contains("Recommended if pitting · Intermediate"),"pit strategy shows mounted tyres, limiting wear, the drying line and its recommended compound")
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(not paused and not menu.visible and not race.pit_called[0],"repeated confirmation resumes without booking a stop")
	race.call_pit()
	menu.back()
	check(not paused and not menu.visible and not race.pit_called[0],"Back stays out")
	race.call_pit()
	menu.find_row("box_inter").pressed.emit()
	check(not paused and race.pit_called[0] and race.next_compound[0]==Tyres.INTER and race.cars[0].compound==Tyres.HARD,"explicit compound selection books a stop without changing mounted tyres")
	race.menu_command("box_wet")
	check(race.next_compound[0]==Tyres.INTER,"a hidden pit menu cannot change a pending order")
	race.call_pit()
	check(not race.pit_called[0],"a second pit call cancels the pending stop")

func check_live_radio() -> void:
	var menu := race.menu
	var radio := race.radio
	race.call_pit()
	race.online.role = Online.Role.HOST
	race.online.peers.append({"seat":1,"greeted":true,"watching":false,"name":"Guest","socket":WebSocketPeer.new()})
	race.refresh_pause_state()
	check(not paused and not menu.visible and radio.selecting and radio.orders,"a shared race switches an open pit menu to live radio")
	check(radio.pit_context.text.contains("Hard fitted · 37% wear") and radio.pit_context.text.contains("Intermediate"),"live pit orders show the same car and road information")
	race.line_wetness = 0.8
	race.wetness = 0.8
	race.wet = true
	race.elapsed += 0.6
	radio._process(0.0)
	check(radio.pit_context.text.contains("Wet · Rain falling") and radio.pit_context.text.contains("Recommended if pitting · Wet"),"open radio orders update as grip changes")
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_A)
	check(not paused and not radio.visible and not race.pit_called[0],"repeated controller confirmation closes radio safely")
	race.call_pit()
	pad(JOY_BUTTON_DPAD_DOWN)
	check(radio.selected==1 and radio.shortcuts.text.contains("D-pad") and radio.shortcuts.text.contains("B  Close"),"controller hints match the live radio controls")
	pad(JOY_BUTTON_B)
	check(not radio.visible and not race.pit_called[0],"controller B closes without a pit order")
	race.profile.pads.radio = JOY_BUTTON_DPAD_DOWN
	race.profile.keys.radio = KEY_BRACKETLEFT
	race.profile.bind_controls()
	pad(JOY_BUTTON_DPAD_DOWN)
	check(radio.selecting and not radio.orders,"remapped controller radio opens")
	pad(JOY_BUTTON_DPAD_DOWN)
	check(radio.selected==1,"D-pad still navigates when the radio toggle shares its binding")
	pad(JOY_BUTTON_B)
	key(KEY_BRACKETLEFT)
	check(radio.shortcuts.text.contains("↑ / ↓") and radio.shortcuts.text.contains(race.profile.binding_name("keys","radio")+"  Close"),"keyboard hints show the remapped radio key and available navigation")
	key(KEY_DOWN)
	check(radio.selected==2,"alternate keyboard navigation moves through radio questions")
	key(KEY_BRACKETLEFT)
	check(not radio.visible,"the remapped keyboard radio key closes the overlay")
	race.call_pit()
	key(KEY_DOWN)
	key(KEY_KP_ENTER)
	check(not paused and race.pit_called[0] and race.next_compound[0]==Tyres.SOFT,"navigating to a compound and pressing keypad Enter books it live")
	race.call_pit()
	race.online.peers.clear()
	race.online.role = Online.Role.OFF

func check_pause_replays() -> void:
	var menu := race.menu
	menu.replay_ready = func() -> bool: return true
	menu.crash_ready = func() -> bool: return true
	race.open_pause()
	var latest := menu.find_row("replay")
	var crash := menu.find_row("replay_crash")
	check(paused and menu.rows()[0]==menu.find_row("resume") and root.gui_get_focus_owner()==menu.find_row("resume"),"Resume remains first and focused in Pause")
	check(menu_text().contains("REPLAYS") and latest!=null and crash!=null and crash.get_index()==latest.get_index()+1,"both replay commands are under one heading with direct access")
	menu.back()

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://menu_pit_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.circuit = "monza"
	race.profile.options.grid_size = 2
	race.profile.options.radio_volume = 0.0
	root.add_child(race)
	race.start_session("race")
	race.countdown = 0.0
	race.grid_intro = 0.0
	race.cars[0].compound = Tyres.HARD
	race.cars[0].wear.fill(0.1)
	race.cars[0].wear[0] = 0.37
	race.line_wetness = 0.4
	race.wetness = 0.65
	race.wet = false
	check_offline()
	check_live_radio()
	check_pause_replays()
	print("Pit menu failures: ",failures)
	quit(1 if failures else 0)
