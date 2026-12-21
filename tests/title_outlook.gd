extends SceneTree

# The player's chances in both championships: the earliest round that can settle a title, a title
# already won and the best place still possible. Random seasons are played out with the game's own
# scoring at the extremes, where one side takes every best round and every other car retires.
# godot --headless --path . --quit-after 300 -s tests/title_outlook.gd
const Profile := preload("res://src/data/driver_profile.gd")
const Teams := preload("res://src/data/team_grid.gd")
var failures := 0
var seen := {"won":0,"open":0,"out":0}

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	check_known()
	for cars: int in Teams.FIELDS:
		var wrong := 0
		for season in range(250): wrong += check_season(cars,rng)
		check(wrong==0,"250 random seasons of %d cars agree with playing them out (%d wrong)" % [cars,wrong])
	check(seen.values().min()>0,"the seasons cover titles won, open and out of reach: %s" % seen)
	print("Title outlook checks finished with %d failures" % failures)
	quit(1 if failures>0 else 0)

func fresh(cars: int) -> Profile:
	var profile := Profile.new()
	profile.persist = false
	profile.options.grid_size = cars
	profile.options.team = 3
	profile.reset_season()
	return profile

func check_known() -> void:
	var profile := fresh(22)
	check(profile.driver_outlook()=={"won":false,"rank":1,"rounds":13} and profile.team_outlook()=={"won":false,"rank":1,"rounds":13},"a new season of 25 rounds can be settled in 13")
	# One round left and a rival exactly one win behind: the wins decide level points.
	profile.season_round = Profile.SEASON.size()
	profile.season_points[0] = 100
	profile.season_points[1] = 75
	profile.season_places[0][0] = 3
	profile.season_places[1][0] = 1
	check(profile.driver_outlook().won,"level points cannot take the title from a driver with more wins")
	profile.season_places[1][0] = 3
	check(not profile.driver_outlook().won and profile.driver_outlook().rounds==1,"a rival who would have more wins can still take it")
	profile.season_points[1] = 130
	profile.season_points[2] = 126
	check(profile.driver_outlook()=={"won":false,"rank":3,"rounds":0},"two rivals out of reach leave third as the best place")

func check_season(cars: int, rng: RandomNumberGenerator) -> int:
	var profile := fresh(cars)
	var done := rng.randi_range(0,Profile.SEASON.size()-1)
	var pace := range(cars).map(func(_i: int) -> float: return rng.randf())
	# The player's pace from dominant to hopeless, so that every case comes up.
	pace[0] = rng.randf_range(-0.6,1.4)
	if cars==22: pace[11] = pace[0]
	for round in range(done):
		var times := pace.map(func(value: float) -> float: return value+rng.randf()*0.8)
		var order := range(cars)
		order.sort_custom(func(a: int,b: int) -> bool: return times[a]<times[b])
		Profile.add_round_points(profile.season_points,profile.season_places,order,order.slice(cars-2))
		profile.season_last_order = order
	profile.season_round = done+1
	var titles := profile.titles_won(profile.rounds_left())
	var wrong := 0 if (titles.drivers==3)==profile.driver_outlook().won and (cars==11 or (titles.teams==3)==profile.team_outlook().won) else 1
	wrong += verify(profile,profile.driver_outlook(),range(cars).map(func(i: int) -> Array: return [i]),false)
	if cars==22: wrong += verify(profile,profile.team_outlook(),range(11).map(func(i: int) -> Array: return [i,i+11]),true)
	return wrong

# sides: the cars of each driver or team, the player's first.
func verify(profile: Profile, outlook: Dictionary, sides: Array, teams: bool) -> int:
	var left := profile.rounds_left()
	var won := settled(profile,sides,teams,0)
	var rank := place(profile,sides,teams,left,0,1)
	seen["won" if won else ("open" if rank==1 else "out")] += 1
	var ok: bool = outlook.won==won and outlook.rank==rank and (outlook.rounds>0)==(not won and rank==1)
	if outlook.rounds>0: ok = ok and settled(profile,sides,teams,outlook.rounds) and not settled(profile,sides,teams,outlook.rounds-1)
	return 0 if ok else 1

# After the player's side takes this many rounds, no single rival can pass it in the rest.
func settled(profile: Profile, sides: Array, teams: bool, count: int) -> bool:
	for rival in range(1,sides.size()):
		if place(profile,sides,teams,count,profile.rounds_left()-count,rival,true)!=0: return false
	return true

# The player's place after winning the first rounds and the rival the rest; with against, whether
# that rival is ahead (1) or not (0).
func place(profile: Profile, sides: Array, teams: bool, first: int, rest: int, rival: int, against := false) -> int:
	var points := profile.season_points.duplicate()
	var places := profile.season_places.duplicate(true)
	var order: Array = profile.season_last_order
	for k in range(first+rest):
		var front: Array = sides[0] if k<first else sides[rival]
		var others := range(points.size()).filter(func(i: int) -> bool: return not front.has(i))
		order = front+others
		Profile.add_round_points(points,places,order,others)
	var table: Array = []
	if teams: table = Profile.rank_teams(profile.season_teams,points,places,order).map(func(row: Array) -> int: return row[0])
	else: table.assign(Profile.rank_drivers(points,places,order))
	var own: int = table.find(profile.season_teams[0] if teams else 0)
	if not against: return own+1
	return 1 if table.find(profile.season_teams[sides[rival][0]] if teams else rival)<own else 0
