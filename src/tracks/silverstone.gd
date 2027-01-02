extends "res://src/tracks/mapped_city.gd"

# Silverstone: projected longitude/latitude in metres, rotated to put the Hamilton Straight between Club and Abbey along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/gb-1948.geojson
# The published trace starts at the old line before Copse; the game starts it on the current line, 180 m after Club.
const LAP_METRES := 5891.0
const POINTS := [
	Vector2(0,0), Vector2(0,-187.08), Vector2(0.57,-268.78), Vector2(1.5,-284.76),
	Vector2(8.67,-305.4), Vector2(22.79,-322.81), Vector2(36.61,-334.1), Vector2(57.47,-347.43),
	Vector2(118.39,-380.96), Vector2(138.02,-392.65), Vector2(157.24,-406.11), Vector2(176.21,-425.28),
	Vector2(191.68,-444.98), Vector2(201.6,-467.86), Vector2(245.76,-644.35), Vector2(249.35,-654.94),
	Vector2(254.84,-666.43), Vector2(263.43,-674.42), Vector2(272.45,-677.27), Vector2(283.36,-676.39),
	Vector2(292.29,-672.73), Vector2(363.23,-620.06), Vector2(376.34,-614.98), Vector2(388.77,-615.27),
	Vector2(398.44,-621.98), Vector2(405.23,-634.47), Vector2(405.27,-647.67), Vector2(402.75,-659.61),
	Vector2(393.86,-687.82), Vector2(385.92,-711.44), Vector2(376.68,-733.49), Vector2(365.56,-753.27),
	Vector2(352.78,-773.32), Vector2(336.53,-791.82), Vector2(325.98,-797.61), Vector2(307.46,-801.21),
	Vector2(-315.24,-854.87), Vector2(-329.97,-853.52), Vector2(-349.21,-849.98), Vector2(-368.08,-839.44),
	Vector2(-384.21,-823.85), Vector2(-395.46,-801.36), Vector2(-395.83,-788.47), Vector2(-391.4,-773.37),
	Vector2(-352.23,-707), Vector2(-346.87,-691.35), Vector2(-348.1,-674.43), Vector2(-356.54,-657.46),
	Vector2(-369.66,-644.03), Vector2(-389.29,-635.71), Vector2(-406.86,-634.71), Vector2(-420.95,-638.49),
	Vector2(-434.68,-645.05), Vector2(-444.59,-655.95), Vector2(-451.92,-670.23), Vector2(-458.59,-697.48),
	Vector2(-483.12,-827.19), Vector2(-481.72,-856.71), Vector2(-478.47,-883.02), Vector2(-471.26,-917.54),
	Vector2(-463.23,-942.89), Vector2(-448.41,-968.83), Vector2(-434.22,-989.51), Vector2(-397.94,-1025.31),
	Vector2(-272.05,-1141.57), Vector2(-133.92,-1267.91), Vector2(-106.4,-1286.49), Vector2(-81.02,-1295.29),
	Vector2(-61.15,-1296.66), Vector2(-31.42,-1290.45), Vector2(-5.53,-1277.23), Vector2(22.59,-1257.17),
	Vector2(67.97,-1221.34), Vector2(113.01,-1186.51), Vector2(156.74,-1143.4), Vector2(182.88,-1115.24),
	Vector2(243.15,-1044.6), Vector2(292.95,-983.01), Vector2(314.3,-960.43), Vector2(341.22,-944.64),
	Vector2(383.41,-926.12), Vector2(404.84,-913.54), Vector2(415.07,-899.53), Vector2(424.19,-880.88),
	Vector2(449.93,-795.53), Vector2(468.73,-767.63), Vector2(487.19,-751.52), Vector2(508.64,-742.19),
	Vector2(559.83,-726.64), Vector2(577.75,-715.16), Vector2(592.75,-696.95), Vector2(601.63,-676.72),
	Vector2(600.89,-646.45), Vector2(592.19,-617.92), Vector2(577.6,-582.36), Vector2(566.37,-554.56),
	Vector2(562.71,-529.34), Vector2(567.44,-488.69), Vector2(581.83,-402.07), Vector2(655.88,67.56),
	Vector2(667.3,204.79), Vector2(667.85,240.1), Vector2(663.6,262.41), Vector2(653.96,282.41),
	Vector2(640.76,299.12), Vector2(624.74,309.44), Vector2(605.12,318.45), Vector2(586.29,323.08),
	Vector2(566.11,322.71), Vector2(543.31,314.98), Vector2(535.37,311.25), Vector2(492.53,288.61),
	Vector2(450.63,271.13), Vector2(411.62,260.13), Vector2(386.33,254.43), Vector2(359.13,249.5),
	Vector2(312.67,242.81), Vector2(201.34,217.88), Vector2(192.7,218.63), Vector2(183.99,223.9),
	Vector2(178.93,233.8), Vector2(171.44,274.57), Vector2(165.32,283.89), Vector2(156.29,289.41),
	Vector2(147,291.9), Vector2(129.72,290.02), Vector2(110.82,287.27), Vector2(84.25,279.9),
	Vector2(60.31,268.55), Vector2(38.85,254.6), Vector2(16.52,237.39), Vector2(9.18,229.15),
	Vector2(4.11,219.17), Vector2(2.52,207.21), Vector2(0,180)
]
# Lap distance and altitude in metres, from the start line: EU-DEM 25 m elevation sampled every
# 20 m along the mapped trace through OpenTopoData, smoothed over about 60 m and kept every 40 m.
# The old airfield is nearly level: the road climbs about 10 m from the line to Village, The Loop
# and Maggotts and falls back to the line through Stowe, Vale and Club.
# https://www.opentopodata.org/datasets/eudem/
const PROFILE := [
	Vector2(0,147.3), Vector2(40,148.0), Vector2(80,148.9), Vector2(121,150.0),
	Vector2(161,151.1), Vector2(201,152.0), Vector2(241,152.5), Vector2(281,152.7),
	Vector2(322,152.6), Vector2(362,152.4), Vector2(402,152.7), Vector2(442,153.2),
	Vector2(483,154.0), Vector2(523,154.5), Vector2(563,154.6), Vector2(603,154.6),
	Vector2(643,154.9), Vector2(684,155.3), Vector2(724,155.7), Vector2(764,155.8),
	Vector2(804,155.8), Vector2(844,156.2), Vector2(885,156.5), Vector2(925,156.7),
	Vector2(965,157.0), Vector2(1005,157.0), Vector2(1046,156.5), Vector2(1086,156.1),
	Vector2(1126,156.1), Vector2(1166,156.4), Vector2(1206,156.6), Vector2(1247,156.7),
	Vector2(1287,156.7), Vector2(1327,156.7), Vector2(1367,157.0), Vector2(1407,157.4),
	Vector2(1448,157.4), Vector2(1488,157.2), Vector2(1528,156.9), Vector2(1568,156.7),
	Vector2(1608,156.7), Vector2(1649,156.6), Vector2(1689,156.2), Vector2(1729,155.6),
	Vector2(1769,154.9), Vector2(1810,154.5), Vector2(1850,154.0), Vector2(1890,153.3),
	Vector2(1930,153.0), Vector2(1970,152.7), Vector2(2011,152.7), Vector2(2051,152.6),
	Vector2(2091,152.8), Vector2(2131,153.2), Vector2(2171,153.5), Vector2(2212,153.5),
	Vector2(2252,153.1), Vector2(2292,152.6), Vector2(2332,152.1), Vector2(2372,151.7),
	Vector2(2413,151.7), Vector2(2453,152.3), Vector2(2493,153.1), Vector2(2533,153.9),
	Vector2(2574,154.7), Vector2(2614,155.4), Vector2(2654,155.6), Vector2(2694,155.4),
	Vector2(2734,155.1), Vector2(2775,154.8), Vector2(2815,154.7), Vector2(2855,154.8),
	Vector2(2895,155.1), Vector2(2935,155.4), Vector2(2976,155.7), Vector2(3016,156.0),
	Vector2(3056,156.5), Vector2(3096,157.0), Vector2(3137,157.4), Vector2(3177,157.6),
	Vector2(3217,157.7), Vector2(3257,157.8), Vector2(3297,157.9), Vector2(3338,157.8),
	Vector2(3378,157.7), Vector2(3418,157.7), Vector2(3458,157.5), Vector2(3498,157.3),
	Vector2(3539,157.3), Vector2(3579,157.5), Vector2(3619,157.0), Vector2(3659,156.1),
	Vector2(3699,155.1), Vector2(3740,154.7), Vector2(3780,155.0), Vector2(3820,155.3),
	Vector2(3860,155.3), Vector2(3901,155.1), Vector2(3941,154.5), Vector2(3981,153.5),
	Vector2(4021,152.7), Vector2(4061,152.2), Vector2(4102,151.8), Vector2(4142,151.6),
	Vector2(4182,152.0), Vector2(4222,152.7), Vector2(4262,153.0), Vector2(4303,152.9),
	Vector2(4343,152.5), Vector2(4383,152.0), Vector2(4423,151.5), Vector2(4463,151.2),
	Vector2(4504,151.3), Vector2(4544,151.3), Vector2(4584,150.8), Vector2(4624,149.9),
	Vector2(4665,148.8), Vector2(4705,148.3), Vector2(4745,148.8), Vector2(4785,149.4),
	Vector2(4825,149.7), Vector2(4866,150.0), Vector2(4906,150.5), Vector2(4946,151.0),
	Vector2(4986,151.6), Vector2(5026,152.0), Vector2(5067,151.8), Vector2(5107,151.3),
	Vector2(5147,150.9), Vector2(5187,150.3), Vector2(5228,149.5), Vector2(5268,148.4),
	Vector2(5308,147.4), Vector2(5348,146.6), Vector2(5388,146.1), Vector2(5429,145.9),
	Vector2(5469,146.2), Vector2(5509,146.6), Vector2(5549,146.3), Vector2(5589,145.9),
	Vector2(5630,145.7), Vector2(5670,145.3), Vector2(5710,145.2), Vector2(5750,145.6),
	Vector2(5790,146.2), Vector2(5831,146.7), Vector2(5871,147.0), Vector2(5891,147.3)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[3,6,"ABBEY"], [9,13,"FARM"], [14,20,"VILLAGE"],
	[21,27,"THE LOOP"], [29,35,"AINTREE"], [36,43,"BROOKLANDS"],
	[44,54,"LUFFIELD"], [56,62,"WOODCOTE"], [65,70,"COPSE"],
	[77,79,"MAGGOTTS"], [80,93,"BECKETTS"], [95,96,"CHAPEL"],
	[101,109,"STOWE"], [117,120,"VALE"], [121,132,"CLUB"]
]

# The middle of the pit lane from its entry after Stowe to its exit between Abbey and Farm, on the
# same plan as POINTS. OpenStreetMap way 227902927.
const PIT_LANE := [
	Vector2(433.8,266.5), Vector2(397.1,252.1), Vector2(361.4,237.9), Vector2(264.5,201.8), Vector2(254.8,198.2), Vector2(248.7,196),
	Vector2(243.9,194.4), Vector2(237.9,192.8), Vector2(233.5,192), Vector2(106.8,168.4), Vector2(60.7,160.7), Vector2(57,160),
	Vector2(53.6,158.9), Vector2(50.5,157.6), Vector2(48.8,156.8), Vector2(46.3,155.4), Vector2(44,153.9), Vector2(41.5,152),
	Vector2(38.5,149.2), Vector2(36,146.6), Vector2(33.8,144), Vector2(31.9,141.2), Vector2(30,137.7), Vector2(28.1,133.5),
	Vector2(26.9,129.9), Vector2(25.9,126), Vector2(25.1,117), Vector2(24.9,112.8), Vector2(24.7,109.7), Vector2(24.1,91.4),
	Vector2(23.7,80.1), Vector2(23.2,69.4), Vector2(22.6,48), Vector2(21.8,26.8), Vector2(20.8,5.8), Vector2(20.2,-16),
	Vector2(19.4,-37.2), Vector2(18.9,-58.1), Vector2(18.1,-79.9), Vector2(17,-112), Vector2(16.2,-132.7), Vector2(15.5,-155.6),
	Vector2(14.4,-180.8), Vector2(13.8,-202.1), Vector2(12.9,-222.9), Vector2(12.6,-239.7), Vector2(12.9,-246.8), Vector2(13.5,-251.1),
	Vector2(14.6,-255.1), Vector2(15.8,-259.3), Vector2(17.7,-264.1), Vector2(20.1,-268.9), Vector2(22.8,-273.7), Vector2(25.4,-277.5),
	Vector2(28.4,-281.2), Vector2(32.6,-285.6), Vector2(38,-290.8), Vector2(59,-309.9), Vector2(78.2,-327.4), Vector2(137.4,-380.9),
	Vector2(144.7,-387.5), Vector2(153.5,-395.4), Vector2(163.3,-404.2), Vector2(171.1,-411.9), Vector2(176.8,-418.3), Vector2(181.7,-424.2),
	Vector2(186.1,-430.2), Vector2(190.8,-438.2), Vector2(194.6,-445.6), Vector2(198,-453.2), Vector2(201.1,-460.8), Vector2(204.3,-469.1),
	Vector2(203.9,-480.7)
]

const Map := preload("res://src/tracks/silverstone_map.gd")
# Wall colours of the mapped buildings: Northamptonshire stone/cream, silver-grey cladding of the
# Wing and Silverstone Park units, dark architectural glass (Hilton, Museum, Porsche Centre), and
# warm British brick.
const FACADES := [Color("#dcd5c5"),Color("#929da7"),Color("#4b5b69"),Color("#9b5444")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.608,-0.794)
	land_tint = Color("#4d623c")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 20.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends on the Wellington Straight 110 m before Brooklands,
	# Sector 2 ends on the Hangar Straight 50 m after Chapel.
	sector_splits = Vector2(bends[5].x-110.0-LINE,bends[11].y+50.0-LINE)/length_m
	# The pit lane leaves the road after Stowe, cuts inside Vale and Club, runs along the front of the
	# Wing, passes inside Abbey and rejoins before Farm. Beside the garages it lies parallel to the
	# road, where the mapped lane is 12 to 19 m out.
	pit_from = -715.0
	pit_to = 515.0
	pit_taper = 65.0
	# Cars making a stop keep to the inside on the way out of Stowe.
	pit_cross_from = -230.0
	pit_box_from = 40.0
	# The limit starts where the lane straightens after Club and ends past the last box.
	pit_limit_from = 600.0
	pit_limit_to = 950.0
	for point: Vector2 in PIT_LANE: pit_survey.append(point*plan_scale)
	pit_stretches = [Vector2(65,705),Vector2(958,1165)]
	# The profile's mean height, about 153 m, sets the air density.
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber at the sweeping corners: Abbey, Luffield, Copse,
	# Maggotts/Becketts, Stowe and Club.
	apply_banking([
		[bends[0].x,bends[0].y,2.5],
		[bends[6].x,bends[6].y,3.0],
		[bends[8].x,bends[8].y,3.0],
		[bends[9].x,bends[9].y,2.5],
		[bends[12].x,bends[12].y,3.5],
		[bends[14].x,bends[14].y,2.5]
	],45.0)
	# Becketts changes direction twice inside one named bend. Roll the
	# surface through level instead of carrying the same bank to Chapel.
	for i in range(floori(bends[10].x/STEP),ceili(bends[11].y/STEP)):
		var s := i*STEP
		var turn := clampf(turn_ahead(s-35,70)/0.47,-1,1)
		var blend := smoothstep(bends[10].x,bends[10].x+42,s)*(1.0-smoothstep(bends[11].y-45,bends[11].y,s))
		banks[i] = lerpf(banks[i],-turn*deg_to_rad(1.85),blend)
	# The sprint ends after Aintree.
	sprint_finish = bends[4].y+50

func _init() -> void:
	# Combine nearby buildings and fences across the open airfield.
	static_cell_size = 480.0
	# Northamptonshire airfield plateau and surrounding farmland swells baked from EU-DEM 25 m.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 44.0
	upland_rise = 0.0
	upland_reach = Vector2(60.0,240.0)
	upland_seed = 1948
	# Original black-and-white scheme remains on Low through High.
	grass_color = Color("#6a794a")
	verge_color = Color("#738452")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#26292e")

# Outside run-off at Abbey, Village, The Loop, Brooklands, Luffield, Copse, Maggotts/Becketts,
# Stowe, Vale and Club.
# Exposed airfield straights with steel rails between the protected bends.
func tyres_at(s: float) -> bool:
	for bend in bends:
		if s>bend.x-55 and s<bend.y+52: return true
	return false

# Keep shadow casters in short runs through Brooklands and Copse. Road and
# bank strips can share longer draws along the lap without joining opposite
# sides of the airfield into the same bounding box.
func surface_sector(s: float, metres: float, shadows := false) -> Variant:
	return floori(s/metres) if shadows else floori(s/880.0)

# Weathered concrete service aprons along the former airfield. Station
# ranges are estimates, leaving grass between the slabs and racing edge.
func slab_width(s: float, side: float) -> float:
	var first := bends[4].y+80 if side>0 else bends[11].y+125
	var last := bends[5].x-170 if side>0 else bends[12].x-148
	return 4.8*smoothstep(first,first+32,s)*(1.0-smoothstep(last-32,last,s))

func build_edge(s: float, side: float) -> void:
	super.build_edge(s,side)
	var width := slab_width(s,side)
	if width<0.2 or posmod(int(s/STEP),4)!=0: return
	var strip := Vector2(10.8,10.8+width)*side
	_draw_strip(s,s+0.075,strip,strip,0.021,Color("#514f49"),Pavement.APRON,Vector4.ZERO,false,true)

# Alternate vertex colours on exactly the same kerb faces and painted
# boundary layers. Grass, turf, drainage and both gravel depths stay intact.
enum Pigment { RED = 1, GREEN, BLUE, CHARCOAL }

func build_road() -> void:
	super.build_road()
	var palette := PackedVector3Array()
	for tint: Color in [Color("#cc302c"),Color("#13885b"),Color("#1778ab"),Color("#41454c")]:
		palette.append(Vector3(tint.r,tint.g,tint.b))
	for kind in [Pavement.KERB,Pavement.APRON]:
		var mat: ShaderMaterial = pavement_materials[kind]
		mat.set_shader_parameter("ultra_paint",palette)
		mat.set_shader_parameter("use_ultra_paint",true)

func kerb_paint(_stripe: int, paint: Color) -> Color:
	return Color(paint,Pigment.RED/5.0) if paint==curb_dark else paint

func draw_apron_paint(s: float, side: float, near: Vector2, far: Vector2) -> bool:
	var tint := apron_paint(s,Boundary.Ground.PAINT)
	var lip := near.y-near.x<0.7
	var slot := Pigment.GREEN if lip else Pigment.CHARCOAL
	if s>=bends[9].x-16 and s<bends[10].y+12:
		# Maggotts red margin, then blue outside the first Becketts right.
		if lip: slot = Pigment.RED
		elif side<0 and s<bends[10].x+120: slot = Pigment.BLUE
		else: return false
	elif s>=bends[14].x-16 and not lip:
		return false
	_draw_strip(s,s+STEP,near*side,far*side,0.009,Color(tint,slot/5.0),
		Pavement.APRON,Vector4.ZERO,false,true,Vector2(0,1))
	return true

func apron_paint(s: float, ground: int) -> Color:
	if ground==Boundary.Ground.CONCRETE:
		return Color("#918f85").darkened(0.035*posmod(floori(s/8),3))
	return super(s,ground)

func has_outside_runoff(s: float) -> bool:
	for i in [0,2,3,5,6,8,9,10,12,13,14]:
		if s>=bends[i].x-14 and s<=bends[i].y+10: return true
	return false

# Real-life Silverstone mixes wide paved tarmac run-off (Abbey, Village, The Loop, Maggotts,
# Becketts, Vale, Club) with gravel traps on the outside of Brooklands, Luffield, Copse and Stowe.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	if at>=bends[14].y-50 and at<=bends[14].y+12: return false
	for i in [0,2,3,9,10,13,14]:
		if at>=bends[i].x-16 and at<=bends[i].y+12: return true
	return false

# Red-and-white aprons at Maggotts/Becketts and Club, with gravel at the Turn 18 exit.
const APRON_RED := Color("#b8362e")
const APRON_WHITE := Color("#e8e6de")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	if not runoff_paved_at(at): return GRAVEL
	if (at>=bends[9].x-16 and at<=bends[10].y+12) or (at>=bends[14].x-16 and at<=bends[14].y+12):
		return APRON_RED if posmod(floori(at/9.0),2)==0 else APRON_WHITE
	return super.runoff_color_at(s)

# Folded roof along the surveyed Wing footprint. The six mapped sections
# share one continuous track-facing edge, glazing and a dark solar array.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
func build_wing() -> void:
	var trim := detail_surface()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(material(Color.WHITE))
	var silver := Color("#a9b5bf")
	var glass := Color("#293947")
	var heights := [9.0,3.0,1.0,4.0,1.0,3.5,1.0,5.0,1.0,3.5,1.0,2.0,0.5]
	var last: Array[Vector3] = []
	for i in range(heights.size()):
		var t := float(i)/(heights.size()-1)
		var z := lerpf(130.0,-245.0,t)*plan_scale
		var x := lerpf(31.5,20.0,t)*plan_scale
		var base := forest_floor(Vector3(x+13,0,z)).y+17.0
		var front := Vector3(maxf(19.5,x-6.0),base+heights[i],z)
		var rear := Vector3(x+30.0,base+0.8,z)
		var rim := front+Vector3.DOWN*0.95
		var top := Vector3(maxf(23.0,x-1.0),rim.y,z)
		var bottom := Vector3(top.x,base-9.0,z)
		var panel_a := front.lerp(rear,0.32)
		var panel_b := front.lerp(rear,0.90)
		# The ground floor stands behind the pit lane's outer wall and signs; the upper floors reach over it.
		var foot := Vector3(maxf(27.0,x),bottom.y,z)
		while pit_route.nearest(foot.x,z).x<PitRoute.OUTER_WALL+4.0: foot.x += 0.5
		var plinth := Vector3(foot.x,base-20.0,z)
		var tail := Vector3(rear.x,plinth.y,z)
		if i>0:
			# Recessed glazing in five bays per fold, continuous balcony edges
			# and white diagonal bracing below the leading edge of the roof.
			var out := Vector3.LEFT*0.09
			var a: Vector3 = last[4]+out
			var b := bottom+out
			var c := top+out
			var d: Vector3 = last[3]+out
			for bay in 5:
				var u := bay/5.0
				var foot_trim := a.lerp(b,u)
				var head := d.lerp(c,u)
				var width := Vector3.FORWARD*0.26
				Tribune.panel(trim,foot_trim,foot_trim+width,head+width,head,silver)
			for h: float in [0.0,3.6]:
				var sill := Vector3.UP*h+out
				Tribune.panel(trim,a+sill,b+sill,b+sill+Vector3.UP*0.45,a+sill+Vector3.UP*0.45,APRON_WHITE)
			var brace := Vector3.UP*0.55
			var low := a.lerp(b,0.5)+Vector3.UP*4.1+out
			for high: Vector3 in [d+out,c+out]:
				Tribune.panel(trim,low,high,high-brace,low-brace,APRON_WHITE)
			Tribune.panel(st,last[0],front,panel_a,last[5],silver)
			Tribune.panel(st,last[6],panel_b,rear,last[1],silver)
			Tribune.panel(st,last[7],foot,plinth,last[8],Color("#727b82"))
			Tribune.panel(st,last[4],bottom,foot,last[7],silver)
			Tribune.panel(st,last[1],rear,tail,last[9],Color("#7b848e"))
			Tribune.panel(st,top,bottom,bottom+Vector3.BACK*0.45,top+Vector3.BACK*0.45,silver)
			Tribune.panel(st,last[0],front,rim,last[2],Color("#e5e8e8"))
			Tribune.panel(st,last[2],rim,top,last[3],silver)
			Tribune.panel(st,last[3],top,bottom,last[4],glass)
			Tribune.panel(st,last[5],panel_a,panel_b,last[6],Color("#324354"))
		if i==0 or i==heights.size()-1:
			Tribune.panel(st,front,rear,Vector3(rear.x,bottom.y,z),bottom,glass)
			Tribune.panel(st,foot,Vector3(rear.x,bottom.y,z),tail,plinth,silver)
		last = [front,rear,rim,top,bottom,panel_a,panel_b,foot,plinth,tail]
	var wing := MeshInstance3D.new()
	wing.name = "WingRoof"
	wing.mesh = st.commit()
	wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(wing)
	finish_detail(trim,"WingGlazing")

# One unshadowed, vertex-coloured mesh per stretch, with no collision
# objects or per-frame updates. The existing walls own all impacts.
func detail_surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(material(Color.WHITE))
	return st

func finish_detail(st: SurfaceTool, label: String) -> void:
	st.index()
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = st.commit()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ultra_extras.add_child(item)

func distance_plate(st: SurfaceTool, bend: int, side: float, metres: int, blue := false) -> void:
	var s := bends[bend].x-metres
	if side==pit_side and pit_beside(s): return
	var base := verge_floor(s,side*(edge_at(s,side)+2.3))
	var right := across(s).normalized()
	var up := Vector3.UP
	var centre := base+up*0.54
	var navy := Color("#184a84")
	var ink := APRON_WHITE if blue else Color("#202532")
	Tribune.panel(st,base-right,base+right,base+right+up*1.08,base-right+up*1.08,navy if blue else APRON_WHITE)
	var digits := str(metres)
	for i in digits.length():
		var offset := (i-(digits.length()-1)*0.5)*0.54
		for bar: int in DIGITS[digits[i]]:
			var p: Vector2 = SEGMENTS[bar]*0.17
			var at := centre+right*(offset+p.x)+up*p.y-direction(s)*0.035
			var x := right*(0.21 if p.x==0 else 0.046)
			var y := up*(0.046 if p.x==0 else 0.17)
			Tribune.panel(st,at-x-y,at+x-y,at+x+y,at-x+y,ink)

# Follow the same four-metre wall chords as build_barriers. Leave the
# marshal access and the gaps around the pit lane open.
func wall_panels(st: SurfaceTool, start: int, end: int, side: float, tint: Color, accent: Color, pit := false) -> void:
	for s in range(start,end,4):
		var a: Vector3
		var b: Vector3
		if pit:
			a = road(s,PIT_WALL-0.29)
			b = road(s+4,PIT_WALL-0.29)
		else:
			if not barrier_allowed(s,side) or not barrier_allowed(s+4,side) or recovery_gap(s,side): continue
			a = verge_floor(s,side*(wall_at(s,side)-0.1))
			b = verge_floor(s+4,side*(wall_at(s+4,side)-0.1))
		var up := Vector3.UP*0.88
		Tribune.panel(st,a,b,b+up,a+up,tint)
		# Repeating slashes act as visual speed references on the straights.
		if (s-start)%12!=0: continue
		var inset := -across(s+2)*side*0.03
		for u: float in [0.12,0.31,0.50]:
			var lo := a.lerp(b,u)+inset+up*0.13
			var hi := a.lerp(b,u+0.18)+inset+up*0.87
			var width := (b-a)*0.12
			Tribune.panel(st,lo,lo+width,hi+width,hi,accent)

func build_race_weekend() -> void:
	var yellow := Color("#f5bd1b")
	var navy := Color("#1d395c")
	var st := detail_surface()
	wall_panels(st,56,304,1,yellow,APRON_RED,true)
	for m in [150,100,50]: distance_plate(st,0,-1,m)
	finish_detail(st,"HamiltonStraightBoards")
	st = detail_surface()
	distance_plate(st,5,1,200)
	wall_panels(st,1420,1660,1,Color("#71344b"),APRON_WHITE)
	finish_detail(st,"WellingtonBoards")
	st = detail_surface()
	wall_panels(st,2640,2960,1,yellow,APRON_RED)
	for m in [150,100,50]: distance_plate(st,8,-1,m)
	finish_detail(st,"CopseBoards")
	st = detail_surface()
	wall_panels(st,3312,3536,1,navy,APRON_WHITE)
	wall_panels(st,3636,3756,-1,APRON_RED,APRON_WHITE)
	finish_detail(st,"EssesBoards")
	st = detail_surface()
	for side: float in [-1,1]:
		wall_panels(st,4260,4480,side,Color("#167252"),APRON_WHITE)
		wall_panels(st,4620,4920,side,Color("#138899"),APRON_WHITE)
	for m in [150,100,50]: distance_plate(st,12,1,m,true)
	finish_detail(st,"HangarBoards")
	st = detail_surface()
	wall_panels(st,5180,5448,1,Color("#20242e"),APRON_WHITE)
	wall_panels(st,5540,5720,-1,navy,APRON_WHITE)
	finish_detail(st,"ValeClubBoards")

func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	build_wing()
	# Enclosed 80 m walkway between the Hilton and the Wing, past the grid gantry.
	var centre := road(LINE+58.0,-3.0)+Vector3.UP*12.0
	for part: Array in [[0.0,3.3,Color("#243744")],[1.85,0.45,APRON_WHITE],[-1.85,0.45,STAND_BLUE]]:
		scenery.add_box(Vector3(80.0,part[1],4.2),Transform3D(Basis.IDENTITY,centre+Vector3.UP*part[0]),paint,flat_shade,false,part[2])
	for k in range(-9,10):
		scenery.add_box(Vector3(0.22,3.55,4.35),Transform3D(Basis.IDENTITY,centre+Vector3.RIGHT*k*4.0),paint,flat_shade,false,Color("#909ba3"))
	# Race Control / BRDC Timing Tower overlooking the pit exit and Abbey approach.
	var ts := wrapf(LINE+195.0,0.0,length_m)
	var tf := forest_floor(road(ts,34.0))
	if clear_of_road(tf,22.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.5,14.0,7.5),Transform3D(tb,tf+Vector3.UP*7.0),paint,shade,true,Color("#e2dfd6"))
		scenery.add_box(Vector3(10.0,3.6,10.0),Transform3D(tb,tf+Vector3.UP*15.2),paint,shade,false,Color("#394854"))
		scenery.add_box(Vector3(10.4,0.6,10.4),Transform3D(tb,tf+Vector3.UP*17.3),paint,shade,false,STAND_BLUE)
		scenery.add_box(Vector3(7.9,0.7,7.9),Transform3D(tb,tf+Vector3.UP*9.8),paint,flat_shade,false,APRON_RED)
		landmark_spots.append(tf)
	# Overhead pedestrian / sponsor bridges across the Wellington Straight, Hangar Straight and
	# approaching Club.
	for site: Array in [
		[(bends[4].y+bends[5].x)*0.5,STAND_BLUE,APRON_WHITE],
		[(bends[11].y+bends[12].x)*0.5,Color("#333a42"),APRON_RED],
		[bends[14].x-45.0,STAND_BLUE,APRON_RED]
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
		var deck_y := mid.y+6.8
		var half_span := BARRIER+2.5
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		pavement_profile.spans.append(Vector2(bs,1.3))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_shade,false,stripe_c)

func build_scenery() -> void:
	build_start_bridge("S I L V E R S T O N E")
	build_corner_boards(BENDS,[2,3,5,12,13])
	build_buildings(Map.FOOTPRINTS.filter(off_stands),FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the Hamilton Straight and grandstands opposite on the left.
	build_pit_garages(Color("#3d4f86"))
	var stand := Tribune.new(STAND_BLUE)
	# Hamilton Straight B fills the ground between the Hilton and Abbey A.
	stand.build(self,"HamiltonStraight",LINE+80.0,LINE+161.0,-20.0,17.0,0.0,STAND_BLUE)
	build_stands(stand.mat)
	landmark_spots.append(forest_floor(road(LINE+4930.0,-59.0)))
	build_landmarks()
	build_race_weekend()
	build_farmland()
	build_dressing()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	# The woods follow the map (mapped_tree_chance()), not the count.
	tree_mix = {"broadleaf":0.82,"conifer":0.18}
	build_forest(rng,490)

# Whether a mapped building keeps off every mapped stand. The two that do not are left out: the old
# Jim Clark stand, which the 2027 ticket map no longer shows, and a low building under Woodcote A.
func off_stands(footprint: Array) -> bool:
	var outline := plan_outline(footprint[3])
	for stand: Array in Map.STANDS:
		if not Geometry2D.intersect_polygons(outline,plan_outline(stand[2])).is_empty(): return false
	return true

# Stands newer than the map, placed by eye from the 2027 ticket map, which is not to scale: [name,
# covered, sections] as in Map.STAND_BANKS. In lap metres from the start line: the Landostand
# 4790-5070 on the left, 46 m out and 26 m deep, which replaced the mapped Stowe stands; The Loop
# 830-890 on the right, along the link from Village; Hangar 4340-4420 on the right, 40 m out; Village
# A 690-760 on the left, before Village B; Woodcote C 2475-2530 on the left, between Woodcote B and
# the National Pit Straight stand; Club C 5668-5725 on the left, in the gap between Club B and
# Hamilton Straight A.
const STAND_SITES := [
	["Landostand",false,[[709,154,734,152],[710,175,736,173],[712,196,737,195],[712,218,738,218],
		[711,243,736,246],[705,269,730,276],[695,296,717,308],[678,320,697,337],
		[656,340,671,360],[631,354,641,377],[606,362,613,387],[576,367,577,392],
		[544,362,537,387],[519,353,508,376],[499,343,487,366]]],
	["The Loop",false,[[332,-601,323,-590],[310,-618,301,-606],[288,-634,280,-623]]],
	["Hangar",false,[[574,-199,562,-197],[571,-218,559,-216],[568,-238,556,-236],[565,-257,553,-255],[562,-277,550,-275]]],
	["Village A",false,[[192,-608,179,-611],[200,-640,187,-643],[208,-672,195,-675]]],
	["Woodcote C",true,[[-491,-995,-507,-1004],[-476,-1021,-490,-1032],[-468,-1033,-482,-1044]]],
	["Club C",true,[[-23,237,-37,243],[-32,211,-46,213],[-34,188,-49,189],[-35,167,-50,168]]],
]
const Terraces := preload("res://src/tracks/terrace_batch.gd")

# Every mapped and placed stand in one terrace batch, sharing the Hamilton Straight stand's crowd
# atlas, so all of them cost a single draw call. Each stand also reserves its ground, keeps
# buildings and trees off it, and gives the crowd sound a spot between it and the road.
func build_stands(atlas: Material) -> void:
	var stands := Terraces.new(self,atlas,STAND_BLUE)
	for item: Array in Map.STAND_BANKS+STAND_SITES+Map.STANDING_BANKS:
		var sections: Array = item.back()
		if item.size()==3: stands.bank(sections,item[1])
		else: standing_steps(stands.surface,sections)
		var outline := PackedVector2Array()
		for p: Array in sections: outline.append(Vector2(p[0],p[1])*plan_scale)
		for k in range(sections.size()-1,-1,-1):
			outline.append(Vector2(sections[k][2],sections[k][3])*plan_scale)
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for point in outline: bounds = bounds.expand(point)
		building_outlines.append(outline)
		building_rects.append(bounds)
		taken_ground.append(bounds)
		var front := (outline[0]+outline[sections.size()-1])*0.5
		var nearest := centres[0]
		for centre in centres:
			if Vector2(centre.x,centre.z).distance_squared_to(front)<Vector2(nearest.x,nearest.z).distance_squared_to(front):
				nearest = centre
		var middle := bounds.get_center()
		crowd_spots.append(nearest.lerp(Vector3(middle.x,nearest.y,middle.y),0.5)+Vector3.UP*4.0)
	stands.finish("MappedStands")

# A standing terrace's shallow concrete steps, low enough for the stand behind to see over.
const STANDING_STEPS := 6
func standing_steps(surface: SurfaceTool, sections: Array) -> void:
	for i in range(sections.size()-1):
		for k in range(STANDING_STEPS):
			var foot := standing_point(sections,i,0.0,k,0.0)
			var foot_next := standing_point(sections,i,1.0,k,0.0)
			var riser := Vector3.UP*(1.0 if k==0 else 0.2)
			Tribune.panel(surface,foot-riser,foot_next-riser,foot_next,foot,Color("#8b8d8c"))
			Tribune.panel(surface,foot,foot_next,standing_point(sections,i,1.0,k,1.0),standing_point(sections,i,0.0,k,1.0),
				Tribune.CONCRETE if k%2==0 else Color("#a9aba8"))

# The point along (0 to 1) bay i of a standing terrace and deep (0 to 1) into its step k.
func standing_point(sections: Array, i: int, along: float, k: int, deep: float) -> Vector3:
	var a: Array = sections[i]
	var b: Array = sections[i+1]
	var front := forest_floor(plan_point(Vector2(a[0],a[1]))).lerp(forest_floor(plan_point(Vector2(b[0],b[1]))),along)
	var rear := forest_floor(plan_point(Vector2(a[2],a[3]))).lerp(forest_floor(plan_point(Vector2(b[2],b[3]))),along)
	return front.lerp(rear,(k+deep)/STANDING_STEPS)+Vector3.UP*(0.15+k*0.2)

# Race-weekend dressing: the fans' ground (silverstone_fans.gd), the mapped car parks, walls with
# boards down the straights, and crowds before the braking zones. Mapped OSM buildings replace
# generic infield and village clutter.
const Dressing := preload("res://src/tracks/dressing.gd")
const Fans := preload("res://src/tracks/silverstone_fans.gd")
var fans: Fans
func build_dressing() -> void:
	gather_boxes(self)
	fans = Fans.new(self)
	var dressing := fans
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1951
	dressing.build_fans(rng)
	build_car_parks(dressing,rng)
	dressing.wall_straights()
	# Crowds along both sides on the way into each bend.
	for i in range(1,bends.size()):
		for side: float in [-1.0,1.0]:
			var from := maxf(bends[i-1].y+20.0,bends[i].x-150.0)
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,spectator_ground)

const STAND_BLUE := Color("#465b88")

# Car parks filled with cars, in square bays that lie wholly inside the mapped outlines, the ones
# nearest the road first.
const BAY := 28.0
const MOST_BAYS := 140
func build_car_parks(dressing: Dressing, rng: RandomNumberGenerator) -> void:
	var bays := []
	for item: Array in Map.CAR_PARKS:
		var outline := plan_outline(item)
		var along := longest_side(outline)
		var box := turned_box(outline,along)
		var v := box.position.y+BAY*0.5
		while v<=box.end.y-BAY*0.5:
			var u := box.position.x+BAY*0.5
			while u<=box.end.x-BAY*0.5:
				var at := turned_point(Vector2(u,v),along)
				u += BAY
				if not bay_inside(outline,at,along) or not on_ground(at,BAY): continue
				var here := Vector3(at.x,0,at.y)
				if not clear_of_road(here,36.0) or in_pits(here,BAY*0.5) or in_building(at,BAY*0.6): continue
				var distance := INF
				for i in range(0,centres.size()-1,10): distance = minf(distance,at.distance_squared_to(flat(centres[i])))
				bays.append([distance,at,along])
			v += BAY
	bays.sort_custom(func(a: Array,b: Array) -> bool: return a[0]<b[0])
	var built := 0
	for bay: Array in bays:
		if built>=MOST_BAYS: break
		var at: Vector2 = bay[1]
		var along: Vector2 = bay[2]
		var place := Transform3D(Basis(Vector3(-along.y,0,along.x),Vector3.UP,Vector3(-along.x,0,-along.y)),forest_floor(Vector3(at.x,0,at.y)))
		if not dressing.room_for(place.origin,Vector2(13,13),place.basis): continue
		dressing.claim(place,Vector2(13,13))
		dressing.parking(place,rng)
		built += 1

# Whether a bay's corners and the middles of its sides all lie inside the outline.
func bay_inside(outline: PackedVector2Array, at: Vector2, along: Vector2) -> bool:
	for x in [-0.5,0.0,0.5]:
		for y in [-0.5,0.0,0.5]:
			if not Geometry2D.is_point_in_polygon(at+turned_point(Vector2(x,y)*BAY,along),outline): return false
	return true

# A mapped outline, listed as x,y pairs in plan metres, on the game's ground.
func plan_outline(flat_points: Array) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[i],flat_points[i+1])*plan_scale)
	return outline

# The direction of an outline's longest side.
func longest_side(outline: PackedVector2Array) -> Vector2:
	var longest := Vector2.RIGHT*0.001
	for i in range(outline.size()):
		var edge := outline[(i+1)%outline.size()]-outline[i]
		if edge.length_squared()>longest.length_squared(): longest = edge
	return longest.normalized()

# A point u metres along the direction and v metres across it, on the ground.
func turned_point(uv: Vector2, along: Vector2) -> Vector2:
	return along*uv.x+Vector2(-along.y,along.x)*uv.y

# The box round an outline, measured along the direction and across it.
func turned_box(outline: PackedVector2Array, along: Vector2) -> Rect2:
	var aside := Vector2(-along.y,along.x)
	var box := Rect2(Vector2(outline[0].dot(along),outline[0].dot(aside)),Vector2.ZERO)
	for point in outline: box = box.expand(Vector2(point.dot(along),point.dot(aside)))
	return box

# Whether a point lies on the terrain, margin metres in from its edge.
func on_ground(at: Vector2, margin: float) -> bool:
	return absf(at.x-ground_centre.x)<ground_size.x*0.5-margin and absf(at.y-ground_centre.z)<ground_size.z*0.5-margin

# What the map says of each LAND_CELL-metre square of the terrain.
enum Land { OPEN, USED, WOOD, SCRUB, HEDGE, TREE }
const LAND_CELL := 3.0
var land := PackedByteArray()
var land_columns := 0
var land_rows := 0

func land_corner() -> Vector2:
	return Vector2(ground_centre.x-ground_size.x*0.5,ground_centre.z-ground_size.z*0.5)

func land_at(at: Vector2) -> int:
	if land.is_empty(): map_land()
	var cell := ((at-land_corner())/LAND_CELL).floor()
	if cell.x<0 or cell.y<0 or cell.x>=land_columns or cell.y>=land_rows: return Land.OPEN
	return land[int(cell.y)*land_columns+int(cell.x)]

# Later kinds go over earlier ones. Car parks and campsites are USED.
func map_land() -> void:
	land_columns = floori(ground_size.x/LAND_CELL)
	land_rows = floori(ground_size.z/LAND_CELL)
	land.resize(land_columns*land_rows)
	land.fill(Land.OPEN)
	for item: Array in Map.CAR_PARKS+Map.CAMPS: fill_land(plan_outline(item),Land.USED)
	for wood: Array in Map.WOODS: fill_land(plan_outline(wood[1]),Land.SCRUB if wood[0]=="scrub" else Land.WOOD)
	for hedge: Array in Map.HEDGES:
		var line := plan_outline(hedge)
		for i in range(line.size()-1):
			var steps := maxi(1,ceili(line[i].distance_to(line[i+1])/LAND_CELL))
			for k in range(steps+1): mark_land(line[i].lerp(line[i+1],float(k)/steps),Land.HEDGE)
	for i in range(0,Map.TREES.size(),2): mark_land(Vector2(Map.TREES[i],Map.TREES[i+1])*plan_scale,Land.TREE)

# Marks the squares whose middles lie in an outline, row by row between its crossings.
func fill_land(outline: PackedVector2Array, kind: Land) -> void:
	var corner := land_corner()
	var low := INF
	var high := -INF
	for point in outline:
		low = minf(low,point.y)
		high = maxf(high,point.y)
	for row in range(maxi(0,floori((low-corner.y)/LAND_CELL)),mini(land_rows-1,floori((high-corner.y)/LAND_CELL))+1):
		var crossings := row_crossings(outline,corner.y+(row+0.5)*LAND_CELL)
		for k in range(0,crossings.size()-1,2):
			var from := maxi(0,ceili((crossings[k]-corner.x)/LAND_CELL-0.5))
			var to := mini(land_columns-1,floori((crossings[k+1]-corner.x)/LAND_CELL-0.5))
			for column in range(from,to+1): land[row*land_columns+column] = kind

# Where an outline crosses the line y, as x values in order; the inside lies between each pair.
func row_crossings(outline: PackedVector2Array, y: float) -> PackedFloat32Array:
	var crossings := PackedFloat32Array()
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		if (a.y>y)!=(b.y>y): crossings.append(a.x+(b.x-a.x)*(y-a.y)/(b.y-a.y))
	crossings.sort()
	return crossings

# Marks the square a point lies in and the eight round it.
func mark_land(at: Vector2, kind: Land) -> void:
	var cell := Vector2i(((at-land_corner())/LAND_CELL).floor())
	for z in range(maxi(0,cell.y-1),mini(land_rows-1,cell.y+1)+1):
		for x in range(maxi(0,cell.x-1),mini(land_columns-1,cell.x+1)+1): land[z*land_columns+x] = kind

# How likely a tree and a bush are at a ground point, for woodland.gd.
func mapped_tree_chance(at: Vector2) -> Vector2:
	match land_at(at):
		Land.WOOD: return Vector2(0.85,0.12)
		Land.SCRUB: return Vector2(0.12,0.6)
		Land.HEDGE: return Vector2(0.1,0.75)
		Land.TREE: return Vector2(0.9,0.0)
	return Vector2.ZERO

# The mapped farmland, drilled with wheat and rapeseed in turn, the meadows cut for hay with round
# bales, and the fans' campsites.
const CROPS := {"wheat":[Color("#c9a447"),Color("#b38e3a")],"rape":[Color("#d6c23c"),Color("#c4ae31")],
	"hay":[Color("#b9a66a"),Color("#a39058")]}
const CANVAS := [Color("#2e6aa8"),Color("#d24a3a"),Color("#3d8a5a"),Color("#f2a33a"),Color("#f1ece1"),Color("#6a4c93")]
# Fields and campsites keep this many metres from the centreline.
const FIELD_CLEARANCE := 30.0
# A drilled strip's width and the length of each of its pieces, in metres.
const STRIP := Vector2(4.0,10.0)

func build_farmland() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1950
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material(Color.WHITE))
	var farmed := 0
	for field: Array in Map.FIELDS:
		var outline := plan_outline(field[1])
		if field[0]=="meadow":
			drill_field(surface,outline,CROPS.hay)
			lay_bales(outline,rng)
		else:
			drill_field(surface,outline,CROPS.wheat if farmed%2==0 else CROPS.rape)
			farmed += 1
	var item := MeshInstance3D.new()
	item.name = "Fields"
	item.mesh = surface.commit()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(item)
	for camp: Array in Map.CAMPS:
		var outline := plan_outline(camp)
		var along := longest_side(outline)
		var box := turned_box(outline,along)
		var v := box.position.y+45.0
		while v<box.end.y+45.0:
			var u := box.position.x+70.0
			while u<box.end.x+70.0:
				var at := turned_point(Vector2(u,v),along)
				lay_campsite(Transform3D(Basis(Vector3(-along.y,0,along.x),Vector3.UP,Vector3(-along.x,0,-along.y)),Vector3(at.x,0,at.y)),outline,rng)
				u += 140.0
			v += 90.0

# Whether a ground point keeps clear of the pit lane where it cuts inside the bends.
func clear_of_pit_route(at: Vector2) -> bool:
	return pit_route.nearest(at.x,at.y).x>=PitRoute.LEVEL+4.0

# Whether part of a field may lie at a ground point.
func field_ground(at: Vector2) -> bool:
	return on_ground(at,8.0) and land_at(at) in [Land.OPEN,Land.HEDGE] and clear_of_road(Vector3(at.x,0,at.y),FIELD_CLEARANCE) and clear_of_pit_route(at) and not in_building(at,4.0) and not Fans.on_fan_ground(at/plan_scale)

# Rows in two tones along a field's longest side, cut off at its outline and laid over the ground
# in short pieces that follow it.
func drill_field(surface: SurfaceTool, outline: PackedVector2Array, tones: Array) -> void:
	var along := longest_side(outline)
	var turned := PackedVector2Array()
	for point in outline: turned.append(Vector2(point.dot(along),point.dot(Vector2(-along.y,along.x))))
	var box := turned_box(outline,along)
	for strip in range(ceili(box.size.y/STRIP.x)):
		var v := box.position.y+strip*STRIP.x
		surface.set_color(tones[strip%2])
		var crossings := row_crossings(turned,v+STRIP.x*0.5)
		for k in range(0,crossings.size()-1,2):
			var u := crossings[k]
			while u<crossings[k+1]-0.5:
				var next := minf(u+STRIP.y,crossings[k+1])
				if field_ground(turned_point(Vector2((u+next)*0.5,v+STRIP.x*0.5),along)):
					var corners: Array[Vector3] = []
					for uv: Vector2 in [Vector2(u,v),Vector2(next,v),Vector2(u,v+STRIP.x),Vector2(next,v+STRIP.x)]:
						var at := turned_point(uv,along)
						corners.append(forest_floor(Vector3(at.x,0,at.y))+Vector3.UP*0.22)
					add_quad(surface,corners[0],corners[1],corners[2],corners[3])
				u = next

# Round bales of straw left lying across a cut field, about one for every BALE_GROUND square metres.
const BALE_GROUND := 450.0
func lay_bales(outline: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var bale := CylinderMesh.new()
	bale.top_radius = 0.8
	bale.bottom_radius = 0.8
	bale.height = 1.3
	bale.radial_segments = 10
	bale.rings = 1
	var straw := material(Color.WHITE)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	for k in range(int(bounds.get_area()/BALE_GROUND)):
		var at := bounds.position+Vector2(rng.randf(),rng.randf())*bounds.size
		if not Geometry2D.is_point_in_polygon(at,outline) or not field_ground(at): continue
		var foot := forest_floor(Vector3(at.x,0,at.y))
		var roll := Basis(Vector3.UP,rng.randf_range(0,TAU))*Basis(Vector3.RIGHT,PI*0.5)
		var tone := rng.randf_range(0.9,1.05)
		scenery.add(bale,Transform3D(roll,foot+Vector3.UP*0.78),straw,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
			Color("#d9bb67")*Color(tone,tone,tone),0.0,-1.0,true)

# A fans' campsite: rows of ridge tents, caravans with a car beside each and flags on poles,
# either side of a grass track down the middle, wherever they fall inside the mapped outline.
func lay_campsite(spot: Transform3D, outline: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var look := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var a := -38.0
	while a<=38.0:
		if absf(a)<5.0:
			a += 9.0
			continue
		var b := -62.0
		while b<=62.0:
			var local := Vector3(a+rng.randf_range(-1.2,1.2),0,b+rng.randf_range(-1.2,1.2))
			b += rng.randf_range(7.0,9.5)
			var foot := forest_floor(spot*local)
			if not Geometry2D.is_point_in_polygon(flat(foot),outline) or not camp_ground(flat(foot)): continue
			var turn := spot.basis*Basis(Vector3.UP,rng.randf_range(-0.25,0.25)+(PI*0.5 if rng.randf()<0.3 else 0.0))
			var roll := rng.randf()
			if roll<0.28:
				var body := Color("#f1ede2") if rng.randf()<0.7 else Color("#e3dccb")
				scenery.add_box(Vector3(2.4,2.4,6.2),Transform3D(turn,foot+Vector3.UP*1.45),look,shade,true,body)
				scenery.add_box(Vector3(2.45,0.3,6.25),Transform3D(turn,foot+Vector3.UP*1.2),look,shade,false,CANVAS[rng.randi_range(0,CANVAS.size()-1)])
				var car: Color = [Color("#3b3b3f"),Color("#9aa3ab"),Color("#2f5d9c"),Color("#a8322a")][rng.randi_range(0,3)]
				scenery.add_box(Vector3(1.8,1.4,4.3),Transform3D(turn,foot+turn*Vector3(2.6,0,-0.8)+Vector3.UP*0.7),look,shade,true,car)
			elif roll<0.85:
				# A ridge tent: a square-section box turned on its edge, half sunk in the grass.
				var tent := turn*Basis(Vector3.BACK,PI*0.25)
				var size := rng.randf_range(1.5,2.0)
				scenery.add_box(Vector3(size,size,rng.randf_range(2.4,3.4)),Transform3D(tent,foot+Vector3.UP*0.12),look,shade,false,
					CANVAS[rng.randi_range(0,CANVAS.size()-1)],true)
			if rng.randf()<0.06:
				scenery.add_box(Vector3(0.08,6.5,0.08),Transform3D(Basis.IDENTITY,foot+turn*Vector3(-1.8,0,0)+Vector3.UP*3.25),look,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color("#cfd3d4"),true)
				scenery.add_box(Vector3(0.05,1.0,1.6),Transform3D(turn,foot+turn*Vector3(-1.8,0,0.8)+Vector3.UP*5.9),look,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,CANVAS[rng.randi_range(0,CANVAS.size()-1)],true)
		a += 9.0

func camp_ground(at: Vector2) -> bool:
	return on_ground(at,8.0) and land_at(at)==Land.USED and clear_of_road(Vector3(at.x,0,at.y),FIELD_CLEARANCE) and clear_of_pit_route(at) and not in_building(at,4.0)

# Trees keep off buildings, the fans' ground and the standing crowds.
func tree_allowed(location: Vector3) -> bool:
	var at := flat(location)
	return not in_building(at,4.0) and not Fans.on_fan_ground(at/plan_scale) and not Dressing.in_crowd(fans.slopes,at)

# Whether spectators may stand at a ground point: clear of buildings, stands and anything growing.
func spectator_ground(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and land_at(flat(location)) in [Land.OPEN,Land.USED]

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Level farmland and hedgerows all round.
	return [[0,360,"hills",0.5,0.5]]
