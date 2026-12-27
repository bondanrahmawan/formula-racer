extends SceneTree

const Race := preload("res://src/race/race.gd")
const Radio := preload("res://src/race/race_engineer.gd")
const Track := Race.Track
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
	race.profile.file = "user://proactive_radio_test_unsaved.cfg"
	race.profile.persist = false
	root.add_child(race)
	race.profile.options = Race.Profile.DEFAULTS.duplicate()
	race.profile.options.grid_size = 2
	race.profile.options.laps = 5
	race.profile.options.radio_volume = 0.0
	race.rival_mistakes = false
	race.random_faults = false
	race.select_circuit("monza",false)
	radio = race.radio
	grid_plan()
	await process_frame
	await process_frame
	check(radio.size.y<130.0,"the first radio card is only as tall as its text (%.0f px)" % radio.size.y)
	queue_priority()
	menu_protection()
	reset_calls()
	tactics()
	closing_gap()
	previous_lap()
	penalty_calls()
	stale_calls()
	championship_calls()
	off_track_order()
	tyre_heat()
	strategy()
	caution_strategy()
	rival_pit_response()
	rival_pit_cover()
	rival_undercut()
	remote_pit_report()
	rejoin_traffic()
	essential()
	finish()
	spectating()
	print("Proactive radio checks finished with ",failures," failures")
	quit(1 if failures else 0)

func start_race(frequency := 1) -> void:
	race.profile.options.radio_frequency = frequency
	race.start_session("race")

func go_racing(lap := 1) -> void:
	race.countdown = 0
	race.grid_intro = 0
	for clock in race.clocks: clock.lap = lap

func advance(seconds: float, brake := 0.0) -> void:
	race.elapsed += seconds
	radio.tick(seconds,brake)
	radio._process(0.0)

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	race._input(event)

func grid_plan() -> void:
	start_race()
	check(radio.pending_calls.has("grid") or radio.visible,"the race start schedules a grid briefing")
	radio.dispatch(0.0)
	check(radio.visible,"the grid briefing can play while the countdown is running")
	check(race.countdown>0.0 and not race.pit_called[0],"the grid briefing plays before the start without booking a stop")

func queue_priority() -> void:
	go_racing()
	radio.reset()
	radio.queue_call("routine","Routine gap",Radio.PRIORITY_ROUTINE,30.0)
	radio.queue_call("strategy","Strategy update",Radio.PRIORITY_STRATEGY,30.0)
	radio.queue_call("legacy","Race control update",Radio.PRIORITY_LEGACY,30.0)
	radio.dispatch(0.9)
	check(not radio.visible and radio.pending_calls.size()==3,"hard braking defers non-urgent calls")
	radio.dispatch(0.0)
	check(radio.visible and radio.body.text=="Race control update","existing race-control calls take priority over proactive calls")
	radio.dismiss()
	radio.dispatch(0.0)
	check(radio.visible and radio.body.text=="Strategy update","strategy dispatches before routine chatter")
	radio.dismiss()
	radio.dispatch(0.0)
	check(not radio.visible and radio.pending_calls.has("routine"),"routine calls wait through the radio cooldown")
	radio.queue_call("urgent","Puncture",Radio.PRIORITY_URGENT,30.0)
	radio.dispatch(0.9)
	check(radio.visible and radio.body.text=="Puncture","urgent calls can bypass braking and cooldown")
	advance(21.0)
	check(radio.visible and radio.body.text=="Routine gap","routine calls can resume after the cooldown")

func menu_protection() -> void:
	radio.reset()
	radio.queue_call("routine","Routine gap",Radio.PRIORITY_ROUTINE,30.0)
	radio.dispatch(0.0)
	check(radio.visible and not radio.selecting,"an automatic call appears in the driving HUD")
	press(race.profile.keys.radio)
	check(radio.selecting and not radio.orders,"one radio press opens the questions over an automatic call")
	var questions := radio.body.text
	radio.queue_call("urgent","Puncture",Radio.PRIORITY_URGENT,30.0)
	radio.dispatch(0.0)
	check(radio.selecting and radio.body.text==questions,"urgent calls preserve the open question menu")
	press(KEY_ENTER)
	check(radio.visible and not radio.selecting,"a selected question still gets an answer")
	var answer := radio.body.text
	radio.dispatch(0.0)
	check(radio.visible and radio.body.text==answer,"an urgent call waits for the driver's answer")
	radio.open_orders(false)
	var orders := radio.body.text
	radio.dispatch(0.0)
	check(radio.selecting and radio.orders and radio.body.text==orders,"an urgent call preserves the pit orders menu")
	radio.dismiss()
	radio.dispatch(0.0)
	check(radio.visible and radio.body.text=="Puncture","the retained urgent call plays once the menu closes")

func reset_calls() -> void:
	radio.reset()
	radio.open_orders(false)
	radio.queue_call("transient","Short-lived update",Radio.PRIORITY_ROUTINE,0.25)
	advance(1.0)
	check(radio.selecting and radio.orders,"a pending call leaves the pit orders menu open")
	radio.dismiss()
	radio.dispatch(0.0)
	check(not radio.visible and not radio.pending_calls.has("transient"),"a call that expires while the menu is open cannot play afterward")
	radio.queue_call("duplicate","First update",Radio.PRIORITY_ROUTINE,30.0)
	radio.queue_call("duplicate","Second update",Radio.PRIORITY_ROUTINE,30.0)
	check(radio.pending_calls.size()==1,"consecutive updates with the same key share one queue entry")
	radio.dispatch(0.0)
	radio.queue_call("leftover","Queued before restart",Radio.PRIORITY_STRATEGY,30.0)
	start_race()
	go_racing()
	check(not radio.pending_calls.has("leftover"),"a new race clears calls queued before restart")
	radio.queue_call("duplicate","First call after restart",Radio.PRIORITY_ROUTINE,30.0)
	radio.dispatch(0.0)
	check(radio.visible and radio.body.text=="First call after restart","reset clears the last call's cooldown")

func place_for_tactics(i: int, station: float) -> void:
	race.cars[i].s = station
	race.cars[i].speed = 50.0
	race.clocks[i].last_legal = station
	race.clocks[i].next_gate = (floori((station-Track.LINE)/race.track.length_m)+1)*Race.Timing.GATES

func tactics() -> void:
	start_race()
	radio.reset()
	go_racing(2)
	var station := Track.LINE+race.track.length_m+200.0
	place_for_tactics(0,station)
	place_for_tactics(1,station+50.0)
	advance(7.0)
	advance(1.1)
	check(not radio.visible,"an unchanged running position does not trigger a call")
	place_for_tactics(0,station+100.0)
	advance(1.1)
	check(not radio.visible,"a position change waits for confirmation")
	advance(1.1)
	check(radio.visible and radio.active_key=="position","a sustained change in position prompts a tactical call")
	check(not race.pit_called[0],"the tactical call leaves pit orders alone")

func closing_gap() -> void:
	start_race()
	radio.reset()
	go_racing(2)
	var station := Track.LINE+race.track.length_m+200.0
	place_for_tactics(0,station)
	place_for_tactics(1,station+150.0)
	advance(7.0)
	place_for_tactics(1,station+100.0)
	advance(1.1)
	check(not radio.visible,"a closing gap waits for a comparison over several seconds")
	advance(3.1)
	check(radio.visible and radio.active_key=="gap_ahead" and radio.body.text.contains("2.0 seconds ahead"),"a sustained closing gap calls out the car ahead and current gap")

func start_lap(lap: int, rival_gap: float) -> void:
	start_race(2)
	go_racing(lap)
	radio.reset()
	race.elapsed = 12.0
	radio.lap_ok = true
	radio.lap_conditions = radio.conditions()
	var line := Track.LINE+(lap-1)*race.track.length_m+5.0
	place_for_tactics(0,line)
	place_for_tactics(1,line+rival_gap)

func penalty_calls() -> void:
	start_lap(5,-150.0)
	race.clocks[0].penalty = 5.0
	radio.lap_objective(true)
	check(radio.pending_calls.get("lap",{}).get("message","").contains("another 2.1"),"final lap asks for enough lead to cover a penalty")
	place_for_tactics(1,race.cars[0].s-200.0)
	check(radio.call_current("lap") and radio.pending_calls.lap.message.contains("another 1.1"),"delayed advice uses the latest gap")
	race.clocks[1].penalty = 5.0
	check(not radio.call_current("lap"),"equal penalties cancel a pending target")
	start_lap(5,-150.0)
	race.add_penalty(0,"track limits")
	check(radio.pending_calls.get("lap",{}).get("message","").contains("another 2.1"),"a penalty during the final lap triggers an updated target")
	start_lap(5,150.0)
	race.clocks[1].penalty = 5.0
	check(radio.gap_report(true).contains("Stay within 5.0"),"a rival's penalty can remove the need to pass")

func previous_lap() -> void:
	start_lap(3,-800.0)
	var clock := race.clocks[0]
	# Ten seconds a kilometre on the lap just finished, against a faster reference.
	var start := Track.LINE+race.track.length_m
	var passes := PackedFloat32Array()
	for k in range(ceili((start+race.track.length_m+50.0)/Race.GAP_BIN)+2): passes.append(k*Race.GAP_BIN*0.01)
	race.passes[0] = passes
	clock.last_lap = race.track.length_m*0.01
	clock.lap_start = (start+race.track.length_m)*0.01
	clock.session_best = clock.last_lap-3.0
	var splits: Vector2 = race.track.sector_splits
	var sectors := PackedFloat32Array()
	for share: float in [splits.x,splits.y-splits.x,1.0-splits.y]: sectors.append(share*clock.last_lap-1.0)
	sectors.append(clock.session_best)
	sectors.append_array(PackedFloat32Array([360.0,360.0,360.0]))
	radio.references[radio.lap_conditions] = sectors
	radio.lap_crossed()
	radio.dispatch(0.0)
	check(radio.visible and radio.body.text.begins_with("Previous lap, sector"),"the pace call names the lap just finished as the previous lap")
	check(not radio.body.text.to_lower().contains("last lap") and not radio.answer(6).to_lower().contains("last lap"),
		"a pace call before the final lap never says last lap")

func stale_calls() -> void:
	for lap: int in [3,race.race_laps]:
		start_lap(lap,40.0)
		radio.lap_objective(true)
		check(radio.pending_calls.lap.message.contains("Target"),"a rival just ahead at the line becomes the target")
		place_for_tactics(0,race.cars[1].s+20.0)
		radio.dispatch(0.0)
		if lap<race.race_laps:
			check(not radio.visible and not radio.pending_calls.has("lap"),"a target already passed is not called")
		else:
			check(radio.body.text.begins_with("Final lap") and not radio.body.text.contains("Target"),"the final lap is still called without a target already passed")
	start_lap(3,40.0)
	radio.lap_objective(true)
	radio.dispatch(0.0)
	check(radio.visible and radio.body.text.contains("Target"),"a target still ahead is called")
	start_lap(3,40.0)
	radio.gap_rivals = Vector2i(1,-1)
	radio.queue_call("gap_ahead","Stale gap",Radio.PRIORITY_ROUTINE,7.0)
	place_for_tactics(0,race.cars[1].s+20.0)
	radio.dispatch(0.0)
	check(not radio.visible,"a gap to a car already passed is not called")

# The projected championship: with two laps to go, and with detailed radio when the place changes.
func championship_calls() -> void:
	var saved := [race.profile.season_points,race.profile.season_places,race.profile.season_teams]
	var points := []
	points.resize(race.cars.size())
	points.fill(0)
	points[1] = 1
	for frequency: int in [0,1,2]:
		for lap: int in [2,race.race_laps-1]:
			race.championship = false
			start_lap(lap,40.0)
			race.profile.options.radio_frequency = frequency
			race.championship = true
			race.awarded = false
			race.profile.season_points = points.duplicate()
			race.profile.season_places = race.Profile.new_places(race.cars.size())
			race.profile.season_teams = []
			radio.championship_call()
			var expected := frequency>0 and lap==race.race_laps-1
			check(radio.pending_calls.has("championship")==expected,"radio %d on lap %d of %d: championship call %s" % [frequency,lap,race.race_laps,expected])
			if expected:
				# Worded when it is said: the pass while it waits is counted.
				place_for_tactics(0,race.cars[1].s+20.0)
				radio.dispatch(0.0)
				check(radio.body.text.begins_with("As it stands, P1 in the championship, ") and radio.body.text.contains(" ahead of "),"two laps to go: "+radio.body.text)
			elif lap==2:
				place_for_tactics(0,race.cars[1].s+20.0)
				radio.championship_call()
				check(radio.pending_calls.has("championship")==(frequency==2),"only detailed radio calls a change of projected place")
				if frequency==2:
					radio.dispatch(0.0)
					check(radio.body.text.begins_with("As it stands, P1"),"the change is said: "+radio.body.text)
					radio.dismiss()
					radio.championship_call()
					check(not radio.pending_calls.has("championship"),"the same place is not called again")
	race.championship = false
	radio.reset()
	race.profile.season_points = saved[0]
	race.profile.season_places = saved[1]
	race.profile.season_teams = saved[2]

func off_track_order() -> void:
	start_lap(3,-30.0)
	for k in range(2): advance(1.1)
	# The leader runs wide: the car moves on while its counted progress stays.
	for k in range(4):
		race.cars[0].s += 50.0
		place_for_tactics(1,race.cars[1].s+50.0)
		advance(1.1)
	check(race.ordered_grid()[0]==1 and race.cars[0].s>race.cars[1].s,"the fixture swaps the order without a pass on the road")
	check(not radio.visible and not radio.pending_calls.has("position"),"running wide does not report a car behind as ahead")
	place_for_tactics(0,race.cars[0].s)
	for k in range(3): advance(1.1)
	check(radio.active_key!="position","rejoining in the same place is not reported as a place gained")
	place_for_tactics(1,race.cars[0].s+30.0)
	for k in range(3): advance(1.1)
	check(radio.visible and radio.active_key=="position" and radio.body.text.contains("Now P2"),"a real pass is still reported")

func tyre_heat() -> void:
	start_race()
	radio.reset()
	go_racing(2)
	advance(7.0)
	race.cars[0].tyre_temp[1] = 150.0
	advance(1.1)
	advance(4.0)
	check(not radio.visible,"a brief tyre temperature spike does not trigger a call")
	race.cars[0].tyre_temp[1] = 90.0
	advance(1.1)
	race.cars[0].tyre_temp[1] = 150.0
	advance(1.1)
	check(not radio.visible,"cooling the tyre restarts the heat timer")
	advance(5.1)
	check(radio.visible and radio.active_key=="tyre_heat" and radio.body.text.contains("Front right"),"sustained heat triggers a warning that identifies the affected tyre")

func pit_entry_station(lap: int) -> float:
	return Track.LINE+lap*race.track.length_m+race.track.pit_from

func approach_pits(lap: int) -> void:
	go_racing(lap)
	race.cars[0].s = pit_entry_station(lap)-500.0
	race.line_wetness = 0.5

func strategy() -> void:
	start_race()
	radio.reset()
	approach_pits(2)
	advance(7.0)
	check(radio.visible and radio.body.text.to_lower().contains("intermediate"),"a wet racing line prompts a recommendation for intermediates")
	check(radio.offer_orders and not race.pit_called[0],"a strategy recommendation offers pit orders without booking a stop")
	var boost := InputEventJoypadButton.new()
	boost.button_index = JOY_BUTTON_A
	boost.pressed = true
	race._input(boost)
	check(radio.offer_orders and not radio.selecting,"controller Boost does not confirm an unsolicited invitation")
	press(KEY_ENTER)
	check(radio.selecting and radio.orders and not race.pit_called[0],"confirming the offer opens orders without booking")
	radio.reset()
	advance(1.0,0.9)
	check(not radio.visible and radio.pending_calls.has("pit_strategy"),"hard braking defers a pit recommendation")
	race.cars[0].s += 400.0
	radio.dispatch(0.0)
	check(not radio.visible and not radio.pending_calls.has("pit_strategy"),"a pit recommendation expires once the safe approach window closes")
	radio.reset()
	approach_pits(race.race_laps)
	advance(1.0)
	check(radio.active_key!="pit_strategy" and not radio.pending_calls.has("pit_strategy"),"no pit strategy is dispatched or queued on the final lap")
	check(not radio.offer_orders and not race.pit_called[0],"a final-lap crossover does not offer a stop")
	radio.reset()
	radio.lap_crossed()
	radio.dispatch(0.0)
	check(radio.visible and radio.body.text.contains("Final lap") and not radio.offer_orders,"the final-lap call gives a driving objective without offering a stop")

func caution_strategy() -> void:
	start_race(2)
	radio.reset()
	approach_pits(race.race_laps-1)
	race.line_wetness = 0.0
	race.control.state = Race.RaceControl.VSC
	race.tyre_metres[0] = race.track.length_m*3.0
	race.cars[0].wear.fill(0.31)
	radio.sample_strategy()
	check(not radio.pending_calls.has("pit_strategy") and radio.strategy().begins_with("Stay out"),
		"moderate wear before the final lap does not justify a stop under the VSC")
	race.cars[0].wear.fill(0.0)
	race.cars[0].wear[0] = 0.75
	radio.sample_strategy()
	var call: Dictionary = radio.pending_calls.get("pit_strategy",{})
	check(str(call.get("message","")).begins_with("Stay out") and not call.get("pit_offer",true)
		and radio.strategy().begins_with("Stay out"),"both strategy paths compare wear savings with the reduced VSC pit loss")

func prepare_rival_pit(frequency := 1, gap := 110.0) -> float:
	start_race(frequency)
	go_racing(2)
	var entry := pit_entry_station(2)
	place_for_tactics(0,entry-150.0-gap)
	place_for_tactics(1,entry-170.0)
	race.elapsed = 12.0
	return entry

func rival_pit_response() -> void:
	var entry := prepare_rival_pit()
	race.pit_called[1] = true
	race.update_pit(1,1.0/60.0)
	radio.dispatch(0.0)
	check(race.pit_phase[1]==0 and not radio.visible and not radio.pending_calls.has("rival_pit"),
		"a rival's booking before pit entry does not trigger a call")
	place_for_tactics(1,entry-150.0)
	race.update_pit(1,1.0/60.0)
	radio.dispatch(0.0)
	check(race.pit_phase[1]==1 and radio.active_key=="rival_pit" and radio.body.text.contains(race.driver_name(1)),
		"the real pit entry of the nearby rival triggers a call naming the driver")
	check(race.timing(1).get("pitting",false),"the timing report includes the local car's actual pit phase")
	var response := radio.body.text.to_lower()
	check((response.contains("stay out") or response.contains("push")) and not radio.offer_orders and not race.pit_called[0],
		"the engineer uses clear road on good tyres and leaves the pit order untouched")
	radio.dismiss()
	race.update_pit(1,1.0/60.0)
	radio.dispatch(0.0)
	check(not radio.visible,"a rival that remains in the pit lane does not repeat its entry call")

	entry = prepare_rival_pit(1,650.0)
	place_for_tactics(1,entry-150.0)
	race.pit_called[1] = true
	race.update_pit(1,1.0/60.0)
	radio.dispatch(0.0)
	check(race.pit_phase[1]==1 and not radio.visible,"a distant rival's actual pit entry does not trigger a call")

	entry = prepare_rival_pit()
	place_for_tactics(1,entry-150.0)
	race.pit_called[1] = true
	race.update_pit(1,1.0/60.0)
	radio.dispatch(0.0)
	check(radio.active_key=="rival_pit","a new race can call the same rival's pit entry again")

func rival_pit_cover() -> void:
	var entry := prepare_rival_pit(1,225.0)
	race.line_wetness = 0.5
	place_for_tactics(1,entry-150.0)
	race.pit_called[1] = true
	race.update_pit(1,1.0/60.0)
	radio.dispatch(0.0)
	var response := radio.body.text.to_lower()
	check(radio.active_key=="pit_strategy" and response.contains("intermediate") and radio.body.text.contains(race.driver_name(1)),
		"when conditions justify a stop, the pit wall recommends covering the rival on intermediates")
	check(response.contains("pit exit") and response.contains("uncertain"),"cover advice accounts for uncertain traffic while the rival is in the pits")
	check(radio.offer_orders and not race.pit_called[0],"cover advice offers pit orders without booking a stop")

func rival_undercut() -> void:
	var entry := prepare_rival_pit()
	place_for_tactics(0,entry+25.0)
	place_for_tactics(1,entry-145.0)
	race.pit_called[1] = true
	race.update_pit(1,1.0/60.0)
	radio.dispatch(0.0)
	check(radio.active_key=="rival_pit" and radio.body.text.to_lower().contains("undercut"),
		"a close rival entering from behind can threaten an undercut after the player passes pit entry")
	check(not radio.offer_orders and not race.pit_called[0],"an undercut warning after pit entry does not offer a stop")

func remote_pit_report() -> void:
	var entry := prepare_rival_pit()
	place_for_tactics(1,entry-150.0)
	race.hand_to_remote(1)
	race.apply_timing(1,{"stops":1})
	radio.dispatch(0.0)
	check(race.is_remote(1) and not radio.visible,"a legacy timing packet with a stop count does not imply pit entry")
	check(race.rival_pit_state(1)==null and not race.timing(1).has("pitting"),"legacy timing keeps the remote pit state unknown")
	race.apply_timing(1,{"pitting":false})
	radio.dispatch(0.0)
	check(not radio.visible,"a remote driver running on track produces no pit call")
	race.apply_timing(1,{"pitting":true})
	radio.dispatch(0.0)
	check(radio.active_key=="rival_pit" and radio.body.text.contains(race.driver_name(1)),
		"a remote driver's reported entry triggers the nearby rival call")
	check(race.rival_pit_state(1)==true and race.timing(1).get("pitting",false),"timing relays the remote driver's reported pit status")
	check(race.pit_phase[1]==0 and not race.pit_called[0],"a remote's timing report leaves physics and the driver's pit order untouched")
	radio.dismiss()
	race.apply_timing(1,{"pitting":true})
	radio.dispatch(0.0)
	check(not radio.visible,"repeated packets from the same remote stop do not repeat the call")
	race.hand_to_ai(1)
	check(race.is_ai(1) and not race.timing(1).get("pitting",true),"AI handover drops the old remote pit status")

	radio.reset()
	race.hand_to_remote(1)
	check(race.rival_pit_state(1)==null,"a new remote handover starts with an unknown pit state")
	radio.open_orders(false)
	race.apply_timing(1,{"pitting":true})
	radio.dispatch(0.0)
	check(radio.orders and radio.pending_calls.has("rival_pit"),"the rival pit call waits while the driver has the pit orders open")
	race.apply_timing(1,{"pitting":false})
	radio.dismiss()
	radio.dispatch(0.0)
	check(not radio.visible and not radio.pending_calls.has("rival_pit"),"a delayed rival pit call is discarded once the rival has rejoined")
	race.hand_to_ai(1)

func rejoin_traffic() -> void:
	race.hand_to_ai(1)
	start_race()
	go_racing(2)
	var station := pit_entry_station(2)-500.0
	place_for_tactics(0,station)
	var loss := radio.pit_loss()
	# The fixture has no recorded passes here, so the gap uses 50 m/s from place_for_tactics().
	place_for_tactics(1,station-50.0*(loss-1.0))
	var traffic := radio.rejoin()
	check(traffic.contains(race.driver_name(1)) and traffic.contains("pit exit") and not traffic.to_lower().contains("clear"),
		"a rival one second from the projected pit exit is named as rejoin traffic")
	place_for_tactics(1,station-50.0*(loss+14.0))
	check(radio.rejoin().to_lower().contains("clear"),"a large gap at the projected pit exit is reported as clear air")
	check(radio.rejoin().contains("After the stop, "+race.driver_name(1)),"the gap at the pit exit is named as the one after the stop")
	race.hand_to_remote(1)
	check(radio.rejoin().to_lower().contains("uncertain"),"an unknown remote pit state makes the rejoin forecast uncertain")
	check(not race.pit_called[0],"asking where to rejoin leaves pit orders alone")
	race.hand_to_ai(1)

func essential() -> void:
	var entry := prepare_rival_pit(0)
	check(radio.pending_calls.is_empty() and not radio.visible,"Essential skips the grid briefing")
	place_for_tactics(1,entry-150.0)
	race.pit_called[1] = true
	race.update_pit(1,1.0/60.0)
	radio.dispatch(0.0)
	check(race.pit_phase[1]==1 and not radio.visible,"Essential suppresses proactive rival calls")
	approach_pits(2)
	advance(7.0)
	check(not radio.visible and not radio.offer_orders and not race.pit_called[0],"Essential suppresses proactive strategy")
	race.notify_driver("Pit entry")
	radio.dispatch(0.0)
	check(radio.visible and radio.body.text.contains("Pit entry"),"Essential keeps the existing pit-entry call")
	race.cars[0].punctured[0] = true
	radio.observe(false)
	radio.dispatch(0.9)
	check(radio.visible and radio.body.text.to_lower().contains("puncture"),"Essential keeps urgent puncture calls even under braking")
	check(not race.pit_called[0],"a puncture call still leaves stop booking to the driver")

func finish() -> void:
	start_race()
	go_racing(race.race_laps)
	race.elapsed = 8.0
	race.clocks[0].finished_at = race.elapsed
	radio.queue_call("finish_pending","Stale strategy at the flag",Radio.PRIORITY_STRATEGY,30.0)
	race._physics_process(1.0/60.0)
	check(race.finished and radio.pending_calls.is_empty(),"the player finish clears queued calls")
	check(not radio.visible or radio.body.text!="Stale strategy at the flag","queued advice does not play after the chequered flag")

func spectating() -> void:
	race.set_spectate(true)
	start_race()
	check(radio.pending_calls.is_empty() and not radio.visible,"spectators receive no grid briefing")
	go_racing()
	race.cars[0].punctured[0] = true
	race.notify_driver("SAFETY CAR")
	race.elapsed = 7.0
	race._physics_process(1.0/60.0)
	press(race.profile.keys.radio)
	check(radio.pending_calls.is_empty() and not radio.visible,"spectators receive no radio calls or questions")
	check(race.message=="SAFETY CAR","spectators retain the race-control banner")
	go_racing(2)
	var entry := pit_entry_station(2)
	place_for_tactics(0,entry-260.0)
	place_for_tactics(1,entry-150.0)
	race.pit_called[1] = true
	race.update_pit(1,1.0/60.0)
	radio.dispatch(0.0)
	check(race.pit_phase[1]==1 and not radio.pending_calls.has("rival_pit") and not radio.visible,
		"a spectator receives no radio when a nearby rival enters the pits")
