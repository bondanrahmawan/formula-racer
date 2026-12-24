extends SceneTree

const Race := preload("res://src/race/race.gd")
const Menu := preload("res://src/race/race_menu.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
# The wing levels before moving them out of the track builders, in calendar order.
const WINGS := [1,5,9,1,4,6,9,5,1,5,1,1,9,9,9,1,1,1,1,5,1,1,9,8,1]

var failures := 0
var race: Race
var menu: Menu
var profile: Profile
var scratch := "res://.godot/menu_garage_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func focused(key: String) -> bool:
	var item := menu.find_row(key)
	return item!=null and item.has_focus()

func press(key: String) -> bool:
	var item := menu.find_row(key)
	if item==null:
		check(false,"missing "+key+" in "+menu.page)
		return false
	item.grab_focus()
	item.pressed.emit()
	return true

func displays(value: String) -> bool:
	for item in menu.column.get_children():
		if item is Label and item.text.contains(value): return true
	return false

func defaults() -> void:
	var match_original := CarSetup.CIRCUIT_WINGS.size()==Profile.SEASON.size()
	for index in range(Profile.SEASON.size()):
		var id: String = Profile.SEASON[index]
		var path: String = Race.COURSE_PATHS[id]
		var gears := CarSetup.LONG if id=="mexico" else CarSetup.STANDARD
		var expected := CarSetup.make(WINGS[index],gears,CarSetup.USUAL_BALANCE)
		if path.get_file().get_basename()!=id or CarSetup.circuit_default(id)!=expected:
			match_original = false
	check(match_original,"all 25 circuit defaults match the original wing, gearing and brake balance")
	check(race.track.default_setup()==CarSetup.circuit_default("monza"),"the loaded track uses the same Monza default as the garage")

func garage() -> void:
	if not press("garage"): return
	check(menu.page=="garage" and displays("Monza"),"Garage names the selected free-play circuit")
	if not press("team"): return
	var team := int(profile.options.team)
	var other := (team+1)%Profile.Teams.NAMES.size()
	var previous_paint := race.cars[0].paint_material.albedo_color
	var team_row := menu.find_row("team_%d" % other)
	if team_row!=null: team_row.mouse_entered.emit()
	check(profile.options.team==team and race.cars[0].paint_material.albedo_color==Color(Profile.Teams.BASE[other]),"hover previews a team without committing it")
	menu.back()
	check(menu.page=="garage" and focused("team") and race.cars[0].paint_material.albedo_color==previous_paint,"Back restores the car and the Team row")
	if not press("setup"): return
	check(menu.page=="setup" and displays("Circuit default") and displays("Current setup") and displays("Guide lap"),"free-play setup displays the current values, circuit default and guide lap")
	var previous_guide := race.guide_key
	press("wing")
	check(profile.setups.get("monza",{}).get("wing")==2 and race.guide_key!=previous_guide and focused("wing"),"editing Monza stores its override and refreshes its guide in place")
	check(displays("Setup applies for this session"),"a non-persisting profile does not claim to save the setup")
	menu.back()
	check(menu.page=="garage" and focused("setup"),"Back restores the Car setup row")
	menu.back()
	check(menu.page=="home" and focused("garage"),"Back restores Garage on Home")

func championship() -> void:
	profile.persist = true
	profile.reset_season()
	profile.season_round = Profile.SEASON.find("mexico")+1
	var monza_setup: Dictionary = profile.setups.get("monza",{}).duplicate()
	var loaded_track := race.track.get_instance_id()
	var guide := race.guide_key
	var default_setup := CarSetup.make(1,CarSetup.LONG,0.56)
	if not press("championship_details"): return
	check(displays("Mexico City") and displays(CarSetup.describe(default_setup)),"championship details shows the scheduled circuit and its real default")
	if not press("round_setup"): return
	check(menu.page=="round_setup" and displays("Mexico City") and displays(CarSetup.describe(default_setup)) and not displays("Guide lap"),"the unloaded round uses the same controls and stock values without showing the free-play guide")
	check(focused("wing"),"the scheduled editor focuses the first adjustment")
	press("wing")
	press("gearing")
	press("brake")
	var new_setup := CarSetup.make(2,CarSetup.STANDARD,0.58)
	check(profile.setups.get("mexico")==new_setup and profile.setups.get("monza")==monza_setup,"adjustments only change the scheduled circuit's setup")
	check(profile.circuit=="monza" and race.track.get_instance_id()==loaded_track and race.guide_key==guide and not race.circuit_loading,"editing the scheduled circuit keeps the free-play selection, track and guide")
	check(displays("Saving setup") and not displays("Saved for this circuit"),"a queued save is labelled as pending")
	profile.flush_io()
	await process_frame
	await process_frame
	check(displays("Retry save to keep them") and not displays("Saved for this circuit") and focused("brake"),"a failed save keeps the edits and focus and does not claim success")
	check(menu.retry_save_button.visible and not menu.retry_save_button.disabled,"Retry save is available after a failure")
	var made := DirAccess.make_dir_absolute(ProjectSettings.globalize_path(scratch))
	check(made==OK,"create the disposable save directory for retry")
	if made!=OK: return
	menu.retry_save_button.grab_focus()
	menu.retry_save_button.pressed.emit()
	profile.flush_io()
	await process_frame
	await process_frame
	var saved := Profile.new()
	saved.file = profile.file
	saved.load_driver()
	check(displays("Saved for this circuit") and saved.setups.get("mexico")==new_setup and saved.circuit=="monza","retry confirms the saved setup and reload preserves the free-play selection")
	check(focused("wing"),"focus returns to the setup choices after retry succeeds")
	menu.back()
	check(menu.page=="championship_details" and focused("round_setup") and displays(CarSetup.describe(new_setup)),"Back restores the Round setup row and shows the updated values")
	if not press("round_setup"): return
	press("usual")
	profile.flush_io()
	var restored := Profile.new()
	restored.file = profile.file
	restored.load_driver()
	check(displays("Using circuit default") and not restored.setups.has("mexico") and restored.setups.get("monza")==monza_setup,"restoring the round default removes only that circuit's saved override")
	saved.load_driver()
	check(saved.setups==restored.setups,"refreshing a previously loaded profile drops stale overrides too")

func run() -> void:
	root.size = Vector2i(1280,720)
	race = preload("res://src/race/race.tscn").instantiate()
	profile = Profile.new()
	profile.file = scratch.path_join("driver.cfg")
	profile.persist = false
	profile.options.engine = 0.0
	profile.options.effects = 0.0
	profile.options.music = 0.0
	race.profile = profile
	root.add_child(race)
	race.profile.season_order = Profile.SEASON.duplicate()
	menu = race.menu
	await process_frame
	defaults()
	garage()
	await championship()
	profile.flush_io()
	profile.persist = false
	for suffix in ["",".new",".bak",".bak.new"]:
		if FileAccess.file_exists(profile.file+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(profile.file+suffix))
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(scratch)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	print("Garage failures: ",failures)
	quit(1 if failures else 0)
