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
# The circuit was built on level marshland a few metres above the sea, so the road is kept level,
# HEIGHT metres above it; its real rises and falls were not surveyed.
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
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, pale grey, cream and grey
# render; blue and dark glass; the red of the stair towers at Grandstand A's ends; and the steel
# grey of Grandstand A's roof and bridges.
const FACADES := [Color("#eceae4"),Color("#cfd1cf"),Color("#e2d9c4"),Color("#a7a9a8"),Color("#7d9cb4"),
	Color("#4a5660"),Color("#b8312b"),Color("#959299")]
const STEEL := 7

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(0.973,0.231)
	land_tint = Color("#6f7a5e")
	city_tint = Color("#8c9098")
	# Typical air temperature at the race, on an April afternoon, in °C.
	usual_temp_c = 19.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# The pit lane runs on the right of the start straight, between the track and the pit
	# building. As OpenStreetMap shows it, it leaves the road after Turn 16 and rejoins before
	# Turn 1.
	pit_from = -330.0
	pit_to = 240.0
	pit_box_from = -150.0
	pit_side = 1.0
	apply_profile([Vector2(0,HEIGHT),Vector2(LAP_METRES*0.5,HEIGHT),Vector2(LAP_METRES,HEIGHT)],LAP_METRES)
	# The sprint ends after the Turn 6 hairpin.
	sprint_finish = bends[5].y+50
	for flat_points: Array in Map.WATER:
		var ring := PackedVector2Array()
		for k in range(0,flat_points.size(),2): ring.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		water_rings.append(ring)
	index_shore()

func _init() -> void:
	# Mown grass between the circuit's roads and buildings.
	grass_color = Color("#7f9a5a")
	verge_color = Color("#8ba465")
	# Level ground at the road's height, sloping down into the lakes and ponds
	# (build_rolling_heights).
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	embankment_width = 28.0
	embankment_most = 34.0
	# The escape roads are asphalt.
	runoff_paved = true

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
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var distance := shore_distance(at)
			var shore := -distance if in_water(at) else distance
			hill_heights[z*hill_columns+x] = minf(land,level+maxf(shore*SHORE_GRADE,WATER_BED))
	var radius := ceili((QUAY+grid_spacing)/grid_spacing)
	for i in range(0,centres.size()-1,3):
		var p := centres[i]
		var cell := Vector2i(((Vector2(p.x,p.z)-hill_origin)/grid_spacing).floor())
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				if (hill_origin+Vector2(x,z)*grid_spacing).distance_to(Vector2(p.x,p.z))<QUAY:
					hill_heights[z*hill_columns+x] = land

# Paved escape roads beyond the heavy braking zones of Turns 1, 6, 11 and 14.
func has_outside_runoff(s: float) -> bool:
	for i in BRAKING:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+270 or s>length_m-490 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at) and shore_distance(at)>3.0 and not in_building(at,4.0)

func on_dry_ground(location: Vector3) -> bool:
	return not in_water(flat(location))

func mast_allowed(base: Vector3) -> bool:
	return super.mast_allowed(base) and not in_water(flat(base))

func town_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at) and shore_distance(at)>20.0 and not in_building(at,8.0)

func build_scenery() -> void:
	build_start_bridge("S H A N G H A I")
	build_corner_boards(BENDS,BRAKING)
	build_water()
	build_buildings(Map.FOOTPRINTS,FACADES)
	# Pit garages on the right of the start straight, in front of the pit building, and the seats
	# of Grandstand A on the left, under its roof and between its bridges.
	build_pit_garages(Color("#3c5f8c"))
	stands(LINE-210,LINE+160,-1.0,22.0,24,Color("#d8dde3"),false)
	crowd_spots.append(road(LINE-20,-30)+Vector3.UP*6.0)
	build_grandstand_a()
	taken_ground.append_array(building_rects)
	# Stands where OpenStreetMap puts them: along the end of the start straight and round the
	# outside of Turn 1, outside Turns 12 and 13, and on the outside of both legs of the Turn 14
	# hairpin.
	stands(LINE+200,LINE+370,-1.0,26.0,10,Color("#d8dde3"))
	stands(bends[0].y,bends[1].y,-1.0,60.0,12,Color("#d8dde3"))
	crowd_spots.append(road(LINE+330,-32)+Vector3.UP*3.0)
	stands(LINE+3050,LINE+3290,-1.0,52.0,8,Color("#d8dde3"))
	stands(LINE+4310,LINE+4600,-1.0,30.0,10,Color("#eef0f2"))
	stands(LINE+4690,LINE+4940,-1.0,32.0,10,Color("#eef0f2"))
	crowd_spots.append(road(LINE+4510,-36)+Vector3.UP*3.0)
	build_big_screen(bends[13].x-40.0,outside_of(bends[13])*44.0)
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
	# Rows of plane trees and camphors along the roads and round the lakes.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	tree_mix = {"broadleaf":0.75,"poplar":0.15,"conifer":0.1}
	build_forest(rng,900)

# Race-weekend dressing (dressing.gd), not from the map: stands outside the Turn 6 and Turn 11
# braking zones, walls with boards down the straights, crowds on the way into the heavy braking
# corners, and villages of tents, low buildings and parked cars on the open lawns inside and
# round the lap. All of it keeps off the water, the lake shores and the mapped buildings.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_BLUE := Color("#3c5f8c")
func build_dressing() -> void:
	for i: int in [5,10]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-70.0
		var k := 0
		while s<bend.y+10.0:
			var spot := flat(road(s,side*38.0))
			if not (in_building(spot,8.0) or in_water(spot) or shore_distance(spot)<10.0 or in_landmark_zone(s,side)):
				grandstand(s,side*30.0,27,7 if k%3==1 else 5,STAND_BLUE if k%2==0 else Color("#d8dde3"),k%3==1,true)
			s += 33.0
			k += 1
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2005
	# The kilometre-long back straight has walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each heavy braking corner.
	for i: int in BRAKING:
		var from := bends[i].x-160.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)
	dressing.villages(rng,town_allowed,Color("#eceae4"),STAND_BLUE)
	dressing.fill_infield(2006,town_allowed,Color("#eceae4"),STAND_BLUE)

# Covered grandstands every 30 m from station from to station to, on a side (-1 left, 1 right),
# lane metres from the centreline, where the road, the pits, the buildings and the water leave
# room.
func stands(from: float, to: float, side: float, lane: float, rows: int, accent: Color, covered := true) -> void:
	var s := from
	while s<=to:
		var spot := road(s,side*(lane+6.0))
		if not (in_building(flat(spot),6.0) or in_water(flat(spot)) or shore_distance(flat(spot))<8.0 or in_pits(spot,12.0)):
			grandstand(s,side*lane,27.5,rows,accent,covered)
		s += 30.0

# Grandstand A: its roof over the seats, and the two bridges across the start straight at its
# ends, from its red stair towers to the glass towers beside the pit building. Both stand clear
# over the road and the seats, so their outlines are kept out of the ground other pieces avoid.
func build_grandstand_a() -> void:
	var surfaces := {}
	var pieces: Array = [Map.GRANDSTAND_A_ROOF]
	pieces.append_array(Map.GRANDSTAND_A_BRIDGES)
	var number := 9000
	for item: Array in pieces:
		var flat_points: Array = item[2]
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		number += 1
		var before := building_outlines.size()
		add_building(surfaces,outline,item[0],item[1],FACADES[STEEL],number)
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
