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
	setup_wing = 2
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -260.0
	pit_to = 180.0
	pit_box_from = -110.0
	# The profile's mean height, about 705 m, thins the air.
	apply_profile(PROFILE,LAP_METRES)
	# The sprint ends over the top of the hill, after Turn 3.
	sprint_finish = bends[2].y+50

func _init() -> void:
	# The circuit climbs a Styrian hillside: rolling meadow that rises with the road to Turn 3 and
	# on into wooded slopes above it, rather than a plain far below.
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 50.0
	upland_rise = 26.0
	upland_reach = Vector2(55.0,240.0)
	upland_grade = 0.32
	upland_seed = 1969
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
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side) or in_farm_meadow(s,side)

func tree_allowed(location: Vector3) -> bool:
	return not Dressing.in_crowd(crowd_ground,Vector2(location.x,location.z))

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
	# Stands on the hillside outside Turn 1, Turn 3 and Turn 4, standing on the slope.
	for bend_index in [0, 2, 3]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		var outside := outside_of(corner)
		grandstand(middle,outside*32,30,5,Color("#b0423a"),false,true)
		crowd_spots.append(verge_floor(middle,outside*36)+Vector3.UP*3.0)
	build_farmsteads()
	build_dressing()
	# Spruce woods on the Styrian slopes around the circuit, with beech and larch among them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1969
	tree_mix = {"conifer":0.65,"broadleaf":0.3,"poplar":0.05}
	build_forest(rng,640)

# Styrian farmsteads in the meadows round the circuit: a white farmhouse with a dark roof beside
# a timber barn, and round bales of hay wrapped in white plastic in the field beyond. The bales are
# left out with Low graphics.
const FARMS := [[0.12,1.0,150.0],[0.24,-1.0,190.0],[0.43,1.0,170.0],[0.55,-1.0,150.0],[0.68,1.0,210.0],
	[0.8,-1.0,170.0],[0.9,1.0,150.0]]
func build_farmsteads() -> void:
	var houses := Town.new(self,1970)
	houses.wall_colours = [Color("#f1ede3"),Color("#ece4d2"),Color("#f4efe6")]
	houses.roof_colour = Color("#4d3a33")
	houses.pitched_share = 1.0
	houses.floors = Vector2i(2,2)
	houses.tall_share = 0.0
	var barns := Town.new(self,1971)
	barns.wall_colours = [Color("#6e4b32"),Color("#5d4130"),Color("#7a5638")]
	barns.roof_colour = Color("#5a5f63")
	barns.pitched_share = 1.0
	barns.floors = Vector2i(2,3)
	barns.tall_share = 0.0
	var bale := CylinderMesh.new()
	bale.top_radius = 0.75
	bale.bottom_radius = 0.75
	bale.height = 1.25
	bale.radial_segments = 10
	bale.rings = 1
	var wrap := material(Color.WHITE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1972
	for farm: Array in FARMS:
		var s: float = length_m*float(farm[0])
		var side: float = farm[1]
		var lane: float = farm[2]
		var yaw := atan2(-direction(s).x,-direction(s).z)+rng.randf_range(-0.3,0.3)
		var house := road(s,side*lane)
		var barn := road(s+26.0,side*(lane+8.0))
		houses.plot(Vector2(house.x,house.z),12.0,15.0,yaw)
		barns.plot(Vector2(barn.x,barn.z),14.0,24.0,yaw+PI*0.5)
		# The farm's meadow: no woods on this side of the road round it.
		farm_meadows.append(Vector3(s-110.0,s+110.0,side))
		for k in range(14):
			var spot := forest_floor(road(s-40.0+rng.randf_range(-30.0,30.0),side*(lane+40.0+rng.randf_range(0.0,45.0))))
			if not clear_of_road(spot,34.0): continue
			var roll := Basis(Vector3.UP,rng.randf_range(0.0,TAU))*Basis(Vector3.BACK,PI*0.5)
			var tint := Color("#eef0ec") if rng.randf()<0.7 else Color("#d9c37c")
			scenery.add(bale,Transform3D(roll,spot+Vector3.UP*0.72),wrap,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,tint,0.0,-1.0,true)

# Each farm's meadow as [from, to, side]: woods keep off it, but stands and crowds by the road
# do not, since the farm itself stands well back.
var farm_meadows: Array[Vector3] = []
func in_farm_meadow(s: float, side: float) -> bool:
	for zone in farm_meadows:
		if signf(side)==zone.z and fposmod(s-zone.x,length_m)<=zone.y-zone.x: return true
	return false

# Race-weekend dressing (dressing.gd), not from the map: stands outside Turns 6, 7, 9 and 10,
# fans on the grass slopes outside Turns 1, 3, 4 and 6, walls with boards down the straights,
# crowds on the way into the braking corners, and camps of tents, low buildings and parked cars
# on the meadows round the lap.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#b0423a")
const STAND_NAVY := Color("#24406e")
var crowd_ground: Array = []
func build_dressing() -> void:
	var dressing := Dressing.new(self)
	for i: int in [5,6,8,9]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-50.0
		var k := 0
		while s<bend.y+10.0:
			if not in_landmark_zone(s,side) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_RED if k%2==0 else STAND_NAVY,k%3==1,true)
			s += 33.0
			k += 1
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1973
	for i: int in [0,2,3,5]:
		var slope := dressing.hillside_crowd(bends[i].x-90.0,bends[i].y+30.0,outside_of(bends[i]),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long climb to Turn 3 and the run down to Turn 4 have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner.
	for i: int in BRAKING:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)
	dressing.villages(rng,tree_allowed,Color("#f1ede3"),STAND_RED)
	dressing.fill_infield(1974,tree_allowed,Color("#f1ede3"),STAND_RED)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The snow-capped Seckau Alps to the north and lower forested ranges to the south.
	return [[280,80,"snow",8.0,0.55],[80,280,"mountains",4.0,0.45]]
