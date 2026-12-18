extends RefCounted

# The throttle and brake as the controller gives them, measured from where each trigger rests to
# where it reaches pressed fully. A worn trigger can rest well above zero (one here read 9%, then 25
# to 34% an hour later), which held the brake on, kept the active aero shut and stopped the
# hybrid's MGU-K from deploying, also when driving on the keyboard, since the car takes the higher
# of the two.
#
# A controller calibrated on the Calibrate pedals page (race_menu.gd) starts from its saved rest and
# full readings, kept per controller model in the profile (driver_profile.gd pedal_calibration). An
# uncalibrated one takes where the trigger sits over its first SETTLE seconds as its rest (a reading
# taken before the engine first polls the controller is 0). Either way the rest follows the trigger:
# it drops to the lowest reading, smoothed over SMOOTH seconds, and it rises when the pedal holds
# steady for LEARN seconds while the other pedal is pressed past half and the car is moving, which a
# driver does not do on purpose. A press past the full reading extends the range. Above its rest a
# pedal ignores Profile.PEDAL_DEAD_ZONE of its travel.
const Profile := preload("res://src/data/driver_profile.gd")
const ACTIONS := ["gas","brake"]
const SETTLE := 0.2
const SMOOTH := 0.25
const LEARN := 1.0
const REST_MOST := 0.6
# A trigger resting past this much of its travel is reported as worn on the Controls page.
const WORN_REST := 0.10

var profile: Profile
# The controller in use (Godot's id for its model), or "" with none connected.
var guid := ""
# Tests stand in a controller with this id, since a headless run has none.
var test_guid := ""
var rest := {"gas":0.0,"brake":0.0}
var full := {"gas":1.0,"brake":1.0}
# Whether the pedal's rest has been read, from the calibration or the trigger.
var known := {"gas":false,"brake":false}
var smooth := {"gas":0.0,"brake":0.0}
var steady := {"gas":0.0,"brake":0.0}
# Whether the rest and full readings started from a saved calibration.
var calibrated := false
# Seconds the controller in use has been watched.
var watched := 0.0

func controller() -> String:
	if test_guid!="": return test_guid
	var pads := Input.get_connected_joypads()
	return Input.get_joy_guid(pads[0]) if not pads.is_empty() else ""

# The controller binding's reading, before any measuring: 0 to 1.
func raw(action: String) -> float:
	return Input.get_action_raw_strength("pad_"+action)

# Starts measuring a controller: from its saved calibration, or afresh.
func use_controller(id: String) -> void:
	guid = id
	watched = 0.0
	var saved: Variant = profile.pedal_calibration.get(id) if profile!=null and id!="" else null
	calibrated = saved is Dictionary
	for action in ACTIONS:
		rest[action] = float(saved[action+"_rest"]) if calibrated else 0.0
		full[action] = float(saved[action+"_full"]) if calibrated else 1.0
		known[action] = calibrated
		smooth[action] = rest[action]
		steady[action] = 0.0

# The pedal as the car takes it, 0 to 1.
func value(action: String) -> float:
	var start: float = rest[action]+(full[action]-rest[action])*Profile.PEDAL_DEAD_ZONE
	return clampf((raw(action)-start)/maxf(full[action]-start,0.01),0.0,1.0)

# Follows each pedal's rest and full readings; every frame, menus included. moving: the player's
# car is racing and moving, when a rest may rise.
func watch(dt: float, moving: bool) -> void:
	var id := controller()
	if id!=guid: use_controller(id)
	if id=="": return
	watched += dt
	for action: String in ACTIONS:
		var reading := raw(action)
		if not known[action]:
			rest[action] = reading
			smooth[action] = reading
			known[action] = watched>=SETTLE
			continue
		smooth[action] = lerpf(smooth[action],reading,minf(1.0,dt/SMOOTH))
		rest[action] = minf(rest[action],smooth[action])
		full[action] = maxf(full[action],reading)
		var other := "brake" if action=="gas" else "gas"
		var other_pressed := maxf(Input.get_action_strength("key_"+other),value(other))
		if moving and other_pressed>0.5 and absf(reading-smooth[action])<0.03 and smooth[action]<REST_MOST: steady[action] += dt
		else: steady[action] = 0.0
		if steady[action]>=LEARN: rest[action] = smooth[action]

# Whether the controller in use has a trigger resting past WORN_REST.
func worn(action: String) -> bool:
	return guid!="" and known[action] and rest[action]>WORN_REST

# Saves a calibration for the controller in use: rest and full readings per pedal.
func save_calibration(readings: Dictionary) -> void:
	if guid=="" or profile==null: return
	profile.pedal_calibration[guid] = readings.duplicate()
	profile.save_driver()
	use_controller(guid)

func clear_calibration() -> void:
	if guid=="" or profile==null: return
	profile.pedal_calibration.erase(guid)
	profile.save_driver()
	use_controller(guid)
