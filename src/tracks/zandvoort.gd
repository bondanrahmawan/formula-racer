extends "res://src/tracks/hill_track.gd"

# Circuit Zandvoort: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/nl-1948.geojson
# The trace starts on the start/finish line and runs clockwise.
const LAP_METRES := 4259.0
const POINTS := [
	Vector2(0,0), Vector2(0,-284.95), Vector2(1.32,-390.06), Vector2(5.89,-403.51),
	Vector2(15.32,-413.91), Vector2(27.44,-420.84), Vector2(40.31,-423.28), Vector2(54.62,-420.29),
	Vector2(66.34,-413.95), Vector2(75.41,-403.75), Vector2(81.21,-390.62), Vector2(80.78,-360.24),
	Vector2(80.99,-269.36), Vector2(85.67,-228.93), Vector2(97.13,-189.51), Vector2(113.95,-155.07),
	Vector2(116.57,-139.31), Vector2(112.73,-126.41), Vector2(102.32,-107.19), Vector2(88.22,-93.53),
	Vector2(49.15,-56.07), Vector2(40.91,-42.07), Vector2(43.17,-27.37), Vector2(47.71,-15.16),
	Vector2(57.59,-4.93), Vector2(70.24,0.07), Vector2(83.44,0.02), Vector2(100.58,-7.55),
	Vector2(174.66,-70.08), Vector2(211.23,-93.88), Vector2(244.94,-109.15), Vector2(276.1,-119.39),
	Vector2(306.7,-126.39), Vector2(329.67,-128.55), Vector2(365.97,-135.26), Vector2(397.86,-145.33),
	Vector2(417.82,-158.88), Vector2(441.24,-176.63), Vector2(466.26,-205.63), Vector2(493.35,-245.24),
	Vector2(513.57,-267.56), Vector2(533.28,-283.29), Vector2(561.46,-298.8), Vector2(584.94,-307.91),
	Vector2(684.41,-342.08), Vector2(708.93,-346.2), Vector2(733.98,-344.41), Vector2(753.94,-337.87),
	Vector2(768.98,-328.33), Vector2(784.57,-316.73), Vector2(796.82,-300.98), Vector2(806.16,-282.82),
	Vector2(812.02,-263.7), Vector2(814.36,-242.77), Vector2(811.11,-217.6), Vector2(791.69,-138.33),
	Vector2(786.43,-104.51), Vector2(782.46,-8.65), Vector2(767.19,5.02), Vector2(746.17,16.72),
	Vector2(724.62,24.43), Vector2(697.98,30.52), Vector2(668.48,32.37), Vector2(635.35,30.55),
	Vector2(599.87,22.37), Vector2(575.16,10.57), Vector2(567.32,0.33), Vector2(565,-12.91),
	Vector2(569.25,-32.48), Vector2(580.3,-48.36), Vector2(599.08,-65.63), Vector2(634.43,-87.24),
	Vector2(667.08,-111.45), Vector2(695.05,-137.94), Vector2(708.07,-158.49), Vector2(708.61,-176.88),
	Vector2(702.54,-194.23), Vector2(689.61,-208.61), Vector2(667.91,-217.57), Vector2(652.12,-216.69),
	Vector2(576.83,-195.77), Vector2(504.73,-165.71), Vector2(431.86,-124.74), Vector2(373.78,-81.58),
	Vector2(338.87,-52.34), Vector2(301.4,-17.58), Vector2(266.51,17.91), Vector2(240.48,52.62),
	Vector2(230.06,63.31), Vector2(220.31,65.3), Vector2(207,57.09), Vector2(190.91,43.77),
	Vector2(175.31,41.2), Vector2(159.12,47.17), Vector2(146.59,60.9), Vector2(142.94,75.52),
	Vector2(144.09,89.13), Vector2(158.03,112), Vector2(276.68,300.46), Vector2(283.04,313.71),
	Vector2(284.95,329.16), Vector2(283.65,343.42), Vector2(280.8,353.38), Vector2(270.19,369.45),
	Vector2(255.93,379.55), Vector2(189.68,408.29), Vector2(175.77,413.2), Vector2(154.68,418.31),
	Vector2(131.41,420.11), Vector2(111.35,419.39), Vector2(81.59,411), Vector2(58.91,397.52),
	Vector2(42.01,384.9), Vector2(25.38,365.3), Vector2(14.86,346.43), Vector2(3.54,313.21),
	Vector2(0.16,287.65), Vector2(-0.19,14.28)
]
# Lap distance and height in metres from AHN, the Dutch national laser height model (0.5 m
# terrain grid, read at 2.5 m through PDOK), sampled every 20 m along the mapped trace and
# smoothed over about 80 m. AHN measures the banked surfaces; the lift the game adds to a
# banked road's centreline was taken out first, so the two are not counted twice.
# https://service.pdok.nl/rws/ahn/wcs/v1_0
const PROFILE := [
	Vector2(0,5.1), Vector2(100,5.2), Vector2(200,5.1), Vector2(300,5.2), Vector2(400,5.8), Vector2(499,6),
	Vector2(599,4.7), Vector2(699,4.6), Vector2(799,5.8), Vector2(899,1), Vector2(999,5.9), Vector2(1099,10.6),
	Vector2(1199,7.2), Vector2(1299,4.3), Vector2(1398,4.4), Vector2(1498,8.4), Vector2(1598,11.1), Vector2(1698,8.7),
	Vector2(1798,4.9), Vector2(1898,6.3), Vector2(1998,6.1), Vector2(2098,4.5), Vector2(2197,3.7), Vector2(2297,3.8),
	Vector2(2397,3.7), Vector2(2497,3.8), Vector2(2597,4.3), Vector2(2697,4.6), Vector2(2797,4.9), Vector2(2897,5.5),
	Vector2(2997,6.7), Vector2(3096,4.9), Vector2(3196,3.4), Vector2(3296,2.7), Vector2(3396,2.6), Vector2(3496,2.8),
	Vector2(3596,3.2), Vector2(3696,2), Vector2(3796,4.3), Vector2(3896,4.4), Vector2(3995,5.3), Vector2(4095,5.9),
	Vector2(4195,5.2), Vector2(4259,5.1)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,10,"TARZAN"], [15,18,"GERLACH"], [20,27,"HUGENHOLTZ"], [33,38,"HUNSERUG"],
	[39,42,"SLOTEMAKER"], [44,54,"SCHEIVLAK"], [57,64,"MASTERS"], [65,70,"BOCHT 9"],
	[73,79,"BOCHT 10"], [88,96,"HANS ERNST"], [98,104,"KUMHO"], [105,116,"ARIE LUYENDYK"]
]
# The two banked bends and their published angles in degrees.
const HUGENHOLTZ_BANK := 19.0
const LUYENDYK_BANK := 18.0

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.382,-0.924)
	land_tint = Color("#a7a477")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 19.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 5
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -200.0
	pit_to = 150.0
	pit_box_from = -90.0
	apply_profile(PROFILE,LAP_METRES)
	apply_banking([[bends[2].x,bends[2].y,HUGENHOLTZ_BANK],[bends[11].x,bends[11].y,LUYENDYK_BANK]])
	# The sprint ends beyond the banked Hugenholtz.
	sprint_finish = bends[2].y+50

func _init() -> void:
	# Dune grass and sand.
	grass_color = Color("#a3a46e")
	verge_color = Color("#c2b58a")

func has_outside_runoff(s: float) -> bool:
	# Gravel and sand on the outside of Tarzan, Hans Ernst and the Masters bends.
	for i in [0, 6, 9]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

func build_scenery() -> void:
	build_start_bridge("Z A N D V O O R T")
	build_corner_boards(BENDS,[0, 2, 8, 9])
	# Pit garages on the right of the start straight and a grandstand on the left.
	build_pit_garages(Color("#e07a1f"))
	for section in range(4):
		grandstand(LINE-60+section*29,-18,27.5,5,Color("#dc782a"),true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# Stands on the dunes outside the two banked bends, rising with the bank.
	for bend_index in [2, 11]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		# The outside of a banked bend is its high side. Hugenholtz turns nearly half a circle, so
		# comparing its entry and exit directions would not tell the side.
		var outside := signf(bank_at(middle))
		grandstand(middle,outside*30,24,4,Color("#dc782a"))
		if bend_index==2:
			for k in range(5):
				# Hugenholtz lies behind the pit straight: no pole or banner in the pits.
				if in_pits(road(middle-16+k*8,outside*40),3.0): continue
				var pole := landmark_block(Vector3(0.16,8,0.16),middle-16+k*8,outside*40,0,Color("#c0bbb0"))
				if pole!=null:
					var banner := block(Vector3(2.8,1.36,0.10),pole.to_global(Vector3(1.35,3.1,0)),Color("#ec812f"))
					banner.basis = pole.basis
		crowd_spots.append(road(middle,outside*34)+Vector3.UP*3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	tree_mix = {"conifer":0.7,"broadleaf":0.3}
	build_forest(rng,300)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The North Sea beyond the dunes to the west, the town to the south, dunes elsewhere.
	return [[200,340,"sea",0,0],[340,200,"hills",0.8,0.8],[150,205,"city",1.2,0.7]]
