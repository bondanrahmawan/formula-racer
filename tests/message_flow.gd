extends SceneTree

# Messages that arrive close together: the engineer's calls and the banner take turns.
const Race := preload("res://src/race/race.gd")
const Radio := preload("res://src/race/race_engineer.gd")
const STEP := 1.0/60.0
var failures := 0
var race: Race
var radio: Radio

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://message_flow_test_unsaved.cfg"
	race.profile.persist = false
	root.add_child(race)
	race.profile.options = Race.Profile.DEFAULTS.duplicate()
	race.profile.options.grid_size = 22
	race.profile.options.laps = 5
	race.profile.options.radio_volume = 0.0
	race.rival_mistakes = false
	race.random_faults = false
	race.select_circuit("monza",false)
	race.start_session("race")
	check(race.cars.size()==22,"the full grid is on track (%d cars)" % race.cars.size())
	race.countdown = 0
	race.grid_intro = 0
	calls_take_turns()
	cut_ins()
	repeats()
	card_time()
	banner_turns()
	banner_pile_up()
	banner_flags()
	banner_finish()
	busy_race()
	print("Message flow checks finished with ",failures," failures, ",race.cars.size()," cars")
	quit(1 if failures else 0)

func advance(seconds: float) -> void:
	race.elapsed += seconds
	radio.tick(seconds,0.0)
	radio._process(seconds)

func fresh() -> void:
	radio = race.radio
	radio.reset()
	race.elapsed = 1.0
	race.clear_banner()

func calls_take_turns() -> void:
	fresh()
	radio.queue_call("rain","Rain starting. Watch the grip.",Radio.PRIORITY_ROUTINE,30.0)
	advance(0.1)
	check(radio.active_key=="rain","the first call plays")
	radio.queue_call("race_control","SAFETY CAR",Radio.PRIORITY_LEGACY,30.0)
	radio.queue_call("disc_wear","Brakes critical. Coast before braking.",Radio.PRIORITY_WARNING,30.0)
	advance(1.0)
	check(radio.active_key=="rain","a brake warning and a safety car wait for the call playing")
	advance(4.1)
	check(not radio.visible,"the card closes once its message is over")
	advance(0.5)
	check(not radio.visible,"there is a pause before the next call")
	advance(0.5)
	check(radio.visible and radio.active_key=="disc_wear","the brake warning is next in line")
	advance(5.1)
	advance(1.0)
	check(radio.visible and radio.active_key=="race_control","the safety car call follows")

func cut_ins() -> void:
	fresh()
	radio.queue_call("tyre","Front left down to 60 percent tread. Keep it smooth.",Radio.PRIORITY_ROUTINE,30.0)
	advance(0.1)
	race.notify_driver("YELLOW FLAG · turn 3, slow down, no passing")
	advance(0.1)
	check(radio.active_key=="race_control" and radio.body.text.begins_with("YELLOW"),"a yellow flag cuts in")
	radio.queue_call("puncture","Puncture",Radio.PRIORITY_URGENT,20.0)
	advance(0.1)
	check(radio.body.text.begins_with("YELLOW"),"a puncture waits for the yellow flag call")
	race.notify_driver("RED FLAG · race stopped, slow down, no passing")
	advance(0.1)
	check(radio.body.text.begins_with("RED"),"a red flag cuts in on a yellow flag")
	check(not radio.pending_calls.has("race_control"),"the yellow flag is not said again after the red")
	press(race.profile.keys.radio)
	check(radio.selecting and radio.modulate.a==1.0,"the radio menu opens at once over any call")
	press(KEY_ENTER)
	check(radio.visible and not radio.selecting and radio.modulate.a==1.0,"an answer shows at once")

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	race._input(event)

func repeats() -> void:
	fresh()
	radio.queue_call("energy","Store low, 9 percent. Harvest this lap.",Radio.PRIORITY_STRATEGY,30.0,true)
	advance(0.1)
	advance(1.0)
	radio.queue_call("puncture","Puncture",Radio.PRIORITY_URGENT,20.0)
	advance(0.1)
	check(radio.active_key=="puncture" and radio.pending_calls.has("energy"),"a call cut off early is kept")
	advance(5.1)
	advance(1.0)
	check(radio.visible and radio.active_key=="energy" and radio.offer_orders==race.can_order_pit(),"it is said again with its pit offer (%s, %s, %s, waiting %s)" % [radio.visible,radio.active_key,radio.offer_orders,radio.pending_calls])
	advance(3.5)
	radio.queue_call("puncture","Puncture again",Radio.PRIORITY_URGENT,20.0)
	advance(0.1)
	check(radio.active_key=="puncture" and not radio.pending_calls.has("energy"),"a call mostly heard is not said again")
	fresh()
	radio.gap_rivals = Vector2i(race.ordered_grid()[1],-1)
	race.clocks[0].lap = 1
	radio.queue_call("rival_pit","Stale",Radio.PRIORITY_STRATEGY,30.0)
	radio.recent_pit_rival = -1
	radio.show_call("Stale",Radio.PRIORITY_STRATEGY,"rival_pit")
	radio.active_call = {"message":"Stale","priority":Radio.PRIORITY_STRATEGY,"expires":0.0,"pit_offer":false}
	radio.pending_calls.clear()
	radio.queue_call("puncture","Puncture",Radio.PRIORITY_URGENT,20.0)
	advance(0.1)
	check(radio.pending_calls.has("rival_pit"),"the rival's stop is kept while the puncture is called")
	advance(5.1)
	advance(1.0)
	check(not radio.visible and not radio.pending_calls.has("rival_pit"),"a call no longer true is not said again")
	fresh()
	radio.queue_call("opening","Rival ran wide.",Radio.PRIORITY_STRATEGY,3.0)
	advance(0.1)
	radio.queue_call("puncture","Puncture",Radio.PRIORITY_URGENT,20.0)
	advance(0.1)
	check(not radio.pending_calls.has("opening"),"a passing moment is not said again")

func card_time() -> void:
	# Seconds Windows' voice took to say messages of these lengths.
	for heard: Vector2 in [Vector2(19,1.9),Vector2(34,3.8),Vector2(51,5.0),Vector2(97,8.4),Vector2(135,12.0),Vector2(152,14.9)]:
		fresh()
		radio.say("a".repeat(roundi(heard.x)))
		check(radio.expires-radio.radio_time>=heard.y,"a card of %d letters outlasts the voice" % roundi(heard.x))

# Steps the banner on its own, as the race does each physics step, and returns what it showed.
func watch_banner(seconds: float) -> Array[String]:
	var shown: Array[String] = [race.message]
	for k in range(roundi(seconds/STEP)):
		race.elapsed += STEP
		race.update_banner()
		if race.message!=shown[-1]: shown.append(race.message)
	return shown

func banner_turns() -> void:
	fresh()
	race.notify_driver("Pit exit")
	race.notify_driver("Rain starting")
	check(race.message=="Pit exit","a second message waits")
	watch_banner(1.4)
	check(race.message=="Pit exit","the first stays 1.5 seconds")
	watch_banner(0.2)
	check(race.message=="Rain starting" and race.message_until>race.elapsed+2.0,"the second then shows for its full time")
	watch_banner(1.0)
	race.notify_driver("+5 s penalty · track limits")
	watch_banner(0.6)
	check(race.message.begins_with("+5 s"),"a penalty shows after the message before it")

func banner_pile_up() -> void:
	fresh()
	for value in ["Pit exit","Back on track","Start   position held","Rain starting"]: race.notify_driver(value)
	race.notify_driver("Rain starting")
	check(race.banner_queue.size()==3,"a message already waiting is not queued twice")
	race.notify_driver("+5 s penalty · track limits")
	var shown := watch_banner(8.0)
	check(shown==(["Pit exit","+5 s penalty · track limits","Start   position held","Rain starting"] as Array[String]),
		"the penalty goes first and the oldest minor message is dropped (%s)" % [shown])

func banner_flags() -> void:
	fresh()
	race.notify_driver("Pit exit")
	race.notify_driver("GREEN FLAG - racing resumes")
	race.notify_driver("Rain starting")
	var shown := watch_banner(6.0)
	check(shown==(["Pit exit","GREEN FLAG - racing resumes","Rain starting"] as Array[String]),"the green flag takes its turn (%s)" % [shown])
	race.set_spectate(true)
	race.start_session("race")
	race.countdown = 0
	race.elapsed = 1.0
	race.notify_driver("Rain starting")
	race.notify_driver("SAFETY CAR · reduce speed and hold position")
	race.notify_driver("GREEN FLAG · racing resumes")
	shown = watch_banner(6.0)
	check(shown==(["Rain starting","GREEN FLAG · racing resumes"] as Array[String]),"newer race control news replaces what waits (%s)" % [shown])
	race.set_spectate(false)
	race.start_session("race")
	race.countdown = 0
	race.grid_intro = 0

func banner_finish() -> void:
	fresh()
	race.notify_driver("Pit exit")
	race.notify_driver("Rain starting")
	race.notify_driver("Chequered flag   P3   Leader")
	check(race.message.begins_with("Chequered flag") and race.banner_queue.is_empty(),"the end of the race shows at once")
	race.notify_driver("+5 s penalty · track limits")
	watch_banner(2.4)
	check(race.message.begins_with("Chequered flag"),"nothing takes over the result")
	watch_banner(0.2)
	check(race.message.begins_with("+5 s"),"later news follows it")
	race.start_session("race")
	check(race.message.is_empty() and race.banner_queue.is_empty(),"a new session clears the banner")
	race.countdown = 0
	race.grid_intro = 0

# A minute of a real race, every car running, with random events up to four a second.
func busy_race() -> void:
	fresh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var news := ["Rain starting","Back on track","Pit exit","+5 s penalty · track limits","Track limits · strike 1 of 3","YELLOW FLAG · turn 3, slow down, no passing"]
	var calls := {"rain":Radio.PRIORITY_ROUTINE,"crossover":Radio.PRIORITY_STRATEGY,"energy":Radio.PRIORITY_LEGACY,"disc_wear":Radio.PRIORITY_WARNING}
	var banner := race.message
	var banner_from := race.elapsed
	var shown := 0
	var card := ""
	var card_until := 0.0
	var card_was_up := false
	var played := 0
	var cut := 0
	for k in range(60*60):
		if rng.randf()<4.0*STEP: race.notify_driver(news[rng.randi()%news.size()])
		if rng.randf()<1.0*STEP:
			var key: String = calls.keys()[rng.randi()%calls.size()]
			radio.queue_call(key,"%s call number %d" % [key,k],calls[key],12.0)
		var hidden := race.banner_on_card(race.message)
		race._physics_process(STEP)
		if race.finished: break
		if race.message!=banner:
			if banner!="" and not hidden and race.elapsed-banner_from<Race.BANNER_MIN-STEP and Race.banner_rank(race.message)!=Race.BannerRank.FINAL:
				check(false,"'%s' was replaced after %.2f s" % [banner,race.elapsed-banner_from])
			banner = race.message
			banner_from = race.elapsed
			shown += 1
		if radio.visible and radio.body.text!=card:
			played += 1
			if card_was_up and radio.radio_time<card_until-STEP:
				cut += 1
				check(radio.active_priority>=Radio.PRIORITY_URGENT,"'%s' cut off '%s'" % [radio.body.text,card])
			card = radio.body.text
		card_until = radio.expires
		card_was_up = radio.visible
		radio._process(STEP)
	check(not race.finished,"the race is still on after a minute")
	check(shown>=15 and played>=6,"messages keep coming (%d banners, %d calls)" % [shown,played])
	print("Busy minute: ",shown," banners, ",played," calls, ",cut," cut off by a flag")
