extends SceneTree

# Each championship races every circuit once in its own order: the draw, the save and reload, a
# season saved before orders were drawn, the pages that name the next round, and a new order when
# a season ends or is replaced. Only scratch files are saved.
# godot --headless --path . --quit-after 3000 -s tests/season_order.gd
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const FINISH := [0,1,2,3,4,5,6,7,8,9,10]
var race: Race
var failures := 0
var file := "user://season_order_%d.cfg" % Time.get_ticks_usec()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func every_circuit_once(order: Array) -> bool:
	return order.size()==Profile.SEASON.size() and Profile.SEASON.all(func(id: String) -> bool: return order.count(id)==1)

func reload() -> Profile:
	var profile := Profile.new()
	profile.file = file
	profile.load_driver()
	return profile

func remove_files() -> void:
	for suffix in ["",".bak",".new",".bak.new"]:
		if FileAccess.file_exists(file+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))

func write_championship(values: Dictionary) -> void:
	remove_files()
	var cfg := ConfigFile.new()
	for key: String in values: cfg.set_value("championship",key,values[key])
	cfg.save(file)

func labels() -> String:
	return "\n".join(race.menu.column.find_children("*","Label",true,false).map(func(label: Label) -> String: return label.text))

func check_draw() -> void:
	var profile := Profile.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var complete := true
	var openers := {}
	var closers := {}
	var repeats := 0
	for draw in range(2000):
		var last: String = profile.season_order[-1]
		profile.draw_season_order(last,rng)
		complete = complete and every_circuit_once(profile.season_order)
		openers[profile.season_order[0]] = true
		closers[profile.season_order[-1]] = true
		if profile.season_order[0]==last: repeats += 1
	check(complete,"2000 draws each hold all 25 circuits once")
	check(repeats==0,"no season opens where the last one ended")
	check(openers.size()==Profile.SEASON.size() and closers.size()==Profile.SEASON.size(),"every circuit can open and close a season")
	var other := Profile.new()
	profile.draw_season_order()
	other.draw_season_order()
	check(profile.season_order!=other.season_order,"two championships draw different orders")

func check_saves() -> void:
	remove_files()
	var fresh := reload()
	check(every_circuit_once(fresh.season_order) and fresh.season_order!=Profile.SEASON,"a new driver's first championship has a drawn order")
	check(reload().season_order==fresh.season_order,"that order is the same on the next launch before anything is saved")
	fresh.draw_season_order()
	fresh.reset_season()
	fresh.season_round = 7
	fresh.save_driver()
	var loaded := reload()
	check(loaded.season_round==7 and loaded.season_order==fresh.season_order,"the order and round survive a restart")

	var points := FINISH.map(func(_i: int) -> int: return 3)
	write_championship({"round":3,"points":points})
	check(reload().season_order==Profile.SEASON,"a championship begun before this keeps the fixed order")
	write_championship({"round":0,"points":points,"history":[[history_row(25,"miami")]]})
	loaded = reload()
	check(every_circuit_once(loaded.season_order) and loaded.season_order!=Profile.SEASON and loaded.season_order[0]!="miami",
		"a save between championships draws the next order")
	for bad: Variant in ["monza",[],["monza","monza"],["monza","nowhere"],["monza",4]]:
		write_championship({"round":3,"points":points,"circuits":bad})
		check(reload().season_order==Profile.SEASON,"an unusable saved order is ignored: %s" % str(bad))
	var short := fresh.season_order.slice(0,24)
	write_championship({"round":3,"points":points,"circuits":short})
	loaded = reload()
	check(loaded.season_order.slice(0,24)==short and every_circuit_once(loaded.season_order),"a circuit added to the game later joins at the end")
	remove_files()

func history_row(round: int, circuit: String) -> Dictionary:
	return {"round":round,"circuit":circuit,"team":0,"leader":0,"previous":-1,"start":1,"finish":1,
		"stops":0,"penalty":0.0,"points":10,"total":10*round}

func check_race() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = file
	race.profile.persist = false
	for key in ["engine","effects","music"]: race.profile.options[key] = 0.0
	root.add_child(race)
	var profile := race.profile
	profile.options.grid_size = 11
	profile.options.qualifying = false
	var order := Profile.SEASON.duplicate()
	order.reverse()
	profile.season_order = order.duplicate()
	race.menu.open("season_calendar")
	var shown := labels()
	check(shown.contains("01  %s · Next" % Profile.CIRCUITS[order[0]]) and shown.contains("25  %s" % Profile.CIRCUITS[order[24]]),
		"the calendar lists the drawn order before the season starts")
	race.open_home()
	check(race.menu.season_round_caption().contains(Profile.CIRCUITS[order[0]]) and race.menu.scheduled_setup_circuit()==order[0],
		"Round setup and the round caption use the drawn opener")
	race.menu_command("championship")
	check(race.current_round==1 and profile.circuit==order[0] and profile.season_order==order,"round one starts at the drawn opener")
	check(race.score_left_round() and profile.last_player_race.get("circuit")==order[0] and profile.last_player_race.get("round")==1,
		"the round is recorded in the player's race history")
	check(profile.championship_history[-1][0].circuit==order[0],"Championship history names the circuit raced")
	profile.persist = true
	profile.save_driver()
	profile.persist = false
	var loaded := reload()
	check(loaded.last_player_race.get("circuit")==order[0] and loaded.season_order==order,"the race record and the order survive a restart")
	race.open_home()
	race.menu_command("championship")
	check(race.current_round==2 and profile.circuit==order[1],"round two follows the drawn order")
	race.score_left_round()
	race.open_home()

	race.menu.open("championship_details")
	race.menu_command("championship_new")
	race.menu_command("replace_season_confirm")
	check(race.current_round==1 and profile.season_round==1 and profile.season_order!=order and every_circuit_once(profile.season_order)
		and profile.season_order[0]!=order[1] and profile.circuit==profile.season_order[0],"replacing a season draws a new order")
	race.score_left_round()
	race.open_home()

	order = profile.season_order.duplicate()
	for round in range(2,Profile.SEASON.size()+1): race.score_round(round,FINISH,false)
	check(profile.season_round==0 and every_circuit_once(profile.season_order) and profile.season_order!=order
		and profile.season_order[0]!=order[-1],"finishing a season draws the next order")
	var rows: Array = profile.championship_history[-1]
	check(rows.map(func(row: Dictionary) -> String: return row.circuit)==order,"the finished season's history keeps its own order")
	var settled := rows.filter(func(row: Dictionary) -> bool: return row.has("drivers_title"))
	race.menu.open_history()
	check(settled.size()==1 and labels().contains("round %d, %s" % [settled[0].round,Profile.CIRCUITS[settled[0].circuit]]),
		"the title line names the circuit where it was won")
	var next: Array = profile.season_order.duplicate()
	race.open_home()
	race.menu_command("championship")
	check(race.current_round==1 and profile.season_order==next and profile.circuit==next[0],"the next championship starts with the order already shown")
	race.open_home()

func run() -> void:
	check_draw()
	check_saves()
	check_race()
	race.profile.persist = false
	race.profile.flush_io()
	remove_files()
	print("Season order failures: ",failures)
	quit(1 if failures else 0)
