extends SceneTree

# All mutations and reads happen in the same frame. An order computed earlier in
# a physics step may already be obsolete by the time the HUD or results need it.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failures += 1

# Original uncached classification, including index tie breaks and sprint distance.
func expected_order() -> Array[int]:
	var order: Array[int] = []
	for i in range(1 if race.mode in ["trial","qualify","school"] else race.cars.size()):
		order.append(i)
	order.sort_custom(func(a: int,b: int) -> bool:
		var left := race.clocks[a]
		var right := race.clocks[b]
		if left.finished_at>=0 and right.finished_at>=0:
			var ta := left.finished_at+left.penalty
			var tb := right.finished_at+right.penalty
			return ta<tb if ta!=tb else a<b
		if left.finished_at>=0 or right.finished_at>=0: return left.finished_at>=0
		if left.retired.is_empty()!=right.retired.is_empty(): return left.retired.is_empty()
		var da := race.cars[a].s
		var db := race.cars[b].s
		if race.mode!="sprint":
			da = left.classified_distance(da,Track.LINE,race.track.length_m)
			db = right.classified_distance(db,Track.LINE,race.track.length_m)
		return da>db if da!=db else a<b
	)
	return order

func compare(label: String) -> void:
	var expected := expected_order()
	var actual := race.ordered_grid()
	check(actual==expected,"%s %s expected %s, got %s" % [race.mode,label,expected,actual])
	var second := race.ordered_grid()
	actual.clear()
	check(second==expected and race.ordered_grid()==expected,label+" callers own their returned arrays")

func classifications(size: int) -> void:
	race.profile.options.grid_size = size
	race.configure_grid()
	race.reset_grid()
	check(race.cars.size()==size and race.clocks.size()==size,"resize grid to %d" % size)
	for i in range(size):
		race.cars[i].s = Track.LINE+100.0
		race.clocks[i].last_legal = Track.LINE+200.0
		race.clocks[i].next_gate = 2
	compare("distance ties")
	race.cars[1].s += 50.0
	compare("position changed")
	race.clocks[1].last_legal = Track.LINE+25.0
	compare("last legal position changed")
	for mode in ["sprint","trial","qualify","school","race"]:
		race.mode = mode
		compare("mode changed")
	race.clocks[1].last_legal = race.cars[1].s
	compare("back on track")
	race.clocks[1].next_gate = 0
	compare("gate limits progress")
	race.clocks[1].next_gate = 2
	race.clocks[1].retired = "engine"
	compare("retirement")
	race.clocks[0].retired = "accident"
	compare("retired cars by distance")
	race.clocks[1].retired = ""
	race.clocks[1].finished_at = 83.0
	compare("first finish")
	race.clocks[0].retired = ""
	race.clocks[0].finished_at = 85.0
	compare("two finishers")
	race.clocks[1].penalty = 2.0
	compare("adjusted time tie")
	race.clocks[1].penalty = 5.0
	compare("penalty")
	race.clocks[0].finished_at = 90.0
	compare("reclassified finish")

func watch_rows(label: String) -> void:
	race.refresh_hud()
	var rows := PackedStringArray()
	var order := expected_order()
	for k in range(order.size()):
		var i := order[k]
		var clock := race.clocks[i]
		var suffix := "   OUT" if not clock.retired.is_empty() else "   FLAG" if clock.finished_at>=0 else ""
		rows.append("%s%2d   %s%s" % ["›  " if i==race.watch_car else "    ",k+1,race.driver_name(i).to_upper(),suffix])
	check(race.hud.gap_label.visible and race.hud.gap_label.text=="\n".join(rows),label+" spectator rows")

func spectator_hud() -> void:
	race.reset_grid()
	race.hud.visible = true
	race.set_spectate(true)
	race.grid_intro = 0.0
	race.countdown = 0.0
	race.elapsed = 2.0
	watch_rows("initial")
	race.watch_car = 1
	watch_rows("moved marker")
	race.set_shown_name(1,"Mira")
	watch_rows("renamed driver")
	race.clocks[2].retired = "engine"
	watch_rows("retired")
	race.clocks[3].finished_at = 100.0
	watch_rows("flag")
	race.clocks[1].lap = 2
	race.clocks[1].penalty = 3.0
	race.cars[1].speed = 50.0
	race.cars[1].gear = 5
	race.elapsed = 3.25
	race.message = "Yellow flag"
	race.message_until = 5.0
	watch_rows("dynamic fields")
	var hud := race.hud
	check(hud.race_label.text.contains("LAP 2 /") and hud.condition_label.text.contains("PENALTY +3 S"),"lap and penalty refresh")
	check(hud.clock_label.text==Profile.clock_time(race.elapsed) and hud.record_label.text=="MIRA" and hud.signal_label.text==race.message,"time, name and banner refresh")
	check(hud.speed_label.text=="180" and hud.gear_label.text=="5","speed and gear refresh")
	race.set_spectate(false)
	race.refresh_hud()
	check(not hud.gap_label.visible,"driving hides the spectator panel before gaps start")
	race.set_spectate(true)
	watch_rows("restored after driving")
	race.set_shown_name(1,"")
	watch_rows("restored team name")

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://offline_standings_%d_%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	race.profile.persist = false
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.laps = 3
	race.profile.options.grid_size = 2
	race.start_rng.seed = 42
	root.add_child(race)
	race.random_faults = false
	race.start_session("race")
	for size in [2,6,11,6]: classifications(size)
	spectator_hud()
	print("FAILURES ",failures)
	race.queue_free()
	quit(1 if failures else 0)
