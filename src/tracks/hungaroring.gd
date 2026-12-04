extends "res://src/tracks/hill_track.gd"

# Hungaroring, Mogyoród near Budapest: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/hu-1986.geojson
# The trace runs clockwise. Its first point is moved onto the start line, which lies 40 m beyond
# the timing line (the race is 40 m short of 70 laps), located from Formula 1 timing position data.
const LAP_METRES := 4381.0
const POINTS := [
	Vector2(0,0), Vector2(0,-234.2), Vector2(0.94,-489.85), Vector2(0.38,-564.78),
	Vector2(4.04,-574.48), Vector2(9.05,-582.48), Vector2(17.45,-587.99), Vector2(26.01,-589.72),
	Vector2(33.7,-588.44), Vector2(41.28,-584.79), Vector2(49.49,-577.13), Vector2(59.7,-564.27),
	Vector2(87.27,-527.74), Vector2(102.21,-500.52), Vector2(113.07,-473.43), Vector2(122.24,-443.27),
	Vector2(126.2,-418.07), Vector2(127.59,-397.72), Vector2(127.89,-189.87), Vector2(130.43,-176.66),
	Vector2(135.52,-165.95), Vector2(142.7,-156.9), Vector2(151.05,-151.57), Vector2(160.27,-145.86),
	Vector2(170.09,-143.5), Vector2(179.99,-142.84), Vector2(188.05,-143.59), Vector2(197.93,-146.35),
	Vector2(209.04,-153.45), Vector2(214.51,-158.36), Vector2(220.16,-167.35), Vector2(226,-175.91),
	Vector2(259,-261.67), Vector2(267.47,-274.61), Vector2(275.97,-282.51), Vector2(285.4,-286.55),
	Vector2(297.43,-291.6), Vector2(309.24,-295.32), Vector2(421.75,-318.84), Vector2(623.51,-362.26),
	Vector2(656.72,-367.64), Vector2(688.73,-368.63), Vector2(725.38,-367.18), Vector2(734.51,-368.2),
	Vector2(742.93,-370.28), Vector2(750.41,-375.17), Vector2(756.61,-383.45), Vector2(853.84,-513.86),
	Vector2(862.68,-522.03), Vector2(872.53,-528.22), Vector2(883.55,-532.94), Vector2(895.2,-535.97),
	Vector2(907.67,-534.57), Vector2(920.48,-531.13), Vector2(931.82,-525.97), Vector2(940.38,-518.58),
	Vector2(948.61,-507.5), Vector2(954.34,-495.1), Vector2(959,-478.31), Vector2(961.23,-456.9),
	Vector2(962.28,-441.27), Vector2(963.03,-422.61), Vector2(963.12,-402.29), Vector2(959.2,-373.61),
	Vector2(939.89,-249.49), Vector2(935.39,-240.85), Vector2(930.83,-235.5), Vector2(924.8,-231.29),
	Vector2(917.17,-230.89), Vector2(907.43,-232.25), Vector2(899.31,-233.18), Vector2(893.87,-231.64),
	Vector2(886.74,-225.41), Vector2(879.91,-217.21), Vector2(807.59,-120.16), Vector2(799.46,-105.18),
	Vector2(797.53,-97.42), Vector2(796.12,-90.08), Vector2(796.09,-81.53), Vector2(799.07,-73.66),
	Vector2(806.01,-59.91), Vector2(838.61,-3.63), Vector2(842.82,10.07), Vector2(843.51,20.25),
	Vector2(843.41,29.42), Vector2(839.45,40.52), Vector2(833.83,47.76), Vector2(827.32,56.37),
	Vector2(818.26,63.56), Vector2(807.02,69.61), Vector2(708.87,127.12), Vector2(692.91,139.21),
	Vector2(683.91,148.08), Vector2(675.91,158.93), Vector2(669.06,170.69), Vector2(629.41,282.6),
	Vector2(621.43,296.88), Vector2(614,304.5), Vector2(606.53,311.01), Vector2(597.5,316.45),
	Vector2(587.83,321.26), Vector2(577.67,323.67), Vector2(565.93,323.89), Vector2(403.31,314.69),
	Vector2(256,308.67), Vector2(206.83,305.75), Vector2(198.19,302.37), Vector2(192.65,297.18),
	Vector2(189.09,290.91), Vector2(188.1,283.75), Vector2(188.67,275.35), Vector2(206.17,177.57),
	Vector2(207.74,162.73), Vector2(208.59,97.99), Vector2(206.75,88.15), Vector2(204.12,78.94),
	Vector2(198.67,69.57), Vector2(192.1,62.91), Vector2(179.84,56.75), Vector2(168.64,56.06),
	Vector2(158.27,57.49), Vector2(150.22,59.86), Vector2(141.43,65.78), Vector2(134.04,73.28),
	Vector2(129.04,82.9), Vector2(126.45,92.33), Vector2(125.55,219.44), Vector2(123.82,244.09),
	Vector2(120.07,253.86), Vector2(112.7,264.79), Vector2(102.33,275.32), Vector2(90.86,282.7),
	Vector2(79.05,286.42), Vector2(67.12,289.09), Vector2(54.5,288.39), Vector2(38.95,283.11),
	Vector2(25.61,275.6), Vector2(14.3,264.76), Vector2(5.74,250.58), Vector2(1.13,235.47)
]
# Lap distance and altitude in metres, from the start line: EU-DEM v1.1 (Copernicus, 25 m) through
# OpenTopoData, sampled every 20 m along the mapped trace, smoothed over about 60 m and kept every
# 40 m. The line sits high on the side of the valley; the road falls about 39 m to the bottom of the
# valley between Turns 3 and 4 and climbs back.
const PROFILE := [
	Vector2(0,243.0), Vector2(40,243.3), Vector2(80,244.0), Vector2(120,244.5), Vector2(160,244.4), Vector2(200,242.4),
	Vector2(240,239.8), Vector2(280,237.2), Vector2(320,235.2), Vector2(360,234.4), Vector2(400,234.1), Vector2(441,234.4),
	Vector2(481,234.5), Vector2(521,233.2), Vector2(561,230.9), Vector2(601,227.8), Vector2(641,227.1), Vector2(681,227.3),
	Vector2(721,227.3), Vector2(761,226.7), Vector2(801,226.3), Vector2(841,226.4), Vector2(881,226.7), Vector2(921,226.3),
	Vector2(961,225.6), Vector2(1001,225.4), Vector2(1041,225.0), Vector2(1081,223.2), Vector2(1121,219.6), Vector2(1161,216.8),
	Vector2(1201,215.2), Vector2(1241,214.2), Vector2(1281,213.5), Vector2(1322,211.3), Vector2(1362,208.3), Vector2(1402,206.9),
	Vector2(1442,206.4), Vector2(1482,205.7), Vector2(1522,205.5), Vector2(1562,205.9), Vector2(1602,206.9), Vector2(1642,208.7),
	Vector2(1682,211.2), Vector2(1722,213.4), Vector2(1762,214.3), Vector2(1802,214.3), Vector2(1842,214.3), Vector2(1882,214.4),
	Vector2(1922,214.6), Vector2(1962,214.6), Vector2(2002,215.5), Vector2(2042,218.0), Vector2(2082,220.6), Vector2(2122,222.8),
	Vector2(2162,224.8), Vector2(2203,226.5), Vector2(2243,228.2), Vector2(2283,230.0), Vector2(2323,231.5), Vector2(2363,230.5),
	Vector2(2403,228.0), Vector2(2443,227.4), Vector2(2483,227.1), Vector2(2523,227.1), Vector2(2563,227.9), Vector2(2603,229.9),
	Vector2(2643,231.7), Vector2(2683,232.6), Vector2(2723,231.9), Vector2(2763,230.8), Vector2(2803,230.7), Vector2(2843,231.2),
	Vector2(2883,232.1), Vector2(2923,233.3), Vector2(2963,234.6), Vector2(3003,235.5), Vector2(3043,236.5), Vector2(3084,236.9),
	Vector2(3124,236.4), Vector2(3164,236.1), Vector2(3204,235.9), Vector2(3244,235.7), Vector2(3284,235.2), Vector2(3324,235.0),
	Vector2(3364,234.7), Vector2(3404,234.2), Vector2(3444,233.9), Vector2(3484,233.5), Vector2(3524,231.8), Vector2(3564,230.0),
	Vector2(3604,228.7), Vector2(3644,227.4), Vector2(3684,226.7), Vector2(3724,226.3), Vector2(3764,227.3), Vector2(3804,230.0),
	Vector2(3844,231.1), Vector2(3884,231.3), Vector2(3924,232.3), Vector2(3965,233.4), Vector2(4005,235.6), Vector2(4045,239.1),
	Vector2(4085,241.9), Vector2(4125,243.3), Vector2(4165,242.6), Vector2(4205,240.8), Vector2(4245,239.9), Vector2(4285,240.5),
	Vector2(4325,241.9), Vector2(4365,242.8), Vector2(4381,243.0)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data. The timing data also marks two kinks, 1A after
# Turn 1 and 12A after Turn 12, which are left as part of the straights here.
const BENDS := [
	[3,11,"TURN 1"], [18,31,"TURN 2"], [32,37,"TURN 3"], [42,46,"TURN 4"],
	[47,58,"TURN 5"], [64,68,"TURN 6"], [70,73,"TURN 7"], [74,80,"TURN 8"],
	[81,88,"TURN 9"], [90,94,"TURN 10"], [95,102,"TURN 11"], [105,110,"TURN 12"],
	[113,125,"TURN 13"], [126,139,"TURN 14"]
]
const BRAKING := [0, 1, 2, 5, 11, 12]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.779,-0.627)
	land_tint = Color("#5b6b45")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 28.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# The pit lane leaves the road inside Turn 14 and rejoins before Turn 1, on the right of the
	# start straight, as OpenStreetMap shows it.
	pit_from = -480.0
	pit_to = 320.0
	pit_box_from = -150.0
	# The profile's mean height, about 228 m, thins the air.
	apply_profile(PROFILE,LAP_METRES)
	# The sprint ends after Turn 3, where the first timing sector ends.
	sprint_finish = bends[2].y+50

func _init() -> void:
	# Dry summer grass on the valley sides.
	grass_color = Color("#8f9a5c")
	verge_color = Color("#94a062")

# Run-off outside the heavy braking zones and the fast bends, gravel in the game.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 1, 3, 4, 10, 11, 12]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+260 or s>length_m-300 or in_landmark_zone(s,side)

func build_scenery() -> void:
	build_start_bridge("H U N G A R O R I N G")
	build_corner_boards(BENDS,BRAKING)
	# Pit garages on the right of the start straight and the main grandstand on the left.
	build_pit_garages(Color("#3c7a4a"))
	# A large screen beyond the outside of Turn 1 marks the end of the main straight.
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	for section in range(6):
		grandstand(LINE-110+section*29,-18,27.5,6,Color("#b8463c"),true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# Spectators fill the valley sides: stands outside Turn 1, Turn 2, Turn 4 and Turn 6.
	for bend_index in [0, 1, 3, 5]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		var outside := outside_of(corner)
		grandstand(middle,outside*32,30,5,Color("#3c7a4a"))
		crowd_spots.append(road(middle,outside*36)+Vector3.UP*3.0)
	# Oak and acacia woods on the hills around the valley.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1986
	build_forest(rng,520)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Gödöllő Hills around the valley, Budapest far to the south-west.
	return [[0,360,"hills",2.0,0.7],[200,245,"city",0.5,0.35]]
