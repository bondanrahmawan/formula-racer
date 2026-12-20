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
const Map := preload("res://src/tracks/jeddah_map.gd")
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
	pit_from = -300.0
	pit_to = 165.0
	pit_box_from = -150.0
	# The pit lane runs on the left of the start straight, inside the lap.
	pit_side = -1.0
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
	# The escape roads are asphalt.
	runoff_paved = true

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

# Paved escape roads beyond the heavy braking zones of Turn 1/2, Turn 4, Turn 13, Turn 22 and Turn 27.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 1, 3, 21, 26]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func runoff_paved_at(_s: float) -> bool:
	return true

# Saudi emerald-green and dark asphalt painted tarmac run-off aprons at key braking zones.
const APRON_GREEN := Color("#1a7a4c")
const APRON_DARK := Color("#2c353d")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	for i in [0, 1, 3, 12, 21, 26]:
		if at>=bends[i].x-14 and at<=bends[i].y+12:
			return APRON_GREEN if at < bends[i].y else APRON_DARK
	return APRON_DARK

func tree_excluded(_s: float,_side: float) -> bool:
	return true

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

func build_barriers() -> void:
	pass

func build_scenery() -> void:
	build_start_bridge("J E D D A H")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	build_buildings(Map.FOOTPRINTS,FACADES)
	build_bridged_buildings()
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
	build_palm_avenues()
	build_infield_groves()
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
# scale: each may lie up to about 40 m from the real one. Each is [name, roofed, the front corner
# nearer the start and the other, as (lap metres, lane), depth in metres]. The seats face the
# nearest part of the road.
const Banks := preload("res://src/tracks/terrace_batch.gd")
const CENTRAL := [
	["CentralA",true,Vector2(790.0,70.0),Vector2(845.0,24.0),24.0],
	["CentralB",true,Vector2(885.0,22.0),Vector2(960.0,22.0),18.0],
	["CentralC",true,Vector2(1140.0,80.0),Vector2(1215.0,28.0),26.0],
	["CentralD",false,Vector2(1335.0,30.0),Vector2(1455.0,60.0),22.0],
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
				if since_pillar>=18.0 and clear_of_road(foot,WALL+2.0):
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
const PROMENADE := 6.0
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
			if not is_inf(shore) and not is_inf(shore_end) and minf(shore,shore_end)>CORNICHE_FROM+PROMENADE+2.0:
				var inner := level_strip(s,end,CORNICHE_FROM,CORNICHE_FROM,shore-PROMENADE,shore_end-PROMENADE,deck)
				add_quad(lawn if span==GARDENS else asphalt,inner[0],inner[1],inner[2],inner[3])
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
				for k in range(3): mark_cells(corniche_cells,s+k*3.4,CORNICHE_FROM,shore)
			s = end
			shore = shore_end
	for part: Array in [[lawn,Color("#5f7f3f"),"CornicheLawn"],[asphalt,Color("#55585b"),"CornicheRoad"],[paving,Color("#d8ccb4"),"Promenade"],[quay,Color("#b9ab92"),"Quay"]]:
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
				while span==GARDENS and 26.0+row*12.0<shore-PROMENADE-4.0:
					planted_rows.append(["palm",s+(row%2)*12.0,26.0+row*12.0,1,24.0,9.0+1.5*sin(s*0.3+row)])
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

# Groves of palms on round lawns between the two legs, where the reclaimed ground is otherwise
# bare sand; the real parks there are smaller patches along the return leg. Each lawn lies midway
# between the legs and is as wide as the strip allows, at most 28 m across its radius. The lawns
# are one mesh so the palms may stand on them.
var grove_centres: Array[Vector2] = []
func build_infield_groves() -> void:
	var lawn := SurfaceTool.new()
	lawn.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := LINE+2500.0
	while s<LINE+3500.0 and grove_centres.size()<5:
		var apart := legs_apart(s)
		var radius := minf(28.0,apart*0.5-WALL-6.0)
		var centre := forest_floor(road(s,-apart*0.5))
		s += 125.0
		if radius<12.0 or not clear_of_road(centre,radius+WALL+4.0) or not tree_allowed(centre) or in_water(flat(centre),radius+4.0): continue
		centre.y += 0.06
		var ring: Array[Vector3] = []
		for k in range(8):
			var angle := TAU*k/8.0+0.2
			ring.append(centre+Vector3(cos(angle),0,sin(angle))*radius*(1.0+0.1*sin(k*2.1+s)))
		for k in range(0,8,2):
			add_quad(lawn,centre,ring[k],ring[(k+2)%8],ring[k+1])
		var station := s-125.0
		var rows := floori((radius-6.0)/9.0)
		for row in range(-rows,rows+1):
			var half := sqrt(maxf(0.0,(radius-5.0)*(radius-5.0)-row*row*81.0))
			var count := maxi(1,floori(half*2.0/11.0)+1)
			planted_rows.append(["palm",station-(count-1)*5.5,-apart*0.5+row*9.0,count,11.0,8.0+row*0.8])
		grove_centres.append(Vector2(centre.x,centre.z))
	if grove_centres.is_empty(): return
	lawn.set_material(material(Color("#5f7f3f")))
	var item := MeshInstance3D.new()
	item.name = "InfieldLawns"
	item.mesh = lawn.commit()
	add_child(item)

# How far apart the centrelines are, left of the return leg at station s: out to the first other
# part of the road, or INF past 400 m.
func legs_apart(s: float) -> float:
	var out := WALL+2.0
	while out<400.0:
		if not clear_of_road(road(s,-out),WALL+2.0): return out+WALL+2.0
		out += 2.0
	return INF

const Dressing := preload("res://src/tracks/dressing.gd")

# Whether fans may stand at this ground point: out of the water, off mapped buildings and stands,
# and off the groves' lawns.
func crowd_open(location: Vector3) -> bool:
	var at := flat(location)
	if in_water(at,2.0) or in_building(at,6.0): return false
	for centre in grove_centres:
		if at.distance_to(centre)<36.0: return false
	return true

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
	# Hardstanding behind the garages, ending before the return leg narrows
	# the paddock. The slab sits just above the level reclaimed ground.
	var apron_frame := Basis(across(LINE),Vector3.UP,-direction(LINE))
	var apron := road(LINE-70,-32.0)-Vector3.UP*(GROUND_BELOW+0.12)
	scenery.add_box(Vector3(28,0.36,210),Transform3D(apron_frame,apron),paint,no_shadow,false,Color("#84878b"))
	# Two ribbon-glazed hospitality levels sit directly on the eleven garage bays.
	# A continuous pale roof ties the inclined fins together.
	var shell := Color("#e9eceb")
	for i in 11:
		var station := LINE+pit_from+pit_box_at(i)
		var frame := Basis(across(station),Vector3.UP,-direction(station))
		var foot := road(station,-21.0)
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

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Red Sea to the west; the city inland, its towers highest to the east.
	return [[200,340,"sea",0,0],[20,170,"city",2.0,0.45],[340,20,"city",1.0,0.5],[170,200,"city",1.0,0.5]]
