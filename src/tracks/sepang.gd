extends "res://src/tracks/mapped_city.gd"

# Sepang International Circuit: projected longitude/latitude in metres, rotated to put the start
# straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/my-1999.geojson
# The trace runs clockwise. The game's first point is the start line, where OpenStreetMap marks the
# start and finish (the race is exactly 56 laps, so the start and the timing line are one line);
# the map's own first point lies 302 m on down the start straight.
const LAP_METRES := 5543.0
const POINTS := [
	Vector2(0,0), Vector2(0,-302.11), Vector2(-1.67,-602.88), Vector2(0.49,-616.53),
	Vector2(7.65,-628.46), Vector2(17.28,-636.29), Vector2(29.84,-640.01), Vector2(43.63,-639.51),
	Vector2(57.66,-633.42), Vector2(67.63,-620.96), Vector2(71.41,-604.85), Vector2(66.34,-586.75),
	Vector2(51.53,-553.57), Vector2(52.54,-542.02), Vector2(61.33,-531.66), Vector2(72.74,-527.66),
	Vector2(88.28,-529.59), Vector2(104.58,-538.59), Vector2(134.86,-559.66), Vector2(153.02,-568.18),
	Vector2(174.13,-573.02), Vector2(195.11,-574.53), Vector2(218.61,-572.72), Vector2(276.05,-562.63),
	Vector2(302.52,-551.47), Vector2(329.14,-535.05), Vector2(345.88,-519.29), Vector2(364.25,-495.6),
	Vector2(377.76,-471.17), Vector2(384.87,-446.12), Vector2(419.05,-305.81), Vector2(451.54,-200.28),
	Vector2(476,-129.45), Vector2(492.67,-83.73), Vector2(497.71,-67.97), Vector2(496.39,-56.6),
	Vector2(489.42,-47.22), Vector2(476.74,-44.63), Vector2(368.95,-33.74), Vector2(313.29,-26.31),
	Vector2(245.62,-15.02), Vector2(219.09,-5.03), Vector2(199.77,6.97), Vector2(179.6,28.59),
	Vector2(165.65,50.47), Vector2(158.25,72.73), Vector2(155.55,94.92), Vector2(157.48,120.57),
	Vector2(165.58,147.26), Vector2(177.36,166.66), Vector2(213.08,205.49), Vector2(222.37,223.91),
	Vector2(229.78,252.33), Vector2(228.75,275.98), Vector2(223.86,299), Vector2(214.66,317.23),
	Vector2(199.95,333.03), Vector2(-44.75,516.43), Vector2(-56.04,516.67), Vector2(-68.43,511.04),
	Vector2(-142.64,470.93), Vector2(-149.05,460.08), Vector2(-151,447.67), Vector2(-147.56,263.36),
	Vector2(-154.51,89.5), Vector2(-162.79,-6.15), Vector2(-169.41,-15.68), Vector2(-181.28,-19.49),
	Vector2(-195.42,-12.56), Vector2(-237.84,51.91), Vector2(-253.82,65.5), Vector2(-276.57,74.12),
	Vector2(-299.8,77.57), Vector2(-332.34,74.29), Vector2(-359.38,67.76), Vector2(-385.64,59.62),
	Vector2(-418.55,40.94), Vector2(-451.63,14.23), Vector2(-458.93,0.41), Vector2(-460.07,-12.37),
	Vector2(-456.32,-26.45), Vector2(-448.01,-37.29), Vector2(-258.34,-234.49), Vector2(-251.78,-248.8),
	Vector2(-249.22,-267.65), Vector2(-252.84,-288.76), Vector2(-286.31,-368.53), Vector2(-291.17,-389.51),
	Vector2(-292.62,-414.12), Vector2(-290.76,-435.48), Vector2(-280.5,-474.79), Vector2(-267.22,-501.07),
	Vector2(-251.89,-517.6), Vector2(-219.04,-538.81), Vector2(-195.12,-545.32), Vector2(-180.84,-545.45),
	Vector2(-165.63,-534.37), Vector2(-158.49,-512.55), Vector2(-69.01,334.11), Vector2(-59.4,346.88),
	Vector2(-39.89,357.17), Vector2(-22.7,354.04), Vector2(-5.79,340.07), Vector2(0,315.45)
]
# Lap distance and altitude in metres, from the start line: NASA SRTM 30 m elevation sampled every
# 20 m along the mapped trace through OpenTopoData, with spikes of a single sample removed,
# smoothed over about 100 m and kept every 40 m. SRTM reads the roofs of the main grandstand and
# the pit building, so within 40 m of them, from the back straight round Turn 15 to just past the
# start line, the road runs straight between the heights either side. The road falls from Turn 1
# to its lowest point at Turn 3, climbs to Turn 4, and climbs again from the Turn 9 hairpin to its
# highest point at Turn 11.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,38.7), Vector2(40,38.9), Vector2(80,39), Vector2(120,39.1), Vector2(160,39.3), Vector2(200,39.4),
	Vector2(240,39.5), Vector2(280,39.7), Vector2(320,39.7), Vector2(360,39.7), Vector2(400,39.5), Vector2(440,39.5),
	Vector2(480,39.8), Vector2(520,40.2), Vector2(560,41), Vector2(600,42.4), Vector2(640,43.4), Vector2(680,43.2),
	Vector2(720,41.6), Vector2(760,38.7), Vector2(800,36.6), Vector2(840,36), Vector2(880,35.3), Vector2(920,33.4),
	Vector2(960,31.5), Vector2(1000,30), Vector2(1040,28.3), Vector2(1080,26.3), Vector2(1120,24.8), Vector2(1160,24.2),
	Vector2(1200,24.3), Vector2(1240,24.9), Vector2(1280,26), Vector2(1320,27.3), Vector2(1360,28.3), Vector2(1400,28.9),
	Vector2(1440,29.4), Vector2(1480,30.8), Vector2(1520,33.8), Vector2(1560,37.5), Vector2(1600,40), Vector2(1640,40.5),
	Vector2(1680,40), Vector2(1720,39.6), Vector2(1760,39.6), Vector2(1800,39.7), Vector2(1840,39.2), Vector2(1880,38.6),
	Vector2(1920,38.8), Vector2(1960,39.8), Vector2(2000,40.7), Vector2(2040,41.3), Vector2(2080,41.5), Vector2(2120,41),
	Vector2(2160,40.2), Vector2(2200,39.7), Vector2(2240,40), Vector2(2280,40.7), Vector2(2320,41), Vector2(2360,41),
	Vector2(2400,40.7), Vector2(2440,40), Vector2(2480,39.6), Vector2(2520,39.6), Vector2(2560,39.9), Vector2(2600,40.2),
	Vector2(2640,40.4), Vector2(2680,40.3), Vector2(2720,40), Vector2(2760,39.5), Vector2(2800,38.7), Vector2(2840,37.3),
	Vector2(2880,36.3), Vector2(2920,36.7), Vector2(2960,38.2), Vector2(3000,39.3), Vector2(3040,39.5), Vector2(3080,39.2),
	Vector2(3120,39.1), Vector2(3160,39.3), Vector2(3200,40.4), Vector2(3240,42.7), Vector2(3280,45.5), Vector2(3320,47.4),
	Vector2(3360,48.4), Vector2(3400,49.2), Vector2(3440,50.6), Vector2(3480,51.9), Vector2(3520,51.9), Vector2(3560,50.1),
	Vector2(3600,47.3), Vector2(3640,44.9), Vector2(3680,43.6), Vector2(3720,43.1), Vector2(3760,42.6), Vector2(3800,41.3),
	Vector2(3840,39), Vector2(3880,36.7), Vector2(3920,35.5), Vector2(3960,35.4), Vector2(4000,35.6), Vector2(4040,35.6),
	Vector2(4080,35.9), Vector2(4120,36.2), Vector2(4160,36), Vector2(4200,35.6), Vector2(4240,35.6), Vector2(4280,35.9),
	Vector2(4320,35.8), Vector2(4360,35.4), Vector2(4400,35.1), Vector2(4440,35.1), Vector2(4480,35.2), Vector2(4520,35.3),
	Vector2(4560,35.5), Vector2(4600,35.6), Vector2(4640,35.7), Vector2(4680,35.9), Vector2(4720,36), Vector2(4760,36.1),
	Vector2(4800,36.3), Vector2(4840,36.4), Vector2(4880,36.5), Vector2(4920,36.7), Vector2(4960,36.8), Vector2(5000,36.9),
	Vector2(5040,37.1), Vector2(5080,37.2), Vector2(5120,37.3), Vector2(5160,37.5), Vector2(5200,37.6), Vector2(5240,37.7),
	Vector2(5280,37.9), Vector2(5320,38), Vector2(5360,38.1), Vector2(5400,38.3), Vector2(5440,38.4), Vector2(5480,38.5),
	Vector2(5520,38.7), Vector2(5543,38.7)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering follows the
# corners OpenStreetMap names along the trace: Turn 1 is the right hairpin at the end of the start
# straight, Turn 9 the left hairpin, Turn 14 the right onto the back straight and Turn 15 the left
# hairpin onto the start straight.
const BENDS := [
	[2,11,"TURN 1"], [12,17,"TURN 2"], [18,28,"TURN 3"], [33,37,"TURN 4"],
	[40,49,"TURN 5"], [50,56,"TURN 6"], [57,59,"TURN 7"], [60,62,"TURN 8"],
	[65,68,"TURN 9"], [69,76,"TURN 10"], [77,81,"TURN 11"], [82,85,"TURN 12"],
	[86,93,"TURN 13"], [94,97,"TURN 14"], [98,103,"TURN 15"]
]
const BRAKING := [0, 3, 8, 13, 14]
const Map := preload("res://src/tracks/sepang_map.gd")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, cream and pale grey; and the
# concrete of the main grandstand and the white of its roof.
const FACADES := [Color("#f1efe9"),Color("#e8dcc4"),Color("#cfd0cc")]
const GRANDSTAND_CONCRETE := Color("#c9c6bd")
const GRANDSTAND_ROOF := Color("#f4f4f0")

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(0.997,0.077)
	land_tint = Color("#3f5c30")
	# Typical air temperature at the race, on a humid afternoon in Selangor, in °C.
	usual_temp_c = 31.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 4 onto the fast Turn 5/6 sweepers,
	# Sector 2 ends exiting Turn 11 approaching Turn 12.
	sector_splits = Vector2(bends[3].y+80.0-LINE,bends[10].y+90.0-LINE)/length_m
	# The pit lane runs on the right of the start straight, in front of the pit building. On the
	# map it leaves the road inside the Turn 15 hairpin and rejoins just before Turn 1; here it runs
	# beside the straight between them.
	pit_from = -290.0
	pit_to = 420.0
	pit_box_from = 60.0
	pit_side = 1.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber: positive camber through Turn 1, the fast Turn 5/6 sweepers,
	# the Turn 9 hairpin, and the heavy-braking Turns 14 and 15. Localized banking only subdivides
	# these corners so straight-line geometry stays lean.
	apply_banking([
		[bends[0].x,bends[0].y,3.0],
		[bends[4].x,bends[4].y,3.5],
		[bends[5].x,bends[5].y,3.5],
		[bends[8].x,bends[8].y,2.5],
		[bends[13].x,bends[13].y,3.0],
		# The 2016 reconstruction raised the inside by roughly one
		# metre. Spread the reverse slope across the playable road.
		[bends[14].x,bends[14].y,-3.55]
	],40.0)
	# The sprint ends after Turn 4.
	sprint_finish = bends[3].y+50

func _init() -> void:
	# The circuit sits on low rolling ground cut out of oil palm plantations: tropical grass
	# that rises and falls with the real Selangor SRTM hillsides beyond the road.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 50.0
	upland_rise = 0.0
	upland_reach = Vector2(60.0,240.0)
	upland_grade = 0.25
	upland_seed = 1999
	# Tropical Malaysian turf and Sepang's crimson-red and white kerbs.
	grass_color = Color("#587d3b")
	verge_color = Color("#648844")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#c82b2b")
	# Mixed gravel traps and paved asphalt run-off via runoff_paved_at(s).
	runoff_paved = false

# Outside run-off at the braking zones and fast sweepers: gravel traps at T1, T4, T7/T8, T9,
# T14 and T15, and paved asphalt run-off at T2, T5/T6 and T11/T12.
const RUNOFF_BENDS := [0, 1, 3, 4, 5, 6, 7, 8, 10, 11, 13, 14]
const PAVED_RUNOFF_BENDS := [1, 4, 5, 10, 11]
func has_outside_runoff(s: float) -> bool:
	for i in RUNOFF_BENDS:
		if s>=bends[i].x-14 and s<=bends[i].y+12: return true
	return false

func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in PAVED_RUNOFF_BENDS:
		if at>=bends[i].x-16 and at<=bends[i].y+14: return true
	return false

# Dark asphalt aprons at paved run-off bends, with crimson-and-white painted stripes along the
# fast Turn 5/6 sweepers.
const APRON_RED := Color("#b82c2c")
const APRON_WHITE := Color("#e8e6dc")
const APRON_ASPHALT := Color("#4c5056")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	if at>=bends[4].x-16 and at<=bends[5].y+14:
		return APRON_RED if posmod(floori(at/10.0),2)==0 else APRON_WHITE
	if runoff_paved_at(at):
		return APRON_ASPHALT
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-300 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,flat(location)) and not in_view(flat(location))

func town_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),8.0) and not Dressing.in_crowd(crowd_ground,flat(location)) and not in_view(flat(location))

# The ground between the barrier and the front of a stand set back from the road, which trees
# keep off so the seats see the track.
var view_ground: Array[PackedVector2Array] = []
func keep_view(from: float, to: float, side: float, lane: float) -> void:
	var near := PackedVector2Array()
	var far := PackedVector2Array()
	var s := from
	while s<=to:
		near.append(flat(road(s,side*BARRIER)))
		far.append(flat(road(s,side*lane)))
		s += 10.0
	far.reverse()
	near.append_array(far)
	view_ground.append(near)

func in_view(at: Vector2) -> bool:
	for ground in view_ground:
		if Geometry2D.is_point_in_polygon(at,ground): return true
	return false

# outside_of() compares the road's heading at a bend's two ends, which reads a hairpin of more than
# 180 degrees the wrong way round: Turn 1 turns right through more than that. Here the turn is
# summed along the bend instead.
func outside_of(bend: Vector2) -> float:
	var turn := 0.0
	var s := bend.x
	while s<bend.y:
		var a := direction(s)
		var b := direction(minf(s+STEP,bend.y))
		turn += Vector2(a.x,a.z).angle_to(Vector2(b.x,b.z))
		s += STEP
	return -1.0 if turn>0.0 else 1.0

# trackside.gd puts fans at the braking corners. Here the spectator map has them only in the stands,
# on the hillstands and behind the barrier where build_dressing() lines them up: woods, the paddock
# and run-off lie beside the other corners.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

func build_scenery() -> void:
	build_start_bridge("S E P A N G")
	build_corner_boards(BENDS,BRAKING)
	build_buildings(Map.FOOTPRINTS,FACADES)
	build_main_grandstand()
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight, in front of the pit building, and the seats of
	# the main grandstand on the left of both straights, under its roof.
	build_pit_garages(Color("#f2c12e"))
	stands(LINE-250,LINE+310,-1.0,18.0,8,STAND_YELLOW,false)
	stands(LINE-1050,LINE-520,-1.0,18.0,8,STAND_BLUE,false)
	crowd_spots.append(road(LINE+40,-26)+Vector3.UP*5.0)
	crowd_spots.append(road(LINE-800,-26)+Vector3.UP*5.0)
	# The seats down the back straight run on to the hairpin, and the four seating sections of the
	# tower stand round its apex, inside it under the round roof: short, so that they do not meet on
	# the tight inside of the curve.
	for k in range(2): grandstand(bends[14].x-90.0+k*28.0,-18.0,27.5,8,STAND_BLUE,false,true)
	for k in range(4): grandstand(bends[14].x+24.0+k*24.0,-18.0,14.0,8,STAND_YELLOW,false,true)
	# The covered K1 grandstand outside Turns 1 and 2, and F outside Turns 7 and 8 across from the
	# tower, where the circuit's spectator map puts them. Trees keep off the ground in front of both.
	stands(bends[0].x+40.0,bends[1].y,-1.0,45.0,10,STAND_YELLOW)
	keep_view(bends[0].x+26.0,bends[1].y+14.0,-1.0,45.0)
	stands(bends[6].x-10.0,bends[7].x+10.0,-1.0,42.0,10,STAND_BLUE)
	keep_view(bends[6].x-24.0,bends[7].x+24.0,-1.0,42.0)
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	build_landmarks()
	build_dressing()
	# Belts of rainforest trees and oil palms behind the tyre walls and farther out, and the edge
	# of the plantations beyond, so trees stand against the sky all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(2002,[Vector2(25.0,45.0),Vector2(60.0,95.0),Vector2(115.0,150.0)],{"broadleaf":0.55,"palm":0.45},tree_allowed,20.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	# Tropical Malaysian rainforest trees and Selangor oil palms.
	# Short plantation rows behind the sweeping section, clear of the
	# sightlines reserved for K1 and F.
	for j in [2,4,5,9,11]:
		for side: float in [-1,1]:
			var s := bends[j].x+8
			while s<bends[j].y:
				var lane := side*(32+2.8*sin(s*0.047))
				if tree_allowed(verge_floor(s,lane)):
					planted_rows.append(["palm",s,lane,1,11,14+2*cos(s)])
				s += 11.5
	tree_mix = {"broadleaf":0.52,"palm":0.48}
	build_forest(rng,750)

const PETRONAS_TEAL := Color("#00a19c")
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Race Control / Pit Timing Tower on the pit side near the northern end of the pit complex.
	var ts := LINE+355.0
	var tf := forest_floor(road(ts,28.0))
	if clear_of_road(tf,22.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.4,15.0,7.4),Transform3D(tb,tf+Vector3.UP*7.5),paint,shade,true,Color("#ebe9e1"))
		scenery.add_box(Vector3(10.2,3.6,10.2),Transform3D(tb,tf+Vector3.UP*16.2),paint,shade,false,Color("#2f3e4a"))
		scenery.add_box(Vector3(11.6,0.75,11.6),Transform3D(tb,tf+Vector3.UP*18.4),paint,shade,false,GRANDSTAND_ROOF)
		scenery.add_box(Vector3(7.8,0.85,7.8),Transform3D(tb,tf+Vector3.UP*11.0),paint,flat,false,APRON_RED)
		scenery.add_box(Vector3(7.8,0.55,7.8),Transform3D(tb,tf+Vector3.UP*12.0),paint,flat,false,STAND_YELLOW)
	for site: Array in [[bends[13].y+380.0,Color("#e8ecee"),PETRONAS_TEAL],[bends[3].x-210.0,Color("#2d3944"),APRON_RED]]:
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
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c9c6bd"))
		pavement_profile.spans.append(Vector2(bs,1.3))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.68,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat,false,stripe_c)

# Covered grandstands every 30 m from station from to station to, on a side (-1 left, 1 right),
# lane metres from the centreline, where the road, the pits and the buildings leave room.
func stands(from: float, to: float, side: float, lane: float, rows: int, accent: Color, covered := true) -> void:
	var s := from
	while s<=to:
		var spot := road(s,side*(lane+6.0))
		if not (in_building(flat(spot),6.0) or in_pits(spot,12.0)):
			grandstand(s,side*lane,27.5,rows,accent,covered,true)
		s += 30.0

# The main grandstand between the two straights: a concrete block behind the seats, 18 m in from
# the mapped outline so the seats of both sides fit in front of it, and the roof over all of it.
# The roof stands clear over the seats, so its outline is kept out of the ground other pieces
# avoid.
# Fold the canopy in 52 m bays above the mapped two-sided grandstand.
# The low edge meets the fascia and each ridge follows the taper of the stand.
func canopy_point(edge: Vector2, inner: Vector2, t: float, u: float, height: float) -> Vector3:
	var at := edge.lerp(inner,u)
	var fold := pow(absf(cos(t*PI)),1.5)
	var y := height+u*3.4+(1.0-u)*fold*2.8+sin(PI*u)*0.65
	return Vector3(at.x,y,at.y)

func build_main_grandstand() -> void:
	var surfaces := {}
	var outline := PackedVector2Array()
	for k in range(0,Map.GRANDSTAND.size(),2): outline.append(Vector2(Map.GRANDSTAND[k],Map.GRANDSTAND[k+1])*plan_scale)
	var number := 9000
	for core in Geometry2D.offset_polygon(outline,-18.0):
		if Geometry2D.is_polygon_clockwise(core): continue
		number += 1
		add_building(surfaces,core,16.0,0.0,GRANDSTAND_CONCRETE,number)
	var fabric := SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	fabric.set_material(material(GRANDSTAND_ROOF))
	for flat_points: Array in Map.GRANDSTAND_ROOF:
		var roof := PackedVector2Array()
		for k in range(0,flat_points.size(),2): roof.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		var high := -INF
		for p in roof: high = maxf(high,forest_floor(Vector3(p.x,0,p.y)).y)
		var top := high+16.0
		if flat_points==Map.GRANDSTAND_ROOF[0]:
			for k in range(88):
				var rows := PackedVector3Array()
				for j in range(2):
					var t := (k+j)/88.0
					var spine := Vector2(lerpf(-66,-37,t),lerpf(-320,266,t))*plan_scale
					for side in range(2):
						var x := lerpf(-126,-63,t) if side==0 else lerpf(-9,-10,t)
						var edge := Vector2(x*plan_scale,spine.y)
						for u: float in [0.0,0.5,1.0]:
							rows.append(canopy_point(edge,spine,t*11,u,top))
				if k%8==0:
					var post := rows[2]
					post.y -= 3.25
					scenery.add_box(Vector3(0.9,6.5,0.9),Transform3D(Basis.IDENTITY,post),material(Color.WHITE),GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,GRANDSTAND_ROOF)
				for i in [0,3]:
					add_quad(fabric,rows[i],rows[i]+Vector3.DOWN*0.35,rows[i+6],rows[i+6]+Vector3.DOWN*0.35)
				for i in [0,1,3,4]:
					add_quad(fabric,rows[i],rows[i+1],rows[i+6],rows[i+7])
					if k%4==0:
						add_quad(fabric,rows[i],rows[i+1],rows[i]+Vector3.DOWN*0.48,rows[i+1]+Vector3.DOWN*0.48)
		else:
			var centre := Vector3(-36*plan_scale,top+5.6,298*plan_scale)
			scenery.add_box(Vector3(1.2,10,1.2),Transform3D(Basis.IDENTITY,centre+Vector3.DOWN*3),material(Color.WHITE),GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,GRANDSTAND_ROOF)
			for k in range(72):
				var row := PackedVector3Array()
				for j in range(2):
					var angle := (k+j)*TAU/72
					var rim := Vector3(cos(angle),0,sin(angle))
					var lift := 2.4*pow(cos(3*angle),2)
					row.append(centre+rim*32*plan_scale+Vector3.UP*(lift-5.6))
					row.append(centre+rim*0.5)
				add_quad(fabric,row[0],row[1],row[2],row[3])
				if k%6==0:
					add_quad(fabric,row[0],row[1],row[0]+Vector3.DOWN*0.48,row[1]+Vector3.DOWN*0.48)
				add_quad(fabric,row[0],row[0]+Vector3.DOWN*0.35,row[2],row[2]+Vector3.DOWN*0.35)
	var membrane := MeshInstance3D.new()
	membrane.name = "PetalRoof"
	membrane.mesh = fabric.commit()
	add_child(membrane)
	for key: Vector2i in surfaces:
		var mesh := MeshInstance3D.new()
		mesh.name = "MainGrandstand"
		mesh.mesh = surfaces[key].commit()
		mesh.material_override = facade_material
		add_child(mesh)

# Race-weekend dressing (dressing.gd), not from the map: fans on the grass hillstands where
# OpenStreetMap puts them, walls with boards down the straights, and crowds on the way into the
# braking corners that have spectator ground beside them. The infield stays wooded with tropical broadleaf trees and oil palms rather
# than filled with generic lots.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_YELLOW := Color("#f2c12e")
const STAND_BLUE := Color("#1f4fa0")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2000
	# The hillstands, all outside the lap: K2 at Turns 2 and 3, G at Turns 4 to 6, E, D and C3 from
	# Turn 8 down to Turn 9, C at Turns 9 to 11 and B at Turns 12 and 13. F stands outside Turns 7
	# and 8 before them.
	for span: Vector2 in [Vector2(921,1108),Vector2(1609,2186),Vector2(2720,2956),Vector2(2955,3617),Vector2(3798,4233)]:
		var slope := dressing.hillside_crowd(LINE+span.x,LINE+span.y,-1.0,rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>450.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Fans behind the barrier only where the circuit has spectator ground beside a braking zone: on
	# the left into Turn 1, below the grandstand end and K1, and on the left into Turn 9, below the
	# C hillside. The right of those runs is pit exit, paddock and run-off.
	for i: int in [0,8]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,-1.0,rng,tree_allowed)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Low forested hills inland to the north-east and east.
	return [[20,140,"hills",1.2,0.35]]
