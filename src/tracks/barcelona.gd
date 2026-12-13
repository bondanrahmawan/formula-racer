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
	terrain_margin = 5.0
	embankment_width = 32.0
	embankment_most = 36.0
	upland_rise = 0.0
	# Dry Mediterranean / Catalan hillside grass and Barcelona's red-and-yellow kerbs.
	grass_color = Color("#928f61")
	verge_color = Color("#849359")
	curb_light = Color("#e8c52c")
	curb_dark = Color("#c82e29")

# Outside run-off at Turns 1, 2, 3, 4, 5, 9, 10, 12, 13 and 14.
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
	# Type 3 is spectator seating. Keep hospitality and the Boxes as buildings.
	build_buildings(Map.FOOTPRINTS.filter(func(item): return item[2]!=3),FACADES)
	build_tribunes()
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight and the main grandstand on the left.
	build_pit_garages(Color("#b3302c"))
	# A large screen beyond the outside of Turn 1 marks the end of the main straight.
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	build_landmarks()
	build_hillsides()
	build_dressing()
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
	for index: int in [0,3,8,9,11,13]:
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
	for index: int in [2,5,8]:
		var bend := bends[index]
		var side := outside_of(bend)
		var s := lerpf(bend.x,bend.y,0.45)
		planted_rows.append(["stone_pine",s,side*42,8,8.5,9.0])
		for k in range(8): keep_clear(road(s+k*8.5,side*42))
		planted_rows.append(["bush",s+8,side*27,21,1.55,1.35])
		for k in range(0,21,3): keep_clear(road(s+8+k*1.55,side*27))
	build_outcrops()

# Race-weekend dressing (dressing.gd), not from the map: fans on the grass banks, walls with boards down the main straight, and crowds
# on the way into the braking corners. Generic infield lots and villages are omitted now that real
# OSM paddock, grandstand and Montmeló buildings populate the terrain.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_GOLD := Color("#c9a13a")
const STAND_RED := Color("#b3302c")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()

	var rng := RandomNumberGenerator.new()
	rng.seed = 1993
	# On the first 200 m of each bend at most.
	for i: int in [1,4,6,10,13]:
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-60.0,minf(bend.y+20.0,bend.x+140.0),outside_of(bend),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner and the last corner approach.
	for i: int in BRAKING+[12]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)

func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,flat(location))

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

# Low limestone shelves on the exposed banks, beyond the runoff and access roads.
func build_outcrops() -> void:
	var stone := SphereMesh.new()
	stone.radial_segments = 6
	stone.rings = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 923
	for index: int in [2,8,12]:
		var bend := bends[index]
		var side := outside_of(bend)
		for k in range(18):
			var s := bend.x+floorf(k/6.0)*24.0+rng.randf_range(0.0,13.0)
			var lane := side*rng.randf_range(35.0,39.0)
			var p := verge_floor(s,lane)
			if not clear_of_road(p,33.0) or in_pits(p,10.0) or in_building(flat(p),6.0): continue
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
