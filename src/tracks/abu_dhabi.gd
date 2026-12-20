extends "res://src/tracks/mapped_city.gd"

# Yas Marina Circuit, the layout raced since 2021: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/ae-2009.geojson
# The trace runs anticlockwise. Its first point is moved 15 m back onto the start line, which lies
# about 110 m beyond the timing line, located from Formula 1 timing position data.
const LAP_METRES := 5281.0
const POINTS := [
	Vector2(0,0), Vector2(0,-256.38), Vector2(-2.48,-269.48), Vector2(-11.01,-280.24),
	Vector2(-23.67,-288.61), Vector2(-36.95,-291.64), Vector2(-51.53,-290.05), Vector2(-218.22,-274.01),
	Vector2(-236.74,-269.88), Vector2(-250.96,-262.73), Vector2(-265.42,-249.58), Vector2(-273.29,-237.98),
	Vector2(-303.37,-173.54), Vector2(-317.76,-152.72), Vector2(-331.37,-137.61), Vector2(-347.63,-124.5),
	Vector2(-362.51,-114.99), Vector2(-374.78,-108.08), Vector2(-400.63,-101.17), Vector2(-419.76,-99.99),
	Vector2(-440.07,-102.45), Vector2(-463.53,-109.83), Vector2(-487.73,-120.88), Vector2(-549.68,-146.37),
	Vector2(-596.48,-158.76), Vector2(-630.22,-163.96), Vector2(-659.94,-164.93), Vector2(-813.19,-166.88),
	Vector2(-909.84,-167.46), Vector2(-921.19,-166.55), Vector2(-930.43,-165.46), Vector2(-940.54,-159.58),
	Vector2(-952.22,-148.81), Vector2(-955.75,-141.84), Vector2(-957.77,-133.53), Vector2(-957.54,-125.33),
	Vector2(-955.3,-116.24), Vector2(-949.67,-108.94), Vector2(-944.14,-104.2), Vector2(-934.67,-97.91),
	Vector2(-892.83,-77.21), Vector2(-831.27,-54.54), Vector2(-493.41,112.35), Vector2(-362.65,177.32),
	Vector2(-289.67,213.39), Vector2(-233.01,240.71), Vector2(-162.14,270.77), Vector2(-32.39,331.62),
	Vector2(84.2,388.64), Vector2(95.46,394.97), Vector2(104.22,397.39), Vector2(109.56,396.89),
	Vector2(115.35,393.08), Vector2(117.07,382.9), Vector2(117.7,344.48), Vector2(118.83,336.15),
	Vector2(127.79,330.53), Vector2(212.24,320.15), Vector2(228.15,317.82), Vector2(263.82,308.89),
	Vector2(289.74,299.85), Vector2(332.03,278.53), Vector2(371.4,253.04), Vector2(409.31,219.38),
	Vector2(558.76,75.16), Vector2(593.62,42.42), Vector2(618.28,16.25), Vector2(648.56,-19.05),
	Vector2(672.24,-49.64), Vector2(705.43,-99.77), Vector2(734.14,-145.81), Vector2(778.54,-214.03),
	Vector2(795.34,-243.51), Vector2(797.84,-261.05), Vector2(796.61,-280.11), Vector2(789.11,-298.39),
	Vector2(781.63,-308.6), Vector2(773.86,-315.78), Vector2(762.01,-323.53), Vector2(750.13,-328.61),
	Vector2(738.94,-332.18), Vector2(719.77,-333.15), Vector2(705.48,-331.21), Vector2(691.42,-327.61),
	Vector2(678.44,-321.31), Vector2(666.11,-311.54), Vector2(654.85,-298.88), Vector2(646.35,-285.02),
	Vector2(640.34,-263.98), Vector2(603.55,-95.75), Vector2(597.94,-75.17), Vector2(594.73,-66.41),
	Vector2(590.02,-57.35), Vector2(520.52,26.25), Vector2(512.33,34.53), Vector2(503.55,39.67),
	Vector2(485.68,43.98), Vector2(383.3,51.71), Vector2(375.67,49.24), Vector2(371.05,43.61),
	Vector2(369.96,35.9), Vector2(368.92,-41.46), Vector2(366.39,-50.89), Vector2(364.19,-57.01),
	Vector2(358.84,-63.87), Vector2(348.31,-71.43), Vector2(334.51,-74.74), Vector2(265.67,-84.3),
	Vector2(253.13,-80.39), Vector2(245.15,-74.53), Vector2(239.78,-64.74), Vector2(234.78,-51.02),
	Vector2(231.45,-38.91), Vector2(228.66,-22.54), Vector2(227.66,-6.13), Vector2(230.49,155.43),
	Vector2(229.63,169.21), Vector2(226.61,186.47), Vector2(221.33,203.01), Vector2(215.89,214.12),
	Vector2(207.79,220.88), Vector2(198.1,227.74), Vector2(113.31,260.43), Vector2(74,277.96),
	Vector2(62.67,281.22), Vector2(48.01,282.6), Vector2(35.74,282.06), Vector2(21.17,280.28),
	Vector2(11.58,276.52), Vector2(5.21,269.73), Vector2(2.55,262.02), Vector2(1.83,245.07)
]
# The circuit stands on level reclaimed land on Yas Island, a few metres above the sea, with a
# gentle rise through the sweeping Turns 2-4 climb before returning to marina quay level (4.0 m)
# along the back straight, W Hotel bridge and marina basin.
const PROFILE := [
	Vector2(0,4.0), Vector2(200,4.0), Vector2(400,4.2), Vector2(600,4.9), Vector2(800,5.5),
	Vector2(1000,5.8), Vector2(1200,5.4), Vector2(1400,4.8), Vector2(1600,4.4), Vector2(1800,4.2),
	Vector2(2000,4.1), Vector2(2200,4.0), Vector2(2400,4.0), Vector2(2600,4.1), Vector2(2800,4.3),
	Vector2(3000,4.6), Vector2(3200,4.8), Vector2(3400,4.5), Vector2(3600,4.1), Vector2(3800,4.0),
	Vector2(4200,4.0), Vector2(4600,4.0), Vector2(5000,4.0), Vector2(5281,4.0)
]
# Each bend runs between two map point indices around the corner's apex from Formula 1 timing
# data. Turn 5 is the hairpin at the end of the first straight, and Turns 12 to 15 run round the
# marina and under the W Hotel.
const BENDS := [
	[1,5,"TURN 1"], [7,11,"TURN 2"], [12,21,"TURN 3"], [23,25,"TURN 4"],
	[28,40,"TURN 5"], [49,53,"TURN 6"], [54,56,"TURN 7"], [57,62,"TURN 8"],
	[72,87,"TURN 9"], [89,92,"TURN 10"], [93,96,"TURN 11"], [97,99,"TURN 12"],
	[101,105,"TURN 13"], [107,113,"TURN 14"], [115,121,"TURN 15"], [123,130,"TURN 16"]
]
const BRAKING := [0, 4, 5, 8, 11, 13]
# The map makes most of Turns 6, 7 and 12 at single points, tighter than the line driven in the
# race. Each entry is a map point index and the spread, in metres, over which the centreline is
# eased around it (mapped_track.gd ease_points).
const EASED := [[51,22.0],[55,12.0],[98,15.0]]
const Map := preload("res://src/tracks/abu_dhabi_map.gd")
const GRIDSHELL_SHADER := preload("res://src/tracks/gridshell.gdshader")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, sand, pale grey and cream
# render; blue and dark glass; and the pale glass of the W Hotel's towers.
const FACADES := [Color("#ecebe6"),Color("#d9c9a6"),Color("#c4c6c4"),Color("#e4d8bf"),Color("#6f8fa8"),
	Color("#46525c"),Color("#a9bac4")]
const W_HOTEL := 6
# The glass funnel at the middle of Ferrari World's roof, in plan metres.
const FERRARI_FUNNEL := Vector2(-1480.0,-381.0)
# The ground reaches out to this point, in plan metres, to take in Ferrari World.
const FAR_CORNER := Vector2(-1900.0,-830.0)
const Dressing := preload("res://src/tracks/dressing.gd")
# Mapped buildings standing where the official 2026 spectator map has seats: Yas Central on the run
# from Turn 4 to Turn 5, the West Pavilion outside Turn 8 and The House between the Marina and
# South Grandstands. Each is named by the first corner of its outline in Map.FOOTPRINTS; the
# circuit builds stands in their place (build_scenery()).
const SEATED_FOOTPRINTS := [Vector2(-651,-210),Vector2(215,349),Vector2(679,-3)]
# The irrigated lawn of Abu Dhabi Hill, as a factor on the sand's colour (grass_color).
const LAWN_TINT := Color(0.32,0.72,0.31)
# Town blocks keep this many metres off the hill.
const HILL_MARGIN := 20.0

func build_layout() -> void:
	# True north on the game plane, from the map's own longitude and latitude.
	north = Vector2(-0.991,-0.135)
	land_tint = Color("#c2aa82")
	city_tint = Color("#a89f92")
	# Typical air temperature at the race, on an early December evening, in °C.
	usual_temp_c = 26.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real 2021+ Formula 1 sectors: Sector 1 ends exiting the Turn 5 hairpin onto the long back
	# straight; Sector 2 ends exiting the banked Turn 9 Marsa corner.
	sector_splits = Vector2(bends[4].y+80.0-LINE,bends[8].y+60.0-LINE)/length_m
	var ground := AABB(ground_centre-ground_size*0.5,ground_size).expand(plan_point(FAR_CORNER))
	ground_centre = ground.get_center()
	ground_size = ground.size
	# The pit lane runs on the right of the start straight, in front of the pit building on the
	# marina side. As OpenStreetMap shows it, it leaves the road before Turn 16 and runs on past
	# Turn 1 to a tunnel under the track, rejoining after Turn 2. The game's lane runs only beside
	# the straight and rejoins before Turn 1.
	pit_from = -250.0
	pit_to = 200.0
	pit_box_from = -130.0
	pit_side = 1.0
	apply_profile(PROFILE,LAP_METRES)
	# Localized corner camber: the banked Turn 9 (Marsa corner, ~4.5 deg) plus subtle
	# positive camber at the Turn 5 hairpin and Turn 16.
	apply_banking([
		[bends[4].x,bends[4].y,2.5],
		[bends[8].x,bends[8].y,4.5],
		[bends[15].x,bends[15].y,2.5]
	],45.0)
	# The Grand Prix starts at sunset and finishes under floodlights.
	night_race = true
	# The sprint ends after the Turn 5 hairpin.
	sprint_finish = bends[4].y+50
	for flat_points: Array in Map.WATER:
		var ring := PackedVector2Array()
		for k in range(0,flat_points.size(),2): ring.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		water_rings.append(ring)
	index_shore()
	for k in range(0,Map.HILL.size(),2): hill_ring.append(Vector2(Map.HILL[k],Map.HILL[k+1])*plan_scale)
	hill_box = Rect2(hill_ring[0],Vector2.ZERO)
	for point in hill_ring: hill_box = hill_box.expand(point)
	hill_zone = Geometry2D.offset_polygon(hill_ring,HILL_MARGIN)[0]

# Abu Dhabi Hill (Map.HILL), its bounding box, and its outline widened by HILL_MARGIN.
var hill_ring := PackedVector2Array()
var hill_box := Rect2()
var hill_zone := PackedVector2Array()
# The ground the hill's spectators stand on (dressing.gd hillside_crowd()), kept free of trees.
var crowd_ground: Array = []

func on_hill(at: Vector2) -> bool:
	return hill_box.has_point(at) and Geometry2D.is_point_in_polygon(at,hill_ring)

func near_hill(at: Vector2) -> bool:
	return hill_box.grow(HILL_MARGIN).has_point(at) and Geometry2D.is_point_in_polygon(at,hill_zone)

func on_hill_ground(location: Vector3) -> bool:
	return on_hill(flat(location))

# The hill's lawn, green on the sand; every other chunk keeps its plain vertex format.
func hill_colours(vertices: PackedVector3Array, _normals: PackedVector3Array) -> PackedColorArray:
	var colours := PackedColorArray()
	for i in vertices.size():
		if not on_hill(flat(vertices[i])): continue
		if colours.is_empty():
			colours.resize(vertices.size())
			colours.fill(Color.WHITE)
		colours[i] = LAWN_TINT
	return colours

func _init() -> void:
	# Warm UAE desert sand, paving and landscaped lawns between the circuit's buildings.
	grass_color = Color("#cbb389")
	verge_color = Color("#bfa77e")
	# Yas Marina white and Abu Dhabi blue kerbs.
	curb_light = Color("#f0f0ec")
	curb_dark = Color("#1e7bb8")
	# Level ground at the road's height, sloping down to the water (build_rolling_heights).
	hillside_grade = 0.0
	rolling_terrain = true
	grid_spacing = 12.0
	embankment_width = 28.0
	embankment_most = 34.0
	# The escape roads are Yas Blue painted asphalt.
	runoff_paved = true

func adjust_centreline(count: int) -> void:
	ease_points(count,POINTS,EASED)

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

# The land lies level just below the road. At the water it slopes down to a bed below the water's
# level, which lies WATER_BELOW metres below the road; its real level was not checked. Close to
# the road the land stays level to the water's edge, as along the marina's quays.
const GROUND_BELOW := 0.35
const WATER_BELOW := 3.0
const SHORE_GRADE := 0.5
const WATER_BED := -3.0
const QUAY := BARRIER+4.0
# The water runs on this far past the edge of the ground, where the land beyond rises from it.
const WATER_REACH := 320.0
func water_level() -> float:
	return centres[0].y-WATER_BELOW

func minimum_reach(s: float, side: float) -> float:
	# Spread the outer banks of the two wide hairpins inland.
	if side>0:
		for j in [4,8]:
			if s>bends[j].x-35 and s<bends[j].y+35: return 34.0
	return embankment_width

func build_rolling_heights() -> void:
	var level := water_level()
	var land := centres[0].y-GROUND_BELOW
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var distance := shore_distance(at)
			var shore := -distance if in_water(at) else distance
			hill_heights[z*hill_columns+x] = minf(land,level+maxf(shore*SHORE_GRADE,WATER_BED))
	var radius := ceili((QUAY+grid_spacing)/grid_spacing)
	for i in range(0,centres.size()-1,3):
		var p := centres[i]
		var cell := Vector2i(((Vector2(p.x,p.z)-hill_origin)/grid_spacing).floor())
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				if (hill_origin+Vector2(x,z)*grid_spacing).distance_to(Vector2(p.x,p.z))<QUAY:
					hill_heights[z*hill_columns+x] = p.y-GROUND_BELOW
	apply_dem_hills()
	# Clear the terrain mesh beneath the pit ramps and their retaining walls.
	for d in range(8,122,4):
		var p := road(LINE+d,13.5)
		var cell := Vector2i(((flat(p)-hill_origin)/grid_spacing).floor())
		for z in range(cell.y-1,cell.y+3):
			for x in range(cell.x-1,cell.x+3):
				if (hill_origin+Vector2(x,z)*grid_spacing).distance_to(flat(p))>grid_spacing*1.5+3.5: continue
				var k := z*hill_columns+x
				hill_heights[k] = minf(hill_heights[k],p.y-GROUND_BELOW)

# The shared terrain blend, measured from the land's level, with 30% banks; it leaves the water
# alone and fades out within 60 m of the shore.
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
				var lim := p.y+maxf(0.0,d-clearance)*0.3-GROUND_BELOW
				if lim<ceiling[k]: ceiling[k] = lim
	var land := centres[0].y-GROUND_BELOW
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var rw := smoothstep(55.0,165.0,road_dist[k])
			if rw<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			if in_water(at): continue
			var sw := smoothstep(20.0,60.0,shore_distance(at))
			if sw<=0.0: continue
			var dem_y := land+sample_dem(at/plan_scale)
			var blended := lerpf(hill_heights[k],dem_y,rw*sw)
			hill_heights[k] = minf(blended,ceiling[k])

# Paved escape roads beyond the heavy braking zones of Turns 1, 5, 6, 9, 12 and 14.
func has_outside_runoff(s: float) -> bool:
	for i in BRAKING:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# Yas Marina cyan-blue painted asphalt run-off aprons.
const YAS_BLUE := Color("#2c8fc9")
const YAS_BLUE_DEEP := Color("#237eb5")
func runoff_paved_at(_s: float) -> bool:
	return true

func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	return YAS_BLUE if posmod(floori(at/12.0),2)==0 else YAS_BLUE_DEEP

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+230 or s>length_m-260 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_water(at) and shore_distance(at)>4.0 and not in_building(at,4.0) and not on_hill(at) and not Dressing.in_crowd(crowd_ground,at)

func on_dry_ground(location: Vector3) -> bool:
	return not in_water(flat(location))

func mast_allowed(base: Vector3) -> bool:
	return super.mast_allowed(base) and not in_water(flat(base))

func town_allowed(location: Vector3) -> bool:
	var at := flat(location)
	if at.x<-1100.0*plan_scale or at.x>1050.0*plan_scale or at.y<-500.0*plan_scale or at.y>600.0*plan_scale:
		return false
	return not in_water(at) and shore_distance(at)>30.0 and not in_building(at,8.0) and not near_hill(at)

# A cut-and-cover pit exit compressed into the available straight.
# The main course keeps its own height and the merge stays before T1.
const TUNNEL_DEPTH := 1.8

func road(s: float, lane := 0.0) -> Vector3:
	var point := super.road(s,lane)
	if lane>CUT_IN and lane<CUT_BACK and s>LINE+8 and s<LINE+120:
		var drop := smoothstep(LINE+8,LINE+52,s)*(1.0-smoothstep(LINE+76,LINE+120,s))
		point.y -= TUNNEL_DEPTH*drop*smoothstep(CUT_IN,CUT_OUT,lane)*(1.0-smoothstep(PIT_EDGE,CUT_BACK,lane))
	return point

func build_exit_tunnel() -> void:
	# Short-range lights affect the car and the lane under the roof only.
	for d in [47,58,69,80]:
		var lamp := OmniLight3D.new()
		lamp.position = road(LINE+d,13.5)+Vector3.UP*3.7
		lamp.light_color = Color("#e1f2ff")
		lamp.light_energy = 2.4
		lamp.omni_range = 8.2
		lamp.omni_attenuation = 0.8
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 65
		lamp.distance_fade_length = 20
		add_child(lamp)
	var white := material(Color.WHITE)
	var light := night_material(Color("#eef3f5"),Color("#e0f7ff"))
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for d in range(42,86,2):
		var s := LINE+d+1
		var forward := (road(s+1,13.5)-road(s-1,13.5)).normalized()
		var basis := Basis.looking_at(forward,Vector3.UP)
		var floor_point := road(s,13.5)
		var roof := floor_point+Vector3.UP*4.34
		scenery.add_box(Vector3(6.9,0.42,2.08),Transform3D(basis,roof),white,shadow,false,Color("#c7ccce"))
		for side: float in [-1,1]:
			var wall := floor_point+basis.x*side*3.29+Vector3.UP*2.01
			scenery.add_box(Vector3(0.28,4.32,2.12),Transform3D(basis,wall),white,shadow,false,Color("#a6b3b7"))
			scenery.add_box(Vector3(0.34,0.44,2.06),Transform3D(basis,wall-Vector3.UP*1.25),white,flat_sh,false,YAS_BLUE)
			if d%6==0:
				scenery.add_box(Vector3(0.32,0.09,1.75),Transform3D(basis,roof+basis.x*side*2.25-Vector3.UP*0.27),light,flat_sh)

func build_scenery() -> void:
	build_exit_tunnel()
	build_start_bridge("A B U   D H A B I")
	build_corner_boards(BENDS,BRAKING)
	build_water()
	build_pontoons()
	build_yachts()
	build_buildings(unseated_footprints(),FACADES)
	build_w_hotel()
	build_ferrari_world()
	build_landmarks()
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight and the main grandstand on the left.
	build_pit_garages(Color("#7a5c2e"))
	# The Main Grandstand runs from before the line to the braking zone for Turn 1, 147 m before
	# and 233 m after it on OpenStreetMap.
	stands(LINE-140,LINE+220,-1.0,24.0,6,Color("#e8e4da"))
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# On the right from Turn 4 to the end of the lap, where OpenStreetMap and the official 2026
	# spectator map put them: Yas Central before the Turn 5 hairpin, the North Grandstand round
	# its outside, the temporary North Straight stand after its exit, the temporary West Straight
	# stand before Turn 6, the West Grandstand from Turn 6 to the entry of Turn 8, the West
	# Pavilion outside Turn 8, the Marina Grandstand before Turn 9, The House, and the South
	# Grandstand on the approach to Turn 9. The map is a drawing, so the ends of Yas Central, the
	# two temporary stands, the West Pavilion and The House are estimates, good to about 40 m.
	stands(LINE+1015,LINE+1135,1.0,28.0,9,Color("#e8e4da"))
	north_grandstand(Color("#e8e4da"))
	crowd_spots.append(road((bends[4].x+bends[4].y)*0.5,outside_of(bends[4])*36)+Vector3.UP*3.0)
	stands(LINE+1519,LINE+1731,1.0,30.0,6,Color("#e8e4da"))
	stands(LINE+2194,LINE+2316,1.0,24.0,6,Color("#e8e4da"))
	stands(LINE+2370,LINE+2690,1.0,30.0,5,Color("#e8e4da"))
	stands(LINE+2715,LINE+2745,1.0,30.0,5,Color("#e8e4da"))
	stands(LINE+2905,LINE+3165,1.0,36.0,5,Color("#e8e4da"))
	stands(LINE+3285,LINE+3345,1.0,30.0,6,Color("#e8e4da"))
	stands(LINE+3365,LINE+3545,1.0,36.0,5,Color("#e8e4da"))
	crowd_spots.append(road(LINE+3000,40)+Vector3.UP*3.0)
	# Spectators on the grass of Abu Dhabi Hill (Map.HILL), on the outside of Turn 3 and beside
	# the long straight where the hill comes back to it.
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var crowd_rng := RandomNumberGenerator.new()
	crowd_rng.seed = 2021
	for span: Vector2 in [Vector2(611,825),Vector2(1855,1981)]:
		var slope := dressing.hillside_crowd(LINE+span.x,LINE+span.y,-1.0,crowd_rng,on_hill_ground,46.0)
		if slope.is_empty(): continue
		crowd_ground.append(slope)
		for patch: Rect2 in slope[1]: taken_ground.append(patch)
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	# Sparse Yas Island blocks filling gaps between mapped buildings, plus the Al Raha Beach and
	# Abu Dhabi skyline across the water.
	var island := Town.new(self,2009)
	island.wall_colours = [Color("#ecebe6"),Color("#e4d8bf"),Color("#d9c9a6"),Color("#c4c6c4")]
	island.pitched_share = 0.0
	island.empty_share = 0.92
	island.floors = Vector2i(1,4)
	island.tall_share = 0.04
	island.tall_floors = Vector2i(6,12)
	island.build()
	island.skyline(150.0,250.0,1500.0,4000.0,32,20.0,90.0)
	# Palms along the roads, round the hotels and by the marina.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2009
	tree_mix = {"palm":0.92,"broadleaf":0.08}
	build_forest(rng,340)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var glow_blue := night_material(YAS_BLUE,Color("#38b6ff"))
	var glow_warm := night_material(Color("#f4ead4"),Color("#ffd990"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var no_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The circuit's tower outside Turn 1, which the official spectator map calls Shams Tower and
	# OpenStreetMap the Control Tower (way 1473728616), on its circular footprint.
	var shams_base := forest_floor(plan_point(Vector2(-2.0,-353.0)))
	var cyl := CylinderMesh.new()
	cyl.radial_segments = 16
	cyl.height = 1.0
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	var tiers := [
		[14.0,10.0,15.5,Color("#e9e6de")],
		[24.0,10.0,14.2,Color("#6288a3")],
		[34.0,10.0,12.5,Color("#eceae2")],
		[44.0,10.0,10.8,Color("#557d99")],
		[53.0,8.0,9.4,Color("#f0eee7")]
	]
	for t: Array in tiers:
		var ty: float = t[0]
		var th: float = t[1]
		var tr: float = t[2]
		var tc: Color = t[3]
		var xform := Transform3D(Basis.from_scale(Vector3(tr,th,tr)),shams_base+Vector3.UP*(ty+th*0.5))
		scenery.add(cyl,xform,paint,shade,tc)
	# Glowing twilight/night Yas Blue crown rings on Shams Tower.
	for ring_y: float in [29.0,49.0,57.5]:
		var rr := 14.8 if ring_y<35.0 else (11.2 if ring_y<52.0 else 9.8)
		scenery.add(cyl,Transform3D(Basis.from_scale(Vector3(rr,0.75,rr)),shams_base+Vector3.UP*ring_y),glow_blue,no_shade)
	# Overhead illuminated twilight/night sponsor bridges across the long back straight,
	# Turn 8-9 approach, and start/finish approach.
	var bridges := [
		[bends[4].y+420.0,Color("#1f2e3b"),glow_blue],
		[bends[7].y+180.0,Color("#eceae2"),glow_blue],
		[bends[15].y+45.0,Color("#1f2e3b"),glow_warm]
	]
	for site: Array in bridges:
		var bs: float = site[0]
		var span_c: Color = site[1]
		var strip_mat: Material = site[2]
		pavement_profile.spans.append(Vector2(bs,1.3))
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
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#d8d5cc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.55,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),strip_mat,no_shade)

# The mapped buildings, less those standing where the circuit builds stands (SEATED_FOOTPRINTS).
func unseated_footprints() -> Array:
	var kept := []
	for item: Array in Map.FOOTPRINTS:
		var outline: Array = item[3]
		if Vector2(outline[0],outline[1]) not in SEATED_FOOTPRINTS: kept.append(item)
	return kept

# trackside.gd puts standing spectators at braking corners, on the inside where the outside has no
# room. The official map has none at the barriers: everyone sits in a stand, on Abu Dhabi Hill or
# in hospitality, and the ground inside Turns 2 and 9, where they went, has no public access.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

# The North Grandstand round the outside of the Turn 5 hairpin, 27 m high on OpenStreetMap: twelve
# rows of seats every 30 m, each under a high roof held from a back wall of hospitality boxes.
const NORTH_ROWS := 12
const NORTH_LANE := 30.0
const NORTH_HEIGHT := 27.0
func north_grandstand(accent: Color) -> void:
	var side := outside_of(bends[4])
	var paint := material(Color.WHITE)
	var glass := night_material(Color("#46525c"),Color("#ffd990"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var depth := NORTH_ROWS*1.45
	var s := bends[4].x-100.0
	while s<=bends[4].y+20.0:
		var spot := road(s,side*(NORTH_LANE+6.0))
		var before := taken_ground.size()
		if not (in_building(flat(spot),6.0) or in_water(flat(spot)) or in_pits(spot,12.0)):
			grandstand(s,side*NORTH_LANE,27.5,NORTH_ROWS,accent)
		if taken_ground.size()>before:
			var outward := across(s)*side
			var basis := Basis(outward,Vector3.UP,outward.cross(Vector3.UP))
			var front := road(s,side*NORTH_LANE)
			scenery.add_box(Vector3(4.0,NORTH_HEIGHT,27.5),Transform3D(basis,front+outward*(depth+2.0)+Vector3.UP*NORTH_HEIGHT*0.5),
				paint,shade,true,Color("#d9d5cc"))
			scenery.add_box(Vector3(0.12,10.0,27.0),Transform3D(basis,front+outward*(depth-0.06)+Vector3.UP*18.0),glass,shade)
			scenery.add_box(Vector3(depth+7.0,1.0,27.5),Transform3D(basis,front+outward*(depth*0.5+1.5)+Vector3.UP*(NORTH_HEIGHT-0.5)),
				paint,shade,false,Color("#eceae2"))
		s += 30.0

# Covered grandstands every 30 m from station from to station to, on a side (-1 left, 1 right),
# lane metres from the centreline, where the road, the pits, the buildings and the water leave
# room.
func stands(from: float, to: float, side: float, lane: float, rows: int, accent: Color) -> void:
	var s := from
	while s<=to:
		var spot := road(s,side*(lane+6.0))
		if not (in_building(flat(spot),6.0) or in_water(flat(spot)) or shore_distance(flat(spot))<15.0 or in_pits(spot,12.0)):
			grandstand(s,side*lane,27.5,rows,accent,true)
		s += 30.0

# The sea and the marina, a little below the road, in squares cut to the mapped water's edge so
# their small waves have vertices to move.
func build_water() -> void:
	var level := water_level()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ground := Rect2(Vector2(ground_centre.x,ground_centre.z)-Vector2(ground_size.x,ground_size.z)*0.5,Vector2(ground_size.x,ground_size.z))
	const CELL := 16.0
	for ring in water_rings:
		var box := Rect2(ring[0],Vector2.ZERO)
		for point in ring: box = box.expand(point)
		box = box.intersection(ground.grow(WATER_REACH))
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
	water.name = "Marina"
	water.mesh = surface.commit()
	water.material_override = water_material(Color("#2f7288"))
	add_child(water)

# The marina's pontoons, a deck PONTOON_DECK metres above the water.
const PONTOON_DECK := 0.6
func build_pontoons() -> void:
	var top := water_level()+PONTOON_DECK
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := SurfaceTool.new()
	sides.begin(Mesh.PRIMITIVE_TRIANGLES)
	for flat_points: Array in Map.PONTOONS:
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		if Geometry2D.is_polygon_clockwise(outline): outline.reverse()
		var triangles := Geometry2D.triangulate_polygon(outline)
		for t in range(0,triangles.size(),3):
			var p: Array[Vector2] = [outline[triangles[t]],outline[triangles[t+1]],outline[triangles[t+2]]]
			if (p[1]-p[0]).cross(p[2]-p[0])<0.0: p = [p[0],p[2],p[1]]
			for point in p:
				surface.set_normal(Vector3.UP)
				surface.add_vertex(Vector3(point.x,top,point.y))
		for k in range(outline.size()):
			var a := outline[k]
			var b := outline[(k+1)%outline.size()]
			add_quad(sides,Vector3(a.x,top,a.y),Vector3(b.x,top,b.y),Vector3(a.x,top-1.2,a.y),Vector3(b.x,top-1.2,b.y))
	var deck := MeshInstance3D.new()
	deck.name = "Pontoons"
	deck.mesh = surface.commit()
	deck.material_override = material(Color("#b5a68c"))
	add_child(deck)
	sides.generate_normals()
	var edge := MeshInstance3D.new()
	edge.name = "PontoonSides"
	edge.mesh = sides.commit()
	var side_material := StandardMaterial3D.new()
	side_material.albedo_color = Color("#8f8574")
	side_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	edge.material_override = side_material
	add_child(edge)

# Motor yachts moored at the pontoons in Yas Marina: a white hull, a tiered cabin, a dark band of
# windows, a flying bridge, and warm twilight/night deck & mast lights on the superyachts.
func build_yachts() -> void:
	var hull_mesh := yacht_hull()
	var white := material(Color.WHITE)
	var mast_light := night_material(Color("#fff2d6"),Color("#ffd78a"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var no_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var level := water_level()+0.3
	for berth: Vector4 in Map.YACHTS:
		# Skip yachts in far outer canals invisible from the circuit to keep batch cells lean.
		if berth.x>950.0 or berth.x<-100.0 or berth.y>400.0: continue
		var at := Vector3(berth.x,level,berth.y)*Vector3(plan_scale,1,plan_scale)
		var size := berth.w
		var turn := Basis(Vector3.UP,PI*0.5-berth.z)
		scenery.add(hull_mesh,Transform3D(turn.scaled(Vector3.ONE*size),at),white,shade)
		scenery.add_box(Vector3(3.0,1.6,5.4)*size,Transform3D(turn,at+Vector3.UP*1.4*size+turn*Vector3(0,0,0.6)*size),white,shade,false,Color("#f2f2ee"))
		scenery.add_box(Vector3(3.1,0.55,4.6)*size,Transform3D(turn,at+Vector3.UP*1.5*size+turn*Vector3(0,0,0.4)*size),white,no_shade,false,Color("#2c3a44"))
		scenery.add_box(Vector3(2.4,0.9,3.0)*size,Transform3D(turn,at+Vector3.UP*2.6*size+turn*Vector3(0,0,1.0)*size),white,shade,false,Color("#e9e9e4"))
		if size>=1.25:
			scenery.add_box(Vector3(0.22,1.6,0.22)*size,Transform3D(turn,at+Vector3.UP*3.8*size+turn*Vector3(0,0,0.8)*size),mast_light,no_shade)

var gridshell_material: ShaderMaterial

func set_night(value: bool) -> void:
	super.set_night(value)
	if gridshell_material!=null: gridshell_material.set_shader_parameter("night",value)

func set_wet(value: bool) -> void:
	super.set_wet(value)
	if gridshell_material!=null: gridshell_material.set_shader_parameter("wet",value)

# The W Hotel: its two towers (Map.FOOTPRINTS, in W_HOTEL colour), the bridge between them over the
# track at Turn 14, and the gridshell of steel and glass over each tower, which lights up in colours at
# night (gridshell.gdshader).
const SHELL_OVERHANG := 14.0
const SHELL_RIM := 26.0
func build_w_hotel() -> void:
	gridshell_material = ShaderMaterial.new()
	gridshell_material.shader = GRIDSHELL_SHADER
	gridshell_material.set_shader_parameter("night",night)
	gridshell_material.set_shader_parameter("wet",wet)
	for item: Array in Map.FOOTPRINTS:
		if item[2]!=W_HOTEL or item[0]<30.0: continue
		var flat_points: Array = item[3]
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		build_gridshell(outline,item[0]+9.0)
	# The bridge: a block of white glass from its underside to its top, over the road.
	var bridge := PackedVector2Array()
	for k in range(0,Map.W_BRIDGE.size(),2): bridge.append(Vector2(Map.W_BRIDGE[k],Map.W_BRIDGE[k+1])*plan_scale)
	var surfaces := {}
	var first := INF
	var last := -INF
	for i in range(centres.size()-1):
		if Geometry2D.is_point_in_polygon(flat(centres[i]),bridge):
			first = minf(first,i*STEP)
			last = maxf(last,i*STEP)
	if first<=last:
		pavement_profile.spans.append(Vector2((last+first)*0.5,(last-first+STEP)*0.5))
		for i in range(int(first),int(last)+1,4):
			illumination.signs.append(Vector3(i,-8,0.76))
			illumination.signs.append(Vector3(i,8,0.54))
	add_building(surfaces,bridge,Map.W_BRIDGE_TOP,Map.W_BRIDGE_UNDERSIDE,FACADES[W_HOTEL].lightened(0.3),9001)
	for key: Vector2i in surfaces:
		var mesh := MeshInstance3D.new()
		mesh.name = "WHotelBridge"
		mesh.mesh = surfaces[key].commit()
		mesh.material_override = facade_material
		add_child(mesh)
	# Its outline lies over the road: keep it out of the ground other pieces avoid.
	building_outlines.pop_back()
	building_rects.pop_back()

# A gridshell over a tower's outline: from a rim SHELL_OVERHANG metres out from its walls and
# SHELL_RIM metres up, it rises in rings drawn in toward the tower's middle to a gently rounded
# top at the given height.
func build_gridshell(outline: PackedVector2Array, top: float) -> void:
	var grown := Geometry2D.offset_polygon(outline,SHELL_OVERHANG,Geometry2D.JOIN_ROUND)
	if grown.is_empty(): return
	var rim: PackedVector2Array = grown[0]
	var centre := Vector2.ZERO
	for point in rim: centre += point
	centre /= rim.size()
	# The towers stand at the water's edge: the shell is measured from the level land.
	var foot := centres[0].y-GROUND_BELOW
	var middle := Vector3(centre.x,foot+(SHELL_RIM+top)*0.5,centre.y)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 10
	var rings: Array[PackedVector3Array] = []
	for r in range(RINGS+1):
		var f := 1.0-float(r)/RINGS
		# A superellipse: steep at the rim and broad and flat on top.
		var height := SHELL_RIM+(top-SHELL_RIM)*pow(1.0-pow(f,3.0),1.0/3.0)
		var ring := PackedVector3Array()
		for point in rim:
			var at := centre+(point-centre)*f
			ring.append(Vector3(at.x,foot+height,at.y)-middle)
		rings.append(ring)
	for r in range(RINGS):
		for k in range(rim.size()):
			var j := (k+1)%rim.size()
			add_quad(surface,rings[r][k],rings[r][j],rings[r+1][k],rings[r+1][j])
	surface.generate_normals()
	var shell := MeshInstance3D.new()
	shell.name = "Gridshell"
	shell.mesh = surface.commit()
	shell.material_override = gridshell_material
	shell.position = middle
	add_child(shell)

# Ferrari World: a red roof over its mapped outline, low at the tips of its three arms and rising
# toward the glass funnel at its middle, with the funnel standing out of it.
const FERRARI_EDGE := 3.0
const FERRARI_ROOF_TOP := 45.0
func build_ferrari_world() -> void:
	var outline := PackedVector2Array()
	for k in range(0,Map.FERRARI_WORLD.size(),2): outline.append(Vector2(Map.FERRARI_WORLD[k],Map.FERRARI_WORLD[k+1])*plan_scale)
	if Geometry2D.is_polygon_clockwise(outline): outline.reverse()
	var apex := FERRARI_FUNNEL*plan_scale
	var foot := water_level()+WATER_BELOW-GROUND_BELOW
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 12
	var rings: Array[PackedVector3Array] = []
	for r in range(RINGS+1):
		var f := 1.0-float(r)/RINGS
		var height := FERRARI_EDGE+(FERRARI_ROOF_TOP-FERRARI_EDGE)*(1.0-pow(f,1.5))
		var ring := PackedVector3Array()
		for point in outline:
			var at := apex+(point-apex)*f
			ring.append(Vector3(at.x,foot+height,at.y))
		rings.append(ring)
	for k in range(outline.size()):
		var j := (k+1)%outline.size()
		# The low wall round the edge, then the roof in rings up to the funnel.
		add_quad(surface,rings[0][k]+Vector3.DOWN*(FERRARI_EDGE+0.6),rings[0][j]+Vector3.DOWN*(FERRARI_EDGE+0.6),rings[0][k],rings[0][j])
		for r in range(RINGS):
			add_quad(surface,rings[r][k],rings[r][j],rings[r+1][k],rings[r+1][j])
	surface.generate_normals()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("#c41e24")
	red.roughness = 0.55
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	var roof := MeshInstance3D.new()
	roof.name = "FerrariWorld"
	roof.mesh = surface.commit()
	roof.material_override = red
	add_child(roof)
	var funnel := MeshInstance3D.new()
	funnel.name = "FerrariWorldFunnel"
	var cone := CylinderMesh.new()
	cone.top_radius = 34.0
	cone.bottom_radius = 10.0
	cone.height = 22.0
	cone.radial_segments = 24
	cone.cap_top = false
	funnel.mesh = cone
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#9fb4bf")
	glass.metallic = 0.4
	glass.roughness = 0.2
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	funnel.material_override = glass
	funnel.position = Vector3(apex.x,foot+FERRARI_ROOF_TOP+4.0,apex.y)
	add_child(funnel)
	building_outlines.append(outline)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	building_rects.append(bounds)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Arabian Gulf to the north and east, the towers of Al Raha Beach across the water to the
	# south, and the city of Abu Dhabi far off to the south-west.
	return [[300,150,"sea",0,0],[150,205,"city",1.2,0.55],[205,250,"city",1.6,0.35],[250,300,"city",0.5,0.3]]
