extends "res://src/tracks/mapped_city.gd"

# Circuit de Barcelona-Catalunya, Montmeló: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/es-1991.geojson
# The map is the layout used since 2023, without the chicane before the last corner. The trace
# runs clockwise. Its first point is moved onto the start line, which lies 126 m beyond the timing
# line (the race is 126 m short of 66 laps), located from Formula 1 timing position data.
const LAP_METRES := 4657.0
const POINTS := [
	Vector2(0,0), Vector2(0,-206.76), Vector2(-0.81,-337), Vector2(-0.48,-470.59),
	Vector2(-1.24,-612.15), Vector2(-1.26,-660.11), Vector2(0.78,-672.17), Vector2(3.54,-681.52),
	Vector2(7.35,-687.34), Vector2(16.15,-694.59), Vector2(25.24,-699.52), Vector2(32.78,-701.91),
	Vector2(41.18,-702.47), Vector2(71.77,-702.28), Vector2(80.63,-703.52), Vector2(94.73,-708.6),
	Vector2(104.73,-714.89), Vector2(117.06,-727), Vector2(121.96,-737.17), Vector2(154,-820.56),
	Vector2(159.78,-830.11), Vector2(166.5,-838.81), Vector2(175.69,-850.12), Vector2(185.68,-858.77),
	Vector2(195.32,-864.84), Vector2(206.17,-870.88), Vector2(218.8,-876.74), Vector2(232.45,-880.21),
	Vector2(250.37,-882.03), Vector2(260.67,-881.29), Vector2(270.7,-879.72), Vector2(279.86,-878.13),
	Vector2(308.15,-867.56), Vector2(325.65,-856.63), Vector2(342.16,-842.59), Vector2(351.33,-831.15),
	Vector2(361.98,-817.36), Vector2(371.4,-801.61), Vector2(379.45,-783.68), Vector2(389.37,-753.4),
	Vector2(395.47,-727.8), Vector2(398.15,-706.37), Vector2(398.08,-688.06), Vector2(398.26,-454.53),
	Vector2(395.66,-444.61), Vector2(390.11,-433.9), Vector2(376.26,-419.52), Vector2(365.07,-414.18),
	Vector2(355.02,-411.4), Vector2(341.87,-410.74), Vector2(325.32,-412.67), Vector2(313.25,-416.24),
	Vector2(294.13,-427.86), Vector2(283.05,-438.75), Vector2(269.7,-458.07), Vector2(262.94,-470.37),
	Vector2(257.48,-485.59), Vector2(254.95,-502.26), Vector2(252.77,-529.14), Vector2(253.96,-696.64),
	Vector2(250.97,-706.06), Vector2(246.67,-713.21), Vector2(239.44,-720.48), Vector2(232.24,-724.1),
	Vector2(225.29,-726.55), Vector2(216.57,-726.97), Vector2(207.38,-724.87), Vector2(200.81,-722.18),
	Vector2(192.35,-714.22), Vector2(189.04,-709.64), Vector2(106.93,-585.4), Vector2(97.25,-565.5),
	Vector2(89.05,-543.39), Vector2(82.62,-518.32), Vector2(79.95,-497.58), Vector2(79.41,-397.11),
	Vector2(81.24,-383.28), Vector2(83.81,-374.52), Vector2(93.12,-363.95), Vector2(105.59,-357.09),
	Vector2(119.88,-354.39), Vector2(148.48,-355.19), Vector2(165.62,-353.11), Vector2(176.33,-349.99),
	Vector2(188.21,-344.86), Vector2(195.51,-340.92), Vector2(267.37,-290.5), Vector2(348.55,-233.87),
	Vector2(359.51,-222.25), Vector2(368.04,-208.7), Vector2(373.28,-197.41), Vector2(377.51,-186.01),
	Vector2(378.45,-170.31), Vector2(378.5,-159.3), Vector2(375.23,-141.08), Vector2(369.89,-126.29),
	Vector2(122.57,291.22), Vector2(114.32,306.53), Vector2(112.13,317.89), Vector2(113.22,326.8),
	Vector2(117.59,335.61), Vector2(126,343.19), Vector2(134.92,347.83), Vector2(144.9,349.95),
	Vector2(158.24,351.14), Vector2(176.84,348.37), Vector2(187.21,344.86), Vector2(200.74,338.7),
	Vector2(211.74,332.44), Vector2(222.09,324.99), Vector2(231.95,314.58), Vector2(243.31,296.39),
	Vector2(250.41,282.85), Vector2(257.39,259.27), Vector2(265.88,238.42), Vector2(273.56,226.88),
	Vector2(289.34,215.24), Vector2(300.55,211.2), Vector2(316.1,209.82), Vector2(330.51,211.78),
	Vector2(342.16,217.32), Vector2(353.4,224.7), Vector2(362.04,235.16), Vector2(365.84,240.25),
	Vector2(372.09,257.35), Vector2(373.07,271.71), Vector2(369.57,286.13), Vector2(327.64,412.67),
	Vector2(323.61,425.32), Vector2(316.8,438.55), Vector2(309.14,448.23), Vector2(296.77,459.04),
	Vector2(283.49,467.93), Vector2(269.5,473.19), Vector2(256.64,475.25), Vector2(227.85,475.11),
	Vector2(195.6,474.79), Vector2(167.09,473.56), Vector2(149.6,474.19), Vector2(89.01,473.98),
	Vector2(73.97,473.2), Vector2(62.96,470.4), Vector2(51.88,466.08), Vector2(41.16,459.82),
	Vector2(29.33,449.93), Vector2(19.79,439.77), Vector2(9.16,423.21), Vector2(2.13,406.74),
	Vector2(-0.82,375.35)
]
# Lap distance and altitude in metres, from the start line: the Spanish national 5 m terrain model
# (MDT05, © Instituto Geográfico Nacional, CC BY 4.0), made from airborne lidar, sampled every 20 m
# along the mapped trace, smoothed over about 60 m and kept every 40 m. The road falls about 8 m to
# Turn 1, then climbs nearly 30 m through the back of the lap to its highest point at Turn 12.
const PROFILE := [
	Vector2(0,120.2), Vector2(40,120.5), Vector2(80,120.2), Vector2(120,120.1), Vector2(160,120.0), Vector2(200,120.0),
	Vector2(240,119.8), Vector2(280,119.0), Vector2(319,118.2), Vector2(359,117.3), Vector2(399,116.3), Vector2(439,115.6),
	Vector2(479,114.9), Vector2(519,114.1), Vector2(559,113.8), Vector2(599,113.0), Vector2(639,113.0), Vector2(679,112.5),
	Vector2(719,112.7), Vector2(759,113.2), Vector2(799,114.2), Vector2(839,116.0), Vector2(879,118.0), Vector2(919,119.4),
	Vector2(958,121.0), Vector2(998,123.0), Vector2(1038,124.3), Vector2(1078,125.3), Vector2(1118,126.1), Vector2(1158,126.9),
	Vector2(1198,127.2), Vector2(1238,128.0), Vector2(1278,128.2), Vector2(1318,129.0), Vector2(1358,129.6), Vector2(1398,130.0),
	Vector2(1438,130.7), Vector2(1478,131.0), Vector2(1518,131.7), Vector2(1558,132.1), Vector2(1597,132.9), Vector2(1637,133.0),
	Vector2(1677,133.5), Vector2(1717,133.6), Vector2(1757,133.0), Vector2(1797,132.6), Vector2(1837,131.8), Vector2(1877,130.9),
	Vector2(1917,129.9), Vector2(1957,128.5), Vector2(1997,126.7), Vector2(2037,124.3), Vector2(2077,122.0), Vector2(2117,119.6),
	Vector2(2157,117.8), Vector2(2197,116.2), Vector2(2236,115.2), Vector2(2276,115.0), Vector2(2316,115.0), Vector2(2356,115.3),
	Vector2(2396,116.5), Vector2(2436,118.0), Vector2(2476,120.0), Vector2(2516,122.4), Vector2(2556,125.0), Vector2(2596,127.1),
	Vector2(2636,129.8), Vector2(2676,132.0), Vector2(2716,134.0), Vector2(2756,135.8), Vector2(2796,136.7), Vector2(2836,137.0),
	Vector2(2875,137.0), Vector2(2915,136.6), Vector2(2955,136.0), Vector2(2995,135.8), Vector2(3035,135.0), Vector2(3075,134.8),
	Vector2(3115,134.1), Vector2(3155,133.8), Vector2(3195,133.1), Vector2(3235,132.8), Vector2(3275,132.1), Vector2(3315,132.0),
	Vector2(3355,131.3), Vector2(3395,131.8), Vector2(3435,132.4), Vector2(3475,134.0), Vector2(3514,135.7), Vector2(3554,137.0),
	Vector2(3594,139.0), Vector2(3634,140.3), Vector2(3674,141.2), Vector2(3714,141.9), Vector2(3754,142.0), Vector2(3794,141.8),
	Vector2(3834,140.8), Vector2(3874,139.8), Vector2(3914,138.0), Vector2(3954,136.0), Vector2(3994,134.0), Vector2(4034,132.0),
	Vector2(4074,129.9), Vector2(4114,128.0), Vector2(4153,126.1), Vector2(4193,124.9), Vector2(4233,124.0), Vector2(4273,123.2),
	Vector2(4313,122.8), Vector2(4353,122.0), Vector2(4393,121.7), Vector2(4433,121.0), Vector2(4473,121.0), Vector2(4513,120.6),
	Vector2(4553,120.3), Vector2(4593,120.5), Vector2(4633,120.3), Vector2(4657,120.2)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data.
const BENDS := [
	[5,12,"TURN 1"], [13,18,"TURN 2"], [19,41,"TURN 3"], [43,58,"TURN 4"],
	[59,69,"TURN 5"], [70,74,"TURN 6"], [75,80,"TURN 7"], [81,85,"TURN 8"],
	[87,95,"TURN 9"], [96,104,"TURN 10"], [105,112,"TURN 11"], [113,126,"TURN 12"],
	[128,134,"TURN 13"], [139,148,"TURN 14"]
]
const BRAKING := [0, 3, 4, 6, 9, 11]

const Map := preload("res://src/tracks/barcelona_map.gd")
# Wall colours of the mapped buildings: warm Catalan stucco/cream, concrete pit & industrial halls,
# dark glass hospitality lounges (VIP Rooftop, Pit Lane Lounge, Panorama Village), and Catalan
# terracotta-red grandstand structures.
const FACADES := [Color("#e4dcc8"),Color("#cbc7be"),Color("#4b5863"),Color("#b84738")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.533,0.846)
	land_tint = Color("#717552")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 25.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Include the existing Can Gordi halls and the C-35 approaches. Extend by
	# whole 3-cell height samples to keep the original survey grid aligned.
	ground_size.x += 36.0*grid_spacing
	ground_centre.x -= 6.0*grid_spacing
	# Real 2023+ Formula 1 sectors: Sector 1 ends after Turn 3 approaching Turn 4,
	# Sector 2 ends on the back straight entering Turn 10 (La Caixa).
	sector_splits = Vector2(bends[3].x-50.0-LINE,bends[9].x-60.0-LINE)/length_m
	# The pit lane leaves the road before Turn 14 and rejoins before Turn 1, on the right of the
	# start straight, as OpenStreetMap shows it. Its entry road runs about 270 m before the lane
	# proper, where the speed limit starts.
	pit_from = -530.0
	pit_to = 340.0
	pit_taper = 270.0
	pit_box_from = -150.0
	# The profile's mean height, about 127 m, thins the air.
	apply_profile(PROFILE,LAP_METRES)
	# Localized real-life corner camber on Barcelona's high-speed right-handers: Turn 3 sweeping
	# arc, Turn 9 (Campsa), Turn 12 Stadium sweep, and Turn 14 onto the main straight.
	apply_banking([
		[bends[2].x,bends[2].y,3.5],
		[bends[8].x,bends[8].y,3.5],
		[bends[11].x,bends[11].y,3.0],
		[bends[13].x,bends[13].y,2.5]
	],40.0)
	# The sprint ends after Turn 4, where the first timing sector ends.
	sprint_finish = bends[3].y+50

func _init() -> void:
	rolling_terrain = true
	service_vehicles = true
	# Turns 2 and 5 are only 70 m apart, at different elevations.
	grid_spacing = 9.0
	terrain_margin = 12.0
	fill_grade = 0.14
	embankment_width = 32.0
	embankment_most = 36.0
	upland_rise = 0.0
	# Dry Mediterranean / Catalan hillside grass and Barcelona's red-and-yellow kerbs.
	grass_color = Color("#928f61")
	verge_color = Color("#849359")
	curb_light = Color("#e8c52c")
	curb_dark = Color("#c82e29")

# Outside run-off at Turns 1, 2, 3, 4, 5, 9, 10, 12, 13 and 14.
# FIA Barcelona 2026 competition notes. Mark the outer edge of the
# kerb, following its actual profile at both ends of each strip.
func build_road() -> void:
	for spec: Array in [[2,1,-20,32],[7,0,-28,8],[7,1,-10,26],[9,2,-14,14],[12,2,-16,16]]:
		var bend: Vector2 = bends[spec[0]]
		var side := outside_of(bend)
		var station := bend.x if spec[1]==0 else bend.y
		if spec[1]==2:
			station = (bend.x+bend.y)*0.5
			side = -side
		for i in range(floori((station+spec[2])/STEP),ceili((station+spec[3])/STEP)):
			var s := i*STEP
			var cell := boundaries.at(s,side)
			var a := edge_at(s,side)+cell.width
			var b := edge_at(s+STEP,side)+cell.next_width
			_draw_strip(s,s+STEP,side*Vector2(a,a+0.24),side*Vector2(b,b+0.24),0.025,Color("#287abb"),Pavement.MARKING)

	super.build_road()

func has_outside_runoff(s: float) -> bool:
	for i in [0, 1, 2, 3, 4, 8, 9, 11, 12, 13]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# Barcelona mixes deep gravel traps (Turns 1, 3, 4, 5, 9, 12) with paved asphalt run-off at
# the Turn 1/2 chicane exit, Turn 10 (La Caixa) hairpin, and Turn 14 final corner.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [1, 9, 13]:
		if at>=bends[i].x-14 and at<=bends[i].y+12: return true
	return false

# Catalan red-and-yellow striped tarmac run-off aprons on the paved zones.
const APRON_RED := Color("#b8322b")
const APRON_YELLOW := Color("#d8b228")
func runoff_color_at(s: float) -> Color:
	if s>=bends[12].x-12 and s<=bends[12].y+14: return Color("#538769")
	var at := fposmod(s,length_m)
	for i in [1, 9, 13]:
		if at>=bends[i].x-14 and at<=bends[i].y+12:
			return APRON_RED if posmod(floori(at/9.0),2)==0 else APRON_YELLOW
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+260 or s>length_m-320 or in_landmark_zone(s,side)

func build_scenery() -> void:
	build_start_bridge("C A T A L U N Y A")
	build_corner_boards(BENDS,BRAKING)
	# The two Rooftop halves cross the racing surface. Model them as one
	# raised span instead of letting the ground-building clipper split it.
	var buildings := Map.FOOTPRINTS.filter(func(item: Array) -> bool:
		var rooftop: bool = item[2]==2 and item[3][0]>130 and item[3][1]>180
		return item[2]!=3 and not rooftop)
	build_buildings(buildings+Venue.HALLS,FACADES)
	build_tribunes()
	build_venue()
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight and the main grandstand on the left.
	build_pit_garages(Color("#b3302c"))
	# A large screen beyond the outside of Turn 1 marks the end of the main straight.
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	build_landmarks()
	build_hillsides()
	build_dressing()
	plant_groves()
	# Belts of stone pine and holm oak behind the tyre walls and farther out on the slopes, so
	# trees stand against the sky all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(1995,[Vector2(35.0,55.0),Vector2(75.0,105.0)],{"stone_pine":0.6,"broadleaf":0.4},dressing_open,28.0)
	# Stone pine, holm oak and Mediterranean palms on the slopes around the circuit.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1991
	tree_mix = {"stone_pine":0.58,"broadleaf":0.36,"palm":0.06}
	build_forest(rng,545)

const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")

# The remote industrial blocks are only a few dozen triangles each.
# Group neighbouring facades into 480 m cells using the same facade shader.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float,
		colour: Color, number: int) -> void:
	var cell := Vector2i((outline[0]/(3.0*BUILDING_CELL)).floor())
	if not surfaces.has(cell): surfaces[cell] = batch()
	# The base builder can reverse the outline to orient the wall normals.
	var target := {}
	for point: Vector2 in [outline[0],outline[-1]]:
		target[Vector2i((point/BUILDING_CELL).floor())] = surfaces[cell]
	super.add_building(target,outline,height,underside,colour,number)

func build_tribunes() -> void:
	var principal := Tribune.new(STAND_RED)
	principal.build(self,"Principal",LINE-180,LINE+108,-19,24,9,STAND_RED,1.0)
	# Keep the original map exclusions for trees, vans and hillside fans.
	for item: Array in Map.FOOTPRINTS:
		if item[2]!=3 or item[0]>10: continue
		var outline := PackedVector2Array()
		var coords: Array = item[3]
		for i in range(0,coords.size(),2):
			outline.append(Vector2(coords[i],coords[i+1])*plan_scale)
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for p in outline: bounds = bounds.expand(p)
		building_rects.append(bounds)
		building_outlines.append(outline)
	# Simplified front/back pairs from the segmented Graderia footprints.
	var straight := Terraces.new(self,principal.mat,STAND_RED)
	for limits: Array in [[251,295,339,383],[412,450,489],[500,537,574],[582,631,679]]:
		var sections := []
		for z: int in limits: sections.append([-22,-z,-39,-z])
		straight.bank(sections)
	straight.bank([[-15,-775,-20,-782],[23,-799,19,-807]])
	straight.bank([[87,-795,80,-807],[127,-817,121,-829]])
	straight.bank([[211,-794,223,-774],[242,-824,254,-805]])
	straight.bank([[287,-706,311,-706],[288,-767,312,-767]],true)
	straight.finish("Recta")
	var stadium := Terraces.new(self,principal.mat,STAND_RED)
	# S, covered, in two parts up to the entry of Turn 9, and N beyond it.
	stadium.bank([[326.5,-291,338.5,-302.3],[355,-261.1,366.9,-272.4]],true)
	stadium.bank([[360,-260.4,369.1,-270.4],[383.3,-239.3,392.3,-249.3]],true)
	stadium.bank([[389,-237,397,-245],[420,-207,429,-211],[428,-185,435,-184],[413,-124,430,-120]])
	stadium.bank([[100,294,90,288],[85,318,76,312],[71,341,62,336]])
	stadium.bank([[269,169,269,146],[298,168,298,146],[350,179,354,157]])
	stadium.bank([[351,180,361,160],[378,193,388,174]])
	# G wraps around the outside of the stadium, facing back into Turn 12.
	stadium.bank([[386,195,403,179],[406,226,432,231],[415,275,438,279],
		[406,320,430,325],[383,362,407,367],[361,405,385,410],[348,446,371,454]])
	stadium.bank([[345,454,369,467],[334,478,355,488]])
	stadium.bank([[318,499,333,511],[333,482,350,496]])
	stadium.bank([[67,510,65,520],[162,526,161,536]])
	stadium.finish("Estadi")
	for index: int in [0,8,9,11,13]:
		var bend := bends[index]
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,outside_of(bend)*36)+Vector3.UP*3)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Red-and-white Catalunya timing scoreboard tower on the inside right approaching Turn 1.
	var ts := bends[0].x-85.0
	var tf := forest_floor(road(ts,27.0))
	if clear_of_road(tf,20.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(3.4,18.0,3.4),Transform3D(tb,tf+Vector3.UP*9.0),paint,shade,true,Color("#eceae2"))
		for band in range(3):
			scenery.add_box(Vector3(3.6,2.2,3.6),Transform3D(tb,tf+Vector3.UP*(4.0+band*5.4)),paint,flat_shade,false,STAND_RED)
		for face: float in [-1.75,1.75]:
			scenery.add_box(Vector3(2.4,13.5,0.1),Transform3D(tb,tf+Vector3.UP*10.5+tb*Vector3(0,0,face)),paint,flat_shade,false,Color("#1e2328"))
		scenery.add_box(Vector3(4.0,0.8,4.0),Transform3D(tb,tf+Vector3.UP*18.4),paint,shade,false,STAND_RED)
		scenery.add_box(Vector3(0.28,5.0,0.28),Transform3D(tb,tf+Vector3.UP*21.3),paint,flat_shade,false,Color("#eceae2"))
	# Overhead pedestrian / sponsor bridges across the main straight (before Turn 1) and back
	# straight (between Turn 9 Campsa and Turn 10 La Caixa).
	for site: Array in [[bends[0].x-240.0,Color("#e8e4da"),STAND_RED],[bends[9].x-240.0,Color("#3c4b57"),STAND_GOLD]]:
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
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_shade,false,stripe_c)

func build_hillsides() -> void:
	# Pines outside Turn 3, behind the fans as in the orthophoto, and outside Turn 6: [bend, lane].
	for row: Array in [[2,54.0],[5,42.0]]:
		var bend := bends[row[0]]
		var lane: float = outside_of(bend)*row[1]
		var s := lerpf(bend.x,bend.y,0.45)
		planted_rows.append(["stone_pine",s,lane,8,8.5,9.0])
		for k in range(8): keep_clear(road(s+k*8.5,lane))
	var sixth := bends[5]
	var hedge := lerpf(sixth.x,sixth.y,0.45)+8
	planted_rows.append(["bush",hedge,outside_of(sixth)*27,21,1.55,1.35])
	for k in range(0,21,3): keep_clear(road(hedge+k*1.55,outside_of(sixth)*27))
	build_outcrops()

# Race-weekend dressing (dressing.gd): fans on the general admission banks and walls with boards
# down the main straight. Generic infield lots and villages are omitted now that real
# OSM paddock, grandstand and Montmeló buildings populate the terrain.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_GOLD := Color("#c9a13a")
const STAND_RED := Color("#b3302c")
# The general admission banks, as [from, to, side, nearest lane, furthest lane] in metres from the
# start line, side -1 left and 1 right. The places come from the published ticket plans and their
# edges from the PNOA orthophoto: between the service road behind the gravel and the trees. The
# terraces inside Turn 2 are on no plan, but the photo shows them and the footbridge that leads there.
const BANKS := [
	[758,806,1,28,46],
	[940,1404,-1,38,50],
	[940,1500,1,23,45],
	[1502,1902,1,23,42],
	[2046,2230,-1,23,46],
	[2232,2272,-1,26,48],
	[2274,2418,-1,37,55],
	[2420,2628,-1,26,50],
	[3015,3095,-1,26,48],
	[3097,3185,-1,21,35]
]
# In front of S and N, where nothing may grow between the seats and the road.
const STAND_VIEW := [2636,2836,-1,0,46]

# The ground from the barrier to the back of every bank, in BANK_CELL squares, kept free of trees.
const BANK_CELL := 6.0
var bank_cells := {}
func bank_cell(at: Vector2) -> Vector2i:
	return Vector2i((at/BANK_CELL).floor())

func mark_banks() -> void:
	for area: Array in BANKS+[STAND_VIEW]:
		var s: float = area[0]
		while s<=area[1]:
			var lane := BARRIER
			while lane<=area[4]+3.0:
				bank_cells[bank_cell(flat(road(LINE+s,area[2]*lane)))] = true
				lane += 3.0
			s += 3.0

func build_dressing() -> void:
	gather_boxes(self)
	mark_banks()
	var dressing := Dressing.new(self)
	dressing.mark_taken()

	var rng := RandomNumberGenerator.new()
	rng.seed = 1993
	for area: Array in BANKS:
		dressing.hillside_crowd(LINE+area[0],LINE+area[1],area[2],rng,off_buildings,area[4]-BARRIER,2,
			Dressing.SHIRTS,area[3]-BARRIER)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])

# trackside.gd puts fans at the braking corners. Here everyone is in a stand or on the banks above:
# gravel, car parks and service roads lie beside those corners.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

func tree_allowed(location: Vector3) -> bool:
	var code := parcel(location)
	if code!=97 and code!=101: return false
	return open_ground(location)

func off_buildings(location: Vector3) -> bool:
	return not in_building(flat(location),4.0)

func open_ground(location: Vector3) -> bool:
	return off_buildings(location) and not bank_cells.has(bank_cell(flat(location)))

# Ground the hedges, the stone pines planted with them and the limestone outcrops keep: the
# outcrops are drawn as instances and the planted rows are planted last, so the dressing cannot
# find them for itself. Filed by KEEP_CELL square.
const KEEP_CELL := 32.0
const KEEP_GAP := 12.0
var kept := {}
func keep_clear(at: Vector3) -> void:
	var key := Vector2i(floori(at.x/KEEP_CELL),floori(at.z/KEEP_CELL))
	if not kept.has(key): kept[key] = []
	kept[key].append(Vector2(at.x,at.z))

# Whether a piece of the dressing may stand at this ground point: off the fans' banks and clear
# of the hedges, planted pines, mapped buildings and outcrops.
func dressing_open(location: Vector3) -> bool:
	if not tree_allowed(location): return false
	var at := Vector2(location.x,location.z)
	var cell := Vector2i(floori(at.x/KEEP_CELL),floori(at.y/KEEP_CELL))
	for dz in range(-1,2):
		for dx in range(-1,2):
			for spot: Vector2 in kept.get(cell+Vector2i(dx,dz),[]):
				if at.distance_to(spot)<KEEP_GAP: return false
	return true

# Low limestone shelves outside Turn 13, beyond the runoff and access roads.
func build_outcrops() -> void:
	var stone := SphereMesh.new()
	stone.radial_segments = 6
	stone.rings = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 923
	var bend := bends[12]
	var side := outside_of(bend)
	for k in range(18):
		var s := bend.x+floorf(k/6.0)*24.0+rng.randf_range(0.0,13.0)
		var lane := side*rng.randf_range(35.0,39.0)
		var p := verge_floor(s,lane)
		if parcel(p)<97 or not clear_of_road(p,33.0) or in_pits(p,10.0) or in_building(flat(p),6.0): continue
		var size := Vector3(rng.randf_range(3,6),rng.randf_range(1,3),rng.randf_range(2,4))
		var turn := Basis(Vector3.UP,rng.randf_range(0,PI))*Basis(Vector3.RIGHT,rng.randf_range(-0.25,0.25))
		var tint := Color("#ae906b").lerp(Color("#dac49d"),rng.randf())
		keep_clear(p)
		scenery.add(stone,Transform3D(turn*Basis.from_scale(size),p),material(Color.WHITE),
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON,tint,0.0,340.0,true)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The jagged massif of Montserrat to the west, the Montseny range to the north and north-east,
	# the Collserola hills toward Barcelona to the south-west, and low hills elsewhere.
	return [[262,282,"mountains",2.4,0.25],[10,55,"mountains",3.2,0.3],[200,250,"hills",1.4,0.4],[0,360,"hills",0.9,0.6]]

const Venue := preload("res://src/tracks/barcelona_venue.gd")
const LAND := [Color.WHITE,Color("#f6d7ae"),Color("#becb9b"),Color("#dfd19c"),
	Color("#c2d2bc"),Color("#f4e6db"),Color("#869978"),Color("#d1c2ae"),
	Color("#a4add2"),Color("#b7b8d2")]
const CANVAS := Color("#eeeae1")
const GLASS := Color("#273b4e")
const STEEL := Color("#858b91")
const NO_SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func ground_material(color: Color, mown := false) -> ShaderMaterial:
	var mat := super.ground_material(color,mown)
	if color==grass_color and not mown and mat.shader==GROUND_SHADER:
		mat.shader = preload("res://src/tracks/barcelona_ground.gdshader")
		mat.set_shader_parameter("access_mask",preload("res://src/tracks/barcelona_access.png"))
		mat.set_shader_parameter("plan_scale",plan_scale)
		mat.set_shader_parameter("ground_color",color)
		mat.set_shader_parameter("wet",wet)
		mat.set_shader_parameter("cloud_shadow",cloud_shadow)
		mat.set_shader_parameter("cloud_drift",cloud_drift)
	return mat

func parcel(v: Vector3) -> int:
	var cell := ((flat(v)-hill_origin)/grid_spacing).round()
	return Venue.GROUND[clampi(int(cell.y),0,Venue.GROUND.size()-1)].unicode_at(clampi(int(cell.x),0,Venue.GROUND[0].length()-1))

func hill_colours(vertices: PackedVector3Array, _normals: PackedVector3Array) -> PackedColorArray:
	var colours := PackedColorArray()
	for v in vertices:
		var offset := flat(v)-hill_origin
		var edge := minf(minf(offset.x,offset.y),minf(ground_size.x-offset.x,ground_size.z-offset.y))
		colours.append(Color.WHITE.lerp(LAND[(parcel(v)&31)-1],smoothstep(0,70,edge)))
	return colours

func site(p: Vector2) -> Vector3:
	return forest_floor(Vector3(p.x,0,p.y)*plan_scale)

func batch() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func finish_batch(st: SurfaceTool, label: String) -> void:
	st.set_material(material(Color.WHITE))
	st.index()
	var item := MeshInstance3D.new()
	item.mesh = st.commit()
	item.name = label
	item.cast_shadow = NO_SHADOW
	scenery.add_child(item)

# Horizontal rings shared by the cabins, transporters and fascia strips.
func ring(at: Vector3, right: Vector3, back: Vector3) -> PackedVector3Array:
	return PackedVector3Array([at-right-back,at+right-back,at+right+back,at-right+back])

func shell(st: SurfaceTool, bottom: PackedVector3Array, top: PackedVector3Array, tint: Color) -> void:
	for i in 4:
		var j := (i+1)%4
		Tribune.panel(st,bottom[i],bottom[j],top[j],top[i],tint)

func cap(st: SurfaceTool, points: PackedVector3Array, tint: Color) -> void:
	Tribune.panel(st,points[0],points[1],points[2],points[3],tint)

func venue_block(st: SurfaceTool, base: Vector3, right: Vector3, back: Vector3, h: float, tint: Color) -> void:
	var top := ring(base+Vector3.UP*h,right,back)
	shell(st,ring(base,right,back),top,tint)
	cap(st,top,tint)

# UNITS types in order: motorhome, transporter, support awning, food tent,
# concession kiosk, gatehouse and shuttle coach.
func build_venue() -> void:
	var lots := batch()
	var fans := batch()
	var palette := [STAND_RED,GLASS,Color("#34738a"),Color("#be842b"),Color("#394453")]
	for i in Venue.UNITS.size():
		var unit: Array = Venue.UNITS[i]
		var kind: int = unit[0]
		var at := site(Vector2(unit[1],unit[2]))
		var frame := Basis(Vector3.UP,-deg_to_rad(unit[5]))
		var x := frame.x*float(unit[3])*0.5
		var z := frame.z*float(unit[4])*0.5
		var feet := ring(at,x,z)
		var high := at.y
		var area := Rect2(flat(at),Vector2.ZERO)
		for j in 4:
			feet[j] = forest_floor(feet[j])-Vector3.UP*0.45
			high = maxf(high,feet[j].y+0.45)
			area = area.expand(flat(feet[j]))
		taken_ground.append(area)
		var st := fans if kind in [3,4,5] else lots
		var accent: Color = palette[i%palette.size()]
		var h: float = [6.8,3.7,4.0,2.5,2.8,2.7,3.2][kind]
		if kind==0: h += (i%3)*0.65
		at.y = high+h
		var rim := ring(at,x,z)
		var band := ring(at-Vector3.UP*0.65,x,z)
		shell(st,feet,band,CANVAS.darkened(0.18) if kind!=1 else accent)
		shell(st,band,rim,GLASS if kind in [0,6] else accent)
		if kind in [2,3]:
			# Hipped canvas, with a short ridge for support team awnings.
			var ridge := ring(at+Vector3.UP*1.9,x*0.04,z*(0.53 if kind==2 else 0.04))
			shell(st,rim,ridge,CANVAS)
			cap(st,ridge,CANVAS)
		else:
			cap(st,rim,CANVAS)
		if kind==0:
			var gallery := at-Vector3.UP*2.75
			shell(st,ring(gallery,x*1.02,z*1.02),ring(gallery+Vector3.UP*1.9,x*1.02,z*1.02),GLASS)
			shell(st,ring(gallery-Vector3.UP*0.5,x*1.02,z*1.02),ring(gallery,x*1.02,z*1.02),accent)
			venue_block(st,at,x*0.75,z*0.72,0.42,STEEL)
			venue_block(st,at+Vector3.UP*0.42,x*0.69,z*0.67,0.12,GLASS)
		if kind==1 or kind==6:
			venue_block(st,at-Vector3.UP*0.15,x*0.58,z*0.32,0.32,STEEL)
	finish_batch(lots,"Paddock")
	finish_batch(fans,"SpectatorServices")
	build_parking()
	build_architecture()
	build_connections()

func build_parking() -> void:
	# One open-bottom mesh, tilted to the local grade. Use the existing
	# spatial MultiMesh groups, without per-car nodes, shadows or bodies.
	var st := batch()
	var belt := ring(Vector3.UP*0.78,Vector3.RIGHT*2.08,Vector3.BACK*0.91)
	var roof := ring(Vector3.UP*1.38,Vector3.RIGHT*1.19,Vector3.BACK*0.76)
	shell(st,ring(Vector3.DOWN*0.12,Vector3.RIGHT*2.08,Vector3.BACK*0.91),belt,Color("#cbcbcb"))
	shell(st,belt,roof,Color("#545d67"))
	cap(st,roof,Color.WHITE)
	st.index()
	var mesh := st.commit()
	var colours := [CANVAS,Color("#798895"),Color("#b8bcbd"),Color("#404453"),
		Color("#d6dbdf"),Color("#a74234"),Color("#425a7b"),Color("#ddddda")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 199106
	for row: Array in Venue.PARKED:
		var at := site(Vector2(row[0],row[1]))
		var axis := Basis(Vector3.UP,-deg_to_rad(row[2])+rng.randf_range(-0.04,0.04))
		var x := (forest_floor(at+axis.x*2)-forest_floor(at-axis.x*2)).normalized()
		var z := forest_floor(at+axis.z)-forest_floor(at-axis.z)
		var up := z.cross(x).normalized()
		var pose := Transform3D(Basis(x,up,x.cross(up)),at)
		scenery.add(mesh,pose,material(Color.WHITE),NO_SHADOW,colours[rng.randi()%colours.size()],0,0,false,360.0)

func build_architecture() -> void:
	var st := batch()
	# The Circuit Rooftop straddles the back straight. Keep the piers on
	# the two banks and span the entire racing surface with a glazed deck.
	var s := bends[9].x-94.0
	var mid := road(s)
	var x := across(s).slide(Vector3.UP).normalized()
	var z := x.cross(Vector3.UP)
	var deck := mid+Vector3.UP*7.6
	for side: float in [-1.0,1.0]:
		var foot := forest_floor(mid+x*side*25.0)-Vector3.UP
		venue_block(st,foot,x*3.3,z*7.1,deck.y-foot.y,STEEL)
		taken_ground.append(Rect2(flat(foot)-Vector2(8,8),Vector2(16,16)))
	cap(st,ring(deck,x*30,z*9),STEEL)
	venue_block(st,deck,x*30,z*9,1.2,CANVAS)
	venue_block(st,deck+Vector3.UP*1.2,x*29.7,z*8.65,4.4,GLASS)
	venue_block(st,deck+Vector3.UP*5.6,x*30,z*9,0.85,STAND_RED)
	for i in range(-28,29,4):
		venue_block(st,deck+x*i+Vector3.UP*1.2,x*0.13,z*8.8,4.4,CANVAS)
	# Panel arrays and projecting brows follow the six stepped Boxes roofs.
	for i in range(1,7):
		var polygon: Array = Map.FOOTPRINTS[i][3]
		var high := -INF
		for j in range(0,polygon.size(),2):
			high = maxf(high,site(Vector2(polygon[j],polygon[j+1])).y)
		var centre := site(Vector2(34.6,119.8-(i-1)*50.0))
		centre.y = high+12.0
		for level in [2.3,5.6]:
			venue_block(st,centre-Vector3.RIGHT*9.6-Vector3.UP*level,Vector3.RIGHT*0.6,Vector3.BACK*24.7,1.65,GLASS)
		venue_block(st,centre-Vector3.RIGHT*9.6-Vector3.UP*0.6,Vector3.RIGHT*1.25,Vector3.BACK*24.7,0.78,STAND_RED)
		for k in 3:
			var base := centre+Vector3.RIGHT*(k-1)*5.5-Vector3.UP*0.15
			venue_block(st,base,Vector3.RIGHT*2.35,Vector3.BACK*23,0.55,GLASS)
		for k in 6:
			var p := centre+Vector3.BACK*(k-2.5)*7.8
			venue_block(st,p-Vector3.RIGHT*9.8-Vector3.UP*7.0,Vector3.RIGHT*0.32,Vector3.BACK*3.75,0.48,STEEL)
	# Principal rear access cores and stair landings.
	for j in 6:
		var foot := site(Vector2(-45,-85+j*48))-Vector3.UP
		venue_block(st,foot,Vector3.RIGHT*2.1,Vector3.BACK*3.7,12.4,STEEL)
		for k in 3:
			var low := foot+Vector3.UP*(1.3+4*k)-Vector3.RIGHT*2.18
			var span := Vector3.BACK*(3.5 if k%2==0 else -3.5)
			Tribune.panel(st,low-span,low+span+Vector3.UP*3.6,low+span+Vector3.UP*4.6,low-span+Vector3.UP,GLASS)
		for h in [4,8,12]:
			venue_block(st,foot+Vector3.UP*h,Vector3.RIGHT*2.45,Vector3.BACK*4,0.45,STAND_RED)
	finish_batch(st,"BoxesAndRooftop")

# The mapped copses have their own distribution. Other woodland still uses
# the circuit's clump generator, which leaves the agricultural plots open.
func plant_groves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 202505
	var pine: Mesh = Woodland.new(self,rng,tree_material).models["stone_pine"]
	for row in Venue.GROUND.size():
		var strip: String = Venue.GROUND[row]
		if not strip.contains("g"): continue
		for col in strip.length():
			if strip.unicode_at(col)!=103: continue
			var at := hill_vertex(col,row)
			at.x += rng.randf_range(-2.7,2.7)
			at.z += rng.randf_range(-2.7,2.7)
			at = forest_floor(at)
			if not clear_of_road(at,32) or not open_ground(at): continue
			var height := rng.randf_range(6.2,11.5)
			var pose := Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(
				Vector3(height*0.82,height,height*0.82)),at-Vector3.UP*0.3)
			pavement_profile.canopy(flat(at),height)
			var value := rng.randf_range(0.65,0.95)
			scenery.add(pine,pose,tree_material,NO_SHADOW,Color(value,value,value*0.9),0,0,false,300.0)

func build_connections() -> void:
	var st := batch()
	# Walkways to Principal across the railway, over the eastern approach,
	# from the Boxes to the Rooftop, and to the T4 and T5 spectator banks.
	for ends: Array in [[-79,156,-125,158],[-131,-350,-81,-351],[483,-14,466,32],
			[440,476,469,501],[43,166,97,166],[97,166,143,191],
			[131,-582,90,-608],[368,-502,433,-503]]:
		var a := site(Vector2(ends[0],ends[1]))
		var b := site(Vector2(ends[2],ends[3]))
		var mid := (a+b)*0.5
		var half := (b-a).slide(Vector3.UP)*0.5
		var side := half.cross(Vector3.UP).normalized()
		mid.y = maxf(maxf(a.y,b.y),forest_floor(mid).y)+8.2
		# Both legs of the paddock connection share one elevated landing.
		if ends[0]==43 or ends[0]==97: mid.y = road(bends[9].x-94.0).y+7.6
		var top := ring(mid,half,side*1.65)
		cap(st,top,STEEL)
		shell(st,top,ring(mid+Vector3.UP*1.7,half,side*1.65),STAND_RED)
		cap(st,ring(mid+Vector3.UP*1.7,half,side*1.65),CANVAS)
		for foot: Vector3 in [a,b]:
			if ends[0]==97 and foot==a: continue
			if not clear_of_road(foot,18.5): continue
			venue_block(st,foot-Vector3.UP,half.normalized()*1.1,side*1.65,mid.y-foot.y+1.0,STEEL)
			taken_ground.append(Rect2(flat(foot)-Vector2(2,2),Vector2(4,4)))
	# Low railway catenary masts along the Montcada line.
	for i in range(-16,13):
		var z := i*55.0
		var at := site(Vector2(-117.0+z*0.012,z))
		venue_block(st,at-Vector3.UP*0.3,Vector3.RIGHT*0.16,Vector3.BACK*0.16,7.5,STEEL)
		venue_block(st,at+Vector3.UP*6.6-Vector3.RIGHT*2,Vector3.RIGHT*2.2,Vector3.BACK*0.13,0.2,GLASS)
	# Entry canopies, marker pylons and access lanes.
	for unit: Array in Venue.UNITS:
		if unit[0]!=5: continue
		var p := site(Vector2(unit[1],unit[2]))
		var frame := Basis(Vector3.UP,-deg_to_rad(unit[5]))
		venue_block(st,p+Vector3.UP*2.7,frame.x*2.85,frame.z*3,0.5,STAND_RED)
		venue_block(st,p-frame.x*2.65-Vector3.UP,frame.x*0.24,frame.z*0.3,7.8,CANVAS)
		venue_block(st,p-frame.x*2.65+Vector3.UP*5,frame.x*0.3,frame.z*0.36,1.9,STAND_RED)
	finish_batch(st,"Passarelles")
