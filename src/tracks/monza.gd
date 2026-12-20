extends "res://src/tracks/hill_track.gd"

# Projected longitude/latitude in metres, rotated to put the pit straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/it-1922.geojson
const LAP_METRES := 5793.0
const POINTS := [
	Vector2(0,0), Vector2(0,-430.19), Vector2(1.27,-610.65), Vector2(2.43,-618.11),
	Vector2(7.19,-622.75), Vector2(13.47,-624.29), Vector2(21.39,-623.96), Vector2(28.81,-624.04),
	Vector2(35.59,-625.17), Vector2(39.93,-629.22), Vector2(43.13,-634.74), Vector2(43.67,-639.47),
	Vector2(43.23,-644.67), Vector2(9.15,-740.14), Vector2(3.24,-766.41), Vector2(-0.2,-790.32),
	Vector2(-0.57,-816.61), Vector2(-1.8,-944.77), Vector2(0.15,-965.9), Vector2(3.08,-985.67),
	Vector2(8.21,-1007.08), Vector2(15.45,-1030.33), Vector2(24.13,-1053.16), Vector2(37.63,-1079.07),
	Vector2(51.96,-1100.7), Vector2(71.65,-1125.58), Vector2(93.34,-1147.95), Vector2(117.89,-1168.89),
	Vector2(144.52,-1187.44), Vector2(174.83,-1205.86), Vector2(205.63,-1219.53), Vector2(239.7,-1232.35),
	Vector2(278.6,-1242.58), Vector2(318.71,-1249.68), Vector2(475.04,-1276.61), Vector2(666.92,-1304.55),
	Vector2(678.32,-1306.53), Vector2(684.02,-1310.25), Vector2(688.62,-1315.88), Vector2(693.07,-1338.9),
	Vector2(695.33,-1345.34), Vector2(699.55,-1349.94), Vector2(707.17,-1353.15), Vector2(732.91,-1360.14),
	Vector2(760.85,-1368.77), Vector2(800.16,-1385.28), Vector2(975.45,-1461.22), Vector2(990.73,-1466.2),
	Vector2(1005.47,-1467.46), Vector2(1019.89,-1466.01), Vector2(1030.33,-1462.77), Vector2(1040.51,-1457.84),
	Vector2(1050.21,-1452.31), Vector2(1062.75,-1440.78), Vector2(1070.03,-1431.47), Vector2(1075.64,-1419.79),
	Vector2(1079.12,-1406.48), Vector2(1094.16,-1321.54), Vector2(1121.36,-1176.64), Vector2(1122,-1163.53),
	Vector2(1120.39,-1154.92), Vector2(1117.37,-1147.3), Vector2(1111.84,-1141.58), Vector2(1101.45,-1133.34),
	Vector2(988.87,-1059.61), Vector2(897.48,-997.73), Vector2(840.55,-959.76), Vector2(813.04,-940.57),
	Vector2(782.41,-914.88), Vector2(760.5,-895.05), Vector2(741.83,-875.62), Vector2(644.75,-776.89),
	Vector2(576.17,-703.24), Vector2(430.8,-552.1), Vector2(343.31,-461), Vector2(331.55,-446.83),
	Vector2(327.21,-438.1), Vector2(326.99,-429.72), Vector2(327.84,-419.75), Vector2(332.96,-398.1),
	Vector2(334.91,-386.22), Vector2(336.38,-368.95), Vector2(335.79,-359.42), Vector2(333.08,-347.14),
	Vector2(328.77,-332.61), Vector2(320.83,-317.66), Vector2(309.66,-301.98), Vector2(296.48,-288.81),
	Vector2(285.75,-278.98), Vector2(280.37,-271.6), Vector2(276.58,-261.91), Vector2(273.86,-244.28),
	Vector2(270.96,-164.62), Vector2(268.03,-79.72), Vector2(254.19,680.57), Vector2(253.25,707.97),
	Vector2(251.14,720.87), Vector2(245.81,734.37), Vector2(237.94,745.64), Vector2(228.65,755.91),
	Vector2(215.25,766.42), Vector2(200.14,773.51), Vector2(182.5,778.24), Vector2(167.2,778.43),
	Vector2(152.74,776.54), Vector2(135.67,771.64), Vector2(118.99,765.7), Vector2(106.34,758.41),
	Vector2(91.13,748.66), Vector2(73.6,732.76), Vector2(61.25,718.08), Vector2(50.21,702.18),
	Vector2(40.22,683.07), Vector2(30.59,661.8), Vector2(22.71,639.84), Vector2(18.27,620.81),
	Vector2(12.6,591.84), Vector2(9.64,562.65), Vector2(6.82,535.01), Vector2(0.75,480.32),
	Vector2(-4.27,432.34), Vector2(-7.78,380.1), Vector2(-7.63,311.27), Vector2(-3.55,93.21)
]
# Lap distance and altitude in metres: EU-DEM 25 m elevation sampled every 20 m along the mapped
# trace through OpenTopoData. The circuit runs through a wooded park and EU-DEM partly measures the
# tree canopy, so the heights are smoothed over about 300 m and kept every 100 m. The road climbs
# about 10 m from the line to the Lesmos and Serraglio and falls about 15 m from there to the
# Alboreto curve.
# https://www.opentopodata.org/datasets/eudem/
const PROFILE := [
	Vector2(0,187.7), Vector2(101,188.1), Vector2(201,188.5), Vector2(302,189.1),
	Vector2(402,189.0), Vector2(503,189.4), Vector2(603,190.3), Vector2(704,191.9),
	Vector2(805,193.7), Vector2(905,195.3), Vector2(1006,196.3), Vector2(1106,195.6),
	Vector2(1207,195.4), Vector2(1307,195.3), Vector2(1408,196.0), Vector2(1509,196.3),
	Vector2(1609,197.0), Vector2(1710,197.6), Vector2(1810,197.0), Vector2(1911,196.0),
	Vector2(2011,195.9), Vector2(2112,197.1), Vector2(2213,197.7), Vector2(2313,196.0),
	Vector2(2414,193.8), Vector2(2514,193.9), Vector2(2615,196.3), Vector2(2715,198.2),
	Vector2(2816,198.7), Vector2(2917,198.5), Vector2(3017,198.4), Vector2(3118,197.7),
	Vector2(3218,197.1), Vector2(3319,197.0), Vector2(3419,196.5), Vector2(3520,195.5),
	Vector2(3621,194.0), Vector2(3721,192.8), Vector2(3822,192.1), Vector2(3922,190.4),
	Vector2(4023,188.3), Vector2(4123,185.8), Vector2(4224,184.3), Vector2(4325,184.3),
	Vector2(4425,185.1), Vector2(4526,185.1), Vector2(4626,183.9), Vector2(4727,182.6),
	Vector2(4828,182.7), Vector2(4928,182.7), Vector2(5029,182.4), Vector2(5129,182.3),
	Vector2(5230,182.9), Vector2(5330,184.2), Vector2(5431,185.1), Vector2(5532,186.0),
	Vector2(5632,186.7), Vector2(5733,187.6), Vector2(5793,187.7)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,12,"RETTIFILO"], [17,33,"CURVA GRANDE"], [35,42,"ROGGIA"],
	[46,56,"LESMO 1"], [58,63,"LESMO 2"], [68,72,"SERRAGLIO"],
	[75,91,"ASCARI"], [95,117,"ALBORETO"]
]
func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.086,-0.996)
	land_tint = Color("#4e5e45")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 26.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -260.0
	pit_to = 240.0
	pit_box_from = -100.0
	# The profile's mean height, about 191 m, sets the air density.
	apply_profile(PROFILE,LAP_METRES)

func _init() -> void:
	# Mown parkland that rises and falls with the road, with gentle wooded rises in the royal park
	# away from it, rather than a plain far below it.
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 44.0
	upland_rise = 7.0
	upland_reach = Vector2(60.0,240.0)
	upland_seed = 1922
	grass_color = Color("#718652")
	verge_color = Color("#798f52")
	curb_dark = Color("#c52f2c")

func tyres_at(s: float) -> bool:
	for j in [0,2,3,4,6,7]:
		if s>bends[j].x-65 and s<bends[j].y+65: return true
	return false

func has_outside_runoff(s: float) -> bool:
	# Left-side runoff at the first chicane, the Lesmos and the last right-hander.
	for i in [0,3,4,7]:
		if s>=bends[i].x-10 and s<bends[i].y+12: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+245 or s>length_m-310 or in_landmark_zone(s,side)

func build_scenery() -> void:
	build_start_bridge("M O N Z A")
	build_corner_boards(BENDS,[0,2,3,4,6,7])
	# The pit buildings and main stand flank the start/finish straight.
	build_pit_garages(Color("#a94c42"))
	build_pit_gallery()
	# A tall timing pylon gives the first chicane a silhouette on the long approach.
	var pylon := landmark_block(Vector3(3.4,12,1.8),bends[0].x+8,-26,0,Color("#263c35"))
	if pylon!=null:
		for row in range(4):
			var band := block(Vector3(3.5,0.35,1.9),pylon.position+Vector3.UP*(2.0+row),Color("#ead8a3"))
			band.rotation.y = pylon.rotation.y
	build_tifosi_stands()
	build_old_banking()
	build_banking_bridge()
	# Plane trees line the long run from Ascari to the Parabolica, as the park's avenues do.
	# On the left they start after the Ascari Esterna stands.
	for side: float in [-1.0,1.0]:
		var avenue_from: float = bends[6].y+(160.0 if side<0.0 else 70.0)
		var avenue_count := int((bends[7].x-150.0-avenue_from)/14.0)
		planted_rows.append(["broadleaf",avenue_from,side*34.0,avenue_count,14.0,15.0])
	build_dressing()
	# Stagger the nearer canopy along the enclosed park sections. Leave
	# stand approaches and the old oval crossing clear.
	for run: Array in [[1,-1.0,0.0,260.0],[1,1.0,55.0,208.0],[3,1.0,40.0,160.0],
			[4,-1.0,46.0,72.0],[5,-1.0,15.0,165.0],[5,1.0,45.0,140.0]]:
		var start: float = bends[run[0]].x+run[2]
		var end: float = bends[run[0]].y+run[3]
		for layer: Array in [["broadleaf",26.0,12.0,17.0],["poplar",37.0,19.0,21.0]]:
			var lane: float = run[1]*layer[1]
			var s := start+float(layer[1])-26.0
			while s<end:
				if not tree_excluded(s,run[1]) and tree_allowed(verge_floor(s,lane)):
					planted_rows.append([layer[0],s,lane,1,layer[2],layer[3]+1.7*sin(s)])
				s += layer[2]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1922
	tree_mix = {"broadleaf":0.83,"poplar":0.17}
	build_forest(rng,720)

const TIFOSI := Color("#c8102e")

const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
var seating: Array[Rect2] = []

# Upper pit suites, projecting podium and the shallow silver eaves above pit lane.
func build_pit_gallery() -> void:
	var paint := material(Color.WHITE)
	var off := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var silver := Color("#c5cbca")
	var glass := Color("#314550")
	for i in range(-9,1):
		var s := LINE+i*32.0
		var basis := Basis.looking_at(direction(s).slide(Vector3.UP),Vector3.UP)
		var origin := road(s,25)
		for part: Array in [
			[Vector3(6,1.5,0),Vector3(11,8,32.1),silver],
			[Vector3(1.7,6.9,0),Vector3(15,2.8,32.1),glass],
			[Vector3(0.5,8.5,0),Vector3(18,0.45,32.1),silver],
			[Vector3(-6,5.6,0),Vector3(1,0.45,32.1),silver],
			[Vector3(-5.9,7,16),Vector3(0.45,2.7,0.6),silver]]:
			scenery.add_box(part[1],Transform3D(basis,origin+basis*part[0]),paint,off,false,part[2])
	# The cantilever clears both the pit wall and the racing surface.
	var centre := road(LINE-276,11)+Vector3.UP*7.1
	scenery.add_box(Vector3(12,1.1,4),Transform3D(Basis.IDENTITY,centre+Vector3.RIGHT*6),paint,off,false,silver)
	for i in 5:
		var rot := Basis(Vector3.UP,i*PI/5)
		scenery.add_box(Vector3(8,1.5,2.6),Transform3D(rot,centre),paint,off,false,TIFOSI)
		scenery.add_box(Vector3(8.1,0.25,2.6),Transform3D(rot,centre+Vector3.UP*0.85),paint,off,false,silver)

# Plan metres, simplified from © OpenStreetMap contributors (ODbL): each pair is a cross section,
# the front edge nearest the road then the back. Keep separate banks at the gaps on the 2026
# Monza grandstand map. The covered stands are the ones the 2026 seating guides list as covered;
# rise sets how steeply a bank climbs, so the big stands by the line stand tallest.
func build_tifosi_stands() -> void:
	var atlas := Tribune.new(TIFOSI)
	var main := Terraces.new(self,atlas.mat,Color("#465458"))
	# Vedano (24) and a small bleacher beside it at the exit of the Parabolica.
	main.bank([[-32,508,-50,508],[-33,368,-51,368]],true,0.6)
	main.bank([[-30.3,328.7,-33.6,328.6],[-31.0,358.3,-34.3,358.2]],false,0.5)
	# Laterale Destra, Centrale (1) with its suites and Laterale Sinistra (4) opposite the pits.
	main.bank([[-32,270,-52,270],[-30,160,-50,160],[-27,51,-47,51]],true,0.6)
	main.bank([[-30,34,-54,34],[-28,-33,-52,-34]],true,0.65,true)
	main.bank([[-25,-47,-45,-47],[-25,-121,-45,-121]],true,0.55)
	# Piscina (5) and Biassono (7), the small stand opposite the Alta Velocita stands.
	main.bank([[-21,-157,-31,-157],[-21,-240,-31,-240]],false,0.45)
	main.bank([[-21,-367,-31,-367],[-21,-416,-31,-416]],false,0.45)
	# Prima Variante Esterna (8A, 8B) outside the first chicane.
	main.bank([[-21,-629,-47,-628],[-21,-703,-48,-703],[-21,-774,-48,-774]],false,0.5)
	# Alta Velocita (6A, 6B) on the run to the chicane and 6C angled toward it.
	main.bank([[22,-345,32,-345],[22,-437,32,-437],[25,-532,37,-532],[53,-582,66,-582]],false,0.55)
	main.bank([[62.8,-665.0,69.6,-669.0],[69.4,-654.0,76.1,-658.1]],false,0.5)
	main.finish("Centrale")
	var park := Terraces.new(self,atlas.mat,TIFOSI)
	# Seconda Variante (33) on the approach to the Roggia, and the mapped Seconda Variante and
	# Roggia (9, 10) stands beside the chicane, the first facing back up the approach.
	park.bank([[576,-1265,578,-1252],[660,-1278,662,-1265]],false,0.5)
	park.bank([[773.5,-1310.9,782.3,-1308.2],[781.8,-1337.8,790.6,-1335.1]],false,0.5)
	park.bank([[788.1,-1344.2,793.2,-1336.9],[810.5,-1359.7,815.6,-1352.3]],false,0.5)
	# Ascari Tre, Due, Uno and Ascari (12 to 16) inside the chicane.
	park.bank([[306,-450,300,-456],[328,-473,322,-480]],false,0.5)
	park.bank([[258,-379,253,-380],[255,-348,250,-349]],false,0.5)
	park.bank([[248,-314,240,-314],[248,-230,238,-230]],false,0.5)
	# Uscita Ascari A (18, covered), Uscita Ascari B and Museo as the map separates them.
	park.bank([[239,-137,230,-137],[239,-89,230,-89]],true,0.55)
	park.bank([[241,-79,231,-79],[241,-48,231,-48]],false,0.5)
	park.bank([[241,-42,231,-42],[240,-21,231,-21]],false,0.5)
	# Laterale Parabolica (21) and the covered Parabolica stand (22) outside the last corner, and
	# the low Parabolica Interna (23) stands inside it.
	park.bank([[278,452,290,452],[276,585,288,585],[275,702,287,702]],false,0.55)
	park.bank([[279,714,293,714],[278,796,292,796]],true,0.6)
	park.bank([[25,450,33,450],[27,552,35,552],[39,613,47,611],[58,668,66,664]],false,0.4)
	# Not on the map, so placed by lap distance from the 2026 seating guides, which give each
	# stand's corner and side but no plan: Lesmo 1 Esterna (34) on the outside near the entry,
	# Lesmo 2 Interno (10 Bis) on the inside, Serraglio (11) on the inside of the lap, and the new
	# Ascari Esterna (17A, 17B) on the outside after the chicane, opposite the exit stands.
	var lesmo_1: Vector2 = bends[3]
	park.bank(beside(lesmo_1.x-25.0,lesmo_1.x+60.0,outside_of(lesmo_1),30.0,10.0),false,0.45)
	var lesmo_2: Vector2 = bends[4]
	park.bank(beside(lesmo_2.x-35.0,lesmo_2.x+30.0,-outside_of(lesmo_2),24.0,10.0),false,0.45)
	park.bank(beside(bends[5].x-90.0,bends[5].x+20.0,1.0,24.0,12.0),false,0.5)
	var ascari: Vector2 = bends[6]
	park.bank(beside(ascari.y+10.0,ascari.y+70.0,-1.0,24.0,14.0),false,0.55)
	park.bank(beside(ascari.y+85.0,ascari.y+145.0,-1.0,24.0,14.0),false,0.55)
	park.finish("Varianti")
	seating.append_array(main.bays)
	seating.append_array(park.bays)
	taken_ground.append_array(seating)
	for s: float in [LINE,696,1880,3780,4970]:
		crowd_spots.append(road(s,-30)+Vector3.UP*4)
	# Break up the open horizons in the wooded north, leaving the
	# general admission banks and historic banking accessible. The rows stand behind the
	# spectator lawns and start after the Lesmo stands.
	for row: Array in [[837,52,44],[1050,-52,38],[2000,52,19],[2320,-38,27],
			[2690,40,15],[3000,-37,37],[3210,52,26]]:
		planted_rows.append(["broadleaf",row[0],row[1],row[2],12.5,15.5])

# Cross sections in plan metres for a bank that follows the road from station a to b, near to
# near+depth metres out on one side, about every 25 m.
func beside(a: float, b: float, side: float, near: float, depth: float) -> Array:
	var sections := []
	var count := maxi(1,ceili((b-a)/25.0))
	for i in count+1:
		var s := lerpf(a,b,float(i)/count)
		var front := road(s,side*near)/plan_scale
		var rear := road(s,side*(near+depth))/plan_scale
		sections.append([front.x,front.z,rear.x,rear.z])
	return sections

const Dressing := preload("res://src/tracks/dressing.gd")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()

	var rng := RandomNumberGenerator.new()
	rng.seed = 1950
	# Spectator lawns where the general admission crowd stands: both sides of Curva Grande, the
	# inside of each Lesmo, the Serraglio, the run to Ascari, and both sides of the Parabolica.
	# Each is [bend, side (1 outside, -1 inside), metres before the bend, metres past its end,
	# or a negative length to stop that far after the entry]. The outside of the Parabolica stops
	# early, where the Laterale stands and the gravel take over.
	for lawn: Array in [[1,1,60.0,20.0],[1,-1,-40.0,0.0],[3,-1,60.0,20.0],[4,-1,60.0,20.0],
			[5,1,60.0,20.0],[6,-1,220.0,-20.0],[7,1,60.0,-140.0],[7,-1,0.0,0.0]]:
		var bend: Vector2 = bends[lawn[0]]
		var side: float = lawn[1]*outside_of(bend)
		# Ascari's outside is the lap's outside: the left, whatever its first kink does.
		if lawn[0]==6: side = -1.0
		var from: float = bend.x-lawn[2]
		var to: float = bend.x-lawn[3] if lawn[3]<0.0 else bend.y+lawn[3]
		# The old banking's zone keeps trees and trackside pieces off the whole outside of Curva
		# Grande, but its slab starts 64 m out and the lawn stops about 45 m out, so the lawn
		# may use the ground in front of it.
		var lifted: Array[Vector3] = []
		for zone in landmark_zones:
			if zone.z==side and zone.x<to and zone.y>from and lawn[0]==1: lifted.append(zone)
		for zone in lifted: landmark_zones.erase(zone)
		var slope := dressing.hillside_crowd(from,to,side,rng)
		landmark_zones.append_array(lifted)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner.
	for i: int in [0,2,3,5,6,7]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)
	# Paddock hospitality stays between the pits and the Ascari straight.
	for z in [-175,-104,-33,38,109,180]:
		var place := Transform3D(Basis.IDENTITY,forest_floor(plan_point(Vector2(83,z))))
		if dressing.room_for(place.origin,Vector2(13,13),place.basis):
			dressing.claim(place,Vector2(13,13))
			dressing.hospitality(place)

func tree_allowed(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	for bay in seating:
		if bay.has_point(at): return false
	return not Dressing.in_crowd(crowd_ground,Vector2(location.x,location.z))

const CONCRETE := Color("#b9b2a3")
const WEATHERED := Color("#8e887b")

# The old banked oval: its steep concrete curve runs beside Curva Grande on the outside, a wall of
# weathered slab rising from the grass, with a parapet along its crest and its back on stilts.
func build_old_banking() -> void:
	var sweep: Vector2 = bends[1]
	var side := outside_of(sweep)
	var concrete := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	const FOOT := 64.0
	const RUN := 11.0
	const RISE := 7.5
	const STEP_M := 8.0
	var s: float = sweep.x-120.0
	var first := INF
	var last := -INF
	while s<sweep.y+60.0:
		var inner_a := forest_floor(road(s,side*FOOT))
		var inner_b := forest_floor(road(s+STEP_M,side*FOOT))
		var outer_a := forest_floor(road(s,side*(FOOT+RUN)))
		var outer_b := forest_floor(road(s+STEP_M,side*(FOOT+RUN)))
		s += STEP_M
		if not clear_of_road(inner_a,FOOT-6.0) or not clear_of_road(outer_b,FOOT-6.0): continue
		first = minf(first,s-STEP_M)
		last = maxf(last,s)
		var low := (inner_a+inner_b)*0.5
		var high := (outer_a+outer_b)*0.5+Vector3.UP*RISE
		var along := (inner_b-inner_a).normalized()
		var slope := (high-low).normalized()
		var face := slope.cross(along).normalized()
		if face.y<0.0: face = -face
		# Each slab is a little longer than its step so the curve shows no gaps.
		var length := inner_a.distance_to(inner_b)*1.12
		var tone := 0.92+0.08*sin(s*0.37)
		scenery.add_box(Vector3(low.distance_to(high),0.7,length),
			Transform3D(Basis(slope,face,slope.cross(face)).orthonormalized(),(low+high)*0.5),
			concrete,shade,false,CONCRETE*Color(tone,tone,tone))
		var crest := high+Vector3.UP*0.65
		var outward := (outer_a-inner_a)
		outward = Vector3(outward.x,0,outward.z).normalized()
		var flat := Basis(outward,Vector3.UP,outward.cross(Vector3.UP))
		scenery.add_box(Vector3(0.5,1.3,length),Transform3D(flat,crest+outward*0.2),concrete,shade,false,WEATHERED)
		# Stilts under the back of the slab, every other step.
		if int(s/STEP_M)%2==0:
			for k in range(1,4):
				var post := low.lerp(high,k/4.0)+outward*0.3
				var ground := forest_floor(post)
				var height := post.y-ground.y
				if height>0.6:
					scenery.add_box(Vector3(0.6,height,0.6),Transform3D(Basis.IDENTITY,ground+Vector3.UP*height*0.5),concrete,shade,true,WEATHERED)
	if first<last: landmark_zones.append(Vector3(first-20.0,last+20.0,side))

# The oval's banking crosses over the Serraglio straight on a concrete bridge: the road dips
# under its deck. To one side the oval runs straight and comes down to the grass; to the other it
# sweeps away into its curve, tilting up onto the banking on piers.
func build_banking_bridge() -> void:
	var at: float = bends[4].y+198.0
	var middle := road(at)
	var ahead := direction(at)
	ahead = Vector3(ahead.x,0,ahead.z).normalized()
	# The oval crosses at about sixty degrees to the road.
	var line := ahead.rotated(Vector3.UP,deg_to_rad(62.0))
	var concrete := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	const DECK := 15.0
	# Project the diagonal deck onto the road for shade, rain and echo.
	pavement_profile.spans.append(Vector2(at,0.5*DECK/sin(deg_to_rad(62.0))))
	const CLEAR := 7.2
	const LEVEL_RUN := 34.0
	const DESCENT := 0.055
	const STEP_M := 10.0
	var top := middle.y+CLEAR+1.2
	for direction_sign: float in [-1.0,1.0]:
		var curving_side := direction_sign>0.0
		var heading := line*direction_sign
		var a := middle
		var t := 0.0
		while t<260.0:
			var turning := curving_side and t>=LEVEL_RUN
			var next_heading := heading.rotated(Vector3.UP,deg_to_rad(0.45)*STEP_M) if turning else heading
			var b := a+next_heading*STEP_M
			if t>30.0 and not clear_of_road(b,half_width+14.0): break
			# The curve stays up on the banking for longer before it comes down.
			var hold := LEVEL_RUN+(110.0 if curving_side else 0.0)
			var ground_a := forest_floor(a).y
			var ground_b := forest_floor(b).y
			var top_a := maxf(top-maxf(0.0,t-hold)*DESCENT,ground_a+0.4)
			var top_b := maxf(top-maxf(0.0,t+STEP_M-hold)*DESCENT,ground_b+0.4)
			var roll := minf(deg_to_rad(26.0),maxf(0.0,t-LEVEL_RUN)*deg_to_rad(0.5)) if curving_side else 0.0
			var p := Vector3(a.x,top_a-0.6,a.z)
			var q := Vector3(b.x,top_b-0.6,b.z)
			var run := (q-p).normalized()
			# Bank the deck up toward the outside of the curve, which is to the right of the run.
			var basis := Basis(run,-roll)*Basis.looking_at(run,Vector3.UP)
			var length := p.distance_to(q)+(0.9 if turning else 0.4)
			scenery.add_box(Vector3(DECK,1.2,length),Transform3D(basis,(p+q)*0.5),concrete,shade,false,CONCRETE)
			for edge: float in [-1.0,1.0]:
				var offset := basis.x*edge*(DECK*0.5-0.25)
				var wall := 1.1 if edge<0.0 or roll<0.05 else 1.6
				scenery.add_box(Vector3(0.45,wall,length),Transform3D(basis,(p+q)*0.5+offset+basis.y*(0.6+wall*0.5)),concrete,shade,false,WEATHERED)
			# A pair of piers under each step where the deck stands clear of the ground, kept off the road.
			if top_a-ground_a>2.2:
				for edge: float in [-1.0,1.0]:
					var under := p+basis.x*edge*(DECK*0.5-1.6)-basis.y*0.6
					var foot := forest_floor(under)
					if not clear_of_road(foot,half_width+5.0): continue
					var height := under.y-foot.y
					if height<0.8: continue
					scenery.add_box(Vector3(1.4,height,1.4),Transform3D(Basis.looking_at(Vector3(run.x,0,run.z).normalized(),Vector3.UP),foot+Vector3.UP*height*0.5),concrete,shade,true,WEATHERED)
			if top_a-ground_a<=0.45 and t>hold: break
			a = b
			heading = next_heading
			t += STEP_M
	# A red band along each face of the deck over the road.
	var span := Basis.looking_at(line,Vector3.UP)
	# Downstands and stained expansion joints beneath the historic concrete.
	for k in range(-3,4):
		var beam := middle+Vector3.UP*(CLEAR-0.22)+span.x*k*2.1
		scenery.add_box(Vector3(0.48,0.46,36),Transform3D(span,beam),concrete,shade,false,WEATHERED)
	for k in [-1,1]:
		var seam: Vector3 = middle+Vector3.UP*(CLEAR-0.46)+line*k*11.0
		scenery.add_box(Vector3(DECK,0.24,0.48),Transform3D(span,seam),concrete,shade,false,Color("#68655e"))
	for edge: float in [-1.0,1.0]:
		var centre := middle+Vector3.UP*(CLEAR+0.6)+span.x*edge*(DECK*0.5+0.07)
		scenery.add_box(Vector3(0.12,0.55,30.0),Transform3D(span,centre),concrete,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,TIFOSI)
	# Trees keep clear of the bridge, and the shared footbridge (trackside.gd) goes to another
	# straight rather than standing just before it.
	landmark_zones.append(Vector3(at-60.0,at+60.0,-1.0))
	landmark_zones.append(Vector3(at-220.0,at+60.0,1.0))

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Alps far to the north on a clear day, Milan's low skyline to the south-west and the park's
	# tree line all round.
	return [[300,60,"snow",2.2,0.05],[150,260,"city",0.7,0.35],[0,360,"hills",0.4,0.55]]
