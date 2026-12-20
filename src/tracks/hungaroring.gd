extends "res://src/tracks/mapped_city.gd"

# Hungaroring, Mogyoród near Budapest: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/hu-1986.geojson
# The trace runs clockwise. Its first point is moved onto the start line, which lies 40 m beyond
# the timing line (the race is 40 m short of 70 laps), located from Formula 1 timing position data.
const LAP_METRES := 4381.0
const POINTS := [
	Vector2(0,0), Vector2(0,-234.2), Vector2(0.94,-489.85), Vector2(0.38,-564.78),
	Vector2(4.04,-574.48), Vector2(9.05,-582.48), Vector2(17.45,-587.99), Vector2(26.01,-589.72),
	Vector2(33.7,-588.44), Vector2(41.28,-584.79), Vector2(49.49,-577.13), Vector2(59.7,-564.27),
	Vector2(87.27,-527.74), Vector2(102.21,-500.52), Vector2(113.07,-473.43), Vector2(122.24,-443.27),
	Vector2(126.2,-418.07), Vector2(127.59,-397.72), Vector2(127.89,-189.87), Vector2(130.43,-176.66),
	Vector2(135.52,-165.95), Vector2(142.7,-156.9), Vector2(151.05,-151.57), Vector2(160.27,-145.86),
	Vector2(170.09,-143.5), Vector2(179.99,-142.84), Vector2(188.05,-143.59), Vector2(197.93,-146.35),
	Vector2(209.04,-153.45), Vector2(214.51,-158.36), Vector2(220.16,-167.35), Vector2(226,-175.91),
	Vector2(259,-261.67), Vector2(267.47,-274.61), Vector2(275.97,-282.51), Vector2(285.4,-286.55),
	Vector2(297.43,-291.6), Vector2(309.24,-295.32), Vector2(421.75,-318.84), Vector2(623.51,-362.26),
	Vector2(656.72,-367.64), Vector2(688.73,-368.63), Vector2(725.38,-367.18), Vector2(734.51,-368.2),
	Vector2(742.93,-370.28), Vector2(750.41,-375.17), Vector2(756.61,-383.45), Vector2(853.84,-513.86),
	Vector2(862.68,-522.03), Vector2(872.53,-528.22), Vector2(883.55,-532.94), Vector2(895.2,-535.97),
	Vector2(907.67,-534.57), Vector2(920.48,-531.13), Vector2(931.82,-525.97), Vector2(940.38,-518.58),
	Vector2(948.61,-507.5), Vector2(954.34,-495.1), Vector2(959,-478.31), Vector2(961.23,-456.9),
	Vector2(962.28,-441.27), Vector2(963.03,-422.61), Vector2(963.12,-402.29), Vector2(959.2,-373.61),
	Vector2(939.89,-249.49), Vector2(935.39,-240.85), Vector2(930.83,-235.5), Vector2(924.8,-231.29),
	Vector2(917.17,-230.89), Vector2(907.43,-232.25), Vector2(899.31,-233.18), Vector2(893.87,-231.64),
	Vector2(886.74,-225.41), Vector2(879.91,-217.21), Vector2(807.59,-120.16), Vector2(799.46,-105.18),
	Vector2(797.53,-97.42), Vector2(796.12,-90.08), Vector2(796.09,-81.53), Vector2(799.07,-73.66),
	Vector2(806.01,-59.91), Vector2(838.61,-3.63), Vector2(842.82,10.07), Vector2(843.51,20.25),
	Vector2(843.41,29.42), Vector2(839.45,40.52), Vector2(833.83,47.76), Vector2(827.32,56.37),
	Vector2(818.26,63.56), Vector2(807.02,69.61), Vector2(708.87,127.12), Vector2(692.91,139.21),
	Vector2(683.91,148.08), Vector2(675.91,158.93), Vector2(669.06,170.69), Vector2(629.41,282.6),
	Vector2(621.43,296.88), Vector2(614,304.5), Vector2(606.53,311.01), Vector2(597.5,316.45),
	Vector2(587.83,321.26), Vector2(577.67,323.67), Vector2(565.93,323.89), Vector2(403.31,314.69),
	Vector2(256,308.67), Vector2(206.83,305.75), Vector2(198.19,302.37), Vector2(192.65,297.18),
	Vector2(189.09,290.91), Vector2(188.1,283.75), Vector2(188.67,275.35), Vector2(206.17,177.57),
	Vector2(207.74,162.73), Vector2(208.59,97.99), Vector2(206.75,88.15), Vector2(204.12,78.94),
	Vector2(198.67,69.57), Vector2(192.1,62.91), Vector2(179.84,56.75), Vector2(168.64,56.06),
	Vector2(158.27,57.49), Vector2(150.22,59.86), Vector2(141.43,65.78), Vector2(134.04,73.28),
	Vector2(129.04,82.9), Vector2(126.45,92.33), Vector2(125.55,219.44), Vector2(123.82,244.09),
	Vector2(120.07,253.86), Vector2(112.7,264.79), Vector2(102.33,275.32), Vector2(90.86,282.7),
	Vector2(79.05,286.42), Vector2(67.12,289.09), Vector2(54.5,288.39), Vector2(38.95,283.11),
	Vector2(25.61,275.6), Vector2(14.3,264.76), Vector2(5.74,250.58), Vector2(1.13,235.47)
]
# Lap distance and altitude in metres, from the start line: EU-DEM v1.1 (Copernicus, 25 m) through
# OpenTopoData, sampled every 20 m along the mapped trace, smoothed over about 60 m and kept every
# 40 m. The line sits high on the side of the valley; the road falls about 39 m to the bottom of the
# valley between Turns 3 and 4 and climbs back.
const PROFILE := [
	Vector2(0,243.0), Vector2(40,243.3), Vector2(80,244.0), Vector2(120,244.5), Vector2(160,244.4), Vector2(200,242.4),
	Vector2(240,239.8), Vector2(280,237.2), Vector2(320,235.2), Vector2(360,234.4), Vector2(400,234.1), Vector2(441,234.4),
	Vector2(481,234.5), Vector2(521,233.2), Vector2(561,230.9), Vector2(601,227.8), Vector2(641,227.1), Vector2(681,227.3),
	Vector2(721,227.3), Vector2(761,226.7), Vector2(801,226.3), Vector2(841,226.4), Vector2(881,226.7), Vector2(921,226.3),
	Vector2(961,225.6), Vector2(1001,225.4), Vector2(1041,225.0), Vector2(1081,223.2), Vector2(1121,219.6), Vector2(1161,216.8),
	Vector2(1201,215.2), Vector2(1241,214.2), Vector2(1281,213.5), Vector2(1322,211.3), Vector2(1362,208.3), Vector2(1402,206.9),
	Vector2(1442,206.4), Vector2(1482,205.7), Vector2(1522,205.5), Vector2(1562,205.9), Vector2(1602,207.2), Vector2(1642,209.6),
	Vector2(1682,212.7), Vector2(1722,215.4), Vector2(1762,216.8), Vector2(1802,216.6), Vector2(1842,215.6), Vector2(1882,214.9),
	Vector2(1922,214.6), Vector2(1962,214.6), Vector2(2002,215.5), Vector2(2042,218.0), Vector2(2082,220.6), Vector2(2122,222.8),
	Vector2(2162,224.8), Vector2(2203,226.5), Vector2(2243,228.2), Vector2(2283,230.0), Vector2(2323,231.5), Vector2(2363,230.5),
	Vector2(2403,228.0), Vector2(2443,227.4), Vector2(2483,227.1), Vector2(2523,227.1), Vector2(2563,227.9), Vector2(2603,229.9),
	Vector2(2643,231.7), Vector2(2683,232.6), Vector2(2723,231.9), Vector2(2763,230.8), Vector2(2803,230.7), Vector2(2843,231.2),
	Vector2(2883,232.1), Vector2(2923,233.3), Vector2(2963,234.6), Vector2(3003,235.5), Vector2(3043,236.5), Vector2(3084,236.9),
	Vector2(3124,236.4), Vector2(3164,236.1), Vector2(3204,235.9), Vector2(3244,235.7), Vector2(3284,235.2), Vector2(3324,235.0),
	Vector2(3364,234.7), Vector2(3404,234.2), Vector2(3444,233.9), Vector2(3484,233.5), Vector2(3524,231.8), Vector2(3564,230.0),
	Vector2(3604,228.7), Vector2(3644,227.4), Vector2(3684,226.7), Vector2(3724,226.3), Vector2(3764,227.3), Vector2(3804,230.0),
	Vector2(3844,231.1), Vector2(3884,231.3), Vector2(3924,232.3), Vector2(3965,233.4), Vector2(4005,235.6), Vector2(4045,239.1),
	Vector2(4085,241.9), Vector2(4125,243.3), Vector2(4165,242.6), Vector2(4205,240.8), Vector2(4245,239.9), Vector2(4285,240.5),
	Vector2(4325,241.9), Vector2(4365,242.8), Vector2(4381,243.0)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data. The timing data also marks two kinks, 1A after
# Turn 1 and 12A after Turn 12, which are left as part of the straights here.
const BENDS := [
	[3,11,"TURN 1"], [18,31,"TURN 2"], [32,37,"TURN 3"], [42,46,"TURN 4"],
	[47,58,"TURN 5"], [64,68,"TURN 6"], [70,73,"TURN 7"], [74,80,"TURN 8"],
	[81,88,"TURN 9"], [90,94,"TURN 10"], [95,102,"TURN 11"], [105,110,"TURN 12"],
	[113,125,"TURN 13"], [126,139,"TURN 14"]
]
const BRAKING := [0, 1, 2, 5, 11, 12]
const Map := preload("res://src/tracks/hungaroring_map.gd")
# Wall colours of the mapped buildings: Hungarian warm plaster/ochre, concrete pit/paddock
# complex, dark glass hospitality/VIP, and Hungarian red grandstand/accent structures.
const FACADES := [Color("#ebe3d0"),Color("#cfd2d4"),Color("#4a5866"),Color("#b04238")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.779,-0.627)
	land_tint = Color("#676a41")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 28.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends after Turn 3, Sector 2 ends after Turn 11.
	sector_splits = Vector2(bends[2].y+50.0-LINE,bends[10].y+50.0-LINE)/length_m
	# The pit lane leaves the road inside Turn 14 and rejoins before Turn 1, on the right of the
	# start straight, as OpenStreetMap shows it.
	pit_from = -480.0
	pit_to = 320.0
	pit_box_from = -150.0
	# The profile's mean height, about 228 m, thins the air.
	apply_profile(PROFILE,LAP_METRES)
	# Localized corner camber: subtle positive camber at Turn 1, Turn 4 (Mansell), Turn 11, Turn 13
	# and Turn 14, plus the downhill off-camber drop through Turn 2.
	apply_banking([
		[bends[0].x,bends[0].y,2.5],
		[bends[1].x,bends[1].y,-2.5],
		[bends[3].x,bends[3].y,3.0],
		# A shallow crossfall reversal through the linked middle sector.
		[bends[7].x+8,bends[7].y-9,1.65],
		[bends[8].x+8,bends[8].y-9,1.95],
		[bends[9].x+5,bends[9].y-8,1.2],
		[bends[10].x,bends[10].y,3.5],
		[bends[12].x,bends[12].y,3.0],
		[bends[13].x,bends[13].y,3.0]
	],40.0)
	# The sprint ends after Turn 3, where the first timing sector ends.
	sprint_finish = bends[2].y+50

func _init() -> void:
	# The circuit lies in a natural Mogyoród amphitheatre valley: rolling ground driven by the
	# regional EU-DEM 25 m heightfield beyond the road embankments.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 48.0
	# Round out the transition from the graded verge to the surveyed slopes.
	upland_rise = 5.0
	upland_reach = Vector2(86.0,135.0)
	upland_seed = 1986
	# Dry Hungarian summer grass and red-and-white kerbs.
	grass_color = Color("#929054")
	verge_color = Color("#878e51")
	curb_light = Color("#f0ece2")
	curb_dark = Color("#c4332b")
	# The circuit's two footbridges are mapped (build_landmarks()).
	shared_footbridges = false

# Keep the valley bottom green and let the exposed higher ground dry out.
# The paddock and the spectator plaza are on opposite sides of the straight.
func hill_colours(vertices: PackedVector3Array, normals: PackedVector3Array) -> PackedColorArray:
	var result := PackedColorArray()
	for i in vertices.size():
		var point := flat(vertices[i])/plan_scale
		var dry := smoothstep(-32,3,vertices[i].y+5*sin(point.y*0.038+point.x*0.021))
		var tint := Color("#a5be91").lerp(Color("#fff0d6"),dry)
		tint = tint.lerp(Color("#dfac88"),smoothstep(0.015,0.075,1.0-normals[i].y))
		if Rect2(26,-267,52,316).has_point(point) or Rect2(-96,-230,57,267).has_point(point):
			tint = Color("#9299b3")
		result.append(tint)
	return result

# Run-off outside the heavy braking zones and fast sweeping bends.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 1, 3, 4, 10, 11, 12, 13]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# Real-life Hungaroring has extensive paved tarmac run-off at Turn 1, Turn 2, Turn 4, Turn 12 and
# Turn 14, paired with gravel traps at Turn 5, Turn 11 and Turn 13.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0, 1, 3, 11, 13]:
		if at>=bends[i].x-14 and at<=bends[i].y+12: return true
	return false

# The first five footprints are the pit building, whose sections step down the slope towards Turn 1.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	if number>5:
		super.add_building(surfaces,outline,height,underside,colour,number)
		return
	# Recessed glazing behind projecting terrace edges and a light roof.
	# Work in the mapped facade batch, including the taller control end.
	var roof := 19.5 if number==5 else 16.0
	super.add_building(surfaces,outline,roof,0.0,Color("#354859"),number)
	# Graduated sunshades above the garages and the upper hospitality decks.
	var roof_high := -INF
	for level: Vector2 in [Vector2(5.5,2.6),Vector2(9.0,2.0),Vector2(12.5,1.4),Vector2(roof,2.8)]:
		var terrace := outline.duplicate()
		for i in terrace.size():
			if terrace[i].x<30: terrace[i].x -= level.y
		add_canopy(surfaces,terrace,level.x,0.48,Color("#d5d9db"))
		if level.x==roof:
			for p in terrace:
				roof_high = maxf(roof_high,forest_floor(Vector3(p.x,0,p.y)).y)
	# Group the photovoltaic modules into long banks on the roof slab.
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	if bounds.size.y<12 or bounds.size.x<6: return
	var key := Vector2i(floori(outline[0].x/BUILDING_CELL),floori(outline[0].y/BUILDING_CELL))
	var surface: SurfaceTool = surfaces[key]
	for bank in 2:
		var x := bounds.position.x+0.6+3.0*bank
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			surface.set_normal(Vector3.UP)
			surface.set_color(Color("#314258"))
			surface.set_uv(Vector2(0,-10))
			surface.add_vertex(Vector3(x+uv.x*2.6,roof_high+roof+0.54,lerpf(bounds.position.y+2,bounds.end.y-2,uv.y)))

# Lap distances where the seats on the left look over the road: Pit Exit and T1, the Chicane stands,
# Fan, and Apex to Grid. No tree stands near the road there.
const SEAT_VIEWS := [[280.0,570.0],[2160.0,2360.0],[3235.0,3350.0],[4050.0,4382.0]]
func tree_excluded(s: float,side: float) -> bool:
	if side<0.0:
		for view: Array in SEAT_VIEWS:
			if s-LINE>=view[0] and s-LINE<=view[1]: return true
	return s<LINE+260 or s>length_m-300 or in_landmark_zone(s,side)

# trackside.gd puts fans at the braking corners. Here the ticket map has none outside the stands and
# the general admission hillside: woods, farmland and the infield lie beside those corners.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

func build_scenery() -> void:
	build_start_bridge("H U N G A R O R I N G")
	build_corner_boards(BENDS,BRAKING)
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	build_pit_garages(Color("#444c54"))
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	var main := preload("res://src/tracks/covered_tribune.gd").new(STAND_RED)
	# Raised sightline and a deep cantilever above the new single seating rake.
	main.build(self,"Hungaroring",25.0,295.0,-20.5,28.5,0.0,Color("#303a42"),3.0,0.0,3.4)
	build_stands(main.mat)
	build_landmarks()
	build_fields()
	build_village()
	build_dressing()
	# Follow the mapped thickets beside the blind climb and the short
	# direction changes, breaking the canopy at fields and stands.
	for j in [3,5,7,9,10]:
		for side: float in [-1,1]:
			var s := bends[j].x-94.0
			while s<bends[j].y+12.0:
				var lane := side*(29.0+4.6*cos(s*0.057))
				var p := verge_floor(s,lane)
				if tree_allowed(p) and forest_at(flat(p)) in ["f","t","s"]:
					planted_rows.append(["broadleaf",s,lane,1,11,12.5+2.7*sin(s*0.22)])
				s += 11.0
	# Oak and acacia woods, where mapped_tree_chance() has them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1986
	tree_mix = {"broadleaf":0.94,"conifer":0.06}
	build_forest(rng,520)

# The open stands on their mapped outlines (Map.STANDS), in one draw surface. Each long stand is cut
# into bays of up to 14 m so that it follows the slope. The outlines keep trees and other scenery off.
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const BAY := 14.0
func build_stands(atlas: Material) -> void:
	var open := Terraces.new(self,atlas,STAND_RED)
	for stand: Array in Map.STANDS:
		var points: Array = stand[1]
		var sections := []
		for i in range(0,points.size()-4,4):
			var length := Vector2(points[i],points[i+1]).distance_to(Vector2(points[i+4],points[i+5]))
			var count := maxi(1,ceili(length/BAY))
			for k in range(0 if i==0 else 1,count+1):
				var section := []
				for axis in 4: section.append(lerpf(points[i+axis],points[i+4+axis],float(k)/count))
				sections.append(section)
		open.bank(sections)
		var front := PackedVector2Array()
		var rear := PackedVector2Array()
		for section: Array in sections:
			front.append(Vector2(section[0],section[1])*plan_scale)
			rear.append(Vector2(section[2],section[3])*plan_scale)
		rear.reverse()
		var outline := front+rear
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for point in outline: bounds = bounds.expand(point)
		building_outlines.append(outline)
		building_rects.append(bounds)
		var middle := front[floori(front.size()*0.5)]
		crowd_spots.append(forest_floor(Vector3(middle.x,0,middle.y))+Vector3.UP*4.0)
	open.finish("Stands")
	taken_ground.append_array(open.bays)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var white := Color("#f0ece2")
	# The footbridges OpenStreetMap maps: over the start straight at the end of the main stand, and over
	# the run from Turn 1 to Turn 2.
	for site: Array in [
		[LINE+236.0,Color("#3e4d59"),STAND_RED],
		[LINE+928.0,Color("#3e4d59"),STAND_GREEN]
	]:
		var bs: float = site[0]
		var span_c: Color = site[1]
		var stripe_c: Color = site[2]
		var mid := road(bs)
		var right := across(bs)
		var along := direction(bs)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var deck_y := mid.y+6.8
		var half_span := BARRIER+2.5
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c9c6be"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.45,0.08),Transform3D(basis,Vector3(mid.x,deck_y+0.35,mid.z)+along*face),paint,flat_sh,false,stripe_c)
			scenery.add_box(Vector3(span_len-2.0,0.35,0.08),Transform3D(basis,Vector3(mid.x,deck_y-0.25,mid.z)+along*face),paint,flat_sh,false,white)

# Sunflower fields and vineyards on the valley sides, away from the corners: a field is a sheet of
# yellow rows between strips of green leaves laid over the ground, and a vineyard rows of low
# vines. Woods keep off both. Each is [share of the lap, side, metres from the centreline]; the last
# is the mapped farmland outside Turn 5.
const FIELDS := [[0.18,-1.0,175.0],[0.4,-1.0,170.0],[0.4717,-1.0,153.0]]
const FIELD_SIZE := Vector2(130.0,80.0)
var field_spots: Array[Transform3D] = []
func build_fields() -> void:
	var rows := SurfaceTool.new()
	rows.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(FIELDS.size()):
		var spec: Array = FIELDS[k]
		var s: float = length_m*float(spec[0])
		var side: float = spec[1]
		var lane: float = spec[2]
		var centre := road(s,side*lane)
		# Further out where the field would come too near another part of the road.
		for push: float in [0.0,40.0,80.0,120.0]:
			centre = road(s,side*(lane+push))
			if clear_of_road(centre,FIELD_SIZE.length()*0.5+15.0):
				lane += push
				break
		if not clear_of_road(centre,FIELD_SIZE.length()*0.5+15.0): continue
		var vineyard := k%2==1
		# Align the crop strips with the heightfield triangles. A rotated
		# sheet cut straight across the steeper banks and floated at the ends.
		var ahead := direction(s) if vineyard else Vector3.BACK
		if not vineyard:
			var grid := ((flat(centre)-hill_origin)/grid_spacing).round()
			centre = hill_vertex(int(grid.x),int(grid.y))
		var along := Vector3(ahead.x,0,ahead.z).normalized()
		var across_field := Vector3(-along.z,0,along.x)
		field_spots.append(Transform3D(Basis(across_field,Vector3.UP,along),centre))
		if vineyard:
			# A vineyard: rows of low vines across the slope.
			for row in range(14):
				planted_rows.append(["bush",s-60.0+row*0.4,side*(lane-36.0+row*5.4),40,3.0,1.2])
			continue
		var strips := 12
		for strip in range(strips):
			var a := -36.0+strip*6.0
			var surface := rows if strip%2==0 else leaves
			for step in 20:
				var b := -60.0+step*6.0
				var corners: Array[Vector3] = []
				for p: Vector2 in [Vector2(a,b),Vector2(a+6,b),Vector2(a,b+6),Vector2(a+6,b+6)]:
					corners.append(forest_floor(centre+Vector3(p.x,0,p.y))+Vector3.UP*0.1)
				add_quad(surface,corners[0],corners[1],corners[2],corners[3])
	for part: Array in [[rows,Color("#ae9140"),"SunflowerRows"],[leaves,Color("#79803c"),"SunflowerLeaves"]]:
		var surface: SurfaceTool = part[0]
		surface.set_material(material(part[1]))
		var item := MeshInstance3D.new()
		item.name = part[2]
		item.mesh = surface.commit()
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)

# Race-weekend dressing (dressing.gd): fans on the general admission hillside of the ticket map
# (Map.GENERAL_ADMISSION) and walls with boards down the main straight. The fans stand from the near
# edge of that ground to ADMISSION_REACH metres from the centreline, one row to each 4 m, in pieces of
# up to 160 m so that each piece's crowd is heard.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#b8463c")
const STAND_GREEN := Color("#3c7a4a")
const ADMISSION_LAPS := Vector2(2405.0,3445.0)
const ADMISSION_REACH := 110.0
var admission := PackedVector2Array()
# Campsites and car parks from OpenStreetMap (hungaroring_camps.gd), filled by dressing.gd
# camps_and_parks().
const Camps := preload("res://src/tracks/hungaroring_camps.gd")
func build_dressing() -> void:
	for i in range(0,Map.GENERAL_ADMISSION.size(),2):
		admission.append(Vector2(Map.GENERAL_ADMISSION[i],Map.GENERAL_ADMISSION[i+1])*plan_scale)
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1988
	var s := ADMISSION_LAPS.x
	while s<ADMISSION_LAPS.y:
		var to := minf(s+160.0,ADMISSION_LAPS.y)
		dressing.hillside_crowd(LINE+s,LINE+to,-1.0,rng,fans_allowed,ADMISSION_REACH-BARRIER,1)
		s = to
	build_fan_amenities(dressing,rng)
	dressing.camps_and_parks(Camps,rng)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])

# Race-weekend screens and food, placed by eye: neither OpenStreetMap nor the ticket map shows them.
# A big screen stands in the infield across from the Chicane stands, the hillside and the Fan stand,
# at each of SCREENS (lap distances from the line), at the nearest of SCREEN_LANES metres right of the
# centreline that is clear of the road and the woods, facing the spectators. A food tent between two
# kiosks stands every KIOSK_STEP metres behind the hillside crowd, at the nearest of KIOSK_LANES that
# has room, and two rows of kiosks fill the plaza behind the main stand (PLAZA, in plan metres).
# Trees keep AMENITY_CLEAR metres from each (tree_allowed()).
const SCREENS := [2260.0,2700.0,3060.0,3290.0]
const SCREEN_LANES := [34.0,42.0,50.0,60.0,72.0]
const KIOSK_STEP := 70.0
const KIOSK_LANES := [-118.0,-126.0,-136.0,-148.0]
const PLAZA := Rect2(-92,-215,44,240)
const AMENITY_CLEAR := 10.0
const CANOPIES := [Color("#c8423a"),Color("#f2c230"),Color("#2f5f8a"),Color("#3f7d52"),Color("#e07b39"),Color("#f2efe6")]
var amenity_spots := PackedVector2Array()
var screen_count := 0
var kiosk_count := 0
func build_fan_amenities(dressing: Dressing, rng: RandomNumberGenerator) -> void:
	for at_s: float in SCREENS:
		var s := LINE+at_s
		var right := (road(s,1.0)-road(s,0.0)).normalized()
		for lane: float in SCREEN_LANES:
			var foot := forest_floor(road(s,lane))
			var spot := Vector2(foot.x,foot.z)
			if not clear_of_road(foot,lane-6.0) or forest_at(spot)=="f" or in_building(spot,8.0): continue
			# The screen's face is on its -X side: turn +X away from the spectators on the left.
			var place := Transform3D(Basis(Vector3.UP,atan2(-right.z,right.x)),foot)
			if not dressing.room_for(foot,Vector2(2.0,8.0),place.basis): continue
			dressing.claim(place,Vector2(2.0,8.0))
			fan_screen(dressing,place)
			amenity_spots.append(spot)
			screen_count += 1
			break
	var s := LINE+ADMISSION_LAPS.x+30.0
	while s<LINE+ADMISSION_LAPS.y-30.0:
		var along := direction(s)
		for lane: float in KIOSK_LANES:
			var foot := forest_floor(road(s,lane))
			var at := Vector2(foot.x,foot.z)
			var place := Transform3D(Basis(Vector3.UP,atan2(-along.x,-along.z)),foot)
			if not on_admission(at) or forest_at(at)=="f" or not dressing.room_for(foot,Vector2(3.5,10.5),place.basis): continue
			dressing.claim(place,Vector2(3.5,10.5))
			dressing.build_tent(place,CANOPIES[rng.randi_range(0,CANOPIES.size()-1)])
			for z: float in [-7.4,7.4]:
				kiosk(dressing,place,Vector3(0,0,z),CANOPIES[rng.randi_range(0,CANOPIES.size()-1)])
			amenity_spots.append(at)
			break
		s += KIOSK_STEP
	var straight := direction(LINE)
	var plaza_basis := Basis(Vector3.UP,atan2(-straight.x,-straight.z))
	var z := PLAZA.position.y+6.0
	while z<PLAZA.end.y-6.0:
		for x: float in [PLAZA.position.x+8.0,PLAZA.end.x-8.0]:
			var foot := forest_floor(Vector3(x,0,z)*plan_scale)
			if in_building(Vector2(foot.x,foot.z),3.0) or not dressing.room_for(foot,Vector2(2.0,2.0),plaza_basis): continue
			kiosk(dressing,Transform3D(plaza_basis,foot),Vector3.ZERO,CANOPIES[rng.randi_range(0,CANOPIES.size()-1)])
			amenity_spots.append(Vector2(foot.x,foot.z))
		z += 9.0

# A pop-up food kiosk under a coloured canopy, at a point in place's frame (as Mexico City's).
func kiosk(dressing: Dressing, place: Transform3D, at: Vector3, canopy: Color) -> void:
	var spot := Transform3D(place.basis,forest_floor(place*at))
	dressing.put(spot,Vector3(0,1.1,0),Vector3(3.0,2.2,3.0),Color("#efece3"),true,true)
	dressing.put(spot,Vector3(0,2.45,0),Vector3(3.5,0.3,3.5),canopy,false,true)
	dressing.claim(spot,Vector2(1.8,1.8))
	kiosk_count += 1

# A big video screen on two legs, its face on the -X side, lit at night (as Mexico City's).
func fan_screen(dressing: Dressing, place: Transform3D) -> void:
	for z: float in [-4.5,4.5]:
		dressing.put(place,Vector3(0,3.0,z),Vector3(0.6,6.0,0.6),Color("#4b5259"),true,true)
	dressing.put(place,Vector3(0,8.4,0),Vector3(0.8,8.4,14.0),Color("#2b3036"),false,true)
	dressing.put(place,Vector3(-0.42,4.75,0),Vector3(0.05,0.8,12.6),STAND_RED,false,true)
	scenery.add_box(Vector3(0.2,7.0,12.6),place*Transform3D(Basis.IDENTITY,Vector3(-0.45,8.6,0)),
		night_material(Color("#1d3550"),Color("#3d79b0")),GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color.WHITE,true,dressing.cell)

func near_amenity(at: Vector2) -> bool:
	for spot in amenity_spots:
		if spot.distance_squared_to(at)<AMENITY_CLEAR*AMENITY_CLEAR: return true
	return false

func on_admission(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at,admission)

func fans_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return on_admission(at) and forest_at(at)!="f" and not in_building(at,4.0)

# Whether a tree may stand at this ground point: off mapped buildings and stands, off the fields and
# vineyards, and off the general admission hillside except in its one mapped wood.
func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	# Open grass between the straight and Turn 2, and the plaza behind the main stand.
	if Rect2(38,-470,59,325).has_point(at/plan_scale): return false
	if Rect2(-100,-235,60,280).has_point(at/plan_scale): return false
	if in_building(at,4.0) or on_field(location) or near_amenity(at): return false
	return not on_admission(at) or forest_at(at)=="f"

func on_field(location: Vector3) -> bool:
	for spot: Transform3D in field_spots:
		var local := spot.affine_inverse()*location
		if absf(local.x)<FIELD_SIZE.y*0.5+6.0 and absf(local.z)<FIELD_SIZE.x*0.5+6.0: return true
	return false

# The woods: hungaroring_forest.gd's squares of mapped wood (f), scrub (s) and tree rows (t), each row
# of squares written out in full once.
const Forest := preload("res://src/tracks/hungaroring_forest.gd")
var forest := PackedStringArray()
func forest_at(at: Vector2) -> String:
	if forest.is_empty(): read_forest()
	var cell := ((at-Forest.ORIGIN)/Forest.CELL).floor()
	if cell.x<0 or cell.y<0 or cell.y>=forest.size() or cell.x>=forest[int(cell.y)].length(): return "."
	return forest[int(cell.y)][int(cell.x)]

func read_forest() -> void:
	for row: String in Forest.ROWS:
		var line := ""
		var count := 0
		for c in row:
			if c>="0" and c<="9":
				count = count*10+int(c)
				continue
			line += c.repeat(count)
			count = 0
		forest.append(line)

# How likely a tree and a bush are at a ground point (woodland.gd): woods, scrub and tree rows where
# they are mapped, and a lone tree or bush now and then on the grass.
func mapped_tree_chance(at: Vector2) -> Vector2:
	match forest_at(at):
		"f": return Vector2(0.65,0.12)
		"t": return Vector2(0.55,0.2)
		"s": return Vector2(0.08,0.45)
	return Vector2(0.006,0.012)

# Houses of Mogyoród: white and ochre walls under steep terracotta roofs. The village lies outside the
# lap, and its nearest mapped houses are about 150 m beyond the edge of the game's terrain outside
# Turn 4, so a few rows stand at that edge. The rectangle is in plan metres.
const VILLAGE := Rect2(430,-835,205,75)
func build_village() -> void:
	var village := Town.new(self,1987)
	village.wall_colours = [Color("#f2ede2"),Color("#e7d4a6"),Color("#efe2c4"),Color("#dcc796")]
	village.pitched_share = 1.0
	village.floors = Vector2i(1,2)
	village.tall_share = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1988
	var z := VILLAGE.position.y
	while z<VILLAGE.end.y:
		var x := VILLAGE.position.x
		while x<VILLAGE.end.x:
			var at := Vector2(x,z+rng.randf_range(-3.0,3.0))*plan_scale
			if not in_building(at,10.0) and not on_field(Vector3(at.x,0,at.y)):
				village.plot(at,rng.randf_range(9.0,12.0),rng.randf_range(12.0,16.0),rng.randf_range(-0.2,0.2))
			x += rng.randf_range(20.0,26.0)
		z += rng.randf_range(22.0,26.0)

# The hills round the circuit out to about 4 km, from the survey in hungaroring_relief.gd
# (hill_track.gd build_skirt()).
const Relief := preload("res://src/tracks/hungaroring_relief.gd")
func relief_data() -> Script:
	return Relief

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Gödöllő Hills around the valley, Budapest far to the south-west.
	return [[0,360,"hills",2.45,0.78],[200,245,"city",0.5,0.35]]
