extends "res://src/tracks/hill_track.gd"

# Jeddah Corniche Circuit: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/sa-2021.geojson
# The trace runs anticlockwise. Its first point is moved 206 m up the straight onto the start line,
# which lies 250 m beyond the timing line (the race is 250 m short of 50 laps), located from
# Formula 1 timing position data.
const LAP_METRES := 6174.0
const POINTS := [
	Vector2(0,0), Vector2(0,-229.1), Vector2(-5.36,-238.33), Vector2(-11.62,-241.42),
	Vector2(-45.42,-241.93), Vector2(-52.95,-246.74), Vector2(-59.03,-252.93), Vector2(-62.07,-262.55),
	Vector2(-61.53,-274.35), Vector2(-45.86,-302.6), Vector2(0.47,-364.91), Vector2(6.31,-374.31),
	Vector2(13.71,-394.34), Vector2(23.84,-452.69), Vector2(53.76,-637.54), Vector2(63.35,-673.87),
	Vector2(61.08,-687.69), Vector2(34.35,-710.46), Vector2(22.91,-724.6), Vector2(14.85,-738.41),
	Vector2(7.76,-768.45), Vector2(7.91,-796.02), Vector2(16.83,-826.58), Vector2(29.03,-848.49),
	Vector2(40.22,-859.82), Vector2(72.63,-884.94), Vector2(86.4,-899.97), Vector2(96.32,-917.14),
	Vector2(103.68,-946), Vector2(108.86,-997.23), Vector2(102.66,-1022.86), Vector2(96.6,-1032.92),
	Vector2(81.02,-1054.12), Vector2(73.38,-1065.31), Vector2(68.67,-1076.44), Vector2(70.37,-1099.95),
	Vector2(103.24,-1190.6), Vector2(113.17,-1209.41), Vector2(141.47,-1227.94), Vector2(160.72,-1233.45),
	Vector2(201.86,-1233.95), Vector2(214.36,-1236.02), Vector2(234.06,-1252.08), Vector2(254.73,-1290.14),
	Vector2(271.96,-1320.09), Vector2(301.8,-1361), Vector2(322.08,-1385.8), Vector2(345.83,-1430.32),
	Vector2(359.28,-1461.33), Vector2(370.18,-1497.67), Vector2(413.8,-1640.82), Vector2(465.6,-1827.35),
	Vector2(465.42,-1840.57), Vector2(459.94,-1859.02), Vector2(449.61,-1872.9), Vector2(431.36,-1887.25),
	Vector2(409.41,-1891.11), Vector2(393.18,-1888.68), Vector2(375.82,-1883.92), Vector2(356.66,-1865.91),
	Vector2(340.56,-1837.69), Vector2(332.64,-1810.08), Vector2(330.54,-1786.36), Vector2(343.05,-1721.08),
	Vector2(350.96,-1689.58), Vector2(352,-1647.27), Vector2(349.28,-1621.76), Vector2(341.85,-1587.28),
	Vector2(331.99,-1561.98), Vector2(318.64,-1533.17), Vector2(297.55,-1505.36), Vector2(276.41,-1482.86),
	Vector2(249.08,-1456.6), Vector2(225.21,-1430.57), Vector2(207.86,-1399.02), Vector2(200.4,-1375.95),
	Vector2(194.36,-1358.27), Vector2(183.43,-1347.09), Vector2(169.92,-1338.9), Vector2(151.95,-1335.53),
	Vector2(116.2,-1337.06), Vector2(86.7,-1325.53), Vector2(70.06,-1311.71), Vector2(61.08,-1298.22),
	Vector2(45.68,-1270.46), Vector2(32.76,-1237.16), Vector2(24.91,-1214.22), Vector2(18.28,-1187.81),
	Vector2(13.03,-1159.05), Vector2(12.68,-1120.98), Vector2(20.46,-1047.92), Vector2(23.79,-992.84),
	Vector2(20.12,-948.26), Vector2(12.09,-910.11), Vector2(-1.43,-875.37), Vector2(-10.86,-854.5),
	Vector2(-26.31,-808.08), Vector2(-28.17,-794.02), Vector2(-32.41,-771.73), Vector2(-32.92,-729.36),
	Vector2(-29.91,-701.42), Vector2(-23.48,-670.43), Vector2(-12.17,-622.37), Vector2(-5.7,-586.67),
	Vector2(-3.99,-550.47), Vector2(-7.24,-497.88), Vector2(-15.2,-460.88), Vector2(-26.82,-420.2),
	Vector2(-40.42,-383.95), Vector2(-56.04,-352.04), Vector2(-79.09,-310.21), Vector2(-89.17,-296.38),
	Vector2(-98.39,-283.79), Vector2(-101.77,-270.73), Vector2(-102.58,-256.55), Vector2(-97.76,-239.03),
	Vector2(-90.5,-226.09), Vector2(-72.66,-197.43), Vector2(-65.59,-178.2), Vector2(-61.33,-153.59),
	Vector2(-70.86,-71.77), Vector2(-77.4,-52.03), Vector2(-92.61,-31.84), Vector2(-118.94,-7.24),
	Vector2(-207.22,78.08), Vector2(-230.94,105.58), Vector2(-253.84,138.99), Vector2(-266.58,163.78),
	Vector2(-276.21,186.81), Vector2(-290.08,242.36), Vector2(-294.64,300.73), Vector2(-296.84,336.53),
	Vector2(-298.51,371.1), Vector2(-300.03,414.18), Vector2(-296.02,461.85), Vector2(-286.09,520.01),
	Vector2(-276.4,553.3), Vector2(-263.31,592.32), Vector2(-243.22,641.86), Vector2(-213.36,694.73),
	Vector2(-182.35,735.66), Vector2(-118.21,823.42), Vector2(-98.24,841.06), Vector2(-81.32,842.03),
	Vector2(-64.77,838.06), Vector2(-51.06,826.06), Vector2(-46.44,810.01), Vector2(-34.82,703.87),
	Vector2(-7.48,485.7), Vector2(-2.78,400.11), Vector2(-1.15,328.62)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data; several are flat-out kinks.
const BENDS := [
	[1,3,"TURN 1"], [4,9,"TURN 2"], [10,13,"TURN 3"], [14,16,"TURN 4"],
	[17,24,"TURN 5"], [25,28,"TURN 6"], [29,31,"TURN 7"], [32,35,"TURN 8"],
	[36,39,"TURN 9"], [40,42,"TURN 10"], [43,45,"TURN 11"], [46,48,"TURN 12"],
	[51,62,"TURN 13"], [64,70,"TURN 14"], [72,74,"TURN 15"], [76,79,"TURN 16"],
	[80,83,"TURN 17"], [87,90,"TURN 18"], [91,94,"TURN 19"], [95,100,"TURN 20"],
	[102,110,"TURN 21"], [112,116,"TURN 22"], [117,119,"TURN 23"], [120,122,"TURN 24"],
	[124,129,"TURN 25"], [133,139,"TURN 26"], [141,146,"TURN 27"]
]
const BRAKING := [0, 3, 12, 15, 21, 26]
# Turn 13 is banked at 12 degrees.
const TURN_13_BANK := 12.0
# The circuit stands on reclaimed shore that postdates the elevation surveys, which still show
# sea there. It is level, so the road is kept flat at about 5 m above the sea.
const HEIGHT := 5.0
# Catch fences stand this tall on the walls, in metres.
const FENCE_HEIGHT := 3.5
# Concrete walls line the street circuit this far from the centreline.
const WALL := 11.4
# The sea begins this far to the right of the return leg's centreline.
const SHORE := 70.0

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.324,-0.946)
	land_tint = Color("#b8a27c")
	city_tint = Color("#8d8f94")
	# Typical air temperature at the evening race, in °C.
	usual_temp_c = 27.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -300.0
	pit_to = 165.0
	pit_box_from = -150.0
	# The pit lane runs on the left of the start straight, inside the lap.
	pit_side = -1.0
	apply_profile([Vector2(0,HEIGHT),Vector2(LAP_METRES*0.5,HEIGHT),Vector2(LAP_METRES,HEIGHT)],LAP_METRES)
	apply_banking([[bends[12].x,bends[12].y,TURN_13_BANK]])
	# The Grand Prix runs after sunset under floodlights.
	night_race = true
	# The sprint ends after Turn 4.
	sprint_finish = bends[3].y+50

func _init() -> void:
	# Bare sand beside the shore.
	grass_color = Color("#cbb488")
	verge_color = Color("#bca57c")
	# Level ground around the circuit, not a hillside.
	hillside_grade = 0.0
	# The escape roads are asphalt.
	runoff_paved = true

# Paved escape roads beyond the heavy braking zones of Turn 1, Turn 4, Turn 22 and Turn 27;
# their real extent was not checked.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 3, 21, 26]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(_s: float,_side: float) -> bool:
	return true

# Concrete walls stand where the tyre walls would on a permanent circuit.
func build_barriers() -> void:
	pass

func build_scenery() -> void:
	build_start_bridge("J E D D A H")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	# Pit garages on the left of the start straight and a grandstand on the right.
	build_pit_garages(Color("#1f7a52"))
	for section in range(5):
		grandstand(LINE-90+section*29,18,27.5,6,Color("#2b8a5c"),true)
	crowd_spots.append(road(LINE-15,26)+Vector3.UP*3.0)
	# A stand outside the banked Turn 13.
	var banked: Vector2 = bends[12]
	var middle := (banked.x+banked.y)*0.5
	var outside := signf(bank_at(middle))
	grandstand(middle,outside*30,30,5,Color("#2b8a5c"))
	crowd_spots.append(road(middle,outside*34)+Vector3.UP*3.0)
	build_sea()
	build_towers()
	build_hospitality()
	build_city()

# Low white and sand-coloured blocks of the city fill the ground inland of the circuit, and
# towers rise beyond it to the east and north-east.
func build_city() -> void:
	var city := Town.new(self,2021)
	city.wall_colours = [Color("#e2dac8"),Color("#d6cab2"),Color("#c9bb9d"),Color("#e6e0d2"),Color("#bdaf94"),Color("#d3c6ab")]
	city.pitched_share = 0.0
	city.empty_share = 0.2
	city.floors = Vector2i(2,5)
	city.tall_share = 0.08
	city.tall_floors = Vector2i(8,14)
	city.build()
	city.skyline(30.0,150.0,150.0,1300.0,55,30.0,150.0)

# East of the whole circuit, measured in 40 m bands from south to north: the city lies inland, and
# the sea and the lagoon to the west of it.
const INLAND_BAND := 40.0
var inland_edge := {}
func town_allowed(location: Vector3) -> bool:
	var east := Vector2(-north.y,north.x)
	if inland_edge.is_empty():
		for point in centres:
			var at := Vector2(point.x,point.z)
			var band := floori(at.dot(north)/INLAND_BAND)
			for k in range(band-1,band+2):
				inland_edge[k] = maxf(inland_edge.get(k,-INF),at.dot(east))
	var spot := Vector2(location.x,location.z)
	var key := floori(spot.dot(north)/INLAND_BAND)
	return inland_edge.has(key) and spot.dot(east)>inland_edge[key]

# The Red Sea lies west of the return leg along the corniche, on the driver's right there.
func build_sea() -> void:
	var sea := SurfaceTool.new()
	sea.begin(Mesh.PRIMITIVE_TRIANGLES)
	sea.set_material(material(Color("#2f6f86")))
	var s := bends[23].y+40.0
	var to_s := bends[26].x-40.0
	while s<to_s:
		var end := minf(s+20.0,to_s)
		var corners: Array[Vector3] = []
		for lane: float in [SHORE,SHORE+900.0]:
			for station: float in [s,end]:
				# Heights are measured from the start line's road, so the sea lies just below it.
				var point := road(station,lane)
				point.y = road(station).y-1.2
				corners.append(point)
		add_quad(sea,corners[0],corners[1],corners[2],corners[3])
		s = end
	var water := MeshInstance3D.new()
	water.name = "Sea"
	water.mesh = sea.commit()
	add_child(water)

# Tower blocks of the city stand inland, east of the outward leg: on the driver's right there.
func build_towers() -> void:
	var leg := (bends[4].y+bends[5].x)*0.5
	var colors := [Color("#d8d1c2"),Color("#a9b9c0"),Color("#c9b79a"),Color("#e6e1d6")]
	for k in range(9):
		var s := leg-480+k*120
		var lane := 140.0+(k%3)*45
		var height := 40.0+float((k*37)%60)
		var tower := landmark_block(Vector3(24,height,24),s,lane,0.0,colors[k%4],60.0)
		if tower==null: continue
		for level in range(1,int(height/6)):
			var band := block(Vector3(24.4,0.8,24.4),tower.position+Vector3.UP*(level*6.0-height*0.5),Color("#3c4c56"))
			band.rotation.y = tower.rotation.y

# Low hospitality and team buildings stand just behind the walls on the inland side of the outward
# leg, so the street circuit is lined with buildings rather than open sand.
func build_hospitality() -> void:
	var colors := [Color("#ece7dc"),Color("#d9cfbd"),Color("#c9c3b6")]
	var k := 0
	var s := bends[3].y+60.0
	while s<bends[12].x-60.0:
		var height := 8.0+float(k%3)*3.5
		var lane := WALL+16.0+float(k%2)*6.0
		var building := landmark_block(Vector3(16,height,36),s,lane,0.0,colors[k%3])
		if building!=null:
			# A dark band of glazing along each floor and a roof slab that overhangs it.
			for floor_index in range(int(height/3.5)):
				var glazing := block(Vector3(16.3,1.5,34),building.position+Vector3.UP*(floor_index*3.5+2.0-height*0.5),Color("#33424b"))
				glazing.rotation.y = building.rotation.y
			var roof := block(Vector3(17.6,0.5,37.6),building.position+Vector3.UP*(height*0.5+0.25),Color("#f3efe6"))
			roof.rotation.y = building.rotation.y
		s += 170.0
		k += 1

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Red Sea to the west; the city inland, its towers highest to the east.
	return [[200,340,"sea",0,0],[20,170,"city",2.0,0.45],[340,20,"city",1.0,0.5],[170,200,"city",1.0,0.5]]
