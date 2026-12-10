extends "res://src/tracks/mapped_city.gd"

# Circuit of the Americas, Austin: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/us-2012.geojson
# The trace runs anticlockwise. Its first point is moved 17 m up the straight onto the start line,
# which lies 323 m beyond the timing line (the race is 323 m short of 56 laps), located from
# Formula 1 timing position data.
const LAP_METRES := 5513.0
const POINTS := [
	Vector2(0,0), Vector2(0,-194.14), Vector2(-3.46,-249.67), Vector2(-9.02,-290.37),
	Vector2(-12.31,-304.48), Vector2(-14.27,-309.43), Vector2(-18.59,-313.25), Vector2(-24.2,-315.29),
	Vector2(-30.44,-314.74), Vector2(-35.26,-313.11), Vector2(-39.42,-309.06), Vector2(-97.75,-216.69),
	Vector2(-125.1,-174.47), Vector2(-134.84,-163.14), Vector2(-144.31,-154.86), Vector2(-156.15,-146.16),
	Vector2(-168.58,-139.82), Vector2(-185.23,-133.06), Vector2(-201.69,-130.15), Vector2(-217.28,-128.66),
	Vector2(-235.41,-129.46), Vector2(-250.95,-133.8), Vector2(-270.59,-140.77), Vector2(-377.22,-178.75),
	Vector2(-421.04,-194.12), Vector2(-432.84,-195.54), Vector2(-445.28,-195.09), Vector2(-455.7,-194.78),
	Vector2(-467.98,-191.64), Vector2(-478.18,-188.55), Vector2(-507.11,-178.64), Vector2(-518.76,-178.09),
	Vector2(-532.7,-177.92), Vector2(-545.51,-182.22), Vector2(-554.94,-186.39), Vector2(-576.05,-198.59),
	Vector2(-594.03,-206.88), Vector2(-606.56,-209.93), Vector2(-616.6,-210.04), Vector2(-628.4,-207.89),
	Vector2(-639.6,-201.79), Vector2(-658.54,-191.12), Vector2(-670.32,-183.95), Vector2(-684.24,-177.15),
	Vector2(-695.73,-173.9), Vector2(-707.52,-171.75), Vector2(-720.31,-171.03), Vector2(-732.68,-171.38),
	Vector2(-748.28,-174.19), Vector2(-764.62,-178.63), Vector2(-780.37,-185.01), Vector2(-795.57,-193.19),
	Vector2(-806.66,-201.93), Vector2(-814.08,-210.53), Vector2(-819.43,-217.95), Vector2(-825.36,-232.17),
	Vector2(-850.22,-333.11), Vector2(-853.05,-342.54), Vector2(-859.04,-350.06), Vector2(-866.09,-353.91),
	Vector2(-886.88,-361.44), Vector2(-914.58,-367.65), Vector2(-937.23,-370.01), Vector2(-963.96,-369.12),
	Vector2(-982.44,-369.64), Vector2(-995.82,-372.87), Vector2(-1007.34,-378.94), Vector2(-1014.68,-384.76),
	Vector2(-1022.84,-394.99), Vector2(-1028.76,-409.2), Vector2(-1030.97,-421.96), Vector2(-1029.62,-434.72),
	Vector2(-1027.93,-442.58), Vector2(-1024.93,-451.49), Vector2(-1020.85,-460.65), Vector2(-1019.37,-470.56),
	Vector2(-1021.91,-478.74), Vector2(-1026.82,-484.91), Vector2(-1162.4,-594.51), Vector2(-1172.04,-600.72),
	Vector2(-1179.17,-603.77), Vector2(-1186.08,-604.78), Vector2(-1342.79,-607.27), Vector2(-1480.26,-609.73),
	Vector2(-1534.74,-609.22), Vector2(-1562.96,-604.31), Vector2(-1568.58,-601.18), Vector2(-1572.08,-596.3),
	Vector2(-1572,-591.2), Vector2(-1571.69,-584.93), Vector2(-1569.37,-579.52), Vector2(-1565.13,-574.91),
	Vector2(-1558.14,-569.53), Vector2(-1399.05,-463.43), Vector2(-1292.1,-386.35), Vector2(-1178.21,-298.07),
	Vector2(-1047.65,-188.15), Vector2(-968.81,-117.07), Vector2(-897.41,-50.15), Vector2(-695.07,153.2),
	Vector2(-670.71,174.48), Vector2(-666.19,176.05), Vector2(-661.02,174.14), Vector2(-658.08,171.06),
	Vector2(-656.08,164.3), Vector2(-651.42,136.6), Vector2(-622.15,30.25), Vector2(-603.8,-20.77),
	Vector2(-599.58,-26.35), Vector2(-590.76,-31.16), Vector2(-582.85,-32.3), Vector2(-574.15,-29.77),
	Vector2(-569.04,-25.85), Vector2(-560.39,-17.5), Vector2(-530.72,26.49), Vector2(-529.49,32.15),
	Vector2(-529.97,38.32), Vector2(-531.24,45.11), Vector2(-534.46,52.84), Vector2(-550.7,79.56),
	Vector2(-556.87,90.38), Vector2(-560.43,102.69), Vector2(-566.61,152.01), Vector2(-566.74,158.63),
	Vector2(-564.93,165.18), Vector2(-561.82,170.69), Vector2(-542.97,199.33), Vector2(-538.37,204.39),
	Vector2(-533.76,205.89), Vector2(-527.65,206.06), Vector2(-521.62,203.46), Vector2(-517.32,197.08),
	Vector2(-469.49,74.59), Vector2(-446.85,22.36), Vector2(-437.59,12.03), Vector2(-426.63,4.02),
	Vector2(-416.64,-1.11), Vector2(-406.23,-5.72), Vector2(-385.62,-12.68), Vector2(-361.55,-18.7),
	Vector2(-350.34,-18.91), Vector2(-336.75,-15.23), Vector2(-323.64,-8.96), Vector2(-270.74,17.99),
	Vector2(-261.88,24.82), Vector2(-254.73,32.9), Vector2(-243.54,49.43), Vector2(-233.87,65.84),
	Vector2(-227.07,83.65), Vector2(-220.83,104.14), Vector2(-217.98,124.49), Vector2(-217.5,139.36),
	Vector2(-223.13,154.06), Vector2(-252.55,256.83), Vector2(-269.96,332.57), Vector2(-270.93,341.34),
	Vector2(-268.84,349.14), Vector2(-264.35,357.98), Vector2(-258.67,364.4), Vector2(-248.71,371.71),
	Vector2(-236.19,379.93), Vector2(-225.1,386.34), Vector2(-32.03,487.99), Vector2(-18.87,492.01),
	Vector2(-10.31,490.97), Vector2(-2.7,487.85), Vector2(0.38,482.44), Vector2(1.65,475.65),
	Vector2(2.2,467.96), Vector2(2.92,333.46)
]
# Lap distance and altitude in metres, from the start line: USGS 3DEP heights (the 10 m national
# dataset, which matches the 1 m lidar flown here in 2017 to within 0.1 m at six checked points),
# sampled every 20 m along the mapped trace through OpenTopoData, smoothed over about 60 m and kept
# every 40 m. The road climbs about 26 m from the line to Turn 1.
# https://www.opentopodata.org/datasets/ned/
const PROFILE := [
	Vector2(0,155.2), Vector2(40,156.4), Vector2(80,158.4), Vector2(120,161.1), Vector2(160,164.7), Vector2(200,169.1),
	Vector2(240,174.1), Vector2(280,178.8), Vector2(320,181.6), Vector2(360,180.9), Vector2(400,177.4), Vector2(439,172.8),
	Vector2(479,169.0), Vector2(519,166.1), Vector2(559,164.0), Vector2(599,162.9), Vector2(639,162.6), Vector2(679,163.2),
	Vector2(719,164.3), Vector2(759,165.0), Vector2(799,165.1), Vector2(839,164.9), Vector2(879,164.3), Vector2(919,163.6),
	Vector2(959,163.0), Vector2(999,162.8), Vector2(1039,162.9), Vector2(1079,162.6), Vector2(1119,162.3), Vector2(1159,162.3),
	Vector2(1199,162.8), Vector2(1239,163.6), Vector2(1278,164.5), Vector2(1318,165.1), Vector2(1358,165.1), Vector2(1398,164.6),
	Vector2(1438,164.5), Vector2(1478,165.5), Vector2(1518,167.5), Vector2(1558,169.6), Vector2(1598,171.7), Vector2(1638,173.7),
	Vector2(1678,175.3), Vector2(1718,176.0), Vector2(1758,175.8), Vector2(1798,174.9), Vector2(1838,173.0), Vector2(1878,170.4),
	Vector2(1918,167.8), Vector2(1958,165.7), Vector2(1998,164.2), Vector2(2038,163.3), Vector2(2077,163.0), Vector2(2117,163.2),
	Vector2(2157,164.1), Vector2(2197,165.5), Vector2(2237,166.6), Vector2(2277,166.4), Vector2(2317,164.5), Vector2(2357,162.1),
	Vector2(2397,160.2), Vector2(2437,159.1), Vector2(2477,158.7), Vector2(2517,159.0), Vector2(2557,160.0), Vector2(2597,161.2),
	Vector2(2637,162.1), Vector2(2677,162.7), Vector2(2717,163.0), Vector2(2757,162.9), Vector2(2797,162.5), Vector2(2837,161.8),
	Vector2(2877,160.9), Vector2(2916,160.3), Vector2(2956,160.0), Vector2(2996,160.0), Vector2(3036,160.1), Vector2(3076,160.3),
	Vector2(3116,160.4), Vector2(3156,160.6), Vector2(3196,160.6), Vector2(3236,160.5), Vector2(3276,160.3), Vector2(3316,160.0),
	Vector2(3356,159.4), Vector2(3396,158.8), Vector2(3436,158.3), Vector2(3476,157.8), Vector2(3516,157.5), Vector2(3556,158.0),
	Vector2(3596,158.9), Vector2(3636,159.9), Vector2(3676,160.6), Vector2(3716,160.8), Vector2(3755,160.3), Vector2(3795,159.6),
	Vector2(3835,159.0), Vector2(3875,158.6), Vector2(3915,158.6), Vector2(3955,158.8), Vector2(3995,158.9), Vector2(4035,159.1),
	Vector2(4075,159.3), Vector2(4115,159.7), Vector2(4155,160.3), Vector2(4195,160.9), Vector2(4235,161.5), Vector2(4275,162.1),
	Vector2(4315,162.6), Vector2(4355,162.6), Vector2(4395,162.2), Vector2(4435,161.2), Vector2(4475,159.8), Vector2(4515,158.1),
	Vector2(4554,156.8), Vector2(4594,156.1), Vector2(4634,155.8), Vector2(4674,156.0), Vector2(4714,155.8), Vector2(4754,154.7),
	Vector2(4794,153.0), Vector2(4834,151.8), Vector2(4874,151.2), Vector2(4914,151.3), Vector2(4954,152.0), Vector2(4994,153.2),
	Vector2(5034,154.3), Vector2(5074,154.8), Vector2(5114,154.8), Vector2(5154,154.9), Vector2(5194,154.9), Vector2(5234,154.9),
	Vector2(5274,154.9), Vector2(5314,154.9), Vector2(5354,154.9), Vector2(5393,154.9), Vector2(5433,154.8), Vector2(5473,154.9),
	Vector2(5513,155.2)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data.
const BENDS := [
	[4,10,"TURN 1"], [12,21,"TURN 2"], [24,29,"TURN 3"], [30,34,"TURN 4"],
	[35,40,"TURN 5"], [42,55,"TURN 6"], [56,62,"TURN 7"], [63,73,"TURN 8"],
	[74,77,"TURN 9"], [78,81,"TURN 10"], [84,92,"TURN 11"], [99,104,"TURN 12"],
	[107,111,"TURN 13"], [113,118,"TURN 14"], [126,131,"TURN 15"], [133,136,"TURN 16"],
	[137,142,"TURN 17"], [143,151,"TURN 18"], [154,159,"TURN 19"], [162,168,"TURN 20"]
]
const BRAKING := [0, 10, 11, 14, 19]

const Map := preload("res://src/tracks/austin_map.gd")
# Wall colours of the mapped buildings: Central Texas limestone/cream, modern silver-concrete
# pit & paddock complex, dark glass/slate hospitality & amphitheater, and COTA red metal accents.
const FACADES := [Color("#ddd4c2"),Color("#c8c9c4"),Color("#4b5968"),Color("#a83b2e")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.781,0.624)
	land_tint = Color("#7d8455")
	city_tint = Color("#8a8f96")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 28.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting the Esses after Turn 6,
	# Sector 2 ends exiting Turn 12 at the end of the 1 km back straight.
	sector_splits = Vector2(bends[5].y+45.0-LINE,bends[11].y+45.0-LINE)/length_m
	pit_from = -280.0
	pit_to = 190.0
	pit_box_from = -120.0
	# The pit lane runs on the left of the start straight, inside the lap.
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle localized corner camber: positive camber at the Turn 1 crest, Turn 11 hairpin,
	# the Turn 16-18 multi-apex sweeper, and Turn 20.
	apply_banking([
		[bends[0].x,bends[0].y,3.5],
		[bends[10].x,bends[10].y,3.0],
		[bends[15].x,bends[17].y,4.0],
		[bends[19].x,bends[19].y,3.0]
	],45.0)
	# The sprint ends after the esses, beyond Turn 6.
	sprint_finish = bends[5].y+50

func _init() -> void:
	# Rolling Central Texas prairie that rises with the road to the hill at Turn 1 and blends
	# into the real-world USGS 3DEP heightfield away from the track.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 44.0
	upland_rise = 0.0
	upland_reach = Vector2(60.0,240.0)
	upland_seed = 2012
	# Authentic Central Texas dry prairie grass and COTA's iconic red-and-white kerbs.
	grass_color = Color("#878f58")
	verge_color = Color("#919860")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#c8282b")

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	apply_dem_hills()

# Blends the surrounding terrain (beyond 55 m from any part of the road) into the real-world
# USGS 3DEP (ned10m) Central Texas heightfield from austin_map.gd, while preserving road
# clearance and smooth embankments. Zero runtime cost: bakes into the existing 12 m terrain grid.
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

# Outside run-off at Turn 1, the Esses, Turns 7-9, Turn 11, Turn 12, Turn 15, the Turn 17-18
# sweeper, Turn 19 and Turn 20.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 2, 3, 4, 5, 6, 7, 8, 10, 11, 14, 16, 17, 18, 19]:
		if s>=bends[i].x-14 and s<=bends[i].y+10: return true
	return false

# Real-life COTA mixes wide painted tarmac run-off aprons (Turn 1, the Esses, Turn 11, Turn 12,
# Turn 15, Turn 19, Turn 20) with gravel traps at Turns 7-9 and the outer stadium sweeper.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0, 2, 3, 4, 5, 10, 11, 14, 18, 19]:
		if at>=bends[i].x-16 and at<=bends[i].y+12: return true
	return false

# Iconic red-white-and-blue striped painted tarmac run-off aprons at COTA's signature corners.
const APRON_RED := Color("#c8282b")
const APRON_WHITE := Color("#f0ede4")
const APRON_BLUE := Color("#285496")
const APRON_COLORS := [APRON_RED, APRON_WHITE, APRON_BLUE]
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	for i in [0, 2, 3, 4, 5, 10, 11, 14, 18, 19]:
		if at>=bends[i].x-16 and at<=bends[i].y+12:
			return APRON_COLORS[posmod(floori(at/7.0),3)]
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# COTA's iconic 77 m Observation Tower in the infield beside Turns 16-18: batched via SceneryBatch
# at its real-life location, with a steel elevator core, glass-and-white observation deck, and a
# dramatic red canopy of 18 sculptural steel ribs sweeping from its crown to the ground.
var tower_at := Vector3.INF
func build_tower() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var middle := (bends[16].x+bends[16].y)*0.5
	var inside := -outside_of(bends[16])
	# Real-life OSM tower location (-323.0, 55.0) in plan metres, right beside the Amphitheater.
	var real_spot := Vector3(-323.0*plan_scale,0.0,55.0*plan_scale)
	var foot := forest_floor(real_spot)
	if not clear_of_road(foot,36.0):
		for lane: float in [90.0,120.0,150.0,70.0]:
			var alt := forest_floor(road(middle,inside*lane))
			if clear_of_road(alt,36.0):
				foot = alt
				break
	tower_at = foot+Vector3.UP*38.5
	var yaw := atan2(-direction(middle).x,-direction(middle).z)
	var tb := Basis(Vector3.UP,yaw)
	# Plinth, slim 77 m elevator shaft, glass-and-white observation deck, and red sculptural ribs.
	scenery.add_box(Vector3(11.0,2.4,11.0),Transform3D(tb,foot+Vector3.UP*1.2),paint,shade,true,Color("#c5c7c4"))
	scenery.add_box(Vector3(5.8,77.0,5.8),Transform3D(tb,foot+Vector3.UP*38.5),paint,shade,true,Color("#c9ccca"))
	var crown := foot+Vector3.UP*77.0
	scenery.add_box(Vector3(15.5,2.2,15.5),Transform3D(tb,crown-Vector3.UP*6.0),paint,shade,false,Color("#eef0ee"))
	scenery.add_box(Vector3(15.0,2.8,15.0),Transform3D(tb,crown-Vector3.UP*3.6),paint,flat_sh,false,Color("#364452"))
	scenery.add_box(Vector3(16.2,1.1,16.2),Transform3D(tb,crown-Vector3.UP*1.7),paint,shade,false,Color("#f2f0e6"))
	var red := Color("#c8282b")
	for k in range(18):
		var angle := TAU*k/18.0
		var rib_foot := foot+Vector3(cos(angle)*25.0,0.0,sin(angle)*25.0)
		var span := crown.distance_to(rib_foot)
		var rib_basis := Basis.looking_at((rib_foot-crown).normalized(),Vector3.UP)
		scenery.add_box(Vector3(0.68,0.68,span),Transform3D(rib_basis,(crown+rib_foot)*0.5),paint,shade,false,red)
	landmark_zones.append(Vector3(middle-120.0,middle+120.0,inside))

# Signature batched COTA landmarks (zero extra draw calls via SceneryBatch):
# - Pit Control / Race Control Tower on pit_side (-1.0, inside left of the start straight)
# - Iconic overhead pedestrian / sponsor bridges spanning the Esses, the 1 km back straight,
#   and the stadium exit approaching Turn 19.
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Pit Control Tower on the pit side (left / inside of the start straight near pit exit).
	var ts := LINE+165.0
	var tf := forest_floor(road(ts,pit_side*34.0))
	if clear_of_road(tf,24.0) and not in_building(flat(tf),4.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.4,15.0,7.4),Transform3D(tb,tf+Vector3.UP*7.5),paint,shade,true,Color("#e4e2dc"))
		scenery.add_box(Vector3(10.2,3.6,10.2),Transform3D(tb,tf+Vector3.UP*16.2),paint,shade,false,Color("#364452"))
		scenery.add_box(Vector3(10.8,0.65,10.8),Transform3D(tb,tf+Vector3.UP*18.3),paint,shade,false,APRON_RED)
		scenery.add_box(Vector3(7.8,0.75,7.8),Transform3D(tb,tf+Vector3.UP*10.5),paint,flat_sh,false,APRON_BLUE)
	# Overhead pedestrian and sponsor bridges across the Esses, the back straight, and Turn 19.
	for site: Array in [
		[bends[2].y+15.0,Color("#e8e6df"),APRON_RED],
		[bends[10].y+380.0,STAND_BLUE,APRON_RED],
		[bends[18].x-75.0,Color("#394854"),APRON_WHITE]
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
		var deck_y := mid.y+6.9
		var half_span := BARRIER+2.6
		for side: float in [-1.0,1.0]:
			var pfoot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-pfoot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,pfoot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c6c0"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.3,2.7),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.39,1.39]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_sh,false,stripe_c)

func build_scenery() -> void:
	build_start_bridge("A U S T I N")
	build_corner_boards(BENDS,BRAKING)
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the left of the start straight and the covered Main Grandstand on the right.
	build_pit_garages(Color("#2c4f8f"))
	for section in range(6):
		grandstand(LINE-105+section*29,18,27.5,6,STAND_RED if section%2==0 else STAND_BLUE,true)
	crowd_spots.append(road(LINE-15,26)+Vector3.UP*3.0)
	# Stands on the hill outside Turn 1 and around the stadium section, standing on the ground
	# rather than at the road's height.
	for bend_index in [0, 11, 14]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		var outside := outside_of(corner)
		var spot := verge_floor(middle,outside*32)
		if not in_building(flat(spot),8.0):
			grandstand(middle,outside*32,32,6,STAND_BLUE,false,true)
		crowd_spots.append(verge_floor(middle,outside*36)+Vector3.UP*3.0)
	build_tower()
	build_landmarks()
	build_hillside_crowd()
	# Tall covered stands round the lap, before the rest of the dressing takes the ground.
	gather_boxes(self)
	var stands := Dressing.new(self)
	stands.mark_taken()
	stands.tall_stands(tree_allowed,[STAND_RED,STAND_BLUE])
	build_dressing()
	# Belts of live oak and Ashe juniper behind the tyre walls and farther out on the prairie, so
	# trees stand against the sky all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(2015,[Vector2(35.0,55.0),Vector2(75.0,105.0)],{"broadleaf":0.62,"conifer":0.38},tree_allowed,28.0)
	# Clumps of live oak and Ashe juniper on the prairie.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2012
	tree_mix = {"broadleaf":0.62,"conifer":0.33,"poplar":0.05}
	build_forest(rng,250)

# Race-weekend dressing (dressing.gd), not from the map: stands round the outside of the braking
# corners and the Esses, fans on the prairie slopes through the Esses and the stadium section,
# walls with boards down the back straight, and crowds on the way into the braking corners.
# Generic villages and infield clutter are omitted now that real OSM buildings fill the circuit.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#a33b32")
const STAND_BLUE := Color("#2c4f8f")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	for i: int in BRAKING+[1,5,7]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		var k := 0
		while s<bend.y+20.0:
			# Each stand's footprint: rows reaching about 9 m back from 30 m out, 27 m long.
			var place := dressing.frame(s,side*34.5)
			var front := verge_floor(s,side*30.0)
			if not in_building(flat(front),8.0) and dressing.allowed(s,side*34.5,place,Vector2(5.0,14.0)) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_RED if k%2==0 else STAND_BLUE,k%3==1,true)
				dressing.claim(place,Vector2(5.0,14.0))
			s += 30.0
			k += 1
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2013
	# On the first 200 m of each bend at most.
	for i: int in [2,4,6,8,13,17]:
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-60.0,minf(bend.y+20.0,bend.x+140.0),outside_of(bend),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner and a few slower ones.
	for i: int in BRAKING+[5,12,15]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)

func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,flat(location))

const SHIRTS := [Color("#d24a3a"),Color("#f0eee6"),Color("#2f5d9c"),Color("#f2a33a"),Color("#3b3b3f"),
	Color("#5aa06a"),Color("#e7d36b"),Color("#9c4f8e")]
const BLANKETS := [Color("#c43c33"),Color("#2e6aa8"),Color("#e8b23c"),Color("#f1ece1"),Color("#3d8a5a")]

# General admission on the hill beyond Turn 1: fans on blankets in groups across the slope, under
# a few pop-up shades, looking down on the hairpin. People and blankets are left out with Low
# graphics, the shades stay.
func build_hillside_crowd() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	var canvas := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hairpin: Vector2 = bends[0]
	var middle := (hairpin.x+hairpin.y)*0.5
	var outside := outside_of(hairpin)
	for row in range(11):
		for k in range(30):
			var s := middle-120.0+k*5.6+rng.randf_range(-1.8,1.8)
			var lane := outside*(54.0+row*5.6+rng.randf_range(-1.8,1.8))
			var foot := forest_floor(road(s,lane))
			if not clear_of_road(foot,46.0) or in_building(flat(foot),4.0) or rng.randf()<0.2: continue
			var turn := Basis(Vector3.UP,atan2(-direction(s).x,-direction(s).z)+rng.randf_range(-0.4,0.4))
			var blanket: Color = BLANKETS[rng.randi_range(0,BLANKETS.size()-1)]
			scenery.add_box(Vector3(2.0,0.06,2.6),Transform3D(turn,foot+Vector3.UP*0.04),canvas,flat_sh,false,blanket,true)
			for person in range(rng.randi_range(2,4)):
				var standing := rng.randf()<0.25
				var height := 1.7 if standing else 0.95
				var spot := foot+turn*Vector3(rng.randf_range(-0.7,0.7),0,rng.randf_range(-0.9,0.9))
				var shirt: Color = SHIRTS[rng.randi_range(0,SHIRTS.size()-1)]
				scenery.add_box(Vector3(0.5,height,0.34),Transform3D(turn,spot+Vector3.UP*height*0.5),canvas,shade,true,shirt,true)
			if rng.randf()<0.12:
				# A pop-up shade: a square canopy on four legs.
				var top: Color = [Color.WHITE,Color("#2c4f8f"),Color("#c8321f")][rng.randi_range(0,2)]
				scenery.add_box(Vector3(3.2,0.12,3.2),Transform3D(turn,foot+Vector3.UP*2.7+turn*Vector3(0,0,-2.4)),canvas,shade,false,top)
				for corner: Vector2 in [Vector2(-1.5,-1.5),Vector2(1.5,-1.5),Vector2(-1.5,1.5),Vector2(1.5,1.5)]:
					var leg := foot+turn*Vector3(corner.x,0,corner.y-2.4)
					scenery.add_box(Vector3(0.07,2.7,0.07),Transform3D(Basis.IDENTITY,leg+Vector3.UP*1.35),canvas,flat_sh,false,Color("#bfc3c4"))
	landmark_zones.append(Vector3(middle-130.0,middle+60.0,outside))

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Austin's skyline far to the north-west, low prairie hills elsewhere.
	return [[285,325,"city",0.8,0.3],[325,285,"hills",0.4,0.6]]
