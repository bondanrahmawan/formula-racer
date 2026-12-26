extends "res://src/tracks/mapped_city.gd"

# Baku City Circuit: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/az-2016.geojson
# The trace runs anticlockwise. Its first point is moved 13 m up the straight onto the start line,
# which lies 111 m beyond the timing line (the race is 111 m short of 51 laps), located from
# Formula 1 timing position data.
const LAP_METRES := 6003.0
const POINTS := [
	Vector2(0.0,0.0), Vector2(-0.0,-150.7), Vector2(-2.7,-160.5), Vector2(-9.3,-168.9),
	Vector2(-17.2,-173.4), Vector2(-30.1,-176.1), Vector2(-123.9,-173.3), Vector2(-227.6,-171.2),
	Vector2(-333.6,-170.2), Vector2(-340.7,-165.6), Vector2(-345.7,-158.0), Vector2(-349.5,-2.8),
	Vector2(-356.2,186.1), Vector2(-351.6,449.7), Vector2(-345.9,677.6), Vector2(-343.7,698.0),
	Vector2(-325.0,709.8), Vector2(-121.6,713.2), Vector2(-110.5,718.8), Vector2(-109.1,776.6),
	Vector2(-109.2,889.7), Vector2(-98.0,971.4), Vector2(-90.5,1018.3), Vector2(-77.7,1042.5),
	Vector2(-56.9,1051.0), Vector2(-28.1,1052.0), Vector2(-18.1,1060.2), Vector2(-11.2,1077.6),
	Vector2(30.2,1242.5), Vector2(60.0,1358.5), Vector2(71.3,1406.7), Vector2(75.6,1422.9),
	Vector2(71.1,1434.5), Vector2(55.6,1439.1), Vector2(-101.3,1428.2), Vector2(-126.0,1426.6),
	Vector2(-132.3,1433.3), Vector2(-133.4,1446.8), Vector2(-148.6,1458.6), Vector2(-160.0,1468.6),
	Vector2(-168.6,1492.4), Vector2(-176.4,1505.5), Vector2(-184.8,1510.0), Vector2(-200.2,1507.5),
	Vector2(-231.0,1504.7), Vector2(-248.3,1508.2), Vector2(-252.7,1522.1), Vector2(-256.5,1585.6),
	Vector2(-257.6,1643.6), Vector2(-253.0,1775.2), Vector2(-239.1,1876.3), Vector2(-232.5,1902.8),
	Vector2(-214.3,1924.5), Vector2(-150.8,1977.0), Vector2(-73.3,2040.0), Vector2(-57.1,2048.3),
	Vector2(130.1,2115.9), Vector2(147.0,2124.4), Vector2(158.1,2123.9), Vector2(334.4,1980.7),
	Vector2(363.5,1954.8), Vector2(397.0,1926.5), Vector2(417.6,1906.1), Vector2(420.2,1891.8),
	Vector2(407.2,1872.2), Vector2(373.3,1829.0), Vector2(335.6,1782.2), Vector2(299.6,1738.0),
	Vector2(293.5,1727.6), Vector2(229.1,1541.5), Vector2(219.5,1514.7), Vector2(197.5,1491.7),
	Vector2(112.2,1437.7), Vector2(94.3,1424.3), Vector2(83.4,1407.0), Vector2(76.2,1376.8),
	Vector2(13.3,1133.8), Vector2(3.3,1089.8), Vector2(0.6,1064.6), Vector2(-1.4,993.0),
	Vector2(-1.0,840.0), Vector2(-2.2,692.0), Vector2(-2.0,546.3), Vector2(-2.1,433.4),
	Vector2(-1.5,179.1), Vector2(0.0,13.2)
]
# Height above sea level every 40 m from the start line: NASA SRTM, read through OpenTopoData and
# sampled every 20 m along the trace, with a running median over about 200 m and then smoothing
# over about 300 m for the city's buildings. The lap climbs about 30 m from the Caspian shore past
# the Old City walls to the top of the lap after Turn 12, and drops back to the shore by Turn 16.
# Where the leg from Turn 6 to Turn 7 runs beside the main straight, both stand at the mean of
# their two heights, which SRTM puts within about 1.5 m of each other.
const PROFILE := [
	Vector2(0,-20.3), Vector2(40,-20.1), Vector2(80,-20.2), Vector2(120,-20.2), Vector2(160,-20.1), Vector2(200,-20.3), Vector2(240,-20.3), Vector2(280,-20.1),
	Vector2(320,-19.8), Vector2(360,-19.6), Vector2(400,-19.3), Vector2(440,-19.1), Vector2(480,-18.7), Vector2(520,-18.2), Vector2(560,-17.9), Vector2(600,-17.3),
	Vector2(640,-16.3), Vector2(680,-15.1), Vector2(720,-13.9), Vector2(760,-12.7), Vector2(800,-11.9), Vector2(840,-11.3), Vector2(880,-11.1), Vector2(920,-11.3),
	Vector2(960,-11.7), Vector2(1000,-12.1), Vector2(1040,-12.7), Vector2(1080,-13.3), Vector2(1120,-13.9), Vector2(1160,-14.5), Vector2(1200,-15.0), Vector2(1240,-15.7),
	Vector2(1280,-16.3), Vector2(1320,-16.9), Vector2(1360,-17.3), Vector2(1400,-17.7), Vector2(1440,-17.7), Vector2(1480,-17.2), Vector2(1520,-16.6), Vector2(1560,-15.9),
	Vector2(1600,-15.3), Vector2(1640,-14.8), Vector2(1680,-14.4), Vector2(1720,-14.0), Vector2(1760,-14.0), Vector2(1800,-14.2), Vector2(1840,-14.3), Vector2(1880,-14.5),
	Vector2(1920,-14.5), Vector2(1960,-14.6), Vector2(2000,-14.8), Vector2(2040,-15.0), Vector2(2080,-15.0), Vector2(2120,-15.3), Vector2(2160,-15.8), Vector2(2200,-16.4),
	Vector2(2240,-17.0), Vector2(2280,-17.5), Vector2(2320,-17.8), Vector2(2360,-17.9), Vector2(2400,-17.3), Vector2(2440,-16.1), Vector2(2480,-14.7), Vector2(2520,-13.5),
	Vector2(2560,-12.4), Vector2(2600,-11.4), Vector2(2640,-10.6), Vector2(2680,-9.9), Vector2(2720,-8.7), Vector2(2760,-7.1), Vector2(2800,-5.3), Vector2(2840,-3.2),
	Vector2(2880,-1.1), Vector2(2920,0.9), Vector2(2960,3.0), Vector2(3000,5.0), Vector2(3040,6.3), Vector2(3080,7.3), Vector2(3120,8.0), Vector2(3160,8.5),
	Vector2(3200,9.0), Vector2(3240,9.5), Vector2(3280,9.8), Vector2(3320,9.9), Vector2(3360,9.6), Vector2(3400,9.0), Vector2(3440,8.2), Vector2(3480,7.3),
	Vector2(3520,6.1), Vector2(3560,4.2), Vector2(3600,1.3), Vector2(3640,-1.9), Vector2(3680,-4.9), Vector2(3720,-7.9), Vector2(3760,-10.9), Vector2(3800,-13.9),
	Vector2(3840,-16.4), Vector2(3880,-17.8), Vector2(3920,-18.5), Vector2(3960,-18.8), Vector2(4000,-18.9), Vector2(4040,-18.8), Vector2(4080,-18.9), Vector2(4120,-18.9),
	Vector2(4160,-19.0), Vector2(4200,-19.1), Vector2(4240,-19.3), Vector2(4280,-19.6), Vector2(4320,-19.8), Vector2(4360,-19.8), Vector2(4400,-19.7), Vector2(4440,-19.5),
	Vector2(4480,-19.4), Vector2(4520,-18.8), Vector2(4560,-18.2), Vector2(4600,-17.8), Vector2(4640,-17.6), Vector2(4680,-17.2), Vector2(4720,-16.6), Vector2(4760,-16.0),
	Vector2(4800,-15.5), Vector2(4840,-15.1), Vector2(4880,-15.0), Vector2(4920,-15.1), Vector2(4960,-15.6), Vector2(5000,-16.1), Vector2(5040,-16.1), Vector2(5080,-15.9),
	Vector2(5120,-15.6), Vector2(5160,-15.2), Vector2(5200,-14.8), Vector2(5240,-14.4), Vector2(5280,-14.3), Vector2(5320,-14.3), Vector2(5360,-14.6), Vector2(5400,-14.8),
	Vector2(5440,-15.1), Vector2(5480,-15.1), Vector2(5520,-15.1), Vector2(5560,-15.0), Vector2(5600,-15.2), Vector2(5640,-15.6), Vector2(5680,-16.3), Vector2(5720,-17.0),
	Vector2(5760,-17.9), Vector2(5800,-18.7), Vector2(5840,-19.7), Vector2(5880,-20.4), Vector2(5920,-20.5), Vector2(5960,-20.4), Vector2(6000,-20.3), Vector2(6003,-20.3)
]
# Each bend runs between two map point indices around the corner's apex from Formula 1 timing
# data. Turns 17 to 20 are flat-out kinks on the run back to the line.
const BENDS := [
	[2,5,"TURN 1"], [8,10,"TURN 2"], [15,16,"TURN 3"], [17,19,"TURN 4"],
	[23,25,"TURN 5"], [25,27,"TURN 6"], [31,33,"TURN 7"], [35,37,"TURN 8"],
	[36,39,"TURN 9"], [38,40,"TURN 10"], [40,43,"TURN 11"], [44,46,"TURN 12"],
	[50,52,"TURN 13"], [54,55,"TURN 14"], [56,58,"TURN 15"], [62,64,"TURN 16"],
	[66,68,"TURN 17"], [69,71,"TURN 18"], [72,74,"TURN 19"], [76,77,"TURN 20"]
]
const BRAKING := [0, 1, 2, 3, 14, 15]
# The map makes most of some turns at one or two points, where the cars' paths in the timing data
# curve over 15 to 30 m; Turns 13 and 14 turn their 20 to 35 degrees at one or two points, and
# Turns 17 to 20, flat out in a real car, turn up to 40 degrees at single points. Each entry is a map point index and the spread, in metres, over which the centreline is
# eased around it (mapped_track.gd ease_points).
const EASED := [[9,8.0], [15,8.0], [18,12.0], [32,8.0], [45,8.0], [51,15.0], [54,25.0], [63,10.0], [67,40.0], [70,60.0], [73,55.0], [77,50.0]]
# Half the road's width: Baku's streets are narrower than a permanent circuit. Past the Old City
# walls, from Turn 8 to Turn 10, the road is 7.6 m wide, its real width there.
const HALF := 6.5
const CASTLE_HALF := 3.8
# Concrete walls line the streets this far from the centreline, with catch fences this tall.
const WALL := 9.4
const FENCE_HEIGHT := 3.5
# The return leg toward Turn 20 runs beside the leg from Turn 6 to Turn 7 for about 350 m, about
# 10 m apart between their centrelines in the map and in the timing data, with a wall between
# them. The game's roads are wider than the real ones, so the straight's leg is moved out sideways
# until both roads and their curbs clear each other by LEG_CLEARANCE, easing in and out over
# LEG_RAMP metres. STRAIGHT_LEG is the stretch of the lap, in stations, that may move.
const LEG_CLEARANCE := 1.0
const LEG_RAMP := 160.0
const STRAIGHT_LEG := Vector2(4300.0,5300.0)
const GOVERNMENT_HOUSE := [Vector2(-166.0,62.6), Vector2(-166.2,43.4), Vector2(-162.2,43.4), Vector2(-162.5,7.0), Vector2(-162.8,-21.8), Vector2(-166.5,-21.8), Vector2(-166.7,-41.1), Vector2(-147.9,-41.3), Vector2(-147.9,-38.3), Vector2(-119.4,-38.6), Vector2(-99.4,-41.7), Vector2(-99.2,-19.2), Vector2(-118.8,-19.1), Vector2(-118.9,-23.0), Vector2(-147.7,-22.7), Vector2(-147.1,44.2), Vector2(-119.3,44.0), Vector2(-99.7,41.1), Vector2(-99.4,62.3), Vector2(-119.7,62.5), Vector2(-119.7,58.7), Vector2(-126.9,58.8), Vector2(-147.5,59.0), Vector2(-147.5,62.4)]
const OLD_CITY := [Vector2(305.3,1893.6), Vector2(327.3,1882.5), Vector2(262.7,1842.2), Vector2(259.8,1819.1), Vector2(227.5,1753.8), Vector2(220.8,1736.0), Vector2(215.9,1719.2), Vector2(208.4,1681.5), Vector2(186.7,1618.7), Vector2(181.0,1595.0), Vector2(177.9,1573.5), Vector2(169.2,1575.0), Vector2(163.7,1546.9), Vector2(158.6,1545.9), Vector2(151.5,1544.5), Vector2(149.2,1541.0), Vector2(146.8,1536.3), Vector2(127.9,1512.8), Vector2(95.6,1489.3), Vector2(49.6,1470.4), Vector2(16.3,1467.5), Vector2(8.9,1466.9), Vector2(0.4,1466.1), Vector2(-15.2,1465.1), Vector2(-54.2,1461.7), Vector2(-56.8,1455.9), Vector2(-85.9,1451.7), Vector2(-88.5,1459.4), Vector2(-105.9,1457.3), Vector2(-112.1,1456.8), Vector2(-124.5,1452.9), Vector2(-131.8,1459.5), Vector2(-147.3,1465.2), Vector2(-158.7,1492.5), Vector2(-161.7,1499.5), Vector2(-165.9,1510.9), Vector2(-167.5,1514.9), Vector2(-170.2,1519.2), Vector2(-174.5,1529.1), Vector2(-182.2,1543.3), Vector2(-186.5,1544.0), Vector2(-187.1,1548.8), Vector2(-187.8,1573.6), Vector2(-190.5,1577.0), Vector2(-185.4,1601.5), Vector2(-188.1,1604.9), Vector2(-184.2,1617.4), Vector2(-183.1,1629.6), Vector2(-184.7,1633.6), Vector2(-182.8,1657.3), Vector2(-185.0,1661.0), Vector2(-185.4,1683.6), Vector2(-184.6,1701.8), Vector2(-182.0,1711.1), Vector2(-187.8,1711.6), Vector2(-181.6,1734.8), Vector2(-179.9,1739.7), Vector2(-177.0,1743.9), Vector2(-164.2,1769.2), Vector2(-167.9,1774.3), Vector2(-163.1,1780.4), Vector2(-123.7,1872.8), Vector2(-127.5,1878.4), Vector2(-122.0,1883.5), Vector2(-105.7,1894.9), Vector2(-106.3,1899.7), Vector2(-101.5,1901.4), Vector2(-87.9,1915.1), Vector2(-89.4,1920.0), Vector2(-86.1,1923.0), Vector2(-81.7,1920.3), Vector2(-65.1,1934.3), Vector2(-66.0,1939.0), Vector2(-62.5,1941.8), Vector2(-58.2,1940.7), Vector2(-44.2,1954.6), Vector2(-46.0,1958.4), Vector2(-42.8,1963.3), Vector2(-37.5,1961.9), Vector2(-15.6,1962.3), Vector2(-10.1,1962.9), Vector2(-9.2,1967.3), Vector2(-5.1,1967.6), Vector2(21.9,1967.5), Vector2(23.7,1972.9), Vector2(28.5,1973.0), Vector2(30.8,1969.0), Vector2(61.7,1975.0), Vector2(63.4,1978.9), Vector2(67.5,1978.3), Vector2(95.0,1984.1), Vector2(98.0,1988.9), Vector2(103.5,1988.6), Vector2(132.8,1991.3), Vector2(136.6,1995.9), Vector2(142.3,1994.1), Vector2(170.9,1987.6), Vector2(189.3,1977.2), Vector2(212.5,1957.7), Vector2(235.6,1945.2), Vector2(265.6,1921.1)]
const MAIDEN_TOWER := [Vector2(128.0,1556.1), Vector2(131.0,1557.8), Vector2(134.4,1558.2), Vector2(137.7,1557.1), Vector2(140.3,1554.7), Vector2(141.7,1551.6), Vector2(141.7,1548.1), Vector2(139.5,1544.3), Vector2(146.8,1536.3), Vector2(144.4,1534.6), Vector2(134.4,1541.5), Vector2(130.9,1541.9), Vector2(127.9,1543.7), Vector2(125.9,1546.5), Vector2(125.2,1549.9), Vector2(125.9,1553.3)]
const FLAME_TOWERS := [Vector3(501.9,181.8,2667.5), Vector3(340.2,160.8,2620.9), Vector3(387.3,164.6,2715.4)]
# The Caspian, in plan metres: the OpenStreetMap coastline, clipped to the ground around the
# circuit and closed out at sea.
const SEA := [
	Vector2(1120,1986), Vector2(998,1986), Vector2(1062,1882), Vector2(1072,1888), Vector2(1091,1856), Vector2(928,1755), Vector2(840,1866), Vector2(541,1704),
	Vector2(533,1700), Vector2(524,1696), Vector2(486,1669), Vector2(454,1636), Vector2(433,1608), Vector2(398,1553), Vector2(348,1468), Vector2(318,1409),
	Vector2(280,1326), Vector2(247,1240), Vector2(227,1179), Vector2(208,1107), Vector2(192,1038), Vector2(180,968), Vector2(191,966), Vector2(190,958),
	Vector2(189,951), Vector2(187,942), Vector2(179,884), Vector2(172,840), Vector2(169,797), Vector2(171,729), Vector2(175,644), Vector2(182,506),
	Vector2(184,499), Vector2(189,495), Vector2(197,493), Vector2(204,491), Vector2(211,482), Vector2(212,467), Vector2(213,452), Vector2(213,439),
	Vector2(212,430), Vector2(212,284), Vector2(212,209), Vector2(213,166), Vector2(209,154), Vector2(197,131), Vector2(204,85), Vector2(211,78),
	Vector2(220,65), Vector2(227,52), Vector2(234,37), Vector2(236,25), Vector2(237,10), Vector2(237,-5), Vector2(234,-19), Vector2(228,-37),
	Vector2(219,-52), Vector2(210,-63), Vector2(201,-71), Vector2(192,-77), Vector2(183,-82), Vector2(184,-118), Vector2(197,-129), Vector2(204,-137),
	Vector2(209,-148), Vector2(216,-163), Vector2(217,-177), Vector2(216,-192), Vector2(320,-166), Vector2(324,-181), Vector2(216,-208), Vector2(113,-232),
	Vector2(119,-290), Vector2(120,-297), Vector2(121,-305), Vector2(123,-345), Vector2(143,-343), Vector2(236,-254), Vector2(249,-246), Vector2(260,-242),
	Vector2(271,-241), Vector2(283,-242), Vector2(293,-245), Vector2(307,-254), Vector2(316,-262), Vector2(409,-363), Vector2(416,-391), Vector2(421,-418),
	Vector2(450,-391), Vector2(594,-536), Vector2(340,-776), Vector2(343,-785), Vector2(344,-796), Vector2(346,-806), Vector2(351,-819), Vector2(360,-832),
	Vector2(369,-842), Vector2(378,-849), Vector2(389,-854), Vector2(400,-856), Vector2(411,-858), Vector2(423,-855), Vector2(439,-849), Vector2(451,-844),
	Vector2(463,-838), Vector2(491,-825), Vector2(521,-813), Vector2(552,-801), Vector2(584,-792), Vector2(592,-791), Vector2(601,-791), Vector2(613,-794),
	Vector2(622,-799), Vector2(634,-812), Vector2(637,-817), Vector2(640,-823), Vector2(643,-834), Vector2(642,-846), Vector2(640,-857), Vector2(636,-865),
	Vector2(636,-876), Vector2(1120,-876)
]

const Map := preload("res://src/tracks/baku_map.gd")
# Wall colours of the mapped buildings: warm Baku limestone, cream neoclassical, modern glass
# towers, and ochre/terracotta Old City stone.
const FACADES := [Color("#dfd2b4"),Color("#e8dec8"),Color("#5e7588"),Color("#c9a97c")]

# How far the road has closed to its width past the Old City walls, from 0 to 1. It narrows over
# the 90 m before Turn 8 and opens out again from Turn 10 to the exit of Turn 12.
func castle_from() -> float: return bends[7].x-90.0
func castle_to() -> float: return bends[11].y
func castle_at(s: float) -> float:
	return smoothstep(castle_from(),bends[7].x,s)*(1.0-smoothstep(bends[9].y,castle_to(),s))

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(-0.919,-0.394)
	land_tint = Color("#a39a7f")
	city_tint = Color("#8e8a82")
	# Typical air temperature at the race, in the middle of a September afternoon, in °C.
	usual_temp_c = 24.0
	set_road_width(HALF)
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# The FIA's 2025 circuit map: Sector 1 ends 46 m before Turn 5, Sector 2 56 m before Turn 16.
	# Each turn is taken at the middle of its bend, next to its corner marker in the timing data.
	sector_splits = Vector2((bends[4].x+bends[4].y)*0.5-46.0-LINE,(bends[15].x+bends[15].y)*0.5-56.0-LINE)/length_m
	# The pit lane runs on the left of the start straight, in front of Government House. As
	# OpenStreetMap shows it, it leaves the road about 470 m before the line and rejoins after
	# Turn 1, about 740 m in all. The game's lane rejoins at the entry to Turn 1, a slow left-hander
	# whose inside is too tight for it.
	pit_from = -472.0
	pit_to = 95.0
	pit_box_from = -120.0
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle localized corner camber on the faster sweeping downhill/waterfront bends
	# (Turns 13 to 16) without disturbing the tight street walls.
	apply_banking([
		[bends[12].x,bends[12].y,2.0],
		[bends[13].x,bends[13].y,2.2],
		[bends[14].x,bends[14].y,2.2],
		[bends[15].x,bends[15].y,1.8]
	],35.0)
	# The sprint ends after Turn 3.
	sprint_finish = bends[2].y+50
	sea_outline = world_outline(SEA)
	old_city = world_outline(OLD_CITY)
	shrink_old_city()

func _init() -> void:
	# Pale paving and dust between the city's blocks, with Baku's white-and-red street kerbs.
	grass_color = Color("#898782")
	verge_color = Color("#797b79")
	curb_light = Color("#f2f0ea")
	curb_dark = Color("#d4262c")
	hillside_grade = 0.0
	upland_rise = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	embankment_width = 28.0
	embankment_most = 34.0
	# The escape roads are asphalt.
	runoff_paved = true

func adjust_centreline(count: int) -> void:
	ease_points(count,POINTS,EASED)
	move_straight_leg(count)

# Moves the straight's leg sideways, away from the leg beside it, until their roads and curbs
# clear each other (LEG_CLEARANCE), along the normals of the centreline as the map drew it.
func move_straight_leg(count: int) -> void:
	var gap := 2.0*(half_width+CarModel.CURB_WIDTH)+LEG_CLEARANCE
	var need := 0.0
	var first := INF
	var last := -INF
	var side := 0.0
	var normals := PackedVector3Array()
	normals.resize(count)
	for i in range(count):
		var along := centres[(i+1)%count]-centres[posmod(i-1,count)]
		normals[i] = Vector3(-along.z,0,along.x).normalized()
	for pair in side_by_side(count,gap):
		var s := pair.x*STEP
		if s<STRAIGHT_LEG.x or s>STRAIGHT_LEG.y: continue
		var away := centres[pair.x]-centres[pair.y]
		away.y = 0.0
		need = maxf(need,gap-away.length())
		side += away.dot(normals[pair.x])
		first = minf(first,s)
		last = maxf(last,s)
	if need<=0.0: return
	var source := centres.duplicate()
	for i in range(count):
		var s := i*STEP
		var weight := 0.0
		if s>=first and s<=last: weight = 1.0
		elif s<first: weight = smoothstep(first-LEG_RAMP,first,s)
		else: weight = 1.0-smoothstep(last,last+LEG_RAMP,s)
		centres[i] = source[i]+normals[i]*signf(side)*need*weight

func world_outline(outline: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Vector2 in outline: points.append(point*plan_scale)
	return points

var sea_outline := PackedVector2Array()
var old_city := PackedVector2Array()

const SHORE_CELL := 48.0
const SHORE_REACH := 80.0
var shore_cells := {}

func index_shore() -> void:
	shore_cells.clear()
	for k in range(sea_outline.size()):
		var a := sea_outline[k]
		var b := sea_outline[(k+1)%sea_outline.size()]
		var low := Vector2i(((a.min(b)-Vector2.ONE*SHORE_REACH)/SHORE_CELL).floor())
		var high := Vector2i(((a.max(b)+Vector2.ONE*SHORE_REACH)/SHORE_CELL).floor())
		for x in range(low.x,high.x+1):
			for z in range(low.y,high.y+1):
				var key := Vector2i(x,z)
				if not shore_cells.has(key): shore_cells[key] = []
				shore_cells[key].append([a,b])

func in_sea(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at,sea_outline)

# Distance in metres from a ground point to the shore.
func shore_distance(at: Vector2) -> float:
	var best := INF
	for k in range(sea_outline.size()):
		best = minf(best,at.distance_to(Geometry2D.get_closest_point_to_segment(at,sea_outline[k],sea_outline[(k+1)%sea_outline.size()])))
	return best

func shore_distance_near(at: Vector2) -> float:
	if shore_cells.is_empty() and not sea_outline.is_empty(): index_shore()
	var best := SHORE_REACH
	var key := Vector2i((at/SHORE_CELL).floor())
	if not shore_cells.has(key): return best
	for edge: Array in shore_cells[key]:
		best = minf(best,at.distance_to(Geometry2D.get_closest_point_to_segment(at,edge[0],edge[1])))
	return best

# The city lies just below the road, following its heights, which are eased across the ground by
# inverse-distance weights. Inland it follows the elevation grid up the amphitheatre of hills round
# the bay. At the shore the ground slopes through the water's level at the mapped coastline and
# falls to a bed below the sea.
const GROUND_BELOW := 0.35
const WATER_BELOW := SEA_BELOW_ROAD
# The water runs on this far past the edge of the ground, over the horizon's fall to the sea.
const SEA_REACH := 320.0
const SHORE_GRADE := 0.12
const SHORE_RISE := 0.3
const SEABED := -3.0
func water_level() -> float:
	var lowest := INF
	for point in centres: lowest = minf(lowest,point.y)
	return lowest-WATER_BELOW

func build_rolling_heights() -> void:
	const STRIDE := 4
	var level := water_level()
	var columns := ceili(float(hill_columns)/STRIDE)+1
	var rows := ceili(float(hill_rows)/STRIDE)+1
	var field := PackedFloat32Array()
	# The shore's distance on the coarse grid, negative at sea.
	var coast := PackedFloat32Array()
	for z in range(rows):
		for x in range(columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing*STRIDE
			var total := 0.0
			var weights := 0.0
			for i in range(0,centres.size()-1,4):
				var p := centres[i]
				var d2 := at.distance_squared_to(Vector2(p.x,p.z))+400.0
				var w := 1.0/(d2*d2)
				total += p.y*w
				weights += w
			field.append(total/weights)
			var distance := shore_distance(at)
			coast.append(-distance if in_sea(at) else distance)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var u := float(x)/STRIDE
			var v := float(z)/STRIDE
			var f := floori(v)*columns+floori(u)
			var a := lerpf(field[f],field[f+1],u-floorf(u))
			var b := lerpf(field[f+columns],field[f+columns+1],u-floorf(u))
			var land := lerpf(a,b,v-floorf(v))-GROUND_BELOW
			var c := lerpf(coast[f],coast[f+1],u-floorf(u))
			var d := lerpf(coast[f+columns],coast[f+columns+1],u-floorf(u))
			var shore := lerpf(c,d,v-floorf(v))
			var at := hill_origin+Vector2(x,z)*grid_spacing
			# Near the coast the coarse distance is not enough: measure it here.
			if absf(shore)<60.0: shore = -shore_distance_near(at) if in_sea(at) else shore_distance_near(at)
			var k := z*hill_columns+x
			var bank := shore*(SHORE_RISE if shore>0.0 else SHORE_GRADE)
			hill_heights[k] = minf(land,level+maxf(bank,SEABED))
	# Away from the streets and inland from the Caspian shore, blend into the NASA SRTM
	# 30 m amphitheatre heightfield (including the Highland Park / Flame Towers hillside).
	apply_dem_hills()
	# Within the road's verge and a little beyond, the ground keeps clear below every part of the road.
	var clearance := VERGE+grid_spacing*sqrt(2.0)
	var radius := ceili((clearance+160.0)/grid_spacing)
	for i in range(0,centres.size()-1,3):
		var p := centres[i]
		var cell := Vector2i(((Vector2(p.x,p.z)-hill_origin)/grid_spacing).floor())
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				var distance := (hill_origin+Vector2(x,z)*grid_spacing).distance_to(Vector2(p.x,p.z))
				var k := z*hill_columns+x
				hill_heights[k] = minf(hill_heights[k],p.y-GROUND_BELOW+maxf(0.0,distance-clearance)*0.3)

# The shared terrain blend with 30% banks; it leaves the Caspian alone and fades out within 95 m
# of the shore.
func apply_dem_hills() -> void:
	var count := hill_heights.size()
	var road_dist := PackedFloat32Array()
	road_dist.resize(count)
	road_dist.fill(180.0)
	var ceiling := PackedFloat32Array()
	ceiling.resize(count)
	ceiling.fill(INF)
	var radius := ceili(180.0/grid_spacing)
	var stride := maxi(1,floori(grid_spacing/STEP))
	for i in range(0,centres.size()-1,stride):
		var p := centres[i]
		var cell := (Vector2(p.x,p.z)-hill_origin)/grid_spacing
		var verge := PIT_EDGE+2.0 if paved_pit_side(i*STEP)!=0.0 else VERGE
		var clearance := verge+grid_spacing*sqrt(2.0)
		for z in range(maxi(0,floori(cell.y)-radius),mini(hill_rows,ceili(cell.y)+radius+1)):
			for x in range(maxi(0,floori(cell.x)-radius),mini(hill_columns,ceili(cell.x)+radius+1)):
				var d := cell.distance_to(Vector2(x,z))*grid_spacing
				if d>180.0: continue
				var k := z*hill_columns+x
				if d<road_dist[k]: road_dist[k] = d
				var lim := p.y+maxf(0.0,d-clearance)*0.3-GROUND_BELOW
				if lim<ceiling[k]: ceiling[k] = lim
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var w := smoothstep(55.0,165.0,road_dist[k])
			if w<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			if in_sea(at): continue
			var shore_w := smoothstep(25.0,95.0,shore_distance_near(at))
			if shore_w<=0.0: continue
			var dem_y := sample_dem(at/plan_scale)
			var blended := lerpf(hill_heights[k],dem_y,w*shore_w)
			hill_heights[k] = minf(blended,ceiling[k])

# Where two parts of the lap run side by side, as the leg from Turn 6 to Turn 7 does beside the
# return to the line, each one's verge and bank end midway between them, where the median wall
# stands, so the higher street's level verge does not spread over the lower one's asphalt. Each
# station's limit on the left and right, in metres from the centreline; INF where no leg is near.
var leg_limits: Array[PackedFloat32Array] = []

func build_ground() -> void:
	build_leg_limits()
	super.build_ground()

func build_leg_limits() -> void:
	var count := centres.size()-1
	leg_limits.clear()
	for side in range(2):
		var limit := PackedFloat32Array()
		limit.resize(count+1)
		limit.fill(INF)
		leg_limits.append(limit)
	for pair in side_by_side(count,2.0*embankment_most):
		var away := centres[pair.y]-centres[pair.x]
		away.y = 0.0
		var lateral := away.dot(across(pair.x*STEP))
		var limit := leg_limits[0 if lateral<0.0 else 1]
		limit[pair.x] = minf(limit[pair.x],maxf(absf(lateral)*0.5,half_width+CarModel.CURB_WIDTH))
	for limit in leg_limits: limit[count] = limit[0]

func leg_limit(s: float, side: float) -> float:
	if leg_limits.is_empty(): return INF
	var limit := leg_limits[0 if side<0 else 1]
	var i := mini(int(fposmod(s,length_m)/STEP),limit.size()-2)
	return minf(limit[i],limit[i+1])

func bank_start(s: float, side: float) -> float:
	return minf(super.bank_start(s,side),leg_limit(s,side))

func embankment_reach_at(s: float, side: float) -> float:
	return minf(super.embankment_reach_at(s,side),leg_limit(s,side))

# Paved escape roads beyond the heavy braking zones of Turns 1 to 4, 15 and 16.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 1, 2, 3, 14, 15]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func runoff_paved_at(_s: float) -> bool:
	return true

# Retained avenue markings share the existing chalk surfaces by road sector.
func build_road() -> void:
	var chalk := Color("#f2f0d8")
	for stretch: Vector2 in [Vector2(298,494),Vector2(640,1380),Vector2(1800,1950),
			Vector2(2130,2370),Vector2(2900,3150),Vector2(5080,5600)]:
		for s in range(int(stretch.x),int(stretch.y),14):
			for lane: float in [-2.15,2.15]:
				ribbon(s,s+3,lane-0.065,lane+0.065,0.025,Color("#c1bfb2"),Pavement.MARKING)
	# Faded crossing bars at the intersections on either end of the long avenue.
	for s in [610,1400]:
		for i in range(-6,6):
			ribbon(s,s+3.2,i+0.28,i+0.72,0.026,chalk)
	# The broad boulevard retains lane divisions beyond the last kink.
	for s in range(int(bends[19].y+115),int(length_m-380),14):
		if s<5600: continue
		for lane: float in [-2.15,2.15]:
			ribbon(s,s+3,lane-0.065,lane+0.065,0.023,Color("#bab8aa"),Pavement.MARKING)
	# FIA 2026 competition notes, section 26.
	var apex := roundi((bends[14].x+bends[14].y)*0.25)*2
	for s in range(apex-8,apex+8,2):
		ribbon(s,s+2,-HALF+0.18,-HALF+0.38,0.022,chalk)
	for s in range(4064,4104,2):
		ribbon(s,s+2,HALF+1.15,HALF+1.36,0.025,APRON_BLUE)
	super.build_road()

# Azerbaijan-accented blue, red and green painted run-off aprons at heavy braking corners.
const APRON_BLUE := Color("#0098d4")
const APRON_RED := Color("#c8322b")
const APRON_GREEN := Color("#3f9c35")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	for i in [0, 1, 2, 3, 14, 15]:
		if at>=bends[i].x-12 and at<bends[i].y+10:
			var band := posmod(floori(at/7.0),3)
			return APRON_BLUE if band==0 else (APRON_RED if band==1 else APRON_GREEN)
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+230 or s>length_m-260 or in_landmark_zone(s,side)

func on_land(location: Vector3) -> bool:
	return not in_sea(Vector2(location.x,location.z))

# Paved quayside, a planted strip along the boulevard, then city paving.
func hill_colours(vertices: PackedVector3Array, _normals: PackedVector3Array) -> PackedColorArray:
	var tints := PackedColorArray()
	for point in vertices:
		var at := flat(point)
		var shore := shore_distance_near(at)
		var park := smoothstep(10,28,shore)*(1.0-smoothstep(60,80,shore))
		var tint := Color("#eeece9").lerp(Color("#88b26c"),park)
		if Rect2(-150,-140,140,280).has_point(at/plan_scale): tint = Color("#aaaeb4")
		tints.append(tint)
	return tints

func on_dry_ground(location: Vector3) -> bool:
	return on_land(location)

func in_old_city(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at,old_city)

func tree_allowed(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	var plan := at/plan_scale
	if Rect2(-173,-65,173,148).has_point(plan) or Rect2(-266,1405,166,134).has_point(plan): return false
	return on_land(location) and not in_old_city(at) and not in_taken_ground(at) and not in_building(at,4.0)

# Which part of the city a town block may stand in: the Old City inside its walls, or the rest of
# the city, kept back from the shore, where the boulevard's park runs along the bay.
var building_old_city := false
const PARK_DEPTH := 150.0
func town_allowed(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	if not on_land(location) or in_taken_ground(at): return false
	if building_old_city: return Geometry2D.is_point_in_polygon(at,old_city_core)
	return not in_old_city(at) and shore_distance(at)>PARK_DEPTH

func in_taken_ground(at: Vector2) -> bool:
	for rect in taken_ground:
		if rect.has_point(at): return true
	return false

# Concrete walls stand where the tyre walls would on a permanent circuit.
func build_barriers() -> void:
	pass

# The generic 20 m cutback is for permanent circuits. Restore the street
# frontages behind the fence, retaining space at the pits and escape roads.
func _append_road_band(run: PackedVector2Array, gap: float) -> void:
	if gap==BUILDING_GAP and not run.is_empty():
		var p := run[run.size()/2]/plan_scale
		if Rect2(-320,1340,250,300).has_point(p):
			gap = WALL+3.0
			# Past the Old City the fronts come in with the wall. Short pieces follow it.
			for i in range(0,centres.size(),2):
				if flat(centres[i])!=run[0]: continue
				var s := i*STEP
				if s+run.size()*STEP*2.0<castle_from() or s>castle_to(): break
				for k in range(0,run.size()-1,4):
					var piece := run.slice(k,k+5)
					var room := 0.0
					for m in range(k,k+piece.size()):
						var at := s+m*STEP*2.0
						room = maxf(room,minf(gap,maxf(wall_at(at,-1),wall_at(at,1))+4.15))
					super._append_road_band(piece,room)
				return
		elif p.y>0 and p.y<1320 and p.x<-60:
			gap = 17.5
	super._append_road_band(run,gap)

# Bake the shopfronts and cornices into the mapped building's own 160 m cell.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	# The inner houses must stay behind the masonry once the street is widened.
	if number==68:
		for part in Geometry2D.intersect_polygons(outline,old_city_core):
			super.add_building(surfaces,part,height,underside,colour,number)
		return
	# Low temporary paddock units in Azadliq Square, between Government
	# House and pit lane. Preserve the gaps between their mapped footprints.
	if number in [187,192,193,198,200,201,209,220]:
		super.add_building(surfaces,outline,7.1,0,Color("#ced4d4"),number)
		return
	if number==9:
		super.add_building(surfaces,outline,9.6,0,Color("#476071"),number)
		add_canopy(surfaces,outline,9.6,0.6,Color("#e9eced"))
		return
	var hotel := number==1 # Four Seasons, a stone facade on the waterfront.
	var glass := colour==FACADES[2] and not hotel
	var tint := Color("#e2cba7") if hotel else colour
	if glass:
		tint = Color("#416679").lerp(Color("#75919a"),fposmod(number*0.618,1.0))
	else:
		tint = tint.lerp(Color("#b19169"),fposmod(number*0.618,1.0)*0.4)
	var count := building_outlines.size()
	super.add_building(surfaces,outline,height,underside,tint,number)
	if building_outlines.size()==count or height<8 or underside>0: return
	var centre := building_rects[-1].get_center()
	if clear_of_road(Vector3(centre.x,0,centre.y),110+building_rects[-1].size.length()*0.5): return
	var key := Vector2i(floori(outline[0].x/BUILDING_CELL),floori(outline[0].y/BUILDING_CELL))
	var surface: SurfaceTool = surfaces[key]
	var ground := ground_under(outline)
	var top := ground.y+height
	for k in outline.size():
		var a := outline[k]
		var b := outline[(k+1)%outline.size()]
		if a.distance_squared_to(b)<49: continue
		var n := Vector3(b.y-a.y,0,a.x-b.x).normalized()
		var p := Vector3(a.x,0,a.y)
		var q := Vector3(b.x,0,b.y)
		# A circle tangent to the facade only reaches streets in front of it.
		# Leave rear courtyards in the original facade mesh without shop trim.
		var reach := 43.0
		var gap := sqrt(reach*reach+a.distance_squared_to(b)*0.25)
		if clear_of_road((p+q)*0.5+n*reach,gap): continue
		var trim := Color("#adc0c4") if glass else tint.lightened(0.32)
		facade_strip(surface,p,q,n,top-0.74,top+0.08,trim,0.24)
		facade_strip(surface,p,q,n,ground.x+0.5,ground.x+3.25,tint.darkened(0.52),0.06)
		facade_strip(surface,p,q,n,ground.x+3.25,ground.x+3.82,trim,0.3)
		if not glass:
			# Stone belt courses and corner pilasters on the boulevard blocks.
			facade_strip(surface,p,p.move_toward(q,0.9),n,ground.x,top-0.7,trim,0.18)
			for floor_index in range(2,mini(7,floori(height/3.6))):
				var sill := ground.x+3.6*floor_index
				facade_strip(surface,p,q,n,sill-0.18,sill+0.12,trim,0.15)
			for j in range(0,ceili(a.distance_to(b)),5):
				var pier := p.move_toward(q,j)
				facade_strip(surface,pier,pier.move_toward(q,0.72),n,ground.x+0.4,ground.x+3.3,tint,0.12)

func facade_strip(surface: SurfaceTool, a: Vector3, b: Vector3, normal: Vector3, low: float, high: float, tint: Color, depth: float) -> void:
	surface.set_color(tint)
	surface.set_normal(normal)
	surface.set_uv(Vector2(0,-10))
	var corners := [a+Vector3.UP*high,b+Vector3.UP*high,b+Vector3.UP*low,a+Vector3.UP*low]
	for i in [0,2,1,0,3,2]:
		surface.add_vertex(corners[i]+normal*depth)

func build_scenery() -> void:
	build_start_bridge("B A K U")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	build_median_wall()
	build_sea()
	build_government_house()
	build_city_walls()
	build_maiden_tower()
	build_flame_towers()
	var blocks := Map.FOOTPRINTS.duplicate()
	var house := []
	for point: Vector2 in GOVERNMENT_HOUSE: house.append_array([point.x,point.y])
	blocks.append([36.0,0.0,0,house])
	build_buildings(blocks,FACADES)
	taken_ground.append_array(building_rects)
	build_landmarks()
	# Pit garages on the left of the start straight, the stands opposite them and round the lap.
	build_pit_garages(Color("#00a3e0"))
	build_stands()
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*40.0)
	# The screen opposite the Icheri Sheher stand, across the climb from the castle.
	var screen := LINE+ICHERI_SCREEN.x
	if not in_building(flat(road(screen,ICHERI_SCREEN.y)),9.0): build_big_screen(screen,ICHERI_SCREEN.y)
	# Distant skyline silhouettes beyond the mapped OSM city blocks.
	var skyline_city := Town.new(self,2016)
	skyline_city.wall_colours = [Color("#e0d3b5"),Color("#d6c6a2"),Color("#cdbb93"),Color("#e7dfcb")]
	skyline_city.skyline(20.0,80.0,220.0,1500.0,18,30.0,115.0)
	skyline_city.skyline(250.0,20.0,320.0,2400.0,24,18.0,62.0)
	build_dressing()
	# Plane trees, pines and a few palms along the boulevard and the streets.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2016
	tree_mix = {"broadleaf":0.55,"conifer":0.35,"palm":0.1}
	build_forest(rng,420)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Static unlit poles on the wide approaches only, clear of the braking boards.
	for stretch: Vector2 in [Vector2(686,1250),Vector2(5080,5480)]:
		for s in range(int(stretch.x),int(stretch.y),44):
			var right := across(s)
			var basis := Basis(right,Vector3.UP,right.cross(Vector3.UP))
			for side: float in [-1,1]:
				var base := verge_floor(s,side*13.5)
				if in_building(flat(base),1.5) or not clear_of_road(base,12.5) or in_pits(base,2): continue
				scenery.add_box(Vector3(0.18,8.7,0.18),Transform3D(basis,base+Vector3.UP*4.25),paint,flat_shade,false,Color("#454b4e"))
				# Share the pole's box batch and visibility instead of opening a
				# second batch for a single smaller fitting on every street cell.
				var arm := basis*Basis.from_scale(Vector3(1.8,0.2,0.38))
				var pose := Transform3D(arm,base+Vector3.UP*8.6-right*side*0.8)
				scenery.add(scenery.unit_box,pose,paint,flat_shade,Color("#bfc2bb"),0.0,0.0)
	# Race Control / Timing tower on the pit-lane side of Azadliq Square.
	var ts := LINE+42.0
	var tf := forest_floor(road(ts,-34.0))
	if on_land(tf) and clear_of_road(tf,24.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.5,15.0,7.5),Transform3D(tb,tf+Vector3.UP*7.5),paint,shade,true,Color("#e6e1d6"))
		scenery.add_box(Vector3(10.0,3.6,10.0),Transform3D(tb,tf+Vector3.UP*16.2),paint,shade,false,Color("#314454"))
		scenery.add_box(Vector3(10.4,0.6,10.4),Transform3D(tb,tf+Vector3.UP*18.3),paint,shade,false,APRON_BLUE)
		scenery.add_box(Vector3(7.9,0.7,7.9),Transform3D(tb,tf+Vector3.UP*10.5),paint,flat_shade,false,APRON_RED)
	# Overhead pedestrian / sponsor bridges across Neftchilar Ave (main straight) and Bulbul Ave.
	var bridges := [
		[LINE-320.0,Color("#2a3b4c"),APRON_BLUE],
		[bends[1].y+260.0,Color("#2a3b4c"),APRON_RED],
		[bends[19].y+340.0,Color("#2a3b4c"),APRON_GREEN]
	]
	for site: Array in bridges:
		var bs: float = site[0]
		var span_c: Color = site[1]
		var stripe_c: Color = site[2]
		pavement_profile.spans.append(Vector2(bs,1.3))
		var mid := road(bs)
		var right := across(bs)
		var along := direction(bs)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var deck_y := mid.y+6.8
		# Each leg stands just off the road, or behind the garages where the pit lane runs beside it.
		var reach: Dictionary[float,float] = {}
		for side: float in [-1.0,1.0]:
			reach[side] = WALL+2.2
			if in_pits(mid+right*side*reach[side],1.5): reach[side] = PIT_EDGE+PIT_GARAGE_DEPTH+1.5
			var foot := forest_floor(mid+right*side*reach[side])
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.5,ph,2.2),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#d2cec4"))
		var span_len: float = reach[-1.0]+reach[1.0]+1.5
		var deck: Vector3 = Vector3(mid.x,deck_y,mid.z)+right*(reach[1.0]-reach[-1.0])*0.5
		scenery.add_box(Vector3(span_len,2.1,2.4),Transform3D(basis,deck),paint,shade,false,span_c)
		for face: float in [-1.24,1.24]:
			scenery.add_box(Vector3(span_len-2.0,0.6,0.08),Transform3D(basis,deck+along*face),paint,flat_shade,false,stripe_c)
	# Baku Eye (Ferris wheel) silhouette on the waterfront promenade south-west of Turn 16.
	var wheel_plan := Vector2(560.0,2140.0)*plan_scale
	var wheel_foot := forest_floor(Vector3(wheel_plan.x,0,wheel_plan.y))
	if on_land(wheel_foot) and clear_of_road(wheel_foot,60.0):
		var wb := Basis(Vector3.UP,atan2(-north.y,north.x))
		var hub := wheel_foot+Vector3.UP*34.0
		var r := 28.0
		for leg: float in [-1.0,1.0]:
			var tilt := wb*Basis(Vector3.RIGHT,leg*0.24)
			scenery.add_box(Vector3(1.4,36.0,1.4),Transform3D(tilt,wheel_foot+Vector3.UP*17.5+wb*Vector3(0,0,leg*4.2)),paint,shade,false,Color("#d9d5cc"))
		for k in range(16):
			var a := TAU*k/16.0
			var next_a := TAU*(k+1)/16.0
			var p0 := hub+wb*Vector3(cos(a)*r,sin(a)*r,0)
			var p1 := hub+wb*Vector3(cos(next_a)*r,sin(next_a)*r,0)
			var seg_mid := (p0+p1)*0.5
			var seg_len := p0.distance_to(p1)
			var rot := wb*Basis(Vector3.FORWARD,a+PI/16.0)
			scenery.add_box(Vector3(0.9,seg_len+0.2,1.6),Transform3D(rot,seg_mid),paint,flat_shade,false,Color("#e6e2d8"))
			if k%2==0:
				var spoke_mid := hub.lerp(p0,0.5)
				scenery.add_box(Vector3(r,0.35,0.35),Transform3D(wb*Basis(Vector3.FORWARD,a),spoke_mid),paint,flat_shade,false,Color("#c5c2ba"))
			# Gondola cabin hanging on the rim.
			scenery.add_box(Vector3(1.6,2.0,1.6),Transform3D(wb,p0-Vector3.UP*1.1),paint,flat_shade,false,APRON_BLUE if k%2==0 else Color("#e8e4dc"))

# Seating from the official ticket page (bakucitycircuit.com/buy-now, read 16 Dec 2026), which names
# every stand but shows no map. Each is placed at the corner and side the circuit guides give:
# Grand Prix Grand Tours (2024), F1 Experiences and formula1.com. Lap metres after the start
# line, on the driver's side (-1 left, 1 right; the sea is on the right of the main straight),
# with the front of the seats this many metres from the centreline. No source gives lengths or
# rows: those are estimates. Baku sells seats only, so there are no general admission banks.
# Filarmoniya, inside Turn 16 in 2024, is not on the current list.
# [name, from, to, side, front, rows]
const STANDS := [
	# Absheron, opposite the pits from the podium to Turn 1: A for the podium, B at the chequered
	# flag (the timing line is 111 m before the start line), C across the start line, the only
	# covered seats (build_stands), D for the pit stops and E outside Turn 1.
	["Absheron A",-190.0,-135.0,1.0,20.0,8],
	["Absheron B",-130.0,-75.0,1.0,20.0,8],
	["Absheron D",45.0,105.0,1.0,20.0,8],
	["Absheron E",110.0,190.0,1.0,20.0,8],
	# New for 2026, 678 seats, in front of the Musical Theatre (Wikipedia: 40.3689 N, 49.8400 E,
	# 309 m north and 236 m east of the Maiden Tower; the 13.6 m block at line 23 of
	# baku_map.gd). It watches the leg to Turn 7 and the return straight running beside it.
	["City",2130.0,2190.0,1.0,10.5,4],
	# At the exit of the castle section, facing a big screen across the climb.
	["Icheri Sheher",2790.0,2880.0,-1.0,20.0,6],
	# Outside Turn 16 on Azneft Square, looking across the corner to the boulevard. The mapped
	# blocks 20 m out on the approach leave room from the apex on.
	["Azneft A",3995.0,4030.0,1.0,22.0,6],
	["Azneft B",4035.0,4070.0,1.0,22.0,6],
	# On the boulevard where the main straight starts, with the Maiden Tower across the road.
	["Giz Galasi",4300.0,4375.0,1.0,20.0,6],
	# At Turn 18's exit.
	["Mugham",4445.0,4530.0,1.0,20.0,6],
	# On the promenade beside the dual carriageway, where the leg from Turn 6 runs beside the
	# straight.
	["Sahil",4640.0,4760.0,1.0,20.0,5],
	# At Turn 20 by the fan zone, with Khazar opposite on the inside and Turn 6 behind it.
	["Bulvar",4930.0,5050.0,1.0,20.0,5],
	["Khazar",4930.0,4990.0,-1.0,20.0,5],
	# Opposite the pit entry, 472 m before the line: the pit side has no room between the pit
	# lane and the buildings.
	["Champions",5480.0,5540.0,1.0,20.0,5]
]
# The big screen opposite the Icheri Sheher stand: [lap metres, lane].
const ICHERI_SCREEN := Vector2(2820.0,34.0)
const ROW_DEPTH := 1.45
const STAND_BLUE := Color("#00a3e0")
const STAND_GREEN := Color("#3f9c35")
var stand_rects: Array[Rect2] = []
func build_stands() -> void:
	var tribune := preload("res://src/tracks/covered_tribune.gd").new(STAND_BLUE)
	tribune.build(self,"Absheron C",LINE-70.0,LINE+40.0,19.5,17,5,Color("#26668c"),3.0)
	stand_rects.append(taken_ground[-1])
	var k := 0
	for stand: Array in STANDS:
		var from: float = LINE+stand[1]
		var to: float = LINE+stand[2]
		var side: float = stand[3]
		var front: float = stand[4]
		var rows: int = stand[5]
		var count := maxi(1,roundi((to-from)/30.0))
		var length := (to-from)/count
		var built := 0
		for i in count:
			var s := from+length*(i+0.5)
			if not stand_ground(s,side,front,rows*ROW_DEPTH+1.5,length): continue
			var before := taken_ground.size()
			grandstand(s,side*front,length-1.0,rows,STAND_BLUE if k%2==0 else STAND_GREEN,false,true)
			if taken_ground.size()==before: continue
			stand_rects.append(taken_ground[-1])
			built += 1
		if built>0: crowd_spots.append(forest_floor(road((from+to)*0.5,side*(front+6.0)))+Vector3.UP*3.0)
		k += 1

# Whether a section of a stand at station s, its front front metres out on a side, depth metres
# deep and length metres long, stands on dry, level ground clear of the Old City, the buildings,
# the pits and the other stands.
func stand_ground(s: float, side: float, front: float, depth: float, length: float) -> bool:
	for d: float in [-1.2,depth*0.5,depth]:
		for a: float in [-length*0.5,0.0,length*0.5]:
			var point := road(s+a,side*(front+d))
			var at := flat(point)
			if not on_land(point) or in_old_city(at) or in_building(at,1.0) or in_pits(point,2.0): return false
			for rect in stand_rects:
				if rect.has_point(at): return false
	var near := verge_floor(s,side*front)
	var far := forest_floor(road(s,side*(front+depth)))
	return absf(far.y-near.y)<2.5

# Spectators behind the walls on the way into the bends, where the streets leave room. None go
# into the castle section, the Old City or the sea.
const Dressing := preload("res://src/tracks/dressing.gd")
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2017
	for i in range(bends.size()):
		if i in [7,8,9,10,11]: continue
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		if bends[i].x-from<=50.0: continue
		for side: float in [-1.0,1.0]:
			dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)

# A wall 1.1 m high, with its catch fence, midway between the two legs that run side by side,
# where the walls along each leg would stand on the other.
func build_median_wall() -> void:
	var segments := centres.size()-1
	var concrete := SurfaceTool.new()
	concrete.begin(Mesh.PRIMITIVE_TRIANGLES)
	concrete.set_material(material(Color("#d9d6cf")))
	var middle := {}
	for pair in side_by_side(segments,2.0*WALL-1.2):
		if pair.x<pair.y: middle[pair.x] = (centres[pair.x]+centres[pair.y])*0.5
	var fence_runs := []
	for i: int in middle:
		if not middle.has(i+1): continue
		var a: Vector3 = middle[i]
		var b: Vector3 = middle[i+1]
		add_quad(concrete,a,b,a+Vector3.UP*1.1,b+Vector3.UP*1.1)
		add_quad(concrete,b,a,b+Vector3.UP*1.1,a+Vector3.UP*1.1)
		fence_runs.append([a+Vector3.UP*1.1,b+Vector3.UP*1.1,Vector3.ZERO])
	if fence_runs.is_empty(): return
	var walls := MeshInstance3D.new()
	walls.name = "MedianWall"
	concrete.generate_normals()
	walls.mesh = concrete.commit()
	add_child(walls)
	make_barrier(walls,true)
	build_catch_fence(fence_runs,FENCE_HEIGHT)

# The Caspian, a little below the lowest part of the road, in squares cut to the coastline so its
# small waves have vertices to move.
func build_sea() -> void:
	var level := water_level()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ground := Rect2(Vector2(ground_centre.x,ground_centre.z)-Vector2(ground_size.x,ground_size.z)*0.5,Vector2(ground_size.x,ground_size.z))
	var box := Rect2(sea_outline[0],Vector2.ZERO)
	for point in sea_outline: box = box.expand(point)
	# Over the shallows beyond the ground the horizon falls to the same level (hill_track.gd build_skirt).
	box = box.intersection(ground.grow(SEA_REACH))
	const CELL := 24.0
	for row in range(ceili(box.size.y/CELL)):
		for column in range(ceili(box.size.x/CELL)):
			var corner := box.position+Vector2(column,row)*CELL
			var square := PackedVector2Array([corner,corner+Vector2(CELL,0),corner+Vector2(CELL,CELL),corner+Vector2(0,CELL)])
			for piece in Geometry2D.intersect_polygons(square,sea_outline):
				for index in Geometry2D.triangulate_polygon(piece):
					surface.set_normal(Vector3.UP)
					surface.add_vertex(Vector3(piece[index].x,level,piece[index].y))
	var water := MeshInstance3D.new()
	water.name = "Caspian"
	water.mesh = surface.commit()
	water.material_override = water_material(Color("#246878"))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func outline_bounds(outline: PackedVector2Array) -> Rect2:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	return bounds

func ground_under(outline: PackedVector2Array) -> Vector2:
	var low := INF
	var high := -INF
	for point in outline:
		var y := forest_floor(Vector3(point.x,0,point.y)).y
		low = minf(low,y)
		high = maxf(high,y)
	return Vector2(low,high)

# Government House behind the pits: its mapped outline raised to the ten storeys OpenStreetMap
# gives it, about 36 m, with a taller central block.
func build_government_house() -> void:
	var outline := world_outline(GOVERNMENT_HOUSE)
	var ground := ground_under(outline)
	var bounds := outline_bounds(outline)
	# The taller centre is supported by the rear wing, not over the courtyard.
	var stone := material(Color.WHITE)
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for plan: Vector2 in [Vector2(-155,10),Vector2(-109,-30),Vector2(-109,52)]:
		var point := Vector3(plan.x*plan_scale,ground.y+36,plan.y*plan_scale)
		var rise := 13.0 if plan.x==-155 else 5.0
		scenery.add_box(Vector3(15,rise+0.5,18),Transform3D(Basis.IDENTITY,point+Vector3.UP*(rise*0.5-0.25)),stone,flat_sh,false,Color("#c9b591"))
		scenery.add_box(Vector3(16,1,19),Transform3D(Basis.IDENTITY,point+Vector3.UP*rise),stone,flat_sh,false,Color("#eee0c4"))
		for j in range(-2,3):
			scenery.add_box(Vector3(0.25,rise*0.72,1.8),Transform3D(Basis.IDENTITY,point+Vector3(7.5,rise*0.47,j*3.2)),stone,flat_sh,false,Color("#645942"))
	taken_ground.append(bounds.grow(4.0))

# The Old City's walls, about 9 m high with towers every 40 m or so, along the mapped edge of the
# walled city where it comes near the road; never on the road or within reach of it.
const CITY_WALL_HEIGHT := 9.0
const CITY_WALL_REACH := 120.0

# The nearest point of the centreline between Turns 7 and 12, with the concrete wall's
# distance from the centreline there.
func castle_road(point: Vector2) -> Vector3:
	var nearest := Vector3.ZERO
	var distance := INF
	for j in range(1280,1430):
		var candidate := Geometry2D.get_closest_point_to_segment(point,flat(centres[j]),flat(centres[j+1]))
		var d := point.distance_squared_to(candidate)
		if d<distance:
			distance = d
			nearest = Vector3(candidate.x,maxf(wall_at(j*STEP,-1),wall_at(j*STEP,1)),candidate.y)
	return nearest

func beside_castle(point: Vector2) -> bool:
	return Rect2(-210,1410,115,160).has_point(point/plan_scale)

# Whether masonry whose middle is here stays this far beyond the concrete wall.
func clear_of_castle(point: Vector2, gap: float) -> bool:
	if not beside_castle(point): return clear_of_road(Vector3(point.x,0,point.y),WALL+gap)
	var nearest := castle_road(point)
	return point.distance_to(flat(nearest))>=nearest.y+gap

# Fit the old masonry around the castle passage. Move shared endpoints together
# so the corner does not disappear where the survey crosses the game's fence line.
func castle_edge(point: Vector2) -> Vector2:
	if not beside_castle(point): return point
	var nearest := castle_road(point)
	var reach := nearest.y+5.0
	var from := flat(nearest)
	if point.distance_to(from)>=reach: return point
	var away := (point-from).normalized()
	if away.dot(Vector2(1,1))<0: away = -away
	return from+away*reach

func build_city_walls() -> void:
	var stone := material(Color.WHITE)
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var since_tower := 0.0
	for k in range(old_city.size()):
		var a := castle_edge(old_city[k])
		var b := castle_edge(old_city[(k+1)%old_city.size()])
		var length := a.distance_to(b)
		if length<0.1: continue
		var pieces := maxi(1,ceili(length/6.0))
		for p in range(pieces):
			var from := a.lerp(b,float(p)/pieces)
			var to := a.lerp(b,float(p+1)/pieces)
			var middle := (from+to)*0.5
			var foot := forest_floor(Vector3(middle.x,0,middle.y))
			since_tower += from.distance_to(to)
			if clear_of_road(foot,CITY_WALL_REACH) or not clear_of_castle(middle,3.6): continue
			var turn := Basis(Vector3.UP,atan2(-(to.x-from.x),-(to.y-from.y)))
			var size := Vector3(3.0,CITY_WALL_HEIGHT+2.0,from.distance_to(to)+0.4)
			var tint := Color("#b69770").lerp(Color("#dfc49a"),0.5+0.32*sin(k*4.0+p))
			scenery.add_box(size,Transform3D(turn,foot+Vector3.UP*(CITY_WALL_HEIGHT*0.5-1.0)),stone,shade,true,tint)
			scenery.add_box(Vector3(3.25,1.8,size.z),Transform3D(turn,foot+Vector3.UP*0.55),stone,flat_sh,false,tint.darkened(0.24))
			# Battlements along the top.
			var merlons := maxi(1,roundi(size.z/2.6))
			for j in merlons:
				var at := foot+turn.z*((j+0.5)/merlons-0.5)*size.z
				scenery.add_box(Vector3(3.0,1.05,1.25),Transform3D(turn,at+Vector3.UP*(CITY_WALL_HEIGHT+0.5)),stone,flat_sh,false,tint.lightened(0.1))
			if since_tower>=40.0 and clear_of_castle(middle,6.2):
				since_tower = 0.0
				for spin: float in [0.0,PI*0.25]:
					var frame := turn*Basis(Vector3.UP,spin)
					scenery.add_box(Vector3(7.0,CITY_WALL_HEIGHT+5.0,7.0),Transform3D(frame,foot+Vector3.UP*(CITY_WALL_HEIGHT*0.5+1.5)),stone,shade,true,tint)
					scenery.add_box(Vector3(7.6,0.6,7.6),Transform3D(frame,foot+Vector3.UP*12.55),stone,flat_sh,false,tint.lightened(0.16))

# The Old City's mapped edge shrunk by the walls' depth and a lane inside them: its houses keep
# within it.
var old_city_core := PackedVector2Array()
func shrink_old_city() -> void:
	var shrunk := Geometry2D.offset_polygon(old_city,-10.0)
	old_city_core = shrunk[0] if not shrunk.is_empty() else old_city

# The Maiden Tower, a round stone keep 29.5 m tall and about 16 m across, with its buttress, in the
# Old City.
func build_maiden_tower() -> void:
	var outline := world_outline(MAIDEN_TOWER)
	var bounds := outline_bounds(outline)
	var centre := Vector2(133.5,1549.8)*plan_scale
	var foot := forest_floor(Vector3(centre.x,0,centre.y))
	var keep := MeshInstance3D.new()
	keep.name = "MaidenTower"
	var drum := CylinderMesh.new()
	drum.top_radius = 7.8
	drum.bottom_radius = 8.4
	drum.height = 30.5
	drum.radial_segments = 24
	keep.mesh = drum
	keep.material_override = material(Color("#c7a97c"))
	keep.position = foot+Vector3.UP*14.25
	add_child(keep)
	# The buttress juts from the keep's east side.
	var east := Vector3(12.1,0,-14.5).normalized()
	var buttress := block(Vector3(7,27.5,10),foot+Vector3.UP*12.75+east*9.0,Color("#c2a476"))
	buttress.basis = Basis(Vector3.UP,atan2(east.x,east.z))
	buttress.name = "MaidenTowerButtress"
	taken_ground.append(bounds.grow(6.0))

# The Flame Towers on the hill west of the Old City: three glass towers shaped like flames, 161 to
# 182 m tall, whose faces glow orange at night. They stand beyond the circuit's
# ground, on the hills that rise from its edge.
func build_flame_towers() -> void:
	var glass := night_material(Color("#5e7f97"),Color("#ff6a1c"))
	var hill := 0.0
	for spot: Vector3 in FLAME_TOWERS:
		var at := Vector2(spot.x,spot.z)*plan_scale
		hill = maxf(hill,forest_floor(Vector3(at.x,0,at.y)).y)
	for spot: Vector3 in FLAME_TOWERS:
		var at := Vector2(spot.x,spot.z)*plan_scale
		var flame := MeshInstance3D.new()
		flame.name = "FlameTower"
		flame.mesh = flame_mesh(spot.y)
		flame.material_override = glass
		# Each flame's narrow side faces the bay.
		flame.rotation.y = atan2(at.x-ground_centre.x,at.y-ground_centre.z)
		# The feet are sunk into the hillside below the ground's edge.
		flame.position = Vector3(at.x,hill-6.0,at.y)
		add_child(flame)

# A flame-shaped tower height metres tall above a sunk foot: an oval plan, widest a little above
# the ground, narrowing ever faster to a point that leans to one side.
const FLAME_RADIUS := 24.0
const FLAME_SIDES := 16
const FLAME_LEVELS := 14
func flame_mesh(height: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total := height+6.0
	var rings: Array[PackedVector3Array] = []
	for level in range(FLAME_LEVELS+1):
		var f := float(level)/FLAME_LEVELS
		var radius := FLAME_RADIUS*pow(1.0-f,0.75)*(1.0+0.8*f)
		var lean := 14.0*f*f
		var ring := PackedVector3Array()
		for k in range(FLAME_SIDES):
			var angle := TAU*k/FLAME_SIDES
			# Continue the base through the sloping horizon skirt below the DEM.
			ring.append(Vector3(cos(angle)*radius*0.62+lean,-90.0 if level==0 else f*total,sin(angle)*radius))
		rings.append(ring)
	for level in range(FLAME_LEVELS):
		for k in range(FLAME_SIDES):
			var j := (k+1)%FLAME_SIDES
			add_quad(surface,rings[level][k],rings[level][j],rings[level+1][k],rings[level+1][j])
	surface.generate_normals()
	return surface.commit()

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Caspian to the east and south across the bay; the city climbing the hills of the
	# amphitheatre round the bay to the north and west, and the low Absheron hills beyond.
	return [[70,215,"sea",0,0],[215,250,"city",1.4,0.6],[250,330,"hills",2.4,0.45],[330,70,"city",1.8,0.6]]
