extends "res://src/tracks/mapped_city.gd"

# Miami International Autodrome, round the grounds of Hard Rock Stadium in Miami Gardens:
# projected longitude/latitude in metres, rotated to put the start straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/us-2022.geojson
# The trace runs anticlockwise. The game's first point is the start line, which lies 158 m beyond
# the timing line (the race is 308.326 km, 158 m short of 57 laps of 5.412 km), located on the
# Formula 1 timing map; the map's own first point lies 221 m on, at Turn 1.
const LAP_METRES := 5412.0
const POINTS := [
	Vector2(0,0), Vector2(0,-220.72), Vector2(6.16,-228.69), Vector2(14.41,-232.07),
	Vector2(27.54,-233.08), Vector2(78.22,-213.22), Vector2(97.87,-209.46), Vector2(122.71,-219.66),
	Vector2(144.09,-238.32), Vector2(175.7,-252.99), Vector2(200.03,-255.8), Vector2(247.88,-239),
	Vector2(284.96,-209), Vector2(306.04,-187.63), Vector2(329.77,-151.53), Vector2(342.53,-119.54),
	Vector2(348.46,-76.45), Vector2(352.67,158.3), Vector2(353.17,192.05), Vector2(358.84,205.96),
	Vector2(366.71,221.08), Vector2(377.59,234.32), Vector2(394.78,249.05), Vector2(413.1,259.06),
	Vector2(435.68,266.88), Vector2(456.89,276.5), Vector2(473.93,295.81), Vector2(484.26,316.35),
	Vector2(487.2,343.51), Vector2(481.88,374.05), Vector2(475.37,402.87), Vector2(477.96,429.07),
	Vector2(486.68,452.27), Vector2(506.53,474.41), Vector2(527.94,492.74), Vector2(548.96,506.25),
	Vector2(570.92,512.23), Vector2(600.46,512.52), Vector2(626.19,503.76), Vector2(644.59,491.45),
	Vector2(654.64,479.4), Vector2(659.02,467.12), Vector2(657.93,448.35), Vector2(647.39,431.48),
	Vector2(629.74,413.5), Vector2(615.28,390.12), Vector2(595.44,335.68), Vector2(558.3,236.52),
	Vector2(498.84,147.18), Vector2(406.36,11.86), Vector2(394.54,-34.15), Vector2(381.86,-92.24),
	Vector2(371.47,-138.91), Vector2(355.7,-200.48), Vector2(331.3,-259.5), Vector2(298.44,-313.6),
	Vector2(253.99,-364.22), Vector2(203.74,-404.39), Vector2(87.38,-495.21), Vector2(18.72,-547.22),
	Vector2(-16.44,-571), Vector2(-113.68,-627.21), Vector2(-170.91,-654.41), Vector2(-188.84,-655.83),
	Vector2(-197.17,-646.5), Vector2(-199.96,-633.33), Vector2(-199.53,-604.72), Vector2(-201.32,-583.45),
	Vector2(-212.24,-565.66), Vector2(-227.69,-553.66), Vector2(-250.69,-545.78), Vector2(-268.9,-549.97),
	Vector2(-282.39,-559.81), Vector2(-304.34,-600.21), Vector2(-319.1,-617.98), Vector2(-330.02,-623.07),
	Vector2(-350.9,-628.18), Vector2(-399.78,-625.83), Vector2(-406.85,-619.53), Vector2(-404.67,-607.22),
	Vector2(-405.72,-594.19), Vector2(-418.99,-585.43), Vector2(-481.02,-569.09), Vector2(-489.09,-562.29),
	Vector2(-490.48,-551.28), Vector2(-468.85,-508.45), Vector2(-124.08,89.9), Vector2(146.23,569.84),
	Vector2(158.34,581.26), Vector2(170.9,577.43), Vector2(181.38,564.4), Vector2(185.6,539.25),
	Vector2(189.02,502.11), Vector2(186.65,465.99), Vector2(178.45,440.46), Vector2(164.72,422.05),
	Vector2(141.31,403.66), Vector2(80.7,364.54), Vector2(53.02,338.68), Vector2(25.89,302.58),
	Vector2(7.67,261.63), Vector2(0.29,216.85), Vector2(0,21.14)
]
# Height above sea level every 40 m from the start line, from the USGS 3D Elevation Program's
# 1/3 arc-second (about 10 m) survey sampled every 20 m along the trace through OpenTopoData,
# with spikes of a single sample removed and smoothed over about 100 m. The lap is all but level,
# between 1 and 2 m above the sea.
# https://www.opentopodata.org/datasets/ned/
const PROFILE := [
	Vector2(0,1.7), Vector2(40,1.7), Vector2(80,1.6), Vector2(120,1.6), Vector2(160,1.5), Vector2(200,1.5),
	Vector2(240,1.5), Vector2(280,1.5), Vector2(320,1.5), Vector2(360,1.5), Vector2(400,1.5), Vector2(440,1.5),
	Vector2(480,1.6), Vector2(520,1.6), Vector2(560,1.6), Vector2(600,1.5), Vector2(640,1.6), Vector2(680,1.6),
	Vector2(720,1.7), Vector2(760,1.8), Vector2(800,1.8), Vector2(840,1.9), Vector2(880,1.8), Vector2(920,1.8),
	Vector2(960,1.7), Vector2(1000,1.6), Vector2(1040,1.6), Vector2(1080,1.6), Vector2(1120,1.6), Vector2(1160,1.6),
	Vector2(1200,1.6), Vector2(1240,1.5), Vector2(1280,1.3), Vector2(1320,1.2), Vector2(1360,1.1), Vector2(1400,1.2),
	Vector2(1440,1.3), Vector2(1480,1.3), Vector2(1520,1.3), Vector2(1560,1.4), Vector2(1600,1.4), Vector2(1640,1.5),
	Vector2(1680,1.6), Vector2(1720,1.6), Vector2(1760,1.6), Vector2(1800,1.6), Vector2(1840,1.6), Vector2(1880,1.6),
	Vector2(1920,1.6), Vector2(1960,1.6), Vector2(2000,1.6), Vector2(2040,1.6), Vector2(2080,1.6), Vector2(2120,1.6),
	Vector2(2160,1.6), Vector2(2200,1.5), Vector2(2240,1.5), Vector2(2280,1.5), Vector2(2320,1.6), Vector2(2360,1.6),
	Vector2(2400,1.7), Vector2(2440,1.7), Vector2(2480,1.7), Vector2(2520,1.7), Vector2(2560,1.7), Vector2(2600,1.7),
	Vector2(2640,1.6), Vector2(2680,1.4), Vector2(2720,1.3), Vector2(2760,1.2), Vector2(2800,1.2), Vector2(2840,1.2),
	Vector2(2880,1.2), Vector2(2920,1.3), Vector2(2960,1.4), Vector2(3000,1.4), Vector2(3040,1.3), Vector2(3080,1.2),
	Vector2(3120,1.2), Vector2(3160,1.1), Vector2(3200,1.1), Vector2(3240,1.1), Vector2(3280,1.1), Vector2(3320,1),
	Vector2(3360,1), Vector2(3400,1.2), Vector2(3440,1.4), Vector2(3480,1.4), Vector2(3520,1.2), Vector2(3560,1.2),
	Vector2(3600,1.2), Vector2(3640,1.3), Vector2(3680,1.4), Vector2(3720,1.4), Vector2(3760,1.5), Vector2(3800,1.5),
	Vector2(3840,1.5), Vector2(3880,1.5), Vector2(3920,1.5), Vector2(3960,1.5), Vector2(4000,1.5), Vector2(4040,1.5),
	Vector2(4080,1.5), Vector2(4120,1.5), Vector2(4160,1.5), Vector2(4200,1.5), Vector2(4240,1.5), Vector2(4280,1.5),
	Vector2(4320,1.5), Vector2(4360,1.5), Vector2(4400,1.5), Vector2(4440,1.5), Vector2(4480,1.5), Vector2(4520,1.5),
	Vector2(4560,1.5), Vector2(4600,1.5), Vector2(4640,1.5), Vector2(4680,1.5), Vector2(4720,1.5), Vector2(4760,1.6),
	Vector2(4800,1.6), Vector2(4840,1.6), Vector2(4880,1.6), Vector2(4920,1.7), Vector2(4960,1.6), Vector2(5000,1.6),
	Vector2(5040,1.6), Vector2(5080,1.5), Vector2(5120,1.5), Vector2(5160,1.5), Vector2(5200,1.6), Vector2(5240,1.7),
	Vector2(5280,1.7), Vector2(5320,1.8), Vector2(5360,1.8), Vector2(5400,1.7), Vector2(5412,1.7)
]
# Entry and exit point indices on the mapped trace, in driving order, around each corner's apex
# from the Formula 1 timing map. Turn 1 opens the esses at the end of the start straight, Turns
# 14 and 15 are the tight chicane under the Turnpike ramps and Turn 17 the hairpin at the end of
# the back straight.
const BENDS := [
	[1,4,"TURN 1"], [5,7,"TURN 2"], [8,11,"TURN 3"], [18,23,"TURN 4"],
	[24,29,"TURN 5"], [30,34,"TURN 6"], [35,39,"TURN 7"], [40,43,"TURN 8"],
	[49,51,"TURN 9"], [53,56,"TURN 10"], [62,65,"TURN 11"], [66,72,"TURN 12"],
	[73,76,"TURN 13"], [77,78,"TURN 14"], [79,81,"TURN 15"], [82,84,"TURN 16"],
	[87,90,"TURN 17"], [91,95,"TURN 18"], [97,101,"TURN 19"]
]
const BRAKING := [0, 10, 13, 16]
# Concrete walls line the lap this far from the centreline, with catch fences this tall.
const WALL := 12.0
const FENCE_HEIGHT := 3.5
const Map := preload("res://src/tracks/miami_map.gd")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, cream, peach and pale grey
# stucco.
const FACADES := [Color("#f1ede4"),Color("#e6d9bf"),Color("#e9c9b0"),Color("#cfd2cf")]
# Hard Rock Stadium: OpenStreetMap gives only its outline. The bowl is given 30 m and the white
# canopy over the seats 3.5 m more, reaching 5 m out over the outer wall and 40 m in over the
# seats; none of these are surveyed.
const STADIUM_BOWL := 30.0
const STADIUM_CANOPY := 3.5
const CANOPY_OUT := 5.0
const CANOPY_IN := 40.0
const STADIUM_CONCRETE := Color("#d2cec4")
const STADIUM_ROOF := Color("#f4f4f0")
# The Turnpike ramps: deck depth, width per lane plus shoulders, and pier spacing.
const DECK_DEPTH := 1.4
const LANE_WIDTH := 3.7
const SHOULDERS := 2.6
const PIER_SPACING := 30.0
const RAMP_CONCRETE := Color("#c9c5bc")

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(-0.848,0.530)
	land_tint = Color("#7d8a62")
	city_tint = Color("#8f8b82")
	# Typical air temperature at the race, on a May afternoon in south Florida, in °C.
	usual_temp_c = 29.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 3
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# The pit lane runs on the right of the start straight, in front of the paddock and garage
	# building. As OpenStreetMap shows it, it leaves the road between Turns 18 and 19 and rejoins
	# after Turn 1; here it runs beside the straight between them.
	pit_from = -240.0
	pit_to = 200.0
	pit_box_from = -130.0
	pit_side = 1.0
	apply_profile(PROFILE,LAP_METRES)
	# The sprint ends after Turn 4.
	sprint_finish = bends[3].y+50

func _init() -> void:
	# Car parks and lawns round the stadium, level with the road.
	grass_color = Color("#7e9160")
	verge_color = Color("#8a9a6a")
	# Level ground around the circuit, not a hillside: it eases between the road's own heights
	# (build_rolling_heights).
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	embankment_width = 28.0
	embankment_most = 34.0
	# The escape roads are asphalt.
	runoff_paved = true

# The ground lies just below the road, following its heights, which are eased across the ground
# by inverse-distance weights.
const GROUND_BELOW := 0.35
func build_rolling_heights() -> void:
	const STRIDE := 4
	var columns := ceili(float(hill_columns)/STRIDE)+1
	var rows := ceili(float(hill_rows)/STRIDE)+1
	var field := PackedFloat32Array()
	for z in range(rows):
		for x in range(columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing*STRIDE
			var total := 0.0
			var weights := 0.0
			for i in range(0,centres.size()-1,8):
				var p := centres[i]
				var w := 1.0/(at.distance_squared_to(Vector2(p.x,p.z))+900.0)
				total += p.y*w
				weights += w
			field.append(total/weights)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var u := float(x)/STRIDE
			var v := float(z)/STRIDE
			var f := floori(v)*columns+floori(u)
			var a := lerpf(field[f],field[f+1],u-floorf(u))
			var b := lerpf(field[f+columns],field[f+columns+1],u-floorf(u))
			hill_heights[z*hill_columns+x] = lerpf(a,b,v-floorf(v))-GROUND_BELOW
	# Within its verge and a little beyond, the ground keeps clear below every part of the road.
	var clearance := VERGE+grid_spacing*sqrt(2.0)
	var radius := ceili((clearance+30.0)/grid_spacing)
	for i in range(0,centres.size()-1,3):
		var p := centres[i]
		var cell := Vector2i(((Vector2(p.x,p.z)-hill_origin)/grid_spacing).floor())
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				var distance := (hill_origin+Vector2(x,z)*grid_spacing).distance_to(Vector2(p.x,p.z))
				var k := z*hill_columns+x
				hill_heights[k] = minf(hill_heights[k],p.y-GROUND_BELOW+maxf(0.0,distance-clearance)*0.3)

# Paved escape roads beyond the heavy braking zones of Turn 1, Turn 11, the Turn 14 chicane and
# Turn 17; their real extent was not checked.
func has_outside_runoff(s: float) -> bool:
	for i in BRAKING:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+230 or s>length_m-260 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_building(at,4.0) and not under_ramp(at,4.0) and not Dressing.in_crowd(crowd_ground,at)

# The suburbs stand between SUBURB_GAP and SUBURB_REACH metres from the road, past the stadium's
# lots, and clear of every mapped building and ramp.
const SUBURB_GAP := 220.0
const SUBURB_REACH := 700.0
func town_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_building(at,8.0) and not under_ramp(at,8.0) and clear_of_road(location,SUBURB_GAP) and not clear_of_road(location,SUBURB_REACH)

# Concrete walls stand where the tyre walls would on a permanent circuit.
func build_barriers() -> void:
	pass

func build_scenery() -> void:
	build_start_bridge("M I A M I")
	build_corner_boards(BENDS,BRAKING)
	build_concrete_walls(WALL,FENCE_HEIGHT)
	build_buildings(Map.FOOTPRINTS,FACADES)
	build_stadium()
	taken_ground.append_array(building_rects)
	build_ramps()
	# Pit garages on the right of the start straight, in front of the paddock building, and the
	# start and finish grandstand on the left.
	build_pit_garages(Color("#ff5a8a"))
	for section in range(8):
		var s := LINE-180+section*29
		if not in_building(flat(road(s,-30)),2.0): grandstand(s,-18,27.5,7,STAND_TEAL,true)
	crowd_spots.append(road(LINE-60,-26)+Vector3.UP*3.0)
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	# Tall covered stands round the lap, before the rest of the dressing takes the ground.
	gather_boxes(self)
	var stands := Dressing.new(self)
	stands.mark_taken()
	stands.tall_stands(lot_open,[STAND_TEAL,STAND_PINK])
	build_dressing()
	# Belts of royal palms and shade trees along the lots' edges, close behind the walls and
	# farther out, so trees stand over the walls' catch fences all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(2025,[Vector2(24.0,40.0),Vector2(60.0,90.0)],{"palm":0.5,"broadleaf":0.5},tree_allowed,18.0)
	# The low sprawl of Miami Gardens beyond the stadium's lots: houses, warehouses and offices,
	# with the odd apartment block over them.
	var suburbs := Town.new(self,2026)
	suburbs.wall_colours = FACADES+[Color("#f2e3c6"),Color("#d8e4e0"),Color("#efd4cf")]
	suburbs.pitched_share = 0.25
	suburbs.roof_colour = Color("#9a6a52")
	suburbs.empty_share = 0.2
	suburbs.floors = Vector2i(1,3)
	suburbs.tall_share = 0.12
	suburbs.tall_floors = Vector2i(6,14)
	suburbs.build()
	# Palms along the walks and round the stadium, and a few shade trees.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2022
	tree_mix = {"palm":0.8,"broadleaf":0.2}
	build_forest(rng,400)

# Hard Rock Stadium: the bowl on its mapped outline and the canopy round the top of it, in pieces
# between the outline drawn CANOPY_OUT metres out and CANOPY_IN metres in toward its middle.
func build_stadium() -> void:
	var outline := PackedVector2Array()
	for k in range(0,Map.STADIUM.size(),2): outline.append(Vector2(Map.STADIUM[k],Map.STADIUM[k+1])*plan_scale)
	if Geometry2D.is_polygon_clockwise(outline): outline.reverse()
	var surfaces := {}
	# The bowl's walls are plain concrete, without the window pattern of the buildings, and
	# stand a metre into the ground.
	add_canopy(surfaces,outline,-1.0,STADIUM_BOWL+1.0,STADIUM_CONCRETE)
	building_outlines.append(outline)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	building_rects.append(bounds)
	var centre := Vector2.ZERO
	for point in outline: centre += point
	centre /= outline.size()
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for point in outline:
		var reach := point.distance_to(centre)
		outer.append(centre+(point-centre)*(reach+CANOPY_OUT)/reach)
		inner.append(centre+(point-centre)*maxf(reach-CANOPY_IN,reach*0.4)/reach)
	for k in range(outline.size()):
		var j := (k+1)%outline.size()
		add_canopy(surfaces,PackedVector2Array([outer[k],outer[j],inner[j],inner[k]]),STADIUM_BOWL,STADIUM_CANOPY,STADIUM_ROOF)
	for key: Vector2i in surfaces:
		var mesh := MeshInstance3D.new()
		mesh.name = "HardRockStadium"
		mesh.mesh = surfaces[key].commit()
		mesh.material_override = facade_material
		add_child(mesh)

# The Florida's Turnpike ramps over the track (Map.RAMPS): concrete decks with low parapets that
# follow their mapped paths and heights, on piers kept clear of the walls and the run-off. The
# stretch of the lap beneath them keeps footbridges away.
var ramp_pieces: Array = []
func build_ramps() -> void:
	var concrete := material(RAMP_CONCRETE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for ramp: Array in Map.RAMPS:
		var width: float = ramp[0]*LANE_WIDTH+SHOULDERS
		var path: Array = ramp[1]
		var points: Array[Vector3] = []
		for k in range(0,path.size(),3):
			var at := Vector2(path[k],path[k+1])*plan_scale
			points.append(Vector3(at.x,forest_floor(Vector3(at.x,0,at.y)).y+maxf(path[k+2],0.3),at.y))
		var since_pier := PIER_SPACING*0.5
		for k in range(points.size()-1):
			var a := points[k]
			var b := points[k+1]
			var ahead := (b-a).normalized()
			var across := Vector3.UP.cross(ahead).normalized()
			var up := ahead.cross(across)
			if up.y<0.0:
				across = -across
				up = -up
			var length := a.distance_to(b)
			var turn := Basis(across,up,ahead)
			var middle := (a+b)*0.5-up*DECK_DEPTH*0.5
			scenery.add_box(Vector3(width,DECK_DEPTH,length+width*0.5),Transform3D(turn,middle),concrete,shade)
			for side: float in [-1.0,1.0]:
				scenery.add_box(Vector3(0.4,1.0,length+0.4),Transform3D(turn,(a+b)*0.5+up*0.5+across*side*(width*0.5-0.2)),concrete,shade)
			ramp_pieces.append([Vector2(a.x,a.z),Vector2(b.x,b.z),width*0.5])
			# Piers every PIER_SPACING metres where the deck stands well clear of the ground.
			var walked := PIER_SPACING-since_pier
			since_pier += length
			while walked<=length:
				since_pier = length-walked
				var top := a.lerp(b,walked/length)-up*DECK_DEPTH
				walked += PIER_SPACING
				var foot := forest_floor(Vector3(top.x,0,top.z))
				var spot := Vector3(top.x,foot.y,top.z)
				if top.y-foot.y<2.5 or not clear_of_road(spot,BARRIER+2.0): continue
				var pier := block(Vector3(width*0.6,top.y-foot.y,1.6),spot+Vector3.UP*(top.y-foot.y)*0.5,RAMP_CONCRETE)
				pier.rotation.y = atan2(-ahead.x,-ahead.z)
				pier.name = "RampPier"
	# Keep the shared footbridges away from the ramps.
	landmark_zones.append(Vector3(LINE+3250.0,LINE+3750.0,-1.0))
	landmark_zones.append(Vector3(LINE+3250.0,LINE+3750.0,1.0))

# Whether a ground point lies under a ramp's deck, within margin metres of its edge.
func under_ramp(at: Vector2, margin: float) -> bool:
	for piece: Array in ramp_pieces:
		var a: Vector2 = piece[0]
		var b: Vector2 = piece[1]
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b))<piece[2]+margin: return true
	return false

# The race weekend on the stadium's car parks: stands outside the bends and in pairs down the
# straights, fans on open ground outside the slower bends and along the walls into every bend,
# and tents, team buildings and car parks beside the lap and inside it. None of it stands on a
# building or under a ramp.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_TEAL := Color("#1fb5ad")
const STAND_PINK := Color("#ff5a8a")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var k := 0
	for i in range(bends.size()):
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		while s<bend.y+20.0:
			if stand_fits(dressing,s,side):
				grandstand(s,side*30.0,27,5 if k%3!=1 else 6,STAND_TEAL if k%2==0 else STAND_PINK,k%3==1,true)
				dressing.claim(dressing.frame(s,side*34.5),Vector2(5.0,14.0))
				k += 1
			s += 30.0
	# A pair of stands about every 400 m down the straights, on whichever side has room.
	for i in range(bends.size()):
		var to: float = bends[i+1].x-120.0 if i+1<bends.size() else length_m-400.0
		var s: float = bends[i].y+80.0
		while s<to:
			for side: float in [-1.0,1.0]:
				if stand_fits(dressing,s,side) and stand_fits(dressing,s+30.0,side):
					for step in range(2):
						grandstand(s+step*30.0,side*30.0,27,5,STAND_TEAL if k%2==0 else STAND_PINK,step==0,true)
						dressing.claim(dressing.frame(s+step*30.0,side*34.5),Vector2(5.0,14.0))
						k += 1
					break
			s += 400.0
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2023
	# Fans on the open lots outside the slower bends, on the first 200 m of each at most.
	for i in range(bends.size()):
		if BRAKING.has(i): continue
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-60.0,minf(bend.y+20.0,bend.x+140.0),outside_of(bend),rng,lot_open)
		if not slope.is_empty(): crowd_ground.append(slope)
	# Crowds along both walls on the way into every bend.
	for i in range(bends.size()):
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		if bends[i].x-from<=50.0: continue
		for side: float in [-1.0,1.0]:
			dressing.crowd_line(from,bends[i].x-10.0,side,rng,lot_open)
	dressing.villages(rng,lot_open,Color("#f1ede4"),STAND_TEAL)
	dressing.fill_infield(2024,lot_open,Color("#f1ede4"),STAND_TEAL)

# Whether a stand with its front lane 30 m out at station s on a side has room and level ground.
func stand_fits(dressing: Dressing, s: float, side: float) -> bool:
	var place := dressing.frame(s,side*34.5)
	return lot_open(place.origin) and dressing.allowed(s,side*34.5,place,Vector2(5.0,14.0)) and dressing.level_enough(s,side*30.0,12.0)

# Whether a piece of the dressing may stand at this ground point: clear of every building and
# every ramp.
func lot_open(location: Vector3) -> bool:
	var at := flat(location)
	return not in_building(at,6.0) and not under_ramp(at,6.0)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The low sprawl of Miami-Dade all round on flat land, and the towers of downtown Miami about
	# 20 km to the south-south-east.
	return [[0,360,"city",0.4,0.5],[150,175,"city",1.0,0.25]]
