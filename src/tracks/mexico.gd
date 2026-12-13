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
	pit_from = -100.0
	pit_to = 240.0
	pit_box_from = 0.0
	# The profile's mean height, about 2235 m, sets the thin air.
	apply_profile(PROFILE,LAP_METRES)
	# The survey starts near Turn 17. Align the grid with the roughly 830 m run from pole to T1.
	var steps := roundi((bends[0].x-grid_station(5)-830.0)/STEP)
	var n := centres.size()-1
	var old_centres := centres.duplicate()
	var old_headings := headings.duplicate()
	for i in range(n+1):
		centres[i] = old_centres[(i+steps)%n]
		headings[i] = old_headings[(i+steps)%n]
	for i in range(bends.size()): bends[i] -= Vector2.ONE*steps*STEP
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

# Plan metres from © OpenStreetMap contributors (ODbL). The two hooked
# GNP stands (377679562 and 1315400018) leave the T16 exit open.
func build_stands() -> void:
	var atlas := Tribune.new(STAND_GREEN)
	var foro := Terraces.new(self,atlas.mat,Color("#405263"))
	foro.bank([[71,73,36,78],[78,126,44,130],[86,178,52,186],
		[90,180,65,207],[98,180,88,214],[120,180,120,214]],false,0.61,true)
	foro.bank([[207,71,243,75],[201,124,236,127],[195,176,230,183],
		[192,179,217,205],[184,179,194,212],[164,179,164,213]],false,0.61,true)
	foro.finish("EstadioGNP")
	var main := Terraces.new(self,atlas.mat,STAND_GREEN)
	main.bank([[-28,98,-40,98],[-27,44,-39,44]],true)
	main.bank([[-29,29,-46,29],[-28,-59,-45,-59],[-27,-148,-44,-148]],true)
	main.bank([[-27,-162,-44,-162],[-26,-252,-43,-252]],true)
	main.bank([[-24,-266,-42,-266],[-24,-366,-42,-366]],true)
	main.finish("Recta")
	var east := Terraces.new(self,atlas.mat,STAND_RED)
	east.bank([[-33,-965,-51,-965],[-31,-1109,-49,-1109]])
	east.bank([[-23,-1189,-23,-1206],[67,-1189,67,-1206]])
	east.bank([[110,-1241,110,-1259],[207,-1240,209,-1258]])
	east.bank([[690,-956,686,-939],[761,-948,763,-932]])
	east.bank([[785,-1063,779,-1082],[846,-1051,854,-1068],[918,-977,934,-990]])
	east.bank([[924,-951,942,-952],[922,-902,940,-898],[862,-878,866,-860]])
	east.bank([[523,-908,511,-918],[488,-851,476,-860]])
	east.bank([[316,-172,334,-172],[315,-50,333,-50]])
	east.finish("Gradas")
	for group in [foro,main,east]: seating.append_array(group.bays)
	for p: Vector2 in [Vector2(77,128),Vector2(204,128),Vector2(-33,-218),Vector2(55,-1196),Vector2(921,-935)]:
		crowd_spots.append(forest_floor(plan_point(p))+Vector3.UP*5)

# Paddock and sports halls, including the aquatic pavilion and pelota courts.
func build_sports_park() -> void:
	var paint := material(Color.WHITE)
	var off := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for site: Array in [[41,-84,26,300,10,0.01],[550,-724,111,41,12,-0.14],
			[617,-616,87,39,10,-0.14],[348,-314,65,114,12,0.0]]:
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
		if paddock:
			# Recessed service bays and a continuous track-facing balcony.
			for j in 24:
				var origin := centre+basis*Vector3(-w*0.5-0.1,2.5,j*12.4-143)
				scenery.add_box(Vector3(0.3,6.5,10.9),Transform3D(basis,origin),paint,off,false,Color("#495960"))
			scenery.add_box(Vector3(2,0.45,d),Transform3D(basis,centre+basis*Vector3(-w*0.5,6,0)),paint,off,false,trim)
		seating.append(Rect2(Vector2(centre.x,centre.z)-Vector2(w,d)*0.5,Vector2(w,d)).grow(10))
	# Alfredo Harp Helú's folded white roof faces the diamond near Turns 1–3.
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var home := forest_floor(plan_point(Vector2(113,-933)))
	for wing: Array in [[Vector2(94,-1020),Vector2(94,-941),Vector2(151,-986)],
			[Vector2(96,-940),Vector2(114,-917),Vector2(151,-986)],
			[Vector2(115,-917),Vector2(201,-906),Vector2(151,-986)]]:
		var a: Vector3 = plan_point(wing[0])
		var b: Vector3 = plan_point(wing[1])
		var c: Vector3 = plan_point(wing[2])
		var last := Vector3.ZERO
		for i in 7:
			var p := a.lerp(b,i/6.0)
			p.y = home.y+21+(5 if i%2 else 0)
			var inner := p.lerp(c,0.53)
			inner.y = home.y+16
			if i>0:
				var other := last.lerp(c,0.53)
				other.y = inner.y
				Tribune.panel(roof,last,p,inner,other,Color.WHITE if i%2 else Color("#b6c6cf"))
				Tribune.panel(roof,last,p,forest_floor(p)-Vector3.UP*3,forest_floor(last)-Vector3.UP*3,Color("#913f36"))
			last = p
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
	seating.append(Rect2(80,-1100,200,211))
	seating.append(Rect2(28,23,248,222))
	taken_ground.append_array(seating)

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
	gather_boxes(self); var belts := Dressing.new(self); belts.mark_taken()
	belts.tree_belts(1986,[Vector2(30.0,50.0),Vector2(70.0,100.0)],{"broadleaf":0.65,"conifer":0.35},tree_allowed,25.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1962
	tree_mix = {"broadleaf":0.6,"conifer":0.25,"palm":0.15}
	build_forest(rng,560)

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
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()

	var rng := RandomNumberGenerator.new()
	rng.seed = 1965
	# On the first 200 m of each bend at most.
	for i: int in [1,2,4,7,9]:
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-60.0,minf(bend.y+20.0,bend.x+140.0),outside_of(bend),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner and the Esses.
	for i: int in [0,3,5,6,10,16]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)

func tree_allowed(location: Vector3) -> bool:
	if Dressing.in_crowd(crowd_ground,Vector2(location.x,location.z)): return false
	var point := Vector2(location.x,location.z)
	for bay in seating:
		if bay.has_point(point): return false
	if palacio_at!=Vector3.INF and Vector2(location.x-palacio_at.x,location.z-palacio_at.z).length()<PALACIO_RADIUS+12.0: return false
	return true

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Mexico City all round; the snow-capped volcanoes Popocatépetl and Iztaccíhuatl far to the
	# south-east, the Ajusco range to the south-west and the Sierra de Guadalupe to the north.
	return [[0,360,"city",1.0,0.45],[100,140,"snow",2.8,0.12],[195,245,"mountains",3.5,0.3],[325,35,"mountains",2.2,0.35]]
