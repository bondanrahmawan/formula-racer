extends "res://src/tracks/mapped_city.gd"

# Marina Bay Street Circuit: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/sg-2008.geojson
# The map stores the trace clockwise; the race runs it the other way, so the points are reversed.
# The first point is the start line, which lies 137 m beyond the timing line (the race is 137 m
# short of 62 laps), located from Formula 1 timing position data. The layout is the one used since
# 2023, with the straight along Raffles Avenue in place of the old section under the grandstand.
const LAP_METRES := 4927.0
const POINTS := [
	Vector2(0.0,0.0), Vector2(-0.0,-123.2), Vector2(6.7,-243.2), Vector2(5.0,-257.8),
	Vector2(-0.0,-267.5), Vector2(-11.7,-274.1), Vector2(-36.1,-275.1), Vector2(-54.5,-283.1),
	Vector2(-75.8,-297.5), Vector2(-84.5,-307.2), Vector2(-89.0,-315.6), Vector2(-93.7,-323.9),
	Vector2(-102.6,-337.6), Vector2(-111.8,-341.5), Vector2(-122.5,-341.9), Vector2(-136.9,-331.0),
	Vector2(-148.9,-311.2), Vector2(-161.6,-258.5), Vector2(-164.9,-234.4), Vector2(-164.4,-215.2),
	Vector2(-160.8,-199.1), Vector2(-154.9,-179.4), Vector2(-135.6,-88.2), Vector2(-132.7,-33.0),
	Vector2(-135.4,7.0), Vector2(-140.1,23.3), Vector2(-152.2,39.5), Vector2(-168.6,48.0),
	Vector2(-188.0,54.0), Vector2(-202.4,54.8), Vector2(-560.1,-16.3), Vector2(-588.4,-25.8),
	Vector2(-627.9,-47.5), Vector2(-863.2,-230.9), Vector2(-871.3,-237.3), Vector2(-885.7,-246.2),
	Vector2(-894.6,-244.3), Vector2(-905.3,-232.4), Vector2(-964.6,-157.7), Vector2(-1010.3,-92.3),
	Vector2(-1018.2,-81.3), Vector2(-1025.1,-80.5), Vector2(-1032.7,-85.9), Vector2(-1110.7,-194.1),
	Vector2(-1130.7,-212.6), Vector2(-1146.7,-225.8), Vector2(-1167.1,-224.6), Vector2(-1173.7,-220.6),
	Vector2(-1190.0,-209.2), Vector2(-1209.4,-183.1), Vector2(-1318.0,-38.9), Vector2(-1402.3,72.7),
	Vector2(-1423.0,99.0), Vector2(-1424.4,114.2), Vector2(-1424.0,131.7), Vector2(-1419.8,144.8),
	Vector2(-1405.2,161.6), Vector2(-1385.9,179.6), Vector2(-1370.1,193.1), Vector2(-1350.7,202.9),
	Vector2(-1340.2,208.2), Vector2(-1338.2,216.1), Vector2(-1345.8,227.2), Vector2(-1349.6,237.1),
	Vector2(-1352.7,250.4), Vector2(-1348.2,280.3), Vector2(-1341.4,293.3), Vector2(-1329.7,308.3),
	Vector2(-1310.8,331.4), Vector2(-1271.9,372.4), Vector2(-1263.9,382.8), Vector2(-1257.9,402.6),
	Vector2(-1248.6,420.7), Vector2(-1239.1,436.9), Vector2(-1234.7,439.4), Vector2(-1224.7,441.0),
	Vector2(-1216.3,440.3), Vector2(-1208.8,436.3), Vector2(-1204.5,432.2), Vector2(-1201.0,427.2),
	Vector2(-1116.6,181.6), Vector2(-1075.2,59.4), Vector2(-1059.8,19.3), Vector2(-1034.0,-33.6),
	Vector2(-1026.9,-38.9), Vector2(-1016.4,-43.9), Vector2(-1003.3,-44.5), Vector2(-993.3,-41.4),
	Vector2(-986.9,-34.7), Vector2(-949.0,8.0), Vector2(-860.6,110.2), Vector2(-837.6,125.9),
	Vector2(-814.5,135.7), Vector2(-780.8,144.5), Vector2(-499.4,198.8), Vector2(-399.6,218.5),
	Vector2(-379.9,221.7), Vector2(-361.0,225.6), Vector2(-358.3,231.8), Vector2(-360.4,242.8),
	Vector2(-361.9,261.5), Vector2(-357.4,281.2), Vector2(-350.1,291.8), Vector2(-340.1,299.9),
	Vector2(-323.4,306.8), Vector2(-188.9,340.2), Vector2(-101.1,357.3), Vector2(-82.0,361.0),
	Vector2(-73.5,361.1), Vector2(-66.5,358.9), Vector2(-59.0,351.0), Vector2(-16.6,302.5),
	Vector2(-7.4,291.5), Vector2(-2.7,278.1), Vector2(-1.6,249.8), Vector2(0.0,30.3)
]
# The circuit stands on level reclaimed land and city streets around Marina Bay. NASA SRTM measures
# the towers and trees here rather than the ground, so the road is kept level, HEIGHT metres above
# the sea; the real road rises and falls about a metre or two.
const HEIGHT := 5.0
# Each bend runs between two map point indices around the corner's apex from Formula 1 timing
# data.
const BENDS := [
	[2,5,"TURN 1"], [6,9,"TURN 2"], [11,15,"TURN 3"], [18,20,"TURN 4"],
	[26,28,"TURN 5"], [30,32,"TURN 6"], [34,37,"TURN 7"], [40,42,"TURN 8"],
	[45,47,"TURN 9"], [52,54,"TURN 10"], [60,64,"TURN 11"], [65,68,"TURN 12"],
	[72,77,"TURN 13"], [85,88,"TURN 14"], [90,92,"TURN 15"], [96,99,"TURN 16"],
	[101,104,"TURN 17"], [106,110,"TURN 18"], [111,114,"TURN 19"]
]
const BRAKING := [0, 2, 6, 13, 15]
# The map makes most of some right-angled turns at one or two points, and draws other corners
# tighter than the line driven in the race. Each entry is a map point index and the spread, in
# metres, over which the centreline is eased around it (mapped_track.gd ease_points).
const EASED := [[4,18.0], [13,15.0], [35,22.0], [40,22.0], [45,15.0], [53,15.0], [60,15.0], [97,12.0], [102,18.0], [108,25.0], [112,25.0]]
# Concrete walls line the streets this far from the centreline, with catch fences this tall.
const WALL := 12.0
const FENCE_HEIGHT := 3.5
const Map := preload("res://src/tracks/singapore_map.gd")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, cream, pale grey and sand
# render; the white of the colonial buildings around the Padang; blue, green, silver and dark
# glass; the pale grey of Marina Bay Sands; and the bronze of the Esplanade's sunshades.
const FACADES := [Color("#ecebe6"),Color("#e6dcc6"),Color("#c9cbcc"),Color("#d8c9a8"),Color("#f2efe6"),
	Color("#6f8fa8"),Color("#7e9e96"),Color("#a9b4bb"),Color("#4c5862"),Color("#c4c8c8"),Color("#9c8a6a")]
# ArtScience Museum lotus waterfront position in plan metres.
const ARTSCIENCE_AT := Vector2(-622.0,575.0)
# Marina Bay and the Singapore River, in plan metres: OpenStreetMap's outlines of Marina Reservoir
# and the river, clipped to a box around the circuit, as flat x, z pairs.
const WATER := [
	[-693,712,-747,742,-756,752,-773,775,-781,792,-792,831,-848,893,-899,925,-926,952,-940,958,-952,957,-956,962,-952,965,-970,986,-968,989,-957,982,-947,984,-943,994,-946,1008,-958,1022,-982,1040,-1025,1089,-1030,1103,-1043,1119,-1053,1127,-1059,1126,-1061,1120,-1060,1135,-1065,1135,-1065,1141,-1135,1141,-1214,1073,-1177,1029,-1195,1014,-1201,937,-1278,941,-1296,925,-1334,969,-1382,929,-1375,922,-1369,922,-1361,912,-1357,915,-1357,921,-1353,923,-1349,888,-1282,901,-1271,842,-1295,838,-1301,868,-1328,863,-1321,828,-1270,838,-1260,789,-1297,782,-1289,745,-1258,751,-1260,757,-1249,759,-1240,712,-1288,701,-1288,688,-1281,689,-1279,677,-1274,678,-1271,658,-1275,657,-1274,653,-1263,655,-1259,639,-1270,637,-1268,628,-1264,628,-1262,620,-1227,621,-1151,474,-1150,478,-1147,479,-1126,449,-1134,441,-1133,409,-1122,407,-1109,423,-1100,416,-1115,398,-1179,412,-1112,193,-1095,200,-1051,203,-972,217,-967,225,-970,229,-963,236,-942,246,-920,243,-914,240,-916,236,-907,229,-798,250,-783,264,-767,310,-740,363,-706,391,-654,401,-498,415,-481,312,-477,309,-81,385,-37,389,21,361,55,314,69,249,72,-304,66,-394,82,-451,64,-467,67,-471,86,-456,95,-495,62,-501,62,-518,84,-616,134,-716,154,-744,201,-795,267,-845,372,-906,397,-917,431,-944,442,-930,447,-934,436,-948,470,-978,502,-981,507,-977,513,-979,544,-1019,543,-1028,533,-1035,532,-1042,707,-1042,707,-589,704,-589,470,-619,474,-648,460,-664,444,-675,424,-683,406,-685,388,-684,369,-679,347,-666,330,-650,302,-587,286,-536,276,-490,270,-392,284,-195,304,-52,340,120,377,251,419,382,473,516,530,642,603,785,685,920,707,952,707,1141,440,1141,311,1010,289,1003,259,971,202,926,13,784,-52,748,-226,679,-260,654,-343,614,-419,586,-515,541,-511,533,-548,514,-550,518,-587,502,-617,502,-645,511,-667,529,-683,555,-686,568,-687,599,-672,634,-671,650,-680,682,-689,697],
	[-2124,-6,-2120,-6,-2118,-9,-2061,-24,-1998,-60,-1953,-62,-1875,-49,-1831,-36,-1759,-0,-1738,17,-1741,21,-1705,52,-1701,47,-1642,97,-1633,113,-1633,125,-1605,170,-1569,238,-1573,240,-1522,320,-1488,384,-1475,402,-1456,410,-1440,413,-1422,409,-1384,392,-1306,322,-1293,308,-1291,295,-1240,225,-1226,224,-1221,208,-1214,208,-1214,203,-1208,199,-1208,191,-1197,191,-1197,185,-1194,184,-1194,181,-1154,180,-1112,193,-1179,412,-1234,358,-1230,345,-1215,324,-1219,319,-1244,339,-1268,340,-1268,348,-1272,354,-1268,363,-1324,402,-1356,436,-1354,440,-1376,453,-1373,461,-1434,489,-1435,486,-1468,499,-1494,499,-1495,502,-1583,475,-1616,460,-1663,390,-1676,354,-1685,315,-1683,259,-1671,211,-1680,122,-1721,81,-1803,29,-1851,6,-1859,2,-1866,6,-1912,-10,-1931,-11,-1955,-6,-2028,18,-2117,39,-2124,43]
]
# The Singapore Flyer, in the same plan metres as POINTS.
const FLYER_AT := Vector2(-139.3,272.1)
# The ground reaches across the bay to this point, in plan metres, to take in Marina Bay Sands.
const BAY_FAR_SIDE := Vector2(-540.0,1060.0)
# The colour in FACADES of the Esplanade's two domes, which are built as domes rather than as walls.
const ESPLANADE := 10
# The Civilian War Memorial's base in plan metres, from its OpenStreetMap outline (way 166311288),
# placed by fitting the circuit's trace to POINTS (within 1 m). It stands in War Memorial Park
# about 97 m from the road, behind the Stamford Grandstand. The 1 m footprint about 27 m from the
# road at Turn 7 (Map.FOOTPRINTS) is the Esplanade MRT station's entrance, not the memorial.
# WAR_MEMORIAL_HEIGHT is the height of its four pillars.
const WAR_MEMORIAL := [-1027,-241,-1022,-236,-1018,-241,-1023,-245]
const WAR_MEMORIAL_HEIGHT := 67.0

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(0.137,-0.991)
	land_tint = Color("#46663d")
	city_tint = Color("#7d8791")
	# Typical air temperature at the race, late on a September evening, in °C.
	usual_temp_c = 29.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real 2023+ Formula 1 sectors: Sector 1 ends after Turn 7 (Memorial) approaching Turn 8,
	# Sector 2 ends on Esplanade Bridge between Turn 13 and Turn 14.
	sector_splits = Vector2(bends[6].y+25.0-LINE,bends[12].y+180.0-LINE)/length_m
	var ground := AABB(ground_centre-ground_size*0.5,ground_size).expand(plan_point(BAY_FAR_SIDE))
	ground_centre = ground.get_center()
	ground_size = ground.size
	# The pit lane runs on the left of the start straight, beside the Singapore Flyer. As
	# OpenStreetMap shows it, it leaves the road about 510 m before the line and rejoins after
	# Turn 2, about 830 m in all. The game's lane rejoins before Turn 1, a left-hander whose
	# inside is too tight for it.
	pit_from = -507.0
	pit_to = 200.0
	pit_box_from = -140.0
	pit_side = -1.0
	apply_profile([Vector2(0,HEIGHT),Vector2(LAP_METRES*0.5,HEIGHT),Vector2(LAP_METRES,HEIGHT)],LAP_METRES)
	# Subtle localized street-circuit camber on open non-bridge corners.
	apply_banking([
		[bends[4].x,bends[4].y,2.0],
		[bends[6].x,bends[6].y,2.0],
		[bends[13].x,bends[13].y,2.0],
		[bends[15].x,bends[15].y,1.8],
		[bends[18].x,bends[18].y,2.0]
	],35.0)
	# The Grand Prix runs at night under floodlights.
	night_race = true
	# The sprint ends after Turn 5.
	sprint_finish = bends[4].y+50
	for flat_points: Array in WATER:
		var ring := PackedVector2Array()
		for k in range(0,flat_points.size(),2): ring.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		water_rings.append(ring)
	find_bridges()

func _init() -> void:
	# Tropical lawns and paving between the city's blocks, with Singapore's white-and-red kerbs.
	grass_color = Color("#4d7342")
	verge_color = Color("#5a7d4c")
	curb_light = Color("#f2f0ea")
	curb_dark = Color("#d91e26")
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	embankment_width = 28.0
	embankment_most = 34.0
	# The escape roads are painted asphalt.
	runoff_paved = true
	# The real footbridges over the lap are built in build_landmarks.
	shared_footbridges = false

# The spectators stand where the Circuit Park Map shows them (build_spectator_areas), not at
# trackside.gd's generic places beside the braking zones.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

func adjust_centreline(count: int) -> void:
	ease_points(count,POINTS,EASED)

var water_rings: Array[PackedVector2Array] = []
var water_bounds: Array[Rect2] = []
const SHORE_CELL := 48.0
const SHORE_REACH := 40.0
var shore_cells := {}
var water_edge_cells := {}
var pure_water_cells := {}

func index_shore() -> void:
	shore_cells.clear()
	water_bounds.clear()
	water_edge_cells.clear()
	pure_water_cells.clear()
	for ring in water_rings:
		if ring.is_empty(): continue
		var bounds := Rect2(ring[0],Vector2.ZERO)
		for p in ring: bounds = bounds.expand(p)
		water_bounds.append(bounds.grow(0.01))
		for k in range(ring.size()):
			var a := ring[k]
			var b := ring[(k+1)%ring.size()]
			var low := Vector2i(((a.min(b)-Vector2.ONE*SHORE_REACH)/SHORE_CELL).floor())
			var high := Vector2i(((a.max(b)+Vector2.ONE*SHORE_REACH)/SHORE_CELL).floor())
			for x in range(low.x,high.x+1):
				for z in range(low.y,high.y+1):
					var key := Vector2i(x,z)
					if not shore_cells.has(key): shore_cells[key] = []
					shore_cells[key].append([a,b])
			var elow := Vector2i((a.min(b)/SHORE_CELL).floor())
			var ehigh := Vector2i((a.max(b)/SHORE_CELL).floor())
			for x in range(elow.x,ehigh.x+1):
				for z in range(elow.y,ehigh.y+1):
					water_edge_cells[Vector2i(x,z)] = true

func _raw_in_water(at: Vector2) -> bool:
	for i in range(water_rings.size()):
		if not water_bounds[i].has_point(at): continue
		if Geometry2D.is_point_in_polygon(at,water_rings[i]): return true
	return false

func in_water(at: Vector2) -> bool:
	if water_rings.is_empty(): return false
	if shore_cells.is_empty(): index_shore()
	var key := Vector2i((at/SHORE_CELL).floor())
	if water_edge_cells.has(key):
		return _raw_in_water(at)
	if pure_water_cells.has(key):
		return pure_water_cells[key]
	var inside := _raw_in_water((Vector2(key)+Vector2(0.5,0.5))*SHORE_CELL)
	pure_water_cells[key] = inside
	return inside

# Distance in metres from a ground point to the nearest water's edge, up to SHORE_REACH.
func shore_distance(at: Vector2) -> float:
	if shore_cells.is_empty() and not water_rings.is_empty(): index_shore()
	var best := SHORE_REACH
	var key := Vector2i((at/SHORE_CELL).floor())
	if not shore_cells.has(key): return best
	for edge: Array in shore_cells[key]:
		best = minf(best,at.distance_to(Geometry2D.get_closest_point_to_segment(at,edge[0],edge[1])))
	return best

# The city lies level just below the road. At the water the ground slopes down through the
# water's level at the mapped edge, as along the promenades, to a bed below it. The water lies
# WATER_BELOW metres below the road; its real level was not checked.
const GROUND_BELOW := 0.35
const WATER_BELOW := 3.0
const SHORE_GRADE := 0.3
const WATER_BED := -3.0
# The water runs on this far past the edge of the ground, where the land beyond rises from it.
const WATER_REACH := 320.0
# Heights are measured from the start line's road, which the level road keeps all round the lap.
func water_level() -> float:
	return centres[0].y-WATER_BELOW

func build_rolling_heights() -> void:
	var level := water_level()
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var land := centres[0].y-GROUND_BELOW
			var distance := shore_distance(at)
			var shore := -distance if in_water(at) else distance
			hill_heights[z*hill_columns+x] = minf(land,level+maxf(shore*SHORE_GRADE,WATER_BED))
	apply_dem_hills()

# The shared terrain blend, measured from the land's level, for inland ground well clear of Marina
# Bay: water and the reclaimed bayside stay flat.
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
				var lim := p.y+maxf(0.0,d-clearance)*terrain_clearance_grade-GROUND_BELOW
				if lim<ceiling[k]: ceiling[k] = lim
	var base_land := centres[0].y-GROUND_BELOW
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var w_road := smoothstep(55.0,165.0,road_dist[k])
			if w_road<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			if in_water(at): continue
			var w_shore := smoothstep(32.0,SHORE_REACH,shore_distance(at))
			if w_shore<=0.0: continue
			var dem_y := base_land+sample_dem(at/plan_scale)
			var blended := lerpf(hill_heights[k],dem_y,w_road*w_shore)
			hill_heights[k] = minf(blended,ceiling[k])

# Where the road crosses the water, at the mouth of the Singapore River and on the Esplanade
# Bridge, it runs on a concrete deck out to its walls, DECK_DEPTH metres deep, on piers about
# PIER_SPACING metres apart. bridges holds the stretches of the lap, as stations [from, to], where
# the ground beyond both walls lies under the water.
var bridges: Array[Vector2] = []
const DECK_EDGE := WALL+0.8
const DECK_DEPTH := 1.4
const PIER_SPACING := 30.0
func find_bridges() -> void:
	var from := -1.0
	for i in range(centres.size()):
		var s := i*STEP
		var over := in_water(flat(road(s,-(DECK_EDGE+3.0)))) and in_water(flat(road(s,DECK_EDGE+3.0)))
		if over and from<0.0: from = s
		elif not over and from>=0.0:
			if s-from>=12.0: bridges.append(Vector2(from-8.0,s+8.0))
			from = -1.0

func on_bridge(s: float) -> bool:
	var at := fposmod(s,length_m)
	for span in bridges:
		if at>=span.x and at<=span.y: return true
	return false

# The bridges build their own deck and sides.
func shoulder_skipped(s: float) -> bool:
	return on_bridge(s)

func build_ground() -> void:
	super.build_ground()
	if bridges.is_empty(): return
	var faces := PackedVector3Array()
	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	deck.set_material(material(Color("#9a9b95")))
	var sides := SurfaceTool.new()
	sides.begin(Mesh.PRIMITIVE_TRIANGLES)
	sides.set_material(material(Color("#d3cfc4")))
	var concrete := material(Color("#c6c2b8"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for span in bridges:
		var s := span.x
		var since_pier := PIER_SPACING*0.5
		while s<span.y:
			var end := minf(s+STEP,span.y)
			# The deck carries the cars across its whole width.
			faces.append_array(PackedVector3Array([road(s,-DECK_EDGE),road(end,-DECK_EDGE),road(s,DECK_EDGE),
				road(s,DECK_EDGE),road(end,-DECK_EDGE),road(end,DECK_EDGE)]))
			for side: float in [-1.0,1.0]:
				var inner := road(s,side*edge_at(s,side))+Vector3.DOWN*0.015
				var end_inner := road(end,side*edge_at(end,side))+Vector3.DOWN*0.015
				var edge := road(s,side*DECK_EDGE)
				var end_edge := road(end,side*DECK_EDGE)
				add_quad(deck,inner,edge,end_inner,end_edge)
				add_quad(sides,edge,edge+Vector3.DOWN*DECK_DEPTH,end_edge,end_edge+Vector3.DOWN*DECK_DEPTH)
			# The deck's underside.
			add_quad(sides,road(s,-DECK_EDGE)+Vector3.DOWN*DECK_DEPTH,road(s,DECK_EDGE)+Vector3.DOWN*DECK_DEPTH,
				road(end,-DECK_EDGE)+Vector3.DOWN*DECK_DEPTH,road(end,DECK_EDGE)+Vector3.DOWN*DECK_DEPTH)
			since_pier += end-s
			if since_pier>=PIER_SPACING and span.y-s>PIER_SPACING*0.5:
				since_pier = 0.0
				var ahead := direction(s)
				var turn := Basis.looking_at(Vector3(ahead.x,0,ahead.z).normalized(),Vector3.UP)
				for lane: float in [-DECK_EDGE*0.6,DECK_EDGE*0.6]:
					var top := road(s,lane)+Vector3.DOWN*DECK_DEPTH
					var foot := forest_floor(top)
					scenery.add_box(Vector3(2.6,top.y-foot.y+0.5,2.6),Transform3D(turn,(top+foot)*0.5),concrete,shade)
			s = end
	add_ground_mesh(deck)
	sides.generate_normals()
	var item := MeshInstance3D.new()
	item.name = "BridgeSides"
	item.mesh = sides.commit()
	add_child(item)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)

# Paved escape roads beyond the heavy braking zones of Turns 1, 7, 14 and 16.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 6, 13, 15]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func runoff_paved_at(_s: float) -> bool:
	return true

# Marina Bay's painted street-circuit run-off aprons: teal-blue asphalt with red-and-white stripes.
const APRON_BLUE := Color("#1e5b73")
const APRON_RED := Color("#c9242b")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	for i in [0, 6, 13, 15]:
		if at>=bends[i].x-14 and at<=bends[i].y+12:
			return APRON_RED if posmod(floori(at/7.0),3)==0 else APRON_BLUE
	return super.runoff_color_at(s)

# No trees on Zone 1's paved event ground outside Turns 1 to 4, where the hospitality stands.
func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+230 or s>length_m-260 or (side>0.0 and s<LINE+600) or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	return not in_water(at) and shore_distance(at)>4.0 and not in_building(at,4.0) and not on_seats(at) and not on_padang(at)

func on_dry_ground(location: Vector3) -> bool:
	return not in_water(flat(location))

func mast_allowed(base: Vector3) -> bool:
	return super.mast_allowed(base) and not in_water(flat(base))

func town_allowed(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	# Keep the pit precinct, Flyer, Padang and the parks of the Circuit Park Map clear of
	# procedural city blocks.
	var plan := at/plan_scale
	if plan.x > -340 or Rect2(-1430,-175,355,326).has_point(plan) or in_park(at): return false
	return not in_water(at) and shore_distance(at)>30.0 and not in_building(at,8.0)

# Concrete walls stand where the tyre walls would on a permanent circuit.
# Retained street lanes either side of the Civic District. Leave the
# expansion joints and racing kerbs on the bridge decks unobstructed.
func build_road() -> void:
	for j in [4,6,8,13]:
		var start := int(bends[j].y+22)
		for s in range(start,int(bends[j+1].x-14),12):
			if on_bridge(s): continue
			for lane: float in [-2.9,2.9]:
				ribbon(s,s+3,lane-0.06,lane+0.06,0.022,Color("#c8c5b8"),Pavement.MARKING)
			if (s-start)%60==0:
				var lane := 5.1 if j%2==0 else -5.1
				ribbon(s,s+0.78,lane-0.38,lane+0.38,0.019,Color("#373a3b"),Pavement.APRON)
				for k in range(4):
					ribbon(s+0.12+k*0.16,s+0.18+k*0.16,lane-0.3,lane+0.3,0.022,Color("#636561"),Pavement.APRON)
	super.build_road()

func build_barriers() -> void:
	pass

# SkyPark is one projecting deck across the three mapped hotel towers.
# Keep it in their facade batch, with an unwindowed belly and a pale rim.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	if underside==193 and colour==FACADES[9]:
		# A neighbouring tower may share this cell and needs facade seeds in UV2.
		var key := Vector2i((outline[0]/BUILDING_CELL).floor())
		if not surfaces.has(key):
			var batch := SurfaceTool.new()
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
			batch.set_uv2(Vector2.ZERO)
			surfaces[key] = batch
		add_canopy(surfaces,outline,191,12,Color("#5b6b78"))
		add_canopy(surfaces,outline,203,4,Color("#e4dfce"))
		return
	super.add_building(surfaces,outline,height,underside,colour,number)

func build_scenery() -> void:
	build_start_bridge("S I N G A P O R E")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	build_water()
	build_buildings(Map.FOOTPRINTS.filter(func(item: Array) -> bool: return item[2]!=ESPLANADE),FACADES)
	build_esplanade()
	build_flyer()
	build_landmarks()
	taken_ground.append_array(building_rects)
	# Pit garages on the left of the start straight.
	build_pit_garages(Color("#e10600"))
	build_stands()
	build_hospitality()
	build_padang()
	build_parks()
	# A screen on the inside of Turn 1, behind the Pit Exit Grandstand, faces back down the start
	# straight to the Pit and Super Pit grandstands.
	build_big_screen(bends[0].x-42.0,-outside_of(bends[0])*40.0)
	build_spectator_areas()
	# Low blocks fill the few gaps the map leaves, and the towers of the city stand beyond.
	var city := Town.new(self,2008)
	city.wall_colours = [Color("#ecebe6"),Color("#e6dcc6"),Color("#c9cbcc"),Color("#d8c9a8")]
	city.pitched_share = 0.08
	city.empty_share = 0.78
	city.floors = Vector2i(3,10)
	city.tall_share = 0.08
	city.tall_floors = Vector2i(20,40)
	city.build()
	city.skyline(200.0,100.0,200.0,1800.0,45,30.0,150.0)
	# Tropical rain trees, palms and the gardens round the bay.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2008
	tree_mix = {"broadleaf":0.55,"palm":0.45}
	build_forest(rng,520)

# Seating from the official Circuit Park Map (singaporegp.sg, for the 2027 race, dated 15 Oct
# 2026), placed by lap distance (metres after the start line) on the driver's side (-1 left, 1
# right), with the front of the seats this many metres from the centreline. The map is not drawn
# to scale: each stand is placed at its corner and side, and its length is read against the
# corners on either side. Rows follow each stand's size on the map.
# https://storage.singaporegp.sg/web/2026/circuit-park-map/circuit-park-map.jpg
# [name, from, to, side, front, rows]
const STANDS := [
	["Super Pit",-174.0,-37.0,1.0,20.0,27],
	["Pit",-37.0,100.0,1.0,20.0,27],
	["Turn 1",141.0,232.0,1.0,24.0,21],
	# Round the outside of Turn 1, facing Turn 2.
	["Turn 2",248.0,325.0,1.0,22.0,18],
	# On the inside of Turn 1, between the track and the pit exit road. The game's pit lane
	# rejoins at 200 m, so the stand starts where it ends.
	["Pit Exit",190.0,245.0,-1.0,20.0,14],
	# In the infield, on the outside of Turn 2 and beside the run from Turn 3 to Turn 4.
	["Chicane @ Turn 2",310.0,385.0,-1.0,20.0,16],
	["Republic",735.0,815.0,1.0,20.0,18],
	["Raffles",835.0,895.0,-1.0,20.0,14],
	# On Nicoll Highway, from Turn 7's exit, with the Civilian War Memorial (at 1726 m, 97 m
	# out) behind its Turn 8 end. The Esplanade MRT entrance cuts its first few metres.
	["Stamford",1670.0,1750.0,1.0,20.0,22],
	# On the Padang side of St Andrew's Road: A after Turn 9, B before Turn 10.
	["Padang A",2140.0,2220.0,-1.0,20.0,20],
	["Padang B",2320.0,2405.0,-1.0,20.0,22],
	# At Empress Place, from Turn 11 to Turn 12.
	["Empress",2680.0,2770.0,1.0,20.0,18],
	# On Esplanade Drive, braking for Turn 14.
	["Connaught",3300.0,3435.0,-1.0,20.0,18],
	["Bayfront",4215.0,4285.0,1.0,20.0,14],
	# On the bay side. The map draws it about 1.8 times as long as Skyline and deeper; Bayfront
	# before it leaves room for about 1.6 times. The bay makes it shallower where it comes near.
	["Promenade",4290.0,4400.0,1.0,19.5,16],
	# Between the road and the Singapore Flyer, ending where the pit lane leaves the road.
	["Skyline",4345.0,4415.0,-1.0,20.0,12],
	# On the outside of Turn 18.
	["Marina Bay",4560.0,4625.0,1.0,20.0,14]
]
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Dressing := preload("res://src/tracks/dressing.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const ROW_DEPTH := 0.8
const STAND_RED := Color("#d71f26")
var seating: Array[Rect2] = []
# The bays of the stands, filed by SEAT_CELL square, so that no tree stands on them.
const SEAT_CELL := 64.0
var seat_cells := {}
func build_stands() -> void:
	var atlas := Tribune.new(STAND_RED)
	var open := Terraces.new(self,atlas.mat,STAND_RED)
	for stand: Array in STANDS:
		var from: float = stand[1]
		var to: float = stand[2]
		var side: float = stand[3]
		var front: float = stand[4]
		for run: Array in stand_runs(from,to,side,front,stand[5]*ROW_DEPTH):
			open.bank(run)
		crowd_spots.append(forest_floor(road(LINE+(from+to)*0.5,side*(front+8.0)))+Vector3.UP*4.0)
	if open.bays.is_empty(): return
	open.finish("Stands")
	for bay in open.bays: reserve(bay)

# Keeps a piece of spectator ground, in ground metres, free of trees, town blocks and the
# trackside pieces built after it.
func reserve(rect: Rect2) -> void:
	seating.append(rect)
	taken_ground.append(rect)
	for z in range(floori(rect.position.y/SEAT_CELL),floori(rect.end.y/SEAT_CELL)+1):
		for x in range(floori(rect.position.x/SEAT_CELL),floori(rect.end.x/SEAT_CELL)+1):
			if not seat_cells.has(Vector2i(x,z)): seat_cells[Vector2i(x,z)] = []
			seat_cells[Vector2i(x,z)].append(rect)

# Hospitality from the Circuit Park Map: low glass-fronted suites and lounges, placed like the
# stands by lap distance and side, front metres from the centreline and depth metres deep, height
# metres tall. Sections that would stand on the road, water, buildings or seats are left out.
# [name, from, to, side, front, depth, height]
const HOSPITALITY := [
	# On the right of the straight after Turn 19, before the Super Pit Grandstand.
	["Twenty3",-240.0,-185.0,1.0,22.0,14.0,7.0],
	# Behind the Super Pit and Pit grandstands.
	["Pit Straight Sky Suite",-150.0,85.0,1.0,44.0,10.0,9.0],
	# Behind the Turn 1 and Turn 2 grandstands.
	["Turn 1 Sky Suite",150.0,230.0,1.0,44.0,9.0,8.0],
	["Turn 2 Sky Suite",255.0,320.0,1.0,40.0,9.0,8.0],
	# The Green Room, Lounge @ Turn 3 and Lounge Plus, outside the run from Turn 2 to Turn 3.
	["Lounge @ Turn 3",335.0,420.0,1.0,26.0,22.0,8.0],
	# Outside Turn 3's exit.
	["Observ@3",445.0,490.0,1.0,24.0,16.0,7.0]
]
const SUITE_BLUE := Color("#1f2a5c")
func build_hospitality() -> void:
	var glass := night_material(Color("#2c3e66"),Color("#ffe3b0"))
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for item: Array in HOSPITALITY:
		var from: float = item[1]
		var to: float = item[2]
		var side: float = item[3]
		var front: float = item[4]
		var depth: float = item[5]
		var height: float = item[6]
		var count := maxi(1,ceili((to-from)/10.0))
		var last := []
		for i in count+1:
			var s := LINE+lerpf(from,to,float(i)/count)
			var near := road(s,side*front)
			var far := road(s,side*(front+depth))
			var fits := stand_ground(near,BARRIER+2.0) and stand_ground(far,BARRIER+4.0) and not on_seats(flat(near)) and not on_seats(flat(far))
			if not fits:
				last = []
				continue
			if not last.is_empty():
				var n0: Vector3 = last[0]
				var f0: Vector3 = last[1]
				var along := Vector3(near.x-n0.x,0,near.z-n0.z)
				# A right-handed frame: +X away from the road, +Z along it either way.
				var ahead := along.normalized()
				var out := Vector3.UP.cross(ahead).normalized()
				if out.dot(f0-n0)<0.0:
					ahead = -ahead
					out = -out
				var basis := Basis(out,Vector3.UP,ahead)
				var foot := minf(minf(forest_floor(n0).y,forest_floor(f0).y),minf(forest_floor(near).y,forest_floor(far).y))
				var middle := (n0+f0+near+far)*0.25
				middle.y = foot
				var length := along.length()+0.3
				scenery.add_box(Vector3(depth,height+0.5,length),Transform3D(basis,middle+Vector3.UP*(height*0.5-0.25)),paint,shade,true,SUITE_BLUE)
				# The glazed front facing the track, lit at night, and a pale roof edge.
				scenery.add_box(Vector3(0.12,height*0.45,length),Transform3D(basis,middle+out*(-depth*0.5-0.06)+Vector3.UP*height*0.6),glass,shade)
				scenery.add_box(Vector3(depth+0.6,0.4,length),Transform3D(basis,middle+Vector3.UP*(height+0.2)),paint,shade,false,Color("#e4e6e8"))
				var rect := Rect2(flat(n0),Vector2.ZERO)
				for point: Vector3 in [f0,near,far]: rect = rect.expand(flat(point))
				reserve(rect.grow(1.0))
			last = [near,far]

# Viewing ground from the Circuit Park Map. Low decks just behind the wall, at [name, from, to,
# side, rail colour]: two wheelchair platforms in front of a grandstand, and a viewing platform
# where the bay comes too close for a standing crowd. Elsewhere spectators stand behind the wall
# where the map marks viewing platforms, at [from, to, side].
const PLATFORMS := [
	# At the near end of the Turn 1 Grandstand.
	["Turn 1 Platform",150.0,182.0,1.0,Color("#f28c28")],
	# In front of the Turn 12 end of the Empress Grandstand.
	["Empress Platform",2725.0,2762.0,1.0,Color("#f28c28")],
	# On the bay side after the Promenade Grandstand, toward Turn 18.
	["Bayside viewing",4405.0,4500.0,1.0,Color("#c5c8cc")]
]
const VIEWING := [
	# Zone 1, on the right of the run from Turn 4 to Turn 5, before the Republic Grandstand.
	[620.0,730.0,1.0],
	# War Memorial Park beside Nicoll Highway, on the right from the Stamford Grandstand to Turn 8.
	[1755.0,1840.0,1.0],
	# War Memorial Park, on the right from Turn 8 toward Turn 9.
	[1875.0,2030.0,1.0],
	# Esplanade Park and the river bank, on the left from Turn 11 to Turn 12.
	[2630.0,2760.0,-1.0],
	# The Esplanade's waterfront, on the right of Esplanade Drive from the end of the Esplanade
	# Bridge to Turn 14, opposite the Connaught Grandstand.
	[3205.0,3425.0,1.0],
	# Beside Raffles Avenue on the left from Turn 14 toward Turn 15, opposite the Esplanade.
	[3500.0,3650.0,-1.0],
	# Zone 2 round the Singapore Flyer, on the left before Turn 16, and from Turn 17 past its exit.
	[4100.0,4160.0,-1.0],
	[4235.0,4330.0,-1.0]
]
const PLATFORM_NEAR := 14.0
const PLATFORM_FAR := 19.0
const PLATFORM_RISE := 1.0
func build_spectator_areas() -> void:
	var dressing := Dressing.new(self)
	var fans := RandomNumberGenerator.new()
	fans.seed = 2023
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for item: Array in PLATFORMS:
		var side: float = item[3]
		var s: float = LINE+item[1]
		while s<LINE+item[2]:
			var middle := road(s+3.0,side*(PLATFORM_NEAR+PLATFORM_FAR)*0.5)
			var plan := flat(middle)
			if clear_of_road(middle,PLATFORM_NEAR) and not in_water(plan) and not in_building(plan,1.0) and not in_pits(middle,2.0):
				var out := across(s+3.0)*side
				var along := out.cross(Vector3.UP).normalized()
				var basis := Basis(out,Vector3.UP,along)
				var foot := forest_floor(middle)
				scenery.add_box(Vector3(PLATFORM_FAR-PLATFORM_NEAR,PLATFORM_RISE,6.2),Transform3D(basis,foot+Vector3.UP*PLATFORM_RISE*0.5),paint,shade,true,Color("#9ca2a7"))
				scenery.add_box(Vector3(0.08,1.0,6.2),Transform3D(basis,foot-out*(PLATFORM_FAR-PLATFORM_NEAR)*0.5+Vector3.UP*(PLATFORM_RISE+0.5)),paint,shade,false,item[4])
				for lane in [PLATFORM_NEAR+1.2,PLATFORM_NEAR+2.7,PLATFORM_NEAR+4.2]:
					var at := s
					while at<s+6.0:
						if fans.randf()<0.7:
							var spot := dressing.frame(at+fans.randf_range(-0.2,0.2),side*lane)
							spot.origin.y = foot.y+PLATFORM_RISE
							var look := Basis(Vector3.UP,PI*0.5+fans.randf_range(-0.4,0.4))
							scenery.add(dressing.person,Transform3D(spot.basis*look.scaled(Vector3(1,fans.randf_range(0.9,1.08),1)),spot.origin),dressing.people,
								GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[fans.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,420.0,true)
						at += 0.9
				var rect := Rect2(flat(road(s,side*PLATFORM_NEAR)),Vector2.ZERO)
				for point: Vector3 in [road(s,side*PLATFORM_FAR),road(s+6.0,side*PLATFORM_NEAR),road(s+6.0,side*PLATFORM_FAR)]:
					rect = rect.expand(flat(point))
				reserve(rect.grow(0.5))
			s += 6.0
		crowd_spots.append(forest_floor(road((LINE+item[1]+LINE+item[2])*0.5,side*16.5))+Vector3.UP*3.0)
	build_jubilee(dressing,fans)
	dressing.mark_taken()
	for item: Array in VIEWING:
		var side: float = item[2]
		dressing.crowd_line(LINE+item[0],LINE+item[1],side,fans,tree_allowed)
		var s: float = LINE+item[0]
		while s<LINE+item[1]:
			var rect := Rect2(flat(road(s,side*(BARRIER+4.0))),Vector2.ZERO)
			for point: Vector3 in [road(s,side*(BARRIER+13.0)),road(s+8.0,side*(BARRIER+4.0)),road(s+8.0,side*(BARRIER+13.0))]:
				rect = rect.expand(flat(point))
			reserve(rect)
			s += 8.0
		crowd_spots.append(forest_floor(road(LINE+(item[0]+item[1])*0.5,side*(BARRIER+8.0)))+Vector3.UP*3.0)

# Jubilee Bridge: the footbridge beside the Esplanade Bridge on the bay side, from One Fullerton
# to the Esplanade, which the Circuit Park Map marks as a viewing platform. Its deck runs
# JUBILEE_NEAR to JUBILEE_FAR metres to the right of the centreline, JUBILEE_RISE metres above
# the road, from JUBILEE_FROM to JUBILEE_TO metres after the start line, over the water and a few
# metres onto the banks, on piers PIER_SPACING metres apart, with spectators at its road-side rail.
const JUBILEE_NEAR := 30.0
const JUBILEE_FAR := 36.0
const JUBILEE_RISE := 0.6
const JUBILEE_FROM := 2930.0
const JUBILEE_TO := 3225.0
const JUBILEE_PIECE := 6.0
func build_jubilee(dressing, fans: RandomNumberGenerator) -> void:
	var paint := material(Color.WHITE)
	var glow := night_material(Color("#eef2f5"),Color("#d8eeff"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var width := JUBILEE_FAR-JUBILEE_NEAR
	var since_pier := PIER_SPACING
	var s := LINE+JUBILEE_FROM
	while s<LINE+JUBILEE_TO:
		var middle := road(s+JUBILEE_PIECE*0.5,(JUBILEE_NEAR+JUBILEE_FAR)*0.5)
		var plan := flat(middle)
		if (in_water(plan) or shore_distance(plan)<JUBILEE_PIECE) and not in_building(plan,1.0):
			var out := across(s+JUBILEE_PIECE*0.5)
			var along := out.cross(Vector3.UP).normalized()
			var basis := Basis(out,Vector3.UP,along)
			var deck := middle.y+JUBILEE_RISE
			var centre := Vector3(middle.x,deck-0.3,middle.z)
			scenery.add_box(Vector3(width,0.6,JUBILEE_PIECE+0.2),Transform3D(basis,centre),paint,shade,true,Color("#c9ccc8"))
			# Rails along both edges, the road-side one lit at night.
			scenery.add_box(Vector3(0.1,1.1,JUBILEE_PIECE+0.2),Transform3D(basis,centre-out*(width*0.5-0.05)+Vector3.UP*0.85),glow,shade)
			scenery.add_box(Vector3(0.1,1.1,JUBILEE_PIECE+0.2),Transform3D(basis,centre+out*(width*0.5-0.05)+Vector3.UP*0.85),paint,shade,false,Color("#e8e4da"))
			since_pier += JUBILEE_PIECE
			if since_pier>=PIER_SPACING and in_water(plan):
				since_pier = 0.0
				var foot := forest_floor(middle)
				var height := deck-0.6-foot.y
				if height>0.5:
					scenery.add_box(Vector3(1.4,height,1.4),Transform3D(basis,Vector3(middle.x,foot.y+height*0.5,middle.z)),paint,shade,true,Color("#c6c2b8"))
			# Two loose rows of spectators at the road-side rail, facing the track.
			for lane: float in [JUBILEE_NEAR+0.8,JUBILEE_NEAR+2.0]:
				var at := s
				while at<s+JUBILEE_PIECE:
					if fans.randf()<0.6:
						var spot: Transform3D = dressing.frame(at+fans.randf_range(-0.2,0.2),lane)
						spot.origin.y = deck
						var look := Basis(Vector3.UP,PI*0.5+fans.randf_range(-0.4,0.4))
						scenery.add(dressing.person,Transform3D(spot.basis*look.scaled(Vector3(1,fans.randf_range(0.9,1.08),1)),spot.origin),dressing.people,
							GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[fans.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,420.0,true)
					at += 0.9
			var rect := Rect2(flat(road(s,JUBILEE_NEAR)),Vector2.ZERO)
			for point: Vector3 in [road(s,JUBILEE_FAR),road(s+JUBILEE_PIECE,JUBILEE_NEAR),road(s+JUBILEE_PIECE,JUBILEE_FAR)]:
				rect = rect.expand(flat(point))
			reserve(rect.grow(0.5))
		s += JUBILEE_PIECE
	crowd_spots.append(road(LINE+(JUBILEE_FROM+JUBILEE_TO)*0.5,JUBILEE_NEAR+1.5)+Vector3.UP*(JUBILEE_RISE+2.0))

func on_seats(at: Vector2) -> bool:
	for bay: Rect2 in seat_cells.get(Vector2i((at/SEAT_CELL).floor()),[]):
		if bay.has_point(at): return true
	return false

# Whether a stand may stand on this ground point: clear of the other parts of the lap by margin,
# of the water, the buildings and the pits.
func stand_ground(at: Vector3, margin: float) -> bool:
	var plan := flat(at)
	return clear_of_road(at,margin) and not in_water(plan) and shore_distance(plan)>2.0 and not in_building(plan,2.0) and not in_pits(at,2.0)

# Cross sections in plan metres about every 12 m from lap distance from to to, front metres out on
# one side and depth metres deep, as runs of neighbouring sections. A section is made shallower
# where the water, a building or another part of the lap lies behind it, and left out where its
# front would stand on them.
func stand_runs(from: float, to: float, side: float, front: float, depth: float) -> Array:
	var runs := []
	var run := []
	var count := maxi(1,ceili((to-from)/12.0))
	for i in count+1:
		var s := LINE+lerpf(from,to,float(i)/count)
		var near := road(s,side*front)
		var reach := depth
		while reach>6.0 and not stand_ground(road(s,side*(front+reach)),BARRIER+4.0): reach -= 2.0
		if not stand_ground(near,BARRIER+2.0) or not stand_ground(road(s,side*(front+reach)),BARRIER+4.0):
			if run.size()>1: runs.append(run)
			run = []
			continue
		var rear := road(s,side*(front+reach))
		run.append([near.x/plan_scale,near.z/plan_scale,rear.x/plan_scale,rear.z/plan_scale])
	if run.size()>1: runs.append(run)
	return runs

# The Padang: an open lawn between St Andrew's Road and Connaught Drive, on the driver's left from
# Turn 9 to Turn 10, with no trees on it. It reaches back from the road to PADANG_DEPTH metres,
# and stops PADANG_CLEAR metres short of Esplanade Drive, where Esplanade Park's trees stand.
const PADANG_FROM := 2095.0
const PADANG_TO := 2440.0
const PADANG_DEPTH := 170.0
const PADANG_CLEAR := 70.0
var padang := PackedVector2Array()
func build_padang() -> void:
	padang = ground_strip(PADANG_FROM,PADANG_TO,-1.0,PADANG_DEPTH,PADANG_CLEAR)

func on_padang(at: Vector2) -> bool:
	return padang.size()>2 and Geometry2D.is_point_in_polygon(at,padang)

# The ground on one side from lap distance from to to, from 14 m out to depth metres, or less where
# it would come within clear metres of another part of the lap, as an outline in ground metres.
func ground_strip(from: float, to: float, side: float, depth: float, clear: float) -> PackedVector2Array:
	var near := PackedVector2Array()
	var far := PackedVector2Array()
	var s := from
	while s<=to:
		var lane := depth
		while lane>30.0 and not clear_of_road(road(LINE+s,side*lane),clear): lane -= 4.0
		near.append(flat(road(LINE+s,side*14.0)))
		far.append(flat(road(LINE+s,side*lane)))
		s += 12.0
	far.reverse()
	return near+far

# Open spectator ground on the Circuit Park Map where the town's filler blocks must not stand, at
# [from, to, side, depth]: War Memorial Park on the inside of Turn 8, along Nicoll Highway and
# Stamford Road; Empress Place behind the Empress Grandstand; and the open land on the bay side of
# Raffles Avenue from Turn 15 to Turn 16. Trees may still grow there.
const PARKS := [
	[1665.0,1845.0,1.0,140.0],
	[1866.0,2040.0,1.0,140.0],
	[2672.0,2780.0,1.0,110.0],
	[3730.0,4160.0,1.0,150.0]
]
const PARK_CLEAR := 12.0
var parks: Array[PackedVector2Array] = []
func build_parks() -> void:
	parks.clear()
	for park: Array in PARKS:
		parks.append(ground_strip(park[0],park[1],park[2],park[3],PARK_CLEAR))

func in_park(at: Vector2) -> bool:
	for outline in parks:
		if outline.size()>2 and Geometry2D.is_point_in_polygon(at,outline): return true
	return false

# Marina Bay and the river, a little below the road, in squares cut to the mapped water's edge
# so their small waves have vertices to move.
func build_water() -> void:
	var level := water_level()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ground := Rect2(Vector2(ground_centre.x,ground_centre.z)-Vector2(ground_size.x,ground_size.z)*0.5,Vector2(ground_size.x,ground_size.z))
	const CELL := 16.0
	for ring in water_rings:
		var box := Rect2(ring[0],Vector2.ZERO)
		for point in ring: box = box.expand(point)
		box = box.intersection(ground.grow(WATER_REACH))
		for row in range(ceili(box.size.y/CELL)):
			for column in range(ceili(box.size.x/CELL)):
				var corner := box.position+Vector2(column,row)*CELL
				var square := PackedVector2Array([corner,corner+Vector2(CELL,0),corner+Vector2(CELL,CELL),corner+Vector2(0,CELL)])
				for piece in Geometry2D.intersect_polygons(square,ring):
					if Geometry2D.is_polygon_clockwise(piece): continue
					for index in Geometry2D.triangulate_polygon(piece):
						surface.set_normal(Vector3.UP)
						surface.add_vertex(Vector3(piece[index].x,level,piece[index].y))
	var water := MeshInstance3D.new()
	water.name = "MarinaBay"
	water.mesh = surface.commit()
	water.material_override = water_material(Color("#2f6474"))
	add_child(water)

# The Esplanade's concert hall and theatre: two domes over their mapped outlines, each as long
# and wide as its outline and as tall as the map gives it, clad in pale aluminium sunshades that
# glow faintly at night.
func build_esplanade() -> void:
	var cladding := night_material(Color.WHITE,Color("#ffe4b1"))
	cladding.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	# Stagger alternating rings to pick out triangular sunshades. Both
	# halls share the unit shell and scale to their own mapped ellipses.
	var panels := SurfaceTool.new()
	panels.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for ring in 11:
		var row := PackedVector3Array()
		var latitude := ring*PI/20.0
		for i in 32:
			var angle := (i+0.5*(ring%2))*TAU/32.0
			row.append(Vector3(cos(latitude)*cos(angle),sin(latitude),cos(latitude)*sin(angle)))
		if ring>0:
			for i in 32:
				var j := (i+1)%32
				var k := i if ring%2 else j
				var points := [previous[i],previous[j],row[k],row[i],row[j],previous[j if ring%2 else i]]
				for v in (3 if ring==10 else 6):
					var p: Vector3 = points[v]
					panels.set_normal(p)
					panels.set_color(Color("#dfc79b") if v<3 else Color("#ab9e88"))
					panels.add_vertex(p)
		previous = row
	var shell := panels.commit()
	for item: Array in Map.FOOTPRINTS:
		if item[2]!=ESPLANADE: continue
		var flat_points: Array = item[3]
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		var centre := Vector2.ZERO
		for point in outline: centre += point
		centre /= outline.size()
		# The outline's long axis, from the spread of its points.
		var xx := 0.0
		var zz := 0.0
		var xz := 0.0
		for point in outline:
			var d := point-centre
			xx += d.x*d.x
			zz += d.y*d.y
			xz += d.x*d.y
		var angle := 0.5*atan2(2.0*xz,xx-zz)
		var along := Vector2.from_angle(angle)
		var across := along.orthogonal()
		var length := 0.0
		var width := 0.0
		for point in outline:
			length = maxf(length,absf((point-centre).dot(along)))
			width = maxf(width,absf((point-centre).dot(across)))
		var foot := forest_floor(Vector3(centre.x,0,centre.y))
		var dome := MeshInstance3D.new()
		dome.name = "EsplanadeDome"
		dome.mesh = shell
		dome.material_override = cladding
		dome.transform = Transform3D(Basis(Vector3.UP,-angle)*Basis.from_scale(Vector3(length,item[0],width)),foot+Vector3.DOWN*0.6)
		add_child(dome)
		building_outlines.append(outline)
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for point in outline: bounds = bounds.expand(point)
		building_rects.append(bounds)

# The Singapore Flyer: a wheel 150 m across whose top stands 165 m above the ground, on two pairs
# of legs, with 28 capsules round its rim. Its rim is lit at night.
const FLYER_RADIUS := 75.0
const FLYER_HUB := 87.0
func build_flyer() -> void:
	var at := plan_point(FLYER_AT)
	var foot := forest_floor(at)
	# The wheel turns in a plane facing across the bay, toward the middle of the circuit.
	var across := Vector3(ground_centre.x-at.x,0,ground_centre.z-at.z).normalized()
	var axle := Vector3(-across.z,0,across.x)
	var turn := Basis.looking_at(axle,Vector3.UP)
	var hub := foot+Vector3.UP*FLYER_HUB
	var steel := night_material(Color("#d7dde0"),Color("#e8f4ff"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var rim := MeshInstance3D.new()
	rim.name = "FlyerRim"
	var torus := TorusMesh.new()
	torus.inner_radius = FLYER_RADIUS-1.6
	torus.outer_radius = FLYER_RADIUS+1.6
	torus.rings = 72
	torus.ring_segments = 8
	rim.mesh = torus
	rim.material_override = steel
	# A torus lies flat: stand it up in the wheel's plane.
	rim.transform = Transform3D(turn*Basis(Vector3.RIGHT,PI*0.5),hub)
	add_child(rim)
	var grey := material(Color("#a2b3c2"))
	# Spokes from the hub to the rim, and the capsules.
	for k in range(28):
		var angle := TAU*k/28.0
		var out := turn*Vector3(cos(angle),sin(angle),0)
		var spoke := Basis.looking_at(out,turn.z if absf(out.dot(turn.z))<0.9 else Vector3.UP)
		scenery.add_box(Vector3(0.4,0.4,FLYER_RADIUS),Transform3D(spoke,hub+out*FLYER_RADIUS*0.5),grey,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		scenery.add_box(Vector3(4.0,4.0,7.0),Transform3D(turn,hub+out*(FLYER_RADIUS+2.0)),steel,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	scenery.add_box(Vector3(6,6,10),Transform3D(turn,hub),grey,shade)
	# Two pairs of legs from the ground to the hub, splayed along the wheel's plane.
	for side: float in [-1.0,1.0]:
		for lean: float in [-1.0,1.0]:
			var base := foot+turn*Vector3(lean*30.0,0,side*9.0)
			var top := hub+turn*Vector3(0,0,side*4.0)
			var middle := (base+top)*0.5
			var leg := Basis.looking_at((top-base).normalized(),turn.z)
			scenery.add_box(Vector3(2.4,2.4,base.distance_to(top)),Transform3D(leg,middle),grey,shade)
	# The terminal building under the wheel.
	var terminal := block(Vector3(70,12,40),foot+Vector3.UP*5.4,Color("#d9dcd8"))
	terminal.basis = turn
	var bounds := Rect2(Vector2(at.x,at.z)-Vector2(45,45),Vector2(90,90))
	building_outlines.append(PackedVector2Array([bounds.position,bounds.position+Vector2(90,0),bounds.end,bounds.position+Vector2(0,90)]))
	building_rects.append(bounds)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var glow_white := night_material(Color("#eef2f5"),Color("#d8eeff"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_s := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The race control rooms are part of the mapped pit building. Trace the
	# roof line above the garages instead of planting a tower through them.
	var roof := forest_floor(plan_point(Vector2(-18,5)))+Vector3.UP*15.3
	scenery.add_box(Vector3(4,0.8,166*plan_scale),Transform3D(Basis.IDENTITY,roof),glow_white,flat_s)
	# 1. The Civilian War Memorial behind the Stamford Grandstand: four white pillars 67 m tall
	# (National Heritage Board), floodlit at night, at the corners of its mapped base.
	var base: Array = WAR_MEMORIAL
	var middle := Vector2.ZERO
	for k in range(0,base.size(),2): middle += Vector2(base[k],base[k+1])
	middle /= base.size()/2
	var outline := PackedVector2Array()
	for k in range(0,base.size(),2):
		var at := plan_point(Vector2(base[k],base[k+1]))
		outline.append(Vector2(at.x,at.z))
		var corner := middle.lerp(Vector2(base[k],base[k+1]),0.8)
		var foot := forest_floor(plan_point(corner))
		scenery.add_box(Vector3(2.4,WAR_MEMORIAL_HEIGHT,2.4),Transform3D(Basis.IDENTITY,foot+Vector3.UP*(WAR_MEMORIAL_HEIGHT*0.5+0.5)),glow_white,shade)
	# Its plinth, turned with the mapped outline and kept clear of trees and stands.
	var edge := outline[1]-outline[0]
	var plinth := forest_floor(plan_point(middle))
	scenery.add_box(Vector3(edge.length()+2.0,1,(outline[2]-outline[1]).length()+2.0),
		Transform3D(Basis(Vector3.UP,-edge.angle()),plinth+Vector3.UP*0.5),paint,shade,true,Color("#e8e4da"))
	var plinth_rect := Rect2(outline[0],Vector2.ZERO)
	for point in outline: plinth_rect = plinth_rect.expand(point)
	building_outlines.append(outline)
	building_rects.append(plinth_rect.grow(2.0))
	# 2. Anderson Bridge historic white steel arches over the Singapore River mouth (first bridge span).
	if not bridges.is_empty():
		var span := bridges[0]
		var span_len := minf(span.y-span.x-10.0,76.0)
		var mid_s := (span.x+span.y)*0.5
		var mid := road(mid_s)
		var right := across(mid_s)
		var along := direction(mid_s)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var arch_x := WALL+0.6
		var segs := 8
		for side: float in [-1.0,1.0]:
			for k in range(segs):
				var t0 := float(k)/segs
				var t1 := float(k+1)/segs
				var z0 := (t0-0.5)*span_len
				var z1 := (t1-0.5)*span_len
				var y0 := sin(t0*PI)*9.2
				var y1 := sin(t1*PI)*9.2
				var p0 := mid+right*(side*arch_x)+along*z0+Vector3.UP*y0
				var p1 := mid+right*(side*arch_x)+along*z1+Vector3.UP*y1
				var seg_dir := (p1-p0).normalized()
				var seg_basis := Basis.looking_at(seg_dir,Vector3.UP)
				scenery.add_box(Vector3(0.85,1.0,p0.distance_to(p1)+0.35),Transform3D(seg_basis,(p0+p1)*0.5),glow_white,flat_s)
				if k>0 and k<segs:
					scenery.add_box(Vector3(0.45,y0,0.45),Transform3D(basis,mid+right*(side*arch_x)+along*z0+Vector3.UP*(y0*0.5)),paint,flat_s,false,Color("#e8e4da"))
		for k in [2,4,6]:
			var tk := float(k)/segs
			var zk := (tk-0.5)*span_len
			var yk := sin(tk*PI)*9.2
			scenery.add_box(Vector3(arch_x*2.0,0.75,0.75),Transform3D(basis,mid+along*zk+Vector3.UP*yk),glow_white,flat_s)
	# 3. The footbridges over the lap that the Circuit Park Map marks as overpasses: on the start
	# straight before Turn 1, over the run from Turn 4 to Turn 5 by the Paddock Club, on Raffles
	# Boulevard at Gate 2 (Temasek Avenue) and just after Turn 6, and after Turn 17. Each is
	# [station, metres out to the left pier, to the right pier, stripe]; the start straight's
	# spans the pit lane and its garages too.
	var bridge_sites := [
		[LINE+130.0,PIT_EDGE+PIT_GARAGE_DEPTH+2.0,WALL+2.8,Color("#e10600")],
		[LINE+665.0,WALL+2.8,WALL+2.8,Color("#eef2f5")],
		[LINE+1050.0,WALL+2.8,WALL+2.8,Color("#e10600")],
		[bends[5].y+25.0,WALL+2.8,WALL+2.8,Color("#eef2f5")],
		[bends[16].y+6.0,WALL+2.8,WALL+2.8,Color("#e10600")]
	]
	for site: Array in bridge_sites:
		var bs: float = site[0]
		var reach := Vector2(site[1],site[2])
		var stripe_c: Color = site[3]
		if on_bridge(bs): continue
		var mid := road(bs)
		var right := across(bs)
		var along := direction(bs)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var deck_y := mid.y+6.8
		if in_water(flat(mid+right*reach.y)) or in_water(flat(mid-right*reach.x)): continue
		pavement_profile.spans.append(Vector2(bs,1.4))
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*(reach.y if side>0.0 else reach.x))
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.5,ph,2.2),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c5c8cc"))
		var span_len := reach.x+reach.y+1.5
		var tube := night_material(Color("#f4f6f3"),Color("#e3f2ff"))
		scenery.add_box(Vector3(16,0.12,0.35),Transform3D(basis,Vector3(mid.x,deck_y-1.13,mid.z)),tube,flat_s)
		var centre := Vector3(mid.x,deck_y,mid.z)+right*(reach.y-reach.x)*0.5
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,centre),paint,shade,false,Color("#24313d"))
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.7,0.08),Transform3D(basis,centre+along*face),paint,flat_s,false,stripe_c)
	# 4. ArtScience Museum lotus silhouette on the Marina Bay Sands promontory.
	var lotus_at := plan_point(ARTSCIENCE_AT)
	var lotus_foot := forest_floor(lotus_at)
	if not in_water(flat(lotus_foot)):
		scenery.add_box(Vector3(34.0,5.0,34.0),Transform3D(Basis.IDENTITY,lotus_foot+Vector3.UP*2.5),paint,shade,false,Color("#d8dcd8"))
		for k in range(10):
			var angle := TAU*k/10.0
			var height := 24.0 if k%2==0 else 19.0
			var tilt := 0.42 if k%2==0 else 0.52
			var petal_basis := Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,tilt)
			var offset := Basis(Vector3.UP,angle)*Vector3(0.0,height*0.48+4.0,12.0)
			scenery.add_box(Vector3(7.2,height,2.6),Transform3D(petal_basis,lotus_foot+offset),glow_white,flat_s)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The city's towers and housing estates on every side, lowest to the south-east, toward the
	# Singapore Strait, which buildings and the gardens round the bay hide from the circuit.
	return [[100,200,"city",0.8,0.4],[200,330,"city",2.6,0.65],[330,100,"city",1.8,0.55]]
