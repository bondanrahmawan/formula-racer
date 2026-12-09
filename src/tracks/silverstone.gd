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

const Map := preload("res://src/tracks/silverstone_map.gd")
# Wall colours of the mapped buildings: Northamptonshire stone/cream, silver-grey cladding of the
# Wing and Silverstone Park units, dark architectural glass (Hilton, Museum, Porsche Centre), and
# warm British brick.
const FACADES := [Color("#dcd5c5"),Color("#bfc6cc"),Color("#4b5b69"),Color("#9b5444")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.608,-0.794)
	land_tint = Color("#4d623c")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 20.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends on the Wellington Straight 110 m before Brooklands,
	# Sector 2 ends on the Hangar Straight 50 m after Chapel.
	sector_splits = Vector2(bends[5].x-110.0-LINE,bends[11].y+50.0-LINE)/length_m
	pit_from = -190.0
	pit_to = 230.0
	pit_box_from = -90.0
	# The profile's mean height, about 153 m, sets the air density.
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber at the signature sweeping corners: Abbey, Luffield, Copse,
	# Maggotts/Becketts, Stowe and Club.
	apply_banking([
		[bends[0].x,bends[0].y,2.5],
		[bends[6].x,bends[6].y,3.0],
		[bends[8].x,bends[8].y,3.0],
		[bends[9].x,bends[9].y,2.5],
		[bends[10].x,bends[10].y,3.0],
		[bends[12].x,bends[12].y,3.5],
		[bends[14].x,bends[14].y,2.5]
	],45.0)
	# The sprint ends after Aintree.
	sprint_finish = bends[4].y+50

func _init() -> void:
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
	# Authentic British airfield grass and Silverstone's iconic black-and-white kerbs.
	grass_color = Color("#6c8248")
	verge_color = Color("#748a4f")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#26292e")

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	apply_dem_hills()

# Blends the surrounding terrain (beyond 55 m from any part of the road) into the real-world
# EU-DEM 25 m Northamptonshire heightfield from silverstone_map.gd, preserving road clearance.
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
				var lim := p.y+maxf(0.0,d-clearance)*terrain_clearance_grade-0.35
				if lim<ceiling[k]: ceiling[k] = lim
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var w := smoothstep(55.0,165.0,road_dist[k])
			if w<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var dem_y := sample_dem(at/plan_scale)
			var blended := lerpf(hill_heights[k],dem_y,w)
			hill_heights[k] = minf(blended,ceiling[k])

func sample_dem(plan_pos: Vector2) -> float:
	var uv := (plan_pos-Map.DEM_ORIGIN)/Map.DEM_STEP
	var x := clampi(floori(uv.x),0,Map.DEM_COLS-2)
	var z := clampi(floori(uv.y),0,Map.DEM_ROWS-2)
	var fx := clampf(uv.x-x,0.0,1.0)
	var fz := clampf(uv.y-z,0.0,1.0)
	var a: float = Map.DEM_HEIGHTS[z*Map.DEM_COLS+x]
	var b: float = Map.DEM_HEIGHTS[z*Map.DEM_COLS+x+1]
	var c: float = Map.DEM_HEIGHTS[(z+1)*Map.DEM_COLS+x]
	var d: float = Map.DEM_HEIGHTS[(z+1)*Map.DEM_COLS+x+1]
	return lerpf(lerpf(a,b,fx),lerpf(c,d,fx),fz)

# Outside run-off at Abbey, Village, The Loop, Brooklands, Luffield, Copse, Maggotts/Becketts,
# Stowe, Vale and Club.
func has_outside_runoff(s: float) -> bool:
	for i in [0,2,3,5,6,8,9,10,12,13,14]:
		if s>=bends[i].x-14 and s<=bends[i].y+10: return true
	return false

# Real-life Silverstone mixes wide paved tarmac run-off (Abbey, Village, The Loop, Maggotts,
# Becketts, Vale, Club) with gravel traps on the outside of Brooklands, Luffield, Copse and Stowe.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0,2,3,9,10,13,14]:
		if at>=bends[i].x-16 and at<=bends[i].y+12: return true
	return false

# Signature red-and-white painted tarmac aprons along Maggotts/Becketts and Club.
const APRON_RED := Color("#b8362e")
const APRON_WHITE := Color("#e8e6de")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	if (at>=bends[9].x-16 and at<=bends[10].y+12) or (at>=bends[14].x-16 and at<=bends[14].y+12):
		return APRON_RED if posmod(floori(at/9.0),2)==0 else APRON_WHITE
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+240 or s>length_m-260 or in_landmark_zone(s,side)

# Batched signature Silverstone landmarks (zero extra draw calls via SceneryBatch):
# - Silverstone Wing angled cantilever roof fins along the Hamilton Straight
# - BRDC / Race Control tower beside pit exit
# - Airfield hangar and control tower approaching Stowe
# - Overhead pedestrian / sponsor bridges across Wellington Straight, Hangar Straight and Club
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Silverstone Wing: angled silver-slate cantilevered roof blades above the Wing pit complex.
	for k in range(5):
		var ws := wrapf(LINE-95.0+k*64.0,0.0,length_m)
		var base := forest_floor(road(ws,40.0))
		var along := direction(ws)
		along.y = 0.0
		along = along.normalized()
		var right := across(ws)
		var basis := Basis(right,Vector3.UP,-along)
		var tilt := basis*Basis(Vector3.BACK,-0.16 if k%2==0 else 0.12)
		scenery.add_box(Vector3(34.0,1.2,52.0),Transform3D(tilt,base+Vector3.UP*16.8),paint,shade,false,Color("#cfd5da"))
		scenery.add_box(Vector3(35.0,0.55,2.2),Transform3D(tilt,base+Vector3.UP*17.5+along*25.0),paint,flat_shade,false,APRON_RED)
	# Race Control / BRDC Timing Tower overlooking the pit exit and Abbey approach.
	var ts := wrapf(LINE+195.0,0.0,length_m)
	var tf := forest_floor(road(ts,34.0))
	if clear_of_road(tf,22.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.5,14.0,7.5),Transform3D(tb,tf+Vector3.UP*7.0),paint,shade,true,Color("#e2dfd6"))
		scenery.add_box(Vector3(10.0,3.6,10.0),Transform3D(tb,tf+Vector3.UP*15.2),paint,shade,false,Color("#394854"))
		scenery.add_box(Vector3(10.4,0.6,10.4),Transform3D(tb,tf+Vector3.UP*17.3),paint,shade,false,STAND_BLUE)
		scenery.add_box(Vector3(7.9,0.7,7.9),Transform3D(tb,tf+Vector3.UP*9.8),paint,flat_shade,false,APRON_RED)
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
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_shade,false,stripe_c)
	# Airfield hangar and old control tower beside the end of the Hangar Straight before Stowe.
	var stowe := bends[12]
	var side := outside_of(stowe)
	var hangar_at := stowe.x-150.0
	var base := forest_floor(road(hangar_at,side*52.0))
	if clear_of_road(base,30.0) and not in_building(flat(base),14.0):
		var vault := CylinderMesh.new()
		vault.top_radius = 14.0
		vault.bottom_radius = 14.0
		vault.height = 48.0
		vault.radial_segments = 18
		vault.rings = 0
		var ahead := direction(hangar_at)
		var flat_ahead := Vector3(ahead.x,0,ahead.z).normalized()
		var h_basis := Basis.looking_at(flat_ahead,Vector3.UP)*Basis(Vector3.RIGHT,PI/2)
		scenery.add(vault,Transform3D(h_basis,base),paint,shade,Color("#a3abaf"))
		var box_basis := Basis(Vector3.UP,atan2(-ahead.x,-ahead.z))
		scenery.add_box(Vector3(20,9,0.6),Transform3D(box_basis,base+Vector3.UP*4.5-flat_ahead*24.2),paint,shade,false,Color("#5f6a70"))
		for k in [-1,0,1]:
			scenery.add_box(Vector3(2.0,0.5,32),Transform3D(box_basis,base+across(hangar_at)*k*4.0+Vector3.UP*(13.9-absf(k)*0.5)),paint,flat_shade,false,Color("#8ea9b0"))
	var tower_at := stowe.x-60.0
	var t_foot := forest_floor(road(tower_at,side*48.0))
	if clear_of_road(t_foot,26.0) and not in_building(flat(t_foot),10.0):
		var tb := Basis(Vector3.UP,atan2(-direction(tower_at).x,-direction(tower_at).z))
		scenery.add_box(Vector3(9,10,9),Transform3D(tb,t_foot+Vector3.UP*5.0),paint,shade,true,Color("#e4e1d6"))
		scenery.add_box(Vector3(10,3.4,10),Transform3D(tb,t_foot+Vector3.UP*11.7),paint,shade,false,Color("#6fa3bd"))
	landmark_zones.append(Vector3(hangar_at-40.0,tower_at+25.0,side))

func build_scenery() -> void:
	build_start_bridge("S I L V E R S T O N E")
	build_corner_boards(BENDS,[2,3,5,12,13])
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the Hamilton Straight and grandstands opposite on the left.
	build_pit_garages(Color("#3d4f86"))
	for section in range(5):
		var s := LINE-80.0+section*30.0
		if not in_building(flat(verge_floor(s,-18.0)),8.0):
			grandstand(s,-18,27.5,5,STAND_BLUE if section%2==0 else Color("#f1f1ec"),true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# A covered stand on the outside of Luffield.
	var corner := bends[6]
	var middle := (corner.x+corner.y)*0.5
	var outside := outside_of(corner)
	if not in_building(flat(verge_floor(middle,outside*30.0)),8.0):
		grandstand(middle,outside*30,24,5,STAND_BLUE,true,true)
	crowd_spots.append(road(middle,outside*34)+Vector3.UP*3.0)
	build_corner_stands()
	build_landmarks()
	build_farmland()
	build_dressing()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	tree_mix = {"broadleaf":0.82,"conifer":0.18}
	build_forest(rng,700)

# Race-weekend dressing: stands at the major spectator corners, walls with boards down the
# straights, and crowds before the braking zones. Mapped OSM buildings replace generic infield
# and village clutter.
const Dressing := preload("res://src/tracks/dressing.gd")
func build_dressing() -> void:
	for i: int in [0,3,5,12,13]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		var k := 0
		while s<bend.y+10.0:
			var front := verge_floor(s,side*30.0)
			if not in_landmark_zone(s,side) and not in_pits(front,12.0) and clear_of_road(front,26.0) and not in_building(flat(front),8.0) and tree_allowed(verge_floor(s,side*42.0)):
				grandstand(s,side*30.0,27,7 if k%3==1 else 5,STAND_BLUE if k%2==0 else Color("#f1f1ec"),k%3==1,true)
			s += 33.0
			k += 1
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1951
	# Stands behind the walls on the longer straights.
	for straight: Array in dressing.wall_straights():
		var from: float = straight[0]
		var to: float = straight[1]
		var side: float = straight[2]
		if to-from<300.0: continue
		for k in range(5):
			var at := lerpf(from,to,0.5)+(k-2)*34.0
			var front := verge_floor(at,side*28.0)
			if not in_landmark_zone(at,side) and not in_pits(front,12.0) and clear_of_road(front,26.0) and not in_building(flat(front),8.0) and tree_allowed(verge_floor(at,side*42.0)):
				grandstand(at,side*28.0,30,6,STAND_BLUE if k%2==0 else Color("#b8423a"),k==2,true)
		crowd_spots.append(verge_floor(lerpf(from,to,0.5),side*32.0)+Vector3.UP*3.0)
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	# Crowds along both sides on the way into each bend.
	for i in range(1,bends.size()):
		for side: float in [-1.0,1.0]:
			var from := maxf(bends[i-1].y+20.0,bends[i].x-150.0)
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)

const STAND_BLUE := Color("#465b88")

# Grounded stands where the crowds gather: on the outside of Copse, inside the Maggotts and
# Becketts sweeps, and beyond the run-off at Club.
func build_corner_stands() -> void:
	var copse: Vector2 = bends[8]
	for section in range(2):
		var s := copse.x-90.0+section*29.0
		if not in_building(flat(verge_floor(s,outside_of(copse)*38.0)),8.0):
			grandstand(s,outside_of(copse)*38.0,27.5,5,STAND_BLUE,true,true)
	crowd_spots.append(road(copse.x-75.0,outside_of(copse)*44.0)+Vector3.UP*3.0)
	var becketts: Vector2 = bends[10]
	var inside := -outside_of(becketts)
	for section in range(3):
		var s := becketts.x+90.0+section*29.0
		if not in_building(flat(verge_floor(s,inside*40.0)),8.0):
			grandstand(s,inside*40.0,27.5,6,STAND_BLUE,true,true)
	crowd_spots.append(road(becketts.x+120.0,inside*46.0)+Vector3.UP*3.0)
	var club: Vector2 = bends[14]
	for section in range(3):
		var s := (club.x+club.y)*0.5-45.0+section*29.0
		if not in_building(flat(verge_floor(s,outside_of(club)*62.0)),8.0):
			grandstand(s,outside_of(club)*62.0,27.5,5,Color("#f1f1ec"),true,true)

# The farmland round the old airfield: hedged fields of wheat, rapeseed and cut hay with round
# bales, and the fans' campsites of tents and caravans. [share of the lap, side, lane, kind]
const PLOTS := [[0.12,-1.0,80.0,"wheat"],[0.25,1.0,80.0,"rape"],[0.45,1.0,80.0,"hay"],
	[0.55,1.0,80.0,"camp"],[0.75,1.0,80.0,"camp"],[0.81,1.0,120.0,"wheat"],
	[0.88,1.0,80.0,"rape"],[0.93,-1.0,80.0,"hay"]]
# Along the road, then across it.
const PLOT_SIZE := Vector2(140.0,90.0)
const CROPS := {"wheat":[Color("#c9a447"),Color("#b38e3a")],"rape":[Color("#d6c23c"),Color("#c4ae31")],
	"hay":[Color("#b9a66a"),Color("#a39058")]}
const HEDGE := Color("#4b6b34")
const CANVAS := [Color("#2e6aa8"),Color("#d24a3a"),Color("#3d8a5a"),Color("#f2a33a"),Color("#f1ece1"),Color("#6a4c93")]
var plot_spots: Array[Transform3D] = []

func build_farmland() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1950
	var surfaces := {}
	for kind: String in CROPS:
		var pair: Array[SurfaceTool] = []
		for k in 2:
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			pair.append(surface)
		surfaces[kind] = pair
	var look := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for spec: Array in PLOTS:
		var s: float = length_m*float(spec[0])
		var side: float = spec[1]
		var lane: float = spec[2]
		var kind: String = spec[3]
		var ahead := direction(s)
		var along := Vector3(ahead.x,0,ahead.z).normalized()
		var across_plot := Vector3(-along.z,0,along.x)
		var centre := road(s,side*lane)
		# Further out where the plot would come too near another part of the road or a building.
		var placed := false
		for push: float in [0.0,20.0,40.0,70.0,100.0]:
			centre = road(s,side*(lane+push))
			if plot_clear(Transform3D(Basis(across_plot,Vector3.UP,along),centre)):
				placed = true
				break
		if not placed: continue
		var spot := Transform3D(Basis(across_plot,Vector3.UP,along),forest_floor(centre))
		plot_spots.append(spot)
		if CROPS.has(kind):
			# Drilled rows in two tones, laid over the ground in ten-metre pieces.
			var pair: Array = surfaces[kind]
			var strips := int(PLOT_SIZE.y/4.0)
			for strip in range(strips):
				var a := -PLOT_SIZE.y*0.5+strip*4.0
				var surface: SurfaceTool = pair[strip%2]
				for step in range(int(PLOT_SIZE.x/10.0)):
					var b := -PLOT_SIZE.x*0.5+step*10.0
					var corners: Array[Vector3] = []
					for p: Vector2 in [Vector2(a,b),Vector2(a,b+10.0),Vector2(a+4.0,b),Vector2(a+4.0,b+10.0)]:
						corners.append(forest_floor(centre+across_plot*p.x+along*p.y)+Vector3.UP*0.22)
					add_quad(surface,corners[0],corners[1],corners[2],corners[3])
		if kind=="hay": lay_bales(spot,rng)
		if kind=="camp": lay_campsite(spot,rng)
		# A hedge all round, broken by a gate on the side away from the road.
		var half := PLOT_SIZE*0.5
		for edge in range(4):
			var horizontal := edge<2
			var count := int((PLOT_SIZE.x if horizontal else PLOT_SIZE.y)/10.0)
			for k in range(count):
				if edge==1 and k==count/2: continue
				var offset := -(PLOT_SIZE.x if horizontal else PLOT_SIZE.y)*0.5+(k+0.5)*10.0
				var local := Vector3(half.y*(1.0 if edge==1 else -1.0),0,offset) if horizontal else Vector3(offset,0,half.x*(1.0 if edge==3 else -1.0))
				var foot := forest_floor(spot*local)
				var height := rng.randf_range(1.9,2.6)
				var turn := spot.basis if horizontal else spot.basis*Basis(Vector3.UP,PI*0.5)
				var tone := rng.randf_range(0.85,1.08)
				scenery.add_box(Vector3(1.8,height,10.4),Transform3D(turn,foot+Vector3.UP*(height*0.5-0.15)),look,shade,true,HEDGE*Color(tone,tone,tone))
	for kind: String in surfaces:
		for k in 2:
			var surface: SurfaceTool = surfaces[kind][k]
			surface.set_material(material(CROPS[kind][k]))
			var item := MeshInstance3D.new()
			item.name = "Crop%s%d" % [kind.capitalize(),k]
			item.mesh = surface.commit()
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(item)

# Round bales of straw left lying across a cut field.
func lay_bales(spot: Transform3D, rng: RandomNumberGenerator) -> void:
	var bale := CylinderMesh.new()
	bale.top_radius = 0.8
	bale.bottom_radius = 0.8
	bale.height = 1.3
	bale.radial_segments = 10
	bale.rings = 1
	var straw := material(Color.WHITE)
	for k in range(26):
		var local := Vector3(rng.randf_range(-38.0,38.0),0,rng.randf_range(-62.0,62.0))
		var foot := forest_floor(spot*local)
		var roll := spot.basis*Basis(Vector3.UP,rng.randf_range(0,TAU))*Basis(Vector3.RIGHT,PI*0.5)
		var tone := rng.randf_range(0.9,1.05)
		scenery.add(bale,Transform3D(roll,foot+Vector3.UP*0.78),straw,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
			Color("#d9bb67")*Color(tone,tone,tone),0.0,-1.0,true)

# A fans' campsite: rows of ridge tents, caravans with a car beside each and flags on poles,
# either side of a grass track down the middle.
func lay_campsite(spot: Transform3D, rng: RandomNumberGenerator) -> void:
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
			var foot := forest_floor(spot*local)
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
			b += rng.randf_range(7.0,9.5)
		a += 9.0

# Whether every part of a plot, hedge included, keeps PLOT_CLEARANCE metres from the road and
# stays clear of mapped buildings.
const PLOT_CLEARANCE := 30.0
func plot_clear(spot: Transform3D) -> bool:
	for a in range(-3,4):
		for b in range(-5,6):
			var local := Vector3(PLOT_SIZE.y*0.5*a/3.0,0,PLOT_SIZE.x*0.5*b/5.0)
			var p := spot*local
			if not clear_of_road(p,PLOT_CLEARANCE) or in_building(flat(p),10.0): return false
	return true

func tree_allowed(location: Vector3) -> bool:
	if in_building(flat(location),4.0): return false
	for spot: Transform3D in plot_spots:
		var local := spot.affine_inverse()*location
		if absf(local.x)<PLOT_SIZE.y*0.5+6.0 and absf(local.z)<PLOT_SIZE.x*0.5+6.0: return false
	return true

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Level farmland and hedgerows all round.
	return [[0,360,"hills",0.5,0.5]]
