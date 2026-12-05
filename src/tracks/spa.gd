extends "res://src/tracks/hill_track.gd"

# Metres in the local plane, oriented along the start straight.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/be-1925.geojson
const POINTS := [
	Vector2(0,0), Vector2(0,-228.26), Vector2(3.38,-236.57), Vector2(11.67,-240.91),
	Vector2(22.59,-238.88), Vector2(31.14,-230.26), Vector2(54.21,-195.39), Vector2(111.27,-112.61),
	Vector2(135.78,-67.69), Vector2(158.46,-16.01), Vector2(176.85,33.73), Vector2(187.38,80.23),
	Vector2(235.14,345.47), Vector2(239.98,361.56), Vector2(251.66,383.24), Vector2(272.08,422.74),
	Vector2(278.22,444.96), Vector2(279.27,470.93), Vector2(277.01,492.69), Vector2(270.96,515.09),
	Vector2(254.71,553.56), Vector2(249.94,567.73), Vector2(247.56,582), Vector2(247.09,602.22),
	Vector2(253.36,763.49), Vector2(257.45,866), Vector2(254.41,901.66), Vector2(250.79,927.38),
	Vector2(241.34,966.67), Vector2(182.17,1207.51), Vector2(93.22,1573.72), Vector2(71.05,1661.3),
	Vector2(65.13,1674.18), Vector2(55.13,1686.51), Vector2(41.63,1693.25), Vector2(25.8,1696.34),
	Vector2(8.18,1695.85), Vector2(-4.23,1698.99), Vector2(-14.9,1704.91), Vector2(-27.12,1716.1),
	Vector2(-34.17,1730.12), Vector2(-62.6,1821.93), Vector2(-71.04,1835.8), Vector2(-81.22,1846.87),
	Vector2(-99.13,1855.3), Vector2(-116.29,1858.15), Vector2(-405.81,1882.44), Vector2(-422.06,1880.42),
	Vector2(-435.38,1873.3), Vector2(-446.9,1861.32), Vector2(-453.52,1846.64), Vector2(-454.78,1830.29),
	Vector2(-451.24,1816.56), Vector2(-444.68,1803.41), Vector2(-433.89,1793.85), Vector2(-419.61,1785.76),
	Vector2(-404.12,1783.24), Vector2(-281.4,1779.28), Vector2(-265.82,1774.89), Vector2(-254.66,1767.96),
	Vector2(-245.7,1757.47), Vector2(-238.46,1742.28), Vector2(-212.93,1610.76), Vector2(-198.81,1559.17),
	Vector2(-145.91,1405.29), Vector2(-113.43,1318.23), Vector2(-108.53,1302.98), Vector2(-106.76,1284.65),
	Vector2(-108.7,1267.78), Vector2(-114.51,1247.55), Vector2(-123.61,1229.65), Vector2(-135.96,1214.12),
	Vector2(-151.2,1201.8), Vector2(-203.35,1167.04), Vector2(-225.4,1157.48), Vector2(-247.44,1152.02),
	Vector2(-271.39,1149.18), Vector2(-293.1,1150.7), Vector2(-320.92,1157.04), Vector2(-342.16,1167.16),
	Vector2(-368.71,1183.97), Vector2(-493.56,1282.77), Vector2(-604.82,1370.54), Vector2(-624.82,1382.64),
	Vector2(-643.47,1388.22), Vector2(-664.65,1388.12), Vector2(-683.3,1383.45), Vector2(-698.46,1375.4),
	Vector2(-711.59,1363.66), Vector2(-720.95,1350.48), Vector2(-734.26,1324.66), Vector2(-744.73,1310.85),
	Vector2(-759.91,1298.56), Vector2(-777.69,1290.8), Vector2(-795.82,1286.94), Vector2(-814.17,1288.6),
	Vector2(-828.51,1294.21), Vector2(-846.78,1302.44), Vector2(-1006.4,1386.06), Vector2(-1019.19,1388.98),
	Vector2(-1032.55,1388.62), Vector2(-1046.46,1384.24), Vector2(-1059.8,1375.44), Vector2(-1068.64,1363.07),
	Vector2(-1101.77,1289.13), Vector2(-1121.19,1245.47), Vector2(-1123.31,1229.78), Vector2(-1124.48,1211.56),
	Vector2(-1122.29,1195.91), Vector2(-1117.3,1178.79), Vector2(-1109.19,1162.94), Vector2(-1096.01,1145.77),
	Vector2(-1081.05,1133.21), Vector2(-1061.7,1117.14), Vector2(-1032.65,1092.68), Vector2(-992.97,1068.92),
	Vector2(-953.98,1050.79), Vector2(-900.2,1032.81), Vector2(-815.08,1010.89), Vector2(-768.73,1004.28),
	Vector2(-732.3,1004.02), Vector2(-549.82,1011.39), Vector2(-522.16,1010.33), Vector2(-494.23,1006.35),
	Vector2(-466.78,999.8), Vector2(-441.08,990.32), Vector2(-415.93,979.37), Vector2(-376.98,955.32),
	Vector2(-342.38,930.45), Vector2(-262.91,872.76), Vector2(-247.09,859.41), Vector2(-233.01,843.4),
	Vector2(-219.29,821.03), Vector2(-211.2,798.51), Vector2(-201.43,733.41), Vector2(-190.4,661.85),
	Vector2(-175.77,573.01), Vector2(-167.14,541.84), Vector2(-155.14,505.8), Vector2(-141.96,473.53),
	Vector2(-129.95,446.59), Vector2(-70.48,324.28), Vector2(-64.58,317.41), Vector2(-56.69,314.63),
	Vector2(-48.39,316.96), Vector2(-37.07,325.88), Vector2(-24.28,333.21), Vector2(-14.5,336.38),
	Vector2(-5.07,333.33), Vector2(0.55,326.95), Vector2(2.4,315.32), Vector2(-0.44,216.48)
]
const BENDS := [
	[1,6,"LA SOURCE"], [12,15,"EAU ROUGE"], [15,23,"RAIDILLON"],
	[31,40,"LES COMBES"], [41,45,"MALMEDY"], [46,56,"BRUXELLES"],
	[57,61,"NO NAME"], [65,80,"POUHON"], [82,97,"FAGNES"],
	[98,103,"STAVELOT"], [105,113,"PAUL FRÈRE"],
	[129,134,"BLANCHIMONT"], [141,150,"BUS STOP"]
]
const LAP_METRES := 7004.0
# Lap distance and altitude in metres, from the operator's access map, page 3.
# https://www.spa-francorchamps.be/sites/default/files/pdf/en/SF_access-organiser.pdf
const PROFILE := [
	Vector2(0,418), Vector2(220,424), Vector2(310,419), Vector2(690,403),
	Vector2(890,391), Vector2(1130,415), Vector2(1490,446), Vector2(2200,463),
	Vector2(2470,470), Vector2(2870,455), Vector2(3110,438), Vector2(3600,402),
	Vector2(4280,377), Vector2(4740,375), Vector2(5100,373), Vector2(5700,388),
	Vector2(6000,398), Vector2(6540,408), Vector2(7004,418)
]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.498,-0.867)
	land_tint = Color("#3e5a3c")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 18.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 5
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -270.0
	pit_to = 170.0
	pit_box_from = -100.0
	sprint_finish = bends[2].y+75
	apply_profile(PROFILE,LAP_METRES)

func has_outside_runoff(s: float) -> bool:
	for i in [0,3,5,12]:
		if s>=bends[i].x-15 and s<=bends[i].y+8: return true
	return false

func tree_excluded(s: float,_side: float) -> bool:
	return s<LINE+300 or s>length_m-220 or (s>bends[1].x-90 and s<bends[2].y+55)

func build_scenery() -> void:
	build_start_bridge("S P A   /   F R A N C O R C H A M P S")
	build_corner_boards(BENDS,[0,3,5,7,8,12])
	var chalet := landmark_block(Vector3(9,4,14),bends[1].x+18,-32,0,Color("#e2d4b6"))
	if chalet!=null:
		for side: float in [-1.0,1.0]:
			var roof := block(Vector3(5.6,0.5,15),chalet.to_global(Vector3(side*2.4,3.0,0)),Color("#983c39"))
			roof.basis = chalet.basis*Basis(Vector3.BACK,-side*0.40)
	sign_at(bends[2].y+160,14,"KEMMEL",7,1.55)
	build_pit_garages(Color("#823f33"))
	for section in range(5):
		grandstand(bends[2].y-76+section*16,-22,15,4,Color("#436985"),true)
	crowd_spots.append(road(bends[2].y-44,-29)+Vector3.UP*3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1925
	tree_mix = {"conifer":0.65,"broadleaf":0.35}
	build_forest(rng,1150)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The wooded hills of the Ardennes on every side.
	return [[0,360,"hills",3.2,0.7]]
