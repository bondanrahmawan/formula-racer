extends SceneTree

# The 2026 hybrid's player-facing pieces (Phase 7 of docs/HYBRID_POWER_UNIT_PLAN.md): its
# controls and their bindings, an older profile keeping its own, the energy panel, the race
# engineer's energy answers, the new telemetry channels and the active aero marks on the racing
# guide, at Monza: a race's start, then a time trial (telemetry is recorded in time trials and
# qualifying); then a race without the hybrid.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const PowerUnit := preload("res://src/car/power_unit.gd")
const Guide := preload("res://src/race/racing_guide.gd")
const OLD_PROFILE := "user://hybrid_controls_old_profile.cfg"
# Seconds driven before the checks that need the car moving.
const DRIVE := 25.0
var race: Race
var failures := 0
var ticks := 0
var driving := false

func _initialize() -> void:
	begin.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)

func action(name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = name
	event.pressed = true
	return event

func begin() -> void:
	old_profile()
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	check(race.profile.options.hybrid==false and race.profile.options.aero_aid==true,"the hybrid is off and the active aero assist on by default")
	race.profile.options.hybrid = true
	race.profile.options.grid_size = 2
	race.profile.options.laps = 3
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.racing_line = 2
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.profile.bind_controls()
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	race.select_circuit("monza",false)
	race.start_session("race")
	check(race.hybrid_cars and race.cars[0].power_unit!=null,"the Power unit option fits the hybrid at the session start")
	check(race.cars[0].power_unit.mode==PowerUnit.Mode.BALANCED,"a race starts in Balanced mode")
	guide_marks()
	race.start_session("trial")
	check(race.cars[0].power_unit.mode==PowerUnit.Mode.QUALIFYING,"a time trial starts in Qualifying mode")
	driving = true
	physics_frame.connect(step)

# An older profile, saved before the hybrid's controls, that already uses E (now Override's
# default key) and B (its default button) to return to the track: it keeps its bindings and the
# new controls take free ones.
func old_profile() -> void:
	var cfg := ConfigFile.new()
	for action_name in ["gas","brake","left","right","restart","recover","camera","pit","radio"]:
		cfg.set_value("keys",action_name,Profile.KEYS[action_name])
		cfg.set_value("pads",action_name,Profile.PADS[action_name])
	cfg.set_value("keys","recover",KEY_E)
	cfg.set_value("pads","recover",JOY_BUTTON_B)
	cfg.save(OLD_PROFILE)
	var profile := Profile.new()
	profile.file = OLD_PROFILE
	profile.load_driver()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OLD_PROFILE))
	check(profile.keys.recover==KEY_E and profile.pads.recover==JOY_BUTTON_B and profile.keys.gas==KEY_W,"an older profile keeps its own bindings")
	var keys: Array = profile.keys.values()
	var pads: Array = profile.pads.values()
	var unique := func(codes: Array) -> bool:
		for code in codes: if codes.count(code)>1: return false
		return true
	check(keys.size()==Profile.KEYS.size() and pads.size()==Profile.PADS.size() and unique.call(keys) and unique.call(pads),"every action has its own key and button")
	check(profile.keys.override!=KEY_E and profile.pads.override!=JOY_BUTTON_B,"Override moves off the keys the profile already uses")
	check(profile.keys.boost==KEY_SPACE and profile.keys.ers_mode==KEY_M and profile.keys.aero==KEY_Q,"the other new keys keep their defaults")
	for name in ["ers_mode","boost","override","aero"]:
		check(Profile.TITLES.has(name) and profile.binding_name("pads",name)!="","%s has a title and a named button" % name)

# The guide marks each active aero zone's start and end with a wide bar.
func guide_marks() -> void:
	var colors := {}
	for chunk in race.guide.get_children():
		var mesh: Mesh = (chunk as MeshInstance3D).mesh
		for color: Color in mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]: colors[color.to_html()] = color
	var zones := 0
	var stations := race.track.aero_zones
	for i in range(stations.size()):
		if stations[i]==1 and stations[i-1]==0: zones += 1
	print("Monza: %d active aero zones" % zones)
	# Vertex colours are stored at lower precision.
	var drawn := func(wanted: Color) -> bool:
		for color: Color in colors.values():
			if Vector4(color.r-wanted.r,color.g-wanted.g,color.b-wanted.b,color.a-wanted.a).length()<0.02: return true
		return false
	check(zones>0 and drawn.call(Guide.AERO_START) and drawn.call(Guide.AERO_END),"the racing guide marks where the active aero zones start and end")

func step() -> void:
	if not driving: return
	ticks += 1
	var car := race.cars[0]
	var command := race.rival_input(car)
	axis(JOY_AXIS_LEFT_X,command.x)
	axis(JOY_AXIS_TRIGGER_RIGHT,command.y)
	axis(JOY_AXIS_TRIGGER_LEFT,command.z)
	Input.flush_buffered_events()
	if race.countdown<=0.0 and race.elapsed>DRIVE:
		driving = false
		physics_frame.disconnect(step)
		Input.flush_buffered_events()
		checks_while_racing.call_deferred()
	elif ticks>60*120:
		driving = false
		check(false,"the race starts and runs")
		finish()

func checks_while_racing() -> void:
	var car := race.cars[0]
	var unit := car.power_unit
	race.refresh_hud()
	check(race.hud.energy.visible,"the energy panel shows with the hybrid")
	check(race.hud.energy.mode==PowerUnit.Mode.QUALIFYING and absf(race.hud.energy.charge-unit.charge())<0.01,"the panel shows the mode and the store")
	# Mode: each press steps to the next, round to the first.
	race.energy_control(action("key_ers_mode"))
	check(unit.mode==PowerUnit.Mode.HARVEST,"the mode control steps Qualifying round to Harvest")
	race.refresh_hud()
	check(race.hud.energy.mode==PowerUnit.Mode.HARVEST,"the panel follows the mode")
	race.energy_control(action("key_ers_mode"))
	check(unit.mode==PowerUnit.Mode.BALANCED,"and Harvest to Balanced")
	# Boost, held.
	Input.action_press("key_boost")
	race.update_hybrid(0,car.s)
	check(unit.boost,"holding Boost turns it on")
	Input.action_release("key_boost")
	race.update_hybrid(0,car.s)
	check(not unit.boost,"letting go of Boost turns it off")
	# Override, only when offered.
	race.override_offer = -1.0
	race.energy_control(action("key_override"))
	check(not unit.override_armed,"Override does nothing when it is not offered")
	# Straight Mode on request when the assist is off.
	race.profile.options.aero_aid = false
	race.apply_options()
	check(not car.aero_assist,"turning the assist off leaves the flaps to the driver")
	race.energy_control(action("key_aero"))
	check(car.aero_request,"the Straight Mode control asks for the flaps")
	race.profile.options.aero_aid = true
	race.apply_options()
	# The engineer.
	var report: String = race.radio.energy_report()
	print("Engineer: ",report)
	check(report.begins_with("Store ") and "Balanced" in report,"the engineer reports the store and mode")
	check(race.radio.caution_note()!="","under a safety car the engineer tells a car in Balanced to harvest")
	unit.mode = PowerUnit.Mode.HARVEST
	check(race.radio.caution_note()=="","and says nothing to a car already harvesting")
	unit.mode = PowerUnit.Mode.BALANCED
	# Telemetry: every new channel, sampled with the rest.
	var lap: Dictionary = race.telemetry.lap
	var samples: int = race.Telemetry.samples(lap)
	var deployed := 0.0
	var harvested := 0.0
	for value in lap.ers_kw:
		deployed = maxf(deployed,value)
		harvested = minf(harvested,value)
	var all_there := samples>100
	for channel in ["ers_kw","store_mj","ice_kw","fuel_flow","aero_flap"]: all_there = all_there and lap[channel].size()==samples
	print("Telemetry: %d samples, MGU-K %.0f to %.0f kW, store %.2f MJ, fuel flow up to %.1f kg/h, flaps up to %.2f" % [samples,harvested,deployed,lap.store_mj[samples-1],Array(lap.fuel_flow).max(),Array(lap.aero_flap).max()])
	check(all_there,"the hybrid channels are recorded with the others")
	check(deployed>100.0 and harvested<-50.0,"telemetry shows the MGU-K deploying and harvesting")
	check(Array(lap.aero_flap).max()>0.9 and Array(lap.fuel_flow).max()>10.0,"telemetry shows the flaps opening and the fuel flow")
	check(race.Telemetry.valid(lap,0.0),"a lap with the new channels is still a valid lap")
	# The same race without the hybrid.
	race.profile.options.hybrid = false
	race.start_session("race")
	race.refresh_hud()
	check(not race.hybrid_cars and race.cars[0].power_unit==null,"Engine only runs the car without the hybrid")
	check(not race.hud.energy.visible,"the energy panel hides without the hybrid")
	check(not race.energy_control(action("key_ers_mode")) and not race.energy_control(action("key_aero")),"the energy controls do nothing without the hybrid")
	finish()

func finish() -> void:
	print("FAILURES ",failures)
	quit(1 if failures else 0)
