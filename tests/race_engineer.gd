extends SceneTree

const Race := preload("res://src/race/race.gd")
const Track := Race.Track
const Flags := Race.RaceControl
var race: Race
var scenario := 0
var stopping := false
var baseline := 0.0
var prediction := 0.0
var predicted_order := ""
var started := -1.0
var failed := 0
var long_run := false
var wear_forecast := -1.0
var reported_pace := false

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
		push_error(message)

func begin() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://race_engineer_test_unsaved.cfg"
	race.profile.persist = false
	root.add_child(race)
	race.profile.options = Race.Profile.DEFAULTS.duplicate()
	race.profile.options.grid_size = 2
	race.profile.options.radio_volume = 0.0
	race.rival_mistakes = false
	race.random_faults = false
	race.select_circuit("monza",false)
	race.start_session("race")
	var radio := race.radio
	race.countdown = 0
	race.grid_intro = 0
	var key := InputEventKey.new()
	key.physical_keycode = race.profile.keys.radio
	key.pressed = true
	race._input(key)
	check(radio.selecting and not paused,"radio opens during driving")
	key.pressed = false
	race._input(key)
	check(radio.selecting,"releasing the radio key leaves the menu open")
	var navigate := InputEventKey.new()
	navigate.pressed = true
	navigate.physical_keycode = KEY_BRACKETRIGHT
	race._input(navigate)
	check(radio.selected==1,"right bracket advances")
	navigate.physical_keycode = KEY_BRACKETLEFT
	race._input(navigate)
	check(radio.selected==0,"left bracket goes back")
	key.pressed = true
	race._input(key)
	check(not radio.visible,"second tap closes without choosing")
	race._input(key)
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	race._input(enter)
	check(not radio.selecting and radio.visible,"Enter answers with subtitles")
	race._input(key)
	check(not radio.visible,"radio toggle hides a reply")
	var pad := InputEventJoypadButton.new()
	pad.button_index = race.profile.pads.radio
	pad.pressed = true
	race._input(pad)
	var down := InputEventJoypadButton.new()
	down.button_index = JOY_BUTTON_DPAD_DOWN
	down.pressed = true
	for k in range(8): race._input(down)
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	accept.pressed = true
	race._input(accept)
	check(radio.offer_orders and not race.pit_called[0],"controller strategy question offers orders")
	race._input(accept)
	race._input(down)
	race._input(accept)
	check(race.pit_called[0] and race.next_compound[0]==Race.Tyres.SOFT,"controller confirms chosen pit order")
	race.update_cursor(Race.CURSOR_IDLE_SECONDS)
	check(race.cursor_hidden,"idle cursor hides during a race")
	race._input(InputEventMouseMotion.new())
	check(not race.cursor_hidden,"mouse motion restores the cursor")
	race.update_cursor(Race.CURSOR_IDLE_SECONDS)
	race.open_pause()
	check(paused and not race.cursor_hidden,"pause menu restores cursor immediately")
	race.menu_command("resume")
	radio.order(5)
	for q in range(9): check(not radio.answer(q).is_empty(),"missing answer %d" % q)
	check(not race.pit_called[0],"questions did not order a stop")
	check(radio.answer(5).contains("Too early"),"new tyres have no projection")
	race.tyre_metres[0] = race.track.length_m
	race.cars[0].wear[0] = 0.65
	check(not radio.answer(8).is_empty(),"wear strategy compares pit loss")
	check(radio.answer(5).contains("Front left"),"limiting tyre identified")
	race.cars[0].punctured[1] = true
	check(radio.answer(4).contains("Front right puncture"),"individual puncture detected")
	race.line_wetness = 0.5
	check(radio.answer(3).contains("Intermediate"),"intermediate conditions identified")
	radio.order(4)
	check(race.pit_called[0] and race.next_compound[0]==Race.Tyres.WET,"wet order booked")
	radio.order(5)
	check(not race.pit_called[0],"stay out cancels pending stop")
	new_pass()
	physics_frame.connect(step)

func new_pass() -> void:
	race.set_weather(false)
	race.start_session("race")
	race.grid_intro = 0
	race.countdown = 0
	started = -1

func place(i: int, station: float) -> void:
	var track := race.track
	var car := race.cars[i]
	car.place(track.road(station,track.line_at(station)),track.direction(station),station,track.line_at(station),track.surface_up(station))
	car.launch_at(track.target_speed(station)*0.85)
	race.clocks[i].last_legal = station

func step() -> void:
	var track := race.track
	var entry := Track.LINE+track.pit_from
	var player := race.cars[0]
	if not long_run and started<0:
		place(0,entry-260)
		place(1,entry-345)
		if scenario==1: race.control.deploy(Flags.SAFETY_CAR)
		if scenario==2: player.front_wing = 0.24
		prediction = race.radio.pit_loss()
		predicted_order = race.radio.rejoin()
		if stopping: race.radio.order(2)
		started = race.elapsed
	var command := race.rival_input(player)
	# A booked stop only starts once the driver has steered into the pit lane.
	if race.pit_called[0] and track.pit_approach(player.s)>track.pit_cross_from: command = race.pit_input(0)
	for pair in [[JOY_AXIS_LEFT_X,command.x],[JOY_AXIS_TRIGGER_RIGHT,command.y],[JOY_AXIS_TRIGGER_LEFT,command.z]]:
		var event := InputEventJoypadMotion.new()
		event.axis = pair[0]
		event.axis_value = pair[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	if long_run:
		if wear_forecast<0 and race.clocks[0].lap==2: wear_forecast = race.radio.projected_wear()
		if race.radio.answer(6).begins_with("Previous lap"): reported_pace = true
		if race.clocks[0].lap>race.race_laps or race.elapsed>900 or race.clocks[0].out_of_race():
			var actual := float(Array(player.wear).max())
			print("Finish wear predicted ",snappedf(wear_forecast,0.01)," measured ",snappedf(actual,0.01))
			check(race.clocks[0].finished_at>=0,"completed tyre stint")
			check(wear_forecast>=0 and absf(wear_forecast-actual)<0.16,"stint wear forecast")
			check(reported_pace,"comparable clean laps produced pace report")
			print("Engineer checks finished with ",failed," failures")
			quit(1 if failed else 0)
		return
	var elapsed := race.elapsed-started
	if elapsed>85:
		check(false,"pit passage timed out")
		quit(1)
		return
	if player.s<Track.LINE+track.pit_to: return
	if stopping:
		var loss := elapsed-baseline
		print(["Green","Safety car","Wing change","Monaco"][scenario]," predicted ",snappedf(prediction,0.1)," s, measured ",snappedf(loss,0.1)," s, ",predicted_order," actual P",race.ordered_grid().find(0)+1)
		check(race.clocks[0].stops==1,"completed the pit stop")
		check(absf(prediction-loss)<5,"pit loss estimate outside five seconds")
		check(predicted_order.contains("P%d" % [race.ordered_grid().find(0)+1]),"predicted rejoin order")
		scenario += 1
	else: baseline = elapsed
	if scenario==3 and stopping: race.select_circuit("monaco",false)
	if scenario==4:
		race.select_circuit("monza",false)
		long_run = true
		race.profile.options.grid_size = 2
		race.profile.options.laps = 5
		race.profile.options.start_tyre = Race.Tyres.HARD
		new_pass()
		return
	stopping = not stopping
	new_pass()
