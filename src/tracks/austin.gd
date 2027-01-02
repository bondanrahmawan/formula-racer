extends "res://src/tracks/mapped_city.gd"

# Circuit of the Americas, Austin: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/us-2012.geojson
# The trace runs anticlockwise. Its first point is moved 17 m up the straight onto the start line,
# which lies 323 m beyond the timing line (the race is 323 m short of 56 laps), located from
# Formula 1 timing position data.
const LAP_METRES := 5513.0
const POINTS := [
	Vector2(0,0), Vector2(0,-194.14), Vector2(-3.46,-249.67), Vector2(-9.02,-290.37),
	Vector2(-12.31,-304.48), Vector2(-14.27,-309.43), Vector2(-18.59,-313.25), Vector2(-24.2,-315.29),
	Vector2(-30.44,-314.74), Vector2(-35.26,-313.11), Vector2(-39.42,-309.06), Vector2(-97.75,-216.69),
	Vector2(-125.1,-174.47), Vector2(-134.84,-163.14), Vector2(-144.31,-154.86), Vector2(-156.15,-146.16),
	Vector2(-168.58,-139.82), Vector2(-185.23,-133.06), Vector2(-201.69,-130.15), Vector2(-217.28,-128.66),
	Vector2(-235.41,-129.46), Vector2(-250.95,-133.8), Vector2(-270.59,-140.77), Vector2(-377.22,-178.75),
	Vector2(-421.04,-194.12), Vector2(-432.84,-195.54), Vector2(-445.28,-195.09), Vector2(-455.7,-194.78),
	Vector2(-467.98,-191.64), Vector2(-478.18,-188.55), Vector2(-507.11,-178.64), Vector2(-518.76,-178.09),
	Vector2(-532.7,-177.92), Vector2(-545.51,-182.22), Vector2(-554.94,-186.39), Vector2(-576.05,-198.59),
	Vector2(-594.03,-206.88), Vector2(-606.56,-209.93), Vector2(-616.6,-210.04), Vector2(-628.4,-207.89),
	Vector2(-639.6,-201.79), Vector2(-658.54,-191.12), Vector2(-670.32,-183.95), Vector2(-684.24,-177.15),
	Vector2(-695.73,-173.9), Vector2(-707.52,-171.75), Vector2(-720.31,-171.03), Vector2(-732.68,-171.38),
	Vector2(-748.28,-174.19), Vector2(-764.62,-178.63), Vector2(-780.37,-185.01), Vector2(-795.57,-193.19),
	Vector2(-806.66,-201.93), Vector2(-814.08,-210.53), Vector2(-819.43,-217.95), Vector2(-825.36,-232.17),
	Vector2(-850.22,-333.11), Vector2(-853.05,-342.54), Vector2(-859.04,-350.06), Vector2(-866.09,-353.91),
	Vector2(-886.88,-361.44), Vector2(-914.58,-367.65), Vector2(-937.23,-370.01), Vector2(-963.96,-369.12),
	Vector2(-982.44,-369.64), Vector2(-995.82,-372.87), Vector2(-1007.34,-378.94), Vector2(-1014.68,-384.76),
	Vector2(-1022.84,-394.99), Vector2(-1028.76,-409.2), Vector2(-1030.97,-421.96), Vector2(-1029.62,-434.72),
	Vector2(-1027.93,-442.58), Vector2(-1024.93,-451.49), Vector2(-1020.85,-460.65), Vector2(-1019.37,-470.56),
	Vector2(-1021.91,-478.74), Vector2(-1026.82,-484.91), Vector2(-1162.4,-594.51), Vector2(-1172.04,-600.72),
	Vector2(-1179.17,-603.77), Vector2(-1186.08,-604.78), Vector2(-1342.79,-607.27), Vector2(-1480.26,-609.73),
	Vector2(-1534.74,-609.22), Vector2(-1562.96,-604.31), Vector2(-1568.58,-601.18), Vector2(-1572.08,-596.3),
	Vector2(-1572,-591.2), Vector2(-1571.69,-584.93), Vector2(-1569.37,-579.52), Vector2(-1565.13,-574.91),
	Vector2(-1558.14,-569.53), Vector2(-1399.05,-463.43), Vector2(-1292.1,-386.35), Vector2(-1178.21,-298.07),
	Vector2(-1047.65,-188.15), Vector2(-968.81,-117.07), Vector2(-897.41,-50.15), Vector2(-695.07,153.2),
	Vector2(-670.71,174.48), Vector2(-666.19,176.05), Vector2(-661.02,174.14), Vector2(-658.08,171.06),
	Vector2(-656.08,164.3), Vector2(-651.42,136.6), Vector2(-622.15,30.25), Vector2(-603.8,-20.77),
	Vector2(-599.58,-26.35), Vector2(-590.76,-31.16), Vector2(-582.85,-32.3), Vector2(-574.15,-29.77),
	Vector2(-569.04,-25.85), Vector2(-560.39,-17.5), Vector2(-530.72,26.49), Vector2(-529.49,32.15),
	Vector2(-529.97,38.32), Vector2(-531.24,45.11), Vector2(-534.46,52.84), Vector2(-550.7,79.56),
	Vector2(-556.87,90.38), Vector2(-560.43,102.69), Vector2(-566.61,152.01), Vector2(-566.74,158.63),
	Vector2(-564.93,165.18), Vector2(-561.82,170.69), Vector2(-542.97,199.33), Vector2(-538.37,204.39),
	Vector2(-533.76,205.89), Vector2(-527.65,206.06), Vector2(-521.62,203.46), Vector2(-517.32,197.08),
	Vector2(-469.49,74.59), Vector2(-446.85,22.36), Vector2(-437.59,12.03), Vector2(-426.63,4.02),
	Vector2(-416.64,-1.11), Vector2(-406.23,-5.72), Vector2(-385.62,-12.68), Vector2(-361.55,-18.7),
	Vector2(-350.34,-18.91), Vector2(-336.75,-15.23), Vector2(-323.64,-8.96), Vector2(-270.74,17.99),
	Vector2(-261.88,24.82), Vector2(-254.73,32.9), Vector2(-243.54,49.43), Vector2(-233.87,65.84),
	Vector2(-227.07,83.65), Vector2(-220.83,104.14), Vector2(-217.98,124.49), Vector2(-217.5,139.36),
	Vector2(-223.13,154.06), Vector2(-252.55,256.83), Vector2(-269.96,332.57), Vector2(-270.93,341.34),
	Vector2(-268.84,349.14), Vector2(-264.35,357.98), Vector2(-258.67,364.4), Vector2(-248.71,371.71),
	Vector2(-236.19,379.93), Vector2(-225.1,386.34), Vector2(-32.03,487.99), Vector2(-18.87,492.01),
	Vector2(-10.31,490.97), Vector2(-2.7,487.85), Vector2(0.38,482.44), Vector2(1.65,475.65),
	Vector2(2.2,467.96), Vector2(2.92,333.46)
]
# Lap distance and altitude in metres, from the start line: USGS 3DEP heights (the 10 m national
# dataset, which matches the 1 m lidar flown here in 2017 to within 0.1 m at six checked points),
# sampled every 20 m along the mapped trace through OpenTopoData, smoothed over about 60 m and kept
# every 40 m. The road climbs about 26 m from the line to Turn 1.
# https://www.opentopodata.org/datasets/ned/
const PROFILE := [
	Vector2(0,155.2), Vector2(40,156.4), Vector2(80,158.4), Vector2(120,161.1), Vector2(160,164.7), Vector2(200,169.1),
	Vector2(240,174.1), Vector2(280,178.8), Vector2(320,181.6), Vector2(360,180.9), Vector2(400,177.4), Vector2(439,172.8),
	Vector2(479,169.0), Vector2(519,166.1), Vector2(559,164.0), Vector2(599,162.9), Vector2(639,162.6), Vector2(679,163.2),
	Vector2(719,164.3), Vector2(759,165.0), Vector2(799,165.1), Vector2(839,164.9), Vector2(879,164.3), Vector2(919,163.6),
	Vector2(959,163.0), Vector2(999,162.8), Vector2(1039,162.9), Vector2(1079,162.6), Vector2(1119,162.3), Vector2(1159,162.3),
	Vector2(1199,162.8), Vector2(1239,163.6), Vector2(1278,164.5), Vector2(1318,165.1), Vector2(1358,165.1), Vector2(1398,164.6),
	Vector2(1438,164.5), Vector2(1478,165.5), Vector2(1518,167.5), Vector2(1558,169.6), Vector2(1598,171.7), Vector2(1638,173.7),
	Vector2(1678,175.3), Vector2(1718,176.0), Vector2(1758,175.8), Vector2(1798,174.9), Vector2(1838,173.0), Vector2(1878,170.4),
	Vector2(1918,167.8), Vector2(1958,165.7), Vector2(1998,164.2), Vector2(2038,163.3), Vector2(2077,163.0), Vector2(2117,163.2),
	Vector2(2157,164.1), Vector2(2197,165.5), Vector2(2237,166.6), Vector2(2277,166.4), Vector2(2317,164.5), Vector2(2357,162.1),
	Vector2(2397,160.2), Vector2(2437,159.1), Vector2(2477,158.7), Vector2(2517,159.0), Vector2(2557,160.0), Vector2(2597,161.2),
	Vector2(2637,162.1), Vector2(2677,162.7), Vector2(2717,163.0), Vector2(2757,162.9), Vector2(2797,162.5), Vector2(2837,161.8),
	Vector2(2877,160.9), Vector2(2916,160.3), Vector2(2956,160.0), Vector2(2996,160.0), Vector2(3036,160.1), Vector2(3076,160.3),
	Vector2(3116,160.4), Vector2(3156,160.6), Vector2(3196,160.6), Vector2(3236,160.5), Vector2(3276,160.3), Vector2(3316,160.0),
	Vector2(3356,159.4), Vector2(3396,158.8), Vector2(3436,158.3), Vector2(3476,157.8), Vector2(3516,157.5), Vector2(3556,158.0),
	Vector2(3596,158.9), Vector2(3636,159.9), Vector2(3676,160.6), Vector2(3716,160.8), Vector2(3755,160.3), Vector2(3795,159.6),
	Vector2(3835,159.0), Vector2(3875,158.6), Vector2(3915,158.6), Vector2(3955,158.8), Vector2(3995,158.9), Vector2(4035,159.1),
	Vector2(4075,159.3), Vector2(4115,159.7), Vector2(4155,160.3), Vector2(4195,160.9), Vector2(4235,161.5), Vector2(4275,162.1),
	Vector2(4315,162.6), Vector2(4355,162.6), Vector2(4395,162.2), Vector2(4435,161.2), Vector2(4475,159.8), Vector2(4515,158.1),
	Vector2(4554,156.8), Vector2(4594,156.1), Vector2(4634,155.8), Vector2(4674,156.0), Vector2(4714,155.8), Vector2(4754,154.7),
	Vector2(4794,153.0), Vector2(4834,151.8), Vector2(4874,151.2), Vector2(4914,151.3), Vector2(4954,152.0), Vector2(4994,153.2),
	Vector2(5034,154.3), Vector2(5074,154.8), Vector2(5114,154.8), Vector2(5154,154.9), Vector2(5194,154.9), Vector2(5234,154.9),
	Vector2(5274,154.9), Vector2(5314,154.9), Vector2(5354,154.9), Vector2(5393,154.9), Vector2(5433,154.8), Vector2(5473,154.9),
	Vector2(5513,155.2)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data.
const BENDS := [
	[4,10,"TURN 1"], [12,21,"TURN 2"], [24,29,"TURN 3"], [30,34,"TURN 4"],
	[35,40,"TURN 5"], [42,55,"TURN 6"], [56,62,"TURN 7"], [63,73,"TURN 8"],
	[74,77,"TURN 9"], [78,81,"TURN 10"], [84,92,"TURN 11"], [99,104,"TURN 12"],
	[107,111,"TURN 13"], [113,118,"TURN 14"], [126,131,"TURN 15"], [133,136,"TURN 16"],
	[137,142,"TURN 17"], [143,151,"TURN 18"], [154,159,"TURN 19"], [162,168,"TURN 20"]
]
const BRAKING := [0, 10, 11, 14, 19]

const Map := preload("res://src/tracks/austin_map.gd")
# Wall colours of the mapped buildings: Central Texas limestone/cream, modern silver-concrete
# pit & paddock complex, dark glass/slate hospitality & amphitheater, and COTA red metal accents.
const FACADES := [Color("#ddd4c2"),Color("#c8c9c4"),Color("#4b5968"),Color("#a83b2e")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.781,0.624)
	land_tint = Color("#7d8455")
	city_tint = Color("#8a8f96")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 28.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting the Esses after Turn 6,
	# Sector 2 ends exiting Turn 12 at the end of the 1 km back straight.
	sector_splits = Vector2(bends[5].y+45.0-LINE,bends[11].y+45.0-LINE)/length_m
	pit_from = -280.0
	pit_to = 190.0
	pit_box_from = -120.0
	# The pit lane runs on the left of the start straight, inside the lap.
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle localized corner camber: positive camber at the Turn 1 crest, Turn 11 hairpin,
	# the Turn 16-18 multi-apex sweeper, and Turn 20.
	apply_banking([
		[bends[0].x,bends[0].y,3.5],
		[bends[2].x,bends[2].y,1.6],
		[bends[4].x,bends[4].y,1.9],
		[bends[10].x,bends[10].y,3.0],
		[bends[15].x,bends[17].y,4.0],
		[bends[19].x,bends[19].y,3.0]
	],45.0)
	# The sprint ends after the esses, beyond Turn 6.
	sprint_finish = bends[5].y+50

func _init() -> void:
	# Group the interleaved stadium and Esses by position, as at Suzuka.
	static_cell_size = 720.0
	# Rolling Central Texas prairie that rises with the road to the hill at Turn 1 and blends
	# into the USGS 3DEP heightfield away from the track.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 44.0
	upland_rise = 0.0
	upland_reach = Vector2(60.0,240.0)
	upland_seed = 2012
	# Central Texas dry prairie grass and COTA's red-and-white kerbs.
	grass_color = Color("#96835d")
	verge_color = Color("#828e59")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#c8282b")

# Outside run-off at Turn 1, the Esses, Turns 7-9, Turn 11, Turn 12, Turn 15, the Turn 17-18
# sweeper, Turn 19 and Turn 20.
func has_outside_runoff(s: float) -> bool:
	for i in [0, 2, 3, 4, 5, 6, 7, 8, 10, 11, 14, 16, 17, 18, 19]:
		if s>=bends[i].x-14 and s<=bends[i].y+10: return true
	return false

# Real-life COTA mixes wide painted tarmac run-off aprons (Turn 1, the Esses, Turn 11, Turn 12,
# Turn 15, Turn 19, Turn 20) with gravel traps at Turns 7-9 and the outer stadium sweeper.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0, 2, 3, 4, 5, 10, 11, 14, 18, 19]:
		if at>=bends[i].x-16 and at<=bends[i].y+12: return true
	return false

# Red-white-and-blue striped painted tarmac run-off aprons at COTA's corners.
const APRON_RED := Color("#c8282b")
const APRON_WHITE := Color("#f0ede4")
const APRON_BLUE := Color("#285496")
func runoff_color_at(s: float) -> Color:
	if not runoff_paved_at(s): return GRAVEL
	var at := fposmod(s,length_m)
	# Broad colour fields with a narrow white divider, aligned to each corner.
	for i in [0, 2, 3, 4, 5, 10, 11, 14, 18, 19]:
		var bend: Vector2 = bends[i]
		if at>=bend.x-16 and at<=bend.y+12:
			# Broad blue field leading into the alternating Texas stripes.
			var progress := (at-bend.x+14.0)/(bend.y-bend.x+24.0)
			if progress<0.32: return APRON_BLUE
			return APRON_WHITE if int((progress-0.32)*10)%2==0 else APRON_RED
	return APRON_RED

# The road shader reads these vertex tags only on Ultra. Keep the original
# pigments on the same faces for the other presets.
enum Ink { RED = 1, WHITE, BLUE, PAVING }

func build_road() -> void:
	super.build_road()
	var palette := PackedVector3Array()
	for tint: Color in [Color("#da302a"),APRON_WHITE,Color("#21519e"),Color("#666463")]:
		palette.append(Vector3(tint.r,tint.g,tint.b))
	var mat: ShaderMaterial = pavement_materials[Pavement.APRON]
	mat.set_shader_parameter("ultra_paint",palette)
	mat.set_shader_parameter("use_ultra_paint",true)

# The onboard shows a red lip and long fields separated by white pinstripes.
# Fit the graphic to the actual paint layer, including the taper at exits.
func draw_apron_paint(s: float, side: float, near: Vector2, far: Vector2) -> bool:
	var original := apron_paint(s,Boundary.Ground.PAINT)
	var cell := boundaries.at(s,side)
	var bands := [Ink.RED]
	var cuts := [0.0,1.0]
	if near.y-near.x>1.0:
		bands = [Ink.RED,Ink.WHITE,Ink.BLUE,Ink.WHITE,Ink.RED]
		cuts = [0.0,0.28,0.33,0.76,0.83,1.0]
		if cell.corner in [3,5,15,20]:
			bands = [Ink.RED,Ink.BLUE,Ink.WHITE,Ink.RED,Ink.WHITE]
	for i in bands.size():
		var a := Vector2(lerpf(near.x,near.y,cuts[i]),lerpf(near.x,near.y,cuts[i+1]))
		var b := Vector2(lerpf(far.x,far.y,cuts[i]),lerpf(far.x,far.y,cuts[i+1]))
		_draw_strip(s,s+STEP,a*side,b*side,0.009,Color(original,bands[i]/5.0),
			Pavement.APRON,Vector4.ZERO,false,true,Vector2(cuts[i],cuts[i+1]))
	return true

# Sweep the painted bands diagonally through the outer part of the
# asphalt. Follow the same wall taper and escape route as the tyres.
func build_edge(s: float, side: float) -> void:
	super.build_edge(s,side)
	var cell := boundaries.at(s,side)
	if not cell.apron or not runoff_paved_at(s) or cell.access: return
	var start := maxf(cell.ends.x,edge_at(s,side)+cell.width+1.2)
	var end := maxf(cell.next_ends.x,edge_at(s+STEP,side)+cell.next_width+1.2)
	var reach := minf(cell.wall-start,wall_at(s+STEP,side)-end)-0.55
	if reach<2.5: return
	# Clip each diagonal against both edges of this section of apron.
	var phase := posmod(roundi(s/STEP),14)
	var offset := -phase
	for cycle in range(2):
		for band: Vector2 in [Vector2(0,6),Vector2(6,8),Vector2(8,14)]:
			var a := (band+Vector2.ONE*offset)/5.0
			var b := a-Vector2.ONE*0.2
			if a.y<=0 or b.x>=1: continue
			var colour := APRON_BLUE if band.x==0 else (APRON_WHITE if band.x==6 else APRON_RED)
			var near := Vector2.ONE*start+a.clampf(0,1)*reach
			var far := Vector2.ONE*end+b.clampf(0,1)*reach
			# The legacy overlay extends over the dirty shoulder and escape
			# asphalt. Restore their neutral finish on Ultra.
			if cell.escape:
				_draw_strip(s,s+STEP,near*side,far*side,0.016,Color(colour,Ink.PAVING/5.0),Pavement.APRON,Vector4.ZERO,false,true)
			else:
				var ink := Ink.BLUE if band.x==0 else (Ink.WHITE if band.x==6 else Ink.RED)
				draw_diagonal(s,side,near,far,Vector2(cell.ends.y,cell.next_ends.y),Color(colour,ink/5.0))
		offset += 14

# Cut at the exact station where either edge crosses the paint boundary.
# Clamping just the ends of a two-metre strip leaves grey triangular tips.
func draw_diagonal(s: float, side: float, near: Vector2, far: Vector2, edge: Vector2, tint: Color) -> void:
	var cuts := [0.0,1.0]
	for k in 2:
		var start := near[k]-edge.x
		var end := far[k]-edge.y
		if start*end<0: cuts.append(start/(start-end))
	cuts.sort()
	for i in range(1,cuts.size()):
		var u: float = cuts[i-1]
		var v: float = cuts[i]
		var a := near.lerp(far,u)
		var b := near.lerp(far,v)
		var p := clampf(lerpf(edge.x,edge.y,u),a.x,a.y)
		var q := clampf(lerpf(edge.x,edge.y,v),b.x,b.y)
		if p>a.x or q>b.x:
			_draw_strip(s+u*STEP,s+v*STEP,Vector2(a.x,p)*side,Vector2(b.x,q)*side,0.016,
				tint,Pavement.APRON,Vector4.ZERO,false,true)
		if p<a.y or q<b.y:
			_draw_strip(s+u*STEP,s+v*STEP,Vector2(p,a.y)*side,Vector2(q,b.y)*side,0.016,
				Color(tint,Ink.PAVING/5.0),Pavement.APRON,Vector4.ZERO,false,true)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# COTA's 77 m Observation Tower in the infield beside Turns 16-18: a steel elevator core, a
# glass-and-white observation deck, and a red canopy of 18 steel ribs from its crown to the ground.
var tower_at := Vector3.INF
func build_tower() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var middle := (bends[16].x+bends[16].y)*0.5
	var inside := -outside_of(bends[16])
	# Real-life OSM tower location (-323.0, 55.0) in plan metres, right beside the Amphitheater.
	var real_spot := Vector3(-323.0*plan_scale,0.0,55.0*plan_scale)
	var foot := forest_floor(real_spot)
	if not clear_of_road(foot,36.0):
		for lane: float in [90.0,120.0,150.0,70.0]:
			var alt := forest_floor(road(middle,inside*lane))
			if clear_of_road(alt,36.0):
				foot = alt
				break
	tower_at = foot+Vector3.UP*38.5
	# The red spine curls over the viewing platform and fans out towards
	# the mapped amphitheatre (-338,115) along the local X axis.
	var tb := Basis(Vector3.UP,-PI*0.5-0.22)
	var white := Color("#edf0ee")
	var glass := Color("#304455")
	scenery.add_box(Vector3(10,4,10),Transform3D(tb,foot+Vector3.UP),paint,shade,true,white)
	scenery.add_box(Vector3(5,68,5),Transform3D(tb,foot+Vector3.UP*34),paint,shade,true,glass)
	for side: float in [-1,1]:
		scenery.add_box(Vector3(6,66,0.65),Transform3D(tb,foot+tb*Vector3(0,34,side*2.7)),paint,flat_sh,false,white)
	# Cross bracing on the two exposed faces of the elevator shaft.
	for level in 10:
		for side: float in [-1,1]:
			var angle := 0.79 if level%2==0 else -0.79
			var brace := tb*Basis(Vector3.BACK,angle*side)
			scenery.add_box(Vector3(9.2,0.58,0.55),Transform3D(brace,foot+tb*Vector3(0,4+level*6.4,side*3.25)),paint,flat_sh,false,white)
	for deck: Vector3 in [Vector3(65,1.4,14),Vector3(67,2.6,13),Vector3(68.6,0.65,14)]:
		scenery.add_box(Vector3(deck.z,deck.y,12),Transform3D(tb,foot+tb*Vector3(-2,deck.x,0)),paint,flat_sh,false,glass if deck.x==67 else white)
	# Stage beneath the fan, with a rear wall and a dark canopy soffit.
	scenery.add_box(Vector3(18,4,24),Transform3D(tb,foot+tb*Vector3(17,0,0)),paint,flat_sh,true,glass)
	scenery.add_box(Vector3(2,11,19),Transform3D(tb,foot+tb*Vector3(9,7,0)),paint,flat_sh,false,glass)
	scenery.add_box(Vector3(18,1,21),Transform3D(tb,foot+tb*Vector3(17,12.5,0)),paint,flat_sh,false,glass)
	for h: float in [27,46,63]:
		scenery.add_box(Vector3(4,0.5,10),Transform3D(tb,foot+tb*Vector3(3.3,h,0)),paint,flat_sh,false,white)
	for k in range(-4,5):
		# Pair the eighteen tubes for readability at racing distance.
		var z := k*1.2
		var previous := foot+tb*Vector3(-8.7,69,z)
		for point: Vector3 in [Vector3(-6,74,z),Vector3(-2,76.3,z),Vector3(2,75,z),Vector3(5,70,z),
				Vector3(5,26,z*0.75),Vector3(7,19,z),Vector3(12,15,z*1.7),Vector3(18,13.6,z*2.2),Vector3(26,13.4,z*2.6)]:
			var next := foot+tb*point
			var axis := Basis.looking_at(next-previous,Vector3.FORWARD)
			scenery.add_box(Vector3(0.68,0.68,previous.distance_to(next)+0.24),Transform3D(axis,(previous+next)*0.5),paint,flat_sh,false,APRON_RED)
			previous = next
	# Red edge trusses carry the outline down to the stage when seen
	# side-on from the stadium. Follow the same local frame as the ribs.
	var trim := venue_batch()
	for x: float in [-9.1,5.1]:
		var sill := foot+tb*Vector3(x,68.1,-6.15)
		var rail := tb.z*12.3
		Tribune.panel(trim,sill,sill+rail,sill+rail+Vector3.UP*0.9,sill+Vector3.UP*0.9,APRON_RED)
	for side: float in [-1,1]:
		var rim: Array[Vector3] = [Vector3(-8.7,69,5.25),Vector3(-6,74,5.25),Vector3(-2,76.3,5.25),
			Vector3(2,75,5.25),Vector3(5,70,5.25),Vector3(5,26,4),Vector3(7,19,5.25),
			Vector3(12,15,8.5),Vector3(18,13.6,11),Vector3(26,13.4,13)]
		for i in range(1,rim.size()):
			var a := foot+tb*(rim[i-1]*Vector3(1,1,side))
			var b := foot+tb*(rim[i]*Vector3(1,1,side))
			var web := (b-a).normalized().cross(tb.z)*1.15
			Tribune.panel(trim,a,b,b+web,a+web,APRON_RED)
		for level in 9:
			var a := foot+tb*Vector3(-3,5+level*6.4,side*3.33)
			var b := a+tb*Vector3(6,6.4,0)
			var width := Vector3.UP*0.38
			Tribune.panel(trim,a,b,b+width,a+width,white)
			Tribune.panel(trim,a+tb.x*6,b-tb.x*6,b-tb.x*6+width,a+tb.x*6+width,white)
	finish_venue(trim,"TowerTruss",paint,ultra_extras)

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The 2026 clubhouse across the service road from Turn 1, on the site OpenStreetMap maps. Its
	# size and shape are estimates: three bays of three glazed storeys with terraces.
	var front: Vector2 = Map.CLUBHOUSE[0]
	var along_front: Vector2 = (Map.CLUBHOUSE[1]-front).normalized()
	var centre: Vector2 = (front+Map.CLUBHOUSE[1])*0.5+along_front.orthogonal()*14.0
	var frame := Basis(Vector3.UP,atan2(along_front.x,along_front.y))
	var frontage := venue_batch()
	for bay: int in [-1,0,1]:
		var base := venue_floor(centre+along_front*bay*26.0)
		# Dark continuous balcony fronts and thin red roof line at the crest.
		for h: float in [1.0,5.2,9.4,13.1]:
			var a := base+frame*Vector3(9.56,h,-12.9)
			var b := a+frame.z*25.8
			var rise := Vector3.UP*(0.38 if h>13 else 2.85)
			Tribune.panel(frontage,a,b,b+rise,a+rise,APRON_RED if h>13 else Color("#192b39"))
			if h>13: continue
			for k in 8:
				var post := a+frame.z*(k*3.2)+frame.x*0.04
				var width := frame.z*0.16
				Tribune.panel(frontage,post,post+width,post+width+rise,post+rise,CHARCOAL)
		scenery.add_box(Vector3(14,16,25),Transform3D(frame,base+Vector3.UP*5.0),paint,shade,true,Color("#ebe8dd"))
		for storey in 3:
			var level := 2.4+storey*4.2
			scenery.add_box(Vector3(15,2.8,24),Transform3D(frame,base+Vector3.UP*level),paint,flat_sh,false,Color("#334957"))
			scenery.add_box(Vector3(19,0.45,25.6),Transform3D(frame,base+Vector3.UP*(level+1.9)),paint,flat_sh,false,Color("#ebe8dd"))
		taken_ground.append(Rect2(flat(base)-Vector2(15,15),Vector2(30,30)))
	finish_venue(frontage,"SummitClub",paint,ultra_extras)
	build_summit_flags()
	# Pit Control Tower on the pit side (left / inside of the start straight near pit exit).
	var ts := LINE+165.0
	var tf := forest_floor(road(ts,pit_side*34.0))
	if clear_of_road(tf,24.0) and not in_building(flat(tf),4.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.4,15.0,7.4),Transform3D(tb,tf+Vector3.UP*7.5),paint,shade,true,Color("#e4e2dc"))
		scenery.add_box(Vector3(10.2,3.6,10.2),Transform3D(tb,tf+Vector3.UP*16.2),paint,shade,false,Color("#364452"))
		scenery.add_box(Vector3(10.8,0.65,10.8),Transform3D(tb,tf+Vector3.UP*18.3),paint,shade,false,APRON_RED)
		scenery.add_box(Vector3(7.8,0.75,7.8),Transform3D(tb,tf+Vector3.UP*10.5),paint,flat_sh,false,APRON_BLUE)
	# Overhead pedestrian and sponsor bridges across the Esses, the back straight, and Turn 19.
	for site: Array in [
		[bends[2].y+15.0,Color("#e8e6df"),APRON_RED],
		[bends[10].y+380.0,STAND_BLUE,APRON_RED],
		[bends[18].x-75.0,Color("#394854"),APRON_WHITE]
	]:
		var bs: float = site[0]
		var span_c: Color = site[1]
		var stripe_c: Color = site[2]
		var mid := road(bs)
		var right := across(bs)
		var along := direction(bs)
		along.y = 0.0
		along = along.normalized()
		var basis := Basis(right,Vector3.UP,-along)
		var deck_y := mid.y+6.9
		var half_span := BARRIER+2.6
		for side: float in [-1.0,1.0]:
			var pfoot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-pfoot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,pfoot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c6c0"))
		pavement_profile.spans.append(Vector2(bs,1.3))
		var span_len := half_span*2.0+1.6
		var graphics := venue_batch()
		var face_at := Vector3(mid.x,deck_y,mid.z)-along*1.47
		# Repeating angled red and white fields on the approach face.
		for side: float in [-1,1]:
			for j in 5:
				var a := face_at+right*side*(half_span-2.4-j*1.85)-Vector3.UP*1.13
				var b := a+right*side*1.1
				var sweep := Vector3.UP*2.26+right*side*1.3
				Tribune.panel(graphics,a,b,b+sweep,a+sweep,APRON_WHITE if j%2 else APRON_RED)
		finish_venue(graphics,"Span%d"%int(bs),paint,ultra_extras)
		scenery.add_box(Vector3(span_len,2.3,2.7),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.39,1.39]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_sh,false,stripe_c)

# The flags on the right stay visible as the road disappears over the crest.
func build_summit_flags() -> void:
	var st := venue_batch()
	for s in [270,306,342]:
		var foot := verge_floor(s,wall_at(s,1)+0.85)
		var head := foot+Vector3.UP*12.0
		var pole := Vector3.RIGHT*0.075
		Tribune.panel(st,foot-pole,foot+pole,head+pole,head-pole,CHARCOAL)
		for i in 8:
			var a := head+Vector3(i*0.55,-0.05*i,0.32*sin(i*1.2))
			var b := head+Vector3((i+1)*0.55,-0.05*(i+1),0.32*sin((i+1)*1.2))
			for j in 13:
				var drop := Vector3.DOWN*0.18
				var tint := STAND_BLUE if i<3 and j<7 else (APRON_RED if j%2==0 else APRON_WHITE)
				Tribune.panel(st,a+j*drop,b+j*drop,b+(j+1)*drop,a+(j+1)*drop,tint)
	finish_venue(st,"SummitFlags",material(Color.WHITE),ultra_extras)

# The first five OSM outlines are the connected blocks of the paddock.
# Follow their clipped track-facing edges so the suites clear the pit boxes.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	super.add_building(surfaces,outline,height,underside,colour,number)
	if number>5: return
	var top := -INF
	for p in outline:
		top = maxf(top,forest_floor(Vector3(p.x,0,p.y)).y+height)
	var paint := material(Color.WHITE)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		if minf(a.x,b.x)<-33 or absf(b.y-a.y)<3: continue
		var frame := Basis(Vector3.UP,atan((b.x-a.x)/(b.y-a.y)))
		var mid := (a+b)*0.5
		for band: Vector3 in [Vector3(0.45,6.8,4.5),Vector3(2,0.55,4.5),Vector3(3.6,0.7,0)]:
			var pos := Vector3(mid.x,top-band.z,mid.y)
			var tint := Color("#314956") if band.y>1 else Color("#e5e3db")
			scenery.add_box(Vector3(band.x,band.y,a.distance_to(b)),Transform3D(frame,pos),paint,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,tint)

func build_scenery() -> void:
	build_start_bridge("A U S T I N")
	build_corner_boards(BENDS,BRAKING)
	for span: Vector2i in [Vector2i(68,344),Vector2i(1960,2240),Vector2i(2480,2940),
			Vector2i(2940,3444),Vector2i(3552,3700),Vector2i(4856,5032),Vector2i(5180,5480)]:
		build_wall_livery(span)
	var buildings := Map.FOOTPRINTS.filter(func(item: Array) -> bool:
		return item[3][0]!=-318 or item[3][1]!=126.5) # Germania amphitheatre, modelled with the tower.
	build_buildings(buildings,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the left of the start straight and the covered Main Grandstand on the right.
	build_pit_garages(Color("#2c4f8f"))
	# Leave the mapped Plaza buildings behind the upper deck.
	var covered := Tribune.new(STAND_RED)
	covered.build(self,"Main",LINE-344,LINE-33,20,21,9,Color("#e1ded6"),5.5,1.85)
	build_stands(covered.mat)
	build_tower()
	build_landmarks()
	build_hillside_crowd()
	build_dressing()
	build_venue(covered.mat)
	# Keep the long back straight and the sight lines across the esses open.
	# Clumps of live oak and Ashe juniper on the prairie.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2012
	tree_mix = {"broadleaf":0.80,"conifer":0.20}
	# Fewer, broader clumps leave the intervening pasture visible.
	build_forest(rng,210)

# Printed guardrail covers, grouped by straight. Match the barrier builder's
# four-metre chords and leave tyre stacks, marshal gaps and pit openings clear.
func build_wall_livery(span: Vector2i) -> void:
	var st := venue_batch()
	var populated := false
	var navy := Color("#162c4c")
	var rise := Vector3.UP*0.86
	for s in range(span.x,span.y,4):
		for side: float in [-1,1]:
			if not barrier_allowed(s,side) or not barrier_allowed(s+4,side) or recovery_gap(s,side): continue
			if tyres_at(s+2) or boundaries.at(s,side).escape: continue
			var a := verge_floor(s,side*wall_at(s,side))
			var b := verge_floor(s+4,side*wall_at(s+4,side))
			if not barrier_clear(s,a-Vector3.UP*0.4,b-Vector3.UP*0.4): continue
			var inset := -side*across(s+2)*0.035
			a += inset
			b += inset
			Tribune.panel(st,a,b,b+rise,a+rise,navy if s%48<36 else APRON_RED)
			populated = true
			if s%12!=0: continue
			for j in 3:
				var lo := a.lerp(b,0.14+j*0.21)+inset+rise*0.12
				var hi := lo+rise*0.76+(b-a)*0.15
				var bar := (b-a)*0.125
				Tribune.panel(st,lo,lo+bar,hi+bar,hi,APRON_WHITE)
	if populated:
		finish_venue(st,"Rail%d"%span.x,material(Color.WHITE),ultra_extras)

const Terraces := preload("res://src/tracks/terrace_batch.gd")
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#a33b32")
const STAND_BLUE := Color("#2c4f8f")

# The stands at the corners (Map.STANDS), in one draw surface, in bays of up to 14 m that follow the
# slope. A covered stand's roof shelters its upper deck.
const BAY := 14.0
func build_stands(atlas: Material) -> void:
	var seats := Terraces.new(self,atlas,STAND_RED)
	seats.roof_reach = 0.6
	for stand: Array in Map.STANDS:
		var front: Array = stand[2]
		var rear: Array = stand[3]
		var count := ceili(Vector2(front[0],front[1]).distance_to(Vector2(front[2],front[3]))/BAY)
		var sections := []
		for k in count+1:
			var share := float(k)/count
			sections.append([lerpf(front[0],front[2],share),lerpf(front[1],front[3],share),
				lerpf(rear[0],rear[2],share),lerpf(rear[1],rear[3],share)])
		seats.bank(sections,stand[1],0.5,stand[1])
		var outline := PackedVector2Array([Vector2(front[0],front[1])*plan_scale,Vector2(front[2],front[3])*plan_scale,
			Vector2(rear[2],rear[3])*plan_scale,Vector2(rear[0],rear[1])*plan_scale])
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for point in outline: bounds = bounds.expand(point)
		building_outlines.append(outline)
		building_rects.append(bounds)
		crowd_spots.append(venue_floor(Vector2(front[0]+front[2],front[1]+front[3])*0.5)+Vector3.UP*4.0)
	seats.finish("Stands")
	taken_ground.append_array(seats.bays)

# The crowds stand only where COTA's map has lawns or stands, so the corners get none of their own.
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return false

# Open to the crowd: clear of buildings and stands and, inside the lap, on the infield hill.
var infield_hill := PackedVector2Array()
func lawn_open(location: Vector3) -> bool:
	return not in_building(flat(location),3.0)

func hill_open(location: Vector3) -> bool:
	return lawn_open(location) and Geometry2D.is_point_in_polygon(flat(location)/plan_scale,infield_hill)

var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2013
	# Each lawn in pieces of up to 160 m, so that its crowd is heard all along it.
	infield_hill = PackedVector2Array(Map.INFIELD_HILL)
	for area: Array in Map.GENERAL_ADMISSION:
		var s: float = area[0]
		while s<area[1]:
			var to := minf(s+160.0,area[1])
			var slope := dressing.hillside_crowd(LINE+s,LINE+to,area[2],rng,hill_open if area[2]<0 else lawn_open,
				area[4]-BARRIER,area[5],Dressing.SHIRTS,area[3]-BARRIER)
			if not slope.is_empty():
				crowd_ground.append(slope)
				# Trackside posts and service roads (trackside.gd) keep off the crowd.
				for patch: Rect2 in slope[1]: taken_ground.append(patch)
			s = to
	# Trackside pieces keep off the Turn 1 lawn and the foot of the tower.
	var sweep: Vector2 = bends[16]
	var tower_station := (sweep.x+sweep.y)*0.5
	landmark_zones.append(Vector3(LINE+130.0,LINE+320.0,1.0))
	landmark_zones.append(Vector3(tower_station-120.0,tower_station+120.0,-outside_of(sweep)))
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])

func tree_allowed(location: Vector3) -> bool:
	var p := flat(location)/plan_scale
	if path_cells.has(Vector2i((p/6.0).floor())): return false
	if paved_site(p)>=0 or on_open_ground(p) or Rect2(64,-25,155,290).has_point(p): return false
	if Rect2(35,396,195,209).has_point(p) or Rect2(-470,445,96,165).has_point(p): return false
	return flat(location).distance_to(flat(tower_at))>74 and not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,flat(location))

# Whether a point in plan metres lies on the lawns and pasture that have no trees.
var open_polygons: Array[PackedVector2Array] = []
var open_bounds: Array[Rect2] = []
func on_open_ground(p: Vector2) -> bool:
	if open_polygons.is_empty():
		for points: Array in Map.OPEN_GROUND:
			var bounds := Rect2(points[0],Vector2.ZERO)
			for v: Vector2 in points: bounds = bounds.expand(v)
			open_bounds.append(bounds)
			open_polygons.append(PackedVector2Array(points))
	for i in open_bounds.size():
		if open_bounds[i].has_point(p) and Geometry2D.is_point_in_polygon(p,open_polygons[i]): return true
	return false

# Only the developed part of the venue receives a pavement mask. In particular,
# the event parking fields north of the esses are still pasture.
const SITES := [Map.PADDOCK,Map.PLAZA,Map.LOT_A_WEST,Map.LOT_A,Map.LOT_D,Map.SUPPORT]
var site_polygons: Array[PackedVector2Array] = []
var site_bounds: Array[Rect2] = []

func paved_site(p: Vector2) -> int:
	if p.x < -790 or p.x>350 or p.y < -150 or p.y>580: return -1
	if site_bounds.is_empty():
		for points: Array in SITES:
			var bounds := Rect2(points[0],Vector2.ZERO)
			for v: Vector2 in points: bounds = bounds.expand(v)
			site_bounds.append(bounds)
			site_polygons.append(PackedVector2Array(points))
	for i in site_bounds.size():
		if site_bounds[i].has_point(p) and Geometry2D.is_point_in_polygon(p,site_polygons[i]): return i
	return -1

func hill_colours(vertices: PackedVector3Array, _normals: PackedVector3Array) -> PackedColorArray:
	var colours := PackedColorArray()
	for i in vertices.size():
		var p := flat(vertices[i])/plan_scale
		var site := paved_site(p)
		var shade := Color.WHITE
		if site>=0:
			shade = Color("#b5c7fa") if site==1 else Color("#839ad9")
		elif Rect2(-394,35,126,140).has_point(p) or Rect2(38,14,37,383).has_point(p):
			shade = Color("#a3b8ed")
		elif Rect2(76,412,150,149).has_point(p) or Rect2(-467,461,73,129).has_point(p):
			shade = Color("#b6aed8")
		if shade!=Color.WHITE:
			if colours.is_empty():
				colours.resize(vertices.size())
				colours.fill(Color.WHITE)
			colours[i] = shade
	return colours

const Tribune := preload("res://src/tracks/covered_tribune.gd")
const PAVING := Color("#67676a")
const CANVAS := Color("#f1eee4")
const CHARCOAL := Color("#394452")
var path_cells := {}

func batch_scenery() -> void:
	super.batch_scenery()
	# The path mask is needed only while the woodland is planted.
	path_cells.clear()

func venue_floor(p: Vector2) -> Vector3:
	return forest_floor(Vector3(p.x,0,p.y)*plan_scale)

# Keep cross sections shared at bends. Resample on the terrain, including
# both edges, instead of suspending a straight ribbon between distant nodes.
func venue_path(st: SurfaceTool, route: Array, width: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for j in range(1,route.size()):
		var a: Vector2 = route[j-1]
		var b: Vector2 = route[j]
		var n := ceili(a.distance_to(b)/6.0)
		for k in n: points.append(a.lerp(b,float(k)/n))
	points.append(route[-1])
	var left := Vector3.ZERO
	var right := Vector3.ZERO
	var closed := points[0]==points[-1]
	for i in points.size():
		var prev := points[-2] if closed and i==0 else points[maxi(i-1,0)]
		var next := points[1] if closed and i==points.size()-1 else points[mini(i+1,points.size()-1)]
		var side := (next-prev).normalized().orthogonal()*width*0.5
		var cell := Vector2i((points[i]/6.0).floor())
		for x in range(-1,2):
			for y in range(-1,2):
				path_cells[cell+Vector2i(x,y)] = true
		var a := venue_floor(points[i]-side)+Vector3.UP*0.11
		var b := venue_floor(points[i]+side)+Vector3.UP*0.11
		if i>0: Tribune.panel(st,left,right,b,a,tint)
		left = a
		right = b

# Roof and exposed sides only. Anchor the skirt below all four corners.
func venue_unit(st: SurfaceTool, at: Vector2, size: Vector2, height: float, tint: Color, tent := false) -> void:
	var corners: Array[Vector3] = []
	var roof := -INF
	for sign_pair: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var base := venue_floor(at+size*sign_pair*0.5)
		roof = maxf(roof,base.y+height)
		corners.append(base-Vector3.UP*0.35)
	var top: Array[Vector3] = []
	for p in corners: top.append(Vector3(p.x,roof,p.z))
	var peak := (top[0]+top[2])*0.5+Vector3.UP*minf(size.x,size.y)*0.27
	for i in 4:
		var j := (i+1)%4
		Tribune.panel(st,corners[i],corners[j],top[j],top[i],tint.darkened(0.42 if tent else 0.24))
		if tent:
			st.set_color(tint)
			st.set_uv(Vector2(0.5,0.1))
			st.set_normal((peak-top[i]).cross(top[j]-top[i]).normalized())
			for vertex: Vector3 in [top[i],top[j],peak]: st.add_vertex(vertex)
	if not tent: Tribune.panel(st,top[0],top[1],top[2],top[3],tint)

func venue_batch() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func finish_venue(st: SurfaceTool, label: String, mat: Material, parent: Node3D = scenery) -> void:
	st.set_material(mat)
	st.index()
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = st.commit()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)

func build_venue(mat: Material) -> void:
	var st := venue_batch()
	venue_path(st,Map.ACCESS,6,PAVING)
	venue_path(st,[Vector2(-99,330),Vector2(-100,140),Vector2(-92,-38),Vector2(-95,-103)],7,PAVING)
	venue_path(st,[Vector2(-99,330),Vector2(-99,389),Vector2(-154,391),Vector2(-213,360),Vector2(-215,332)],5,PAVING)
	# Hospitality suites backing the garage bays, with breaks for service access.
	for i in 10:
		var z := 6+i*26
		venue_unit(st,Vector2(-74,z),Vector2(16,22),5.4,CANVAS)
		venue_unit(st,Vector2(-86,z),Vector2(8,20),3.1,STAND_BLUE if i%3==0 else CANVAS,true)
		venue_unit(st,Vector2(-115,z),Vector2(15,16),3.6,CANVAS,true)
	for i in 5:
		venue_unit(st,Vector2(-136-i*13,316),Vector2(10,14),3.8,CANVAS,true)
	finish_venue(st,"Paddock",mat)

	build_service_areas(mat)
	build_plaza(mat)
	build_karting(mat)

func build_service_areas(mat: Material) -> void:
	var st := venue_batch()
	venue_path(st,Map.INFIELD,6,PAVING)
	for i in 6:
		venue_unit(st,Vector2(-557-i*14,-109),Vector2(11,20),4,CANVAS,true)
	for i in 5:
		venue_unit(st,Vector2(-689-i*13,-64),Vector2(10,24),4.2,CANVAS)
	finish_venue(st,"SupportPaddock",mat)

	st = venue_batch()
	venue_path(st,Map.HILL_ROAD,7,PAVING)
	venue_path(st,Map.HILL_WALK,4,Color("#c3bda9"))
	venue_path(st,[Vector2(114,-262),Vector2(135,-252),Vector2(178,-252),Vector2(208,-262)],4,Color("#c3bda9"))
	for i in 5:
		venue_unit(st,Vector2(128,-336+13*i),Vector2(10,11),3.4,CANVAS if i!=2 else STAND_RED,true)
	finish_venue(st,"BigRedVillage",mat)

func build_plaza(mat: Material) -> void:
	var st := venue_batch()
	venue_path(st,Map.STADIUM,6,PAVING)
	venue_path(st,Map.PLAZA_WALK,5,Color("#c6b99c"))
	venue_path(st,[Vector2(-413,165),Vector2(-375,189),Vector2(-315,174),Vector2(-282,137),Vector2(-242,145)],5,PAVING)
	venue_path(st,[Vector2(-311,439),Vector2(-358,430),Vector2(-378,416),Vector2(-412,415)],5,PAVING)
	venue_path(st,[Vector2(-315,174),Vector2(-309,230),Vector2(-323,299),Vector2(-366,374),Vector2(-386,383)],5,Color("#c6b99c"))
	# Exposed treads and risers follow a continuous arc. The previous solid
	# boxes also submitted every underside and all the internal dividers.
	var foot := tower_at-Vector3.UP*38.5
	for bay in range(-5,6):
		var angle := -PI*0.5-0.22+bay*0.113
		var a := Basis(Vector3.UP,angle-0.0565).x
		var b := Basis(Vector3.UP,angle+0.0565).x
		for row in 5:
			var radius := 39.25+row*5.5
			var base := foot+Vector3.UP*(2+row*1.8)
			var drop := Vector3.DOWN*(5.0 if row==0 else 1.8)
			Tribune.panel(st,base+a*radius,base+b*radius,base+b*(radius+5.5),base+a*(radius+5.5),CHARCOAL if row%2==0 else Color("#606872"))
			Tribune.panel(st,base+a*radius,base+b*radius,base+b*radius+drop,base+a*radius+drop,CHARCOAL)
			for end: Vector3 in [a,b]:
				if (end==a and bay==-5) or (end==b and bay==5):
					var p := base+end*radius
					var q := base+end*(radius+5.5)
					Tribune.panel(st,p,q,q-Vector3.UP*14,p-Vector3.UP*14,CHARCOAL)
		var rear := foot+Vector3.UP*9.2
		Tribune.panel(st,rear+a*66.75,rear+b*66.75,rear+b*66.75-Vector3.UP*14,rear+a*66.75-Vector3.UP*14,CHARCOAL)
	finish_venue(st,"Amphitheatre",mat)

	st = venue_batch()
	# Grand Plaza fan zone, vendor perimeter and the aisle towards Turn 12.
	for i in 7:
		venue_unit(st,Vector2(-476+i*12,347),Vector2(10,10),3.1,STAND_RED if i%3==1 else CANVAS,true)
		venue_unit(st,Vector2(-472+i*12,403),Vector2(10,10),3.1,STAND_BLUE if i%3==1 else CANVAS,true)
	venue_unit(st,Vector2(-392,375),Vector2(14,30),7,CHARCOAL)
	venue_unit(st,Vector2(-462,374),Vector2(18,24),4,CANVAS,true)
	for i in 4:
		venue_unit(st,Vector2(-674+i*12,281+i*10),Vector2(10,10),3.6,CANVAS,true)
	parking_rows(st,Vector2(-576,444),Vector2(0.8,0.6),3,13)
	coaster(st,[Vector3(-423,4,487),Vector3(-425,4,501),Vector3(-434,8,514),
		Vector3(-452,16,548),Vector3(-450,12,566),Vector3(-438,8,577),Vector3(-414,7,575),
		Vector3(-401,10,588),Vector3(-410,12,602),Vector3(-425,13,603),Vector3(-444,18,595),
		Vector3(-458,25,593),Vector3(-469,29,592)],STAND_BLUE)
	finish_venue(st,"GrandPlaza",mat)

func build_karting(mat: Material) -> void:
	var st := venue_batch()
	venue_path(st,Map.KARTS,7.5,Color("#3a4149"))
	venue_path(st,Map.MAIN_WALK.slice(0,2),5.5,Color("#c3bda9"))
	venue_path(st,[Vector2(223,-18),Vector2(225,401),Vector2(231,572)],7,PAVING)
	venue_path(st,[Vector2(75,269),Vector2(223,263)],5.5,PAVING)
	for i in 8:
		venue_unit(st,Vector2(82+i*0.2,290+i*13),Vector2(10,10),3.4,CANVAS if i%3 else STAND_RED,true)
	parking_rows(st,Vector2(137,302),Vector2.DOWN,6,27)
	parking_rows(st,Vector2(246,34),Vector2.DOWN,3,50)
	parking_rows(st,Vector2(246,218),Vector2.DOWN,5,56)
	finish_venue(st,"Karting",mat)

	st = venue_batch()
	venue_path(st,Map.MAIN_WALK.slice(1),5.5,Color("#c3bda9"))
	venue_path(st,Map.BOULEVARD,11,PAVING)
	venue_path(st,[Vector2(226,399),Vector2(331,398)],6,PAVING)
	venue_path(st,[Vector2(231,572),Vector2(251,625)],6,PAVING)
	venue_path(st,[Vector2(75,493),Vector2(131,496),Vector2(150,545),Vector2(150,606)],5,Color("#c3bda9"))
	# COTALAND's two sites flank the final turn. Only the large steel
	# silhouettes are modelled, with approximate vertical profiles.
	coaster(st,[Vector3(212,6,561),Vector3(211,12,538),
		Vector3(210,34,487),Vector3(208,40,476),Vector3(200,40,474),
		Vector3(194,40,482),Vector3(182,40,498),Vector3(179,32,502),
		Vector3(173,6,510),Vector3(161,5,518),Vector3(170,11,532),
		Vector3(191,15,540),Vector3(204,7,558)],Color("#c34d26"))
	venue_unit(st,Vector2(119,451),Vector2(19,29),6,CANVAS)
	for i in 5:
		venue_unit(st,Vector2(91+i*13,422),Vector2(11,10),3.6,CANVAS,true)
	finish_venue(st,"Cotaland",mat)

func parking_rows(st: SurfaceTool, origin: Vector2, aisle: Vector2, rows: int, spaces: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2016
	var side := aisle.orthogonal()
	var colours := [CANVAS,CHARCOAL,Color("#a2a3a4"),STAND_RED,STAND_BLUE,CANVAS]
	for row in rows:
		for space in spaces:
			if rng.randf()<0.22: continue
			var at := origin+side*(row*12)+aisle*(space*3.05)
			if paved_site(at)<2: continue
			# A dark tapered body and a painted roof read as parked cars at
			# the distances visible behind the main stand.
			var base := venue_floor(at)
			var x := Vector3(side.x,0,side.y)*2.2
			var z := Vector3(aisle.x,0,aisle.y)
			var roof := base+Vector3.UP*1.45
			var tint: Color = colours[rng.randi_range(0,colours.size()-1)]
			Tribune.panel(st,roof-x*0.64-z*0.8,roof+x*0.64-z*0.8,roof+x*0.64+z*0.8,roof-x*0.64+z*0.8,tint)
			for sign_x: float in [-1,1]:
				var end := base+x*sign_x-Vector3.UP*0.2
				var top := roof+x*sign_x*0.64
				Tribune.panel(st,end-z,end+z,top+z*0.8,top-z*0.8,CHARCOAL)
				end = base+z*sign_x-Vector3.UP*0.2
				top = roof+z*sign_x*0.8
				Tribune.panel(st,end-x,end+x,top+x*0.64,top-x*0.64,tint.darkened(0.35))

func coaster(st: SurfaceTool, points: Array, tint: Color) -> void:
	var previous := Vector3.ZERO
	for p: Vector3 in points:
		var base := venue_floor(Vector2(p.x,p.z))
		var top := base+Vector3.UP*p.y
		for side: float in [-1,1]:
			var foot := base+Vector3.RIGHT*side*p.y*0.15
			foot = forest_floor(foot)
			var width := Vector3(0.31,0,0.31*side)
			Tribune.panel(st,foot-width,foot+width,top+width,top-width,CHARCOAL)
		if previous!=Vector3.ZERO:
			var edge := (top-previous).cross(Vector3.UP).normalized()*0.95
			Tribune.panel(st,previous-edge,previous+edge,top+edge,top-edge,tint)
			Tribune.panel(st,previous,top,top-Vector3.UP*1.2,previous-Vector3.UP*1.2,tint)
		previous = top

const SHIRTS := [Color("#d24a3a"),Color("#f0eee6"),Color("#2f5d9c"),Color("#f2a33a"),Color("#3b3b3f"),
	Color("#5aa06a"),Color("#e7d36b"),Color("#9c4f8e")]
const BLANKETS := [Color("#c43c33"),Color("#2e6aa8"),Color("#e8b23c"),Color("#f1ece1"),Color("#3d8a5a")]

# General admission on the climb to Turn 1: behind the crowd at the fence, fans on blankets in groups
# across the slope up to the Turn 1 stand, under a few pop-up shades. People and blankets are left out with Low
# graphics, the shades stay.
func build_hillside_crowd() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(2,2.6)
	var canvas := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for row in range(9):
		for k in range(27):
			var s := LINE+137.0+k*5.6+rng.randf_range(-1.8,1.8)
			var lane := 55.0+row*5.6+rng.randf_range(-1.8,1.8)
			var foot := forest_floor(road(s,lane))
			if not clear_of_road(foot,46.0) or in_building(flat(foot),4.0) or rng.randf()<0.2: continue
			var turn := Basis(Vector3.UP,atan2(-direction(s).x,-direction(s).z)+rng.randf_range(-0.4,0.4))
			var blanket: Color = BLANKETS[rng.randi_range(0,BLANKETS.size()-1)]
			# The cloth lies on the bank. Match its slope with a single quad.
			var dx := forest_floor(foot+turn.x)-forest_floor(foot-turn.x)
			var dz := forest_floor(foot+turn.z)-forest_floor(foot-turn.z)
			var slope := Basis(dx*0.5,dz.cross(dx).normalized(),dz*0.5)
			scenery.add(cloth,Transform3D(slope,foot+Vector3.UP*0.065),canvas,flat_sh,blanket,0,-1,true)
			for person in range(rng.randi_range(2,4)):
				var standing := rng.randf()<0.25
				var height := 1.7 if standing else 0.95
				var spot := forest_floor(foot+turn*Vector3(rng.randf_range(-0.7,0.7),0,rng.randf_range(-0.9,0.9)))
				var shirt: Color = SHIRTS[rng.randi_range(0,SHIRTS.size()-1)]
				scenery.add_box(Vector3(0.5,height,0.34),Transform3D(turn,spot+Vector3.UP*height*0.5),canvas,flat_sh,true,shirt,true)
			if rng.randf()<0.12:
				# A pop-up shade: a square canopy on four legs.
				var top: Color = [Color.WHITE,Color("#2c4f8f"),Color("#c8321f")][rng.randi_range(0,2)]
				scenery.add_box(Vector3(3.2,0.12,3.2),Transform3D(turn,foot+Vector3.UP*2.7+turn*Vector3(0,0,-2.4)),canvas,shade,false,top)
				for corner: Vector2 in [Vector2(-1.5,-1.5),Vector2(1.5,-1.5),Vector2(-1.5,1.5),Vector2(1.5,1.5)]:
					var leg := foot+turn*Vector3(corner.x,0,corner.y-2.4)
					scenery.add_box(Vector3(0.07,2.7,0.07),Transform3D(Basis.IDENTITY,leg+Vector3.UP*1.35),canvas,flat_sh,false,Color("#bfc3c4"))

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Austin's skyline far to the north-west, low prairie hills elsewhere.
	return [[285,325,"city",0.8,0.3],[325,285,"hills",0.4,0.6]]
