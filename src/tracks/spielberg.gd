extends "res://src/tracks/mapped_city.gd"

# Red Bull Ring, Spielberg: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/at-1969.geojson
# The trace runs clockwise. Its first point is moved 21 m up the straight onto the start line, which
# lies 126 m beyond the timing line, located from Formula 1 timing position data.
const LAP_METRES := 4326.0
const POINTS := [
	Vector2(0,0), Vector2(0,-68.03), Vector2(-1.36,-289.44), Vector2(1.34,-303.96),
	Vector2(12.46,-311.16), Vector2(47.66,-318.92), Vector2(129.44,-351.35), Vector2(222.04,-385.51),
	Vector2(302.39,-410.35), Vector2(380.75,-431.65), Vector2(538.21,-458.74), Vector2(580.32,-466.55),
	Vector2(631.61,-482.07), Vector2(694,-510.35), Vector2(782.33,-561.35), Vector2(863.8,-608.62),
	Vector2(873.43,-610.21), Vector2(882.45,-607.34), Vector2(885,-598.77), Vector2(883.53,-581.12),
	Vector2(875.66,-526.79), Vector2(863.71,-473.55), Vector2(848.71,-419.25), Vector2(829.89,-368.77),
	Vector2(804.27,-311.27), Vector2(720.05,-137.13), Vector2(686.72,-56.28), Vector2(631.01,122.7),
	Vector2(622.05,136.1), Vector2(609.54,142.47), Vector2(597.45,142.93), Vector2(585.97,138.94),
	Vector2(576.16,131.26), Vector2(555.07,106.28), Vector2(541.68,87.41), Vector2(525.35,54.86),
	Vector2(517.34,21.79), Vector2(515.04,-16.32), Vector2(519.01,-55.98), Vector2(532.14,-94.99),
	Vector2(597.92,-242.62), Vector2(600.85,-264.03), Vector2(599.31,-282.49), Vector2(593,-299.88),
	Vector2(582.8,-316.49), Vector2(568.74,-328.98), Vector2(552.17,-338.07), Vector2(536.16,-343.18),
	Vector2(517.75,-345.33), Vector2(503.38,-344.07), Vector2(352.84,-304.04), Vector2(335.75,-295.14),
	Vector2(317.91,-278.63), Vector2(306.66,-257.08), Vector2(302.85,-234.5), Vector2(306.34,-208.65),
	Vector2(314.14,-191.26), Vector2(328.52,-171.74), Vector2(342.59,-153.23), Vector2(353.82,-134.46),
	Vector2(361.28,-113.58), Vector2(368.02,-89.59), Vector2(370.96,-57.79), Vector2(369.49,-25.84),
	Vector2(310.98,214.83), Vector2(266.6,400.1), Vector2(261.02,419.4), Vector2(249.31,436.61),
	Vector2(233.56,449.14), Vector2(214.55,457.46), Vector2(191.29,461.44), Vector2(54.6,465.37),
	Vector2(42.41,464.48), Vector2(34.4,460), Vector2(28.88,453.93), Vector2(21.17,436.17),
	Vector2(14.72,413.68), Vector2(8.7,385.2), Vector2(4.12,353.51), Vector2(1.9,316.82)
]
# Lap distance and altitude in metres, from the start line: Austria's 10 m digital terrain model
# (DGM, offene Daten Österreichs, CC BY 4.0) read through the Mapzen terrain tiles, sampled every
# 20 m along the mapped trace, smoothed over about 60 m and kept every 40 m. The road climbs about
# 64 m from the line to the top of Turn 3.
# https://github.com/tilezen/joerd/blob/master/docs/data-sources.md
const PROFILE := [
	Vector2(0,677.2), Vector2(40,678.1), Vector2(80,678.6), Vector2(121,679.9), Vector2(161,681.7), Vector2(201,682.8),
	Vector2(241,686.0), Vector2(282,690.5), Vector2(322,693.4), Vector2(362,695.2), Vector2(402,696.2), Vector2(442,696.5),
	Vector2(483,696.3), Vector2(523,695.9), Vector2(563,695.7), Vector2(603,696.0), Vector2(644,696.6), Vector2(684,697.6),
	Vector2(724,698.6), Vector2(764,699.6), Vector2(804,700.5), Vector2(845,701.7), Vector2(885,703.2), Vector2(925,705.3),
	Vector2(965,708.0), Vector2(1006,711.1), Vector2(1046,714.8), Vector2(1086,719.1), Vector2(1126,723.8), Vector2(1166,728.6),
	Vector2(1207,733.4), Vector2(1247,738.1), Vector2(1287,740.5), Vector2(1327,740.9), Vector2(1368,740.5), Vector2(1408,739.5),
	Vector2(1448,737.8), Vector2(1488,735.8), Vector2(1528,734.0), Vector2(1569,732.3), Vector2(1609,731.1), Vector2(1649,730.2),
	Vector2(1689,729.3), Vector2(1730,728.2), Vector2(1770,726.9), Vector2(1810,725.6), Vector2(1850,724.2), Vector2(1890,722.4),
	Vector2(1931,720.5), Vector2(1971,718.6), Vector2(2011,716.4), Vector2(2051,714.1), Vector2(2091,711.9), Vector2(2132,709.6),
	Vector2(2172,707.7), Vector2(2212,706.6), Vector2(2252,706.2), Vector2(2293,706.5), Vector2(2333,707.1), Vector2(2373,707.7),
	Vector2(2413,708.4), Vector2(2453,708.9), Vector2(2494,709.5), Vector2(2534,709.5), Vector2(2574,708.6), Vector2(2614,706.9),
	Vector2(2655,704.3), Vector2(2695,701.0), Vector2(2735,697.5), Vector2(2775,694.4), Vector2(2815,692.0), Vector2(2856,690.5),
	Vector2(2896,689.9), Vector2(2936,690.0), Vector2(2976,690.7), Vector2(3017,691.5), Vector2(3057,692.2), Vector2(3097,692.5),
	Vector2(3137,692.7), Vector2(3177,693.3), Vector2(3218,694.5), Vector2(3258,696.3), Vector2(3298,698.1), Vector2(3338,699.3),
	Vector2(3379,700.3), Vector2(3419,700.8), Vector2(3459,701.0), Vector2(3499,700.8), Vector2(3539,700.2), Vector2(3580,699.4),
	Vector2(3620,698.3), Vector2(3660,696.4), Vector2(3700,694.3), Vector2(3741,691.9), Vector2(3781,689.1), Vector2(3821,686.1),
	Vector2(3861,683.5), Vector2(3901,681.8), Vector2(3942,680.8), Vector2(3982,680.2), Vector2(4022,679.7), Vector2(4062,679.1),
	Vector2(4103,678.6), Vector2(4143,678.1), Vector2(4183,677.7), Vector2(4223,677.6), Vector2(4263,677.5), Vector2(4304,677.3),
	Vector2(4326,677.2)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data: Turn 2 is the kink on the climb and Turn 5 the
# fast right on the way down from Turn 4.
const BENDS := [
	[2,4,"TURN 1"], [10,14,"TURN 2"], [15,19,"TURN 3"], [27,32,"TURN 4"],
	[34,39,"TURN 5"], [40,49,"TURN 6"], [50,57,"TURN 7"], [58,63,"TURN 8"],
	[65,70,"TURN 9"], [71,75,"TURN 10"]
]
const BRAKING := [0, 2, 3, 5, 6, 8, 9]

const Map := preload("res://src/tracks/spielberg_map.gd")
# Wall colours of the mapped buildings: Styrian cream plaster, concrete/silver pit complex,
# dark slate/glass hospitality & grandstands, Red Bull / Austrian crimson stands, and timber barns.
const FACADES := [Color("#ece6d8"),Color("#aab1b7"),Color("#3e4b58"),Color("#b03a32"),Color("#745339")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.966,0.257)
	land_tint = Color("#3a543c")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 25.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends just past Turn 3 (Remus) at the top of the hill;
	# Sector 2 ends exiting Turns 7/8 before the fast final right-handers (Turns 9–10).
	sector_splits = Vector2(bends[2].y+85.0-LINE,bends[7].y+40.0-LINE)/length_m
	pit_from = -260.0
	pit_to = 180.0
	pit_box_from = -110.0
	# The profile's mean height, about 705 m, thins the air.
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber on the key Red Bull Ring bends. Localized banking only
	# subdivides these corners so straight-line geometry stays lean.
	apply_banking([
		[bends[0].x,bends[0].y,3.0],
		[bends[2].x,bends[2].y,3.0],
		[bends[3].x,bends[3].y,3.0],
		[bends[5].x,bends[5].y,3.5],
		[bends[6].x,bends[6].y,3.5],
		[bends[8].x,bends[8].y,3.0],
		[bends[9].x,bends[9].y,3.0]
	],45.0)
	# The sprint ends over the top of the hill, after Turn 3.
	sprint_finish = bends[2].y+50

func _init() -> void:
	# The circuit climbs a Styrian hillside: rolling alpine meadow that rises with the road to
	# Turn 3 and on into the real EU-DEM wooded foothills around Spielberg and Schönberg.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 50.0
	upland_rise = 0.0
	upland_reach = Vector2(55.0,240.0)
	upland_grade = 0.32
	upland_seed = 1969
	# Styrian alpine meadow and Austrian red-and-white kerbs.
	grass_color = Color("#607743")
	verge_color = Color("#72884e")
	curb_light = Color("#f0eee8")
	curb_dark = Color("#c82c26")

func has_outside_runoff(s: float) -> bool:
	for i in [0, 2, 3, 5, 6, 8, 9]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# FIA Austrian GP layout, June 2024. The final two right-handers have
# 2.5 m of gravel directly behind the left exit kerb, then painted apron.
const EXIT_GRAVEL := 2.5
const APRON_RED := Color("#c4302b")
const APRON_WHITE := Color("#e8e6df")
const APRON_BLUE := Color("#234278")

func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0,2,8,9]:
		var bend: Vector2 = bends[i]
		if at>=bend.x-12 and at<(bend.x+bend.y)*0.5: return true
	return false

func apron_color(s: float) -> Color:
	return APRON_WHITE if posmod(floori(s/9.0),3)==1 else APRON_RED

func runoff_color_at(s: float) -> Color:
	if not runoff_paved_at(s): return GRAVEL
	if s>=bends[2].x-12 and s<bends[2].y:
		return APRON_BLUE
	return apron_color(s)

# Only the last two corners have split runoff. Keep the two surfaces in
# the existing road batches, with no extra collision meshes.
func ribbon(s: float, end: float, left: float, right: float, height: float, color: Color, pavement := Pavement.NONE) -> void:
	if color==GRAVEL and left<0 and s>=bends[8].x:
		var inner := -half_width-CarModel.CURB_WIDTH
		var edge := inner-EXIT_GRAVEL
		super.ribbon(s,end,edge,inner,height,GRAVEL)
		super.ribbon(s,end,left,edge,height,apron_color(s))
		super.ribbon(s,end,-half_width-0.12,-half_width,0.026,Color("#71bada"))
		return
	super.ribbon(s,end,left,right,height,color,pavement)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# The open slopes in front of the Nord and T8 stands, in plan metres.
const SIGHT_LINES := [Rect2(525,145,140,140),Rect2(365,-65,80,105)]
# No tree on a mapped building, a stand or the general admission bank, nor in front of those seats.
func tree_allowed(location: Vector3) -> bool:
	for slope: Rect2 in SIGHT_LINES:
		if slope.has_point(flat(location)/plan_scale): return false
	return not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,flat(location))

# The woods: spielberg_forest.gd's squares of OpenStreetMap forest, scrub and tree rows, one letter
# each, read once. They keep the meadows inside the lap and the bank between Turns 3 and 4 open.
const Forest := preload("res://src/tracks/spielberg_forest.gd")
var forest := PackedStringArray()
# The map's width in squares: its longest row, as open ground at a row's end is left out.
var forest_width := 0
func forest_at(at: Vector2) -> String:
	if forest.is_empty(): read_forest()
	var cell := ((at-Forest.ORIGIN)/Forest.CELL).floor()
	if cell.x<0 or cell.y<0 or cell.y>=forest.size() or cell.x>=forest[int(cell.y)].length(): return "."
	return forest[int(cell.y)][int(cell.x)]

func read_forest() -> void:
	for row: String in Forest.ROWS:
		var line := ""
		var count := 0
		for c in row:
			if c>="0" and c<="9":
				count = count*10+int(c)
				continue
			line += c.repeat(count)
			count = 0
		forest.append(line)
		forest_width = maxi(forest_width,line.length())

# How likely a tree and a bush are at a ground point (woodland.gd): dense spruce in the mapped
# woods, bushes and a few trees in the scrub, and a lone tree now and then in the meadows.
func mapped_tree_chance(at: Vector2) -> Vector2:
	match forest_at(at):
		"f": return Vector2(0.6,0.1)
		"t": return Vector2(0.55,0.2)
		"s": return Vector2(0.1,0.45)
	return Vector2(0.004,0.008)

# trackside.gd puts fans at the braking corners. The official 2026 map has none at the barriers
# outside the stands and the bank between Turns 3 and 4: gravel, woods and meadow lie there.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

func build_scenery() -> void:
	build_start_bridge("S P I E L B E R G")
	build_corner_boards(BENDS,BRAKING)
	# Categories 2 and 3 are spectator seating, not a block of windowed facades.
	build_buildings(Map.FOOTPRINTS.filter(func(item): return item[2] not in [2,3]),FACADES)
	preload("res://src/tracks/spielberg_stands.gd").build(self,Map.FOOTPRINTS)
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight.
	build_pit_garages(Color("#c23a2e"))
	# A large screen beyond the outside of Turn 1 marks the end of the main straight.
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	build_landmarks()
	build_dressing()
	# Dense Styrian spruce woods with alpine beech and larch, where mapped_tree_chance() has them;
	# the count no longer sets the cover.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1969
	tree_mix = {"conifer":0.72,"broadleaf":0.23,"poplar":0.05}
	build_forest(rng,565)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 1. Red Bull bronze/metallic bull sculpture on a stepped stone plinth perched on the
	#    infield hillside behind the Mitte stand, where OpenStreetMap has it.
	var bull_pos := Vector3(424.1,0.0,-180.1)*plan_scale
	if clear_of_road(bull_pos,38.0) and not in_building(flat(bull_pos),8.0):
		var bf := forest_floor(bull_pos)
		var bb := Basis(Vector3.UP,-0.55)
		# The circuit gives 17.2 m to the crown. Reuse the static box batch
		# for a steel arc behind the bull, with both feet buried.
		var previous := bf+bb*Vector3(-13.5,-1.5,-2.0)
		for k in range(1,19):
			var angle := PI*k/18.0
			var point := bf+bb*Vector3(-13.5*cos(angle),18.3*sin(angle)-1.5,-2.0)
			var segment := point-previous
			var axis := segment.normalized()
			var frame := Basis(axis,bb.z.cross(axis),bb.z)
			scenery.add_box(Vector3(segment.length()+0.18,0.8,1.1),Transform3D(frame,(previous+point)*0.5),paint,flat,false,Color("#8e9499"))
			previous = point
		# Three-tier stepped alpine stone plinth.
		scenery.add_box(Vector3(16.0,1.2,11.0),Transform3D(bb,bf+Vector3.UP*0.6),paint,shade,true,Color("#a6a298"))
		scenery.add_box(Vector3(13.2,1.1,8.6),Transform3D(bb,bf+Vector3.UP*1.75),paint,shade,false,Color("#bab6ac"))
		scenery.add_box(Vector3(10.6,0.9,6.4),Transform3D(bb,bf+Vector3.UP*2.75),paint,shade,false,Color("#ccc8be"))
		# Charging bronze bull silhouette facing the Turn 6–7 complex.
		var bronze := Color("#57301f")
		var highlight := Color("#763f26")
		var by := bf+Vector3.UP*3.2
		# Hindquarters and muscular main torso.
		scenery.add_box(Vector3(4.8,3.0,2.7),Transform3D(bb*Basis(Vector3.BACK,0.08),by+bb*Vector3(-1.4,4.2,0.0)),paint,shade,false,bronze)
		# Massive charging chest and shoulder hump.
		scenery.add_box(Vector3(4.2,4.1,3.3),Transform3D(bb*Basis(Vector3.BACK,-0.16),by+bb*Vector3(1.8,4.9,0.0)),paint,shade,false,highlight)
		# Lowered neck and charging head.
		scenery.add_box(Vector3(2.4,2.4,2.2),Transform3D(bb*Basis(Vector3.BACK,-0.38),by+bb*Vector3(4.1,4.6,0.0)),paint,shade,false,bronze)
		scenery.add_box(Vector3(2.0,1.6,1.6),Transform3D(bb*Basis(Vector3.BACK,-0.55),by+bb*Vector3(5.3,3.8,0.0)),paint,shade,false,highlight)
		# Swept metallic horns.
		for side: float in [-1.0,1.0]:
			scenery.add_box(Vector3(2.4,0.34,0.34),Transform3D(bb*Basis(Vector3.UP,side*0.42)*Basis(Vector3.BACK,0.32),by+bb*Vector3(5.8,4.9,side*1.35)),paint,shade,false,Color("#d4a45a"))
		# Four powerful charging legs (front bent forward, rear braced).
		for side: float in [-1.0,1.0]:
			scenery.add_box(Vector3(0.9,3.6,0.9),Transform3D(bb*Basis(Vector3.BACK,0.22),by+bb*Vector3(2.5,1.8,side*1.15)),paint,shade,false,bronze)
			scenery.add_box(Vector3(0.95,3.5,0.95),Transform3D(bb*Basis(Vector3.BACK,-0.25),by+bb*Vector3(-2.6,1.75,side*1.0)),paint,shade,false,bronze)
		# Arched raised tail.
		scenery.add_box(Vector3(2.6,0.32,0.32),Transform3D(bb*Basis(Vector3.BACK,0.58),by+bb*Vector3(-4.5,5.3,0.0)),paint,flat,false,highlight)
	# 2. Sweeping Voestalpine Wing architectural silver/glass cantilevered roof pavilion beside the
	#    paddock at the Turn 1 end of the pit complex.
	var ws := LINE+85.0
	var wf := forest_floor(road(ws,38.0))+Vector3.UP*6.0
	if clear_of_road(wf,32.0):
		var wb := Basis(Vector3.UP,atan2(-direction(ws).x,-direction(ws).z))
		var silver := Color("#d4d8dc")
		var steel := Color("#8d959e")
		var glass := Color("#334556")
		# Glass exhibition atrium base.
		scenery.add_box(Vector3(16.0,6.2,34.0),Transform3D(wb,wf+Vector3.UP*3.1),paint,shade,true,glass)
		# Sweeping double-cantilevered metallic wing roof deck (tilted upward toward the track).
		scenery.add_box(Vector3(24.0,1.1,44.0),Transform3D(wb*Basis(Vector3.FORWARD,-0.12),wf+Vector3.UP*7.8+wb*Vector3(-2.0,0.0,0.0)),paint,shade,false,silver)
		scenery.add_box(Vector3(18.0,0.75,48.0),Transform3D(wb*Basis(Vector3.FORWARD,-0.18),wf+Vector3.UP*9.1+wb*Vector3(-5.0,0.0,0.0)),paint,shade,false,Color("#e4e8ec"))
		# Sculpted angled steel support struts along the cantilevered overhang.
		for k in range(-2,3):
			scenery.add_box(Vector3(0.7,8.4,1.2),Transform3D(wb*Basis(Vector3.FORWARD,-0.28),wf+Vector3.UP*4.0+wb*Vector3(-7.5,0.0,k*8.5)),paint,shade,false,steel)
		# Red Bull crimson fascia accent along the leading wing edge.
		scenery.add_box(Vector3(0.4,0.45,47.0),Transform3D(wb,wf+Vector3.UP*9.9+wb*Vector3(-13.8,0.0,0.0)),paint,flat,false,APRON_RED)
	# 3. Race Control / Timing Tower beside the pit exit approaching Turn 1.
	var ts := LINE+175.0
	var tf := forest_floor(road(ts,27.0))
	if clear_of_road(tf,20.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(6.8,14.0,6.8),Transform3D(tb,tf+Vector3.UP*7.0),paint,shade,true,Color("#e4e2da"))
		scenery.add_box(Vector3(9.2,3.2,9.2),Transform3D(tb,tf+Vector3.UP*15.0),paint,shade,false,Color("#354554"))
		scenery.add_box(Vector3(9.6,0.55,9.6),Transform3D(tb,tf+Vector3.UP*16.9),paint,shade,false,APRON_RED)
		scenery.add_box(Vector3(7.2,0.7,7.2),Transform3D(tb,tf+Vector3.UP*10.0),paint,flat,false,APRON_RED)
	# 4. Overhead Red Bull / sponsor pedestrian bridges across the uphill straight (Turn 1 -> Turn 3)
	#    and the fast run approaching Turn 9.
	for site: Array in [[bends[0].y+270.0,STAND_NAVY,APRON_RED],[bends[7].y+160.0,Color("#c9cdd2"),STAND_NAVY]]:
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
		var half_span := BARRIER+2.6
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat,false,stripe_c)

# The general admission bank outside the run from Turn 3 down to Turn 4, the circuit's only standing
# ground. The official 2026 map marks it from about 1480 to 1830 m; the seating guides have fans all
# the way from the T3 stand to the Nord stand. BANK_REACH is how far behind the barrier they stand.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_NAVY := Color("#24406e")
const BANK_REACH := 40.0
var crowd_ground: Array = []
func build_dressing() -> void:
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1973
	var from := bends[2].y+55.0
	var to := bends[3].x-10.0
	var side := outside_of(bends[2])
	var bank := dressing.hillside_crowd(from,to,side,rng,Callable(),BANK_REACH)
	if not bank.is_empty():
		crowd_ground.append(bank)
		# Keeps the service road and marshal posts (trackside.gd) off the crowd.
		for patch: Rect2 in bank[1]: taken_ground.append(patch)
		# The crowd is heard from its middle, and from near each end of the long bank.
		for share: float in [0.17,0.83]:
			crowd_spots.append(verge_floor(lerpf(from,to,share),side*35.0)+Vector3.UP*2.0)
	# The long climb to Turn 3 and the run down to Turn 4 have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])

# The hills round the circuit out to about 4 km, from the survey in spielberg_relief.gd
# (hill_track.gd build_skirt()), read once.
const Relief := preload("res://src/tracks/spielberg_relief.gd")
var survey := PackedFloat64Array()
var survey_columns := 0
var survey_rows := 0
func relief_at(at: Vector2) -> float:
	if survey.is_empty(): read_relief()
	var cell := (at/plan_scale-Relief.ORIGIN)/Relief.CELL
	if cell.x<0.0 or cell.y<0.0 or cell.x>=survey_columns-1 or cell.y>=survey_rows-1: return NAN
	var x := floori(cell.x)
	var z := floori(cell.y)
	var share := cell-Vector2(x,z)
	var k := z*survey_columns+x
	var near_row := lerpf(survey[k],survey[k+1],share.x)
	var far_row := lerpf(survey[k+survey_columns],survey[k+survey_columns+1],share.x)
	return lerpf(near_row,far_row,share.y)

# Within the mapped woods the distant land takes their outline; past them, its steep slopes.
func relief_forest(at: Vector2, slope: float) -> float:
	if forest.is_empty(): read_forest()
	var cell := ((at-Forest.ORIGIN)/Forest.CELL).floor()
	if cell.x<0 or cell.y<0 or cell.y>=Forest.ROWS.size() or cell.x>=forest_width: return super(at,slope)
	match forest_at(at):
		"f", "t": return 1.0
		"s": return 0.5
	return 0.0

func read_relief() -> void:
	for row: String in Relief.ROWS:
		var heights := row.split_floats(",")
		survey_columns = heights.size()
		survey.append_array(heights)
	survey_rows = Relief.ROWS.size()

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Summer ridges of the Seckau Alps to the north and lower forested ranges to the south.
	return [[280,80,"mountains",9.0,0.62],[80,280,"mountains",5.5,0.5]]
