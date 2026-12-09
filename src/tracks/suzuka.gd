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
const PROFILE := [
	Vector2(0,31.2), Vector2(40,30.2), Vector2(80,28.8), Vector2(120,27.0),
	Vector2(160,25.2), Vector2(200,23.8), Vector2(240,23.0), Vector2(280,22.2),
	Vector2(320,20.8), Vector2(360,19.2), Vector2(400,18.2), Vector2(441,18.0),
	Vector2(481,18.6), Vector2(521,19.4), Vector2(561,20.0), Vector2(601,19.2),
	Vector2(641,17.6), Vector2(681,16.4), Vector2(721,17.2), Vector2(761,18.2),
	Vector2(801,19.4), Vector2(841,19.6), Vector2(881,20.0), Vector2(921,22.4),
	Vector2(961,26.8), Vector2(1001,29.2), Vector2(1041,28.2), Vector2(1081,27.6),
	Vector2(1121,29.8), Vector2(1161,32.6), Vector2(1201,35.0), Vector2(1241,37.4),
	Vector2(1282,40.0), Vector2(1322,40.2), Vector2(1362,38.8), Vector2(1402,38.8),
	Vector2(1442,39.6), Vector2(1482,39.0), Vector2(1522,39.2), Vector2(1562,43.2),
	Vector2(1602,47.6), Vector2(1642,48.8), Vector2(1682,47.4), Vector2(1722,45.2),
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
# Wall colours of the mapped buildings: warm Japanese plaster/concrete, crisp pit/industrial
# concrete, dark glass hospitality/hotel, and Suzuka red grandstand/Motopia trim.
const FACADES := [Color("#dfd9cc"),Color("#c9ccd0"),Color("#4a5866"),Color("#a8463e")]

# The upper road clears the lower one by at least this much at the crossover, in metres.
const DECK_HEIGHT := 8.0
const DECK_DEPTH := 0.95
const DECK_HALF_SPAN := 32.0
const APPROACH := 168.0
const DECK_HALF_WIDTH := 10.0
# Within this many metres of the crossing, along the upper road, its ramps stand on wing walls.
const ABUTMENT := 60.0
func _init() -> void:
	# Rolling hillsides: the circuit climbs a low ridge from the Mie plain, with wooded hills behind.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 10.0
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 40.0
	upland_rise = 0.0
	upland_reach = Vector2(50.0,200.0)
	upland_seed = 1962
	# Mie Prefecture hillside green and Suzuka's classic crisp white-and-red kerbs.
	grass_color = Color("#6a7d48")
	verge_color = Color("#72864f")
	curb_light = Color("#f0ede4")
	curb_dark = Color("#cc2e28")

var bridge_station := 0.0
# Where the lower road passes under the bridge, in metres along the lap.
var under_station := 0.0

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.641,0.768)
	land_tint = Color("#465c40")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 22.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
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

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	apply_dem_hills()

# Blends the surrounding terrain (beyond 55 m from any part of the road) into the real-world
# SRTM 30 m Mie/Suzuka heightfield from suzuka_map.gd, while preserving road and crossover
# clearance. Zero runtime cost: bakes directly into the existing 10 m terrain grid.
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
				var lim := p.y+maxf(0.0,d-clearance)*terrain_clearance_grade-0.35
				if lim<ceiling[k]: ceiling[k] = lim
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var w := smoothstep(55.0,165.0,road_dist[k])
			if w<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var dem_y := sample_dem(at/plan_scale)
			var blended := lerpf(hill_heights[k],dem_y,w)
			hill_heights[k] = minf(blended,ceiling[k])

func sample_dem(plan_pos: Vector2) -> float:
	var uv := (plan_pos-Map.DEM_ORIGIN)/Map.DEM_STEP
	var x := clampi(floori(uv.x),0,Map.DEM_COLS-2)
	var z := clampi(floori(uv.y),0,Map.DEM_ROWS-2)
	var fx := clampf(uv.x-x,0.0,1.0)
	var fz := clampf(uv.y-z,0.0,1.0)
	var a: float = Map.DEM_HEIGHTS[z*Map.DEM_COLS+x]
	var b: float = Map.DEM_HEIGHTS[z*Map.DEM_COLS+x+1]
	var c: float = Map.DEM_HEIGHTS[(z+1)*Map.DEM_COLS+x]
	var d: float = Map.DEM_HEIGHTS[(z+1)*Map.DEM_COLS+x+1]
	return lerpf(lerpf(a,b,fx),lerpf(c,d,fx),fz)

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
	return absf(wrapf(s-bridge_station,-length_m/2,length_m/2))<APPROACH

# No tyre walls on the bridge or its ramps, which stand above the ground.
func barrier_allowed(s: float, side: float) -> bool:
	return super.barrier_allowed(s,side) and absf(wrapf(s-bridge_station,-length_m/2,length_m/2))>APPROACH+4.0

func build_ground() -> void:
	super.build_ground()
	var faces := PackedVector3Array()
	var asphalt := Color("#42494a")
	var banks_grass := SurfaceTool.new()
	banks_grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	banks_grass.set_material(ground_material(grass_color))
	var concrete := Color("#a9aaa1")
	var start := floori((bridge_station-APPROACH)/STEP)
	var end := ceili((bridge_station+APPROACH)/STEP)
	for i in range(start,end):
		var s := i*STEP
		var a := road(s,-DECK_HALF_WIDTH)
		var b := road(s,DECK_HALF_WIDTH)
		var c := road(s+STEP,-DECK_HALF_WIDTH)
		var d := road(s+STEP,DECK_HALF_WIDTH)
		solid_quad(faces,a,b,c,d)
		ribbon(s,s+STEP,-DECK_HALF_WIDTH,DECK_HALF_WIDTH,0.002,asphalt)
		if absf(s+STEP/2-bridge_station)<DECK_HALF_SPAN:
			ribbon(s,s+STEP,-DECK_HALF_WIDTH,DECK_HALF_WIDTH,-DECK_DEPTH,concrete)
			solid_quad(faces,a-Vector3.UP*DECK_DEPTH,b-Vector3.UP*DECK_DEPTH,c-Vector3.UP*DECK_DEPTH,d-Vector3.UP*DECK_DEPTH)
		else:
			for side in [-1.0,1.0]:
				var top := road(s,side*DECK_HALF_WIDTH)
				var next_top := road(s+STEP,side*DECK_HALF_WIDTH)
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
				var base := forest_floor(road(s,side*(DECK_HALF_WIDTH+maxf(rise,0.0)*1.4)))
				var next_base := forest_floor(road(s+STEP,side*(DECK_HALF_WIDTH+maxf(next_rise,0.0)*1.4)))
				solid_quad(faces,top,base,next_top,next_base)
				add_quad(banks_grass,top,base,next_top,next_base)
	for side in [-1.0,1.0]:
		# Continuous rails and fascia share the deck's collision body.
		for i in range(start,end):
			var s := i*STEP
			var left := road(s,side*DECK_HALF_WIDTH)
			var right := road(s+STEP,side*DECK_HALF_WIDTH)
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
func has_outside_runoff(s: float) -> bool:
	if shoulder_skipped(s): return false
	for i in [0,1,2,3,4,5,6,7,8]:
		if s>=bends[i].x-12 and s<=bends[i].y+10: return true
	return false

# Real-life Suzuka mixes traditional gravel traps (First/Second, S Curves, Dunlop, Degner,
# Hairpin, Spoon) with paved asphalt run-off at 130R and the Final Chicane (Casio Triangle).
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [7,8]:
		if at>=bends[i].x-16 and at<=bends[i].y+12: return true
	return false

func runoff_color_at(s: float) -> Color:
	if runoff_paved_at(s):
		return Color("#50555b")
	return super.runoff_color_at(s)

func tree_excluded(s: float,_side: float) -> bool:
	return s<LINE+300 or s>length_m-290 or absf(s-bridge_station)<APPROACH

func build_scenery() -> void:
	build_start_bridge("S U Z U K A")
	build_corner_boards(BENDS,[0,3,5,6,8])
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	build_ferris_wheel()
	build_landmarks()
	build_pit_garages(Color("#984b47"))
	for section in range(4):
		grandstand(LINE-43+section*29,-20,27.5,5,Color("#ad4d48"),true)
	crowd_spots.append(road(LINE,-25)+Vector3.UP*3.0)
	build_roller_coaster()
	build_hillside_stands()
	build_tea_fields()
	# Tall covered stands round the lap, before the rest of the dressing takes the ground.
	gather_boxes(self)
	var stands := Dressing.new(self)
	stands.mark_taken()
	stands.tall_stands(dressing_open,[STAND_RED,STAND_BLUE])
	build_dressing()
	# Belts of Japanese cedar, cypress and broadleaf wood behind the tyre walls and farther out on
	# the hills, so trees stand against the sky all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(1965,[Vector2(30.0,50.0),Vector2(70.0,100.0)],{"conifer":0.62,"broadleaf":0.38},dressing_open,25.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1962
	# Japanese cedar, cypress and pine, with deciduous broadleaf woods between.
	tree_mix = {"conifer":0.62,"broadleaf":0.38}
	build_forest(rng,640)

# Signature batched Suzuka landmarks (zero extra draw calls via SceneryBatch):
# - Control Tower / Timing Tower on the inside of the pit straight
# - Iconic Dunlop overhead bridge after Dunlop Curve and a sponsor bridge exiting the Hairpin
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var no_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Suzuka Control Tower / Timing Tower on the inside right of the pit straight.
	var ts := LINE+28.0
	var tf := forest_floor(road(ts,34.0))
	if clear_of_road(tf,24.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.5,16.0,8.5),Transform3D(tb,tf+Vector3.UP*8.0),paint,shade,true,Color("#e8e6df"))
		scenery.add_box(Vector3(9.8,3.6,10.6),Transform3D(tb,tf+Vector3.UP*17.2),paint,shade,false,Color("#3b4956"))
		scenery.add_box(Vector3(10.2,0.65,11.0),Transform3D(tb,tf+Vector3.UP*19.3),paint,shade,false,STAND_RED)
		scenery.add_box(Vector3(7.9,0.75,8.9),Transform3D(tb,tf+Vector3.UP*11.4),paint,no_shade,false,STAND_RED)
	# Overhead sponsor bridges: Dunlop bridge approaching Degner 1, and Suzuka bridge after Hairpin.
	for site: Array in [[bends[2].y+26.0,Color("#2c333b"),Color("#e6c229")],[bends[5].y+120.0,Color("#e8e4d8"),STAND_RED]]:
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
		var half_span := BARRIER+2.5
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,no_shade,false,stripe_c)

# The side of the road, -1 left or 1 right, where the ground rises higher 45 m out.
func uphill_side(s: float) -> float:
	var left := forest_floor(road(s,-45.0)).y
	var right := forest_floor(road(s,45.0)).y
	return -1.0 if left>right else 1.0

# Uncovered stands on the grass banks above the S curves and round the outside of the hairpin,
# their seats stepping up the slope.
func build_hillside_stands() -> void:
	var curves := bends[1]
	for k in range(3):
		var s := lerpf(curves.x,curves.y,0.18+k*0.3)
		var side := uphill_side(s)
		var front := verge_floor(s,side*31.0)
		if in_pits(front,12.0) or not clear_of_road(front,26.0) or in_building(flat(front),8.0): continue
		grandstand(s,side*31.0,24,6,Color("#3f6b8f"),false,true)
		crowd_spots.append(front+Vector3.UP*3.0)
	var hairpin := bends[5]
	var middle := (hairpin.x+hairpin.y)*0.5
	var a := direction(hairpin.x)
	var b := direction(middle)
	var outside := 1.0 if Vector2(a.x,a.z).cross(Vector2(b.x,b.z))<0 else -1.0
	for offset: float in [-34.0,-6.0]:
		var s := middle+offset
		var front := verge_floor(s,outside*30.0)
		if not clear_of_road(front,25.0) or in_building(flat(front),8.0): continue
		grandstand(s,outside*30.0,24,5,Color("#ad4d48"),false,true)
		crowd_spots.append(front+Vector3.UP*3.0)

# Race-weekend dressing (dressing.gd), not from the map: stands round the outside of First and
# Second, Spoon and the final chicane, fans on the grass banks at Dunlop, Degner and Spoon, walls
# with boards down the straights, crowds on the way into the braking corners, and villages of
# tents, low buildings and parked cars on the level ground inside and round the lap.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#ad4d48")
const STAND_BLUE := Color("#3f6b8f")
var crowd_ground: Array = []
func build_dressing() -> void:
	var dressing := Dressing.new(self)
	for i: int in [0,6,8]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-50.0
		var k := 0
		while s<bend.y+10.0:
			var front := verge_floor(s,side*30.0)
			if not in_pits(front,12.0) and clear_of_road(front,26.0) and not in_building(flat(front),8.0) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_RED if k%2==0 else STAND_BLUE,k%3==1,true)
			s += 33.0
			k += 1
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1963
	for i: int in [2,3,6]:
		var slope := dressing.hillside_crowd(bends[i].x-80.0,bends[i].y+20.0,outside_of(bends[i]),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner.
	for i: int in [0,3,5,6,8]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)

func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,flat(location))

# Ground the tea fields keep: they are planted last, so the dressing cannot find them for itself.
# Filed by KEEP_CELL square.
const KEEP_CELL := 32.0
const KEEP_GAP := 10.0
var kept := {}
func keep_clear(at: Vector3) -> void:
	var key := Vector2i(floori(at.x/KEEP_CELL),floori(at.z/KEEP_CELL))
	if not kept.has(key): kept[key] = []
	kept[key].append(Vector2(at.x,at.z))

# Whether a piece of the dressing may stand at this ground point: off the fans' banks and clear
# of the tea fields.
func dressing_open(location: Vector3) -> bool:
	if not tree_allowed(location): return false
	var at := Vector2(location.x,location.z)
	var cell := Vector2i(floori(at.x/KEEP_CELL),floori(at.y/KEEP_CELL))
	for dz in range(-1,2):
		for dx in range(-1,2):
			for spot: Vector2 in kept.get(cell+Vector2i(dx,dz),[]):
				if at.distance_to(spot)<KEEP_GAP: return false
	return true

# Tea grows in low, clipped rows on the slopes of Mie: two fields beside the climb from the
# hairpin and one before Spoon, on whichever side is clear of other roads.
func build_tea_fields() -> void:
	for start: float in [bends[5].y+70.0,bends[5].y+190.0,bends[6].x-210.0]:
		var side := 1.0
		for choice: float in [uphill_side(start),-uphill_side(start)]:
			if clear_of_road(road(start+40.0,choice*52.0),40.0):
				side = choice
				break
		for row in range(9):
			planted_rows.append(["bush",start+row*0.9,side*(34.0+row*2.3),44,1.75,1.05])
			if row%4==0:
				for k in range(0,44,4): keep_clear(road(start+row*0.9+k*1.75,side*(34.0+row*2.3)))

# A roller coaster in the amusement park beside the Ferris wheel: a figure of eight on white
# trestles, its high side crossing over its low side.
func build_roller_coaster() -> void:
	var s := bends[8].y+30.0
	var centre := road(s,-150.0)
	for lane: float in [-150.0,-175.0,-200.0,-130.0]:
		centre = road(s,lane)
		if clear_of_road(centre,85.0) and not in_building(flat(centre),35.0): break
	if not clear_of_road(centre,80.0) or in_building(flat(centre),25.0): return
	var ahead := direction(s)
	ahead.y = 0.0
	var frame := Basis.looking_at(ahead.normalized())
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
	# A static landmark outside the final chicane. Batch all framing into one surface.
	var wheel := MeshInstance3D.new()
	wheel.position = forest_floor(road(bends[8].y,-78))
	wheel.rotation.y = -0.5
	add_child(wheel)
	var frame := SurfaceTool.new()
	var cabins := SurfaceTool.new()
	frame.begin(Mesh.PRIMITIVE_TRIANGLES)
	cabins.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var hub := Vector3(0,26,0)
	for side in [-1.0,1.0]:
		for foot in [-1.0,1.0]:
			wheel_beam(frame,box,Vector3(foot*8,0,side*5),hub+Vector3(0,0,side*2),0.85)
	for i in range(20):
		var angle := TAU*i/20
		var next := angle+TAU/20
		var rim := hub+Vector3(cos(angle),sin(angle),0)*21
		var next_rim := hub+Vector3(cos(next),sin(next),0)*21
		wheel_beam(frame,box,hub,rim,0.33)
		wheel_beam(frame,box,rim,next_rim,0.61)
		cabins.append_from(box,0,Transform3D(Basis.from_scale(Vector3(1.9,2.3,2.3)),rim+Vector3.DOWN*1.2))
	frame.set_material(material(Color("#ddd6c3")))
	cabins.set_material(material(Color("#ae5042")))
	var geometry := frame.commit()
	cabins.commit(geometry)
	wheel.mesh = geometry

func wheel_beam(surface: SurfaceTool,box: BoxMesh,a: Vector3,b: Vector3,width: float) -> void:
	var axis := b-a
	var rotation := Basis(Quaternion(Vector3.UP,axis.normalized()))
	var basis := rotation*Basis.from_scale(Vector3(width,axis.length(),width))
	surface.append_from(box,0,Transform3D(basis,(a+b)/2))

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Suzuka Mountains to the west and north-west, lower hills elsewhere.
	return [[230,350,"mountains",3.0,0.35],[350,230,"hills",1.2,0.6]]
