extends "res://src/tracks/hill_track.gd"

# Interlagos, Autodromo Jose Carlos Pace: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/br-1940.geojson
# The trace starts on the start/finish line and runs anticlockwise.
const LAP_METRES := 4309.0
const POINTS := [
	Vector2(0,0), Vector2(0,-234.4), Vector2(-0.03,-259.1), Vector2(-2.6,-274.01),
	Vector2(-10.97,-297.76), Vector2(-16.49,-305.28), Vector2(-25.49,-311.97), Vector2(-35.42,-314.65),
	Vector2(-46.95,-315.21), Vector2(-53.44,-313.68), Vector2(-75.41,-301.9), Vector2(-97.62,-287.19),
	Vector2(-105.73,-283.89), Vector2(-115.4,-283.06), Vector2(-124.51,-284.84), Vector2(-136.44,-292.4),
	Vector2(-159.68,-316.44), Vector2(-179.22,-331.13), Vector2(-194.4,-339.54), Vector2(-208.79,-345.32),
	Vector2(-222.2,-349.59), Vector2(-242.82,-352.39), Vector2(-258.96,-353), Vector2(-279.54,-351.08),
	Vector2(-299.83,-345.42), Vector2(-320.81,-336.25), Vector2(-338.75,-325.04), Vector2(-353.97,-312.09),
	Vector2(-366.09,-299.37), Vector2(-377.31,-284.47), Vector2(-427.38,-202.2), Vector2(-450.39,-160.37),
	Vector2(-489.55,-89.41), Vector2(-538.49,1.54), Vector2(-621.51,149.83), Vector2(-651.42,203.32),
	Vector2(-672.47,240.83), Vector2(-682.24,258.29), Vector2(-687.17,269.65), Vector2(-688.85,281.04),
	Vector2(-688.04,289.29), Vector2(-684.34,299.78), Vector2(-675.44,310.12), Vector2(-664.18,318.65),
	Vector2(-646.92,327.14), Vector2(-595.19,351.99), Vector2(-574.51,359.86), Vector2(-561.05,362.3),
	Vector2(-544.3,364.22), Vector2(-527.85,363.65), Vector2(-512.29,359.17), Vector2(-497.53,354.94),
	Vector2(-481.99,347.71), Vector2(-466.13,337.22), Vector2(-443.74,320.15), Vector2(-369,259.64),
	Vector2(-324.57,221.97), Vector2(-286.68,189.72), Vector2(-246.03,157.74), Vector2(-224.33,139.68),
	Vector2(-207.7,126.18), Vector2(-196.67,118.92), Vector2(-185.58,115.47), Vector2(-170.72,114.14),
	Vector2(-155.24,116.08), Vector2(-132.9,122.42), Vector2(-118.56,128.77), Vector2(-107.61,135.62),
	Vector2(-98.21,143.22), Vector2(-82.53,157.84), Vector2(-75.55,168.25), Vector2(-71.6,177.77),
	Vector2(-68.76,190.8), Vector2(-68.36,207.55), Vector2(-68.79,232.02), Vector2(-69.71,254.29),
	Vector2(-73.61,294.63), Vector2(-76.57,310.97), Vector2(-81.07,327.15), Vector2(-88.11,338.54),
	Vector2(-95.94,343.18), Vector2(-100.86,344.32), Vector2(-106.75,344.75), Vector2(-114.37,343.7),
	Vector2(-121.65,339.75), Vector2(-129,334.41), Vector2(-146.74,311.91), Vector2(-154.25,304.34),
	Vector2(-160.4,299.65), Vector2(-167.4,296.23), Vector2(-174.07,293.94), Vector2(-181.81,292.97),
	Vector2(-193.04,294.09), Vector2(-207.75,300.97), Vector2(-217.16,309.33), Vector2(-223.68,319.47),
	Vector2(-226.72,328.8), Vector2(-228.08,340.16), Vector2(-226.16,349.84), Vector2(-220.29,366.18),
	Vector2(-213.94,377), Vector2(-191.32,414.43), Vector2(-180.37,436.33), Vector2(-173.74,455.04),
	Vector2(-171.46,478.37), Vector2(-172.29,506.4), Vector2(-173.67,523.16), Vector2(-175.92,537.97),
	Vector2(-179.97,549.55), Vector2(-186.69,556.43), Vector2(-191.79,560.28), Vector2(-198.52,560.72),
	Vector2(-203.98,560.69), Vector2(-210.31,557.91), Vector2(-217.19,552.8), Vector2(-243.28,501.15),
	Vector2(-266.1,457.59), Vector2(-270.45,451.64), Vector2(-280.23,440.27), Vector2(-289.92,432.59),
	Vector2(-298.3,427.56), Vector2(-308.96,422.85), Vector2(-319.01,418.99), Vector2(-330.91,415.8),
	Vector2(-350.33,413.65), Vector2(-365.82,414.59), Vector2(-383.26,419.39), Vector2(-401.86,427.9),
	Vector2(-413.36,436.99), Vector2(-425.81,447.32), Vector2(-460.34,479.63), Vector2(-499.19,518.06),
	Vector2(-542.67,559.77), Vector2(-546.15,565.07), Vector2(-548.42,571.83), Vector2(-548.3,579.1),
	Vector2(-546.64,587.34), Vector2(-541.48,595.45), Vector2(-527.58,608), Vector2(-506.42,622.54),
	Vector2(-463.62,652.66), Vector2(-455,657.53), Vector2(-443.64,662.42), Vector2(-419.12,666),
	Vector2(-397.3,667.85), Vector2(-349.03,669.87), Vector2(-332.51,668.63), Vector2(-299.09,663.82),
	Vector2(-282.51,661.1), Vector2(-242.07,651.11), Vector2(-225.5,645.17), Vector2(-210.69,637.51),
	Vector2(-195.55,629.37), Vector2(-182.56,620.2), Vector2(-170.13,608.72), Vector2(-157.51,593.26),
	Vector2(-146.16,576.21), Vector2(-126.03,540.64), Vector2(-102.46,495.39), Vector2(-83.35,451.98),
	Vector2(-58.15,406.92), Vector2(-40.56,372.65), Vector2(-26.95,349.29), Vector2(-19.86,331.6),
	Vector2(-12.94,306.86), Vector2(-6.7,277), Vector2(-4.25,254.09), Vector2(-3.12,226.94),
	Vector2(-3.11,187.43), Vector2(-0.68,62.87)
]
# Lap distance and altitude in metres: SRTM 30 m elevation sampled every 20 m along the
# mapped trace through OpenTopoData, smoothed over about 50 m and kept every 100 m.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,786.8), Vector2(100,786.4), Vector2(200,787.5), Vector2(300,785.7), Vector2(400,780.4), Vector2(500,775.7),
	Vector2(600,773.1), Vector2(700,769.7), Vector2(800,766.4), Vector2(900,761.8), Vector2(1000,761.4), Vector2(1100,757),
	Vector2(1200,755.7), Vector2(1300,753.5), Vector2(1400,749.9), Vector2(1500,745.7), Vector2(1600,745.6), Vector2(1700,746),
	Vector2(1800,750.2), Vector2(1900,755.8), Vector2(2000,761.9), Vector2(2100,768), Vector2(2200,771.5), Vector2(2300,769.3),
	Vector2(2400,764.1), Vector2(2500,762.4), Vector2(2600,767.4), Vector2(2700,772.8), Vector2(2800,769.4), Vector2(2900,761.6),
	Vector2(3000,755.1), Vector2(3100,751.6), Vector2(3200,753.6), Vector2(3300,757.8), Vector2(3400,762.7), Vector2(3500,771.5),
	Vector2(3600,779.2), Vector2(3700,782.2), Vector2(3800,784.8), Vector2(3900,782.5), Vector2(4000,781.4), Vector2(4100,782.6),
	Vector2(4200,782.5), Vector2(4300,786.7), Vector2(4309,786.8)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,15,"S DO SENNA"], [16,29,"CURVA DO SOL"], [37,52,"DESCIDA DO LAGO"],
	[60,72,"FERRADURA"], [76,85,"LARANJINHA"], [86,99,"PINHEIRINHO"],
	[107,114,"BICO DE PATO"], [116,127,"MERGULHO"], [132,138,"JUNÇÃO"]
]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.25,0.968)
	land_tint = Color("#5a6b4c")
	city_tint = Color("#8b929a")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 24.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -220.0
	pit_to = 150.0
	pit_box_from = -100.0
	# The pit lane runs on the left of the start straight, inside the lap.
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
	# The sprint ends after the Senna S and Curva do Sol.
	sprint_finish = bends[1].y+50

func _init() -> void:
	# The circuit lies in a bowl between low hills on the edge of São Paulo: rolling ground that
	# follows the road down to the lake and back up to the pits, rather than a plain under it.
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 46.0
	upland_rise = 12.0
	upland_reach = Vector2(60.0,230.0)
	upland_seed = 1940
	grass_color = Color("#939b66")
	verge_color = Color("#8f9862")

func has_outside_runoff(s: float) -> bool:
	# Runoff on the outside of the heavy braking zones.
	for i in [0, 2, 5, 6, 8]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# At the end of the Reta Oposta, a cluster of city tower blocks rises beyond the outside of
# Descida do Lago, in line with the braking zone.
func build_landmarks() -> void:
	var lago := bends[2]
	var side := outside_of(lago)
	var towers := [[-70.0,85.0,44.0,"#d9c7a3"],[-40.0,120.0,58.0,"#a9b8b4"],[-10.0,95.0,36.0,"#c98f6b"],[25.0,135.0,52.0,"#e3ddd0"],[55.0,105.0,40.0,"#8fa3ad"]]
	for spec: Array in towers:
		var at: float = lago.x+float(spec[0])
		var tower := landmark_block(Vector3(16,spec[2],16),at,side*float(spec[1]),0.0,Color(spec[3]),20.0)
		if tower==null: continue
		# A darker band of windows near the top of each block.
		var band := block(Vector3(16.4,3.0,16.4),tower.position+Vector3.UP*(float(spec[2])*0.5-5.0),Color("#3b4a52"))
		band.rotation.y = tower.rotation.y
		for floor_row in range(3):
			var glazing := block(Vector3(16.2,1.2,16.2),tower.position+Vector3.UP*(floor_row*4.0),Color("#82969a"))
			glazing.basis = band.basis
	landmark_zones.append(Vector3(lago.x-110.0,lago.x+90.0,side))

func build_scenery() -> void:
	build_start_bridge("I N T E R L A G O S")
	build_corner_boards(BENDS,[0, 2, 3, 5, 6, 8])
	# Pit garages on the left of the start straight and a grandstand on the right.
	build_pit_garages(Color("#2f7a5a"))
	for section in range(4):
		grandstand(LINE-60+section*29,18,27.5,5,Color("#488369"),true)
	crowd_spots.append(road(LINE-15,26)+Vector3.UP*3.0)
	# A second stand on the outside of the Senna S, standing on the ground.
	var corner := bends[0]
	var middle := (corner.x+corner.y)*0.5
	var outside := 1.0 if Vector2(direction(corner.x).x,direction(corner.x).z).cross(Vector2(direction(corner.y).x,direction(corner.y).z))<0 else -1.0
	grandstand(middle,outside*30,24,4,Color("#488369"),false,true)
	crowd_spots.append(verge_floor(middle,outside*34)+Vector3.UP*3.0)
	# Stands along the climb to the line, on the slope outside the pits.
	for s: float in [length_m-470.0,length_m-440.0,length_m-410.0,length_m-380.0]:
		grandstand(s,30,28,6,Color("#e0b23a"),false,true)
	crowd_spots.append(verge_floor(length_m-425.0,34)+Vector3.UP*3.0)
	build_landmarks()
	build_lake()
	build_neighbourhoods()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1940
	tree_mix = {"broadleaf":0.7,"palm":0.2,"conifer":0.1}
	build_forest(rng,560)

# A lake in the infield inside Descida do Lago, which the corner is named for: the ground is
# carved into a shallow basin under a level sheet of water, with a gentle shore round it.
const LAKE := Vector2(70.0,42.0)
var lake_centre := Vector3.INF
var lake_heading := 0.0
var lake_level := 0.0
func build_rolling_heights() -> void:
	super.build_rolling_heights()
	var lago: Vector2 = bends[2]
	var inside := -outside_of(lago)
	for offset: float in [0.0,-60.0,60.0,-120.0,120.0]:
		for lane: float in [120.0,150.0,180.0]:
			var s := (lago.x+lago.y)*0.5+offset
			var at := road(s,inside*lane)
			if not clear_of_road(at,LAKE.x+45.0): continue
			lake_centre = at
			var ahead := direction(s)
			lake_heading = atan2(ahead.x,ahead.z)
			carve_lake()
			return

# Where a ground point lies in the lake's ellipse: 1 on its shore, less inside it.
func lake_reach(at: Vector2) -> float:
	if lake_centre==Vector3.INF: return INF
	var local := (at-Vector2(lake_centre.x,lake_centre.z)).rotated(lake_heading)
	return Vector2(local.y/LAKE.x,local.x/LAKE.y).length()

func carve_lake() -> void:
	var rim := INF
	for z in range(hill_rows):
		for x in range(hill_columns):
			var r := lake_reach(hill_origin+Vector2(x,z)*grid_spacing)
			if r>=1.0 and r<1.3: rim = minf(rim,hill_heights[z*hill_columns+x])
	if rim==INF:
		lake_centre = Vector3.INF
		return
	lake_level = rim-0.4
	for z in range(hill_rows):
		for x in range(hill_columns):
			var r := lake_reach(hill_origin+Vector2(x,z)*grid_spacing)
			var k := z*hill_columns+x
			if r<1.0: hill_heights[k] = minf(hill_heights[k],lake_level-0.3-2.5*(1.0-r*r))
			elif r<1.6: hill_heights[k] = minf(hill_heights[k],lerpf(lake_level+0.2,hill_heights[k],smoothstep(1.0,1.6,r)))

func build_lake() -> void:
	if lake_centre==Vector3.INF: return
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector3(lake_centre.x,lake_level,lake_centre.z)
	var ring: Array[Vector3] = []
	for k in range(33):
		var angle := TAU*k/32.0
		var local := Vector2(cos(angle)*LAKE.y,sin(angle)*LAKE.x).rotated(-lake_heading)
		ring.append(middle+Vector3(local.x,0,local.y))
	for k in range(0,32,2):
		add_quad(water,middle,ring[k],ring[k+2],ring[k+1])
	water.set_material(water_material(Color("#466f70")))
	var item := MeshInstance3D.new()
	item.name = "Lake"
	item.mesh = water.commit()
	add_child(item)

func tree_allowed(location: Vector3) -> bool:
	return lake_reach(Vector2(location.x,location.z))>1.25

# Hillside neighbourhoods of São Paulo pressed up to the circuit's edge: small houses of two
# and three storeys, packed close in bright paint and bare brick with flat roofs, climbing the
# slopes beyond Curva do Sol and outside Ferradura and Laranjinha.
const HOUSE_COLOURS := [Color("#e07a5f"),Color("#f2cc8f"),Color("#81b29a"),Color("#3d85c6"),Color("#e9e4d8"),
	Color("#b5654a"),Color("#a85544"),Color("#f4a259"),Color("#d16ba5"),Color("#c9c2b2")]
func build_neighbourhoods() -> void:
	var houses := Town.new(self,1941)
	houses.wall_colours = HOUSE_COLOURS
	houses.pitched_share = 0.0
	houses.floors = Vector2i(1,3)
	houses.tall_share = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1942
	for patch: Array in [[bends[1].y-40.0,bends[2].x-160.0,outside_of(bends[1])],
			[bends[3].x-60.0,bends[4].y+40.0,outside_of(bends[3])]]:
		var s: float = patch[0]
		while s<patch[1]:
			var lane := 62.0
			while lane<210.0:
				var p := road(s,float(patch[2])*(lane+rng.randf_range(-2.0,2.0)))
				houses.plot(Vector2(p.x,p.z),rng.randf_range(7.0,11.0),rng.randf_range(8.0,12.0),atan2(-direction(s).x,-direction(s).z)+rng.randf_range(-0.15,0.15))
				lane += rng.randf_range(11.0,14.0)
			s += rng.randf_range(11.0,14.0)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# São Paulo all round, its towers highest toward the city centre to the north.
	return [[320,70,"city",2.4,0.45],[70,320,"city",1.2,0.5]]
