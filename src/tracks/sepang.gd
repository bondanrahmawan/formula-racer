extends "res://src/tracks/mapped_city.gd"

# Sepang International Circuit: projected longitude/latitude in metres, rotated to put the start
# straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/my-1999.geojson
# The trace runs clockwise. The game's first point is the start line, where OpenStreetMap marks the
# start and finish (the race is exactly 56 laps, so the start and the timing line are one line);
# the map's own first point lies 302 m on down the start straight.
const LAP_METRES := 5543.0
const POINTS := [
	Vector2(0,0), Vector2(0,-302.11), Vector2(-1.67,-602.88), Vector2(0.49,-616.53),
	Vector2(7.65,-628.46), Vector2(17.28,-636.29), Vector2(29.84,-640.01), Vector2(43.63,-639.51),
	Vector2(57.66,-633.42), Vector2(67.63,-620.96), Vector2(71.41,-604.85), Vector2(66.34,-586.75),
	Vector2(51.53,-553.57), Vector2(52.54,-542.02), Vector2(61.33,-531.66), Vector2(72.74,-527.66),
	Vector2(88.28,-529.59), Vector2(104.58,-538.59), Vector2(134.86,-559.66), Vector2(153.02,-568.18),
	Vector2(174.13,-573.02), Vector2(195.11,-574.53), Vector2(218.61,-572.72), Vector2(276.05,-562.63),
	Vector2(302.52,-551.47), Vector2(329.14,-535.05), Vector2(345.88,-519.29), Vector2(364.25,-495.6),
	Vector2(377.76,-471.17), Vector2(384.87,-446.12), Vector2(419.05,-305.81), Vector2(451.54,-200.28),
	Vector2(476,-129.45), Vector2(492.67,-83.73), Vector2(497.71,-67.97), Vector2(496.39,-56.6),
	Vector2(489.42,-47.22), Vector2(476.74,-44.63), Vector2(368.95,-33.74), Vector2(313.29,-26.31),
	Vector2(245.62,-15.02), Vector2(219.09,-5.03), Vector2(199.77,6.97), Vector2(179.6,28.59),
	Vector2(165.65,50.47), Vector2(158.25,72.73), Vector2(155.55,94.92), Vector2(157.48,120.57),
	Vector2(165.58,147.26), Vector2(177.36,166.66), Vector2(213.08,205.49), Vector2(222.37,223.91),
	Vector2(229.78,252.33), Vector2(228.75,275.98), Vector2(223.86,299), Vector2(214.66,317.23),
	Vector2(199.95,333.03), Vector2(-44.75,516.43), Vector2(-56.04,516.67), Vector2(-68.43,511.04),
	Vector2(-142.64,470.93), Vector2(-149.05,460.08), Vector2(-151,447.67), Vector2(-147.56,263.36),
	Vector2(-154.51,89.5), Vector2(-162.79,-6.15), Vector2(-169.41,-15.68), Vector2(-181.28,-19.49),
	Vector2(-195.42,-12.56), Vector2(-237.84,51.91), Vector2(-253.82,65.5), Vector2(-276.57,74.12),
	Vector2(-299.8,77.57), Vector2(-332.34,74.29), Vector2(-359.38,67.76), Vector2(-385.64,59.62),
	Vector2(-418.55,40.94), Vector2(-451.63,14.23), Vector2(-458.93,0.41), Vector2(-460.07,-12.37),
	Vector2(-456.32,-26.45), Vector2(-448.01,-37.29), Vector2(-258.34,-234.49), Vector2(-251.78,-248.8),
	Vector2(-249.22,-267.65), Vector2(-252.84,-288.76), Vector2(-286.31,-368.53), Vector2(-291.17,-389.51),
	Vector2(-292.62,-414.12), Vector2(-290.76,-435.48), Vector2(-280.5,-474.79), Vector2(-267.22,-501.07),
	Vector2(-251.89,-517.6), Vector2(-219.04,-538.81), Vector2(-195.12,-545.32), Vector2(-180.84,-545.45),
	Vector2(-165.63,-534.37), Vector2(-158.49,-512.55), Vector2(-69.01,334.11), Vector2(-59.4,346.88),
	Vector2(-39.89,357.17), Vector2(-22.7,354.04), Vector2(-5.79,340.07), Vector2(0,315.45)
]
# Lap distance and altitude in metres, from the start line: NASA SRTM 30 m elevation sampled every
# 20 m along the mapped trace through OpenTopoData, with spikes of a single sample removed,
# smoothed over about 100 m and kept every 40 m. SRTM reads the roofs of the main grandstand and
# the pit building, so within 40 m of them, from the back straight round Turn 15 to just past the
# start line, the road runs straight between the heights either side. The road falls from Turn 1
# to its lowest point at Turn 3, climbs to Turn 4, and climbs again from the Turn 9 hairpin to its
# highest point at Turn 11.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,38.7), Vector2(40,38.9), Vector2(80,39), Vector2(120,39.1), Vector2(160,39.3), Vector2(200,39.4),
	Vector2(240,39.5), Vector2(280,39.7), Vector2(320,39.7), Vector2(360,39.7), Vector2(400,39.5), Vector2(440,39.5),
	Vector2(480,39.8), Vector2(520,40.2), Vector2(560,41), Vector2(600,42.4), Vector2(640,43.4), Vector2(680,43.2),
	Vector2(720,41.6), Vector2(760,38.7), Vector2(800,36.6), Vector2(840,36), Vector2(880,35.3), Vector2(920,33.4),
	Vector2(960,31.5), Vector2(1000,30), Vector2(1040,28.3), Vector2(1080,26.3), Vector2(1120,24.8), Vector2(1160,24.2),
	Vector2(1200,24.3), Vector2(1240,24.9), Vector2(1280,26), Vector2(1320,27.3), Vector2(1360,28.3), Vector2(1400,28.9),
	Vector2(1440,29.4), Vector2(1480,30.8), Vector2(1520,33.8), Vector2(1560,37.5), Vector2(1600,40), Vector2(1640,40.5),
	Vector2(1680,40), Vector2(1720,39.6), Vector2(1760,39.6), Vector2(1800,39.7), Vector2(1840,39.2), Vector2(1880,38.6),
	Vector2(1920,38.8), Vector2(1960,39.8), Vector2(2000,40.7), Vector2(2040,41.3), Vector2(2080,41.5), Vector2(2120,41),
	Vector2(2160,40.2), Vector2(2200,39.7), Vector2(2240,40), Vector2(2280,40.7), Vector2(2320,41), Vector2(2360,41),
	Vector2(2400,40.7), Vector2(2440,40), Vector2(2480,39.6), Vector2(2520,39.6), Vector2(2560,39.9), Vector2(2600,40.2),
	Vector2(2640,40.4), Vector2(2680,40.3), Vector2(2720,40), Vector2(2760,39.5), Vector2(2800,38.7), Vector2(2840,37.3),
	Vector2(2880,36.3), Vector2(2920,36.7), Vector2(2960,38.2), Vector2(3000,39.3), Vector2(3040,39.5), Vector2(3080,39.2),
	Vector2(3120,39.1), Vector2(3160,39.3), Vector2(3200,40.4), Vector2(3240,42.7), Vector2(3280,45.5), Vector2(3320,47.4),
	Vector2(3360,48.4), Vector2(3400,49.2), Vector2(3440,50.6), Vector2(3480,51.9), Vector2(3520,51.9), Vector2(3560,50.1),
	Vector2(3600,47.3), Vector2(3640,44.9), Vector2(3680,43.6), Vector2(3720,43.1), Vector2(3760,42.6), Vector2(3800,41.3),
	Vector2(3840,39), Vector2(3880,36.7), Vector2(3920,35.5), Vector2(3960,35.4), Vector2(4000,35.6), Vector2(4040,35.6),
	Vector2(4080,35.9), Vector2(4120,36.2), Vector2(4160,36), Vector2(4200,35.6), Vector2(4240,35.6), Vector2(4280,35.9),
	Vector2(4320,35.8), Vector2(4360,35.4), Vector2(4400,35.1), Vector2(4440,35.1), Vector2(4480,35.2), Vector2(4520,35.3),
	Vector2(4560,35.5), Vector2(4600,35.6), Vector2(4640,35.7), Vector2(4680,35.9), Vector2(4720,36), Vector2(4760,36.1),
	Vector2(4800,36.3), Vector2(4840,36.4), Vector2(4880,36.5), Vector2(4920,36.7), Vector2(4960,36.8), Vector2(5000,36.9),
	Vector2(5040,37.1), Vector2(5080,37.2), Vector2(5120,37.3), Vector2(5160,37.5), Vector2(5200,37.6), Vector2(5240,37.7),
	Vector2(5280,37.9), Vector2(5320,38), Vector2(5360,38.1), Vector2(5400,38.3), Vector2(5440,38.4), Vector2(5480,38.5),
	Vector2(5520,38.7), Vector2(5543,38.7)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering follows the
# corners OpenStreetMap names along the trace: Turn 1 is the right hairpin at the end of the start
# straight, Turn 9 the left hairpin, Turn 14 the right onto the back straight and Turn 15 the left
# hairpin onto the start straight.
const BENDS := [
	[2,11,"TURN 1"], [12,17,"TURN 2"], [18,28,"TURN 3"], [33,37,"TURN 4"],
	[40,49,"TURN 5"], [50,56,"TURN 6"], [57,59,"TURN 7"], [60,62,"TURN 8"],
	[65,68,"TURN 9"], [69,76,"TURN 10"], [77,81,"TURN 11"], [82,85,"TURN 12"],
	[86,93,"TURN 13"], [94,97,"TURN 14"], [98,103,"TURN 15"]
]
const BRAKING := [0, 3, 8, 13, 14]
const Map := preload("res://src/tracks/sepang_map.gd")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, cream and pale grey; and the
# white of the control tower's roof.
const FACADES := [Color("#f1efe9"),Color("#e8dcc4"),Color("#cfd0cc")]
const GRANDSTAND_ROOF := Color("#f4f4f0")

# The middle of the pit lane from the back straight round the outside of Turn 15 to the start
# straight, in plan metres, from OpenStreetMap. Its last four points bring it over to the
# straight's own pit lane.
const PIT_LANE: Array[Vector2] = [
	Vector2(-42.3,356.7), Vector2(-28.0,361.7), Vector2(-19.9,362.7), Vector2(-8.7,360.7), Vector2(-0.6,357.7),
	Vector2(14.8,352.8), Vector2(28.3,346.7), Vector2(35.5,342.7), Vector2(43.2,337.2), Vector2(49.5,331.5),
	Vector2(54.4,323.7), Vector2(59.3,315.3), Vector2(61.5,309.4), Vector2(63.2,303.0), Vector2(63.9,296.4),
	Vector2(63.4,288.8), Vector2(60.0,276.1), Vector2(56.5,262.7), Vector2(27.2,144.4), Vector2(23.9,131.1),
	Vector2(22.5,122.0), Vector2(21.5,112.1), Vector2(20.7,96.3), Vector2(19.9,78.8), Vector2(19.3,58.0),
	Vector2(16.4,42.0), Vector2(13.4,28.0), Vector2(12.0,15.0), Vector2(11.8,-10.0)
]

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(0.997,0.077)
	land_tint = Color("#3f5c30")
	# Typical air temperature at the race, on a humid afternoon in Selangor, in °C.
	usual_temp_c = 31.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 4 onto the fast Turn 5/6 sweepers,
	# Sector 2 ends exiting Turn 11 approaching Turn 12.
	sector_splits = Vector2(bends[3].y+80.0-LINE,bends[10].y+90.0-LINE)/length_m
	# The pit lane runs on the right of the start straight, in front of the pit building. It leaves
	# the road on the way out of Turn 15, goes round behind the bend's exit on its own path
	# (PIT_LANE is its middle) and joins the road again just before Turn 1.
	pit_from = -360.0
	pit_to = 540.0
	pit_taper = 20.0
	pit_exit_taper = 40.0
	pit_box_from = 60.0
	pit_side = 1.0
	for point: Vector2 in PIT_LANE: pit_survey.append(point*plan_scale)
	pit_stretches = [Vector2(20,345)]
	pit_path_join = 8.0
	pit_in_sign = Vector2(8,19)
	pit_entry_speed = 18.0
	pit_limit_from = 200.0
	pit_limit_to = 770.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber: positive camber through Turn 1, the fast Turn 5/6 sweepers,
	# the Turn 9 hairpin, and the heavy-braking Turns 14 and 15. Localized banking only subdivides
	# these corners so straight-line geometry stays lean.
	apply_banking([
		[bends[0].x,bends[0].y,3.0],
		[bends[4].x,bends[4].y,3.5],
		[bends[5].x,bends[5].y,3.5],
		[bends[8].x,bends[8].y,2.5],
		[bends[13].x,bends[13].y,3.0],
		# The 2016 reconstruction raised the inside by roughly one
		# metre. Spread the reverse slope across the playable road.
		[bends[14].x,bends[14].y,-3.55]
	],40.0)
	# The sprint ends after Turn 4.
	sprint_finish = bends[3].y+50

func _init() -> void:
	# The circuit sits on low rolling ground cut out of oil palm plantations: tropical grass
	# that rises and falls with the real Selangor SRTM hillsides beyond the road.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 50.0
	upland_rise = 0.0
	upland_reach = Vector2(60.0,240.0)
	upland_grade = 0.25
	upland_seed = 1999
	# Tropical Malaysian turf and Sepang's crimson-red and white kerbs.
	grass_color = Color("#587d3b")
	verge_color = Color("#648844")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#c82b2b")
	# The run-off areas, measured from the satellite imagery of July 2025 (track.gd runoff_zones):
	# gravel nearly everywhere, behind teal bands at Turns 1 and 14, behind a strip of asphalt at
	# Turns 4, 5, 7, 8, 13 and 14, and behind a wide paved area at Turn 12.
	runoff_paved = false
	shared_footbridges = false
	cover_tints = {GroundCover.ASPHALT:Color("#5b5c5e"),GroundCover.CONCRETE:Color("#b5b0a4"),GroundCover.GRAVEL:Color("#d8be91"),
		GroundCover.EARTH:Color("#a08560"),GroundCover.GRASS:Color("#648844"),GroundCover.PITCH:Color("#8f4a3c")}
	const ASPHALT := Boundary.Ground.ASPHALT
	const SHALLOW := Boundary.Ground.SHALLOW
	const DEEP := Boundary.Ground.DEEP
	const GRASS := Boundary.Ground.GRASS
	runoff_zones = [
		# Turn 1.
		[612.0,738.0,-1.0,[Vector2(612,17),Vector2(614,22),Vector2(626,32),Vector2(634,46),Vector2(638,62),Vector2(642,74),Vector2(656,66),
			Vector2(666,63),Vector2(676,59),Vector2(684,53),Vector2(694,49),Vector2(702,44),Vector2(712,39),Vector2(720,35),
			Vector2(728,32),Vector2(738,17)],
			ASPHALT,DEEP,8.0,0.0,0.0,7.0],
		# Turn 3.
		[894.0,1348.0,-1.0,[Vector2(894,17),Vector2(902,20),Vector2(926,24),Vector2(952,29),Vector2(984,34),Vector2(1016,37),Vector2(1046,41),
			Vector2(1056,46),Vector2(1080,51),Vector2(1106,59),Vector2(1132,69),Vector2(1154,73),Vector2(1178,79),Vector2(1198,83),
			Vector2(1222,84),Vector2(1246,80),Vector2(1270,74),Vector2(1294,61),Vector2(1316,47),Vector2(1336,31),Vector2(1348,17)],
			SHALLOW,DEEP,2.1,0.0,0.0],
		# Turn 4.
		[1590.0,1694.0,-1.0,[Vector2(1590,17),Vector2(1594,21),Vector2(1598,35),Vector2(1604,63),Vector2(1608,93),Vector2(1611,103),Vector2(1618,95),
			Vector2(1626,83),Vector2(1640,71),Vector2(1660,58),Vector2(1678,49),Vector2(1688,28),Vector2(1694,17)],
			ASPHALT,DEEP,10.0,0.0,0.0],
		# Turn 5.
		[1792.0,2100.0,1.0,[Vector2(1792,17),Vector2(1798,19),Vector2(1828,21),Vector2(1860,27),Vector2(1894,36),Vector2(1926,43),Vector2(1954,55),
			Vector2(1974,62),Vector2(1994,68),Vector2(2014,70),Vector2(2036,73),Vector2(2054,79),Vector2(2070,62),Vector2(2084,40),
			Vector2(2100,17)],
			ASPHALT,DEEP,6.0,0.0,0.0],
		# Turn 6.
		[2128.0,2402.0,-1.0,[Vector2(2128,17),Vector2(2134,19),Vector2(2160,29),Vector2(2178,50),Vector2(2196,67),Vector2(2220,75),Vector2(2242,85),
			Vector2(2256,88),Vector2(2274,84),Vector2(2308,68),Vector2(2356,48),Vector2(2394,28),Vector2(2402,17)],
			SHALLOW,DEEP,2.1,0.0,0.0],
		# Turns 7 and 8.
		[2582.0,2834.0,-1.0,[Vector2(2582,17),Vector2(2588,28),Vector2(2598,49),Vector2(2606,71),Vector2(2612,81),Vector2(2626,81),Vector2(2656,70),
			Vector2(2682,62),Vector2(2696,56),Vector2(2710,55),Vector2(2724,57),Vector2(2744,59),Vector2(2764,58),Vector2(2782,53),
			Vector2(2804,42),Vector2(2824,33),Vector2(2834,17)],
			ASPHALT,DEEP,7.0,0.0,0.0],
		# Turn 9: gravel on the way in, then grass.
		[3160.0,3200.0,1.0,[Vector2(3160,17),Vector2(3166,30),Vector2(3178,49),Vector2(3182,63),Vector2(3187,70),Vector2(3192,67),Vector2(3200,64)],
			SHALLOW,DEEP,2.1,0.0,0.0],
		[3200.0,3318.0,1.0,[Vector2(3200,64),Vector2(3206,62),Vector2(3212,52),Vector2(3228,47),Vector2(3264,38),Vector2(3304,29),Vector2(3318,17)],
			GRASS,GRASS,2.1,0.0,0.0],
		# Turns 10 and 11.
		[3278.0,3680.0,-1.0,[Vector2(3278,17),Vector2(3312,29),Vector2(3340,38),Vector2(3362,44),Vector2(3388,48),Vector2(3414,49),Vector2(3442,49),
			Vector2(3474,44),Vector2(3510,39),Vector2(3536,45),Vector2(3556,57),Vector2(3570,68),Vector2(3584,72),Vector2(3608,66),
			Vector2(3634,56),Vector2(3658,42),Vector2(3674,26),Vector2(3680,17)],
			SHALLOW,DEEP,2.1,0.0,0.0],
		# Turn 12.
		[3848.0,4038.0,1.0,[Vector2(3848,17),Vector2(3854,20),Vector2(3864,28),Vector2(3880,44),Vector2(3900,77),Vector2(3904,82),Vector2(3918,86),
			Vector2(3938,87),Vector2(3966,82),Vector2(4002,69),Vector2(4026,46),Vector2(4034,23),Vector2(4038,17)],
			ASPHALT,DEEP,38.0,0.0,0.0],
		# Turns 13 and 14.
		[3974.0,4340.0,-1.0,[Vector2(3974,17),Vector2(4012,32),Vector2(4034,43),Vector2(4060,53),Vector2(4082,62),Vector2(4108,73),Vector2(4128,80),
			Vector2(4154,82),Vector2(4182,85),Vector2(4206,83),Vector2(4226,82),Vector2(4238,79),Vector2(4252,68),Vector2(4264,57),
			Vector2(4284,45),Vector2(4312,36),Vector2(4332,24),Vector2(4340,17)],
			ASPHALT,DEEP,17.0,0.0,0.0,7.0],
		# Turn 15, up to the pit entry.
		[5106.0,5186.0,1.0,[Vector2(5106,17),Vector2(5112,21),Vector2(5140,50),Vector2(5152,94),Vector2(5158,88),Vector2(5166,82),Vector2(5184,74),Vector2(5186,17)],
			SHALLOW,DEEP,2.1,0.0,0.0],
	]

# The pit lane's own path only narrows the run-off beside it. The gravel of Turn 15 before the pit
# entry runs on past the path's first metres. Beyond it the wall stays on the level ground beside
# the road, 28 m out.
func pit_room(s: float) -> float:
	var d := pit_approach(s)
	if d<0.0: return INF
	return minf(super.pit_room(s),29.2) if d>40.0 and d<220.0 else super.pit_room(s)

# The tyre wall behind that gravel goes on from the road's own to the wall of the pit lane.
const TURN_15_WALL: Array[Vector2] = [Vector2(13,420),Vector2(30,402),Vector2(40.5,384),Vector2(47,366),Vector2(49,350)]
func spare_walls() -> Array[PackedVector3Array]:
	var from := LINE+5173.0
	var line := PackedVector3Array([verge_floor(from,wall_at(from,1.0))])
	for point in TURN_15_WALL: line.append(forest_floor(Vector3(point.x,0,point.y)*plan_scale))
	return [line]

# The ground between that wall, the end of the gravel and the pit lane.
const TURN_15_GROUND: Array[Vector2] = [Vector2(-10,412),Vector2(-10,427),Vector2(15,426),Vector2(34,406),Vector2(45,387),Vector2(52,367),
	Vector2(54,350),Vector2(50,332),Vector2(58,318),Vector2(62,304),Vector2(26,298),Vector2(16,322),Vector2(4,345),Vector2(-3,370)]
func spare_ground() -> Array[PackedVector2Array]:
	var outline := PackedVector2Array()
	for point in TURN_15_GROUND: outline.append(point*plan_scale)
	return [outline]

# The painted bands behind the kerbs of Turns 1 and 14 carry the title sponsor's teal.
const PETRONAS_TEAL := Color("#00a19c")
const APRON_RED := Color("#b82c2c")
func runoff_color_at(s: float) -> Color:
	var d := fposmod(s-LINE,length_m)
	return PETRONAS_TEAL if d<800.0 or d>3900.0 and d<4400.0 else Color("#4c5056")

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-300 or in_landmark_zone(s,side)

# The surveyed ground round the lap.
const Ground := preload("res://src/tracks/sepang_ground.gd")
func surveyed_cover() -> Array:
	return Ground.COVER

var lap_outline := PackedVector2Array()
func inside_lap(at: Vector2) -> bool:
	if lap_outline.is_empty():
		for point: Vector2 in POINTS: lap_outline.append(point*plan_scale)
	return Geometry2D.is_point_in_polygon(at,lap_outline)

# Inside the lap the ground is mown grass: trees stand in the mapped woods, and one in eight of the
# rest is kept. Outside it they keep off the mown and the bare ground.
func tree_allowed(location: Vector3) -> bool:
	if not town_allowed(location): return false
	var kind := ground_cover.kind_at(flat(location))
	if kind==GroundCover.WOOD: return true
	if inside_lap(flat(location)): return posmod(hash(Vector2i(flat(location))),8)==0
	return kind==GroundCover.OPEN

func minimum_reach(s: float, side: float) -> float:
	# The ground falls about 6 m behind the gravel of Turn 5: a longer bank keeps it gentle.
	var reach := super.minimum_reach(s,side)
	return reach+12.0 if side>0 and s>LINE+1960 and s<LINE+2100 else reach

func town_allowed(location: Vector3) -> bool:
	for rect in taken_ground:
		if rect.has_point(flat(location)): return false
	return not in_building(flat(location),4.0) and not bare_ground(location) and not on_hillstand(flat(location))

# outside_of() compares the road's heading at a bend's two ends, which reads a hairpin of more than
# 180 degrees the wrong way round: Turn 1 turns right through more than that. Here the turn is
# summed along the bend instead.
func outside_of(bend: Vector2) -> float:
	var turn := 0.0
	var s := bend.x
	while s<bend.y:
		var a := direction(s)
		var b := direction(minf(s+STEP,bend.y))
		turn += Vector2(a.x,a.z).angle_to(Vector2(b.x,b.z))
		s += STEP
	return -1.0 if turn>0.0 else 1.0

# trackside.gd puts fans at the braking corners. Here the spectator map has them only in the stands,
# on the hillstands and behind the barrier where build_dressing() lines them up: woods, the paddock
# and run-off lie beside the other corners.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

func build_scenery() -> void:
	build_start_bridge("S E P A N G")
	build_corner_boards(BENDS,BRAKING)
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	build_pit_garages(Color("#f2c12e"))
	Stands.build(self)
	add_screen(bends[0].x-60.0,-34.0)
	# The light gantries over the road, from the aerial photograph.
	for at: float in [1275.0,1740.0,4405.0,4765.0]: build_gantry(LINE+at)
	build_landmarks()
	build_dressing()
	# Belts of rainforest trees and oil palms behind the tyre walls and farther out, and the edge
	# of the plantations beyond, so trees stand against the sky all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(2002,[Vector2(25.0,45.0),Vector2(60.0,95.0),Vector2(115.0,150.0)],{"broadleaf":0.55,"palm":0.45},tree_allowed,20.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	# Tropical Malaysian rainforest trees and Selangor oil palms.
	# Short plantation rows behind the sweeping section.
	for j in [2,4,5,9,11]:
		for side: float in [-1,1]:
			var s := bends[j].x+8
			while s<bends[j].y:
				var lane := side*(32+2.8*sin(s*0.047))
				if tree_allowed(verge_floor(s,lane)):
					planted_rows.append(["palm",s,lane,1,11,14+2*cos(s)])
				s += 11.5
	tree_mix = {"broadleaf":0.52,"palm":0.48}
	build_forest(rng,750)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Race Control / Pit Timing Tower on the pit side near the northern end of the pit complex.
	var ts := LINE+355.0
	var tf := forest_floor(road(ts,28.0))
	if clear_of_road(tf,22.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.4,15.0,7.4),Transform3D(tb,tf+Vector3.UP*7.5),paint,shade,true,Color("#ebe9e1"))
		scenery.add_box(Vector3(10.2,3.6,10.2),Transform3D(tb,tf+Vector3.UP*16.2),paint,shade,false,Color("#2f3e4a"))
		scenery.add_box(Vector3(11.6,0.75,11.6),Transform3D(tb,tf+Vector3.UP*18.4),paint,shade,false,GRANDSTAND_ROOF)
		scenery.add_box(Vector3(7.8,0.85,7.8),Transform3D(tb,tf+Vector3.UP*11.0),paint,flat,false,APRON_RED)
		scenery.add_box(Vector3(7.8,0.55,7.8),Transform3D(tb,tf+Vector3.UP*12.0),paint,flat,false,STAND_YELLOW)

# The named grass banks for spectators, all outside the lap, as OpenStreetMap outlines them: flat x, z
# points in plan metres.
const HILLSTANDS := {
	"K2": [164,-612,181,-610,230,-616,272,-614,338,-595,359,-586,400,-562,416,-573,426,-586,435,-619,432,-636,422,-645,352,-663,324,-673,317,-672,316,-666,342,-651,339,-646,407,-611,405,-607,301,-663,248,-676,221,-677,187,-669,182,-640],
	"G1": [569,30,534,47,504,48,443,28,413,22,304,10,304,53,357,57,470,81,510,84,526,80,550,70,552,74,584,67],
	"G2": [304,10,283,9,241,16,211,34,202,44,187,82,186,101,198,145,241,127,235,103,235,91,245,67,267,55,304,53],
	"G3": [198,145,207,159,304,245,306,225,318,211,300,194,296,198,241,127],
	"E": [-161,558,-203,505,-223,461,-265,470,-264,507,-246,500,-203,564,-141,622,-130,603,-123,597,-124,592],
	"D": [-265,470,-272,423,-282,419,-282,404,-276,386,-265,388,-249,340,-261,335,-251,298,-248,296,-249,288,-193,296,-224,416,-223,461],
	"C3": [-249,288,-241,250,-245,210,-181,208,-193,296],
	"C1": [-576,-28,-570,-62,-558,-89,-537,-116,-541,-120,-510,-150,-488,-105,-507,-87,-520,-64,-528,-42,-528,-26],
	"C2": [-576,-28,-528,-26,-528,-6,-519,21,-504,46,-470,85,-457,95,-408,122,-375,132,-327,138,-284,134,-252,124,-224,123,-213,127,-195,142,-180,165,-181,208,-237,210,-240,186,-247,177,-308,184,-357,184,-408,172,-465,144,-507,114,-545,70,-567,25,-576,-12],
	"B": [-148,-660,-203,-657,-202,-649,-219,-646,-221,-654,-234,-653,-277,-634,-321,-601,-348,-571,-367,-545,-381,-509,-385,-449,-382,-426,-362,-369,-336,-310,-338,-274,-354,-257,-339,-236,-312,-222,-295,-241,-284,-279,-297,-307,-325,-344,-349,-399,-362,-451,-361,-487,-352,-520,-329,-561,-303,-586,-248,-621,-205,-634,-183,-633,-149,-623],
}
# How far up a bank fans stand, in metres behind the wall.
const HILL_DEPTH := 48.0
var hill_outlines: Array[PackedVector2Array] = []
func on_hillstand(at: Vector2) -> bool:
	if hill_outlines.is_empty():
		for points: Array in HILLSTANDS.values():
			var outline := PackedVector2Array()
			for k in range(0,points.size(),2): outline.append(Vector2(points[k],points[k+1])*plan_scale)
			hill_outlines.append(outline)
	for outline in hill_outlines:
		if Geometry2D.is_point_in_polygon(at,outline): return true
	return false

func crowd_open(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not bare_ground(location)

# Race-weekend dressing (dressing.gd): fans on the hillstands, walls with boards down the long
# straights, and the mall between the wings of the main grandstand.
const Stands := preload("res://src/tracks/sepang_stands.gd")
const LawnCrowd := preload("res://src/tracks/lawn_crowd.gd")
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_YELLOW := Color("#f2c12e")
const STAND_BLUE := Color("#1f4fa0")
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2000
	on_hillstand(Vector2.ZERO)
	var lawns := LawnCrowd.new(self,dressing,crowd_open)
	for outline in hill_outlines: lawns.fill(outline,rng,HILL_DEPTH)
	Stands.fill_mall(self,dressing,rng)
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>450.0: dressing.wall_run(straight[0],straight[1],-straight[2])

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Low forested hills inland to the north-east and east.
	return [[20,140,"hills",1.2,0.35]]
