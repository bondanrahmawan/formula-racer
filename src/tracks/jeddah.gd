extends "res://src/tracks/mapped_city.gd"

# Jeddah Corniche Circuit: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/sa-2021.geojson
# The trace runs anticlockwise. Its first point is moved 206 m up the straight onto the start line,
# which lies 250 m beyond the timing line (the race is 250 m short of 50 laps), located from
# Formula 1 timing position data.
const LAP_METRES := 6174.0
const POINTS := [
	Vector2(0,0), Vector2(0,-229.1), Vector2(-5.36,-238.33), Vector2(-11.62,-241.42),
	Vector2(-45.42,-241.93), Vector2(-52.95,-246.74), Vector2(-59.03,-252.93), Vector2(-62.07,-262.55),
	Vector2(-61.53,-274.35), Vector2(-45.86,-302.6), Vector2(0.47,-364.91), Vector2(6.31,-374.31),
	Vector2(13.71,-394.34), Vector2(23.84,-452.69), Vector2(53.76,-637.54), Vector2(63.35,-673.87),
	Vector2(61.08,-687.69), Vector2(34.35,-710.46), Vector2(22.91,-724.6), Vector2(14.85,-738.41),
	Vector2(7.76,-768.45), Vector2(7.91,-796.02), Vector2(16.83,-826.58), Vector2(29.03,-848.49),
	Vector2(40.22,-859.82), Vector2(72.63,-884.94), Vector2(86.4,-899.97), Vector2(96.32,-917.14),
	Vector2(103.68,-946), Vector2(108.86,-997.23), Vector2(102.66,-1022.86), Vector2(96.6,-1032.92),
	Vector2(81.02,-1054.12), Vector2(73.38,-1065.31), Vector2(68.67,-1076.44), Vector2(70.37,-1099.95),
	Vector2(103.24,-1190.6), Vector2(113.17,-1209.41), Vector2(141.47,-1227.94), Vector2(160.72,-1233.45),
	Vector2(201.86,-1233.95), Vector2(214.36,-1236.02), Vector2(234.06,-1252.08), Vector2(254.73,-1290.14),
	Vector2(271.96,-1320.09), Vector2(301.8,-1361), Vector2(322.08,-1385.8), Vector2(345.83,-1430.32),
	Vector2(359.28,-1461.33), Vector2(370.18,-1497.67), Vector2(413.8,-1640.82), Vector2(465.6,-1827.35),
	Vector2(465.42,-1840.57), Vector2(459.94,-1859.02), Vector2(449.61,-1872.9), Vector2(431.36,-1887.25),
	Vector2(409.41,-1891.11), Vector2(393.18,-1888.68), Vector2(375.82,-1883.92), Vector2(356.66,-1865.91),
	Vector2(340.56,-1837.69), Vector2(332.64,-1810.08), Vector2(330.54,-1786.36), Vector2(343.05,-1721.08),
	Vector2(350.96,-1689.58), Vector2(352,-1647.27), Vector2(349.28,-1621.76), Vector2(341.85,-1587.28),
	Vector2(331.99,-1561.98), Vector2(318.64,-1533.17), Vector2(297.55,-1505.36), Vector2(276.41,-1482.86),
	Vector2(249.08,-1456.6), Vector2(225.21,-1430.57), Vector2(207.86,-1399.02), Vector2(200.4,-1375.95),
	Vector2(194.36,-1358.27), Vector2(183.43,-1347.09), Vector2(169.92,-1338.9), Vector2(151.95,-1335.53),
	Vector2(116.2,-1337.06), Vector2(86.7,-1325.53), Vector2(70.06,-1311.71), Vector2(61.08,-1298.22),
	Vector2(45.68,-1270.46), Vector2(32.76,-1237.16), Vector2(24.91,-1214.22), Vector2(18.28,-1187.81),
	Vector2(13.03,-1159.05), Vector2(12.68,-1120.98), Vector2(20.46,-1047.92), Vector2(23.79,-992.84),
	Vector2(20.12,-948.26), Vector2(12.09,-910.11), Vector2(-1.43,-875.37), Vector2(-10.86,-854.5),
	Vector2(-26.31,-808.08), Vector2(-28.17,-794.02), Vector2(-32.41,-771.73), Vector2(-32.92,-729.36),
	Vector2(-29.91,-701.42), Vector2(-23.48,-670.43), Vector2(-12.17,-622.37), Vector2(-5.7,-586.67),
	Vector2(-3.99,-550.47), Vector2(-7.24,-497.88), Vector2(-15.2,-460.88), Vector2(-26.82,-420.2),
	Vector2(-40.42,-383.95), Vector2(-56.04,-352.04), Vector2(-79.09,-310.21), Vector2(-89.17,-296.38),
	Vector2(-98.39,-283.79), Vector2(-101.77,-270.73), Vector2(-102.58,-256.55), Vector2(-97.76,-239.03),
	Vector2(-90.5,-226.09), Vector2(-72.66,-197.43), Vector2(-65.59,-178.2), Vector2(-61.33,-153.59),
	Vector2(-70.86,-71.77), Vector2(-77.4,-52.03), Vector2(-92.61,-31.84), Vector2(-118.94,-7.24),
	Vector2(-207.22,78.08), Vector2(-230.94,105.58), Vector2(-253.84,138.99), Vector2(-266.58,163.78),
	Vector2(-276.21,186.81), Vector2(-290.08,242.36), Vector2(-294.64,300.73), Vector2(-296.84,336.53),
	Vector2(-298.51,371.1), Vector2(-300.03,414.18), Vector2(-296.02,461.85), Vector2(-286.09,520.01),
	Vector2(-276.4,553.3), Vector2(-263.31,592.32), Vector2(-243.22,641.86), Vector2(-213.36,694.73),
	Vector2(-182.35,735.66), Vector2(-118.21,823.42), Vector2(-98.24,841.06), Vector2(-81.32,842.03),
	Vector2(-64.77,838.06), Vector2(-51.06,826.06), Vector2(-46.44,810.01), Vector2(-34.82,703.87),
	Vector2(-7.48,485.7), Vector2(-2.78,400.11), Vector2(-1.15,328.62)
]
# The pit lane's middle from OpenStreetMap, © OpenStreetMap contributors, ODbL, in the same metres.
const PIT_LANE := [
	Vector2(-18.7,564.5), Vector2(-18.2,488.4), Vector2(-18.0,441.9), Vector2(-22.5,393.1), Vector2(-24.6,369.1), Vector2(-24.9,344.6),
	Vector2(-24.4,338.2), Vector2(-22.6,334.3), Vector2(-20.5,329.8), Vector2(-17.0,323.6), Vector2(-15.1,318.8),
	Vector2(-13.5,312.7), Vector2(-12.4,304.9), Vector2(-12.3,296.8), Vector2(-12.9,-15.9), Vector2(-13.4,-43.1),
	Vector2(-13.4,-70.5), Vector2(-14.2,-105.8), Vector2(-14.0,-127.4), Vector2(-14.0,-186.8), Vector2(-14.3,-192.6),
	Vector2(-15.3,-198.7), Vector2(-17.5,-204.5), Vector2(-20.6,-210.4), Vector2(-25.5,-215.6), Vector2(-33.6,-222.8),
	Vector2(-48.1,-234.3), Vector2(-57.9,-242.9), Vector2(-63.4,-249.1), Vector2(-65.7,-256.7), Vector2(-65.7,-264.1),
	Vector2(-60.4,-275.0)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data; several are flat-out kinks.
const BENDS := [
	[1,3,"TURN 1"], [4,9,"TURN 2"], [10,13,"TURN 3"], [14,16,"TURN 4"],
	[17,24,"TURN 5"], [25,28,"TURN 6"], [29,31,"TURN 7"], [32,35,"TURN 8"],
	[36,39,"TURN 9"], [40,42,"TURN 10"], [43,45,"TURN 11"], [46,48,"TURN 12"],
	[51,62,"TURN 13"], [64,70,"TURN 14"], [72,74,"TURN 15"], [76,79,"TURN 16"],
	[80,83,"TURN 17"], [87,90,"TURN 18"], [91,94,"TURN 19"], [95,100,"TURN 20"],
	[102,110,"TURN 21"], [112,116,"TURN 22"], [117,119,"TURN 23"], [120,122,"TURN 24"],
	[124,129,"TURN 25"], [133,139,"TURN 26"], [141,146,"TURN 27"]
]
const BRAKING := [0, 3, 12, 15, 21, 26]
# Turn 13 is banked at 12 degrees.
const TURN_13_BANK := 12.0
# The circuit stands on reclaimed shore that postdates the elevation surveys, which still show
# sea there. It is level, so the road is kept flat at about 5 m above the sea.
const HEIGHT := 5.0
# Catch fences stand this tall on the walls, in metres.
const FENCE_HEIGHT := 3.5
# Concrete walls line the street circuit this far from the centreline.
const WALL := 11.4
# The paved ground inside Turn 27 reaches from one leg of the hairpin to the other between these
# distances past the line. Its wall leaves the road's side at the middle two and runs round the
# back of the painted circle, INFIELD_RADIUS metres from its centre.
const INFIELD := Vector2(5233.0,5413.0)
const INFIELD_OPEN := Vector2(5245.0,5397.0)
const INFIELD_CENTRE := Vector2(-84.0,813.7)
const INFIELD_RADIUS := 42.0
const Map := preload("res://src/tracks/jeddah_map.gd")
# The surveyed ground (ground_cover.gd) and the pictures painted on the run-off (runoff_paint.gd).
const Ground := preload("res://src/tracks/jeddah_ground.gd")
const Paint := preload("res://src/tracks/jeddah_paint.gd")
const RunoffPaint := preload("res://src/tracks/runoff_paint.gd")
# Wall colours of the mapped buildings: coastal ivory stucco, modern pit/paddock concrete,
# reflective Red Sea glass hotels/towers, and warm Arabian sandstone of the Ash Shati district.
const FACADES := [Color("#e8e2d5"),Color("#cfd6dc"),Color("#425c6e"),Color("#d4c3a3")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.324,-0.946)
	land_tint = Color("#b8a27c")
	city_tint = Color("#8d8f94")
	# Typical air temperature at the evening race, in °C.
	usual_temp_c = 27.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting the banked Turn 13 hairpin onto the return
	# sweeps, Sector 2 ends approaching the high-speed Turn 22/23 chicane.
	sector_splits = Vector2(bends[12].y+60.0-LINE,bends[21].x-60.0-LINE)/length_m
	# The pit lane runs on the left of the start straight, inside the lap: it leaves the road after
	# the painted wedge on the way in, cuts inside Turn 1 and joins the road again at the outside of
	# Turn 2. PIT_LANE is its middle; the part along the garages runs beside the road.
	pit_from = -520.0
	pit_to = 346.0
	pit_taper = 60.0
	pit_box_from = -150.0
	pit_side = -1.0
	for point: Vector2 in PIT_LANE: pit_survey.append(point*plan_scale)
	pit_stretches = [Vector2(60,218),Vector2(704,806)]
	pit_path_join = 8.0
	pit_limit_from = 230.0
	pit_limit_to = 700.0
	apply_profile([Vector2(0,HEIGHT),Vector2(LAP_METRES*0.5,HEIGHT),Vector2(LAP_METRES,HEIGHT)],LAP_METRES)
	# Turn 13's 12-degree banking, plus subtle 2-degree camber on key sweeping bends.
	apply_banking([
		[bends[5].x,bends[5].y,2.0],
		[bends[12].x,bends[12].y,TURN_13_BANK],
		[bends[19].x,bends[19].y,2.0],
		[bends[26].x,bends[26].y,2.0]
	])
	# The Grand Prix runs after sunset under floodlights.
	night_race = true
	# The sprint ends after Turn 4.
	sprint_finish = bends[3].y+50

func _init() -> void:
	# Warm Red Sea coastal sand beside the reclaimed Corniche shore, with Saudi green-and-white kerbs.
	grass_color = Color("#c2b69d")
	verge_color = Color("#888887")
	curb_light = Color("#f0f0e8")
	curb_dark = Color("#1e824c")
	# Level ground around the circuit, not a hillside: the reclaimed shore lies just below the
	# road (build_rolling_heights), not a step below it.
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 10.0
	embankment_width = 28.0
	embankment_most = 34.0
	# The run-off areas are painted asphalt, measured from the satellite imagery of January 2026
	# (track.gd runoff_zones). jeddah_paint.gd holds the pictures painted on them.
	runoff_paved = true
	shared_footbridges = false
	# The lawns are thin and brownish.
	cover_tints = {GroundCover.ASPHALT:Color("#5b5c5e"),GroundCover.CONCRETE:Color("#b3ada1"),GroundCover.EARTH:Color("#97815f"),
		GroundCover.GRASS:Color("#74764a"),GroundCover.PITCH:Color("#3f6f8f")}
	const PAINT := Boundary.Ground.PAINT
	const ASPHALT := Boundary.Ground.ASPHALT
	runoff_zones = [
		# Turn 1 straight on, and the outside of Turn 2 beyond the pit exit.
		[230.0,302.0,1.0,[Vector2(230,11.4),Vector2(236,16),Vector2(240,24),Vector2(244,40),Vector2(248,70),Vector2(251,104),Vector2(256,80),
			Vector2(260,52),Vector2(264,32),Vector2(268,26),Vector2(276,19),Vector2(290,15),Vector2(302,11.4)],PAINT,PAINT,2.0,0.0,0.0],
		[302.0,396.0,-1.0,18.0,PAINT,PAINT,2.0,15.0,25.0],
		# Turn 4, Turn 7, Turns 8 and 9, Turns 10 and 11.
		[742.0,862.0,1.0,52.0,PAINT,PAINT,2.0,40.0,70.0],
		[1046.0,1285.0,1.0,45.0,PAINT,PAINT,2.0,80.0,150.0],
		[1205.0,1505.0,-1.0,32.0,PAINT,PAINT,2.0,25.0,50.0],
		[1452.0,1590.0,1.0,31.0,PAINT,PAINT,2.0,20.0,75.0],
		# Turn 13, Turn 14, Turns 16 and 17.
		[2098.0,2245.0,1.0,[Vector2(2098,11.4),Vector2(2122,28),Vector2(2138,38),Vector2(2146,49),Vector2(2154,62),Vector2(2162,57),Vector2(2178,45),
			Vector2(2194,29),Vector2(2210,20),Vector2(2230,15),Vector2(2245,11.4)],PAINT,PAINT,2.0,0.0,0.0],
		[2440.0,2700.0,1.0,18.9,PAINT,PAINT,2.0,60.0,60.0],
		[2838.0,2992.0,-1.0,50.0,PAINT,PAINT,2.0,24.0,120.0],
		[2903.0,2964.0,1.0,28.0,PAINT,PAINT,2.0,22.0,38.0],
		# Turn 22, and both sides of Turn 27.
		[4033.0,4166.0,1.0,[Vector2(4033,11.4),Vector2(4046,18),Vector2(4054,25),Vector2(4062,33),Vector2(4070,45),Vector2(4078,51),Vector2(4086,45),
			Vector2(4102,36),Vector2(4126,27),Vector2(4142,20),Vector2(4166,11.4)],PAINT,PAINT,2.0,0.0,0.0],
		[INFIELD.x,INFIELD.y,-1.0,[Vector2(5233,11.4),Vector2(5237,46),Vector2(5241,52.5),Vector2(5249,50),Vector2(5257,47),Vector2(5265,44),Vector2(5273,42),
			Vector2(5281,39.5),Vector2(5289,37.3),Vector2(5297,36),Vector2(5305,35.5),Vector2(5317,35.5),Vector2(5329,35.5),Vector2(5345,35.5),Vector2(5353,37),
			Vector2(5361,38.5),Vector2(5369,41),Vector2(5377,44),Vector2(5385,46.5),Vector2(5393,50),Vector2(5401,53),Vector2(5409,55),Vector2(5413,11.4)],ASPHALT,ASPHALT,2.0,0.0,0.0],
		[5281.0,5352.0,1.0,[Vector2(5281,11.4),Vector2(5285,22),Vector2(5295,34),Vector2(5305,49),Vector2(5310,64),Vector2(5320,73),Vector2(5325,70),
			Vector2(5330,43),Vector2(5340,21),Vector2(5352,11.4)],PAINT,PAINT,2.0,0.0,0.0],
	]

# The reclaimed shore is level and lies just below the road. Outside the banked Turn 13 a mound
# of fill rises to the raised edge and eases back to the level within about 80 m; under the sea,
# the marina and the lagoon (jeddah_map.gd) the ground lies at the seabed, while inland land cells
# blend into the regional SRTM 30 m coastal elevation from jeddah_map.gd.
const GROUND_BELOW := 0.35
const SEABED := -3.0
func build_rolling_heights() -> void:
	hill_heights.fill(-GROUND_BELOW)
	var is_sea := PackedByteArray()
	is_sea.resize(hill_heights.size())
	is_sea.fill(0)
	for z in range(hill_rows):
		for x in range(hill_columns):
			if in_water(hill_origin+Vector2(x,z)*grid_spacing):
				var k := z*hill_columns+x
				hill_heights[k] = SEABED
				is_sea[k] = 1
	var radius := ceili(90.0/grid_spacing)
	var clearance := VERGE+grid_spacing*sqrt(2.0)
	var from_i := floori((bends[12].x-120.0)/STEP)
	var to_i := ceili((bends[12].y+120.0)/STEP)
	for i in range(from_i,to_i,2):
		var s := i*STEP
		var slope := bank_at(s)
		if absf(slope)<0.001: continue
		var centre := Vector2(centres[i].x,centres[i].z)
		var right := Vector2(across(s).x,across(s).z)
		var cell := Vector2i(((centre-hill_origin)/grid_spacing).floor())
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				var k := z*hill_columns+x
				if is_sea[k]==1: continue
				var delta := hill_origin+Vector2(x,z)*grid_spacing-centre
				var distance := delta.length()
				var lane := delta.dot(right)
				if distance>90.0 or lane*slope<=0.0: continue
				var edge := road(s,clampf(lane,-bank_reach,bank_reach)).y
				var support := lerpf(edge-GROUND_BELOW-maxf(0.0,distance-clearance)*0.03,-GROUND_BELOW,smoothstep(45.0,85.0,distance))
				hill_heights[k] = maxf(hill_heights[k],support)
	apply_dem_hills_on_land(is_sea)
	# No other part of the road may be undercut: within its verge the ground stays below it.
	for i in range(0,centres.size()-1,3):
		var s := i*STEP
		var centre := Vector2(centres[i].x,centres[i].z)
		var right := Vector2(across(s).x,across(s).z)
		var cell := Vector2i(((centre-hill_origin)/grid_spacing).floor())
		var reach := ceili((clearance+30.0)/grid_spacing)
		for z in range(maxi(0,cell.y-reach),mini(hill_rows,cell.y+reach+2)):
			for x in range(maxi(0,cell.x-reach),mini(hill_columns,cell.x+reach+2)):
				var k := z*hill_columns+x
				if is_sea[k]==1: continue
				var delta := hill_origin+Vector2(x,z)*grid_spacing-centre
				var lane := delta.dot(right)
				var edge := road(s,clampf(lane,-bank_reach,bank_reach)).y
				hill_heights[k] = minf(hill_heights[k],edge-GROUND_BELOW+maxf(0.0,delta.length()-clearance)*0.34)

# The shared terrain blend with 30% banks, for land cells only, never lowering the ground: it keeps
# the reclaimed shore, the Turn 13 mound and the seabed.
func apply_dem_hills_on_land(is_sea: PackedByteArray) -> void:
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
				var lim := p.y+maxf(0.0,d-clearance)*0.30-GROUND_BELOW
				if lim<ceiling[k]: ceiling[k] = lim
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			if is_sea[k]==1: continue
			var w := smoothstep(55.0,165.0,road_dist[k])
			if w<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var dem_y := sample_dem(at/plan_scale)
			var blended := maxf(hill_heights[k],lerpf(hill_heights[k],dem_y,w))
			hill_heights[k] = minf(blended,ceiling[k])

# The sea, the marina beside Turn 13 and the lagoon inside the last loop (jeddah_map.gd), in game
# metres, with the box round each.
var waters: Array[PackedVector2Array] = []
var water_rects: Array[Rect2] = []
func load_waters() -> void:
	if not waters.is_empty(): return
	for flat_points: Array in Map.WATER:
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for point in outline: bounds = bounds.expand(point)
		waters.append(outline)
		water_rects.append(bounds)

# Whether a ground point lies in the water, or within about margin metres of it.
func in_water(at: Vector2, margin := 0.0) -> bool:
	load_waters()
	var probes := PackedVector2Array([at])
	if margin>0.0:
		probes.append_array(PackedVector2Array([at+Vector2(margin,0),at-Vector2(margin,0),at+Vector2(0,margin),at-Vector2(0,margin)]))
	for k in range(waters.size()):
		if not water_rects[k].grow(margin).has_point(at): continue
		for probe in probes:
			if Geometry2D.is_point_in_polygon(probe,waters[k]): return true
	return false

# The water lies this far below the road, which is level all round the lap.
func water_y() -> float:
	return road(LINE).y-1.2

func on_dry_ground(location: Vector3) -> bool:
	return not in_water(flat(location),2.0)

func mast_allowed(base: Vector3) -> bool:
	return super.mast_allowed(base) and not in_water(flat(base),3.0)

# Spectators stand at the braking zone for Turn 13 (trackside.gd). Turn 27 has the lagoon on its
# outside and a resort inside it, with no public ground.
func spectators_allowed(bend: Vector2, _side: float) -> bool:
	return bend!=bends[26]

func surveyed_cover() -> Array:
	return Ground.COVER

# All run-off is in runoff_zones.
func has_outside_runoff(_s: float) -> bool:
	return false

func runoff_paved_at(_s: float) -> bool:
	return true

# The main colour of the painted run-off from each lap distance on.
const APRONS := [[0.0,"#1f5459"],[295.0,"#e5527a"],[340.0,"#2a6fae"],[700.0,"#75599c"],[1000.0,"#e6dcb4"],[1290.0,"#75599c"],[1335.0,"#e5587c"],
	[2000.0,"#8571b3"],[2400.0,"#2f9d98"],[2800.0,"#e76a8c"],[4000.0,"#2b5bc4"],[5200.0,"#1f4f54"]]
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s-LINE,length_m)
	var tint: String = APRONS[0][1]
	for item: Array in APRONS:
		if at>=item[0]: tint = item[1]
	return Color(tint)

func tree_excluded(_s: float,_side: float) -> bool:
	return true

# The road has no wall of its own inside Turn 27: spare_walls has all of it.
func recovery_gap(s: float, side: float) -> bool:
	var d := s-LINE
	return (side<0 and d>=INFIELD.x and d<INFIELD.y) or super.recovery_gap(s,side)

# The wall inside Turn 27, from the way out back to the way in: along the road, round behind the
# painted circle and along the road again.
func spare_walls() -> Array[PackedVector3Array]:
	var line := PackedVector3Array()
	for d in range(int(INFIELD.y),int(INFIELD_OPEN.y)-1,-4): line.append(road(LINE+d,-WALL))
	for angle in range(-50,-163,-6):
		var at := INFIELD_CENTRE+Vector2.from_angle(deg_to_rad(angle))*INFIELD_RADIUS
		line.append(Vector3(at.x,road(LINE+INFIELD.x).y,at.y))
	for d in range(int(INFIELD_OPEN.x),int(INFIELD.x)-1,-4): line.append(road(LINE+d,-WALL))
	return [line]

# Concrete walls stand where the tyre walls would on a permanent circuit.
func build_road() -> void:
	# White rumble stripes in the extra space to the fence.
	for j in [13,19]:
		var side := 1.0 if j==13 else -1.0
		for i in range(floori((bends[j].x-40)/STEP),ceili((bends[j].y+40)/STEP)):
			var s := i*STEP
			var inner := edge_at(s,side)+1.6
			if i%2==0 and wall_at(s,side)>inner+1.5:
				ribbon(s,s+1,side*inner,side*(inner+1.1),0.024,Color("#dcdcd0"),Pavement.MARKING)
	super.build_road()
	for picture: Array in Paint.PICTURES: RunoffPaint.build(self,picture[0],picture[1],picture[2])

func build_barriers() -> void:
	pass

func build_scenery() -> void:
	build_start_bridge("J E D D A H")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	var buildings := Map.FOOTPRINTS.duplicate()
	buildings[UNFINISHED_TOWER-1] = [7.0,0.0,1,buildings[UNFINISHED_TOWER-1][3]]
	buildings.append_array(MORE_BUILDINGS)
	build_buildings(buildings,FACADES)
	build_bridged_buildings()
	build_tower_and_plaza_roof()
	build_terraces()
	taken_ground.append_array(building_rects)
	build_pit_garages(Color("#1f7a52"))
	# Main A faces the garages, from 250 m before the line to just past it, and B runs from beyond
	# the line towards the first braking zone; both as measured from satellite imagery.
	var stands := preload("res://src/tracks/covered_tribune.gd").new(Color("#157966"))
	stands.build(self,"MainA",LINE-251,LINE+19,15,16,8,Color("#dce5ee"))
	stands.build(self,"MainB",LINE+65,LINE+185,14,18,6,Color("#dce5ee"))
	build_central_stands(stands.mat)
	build_water()
	build_corniche()
	build_landmarks()
	build_mapped_footbridges()
	build_road_bridges()
	build_turn_13_plaza()
	build_palm_avenues()
	build_infield_palms()
	build_city()
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	build_general_admission(belts)
	# Belts of date palms and coastal shade trees on the sand behind the walls and farther out, off
	# the corniche, the water and the fans' ground, so trees stand over the catch fences round most
	# of the lap.
	belts.tree_belts(2024,[Vector2(22.0,40.0),Vector2(55.0,85.0)],{"palm":0.65,"broadleaf":0.35},func(location: Vector3) -> bool:
		return build_open(location) and tree_allowed(location),20.0)
	# Only the planted palms: tree_excluded keeps the rest of the ground bare.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2021
	tree_mix = {"palm":1.0}
	build_forest(rng,1)

# Central A to D stand in the car parks inland of the esses, which the event fills with seating.
# They are temporary, so their places come from the official seating map, which is drawn to a loose
# scale, and are kept behind the run-off: each may lie up to about 40 m from the real one. Each is [name, roofed, the front corner
# nearer the start and the other, as (lap metres, lane), depth in metres]. The seats face the
# nearest part of the road.
const Banks := preload("res://src/tracks/terrace_batch.gd")
const CENTRAL := [
	["CentralA",true,Vector2(782.0,57.0),Vector2(848.0,57.0),24.0],
	["CentralB",true,Vector2(885.0,22.0),Vector2(960.0,22.0),18.0],
	["CentralC",true,Vector2(1130.0,50.0),Vector2(1205.0,50.0),26.0],
	["CentralD",false,Vector2(1335.0,30.0),Vector2(1440.0,45.0),22.0],
]
func build_central_stands(atlas: Material) -> void:
	for item: Array in CENTRAL:
		var first: Vector2 = item[2]
		var last: Vector2 = item[3]
		var a := flat(road(LINE+first.x,first.y))
		var b := flat(road(LINE+last.x,last.y))
		var middle := (a+b)*0.5
		var nearest := middle
		var best := INF
		for i in range(0,centres.size(),2):
			var d := flat(centres[i]).distance_squared_to(middle)
			if d<best:
				best = d
				nearest = flat(centres[i])
		var axis := (b-a).normalized()
		var toward := nearest-middle
		var face := (toward-axis*toward.dot(axis)).normalized()
		var depth: float = item[4]
		var bank := Banks.new(self,atlas,Color("#e4e7eb"))
		var bays := maxi(2,roundi(a.distance_to(b)/16.0))
		var sections := []
		for k in range(bays+1):
			var front := a.lerp(b,float(k)/bays)
			var rear := front-face*depth
			sections.append([front.x/plan_scale,front.y/plan_scale,rear.x/plan_scale,rear.y/plan_scale])
		bank.bank(sections,item[1])
		bank.finish(item[0])
		var outline := PackedVector2Array([a,b,b-face*depth,a-face*depth])
		var bounds := Rect2(a,Vector2.ZERO)
		for point in outline: bounds = bounds.expand(point)
		building_outlines.append(outline)
		building_rects.append(bounds)
		taken_ground.append(bounds.grow(6.0))

# The pit building spans the return leg behind the garages, and the paddock's hospitality building
# spans both legs beyond Turn 2 (jeddah_map.gd), each on floors held over the road. build_buildings
# cut them clear of it, so the parts over the road are added here, BRIDGE_CLEARANCE metres up and
# closed below. The pit building stays cut back from the pit straight, where the garages and their
# hospitality floors stand.
# Their places in Map.FOOTPRINTS, counted from 1 as build_buildings numbers them.
const BRIDGED := [23,24]
const BRIDGE_CLEARANCE := 7.5
func build_bridged_buildings() -> void:
	var surfaces := {}
	for number: int in BRIDGED:
		var item: Array = Map.FOOTPRINTS[number-1]
		var flat_points: Array = item[3]
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		var over: Array[PackedVector2Array] = [outline]
		for piece in clear_of_road_pieces(outline):
			var rest: Array[PackedVector2Array] = []
			for part in over: rest.append_array(Geometry2D.clip_polygons(part,piece))
			over = rest
		for part in over:
			for piece in over_road(part):
				add_building(surfaces,piece,item[0],BRIDGE_CLEARANCE,FACADES[item[2]],number)
				add_canopy(surfaces,piece,BRIDGE_CLEARANCE,0.6,FACADES[item[2]])
	var root := Node3D.new()
	root.name = "BuildingBridges"
	add_child(root)
	surface_roots.append(root)
	for key: Vector2i in surfaces:
		var mesh := MeshInstance3D.new()
		mesh.name = "Bridges%d_%d" % [key.x,key.y]
		mesh.mesh = (surfaces[key] as SurfaceTool).commit()
		mesh.material_override = facade_material
		root.add_child(mesh)

# The parts of a building's piece within BUILDING_GAP of the road away from the pit straight, each
# road band's part cut clear of the bands before it so none overlap.
func over_road(part: PackedVector2Array) -> Array[PackedVector2Array]:
	var bounds := Rect2(part[0],Vector2.ZERO)
	for point in part: bounds = bounds.expand(point)
	bounds = bounds.grow(BUILDING_GAP+STEP*2.0)
	var bands: Array[PackedVector2Array] = []
	var run := PackedVector2Array()
	for i in range(0,centres.size()+1,2):
		var at := flat(centres[mini(i,centres.size()-1)])
		if i<centres.size() and bounds.has_point(at) and pit_progress(i*STEP)>pit_length():
			run.append(at)
			continue
		if run.size()>1: bands.append_array(Geometry2D.offset_polyline(run,BUILDING_GAP,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND))
		run = PackedVector2Array()
	var found: Array[PackedVector2Array] = []
	for k in range(bands.size()):
		var pieces: Array[PackedVector2Array] = []
		pieces.append_array(Geometry2D.intersect_polygons(part,bands[k]))
		for j in range(k):
			var kept: Array[PackedVector2Array] = []
			for piece in pieces: kept.append_array(Geometry2D.clip_polygons(piece,bands[j]))
			pieces = kept
		found.append_array(pieces)
	return found

# The two real footbridges (jeddah_map.gd), each one deck over both legs and the ground between
# them, on pillars wherever the ground beneath is clear of the road, with a stair tower at each end.
# The deck is laid in short pieces so each claims only the ground under it.
const FOOTBRIDGE_PIECE := 8.0
func build_mapped_footbridges() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top := road(LINE).y+7.2
	for flat_points: Array in Map.FOOTBRIDGES:
		var line := PackedVector2Array()
		for k in range(0,flat_points.size(),2): line.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		var since_pillar := 0.0
		for k in range(line.size()-1):
			var a := line[k]
			var b := line[k+1]
			var length := a.distance_to(b)
			if length<0.5: continue
			var along := (b-a)/length
			for i in range(centres.size()-1):
				var start := flat(centres[i])
				var end := flat(centres[i+1])
				var hit: Variant = Geometry2D.segment_intersects_segment(a,b,start,end)
				if hit!=null:
					var angle := absf(along.cross((end-start).normalized()))
					pavement_profile.spans.append(Vector2(i*STEP+start.distance_to(hit),1.4/maxf(angle,0.2)))
			var turn := Basis(Vector3.UP,atan2(-along.x,-along.y))
			var pieces := ceili(length/FOOTBRIDGE_PIECE)
			var size := length/pieces
			for j in range(pieces):
				var p := a.lerp(b,(j+0.5)/pieces)
				var middle := Vector3(p.x,top,p.y)
				scenery.add_box(Vector3(2.8,1.0,size+0.3),Transform3D(turn,middle),paint,shade,false,Color("#dfe3e6"))
				scenery.add_box(Vector3(2.9,0.45,size+0.3),Transform3D(turn,middle+Vector3.UP*0.1),paint,flat_shade,false,Color("#1f7a52"))
				for edge: float in [-1.3,1.3]:
					scenery.add_box(Vector3(0.08,1.0,size+0.3),Transform3D(turn,middle+turn.x*edge+Vector3.UP*1.0),paint,flat_shade,false,Color("#b8bdc0"))
				since_pillar += size
				var foot := forest_floor(Vector3(p.x,0,p.y))
				if since_pillar>=18.0 and clear_of_road(foot,WALL+2.0) and not on_runoff(foot):
					var height := top-0.5-foot.y
					scenery.add_box(Vector3(1.2,height,1.2),Transform3D(turn,foot+Vector3.UP*height*0.5),paint,shade,true,Color("#b8bdc0"))
					since_pillar = 0.0
		for end in [line[0],line[line.size()-1]]:
			var foot := forest_floor(Vector3(end.x,0,end.y))
			var height := top+1.6-foot.y
			scenery.add_box(Vector3(4.0,height,4.0),Transform3D(Basis.IDENTITY,foot+Vector3.UP*height*0.5),paint,shade,true,Color("#cfd6dc"))

# The corniche on the driver's right of the return leg, between the circuit's wall and the sea.
# From Turn 14 to Turn 21 (GARDENS, in lap metres) it is gardens: lawns under palms, and a
# promenade of pale paving along the shore. From Turn 25 to the end of Turn 26 (SEA_WALL) a public
# road and its parking run behind the wall, with a paved sea wall along the water; past that the
# shore turns away from the road. The shore's line comes from the mapped water, and each surface
# is one mesh so the palms may stand on it.
const GARDENS := Vector2(2400.0,3900.0)
const SEA_WALL := Vector2(4340.0,5045.0)
const CORNICHE_FROM := 16.0
# Whether the gardens give way at station s to one of the paved squares that lie between the lawns,
# 70 m of every 190.
func in_plaza(s: float) -> bool:
	return fposmod(s-LINE-GARDENS.x,190.0)>120.0
# The corniche's inner edge at station s: behind the wall, where a run-off moves the wall out.
func corniche_from(s: float) -> float:
	return maxf(CORNICHE_FROM,wall_at(s,1.0)+1.5)
const PROMENADE := 12.0
var corniche_cells := {}

# How far right of the road the water begins at station s, or INF when it lies beyond reach metres.
func shore_lane(s: float, reach := 200.0) -> float:
	var lane := WALL+1.0
	while lane<reach:
		if in_water(flat(road(s,lane))): return lane
		lane += 1.5
	return INF

func build_corniche() -> void:
	var surfaces: Array[SurfaceTool] = []
	for k in range(4):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces.append(surface)
	var lawn := surfaces[0]
	var asphalt := surfaces[1]
	var paving := surfaces[2]
	var quay := surfaces[3]
	var deck := road(LINE).y-GROUND_BELOW+0.06
	var drop := Vector3.DOWN*(deck-SEABED+0.2)
	var canvas := material(Color.WHITE)
	var flat_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for span: Vector2 in [GARDENS,SEA_WALL]:
		var s := LINE+span.x
		var shore := shore_lane(s)
		while s<LINE+span.y:
			var end := minf(s+10.0,LINE+span.y)
			var shore_end := shore_lane(end)
			if not is_inf(shore) and not is_inf(shore_end) and minf(shore,shore_end)>maxf(corniche_from(s),corniche_from(end))+PROMENADE+2.0:
				var inner := level_strip(s,end,corniche_from(s),corniche_from(end),shore-PROMENADE,shore_end-PROMENADE,deck)
				add_quad(asphalt if span!=GARDENS else paving if in_plaza(s) else lawn,inner[0],inner[1],inner[2],inner[3])
				var walk := level_strip(s,end,shore-PROMENADE,shore_end-PROMENADE,shore,shore_end,deck)
				add_quad(paving,walk[0],walk[1],walk[2],walk[3])
				add_quad(quay,walk[2],walk[3],walk[2]+drop,walk[3]+drop)
				# A rail along the water's edge.
				var a := road(s,shore-0.6)
				var b := road(end,shore_end-0.6)
				var middle := (a+b)*0.5
				middle.y = deck+0.95
				var turn := Basis.looking_at(Vector3(b.x-a.x,0,b.z-a.z).normalized(),Vector3.UP)
				scenery.add_box(Vector3(0.1,0.1,a.distance_to(b)+0.1),Transform3D(turn,middle),canvas,flat_shade,false,Color("#e9e6de"),true)
				var bounds := Rect2(flat(inner[0]),Vector2.ZERO)
				for point: Vector3 in [inner[1],walk[2],walk[3]]: bounds = bounds.expand(flat(point))
				taken_ground.append(bounds)
				for k in range(3): mark_cells(corniche_cells,s+k*3.4,corniche_from(s+k*3.4),shore)
			s = end
			shore = shore_end
	for part: Array in [[lawn,Color("#66753f"),"CornicheLawn"],[asphalt,Color("#55585b"),"CornicheRoad"],[paving,Color("#d8ccb4"),"Promenade"],[quay,Color("#b9ab92"),"Quay"]]:
		var surface: SurfaceTool = part[0]
		surface.generate_normals()
		surface.set_material(material(part[1]))
		var item := MeshInstance3D.new()
		item.name = part[2]
		item.mesh = surface.commit()
		add_child(item)
	# Lamps along the promenade, and in the gardens staggered rows of palms out to it, every 24 m.
	var lamp := night_material(Color("#fff2cf"),Color("#ffd98a"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for span: Vector2 in [GARDENS,SEA_WALL]:
		var s := LINE+span.x+6.0
		var count := 0
		while s<LINE+span.y:
			var shore := shore_lane(s)
			if not is_inf(shore) and shore>CORNICHE_FROM+PROMENADE+2.0:
				if count%3==0:
					var foot := road(s,shore-PROMENADE+1.5)
					foot.y = deck
					var turn := Basis(Vector3.UP,atan2(-direction(s).x,-direction(s).z))
					scenery.add_box(Vector3(0.22,6.5,0.22),Transform3D(turn,foot+Vector3.UP*3.25),canvas,shade,true,Color("#3f474b"))
					scenery.add_box(Vector3(0.7,0.35,0.7),Transform3D(turn,foot+Vector3.UP*6.6),lamp,flat_shade,false,Color.WHITE)
				var row := 0
				if corniche_from(s)>20.0: row = 1
				while span==GARDENS and not in_plaza(s) and 26.0+row*18.0<shore-PROMENADE-4.0:
					if not in_building(flat(road(s+(row%2)*12.0,26.0+row*18.0)),4.0): planted_rows.append(["palm",s+(row%2)*12.0,26.0+row*18.0,1,24.0,9.0+1.5*sin(s*0.3+row)])
					row += 1
			s += 12.0
			count += 1

# The corners of a level strip from lanes a0 to b0 at station s, to lanes a1 to b1 at end.
func level_strip(s: float, end: float, a0: float, a1: float, b0: float, b1: float, deck: float) -> Array[Vector3]:
	var corners: Array[Vector3] = [road(s,a0),road(end,a1),road(s,b0),road(end,b1)]
	for k in range(4): corners[k].y = deck
	return corners

# Marks the GROUND_CELL-metre squares of ground from lane a to lane b beside station s, and those next to
# them, in cells.
const GROUND_CELL := 5.0
func mark_cells(cells: Dictionary, s: float, a: float, b: float) -> void:
	var lane := a
	while lane<=b:
		var cell := Vector2i((flat(road(s,lane))/GROUND_CELL).floor())
		for dz in range(-1,2):
			for dx in range(-1,2): cells[cell+Vector2i(dx,dz)] = true
		lane += GROUND_CELL*0.7

func on_corniche(at: Vector2) -> bool:
	return corniche_cells.has(Vector2i((at/GROUND_CELL).floor()))

# General admission: fans stand on the inland side of the outward leg (ADMISSION, in lap metres),
# from beyond the hospitality building at Turn 2 to the approach to Turn 13, where the crowd at
# that braking zone (trackside.gd) carries on; and the square behind the main stands
# (jeddah_map.gd) is open to them. From the official spectator map. The strip out to FAN_REACH
# metres and the square are kept clear of trees and the town.
const ADMISSION := Vector2(420.0,2015.0)
const FAN_REACH := 130.0
var crowd_ground := []
var fan_cells := {}
func build_general_admission(dressing) -> void:
	var fans := RandomNumberGenerator.new()
	fans.seed = 2122
	# The square stays open: the shared car park and service roads (trackside.gd) keep off it.
	var square := Rect2()
	for k in range(0,Map.FAN_SQUARE.size(),2):
		var point := Vector2(Map.FAN_SQUARE[k],Map.FAN_SQUARE[k+1])*plan_scale
		square = square.expand(point) if k>0 else Rect2(point,Vector2.ZERO)
	taken_ground.append(square)
	var slope: Array = dressing.hillside_crowd(LINE+ADMISSION.x,LINE+ADMISSION.y,1.0,fans,crowd_open,34.0,1)
	if slope.is_empty(): return
	crowd_ground.append(slope)
	for patch: Rect2 in slope[1]: taken_ground.append(patch)

func on_fan_ground(at: Vector2) -> bool:
	if fan_cells.is_empty():
		var square := PackedVector2Array()
		for k in range(0,Map.FAN_SQUARE.size(),2): square.append(Vector2(Map.FAN_SQUARE[k],Map.FAN_SQUARE[k+1])*plan_scale)
		var bounds := Rect2(square[0],Vector2.ZERO)
		for point in square: bounds = bounds.expand(point)
		for z in range(floori(bounds.position.y/GROUND_CELL),floori(bounds.end.y/GROUND_CELL)+1):
			for x in range(floori(bounds.position.x/GROUND_CELL),floori(bounds.end.x/GROUND_CELL)+1):
				if Geometry2D.is_point_in_polygon((Vector2(x,z)+Vector2(0.5,0.5))*GROUND_CELL,square): fan_cells[Vector2i(x,z)] = true
		var s := LINE+ADMISSION.x
		while s<LINE+ADMISSION.y:
			mark_cells(fan_cells,s,VERGE,FAN_REACH)
			s += 3.0
	return fan_cells.has(Vector2i((at/GROUND_CELL).floor()))

# Palms on the lawns between the two legs, where the surveyed ground (jeddah_ground.gd) has grass.
func build_infield_palms() -> void:
	var s := LINE+2420.0
	while s<LINE+3900.0:
		var apart := legs_apart(s)
		var lane := 20.0
		while lane<minf(apart,240.0)-20.0:
			var at := road(s+3.0*sin(lane),-lane)
			if ground_cover.kind_at(flat(at))==GroundCover.GRASS and clear_of_road(at,WALL+5.0) and tree_allowed(at):
				planted_rows.append(["palm",s+3.0*sin(lane),-lane,1,9.0,8.0+1.5*sin(s*0.31+lane)])
			lane += 13.0
		s += 14.0

# How far apart the centrelines are, left of the return leg at station s: out to the first other
# part of the road, or INF past 400 m.
func legs_apart(s: float) -> float:
	var out := WALL+2.0
	while out<400.0:
		if not clear_of_road(road(s,-out),WALL+2.0): return out+WALL+2.0
		out += 2.0
	return INF

const Dressing := preload("res://src/tracks/dressing.gd")

# Whether fans may stand at this ground point: out of the water and the run-off, and off mapped
# buildings and stands.
func crowd_open(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at,2.0) and not in_building(at,6.0) and not on_runoff(location)

# Whether a tent, building or tree belt may stand at this ground point: where fans may, clear of
# mapped buildings, and off the corniche.
func build_open(location: Vector3) -> bool:
	return crowd_open(location) and not in_building(flat(location),10.0) and not on_corniche(flat(location))

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_building(at,4.0) and not in_water(at,4.0) and not on_fan_ground(at) and not Dressing.in_crowd(crowd_ground,at)

# Palms line the circuit behind its walls, one every 26 m on each side. They keep off the inside
# of every bend, so the view through it stays open, off the braking zones of the slow corners, and
# away from the start, the water, the fans' ground and the corniche, which has palms of its own.
# Buildings and stands keep their ground: no palm is planted where one stands.
const PALM_SPACING := 26.0
func build_palm_avenues() -> void:
	var s := LINE+220.0
	while s<length_m-260.0:
		for side: float in [-1.0,1.0]:
			if not palm_allowed(s,side): continue
			var at := s+(side+1.0)*6.0
			var spot := flat(road(at,side*36.0))
			if in_water(spot,6.0) or on_fan_ground(spot) or on_corniche(spot) or in_building(spot,4.0): continue
			planted_rows.append(["palm",at,side*36.0,1,PALM_SPACING,9.0+2.0*sin(s*0.37)])
		s += PALM_SPACING

func palm_allowed(s: float, side: float) -> bool:
	for i in range(bends.size()):
		var bend: Vector2 = bends[i]
		if BRAKING.has(i) and s>bend.x-170.0 and s<bend.y+30.0: return false
		if s>bend.x-30.0 and s<bend.y+30.0 and side!=outside_of(bend): return false
	return true

# Low white and sand-coloured blocks of the city fill the ground inland of the circuit behind
# the mapped OSM buildings, and towers rise beyond it to the east and north-east.
func build_city() -> void:
	var city := Town.new(self,2021)
	city.wall_colours = [Color("#e2dac8"),Color("#d6cab2"),Color("#c9bb9d"),Color("#e6e0d2"),Color("#bdaf94"),Color("#d3c6ab")]
	city.pitched_share = 0.0
	city.empty_share = 0.35
	city.floors = Vector2i(2,5)
	city.tall_share = 0.08
	city.tall_floors = Vector2i(8,14)
	city.build()
	city.skyline(30.0,150.0,180.0,1200.0,36,30.0,150.0)

# East of the whole circuit, measured in 40 m bands from south to north: the city lies inland, and
# the sea and the lagoon to the west of it. Keeps clear of mapped OSM buildings, the water, the
# fans' ground and the corniche.
const INLAND_BAND := 40.0
var inland_edge := {}
func town_allowed(location: Vector3) -> bool:
	if in_building(flat(location),14.0): return false
	var east := Vector2(-north.y,north.x)
	if inland_edge.is_empty():
		for point in centres:
			var at := Vector2(point.x,point.z)
			var band := floori(at.dot(north)/INLAND_BAND)
			for k in range(band-1,band+2):
				inland_edge[k] = maxf(inland_edge.get(k,-INF),at.dot(east))
	var spot := Vector2(location.x,location.z)
	if on_fan_ground(spot) or on_corniche(spot) or in_water(spot,8.0): return false
	var key := floori(spot.dot(north)/INLAND_BAND)
	return inland_edge.has(key) and spot.dot(east)>inland_edge[key]+110.0

# The sea, the marina and the lagoon at one level, in WATER_CELL squares so the waves' facets stay
# small, out to the edge of the ground; the open sea runs on SEA_BEYOND metres in squares four
# times as wide, over the far shore the ground falls to (hill_track.gd build_skirt()). Each shore
# is grown by a grid cell, so the water meets the land where the ground slopes down between them;
# under the land it is hidden. Where two outlines meet, along the cuts round the islands, a square
# goes to the first only.
const WATER_CELL := 24.0
const SEA_BEYOND := 200.0
func build_water() -> void:
	load_waters()
	var grid := Rect2(hill_origin,Vector2(hill_columns-1,hill_rows-1)*grid_spacing)
	var grown: Array[PackedVector2Array] = []
	var grown_rects: Array[Rect2] = []
	for outline in waters:
		# The grown outline turns the same way as the shore; a piece turning the other way is a hole.
		var turning := Geometry2D.is_polygon_clockwise(outline)
		for shape in Geometry2D.offset_polygon(outline,grid_spacing):
			if Geometry2D.is_polygon_clockwise(shape)!=turning: continue
			var bounds := Rect2(shape[0],Vector2.ZERO)
			for point in shape: bounds = bounds.expand(point)
			grown.append(shape)
			grown_rects.append(bounds)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const WIDE := WATER_CELL*4.0
	for k in range(grown.size()):
		var area := grown_rects[k].intersection(grid.grow(SEA_BEYOND))
		if area.size.x<=0.0 or area.size.y<=0.0: continue
		for z in range(floori(area.position.y/WIDE),ceili(area.end.y/WIDE)):
			for x in range(floori(area.position.x/WIDE),ceili(area.end.x/WIDE)):
				var corner := Vector2(x,z)*WIDE
				if not Rect2(corner,Vector2.ONE*WIDE).intersects(grid):
					add_water_square(surface,corner,WIDE,k,grown,grown_rects)
					continue
				for j in range(16): add_water_square(surface,corner+Vector2(j%4,j/4)*WATER_CELL,WATER_CELL,k,grown,grown_rects)
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = surface.commit()
	water.material_override = water_material(Color("#2f6f86"))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

# The part of the square at corner, size metres across, inside grown outline k and none before it.
func add_water_square(surface: SurfaceTool, corner: Vector2, size: float, k: int, grown: Array[PackedVector2Array], grown_rects: Array[Rect2]) -> void:
	var square := PackedVector2Array([corner,corner+Vector2(size,0),corner+Vector2(size,size),corner+Vector2(0,size)])
	var cell := Rect2(corner,Vector2.ONE*size)
	if not grown_rects[k].intersects(cell): return
	var pieces := water_pieces(square,grown[k])
	for j in range(k):
		if pieces.is_empty(): break
		if not grown_rects[j].intersects(cell): continue
		var kept: Array[PackedVector2Array] = []
		for piece in pieces: kept.append_array(Geometry2D.clip_polygons(piece,grown[j]))
		pieces = kept
	var level := water_y()
	for piece in pieces:
		for t in Geometry2D.triangulate_polygon(piece):
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(piece[t].x,level,piece[t].y))

# The part of a square inside an outline: the square itself when all its corners are.
func water_pieces(square: PackedVector2Array, outline: PackedVector2Array) -> Array[PackedVector2Array]:
	var inside := 0
	for point in square:
		if Geometry2D.is_point_in_polygon(point,outline): inside += 1
	if inside==4: return [square]
	var pieces: Array[PackedVector2Array] = []
	pieces.append_array(Geometry2D.intersect_polygons(square,outline))
	return pieces

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var glow_white := night_material(Color("#f4f6f4"),Color("#dff6eb"))
	var glow_green := night_material(Color("#24a064"),Color("#2be088"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var no_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Two ribbon-glazed hospitality levels sit directly on the garage bays, and on closed bays of
	# the same building towards Turn 27, 267 m before the line. A continuous pale roof ties the
	# inclined fins together. Rows of offices stand behind (MORE_BUILDINGS).
	var shell := Color("#e9eceb")
	for i in range(-9,11):
		var station := LINE+pit_from+pit_box_at(i)
		var frame := Basis(across(station),Vector3.UP,-direction(station))
		var foot := road(station,-21.0)
		if i<0:
			scenery.add_box(Vector3(7.5,5.6,PIT_BOX_GAP),Transform3D(frame,foot+Vector3.UP*2.7),paint,no_shadow,true,shell)
			scenery.add_box(Vector3(0.1,1.2,PIT_BOX_GAP-1.5),Transform3D(frame,foot+frame.x*3.78+Vector3.UP*4.2),paint,no_shadow,false,Color("#314859"))
		for floor_index in 2:
			var base := foot+Vector3.UP*(5.5+floor_index*3.5)
			scenery.add_box(Vector3(7.5,3.2,10),Transform3D(frame,base+Vector3.UP*1.6),paint,no_shadow,false,Color("#314859"))
			scenery.add_box(Vector3(10,0.36,10),Transform3D(frame,base+Vector3.UP*3.35),paint,no_shadow,false,shell)
		var rib := frame*Basis(Vector3.BACK,-0.24)
		scenery.add_box(Vector3(11,0.48,1),Transform3D(rib,foot+Vector3.UP*12.7),paint,no_shadow,false,shell)
		scenery.add_box(Vector3(0.32,0.32,10),Transform3D(frame,foot+frame.x*4.95+Vector3.UP*11.4),glow_white,no_shadow,false,Color.WHITE)
	# Glowing night-race overhead sponsor bridges approaching Turn 13, Turn 22 and Turn 27.
	for site: Array in [[bends[12].x-140.0,glow_green],[bends[21].x-160.0,glow_white],[bends[26].x-150.0,glow_green]]:
		var bs: float = site[0]
		var strip_mat: Material = site[1]
		pavement_profile.spans.append(Vector2(bs,1.2))
		var mid := road(bs)
		var right := across(bs)
		var along := direction(bs)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var deck_y := mid.y+6.8
		var half_span := WALL+2.8
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.5,ph,2.2),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#cfd6dc"))
		var span_len := half_span*2.0+1.5
		scenery.add_box(Vector3(span_len,2.1,2.4),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,Color("#243038"))
		for face: float in [-1.25,1.25]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),strip_mat,no_shadow,false,Color.WHITE)

# Buildings the map does not hold, outlined from satellite imagery of January 2026 in the form
# mapped_city.gd takes: [height, underside, facade, [x, z, ...]] in plan metres. The heights are
# estimates.
const MORE_BUILDINGS := [
	# The rear half of the pit building and the row of offices behind it, each open at the plaza.
	[10,0.0,1,[-26.7,275.1,-26.2,134.5,-48.0,134.4,-48.5,275.0]],
	[10,0.0,1,[-26.1,112.4,-25.7,-4.1,-47.5,-4.2,-47.9,112.3]],
	[8,0.0,1,[-63.1,224.8,-62.8,134.4,-82.7,134.3,-83.0,224.7]],
	[8,0.0,1,[-62.8,112.3,-62.5,19.9,-82.3,19.8,-82.6,112.2]],
	# The hospitality buildings on the outside of Turn 1 and before Turn 22, whose lower floors step
	# down in planted terraces (TERRACES), and the hall beside the second.
	[18,0.0,1,[12.5,-334,29.5,-334,29.5,-272,12.5,-272]],
	[15,0.0,1,[-87.8,-357.1,-123.0,-300.8,-106.1,-290.2,-70.9,-346.5]],
	[7,0.0,0,[-138.8,-291.3,-165.0,-249.3,-141.1,-234.4,-114.9,-276.4]],
	# White halls between Turns 6 and 7 and the return leg, and beside the pit entry.
	[9,0.0,0,[48.2,-1017.5,62.8,-1014.6,60.1,-950.9,42.8,-952.6]],
	[9,0.0,0,[69.0,-997.2,84.6,-993.5,81.9,-930.9,66.6,-932.3]],
	[9,0.0,0,[53.2,326.1,53.4,303.7,83.2,303.9,83.0,326.4]],
	[4,0.0,0,[-30.9,315.1,-30.7,291.2,-48.5,291.1,-48.7,315.0]],
	# Beyond Turn 22, inside Turn 27, and on the shore opposite the unfinished tower.
	[6,0.0,0,[-79.8,-121.7,-84.8,-88.0,-104.1,-92.2,-99.5,-123.6]],
	[8,0.0,0,[-177.1,780.1,-154.1,811.3,-168.2,822.2,-191.5,790.6]],
	[10,0.0,3,[-154.4,834.4,-124.4,860.6,-158.9,918.5,-205.1,878.7]],
	[8,0.0,2,[326.3,-1682.9,330.4,-1666.2,326.7,-1630.9,311.4,-1630.9,318.1,-1662.5]],
	[8,0.0,1,[311.4,-1618.6,321.8,-1620.9,307.7,-1562.2,297.7,-1558.5,286.5,-1565.9,290.3,-1590.0,303.3,-1588.2]],
	[9,0.0,2,[255.8,-1539.9,272.0,-1531.5,247.9,-1486.5,240.4,-1495.7]],
	[9,0.0,0,[-148.1,-190.2,-132.5,-182.0,-139.9,-167.1,-154.8,-175.3]],
]
# The planted terraces: [corner, the way they step down, the way across (plan metres), width, the
# floor heights in metres].
const TERRACES := [
	[Vector2(12.5,-272),Vector2(0,1),Vector2(1,0),17.0,[14.0,10.5,7.0,3.5]],
	[Vector2(-106.1,-290.2),Vector2(-0.53,0.848),Vector2(-0.848,-0.53),20.0,[11.0,7.0,3.5]],
]
func build_terraces() -> void:
	var paint := material(Color.WHITE)
	for item: Array in TERRACES:
		var down: Vector2 = item[1]
		var across_it: Vector2 = item[2]
		var width: float = item[3]*plan_scale
		var turn := Basis(Vector3(across_it.x,0,across_it.y),Vector3.UP,Vector3(down.x,0,down.y))
		if turn.determinant()<0.0: turn.x = -turn.x
		var corner: Vector2 = item[0]*plan_scale
		var heights: Array = item[4]
		for k in range(heights.size()):
			var deep := 8.0
			var narrow := width*(1.0-0.08*k)
			var at := corner+across_it*narrow*0.5+down*deep*(k+0.5)
			var foot := forest_floor(Vector3(at.x,0,at.y))
			if on_runoff(foot): continue
			var high: float = heights[k]
			scenery.add_box(Vector3(narrow,high+1.0,deep),Transform3D(turn,foot+Vector3.UP*(high-1.0)*0.5),paint,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,true,Color("#8d8377"))
			scenery.add_box(Vector3(narrow-1.2,0.3,deep-1.2),Transform3D(turn,foot+Vector3.UP*(high+0.1)),paint,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color("#4c6a3a"))
			taken_ground.append(Rect2(at-Vector2.ONE*width*0.5,Vector2.ONE*width))

# The tower right of the road between Turns 12 and 13 stands unfinished: bare concrete floors round
# a core, stepping in as they rise, with a crane. Its height today is an estimate from its shadow.
const UNFINISHED_TOWER := 22
func build_tower_and_plaza_roof() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var plain := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flat_points: Array = Map.FOOTPRINTS[UNFINISHED_TOWER-1][3]
	var outline := PackedVector2Array()
	var centre := Vector2.ZERO
	for k in range(0,flat_points.size(),2):
		outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		centre += outline[-1]
	centre /= outline.size()
	var foot := forest_floor(Vector3(centre.x,0,centre.y))
	var surfaces := {}
	const FLOOR := 4.6
	for level in range(2,12):
		var share := 0.86-0.045*level
		var shape := PackedVector2Array()
		for point in outline: shape.append(centre+(point-centre)*share)
		add_canopy(surfaces,shape,level*FLOOR,0.5,Color("#a59b8c"))
		for k in range(shape.size()):
			var at := centre+(shape[k]-centre)*0.93
			scenery.add_box(Vector3(0.9,FLOOR,0.9),Transform3D(Basis.IDENTITY,Vector3(at.x,foot.y+(level-0.5)*FLOOR,at.y)),paint,plain,false,Color("#8f8676"))
	# The lattice roof over the plaza between the two halves of the pit building.
	var lattice := PackedVector2Array()
	for corner: Vector2 in [Vector2(-92.5,111.5),Vector2(-18.0,111.5),Vector2(-18.0,135.0),Vector2(-92.5,135.0)]: lattice.append(corner*plan_scale)
	add_canopy(surfaces,lattice,13.0,0.6,Color("#b3ab98"))
	for x: float in [-90.0,-73.0,-55.5]:
		for z: float in [114.0,132.5]:
			scenery.add_box(Vector3(0.6,13.2,0.6),Transform3D(Basis.IDENTITY,forest_floor(Vector3(x*plan_scale,0,z*plan_scale))+Vector3.UP*6.5),paint,plain,true,Color("#d5cfc2"))
	var root := Node3D.new()
	root.name = "TowerFloorsAndPlazaRoof"
	add_child(root)
	surface_roots.append(root)
	for key: Vector2i in surfaces:
		var mesh := MeshInstance3D.new()
		mesh.mesh = (surfaces[key] as SurfaceTool).commit()
		mesh.material_override = facade_material
		root.add_child(mesh)
	scenery.add_box(Vector3(13,58,13),Transform3D(Basis.IDENTITY,foot+Vector3.UP*28.0),paint,shade,false,Color("#8a8172"))
	var mast := foot+Vector3(9,0,-4)
	var yellow := Color("#d59a2c")
	scenery.add_box(Vector3(1.6,72,1.6),Transform3D(Basis.IDENTITY,mast+Vector3.UP*36.0),paint,shade,false,yellow)
	var swing := Basis(Vector3.UP,0.9)
	scenery.add_box(Vector3(1.2,1.4,46),Transform3D(swing,mast+Vector3.UP*72.0-swing.z*14.0),paint,plain,false,yellow)
	scenery.add_box(Vector3(2.4,2.4,3.0),Transform3D(swing,mast+Vector3.UP*70.5+swing.z*7.0),paint,plain,false,Color("#6f6a60"))

# The two road bridges near the pit entry, 5640 and 5762 m into the lap: [points in plan metres, the
# metres along them at which the deck reaches full height and leaves it, width, deck colour, side
# colour]. The first carries the service road to the shore; the second, with a ramp down each side,
# is black all over. Both cross about 7 m up, an estimate from their shadows.
const ROAD_BRIDGES := [
	[[149.0,565.7,80.1,553.8,20.0,543.4,-11.3,538.0,-22.3,534.6,-26.2,532.2,-29.1,527.2,-31.1,520.1,-30.2,503.0,-28.9,486.9,-27.7,450.0],
		70.0,183.0,10.0,"#6f7a84","#dddbd2"],
	[[-43.0,352.0,-39.0,380.0,-35.5,402.0,-31.0,413.0,-22.0,419.0,0.0,421.5,18.0,424.0,25.5,429.0,27.0,440.0,23.0,503.0],
		50.0,129.0,9.0,"#2b2c2e","#232426"],
]
const BRIDGE_TOP := 7.6
func build_road_bridges() -> void:
	for item: Array in ROAD_BRIDGES:
		var flat_points: Array = item[0]
		var curve := Curve2D.new()
		var count := flat_points.size()/2
		for k in range(count):
			var here := Vector2(flat_points[k*2],flat_points[k*2+1])*plan_scale
			var before := Vector2(flat_points[maxi(k-1,0)*2],flat_points[maxi(k-1,0)*2+1])*plan_scale
			var after := Vector2(flat_points[mini(k+1,count-1)*2],flat_points[mini(k+1,count-1)*2+1])*plan_scale
			var way := (after-before).normalized()
			curve.add_point(here,-way*here.distance_to(before)*0.3,way*here.distance_to(after)*0.3)
		var length := curve.get_baked_length()
		var pieces := ceili(length/4.0)
		var half: float = item[3]*0.5
		var deck := Color(item[4])
		var sides := Color(item[5])
		var level := road(LINE).y
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Each cross-section, from the left foot over the parapets and the deck to the right foot.
		var last: Array[Vector3] = []
		var last_high := false
		var since := 0.0
		for k in range(pieces+1):
			var along := length*k/pieces
			var at := curve.sample_baked(along,true)
			var way := (curve.sample_baked(minf(along+1.0,length),true)-curve.sample_baked(maxf(along-1.0,0.0),true)).normalized()
			var right := Vector2(-way.y,way.x)
			var ground := forest_floor(Vector3(at.x,0,at.y)).y
			var raised := minf(smoothstep(0.0,1.0,along/item[1]),smoothstep(0.0,1.0,(length-along)/(length-item[2])))
			var top := lerpf(ground+0.12,level+BRIDGE_TOP,raised)
			var high := top-ground>4.6
			var under := top-1.0 if high else ground-1.0
			var section: Array[Vector3] = []
			for corner: Array in [[-half,under],[-half,top+1.0],[-half+0.35,top+1.0],[-half+0.35,top],[half-0.35,top],[half-0.35,top+1.0],[half,top+1.0],[half,under],[-half,under]]:
				var spot: Vector2 = at+right*corner[0]
				section.append(Vector3(spot.x,corner[1],spot.y))
			if k>0:
				# Where the deck leaves its embankment the wall ends in a face across it.
				var start := last.duplicate()
				if last_high!=high:
					var foot := ground-1.0
					for j: int in [0,7,8]:
						if high: start[j].y = top-1.0
						else: start[j].y = foot
					var shut: Array[Vector3] = [Vector3(last[0].x,foot,last[0].z),Vector3(last[0].x,top-1.0,last[0].z),Vector3(last[7].x,top-1.0,last[7].z),Vector3(last[7].x,foot,last[7].z)]
					bridge_face(surface,shut[0],shut[1],shut[2],shut[3],sides)
					bridge_face(surface,shut[3],shut[2],shut[1],shut[0],sides)
				for j in range(8): bridge_face(surface,start[j],start[j+1],section[j+1],section[j],deck if j==3 else sides)
				since += length/pieces
				if high and since>=16.0:
					var foot_at := Vector3(at.x,ground,at.y)
					if clear_of_road(foot_at,WALL+3.0) and not on_runoff(foot_at) and (pit_route==null or not pit_route.bounds.grow(1.0).has_point(at) or clear_of_road(foot_at,31.0)):
						since = 0.0
						var tall := top-1.0-ground
						scenery.add_box(Vector3(half*1.1,tall+0.6,1.2),Transform3D(Basis(Vector3(right.x,0,right.y),Vector3.UP,Vector3(right.x,0,right.y).cross(Vector3.UP)),foot_at+Vector3.UP*(tall*0.5-0.2)),material(Color.WHITE),GeometryInstance3D.SHADOW_CASTING_SETTING_ON,true,sides)
				var hit: Variant = null
				for i in range(centres.size()-1):
					if flat(centres[i]).distance_squared_to(at)>400.0: continue
					hit = Geometry2D.segment_intersects_segment(Vector2(last[4].x,last[4].z).lerp(Vector2(last[3].x,last[3].z),0.5),at,flat(centres[i]),flat(centres[i+1]))
					if hit!=null: pavement_profile.spans.append(Vector2(i*STEP,half))
				taken_ground.append(Rect2(at-Vector2.ONE*(half+2.0),Vector2.ONE*(half+2.0)*2.0))
			last = section
			last_high = high
		surface.index()
		var mesh := MeshInstance3D.new()
		mesh.name = "RoadBridge"
		mesh.mesh = surface.commit()
		mesh.material_override = material(Color.WHITE)
		add_child(mesh)

func bridge_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	var normal := (c-a).cross(b-a)
	if normal.length_squared()<0.0001: normal = (d-a).cross(c-a)
	surface.set_normal(normal.normalized())
	surface.set_color(colour)
	for point: Vector3 in [a,b,c,a,c,d]: surface.add_vertex(point)

# The round plaza inside Turn 13: a white dome in the middle of the surveyed rings, a thin mast
# beside it, and a row of young trees along the road. The mast's height is an estimate from its
# shadow.
const PLAZA := Vector2(404.0,-1847.0)
func build_turn_13_plaza() -> void:
	var foot := forest_floor(Vector3(PLAZA.x,0,PLAZA.y))
	var dome := SphereMesh.new()
	dome.radius = 13.0
	dome.height = 16.0
	dome.radial_segments = 20
	dome.rings = 8
	var item := MeshInstance3D.new()
	item.name = "PlazaDome"
	item.mesh = dome
	item.material_override = material(Color("#eeece6"))
	item.position = foot
	add_child(item)
	scenery.add_box(Vector3(0.6,44,0.6),Transform3D(Basis.IDENTITY,foot+Vector3(16,22,6)),material(Color.WHITE),GeometryInstance3D.SHADOW_CASTING_SETTING_ON,true,Color("#d9dcdc"))
	taken_ground.append(Rect2(PLAZA-Vector2.ONE*18.0,Vector2.ONE*36.0))
	planted_rows.append(["broadleaf",LINE+2120.0,-30.0,23,9.0,4.5])

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Red Sea to the west; the city inland, its towers highest to the east.
	return [[200,340,"sea",0,0],[20,170,"city",2.0,0.45],[340,20,"city",1.0,0.5],[170,200,"city",1.0,0.5]]
