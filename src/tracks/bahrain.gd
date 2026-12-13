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
	land_tint = Color("#a99479")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 25.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 4, Sector 2 ends exiting Turn 12 approaching Turn 13.
	sector_splits = Vector2(bends[3].y+40.0-LINE,bends[11].y+30.0-LINE)/length_m
	pit_from = -220.0
	pit_to = 150.0
	pit_box_from = -100.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle localized corner camber: positive camber at Turns 1, 4, 11 and 14, and the
	# off-camber left-hander at Turn 10.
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
	# Sakhir desert sand and stone, with Bahrain's white and crimson-red kerbs.
	grass_color = Color("#b4a182")
	verge_color = Color("#a59276")
	curb_light = Color("#f2efe6")
	curb_dark = Color("#c8282b")
	runoff_paved = true

func has_outside_runoff(s: float) -> bool:
	# Wide run-off at the heavy braking zones and fast outer corners (T1, T4, T8, T10, T11, T13, T14–15).
	for i in [0, 3, 7, 9, 10, 12, 13, 14]:
		if s>=bends[i].x-14 and s<bends[i].y+10: return true
	return false

# The 2025 FIA notes extend the T4 gravel bed. Approximate the exit
# portion with the last quarter of the bend and its run-out. Both driving
# and rendering sample the same boundary at the road mesh resolution.
func runoff_paved_at(s: float) -> bool:
	var at := floorf(fposmod(s,length_m)/STEP)*STEP
	if at>=lerpf(bends[3].x,bends[3].y,0.75) and at<bends[3].y+10: return false
	for i in [0,3,7,9,13,14]:
		if at>=bends[i].x-14 and at<bends[i].y+10: return true
	return false

func runoff_color_at(s: float) -> Color:
	if not runoff_paved_at(s): return GRAVEL
	return Color("#56585b")

func build_road() -> void:
	# FIA Bahrain 2025 event notes §25. Batch the blue lines with
	# the kerbs and follow the white edge where the kerb ends.
	for i in [1,3,5,9,10,12,13,14]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		if i in [3,5]: blue_line(bend.x-32.0,bend.x+6.0,side)
		if i!=5: blue_line(bend.y-24.0,bend.y+26.0,side)
	super.build_road()

func blue_line(start: float, end: float, side: float) -> void:
	var s := floorf(start/STEP)*STEP
	while s<end:
		var edge := half_width+CarModel.CURB_WIDTH if has_curb(s) else half_width
		ribbon(s,s+STEP,side*edge,side*(edge+0.32),0.024,Color("#2269a7"),Pavement.KERB)
		s += STEP

# No scrub on the pit garages, the main grandstand or the Sakhir VIP Tower beside the line.
func tree_excluded(s: float,side: float) -> bool:
	return (s>LINE-150 and s<LINE+140) or in_landmark_zone(s,side)

const Tribune := preload("res://src/tracks/covered_tribune.gd")
const CANVAS := Color("#f1ede0")

# Use the survey polygon for the tower's curtain wall. Eight overhanging
# balcony rims and the tapering cap share its existing facade batch.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	super.add_building(surfaces,outline,height,underside,colour,number)
	if number<=10:
		add_canopy(surfaces,outline,height-0.1,0.55,CANVAS)
	if number!=13: return
	var centre := Vector2(88.9,-413.9)*plan_scale
	var top := -INF
	for p in outline: top = maxf(top,forest_floor(Vector3(p.x,0,p.y)).y)
	var bands := SurfaceTool.new()
	bands.begin(Mesh.PRIMITIVE_TRIANGLES)
	bands.set_material(night_material(Color("#a92b32"),Color("#ff3035")))
	var rim := PackedVector2Array()
	for p in outline: rim.append(centre+(p-centre)*1.10)
	var rim_height := -INF
	for p in rim: rim_height = maxf(rim_height,forest_floor(Vector3(p.x,0,p.y)).y)
	for level in range(1,9):
		var y := height*level/8.0
		add_canopy(surfaces,rim,top-rim_height+y-0.35,0.68,CANVAS)
		for i in rim.size():
			var a := rim[i]
			var b := rim[(i+1)%rim.size()]
			var left := Vector3(a.x,top+y-0.78,a.y)
			var right := Vector3(b.x,top+y-0.78,b.y)
			Tribune.panel(bands,left,right,right+Vector3.UP*0.44,left+Vector3.UP*0.44,Color.WHITE)
	for tier in 4:
		var cap := PackedVector2Array()
		for p in outline: cap.append(centre+(p-centre)*(0.93-tier*0.2))
		var cap_height := -INF
		for p in cap: cap_height = maxf(cap_height,forest_floor(Vector3(p.x,0,p.y)).y)
		add_canopy(surfaces,cap,top-cap_height+height+0.3+tier*1.35,1.38,Color("#c69d77"))
	finish_structure(bands,"TowerBands")

func finish_structure(st: SurfaceTool, label: String) -> void:
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = st.commit()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(item)

# The taut fabric rises to one peak per bay. Keep the panels opaque
# and use the blank part of the spectator atlas for the canopy.
func sail_stand(mat: Material, label: String, start: float, end: float, lane: float, depth: float, bays: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var outline := PackedVector2Array()
	var last: Array[Vector3] = []
	for i in range(bays+1):
		var s := lerpf(start,end,float(i)/bays)
		var front := verge_floor(s,lane)
		var back := verge_floor(s,lane+signf(lane)*depth)
		outline.append(flat(front))
		outline.insert(0,flat(back))
		var a := front+Vector3.UP*2.0
		var b := back+Vector3.UP*maxf(1.5,a.y+depth*0.51-back.y)
		var c := b+Vector3.UP*3.4
		var d := c+(a-b).slide(Vector3.UP)*1.08+Vector3.UP*1.2
		var base := minf(front.y,back.y)-2.0
		var row: Array[Vector3] = [Vector3(a.x,base,a.z),a,b,c,d,Vector3(b.x,base,b.z)]
		if i==0 or i==bays: Tribune.panel(st,row[0],a,b,row[5],Tribune.CONCRETE)
		if i>0:
			Tribune.panel(st,last[0],row[0],a,last[1],Tribune.CONCRETE)
			Tribune.panel(st,last[1],a,b,last[2],Color.WHITE,0.0,a.distance_to(last[1])/40.0)
			Tribune.panel(st,last[2],b,c,last[3],Tribune.GLASS)
			Tribune.panel(st,last[5],row[5],b,last[2],Tribune.CONCRETE)
			var peak := (last[3]+last[4]+c+d)*0.25+Vector3.UP*6.0
			# Fixed lamp banks along the main stand light up with the pit fascia.
			if label=="Main":
				var mid := (last[4]+d)*0.5
				var frame := Basis(across(s),Vector3.UP,-direction(s).slide(Vector3.UP).normalized())
				var strip := night_material(Color("#4f5f66"),Color("#ffd996"))
				scenery.add_box(Vector3(0.7,0.65,6.0),Transform3D(frame,mid+frame.x*0.28),strip,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color.WHITE)
			var edge := [last[3],c,d,last[4]]
			for j in 4:
				var p: Vector3 = edge[j]
				var q: Vector3 = edge[(j+1)%4]
				var normal := (q-p).cross(peak-p).normalized()
				st.set_normal(normal if normal.y>0 else -normal)
				st.set_color(CANVAS.darkened([0.08,0.25,0.12,0.18][j]))
				st.set_uv(Vector2(0.5,0.1))
				for point: Vector3 in [p,q,peak]: st.add_vertex(point)
			Tribune.panel(st,last[4],d,d-Vector3.UP*0.65,last[4]-Vector3.UP*0.65,Color("#a93331"))
		last = row
	finish_structure(st,label)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for p in outline: bounds = bounds.expand(p)
	building_rects.append(bounds)
	building_outlines.append(outline)
	taken_ground.append(bounds)
	crowd_spots.append(verge_floor((start+end)*0.5,lane)+Vector3.UP*4.0)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var glow_warm := night_material(Color("#4f5f66"),Color("#ffd996"))
	var glow_red := night_material(Color("#b82b2e"),Color("#ff3c38"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Garage suites and roofline lamps fill the gap in the perimeter
	# mast run at the pit lane. The strips share the bridge night material.
	for k in 11:
		var s := LINE+pit_from+pit_box_at(k)
		var frame := Basis(across(s),Vector3.UP,-direction(s).slide(Vector3.UP).normalized())
		var base := road(s,22.0)
		scenery.add_box(Vector3(9.0,3.65,9.96),Transform3D(frame,base+Vector3.UP*7.25),paint,flat_sh,false,Color("#405563"))
		scenery.add_box(Vector3(10.8,0.62,10.0),Transform3D(frame,base+Vector3.UP*9.35),paint,flat_sh,false,CANVAS)
		scenery.add_box(Vector3(0.32,0.42,8.5),Transform3D(frame,base+Vector3.UP*9.32-frame.x*5.45),glow_warm,flat_sh,false,Color.WHITE)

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
	var stand := Tribune.new(Color("#bd4135"))
	sail_stand(stand.mat,"Main",-90.0,190.0,-24.0,26.0,12)
	sail_stand(stand.mat,"TurnOne",422.0,596.0,-32.0,20.0,8)
	sail_stand(stand.mat,"University",1262.0,1390.0,-23.0,13.0,6)
	sail_stand(stand.mat,"Batelco",2268.0,2390.0,-26.0,15.0,5)
	sail_stand(stand.mat,"Victory",4640.0,4775.0,-32.0,18.0,6)
	build_landmarks()
	build_outcrops()
	build_pumpjacks()
	build_dressing()
	# Scrub predominates beyond the landscaped visitor areas.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	tree_mix = {"palm":0.22,"bush":0.78}
	build_forest(rng,90)

const Dressing := preload("res://src/tracks/dressing.gd")
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2007
	# Walls with boards down the straights; the long ones on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Date palms in the landscaped paddock and entrance areas only.
	for s in range(-135,500,45):
		for lane: float in [-72.0,58.0]:
			var at := road(s,lane)
			if tree_allowed(at) and clear_of_road(at,36.0):
				dressing.palm_grove(at,9.0,rng.randi_range(3,6),rng)

func tree_allowed(location: Vector3) -> bool:
	if in_building(flat(location),6.0): return false
	var at := flat(location)
	for rock: Vector3 in outcrops:
		if at.distance_squared_to(flat(rock))<2500.0: return false
	for well: Vector3 in pumpjacks:
		if at.distance_squared_to(flat(well))<144.0: return false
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
		if placed==10: break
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
			var colour := Color("#b09372").lerp(Color("#97795c"),rng.randf())
			var foot := forest_floor(at).y-1.5
			var size := Vector3(rng.randf_range(14.0,28.0),rng.randf_range(3.0,6.0),rng.randf_range(12.0,24.0))
			for tier in range(rng.randi_range(1,3)):
				var shift := turn*Vector3(rng.randf_range(-0.15,0.15)*size.x,0,rng.randf_range(-0.15,0.15)*size.z)
				var middle := Vector3(at.x,foot+size.y*0.5,at.z)+shift
				scenery.add_box(size,Transform3D(turn,middle),rock,shade,tier==0,colour,size.x<8.0)
				# Bands of darker strata across the faces.
				for band in range(int(size.y/3.0)):
					scenery.add_box(Vector3(size.x+0.2,0.45,size.z+0.2),Transform3D(turn,Vector3(middle.x,foot+2.2+band*3.0,middle.z)),rock,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,colour.darkened(0.22),true)
				foot += size.y
				size = Vector3(size.x*rng.randf_range(0.5,0.75),rng.randf_range(2.0,4.0),size.z*rng.randf_range(0.5,0.75))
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
		if placed==4: break
		var s := rng.randf_range(LINE+400.0,length_m-300.0)
		var side := -1.0 if rng.randf()<0.5 else 1.0
		var foot := forest_floor(road(s,side*rng.randf_range(90.0,260.0)))
		if foot.x<740 or not clear_of_road(foot,100.0) or in_building(flat(foot),16.0): continue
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
	return [[0,360,"hills",0.68,0.56]]
