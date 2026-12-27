extends "res://src/tracks/hill_track.gd"

# Circuit Zandvoort: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/nl-1948.geojson
# The trace starts on the start/finish line and runs clockwise.
const LAP_METRES := 4259.0
const POINTS := [
	Vector2(0,0), Vector2(0,-284.95), Vector2(1.32,-390.06), Vector2(5.89,-403.51),
	Vector2(15.32,-413.91), Vector2(27.44,-420.84), Vector2(40.31,-423.28), Vector2(54.62,-420.29),
	Vector2(66.34,-413.95), Vector2(75.41,-403.75), Vector2(81.21,-390.62), Vector2(80.78,-360.24),
	Vector2(80.99,-269.36), Vector2(85.67,-228.93), Vector2(97.13,-189.51), Vector2(113.95,-155.07),
	Vector2(116.57,-139.31), Vector2(112.73,-126.41), Vector2(102.32,-107.19), Vector2(88.22,-93.53),
	Vector2(49.15,-56.07), Vector2(40.91,-42.07), Vector2(43.17,-27.37), Vector2(47.71,-15.16),
	Vector2(57.59,-4.93), Vector2(70.24,0.07), Vector2(83.44,0.02), Vector2(100.58,-7.55),
	Vector2(174.66,-70.08), Vector2(211.23,-93.88), Vector2(244.94,-109.15), Vector2(276.1,-119.39),
	Vector2(306.7,-126.39), Vector2(329.67,-128.55), Vector2(365.97,-135.26), Vector2(397.86,-145.33),
	Vector2(417.82,-158.88), Vector2(441.24,-176.63), Vector2(466.26,-205.63), Vector2(493.35,-245.24),
	Vector2(513.57,-267.56), Vector2(533.28,-283.29), Vector2(561.46,-298.8), Vector2(584.94,-307.91),
	Vector2(684.41,-342.08), Vector2(708.93,-346.2), Vector2(733.98,-344.41), Vector2(753.94,-337.87),
	Vector2(768.98,-328.33), Vector2(784.57,-316.73), Vector2(796.82,-300.98), Vector2(806.16,-282.82),
	Vector2(812.02,-263.7), Vector2(814.36,-242.77), Vector2(811.11,-217.6), Vector2(791.69,-138.33),
	Vector2(786.43,-104.51), Vector2(782.46,-8.65), Vector2(767.19,5.02), Vector2(746.17,16.72),
	Vector2(724.62,24.43), Vector2(697.98,30.52), Vector2(668.48,32.37), Vector2(635.35,30.55),
	Vector2(599.87,22.37), Vector2(575.16,10.57), Vector2(567.32,0.33), Vector2(565,-12.91),
	Vector2(569.25,-32.48), Vector2(580.3,-48.36), Vector2(599.08,-65.63), Vector2(634.43,-87.24),
	Vector2(667.08,-111.45), Vector2(695.05,-137.94), Vector2(708.07,-158.49), Vector2(708.61,-176.88),
	Vector2(702.54,-194.23), Vector2(689.61,-208.61), Vector2(667.91,-217.57), Vector2(652.12,-216.69),
	Vector2(576.83,-195.77), Vector2(504.73,-165.71), Vector2(431.86,-124.74), Vector2(373.78,-81.58),
	Vector2(338.87,-52.34), Vector2(301.4,-17.58), Vector2(266.51,17.91), Vector2(240.48,52.62),
	Vector2(230.06,63.31), Vector2(220.31,65.3), Vector2(207,57.09), Vector2(190.91,43.77),
	Vector2(175.31,41.2), Vector2(159.12,47.17), Vector2(146.59,60.9), Vector2(142.94,75.52),
	Vector2(144.09,89.13), Vector2(158.03,112), Vector2(276.68,300.46), Vector2(283.04,313.71),
	Vector2(284.95,329.16), Vector2(283.65,343.42), Vector2(280.8,353.38), Vector2(270.19,369.45),
	Vector2(255.93,379.55), Vector2(189.68,408.29), Vector2(175.77,413.2), Vector2(154.68,418.31),
	Vector2(131.41,420.11), Vector2(111.35,419.39), Vector2(81.59,411), Vector2(58.91,397.52),
	Vector2(42.01,384.9), Vector2(25.38,365.3), Vector2(14.86,346.43), Vector2(3.54,313.21),
	Vector2(0.16,287.65), Vector2(-0.19,14.28)
]
# Lap distance and height in metres from AHN, the Dutch national laser height model (0.5 m
# terrain grid, read at 2.5 m through PDOK), sampled every 20 m along the mapped trace and
# smoothed over about 80 m. AHN measures the banked surfaces; the lift the game adds to a
# banked road's centreline was taken out first, so the two are not counted twice.
# https://service.pdok.nl/rws/ahn/wcs/v1_0
const PROFILE := [
	Vector2(0,5.1), Vector2(100,5.2), Vector2(200,5.1), Vector2(300,5.2), Vector2(400,5.8), Vector2(499,6),
	Vector2(599,4.7), Vector2(699,4.6), Vector2(799,5.8), Vector2(899,1), Vector2(999,5.9), Vector2(1099,10.6),
	Vector2(1199,7.2), Vector2(1299,4.3), Vector2(1398,4.4), Vector2(1498,8.4), Vector2(1598,11.1), Vector2(1698,8.7),
	Vector2(1798,4.9), Vector2(1898,6.3), Vector2(1998,6.1), Vector2(2098,4.5), Vector2(2197,3.7), Vector2(2297,3.8),
	Vector2(2397,3.7), Vector2(2497,3.8), Vector2(2597,4.3), Vector2(2697,4.6), Vector2(2797,4.9), Vector2(2897,5.5),
	Vector2(2997,6.7), Vector2(3096,4.9), Vector2(3196,3.4), Vector2(3296,2.7), Vector2(3396,2.6), Vector2(3496,2.8),
	Vector2(3596,3.2), Vector2(3696,2), Vector2(3796,4.3), Vector2(3896,4.4), Vector2(3995,5.3), Vector2(4095,5.9),
	Vector2(4195,5.2), Vector2(4259,5.1)
]
# Entry and exit point indices on the mapped trace, in driving order. The names follow the
# official 2026 map, which calls the bend before the Arie Luyendyk Bocht 13.
const BENDS := [
	[2,10,"TARZAN"], [15,18,"GERLACH"], [20,27,"HUGENHOLTZ"], [33,38,"HUNSERUG"],
	[39,42,"SLOTEMAKER"], [44,54,"SCHEIVLAK"], [57,64,"MASTERS"], [65,70,"BOCHT 9"],
	[73,79,"BOCHT 10"], [88,96,"HANS ERNST"], [98,104,"BOCHT 13"], [105,116,"ARIE LUYENDYK"]
]
# Effective slopes for speed planning. The outside reaches 18 degrees on both
# bowls. Inside slopes are estimates, with a gentler line through Hugenholtz.
const HUGENHOLTZ_BANK := 15.53
const LUYENDYK_BANK := 16.51
# The surveyed ground, land cover, stands and spectator areas round the circuit.
const Map := preload("res://src/tracks/zandvoort_map.gd")

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.382,-0.924)
	land_tint = Color("#a7a477")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 19.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -200.0
	pit_to = 150.0
	pit_box_from = -90.0
	apply_profile(PROFILE,LAP_METRES)
	apply_banking([[bends[2].x,bends[2].y,HUGENHOLTZ_BANK],[bends[11].x,bends[11].y,LUYENDYK_BANK]])
	# The sprint ends beyond the banked Hugenholtz.
	sprint_finish = bends[2].y+50

func _init() -> void:
	rolling_terrain = true
	grid_spacing = 10.0
	terrain_margin = 7.0
	# The dune banks beside the lap climb steeply from behind the barrier.
	terrain_clearance_grade = 0.4
	embankment_width = 38.0
	embankment_most = 42.0
	service_vehicles = true
	# Dune grass and sand.
	grass_color = Color("#8d9560")
	verge_color = Color("#b4aa80")

# The ground is the surveyed one (Map.HEIGHTS), held down beside the road as hill_track.gd holds
# its own, with the banked bowls supported and the lakes filled.
func build_rolling_heights() -> void:
	super.build_rolling_heights()
	ground_material(grass_color).set_shader_parameter("dune_sand",true)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var p := hill_vertex(x,z)
			var real := mapped_height(Vector2(p.x,p.z))
			if not is_nan(real): hill_heights[z*hill_columns+x] = real
	limit_near_road()
	# Support the high side of each bowl. A nearby lower street still needs
	# clearance under its road mesh, even when its neighbour is fully banked.
	var ceiling := PackedFloat32Array()
	ceiling.resize(hill_heights.size())
	ceiling.fill(INF)
	var supported := hill_heights.duplicate()
	var radius := ceili(85.0/grid_spacing)
	for i in range(0,centres.size()-1,6):
		var centre := Vector2(centres[i].x,centres[i].z)
		var cell := Vector2i(((centre-hill_origin)/grid_spacing).floor())
		var right := Vector2(cos(headings[i]),sin(headings[i]))
		var slope := tan(banks[i])
		var left_clearance := bank_start(i*STEP,-1.0)+grid_spacing
		var right_clearance := bank_start(i*STEP,1.0)+grid_spacing
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				var delta := hill_origin+Vector2(x,z)*grid_spacing-centre
				var distance := delta.length()
				if distance>85.0: continue
				var k := z*hill_columns+x
				var lane := delta.dot(right)
				var edge := centres[i].y+absf(slope)*bank_reach+clampf(lane,-bank_reach,bank_reach)*slope
				var clearance := left_clearance if lane<0.0 else right_clearance
				ceiling[k] = minf(ceiling[k],edge-1.0+maxf(0.0,distance-clearance)*terrain_clearance_grade)
				if lane*slope>0.0:
					var support := lerpf(edge-0.9-distance*0.035,hill_heights[k],smoothstep(44.0,82.0,distance))
					supported[k] = maxf(supported[k],support)
	for k in range(hill_heights.size()):
		hill_heights[k] = minf(supported[k],ceiling[k])
	find_lakes()

# hill_track.gd's limit beside the road, again over the surveyed ground: no higher than the road
# within the verge's clearance, then climbing at most terrain_clearance_grade.
func limit_near_road() -> void:
	var radius := ceili(132.0/grid_spacing)
	for i in range(0,centres.size()-1,4):
		var p := centres[i]
		var cell := (Vector2(p.x,p.z)-hill_origin)/grid_spacing
		var verge := PIT_EDGE+2.0 if paved_pit_side(i*STEP)!=0.0 else VERGE
		var clearance := verge+terrain_margin
		for z in range(maxi(0,floori(cell.y)-radius),mini(hill_rows,ceili(cell.y)+radius+1)):
			for x in range(maxi(0,floori(cell.x)-radius),mini(hill_columns,ceili(cell.x)+radius+1)):
				var distance := cell.distance_to(Vector2(x,z))*grid_spacing
				var index := z*hill_columns+x
				hill_heights[index] = minf(hill_heights[index],p.y+maxf(0.0,distance-clearance)*terrain_clearance_grade-0.35)

var map_heights := PackedByteArray()
var map_cover := PackedByteArray()
func load_map() -> void:
	if not map_heights.is_empty(): return
	map_heights = Marshalls.base64_to_raw(Map.HEIGHTS)
	map_cover = Marshalls.base64_to_raw(Map.COVER)

# The surveyed ground height at a plan point, NAN beyond the survey.
func mapped_height(at: Vector2) -> float:
	load_map()
	var uv := (at-Map.GRID_ORIGIN)/Map.GRID_SPACING
	var x := floori(uv.x)
	var z := floori(uv.y)
	if x<0 or z<0 or x>=Map.GRID_COLUMNS-1 or z>=Map.GRID_ROWS-1: return NAN
	var k := z*Map.GRID_COLUMNS+x
	var a := lerpf(map_heights[k],map_heights[k+1],uv.x-x)
	var b := lerpf(map_heights[k+Map.GRID_COLUMNS],map_heights[k+Map.GRID_COLUMNS+1],uv.x-x)
	return lerpf(a,b,uv.y-z)*0.25-10.0

# The mapped land cover at a plan point (Map.OPEN, Map.WATER and so on), -1 beyond the survey.
func cover_at(at: Vector2) -> int:
	load_map()
	var cell := Vector2i(((at-Map.GRID_ORIGIN)/Map.GRID_SPACING).round())
	if cell.x<0 or cell.y<0 or cell.x>=Map.GRID_COLUMNS or cell.y>=Map.GRID_ROWS: return -1
	return map_cover[cell.y*Map.GRID_COLUMNS+cell.x]

# The mapped lakes and ponds behind the dunes. Each one's water lies level, 0.3 m below the lowest
# ground round it, over a bed sunk 1.5 m below that; a pond of fewer than three ground points
# is left as ground.
var lake_mask := PackedByteArray()
var lakes: Array = []
func find_lakes() -> void:
	lake_mask.resize(hill_heights.size())
	lake_mask.fill(0)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var p := hill_vertex(x,z)
			if cover_at(Vector2(p.x,p.z))==Map.WATER and clear_of_road(p,half_width+28.0): lake_mask[z*hill_columns+x] = 1
	for start in range(lake_mask.size()):
		if lake_mask[start]!=1: continue
		var points := PackedInt32Array([start])
		lake_mask[start] = 2
		var next := 0
		var rim := INF
		while next<points.size():
			var k := points[next]
			next += 1
			var x := k%hill_columns
			var z := k/hill_columns
			for dz in range(-1,2):
				for dx in range(-1,2):
					if x+dx<0 or z+dz<0 or x+dx>=hill_columns or z+dz>=hill_rows: continue
					var n := (z+dz)*hill_columns+x+dx
					if lake_mask[n]==1 and absi(dx)+absi(dz)==1:
						lake_mask[n] = 2
						points.append(n)
					elif lake_mask[n]==0: rim = minf(rim,hill_heights[n])
		if points.size()<3 or rim==INF:
			for k in points: lake_mask[k] = 3
			continue
		var level := rim-0.3
		for k in points: hill_heights[k] = minf(hill_heights[k],level-1.5)
		lakes.append([level,points])

func build_lakes() -> void:
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lake: Array in lakes:
		var level: float = lake[0]
		var squares := {}
		for k: int in lake[1]:
			var x := k%hill_columns
			var z := k/hill_columns
			for corner: Vector2i in [Vector2i(x-1,z-1),Vector2i(x,z-1),Vector2i(x-1,z),Vector2i(x,z)]:
				if corner.x>=0 and corner.y>=0 and corner.x<hill_columns-1 and corner.y<hill_rows-1: squares[corner] = true
		for square: Vector2i in squares:
			var a := hill_origin+Vector2(square)*grid_spacing
			add_quad(water,Vector3(a.x,level,a.y),Vector3(a.x+grid_spacing,level,a.y),
				Vector3(a.x,level,a.y+grid_spacing),Vector3(a.x+grid_spacing,level,a.y+grid_spacing))
	if lakes.is_empty(): return
	# The water's facets are as wide as the ground squares, so a full glint turns a pond white.
	var look := water_material(Color("#4d6f6c"))
	look.set_shader_parameter("glint",0.05)
	water.set_material(look)
	var item := MeshInstance3D.new()
	item.name = "Lakes"
	item.mesh = water.commit()
	add_child(item)

# Whether a plan point lies on a lake: at its nearest ground point.
func in_lake(at: Vector2) -> bool:
	if lake_mask.is_empty(): return false
	var cell := Vector2i(((at-hill_origin)/grid_spacing).round())
	if cell.x<0 or cell.y<0 or cell.x>=hill_columns or cell.y>=hill_rows: return false
	return lake_mask[cell.y*hill_columns+cell.x]==2

func on_dry_ground(location: Vector3) -> bool:
	return not in_lake(Vector2(location.x,location.z))

func has_outside_runoff(s: float) -> bool:
	# Gravel and sand on the outside of Tarzan, Hans Ernst and the Masters bends.
	for i in [0, 6, 9]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

func build_scenery() -> void:
	build_start_bridge("Z A N D V O O R T")
	build_corner_boards(BENDS,[0, 2, 8, 9])
	build_pit_garages(Color("#e07a1f"))
	build_lakes()
	build_stands()
	# Banners on poles round the outside of the banked Hugenholtz, where the paddock lies.
	var hugenholtz: Vector2 = bends[2]
	var middle := (hugenholtz.x+hugenholtz.y)*0.5
	# The outside of a banked bend is its high side. Hugenholtz turns nearly half a circle, so
	# comparing its entry and exit directions would not tell the side.
	var outside := signf(bank_at(middle))
	for k in range(5):
		# Hugenholtz lies behind the pit straight: no pole or banner in the pits.
		if in_pits(road(middle-16+k*8,outside*40),3.0): continue
		var pole := landmark_block(Vector3(0.16,8,0.16),middle-16+k*8,outside*40,0,Color("#c0bbb0"))
		if pole!=null:
			var banner := block(Vector3(2.8,1.36,0.10),pole.to_global(Vector3(1.35,3.1,0)),Color("#ec812f"))
			banner.basis = pole.basis
	# The town of Zandvoort, south of the circuit behind the dunes, where it is mapped.
	build_town()
	build_dune_paths()
	# A timber shelter on the dunes behind the general admission bank at Scheivlak.
	var scheivlak: Vector2 = bends[5]
	var side := outside_of(scheivlak)
	var foot := verge_floor(scheivlak.x-26.0,side*46.0)
	if clear_of_road(foot,37.0) and not in_pits(foot,9.0):
		build_viewing_shelter(scheivlak.x-26.0,side*46.0)
	# trackside.gd puts spectators at every braking corner where their ground is free. Zandvoort's
	# fans stand only in the stands and on the general admission banks, so a small patch at the back
	# of that ground is taken.
	for bend in bends:
		for lane: float in [-BARRIER-20.0,BARRIER+20.0]:
			var back := road(bend.x-70.0,lane)
			taken_ground.append(Rect2(Vector2(back.x,back.z),Vector2.ZERO).grow(0.5))
	build_dressing()
	# Dune scrub, with woods only where they are mapped (mapped_tree_chance()).
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	tree_mix = {"conifer":0.55,"broadleaf":0.45}
	build_forest(rng,700)

# Open-front timber shelters overlook the inland dune paths. Sink each post
# to the local ground while the floor and canopy stay level.
func build_viewing_shelter(s: float, lane: float) -> void:
	var outward := across(s)*signf(lane)
	var frame := Basis(outward,Vector3.UP,outward.cross(Vector3.UP))
	var centre := verge_floor(s,lane)
	var feet: Array[Vector3] = []
	var floor_y := centre.y
	for x: float in [-2.2,2.2]:
		for z: float in [-4.0,4.0]:
			var base := forest_floor(centre+frame*Vector3(x,0,z))
			feet.append(base)
			floor_y = maxf(floor_y,base.y)
	centre.y = floor_y+0.35
	var timber := Color("#846745")
	for base in feet:
		var h := centre.y+3.3-base.y
		var post := block(Vector3(0.23,h+0.2,0.23),base+Vector3.UP*(h*0.5-0.1),timber)
		post.basis = frame
	var floor_deck := block(Vector3(5.3,0.32,9.6),centre,timber)
	floor_deck.basis = frame
	var roof := block(Vector3(6.0,0.28,10.5),centre+Vector3.UP*3.25,Color("#c26535"))
	roof.basis = frame*Basis(Vector3.BACK,-0.09)
	var bench := block(Vector3(0.9,0.5,7.5),centre+outward+Vector3.UP*0.35,Color("#af9274"))
	bench.basis = frame

# The stands on the official map (Map.STANDS), each a bank of seats about ROW_DEPTH metres deep
# for each row, rising half a metre for each metre back. The Main Grandstand is covered. A stand
# is made shallower where another part of the lap passes close behind it, and leaves a gap where
# its front would come within the barrier's distance of another part of the lap.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const ROW_DEPTH := 0.8
const STAND_ORANGE := Color("#dc782a")
const STAND_NAVY := Color("#21416b")
var seating: Array[Rect2] = []
func build_stands() -> void:
	var atlas := Tribune.new(STAND_ORANGE)
	var open := Terraces.new(self,atlas.mat,STAND_ORANGE)
	var covered := Terraces.new(self,atlas.mat,STAND_NAVY)
	for stand: Array in Map.STANDS:
		var from: float = stand[1]
		var to: float = stand[2]
		var side: float = stand[3]
		var front: float = stand[4]
		for run: Array in stand_runs(from,to,side,front,stand[5]*ROW_DEPTH):
			(covered if stand[6] else open).bank(run,stand[6])
		crowd_spots.append(forest_floor(road(LINE+(from+to)*0.5,side*(front+8.0)))+Vector3.UP*4.0)
	if not open.bays.is_empty(): open.finish("Stands")
	if not covered.bays.is_empty(): covered.finish("MainStand")
	seating.append_array(open.bays)
	seating.append_array(covered.bays)
	taken_ground.append_array(seating)
	for bay in seating:
		for z in range(floori(bay.position.y/SEAT_CELL),floori(bay.end.y/SEAT_CELL)+1):
			for x in range(floori(bay.position.x/SEAT_CELL),floori(bay.end.x/SEAT_CELL)+1):
				if not seat_cells.has(Vector2i(x,z)): seat_cells[Vector2i(x,z)] = []
				seat_cells[Vector2i(x,z)].append(bay)

# Whether a plan point lies on a stand. Each stand's bays are filed by SEAT_CELL square.
const SEAT_CELL := 64.0
var seat_cells := {}
func on_seats(at: Vector2) -> bool:
	for bay: Rect2 in seat_cells.get(Vector2i((at/SEAT_CELL).floor()),[]):
		if bay.has_point(at): return true
	return false

# Cross sections in plan metres about every 12 m from lap distance from to to, front metres out on
# one side and depth metres deep, as runs of neighbouring sections.
func stand_runs(from: float, to: float, side: float, front: float, depth: float) -> Array:
	var runs := []
	var run := []
	var count := maxi(1,ceili((to-from)/12.0))
	for i in count+1:
		var s := LINE+lerpf(from,to,float(i)/count)
		var near := road(s,side*front)
		var reach := depth
		while reach>6.0 and not clear_of_road(road(s,side*(front+reach)),BARRIER+4.0): reach -= 2.0
		if not clear_of_road(near,BARRIER+2.0):
			if run.size()>1: runs.append(run)
			run = []
			continue
		var rear := road(s,side*(front+reach))
		run.append([near.x/plan_scale,near.z/plan_scale,rear.x/plan_scale,rear.z/plan_scale])
	if run.size()>1: runs.append(run)
	return runs

# Race-weekend dressing (dressing.gd): fans standing on the general admission banks, walls with
# boards down the main straight, and tents, low buildings and parked cars on the paddock,
# hospitality and fan zone ground the map shows.
const Dressing := preload("res://src/tracks/dressing.gd")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1952
	# Each bank in pieces of up to 160 m, so that its crowd is heard all along it.
	for area: Array in Map.GENERAL_ADMISSION:
		var s: float = area[0]
		while s<area[1]:
			var to := minf(s+160.0,area[1])
			var slope := dressing.hillside_crowd(LINE+s,LINE+to,area[2],rng,dry,FAN_DEPTH,4,FAN_SHIRTS,6.0,FAN_PACKED)
			if not slope.is_empty(): crowd_ground.append(slope)
			s = to
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	build_venues(dressing,rng)

# The fans fill the banks from just behind the barrier to FAN_DEPTH metres back, most in orange.
const FAN_DEPTH := 36.0
# Groups of simple people on each 8 by 4 m, fewer than elsewhere: twice as many are detailed.
const FAN_PACKED := 1.5
const FAN_SHIRTS := [Color("#e7ded1"),Color("#474f60"),Color("#ef7d22"),Color("#f08a2c"),Color("#e56f1c"),Color("#f39a3d"),
	Color("#ef7d22"),Color("#b94038"),Color("#447c9c"),Color("#f2efe6")]

# Race-weekend buildings on the ground the map gives them (Map.SERVICE), in rows along the pit
# straight every VENUE_GRID metres: team and guest units and trucks in the paddocks, tents and
# food stalls with people among them in the fan zone, and two-storey lounges behind the Pit and
# Main stands. The rows nearest the garages are left to the paddock trackside.gd builds.
const VENUE_GRID := Vector2(13.0,17.0)
const VENUE_WALLS := [Color("#efece3"),Color("#d9dde0"),Color("#2b3340"),Color("#e9e6df"),Color("#c9ced2"),Color("#22405f")]
var venue_count := 0
func build_venues(dressing: Dressing, rng: RandomNumberGenerator) -> void:
	for lap in range(4,290,30):
		var lounge := dressing.frame(LINE+lap,-70.0)
		if service_ground(lounge.origin): build_unit(dressing,lounge,Vector3(11.0,7.0,25.0),VENUE_WALLS[0],STAND_ORANGE)
	var size := Vector2(hill_columns,hill_rows)*grid_spacing
	for row in range(floori(size.y/VENUE_GRID.y)):
		for column in range(floori(size.x/VENUE_GRID.x)):
			var at := hill_origin+(Vector2(column,row)+Vector2(0.5,0.5))*VENUE_GRID
			var here := Vector3(at.x,0,at.y)
			var roll := rng.randf()
			if not service_ground(here) or not clear_of_road(here,44.0) or in_pits(here,26.0): continue
			var place := Transform3D(Basis(Vector3.UP,rng.randf_range(-0.05,0.05)),here)
			if locate(at).y<0.0:
				build_fan_stall(dressing,place,roll,rng)
				continue
			var wall: Color = VENUE_WALLS[rng.randi_range(0,VENUE_WALLS.size()-1)]
			var trim: Color = FAN_SHIRTS[rng.randi_range(2,FAN_SHIRTS.size()-1)]
			if roll<0.42: build_unit(dressing,place,Vector3(8.0,rng.randf_range(5.5,7.5),13.0),wall,trim)
			elif roll<0.72: build_unit(dressing,place,Vector3(2.6,3.9,14.0),trim,wall)
			elif roll<0.86: build_stall(dressing,place,trim)

# A flat-topped unit with a band of windows on each long side and a coloured edge to its roof.
func build_unit(dressing: Dressing, place: Transform3D, size: Vector3, wall: Color, trim: Color) -> void:
	if not settle(dressing,place,Vector2(size.x,size.z)): return
	var base := venue_floor
	dressing.put(base,Vector3(0,size.y*0.5,0),size,wall,true)
	dressing.put(base,Vector3(0,size.y+0.15,0),Vector3(size.x+0.4,0.4,size.z+0.4),trim)
	for face: float in [-1.0,1.0]:
		for height: float in ([0.3,0.72] if size.y>5.0 else [0.6]):
			dressing.put(base,Vector3(face*(size.x*0.5+0.03),size.y*height,0),Vector3(0.06,size.y*0.2,size.z*0.86),Color("#36444f"),false,true)

func build_stall(dressing: Dressing, place: Transform3D, stripe: Color) -> void:
	if settle(dressing,place,Vector2(5.6,7.0)): dressing.build_tent(venue_floor,stripe)

# The fan zone: tents, food trucks, and people standing between them.
func build_fan_stall(dressing: Dressing, place: Transform3D, roll: float, rng: RandomNumberGenerator) -> void:
	var stripe: Color = FAN_SHIRTS[rng.randi_range(2,FAN_SHIRTS.size()-1)]
	if roll<0.5: build_stall(dressing,place,stripe)
	elif roll<0.7: build_unit(dressing,place,Vector3(2.4,2.9,6.5),stripe,FAN_SHIRTS[0])
	for k in range(9):
		var at := forest_floor(place*Vector3(rng.randf_range(3.6,6.0)*(1.0 if k%2==0 else -1.0),0,rng.randf_range(-7.0,7.0)))
		if not clear_of_road(at,40.0) or in_lake(Vector2(at.x,at.z)): continue
		scenery.add(dressing.person,Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)),at),dressing.people,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,FAN_SHIRTS[rng.randi_range(0,FAN_SHIRTS.size()-1)],0.0,-1.0,true)

# Finds level footing for a building of this size (across, along) at a place: venue_floor, at the
# highest of its corners, on a plinth down to the lowest. False where other scenery stands there
# or the ground falls more than VENUE_FALL metres across it.
const VENUE_FALL := 3.2
var venue_floor := Transform3D()
func settle(dressing: Dressing, place: Transform3D, size: Vector2) -> bool:
	if in_lake(Vector2(place.origin.x,place.origin.z)) or not dressing.room_for(place.origin,size*0.5+Vector2(1.0,1.0),place.basis): return false
	var low := INF
	var high := -INF
	for x: float in [-0.5,0.5]:
		for z: float in [-0.5,0.5]:
			var y := forest_floor(place*Vector3(x*size.x,0,z*size.y)).y
			low = minf(low,y)
			high = maxf(high,y)
	if high-low>VENUE_FALL: return false
	venue_floor = Transform3D(place.basis,Vector3(place.origin.x,high,place.origin.z))
	dressing.claim(venue_floor,size*0.5+Vector2(1.0,1.0))
	var depth := high-low+0.5
	dressing.put(venue_floor,Vector3(0,0.06-depth*0.5,0),Vector3(size.x+0.6,depth,size.y+0.6),Color("#a9a79d"),true)
	venue_count += 1
	return true

# The dunes' scrub and marram (dune_cover.gd), over everything the map leaves open.
const DuneCover := preload("res://src/tracks/dune_cover.gd")
var dune_cover: DuneCover
func plant_ground_cover() -> void:
	dune_cover = DuneCover.new(self,1948)
	dune_cover.plant(dune_chance,dune_open)

# How likely scrub and marram are at a plan point, as Vector2(scrub, marram), by the mapped cover.
func dune_chance(at: Vector2) -> Vector2:
	match cover_at(at):
		Map.SCRUB: return Vector2(0.86,0.94)
		Map.WOOD: return Vector2(0.45,0.2)
		Map.SAND: return Vector2(0.035,0.32)
		Map.OPEN: return Vector2(0.4,0.7)
		Map.LAWN: return Vector2(0.05,0.1)
		-1: return Vector2(0.8,0.0)
	return Vector2.ZERO

func dune_open(location: Vector3) -> bool:
	return tree_allowed(location) and not paddock_ground(location)

# The paved paddocks and the lounges' ground: Map.SERVICE apart from the fan zone.
func paddock_ground(location: Vector3) -> bool:
	if not service_ground(location): return false
	var place := locate(Vector2(location.x,location.z))
	return place.y>0.0 or place.x<300.0

# The ground under the scrub is greener than the bare sand, and the paddocks are paved.
func hill_colours(vertices: PackedVector3Array, normals: PackedVector3Array) -> PackedColorArray:
	var colours := PackedColorArray()
	for point in vertices:
		var at := Vector2(point.x,point.z)
		var tint := Color.WHITE
		match cover_at(at):
			Map.SCRUB,-1: tint = Color("#c2c9a1")
			Map.WOOD: tint = Color("#9aaa82")
			Map.LAWN: tint = Color("#d2dfa7")
			Map.OPEN: tint = Color("#e7e0bf")
		# Wind-scoured dune faces expose pale sand on steeper slopes.
		if cover_at(at) in [Map.SAND,Map.OPEN,Map.SCRUB]:
			var face := 1.0-normals[colours.size()].y
			var windward := smoothstep(0.01,0.19,face)
			tint = tint.lerp(Color("#fff0c5"),windward*0.7)
		if paddock_ground(point): tint = Color("#aca7df")
		colours.append(tint)
	return colours

func dry(location: Vector3) -> bool:
	return not in_lake(Vector2(location.x,location.z))

# Whether a ground point lies on the paddock, hospitality or fan zone ground (Map.SERVICE), clear
# of water and woods.
func service_ground(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	var cover := cover_at(at)
	if cover==Map.WATER or cover==Map.WOOD or in_lake(at): return false
	var place := locate(at)
	for zone: Array in Map.SERVICE:
		if signf(place.y)==zone[2] and absf(place.y)>=zone[3] and absf(place.y)<=zone[4] and fposmod(place.x-zone[0],length_m)<=fposmod(zone[1]-zone[0],length_m):
			return true
	return false

# The lap distance and lane (negative on the driver's left) of the nearest point of the lap to a
# plan point. The nearest of every sixth centreline point is kept for each LOCATE_CELL square
# within LOCATE_REACH of the road, then the answer is refined over the centreline nearby.
const LOCATE_CELL := 20.0
const LOCATE_REACH := 200.0
var locator := PackedInt32Array()
var locator_origin := Vector2.ZERO
var locator_columns := 0
var locator_rows := 0
func locate(at: Vector2) -> Vector2:
	if locator.is_empty(): build_locator()
	var cell := Vector2i(((at-locator_origin)/LOCATE_CELL).floor())
	if cell.x<0 or cell.y<0 or cell.x>=locator_columns or cell.y>=locator_rows: return Vector2(0.0,INF)
	var guess := locator[cell.y*locator_columns+cell.x]
	if guess<0: return Vector2(0.0,INF)
	var points := centres.size()-1
	var best := guess
	var nearest := INF
	for k in range(guess-14,guess+15):
		var i := posmod(k,points)
		var d := at.distance_squared_to(Vector2(centres[i].x,centres[i].z))
		if d<nearest:
			nearest = d
			best = i
	var lane := (at-Vector2(centres[best].x,centres[best].z)).dot(Vector2(cos(headings[best]),sin(headings[best])))
	return Vector2(fposmod(best*STEP-LINE,length_m),lane)

func build_locator() -> void:
	locator_origin = hill_origin-Vector2.ONE*LOCATE_CELL
	locator_columns = ceili(hill_columns*grid_spacing/LOCATE_CELL)+3
	locator_rows = ceili(hill_rows*grid_spacing/LOCATE_CELL)+3
	locator.resize(locator_columns*locator_rows)
	locator.fill(-1)
	var nearest := PackedFloat32Array()
	nearest.resize(locator.size())
	nearest.fill(INF)
	var radius := ceili(LOCATE_REACH/LOCATE_CELL)
	for i in range(0,centres.size()-1,6):
		var p := Vector2(centres[i].x,centres[i].z)
		var cell := Vector2i(((p-locator_origin)/LOCATE_CELL).floor())
		for z in range(maxi(0,cell.y-radius),mini(locator_rows,cell.y+radius+1)):
			for x in range(maxi(0,cell.x-radius),mini(locator_columns,cell.x+radius+1)):
				var k := z*locator_columns+x
				var d := p.distance_squared_to(locator_origin+(Vector2(x,z)+Vector2(0.5,0.5))*LOCATE_CELL)
				if d<nearest[k]:
					nearest[k] = d
					locator[k] = i

# No tree on a general admission bank, in a lake or on a stand.
func tree_allowed(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	return not in_lake(at) and not on_seats(at) and not Dressing.in_crowd(crowd_ground,at)

# How likely a tree and a bush are at a ground point (woodland.gd), by the mapped land cover: low
# trees and tall bushes scattered over the scrub, woods only where they are mapped, a few bushes
# in the open dune grass and on the sand. The scrub itself is dune_cover.gd's.
func mapped_tree_chance(at: Vector2) -> Vector2:
	match cover_at(at):
		Map.WATER: return Vector2.ZERO
		Map.WOOD: return Vector2(0.55,0.15)
		Map.SCRUB: return Vector2(0.012,0.1)
		Map.HOUSES: return Vector2(0.03,0.03)
		Map.SAND: return Vector2(0.0,0.02)
		Map.LAWN: return Vector2(0.004,0.01)
		-1: return Vector2(0.01,0.05)
	return Vector2(0.006,0.06)

# Zandvoort's apartment blocks and houses, where OpenStreetMap maps houses (Map.HOUSES), kept
# TOWN_GAP metres back from the road so the dunes stay open in front of them.
const TOWN_GAP := 90.0
func build_town() -> void:
	var town := Town.new(self,1949)
	town.wall_colours = [Color("#efe9dc"),Color("#e2d6c2"),Color("#d9cdb8"),Color("#f4f0e6"),Color("#c9a98a"),Color("#b9806a")]
	town.pitched_share = 0.35
	town.roof_colour = Color("#6d4a3e")
	town.empty_share = 0.25
	town.floors = Vector2i(3,6)
	town.tall_share = 0.12
	town.tall_floors = Vector2i(9,13)
	town.build()

func town_allowed(location: Vector3) -> bool:
	return cover_at(Vector2(location.x,location.z))==Map.HOUSES and clear_of_road(location,TOWN_GAP)

# Timber sand fences and clumps of marram trace short sections of the dunes outside Hunserug,
# Bocht 10 and Bocht 13, where no fans stand.
func build_dune_paths() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1949
	var grass := SurfaceTool.new()
	grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in range(8):
		var angle := blade*TAU/8
		var out := Vector3(cos(angle),0,sin(angle))
		var across_blade := Vector3(-out.z,0,out.x)*0.12
		var root := out*rng.randf_range(0.08,0.3)
		for vertex: Vector3 in [root-across_blade,root+across_blade,root+out*0.38+Vector3.UP*rng.randf_range(0.75,1.2)]:
			grass.set_normal(Vector3.UP)
			grass.add_vertex(vertex)
	var tuft := grass.commit()
	var paint := material(Color.WHITE)
	for index: int in [3,8,10]:
		var side := outside_of(bends[index])
		var previous := Vector3.ZERO
		for k in range(22):
			var s := bends[index].x-48.0+k*3.2
			var lane := side*(33.0+2.0*sin(k*0.15))
			var foot := verge_floor(s,lane)
			if not clear_of_road(foot,27.0) or in_pits(foot,7.0) or in_lake(Vector2(foot.x,foot.z)):
				previous = Vector3.ZERO
				continue
			var post := Vector3(0.16,1.35,0.17)
			scenery.add_box(post,Transform3D(Basis.IDENTITY,foot+Vector3.UP*0.60),paint,
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON,true,Color("#887357"))
			if previous!=Vector3.ZERO:
				var basis := Basis.looking_at(foot-previous)
				for height: float in [0.45,0.95]:
					var pose := Transform3D(basis,(foot+previous)*0.5+Vector3.UP*height)
					scenery.add_box(Vector3(0.1,0.12,foot.distance_to(previous)),pose,paint,
						GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color("#a48b68"))
			previous = foot
			for clump in range(6):
				var station := s+rng.randf_range(-2.0,2.0)
				var base := verge_floor(station,lane+side*rng.randf_range(1.0,5.0))
				if not clear_of_road(base,24.0) or in_pits(base,4.0): continue
				var scale_factor := rng.randf_range(0.7,1.6)
				var pose := Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale_factor),base)
				scenery.add(tuft,pose,paint,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
					Color("#a7a062").lerp(Color("#cfbb83"),rng.randf()),0.0,175.0,true)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The North Sea beyond the dunes to the west, the town to the south, dunes elsewhere.
	return [[200,340,"sea",0,0],[340,200,"hills",0.8,0.8],[150,205,"city",1.2,0.7]]
