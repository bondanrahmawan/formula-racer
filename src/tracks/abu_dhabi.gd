extends "res://src/tracks/mapped_city.gd"

# Yas Marina Circuit, the layout raced since 2021: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/ae-2009.geojson
# The trace runs anticlockwise. Its first point is moved 15 m back onto the start line, which lies
# about 110 m beyond the timing line, located from Formula 1 timing position data.
const LAP_METRES := 5281.0
const POINTS := [
	Vector2(0,0), Vector2(0,-256.38), Vector2(-2.48,-269.48), Vector2(-11.01,-280.24),
	Vector2(-23.67,-288.61), Vector2(-36.95,-291.64), Vector2(-51.53,-290.05), Vector2(-218.22,-274.01),
	Vector2(-236.74,-269.88), Vector2(-250.96,-262.73), Vector2(-265.42,-249.58), Vector2(-273.29,-237.98),
	Vector2(-303.37,-173.54), Vector2(-317.76,-152.72), Vector2(-331.37,-137.61), Vector2(-347.63,-124.5),
	Vector2(-362.51,-114.99), Vector2(-374.78,-108.08), Vector2(-400.63,-101.17), Vector2(-419.76,-99.99),
	Vector2(-440.07,-102.45), Vector2(-463.53,-109.83), Vector2(-487.73,-120.88), Vector2(-549.68,-146.37),
	Vector2(-596.48,-158.76), Vector2(-630.22,-163.96), Vector2(-659.94,-164.93), Vector2(-813.19,-166.88),
	Vector2(-909.84,-167.46), Vector2(-921.19,-166.55), Vector2(-930.43,-165.46), Vector2(-940.54,-159.58),
	Vector2(-952.22,-148.81), Vector2(-955.75,-141.84), Vector2(-957.77,-133.53), Vector2(-957.54,-125.33),
	Vector2(-955.3,-116.24), Vector2(-949.67,-108.94), Vector2(-944.14,-104.2), Vector2(-934.67,-97.91),
	Vector2(-892.83,-77.21), Vector2(-831.27,-54.54), Vector2(-493.41,112.35), Vector2(-362.65,177.32),
	Vector2(-289.67,213.39), Vector2(-233.01,240.71), Vector2(-162.14,270.77), Vector2(-32.39,331.62),
	Vector2(84.2,388.64), Vector2(95.46,394.97), Vector2(104.22,397.39), Vector2(109.56,396.89),
	Vector2(115.35,393.08), Vector2(117.07,382.9), Vector2(117.7,344.48), Vector2(118.83,336.15),
	Vector2(127.79,330.53), Vector2(212.24,320.15), Vector2(228.15,317.82), Vector2(263.82,308.89),
	Vector2(289.74,299.85), Vector2(332.03,278.53), Vector2(371.4,253.04), Vector2(409.31,219.38),
	Vector2(558.76,75.16), Vector2(593.62,42.42), Vector2(618.28,16.25), Vector2(648.56,-19.05),
	Vector2(672.24,-49.64), Vector2(705.43,-99.77), Vector2(734.14,-145.81), Vector2(778.54,-214.03),
	Vector2(795.34,-243.51), Vector2(797.84,-261.05), Vector2(796.61,-280.11), Vector2(789.11,-298.39),
	Vector2(781.63,-308.6), Vector2(773.86,-315.78), Vector2(762.01,-323.53), Vector2(750.13,-328.61),
	Vector2(738.94,-332.18), Vector2(719.77,-333.15), Vector2(705.48,-331.21), Vector2(691.42,-327.61),
	Vector2(678.44,-321.31), Vector2(666.11,-311.54), Vector2(654.85,-298.88), Vector2(646.35,-285.02),
	Vector2(640.34,-263.98), Vector2(603.55,-95.75), Vector2(597.94,-75.17), Vector2(594.73,-66.41),
	Vector2(590.02,-57.35), Vector2(520.52,26.25), Vector2(512.33,34.53), Vector2(503.55,39.67),
	Vector2(485.68,43.98), Vector2(383.3,51.71), Vector2(375.67,49.24), Vector2(371.05,43.61),
	Vector2(369.96,35.9), Vector2(368.92,-41.46), Vector2(366.39,-50.89), Vector2(364.19,-57.01),
	Vector2(358.84,-63.87), Vector2(348.31,-71.43), Vector2(334.51,-74.74), Vector2(265.67,-84.3),
	Vector2(253.13,-80.39), Vector2(245.15,-74.53), Vector2(239.78,-64.74), Vector2(234.78,-51.02),
	Vector2(231.45,-38.91), Vector2(228.66,-22.54), Vector2(227.66,-6.13), Vector2(230.49,155.43),
	Vector2(229.63,169.21), Vector2(226.61,186.47), Vector2(221.33,203.01), Vector2(215.89,214.12),
	Vector2(207.79,220.88), Vector2(198.1,227.74), Vector2(113.31,260.43), Vector2(74,277.96),
	Vector2(62.67,281.22), Vector2(48.01,282.6), Vector2(35.74,282.06), Vector2(21.17,280.28),
	Vector2(11.58,276.52), Vector2(5.21,269.73), Vector2(2.55,262.02), Vector2(1.83,245.07)
]
# The circuit stands on level reclaimed land on Yas Island, a few metres above the sea, so the
# road is kept level, HEIGHT metres above it; its real rises and falls were not surveyed.
const HEIGHT := 4.0
# Each bend runs between two map point indices around the corner's apex from Formula 1 timing
# data. Turn 5 is the hairpin at the end of the first straight, and Turns 12 to 15 run round the
# marina and under the W Hotel.
const BENDS := [
	[1,5,"TURN 1"], [7,11,"TURN 2"], [12,21,"TURN 3"], [23,25,"TURN 4"],
	[28,40,"TURN 5"], [49,53,"TURN 6"], [54,56,"TURN 7"], [57,62,"TURN 8"],
	[72,87,"TURN 9"], [89,92,"TURN 10"], [93,96,"TURN 11"], [97,99,"TURN 12"],
	[101,105,"TURN 13"], [107,113,"TURN 14"], [115,121,"TURN 15"], [123,130,"TURN 16"]
]
const BRAKING := [0, 4, 5, 8, 11, 13]
# The map makes most of Turns 6, 7 and 12 at single points, tighter than the line driven in the
# race. Each entry is a map point index and the spread, in metres, over which the centreline is
# eased around it (mapped_track.gd ease_points).
const EASED := [[51,22.0],[55,12.0],[98,15.0]]
const Map := preload("res://src/tracks/abu_dhabi_map.gd")
const GRIDSHELL_SHADER := preload("res://src/tracks/gridshell.gdshader")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, sand, pale grey and cream
# render; blue and dark glass; and the pale glass of the W Hotel's towers.
const FACADES := [Color("#ecebe6"),Color("#d9c9a6"),Color("#c4c6c4"),Color("#e4d8bf"),Color("#6f8fa8"),
	Color("#46525c"),Color("#a9bac4")]
const W_HOTEL := 6
# The glass funnel at the middle of Ferrari World's roof, in plan metres.
const FERRARI_FUNNEL := Vector2(-1480.0,-381.0)
# The ground reaches out to this point, in plan metres, to take in Ferrari World.
const FAR_CORNER := Vector2(-1900.0,-830.0)

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(-0.991,-0.135)
	land_tint = Color("#b8a27e")
	city_tint = Color("#a39c90")
	# Typical air temperature at the race, on an early December evening, in °C.
	usual_temp_c = 26.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	var ground := AABB(ground_centre-ground_size*0.5,ground_size).expand(plan_point(FAR_CORNER))
	ground_centre = ground.get_center()
	ground_size = ground.size
	# The pit lane runs on the right of the start straight, in front of the pit building on the
	# marina side. As OpenStreetMap shows it, it leaves the road before Turn 16 and runs on past
	# Turn 1 to a tunnel under the track, rejoining after Turn 2. The game's lane runs only beside
	# the straight and rejoins before Turn 1.
	pit_from = -250.0
	pit_to = 200.0
	pit_box_from = -130.0
	pit_side = 1.0
	apply_profile([Vector2(0,HEIGHT),Vector2(LAP_METRES*0.5,HEIGHT),Vector2(LAP_METRES,HEIGHT)],LAP_METRES)
	# The Grand Prix starts at sunset and finishes under floodlights.
	night_race = true
	# The sprint ends after the Turn 5 hairpin.
	sprint_finish = bends[4].y+50
	for flat_points: Array in Map.WATER:
		var ring := PackedVector2Array()
		for k in range(0,flat_points.size(),2): ring.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		water_rings.append(ring)
	index_shore()

func _init() -> void:
	# Sand, paving and watered lawns between the circuit's buildings.
	grass_color = Color("#c2ad84")
	verge_color = Color("#b7a37f")
	# Level ground at the road's height, sloping down to the water (build_rolling_heights).
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	embankment_width = 28.0
	embankment_most = 34.0
	# The escape roads are asphalt.
	runoff_paved = true

func adjust_centreline(count: int) -> void:
	ease_points(count,POINTS,EASED)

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

# The land lies level just below the road. At the water it slopes down to a bed below the water's
# level, which lies WATER_BELOW metres below the road; its real level was not checked. Close to
# the road the land stays level to the water's edge, as along the marina's quays.
const GROUND_BELOW := 0.35
const WATER_BELOW := 3.0
const SHORE_GRADE := 0.5
const WATER_BED := -3.0
const QUAY := BARRIER+4.0
# The water runs on this far past the edge of the ground, where the land beyond rises from it.
const WATER_REACH := 320.0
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

# Paved escape roads beyond the heavy braking zones of Turns 1, 5, 6, 9, 12 and 14.
func has_outside_runoff(s: float) -> bool:
	for i in BRAKING:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+230 or s>length_m-260 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at) and shore_distance(at)>4.0 and not in_building(at,4.0)

func on_dry_ground(location: Vector3) -> bool:
	return not in_water(flat(location))

func mast_allowed(base: Vector3) -> bool:
	return super.mast_allowed(base) and not in_water(flat(base))

func town_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at) and shore_distance(at)>30.0 and not in_building(at,8.0)

func build_scenery() -> void:
	build_start_bridge("A B U   D H A B I")
	build_corner_boards(BENDS,BRAKING)
	build_water()
	build_pontoons()
	build_yachts()
	build_buildings(Map.FOOTPRINTS,FACADES)
	build_w_hotel()
	build_ferrari_world()
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight and the main grandstand on the left.
	build_pit_garages(Color("#7a5c2e"))
	stands(LINE-150,LINE+200,-1.0,24.0,6,Color("#e8e4da"))
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# The North Grandstand round the outside of the Turn 5 hairpin, the West Grandstand before
	# Turn 6, the Marina Grandstand before Turn 9 and the South Grandstand on its far side, where
	# OpenStreetMap puts them.
	stands(bends[4].x-100,bends[4].y+20,outside_of(bends[4]),30.0,7,Color("#e8e4da"))
	crowd_spots.append(road((bends[4].x+bends[4].y)*0.5,outside_of(bends[4])*36)+Vector3.UP*3.0)
	stands(LINE+2370,LINE+2690,1.0,30.0,5,Color("#e8e4da"))
	stands(LINE+2905,LINE+3165,1.0,36.0,5,Color("#e8e4da"))
	stands(LINE+3365,LINE+3500,1.0,36.0,5,Color("#e8e4da"))
	crowd_spots.append(road(LINE+3000,40)+Vector3.UP*3.0)
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	# Hotels and low blocks of Yas Island fill the gaps the map leaves, and the towers of Al Raha
	# and Abu Dhabi stand beyond the water.
	var island := Town.new(self,2009)
	island.wall_colours = [Color("#ecebe6"),Color("#e4d8bf"),Color("#d9c9a6"),Color("#c4c6c4")]
	island.pitched_share = 0.0
	island.empty_share = 0.75
	island.floors = Vector2i(1,4)
	island.tall_share = 0.03
	island.tall_floors = Vector2i(6,12)
	island.build()
	island.skyline(150.0,250.0,1500.0,4000.0,40,20.0,90.0)
	# Palms along the roads, round the hotels and by the marina.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2009
	tree_mix = {"palm":0.9,"broadleaf":0.1}
	build_forest(rng,450)

# Covered grandstands every 30 m from station from to station to, on a side (-1 left, 1 right),
# lane metres from the centreline, where the road, the pits, the buildings and the water leave
# room.
func stands(from: float, to: float, side: float, lane: float, rows: int, accent: Color) -> void:
	var s := from
	while s<=to:
		var spot := road(s,side*(lane+6.0))
		if not (in_building(flat(spot),6.0) or in_water(flat(spot)) or shore_distance(flat(spot))<15.0 or in_pits(spot,12.0)):
			grandstand(s,side*lane,27.5,rows,accent,true)
		s += 30.0

# The sea and the marina, a little below the road, in squares cut to the mapped water's edge so
# their small waves have vertices to move.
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
	water.name = "Marina"
	water.mesh = surface.commit()
	water.material_override = water_material(Color("#2f7288"))
	add_child(water)

# The marina's pontoons, a deck PONTOON_DECK metres above the water.
const PONTOON_DECK := 0.6
func build_pontoons() -> void:
	var top := water_level()+PONTOON_DECK
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := SurfaceTool.new()
	sides.begin(Mesh.PRIMITIVE_TRIANGLES)
	for flat_points: Array in Map.PONTOONS:
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		if Geometry2D.is_polygon_clockwise(outline): outline.reverse()
		var triangles := Geometry2D.triangulate_polygon(outline)
		for t in range(0,triangles.size(),3):
			var p: Array[Vector2] = [outline[triangles[t]],outline[triangles[t+1]],outline[triangles[t+2]]]
			if (p[1]-p[0]).cross(p[2]-p[0])<0.0: p = [p[0],p[2],p[1]]
			for point in p:
				surface.set_normal(Vector3.UP)
				surface.add_vertex(Vector3(point.x,top,point.y))
		for k in range(outline.size()):
			var a := outline[k]
			var b := outline[(k+1)%outline.size()]
			add_quad(sides,Vector3(a.x,top,a.y),Vector3(b.x,top,b.y),Vector3(a.x,top-1.2,a.y),Vector3(b.x,top-1.2,b.y))
	var deck := MeshInstance3D.new()
	deck.name = "Pontoons"
	deck.mesh = surface.commit()
	deck.material_override = material(Color("#b5a68c"))
	add_child(deck)
	sides.generate_normals()
	var edge := MeshInstance3D.new()
	edge.name = "PontoonSides"
	edge.mesh = sides.commit()
	var side_material := StandardMaterial3D.new()
	side_material.albedo_color = Color("#8f8574")
	side_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	edge.material_override = side_material
	add_child(edge)

# Motor yachts moored at the pontoons: a white hull, a cabin, a dark band of windows and a flying
# bridge, of a few sizes.
func build_yachts() -> void:
	var hull_mesh := yacht_hull()
	var white := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var level := water_level()+0.3
	for berth: Vector4 in Map.YACHTS:
		var at := Vector3(berth.x,level,berth.y)*Vector3(plan_scale,1,plan_scale)
		var size := berth.w
		var turn := Basis(Vector3.UP,PI*0.5-berth.z)
		scenery.add(hull_mesh,Transform3D(turn.scaled(Vector3.ONE*size),at),white,shade)
		scenery.add_box(Vector3(3.0,1.6,5.4)*size,Transform3D(turn,at+Vector3.UP*1.4*size+turn*Vector3(0,0,0.6)*size),white,shade,false,Color("#f2f2ee"))
		scenery.add_box(Vector3(3.1,0.55,4.6)*size,Transform3D(turn,at+Vector3.UP*1.5*size+turn*Vector3(0,0,0.4)*size),white,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color("#2c3a44"))
		scenery.add_box(Vector3(2.4,0.9,3.0)*size,Transform3D(turn,at+Vector3.UP*2.6*size+turn*Vector3(0,0,1.0)*size),white,shade,false,Color("#e9e9e4"))

func yacht_hull() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := PackedVector2Array([Vector2(0,-6),Vector2(1.65,-3.4),Vector2(2,0),
		Vector2(1.8,5.2),Vector2(-1.8,5.2),Vector2(-2,0),Vector2(-1.65,-3.4)])
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		var top := Vector3(a.x,0.62,a.y)
		var next := Vector3(b.x,0.62,b.y)
		add_quad(surface,top,next,Vector3(a.x*0.62,-0.75,a.y*0.85),Vector3(b.x*0.62,-0.75,b.y*0.85))
		for vertex: Vector3 in [Vector3.UP*0.62,top,next]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	return surface.commit()

var gridshell_material: ShaderMaterial

func set_night(value: bool) -> void:
	super.set_night(value)
	if gridshell_material!=null: gridshell_material.set_shader_parameter("night",value)

func set_wet(value: bool) -> void:
	super.set_wet(value)
	if gridshell_material!=null: gridshell_material.set_shader_parameter("wet",value)

# The W Hotel: its two towers (Map.FOOTPRINTS, in W_HOTEL colour), the bridge between them over the
# track at Turn 14, and the gridshell of steel and glass over each tower, which lights up in colours at
# night (gridshell.gdshader).
const SHELL_OVERHANG := 14.0
const SHELL_RIM := 26.0
func build_w_hotel() -> void:
	gridshell_material = ShaderMaterial.new()
	gridshell_material.shader = GRIDSHELL_SHADER
	gridshell_material.set_shader_parameter("night",night)
	gridshell_material.set_shader_parameter("wet",wet)
	for item: Array in Map.FOOTPRINTS:
		if item[2]!=W_HOTEL or item[0]<30.0: continue
		var flat_points: Array = item[3]
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		build_gridshell(outline,item[0]+9.0)
	# The bridge: a block of white glass from its underside to its top, over the road.
	var bridge := PackedVector2Array()
	for k in range(0,Map.W_BRIDGE.size(),2): bridge.append(Vector2(Map.W_BRIDGE[k],Map.W_BRIDGE[k+1])*plan_scale)
	var surfaces := {}
	add_building(surfaces,bridge,Map.W_BRIDGE_TOP,Map.W_BRIDGE_UNDERSIDE,FACADES[W_HOTEL].lightened(0.3),9001)
	for key: Vector2i in surfaces:
		var mesh := MeshInstance3D.new()
		mesh.name = "WHotelBridge"
		mesh.mesh = surfaces[key].commit()
		mesh.material_override = facade_material
		add_child(mesh)
	# Its outline lies over the road: keep it out of the ground other pieces avoid.
	building_outlines.pop_back()
	building_rects.pop_back()

# A gridshell over a tower's outline: from a rim SHELL_OVERHANG metres out from its walls and
# SHELL_RIM metres up, it rises in rings drawn in toward the tower's middle to a gently rounded
# top at the given height.
func build_gridshell(outline: PackedVector2Array, top: float) -> void:
	var grown := Geometry2D.offset_polygon(outline,SHELL_OVERHANG,Geometry2D.JOIN_ROUND)
	if grown.is_empty(): return
	var rim: PackedVector2Array = grown[0]
	var centre := Vector2.ZERO
	for point in rim: centre += point
	centre /= rim.size()
	# The towers stand at the water's edge: the shell is measured from the level land.
	var foot := centres[0].y-GROUND_BELOW
	var middle := Vector3(centre.x,foot+(SHELL_RIM+top)*0.5,centre.y)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 10
	var rings: Array[PackedVector3Array] = []
	for r in range(RINGS+1):
		var f := 1.0-float(r)/RINGS
		# A superellipse: steep at the rim and broad and flat on top.
		var height := SHELL_RIM+(top-SHELL_RIM)*pow(1.0-pow(f,3.0),1.0/3.0)
		var ring := PackedVector3Array()
		for point in rim:
			var at := centre+(point-centre)*f
			ring.append(Vector3(at.x,foot+height,at.y)-middle)
		rings.append(ring)
	for r in range(RINGS):
		for k in range(rim.size()):
			var j := (k+1)%rim.size()
			add_quad(surface,rings[r][k],rings[r][j],rings[r+1][k],rings[r+1][j])
	surface.generate_normals()
	var shell := MeshInstance3D.new()
	shell.name = "Gridshell"
	shell.mesh = surface.commit()
	shell.material_override = gridshell_material
	shell.position = middle
	add_child(shell)

# Ferrari World: a red roof over its mapped outline, low at the tips of its three arms and rising
# toward the glass funnel at its middle, with the funnel standing out of it.
const FERRARI_EDGE := 3.0
const FERRARI_ROOF_TOP := 45.0
func build_ferrari_world() -> void:
	var outline := PackedVector2Array()
	for k in range(0,Map.FERRARI_WORLD.size(),2): outline.append(Vector2(Map.FERRARI_WORLD[k],Map.FERRARI_WORLD[k+1])*plan_scale)
	if Geometry2D.is_polygon_clockwise(outline): outline.reverse()
	var apex := FERRARI_FUNNEL*plan_scale
	var foot := water_level()+WATER_BELOW-GROUND_BELOW
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 12
	var rings: Array[PackedVector3Array] = []
	for r in range(RINGS+1):
		var f := 1.0-float(r)/RINGS
		var height := FERRARI_EDGE+(FERRARI_ROOF_TOP-FERRARI_EDGE)*(1.0-pow(f,1.5))
		var ring := PackedVector3Array()
		for point in outline:
			var at := apex+(point-apex)*f
			ring.append(Vector3(at.x,foot+height,at.y))
		rings.append(ring)
	for k in range(outline.size()):
		var j := (k+1)%outline.size()
		# The low wall round the edge, then the roof in rings up to the funnel.
		add_quad(surface,rings[0][k]+Vector3.DOWN*(FERRARI_EDGE+0.6),rings[0][j]+Vector3.DOWN*(FERRARI_EDGE+0.6),rings[0][k],rings[0][j])
		for r in range(RINGS):
			add_quad(surface,rings[r][k],rings[r][j],rings[r+1][k],rings[r+1][j])
	surface.generate_normals()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("#c41e24")
	red.roughness = 0.55
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	var roof := MeshInstance3D.new()
	roof.name = "FerrariWorld"
	roof.mesh = surface.commit()
	roof.material_override = red
	add_child(roof)
	var funnel := MeshInstance3D.new()
	funnel.name = "FerrariWorldFunnel"
	var cone := CylinderMesh.new()
	cone.top_radius = 34.0
	cone.bottom_radius = 10.0
	cone.height = 22.0
	cone.radial_segments = 24
	cone.cap_top = false
	funnel.mesh = cone
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#9fb4bf")
	glass.metallic = 0.4
	glass.roughness = 0.2
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	funnel.material_override = glass
	funnel.position = Vector3(apex.x,foot+FERRARI_ROOF_TOP+4.0,apex.y)
	add_child(funnel)
	building_outlines.append(outline)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	building_rects.append(bounds)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Arabian Gulf to the north and east, the towers of Al Raha Beach across the water to the
	# south, and the city of Abu Dhabi far off to the south-west.
	return [[300,150,"sea",0,0],[150,205,"city",1.2,0.55],[205,250,"city",1.6,0.35],[250,300,"city",0.5,0.3]]
