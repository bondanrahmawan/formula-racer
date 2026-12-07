extends SceneTree

# An online lobby between two copies of the game on this computer, through a local WebSocket.
# This copy joins as a player; it starts a second copy that hosts (run with "-- host <port>
# <log>"), which writes its own checks to the log, read back at the end.
#
# The host races alone at Monza with three rivals. The player joins mid-race and waits; a
# second player who connects meanwhile also waits, and nonsense from it does no harm. When the
# host starts the next race the first player takes car 1, on the host's circuit, laps and
# weather rather than their own options, starting just ahead of the host at the back of the
# grid. Both copies then race, both players' cars steered by the rival AI's commands as if from
# a controller: each copy draws the other's cars moving smoothly, the two copies' clocks agree,
# and the host times the player's car. The player leaves the race and the rival AI drives the
# car on; the player leaves the lobby and gets their own field back. Nothing here saves.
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
	await make_race(GRID,2,0)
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
	check(await until(func(): return race.online.greeted().size()>=2,30.0),"a second player joins")
	check(player.seat==-1 and race.online.greeted()[1].seat==-1 and race.drivers==PackedInt32Array([Race.Driver.LOCAL,Race.Driver.AI,Race.Driver.AI,Race.Driver.AI]),"both players wait: the rival AI keeps every car")
	check(await until(func(): return race.online.greeted().size()==1,30.0),"the second player leaves")
	await seconds(1.0)
	# The race ends; the host starts the next.
	race.menu_command("restart")
	var seat := 1
	check(player.seat==seat,"the player takes car 1, beside the host's at the back of the grid")
	check(race.drivers[seat]==Race.Driver.REMOTE,"the car is driven from the player's computer")
	check(race.driver_name(seat)==NAME,"the car carries the player's name")
	var team := Teams.entrants(0,GRID)[seat] as int
	check(race.team_ids[seat]==team,"the car keeps its team")
	var starts := PackedFloat32Array()
	for i in range(race.cars.size()): starts.append(race.cars[i].s)
	while race.countdown>0: await physics_frame
	await drive(10.0)
	var car := race.cars[seat]
	var driven := fposmod(car.s-starts[seat],race.track.length_m)
	check(driven>150.0 and driven<800.0,"the player's car moves up the road on the host (%.0f m)" % driven)
	var lag: float = race.remotes[seat].lag
	check(absf(lag)<2.0,"the player's clock is matched (lag %.3f s)" % lag)
	lines.append("LAG %.4f" % lag)
	check(race.clocks[seat].retired.is_empty() and race.clocks[seat].penalty==0.0,"the host times the player's car without retiring or penalising it")
	for i in range(2,race.cars.size()):
		var path := fposmod(race.cars[i].s-starts[i],race.track.length_m)
		check(path>150.0,"rival %d races on the host (%.0f m)" % [i,path])
	check(await until(func(): return player.seat==-1,60.0),"the player leaves the race")
	check(race.drivers[seat]==Race.Driver.AI,"the rival AI takes the car back")
	check(race.driver_name(seat)==Teams.NAMES[team],"the car shows its team's name again")
	var at: float = car.s
	await seconds(5.0)
	var on := fposmod(car.s-at,race.track.length_m)
	check(on>100.0 and on<500.0,"the AI drives the car on (%.0f m)" % on)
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
	await second_player()
	check(await until(func(): return race.online.in_race,60.0),"the host's next race takes the player in")
	var expected := Teams.entrants(0,GRID)
	expected.push_front(expected.pop_at(1))
	check(race.team_ids==expected,"the player drives car 1's team and sees the host's field (%s)" % str(race.team_ids))
	check(race.drivers==PackedInt32Array([Race.Driver.LOCAL,Race.Driver.REMOTE,Race.Driver.REMOTE,Race.Driver.REMOTE]),"every other car is driven by the host's computer")
	check(race.race_laps==2 and not race.wet and race.mode=="race","the host's laps and weather, not the player's own options")
	check(race.driver_name(1)=="Host","the host's car carries the host's name")
	await seconds(0.5)
	# The host's car 0 starts last; then the player, then the rivals.
	var ahead := func(a: int, b: int) -> bool: return wrapf(race.cars[a].s-race.cars[b].s,-race.track.length_m/2,race.track.length_m/2)>0.0
	check(ahead.call(0,1) and not ahead.call(0,2) and not ahead.call(0,3),"the player starts just ahead of the host, where the host's grid has car 1")
	while race.countdown>0: await physics_frame
	var starts := PackedFloat32Array()
	for i in range(race.cars.size()): starts.append(race.cars[i].s)
	# The largest jump of any other car between two frames: 2 m is 120 m/s, far above the speeds
	# reached here.
	var last: Array[Vector3] = []
	for car in race.cars: last.append(car.global_position)
	var steps := [0.0]
	await drive(10.0,func():
		for i in range(1,race.cars.size()):
			steps[0] = maxf(steps[0],race.cars[i].global_position.distance_to(last[i]))
			last[i] = race.cars[i].global_position)
	var own := fposmod(race.cars[0].s-starts[0],race.track.length_m)
	check(own>150.0,"the player's car drives (%.0f m)" % own)
	for i in range(1,race.cars.size()):
		var moved := fposmod(race.cars[i].s-starts[i],race.track.length_m)
		check(moved>150.0,"car %d races on the player's screen (%.0f m)" % [i,moved])
	check(steps[0]<2.0,"the other cars move smoothly (largest step %.2f m)" % steps[0])
	var lag: float = race.remotes[1].lag
	check(race.remotes[2].lag==lag and race.remotes[3].lag==lag,"the host's cars share one clock")
	# Leaving the race, then the lobby.
	race.menu_command("home")
	check(not race.online.in_race and race.online.is_guest(),"the player leaves the race but stays in the lobby")
	await seconds(8.0)
	race.online.leave("")
	check(race.cars.size()==6 and race.drivers.count(Race.Driver.REMOTE)==0,"the player's own field of six returns, all rivals AI")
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
	for line in report.split("\n",false):
		if line.begins_with("FAIL "): check(false,"host: "+line.trim_prefix("FAIL "))
		elif line.begins_with("LAG "): host_lag = line.trim_prefix("LAG ").to_float()
		else: print("host: ",line)
	# Each copy sees the other's clock behind its own by the gap between their starts, one way
	# and the other, plus the quickest trip a state makes, so the two lags nearly cancel.
	check(absf(host_lag+lag)<(0.4 if through_tunnel else 0.1),"the two copies' clocks agree: %.3f s and %.3f s" % [lag,host_lag])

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

# Every caption on the open menu page.
func page_text() -> String:
	var parts := PackedStringArray()
	var pending: Array[Node] = [race.menu.column]
	while not pending.is_empty():
		var item: Node = pending.pop_back()
		if item is Label or item is Button: parts.append(item.text)
		pending.append_array(item.get_children())
	return "\n".join(parts)
