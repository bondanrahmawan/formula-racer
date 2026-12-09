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
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	setup_gearing = CarSetup.LONG
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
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
	grass_color = Color("#9c9a62")
	verge_color = Color("#a09b6a")

# The Olympic rowing canal beside the back straight: the ground is carved into a long straight
# channel under a level sheet of water, with low grass banks along it.
const CANAL := Vector2(330.0,32.0)
const CANAL_CLEARANCE := 24.0
var canal := Transform3D()
var canal_built := false
var canal_level := 0.0
func build_rolling_heights() -> void:
	super.build_rolling_heights()
	var middle: float = (bends[2].y+bends[3].x)*0.5
	var ahead := direction(middle)
	var along := Vector3(ahead.x,0,ahead.z).normalized()
	var across_canal := Vector3(-along.z,0,along.x)
	for lane: float in [80.0,105.0,135.0,170.0]:
		for side: float in [-1.0,1.0]:
			var spot := Transform3D(Basis(across_canal,Vector3.UP,along),road(middle,side*lane))
			if not canal_clear(spot): continue
			canal = spot
			canal_built = true
			carve_canal()
			return

func canal_clear(spot: Transform3D) -> bool:
	for a in range(-2,3):
		for b in range(-8,9):
			if not clear_of_road(spot*Vector3(CANAL.y*a/2.0,0,CANAL.x*b/8.0),CANAL_CLEARANCE): return false
	return true

# Signed distance from the canal's edge: below zero on the water.
func canal_distance(at: Vector2) -> float:
	if not canal_built: return INF
	var local := canal.affine_inverse()*Vector3(at.x,0,at.y)
	var q := Vector2(absf(local.z)-CANAL.x,absf(local.x)-CANAL.y)
	return Vector2(maxf(q.x,0.0),maxf(q.y,0.0)).length()+minf(maxf(q.x,q.y),0.0)

func carve_canal() -> void:
	var rim := INF
	for z in range(hill_rows):
		for x in range(hill_columns):
			var d := canal_distance(hill_origin+Vector2(x,z)*grid_spacing)
			if d>=0.0 and d<14.0: rim = minf(rim,hill_heights[z*hill_columns+x])
	canal_level = rim-0.6
	for z in range(hill_rows):
		for x in range(hill_columns):
			var d := canal_distance(hill_origin+Vector2(x,z)*grid_spacing)
			var k := z*hill_columns+x
			if d<0.0: hill_heights[k] = minf(hill_heights[k],canal_level-0.5-2.0*smoothstep(0.0,12.0,-d))
			elif d<20.0: hill_heights[k] = minf(hill_heights[k],lerpf(canal_level+0.3,hill_heights[k],smoothstep(0.0,20.0,d)))

func has_outside_runoff(s: float) -> bool:
	# Runoff on the outside of the braking zones at the end of the long straights.
	for i in [0, 3, 5, 11]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	if s<LINE+300 or s>length_m-200 or in_landmark_zone(s,side): return true
	# The stadium section is open ground inside its stands.
	return s>bends[11].x-40 and s<bends[15].y+40

# Beyond the back straight, the city's tower blocks rise above the park.
func build_landmarks() -> void:
	var straight := bends[6].x-150.0
	var side := -outside_of(bends[6])
	var towers := [[-120.0,110.0,48.0,"#d8cdb8"],[-80.0,150.0,62.0,"#9fb0b5"],[-30.0,125.0,40.0,"#c48a68"],[20.0,165.0,56.0,"#e2ddd2"],[70.0,135.0,44.0,"#8c9aa3"]]
	for spec: Array in towers:
		var tower := landmark_block(Vector3(18,spec[2],18),straight+float(spec[0]),side*float(spec[1]),0.0,Color(spec[3]),24.0)
		if tower==null: continue
		var band := block(Vector3(18.4,3.0,18.4),tower.position+Vector3.UP*(float(spec[2])*0.5-5.0),Color("#3b4a52"))
		band.rotation.y = tower.rotation.y
	landmark_zones.append(Vector3(straight-160.0,straight+110.0,side))

func build_scenery() -> void:
	build_start_bridge("C I U D A D   D E   M E X I C O")
	build_corner_boards(BENDS,[0, 3, 5, 11])
	# Pit garages on the right of the start straight and a grandstand on the left.
	build_pit_garages(Color("#1f7a4d"))
	for section in range(5):
		grandstand(LINE-50+section*29,-18,27.5,5,Color("#317453"),true)
	crowd_spots.append(road(LINE+20,-26)+Vector3.UP*3.0)
	# The Foro Sol stadium: tall stands close around both sides of the stadium bends.
	var palette := [Color("#c8402f"),Color("#e3dccb"),Color("#2f7a52")]
	for s in range(int(bends[11].x),int(bends[15].y),22):
		for side in [-1.0,1.0]:
			grandstand(s,side*20,19,9,palette[int(s/22.0)%3])
	var stadium := (bends[12].y+bends[13].x)*0.5
	crowd_spots.append(road(stadium,-26)+Vector3.UP*4.0)
	crowd_spots.append(road(stadium,26)+Vector3.UP*4.0)
	build_landmarks()
	build_canal()
	build_palacio()
	build_colonia()
	# Tall stands round the bends and along the straights, then belts of park trees behind them.
	gather_boxes(self); var stands := Dressing.new(self); stands.mark_taken()
	stands.tall_stands(tree_allowed,[STAND_GREEN,STAND_RED])
	build_dressing()
	gather_boxes(self); var belts := Dressing.new(self); belts.mark_taken()
	belts.tree_belts(1986,[Vector2(30.0,50.0),Vector2(70.0,100.0)],{"broadleaf":0.65,"conifer":0.35},tree_allowed,25.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1962
	tree_mix = {"broadleaf":0.6,"conifer":0.25,"palm":0.15}
	build_forest(rng,560)

# The rowing canal's water, its concrete lips, lane buoys and a few crews out on it, and the
# finish tower and covered stand on its far bank.
func build_canal() -> void:
	if not canal_built: return
	var middle := Vector3(canal.origin.x,canal_level,canal.origin.z)
	var along := canal.basis.z
	var across_canal := canal.basis.x
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_quad(water,middle-along*CANAL.x-across_canal*CANAL.y,middle+along*CANAL.x-across_canal*CANAL.y,
		middle-along*CANAL.x+across_canal*CANAL.y,middle+along*CANAL.x+across_canal*CANAL.y)
	water.set_material(water_material(Color("#4a6f74")))
	var sheet := MeshInstance3D.new()
	sheet.name = "RowingCanal"
	sheet.mesh = water.commit()
	add_child(sheet)
	var look := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A concrete lip along each side, laid in pieces that follow the bank.
	for edge: float in [-1.0,1.0]:
		var count := int(CANAL.x*2.0/12.0)
		for k in range(count):
			var at := middle+along*(-CANAL.x+(k+0.5)*12.0)+across_canal*edge*(CANAL.y+0.6)
			var ground := forest_floor(at).y
			var top := maxf(ground,canal_level+0.35)
			var height := top-(canal_level-0.6)
			scenery.add_box(Vector3(1.2,height,12.2),Transform3D(canal.basis,Vector3(at.x,canal_level-0.6+height*0.5,at.z)),look,shade,false,Color("#bdb7a7"))
	# Lane buoys every 12.5 m, and four crews of eight.
	for lane in range(1,6):
		var offset := -CANAL.y+lane*CANAL.y*2.0/6.0
		for k in range(int(CANAL.x*2.0/12.5)):
			var at := middle+along*(-CANAL.x+6.0+k*12.5)+across_canal*offset+Vector3.UP*0.12
			scenery.add_box(Vector3(0.35,0.3,0.35),Transform3D(Basis.IDENTITY,at),look,flat,false,
				Color("#f2f0ea") if k%4 else Color("#e8732c"),true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1968
	for crew in range(4):
		var offset := -CANAL.y+(crew+1.5)*CANAL.y*2.0/6.0
		var at := middle+along*rng.randf_range(-CANAL.x*0.7,CANAL.x*0.7)+across_canal*offset+Vector3.UP*0.2
		scenery.add_box(Vector3(0.6,0.35,17.0),Transform3D(canal.basis,at),look,shade,false,Color("#f4f1e8"),true)
		for seat in range(8):
			var rower := at+along*(-6.3+seat*1.8)+Vector3.UP*0.45
			scenery.add_box(Vector3(0.45,0.7,0.35),Transform3D(canal.basis,rower),look,shade,false,Color("#2f7a52"),true)
			scenery.add_box(Vector3(7.0,0.06,0.12),Transform3D(canal.basis,rower+Vector3.UP*0.05),look,flat,false,Color("#d8d4c8"),true)
	# The finish tower and a covered stand on the far bank, away from the road, short of the end.
	var road_side := signf((road((bends[2].y+bends[3].x)*0.5)-canal.origin).dot(across_canal))
	across_canal = -across_canal*road_side
	var finish := middle+along*(CANAL.x-110.0)+across_canal*(CANAL.y+14.0)
	var foot := forest_floor(finish)
	if clear_of_road(foot,30.0):
		var turn := canal.basis*Basis(Vector3.UP,PI*0.5)
		scenery.add_box(Vector3(6.0,14.0,6.0),Transform3D(canal.basis,foot+Vector3.UP*7.0),look,shade,true,Color("#e6e1d4"))
		scenery.add_box(Vector3(7.2,3.0,7.2),Transform3D(canal.basis,foot+Vector3.UP*15.5),look,shade,false,Color("#5d7f86"))
		for row in range(6):
			var step := foot+across_canal*(4.0+row*1.6)-along*28.0+Vector3.UP*(0.6+row*0.8)
			scenery.add_box(Vector3(1.6,1.2+row*0.8,40.0),Transform3D(canal.basis,step-Vector3.UP*(0.6+row*0.4)),look,shade,true,Color("#cfc8b6"))
		scenery.add_box(Vector3(12.0,0.4,42.0),Transform3D(canal.basis,foot+across_canal*8.0-along*28.0+Vector3.UP*9.0),look,shade,false,Color("#c8402f"))
		for post: float in [-20.0,0.0,20.0]:
			scenery.add_box(Vector3(0.4,9.0,0.4),Transform3D(turn,foot+across_canal*13.5-along*(28.0+post)+Vector3.UP*4.5),look,shade,true,Color("#9a9a92"))

# The Palacio de los Deportes: a low dome of faceted copper on a concrete ring, beyond the first
# corners where it shows over the park.
const PALACIO_RADIUS := 62.0
var palacio_at := Vector3.INF
func build_palacio() -> void:
	for s: float in [bends[1].y+40.0,bends[0].x-80.0,bends[2].y+80.0]:
		for lane: float in [190.0,230.0,270.0]:
			for side: float in [-1.0,1.0]:
				var base := forest_floor(road(s,side*lane))
				if not clear_of_road(base,PALACIO_RADIUS+45.0): continue
				lay_palacio(base)
				return

func lay_palacio(base: Vector3) -> void:
	palacio_at = base
	var ring := CylinderMesh.new()
	ring.top_radius = PALACIO_RADIUS
	ring.bottom_radius = PALACIO_RADIUS+1.0
	ring.height = 7.0
	ring.radial_segments = 24
	ring.rings = 1
	ring.material = material(Color("#cdc6b5"))
	var wall := MeshInstance3D.new()
	wall.name = "PalacioRing"
	wall.mesh = ring
	wall.position = base+Vector3.UP*2.5
	add_child(wall)
	var dome := SphereMesh.new()
	dome.radius = PALACIO_RADIUS-0.5
	dome.height = 28.0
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

# A colonia of flat-roofed houses in bright colours beyond the park, behind the start straight.
const COLONIA_WALLS := [Color("#e57fa4"),Color("#e2a04a"),Color("#4e8fc7"),Color("#6dbb8c"),Color("#efe7d6"),
	Color("#c8583a"),Color("#f0d264"),Color("#9b6bb3")]
func build_colonia() -> void:
	var houses := Town.new(self,1963)
	houses.wall_colours = COLONIA_WALLS
	houses.pitched_share = 0.0
	houses.floors = Vector2i(1,3)
	houses.tall_share = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1964
	var s: float = bends[16].y+260.0
	var end: float = bends[0].x+length_m-260.0
	while s<end:
		var lane := 120.0
		while lane<250.0:
			var p := road(fposmod(s,length_m),-(lane+rng.randf_range(-2.0,2.0)))
			houses.plot(Vector2(p.x,p.z),rng.randf_range(7.0,11.0),rng.randf_range(8.0,12.0),atan2(-direction(fposmod(s,length_m)).x,-direction(fposmod(s,length_m)).z)+rng.randf_range(-0.15,0.15))
			lane += rng.randf_range(11.0,14.0)
		s += rng.randf_range(11.0,14.0)

# Race-weekend dressing (dressing.gd), not from the map, for the first half of the lap, which
# the Foro Sol's stands do not reach: stands round the outside of Curva 1, Curva 4, Curva 6 and
# the Esses, fans on the grass banks, walls with boards down both long straights, crowds on the
# way into the braking corners, and villages of tents, low buildings and parked cars in the park.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_GREEN := Color("#317453")
const STAND_RED := Color("#c8402f")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	for i: int in [0,3,5,6,8,10]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		var k := 0
		while s<bend.y+20.0:
			# Each stand's footprint: rows reaching about 9 m back from 30 m out, 27 m long.
			var place := dressing.frame(s,side*34.5)
			if tree_allowed(place.origin) and dressing.allowed(s,side*34.5,place,Vector2(5.0,14.0)) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_GREEN if k%2==0 else STAND_RED,k%3==1,true)
				dressing.claim(place,Vector2(5.0,14.0))
			s += 30.0
			k += 1
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	dressing = Dressing.new(self)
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
	dressing.villages(rng,tree_allowed,Color("#efe7d6"),STAND_GREEN)
	dressing.fill_infield(1966,tree_allowed,Color("#efe7d6"),STAND_GREEN)

# Whether a tree, or a piece of the dressing, may stand at this ground point: off the canal, the
# Palacio's ground and the slopes the fans stand on.
func tree_allowed(location: Vector3) -> bool:
	if Dressing.in_crowd(crowd_ground,Vector2(location.x,location.z)): return false
	if canal_distance(Vector2(location.x,location.z))<10.0: return false
	if palacio_at!=Vector3.INF and Vector2(location.x-palacio_at.x,location.z-palacio_at.z).length()<PALACIO_RADIUS+12.0: return false
	return true

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Mexico City all round; the snow-capped volcanoes Popocatépetl and Iztaccíhuatl far to the
	# south-east, the Ajusco range to the south-west and the Sierra de Guadalupe to the north.
	return [[0,360,"city",1.0,0.45],[100,140,"snow",2.8,0.12],[195,245,"mountains",3.5,0.3],[325,35,"mountains",2.2,0.35]]
