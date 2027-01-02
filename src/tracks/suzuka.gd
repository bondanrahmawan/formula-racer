extends "res://src/tracks/mapped_city.gd"

# Projected local metres, oriented along the pit straight.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/jp-1962.geojson
const POINTS := [
	Vector2(0,0), Vector2(0,-189.4), Vector2(1.97,-413.3), Vector2(3.73,-435.69),
	Vector2(10.41,-455), Vector2(18.54,-470.64), Vector2(29.56,-483.45), Vector2(39.49,-492.1),
	Vector2(84.83,-520.73), Vector2(99.4,-525.95), Vector2(114.65,-526.42), Vector2(125.51,-524.47),
	Vector2(141.48,-516.67), Vector2(153.2,-506.19), Vector2(162.78,-490.71), Vector2(167.04,-470.68),
	Vector2(163.83,-441.26), Vector2(146.12,-289.29), Vector2(149.67,-268.85), Vector2(157.36,-256.81),
	Vector2(170.89,-240.92), Vector2(203.89,-213.03), Vector2(216.63,-194.33), Vector2(221.53,-176.23),
	Vector2(221.42,-157.96), Vector2(216.82,-143.86), Vector2(184.58,-74.69), Vector2(178.74,-54.97),
	Vector2(178.34,-34.2), Vector2(182.89,-16.1), Vector2(191.81,2.89), Vector2(204.42,18.16),
	Vector2(242.55,50.9), Vector2(257.54,69.16), Vector2(264.93,85.13), Vector2(269.47,105.39),
	Vector2(267.43,126.69), Vector2(261.61,145.26), Vector2(253.33,160.49), Vector2(242.81,172.85),
	Vector2(231.61,181.45), Vector2(169.57,217.44), Vector2(157.94,225.55), Vector2(145.94,238.98),
	Vector2(140.37,249.82), Vector2(134.34,267.21), Vector2(132.4,284.68), Vector2(138.26,306.62),
	Vector2(147.79,330.45), Vector2(159.77,357.91), Vector2(171.84,380.25), Vector2(182.2,395.23),
	Vector2(198.53,414.17), Vector2(219.74,432.39), Vector2(237.23,445.79), Vector2(254.47,453.78),
	Vector2(269.97,458.44), Vector2(294.14,465.68), Vector2(321.63,470.77), Vector2(357.83,471.12),
	Vector2(389.54,467.29), Vector2(531.77,440.49), Vector2(539.55,438.57), Vector2(553.06,445.33),
	Vector2(664.32,522.16), Vector2(670.28,528.57), Vector2(673.4,539.26), Vector2(669.52,549.77),
	Vector2(665.1,557.65), Vector2(627.09,635.32), Vector2(547.15,774.1), Vector2(532.6,799.73),
	Vector2(524.2,811.82), Vector2(513.4,822.5), Vector2(501.13,832.68), Vector2(485.98,841.17),
	Vector2(470.27,849.06), Vector2(421.71,873.42), Vector2(415.05,877.86), Vector2(411.83,884.29),
	Vector2(410.87,891.87), Vector2(413.22,900.05), Vector2(417.83,907.21), Vector2(424.23,911.81),
	Vector2(434.95,912.93), Vector2(447.46,909.46), Vector2(506.81,887.71), Vector2(552.98,872.5),
	Vector2(581.54,864.46), Vector2(602.52,860.95), Vector2(618.26,860.75), Vector2(644.44,861.43),
	Vector2(668.48,866.39), Vector2(690.23,875.67), Vector2(724.27,896.48), Vector2(753.99,919.18),
	Vector2(774.27,938.81), Vector2(795.35,965.89), Vector2(816.97,997.33), Vector2(838.76,1035.41),
	Vector2(851.03,1061.24), Vector2(859.77,1086.3), Vector2(865.9,1111.78), Vector2(870.24,1141.27),
	Vector2(871.66,1175.42), Vector2(869.17,1202.12), Vector2(864.14,1229.45), Vector2(832.83,1319.63),
	Vector2(821.64,1361.22), Vector2(818.64,1379.11), Vector2(820.8,1395.94), Vector2(828.61,1411.98),
	Vector2(841.22,1427.24), Vector2(859.49,1441.72), Vector2(878.05,1453.12), Vector2(897.26,1463.03),
	Vector2(918.46,1469.69), Vector2(939.56,1470.62), Vector2(957.73,1464.63), Vector2(970.92,1454.93),
	Vector2(982.8,1438.79), Vector2(988.81,1424.42), Vector2(993.28,1408.63), Vector2(992.54,1391.67),
	Vector2(988.7,1361), Vector2(982,1324.92), Vector2(976.21,1288.73), Vector2(966.23,1246.02),
	Vector2(952.89,1199.5), Vector2(937.78,1153.67), Vector2(916.53,1107.65), Vector2(898.43,1065.41),
	Vector2(876.36,1026.22), Vector2(838.97,964.46), Vector2(799.94,893.95), Vector2(750.39,811.38),
	Vector2(699.28,731.83), Vector2(665.1,675.34), Vector2(622.78,600.08), Vector2(611.58,584.68),
	Vector2(597.82,572.51), Vector2(580.52,562.88), Vector2(562.64,554.8), Vector2(528.06,543.08),
	Vector2(493.95,535.08), Vector2(463.34,530.72), Vector2(428.91,529.54), Vector2(359.37,533.55),
	Vector2(264.27,538.85), Vector2(239.15,538.76), Vector2(222.36,537.37), Vector2(207.33,535.71),
	Vector2(197.04,534.08), Vector2(193.03,531.33), Vector2(189.82,525.19), Vector2(186.7,504.37),
	Vector2(184.03,489.86), Vector2(178.65,481.91), Vector2(170.91,477.64), Vector2(158.71,476.31),
	Vector2(136.05,477.26), Vector2(112.84,475.58), Vector2(90.93,468.92), Vector2(69.7,454.14),
	Vector2(52.09,437.75), Vector2(35.9,417.49), Vector2(22.71,393.64), Vector2(12.74,371.9),
	Vector2(3.69,340.51), Vector2(-0.56,307.62), Vector2(-1.96,270.31)
]
const BENDS := [
	[2,16,"FIRST / SECOND"], [17,40,"S CURVES"], [41,60,"DUNLOP"],
	[61,63,"DEGNER 1"], [64,68,"DEGNER 2"], [77,85,"HAIRPIN"],
	[108,124,"SPOON"], [138,146,"130R"], [152,159,"FINAL CHICANE"],
	[160,170,"FINAL CURVE"]
]
const LAP_METRES := 5807.0
# Lap distance and altitude in metres, from the start line: SRTM 30 m elevation sampled every 20 m
# along the mapped trace through OpenTopoData, smoothed over about 100 m and kept every 40 m. The
# road falls about 15 m from the line to the first corners, climbs about 40 m from there through
# the S curves and Dunlop to the hairpin and Spoon, and falls back through 130R to the line.
# https://www.opentopodata.org/datasets/srtm/
# Ease the coarse height samples through the Esses and Dunlop so the
# bank transitions do not produce an extra crest at each reversal.
const PROFILE := [
	Vector2(0,31.2), Vector2(40,30.2), Vector2(80,28.8), Vector2(120,27.0),
	Vector2(160,25.2), Vector2(200,23.8), Vector2(240,23.0), Vector2(280,22.2),
	Vector2(320,20.8), Vector2(360,19.2), Vector2(400,18.2), Vector2(441,18.0),
	Vector2(481,18.6), Vector2(521,19.4), Vector2(561,20.0), Vector2(601,19.2),
	Vector2(641,17.6), Vector2(681,16.4), Vector2(721,17.2), Vector2(761,18.2),
	Vector2(801,19.4), Vector2(841,19.6), Vector2(881,20.7), Vector2(921,23.0),
	Vector2(961,25.9), Vector2(1001,28.0), Vector2(1041,28.6), Vector2(1081,28.7),
	Vector2(1121,29.8), Vector2(1161,32.6), Vector2(1201,35.0), Vector2(1241,37.4),
	Vector2(1282,40.0), Vector2(1322,40.2), Vector2(1362,38.8), Vector2(1402,38.8),
	Vector2(1442,39.6), Vector2(1482,40.1), Vector2(1522,41.5), Vector2(1562,44.0),
	Vector2(1602,46.6), Vector2(1642,48.0), Vector2(1682,47.4), Vector2(1722,45.2),
	Vector2(1762,44.6), Vector2(1802,45.6), Vector2(1842,45.8), Vector2(1882,44.2),
	Vector2(1922,43.2), Vector2(1962,43.0), Vector2(2002,43.4), Vector2(2042,43.4),
	Vector2(2083,43.6), Vector2(2123,43.2), Vector2(2163,42.4), Vector2(2203,41.4),
	Vector2(2243,41.6), Vector2(2283,43.4), Vector2(2323,45.0), Vector2(2363,44.8),
	Vector2(2403,43.6), Vector2(2443,43.4), Vector2(2483,44.4), Vector2(2523,46.8),
	Vector2(2563,50.8), Vector2(2603,54.6), Vector2(2643,56.2), Vector2(2683,56.0),
	Vector2(2723,56.0), Vector2(2763,55.8), Vector2(2803,54.6), Vector2(2843,53.2),
	Vector2(2883,52.8), Vector2(2924,54.8), Vector2(2964,57.6), Vector2(3004,57.6),
	Vector2(3044,55.4), Vector2(3084,54.0), Vector2(3124,53.2), Vector2(3164,52.4),
	Vector2(3204,52.0), Vector2(3244,52.2), Vector2(3284,53.2), Vector2(3324,55.2),
	Vector2(3364,58.0), Vector2(3404,60.0), Vector2(3444,59.0), Vector2(3484,57.0),
	Vector2(3524,57.6), Vector2(3564,59.2), Vector2(3604,60.0), Vector2(3644,59.4),
	Vector2(3684,59.6), Vector2(3724,59.6), Vector2(3765,59.0), Vector2(3805,56.0),
	Vector2(3845,52.0), Vector2(3885,48.2), Vector2(3925,46.6), Vector2(3965,46.2),
	Vector2(4005,45.6), Vector2(4045,46.6), Vector2(4085,47.6), Vector2(4125,47.4),
	Vector2(4165,47.2), Vector2(4205,47.4), Vector2(4245,47.0), Vector2(4285,47.0),
	Vector2(4325,48.4), Vector2(4365,50.2), Vector2(4405,51.8), Vector2(4445,52.0),
	Vector2(4485,50.4), Vector2(4525,47.2), Vector2(4566,44.4), Vector2(4606,43.4),
	Vector2(4646,43.8), Vector2(4686,46.0), Vector2(4726,47.4), Vector2(4766,48.2),
	Vector2(4806,48.6), Vector2(4846,48.8), Vector2(4886,48.4), Vector2(4926,48.6),
	Vector2(4966,49.4), Vector2(5006,50.2), Vector2(5046,50.8), Vector2(5086,51.2),
	Vector2(5126,51.6), Vector2(5166,51.8), Vector2(5206,52.2), Vector2(5246,51.6),
	Vector2(5286,51.8), Vector2(5326,52.2), Vector2(5366,50.4), Vector2(5407,46.0),
	Vector2(5447,41.4), Vector2(5487,38.8), Vector2(5527,36.2), Vector2(5567,34.4),
	Vector2(5607,34.0), Vector2(5647,34.6), Vector2(5687,34.2), Vector2(5727,33.2),
	Vector2(5767,32.2), Vector2(5807,31.2)
]
const Map := preload("res://src/tracks/suzuka_map.gd")
# Wall colours of the mapped buildings: warm Japanese plaster/concrete, pit/industrial
# concrete, dark glass hospitality/hotel, and Suzuka red grandstand/Motopia trim.
const FACADES := [Color("#dfd9cc"),Color("#aab4bd"),Color("#4a5866"),Color("#a8463e")]

# The upper road clears the lower one by at least this much at the crossover, in metres.
const DECK_HEIGHT := 8.0
const DECK_DEPTH := 0.95
const DECK_HALF_SPAN := 32.0
const APPROACH := 168.0
const DECK_HALF_WIDTH := 10.0
# Within this many metres of the crossing, along the upper road, its ramps stand on wing walls.
const ABUTMENT := 60.0
func _init() -> void:
	# Spoon exit looks along most of the circuit. Group the static surfaces
	# more broadly without changing tessellation or any LOD distances.
	static_cell_size = 720.0
	# Rolling hillsides: the circuit climbs a low ridge from the Mie plain, with wooded hills behind.
	rolling_terrain = true
	shared_footbridges = false
	service_vehicles = true
	grid_spacing = 10.0
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 40.0
	upland_rise = 0.0
	upland_reach = Vector2(50.0,200.0)
	upland_seed = 1962
	# Mie Prefecture hillside green and Suzuka's white-and-red kerbs.
	grass_color = Color("#a59158")
	verge_color = Color("#b39e63")
	curb_light = Color("#f0ede4")
	curb_dark = Color("#cc2e28")

var bridge_station := 0.0
# Where the lower road passes under the bridge, in metres along the lap.
var under_station := 0.0

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.641,0.768)
	land_tint = Color("#696c4e")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 22.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Dunlop approaching Degner 1,
	# Sector 2 ends on the back straight after Spoon before the crossover and 130R.
	sector_splits = Vector2(bends[2].y+40.0-LINE,bends[6].y+180.0-LINE)/length_m
	pit_from = -240.0
	pit_to = 220.0
	pit_box_from = -95.0
	sprint_finish = bends[2].y+25
	# The profile's mean height, about 44 m, sets the air density.
	apply_profile(PROFILE,LAP_METRES)
	bridge_station = find_bridge_station()
	# SRTM reads the top of the bridge where the roads cross, so the lower road's height there is
	# the deck's. Lower it under the bridge until the upper road clears it by DECK_HEIGHT.
	var gap := sample_height(bridge_station)-sample_height(under_station)
	var dip := maxf(DECK_HEIGHT-gap,0.0)
	for i in range(centres.size()):
		var offset := absf(wrapf(i*STEP-under_station,-length_m/2,length_m/2))
		var point := centres[i]
		point.y -= dip*(1.0-smoothstep(DECK_HALF_SPAN,APPROACH,offset))
		centres[i] = point
	# Subtle real-life corner camber in Suzuka's key sweeping bends, kept clear of the crossover
	# bridge and its ramps so the deck remains level.
	var r130_from := maxf(bends[7].x,bridge_station+APPROACH+10.0)
	var banked := [
		[bends[0].x,bends[0].y,3.0],
		[bends[2].x,bends[2].y,3.5],
		[bends[6].x,bends[6].y,3.5],
		[bends[9].x,bends[9].y,2.5]
	]
	if r130_from<bends[7].y-10.0:
		banked.append([r130_from,bends[7].y,2.5])
	apply_banking(banked,40.0)
	# The Esses are a single named bend. Follow each change of direction
	# separately, with a smooth reversal between opposing crossfalls.
	var esses := bends[1]
	for i in range(floori(esses.x/STEP),ceili(esses.y/STEP)):
		var s := i*STEP
		var blend := smoothstep(esses.x,esses.x+40,s)*(1.0-smoothstep(esses.y-40,esses.y,s))
		var turn := clampf(turn_ahead(s-32,64)/0.42,-1,1)
		banks[i] = lerpf(banks[i],-turn*deg_to_rad(2.15),blend)

# The centreline's height at a station, in metres.
func sample_height(s: float) -> float:
	var at := fposmod(s,length_m)/STEP
	var i := floori(at)
	return lerpf(centres[i].y,centres[i+1].y,at-i)

func find_bridge_station() -> float:
	# Resolve the intersection on the smoothed road, choosing the later visit
	# for the bridge. The earlier visit is on the approach to the hairpin.
	var upper_start := floori((bends[7].x-240)/STEP)
	var upper_end := ceili(bends[7].x/STEP)
	var lower_start := floori(bends[4].y/STEP)
	var lower_end := ceili(bends[5].x/STEP)
	for i in range(upper_start,upper_end):
		var a := Vector2(centres[i].x,centres[i].z)
		var b := Vector2(centres[i+1].x,centres[i+1].z)
		for j in range(lower_start,lower_end):
			var c := Vector2(centres[j].x,centres[j].z)
			var d := Vector2(centres[j+1].x,centres[j+1].z)
			var crossing: Variant = Geometry2D.segment_intersects_segment(a,b,c,d)
			if crossing is Vector2:
				under_station = (j+c.distance_to(crossing)/c.distance_to(d))*STEP
				return (i+a.distance_to(crossing)/a.distance_to(b))*STEP
	push_error("Suzuka mapped crossing is missing")
	return bends[7].x-25

# The bridge and its ramps build their own surface and sides.
func shoulder_skipped(s: float) -> bool:
	return s>=deck_start() and s<deck_end()

# Match the four-metre barrier segments. Keep the span narrow over Degner
# and follow the flared wall on the outside of 130R.
func deck_start() -> float:
	return floorf((bridge_station-APPROACH)/4.0)*4.0

func deck_end() -> float:
	return ceilf((bridge_station+APPROACH)/4.0)*4.0

func deck_edge(s: float, side: float) -> Vector3:
	return road(s,side*wall_at(s,side))

# No tyre walls on the bridge or its ramps, which stand above the ground.
func barrier_allowed(s: float, side: float) -> bool:
	return super.barrier_allowed(s,side) and (s<=deck_start() or s>=deck_end())

func barrier_clear(s: float, a: Vector3, b: Vector3) -> bool:
	# The plan-view clearance test sees 130R above the lower road. The gap
	# beneath the deck is clear of its supports on both sides of Degner.
	if absf(s-under_station)<36: return true
	return clear_of_road(a,half_width+2.0) and clear_of_road(b,half_width+2.0)

func build_ground() -> void:
	super.build_ground()
	# Project the deck width onto the lower road only.
	var crossing := absf(direction(bridge_station).cross(direction(under_station)).y)
	pavement_profile.spans.append(Vector2(under_station,DECK_HALF_WIDTH/maxf(0.5,crossing)))
	var faces := PackedVector3Array()
	var asphalt := Color("#42494a")
	var banks_grass := SurfaceTool.new()
	banks_grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	banks_grass.set_material(ground_material(grass_color))
	var concrete := Color("#797c78")
	var start := roundi(deck_start()/STEP)
	var end := roundi(deck_end()/STEP)
	for i in range(start,end):
		var s := i*STEP
		var a := deck_edge(s,-1)
		var b := deck_edge(s,1)
		var c := deck_edge(s+STEP,-1)
		var d := deck_edge(s+STEP,1)
		solid_quad(faces,a,b,c,d)
		_draw_strip(s,s+STEP,Vector2(-wall_at(s,-1),wall_at(s,1)),Vector2(-wall_at(s+STEP,-1),wall_at(s+STEP,1)),0.002,asphalt,Pavement.NONE)
		for side: float in [-1.0,1.0]:
			if side>0 and s>bridge_station+80: continue
			_draw_strip(s,s+STEP,side*Vector2(edge_at(s,side)+kerb_width(s,side),wall_at(s,side)),
				side*Vector2(edge_at(s+STEP,side)+kerb_width(s+STEP,side),wall_at(s+STEP,side)),0.006,verge_color,Pavement.APRON)
		if absf(s+STEP/2-bridge_station)<DECK_HALF_SPAN:
			ribbon(s,s+STEP,-DECK_HALF_WIDTH,DECK_HALF_WIDTH,-DECK_DEPTH,Color("#464646"))
			solid_quad(faces,a-Vector3.UP*DECK_DEPTH,b-Vector3.UP*DECK_DEPTH,c-Vector3.UP*DECK_DEPTH,d-Vector3.UP*DECK_DEPTH)
		else:
			for side in [-1.0,1.0]:
				var top := deck_edge(s,side)
				var next_top := deck_edge(s+STEP,side)
				var rise := top.y-forest_floor(top).y
				var next_rise := next_top.y-forest_floor(next_top).y
				if rise+next_rise<0.001: continue
				if absf(s+STEP/2-bridge_station)<ABUTMENT:
					# Next to the lower road the ramp stands on concrete wing walls, clear of it.
					var foot := forest_floor(top)-Vector3.UP*0.3
					var next_foot := forest_floor(next_top)-Vector3.UP*0.3
					solid_quad(faces,top,foot,next_top,next_foot)
					land_quad(top,foot,next_top,next_foot,concrete if i%6<5 else concrete.darkened(0.12))
					continue
				# Further out the ramp's side falls from the road edge to the hillside at 1 in
				# 1.4, grassed like the hillside.
				var base := forest_floor(road(s,side*(wall_at(s,side)+maxf(rise,0.0)*1.4)))
				var next_base := forest_floor(road(s+STEP,side*(wall_at(s+STEP,side)+maxf(next_rise,0.0)*1.4)))
				solid_quad(faces,top,base,next_top,next_base)
				add_quad(banks_grass,top,base,next_top,next_base)
	for side in [-1.0,1.0]:
		# Continuous rails and fascia share the deck's collision body.
		for i in range(start,end):
			var s := i*STEP
			var left := deck_edge(s,side)
			var right := deck_edge(s+STEP,side)
			var low := left-Vector3.UP*clampf(left.y-forest_floor(left).y,0.0,DECK_DEPTH)
			var next_low := right-Vector3.UP*clampf(right.y-forest_floor(right).y,0.0,DECK_DEPTH)
			var high := left+Vector3.UP*0.8
			var next_high := right+Vector3.UP*0.8
			land_quad(low,high,next_low,next_high,concrete)
			if absf(s-bridge_station)<DECK_HALF_SPAN:
				var outward: Vector3 = across(s)*side*0.04
				land_quad(left+outward,low+outward,right+outward,next_low+outward,Color("#ad4135") if i%8<4 else Color("#eee9d5"))
			solid_quad(faces,low,high,next_low,next_high)
	add_ground_mesh(banks_grass)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)

func solid_quad(faces: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	faces.append_array(PackedVector3Array([a,c,b,b,c,d]))

func land_quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
	if not batches.has(color):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(material(color))
		batches[color] = surface
	var surface: SurfaceTool = batches[color]
	var normal := (c-a).cross(b-a).normalized()
	if normal.y<0: normal = -normal
	for point in [a,c,b,b,c,d]:
		surface.set_normal(normal)
		surface.add_vertex(point)

# Outside run-off at First/Second, S Curves, Dunlop, Degner 1/2, Hairpin, Spoon, 130R and the
# Final Chicane (Casio Triangle).
func tyres_at(s: float) -> bool:
	if s>=LINE+160 and s<bends[0].x-30: return false
	if s>bends[2].y-100 and s<bends[3].x-40: return false
	if s>under_station+24 and s<bends[5].x-85: return false
	return s<bends[6].y+70 or s>bends[7].x-60

func has_outside_runoff(s: float) -> bool:
	if shoulder_skipped(s): return false
	for i in [0,1,2,3,4,5,6,7,8]:
		if s>=bends[i].x-12 and s<=bends[i].y+10: return true
	return false

# Fallback for areas without a more detailed cross section in suzuka_layers().
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	if at>bends[0].x+92 and at<bends[0].y+65: return true
	if at>bends[6].x+64 and at<bends[6].y-68: return true
	for i in [7,8]:
		if at>=bends[i].x-16 and at<=bends[i].y+12: return true
	return false

func runoff_color_at(s: float) -> Color:
	if runoff_paved_at(s):
		return Color("#50555b")
	return super.runoff_color_at(s)

func build_embankment_reaches() -> void:
	super.build_embankment_reaches()
	# The upper road is on a deck. Keep the lower verge level all the way
	# to the guardrail even where the two roads overlap in plan view.
	for reach in embankment_reaches:
		for i in range(floori((under_station-64)/STEP),ceili((under_station+64)/STEP)):
			var distance := absf(i*STEP-under_station)
			reach[i] = maxf(reach[i],28.0-maxf(0.0,distance-36.0))

func minimum_reach(s: float, side: float) -> float:
	# Leave room for the bank behind Spoon and the steeper descent from 130R.
	if side>0 and boundaries!=null:
		if s>=bends[6].x and s<=bends[6].y+70: return maxf(embankment_width,wall_at(s,side)+RUNOFF_BANK)
		if s>bridge_station+APPROACH and s<bends[8].x-105: return wall_at(s,side)+26.0
	return embankment_width

# Approximate sightlines from the 2026 onboard and the 2025 uninterrupted lap.
# The boundary builder smooths the flares and keeps the pit lane clear.
func suzuka_wall(s: float, side: float, wall: float) -> float:
	if shoulder_skipped(s): return DECK_HALF_WIDTH
	if s>LINE+180 and s<bends[0].x-25: return 12.8 if side<0 else 14.0
	if s>under_station+30 and s<bends[5].x-70: return 12.4
	if s>bends[6].y+74 and s<deck_start(): return 12.5
	# Join the deck on the level verge before the bank slopes away.
	if side<0 and s>=deck_end() and s<bends[7].y: return 12.5
	if s>bends[7].y+40 and s<bends[8].x-60: return 13.4
	if side>0 and s>bends[6].x+30 and s<bends[6].y+30: return 22.0
	if side>0 and s>bridge_station+APPROACH and s<bends[7].y+40:
		return lerpf(22.5,wall,smoothstep(bends[7].y-25,bends[7].y+40,s))
	return wall

const Ground := Boundary.Ground
const GREEN := Color("#108553")
const CHALK := Color("#f4f0e6")
const BLUE := Color("#3a97ba")
const RED := Color("#cb3630")

# Each interval is measured from the kerb outwards. Painted strips use the
# wheel model's paint grip even where a second colour is drawn within them.
func suzuka_layers(s: float, side: float, cell: Boundary.Section, inner: float) -> bool:
	if shoulder_skipped(s) and (side<0 or s<=bridge_station+80): return true
	var band := 0.0
	var paved := 0.0
	var gravel := false
	var grass := false
	if side<0 and s>=bends[0].x+92 and s<bends[0].y+65:
		band = 3.2
	elif cell.kind!=Boundary.Kerb.NONE and s>=bends[1].x and s<bends[2].y:
		band = 0.38 if cell.kind!=Boundary.Kerb.EXIT else 0.92
		grass = not cell.apron
		gravel = cell.apron
	elif side<0 and s>=bends[3].x+6 and s<under_station+4:
		band = 1.85
		gravel = true
	elif side>0 and s>=bends[4].x-4 and s<bends[4].y:
		band = 4.4
	elif side<0 and s>=bends[5].x and s<bends[5].y:
		band = 6.0
	elif side>0 and s>bends[5].y-34 and s<bends[5].y+70:
		band = 0.7
		grass = true
	elif side>0 and s>=bends[6].x+40 and s<bends[6].y+56:
		band = 2.7 if s<bends[6].y-68 else 1.95
		gravel = s>=bends[6].y-68
		paved = 0.65
	elif side>0 and s>bridge_station+80 and s<bends[8].x-138:
		band = 2.1
	elif side<0 and s>=bends[8].x-22 and s<bends[8].y:
		band = 5.2 if s<bends[8].x+42 else 3.3
		gravel = s<bends[8].x+42
		paved = 1.9
	elif side>0 and s>=bends[8].x+42 and s<bends[9].x+25:
		band = 0.82
		gravel = true
	else:
		return false
	cell.apron = true
	var drain := maxf(inner,cell.wall-0.23)
	var lip := minf(inner+band,drain)
	var split := minf(lip+(paved if paved>0 else 1.8),drain)
	var middle := Ground.GRASS if grass else (Ground.SHALLOW if gravel and paved==0 else Ground.ASPHALT)
	var last := Ground.GRASS if grass else (Ground.DEEP if gravel else Ground.ASPHALT)
	cell.ends = Vector4(lip,split,drain,cell.wall)
	cell.layers = Vector4i(Ground.PAINT,middle,last,Ground.DRAIN)
	return true

func draw_apron_paint(s: float, side: float, near: Vector2, far: Vector2) -> bool:
	var colour := GREEN
	var pattern := (s<bends[0].y+65 and side<0) or (s>=bends[3].x and s<under_station+4 and side<0)
	pattern = pattern or (side>0 and s>=bends[6].x and s<bends[8].x-138)
	if s>=bends[5].x and s<bends[5].y and side<0: colour = Color("#176fa8")
	if s>=bends[4].x-4 and s<bends[4].y and side>0: colour = Color("#732739")
	var a := near.x
	var b := far.x
	if pattern and minf(near.y-near.x,far.y-far.x)>0.55:
		# Thin blue line, white border and opposing green/white wedges.
		for paint: Color in [BLUE,CHALK]:
			var c := minf(a+0.16,near.y)
			var d := minf(b+0.16,far.y)
			paint_edge(s,side,Vector2(a,c),Vector2(b,d),paint)
			a = c
			b = d
		var c := lerpf(a,near.y,0.02)
		var d := lerpf(b,far.y,0.72)
		paint_edge(s,side,Vector2(a,c),Vector2(b,d),CHALK)
		a = c
		b = d
	elif colour!=GREEN:
		paint_edge(s,side,Vector2(a,a+0.42),Vector2(b,b+0.42),GREEN)
		a += 0.42
		b += 0.42
	paint_edge(s,side,Vector2(a,near.y),Vector2(b,far.y),colour)
	return true

func paint_edge(s: float, side: float, a: Vector2, b: Vector2, colour: Color) -> void:
	_draw_strip(s,s+STEP,a*side,b*side,0.009,colour,Pavement.APRON,Vector4.ZERO,false,true,Vector2(0,1))

func build_distance_board(corner: int, station: float, side: float, distance: int, compact: bool) -> void:
	if corner not in [3,6,8]:
		super.build_distance_board(corner,station,side,distance,compact)
		return
	var blue := distance==100
	paired_distance_boards(station,distance,Color("#18609c") if blue else CHALK,CHALK if blue else Color("#18212e"))

func tree_excluded(s: float,_side: float) -> bool:
	return s<LINE+300 or s>length_m-290 or absf(s-bridge_station)<APPROACH

func build_scenery() -> void:
	build_start_bridge("S U Z U K A")
	build_track_edges()
	build_corner_boards(BENDS,[0,3,5,6,8])
	build_distance_board(8,bends[8].x-200,-1,200,false)
	# The four 14 m V2 sections are seating. Keep the VIP suite and the
	# Motopia buildings, which use the same facade palette.
	build_buildings(Map.FOOTPRINTS.filter(func(item): return item[0]!=14 or item[2]!=3),FACADES)
	taken_ground.append_array(building_rects)
	build_ferris_wheel()
	build_landmarks()
	build_pit_garages(Color("#984b47"))
	# Open V1 terrace in front of the covered V2 deck. The surveyed upper
	# bank spans plan z=46..233 m and sits 37..60 m left of the straight.
	var stand := preload("res://src/tracks/covered_tribune.gd").new(STAND_BLUE)
	stand.build(self,"V1V2",LINE-233*plan_scale,LINE-46*plan_scale,-20.0,40.0,17.5,Color("#e2e6ea"),5.0)
	build_roller_coaster()
	# Only the upper main stand is roofed.
	build_surveyed_stands()
	build_dressing()
	# Belts of Japanese cedar, cypress and broadleaf wood behind the tyre walls and farther out on
	# the hills, where the land cover map has woods, so their edge stands against the sky.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(1965,[Vector2(30.0,50.0),Vector2(70.0,100.0)],{"conifer":0.62,"broadleaf":0.38},belt_open,25.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1962
	# Japanese cedar, cypress and pine, with deciduous broadleaf woods between. The woods follow
	# the land cover map (mapped_tree_chance()), not the count.
	tree_mix = {"conifer":0.62,"broadleaf":0.38}
	build_forest(rng,600)

# Follow the actual wall at both ends of each panel. All trim uses the shared
# scenery batches; the existing deck, pit wall and tyre walls own collision.
func panel(a: Vector3, b: Vector3, height: float, width: float, tint: Color, artwork := false) -> void:
	var along := (b-a).normalized()
	var right := Vector3.UP.cross(along).normalized()
	var pose := Transform3D(Basis(right,along.cross(right),along),(a+b)*0.5)
	scenery.add_box(Vector3(width,height,a.distance_to(b)+0.02),pose,board_material if artwork else material(Color.WHITE),
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,tint)

func build_track_edges() -> void:
	var fence := []
	var rails := SurfaceTool.new()
	var posts := SurfaceTool.new()
	rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	posts.begin(Mesh.PRIMITIVE_TRIANGLES)
	rails.set_material(barrier_finish(Color("#ccd1d0"),true))
	posts.set_material(metal_material(ARMCO_POST,0.45,0.52))
	for side: float in [-1,1]:
		var start := deck_start()
		var s := start
		while s<deck_end():
			var a := deck_edge(s,side)
			var b := deck_edge(s+4,side)
			var normal := -across(s+2)*side
			build_guardrail(rails,posts,a+normal*0.22,b+normal*0.22,normal)
			fence.append([a+Vector3.UP*0.86,b+Vector3.UP*0.86,normal])
			if absf(s+2-bridge_station)<DECK_HALF_SPAN:
				var shift := -normal*0.15+Vector3.DOWN*0.05
				panel(a+shift,b+shift,1.63,0.16,Color("#663044"),true)
				panel(a+shift+Vector3.UP*0.86,b+shift+Vector3.UP*0.86,0.12,0.21,CHALK)
			s += 4
		# Enclose the main straight, Degner exit, back straight and chicane braking zone.
		for span: Vector2 in [Vector2(LINE+180,bends[0].x),Vector2(under_station+34,bends[5].x-80),
				Vector2(bends[6].y+76,start),Vector2(bends[7].y,bends[8].x-20)]:
			s = span.x
			while s<span.y:
				var end := minf(s+6.0,span.y)
				if barrier_allowed(s,side) and not recovery_gap(s,side):
					var a := verge_floor(s,side*(wall_at(s,side)+0.48))
					var b := verge_floor(end,side*(wall_at(end,side)+0.48))
					fence.append([a+Vector3.UP*0.85,b+Vector3.UP*0.85,-across(s)*side])
				s = end
		# Red, white and green sections beside the Esses and 200R.
		for span: Vector2 in [bends[1],bends[2],Vector2(bends[5].y+220,bends[6].x-170)]:
			s = span.x
			while s<span.y-4:
				if not recovery_gap(s,side):
					var a := verge_floor(s,side*(wall_at(s,side)-0.14))
					var b := verge_floor(s+4,side*(wall_at(s+4,side)-0.14))
					panel(a+Vector3.UP*0.46,b+Vector3.UP*0.46,0.89,0.08,[RED,CHALK,GREEN][floori(s/8.0)%3])
				s += 4
	rails.index()
	posts.index()
	var deck := MeshInstance3D.new()
	deck.name = "CrossoverRails"
	deck.mesh = rails.commit()
	posts.commit(deck.mesh)
	add_child(deck)
	build_catch_fence(fence,3.1)
	var s := LINE+pit_from+pit_taper
	while s<LINE+pit_to-pit_merge()-8:
		var a := road(s,PIT_WALL-0.31)
		var b := road(s+8,PIT_WALL-0.31)
		panel(a+Vector3.UP*0.47,b+Vector3.UP*0.47,0.81,0.07,Color("#13746e"),true)
		s += 8

func build_pit_lines(chalk: Color) -> void:
	super.build_pit_lines(chalk)
	# Hatched shoulder widens alongside the existing entry divider.
	for k in range(ceili(pit_taper/STEP)):
		var d := k*STEP
		var s := LINE+pit_from+d
		var a := edge_at(s,pit_side)
		var b := edge_at(s+STEP,pit_side)
		var c := pit_divider(d)-0.13
		var e := pit_divider(d+STEP)-0.13
		if c>a+0.18 and e>b+0.18:
			_draw_strip(s,s+STEP,Vector2(a,c),Vector2(b,e),0.025,GREEN,Pavement.MARKING)
			if k%2==0:
				_draw_strip(s,s+STEP,Vector2(a,a+0.16),Vector2(e-0.16,e),0.031,chalk,Pavement.MARKING)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var no_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Service poles along the exposed cutting after Spoon, above the left rail.
	for k in 7:
		var s := bends[6].y+110.0+k*54.0
		var base := verge_floor(s,-22.0)
		if not clear_of_road(base,20) or not open_ground(base): continue
		var pose := Transform3D(Basis(Vector3.UP,atan2(-direction(s).x,-direction(s).z)),base)
		scenery.add_box(Vector3(0.20,9.0,0.20),pose.translated_local(Vector3.UP*4.4),paint,no_shade,true,Color("#665c50"))
		scenery.add_box(Vector3(2.35,0.14,0.14),pose.translated_local(Vector3.UP*8.3),paint,no_shade,false,STEEL)
	# White continuous canopy and dark glazing above the pit garages.
	for i in 6:
		var base := forest_floor(Vector3(40,0,218-i*58)*plan_scale)
		base.y = maxf(base.y,forest_floor(base+Vector3.BACK*29).y)
		scenery.add_box(Vector3(34.0,0.65,58.0),Transform3D(Basis.IDENTITY,base+Vector3.UP*15.4),paint,no_shade,false,Color("#e0e5ec"))
		scenery.add_box(Vector3(1.2,5.4,57.5),Transform3D(Basis.IDENTITY,base+Vector3(-13.8,12.4,0)),paint,no_shade,false,Color("#2a4056"))
		for bay in range(12):
			scenery.add_box(Vector3(0.20,5.4,0.15),Transform3D(Basis.IDENTITY,base+Vector3(-14.46,12.4,bay*4.8-26.4)),paint,no_shade,false,STEEL)
	var ts := LINE+28.0
	var tf := forest_floor(road(ts,34.0))
	if clear_of_road(tf,24.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.5,16.0,8.5),Transform3D(tb,tf+Vector3.UP*8.0),paint,shade,true,Color("#e8e6df"))
		scenery.add_box(Vector3(9.8,3.6,10.6),Transform3D(tb,tf+Vector3.UP*17.2),paint,shade,false,Color("#3b4956"))
		scenery.add_box(Vector3(10.2,0.65,11.0),Transform3D(tb,tf+Vector3.UP*19.3),paint,shade,false,STAND_RED)
		scenery.add_box(Vector3(7.9,0.75,8.9),Transform3D(tb,tf+Vector3.UP*11.4),paint,no_shade,false,STAND_RED)
	# The 2026 tracking shots show successive gantries before the crest and one
	# behind the braking markers at the final chicane.
	for site: Array in [[bends[2].y+26.0,Color("#2c333b"),Color("#e6c229")],[bends[5].y+120.0,Color("#e8e4d8"),STAND_RED],
			[bridge_station-400,Color("#28375b"),CHALK],[bridge_station-217,Color("#28375b"),CHALK],
			[bends[8].x-75,Color("#126064"),CHALK]]:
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
		var half_span := maxf(wall_at(bs,1),wall_at(bs,-1))+2.5
		pavement_profile.spans.append(Vector2(bs,1.3))
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,no_shade,false,stripe_c)

# Stands from the survey (Map.STANDS), and the two temporary stands it lacks, placed by lap
# distance from the 2027 seating guides: A2 at the end of the main straight before Turn 1, beside
# and behind A1, and M in three blocks on the outside of Spoon, on the open grass the land cover
# map shows at its entry and second apex. Permanent stands have Suzuka red fronts, temporary ones
# bare steel.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const STEEL := Color("#7d8790")
var seating: Array[Rect2] = []
func build_surveyed_stands() -> void:
	var atlas := Tribune.new(STAND_BLUE)
	var fixed := Terraces.new(self,atlas.mat,STAND_RED)
	var temporary := Terraces.new(self,atlas.mat,STEEL)
	# One crowd sound for each seat area, from the middle of its first stand.
	var spots := {}
	for stand: Array in Map.STANDS:
		var sections: Array = stand[2]
		(temporary if stand[1] else fixed).bank(sections)
		var area: String = stand[0]
		var middle: Array = sections[sections.size()/2]
		if not spots.has(area[0]): spots[area[0]] = plan_point(Vector2(middle[0],middle[1]))
	temporary.bank(beside(LINE+330.0,LINE+400.0,-1.0,24.0,14.0))
	for lap: Vector2 in [Vector2(3490.0,3540.0),Vector2(3550.0,3600.0),Vector2(3700.0,3750.0)]:
		temporary.bank(beside(LINE+lap.x,LINE+lap.y,1.0,26.0,12.0))
	spots["M"] = road(LINE+3570.0,32.0)
	fixed.finish("Stands")
	temporary.finish("TemporaryStands")
	seating.append_array(fixed.bays)
	seating.append_array(temporary.bays)
	taken_ground.append_array(seating)
	for spot: Vector3 in spots.values():
		crowd_spots.append(forest_floor(spot)+Vector3.UP*4.0)

# Cross sections in plan metres for a bank that follows the road from station a to b, near to
# near+depth metres out on one side, about every 25 m.
func beside(a: float, b: float, side: float, near: float, depth: float) -> Array:
	var sections := []
	var count := maxi(1,ceili((b-a)/25.0))
	for i in count+1:
		var s := lerpf(a,b,float(i)/count)
		var front := road(s,side*near)/plan_scale
		var rear := road(s,side*(near+depth))/plan_scale
		sections.append([front.x,front.z,rear.x,rear.z])
	return sections

# Race-weekend dressing (dressing.gd), not from the map: fans on the grass outside Dunlop and
# Spoon, walls with boards down the straights, and crowds on the way into the braking corners,
# none of them in the woods.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#ad4d48")
const STAND_BLUE := Color("#3f6b8f")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1963
	# Both are left-handers, so their outside is on the right; Spoon turns through 200 degrees,
	# which outside_of() reads the wrong way round.
	for i: int in [2,5,6]:
		var slope := dressing.hillside_crowd(bends[i].x-80.0,bends[i].y+20.0,1.0,rng,open_ground)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner.
	for i: int in [0,3,5,6,8]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,open_ground)

# Whether a ground point is clear of buildings, stands, fans' banks and the mapped woods.
func open_ground(location: Vector3) -> bool:
	return tree_allowed(location) and tree_cover(flat(location))<0.5

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	for bay in seating:
		if bay.has_point(at): return false
	return not in_building(at,4.0) and not Dressing.in_crowd(crowd_ground,at)

# The tree belts keep to the mapped woods.
func belt_open(location: Vector3) -> bool:
	return tree_allowed(location) and tree_cover(flat(location))>=0.5

# Mapped tree cover at a ground point, 0 to 1, blended between the squares of Map.COVER_ROWS.
var cover := PackedByteArray()
var cover_rows := 0
func tree_cover(at: Vector2) -> float:
	if cover.is_empty(): decode_cover()
	var cell := (at/plan_scale-Map.COVER_ORIGIN)/Map.COVER_CELL-Vector2(0.5,0.5)
	var x := floori(cell.x)
	var z := floori(cell.y)
	var fx := cell.x-x
	var fz := cell.y-z
	return lerpf(lerpf(cover_at(x,z),cover_at(x+1,z),fx),lerpf(cover_at(x,z+1),cover_at(x+1,z+1),fx),fz)

func cover_at(x: int, z: int) -> float:
	if x<0 or z<0 or x>=Map.COVER_COLS or z>=cover_rows: return 0.0
	return cover[z*Map.COVER_COLS+x]

func decode_cover() -> void:
	cover_rows = Map.COVER_ROWS.size()
	cover.resize(cover_rows*Map.COVER_COLS)
	cover.fill(0)
	for z in cover_rows:
		var row: String = Map.COVER_ROWS[z]
		var x := 0
		var tree := 0
		for k in row.length():
			var run := row.unicode_at(k)-48
			if tree==1:
				for i in run: cover[z*Map.COVER_COLS+x+i] = 1
			x += run
			tree = 1-tree

# How likely a tree and a bush are at a ground point, for woodland.gd: on the mapped woods a
# little thinner than its own clumps, which keeps about the tree count of the old noise woods, a
# fringe of bushes at their edge, broken up a little so the 10 m squares do not show, and a few
# lone trees in the open.
var cover_noise: FastNoiseLite
func mapped_tree_chance(at: Vector2) -> Vector2:
	if cover_noise==null:
		cover_noise = FastNoiseLite.new()
		cover_noise.seed = 1962
		cover_noise.frequency = 0.08
	var level := tree_cover(at)-0.5+0.15*cover_noise.get_noise_2d(at.x,at.y)
	if level>0.0: return Vector2(0.48+0.35*smoothstep(0.0,0.15,level),0.0)
	if level>-0.05: return Vector2(0.0,0.3)
	return Vector2(0.012,0.0)

# A roller coaster in Motopia, the amusement park beside the main straight: a figure of eight on
# white trestles, its high side crossing over its low side. OpenStreetMap maps the park's outline
# and its wheel but no ride, so it stands clear of both, its long side along the straight.
func build_roller_coaster() -> void:
	var centre := forest_floor(plan_point(Vector2(-205.0,250.0)))
	var frame := Basis.looking_at(Vector3.RIGHT)
	var steps := 120
	var path: Array[Vector3] = []
	var base := -INF
	for k in range(steps):
		var angle := TAU*k/steps
		var local := Vector3(48.0*sin(angle),0,22.0*sin(2.0*angle))
		var at := centre+frame*local
		base = maxf(base,forest_floor(at).y)
		path.append(Vector3(at.x,11.0+8.5*cos(angle)+2.5*sin(3.0*angle),at.z))
	var rail := material(Color.WHITE)
	var shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in range(steps):
		var a := path[k]+Vector3.UP*base
		var b := path[(k+1)%steps]+Vector3.UP*base
		var pose := Transform3D(Basis.looking_at(b-a),(a+b)*0.5)
		scenery.add_box(Vector3(1.5,0.5,a.distance_to(b)+0.1),pose,rail,shadows,false,Color("#c8433a"))
		if k%4!=0: continue
		var foot := forest_floor(a)
		var height := a.y-0.25-foot.y
		if height<0.6: continue
		for x: float in [-0.6,0.6]:
			var post := pose.origin+pose.basis.x*x
			scenery.add_box(Vector3(0.35,height,0.35),Transform3D(Basis.IDENTITY,Vector3(post.x,foot.y+height*0.5,post.z)),
				rail,shadows,true,Color("#e8e4d8"))
	# The station, under the track at one end of the ride.
	var platform := centre+frame*Vector3(-48.0*sin(PI*0.5),0,0)
	var floor_y := forest_floor(platform).y
	scenery.add_box(Vector3(9.0,4.2,16.0),Transform3D(frame,Vector3(platform.x,floor_y+1.9,platform.z)),rail,shadows,true,Color("#f0eadb"))
	scenery.add_box(Vector3(10.0,0.5,17.0),Transform3D(frame,Vector3(platform.x,floor_y+4.25,platform.z)),rail,shadows,false,Color("#3f6b8f"))

func build_ferris_wheel() -> void:
	# A static landmark in Motopia behind the final corner stands. Batch all framing into one
	# surface. Its place and the line of its rim, nearly along the straight, are from its
	# OpenStreetMap outline.
	var wheel := MeshInstance3D.new()
	wheel.name = "CircuitWheel"
	wheel.position = forest_floor(plan_point(Vector2(-88.5,307.7)))
	wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wheel.rotation.y = atan2(-0.998,-0.057)
	add_child(wheel)
	var frame := SurfaceTool.new()
	var cabins := SurfaceTool.new()
	frame.begin(Mesh.PRIMITIVE_TRIANGLES)
	cabins.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var hub := Vector3(0,27,0)
	for side in [-1.0,1.0]:
		for foot in [-1.0,1.0]:
			wheel_beam(cabins,box,Vector3(foot*9,0,side*6),hub+Vector3(0,0,side*2),1.15)
	const SPOKES := 32
	for i in range(SPOKES):
		var angle := TAU*i/SPOKES
		var next := angle+TAU/SPOKES
		var rim := hub+Vector3(cos(angle),sin(angle),0)*23
		var next_rim := hub+Vector3(cos(next),sin(next),0)*23
		wheel_beam(frame,box,hub,rim,0.22)
		wheel_beam(frame,box,hub.lerp(rim,0.86),next_rim,0.14)
		wheel_beam(frame,box,hub.lerp(rim,0.22),hub.lerp(next_rim,0.22),0.35)
		cabins.append_from(box,0,Transform3D(Basis.from_scale(Vector3(2.2,0.25,2.55)),rim+Vector3.DOWN*0.17))
		wheel_beam(cabins,box,hub.lerp(rim,0.86),hub.lerp(next_rim,0.86),0.45)
		wheel_beam(frame,box,rim,next_rim,0.61)
		cabins.append_from(box,0,Transform3D(Basis.from_scale(Vector3(1.9,2.3,2.3)),rim+Vector3.DOWN*1.2))
	frame.set_material(material(Color("#ddd6c3")))
	cabins.set_material(material(Color("#cd2c2d")))
	var geometry := frame.commit()
	cabins.commit(geometry)
	wheel.mesh = geometry

func wheel_beam(surface: SurfaceTool,box: BoxMesh,a: Vector3,b: Vector3,width: float) -> void:
	var axis := b-a
	var rotation := Basis(Quaternion(Vector3.UP,axis.normalized()))
	var basis := rotation*Basis.from_scale(Vector3(width,axis.length(),width))
	surface.append_from(box,0,Transform3D(basis,(a+b)/2))

# The hills round the circuit out to about 4 km, from the survey in suzuka_relief.gd
# (hill_track.gd build_skirt()).
const Relief := preload("res://src/tracks/suzuka_relief.gd")
func relief_data() -> Script:
	return Relief

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Suzuka Mountains to the west and north-west, lower hills elsewhere.
	return [[230,350,"mountains",3.0,0.35],[350,230,"hills",1.2,0.6]]
