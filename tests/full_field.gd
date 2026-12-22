extends SceneTree

# The 22-car field: two cars and two drivers for each of the eleven teams.
# godot --headless --path . --quit-after 20000 -s tests/full_field.gd
const Race := preload("res://src/race/race.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Teams := preload("res://src/data/team_grid.gd")
const Online := preload("res://src/race/online.gd")
var race: Race
var failures := 0
var file := "user://full_field_disposable_%d.cfg" % Time.get_ticks_usec()

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_teams()
	check_save()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = file
	race.profile.persist = false
	race.profile.options.grid_size = 22
	race.profile.options.team = 3
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	root.add_child(race)
	race.start_rng.seed = 1
	check_menu()
	check_online()
	await check_race()
	check_season()
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(file+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))
	print("Full field checks finished with %d failures" % failures)
	quit(1 if failures>0 else 0)

func check_teams() -> void:
	for count: int in Teams.FIELDS:
		for player in range(Teams.NAMES.size()):
			var teams := Teams.entrants(player,count)
			var ids := Teams.driver_ids(teams)
			var distinct := {}
			for id: int in ids: distinct[Teams.driver(id)] = true
			if teams[0]!=player or not Teams.valid(teams,count,count/11) or distinct.size()!=count or ids[0]!=player:
				check(false,"field of %d for team %d" % [count,player])
	var full := Teams.entrants(3,22)
	check(full[11]==3 and Teams.driver_ids(full)[11]==14,"the player's team-mate is the team's second driver")
	check(Teams.field(6)==11 and Teams.field(11)==11 and Teams.field(22)==22,"a saved field of another size becomes 11 cars")

func check_save() -> void:
	var saved := Profile.new()
	saved.file = file
	saved.options.grid_size = 22
	saved.options.team = 3
	saved.reset_season()
	saved.season_round = 2
	saved.season_points[11] = 25
	saved.season_places[11][0] = 1
	saved.championship_history = [[{"round":1,"circuit":Profile.SEASON[0],"team":3,"start":22,"finish":4,"stops":0,
		"penalty":0.0,"points":12,"total":12,"previous":-1,"leader":14,"podium":[14,12,21],"driver_of_the_day_team":14,"teams":[[3,37,1,1],[1,18,0,1]],"drivers":[[14,25,1,1],[3,12,0,0]],"drivers_title":14,"teams_title":3}]]
	saved.save_driver()
	saved.flush_io()
	var loaded := Profile.new()
	loaded.file = file
	loaded.load_driver()
	check(loaded.options.grid_size==22 and loaded.season_round==2 and loaded.season_teams==saved.season_teams
		and loaded.season_points==saved.season_points and loaded.season_places==saved.season_places,"a 22-car championship survives a reload")
	var row: Dictionary = loaded.championship_history[0][0] if not loaded.championship_history.is_empty() and not loaded.championship_history[0].is_empty() else {}
	check(row.get("leader")==14 and row.get("podium")==[14,12,21] and row.get("driver_of_the_day_team")==14,"second drivers stay in the saved history")
	check(row.get("teams")==[[3,37,1,1],[1,18,0,1]] and row.get("drivers")==[[14,25,1,1],[3,12,0,0]],"a saved season keeps its team and driver standings")
	check(row.get("drivers_title")==14 and row.get("teams_title")==3,"a saved round keeps the titles won at it")
	var bad := [[],[[3,37,1]],[[11,37,1,1]],[[3,37,1,1],[3,18,0,1]],[[3,-1,0,0]],[[3,"37",1,1]],"teams"]
	check(bad.all(func(rows: Variant) -> bool: return not Profile.valid_standings(rows,11)),"damaged team standings are refused")

func check_menu() -> void:
	check(race.menu.option_values("grid_size")==[11,22],"the field is 11 or 22 cars")
	check(race.podium_name(3,3)==race.profile.shown_name() and race.podium_name(14,3)=="Hamilton","a team-mate's podium is not the player's")

# A guest in the second car of a team sees the drivers the host sees.
func check_online() -> void:
	var teams := Teams.entrants(3,22)
	var ids := Teams.driver_ids(teams)
	var setup: Dictionary = race.online.guest_setup({"circuit":"monza","teams":teams,"slots":range(22),"seat":13})
	check(setup.get("teams",[]).size()==22,"a guest accepts a field with two cars a team")
	var same := not setup.is_empty()
	for c in range(setup.get("driver_ids",[]).size()): same = same and setup.driver_ids[c]==ids[Online.to_host(c,13)]
	check(same,"every computer puts the same driver in each car")
	teams[21] = 3
	check(race.online.guest_setup({"circuit":"monza","teams":teams,"slots":range(22),"seat":13}).is_empty(),"three cars of one team are refused")
	race.online.seat = -1

func check_race() -> void:
	race.profile.options.laps = 1
	race.menu_command("watch_race")
	check(race.cars.size()==22 and race.driver_name(0)=="Leclerc" and race.driver_name(11)=="Hamilton","22 cars on the grid, each with its driver")
	var gap := INF
	for i in range(22):
		check(race.cars[i].s<Race.Track.LINE,"car %d starts behind the line" % i)
		for j in range(i): gap = minf(gap,race.cars[i].global_position.distance_to(race.cars[j].global_position))
	check(gap>5.0,"no two grid slots overlap (%.1f m)" % gap)
	race.refresh_hud()
	var hud = race.hud
	check(hud.gap_panel.position.y+hud.gap_panel.size.y<=hud.map.position.y and hud.gap_label.get_minimum_size().y<=hud.gap_panel.size.y,
		"the running order of 22 fits above the map")
	check(race.box_of(0)==race.box_of(11) and race.box_of(0)!=race.box_of(1),"team-mates share a pit box")
	# Team-mates at the box together: the crew serves the one standing in it.
	var box := race.box_of(0)
	for entry: Array in [[0,0.0,2],[11,8.0,1]]:
		race.cars[entry[0]].s = race.track.LINE+race.track.pit_from+box-entry[1]
		race.pit_phase[entry[0]] = entry[2]
	race.pit_timer[0] = 1.0
	race.events.service(race,0.016,0.0)
	check(race.events.crews[0].visible and not race.events.crews[11].visible,"one crew stands at a shared box")
	race.cars[0].s += 6.0
	race.pit_phase[0] = 3
	race.events.service(race,0.016,0.0)
	check(not race.events.crews[0].visible and race.events.crews[11].visible,"the crew turns to the waiting team-mate")
	race.menu_command("home")
	race.menu_command("watch_race")
	while race.elapsed<25.0: await physics_frame
	var moving := 0
	for car in race.cars: if car.speed>5.0: moving += 1
	check(moving>=20,"the field gets away from the start (%d of 22 moving)" % moving)
	race.menu_command("home")

func check_season() -> void:
	var profile := race.profile
	profile.options.grid_size = 22
	profile.championship_history = []
	profile.reset_season()
	race.score_round(1,range(21,-1,-1),false)
	var total := 0
	for points: int in profile.season_points: total += points
	check(total==101 and profile.season_points[21]==25 and profile.season_points[12]==1 and profile.season_points[11]==0,"the first ten of 22 score")
	var table := profile.team_standings()
	var summed := 0
	for row: Array in table: summed += row[1]
	check(table.size()==11 and summed==total and table[0][0]==profile.season_teams[21],"both cars count toward their team")
	var row: Dictionary = profile.championship_history[-1][-1]
	var ids := Teams.driver_ids(profile.season_teams)
	check(row.podium==[ids[21],ids[20],ids[19]] and row.leader==ids[21],"a round records its drivers, not only their teams")
	race.menu.show_page("standings")
	var labels := race.menu.find_children("*","Label",true,false).map(func(label: Label) -> String: return label.text)
	check(labels.has("Hamilton") and labels.has("Teams"),"standings list both drivers and the teams' table")
	check(race.season_report().contains("\nTeams\nPos\tTeam\tPoints"),"the finale report has the teams' table")
	check(table[0]==[profile.season_teams[21],25,1,1] and table[1]==[profile.season_teams[20],18,0,1],"each team has its points, wins and podiums")
	check(row.teams==table,"a round saves the teams' standings")
	check(labels.has("Wins") and labels.count("Podiums")==2,"the teams' table shows wins and podiums")
	var outlook := ["Drivers' title: earliest at round 14, "+Profile.CIRCUITS[Profile.SEASON[13]],"Constructors' title: earliest at round 14, "+Profile.CIRCUITS[Profile.SEASON[13]]]
	check(outlook.all(func(line: String) -> bool: return labels.has(line)),"the standings name the earliest round for each title")
	race.start_session("race")
	race.championship = true
	race.awarded = true
	race.current_round = 1
	race.update_results()
	check(race.menu.report.contains("Championship after round 1 of %d\n%s\n" % [Profile.SEASON.size(),"\n".join(outlook)]),"the results after a round name them too")
	race.championship = false
	check(race.menu.title_line("Drivers'",{"won":true,"rank":1,"rounds":0})=="Drivers' title won with 24 rounds left"
		and race.menu.title_line("Constructors'",{"won":false,"rank":3,"rounds":0})=="Constructors' title out of reach, best possible P3","a title won or out of reach is said so")
	check_team_projection()
	profile.season_round = Profile.SEASON.size()
	race.score_round(Profile.SEASON.size(),range(22),false)
	check(Teams.valid(profile.pit_order,11),"next season's pit boxes list each team once")
	check_team_champion()

# In a round, the HUD projects the player's team from both its cars.
func check_team_projection() -> void:
	var profile := race.profile
	var order: Array[int] = []
	order.assign(range(22))
	race.start_session("race")
	# Round 1 gave the player's team nothing. A win now ties it with Cadillac, which won round 1;
	# the latest finish decides.
	var lines := race.projected_championship(order).split("\n")
	check(lines.size()==4 and lines[2]=="TEAM P1 · 25 PTS" and lines[3]=="TIED WITH CADILLAC","the projection adds the player's team")
	order.reverse()
	order.erase(0)
	order.insert(1,0)
	lines = race.projected_championship(order).split("\n")
	print(lines)
	var points := profile.season_points.duplicate()
	var places := profile.season_places.duplicate(true)
	Profile.add_round_points(points,places,order,[])
	var table := Profile.rank_teams(profile.season_teams,points,places,order)
	var place := 0
	while table[place][0]!=3: place += 1
	check(place>0 and lines[2]=="TEAM P%d · 18 PTS" % (place+1) and lines[3]=="%d BEHIND %s" % [table[place-1][1]-18,Teams.NAMES[table[place-1][0]].to_upper()],"a second place leaves the team behind the next one up")
	var one_each := profile.season_teams
	order.assign(range(11))
	profile.season_teams = one_each.slice(0,11)
	var all_points := profile.season_points
	var all_places := profile.season_places
	profile.season_points = all_points.slice(0,11)
	profile.season_places = Profile.new_places(11)
	check(race.projected_championship(order).count("\n")==1,"a field of 11 projects drivers only")
	profile.season_teams = one_each
	profile.season_points = all_points
	profile.season_places = all_places
	# The longest lines fit the panel.
	var label: Label = race.hud.gap_label
	var widest := 0.0
	for team: String in Teams.NAMES: widest = maxf(widest,label.get_theme_font("font").get_string_size("888 AHEAD OF "+team.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
	check(label.position.x+widest<=race.hud.gap_panel.position.x+race.hud.gap_panel.size.x,"the longest team line fits the gap panel (%.0f px)" % widest)
	race.hud.show_gaps("1\n2\n3\n4\n5\n6")
	check(race.hud.gap_panel.position.y+race.hud.gap_panel.size.y<=race.hud.map.position.y,"six lines end above the map")
	race.menu_command("home")

# After the last round the finale, its report, the standings and the history name the constructors' champion.
func check_team_champion() -> void:
	var profile := race.profile
	var rounds: Array = profile.championship_history[-1]
	var table := profile.team_standings()
	var champion: String = Teams.NAMES[table[0][0]]
	check(rounds[-1].teams==table and not rounds[0].has("teams"),"only the latest round keeps the teams' standings")
	check(rounds[-1].drivers==profile.driver_standings() and rounds[-1].drivers.size()==22 and not rounds[0].has("drivers"),"it keeps every driver's final standing")
	race.set_finale_report()
	var own := 0
	while table[own][0]!=3: own += 1
	var places := "You P%d, %d points   ·   Ferrari P%d, %d points" % [profile.standings().find(0)+1,profile.season_points[0],own+1,table[own][1]]
	check(race.menu.summary.begins_with(places+"\nChampion "),"the finale's headline opens with both final places")
	check(race.menu.summary.contains("\nConstructors' champion %s   ·   %d points" % [champion,table[0][1]]),"the finale's headline names the constructors' champion")
	race.start_finale()
	check(race.podium.subtitle.text.ends_with("\nConstructors' champion "+champion),"the finale podium names the constructors' champion")
	race.podium.stop()
	for page: String in ["standings","history"]:
		race.menu.history_index = profile.championship_history.size()-1
		race.menu.show_page(page)
		var labels := race.menu.find_children("*","Label",true,false).map(func(label: Label) -> String: return label.text)
		check(labels.any(func(text: String) -> bool: return text.begins_with("Constructors' champion   "+champion)) and labels.has("Teams"),"%s shows the constructors' champion and the teams" % page)
		check(labels.any(func(text: String) -> bool: return text.ends_with(places)),"%s shows both final places" % page)
	check(rounds[-1].has("drivers_title") and rounds[-1].has("teams_title"),"titles still open before the last round are won at it")
	profile.reset_season()
	# One team takes first and second while the rest retire. It is out of reach after 13 rounds; its
	# first driver, 7 points a round ahead of the second, after 20.
	for round in range(1,23): race.score_round(round,[1,12]+range(22).filter(func(i: int) -> bool: return i!=1 and i!=12),false,range(22).filter(func(i: int) -> bool: return i!=1 and i!=12))
	rounds = profile.championship_history[-1]
	var winner: int = Teams.driver_ids(profile.season_teams)[1]
	var team: int = profile.season_teams[1]
	check(range(22).all(func(k: int) -> bool: return rounds[k].get("drivers_title",-1)==(winner if k==19 else -1) and rounds[k].get("teams_title",-1)==(team if k==12 else -1)),"each title is noted once, at the round that settles it")
	race.menu.history_index = profile.championship_history.size()-1
	race.menu.show_page("history")
	var notes := race.menu.find_children("*","Label",true,false).map(func(label: Label) -> String: return label.text)
	check(notes.has("Drivers' title won by %s at round 20, %s, with 5 rounds left" % [Teams.driver(winner),Profile.CIRCUITS[Profile.SEASON[19]]])
		and notes.has("Constructors' title won by %s at round 13, %s, with 12 rounds left" % [Teams.NAMES[team],Profile.CIRCUITS[Profile.SEASON[12]]]),"history says who won each title and when, during the season")
	check(not notes.any(func(text: String) -> bool: return text.contains("already won")),"a title with its round is not named twice")
	rounds[19].erase("drivers_title")
	rounds[12].erase("teams_title")
	race.menu.show_page("history")
	notes = race.menu.find_children("*","Label",true,false).map(func(label: Label) -> String: return label.text)
	check(notes.has("Drivers' title already won by %s, with 3 rounds left" % Teams.driver(winner)) and notes.has("Constructors' title already won by %s, with 3 rounds left" % Teams.NAMES[team]),"titles won before rounds noted them are still named")
	profile.reset_season()
	race.menu.history_index = 0
	race.menu.show_page("history")
	check(race.menu.find_children("*","Label",true,false).any(func(label: Label) -> bool: return label.text=="Teams") and race.menu.find_children("*","Label",true,false).any(func(label: Label) -> bool: return label.text=="Drivers"),"both final standings stay in history after a new season starts")
