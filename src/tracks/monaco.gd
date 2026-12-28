extends "res://src/tracks/mapped_city.gd"

# Bacinger map, rotated into game coordinates from the grid on Boulevard Albert Ier.
# https://raw.githubusercontent.com/bacinger/f1-circuits/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/mc-1929.geojson
const LAP_METRES := 3337.0
const POINTS := [
	Vector2(0.00,0.00), Vector2(0.00,-39.98), Vector2(2.87,-91.58), Vector2(7.59,-124.82),
	Vector2(12.64,-150.05), Vector2(19.17,-176.08), Vector2(26.72,-193.76), Vector2(34.63,-209.48),
	Vector2(38.77,-219.23), Vector2(41.39,-227.95), Vector2(42.68,-241.58), Vector2(43.63,-249.98),
	Vector2(47.04,-254.55), Vector2(54.43,-256.87), Vector2(71.87,-258.55), Vector2(87.00,-257.08),
	Vector2(107.96,-256.68), Vector2(137.19,-256.23), Vector2(163.29,-257.13), Vector2(230.74,-266.98),
	Vector2(268.35,-271.74), Vector2(302.28,-272.42), Vector2(325.30,-271.06), Vector2(343.94,-274.93),
	Vector2(398.71,-291.97), Vector2(422.53,-298.02), Vector2(456.43,-300.73), Vector2(484.42,-300.68),
	Vector2(511.22,-301.37), Vector2(526.67,-304.45), Vector2(546.16,-313.14), Vector2(563.97,-327.12),
	Vector2(574.66,-339.52), Vector2(580.59,-353.28), Vector2(582.08,-368.34), Vector2(581.54,-382.80),
	Vector2(578.18,-399.11), Vector2(572.88,-414.91), Vector2(562.55,-425.59), Vector2(552.89,-437.63),
	Vector2(548.16,-443.13), Vector2(543.87,-448.91), Vector2(540.26,-461.22), Vector2(540.08,-471.35),
	Vector2(543.57,-479.95), Vector2(551.03,-491.36), Vector2(557.66,-499.18), Vector2(577.56,-518.14),
	Vector2(679.76,-622.33), Vector2(686.92,-629.85), Vector2(696.11,-631.13), Vector2(706.41,-626.52),
	Vector2(713.01,-619.29), Vector2(717.04,-608.83), Vector2(716.61,-597.78), Vector2(715.56,-588.72),
	Vector2(715.39,-581.22), Vector2(718.59,-571.78), Vector2(722.81,-564.33), Vector2(730.51,-549.42),
	Vector2(735.33,-536.49), Vector2(736.84,-528.86), Vector2(739.49,-524.11), Vector2(744.46,-521.94),
	Vector2(750.68,-522.85), Vector2(755.79,-526.85), Vector2(758.08,-533.26), Vector2(755.93,-539.29),
	Vector2(749.16,-545.87), Vector2(730.84,-577.45), Vector2(728.63,-584.73), Vector2(729.49,-591.34),
	Vector2(731.96,-596.16), Vector2(735.02,-600.55), Vector2(746.28,-604.46), Vector2(763.10,-606.33),
	Vector2(772.40,-608.38), Vector2(781.99,-610.73), Vector2(795.18,-613.34), Vector2(809.00,-612.39),
	Vector2(815.73,-607.73), Vector2(816.83,-596.12), Vector2(804.97,-530.87), Vector2(785.28,-464.82),
	Vector2(768.68,-423.37), Vector2(752.64,-394.43), Vector2(727.62,-362.27), Vector2(700.34,-335.93),
	Vector2(661.76,-304.24), Vector2(609.79,-281.75), Vector2(579.32,-271.81), Vector2(520.79,-253.96),
	Vector2(482.07,-246.43), Vector2(425.75,-241.29), Vector2(389.89,-240.77), Vector2(370.78,-239.89),
	Vector2(366.83,-234.95), Vector2(365.92,-230.25), Vector2(364.02,-224.91), Vector2(360.87,-219.85),
	Vector2(352.60,-218.22), Vector2(341.20,-217.93), Vector2(329.87,-226.72), Vector2(323.17,-228.13),
	Vector2(223.19,-229.19), Vector2(173.42,-229.07), Vector2(127.56,-228.40), Vector2(114.88,-228.29),
	Vector2(106.41,-228.04), Vector2(99.57,-222.72), Vector2(87.55,-205.56), Vector2(77.05,-188.74),
	Vector2(68.13,-171.70), Vector2(63.54,-159.33), Vector2(57.43,-137.51), Vector2(51.78,-99.45),
	Vector2(50.84,-89.93), Vector2(52.70,-83.04), Vector2(57.37,-75.97), Vector2(68.42,-65.19),
	Vector2(75.61,-56.42), Vector2(78.04,-47.76), Vector2(77.79,-35.78), Vector2(80.28,47.23),
	Vector2(81.84,61.94), Vector2(82.32,66.62), Vector2(81.14,72.63), Vector2(76.87,76.96),
	Vector2(68.21,81.35), Vector2(59.79,84.08), Vector2(57.18,89.33), Vector2(57.05,101.10),
	Vector2(62.30,128.69), Vector2(67.68,149.67), Vector2(73.81,166.49), Vector2(85.22,189.00),
	Vector2(100.61,209.72), Vector2(112.74,219.19), Vector2(126.55,228.23), Vector2(133.48,232.58),
	Vector2(136.62,237.30), Vector2(139.09,250.79), Vector2(136.05,257.32), Vector2(128.80,260.33),
	Vector2(98.02,263.93), Vector2(81.10,264.22), Vector2(70.17,262.90), Vector2(60.67,260.09),
	Vector2(55.20,254.59), Vector2(52.01,250.21), Vector2(53.14,241.16), Vector2(52.74,233.69),
	Vector2(51.14,224.36), Vector2(37.36,201.40), Vector2(27.91,179.96), Vector2(20.46,163.85),
	Vector2(14.33,134.45), Vector2(3.04,53.44), Vector2(0.48,27.47)
]
const BENDS := [
	[8,15,"SAINTE DEVOTE"],
	[17,26,"BEAU RIVAGE"],
	[27,34,"MASSENET"],
	[38,46,"CASINO"],
	[48,55,"MIRABEAU HAUTE"],
	[61,68,"GRAND HOTEL HAIRPIN"],
	[70,75,"MIRABEAU BAS"],
	[78,82,"PORTIER"],
	[83,90,"TUNNEL"],
	[94,103,"NOUVELLE CHICANE"],
	[106,111,"TABAC"],
	[115,122,"SWIMMING POOL ENTRY"],
	[124,131,"SWIMMING POOL EXIT"],
	[137,144,"LA RASCASSE"],
	[146,153,"ANTHONY NOGHES"]
]

# Half the road's width: Monaco's streets are narrower than a permanent circuit.
const HALF := 6.5
# The two legs of the hotel hairpin run side by side about 14 m apart on the map. Each is eased
# outward until their roads and curbs clear each other by this much, with one rail between them.
const HAIRPIN_CLEARANCE := 0.4
# Samples along the lap between the nearest points of the two legs.
const LEGS_APART := 27
# Steel rails stand this far beyond the road edge, with a catch fence this tall on top, in metres.
const RAIL_OFFSET := 2.9
const FENCE_HEIGHT := 3.2

# The pit lane's middle on the plan, from OpenStreetMap ways 850261588 (Voie des stands) and
# 1388331347 (Sortie des stands): it turns off between La Rascasse and Anthony Noghes, runs between
# the harbour and the start straight, and rejoins after Sainte Devote. The first bend is eased to
# a radius of about 17 m and stands up to 7 m from the map. The game's garages stand beside the
# road, 16 m nearer to it than the real ones, so from 220 m into the lane the path comes over to
# meet them, and the points beside the straight only join the two paths.
const PIT_LANE := [
	Vector2(101.7,251.6), Vector2(95.9,251.9), Vector2(92.2,251.7), Vector2(88.7,250.7),
	Vector2(85.4,249.0), Vector2(82.5,246.7), Vector2(80.2,243.8), Vector2(78.6,240.5),
	Vector2(77.6,237.0), Vector2(79.8,215.5), Vector2(76.0,205.5), Vector2(71.0,196.6),
	Vector2(64.8,185.5), Vector2(58.6,170.8), Vector2(51.0,150.5), Vector2(44.6,127.5),
	Vector2(38.8,110.1), Vector2(17.4,71.0), Vector2(15.1,51.5), Vector2(12.0,2.7),
	Vector2(12.4,-46.4), Vector2(15.8,-95.2), Vector2(23.8,-143.0), Vector2(50.6,-226.0),
	Vector2(53.4,-232.0), Vector2(57.0,-237.8), Vector2(61.5,-242.4), Vector2(66.7,-245.6),
	Vector2(73.0,-248.0), Vector2(80.0,-249.6), Vector2(99.4,-252.5)
]

# The town, the shoreline and the ground heights, from OpenStreetMap and EU-DEM.
const Map := preload("res://src/tracks/monaco_map.gd")
const Harbour := preload("res://src/tracks/monaco_harbour.gd")
const Stands := preload("res://src/tracks/monaco_stands.gd")
const Landmarks := preload("res://src/tracks/monaco_landmarks.gd")
const Dressing := preload("res://src/tracks/dressing.gd")
const Gardens := preload("res://src/tracks/monaco_gardens.gd")
# Wall colours of the mapped buildings: pastel plaster and pale stone, then the Hotel de Paris, the
# Casino, the Cafe de Paris, the Fairmont and the Yacht Club.
const FACADES := [Color("#e2d4bd"),Color("#d4ad92"),Color("#ead9b4"),Color("#d7b591"),Color("#efe8da"),Color("#e9c9a4"),
	Color("#d9d6cd"),Color("#e6c3ae"),Color("#f0e4c8"),Color("#e9d5a8"),Color("#ecdcbc"),Color("#f1efe8"),Color("#dfe4e6")]
# The road keeps this far clear of every building: the pavement behind the fence.
const STREET_GAP := 14.0
# The quay beside the road ends this far from the centreline; the map's shoreline is cut to match.
const QUAY_LANE := 17.0
# How far out over the water the Fairmont reaches.
const SEA_LEGS := 36.0

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.139,-0.99)
	land_tint = Color("#7a7a68")
	city_tint = Color("#d2c3ad")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 22.0
	set_road_width(HALF)
	runoff_paved = true
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Approximate heights, in metres above the sea, at lap distances anchored to the corners: the
	# climb from Sainte Devote to Casino Square, the descent through Mirabeau to a level terrace
	# around the hotel hairpin, so its two side-by-side legs stand at one height, then the steep
	# drop past Mirabeau Bas and Portier to the harbour front.
	apply_profile([Vector2(0,3),Vector2(230,3.6),Vector2(302,5),Vector2(420,13.5),
		Vector2(610,30),Vector2(736,39.5),Vector2(853,44),Vector2(940,43.5),
		Vector2(1010,41),Vector2(1130,31.8),Vector2(1210,28),Vector2(1370,28),
		Vector2(1438,23),Vector2(1515,14.5),Vector2(1590,8),Vector2(1680,6.2),
		Vector2(1900,5.6),Vector2(2040,3.1),Vector2(2130,2),Vector2(2843,2),Vector2(LAP_METRES,3)],LAP_METRES)
	# Estimated street crossfalls. Preserve a common terrace at the hairpin.
	apply_banking([
		[bends[0].x,bends[0].y,1.25],
		[bends[2].x,bends[2].y,1.55],
		[bends[3].x,bends[3].y,-0.85],
		[bends[4].x,bends[4].y,1.2],
		[bends[7].x,bends[7].y,1.1],
		[bends[8].x,bends[8].y,0.9],
		[bends[10].x,bends[10].y,1.4],
		[bends[13].x,bends[13].y,1.0]
	],36.0)
	rolling_terrain = true
	grid_spacing = 8.0
	terrain_margin = 6.0
	# Steep urban terraces let the upper streets keep their elevation above the tunnel.
	terrain_clearance_grade = 0.82
	embankment_width = 25.0
	# Keep transitions compact between the stacked streets at Mirabeau and Portier.
	embankment_most = embankment_width
	# The town lines the streets in place of trackside furniture.
	trackside_furniture = false
	pit_from = -337
	pit_to = 334
	pit_taper = 27
	pit_box_from = -62
	# The limit ends beside the road, before the way out after Sainte Devote.
	pit_limit_to = 530
	# Behind the rail, just before the lane turns off.
	pit_in_sign = Vector2(-14,11.6)
	for point: Vector2 in PIT_LANE: pit_survey.append(point*plan_scale)
	pit_stretches = [Vector2(27,264),Vector2(540,644)]
	pit_path_join = 8.0
	pit_path_level = Vector2(11.5,14.0)
	sprint_finish = bends[3].y+18
	grass_color = Color("#756d64")
	verge_color = Color("#777571")
	cover_tints = {GroundCover.GRASS:Color("#6f9148")}
	load_shore()
	tunnel_start = floorf(bends[7].y+16)
	tunnel_end = tunnel_start+10.0*ceilf((floorf(bends[8].y)-tunnel_start)/10.0)

# The sea and the harbour, as outlines on the ground, and their edge as short lines [from, to],
# listed by SHORE_CELL-metre squares for quick distances.
var sea: Array[PackedVector2Array] = []
var sea_rects: Array[Rect2] = []
var shore: Array = []
var shore_cells := {}
const SHORE_CELL := 48.0
const SHORE_REACH := 64.0

func world_outline(flat_points: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in range(0,flat_points.size(),2): points.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
	return points

func load_shore() -> void:
	for flat_points: Array in Map.SEA:
		var outline := world_outline(flat_points)
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for point in outline: bounds = bounds.expand(point)
		sea.append(outline)
		sea_rects.append(bounds)
	for flat_points: Array in Map.SHORE:
		var line := world_outline(flat_points)
		for k in range(line.size()-1):
			var edge := [line[k],line[k+1]]
			shore.append(edge)
			var low := ((line[k].min(line[k+1])-Vector2.ONE*SHORE_REACH)/SHORE_CELL).floor()
			var high := ((line[k].max(line[k+1])+Vector2.ONE*SHORE_REACH)/SHORE_CELL).floor()
			for x in range(int(low.x),int(high.x)+1):
				for z in range(int(low.y),int(high.y)+1):
					var key := Vector2i(x,z)
					if not shore_cells.has(key): shore_cells[key] = []
					shore_cells[key].append(edge)

# Godot's test answers wrongly for the rare point whose ray runs through a corner of the outline,
# so a point just beside it must agree, or a third decides.
func in_sea(at: Vector2) -> bool:
	var first := within_sea(at)
	if within_sea(at+Vector2(0.013,0.029))==first: return first
	return within_sea(at+Vector2(-0.031,0.017))

func within_sea(at: Vector2) -> bool:
	for k in range(sea.size()):
		if sea_rects[k].has_point(at) and Geometry2D.is_point_in_polygon(at,sea[k]): return true
	return false

# Metres from a ground point to the water's edge, at most SHORE_REACH.
func shore_distance_near(at: Vector2) -> float:
	var best := SHORE_REACH
	for edge: Array in shore_cells.get(Vector2i((at/SHORE_CELL).floor()),[]):
		best = minf(best,at.distance_to(Geometry2D.get_closest_point_to_segment(at,edge[0],edge[1])))
	return best

var _lowest_road := INF
func lowest_road() -> float:
	if is_inf(_lowest_road):
		for point in centres: _lowest_road = minf(_lowest_road,point.y)
	return _lowest_road

func water_level() -> float:
	return lowest_road()-SEA_BELOW_ROAD

func quay_level() -> float:
	return lowest_road()-0.1

# Metres from each centreline point to the water on the driver's left, where that is nearer than
# the embankment reaches: the road's level verge runs to a quay wall there. INF elsewhere.
var sea_limits := PackedFloat32Array()
func find_sea_limits() -> void:
	sea_limits.resize(centres.size())
	sea_limits.fill(INF)
	for i in range(centres.size()):
		var lane := QUAY_LANE
		while lane<embankment_width:
			if in_sea(flat(road(i*STEP,-lane-0.5))):
				sea_limits[i] = lane
				break
			lane += 1.0

func sea_limit(s: float) -> float:
	if sea_limits.is_empty(): return INF
	return sea_limits[clampi(roundi(fposmod(s,length_m)/STEP),0,sea_limits.size()-1)]

func build_ground() -> void:
	find_sea_limits()
	super.build_ground()

func embankment_reach_at(s: float, side: float) -> float:
	var reach := super.embankment_reach_at(s,side)
	return reach if side>0.0 else minf(reach,sea_limit(s))

func bank_point(s: float, side: float, start: float, width: float, fraction: float) -> Vector3:
	if side<0.0 and not is_inf(sea_limit(s)): return road(s,side*lerpf(start,width,fraction))
	return super.bank_point(s,side,start,width,fraction)

# The town climbs from the harbour as surveyed, always below the streets and no steeper near them
# than terrain_clearance_grade. The quays are level, and the bed lies well below the water.
func apply_dem_hills() -> void:
	var count := hill_heights.size()
	const FAR := 132.0
	var distance := PackedFloat32Array()
	distance.resize(count)
	distance.fill(FAR)
	var ceiling := PackedFloat32Array()
	ceiling.resize(count)
	ceiling.fill(INF)
	var radius := ceili(FAR/grid_spacing)
	for i in range(0,centres.size()-1,4):
		var p := centres[i]
		var cell := (Vector2(p.x,p.z)-hill_origin)/grid_spacing
		var clearance := (PIT_EDGE+2.0 if paved_pit_side(i*STEP)!=0.0 else VERGE)+terrain_margin
		for z in range(maxi(0,floori(cell.y)-radius),mini(hill_rows,ceili(cell.y)+radius+1)):
			for x in range(maxi(0,floori(cell.x)-radius),mini(hill_columns,ceili(cell.x)+radius+1)):
				var d := cell.distance_to(Vector2(x,z))*grid_spacing
				var k := z*hill_columns+x
				distance[k] = minf(distance[k],d)
				ceiling[k] = minf(ceiling[k],p.y+maxf(0.0,d-clearance)*terrain_clearance_grade-0.35)
	var quay := quay_level()-0.25
	var pool := Rect2(Harbour.POOL.position*plan_scale,Harbour.POOL.size*plan_scale).grow(10.0)
	var square := Landmarks.SQUARE*plan_scale
	var square_level := INF
	for i in range(0,centres.size()-1,4):
		if flat(centres[i]).distance_to(square)<60.0: square_level = minf(square_level,centres[i].y-0.5)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var edge := shore_distance_near(at)
			if edge<2.0 or in_sea(at):
				hill_heights[k] = water_level()-3.0
				continue
			var height := lerpf(hill_heights[k],sample_dem(at/plan_scale),smoothstep(18.0,60.0,distance[k]))
			# The survey includes the buildings' roofs round Casino Square and beside the pool, which are level.
			if not is_inf(square_level): height = lerpf(square_level,height,smoothstep(45.0,80.0,at.distance_to(square)))
			height = quay-0.5 if pool.has_point(at) else maxf(height,quay)
			if edge<SHORE_REACH: height = minf(height,quay+maxf(0.0,edge-12.0)*1.2)
			hill_heights[k] = minf(height,ceiling[k])
	grade_to_pit_route(true)

# The parks and lawns (monaco_gardens.gd), painted on the ground.
func surveyed_cover() -> Array:
	return Gardens.cover()

var gardens: Array[PackedVector2Array] = []
var garden_rects: Array[Rect2] = []
func in_garden(at: Vector2) -> bool:
	if gardens.is_empty():
		for flat_points: Array in Map.GREEN:
			var outline := world_outline(flat_points)
			var bounds := Rect2(outline[0],Vector2.ZERO)
			for point in outline: bounds = bounds.expand(point)
			gardens.append(outline)
			garden_rects.append(bounds)
	for k in range(gardens.size()):
		if garden_rects[k].has_point(at) and Geometry2D.is_point_in_polygon(at,gardens[k]): return true
	return false

func on_dry_ground(location: Vector3) -> bool:
	return not in_sea(flat(location)) and shore_distance_near(flat(location))>1.0

func open_ground(location: Vector3) -> bool:
	return on_dry_ground(location) and not in_building(flat(location),3.5)

var crowd_ground := []
func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	if shore_distance_near(at)<6.0 or in_sea(at) or in_building(at,2.5) or Dressing.in_crowd(crowd_ground,at): return false
	for rect in taken_ground:
		if rect.grow(2.0).has_point(at): return false
	return true

# The gardens are planted; a few trees stand in the streets.
func mapped_tree_chance(at: Vector2) -> Vector2:
	return Vector2(0.42,0.2) if in_garden(at) else Vector2(0.018,0.004)

func adjust_centreline(count: int) -> void:
	var gap := 2.0*(half_width+1.05)+HAIRPIN_CLEARANCE
	var push := PackedVector3Array()
	push.resize(count)
	push.fill(Vector3.ZERO)
	var original := centres.duplicate()
	for attempt in range(4):
		for pair in side_by_side(count,gap+0.3):
			var away := centres[pair.x]-centres[pair.y]
			away.y = 0
			var need := gap+0.3-away.length()
			if need>0: push[pair.x] += away.normalized()*need*0.5
		# Spread each push along the road so the leg bends out gradually.
		for k in range(12):
			var source := push.duplicate()
			for i in range(count):
				push[i] = (source[posmod(i-1,count)]+source[i]*2+source[(i+1)%count])/4.0
		for i in range(count): centres[i] = original[i]+push[i]

# The escape road on the outside of Sainte Devote.
func has_outside_runoff(s: float) -> bool:
	return s>=bends[0].x-12 and s<bends[0].y+10

var tunnel_start: float
var tunnel_end: float
var tunnel_lights: Array[OmniLight3D] = []
var tunnel_bounds := AABB()
var tunnel_lights_on := true

func update_lights(view: Vector3) -> void:
	super.update_lights(view)
	if tunnel_lights.is_empty(): return
	var near := tunnel_bounds.has_point(view)
	if near!=tunnel_lights_on:
		tunnel_lights_on = near
		for light in tunnel_lights:
			light.visible = near

func tunnel_cover(s: float) -> float:
	var station := fposmod(s,length_m)
	return smoothstep(0.0,18.0,minf(station-tunnel_start,tunnel_end-station))

func build_scenery() -> void:
	build_start_bridge("M O N A C O")
	build_pit_garages(Color("#a84d43"))
	build_corner_boards(BENDS,[0,4,5,9,13])
	build_rails()
	build_tunnel()
	Harbour.new(self).build()
	build_buildings(Map.FOOTPRINTS,FACADES)
	facade_material.set_shader_parameter("old_town",true)
	Stands.build(self)
	build_street_lamps()
	build_dressing()
	tree_mix = {"palm":0.5,"stone_pine":0.25,"broadleaf":0.25}
	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	build_forest(rng,160)

const ROAD_SHADE_LIFT := 1.55
# The slopes among the paving and the lawns are grassed (trackside_ground.gdshader).
const SLOPE_TURF := Color("#66803f")

func build_tunnel() -> void:
	for mat: ShaderMaterial in ground_materials.values(): mat.set_shader_parameter("slope_turf",SLOPE_TURF)
	for mat: ShaderMaterial in pavement_materials.values():
		mat.set_shader_parameter("tunnel",Vector2(tunnel_start,tunnel_end))
		mat.set_shader_parameter("shade_lift",ROAD_SHADE_LIFT)
	# Follow the road through the tunnel so the portals and roof clear both lanes.
	var lamp := StandardMaterial3D.new()
	lamp.emission_enabled = true
	lamp.emission = Color("#ffe3af")
	lamp.emission_energy_multiplier = 2.0
	# The roof and the wall share one material, which paints the lamps' light and the boards.
	var lined := ShaderMaterial.new()
	lined.shader = preload("res://src/tracks/monaco_tunnel.gdshader")
	lined.set_shader_parameter("board_art",BOARD_ART)
	barrier_materials["monaco_tunnel"] = lined
	var number := 0
	for s in range(int(tunnel_start),int(tunnel_end),10):
		var middle := road(s+5)
		var facing := Basis.looking_at(road(s+10)-road(s),Vector3.UP)
		scenery.add_box(Vector3(2*half_width+6,1.2,11),Transform3D(facing,middle+Vector3.UP*7.2),lined,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Color(0,1,0))
		# The hill side is walled; the other opens on the sea between pillars.
		scenery.add_box(Vector3(0.55,7.4,10.7),Transform3D(facing,road(s+5,wall_at(s+5,1)+0.72)+Vector3.UP*3.35),lined,
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Color((number/2*3%8)/16.0,0,0))
		number += 1
		var pillar := block(Vector3(0.9,7,1.4),road(s+5,-wall_at(s+5,-1)-0.68)+Vector3.UP*3.4,Color("#d7c8b4"))
		pillar.rotation.y = facing.get_euler().y
		var strip := road(s+5,-3.6)+Vector3.UP*6.52
		scenery.add(scenery.unit_box,Transform3D(facing*Basis.from_scale(Vector3(0.45,0.12,6.4)),strip),lamp,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Color.WHITE,0.0,0.0)
		if (s-int(tunnel_start))%30==10:
			var light := OmniLight3D.new()
			light.position = strip-Vector3.UP*0.3
			light.light_color = lamp.emission
			light.light_energy = 1.3
			light.omni_range = 19.0
			light.omni_attenuation = 0.75
			light.visible = false
			add_child(light)
			tunnel_lights.append(light)
	tunnel_lights_on = false
	if not tunnel_lights.is_empty():
		tunnel_bounds = AABB(tunnel_lights[0].position,Vector3.ZERO)
		for light in tunnel_lights:
			tunnel_bounds = tunnel_bounds.expand(light.position)
		tunnel_bounds = tunnel_bounds.grow(180.0)

# The ground the streets and the stands take, cut out of the mapped buildings: STREET_GAP from the
# road, and past the garages on the pits' side. Buildings may stand over the tunnel, so its stretch
# is kept in short pieces apart.
var tunnel_bands: Array[PackedVector2Array] = []
var tunnel_rects: Array[Rect2] = []
var tunnel_feet := PackedFloat32Array()
func _build_road_bands() -> void:
	_road_bands.clear()
	_road_band_rects.clear()
	tunnel_bands.clear()
	tunnel_rects.clear()
	tunnel_feet.clear()
	const PIECE := 40
	var last := centres.size()-1
	for from in range(0,last,PIECE):
		var run := PackedVector2Array()
		for i in range(from,mini(from+PIECE,last)+1,2):
			var s := i*STEP
			if s>tunnel_start and s<tunnel_end:
				if run.size()>1: _append_road_band(run,STREET_GAP)
				run = PackedVector2Array()
			else: run.append(flat(centres[i]))
		if run.size()>1: _append_road_band(run,STREET_GAP)
	var s := tunnel_start-20.0
	while s<tunnel_end:
		# Where the water lies close beside the road the Fairmont stands over it on legs, so nothing
		# of the hotel comes down between the road and the sea.
		var outer := SEA_LEGS if in_sea(flat(road(s+10.0,-SEA_LEGS))) else STREET_GAP
		if s<tunnel_start and outer<SEA_LEGS:
			s += 20.0
			continue
		var piece := PackedVector2Array()
		for k in range(6): piece.append(flat(road(minf(s+k*4.0,tunnel_end),-outer)))
		for k in range(5,-1,-1): piece.append(flat(road(minf(s+k*4.0,tunnel_end),STREET_GAP if s>=tunnel_start else 1.0-STREET_GAP)))
		tunnel_bands.append(piece)
		tunnel_rects.append(bounds_of(piece))
		tunnel_feet.append(road(s+10.0).y+7.2)
		s += 20.0
	# Beside the road the pit lane and its garages; elsewhere the lane's own path and its walls.
	var beside := pit_stretches[0].y
	while beside<pit_stretches[1].x:
		var length := minf(60.0,pit_stretches[1].x-beside)
		var strip := PackedVector2Array()
		for k in range(7): strip.append(flat(road(LINE+pit_from+beside+k*length/6.0)))
		for k in range(6,-1,-1): strip.append(flat(road(LINE+pit_from+beside+k*length/6.0,pit_side*PIT_BUILDING_GAP)))
		keep_open(strip)
		beside += length
	for stretch in pit_route.stretches:
		var run := PackedVector2Array()
		for point in stretch.points: run.append(flat(point))
		_append_road_band(run,PitRoute.OUTER_WALL+2.5)
	# Where the lane leaves the road and rejoins it, past the rail outside its paving.
	for from: float in [0.0,pit_length()-pit_taper]:
		var strip := PackedVector2Array()
		for k in range(7): strip.append(flat(road(LINE+pit_from+from+k*pit_taper/6.0)))
		for k in range(6,-1,-1):
			var d := from+k*pit_taper/6.0
			strip.append(flat(road(LINE+pit_from+d,pit_side*(pit_width(d)+PitRoute.OUTER_WALL-PitRoute.HALF+1.2))))
		keep_open(strip)
	for outline in Stands.outlines(self): keep_open(outline)

func keep_open(outline: PackedVector2Array) -> void:
	_road_bands.append(outline)
	_road_band_rects.append(bounds_of(outline))

static func bounds_of(outline: PackedVector2Array) -> Rect2:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	return bounds

# The pieces of a building that stand over the tunnel, by the hash of their outline, with the
# height their walls start from.
var over_tunnel := {}
func clear_of_road_pieces(outline: PackedVector2Array) -> Array[PackedVector2Array]:
	var pieces := super.clear_of_road_pieces(outline)
	var bounds := bounds_of(outline)
	var cut := false
	for k in range(tunnel_bands.size()):
		if not tunnel_rects[k].intersects(bounds): continue
		cut = true
		var kept: Array[PackedVector2Array] = []
		for piece in pieces:
			if over_tunnel.has(hash(piece)): kept.append(piece)
			else: kept.append_array(Geometry2D.clip_polygons(piece,tunnel_bands[k]))
		for piece in Geometry2D.intersect_polygons(outline,tunnel_bands[k]):
			over_tunnel[hash(piece)] = tunnel_feet[k]
			kept.append(piece)
		pieces = kept
	pieces = pieces.filter(func(piece: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(piece) or pieces.size()==1)
	if not cut: return pieces
	var solid: Array[PackedVector2Array] = []
	for piece in pieces:
		if over_tunnel.has(hash(piece)): solid.append(piece)
		else: solid.append_array(without_slivers(piece))
	return solid

# Where two tunnel bands of different reach meet, the cut leaves a strip of no width along their
# shared edge, straight across the road, and its walls would stand in the tunnel. Drawing the outline
# in and out again parts it there and drops whatever is narrower than twice SLIVER metres.
const SLIVER := 0.2
static func without_slivers(outline: PackedVector2Array) -> Array[PackedVector2Array]:
	var parts: Array[PackedVector2Array] = []
	for core in Geometry2D.offset_polygon(outline,-SLIVER,Geometry2D.JOIN_MITER):
		if Geometry2D.is_polygon_clockwise(core): continue
		for part in Geometry2D.offset_polygon(core,SLIVER,Geometry2D.JOIN_MITER):
			if not Geometry2D.is_polygon_clockwise(part): parts.append(part)
	return parts

# Each built outline's lowest ground and its roof, as Vector2, by its place in building_outlines;
# and each mapped building's roof, so that the pieces over the tunnel meet the rest of it.
var building_tops := {}
var mapped_roofs := {}
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	var low := INF
	var high := -INF
	for point in outline:
		var y := forest_floor(Vector3(point.x,0,point.y)).y
		low = minf(low,y)
		high = maxf(high,y)
	var before := building_outlines.size()
	if over_tunnel.has(hash(outline)):
		var foot: float = over_tunnel[hash(outline)]
		var roof: float = maxf(mapped_roofs.get(number,foot+height),foot+5.0)
		add_walls(surfaces,outline,foot,foot,roof,colour,number)
		if building_outlines.size()>before:
			building_tops[before] = Vector2(foot,roof)
			add_underside(outline,foot)
		return
	var top := maxf(high+height,mapped_roofs.get(number,-INF))
	mapped_roofs[number] = top
	super.add_building(surfaces,outline,top-high,underside,colour,number)
	if building_outlines.size()>before: building_tops[before] = Vector2(low,top)

# The soffit of a piece over the tunnel, and its legs where it stands over the water.
func add_underside(outline: PackedVector2Array, y: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.DOWN)
	for index in Geometry2D.triangulate_polygon(outline): surface.add_vertex(Vector3(outline[index].x,y,outline[index].y))
	surface.set_material(material(Color("#8f8b80")))
	var soffit := MeshInstance3D.new()
	soffit.mesh = surface.commit()
	soffit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(soffit)
	var middle := Vector2.ZERO
	for point in outline: middle += point/outline.size()
	for point in outline:
		var at := point.lerp(middle,0.15)
		if clear_of_road(Vector3(at.x,0,at.y),STREET_GAP+1.5) and in_sea(at):
			var foot := water_level()-2.0
			scenery.add_box(Vector3(1.4,y-foot,1.4),Transform3D(Basis.IDENTITY,Vector3(at.x,(y+foot)*0.5,at.y)),material(Color("#d7c8b4")))

# The centreline point nearest a ground point.
func nearest_road(at: Vector2) -> Vector2:
	var best := INF
	var found := Vector2.ZERO
	for i in range(0,centres.size()-1,3):
		var d := at.distance_squared_to(flat(centres[i]))
		if d<best:
			best = d
			found = flat(centres[i])
	return found

# Race-weekend dressing (dressing.gd): spectators on the hillside of the Rock and in Zone Z, then
# along the pavements behind the debris fences, two or three deep, and last the hotels' terraces.
# Nothing stands in the tunnel, the pits or the harbour.
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1930
	Stands.build_zone_z(self,dressing,rng)
	dressing.mark_taken()
	var slope := dressing.hillside_crowd(LINE+Stands.ROCHER[0],LINE+Stands.ROCHER[1],-1.0,rng,open_ground)
	if not slope.is_empty(): crowd_ground.append(slope)
	Gardens.new(self,dressing).build()
	# The pavement runs from the rail to the buildings' fronts. The rail stands farther out at the
	# run-off of Sainte Devote and the chicane, so each spectator is placed from the rail there.
	const BLOCK := 6.0
	for side: float in [-1.0,1.0]:
		var s := 0.0
		while s<length_m:
			var near := 0.0
			for k in range(4): near = maxf(near,wall_at(s+BLOCK*k/3.0,side)+1.2)
			var place := dressing.frame(s+BLOCK*0.5,side*(near+1.6))
			var clear := tunnel_cover(s)==0.0 and tunnel_cover(s+BLOCK)==0.0 and not in_pits(place.origin,6.0) \
				and clear_of_road(place.origin,near-0.5) \
				and dressing.room_for(place.origin,Vector2(1.8,BLOCK*0.5),place.basis)
			var at := s
			while clear and at<s+BLOCK:
				for row in range(3):
					if rng.randf()<0.35: continue
					var along := at+rng.randf_range(-0.3,0.3)
					var spot := dressing.frame(along,side*(wall_at(along,side)+1.2+row*1.1+rng.randf_range(-0.2,0.2)))
					if spectator_ground(along,side,spot.origin): Stands.add_person(self,dressing,spot,rng)
				at += 1.0
			s += BLOCK
	Landmarks.new(self,dressing).build()

# Whether spectators may stand here: behind every rail, away from the openings where marshals
# recover cars, not in front of the pit entry board, and not on the island inside the hotel hairpin.
func spectator_ground(s: float, side: float, at: Vector3) -> bool:
	if recovery_gap(s,side): return false
	if side<0.0 and s>bends[5].x-12 and s<bends[5].y+12: return false
	var board := fposmod(LINE+pit_from+pit_in_sign.x,length_m)
	if side>0.0 and s>board-14 and s<board+3: return false
	return clear_of_road(at,half_width+RAIL_OFFSET+0.5)

# Lamps follow the pavement up Beau Rivage and around Casino Square. A tight
# switchback can put a different street or the pit lane behind the first rail.
func build_street_lamps() -> void:
	var iron := Color("#405151")
	var glass := night_material(Color("#f1e5c9"),Color("#ffd891"))
	for s in range(int(bends[0].y)+16,int(bends[4].x),29):
		var lane := -(half_width+5.3)
		var foot := verge_floor(s,lane)
		if not clear_of_road(foot,half_width+2.7) or in_pits(foot,2.5) or in_stand(flat(foot)): continue
		block(Vector3(0.34,0.55,0.34),foot+Vector3.UP*0.27,iron)
		block(Vector3(0.16,5.1,0.16),foot+Vector3.UP*2.55,iron)
		var head := block(Vector3(0.52,0.64,0.52),foot+Vector3.UP*5.28,Color("#f1e5c9"))
		head.material_override = glass
		block(Vector3(0.72,0.12,0.72),foot+Vector3.UP*5.65,iron)

func in_stand(at: Vector2) -> bool:
	for outline in Stands.outlines(self):
		if Geometry2D.is_point_in_polygon(at,outline): return true
	return false

# The streets are lined with steel rails instead of tyre walls.
func build_barriers() -> void:
	pass

# Pieces of the rail outside the paving where the pit lane leaves the road and where it rejoins it,
# up to the outer wall of its own path, as [from, to, inward].
func pit_mouth_rails() -> Array:
	var span := pit_length()
	var start := fposmod(LINE+pit_from,length_m)
	var finish := LINE+pit_to
	# The rail along the road stops and starts again at these stations.
	var first := ceilf((start-8.0)/(2.0*STEP))*2.0*STEP
	var last := ceilf((finish+8.0)/(2.0*STEP))*2.0*STEP
	var pieces := []
	for ends: Vector2 in [Vector2(first,start+pit_taper),Vector2(finish-pit_taper,last)]:
		var count := ceili((ends.y-ends.x)/STEP)
		var points := []
		for k in range(count+1):
			var s := lerpf(ends.x,ends.y,float(k)/count)
			var d := pit_approach(s)
			var out := wall_at(s,pit_side)
			if d>=0.0 and d<=span: out = maxf(out,pit_width(d)+PitRoute.OUTER_WALL-PitRoute.HALF)
			points.append(verge_floor(s,out*pit_side))
		for k in range(count):
			var s := lerpf(ends.x,ends.y,(k+0.5)/count)
			pieces.append([points[k],points[k+1],-across(s)*pit_side])
	return pieces

# Where two legs run side by side, one rail midway between them serves both, with a face towards each
# leg. The legs stand up to 1.5 m apart in height, so each face starts at its own leg's road and the
# lower one is as tall as it takes to reach the upper. Same format as pit_mouth_rails().
const MIDDLE_HALF := 0.1
func middle_rails(segments: int) -> Array:
	var partner := {}
	for pair in side_by_side(segments,2.0*(half_width+RAIL_OFFSET),LEGS_APART): partner[pair.x] = pair.y
	var pieces := []
	for i: int in partner:
		if not partner.has(i+1): continue
		var s := (i+0.5)*STEP
		var other: Vector3 = centres[partner[i]]-centres[i]
		var side := 1 if other.dot(across(s))>0.0 else -1
		var inward := -across(s)*side
		var foot := func(at: int) -> Vector3:
			var here := centres[at]
			var there := centres[partner[at]]
			return Vector3((here.x+there.x)*0.5,here.y,(here.z+there.z)*0.5)+inward*MIDDLE_HALF
		var rise := maxf(0.0,maxf(centres[partner[i]].y-centres[i].y,centres[partner[i+1]].y-centres[i+1].y))
		pieces.append([foot.call(i),foot.call(i+1),inward,side,rise])
	return pieces

const BOARD_ART := preload("res://src/tracks/monaco_boards.png")
const BOARD_COUNT := 8

# Rails that carry sponsors' boards: a barrier finish of its own, so no other circuit's changes.
func board_finish() -> ShaderMaterial:
	if not barrier_materials.has("monaco_boards"):
		var finish: ShaderMaterial = barrier_finish(Color("#c3c7c6"),true).duplicate()
		finish.set_shader_parameter("boards",true)
		finish.set_shader_parameter("board_art",BOARD_ART)
		barrier_materials["monaco_boards"] = finish
	return barrier_materials["monaco_boards"]

# One face of a barrier from a to b, its upper edge from c to d. board holds how far across the
# board a and b lie, and its row, or -1 for a plain face; down holds how far down it the lower and
# the upper edge lie.
func board_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, grounded: bool, vertical: Vector2, board: Vector3, down: Vector2) -> void:
	var points := [a,b,c,b,d,c]
	for k in range(6):
		var ahead: bool = k in [1,3,4]
		var low: bool = k in [0,1,3]
		surface.set_uv(Vector2(float(ahead),vertical.x if low else vertical.y))
		surface.set_uv2(Vector2(a.x,a.z).round())
		surface.set_color(Color(0.76,0.77,0.79) if grounded and low else Color.WHITE)
		surface.set_custom(0,Color(board.y if ahead else board.x,down.x if low else down.y,board.z,0.0))
		surface.set_normal(normal)
		surface.add_vertex(points[k])

# The pit wall's lengths, for the boards on both of its faces.
var pit_wall_poses: Array[Transform3D] = []
func build_pit_wall() -> void:
	var first := get_child_count()
	super()
	for k in range(first,get_child_count()):
		var wall := get_child(k) as MeshInstance3D
		if wall==null or not wall.mesh is BoxMesh: continue
		var size: Vector3 = (wall.mesh as BoxMesh).size
		if is_equal_approx(size.x,0.5) and is_equal_approx(size.y,0.9) and size.z>6.2: pit_wall_poses.append(wall.transform)

func build_rails() -> void:
	var steel := SurfaceTool.new()
	steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	steel.set_material(material(Color("#737879")))
	# Three pressed steel courses share one visual mesh. Keep a smooth
	# impact face behind the folds so wheel contacts cannot snag.
	var folds := SurfaceTool.new()
	folds.begin(Mesh.PRIMITIVE_TRIANGLES)
	folds.set_custom_format(0,SurfaceTool.CUSTOM_RGBA_FLOAT)
	folds.set_material(board_finish())
	var lane := half_width+RAIL_OFFSET
	var segments := centres.size()-1
	var fence_runs := []
	var pieces := []
	var berths := {}
	for side in [-1,1]:
		for i in range(0,segments,2):
			var s := i*STEP
			if side*pit_side>0 and pit_stretch(s)==null and pit_approach(s)>=-8 and pit_approach(s)<pit_length()+8: continue
			var end := mini(i+2,segments)*STEP
			if recovery_gap(s,side): continue
			var a := verge_floor(s,side*wall_at(s,side))
			var b := verge_floor(end,side*wall_at(end,side))
			# The pit lane's own path has walls of its own.
			var pit_wall_near := pit_route.nearest((a.x+b.x)*0.5,(a.z+b.z)*0.5).x
			if pit_wall_near<PitRoute.OUTER_WALL+0.6: continue
			# The hairpin and harbour switchbacks bring separate streets close together.
			if not clear_of_road((a+b)*0.5,minf(lane-1.2,wall_at(s,side)-0.5)): continue
			pieces.append([a,b,-across((s+end)*0.5)*side,side])
			berths[Vector2i(side,i/2)] = pieces.size()-1
	# A board covers two pieces, eight metres: four of one sponsor's in a row, then two plain
	# lengths. Those on the driver's right read from the far end. The tunnel's wall has its own.
	var boards := {}
	for berth: Vector2i in berths:
		var half := berth.y%2
		var number := berth.y/2
		var s := number*4*STEP
		if number%6>3 or not berths.has(Vector2i(berth.x,berth.y+1-2*half)) or (berth.x>0 and s>tunnel_start-8.0 and s<tunnel_end): continue
		var row := (number/6*3+(5 if berth.x>0 else 0))%BOARD_COUNT
		boards[berths[berth]] = Vector3(half*0.5,half*0.5+0.5,row) if berth.x<0 else Vector3(1.0-half*0.5,0.5-half*0.5,row)
	for piece: Array in pit_mouth_rails(): pieces.append(piece+[int(pit_side)])
	var middle := middle_rails(segments)
	var index := -1
	for piece: Array in pieces+middle:
		index += 1
		var board: Vector3 = boards.get(index,Vector3(0,0,-1))
		var a: Vector3 = piece[0]
		var b: Vector3 = piece[1]
		var inward: Vector3 = piece[2]
		var rise: float = piece[4] if piece.size()>4 else 0.0
		var top := Vector3.UP*(0.95+rise)
		if piece[3]<0:
			add_quad(steel,b,a,b+top,a+top)
		else:
			add_quad(steel,a,b,a+top,b+top)
		for row in range(3):
			var lower := Vector3.UP*(0.035+0.31*row)+inward*0.012
			var rib := lower+Vector3.UP*0.15+inward*0.055
			var upper := lower+Vector3.UP*0.29
			var down := Vector3(1.0-0.31*row/0.91,1.0-(0.31*row+0.15)/0.91,1.0-(0.31*row+0.29)/0.91)
			board_face(folds,a+lower,b+lower,a+rib,b+rib,(inward-Vector3.UP*0.4).normalized(),true,Vector2(0,0.5),board,Vector2(down.x,down.y))
			board_face(folds,a+rib,b+rib,a+upper,b+upper,(inward+Vector3.UP*0.4).normalized(),false,Vector2(0.5,1),board,Vector2(down.y,down.z))
		if not middle.has(piece): fence_runs.append([a+Vector3.UP*0.95,b+Vector3.UP*0.95,inward])
	# The pit wall's boards stand 1.5 cm off its faces.
	for k in range(pit_wall_poses.size()):
		var pose := pit_wall_poses[k]
		for face: float in [-1.0,1.0]:
			var foot := pose*Vector3(face*0.265,-0.33,-2.9)
			var far := pose*Vector3(face*0.265,-0.33,2.9)
			var rise := pose.basis.y*0.7
			board_face(folds,foot,far,foot+rise,far+rise,pose.basis.x*face,false,Vector2(0.45,0.55),
				Vector3(0.5+0.5*face,0.5-0.5*face,(k/3*5)%BOARD_COUNT),Vector2(1,0))
	var rails := MeshInstance3D.new()
	steel.generate_normals()
	rails.mesh = steel.commit()
	add_child(rails)
	make_barrier(rails,true)
	folds.commit(rails.mesh)
	build_catch_fence(fence_runs,FENCE_HEIGHT)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Mediterranean to the east and south; to the north and west the town climbs the steep
	# hillside to the mountains behind it.
	return [[50,212,"sea",0,0],[207,55,"mountains",11.0,0.85],[212,50,"city",4.0,0.9]]
