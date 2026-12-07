extends SceneTree

# Network probe for online play through a Cloudflare quick tunnel. It sends traffic shaped like a
# race: each driver sends its own car's state RATE times a second, and the host sends a snapshot of
# every car RATE times a second. It measures round trips, gaps between snapshots and how late each
# snapshot arrives compared with the fastest one, which is the delay remote cars must be drawn at.
#
#   server: Godot --headless --path . --script res://prototypes/net-probe/probe.gd -- server [port] [rate] [cars]
#   client: Godot --headless --path . --script res://prototypes/net-probe/probe.gd -- client <url> [seconds] [rate] [name] [nagle]
#
# The server listens on 127.0.0.1 only; cloudflared forwards the tunnel to it. Each client's final
# summary is sent to the server, which writes it with its own measurements to results/.

const STATE := 1
const ECHO := 2
const SNAPSHOT := 3
# Packet header: kind (u8), sequence (u32), sender's clock in microseconds (f64), little-endian.
const HEADER := 13
# One car's state from its driver, and one car in the host's snapshot.
const STATE_BYTES := 96
const CAR_BYTES := 80
const REPORT_EVERY := 5.0
const CONNECT_TIMEOUT := 15.0
const STALL_MS := [100.0, 250.0]
const SLEEP_US := 4000

var role := ""
var rate := 30.0
var interval_us := 33333
var next_send_us := 0
var sequence := 0
var noise := PackedByteArray()

var server := TCPServer.new()
var pending: Array[Dictionary] = []
var clients: Array[Dictionary] = []
var snapshot_bytes := HEADER+11*CAR_BYTES
var log_path := ""
var server_report_at := 0

var socket := WebSocketPeer.new()
var url := ""
var seconds := 60.0
var tester := "godot"
var keep_nagle := false
var started_us := 0
var opened_us := -1
var closing_until := -1
var report_at := REPORT_EVERY
var round_trips := PackedFloat32Array()
var snapshot_delays := PackedFloat64Array()
var snapshot_gaps := PackedFloat32Array()
var last_snapshot_us := -1
var last_snapshot := -1
var missing := 0
var finished := false

func _initialize() -> void:
	# With no window to draw, Godot sleeps this long every frame whatever the other settings:
	# 6.9 ms by default, which would hide short delays. On Windows Godot spins rather than sleeps
	# for about the last millisecond of each wait, so shorter waits cost more processor time.
	# PROBE_SLEEP_US overrides it.
	var sleep_us := OS.get_environment("PROBE_SLEEP_US")
	OS.low_processor_usage_mode_sleep_usec = int(sleep_us) if sleep_us.is_valid_int() else SLEEP_US
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	noise.resize(4096)
	for i in range(noise.size()): noise[i] = rng.randi_range(0,255)
	var args := OS.get_cmdline_user_args()
	role = args[0] if args.size()>0 else ""
	if role=="server":
		var port := int(args[1]) if args.size()>1 else 8787
		rate = float(args[2]) if args.size()>2 else 30.0
		snapshot_bytes = HEADER+(int(args[3]) if args.size()>3 else 11)*CAR_BYTES
		start_server(port)
	elif role=="client" and args.size()>1:
		url = args[1]
		seconds = float(args[2]) if args.size()>2 else 60.0
		rate = float(args[3]) if args.size()>3 else 30.0
		tester = args[4] if args.size()>4 else "godot"
		keep_nagle = args.size()>5 and args[5]=="nagle"
		start_client()
	else:
		print("Usage: -- server [port] [rate] [cars]   or   -- client <url> [seconds] [rate] [name]")
		finished = true
	interval_us = roundi(1000000.0/rate)

func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	if role=="server": serve(now)
	elif role=="client" and not finished: run_client(now)
	return finished

func packet(kind: int, number: int, time_us: float, size: int) -> PackedByteArray:
	var bytes := noise.slice(0,size)
	bytes.encode_u8(0,kind)
	bytes.encode_u32(1,number)
	bytes.encode_double(5,time_us)
	return bytes

# ---- Server ----------------------------------------------------------------------------------

func start_server(port: int) -> void:
	var error := server.listen(port,"127.0.0.1")
	if error!=OK:
		print("Could not listen on 127.0.0.1:%d (error %d)" % [port,error])
		finished = true
		return
	var folder := ProjectSettings.globalize_path("res://prototypes/net-probe/results")
	DirAccess.make_dir_recursive_absolute(folder)
	log_path = folder.path_join("probe-%s.log" % Time.get_datetime_string_from_system().replace(":","").replace("T","-"))
	write_log("Listening on ws://127.0.0.1:%d   %d Hz   snapshot %d bytes   log %s" % [port,roundi(rate),snapshot_bytes,log_path])
	next_send_us = Time.get_ticks_usec()
	server_report_at = next_send_us+int(REPORT_EVERY*1000000)

func write_log(text: String) -> void:
	var line := "[%s] %s" % [Time.get_time_string_from_system(),text]
	print(line)
	if log_path.is_empty(): return
	var file := FileAccess.open(log_path,FileAccess.READ_WRITE if FileAccess.file_exists(log_path) else FileAccess.WRITE)
	if file==null: return
	file.seek_end()
	file.store_line(line)

func serve(now: int) -> void:
	while server.is_connection_available():
		var tcp := server.take_connection()
		tcp.set_no_delay(true)
		var peer := WebSocketPeer.new()
		peer.inbound_buffer_size = 1<<20
		peer.outbound_buffer_size = 1<<20
		peer.accept_stream(tcp)
		pending.append({"socket":peer,"since":now})
	for i in range(pending.size()-1,-1,-1):
		var waiting: Dictionary = pending[i]
		var peer: WebSocketPeer = waiting.socket
		peer.poll()
		var state := peer.get_ready_state()
		if state==WebSocketPeer.STATE_OPEN:
			pending.remove_at(i)
			clients.append({"socket":peer,"name":"?","since":now,"delays":[],"gaps":[],"last":-1})
			write_log("Client connected (%d connected)" % clients.size())
		elif state==WebSocketPeer.STATE_CLOSED or now-int(waiting.since)>int(CONNECT_TIMEOUT*1000000):
			pending.remove_at(i)
	for i in range(clients.size()-1,-1,-1):
		var client: Dictionary = clients[i]
		var peer: WebSocketPeer = client.socket
		peer.poll()
		while peer.get_available_packet_count()>0:
			var data := peer.get_packet()
			if peer.was_string_packet(): read_text(client,data.get_string_from_utf8())
			elif data.size()>=HEADER and data.decode_u8(0)==STATE:
				peer.send(packet(ECHO,data.decode_u32(1),data.decode_double(5),HEADER))
				client.delays.append(now-data.decode_double(5))
				if int(client.last)>=0: client.gaps.append((now-int(client.last))/1000.0)
				client.last = now
		if peer.get_ready_state()==WebSocketPeer.STATE_CLOSED:
			write_log("%s disconnected after %.1f s (code %d %s)   upstream %s" % [client.name,(now-int(client.since))/1000000.0,peer.get_close_code(),peer.get_close_reason(),describe_stream(client.delays,client.gaps)])
			clients.remove_at(i)
	if now>=next_send_us:
		var snapshot := packet(SNAPSHOT,sequence,now,snapshot_bytes)
		sequence += 1
		for client in clients:
			var peer: WebSocketPeer = client.socket
			if peer.get_ready_state()==WebSocketPeer.STATE_OPEN: peer.send(snapshot)
		next_send_us += interval_us
		if now-next_send_us>interval_us: next_send_us = now+interval_us
	if now>=server_report_at:
		server_report_at = now+int(REPORT_EVERY*1000000)
		for client in clients:
			var peer: WebSocketPeer = client.socket
			print("  %s   upstream %s   queued %d B" % [client.name,describe_stream(client.delays,client.gaps),peer.get_current_outbound_buffered_amount()])

func read_text(client: Dictionary, text: String) -> void:
	var message = JSON.parse_string(text)
	if not message is Dictionary: return
	if message.has("hello"):
		client.name = str(message.hello).left(40)
		write_log("%s says hello (%s)" % [client.name,str(message.get("agent","")).left(120)])
	if message.has("summary"):
		write_log("%s summary %s" % [client.name,JSON.stringify(message.summary)])

func describe_stream(delays, gaps) -> String:
	if delays.is_empty(): return "no data"
	var late := lateness(delays)
	var gap := percentiles(gaps)
	return "late p50 %.0f p99 %.0f max %.0f ms   gap max %.0f ms   n %d" % [late.p50,late.p99,late.max,gap.max,delays.size()]

# ---- Client ----------------------------------------------------------------------------------

func start_client() -> void:
	started_us = Time.get_ticks_usec()
	socket.inbound_buffer_size = 1<<20
	socket.outbound_buffer_size = 1<<20
	var error := socket.connect_to_url(url)
	if error!=OK:
		print("Could not start connecting to %s (error %d)" % [url,error])
		finished = true
		return
	print("Connecting to %s ..." % url)

func run_client(now: int) -> void:
	socket.poll()
	var state := socket.get_ready_state()
	if state==WebSocketPeer.STATE_CONNECTING:
		if now-started_us>int(CONNECT_TIMEOUT*1000000):
			print("Timed out connecting after %.0f s" % CONNECT_TIMEOUT)
			finished = true
		return
	if state==WebSocketPeer.STATE_CLOSED:
		if opened_us<0: print("Could not connect (code %d %s)" % [socket.get_close_code(),socket.get_close_reason()])
		elif closing_until<0:
			print("Disconnected early after %.1f s (code %d %s)" % [(now-opened_us)/1000000.0,socket.get_close_code(),socket.get_close_reason()])
			print(JSON.stringify(summary(now,true),"  "))
		finished = true
		return
	if opened_us<0:
		opened_us = now
		next_send_us = now
		# Small packets go out at once instead of waiting to be batched (Nagle's algorithm). The
		# socket only exists once connected: for wss:// the name lookup and TLS come first.
		if not keep_nagle: socket.set_no_delay(true)
		print("Connected in %.0f ms%s" % [(now-started_us)/1000.0,"   (Nagle on)" if keep_nagle else ""])
		socket.send_text(JSON.stringify({"hello":tester,"agent":"Godot %s" % Engine.get_version_info().string}))
	# The summary is given a second to reach the server: a close right behind it can arrive in the
	# same read, and the server then drops the summary.
	if closing_until>=0:
		if now>closing_until:
			socket.close()
			closing_until = -1
			opened_us = -1
			finished = true
		return
	while socket.get_available_packet_count()>0:
		var data := socket.get_packet()
		if socket.was_string_packet() or data.size()<HEADER: continue
		var kind := data.decode_u8(0)
		if kind==ECHO:
			round_trips.append((now-data.decode_double(5))/1000.0)
		elif kind==SNAPSHOT:
			var number := data.decode_u32(1)
			if last_snapshot>=0 and number>last_snapshot+1: missing += number-last_snapshot-1
			last_snapshot = number
			snapshot_delays.append(now-data.decode_double(5))
			if last_snapshot_us>=0: snapshot_gaps.append((now-last_snapshot_us)/1000.0)
			last_snapshot_us = now
	if now>=next_send_us:
		socket.send(packet(STATE,sequence,now,STATE_BYTES))
		sequence += 1
		next_send_us += interval_us
		if now-next_send_us>interval_us: next_send_us = now+interval_us
	var running := (now-opened_us)/1000000.0
	if running>=report_at:
		report_at += REPORT_EVERY
		var trip := percentiles(round_trips)
		var late := lateness(snapshot_delays)
		print("%3.0f s   round trip p50 %.0f p95 %.0f max %.0f ms   snapshot late p99 %.0f max %.0f ms   stalls>%d ms %d" % [running,trip.p50,trip.p95,trip.max,late.p99,late.max,int(STALL_MS[0]),stalls(snapshot_gaps,STALL_MS[0])])
	if running>=seconds:
		var result := summary(now,false)
		print(JSON.stringify(result,"  "))
		socket.send_text(JSON.stringify({"summary":result}))
		closing_until = now+1000000

func summary(now: int, cut_short: bool) -> Dictionary:
	var late := lateness(snapshot_delays)
	return {
		"tester":tester,
		"nagle":keep_nagle,
		"url":url,
		"seconds":snappedf((now-opened_us)/1000000.0,0.1),
		"rate_hz":rate,
		"disconnected_early":cut_short,
		"round_trip_ms":percentiles(round_trips),
		"snapshot_gap_ms":percentiles(snapshot_gaps),
		"snapshot_late_ms":late,
		"stalls_over_100ms":stalls(snapshot_gaps,STALL_MS[0]),
		"stalls_over_250ms":stalls(snapshot_gaps,STALL_MS[1]),
		"snapshots_received":snapshot_delays.size(),
		"snapshots_missing":missing,
		# Remote cars drawn this far in the past would have their next snapshot 99% of the time.
		"suggested_render_delay_ms":ceili(1000.0/rate+float(late.p99)),
	}

# ---- Statistics ------------------------------------------------------------------------------

func percentiles(values) -> Dictionary:
	if values.is_empty(): return {"n":0,"min":0.0,"p50":0.0,"p95":0.0,"p99":0.0,"max":0.0}
	var sorted := Array(values)
	sorted.sort()
	var pick := func(share: float) -> float: return snappedf(float(sorted[mini(sorted.size()-1,floori(share*sorted.size()))]),0.1)
	return {"n":sorted.size(),"min":pick.call(0.0),"p50":pick.call(0.5),"p95":pick.call(0.95),"p99":pick.call(0.99),"max":snappedf(float(sorted[-1]),0.1)}

# How much later than the fastest one each packet arrived, in ms. The two clocks differ by a fixed
# offset, which subtracting the smallest delay removes.
func lateness(delays) -> Dictionary:
	if delays.is_empty(): return percentiles([])
	var fastest: float = delays[0]
	for value in delays: fastest = minf(fastest,value)
	var late := PackedFloat32Array()
	for value in delays: late.append((value-fastest)/1000.0)
	return percentiles(late)

func stalls(gaps, limit: float) -> int:
	var count := 0
	for gap in gaps:
		if gap>limit: count += 1
	return count
