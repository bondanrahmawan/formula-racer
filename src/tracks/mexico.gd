extends "res://src/tracks/hill_track.gd"

# Autodromo Hermanos Rodriguez, Mexico City: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/mx-1962.geojson
# The trace starts at the map's first point on the main straight and runs clockwise.
const LAP_METRES := 4304.0
const POINTS := [
	Vector2(0,0), Vector2(0,-361.39), Vector2(-0.88,-478.48), Vector2(-6.79,-601.12),
	Vector2(-7.63,-660.52), Vector2(-7.29,-814.1), Vector2(-4.75,-1082.03), Vector2(-1.37,-1137.66),
	Vector2(0.98,-1147.41), Vector2(4.49,-1152.88), Vector2(10.86,-1156.3), Vector2(16.95,-1157.78),
	Vector2(83.3,-1156.94), Vector2(88.85,-1158.98), Vector2(93.6,-1162.81), Vector2(104.74,-1192.53),
	Vector2(107.81,-1201.11), Vector2(113.94,-1206.3), Vector2(120.22,-1207.17), Vector2(161.51,-1207.29),
	Vector2(199.05,-1203.72), Vector2(236.17,-1195.11), Vector2(270.03,-1184.14), Vector2(491.29,-1092.03),
	Vector2(738.24,-979.03), Vector2(755.05,-971.94), Vector2(764.59,-972), Vector2(772.15,-974.95),
	Vector2(777.27,-980.11), Vector2(797.73,-1026.79), Vector2(801.32,-1031.63), Vector2(807.95,-1033.19),
	Vector2(814.1,-1030.97), Vector2(821.84,-1024.53), Vector2(893.83,-952.35), Vector2(898.58,-944.86),
	Vector2(900.51,-938.25), Vector2(899.27,-931.83), Vector2(891.95,-915.77), Vector2(886.13,-912.43),
	Vector2(873.68,-910.7), Vector2(580.88,-907.63), Vector2(572.14,-905.89), Vector2(564.4,-901),
	Vector2(558.34,-894.55), Vector2(553.37,-885.07), Vector2(532.8,-838.37), Vector2(520.94,-821.06),
	Vector2(512.87,-810.51), Vector2(496.53,-798.82), Vector2(471.91,-785.34), Vector2(457.73,-773.42),
	Vector2(448.37,-760.79), Vector2(442.25,-747.45), Vector2(437.29,-729.81), Vector2(435.48,-594.13),
	Vector2(432.9,-578.74), Vector2(426.35,-568.51), Vector2(421.78,-563.43), Vector2(415.01,-558.79),
	Vector2(363.99,-534.12), Vector2(354.29,-527.17), Vector2(345.69,-517.18), Vector2(335.68,-493.87),
	Vector2(296.36,-388.14), Vector2(288.4,-358.13), Vector2(284.2,-315.61), Vector2(282.17,20.64),
	Vector2(280.58,27.75), Vector2(276.9,31.97), Vector2(270.61,36.01), Vector2(261.89,37.86),
	Vector2(177.96,55.13), Vector2(120.3,70.02), Vector2(113.93,73.44), Vector2(109.87,78.98),
	Vector2(107.72,86.16), Vector2(109.91,94.65), Vector2(119.57,102.73), Vector2(138.82,112.02),
	Vector2(144.93,118.06), Vector2(149.13,125.63), Vector2(149.96,134.83), Vector2(146.68,145.98),
	Vector2(142.65,159.03), Vector2(140.65,171.28), Vector2(142.24,228.02), Vector2(140.44,237.7),
	Vector2(137.41,242.56), Vector2(131.09,247.15), Vector2(124.46,248.7), Vector2(107.87,247.3),
	Vector2(85.5,242.25), Vector2(66.31,234.22), Vector2(42.92,221.8), Vector2(25.9,205.95),
	Vector2(11.29,184.79), Vector2(2.77,164.69), Vector2(-0.59,144.51), Vector2(-1.05,114.5)
]
# Lap distance and altitude in metres: SRTM 30 m elevation sampled every 20 m along the mapped
# trace through OpenTopoData. SRTM measures roofs and stands as well as the ground, and the
# circuit is nearly flat, so the heights are smoothed over about 300 m and kept every 100 m.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,2235.6), Vector2(100,2235.3), Vector2(200,2235.7), Vector2(300,2236.6), Vector2(400,2237.1), Vector2(500,2236.1),
	Vector2(600,2233.5), Vector2(700,2232.3), Vector2(800,2234.5), Vector2(900,2237.1), Vector2(1000,2236.4), Vector2(1100,2235),
	Vector2(1200,2236.9), Vector2(1300,2237.6), Vector2(1401,2237.3), Vector2(1501,2233.7), Vector2(1601,2233.7), Vector2(1701,2233.1),
	Vector2(1801,2233.2), Vector2(1901,2233.1), Vector2(2001,2234.3), Vector2(2101,2234.3), Vector2(2201,2236.7), Vector2(2301,2237.2),
	Vector2(2401,2235.6), Vector2(2501,2230.5), Vector2(2601,2229.9), Vector2(2701,2233.5), Vector2(2801,2236.1), Vector2(2901,2236.6),
	Vector2(3001,2235.4), Vector2(3101,2235.9), Vector2(3201,2234.7), Vector2(3301,2233.5), Vector2(3401,2233.9), Vector2(3501,2235.7),
	Vector2(3601,2236.7), Vector2(3701,2234.7), Vector2(3801,2234.4), Vector2(3901,2236.5), Vector2(4001,2241), Vector2(4101,2240.9),
	Vector2(4202,2238.5), Vector2(4302,2235.8), Vector2(4304,2235.6)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[7,11,"CURVA 1"], [12,14,"CURVA 2"], [16,18,"CURVA 3"], [25,28,"CURVA 4"],
	[29,32,"CURVA 5"], [34,39,"CURVA 6"], [41,62,"LAS ESES"], [67,70,"FORO SOL"],
	[73,82,"ESTADIO"], [86,90,"CURVA 16"], [91,98,"PERALTADA"]
]

func build_layout() -> void:
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -100.0
	pit_to = 240.0
	pit_box_from = 0.0
	# The profile's mean height, about 2235 m, sets the thin air.
	apply_profile(PROFILE,LAP_METRES)
	# The sprint ends after the first three corners.
	sprint_finish = bends[2].y+50

func _init() -> void:
	# Dry highland grass.
	grass_color = Color("#9c9a62")
	verge_color = Color("#a09b6a")

func has_outside_runoff(s: float) -> bool:
	# Runoff on the outside of the braking zones at the end of the long straights.
	for i in [0, 3, 5, 7]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	if s<LINE+300 or s>length_m-200 or in_landmark_zone(s,side): return true
	# The stadium section is open ground inside its stands.
	return s>bends[7].x-40 and s<bends[8].y+40

# Beyond the back straight, the city's tower blocks rise above the park.
func build_landmarks() -> void:
	var straight := bends[6].x-150.0
	var side := -outside_of(bends[6])
	var towers := [[-120.0,110.0,48.0,"#d8cdb8"],[-80.0,150.0,62.0,"#9fb0b5"],[-30.0,125.0,40.0,"#c48a68"],[20.0,165.0,56.0,"#e2ddd2"],[70.0,135.0,44.0,"#8c9aa3"]]
	for spec: Array in towers:
		var tower := landmark_block(Vector3(18,spec[2],18),straight+float(spec[0]),side*float(spec[1]),0.0,Color(spec[3]),24.0)
		if tower==null: continue
		var band := block(Vector3(18.4,3.0,18.4),tower.position+Vector3.UP*(float(spec[2])*0.5-5.0),Color("#3b4a52"))
		band.rotation.y = tower.rotation.y
	landmark_zones.append(Vector3(straight-160.0,straight+110.0,side))

func build_scenery() -> void:
	build_start_bridge("C I U D A D   D E   M E X I C O")
	build_corner_boards(BENDS,[0, 3, 5, 7])
	# Pit garages on the right of the start straight and a grandstand on the left.
	for i in range(14):
		var s := LINE-40+i*13
		var garage := block(Vector3(9,4.5,12.5),road(s,22)+Vector3.UP*2.25,Color("#e4e0d4"))
		garage.rotation.y = atan2(-direction(s).x,-direction(s).z)
		var roof := block(Vector3(10.2,0.4,12.8),garage.position+Vector3.UP*2.4,Color("#1f7a4d"))
		roof.rotation.y = garage.rotation.y
	for row in range(5):
		for section in range(5):
			var s := LINE-50+section*29
			var height := 1.3+row*0.9
			var seats := block(Vector3(2.3,height,27.5),road(s,-18-row*2.3)+Vector3.UP*height/2,Color("#a8a496"))
			seats.rotation.y = atan2(-direction(s).x,-direction(s).z)
	crowd_spots.append(road(LINE+20,-26)+Vector3.UP*3.0)
	# The Foro Sol stadium: tall stands close around both sides of the stadium bends.
	var palette := [Color("#c8402f"),Color("#e3dccb"),Color("#2f7a52")]
	for s in range(int(bends[7].x),int(bends[8].y),22):
		for side in [-1.0,1.0]:
			for row in range(6):
				var height := 1.4+row*1.1
				var at := road(s,side*(17+row*2.3))
				if not clear_of_road(at,HALF_WIDTH+5.0): continue
				var seats := block(Vector3(2.3,height,20.0),forest_floor(at)+Vector3.UP*height/2,palette[(int(s/22.0)+row)%3])
				seats.rotation.y = atan2(-direction(s).x,-direction(s).z)
	var stadium := (bends[7].y+bends[8].x)*0.5
	crowd_spots.append(road(stadium,-26)+Vector3.UP*4.0)
	crowd_spots.append(road(stadium,26)+Vector3.UP*4.0)
	build_landmarks()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1962
	build_forest(rng,420)
