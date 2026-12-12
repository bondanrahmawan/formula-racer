extends SceneTree

const Race := preload("res://src/race/race.gd")
const Online := preload("res://src/race/online.gd")
const Menu := preload("res://src/race/race_menu.gd")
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

func visible_text(menu: Menu) -> String:
	var captions := PackedStringArray()
	for child in menu.column.get_children():
		if (child is Label or child is Button) and child.visible: captions.append(child.text)
	return "\n".join(captions)

func test_guest_states(race: Race) -> void:
	var menu := race.menu
	var online := race.online
	# Use the normal navigation and synthetic protocol messages without connecting a socket.
	menu.show_page("home")
	menu.find_row("online").pressed.emit()
	var builds := menu.builds
	var back := menu.find_row("back")
	var leave := menu.find_row("online_leave")
	var watch := menu.find_row("online_watch")
	var resume := menu.find_row("online_resume")
	online.role = Online.Role.GUEST
	online.socket = WebSocketPeer.new()
	online.address = "https://game.trycloudflare.com"
	online.address_draft = online.address
	online.dirty = true
	online.refresh_menu()
	check(visible_text(menu).contains("Guest · Connecting") and leave.visible and leave.text=="Cancel connection"
		and root.gui_get_focus_owner()==back,"Connecting shows the guest role, address and cancel action")
	online.opened = true
	online.dirty = true
	online.refresh_menu()
	check(visible_text(menu).contains("Guest · Waiting for the host"),"An open socket shows that the host has yet to accept")
	online.guest_text(JSON.stringify({"type":"welcome","host":"Alba"}))
	online.guest_text(JSON.stringify({"type":"lobby","status":"Race at Monza · lap 1 of 2",
		"next":"Next race · No qualifying · Monza · 2 laps · 2/4 seats","players":["Alba · host","Bea · waiting"],"watch":true}))
	online.refresh_menu()
	var waiting := visible_text(menu)
	check(waiting.contains("Guest · Waiting for the next race") and waiting.contains("Bea · waiting")
		and waiting.contains("Next race · No qualifying · Monza · 2 laps · 2/4 seats") and watch.visible
		and leave.text=="Leave the lobby" and root.gui_get_focus_owner()==back and menu.builds==builds,
		"The roster, next race and Watch update without rebuilding or stealing focus")
	watch.grab_focus()
	online.guest_text(JSON.stringify({"type":"lobby","status":"The host is in the menu","watch":false}))
	online.refresh_menu()
	check(not watch.visible and root.gui_get_focus_owner()==back and menu.builds==builds,
		"When the focused race stops being watchable, Back takes focus")

	race.session_active = true
	race.mode = "race"
	race.race_laps = 2
	online.in_race = true
	online.dirty = true
	online.refresh_menu()
	check(visible_text(menu).contains("Guest · Racing") and resume.visible and resume.text=="Return to race",
		"A racing guest can return to their race")
	resume.grab_focus()
	online.in_race = false
	online.watching = true
	online.dirty = true
	online.refresh_menu()
	check(visible_text(menu).contains("Guest · Watching") and resume.text=="Return to broadcast"
		and root.gui_get_focus_owner()==resume and menu.builds==builds,"The broadcast return action keeps focus")
	race.session_active = false
	online.watching = false
	back.pressed.emit()
	check(menu.page=="home" and online.is_guest() and root.gui_get_focus_owner()==menu.find_row("online"),
		"Back restores the Home Online row without leaving the lobby")
	menu.find_row("online").pressed.emit()
	leave = menu.find_row("online_leave")
	leave.grab_focus()
	builds = menu.builds
	online.guest_text(JSON.stringify({"type":"refused","reason":"The host runs another version of the game"}))
	online.refresh_menu()
	var retry := menu.find_row("online_retry")
	var edit := menu.find_row("online_join")
	check(visible_text(menu).contains("Guest · Disconnected") and visible_text(menu).contains("another version")
		and retry.visible and retry.text=="Retry connection" and edit.visible and root.gui_get_focus_owner()==retry
		and menu.builds==builds and online.socket==null,"A refused connection offers Retry and Edit in place")
	edit.pressed.emit()
	var retained := menu.column.get_children().filter(func(child: Node) -> bool: return child is LineEdit)
	check(retained.size()==1 and retained[0].text==online.address_draft and retained[0].text==online.address
		and root.gui_get_focus_owner()==retained[0],"Editing after a connection failure focuses the retained address")
	menu.back()
	check(menu.page=="online" and root.gui_get_focus_owner()==menu.find_row("online_join"),
		"Back from Edit address restores the originating action")

	online.role = Online.Role.GUEST
	online.socket = WebSocketPeer.new()
	online.guest_note = ""
	online.dirty = true
	online.refresh_menu()
	leave = menu.find_row("online_leave")
	leave.grab_focus()
	leave.pressed.emit()
	check(menu.page=="online" and not online.is_guest() and online.socket==null
		and visible_text(menu).contains("Offline") and root.gui_get_focus_owner()==menu.find_row("back"),
		"Leave disconnects and keeps Online open with a safe focus target")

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
		check(online.address_draft==rejected,"Rejected input is retained as the Join draft")
	check(Online.socket_url("localhost:18787")=="ws://127.0.0.1:18787"
		and Online.socket_url("ws://192.168.1.50:8787/lobby")=="ws://192.168.1.50:8787/lobby"
		and Online.socket_url("https://game.trycloudflare.com")=="wss://game.trycloudflare.com",
		"Local, LAN and public invite forms normalize to WebSocket URLs")
	test_guest_states(race)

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
	check(visible_text(menu).contains("Waiting players join"),"Home explains that waiting players join the hosted race")
	for frame in range(6): await process_frame
	check(caption_fits(home),"The hosted Home caption fits the 720p button with a long circuit name")
	var caption := home.text if is_instance_valid(home) else ""
	menu.show_page("online")
	var start := menu.find_row("online_race")
	var invite := menu.find_row("online_copy")
	check(is_instance_valid(start) and start.text==caption and root.gui_get_focus_owner()==start,
		"The hosted lobby shares the Home start caption and focuses Start race")
	check(visible_text(menu).contains("Host · Hosting") and visible_text(menu).contains("Players · Host")
		and visible_text(menu).contains("Guest 4") and visible_text(menu).contains("Waiting players join"),
		"The hosted lobby shows its role, roster and what starting does")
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
	online.tunnel_note = "Could not open a public invite."
	online.dirty = true
	online._process(0.0)
	check(is_instance_valid(invite) and invite.disabled and root.gui_get_focus_owner()==start,
		"Copy invite disables and returns focus to Start race when the public address goes away")
	check(menu.find_row("online_retry_invite").visible,"A host can retry a failed public invite while keeping the lobby open")
	if is_instance_valid(start): start.pressed.emit()
	check(race.session_active and race.mode=="race" and race.profile.options.qualifying,
		"Hosted start skips qualifying and preserves the saved qualifying choice")
	online.stop_hosting()
	print("FAILURES ",failures)
	quit(1 if failures else 0)
