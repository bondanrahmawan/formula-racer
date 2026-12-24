extends SceneTree

# Championship lap records: storage, the wet and dry split, recovery from an older save, what
# the race and qualifying record, and the pages that show them.
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Timing := preload("res://src/race/lap_timing.gd")
var failures := 0
var file := "user://lap_records_%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func session(cars: Array, difficulty := 0, unit := "hybrid") -> Dictionary:
	return {"circuit":"monza","power_unit":unit,"difficulty":difficulty,"laps":8,"player":0,"cars":cars}

func race_row(index: int, circuit: String, round: Variant, difficulty: int, times: Array, wet: Array) -> Dictionary:
	return {"id":"%032x" % index,"sequence":index,"started_at":100.0,"timestamp":200.0+index,
		"mode":"quick_race" if round==null else "championship","round":round,"circuit":circuit,"team":3,
		"power_unit":"hybrid","difficulty":difficulty,"field_size":11,"grid_position":5,"scheduled_laps":3,
		"completed_laps":3,"weather":0,"wet_start":wet[0],"wet_end":wet[1],"finish_position":2,"retirement":"",
		"raw_finish_seconds":300.0,"penalty_seconds":0.0,"pit_stops":0,
		"lap_times":PackedFloat32Array(times),"lap_valid":[true,false,true]}

func run() -> void:
	check_storage()
	check_recovery()
	check_road()
	await check_race()
	for suffix in ["",".bak",".new"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))
	quit(1 if failures else 0)

func check_storage() -> void:
	var profile := Profile.new()
	profile.file = file
	var easy := Profile.record_group("hybrid",0,false)
	var news := profile.commit_lap_records("race",session([[0,92.0,0.0],[2,91.0,0.0],[4,93.0,99.0]]),500.0)
	check(profile.lap_record("monza",easy,"race","you")==[92.0,0,500.0,8] and profile.lap_record("monza",easy,"race","rival")==[91.0,2,500.0,8]
		and profile.track_record("monza",easy,"race")=={"lap":[91.0,2,500.0,8],"own":false},"your best and the fastest rival's are kept, and the track best is the faster")
	check(profile.lap_record("monza",Profile.record_group("hybrid",0,true),"race","rival")[1]==4 and news.size()==3,
		"a wet lap is a record of its own and every new record is announced")
	news = profile.commit_lap_records("race",session([[0,92.5,0.0],[2,91.5,0.0]]),600.0)
	check(news.is_empty() and profile.lap_record("monza",easy,"race","you")[2]==500.0,"slower laps change nothing")
	news = profile.commit_lap_records("race",session([[0,90.5,0.0],[2,90.8,0.0]]),700.0)
	check(news.size()==1 and news[0].own and news[0].track and news[0].previous==91.0 and profile.track_record("monza",easy,"race").own,
		"taking the track best is announced once, against the lap it beat")
	profile.commit_lap_records("race",session([[0,95.0,0.0]],3),800.0)
	profile.commit_lap_records("race",session([[0,96.0,0.0]],0,"standard"),800.0)
	profile.commit_lap_records("qualify",session([[2,89.0,0.0]]),800.0)
	check(profile.lap_record("monza",Profile.record_group("hybrid",3,false),"race","you")[0]==95.0
		and profile.lap_record("monza",Profile.record_group("standard",0,false),"race","you")[0]==96.0
		and profile.lap_record("monza",easy,"race","you")[0]==90.5 and profile.lap_record("monza",easy,"qualify","rival")[0]==89.0,
		"difficulty, power unit and qualifying each have separate records")
	var kept := profile.lap_records.duplicate(true)
	for broken: Variant in [null,{},session([[0,NAN,0.0],[99,80.0,0.0],[0,-1.0,0.0],"x",[0,1]]),session([[0,80.0,0.0]],7),session([[0,80.0,0.0]],0,"steam")]:
		profile.commit_lap_records("race",broken,900.0)
	check(profile.lap_records==kept,"malformed sessions are ignored")
	profile.save_driver()
	var loaded := Profile.new()
	loaded.file = file
	loaded.load_driver()
	check(loaded.lap_records==kept,"records survive a reload")
	var cfg := ConfigFile.new()
	cfg.set_value("lap_records","best",{"monza":{easy:{"race_you":[-1.0,0,500.0,8],"race_rival":[91.0,2,500.0,8]},"other":{}},"nowhere":{easy:{}}})
	cfg.save(file)
	loaded.load_driver()
	check(loaded.lap_records=={"monza":{easy:{"race_rival":[91.0,2,500.0,8]}}},"a damaged record is dropped without losing the others")

func check_recovery() -> void:
	var rows := [race_row(4,"monza",null,2,[70.0,60.0,71.0],[false,false]),race_row(3,"suzuka",3,1,[99.0,60.0,98.0],[true,false]),
		race_row(2,"spa",2,0,[120.0,60.0,121.0],[true,true]),race_row(1,"monza",1,0,[93.0,60.0,92.0],[false,false])]
	var cfg := ConfigFile.new()
	cfg.set_value("player_races","history",rows)
	cfg.set_value("player_races","totals",{"recorded":6,"wins":0,"podiums":6,"dnf":0,"best_finish":2})
	cfg.set_value("championship","history",[[{"round":1,"circuit":"monza","team":3,"leader":0,"start":5,"finish":2,"stops":0,
		"points":7,"total":7,"previous":-1,"penalty":0.0},{"round":2,"circuit":"spa","team":3,"leader":0,"start":9,"finish":2,"stops":0,
		"points":7,"total":14,"previous":0,"penalty":0.0}],[]])
	cfg.save(file)
	var profile := Profile.new()
	profile.file = file
	profile.load_driver()
	check(profile.lap_record("monza",Profile.record_group("hybrid",0,false),"race","you")==[92.0,3,201.0,3]
		and profile.lap_record("spa",Profile.record_group("hybrid",0,true),"race","you")[0]==120.0
		and profile.lap_record("suzuka",Profile.record_group("hybrid",1,false),"race","you")[0]==98.0
		and profile.lap_records.monza.size()==1 and profile.track_record("monza",Profile.record_group("hybrid",0,false),"race").lap.is_empty(),"an older save gives its clean championship laps, without Quick Race laps or a claimed track best")
	check(profile.player_difficulty_totals[0].recorded==2 and profile.player_difficulty_totals[1].recorded==1
		and profile.player_difficulty_totals[2].recorded==1,"totals by difficulty start from the retained races")
	var rounds: Array = profile.championship_history[0]
	check(rounds[0].get("difficulty")==0 and not rounds[1].has("difficulty"),"only a round matching a retained race gets its difficulty")
	profile.commit_player_race(race_row(5,"monza",null,2,[70.0,60.0,71.0],[false,false]))
	profile.save_driver()
	var again := Profile.new()
	again.file = file
	again.load_driver()
	check(again.player_difficulty_totals==profile.player_difficulty_totals and again.player_difficulty_totals[2].recorded==2
		and again.lap_records==profile.lap_records,"the recovery runs once and new races add to it")

func check_road() -> void:
	var clock := Timing.new()
	var laps := [[true,95.0,true],[true,90.0,false],[false,80.0,true],[true,70.0,true]]
	clock.lap = 1
	clock.note_road(false)
	for lap: Array in laps:
		clock.lap += 1
		clock.last_was_valid = lap[0]
		clock.last_lap = lap[1]
		clock.note_road(lap[2])
	check(clock.road_best==([90.0,70.0] as Array[float]),"a lap is wet only when the road was at both ends, and invalid laps never count")

func labels(menu: Node) -> Array:
	return menu.column.find_children("*","Label",true,false).map(func(item: Label) -> String: return item.text) \
		+menu.report_header.find_children("*","Label",true,false).map(func(item: Label) -> String: return item.text)

func check_race() -> void:
	root.size = Vector2i(1280,720)
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://lap_records_race_%d.cfg" % OS.get_process_id()
	race.profile.persist = false
	root.add_child(race)
	race.profile.season_order = Profile.SEASON.duplicate()
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.merge({"qualifying":true,"rival_skill":2,"grid_size":22,"laps":3},true)
	race.profile.driver_name = "Tester"
	race.select_circuit("monza",false)
	race.menu_command("championship")
	var id: String = race.profile.circuit
	var hard := Profile.record_group("standard",2,race.line_wetness>=0.25)
	check(race.mode=="qualify" and race.cars.size()==22,"the championship starts with qualifying for 22 cars")
	var road := int(hard.ends_with("wet"))
	race.clocks[0].road_best[road] = 88.0
	race.clocks[0].session_best = 88.0
	race.clocks[5].road_best[road] = 87.0
	race.clocks[5].session_best = 87.0
	race.finish_qualifying()
	check(race.profile.lap_record(id,hard,"qualify","you")[0]==88.0 and race.profile.lap_record(id,hard,"qualify","rival").slice(0,2)==[87.0,race.driver_ids[5]]
		and race.qualifying_times.values().all(func(t: float) -> bool: return t>0),"qualifying keeps driven laps and not the estimates given to the other rivals")
	check(labels(race.menu).any(func(text: String) -> bool: return text.contains("New qualifying record") and text.contains("New qualifying best")),
		"the qualifying results name the new records")
	race.menu_command("start_race")
	check(race.mode=="race" and race.menu.new_records.is_empty(),"starting the race clears the announcement")
	# As if the player and one rival had each driven a clean lap.
	for i in [0,7]:
		var clock := race.clocks[i]
		clock.road_best[road] = 91.0+i
	var details := race.round_details()
	check(details.best_laps.cars.size()==2 and details.best_laps.difficulty==2 and details.best_laps.laps==3,
		"the running round keeps every driver's best for a game closed mid-race")
	race.award_points(true)
	check(race.profile.lap_record(id,hard,"race","you").slice(0,2)==[91.0,race.driver_ids[0]] and race.profile.lap_record(id,hard,"race","rival")[0]==98.0,
		"scoring the round records race laps even after a retirement")
	check(race.profile.championship_history[-1][-1].difficulty==2 and race.profile.player_difficulty_totals[2].recorded==1,
		"the round and the totals remember the difficulty")
	race.menu.show_page("results")
	check(labels(race.menu).any(func(text: String) -> bool: return text.begins_with("New track best") and text.contains("Tester")),
		"the race results name the new track best")

	race.open_home()
	var menu := race.menu
	menu.open("driver")
	check(labels(menu).has("Hard  ·  1 recorded  ·  0 wins  ·  0 podiums  ·  1 DNF  ·  Best —"),"Driver & records splits the totals by difficulty")
	menu.find_row("lap_records").pressed.emit()
	if road==1: menu.find_row("records_road").pressed.emit()
	await process_frame
	await process_frame
	var shown := labels(menu)
	check(Profile.CIRCUITS.values().all(func(title: String) -> bool: return shown.has(title)) and shown.has("1:31.000") and shown.has("1:27.000"),
		"one table shows all 25 circuits with the race and qualifying records")
	check(menu.column.get_combined_minimum_size().x<=menu.scroll.size.x,"the table fits the page width")
	menu.find_row("records_skill").pressed.emit()
	check(menu.page=="lap_records" and menu.shown_skill()==3 and not labels(menu).has("1:31.000") and race.profile.options.rival_skill==2
		and root.gui_get_focus_owner()==menu.find_row("records_skill"),"another difficulty shows its own records without changing the race option")
	menu.back()
	menu.stats_circuit = id
	menu.focused_circuit = id
	menu.open_circuit_stats()
	check(labels(menu).any(func(text: String) -> bool: return text.contains("Your best 1:31.000") and text.contains("Track best 1:31.000, Tester")),
		"circuit stats sums up the championship laps")
	menu.find_row("championship_records").pressed.emit()
	await process_frame
	await process_frame
	shown = labels(menu)
	check(menu.page=="circuit_records" and ["Your best lap","Track best","Fastest rival","Your qualifying best","Qualifying record"].all(shown.has)
		and shown.has("1:38.000") and shown.has(Profile.Teams.driver(race.driver_ids[7])),"the circuit's record page lists each lap and who drove it")
	check(menu.column.get_combined_minimum_size().x<=menu.scroll.size.x,"the record page fits its width")
	menu.back()
	check(menu.page=="circuit_stats" and root.gui_get_focus_owner()==menu.find_row("championship_records"),"Back returns to the records link")
	menu.open_history()
	check(labels(menu).has("Difficulty   ·   Hard"),"championship history shows the season's difficulty")
	check(menu.season_difficulty_text([{"round":1},{"round":2,"difficulty":0},{"round":3,"difficulty":0},{"round":4,"difficulty":3}])
		=="Difficulty   ·   Not recorded, round 1   ·   Easy, rounds 2–3   ·   Expert, round 4","a season whose difficulty changed names the rounds of each")
	race.queue_free()
	await process_frame
