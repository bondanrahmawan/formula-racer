extends PanelContainer

const Tyres := preload("res://src/car/tyres.gd")
const Track := preload("res://src/tracks/track.gd")
const Flags := preload("res://src/race/race_control.gd")
const PowerUnit := preload("res://src/car/power_unit.gd")
const QUESTIONS := ["Gap ahead", "Gap behind", "Tyre condition", "Weather and grip", "Check the car", "Can these tyres finish?", "Where am I losing time?", "Where would I rejoin?", "Should I box?", "Energy", "Pit orders"]
const WHEELS := ["Front left", "Front right", "Rear left", "Rear right"]
const ORDERS := ["Close radio", "Box for soft", "Box for hard", "Box for intermediate", "Box for wet", "Stay out"]
const MODE_NAMES := ["Harvest","Balanced","Push","Qualifying"]
# The engineer calls a store below LOW_STORE of the window low, tells the driver to spend a store
# above FINAL_STORE on the last lap, and calls the store off plan beyond PLAN_MARGIN of the window.
const LOW_STORE := 0.15
const FINAL_STORE := 0.3
const PLAN_MARGIN := 0.1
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
var next_order_refresh := 0.0
var using_pad := false
var voice := ""
var speaking := false
# On Windows the engine's own speech holds up the game for a tenth of a second or more each
# time it speaks or stops, so the engineer speaks through a helper process fed one line at a
# time: "volume<TAB>text" speaks, a line without a tab stops. The helper ends when the game
# closes its input.
const HELPER := "Add-Type -AssemblyName System.Speech;$s=New-Object System.Speech.Synthesis.SpeechSynthesizer;$v=$s.GetInstalledVoices()|Where-Object{$_.Enabled -and $_.VoiceInfo.Culture.Name -like 'en*'}|Select-Object -First 1;if($v){$s.SelectVoice($v.VoiceInfo.Name)};while(($l=[Console]::In.ReadLine()) -ne $null){$s.SpeakAsyncCancelAll();$p=$l.Split([char]9,2);if($p.Count -eq 2){$s.Volume=[int]$p[0];[void]$s.SpeakAsync($p[1])}}"
var helper := {}
var was_flat := false
var lap_ok := false
var lap_conditions := -1
var references := {}
var pace_reply := ""

func _ready() -> void:
	position = Vector2(26,246)
	custom_minimum_size.x = 380
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#10151cf5")
	style.border_color = Color("#ffcb64")
	style.border_width_left = 3
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	add_child(column)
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
	if helper_running():
		var pipe: FileAccess = helper.stdio
		pipe.store_string(("%d\t%s\n" % [volume,text.replace("\n"," ").replace("\t"," ")]) if volume>0 else "stop\n")
		pipe.flush()
	elif not voice.is_empty():
		if volume>0: DisplayServer.tts_speak(text,voice,volume,1.0,1.0,0,true)
		else: DisplayServer.tts_stop()

func reset() -> void:
	dismiss()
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
	if speaking: speak("",0)
	hide()

func _process(_dt: float) -> void:
	if not visible: return
	if selecting and orders and race.elapsed>=next_order_refresh:
		refresh_pit_context()
	elif not selecting and race.elapsed>=expires:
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
	if visible and offer_orders and confirm:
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
	if visible: dismiss()
	else:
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
	selecting = false
	header.text = "RACE ENGINEER"
	pit_context.hide()
	body.text = message
	update_shortcuts()
	expires = race.elapsed+maxf(5.0,message.length()/12.0)
	reset_size()
	show()
	speak_message(message)

# Results and the podium already identify the recipient. Keep the driving HUD closed.
func announce_driver_of_the_day(driver: int) -> void:
	speak_message("You've won Driver of the Day. Great drive!" if driver==0 else
		"Driver of the Day goes to %s." % race.driver_name(driver))

func speak_message(message: String) -> void:
	var volume := roundi(100*float(race.profile.options.radio_volume))
	if volume>0: speak(message,volume)

func order(choice: int) -> String:
	if race.pit_phase[0]>0: return "Already in the pit lane."
	if choice==5:
		if not race.can_order_pit(): return "Pit orders are unavailable."
		race.pit_called[0] = false
		return "Stay out. No stop booked."
	var compound := choice-1
	if not race.book_pit(compound): return "Pit orders are unavailable."
	return "Box for %s." % Tyres.NAMES[compound].to_lower()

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
	return ""

func flat_report() -> String:
	return WHEELS[race.cars[0].punctured.find(true)]+" puncture. "+("New tyres at this stop." if race.pit_phase[0]>0 else "Box for tyres.")

func damage_report() -> String:
	var car = race.cars[0]
	var faults := PackedStringArray()
	if car.punctured.has(true): faults.append(flat_report())
	if car.engine_heat>0.75: faults.append("Engine overheating.")
	if car.front_wing>=race.WING_CHANGE_FROM: faults.append("Front wing damaged. Replacement adds seven seconds.")
	elif car.front_wing>0: faults.append("Minor front wing damage.")
	if car.rear_wing>0: faults.append("Rear wing damaged.")
	if car.floor_damage>0: faults.append("Floor damaged.")
	if Array(car.suspension).max()>0: faults.append(WHEELS[car.suspension.find(Array(car.suspension).max())]+" suspension damaged.")
	if car.cooling>0: faults.append("Cooling damaged.")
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
		offer_orders = false
		say(flat_report())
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
				pace_reply = "Last lap matched or beat your reference in every sector." if loss<0.05 else "Last lap, sector %d cost you %.1f seconds against your best comparable lap." % [worst+1,loss]
				if loss>=0.05 and best[4+worst]-speeds[worst]>=3.0:
					pace_reply += " About %d kilometres per hour slower at the sector end." % roundi(best[4+worst]-speeds[worst])
			if not references.has(lap_conditions) or clock.last_lap<float(references[lap_conditions][3]):
				sectors.append(clock.last_lap)
				sectors.append_array(speeds)
				references[lap_conditions] = sectors
	lap_conditions = conditions()
	lap_ok = race.pit_phase[0]==0 and race.control.state==Flags.GREEN
	energy_call()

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
func energy_call() -> void:
	var unit = race.cars[0].power_unit
	if unit==null or selecting or race.control.state!=Flags.GREEN or race.pit_phase[0]>0: return
	if race.clocks[0].lap==race.race_laps:
		if unit.charge()>FINAL_STORE and unit.mode!=PowerUnit.Mode.QUALIFYING:
			say("Last lap. Qualifying mode, use the whole store.")
	elif unit.charge()<LOW_STORE and unit.mode in [PowerUnit.Mode.BALANCED,PowerUnit.Mode.PUSH]:
		say("Store low, %d percent. Harvest this lap." % roundi(unit.charge()*100.0))

# Said when the player is offered Manual Override for the next straight.
func override_offered() -> void:
	if selecting: return
	offer_orders = false
	say("Override available.")

# Added to the safety car and VSC calls: a car not harvesting is told to fill its store.
func caution_note() -> String:
	var unit = race.cars[0].power_unit
	if unit==null or unit.mode==PowerUnit.Mode.HARVEST: return ""
	return " Harvest mode, fill the store."

func signed_gap(i: int) -> float:
	var player = race.cars[0]
	var rival = race.cars[i]
	var ahead: bool = rival.s>=player.s
	var leader := i if ahead else 0
	var follower := 0 if ahead else i
	var station: float = race.cars[follower].s
	var then: float = race.time_at(race.passes[leader],station,race.GAP_BIN)
	var seconds: float = race.elapsed-then if is_finite(then) and then>0 else absf(rival.s-player.s)/maxf(8.0,race.cars[follower].speed)
	return seconds if ahead else -seconds

func gap_report(ahead: bool) -> String:
	var grid: Array = race.ordered_grid()
	var index := grid.find(0)+(-1 if ahead else 1)
	if index<0: return "You are leading."
	if index>=grid.size(): return "No running car behind."
	var rival: int = grid[index]
	if race.clocks[rival].out_of_race(): return "Car ahead has finished." if ahead else "No running car behind."
	var gap := absf(signed_gap(rival))
	var report := "%s, %.1f seconds %s." % [race.driver_name(rival),gap,"ahead" if ahead else "behind"]
	var mark: float = minf(race.cars[0].s,race.cars[rival].s)-race.track.length_m*0.25
	var t0: float = race.time_at(race.passes[0],mark,race.GAP_BIN)
	var t1: float = race.time_at(race.passes[rival],mark,race.GAP_BIN)
	if is_finite(t0) and is_finite(t1) and minf(t0,t1)>0:
		var change := gap-absf(t1-t0)
		if absf(change)>0.15 and (t0>t1)==ahead:
			report += " Gap %s by %.1f." % ["opening" if change>0 else "closing",absf(change)]
	return report

func pit_loss() -> float:
	var track = race.track
	var box: float = race.box_of(0)
	var span: float = track.pit_length()
	var loss: float = race.PIT_SERVICE
	if race.cars[0].front_wing>=race.WING_CHANGE_FROM: loss += race.WING_CHANGE
	# Compare traversing the same stretch, including braking on approach and acceleration out of the box.
	var d := -100.0
	while d<span:
		var metres := minf(5.0,span-d)
		var mid := d+metres*0.5
		var s: float = Track.LINE+track.pit_from+mid
		var normal := maxf(5.0,race.control.rival_speed(s,track.target_speed(s)))
		var limit := sqrt(Track.PIT_SPEED**2+22.0*maxf(0.0,track.pit_taper-mid))
		if mid<box: limit = minf(limit,sqrt(9.0*maxf(0.2,box-mid)))
		else: limit = minf(limit,sqrt(11.0*maxf(0.2,mid-box)))
		loss += metres/minf(normal,limit)-metres/normal
		d += metres
	return loss

func rejoin() -> String:
	if race.pit_phase[0]>0: return "Already in the pit lane."
	var loss := pit_loss()
	var place := 1
	var nearest := -1
	var margin := INF
	for i in range(1,race.cars.size()):
		if race.clocks[i].finished_at>=0:
			place += 1
			continue
		if not race.clocks[i].retired.is_empty() or not race.cars[i].visible: continue
		var after := signed_gap(i)+loss
		if after>=0: place += 1
		if absf(after)<absf(margin):
			margin = after
			nearest = i
	var report := "Estimated pit loss %.0f seconds." % loss
	if nearest<0: return report+" Clear rejoin."
	if absf(margin)<3.0: return report+" Close at pit exit with "+race.driver_name(nearest)+"."
	return report+" Likely P%d, %s %s if they stay out." % [place,"behind" if margin>0 else "ahead of",race.driver_name(nearest)]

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

func recommended_compound() -> int:
	var slick := Tyres.HARD if remaining()>race.track.length_m*Tyres.estimated_laps(Tyres.SOFT) else Tyres.SOFT
	return race.suited_tyre(slick)

func strategy() -> String:
	if race.pit_phase[0]>0: return "Already committed to this stop."
	var car = race.cars[0]
	var compound := recommended_compound()
	if car.punctured.has(true): return flat_report()
	if remaining()<race.track.length_m and race.clocks[0].lap>=race.race_laps: return "Stay out. This is the final lap."
	var reason := ""
	if not race.tyre_suits(car.compound): reason = "Track conditions have changed."
	elif car.front_wing>=race.WING_CHANGE_FROM: reason = "We can replace the front wing."
	elif projected_wear()>Tyres.CLIFF:
		if wear_saving(compound)>pit_loss(): reason = "Fresh tyres should recover the pit time."
		else: return "Stay out. Wear is costing grip, but a stop is likely to cost more."
	if reason=="": return "Stay out for now. No stop needed this lap."
	return "%s Box for %s. %s" % [reason,Tyres.NAMES[compound].to_lower(),rejoin()]
