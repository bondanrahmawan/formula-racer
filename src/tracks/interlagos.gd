extends "res://src/tracks/mapped_city.gd"

# Interlagos, Autodromo Jose Carlos Pace: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/br-1940.geojson
# The trace starts on the start/finish line and runs anticlockwise.
const LAP_METRES := 4309.0
# Half the widest road: about 14 m there and 13 m on average. No official width was found, so
# this is an estimate; road_profile.gd varies it by up to 2 m along the lap.
const HALF := 7.0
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
# Lap distance and altitude in metres: SRTM 30 m elevation sampled every 20 m along the mapped
# trace through OpenTopoData, gently smoothed and kept every 40 m. Preserves the drop through
# the Senna S and Curva do Sol down to the 745 m bowl at Descida do Lago, the infield climb
# through Ferradura and dip into Pinheirinho/Mergulho, and the steep climb up Subida dos Boxes.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,787.4), Vector2(40,786.8), Vector2(80,786.1), Vector2(120,786.5), Vector2(160,787.4), Vector2(200,787.5),
	Vector2(240,786.9), Vector2(280,785.4), Vector2(320,783.0), Vector2(360,780.6), Vector2(400,779.0), Vector2(440,778.0),
	Vector2(480,776.1), Vector2(520,774.8), Vector2(560,774.1), Vector2(600,773.3), Vector2(640,771.7), Vector2(680,770.1),
	Vector2(720,769.2), Vector2(760,768.3), Vector2(800,766.6), Vector2(840,764.4), Vector2(880,762.3), Vector2(920,761.4),
	Vector2(960,761.7), Vector2(1000,761.7), Vector2(1040,760.0), Vector2(1080,757.5), Vector2(1120,756.0), Vector2(1160,755.6),
	Vector2(1200,755.7), Vector2(1240,755.5), Vector2(1280,754.4), Vector2(1320,752.6), Vector2(1360,751.4), Vector2(1400,750.2),
	Vector2(1440,747.9), Vector2(1480,745.9), Vector2(1520,745.2), Vector2(1560,745.2), Vector2(1600,745.6), Vector2(1640,745.7),
	Vector2(1680,745.8), Vector2(1720,746.1), Vector2(1760,747.3), Vector2(1800,750.2), Vector2(1840,753.6), Vector2(1880,755.5),
	Vector2(1920,756.3), Vector2(1960,758.4), Vector2(2000,762.1), Vector2(2040,765.5), Vector2(2080,767.4), Vector2(2120,768.9),
	Vector2(2160,770.4), Vector2(2200,771.5), Vector2(2240,771.2), Vector2(2280,770.3), Vector2(2320,768.8), Vector2(2360,766.5),
	Vector2(2400,763.9), Vector2(2440,761.9), Vector2(2480,761.3), Vector2(2520,762.7), Vector2(2560,765.0), Vector2(2600,767.5),
	Vector2(2640,770.2), Vector2(2680,772.5), Vector2(2720,773.6), Vector2(2760,772.3), Vector2(2800,769.4), Vector2(2840,766.2),
	Vector2(2880,763.1), Vector2(2920,759.8), Vector2(2960,757.0), Vector2(3000,754.9), Vector2(3040,753.1), Vector2(3080,751.7),
	Vector2(3120,751.1), Vector2(3160,751.7), Vector2(3200,753.3), Vector2(3240,755.2), Vector2(3280,756.9), Vector2(3320,758.5),
	Vector2(3360,760.2), Vector2(3400,762.5), Vector2(3440,765.9), Vector2(3480,769.6), Vector2(3520,773.3), Vector2(3560,776.9),
	Vector2(3600,779.4), Vector2(3640,780.8), Vector2(3680,781.7), Vector2(3720,782.6), Vector2(3760,783.9), Vector2(3800,785.4),
	Vector2(3840,785.2), Vector2(3880,783.3), Vector2(3920,781.3), Vector2(3960,780.5), Vector2(4000,781.3), Vector2(4040,782.6),
	Vector2(4080,783.1), Vector2(4120,782.3), Vector2(4160,781.3), Vector2(4200,781.9), Vector2(4240,784.4), Vector2(4280,786.7),
	Vector2(4309,787.4)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,15,"S DO SENNA"], [16,29,"CURVA DO SOL"], [37,52,"DESCIDA DO LAGO"],
	[60,72,"FERRADURA"], [76,85,"LARANJINHA"], [86,99,"PINHEIRINHO"],
	[107,114,"BICO DE PATO"], [116,127,"MERGULHO"], [132,138,"JUNÇÃO"]
]

# The middle of the pit lane from its entry before the start straight to its exit on the Reta
# Oposta, on the same plan as POINTS. OpenStreetMap way 33779109.
const PIT_LANE := [
	Vector2(-67.1,428.2), Vector2(-65.5,419.3), Vector2(-64.5,415.8), Vector2(-62.4,410.6), Vector2(-58.7,403.1), Vector2(-55.3,395.2),
	Vector2(-51.2,385.1), Vector2(-45.4,368.6), Vector2(-41.9,357.3), Vector2(-38.8,344.5), Vector2(-37.4,337.0), Vector2(-36.0,329.3),
	Vector2(-34.7,318.4), Vector2(-34.0,304.4), Vector2(-33.5,293.6), Vector2(-33.1,285.6), Vector2(-30.7,223.3), Vector2(-29.6,216.7),
	Vector2(-28.1,209.8), Vector2(-24.0,198.2), Vector2(-18.9,184.9), Vector2(-17.5,179.5), Vector2(-16.3,173.9), Vector2(-15.4,168.0),
	Vector2(-15.1,162.1), Vector2(-15.0,128.1), Vector2(-16.9,-252.8), Vector2(-17.5,-260.8), Vector2(-18.4,-264.6), Vector2(-21.2,-271.4),
	Vector2(-23.7,-275.3), Vector2(-26.4,-277.8), Vector2(-29.9,-280.0), Vector2(-33.7,-281.5), Vector2(-37.6,-282.0), Vector2(-43.4,-281.5),
	Vector2(-46.9,-280.8), Vector2(-74.2,-273.6), Vector2(-79.6,-271.7), Vector2(-83.3,-270.0), Vector2(-87.7,-268.4), Vector2(-110.2,-254.2),
	Vector2(-114.0,-251.9), Vector2(-120.3,-248.2), Vector2(-127.0,-244.9), Vector2(-133.7,-242.6), Vector2(-139.5,-242.1), Vector2(-146.6,-243.1),
	Vector2(-148.9,-244.0), Vector2(-154.5,-246.8), Vector2(-158.4,-249.9), Vector2(-161.9,-253.2), Vector2(-186.8,-279.0), Vector2(-194.4,-287.1),
	Vector2(-200.5,-293.4), Vector2(-212.5,-302.5), Vector2(-222.1,-308.8), Vector2(-232.3,-313.7), Vector2(-243.3,-317.3), Vector2(-256.7,-320.6),
	Vector2(-268.8,-322.0), Vector2(-279.5,-322.2), Vector2(-290.0,-321.2), Vector2(-303.1,-318.7), Vector2(-313.2,-315.5), Vector2(-321.9,-311.7),
	Vector2(-330.1,-307.6), Vector2(-337.2,-302.9), Vector2(-344.6,-297.5), Vector2(-350.8,-291.9), Vector2(-356.6,-286.4), Vector2(-365.4,-275.3),
	Vector2(-382.0,-252.8), Vector2(-402.8,-223.6), Vector2(-427.4,-188.1), Vector2(-442.0,-165.8), Vector2(-454.8,-145.8), Vector2(-472.3,-116.3),
	Vector2(-484.0,-96.0), Vector2(-501.4,-65.9), Vector2(-504.3,-61.7), Vector2(-506.3,-59.3), Vector2(-512.0,-54.4)
]

const Map := preload("res://src/tracks/interlagos_map.gd")
# Wall colours of the mapped buildings: São Paulo warm plaster, pit/paddock concrete,
# terracotta brick, apartment tower concrete/glass, and ochre/pastel hillside facades.
const FACADES := [Color("#e2d8c5"),Color("#c6c3b8"),Color("#c47758"),Color("#a6b3ba"),Color("#d6aa83")]

const BRAZIL_GREEN := Color("#1d8a46")
const BRAZIL_YELLOW := Color("#f0c419")

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.25,0.968)
	land_tint = Color("#4d623b")
	city_tint = Color("#8b929a")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 24.0
	set_road_width(HALF)
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Curva do Sol onto the Reta Oposta,
	# Sector 2 ends exiting Junção onto Subida dos Boxes.
	sector_splits = Vector2(bends[1].y+60.0-LINE,bends[8].y+40.0-LINE)/length_m
	# The pit lane runs on the left, inside the lap. It leaves the road on the climb to the start
	# straight and rejoins it on the Reta Oposta. Between, it swings away from the road on the way
	# in, and cuts across the inside of the Senna S and Curva do Sol on the way out.
	pit_from = -430.0
	pit_to = 850.0
	pit_taper = 85.0
	# The line is still on the pit side here; past it, it swings out for the left bend at the entry.
	pit_cross_from = -230.0
	pit_box_from = -100.0
	pit_side = -1.0
	pit_limit_from = 265.0
	pit_limit_to = 664.0
	for point: Vector2 in PIT_LANE: pit_survey.append(point*plan_scale)
	pit_stretches = [Vector2(85,265),Vector2(670,1195)]
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber: positive camber at Curva do Sol, Ferradura, Laranjinha,
	# and Junção so the car loads naturally through Interlagos's bowl corners.
	apply_banking([
		# The first left falls away under braking before the right-hand
		# change of direction. Split the combined Senna S at the inflection.
		[bends[0].x-20,bends[0].x+52,-1.65],
		[bends[0].x+112,bends[0].y-16,1.8],
		[bends[1].x,bends[1].y,3.5],
		[bends[3].x,bends[3].y,3.0],
		[bends[4].x,bends[4].y,3.0],
		[bends[8].x,bends[8].y,4.0]
	],40.0)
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
	upland_rise = 0.0
	upland_reach = Vector2(60.0,230.0)
	upland_seed = 1940
	# Subtropical São Paulo hillside grass and Interlagos's green-and-yellow kerbs.
	grass_color = Color("#567747")
	verge_color = Color("#67884d")
	curb_light = BRAZIL_YELLOW
	curb_dark = BRAZIL_GREEN

func has_outside_runoff(s: float) -> bool:
	# Runoff on the outside of Senna S, Curva do Sol, Descida do Lago, Ferradura,
	# Pinheirinho, Bico de Pato and Junção.
	for i in [0, 1, 2, 3, 5, 6, 8]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# Real-life Interlagos mixes paved tarmac run-off (Senna S, Curva do Sol, Junção) with
# gravel traps at Descida do Lago, Ferradura, Pinheirinho and Bico de Pato.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0, 1, 8]:
		if at>=bends[i].x-14 and at<=bends[i].y+12: return true
	return false

# Continuous green escape aprons. Keep the yellow bands on the kerbs.
func runoff_color_at(s: float) -> Color:
	return BRAZIL_GREEN if runoff_paved_at(s) else GRAVEL

# FIA São Paulo 2026, competition notes §18. Bends here group T3,
# T4–5 and T8–9. Only change the asphalt tint, leaving grip alone.
func asphalt_color(s: float) -> Color:
	var base := super.asphalt_color(s)
	if (s>=bends[1].y and s<bends[2].y) or (s>=bends[5].x and s<bends[5].y):
		return base.darkened(0.08)
	return base

func build_road() -> void:
	# Short blue exit marks in the existing kerb surfaces. Use the
	# final turn direction because several bend ranges contain esses.
	for bend: Vector2 in bends:
		var side := outside_of(Vector2(bend.y-36.0,bend.y))
		var s := floorf((bend.y-32.0)/STEP)*STEP
		while s<=bend.y+5.0:
			ribbon(s,s+STEP,side*(half_width+kerb_width(s,side)),side*(half_width+kerb_width(s,side)+0.28),
				0.024,Color("#296aa1"),Pavement.KERB)
			s += STEP
	super.build_road()

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Overhead sponsor bridges across the Reta Oposta and Subida dos Boxes.
	for site: Array in [[bends[1].y+240.0,Color("#245e3b"),BRAZIL_YELLOW],[LINE+3795.0,Color("#2c3f4d"),BRAZIL_GREEN]]:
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
		for bside: float in [-1.0,1.0]:
			var pfoot := forest_floor(mid+right*bside*half_span)
			var ph := maxf(2.0,deck_y+1.4-pfoot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,pfoot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_sh,false,stripe_c)

# Keep the surveyed street grid. Vary the repeating default storey estimates
# on the outer residential blocks only, leaving the paddock and infield alone.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	var p := outline[0]
	if (p.x>110 or p.y < -430) and is_equal_approx(height,4.8):
		var lot := Rect2(p,Vector2.ZERO)
		for point in outline: lot = lot.expand(point)
		if lot.size.x>14 and lot.size.y>14 and lot.get_area()<1150 and number%4==0:
			height += 3.0*(6+number%11)
			# Break up the tower roofline on existing residential lots.
			var centre := lot.get_center()
			var roof := PackedVector2Array()
			for vertex in outline: roof.append(centre.lerp(vertex,0.58))
			var top := -INF
			for vertex in outline: top = maxf(top,forest_floor(Vector3(vertex.x,0,vertex.y)).y)
			add_walls(surfaces,roof,top+height-0.3,top+height-0.3,top+height+3.2,Color("#999994"),number)
		else:
			height += 2.8*(number%3)
	super.add_building(surfaces,outline,height,underside,colour,number)
	# A coloured roof cap over the mapped pit suites. The former
	# freestanding control tower occupied the interior of these same buildings.
	if number<=11:
		add_canopy(surfaces,outline,height-0.1,0.65,Color("#306352"))

func build_scenery() -> void:
	build_start_bridge("I N T E R L A G O S")
	build_corner_boards(BENDS,[0, 2, 3, 5, 6, 8])
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the left of the start straight and a grandstand on the right.
	build_pit_garages(Color("#2f7a5a"))
	build_tribunes()
	build_stands()
	build_landmarks()
	build_lake()
	# Dressing that reuses the trackside pieces (trackside.gd), placed on ground still free.
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	# A concrete wall with a catch fence and boards along the climb from Junção to the pits.
	dressing.wall_run(LINE+CLIMB.x,LINE+CLIMB.y,-pit_side)
	build_lawn(dressing)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1940
	tree_mix = {"broadleaf":0.84,"palm":0.06,"conifer":0.10}
	map_woods()
	# The woods follow the map (mapped_tree_chance()), not the count.
	build_forest(rng,520)

const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_GREEN := Color("#285e56")

# The long roofed stands, as [name, lap distance from, to, metres from the centreline to the front,
# depth, depth of the open lower terrace], all on the driver's right, negative before the line. B, the Pit Stop Club and M
# are mapped in OpenStreetMap along the pit straight; R, at the start of the Reta Oposta, is read
# off the organiser's map.
const TRIBUNES := [
	["SectorB",-100.0,0.0,21.0,15.0,5.0],
	["PitStopClub",21.0,80.0,21.0,21.0,0.0],
	["SectorM",92.0,255.0,22.0,23.0,0.0],
	["SectorR",767.0,914.0,25.0,16.0,0.0],
]
func build_tribunes() -> void:
	var stand := Tribune.new(BRAZIL_YELLOW)
	for site: Array in TRIBUNES:
		stand.build(self,site[0],LINE+site[1],LINE+site[2],site[3],site[4],site[5],STAND_GREEN)
		keep_clear(site[1],site[2],1.0,BARRIER,site[3]+site[4]+3.0)

# The other stands on the organiser's 2026 map (f1saopaulo.com.br), which also sells 2027, as
# [name, lap distance from, to, side (1 right, -1 left), metres from the centreline to the front,
# depth, roofed]. A is mapped in OpenStreetMap and Gabriel Bortoleto (once H) shows on aerial
# photographs. The map is a drawing, so the ends of the others are estimates. T is drawn at the
# start of the climb; it stands on the open ground between the wooded slope after Junção and A.
const STANDS := [
	["D",273.0,346.0,1.0,48.0,16.0,true],
	["Gabriel Bortoleto",470.0,625.0,1.0,29.0,14.0,true],
	["G",930.0,1325.0,1.0,24.0,19.0,false],
	["Orange Tree Club",2085.0,2205.0,-1.0,24.0,12.0,true],
	["T",3574.0,3656.0,1.0,21.5,12.0,false],
	["A",3670.0,4207.0,1.0,21.5,13.0,false],
]
# The front of the L-shaped Porto Bank, in plan metres: beside the far end of the gravel outside
# Descida do Lago, then across the end of it, facing back up the Reta Oposta.
const PORTO := [Vector2(-736,316),Vector2(-749,343),Vector2(-761,369),Vector2(-738,380),Vector2(-715,392),Vector2(-691,403)]
const PORTO_DEPTH := 12.0
# The point on the corner the bank looks at.
const PORTO_VIEW := Vector2(-690,330)

# Each stand a bank of seats rising half a metre for each metre back: the open ones in one surface
# and the roofed ones in another.
func build_stands() -> void:
	var atlas := Tribune.new(BRAZIL_YELLOW)
	var open := Terraces.new(self,atlas.mat,BRAZIL_YELLOW)
	var covered := Terraces.new(self,atlas.mat,STAND_GREEN)
	for batch: Terraces in [open,covered]: batch.front_height = 2.8
	for stand: Array in STANDS:
		var from: float = stand[1]
		var to: float = stand[2]
		var side: float = stand[3]
		var front: float = stand[4]
		for run: Array in stand_runs(from,to,side,front,stand[5]):
			(covered if stand[6] else open).bank(run,stand[6])
		keep_clear(from,to,side,BARRIER,front+float(stand[5])+3.0)
		var middle := forest_floor(road(LINE+(from+to)*0.5,side*(front+8.0)))
		crowd_spots.append(middle+Vector3.UP*4.0)
		# The stands a driver sees across the braking zones mark them.
		if stand[0]=="D": landmark_spots.append(middle)
	var porto := porto_sections()
	covered.bank(porto,true)
	# The seats, and the open run-off between them and the corner.
	for section: Array in porto:
		clear_spot(Vector2(section[2],section[3])*plan_scale,PORTO_DEPTH+6.0)
		for share: float in [0.2,0.4,0.6,0.8]:
			clear_spot(Vector2(section[0],section[1]).lerp(PORTO_VIEW,share)*plan_scale,10.0)
	var corner := PORTO[2]*plan_scale
	landmark_spots.append(forest_floor(Vector3(corner.x,0,corner.y)))
	crowd_spots.append(landmark_spots[-1]+Vector3.UP*4.0)
	open.finish("Stands")
	covered.finish("CoveredStands")
	taken_ground.append_array(open.bays)
	taken_ground.append_array(covered.bays)

# Cross sections in plan metres about every 12 m along a stand's front, as runs of neighbouring
# sections. The stand is made shallower where another part of the lap passes close behind it, and
# leaves a gap where a mapped building stands.
func stand_runs(from: float, to: float, side: float, front: float, depth: float) -> Array:
	var laps := [from]
	var last := road(LINE+from,side*front)
	var at := from
	while at<to:
		at = minf(at+1.0,to)
		var here := road(LINE+at,side*front)
		if here.distance_to(last)>=12.0 or at>=to:
			laps.append(at)
			last = here
	var runs := []
	var run := []
	for lap: float in laps:
		var s := LINE+lap
		var near := road(s,side*front)
		var reach := depth
		while reach>6.0 and (not clear_of_road(road(s,side*(front+reach)),BARRIER+4.0) or near_pit_route(road(s,side*(front+reach)))): reach -= 2.0
		var rear := road(s,side*(front+reach))
		if not clear_of_road(near,BARRIER+2.0) or near_pit_route(rear) or in_building(flat(near),2.0) or in_building(flat(rear),2.0):
			if run.size()>1: runs.append(run)
			run = []
			continue
		run.append([near.x/plan_scale,near.z/plan_scale,rear.x/plan_scale,rear.z/plan_scale])
	if run.size()>1: runs.append(run)
	return runs

# Whether the back of a stand and its roof would reach the pit lane's own path.
func near_pit_route(at: Vector3) -> bool:
	return pit_route.nearest(at.x,at.z).x<8.5

# The Porto Bank's cross sections, square to its front and mitred where its two arms meet.
func porto_sections() -> Array:
	var sections := []
	for i in range(PORTO.size()):
		var before: Vector2 = (PORTO[i]-PORTO[maxi(i-1,0)]).normalized()
		var after: Vector2 = (PORTO[mini(i+1,PORTO.size()-1)]-PORTO[i]).normalized()
		var along := (before+after).normalized()
		var outward := along.orthogonal()
		if outward.dot(PORTO[i]-PORTO_VIEW)<0.0: outward = -outward
		var bend := maxf(along.dot(after if i==0 else before),0.6)
		var rear: Vector2 = PORTO[i]+outward*PORTO_DEPTH/bend
		sections.append([PORTO[i].x,PORTO[i].y,rear.x,rear.y])
	return sections

# Ground kept clear of trees: the stands and the view from them to the barrier. Each piece is
# filed by CLEAR_CELL square.
const CLEAR_CELL := 64.0
var clear_cells := {}
func on_clear_ground(at: Vector2) -> bool:
	for piece: Rect2 in clear_cells.get(Vector2i((at/CLEAR_CELL).floor()),[]):
		if piece.has_point(at): return true
	return false

func file_clear(piece: Rect2) -> void:
	for z in range(floori(piece.position.y/CLEAR_CELL),floori(piece.end.y/CLEAR_CELL)+1):
		for x in range(floori(piece.position.x/CLEAR_CELL),floori(piece.end.x/CLEAR_CELL)+1):
			var key := Vector2i(x,z)
			if not clear_cells.has(key): clear_cells[key] = []
			clear_cells[key].append(piece)

func clear_spot(at: Vector2, reach: float) -> void:
	file_clear(Rect2(at,Vector2.ZERO).grow(reach))

# Clears the ground from lap distance from to to, near to far metres out on one side, in pieces
# 8 m long.
func keep_clear(from: float, to: float, side: float, near: float, far: float) -> void:
	var s := from
	while s<to:
		var end := minf(s+8.0,to)
		var piece := Rect2(flat(road(LINE+s,side*near)),Vector2.ZERO)
		for corner: Vector3 in [road(LINE+s,side*far),road(LINE+end,side*near),road(LINE+end,side*far)]:
			piece = piece.expand(flat(corner))
		file_clear(piece)
		s += 8.0

# The Heineken Village: the open lawn inside Mergulho, Junção and the climb, the only spectator
# ground in the infield besides the clubs. Spectators stand behind the barrier in the stretches
# of LAWN_CROWDS (lap distance from, to), with hospitality tents behind them.
const LAWN := Vector2(2900.0,3560.0)
const LAWN_CROWDS := [[3040.0,3200.0],[3320.0,3540.0]]
var lawn_outline := PackedVector2Array()
func build_lawn(dressing: Dressing) -> void:
	var lap := LAWN.x
	while lap<=LAWN.y:
		lawn_outline.append(flat(road(LINE+lap,pit_side*(BARRIER+3.0))))
		lap += 20.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1943
	for stretch: Array in LAWN_CROWDS:
		dressing.hillside_crowd(LINE+stretch[0],LINE+stretch[1],pit_side,rng)
	for at: float in [3070.0,3120.0,3170.0,3400.0,3450.0]:
		var s := LINE+at
		var place := dressing.frame(s,pit_side*64.0)
		if not dressing.allowed(s,pit_side*64.0,place,Vector2(13,13)): continue
		dressing.claim(place,Vector2(13,13))
		dressing.hospitality(place)

# trackside.gd puts standing spectators at braking corners. The organiser sells no general
# admission, so there are none outside the stands and the lawn.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

func world_outline(flat_points: Array) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[i],flat_points[i+1])*plan_scale)
	return outline

static func box_round(outline: PackedVector2Array) -> Rect2:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	return bounds

# The woods and scrub mapped round the circuit (Map.WOODS, Map.SCRUB), as [outline, its box, the
# chance of a tree and of a bush], and the outline of the lap, inside which the rest is open grass.
var woods: Array = []
var lap_outline := PackedVector2Array()
var street_trees := FastNoiseLite.new()
func map_woods() -> void:
	for flat_points: Array in Map.WOODS:
		var outline := world_outline(flat_points)
		woods.append([outline,box_round(outline),Vector2(0.72,0.08)])
	for flat_points: Array in Map.SCRUB:
		var outline := world_outline(flat_points)
		woods.append([outline,box_round(outline),Vector2(0.30,0.35)])
	for i in range(0,centres.size()-1,12): lap_outline.append(flat(centres[i]))
	street_trees.seed = 1940
	street_trees.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	street_trees.frequency = 0.012

# How likely a tree and a bush are at a ground point, for woodland.gd: thick in the mapped woods,
# a few on the infield grass, and clumps among the houses outside.
func mapped_tree_chance(at: Vector2) -> Vector2:
	if Geometry2D.is_point_in_polygon(at,lawn_outline): return Vector2.ZERO
	for wood: Array in woods:
		if (wood[1] as Rect2).has_point(at) and Geometry2D.is_point_in_polygon(at,wood[0]): return wood[2]
	if Geometry2D.is_point_in_polygon(at,lap_outline): return Vector2(0.015,0.02)
	return Vector2(0.05+0.4*smoothstep(0.1,0.6,street_trees.get_noise_2dv(at)),0.02)

# The lake outside Descida do Lago, which the corner is named for, reaching along toward Junção:
# its mapped outline (Map.LAKE) is carved into a shallow basin under a level sheet of water, with
# a gentle shore round it. The ground near the road keeps its height for the embankment.
const SHORE := 24.0
const LAKE_ROAD_GAP := 46.0
var lake_outline := PackedVector2Array()
var lake_box := Rect2()
var lake_level := 0.0
func build_rolling_heights() -> void:
	super.build_rolling_heights()
	lake_outline = world_outline(Map.LAKE)
	lake_box = box_round(lake_outline)
	carve_lake()

# Metres from a ground point to the lake's shore, negative on the water; INF far from it.
func shore_distance(at: Vector2) -> float:
	if not lake_box.grow(SHORE+1.0).has_point(at): return INF
	var nearest := INF
	for k in range(lake_outline.size()):
		nearest = minf(nearest,at.distance_to(Geometry2D.get_closest_point_to_segment(at,lake_outline[k],lake_outline[(k+1)%lake_outline.size()])))
	return -nearest if Geometry2D.is_point_in_polygon(at,lake_outline) else nearest

func carve_lake() -> void:
	var shore := {}
	var rim := INF
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var d := shore_distance(at)
			if d>=SHORE or not clear_of_road(Vector3(at.x,0,at.y),LAKE_ROAD_GAP): continue
			var k := z*hill_columns+x
			shore[k] = d
			if d>=0.0 and d<grid_spacing: rim = minf(rim,hill_heights[k])
	lake_level = rim-0.4
	for k: int in shore:
		var d: float = shore[k]
		if d<0.0: hill_heights[k] = minf(hill_heights[k],lake_level-0.3-2.5*smoothstep(0.0,30.0,-d))
		else: hill_heights[k] = minf(hill_heights[k],lerpf(lake_level+0.2,hill_heights[k],smoothstep(0.0,SHORE,d)))

func build_lake() -> void:
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	water.set_normal(Vector3.UP)
	var corners := Geometry2D.triangulate_polygon(lake_outline)
	for t in range(0,corners.size(),3):
		var p: Array[Vector2] = [lake_outline[corners[t]],lake_outline[corners[t+1]],lake_outline[corners[t+2]]]
		if (p[1]-p[0]).cross(p[2]-p[0])<0.0: p = [p[0],p[2],p[1]]
		for point in p: water.add_vertex(Vector3(point.x,lake_level,point.y))
	water.set_material(water_material(Color("#3d5546")))
	var item := MeshInstance3D.new()
	item.name = "Lake"
	item.mesh = water.commit()
	add_child(item)

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not on_clear_ground(at) and shore_distance(at)>3.0 and not in_building(at,4.0)

# Whether trackside pieces may stand at a ground point: off the lake.
func on_dry_ground(location: Vector3) -> bool:
	return shore_distance(flat(location))>6.0

const CLIMB := Vector2(3357.0,4200.0)

# The hills round the circuit out to about 4 km, from the survey in interlagos_relief.gd
# (hill_track.gd build_skirt()).
const Relief := preload("res://src/tracks/interlagos_relief.gd")
func relief_data() -> Script:
	return Relief

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# São Paulo all round, its towers highest toward the city centre to the north.
	return [[320,30,"city",4.2,0.78],[30,80,"city",3.1,0.66],[80,208,"city",1.4,0.51],[208,320,"city",2.5,0.64]]
