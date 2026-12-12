extends SceneTree

# Car setup per circuit: wing level, gearing and brake balance. Each circuit has a usual setup
# that the rivals run; the driver can choose their own on the Car setup page, which is saved
# per circuit. The setup changes the driver's car and the guide's plan, not the rivals'.
# tests/car_handling.gd checks the setups' grip, top speed and braking against the car.
const Car := preload("res://src/car/car.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
var test_file := "res://.godot/car_setup_test_%d.cfg" % Time.get_ticks_usec()
var failures := 0
var race: Race

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func run() -> void:
	values()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://setup_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	root.add_child(race)
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.grid_size = 4
	race.apply_options()
	race.set_weather(false)
	race.select_circuit("monza",false)
	await physics_frame
	if not OS.get_cmdline_user_args().has("menu_only"):
		usual_setups()
		await own_setup()
	menu_page()
	saving()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func values() -> void:
	var low := CarSetup.make(1)
	var high := CarSetup.make(CarSetup.WINGS)
	print("wing 1: downforce %.2f drag %.2f; wing %d: downforce %.2f drag %.2f" % [CarSetup.downforce(low),CarSetup.drag(low),CarSetup.WINGS,CarSetup.downforce(high),CarSetup.drag(high)])
	check(CarSetup.downforce(CarSetup.base())==1.0 and CarSetup.drag(CarSetup.base())==1.0 and CarSetup.gear_scale(CarSetup.base())==1.0 and CarSetup.brake_keep(CarSetup.base())==1.0,"the base setup is the car the plan was measured on")
	check(CarSetup.downforce(high)>CarSetup.downforce(low)+0.3 and CarSetup.drag(high)>CarSetup.drag(low)+0.2,"more wing adds downforce and drag")
	var fallback := CarSetup.make(3,CarSetup.LONG)
	check(CarSetup.checked(CarSetup.make(12),fallback)==fallback and CarSetup.checked("wing",fallback)==fallback and CarSetup.checked({"wing":4,"gearing":7,"brake":0.6},fallback)==fallback,"a broken saved setup falls back to the circuit's")
	check(CarSetup.checked({"wing":4,"gearing":0,"brake":0.591},fallback)==CarSetup.make(4,CarSetup.STANDARD,0.60),"a saved brake balance snaps to the nearest step")

func usual_setups() -> void:
	var usual := {}
	for id in Profile.CIRCUITS:
		race.select_circuit(id,false)
		usual[id] = race.track.default_setup()
	var shown := PackedStringArray()
	for id in usual: shown.append("%s %s" % [id,CarSetup.describe(usual[id])])
	print("usual setups: ",", ".join(shown))
	check(usual.monza.wing<usual.monaco.wing and usual.monza.wing<=2,"Monza runs low wing and Monaco more")
	check(usual.mexico.gearing==CarSetup.LONG,"Mexico City's thin air needs long gears")
	# The usual setup is the fastest one the plan finds there, to within a tenth.
	for id in ["monza","monaco","spa"]:
		race.select_circuit(id,false)
		var track := race.track
		var best := INF
		for wing in range(1,CarSetup.WINGS+1):
			for gearing in range(CarSetup.GEARING_NAMES.size()):
				track.set_setup(CarSetup.make(wing,gearing,CarSetup.USUAL_BALANCE))
				best = minf(best,track.estimate_plan(track.speed_plan(Race.SKILL_GRIP[1],Race.SKILL_BRAKING[1]),track.line_length))
		track.set_setup(track.default_setup())
		var lap := track.estimate_plan(track.speed_plan(Race.SKILL_GRIP[1],Race.SKILL_BRAKING[1]),track.line_length)
		print("%s: usual setup %.2f s, fastest %.2f s" % [id,lap,best])
		check(lap<best+0.1,"%s's usual setup is within a tenth of the fastest" % id)
	race.select_circuit("monza",false)

func own_setup() -> void:
	var usual := race.track.default_setup()
	var planned_top := race.player_plan.duplicate()
	race.profile.setups["monza"] = CarSetup.make(CarSetup.WINGS,CarSetup.STANDARD,0.64)
	race.refresh_guide()
	race.start_session("race")
	check(race.cars[0].car_setup==race.profile.setups.monza and race.cars[0].downforce_scale>1.2 and race.cars[0].brake_front==0.64,"the driver's car runs the driver's setup")
	var rivals_usual := true
	for i in range(1,race.cars.size()):
		if race.cars[i].car_setup!=usual: rivals_usual = false
	check(rivals_usual,"the rivals run the circuit's usual setup")
	var own_top := 0.0
	var usual_top := 0.0
	for v in race.player_plan: own_top = maxf(own_top,v)
	for v in planned_top: usual_top = maxf(usual_top,v)
	print("guide's top speed at Monza: usual setup %.1f m/s, wing %d %.1f m/s" % [usual_top,CarSetup.WINGS,own_top])
	check(own_top<usual_top-2.0,"the guide plans the driver's setup: more wing, less top speed")
	check(race.track.car_setup==usual,"the rivals' plan stays on the usual setup")
	var report: String = race.setup_report()
	print(report)
	check(report.contains("Top speed") and report.contains("against the usual setup"),"the setup page compares the driver's setup with the usual one")
	race.profile.setups.erase("monza")
	race.menu_command("home")

func press(caption: String) -> bool:
	for child in race.menu.rows():
		if child.text.begins_with(caption):
			child.grab_focus()
			child.pressed.emit()
			return true
	return false

func menu_page() -> void:
	race.menu.show_page("home")
	check(press("Garage") and race.menu.page=="garage","the home page opens the garage")
	check(press("Car setup"),"the garage opens the setup page")
	check(race.menu.page=="setup","the Car setup page is shown")
	var usual := race.track.default_setup()
	press("Wing level")
	var changed: Dictionary = race.profile.setups.get("monza",{})
	check(not changed.is_empty() and int(changed.wing)==int(usual.wing)%CarSetup.WINGS+1,"the wing level steps up and is kept for this circuit")
	press("Gearing")
	press("Brake balance")
	changed = race.profile.setups.get("monza",{})
	check(changed.gearing==(int(usual.gearing)+1)%CarSetup.GEARING_NAMES.size() and changed.brake==CarSetup.BALANCES[(CarSetup.BALANCES.find(usual.brake)+1)%CarSetup.BALANCES.size()],"gearing and brake balance step to the next choice")
	var guide_before := race.guide_key
	check(guide_before.contains(str(changed)),"the guide is planned for the new setup")
	press("Use the circuit's usual setup")
	check(not race.profile.setups.has("monza"),"the usual setup can be restored")
	race.menu.back()
	check(race.menu.page=="garage" and root.gui_get_focus_owner()==race.menu.find_row("setup"),"Back returns to Car setup in the garage")
	race.menu.back()
	check(race.menu.page=="home" and root.gui_get_focus_owner()==race.menu.find_row("garage"),"Back returns to Garage on Home")

func saving() -> void:
	var saved := race.profile
	var original_file := saved.file
	saved.file = test_file
	saved.persist = true
	saved.setups = {"monaco":CarSetup.make(7,CarSetup.LONG,0.62)}
	saved.save_driver()
	var loaded := Profile.new()
	loaded.file = test_file
	loaded.load_driver()
	check(loaded.setups=={"monaco":CarSetup.make(7,CarSetup.LONG,0.62)},"setups survive a reload, per circuit")
	saved.persist = false
	saved.file = original_file
	saved.setups = {}
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(test_file+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(test_file+suffix))
	var telemetry := loaded.telemetry_file()
	if FileAccess.file_exists(telemetry): DirAccess.remove_absolute(ProjectSettings.globalize_path(telemetry))
