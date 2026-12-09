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
# The sea begins this far to the right of the return leg's centreline.
const SHORE := 70.0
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
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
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
	# Turn 13's iconic 12-degree banking, plus subtle 2-degree camber on key sweeping bends.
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
	grass_color = Color("#cbb488")
	verge_color = Color("#bca57c")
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
# of fill rises to the raised edge and eases back to the level within about 80 m; beyond the
# corniche's promenade the shore shelves under the sea, while inland land cells blend into the
# regional SRTM 30 m coastal elevation from jeddah_map.gd.
const GROUND_BELOW := 0.35
const SEABED := -3.0
func build_rolling_heights() -> void:
	hill_heights.fill(-GROUND_BELOW)
	var sea := sea_outline()
	var is_sea := PackedByteArray()
	is_sea.resize(hill_heights.size())
	is_sea.fill(0)
	for z in range(hill_rows):
		for x in range(hill_columns):
			if Geometry2D.is_point_in_polygon(hill_origin+Vector2(x,z)*grid_spacing,sea):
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
	apply_dem_hills(is_sea)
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

# Blends land cells (beyond 55 m from any part of the road and outside the Red Sea) into the
# real-world SRTM 30 m coastal heightfield from jeddah_map.gd while preserving the reclaimed
# shore, Turn 13 mound, and seabed.
func apply_dem_hills(is_sea: PackedByteArray) -> void:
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

# The sea's edge along the corniche, SHORE metres right of the return leg, closed far out at sea.
func sea_outline() -> PackedVector2Array:
	var shore := PackedVector2Array()
	var far := PackedVector2Array()
	var s := bends[23].y+40.0
	var to_s := bends[26].x-40.0
	while s<=to_s:
		var near := road(s,SHORE)
		var out := road(s,SHORE+900.0)
		shore.append(Vector2(near.x,near.z))
		far.append(Vector2(out.x,out.z))
		s += 20.0
	far.reverse()
	shore.append_array(far)
	return shore

# Paved escape roads beyond the heavy braking zones of Turn 1/2, Turn 4, Turn 13, Turn 22 and Turn 27.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 1, 3, 21, 26]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func runoff_paved_at(_s: float) -> bool:
	return true

# Iconic Saudi emerald-green and dark asphalt painted tarmac run-off aprons at key braking zones.
const APRON_GREEN := Color("#1a7a4c")
const APRON_DARK := Color("#2c353d")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	for i in [0, 1, 3, 12, 21, 26]:
		if at>=bends[i].x-14 and at<=bends[i].y+12:
			return APRON_GREEN if posmod(floori(at/10.0),2)==0 else APRON_DARK
	return APRON_DARK

func tree_excluded(_s: float,_side: float) -> bool:
	return true

# Concrete walls stand where the tyre walls would on a permanent circuit.
func build_barriers() -> void:
	pass

func build_scenery() -> void:
	build_start_bridge("J E D D A H")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the left of the start straight and a grandstand on the right.
	build_pit_garages(Color("#1f7a52"))
	for section in range(5):
		grandstand(LINE-90+section*29,18,27.5,6,Color("#2b8a5c"),true)
	crowd_spots.append(road(LINE-15,26)+Vector3.UP*3.0)
	# Stands on the mound outside the banked Turn 13, looking down across the banking.
	var banked: Vector2 = bends[12]
	var middle := (banked.x+banked.y)*0.5
	var outside := signf(bank_at(middle))
	for offset: float in [-62.0,0.0,62.0]:
		grandstand(middle+offset,outside*30,30,5,Color("#2b8a5c"),false,true)
	crowd_spots.append(verge_floor(middle,outside*34)+Vector3.UP*3.0)
	build_sea()
	build_corniche()
	build_fountain()
	build_landmarks()
	build_palm_avenues()
	build_infield_groves()
	build_city()
	# Tall covered stands round the lap, before the rest of the dressing takes the ground.
	gather_boxes(self)
	var stands := Dressing.new(self)
	stands.mark_taken()
	stands.tall_stands(build_open,[STAND_GREEN,STAND_WHITE],func(i: int) -> float:
		return signf(bank_at((bends[i].x+bends[i].y)*0.5)) if i==12 else outside_of(bends[i]))
	build_dressing()
	# Belts of date palms and coastal shade trees on the sand behind the walls and farther out, off
	# the corniche, which has its own palms, so trees stand over the catch fences all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(2024,[Vector2(22.0,40.0),Vector2(55.0,85.0)],{"palm":0.65,"broadleaf":0.35},func(location: Vector3) -> bool:
		return build_open(location) and tree_allowed(location),20.0)
	# Only the planted palms: tree_excluded keeps the rest of the ground bare.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2021
	tree_mix = {"palm":1.0}
	build_forest(rng,1)

# The corniche between the sea and the return leg: a lawn under two rows of palms behind the
# circuit's wall, a promenade of pale paving along the sea, lit by lamps, and a quay face where it
# meets the water. The lawn and paving are one mesh each so the palms may stand on them.
const PROMENADE := Vector2(24.0,SHORE+3.0)
const LAWN_EDGE := 50.0
func corniche_span() -> Vector2:
	return Vector2(bends[23].y+40.0,bends[26].x-40.0)

func build_corniche() -> void:
	var span := corniche_span()
	var lawn := SurfaceTool.new()
	lawn.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paving := SurfaceTool.new()
	paving.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quay := SurfaceTool.new()
	quay.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := span.x
	while s<span.y:
		var end := minf(s+10.0,span.y)
		var deck := road(s).y-GROUND_BELOW+0.06
		var deck_end := road(end).y-GROUND_BELOW+0.06
		var green := deck_corners(s,end,PROMENADE.x,LAWN_EDGE,deck,deck_end)
		add_quad(lawn,green[0],green[1],green[2],green[3])
		var pale := deck_corners(s,end,LAWN_EDGE,PROMENADE.y,deck,deck_end)
		add_quad(paving,pale[0],pale[1],pale[2],pale[3])
		var low_a := pale[2]+Vector3.DOWN*(deck-SEABED+0.2)
		var low_b := pale[3]+Vector3.DOWN*(deck_end-SEABED+0.2)
		add_quad(quay,pale[2],pale[3],low_a,low_b)
		s = end
	for part: Array in [[lawn,Color("#5f7f3f"),"CornicheLawn"],[paving,Color("#d8ccb4"),"Promenade"],[quay,Color("#b9ab92"),"Quay"]]:
		var surface: SurfaceTool = part[0]
		surface.generate_normals()
		surface.set_material(material(part[1]))
		var item := MeshInstance3D.new()
		item.name = part[2]
		item.mesh = surface.commit()
		add_child(item)
	# Two staggered rows of palms on the lawn.
	var count := floori((span.y-span.x)/24.0)
	planted_rows.append(["palm",span.x+6.0,37.0,count,24.0,10.5])
	planted_rows.append(["palm",span.x+18.0,46.0,count,24.0,9.0])
	# The service road behind the wall crosses the lawn on its way, with its own lamps.
	# Lamps along the promenade, with a rail at the quay's edge.
	var canvas := material(Color.WHITE)
	var lamp := night_material(Color("#fff2cf"),Color("#ffd98a"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s = span.x+10.0
	while s<span.y:
		var foot := road(s,LAWN_EDGE+4.0)
		foot.y = road(s).y-GROUND_BELOW+0.06
		var turn := Basis(Vector3.UP,atan2(-direction(s).x,-direction(s).z))
		scenery.add_box(Vector3(0.22,6.5,0.22),Transform3D(turn,foot+Vector3.UP*3.25),canvas,shade,true,Color("#3f474b"))
		scenery.add_box(Vector3(0.7,0.35,0.7),Transform3D(turn,foot+Vector3.UP*6.6),lamp,flat,false,Color.WHITE)
		s += 36.0
	s = span.x
	while s<span.y:
		var end := minf(s+10.0,span.y)
		var a := road(s,PROMENADE.y-0.6)
		var b := road(end,PROMENADE.y-0.6)
		var middle := (a+b)*0.5
		middle.y = road(s).y-GROUND_BELOW+0.06+0.95
		var turn := Basis.looking_at(Vector3(b.x-a.x,0,b.z-a.z).normalized(),Vector3.UP)
		scenery.add_box(Vector3(0.1,0.1,a.distance_to(b)+0.1),Transform3D(turn,middle),canvas,flat,false,Color("#e9e6de"),true)
		s = end

# The corners of a level strip of the corniche from lane a to lane b, between stations s and end.
func deck_corners(s: float, end: float, a: float, b: float, deck: float, deck_end: float) -> Array[Vector3]:
	var corners: Array[Vector3] = [road(s,a),road(end,a),road(s,b),road(end,b)]
	for k in range(4): corners[k].y = deck if k%2==0 else deck_end
	return corners

var fountain_at := Vector3.INF
# King Fahd's Fountain: a jet of water rising out of the sea off the corniche and falling back in a
# broad plume, lit at night.
func build_fountain() -> void:
	var span := corniche_span()
	var s := lerpf(span.x,span.y,0.55)
	var base := road(s,SHORE+560.0)
	base.y = road(s).y-1.2
	fountain_at = base
	var spray := night_material(Color("#eef2f2"),Color("#b9d6ea"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	const HEIGHT := 150.0
	for k in range(10):
		var width := 2.2+k*0.35
		var piece := Transform3D(Basis(Vector3.UP,k*0.4),base+Vector3.UP*(k+0.5)*HEIGHT/10.0)
		scenery.add_box(Vector3(width,HEIGHT/10.0+0.5,width),piece,spray,shade,false,Color.WHITE)
	var crown := base+Vector3.UP*HEIGHT
	# The plume falls on every side: each fall bends outward and down in four strokes, an outer
	# veil and a shorter inner one, with a bulb of spray at the crown.
	for k in range(3):
		scenery.add_box(Vector3(9,14,9),Transform3D(Basis(Vector3.UP,k*0.5),crown+Vector3.UP*(2.0-k*5.0)),spray,shade,false,Color.WHITE)
	for k in range(33):
		var inner := k>=22
		var angle := TAU*k/22.0 if not inner else TAU*(k-22+0.5)/11.0
		var outward := Vector3(cos(angle),0,sin(angle))
		var scale := 0.55 if inner else 1.0
		var from := crown
		for stroke: Vector2 in [Vector2(9.0,4.0),Vector2(12.0,-30.0),Vector2(10.0,-62.0),Vector2(6.0,-58.0)]:
			var to := from+outward*stroke.x*scale+Vector3.UP*stroke.y*(1.0 if not inner else 0.45)
			var turn := Basis.looking_at((to-from).normalized(),Vector3.UP if absf((to-from).normalized().y)<0.95 else Vector3.RIGHT)
			scenery.add_box(Vector3(3.0,3.0,from.distance_to(to)+1.2),Transform3D(turn,(from+to)*0.5),spray,shade,false,Color.WHITE)
			from = to
	# Foam where it lands.
	for k in range(4):
		scenery.add_box(Vector3(46,1.2,46),Transform3D(Basis(Vector3.UP,k*PI/8.0),base+Vector3.UP*0.3),spray,shade,false,Color.WHITE)

# Groves of palms on round lawns in the infield, between the outward leg and the corniche, where
# the reclaimed ground is otherwise bare sand. The lawns are one mesh so the palms may stand on them.
var grove_centres: Array[Vector2] = []
func build_infield_groves() -> void:
	var lawn := SurfaceTool.new()
	lawn.begin(Mesh.PRIMITIVE_TRIANGLES)
	var groves := 0
	for s: float in [1250.0,1600.0,2700.0,950.0,3050.0,1950.0,3400.0]:
		for lane: float in [-80.0,-110.0,-140.0]:
			var centre := forest_floor(road(s,lane))
			if not clear_of_road(centre,52.0) or not tree_allowed(centre): continue
			centre.y += 0.06
			var ring: Array[Vector3] = []
			for k in range(8):
				var angle := TAU*k/8.0+0.2
				ring.append(centre+Vector3(cos(angle),0,sin(angle))*(28.0+3.0*sin(k*2.1+s)))
			for k in range(0,8,2):
				add_quad(lawn,centre,ring[k],ring[(k+2)%8],ring[k+1])
			for row in range(-2,3):
				planted_rows.append(["palm",s-22.0+absi(row)*6.0,lane+row*9.0,5-absi(row),11.0,8.0+row*0.8])
			grove_centres.append(Vector2(centre.x,centre.z))
			groves += 1
			break
		if groves==5: break
	if groves==0: return
	lawn.set_material(material(Color("#5f7f3f")))
	var item := MeshInstance3D.new()
	item.name = "InfieldLawns"
	item.mesh = lawn.commit()
	add_child(item)

# The race weekend on the bare reclaimed sand: stands outside the bends where there is room, fans
# on the sand outside the slower bends and along the walls into every bend, and tents, team
# buildings and car parks beside the lap and across the open infield. Fans may stand on the
# corniche's lawn, but nothing is built on it, on the groves' lawns or in the sea.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_GREEN := Color("#2b8a5c")
const STAND_WHITE := Color("#e9e6de")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var k := 0
	for i in range(bends.size()):
		if i==12: continue
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		while s<bend.y+20.0:
			var place := dressing.frame(s,side*34.5)
			if build_open(place.origin) and dressing.allowed(s,side*34.5,place,Vector2(5.0,14.0)) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,5 if k%3!=1 else 6,STAND_GREEN if k%2==0 else STAND_WHITE,k%3==1,true)
				dressing.claim(place,Vector2(5.0,14.0))
				k += 1
			s += 30.0
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2022
	# Fans on the sand outside the slower bends, on the first 200 m of each at most.
	for i in range(bends.size()):
		if BRAKING.has(i) or i==12: continue
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-60.0,minf(bend.y+20.0,bend.x+140.0),outside_of(bend),rng,crowd_open)
		if not slope.is_empty(): crowd_ground.append(slope)
	# Crowds along both walls on the way into every bend.
	for i in range(bends.size()):
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		if bends[i].x-from<=50.0: continue
		for side: float in [-1.0,1.0]:
			dressing.crowd_line(from,bends[i].x-10.0,side,rng,crowd_open)
	dressing.villages(rng,build_open,Color("#e6e0d2"),Color("#2b8a5c"))
	# Outer hospitality/parking pockets where the sand runs toward the city, trimmed to stay
	# clear of mapped OSM buildings and keep draw calls lean.
	var s := LINE+320.0
	var built := 0
	while s<length_m-260.0:
		for lane: float in [-105.0,105.0]:
			var place := dressing.frame(s,lane)
			if not build_open(place.origin) or not dressing.allowed(s,lane,place,Vector2(13.0,13.0)): continue
			dressing.claim(place,Vector2(13.0,13.0))
			match built%3:
				0: dressing.parking(place,rng)
				1: dressing.hospitality(place)
				2: dressing.low_building(place,rng,Color("#e6e0d2"),Color("#2b8a5c"))
			built += 1
		s += 155.0
	dressing.fill_infield(2023,build_open,Color("#e6e0d2"),Color("#2b8a5c"))

# Whether fans may stand at this ground point: out of the sea, off mapped buildings, and off the groves' lawns.
func crowd_open(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	if Geometry2D.is_point_in_polygon(at,sea_ground()): return false
	if in_building(at,6.0): return false
	for centre in grove_centres:
		if at.distance_to(centre)<36.0: return false
	return true

# Whether a stand, tent, building or car park may stand at this ground point: where fans may,
# clear of mapped buildings, and off the corniche.
func build_open(location: Vector3) -> bool:
	return crowd_open(location) and not in_building(flat(location),10.0) and not Geometry2D.is_point_in_polygon(Vector2(location.x,location.z),corniche_ground())

# The sea, as its outline, and the corniche with the sea beyond it, from just behind the return
# leg's wall.
var sea_cache := PackedVector2Array()
func sea_ground() -> PackedVector2Array:
	if sea_cache.is_empty(): sea_cache = sea_outline()
	return sea_cache

var corniche_cache := PackedVector2Array()
func corniche_ground() -> PackedVector2Array:
	if not corniche_cache.is_empty(): return corniche_cache
	var span := corniche_span()
	var far := PackedVector2Array()
	var s := span.x-20.0
	while s<=span.y+20.0:
		var near := road(s,WALL+1.0)
		var out := road(s,SHORE+900.0)
		corniche_cache.append(Vector2(near.x,near.z))
		far.append(Vector2(out.x,out.z))
		s += 20.0
	far.reverse()
	corniche_cache.append_array(far)
	return corniche_cache

func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,Vector2(location.x,location.z))

# Palms line the circuit behind its walls, one every 26 m on each side. They keep off the inside
# of every bend, so the view through it stays open, off the braking zones of the slow corners, and
# away from the start and the corniche, which has palms of its own. Buildings and stands keep
# their ground: no palm is planted where one stands.
const PALM_SPACING := 26.0
func build_palm_avenues() -> void:
	var corniche := Vector2(bends[23].y-40.0,bends[26].x)
	var s := LINE+220.0
	while s<length_m-260.0:
		if s<corniche.x or s>corniche.y:
			for side: float in [-1.0,1.0]:
				if palm_allowed(s,side): planted_rows.append(["palm",s+(side+1.0)*6.0,side*36.0,1,PALM_SPACING,9.0+2.0*sin(s*0.37)])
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
# the sea and the lagoon to the west of it. Keeps clear of mapped OSM buildings.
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
	var key := floori(spot.dot(north)/INLAND_BAND)
	return inland_edge.has(key) and spot.dot(east)>inland_edge[key]

# The Red Sea lies west of the return leg along the corniche, on the driver's right there.
func build_sea() -> void:
	var sea := SurfaceTool.new()
	sea.begin(Mesh.PRIMITIVE_TRIANGLES)
	sea.set_material(material(Color("#2f6f86")))
	var s := bends[23].y+40.0
	var to_s := bends[26].x-40.0
	while s<to_s:
		var end := minf(s+20.0,to_s)
		var corners: Array[Vector3] = []
		for lane: float in [SHORE,SHORE+900.0]:
			for station: float in [s,end]:
				# Heights are measured from the start line's road, so the sea lies just below it.
				var point := road(station,lane)
				point.y = road(station).y-1.2
				corners.append(point)
		add_quad(sea,corners[0],corners[1],corners[2],corners[3])
		s = end
	var water := MeshInstance3D.new()
	water.name = "Sea"
	water.mesh = sea.commit()
	add_child(water)

# Signature batched Jeddah night-race landmarks (zero extra draw calls via SceneryBatch):
# - Illuminated Jeddah Pit Building / Race Control cantilevered fins along the pit complex
# - Corniche Marina Lighthouse / Jeddah Yacht Club glowing waterfront beacon near Turn 13
# - Glowing night-race overhead sponsor bridges on the approach to Turn 13, Turn 22 and Turn 27
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var glow_white := night_material(Color("#f4f6f4"),Color("#dff6eb"))
	var glow_green := night_material(Color("#24a064"),Color("#2be088"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var no_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Cantilevered illuminated architectural fins and Race Control tower above the pit building
	# on the left (infield) side of the start/finish straight.
	var rc_s := LINE-45.0
	var rc_foot := forest_floor(road(rc_s,-34.0))
	var rc_basis := Basis(Vector3.UP,atan2(-direction(rc_s).x,-direction(rc_s).z))
	scenery.add_box(Vector3(10.0,16.0,14.0),Transform3D(rc_basis,rc_foot+Vector3.UP*8.0),paint,shade,true,Color("#d8dde0"))
	scenery.add_box(Vector3(13.5,3.2,16.5),Transform3D(rc_basis,rc_foot+Vector3.UP*17.2),paint,shade,false,Color("#2e424e"))
	scenery.add_box(Vector3(14.0,0.6,17.0),Transform3D(rc_basis,rc_foot+Vector3.UP*19.1),glow_green,no_shadow,false,Color.WHITE)
	for k in range(8):
		var fs := LINE-150.0+k*36.0
		var ff := forest_floor(road(fs,-30.0))
		var fb := Basis(Vector3.UP,atan2(-direction(fs).x,-direction(fs).z))
		var slant := fb*Basis(Vector3.BACK,0.22)
		scenery.add_box(Vector3(11.0,1.2,1.6),Transform3D(slant,ff+Vector3.UP*13.8+fb*Vector3(4.5,0,0)),paint,shade,false,Color("#e8ecea"))
		scenery.add_box(Vector3(11.2,0.38,1.7),Transform3D(slant,ff+Vector3.UP*14.6+fb*Vector3(4.5,0,0)),glow_white if k%2==0 else glow_green,no_shadow,false,Color.WHITE)
	# Corniche Marina Lighthouse / Jeddah Yacht Club illuminated beacon overlooking Turn 13.
	var ms := (bends[12].x+bends[12].y)*0.5
	var m_out := signf(bank_at(ms))
	var mf := forest_floor(road(ms,m_out*125.0))
	if not in_building(flat(mf),8.0):
		var mb := Basis(Vector3.UP,atan2(-direction(ms).x,-direction(ms).z))
		scenery.add_box(Vector3(11.0,5.0,11.0),Transform3D(mb,mf+Vector3.UP*2.5),paint,shade,true,Color("#e8e2d5"))
		scenery.add_box(Vector3(5.6,28.0,5.6),Transform3D(mb,mf+Vector3.UP*19.0),paint,shade,true,Color("#f0eee8"))
		for band in range(3):
			scenery.add_box(Vector3(6.2,0.9,6.2),Transform3D(mb,mf+Vector3.UP*(12.0+band*8.5)),glow_green,no_shadow,false,Color.WHITE)
		scenery.add_box(Vector3(7.4,4.2,7.4),Transform3D(mb,mf+Vector3.UP*35.0),glow_white,no_shadow,false,Color.WHITE)
		scenery.add_box(Vector3(1.2,7.0,1.2),Transform3D(mb,mf+Vector3.UP*40.5),glow_green,no_shadow,false,Color.WHITE)
	# Glowing night-race overhead sponsor bridges approaching Turn 13, Turn 22 and Turn 27.
	for site: Array in [[bends[12].x-140.0,glow_green],[bends[21].x-160.0,glow_white],[bends[26].x-150.0,glow_green]]:
		var bs: float = site[0]
		var strip_mat: Material = site[1]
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
