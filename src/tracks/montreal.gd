extends "res://src/tracks/mapped_city.gd"

# Circuit Gilles-Villeneuve, Île Notre-Dame, Montreal: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/ca-1978.geojson
# The trace runs clockwise. Its first point is moved onto the timing line, located from Formula 1
# timing position data; the published race distance is exactly 70 laps, so the race starts there.
const LAP_METRES := 4361.0
const POINTS := [
	Vector2(0,0), Vector2(0,-41.84), Vector2(6.62,-90.67), Vector2(42.89,-218.6),
	Vector2(42.67,-234.63), Vector2(33.8,-246.11), Vector2(-2.1,-269.54), Vector2(-8.86,-276.5),
	Vector2(-10.71,-288.41), Vector2(-7.46,-299.59), Vector2(-0.14,-310.12), Vector2(11.76,-317.19),
	Vector2(25.83,-320.19), Vector2(43.13,-317.37), Vector2(61.53,-310.08), Vector2(104.97,-289.81),
	Vector2(134.26,-274.33), Vector2(161.18,-253.49), Vector2(186.37,-230.23), Vector2(242.4,-163.74),
	Vector2(275.18,-121.21), Vector2(280.64,-108.72), Vector2(280.89,-99.1), Vector2(278.91,-89.85),
	Vector2(268.76,-70.21), Vector2(264.35,-57.75), Vector2(264.04,-47.1), Vector2(267.14,-37.58),
	Vector2(326.6,65.07), Vector2(337.9,78.52), Vector2(360.1,100.28), Vector2(373.07,115.13),
	Vector2(385.91,139.53), Vector2(391.27,164.29), Vector2(393.76,189.15), Vector2(392.88,208.6),
	Vector2(369.38,349.77), Vector2(367.44,361.62), Vector2(370.92,371.77), Vector2(378.89,380.5),
	Vector2(394.22,386.72), Vector2(416.45,385.05), Vector2(429,385.52), Vector2(443.32,392.14),
	Vector2(454.75,402.45), Vector2(462.39,412.71), Vector2(468.85,424.92), Vector2(472.23,435.61),
	Vector2(475.88,456.38), Vector2(477.84,481.59), Vector2(479.7,512.77), Vector2(476.49,538.27),
	Vector2(467.55,647.79), Vector2(457.08,706.13), Vector2(448.02,752.98), Vector2(435.51,804.01),
	Vector2(423.39,843.94), Vector2(412.68,875.21), Vector2(349.32,1023.05), Vector2(340.64,1036.06),
	Vector2(330.57,1040.16), Vector2(320.7,1040.69), Vector2(306.44,1039.49), Vector2(294.93,1041.33),
	Vector2(283.39,1045.76), Vector2(270.05,1055.86), Vector2(259.17,1068.39), Vector2(248.28,1086.22),
	Vector2(185.45,1233.7), Vector2(156.86,1314.55), Vector2(142.32,1372.23), Vector2(130.22,1431.88),
	Vector2(127.48,1451.6), Vector2(126.42,1472.61), Vector2(131.9,1613.77), Vector2(131.48,1622.16),
	Vector2(129.37,1629.25), Vector2(121.81,1635.45), Vector2(109.16,1635.53), Vector2(101.82,1631.63),
	Vector2(97.36,1624.59), Vector2(96.44,1619.14), Vector2(98.18,1588.11), Vector2(101.25,1540.72),
	Vector2(101.93,1524.95), Vector2(98.8,1506.86), Vector2(85.46,1462.78), Vector2(73.61,1423.66),
	Vector2(21.74,1177.25), Vector2(16.16,1145.58), Vector2(-12.94,487.6), Vector2(-14.1,460.38),
	Vector2(-11.36,451.81), Vector2(-4.33,445.97), Vector2(6.87,443.63), Vector2(14.75,437.93),
	Vector2(18.77,430.7), Vector2(19.92,420.75), Vector2(13.74,306.62), Vector2(9.9,213.05),
	Vector2(4.31,101.16)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data; Turn 12 is the kink on the long back straight.
const BENDS := [
	[3,5,"TURN 1"], [6,13,"TURN 2"], [20,23,"TURN 3"], [24,29,"TURN 4"],
	[30,35,"TURN 5"], [37,40,"TURN 6"], [41,48,"TURN 7"], [58,61,"TURN 8"],
	[62,67,"TURN 9"], [74,81,"TURN 10"], [83,85,"TURN 11"], [88,89,"TURN 12"],
	[91,93,"TURN 13"], [94,97,"TURN 14"]
]
const BRAKING := [0, 2, 4, 5, 7, 9, 12]
# The island is level. Canada's national terrain model (CDEM, through the Mapzen terrain tiles)
# gives 9.9 m for nearly all of the lap; its one 5 m rise, before the hairpin, is not in SRTM or
# explained by any mapped bridge, so the road is kept flat at 10 m.
const HEIGHT := 10.0
# Catch fences stand this tall on the walls, in metres.
const FENCE_HEIGHT := 3.5
# Concrete walls line the circuit this far from the centreline.
const WALL := 12.0
# Land around the circuit, as OpenStreetMap outlines it, in the same plan metres as POINTS and clipped to
# the ground: Île Notre-Dame, Île Sainte-Hélène, the Montreal shore and two islets. Everything else is river.
const LAND := [
	[
		Vector2(693.4,1085.3), Vector2(680.2,1091.1), Vector2(669.4,1110.5), Vector2(676.8,1115.1), Vector2(688.8,1108), Vector2(698.6,1090.4)],
	[
		Vector2(737.9,1172.8), Vector2(723.2,1175.8), Vector2(718.5,1183.4), Vector2(763.8,1189.2)],
	[
		Vector2(723.1,837.6), Vector2(690.9,842.5), Vector2(652.2,861.6), Vector2(577.5,1008.5), Vector2(550.7,1075.1), Vector2(518,1134.2),
		Vector2(477.9,1229.2), Vector2(454.4,1272.5), Vector2(396.7,1413.7), Vector2(349.4,1577.4), Vector2(293.8,1675.3), Vector2(289.2,1692.2),
		Vector2(280.6,1748.5), Vector2(289.5,1874.1), Vector2(287.3,1930), Vector2(770,1930), Vector2(770,853.1), Vector2(752.7,843.9),
		Vector2(737.1,839.1)],
	[
		Vector2(147.5,1930), Vector2(160.8,1736.1), Vector2(184.1,1516.4), Vector2(206.9,1386.2), Vector2(376.6,990.6), Vector2(434.9,861.2),
		Vector2(463,775.5), Vector2(483.1,682), Vector2(497.4,451.2), Vector2(478,293.5), Vector2(457.5,216), Vector2(410.1,73.8),
		Vector2(363.8,-17.4), Vector2(295.6,-125.3), Vector2(169.3,-293.7), Vector2(87.8,-351), Vector2(29.5,-400.5), Vector2(-81.7,-474.9),
		Vector2(-154,-500.4), Vector2(-158.8,-504.4), Vector2(-169.7,-505.4), Vector2(-172.6,-510.4), Vector2(-157.7,-412.3), Vector2(-266.4,-378.6),
		Vector2(-241.7,-206), Vector2(-210.1,414.4), Vector2(-205.4,419.4), Vector2(-194.7,419.7), Vector2(-151.9,1336), Vector2(-118.5,1930)]
]
# Water on the islands: the Olympic Basin, Lac des Régates, the lagoons, Lac des Cygnes and the ponds.
const LAKES := [
	[
		Vector2(-56.8,-2.5), Vector2(-41.2,321.6), Vector2(-42.8,321.7), Vector2(-41.9,336.9), Vector2(-40.2,336.8), Vector2(-36.7,435.5),
		Vector2(-23.5,690.6), Vector2(-19.9,780.1), Vector2(-21.1,780.2), Vector2(-19.3,791.5), Vector2(-20.7,791.6), Vector2(-17,829.9),
		Vector2(-18.9,830.1), Vector2(-17.6,860.4), Vector2(-15.6,860.5), Vector2(3.2,1279.6), Vector2(2.2,1279.7), Vector2(3.9,1291.4),
		Vector2(2.7,1291.4), Vector2(4.9,1320.4), Vector2(3.8,1320.4), Vector2(4.5,1335.8), Vector2(6.3,1335.8), Vector2(10.9,1433.6),
		Vector2(17.5,1579.4), Vector2(16,1579.4), Vector2(16.1,1581.5), Vector2(17.5,1581.5), Vector2(18.1,1591.1), Vector2(16.4,1591.1),
		Vector2(16.9,1600.5), Vector2(18.4,1600.2), Vector2(19.9,1620.6), Vector2(18.1,1620.8), Vector2(18.8,1636.3), Vector2(20.7,1636.1),
		Vector2(25,1709.1), Vector2(21.9,1709.4), Vector2(23,1733.2), Vector2(25.4,1776.1), Vector2(29.6,1775.9), Vector2(30.9,1818.2),
		Vector2(27.5,1818.4), Vector2(28.3,1836.5), Vector2(30,1836.4), Vector2(30.7,1844.5), Vector2(22.5,1844.6), Vector2(25.9,1926.4),
		Vector2(29.6,1926.4), Vector2(29.8,1930), Vector2(-76.7,1930), Vector2(-177.3,-236.9), Vector2(-175.1,-241.3), Vector2(-71.9,-245.6),
		Vector2(-68.4,-242.8), Vector2(-66.9,-198.2), Vector2(-65.8,-198.3), Vector2(-64.3,-178.4), Vector2(-66,-178.2), Vector2(-65.3,-162.7),
		Vector2(-63.5,-162.8)],
	[
		Vector2(436.9,1654.2), Vector2(450.3,1600.2), Vector2(475.2,1606.2), Vector2(448.2,1656.9)],
	[
		Vector2(104.1,671.6), Vector2(18.9,650.8), Vector2(17.8,622), Vector2(32.9,608.9), Vector2(43.8,603.3), Vector2(62.9,598.5),
		Vector2(73.7,598.6), Vector2(79.6,600.3), Vector2(78.9,603.6), Vector2(62.2,598.7), Vector2(94.8,646.6), Vector2(99.4,631.9),
		Vector2(104.7,632.8), Vector2(98.6,655.5)],
	[
		Vector2(108.8,608.1), Vector2(106.5,617), Vector2(105.4,616.7), Vector2(106.8,611.9), Vector2(81,604.2), Vector2(81.8,601)],
	[
		Vector2(16.7,575.3), Vector2(22.9,573.3), Vector2(111.9,596.7), Vector2(110.2,603.3), Vector2(74.3,593), Vector2(60.2,593.1),
		Vector2(47.5,596.2), Vector2(44.1,592.5), Vector2(17.5,613.9)],
	[
		Vector2(252.7,712.4), Vector2(252.1,706), Vector2(256,700), Vector2(258.1,701.6), Vector2(259.2,708), Vector2(255.6,712.7)],
	[
		Vector2(238.9,959.8), Vector2(236.2,959.9), Vector2(235.1,957.1), Vector2(234,947.3), Vector2(234.8,940.4), Vector2(238.4,937.4),
		Vector2(240.7,937.8), Vector2(243.4,943.9), Vector2(242,956.3)],
	[
		Vector2(135.4,595.8), Vector2(116.4,591.9), Vector2(115.3,595.4), Vector2(112.4,594.8), Vector2(111.9,596.7), Vector2(22.9,573.3),
		Vector2(21.4,555.3), Vector2(23.6,524.8), Vector2(39.7,430), Vector2(50.3,343.2), Vector2(47.8,322.3), Vector2(42,213.3),
		Vector2(46.6,189.3), Vector2(51.7,174.8), Vector2(48.3,169.7), Vector2(49,168.6), Vector2(56.7,172.6), Vector2(69.6,148.2),
		Vector2(60.6,143.4), Vector2(68.2,139.3), Vector2(80,125.1), Vector2(77.3,117.7), Vector2(70.6,110.9), Vector2(68.9,90.9),
		Vector2(73.4,73.1), Vector2(90.4,39.4), Vector2(96,19.7), Vector2(96.1,0.7), Vector2(85.2,-34.4), Vector2(85.1,-55.3),
		Vector2(95.6,-86.6), Vector2(99.3,-109.9), Vector2(107.5,-128.2), Vector2(111.5,-132.3), Vector2(126.6,-140.1), Vector2(134.5,-142.6),
		Vector2(148,-143.8), Vector2(161.6,-141.4), Vector2(176.8,-130.4), Vector2(180.8,-124.8), Vector2(189,-77.6), Vector2(192.3,-66.6),
		Vector2(214.8,-30.2), Vector2(216.8,-21.4), Vector2(217.9,-2.4), Vector2(216.7,7.2), Vector2(208.8,27.9), Vector2(206.8,39.6),
		Vector2(213.3,53.8), Vector2(221.9,66.1), Vector2(229.7,63.9), Vector2(232.9,64.8), Vector2(235.6,70.4), Vector2(240.5,75.4),
		Vector2(245.3,76.1), Vector2(247.5,79.6), Vector2(237.9,122.5), Vector2(236,212.4), Vector2(237.8,231.9), Vector2(252.2,278.2),
		Vector2(256.5,284.3), Vector2(288.2,315.4), Vector2(292.9,323.4), Vector2(292.6,331.6), Vector2(280,362.4), Vector2(278.1,363),
		Vector2(269.1,359), Vector2(264.5,362.2), Vector2(253.6,362.2), Vector2(233.7,355.1), Vector2(230.3,359.8), Vector2(223.9,360.6),
		Vector2(220.7,364), Vector2(216.6,362.4), Vector2(211.3,363.8), Vector2(203.7,383), Vector2(200.3,399.5), Vector2(174,485.2),
		Vector2(150,518.3)],
	[
		Vector2(150,518.3), Vector2(209.1,530.3), Vector2(207,540.7), Vector2(213.9,542.3), Vector2(206.7,576.6), Vector2(199.6,575.8),
		Vector2(198.8,579.4), Vector2(146.6,569.6), Vector2(145.9,574.7), Vector2(139.8,573.6), Vector2(135.3,596.7), Vector2(140.9,598),
		Vector2(144.1,595.8), Vector2(175.6,602.1), Vector2(175.7,604.4), Vector2(244.9,620), Vector2(222.9,725.2), Vector2(213.5,759.3),
		Vector2(165.8,895.7), Vector2(145.9,911.5), Vector2(145.7,914), Vector2(149,912), Vector2(155.2,915.7), Vector2(148.4,920.7),
		Vector2(146.5,920.3), Vector2(147.3,927.2), Vector2(134.9,936.6), Vector2(137.7,959.1), Vector2(119,1000.1), Vector2(75,1087.8),
		Vector2(47,1154.4), Vector2(40.3,1181.3), Vector2(39.8,1198.5), Vector2(55.2,1267.6), Vector2(61.5,1286.9), Vector2(113.2,1307.9),
		Vector2(133.4,1305.6), Vector2(138.5,1307.2), Vector2(140.9,1303.1), Vector2(152.5,1265.6), Vector2(179.4,1193.2), Vector2(198.9,1150.2),
		Vector2(257.4,1031.4), Vector2(291,951.5), Vector2(344.7,802.9), Vector2(363.3,737.1), Vector2(385.2,634.1), Vector2(307.1,619.3),
		Vector2(219.5,599.3), Vector2(238.4,499), Vector2(224.3,493.5), Vector2(174,485.2)],
	[
		Vector2(758.4,1200), Vector2(770,1198.1), Vector2(770,1024.2), Vector2(693.1,1049.5), Vector2(679.9,1073.9), Vector2(672.3,1081),
		Vector2(663,1095.4), Vector2(654.4,1120), Vector2(645.5,1131.9), Vector2(646.1,1139.5), Vector2(649.5,1146.1), Vector2(649.7,1153),
		Vector2(657.7,1158.2), Vector2(663.3,1157.2), Vector2(665.2,1153.5), Vector2(671.7,1149.5), Vector2(680.4,1148.5), Vector2(683.8,1151.3),
		Vector2(689.8,1161), Vector2(689.2,1165.1), Vector2(682.3,1169.9), Vector2(684.4,1176), Vector2(687.1,1178.3), Vector2(702,1186.1),
		Vector2(719.6,1191.9)]
]
# The Casino de Montréal, in the former French and Quebec pavilions of Expo 67.
const CASINO := [
	[
		Vector2(104.7,632.8), Vector2(103.3,636.3), Vector2(100.6,644.9), Vector2(99.4,650.6), Vector2(98.6,655.5), Vector2(99.8,660.9),
		Vector2(101.4,666.7), Vector2(104.1,671.6), Vector2(104.9,673.1), Vector2(109.3,671.6), Vector2(112,675.6), Vector2(114,673.9),
		Vector2(118.7,678.4), Vector2(124.9,681.9), Vector2(132.1,684.5), Vector2(142.1,685.7), Vector2(149.7,682.8), Vector2(159.6,679.1),
		Vector2(165.4,673.1), Vector2(168.9,668.9), Vector2(171.4,659.6), Vector2(171.2,652.4), Vector2(170,645), Vector2(167.5,639),
		Vector2(163.8,635.1), Vector2(164.1,632), Vector2(185.1,636.1), Vector2(186.5,629.6), Vector2(188.1,622.3), Vector2(181.3,621.4),
		Vector2(184.4,609.7), Vector2(196.7,611.3), Vector2(197.1,606.2), Vector2(174.6,602.3), Vector2(168.4,600.9), Vector2(173.2,574.9),
		Vector2(193.7,578.8), Vector2(198.4,556.7), Vector2(202.9,532.4), Vector2(155.3,523.3), Vector2(146.6,569.6), Vector2(163.9,573.1),
		Vector2(158.9,599), Vector2(150.6,597.3), Vector2(149.4,602.3), Vector2(134.8,599.9), Vector2(135.3,596.7), Vector2(135.4,595.8),
		Vector2(120.2,592.7), Vector2(116.4,591.9), Vector2(115.3,595.4), Vector2(108.7,617.7), Vector2(106.5,617), Vector2(105.4,616.7),
		Vector2(106.8,611.9), Vector2(81,604.2), Vector2(78.9,603.6), Vector2(62.2,598.7), Vector2(62,598.6), Vector2(94.8,646.6),
		Vector2(99.4,631.9)],
	[
		Vector2(104.6,714.6), Vector2(107.9,703.3), Vector2(108.7,700.7), Vector2(113.4,682.1), Vector2(114,673.9), Vector2(118.7,678.4),
		Vector2(124.9,681.9), Vector2(132.1,684.5), Vector2(142.1,685.7), Vector2(149.7,682.8), Vector2(159.6,679.1), Vector2(165.4,673.1),
		Vector2(168.9,668.9), Vector2(171.4,659.6), Vector2(171.2,652.4), Vector2(170,645), Vector2(167.5,639), Vector2(194.7,646),
		Vector2(190.9,660), Vector2(190.8,665), Vector2(191.6,669.8), Vector2(194.7,674.2), Vector2(197.1,677.6), Vector2(183.2,680),
		Vector2(176,684.3), Vector2(175.2,689.8), Vector2(167.6,694.8), Vector2(157.9,693), Vector2(153.6,704.8), Vector2(149.7,704.7),
		Vector2(146.9,701.6), Vector2(144.6,699.3), Vector2(140.8,697.9), Vector2(136.3,699.9)]
]
# The Biosphère, the Expo 67 geodesic dome: centre and radius in plan metres; OpenStreetMap gives it 62 m high.
const BIOSPHERE := Vector3(422.2,1664.5,37.6)

const Map := preload("res://src/tracks/montreal_map.gd")
# Wall colours of the mapped buildings: Expo 67 light concrete, modern pit/paddock steel-concrete,
# dark glass/slate (Quebec pavilion & towers), and warm Quebec brick park pavilions.
const FACADES := [Color("#d8dad4"),Color("#c6cacd"),Color("#485d6a"),Color("#9c6048")]

var land_outlines: Array[PackedVector2Array] = []
var lake_outlines: Array[PackedVector2Array] = []
var casino_outlines: Array[PackedVector2Array] = []

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.159,0.987)
	land_tint = Color("#55704a")
	city_tint = Color("#7e8a97")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 22.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 4/5 approaching Turn 6,
	# Sector 2 ends exiting the Turn 10 hairpin onto the Casino Straight.
	sector_splits = Vector2((bends[4].y+bends[5].x)*0.5-LINE,bends[9].y+60.0-LINE)/length_m
	# The pit lane leaves the road after the last chicane and rejoins before Turn 1, on the left of
	# the start straight, as OpenStreetMap shows it.
	pit_from = -400.0
	pit_to = 190.0
	pit_box_from = -120.0
	pit_side = -1.0
	apply_profile([Vector2(0,HEIGHT),Vector2(LAP_METRES*0.5,HEIGHT),Vector2(LAP_METRES,HEIGHT)],LAP_METRES)
	# Subtle localized corner camber at Turn 2 (Senna S) and the Turn 10 hairpin.
	apply_banking([
		[bends[1].x,bends[1].y,2.5],
		[bends[9].x,bends[9].y,3.0],
		[bends[2].x,bends[2].y,1.4],
		[bends[3].x,bends[3].y,1.2],
		[bends[7].x,bends[7].y,1.6],
		[bends[8].x,bends[8].y,1.3],
		[bends[12].x,bends[12].y,1.3],
		[bends[13].x,bends[13].y,1.1]
	],35.0)
	# The sprint ends after Turn 7.
	sprint_finish = bends[6].y+50
	for outline: Array in LAND: land_outlines.append(world_outline(outline))
	for outline: Array in LAKES: lake_outlines.append(world_outline(outline))
	for outline: Array in CASINO: casino_outlines.append(world_outline(outline))

func _init() -> void:
	# Summer island parkland and Montreal's Canadian white-and-crimson kerbs.
	grass_color = Color("#537744")
	verge_color = Color("#618249")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#cc2929")
	# Level ground around the circuit, not a hillside: the island lies just below the road
	# (build_rolling_heights), not a step below it, and shelves under the river at its shore.
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	embankment_width = 28.0
	embankment_most = 34.0
	# Mixed gravel traps and paved asphalt escape roads via runoff_paved_at().
	runoff_paved = false

# The island is level, just below the road. Under the river and the lakes the ground drops to a
# bed below the water, through a shallow shelf at the shore so the water meets the bank.
const GROUND_BELOW := 0.35
const WATER_BELOW := 1.1
const SHELF := -1.45
const RIVER_BED := -3.2
func build_rolling_heights() -> void:
	var level := road(LINE).y
	var wet := PackedByteArray()
	wet.resize(hill_heights.size())
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			wet[z*hill_columns+x] = 0 if on_land(Vector3(at.x,0,at.y)) else 1
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			if wet[k]==0:
				hill_heights[k] = level-GROUND_BELOW
				continue
			var shore := false
			for step: Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var nx := x+step.x
				var nz := z+step.y
				if nx>=0 and nx<hill_columns and nz>=0 and nz<hill_rows and wet[nz*hill_columns+nx]==0: shore = true
			hill_heights[k] = level+(SHELF if shore else RIVER_BED)
	# Bake regional SRTM 30 m terrain (Ile Sainte-Helene's Mont Boulle & shore rises) onto land
	# cells beyond 55 m from the road while keeping the St. Lawrence River and lakes flat.
	apply_dem_hills_on_land(wet,level)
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

# The shared terrain blend for land cells only, kept above the water plane so river and lake beds
# stay flat.
func apply_dem_hills_on_land(wet: PackedByteArray, level: float) -> void:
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
				var lim := p.y+maxf(0.0,d-clearance)*terrain_clearance_grade-GROUND_BELOW
				if lim<ceiling[k]: ceiling[k] = lim
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			if wet[k]!=0: continue
			var w := smoothstep(55.0,165.0,road_dist[k])
			if w<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var dem_y := maxf(level-GROUND_BELOW,sample_dem(at/plan_scale))
			var blended := lerpf(hill_heights[k],dem_y,w)
			hill_heights[k] = minf(blended,ceiling[k])

# Run-off zones at Turns 1-2, 3-4, 6-7, 8-9, the Turn 10 hairpin, and the Wall of Champions chicane.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 1, 2, 3, 5, 6, 7, 8, 9, 12]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# Real-life Circuit Gilles-Villeneuve mixes paved asphalt run-off (Turns 3-4, 6-7, and the
# Wall of Champions T13-T14 chicane) with gravel traps at T1-T2, T8-T9, and the T10 hairpin.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [2, 3, 5, 6, 12]:
		if at>=bends[i].x-14 and at<=bends[i].y+12: return true
	return false

# Red-and-white striped safety apron at the Wall of Champions chicane; darker tarmac
# on the other paved escape roads, and warm gravel in the traps.
const APRON_RED := Color("#c8322b")
const APRON_WHITE := Color("#e8e4da")
const ESCAPE_TARMAC := Color("#4c5054")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	if at>=bends[12].x-14 and at<=bends[12].y+12:
		return APRON_RED if posmod(floori(at/7.0),2)==0 else APRON_WHITE
	if runoff_paved_at(at):
		return ESCAPE_TARMAC
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+230 or s>length_m-260 or in_landmark_zone(s,side)

func world_outline(outline: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Vector2 in outline: points.append(point*plan_scale)
	return points

func on_land(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	if not land_outlines.any(func(outline: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at,outline)): return false
	return not lake_outlines.any(func(outline: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at,outline))

func tree_allowed(location: Vector3) -> bool:
	if not on_land(location): return false
	# No park trees on the narrow median between the hairpin legs.
	var plan := flat(location)/plan_scale
	if plan.y>1500 and plan.y<1640 and plan.x>96 and plan.x<134: return false
	if in_building(flat(location),4.0): return false
	if open_cells.has(open_cell(flat(location))): return false
	var at := Vector2(location.x,location.z)
	return not casino_outlines.any(func(outline: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at,outline))

const Terraces := preload("res://src/tracks/imola_terraces.gd")
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#c8322b")
# The open-air grandstands of the organiser's ticket map (gpcanada.ca, 2027 edition), as
# [name, from, to (metres past the timing line), lane of the front row (- left, + right), depth].
# The map's pins place each stand to about 30-50 m along the lap; the ground decides the rest:
# 31 starts where the river bank widens after Turn 8, 41A and 47 stop at the lagoon, and 46
# stops short of the Pirelli tower.
const STANDS := [
	["Grandstand16",-358,-289,18,10],
	["Grandstand1",-280,13,18,11],
	["Grandstand12",267,322,-27,16],
	["Grandstand11",329,395,-27,16],
	["Grandstand10",399,483,-21,13],
	["Grandstand32",1132,1222,22,14],
	["Grandstand33",1265,1345,22,14],
	["Grandstand31",2020,2110,-22,14],
	["Grandstand41A",2010,2048,20,8],
	["Grandstand21",2497,2647,-22,15],
	["Grandstand15",2657,2696,-24,15],
	["Grandstand24LanceStroll",2732,2797,-19,15],
	["Grandstand34",2935,2998,20,12],
	["Grandstand46",2965,3055,-20,14],
	["Grandstand47",3003,3038,20,10]
]
# The covered Platine stand, inside the circuit beside the run from the grid to Turn 1, starting
# past the low building 31 m out at 125-140 m.
const PLATINE := [145,222,19,13]
# Ground the ticket map gives to spectators off the seats, as [from, to, side, nearest lane,
# furthest lane]: the general admission areas outside the hairpin approach, outside the start of
# the Casino straight and inside Turns 6-7, and the Platine, Podium and Club de l'Ile hospitality
# behind the Platine stand.
const GENERAL_ADMISSION := [
	[2400,2490,-1,22,45],
	[2830,2960,-1,20,45],
	[1226,1262,1,20,45]
]
const HOSPITALITY := [20,250,1,20,78]

# Keep the seating in discrete banks, clear of the basin and the park channels.
func build_tribunes() -> void:
	var seats := Terraces.crowd_material()
	for stand: Array in STANDS:
		Terraces.bank(self,seats,stand[0],LINE+stand[1],LINE+stand[2],stand[3],stand[4])
	var platine := Tribune.new(STAND_RED)
	platine.build(self,"Platine",LINE+PLATINE[0],LINE+PLATINE[1],PLATINE[2],PLATINE[3],5,Color("#30434b"),2.5)

# The ground from the barrier to the back of every general admission area and the hospitality, in
# OPEN_CELL squares, kept free of trees.
const OPEN_CELL := 6.0
var open_cells := {}
func open_cell(at: Vector2) -> Vector2i:
	return Vector2i((at/OPEN_CELL).floor())

func mark_open_ground() -> void:
	for area: Array in GENERAL_ADMISSION+[HOSPITALITY]:
		var s: float = area[0]
		while s<=area[1]:
			var lane := BARRIER
			while lane<=area[4]+3.0:
				open_cells[open_cell(flat(road(LINE+s,area[2]*lane)))] = true
				lane += 2.0
			# Steps of 2 m along the centreline leave no gap between the cells on the outside of a bend.
			s += 2.0

# trackside.gd puts fans at the braking corners. Here every spectator is in a mapped stand, on a
# general admission area or in the hospitality: the ticket map has no fans at Turn 3 or before
# the last chicane, where those would go.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

# Fans on the general admission grass, clear of the mapped buildings and the water, and two
# groups of hospitality tents behind the Platine stand and the low building beside it.
func build_spectator_ground(dressing: Dressing) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1982
	var dry := func(location: Vector3) -> bool: return on_land(location) and not in_building(flat(location),3.0)
	for area: Array in GENERAL_ADMISSION:
		dressing.hillside_crowd(LINE+area[0],LINE+area[1],area[2],rng,dry,area[4]-BARRIER,2,
			Dressing.SHIRTS,area[3]-BARRIER)
	for s: float in [LINE+125.0,LINE+175.0]:
		var place := dressing.frame(s,HOSPITALITY[2]*65.0)
		if not dressing.allowed(s,HOSPITALITY[2]*65.0,place,Vector2(13,13)) or not dry.call(place.origin): continue
		dressing.claim(place,Vector2(13,13))
		dressing.hospitality(place)

# Concrete walls stand where the tyre walls would on a permanent circuit.
func build_barriers() -> void:
	pass

func build_scenery() -> void:
	build_start_bridge("M O N T R É A L")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	build_water()
	# The narrow sawtooth strip in front of the Olympic boathouse is the
	# hairpin viewing area. Keep the three boathouse sections behind it.
	var buildings := Map.FOOTPRINTS.filter(func(item: Array) -> bool:
		return item[3][0]!=68.2 or item[3][1]!=1537.7)
	build_buildings(buildings,FACADES)
	taken_ground.append_array(building_rects)
	build_basin()
	build_sailboats()
	# Pit garages on the left of the start straight and the main grandstand on the right.
	build_pit_garages(Color("#c8322b"))
	build_tribunes()
	build_wall_of_champions()
	build_landmarks()
	build_biosphere()
	# Belts of the island park's Quebec maples, birches and pines close behind the walls and
	# farther out, so trees stand over the walls' catch fences all round the lap.
	gather_boxes(self)
	mark_open_ground()
	var belts := Dressing.new(self)
	belts.mark_taken()
	build_spectator_ground(belts)
	belts.tree_belts(1980,[Vector2(18.0,30.0),Vector2(45.0,70.0),Vector2(90.0,110.0)],{"broadleaf":0.82,"conifer":0.18},func(location: Vector3) -> bool:
		# Keep the paddock and basin service strip clear of roadside planting.
		var p := flat(location)/plan_scale
		if p.y > -15 and p.y < 410 and p.x > -55 and p.x < 47: return false
		return tree_allowed(location),16.0)
	# Downtown's towers across the river to the north-west, the tallest about 200 m, and the low
	# blocks of the south shore.
	var city := Town.new(self,1967)
	city.skyline(285.0,335.0,300.0,1200.0,36,40.0,200.0)
	city.skyline(70.0,220.0,600.0,1600.0,20,12.0,40.0)
	# Quebec maple, birch and pine parkland across the island.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1978
	tree_mix = {"broadleaf":0.82,"conifer":0.18}
	build_forest(rng,680)

# The St. Lawrence around the islands, and the lakes on them, a little below the level ground.
func build_water() -> void:
	var level := road(LINE).y-WATER_BELOW
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material(Color("#346678")))
	var cell := 40.0
	var origin := Vector2(ground_centre.x,ground_centre.z)-Vector2(ground_size.x,ground_size.z)*0.5
	var bounds: Array[Rect2] = []
	for outline in land_outlines:
		var box := Rect2(outline[0],Vector2.ZERO)
		for point in outline: box = box.expand(point)
		bounds.append(box)
	for row in range(ceili(ground_size.z/cell)):
		for column in range(ceili(ground_size.x/cell)):
			var corner := origin+Vector2(column,row)*cell
			var square := Rect2(corner,Vector2(cell,cell))
			var pieces: Array[PackedVector2Array] = [PackedVector2Array([corner,corner+Vector2(cell,0),corner+Vector2(cell,cell),corner+Vector2(0,cell)])]
			for k in range(land_outlines.size()):
				if not square.intersects(bounds[k]): continue
				# An islet wholly inside one square would come back as a hole; it is left as water.
				if square.encloses(bounds[k]): continue
				var cut: Array[PackedVector2Array] = []
				for piece in pieces: cut.append_array(Geometry2D.clip_polygons(piece,land_outlines[k]))
				pieces = cut
			for piece in pieces: add_water(surface,piece,level)
	for outline in lake_outlines: add_water(surface,outline,level)
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = surface.commit()
	add_child(water)

func add_water(surface: SurfaceTool, outline: PackedVector2Array, level: float) -> void:
	var triangles := Geometry2D.triangulate_polygon(outline)
	for index in triangles:
		surface.set_normal(Vector3.UP)
		surface.add_vertex(Vector3(outline[index].x,level,outline[index].y))

# The Biosphère: a steel-lattice sphere 76 m across and 62 m high on Île Sainte-Hélène, seen
# across the channel from the hairpin.
func build_biosphere() -> void:
	var radius := BIOSPHERE.z*plan_scale
	var centre := plan_point(Vector2(BIOSPHERE.x,BIOSPHERE.y))
	centre.y = forest_floor(centre).y+62.0-radius
	# Open steel triangles instead of a translucent shell. Stagger the rings
	# by half a bay, tapering to a single cap at the pole.
	var lattice := StandardMaterial3D.new()
	lattice.albedo_color = Color("#dce3e6")
	lattice.cull_mode = BaseMaterial3D.CULL_DISABLED
	var steel := SurfaceTool.new()
	steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	steel.set_material(lattice)
	var previous: Array[Vector3] = []
	const BAYS := 16
	for row in 10:
		var latitude := lerpf(-0.75,PI*0.5,row/9.0)
		var ring: Array[Vector3] = []
		for i in BAYS:
			var angle := TAU*(i+row*0.5)/BAYS
			ring.append(Vector3(cos(angle)*cos(latitude),sin(latitude),sin(angle)*cos(latitude))*radius)
		for i in BAYS:
			var j := (i+1)%BAYS
			if row<9: strut(steel,ring[i],ring[j])
			if row>0:
				strut(steel,previous[i],ring[i])
				if row<9: strut(steel,previous[j],ring[i])
		previous = ring
	var dome := MeshInstance3D.new()
	dome.name = "Biosphere"
	dome.mesh = steel.commit()
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.position = centre
	add_child(dome)

static func strut(steel: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var edge := a.cross(b).normalized()*0.32
	for point: Vector3 in [a-edge,a+edge,b+edge,a-edge,b+edge,b-edge]:
		steel.set_normal(point.normalized())
		steel.add_vertex(point)

# The wall on the outside of the exit of the last chicane, which has caught many champions, with
# its painted welcome and batched Quebec blue-and-white backing panel.
func build_wall_of_champions() -> void:
	var s := bends[13].y+12.0
	var outward := across(s)
	var face := road(s,wall_at(s,1)-0.24)+Vector3.UP*0.63
	var toward_road := -outward
	var wall_basis := Basis(Vector3.UP.cross(toward_road),Vector3.UP,toward_road)
	var paint := material(Color.WHITE)
	var flat_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_box(Vector3(16.0,1.05,0.06),Transform3D(wall_basis,face+outward*0.03),paint,flat_shadow,false,Color("#f4f2ec"))
	scenery.add_box(Vector3(16.0,0.14,0.07),Transform3D(wall_basis,face+outward*0.025+Vector3.UP*0.46),paint,flat_shadow,false,Color("#1f4e9c"))
	scenery.add_box(Vector3(16.0,0.14,0.07),Transform3D(wall_basis,face+outward*0.025-Vector3.UP*0.46),paint,flat_shadow,false,Color("#1f4e9c"))
	var label := Label3D.new()
	label.text = "BIENVENUE AU QUÉBEC"
	label.font_size = 64
	label.pixel_size = 0.014
	label.modulate = Color("#1f4e9c")
	label.outline_size = 0
	label.double_sided = false
	label.transform = Transform3D(wall_basis,face)
	add_child(label)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The timber roof projects over the viewing gallery on the circuit side
	# of the mapped paddock. Keep the working garage fronts unobstructed.
	for i in 25:
		var s := -236.0+i*12.0
		var frame := Basis(across(s),Vector3.UP,-direction(s))
		var foot := road(s,-23.0)
		scenery.add_box(Vector3(8,5,12.1),Transform3D(frame,foot+Vector3.UP*8),paint,flat_shadow,false,Color("#30434b"))
		scenery.add_box(Vector3(9,0.45,12.1),Transform3D(frame,foot+Vector3.UP*10.5),paint,flat_shadow,false,Color("#dce1e4"))
		scenery.add_box(Vector3(13,0.65,12.1),Transform3D(frame,foot+Vector3.UP*14.3),paint,flat_shadow,false,Color("#e6e4da"))
		for sign_x: float in [-1,1]:
			var beam := frame*Basis(Vector3.UP,sign_x*0.75)
			scenery.add_box(Vector3(16.5,0.65,0.45),Transform3D(beam,foot+Vector3.UP*13.7),paint,flat_shadow,false,Color("#b77d47"))
		scenery.add_box(Vector3(0.55,3.4,0.55),Transform3D(frame,foot+frame.x*3.65+Vector3.UP*12.2),paint,flat_shadow,false,Color("#595e60"))
		if s < LINE+pit_box_from-6 or s > LINE+pit_from+pit_box_at(10)+6:
			scenery.add_box(Vector3(8,6,12.1),Transform3D(frame,foot+Vector3.UP*2.5),paint,flat_shadow,true,Color("#848d91"))
	# Modern Pit Control / Paddock Tower on the pit-building side near the start line.
	var ts := LINE+85.0
	var tf := forest_floor(road(ts,-28.0))
	if on_land(tf) and clear_of_road(tf,20.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.5,15.5,7.5),Transform3D(tb,tf+Vector3.UP*7.75),paint,shade,true,Color("#dce0e2"))
		scenery.add_box(Vector3(9.8,3.6,9.8),Transform3D(tb,tf+Vector3.UP*16.8),paint,shade,false,Color("#354856"))
		scenery.add_box(Vector3(10.2,0.65,10.2),Transform3D(tb,tf+Vector3.UP*18.9),paint,shade,false,STAND_RED)
		scenery.add_box(Vector3(7.9,0.75,7.9),Transform3D(tb,tf+Vector3.UP*11.2),paint,flat_shadow,false,STAND_RED)
	# Overhead pedestrian / sponsor bridges approaching the Turn 10 hairpin and on the Casino Straight.
	for site: Array in [[bends[9].x-190.0,Color("#2c3c4a"),STAND_RED],[bends[11].y+220.0,Color("#2c3c4a"),Color("#f2f0e6")]]:
		var bs: float = site[0]
		var span_c: Color = site[1]
		var stripe_c: Color = site[2]
		var mid := road(bs)
		var right := across(bs)
		var along := direction(bs)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var deck_y := mid.y+6.8
		var half_span := WALL+2.2
		var ok := true
		for side: float in [-1.0,1.0]:
			if not on_land(mid+right*side*half_span): ok = false
		if not ok: continue
		pavement_profile.spans.append(Vector2(bs,1.3))
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_shadow,false,stripe_c)

# The Olympic Basin beside the back straight: lines of lane buoys down its length, crews out on
# the water, and the finish tower and a boathouse on its far bank.
const BASIN := 0
func build_basin() -> void:
	var basin: PackedVector2Array = lake_outlines[BASIN]
	var level := road(LINE).y-WATER_BELOW
	var look := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var from: float = bends[9].y+300.0
	var to: float = length_m+200.0
	var s := from
	var count := 0
	while s<to:
		var at := fposmod(s,length_m)
		for lane in range(0,7):
			var p := road(at,-(48.0+lane*13.0))
			if not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),basin): continue
			if not inside_by(basin,Vector2(p.x,p.z),6.0): continue
			scenery.add_box(Vector3(0.35,0.3,0.35),Transform3D(Basis.IDENTITY,Vector3(p.x,level+0.12,p.z)),look,flat,false,
				Color("#e8732c") if count%4==0 else Color("#f2f0ea"),true)
		count += 1
		s += 12.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 1976
	for crew in range(5):
		var at := fposmod(lerpf(from+100.0,to-150.0,(crew+0.5)/5.0)+rng.randf_range(-40.0,40.0),length_m)
		var p := road(at,-(54.0+crew*13.0))
		if not inside_by(lake_outlines[BASIN],Vector2(p.x,p.z),10.0): continue
		var ahead := direction(at)
		var turn := Basis.looking_at(Vector3(ahead.x,0,ahead.z).normalized(),Vector3.UP)
		var hull := Vector3(p.x,level+0.2,p.z)
		scenery.add_box(Vector3(0.6,0.35,17.0),Transform3D(turn,hull),look,shade,false,Color("#f4f1e8"),true)
		for seat in range(8):
			var rower := hull+turn.z*(-6.3+seat*1.8)+Vector3.UP*0.45
			scenery.add_box(Vector3(0.45,0.7,0.35),Transform3D(turn,rower),look,shade,false,Color("#c8322b"),true)
			scenery.add_box(Vector3(7.0,0.06,0.12),Transform3D(turn,rower+Vector3.UP*0.05),look,flat,false,Color("#d8d4c8"),true)
	# The far bank: the first land beyond the water, across from the middle of the back straight.
	var middle: float = (bends[11].y+bends[12].x)*0.5
	var crossed := false
	for lane in range(30,400,4):
		var p := road(middle,-float(lane))
		var water := Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),basin)
		if water: crossed = true
		elif crossed:
			var bank := road(middle,-float(lane+16))
			if not on_land(bank) or not clear_of_road(bank,40.0) or in_building(flat(bank),8.0): break
			var foot := forest_floor(bank)
			var ahead := direction(middle)
			var turn := Basis.looking_at(Vector3(ahead.x,0,ahead.z).normalized(),Vector3.UP)
			scenery.add_box(Vector3(6.0,16.0,6.0),Transform3D(turn,foot+Vector3.UP*8.0),look,shade,true,Color("#e8e4da"))
			scenery.add_box(Vector3(7.4,3.2,7.4),Transform3D(turn,foot+Vector3.UP*17.6),look,shade,false,Color("#2f5f9a"))
			var house := road(middle+70.0,-float(lane+18))
			if on_land(house) and clear_of_road(house,40.0) and not in_building(flat(house),8.0):
				var base := forest_floor(house)
				scenery.add_box(Vector3(14.0,7.0,36.0),Transform3D(turn,base+Vector3.UP*3.5),look,shade,true,Color("#b5583d"))
				scenery.add_box(Vector3(15.0,0.6,37.0),Transform3D(turn,base+Vector3.UP*7.3),look,shade,false,Color("#e6e1d4"))
			break

# Whether a point lies at least margin metres inside an outline.
func inside_by(outline: PackedVector2Array, at: Vector2, margin: float) -> bool:
	if not Geometry2D.is_point_in_polygon(at,outline): return false
	for k in range(outline.size()):
		var edge := Geometry2D.get_closest_point_to_segment(at,outline[k],outline[(k+1)%outline.size()])
		if at.distance_to(edge)<margin: return false
	return true

# Sailing boats out on the St. Lawrence, away from the shore and the circuit.
func build_sailboats() -> void:
	var level := road(LINE).y-WATER_BELOW
	var look := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var rng := RandomNumberGenerator.new()
	rng.seed = 1967
	var origin := Vector2(ground_centre.x,ground_centre.z)-Vector2(ground_size.x,ground_size.z)*0.5
	var placed := 0
	var tries := 0
	while placed<36 and tries<4000:
		tries += 1
		var at := origin+Vector2(rng.randf()*ground_size.x,rng.randf()*ground_size.z)
		var spot := Vector3(at.x,level,at.y)
		if on_land(spot) or lake_outlines.any(func(o: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at,o)): continue
		if not clear_of_road(spot,90.0): continue
		var near_shore := false
		for step: Vector2 in [Vector2(25,0),Vector2(-25,0),Vector2(0,25),Vector2(0,-25)]:
			if on_land(spot+Vector3(step.x,0,step.y)): near_shore = true
		if near_shore: continue
		placed += 1
		var turn := Basis(Vector3.UP,rng.randf_range(0,TAU))
		var length := rng.randf_range(6.0,10.0)
		scenery.add_box(Vector3(length*0.3,0.9,length),Transform3D(turn,spot+Vector3.UP*0.2),look,shade,false,
			Color("#f4f2ec") if rng.randf()<0.8 else Color("#2f5f9a"))
		var mast := length*1.25
		scenery.add_box(Vector3(0.15,mast,0.15),Transform3D(turn,spot+turn*Vector3(0,0,-length*0.08)+Vector3.UP*(0.6+mast*0.5)),look,shade,false,Color("#cfd3d4"))
		# The mainsail, a little off the centreline, sheeted out at an angle.
		var sail := turn*Basis(Vector3.UP,rng.randf_range(-0.5,0.5))
		scenery.add_box(Vector3(0.05,mast*0.8,length*0.45),Transform3D(sail,spot+turn*Vector3(0,0,length*0.14)+Vector3.UP*(0.9+mast*0.42)),look,shade,false,
			Color("#fbf8f0") if rng.randf()<0.75 else Color("#e2a04a"),true)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Downtown Montreal across the river to the north-west with Mount Royal behind it, and the low
	# south shore to the south and east.
	return [[280,335,"city",4.0,0.75],[285,325,"hills",2.6,0.6],[60,240,"city",0.6,0.5]]
