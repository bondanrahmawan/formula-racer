extends RefCounted

const FILE := "user://driver.cfg"
const DEFAULTS := {"sensitivity":1.0,"dead_zone":0.12,"engine":0.8,"effects":0.8,"detail":1,"fullscreen":false}
const KEYS := {"gas":KEY_W,"brake":KEY_S,"left":KEY_A,"right":KEY_D,"restart":KEY_R,"recover":KEY_F}
# Axes are encoded above the controller button range, with direction in the low binary digit.
const PADS := {"gas":111,"brake":109,"left":100,"right":101,"restart":JOY_BUTTON_X,"recover":JOY_BUTTON_Y}
const TITLES := {"gas":"Accelerate","brake":"Brake","left":"Steer left","right":"Steer right","restart":"Restart","recover":"Return to track"}
const ARROWS := {"gas":KEY_UP,"brake":KEY_DOWN,"left":KEY_LEFT,"right":KEY_RIGHT}
var options := DEFAULTS.duplicate()
var keys := KEYS.duplicate()
var pads := PADS.duplicate()
var best := 0.0
var last_race := ""
var save_error := false

func load_driver() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE)!=OK:
		cfg = ConfigFile.new()
		if cfg.load(FILE+".bak")!=OK:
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
			"fullscreen": options[key] = value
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
	var record: Variant = cfg.get_value("cima","best",0.0)
	if (typeof(record)==TYPE_FLOAT or typeof(record)==TYPE_INT) and is_finite(float(record)) and float(record)>0:
		best = float(record)
	var last: Variant = cfg.get_value("cima","last_race","")
	if last is String:
		last_race = last.left(90)

func save_driver() -> void:
	var cfg := ConfigFile.new()
	for group in ["settings","keys","pads"]:
		var values := options
		if group=="keys": values = keys
		if group=="pads": values = pads
		for key in values:
			cfg.set_value(group,key,values[key])
	cfg.set_value("cima","best",best)
	cfg.set_value("cima","last_race",last_race)
	save_error = true
	if cfg.save(FILE+".new")!=OK:
		return
	var path := ProjectSettings.globalize_path(FILE)
	if FileAccess.file_exists(FILE):
		var old := ConfigFile.new()
		if old.load(FILE)==OK:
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
	var names := {JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",100:"Left stick ←",101:"Left stick →",109:"Left trigger",111:"Right trigger"}
	if names.has(code):
		return names[code]
	if code>=100:
		return "Axis %d %s" % [(code-100)/2,"+" if code%2 else "−"]
	return "Button %d" % code

static func clock_time(seconds: float) -> String:
	if seconds<=0:
		return "—"
	var ms := roundi(seconds*1000)
	return "%d:%02d.%03d" % [ms/60000,(ms/1000)%60,ms%1000]
