extends "res://src/tracks/hill_track.gd"

# Autodromo Hermanos Rodriguez, Mexico City: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/mx-1962.geojson
# The mapped trace runs clockwise; build_layout aligns its origin with the race grid.
const LAP_METRES := 4304.0
const POINTS := [
	Vector2(0,0), Vector2(0,-361.39), Vector2(-0.88,-478.48), Vector2(-6.79,-601.12),
	Vector2(-7.63,-660.52), Vector2(-7.29,-814.1), Vector2(-4.75,-1082.03), Vector2(-1.37,-1137.66),
	Vector2(0.98,-1147.41), Vector2(4.49,-1152.88), Vector2(10.86,-1156.3), Vector2(16.95,-1157.78),
	Vector2(83.3,-1156.94), Vector2(88.85,-1158.98), Vector2(93.6,-1162.81), Vector2(104.74,-1192.53),
	Vector2(107.81,-1201.11), Vector2(113.94,-1206.3), Vector2(120.22,-1207.17), Vector2(161.51,-1207.29),
	Vector2(199.05,-1203.72), Vector2(236.17,-1195.11), Vector2(270.03,-1184.14), Vector2(491.29,-1092.03),
	Vector2(738.24,-979.03), Vector2(755.05,-971.94), Vector2(764.59,-972), Vector2(772.15,-974.95),
	Vector2(777.27,-980.11), Vector2(797.73,-1026.79), Vector2(801.32,-1031.63), Vector2(807.95,-1033.19),
	Vector2(814.1,-1030.97), Vector2(821.84,-1024.53), Vector2(893.83,-952.35), Vector2(898.58,-944.86),
	Vector2(900.51,-938.25), Vector2(899.27,-931.83), Vector2(891.95,-915.77), Vector2(886.13,-912.43),
	Vector2(873.68,-910.7), Vector2(580.88,-907.63), Vector2(572.14,-905.89), Vector2(564.4,-901),
	Vector2(558.34,-894.55), Vector2(553.37,-885.07), Vector2(532.8,-838.37), Vector2(520.94,-821.06),
	Vector2(512.87,-810.51), Vector2(496.53,-798.82), Vector2(471.91,-785.34), Vector2(457.73,-773.42),
	Vector2(448.37,-760.79), Vector2(442.25,-747.45), Vector2(437.29,-729.81), Vector2(435.48,-594.13),
	Vector2(432.9,-578.74), Vector2(426.35,-568.51), Vector2(421.78,-563.43), Vector2(415.01,-558.79),
	Vector2(363.99,-534.12), Vector2(354.29,-527.17), Vector2(345.69,-517.18), Vector2(335.68,-493.87),
	Vector2(296.36,-388.14), Vector2(288.4,-358.13), Vector2(284.2,-315.61), Vector2(282.17,20.64),
	Vector2(280.58,27.75), Vector2(276.9,31.97), Vector2(270.61,36.01), Vector2(261.89,37.86),
	Vector2(177.96,55.13), Vector2(120.3,70.02), Vector2(113.93,73.44), Vector2(109.87,78.98),
	Vector2(107.72,86.16), Vector2(109.91,94.65), Vector2(119.57,102.73), Vector2(138.82,112.02),
	Vector2(144.93,118.06), Vector2(149.13,125.63), Vector2(149.96,134.83), Vector2(146.68,145.98),
	Vector2(142.65,159.03), Vector2(140.65,171.28), Vector2(142.24,228.02), Vector2(140.44,237.7),
	Vector2(137.41,242.56), Vector2(131.09,247.15), Vector2(124.46,248.7), Vector2(107.87,247.3),
	Vector2(85.5,242.25), Vector2(66.31,234.22), Vector2(42.92,221.8), Vector2(25.9,205.95),
	Vector2(11.29,184.79), Vector2(2.77,164.69), Vector2(-0.59,144.51), Vector2(-1.05,114.5)
]
# Lap distance and altitude in metres: SRTM 30 m elevation sampled every 20 m along the mapped
# trace through OpenTopoData. SRTM measures roofs and stands as well as the ground, and the
# circuit is nearly flat, so the heights are smoothed over about 300 m and kept every 100 m.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,2235.6), Vector2(100,2235.3), Vector2(200,2235.7), Vector2(300,2236.6), Vector2(400,2237.1), Vector2(500,2236.1),
	Vector2(600,2233.5), Vector2(700,2232.3), Vector2(800,2234.5), Vector2(900,2237.1), Vector2(1000,2236.4), Vector2(1100,2235),
	Vector2(1200,2236.9), Vector2(1300,2237.6), Vector2(1401,2237.3), Vector2(1501,2233.7), Vector2(1601,2233.7), Vector2(1701,2233.1),
	Vector2(1801,2233.2), Vector2(1901,2233.1), Vector2(2001,2234.3), Vector2(2101,2234.3), Vector2(2201,2236.7), Vector2(2301,2237.2),
	Vector2(2401,2235.6), Vector2(2501,2230.5), Vector2(2601,2229.9), Vector2(2701,2233.5), Vector2(2801,2236.1), Vector2(2901,2236.6),
	Vector2(3001,2235.4), Vector2(3101,2235.9), Vector2(3201,2234.7), Vector2(3301,2233.5), Vector2(3401,2233.9), Vector2(3501,2235.7),
	Vector2(3601,2236.7), Vector2(3701,2234.7), Vector2(3801,2234.4), Vector2(3901,2236.5), Vector2(4001,2241), Vector2(4101,2240.9),
	Vector2(4202,2238.5), Vector2(4302,2235.8), Vector2(4304,2235.6)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[7,11,"CURVA 1"], [12,14,"CURVA 2"], [16,18,"CURVA 3"], [25,28,"CURVA 4"],
	[29,32,"CURVA 5"], [34,39,"CURVA 6"], [41,45,"ESES 7"], [46,49,"ESES 8"],
	[50,54,"ESES 9"], [55,59,"ESES 10"], [60,66,"ESES 11"], [67,70,"ESTADIO 12"],
	[73,78,"HORQUILLA 13"], [79,82,"CURVA 14"], [83,85,"CURVA 15"], [86,90,"CURVA 16"],
	[91,98,"MANSELL 17"]
]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.991,0.135)
	land_tint = Color("#6d6a55")
	city_tint = Color("#8e8d86")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 21.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Continue the western edge of the park to the Palacio across Churubusco.
	ground_centre.z += 72
	ground_size.z += 144
	# The garages stand in front of the real pit building, which ends 60 m past the line.
	pit_from = -290.0
	pit_to = 240.0
	pit_box_from = -180.0
	# The profile's mean height, about 2235 m, sets the thin air.
	apply_profile(PROFILE,LAP_METRES)
	# The survey starts near Turn 17. The start line lies between Gradas 1 and 2, 230 m past the
	# finish line (71 laps less the 305.354 km race), so pole is 977 m from the turn into T1 and
	# about 830 m from where the cars brake for it.
	var steps := roundi((bends[0].x-grid_station(5)-977.0)/STEP)
	var n := centres.size()-1
	var old_centres := centres.duplicate()
	var old_headings := headings.duplicate()
	for i in range(n+1):
		centres[i] = old_centres[(i+steps)%n]
		headings[i] = old_headings[(i+steps)%n]
	for i in range(bends.size()): bends[i] -= Vector2.ONE*steps*STEP
	# Keep the long run to T1 nearly flat. Give the Esses a shallow
	# alternating crossfall, easing to level inside the stadium.
	apply_banking([
		[bends[6].x,bends[6].y,1.4],[bends[7].x,bends[7].y,1.6],
		[bends[8].x,bends[8].y,1.4],[bends[9].x,bends[9].y,1.5],
		[bends[16].x,bends[16].y,2.1]
	],24.0)
	# FIA circuit map locates S1 before Turn 4 and S2 before Turn 12.
	sector_splits = Vector2(bends[3].x-136.0-LINE,bends[11].x-242.0-LINE)/length_m
	# The sprint ends after the first three corners.
	sprint_finish = bends[2].y+50

func _init() -> void:
	# Dry highland grass in the park that rises and falls with the road, with low rises away from
	# it, rather than a plain far below it.
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 44.0
	upland_rise = 6.0
	upland_reach = Vector2(60.0,240.0)
	upland_seed = 1962
	grass_color = Color("#878e58")
	verge_color = Color("#799253")
	curb_dark = Color("#cb352c")

# FIA 2026 competition notes, section 19. Paint shares the road batches.
func build_road() -> void:
	for index: int in [1,4]:
		var bend := bends[index]
		var side := -outside_of(bend)
		var middle := (bend.x+bend.y)*0.5
		for i in range(-3,3):
			var s := middle+i*STEP
			ribbon(s,s+STEP,side*(half_width-0.38),side*(half_width-0.18),0.022,Color("#f2f0d8"))
	for index: int in [7,10,11,13,16]:
		var bend := bends[index]
		var exit := index in [11,16]
		var side := outside_of(bend)*(1.0 if exit else -1.0)
		var start := bend.y-4 if exit else bend.x-4
		for i in 10:
			var s := start+i*STEP
			ribbon(s,s+STEP,side*half_width,side*(half_width+0.22),0.034,Color("#277ccc"),Pavement.KERB)
	for i in 4:
		var s := bends[8].y-4+i*STEP
		ribbon(s,s+STEP,-half_width-1.0,-half_width-0.2,0.034,Color("#25272a"),Pavement.KERB)
		ribbon(s,s+STEP,-half_width-0.2,-half_width,0.034,Color("#f3ca35"),Pavement.KERB)
	super.build_road()

# The T4 escape route rejoins on asphalt. Use the same station test for grip and paint.
func runoff_paved_at(s: float) -> bool:
	return s>=bends[3].x-14 and s<=bends[3].y+12

func has_outside_runoff(s: float) -> bool:
	# Runoff on the outside of the braking zones at the end of the long straights.
	for i in [0, 3, 5, 11]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	if s<LINE+300 or s>length_m-200 or in_landmark_zone(s,side): return true
	# The stadium section is open ground inside its stands.
	return s>bends[11].x-40 and s<bends[15].y+40

const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
var seating: Array[Rect2] = []

# Plan metres from © OpenStreetMap contributors (ODbL) and the promoter's 2026 circuit map. The
# two hooked GNP stands (377679562 and 1315400018) leave the T16 exit open. Each bank's sections
# run from right to left as seen from its seats; the other way the seats are lit from below.
func build_stands() -> void:
	var atlas := Tribune.new(STAND_GREEN)
	# Gradas 15 and 14. Their orange roof, new in 2024, leaves the front rows open.
	var foro := Terraces.new(self,atlas.mat,Color("#405263"))
	foro.roof_tint = Color("#c98455")
	foro.roof_reach = 0.8
	# Their backs face the Peraltada, so they show their floors, concourse glazing and roof edge.
	foro.back_detail = true
	foro.bank([[120,180,120,214],[98,180,88,214],[90,180,65,207],[86,178,52,186],[78,126,44,130],
		[71,73,36,78]],true,0.61,true)
	foro.bank([[207,71,243,75],[201,124,236,127],[195,176,230,183],
		[192,179,217,205],[184,179,194,212],[164,179,164,213]],true,0.61,true)
	foro.finish("EstadioGNP")
	# Balcony fascia and railings on the two opposing GNP banks. Break
	# at the gaps in the south stand where the road leaves the stadium.
	var paint := material(Color.WHITE)
	for pair: Array in [[Vector2(71,73),Vector2(78,126)],[Vector2(78,126),Vector2(86,178)],
			[Vector2(207,71),Vector2(201,124)],[Vector2(201,124),Vector2(195,176)]]:
		var a := forest_floor(plan_point(pair[0]))
		var b := forest_floor(plan_point(pair[1]))
		var along := (b-a).normalized()
		var frame := Basis.looking_at(along,Vector3.UP)
		var centre := (a+b)*0.5+Vector3.UP*1.3
		var length := a.distance_to(b)
		scenery.add_box(Vector3(0.3,1.2,length),Transform3D(frame,centre),paint,0,false,Color("#204b48"))
		for k in range(8):
			var p := centre+along*length*((k+0.5)/8.0-0.5)
			scenery.add_box(Vector3(0.38,0.28,length/8.0),Transform3D(frame,p+Vector3.UP*0.47),paint,0,false,[STAND_GREEN,Color.WHITE,Color("#c44841")][k%3])
			scenery.add_box(Vector3(0.07,0.92,0.07),Transform3D(frame,p+Vector3.UP*1.03),paint,0,false,Color("#a9afaa"))
		scenery.add_box(Vector3(0.07,0.07,length),Transform3D(frame,centre+Vector3.UP*1.47),paint,0,false,Color("#bdc0bb"))
	# Gradas 1 and 2, with the hospitality stands at either end.
	var main := Terraces.new(self,atlas.mat,STAND_GREEN)
	main.bank([[-28,98,-40,98],[-27,44,-39,44]],true)
	main.bank([[-29,29,-46,29],[-28,-59,-45,-59],[-27,-148,-44,-148]],true)
	main.bank([[-27,-162,-44,-162],[-26,-252,-43,-252]],true)
	main.bank([[-24,-266,-42,-266],[-24,-366,-42,-366]],true)
	# The low stands round the outside of Turn 17, the old Peraltada.
	main.bank([[17,224,9,232],[9,215,1,222],[-4,196,-14,201],[-9,185,-19,190],[-17,163,-27,166],
		[-19,152,-30,154],[-22,130,-33,131],[-23,104,-34,104]])
	main.finish("Recta")
	var east := Terraces.new(self,atlas.mat,STAND_RED)
	# 2A, halfway down the main straight.
	east.bank([[-29,-605,-43,-605],[-30,-694,-44,-694],[-31,-783,-45,-783]])
	# 3A and 3 in the Turn 1 braking zone, then 4 and 5 round the back of its run-off.
	east.bank([[-27,-1049,-45,-1049],[-26,-1090,-44,-1090]])
	east.bank([[-26,-1105,-44,-1104],[-18,-1176,-37,-1173]])
	east.bank([[-13,-1180,-36,-1181],[1,-1248,-21,-1250]])
	east.bank([[8,-1251,6,-1272],[79,-1251,77,-1273]])
	# 6 and 6B outside Turn 3, and 5A across the road inside the first three corners.
	east.bank([[95,-1252,99,-1272],[176,-1232,181,-1252]])
	east.bank([[183,-1233,186,-1246],[228,-1221,232,-1234]])
	east.bank([[111,-1136,112,-1122],[64,-1125,65,-1111]])
	east.bank([[186,-1180,194,-1165],[114,-1137,121,-1122]])
	# 6A between Turns 3 and 4.
	east.bank([[448,-1137,455,-1156],[566,-1090,573,-1109]])
	# 8 and 9 back to back inside Turn 4, and 7 outside it.
	east.bank([[678,-981,672,-967],[606,-1014,600,-1000]])
	east.bank([[627,-932,625,-948],[676,-931,675,-947]])
	east.bank([[763,-1009,747,-1017],[794,-1077,778,-1085]])
	# 10 and 11 round the outside of Turn 6, and 12 beyond them.
	east.bank([[924,-951,942,-952],[922,-902,940,-898],[862,-880,866,-862],[782,-883,782,-864]])
	east.bank([[768,-883,768,-862],[697,-883,697,-862]])
	# The stands inside Turns 7 to 11, which the 2026 map leaves without numbers.
	east.bank([[488,-851,476,-860],[523,-908,511,-918]])
	east.bank([[411,-671,395,-671],[412,-731,396,-731]])
	east.bank([[346,-550,339,-564],[400,-577,393,-591]])
	east.bank([[293,-462,278,-467],[311,-520,296,-525]])
	east.bank([[264,-369,249,-374],[289,-453,274,-458]])
	east.finish("Gradas")
	# The covered hospitality stand between Turns 5 and 6.
	var lounge := Terraces.new(self,atlas.mat,Color("#d9dce2"))
	lounge.bank([[815,-1062,828,-1075],[863,-1012,876,-1025],[911,-961,925,-975]],true)
	lounge.finish("Turn6Lounge")
	for group in [foro,main,east,lounge]: seating.append_array(group.bays)
	for p: Vector2 in [Vector2(77,128),Vector2(204,128),Vector2(99,187),Vector2(183,186),Vector2(-33,-218),Vector2(-18,160),Vector2(-36,-694),
			Vector2(-30,-1140),Vector2(43,-1260),Vector2(150,-1245),Vector2(150,-1155),Vector2(514,-1120),
			Vector2(650,-965),Vector2(775,-1045),Vector2(921,-935),Vector2(770,-873)]:
		crowd_spots.append(forest_floor(plan_point(p))+Vector3.UP*5)

# Paddock and sports halls, including the aquatic pavilion and pelota courts.
func build_sports_park() -> void:
	var paint := material(Color.WHITE)
	var off := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for site: Array in [[41,-84,26,300,10,0.01],[550,-724,111,41,12,-0.14],
			[617,-616,87,39,10,-0.14],[348,-314,65,114,12,0.0],
			[603,-802,84,86,10,-0.14],[690,-756,62,61,9,-0.14],[312,2,26,57,7,0.0]]:
		var centre := forest_floor(plan_point(Vector2(site[0],site[1])))
		var basis := Basis(Vector3.UP,site[5])
		var w: float = site[2]
		var d: float = site[3]
		var h: float = site[4]
		var paddock: bool = site[0]==41
		var trim := Color("#a34336") if paddock else Color("#788b98")
		for part: Array in [[Vector3(w,h+1,d),h*0.5-2.5,Color("#c8c4b7")],
				[Vector3(w+0.3,2,d+0.3),h-1,Color("#394e61")],
				[Vector3(w+2,0.6,d+1),h+0.3,trim]]:
			scenery.add_box(part[0],Transform3D(basis,centre+Vector3.UP*part[1]),paint,off,false,part[2])
		if not paddock: hall_facade(centre,basis,w,d,h,paint)
		if paddock:
			# Recessed service bays and a continuous track-facing balcony.
			for j in 24:
				var origin := centre+basis*Vector3(-w*0.5-0.1,2.5,j*12.4-143)
				scenery.add_box(Vector3(0.3,6.5,10.9),Transform3D(basis,origin),paint,off,false,Color("#495960"))
			scenery.add_box(Vector3(2,0.45,d),Transform3D(basis,centre+basis*Vector3(-w*0.5,6,0)),paint,off,false,trim)
		seating.append(Rect2(Vector2(centre.x,centre.z)-Vector2(w,d)*0.5,Vector2(w,d)).grow(10))
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	build_ballpark(roof)
	lay_ground(roof,LAKE_BED,2,func(_at: Vector2) -> Color: return Color("#937f5c"))
	build_pitches(roof)
	var shell := MeshInstance3D.new()
	shell.name = "CiudadDeportiva"
	shell.mesh = roof.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shell.material_override = mat
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(shell)
	for area: Rect2 in [Rect2(8,-1106,278,250),Rect2(28,23,248,222)]:
		seating.append(Rect2(area.position*plan_scale,area.size*plan_scale))
	taken_ground.append_array(seating)

# Bands of glazing round a sports hall, split by mullions, a coloured stripe under its fascia, a
# pale coping round the roof and plant boxes on it. The hall's wall rises to h-2 metres above
# centre, w wide and d deep. A box through the whole hall shows as a mullion on both faces.
func hall_facade(centre: Vector3, basis: Basis, w: float, d: float, h: float, paint: Material) -> void:
	var off := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass := Color("#46606f")
	var frame := Color("#d9d6cc")
	var bands: Array[float] = [2.2]
	if h>=10.0: bands.append(h-5.6)
	for y in bands:
		scenery.add_box(Vector3(w+0.2,1.5,d+0.2),Transform3D(basis,centre+Vector3.UP*y),paint,off,false,glass,false,SPREAD_CELL)
		for k in range(1,floori(w/4.5)):
			var x := -w*0.5+k*w/floorf(w/4.5)
			scenery.add_box(Vector3(0.35,1.6,d+0.3),Transform3D(basis,centre+basis*Vector3(x,y,0)),paint,off,false,frame,false,SPREAD_CELL)
		for k in range(1,floori(d/4.5)):
			var z := -d*0.5+k*d/floorf(d/4.5)
			scenery.add_box(Vector3(w+0.3,1.6,0.35),Transform3D(basis,centre+basis*Vector3(0,y,z)),paint,off,false,frame,false,SPREAD_CELL)
	scenery.add_box(Vector3(w+0.36,0.45,d+0.36),Transform3D(basis,centre+Vector3.UP*(h-2.3)),paint,off,false,Color("#2f7fb5"),false,SPREAD_CELL)
	for side: float in [-1.0,1.0]:
		scenery.add_box(Vector3(w+2.5,0.5,0.6),Transform3D(basis,centre+basis*Vector3(0,h+0.75,side*(d*0.5+0.5))),paint,off,false,Color("#e8e6df"),false,SPREAD_CELL)
		scenery.add_box(Vector3(0.6,0.5,d+1.6),Transform3D(basis,centre+basis*Vector3(side*(w*0.5+1.0),h+0.75,0)),paint,off,false,Color("#e8e6df"),false,SPREAD_CELL)
	for k in range(maxi(1,floori(w*d/1500.0))):
		var at := Vector3((k%3-1)*w*0.25,h+1.5,(floori(k/3.0)%2-0.5)*d*0.35)
		scenery.add_box(Vector3(6.2,1.8,3.2),Transform3D(basis,centre+basis*at),paint,off,false,Color("#a7adb1"),false,SPREAD_CELL)

# Estadio Alfredo Harp Helú (OSM 827822088 and its parts), inside Turns 1 to 3. The edge of the
# field, behind home plate first:
const HOME_PLATE := Vector2(137,-960)
const BALLFIELD: PackedVector2Array = [Vector2(125,-959),Vector2(130,-952),Vector2(136,-949),Vector2(165,-945),
	Vector2(206,-940),Vector2(219,-949),Vector2(236,-947),Vector2(246,-964),Vector2(252,-992),Vector2(247,-1021),
	Vector2(229,-1049),Vector2(203,-1064),Vector2(176,-1069),Vector2(149,-1063),Vector2(145,-1044),
	Vector2(133,-1036),Vector2(128,-996),Vector2(125,-970)]
# The outline of the white trident roof with each point's height in metres: high at the points
# over the concourse, lower in the folds between them.
const TRIDENT := [[228,-924,22],[164,-876,28],[155,-869,28],[143,-886,18],[127,-874,28],[115,-890,18],[98,-878,28],
	[87,-893,18],[39,-858,30],[16,-862,32],[16,-891,32],[59,-926,18],[47,-942,28],[63,-954,18],[51,-970,28],
	[66,-982,18],[52,-1001,28],[129,-1061,22],[113,-939,20]]
# The infield lake, dry and bare (Esri World Imagery).
const LAKE_BED: PackedVector2Array = [Vector2(30,-455),Vector2(24,-618),Vector2(205,-634),Vector2(312,-618),
	Vector2(318,-570),Vector2(270,-530),Vector2(225,-458)]

func build_ballpark(st: SurfaceTool) -> void:
	lay_ground(st,BALLFIELD,4,ballfield_colour)
	var bowl := Terraces.new(self,Tribune.new(STAND_RED).mat,Color("#913f36"))
	bowl.bank([[235,-938,232,-928],[206,-938,203,-913],[165,-943,163,-916],[136,-947,125,-924],[124,-957,104,-944],
		[123,-970,101,-956],[126,-996,104,-1000],[131,-1036,109,-1042]],false,0.42)
	# The outfield terrace.
	bowl.bank([[151,-1067,151,-1083],[176,-1073,168,-1101],[204,-1068,206,-1097],[231,-1052,246,-1077],
		[250,-1022,276,-1032],[255,-992,283,-1003],[250,-964,275,-960]],false,0.3)
	bowl.finish("HarpHelu")
	var plan := PackedVector2Array()
	var tops: Array[Vector3] = []
	var base := forest_floor(plan_point(HOME_PLATE)).y
	for p: Array in TRIDENT:
		plan.append(Vector2(p[0],p[1]))
		tops.append(plan_point(plan[-1])+Vector3.UP*(base+p[2]))
	var faces := Geometry2D.triangulate_polygon(plan)
	for i in range(0,faces.size(),3):
		var a := tops[faces[i]]
		var b := tops[faces[i+1]]
		var c := tops[faces[i+2]]
		Tribune.panel(st,a,b,c,c,Color.WHITE if i%2 else Color("#dde4e8"))
	for i in tops.size():
		var a := tops[i]
		var b := tops[(i+1)%tops.size()]
		Tribune.panel(st,a,b,b-Vector3.UP*1.2,a-Vector3.UP*1.2,Color("#b6c6cf"))
		# A mast under each point of the roof.
		if TRIDENT[i][2]<28: continue
		var foot := forest_floor(a)-Vector3.UP
		for arm: Vector3 in [Vector3(0.5,0,0),Vector3(0,0,0.5)]:
			Tribune.panel(st,a-arm,a+arm,foot+arm,foot-arm,Color("#d6dce0"))

# Grass in mown stripes, with a dirt infield, mound, plate and warning track.
func ballfield_colour(at: Vector2) -> Color:
	var dirt := Color("#a9693f")
	var first := (at-HOME_PLATE).dot(Vector2(0.993,0.118))
	var third := (at-HOME_PLATE).dot(Vector2(0.118,-0.993))
	var mound := Vector2(first-13.0,third-13.0).length()
	if Vector2(first,third).length()<4.0 or mound<2.8: return dirt
	if mound<29.0 and minf(first,third)>-2.0 and not (minf(first,third)>2.5 and maxf(first,third)<24.5): return dirt
	for i in BALLFIELD.size():
		if Geometry2D.get_closest_point_to_segment(at,BALLFIELD[i],BALLFIELD[(i+1)%BALLFIELD.size()]).distance_to(at)<4.5: return dirt
	return Color("#3f8f3c") if posmod(floori((first+third)/9.0),2) else Color("#4a9c45")

# Paints the ground inside a plan outline, on the terrain's own triangles so it follows the
# slope: each terrain cell is split parts times each way, and colour gives each piece its colour.
func lay_ground(st: SurfaceTool, outline: PackedVector2Array, parts: int, colour: Callable) -> void:
	var step := grid_spacing/parts
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for p in outline: bounds = bounds.expand(p)
	var low := Vector2i(((bounds.position*plan_scale-hill_origin)/step).floor())
	var high := Vector2i(((bounds.end*plan_scale-hill_origin)/step).ceil())
	for x in range(low.x,high.x):
		for z in range(low.y,high.y):
			var corner := hill_origin+Vector2(x,z)*step
			var at := (corner+Vector2.ONE*step*0.5)/plan_scale
			if not Geometry2D.is_point_in_polygon(at,outline): continue
			var points: Array[Vector3] = []
			for offset: Vector2 in [Vector2(step,0),Vector2.ZERO,Vector2(0,step),Vector2(step,step)]:
				points.append(forest_floor(Vector3(corner.x+offset.x,0,corner.y+offset.y))+Vector3.UP*0.08)
			Tribune.panel(st,points[0],points[1],points[2],points[3],colour.call(at))

# The football pitches north of the straight and inside the opening sector
# use the same triangle diagonal as the terrain so they follow the ground.
func build_pitches(st: SurfaceTool) -> void:
	for centre: Vector2 in [Vector2(-80,-307),Vector2(-80,-410),Vector2(-80,-515),
			Vector2(-80,-622),Vector2(-80,-690),Vector2(-80,-754),Vector2(77,-744),
			Vector2(303,-725),Vector2(354,-939),Vector2(354,-1001),Vector2(354,-1069),
			Vector2(450,-936),Vector2(450,-1000)]:
		var cell := Vector2i(((centre*plan_scale-hill_origin)/grid_spacing).round())
		var corner := hill_origin+Vector2(cell-Vector2i(3,2))*grid_spacing
		seating.append(Rect2(corner,Vector2(6,4)*grid_spacing).grow(5))
		for x in range(cell.x-3,cell.x+3):
			for z in range(cell.y-2,cell.y+2):
				var a := hill_vertex(x,z)+Vector3.UP*0.08
				var b := hill_vertex(x+1,z)+Vector3.UP*0.08
				var c := hill_vertex(x,z+1)+Vector3.UP*0.08
				var d := hill_vertex(x+1,z+1)+Vector3.UP*0.08
				Tribune.panel(st,b,a,c,d,Color("#478351") if x%2 else Color("#508a56"))
				if x==cell.x:
					var lift := Vector3.UP*0.05
					Tribune.panel(st,a+lift,b.lerp(a,0.96)+lift,d.lerp(c,0.96)+lift,c+lift,Color("#dddcc6"))

func build_scenery() -> void:
	build_start_bridge("C I U D A D   D E   M E X I C O")
	build_corner_boards(BENDS,[0, 3, 5, 11])
	# Pit garages on the right of the start straight and a grandstand on the left.
	build_pit_garages(Color("#1f7a4d"))
	build_stands()
	build_sports_park()
	build_palacio()
	build_dressing()
	build_fan_zones()
	gather_boxes(self); var belts := Dressing.new(self); belts.mark_taken()
	belts.tree_belts(1986,[Vector2(30.0,50.0),Vector2(70.0,100.0)],{"broadleaf":0.65,"conifer":0.35},tree_allowed,25.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1962
	tree_mix = {"broadleaf":0.6,"conifer":0.25,"palm":0.15}
	build_forest(rng,560)
	# The park south of the back straight and beyond Turn 7 is closed to the public on race days,
	# so trackside.gd keeps its crowds off it.
	for area: Rect2 in CLOSED_PARK: taken_ground.append(Rect2(area.position*plan_scale,area.size*plan_scale))
	for area: Rect2 in PARK_WOODS: thick_woods.append([Rect2(area.position*plan_scale,area.size*plan_scale),0.6])

const CLOSED_PARK: Array[Rect2] = [Rect2(298,-260,130,310),Rect2(450,-884,160,324)]
# The wooded Magdalena Mixhuca park, in plan metres: outside the Esses, outside Turns 10 and 11,
# and on both sides of the back straight. woodland.gd plants it thick (track.gd thick_woods).
const PARK_WOODS: Array[Rect2] = [Rect2(455,-880,265,320),Rect2(330,-560,140,230),Rect2(305,-330,125,385),
	Rect2(150,-330,110,345)]

# Race-weekend fan zones and hospitality on the open grass inside the lap, in plan metres: beside
# the paddock and round the dry lake on the right of the main straight, between the ballpark and
# the pitches, and in front of the ballpark inside Turn 1 (FORECOURT). Each area holds a grid of
# FAN_SPACING metre plots; a plot takes tents, a big screen facing the straight with kiosks, food
# kiosks, service trucks, or containers, in turn.
const FAN_ZONES: Array[Rect2] = [Rect2(40,-455,235,215),Rect2(30,-700,255,62),Rect2(20,-852,240,76)]
# The forecourt lies inside the ballpark's block of seating, so it is checked against its own
# outline: the straight's verge, the edge of the trident roof and the outfield.
const FORECOURT: PackedVector2Array = [Vector2(28,-1004),Vector2(48,-1004),Vector2(100,-1050),Vector2(140,-1080),
	Vector2(140,-1098),Vector2(28,-1098)]
const FAN_SPACING := 36.0
const FAN_HALF := 13.0
# Pieces spread thin over the park, the fan zones and the hall facades, are drawn in SPREAD_CELL
# metre squares: a handful of batches in all, where 160 m squares took dozens.
const SPREAD_CELL := 1600.0

# Dressing whose boxes all join one batch: every piece uses the box shaded toward its foot, is
# drawn at any distance and is left out with Low graphics, in SPREAD_CELL squares.
class FanDressing extends "res://src/tracks/dressing.gd":
	func put(place: Transform3D, at: Vector3, size: Vector3, tint: Color, _grounded := false, _extra := false) -> void:
		track.scenery.add(track.scenery.low_box,place*Transform3D(Basis.from_scale(size),at),paint,
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON,tint,0.0,0.0,true,cell)
const CONTAINERS := [Color("#b5472f"),Color("#2f5f8a"),Color("#3f7d52"),Color("#8a9194"),Color("#d08a2e"),Color("#e2ded3")]
const CANOPIES := [Color("#c8423a"),Color("#f2c230"),Color("#2f5f8a"),Color("#3f7d52"),Color("#e07b39"),Color("#f2efe6")]

func build_fan_zones() -> void:
	gather_boxes(self)
	var dressing := FanDressing.new(self)
	dressing.mark_taken()
	dressing.cell = SPREAD_CELL
	var random := RandomNumberGenerator.new()
	random.seed = 2026
	var forecourt := Rect2(FORECOURT[0],Vector2.ZERO)
	for p in FORECOURT: forecourt = forecourt.expand(p)
	var areas: Array[Rect2] = FAN_ZONES.duplicate()
	areas.append(forecourt)
	var built := 0
	var forecourt_built := 0
	for area in areas:
		# The forecourt is narrow, so it takes smaller plots, a big screen first.
		var inside_ballpark := area==forecourt
		var spacing := 24.0 if inside_ballpark else FAN_SPACING
		var size := 10.0 if inside_ballpark else FAN_HALF
		var half := size/plan_scale
		var columns := maxi(1,floori(area.size.x/spacing))
		var rows := maxi(1,floori(area.size.y/spacing))
		for row in rows:
			for column in columns:
				var at := area.position+area.size*Vector2((column+0.5)/columns,(row+0.5)/rows)
				at += Vector2(random.randf_range(-4,4),random.randf_range(-4,4))
				if random.randf()<0.15: continue
				var clear := true
				for corner: Vector2 in [at,at+Vector2(-half,-half),at+Vector2(half,-half),at+Vector2(-half,half),at+Vector2(half,half)]:
					if Geometry2D.is_point_in_polygon(corner,LAKE_BED) or (inside_ballpark and not Geometry2D.is_point_in_polygon(corner,FORECOURT)):
						clear = false
				var here := plan_point(at)
				if not clear or not clear_of_road(here,BARRIER+16.0) or in_pits(here,30.0): continue
				var floor_at := forest_floor(here)
				if absf(forest_floor(here+Vector3(12,0,0)).y-floor_at.y)>1.6 or absf(forest_floor(here+Vector3(0,0,12)).y-floor_at.y)>1.6: continue
				var kind: int = [2,0,5,4][forecourt_built%4] if inside_ballpark else built%6
				# Big screens face the main straight, to the west; the rest lie either way.
				var yaw := 0.0 if kind==2 else random.randi_range(0,1)*PI*0.5
				var place := Transform3D(Basis(Vector3.UP,yaw),floor_at)
				if not inside_ballpark and not dressing.room_for(place.origin,Vector2(size,size),place.basis): continue
				dressing.claim(place,Vector2(size,size))
				if inside_ballpark: forecourt_built += 1
				match kind:
					0, 3: dressing.hospitality(place)
					1: containers(dressing,place,random)
					2: fan_screen(dressing,place,random)
					4: service_trucks(dressing,place,random)
					5:
						for k in 6:
							kiosk(dressing,place,Vector3((k%2)*9.0-4.5,0,floori(k/2.0)*7.0-7.0),CANOPIES[random.randi_range(0,CANOPIES.size()-1)])
				built += 1

# A pop-up food or merchandise kiosk under a coloured canopy, at a point in place's frame.
func kiosk(dressing: Dressing, place: Transform3D, at: Vector3, canopy: Color) -> void:
	var spot := Transform3D(place.basis,forest_floor(place*at))
	dressing.put(spot,Vector3(0,1.1,0),Vector3(3.0,2.2,3.0),Color("#efece3"),true,true)
	dressing.put(spot,Vector3(0,2.45,0),Vector3(3.5,0.3,3.5),canopy,false,true)

# A big video screen on two legs facing the main straight (-X), with kiosks in front of it.
func fan_screen(dressing: Dressing, place: Transform3D, random: RandomNumberGenerator) -> void:
	for z: float in [-4.5,4.5]:
		dressing.put(place,Vector3(0,3.0,z),Vector3(0.6,6.0,0.6),Color("#4b5259"),true,true)
	dressing.put(place,Vector3(0,8.4,0),Vector3(0.8,8.4,14.0),Color("#2b3036"),false,true)
	dressing.put(place,Vector3(-0.42,4.75,0),Vector3(0.05,0.8,12.6),Color("#c8102e"),false,true)
	scenery.add_box(Vector3(0.2,7.0,12.6),place*Transform3D(Basis.IDENTITY,Vector3(-0.45,8.6,0)),
		night_material(Color("#1d3550"),Color("#3d79b0")),GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color.WHITE,true,SPREAD_CELL)
	for z: float in [-7.0,0.0,7.0]:
		kiosk(dressing,place,Vector3(-9.0,0,z),CANOPIES[random.randi_range(0,CANOPIES.size()-1)])

# Shipping containers in two rows, some stacked two high, with a generator.
func containers(dressing: Dressing, place: Transform3D, random: RandomNumberGenerator) -> void:
	for k in 8:
		var spot := Transform3D(place.basis,forest_floor(place*Vector3(floori(k/4.0)*8.0-4.0,0,(k%4)*2.9-4.35)))
		dressing.put(spot,Vector3(0,1.3,0),Vector3(6.06,2.6,2.44),CONTAINERS[random.randi_range(0,CONTAINERS.size()-1)],true,true)
		if random.randf()<0.3:
			dressing.put(spot,Vector3(0,3.9,0),Vector3(6.06,2.6,2.44),CONTAINERS[random.randi_range(0,CONTAINERS.size()-1)],false,true)
	var generator := Transform3D(place.basis,forest_floor(place*Vector3(0,0,9.0)))
	dressing.put(generator,Vector3(0,1.1,0),Vector3(4.0,2.2,2.2),Color("#e2ded3"),true,true)

# Three service trucks parked side by side.
func service_trucks(dressing: Dressing, place: Transform3D, random: RandomNumberGenerator) -> void:
	for k in 3:
		var spot := Transform3D(place.basis,forest_floor(place*Vector3(k*4.6-4.6,0,0)))
		dressing.put(spot,Vector3(0,0.75,0),Vector3(2.2,0.5,14.5),Color("#2b2f36"),true,true)
		for z: float in [-5.6,3.4,5.0]:
			dressing.put(spot,Vector3(0,0.5,z),Vector3(2.5,1.0,1.1),Color("#1f2226"),true,true)
		dressing.put(spot,Vector3(0,2.6,1.0),Vector3(2.55,3.0,12.4),[Color("#e9e6df"),Color("#9aa3aa"),Color("#2f4f7a"),Color("#c8423a")][random.randi_range(0,3)],false,true)
		dressing.put(spot,Vector3(0,1.95,-6.3),Vector3(2.5,2.7,2.3),Color("#e9e6df"),false,true)
		dressing.put(spot,Vector3(0,2.6,-7.47),Vector3(2.3,0.9,0.05),Color("#2a3a45"),false,true)

# Copper dome west of the stadium (OSM way 1527624820).
const PALACIO_RADIUS := 76.0
var palacio_at := Vector3.INF
func build_palacio() -> void:
	lay_palacio(forest_floor(plan_point(Vector2(182,555))))

func lay_palacio(base: Vector3) -> void:
	palacio_at = base
	var ring := CylinderMesh.new()
	ring.top_radius = PALACIO_RADIUS
	ring.bottom_radius = PALACIO_RADIUS+1.0
	ring.height = 14.0
	ring.radial_segments = 24
	ring.rings = 1
	ring.material = material(Color("#cdc6b5"))
	var wall := MeshInstance3D.new()
	wall.name = "PalacioRing"
	wall.mesh = ring
	wall.position = base-Vector3.UP
	add_child(wall)
	var dome := SphereMesh.new()
	dome.radius = PALACIO_RADIUS-0.5
	dome.height = 36.0
	dome.is_hemisphere = true
	# Few segments leave flat facets, like the dome's copper panels.
	dome.radial_segments = 20
	dome.rings = 5
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color("#9c5a33")
	copper.metallic = 0.45
	copper.roughness = 0.6
	dome.material = copper
	var roof := MeshInstance3D.new()
	roof.name = "PalacioDome"
	roof.mesh = dome
	roof.position = base+Vector3.UP*6.0
	add_child(roof)

const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_GREEN := Color("#317453")
const STAND_RED := Color("#c8402f")
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()

	var rng := RandomNumberGenerator.new()
	rng.seed = 1965
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# The circuit has no open banks: every spectator has a stand. A few stand at the fence in the
	# zones beside Turns 4 and 7, given as [bend, side].
	for zone: Vector2 in [Vector2(3,-1),Vector2(6,-1),Vector2(6,1)]:
		var i := int(zone.x)
		var from := maxf(bends[i-1].y+20.0,bends[i].x-150.0)
		dressing.crowd_line(from,bends[i].x-10.0,zone.y,rng,tree_allowed)

# No trees between Turns 1 to 3 and the stands that look onto them.
const OPENING_BENDS := Rect2(-40,-1275,275,170)
func tree_allowed(location: Vector3) -> bool:
	var point := Vector2(location.x,location.z)
	for bay in seating:
		if bay.has_point(point): return false
	if OPENING_BENDS.has_point(point/plan_scale): return false
	if Geometry2D.is_point_in_polygon(point/plan_scale,LAKE_BED): return false
	if palacio_at!=Vector3.INF and Vector2(location.x-palacio_at.x,location.z-palacio_at.z).length()<PALACIO_RADIUS+12.0: return false
	return true

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Mexico City all round; the snow-capped volcanoes Popocatépetl and Iztaccíhuatl far to the
	# south-east, the Ajusco range to the south-west and the Sierra de Guadalupe to the north.
	return [[0,360,"city",1.0,0.45],[100,140,"snow",2.8,0.12],[195,245,"mountains",3.5,0.3],[325,35,"mountains",2.2,0.35]]
