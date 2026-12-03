extends RefCounted

const FILE := "user://driver.cfg"
const DEFAULTS := {"sensitivity":1.0,"dead_zone":0.12,"engine":0.8,"effects":0.8,"detail":1,"fullscreen":false,"steering_aid":true,"traction_aid":true,"abs":true,"stability_aid":true,"rival_skill":1,"laps":3,"qualifying":false,"vibration":true,"camera":0,"weather":0,"racing_line":2,"camera_shake":true,"name_tags":true,"music":0.4,"paint":0}
const KEYS := {"gas":KEY_W,"brake":KEY_S,"left":KEY_A,"right":KEY_D,"restart":KEY_R,"recover":KEY_F,"camera":KEY_C}
# Axes are encoded above the controller button range, with direction in the low binary digit.
const PADS := {"gas":111,"brake":109,"left":100,"right":101,"restart":JOY_BUTTON_X,"recover":JOY_BUTTON_Y,"camera":JOY_BUTTON_RIGHT_SHOULDER}
const TITLES := {"gas":"Accelerate","brake":"Brake","left":"Steer left","right":"Steer right","restart":"Restart","recover":"Return to track","camera":"Change camera"}
const ARROWS := {"gas":KEY_UP,"brake":KEY_DOWN,"left":KEY_LEFT,"right":KEY_RIGHT}
const SKILL_NAMES := ["Easy","Medium","Hard","Expert"]
const LAP_CHOICES := [1,2,3,5,8]
const WEATHER_NAMES := ["Dry","Rain","Random"]
const LINE_NAMES := ["Off","Braking","Full"]
# Player car colours, each unlike the five rival cars.
const PAINTS := ["#e86643","#d63a3a","#3fa34d","#e46fae","#8a4fc7","#2b2f36","#b5d334","#5ab8e8"]
const PAINT_NAMES := ["Orange","Red","Green","Pink","Purple","Black","Lime","Sky blue"]
const NAME_LENGTH := 12
# Championship rounds in order, and points by finishing place.
const SEASON := ["cima","monza","spa","suzuka","imola","interlagos","silverstone"]
const POINTS := [10,7,5,3,2,1]
var options := DEFAULTS.duplicate()
var keys := KEYS.duplicate()
var pads := PADS.duplicate()
const CIRCUITS := {"cima":"Cima Circuit","monza":"Monza","spa":"Spa-Francorchamps","suzuka":"Suzuka","imola":"Imola","interlagos":"Interlagos","silverstone":"Silverstone"}
var circuit := "cima"
var best_laps := {}
var race_results := {}
var best: float:
	get: return best_laps.get(circuit,0.0)
	set(value): best_laps[circuit] = value
var last_race: String:
	get: return race_results.get(circuit,"")
	set(value): race_results[circuit] = value
var save_error := false
# The championship in progress: the next round to race (0 means none) and each driver's points.
var season_round := 0
var season_points := [0,0,0,0,0,0]
var last_season := ""
# The player's name in results; empty shows "You".
var driver_name := ""
# Per circuit: lap time at every 10 m of the personal-best lap, and best driving-school times.
var best_traces := {}
var school_best := {}
# Where the profile is kept; tests that check saving point it at a file of their own.
var file := FILE
# Tests turn this off so they never overwrite the player's saved settings and records.
var persist := true

func load_driver() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(file)!=OK:
		cfg = ConfigFile.new()
		if cfg.load(file+".bak")!=OK:
			return
	for key in DEFAULTS:
		var value: Variant = cfg.get_value("settings",key,DEFAULTS[key])
		if typeof(value)!=typeof(DEFAULTS[key]) or (value is float and not is_finite(value)):
			continue
		match key:
			"sensitivity": options[key] = clampf(value,0.5,1.5)
			"dead_zone": options[key] = clampf(value,0.05,0.30)
			"engine","effects": options[key] = clampf(value,0,1)
			"detail": options[key] = clampi(value,0,1)
			"rival_skill": options[key] = clampi(value,0,SKILL_NAMES.size()-1)
			"laps": if LAP_CHOICES.has(value): options[key] = value
			"camera": options[key] = clampi(value,0,1)
			"weather": options[key] = clampi(value,0,WEATHER_NAMES.size()-1)
			"racing_line": options[key] = clampi(value,0,LINE_NAMES.size()-1)
			"paint": options[key] = clampi(value,0,PAINTS.size()-1)
			"music": options[key] = clampf(value,0,1)
			"fullscreen","steering_aid","traction_aid","abs","stability_aid","qualifying","vibration","camera_shake","name_tags": options[key] = value
	for group in ["keys","pads"]:
		var defaults: Dictionary = KEYS if group=="keys" else PADS
		var loaded := {}
		for action in defaults:
			var value: Variant = cfg.get_value(group,action,defaults[action])
			if typeof(value)!=TYPE_INT or not allowed(group,value) or loaded.values().has(value):
				loaded.clear()
				break
			loaded[action] = value
		if loaded.size()==defaults.size():
			if group=="keys": keys = loaded
			else: pads = loaded
	var selected: Variant = cfg.get_value("settings","circuit","cima")
	if selected is String and CIRCUITS.has(selected):
		circuit = selected
	var round: Variant = cfg.get_value("championship","round",0)
	var points: Variant = cfg.get_value("championship","points",[])
	if round is int and round>=1 and round<=SEASON.size() and points is Array and points.size()==6 and points.all(func(value: Variant) -> bool: return value is int and value>=0):
		season_round = round
		season_points = points.duplicate()
	var saved_name: Variant = cfg.get_value("driver","name","")
	if saved_name is String: driver_name = clean_name(saved_name)
	var season_text: Variant = cfg.get_value("championship","last_season","")
	if season_text is String:
		last_season = season_text.left(90)
	for course: String in CIRCUITS:
		var record: Variant = cfg.get_value(course,"best",0.0)
		if (typeof(record)==TYPE_FLOAT or typeof(record)==TYPE_INT) and is_finite(float(record)) and float(record)>0:
			best_laps[course] = float(record)
		var last: Variant = cfg.get_value(course,"last_race","")
		if last is String:
			race_results[course] = last.left(90)
		var trace: Variant = cfg.get_value(course,"trace",PackedFloat32Array())
		if trace is PackedFloat32Array and valid_trace(trace):
			best_traces[course] = trace
		var school: Variant = cfg.get_value(course,"school",[])
		if school is Array and school.size()==3 and school.all(func(value: Variant) -> bool: return (value is float or value is int) and is_finite(float(value)) and float(value)>=0):
			school_best[course] = [float(school[0]),float(school[1]),float(school[2])]

func save_driver() -> void:
	if not persist: return
	var cfg := ConfigFile.new()
	for group in ["settings","keys","pads"]:
		var values := options
		if group=="keys": values = keys
		if group=="pads": values = pads
		for key in values:
			cfg.set_value(group,key,values[key])
	cfg.set_value("settings","circuit",circuit)
	cfg.set_value("championship","round",season_round)
	cfg.set_value("championship","points",season_points)
	cfg.set_value("championship","last_season",last_season)
	cfg.set_value("driver","name",driver_name)
	for course: String in CIRCUITS:
		cfg.set_value(course,"best",best_laps.get(course,0.0))
		cfg.set_value(course,"last_race",race_results.get(course,""))
		if best_traces.has(course): cfg.set_value(course,"trace",best_traces[course])
		if school_best.has(course): cfg.set_value(course,"school",school_best[course])
	save_error = true
	if cfg.save(file+".new")!=OK:
		return
	var path := ProjectSettings.globalize_path(file)
	if FileAccess.file_exists(file):
		var old := ConfigFile.new()
		if old.load(file)==OK:
			if DirAccess.copy_absolute(path,path+".bak")!=OK:
				return
		if DirAccess.remove_absolute(path)!=OK:
			return
	save_error = DirAccess.rename_absolute(path+".new",path)!=OK

func allowed(group: String, code: int) -> bool:
	if group=="keys":
		return code>0 and code<KEY_UNKNOWN and code not in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]
	return (code>=0 and code<JOY_BUTTON_MAX and code not in [JOY_BUTTON_START,JOY_BUTTON_BACK]) or (code>=100 and code<100+2*JOY_AXIS_MAX)

func bind_controls() -> void:
	for action: String in KEYS:
		var key_name := "key_"+action
		var pad_name := "pad_"+action
		for name_key in [key_name,pad_name]:
			if not InputMap.has_action(name_key):
				InputMap.add_action(name_key)
			InputMap.action_erase_events(name_key)
			InputMap.action_set_deadzone(name_key,float(options.dead_zone))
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
	if group=="keys":
		return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(keys[action]))
	var code := int(pads[action])
	var names := {JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",JOY_BUTTON_LEFT_SHOULDER:"Left bumper",JOY_BUTTON_RIGHT_SHOULDER:"Right bumper",100:"Left stick ←",101:"Left stick →",109:"Left trigger",111:"Right trigger"}
	if names.has(code):
		return names[code]
	if code>=100:
		return "Axis %d %s" % [(code-100)/2,"+" if code%2 else "−"]
	return "Button %d" % code

# Lap times rise from zero at every 10 m; anything else is ignored.
static func valid_trace(trace: PackedFloat32Array) -> bool:
	if trace.size()<20 or trace[0]!=0.0: return false
	for i in range(1,trace.size()):
		if not is_finite(trace[i]) or trace[i]<trace[i-1]: return false
	return true

# Printable characters only, no surrounding spaces, at most NAME_LENGTH characters.
static func clean_name(value: String) -> String:
	var kept := ""
	for character in value:
		if character.unicode_at(0)>=32 and character.unicode_at(0)!=127: kept += character
	return kept.strip_edges().left(NAME_LENGTH)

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
