extends "res://src/tracks/hill_track.gd"

# Red Bull Ring, Spielberg: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/at-1969.geojson
# The trace runs clockwise. Its first point is moved 21 m up the straight onto the start line, which
# lies 126 m beyond the timing line, located from Formula 1 timing position data.
const LAP_METRES := 4326.0
const POINTS := [
	Vector2(0,0), Vector2(0,-68.03), Vector2(-1.36,-289.44), Vector2(1.34,-303.96),
	Vector2(12.46,-311.16), Vector2(47.66,-318.92), Vector2(129.44,-351.35), Vector2(222.04,-385.51),
	Vector2(302.39,-410.35), Vector2(380.75,-431.65), Vector2(538.21,-458.74), Vector2(580.32,-466.55),
	Vector2(631.61,-482.07), Vector2(694,-510.35), Vector2(782.33,-561.35), Vector2(863.8,-608.62),
	Vector2(873.43,-610.21), Vector2(882.45,-607.34), Vector2(885,-598.77), Vector2(883.53,-581.12),
	Vector2(875.66,-526.79), Vector2(863.71,-473.55), Vector2(848.71,-419.25), Vector2(829.89,-368.77),
	Vector2(804.27,-311.27), Vector2(720.05,-137.13), Vector2(686.72,-56.28), Vector2(631.01,122.7),
	Vector2(622.05,136.1), Vector2(609.54,142.47), Vector2(597.45,142.93), Vector2(585.97,138.94),
	Vector2(576.16,131.26), Vector2(555.07,106.28), Vector2(541.68,87.41), Vector2(525.35,54.86),
	Vector2(517.34,21.79), Vector2(515.04,-16.32), Vector2(519.01,-55.98), Vector2(532.14,-94.99),
	Vector2(597.92,-242.62), Vector2(600.85,-264.03), Vector2(599.31,-282.49), Vector2(593,-299.88),
	Vector2(582.8,-316.49), Vector2(568.74,-328.98), Vector2(552.17,-338.07), Vector2(536.16,-343.18),
	Vector2(517.75,-345.33), Vector2(503.38,-344.07), Vector2(352.84,-304.04), Vector2(335.75,-295.14),
	Vector2(317.91,-278.63), Vector2(306.66,-257.08), Vector2(302.85,-234.5), Vector2(306.34,-208.65),
	Vector2(314.14,-191.26), Vector2(328.52,-171.74), Vector2(342.59,-153.23), Vector2(353.82,-134.46),
	Vector2(361.28,-113.58), Vector2(368.02,-89.59), Vector2(370.96,-57.79), Vector2(369.49,-25.84),
	Vector2(310.98,214.83), Vector2(266.6,400.1), Vector2(261.02,419.4), Vector2(249.31,436.61),
	Vector2(233.56,449.14), Vector2(214.55,457.46), Vector2(191.29,461.44), Vector2(54.6,465.37),
	Vector2(42.41,464.48), Vector2(34.4,460), Vector2(28.88,453.93), Vector2(21.17,436.17),
	Vector2(14.72,413.68), Vector2(8.7,385.2), Vector2(4.12,353.51), Vector2(1.9,316.82)
]
# Lap distance and altitude in metres, from the start line: Austria's 10 m digital terrain model
# (DGM, offene Daten Österreichs, CC BY 4.0) read through the Mapzen terrain tiles, sampled every
# 20 m along the mapped trace, smoothed over about 60 m and kept every 40 m. The road climbs about
# 64 m from the line to the top of Turn 3.
# https://github.com/tilezen/joerd/blob/master/docs/data-sources.md
const PROFILE := [
	Vector2(0,677.2), Vector2(40,678.1), Vector2(80,678.6), Vector2(121,679.9), Vector2(161,681.7), Vector2(201,682.8),
	Vector2(241,686.0), Vector2(282,690.5), Vector2(322,693.4), Vector2(362,695.2), Vector2(402,696.2), Vector2(442,696.5),
	Vector2(483,696.3), Vector2(523,695.9), Vector2(563,695.7), Vector2(603,696.0), Vector2(644,696.6), Vector2(684,697.6),
	Vector2(724,698.6), Vector2(764,699.6), Vector2(804,700.5), Vector2(845,701.7), Vector2(885,703.2), Vector2(925,705.3),
	Vector2(965,708.0), Vector2(1006,711.1), Vector2(1046,714.8), Vector2(1086,719.1), Vector2(1126,723.8), Vector2(1166,728.6),
	Vector2(1207,733.4), Vector2(1247,738.1), Vector2(1287,740.5), Vector2(1327,740.9), Vector2(1368,740.5), Vector2(1408,739.5),
	Vector2(1448,737.8), Vector2(1488,735.8), Vector2(1528,734.0), Vector2(1569,732.3), Vector2(1609,731.1), Vector2(1649,730.2),
	Vector2(1689,729.3), Vector2(1730,728.2), Vector2(1770,726.9), Vector2(1810,725.6), Vector2(1850,724.2), Vector2(1890,722.4),
	Vector2(1931,720.5), Vector2(1971,718.6), Vector2(2011,716.4), Vector2(2051,714.1), Vector2(2091,711.9), Vector2(2132,709.6),
	Vector2(2172,707.7), Vector2(2212,706.6), Vector2(2252,706.2), Vector2(2293,706.5), Vector2(2333,707.1), Vector2(2373,707.7),
	Vector2(2413,708.4), Vector2(2453,708.9), Vector2(2494,709.5), Vector2(2534,709.5), Vector2(2574,708.6), Vector2(2614,706.9),
	Vector2(2655,704.3), Vector2(2695,701.0), Vector2(2735,697.5), Vector2(2775,694.4), Vector2(2815,692.0), Vector2(2856,690.5),
	Vector2(2896,689.9), Vector2(2936,690.0), Vector2(2976,690.7), Vector2(3017,691.5), Vector2(3057,692.2), Vector2(3097,692.5),
	Vector2(3137,692.7), Vector2(3177,693.3), Vector2(3218,694.5), Vector2(3258,696.3), Vector2(3298,698.1), Vector2(3338,699.3),
	Vector2(3379,700.3), Vector2(3419,700.8), Vector2(3459,701.0), Vector2(3499,700.8), Vector2(3539,700.2), Vector2(3580,699.4),
	Vector2(3620,698.3), Vector2(3660,696.4), Vector2(3700,694.3), Vector2(3741,691.9), Vector2(3781,689.1), Vector2(3821,686.1),
	Vector2(3861,683.5), Vector2(3901,681.8), Vector2(3942,680.8), Vector2(3982,680.2), Vector2(4022,679.7), Vector2(4062,679.1),
	Vector2(4103,678.6), Vector2(4143,678.1), Vector2(4183,677.7), Vector2(4223,677.6), Vector2(4263,677.5), Vector2(4304,677.3),
	Vector2(4326,677.2)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data: Turn 2 is the kink on the climb and Turn 5 the
# fast right on the way down from Turn 4.
const BENDS := [
	[2,4,"TURN 1"], [10,14,"TURN 2"], [15,19,"TURN 3"], [27,32,"TURN 4"],
	[34,39,"TURN 5"], [40,49,"TURN 6"], [50,57,"TURN 7"], [58,63,"TURN 8"],
	[65,70,"TURN 9"], [71,75,"TURN 10"]
]
const BRAKING := [0, 2, 3, 5, 6, 8, 9]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.966,0.257)
	land_tint = Color("#3e5642")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 25.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 6
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -260.0
	pit_to = 180.0
	pit_box_from = -110.0
	# The profile's mean height, about 705 m, thins the air.
	apply_profile(PROFILE,LAP_METRES)
	# The sprint ends over the top of the hill, after Turn 3.
	sprint_finish = bends[2].y+50

func _init() -> void:
	# Styrian meadow.
	grass_color = Color("#76904c")
	verge_color = Color("#7f9655")
	# Wide asphalt run-off, edged with gravel only in places.
	runoff_paved = true

func has_outside_runoff(s: float) -> bool:
	for i in [0, 2, 3, 5, 6, 8, 9]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

func build_scenery() -> void:
	build_start_bridge("S P I E L B E R G")
	build_corner_boards(BENDS,BRAKING)
	# Pit garages on the right of the start straight and a grandstand on the left.
	build_pit_garages(Color("#c23a2e"))
	# A large screen beyond the outside of Turn 1 marks the end of the main straight.
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	for section in range(5):
		grandstand(LINE-80+section*29,-18,27.5,6,Color("#b0423a"),true)
	crowd_spots.append(road(LINE-10,-26)+Vector3.UP*3.0)
	# Stands on the hillside outside Turn 1, Turn 3 and Turn 4.
	for bend_index in [0, 2, 3]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		var outside := outside_of(corner)
		grandstand(middle,outside*32,30,5,Color("#b0423a"))
		crowd_spots.append(road(middle,outside*36)+Vector3.UP*3.0)
	# Spruce and pine on the Styrian slopes around the circuit.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1969
	build_forest(rng,520)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The snow-capped Seckau Alps to the north and lower forested ranges to the south.
	return [[280,80,"snow",8.0,0.55],[80,280,"mountains",4.0,0.45]]
