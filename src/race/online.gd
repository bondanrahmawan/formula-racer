extends Node

# Online racing. One computer hosts a lobby and races as usual, with the rival AI in every other
# car. Players join it through a WebSocket, usually over a Cloudflare quick tunnel that this
# computer opens itself. A player who joins waits until the host starts the next Quick Race and
# then takes over a rival's car near the back of the grid; between races they keep it.
#
# Each computer drives its own car and sends its state 30 times a second. The host sends every
# player the states of all the other cars: the AI's and the other players'. A car driven
# elsewhere is drawn from those states by RemoteDriver.
#
# Each player's computer numbers the cars as if it hosted: its own car is 0. The host's car
# number seat is car 0 there, and the host's cars before it move up one place.
#
# A player waiting for the next race can watch the host's: their computer runs it with every
# car driven elsewhere, the host's car as car 0 and the cars numbered as the host numbers them.
#
# Messages: text frames carry JSON for the lobby, binary frames carry car states.
#   guest -> host   hello {name, protocol}, left_race {}, watch {}, unwatch {}, ping {t, trip},
#                   timing {cars}
#   host -> guest   welcome {host, you}, lobby {status, next, players, watch}, race {...}, ended {reason},
#                   refused {reason}, pong {t, wall, session, clock}, timing {cars, order}
#   both ways       states: kind STATES, the race number (u16), a count, then for each car its
#                   number on the sender's grid, a flags byte (bit 0: on track) and the state
#                   (see write_state()). States from another race than the one under way are
#                   dropped: they would upset the matching of the two clocks.

const Profile := preload("res://src/data/driver_profile.gd")
const Teams := preload("res://src/data/team_grid.gd")
const Menu := preload("res://src/race/race_menu.gd")

const PROTOCOL := 3
const PORT := 8787
const SEND_EVERY := 1.0/30.0
const LOBBY_EVERY := 1.0
# A connection that has not said hello by then is closed.
const HELLO_WITHIN := 10.0
const CONNECT_WITHIN := 15.0
const MOST_PEERS := 12
const TUNNEL_WITHIN := 40.0
const LOBBY_CLOSED := "The host closed the lobby"
const STATES := 1
# A state's bytes before its look values; a state carries at most MOST_LOOK of them.
const STATE_BYTES := 80
const MOST_LOOK := 32
# Positions further than this from the circuit's origin, and speeds above this, are refused.
const FURTHEST := 100000.0
const FASTEST := 300.0
const SETTINGS := "user://online.cfg"

enum Role { OFF, HOST, GUEST }

var race: Node
var port := PORT
var role := Role.OFF
var clock := 0.0
var send_clock := 0.0
var lobby_clock := 0.0
var dirty := false
# The race under way: the host numbers each race it shares, and car states carry the number.
var session := 0

# Hosting: the players in the order they joined, and the tunnel.
var server: TCPServer
var peers: Array[Dictionary] = []
var next_id := 1
var tunnel_pid := -1
var tunnel_log := ""
var tunnel_url := ""
var tunnel_note := ""
var tunnel_since := 0.0
var tunnel_checked := 0.0
var host_error := ""

# Joining.
var socket: WebSocketPeer
var address := ""
var address_draft := ""
var opened := false
var welcomed := false
var connect_since := 0.0
var seat := -1
var host_name := ""
var lobby := {}
var in_race := false
# Watching the host's race while waiting for the next one.
var watching := false
var guest_note := ""
var lobby_actions: Dictionary[String,Button] = {}

# Matching clocks. A player's computer pings the host: each answer gives the trip there and
# back, the host's wall clock and, in a race, the host's race clock. The answer with the
# quickest trip of the last PINGS gives the gap between the two wall clocks (the host's
# reading is taken as half the trip old); the race clock's lead over the host's wall clock is
# averaged over the race's answers. Before the lights go out this computer sets its own race
# clock to the host's, so both start together; it leaves its clock alone once racing.
const PINGS := 16
const PING_EVERY := 0.5
const PING_EVERY_START := 0.1
# The race clock is moved only when it is this far off: it runs in physics ticks of 1/60 s.
const CLOCK_SLACK := 0.02
const WATCH_SLACK := 0.05
var ping_clock := 0.0
var trips := PackedFloat64Array()
var wall_gaps := PackedFloat64Array()
var race_leads := PackedFloat64Array()
var lead_session := -1
var best_trip := NAN

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var saved := ConfigFile.new()
	if saved.load(SETTINGS)==OK: address = str(saved.get_value("join","address",""))
	address_draft = address

func _exit_tree() -> void:
	if role==Role.HOST: stop_hosting()
	elif role==Role.GUEST: leave("")
	stop_tunnel()

func _process(dt: float) -> void:
	clock += dt
	match role:
		Role.HOST: poll_host(dt)
		Role.GUEST:
			poll_guest(dt)
			if role==Role.GUEST: keep_time(dt)
	refresh_menu()

func refresh_menu() -> void:
	if dirty and is_instance_valid(race) and race.menu.visible:
		dirty = false
		race.refresh_pause_state()
		if race.menu.page=="online": update_lobby_actions()
		race.menu.refresh()

func is_host() -> bool:
	return role==Role.HOST

func is_guest() -> bool:
	return role==Role.GUEST

# This computer is in a race shared with others: it keeps running behind the menus.
func shared_race() -> bool:
	if not is_instance_valid(race) or not race.session_active: return false
	match role:
		Role.HOST: return race.mode=="race" and not race.championship and seated()>0
		Role.GUEST: return in_race or watching
	return false

# The host's session can be watched: a Quick Race.
func watchable() -> bool:
	return is_instance_valid(race) and race.session_active and race.mode=="race" and not race.championship

func watchers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for peer in greeted(): if peer.watching and peer.seat<=0: out.append(peer)
	return out

static func wall() -> float:
	return Time.get_ticks_usec()/1000000.0

func keep_time(dt: float) -> void:
	if not opened: return
	var starting: bool = (in_race or watching) and race.session_active and race.countdown>0
	ping_clock += dt
	if ping_clock>=(PING_EVERY_START if starting else PING_EVERY):
		ping_clock = 0.0
		send_text(socket,{"type":"ping","t":wall(),"trip":best_trip if not is_nan(best_trip) else -1.0})
	if starting:
		var host_clock := host_race_clock()
		if not is_nan(host_clock) and absf(host_clock-race.race_clock())>CLOCK_SLACK: race.set_start_clock(host_clock)
	# Watching, nothing is driven here: the clock follows the host's all race. Loading the circuit
	# stalls this computer as the race is joined, so the clock it joined with is only a guess.
	elif watching and race.session_active:
		var host_clock := host_race_clock()
		if not is_nan(host_clock) and absf(host_clock-race.race_clock())>WATCH_SLACK: race.watch_clock(host_clock)

func pong(message: Dictionary) -> void:
	var sent := float(message.get("t",NAN))
	var host_wall := float(message.get("wall",NAN))
	var now := wall()
	if not is_finite(sent) or not is_finite(host_wall) or sent>now or now-sent>10.0: return
	trips.append(now-sent)
	wall_gaps.append(host_wall+(now-sent)/2.0-now)
	if trips.size()>PINGS:
		trips.remove_at(0)
		wall_gaps.remove_at(0)
	best_trip = trips[0]
	for trip in trips: best_trip = minf(best_trip,trip)
	var host_clock: Variant = message.get("clock")
	var number := int(message.get("session",-1))
	if host_clock is float and is_finite(host_clock) and (in_race or watching) and number==session:
		if lead_session!=session:
			lead_session = session
			race_leads.clear()
		race_leads.append(float(host_clock)-host_wall)
		if race_leads.size()>PINGS: race_leads.remove_at(0)

# The host's race clock now, as well as this computer can tell; NAN before it can.
func host_race_clock() -> float:
	if trips.is_empty() or race_leads.is_empty() or lead_session!=session: return NAN
	var gap := wall_gaps[trips.find(best_trip)]
	var lead := 0.0
	for value in race_leads: lead += value
	return wall()+gap+lead/race_leads.size()

func seated() -> int:
	var count := 0
	for peer in peers:
		if peer.seat>0: count += 1
	return count

func greeted() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for peer in peers: if peer.greeted: out.append(peer)
	return out

# Host car number to this guest's, and back. A player watching (own -1) numbers them as the host.
static func to_guest(h: int, own: int) -> int:
	if own<0: return h
	if h==own: return 0
	return h+1 if h<own else h

static func to_host(c: int, own: int) -> int:
	if own<0: return c
	if c==0: return own
	return c-1 if c<=own else c

# --- Hosting ---------------------------------------------------------------------------------

# Opens the lobby; with tunnel, also a Cloudflare quick tunnel to it. Returns why it could not.
func host(tunnel := true) -> String:
	if role!=Role.OFF: return "Already online"
	server = TCPServer.new()
	# Only this computer can reach the port: players come in through the tunnel.
	if server.listen(port,"127.0.0.1")!=OK:
		server = null
		return "Port %d is already in use on this computer" % port
	role = Role.HOST
	guest_note = ""
	host_error = ""
	peers.clear()
	tunnel_url = ""
	tunnel_note = ""
	if tunnel: start_tunnel()
	race.menu.guest = false
	dirty = true
	return ""

func stop_hosting() -> void:
	if role!=Role.HOST: return
	for peer in peers.duplicate():
		send_text(peer.socket,{"type":"ended","reason":LOBBY_CLOSED})
		peer.socket.close(1000,LOBBY_CLOSED)
		peer.socket.poll()
		drop(peer,"")
	server.stop()
	server = null
	stop_tunnel()
	role = Role.OFF
	dirty = true

func cloudflared_path() -> String:
	var file := "cloudflared.exe" if OS.get_name()=="Windows" else "cloudflared"
	for folder in [OS.get_executable_path().get_base_dir(),ProjectSettings.globalize_path("res://.tools")]:
		var path: String = folder.path_join(file)
		if FileAccess.file_exists(path): return path
	return ""

func start_tunnel() -> void:
	var path := cloudflared_path()
	if path=="":
		tunnel_note = "cloudflared was not found next to the game, so only this computer can join, at localhost:%d." % port
		return
	tunnel_log = OS.get_user_data_dir().path_join("tunnel.log")
	if FileAccess.file_exists(tunnel_log): DirAccess.remove_absolute(tunnel_log)
	tunnel_pid = OS.create_process(path,["tunnel","--no-autoupdate","--url","http://127.0.0.1:%d" % port,"--logfile",tunnel_log])
	tunnel_since = clock
	tunnel_note = "Opening a tunnel…" if tunnel_pid>0 else "cloudflared would not start."

func stop_tunnel() -> void:
	if tunnel_pid>0 and OS.is_process_running(tunnel_pid): OS.kill(tunnel_pid)
	tunnel_pid = -1
	tunnel_url = ""

# cloudflared writes the quick tunnel's address to its log once the tunnel is up.
func watch_tunnel() -> void:
	if tunnel_pid<=0 or clock-tunnel_checked<0.5: return
	if tunnel_url!="" and (not race.menu.visible or race.menu.page!="online"): return
	tunnel_checked = clock
	if not OS.is_process_running(tunnel_pid):
		tunnel_pid = -1
		tunnel_url = ""
		tunnel_note = "The public invite closed. Check your internet connection and retry."
		dirty = true
		return
	if tunnel_url!="": return
	var text := FileAccess.get_file_as_string(tunnel_log)
	var found := RegEx.create_from_string("https://([a-z0-9-]+)\\.trycloudflare\\.com").search_all(text)
	for match_ in found:
		if match_.get_string(1)!="api":
			tunnel_url = match_.get_string()
			tunnel_note = ""
			dirty = true
			return
	if clock-tunnel_since>TUNNEL_WITHIN:
		stop_tunnel()
		tunnel_note = "Could not open a public invite. Check your internet connection and retry."
		dirty = true

func poll_host(dt: float) -> void:
	watch_tunnel()
	while server.is_connection_available():
		var tcp := server.take_connection()
		if peers.size()>=MOST_PEERS:
			tcp.disconnect_from_host()
			continue
		var ws := WebSocketPeer.new()
		if ws.accept_stream(tcp)!=OK: continue
		peers.append({"socket":ws,"id":next_id,"name":"","spoken":"","seat":-1,"greeted":false,"since":clock,"open":false,"trip":-1.0,"timed":"","watching":false})
		next_id += 1
	for peer in peers.duplicate():
		var ws: WebSocketPeer = peer.socket
		ws.poll()
		match ws.get_ready_state():
			WebSocketPeer.STATE_OPEN:
				if not peer.open:
					peer.open = true
					ws.set_no_delay(true)
				while ws.get_available_packet_count()>0 and peers.has(peer):
					var data := ws.get_packet()
					if ws.was_string_packet(): host_text(peer,data.get_string_from_utf8())
					else: host_states(peer,data)
			WebSocketPeer.STATE_CLOSED:
				drop(peer,"%s left" % peer.name if peer.greeted else "")
				continue
		if peers.has(peer) and not peer.greeted and clock-peer.since>HELLO_WITHIN:
			ws.close(1000,"No hello")
			drop(peer,"")
	send_clock += dt
	if send_clock>=SEND_EVERY:
		send_clock = fmod(send_clock,SEND_EVERY)
		if shared_race() or (watchable() and not watchers().is_empty()): send_field()
	send_timings(dt)
	lobby_clock += dt
	if lobby_clock>=LOBBY_EVERY:
		lobby_clock = 0.0
		for peer in greeted():
			if not (peer.seat>0 and shared_race()): send_lobby(peer)
		dirty = true


# Lap times, finish, penalties, stops and retirement: each computer reports the cars it drives,
# and the host passes every car's on to each player, all but the player's own. A report goes when
# it changes, at most every TIMING_EVERY seconds.
const TIMING_EVERY := 0.25
var timing_clock := 0.0
var sent_timing := ""

func send_timings(dt: float) -> void:
	timing_clock += dt
	if timing_clock<TIMING_EVERY: return
	timing_clock = 0.0
	match role:
		Role.HOST:
			var watched := watchable() and not watchers().is_empty()
			if not shared_race() and not watched: return
			var all := []
			for i in range(race.cars.size()):
				var entry: Dictionary = race.timing(i)
				entry.car = i
				all.append(entry)
			# Players watching get the running order too: their computer may have joined part way
			# through and cannot count the laps itself.
			var order := []
			if watched:
				for i in race.ordered_grid(): order.append([i,race.clocks[i].lap])
			for peer in greeted():
				var text := ""
				if peer.seat>0 and shared_race():
					var own: int = peer.seat
					text = JSON.stringify({"type":"timing","session":session,"cars":all.filter(func(entry: Dictionary) -> bool: return entry.car!=own)})
				elif watched and peer.watching and peer.seat<=0:
					text = JSON.stringify({"type":"timing","session":session,"cars":all,"order":order})
				if text!="" and text!=peer.timed and peer.socket.get_ready_state()==WebSocketPeer.STATE_OPEN:
					peer.timed = text
					peer.socket.send_text(text)
		Role.GUEST:
			if not in_race or not race.session_active: return
			var entry: Dictionary = race.timing(0)
			entry.car = 0
			var text := JSON.stringify({"type":"timing","session":session,"cars":[entry]})
			if text!=sent_timing and socket.get_ready_state()==WebSocketPeer.STATE_OPEN:
				sent_timing = text
				socket.send_text(text)
func host_text(peer: Dictionary, text: String) -> void:
	if text.length()>4096: return
	var message: Variant = JSON.parse_string(text)
	if not message is Dictionary: return
	match str(message.get("type","")):
		"hello":
			if peer.greeted: return
			if int(message.get("protocol",0))!=PROTOCOL:
				send_text(peer.socket,{"type":"refused","reason":"The host runs another version of the game"})
				peer.socket.close(1000,"Another version")
				return
			peer.name = unique_name(Profile.clean_name(str(message.get("name",""))),peer.id)
			peer.spoken = Profile.clean_name(str(message.get("spoken","")),Profile.SPOKEN_LENGTH)
			peer.greeted = true
			send_text(peer.socket,{"type":"welcome","host":host_label(),"you":peer.name})
			send_lobby(peer)
			if race.session_active: race.notify_driver("%s joined · waiting for the next race" % peer.name)
			dirty = true
		"left_race":
			if peer.seat>0:
				release(peer)
				if race.session_active: race.notify_driver("%s left the race · the AI drives on" % peer.name)
				send_lobby(peer)
				dirty = true
		"ping":
			if not peer.greeted: return
			var trip := float(message.get("trip",-1.0))
			if is_finite(trip) and trip>=0.0 and trip<10.0: peer.trip = trip
			var answer := {"type":"pong","t":message.get("t",0.0),"wall":wall(),"session":session}
			if (peer.seat>0 and shared_race()) or (peer.watching and peer.seat<=0 and watchable()): answer.clock = race.race_clock()
			send_text(peer.socket,answer)
		"timing":
			if peer.seat>0 and shared_race() and int(message.get("session",-1))==session:
				var cars: Variant = message.get("cars")
				if cars is Array and cars.size()==1 and cars[0] is Dictionary and int(cars[0].get("car",-1))==0:
					race.apply_timing(peer.seat,cars[0])
		"watch":
			if not peer.greeted or peer.seat>0: return
			peer.watching = true
			peer.timed = ""
			if watchable(): send_text(peer.socket,watch_setup(peer))
			dirty = true
		"unwatch":
			peer.watching = false
			dirty = true

# The host as players see them: their driver name, or "Host" when they have not set one.
func host_label() -> String:
	return race.profile.driver_name if race.profile.driver_name!="" else "Host"

func unique_name(wanted: String, id: int) -> String:
	var name := wanted if wanted!="" and wanted!="You" else "Player %d" % (id+1)
	var taken := [host_label(),"You"]
	for peer in peers: if peer.greeted: taken.append(peer.name)
	var stem := name.left(Profile.NAME_LENGTH-2)
	var n := 2
	while name in taken:
		name = "%s %d" % [stem,n]
		n += 1
	return name

func host_states(peer: Dictionary, data: PackedByteArray) -> void:
	if peer.seat<=0 or not race.session_active or not race.is_remote(peer.seat): return
	for entry in read_states(data,session):
		# A player sends only their own car.
		if entry.car!=0: continue
		receive(peer.seat,entry)

# A player leaves the lobby: the AI takes their car back where it is.
func drop(peer: Dictionary, note: String) -> void:
	release(peer)
	peers.erase(peer)
	if note!="" and race.session_active: race.notify_driver(note)
	dirty = true

func release(peer: Dictionary) -> void:
	if peer.seat>0 and peer.seat<race.cars.size():
		race.hand_to_ai(peer.seat)
		race.set_shown_name(peer.seat,"")
	peer.seat = -1

# Called as a session starts, once the field is set and before the cars are placed. A Quick
# Race seats every waiting player in a rival's car, the lowest-numbered first: online there is
# no qualifying, and those start at the back of the grid beside the host's car 0. Other
# sessions are the host's alone.
func before_grid() -> void:
	match role:
		Role.HOST:
			var shared: bool = race.mode=="race" and not race.championship
			var n: int = race.cars.size()
			var taken := {}
			for peer in greeted():
				if shared and peer.seat>0 and peer.seat<n and not taken.has(peer.seat): taken[peer.seat] = true
				elif peer.seat>0:
					if peer.seat<n: race.hand_to_ai(peer.seat)
					peer.seat = -1
			if shared:
				for peer in greeted():
					if peer.seat>0: continue
					for s in range(1,n):
						if not taken.has(s):
							peer.seat = s
							taken[s] = true
							break
			for i in range(1,n):
				if taken.has(i): race.hand_to_remote(i)
				else: race.hand_to_ai(i)
			race.shown_names.clear()
			race.spoken_names.clear()
			for peer in greeted():
				if peer.seat>0: race.set_shown_name(peer.seat,peer.name,peer.spoken)
			for i in range(1,n):
				if not taken.has(i): race.set_shown_name(i,"")
		Role.GUEST:
			if in_race or watching:
				for i in range(0 if watching else 1,race.cars.size()): race.hand_to_remote(i)

# Called once the cars stand on the grid: every seated player gets the race.
func after_grid() -> void:
	if role!=Role.HOST: return
	var shared: bool = race.mode=="race" and not race.championship
	session = (session+1)%65536
	for peer in peers: peer.timed = ""
	for peer in greeted():
		if shared and peer.seat>0:
			peer.watching = false
			send_text(peer.socket,race_setup(peer))
		elif peer.watching and watchable(): send_text(peer.socket,watch_setup(peer))
		else: send_lobby(peer)
	dirty = true

func race_setup(peer: Dictionary) -> Dictionary:
	var names := {"0":host_label()}
	var spoken := {}
	if race.profile.driver_name!="" and race.profile.spoken_name!="": spoken["0"] = race.profile.spoken_name
	for other in greeted():
		if other.seat>0 and other!=peer:
			names[str(other.seat)] = other.name
			if other.spoken!="": spoken[str(other.seat)] = other.spoken
	var slots := []
	for i in range(race.cars.size()): slots.append(race.grid_slot(i))
	var wind: Vector3 = race.session_wind
	return {"type":"race","session":session,"circuit":race.profile.circuit,"laps":race.race_laps,"teams":race.team_ids,"seat":peer.seat,
		"names":names,"spoken":spoken,"slots":slots,"wet":race.session_wet,"air":race.session_air_offset,"wind":[wind.x,wind.y,wind.z],
		"night":race.night,"countdown":race.countdown_total,"rain_change":race.rain_change_at}

# The race for a player to watch, joined wherever it is: with the host's race clock now.
func watch_setup(peer: Dictionary) -> Dictionary:
	var setup := race_setup(peer)
	setup.seat = -1
	setup.watch = true
	setup.clock = race.race_clock()
	return setup

# The host leaves a session: players racing in it are told; they keep their cars for the next.
func session_ended() -> void:
	match role:
		Role.HOST:
			for peer in greeted():
				if peer.seat>0 or peer.watching:
					peer.watching = false
					send_text(peer.socket,{"type":"ended","reason":"The host left the race"})
					send_lobby(peer)
		Role.GUEST:
			if in_race: send_text(socket,{"type":"left_race"})
			elif watching: send_text(socket,{"type":"unwatch"})
			in_race = false
			watching = false
			race.leave_online_setup()
			dirty = true

func send_lobby(peer: Dictionary) -> void:
	var players := [host_label()+"  ·  host"]
	for other in greeted(): players.append(other.name+peer_state(other,"  ·  waiting"))
	var next_race := "Next race · "+host_race_details()+"\nYou join automatically if a seat is available."
	send_text(peer.socket,{"type":"lobby","status":host_status(),"next":next_race,"players":players,"watch":watchable()})

func peer_state(peer: Dictionary, otherwise: String) -> String:
	if peer.seat>0 and shared_race(): return "  ·  racing"
	if peer.watching and peer.seat<=0 and watchable(): return "  ·  watching"
	return otherwise

func host_status() -> String:
	if not race.session_active: return "The host is in the menu"
	var place := str(Profile.CIRCUITS.get(race.profile.circuit,""))
	match race.mode:
		"race":
			if race.championship: return "The host is racing a championship round at %s" % place
			var lap: int = clampi(race.clocks[0].lap if not race.clocks.is_empty() else 1,1,race.race_laps)
			return "Race at %s  ·  lap %d of %d" % [place,lap,race.race_laps]
		"trial": return "The host is in Time Trial at %s" % place
		"qualify": return "The host is qualifying at %s" % place
		"sprint": return "The host is in an opening-sector sprint at %s" % place
		"school": return "The host is in the driving school"
	return "The host is driving"

# Every player racing gets the states of all cars but their own, numbered as the host numbers
# them; every player watching gets all of them.
func send_field() -> void:
	var count: int = race.cars.size()
	var clock_now: float = race.race_clock()
	var records: Array[PackedByteArray] = []
	records.resize(count)
	var buf := StreamPeerBuffer.new()
	buf.big_endian = false
	for i in range(count):
		buf.clear()
		buf.put_u8(i)
		buf.put_u8(1 if race.cars[i].visible else 0)
		write_state(buf,race.cars[i].snapshot(clock_now))
		records[i] = buf.data_array
	var everyone := PackedByteArray()
	for peer in greeted():
		if peer.socket.get_ready_state()!=WebSocketPeer.STATE_OPEN: continue
		if peer.seat>0 and shared_race():
			var own: int = peer.seat
			var packet := PackedByteArray()
			packet.resize(4)
			packet[0] = STATES
			packet.encode_u16(1,session)
			packet[3] = count-1 if own<count else count
			for i in range(count):
				if i!=own: packet.append_array(records[i])
			peer.socket.send(packet,WebSocketPeer.WRITE_MODE_BINARY)
		elif peer.watching and peer.seat<=0 and watchable():
			if everyone.is_empty():
				everyone.resize(4)
				everyone[0] = STATES
				everyone.encode_u16(1,session)
				everyone[3] = count
				for i in range(count): everyone.append_array(records[i])
			peer.socket.send(everyone,WebSocketPeer.WRITE_MODE_BINARY)

# --- Joining ---------------------------------------------------------------------------------

# A host's address as a WebSocket URL: a tunnel's https address, or a local one.
static func socket_url(text: String) -> String:
	var url := text.strip_edges()
	var parsed := RegEx.create_from_string(
		"^(?:([a-zA-Z][a-zA-Z0-9+.-]*)://)?([\\w-]+(?:\\.[\\w-]+)*\\.?|\\[[0-9a-fA-F:.]+\\])(?::([0-9]+))?([/?#][^\\s]*)?$"
	).search(url)
	if parsed==null: return ""
	var scheme := parsed.get_string(1).to_lower()
	if not scheme in ["","http","https","ws","wss"]: return ""
	var host := parsed.get_string(2)
	if host.begins_with("[") and not host.substr(1,host.length()-2).is_valid_ip_address(): return ""
	var port_text := parsed.get_string(3)
	if port_text!="" and (port_text.to_int()<1 or port_text.to_int()>65535): return ""
	var local := host.to_lower()=="localhost" or (host.is_valid_ip_address() and host.begins_with("127."))
	if scheme=="":
		scheme = "ws" if local else "wss"
		if local and port_text=="": port_text = str(PORT)
	elif scheme=="http": scheme = "ws"
	elif scheme=="https": scheme = "wss"
	# The lobby listens on 127.0.0.1 only; localhost may name the IPv6 address first.
	if scheme=="ws" and host.to_lower()=="localhost": host = "127.0.0.1"
	return scheme+"://"+host+(":"+port_text if port_text!="" else "")+parsed.get_string(4)

func join(text: String) -> String:
	if role!=Role.OFF: return "Already online"
	if text.strip_edges().is_empty(): return "Type the address the host sent you"
	var url := socket_url(text)
	if url.is_empty(): return "Enter a valid host address"
	var connection := WebSocketPeer.new()
	if connection.connect_to_url(url)!=OK: return "That address cannot be used"
	socket = connection
	address = text.strip_edges()
	address_draft = address
	var saved := ConfigFile.new()
	saved.set_value("join","address",address)
	saved.save(SETTINGS)
	role = Role.GUEST
	opened = false
	welcomed = false
	connect_since = clock
	seat = -1
	host_name = ""
	lobby = {}
	in_race = false
	watching = false
	trips.clear()
	wall_gaps.clear()
	race_leads.clear()
	lead_session = -1
	best_trip = NAN
	ping_clock = 0.0
	session = 0
	sent_timing = ""
	guest_note = ""
	host_error = ""
	race.menu.guest = true
	dirty = true
	return ""

func leave(note: String) -> void:
	if role!=Role.GUEST: return
	socket.close(1000,"Left the lobby")
	socket.poll()
	socket = null
	role = Role.OFF
	race.menu.guest = false
	var was_racing := in_race or watching
	in_race = false
	watching = false
	trips.clear()
	wall_gaps.clear()
	race_leads.clear()
	lead_session = -1
	best_trip = NAN
	ping_clock = 0.0
	session = 0
	sent_timing = ""
	guest_note = note
	race.leave_online_setup()
	if was_racing and race.session_active and not race.finished: race.online_ended("")
	dirty = true

func poll_guest(dt: float) -> void:
	socket.poll()
	match socket.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if clock-connect_since>CONNECT_WITHIN:
				leave("Could not reach the host. Check the address and that the host is still hosting.")
			return
		WebSocketPeer.STATE_OPEN:
			if not opened:
				opened = true
				connect_since = clock
				socket.set_no_delay(true)
				send_text(socket,{"type":"hello","protocol":PROTOCOL,"name":race.profile.driver_name,"spoken":race.profile.spoken_name})
				dirty = true
			while role==Role.GUEST and socket.get_available_packet_count()>0:
				var data := socket.get_packet()
				if socket.was_string_packet(): guest_text(data.get_string_from_utf8())
				else: guest_states(data)
			if role==Role.GUEST and not welcomed and clock-connect_since>CONNECT_WITHIN:
				leave("The host did not answer. Check the address and retry.")
		WebSocketPeer.STATE_CLOSING:
			return
		WebSocketPeer.STATE_CLOSED:
			var reason := socket.get_close_reason()
			if opened: leave("The connection to the host closed%s." % (": "+reason if reason!="" else ""))
			else: leave("Could not reach the host. Check the address and that the host is still hosting.")
			return
	if role!=Role.GUEST: return
	send_clock += dt
	if send_clock>=SEND_EVERY:
		send_clock = fmod(send_clock,SEND_EVERY)
		if in_race and race.session_active:
			var car = race.cars[0]
			socket.send(write_states(session,[{"car":0,"shown":car.visible,"state":car.snapshot(race.race_clock())}]),WebSocketPeer.WRITE_MODE_BINARY)
	send_timings(dt)

func guest_text(text: String) -> void:
	if text.length()>65536: return
	var message: Variant = JSON.parse_string(text)
	if not message is Dictionary: return
	match str(message.get("type","")):
		"welcome":
			host_name = Profile.clean_name(str(message.get("host","")))
			welcomed = true
			dirty = true
		"lobby":
			lobby = message
			dirty = true
		"pong": pong(message)
		"timing":
			if int(message.get("session",-1))!=session: return
			var cars: Variant = message.get("cars")
			if not cars is Array or not shared_race(): return
			for entry: Variant in cars:
				if not entry is Dictionary: continue
				var c := to_guest(int(entry.get("car",-1)),seat)
				if c>=0 and c<race.cars.size() and race.is_remote(c): race.apply_timing(c,entry)
			var order: Variant = message.get("order")
			if watching and order is Array:
				var shown := []
				for entry: Variant in order:
					if entry is Array and entry.size()==2:
						var c := int(entry[0])
						if c>=0 and c<race.cars.size(): shown.append([c,clampi(int(entry[1]),0,999)])
				race.watch_order = shown
		"refused":
			var reason := str(message.get("reason","")).left(200).strip_edges()
			leave(reason if not reason.is_empty() else "The host refused the connection")
		"ended":
			var reason := str(message.get("reason","")).left(200)
			if reason==LOBBY_CLOSED:
				leave(reason)
				return
			if in_race or watching:
				in_race = false
				watching = false
				lobby.watch = false
				race.leave_online_setup()
				if race.session_active and not race.finished: race.online_ended(reason)
			dirty = true
		"race":
			var setup := guest_setup(message)
			if setup.is_empty(): return
			session = int(message.get("session",0))
			sent_timing = ""
			in_race = not setup.watch
			watching = setup.watch
			race.start_online_race(setup)
			dirty = true

# The host's race as this computer runs it, or empty when the message does not make sense.
func guest_setup(message: Dictionary) -> Dictionary:
	var circuit := str(message.get("circuit",""))
	var teams: Variant = message.get("teams")
	var slots: Variant = message.get("slots")
	if not Profile.CIRCUITS.has(circuit) or not teams is Array or not slots is Array: return {}
	var n: int = teams.size()
	if n<2 or n>Teams.MOST or slots.size()!=n: return {}
	var watch := bool(message.get("watch",false))
	var own := -1 if watch else int(message.get("seat",-1))
	if not watch and (own<1 or own>=n): return {}
	var host_teams := []
	for team: Variant in teams:
		var t := int(team)
		if t<0 or t>=Teams.NAMES.size() or host_teams.count(t)>=2: return {}
		host_teams.append(t)
	# Numbered in the host's order, so every computer puts the same driver in each car.
	var host_drivers := Teams.driver_ids(host_teams)
	var order := []
	var ids := []
	var grid := []
	grid.resize(n)
	for c in range(n):
		var h := to_host(c,own)
		order.append(host_teams[h])
		ids.append(host_drivers[h])
		var slot := int(slots[h])
		if slot<0 or slot>=n or grid[n-1-slot]!=null: return {}
		grid[n-1-slot] = c
	var names := {}
	var sent: Variant = message.get("names",{})
	if sent is Dictionary:
		for key: Variant in sent:
			var h := str(key).to_int()
			if h>=0 and h<n and h!=own: names[to_guest(h,own)] = Profile.clean_name(str(sent[key]))
	var spoken := {}
	var said: Variant = message.get("spoken",{})
	if said is Dictionary:
		for key: Variant in said:
			var h := str(key).to_int()
			var guest := to_guest(h,own) if h>=0 and h<n and h!=own else -1
			if names.has(guest): spoken[guest] = Profile.clean_name(str(said[key]),Profile.SPOKEN_LENGTH)
	var wind: Variant = message.get("wind",[0,0,0])
	var air := Vector3.ZERO
	if wind is Array and wind.size()==3: air = Vector3(float(wind[0]),float(wind[1]),float(wind[2])).limit_length(20.0)
	var grid_order: Array[int] = []
	for c: Variant in grid: grid_order.append(int(c))
	seat = own
	# Watching, the race is joined where the host's clock stands, carried on by half a trip.
	var joined := float(message.get("clock",NAN))
	if watch and is_finite(joined) and not is_nan(best_trip): joined += best_trip/2.0
	return {"watch":watch,"clock":clampf(joined,-60.0,36000.0) if watch and is_finite(joined) else NAN,"circuit":circuit,"teams":order,"driver_ids":ids,"grid_order":grid_order,"names":names,"spoken":spoken,"laps":clampi(int(message.get("laps",3)),1,99),
		"wet":bool(message.get("wet",false)),"air":clampf(float(message.get("air",0.0)),-20.0,20.0),"wind":air,
		"night":bool(message.get("night",false)),"countdown":clampf(float(message.get("countdown",3.0)),3.0,6.0),
		"rain_change":float(message.get("rain_change",-1.0))}

func guest_states(data: PackedByteArray) -> void:
	if not shared_race(): return
	for entry in read_states(data,session):
		var c := to_guest(entry.car,seat)
		if c<0 or c>=race.cars.size() or not race.is_remote(c): continue
		receive(c,entry)

func receive(i: int, entry: Dictionary) -> void:
	var state: Dictionary = entry.state
	race.remotes[i].observe(float(state.time),race.race_clock())
	race.receive_remote(i,state)
	if not entry.shown and race.cars[i].visible: race.withdraw_car(i)

func send_text(ws: WebSocketPeer, message: Dictionary) -> void:
	if ws.get_ready_state()==WebSocketPeer.STATE_OPEN: ws.send_text(JSON.stringify(message))

# --- Car states on the wire ------------------------------------------------------------------

static func write_states(race_number: int, entries: Array) -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.big_endian = false
	out.put_u8(STATES)
	out.put_u16(race_number)
	out.put_u8(entries.size())
	for entry: Dictionary in entries:
		out.put_u8(entry.car)
		out.put_u8(1 if entry.shown else 0)
		write_state(out,entry.state)
	return out.data_array

# Session time, position, heading, motion, engine and pedals, then the car's look (Car.look()).
static func write_state(out: StreamPeerBuffer, state: Dictionary) -> void:
	var pose: Transform3D = state.pose
	var turn := pose.basis.get_rotation_quaternion()
	out.put_double(state.time)
	out.put_float(pose.origin.x)
	out.put_float(pose.origin.y)
	out.put_float(pose.origin.z)
	out.put_float(turn.x)
	out.put_float(turn.y)
	out.put_float(turn.z)
	out.put_float(turn.w)
	var velocity: Vector3 = state.velocity
	var angular: Vector3 = state.angular
	out.put_float(velocity.x)
	out.put_float(velocity.y)
	out.put_float(velocity.z)
	out.put_float(angular.x)
	out.put_float(angular.y)
	out.put_float(angular.z)
	out.put_float(state.rpm)
	out.put_8(clampi(int(state.gear),-128,127))
	out.put_float(state.throttle)
	out.put_float(state.brake)
	out.put_float(state.steer)
	var look: PackedFloat32Array = state.look
	var look_n := mini(look.size(),MOST_LOOK)
	out.put_u8(look_n)
	for k in range(look_n): out.put_float(look[k])

# The states in a packet of this race; anything malformed ends the list there.
static func read_states(data: PackedByteArray, race_number: int) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if data.size()<4 or data[0]!=STATES or data.decode_u16(1)!=race_number: return entries
	var source := StreamPeerBuffer.new()
	source.big_endian = false
	source.data_array = data
	source.seek(4)
	for k in range(data[3]):
		if source.get_available_bytes()<2+STATE_BYTES: break
		var car := source.get_u8()
		var shown := (source.get_u8()&1)==1
		var state := read_state(source)
		if state.is_empty(): break
		entries.append({"car":car,"shown":shown,"state":state})
	return entries

static func read_state(source: StreamPeerBuffer) -> Dictionary:
	var time := source.get_double()
	var ox := source.get_float()
	var oy := source.get_float()
	var oz := source.get_float()
	var tx := source.get_float()
	var ty := source.get_float()
	var tz := source.get_float()
	var tw := source.get_float()
	var vx := source.get_float()
	var vy := source.get_float()
	var vz := source.get_float()
	var ax := source.get_float()
	var ay := source.get_float()
	var az := source.get_float()
	var rpm := source.get_float()
	var gear := source.get_8()
	var throttle := source.get_float()
	var brake := source.get_float()
	var steer := source.get_float()
	var count := source.get_u8()
	if count>MOST_LOOK or source.get_available_bytes()<count*4: return {}
	var look := PackedFloat32Array()
	look.resize(count)
	for k in range(count):
		var v := source.get_float()
		if not is_finite(v): return {}
		look[k] = v
	if not is_finite(time) or count<5+12: return {}
	var origin := Vector3(ox,oy,oz)
	var turn := Quaternion(tx,ty,tz,tw)
	var velocity := Vector3(vx,vy,vz)
	var angular := Vector3(ax,ay,az)
	if not origin.is_finite() or not turn.is_finite() or not velocity.is_finite() or not angular.is_finite() or not is_finite(rpm) or not is_finite(throttle) or not is_finite(brake) or not is_finite(steer): return {}
	if origin.length()>FURTHEST or turn.length()<0.5 or velocity.length()>FASTEST or angular.length()>100.0: return {}
	return {"time":time,"pose":Transform3D(Basis(turn.normalized()),origin),"velocity":velocity,"angular":angular,
		"look":look,"rpm":clampf(rpm,0.0,30000.0),"gear":gear,"throttle":clampf(throttle,0.0,1.0),
		"brake":clampf(brake,0.0,1.0),"steer":clampf(steer,-1.0,1.0)}

# --- Menu pages ------------------------------------------------------------------------------

func home_row() -> void:
	race.menu.link(home_caption,"online","online","Host a lobby, join with an invite or check your connection.")

func home_caption() -> String:
	match role:
		Role.HOST:
			var count := greeted().size()
			return "Online   ·   Hosting   ·   %d %s   ›" % [count,"guest" if count==1 else "guests"]
		Role.GUEST:
			return "Online   ·   %s   ›" % lobby_state()
	if not guest_note.is_empty(): return "Online   ·   Disconnected   ›"
	return "Online   ›"

func host_start_caption() -> String:
	return "Start race · "+host_race_details()

func host_race_details() -> String:
	var profile: Profile = race.profile
	var laps := int(profile.options.laps)
	var cars := clampi(int(profile.options.grid_size),1,Teams.MOST)
	var occupied := mini(1+greeted().size(),cars)
	return "No qualifying · %s · %d %s · %d/%d seats" % [
		Profile.CIRCUITS[profile.circuit],laps,"lap" if laps==1 else "laps",occupied,cars]

func lobby_state() -> String:
	if is_host(): return "Racing" if watchable() else "Hosting"
	if is_guest():
		if in_race: return "Racing"
		if watching: return "Watching"
		if welcomed: return "Waiting for the next race"
		return "Waiting for the host" if opened else "Connecting"
	return "Offline" if guest_note.is_empty() else "Disconnected"

func lobby_heading() -> String:
	if is_host(): return "Host · "+lobby_state()
	if is_guest() or not guest_note.is_empty(): return "Guest · "+lobby_state()
	return lobby_state()

func lobby_lines() -> String:
	if is_host(): return host_lines()
	if is_guest(): return guest_lines()
	if not guest_note.is_empty(): return guest_note+"\nAddress · "+address.left(200)
	if not host_error.is_empty(): return host_error
	return "Host a lobby to share a Quick Race, or join one with an invite."

func can_watch_race() -> bool:
	return is_guest() and welcomed and not in_race and not watching and bool(lobby.get("watch",false))

func can_return_to_race() -> bool:
	return race.session_active and (is_host() or (is_guest() and (in_race or watching)))

func return_to_race_caption() -> String:
	if is_guest() and watching: return "Return to broadcast"
	return "Return to race" if race.mode=="race" else "Return to session"

func back_hint() -> String:
	if is_host(): return "Your lobby stays open when you go back."
	if is_guest(): return "Your connection stays open when you go back."
	return "Return to the main menu."

func build_online() -> void:
	var menu = race.menu
	menu.text_row(lobby_heading,17,Menu.GOLD)
	menu.text_row(lobby_lines,17,Menu.CREAM)
	lobby_actions = {
		"online_host": menu.button("Host a lobby",host_from_menu,"online_host",
			"Open a public invite through a Cloudflare tunnel. Waiting players join your next Quick Race."),
		"online_retry": menu.button("Retry connection",retry_connection,"online_retry","Try the same address again."),
		"online_join": menu.link(func(): return "Edit address   ›" if guest_note!="" else "Join a lobby   ›",
			"online_join","online_join","Enter or paste the host's invite."),
		"online_watch": menu.button("Watch the race",request_watch,"online_watch",
			"Watch the host's race while you wait for a seat in the next one."),
		"online_resume": menu.button(return_to_race_caption,return_to_race,"online_resume"),
		"online_race": menu.button(host_start_caption,start_lobby_race,"online_race",
			"Waiting players join in available rival cars."),
		"online_copy": menu.button("Copy invite",copy_invite,"online_copy",
			"Send the public invite to players you want to join."),
		"online_retry_invite": menu.button("Retry public invite",retry_invite,"online_retry_invite",
			"Reopen a public invite while keeping your lobby open."),
		"online_copy_local": menu.button("Copy local test address",copy_local_address,"online_copy_local",
			"Use this address from another copy of the game on this computer."),
		"online_stop": menu.button("Stop hosting",stop_hosting_from_menu,"online_stop",
			"Disconnects every guest and returns their cars to the AI."),
		"online_leave": menu.button(func(): return "Leave the lobby" if welcomed else "Cancel connection",
			leave_from_menu,"online_leave",func(): return "Disconnect from the host." if welcomed else "Stop trying to reach the host."),
		"back": menu.button("Back to main menu",menu.back,"back",back_hint),
	}
	lobby_actions["online_race"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	update_lobby_actions()

func host_from_menu() -> void:
	if role!=Role.OFF: return
	guest_note = ""
	host_error = host()
	dirty = true
	refresh_menu()

func retry_connection() -> void:
	if role!=Role.OFF or guest_note.is_empty() or address.is_empty(): return
	var problem := join(address)
	if not problem.is_empty(): guest_note = problem
	dirty = true
	refresh_menu()

func request_watch() -> void:
	if can_watch_race(): send_text(socket,{"type":"watch"})

func return_to_race() -> void:
	if can_return_to_race(): race.menu.requested.emit("resume")

func start_lobby_race() -> void:
	if is_host() and not race.session_active: race.menu.requested.emit("race")

func copy_invite() -> void:
	if is_host() and not tunnel_url.is_empty(): DisplayServer.clipboard_set(tunnel_url)

func copy_local_address() -> void:
	if is_host(): DisplayServer.clipboard_set("localhost:%d" % port)

func stop_hosting_from_menu() -> void:
	stop_hosting()
	refresh_menu()

func leave_from_menu() -> void:
	leave("")
	refresh_menu()

func retry_invite() -> void:
	if not is_host() or not can_retry_invite(): return
	start_tunnel()
	dirty = true
	refresh_menu()

func can_retry_invite() -> bool:
	return tunnel_url.is_empty() and tunnel_pid<=0 and not tunnel_note.is_empty()

func update_lobby_actions() -> void:
	var menu = race.menu
	var shown := ["back"]
	var primary := "back"
	match role:
		Role.OFF:
			shown.append_array(["online_host","online_join"])
			primary = "online_host"
			if not guest_note.is_empty(): primary = "online_join" if address.is_empty() else "online_retry"
		Role.HOST:
			shown.append_array(["online_copy","online_copy_local","online_stop"])
			if can_retry_invite(): shown.append("online_retry_invite")
			primary = "online_resume" if can_return_to_race() else "online_race"
		Role.GUEST:
			shown.append("online_leave")
			if can_return_to_race(): primary = "online_resume"
			elif can_watch_race(): primary = "online_watch"
	shown.append(primary)
	menu.default_focus = primary
	var focus_lost := false
	for key: String in lobby_actions:
		var action: Button = lobby_actions[key]
		var available := key!="online_copy" or not tunnel_url.is_empty()
		var shown_now := key in shown
		if action.has_focus() and (not shown_now or not available): focus_lost = true
		action.visible = shown_now
		action.disabled = not available
		action.focus_mode = Control.FOCUS_ALL if available else Control.FOCUS_NONE
	if focus_lost:
		# Returning to the offline choices should not immediately reopen a lobby on another press.
		var target := "back" if role==Role.OFF and guest_note.is_empty() else primary
		lobby_actions[target].grab_focus()

func host_lines() -> String:
	var lines := PackedStringArray()
	if tunnel_url!="": lines.append("Public invite · "+tunnel_url)
	elif tunnel_note!="": lines.append(tunnel_note)
	else: lines.append("Public invite unavailable")
	var names := PackedStringArray([host_label()+"  ·  host"])
	for peer in greeted(): names.append(peer.name+peer_state(peer,"  ·  waiting"))
	lines.append("Players · "+", ".join(names))
	if race.session_active:
		lines.append(host_status())
		lines.append("Next race · "+host_race_details())
	lines.append("Waiting players join the next Quick Race in available seats.")
	return "\n".join(lines)

func guest_lines() -> String:
	if not welcomed: return "Address · "+address.left(200)
	var lines := PackedStringArray(["Host · "+(host_name if host_name!="" else address.left(200))])
	if (in_race or watching) and race.session_active: lines.append(host_status())
	else:
		var status := str(lobby.get("status","")).left(200)
		if not status.is_empty(): lines.append(status)
	var next_race := str(lobby.get("next","")).left(200)
	lines.append(next_race if not next_race.is_empty() else "The host starts the next Quick Race.")
	var players: Variant = lobby.get("players",[])
	if players is Array and not players.is_empty():
		var names := PackedStringArray(players.slice(0,MOST_PEERS+1).map(func(p: Variant) -> String: return str(p).left(40)))
		lines.append("Players · "+", ".join(names))
	return "\n".join(lines)

func build_join() -> void:
	var menu = race.menu
	menu.text_row("Address from the host",16,Menu.GOLD)
	var entry := LineEdit.new()
	entry.text = address_draft
	entry.placeholder_text = "https://….trycloudflare.com"
	entry.custom_minimum_size.y = 42
	entry.add_theme_font_size_override("font_size",19)
	menu.register_text_entry(entry,"online_address","Use a keyboard to type the address or choose Paste address.")
	if not entry.text.strip_edges().is_empty() and guest_note.is_empty(): menu.default_focus = "online_connect"
	var error: Label = menu.text_row("",16,Menu.GOLD)
	error.visible = false
	entry.text_changed.connect(func(value: String) -> void:
		address_draft = value
		error.hide())
	var connect := func() -> void:
		address_draft = entry.text
		var problem := join(entry.text)
		if problem.is_empty():
			if not menu.trail.is_empty() and menu.trail.back().page=="online": menu.close_page()
			else: menu.show_page("online")
		else:
			error.text = problem
			error.show()
			entry.grab_focus()
			entry.caret_column = entry.text.length()
	entry.text_submitted.connect(func(_value: String) -> void: connect.call())
	menu.text_row("You race as %s. Change it on the Driver page." % race.profile.shown_name(),15,Menu.CREAM)
	menu.button("Connect",connect,"online_connect")
	menu.button("Paste address",func():
		var pasted := DisplayServer.clipboard_get().strip_edges()
		if not pasted.is_empty():
			entry.text = pasted
			address_draft = pasted
			error.hide()
		entry.grab_focus()
		entry.caret_column = entry.text.length()
	,"online_paste")
	menu.button("Back",menu.back,"back")
