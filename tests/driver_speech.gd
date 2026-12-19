extends SceneTree

# The race engineer says driver names by their spoken spelling; the screen keeps the real one.
# godot --headless --path . --quit-after 2000 -s tests/driver_speech.gd
const Profile := preload("res://src/data/driver_profile.gd")
const Teams := preload("res://src/data/team_grid.gd")
var race: Node
var failures := 0
var file := "user://driver_speech_disposable_%d.cfg" % Time.get_ticks_usec()

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_swaps()
	check_save()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = file
	race.profile.persist = false
	race.profile.options.grid_size = 22
	race.profile.options.team = 0
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	root.add_child(race)
	check_race()
	check_online()
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(file+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))
	print("Driver speech checks finished with %d failures" % failures)
	quit(1 if failures>0 else 0)

func check_swaps() -> void:
	var drivers := {}
	for pair: Array in Teams.DRIVERS:
		for name: String in pair: drivers[name] = true
	check(Teams.SPOKEN.keys().all(func(name: String) -> bool: return drivers.has(name)),"every respelling belongs to a driver on the grid")
	check(Teams.spoken("Ocon")=="Oh con" and Teams.spoken("Leclerc")=="Leclerc","a listed name is respelled and any other is kept")
	var names := {"Ocon":"Oh con","Sainz":"Signs"}
	check(Teams.speech_text("Ocon is closing, 0.4 seconds behind.",names)=="Oh con is closing, 0.4 seconds behind.","a name in a call is said by its spoken spelling")
	check(Teams.speech_text("Cover Sainz's stop.",names)=="Cover Signs's stop.","a possessive name is respelled too")
	check(Teams.speech_text("Ocon and Oconnor",{"Ocon":"Oh con"})=="Oh con and Oconnor","only whole names are swapped")
	check(Teams.speech_text("Ann and Bo",{"Ann":"Bo","Bo":"Cy"})=="Bo and Cy","a spoken spelling is never swapped a second time")
	check(Teams.speech_text("Jo Ann leads Jo",{"Jo":"Joe","Jo Ann":"Joanne"})=="Joanne leads Joe","the longest matching name wins")

func check_save() -> void:
	var saved := Profile.new()
	saved.file = file
	saved.driver_name = "Ocon"
	saved.spoken_name = "Oh con"
	saved.save_driver()
	saved.flush_io()
	var loaded := Profile.new()
	loaded.file = file
	loaded.load_driver()
	check(loaded.spoken_name=="Oh con","the spoken spelling of the player's name survives a reload")
	check(Profile.clean_name("x".repeat(40),Profile.SPOKEN_LENGTH).length()==Profile.SPOKEN_LENGTH,"a spoken spelling is cut to its length")

func check_race() -> void:
	race.profile.options.laps = 1
	race.profile.options.grid_size = 22
	race.profile.options.team = 0
	race.menu_command("watch_race")
	var ocon: int = race.driver_ids.find(7)
	var sainz: int = race.driver_ids.find(4+Teams.NAMES.size())
	check(race.cars.size()==22 and ocon>0 and sainz>0,"the field has Ocon and Sainz")
	if ocon<=0 or sainz<=0: return
	check(race.driver_name(ocon)=="Ocon" and race.spoken_name(ocon)=="Oh con","the screen keeps the name and speech respells it")
	check(race.speech_text("Ocon is closing. Cover Sainz's stop.")=="Oh con is closing. Cover Signs's stop.","the engineer's call is said with spoken names")
	check(race.speech_text("You're closing on Norris.")=="You're closing on Norris.","a call with no listed name is said as written")
	race.set_shown_name(ocon,"Jo","Joe")
	check(race.speech_text("Target Jo ahead.")=="Target Joe ahead." and race.driver_name(ocon)=="Jo","an online player's own spelling is used in speech")
	race.set_shown_name(ocon,"Kim")
	check(race.speech_text("Target Kim ahead.")=="Target Kim ahead.","an online player without a spelling is said as written")
	race.set_shown_name(ocon,"")
	check(race.speech_text("Target Ocon ahead.")=="Target Oh con ahead.","a car handed back to its driver is respelled again")

func check_online() -> void:
	var teams := Teams.entrants(3,22)
	var setup: Dictionary = race.online.guest_setup({"circuit":"monza","teams":teams,"slots":range(22),"seat":13,
		"names":{"0":"Host","5":"Kim"},"spoken":{"0":"Hoast","5":"Kimm","13":"Me","7":"Nobody"}})
	var spoken: Dictionary = setup.get("spoken",{})
	check(spoken.get(1)=="Hoast" and spoken.get(6)=="Kimm" and spoken.size()==2,"a guest gets the spelling of each named player and no other")
	race.online.seat = -1
