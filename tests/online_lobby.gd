extends SceneTree

# An online lobby between two copies of the game on this computer, through a local WebSocket.
# This copy joins as a player; it starts a second copy that hosts (run with "-- host <port>
# <log>"), which writes its own checks to the log, read back at the end.
#
# The host races alone at Monza with three rivals, one lap. The player joins mid-race, waits and
# watches the host's race from car to car; a second player who connects meanwhile also waits,
# and nonsense from it does no harm. When the host starts the next race the first player takes
# car 1, on the host's circuit, laps and weather rather than their own options, starting just
# ahead of the host at the back of the grid. The lights go out together on both copies. Both
# copies race to the flag, both players' cars steered by the rival AI's commands as if from a
# controller: each copy draws the other's cars moving smoothly and the two copies' clocks agree.
# Each copy judges the car it drives: a penalty given there reaches the other, one tried on a car
# driven elsewhere is not given. The pit stop's tyre choice opens on the radio while racing.
# Both copies classify the race alike, with the same finish times, and show no podium. The
# player leaves the race and the rival AI takes the car back; the player leaves the lobby and
# gets their own field back. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Teams := preload("res://src/data/team_grid.gd")
const Online := preload("res://src/race/online.gd")
const DT := 1.0/60
const PORT := 18787
const GRID := 4
const NAME := "Tester"
# With ONLINE_TUNNEL=1 the host opens a Cloudflare quick tunnel and the player joins through it.
var through_tunnel := OS.get_environment("ONLINE_TUNNEL")=="1"
var failures := 0
var race: Race
var host_log := ""
var lines := PackedStringArray()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
		lines.append("PASS "+description)
	else:
		push_error(description)
		lines.append("FAIL "+description)
		failures += 1
	if host_log!="":
		var file := FileAccess.open(host_log,FileAccess.WRITE)
		file.store_string("\n".join(lines)+"\n")

func seconds(time: float) -> void:
	for k in range(roundi(time/DT)): await physics_frame

# Drives this copy's own car for this long with the rival AI's commands, given as a controller
# would give them.
func drive(time: float, each := Callable()) -> void:
	for k in range(roundi(time/DT)):
		var command: Vector3 = race.rival_input(race.cars[0])
		Input.action_press("pad_right",maxf(command.x,0.0))
		Input.action_press("pad_left",maxf(-command.x,0.0))
		Input.action_press("pad_gas",command.y)
		Input.action_press("pad_brake",command.z)
		await physics_frame
		if each.is_valid(): each.call()
	for action in ["pad_right","pad_left","pad_gas","pad_brake"]: Input.action_release(action)

# Drives as drive() does until a condition holds, up to limit seconds; whether it came.
func drive_until(condition: Callable, limit: float, each := Callable()) -> bool:
	var came := [false]
	var waited := [0.0]
	while not came[0] and waited[0]<limit:
		await drive(1.0,func():
			if each.is_valid(): each.call()
			if not came[0] and condition.call(): came[0] = true)
		waited[0] += 1.0
	return came[0]

# Waits up to limit seconds for a condition; whether it came.
func until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call():
		if waited>=limit: return false
		await physics_frame
		waited += DT
	return true

func make_race(grid: int, laps: int, weather: int) -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.laps = laps
	race.profile.options.grid_size = grid
	race.profile.options.weather = weather
	race.apply_options()
	race.set_weather(false)
	race.select_circuit("monza",false)
	race.online.port = PORT
	await physics_frame

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()>=3 and args[0]=="host":
		host_log = args[2]
		await hosting()
	else:
		await joining()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

# --- The host's copy ---------------------------------------------------------------------------

func hosting() -> void:
	await make_race(GRID,1,0)
	check(race.online.host(through_tunnel)=="","the host opens the lobby")
	if through_tunnel:
		check(await until(func(): return race.online.tunnel_url!="",60.0),"the tunnel opens (%s)" % race.online.tunnel_url)
		var file := FileAccess.open(host_log+".url",FileAccess.WRITE)
		file.store_string(race.online.tunnel_url)
		file.close()
	race.menu.show_page("online")
	check(page_text().contains("Players    none yet") and page_text().contains("Stop hosting"),"the host's page lists the players and can stop hosting")
	race.menu_command("race")
	check(race.mode=="race" and race.session_active,"the host races alone first")
	check(await until(func(): return race.online.greeted().size()>=1,90.0),"a player joins mid-race")
	var player: Dictionary = race.online.greeted()[0]
	check(player.name==NAME,"the player keeps their name")
	check(await until(func(): return player.watching,40.0),"the waiting player watches the race")
	check(race.online.host_lines().contains(NAME+"  ·  watching"),"the host's page shows them watching")
	check(await until(func(): return race.online.greeted().size()>=2,30.0),"a second player joins")
	check(player.seat==-1 and race.online.greeted()[1].seat==-1 and race.drivers==PackedInt32Array([Race.Driver.LOCAL,Race.Driver.AI,Race.Driver.AI,Race.Driver.AI]),"both players wait: the rival AI keeps every car")
	check(await until(func(): return race.online.greeted().size()==1,30.0),"the second player leaves")
	await seconds(1.0)
	# The race ends; the host starts the next.
	race.menu_command("restart")
	var seat := 1
	check(player.seat==seat,"the player takes car 1, beside the host's at the back of the grid")
	check(not player.watching,"racing, the player no longer watches")
	check(race.drivers[seat]==Race.Driver.REMOTE,"the car is driven from the player's computer")
	check(race.driver_name(seat)==NAME,"the car carries the player's name")
	var team := Teams.entrants(0,GRID)[seat] as int
	check(race.team_ids[seat]==team,"the car keeps its team")
	var starts := PackedFloat32Array()
	for i in range(race.cars.size()): starts.append(race.cars[i].s)
	while race.countdown>0: await physics_frame
	lines.append("LIGHTS %.4f" % Time.get_unix_time_from_system())
	race.add_penalty(seat,"track limits")
	check(race.clocks[seat].penalty==0.0,"the host gives the player's car no penalty: the player's computer judges it")
	var clock := [0.0]
	await drive(10.0,func():
		clock[0] += DT
		if clock[0]>=3.0 and race.clocks[0].penalty==0.0: race.add_penalty(0,"track limits"))
	var car := race.cars[seat]
	var driven := fposmod(car.s-starts[seat],race.track.length_m)
	check(driven>150.0 and driven<800.0,"the player's car moves up the road on the host (%.0f m)" % driven)
	var lag: float = race.remotes[seat].lag
	check(absf(lag)<2.0,"the player's clock is matched (lag %.3f s)" % lag)
	lines.append("LAG %.4f" % lag)
	check(race.clocks[seat].retired.is_empty(),"the host times the player's car without retiring it")
	for i in range(2,race.cars.size()):
		var path := fposmod(race.cars[i].s-starts[i],race.track.length_m)
		check(path>150.0,"rival %d races on the host (%.0f m)" % [i,path])
	check(await drive_until(func(): return race.clocks[seat].penalty==Race.PENALTY_SECONDS,10.0),"the penalty the player's computer gave its car reaches the host")
	# To the flag: the player's finish is the one the player's computer timed.
	check(await drive_until(func(): return race.results.size()==race.cars.size(),300.0),"every car finishes, the player's as their computer times it")
	check(race.clocks[seat].finished_at>0.0 and race.clocks[seat].lap_times.size()==1,"the host has the player's finish and lap time (%.3f s)" % race.clocks[seat].finished_at)
	await seconds(4.0)
	check(not race.podium.playing,"an online race ends without the podium")
	for i in range(race.cars.size()): lines.append("TIME %d %.4f %.1f" % [i,race.clocks[i].finished_at,race.clocks[i].penalty])
	lines.append("ORDER "+",".join(PackedStringArray(race.ordered_grid().map(func(i: int) -> String: return str(i)))))
	check(await until(func(): return player.seat==-1,120.0),"the player leaves the race")
	check(race.drivers[seat]==Race.Driver.AI,"the rival AI takes the car back")
	check(race.driver_name(seat)==Teams.driver(team),"the car shows its driver's name again")
	check(await until(func(): return race.online.greeted().is_empty(),60.0),"the player leaves the lobby")
	race.online.stop_hosting()

# --- The player's copy -------------------------------------------------------------------------

func joining() -> void:
	# The player's own options differ from the host's: six cars, five laps, rain.
	await make_race(6,5,1)
	race.menu.show_page("online")
	check(page_text().contains("Host a lobby") and page_text().contains("Join a lobby"),"the online page offers hosting and joining")
	race.menu.show_page("online_join")
	check(page_text().contains("Address from the host") and page_text().contains("Connect"),"the join page asks for the address")
	race.profile.driver_name = NAME
	var log_path := OS.get_user_data_dir().path_join("online_lobby_host.txt")
	for old in [log_path,log_path+".url"]: if FileAccess.file_exists(old): DirAccess.remove_absolute(old)
	var godot := OS.get_executable_path()
	var host := OS.create_process(godot,["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tests/online_lobby.gd","--","host",str(PORT),log_path])
	check(host>0,"the host's copy starts")
	# Through a tunnel the host's copy writes its address once the tunnel is open.
	var address := "localhost:%d" % PORT
	if through_tunnel:
		check(await until(func(): return FileAccess.file_exists(log_path+".url"),90.0),"the host opens a tunnel")
		address = FileAccess.get_file_as_string(log_path+".url").strip_edges()
		print("joining through ",address)
	# The host's copy needs a few seconds to load.
	var joined := false
	for attempt in range(60):
		if race.online.role==Online.Role.OFF: race.online.join(address)
		if await until(func(): return race.online.host_name!="" or race.online.role==Online.Role.OFF,2.0) and race.online.host_name!="":
			joined = true
			break
		await seconds(1.0)
	check(joined,"the player joins the host's lobby")
	if not joined:
		OS.kill(host)
		return
	check(await until(func(): return str(race.online.lobby.get("status","")).begins_with("Race at Monza"),5.0),"the lobby says the host is racing (%s)" % race.online.lobby.get("status",""))
	check(not race.online.in_race and not race.session_active,"the player waits for the race to end")
	race.menu.show_page("online")
	check(page_text().contains("Race at Monza") and page_text().contains("Leave the lobby"),"the lobby page shows the host's race and a way out")
	await watch()
	await second_player()
	check(await until(func(): return race.online.in_race,60.0),"the host's next race takes the player in")
	check(not race.online.watching and not race.watching(),"the player stops watching to race")
	var expected := Teams.entrants(0,GRID)
	expected.push_front(expected.pop_at(1))
	check(race.team_ids==expected,"the player drives car 1's team and sees the host's field (%s)" % str(race.team_ids))
	check(race.drivers==PackedInt32Array([Race.Driver.LOCAL,Race.Driver.REMOTE,Race.Driver.REMOTE,Race.Driver.REMOTE]),"every other car is driven by the host's computer")
	check(race.race_laps==1 and not race.wet and race.mode=="race","the host's laps and weather, not the player's own options")
	check(race.driver_name(1)=="Host","the host's car carries the host's name")
	await seconds(0.5)
	# The host's car 0 starts last; then the player, then the rivals.
	var ahead := func(a: int, b: int) -> bool: return wrapf(race.cars[a].s-race.cars[b].s,-race.track.length_m/2,race.track.length_m/2)>0.0
	check(ahead.call(0,1) and not ahead.call(0,2) and not ahead.call(0,3),"the player starts just ahead of the host, where the host's grid has car 1")
	while race.countdown>0: await physics_frame
	var lights := Time.get_unix_time_from_system()
	var starts := PackedFloat32Array()
	for i in range(race.cars.size()): starts.append(race.cars[i].s)
	# The largest jump of any other car between two frames: 2 m is 120 m/s, far above the speeds
	# reached here.
	var last: Array[Vector3] = []
	for car in race.cars: last.append(car.global_position)
	var steps := [0.0]
	var clock := [0.0]
	var seen := {}
	await drive(10.0,func():
		for i in range(1,race.cars.size()):
			steps[0] = maxf(steps[0],race.cars[i].global_position.distance_to(last[i]))
			last[i] = race.cars[i].global_position
		clock[0] += DT
		if clock[0]>=2.0 and not seen.has("orders"):
			race.call_pit()
			seen.orders = race.radio.visible and race.radio.orders and not race.menu.visible and not paused
			race.radio.dismiss()
		if clock[0]>=4.0 and race.clocks[0].penalty==0.0: race.add_penalty(0,"track limits"))
	check(seen.get("orders",false),"the pit stop's tyre choice opens on the radio while the race runs on")
	check(race.clocks[0].penalty==Race.PENALTY_SECONDS,"the player's computer judges its own car")
	var own := fposmod(race.cars[0].s-starts[0],race.track.length_m)
	check(own>150.0,"the player's car drives (%.0f m)" % own)
	for i in range(1,race.cars.size()):
		var moved := fposmod(race.cars[i].s-starts[i],race.track.length_m)
		check(moved>150.0,"car %d races on the player's screen (%.0f m)" % [i,moved])
	check(steps[0]<2.0,"the other cars move smoothly (largest step %.2f m)" % steps[0])
	var lag: float = race.remotes[1].lag
	check(race.remotes[2].lag==lag and race.remotes[3].lag==lag,"the host's cars share one clock")
	check(await drive_until(func(): return race.clocks[1].penalty==Race.PENALTY_SECONDS,10.0),"the penalty the host's computer gave its car reaches the player")
	# To the flag; the other cars' finishes come from the host.
	check(await drive_until(func(): return race.finished,300.0),"the player finishes")
	check(await until(func(): return race.results.size()==race.cars.size(),120.0),"every car's finish arrives from the host")
	check(await until(func(): return race.menu.page=="results",10.0) and page_text().contains("Host"),"the results list the host")
	await seconds(4.0)
	check(not race.podium.playing,"an online race ends without the podium")
	var times := {}
	for c in range(race.cars.size()): times[Online.to_host(c,1)] = race.clocks[c].finished_at
	var order := PackedStringArray(race.ordered_grid().map(func(c: int) -> String: return str(Online.to_host(c,1))))
	# Leaving the race, then the lobby.
	race.menu_command("home")
	check(not race.online.in_race and race.online.is_guest(),"the player leaves the race but stays in the lobby")
	await seconds(8.0)
	race.online.leave("")
	check(race.cars.size()==11 and race.drivers.count(Race.Driver.REMOTE)==0,"the player's own field of eleven returns, all rivals AI")
	var waited := 0.0
	while OS.is_process_running(host) and waited<90.0:
		await seconds(1.0)
		waited += 1.0
	if OS.is_process_running(host):
		OS.kill(host)
		check(false,"the host's copy finishes")
	var report := FileAccess.get_file_as_string(log_path)
	check(report.contains("PASS "),"the host's copy reports its checks")
	var host_lag := NAN
	var host_lights := NAN
	var host_order := ""
	var host_times := {}
	for line in report.split("\n",false):
		if line.begins_with("FAIL "): check(false,"host: "+line.trim_prefix("FAIL "))
		elif line.begins_with("LAG "): host_lag = line.trim_prefix("LAG ").to_float()
		elif line.begins_with("LIGHTS "): host_lights = line.trim_prefix("LIGHTS ").to_float()
		elif line.begins_with("ORDER "): host_order = line.trim_prefix("ORDER ")
		elif line.begins_with("TIME "):
			var parts := line.split(" ")
			host_times[parts[1].to_int()] = parts[2].to_float()
		else: print("host: ",line)
	# Each copy runs physics in its own ticks of 1/60 s: the lights can go out up to a tick apart
	# on top of the clock matching.
	check(absf(host_lights-lights)<0.06,"the lights go out together on both computers (%.0f ms apart)" % (absf(host_lights-lights)*1000.0))
	check(host_order==",".join(order),"both computers classify the race alike (%s and %s)" % [",".join(order),host_order])
	for h in range(GRID):
		check(absf(float(host_times.get(h,NAN))-float(times.get(h,INF)))<0.002,"car %d finishes at the same time on both computers (%.3f s)" % [h,float(times.get(h,NAN))])
	# Each copy sees the other's clock behind its own by the gap between their starts, one way
	# and the other, plus the quickest trip a state makes, so the two lags nearly cancel.
	check(absf(host_lag+lag)<(0.4 if through_tunnel else 0.1),"the two copies' clocks agree: %.3f s and %.3f s" % [lag,host_lag])

# The player watches the host's race while waiting: every car is driven at the host's computer,
# the host's own as car 0, joined where the race stands; the camera moves from car to car and
# the HUD lists the running order.
func watch() -> void:
	# The host's race is well under way by then.
	await seconds(8.0)
	race.menu.show_page("online")
	check(bool(race.online.lobby.get("watch",false)) and page_text().contains("Watch the race"),"the lobby page offers to watch the host's race")
	press("Watch the race")
	check(await until(func(): return race.online.watching and race.session_active,10.0),"the player watches the host's race")
	check(race.watching() and race.drivers==PackedInt32Array([Race.Driver.REMOTE,Race.Driver.REMOTE,Race.Driver.REMOTE,Race.Driver.REMOTE]),"every car is driven at the host's computer, the host's own as car 0")
	check(race.team_ids==Teams.entrants(0,GRID) and race.race_laps==1 and not race.wet,"the host's field, laps and weather")
	check(race.driver_name(0)=="Host","the host's car carries the host's name")
	check(race.countdown==0.0 and race.grid_intro==0.0 and race.elapsed>1.0,"the race is joined where it stands (%.1f s in)" % race.elapsed)
	var at := PackedFloat32Array()
	for car in race.cars: at.append(car.s)
	await seconds(3.0)
	var moved := fposmod(race.cars[2].s-at[2],race.track.length_m)
	check(moved>50.0,"the rivals race on the player's screen (%.0f m)" % moved)
	check(absf(race.remotes[2].lag)<0.1,"the player's race clock is the host's (lag %.3f s)" % race.remotes[2].lag)
	check(race.watch_order.size()==GRID,"the host's running order arrives")
	var was: int = race.watch_car
	race.watch_next(1)
	var followed: int = race.watch_car
	check(followed!=was and race.camera.global_position.distance_to(race.cars[followed].global_position)<15.0,"the camera moves on to car %d" % followed)
	check(race.cars[followed].player_audio and not race.cars[was].player_audio,"its engine is the one heard close")
	race.refresh_hud()
	var listed: String = race.hud.gap_label.text
	check(listed.count("\n")==GRID-1 and listed.contains("HOST") and listed.contains("›"),"the HUD lists the running order and marks the car followed")
	race.notify_driver("Track limits")
	check(race.message!="Track limits","there is no driver to give messages to")

# A second player connects while the race runs, sends nonsense as well as a hello, is told to
# wait, and goes.
func second_player() -> void:
	var second := WebSocketPeer.new()
	second.connect_to_url("ws://127.0.0.1:%d" % PORT)
	var open := await until(func():
		second.poll()
		return second.get_ready_state()==WebSocketPeer.STATE_OPEN,5.0)
	check(open,"a second player connects")
	second.send_text("not json")
	second.send(PackedByteArray([1,5,0,0,7]))
	second.send_text(JSON.stringify({"type":"left_race"}))
	second.send_text(JSON.stringify({"type":"hello","protocol":Online.PROTOCOL,"name":NAME}))
	# Messages by type; a lambda keeps its own copy of a local variable but shares a Dictionary.
	var got := {}
	await until(func():
		second.poll()
		while second.get_available_packet_count()>0:
			var message: Variant = JSON.parse_string(second.get_packet().get_string_from_utf8())
			if message is Dictionary: got[str(message.get("type"))] = message
		return got.has("welcome") and got.has("lobby"),5.0)
	var welcome: Dictionary = got.get("welcome",{})
	var lobby: Dictionary = got.get("lobby",{})
	check(welcome.get("you","")==NAME+" 2","the second player gets a name of their own (%s)" % welcome.get("you",""))
	check(str(lobby.get("status","")).begins_with("Race at Monza"),"the second player is told to wait")
	check(race.online.role==Online.Role.GUEST and race.online.host_name!="","nonsense from another player harms nobody")
	second.close()
	await until(func():
		second.poll()
		return second.get_ready_state()==WebSocketPeer.STATE_CLOSED,3.0)

# Presses the button with this caption on the open menu page.
func press(caption: String) -> void:
	var pending: Array[Node] = [race.menu.column]
	while not pending.is_empty():
		var item: Node = pending.pop_back()
		if item is Button and item.text==caption:
			item.pressed.emit()
			return
		pending.append_array(item.get_children())
	check(false,"a button reads "+caption)

# Every caption on the open menu page.
func page_text() -> String:
	var parts := PackedStringArray()
	var pending: Array[Node] = [race.menu.column]
	while not pending.is_empty():
		var item: Node = pending.pop_back()
		if item is Label or item is Button: parts.append(item.text)
		pending.append_array(item.get_children())
	return "\n".join(parts)
