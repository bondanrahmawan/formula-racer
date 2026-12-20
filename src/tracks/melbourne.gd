extends "res://src/tracks/mapped_city.gd"

# Albert Park Circuit, Melbourne: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/au-1953.geojson
# The map is the layout used since 2022. The trace runs clockwise. Its first point is moved 16 m back
# onto the timing line, located from Formula 1 timing position data; the published race distance is
# exactly 58 laps, so the race starts there.
const LAP_METRES := 5278.0
const POINTS := [
	Vector2(0,0), Vector2(0,-141.68), Vector2(2.7,-330.54), Vector2(2.85,-341.45),
	Vector2(8.15,-351.27), Vector2(11.84,-354.18), Vector2(16.46,-355.68), Vector2(27.35,-360.17),
	Vector2(42,-364.18), Vector2(57.28,-372.78), Vector2(73.91,-385.54), Vector2(85.1,-395.89),
	Vector2(102.91,-420.1), Vector2(109.57,-434.86), Vector2(114.41,-452.4), Vector2(115.94,-468.87),
	Vector2(116.03,-502.1), Vector2(114.54,-539.93), Vector2(113.86,-594.64), Vector2(116.44,-664.7),
	Vector2(117.51,-692.84), Vector2(127.1,-774.3), Vector2(133.32,-816.19), Vector2(144.14,-863.88),
	Vector2(171.38,-961.97), Vector2(180.21,-988.28), Vector2(188.09,-1006.71), Vector2(196.11,-1013.31),
	Vector2(204.35,-1015.42), Vector2(215.62,-1011.63), Vector2(245.14,-990.7), Vector2(302.4,-952.51),
	Vector2(310.12,-949.16), Vector2(315.87,-947.93), Vector2(321.53,-948.85), Vector2(335.34,-955.62),
	Vector2(346.92,-965.73), Vector2(437.21,-1061.66), Vector2(470.37,-1096.76), Vector2(474.09,-1098.84),
	Vector2(496.01,-1100.42), Vector2(512.25,-1098.09), Vector2(634.25,-1077.84), Vector2(658.97,-1071.07),
	Vector2(761.86,-1027.3), Vector2(799.39,-1009.49), Vector2(839.47,-999.39), Vector2(869.99,-991.81),
	Vector2(879.96,-984.76), Vector2(886.77,-978.04), Vector2(889.31,-968.06), Vector2(887.73,-950.06),
	Vector2(888.84,-931.25), Vector2(892.73,-907.91), Vector2(903.48,-883.95), Vector2(923.15,-858.57),
	Vector2(942.48,-837.18), Vector2(957.06,-817.26), Vector2(969.51,-791.28), Vector2(978.31,-766.13),
	Vector2(983,-733.44), Vector2(984.24,-709.45), Vector2(980.28,-680.43), Vector2(971.49,-648.23),
	Vector2(957.18,-620.81), Vector2(945.13,-600.59), Vector2(933.65,-585), Vector2(856.65,-474.56),
	Vector2(845.01,-462.77), Vector2(829.02,-450.63), Vector2(809.99,-440.92), Vector2(792.3,-434.13),
	Vector2(768.97,-430.18), Vector2(749.24,-428.29), Vector2(726.27,-424.93), Vector2(711.75,-420.3),
	Vector2(696.58,-413.8), Vector2(680.97,-404.76), Vector2(558.09,-321.65), Vector2(543.97,-310.62),
	Vector2(528.17,-296.56), Vector2(514.42,-282.94), Vector2(490.64,-257.02), Vector2(474.14,-234.97),
	Vector2(457.2,-207.67), Vector2(442.21,-179.83), Vector2(432.14,-153.03), Vector2(423.78,-127.19),
	Vector2(415.31,-89.62), Vector2(410.54,-65.36), Vector2(409.15,-24.91), Vector2(415.78,97.71),
	Vector2(418,115.9), Vector2(422.29,130.81), Vector2(425.94,141.29), Vector2(435.42,159.22),
	Vector2(447.41,173.54), Vector2(463.99,189), Vector2(478.47,203.45), Vector2(493,216.99),
	Vector2(504.47,229.36), Vector2(512.08,242.09), Vector2(517.24,257.25), Vector2(520.22,268.15),
	Vector2(521.46,291.51), Vector2(531.49,424.36), Vector2(535.64,473.41), Vector2(532.91,502.08),
	Vector2(531.26,523), Vector2(524.95,550.28), Vector2(510.62,585.74), Vector2(489.98,627.46),
	Vector2(419.77,753.44), Vector2(374.1,832.46), Vector2(359.94,852.92), Vector2(352.97,863.42),
	Vector2(347.78,868.93), Vector2(340.96,866.79), Vector2(322.6,858.53), Vector2(233.16,820.1),
	Vector2(141.4,780.13), Vector2(134.91,776.43), Vector2(125.88,769.06), Vector2(116.64,758.32),
	Vector2(110.64,743.74), Vector2(107.29,726.29), Vector2(106.85,714.48), Vector2(110.22,699.4),
	Vector2(143.66,588.61), Vector2(158.55,526.87), Vector2(160.53,518.61), Vector2(160.26,512.33),
	Vector2(158.25,507.77), Vector2(152.86,501.86), Vector2(146.61,500.14), Vector2(56.28,505.36),
	Vector2(44.49,505.31), Vector2(34.47,502.63), Vector2(23.4,497.78), Vector2(14.7,492.31),
	Vector2(8.47,485.87), Vector2(2.43,476.78), Vector2(-4.3,462.56), Vector2(-6.5,449.29),
	Vector2(-6.53,443.26)
]
# Lap distance and altitude in metres, from the timing line: NASA SRTM heights, read through the
# Mapzen terrain tiles and sampled every 20 m along the mapped trace. SRTM measures the park's tree
# canopy and the lake beside the road, so a running median over about 200 m comes first, then
# smoothing over about 300 m; points are kept every 40 m. The lap spans about 6 m of height.
const PROFILE := [
	Vector2(0,9.3), Vector2(40,9.0), Vector2(80,8.5), Vector2(120,8.1), Vector2(160,7.4), Vector2(200,6.8),
	Vector2(240,6.4), Vector2(280,6.1), Vector2(320,5.9), Vector2(360,5.9), Vector2(400,5.9), Vector2(440,6.0),
	Vector2(480,6.2), Vector2(520,6.6), Vector2(560,6.9), Vector2(600,7.2), Vector2(640,7.6), Vector2(680,8.1),
	Vector2(720,8.6), Vector2(760,9.0), Vector2(800,9.5), Vector2(840,9.8), Vector2(880,10.0), Vector2(920,10.1),
	Vector2(960,10.0), Vector2(1000,9.7), Vector2(1040,9.1), Vector2(1080,8.3), Vector2(1120,7.6), Vector2(1160,7.0),
	Vector2(1200,6.7), Vector2(1240,6.8), Vector2(1280,6.9), Vector2(1320,7.5), Vector2(1360,8.3), Vector2(1400,9.3),
	Vector2(1440,10.4), Vector2(1480,11.1), Vector2(1520,11.7), Vector2(1560,12.0), Vector2(1600,12.0), Vector2(1640,12.0),
	Vector2(1680,11.9), Vector2(1720,11.7), Vector2(1760,11.5), Vector2(1800,11.2), Vector2(1840,10.9), Vector2(1880,10.5),
	Vector2(1920,10.0), Vector2(1960,9.3), Vector2(2000,8.6), Vector2(2040,7.9), Vector2(2080,7.2), Vector2(2120,6.3),
	Vector2(2160,5.9), Vector2(2200,5.9), Vector2(2240,6.1), Vector2(2280,6.8), Vector2(2320,7.6), Vector2(2360,8.4),
	Vector2(2400,9.2), Vector2(2440,9.8), Vector2(2480,9.9), Vector2(2520,9.8), Vector2(2560,9.5), Vector2(2600,9.0),
	Vector2(2640,8.4), Vector2(2680,7.8), Vector2(2720,7.6), Vector2(2760,7.4), Vector2(2800,7.6), Vector2(2840,7.9),
	Vector2(2880,7.9), Vector2(2920,7.8), Vector2(2960,7.7), Vector2(3000,7.7), Vector2(3040,7.7), Vector2(3080,7.9),
	Vector2(3120,7.9), Vector2(3160,8.1), Vector2(3200,8.5), Vector2(3240,8.9), Vector2(3280,9.3), Vector2(3320,9.8),
	Vector2(3360,10.2), Vector2(3400,10.5), Vector2(3440,10.6), Vector2(3480,10.7), Vector2(3520,10.8), Vector2(3560,10.9),
	Vector2(3600,11.0), Vector2(3640,10.8), Vector2(3680,10.6), Vector2(3720,10.5), Vector2(3760,10.4), Vector2(3800,10.3),
	Vector2(3840,10.0), Vector2(3880,9.6), Vector2(3920,9.1), Vector2(3960,8.7), Vector2(4000,8.4), Vector2(4040,8.5),
	Vector2(4080,8.7), Vector2(4120,8.8), Vector2(4160,9.2), Vector2(4200,9.7), Vector2(4240,10.2), Vector2(4280,10.2),
	Vector2(4320,9.9), Vector2(4360,9.5), Vector2(4400,9.0), Vector2(4440,8.5), Vector2(4480,8.0), Vector2(4520,7.5),
	Vector2(4560,7.2), Vector2(4600,7.2), Vector2(4640,7.1), Vector2(4680,6.9), Vector2(4720,6.8), Vector2(4760,6.7),
	Vector2(4800,6.5), Vector2(4840,6.6), Vector2(4880,6.9), Vector2(4920,7.1), Vector2(4960,7.5), Vector2(5000,8.0),
	Vector2(5040,8.5), Vector2(5080,9.0), Vector2(5120,9.5), Vector2(5160,9.6), Vector2(5200,9.6), Vector2(5240,9.5),
	Vector2(5278,9.3)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data.
const BENDS := [
	[2,6,"TURN 1"], [7,16,"TURN 2"], [25,29,"TURN 3"], [30,36,"TURN 4"],
	[37,41,"TURN 5"], [46,50,"TURN 6"], [51,55,"TURN 7"], [56,66,"TURN 8"],
	[89,97,"TURN 9"], [98,104,"TURN 10"], [113,118,"TURN 11"], [119,127,"TURN 12"],
	[129,134,"TURN 13"], [135,144,"TURN 14"]
]
const BRAKING := [0, 2, 5, 8, 10, 12]
# Concrete walls line the park roads this far from the centreline, with debris fences this tall.
const WALL := 12.0
const FENCE_HEIGHT := 3.0
# Albert Park Lake, as OpenStreetMap outlines it, in the same plan metres as POINTS, and its three
# islands.
const LAKE := [
	Vector2(719.9,-903.5), Vector2(744.1,-927.1), Vector2(768.4,-932.7), Vector2(798.6,-928.6), Vector2(818.1,-922), Vector2(836.6,-911),
	Vector2(878.5,-880.8), Vector2(897.5,-864.3), Vector2(922.2,-837.9), Vector2(940,-814.1), Vector2(948.9,-800), Vector2(962.1,-767.7),
	Vector2(963.8,-744.8), Vector2(959.8,-722.4), Vector2(961.4,-707.6), Vector2(958.3,-677.9), Vector2(949.8,-653.7), Vector2(936.8,-627.7),
	Vector2(920.4,-606.5), Vector2(884.5,-572.5), Vector2(810.8,-515.1), Vector2(665.5,-423.2), Vector2(528.8,-331.2), Vector2(500.4,-308.4),
	Vector2(463.3,-268), Vector2(432.4,-222.2), Vector2(414.8,-186.6), Vector2(405.7,-162.9), Vector2(391.5,-107.2), Vector2(386.9,-71.9),
	Vector2(385.3,-34.7), Vector2(400.9,219.3), Vector2(409,249.3), Vector2(425.2,283.3), Vector2(490.9,377.4), Vector2(501.7,410.5),
	Vector2(507.1,448.2), Vector2(499.3,483.9), Vector2(402.6,688.9), Vector2(382.2,779), Vector2(376.4,789.1), Vector2(360.7,802.6),
	Vector2(348.3,805.9), Vector2(327.4,803.2), Vector2(267.5,786.1), Vector2(267.2,781.1), Vector2(259.9,777.4), Vector2(248.3,763.2),
	Vector2(243.1,761.1), Vector2(236.4,739.7), Vector2(234.6,724.7), Vector2(230.7,676.9), Vector2(230.4,632.9), Vector2(269.1,389),
	Vector2(287.9,178), Vector2(294.9,-27.4), Vector2(287.7,-366), Vector2(286.1,-381.6), Vector2(277.6,-412.2), Vector2(281.5,-415.4),
	Vector2(279.3,-434.9), Vector2(271.3,-458.3), Vector2(261.2,-464.2), Vector2(187.2,-706.7), Vector2(163.7,-807.3), Vector2(160.4,-832.9),
	Vector2(164.5,-847.7), Vector2(176.8,-866), Vector2(189.8,-875.5), Vector2(207.2,-883), Vector2(236.9,-890.7), Vector2(264.5,-893),
	Vector2(294.2,-891.4), Vector2(324.2,-884.2), Vector2(349.1,-873.2), Vector2(366.2,-861.3), Vector2(452.9,-766.6), Vector2(481.2,-740.4),
	Vector2(512.4,-718.3), Vector2(516.6,-725.2), Vector2(521.5,-721.8), Vector2(516.8,-715.8), Vector2(538.8,-707.2), Vector2(548.1,-699.3),
	Vector2(556.8,-709.8), Vector2(567.1,-715.4), Vector2(635.2,-798.7), Vector2(640.2,-798.3), Vector2(723.1,-900.8)]
const ISLANDS := [
	[
		Vector2(674.2,-622.8), Vector2(658.4,-635.4), Vector2(646.8,-636.7), Vector2(636.5,-632.4), Vector2(614.9,-612.7), Vector2(604.1,-606.3),
		Vector2(569.8,-572.2), Vector2(563.7,-564), Vector2(560.7,-552), Vector2(551.9,-546.9), Vector2(548.5,-536.4), Vector2(546.2,-526.3),
		Vector2(549.7,-514.8), Vector2(552.9,-508.8), Vector2(562.2,-502.5), Vector2(573.9,-500.2), Vector2(605.2,-516.2), Vector2(665.6,-564.1),
		Vector2(686.5,-585.1), Vector2(689.5,-592.7), Vector2(688.4,-602)],
	[
		Vector2(220.3,-788.6), Vector2(236.9,-807.1), Vector2(242.2,-824.5), Vector2(239.8,-839.8), Vector2(232.5,-850.6), Vector2(222.5,-857.2),
		Vector2(208.1,-856.9), Vector2(193,-848.9), Vector2(185.1,-838.6), Vector2(183.9,-820.1), Vector2(186.1,-806.4), Vector2(192.2,-789.9),
		Vector2(201,-781.5), Vector2(206.8,-781), Vector2(211.1,-781.5)],
	[
		Vector2(213.9,-723.4), Vector2(217.5,-719.6), Vector2(225.4,-724.7), Vector2(241.1,-742.6), Vector2(244.5,-753.8), Vector2(241,-758.4),
		Vector2(234,-760), Vector2(215.6,-750.3), Vector2(208.7,-730.8), Vector2(210.2,-725.7)]
]
# The two pontoon footbridges the 2026 visitor map draws across the lake, from Lakeside Drive to
# the Lakeside precinct, in plan metres: each is cut to the water and 4 m of shore at each end.
const LAKE_BRIDGES := [[Vector2(423.6,-178.5),Vector2(276.8,-172.8)],[Vector2(423.7,-107.2),Vector2(276.8,-101.5)]]

# The map trace turns sharply at single points in some bends, where the road curves gradually:
# Turn 5 turns 42 degrees between points 4 m apart, though OpenStreetMap draws Albert Road Drive
# there with a radius of about 120 m. Each entry is a map point index and the spread, in metres,
# over which the centreline is eased around it.
const EASED := [[39,20.0], [49,10.0], [116,8.0]]

func adjust_centreline(count: int) -> void:
	ease_points(count,POINTS,EASED)

const Map := preload("res://src/tracks/melbourne_map.gd")
# Wall colours of the mapped buildings: cream/sandstone Victorian & park pavilions, modern white
# concrete pit & sports centres, dark blue-grey glass St Kilda Road towers, and Melbourne brick.
const FACADES := [Color("#e4dccb"),Color("#cfd3d6"),Color("#4e6272"),Color("#b56c54")]

var lake_outline := PackedVector2Array()
var island_outlines: Array[PackedVector2Array] = []
var gravel_outlines: Array[PackedVector2Array] = []

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.710,-0.704)
	land_tint = Color("#587042")
	city_tint = Color("#7f8894")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 22.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 2022+ sectors: Sector 1 ends exiting Turn 6 onto the lakeside fast section,
	# Sector 2 ends exiting the Turn 9/10 chicane approaching Turn 11.
	sector_splits = Vector2(bends[5].y+30.0-LINE,bends[9].y+50.0-LINE)/length_m
	# The pit lane leaves the road before Turn 14 and rejoins after the line, on the right of the
	# start straight, as OpenStreetMap shows it: it is about 14 m from the centreline along the
	# straight and about 730 m long in all.
	pit_from = -590.0
	pit_to = 140.0
	pit_taper = 100.0
	pit_box_from = -150.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle localized corner camber at Albert Park's key loaded bends (T3, T6, T9/10, T11, T14).
	apply_banking([
		[bends[2].x,bends[2].y,2.5],
		[bends[5].x,bends[5].y,3.0],
		[bends[8].x,bends[8].y,1.0],
		[bends[9].x,bends[9].y,2.5],
		[bends[10].x,bends[10].y,3.0],
		[bends[13].x,bends[13].y,2.0]
	],30.0)
	# The sprint ends after Turn 5.
	sprint_finish = bends[4].y+50
	lake_outline = world_outline(LAKE)
	for outline: Array in ISLANDS: island_outlines.append(world_outline(outline))
	for outline: Array in Map.GRAVEL: gravel_outlines.append(world_outline(outline))

func _init() -> void:
	# Mown Albert Park grass and green-and-gold kerbs.
	grass_color = Color("#788551")
	verge_color = Color("#709054")
	curb_light = Color("#ffcd35")
	curb_dark = Color("#087454")
	# Level park around the lake: the ground eases between the road's own heights, blends into the
	# regional SRTM 30 m DEM beyond 55 m, and shelves under the lake at its shore.
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	embankment_width = 28.0
	embankment_most = 34.0
	upland_rise = 0.0
	# The park's eight real overpasses are built in build_landmarks() instead.
	shared_footbridges = false

# The park lies just below the road, following its heights. At the lake the ground slopes through
# the water's level at the mapped shore, so the waterline follows the outline rather than the grid,
# and falls to a bed below the water.
const GROUND_BELOW := 0.35
const WATER_BELOW := 1.1
const SHORE_GRADE := 0.12
# How steeply the bank rises from the water onto the park.
const SHORE_RISE := 0.35
const LAKE_BED := -2.2
# How far from the shore the slope reaches, in metres.
const SHORE_REACH := 40.0
func water_level() -> float:
	var lowest := INF
	for point in centres: lowest = minf(lowest,point.y)
	return lowest-WATER_BELOW

func minimum_reach(s: float, side: float) -> float:
	# Carry the lakeside slope beyond the T9-10 runoff to the water.
	if side>0 and s>LINE+2990 and s<LINE+3320: return 34.0
	return embankment_width

func build_rolling_heights() -> void:
	var level := water_level()
	var lake_box := Rect2(lake_outline[0],Vector2.ZERO)
	for point in lake_outline: lake_box = lake_box.expand(point)
	lake_box = lake_box.grow(SHORE_REACH)
	# Signed distance to the shore: positive on land, negative over the water.
	var shore := PackedFloat32Array()
	shore.resize(hill_heights.size())
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var distance := SHORE_REACH
			if lake_box.has_point(at):
				for outline in [lake_outline]+island_outlines:
					for k in range(outline.size()):
						distance = minf(distance,at.distance_to(Geometry2D.get_closest_point_to_segment(at,outline[k],outline[(k+1)%outline.size()])))
			shore[z*hill_columns+x] = -distance if in_lake(at) else distance
	# The road's heights, eased across the park by inverse-distance weights.
	const STRIDE := 4
	var columns := ceili(float(hill_columns)/STRIDE)+1
	var rows := ceili(float(hill_rows)/STRIDE)+1
	var field := PackedFloat32Array()
	for z in range(rows):
		for x in range(columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing*STRIDE
			var total := 0.0
			var weights := 0.0
			for i in range(0,centres.size()-1,8):
				var p := centres[i]
				var w := 1.0/(at.distance_squared_to(Vector2(p.x,p.z))+900.0)
				total += p.y*w
				weights += w
			field.append(total/weights)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var u := float(x)/STRIDE
			var v := float(z)/STRIDE
			var f := floori(v)*columns+floori(u)
			var a := lerpf(field[f],field[f+1],u-floorf(u))
			var b := lerpf(field[f+columns],field[f+columns+1],u-floorf(u))
			hill_heights[k] = lerpf(a,b,v-floorf(v))-GROUND_BELOW
	# Blend the surrounding parkland and suburbs beyond 55 m from the road into the regional
	# SRTM 30 m heightfield before carving Albert Park Lake so the lake bed and islands stay intact.
	apply_dem_hills()
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var bank := shore[k]*(SHORE_RISE if shore[k]>0.0 else SHORE_GRADE)
			hill_heights[k] = minf(hill_heights[k],level+maxf(bank,LAKE_BED))
	# Within its verge and a little beyond, the ground keeps clear below every part of the road.
	var clearance := VERGE+grid_spacing*sqrt(2.0)
	var radius := ceili((clearance+30.0)/grid_spacing)
	for i in range(0,centres.size()-1,3):
		var p := centres[i]
		var cell := Vector2i(((Vector2(p.x,p.z)-hill_origin)/grid_spacing).floor())
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				var distance := (hill_origin+Vector2(x,z)*grid_spacing).distance_to(Vector2(p.x,p.z))
				var k := z*hill_columns+x
				hill_heights[k] = minf(hill_heights[k],p.y-GROUND_BELOW+maxf(0.0,distance-clearance)*0.3)

# Run-off beyond Turns 1, 2, 3, 4, 6, 9, 10, 11, 12, 13 and 14.
func has_outside_runoff(s: float) -> bool:
	# FIA 2026 competition notes §28. End the trap/apron at the bend
	# exit so the following strip is the standard grass verge in both
	# the ribbon mesh and runoff_sides. The exact strip lengths are estimated.
	for i in [5,9]:
		if s>=bends[i].x-12 and s<bends[i].y: return true
	for i in [0, 1, 2, 3, 8, 10, 11, 12, 13]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# Real-life Albert Park mixes gravel traps (T1, T3, T6, T11/T12, T13) with paved asphalt run-off
# (T2, T4, T9/T10 chicane, T14).
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [1, 3, 8, 9, 13]:
		if at>=bends[i].x-14 and at<=bends[i].y+12: return true
	return false

const APRON_GREEN := Color("#3d6b47")
const APRON_TARMAC := Color("#4e5359")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	if runoff_paved_at(at):
		# Painted green astroturf/apron stripes through the Turn 9/10 chicane, dark tarmac elsewhere.
		if at>=bends[8].x-14 and at<=bends[9].y+12:
			return APRON_GREEN if posmod(floori(at/9.0),2)==0 else APRON_TARMAC
		return APRON_TARMAC
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+230 or s>length_m-260 or in_landmark_zone(s,side)

func world_outline(outline: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Vector2 in outline: points.append(point*plan_scale)
	return points

func in_lake(at: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(at,lake_outline): return false
	return not island_outlines.any(func(outline: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at,outline))

func on_land(location: Vector3) -> bool:
	return not in_lake(Vector2(location.x,location.z))

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return on_land(location) and not in_building(at,4.0) and not on_seats(at) and not Dressing.in_crowd(crowd_ground,at) \
		and not in_gravel(at)

# Whether a ground point lies on the gravel the official map draws (Map.GRAVEL).
func in_gravel(at: Vector2) -> bool:
	return gravel_outlines.any(func(outline: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at,outline))

# trackside.gd puts standing spectators at braking corners. The official map marks no spectator
# ground at the barriers outside its viewing mounds and platforms (build_dressing()).
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

# Concrete walls stand where the tyre walls would on a permanent circuit.
# Remnants of the park drive centre markings between race weekends.
func build_road() -> void:
	for j in [2,5,7,9]:
		for s in range(int(bends[j].y+24),int(bends[j+1].x-12),12):
			ribbon(s,s+3,-0.06,0.06,0.021,Color("#aead9e"),Pavement.MARKING)
	super.build_road()

func build_barriers() -> void:
	pass

func build_scenery() -> void:
	build_start_bridge("M E L B O U R N E")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	build_lake()
	build_lake_bridges()
	build_sailboats()
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight, the grandstands where the official map puts
	# them.
	build_pit_garages(Color("#1f4e9c"))
	build_stands()
	# A large screen behind Jones, beyond the outside of Turn 1, marks the end of the main straight.
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*52.0)
	# Batched Albert Park landmarks: Race Control tower, Lakeside pedestrian overpasses, and
	# the Melbourne CBD skyline beyond the north end of the lake.
	build_landmarks()
	build_cbd_skyline()
	# Fans on the mapped viewing mounds and wheelchair platforms.
	build_dressing()
	# Belts of the park's elms, river red gums, cypresses and palms close behind the walls and
	# farther out, so trees stand over the walls' catch fences all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(1954,[Vector2(28.0,45.0),Vector2(65.0,95.0)],{"broadleaf":0.72,"conifer":0.18,"palm":0.10},tree_allowed,22.0)
	# Elms, river red gums, cypresses and Canary Island palms across the park.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1953
	tree_mix = {"broadleaf":0.72,"conifer":0.18,"palm":0.10}
	build_forest(rng,680)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Albert Park Race Control tower on the pit side approaching Turn 1.
	var ts := LINE+175.0
	var tf := forest_floor(road(ts,28.0))
	if on_land(tf) and clear_of_road(tf,22.0) and not in_building(flat(tf),4.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.6,15.0,7.6),Transform3D(tb,tf+Vector3.UP*7.5),paint,shade,true,Color("#e6e4de"))
		scenery.add_box(Vector3(10.2,3.4,10.2),Transform3D(tb,tf+Vector3.UP*16.2),paint,shade,false,Color("#314658"))
		scenery.add_box(Vector3(10.8,0.65,10.8),Transform3D(tb,tf+Vector3.UP*18.2),paint,shade,false,STAND_BLUE)
		scenery.add_box(Vector3(8.0,0.75,8.0),Transform3D(tb,tf+Vector3.UP*11.0),paint,flat_shade,false,STAND_GOLD)
	# The visitor map's pedestrian overpasses OP1 to OP8 (Map.OVERPASSES); OP1 also spans the pit
	# exit.
	var schemes := [[STAND_BLUE,STAND_GOLD],[Color("#243952"),Color("#e6e4de")],[STAND_BLUE,Color("#cc2f28")]]
	for k in Map.OVERPASSES.size():
		var bs: float = LINE+Map.OVERPASSES[k]
		pavement_profile.spans.append(Vector2(bs,1.4))
		var span_c: Color = schemes[k%schemes.size()][0]
		var stripe_c: Color = schemes[k%schemes.size()][1]
		var mid := road(bs)
		var right := across(bs)
		var along := direction(bs)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var deck_y := mid.y+6.6
		# Each pier stands beyond the wall, and on the right beyond the pit lane where it runs.
		var reach := {-1.0:WALL+2.8,1.0:maxf(WALL+2.8,paved_pit_side(bs)+2.8)}
		for side: float in [-1.0,1.0]:
			var foot: Vector3 = forest_floor(mid+right*side*reach[side])
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.5,ph,2.2),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#d0cec7"))
		var span_len: float = reach[-1.0]+reach[1.0]+1.6
		var centre: Vector3 = Vector3(mid.x,deck_y,mid.z)+right*(reach[1.0]-reach[-1.0])*0.5
		# Temporary pedestrian deck with open rails and vertical stanchions.
		for side: float in [-1,1]:
			var rim := centre+along*side*1.24+Vector3.UP*1.08
			scenery.add_box(Vector3(span_len,0.09,0.09),Transform3D(basis,rim+Vector3.UP),paint,flat_shade,false,Color("#b9c0c1"))
			var bays := ceili(span_len/2.5)
			for j in range(bays+1):
				var post := rim+right*span_len*(float(j)/bays-0.5)+Vector3.UP*0.5
				scenery.add_box(Vector3(0.08,1.1,0.08),Transform3D(basis,post),paint,flat_shade,false,Color("#a5a9aa"))
		scenery.add_box(Vector3(span_len,2.1,2.6),Transform3D(basis,centre),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.6,0.08),Transform3D(basis,centre+along*face),paint,flat_shade,false,stripe_c)

# Batched Melbourne CBD skyline towers beyond the north end of Albert Park Lake (Eureka Tower,
# Australia 108, Rialto Towers and surrounding Docklands/CBD glass towers), all in SceneryBatch.
func build_cbd_skyline() -> void:
	var paint := material(Color.WHITE)
	var flat_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n_dir := Vector3(north.x,0.0,north.y).normalized()
	var e_dir := Vector3(-n_dir.z,0.0,n_dir.x)
	var pivot := Vector3(450.0,0.0,-250.0)*plan_scale
	var base_y := water_level()+3.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1996
	# [east_offset, north_dist, width, depth, height, colour, feature]
	var heroes := [
		[-120.0,1880.0,52.0,52.0,297.0,Color("#304c67"),"Eureka"],   # Eureka Tower
		[35.0,1830.0,58.0,54.0,317.0,Color("#41596e"),"Starburst"],     # Australia 108
		[-340.0,2100.0,62.0,46.0,251.0,Color("#394b5c"),""],  # Rialto Towers
		[260.0,2150.0,54.0,54.0,260.0,Color("#5c6b78"),""],   # 101 Collins
		[150.0,1980.0,48.0,48.0,235.0,Color("#4d6272"),""],
		[-220.0,2020.0,50.0,46.0,220.0,Color("#566673"),""]
	]
	for h: Array in heroes:
		var eo: float = h[0]
		var nd: float = h[1]
		var w: float = h[2]
		var d: float = h[3]
		var ht: float = h[4]
		var col: Color = h[5]
		var pos := pivot+e_dir*eo+n_dir*nd+Vector3.UP*(base_y+ht*0.5)
		var basis := Basis(Vector3.UP,atan2(e_dir.x,e_dir.z))
		scenery.add_box(Vector3(w,ht,d),Transform3D(basis,pos),paint,flat_shade,false,col)
		var base := pos-Vector3.UP*ht*0.5
		if h[6]=="Eureka":
			# Gold glazing on the top ten storeys and the red vertical seam.
			scenery.add_box(Vector3(w+1,33,d+1),Transform3D(basis,base+Vector3.UP*(ht-16.5)),paint,flat_shade,false,STAND_GOLD)
			scenery.add_box(Vector3(3,ht,5),Transform3D(basis,pos-n_dir*w*0.5),paint,flat_shade,false,Color("#ab3233"))
		elif h[6]=="Starburst":
			# Australia 108's projecting star at the sky lobby below the summit.
			for angle in [0.0,PI/4]:
				scenery.add_box(Vector3(w+14,13,d+14),Transform3D(basis*Basis(Vector3.UP,angle),base+Vector3.UP*212),paint,flat_shade,false,STAND_GOLD)
	var shades := [Color("#546473"),Color("#62717e"),Color("#465564"),Color("#727d87"),Color("#5e6a73")]
	for i in range(24):
		var eo := rng.randf_range(-950.0,950.0)
		var nd := rng.randf_range(1650.0,2500.0)
		var w := rng.randf_range(34.0,66.0)
		var d := rng.randf_range(34.0,62.0)
		var ht := rng.randf_range(85.0,215.0)
		var pos := pivot+e_dir*eo+n_dir*nd+Vector3.UP*(base_y+ht*0.5)
		var basis := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
		scenery.add_box(Vector3(w,ht,d),Transform3D(basis,pos),paint,flat_shade,false,shades[i%shades.size()])

# The grandstands on the official map (Map.STANDS), each a bank of seats about ROW_DEPTH metres
# deep for each row, all in two shared surfaces: stands with blue fascias, some with a roof over
# their back rows, and the roofed Fangio stand with a gold one. A stand is made shallower where
# another part of the lap or the lake's shore comes close behind it, and leaves a gap where its
# front would.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const ROW_DEPTH := 0.8
var seating: Array[Rect2] = []
func build_stands() -> void:
	var atlas := Tribune.new(STAND_BLUE)
	var open := Terraces.new(self,atlas.mat,STAND_BLUE)
	var covered := Terraces.new(self,atlas.mat,STAND_GOLD)
	for stand: Array in Map.STANDS:
		var from: float = stand[1]
		var to: float = stand[2]
		var side: float = stand[3]
		var front: float = stand[4]
		var roof: float = stand[6]
		var batch: Terraces = covered if roof>=1.0 else open
		batch.roof_reach = roof
		for run: Array in stand_runs(from,to,side,front,stand[5]*ROW_DEPTH):
			batch.bank(run,roof>0.0)
		crowd_spots.append(forest_floor(road(LINE+(from+to)*0.5,side*(front+8.0)))+Vector3.UP*4.0)
	if not open.bays.is_empty(): open.finish("Stands")
	if not covered.bays.is_empty(): covered.finish("Fangio")
	seating.append_array(open.bays)
	seating.append_array(covered.bays)
	taken_ground.append_array(seating)
	for bay in seating:
		for z in range(floori(bay.position.y/SEAT_CELL),floori(bay.end.y/SEAT_CELL)+1):
			for x in range(floori(bay.position.x/SEAT_CELL),floori(bay.end.x/SEAT_CELL)+1):
				if not seat_cells.has(Vector2i(x,z)): seat_cells[Vector2i(x,z)] = []
				seat_cells[Vector2i(x,z)].append(bay)

# Whether a ground point lies on a stand, or on spectator ground kept clear of trees
# (keep_clear()). Each piece of ground is filed by SEAT_CELL square.
const SEAT_CELL := 64.0
var seat_cells := {}
func on_seats(at: Vector2) -> bool:
	for bay: Rect2 in seat_cells.get(Vector2i((at/SEAT_CELL).floor()),[]):
		if bay.has_point(at): return true
	return false

# Keeps trees off the ground from lap distance from to to, near to far metres out on one side, in
# pieces 8 m long.
func keep_clear(from: float, to: float, side: float, near: float, far: float) -> void:
	var s := from
	while s<to:
		var piece := Rect2(flat(road(LINE+s,side*near)),Vector2.ZERO)
		for corner: Vector3 in [road(LINE+s,side*far),road(LINE+minf(s+8.0,to),side*near),road(LINE+minf(s+8.0,to),side*far)]:
			piece = piece.expand(flat(corner))
		for z in range(floori(piece.position.y/SEAT_CELL),floori(piece.end.y/SEAT_CELL)+1):
			for x in range(floori(piece.position.x/SEAT_CELL),floori(piece.end.x/SEAT_CELL)+1):
				if not seat_cells.has(Vector2i(x,z)): seat_cells[Vector2i(x,z)] = []
				seat_cells[Vector2i(x,z)].append(piece)
		s += 8.0

# Cross sections in plan metres about every 12 m from lap distance from to to, front metres out on
# one side and depth metres deep, as runs of neighbouring sections.
func stand_runs(from: float, to: float, side: float, front: float, depth: float) -> Array:
	var runs := []
	var run := []
	var count := maxi(1,ceili((to-from)/12.0))
	for i in count+1:
		var s := LINE+lerpf(from,to,float(i)/count)
		var near := road(s,side*front)
		var reach := depth
		while reach>6.0 and not (clear_of_road(road(s,side*(front+reach)),BARRIER+4.0) and park_open(road(s,side*(front+reach)))):
			reach -= 2.0
		if not clear_of_road(near,BARRIER+2.0) or not park_open(near):
			if run.size()>1: runs.append(run)
			run = []
			continue
		var rear := road(s,side*(front+reach))
		run.append([near.x/plan_scale,near.z/plan_scale,rear.x/plan_scale,rear.z/plan_scale])
	if run.size()>1: runs.append(run)
	return runs

# Race-weekend dressing (dressing.gd): fans on the viewing mounds the official map marks
# (Map.GENERAL_ADMISSION) and on its wheelchair platforms (Map.PLATFORMS). The map marks no other
# spectator ground at the barriers, so no crowd lines the bends. The concrete walls and their
# fences already line the road, so no walls with boards are added. All of it keeps off the stands
# and the lake.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_BLUE := Color("#1f4e9c")
const STAND_GOLD := Color("#e0a526")
var crowd_ground: Array = []
const SHORE_GAP := 12.0
# Fans on the lakeside mounds stand this close to the water.
const CROWD_SHORE_GAP := 2.0
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1996
	# Each mound in pieces of up to 160 m, so that its crowd is heard all along it.
	for area: Array in Map.GENERAL_ADMISSION:
		var s: float = area[0]
		while s<area[1]:
			var to := minf(s+160.0,area[1])
			var slope := dressing.hillside_crowd(LINE+s,LINE+to,area[2],rng,crowd_open,area[4]-BARRIER,2,Dressing.SHIRTS,area[3]-BARRIER)
			if not slope.is_empty():
				crowd_ground.append(slope)
				# Trackside boards, posts and service roads (trackside.gd) keep off the crowd.
				for patch: Rect2 in slope[1]: taken_ground.append(patch)
			s = to
		keep_clear(area[0],area[1],area[2],area[3]-2.0,area[4]+2.0)
	# The left of the main straight, from Schumacher to Piastri, gangways between the stands too.
	keep_clear(4662.0,5303.0,-1.0,WALL+2.0,48.0)
	for platform: Array in Map.PLATFORMS: build_platform(dressing,platform,rng)

# A wheelchair viewing platform (Map.PLATFORMS): a deck a metre above the ground, railed at the
# front, with a ramp down from its back at the far end and a roof where the map says so, and
# wheelchair users along the rail with companions standing behind.
const PLATFORM_PIECE := 8.0
func build_platform(dressing: Dressing, platform: Array, rng: RandomNumberGenerator) -> void:
	var from: float = platform[0]
	var to: float = platform[1]
	var side: float = platform[2]
	var front: float = platform[3]
	var depth: float = platform[4]
	var roofed: bool = platform[5]
	var count := maxi(1,ceili((to-from)/PLATFORM_PIECE))
	var deck := -INF
	for i in count+1:
		var s := LINE+lerpf(from,to,float(i)/count)
		for lane: float in [front,front+depth]: deck = maxf(deck,forest_floor(road(s,side*lane)).y)
	deck += 1.0
	var concrete := Color("#b9bdc0")
	var steel := Color("#9aa1a6")
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var bounds := Rect2(flat(road(LINE+from,side*front)),Vector2.ZERO)
	for i in count:
		var s := LINE+lerpf(from,to,(i+0.5)/count)
		var length := (to-from)/count+0.2
		var outward := across(s)*side
		var basis := Basis(outward,Vector3.UP,outward.cross(Vector3.UP))
		var middle := road(s,side*(front+depth*0.5))
		var low := minf(forest_floor(road(s,side*front)).y,forest_floor(road(s,side*(front+depth))).y)-0.5
		scenery.add_box(Vector3(depth,deck-low,length),Transform3D(basis,Vector3(middle.x,(deck+low)*0.5,middle.z)),dressing.paint,shade,true,concrete)
		var top := Transform3D(basis,Vector3(middle.x,deck,middle.z))
		dressing.put(top,Vector3(-depth*0.5+0.1,0.55,0),Vector3(0.08,1.1,length),steel)
		if roofed:
			dressing.put(top,Vector3(0,3.2,0),Vector3(depth+1.0,0.3,length),Color("#d6dce0"))
			dressing.put(top,Vector3(depth*0.5-0.3,1.6,length*0.5-0.2),Vector3(0.25,3.2,0.25),steel)
		# Along the rail, wheelchair users; behind them, companions standing.
		var k := 0.0
		while k<length-1.0:
			var along := -length*0.5+0.8+k
			if rng.randf()<0.75:
				dressing.put(top,Vector3(-depth*0.5+1.1,0.3,along),Vector3(0.7,0.6,0.65),Color("#2b2f36"))
				scenery.add(dressing.person,top*Transform3D(Basis(Vector3.UP,PI*0.5).scaled(Vector3(1,0.72,1)),Vector3(-depth*0.5+1.15,0.35,along)),
					dressing.people,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[rng.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,-1.0,true)
			if rng.randf()<0.5:
				scenery.add(dressing.person,top*Transform3D(Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.3,0.3)),Vector3(-depth*0.5+2.4,0.0,along)),
					dressing.people,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[rng.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,-1.0,true)
			k += 1.6
		for lane: float in [front,front+depth]:
			for end: float in [-0.5,0.5]: bounds = bounds.expand(flat(road(s+length*end,side*lane)))
	# The ramp: 1.6 m wide, down from the back of the deck at the far end at about 1 in 12.
	var at := LINE+to-1.2
	var away := across(at)*side
	var rise := maxf(deck-forest_floor(road(at,side*(front+depth+6.0))).y,0.3)
	var run := rise*12.0
	var ramp_basis := Basis(away.cross(Vector3.UP),Vector3.UP,-away)*Basis(Vector3.RIGHT,-atan2(rise,run))
	var foot := road(at,side*(front+depth))+away*run*0.5
	scenery.add_box(Vector3(1.6,0.3,run),Transform3D(ramp_basis,Vector3(foot.x,deck-rise*0.5-0.15,foot.z)),dressing.paint,shade,false,concrete)
	taken_ground.append(bounds.grow(2.0))
	keep_clear(from-2.0,to+2.0,side,front-2.0,front+depth+run+2.0)
	var centre := road(LINE+(from+to)*0.5,side*(front+depth*0.5))
	crowd_spots.append(Vector3(centre.x,deck+1.5,centre.z))

# Whether a ground point is parkland well back from the lake's shore and its islands' shores, and
# clear of mapped buildings. The shore's edges are filed once by the SHORE_CELL square of ground
# each reaches within SHORE_GAP of, so a point is measured only against the edges near it.
const SHORE_CELL := 32.0
var shore_cells := {}
func park_open(location: Vector3) -> bool:
	return open_ground(location,SHORE_GAP)

# The same for the mounds' fans, who stand up to CROWD_SHORE_GAP from the water, off the gravel.
func crowd_open(location: Vector3) -> bool:
	return open_ground(location,CROWD_SHORE_GAP) and not in_gravel(flat(location))

func open_ground(location: Vector3, gap: float) -> bool:
	var at := Vector2(location.x,location.z)
	if in_lake(at) or in_building(at,6.0): return false
	if shore_cells.is_empty():
		for outline in [lake_outline]+island_outlines:
			for k in range(outline.size()):
				var a: Vector2 = outline[k]
				var b: Vector2 = outline[(k+1)%outline.size()]
				var low := Vector2i(((a.min(b)-Vector2.ONE*SHORE_GAP)/SHORE_CELL).floor())
				var high := Vector2i(((a.max(b)+Vector2.ONE*SHORE_GAP)/SHORE_CELL).floor())
				for x in range(low.x,high.x+1):
					for z in range(low.y,high.y+1):
						if not shore_cells.has(Vector2i(x,z)): shore_cells[Vector2i(x,z)] = []
						shore_cells[Vector2i(x,z)].append([a,b])
	for edge: Array in shore_cells.get(Vector2i((at/SHORE_CELL).floor()),[]):
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at,edge[0],edge[1]))<gap: return false
	return true

# The lake, a little below the park, with its islands left as land. The surface is cut into squares
# so each piece is a simple polygon; a square that would wholly hold an island is split again.
func build_lake() -> void:
	var level := water_level()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material(Color("#4a6f74")))
	var box := Rect2(lake_outline[0],Vector2.ZERO)
	for point in lake_outline: box = box.expand(point)
	var cell := 40.0
	for row in range(ceili(box.size.y/cell)):
		for column in range(ceili(box.size.x/cell)):
			add_lake_square(surface,Rect2(box.position+Vector2(column,row)*cell,Vector2(cell,cell)),level)
	var water := MeshInstance3D.new()
	water.name = "Lake"
	water.mesh = surface.commit()
	add_child(water)

func add_lake_square(surface: SurfaceTool, square: Rect2, level: float) -> void:
	var corner := square.position
	var size := square.size
	var outline := PackedVector2Array([corner,corner+Vector2(size.x,0),corner+size,corner+Vector2(0,size.y)])
	var pieces: Array[PackedVector2Array] = []
	pieces.append_array(Geometry2D.intersect_polygons(outline,lake_outline))
	for island in island_outlines:
		var bounds := Rect2(island[0],Vector2.ZERO)
		for point in island: bounds = bounds.expand(point)
		if not square.intersects(bounds): continue
		if square.encloses(bounds):
			if size.x<4.0: return
			var half := size*0.5
			for offset: Vector2 in [Vector2.ZERO,Vector2(half.x,0),Vector2(0,half.y),half]:
				add_lake_square(surface,Rect2(corner+offset,half),level)
			return
		var cut: Array[PackedVector2Array] = []
		for piece in pieces: cut.append_array(Geometry2D.clip_polygons(piece,island))
		pieces = cut
	for piece in pieces:
		var triangles := Geometry2D.triangulate_polygon(piece)
		for index in triangles:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(piece[index].x,level,piece[index].y))

# Whether a point lies at least margin metres inside the lake, clear of its islands.
func lake_inside_by(at: Vector2, margin: float) -> bool:
	if not in_lake(at): return false
	for outline in [lake_outline]+island_outlines:
		for k in range(outline.size()):
			var edge := Geometry2D.get_closest_point_to_segment(at,outline[k],outline[(k+1)%outline.size()])
			if at.distance_to(edge)<margin: return false
	return true

# The lake footbridges (LAKE_BRIDGES): a pontoon deck a little above the water with a rail on each
# side, from 4 m of shore to 4 m of shore.
const BRIDGE_SHORE := 4.0
var lake_bridges: Array[PackedVector2Array] = []
func build_lake_bridges() -> void:
	var level := water_level()
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for pair: Array in LAKE_BRIDGES:
		var a: Vector2 = pair[0]*plan_scale
		var b: Vector2 = pair[1]*plan_scale
		var first := -1.0
		var last := -1.0
		for k in range(201):
			var t := k/200.0
			if in_lake(a.lerp(b,t)):
				if first<0.0: first = t
				last = t
		if first<0.0: continue
		var margin := BRIDGE_SHORE/a.distance_to(b)
		var from := a.lerp(b,maxf(0.0,first-margin))
		var to := a.lerp(b,minf(1.0,last+margin))
		lake_bridges.append(PackedVector2Array([from,to]))
		var along := Vector3(to.x-from.x,0.0,to.y-from.y)
		var length := along.length()
		var z := along/length
		var basis := Basis(Vector3.UP.cross(z),Vector3.UP,z)
		var middle := Vector3((from.x+to.x)*0.5,level+0.55,(from.y+to.y)*0.5)
		scenery.add_box(Vector3(4.0,0.5,length),Transform3D(basis,middle),paint,shade,false,Color("#d6d2c6"))
		for edge: float in [-1.9,1.9]:
			scenery.add_box(Vector3(0.08,1.0,length),Transform3D(basis,middle+basis.x*edge+Vector3.UP*0.75),paint,shade,false,Color("#9aa1a6"))

# Whether a plan point lies within margin metres of a lake footbridge.
func near_lake_bridge(at: Vector2, margin: float) -> bool:
	for bridge in lake_bridges:
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at,bridge[0],bridge[1]))<margin: return true
	return false

# Dinghies from the lake's sailing clubs, out on the water away from the shore and the footbridges.
func build_sailboats() -> void:
	var level := water_level()
	var look := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var rng := RandomNumberGenerator.new()
	rng.seed = 1953
	var box := Rect2(lake_outline[0],Vector2.ZERO)
	for point in lake_outline: box = box.expand(point)
	var placed := 0
	var tries := 0
	while placed<14 and tries<3000:
		tries += 1
		var at := box.position+Vector2(rng.randf()*box.size.x,rng.randf()*box.size.y)
		if not lake_inside_by(at,18.0) or near_lake_bridge(at,15.0): continue
		var spot := Vector3(at.x,level,at.y)
		if not clear_of_road(spot,45.0): continue
		placed += 1
		var turn := Basis(Vector3.UP,rng.randf_range(0,TAU))
		var length := rng.randf_range(4.0,6.5)
		scenery.add_box(Vector3(length*0.35,0.6,length),Transform3D(turn,spot+Vector3.UP*0.15),look,shade,false,
			Color("#f4f2ec") if rng.randf()<0.8 else Color("#2f5f9a"))
		var mast := length*1.3
		scenery.add_box(Vector3(0.12,mast,0.12),Transform3D(turn,spot+turn*Vector3(0,0,-length*0.1)+Vector3.UP*(0.4+mast*0.5)),look,shade,false,Color("#cfd3d4"))
		var sail := turn*Basis(Vector3.UP,rng.randf_range(-0.5,0.5))
		scenery.add_box(Vector3(0.05,mast*0.8,length*0.5),Transform3D(sail,spot+turn*Vector3(0,0,length*0.15)+Vector3.UP*(0.7+mast*0.42)),look,shade,false,
			Color("#fbf8f0") if rng.randf()<0.7 else Color("#d9473b"),true)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The city centre to the north, Port Phillip Bay to the south-west, the Dandenong Ranges low on
	# the eastern horizon, and the suburbs elsewhere.
	return [[195,285,"sea",0,0],[335,25,"city",4.5,0.75],[25,195,"city",0.8,0.5],[285,335,"city",1.2,0.55],[70,110,"hills",1.3,0.3]]
