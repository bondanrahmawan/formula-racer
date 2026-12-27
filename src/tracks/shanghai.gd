extends "res://src/tracks/mapped_city.gd"

# Shanghai International Circuit: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/cn-2004.geojson
# The trace runs clockwise. The game's first point is the start line, which lies 190 m beyond the
# timing line (the race is 190 m short of 56 laps), located from Formula 1 timing position data;
# the map's own first point lies about 210 m further up the start straight.
const LAP_METRES := 5451.0
const POINTS := [
	Vector2(0,0), Vector2(0,-209.73), Vector2(-1.19,-304.8), Vector2(1.18,-321.51),
	Vector2(5.85,-341.19), Vector2(15.64,-357.41), Vector2(23.58,-368.22), Vector2(37.53,-381.7),
	Vector2(50.52,-390.72), Vector2(64.29,-396.72), Vector2(79.59,-400.02), Vector2(94.73,-402.18),
	Vector2(109.58,-399.24), Vector2(126.32,-394.68), Vector2(138.56,-389.43), Vector2(149.89,-382.74),
	Vector2(158.91,-373.08), Vector2(165.76,-361.01), Vector2(170.19,-336.82), Vector2(165.38,-316.58),
	Vector2(155.57,-302.22), Vector2(146.87,-297.36), Vector2(138.14,-294.74), Vector2(127.32,-296.83),
	Vector2(112.83,-303.68), Vector2(91.45,-315.69), Vector2(82.11,-319.67), Vector2(71.45,-318.1),
	Vector2(59.09,-311.27), Vector2(49.25,-296.82), Vector2(48.68,-278.51), Vector2(52.52,-267.73),
	Vector2(61.26,-259.31), Vector2(70.25,-251.42), Vector2(82.69,-242.7), Vector2(97.15,-235.76),
	Vector2(114.31,-230.51), Vector2(129.68,-229.79), Vector2(148.1,-234.69), Vector2(159.7,-238.28),
	Vector2(185.94,-251.08), Vector2(248.87,-286.99), Vector2(306.16,-312.63), Vector2(346.55,-335.45),
	Vector2(399.02,-363.4), Vector2(422.32,-370.56), Vector2(438.35,-372.61), Vector2(563.45,-384.48),
	Vector2(601.17,-388.8), Vector2(637.94,-391.58), Vector2(646.73,-390.08), Vector2(652.71,-383.49),
	Vector2(654.47,-372.63), Vector2(647.32,-356.46), Vector2(631.46,-341.68), Vector2(615.75,-329.89),
	Vector2(596.44,-318.86), Vector2(570.08,-303.15), Vector2(539.3,-291.43), Vector2(476.14,-272.85),
	Vector2(391.05,-248.05), Vector2(366.92,-239.34), Vector2(347.34,-229.54), Vector2(328.88,-217.72),
	Vector2(314.86,-202.01), Vector2(303.15,-184.49), Vector2(294.48,-165.76), Vector2(289.04,-142.84),
	Vector2(288.23,-121.66), Vector2(290.7,-100.28), Vector2(298.36,-77.67), Vector2(309.18,-55.38),
	Vector2(323,-36.58), Vector2(353.41,-12.56), Vector2(399.61,24.37), Vector2(412.93,38.57),
	Vector2(421.05,52.02), Vector2(425.91,67.62), Vector2(429.87,89.94), Vector2(426.84,109.42),
	Vector2(421.42,125.51), Vector2(412.29,138.96), Vector2(400.52,150.03), Vector2(390.64,157.44),
	Vector2(379.49,163.48), Vector2(291.34,185.3), Vector2(278.28,192.65), Vector2(271.85,203.81),
	Vector2(271.19,215.76), Vector2(272.82,227.18), Vector2(316.76,280.37), Vector2(326.18,288.36),
	Vector2(335.8,290.65), Vector2(346.33,289.63), Vector2(538.06,230.62), Vector2(652.71,192.54),
	Vector2(781.01,151.36), Vector2(786.23,142.84), Vector2(785.96,132.92), Vector2(780.36,122.31),
	Vector2(771.13,109.19), Vector2(761.26,96.4), Vector2(757.29,85.69), Vector2(756.46,73.3),
	Vector2(761.37,61.77), Vector2(774.93,52.3), Vector2(794.1,41.82), Vector2(808.56,37.74),
	Vector2(821.28,36.17), Vector2(839.22,38.09), Vector2(854.75,42.95), Vector2(869.35,49.34),
	Vector2(882.47,57.63), Vector2(896.66,74.87), Vector2(903.41,89.75), Vector2(906.94,109.03),
	Vector2(906.52,128.65), Vector2(904.52,143.79), Vector2(899.27,161.58), Vector2(888.07,183.72),
	Vector2(877.82,197.49), Vector2(865.39,211.33), Vector2(839.77,228.28), Vector2(808.16,241.08),
	Vector2(440.63,373.33), Vector2(214.02,456.47), Vector2(96.03,499.51), Vector2(-10.28,536.64),
	Vector2(-145.58,587.1), Vector2(-287.92,641.73), Vector2(-299.8,644.08), Vector2(-309.84,641.11),
	Vector2(-315.29,632.3), Vector2(-311.59,621.08), Vector2(-294.74,600.19), Vector2(-281.76,588.82),
	Vector2(-267,576.22), Vector2(-10.08,467.97), Vector2(-4.39,461.8), Vector2(-0.19,448.94),
	Vector2(0,236.87)
]
# F1 puts T2 7.4 m above the back straight. Intermediate levels
# are estimates, allowing for the banking.
const HEIGHT := 4.0
# Each bend runs between two map point indices around the corner's apex from Formula 1 timing
# data. Turns 1 and 2 are the long tightening right after the start straight, Turn 6 the hairpin
# at the end of the second straight, Turns 12 and 13 the long right onto the back straight and
# Turn 14 the hairpin at its end.
const BENDS := [
	[2,11,"TURN 1"], [12,24,"TURN 2"], [25,32,"TURN 3"], [33,40,"TURN 4"],
	[43,46,"TURN 5"], [48,55,"TURN 6"], [62,72,"TURN 7"], [74,84,"TURN 8"],
	[85,89,"TURN 9"], [90,93,"TURN 10"], [95,99,"TURN 11"], [100,105,"TURN 12"],
	[106,123,"TURN 13"], [129,133,"TURN 14"], [134,136,"TURN 15"], [137,139,"TURN 16"]
]
const BRAKING := [0, 5, 10, 13]
const Map := preload("res://src/tracks/shanghai_map.gd")
const Ground := preload("res://src/tracks/shanghai_ground.gd")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white (also Grandstand A's roof and
# bridges), pale grey, cream and grey render; blue and dark glass; and the red of the stair towers
# at Grandstand A's ends.
const FACADES := [Color("#eceae4"),Color("#cfd1cf"),Color("#e2d9c4"),Color("#a7a9a8"),Color("#7d9cb4"),
	Color("#4a5660"),Color("#b8312b")]
const PAVILION := 4
# The middle of the pit lane's way in, in plan metres, as OpenStreetMap maps it: straight on at
# Turn 16 along the road of the older layouts, tightly left, and slanting back to the garages.
const PIT_LANE := [Vector2(-6.4,468.9),Vector2(23.6,448.2),Vector2(51.1,436.7),Vector2(63,433.5),Vector2(69.5,428.5),
	Vector2(71,421),Vector2(66.9,390.5),Vector2(55.6,345.3),Vector2(44.3,308.9),Vector2(22.6,233.1),Vector2(13.8,172)]

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(0.973,0.231)
	land_tint = Color("#637552")
	city_tint = Color("#8c9098")
	# Typical air temperature at the race, on an April afternoon, in °C.
	usual_temp_c = 19.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 6 toward Turn 7,
	# Sector 2 ends exiting Turn 13 onto the long back straight.
	sector_splits = Vector2(bends[5].y+120.0-LINE,bends[12].y+40.0-LINE)/length_m
	# The pit lane runs on the right of the start straight, between the track and the pit
	# building. Cars go straight on into it at Turn 16, along PIT_LANE, and rejoin before Turn 1.
	shared_footbridges = false
	pit_from = -470.0
	pit_to = 240.0
	pit_taper = 20.0
	pit_box_from = -150.0
	pit_side = 1.0
	for point: Vector2 in PIT_LANE: pit_survey.append(point*plan_scale)
	pit_stretches = [Vector2(20,290)]
	pit_path_join = 8.0
	# The limit starts after the lane's tight left bend.
	pit_limit_from = 150.0
	pit_entry_speed = 16.0
	apply_profile([Vector2(0,HEIGHT),Vector2(120,4.15),Vector2(230,4.55),Vector2(365,6.7),
		Vector2(550,11.0),Vector2(640,10.1),Vector2(780,6.9),Vector2(975,4.6),
		Vector2(1450,4.4),Vector2(1960,5.4),Vector2(2480,4.7),Vector2(2930,4.3),
		Vector2(3220,5.1),Vector2(3610,4.2),Vector2(3990,4.0),
		Vector2(4570,4.0),Vector2(4850,4.5),Vector2(5100,4.15),Vector2(LAP_METRES,HEIGHT)],LAP_METRES)
	# Subtle real-life corner camber: positive camber through the Turn 1/2 snail, the fast
	# Turn 7/8 sweepers, and the banked Turn 13 launching onto the back straight.
	apply_banking([
		[bends[0].x,bends[1].y,2.8],
		[bends[6].x,bends[6].y,3.2],
		[bends[7].x,bends[7].y,3.0],
		[bends[12].x,bends[12].y,4.0]
	],40.0)
	# The sprint ends after the Turn 6 hairpin.
	sprint_finish = bends[5].y+50
	for flat_points: Array in Map.WATER:
		var ring := PackedVector2Array()
		for k in range(0,flat_points.size(),2): ring.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		water_rings.append(ring)
	index_shore()

func _init() -> void:
	# Jiangnan/Shanghai parkland grass and Shanghai's white-and-red kerbs.
	grass_color = Color("#6f8d50")
	verge_color = Color("#7d985c")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#cc2929")
	# Blend the road shoulders into regional Jiading SRTM terrain away from
	# the road and sloping down into the lakes and ponds (build_rolling_heights).
	hillside_grade = 0.0
	terrain_clearance_grade = 0.25
	rolling_terrain = true
	grid_spacing = 12.0
	embankment_width = 31.0
	embankment_most = 34.0
	cover_tints = {
		GroundCover.ASPHALT:Color("#5b5c5e"),
		GroundCover.CONCRETE:Color("#a9a59b"),
		GroundCover.GRAVEL:Color("#b3a282"),
		GroundCover.EARTH:Color("#97815f"),
		GroundCover.GRASS:Color("#64814c"),
	}
	# Run-off measured from an aerial photograph (the entries are described at track.gd
	# runoff_zones): asphalt at the kerbs, mostly with a teal band, and gravel beyond it.
	runoff_zones = [
		[335.0,680.0,-1.0,85.0,ASPHALT,DEEP,38.0,93.0,200.0,7.0],
		[690.0,1100.0,1.0,32.0,SHALLOW,DEEP,2.1,25.0,60.0],
		[1370.0,1610.0,-1.0,45.0,ASPHALT,ASPHALT,2.0,20.0,90.0,5.0],
		[1750.0,2175.0,1.0,50.0,ASPHALT,DEEP,30.0,40.0,40.0],
		[2010.0,2400.0,-1.0,60.0,ASPHALT,DEEP,20.0,140.0,60.0,4.0],
		[2480.0,2650.0,1.0,44.0,ASPHALT,DEEP,16.0,30.0,60.0,4.0],
		[2945.0,3012.0,1.0,55.0,ASPHALT,ASPHALT,2.0,20.0,20.0],
		[3015.0,3280.0,-1.0,58.0,SHALLOW,DEEP,2.1,60.0,10.0],
		[3275.0,3630.0,-1.0,58.0,ASPHALT,DEEP,22.0,10.0,150.0,5.0],
		[4604.0,4660.0,-1.0,90.0,ASPHALT,DEEP,60.0,12.0,35.0,5.0],
		# Along the front of Grandstand K.
		[4645.0,4716.0,-1.0,46.0,ASPHALT,ASPHALT,2.0,2.0,71.0,5.0],
		[5000.0,5090.0,1.0,30.0,SHALLOW,DEEP,2.1,15.0,30.0],
	]

func surveyed_cover() -> Array:
	return Ground.COVER

var water_rings: Array[PackedVector2Array] = []
# The water's edges, each as [a, b], filed by the SHORE_CELL square of ground each crosses, for
# quick distances to the shore.
const SHORE_CELL := 48.0
var shore_cells := {}

func index_shore() -> void:
	for ring in water_rings:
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

func in_water(at: Vector2) -> bool:
	for ring in water_rings:
		if Geometry2D.is_point_in_polygon(at,ring): return true
	return false

# Distance in metres from a ground point to the nearest water's edge, up to SHORE_REACH.
const SHORE_REACH := 40.0
func shore_distance(at: Vector2) -> float:
	var best := SHORE_REACH
	var key := Vector2i((at/SHORE_CELL).floor())
	if not shore_cells.has(key): return best
	for edge: Array in shore_cells[key]:
		best = minf(best,at.distance_to(Geometry2D.get_closest_point_to_segment(at,edge[0],edge[1])))
	return best

# The land lies level just below the road. At a lake or pond it slopes down to a bed below the
# water's level, which lies WATER_BELOW metres below the road; its real level was not checked.
# Close to the road the land stays level to the water's edge.
const GROUND_BELOW := 0.35
const WATER_BELOW := 1.6
const SHORE_GRADE := 0.4
const WATER_BED := -2.0
const QUAY := BARRIER+4.0
func water_level() -> float:
	return centres[0].y-WATER_BELOW

func build_rolling_heights() -> void:
	var level := water_level()
	var land := centres[0].y-GROUND_BELOW
	hill_heights.fill(land)
	apply_dem_hills()
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var distance := shore_distance(at)
			var shore := -distance if in_water(at) else distance
			var k := z*hill_columns+x
			hill_heights[k] = minf(hill_heights[k],level+maxf(shore*SHORE_GRADE,WATER_BED))
	# Support the raised spiral without lifting the lake beds.
	var reach := QUAY+54.0
	var nearest := PackedFloat32Array()
	nearest.resize(hill_heights.size())
	nearest.fill(INF)
	var radius := ceili(reach/grid_spacing)
	for i in range(0,centres.size()-1,3):
		var p := centres[i]
		var cell := Vector2i(((Vector2(p.x,p.z)-hill_origin)/grid_spacing).floor())
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				var at := hill_origin+Vector2(x,z)*grid_spacing
				var distance := at.distance_to(Vector2(p.x,p.z))
				var k := z*hill_columns+x
				if distance>=reach or distance>=nearest[k]: continue
				nearest[k] = distance
				var taper := 1.0-smoothstep(QUAY+10,reach,distance)
				if distance<QUAY: hill_heights[k] = p.y-GROUND_BELOW
				elif not in_water(at):
					hill_heights[k] = minf(land+maxf(0.0,p.y)*taper,level+shore_distance(at)*(SHORE_GRADE+maxf(0.0,p.y)/QUAY))

const ASPHALT := Boundary.Ground.ASPHALT
const SHALLOW := Boundary.Ground.SHALLOW
const DEEP := Boundary.Ground.DEEP

# The teal painted along the kerbs of the asphalt run-off.
func runoff_color_at(_s: float) -> Color:
	return Color("#2f7f6c")

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+270 or s>length_m-490 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return (not in_water(at) and shore_distance(at)>3.0 and not in_building(at,4.0) and not on_spectator_ground(at)
		and (PADDOCK_GARDEN.has_point(at/plan_scale) or not inside_lap(at))
		and not before_fans(at))

# Inside the lap trees grow only round the paddock's pavilions (plan metres); the rest is grass,
# earth, gravel and paving.
const PADDOCK_GARDEN := Rect2(80,-155,130,335)
# The open grass between the Turn 14 hairpin and the far edge of Lawn J round it, in plan metres.
const HAIRPIN_VIEW := [Vector2(-300,600),Vector2(-385,592),Vector2(-415,614),Vector2(-445,645),Vector2(-468,682),
	Vector2(-466,709),Vector2(-456,732),Vector2(-440,745),Vector2(-415,740),Vector2(-363,718),Vector2(-300,660)]
# The open grass in front of Grandstand B's curve.
var stand_view := PackedVector2Array()
func before_fans(at: Vector2) -> bool:
	if stand_view.is_empty():
		for section: Array in STAND_B2: stand_view.append(Vector2(section[0],section[1]))
		stand_view.append(Vector2(185,-300))
		stand_view.append(Vector2(-19,-300))
		stand_view.append(Vector2(-19,-415))
	return (Geometry2D.is_point_in_polygon(at/plan_scale,stand_view)
		or Geometry2D.is_point_in_polygon(at/plan_scale,PackedVector2Array(HAIRPIN_VIEW)))

var lap_outline := PackedVector2Array()
func inside_lap(at: Vector2) -> bool:
	if lap_outline.is_empty():
		for point: Vector2 in POINTS: lap_outline.append(point*plan_scale)
	return Geometry2D.is_point_in_polygon(at,lap_outline)

func on_dry_ground(location: Vector3) -> bool:
	return not in_water(flat(location))

func mast_allowed(base: Vector3) -> bool:
	return super.mast_allowed(base) and not in_water(flat(base))

func town_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return (not in_water(at) and shore_distance(at)>20.0 and not in_building(at,8.0) and not on_spectator_ground(at)
		and not inside_lap(at))

func build_scenery() -> void:
	build_start_bridge("S H A N G H A I")
	build_corner_boards(BENDS,BRAKING)
	build_water()
	build_buildings(Map.FOOTPRINTS,FACADES)
	# Pit garages on the right of the start straight, in front of the pit building.
	build_pit_garages(Color("#3c5f8c"))
	build_grandstand_a()
	taken_ground.append_array(building_rects)
	build_stands()
	# A big screen behind Grandstand H, facing the way into the hairpin.
	build_big_screen(bends[13].x-40.0,outside_of(bends[13])*62.0)
	build_landmarks()
	# Race-weekend dressing goes on the ground near the road first, so the town keeps behind it.
	build_dressing()
	# The towns of Anting and Jiading round the circuit: low blocks and the tall housing towers of
	# Shanghai's suburbs, and the city's skyline far off to the east-south-east.
	var town := Town.new(self,2004)
	town.wall_colours = [Color("#eceae4"),Color("#e2d9c4"),Color("#cfd1cf"),Color("#d8c7b0")]
	town.pitched_share = 0.1
	town.empty_share = 0.5
	town.floors = Vector2i(2,6)
	town.tall_share = 0.03
	town.tall_floors = Vector2i(10,20)
	town.build()
	town.skyline(0.0,360.0,1400.0,3500.0,60,25.0,85.0)
	# East Asian deciduous and conifer mix: camphors, plane trees, poplars and Chinese cedars.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	tree_mix = {"broadleaf":0.65,"conifer":0.22,"poplar":0.13}
	build_forest(rng,900)

# White pyramid roofs over the paddock's pavilions, white tents along the back straight and on the
# bank between Turns 5 and 6, and the round canopies of Grandstands H and K, all in one mesh.
const ROOF_WHITE := Color("#f1f0ea")
var roofs: SurfaceTool
func build_landmarks() -> void:
	for item: Array in Map.FOOTPRINTS:
		if item[2]!=PAVILION or item[0]>6.0: continue
		var outline := world_outline(item[3])
		var eaves: Array = Geometry2D.offset_polygon(outline,2.5,Geometry2D.JOIN_MITER)
		if eaves.is_empty(): continue
		var floor := centres[0].y-GROUND_BELOW
		pyramid(eaves[0],floor+item[0]+0.1,floor+item[0]+4.6)
	# [first metre, last, metres between them, lane, width]: aerial photograph.
	for row: Array in [[3850.0,4240.0,97.0,-52.0,17.0],[1165.0,1640.0,95.0,-80.0,17.0]]:
		var d: float = row[0]
		while d<=row[1]:
			tent(LINE+d,row[3],row[4])
			d += row[2]
	var node := MeshInstance3D.new()
	node.name = "WhiteRoofs"
	node.mesh = roofs.commit()
	node.material_override = material(Color.WHITE)
	add_child(node)
	for d: float in [970.0,1220.0,1590.0,1940.0,2715.0,3860.0,4295.0,4925.0]: build_gantry(LINE+d)

func roof_face(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	if normal.y<0: normal = -normal
	for point: Vector3 in [a,b,c]:
		roofs.set_normal(normal)
		roofs.set_color(tint)
		roofs.add_vertex(point)

# A roof from its eaves, an outline on the ground plane, up to one peak over their middle.
func pyramid(eaves: PackedVector2Array, low: float, high: float) -> void:
	var middle := Vector2.ZERO
	for point in eaves: middle += point/eaves.size()
	for k in range(eaves.size()):
		var a := eaves[k]
		var b := eaves[(k+1)%eaves.size()]
		roof_face(Vector3(a.x,low,a.y),Vector3(b.x,low,b.y),Vector3(middle.x,high,middle.y),ROOF_WHITE)

func tent(s: float, lane: float, wide: float) -> void:
	var middle := road(s,lane)
	var right := flat(across(s)).normalized()
	var along := right.orthogonal()
	var at := flat(middle)
	if in_water(at) or shore_distance(at)<wide*0.75 or in_building(at,wide*0.75) or not clear_of_road(middle,BARRIER+wide*0.5): return
	var floor := forest_floor(middle).y
	var corners := PackedVector2Array()
	for sides: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		corners.append(at+(right*sides.x+along*sides.y)*wide*0.5)
	pyramid(corners,floor+3.0,floor+6.5)
	var ground := Rect2(at,Vector2.ZERO)
	for k in range(4):
		var a := corners[k]
		var b := corners[(k+1)%4]
		var low := [Vector3(a.x,floor-1.5,a.y),Vector3(b.x,floor-1.5,b.y),Vector3(b.x,floor+3.0,b.y),Vector3(a.x,floor+3.0,a.y)]
		roof_face(low[0],low[1],low[2],Color("#dddbd3"))
		roof_face(low[0],low[2],low[3],Color("#dddbd3"))
		ground = ground.expand(a)
	taken_ground.append(ground.grow(1.0))

# A round canopy held up by the mast through its middle, its cloth rising to the mast's head.
func round_canopy(at: Vector2, radius: float) -> void:
	const SIDES := 16
	var floor := forest_floor(Vector3(at.x,0,at.y)).y
	for k in range(SIDES):
		var a := at+Vector2.from_angle(TAU*k/SIDES)*radius
		var b := at+Vector2.from_angle(TAU*(k+1)/SIDES)*radius
		roof_face(Vector3(a.x,floor+19.0,a.y),Vector3(b.x,floor+19.0,b.y),Vector3(at.x,floor+24.0,at.y),ROOF_WHITE)
	scenery.add_box(Vector3(0.9,27.0,0.9),Transform3D(Basis.IDENTITY,Vector3(at.x,floor+13.5,at.y)),material(Color.WHITE),
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,ROOF_WHITE)

# One of the light steel gantries over the road: a leg behind each wall and an open truss.
func build_gantry(s: float) -> void:
	var paint := material(Color.WHITE)
	var steel := Color("#8fa9ba")
	var off := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var right := flat(across(s)).normalized()
	var basis := Basis(Vector3(right.x,0,right.y),Vector3.UP,Vector3(right.x,0,right.y).cross(Vector3.UP))
	var reach := [-(wall_at(s,-1.0)+1.2),wall_at(s,1.0)+1.2]
	var deck := road(s).y+7.2
	for lane: float in reach:
		var foot := forest_floor(road(s,lane))
		scenery.add_box(Vector3(0.5,deck+1.6-foot.y+1.0,0.9),Transform3D(basis,Vector3(foot.x,(deck+1.6+foot.y-1.0)*0.5,foot.z)),paint,off,true,steel)
	var middle := road(s,(reach[0]+reach[1])*0.5)
	var width: float = reach[1]-reach[0]
	for height: float in [0.0,1.5]:
		scenery.add_box(Vector3(width,0.2,0.9),Transform3D(basis,Vector3(middle.x,deck+height,middle.z)),paint,off,false,steel)
	var bays := roundi(width/3.0)
	for k in range(bays):
		var lean := Basis(basis.z,(PI*0.25 if k%2==0 else -PI*0.25))*basis
		var at := middle+basis.x*((k+0.5)/bays-0.5)*width
		scenery.add_box(Vector3(0.14,2.1,0.14),Transform3D(lean,Vector3(at.x,deck+0.75,at.z)),paint,off,false,steel)

# Race-weekend dressing (dressing.gd): walls with boards down the straights, and fans on the four
# lawns the organiser sells as general admission. Spectators stand nowhere else: outside the
# grandstands and these lawns the ground round the road is run-off, lake, car park or paddock.
# All of it keeps off the water, the lake shores and the mapped buildings.
const Dressing := preload("res://src/tracks/dressing.gd")
# Lawn C, on the short straight from Turn 5 to Turn 6, is the one OpenStreetMap does not map. The
# seating guides put it along that straight, and an aerial photograph shows its bank with stairs
# and a row of white tents on the left of the road: [from, to] in metres from the start line.
const LAWN_C := Vector2(1160.0,1330.0)
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2005
	# The kilometre-long back straight has walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	for lawn: Array in Map.LAWNS:
		var outline := world_outline(lawn[1])
		spectator_outlines.append(outline)
		lawn_crowd(dressing,outline,rng)
	var slope := dressing.hillside_crowd(LINE+LAWN_C.x,LINE+LAWN_C.y,-1.0,rng,crowd_open)
	if not slope.is_empty(): crowd_ground.append(slope)

# Groups on the two halves of a lawn square, turned to face the lap, where their ground is all lawn.
func pack_lawn(dressing: Dressing, outline: PackedVector2Array, middle: Vector2, outward: Vector2) -> void:
	const DEPTH := 4.0
	var along := outward.orthogonal()
	for near: float in [-DEPTH,0.0]:
		var corner := middle-along*LAWN_CELL*0.5+outward*near
		var clear := true
		for u: float in [0.5,LAWN_CELL*0.5,LAWN_CELL-0.5]:
			for v: float in [0.5,DEPTH-0.5]:
				var at := corner+along*u+outward*v
				if not Geometry2D.is_point_in_polygon(at,outline) or not crowd_open(Vector3(at.x,0,at.y)): clear = false
		if not clear: continue
		var foot := lawn_floor(corner)
		dressing.pack_cell(foot,(lawn_floor(corner+along*LAWN_CELL)-foot)/LAWN_CELL,(lawn_floor(corner+outward*DEPTH)-foot)/DEPTH,
			Dressing.PACKED,LAWN_CELL,1)

func lawn_floor(at: Vector2) -> Vector3:
	return forest_floor(Vector3(at.x,0,at.y))

# Fans standing over a mapped lawn, in LAWN_CELL squares each facing the nearest part of the lap,
# with a chance LAWN_FILL of a fan on each LAWN_SPACING square of open ground, and groups of simple
# people between them as on the slopes (trackside.gd pack_cell()). Lawn J wraps round
# the hairpin far from the road, where fans set out along the road would land in the lake behind it.
const LAWN_CELL := 8.0
const LAWN_SPACING := 1.8
const LAWN_FILL := 0.45
func lawn_crowd(dressing: Dressing, outline: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	var fans := 0
	for row in range(ceili(bounds.size.y/LAWN_CELL)):
		for column in range(ceili(bounds.size.x/LAWN_CELL)):
			var cell := Rect2(bounds.position+Vector2(column,row)*LAWN_CELL,Vector2.ONE*LAWN_CELL)
			var middle := cell.get_center()
			if not [middle,cell.position,cell.end,Vector2(cell.position.x,cell.end.y),Vector2(cell.end.x,cell.position.y)].any(
					func(corner: Vector2) -> bool: return Geometry2D.is_point_in_polygon(corner,outline)): continue
			var outward := middle-flat(road(station_near(middle).x))
			if outward.length()<BARRIER+3.0: continue
			outward = outward.normalized()
			var facing := Basis(Vector3(outward.x,0,outward.y),Vector3.UP,Vector3(outward.x,0,outward.y).cross(Vector3.UP))
			var used := false
			var steps := roundi(LAWN_CELL/LAWN_SPACING)
			for k in range(steps*steps):
				if rng.randf()>LAWN_FILL: continue
				var at := cell.position+(Vector2(k%steps,floori(float(k)/steps))+Vector2(rng.randf_range(0.15,0.85),rng.randf_range(0.15,0.85)))*LAWN_SPACING
				var floor := forest_floor(Vector3(at.x,0,at.y))
				if not Geometry2D.is_point_in_polygon(at,outline) or not crowd_open(floor): continue
				if not dressing.room_for(floor,Vector2(0.4,0.4),facing): continue
				var look := Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.5,0.5))
				scenery.add(dressing.person,Transform3D(facing*look.scaled(Vector3(1,rng.randf_range(0.9,1.1),1)),floor),dressing.people,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[rng.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,Dressing.DETAIL_REACH,true)
				used = true
				fans += 1
			pack_lawn(dressing,outline,middle,outward)
			if used:
				dressing.mark(cell)
				taken_ground.append(cell)
	if fans>0: crowd_spots.append(forest_floor(Vector3(bounds.get_center().x,0,bounds.get_center().y))+Vector3.UP*2.0)

# Whether fans may stand at a ground point: off the water, its shore, the buildings and the stands.
func crowd_open(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at) and shore_distance(at)>2.0 and not in_building(at,4.0)

# trackside.gd puts standing spectators at braking corners. The official seating map sells no
# ground at the barriers outside the grandstands and the four lawns (build_dressing()).
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

func world_outline(flat_points: Array) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
	return outline

# The station nearest a ground point and the point's lane there, as Stands.station_of() gives
# them, looking only at the centreline within NEAR_REACH metres: searching the whole lap for every
# point slows the circuit's loading.
const NEAR_REACH := 200.0
var station_buckets := {}
func station_near(at: Vector2) -> Vector2:
	if station_buckets.is_empty():
		for i in range(centres.size()-1):
			var key := Vector2i(floori(centres[i].x/ROAD_BUCKET),floori(centres[i].z/ROAD_BUCKET))
			if not station_buckets.has(key): station_buckets[key] = []
			station_buckets[key].append(i)
	var best := INF
	var found := Vector2.ZERO
	var reach := ceili(NEAR_REACH/ROAD_BUCKET)
	var home := Vector2i((at/ROAD_BUCKET).floor())
	for z in range(home.y-reach,home.y+reach+1):
		for x in range(home.x-reach,home.x+reach+1):
			for i: int in station_buckets.get(Vector2i(x,z),[]):
				var a := Vector2(centres[i].x,centres[i].z)
				var along := Vector2(centres[i+1].x,centres[i+1].z)-a
				var share := clampf((at-a).dot(along)/along.length_squared(),0.0,1.0)
				var offset := at-a-along*share
				if offset.length_squared()>=best: continue
				best = offset.length_squared()
				found = Vector2((i+share)*STEP,offset.length()*signf(along.cross(offset)))
	return found if best<INF else Stands.station_of(self,at)

# The grandstands, each a bank of cross sections [front x, front z, rear x, rear z] in plan metres,
# measured from an aerial photograph and OpenStreetMap's outlines (Map.STANDS).
const Stands := preload("res://src/tracks/imola_stands.gd")
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const STAND_B1 := [[-17,-256,-49,-256],[-18,-310,-50,-310],[-18.5,-363,-50.5,-363],[-19,-415,-51,-415]]
const STAND_B2 := [[-36,-424,-51,-424],[-37,-452,-53,-453],[-36,-466,-52,-468],[-32,-476,-47,-484],[-25,-486,-39,-496],
	[-17,-493,-28,-505],[0,-501,-5,-517],[10,-500,3,-521],[28,-503,22,-526],[47,-506,41,-530],[80,-509,82,-534],
	[119,-506,123,-530],[149,-497,157,-522],[185,-482,196,-505]]
const STAND_E := [
	[[734,19,723,7],[759,-7,748,-18]],
	[[762,-9,755,-23],[793,-25,786,-39],[796,-26,794,-42],[831,-30,829,-46]],
	[[834,-31,837,-46],[870,-24,872,-40],[905,-9,911,-24],[935,14,945,1],[959,44,972,33]]]
# Grandstands H and K, on the way into the Turn 14 hairpin and out of it, sit in two decks under
# rows of round canopies. These are the notches between neighbouring canopies: at H's front and at
# K's back.
const NOTCHES_H := [[-19,559],[-41,568],[-64,578],[-87,585],[-109,595],[-132,601],[-154,611],[-178,618],[-200,628],[-222,635],
	[-244,644],[-267,651],[-289,660],[-311,669]]
const NOTCHES_K := [[-357,560],[-333,550],[-312,541],[-289,532],[-268,523],[-244,513],[-223,504],[-201,495],[-179,486],[-157,477],
	[-135,467],[-112,459],[-91,448],[-75,437]]
const CANOPY := 14.5
# The ground of every mapped stand and lawn, kept clear of trees and town.
var spectator_outlines: Array[PackedVector2Array] = []
func build_stands() -> void:
	var atlas := Tribune.new(Color("#d8dde3"))
	# Grandstand A's two tiers, under its own roof.
	var lower := []
	var upper := []
	for k in range(12):
		var z := 186.0-k*29.4
		lower.append([-19,z,-39,z])
		upper.append([-42,z,-64,z])
	var tier := Terraces.new(self,atlas.mat,Color("#eceae4"))
	tier.bank(lower,false,0.42)
	tier.finish("GrandstandALower")
	taken_ground.append_array(tier.bays)
	tier = Terraces.new(self,atlas.mat,Color("#eceae4"))
	tier.front_height = 13.5
	tier.bank(upper,false,0.5)
	tier.finish("GrandstandAUpper")
	taken_ground.append_array(tier.bays)
	crowd_spots.append(road(LINE-20,-30)+Vector3.UP*6.0)
	# B is open; E's roof is an estimate, as no source says whether it has one.
	var open := Terraces.new(self,atlas.mat,Color("#d9a3b4"))
	open.bank(STAND_B1)
	open.bank(STAND_B2)
	open.finish("GrandstandB")
	taken_ground.append_array(open.bays)
	var covered := Terraces.new(self,atlas.mat,Color("#eceae4"))
	covered.roof_tint = ROOF_WHITE
	for run: Array in STAND_E: covered.bank(run,true)
	covered.finish("GrandstandE")
	taken_ground.append_array(covered.bays)
	var petals := Terraces.new(self,atlas.mat,Color("#eceae4"))
	canopy_stand(petals,NOTCHES_H,Vector2(0.348,0.9376),Vector2(1,25),9.0)
	canopy_stand(petals,NOTCHES_K,Vector2(0.4,0.917),Vector2(26,4),11.5)
	petals.finish("GrandstandsHK")
	taken_ground.append_array(petals.bays)
	var heard := {}
	for stand: Array in Map.STANDS:
		var outline := world_outline(stand[2])
		spectator_outlines.append(outline)
		# One crowd sound for each stand, from the middle of its first part.
		if not heard.has(stand[0]): heard[stand[0]] = Stands.middle(outline)
	for at: Vector2 in heard.values():
		crowd_spots.append(Vector3(at.x,road(LINE).y+3.0,at.y))

# Seats whose front and rear lie seats.x and seats.y metres from the notches along normal, and a
# round canopy between each two notches, its middle that many metres from them.
func canopy_stand(batch: Terraces, notches: Array, normal: Vector2, seats: Vector2, canopy: float) -> void:
	var sections := []
	for k in range(notches.size()):
		var at := Vector2(notches[k][0],notches[k][1])
		var front := at+normal*seats.x
		var rear := at+normal*seats.y
		sections.append([front.x,front.y,rear.x,rear.y])
		if k>0: round_canopy(((at+Vector2(notches[k-1][0],notches[k-1][1]))*0.5+normal*canopy)*plan_scale,CANOPY)
	batch.bank(sections,false,0.5,true)

func on_spectator_ground(at: Vector2) -> bool:
	if Dressing.in_crowd(crowd_ground,at): return true
	if spectator_boxes.size()!=spectator_outlines.size():
		spectator_boxes.clear()
		for outline in spectator_outlines:
			var box := Rect2(outline[0],Vector2.ZERO)
			for point in outline: box = box.expand(point)
			spectator_boxes.append(box)
	for k in range(spectator_outlines.size()):
		if spectator_boxes[k].has_point(at) and Geometry2D.is_point_in_polygon(at,spectator_outlines[k]): return true
	return false
var spectator_boxes: Array[Rect2] = []

# Grandstand A: its roof over the seats, and the two bridges across the start straight at its
# ends, from its red stair towers to the glass towers beside the pit building. Both stand clear
# over the road and the seats, so their outlines are kept out of the ground other pieces avoid.
func build_grandstand_a() -> void:
	roofs = SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var surfaces := {}
	var pieces: Array = [Map.GRANDSTAND_A_ROOF]
	pieces.append_array(Map.GRANDSTAND_A_BRIDGES)
	var number := 9000
	for item: Array in pieces:
		var flat_points: Array = item[2]
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		number += 1
		if number>9001:
			# Project the two galleries onto the pit straight.
			var first := station_near((outline[0]+outline[1])*0.5).x
			var last := station_near((outline[2]+outline[3])*0.5).x
			var span := wrapf(last-first,-length_m*0.5,length_m*0.5)
			pavement_profile.spans.append(Vector2(first+span*0.5,absf(span)*0.5))
		var before := building_outlines.size()
		add_building(surfaces,outline,item[0],item[1],FACADES[0],number)
		# A mapped building has no underside, and these three are seen from below.
		var under := -INF
		for point in outline: under = maxf(under,forest_floor(Vector3(point.x,0,point.y)).y+item[1])
		var corners: Array[Vector3] = []
		for point in outline: corners.append(Vector3(point.x,under,point.y))
		roof_face(corners[0],corners[1],corners[2],Color("#b9bbb9"))
		roof_face(corners[0],corners[2],corners[3],Color("#b9bbb9"))
		while building_outlines.size()>before:
			building_outlines.pop_back()
			building_rects.pop_back()
	for key: Vector2i in surfaces:
		var mesh := MeshInstance3D.new()
		mesh.name = "GrandstandA"
		mesh.mesh = surfaces[key].commit()
		mesh.material_override = facade_material
		add_child(mesh)

# The lakes and ponds, a little below the road, in squares cut to the mapped water's edge so their
# small waves have vertices to move.
func build_water() -> void:
	var level := water_level()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ground := Rect2(Vector2(ground_centre.x,ground_centre.z)-Vector2(ground_size.x,ground_size.z)*0.5,Vector2(ground_size.x,ground_size.z))
	const CELL := 16.0
	for ring in water_rings:
		var box := Rect2(ring[0],Vector2.ZERO)
		for point in ring: box = box.expand(point)
		box = box.intersection(ground)
		if not box.has_area(): continue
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
	water.name = "Lakes"
	water.mesh = surface.commit()
	water.material_override = water_material(Color("#4f7468"))
	add_child(water)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Flat land all round, with the towers of central Shanghai far off to the east-south-east.
	return [[80,140,"city",1.6,0.35],[140,80,"city",0.5,0.4]]
