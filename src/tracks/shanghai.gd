extends "res://src/tracks/mapped_city.gd"

# Shanghai International Circuit: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/cn-2004.geojson
# The trace runs clockwise. The game's first point is the start line, which lies 190 m beyond the
# timing line (the race is 190 m short of 56 laps), located from Formula 1 timing position data;
# the map's own first point lies about 210 m further up the start straight.
const LAP_METRES := 5451.0
const POINTS := [
	Vector2(0,0), Vector2(0,-209.73), Vector2(-1.19,-304.8), Vector2(1.18,-321.51),
	Vector2(5.85,-341.19), Vector2(15.64,-357.41), Vector2(23.58,-368.22), Vector2(37.53,-381.7),
	Vector2(50.52,-390.72), Vector2(64.29,-396.72), Vector2(79.59,-400.02), Vector2(94.73,-402.18),
	Vector2(109.58,-399.24), Vector2(126.32,-394.68), Vector2(138.56,-389.43), Vector2(149.89,-382.74),
	Vector2(158.91,-373.08), Vector2(165.76,-361.01), Vector2(170.19,-336.82), Vector2(165.38,-316.58),
	Vector2(155.57,-302.22), Vector2(146.87,-297.36), Vector2(138.14,-294.74), Vector2(127.32,-296.83),
	Vector2(112.83,-303.68), Vector2(91.45,-315.69), Vector2(82.11,-319.67), Vector2(71.45,-318.1),
	Vector2(59.09,-311.27), Vector2(49.25,-296.82), Vector2(48.68,-278.51), Vector2(52.52,-267.73),
	Vector2(61.26,-259.31), Vector2(70.25,-251.42), Vector2(82.69,-242.7), Vector2(97.15,-235.76),
	Vector2(114.31,-230.51), Vector2(129.68,-229.79), Vector2(148.1,-234.69), Vector2(159.7,-238.28),
	Vector2(185.94,-251.08), Vector2(248.87,-286.99), Vector2(306.16,-312.63), Vector2(346.55,-335.45),
	Vector2(399.02,-363.4), Vector2(422.32,-370.56), Vector2(438.35,-372.61), Vector2(563.45,-384.48),
	Vector2(601.17,-388.8), Vector2(637.94,-391.58), Vector2(646.73,-390.08), Vector2(652.71,-383.49),
	Vector2(654.47,-372.63), Vector2(647.32,-356.46), Vector2(631.46,-341.68), Vector2(615.75,-329.89),
	Vector2(596.44,-318.86), Vector2(570.08,-303.15), Vector2(539.3,-291.43), Vector2(476.14,-272.85),
	Vector2(391.05,-248.05), Vector2(366.92,-239.34), Vector2(347.34,-229.54), Vector2(328.88,-217.72),
	Vector2(314.86,-202.01), Vector2(303.15,-184.49), Vector2(294.48,-165.76), Vector2(289.04,-142.84),
	Vector2(288.23,-121.66), Vector2(290.7,-100.28), Vector2(298.36,-77.67), Vector2(309.18,-55.38),
	Vector2(323,-36.58), Vector2(353.41,-12.56), Vector2(399.61,24.37), Vector2(412.93,38.57),
	Vector2(421.05,52.02), Vector2(425.91,67.62), Vector2(429.87,89.94), Vector2(426.84,109.42),
	Vector2(421.42,125.51), Vector2(412.29,138.96), Vector2(400.52,150.03), Vector2(390.64,157.44),
	Vector2(379.49,163.48), Vector2(291.34,185.3), Vector2(278.28,192.65), Vector2(271.85,203.81),
	Vector2(271.19,215.76), Vector2(272.82,227.18), Vector2(316.76,280.37), Vector2(326.18,288.36),
	Vector2(335.8,290.65), Vector2(346.33,289.63), Vector2(538.06,230.62), Vector2(652.71,192.54),
	Vector2(781.01,151.36), Vector2(786.23,142.84), Vector2(785.96,132.92), Vector2(780.36,122.31),
	Vector2(771.13,109.19), Vector2(761.26,96.4), Vector2(757.29,85.69), Vector2(756.46,73.3),
	Vector2(761.37,61.77), Vector2(774.93,52.3), Vector2(794.1,41.82), Vector2(808.56,37.74),
	Vector2(821.28,36.17), Vector2(839.22,38.09), Vector2(854.75,42.95), Vector2(869.35,49.34),
	Vector2(882.47,57.63), Vector2(896.66,74.87), Vector2(903.41,89.75), Vector2(906.94,109.03),
	Vector2(906.52,128.65), Vector2(904.52,143.79), Vector2(899.27,161.58), Vector2(888.07,183.72),
	Vector2(877.82,197.49), Vector2(865.39,211.33), Vector2(839.77,228.28), Vector2(808.16,241.08),
	Vector2(440.63,373.33), Vector2(214.02,456.47), Vector2(96.03,499.51), Vector2(-10.28,536.64),
	Vector2(-145.58,587.1), Vector2(-287.92,641.73), Vector2(-299.8,644.08), Vector2(-309.84,641.11),
	Vector2(-315.29,632.3), Vector2(-311.59,621.08), Vector2(-294.74,600.19), Vector2(-281.76,588.82),
	Vector2(-267,576.22), Vector2(-10.08,467.97), Vector2(-4.39,461.8), Vector2(-0.19,448.94),
	Vector2(0,236.87)
]
# F1 puts T2 7.4 m above the back straight. Intermediate levels
# are estimates, allowing for the banking.
const HEIGHT := 4.0
# Each bend runs between two map point indices around the corner's apex from Formula 1 timing
# data. Turns 1 and 2 are the long tightening right after the start straight, Turn 6 the hairpin
# at the end of the second straight, Turns 12 and 13 the long right onto the back straight and
# Turn 14 the hairpin at its end.
const BENDS := [
	[2,11,"TURN 1"], [12,24,"TURN 2"], [25,32,"TURN 3"], [33,40,"TURN 4"],
	[43,46,"TURN 5"], [48,55,"TURN 6"], [62,72,"TURN 7"], [74,84,"TURN 8"],
	[85,89,"TURN 9"], [90,93,"TURN 10"], [95,99,"TURN 11"], [100,105,"TURN 12"],
	[106,123,"TURN 13"], [129,133,"TURN 14"], [134,136,"TURN 15"], [137,139,"TURN 16"]
]
const BRAKING := [0, 5, 10, 13]
const Map := preload("res://src/tracks/shanghai_map.gd")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, pale grey, cream and grey
# render; blue and dark glass; the red of the stair towers at Grandstand A's ends; and the steel
# grey of Grandstand A's roof and bridges.
const FACADES := [Color("#eceae4"),Color("#cfd1cf"),Color("#e2d9c4"),Color("#a7a9a8"),Color("#7d9cb4"),
	Color("#4a5660"),Color("#b8312b"),Color("#959299")]
const STEEL := 7

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(0.973,0.231)
	land_tint = Color("#637552")
	city_tint = Color("#8c9098")
	# Typical air temperature at the race, on an April afternoon, in °C.
	usual_temp_c = 19.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 6 toward Turn 7,
	# Sector 2 ends exiting Turn 13 onto the long back straight.
	sector_splits = Vector2(bends[5].y+120.0-LINE,bends[12].y+40.0-LINE)/length_m
	# The pit lane runs on the right of the start straight, between the track and the pit
	# building. As OpenStreetMap shows it, it leaves the road after Turn 16 and rejoins before
	# Turn 1.
	pit_from = -330.0
	pit_to = 240.0
	pit_box_from = -150.0
	pit_side = 1.0
	apply_profile([Vector2(0,HEIGHT),Vector2(120,4.15),Vector2(230,4.55),Vector2(365,6.7),
		Vector2(550,11.0),Vector2(640,10.1),Vector2(780,6.9),Vector2(975,4.6),
		Vector2(1450,4.4),Vector2(1960,5.4),Vector2(2480,4.7),Vector2(2930,4.3),
		Vector2(3220,5.1),Vector2(3610,4.2),Vector2(3990,4.0),
		Vector2(4570,4.0),Vector2(4850,4.5),Vector2(5100,4.15),Vector2(LAP_METRES,HEIGHT)],LAP_METRES)
	# Subtle real-life corner camber: positive camber through the Turn 1/2 snail, the fast
	# Turn 7/8 sweepers, and the banked Turn 13 launching onto the back straight.
	apply_banking([
		[bends[0].x,bends[1].y,2.8],
		[bends[6].x,bends[6].y,3.2],
		[bends[7].x,bends[7].y,3.0],
		[bends[12].x,bends[12].y,4.0]
	],40.0)
	# The sprint ends after the Turn 6 hairpin.
	sprint_finish = bends[5].y+50
	for flat_points: Array in Map.WATER:
		var ring := PackedVector2Array()
		for k in range(0,flat_points.size(),2): ring.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		water_rings.append(ring)
	index_shore()

func _init() -> void:
	# Jiangnan/Shanghai parkland grass and Shanghai's white-and-red kerbs.
	grass_color = Color("#6f8d50")
	verge_color = Color("#7d985c")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#cc2929")
	# Blend the road shoulders into regional Jiading SRTM terrain away from
	# the road and sloping down into the lakes and ponds (build_rolling_heights).
	hillside_grade = 0.0
	terrain_clearance_grade = 0.25
	rolling_terrain = true
	grid_spacing = 12.0
	embankment_width = 31.0
	embankment_most = 34.0

var water_rings: Array[PackedVector2Array] = []
# The water's edges, each as [a, b], filed by the SHORE_CELL square of ground each crosses, for
# quick distances to the shore.
const SHORE_CELL := 48.0
var shore_cells := {}

func index_shore() -> void:
	for ring in water_rings:
		for k in range(ring.size()):
			var a := ring[k]
			var b := ring[(k+1)%ring.size()]
			var low := Vector2i(((a.min(b)-Vector2.ONE*SHORE_REACH)/SHORE_CELL).floor())
			var high := Vector2i(((a.max(b)+Vector2.ONE*SHORE_REACH)/SHORE_CELL).floor())
			for x in range(low.x,high.x+1):
				for z in range(low.y,high.y+1):
					var key := Vector2i(x,z)
					if not shore_cells.has(key): shore_cells[key] = []
					shore_cells[key].append([a,b])

func in_water(at: Vector2) -> bool:
	for ring in water_rings:
		if Geometry2D.is_point_in_polygon(at,ring): return true
	return false

# Distance in metres from a ground point to the nearest water's edge, up to SHORE_REACH.
const SHORE_REACH := 40.0
func shore_distance(at: Vector2) -> float:
	var best := SHORE_REACH
	var key := Vector2i((at/SHORE_CELL).floor())
	if not shore_cells.has(key): return best
	for edge: Array in shore_cells[key]:
		best = minf(best,at.distance_to(Geometry2D.get_closest_point_to_segment(at,edge[0],edge[1])))
	return best

# The land lies level just below the road. At a lake or pond it slopes down to a bed below the
# water's level, which lies WATER_BELOW metres below the road; its real level was not checked.
# Close to the road the land stays level to the water's edge.
const GROUND_BELOW := 0.35
const WATER_BELOW := 1.6
const SHORE_GRADE := 0.4
const WATER_BED := -2.0
const QUAY := BARRIER+4.0
func water_level() -> float:
	return centres[0].y-WATER_BELOW

func build_rolling_heights() -> void:
	var level := water_level()
	var land := centres[0].y-GROUND_BELOW
	hill_heights.fill(land)
	apply_dem_hills()
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var distance := shore_distance(at)
			var shore := -distance if in_water(at) else distance
			var k := z*hill_columns+x
			hill_heights[k] = minf(hill_heights[k],level+maxf(shore*SHORE_GRADE,WATER_BED))
	# Support the raised spiral without lifting the lake beds.
	var reach := QUAY+54.0
	var nearest := PackedFloat32Array()
	nearest.resize(hill_heights.size())
	nearest.fill(INF)
	var radius := ceili(reach/grid_spacing)
	for i in range(0,centres.size()-1,3):
		var p := centres[i]
		var cell := Vector2i(((Vector2(p.x,p.z)-hill_origin)/grid_spacing).floor())
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				var at := hill_origin+Vector2(x,z)*grid_spacing
				var distance := at.distance_to(Vector2(p.x,p.z))
				var k := z*hill_columns+x
				if distance>=reach or distance>=nearest[k]: continue
				nearest[k] = distance
				var taper := 1.0-smoothstep(QUAY+10,reach,distance)
				if distance<QUAY: hill_heights[k] = p.y-GROUND_BELOW
				elif not in_water(at):
					hill_heights[k] = minf(land+maxf(0.0,p.y)*taper,level+shore_distance(at)*(SHORE_GRADE+maxf(0.0,p.y)/QUAY))

# Outside run-off at Shanghai's major braking zones and sweeping corners: paved tarmac aprons
# at T1/T2, T6, T11/T12, T14 and T16, mixed with gravel traps at outer T3/T4, T7/T8 and T13.
func has_outside_runoff(s: float) -> bool:
	for i in [0,1,2,3,5,6,7,10,11,12,13,15]:
		if s>=bends[i].x-14 and s<=bends[i].y+10: return true
	return false

func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0,1,5,10,11,13,15]:
		if at>=bends[i].x-14 and at<=bends[i].y+10: return true
	return false

const APRON_RED := Color("#b52e2a")
const APRON_BLUE := Color("#3a526e")
const APRON_SLATE := Color("#545b64")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	if at>=bends[0].x-14 and at<=bends[1].y+10:
		return APRON_RED if posmod(floori(at/10.0),2)==0 else APRON_SLATE
	if (at>=bends[5].x-14 and at<=bends[5].y+10) or (at>=bends[13].x-14 and at<=bends[13].y+10):
		return APRON_BLUE if posmod(floori(at/10.0),2)==0 else APRON_RED
	if (at>=bends[10].x-14 and at<=bends[11].y+10) or (at>=bends[15].x-14 and at<=bends[15].y+10):
		return APRON_SLATE
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+270 or s>length_m-490 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at) and shore_distance(at)>3.0 and not in_building(at,4.0) and not on_spectator_ground(at)

func on_dry_ground(location: Vector3) -> bool:
	return not in_water(flat(location))

func mast_allowed(base: Vector3) -> bool:
	return super.mast_allowed(base) and not in_water(flat(base))

func town_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at) and shore_distance(at)>20.0 and not in_building(at,8.0) and not on_spectator_ground(at)

func build_scenery() -> void:
	build_start_bridge("S H A N G H A I")
	build_corner_boards(BENDS,BRAKING)
	build_water()
	build_buildings(Map.FOOTPRINTS,FACADES)
	# Pit garages on the right of the start straight, in front of the pit building, and the seats
	# of Grandstand A on the left, under its roof and between its bridges.
	build_pit_garages(Color("#3c5f8c"))
	stands(LINE-175,LINE+125,-1.0,22.0,24,Color("#d8dde3"),false)
	crowd_spots.append(road(LINE-20,-30)+Vector3.UP*6.0)
	build_grandstand_a()
	taken_ground.append_array(building_rects)
	build_mapped_stands()
	# A big screen behind Grandstand H, facing the way into the hairpin.
	build_big_screen(bends[13].x-40.0,outside_of(bends[13])*62.0)
	build_landmarks()
	# Race-weekend dressing goes on the ground near the road first, so the town keeps behind it.
	build_dressing()
	# The towns of Anting and Jiading round the circuit: low blocks and the tall housing towers of
	# Shanghai's suburbs, and the city's skyline far off to the east-south-east.
	var town := Town.new(self,2004)
	town.wall_colours = [Color("#eceae4"),Color("#e2d9c4"),Color("#cfd1cf"),Color("#d8c7b0")]
	town.pitched_share = 0.1
	town.empty_share = 0.5
	town.floors = Vector2i(2,6)
	town.tall_share = 0.03
	town.tall_floors = Vector2i(10,20)
	town.build()
	town.skyline(0.0,360.0,1400.0,3500.0,60,25.0,85.0)
	# East Asian deciduous and conifer mix: camphors, plane trees, poplars and Chinese cedars.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	tree_mix = {"broadleaf":0.65,"conifer":0.22,"poplar":0.13}
	build_forest(rng,900)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Race Control / Pit Timing Tower on the inside right beyond the pit exit.
	var ts := LINE+252.0
	var tf := forest_floor(road(ts,23.5))
	if clear_of_road(tf,18.0) and not in_water(flat(tf)):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(6.8,16.5,6.8),Transform3D(tb,tf+Vector3.UP*8.25),paint,shade,true,Color("#e6e4de"))
		scenery.add_box(Vector3(9.6,3.8,9.6),Transform3D(tb,tf+Vector3.UP*17.8),paint,shade,false,Color("#3c4d5c"))
		scenery.add_box(Vector3(10.6,0.7,10.6),Transform3D(tb,tf+Vector3.UP*20.1),paint,shade,false,Color("#cc2929"))
		scenery.add_box(Vector3(7.2,0.8,7.2),Transform3D(tb,tf+Vector3.UP*11.4),paint,flat,false,Color("#cc2929"))
	# Lotus-style overhanging pavilion canopies across the central paddock islands (plan metres).
	for pad: Vector2 in [Vector2(105,29),Vector2(105,67),Vector2(146,12),Vector2(146,69),
			Vector2(143,-57),Vector2(166,-31),Vector2(168,43),Vector2(154,100)]:
		var wp := Vector3(pad.x*plan_scale,0.0,pad.y*plan_scale)
		var pf := forest_floor(wp)
		if in_water(flat(pf)): continue
		scenery.add_box(Vector3(21.0,0.45,18.0),Transform3D(Basis.IDENTITY,pf+Vector3.UP*6.15),paint,shade,false,Color("#f0eee8"))
		scenery.add_box(Vector3(16.0,0.35,13.0),Transform3D(Basis.IDENTITY,pf+Vector3.UP*6.55),paint,flat,false,Color("#d5d8dc"))
		scenery.add_box(Vector3(21.4,0.22,0.4),Transform3D(Basis.IDENTITY,pf+Vector3.UP*6.05+Vector3(0,0,8.8)),paint,flat,false,Color("#cc2929"))
		scenery.add_box(Vector3(21.4,0.22,0.4),Transform3D(Basis.IDENTITY,pf+Vector3.UP*6.05+Vector3(0,0,-8.8)),paint,flat,false,Color("#cc2929"))
	# Overhead sponsor bridges: approaching Turn 6 and two spanning the long back straight (T13-T14).
	for site: Array in [
			[bends[5].x-210.0,Color("#eceae4"),Color("#cc2929")],
			[bends[12].y+320.0,Color("#3c5f8c"),Color("#f2f0e6")],
			[bends[13].x-280.0,Color("#eceae4"),Color("#cc2929")]]:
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
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c9c7c0"))
		pavement_profile.spans.append(Vector2(bs,1.3))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat,false,stripe_c)

# Race-weekend dressing (dressing.gd): walls with boards down the straights, and fans on the four
# lawns the organiser sells as general admission. Spectators stand nowhere else: outside the
# grandstands and these lawns the ground round the road is run-off, lake, car park or paddock.
# All of it keeps off the water, the lake shores and the mapped buildings.
const Dressing := preload("res://src/tracks/dressing.gd")
# Lawn C, on the short straight from Turn 5 to Turn 6, is the one OpenStreetMap does not map. The
# seating guides put it along that straight with a view of Turns 3 to 8, which lie on its right,
# so it is placed there: [from, to] in metres from the start line, beside the right of the road.
# Its place is an estimate.
const LAWN_C := Vector2(1200.0,1340.0)
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2005
	# The kilometre-long back straight has walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	for lawn: Array in Map.LAWNS:
		var outline := world_outline(lawn[1])
		spectator_outlines.append(outline)
		lawn_crowd(dressing,outline,rng)
	var slope := dressing.hillside_crowd(LINE+LAWN_C.x,LINE+LAWN_C.y,1.0,rng,crowd_open)
	if not slope.is_empty(): crowd_ground.append(slope)

# Fans standing over a mapped lawn, in LAWN_CELL squares each facing the nearest part of the lap,
# with a chance LAWN_FILL of a fan on each LAWN_SPACING square of open ground. Lawn J wraps round
# the hairpin far from the road, where fans set out along the road would land in the lake behind it.
const LAWN_CELL := 8.0
const LAWN_SPACING := 1.8
const LAWN_FILL := 0.45
func lawn_crowd(dressing: Dressing, outline: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	var fans := 0
	for row in range(ceili(bounds.size.y/LAWN_CELL)):
		for column in range(ceili(bounds.size.x/LAWN_CELL)):
			var cell := Rect2(bounds.position+Vector2(column,row)*LAWN_CELL,Vector2.ONE*LAWN_CELL)
			var middle := cell.get_center()
			if not [middle,cell.position,cell.end,Vector2(cell.position.x,cell.end.y),Vector2(cell.end.x,cell.position.y)].any(
					func(corner: Vector2) -> bool: return Geometry2D.is_point_in_polygon(corner,outline)): continue
			var outward := middle-flat(road(station_near(middle).x))
			if outward.length()<BARRIER+3.0: continue
			outward = outward.normalized()
			var facing := Basis(Vector3(outward.x,0,outward.y),Vector3.UP,Vector3(outward.x,0,outward.y).cross(Vector3.UP))
			var used := false
			var steps := roundi(LAWN_CELL/LAWN_SPACING)
			for k in range(steps*steps):
				if rng.randf()>LAWN_FILL: continue
				var at := cell.position+(Vector2(k%steps,floori(float(k)/steps))+Vector2(rng.randf_range(0.15,0.85),rng.randf_range(0.15,0.85)))*LAWN_SPACING
				var floor := forest_floor(Vector3(at.x,0,at.y))
				if not Geometry2D.is_point_in_polygon(at,outline) or not crowd_open(floor): continue
				if not dressing.room_for(floor,Vector2(0.4,0.4),facing): continue
				var look := Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.5,0.5))
				scenery.add(dressing.person,Transform3D(facing*look.scaled(Vector3(1,rng.randf_range(0.9,1.1),1)),floor),dressing.people,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[rng.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,-1.0,true)
				used = true
				fans += 1
			if used:
				dressing.mark(cell)
				taken_ground.append(cell)
	if fans>0: crowd_spots.append(forest_floor(Vector3(bounds.get_center().x,0,bounds.get_center().y))+Vector3.UP*2.0)

# Whether fans may stand at a ground point: off the water, its shore, the buildings and the stands.
func crowd_open(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at) and shore_distance(at)>2.0 and not in_building(at,4.0)

# trackside.gd puts standing spectators at braking corners. The official seating map sells no
# ground at the barriers outside the grandstands and the four lawns (build_dressing()).
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

func world_outline(flat_points: Array) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
	return outline

# Where an outline lies beside the lap: Vector4(first station, last station, side, the farthest
# metres from the centreline), the stations counted from the corner nearest the first point, since
# an outline may lie across the start of the lap.
func outline_span(outline: PackedVector2Array) -> Vector4:
	var first := station_near(outline[0])
	var span := Vector4(first.x,first.x,0.0,0.0)
	for point in outline:
		var at := station_near(point)
		var s := first.x+wrapf(at.x-first.x,-length_m*0.5,length_m*0.5)
		span.x = minf(span.x,s)
		span.y = maxf(span.y,s)
		span.z += signf(at.y)
		span.w = maxf(span.w,absf(at.y))
	span.z = signf(span.z)
	return span

# The station nearest a ground point and the point's lane there, as Stands.station_of() gives
# them, looking only at the centreline within NEAR_REACH metres: searching the whole lap for every
# point slows the circuit's loading.
const NEAR_REACH := 200.0
var station_buckets := {}
func station_near(at: Vector2) -> Vector2:
	if station_buckets.is_empty():
		for i in range(centres.size()-1):
			var key := Vector2i(floori(centres[i].x/ROAD_BUCKET),floori(centres[i].z/ROAD_BUCKET))
			if not station_buckets.has(key): station_buckets[key] = []
			station_buckets[key].append(i)
	var best := INF
	var found := Vector2.ZERO
	var reach := ceili(NEAR_REACH/ROAD_BUCKET)
	var home := Vector2i((at/ROAD_BUCKET).floor())
	for z in range(home.y-reach,home.y+reach+1):
		for x in range(home.x-reach,home.x+reach+1):
			for i: int in station_buckets.get(Vector2i(x,z),[]):
				var a := Vector2(centres[i].x,centres[i].z)
				var along := Vector2(centres[i+1].x,centres[i+1].z)-a
				var share := clampf((at-a).dot(along)/along.length_squared(),0.0,1.0)
				var offset := at-a-along*share
				if offset.length_squared()>=best: continue
				best = offset.length_squared()
				found = Vector2((i+share)*STEP,offset.length()*signf(along.cross(offset)))
	return found if best<INF else Stands.station_of(self,at)

# The grandstands OpenStreetMap maps (Map.STANDS), each on its own outline: sections of seats
# about STAND_SECTION metres long down the road beside it, each as near and as deep as the outline
# is straight out from the road at its middle, never nearer the centreline than LEAST_LANE.
const Stands := preload("res://src/tracks/imola_stands.gd")
const STAND_SECTION := 30.0
const ROW := 1.45
const LEAST_LANE := 20.0
const MOST_ROWS := 24
# Grandstand B stands beyond the Turn 1 run-off, so the outlines are looked for this far out.
const STAND_REACH := 160.0
# The ground of every mapped stand and lawn, kept clear of trees and town.
var spectator_outlines: Array[PackedVector2Array] = []
func build_mapped_stands() -> void:
	var heard := {}
	for stand: Array in Map.STANDS:
		var outline := world_outline(stand[2])
		spectator_outlines.append(outline)
		var name: String = stand[0]
		var span := outline_span(outline)
		var count := maxi(1,roundi((span.y-span.x)/STAND_SECTION))
		var length := (span.y-span.x)/count
		for k in range(count):
			var s := span.x+(k+0.5)*length
			var reach := crossing(outline,s,span.z)
			if reach.is_empty(): continue
			var front := maxf(reach[0],LEAST_LANE)
			var rows := clampi(floori((reach[1]-front)/ROW),3,MOST_ROWS)
			grandstand(s,span.z*front,length-0.6,rows,Color("#eef0f2") if name in ["H","K"] else Color("#d8dde3"),stand[1])
		# One crowd sound for each stand, from the middle of its first part.
		if not heard.has(name): heard[name] = Stands.middle(outline)
	for at: Vector2 in heard.values():
		crowd_spots.append(Vector3(at.x,road(LINE).y+3.0,at.y))

# The nearest stretch of an outline straight out from station s, as [near, far] metres from the
# centreline, or [] where it is not beside that station or another part of the lap is nearer.
func crossing(outline: PackedVector2Array, s: float, side: float) -> Array:
	var origin := flat(road(s))
	var found := []
	for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([origin,flat(road(s,side*STAND_REACH))]),outline):
		var a := origin.distance_to(part[0])
		var b := origin.distance_to(part[-1])
		if found.is_empty() or minf(a,b)<found[0]: found = [minf(a,b),maxf(a,b)]
	if found.is_empty() or absf(station_near(flat(road(s,side*found[0]))).y)<found[0]-1.0: return []
	return found

func on_spectator_ground(at: Vector2) -> bool:
	if Dressing.in_crowd(crowd_ground,at): return true
	if spectator_boxes.size()!=spectator_outlines.size():
		spectator_boxes.clear()
		for outline in spectator_outlines:
			var box := Rect2(outline[0],Vector2.ZERO)
			for point in outline: box = box.expand(point)
			spectator_boxes.append(box)
	for k in range(spectator_outlines.size()):
		if spectator_boxes[k].has_point(at) and Geometry2D.is_point_in_polygon(at,spectator_outlines[k]): return true
	return false
var spectator_boxes: Array[Rect2] = []

# Covered grandstands every 30 m from station from to station to, on a side (-1 left, 1 right),
# lane metres from the centreline, where the road, the pits, the buildings and the water leave
# room.
func stands(from: float, to: float, side: float, lane: float, rows: int, accent: Color, covered := true) -> void:
	var s := from
	while s<=to:
		var spot := road(s,side*(lane+6.0))
		if not (in_building(flat(spot),6.0) or in_water(flat(spot)) or shore_distance(flat(spot))<8.0 or in_pits(spot,12.0)):
			grandstand(s,side*lane,27.5,rows,accent,covered)
		s += 30.0

# Grandstand A: its roof over the seats, and the two bridges across the start straight at its
# ends, from its red stair towers to the glass towers beside the pit building. Both stand clear
# over the road and the seats, so their outlines are kept out of the ground other pieces avoid.
func build_grandstand_a() -> void:
	var surfaces := {}
	var pieces: Array = [Map.GRANDSTAND_A_ROOF]
	pieces.append_array(Map.GRANDSTAND_A_BRIDGES)
	var number := 9000
	for item: Array in pieces:
		var flat_points: Array = item[2]
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		number += 1
		if number>9001:
			# Project the two galleries onto the pit straight.
			var first := station_near((outline[0]+outline[1])*0.5).x
			var last := station_near((outline[2]+outline[3])*0.5).x
			var span := wrapf(last-first,-length_m*0.5,length_m*0.5)
			pavement_profile.spans.append(Vector2(first+span*0.5,absf(span)*0.5))
		var before := building_outlines.size()
		add_building(surfaces,outline,item[0],item[1],FACADES[STEEL],number)
		while building_outlines.size()>before:
			building_outlines.pop_back()
			building_rects.pop_back()
	for key: Vector2i in surfaces:
		var mesh := MeshInstance3D.new()
		mesh.name = "GrandstandA"
		mesh.mesh = surfaces[key].commit()
		mesh.material_override = facade_material
		add_child(mesh)

# The lakes and ponds, a little below the road, in squares cut to the mapped water's edge so their
# small waves have vertices to move.
func build_water() -> void:
	var level := water_level()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ground := Rect2(Vector2(ground_centre.x,ground_centre.z)-Vector2(ground_size.x,ground_size.z)*0.5,Vector2(ground_size.x,ground_size.z))
	const CELL := 16.0
	for ring in water_rings:
		var box := Rect2(ring[0],Vector2.ZERO)
		for point in ring: box = box.expand(point)
		box = box.intersection(ground)
		if not box.has_area(): continue
		for row in range(ceili(box.size.y/CELL)):
			for column in range(ceili(box.size.x/CELL)):
				var corner := box.position+Vector2(column,row)*CELL
				var square := PackedVector2Array([corner,corner+Vector2(CELL,0),corner+Vector2(CELL,CELL),corner+Vector2(0,CELL)])
				for piece in Geometry2D.intersect_polygons(square,ring):
					if Geometry2D.is_polygon_clockwise(piece): continue
					for index in Geometry2D.triangulate_polygon(piece):
						surface.set_normal(Vector3.UP)
						surface.add_vertex(Vector3(piece[index].x,level,piece[index].y))
	var water := MeshInstance3D.new()
	water.name = "Lakes"
	water.mesh = surface.commit()
	water.material_override = water_material(Color("#4f7468"))
	add_child(water)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Flat land all round, with the towers of central Shanghai far off to the east-south-east.
	return [[80,140,"city",1.6,0.35],[140,80,"city",0.5,0.4]]
