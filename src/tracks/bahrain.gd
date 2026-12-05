extends "res://src/tracks/hill_track.gd"

# Bahrain International Circuit, Sakhir, Grand Prix layout: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/bh-2002.geojson
# The trace starts on the start/finish line and runs clockwise.
const LAP_METRES := 5412.0
const POINTS := [
	Vector2(0,0), Vector2(0,-337.16), Vector2(2.74,-558.05), Vector2(6.66,-568.06),
	Vector2(15.41,-569.86), Vector2(24.96,-567.56), Vector2(32.2,-562.54), Vector2(79.03,-517.68),
	Vector2(91.54,-513.36), Vector2(105.1,-514.74), Vector2(183.59,-542.62), Vector2(202.5,-545.26),
	Vector2(219.71,-544.63), Vector2(742.07,-458.51), Vector2(759.99,-453.78), Vector2(769.75,-444.16),
	Vector2(772.4,-431.55), Vector2(770.94,-419.49), Vector2(765.43,-405.77), Vector2(754.62,-391.79),
	Vector2(741.94,-380.42), Vector2(724.55,-366.25), Vector2(663.22,-317.93), Vector2(614.34,-264.18),
	Vector2(602.3,-251.72), Vector2(592.79,-234.21), Vector2(571.74,-182.68), Vector2(564.35,-171.46),
	Vector2(552.68,-163.35), Vector2(541.08,-156.68), Vector2(522.26,-154.05), Vector2(465.17,-161.91),
	Vector2(449.8,-160.93), Vector2(434.01,-157.37), Vector2(421.11,-150.23), Vector2(405.64,-135.11),
	Vector2(294.36,14.27), Vector2(283.45,24.58), Vector2(267.54,27.58), Vector2(257.34,20.08),
	Vector2(253.3,4.4), Vector2(253.23,-19.63), Vector2(276.38,-186.02), Vector2(289.47,-290.17),
	Vector2(291.3,-310.69), Vector2(287.78,-329.5), Vector2(283.29,-343.5), Vector2(274.61,-357.38),
	Vector2(226.13,-396.97), Vector2(219.55,-399.9), Vector2(212.51,-397.7), Vector2(208.62,-390.25),
	Vector2(195.01,-261.84), Vector2(192.69,-176.34), Vector2(188.68,-22.61), Vector2(187.26,137.95),
	Vector2(185.34,284.28), Vector2(188.4,308.22), Vector2(198.29,322.18), Vector2(213.29,329.55),
	Vector2(234.08,333.2), Vector2(255.31,331.05), Vector2(281.73,325.08), Vector2(308.63,311.21),
	Vector2(331.15,294.34), Vector2(352.98,270.71), Vector2(366.03,247.76), Vector2(389.56,181.03),
	Vector2(402.97,152.85), Vector2(416.1,136.24), Vector2(433.47,121.07), Vector2(454.38,107.36),
	Vector2(483.74,99.2), Vector2(516.18,97.74), Vector2(539.4,102.44), Vector2(570.57,116.25),
	Vector2(652.69,154.23), Vector2(669.61,165.88), Vector2(684.18,179.61), Vector2(691.64,192.52),
	Vector2(700.84,206.95), Vector2(701.2,220.07), Vector2(694.49,233.82), Vector2(680.69,247.89),
	Vector2(661.62,263.11), Vector2(57.57,623.89), Vector2(46.54,629.98), Vector2(28.78,631.03),
	Vector2(20.88,623.91), Vector2(-7.89,566.98), Vector2(-10.93,544.04), Vector2(-11.54,500.56),
	Vector2(-10.49,261.92)
]
# Lap distance and altitude in metres: SRTM 30 m elevation sampled every 20 m along the
# mapped trace through OpenTopoData, smoothed over about 50 m and kept every 100 m.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,6), Vector2(100,9), Vector2(200,9), Vector2(300,7.2), Vector2(400,10.8), Vector2(499,6),
	Vector2(599,8), Vector2(699,11), Vector2(799,14), Vector2(899,15), Vector2(999,18.8), Vector2(1099,21.8),
	Vector2(1199,23.2), Vector2(1298,25), Vector2(1398,23.2), Vector2(1498,27.8), Vector2(1598,25.8), Vector2(1698,25),
	Vector2(1798,22.8), Vector2(1898,19), Vector2(1998,17), Vector2(2098,16), Vector2(2197,15), Vector2(2297,13.8),
	Vector2(2397,15), Vector2(2497,14.8), Vector2(2597,13.2), Vector2(2697,12.8), Vector2(2797,13), Vector2(2897,13.8),
	Vector2(2996,13.2), Vector2(3096,12), Vector2(3196,11.2), Vector2(3296,13), Vector2(3396,16), Vector2(3496,17),
	Vector2(3596,18.8), Vector2(3696,23), Vector2(3795,27.5), Vector2(3895,28), Vector2(3995,23.8), Vector2(4095,23.8),
	Vector2(4195,22), Vector2(4295,22.8), Vector2(4395,20), Vector2(4495,17), Vector2(4595,13.2), Vector2(4694,14),
	Vector2(4794,13), Vector2(4894,11.2), Vector2(4994,11), Vector2(5094,7.5), Vector2(5194,10), Vector2(5294,6.2),
	Vector2(5394,6), Vector2(5412,6)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,6,"TURN 1"], [7,9,"TURN 2"], [10,12,"TURN 3"], [13,20,"TURN 4"],
	[22,25,"TURN 5"], [26,30,"TURN 6"], [31,35,"TURN 7"], [36,41,"TURN 8"],
	[44,47,"TURN 9"], [48,51,"TURN 10"], [56,66,"TURN 11"], [67,74,"TURN 12"],
	[76,83,"TURN 13"], [85,88,"TURN 14"], [89,90,"TURN 15"]
]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.028,-1.0)
	land_tint = Color("#b59a72")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 25.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -220.0
	pit_to = 150.0
	pit_box_from = -100.0
	apply_profile(PROFILE,LAP_METRES)
	# The Grand Prix runs after sunset under floodlights.
	night_race = true
	# The sprint ends after Turn 4.
	sprint_finish = bends[3].y+50

func _init() -> void:
	# Desert sand and stone.
	grass_color = Color("#c8ad7f")
	verge_color = Color("#bba27a")
	# The run-off at the heavy braking zones is paved, not gravel.
	runoff_paved = true

func has_outside_runoff(s: float) -> bool:
	# Wide paved runoff at the heavy braking zones.
	for i in [0, 3, 7, 9, 10, 13]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# No scrub on the pit garages, the main grandstand or the tower beside the line.
func tree_excluded(s: float,side: float) -> bool:
	return (s>LINE-120 and s<LINE+140) or in_landmark_zone(s,side)

# The circuit's tower stands behind the pit garages, beside the start line.
func build_landmarks() -> void:
	var at := LINE+40.0
	var tower := landmark_block(Vector3(16,34,16),at,46.0,0.0,Color("#d9cdb4"),20.0)
	if tower!=null:
		for level in range(1,8):
			var band := block(Vector3(16.4,1.1,16.4),tower.position+Vector3.UP*(level*4.2-17.0),Color("#4f5f66"))
			band.rotation.y = tower.rotation.y
		var crown := block(Vector3(20,1.4,20),tower.position+Vector3.UP*17.6,Color("#efe6d3"))
		crown.rotation.y = tower.rotation.y
		for k in range(3):
			var ring := block(Vector3(19-k*3,0.72,19-k*3),tower.position+Vector3.UP*(19+k*1.55),Color("#bd7d55"))
			ring.basis = crown.basis

func build_scenery() -> void:
	build_start_bridge("B A H R A I N")
	build_corner_boards(BENDS,[0, 3, 7, 9, 10, 13])
	# Pit garages on the right of the start straight and a grandstand on the left.
	build_pit_garages(Color("#b8945a"))
	for section in range(4):
		grandstand(LINE-60+section*29,-18,27.5,5,Color("#aa7542"),true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# A stand on the outside of Turn 1.
	var corner := bends[0]
	var middle := (corner.x+corner.y)*0.5
	var outside := outside_of(corner)
	grandstand(middle,outside*32,26,4,Color("#aa7542"))
	crowd_spots.append(road(middle,outside*36)+Vector3.UP*3.0)
	build_landmarks()
	# Low desert scrub, sparse and well back from the road.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	tree_mix = {"palm":1.0}
	build_forest(rng,90)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Low desert ridges all round.
	return [[0,360,"hills",0.45,0.6]]
