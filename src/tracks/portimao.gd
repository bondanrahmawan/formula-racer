extends "res://src/tracks/mapped_city.gd"

# Portimão, Autódromo Internacional do Algarve: projected longitude/latitude in metres, rotated to
# put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/pt-2008.geojson
# The trace runs clockwise. The game's first point is the start line, which lies 272 m beyond the
# timing line (the race is 272 m short of 66 laps), both located from Formula 1 timing position
# data; the map's own first point lies 21 m back down the start straight.
const LAP_METRES := 4653.0
const POINTS := [
	Vector2(0,0), Vector2(0,-297.32), Vector2(1.14,-372.73), Vector2(3.01,-381.68),
	Vector2(9.88,-388.49), Vector2(21.41,-394.85), Vector2(34.8,-398.71), Vector2(100.5,-423.23),
	Vector2(146.04,-438.68), Vector2(159.96,-438.68), Vector2(169.81,-435.12), Vector2(282.88,-369.97),
	Vector2(287.73,-361.95), Vector2(288.49,-354.44), Vector2(287.42,-347.91), Vector2(283.14,-340.82),
	Vector2(273.77,-335.56), Vector2(192.5,-314.89), Vector2(179.41,-309.2), Vector2(166.95,-299.05),
	Vector2(161.91,-292.18), Vector2(154.77,-280.36), Vector2(150.16,-259.47), Vector2(147.65,244.08),
	Vector2(148.47,266.9), Vector2(155,276.8), Vector2(164.37,279.76), Vector2(175.04,277.31),
	Vector2(183.06,270.03), Vector2(189.73,252.52), Vector2(243.94,120.3), Vector2(253.83,93.65),
	Vector2(259.43,61.11), Vector2(259.35,37.35), Vector2(256.35,15.04), Vector2(226.28,-132.7),
	Vector2(226.93,-147.92), Vector2(233.06,-162.93), Vector2(241.85,-175.07), Vector2(258.31,-187.88),
	Vector2(327.99,-234.29), Vector2(336.54,-235.15), Vector2(345.62,-234.02), Vector2(357.96,-227.64),
	Vector2(366.38,-217.31), Vector2(368.96,-206.83), Vector2(327.85,86.14), Vector2(326.73,99.48),
	Vector2(328.7,117.08), Vector2(331.38,131.3), Vector2(341.23,151.31), Vector2(357.63,171.61),
	Vector2(474.47,282.33), Vector2(482.83,296.7), Vector2(490.61,319.69), Vector2(493.62,355.55),
	Vector2(491.63,369.33), Vector2(486.31,379.36), Vector2(479.61,385.29), Vector2(468.75,390.58),
	Vector2(308.53,392.65), Vector2(297.51,395), Vector2(280.65,402.24), Vector2(261.45,414.02),
	Vector2(245.07,430.68), Vector2(233.34,451.93), Vector2(181.35,564.53), Vector2(179.59,575.94),
	Vector2(183.06,585.87), Vector2(189.93,598.07), Vector2(203.59,604.02), Vector2(215.84,605.04),
	Vector2(222.2,602.49), Vector2(345.92,518.44), Vector2(361.05,515.55), Vector2(375.95,516.65),
	Vector2(392.55,526.12), Vector2(403.38,543.4), Vector2(409.66,561.1), Vector2(410.86,572.8),
	Vector2(408.94,595.52), Vector2(404.94,607.67), Vector2(398.08,621.08), Vector2(387.31,633.35),
	Vector2(361.55,653.41), Vector2(236.74,737.72), Vector2(211.85,748.77), Vector2(190.64,755.44),
	Vector2(174.45,758.14), Vector2(150.08,759.49), Vector2(128.11,757.37), Vector2(101.81,749.83),
	Vector2(82.17,740.63), Vector2(63.05,729.04), Vector2(45.37,713.46), Vector2(28.34,695.64),
	Vector2(16.24,674.51), Vector2(6.94,654.2), Vector2(-1.61,627.84), Vector2(-0.05,31.02),
	Vector2(0,20.72)
]
# Lap distance and altitude in metres, from the start line: EU-DEM 25 m elevation sampled every
# 20 m along the mapped trace through OpenTopoData, smoothed over about 60 m and kept every 40 m.
# The start straight rises to a crest and drops into Turn 1, the lap climbs to its highest point
# at Turns 10 and 11, and the long final right falls about 23 m onto the start straight.
# https://www.opentopodata.org/datasets/eudem/
const PROFILE := [
	Vector2(0,97.7), Vector2(40,97.5), Vector2(80,97.3), Vector2(120,97.1), Vector2(160,96.9), Vector2(200,96.6),
	Vector2(240,96.3), Vector2(280,96.4), Vector2(320,97.2), Vector2(360,98.7), Vector2(400,100.9), Vector2(440,102.9),
	Vector2(480,103.3), Vector2(520,102.6), Vector2(560,102.1), Vector2(600,102.3), Vector2(640,103.3), Vector2(680,104.1),
	Vector2(720,104), Vector2(760,102.7), Vector2(800,101.3), Vector2(840,101), Vector2(880,102.2), Vector2(920,104.6),
	Vector2(960,106.9), Vector2(1000,108.1), Vector2(1040,108.7), Vector2(1080,109.4), Vector2(1120,111.1), Vector2(1160,113.4),
	Vector2(1200,114.9), Vector2(1240,114.8), Vector2(1280,113.4), Vector2(1320,110.9), Vector2(1360,107.9), Vector2(1400,105.5),
	Vector2(1440,104.2), Vector2(1480,104.7), Vector2(1520,107.2), Vector2(1560,110.7), Vector2(1600,114.1), Vector2(1640,116.3),
	Vector2(1680,116.9), Vector2(1720,116.6), Vector2(1760,116.5), Vector2(1800,116.6), Vector2(1840,116.1), Vector2(1880,114.9),
	Vector2(1920,114.2), Vector2(1960,114.9), Vector2(2000,116.4), Vector2(2040,118.3), Vector2(2080,119.7), Vector2(2120,119.4),
	Vector2(2160,117.5), Vector2(2200,114.7), Vector2(2240,111.8), Vector2(2280,109.6), Vector2(2320,108.5), Vector2(2360,108.4),
	Vector2(2400,109.2), Vector2(2440,110.8), Vector2(2480,113.2), Vector2(2520,116.0), Vector2(2560,118.7), Vector2(2600,121.2),
	Vector2(2640,123.7), Vector2(2680,125.3), Vector2(2720,125.9), Vector2(2760,123.8), Vector2(2800,119.7), Vector2(2840,115.3),
	Vector2(2880,111.6), Vector2(2920,109.9), Vector2(2960,110.3), Vector2(3000,112.3), Vector2(3040,114.3), Vector2(3080,114.6),
	Vector2(3120,113.1), Vector2(3160,111.9), Vector2(3200,114), Vector2(3240,117.9), Vector2(3280,119.6), Vector2(3320,118.9),
	Vector2(3360,117.8), Vector2(3400,116.8), Vector2(3440,115.1), Vector2(3480,113.3), Vector2(3520,112.3), Vector2(3560,111.9),
	Vector2(3600,111.8), Vector2(3640,111.3), Vector2(3680,110.5), Vector2(3720,110.2), Vector2(3760,110), Vector2(3800,108.2),
	Vector2(3840,104.9), Vector2(3880,101.9), Vector2(3920,99.2), Vector2(3960,96.5), Vector2(4000,94.8), Vector2(4040,94.5),
	Vector2(4080,95.3), Vector2(4120,96.6), Vector2(4160,97.7), Vector2(4200,98.6), Vector2(4240,99.1), Vector2(4280,99.5),
	Vector2(4320,100.5), Vector2(4360,101.9), Vector2(4400,102.8), Vector2(4440,103.2), Vector2(4480,103.4), Vector2(4520,102.4),
	Vector2(4560,100.1), Vector2(4600,98.3), Vector2(4640,97.7), Vector2(4653,97.7)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data: Turn 5 is the hairpin at the end of the back
# straight, and Turn 15 the long right onto the start straight.
const BENDS := [
	[2,6,"TURN 1"], [7,10,"TURN 2"], [11,16,"TURN 3"], [17,22,"TURN 4"],
	[23,29,"TURN 5"], [30,34,"TURN 6"], [35,39,"TURN 7"], [40,45,"TURN 8"],
	[46,51,"TURN 9"], [52,55,"TURN 10"], [56,59,"TURN 11"], [60,65,"TURN 12"],
	[66,72,"TURN 13"], [73,83,"TURN 14"], [85,98,"TURN 15"]
]
const BRAKING := [0, 2, 4, 10, 12]
const Map := preload("res://src/tracks/portimao_map.gd")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, cream, pale grey and the blue
# glass of the Torre VIP.
const FACADES := [Color("#f1efe9"),Color("#e8dcc4"),Color("#cfd0cc"),Color("#6f8fa8")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.281,-0.960)
	land_tint = Color("#535d4c")
	# Typical air temperature at the race, on an autumn afternoon in the Algarve, in °C.
	usual_temp_c = 22.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 4 on the run to the Turn 5 hairpin,
	# Sector 2 ends exiting Turn 11 approaching Turn 12.
	sector_splits = Vector2(bends[3].y+120.0-LINE,bends[10].y+40.0-LINE)/length_m
	# The pit lane runs on the right of the start straight, in front of the pit building. On the
	# map it leaves the road inside Turn 15 and rejoins just before Turn 1; here it runs the length
	# of the straight between them.
	pit_from = -560.0
	pit_to = 250.0
	pit_box_from = -200.0
	pit_side = 1.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber: positive camber at Turn 1, the Turn 5 hairpin, Turn 8,
	# Turn 14, and the sweeping downhill Turn 15 onto the main straight.
	apply_banking([
		[bends[0].x,bends[0].y,3.0],
		[bends[4].x,bends[4].y,3.5],
		[bends[7].x,bends[7].y,3.0],
		[bends[8].x,bends[8].y,2.35],
		[bends[9].x,bends[10].y,1.4],
		[bends[13].x,bends[13].y,2.5],
		[bends[14].x,bends[14].y,4.0]
	],45.0)
	# The sprint ends after the Turn 5 hairpin.
	sprint_finish = bends[4].y+50

func _init() -> void:
	# The circuit sits on rolling Algarve hills: dry grass and scrub that rise and fall with the
	# road and on into Mediterranean hillside slopes beyond it.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 50.0
	upland_rise = 0.0
	upland_reach = Vector2(55.0,240.0)
	upland_grade = 0.3
	upland_seed = 2008
	# Dry Algarve golden-olive scrub hillsides and Portuguese red-and-white kerbs.
	grass_color = Color("#968963")
	verge_color = Color("#757c4e")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#c8322b")

# Outside run-off at Turn 1, Turn 3, Turn 4, Turn 5, Turn 8, Turns 10-11, and Turns 13-15.
func has_outside_runoff(s: float) -> bool:
	for i in [0,2,3,4,7,9,10,12,13,14]:
		if s>=bends[i].x-14 and s<=bends[i].y+10: return true
	return false

# Real-life Portimão mixes wide paved tarmac run-off (T1, T3, T5, T11, T13, T14/T15) with
# gravel traps at outer T4, T8 and T10.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0,2,4,10,12,13,14]:
		if at>=bends[i].x-16 and at<=bends[i].y+12: return true
	return false

func runoff_color_at(s: float) -> Color:
	if not runoff_paved_at(s): return GRAVEL
	return Color("#347751") if s<bends[4].y+12 else Color("#53565a")

# Bake pasture, dry grass and exposed cuts into the existing DEM grid.
func hill_colours(vertices: PackedVector3Array, normals: PackedVector3Array) -> PackedColorArray:
	var result := PackedColorArray()
	for i in vertices.size():
		var p := flat(vertices[i])/plan_scale
		var field := sin(p.x*0.026+sin(p.y*0.044))+cos(p.y*0.036-p.x*0.011)
		var tint := Color("#fff3d9").lerp(Color("#92b193"),smoothstep(-0.7,1.4,field))
		var cut := smoothstep(0.008,0.05,1.0-normals[i].y)
		tint = tint.lerp(Color("#e6a47f").lerp(Color("#c6bbbd"),smoothstep(0.5,1.0,cut)),cut)
		# Paddock apron and open parking behind Principal.
		if Rect2(42,-60,65,365).has_point(p) or Rect2(-210,-48,143,335).has_point(p):
			tint = Color("#929cac")
		result.append(tint)
	return result

# Inside the lap the ground is mostly paved run-off, service roads and grass. The pines there
# stand in the groves the satellite photo and OpenStreetMap (Map.TREES) show, in plan metres:
# round the Torre VIP and up to Turn 4, along the road inside Turn 9, inside Turns 9 and 10,
# inside Turns 12 and 13, inside Turn 15, and between Turns 3 and 4.
const INFIELD := [Rect2(-215,-490,615,890),Rect2(0,390,450,420)]
const PINE_GROVES := [Rect2(165,-130,75,265),Rect2(185,-290,45,70),Rect2(200,225,55,100),Rect2(250,215,60,55),
	Rect2(280,425,70,50),Rect2(405,415,50,45),Rect2(150,630,60,50),Rect2(350,-380,85,120)]
const GROVE_CHANCE := 0.55

func tree_excluded(s: float, side: float) -> bool:
	for j in [7,10]:
		if s>bends[j].x-36 and s<bends[j].y+134: return true
	return super(s,side)

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	if in_building(at,4.0) or in_pits(location,6.0) or Dressing.in_crowd(crowd_ground,at): return false
	var p := at/plan_scale
	for area: Rect2 in INFIELD:
		if not area.has_point(p): continue
		for grove: Rect2 in PINE_GROVES:
			if grove.has_point(p): return true
		return false
	return true

const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const STAND_RED := Color("#b62c29")
const STAND_BLUE := Color("#284769")

func build_scenery() -> void:
	build_start_bridge("P O R T I M Ã O")
	build_corner_boards(BENDS,BRAKING)
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	build_pit_garages(STAND_RED)
	# The covered Main Grandstand, A. Leave the FIVE restaurant and pit-exit pavilion clear.
	Tribune.new(STAND_RED).build(self,"Principal",-238,125,-21,31,10,Color("#d7d9d6"),5.0)
	build_stands()
	# The screen faces the First Corner stand from across the road, on the pit-exit side.
	build_big_screen(bends[0].x-115.0,34.0)
	build_landmarks()
	build_dressing()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2008
	tree_mix = {"stone_pine":0.44,"broadleaf":0.32,"bush":0.24}
	for grove: Rect2 in PINE_GROVES:
		thick_woods.append([Rect2(grove.position*plan_scale,grove.size*plan_scale),GROVE_CHANCE])
	build_forest(rng,620)

# The open stands B to I on their mapped outlines (Map.STANDS), in one draw surface, with the
# outlines kept free of trees and the bays of other scenery. One crowd sound for each stand.
func build_stands() -> void:
	var open := Terraces.new(self,Tribune.new(STAND_RED).mat,Tribune.CONCRETE)
	for stand: Array in Map.STANDS:
		var points: Array = stand[1]
		var sections := []
		var front := PackedVector2Array()
		var rear := PackedVector2Array()
		for i in range(0,points.size(),4):
			sections.append(points.slice(i,i+4))
			front.append(Vector2(points[i],points[i+1])*plan_scale)
			rear.append(Vector2(points[i+2],points[i+3])*plan_scale)
		open.bank(sections)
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

# Race-weekend dressing (dressing.gd): fans standing on the general admission meadows the 2027
# Formula 1 map shows (Map.GENERAL_ADMISSION), outside Turns 10 to 14 and outside the exit of
# Turn 15, in pieces of up to 160 m so that each piece's crowd is heard.
const Dressing := preload("res://src/tracks/dressing.gd")
const GENERAL_ADMISSION_LAPS := [[2690.0,3500.0],[3935.0,4155.0]]
const GENERAL_ADMISSION_REACH := 125.0
var crowd_ground: Array = []
var admission: Array[PackedVector2Array] = []
func build_dressing() -> void:
	for area: Array in Map.GENERAL_ADMISSION:
		var outline := PackedVector2Array()
		for i in range(0,area.size(),2): outline.append(Vector2(area[i],area[i+1])*plan_scale)
		admission.append(outline)
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2009
	for laps: Array in GENERAL_ADMISSION_LAPS:
		var s: float = laps[0]
		while s<laps[1]:
			var to := minf(s+160.0,laps[1])
			var slope := dressing.hillside_crowd(LINE+s,LINE+to,-1.0,rng,on_admission,GENERAL_ADMISSION_REACH,2)
			if not slope.is_empty(): crowd_ground.append(slope)
			s = to
	# trackside.gd puts spectators at every braking corner where their ground is free; here they
	# would stand in the gravel of Turns 7 and 10 and on the grass outside Turn 1, where the map
	# has none. A small patch at the back of that ground is taken.
	for bend in bends:
		for side: float in [-1.0,1.0]:
			taken_ground.append(Rect2(flat(road(bend.x-70.0,side*(BARRIER+20.0))),Vector2.ZERO).grow(0.5))

func on_admission(at: Vector3) -> bool:
	for outline in admission:
		if Geometry2D.is_point_in_polygon(flat(at),outline): return true
	return false

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_s := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Match the top of each extrusion on the stepped pit building and VIP tower.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(skin)
	for n in 7:
		var points: Array = Map.FOOTPRINTS[n][3]
		var top := -INF
		var rim := PackedVector3Array()
		for j in range(0,points.size(),2):
			var at := Vector3(points[j],0,points[j+1])*plan_scale
			top = maxf(top,forest_floor(at).y+Map.FOOTPRINTS[n][0])
			rim.append(at)
		if n<6:
			for strip in [[-5.4,0.55,1.6,Color("#b9bdb8")],[-3.2,3.8,0.8,STAND_BLUE],[-1.0,0.55,2.5,Color("#d9dbd9")]]:
				var mid := Vector3(PIT_BUILDING_GAP,top+strip[0],(rim[0].z+rim[1].z)*0.5)
				scenery.add_box(Vector3(strip[2],strip[1],absf(rim[0].z-rim[1].z)),Transform3D(Basis.IDENTITY,mid),paint,flat_s,false,strip[3])
			continue
		var centre := Vector3(205.3*plan_scale,top,60.1*plan_scale)
		for j in rim.size():
			var a := rim[j]+Vector3.UP*top
			var b := rim[(j+1)%rim.size()]+Vector3.UP*top
			for level: float in [-12.0,-8.0,-4.0,0.0]:
				var l := centre.lerp(a,1.035)+Vector3.UP*level
				var r := centre.lerp(b,1.035)+Vector3.UP*level
				Tribune.panel(st,l,r,r+Vector3.UP*0.55,l+Vector3.UP*0.55,Color("#e4e0d6"))
				Tribune.panel(st,l,r,b+Vector3.UP*level,a+Vector3.UP*level,Color("#868f96"))
				if level==0:
					var up := Vector3.UP*0.55
					Tribune.panel(st,l+up,r+up,centre.lerp(b,0.92)+up,centre.lerp(a,0.92)+up,Color("#b9b9ad"))
	var crown := MeshInstance3D.new()
	crown.name = "TorreVIP"
	crown.mesh = st.commit()
	crown.cast_shadow = flat_s
	scenery.add_child(crown)
	# Race Control tower on the inside right of the start/finish straight near pit exit.
	var ts := LINE+101.0
	var tf := forest_floor(road(ts,39.0))
	if clear_of_road(tf,24.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(8.0,15.0,8.0),Transform3D(tb,tf+Vector3.UP*7.5),paint,shade,true,Color("#f1efe9"))
		scenery.add_box(Vector3(10.8,3.4,10.8),Transform3D(tb,tf+Vector3.UP*16.2),paint,shade,false,Color("#3c5a72"))
		scenery.add_box(Vector3(11.4,0.65,11.4),Transform3D(tb,tf+Vector3.UP*18.2),paint,shade,false,STAND_RED)
		scenery.add_box(Vector3(8.4,0.75,8.4),Transform3D(tb,tf+Vector3.UP*10.5),paint,flat_s,false,STAND_BLUE)
	# Overhead pedestrian / sponsor bridges across the start/finish crest and approaching Turn 5.
	for site: Array in [[LINE+190.0,Color("#e6e4dc"),STAND_RED],[bends[4].x-180.0,Color("#394854"),STAND_BLUE]]:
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
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_s,false,stripe_c)

# The hills round the circuit out to about 4 km, from the survey in portimao_relief.gd
# (hill_track.gd build_skirt()).
const Relief := preload("res://src/tracks/portimao_relief.gd")
func relief_data() -> Script:
	return Relief

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Serra de Monchique to the north, with lower ridges towards the coast.
	return [[287,65,"hills",5.5,0.68],[70,245,"hills",1.7,0.42]]
