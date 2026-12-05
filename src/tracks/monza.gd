extends "res://src/tracks/hill_track.gd"

# Projected longitude/latitude in metres, rotated to put the pit straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/it-1922.geojson
const LAP_METRES := 5793.0
const POINTS := [
	Vector2(0,0), Vector2(0,-430.19), Vector2(1.27,-610.65), Vector2(2.43,-618.11),
	Vector2(7.19,-622.75), Vector2(13.47,-624.29), Vector2(21.39,-623.96), Vector2(28.81,-624.04),
	Vector2(35.59,-625.17), Vector2(39.93,-629.22), Vector2(43.13,-634.74), Vector2(43.67,-639.47),
	Vector2(43.23,-644.67), Vector2(9.15,-740.14), Vector2(3.24,-766.41), Vector2(-0.2,-790.32),
	Vector2(-0.57,-816.61), Vector2(-1.8,-944.77), Vector2(0.15,-965.9), Vector2(3.08,-985.67),
	Vector2(8.21,-1007.08), Vector2(15.45,-1030.33), Vector2(24.13,-1053.16), Vector2(37.63,-1079.07),
	Vector2(51.96,-1100.7), Vector2(71.65,-1125.58), Vector2(93.34,-1147.95), Vector2(117.89,-1168.89),
	Vector2(144.52,-1187.44), Vector2(174.83,-1205.86), Vector2(205.63,-1219.53), Vector2(239.7,-1232.35),
	Vector2(278.6,-1242.58), Vector2(318.71,-1249.68), Vector2(475.04,-1276.61), Vector2(666.92,-1304.55),
	Vector2(678.32,-1306.53), Vector2(684.02,-1310.25), Vector2(688.62,-1315.88), Vector2(693.07,-1338.9),
	Vector2(695.33,-1345.34), Vector2(699.55,-1349.94), Vector2(707.17,-1353.15), Vector2(732.91,-1360.14),
	Vector2(760.85,-1368.77), Vector2(800.16,-1385.28), Vector2(975.45,-1461.22), Vector2(990.73,-1466.2),
	Vector2(1005.47,-1467.46), Vector2(1019.89,-1466.01), Vector2(1030.33,-1462.77), Vector2(1040.51,-1457.84),
	Vector2(1050.21,-1452.31), Vector2(1062.75,-1440.78), Vector2(1070.03,-1431.47), Vector2(1075.64,-1419.79),
	Vector2(1079.12,-1406.48), Vector2(1094.16,-1321.54), Vector2(1121.36,-1176.64), Vector2(1122,-1163.53),
	Vector2(1120.39,-1154.92), Vector2(1117.37,-1147.3), Vector2(1111.84,-1141.58), Vector2(1101.45,-1133.34),
	Vector2(988.87,-1059.61), Vector2(897.48,-997.73), Vector2(840.55,-959.76), Vector2(813.04,-940.57),
	Vector2(782.41,-914.88), Vector2(760.5,-895.05), Vector2(741.83,-875.62), Vector2(644.75,-776.89),
	Vector2(576.17,-703.24), Vector2(430.8,-552.1), Vector2(343.31,-461), Vector2(331.55,-446.83),
	Vector2(327.21,-438.1), Vector2(326.99,-429.72), Vector2(327.84,-419.75), Vector2(332.96,-398.1),
	Vector2(334.91,-386.22), Vector2(336.38,-368.95), Vector2(335.79,-359.42), Vector2(333.08,-347.14),
	Vector2(328.77,-332.61), Vector2(320.83,-317.66), Vector2(309.66,-301.98), Vector2(296.48,-288.81),
	Vector2(285.75,-278.98), Vector2(280.37,-271.6), Vector2(276.58,-261.91), Vector2(273.86,-244.28),
	Vector2(270.96,-164.62), Vector2(268.03,-79.72), Vector2(254.19,680.57), Vector2(253.25,707.97),
	Vector2(251.14,720.87), Vector2(245.81,734.37), Vector2(237.94,745.64), Vector2(228.65,755.91),
	Vector2(215.25,766.42), Vector2(200.14,773.51), Vector2(182.5,778.24), Vector2(167.2,778.43),
	Vector2(152.74,776.54), Vector2(135.67,771.64), Vector2(118.99,765.7), Vector2(106.34,758.41),
	Vector2(91.13,748.66), Vector2(73.6,732.76), Vector2(61.25,718.08), Vector2(50.21,702.18),
	Vector2(40.22,683.07), Vector2(30.59,661.8), Vector2(22.71,639.84), Vector2(18.27,620.81),
	Vector2(12.6,591.84), Vector2(9.64,562.65), Vector2(6.82,535.01), Vector2(0.75,480.32),
	Vector2(-4.27,432.34), Vector2(-7.78,380.1), Vector2(-7.63,311.27), Vector2(-3.55,93.21)
]
# Lap distance and altitude in metres: EU-DEM 25 m elevation sampled every 20 m along the mapped
# trace through OpenTopoData. The circuit runs through a wooded park and EU-DEM partly measures the
# tree canopy, so the heights are smoothed over about 300 m and kept every 100 m. The road climbs
# about 10 m from the line to the Lesmos and Serraglio and falls about 15 m from there to the
# Alboreto curve.
# https://www.opentopodata.org/datasets/eudem/
const PROFILE := [
	Vector2(0,187.7), Vector2(101,188.1), Vector2(201,188.5), Vector2(302,189.1),
	Vector2(402,189.0), Vector2(503,189.4), Vector2(603,190.3), Vector2(704,191.9),
	Vector2(805,193.7), Vector2(905,195.3), Vector2(1006,196.3), Vector2(1106,195.6),
	Vector2(1207,195.4), Vector2(1307,195.3), Vector2(1408,196.0), Vector2(1509,196.3),
	Vector2(1609,197.0), Vector2(1710,197.6), Vector2(1810,197.0), Vector2(1911,196.0),
	Vector2(2011,195.9), Vector2(2112,197.1), Vector2(2213,197.7), Vector2(2313,196.0),
	Vector2(2414,193.8), Vector2(2514,193.9), Vector2(2615,196.3), Vector2(2715,198.2),
	Vector2(2816,198.7), Vector2(2917,198.5), Vector2(3017,198.4), Vector2(3118,197.7),
	Vector2(3218,197.1), Vector2(3319,197.0), Vector2(3419,196.5), Vector2(3520,195.5),
	Vector2(3621,194.0), Vector2(3721,192.8), Vector2(3822,192.1), Vector2(3922,190.4),
	Vector2(4023,188.3), Vector2(4123,185.8), Vector2(4224,184.3), Vector2(4325,184.3),
	Vector2(4425,185.1), Vector2(4526,185.1), Vector2(4626,183.9), Vector2(4727,182.6),
	Vector2(4828,182.7), Vector2(4928,182.7), Vector2(5029,182.4), Vector2(5129,182.3),
	Vector2(5230,182.9), Vector2(5330,184.2), Vector2(5431,185.1), Vector2(5532,186.0),
	Vector2(5632,186.7), Vector2(5733,187.6), Vector2(5793,187.7)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,12,"RETTIFILO"], [17,33,"CURVA GRANDE"], [35,42,"ROGGIA"],
	[46,56,"LESMO 1"], [58,63,"LESMO 2"], [68,72,"SERRAGLIO"],
	[75,91,"ASCARI"], [95,117,"ALBORETO"]
]
func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.086,-0.996)
	land_tint = Color("#4e5e45")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 26.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -260.0
	pit_to = 240.0
	pit_box_from = -100.0
	# The profile's mean height, about 191 m, sets the air density.
	apply_profile(PROFILE,LAP_METRES)

func _init() -> void:
	# Mown parkland on level ground.
	grass_color = Color("#939b66")
	verge_color = Color("#8f9862")
	level_ground = true

func has_outside_runoff(s: float) -> bool:
	# Left-side runoff at the first chicane, the Lesmos and the last right-hander.
	for i in [0,3,4,7]:
		if s>=bends[i].x-10 and s<bends[i].y+12: return true
	return false

func tree_excluded(s: float,_side: float) -> bool:
	return s<LINE+245 or s>length_m-310

func build_scenery() -> void:
	build_start_bridge("M O N Z A")
	build_corner_boards(BENDS,[0,2,3,4,6,7])
	# The pit buildings and main stand flank the start/finish straight.
	build_pit_garages(Color("#a94c42"))
	for section in range(5):
		grandstand(LINE-68+section*29,-18,27.5,5,Color("#b4483b"),true)
	crowd_spots.append(road(LINE-10,-26)+Vector3.UP*3.0)
	# A tall timing pylon gives the first chicane a silhouette on the long approach.
	var pylon := landmark_block(Vector3(3.4,12,1.8),bends[0].x+8,-26,0,Color("#263c35"))
	if pylon!=null:
		for row in range(4):
			var band := block(Vector3(3.5,0.35,1.9),pylon.position+Vector3.UP*(2.0+row),Color("#ead8a3"))
			band.rotation.y = pylon.rotation.y
	var rng := RandomNumberGenerator.new()
	rng.seed = 1922
	tree_mix = {"broadleaf":0.6,"conifer":0.2,"poplar":0.2}
	build_forest(rng,720)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Alps far to the north on a clear day, Milan's low skyline to the south-west and the park's
	# tree line all round.
	return [[300,60,"snow",2.2,0.05],[150,260,"city",0.7,0.35],[0,360,"hills",0.4,0.55]]
