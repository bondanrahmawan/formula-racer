extends "res://src/tracks/mapped_city.gd"

# Bahrain International Circuit, Sakhir, Grand Prix layout: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/bh-2002.geojson
# The trace starts on the start/finish line and runs clockwise.
const LAP_METRES := 5412.0
const POINTS := [
	Vector2(0,0), Vector2(0,-337.16), Vector2(2.74,-558.05), Vector2(6.66,-568.06),
	Vector2(15.41,-569.86), Vector2(24.96,-567.56), Vector2(32.2,-562.54), Vector2(79.03,-517.68),
	Vector2(91.54,-513.36), Vector2(105.1,-514.74), Vector2(183.59,-542.62), Vector2(202.5,-545.26),
	Vector2(219.71,-544.63), Vector2(742.07,-458.51), Vector2(759.99,-453.78), Vector2(769.75,-444.16),
	Vector2(772.4,-431.55), Vector2(770.94,-419.49), Vector2(765.43,-405.77), Vector2(754.62,-391.79),
	Vector2(741.94,-380.42), Vector2(724.55,-366.25), Vector2(663.22,-317.93), Vector2(614.34,-264.18),
	Vector2(602.3,-251.72), Vector2(592.79,-234.21), Vector2(571.74,-182.68), Vector2(564.35,-171.46),
	Vector2(552.68,-163.35), Vector2(541.08,-156.68), Vector2(522.26,-154.05), Vector2(465.17,-161.91),
	Vector2(449.8,-160.93), Vector2(434.01,-157.37), Vector2(421.11,-150.23), Vector2(405.64,-135.11),
	Vector2(294.36,14.27), Vector2(283.45,24.58), Vector2(267.54,27.58), Vector2(257.34,20.08),
	Vector2(253.3,4.4), Vector2(253.23,-19.63), Vector2(276.38,-186.02), Vector2(289.47,-290.17),
	Vector2(291.3,-310.69), Vector2(287.78,-329.5), Vector2(283.29,-343.5), Vector2(274.61,-357.38),
	Vector2(226.13,-396.97), Vector2(219.55,-399.9), Vector2(212.51,-397.7), Vector2(208.62,-390.25),
	Vector2(195.01,-261.84), Vector2(192.69,-176.34), Vector2(188.68,-22.61), Vector2(187.26,137.95),
	Vector2(185.34,284.28), Vector2(188.4,308.22), Vector2(198.29,322.18), Vector2(213.29,329.55),
	Vector2(234.08,333.2), Vector2(255.31,331.05), Vector2(281.73,325.08), Vector2(308.63,311.21),
	Vector2(331.15,294.34), Vector2(352.98,270.71), Vector2(366.03,247.76), Vector2(389.56,181.03),
	Vector2(402.97,152.85), Vector2(416.1,136.24), Vector2(433.47,121.07), Vector2(454.38,107.36),
	Vector2(483.74,99.2), Vector2(516.18,97.74), Vector2(539.4,102.44), Vector2(570.57,116.25),
	Vector2(652.69,154.23), Vector2(669.61,165.88), Vector2(684.18,179.61), Vector2(691.64,192.52),
	Vector2(700.84,206.95), Vector2(701.2,220.07), Vector2(694.49,233.82), Vector2(680.69,247.89),
	Vector2(661.62,263.11), Vector2(57.57,623.89), Vector2(46.54,629.98), Vector2(28.78,631.03),
	Vector2(20.88,623.91), Vector2(-7.89,566.98), Vector2(-10.93,544.04), Vector2(-11.54,500.56),
	Vector2(-10.49,261.92)
]
# Lap distance and altitude in metres: SRTM 30 m elevation sampled every 20 m along the
# mapped trace through OpenTopoData, gently smoothed and kept every 40 m. Preserves the
# climb to Turn 4 (27.6 m), the dip into Turns 8–10 (11.3 m), and the climb through Turns 11–12 (28.0 m).
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,6.1), Vector2(40,7.1), Vector2(80,8.6), Vector2(120,8.7), Vector2(160,8.2), Vector2(200,9),
	Vector2(240,9.5), Vector2(280,7.8), Vector2(320,8.1), Vector2(360,9.9), Vector2(400,10.4), Vector2(440,7.6),
	Vector2(480,5.8), Vector2(520,6.9), Vector2(560,7.7), Vector2(600,8.2), Vector2(640,9.7), Vector2(680,10.7),
	Vector2(720,11.2), Vector2(760,12.7), Vector2(800,13.9), Vector2(840,14), Vector2(880,14.4), Vector2(920,16),
	Vector2(960,17.9), Vector2(1000,19), Vector2(1040,19.8), Vector2(1080,21), Vector2(1120,22), Vector2(1160,22.7),
	Vector2(1200,23.3), Vector2(1240,24), Vector2(1280,24.7), Vector2(1320,24.6), Vector2(1360,23.4), Vector2(1400,23.4),
	Vector2(1440,25), Vector2(1480,26.9), Vector2(1520,27.6), Vector2(1560,26.8), Vector2(1600,25.8), Vector2(1640,25.1),
	Vector2(1680,24.9), Vector2(1720,24.2), Vector2(1760,23.3), Vector2(1800,22.6), Vector2(1840,21.3), Vector2(1880,19.9),
	Vector2(1920,18.3), Vector2(1960,17.3), Vector2(2000,17), Vector2(2040,17), Vector2(2080,16.6), Vector2(2120,15.5),
	Vector2(2160,15.6), Vector2(2200,14.9), Vector2(2240,13.4), Vector2(2280,13.3), Vector2(2320,13.9), Vector2(2360,14.3),
	Vector2(2400,14.9), Vector2(2440,14.8), Vector2(2480,14.7), Vector2(2520,14.3), Vector2(2560,13.9), Vector2(2600,13.2),
	Vector2(2640,12.3), Vector2(2680,12.3), Vector2(2720,12.9), Vector2(2760,13), Vector2(2800,13), Vector2(2840,13),
	Vector2(2880,13.3), Vector2(2920,13.9), Vector2(2960,13.9), Vector2(3000,13.3), Vector2(3040,12.7), Vector2(3080,12.1),
	Vector2(3120,11.9), Vector2(3160,11.3), Vector2(3200,11.4), Vector2(3240,12.6), Vector2(3280,13), Vector2(3320,13.4),
	Vector2(3360,14.9), Vector2(3400,16.1), Vector2(3440,16.2), Vector2(3480,16.4), Vector2(3520,17.7), Vector2(3560,18.7),
	Vector2(3600,19.4), Vector2(3640,20.9), Vector2(3680,22.3), Vector2(3720,23.9), Vector2(3760,25.6), Vector2(3800,27.5),
	Vector2(3840,28), Vector2(3880,28), Vector2(3920,27.5), Vector2(3960,25.3), Vector2(4000,23.5), Vector2(4040,23.7),
	Vector2(4080,23.9), Vector2(4120,23.2), Vector2(4160,22.3), Vector2(4200,22), Vector2(4240,22), Vector2(4280,22.2),
	Vector2(4320,21.9), Vector2(4360,20.8), Vector2(4400,19.7), Vector2(4440,18.3), Vector2(4480,17.2), Vector2(4520,15.9),
	Vector2(4560,14.3), Vector2(4600,13.3), Vector2(4640,13.3), Vector2(4680,13.8), Vector2(4720,13.3), Vector2(4760,13),
	Vector2(4800,12.7), Vector2(4840,12.1), Vector2(4880,11.7), Vector2(4920,11.1), Vector2(4960,11), Vector2(5000,10.6),
	Vector2(5040,9.1), Vector2(5080,8.2), Vector2(5120,9.1), Vector2(5160,10.3), Vector2(5200,9.7), Vector2(5240,8.1),
	Vector2(5280,6.8), Vector2(5320,6.1), Vector2(5360,6), Vector2(5400,6), Vector2(5412,6.1)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,6,"TURN 1"], [7,9,"TURN 2"], [10,12,"TURN 3"], [13,20,"TURN 4"],
	[22,25,"TURN 5"], [26,30,"TURN 6"], [31,35,"TURN 7"], [36,41,"TURN 8"],
	[44,47,"TURN 9"], [48,51,"TURN 10"], [56,66,"TURN 11"], [67,74,"TURN 12"],
	[76,83,"TURN 13"], [85,88,"TURN 14"], [89,90,"TURN 15"]
]

const Map := preload("res://src/tracks/bahrain_map.gd")
# Wall colours of the mapped Sakhir buildings: warm desert limestone/cream, sandstone concrete,
# dark tinted glass (Sakhir Tower / Media / Welcome Centre), and ochre desert plaster.
const FACADES := [Color("#dfd3be"), Color("#cfc6b5"), Color("#4b5a66"), Color("#b89566")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.028,-1.0)
	land_tint = Color("#b59a72")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 25.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 4, Sector 2 ends exiting Turn 12 approaching Turn 13.
	sector_splits = Vector2(bends[3].y+40.0-LINE,bends[11].y+30.0-LINE)/length_m
	pit_from = -220.0
	pit_to = 150.0
	pit_box_from = -100.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle localized corner camber: positive camber at Turns 1, 4, 11 and 14, and the
	# signature off-camber left-hander at Turn 10.
	apply_banking([
		[bends[0].x,bends[0].y,3.0],
		[bends[3].x,bends[3].y,3.0],
		[bends[9].x,bends[9].y,-2.0],
		[bends[10].x,bends[10].y,3.5],
		[bends[13].x,bends[13].y,2.5]
	],45.0)
	# The Grand Prix runs after sunset under floodlights.
	night_race = true
	# The sprint ends after Turn 4.
	sprint_finish = bends[3].y+50

func _init() -> void:
	# Desert that rises and falls with the road, blended into real SRTM 30 m Sakhir desert rises.
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 44.0
	upland_rise = 0.0
	upland_reach = Vector2(60.0,240.0)
	upland_seed = 2004
	# Authentic Sakhir desert sand and stone, with Bahrain's iconic white and crimson-red kerbs.
	grass_color = Color("#c8ad7f")
	verge_color = Color("#bba27a")
	curb_light = Color("#f2efe6")
	curb_dark = Color("#c8282b")
	runoff_paved = true

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	apply_dem_hills()

# Blends the surrounding terrain (beyond 55 m from any part of the road) into the real-world
# SRTM 30 m Sakhir desert heightfield from bahrain_map.gd, preserving road clearance and smooth
# embankments. Zero runtime cost: bakes directly into the existing 12 m terrain grid.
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

func has_outside_runoff(s: float) -> bool:
	# Wide run-off at the heavy braking zones and fast outer corners (T1, T4, T8, T10, T11, T13, T14–15).
	for i in [0, 3, 7, 9, 10, 12, 13, 14]:
		if s>=bends[i].x-14 and s<bends[i].y+10: return true
	return false

# Mixed asphalt + gravel run-off: paved painted tarmac aprons at Turns 1, 4, 8, 10 and 14–15;
# desert gravel traps at outer Turns 11 and 13.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0, 3, 7, 9, 13, 14]:
		if at>=bends[i].x-14 and at<=bends[i].y+10: return true
	return false

# Bahrain's iconic painted desert-white, crimson and blue tarmac run-off aprons at T1, T4, T8, T10 and T14–15.
const APRON_RED := Color("#c42b2e")
const APRON_WHITE := Color("#ebe6da")
const APRON_BLUE := Color("#235b96")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	for i in [0, 13, 14]:
		if at>=bends[i].x-14 and at<=bends[i].y+10:
			return APRON_RED if posmod(floori(at/8.0),2)==0 else APRON_WHITE
	for i in [3, 7, 9]:
		if at>=bends[i].x-14 and at<=bends[i].y+10:
			return APRON_BLUE if posmod(floori(at/8.0),2)==0 else APRON_WHITE
	return super.runoff_color_at(s)

# No scrub on the pit garages, the main grandstand or the Sakhir VIP Tower beside the line.
func tree_excluded(s: float,side: float) -> bool:
	return (s>LINE-150 and s<LINE+140) or in_landmark_zone(s,side)

# Signature batched Bahrain landmarks (zero extra draw calls via SceneryBatch):
# - Illuminated crown and night observation rings atop the mapped OSM Sakhir Tower (inside Turn 1)
# - Paddock VIP / Race Control Tower behind the pit garages with illuminated night bands & terraced crown
# - Sail-roof Main Grandstand & Batelco Grandstand canopy accents
# - Overhead illuminated sponsor bridges approaching Turn 4 and Turn 14
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var glow_warm := night_material(Color("#4f5f66"),Color("#ffd996"))
	var glow_red := night_material(Color("#b82b2e"),Color("#ff3c38"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Illuminated terraced crown & beacon atop the cylindrical OSM Sakhir Tower at plan (88.9, -413.9).
	var osm_tower := Vector3(88.9*plan_scale,0.0,-413.9*plan_scale)
	var st_floor := forest_floor(osm_tower)
	for k in range(3):
		var rot := Basis(Vector3.UP,k*PI/3.0)
		scenery.add_box(Vector3(38.4,1.3,16.5),Transform3D(rot,st_floor+Vector3.UP*35.3),glow_warm,flat_sh,false,Color.WHITE)
		scenery.add_box(Vector3(40.2,1.1,17.4),Transform3D(rot,st_floor+Vector3.UP*36.5),paint,shade,false,Color("#efe6d3"))
	scenery.add_box(Vector3(24.0,1.2,24.0),Transform3D(Basis.IDENTITY,st_floor+Vector3.UP*37.7),paint,shade,false,Color("#bd7d55"))
	scenery.add_box(Vector3(14.0,1.8,14.0),Transform3D(Basis.IDENTITY,st_floor+Vector3.UP*39.2),glow_warm,flat_sh,false,Color.WHITE)
	scenery.add_box(Vector3(3.6,2.0,3.6),Transform3D(Basis.IDENTITY,st_floor+Vector3.UP*41.1),glow_red,flat_sh,false,Color.WHITE)

	# Paddock VIP / Race Control Tower behind the pit garages, beside the start/finish line.
	var at := LINE+40.0
	var tf := forest_floor(road(at,46.0))
	var tb := Basis(Vector3.UP,atan2(-direction(at).x,-direction(at).z))
	landmark_zones.append(Vector3(at,46.0,22.0))
	scenery.add_box(Vector3(16.0,35.2,16.0),Transform3D(tb,tf+Vector3.UP*16.4),paint,shade,true,Color("#d9cdb4"))
	for level in range(1,8):
		scenery.add_box(Vector3(16.4,1.15,16.4),Transform3D(tb,tf+Vector3.UP*(level*4.2)),glow_warm,flat_sh,false,Color.WHITE)
	scenery.add_box(Vector3(20.0,1.4,20.0),Transform3D(tb,tf+Vector3.UP*34.6),paint,shade,false,Color("#efe6d3"))
	for k in range(3):
		var w := 19.0-k*3.0
		scenery.add_box(Vector3(w,0.75,w),Transform3D(tb,tf+Vector3.UP*(36.0+k*1.55)),paint,shade,false,Color("#bd7d55"))
	scenery.add_box(Vector3(3.2,1.6,3.2),Transform3D(tb,tf+Vector3.UP*40.8),glow_red,flat_sh,false,Color.WHITE)

	# Tensioned white sail-roof canopy accents over the Main Grandstand (left of start/finish)
	# and the Batelco Grandstand overlooking the back straight into Turn 11.
	for sail_site: Array in [[LINE-16.5,-22.0,6,29.0],[bends[10].x-95.0,outside_of(bends[10])*30.0,3,28.0]]:
		var base_s: float = sail_site[0]
		var lane: float = sail_site[1]
		var bays: int = sail_site[2]
		var pitch: float = sail_site[3]
		var sb := Basis(Vector3.UP,atan2(-direction(base_s).x,-direction(base_s).z))
		for bay in range(bays):
			var bs := base_s+(bay-(bays-1)*0.5)*pitch
			var sf := verge_floor(bs,lane)
			if in_building(flat(sf),4.0): continue
			# White tensioned sail canopy peak and slender mast sunk into the ground.
			scenery.add_box(Vector3(11.0,0.35,pitch-3.0),Transform3D(sb*Basis(Vector3.BACK,signf(lane)*0.16),sf+Vector3.UP*11.8),paint,shade,false,Color("#f4f0e6"))
			scenery.add_box(Vector3(0.45,14.0,0.45),Transform3D(sb,sf+Vector3.UP*6.5+sb*Vector3(0,0,-pitch*0.42)),paint,flat_sh,false,Color("#d8d4ca"))

	# Overhead illuminated sponsor bridges approaching Turn 4 and Turn 14.
	for site: Array in [[bends[3].x-160.0,Color("#2c343d"),glow_red],[bends[13].x-180.0,Color("#2c343d"),glow_warm]]:
		var bs: float = site[0]
		var span_c: Color = site[1]
		var band_mat: Material = site[2]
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
			var ph := maxf(2.8,deck_y+1.4-(foot.y-0.8))
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,Vector3(foot.x,foot.y-0.8+ph*0.5,foot.z)),paint,shade,true,Color("#d6cdb8"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.68,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),band_mat,flat_sh,false,Color.WHITE)

func build_scenery() -> void:
	build_start_bridge("B A H R A I N")
	build_corner_boards(BENDS,[0, 3, 7, 9, 10, 13])
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight and the covered Main Grandstand on the left.
	build_pit_garages(Color("#b8945a"))
	for section in range(6):
		grandstand(LINE-89.0+section*29.0,-18,27.5,6 if section%2==1 else 5,Color("#aa7542") if section%2==0 else Color("#b8423a"),true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# Batelco Grandstand aligned directly beneath its 3 white sail-roof canopies approaching Turn 11.
	var bat_side := outside_of(bends[10])
	for bay in range(3):
		var bs := bends[10].x-95.0+(bay-1)*28.0
		var bf := verge_floor(bs,bat_side*30.0)
		if not in_building(flat(bf),6.0) and clear_of_road(bf,24.0):
			grandstand(bs,bat_side*30.0,26.5,6,Color("#aa7542") if bay!=1 else Color("#b8423a"),true,true)
	crowd_spots.append(verge_floor(bends[10].x-95.0,bat_side*34.0)+Vector3.UP*3.0)
	build_landmarks()
	build_outcrops()
	build_pumpjacks()
	build_dressing()
	# Sparse belts of date palms and desert scrub behind them, on the sand still free.
	gather_boxes(self); var belts := Dressing.new(self); belts.mark_taken()
	belts.tree_belts(2009,[Vector2(26.0,46.0),Vector2(65.0,95.0)],{"palm":0.82,"bush":0.18},belt_open,24.0,10.0)
	# Sparse date-palm oasis scatter well back from the road.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	tree_mix = {"palm":0.85,"bush":0.15}
	build_forest(rng,90)

# Race-weekend and desert dressing: curated signature stands at Bahrain's real spectator zones
# (Turn 1, University/Turn 4, Turn 8, Turn 10/11, Victory/Turn 14–15), fans on the sand banks,
# walls with boards down the straights, crowds on the way into the braking corners, and sparse
# oasis palm groves. Real OSM Sakhir buildings replace generic villages and infield clutter.
const Dressing := preload("res://src/tracks/dressing.gd")
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	# Curated spectator grandstands at Turn 1, Turn 4 (University), Turn 8, Turn 10 and Turn 14 (Victory).
	for spec: Array in [[0,-65.0,4,32.0],[3,-70.0,4,34.0],[7,-55.0,3,34.0],[9,-40.0,2,32.0],[13,-65.0,4,32.0]]:
		var bend: Vector2 = bends[spec[0]]
		var side := outside_of(bend)
		var start_s: float = bend.x+spec[1]
		var count: int = spec[2]
		var pitch: float = spec[3]
		for k in range(count):
			var s := start_s+k*pitch
			var place := dressing.frame(s,side*34.5)
			var front := verge_floor(s,side*30.0)
			if not in_building(flat(front),8.0) and clear_of_road(front,26.0) and dressing.allowed(s,side*34.5,place,Vector2(5.0,14.0)) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,7 if k%3==1 else 5,Color("#aa7542") if k%2==0 else Color("#b8423a"),k%2==1,true)
				dressing.claim(place,Vector2(5.0,14.0))
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2007
	# Fans on the sand banks outside selected sweeping bends, on the first 180 m of each at most.
	for i: int in [1,4,6,11,12]:
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-50.0,minf(bend.y+20.0,bend.x+130.0),outside_of(bend),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# Walls with boards down the straights; the long ones on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner. Their ground is taken
	# afterwards, so the palm groves keep off them.
	for i: int in [0,3,7,9,10,13]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from<=50.0: continue
			dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)
			var s := from
			while s<bends[i].x-10.0:
				dressing.claim(dressing.frame(s+3.0,side*(BARRIER+8.5)),Vector2(4.0,3.0))
				s += 6.0
	# Sparse oasis palm groves along the desert perimeter, clear of mapped buildings.
	var s := LINE+220.0
	while s<length_m-180.0:
		for lane: float in [-36.0,36.0]:
			if rng.randf()<0.5:
				var at := road(s+rng.randf_range(-20.0,20.0),signf(lane)*(absf(lane)+rng.randf_range(-4.0,22.0)))
				if tree_allowed(at):
					dressing.palm_grove(at,13.0,rng.randi_range(5,9),rng)
		s += 140.0

# Whether a palm, or a piece of the dressing, may stand at this ground point: clear of mapped
# buildings and off the sand banks the fans stand on.
var crowd_ground: Array = []
func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,flat(location))

# The belts also keep off the outcrops and the pumpjacks, which the dressing cannot see.
func belt_open(location: Vector3) -> bool:
	if not tree_allowed(location): return false
	var at := Vector2(location.x,location.z)
	for rock: Vector3 in outcrops:
		if at.distance_to(Vector2(rock.x,rock.z))<50.0: return false
	for well: Vector3 in pumpjacks:
		if at.distance_to(Vector2(well.x,well.z))<12.0: return false
	return true

# Outcrops of banded sandstone stand out of the desert well back from the road: a few blocks of
# rock each, sunk into the sand, with darker bands of strata. The smallest go with Low graphics.
var outcrops: Array[Vector3] = []
var pumpjacks: Array[Vector3] = []
func build_outcrops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2005
	var rock := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var placed := 0
	for k in range(40):
		if placed==14: break
		var s := rng.randf_range(LINE+300.0,length_m-200.0)
		var side := -1.0 if rng.randf()<0.5 else 1.0
		var centre := forest_floor(road(s,side*rng.randf_range(130.0,300.0)))
		if not clear_of_road(centre,90.0) or in_building(flat(centre),35.0): continue
		placed += 1
		outcrops.append(centre)
		for piece in range(rng.randi_range(2,4)):
			# A butte: a broad base and one or two narrower tiers set back on top of it.
			var at := centre+Vector3(rng.randf_range(-20.0,20.0),0,rng.randf_range(-20.0,20.0))
			var turn := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
			var colour := Color("#b8925f").lerp(Color("#9c7247"),rng.randf())
			var foot := forest_floor(at).y-1.5
			var size := Vector3(rng.randf_range(14.0,28.0),rng.randf_range(5.0,10.0),rng.randf_range(12.0,24.0))
			for tier in range(rng.randi_range(1,3)):
				var shift := turn*Vector3(rng.randf_range(-0.15,0.15)*size.x,0,rng.randf_range(-0.15,0.15)*size.z)
				var middle := Vector3(at.x,foot+size.y*0.5,at.z)+shift
				scenery.add_box(size,Transform3D(turn,middle),rock,shade,tier==0,colour,size.x<8.0)
				# Bands of darker strata across the faces.
				for band in range(int(size.y/3.0)):
					scenery.add_box(Vector3(size.x+0.2,0.45,size.z+0.2),Transform3D(turn,Vector3(middle.x,foot+2.2+band*3.0,middle.z)),rock,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,colour.darkened(0.22),true)
				foot += size.y
				size = Vector3(size.x*rng.randf_range(0.5,0.75),rng.randf_range(3.0,7.0),size.z*rng.randf_range(0.5,0.75))
				colour = colour.lightened(0.05)

# Pumpjacks of the oil field beside Sakhir, nodding in the desert beyond the back of the circuit: a
# skid, an A-frame, a walking beam with its horse head over the well and a crank at the other end,
# and a red lamp on the frame that glows at night.
func build_pumpjacks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2006
	var steel := material(Color.WHITE)
	var lamp := night_material(Color("#b3261e"),Color("#ff3b2f"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var placed := 0
	for k in range(60):
		if placed==12: break
		var s := rng.randf_range(LINE+400.0,length_m-300.0)
		var side := -1.0 if rng.randf()<0.5 else 1.0
		var foot := forest_floor(road(s,side*rng.randf_range(90.0,260.0)))
		if not clear_of_road(foot,70.0) or in_building(flat(foot),16.0): continue
		var crowded := false
		for rock: Vector3 in outcrops: crowded = crowded or Vector2(rock.x-foot.x,rock.z-foot.z).length()<60.0
		if crowded: continue
		placed += 1
		pumpjacks.append(foot)
		var turn := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
		var grey := Color("#5b6064")
		var yellow := Color("#d6a331")
		scenery.add_box(Vector3(2.2,0.6,9.0),Transform3D(turn,foot+Vector3.UP*0.3),steel,shade,true,grey)
		for leg: float in [-1.0,1.0]:
			var post := Transform3D(turn*Basis(Vector3.BACK,leg*0.18),foot+Vector3.UP*2.9+turn*Vector3(leg*0.55,0,0))
			scenery.add_box(Vector3(0.35,5.4,0.35),post,steel,shade,false,grey)
		var nod := rng.randf_range(-0.15,0.15)
		var pivot := foot+Vector3.UP*5.6
		scenery.add_box(Vector3(0.55,0.7,9.5),Transform3D(turn*Basis(Vector3.RIGHT,nod),pivot),steel,shade,false,yellow)
		var head := pivot+turn*Basis(Vector3.RIGHT,nod)*Vector3(0,0,-4.9)
		scenery.add_box(Vector3(0.7,2.6,1.1),Transform3D(turn*Basis(Vector3.RIGHT,nod),head+Vector3.DOWN*0.6),steel,shade,false,yellow)
		var crank := foot+Vector3.UP*1.6+turn*Vector3(0,0,3.6)
		scenery.add_box(Vector3(1.6,2.4,1.6),Transform3D(turn,crank),steel,shade,false,grey,true)
		scenery.add_box(Vector3(0.5,0.5,0.5),Transform3D(turn,foot+Vector3.UP*6.3),lamp,flat_sh,false,Color.WHITE)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Low desert ridges all round.
	return [[0,360,"hills",0.45,0.6]]
