extends "res://src/tracks/mapped_city.gd"

# Imola, Autodromo Enzo e Dino Ferrari: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/it-1953.geojson
# The trace starts on the start/finish line and runs anticlockwise.
const LAP_METRES := 4909.0
const POINTS := [
	Vector2(0,0), Vector2(0,-32.61), Vector2(40.92,-236.6), Vector2(47.6,-309.3),
	Vector2(47.47,-351.61), Vector2(25.56,-563.57), Vector2(-0.54,-667.48), Vector2(-9.28,-680.32),
	Vector2(-17.04,-686.42), Vector2(-24.18,-688.15), Vector2(-57.53,-695.33), Vector2(-68.17,-700.84),
	Vector2(-77.35,-713.67), Vector2(-127.47,-808.9), Vector2(-143.67,-823), Vector2(-529.37,-972.5),
	Vector2(-539.63,-974.19), Vector2(-552.07,-973.78), Vector2(-611.45,-956.59), Vector2(-620.9,-956.46),
	Vector2(-632.53,-961.63), Vector2(-640.51,-967.48), Vector2(-799.78,-1148.55), Vector2(-808.86,-1153.67),
	Vector2(-819.56,-1155.43), Vector2(-830.98,-1152.97), Vector2(-844.56,-1146.03), Vector2(-851.89,-1137.18),
	Vector2(-854.76,-1127.2), Vector2(-854.33,-1111.93), Vector2(-811.94,-817.06), Vector2(-809.14,-783.46),
	Vector2(-811.24,-733.72), Vector2(-815.98,-697.63), Vector2(-824.65,-648.44), Vector2(-833.19,-597.99),
	Vector2(-837.95,-571.84), Vector2(-834.39,-555.42), Vector2(-827.99,-543.02), Vector2(-812.1,-527.1),
	Vector2(-782.52,-511.27), Vector2(-720.03,-487.23), Vector2(-692.71,-481.8), Vector2(-661.78,-480.39),
	Vector2(-630.38,-485.67), Vector2(-460.31,-524.02), Vector2(-449.63,-523.69), Vector2(-437.33,-518.77),
	Vector2(-404.02,-498.23), Vector2(-360.95,-471.38), Vector2(-356.73,-463.4), Vector2(-355.47,-452.76),
	Vector2(-358.6,-445.32), Vector2(-374.39,-404.47), Vector2(-375.88,-391.96), Vector2(-367.29,33.96),
	Vector2(-369.55,39.48), Vector2(-382.16,44.98), Vector2(-393.22,49.11), Vector2(-395.94,53.76),
	Vector2(-396.04,62.74), Vector2(-323.67,231.87), Vector2(-311.37,253.17), Vector2(-261.48,323.35),
	Vector2(-224.01,363.4), Vector2(-184.01,402.14), Vector2(-88.64,496.76), Vector2(-74.59,515.97),
	Vector2(-63.96,536.9), Vector2(-6.54,661.61), Vector2(2.81,670.95), Vector2(17.4,672.1),
	Vector2(28.93,669.4), Vector2(108.46,630.46), Vector2(115.9,621.53), Vector2(118.77,611.79),
	Vector2(119.14,598.18), Vector2(116.22,587.33), Vector2(49.87,419.55), Vector2(25.93,359.99),
	Vector2(13.7,327.55), Vector2(6.86,299.25), Vector2(3.15,280.14)
]
# Lap distance and altitude in metres: EU-DEM 25 m elevation sampled every 20 m along the mapped
# trace through OpenTopoData, gently smoothed and kept every 40 m. Preserves the climb from Tosa
# to the 73 m Piratella crest, the dip into Acque Minerali, the climb to Variante Alta, and the
# steep plunge down to Rivazza.
# https://www.opentopodata.org/datasets/eudem/
const PROFILE := [
	Vector2(0,41.6), Vector2(40,41.8), Vector2(80,42.3), Vector2(120,43.2), Vector2(160,43.8), Vector2(200,43.5),
	Vector2(240,42.2), Vector2(280,41.7), Vector2(320,42), Vector2(360,43.3), Vector2(400,45.3), Vector2(440,45.8),
	Vector2(480,45), Vector2(520,44.1), Vector2(560,43.7), Vector2(600,43.7), Vector2(640,43.8), Vector2(680,44),
	Vector2(720,44.7), Vector2(760,45.2), Vector2(800,45.1), Vector2(840,44.6), Vector2(880,43.8), Vector2(920,43),
	Vector2(960,42.5), Vector2(1000,42.7), Vector2(1040,43.5), Vector2(1080,44.1), Vector2(1120,44.3), Vector2(1160,44.2),
	Vector2(1200,43.9), Vector2(1240,43.6), Vector2(1280,43.7), Vector2(1320,44.2), Vector2(1360,44.9), Vector2(1400,45.5),
	Vector2(1440,46.1), Vector2(1480,46.6), Vector2(1520,46.8), Vector2(1560,47), Vector2(1600,47.7), Vector2(1640,48.9),
	Vector2(1680,50.7), Vector2(1720,53.9), Vector2(1760,56.6), Vector2(1800,57.7), Vector2(1840,58.9), Vector2(1880,60.5),
	Vector2(1920,62), Vector2(1960,63.6), Vector2(2000,65.2), Vector2(2040,66.6), Vector2(2080,68.1), Vector2(2120,69.7),
	Vector2(2160,71), Vector2(2200,72.3), Vector2(2240,73.1), Vector2(2280,73.3), Vector2(2320,73.1), Vector2(2360,72.7),
	Vector2(2400,71.2), Vector2(2440,68.7), Vector2(2480,66.7), Vector2(2520,65.1), Vector2(2560,62.9), Vector2(2600,60.4),
	Vector2(2640,58.3), Vector2(2680,57), Vector2(2720,56.3), Vector2(2760,55.8), Vector2(2800,55.4), Vector2(2840,54.8),
	Vector2(2880,54.8), Vector2(2920,56), Vector2(2960,57.7), Vector2(3000,59.2), Vector2(3040,60.5), Vector2(3080,61.8),
	Vector2(3120,63.1), Vector2(3160,63.8), Vector2(3200,64.1), Vector2(3240,65.3), Vector2(3280,67.2), Vector2(3320,69.3),
	Vector2(3360,70.9), Vector2(3400,71.4), Vector2(3440,70.8), Vector2(3480,69.9), Vector2(3520,69.6), Vector2(3560,69.6),
	Vector2(3600,68.9), Vector2(3640,67.4), Vector2(3680,65.9), Vector2(3720,64.9), Vector2(3760,64.4), Vector2(3800,63.6),
	Vector2(3840,62.8), Vector2(3880,62), Vector2(3920,61), Vector2(3960,58.6), Vector2(4000,54.6), Vector2(4040,49.7),
	Vector2(4080,45.6), Vector2(4120,43.5), Vector2(4160,42.4), Vector2(4200,41.5), Vector2(4240,41.1), Vector2(4280,40.8),
	Vector2(4320,40.3), Vector2(4360,39.7), Vector2(4400,39.5), Vector2(4440,39.7), Vector2(4480,40.3), Vector2(4520,41),
	Vector2(4560,41.4), Vector2(4600,41), Vector2(4640,40.1), Vector2(4680,39.6), Vector2(4720,39.5), Vector2(4760,39.8),
	Vector2(4800,39.9), Vector2(4840,40.2), Vector2(4880,41), Vector2(4909,41.6)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[6,14,"TAMBURELLO"], [15,21,"VILLENEUVE"], [22,29,"TOSA"],
	[36,43,"PIRATELLA"], [45,54,"ACQUE MINERALI"], [55,60,"VARIANTE ALTA"],
	[69,72,"RIVAZZA 1"], [73,77,"RIVAZZA 2"]
]

const Map := preload("res://src/tracks/imola_map.gd")
# Wall colours of the mapped buildings: Emilia-Romagna ochre plaster, modern concrete pit/paddock,
# warm Italian terracotta/sienna, and cream limestone villas.
const FACADES := [Color("#d8be98"), Color("#a7aeb1"), Color("#b6684c"), Color("#e4dccb")]

# Half the widest road. Track-day guides give 14 m, most often of the figures from 9 to 15 m; no
# official width was found. road_profile.gd varies it by up to 2 m along the lap.
const HALF := 7.0

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.9999,-0.0136)
	land_tint = Color("#4c613e")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 20.0
	set_road_width(HALF)
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends climbing out of Tosa toward Piratella,
	# Sector 2 ends after Variante Alta on the descent toward Rivazza.
	sector_splits = Vector2(bends[2].y+180.0-LINE,bends[5].y+140.0-LINE)/length_m
	# OpenStreetMap's pit lane: it leaves the road just after the second Rivazza and rejoins on the
	# way to Tamburello. The taper is the mapped exit's, which narrows over about 260 m; the real
	# entry moves out in about half that, but the game has one length for both ends.
	pit_from = -540.0
	pit_to = 497.0
	pit_taper = 260.0
	pit_box_from = -100.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber: positive camber at Tosa, Acque Minerali, Rivazza 1 & 2,
	# and a slight off-camber natural crown over the crest at Piratella.
	apply_banking([
		[bends[2].x,bends[2].y,3.5],
		[bends[3].x,bends[3].y,-2.0],
		[bends[4].x,bends[4].y,3.5],
		[bends[6].x,bends[6].y,3.0],
		[bends[7].x,bends[7].y,3.0]
	],40.0)
	# The sprint ends after the Villeneuve chicane.
	sprint_finish = bends[1].y+50

func _init() -> void:
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 45.0
	upland_rise = 0.0
	# Warm Emilia-Romagna hillside grass and Imola's Italian tricolour kerbs.
	grass_color = Color("#657943")
	verge_color = Color("#75884c")
	curb_light = Color("#2d8a4e")
	curb_dark = Color("#c9332b")

# Outside run-off at Tamburello, Villeneuve, Tosa, Piratella, Acque Minerali, Variante Alta,
# and Rivazza 1 & 2.
func tyres_at(s: float) -> bool:
	for bend in bends:
		if s>bend.x-52 and s<bend.y+48: return true
	return false

func has_outside_runoff(s: float) -> bool:
	for i in [0,1,2,3,4,5,6,7]:
		if s>=bends[i].x-14 and s<=bends[i].y+10: return true
	return false

# The paved entry to Variante Alta gives way to gravel on the exit of
# Turn 15 (2025 FIA event notes). Use the same transition for grip and art.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	return at>=bends[5].x-14 and at<(bends[5].x+bends[5].y)*0.5

const TRICOLORE := [Color("#218351"),Color("#f3f0e7"),Color("#c4312c")]
func runoff_color_at(s: float) -> Color:
	if runoff_paved_at(s): return TRICOLORE[posmod(floori(s/8.0),3)]
	return GRAVEL

# Retain the existing kerb mesh, contact width and single pavement batch.
func kerb_paint(stripe: int, _paint: Color) -> Color:
	return TRICOLORE[posmod(stripe,3)]

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_s := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Torre beside the pit lane, past the garages. Follow the mapped footprint rather than building
	# another tower beside the grid. Seven levels share the static box batch.
	var ts := LINE+236.0
	var tf := verge_floor(ts,24.5)
	var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
	var red := Color("#b62e2a")
	var silver := Color("#b2b7b9")
	var glass := Color("#253844")
	scenery.add_box(Vector3(10.0,22.0,14.0),Transform3D(tb,tf+Vector3.UP*10.0),paint,flat_s,true,glass)
	for floor_index in 7:
		var centre := tf+Vector3.UP*(floor_index*3.0+2.65)
		scenery.add_box(Vector3(11.4,0.78,15.6),Transform3D(tb,centre),paint,flat_s,false,red if floor_index%2==0 else silver)
	for z: float in [-6.5,6.5]:
		scenery.add_box(Vector3(1.2,21.2,1.0),Transform3D(tb,tf+tb*Vector3(-5.0,10.5,z)),paint,flat_s,false,silver)
	landmark_spots.append(tf)
	# Raised pit suites with a projecting silver roof and continuous glazing
	# above the six mapped garage sections. Leave the team bays visible.
	for i in 6:
		var z := (170.8-i*39.5)*plan_scale
		var centre := forest_floor(Vector3((35.8-i*0.55)*plan_scale,0,z))
		var basis := Basis(Vector3.UP,0.015)
		scenery.add_box(Vector3(17.8,3.0,39.3),Transform3D(basis,centre+Vector3.UP*7.2),paint,flat_s,false,glass)
		scenery.add_box(Vector3(21.0,0.55,39.4),Transform3D(basis,centre+Vector3.UP*8.95+Vector3.LEFT),paint,flat_s,false,silver)
		scenery.add_box(Vector3(0.5,0.55,39.4),Transform3D(basis,centre+Vector3.UP*6.15+Vector3.LEFT*9.0),paint,flat_s,false,red)
	build_viale_bridge()

# Viale dei Colli, the public road that crosses over the descent to Rivazza on OpenStreetMap. Its
# place, its line and its route on both sides follow the map; the width, height and slope of its
# approaches are estimates.
const VIALE_AT := 3939.0
const VIALE_HALF := 4.0
const VIALE_HEIGHT := 7.2
const VIALE_ABUTMENT := 17.6
const VIALE_DESCENT := 0.08
const VIALE_STEP := 6.0
const ASPHALT := Color("#4a4c4e")
const BRIDGE_CONCRETE := Color("#b9b5aa")
const PARAPET := Color("#cbc7bc")
var bridge_station := 0.0
# Points along the approaches, kept free of trees and spectators, and the rectangle round them.
var viale_points := PackedVector2Array()
var viale_bounds := Rect2()

func build_viale_bridge() -> void:
	bridge_station = LINE+VIALE_AT
	var mid := road(bridge_station)
	# Toward the driver's right, within two degrees of square to the road.
	var line := Vector3(-0.791,0,0.612)
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pavement_profile.spans.append(Vector2(bridge_station,VIALE_HALF))
	var basis := Basis.looking_at(line,Vector3.UP)
	var top := mid+Vector3.UP*VIALE_HEIGHT
	var length := VIALE_ABUTMENT*2.0+1.2
	scenery.add_box(Vector3(VIALE_HALF*2.0,0.35,length),Transform3D(basis,top+Vector3.DOWN*0.175),paint,shade,false,BRIDGE_CONCRETE)
	scenery.add_box(Vector3(VIALE_HALF*2.0-0.8,0.06,length),Transform3D(basis,top+Vector3.UP*0.03),paint,shade,false,ASPHALT)
	for lane: float in [-3.3,-1.1,1.1,3.3]:
		scenery.add_box(Vector3(0.5,1.1,length),Transform3D(basis,top+Vector3.DOWN*0.9+basis.x*lane),paint,shade,false,Color("#a29e93"))
	# The abutments stand beside the braking approach to Rivazza.
	for end: float in [-1.0,1.0]: landmark_spots.append(forest_floor(mid+line*end*(VIALE_ABUTMENT+1.0)))
	for edge: float in [-1.0,1.0]:
		scenery.add_box(Vector3(0.3,1.35,length),Transform3D(basis,top+Vector3.UP*0.32+basis.x*edge*(VIALE_HALF-0.1)),paint,shade,false,PARAPET)
	# To the driver's right the road runs away from the circuit. To the left it turns back beside
	# the track, where it is held clear of the barrier. The third point is moved 3 m off the map's
	# line to pass a mapped house.
	var away := PackedVector3Array([mid+line*VIALE_ABUTMENT,mid+Vector3(-23.1,0,15.8),
		mid+Vector3(-85.2,0,35.4),mid+Vector3(-132.8,0,44.9)])
	build_viale_approach(away,top.y)
	var corner := mid-line*(VIALE_ABUTMENT+7.4)
	var along := line.cross(Vector3.UP)*-1.0
	if along.dot(direction(bridge_station))<0.0: along = -along
	build_viale_approach(PackedVector3Array([mid-line*VIALE_ABUTMENT,corner-line*VIALE_HALF]),top.y,0.0)
	scenery.add_box(Vector3(0.3,1.35,VIALE_HALF*2.0),Transform3D(Basis.looking_at(along,Vector3.UP),
		Vector3(corner.x,top.y+0.32,corner.z)-line*(VIALE_HALF-0.1)),paint,shade,false,PARAPET)
	var back := PackedVector3Array([corner-along*VIALE_HALF])
	for behind: float in [50.0,85.0,120.0,150.0]: back.append(road(bridge_station-behind,-22.0))
	build_viale_approach(back,top.y)

# One approach on a walled embankment along a plan route, from the height given down to the ground.
func build_viale_approach(route: PackedVector3Array, height: float, descent := VIALE_DESCENT) -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var before := height
	for i in route.size()-1:
		var from := Vector3(route[i].x,0,route[i].z)
		var to := Vector3(route[i+1].x,0,route[i+1].z)
		var steps := maxi(1,ceili(from.distance_to(to)/VIALE_STEP))
		var ahead := (to-from).normalized()
		var side := ahead.cross(Vector3.UP)
		for k in steps:
			var a := from.lerp(to,float(k)/steps)
			var b := from.lerp(to,float(k+1)/steps)
			var lowest := INF
			var highest := -INF
			for point: Vector3 in [a,b]:
				for lane: float in [-VIALE_HALF,0.0,VIALE_HALF]:
					var floor_y := forest_floor(point+side*lane).y
					lowest = minf(lowest,floor_y)
					highest = maxf(highest,floor_y)
			a.y = before
			b.y = maxf(before-a.distance_to(Vector3(b.x,before,b.z))*descent,highest+0.1)
			before = b.y
			var basis := Basis.looking_at(b-a,Vector3.UP)
			var centre := (a+b)*0.5
			var length := a.distance_to(b)+0.3
			var fill := centre.y-lowest+0.8
			scenery.add_box(Vector3(VIALE_HALF*2.0,fill,length),Transform3D(basis,centre-basis.y*fill*0.5),paint,shade,true,BRIDGE_CONCRETE)
			scenery.add_box(Vector3(VIALE_HALF*2.0-0.8,0.06,length),Transform3D(basis,centre+basis.y*0.03),paint,shade,false,ASPHALT)
			if centre.y-lowest>0.9:
				for edge: float in [-1.0,1.0]:
					# The side the road turns off by stays open.
					if descent==0.0 and k>0 and side.dot(direction(bridge_station))*edge<0.0: continue
					scenery.add_box(Vector3(0.3,1.0,length),Transform3D(basis,centre+basis.y*0.5+basis.x*edge*(VIALE_HALF-0.1)),paint,shade,false,PARAPET)
			var spot := flat(centre)
			taken_ground.append(Rect2(spot,Vector2.ZERO).grow(VIALE_HALF))
			viale_bounds = Rect2(spot,Vector2.ZERO) if viale_points.is_empty() else viale_bounds.expand(spot)
			viale_points.append(spot)

func on_viale(spot: Vector2, margin: float) -> bool:
	if viale_points.is_empty() or not viale_bounds.grow(margin).has_point(spot): return false
	for point in viale_points:
		if point.distance_squared_to(spot)<margin*margin: return true
	return false

func build_scenery() -> void:
	build_start_bridge("I M O L A")
	build_corner_boards(BENDS,[0,1,2,3,5,6])
	# The 20 m Torre Aruba footprint is represented by the detailed tower.
	build_buildings(Map.FOOTPRINTS.filter(func(item): return item[0]!=20 or item[2]!=1),FACADES)
	taken_ground.append_array(building_rects)
	build_pit_garages(Color("#b8463c"))
	Stands.build(self,Map.STANDS)
	build_landmarks()
	build_dressing()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1953
	# Frame the Santerno side and the approach to Rivazza with an
	# uneven line of poplars and lower broadleaf crowns.
	for j in [0,1,3,6]:
		for side: float in [-1,1]:
			var station := bends[j].x-174
			while station<bends[j].y+30:
				var lane := side*(27+4*sin(station*0.07))
				var foot := verge_floor(station,lane)
				if tree_allowed(foot) and ground_kind(flat(foot)) in [Ground.TREE,Ground.WOODED,Ground.PARKLAND]:
					var tall: bool = j<2 and side<0
					planted_rows.append(["poplar" if tall else "broadleaf",station,lane,1,12.0,(19 if tall else 13)+2*sin(station)])
				station += 12.5
	# The woods follow the map (mapped_tree_chance()), not the count.
	tree_mix = {"broadleaf":0.73,"poplar":0.21,"conifer":0.06}
	build_forest(rng,625)

const Stands := preload("res://src/tracks/imola_stands.gd")
const Dressing := preload("res://src/tracks/dressing.gd")
# The two lawns on the official 2025 map, where spectators sit on the grass of the hillside: from,
# to and side, in metres from the start line. Tosa's includes the bank mapped as Tribuna P; the
# Rivazza lawn runs from the first Rivazza to Tribuna R. The map is a drawing, so their ends are
# estimates.
const LAWNS := [[1761.0,2265.0,1.0],[4124.0,4430.0,-1.0]]
# Places to stand behind the barrier on the same map, estimated as well: inside Tamburello and
# outside the road down to Tosa.
const STANDING := [[860.0,940.0,-1.0],[1585.0,1635.0,1.0]]
func build_dressing() -> void:
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1955
	for lawn: Array in LAWNS:
		var slope := dressing.hillside_crowd(LINE+lawn[0],LINE+lawn[1],lawn[2],rng,open_ground)
		if not slope.is_empty(): crowd_ground.append(slope)
	for spot: Array in STANDING: dressing.crowd_line(LINE+spot[0],LINE+spot[1],spot[2],rng,open_ground)
	dressing.wall_straights()
	# trackside.gd puts spectators at every braking corner where their ground is free. Imola's
	# stand only where the map has them, so a small patch at the back of that ground is taken.
	for bend in bends:
		for side: float in [-1.0,1.0]:
			taken_ground.append(Rect2(flat(road(bend.x-70.0,side*(BARRIER+20.0))),Vector2.ZERO).grow(0.5))

# The slopes the hillside crowds stand on (dressing.gd hillside_crowd()), kept free of trees.
var crowd_ground: Array = []

func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not in_pits(location,6.0) and not Dressing.in_crowd(crowd_ground,flat(location)) \
		and not on_viale(flat(location),VIALE_HALF+4.5)

# Whether spectators may stand at a ground point: clear of buildings, stands and the mapped woods.
func open_ground(location: Vector3) -> bool:
	return tree_allowed(location) and ground_kind(flat(location)) not in [Ground.WOODED,Ground.BARE]

# What the map says of each of woodland.gd's squares.
enum Ground { OPEN, PARKLAND, WOODED, BARE, TREE }
# Trees line the river's banks for this many metres. That is an assumption: OpenStreetMap does
# not map the trees there.
const RIVERBANK := 15.0
var ground_kinds := PackedByteArray()
var ground_columns := 0
var ground_rows := 0

func ground_kind(at: Vector2) -> int:
	if ground_kinds.is_empty(): map_ground()
	var cell := ((at-ground_corner())/Woodland.SPACING).floor()
	if cell.x<0 or cell.y<0 or cell.x>=ground_columns or cell.y>=ground_rows: return Ground.OPEN
	return ground_kinds[int(cell.y)*ground_columns+int(cell.x)]

func ground_corner() -> Vector2:
	return Vector2(ground_centre.x-ground_size.x*0.5,ground_centre.z-ground_size.z*0.5)

# Later kinds go over earlier ones.
func map_ground() -> void:
	ground_columns = floori(ground_size.x/Woodland.SPACING)
	ground_rows = floori(ground_size.z/Woodland.SPACING)
	ground_kinds.resize(ground_columns*ground_rows)
	ground_kinds.fill(Ground.OPEN)
	for park: Array in Map.PARKS: mark_ground(plan_outline(park),Ground.PARKLAND)
	for wood: Array in Map.WOODS: mark_ground(plan_outline(wood),Ground.WOODED)
	for river: Array in Map.RIVER:
		for bank in Geometry2D.offset_polygon(plan_outline(river),RIVERBANK): mark_ground(bank,Ground.WOODED)
	for water: Array in Map.RIVER+Map.PONDS: mark_ground(plan_outline(water),Ground.BARE)
	for i in range(0,Map.TREES.size(),2):
		var cell := ((Vector2(Map.TREES[i],Map.TREES[i+1])*plan_scale-ground_corner())/Woodland.SPACING).floor()
		if cell.x>=0 and cell.y>=0 and cell.x<ground_columns and cell.y<ground_rows:
			ground_kinds[int(cell.y)*ground_columns+int(cell.x)] = Ground.TREE

func plan_outline(flat_points: Array) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[i],flat_points[i+1])*plan_scale)
	return outline

# Marks the squares whose middles lie in an outline.
func mark_ground(outline: PackedVector2Array, kind: Ground) -> void:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	var corner := ground_corner()
	var low := ((bounds.position-corner)/Woodland.SPACING).floor()
	var high := ((bounds.end-corner)/Woodland.SPACING).floor()
	for z in range(maxi(int(low.y),0),mini(int(high.y)+1,ground_rows)):
		for x in range(maxi(int(low.x),0),mini(int(high.x)+1,ground_columns)):
			if Geometry2D.is_point_in_polygon(corner+(Vector2(x,z)+Vector2(0.5,0.5))*Woodland.SPACING,outline):
				ground_kinds[z*ground_columns+x] = kind

# How likely a tree and a bush are at a ground point, for woodland.gd: thick woods, scattered
# trees in the parks, a few lone ones in the open, and one in every square with a mapped tree.
func mapped_tree_chance(at: Vector2) -> Vector2:
	match ground_kind(at):
		Ground.TREE: return Vector2(1.0,0.0)
		Ground.WOODED: return Vector2(0.8,0.0)
		Ground.PARKLAND: return Vector2(0.08,0.0)
		Ground.BARE: return Vector2.ZERO
	return Vector2(0.012,0.0)

# The hills round the circuit out to about 4 km, from the survey in imola_relief.gd
# (hill_track.gd build_skirt()).
const Relief := preload("res://src/tracks/imola_relief.gd")
func relief_data() -> Script:
	return Relief

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The first hills of the Apennines to the south, the town of Imola to the north.
	return [[110,270,"hills",3.0,0.65],[290,60,"city",0.7,0.5]]
