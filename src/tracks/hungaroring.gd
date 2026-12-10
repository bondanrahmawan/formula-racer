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
	Vector2(1442,206.4), Vector2(1482,205.7), Vector2(1522,205.5), Vector2(1562,205.9), Vector2(1602,206.9), Vector2(1642,208.7),
	Vector2(1682,211.2), Vector2(1722,213.4), Vector2(1762,214.3), Vector2(1802,214.3), Vector2(1842,214.3), Vector2(1882,214.4),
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
	land_tint = Color("#5f6e44")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 28.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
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
	# and Turn 14, plus the signature downhill off-camber drop through Turn 2.
	apply_banking([
		[bends[0].x,bends[0].y,2.5],
		[bends[1].x,bends[1].y,-2.5],
		[bends[3].x,bends[3].y,3.0],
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
	upland_rise = 0.0
	upland_reach = Vector2(60.0,240.0)
	upland_seed = 1986
	# Sun-baked dry Hungarian summer grass and authentic red-and-white kerbs.
	grass_color = Color("#949c5e")
	verge_color = Color("#9aa366")
	curb_light = Color("#f0ece2")
	curb_dark = Color("#c4332b")

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	apply_dem_hills()

# Blends the surrounding terrain (beyond 55 m from any part of the road) into the real-world
# EU-DEM 25 m Mogyoród / Gödöllő Hills heightfield from hungaroring_map.gd, while preserving
# road clearance and smooth embankments. Zero runtime cost: bakes into the 12 m terrain grid.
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
				var lim := p.y+maxf(0.0,d-clearance)*terrain_clearance_grade-0.35
				if lim<ceiling[k]: ceiling[k] = lim
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var w := smoothstep(55.0,165.0,road_dist[k])
			if w<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var dem_y := sample_dem(at/plan_scale)
			var blended := lerpf(hill_heights[k],dem_y,w)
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

# Signature Hungarian red-and-green striped tarmac run-off aprons at Turn 1 and Turn 14.
const APRON_RED := Color("#b63930")
const APRON_GREEN := Color("#367245")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	for i in [0, 13]:
		if at>=bends[i].x-14 and at<=bends[i].y+12:
			return APRON_RED if posmod(floori(at/9.0),2)==0 else APRON_GREEN
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+260 or s>length_m-300 or in_landmark_zone(s,side)

func build_scenery() -> void:
	build_start_bridge("H U N G A R O R I N G")
	build_corner_boards(BENDS,BRAKING)
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight and the Super Gold main grandstand on the left.
	build_pit_garages(Color("#3c7a4a"))
	# A large screen beyond the outside of Turn 1 marks the end of the main straight.
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	for section in range(6):
		grandstand(LINE-110+section*29,-18,27.5,6,STAND_RED if section%2==0 else STAND_GREEN,true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# Spectators fill the valley sides: stands outside Turn 1, Turn 2, Turn 4 and Turn 6, standing
	# on the slope.
	for bend_index in [0, 1, 3, 5]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		var outside := outside_of(corner)
		var front := verge_floor(middle,outside*32)
		if not in_building(flat(front),8.0):
			grandstand(middle,outside*32,30,5,STAND_GREEN,false,true)
			crowd_spots.append(verge_floor(middle,outside*36)+Vector3.UP*3.0)
	build_landmarks()
	build_fields()
	build_village()
	build_dressing()
	# Oak and acacia woods on the hills around the valley.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1986
	tree_mix = {"broadleaf":0.82,"conifer":0.18}
	build_forest(rng,520)

# Signature batched Hungaroring landmarks (zero extra draw calls via SceneryBatch):
# - Race Control / Paddock Tower beside the F1 pit complex on the start/finish straight
# - Iconic overhead pedestrian / sponsor bridges across the start straight, Turn 3->4, and Turn 11->12
# - Super Gold grandstand Hungarian tricolour fascia accents along the main straight
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var white := Color("#f0ece2")
	# Hungaroring Race Control / Paddock Tower on the inside right near pit exit.
	var ts := LINE+118.0
	var tf := forest_floor(road(ts,29.0))
	if clear_of_road(tf,20.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(6.8,14.0,6.8),Transform3D(tb,tf+Vector3.UP*7.0),paint,shade,true,Color("#e8e4da"))
		scenery.add_box(Vector3(9.2,3.4,9.2),Transform3D(tb,tf+Vector3.UP*15.2),paint,shade,false,Color("#394854"))
		scenery.add_box(Vector3(9.6,0.55,9.6),Transform3D(tb,tf+Vector3.UP*17.2),paint,shade,false,STAND_RED)
		scenery.add_box(Vector3(7.2,0.5,7.2),Transform3D(tb,tf+Vector3.UP*11.4),paint,flat_sh,false,STAND_RED)
		scenery.add_box(Vector3(7.2,0.5,7.2),Transform3D(tb,tf+Vector3.UP*10.9),paint,flat_sh,false,white)
		scenery.add_box(Vector3(7.2,0.5,7.2),Transform3D(tb,tf+Vector3.UP*10.4),paint,flat_sh,false,STAND_GREEN)
	# Overhead pedestrian / sponsor bridges across the start straight, approach to Turn 4, and Turn 11->12.
	for site: Array in [
		[bends[0].x-165.0,Color("#3e4d59"),STAND_RED],
		[bends[3].x-135.0,Color("#3e4d59"),STAND_GREEN],
		[bends[11].x-115.0,Color("#3e4d59"),STAND_RED]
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
	# Super Gold grandstand roof fascia trim along the main straight.
	var sg_mid := road(LINE-37.5,-21.5)
	var sg_b := Basis(Vector3.UP,atan2(-direction(LINE-37.5).x,-direction(LINE-37.5).z))
	scenery.add_box(Vector3(0.35,0.45,172.0),Transform3D(sg_b,sg_mid+Vector3.UP*8.4),paint,flat_sh,false,STAND_RED)
	scenery.add_box(Vector3(0.35,0.35,172.0),Transform3D(sg_b,sg_mid+Vector3.UP*8.0),paint,flat_sh,false,white)
	scenery.add_box(Vector3(0.35,0.45,172.0),Transform3D(sg_b,sg_mid+Vector3.UP*7.6),paint,flat_sh,false,STAND_GREEN)

# Sunflower fields and vineyards on the valley sides, away from the corners: a field is a sheet of
# yellow rows between strips of green leaves laid over the ground, and a vineyard rows of low
# vines. Woods keep off both.
const FIELDS := [[0.18,1.0,150.0],[0.4,-1.0,170.0],[0.62,1.0,160.0],[0.84,-1.0,150.0]]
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
		var ahead := direction(s)
		var along := Vector3(ahead.x,0,ahead.z).normalized()
		var across_field := Vector3(-along.z,0,along.x)
		field_spots.append(Transform3D(Basis(across_field,Vector3.UP,along),centre))
		if k%2==1:
			# A vineyard: rows of low vines across the slope.
			for row in range(14):
				planted_rows.append(["bush",s-60.0+row*0.4,side*(lane-36.0+row*5.4),40,3.0,1.2])
			continue
		var strips := int(FIELD_SIZE.y/3.0)
		for strip in range(strips):
			var a := -FIELD_SIZE.y*0.5+strip*3.0
			var surface := rows if strip%2==0 else leaves
			var steps := int(FIELD_SIZE.x/10.0)
			for step in range(steps):
				var b := -FIELD_SIZE.x*0.5+step*10.0
				var corners: Array[Vector3] = []
				for p: Vector2 in [Vector2(a,b),Vector2(a,b+10.0),Vector2(a+3.0,b),Vector2(a+3.0,b+10.0)]:
					corners.append(forest_floor(centre+across_field*p.x+along*p.y)+Vector3.UP*(0.35 if surface==rows else 0.2))
				add_quad(surface,corners[0],corners[1],corners[2],corners[3])
	for part: Array in [[rows,Color("#e3b52a"),"SunflowerRows"],[leaves,Color("#4f6b2e"),"SunflowerLeaves"]]:
		var surface: SurfaceTool = part[0]
		surface.set_material(material(part[1]))
		var item := MeshInstance3D.new()
		item.name = part[2]
		item.mesh = surface.commit()
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)

# Race-weekend dressing (dressing.gd), not from the map: more stands round the outside of the
# braking corners, fans on the valley's grass slopes, walls with boards down the main straight,
# crowds on the way into the braking corners, and villages of tents, low buildings and parked cars
# on the valley sides, off the fields.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#b8463c")
const STAND_GREEN := Color("#3c7a4a")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	for i: int in BRAKING:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		var k := 0
		while s<bend.y+20.0:
			# Each stand's footprint: rows reaching about 9 m back from 30 m out, 27 m long.
			var place := dressing.frame(s,side*34.5)
			if tree_allowed(place.origin) and dressing.allowed(s,side*34.5,place,Vector2(5.0,14.0)) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_RED if k%2==0 else STAND_GREEN,k%3==1,true)
				dressing.claim(place,Vector2(5.0,14.0))
			s += 30.0
			k += 1
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1988
	# The valley sides outside Turns 3, 5, 9, 10 and 13, on the first 200 m of each bend at most.
	for i: int in [2,4,8,9,12]:
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-60.0,minf(bend.y+20.0,bend.x+140.0),outside_of(bend),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner.
	for i: int in BRAKING:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)

# Whether a tree, or a piece of the dressing, may stand at this ground point: off mapped buildings,
# off the fields and vineyards, and off the slopes the fans stand on.
func tree_allowed(location: Vector3) -> bool:
	if in_building(flat(location),4.0): return false
	if Dressing.in_crowd(crowd_ground,flat(location)): return false
	for spot: Transform3D in field_spots:
		var local := spot.affine_inverse()*location
		if absf(local.x)<FIELD_SIZE.y*0.5+6.0 and absf(local.z)<FIELD_SIZE.x*0.5+6.0: return false
	return true

# Mogyoród's houses on the valley side beyond Turn 4: white and ochre walls under steep
# terracotta roofs.
func build_village() -> void:
	var village := Town.new(self,1987)
	village.wall_colours = [Color("#f2ede2"),Color("#e7d4a6"),Color("#efe2c4"),Color("#dcc796")]
	village.pitched_share = 1.0
	village.floors = Vector2i(1,2)
	village.tall_share = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1988
	var side := outside_of(bends[3])
	var s: float = bends[3].x-120.0
	while s<bends[4].y+80.0:
		var lane := 110.0
		while lane<230.0:
			var p := road(s,side*(lane+rng.randf_range(-3.0,3.0)))
			if not in_building(flat(p),10.0):
				village.plot(Vector2(p.x,p.z),rng.randf_range(9.0,12.0),rng.randf_range(12.0,16.0),atan2(-direction(s).x,-direction(s).z)+rng.randf_range(-0.2,0.2))
			lane += rng.randf_range(18.0,24.0)
		s += rng.randf_range(18.0,24.0)
	landmark_zones.append(Vector3(bends[3].x-140.0,bends[4].y+100.0,side))

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Gödöllő Hills around the valley, Budapest far to the south-west.
	return [[0,360,"hills",2.0,0.7],[200,245,"city",0.5,0.35]]
