extends RefCounted

signal save_completed(generation: int, kind: String, ok: bool)

const Teams := preload("res://src/data/team_grid.gd")
const FILE := "user://driver.cfg"
const Tyres := preload("res://src/car/tyres.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
const DEFAULTS := {"sensitivity":1.0,"dead_zone":0.12,"engine":0.8,"radio_volume":0.8,"radio_frequency":1,"effects":0.8,"detail":1,"fullscreen":false,"steering_aid":true,"traction_aid":true,"abs":true,"stability_aid":true,"rival_skill":1,"laps":3,"start_tyre":Tyres.SOFT,"qualifying":false,"formation":false,"manual_launch":false,"cooldown_lap":false,"vibration":true,"camera":0,"field_of_view":65,"weather":0,"time_of_day":0,"racing_line":2,"camera_shake":true,"name_tags":true,"ghost":true,"music":0.4,"team":0,"grid_size":11,"fps_counter":false,"wall_clock":true,"frame_limit":0,"aero_aid":true,"hybrid":false}
const KEYS := {"gas":KEY_W,"brake":KEY_S,"left":KEY_A,"right":KEY_D,"restart":KEY_R,"recover":KEY_F,"camera":KEY_C,"pit":KEY_P,"radio":KEY_T,"ers_mode":KEY_M,"boost":KEY_SPACE,"override":KEY_E,"aero":KEY_Q}
# Throttle and brake ignore this much of their travel above where they rest (pedals.gd).
const PEDAL_DEAD_ZONE := 0.15
# Axes are encoded above the controller button range, with direction in the low binary digit.
const PADS := {"gas":111,"brake":109,"left":100,"right":101,"restart":JOY_BUTTON_X,"recover":JOY_BUTTON_Y,"camera":JOY_BUTTON_RIGHT_SHOULDER,"pit":JOY_BUTTON_LEFT_SHOULDER,"radio":JOY_BUTTON_RIGHT_STICK,"ers_mode":JOY_BUTTON_DPAD_RIGHT,"boost":JOY_BUTTON_A,"override":JOY_BUTTON_B,"aero":JOY_BUTTON_LEFT_STICK}
const TITLES := {"gas":"Accelerate","brake":"Brake","left":"Steer left","right":"Steer right","restart":"Restart (hold)","recover":"Return to track","camera":"Change camera","radio":"Team radio","pit":"Pit stop","ers_mode":"Energy mode","boost":"Boost (hold)","override":"Manual Override","aero":"Straight Mode"}
const ARROWS := {"gas":KEY_UP,"brake":KEY_DOWN,"left":KEY_LEFT,"right":KEY_RIGHT}
const SKILL_NAMES := ["Easy","Medium","Hard","Expert"]
const LAP_CHOICES := [1,3,8,12,20]
# Lengths the menu no longer offers; saved races over them stay in the history.
const RETIRED_LAP_CHOICES := [2,5]
const WEATHER_NAMES := ["Dry","Rain","Random","Changing"]
# Circuit runs night races at night and the rest by day; Day and Night apply to every circuit.
const TIME_NAMES := ["Circuit","Day","Night"]
const LINE_NAMES := ["Off","Braking","Full"]
# Frame pacing: wait for the display, cap at 30 or 60 frames per second, or run uncapped.
const FRAME_NAMES := ["VSync","30 FPS","60 FPS","Unlimited"]
const DETAIL_NAMES := ["Low","Standard","High","Ultra"]
const RADIO_FREQUENCY_NAMES := ["Essential","Balanced","Detailed"]
const NAME_LENGTH := 12
# Room for a respelled name, such as "Borto letto" for Bortoleto.
const SPOKEN_LENGTH := 24
# Every circuit, in the menus' order (a championship draws its own, see season_order), and
# points by finishing place.
const SEASON := ["monza","spa","suzuka","imola","interlagos","silverstone","monaco","zandvoort","mexico","bahrain","jeddah","spielberg","austin","hungaroring","barcelona","montreal","melbourne","las_vegas","baku","singapore","abu_dhabi","shanghai","portimao","sepang","miami"]
const POINTS := [10,7,5,3,2,1]
# With both cars of every team racing, the first ten score.
const FULL_FIELD_POINTS := [25,18,15,12,10,8,6,4,2,1]
var options := DEFAULTS.duplicate()
var keys := KEYS.duplicate()
var pads := PADS.duplicate()
const CIRCUITS := {"monza":"Monza","spa":"Spa-Francorchamps","suzuka":"Suzuka","imola":"Imola","interlagos":"Interlagos","silverstone":"Silverstone","monaco":"Monaco","zandvoort":"Zandvoort","mexico":"Mexico City","bahrain":"Bahrain","jeddah":"Jeddah","spielberg":"Red Bull Ring","austin":"Circuit of the Americas","hungaroring":"Hungaroring","barcelona":"Barcelona-Catalunya","montreal":"Montreal","melbourne":"Albert Park","las_vegas":"Las Vegas","baku":"Baku","singapore":"Singapore","abu_dhabi":"Abu Dhabi","shanghai":"Shanghai","portimao":"Portimão","sepang":"Sepang","miami":"Miami"}
var circuit := "monza"
var best_laps := {}
var race_results := {}
# The 2026 hybrid laps far faster than today's car, so its records are kept apart: its best
# laps, best-lap traces and telemetry sit under the circuit's id with HYBRID_RECORDS appended,
# chosen by the Power unit option. Records set before the hybrid stay as they were.
const HYBRID_RECORDS := "@2026"
func record_key(id: String) -> String:
	return id+HYBRID_RECORDS if bool(options.get("hybrid",false)) else id
var best: float:
	get: return best_laps.get(record_key(circuit),0.0)
	set(value): best_laps[record_key(circuit)] = value
var last_race: String:
	get: return race_results.get(circuit,"")
	set(value): race_results[circuit] = value
var save_error: bool:
	get: return driver_save_error or telemetry_save_error or _failed_saves.has("frames")
var driver_save_error: bool:
	get: return _failed_saves.has("driver")
var telemetry_save_error: bool:
	get: return _failed_saves.has("telemetry")
var driver_save_pending: bool:
	get: return _save_pending("driver")
var telemetry_save_pending: bool:
	get: return _save_pending("telemetry")
const PLAYER_RACE_HISTORY_LIMIT := 20
var player_race_history: Array[Dictionary] = []
var player_race_totals := empty_player_race_totals()
var player_circuit_totals := {}
# The player's totals by rival skill, and the best clean championship laps (see commit_lap_records).
var player_difficulty_totals := {}
var lap_records := {}
# A single offline player race can advance the committed sequence. It stays in the profile
# with the counters, including after the corresponding result falls off the history.
var _committed_player_race_sequence := 0
var _issued_player_race_sequence := 0
var last_player_race: Dictionary:
	get: return {} if player_race_history.is_empty() else player_race_history[0]
# The championship in progress: the next round to race (0 means none) and each driver's points.
# One list of scored rounds per championship, oldest first.
var championship_history: Array = []
var running_details := {}
var season_round := 0
# The circuits of the championship in progress, or of the next one when none is, by round.
# Every championship draws its own order; SEASON is the menus' order.
var season_order := SEASON.duplicate()
var season_teams := Teams.entrants(0,Teams.FIELDS[0])
var season_points := [0,0,0,0,0,0,0,0,0,0,0]
# Each driver's count of finishes in each place this season, for the tie-break: equal points
# go to the driver with more wins, then more second places, and so on.
var season_places := new_places()
# Finishing order of the latest round, the last tie-break.
var season_last_order := range(Teams.FIELDS[0])
# A championship race that is running: its round (0 means none), the running order and whether
# the player had finished. If the game ends before the round is scored, the next launch scores it.
var running_round := 0
var running_order := range(Teams.FIELDS[0])
var running_finished := false
# Cars that had retired from that race; they score nothing.
var running_out := []
# The weather rolled for a championship round ({round, choice, wet, air, wind_x, wind_z}), so
# leaving its qualifying and coming back does not roll it again. Empty when none.
var round_weather := {}
var last_season := ""
# The pit boxes' order of teams, from the first box at the pit entry: the latest finished
# championship's final standings. Empty until a championship has been finished.
var pit_order := []
# The player's name in results; empty shows "You".
var driver_name := ""
# How race engineers say driver_name in online races; empty says it as written.
var spoken_name := ""
# Per circuit: lap time at every 10 m of the personal-best lap, and best driving-school times.
var best_traces := {}
# Where Mexico City's start line stands. Change it whenever the line moves.
const MEXICO_LINE := "between stands 1 and 2"
# Per circuit: the car data along the personal-best lap (telemetry.gd channels), kept in a
# file of its own beside the profile.
const Telemetry := preload("res://src/race/telemetry.gd")
var best_telemetry := {}
var _telemetry_laps := {}
const TELEMETRY_LAP_ID := "_lap_id"
const NO_LAP_TELEMETRY := "-"
# Frame rates recorded while driving (frame_stats.gd), in a file of their own beside the profile.
const FrameStats := preload("res://src/race/frame_stats.gd")
var _frame_records := {}
var _frames_loaded := false
var _frames_unsaved := false
var school_best := {}
# Per controller model (Godot's joypad id): where its throttle and brake triggers rest and reach
# pressed fully, from the Calibrate pedals page: {"gas_rest", "gas_full", "brake_rest", "brake_full"}.
var pedal_calibration := {}
# Per circuit: the driver's car setup (car_setup.gd); a circuit not here uses its usual setup.
var setups := {}
# Where the profile is kept; tests that check saving point it at a file of their own.
var file := FILE
# Tests turn this off so they never overwrite the player's saved settings and records.
var persist := true
var _binding_cache := {}
var _io_mutex := Mutex.new()
var _io_task := -1
var _writer_draining := false
var _save_queue: Array[Dictionary] = []
var _save_results: Array[Dictionary] = []
var _save_generation := 0
var _last_queued := {}
var _last_completed := {}
var _failed_saves := {}

const PAD_NAMES := {JOY_BUTTON_RIGHT_STICK:"Right stick click",JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",JOY_BUTTON_LEFT_SHOULDER:"Left bumper",JOY_BUTTON_LEFT_STICK:"Left stick click",JOY_BUTTON_DPAD_UP:"D-pad ↑",JOY_BUTTON_DPAD_DOWN:"D-pad ↓",JOY_BUTTON_DPAD_LEFT:"D-pad ←",JOY_BUTTON_DPAD_RIGHT:"D-pad →",JOY_BUTTON_RIGHT_SHOULDER:"Right bumper",100:"Left stick ←",101:"Left stick →",109:"Left trigger",111:"Right trigger"}

func _save_pending(kind: String) -> bool:
	return _last_queued.get(kind,0)>_last_completed.get(kind,0)

func _save_request(kind: String, path: String, payload: Variant, requires := {}) -> Dictionary:
	_save_generation += 1
	_last_queued[kind] = _save_generation
	return {"generation":_save_generation,"kind":kind,"path":ProjectSettings.globalize_path(path),
		"payload":payload,"requires":requires}

func _enqueue_save(kind: String, path: String, payload: Variant, requires := {}) -> int:
	var request := _save_request(kind,path,payload,requires)
	_io_mutex.lock()
	_save_queue.append(request)
	var restart := not _writer_draining
	if restart: _writer_draining = true
	_io_mutex.unlock()
	if restart:
		if _io_task>=0:
			# The previous drain has left its queue loop and cannot take the new request.
			WorkerThreadPool.wait_for_task_completion(_io_task)
		_io_task = WorkerThreadPool.add_task(_drain_saves)
	return request.generation

func _drain_saves() -> void:
	while true:
		_io_mutex.lock()
		if _save_queue.is_empty():
			_writer_draining = false
			_io_mutex.unlock()
			return
		var request: Dictionary = _save_queue.pop_front()
		_io_mutex.unlock()
		var ok := _write_save(request)
		var completed := {"generation":request.generation,"kind":request.kind,"path":request.path,"requires":request.requires}
		_io_mutex.lock()
		_save_results.append({"request":completed,"ok":ok})
		_io_mutex.unlock()

func _finish_save(request: Dictionary, ok: bool) -> void:
	var kind: String = request.kind
	_last_completed[kind] = request.generation
	if ok:
		_failed_saves.erase(kind)
	else:
		_failed_saves[kind] = {"path":request.path,"requires":request.requires}
	save_completed.emit(request.generation,kind,ok)

func _collect_save_results(wait: bool) -> void:
	if _io_task<0: return
	if wait or WorkerThreadPool.is_task_completed(_io_task):
		WorkerThreadPool.wait_for_task_completion(_io_task)
		_io_task = -1
	_io_mutex.lock()
	var results := _save_results
	_save_results = []
	_io_mutex.unlock()
	for result in results:
		_finish_save(result.request,result.ok)

func poll_io() -> void:
	_collect_save_results(false)

func flush_io() -> void:
	while _io_task>=0:
		_collect_save_results(true)

func retry_failed_io() -> void:
	if not persist: return
	for kind: String in ["driver","telemetry","frames"]:
		if _failed_saves.has(kind) and not _save_pending(kind):
			var request: Dictionary = _failed_saves[kind]
			var path: String = {"driver":file,"telemetry":telemetry_file(),"frames":frames_file()}[kind]
			if request.path!=ProjectSettings.globalize_path(path):
				_failed_saves.erase(kind)
			elif kind=="driver":
				save_driver_async()
			elif kind=="frames":
				_enqueue_save(kind,path,_frame_records.duplicate())
			else:
				# A newer lap can supersede the failed snapshot before Retry is pressed.
				var record_id: String = request.requires.get("record_id","")
				_enqueue_save(kind,path,_telemetry_snapshot(),_telemetry_requirement(record_id))

func invalidate_binding_cache() -> void:
	_binding_cache.clear()

func load_driver() -> void:
	flush_io()
	_failed_saves.clear()
	_binding_cache.clear()
	pedal_calibration.clear()
	player_race_history.clear()
	player_race_totals = empty_player_race_totals()
	player_circuit_totals.clear()
	player_difficulty_totals.clear()
	lap_records.clear()
	_committed_player_race_sequence = 0
	_issued_player_race_sequence = 0
	_telemetry_laps.clear()
	_frame_records.clear()
	_frames_loaded = false
	_frames_unsaved = false
	championship_history.clear()
	running_details.clear()
	season_round = 0
	season_order = SEASON.duplicate()
	season_teams = Teams.entrants(0,Teams.FIELDS[0])
	season_points = [0,0,0,0,0,0,0,0,0,0,0]
	season_places = new_places()
	season_last_order = range(Teams.FIELDS[0])
	running_round = 0
	running_order = range(Teams.FIELDS[0])
	running_finished = false
	running_out.clear()
	round_weather.clear()
	last_season = ""
	pit_order.clear()
	driver_name = ""
	spoken_name = ""
	best_laps.clear()
	race_results.clear()
	best_traces.clear()
	best_telemetry.clear()
	school_best.clear()
	setups.clear()
	var cfg := _parse_driver(_read_bytes(file))
	if cfg==null:
		cfg = _parse_driver(_read_bytes(file+".bak"))
		if cfg==null:
			if season_round==0: _draw_unsaved_order()
			return
	_load_player_races(cfg)
	pedal_calibration = checked_calibration(cfg.get_value("calibration","pedals",{}))
	for key in DEFAULTS:
		var value: Variant = cfg.get_value("settings",key,DEFAULTS[key])
		if typeof(value)!=typeof(DEFAULTS[key]) or (value is float and not is_finite(value)):
			continue
		match key:
			"sensitivity": options[key] = clampf(value,0.5,1.5)
			"dead_zone": options[key] = clampf(value,0.05,0.30)
			"engine","effects","radio_volume": options[key] = clampf(value,0,1)
			"radio_frequency": options[key] = clampi(value,0,RADIO_FREQUENCY_NAMES.size()-1)
			"detail": options[key] = clampi(value,0,DETAIL_NAMES.size()-1)
			"rival_skill": options[key] = clampi(value,0,SKILL_NAMES.size()-1)
			"start_tyre": options[key] = clampi(value,Tyres.SOFT,Tyres.WET)
			"laps": if LAP_CHOICES.has(value): options[key] = value
			"camera": options[key] = clampi(value,0,3)
			"field_of_view": options[key] = clampi(value,45,85)
			"weather": options[key] = clampi(value,0,WEATHER_NAMES.size()-1)
			"time_of_day": options[key] = clampi(value,0,TIME_NAMES.size()-1)
			"racing_line": options[key] = clampi(value,0,LINE_NAMES.size()-1)
			"frame_limit": options[key] = clampi(value,0,FRAME_NAMES.size()-1)
			"team": options[key] = clampi(value,0,Teams.NAMES.size()-1)
			"grid_size": options[key] = Teams.field(value)
			"music": options[key] = clampf(value,0,1)
			"fullscreen","steering_aid","traction_aid","abs","stability_aid","qualifying","formation","manual_launch","cooldown_lap","vibration","camera_shake","name_tags","ghost","fps_counter","wall_clock","aero_aid","hybrid": options[key] = value
	for group in ["keys","pads"]:
		var defaults: Dictionary = KEYS if group=="keys" else PADS
		var loaded := {}
		for action in defaults:
			var value: Variant = cfg.get_value(group,action,defaults[action])
			# An older profile may already use a newer action's default for another action: the newer
			# action takes the first free key or button instead.
			if not cfg.has_section_key(group,action) and loaded.values().has(value):
				var candidates := range(KEY_A,KEY_Z+1) if group=="keys" else range(JOY_BUTTON_MAX)
				for candidate: int in candidates:
					if allowed(group,candidate) and not loaded.values().has(candidate):
						value = candidate
						break
			if typeof(value)!=TYPE_INT or not allowed(group,value) or loaded.values().has(value):
				loaded.clear()
				break
			loaded[action] = value
		if loaded.size()==defaults.size():
			if group=="keys": keys = loaded
			else: pads = loaded
	var selected: Variant = cfg.get_value("settings","circuit","monza")
	if selected is String and CIRCUITS.has(selected):
		circuit = selected
	championship_history.clear()
	var history: Variant = cfg.get_value("championship","history",[])
	if history is Array:
		for season: Variant in history:
			if not season is Array: continue
			var rows := []
			for row: Variant in season:
				if not row is Dictionary or not CIRCUITS.has(row.get("circuit")): continue
				if not row.get("round") is int or row.round<1 or row.round>SEASON.size(): continue
				if not rows.is_empty() and row.round<=rows[-1].round: continue
				if not row.get("team") in range(Teams.NAMES.size()) or not row.get("leader") in range(Teams.MOST): continue
				if not ["start","finish","stops","points","total","previous"].all(func(k): return row.get(k) is int): continue
				if not (row.get("penalty") is float or row.get("penalty") is int): continue
				if row.previous < -1 or row.previous>=Teams.MOST: continue
				# The round's top three by driver number; rounds saved before it was kept have none.
				if row.has("podium") and not (row.podium is Array and row.podium.size()<=3 and row.podium.all(func(t): return t is int and t>=0 and t<Teams.MOST)): row.erase("podium")
				var award_team: Variant = row.get("driver_of_the_day_team",-1)
				if not _valid_race_int(award_team,-1,Teams.MOST-1) or (award_team==row.team and row.finish<=0):
					row.erase("driver_of_the_day_team")
				# The teams' and drivers' standings, kept on a season's latest round only.
				if row.has("teams") and not valid_standings(row.teams,Teams.NAMES.size()): row.erase("teams")
				if row.has("drivers") and not valid_standings(row.drivers,Teams.MOST): row.erase("drivers")
				# Who won a title at this round, on the round that settled it.
				if row.has("drivers_title") and not _valid_race_int(row.drivers_title,0,Teams.MOST-1): row.erase("drivers_title")
				if row.has("teams_title") and not _valid_race_int(row.teams_title,0,Teams.NAMES.size()-1): row.erase("teams_title")
				# The rival skill the round was driven at, -1 where it is unknown.
				if row.has("difficulty") and not _valid_race_int(row.difficulty,-1,SKILL_NAMES.size()-1): row.erase("difficulty")
				rows.append(row)
			championship_history.append(rows)
	_load_lap_records(cfg)
	running_details.clear()
	var round: Variant = cfg.get_value("championship","round",0)
	var points: Variant = cfg.get_value("championship","points",[])
	if round is int and round>=1 and round<=SEASON.size() and points is Array and points.size()>=2 and points.size()<=Teams.MOST and points.all(func(value: Variant) -> bool: return value is int and value>=0):
		season_round = round
		season_points = points.duplicate()
		var count: int = points.size()
		var saved_teams: Variant = cfg.get_value("championship","teams",[])
		season_teams = saved_teams.duplicate() if Teams.valid(saved_teams,count,2) else Teams.entrants(0,count)
		season_places = new_places(count)
		season_last_order = range(count)
		var places: Variant = cfg.get_value("championship","places",[])
		if places is Array and places.size()==count and places.all(func(row: Variant) -> bool: return row is Array and row.size()==count and row.all(func(value: Variant) -> bool: return value is int and value>=0)):
			season_places = places.duplicate(true)
		var order: Variant = cfg.get_value("championship","last_order",[])
		if order is Array and order.size()==count and range(count).all(func(i: int) -> bool: return order.has(i)):
			season_last_order = order.duplicate()
		var running: Variant = cfg.get_value("championship","running_round",0)
		var running_at: Variant = cfg.get_value("championship","running_order",[])
		var running_done: Variant = cfg.get_value("championship","running_finished",false)
		if running is int and running==round and running_at is Array and running_at.size()==count and range(count).all(func(i: int) -> bool: return running_at.has(i)) and running_done is bool:
			running_round = running
			running_order = running_at.duplicate()
			running_finished = running_done
			var snapshot: Variant = cfg.get_value("championship","running_details",{})
			if snapshot is Dictionary and snapshot.get("start") is int and snapshot.get("stops") is int and (snapshot.get("penalty") is float or snapshot.get("penalty") is int):
				running_details = snapshot.duplicate(true)
				if not running_details.get("player_result",{}) is Dictionary:
					running_details.erase("player_result")
				else:
					var sequence: Variant = running_details.get("player_result",{}).get("sequence")
					if _valid_race_int(sequence,1,MAX_PLAYER_RACE_SEQUENCE):
						_issued_player_race_sequence = maxi(_issued_player_race_sequence,sequence)
			var out_cars: Variant = cfg.get_value("championship","running_out",[])
			if out_cars is Array and out_cars.all(func(i: Variant) -> bool: return i is int and i>=0 and i<count):
				running_out = out_cars.duplicate()
	var circuits: Variant = cfg.get_value("championship","circuits",[])
	if _valid_season_order(circuits):
		season_order = circuits.duplicate()
		# Circuits added to the game since the order was drawn come last.
		for id: String in SEASON:
			if not season_order.has(id): season_order.append(id)
	elif season_round>0:
		# A championship begun before orders were drawn runs to its end in the fixed one.
		season_order = SEASON.duplicate()
	else:
		_draw_unsaved_order()
	round_weather = {}
	var kept: Variant = cfg.get_value("championship","round_weather",{})
	if kept is Dictionary and kept.get("round") is int and kept.round==season_round and season_round>0 and kept.get("choice") is int and kept.get("wet") is bool and ["air","wind_x","wind_z"].all(func(k): return kept.get(k) is float and is_finite(kept[k])):
		round_weather = kept.duplicate()
	var saved_name: Variant = cfg.get_value("driver","name","")
	if saved_name is String: driver_name = clean_name(saved_name)
	var saved_spoken: Variant = cfg.get_value("driver","spoken","")
	if saved_spoken is String: spoken_name = clean_name(saved_spoken,SPOKEN_LENGTH)
	var season_text: Variant = cfg.get_value("championship","last_season","")
	if season_text is String:
		last_season = season_text.left(90)
	var boxes: Variant = cfg.get_value("championship","pit_order",[])
	pit_order = boxes.duplicate() if boxes is Array and boxes.size()>=2 and Teams.valid(boxes,boxes.size()) else []
	# A restored circuit default is represented by the absence of an override.
	setups.clear()
	for course: String in CIRCUITS:
		for key: String in ["best","best_2026"]:
			var record: Variant = cfg.get_value(course,key,0.0)
			if (typeof(record)==TYPE_FLOAT or typeof(record)==TYPE_INT) and is_finite(float(record)) and float(record)>0:
				var record_id := course if key=="best" else course+HYBRID_RECORDS
				best_laps[record_id] = float(record)
				var lap_id: Variant = cfg.get_value(course,"telemetry_lap" if key=="best" else "telemetry_lap_2026","")
				if lap_id is String and not lap_id.is_empty(): _telemetry_laps[record_id] = lap_id
		var last: Variant = cfg.get_value(course,"last_race","")
		if last is String:
			race_results[course] = last.left(90)
		# A trace counts metres from the start line, so one from before the line moved is dropped.
		var same_line: bool = course!="mexico" or cfg.get_value(course,"start_line","")==MEXICO_LINE
		var trace: Variant = cfg.get_value(course,"trace",PackedFloat32Array())
		if trace is PackedFloat32Array and valid_trace(trace) and same_line:
			best_traces[course] = trace
		var hybrid_trace: Variant = cfg.get_value(course,"trace_2026",PackedFloat32Array())
		if hybrid_trace is PackedFloat32Array and valid_trace(hybrid_trace) and same_line: best_traces[course+HYBRID_RECORDS] = hybrid_trace
		var school: Variant = cfg.get_value(course,"school",[])
		if school is Array and school.size()==3 and school.all(func(value: Variant) -> bool: return (value is float or value is int) and is_finite(float(value)) and float(value)>=0):
			school_best[course] = [float(school[0]),float(school[1]),float(school[2])]
			# The first challenge runs from the grid to Turn 1, a different distance from the old line.
			if not same_line: school_best[course][0] = 0.0
		var setup := CarSetup.checked(cfg.get_value(course,"setup",{}),{})
		if not setup.is_empty(): setups[course] = setup
	load_telemetry(true)

func telemetry_file() -> String:
	return file.get_basename()+"_telemetry.bin"

func load_telemetry(match_lap := false) -> void:
	best_telemetry.clear()
	var path := telemetry_file()
	var data: Variant = _parse_telemetry(_read_bytes(path))
	var backup: Variant = null
	var tried_backup := data==null or not match_lap
	if data==null:
		data = _parse_telemetry(_read_bytes(path+".bak"))
		if data==null: return
	# A recovered profile may be from the generation that the telemetry backup matches.
	for course: String in CIRCUITS:
		for record_id: String in [course,course+HYBRID_RECORDS]:
			if course=="mexico" and not best_traces.has(record_id): continue
			var lap_id: String = _telemetry_laps.get(record_id,"")
			if match_lap and lap_id==NO_LAP_TELEMETRY: continue
			var lap: Variant = data.get(record_id)
			var found := _telemetry_matches(lap,lap_id,match_lap)
			if not found and match_lap and (not lap_id.is_empty() or lap is Dictionary):
				if not tried_backup:
					backup = _parse_telemetry(_read_bytes(path+".bak"))
					tried_backup = true
				if backup is Dictionary:
					lap = backup.get(record_id)
					found = _telemetry_matches(lap,lap_id,true)
			if found:
				lap.erase(TELEMETRY_LAP_ID)
				best_telemetry[record_id] = lap

static func _telemetry_matches(lap: Variant, lap_id: String, match_lap: bool) -> bool:
	return lap is Dictionary and (not match_lap or lap.get(TELEMETRY_LAP_ID,"")==lap_id) and Telemetry.valid(lap)

func _telemetry_snapshot() -> Dictionary:
	var snapshot := {}
	for record_id: String in best_telemetry:
		var lap: Dictionary = best_telemetry[record_id].duplicate(false)
		if _telemetry_laps.has(record_id): lap[TELEMETRY_LAP_ID] = _telemetry_laps[record_id]
		snapshot[record_id] = lap
	return snapshot

func _telemetry_requirement(record_id: String) -> Dictionary:
	if not _telemetry_laps.has(record_id): return {}
	var course := record_id.trim_suffix(HYBRID_RECORDS)
	return {"path":ProjectSettings.globalize_path(file),"circuit":course,"record_id":record_id,
		"key":"telemetry_lap" if record_id==course else "telemetry_lap_2026","lap":_telemetry_laps[record_id]}

func save_personal_best_async(data: Dictionary) -> int:
	var record_id := record_key(circuit)
	if data.is_empty():
		_telemetry_laps[record_id] = NO_LAP_TELEMETRY
		best_telemetry.erase(record_id)
		return save_driver_async()
	best_telemetry[record_id] = data.duplicate(true)
	if not persist: return 0
	_telemetry_laps[record_id] = Crypto.new().generate_random_bytes(16).hex_encode()
	save_driver_async()
	return _enqueue_save("telemetry",telemetry_file(),_telemetry_snapshot(),_telemetry_requirement(record_id))

# Writes every circuit's personal-best telemetry. Returns false when the file could not be written.
func save_telemetry() -> bool:
	if not persist: return true
	flush_io()
	var request := _save_request("telemetry",telemetry_file(),_telemetry_snapshot())
	var ok := _write_save(request)
	_finish_save(request,ok)
	return ok

func save_telemetry_async() -> int:
	if not persist: return 0
	return _enqueue_save("telemetry",telemetry_file(),_telemetry_snapshot())

func frames_file() -> String:
	return file.get_basename()+"_frames.bin"

# The recorded frame rates by frame_stats.gd key(), read from the file when first asked for.
func frame_records() -> Dictionary:
	if _frames_loaded or not persist: return _frame_records
	_frames_loaded = true
	var data: Variant = _parse_telemetry(_read_bytes(frames_file()))
	if data==null: data = _parse_telemetry(_read_bytes(frames_file()+".bak"))
	if data is Dictionary:
		for id: Variant in data:
			if FrameStats.valid(data[id]) and FrameStats.key(data[id])==id: _frame_records[id] = data[id]
	return _frame_records

func add_frames(fresh: Dictionary) -> void:
	if fresh.is_empty(): return
	FrameStats.keep(frame_records(),fresh)
	_frames_unsaved = true

func save_frames_async() -> int:
	if not persist or not _frames_unsaved: return 0
	_frames_unsaved = false
	return _enqueue_save("frames",frames_file(),_frame_records.duplicate())

static func empty_player_race_totals() -> Dictionary:
	return {"recorded":0,"wins":0,"podiums":0,"dnf":0,"best_finish":0}

const MAX_PLAYER_RACE_SEQUENCE := 9007199254740991

func issue_player_race_sequence() -> int:
	_issued_player_race_sequence += 1
	return _issued_player_race_sequence

static func _valid_race_id(value: Variant) -> bool:
	return value is String and value.length()==32 and value.is_valid_hex_number()

static func _valid_race_int(value: Variant, minimum: int, maximum: int) -> bool:
	return value is int and value>=minimum and value<=maximum

static func _valid_race_time(value: Variant, minimum: float) -> bool:
	return (value is float or value is int) and is_finite(value) and value>=minimum

static func _valid_player_race(row: Variant) -> bool:
	if not row is Dictionary or not _valid_race_id(row.get("id")) or not CIRCUITS.has(row.get("circuit")):
		return false
	if not _valid_race_int(row.get("sequence"),1,MAX_PLAYER_RACE_SEQUENCE): return false
	var mode: Variant = row.get("mode")
	var round: Variant = row.get("round")
	if mode=="championship":
		if not _valid_race_int(round,1,SEASON.size()): return false
	elif mode!="quick_race" or round!=null:
		return false
	if not _valid_race_time(row.get("started_at"),1.0) or not _valid_race_time(row.get("timestamp"),1.0):
		return false
	if not _valid_race_int(row.get("team"),0,Teams.NAMES.size()-1) or not ["hybrid","standard"].has(row.get("power_unit")):
		return false
	if not _valid_race_int(row.get("difficulty"),0,SKILL_NAMES.size()-1) or not _valid_race_int(row.get("weather"),0,WEATHER_NAMES.size()-1):
		return false
	if not (row.get("wet_start") is bool and row.get("wet_end") is bool):
		return false
	var field: Variant = row.get("field_size")
	if not _valid_race_int(field,2,Teams.MOST) or not _valid_race_int(row.get("grid_position"),1,field):
		return false
	var scheduled: Variant = row.get("scheduled_laps")
	var completed: Variant = row.get("completed_laps")
	if not scheduled is int or not (LAP_CHOICES.has(scheduled) or RETIRED_LAP_CHOICES.has(scheduled)) or not _valid_race_int(completed,0,scheduled):
		return false
	if not _valid_race_int(row.get("pit_stops"),0,2147483647) or not _valid_race_time(row.get("penalty_seconds"),0.0):
		return false
	var times: Variant = row.get("lap_times")
	var valid: Variant = row.get("lap_valid")
	if not times is PackedFloat32Array or not valid is Array or times.size()!=completed or valid.size()!=completed:
		return false
	for i in range(completed):
		if not _valid_race_time(times[i],0.001) or not valid[i] is bool: return false
	var retirement: Variant = row.get("retirement")
	if not retirement is String: return false
	if retirement.is_empty():
		return _valid_race_int(row.get("finish_position"),1,field) and _valid_race_time(row.get("raw_finish_seconds"),0.001)
	return row.get("finish_position")==null and row.get("raw_finish_seconds")==null

static func _valid_sector_triplet(value: Variant) -> bool:
	if not value is PackedFloat32Array or value.size()!=3: return false
	for seconds in value:
		if not _valid_race_time(seconds,0.0): return false
	return true

static func _copy_player_race(row: Dictionary) -> Dictionary:
	var copy := row.duplicate(true)
	var award: Variant = row.get("driver_of_the_day",false)
	if not award is bool or (award and row.finish_position==null):
		copy.erase("driver_of_the_day")
	var splits: Variant = row.get("lap_sectors")
	if not splits is Array or splits.size()!=row.completed_laps or not splits.all(_valid_sector_triplet):
		copy.erase("lap_sectors")
	if not _valid_sector_triplet(row.get("partial_sectors")): copy.erase("partial_sectors")
	var stops: Variant = row.get("pit_laps")
	if not stops is PackedInt32Array or stops.size()>row.pit_stops:
		copy.erase("pit_laps")
	else:
		for lap in stops:
			if not _valid_race_int(lap,1,row.scheduled_laps):
				copy.erase("pit_laps")
				break
	return copy

static func _read_player_race_totals(value: Variant) -> Dictionary:
	var totals := empty_player_race_totals()
	if not value is Dictionary: return totals
	for key in totals:
		if not _valid_race_int(value.get(key),0,2147483647): return totals
	if value.dnf>value.recorded or value.podiums>value.recorded-value.dnf or value.wins>value.podiums:
		return totals
	if not _valid_race_int(value.best_finish,0,Teams.MOST): return totals
	if value.recorded==value.dnf:
		if value.best_finish!=0: return totals
	elif value.best_finish==0 or (value.wins>0)!=(value.best_finish==1) or (value.podiums>0)!=(value.best_finish<=3):
		return totals
	for key in totals: totals[key] = value[key]
	var awards: Variant = value.get("driver_of_the_day",0)
	if _valid_race_int(awards,1,totals.recorded-totals.dnf): totals["driver_of_the_day"] = awards
	return totals

func _load_player_races(cfg: ConfigFile) -> void:
	if not cfg.has_section("player_races"):
		var legacy: Variant = cfg.get_value("driver","last_player_race",{})
		if legacy is Dictionary and not legacy.is_empty():
			legacy["sequence"] = issue_player_race_sequence()
			commit_player_race(legacy)
		return
	var saved_totals: Variant = cfg.get_value("player_races","totals",{})
	player_race_totals = _read_player_race_totals(saved_totals)
	var circuits: Variant = cfg.get_value("player_races","circuits",{})
	if circuits is Dictionary:
		for id in CIRCUITS:
			if circuits.has(id): player_circuit_totals[id] = _read_player_race_totals(circuits[id])
	var sequence: Variant = cfg.get_value("player_races","committed_sequence",0)
	if _valid_race_int(sequence,0,MAX_PLAYER_RACE_SEQUENCE):
		_committed_player_race_sequence = sequence
	var history: Variant = cfg.get_value("player_races","history",[])
	if history is Array:
		var seen := {}
		var sequences := {}
		for row in history:
			if not _valid_player_race(row) or seen.has(row.id) or sequences.has(row.sequence): continue
			seen[row.id] = true
			sequences[row.sequence] = true
			player_race_history.append(_copy_player_race(row))
		player_race_history.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.sequence>b.sequence)
		if not player_race_history.is_empty():
			_committed_player_race_sequence = maxi(_committed_player_race_sequence,player_race_history[0].sequence)
			player_race_history.resize(mini(player_race_history.size(),PLAYER_RACE_HISTORY_LIMIT))
	if cfg.has_section_key("player_races","difficulties"):
		var difficulties: Variant = cfg.get_value("player_races","difficulties")
		if difficulties is Dictionary:
			for skill in range(SKILL_NAMES.size()):
				if difficulties.has(skill): player_difficulty_totals[skill] = _read_player_race_totals(difficulties[skill])
	else:
		# Saves from before these totals still know the difficulty of the races they kept.
		for row in player_race_history: _count_difficulty(row)
	_issued_player_race_sequence = _committed_player_race_sequence

static func _count_player_race(totals: Dictionary, result: Dictionary) -> void:
	totals.recorded += 1
	var finish: Variant = result.finish_position
	if finish==null:
		totals.dnf += 1
		return
	if result.get("driver_of_the_day",false):
		totals["driver_of_the_day"] = totals.get("driver_of_the_day",0)+1
	if finish==1: totals.wins += 1
	if finish<=3: totals.podiums += 1
	if totals.best_finish==0 or finish<totals.best_finish: totals.best_finish = finish

func _count_difficulty(row: Dictionary) -> void:
	if not player_difficulty_totals.has(row.difficulty): player_difficulty_totals[row.difficulty] = empty_player_race_totals()
	_count_player_race(player_difficulty_totals[row.difficulty],row)

func commit_player_race(result: Dictionary) -> void:
	if not _valid_player_race(result) or result.sequence<=_committed_player_race_sequence: return
	_committed_player_race_sequence = result.sequence
	_issued_player_race_sequence = maxi(_issued_player_race_sequence,result.sequence)
	var record := _copy_player_race(result)
	player_race_history.push_front(record)
	if player_race_history.size()>PLAYER_RACE_HISTORY_LIMIT: player_race_history.pop_back()
	if not player_circuit_totals.has(result.circuit):
		player_circuit_totals[result.circuit] = empty_player_race_totals()
	_count_player_race(player_race_totals,record)
	_count_player_race(player_circuit_totals[result.circuit],record)
	_count_difficulty(record)

# The best clean championship laps, kept for good: by circuit, then by power unit, rival skill
# and road ("hybrid/0/dry"), then "race" or "qualify" with "_you" or "_rival". Each is
# [seconds, driver number, Unix time, laps in the race]; a qualifying lap has 0 laps.
const RECORD_KINDS := ["race","qualify"]
const RECORD_UNITS := ["standard","hybrid"]

static func record_group(unit: String, difficulty: int, on_wet: bool) -> String:
	return "%s/%d/%s" % [unit,difficulty,"wet" if on_wet else "dry"]

# The record held by "you" or the fastest "rival", or [] when there is none.
func lap_record(id: String, group: String, kind: String, who: String) -> Array:
	return lap_records.get(id,{}).get(group,{}).get(kind+"_"+who,[])

# The fastest of the player's lap and the rivals', whoever drove it, and whether the player did.
# Empty until a rival's lap is known: laps recovered from an older save have none to compare with.
func track_record(id: String, group: String, kind: String) -> Dictionary:
	var you := lap_record(id,group,kind,"you")
	var rival := lap_record(id,group,kind,"rival")
	if rival.is_empty(): return {"lap":[],"own":false}
	var own: bool = not you.is_empty() and you[0]<=rival[0]
	return {"lap":you if own else rival,"own":own}

static func _valid_lap_record(value: Variant) -> bool:
	return value is Array and value.size()==4 and _valid_race_time(value[0],0.001) \
		and _valid_race_int(value[1],0,Teams.MOST-1) and _valid_race_time(value[2],1.0) \
		and _valid_race_int(value[3],0,LAP_CHOICES.max())

# Takes every driver's best dry and wet lap of one session, {circuit, power_unit, difficulty,
# laps, player, cars: [[driver number, dry seconds, wet seconds], ...]} with 0 for no lap, and
# keeps those that beat the records. Returns what the results should announce: the player's own
# new bests, and a rival's lap that is the new track best.
func commit_lap_records(kind: String, session: Variant, at: float) -> Array[Dictionary]:
	var news: Array[Dictionary] = []
	if not RECORD_KINDS.has(kind) or not session is Dictionary or not CIRCUITS.has(session.get("circuit")): return news
	if not RECORD_UNITS.has(session.get("power_unit")) or not _valid_race_int(session.get("difficulty"),0,SKILL_NAMES.size()-1): return news
	if not session.get("cars") is Array: return news
	var id: String = session.circuit
	for on_wet: bool in [false,true]:
		var group := record_group(session.power_unit,session.difficulty,on_wet)
		var before := {"you":lap_record(id,group,kind,"you"),"track":track_record(id,group,kind).lap}
		for car: Variant in session.cars:
			if not car is Array or car.size()!=3: continue
			var lap := [car[2 if on_wet else 1],car[0],at,session.get("laps")]
			if not _valid_lap_record(lap): continue
			var who := "you" if car[0]==session.get("player") else "rival"
			var held := lap_record(id,group,kind,who)
			if not held.is_empty() and held[0]<=lap[0]: continue
			if not lap_records.has(id): lap_records[id] = {}
			if not lap_records[id].has(group): lap_records[id][group] = {}
			lap_records[id][group][kind+"_"+who] = lap
		var track := track_record(id,group,kind)
		var you := lap_record(id,group,kind,"you")
		var beaten: bool = track.lap!=before.track
		if you!=before.you:
			var top: bool = beaten and track.own
			var old: Array = before.track if top and not before.track.is_empty() else before.you
			news.append({"kind":kind,"wet":on_wet,"own":true,"track":top,"lap":you,"previous":0.0 if old.is_empty() else old[0]})
		if beaten and not track.own:
			news.append({"kind":kind,"wet":on_wet,"own":false,"track":true,"lap":track.lap,"previous":0.0 if before.track.is_empty() else before.track[0]})
	return news

func _load_lap_records(cfg: ConfigFile) -> void:
	if not cfg.has_section_key("lap_records","best"):
		_recover_from_history()
		return
	var saved: Variant = cfg.get_value("lap_records","best")
	if not saved is Dictionary: return
	for id: String in CIRCUITS:
		if not saved.get(id) is Dictionary: continue
		for unit: String in RECORD_UNITS:
			for skill in range(SKILL_NAMES.size()):
				for on_wet: bool in [false,true]:
					var group := record_group(unit,skill,on_wet)
					var laps: Variant = saved[id].get(group)
					if not laps is Dictionary: continue
					var kept := {}
					for kind: String in RECORD_KINDS:
						for who: String in ["you","rival"]:
							var key := kind+"_"+who
							if _valid_lap_record(laps.get(key)): kept[key] = laps[key].duplicate()
					if kept.is_empty(): continue
					if not lap_records.has(id): lap_records[id] = {}
					lap_records[id][group] = kept

# The first load after lap records were added: takes the player's from the championship races
# still in the history, and gives the latest season's matching rounds their difficulty. Those
# races kept no water per lap. A race that was wet at both ends was wet throughout, as rain
# starts or stops at most once; the best lap of any other counts as dry.
func _recover_from_history() -> void:
	var season := []
	for rounds: Array in championship_history:
		if not rounds.is_empty(): season = rounds
	for race in player_race_history:
		if race.mode!="championship": continue
		var best_lap := 0.0
		for i in range(race.completed_laps):
			if race.lap_valid[i] and (best_lap<=0 or race.lap_times[i]<best_lap): best_lap = race.lap_times[i]
		var on_wet: bool = race.wet_start and race.wet_end
		commit_lap_records("race",{"circuit":race.circuit,"power_unit":race.power_unit,"difficulty":race.difficulty,
			"laps":race.scheduled_laps,"player":race.team,
			"cars":[[race.team,0.0 if on_wet else best_lap,best_lap if on_wet else 0.0]]},race.timestamp)
		var finish: int = 0 if race.finish_position==null else race.finish_position
		for round: Dictionary in season:
			if round.round==race.round and round.team==race.team and round.start==race.grid_position \
				and round.finish==finish and round.stops==race.pit_stops and not round.has("difficulty"): round["difficulty"] = race.difficulty

# Every save owns its containers. Deep duplication also detaches packed arrays nested in
# them. For a packed array stored directly in the config, duplicate its handle explicitly.
static func _set_snapshot_value(cfg: ConfigFile, section: String, key: String, value: Variant) -> void:
	var type := typeof(value)
	if type==TYPE_ARRAY or type==TYPE_DICTIONARY:
		value = value.duplicate(true)
	elif type>=TYPE_PACKED_BYTE_ARRAY and type<=TYPE_PACKED_VECTOR4_ARRAY:
		value = value.duplicate()
	cfg.set_value(section,key,value)

# Saved pedal calibrations that make sense: each reading 0 to 1 and each full reading at least
# MIN_PEDAL_TRAVEL past its rest. Others are dropped, and the trigger is then measured afresh.
const MIN_PEDAL_TRAVEL := 0.3
static func checked_calibration(value: Variant) -> Dictionary:
	var kept := {}
	if not value is Dictionary: return kept
	for id: Variant in value:
		var readings: Variant = value[id]
		if not id is String or id=="" or not readings is Dictionary: continue
		var good := true
		for action in ["gas","brake"]:
			var low: Variant = readings.get(action+"_rest")
			var high: Variant = readings.get(action+"_full")
			if not (low is float and high is float and low>=0.0 and high<=1.0 and high-low>=MIN_PEDAL_TRAVEL): good = false
		if good: kept[id] = {"gas_rest":readings.gas_rest,"gas_full":readings.gas_full,"brake_rest":readings.brake_rest,"brake_full":readings.brake_full}
	return kept

func _build_driver_config() -> ConfigFile:
	var cfg := ConfigFile.new()
	for group in ["settings","keys","pads"]:
		var values := options
		if group=="keys": values = keys
		if group=="pads": values = pads
		for key in values:
			_set_snapshot_value(cfg,group,key,values[key])
	_set_snapshot_value(cfg,"settings","circuit",circuit)
	_set_snapshot_value(cfg,"calibration","pedals",pedal_calibration)
	_set_snapshot_value(cfg,"championship","history",championship_history)
	_set_snapshot_value(cfg,"championship","running_details",running_details)
	_set_snapshot_value(cfg,"championship","round",season_round)
	_set_snapshot_value(cfg,"championship","circuits",season_order)
	_set_snapshot_value(cfg,"championship","teams",season_teams)
	_set_snapshot_value(cfg,"championship","points",season_points)
	_set_snapshot_value(cfg,"championship","places",season_places)
	_set_snapshot_value(cfg,"championship","last_order",season_last_order)
	_set_snapshot_value(cfg,"championship","running_round",running_round)
	_set_snapshot_value(cfg,"championship","running_order",running_order)
	_set_snapshot_value(cfg,"championship","running_finished",running_finished)
	_set_snapshot_value(cfg,"championship","running_out",running_out)
	_set_snapshot_value(cfg,"championship","round_weather",round_weather)
	_set_snapshot_value(cfg,"championship","last_season",last_season)
	_set_snapshot_value(cfg,"championship","pit_order",pit_order)
	_set_snapshot_value(cfg,"driver","name",driver_name)
	_set_snapshot_value(cfg,"driver","spoken",spoken_name)
	_set_snapshot_value(cfg,"player_races","history",player_race_history)
	_set_snapshot_value(cfg,"player_races","totals",player_race_totals)
	_set_snapshot_value(cfg,"player_races","circuits",player_circuit_totals)
	_set_snapshot_value(cfg,"player_races","difficulties",player_difficulty_totals)
	_set_snapshot_value(cfg,"player_races","committed_sequence",_committed_player_race_sequence)
	_set_snapshot_value(cfg,"lap_records","best",lap_records)
	for course: String in CIRCUITS:
		if course=="mexico": _set_snapshot_value(cfg,course,"start_line",MEXICO_LINE)
		_set_snapshot_value(cfg,course,"best",best_laps.get(course,0.0))
		_set_snapshot_value(cfg,course,"last_race",race_results.get(course,""))
		if best_laps.has(course+HYBRID_RECORDS): _set_snapshot_value(cfg,course,"best_2026",best_laps[course+HYBRID_RECORDS])
		if best_traces.has(course): _set_snapshot_value(cfg,course,"trace",best_traces[course])
		if best_traces.has(course+HYBRID_RECORDS): _set_snapshot_value(cfg,course,"trace_2026",best_traces[course+HYBRID_RECORDS])
		if _telemetry_laps.has(course): _set_snapshot_value(cfg,course,"telemetry_lap",_telemetry_laps[course])
		if _telemetry_laps.has(course+HYBRID_RECORDS): _set_snapshot_value(cfg,course,"telemetry_lap_2026",_telemetry_laps[course+HYBRID_RECORDS])
		if school_best.has(course): _set_snapshot_value(cfg,course,"school",school_best[course])
		if setups.has(course): _set_snapshot_value(cfg,course,"setup",setups[course])
	return cfg

const DRIVER_HEADER := "; Formula Racer driver profile\n"
const DRIVER_FOOTER := "; End of driver profile\n"

static func _read_bytes(path: String) -> PackedByteArray:
	if not FileAccess.file_exists(path): return PackedByteArray()
	return FileAccess.get_file_as_bytes(path)

static func _parse_driver(bytes: PackedByteArray) -> ConfigFile:
	if bytes.is_empty(): return null
	var contents := bytes.get_string_from_utf8()
	if contents.begins_with(DRIVER_HEADER) and not contents.ends_with(DRIVER_FOOTER):
		return null
	var cfg := ConfigFile.new()
	return cfg if cfg.parse(contents)==OK and not cfg.get_sections().is_empty() else null

static func _parse_telemetry(bytes: PackedByteArray) -> Variant:
	# FileAccess.store_var() prefixes the serialized Variant with its byte length.
	if bytes.size()<8 or bytes.decode_u32(0)!=bytes.size()-4: return null
	var data: Variant = bytes_to_var(bytes.slice(4))
	return data if data is Dictionary else null

static func _write_stage(path: String, bytes: PackedByteArray) -> bool:
	var out := FileAccess.open(path,FileAccess.WRITE)
	if out==null: return false
	var stored := out.store_buffer(bytes)
	out.flush()
	out.close()
	return stored and _read_bytes(path)==bytes

func _write_save(request: Dictionary) -> bool:
	var bytes: PackedByteArray
	var parse: Callable
	if request.kind=="driver":
		var snapshot: ConfigFile = request.payload
		bytes = (DRIVER_HEADER+snapshot.encode_to_text()+DRIVER_FOOTER).to_utf8_buffer()
		parse = _parse_driver
	else:
		var requires: Dictionary = request.requires
		if not requires.is_empty():
			# Keep the previous lap available if the profile half of this save failed.
			var cfg := _parse_driver(_read_bytes(requires.path))
			if cfg==null or cfg.get_value(requires.circuit,requires.key,"")!=requires.lap: return false
		var payload := var_to_bytes(request.payload)
		bytes.resize(4)
		bytes.encode_u32(0,payload.size())
		bytes.append_array(payload)
		parse = _parse_telemetry
	var path: String = request.path
	var stage := path+".new"
	if parse.call(bytes)==null or not _write_stage(stage,bytes): return false
	if FileAccess.file_exists(path):
		var current := FileAccess.open(path,FileAccess.READ)
		if current==null: return false
		var size := current.get_length()
		var previous := current.get_buffer(size)
		current.close()
		if previous.size()!=size: return false
		# Godot can remove an existing destination before renaming it on Windows.
		# Only replace the backup while the verified primary is still in place.
		if parse.call(previous)!=null:
			var backup := path+".bak"
			if not _write_stage(backup+".new",previous): return false
			if DirAccess.rename_absolute(backup+".new",backup)!=OK: return false
	# If the primary was invalid, leave any previously verified backup intact.
	return DirAccess.rename_absolute(stage,path)==OK

func save_driver() -> void:
	if not persist: return
	flush_io()
	var request := _save_request("driver",file,_build_driver_config())
	_finish_save(request,_write_save(request))

func save_driver_async() -> int:
	if not persist: return 0
	return _enqueue_save("driver",file,_build_driver_config())

func allowed(group: String, code: int) -> bool:
	if group=="keys":
		return code>0 and code<KEY_UNKNOWN and code not in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]
	return (code>=0 and code<JOY_BUTTON_MAX and code not in [JOY_BUTTON_START,JOY_BUTTON_BACK]) or (code>=100 and code<100+2*JOY_AXIS_MAX)

func bind_controls() -> void:
	_binding_cache.clear()
	for action: String in KEYS:
		var key_name := "key_"+action
		var pad_name := "pad_"+action
		for name_key in [key_name,pad_name]:
			if not InputMap.has_action(name_key):
				InputMap.add_action(name_key)
			InputMap.action_erase_events(name_key)
			var dead_zone := PEDAL_DEAD_ZONE if action in ["gas","brake"] else 0.12
			if action in ["left","right"]: dead_zone = float(options.dead_zone)
			InputMap.action_set_deadzone(name_key,dead_zone)
		add_key(key_name,keys[action])
		if ARROWS.has(action):
			add_key(key_name,ARROWS[action])
		var code := int(pads[action])
		if code>=100:
			var axis := InputEventJoypadMotion.new()
			axis.device = -1
			axis.axis = (code-100)/2
			axis.axis_value = 1.0 if code%2 else -1.0
			InputMap.action_add_event(pad_name,axis)
		else:
			var button := InputEventJoypadButton.new()
			button.device = -1
			button.button_index = code
			InputMap.action_add_event(pad_name,button)

func add_key(action: String, code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	InputMap.action_add_event(action,event)

func binding_name(group: String, action: String) -> String:
	var cache_key := group+":"+action
	if _binding_cache.has(cache_key): return _binding_cache[cache_key]
	var result: String
	if group=="keys":
		# Without a display (the tests) the key is named by its position on a US layout.
		if DisplayServer.get_name()=="headless": result = OS.get_keycode_string(keys[action])
		else: result = OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(keys[action]))
	else:
		var code := int(pads[action])
		if PAD_NAMES.has(code):
			result = PAD_NAMES[code]
		elif code>=100:
			result = "Axis %d %s" % [(code-100)/2,"+" if code%2 else "−"]
		else:
			result = "Button %d" % code
	_binding_cache[cache_key] = result
	return result

# Lap times rise from zero at every 10 m; anything else is ignored.
static func valid_trace(trace: PackedFloat32Array) -> bool:
	if trace.size()<20 or trace[0]!=0.0: return false
	for i in range(1,trace.size()):
		if not is_finite(trace[i]) or trace[i]<trace[i-1]: return false
	return true

# Printable characters only, no surrounding spaces, at most length characters.
static func clean_name(value: String, length := NAME_LENGTH) -> String:
	var kept := ""
	for character in value:
		if character.unicode_at(0)>=32 and character.unicode_at(0)!=127: kept += character
	return kept.strip_edges().left(length)

func shown_name() -> String:
	return driver_name if driver_name!="" else "You"

# Best driving-school times on the selected circuit; 0 means not yet completed.
func school_times() -> Array:
	return school_best.get(circuit,[0.0,0.0,0.0])

static func clock_time(seconds: float) -> String:
	if seconds<=0:
		return "—"
	var ms := roundi(seconds*1000)
	return "%d:%02d.%03d" % [ms/60000,(ms/1000)%60,ms%1000]

static func new_places(count: int = Teams.FIELDS[0]) -> Array:
	var rows := []
	for i in range(count):
		var row := range(count)
		row.fill(0)
		rows.append(row)
	return rows

# The teams in pit box order for a field of these teams: the latest finished championship's
# standings, then any team it did not have, in the order given. Without a finished
# championship, or with standings false, the boxes follow the order given.
func box_teams(teams: Array, standings := true) -> Array:
	var order := pit_order.duplicate() if standings else []
	for team in teams:
		if not order.has(team): order.append(team)
	for team in range(Teams.NAMES.size()):
		if not order.has(team): order.append(team)
	return order

# Draws the next championship's circuits: each once, in a random order that does not open at
# the circuit given, where the last championship ended.
func draw_season_order(last_circuit := "", rng: RandomNumberGenerator = null) -> void:
	if rng==null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	season_order = SEASON.duplicate()
	for i in range(season_order.size()-1,0,-1):
		var other := rng.randi_range(0,i)
		var id: String = season_order[i]
		season_order[i] = season_order[other]
		season_order[other] = id
	if season_order[0]==last_circuit:
		var other := rng.randi_range(1,season_order.size()-1)
		season_order[0] = season_order[other]
		season_order[other] = last_circuit

# The order for a profile that has none saved. Loading does not save, so the seed is the same
# on every launch: the calendar stays as shown until the next save keeps it.
func _draw_unsaved_order() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [OS.get_unique_id(),championship_history.size()])
	var last_circuit := ""
	if not championship_history.is_empty() and not championship_history[-1].is_empty():
		last_circuit = championship_history[-1][-1].circuit
	draw_season_order(last_circuit,rng)

static func _valid_season_order(value: Variant) -> bool:
	if not value is Array or value.is_empty(): return false
	var seen := {}
	for id: Variant in value:
		if not id is String or not SEASON.has(id) or seen.has(id): return false
		seen[id] = true
	return true

# Starts a new championship: no points and no finishes.
func reset_season() -> void:
	if championship_history.is_empty() or not championship_history[-1].is_empty(): championship_history.append([])
	running_details.clear()
	season_round = 1
	season_teams = Teams.entrants(options.team,options.grid_size)
	season_points = range(season_teams.size())
	season_points.fill(0)
	season_places = new_places(season_teams.size())
	season_last_order = range(season_teams.size())
	running_round = 0
	round_weather = {}

# The season in progress is still being scored, so only finished and replaced seasons can go.
func can_delete_season(index: int) -> bool:
	return index>=0 and index<championship_history.size() and (season_round==0 or index<championship_history.size()-1)

# Removes one season from the history and saves. Career totals, race history and lap records
# are kept apart from it and stay.
func delete_season(index: int) -> bool:
	if not can_delete_season(index): return false
	# The last championship's final standings belong to the season being removed.
	if season_round==0 and index==championship_history.size()-1:
		season_points.fill(0)
		season_places = new_places(season_points.size())
		season_last_order = range(season_points.size())
		last_season = ""
	championship_history.remove_at(index)
	save_driver()
	return true

# The championship in progress was started with another field size or team than the options
# now hold; it keeps its own, so continuing it offers a new one with the options instead.
func season_differs() -> bool:
	return season_round>0 and (season_teams.size()!=int(options.grid_size) or int(season_teams[0])!=int(options.team))

# Drivers by championship position: points, then most wins, most second places and so on,
# then the order they finished the latest round.
func standings() -> Array[int]:
	return rank_drivers(season_points,season_places,season_last_order)

static func rank_drivers(points: Array, places: Array, order: Array) -> Array[int]:
	var table: Array[int] = []
	table.assign(range(points.size()))
	table.sort_custom(func(x: int,y: int) -> bool:
		if points[x]!=points[y]: return points[x]>points[y]
		for place in range(points.size()):
			if places[x][place]!=places[y][place]: return places[x][place]>places[y][place]
		return order.find(x)<order.find(y)
	)
	return table

static func add_round_points(points: Array, places: Array, order: Array, out: Array) -> void:
	var awards := points_table(points.size())
	for place in range(order.size()):
		var i: int = order[place]
		if out.has(i): continue
		if place<awards.size(): points[i] += awards[place]
		places[i][place] += 1

# Points for a finishing place, counted from 0, in a championship of this many cars.
static func points_table(cars: int) -> Array:
	return FULL_FIELD_POINTS if cars>Teams.NAMES.size() else POINTS

# Whether the season has a constructors' championship: only a field with both cars of every team.
func has_team_championship() -> bool:
	return season_teams.size()>Teams.NAMES.size()

# The season's teams in championship order as [team, points, wins, podiums].
func team_standings() -> Array:
	return rank_teams(season_teams,season_points,season_places,season_last_order)

# The season's drivers in championship order as [driver number, points, wins, podiums].
func driver_standings() -> Array:
	var ids := Teams.driver_ids(season_teams)
	return standings().map(func(i: int) -> Array:
		return [ids[i],int(season_points[i]),int(season_places[i][0]),_podiums(season_places[i])])

# Teams ranked by both cars' points together, then their wins, second places and so on, then the
# car that finished the latest round (order) higher.
static func rank_teams(teams: Array, points: Array, places: Array, order: Array) -> Array:
	var table := _team_totals(teams,points,places,order)
	table.sort_custom(_ahead)
	return table.map(func(row: Dictionary) -> Array: return [row.team,row.points,row.places[0],_podiums(row.places)])

static func _podiums(places: Array) -> int:
	var count := 0
	for place in range(mini(3,places.size())): count += int(places[place])
	return count

# Each team's points and places from its cars together; last is its place in the latest round.
static func _team_totals(teams: Array, points: Array, places: Array, order: Array) -> Array:
	var totals := {}
	for i: int in order:
		var team: int = teams[i]
		if not totals.has(team):
			var none := []
			none.resize(teams.size())
			none.fill(0)
			totals[team] = {"team":team,"points":0,"places":none,"last":totals.size()}
		totals[team].points += int(points[i])
		for place in range(teams.size()): totals[team].places[place] += int(places[i][place])
	return totals.values()

# Whether x is ahead of y in a championship: points, then wins, second places and so on, then
# the latest round.
static func _ahead(x: Dictionary, y: Dictionary) -> bool:
	if x.points!=y.points: return x.points>y.points
	for place in range(x.places.size()):
		if x.places[place]!=y.places[place]: return x.places[place]>y.places[place]
	return x.last<y.last

# Rounds of the season not scored yet.
func rounds_left() -> int:
	return SEASON.size()-season_round+1 if season_round>0 else 0

# The player's chances in the drivers' and the constructors' championship; see title_outlook.
func driver_outlook() -> Dictionary:
	return title_outlook(_driver_entries(),0,points_table(season_points.size()).slice(0,1),rounds_left())

func _driver_entries() -> Array:
	var entries := []
	for i in range(season_points.size()):
		entries.append({"points":int(season_points[i]),"places":season_places[i],"last":season_last_order.find(i)})
	return entries

# Who has won each title already with this many rounds left: the driver number and the team, -1
# while a title is open. teams stays -1 without a constructors' championship.
func titles_won(left: int) -> Dictionary:
	var awards := points_table(season_points.size())
	var driver := _title_winner(_driver_entries(),awards.slice(0,1),left)
	var result := {"drivers":Teams.driver_ids(season_teams)[driver] if driver>=0 else -1,"teams":-1}
	if has_team_championship():
		var entries := _team_totals(season_teams,season_points,season_places,season_last_order)
		var team := _title_winner(entries,awards.slice(0,2),left)
		if team>=0: result.teams = entries[team].team
	return result

# The entry no other can pass any more, or -1.
static func _title_winner(entries: Array, awards: Array, left: int) -> int:
	var leader := 0
	for i in range(1,entries.size()): if _ahead(entries[i],entries[leader]): leader = i
	var rivals := entries.duplicate()
	rivals.remove_at(leader)
	return leader if _settled(entries[leader],rivals,awards,left) else -1

func team_outlook() -> Dictionary:
	var entries := _team_totals(season_teams,season_points,season_places,season_last_order)
	var own := 0
	while entries[own].team!=season_teams[0]: own += 1
	return title_outlook(entries,own,points_table(season_points.size()).slice(0,2),rounds_left())

# What entries[own] can still reach with this many rounds left, when the best round brings the
# awards of the first places, one for each car. A retired car scores nothing, so at the extremes one
# side takes every best round and the other none. won: no rival can pass any more. rank: the best
# place still possible. rounds: the fewest further rounds that can settle the title, 0 when it
# is won already or out of reach.
static func title_outlook(entries: Array, own: int, awards: Array, left: int) -> Dictionary:
	var rivals := entries.duplicate()
	var player: Dictionary = rivals.pop_at(own)
	var rank := 1
	var best := _after_best_rounds(player,awards,left,-10)
	for rival: Dictionary in rivals: if _ahead(rival,best): rank += 1
	var result := {"won":_settled(player,rivals,awards,left),"rank":rank,"rounds":0}
	if result.won or rank>1: return result
	for count in range(1,left+1):
		if _settled(_after_best_rounds(player,awards,count,-10),rivals,awards,left-count):
			result.rounds = count
			break
	return result

# Whether the player stays ahead of every rival that takes all the rounds left.
static func _settled(player: Dictionary, rivals: Array, awards: Array, left: int) -> bool:
	return rivals.all(func(rival: Dictionary) -> bool: return not _ahead(_after_best_rounds(rival,awards,left,-20),player))

# An entry after this many best rounds. last then holds latest, lower for whoever wins later.
static func _after_best_rounds(entry: Dictionary, awards: Array, count: int, latest: int) -> Dictionary:
	if count==0: return entry
	var result := {"points":entry.points,"places":entry.places.duplicate(),"last":latest}
	for place in range(awards.size()):
		result.points += int(awards[place])*count
		result.places[place] += count
	return result

# Whether a saved round's standings are rows of [team or driver number, points, wins, podiums],
# each number once and below limit.
static func valid_standings(rows: Variant, limit: int) -> bool:
	if not rows is Array or rows.is_empty() or rows.size()>limit: return false
	var seen := {}
	for row: Variant in rows:
		if not row is Array or row.size()!=4 or not row.all(func(value: Variant) -> bool: return value is int and value>=0): return false
		if row[0]>=limit or seen.has(row[0]): return false
		seen[row[0]] = true
	return true
