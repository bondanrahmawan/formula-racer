extends SceneTree

const Race := preload("res://src/race/race.gd")
const Online := preload("res://src/race/online.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func caption_fits(button: Button) -> bool:
	if not is_instance_valid(button) or button.autowrap_mode!=TextServer.AUTOWRAP_WORD_SMART:
		return false
	var margins := button.get_theme_stylebox("normal").get_minimum_size()
	var size := button.get_theme_font("font").get_multiline_string_size(button.text,
		HORIZONTAL_ALIGNMENT_LEFT,button.size.x-margins.x,button.get_theme_font_size("font_size"))
	return size.y<=button.size.y-margins.y+1.0 and root.get_visible_rect().encloses(button.get_global_rect())

func run() -> void:
	root.size = Vector2i(1280,720)
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://menu_lobby_test_driver.cfg"
	race.profile.persist = false
	root.add_child(race)
	race.profile.options.qualifying = true
	race.profile.options.grid_size = 4
	race.profile.options.laps = 2
	race.select_circuit("monza",false)
	var menu := race.menu
	var online := race.online
	online.set_process(false)
	online.address = ""
	online.address_draft = ""

	menu.show_page("online")
	menu.find_row("online_join").pressed.emit()
	var entry := root.gui_get_focus_owner() as LineEdit
	check(is_instance_valid(entry) and entry.get_meta("key","")=="online_address",
		"Join focuses the empty address")
	if is_instance_valid(entry):
		entry.text_submitted.emit("")
		check(menu.page=="online_join" and root.gui_get_focus_owner()==entry,
			"Submitting an empty address leaves focus on the field")
		var rejected := "https://bad host:99999"
		entry.text = rejected
		entry.text_submitted.emit(rejected)
		var error_shown := menu.column.get_children().any(func(child: Node) -> bool:
			return child is Label and child.visible and child.text=="Enter a valid host address")
		check(menu.page=="online_join" and root.gui_get_focus_owner()==entry and entry.text==rejected and error_shown,
			"Invalid address stays editable with its inline error")
		check(online.role==Online.Role.OFF and online.socket==null,
			"Malformed input starts no connection")
	check(Online.socket_url("localhost:18787")=="ws://127.0.0.1:18787"
		and Online.socket_url("ws://192.168.1.50:8787/lobby")=="ws://192.168.1.50:8787/lobby"
		and Online.socket_url("https://game.trycloudflare.com")=="wss://game.trycloudflare.com",
		"Local, LAN and public invite forms normalize to WebSocket URLs")

	# Populate the lobby's presentation state without opening a socket or tunnel.
	online.role = Online.Role.HOST
	online.server = TCPServer.new()
	for index in range(5):
		online.peers.append({"greeted":true,"name":"Guest %d" % index,"seat":-1,"watching":false})
	# Stress the caption width without loading a second circuit.
	race.profile.circuit = "austin"
	race.profile.options.laps = 12
	menu.show_page("home")
	var home := menu.find_row("race")
	check(is_instance_valid(home) and home.text.contains("No qualifying") and home.text.contains("Circuit of the Americas")
		and home.text.contains("12 laps") and home.text.contains("4/4 seats"),
		"Hosted Home start shows effective format and caps reserved seats at field size")
	for frame in range(6): await process_frame
	check(caption_fits(home),"The hosted Home caption fits the 720p button with a long circuit name")
	var caption := home.text if is_instance_valid(home) else ""
	menu.show_page("online")
	var start := menu.find_row("online_race")
	var invite := menu.find_row("online_copy")
	check(is_instance_valid(start) and start.text==caption and root.gui_get_focus_owner()==start,
		"The hosted lobby shares the Home start caption and focuses Start race")
	check(is_instance_valid(invite) and invite.disabled and is_instance_valid(menu.find_row("online_copy_local")),
		"Copy invite waits for a public address, with a separate local test copy action")
	for frame in range(6): await process_frame
	check(caption_fits(start),"The hosted lobby caption fits the 720p button with a long circuit name")
	race.profile.circuit = "monza"
	race.profile.options.laps = 2
	online.peers.clear()
	online.tunnel_url = "https://game.trycloudflare.com"
	online.dirty = true
	online._process(0.0)
	check(is_instance_valid(invite) and not invite.disabled and root.gui_get_focus_owner()==start,
		"The existing invite button becomes available without rebuilding or moving focus")
	if is_instance_valid(invite): invite.grab_focus()
	online.tunnel_url = ""
	online.dirty = true
	online._process(0.0)
	check(is_instance_valid(invite) and invite.disabled and root.gui_get_focus_owner()==start,
		"Copy invite disables and returns focus to Start race when the public address goes away")
	if is_instance_valid(start): start.pressed.emit()
	check(race.session_active and race.mode=="race" and race.profile.options.qualifying,
		"Hosted start skips qualifying and preserves the saved qualifying choice")
	online.stop_hosting()
	print("FAILURES ",failures)
	quit(1 if failures else 0)
