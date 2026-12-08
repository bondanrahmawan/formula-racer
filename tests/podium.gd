extends SceneTree

# The podium after a race: who stands on it, that it plays once the results are final, that a
# key skips it, and that the results and the next session follow. Nothing is saved.
const Profile := preload("res://src/data/driver_profile.gd")
var race: Node
var failures := 0
var phase := ""
var ticks := 0

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func begin() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.laps = 1
	race.profile.season_round = 0
	race.apply_options()
	race.select_circuit("monza",false)
	check(not race.podium_on,"headless runs leave the podium out unless a test turns it on")
	race.podium_on = true
	check_entries()
	race.start_session("race")
	phase = "race"
	physics_frame.connect(step)

# The top three that are still classified stand on the podium, in finishing order.
func check_entries() -> void:
	race.start_session("race")
	var count: int = race.cars.size()
	for i in range(count):
		race.clocks[i].finished_at = 100.0+(count-i)*1.5
	race.clocks[count-1].finished_at = -1.0
	race.clocks[count-1].retired = "engine"
	race.elapsed = 120.0
	check(race.start_podium() and race.podium.playing,"a race with classified cars starts the podium")
	check(not race.menu.visible and not race.hud.visible and race.bay.visible,"the podium hides the menu and the race display and shows the bay")
	check(race.podium.figures.size()==3 and race.podium.cars.size()==3,"three drivers and their cars are on the podium")
	var winner: String = race.driver_name(count-2)
	check(race.podium.name_tags[0].text==winner,"the winner stands on the top step, a retired car is left off")
	race.podium.animate(race.podium.DURATION*0.5)
	check(race.podium.trophy.visible and race.podium.figures[0].visible,"the winner lifts the trophy")
	race.podium.finish()
	check(not race.podium.playing and not race.podium.visible and not race.bay.visible,"the podium ends and leaves the bay")
	check(race.menu.visible and race.menu.page=="results","the results follow the podium")
	race.menu_command("home")
	race.profile.options.grid_size = 2
	race.apply_options()
	race.start_session("race")
	race.clocks[0].finished_at = 90.0
	race.clocks[1].retired = "accident"
	check(race.start_podium() and race.podium.figures.size()==1 and race.podium.steps[1].visible==false,"a field with one classified car shows one step")
	race.podium.finish()
	race.menu_command("home")
	race.start_session("trial")
	check(not race.start_podium(),"Time Trial has no podium")
	race.menu_command("home")
	race.profile.options.grid_size = Profile.DEFAULTS.grid_size
	race.apply_options()

func step() -> void:
	ticks += 1
	match phase:
		"race":
			# After the start every car crosses the line together; the results then wait for none.
			if ticks==60*7:
				for i in range(race.cars.size()): race.clocks[i].finished_at = race.elapsed-i*0.1
			if race.podium.playing:
				check(race.finished and race.get_tree().paused,"the podium plays once the results are final, with the race paused")
				phase = "skip"
				ticks = 0
			elif ticks>60*40:
				check(false,"the podium starts within 40 s")
				finish()
		"skip":
			if ticks==2:
				key(KEY_SPACE)
				check(race.podium.playing,"a key at the very start does not skip the podium")
				race.open_pause()
				check(race.podium.playing and not race.menu.visible,"leaving the window during the podium does not open the pause menu over it")
			if ticks==60:
				key(KEY_SPACE)
				check(not race.podium.playing and race.menu.page=="results" and race.menu.visible,"a key skips the podium to the results")
				race.menu_command("home")
				check(not race.podium.visible and not race.session_active,"leaving the results clears the podium")
				finish()

func finish() -> void:
	quit(1 if failures else 0)
