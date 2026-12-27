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
const Ground := preload("res://src/tracks/miami_ground.gd")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, cream, peach and pale grey
# stucco.
const FACADES := [Color("#f1ede4"),Color("#e6d9bf"),Color("#e9c9b0"),Color("#cfd2cf")]
# Hard Rock Stadium: OpenStreetMap gives only its outline. The bowl is given 30 m and the white
# canopy over the seats 3.5 m more, reaching 5 m out over the outer wall; none of these are
# surveyed. The canopy's opening over the pitch is measured from an aerial photograph.
const STADIUM_BOWL := 30.0
const STADIUM_CANOPY := 3.5
const CANOPY_OUT := 5.0
const STADIUM_OPENING := Rect2(149.0,20.0,84.0,138.0)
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
	land_tint = Color("#6f8654")
	city_tint = Color("#8f8b82")
	# Typical air temperature at the race, on a May afternoon in south Florida, in °C.
	usual_temp_c = 29.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends after Turn 8 onto the long curved back straight,
	# Sector 2 ends on the back straight approaching the Turn 17 hairpin.
	sector_splits = Vector2(bends[7].y+85.0-LINE,bends[16].x-160.0-LINE)/length_m
	# The pit lane runs on the right of the start straight, in front of the paddock and garage
	# building. As OpenStreetMap shows it, it leaves the road between Turns 18 and 19 and rejoins
	# after Turn 1; here it runs beside the straight between them.
	pit_from = -240.0
	pit_to = 200.0
	pit_box_from = -130.0
	pit_side = 1.0
	# The smoothed DEM misses the short rise described in F1's Miami
	# circuit guide. Its designers give a rise of 11 feet, 3.35 m, to the crest between 14 and 15.
	# https://www.motorsport.com/f1/news/miami-f1-key-corners-track-design/10247902/
	var profile := PROFILE.duplicate()
	var crest := (bends[13].y+bends[14].x)*0.5-LINE
	for i in range(profile.size()):
		var p: Vector2 = profile[i]
		p.y += 3.35*smoothstep(crest-110,crest,p.x)*(1.0-smoothstep(crest,crest+90,p.x))
		profile[i] = p
	apply_profile(profile,LAP_METRES)
	# Subtle localized corner camber on the sweeping stadium esses/Marina section, Turn 17 hairpin,
	# and Turn 19; the chicane under the Turnpike ramps (Turns 14-16) stays level.
	apply_banking([
		[bends[3].x,bends[4].y,2.2],
		[bends[5].x,bends[7].y,2.5],
		[bends[16].x,bends[16].y,2.5],
		[bends[18].x,bends[18].y,2.0]
	],35.0)
	# The sprint ends after Turn 4.
	sprint_finish = bends[3].y+50

func _init() -> void:
	# Sunlit south Florida Bermuda grass and Miami's white-and-turquoise kerbs.
	grass_color = Color("#788459")
	verge_color = Color("#7d985c")
	curb_light = Color("#f4f6f7")
	curb_dark = Color("#16a6a3")
	# Level ground around the circuit, not a hillside: it eases between the road's own heights
	# and the regional USGS 3DEP / NED 10 m heightfield (build_rolling_heights).
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	embankment_width = 28.0
	embankment_most = 34.0
	# The escape roads and run-off aprons are paved street-circuit asphalt.
	runoff_paved = true
	# The bridges stand where the aerial photographs have them (BRIDGES).
	shared_footbridges = false
	# Run-off deeper than the walls' usual line, measured from aerial photographs of January 2025.
	const ASPHALT := Boundary.Ground.ASPHALT
	const PAINT := Boundary.Ground.PAINT
	runoff_zones = [
		[205.0,318.0,-1.0,66.0,ASPHALT,ASPHALT,2.0,34.0,66.0],
		[190.0,290.0,1.0,28.0,ASPHALT,ASPHALT,2.0,20.0,24.0],
		[452.0,562.0,-1.0,29.0,ASPHALT,ASPHALT,2.0,16.0,80.0],
		[345.0,402.0,1.0,26.0,ASPHALT,ASPHALT,2.0,22.0,24.0],
		[1310.0,1555.0,-1.0,13.0,PAINT,PAINT,2.0,12.0,12.0],
		[1272.0,1555.0,1.0,60.0,ASPHALT,ASPHALT,2.0,90.0,120.0],
		[2926.0,3012.0,1.0,20.0,ASPHALT,ASPHALT,2.0,20.0,24.0],
		[4728.0,4782.0,1.0,45.0,ASPHALT,ASPHALT,2.0,22.0,28.0],
		[4890.0,4980.0,1.0,25.0,ASPHALT,ASPHALT,2.0,20.0,10.0],
		[4980.0,5130.0,1.0,36.0,PAINT,ASPHALT,14.0,20.0,40.0]
	]

func surveyed_cover() -> Array:
	return Ground.COVER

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
	apply_dem_hills()

# The shared terrain blend with 30% banks, with the ground GROUND_BELOW under the elevation grid's
# heights.
func apply_dem_hills() -> void:
	var count := hill_heights.size()
	var road_dist := PackedFloat32Array()
	road_dist.resize(count)
	road_dist.fill(180.0)
	var ceiling := PackedFloat32Array()
	ceiling.resize(count)
	ceiling.fill(INF)
	var radius := ceili(180.0/grid_spacing)
	var stride := maxi(1,floori(grid_spacing/STEP))
	for i in range(0,centres.size()-1,stride):
		var p := centres[i]
		var cell := (Vector2(p.x,p.z)-hill_origin)/grid_spacing
		var verge := PIT_EDGE+2.0 if paved_pit_side(i*STEP)!=0.0 else VERGE
		var clearance := verge+grid_spacing*sqrt(2.0)
		for z in range(maxi(0,floori(cell.y)-radius),mini(hill_rows,ceili(cell.y)+radius+1)):
			for x in range(maxi(0,floori(cell.x)-radius),mini(hill_columns,ceili(cell.x)+radius+1)):
				var d := cell.distance_to(Vector2(x,z))*grid_spacing
				if d>180.0: continue
				var k := z*hill_columns+x
				if d<road_dist[k]: road_dist[k] = d
				var lim := p.y-GROUND_BELOW+maxf(0.0,d-clearance)*0.3
				if lim<ceiling[k]: ceiling[k] = lim
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var w := smoothstep(55.0,165.0,road_dist[k])
			if w<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var dem_y := sample_dem(at/plan_scale)-GROUND_BELOW
			var blended := lerpf(hill_heights[k],dem_y,w)
			hill_heights[k] = minf(blended,ceiling[k])

# Paved street-circuit escape roads and run-off aprons at the heavy braking zones (Turn 1,
# Turn 11, Turn 14 chicane, Turn 17 hairpin), the Marina sweeper (Turn 7), and Turn 19.
const RUNOFF_BENDS := [10, 13, 16, 18]
func has_outside_runoff(s: float) -> bool:
	for i in RUNOFF_BENDS:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func runoff_paved_at(_s: float) -> bool:
	return true

# Miami painted turquoise-teal, ocean-blue and flamingo-pink street-circuit run-off aprons.
const APRON_TEAL := Color("#22a9b5")
const APRON_BLUE := Color("#2a82c9")
const APRON_PINK := Color("#e45b8c")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	# Turquoise and ocean-blue painted aprons around the Marina sweeper (Turns 6-8).
	if at>=bends[5].x-14 and at<=bends[7].y+14:
		return APRON_TEAL if posmod(floori(at/12.0),2)==0 else APRON_BLUE
	# Turquoise & flamingo-pink accent stripes in the heavy braking zones (Turn 1, Turn 17).
	if (at>=bends[0].x-14 and at<=bends[0].y+12) or (at>=bends[16].x-14 and at<=bends[16].y+12):
		return APRON_PINK if posmod(floori(at/12.0),3)==0 else APRON_TEAL
	return APRON_TEAL if posmod(floori(at/14.0),2)==0 else APRON_BLUE

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+230 or s>length_m-260 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_building(at,4.0) and not under_ramp(at,4.0) and not in_marina(at,6.0) and not on_seats(at)

# The suburbs stand between SUBURB_GAP and SUBURB_REACH metres from the road, past the stadium's
# lots, and clear of every mapped building and ramp.
const SUBURB_GAP := 260.0
const SUBURB_REACH := 560.0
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
	build_landmarks()
	# Pit garages on the right of the start straight, in front of the paddock building, and the
	# Start/Finish Grandstand on the left, with its top rows covered. It runs from the T19 exit to
	# the footbridge before the Turn 1 North Grandstand.
	build_pit_garages(Color("#ff5a8a"))
	var tribune := preload("res://src/tracks/covered_tribune.gd").new(STAND_TEAL)
	tribune.build(self,"StartFinish",LINE-193,LINE+75,-20,20,6,STAND_TEAL)
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	build_stands()
	build_beach_club()
	build_podium()
	build_dressing()
	# Belts of South Florida royal palms and tropical shade trees along the campus edges, standing
	# over the catch fences around the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(2025,[Vector2(26.0,42.0),Vector2(64.0,96.0)],{"palm":0.72,"broadleaf":0.28},tree_allowed,26.0)
	# Sparse procedural infill beyond the stadium lots to complement the 1,000+ real OSM buildings.
	var suburbs := Town.new(self,2026)
	suburbs.wall_colours = FACADES+[Color("#f2e3c6"),Color("#d8e4e0"),Color("#efd4cf")]
	suburbs.pitched_share = 0.25
	suburbs.roof_colour = Color("#9a6a52")
	suburbs.empty_share = 0.55
	suburbs.floors = Vector2i(1,3)
	suburbs.tall_share = 0.0
	suburbs.tall_floors = Vector2i(6,12)
	suburbs.build()
	# Royal palms along the walks and round the stadium, with tropical shade trees.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2022
	tree_mix = {"palm":0.82,"broadleaf":0.18}
	build_forest(rng,260)

# Hard Rock Stadium: the bowl on its mapped outline and the canopy round the top of it, in pieces
# from CANOPY_OUT metres outside the outline in to the opening over the pitch, all in one mesh.
func build_stadium() -> void:
	var outline := PackedVector2Array()
	for k in range(0,Map.STADIUM.size(),2): outline.append(Vector2(Map.STADIUM[k],Map.STADIUM[k+1])*plan_scale)
	if Geometry2D.is_polygon_clockwise(outline): outline.reverse()
	var opening := PackedVector2Array()
	for corner: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
		opening.append((STADIUM_OPENING.position+STADIUM_OPENING.size*corner)*plan_scale)
	building_outlines.append(outline)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	building_rects.append(bounds)
	var centre := Vector2.ZERO
	for point in outline: centre += point
	centre /= outline.size()
	var floor_y := INF
	for point in outline: floor_y = minf(floor_y,forest_floor(Vector3(point.x,0,point.y)).y)
	var pitch_y := floor_y
	for x in range(-4,5):
		for z in range(-6,7): pitch_y = maxf(pitch_y,forest_floor(Vector3(centre.x+x*12.0,0,centre.y+z*12.0)).y)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(from: PackedVector2Array, low: float, to: PackedVector2Array, high: float, colour: Color) -> void:
		for k in range(outline.size()):
			var j := (k+1)%outline.size()
			Tribune.panel(surface,Vector3(from[k].x,floor_y+low,from[k].y),Vector3(from[j].x,floor_y+low,from[j].y),
				Vector3(to[j].x,floor_y+high,to[j].y),Vector3(to[k].x,floor_y+high,to[k].y),colour)
	# The outline drawn share of the way from the opening's edge (0) to the outer wall (1).
	var edge: Array[Vector2] = []
	for point in outline:
		edge.append(Vector2(clampf(point.x,opening[0].x,opening[2].x),clampf(point.y,opening[0].y,opening[2].y)))
	# Outline points facing the opening's straight edges leave its corners out; pull the nearest
	# point of the outline on to each corner.
	for corner in opening:
		var nearest := 0
		for k in range(outline.size()):
			if outline[k].distance_squared_to(corner)<outline[nearest].distance_squared_to(corner): nearest = k
		edge[nearest] = corner
	var at_share := func(share: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for k in range(outline.size()): points.append(edge[k].lerp(outline[k],share))
		return points
	var wall: PackedVector2Array = at_share.call(1.0)
	var eaves: PackedVector2Array = at_share.call(1.0+CANOPY_OUT/80.0)
	var lip: PackedVector2Array = at_share.call(0.0)
	var pitch := PackedVector2Array()
	for point in edge: pitch.append(centre+(point-centre)*0.86)
	# The outer wall with the shadow gap under the canopy, the canopy, and inside it the seats down
	# to the pitch.
	ring.call(wall,-1.0,wall,20.0,STADIUM_CONCRETE)
	ring.call(wall,20.0,wall,26.5,Color("#445159"))
	ring.call(wall,26.5,wall,STADIUM_BOWL,STADIUM_ROOF)
	ring.call(wall,STADIUM_BOWL,eaves,STADIUM_BOWL,STADIUM_ROOF.darkened(0.3))
	ring.call(eaves,STADIUM_BOWL,eaves,STADIUM_BOWL+STADIUM_CANOPY,STADIUM_ROOF)
	ring.call(eaves,STADIUM_BOWL+STADIUM_CANOPY,lip,STADIUM_BOWL+STADIUM_CANOPY,STADIUM_ROOF)
	ring.call(lip,STADIUM_BOWL+STADIUM_CANOPY,lip,STADIUM_BOWL,STADIUM_ROOF.darkened(0.2))
	ring.call(pitch,pitch_y-floor_y+1.2,at_share.call(0.75),26.0,STAND_TEAL.darkened(0.25))
	ring.call(pitch,-1.0,pitch,pitch_y-floor_y+1.2,STADIUM_CONCRETE)
	for index in Geometry2D.triangulate_polygon(pitch):
		surface.set_normal(Vector3.UP)
		surface.set_color(Color("#4f8a3c"))
		surface.set_uv(Vector2.ZERO)
		surface.add_vertex(Vector3(pitch[index].x,pitch_y+0.2,pitch[index].y))
	var mesh := MeshInstance3D.new()
	mesh.name = "HardRockStadium"
	mesh.mesh = surface.commit()
	mesh.material_override = material(Color.WHITE)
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
	# Several oblique decks can overlap. Register each continuous
	# covered run only once so rain, light and sound agree.
	var first := -1.0
	for i in range(floori(bends[11].x/STEP),ceili(bends[16].x/STEP)):
		var s := i*STEP
		if under_ramp(flat(centres[i]),0.0):
			if first<0: first = s
		elif first>=0:
			pavement_profile.spans.append(Vector2((first+s-STEP)*0.5,(s-first)*0.5))
			first = -1.0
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

var marina_bounds := Rect2()
func in_marina(at: Vector2, margin: float) -> bool:
	return marina_bounds.size.x>0.0 and marina_bounds.grow(margin).has_point(at)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 1. Hard Rock Stadium's 4 angled white cable-stayed corner roof spires + tension cables.
	var st_centre := Vector2(188.5,76.5)*plan_scale
	var st_corners := [Vector2(311.3,-61.2),Vector2(63.7,-59.3),Vector2(66.3,214.3),Vector2(312.7,212.4)]
	for corner_plan: Vector2 in st_corners:
		var c2 := corner_plan*plan_scale
		var out2 := (c2-st_centre).normalized()
		var foot := forest_floor(Vector3(c2.x,0.0,c2.y))
		var base := foot+Vector3(out2.x,0.0,out2.y)*4.0
		var mast_h := 66.0
		var up_dir := (Vector3.UP+Vector3(out2.x,0.0,out2.y)*0.22).normalized()
		var side_dir := Vector3(-out2.y,0.0,out2.x)
		var fwd_dir := side_dir.cross(up_dir).normalized()
		var mast_basis := Basis(side_dir,up_dir,fwd_dir)
		var mast_mid := base+up_dir*(mast_h*0.5)
		scenery.add_box(Vector3(2.4,mast_h,2.4),Transform3D(mast_basis,mast_mid),paint,shade,false,STADIUM_ROOF)
		# Tapered upper spire
		var tip := base+up_dir*mast_h
		scenery.add_box(Vector3(1.1,10.0,1.1),Transform3D(mast_basis,tip+up_dir*4.5),paint,flat_sh,false,STADIUM_ROOF)
		# Two tension stays from near the mast peak down to the canopy edges.
		var peak := base+up_dir*(mast_h-3.0)
		var tangents := [Vector2(-out2.y,out2.x),Vector2(out2.y,-out2.x)]
		for t2: Vector2 in tangents:
			var anchor2 := c2-out2*24.0+t2*52.0
			var anchor := Vector3(anchor2.x,foot.y+STADIUM_BOWL+STADIUM_CANOPY,anchor2.y)
			var delta := anchor-peak
			var cable_len := delta.length()
			var cable_up := delta/cable_len
			var cable_right := cable_up.cross(Vector3.UP)
			if cable_right.length_squared()<0.001: cable_right = Vector3.RIGHT
			cable_right = cable_right.normalized()
			var cable_fwd := cable_right.cross(cable_up).normalized()
			scenery.add_box(Vector3(0.32,cable_len,0.32),Transform3D(Basis(cable_right,cable_up,cable_fwd),(peak+anchor)*0.5),
				paint,flat_sh,false,Color("#d8dde2"))
	# 2. Marina inside Turns 6-8.
	var m_centre := Vector2(560.0,442.0)*plan_scale
	var m_floor := forest_floor(Vector3(m_centre.x,0.0,m_centre.y))
	var m_yaw := -0.22
	var m_basis := Basis(Vector3.UP,m_yaw)
	var m_w := 86.0
	var m_d := 46.0
	marina_bounds = Rect2(m_centre-Vector2(54.0,36.0),Vector2(108.0,72.0))
	taken_ground.append(marina_bounds)
	# Painted turquoise "water" deck slab + white boardwalk perimeter.
	scenery.add_box(Vector3(m_w,0.22,m_d),Transform3D(m_basis,m_floor+Vector3.UP*0.11),paint,flat_sh,false,Color("#1ba5c4"))
	scenery.add_box(Vector3(m_w+4.4,0.34,2.4),Transform3D(m_basis,m_floor+Vector3.UP*0.17+m_basis*Vector3(0,0,-m_d*0.5-1.0)),paint,flat_sh,false,Color("#f0ece4"))
	scenery.add_box(Vector3(m_w+4.4,0.34,2.4),Transform3D(m_basis,m_floor+Vector3.UP*0.17+m_basis*Vector3(0,0,m_d*0.5+1.0)),paint,flat_sh,false,Color("#f0ece4"))
	scenery.add_box(Vector3(2.4,0.34,m_d),Transform3D(m_basis,m_floor+Vector3.UP*0.17+m_basis*Vector3(-m_w*0.5-1.0,0,0)),paint,flat_sh,false,Color("#f0ece4"))
	scenery.add_box(Vector3(2.4,0.34,m_d),Transform3D(m_basis,m_floor+Vector3.UP*0.17+m_basis*Vector3(m_w*0.5+1.0,0,0)),paint,flat_sh,false,Color("#f0ece4"))
	# 2026 MSC Yacht Club. Five stepped decks inside the Marina bend,
	# approximately 264 x 96 x 50 feet. Reuse the marina's unshadowed batch.
	var white := Color("#cdd6de")
	var glass := Color("#203849")
	var hull := Transform3D(m_basis,m_floor)
	scenery.add_box(Vector3(80,3.8,29),hull.translated_local(Vector3(0,1.1,0)),paint,flat_sh,true,white)
	# Leave the forward end of the first deck open for the pool.
	scenery.add_box(Vector3(12,0.15,20),hull.translated_local(Vector3(32,3.06,0)),paint,flat_sh,false,Color("#ad8760"))
	scenery.add_box(Vector3(8,0.12,15),hull.translated_local(Vector3(32,3.18,0)),paint,flat_sh,false,Color("#158499"))
	for level in 4:
		var span := 60.0-level*9.0
		var cabin := Vector3(-7.0-level*2.0,4.2+level*3.0,0)
		scenery.add_box(Vector3(span,2.4,23-level),hull.translated_local(cabin),paint,flat_sh,false,glass)
		scenery.add_box(Vector3(span+6,0.6,28-level),hull.translated_local(cabin+Vector3.UP*1.5),paint,flat_sh,false,white)
		for side in [-1,1]:
			var rail := cabin+Vector3(0,-0.88,side*(14.0-level*0.5))
			scenery.add_box(Vector3(span+4,0.64,0.22),hull.translated_local(rail),paint,flat_sh,false,STAND_TEAL)
	scenery.add_box(Vector3(33,0.14,20),hull.translated_local(Vector3(-13,15.05,0)),paint,flat_sh,false,Color("#ac9379"))
	scenery.add_box(Vector3(16,1.6,10),hull.translated_local(Vector3(-19,15.9,0)),paint,flat_sh,false,white)
	# 3. Branded F1 Paddock Club / Race Control Tower beside the pit straight / pit exit.
	var ts := bends[0].x-48.0
	var tf := forest_floor(road(ts,32.0))
	if clear_of_road(tf,24.0) and not in_building(flat(tf),3.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.4,16.5,7.4),Transform3D(tb,tf+Vector3.UP*8.25),paint,shade,true,Color("#f4f3ef"))
		scenery.add_box(Vector3(9.8,3.8,9.8),Transform3D(tb,tf+Vector3.UP*17.6),paint,shade,false,Color("#243340"))
		scenery.add_box(Vector3(10.4,0.75,10.4),Transform3D(tb,tf+Vector3.UP*19.8),paint,shade,false,STAND_PINK)
		scenery.add_box(Vector3(7.8,0.85,7.8),Transform3D(tb,tf+Vector3.UP*11.8),paint,flat_sh,false,STAND_TEAL)
		scenery.add_box(Vector3(7.8,0.65,7.8),Transform3D(tb,tf+Vector3.UP*6.2),paint,flat_sh,false,STAND_PINK)
	# 4. The bridges over the track, with Miami turquoise and flamingo-pink stripes.
	for k in range(BRIDGES.size()):
		var bs: float = LINE+BRIDGES[k]
		var span_c := Color("#eceae4")
		var top_stripe := STAND_TEAL if k%2==0 else STAND_PINK
		var bot_stripe := STAND_PINK if k%2==0 else STAND_TEAL
		pavement_profile.spans.append(Vector2(bs,1.3))
		var mid := road(bs)
		var right := across(bs)
		var along := direction(bs)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var deck_y := mid.y+7.0
		var reaches: Array[float] = []
		for side: float in [-1.0,1.0]:
			var reach := wall_at(bs,side)+3.2
			# Over the pit lane the pier stands beyond the verge outside it.
			if side==pit_side and paved_pit_side(bs)!=0.0: reach = maxf(reach,PIT_EDGE+3.0)
			reaches.append(reach)
			var foot := forest_floor(mid+right*side*reach)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#d4d1ca"))
		var span_len := reaches[0]+reaches[1]+1.6
		var middle := Vector3(mid.x,deck_y,mid.z)+right*(reaches[1]-reaches[0])*0.5
		scenery.add_box(Vector3(span_len,2.3,2.6),Transform3D(basis,middle),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.48,0.08),Transform3D(basis,middle+Vector3.UP*0.42+along*face),paint,flat_sh,false,top_stripe)
			scenery.add_box(Vector3(span_len-2.0,0.48,0.08),Transform3D(basis,middle-Vector3.UP*0.42+along*face),paint,flat_sh,false,bot_stripe)

# Where aerial photographs of January 2025 show a bridge over the road, in lap metres.
const BRIDGES := [97.0,430.0,1277.0,1568.0,2415.0,2838.0,3205.0,4416.0,5118.0]
const STAND_TEAL := Color("#1fb5ad")
const STAND_PINK := Color("#ff5a8a")
# Seating from the official Miami Grand Prix campus map (f1miamigp.com, on the grandstand page for
# the 2027 race; the drawing was uploaded in October 2025), placed by lap distance (metres after
# the start line) on the driver's side (-1 left, 1 right), with the front of the seats this many
# metres from the centreline. The map is an unlabelled drawing, not to scale: each stand is placed
# at its corner and side, matched to the turns the official grandstand page lists for it, and its
# ends are good to about 50 m. The Start/Finish Grandstand is the covered tribune built in
# build_scenery(). The map has no seats at Turns 4 and 5, on the run from the Marina to the Beach,
# under the Turnpike ramps, beside the back straight, or between Turn 19 and the back straight.
# https://s40320.pcdn.co/wp-content/uploads/2025/10/F1_-Interactive-Map_Updated_Discovery_2-scaled-e1779901726996.jpg
# Two seat guides give the rows: Turn 1 North about 32, the back 12 of them under a roof, the
# Marina about 30 and North Beach about 33. The others' rows are estimates. A stand's front moves
# back with the wall where the run-off is deeper.
# https://oversteer48.com/miami-f1-turn-1/
# [name, from, to, side, front, rows, trim, share of the rows under a roof]
const STANDS := [
	# Beside the end of the start straight, from the footbridge after the Start/Finish Grandstand to
	# where Turn 1's run-off opens. The official page gives it Turns 1, 2 and 3.
	["Turn 1 North",102.0,190.0,-1.0,22.0,32,STAND_TEAL,0.38],
	# Three blocks round the outside of the Marina loop, from Turn 6's exit to Turn 8's entry,
	# facing the marina and the MSC Yacht Club inside it.
	["Marina",1290.0,1500.0,1.0,22.0,30,STAND_TEAL,0.0],
	# The two Beach stands face each other at Turns 11 and 12: a straight one on the outside of
	# Turn 11 on its approach, and a curved one from Turn 11's apex round the outside of Turn 12,
	# across the road from the Beach Club. The official page names them North Beach and Verizon
	# South Beach without saying which is which; a 2024 seating guide puts Beach South outside
	# Turn 11.
	["Verizon South Beach",2845.0,2975.0,1.0,22.0,24,STAND_PINK,0.0],
	["North Beach",2985.0,3185.0,-1.0,22.0,33,STAND_PINK,0.0],
	# From just after the Turn 17 hairpin round the outside of Turn 18.
	["Turn 18",4786.0,4930.0,1.0,22.0,24,STAND_TEAL,0.0]
]
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const ROW_DEPTH := 0.8
var seating: Array[Rect2] = []
# The bays of the stands and the Beach Club's deck, filed by SEAT_CELL square, so that no tree
# stands on them.
const SEAT_CELL := 64.0
var seat_cells := {}
func build_stands() -> void:
	var atlas := Tribune.new(STAND_TEAL)
	for stand: Array in STANDS:
		var from: float = stand[1]
		var to: float = stand[2]
		var side: float = stand[3]
		var front: float = stand[4]
		var seats := Terraces.new(self,atlas.mat,stand[6])
		var covered: float = stand[7]
		if covered>0.0: seats.roof_reach = covered
		for run: Array in stand_runs(from,to,side,front,stand[5]*ROW_DEPTH):
			seats.bank(run,covered>0.0)
		if seats.bays.is_empty(): continue
		seats.finish(stand[0])
		for bay in seats.bays: reserve(bay)
		crowd_spots.append(forest_floor(road(LINE+(from+to)*0.5,side*(front+8.0)))+Vector3.UP*4.0)

# Keeps a piece of spectator ground, in ground metres, free of trees, town blocks and the
# trackside pieces built after it.
func reserve(rect: Rect2) -> void:
	seating.append(rect)
	taken_ground.append(rect)
	for z in range(floori(rect.position.y/SEAT_CELL),floori(rect.end.y/SEAT_CELL)+1):
		for x in range(floori(rect.position.x/SEAT_CELL),floori(rect.end.x/SEAT_CELL)+1):
			if not seat_cells.has(Vector2i(x,z)): seat_cells[Vector2i(x,z)] = []
			seat_cells[Vector2i(x,z)].append(rect)

func on_seats(at: Vector2) -> bool:
	for bay: Rect2 in seat_cells.get(Vector2i((at/SEAT_CELL).floor()),[]):
		if bay.has_point(at): return true
	return false

# Whether seats may stand on this ground point: clear of the other parts of the lap by margin, of
# the buildings, the ramps, the Marina, the pits and other seats.
func stand_ground(at: Vector3, margin: float) -> bool:
	var plan := flat(at)
	return clear_of_road(at,margin) and not in_building(plan,2.0) and not under_ramp(plan,2.0) and not in_marina(plan,2.0) \
		and not in_pits(at,2.0) and not on_seats(plan)

# Cross sections in plan metres about every 12 m from lap distance from to to, front metres out on
# one side and depth metres deep, as runs of neighbouring sections. A section is made shallower
# where a building or another part of the lap lies behind it, and left out where its front would
# stand on them.
func stand_runs(from: float, to: float, side: float, front: float, depth: float) -> Array:
	var runs := []
	var run := []
	var count := maxi(1,ceili((to-from)/12.0))
	for i in count+1:
		var s := LINE+lerpf(from,to,float(i)/count)
		var lead := maxf(front,wall_at(s,side)+5.0)
		var near := road(s,side*lead)
		var reach := depth
		while reach>6.0 and not stand_ground(road(s,side*(lead+reach)),BARRIER+4.0): reach -= 2.0
		if not stand_ground(near,BARRIER+2.0) or not stand_ground(road(s,side*(lead+reach)),BARRIER+4.0):
			if run.size()>1: runs.append(run)
			run = []
			continue
		var rear := road(s,side*(lead+reach))
		run.append([near.x/plan_scale,near.z/plan_scale,rear.x/plan_scale,rear.z/plan_scale])
	if run.size()>1: runs.append(run)
	return runs

# The Beach Club inside Turn 12, across the road from the North Beach stand, as the official map
# draws it: a sand deck of guests under beach umbrellas from BEACH_CLUB.x to BEACH_CLUB.y lap metres on the
# right, BEACH_FRONT metres out and up to BEACH_DEPTH deep, a stage at its back and the low
# pavilion behind the stage.
const BEACH_CLUB := Vector2(3035.0,3145.0)
const BEACH_FRONT := 22.0
const BEACH_DEPTH := 34.0
const BEACH_STEP := 10.0
const SAND := Color("#e3c89a")
const PAVILION := Color("#c3c6c8")
func build_beach_club() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var guests := Dressing.new(self)
	var canopies := [STAND_PINK,STAND_TEAL,Color("#f4f3ef")]
	var stage_s := 0.0
	var stage_reach := 0.0
	var k := 0
	var s := BEACH_CLUB.x
	while s<=BEACH_CLUB.y:
		var station := LINE+s
		var reach := BEACH_DEPTH
		while reach>8.0 and not stand_ground(road(station,BEACH_FRONT+reach),BARRIER+4.0): reach -= 2.0
		if reach>8.0 and stand_ground(road(station,BEACH_FRONT),BARRIER+2.0):
			var out := across(station).slide(Vector3.UP).normalized()
			var basis := Basis(out,Vector3.UP,out.cross(Vector3.UP))
			var middle := forest_floor(road(station,BEACH_FRONT+reach*0.5))
			scenery.add_box(Vector3(reach,0.3,BEACH_STEP+0.4),Transform3D(basis,middle+Vector3.UP*0.15),paint,flat_sh,false,SAND)
			# Guests facing the road, either side of the umbrella poles and clear of the stage.
			var deck := middle+Vector3.UP*0.3
			for row in range(floori((reach-9.0)/4.0)):
				guests.pack_cell(deck+out*(1.0+row*4.0-reach*0.5)-basis.z*BEACH_STEP*0.5,basis.z,out,2.0,BEACH_STEP,0)
			# Umbrellas in rows across the deck, clear of the stage at its back.
			var lane := BEACH_FRONT+4.0
			while lane<BEACH_FRONT+reach-8.0:
				var foot := forest_floor(road(station,lane))
				scenery.add_box(Vector3(0.12,2.4,0.12),Transform3D(basis,foot+Vector3.UP*1.5),paint,flat_sh,false,Color("#f4f3ef"))
				scenery.add_box(Vector3(2.6,0.25,2.6),Transform3D(basis,foot+Vector3.UP*2.75),paint,shade,false,canopies[k%canopies.size()])
				k += 1
				lane += 7.0
			var corners: Array[Vector3] = [road(station-BEACH_STEP*0.5,BEACH_FRONT),road(station+BEACH_STEP*0.5,BEACH_FRONT),
				road(station-BEACH_STEP*0.5,BEACH_FRONT+reach),road(station+BEACH_STEP*0.5,BEACH_FRONT+reach)]
			var rect := Rect2(flat(corners[0]),Vector2.ZERO)
			for point in corners: rect = rect.expand(flat(point))
			reserve(rect)
			if reach>stage_reach:
				stage_reach = reach
				stage_s = station
		s += BEACH_STEP
	if stage_reach<=0.0: return
	# The stage at the back of the deck where it is deepest, facing the track, with its screen.
	var out := across(stage_s).slide(Vector3.UP).normalized()
	var basis := Basis(out,Vector3.UP,out.cross(Vector3.UP))
	var back := forest_floor(road(stage_s,BEACH_FRONT+stage_reach-4.0))
	scenery.add_box(Vector3(7.0,1.2,16.0),Transform3D(basis,back+Vector3.UP*0.6),paint,shade,true,Color("#24323d"))
	scenery.add_box(Vector3(0.5,5.0,14.0),Transform3D(basis,back+out*3.2+Vector3.UP*3.7),paint,shade,false,STAND_TEAL)
	scenery.add_box(Vector3(0.1,3.6,12.4),Transform3D(basis,back+out*2.9+Vector3.UP*3.7),paint,flat_sh,false,Color("#1d3550"))
	crowd_spots.append(forest_floor(road(stage_s,BEACH_FRONT+stage_reach*0.5))+Vector3.UP*2.0)
	# The pavilion behind the stage, where there is room.
	var pavilion := forest_floor(road(stage_s,BEACH_FRONT+stage_reach+9.0))
	var fits := true
	for along: float in [-15.0,0.0,15.0]:
		for lane: float in [4.0,14.0]:
			if not stand_ground(road(stage_s+along,BEACH_FRONT+stage_reach+lane),BARRIER+4.0): fits = false
	if fits:
		scenery.add_box(Vector3(10.0,7.0,30.0),Transform3D(basis,pavilion+Vector3.UP*3.5),paint,shade,true,PAVILION)
		var rect := Rect2(flat(pavilion)-Vector2(16.0,16.0),Vector2(32.0,32.0))
		reserve(rect)

# The podium on the stadium's south face, on the right of the run from Turn 3 to Turn 4, where the
# official map draws it: a teal-clad base with the three steps on top, at the first place from
# PODIUM_FROM to PODIUM_TO lap metres with room between the road and the stadium.
const PODIUM_FROM := 640.0
const PODIUM_TO := 880.0
const PODIUM_LANE := 22.0
const PODIUM_GOLD := Color("#d9a93a")
func build_podium() -> void:
	var s := PODIUM_FROM
	while s<=PODIUM_TO:
		var station := LINE+s
		var fits := true
		for along: float in [-12.0,0.0,12.0]:
			for lane: float in [0.0,10.0]:
				if not stand_ground(road(station+along,PODIUM_LANE+lane),BARRIER+2.0): fits = false
		if fits:
			var paint := material(Color.WHITE)
			var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var out := across(station).slide(Vector3.UP).normalized()
			var basis := Basis(out,Vector3.UP,out.cross(Vector3.UP))
			var along := out.cross(Vector3.UP)
			var centre := forest_floor(road(station,PODIUM_LANE+5.0))
			scenery.add_box(Vector3(10.0,3.5,24.0),Transform3D(basis,centre+Vector3.UP*1.75),paint,shade,true,STAND_TEAL)
			# First in the middle, second and third either side.
			for step: Array in [[0.0,2.2],[-4.2,1.6],[4.2,1.0]]:
				var height: float = step[1]
				scenery.add_box(Vector3(3.6,height,4.0),Transform3D(basis,centre+along*step[0]+Vector3.UP*(3.5+height*0.5)),paint,shade,false,PODIUM_GOLD)
			reserve(Rect2(flat(centre)-Vector2(13.0,13.0),Vector2(26.0,26.0)))
			return
		s += 10.0

# Hospitality tents, low buildings and car parks on the stadium's lots. Spectators sit in the
# stands and at the Beach Club: the official map has no standing areas at the barriers.
const Dressing := preload("res://src/tracks/dressing.gd")
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2023
	dressing.villages(rng,lot_open,Color("#f1ede4"),STAND_TEAL)

# Whether a piece of the dressing may stand at this ground point: clear of every building, ramp,
# the MIA Marina and the seats.
func lot_open(location: Vector3) -> bool:
	var at := flat(location)
	return not in_building(at,6.0) and not under_ramp(at,6.0) and not in_marina(at,8.0) and not on_seats(at)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The low sprawl of Miami-Dade all round on flat land, and the towers of downtown Miami about
	# 20 km to the south-south-east.
	return [[0,360,"city",0.4,0.5],[150,175,"city",1.0,0.25]]
