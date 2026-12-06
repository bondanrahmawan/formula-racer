extends "res://src/tracks/hill_track.gd"

# Las Vegas Strip Circuit: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/us-2023.geojson
# The trace runs anticlockwise. Its first point is moved 54 m back onto the start line, which lies
# 92 m beyond the timing line (the race is 92 m short of 50 laps), located from Formula 1 timing
# position data.
const LAP_METRES := 6201.0
const POINTS := [
	Vector2(0,0), Vector2(0,-136.49), Vector2(0.1,-153.97), Vector2(-3.03,-170.08),
	Vector2(-12.09,-184.49), Vector2(-27.43,-191.09), Vector2(-42.52,-190.63), Vector2(-63.35,-182.7),
	Vector2(-80.34,-171.94), Vector2(-93.91,-158.41), Vector2(-103.74,-142.55), Vector2(-117.39,-98.92),
	Vector2(-120.63,-48.03), Vector2(-124.92,-31.88), Vector2(-143.19,-6.59), Vector2(-155.71,4.07),
	Vector2(-184.59,16.32), Vector2(-202.94,20.41), Vector2(-223,20.82), Vector2(-264.68,12.02),
	Vector2(-291.6,-2.89), Vector2(-867.51,-641.3), Vector2(-872.18,-654.55), Vector2(-868.81,-666.31),
	Vector2(-733.96,-781.52), Vector2(-694.41,-817.07), Vector2(-677.92,-840.32), Vector2(-675.95,-855.01),
	Vector2(-672.79,-898.69), Vector2(-675.46,-922.94), Vector2(-681.64,-946.15), Vector2(-688.26,-965.39),
	Vector2(-701.01,-986.79), Vector2(-717.93,-1010.72), Vector2(-729.96,-1022.94), Vector2(-741.28,-1021.07),
	Vector2(-762.42,-1006.18), Vector2(-772.9,-1004.46), Vector2(-786.57,-1008.23), Vector2(-801.19,-1020.09),
	Vector2(-809.11,-1031.19), Vector2(-819.07,-1079.89), Vector2(-823.44,-1091.32), Vector2(-828.79,-1113.04),
	Vector2(-845.41,-1126.09), Vector2(-869.38,-1122.66), Vector2(-900.27,-1100.89), Vector2(-1115.31,-919.58),
	Vector2(-1203.02,-861.96), Vector2(-1239.68,-851.58), Vector2(-1293.94,-855.61), Vector2(-1361.44,-882.68),
	Vector2(-1476.31,-937.14), Vector2(-1522.59,-941.11), Vector2(-1562.51,-936.16), Vector2(-1595.98,-923.11),
	Vector2(-1646.71,-900.84), Vector2(-1699.43,-870.11), Vector2(-1704.22,-863.18), Vector2(-1706.08,-853.5),
	Vector2(-1697.07,-834.15), Vector2(-1692.4,-819.55), Vector2(-1658.31,-687.61), Vector2(-1639.3,-608),
	Vector2(-1630.07,-567.28), Vector2(-1622.13,-527.2), Vector2(-1607.69,-457.2), Vector2(-1579.82,-370.58),
	Vector2(-1552.56,-310.63), Vector2(-1520.44,-242.36), Vector2(-1496.73,-194.12), Vector2(-1470.48,-148.43),
	Vector2(-1442.17,-103.68), Vector2(-1398.11,-40.35), Vector2(-1370.12,-5.43), Vector2(-1336.51,35.96),
	Vector2(-1240.05,143.17), Vector2(-1184.95,204.44), Vector2(-1143.27,251), Vector2(-935.44,503.2),
	Vector2(-826.9,630.92), Vector2(-771.47,693.52), Vector2(-707.02,771.02), Vector2(-697.4,773.34),
	Vector2(-689.85,770.2), Vector2(-676.23,757.67), Vector2(-662.54,752.52), Vector2(-619.12,755.16),
	Vector2(-588.85,748.81), Vector2(-557.45,730.32), Vector2(-438.8,629.48), Vector2(-288.1,492.48),
	Vector2(-162.12,382.02), Vector2(-101.65,326.87), Vector2(-57.73,275.4), Vector2(-14.17,218.91),
	Vector2(-6.07,200.57), Vector2(-1.18,183.89), Vector2(0.24,167.76)
]
# Height above sea level every 40 m from the start line, from the USGS 3D Elevation Program's
# 1/3 arc-second (about 10 m) survey sampled every 20 m along the trace and smoothed over about
# 100 m. The lap falls gently from the Strip toward Koval Lane, about 16 m in all.
const PROFILE := [
	Vector2(0,632.0), Vector2(40,631.6), Vector2(80,631.2), Vector2(120,630.9), Vector2(160,630.5), Vector2(200,630.4), Vector2(240,630.5), Vector2(280,630.7),
	Vector2(320,631.1), Vector2(360,631.5), Vector2(400,631.9), Vector2(440,632.3), Vector2(480,632.7), Vector2(520,633.0), Vector2(560,633.0), Vector2(600,632.9),
	Vector2(640,632.8), Vector2(680,632.8), Vector2(720,632.9), Vector2(760,633.0), Vector2(800,633.2), Vector2(840,633.2), Vector2(880,633.2), Vector2(920,633.1),
	Vector2(960,633.0), Vector2(1000,633.1), Vector2(1040,633.2), Vector2(1080,633.2), Vector2(1120,633.1), Vector2(1160,632.9), Vector2(1200,632.8), Vector2(1240,632.6),
	Vector2(1280,632.6), Vector2(1320,632.8), Vector2(1360,633.0), Vector2(1400,633.0), Vector2(1440,632.9), Vector2(1480,632.5), Vector2(1520,631.7), Vector2(1560,630.9),
	Vector2(1600,630.4), Vector2(1640,630.2), Vector2(1680,630.1), Vector2(1720,629.9), Vector2(1760,629.8), Vector2(1800,629.7), Vector2(1840,629.7), Vector2(1880,629.6),
	Vector2(1920,629.4), Vector2(1960,629.2), Vector2(2000,629.1), Vector2(2040,628.9), Vector2(2080,628.7), Vector2(2120,628.6), Vector2(2160,628.7), Vector2(2200,629.0),
	Vector2(2240,629.4), Vector2(2280,629.8), Vector2(2320,630.2), Vector2(2360,630.6), Vector2(2400,631.0), Vector2(2440,631.4), Vector2(2480,631.8), Vector2(2520,632.1),
	Vector2(2560,632.4), Vector2(2600,632.6), Vector2(2640,632.9), Vector2(2680,633.0), Vector2(2720,633.1), Vector2(2760,633.0), Vector2(2800,632.9), Vector2(2840,632.8),
	Vector2(2880,632.7), Vector2(2920,632.7), Vector2(2960,632.9), Vector2(3000,633.1), Vector2(3040,633.3), Vector2(3080,633.5), Vector2(3120,633.6), Vector2(3160,633.8),
	Vector2(3200,633.9), Vector2(3240,634.2), Vector2(3280,634.6), Vector2(3320,635.0), Vector2(3360,635.4), Vector2(3400,635.9), Vector2(3440,636.3), Vector2(3480,636.8),
	Vector2(3520,637.2), Vector2(3560,637.7), Vector2(3600,638.1), Vector2(3640,638.6), Vector2(3680,639.0), Vector2(3720,639.5), Vector2(3760,639.9), Vector2(3800,640.3),
	Vector2(3840,640.6), Vector2(3880,640.9), Vector2(3920,641.1), Vector2(3960,641.3), Vector2(4000,641.6), Vector2(4040,641.8), Vector2(4080,641.9), Vector2(4120,641.9),
	Vector2(4160,641.9), Vector2(4200,641.8), Vector2(4240,641.9), Vector2(4280,641.9), Vector2(4320,642.0), Vector2(4360,642.0), Vector2(4400,642.1), Vector2(4440,642.1),
	Vector2(4480,642.1), Vector2(4520,642.2), Vector2(4560,642.2), Vector2(4600,642.3), Vector2(4640,642.3), Vector2(4680,642.3), Vector2(4720,642.4), Vector2(4760,642.4),
	Vector2(4800,642.5), Vector2(4840,642.8), Vector2(4880,643.2), Vector2(4920,643.6), Vector2(4960,643.9), Vector2(5000,644.0), Vector2(5040,644.1), Vector2(5080,644.3),
	Vector2(5120,644.5), Vector2(5160,644.6), Vector2(5200,644.5), Vector2(5240,644.4), Vector2(5280,644.1), Vector2(5320,643.8), Vector2(5360,643.5), Vector2(5400,643.3),
	Vector2(5440,642.9), Vector2(5480,642.6), Vector2(5520,642.3), Vector2(5560,642.0), Vector2(5600,641.6), Vector2(5640,641.1), Vector2(5680,640.7), Vector2(5720,640.2),
	Vector2(5760,639.8), Vector2(5800,639.3), Vector2(5840,638.9), Vector2(5880,638.3), Vector2(5920,637.8), Vector2(5960,637.3), Vector2(6000,636.7), Vector2(6040,635.9),
	Vector2(6080,635.0), Vector2(6120,634.0), Vector2(6160,633.0), Vector2(6200,632.0), Vector2(6201,632.0)
]
# Each bend runs between two map point indices around the corner's apex from Formula 1 timing
# data. Turn 13 is a flat-out kink on the Strip.
const BENDS := [
	[2,6,"TURN 1"], [7,11,"TURN 2"], [12,16,"TURN 3"], [17,20,"TURN 4"],
	[21,23,"TURN 5"], [25,27,"TURN 6"], [33,35,"TURN 7"], [36,40,"TURN 8"],
	[43,46,"TURN 9"], [48,50,"TURN 10"], [52,54,"TURN 11"], [57,59,"TURN 12"],
	[70,72,"TURN 13"], [82,84,"TURN 14"], [85,86,"TURN 15"], [87,89,"TURN 16"],
	[93,97,"TURN 17"]
]
const BRAKING := [0, 4, 6, 8, 11, 13]
# Concrete walls line the streets this far from the centreline, with catch fences this tall.
const WALL := 12.0
const FENCE_HEIGHT := 3.5
const Buildings := preload("res://src/tracks/las_vegas_buildings.gd")
const FACADE_SHADER := preload("res://src/tracks/facade.gdshader")
const SPHERE_SHADER := preload("res://src/tracks/sphere_display.gdshader")
# Wall colours of the buildings, which Buildings.FOOTPRINTS index: cream, sand, white and grey
# stucco; the gold glass of Wynn, Encore, the Mirage and Trump; the blue glass of the
# Cosmopolitan and its neighbours; the green glass of the MGM Grand; the pink and coral of the
# Flamingo and Treasure Island; and dark glass.
const FACADES := [Color("#e3d7c1"),Color("#cdbb98"),Color("#ece8df"),Color("#b4b0a8"),Color("#a98450"),
	Color("#5d7d98"),Color("#4a7f66"),Color("#d39a84"),Color("#3f4a55")]
# The Sphere, the Eiffel Tower of the Paris resort at half the real one's size, and the Paris
# resort's balloon sign, in the same plan metres as POINTS.
const SPHERE_AT := Vector2(-894.8,-942.8)
const SPHERE_RADIUS := 78.5
const SPHERE_HEIGHT := 112.0
const EIFFEL_AT := Vector2(-922.2,390.7)
const BALLOON_AT := Vector2(-872.4,496.9)

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.664,-0.748)
	land_tint = Color("#a08f74")
	city_tint = Color("#8a8580")
	# Typical air temperature at the race, late on a November evening in the desert, in °C.
	usual_temp_c = 13.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# The pit lane leaves the road at Turn 17 and rejoins after Turn 1, on the left of the start
	# straight, in front of the Grand Prix Plaza, as OpenStreetMap shows it: it is about 12 m from
	# the centreline along the straight.
	pit_from = -265.0
	pit_to = 242.0
	pit_box_from = -130.0
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
	# The Grand Prix runs late at night under floodlights and the lights of the Strip.
	night_race = true
	# The sprint ends after Turn 5.
	sprint_finish = bends[4].y+50

func _init() -> void:
	# Car parks, paving and desert dust between the resorts.
	grass_color = Color("#8a857c")
	verge_color = Color("#938e86")
	# Level city ground around the circuit, not a hillside: it eases between the road's own
	# heights (build_rolling_heights).
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	embankment_width = 28.0
	embankment_most = 34.0
	# The escape roads are asphalt.
	runoff_paved = true

# The city lies just below the road, following its heights, which are eased across the ground
# by inverse-distance weights.
const GROUND_BELOW := 0.35
func build_rolling_heights() -> void:
	const STRIDE := 4
	var columns := ceili(float(hill_columns)/STRIDE)+1
	var rows := ceili(float(hill_rows)/STRIDE)+1
	var field := PackedFloat32Array()
	for z in range(rows):
		for x in range(columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing*STRIDE
			var total := 0.0
			var weights := 0.0
			for i in range(0,centres.size()-1,8):
				var p := centres[i]
				var w := 1.0/(at.distance_squared_to(Vector2(p.x,p.z))+900.0)
				total += p.y*w
				weights += w
			field.append(total/weights)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var u := float(x)/STRIDE
			var v := float(z)/STRIDE
			var f := floori(v)*columns+floori(u)
			var a := lerpf(field[f],field[f+1],u-floorf(u))
			var b := lerpf(field[f+columns],field[f+columns+1],u-floorf(u))
			hill_heights[z*hill_columns+x] = lerpf(a,b,v-floorf(v))-GROUND_BELOW
	# Within its verge and a little beyond, the ground keeps clear below every part of the road.
	var clearance := VERGE+grid_spacing*sqrt(2.0)
	var radius := ceili((clearance+30.0)/grid_spacing)
	for i in range(0,centres.size()-1,3):
		var p := centres[i]
		var cell := Vector2i(((Vector2(p.x,p.z)-hill_origin)/grid_spacing).floor())
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				var distance := (hill_origin+Vector2(x,z)*grid_spacing).distance_to(Vector2(p.x,p.z))
				var k := z*hill_columns+x
				hill_heights[k] = minf(hill_heights[k],p.y-GROUND_BELOW+maxf(0.0,distance-clearance)*0.3)

# Paved escape roads beyond the heavy braking zones of Turn 1, Turn 5, Turn 12 and Turn 14; their
# real extent was not checked.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 4, 11, 13]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+230 or s>length_m-260 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	return not in_building(Vector2(location.x,location.z),4.0)

func town_allowed(location: Vector3) -> bool:
	return not in_building(Vector2(location.x,location.z),8.0)

# Concrete walls stand where the tyre walls would on a permanent circuit.
func build_barriers() -> void:
	pass

func build_scenery() -> void:
	build_start_bridge("L A S   V E G A S")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	build_buildings()
	build_sphere()
	build_eiffel_tower()
	build_balloon()
	taken_ground.append_array(building_rects)
	# Pit garages on the left of the start straight, in front of the Grand Prix Plaza, and the
	# main grandstand on the right.
	build_pit_garages(Color("#c8102e"))
	for section in range(6):
		var s := LINE-120+section*29
		if not in_building(flat(road(s,30)),2.0): grandstand(s,18,27.5,6,Color("#c8102e"),true)
	crowd_spots.append(road(LINE-15,26)+Vector3.UP*3.0)
	# Stands outside Turns 1, 5, 7, 12 and 14 where the buildings leave room.
	for bend_index in [0, 4, 6, 11, 13]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		var outside := outside_of(corner)
		var spot := road(middle,outside*34)
		if in_building(flat(spot),20.0) or in_pits(spot,12.0) or not clear_of_road(spot,28.0): continue
		grandstand(middle,outside*32,30,5,Color("#d4a017"))
		crowd_spots.append(road(middle,outside*36)+Vector3.UP*3.0)
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	# Low blocks fill the ground between the resorts, and the towers of downtown stand about 6 km
	# to the north.
	var city := Town.new(self,2023)
	city.wall_colours = [Color("#e2d6c0"),Color("#d3c3a5"),Color("#c9b99b"),Color("#e9e2d4"),Color("#b9ad98"),Color("#d8cbb4")]
	city.pitched_share = 0.0
	city.empty_share = 0.55
	city.floors = Vector2i(1,4)
	city.tall_share = 0.04
	city.tall_floors = Vector2i(8,16)
	city.build()
	city.skyline(330.0,30.0,2500.0,4500.0,40,30.0,130.0)
	city.skyline(30.0,330.0,200.0,1500.0,40,10.0,40.0)
	# Palms beside the streets and around the resorts.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2023
	tree_mix = {"palm":0.85,"broadleaf":0.15}
	build_forest(rng,350)

static func flat(location: Vector3) -> Vector2:
	return Vector2(location.x,location.z)

# The buildings, as world outlines clear of the road, and their bounding boxes.
var building_outlines: Array[PackedVector2Array] = []
var building_rects: Array[Rect2] = []
var facade_material: ShaderMaterial
var sphere_material: ShaderMaterial

func in_building(at: Vector2, margin: float) -> bool:
	for k in range(building_rects.size()):
		if not building_rects[k].grow(margin).has_point(at): continue
		var outline := building_outlines[k]
		if Geometry2D.is_point_in_polygon(at,outline): return true
		if margin<=0.0: continue
		for j in range(outline.size()):
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at,outline[j],outline[(j+1)%outline.size()]))<margin: return true
	return false

# The road keeps this far clear of every building, beyond the walls where they stand back at the
# escape roads, and the pit straight further, past its garages.
const BUILDING_GAP := BARRIER+3.0
const PIT_BUILDING_GAP := PIT_EDGE+PIT_GARAGE_DEPTH+2.0

# The resorts and other buildings from OpenStreetMap, each its own outline raised to its height,
# with the road's band cut out of any that the map puts too near it. They are one mesh for each
# square of ground, drawn with the facade shader.
const BUILDING_CELL := 320.0
func build_buildings() -> void:
	facade_material = ShaderMaterial.new()
	facade_material.shader = FACADE_SHADER
	facade_material.set_shader_parameter("night",night)
	facade_material.set_shader_parameter("wet",wet)
	var surfaces := {}
	var half := Vector2(ground_size.x,ground_size.z)*0.5-Vector2(20,20)
	var middle := Vector2(ground_centre.x,ground_centre.z)
	var number := 0
	for item: Array in Buildings.FOOTPRINTS:
		number += 1
		var flat_points: Array = item[3]
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		var centre := Vector2.ZERO
		for point in outline: centre += point
		centre /= outline.size()
		if absf(centre.x-middle.x)>half.x or absf(centre.y-middle.y)>half.y: continue
		for piece in clear_of_road_pieces(outline):
			add_building(surfaces,piece,item[0],item[1],FACADES[item[2]],number)
	for key: Vector2i in surfaces:
		var surface: SurfaceTool = surfaces[key]
		var mesh := MeshInstance3D.new()
		mesh.name = "Buildings%d_%d" % [key.x,key.y]
		mesh.mesh = surface.commit()
		mesh.material_override = facade_material
		add_child(mesh)

# The parts of outline that lie clear of the road: BUILDING_GAP from it, and PIT_BUILDING_GAP
# from the pit straight.
func clear_of_road_pieces(outline: PackedVector2Array) -> Array[PackedVector2Array]:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	var pieces: Array[PackedVector2Array] = [outline]
	var reach := bounds.grow(PIT_BUILDING_GAP+STEP*2.0)
	var run := PackedVector2Array()
	var run_gap := 0.0
	for i in range(0,centres.size(),2):
		var at := Vector2(centres[i].x,centres[i].z)
		var gap := PIT_BUILDING_GAP if pit_progress(i*STEP)<=pit_length() else BUILDING_GAP
		if not reach.has_point(at) or (not run.is_empty() and gap!=run_gap):
			pieces = cut_band(pieces,run,run_gap)
			run = PackedVector2Array()
		if reach.has_point(at):
			run.append(at)
			run_gap = gap
	return cut_band(pieces,run,run_gap)

func cut_band(pieces: Array[PackedVector2Array], run: PackedVector2Array, gap: float) -> Array[PackedVector2Array]:
	if run.is_empty() or pieces.is_empty(): return pieces
	if run.size()==1: run.append(run[0]+Vector2(0.01,0))
	var bands := Geometry2D.offset_polyline(run,gap,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
	for band in bands:
		var kept: Array[PackedVector2Array] = []
		for piece in pieces:
			kept.append_array(Geometry2D.clip_polygons(piece,band))
		pieces = kept
	return pieces

# One building: walls from just below the ground's lowest point under it (or from its underside,
# for a part held up off the ground) to its height above the ground's highest point, and a flat
# roof.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	var area := 0.0
	for k in range(outline.size()): area += outline[k].cross(outline[(k+1)%outline.size()])
	if absf(area)*0.5<40.0: return
	if area<0.0: outline.reverse()
	var low := INF
	var high := -INF
	for point in outline:
		var y := forest_floor(Vector3(point.x,0,point.y)).y
		low = minf(low,y)
		high = maxf(high,y)
	var foot := low-0.6 if underside<=0.0 else high+underside
	var top := high+height
	var centre := outline[0]
	var key := Vector2i(floori(centre.x/BUILDING_CELL),floori(centre.y/BUILDING_CELL))
	if not surfaces.has(key):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[key] = fresh
	var surface: SurfaceTool = surfaces[key]
	var seed_value := float(number)*0.618
	var along := 0.0
	for k in range(outline.size()):
		var a := outline[k]
		var b := outline[(k+1)%outline.size()]
		var edge := b-a
		var normal := Vector3(edge.y,0,-edge.x).normalized()
		var corners := [Vector3(a.x,top,a.y),Vector3(b.x,top,b.y),Vector3(b.x,foot,b.y),Vector3(a.x,foot,a.y)]
		var uvs := [Vector2(along,top-low),Vector2(along+edge.length(),top-low),Vector2(along+edge.length(),foot-low),Vector2(along,foot-low)]
		# Clockwise as seen from outside, which faces the wall outward.
		for index in [0,2,1,0,3,2]:
			surface.set_color(colour)
			surface.set_normal(normal)
			surface.set_uv(uvs[index])
			surface.set_uv2(Vector2(seed_value,0))
			surface.add_vertex(corners[index])
		along += edge.length()
	var roof := colour.darkened(0.3)
	var triangles := Geometry2D.triangulate_polygon(outline)
	for t in range(0,triangles.size(),3):
		var p: Array[Vector2] = [outline[triangles[t]],outline[triangles[t+1]],outline[triangles[t+2]]]
		if (p[1]-p[0]).cross(p[2]-p[0])<0.0: p = [p[0],p[2],p[1]]
		for point in p:
			surface.set_color(roof)
			surface.set_normal(Vector3.UP)
			surface.set_uv(Vector2(0,-10))
			surface.set_uv2(Vector2(seed_value,0))
			surface.add_vertex(Vector3(point.x,top,point.y))
	building_outlines.append(outline)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	building_rects.append(bounds)

func set_night(value: bool) -> void:
	super.set_night(value)
	for m: ShaderMaterial in [facade_material,sphere_material]:
		if m!=null: m.set_shader_parameter("night",value)

func set_wet(value: bool) -> void:
	super.set_wet(value)
	for m: ShaderMaterial in [facade_material,sphere_material]:
		if m!=null: m.set_shader_parameter("wet",value)

# The Sphere: a ball of LED panels 157 m across, set into the ground so that it stands 112 m
# tall, its display faint by day and bright at night (sphere_display.gdshader).
func build_sphere() -> void:
	var at := plan_point(SPHERE_AT)
	at = forest_floor(at)
	var ball := SphereMesh.new()
	ball.radius = SPHERE_RADIUS
	ball.height = SPHERE_RADIUS*2.0
	ball.radial_segments = 64
	ball.rings = 32
	var item := MeshInstance3D.new()
	item.name = "Sphere"
	item.mesh = ball
	sphere_material = ShaderMaterial.new()
	sphere_material.shader = SPHERE_SHADER
	sphere_material.set_shader_parameter("night",night)
	sphere_material.set_shader_parameter("wet",wet)
	item.material_override = sphere_material
	item.position = at+Vector3.UP*(SPHERE_HEIGHT-SPHERE_RADIUS)
	add_child(item)
	var bounds := Rect2(flat(at)-Vector2.ONE*SPHERE_RADIUS,Vector2.ONE*SPHERE_RADIUS*2.0)
	var ring := PackedVector2Array()
	for k in range(24): ring.append(flat(at)+Vector2.from_angle(TAU*k/24.0)*SPHERE_RADIUS)
	building_outlines.append(ring)
	building_rects.append(bounds)

# The Eiffel Tower at the Paris resort, a half-size copy 165 m tall: four legs from a square base
# meeting at the second platform, a tapering shaft to the top and a mast. It is lit gold at night.
func build_eiffel_tower() -> void:
	var at := forest_floor(plan_point(EIFFEL_AT))
	var look := night_material(Color("#6e5a44"),Color("#ffb347"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Corner offsets and heights of the legs' joints: the base, the first platform, the second
	# and the top.
	var joints := [Vector2(22.0,0.0),Vector2(13.0,29.0),Vector2(6.5,58.0),Vector2(1.6,138.0)]
	var widths := [4.2,3.0,2.0]
	for corner: Vector2 in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
		for k in range(3):
			var from: Vector3 = at+Vector3(corner.x*joints[k].x,joints[k].y,corner.y*joints[k].x)
			var to: Vector3 = at+Vector3(corner.x*joints[k+1].x,joints[k+1].y,corner.y*joints[k+1].x)
			var up := (to-from).normalized()
			var side := up.cross(Vector3(corner.x,0,corner.y).normalized()).normalized()
			var turn := Basis(side,up,side.cross(up))
			scenery.add_box(Vector3(widths[k],from.distance_to(to)+1.0,widths[k]),Transform3D(turn,(from+to)*0.5),look,shade,false)
	for k in range(1,4):
		var size: float = joints[k].x*2.0+widths[mini(k,2)]*1.5
		scenery.add_box(Vector3(size,2.2,size),Transform3D(Basis.IDENTITY,at+Vector3.UP*joints[k].y),look,shade,false)
	scenery.add_box(Vector3(0.6,24.0,0.6),Transform3D(Basis.IDENTITY,at+Vector3.UP*150.0),look,shade,false)
	building_outlines.append(PackedVector2Array([flat(at)+Vector2(-24,-24),flat(at)+Vector2(24,-24),flat(at)+Vector2(24,24),flat(at)+Vector2(-24,24)]))
	building_rects.append(Rect2(flat(at)-Vector2(24,24),Vector2(48,48)))

# The Paris resort's balloon sign: a striped balloon 25 m across on a column, lit at night.
func build_balloon() -> void:
	var at := forest_floor(plan_point(BALLOON_AT))
	var ball := SphereMesh.new()
	ball.radius = 12.5
	ball.height = 27.0
	var item := MeshInstance3D.new()
	item.name = "ParisBalloon"
	item.mesh = ball
	item.material_override = night_material(Color("#2f5aa8"),Color("#e85a7a"))
	item.position = at+Vector3.UP*32.0
	add_child(item)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	scenery.add_box(Vector3(5,18,5),Transform3D(Basis.IDENTITY,at+Vector3.UP*9.0),material(Color("#d9cdb6")),shade,true)
	scenery.add_box(Vector3(9,3,9),Transform3D(Basis.IDENTITY,at+Vector3.UP*18.5),material(Color("#b8343f")),shade,false)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Spring Mountains to the west, Frenchman Mountain and Sunrise Mountain to the north-east
	# and east, the McCullough Range low to the south, and the city's low sprawl between them.
	return [[215,330,"mountains",3.2,0.4],[40,110,"mountains",2.2,0.55],[150,200,"hills",1.0,0.3],[0,360,"city",0.5,0.5]]
