extends SceneTree

# Use a disconnected peer to exercise menu transitions synchronously, without a server.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Online := preload("res://src/race/online.gd")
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

func choose(key: String) -> void:
	var button := race.menu.find_row(key)
	if button==null:
		check(false,"Missing "+key+" on "+race.menu.page)
		return
	button.grab_focus()
	button.pressed.emit()

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://menu_shared_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.circuit = "monza"
	race.profile.options.qualifying = false
	root.add_child(race)
	var online := race.online
	var menu := race.menu
	race.menu_command("race")
	race.open_pause()
	check(paused and menu.heading.text=="Paused" and menu.find_row("restart")!=null,"solo pause still stops the race and permits restart")
	menu.back()
	online.role = Online.Role.HOST
	online.peers.append({"seat":1,"greeted":true,"watching":false,"name":"Guest","socket":WebSocketPeer.new()})
	race.open_pause()
	check(not paused and menu.heading.text.to_lower().contains("live") and race.driver(0.016)==Vector3(0,0,1),"host overlay identifies a moving race and applies brakes")
	check(menu.find_row("restart")==null,"shared race cannot be restarted from pause")
	choose("settings")
	check(not paused and menu.page=="settings" and menu.live_status.visible and menu.live_status.text.contains("brakes"),"settings retain the live braking warning")
	choose("controls")
	check(menu.page=="controls" and menu.live_status.visible,"the controls category retains the live warning")
	choose("remap")
	check(menu.live_status.visible and menu.page=="remap","the live warning follows nested remapping")
	menu.back()
	check(menu.page=="controls" and root.gui_get_focus_owner()==menu.find_row("remap"),"Back restores the remapping link")
	menu.back()
	check(menu.page=="settings" and root.gui_get_focus_owner()==menu.find_row("controls"),"Back restores the controls category")
	menu.back()
	check(menu.page=="pause" and root.gui_get_focus_owner()==menu.find_row("settings"),"Back restores the live overlay's Settings action")
	choose("end_shared_race")
	check(menu.page=="end_shared_race_confirm" and root.gui_get_focus_owner()==menu.find_row("keep_race_live"),"host defaults to keeping the race live")
	menu.back()
	check(menu.page=="pause" and race.session_active and root.gui_get_focus_owner()==menu.find_row("end_shared_race"),"cancel restores host exit focus")
	race.menu_command("end_shared_race_confirm")
	check(race.session_active,"a stale confirmation cannot end the race")
	race.elapsed = 3.0
	race.countdown = 0.0
	var hints := race.control_hints()
	check(hints.contains("Menu") and not hints.contains("Restart") and not hints.contains("skip grid"),"HUD only advertises available shared-race commands")
	race.menu_command("restart")
	check(race.elapsed==3.0 and menu.visible and menu.page=="pause","restart command cannot bypass a shared race exit")
	online.peers[0].seat = -1
	online.peers[0].watching = true
	race.refresh_pause_state()
	check(paused and menu.heading.text=="Paused" and menu.find_row("end_shared_race")!=null,"watchers alone retain pause and host exit protection")
	online.peers[0].seat = 1
	online.peers[0].watching = false
	race.refresh_pause_state()
	race.finished = true
	menu.show_page("results")
	menu.back()
	check(menu.page=="end_shared_race_confirm" and race.session_active,"Back on provisional host results also protects other drivers")
	choose("end_shared_race_confirm")
	check(not race.session_active and menu.page=="home","confirmed exit ends the host session")
	online.peers.clear()
	online.role = Online.Role.OFF
	for spectator in [false,true]:
		race.menu_command("race")
		online.role = Online.Role.GUEST
		online.socket = WebSocketPeer.new()
		online.in_race = not spectator
		online.watching = spectator
		menu.guest = true
		race.online_setup = {"watch":spectator}
		race.open_pause()
		check(not paused and menu.find_row("end_shared_race")==null and menu.find_row("restart")==null,"guest has no host actions")
		if spectator:
			check(menu.find_row("recover")==null and menu.find_row("resume").text.to_lower().contains("broadcast"),"spectator sees broadcast actions")
		choose("leave_shared_race")
		check(not race.session_active and online.is_guest() and not online.in_race and not online.watching,"leaving ends participation without disconnecting the lobby")
		online.role = Online.Role.OFF
		menu.guest = false
	print("Shared race menu failures: ",failures)
	quit(1 if failures else 0)
