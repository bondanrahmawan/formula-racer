extends PanelContainer

const Tyres := preload("res://src/car/tyres.gd")
const Track := preload("res://src/tracks/track.gd")
const Flags := preload("res://src/race/race_control.gd")
const PowerUnit := preload("res://src/car/power_unit.gd")
const QUESTIONS := ["Gap ahead", "Gap behind", "Tyre condition", "Weather and grip", "Check the car", "Can these tyres finish?", "Where am I losing time?", "Where would I rejoin?", "Should I box?", "Energy", "Championship", "Pit orders"]
const WHEELS := ["Front left", "Front right", "Rear left", "Rear right"]
const ORDERS := ["Close radio", "Box for soft", "Box for hard", "Box for intermediate", "Box for wet", "Stay out"]
const MODE_NAMES := ["Harvest","Balanced","Push","Qualifying"]
# The engineer calls a store below LOW_STORE of the window low, tells the driver to spend a store
# above FINAL_STORE on the last lap, and calls the store off plan beyond PLAN_MARGIN of the window.
const LOW_STORE := 0.15
const FINAL_STORE := 0.3
const PLAN_MARGIN := 0.1
const PRIORITY_ROUTINE := 0
const PRIORITY_STRATEGY := 1
const PRIORITY_LEGACY := 2
# A warning about the car goes ahead of the calls above. Only a yellow flag or a puncture, and a
# red flag even over those, cuts in on a call already playing. Nothing cuts in on an answer.
const PRIORITY_WARNING := 3
const PRIORITY_URGENT := 4
const PRIORITY_RED_FLAG := 5
const PRIORITY_DIRECT := 6
# A card stays up as long as its message takes to say: VOICE_LEAD seconds plus one second for each
# VOICE_RATE letters, and never under CALL_TIME. CALL_GAP seconds of quiet follow it.
const CALL_TIME := 5.0
const VOICE_LEAD := 0.5
const VOICE_RATE := 10.5
const CALL_GAP := 1.0
const FADE := 0.15
# A call cut off before this share of it was heard is said again, if still true within REPEAT_WAIT
# seconds. These calls describe a moment that has passed by then.
const HEARD := 0.5
const REPEAT_WAIT := 20.0
const MOMENTARY := ["opening","pit_entry","override"]
const HEAVY_BRAKING := 0.6
# The card grows upwards from BOTTOM, just above the marker for a car on the left, which starts at y 292.
const LEFT := 24.0
const BOTTOM := 288.0
const SAMPLE_INTERVAL := 1.0
const GAP_TREND_INTERVAL := 4.0
const PIT_ADVICE_FROM := -1000.0
const PIT_ORDER_LEAD_TIME := 4.0
const PIT_BATTLE_GAP := 5.0
const PIT_BATTLE_COOLDOWN := 20.0
enum PitReason { NONE, CONDITIONS, DAMAGE, WEAR }
var race: Node
var header := Label.new()
var pit_context := Label.new()
var body := Label.new()
var shortcuts := Label.new()
var selecting := false
var orders := false
var offer_orders := false
var selected := 0
var expires := 0.0
var shown_at := 0.0
# No call but an urgent one starts before this; closing the radio clears it.
var quiet_until := 0.0
var fade := 1.0
var next_order_refresh := 0.0
var using_pad := false
var voice := ""
var speaking := false
# The click and tone of the radio opening, just before the engineer speaks.
const TrackAudio := preload("res://src/race/track_audio.gd")
var chirp := AudioStreamPlayer.new()
# On Windows the engine's own speech holds up the game for a tenth of a second or more each
# time it speaks or stops, so the engineer speaks through a helper process fed one line at a
# time: "volume<TAB>text" speaks, a line without a tab stops. The helper ends when the game
# closes its input. The game writes UTF-8; Windows PowerShell would read its input in the
# console's code page and turn "ü" and "é" into other characters, so the helper reads UTF-8.
const HELPER := "Add-Type -AssemblyName System.Speech;$s=New-Object System.Speech.Synthesis.SpeechSynthesizer;$v=$s.GetInstalledVoices()|Where-Object{$_.Enabled -and $_.VoiceInfo.Culture.Name -like 'en*'}|Select-Object -First 1;if($v){$s.SelectVoice($v.VoiceInfo.Name)};$r=New-Object IO.StreamReader([Console]::OpenStandardInput(),(New-Object Text.UTF8Encoding $false));while(($l=$r.ReadLine()) -ne $null){$s.SpeakAsyncCancelAll();$p=$l.Split([char]9,2);if($p.Count -eq 2){$s.Volume=[int]$p[0];[void]$s.SpeakAsync($p[1])}}"
var helper := {}
var was_flat := false
var lap_ok := false
var lap_conditions := -1
var references := {}
var pace_reply := ""
var radio_time := 0.0
var next_sample := 0.0
var next_routine := 0.0
var pending_calls: Dictionary = {}
var active_key := ""
var active_priority := PRIORITY_DIRECT
# The queued call now playing; empty for an answer to the driver.
var active_call: Dictionary = {}
var position_seen := 0
var position_stable := 0
# The rival a waiting start-of-lap call names, -1 with none, and whether it is ahead.
var lap_rival := -1
var lap_rival_ahead := false
var gap_ahead_time := 0.0
var gap_behind_time := 0.0
var gap_rivals := Vector2i(-1,-1)
var gap_values := Vector2.ZERO
var line_compound := -1
var next_line_compound := -1
var stint_stops := 0
var wear_called := false
var wear_forecast_called := false
var hot_since := -1.0
var heat_called := false
var pit_window := -1
var pit_reason := PitReason.NONE
var pit_compound := -1
var pit_flag := -1
var pit_recommends_stop := false
var pit_cover_rival := -1
var recent_pit_rival := -1
var next_pit_battle := 0.0
# The projected championship place last said, or the one at the first line crossing; 0 before it.
var championship_place := 0

func _ready() -> void:
	# In line with the other cards on the left.
	position.x = LEFT
	resized.connect(func() -> void: position.y = BOTTOM-size.y)
	custom_minimum_size.x = 380
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#10151cb8")
	style.border_color = Color("#ffcb64")
	style.border_width_left = 3
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	add_child(column)
	add_child(chirp)
	column.add_child(header)
	column.add_child(pit_context)
	column.add_child(body)
	column.add_child(shortcuts)
	header.add_theme_color_override("font_color",Color("#ffcb64"))
	header.add_theme_font_size_override("font_size",15)
	for label in [pit_context,shortcuts]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size",15)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# The card's inside width, so the first message is not measured in a column one letter wide.
	column.custom_minimum_size.x = custom_minimum_size.x-style.content_margin_left-style.content_margin_right
	for label in [pit_context,body,shortcuts]: label.custom_minimum_size.x = column.custom_minimum_size.x
	body.add_theme_font_size_override("font_size",18)
	if DisplayServer.get_name()!="headless" and OS.get_name()=="Windows":
		helper = OS.execute_with_pipe("powershell.exe",["-NoProfile","-NonInteractive","-ExecutionPolicy","Bypass","-Command",HELPER],false)
	if not helper_running() and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("en")
		if not voices.is_empty(): voice = voices[0]
	hide()

func helper_running() -> bool:
	return not helper.is_empty() and OS.is_process_running(int(helper.pid))

func _exit_tree() -> void:
	if helper.is_empty(): return
	var pipe: FileAccess = helper.stdio
	pipe.close()
	if OS.is_process_running(int(helper.pid)): OS.kill(int(helper.pid))
	helper = {}

# Speaks the text, or stops speaking when volume is 0.
func speak(text: String, volume: int) -> void:
	speaking = volume>0
	if speaking and DisplayServer.get_name()!="headless":
		if chirp.stream==null: chirp.stream = TrackAudio.stream("radio")
		chirp.volume_db = linear_to_db(volume*0.004)
		chirp.play()
	if helper_running():
		var pipe: FileAccess = helper.stdio
		pipe.store_string(("%d\t%s\n" % [volume,text.replace("\n"," ").replace("\t"," ")]) if volume>0 else "stop\n")
		pipe.flush()
	elif not voice.is_empty():
		if volume>0: DisplayServer.tts_speak(text,voice,volume,1.0,1.0,0,true)
		else: DisplayServer.tts_stop()

var next_incident := 0.0
var engine_warned := false
var wet_warned := false

func mechanical_warning(car) -> void:
	if car.engine_heat>=0.35 and not engine_warned:
		engine_warned = true
		queue_call("engine_temp","Engine overheating. Lift early and reduce throttle.",PRIORITY_WARNING,18.0)
	elif car.engine_heat<0.2: engine_warned = false
	var stage := 2 if car.brake_wear>=0.75 else (1 if car.brake_wear>=0.35 else 0)
	if stage>car.brake_warning:
		car.brake_warning = stage
		queue_call("disc_wear","Brakes critical. Coast before braking." if stage==2 else "Brake wear rising. Lift earlier to cool the discs.",PRIORITY_WARNING,18.0)

# A part that failed by itself. A failed engine ends the race, which race.gd announces.
func fault_call(kind: int) -> void:
	match kind:
		race.Fault.COOLING: queue_call("fault","Cooling leak. Lift early to keep the engine alive.",PRIORITY_WARNING,18.0)
		race.Fault.ERS: queue_call("fault","Electric power has failed. You have the engine alone.",PRIORITY_WARNING,18.0)
		race.Fault.BRAKES:
			# This call takes the place of the first one about worn brakes.
			race.cars[0].brake_warning = maxi(race.cars[0].brake_warning,1)
			queue_call("fault","Brakes are failing. Brake earlier and let them cool.",PRIORITY_WARNING,18.0)

func read_road(ahead: int) -> void:
	var car = race.cars[0]
	var pooling: bool = car.wheel_water[0]>0.6 or car.wheel_water[1]>0.6
	if pooling and race.line_wetness<0.55 and not wet_warned:
		wet_warned = true
		queue_call("pool","Standing water off line. Stay on the dry path.",PRIORITY_STRATEGY,5)
	if ahead<0 or radio_time<next_incident: return
	var rival = race.cars[ahead]
	var gap: float = rival.s-car.s
	if gap<=0 or gap>100 or race.pit_phase[ahead]!=0: return
	var note := ""
	if race.clocks[ahead].off_time>0.15: note = " ran wide. Watch the rejoin."
	elif absf(rival.body_slip)>0.18: note = " sliding ahead. Leave room."
	elif rival.brake_heat>0.85 and rival.brake_pedal>0.3: note = " braking hard ahead. Look for the exit."
	elif rival.average_wear()>car.average_wear()+0.28: note = " has older tyres. Set up the exit."
	if note!="":
		next_incident = radio_time+20
		queue_call("opening",race.driver_name(ahead)+note,PRIORITY_STRATEGY,3)

func reset() -> void:
	next_incident = 0.0
	engine_warned = false
	wet_warned = false
	dismiss()
	pending_calls.clear()
	radio_time = 0.0
	next_sample = 0.0
	next_routine = 0.0
	position_seen = 0
	position_stable = 0
	lap_rival = -1
	lap_rival_ahead = false
	reset_gap_trend()
	line_compound = -1
	next_line_compound = -1
	stint_stops = 0
	wear_called = false
	wear_forecast_called = false
	hot_since = -1.0
	heat_called = false
	pit_window = -1
	pit_reason = PitReason.NONE
	pit_compound = -1
	pit_flag = -1
	pit_recommends_stop = false
	pit_cover_rival = -1
	recent_pit_rival = -1
	next_pit_battle = 0.0
	championship_place = 0
	references.clear()
	lap_ok = false
	was_flat = false
	pace_reply = ""
	selected = 0

func dismiss() -> void:
	selecting = false
	if orders: selected = 0
	orders = false
	offer_orders = false
	active_key = ""
	active_priority = PRIORITY_DIRECT
	active_call = {}
	quiet_until = 0.0
	if speaking: speak("",0)
	hide()

func _process(dt: float) -> void:
	if not visible: return
	fade = minf(1.0,fade+dt/FADE)
	modulate.a = 1.0 if selecting else minf(fade,clampf((expires-radio_time)/FADE,0.0,1.0))
	if selecting and orders and race.elapsed>=next_order_refresh:
		refresh_pit_context()
	elif not selecting and radio_time>=expires:
		offer_orders = false
		hide()

func refresh_pit_context() -> void:
	next_order_refresh = race.elapsed+0.5
	var summary := pit_summary()
	if pit_context.text!=summary: pit_context.text = summary

func update_shortcuts() -> void:
	shortcuts.visible = selecting or offer_orders
	if selecting:
		if using_pad:
			shortcuts.text = "D-pad ↑ / ↓  Move  ·  A  Select  ·  B  Close"
		else:
			var move := "↑ / ↓" if race.profile.keys.radio in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT] else "[ / ]"
			shortcuts.text = "%s  Move  ·  Enter  Select  ·  %s  Close" % [move,race.profile.binding_name("keys","radio")]
	elif offer_orders:
		if using_pad and active_priority<PRIORITY_DIRECT:
			shortcuts.text = "%s  Pit stop" % race.profile.binding_name("pads","pit")
		else:
			shortcuts.text = ("A" if using_pad else "Enter")+"  Pit orders"

func show_choices() -> void:
	var items := ORDERS if orders else QUESTIONS
	var lines := PackedStringArray()
	for k in range(maxi(0,selected-1),mini(items.size(),selected+2)):
		lines.append(("›  " if k==selected else "    ")+str(items[k]))
	header.text = "PIT ORDERS" if orders else "TEAM RADIO"
	pit_context.visible = orders
	if orders: refresh_pit_context()
	body.text = "\n".join(lines)
	update_shortcuts()
	reset_size()
	modulate.a = 1.0
	show()

func handle(event: InputEvent) -> bool:
	var key := 0
	var pad_button := -1
	if event is InputEventKey and event.pressed:
		key = event.physical_keycode if event.physical_keycode!=0 else event.keycode
	elif event is InputEventJoypadButton and event.pressed:
		pad_button = event.button_index
	var was_using_pad := using_pad
	if key!=0: using_pad = false
	elif pad_button>=0 or (event is InputEventJoypadMotion and absf(event.axis_value)>0.5): using_pad = true
	if visible and was_using_pad!=using_pad: update_shortcuts()
	var toggle := event.is_action_pressed("key_radio") or event.is_action_pressed("pad_radio")
	var confirm := key in [KEY_ENTER,KEY_KP_ENTER] or pad_button==JOY_BUTTON_A
	if visible and offer_orders and confirm and (pad_button!=JOY_BUTTON_A or active_priority==PRIORITY_DIRECT):
		open_orders(using_pad)
		return true
	if selecting and confirm:
		selecting = false
		if orders:
			var choice := selected
			selected = 0
			orders = false
			if choice==0: dismiss()
			else: say(order(choice))
		elif selected==QUESTIONS.size()-1:
			open_orders(using_pad)
		else:
			offer_orders = selected in [7,8]
			say(answer(selected))
		return true
	if selecting:
		if pad_button==JOY_BUTTON_B:
			dismiss()
			return true
		var step := 0
		if key==KEY_UP or pad_button==JOY_BUTTON_DPAD_UP or (key==KEY_BRACKETLEFT and not toggle): step = -1
		if key==KEY_DOWN or pad_button==JOY_BUTTON_DPAD_DOWN or (key==KEY_BRACKETRIGHT and not toggle): step = 1
		if step!=0:
			selected = posmod(selected+step,ORDERS.size() if orders else QUESTIONS.size())
			show_choices()
			return true
	if not toggle: return false
	if visible and (selecting or active_priority==PRIORITY_DIRECT): dismiss()
	else:
		dismiss()
		selecting = true
		orders = false
		show_choices()
	return true

func open_orders(pad_mode: bool) -> void:
	using_pad = pad_mode
	selecting = true
	orders = true
	offer_orders = false
	selected = 0
	show_choices()

func say(message: String) -> void:
	show_call(message,PRIORITY_DIRECT,"")

func show_call(message: String, priority: int, key: String) -> void:
	# An answer replaces the driver's menu at once; the engineer's own calls fade in.
	fade = 1.0 if priority==PRIORITY_DIRECT else 0.0
	modulate.a = fade
	selecting = false
	active_call = {}
	active_priority = priority
	active_key = key
	header.text = "RACE ENGINEER"
	pit_context.hide()
	body.text = message
	update_shortcuts()
	shown_at = radio_time
	expires = radio_time+maxf(CALL_TIME,VOICE_LEAD+race.speech_text(message).length()/VOICE_RATE)
	quiet_until = expires+CALL_GAP
	reset_size()
	show()
	speak_message(message)

func frequency() -> int:
	return int(race.profile.options.get("radio_frequency",1))

func queue_call(key: String, message: String, priority: int, lifetime: float, pit_offer := false) -> void:
	if pending_calls.has(key) and pending_calls[key].message==message and pending_calls[key].expires>radio_time: return
	if visible and active_key==key and body.text==message and expires>radio_time: return
	pending_calls[key] = {"message":message,"priority":priority,"expires":radio_time+lifetime,"pit_offer":pit_offer}

func dispatch(brake: float) -> void:
	if pending_calls.is_empty(): return
	var enabled := frequency()>0
	var occupied := visible and radio_time<expires
	var best := ""
	var priority := -1
	for key: String in pending_calls.keys():
		var call: Dictionary = pending_calls[key]
		var rank: int = call.priority
		if call.expires<=radio_time or (not enabled and rank<PRIORITY_LEGACY):
			pending_calls.erase(key)
			continue
		if selecting or (occupied and rank<=active_priority): continue
		if rank<PRIORITY_URGENT and (occupied or radio_time<quiet_until): continue
		if rank<PRIORITY_WARNING and brake>=HEAVY_BRAKING: continue
		if rank==PRIORITY_ROUTINE and radio_time<next_routine and not call.get("repeated",false): continue
		if rank<=priority: continue
		if not call_current(key):
			pending_calls.erase(key)
			continue
		best = key
		priority = rank
	if best.is_empty(): return
	var call: Dictionary = pending_calls[best]
	pending_calls.erase(best)
	if occupied: keep_cut_call(best)
	if best=="championship":
		# The order can change while the call waits, so it is worded when it is said.
		var projection := championship_news()
		if projection.is_empty(): return
		call.message = championship_line(projection)
		championship_place = projection.place
	if priority<=PRIORITY_STRATEGY and best!="grid":
		next_routine = radio_time+(12.0 if frequency()>=2 else 20.0)
	offer_orders = call.pit_offer and race.can_order_pit() and not race.pit_called[0]
	using_pad = race.hud.using_pad
	show_call(call.message,priority,best)
	active_call = call

# Puts the call that `cutter` is about to cut off back in the queue, unless most of it was heard,
# newer news of the same kind is waiting, or the cutter makes it out of date.
func keep_cut_call(cutter: String) -> void:
	if active_call.is_empty() or active_key==cutter or active_key in MOMENTARY or pending_calls.has(active_key): return
	if radio_time-shown_at>=HEARD*(expires-shown_at): return
	if cutter=="puncture" and active_key in ["pit_strategy","tyre_wear","tyre_heat"]: return
	# The projected place counts as not said yet.
	if active_key=="championship": championship_place = -1
	var call := active_call.duplicate()
	call.expires = radio_time+REPEAT_WAIT
	call.repeated = true
	pending_calls[active_key] = call

# Whether a waiting call is still true. Calls wait for the braking zone, the cooldown and other
# calls, and the order can change meanwhile.
func call_current(key: String) -> bool:
	match key:
		"gap_ahead": return is_neighbour(gap_rivals.x,true)
		"gap_behind": return is_neighbour(gap_rivals.y,false)
		"position": return race.ordered_grid().find(0)+1==position_stable
		"lap":
			if pending_calls[key].get("penalty",false):
				if race.control.state!=Flags.GREEN or not is_neighbour(lap_rival,lap_rival_ahead): return false
				var target := penalty_target(lap_rival,lap_rival_ahead)
				if target.is_empty(): return false
				pending_calls[key].message = ("Final lap. " if race.clocks[0].lap==race.race_laps else "")+target
				return true
			if lap_rival<0 or is_neighbour(lap_rival,lap_rival_ahead): return true
			if race.clocks[0].lap!=race.race_laps: return false
			# The final lap is still worth calling without the rival.
			lap_rival = -1
			pending_calls[key].message = "Final lap. Bring it home."
		"grid": return race.countdown>0
		"override": return race.override_offer>=0.0
		"pit_strategy":
			if pit_cover_rival>=0 and not rival_pit_relevant(pit_cover_rival):
				pit_window = -1
				return false
			return pit_approaching()
		"rival_pit": return rival_pit_relevant(recent_pit_rival)
	return true

func tick(dt: float, brake: float) -> void:
	radio_time += dt
	if race.countdown<=0 and race.elapsed>=6.0 and radio_time>=next_sample:
		next_sample = radio_time+SAMPLE_INTERVAL
		if frequency()>0:
			sample_tactics()
			sample_tyres()
			sample_strategy()
	if visible and offer_orders and active_priority<PRIORITY_DIRECT:
		if not race.can_order_pit() or race.pit_called[0] or (active_key=="pit_strategy" and race.track.pit_approach(race.cars[0].s)>=10.0):
			offer_orders = false
			update_shortcuts()
	dispatch(brake)

func grid_plan() -> void:
	if frequency()==0 or race.countdown<=0: return
	var compound: int = race.cars[0].compound
	line_compound = race.suited_tyre(Tyres.SOFT)
	var plan := "%s tyres. Watch how the line develops." % Tyres.NAMES[compound]
	if not race.tyre_suits(compound):
		plan = "%s fitted. Expect less grip at launch." % Tyres.NAMES[compound]
	elif Tyres.is_slick(compound):
		var stint := Tyres.estimated_laps(compound)
		# The laps already done: none at the start, some at a restart after a red flag.
		var done: int = race.clocks[0].lap
		if race.race_laps-done<=stint: plan = "%s tyres. Aim for a no-stop." % Tyres.NAMES[compound]
		else: plan = "%s tyres. Plan to box around lap %d." % [Tyres.NAMES[compound],done+stint]
	queue_call("grid",plan,PRIORITY_ROUTINE,5.0)

func race_finished(position: int) -> void:
	pending_calls.clear()
	if frequency()==0 or race.clocks[0].finished_at<0: return
	var feedback := "P%d at the flag." % position
	var gained: int = race.start_place-position
	if gained>0: feedback += " Up %d %s." % [gained,"place" if gained==1 else "places"]
	speak_message(feedback)

func rain_changed() -> void:
	if frequency()==0: return
	var call := "Rain starting. Watch the grip." if race.wet else "Rain stopping. The line will dry first."
	queue_call("rain",call,PRIORITY_ROUTINE,12.0)

func reset_gap_trend() -> void:
	gap_rivals = Vector2i(-1,-1)
	gap_ahead_time = radio_time
	gap_behind_time = radio_time
	pending_calls.erase("gap_ahead")
	pending_calls.erase("gap_behind")

func sample_tactics() -> void:
	if race.pit_phase[0]>0 or race.control.state!=Flags.GREEN:
		reset_gap_trend()
		pending_calls.erase("position")
		position_seen = 0
		position_stable = 0
		return
	var grid: Array = race.ordered_grid()
	var index := grid.find(0)
	var rivals := Vector2i(nearest_running_neighbour(grid,index,-1),nearest_running_neighbour(grid,index,1))
	read_road(rivals.x)
	var suppress_position := radio_time<next_pit_battle or rival_still_pitting(recent_pit_rival)
	if suppress_position:
		position_seen = 0
		position_stable = 0
	else:
		sample_position(index+1,rivals)
	# Keep a pending gap valid only while that driver is still the nearest car on that side.
	var ahead_changed := rivals.x!=gap_rivals.x
	var behind_changed := rivals.y!=gap_rivals.y
	if ahead_changed: pending_calls.erase("gap_ahead")
	if behind_changed: pending_calls.erase("gap_behind")
	var ahead_due := not ahead_changed and radio_time-gap_ahead_time>=GAP_TREND_INTERVAL
	var behind_due := not behind_changed and radio_time-gap_behind_time>=GAP_TREND_INTERVAL
	if not ahead_changed and not behind_changed and not ahead_due and not behind_due: return
	if behind_changed or behind_due:
		var behind_gap := absf(signed_gap(rivals.y)) if rivals.y>=0 else 0.0
		if behind_due and rivals.y>=0 and behind_gap<=3.0 and gap_values.y-behind_gap>=0.35:
			queue_call("gap_behind","%s is closing, %.1f seconds behind." % [race.driver_name(rivals.y),behind_gap],PRIORITY_ROUTINE,7.0)
		gap_rivals.y = rivals.y
		gap_values.y = behind_gap
		gap_behind_time = radio_time
	if ahead_changed or ahead_due:
		var ahead_gap := absf(signed_gap(rivals.x)) if rivals.x>=0 else 0.0
		if ahead_due and rivals.x>=0 and ahead_gap<=5.0 and gap_values.x-ahead_gap>=0.35:
			queue_call("gap_ahead","You're closing on %s, %.1f seconds ahead." % [race.driver_name(rivals.x),ahead_gap],PRIORITY_ROUTINE,7.0)
		elif ahead_due and frequency()>=2 and rivals.x>=0 and ahead_gap<=5.0 and ahead_gap-gap_values.x>=0.35:
			queue_call("gap_ahead","%s is pulling away, %.1f seconds ahead." % [race.driver_name(rivals.x),ahead_gap],PRIORITY_ROUTINE,7.0)
		gap_rivals.x = rivals.x
		gap_values.x = ahead_gap
		gap_ahead_time = radio_time

func sample_position(place: int, rivals: Vector2i) -> void:
	if position_stable==0: position_stable = place
	if place!=position_seen: pending_calls.erase("position")
	var gained := place<position_stable
	var rival := rivals.y if gained else rivals.x
	# A car off the track keeps the progress it had when it left, so the order can swap two cars
	# that have not passed each other. Wait until the rival is on that side on the road too.
	var passed := rival<0 or on_side(rival,not gained)
	if place!=position_stable and place==position_seen and passed:
		var direction := "Up to" if gained else "Now"
		var message := "%s P%d." % [direction,place]
		if rival>=0:
			var gap := absf(signed_gap(rival))
			if gap<=5.0: message += " %s is %.1f seconds %s." % [race.driver_name(rival),gap,"behind" if gained else "ahead"]
		queue_call("position",message,PRIORITY_ROUTINE,8.0)
		position_stable = place
	position_seen = place

func running_neighbour(grid: Array, index: int) -> int:
	if index<0 or index>=grid.size(): return -1
	var rival: int = grid[index]
	return rival if not race.clocks[rival].out_of_race() and not rival_still_pitting(rival) else -1

func nearest_running_neighbour(grid: Array, index: int, step: int) -> int:
	for place in range(index+step,grid.size() if step>0 else -1,step):
		var rival := running_neighbour(grid,place)
		if rival>=0: return rival
	return -1

# Whether the rival is ahead of the player, or behind, on the road.
func on_side(rival: int, ahead: bool) -> bool:
	return (race.cars[rival].s>race.cars[0].s)==ahead

# Whether the rival is the nearest running car on that side, in the order and on the road.
func is_neighbour(rival: int, ahead: bool) -> bool:
	if rival<0: return false
	var grid: Array = race.ordered_grid()
	return nearest_running_neighbour(grid,grid.find(0),-1 if ahead else 1)==rival and on_side(rival,ahead)

func rival_still_pitting(i: int) -> bool:
	if i<=0 or race.clocks[i].out_of_race(): return false
	var pitting: Variant = race.rival_pit_state(i)
	return pitting is bool and pitting

func rival_pit_relevant(i: int) -> bool:
	return rival_still_pitting(i) and race.can_order_pit() and not race.pit_called[0] \
		and race.control.state==Flags.GREEN and not race.control.yellow_at(race.cars[0].s) \
		and race.clocks[0].lap<race.race_laps \
		and not race.cars[0].punctured.has(true)

func rival_pitting(i: int) -> void:
	if frequency()==0 or radio_time<next_pit_battle or not rival_pit_relevant(i): return
	if absf(signed_gap(i))>PIT_BATTLE_GAP: return
	var grid: Array = race.ordered_grid()
	var player_place := grid.find(0)
	var rival_place := grid.find(i)
	var ahead := rival_place<player_place
	var step := -1 if ahead else 1
	for place in range(player_place+step,rival_place,step):
		if running_neighbour(grid,place)>=0: return
	recent_pit_rival = i
	next_pit_battle = radio_time+PIT_BATTLE_COOLDOWN
	pending_calls.erase("gap_ahead" if ahead else "gap_behind")
	pending_calls.erase("position")
	if pit_approaching(): sample_strategy(i)
	var car = race.cars[0]
	if pit_recommends_stop and pit_window==pit_window_at(race.track.pit_approach(car.s)): return
	pending_calls.erase("pit_strategy")
	var report := "%s has pitted. Watch the gap."
	if race.tyre_suits(car.compound) and stop_reason(recommended_compound())==PitReason.NONE:
		report = "%s pits ahead. Push if the track is clear." if ahead else "%s pits behind. Build the gap to cover the undercut."
	queue_call("rival_pit",report % race.driver_name(i),PRIORITY_STRATEGY,8.0)

func sample_tyres() -> void:
	var car = race.cars[0]
	var clock = race.clocks[0]
	if clock.stops!=stint_stops:
		stint_stops = clock.stops
		wear_called = false
		wear_forecast_called = false
		hot_since = -1.0
		heat_called = false
		pending_calls.erase("tyre_wear")
		pending_calls.erase("tyre_heat")
	sample_crossover()
	if race.pit_phase[0]>0 or car.punctured.has(true): return
	if not wear_called:
		var wheel: int = car.wear.find(Array(car.wear).max())
		var worn: float = car.wear[wheel]
		if worn>=Tyres.CLIFF-0.10:
			wear_called = true
			pending_calls.erase("tyre_wear")
			queue_call("tyre_wear","%s down to %d percent tread. Keep it smooth." % [WHEELS[wheel],roundi(100.0*(1.0-worn))],PRIORITY_ROUTINE,14.0)
		elif not wear_forecast_called and race.tyre_metres[0]>=race.track.length_m*0.5 and projected_wear()>=Tyres.CLIFF+0.15:
			wear_forecast_called = true
			queue_call("tyre_wear","At this rate the %s will fade before the flag." % WHEELS[wheel].to_lower(),PRIORITY_ROUTINE,14.0)
	var hot: int = car.tyre_temp.find(Array(car.tyre_temp).max())
	if car.tyre_temp[hot]<Tyres.WINDOW[car.compound].y+Tyres.HOT_WEAR_SPAN:
		hot_since = -1.0
		heat_called = false
		pending_calls.erase("tyre_heat")
	elif hot_since<0.0:
		hot_since = radio_time
	elif not heat_called and radio_time-hot_since>=5.0:
		heat_called = true
		queue_call("tyre_heat","%s overheating. Ease off to cool it." % WHEELS[hot],PRIORITY_ROUTINE,10.0)

func forecast_line_water(seconds: float) -> float:
	var rate: float = 1.0/race.RAIN_SOAK if race.wet else -1.0/race.DRY_LINE
	return clampf(race.line_wetness+rate*seconds,0.0,1.0)

static func tyre_call_name(compound: int) -> String:
	return "Slicks" if Tyres.is_slick(compound) else Tyres.NAMES[compound]+" tyres"

func sample_crossover() -> void:
	var suited: int = race.suited_tyre(Tyres.SOFT)
	var next := Tyres.suited(forecast_line_water(10.0))
	if race.pit_phase[0]==0 and not pit_approaching():
		if suited!=line_compound and not race.tyre_suits(race.cars[0].compound):
			pending_calls.erase("crossover_soon")
			queue_call("crossover","%s suit the line now." % tyre_call_name(suited),PRIORITY_STRATEGY,12.0,race.clocks[0].lap<race.race_laps)
		elif next!=next_line_compound and next!=suited:
			queue_call("crossover_soon","%s could suit the line soon." % tyre_call_name(next),PRIORITY_ROUTINE,8.0)
	else:
		pending_calls.erase("crossover_soon")
	if race.pit_phase[0]>0 or race.tyre_suits(race.cars[0].compound): pending_calls.erase("crossover")
	line_compound = suited
	next_line_compound = next

func pit_approaching() -> bool:
	if not race.can_order_pit() or race.pit_called[0] or race.clocks[0].lap>=race.race_laps: return false
	var car = race.cars[0]
	var approach: float = race.track.pit_approach(car.s)
	var latest: float = race.PIT_ENTRY_TRIGGER-PIT_ORDER_LEAD_TIME*maxf(25.0,car.speed)
	return approach>=PIT_ADVICE_FROM and approach<=latest

func pit_window_at(approach: float) -> int:
	return roundi((race.cars[0].s-approach-Track.LINE-race.track.pit_from)/race.track.length_m)

func sample_strategy(cover_rival := -1) -> void:
	if frequency()==0 or not pit_approaching(): return
	var car = race.cars[0]
	if car.punctured.has(true): return
	var approach: float = race.track.pit_approach(car.s)
	var compound := recommended_compound()
	var reason := stop_reason(compound)
	if reason==PitReason.NONE:
		pit_reason = reason
		pit_recommends_stop = false
		pending_calls.erase("pit_strategy")
		return
	var window := pit_window_at(approach)
	var flag: int = Flags.GREEN if race.control.ending else race.control.state
	if window==pit_window and reason==pit_reason and compound==pit_compound and flag==pit_flag:
		if cover_rival>=0 and pit_recommends_stop and pending_calls.has("pit_strategy"):
			queue_strategy_stop(compound,reason,cover_rival)
		return
	pit_window = window
	pit_reason = reason
	pit_compound = compound
	pit_flag = flag
	pit_cover_rival = -1
	pending_calls.erase("pit_strategy")
	pit_recommends_stop = stop_is_worthwhile(reason,compound)
	if not pit_recommends_stop:
		if frequency()>=2: queue_call("pit_strategy","Stay out this lap. A stop would cost more than the wear.",PRIORITY_STRATEGY,10.0)
		return
	queue_strategy_stop(compound,reason,cover_rival)

func queue_strategy_stop(compound: int, reason: PitReason, cover_rival: int) -> void:
	pending_calls.erase("crossover")
	pending_calls.erase("rival_pit")
	pit_cover_rival = cover_rival
	var why := stop_reason_message(reason,compound)
	if cover_rival>=0:
		why = "Cover %s's stop." % race.driver_name(cover_rival)
	queue_call("pit_strategy","Box for %s. %s %s" % [Tyres.NAMES[compound].to_lower(),why,rejoin_context()],PRIORITY_STRATEGY,10.0,true)

# Results and the podium already identify the recipient. Keep the driving HUD closed.
func announce_driver_of_the_day(driver: int) -> void:
	speak_message("You've won Driver of the Day. Great drive!" if driver==0 else
		"Driver of the Day goes to %s." % race.driver_name(driver))

func speak_message(message: String) -> void:
	var volume := roundi(100*float(race.profile.options.radio_volume))
	if volume>0: speak(race.speech_text(message),volume)

func order(choice: int) -> String:
	if race.pit_phase[0]>0: return "Already in the pit lane."
	if choice==5:
		if not race.can_order_pit(): return "Pit orders are unavailable."
		race.pit_called[0] = false
		return "Stay out. No stop booked."
	var compound := choice-1
	if not race.book_pit(compound): return "Pit orders are unavailable."
	return pit_confirmation(compound)

func pit_confirmation(compound: int) -> String:
	var message := "Box for %s." % Tyres.NAMES[compound].to_lower()
	if frequency()>0: message += " "+rejoin_context()
	return message

func pit_summary() -> String:
	var car = race.cars[0]
	var wear := roundi(clampf(float(Array(car.wear).max()),0.0,1.0)*100.0)
	var tyre_status := "%s fitted · %d%% wear on worst tyre" % [Tyres.NAMES[car.compound],wear]
	if car.punctured.has(true): tyre_status += " · Puncture"
	var water: float = race.line_wetness
	var road := "Wet" if water>=Tyres.STANDING_WATER else ("Damp" if water>0.05 else "Dry")
	if race.wet: road += " · Rain falling"
	elif race.wetness>0.05: road += " · Drying"
	return "%s\nRacing line · %s\nRecommended if pitting · %s" % [tyre_status,road,Tyres.NAMES[recommended_compound()]]

func answer(question: int) -> String:
	var car = race.cars[0]
	match question:
		0,1: return gap_report(question==0)
		2:
			if car.punctured.has(true): return flat_report()
			var wheel: int = car.wear.find(Array(car.wear).max())
			var window: Vector2 = Tyres.WINDOW[car.compound]
			var hot: int = car.tyre_temp.find(Array(car.tyre_temp).max())
			var cold: int = car.tyre_temp.find(Array(car.tyre_temp).min())
			var heat := "Temperatures in range."
			if car.tyre_temp[hot]>window.y: heat = WHEELS[hot]+" is hot."
			elif car.tyre_temp[cold]<window.x: heat = WHEELS[cold]+" is cold."
			return "%s Most worn is %s, %d percent tread remaining." % [heat,WHEELS[wheel].to_lower(),roundi((1.0-car.wear[wheel])*100)]
		3:
			var surface := "Rain falling." if race.wet else "No rain."
			if not race.wet and race.wetness>race.line_wetness+0.05: surface = "Line drying. Wetter off line."
			var want: int = race.suited_tyre(Tyres.SOFT)
			return surface+" "+("Slicks suit the line." if Tyres.is_slick(want) else Tyres.NAMES[want]+" tyres suit the line.")
		4: return damage_report()
		5:
			if car.punctured.has(true): return flat_report()
			if projected_wear()<0: return "Too early on this set to predict tyre life."
			var wheel: int = car.wear.find(Array(car.wear).max())
			if projected_wear()>=Tyres.CLIFF: return WHEELS[wheel]+" is likely to lose grip before the flag at this wear rate."
			return "Wear is on target to finish on this set."
		6: return pace_reply if pace_reply!="" else "Need a clean flying lap in matching conditions for a pace comparison."
		7: return rejoin()
		8: return strategy()
		9: return energy_report()
		10: return championship_report()
	return ""

func flat_report() -> String:
	return WHEELS[race.cars[0].punctured.find(true)]+" puncture. "+("New tyres at this stop." if race.pit_phase[0]>0 else "Box for tyres.")

func damage_report() -> String:
	var car = race.cars[0]
	var faults := PackedStringArray()
	if car.punctured.has(true): faults.append(flat_report())
	if car.engine_heat>=0.35: faults.append("Engine overheating.")
	if car.front_wing>=race.WING_CHANGE_FROM: faults.append("Front wing damaged. Replacement adds seven seconds.")
	elif car.front_wing>0: faults.append("Minor front wing damage.")
	if car.rear_wing>0: faults.append("Rear wing damaged.")
	if car.floor_damage>0: faults.append("Floor damaged.")
	if Array(car.suspension).max()>0: faults.append(WHEELS[car.suspension.find(Array(car.suspension).max())]+" suspension damaged.")
	if car.cooling>0: faults.append("Cooling damaged.")
	if car.power_unit!=null and not car.ers_working(): faults.append("No electric power.")
	if car.brake_wear>=0.35: faults.append("Brakes worn.")
	return "No damage detected." if faults.is_empty() else " ".join(faults)

func remaining() -> float:
	return maxf(0,Track.LINE+race.race_laps*race.track.length_m-race.cars[0].s)

func projected_wear() -> float:
	var distance: float = race.tyre_metres[0]
	if distance<race.track.length_m*0.25: return -1
	var worn: float = Array(race.cars[0].wear).max()
	return worn*(1.0+remaining()/distance)

func conditions() -> int:
	return race.cars[0].compound*4+Tyres.suited(race.line_wetness)

func observe(outside: bool) -> void:
	var flat: bool = race.cars[0].punctured.has(true)
	if flat and not was_flat:
		pending_calls.erase("pit_strategy")
		pending_calls.erase("tyre_wear")
		pending_calls.erase("tyre_heat")
		queue_call("puncture",flat_report(),PRIORITY_URGENT,20.0,true)
	elif not flat and was_flat:
		pending_calls.erase("puncture")
	was_flat = flat
	if outside or race.pit_phase[0]>0 or race.control.state!=Flags.GREEN or conditions()!=lap_conditions:
		lap_ok = false
		pace_reply = ""

func sector_crossed(sector: int) -> void:
	if not lap_ok or not references.has(lap_conditions): return
	var clock = race.clocks[0]
	if not clock.valid: return
	var best: PackedFloat32Array = references[lap_conditions]
	var diff: float = clock.sectors[sector]-best[sector]
	if absf(diff)<0.05: pace_reply = "Sector %d matches your reference." % [sector+1]
	else: pace_reply = "Sector %d, %.1f seconds %s than your best comparable lap." % [sector+1,absf(diff),"slower" if diff>0 else "faster"]

func lap_crossed() -> void:
	var clock = race.clocks[0]
	var clean_lap: bool = lap_ok and clock.last_was_valid
	if lap_ok and clock.last_was_valid and clock.lap>2:
		var start: float = Track.LINE+(clock.lap-2)*race.track.length_m
		var splits: Vector2 = race.track.sector_splits
		var sectors := PackedFloat32Array()
		var previous: float = clock.lap_start-clock.last_lap
		for fraction: float in [splits.x,splits.y]:
			var crossing: float = race.time_at(race.passes[0],start+fraction*race.track.length_m,race.GAP_BIN)
			if not is_finite(crossing): break
			sectors.append(crossing-previous)
			previous = crossing
		if sectors.size()==2:
			sectors.append(clock.lap_start-previous)
			var speeds := PackedFloat32Array()
			for end_fraction: float in [splits.x,splits.y,1.0]:
				var end: float = start+end_fraction*race.track.length_m-10.0
				var t0: float = race.time_at(race.passes[0],end-80.0,race.GAP_BIN)
				var t1: float = race.time_at(race.passes[0],end,race.GAP_BIN)
				speeds.append(288.0/(t1-t0) if t1>t0 else NAN)
			if references.has(lap_conditions):
				var best: PackedFloat32Array = references[lap_conditions]
				var worst := 0
				for i in range(1,3):
					if sectors[i]-best[i]>sectors[worst]-best[worst]: worst = i
				var loss := sectors[worst]-best[worst]
				pace_reply = "Previous lap matched or beat your reference in every sector." if loss<0.05 else "Previous lap, sector %d cost you %.1f seconds against your best comparable lap." % [worst+1,loss]
				if loss>=0.05 and best[4+worst]-speeds[worst]>=3.0:
					pace_reply += " About %d kilometres per hour slower at the sector end." % roundi(best[4+worst]-speeds[worst])
			if not references.has(lap_conditions) or clock.last_lap<float(references[lap_conditions][3]):
				sectors.append(clock.last_lap)
				sectors.append_array(speeds)
				references[lap_conditions] = sectors
	lap_conditions = conditions()
	lap_ok = race.pit_phase[0]==0 and race.control.state==Flags.GREEN
	var energy_called := energy_call()
	if frequency()>0 and (not energy_called or clock.lap==race.race_laps): lap_objective(clean_lap)
	championship_call()

# The projected championship: always with two laps to go, and with detailed radio at any line
# crossing where the projected place has changed.
func championship_call() -> void:
	if frequency()==0 or race.clocks[0].lap<=1 or race.clocks[0].lap>race.race_laps: return
	var projection := championship_news()
	if projection.is_empty(): return
	if race.clocks[0].lap==race.race_laps-1: queue_call("championship",championship_line(projection),PRIORITY_STRATEGY,20.0)
	elif frequency()>=2: queue_call("championship",championship_line(projection),PRIORITY_ROUTINE,18.0)

# The projected championship now; empty when there is nothing new to say about it.
func championship_news() -> Dictionary:
	var projection: Dictionary = race.projected_championship(race.ordered_grid())
	if projection.is_empty(): return projection
	if championship_place==0: championship_place = projection.place
	if projection.place==championship_place and race.clocks[0].lap!=race.race_laps-1: return {}
	return projection

func championship_line(projection: Dictionary) -> String:
	return "As it stands, P%d in the championship, %s." % [projection.place,championship_margin(projection.lead,projection.rival)]

func championship_margin(lead: int, rival: String) -> String:
	if lead==0: return "level on points with %s" % rival
	return "%d %s %s %s" % [absi(lead),"point" if absi(lead)==1 else "points","ahead of" if lead>0 else "behind",rival]

func championship_report() -> String:
	var projection: Dictionary = race.projected_championship(race.ordered_grid())
	if projection.is_empty(): return "This race doesn't count towards a championship."
	var report := "As it stands, P%d in the championship on %d points, %s." % [projection.place,projection.points,championship_margin(projection.lead,projection.rival)]
	if projection.has("team_place"):
		report += " Team P%d on %d points, %s." % [projection.team_place,projection.team_points,championship_margin(projection.team_lead,projection.team_rival)]
	return report

func penalty_changed() -> void:
	if frequency()==0 or race.control.state!=Flags.GREEN or race.pit_phase[0]!=0 or race.clocks[0].out_of_race(): return
	var grid: Array = race.ordered_grid()
	var spot := grid.find(0)
	queue_penalty_target(running_neighbour(grid,spot-1),running_neighbour(grid,spot+1))

func queue_penalty_target(ahead: int, behind: int) -> bool:
	for rival in [behind,ahead]:
		if rival<0: continue
		var target := penalty_target(rival,rival==ahead)
		if target.is_empty(): continue
		lap_rival = rival
		lap_rival_ahead = rival==ahead
		var final: bool = race.clocks[0].lap==race.race_laps
		queue_call("lap",("Final lap. " if final else "")+target,PRIORITY_STRATEGY,10.0)
		if pending_calls.has("lap"): pending_calls.lap.penalty = true
		return true
	return false

func lap_objective(clean_lap: bool) -> void:
	var clock = race.clocks[0]
	if clock.lap>race.race_laps or race.pit_phase[0]>0: return
	var final: bool = clock.lap==race.race_laps
	lap_rival = -1
	if not lap_ok:
		if final: queue_call("lap","Final lap. Hold position under caution.",PRIORITY_STRATEGY,12.0)
		return
	if not final and (clock.lap<=1 or race.elapsed<6.0): return
	var grid: Array = race.ordered_grid()
	var spot := grid.find(0)
	var ahead := running_neighbour(grid,spot-1)
	var behind := running_neighbour(grid,spot+1)
	var goal := ""
	if queue_penalty_target(ahead,behind): return
	if behind>=0 and absf(signed_gap(behind))<1.5:
		goal = "Keep %s behind you." % race.driver_name(behind)
		lap_rival = behind
		lap_rival_ahead = false
	elif ahead>=0 and absf(signed_gap(ahead))<4.0:
		goal = "Target %s ahead." % race.driver_name(ahead)
		lap_rival = ahead
		lap_rival_ahead = true
	elif final:
		goal = "Bring it home."
	elif clean_lap and clock.lap>2 and frequency()>=2:
		if absf(clock.last_lap-clock.session_best)<0.001: goal = "Best lap so far. Keep that pace."
		elif pace_reply.begins_with("Previous lap"): goal = pace_reply.get_slice(". ",0).trim_suffix(".")+"."
	elif projected_wear()>Tyres.CLIFF:
		goal = "Look after the tyres this lap. Wear is building."
	elif spot==0 and clock.lap==2:
		goal = "You're leading. Aim for a clean lap."
	if final: queue_call("lap","Final lap. "+goal,PRIORITY_STRATEGY,12.0)
	elif not goal.is_empty(): queue_call("lap",goal,PRIORITY_ROUTINE,9.0)

# The hybrid's store, mode and plan, and whether Override is on offer.
func energy_report() -> String:
	var car = race.cars[0]
	var unit = car.power_unit
	if unit==null: return "This car runs without the hybrid."
	var report := "Store %d percent, %s mode." % [roundi(unit.charge()*100.0),MODE_NAMES[unit.mode]]
	if car.map_value>=0.0 and unit.mode!=PowerUnit.Mode.QUALIFYING:
		var off: float = (unit.stored-car.map_target)/PowerUnit.STORE_WINDOW
		if off>PLAN_MARGIN: report += " Above plan. Push mode would spend it."
		elif off<-PLAN_MARGIN: report += " Below plan. Harvest mode would build it back."
		else: report += " On plan."
	if race.override_offer>=0.0: report += " Override available."
	return report

# At the line: on the last lap, use the whole store; on any other, a low store calls for Harvest.
func energy_call() -> bool:
	var unit = race.cars[0].power_unit
	if unit==null or race.control.state!=Flags.GREEN or race.pit_phase[0]>0 or race.clocks[0].lap>race.race_laps: return false
	if race.clocks[0].lap==race.race_laps:
		if unit.charge()>FINAL_STORE and unit.mode!=PowerUnit.Mode.QUALIFYING:
			queue_call("energy","Last lap. Qualifying mode, use the whole store.",PRIORITY_LEGACY,12.0)
			return true
	elif unit.charge()<LOW_STORE and unit.mode in [PowerUnit.Mode.BALANCED,PowerUnit.Mode.PUSH]:
		queue_call("energy","Store low, %d percent. Harvest this lap." % roundi(unit.charge()*100.0),PRIORITY_LEGACY,12.0)
		return true
	return false

# Said when the player is offered Manual Override for the next straight.
func override_offered() -> void:
	queue_call("override","Override available.",PRIORITY_LEGACY,5.0)

# Added to the safety car and VSC calls: a car not harvesting is told to fill its store.
func caution_note() -> String:
	var unit = race.cars[0].power_unit
	if unit==null or unit.mode==PowerUnit.Mode.HARVEST: return ""
	return " Harvest mode, fill the store."

func signed_gap(i: int, physical := false, from_car := 0) -> float:
	var player = race.cars[from_car]
	var rival = race.cars[i]
	var distance: float = rival.s-player.s
	if physical:
		var length: float = race.track.length_m
		distance = wrapf(distance,-length*0.5,length*0.5)
	var ahead := distance>=0.0
	var leader := i if ahead else from_car
	var follower := from_car if ahead else i
	var station: float = race.cars[leader].s-absf(distance)
	var then: float = race.time_at(race.passes[leader],station,race.GAP_BIN)
	var seconds: float = race.elapsed-then if is_finite(then) and then>0 else absf(distance)/maxf(8.0,race.cars[follower].speed)
	return seconds if ahead else -seconds

func penalty_target(i: int, ahead: bool) -> String:
	var difference: float = race.clocks[0].penalty-race.clocks[i].penalty
	if difference==0 or absf(race.cars[i].s-race.cars[0].s)>=race.track.length_m*0.5: return ""
	var gap := absf(signed_gap(i))
	var name: String = race.driver_name(i)
	if not ahead and difference>0:
		if gap<=difference:
			return "Penalties cost us %.1f seconds. Gain another %.1f seconds on %s." % [difference,difference-gap+0.1,name]
		return "%.1f seconds clear of %s after penalties." % [gap-difference,name]
	if ahead and difference<0:
		if gap< -difference: return "Stay within %.1f seconds of %s to beat them on penalties." % [-difference,name]
		return "Close by %.1f seconds to beat %s on penalties." % [gap+difference+0.1,name]
	return ""

func gap_report(ahead: bool) -> String:
	var grid: Array = race.ordered_grid()
	var index := grid.find(0)+(-1 if ahead else 1)
	if index<0: return "You are leading."
	if index>=grid.size(): return "No running car behind."
	var rival: int = grid[index]
	if race.clocks[rival].out_of_race(): return "Car ahead has finished." if ahead else "No running car behind."
	var gap := absf(signed_gap(rival))
	var report := "%s, %.1f seconds %s." % [race.driver_name(rival),gap,"ahead" if ahead else "behind"]
	var target := penalty_target(rival,ahead)
	if not target.is_empty(): return report+" "+target
	var mark: float = minf(race.cars[0].s,race.cars[rival].s)-race.track.length_m*0.25
	var t0: float = race.time_at(race.passes[0],mark,race.GAP_BIN)
	var t1: float = race.time_at(race.passes[rival],mark,race.GAP_BIN)
	if is_finite(t0) and is_finite(t1) and minf(t0,t1)>0:
		var change := gap-absf(t1-t0)
		if absf(change)>0.15 and (t0>t1)==ahead:
			report += " Gap %s by %.1f." % ["opening" if change>0 else "closing",absf(change)]
	return report

func pit_loss(i := 0) -> float:
	var track = race.track
	var box: float = race.box_of(i)
	var span: float = track.pit_length()
	var loss: float = race.PIT_SERVICE
	if race.cars[i].front_wing>=race.WING_CHANGE_FROM: loss += race.WING_CHANGE
	# Compare traversing the same stretch, including braking on approach and acceleration out of the box.
	var d := -100.0
	while d<span:
		var metres := minf(5.0,span-d)
		var mid := d+metres*0.5
		var s: float = Track.LINE+track.pit_from+mid
		var normal := maxf(5.0,race.control.rival_speed(s,track.target_speed(s)))
		var limit := sqrt(Track.PIT_SPEED**2+22.0*maxf(0.0,track.pit_limit_start()-mid))
		if track.pit_route!=null:
			if mid>track.pit_limit_end(): limit = sqrt(Track.PIT_SPEED**2+16.0*(mid-track.pit_limit_end()))
			limit = minf(limit,track.pit_route.speed_at(mid))
		limit = minf(limit,track.pit_bend_speed(mid))
		if mid<box: limit = minf(limit,sqrt(9.0*maxf(0.2,box-mid)))
		else: limit = minf(limit,sqrt(11.0*maxf(0.2,mid-box)))
		# Where the lane has its own path, it can be shorter or longer than the road beside it.
		var driven: float = track.pit_ahead(s-metres*0.5,s+metres*0.5)
		loss += driven/minf(normal,limit)-metres/normal
		d += metres
	return loss

func rejoin_projection(loss: float) -> Dictionary:
	var place := 1
	var nearest := -1
	var margin := INF
	var uncertain := false
	for i in range(1,race.cars.size()):
		if race.clocks[i].finished_at>=0:
			place += 1
			continue
		if not race.clocks[i].retired.is_empty() or not race.cars[i].visible: continue
		var pitting: Variant = race.rival_pit_state(i)
		if not pitting is bool or pitting:
			uncertain = true
			continue
		var after := signed_gap(i)+loss
		if after>=0: place += 1
		# A lapped car can still be alongside at the exit.
		var exit_gap := signed_gap(i,true)+loss
		if absf(exit_gap)<absf(margin):
			margin = exit_gap
			nearest = i
	return {"place":place,"nearest":nearest,"margin":margin,"uncertain":uncertain}

func rejoin_context() -> String:
	return rejoin_message(rejoin_projection(pit_loss()))

func rejoin_message(projection: Dictionary) -> String:
	var nearest: int = projection.nearest
	var margin: float = projection.margin
	if nearest>=0 and absf(margin)<3.0: return "Watch for %s at pit exit." % race.driver_name(nearest)
	if projection.uncertain: return "Pit exit traffic is uncertain."
	if nearest<0: return "Clear rejoin expected."
	return "Clear air expected. After the stop, %s %.0f seconds %s." % [race.driver_name(nearest),absf(margin),"ahead" if margin>0.0 else "behind"]

func rejoin() -> String:
	if race.pit_phase[0]>0: return "Already in the pit lane."
	var loss := pit_loss()
	var projection := rejoin_projection(loss)
	var report := "Estimated pit loss %.0f seconds. %s" % [loss,rejoin_message(projection)]
	if not projection.uncertain and absf(projection.margin)>=3.0:
		report += " Likely P%d if rivals stay out." % projection.place
	return report

# Compare the remaining running time on this set with a fresh set using
# the grip-to-speed relationship from the rival pace model.
func wear_saving(compound: int) -> float:
	var car = race.cars[0]
	var distance: float = race.tyre_metres[0]
	if distance<race.track.length_m*0.25: return 0
	var laps := remaining()/float(race.track.length_m)
	var lap_seconds: float = race.track.estimate_lap()
	var saving := 0.0
	for k in range(8):
		var progress := remaining()*(k+0.5)/8.0
		var old_grip := 0.0
		var new_grip := 0.0
		for wear: float in car.wear:
			var rate := wear/distance
			old_grip += 1.0-car.wear_loss(minf(1,wear+rate*progress))
			new_grip += 1.0-car.wear_loss(minf(1,rate*progress*Tyres.WEAR[compound]/Tyres.WEAR[car.compound]))
		old_grip *= Tyres.road_grip(car.compound,race.line_wetness)/4.0
		new_grip *= Tyres.road_grip(compound,race.line_wetness)/4.0
		saving += (1.0/sqrt(old_grip)-1.0/sqrt(new_grip))*laps*lap_seconds/8.0
	return saving

func recommended_slick() -> int:
	return Tyres.HARD if remaining()>race.track.length_m*Tyres.estimated_laps(Tyres.SOFT) else Tyres.SOFT

func recommended_compound() -> int:
	var slick := recommended_slick()
	var car = race.cars[0]
	var approach: float = race.track.pit_approach(car.s)
	if race.countdown<=0 and race.pit_phase[0]==0 and approach>=PIT_ADVICE_FROM and approach<10.0:
		var arrival: float = maxf(0.0,-approach)/maxf(40.0,car.speed)+race.box_of(0)/Track.PIT_SPEED+race.PIT_SERVICE
		return Tyres.suited(forecast_line_water(arrival),slick)
	return race.suited_tyre(slick)

static func same_road_compound(a: int, b: int) -> bool:
	return a==b or (Tyres.is_slick(a) and Tyres.is_slick(b))

func stop_reason(compound: int) -> PitReason:
	var car = race.cars[0]
	if not same_road_compound(car.compound,compound): return PitReason.CONDITIONS
	if car.front_wing>=race.WING_CHANGE_FROM: return PitReason.DAMAGE
	if projected_wear()>=Tyres.CLIFF: return PitReason.WEAR
	return PitReason.NONE

func stop_is_worthwhile(reason: PitReason, compound: int) -> bool:
	match reason:
		PitReason.CONDITIONS,PitReason.DAMAGE: return true
		PitReason.WEAR: return wear_saving(compound)>pit_loss()
	return false

func stop_reason_message(reason: PitReason, compound: int) -> String:
	match reason:
		PitReason.CONDITIONS:
			if race.tyre_suits(compound): return "The line has changed."
			return "The line is getting wetter." if race.wet else "The line is drying."
		PitReason.DAMAGE: return "We'll replace the front wing."
		PitReason.WEAR:
			if not race.control.ending:
				if race.control.state==Flags.VSC: return "Cheaper under the VSC."
				if race.control.state==Flags.SAFETY_CAR: return "Cheaper under the safety car."
			return "Fresh tyres should recover the pit time."
	return ""

func strategy() -> String:
	if race.pit_phase[0]>0: return "Already committed to this stop."
	var car = race.cars[0]
	if car.punctured.has(true): return flat_report()
	if race.clocks[0].lap>=race.race_laps: return "Stay out. This is the final lap."
	var compound := recommended_compound()
	var reason := stop_reason(compound)
	if reason==PitReason.NONE: return "Stay out for now. No stop needed this lap."
	if not stop_is_worthwhile(reason,compound): return "Stay out. Wear is costing grip, but a stop is likely to cost more."
	return "%s Box for %s. %s" % [stop_reason_message(reason,compound),Tyres.NAMES[compound].to_lower(),rejoin()]
