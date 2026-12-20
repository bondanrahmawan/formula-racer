extends "res://src/tracks/mapped_city.gd"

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
const Map := preload("res://src/tracks/las_vegas_map.gd")
const SPHERE_SHADER := preload("res://src/tracks/sphere_display.gdshader")
# Wall colours of the buildings, which Map.FOOTPRINTS index: cream, sand, white and grey
# stucco; the gold glass of Wynn, Encore, the Mirage and Trump; the blue glass of the
# Cosmopolitan and its neighbours; the green glass of the MGM Grand; the pink and coral of the
# Flamingo and Treasure Island; and dark glass.
const FACADES := [Color("#e3d7c1"),Color("#cdbb98"),Color("#ece8df"),Color("#b4b0a8"),Color("#a98450"),
	Color("#5d7d98"),Color("#4a7f66"),Color("#d39a84"),Color("#3f4a55")]
# The Sphere, the Eiffel Tower of the Paris resort at half the real one's size, the Paris
# resort's balloon sign and the High Roller wheel, in plan metres.
const SPHERE_AT := Vector2(-894.8,-942.8)
const SPHERE_RADIUS := 78.5
const SPHERE_HEIGHT := 112.0
const EIFFEL_AT := Vector2(-922.2,390.7)
const BALLOON_AT := Vector2(-872.4,496.9)
const HIGH_ROLLER_AT := Vector2(-1039.0,-291.0)
# The shore of the Bellagio Fountains lake, 3.4 hectares, from OpenStreetMap, as x, z pairs in
# plan metres. The game keeps LAKE_ROAD_GAP metres of it clear for the Strip's pavement and the
# Bellagio Fountain Club.
const LAKE_SHORE := [-931,540,-952,521,-978,482,-1005,449,-1020,433,-1041,414,-1061,383,-1088,350,-1106,327,-1123,309,-1129,311,-1147,342,-1136,367,-1152,377,-1166,406,-1178,428,-1185,468,-1178,475,-1162,481,-1164,503,-1150,510,-1137,531,-1123,519,-1106,536,-1119,549,-1094,549,-1084,549,-1049,568,-1009,578,-979,578,-960,574]
const LAKE_ROAD_GAP := 32.0

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.664,-0.748)
	land_tint = Color("#a08f74")
	city_tint = Color("#8a8580")
	# Typical air temperature at the race, late on a November evening in the desert, in °C.
	usual_temp_c = 13.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 5 onto Koval Lane; Sector 2 ends on the
	# Las Vegas Strip entering the Turn 14-16 chicane.
	sector_splits = Vector2(bends[4].y+60.0-LINE,bends[13].x-80.0-LINE)/length_m
	# The pit lane leaves the road at Turn 17 and runs on the left of the start straight, in front
	# of the Grand Prix Plaza, as OpenStreetMap shows it: it is about 12 m from the centreline along
	# the straight. The real lane rejoins after Turn 1, but a lane beside the road cannot follow
	# Turn 1's 26 m radius, so it rejoins just before the bend.
	pit_from = -265.0
	pit_to = 150.0
	pit_box_from = -130.0
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle localized corner camber on the fast sweeping bends without lifting street walls.
	apply_banking([
		[bends[2].x,bends[3].y,2.0],
		[bends[11].x,bends[11].y,2.2],
		[bends[16].x,bends[16].y,1.8]
	],40.0)
	# The Grand Prix runs late at night under floodlights and the lights of the Strip.
	night_race = true
	# The city's own footbridges stand where the map has them (FOOTBRIDGES).
	shared_footbridges = false
	# The sprint ends after Turn 5.
	sprint_finish = bends[4].y+50

func _init() -> void:
	# Car parks, paving and desert dust between the resorts.
	grass_color = Color("#65646a")
	verge_color = Color("#77777b")
	# Las Vegas night-race high-contrast white and crimson-red kerbs.
	curb_light = Color("#f0ece4")
	curb_dark = Color("#c8102e")
	# Level city ground around the circuit, not a hillside: it eases between the road's own
	# heights (build_rolling_heights) and blends into the Las Vegas Valley USGS NED 10 m DEM.
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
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
	apply_dem_hills()

# The lake's outline in game metres, cut back from the road, and the height of its water: just
# below the lowest ground on its shore.
var lake := PackedVector2Array()
var lake_level := 0.0
func lay_lake() -> void:
	var shore := PackedVector2Array()
	for k in range(0,LAKE_SHORE.size(),2): shore.append(flat(plan_point(Vector2(LAKE_SHORE[k],LAKE_SHORE[k+1]))))
	var street := PackedVector2Array()
	for s in range(4300,4960,10): street.append(flat(road(LINE+s)))
	for band in Geometry2D.offset_polyline(street,LAKE_ROAD_GAP,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
		for piece in Geometry2D.clip_polygons(shore,band):
			if absf(outline_area(piece))>absf(outline_area(lake)): lake = piece
	lake_level = INF
	for point in lake: lake_level = minf(lake_level,forest_floor(Vector3(point.x,0,point.y)).y)
	lake_level -= 0.15
	# The ground under the water and one grid square round it lies below the surface.
	var box := Rect2(lake[0],Vector2.ZERO)
	for point in lake: box = box.expand(point)
	box = box.grow(grid_spacing)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			if not box.has_point(at): continue
			var near := Geometry2D.is_point_in_polygon(at,lake)
			for k in lake.size():
				if near: break
				near = at.distance_to(Geometry2D.get_closest_point_to_segment(at,lake[k],lake[(k+1)%lake.size()]))<grid_spacing*0.75
			var i := z*hill_columns+x
			if near: hill_heights[i] = minf(hill_heights[i],lake_level-0.3)

static func outline_area(outline: PackedVector2Array) -> float:
	var total := 0.0
	for k in outline.size(): total += outline[k].cross(outline[(k+1)%outline.size()])
	return total*0.5

# The shared terrain blend, with the ground GROUND_BELOW under the elevation grid's heights.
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
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var w := smoothstep(55.0,165.0,road_dist[k])
			if w<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var dem_y := sample_dem(at/plan_scale)-GROUND_BELOW
			var blended := lerpf(hill_heights[k],dem_y,w)
			hill_heights[k] = minf(blended,ceiling[k])
	lay_lake()

# Paved escape roads beyond the heavy braking zones of Turn 1, Turn 5, Turn 12 and Turn 14.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 4, 11, 13]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func runoff_paved_at(_s: float) -> bool:
	return true

# Las Vegas street-circuit painted tarmac run-off aprons at heavy braking zones.
const APRON_RED := Color("#c8102e")
const APRON_GOLD := Color("#d4a017")
const APRON_SLATE := Color("#303540")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	var stripe := posmod(floori(at/7.5),2)==0
	if at>=bends[0].x-14 and at<=bends[0].y+12:
		return APRON_RED if stripe else APRON_SLATE
	if at>=bends[4].x-14 and at<=bends[4].y+12:
		return APRON_GOLD if stripe else APRON_SLATE
	if at>=bends[11].x-14 and at<=bends[11].y+12:
		return APRON_RED if stripe else APRON_GOLD
	if at>=bends[13].x-14 and at<=bends[15].y+12:
		return APRON_RED if stripe else APRON_SLATE
	return APRON_SLATE

# Keep the paddock, the ground inside Turns 1 to 4 and the lake clear.
func tree_allowed(location: Vector3) -> bool:
	var p := flat(location)/plan_scale
	if p.x> -330 or p.y< -1150 or p.y>790: return false
	if p.distance_to(SPHERE_AT)<275: return false
	return not clear_of_road(location,105.0) and not in_building(flat(location),5.0)

func asphalt_color(s: float) -> Color:
	if s>3200 and s<5140: return Color("#606171")
	if s<550 or (s>1490 and s<2260): return Color("#545561")
	return Color("#4b505b")

# Worn lane separators on public streets only, sharing the white edge-line batch.
func build_road() -> void:
	# Flamingo Road lies between the two pedestrian decks. Keep the
	# crossing paint faded where the racing line has scrubbed it.
	var junction := LINE+(FOOTBRIDGES[3]+FOOTBRIDGES[4])*0.5
	for side: float in [-1,1]:
		var crossing := junction+side*22
		for k in range(-7,7):
			var tint := Color("#a29f96") if absf(k-line_at(crossing))<2 else Color("#d0cec6")
			ribbon(crossing,crossing+3.8,k+0.16,k+0.72,0.025,tint,Pavement.MARKING)
		for k in range(-7,7):
			ribbon(crossing-2,crossing-1.62,k,k+1,0.023,Color("#b6b3aa"),Pavement.MARKING)
	for stretch in [[700,1450],[2340,2590],[3270,3820],[4070,5040],[5350,5800]]:
		for s in range(stretch[0],stretch[1],12):
			if absf(s-junction)<30: continue
			for lane: float in [-3.5,3.5]:
				ribbon(s,s+STEP,lane-0.048,lane+0.048,0.021,Color("#f2f0d8"))
	super.build_road()

var signs := preload("res://src/tracks/vegas_signs.gd").new()

# Store roof height in the existing vertex stream without changing other cities.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	super.add_building(surfaces,outline,height,underside,Color(colour,height/255.0),number)
	signs.mount(self,outline,height,number if number<=216 else number+10)

# Concrete walls stand where the tyre walls would on a permanent circuit.
func build_barriers() -> void:
	pass

func build_scenery() -> void:
	build_start_bridge("L A S   V E G A S")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	# Replace the overlapping pit fragments with one continuous hospitality block.
	var blocks := Map.FOOTPRINTS.slice(0,216)
	# The map gives only the central cupola the full 155 m height.
	# Extend the three hotel wings around it, keeping the low lakefront podium.
	blocks[51] = [145,0,0,[-1321,450,-1284,520,-1243,572,-1188,616,-1119,657,
		-1132,681,-1205,640,-1254,600,-1347,671,-1365,648,-1270,580,
		-1309,534,-1347,463]]
	blocks.append_array(Map.FOOTPRINTS.slice(226))
	blocks.append(Map.FOOTPRINTS[51])
	blocks.append([16.4,0,8,[-54,-132,-25,-132,-25,141,-54,141]])
	build_buildings(blocks,FACADES)
	signs.finish(self)
	signs = null
	build_guitar()
	facade_material.shader = preload("res://src/tracks/vegas_facade.gdshader")
	# The wall mesh and contact faces are unchanged. Give the concrete a
	# cool floodlight wash through the existing night material switch.
	var concrete := night_material(Color("#dedee1"),Color("#655f73"))
	for chunk in get_node("ConcreteWalls").get_children():
		if chunk is MeshInstance3D: chunk.material_override = concrete
	build_sphere()
	build_eiffel_tower()
	build_balloon()
	build_landmarks()
	taken_ground.append_array(building_rects)
	# Pit garages on the left of the start straight, in front of the Grand Prix Plaza, and the
	# main grandstand on the right.
	build_pit_garages(Color("#c8102e"))
	const Bank := preload("res://src/tracks/imola_terraces.gd")
	var crowd := Bank.crowd_material()
	crowd.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# The Heineken Silver Main Grandstand, opposite the pit building in the East Harmon Zone, runs
	# the whole start straight from the Turn 17 end to the Turn 1 braking zone (2025 official media
	# kit; a 2024 seating guide).
	Bank.bank(self,crowd,"Heineken Silver Main Grandstand",LINE-140,LINE+148,21,16)
	# The T-Mobile Grandstands on the outside of the run from Turn 5 to Turn 6, facing the Sphere
	# across the road.
	Bank.bank(self,crowd,"T-Mobile Grandstands",LINE+1557,LINE+1677,32,13)
	# The Turn 1 end of the Main Grandstand, outside the corner, where the buildings leave room.
	var corner: Vector2 = bends[0]
	var middle := (corner.x+corner.y)*0.5
	var outside := outside_of(corner)
	var spot := road(middle,outside*34)
	if not in_building(flat(spot),20.0) and not in_pits(spot,12.0) and clear_of_road(spot,28.0):
		named_grandstand("Heineken Silver Main Grandstand",middle,outside*32,30,5,Color("#d4a017"))
		crowd_spots.append(road(middle,outside*36)+Vector3.UP*3.0)
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	# Keep real open lots between OSM podiums, with the distant valley skyline.
	var city := Town.new(self,2023)
	city.skyline(330.0,30.0,2500.0,4500.0,32,30.0,130.0)
	city.skyline(30.0,330.0,200.0,1500.0,24,10.0,40.0)
	build_dressing()
	# Palms beside the streets and around the resorts.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2023
	tree_mix = {"palm":0.85,"broadleaf":0.15}
	build_forest(rng,140)

# Spectator areas from the 2025 official media kit, placed on the 2024 zone and grandstand maps.
# There are no public stands on the Strip, on Sands Avenue, or at Turns 12 and 14: the resorts'
# walled frontage lines them, and the Strip has only the hospitality decks in DECKS.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#c8102e")
const STAND_GOLD := Color("#d4a017")
# Grandstands as [name, from, to, side, length] in lap metres: pieces length metres long, 30 m
# out, one every length+STAND_GAP metres from from to to, where the ground allows. Where Koval
# Lane and Harmon Avenue run across the ground grid, a piece's footprint box reaches the next
# one's, so the stands there are built as fewer, longer pieces.
const STAND_GAP := 9.0
# Room for a stand is checked and claimed in parts this long, so that the square box round a
# long stand set across the ground grid does not reach buildings well behind it.
const STAND_PART := 27.0
const STANDS := [
	# The Turn 3 Grandstand (the Hello Kitty Grandstands in 2025), on the outside of Turn 3 as the
	# 2026 seating chart draws it.
	["Turn 3 Grandstand",347.0,491.0,-1.0,27.0],
	# The Heineken Grandstands of the Koval Zone, two bleachers on the west side of Koval Lane just
	# after the exit of Turn 4.
	["Heineken Grandstands",650.0,650.0,-1.0,54.0],
	["Heineken Grandstands",722.0,722.0,-1.0,54.0],
	# The small T-Mobile stand inside the run from Turn 5 to Turn 6, its back to the Sphere.
	["T-Mobile Grandstand SG8",1510.0,1510.0,-1.0,27.0],
	# The T-Mobile Grandstands outside the Turn 7-8 chicane and outside Turn 9.
	["T-Mobile Grandstands",1870.0,1942.0,1.0,27.0],
	["T-Mobile Grandstands",2073.0,2217.0,1.0,27.0],
	# The West Harmon Grandstand (the Lewis Hamilton Grandstand in 2024), on the north side of
	# Harmon Avenue on the approach to Turn 17, inside the corner along the pit entry.
	["West Harmon Grandstand",5745.0,5745.0,-1.0,120.0],
	# The Turn 17 end of the Main Grandstand, outside the corner inside Grand Prix Plaza.
	["Heineken Silver Main Grandstand",5867.0,5939.0,1.0,27.0]
]
# Standing viewing as [from, to, side] in lap metres: the Flamingo Zone by Caesars Rewards on the
# west side of the Koval Straightaway toward Turn 5, and T-Mobile general admission round the run
# from Turn 6 to Turn 7 and on the inside before Turn 9.
const VIEWING := [
	[1120.0,1449.0,-1.0],
	[1785.0,1915.0,-1.0],
	[1785.0,1915.0,1.0],
	[2057.0,2111.0,-1.0]
]
# Hospitality decks as [from, to, side, front, depth, height] in lap metres: a block behind the
# wall, front metres out and depth deep, with a lit glass front and guests on its roof terrace.
const DECKS := [
	# The Heineken Turn 4 Club, an elevated club in the Koval Zone outside Turn 4.
	[560.0,615.0,-1.0,16.0,12.0,8.0],
	# Velocity Club at The Venetian, on the east side of the Strip after Turn 12.
	[3260.0,3400.0,-1.0,16.0,10.0,7.0],
	# The Caesars Palace Viewing Experience, on the west side of the Strip.
	[4060.0,4300.0,1.0,16.0,10.0,6.0],
	# Bellagio Fountain Club, between the Strip and the fountains, with its rooftop deck.
	[4540.0,4700.0,1.0,15.0,14.0,9.0],
	# Club Paris, the trackside terrace of Paris Las Vegas opposite Bellagio.
	[4590.0,4760.0,-1.0,16.0,10.0,7.0],
	# The HGV Clubhouse, trackside on the north side of Harmon Avenue by the Turn 15-16 chicane.
	[5280.0,5560.0,-1.0,16.0,12.0,8.0]
]

# A grandstand that keeps a name, for a stand the official map names.
func named_grandstand(label: String, s: float, lane: float, length: float, rows: int, accent: Color, covered := false, follow_ground := false) -> bool:
	var before := get_child_count()
	grandstand(s,lane,length,rows,accent,covered,follow_ground)
	if get_child_count()==before: return false
	get_child(before).name = label
	return true

func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var k := 0
	for stand: Array in STANDS:
		var side: float = stand[3]
		var length: float = stand[4]
		var built := false
		var s: float = LINE+stand[1]
		while s<=LINE+stand[2]+0.1:
			if stand_fits(dressing,s,side,length):
				if named_grandstand(stand[0],s,side*30.0,length,5 if k%3!=1 else 6,STAND_RED if k%2==0 else STAND_GOLD,k%3==1,true):
					built = true
				for part in stand_parts(s,length):
					dressing.claim(dressing.frame(part,side*34.5),Vector2(5.0,STAND_PART*0.5+0.5))
				k += 1
			s += length+STAND_GAP
		if built: crowd_spots.append(road(LINE+(stand[1]+stand[2])*0.5,side*36.0)+Vector3.UP*3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	build_decks(dressing,rng)
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	for item: Array in VIEWING:
		dressing.crowd_line(LINE+item[0],LINE+item[1],item[2],rng,lot_open)
		fill_viewing(dressing,LINE+item[0],LINE+item[1],item[2],rng)
	preload("res://src/tracks/vegas_street.gd").new(self).build(dressing)

# crowd_line() leaves out each VIEWING_BLOCK metres where its strip, 22 to 29 m out, is not wholly
# free: beside the resort on Koval Lane before Turn 5, and in front of the grandstands before
# Turn 7. Spectators stand there too, on whatever ground is free between the wall and what is
# behind them, up to VIEWING_ROWS deep. Buildings are tested by their outlines: the boxes round
# them that dressing keeps cover open pavement beside a building set at an angle. The strip ends
# short of the grandstands, which start 30 m out.
const VIEWING_BLOCK := 6.0
const VIEWING_ROWS := 5
func fill_viewing(dressing: Dressing, from: float, to: float, side: float, fans: RandomNumberGenerator) -> void:
	var s := from
	while s<to:
		var middle := s+VIEWING_BLOCK*0.5
		var strip := side*(BARRIER+8.5)
		var place := dressing.frame(middle,strip)
		if not dressing.allowed(middle,strip,place,Vector2(3.8,VIEWING_BLOCK*0.5)) or not lot_open(place.origin):
			var at := s
			while at<minf(s+VIEWING_BLOCK,to):
				var lane := wall_at(at,side)+2.2
				var rows := 0
				while lane<BARRIER+10.0 and rows<VIEWING_ROWS:
					var spot := dressing.frame(at+fans.randf_range(-0.3,0.3),side*(lane+fans.randf_range(-0.2,0.2)))
					lane += 1.4
					if not clear_of_road(spot.origin,WALL+1.2) or in_building(flat(spot.origin),0.7): continue
					rows += 1
					if fans.randf()>0.7: continue
					var look := Basis(Vector3.UP,PI*0.5+fans.randf_range(-0.4,0.4))
					scenery.add(dressing.person,Transform3D(spot.basis*look.scaled(Vector3(1,fans.randf_range(0.9,1.08),1)),spot.origin),dressing.people,
						GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[fans.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,-1.0,true)
					# No palm grows through them.
					dressing.claim(Transform3D(Basis.IDENTITY,spot.origin),Vector2(0.4,0.4))
				at += 1.1
		s += VIEWING_BLOCK

# Whether a hospitality deck's cross section, from its front point near to its back point far,
# has room: behind the wall, clear of the other roads, the resorts and the pits.
func deck_fits(near: Vector3, far: Vector3) -> bool:
	return clear_of_road(near,WALL+2.0) and clear_of_road(far,WALL+4.0) and not in_building(flat(near),2.0) \
		and not in_building(flat(far),2.0) and not in_pits(near,4.0) and not in_pits(far,4.0)

const DECK_PIECE := 10.0
const DECK_ROWS := 3
func build_decks(dressing: Dressing, fans: RandomNumberGenerator) -> void:
	var glass := night_material(Color("#2c3440"),Color("#ffd9a0"))
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for item: Array in DECKS:
		var side: float = item[2]
		var front: float = item[3]
		var depth: float = item[4]
		var height: float = item[5]
		var count := maxi(1,ceili((item[1]-item[0])/DECK_PIECE))
		var last := []
		for i in count+1:
			var s: float = LINE+lerpf(item[0],item[1],float(i)/count)
			var near := road(s,side*front)
			var far := road(s,side*(front+depth))
			if not deck_fits(near,far):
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
				var centre := (n0+f0+near+far)*0.25
				centre.y = foot
				var length := along.length()+0.3
				scenery.add_box(Vector3(depth,height+0.5,length),Transform3D(basis,centre+Vector3.UP*(height*0.5-0.25)),paint,shade,true,Color("#3a3f4a"))
				# The glazed front, lit at night, and the terrace rail along the roof's road edge.
				scenery.add_box(Vector3(0.12,height*0.45,length),Transform3D(basis,centre+out*(-depth*0.5-0.06)+Vector3.UP*height*0.55),glass,shade)
				# The rail is open, a gold band at the roof's edge and a bar on top, so the guests show
				# from the road below.
				scenery.add_box(Vector3(0.16,0.35,length),Transform3D(basis,centre+out*(-depth*0.5)+Vector3.UP*(height+0.05)),paint,shade,false,Color("#d4a017"))
				scenery.add_box(Vector3(0.07,0.07,length),Transform3D(basis,centre+out*(-depth*0.5+0.05)+Vector3.UP*(height+1.0)),paint,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color("#d4a017"))
				# Guests at the rail, with each row behind a step higher.
				for step in range(DECK_ROWS):
					var back := 0.45+step*1.1
					var rise := step*0.45
					if step>0:
						scenery.add_box(Vector3(1.1,rise,length),Transform3D(basis,centre+out*(-depth*0.5+back)+Vector3.UP*(height+rise*0.5)),paint,
							GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color("#4a505c"))
					var at := 0.4
					while at<length-0.4:
						if fans.randf()<0.8:
							var origin := centre+out*(-depth*0.5+back)+ahead*(at-length*0.5)
							origin.y = foot+height+rise
							var look := Basis(Vector3.UP,PI*0.5+fans.randf_range(-0.4,0.4))
							scenery.add(dressing.person,Transform3D(basis*look.scaled(Vector3(1,fans.randf_range(0.9,1.08),1)),origin),dressing.people,
								GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[fans.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,420.0,true)
						at += 0.95
				# Keep trees and the dressing off the deck.
				var outline := PackedVector2Array([flat(n0),flat(near),flat(far),flat(f0)])
				var rect := Rect2(outline[0],Vector2.ZERO)
				for point in outline: rect = rect.expand(point)
				building_outlines.append(outline)
				building_rects.append(rect)
				taken_ground.append(rect)
			last = [near,far]

# Whether a stand with its front lane 30 m out at station s on a side has room and level ground.
func stand_fits(dressing: Dressing, s: float, side: float, length: float) -> bool:
	for part in stand_parts(s,length):
		var place := dressing.frame(part,side*34.5)
		if not lot_open(place.origin) or not dressing.allowed(part,side*34.5,place,Vector2(5.0,STAND_PART*0.5+0.5)) \
			or not dressing.level_enough(part,side*30.0,12.0): return false
	return true

# The stations of the middles of a stand's parts, for a stand length metres long centred on s.
func stand_parts(s: float, length: float) -> Array[float]:
	var count := maxi(1,ceili(length/STAND_PART-0.01))
	var parts: Array[float] = []
	for i in count: parts.append(s+(float(i)+0.5)*length/count-length*0.5)
	return parts

# Whether a piece of the dressing may stand at this ground point: clear of every resort.
func lot_open(location: Vector3) -> bool:
	return not in_building(flat(location),6.0)

var sphere_material: ShaderMaterial
var balloon_material: ShaderMaterial

func set_night(value: bool) -> void:
	super.set_night(value)
	if balloon_material!=null: balloon_material.set_shader_parameter("night",value)
	if sphere_material!=null: sphere_material.set_shader_parameter("night",value)

func set_wet(value: bool) -> void:
	super.set_wet(value)
	if balloon_material!=null: balloon_material.set_shader_parameter("wet",value)
	if sphere_material!=null: sphere_material.set_shader_parameter("wet",value)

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
	var look := night_material(Color("#6e5a44"),Color("#ffca69"))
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
	ball.radial_segments = 32
	ball.rings = 16
	var item := MeshInstance3D.new()
	item.name = "ParisBalloon"
	item.mesh = ball
	balloon_material = ShaderMaterial.new()
	balloon_material.shader = preload("res://src/tracks/vegas_balloon.gdshader")
	balloon_material.set_shader_parameter("night",night)
	balloon_material.set_shader_parameter("wet",wet)
	item.material_override = balloon_material
	item.position = at+Vector3.UP*32.0
	add_child(item)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	scenery.add_box(Vector3(5,18,5),Transform3D(Basis.IDENTITY,at+Vector3.UP*9.0),material(Color("#d9cdb6")),shade,true)
	scenery.add_box(Vector3(9,3,9),Transform3D(Basis.IDENTITY,at+Vector3.UP*18.5),material(Color("#b8343f")),shade,false)

# The 2026 race saw an enclosed blue shell, before the hotel opened.
# Loft the body, waist, shoulders and neck over the former Mirage frontage.
func build_guitar() -> void:
	# Align the shell with the axis of the mapped construction podium.
	# Its centre is offset towards the rear, leaving the Strip entrance clear.
	var base := forest_floor(plan_point(Vector2(-1634,-275)))
	var along := (plan_point(Vector2(-1593,-326))-plan_point(Vector2(-1666,-263))).normalized()
	var across_strip := along.cross(Vector3.UP)
	var footprint := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		footprint.append(flat(base+along*corner.x*65+across_strip*corner.y*16))
	building_outlines.append(footprint)
	var bounds := Rect2(footprint[0],Vector2.ZERO)
	for p in footprint: bounds = bounds.expand(p)
	building_rects.append(bounds)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Array[Vector3] = []
	const Skin := preload("res://src/tracks/covered_tribune.gd")
	for section: Vector3 in [Vector3(0,43,14),Vector3(19,55,16),Vector3(52,59,16),
			Vector3(86,42,16),Vector3(110,50,15),Vector3(127,39,14),
			Vector3(135,11,9),Vector3(184,9,8),Vector3(187,14,8),Vector3(201,13,8)]:
		var ring: Array[Vector3] = []
		for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			ring.append(base+Vector3.UP*section.x+along*section.y*corner.x+across_strip*section.z*corner.y)
		if not last.is_empty():
			for k in 4:
				var j := (k+1)%4
				var tint := Color("#4985aa") if k%2==0 else Color("#9aabb5")
				Skin.panel(st,last[k],last[j],ring[j],ring[k],tint)
				if k%2==0:
					var lip := across_strip*(-1.0 if k==0 else 1.0)*0.24
					for f: float in [0.02,0.41,0.47,0.53,0.59,0.98]:
						var a := last[k].lerp(last[j],f)+lip
						var b := ring[k].lerp(ring[j],f)+lip
						Skin.panel(st,a,b,b+along*0.7,a+along*0.7,Color("#e0e7ed"))
		last = ring
	Skin.panel(st,last[0],last[1],last[2],last[3],Color("#96a6b9"))
	var item := MeshInstance3D.new()
	item.name = "GuitarTower"
	item.mesh = st.commit()
	var shell := StandardMaterial3D.new()
	shell.vertex_color_use_as_albedo = true
	shell.vertex_color_is_srgb = true
	shell.cull_mode = BaseMaterial3D.CULL_DISABLED
	shell.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shell.albedo_color = Color("#8294af")
	item.material_override = shell
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(item)

# Where OpenStreetMap has a footbridge over the road, in lap metres: Sands Avenue, before Turn 12,
# Treasure Island to the Venetian, both sides of Flamingo Road, Planet Hollywood to the
# Cosmopolitan, and the CityCenter bridge at Turn 16. Each is drawn square to the road.
const FOOTBRIDGES := [2459.0,3038.0,3440.0,4324.0,4445.0,5000.0,5179.0]

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var neon_red := night_material(Color("#d81b38"),Color("#ff2442"))
	var neon_cyan := night_material(Color("#7ad8ff"),Color("#4fd4ff"))
	var neon_gold := night_material(Color("#f2c249"),Color("#ffbe3b"))
	var water_glow := night_material(Color("#12527c"),Color("#1d88c8"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 1. Grand Prix Plaza / F1 Pit Building neon roofline & Race Control tower.
	for k in range(6):
		var s := LINE-110.0+k*44.0
		var mid := road(s,-26.6)
		var b := Basis(Vector3.UP,atan2(-direction(s).x,-direction(s).z))
		var foot := forest_floor(mid)
		scenery.add_box(Vector3(1.2,0.85,44.0),Transform3D(b,foot+Vector3.UP*15.9),neon_red,flat_sh,false)
		scenery.add_box(Vector3(0.9,0.4,44.0),Transform3D(b,foot+Vector3.UP*10.8),neon_gold,flat_sh,false)
	var ts := bends[0].x-42.0
	var tf := forest_floor(road(ts,-28.0))
	if clear_of_road(tf,20.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.5,16.0,7.5),Transform3D(tb,tf+Vector3.UP*8.0),paint,shade,true,Color("#2c323b"))
		scenery.add_box(Vector3(10.0,3.6,10.0),Transform3D(tb,tf+Vector3.UP*17.4),neon_cyan,flat_sh,false)
		scenery.add_box(Vector3(10.6,0.75,10.6),Transform3D(tb,tf+Vector3.UP*19.7),neon_red,flat_sh,false)
		scenery.add_box(Vector3(8.0,0.55,8.0),Transform3D(tb,tf+Vector3.UP*11.5),neon_red,flat_sh,false)
	# 2. Bellagio Fountains: the lake inside its mapped shore, a stone coping, and lit water jets in
	# a long arc facing the Strip, with a shorter row behind.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in Geometry2D.triangulate_polygon(lake):
		surface.set_normal(Vector3.UP)
		surface.add_vertex(Vector3(lake[index].x,lake_level,lake[index].y))
	var water := MeshInstance3D.new()
	water.name = "BellagioLake"
	water.mesh = surface.commit()
	water.material_override = water_glow
	water.cast_shadow = flat_sh
	scenery.add_child(water)
	for k in lake.size():
		var a := lake[k]
		var b := lake[(k+1)%lake.size()]
		if a.distance_to(b)<0.5: continue
		var run := Vector3(b.x-a.x,0,b.y-a.y).normalized()
		scenery.add_box(Vector3(1.6,1.9,a.distance_to(b)+1.2),Transform3D(Basis(Vector3.UP.cross(run),Vector3.UP,run),
			Vector3((a.x+b.x)*0.5,lake_level-0.15,(a.y+b.y)*0.5)),paint,shade,true,Color("#d8cbb4"))
	var strip_ahead := direction(LINE+4600.0)
	strip_ahead.y = 0.0
	strip_ahead = strip_ahead.normalized()
	var strip_right := across(LINE+4600.0)
	strip_right.y = 0.0
	strip_right = strip_right.normalized()
	var jets_at := road(LINE+4600.0,78.0)
	jets_at.y = lake_level
	var jet_basis := Basis(strip_right,Vector3.UP,-strip_ahead)
	for j in range(41):
		var u := j/20.0-1.0
		var arc := 1.0-u*u
		var h := 6.0+26.0*arc+7.0*absf(sin(j*1.35))
		var foot := jets_at+strip_ahead*u*105.0+strip_right*(16.0*arc)
		if Geometry2D.is_point_in_polygon(flat(foot),lake):
			scenery.add_box(Vector3(0.65,h,0.65),Transform3D(jet_basis,foot+Vector3.UP*h*0.5),neon_cyan,flat_sh,false)
		foot += strip_right*18.0
		if j%3==1 and Geometry2D.is_point_in_polygon(flat(foot),lake):
			scenery.add_box(Vector3(0.85,h*0.55,0.85),Transform3D(jet_basis,foot+Vector3.UP*h*0.275),neon_gold,flat_sh,false)
	building_outlines.append(lake)
	var lake_rect := Rect2(lake[0],Vector2.ZERO)
	for point in lake: lake_rect = lake_rect.expand(point)
	building_rects.append(lake_rect)
	# 3. High Roller: 167 m illuminated observation wheel rising behind the LINQ / Koval Lane.
	var wheel_at := forest_floor(plan_point(HIGH_ROLLER_AT))
	var wheel_r := 77.0
	var hub_y := 88.0
	var hub := wheel_at+Vector3.UP*hub_y
	var wheel_yaw := Basis(Vector3.UP,0.72)
	# Four angled A-frame steel legs supporting the central axle.
	for sx: float in [-1.0,1.0]:
		for sz: float in [-1.0,1.0]:
			var foot := wheel_at+wheel_yaw*Vector3(sx*34.0,0.0,sz*22.0)
			var top := hub+wheel_yaw*Vector3(0.0,0.0,sz*7.0)
			var up_v := (top-foot).normalized()
			var side_v := up_v.cross(Vector3.UP).normalized()
			if side_v.length_squared()<0.01: side_v = Vector3.RIGHT
			var leg_b := Basis(side_v,up_v,side_v.cross(up_v))
			scenery.add_box(Vector3(3.2,foot.distance_to(top),3.2),Transform3D(leg_b,(foot+top)*0.5),paint,shade,true,Color("#c8ccd2"))
	scenery.add_box(Vector3(7.0,7.0,18.0),Transform3D(wheel_yaw,hub),neon_gold,flat_sh,false)
	# 28-segment illuminated neon rim, spokes, and passenger cabins.
	const WHEEL_SEGS := 28
	var chord := 2.0*wheel_r*sin(PI/WHEEL_SEGS)+1.2
	for k in range(WHEEL_SEGS):
		var a0 := TAU*k/WHEEL_SEGS
		var a1 := TAU*(k+1)/WHEEL_SEGS
		var am := (a0+a1)*0.5
		var rim_pos := hub+wheel_yaw*Vector3(cos(am)*wheel_r,sin(am)*wheel_r,0.0)
		var rim_b := wheel_yaw*Basis(Vector3.BACK,am)
		var rim_mat := neon_cyan
		scenery.add_box(Vector3(3.2,chord,4.2),Transform3D(rim_b,rim_pos),rim_mat,flat_sh,false)
		# Passenger pod on outer rim.
		var pod_pos := hub+wheel_yaw*Vector3(cos(a0)*(wheel_r+4.2),sin(a0)*(wheel_r+4.2),0.0)
		scenery.add_box(Vector3(5.0,4.8,5.6),Transform3D(wheel_yaw,pod_pos),neon_cyan,flat_sh,false)
		# Radial spoke (every other segment to stay lean).
		if k%2==0:
			var spoke_pos := hub+wheel_yaw*Vector3(cos(a0)*wheel_r*0.5,sin(a0)*wheel_r*0.5,0.0)
			scenery.add_box(Vector3(wheel_r,0.9,0.9),Transform3D(wheel_yaw*Basis(Vector3.BACK,a0),spoke_pos),paint,flat_sh,false,Color("#bfc5ce"))
	var wheel_rect := Rect2(flat(wheel_at)-Vector2(40,40),Vector2(80,80))
	building_outlines.append(PackedVector2Array([flat(wheel_at)+Vector2(-40,-40),flat(wheel_at)+Vector2(40,-40),flat(wheel_at)+Vector2(40,40),flat(wheel_at)+Vector2(-40,40)]))
	building_rects.append(wheel_rect)
	# 4. The footbridges over Sands Avenue, the Strip and the chicane, with lit trim.
	for number in FOOTBRIDGES.size():
		var bs: float = LINE+FOOTBRIDGES[number]
		pavement_profile.spans.append(Vector2(bs,1.4))
		var trim_mat: StandardMaterial3D = [neon_cyan,neon_gold,neon_red][number%3]
		for side: float in [-1,1]:
			illumination.signs.append(Vector3(bs,side*8.5,trim_mat.emission.h))
		var mid := road(bs)
		var right := across(bs)
		var along := direction(bs)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var deck_y := mid.y+6.8
		var half_span := WALL+2.2
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.6),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#303640"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.4,2.8),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,Color("#252a34"))
		for face: float in [-1.45,1.45]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.12),Transform3D(basis,Vector3(mid.x,deck_y+0.55,mid.z)+along*face),trim_mat,flat_sh,false)
			scenery.add_box(Vector3(span_len-2.0,0.35,0.12),Transform3D(basis,Vector3(mid.x,deck_y-0.55,mid.z)+along*face),neon_red if trim_mat!=neon_red else neon_gold,flat_sh,false)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Spring Mountains to the west, Frenchman Mountain and Sunrise Mountain to the north-east
	# and east, the McCullough Range low to the south, and the city's low sprawl between them.
	return [[215,330,"mountains",3.2,0.4],[40,110,"mountains",2.2,0.55],[150,200,"hills",1.0,0.3],[0,360,"city",0.5,0.5]]
