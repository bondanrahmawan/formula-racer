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
const Features := preload("res://src/tracks/bahrain_features.gd")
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
	# Masts stand back from the road, so they are taller than the 13 m default. An estimate inside
	# the FIA's 10–45 m for the circuit's 495 poles; no height is mapped.
	mast_height = 26.0
	# The paddock's trucks park behind the pit building, which runs out to 50 m from the centreline.
	paddock_offset = 22.0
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

# Bake the desert washes and exposed limestone into the terrain.
func hill_colours(vertices: PackedVector3Array, normals: PackedVector3Array) -> PackedColorArray:
	var colours := PackedColorArray()
	for i in vertices.size():
		var p := vertices[i]
		var wash := sin(0.032*p.x+1.8*sin(0.016*p.z))+0.55*cos(p.z*0.047)
		var stone := smoothstep(0.005,0.065,1.0-normals[i].y)
		var sand := Color("#c1a17d").lerp(Color("#ffefd1"),smoothstep(-1.2,1.15,wash))
		colours.append(sand.lerp(Color("#c7c2b6"),stone))
	return colours

func apron_paint(s: float, ground: int) -> Color:
	if ground==Boundary.Ground.DIRTY:
		return Color("#88745e").lerp(Color("#beab89"),0.5+0.5*sin(s*0.065))
	return super(s,ground)

func has_outside_runoff(s: float) -> bool:
	# Wide run-off at the heavy braking zones and fast outer corners (T1, T4, T8, T10, T11, T13, T14–15).
	for i in [0, 3, 7, 9, 10, 12, 13, 14]:
		if s>=bends[i].x-14 and s<bends[i].y+(20 if i==3 else 10): return true
	return false

# The run-off is asphalt, except the gravel bed on the outside of Turn 4, which OpenStreetMap
# maps from 40 m into the corner to 19 m past its exit (1375–1461 m round the lap). Turns 11
# and 13 have no gravel beside the road. Both driving and rendering sample the same boundary at
# the road mesh resolution.
func runoff_paved_at(s: float) -> bool:
	var at := floorf(fposmod(s,length_m)/STEP)*STEP
	if at>=bends[3].x+40.0 and at<bends[3].y+19.0: return false
	return has_outside_runoff(at)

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
		var edge := half_width+kerb_width(s,side)
		ribbon(s,s+STEP,side*edge,side*(edge+0.32),0.024,Color("#2269a7"),Pavement.KERB)
		s += STEP

# No scrub on the pit building, the main grandstand or the Sakhir VIP Tower beside the line.
func tree_excluded(s: float,side: float) -> bool:
	return (s>LINE-200 and s<LINE+270) or in_landmark_zone(s,side)

# The floodlight masts where OpenStreetMap maps them.
func mast_sites() -> Array:
	return Features.MASTS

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
# A stand that follows the road, from station start to end, its front lane metres from the
# centreline (negative on the driver's left) and depth metres deep.
func sail_stand(mat: Material, label: String, start: float, end: float, lane: float, depth: float, bays: int) -> void:
	var fronts: Array[Vector3] = []
	var backs: Array[Vector3] = []
	for i in range(bays+1):
		var s := lerpf(start,end,float(i)/bays)
		fronts.append(verge_floor(s,lane))
		backs.append(verge_floor(s,lane+signf(lane)*depth))
	build_sail(mat,label,fronts,backs)

# A stand whose front runs straight from plan point a to plan point b, as mapped, depth metres
# deep on side (-1 the driver's left, 1 the right), for one that does not follow the road.
func straight_stand(mat: Material, label: String, a: Vector2, b: Vector2, side: float, depth: float, bays: int) -> void:
	var from := plan_point(a)
	var to := plan_point(b)
	var along := (to-from).normalized()
	var outward := Vector3(-along.z,0,along.x)*side
	var fronts: Array[Vector3] = []
	var backs: Array[Vector3] = []
	for i in range(bays+1):
		var at := from.lerp(to,float(i)/bays)
		fronts.append(ground_at(at))
		backs.append(ground_at(at+outward*depth))
	build_sail(mat,label,fronts,backs)

# The visible ground at a plan point: the embankment where it reaches that far, else the desert.
func ground_at(location: Vector3) -> Vector3:
	var best := 0
	var nearest := INF
	for i in range(centres.size()):
		var d := Vector2(centres[i].x-location.x,centres[i].z-location.z).length_squared()
		if d<nearest:
			nearest = d
			best = i
	var s := best*STEP
	var lane := (location-centres[best]).dot(across(s))
	var ground := forest_floor(location)
	ground.y = maxf(ground.y,verge_floor(s,lane).y)
	return ground

func build_sail(mat: Material, label: String, fronts: Array[Vector3], backs: Array[Vector3]) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var outline := PackedVector2Array()
	var last: Array[Vector3] = []
	var bays := fronts.size()-1
	for i in range(bays+1):
		var front := fronts[i]
		var back := backs[i]
		var depth := flat(back).distance_to(flat(front))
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
				var ahead := (front-fronts[i-1]).slide(Vector3.UP).normalized()
				var frame := Basis(Vector3(-ahead.z,0,ahead.x),Vector3.UP,-ahead)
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
	crowd_spots.append((fronts[0]+fronts[bays])*0.5+Vector3.UP*4.0)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var glow_warm := night_material(Color("#4f5f66"),Color("#ffd996"))
	var glow_red := night_material(Color("#b82b2e"),Color("#ff3c38"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# The pit building runs 404 m, from 191 m before the line to 207 m after it (OpenStreetMap):
	# closed garages beside the eleven team boxes, garage suites under canvas with roofline lamps
	# along its whole length, and the block behind the garages out to 50 m from the centreline.
	# The strips share the bridge night material.
	const PIT_START := -191.0
	const PIT_END := 207.0
	const PIT_BACK := 50.0
	var pieces := 40
	var piece := (PIT_END-PIT_START)/pieces
	var boxes := Vector2(pit_box_from-5.0,pit_box_from+pit_box_at(10)-pit_box_at(0)+5.0)
	var front := PIT_EDGE+0.65
	for k in pieces:
		var lap := PIT_START+(k+0.5)*piece
		var s := LINE+lap
		var frame := Basis(across(s),Vector3.UP,-direction(s).slide(Vector3.UP).normalized())
		if lap<boxes.x or lap>boxes.y:
			var door := road(s,front+3.8)
			scenery.add_box(Vector3(7.6,5.6,piece),Transform3D(frame,door+Vector3.UP*2.8),paint,shade,false,Color("#ccd0cb"))
			scenery.add_box(Vector3(0.2,3.7,piece-0.8),Transform3D(frame,road(s,front)+Vector3.UP*1.95),paint,flat_sh,false,Color("#8f989a"))
		var base := road(s,22.0)
		scenery.add_box(Vector3(9.0,3.65,piece),Transform3D(frame,base+Vector3.UP*7.25),paint,flat_sh,false,Color("#405563"))
		scenery.add_box(Vector3(10.8,0.62,piece+0.04),Transform3D(frame,base+Vector3.UP*9.35),paint,flat_sh,false,CANVAS)
		scenery.add_box(Vector3(0.32,0.42,piece-1.5),Transform3D(frame,base+Vector3.UP*9.32-frame.x*5.45),glow_warm,flat_sh,false,Color.WHITE)
		var block := road(s,(26.5+PIT_BACK)*0.5)
		scenery.add_box(Vector3(PIT_BACK-26.5,12.7,piece),Transform3D(frame,block+Vector3.UP*3.35),paint,shade,false,Color("#dfd3be"))
	var outline := PackedVector2Array([flat(road(LINE+PIT_START,front)),flat(road(LINE+PIT_END,front)),
		flat(road(LINE+PIT_END,PIT_BACK)),flat(road(LINE+PIT_START,PIT_BACK))])
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for p in outline: bounds = bounds.expand(p)
	building_rects.append(bounds)
	building_outlines.append(outline)
	taken_ground.append(bounds)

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
		pavement_profile.spans.append(Vector2(bs,1.3))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.68,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),band_mat,flat_sh,false,Color.WHITE)

func build_scenery() -> void:
	build_start_bridge("B A H R A I N")
	build_corner_boards(BENDS,[0, 3, 7, 9, 10, 13])
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight. The grandstands are the five the circuit
	# sells, at their OpenStreetMap outlines: Main on the left of the pit straight, Turn 1 on the
	# left of the run to Turn 1, the three University stands on the left from Turn 2 to past Turn 3,
	# Beyon (formerly Batelco) on the right of the Turn 10–11 straight, and the two Victory stands
	# on the left before and into Turn 14, either side of the drag strip's tunnels.
	build_pit_garages(Color("#b8945a"))
	var stand := Tribune.new(Color("#bd4135"))
	sail_stand(stand.mat,"Main",-80.0,268.0,-23.0,30.0,14)
	sail_stand(stand.mat,"TurnOne",432.0,622.0,-32.0,18.0,9)
	straight_stand(stand.mat,"UniversityOne",Vector2(98.3,-596.1),Vector2(167.7,-587.7),-1.0,18.0,3)
	straight_stand(stand.mat,"UniversityTwo",Vector2(180.8,-594.2),Vector2(250.1,-586.3),-1.0,18.0,3)
	straight_stand(stand.mat,"UniversityThree",Vector2(262.0,-593.0),Vector2(331.1,-584.9),-1.0,18.0,3)
	sail_stand(stand.mat,"Beyon",2838.0,3080.0,50.0,28.0,10)
	sail_stand(stand.mat,"VictoryOne",4606.0,4674.0,-38.5,17.0,3)
	straight_stand(stand.mat,"VictoryTwo",Vector2(107.8,634.4),Vector2(47.5,669.6),-1.0,17.0,3)
	build_landmarks()
	build_carports()
	# trackside.gd puts spectators at every braking corner where their ground is free. Bahrain
	# sells no ground outside its stands, so a small patch at the back of that ground is taken.
	for bend in bends:
		for side: float in [-1.0,1.0]:
			taken_ground.append(Rect2(flat(road(bend.x-70.0,side*(BARRIER+20.0))),Vector2.ZERO).grow(0.5))
	build_dressing()
	# Low scrub on the open desert; the palms stand where they are mapped (build_dressing()).
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	tree_mix = {"bush":1.0}
	build_forest(rng,90)

# The shaded car park behind the Turn 1 grandstand: a canvas roof on two rows of posts over
# each mapped carport.
func build_carports() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for corners: Array in Features.CARPORTS:
		var p: Array[Vector3] = []
		for c: Vector2 in corners: p.append(plan_point(c))
		var long := p[1]-p[0]
		var short := p[2]-p[1]
		if long.length()<short.length():
			p = [p[1],p[2],p[3],p[0]]
			long = p[1]-p[0]
			short = p[2]-p[1]
		var middle := (p[0]+p[1]+p[2]+p[3])*0.25
		var basis := Basis(short.normalized(),Vector3.UP,long.normalized())
		var top := forest_floor(middle).y+3.2
		scenery.add_box(Vector3(short.length()+0.4,0.22,long.length()+0.4),Transform3D(basis,Vector3(middle.x,top,middle.z)),paint,shade,false,CANVAS)
		var posts := maxi(1,roundi(long.length()/9.0))
		for k in range(posts+1):
			for edge: float in [0.0,1.0]:
				var at := p[0].lerp(p[1],float(k)/posts)+short*lerpf(0.06,0.94,edge)
				var foot := forest_floor(at)
				var tall := top-foot.y
				scenery.add_box(Vector3(0.22,tall,0.22),Transform3D(basis,foot+Vector3.UP*tall*0.5),paint,shade,false,Color("#8a9194"))
		var bounds := Rect2(flat(p[0]),Vector2.ZERO)
		for q in p: bounds = bounds.expand(flat(q))
		taken_ground.append(bounds)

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
	# Date palms where OpenStreetMap maps trees: the landscaped grounds, car parks and roadsides.
	var palms: Array = Features.PALMS
	for k in range(0,palms.size(),2):
		var at := forest_floor(plan_point(Vector2(palms[k],palms[k+1])))
		if tree_allowed(at): dressing.palm_grove(at,0.0,1,rng)

func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),6.0)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Low desert ridges all round.
	return [[0,360,"hills",0.68,0.56]]
