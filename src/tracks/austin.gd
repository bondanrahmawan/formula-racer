extends "res://src/tracks/hill_track.gd"

# Circuit of the Americas, Austin: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/us-2012.geojson
# The trace runs anticlockwise. Its first point is moved 17 m up the straight onto the start line,
# which lies 323 m beyond the timing line (the race is 323 m short of 56 laps), located from
# Formula 1 timing position data.
const LAP_METRES := 5513.0
const POINTS := [
	Vector2(0,0), Vector2(0,-194.14), Vector2(-3.46,-249.67), Vector2(-9.02,-290.37),
	Vector2(-12.31,-304.48), Vector2(-14.27,-309.43), Vector2(-18.59,-313.25), Vector2(-24.2,-315.29),
	Vector2(-30.44,-314.74), Vector2(-35.26,-313.11), Vector2(-39.42,-309.06), Vector2(-97.75,-216.69),
	Vector2(-125.1,-174.47), Vector2(-134.84,-163.14), Vector2(-144.31,-154.86), Vector2(-156.15,-146.16),
	Vector2(-168.58,-139.82), Vector2(-185.23,-133.06), Vector2(-201.69,-130.15), Vector2(-217.28,-128.66),
	Vector2(-235.41,-129.46), Vector2(-250.95,-133.8), Vector2(-270.59,-140.77), Vector2(-377.22,-178.75),
	Vector2(-421.04,-194.12), Vector2(-432.84,-195.54), Vector2(-445.28,-195.09), Vector2(-455.7,-194.78),
	Vector2(-467.98,-191.64), Vector2(-478.18,-188.55), Vector2(-507.11,-178.64), Vector2(-518.76,-178.09),
	Vector2(-532.7,-177.92), Vector2(-545.51,-182.22), Vector2(-554.94,-186.39), Vector2(-576.05,-198.59),
	Vector2(-594.03,-206.88), Vector2(-606.56,-209.93), Vector2(-616.6,-210.04), Vector2(-628.4,-207.89),
	Vector2(-639.6,-201.79), Vector2(-658.54,-191.12), Vector2(-670.32,-183.95), Vector2(-684.24,-177.15),
	Vector2(-695.73,-173.9), Vector2(-707.52,-171.75), Vector2(-720.31,-171.03), Vector2(-732.68,-171.38),
	Vector2(-748.28,-174.19), Vector2(-764.62,-178.63), Vector2(-780.37,-185.01), Vector2(-795.57,-193.19),
	Vector2(-806.66,-201.93), Vector2(-814.08,-210.53), Vector2(-819.43,-217.95), Vector2(-825.36,-232.17),
	Vector2(-850.22,-333.11), Vector2(-853.05,-342.54), Vector2(-859.04,-350.06), Vector2(-866.09,-353.91),
	Vector2(-886.88,-361.44), Vector2(-914.58,-367.65), Vector2(-937.23,-370.01), Vector2(-963.96,-369.12),
	Vector2(-982.44,-369.64), Vector2(-995.82,-372.87), Vector2(-1007.34,-378.94), Vector2(-1014.68,-384.76),
	Vector2(-1022.84,-394.99), Vector2(-1028.76,-409.2), Vector2(-1030.97,-421.96), Vector2(-1029.62,-434.72),
	Vector2(-1027.93,-442.58), Vector2(-1024.93,-451.49), Vector2(-1020.85,-460.65), Vector2(-1019.37,-470.56),
	Vector2(-1021.91,-478.74), Vector2(-1026.82,-484.91), Vector2(-1162.4,-594.51), Vector2(-1172.04,-600.72),
	Vector2(-1179.17,-603.77), Vector2(-1186.08,-604.78), Vector2(-1342.79,-607.27), Vector2(-1480.26,-609.73),
	Vector2(-1534.74,-609.22), Vector2(-1562.96,-604.31), Vector2(-1568.58,-601.18), Vector2(-1572.08,-596.3),
	Vector2(-1572,-591.2), Vector2(-1571.69,-584.93), Vector2(-1569.37,-579.52), Vector2(-1565.13,-574.91),
	Vector2(-1558.14,-569.53), Vector2(-1399.05,-463.43), Vector2(-1292.1,-386.35), Vector2(-1178.21,-298.07),
	Vector2(-1047.65,-188.15), Vector2(-968.81,-117.07), Vector2(-897.41,-50.15), Vector2(-695.07,153.2),
	Vector2(-670.71,174.48), Vector2(-666.19,176.05), Vector2(-661.02,174.14), Vector2(-658.08,171.06),
	Vector2(-656.08,164.3), Vector2(-651.42,136.6), Vector2(-622.15,30.25), Vector2(-603.8,-20.77),
	Vector2(-599.58,-26.35), Vector2(-590.76,-31.16), Vector2(-582.85,-32.3), Vector2(-574.15,-29.77),
	Vector2(-569.04,-25.85), Vector2(-560.39,-17.5), Vector2(-530.72,26.49), Vector2(-529.49,32.15),
	Vector2(-529.97,38.32), Vector2(-531.24,45.11), Vector2(-534.46,52.84), Vector2(-550.7,79.56),
	Vector2(-556.87,90.38), Vector2(-560.43,102.69), Vector2(-566.61,152.01), Vector2(-566.74,158.63),
	Vector2(-564.93,165.18), Vector2(-561.82,170.69), Vector2(-542.97,199.33), Vector2(-538.37,204.39),
	Vector2(-533.76,205.89), Vector2(-527.65,206.06), Vector2(-521.62,203.46), Vector2(-517.32,197.08),
	Vector2(-469.49,74.59), Vector2(-446.85,22.36), Vector2(-437.59,12.03), Vector2(-426.63,4.02),
	Vector2(-416.64,-1.11), Vector2(-406.23,-5.72), Vector2(-385.62,-12.68), Vector2(-361.55,-18.7),
	Vector2(-350.34,-18.91), Vector2(-336.75,-15.23), Vector2(-323.64,-8.96), Vector2(-270.74,17.99),
	Vector2(-261.88,24.82), Vector2(-254.73,32.9), Vector2(-243.54,49.43), Vector2(-233.87,65.84),
	Vector2(-227.07,83.65), Vector2(-220.83,104.14), Vector2(-217.98,124.49), Vector2(-217.5,139.36),
	Vector2(-223.13,154.06), Vector2(-252.55,256.83), Vector2(-269.96,332.57), Vector2(-270.93,341.34),
	Vector2(-268.84,349.14), Vector2(-264.35,357.98), Vector2(-258.67,364.4), Vector2(-248.71,371.71),
	Vector2(-236.19,379.93), Vector2(-225.1,386.34), Vector2(-32.03,487.99), Vector2(-18.87,492.01),
	Vector2(-10.31,490.97), Vector2(-2.7,487.85), Vector2(0.38,482.44), Vector2(1.65,475.65),
	Vector2(2.2,467.96), Vector2(2.92,333.46)
]
# Lap distance and altitude in metres, from the start line: USGS 3DEP heights (the 10 m national
# dataset, which matches the 1 m lidar flown here in 2017 to within 0.1 m at six checked points),
# sampled every 20 m along the mapped trace through OpenTopoData, smoothed over about 60 m and kept
# every 40 m. The road climbs about 26 m from the line to Turn 1.
# https://www.opentopodata.org/datasets/ned/
const PROFILE := [
	Vector2(0,155.2), Vector2(40,156.4), Vector2(80,158.4), Vector2(120,161.1), Vector2(160,164.7), Vector2(200,169.1),
	Vector2(240,174.1), Vector2(280,178.8), Vector2(320,181.6), Vector2(360,180.9), Vector2(400,177.4), Vector2(439,172.8),
	Vector2(479,169.0), Vector2(519,166.1), Vector2(559,164.0), Vector2(599,162.9), Vector2(639,162.6), Vector2(679,163.2),
	Vector2(719,164.3), Vector2(759,165.0), Vector2(799,165.1), Vector2(839,164.9), Vector2(879,164.3), Vector2(919,163.6),
	Vector2(959,163.0), Vector2(999,162.8), Vector2(1039,162.9), Vector2(1079,162.6), Vector2(1119,162.3), Vector2(1159,162.3),
	Vector2(1199,162.8), Vector2(1239,163.6), Vector2(1278,164.5), Vector2(1318,165.1), Vector2(1358,165.1), Vector2(1398,164.6),
	Vector2(1438,164.5), Vector2(1478,165.5), Vector2(1518,167.5), Vector2(1558,169.6), Vector2(1598,171.7), Vector2(1638,173.7),
	Vector2(1678,175.3), Vector2(1718,176.0), Vector2(1758,175.8), Vector2(1798,174.9), Vector2(1838,173.0), Vector2(1878,170.4),
	Vector2(1918,167.8), Vector2(1958,165.7), Vector2(1998,164.2), Vector2(2038,163.3), Vector2(2077,163.0), Vector2(2117,163.2),
	Vector2(2157,164.1), Vector2(2197,165.5), Vector2(2237,166.6), Vector2(2277,166.4), Vector2(2317,164.5), Vector2(2357,162.1),
	Vector2(2397,160.2), Vector2(2437,159.1), Vector2(2477,158.7), Vector2(2517,159.0), Vector2(2557,160.0), Vector2(2597,161.2),
	Vector2(2637,162.1), Vector2(2677,162.7), Vector2(2717,163.0), Vector2(2757,162.9), Vector2(2797,162.5), Vector2(2837,161.8),
	Vector2(2877,160.9), Vector2(2916,160.3), Vector2(2956,160.0), Vector2(2996,160.0), Vector2(3036,160.1), Vector2(3076,160.3),
	Vector2(3116,160.4), Vector2(3156,160.6), Vector2(3196,160.6), Vector2(3236,160.5), Vector2(3276,160.3), Vector2(3316,160.0),
	Vector2(3356,159.4), Vector2(3396,158.8), Vector2(3436,158.3), Vector2(3476,157.8), Vector2(3516,157.5), Vector2(3556,158.0),
	Vector2(3596,158.9), Vector2(3636,159.9), Vector2(3676,160.6), Vector2(3716,160.8), Vector2(3755,160.3), Vector2(3795,159.6),
	Vector2(3835,159.0), Vector2(3875,158.6), Vector2(3915,158.6), Vector2(3955,158.8), Vector2(3995,158.9), Vector2(4035,159.1),
	Vector2(4075,159.3), Vector2(4115,159.7), Vector2(4155,160.3), Vector2(4195,160.9), Vector2(4235,161.5), Vector2(4275,162.1),
	Vector2(4315,162.6), Vector2(4355,162.6), Vector2(4395,162.2), Vector2(4435,161.2), Vector2(4475,159.8), Vector2(4515,158.1),
	Vector2(4554,156.8), Vector2(4594,156.1), Vector2(4634,155.8), Vector2(4674,156.0), Vector2(4714,155.8), Vector2(4754,154.7),
	Vector2(4794,153.0), Vector2(4834,151.8), Vector2(4874,151.2), Vector2(4914,151.3), Vector2(4954,152.0), Vector2(4994,153.2),
	Vector2(5034,154.3), Vector2(5074,154.8), Vector2(5114,154.8), Vector2(5154,154.9), Vector2(5194,154.9), Vector2(5234,154.9),
	Vector2(5274,154.9), Vector2(5314,154.9), Vector2(5354,154.9), Vector2(5393,154.9), Vector2(5433,154.8), Vector2(5473,154.9),
	Vector2(5513,155.2)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data.
const BENDS := [
	[4,10,"TURN 1"], [12,21,"TURN 2"], [24,29,"TURN 3"], [30,34,"TURN 4"],
	[35,40,"TURN 5"], [42,55,"TURN 6"], [56,62,"TURN 7"], [63,73,"TURN 8"],
	[74,77,"TURN 9"], [78,81,"TURN 10"], [84,92,"TURN 11"], [99,104,"TURN 12"],
	[107,111,"TURN 13"], [113,118,"TURN 14"], [126,131,"TURN 15"], [133,136,"TURN 16"],
	[137,142,"TURN 17"], [143,151,"TURN 18"], [154,159,"TURN 19"], [162,168,"TURN 20"]
]
const BRAKING := [0, 10, 11, 14, 19]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.78,0.626)
	land_tint = Color("#7d8455")
	city_tint = Color("#8a8f96")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 28.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -280.0
	pit_to = 190.0
	pit_box_from = -120.0
	# The pit lane runs on the left of the start straight, inside the lap.
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
	# The sprint ends after the esses, beyond Turn 6.
	sprint_finish = bends[5].y+50

func _init() -> void:
	# Dry Texas grass.
	grass_color = Color("#8f9560")
	verge_color = Color("#959a63")
	# Wide asphalt run-off outside the heavy braking zones.
	runoff_paved = true

func has_outside_runoff(s: float) -> bool:
	for i in [0, 10, 11, 14, 18, 19]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# The observation tower stands in the infield beside Turns 16 to 18: a slim core, a deck near
# the top and a red canopy of steel tubes falling from its crown to the ground.
func build_tower() -> void:
	var middle := (bends[16].x+bends[16].y)*0.5
	var inside := -outside_of(bends[16])
	for lane: float in [90.0,120.0,150.0,70.0]:
		var core := landmark_block(Vector3(6,77,6),middle,inside*lane,0.0,Color("#c9ccca"),40.0)
		if core==null: continue
		var crown := core.position+Vector3.UP*38.5
		var deck := block(Vector3(15,4.5,15),crown-Vector3.UP*4.0,Color("#eef0ee"))
		deck.rotation.y = core.rotation.y
		var red := Color("#c8321f")
		for k in range(14):
			var angle := TAU*k/14.0
			var foot := core.position+Vector3(cos(angle)*24.0,-38.5,sin(angle)*24.0)
			var length := crown.distance_to(foot)
			var tube := block(Vector3(0.7,0.7,length),(crown+foot)*0.5,red)
			tube.look_at(foot)
		landmark_zones.append(Vector3(middle-120.0,middle+120.0,inside))
		return

func build_scenery() -> void:
	build_start_bridge("A U S T I N")
	build_corner_boards(BENDS,BRAKING)
	# Pit garages on the left of the start straight and a grandstand on the right.
	build_pit_garages(Color("#2c4f8f"))
	for section in range(5):
		grandstand(LINE-90+section*29,18,27.5,6,Color("#a33b32"),true)
	crowd_spots.append(road(LINE-15,26)+Vector3.UP*3.0)
	# Stands on the hill outside Turn 1 and around the stadium section.
	for bend_index in [0, 11, 14]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		var outside := outside_of(corner)
		grandstand(middle,outside*32,32,6,Color("#2c4f8f"))
		crowd_spots.append(road(middle,outside*36)+Vector3.UP*3.0)
	build_tower()
	# Scattered live oak and cedar on the prairie.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2012
	tree_mix = {"broadleaf":0.75,"conifer":0.15,"poplar":0.1}
	build_forest(rng,180)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Austin's skyline far to the north-west, low prairie hills elsewhere.
	return [[285,325,"city",0.8,0.3],[325,285,"hills",0.4,0.6]]
