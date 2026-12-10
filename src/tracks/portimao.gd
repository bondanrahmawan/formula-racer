extends "res://src/tracks/mapped_city.gd"

# Portimão, Autódromo Internacional do Algarve: projected longitude/latitude in metres, rotated to
# put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/pt-2008.geojson
# The trace runs clockwise. The game's first point is the start line, which lies 272 m beyond the
# timing line (the race is 272 m short of 66 laps), both located from Formula 1 timing position
# data; the map's own first point lies 21 m back down the start straight.
const LAP_METRES := 4653.0
const POINTS := [
	Vector2(0,0), Vector2(0,-297.32), Vector2(1.14,-372.73), Vector2(3.01,-381.68),
	Vector2(9.88,-388.49), Vector2(21.41,-394.85), Vector2(34.8,-398.71), Vector2(100.5,-423.23),
	Vector2(146.04,-438.68), Vector2(159.96,-438.68), Vector2(169.81,-435.12), Vector2(282.88,-369.97),
	Vector2(287.73,-361.95), Vector2(288.49,-354.44), Vector2(287.42,-347.91), Vector2(283.14,-340.82),
	Vector2(273.77,-335.56), Vector2(192.5,-314.89), Vector2(179.41,-309.2), Vector2(166.95,-299.05),
	Vector2(161.91,-292.18), Vector2(154.77,-280.36), Vector2(150.16,-259.47), Vector2(147.65,244.08),
	Vector2(148.47,266.9), Vector2(155,276.8), Vector2(164.37,279.76), Vector2(175.04,277.31),
	Vector2(183.06,270.03), Vector2(189.73,252.52), Vector2(243.94,120.3), Vector2(253.83,93.65),
	Vector2(259.43,61.11), Vector2(259.35,37.35), Vector2(256.35,15.04), Vector2(226.28,-132.7),
	Vector2(226.93,-147.92), Vector2(233.06,-162.93), Vector2(241.85,-175.07), Vector2(258.31,-187.88),
	Vector2(327.99,-234.29), Vector2(336.54,-235.15), Vector2(345.62,-234.02), Vector2(357.96,-227.64),
	Vector2(366.38,-217.31), Vector2(368.96,-206.83), Vector2(327.85,86.14), Vector2(326.73,99.48),
	Vector2(328.7,117.08), Vector2(331.38,131.3), Vector2(341.23,151.31), Vector2(357.63,171.61),
	Vector2(474.47,282.33), Vector2(482.83,296.7), Vector2(490.61,319.69), Vector2(493.62,355.55),
	Vector2(491.63,369.33), Vector2(486.31,379.36), Vector2(479.61,385.29), Vector2(468.75,390.58),
	Vector2(308.53,392.65), Vector2(297.51,395), Vector2(280.65,402.24), Vector2(261.45,414.02),
	Vector2(245.07,430.68), Vector2(233.34,451.93), Vector2(181.35,564.53), Vector2(179.59,575.94),
	Vector2(183.06,585.87), Vector2(189.93,598.07), Vector2(203.59,604.02), Vector2(215.84,605.04),
	Vector2(222.2,602.49), Vector2(345.92,518.44), Vector2(361.05,515.55), Vector2(375.95,516.65),
	Vector2(392.55,526.12), Vector2(403.38,543.4), Vector2(409.66,561.1), Vector2(410.86,572.8),
	Vector2(408.94,595.52), Vector2(404.94,607.67), Vector2(398.08,621.08), Vector2(387.31,633.35),
	Vector2(361.55,653.41), Vector2(236.74,737.72), Vector2(211.85,748.77), Vector2(190.64,755.44),
	Vector2(174.45,758.14), Vector2(150.08,759.49), Vector2(128.11,757.37), Vector2(101.81,749.83),
	Vector2(82.17,740.63), Vector2(63.05,729.04), Vector2(45.37,713.46), Vector2(28.34,695.64),
	Vector2(16.24,674.51), Vector2(6.94,654.2), Vector2(-1.61,627.84), Vector2(-0.05,31.02),
	Vector2(0,20.72)
]
# Lap distance and altitude in metres, from the start line: EU-DEM 25 m elevation sampled every
# 20 m along the mapped trace through OpenTopoData, smoothed over about 60 m and kept every 40 m.
# The start straight rises to a crest and drops into Turn 1, the lap climbs to its highest point
# at Turns 10 and 11, and the long final right falls about 23 m onto the start straight.
# https://www.opentopodata.org/datasets/eudem/
const PROFILE := [
	Vector2(0,97.7), Vector2(40,97.5), Vector2(80,97.3), Vector2(120,97.1), Vector2(160,96.9), Vector2(200,96.6),
	Vector2(240,96.3), Vector2(280,96.4), Vector2(320,97.2), Vector2(360,98.7), Vector2(400,100.9), Vector2(440,102.9),
	Vector2(480,103.3), Vector2(520,102.6), Vector2(560,102.1), Vector2(600,102.3), Vector2(640,103.3), Vector2(680,104.1),
	Vector2(720,104), Vector2(760,102.7), Vector2(800,101.3), Vector2(840,101), Vector2(880,102.2), Vector2(920,104.6),
	Vector2(960,106.9), Vector2(1000,108.1), Vector2(1040,108.7), Vector2(1080,109.4), Vector2(1120,111.1), Vector2(1160,113.4),
	Vector2(1200,114.9), Vector2(1240,114.8), Vector2(1280,113.4), Vector2(1320,110.9), Vector2(1360,107.9), Vector2(1400,105.5),
	Vector2(1440,104.2), Vector2(1480,104.7), Vector2(1520,107.2), Vector2(1560,110.7), Vector2(1600,114.1), Vector2(1640,116.3),
	Vector2(1680,116.9), Vector2(1720,116.6), Vector2(1760,116.5), Vector2(1800,116.6), Vector2(1840,116.1), Vector2(1880,114.9),
	Vector2(1920,113.8), Vector2(1960,112.8), Vector2(2000,111.3), Vector2(2040,110.5), Vector2(2080,112), Vector2(2120,115.1),
	Vector2(2160,118.3), Vector2(2200,119.7), Vector2(2240,118.9), Vector2(2280,117.4), Vector2(2320,116.3), Vector2(2360,115.2),
	Vector2(2400,113.6), Vector2(2440,112.3), Vector2(2480,113), Vector2(2520,115.8), Vector2(2560,118.9), Vector2(2600,121.5),
	Vector2(2640,123.8), Vector2(2680,125.2), Vector2(2720,125.1), Vector2(2760,122.9), Vector2(2800,119.1), Vector2(2840,115),
	Vector2(2880,111.7), Vector2(2920,110), Vector2(2960,110.3), Vector2(3000,112.3), Vector2(3040,114.3), Vector2(3080,114.6),
	Vector2(3120,113.1), Vector2(3160,111.9), Vector2(3200,114), Vector2(3240,117.9), Vector2(3280,119.6), Vector2(3320,118.9),
	Vector2(3360,117.8), Vector2(3400,116.8), Vector2(3440,115.1), Vector2(3480,113.3), Vector2(3520,112.3), Vector2(3560,111.9),
	Vector2(3600,111.8), Vector2(3640,111.3), Vector2(3680,110.5), Vector2(3720,110.2), Vector2(3760,110), Vector2(3800,108.2),
	Vector2(3840,104.9), Vector2(3880,101.9), Vector2(3920,99.2), Vector2(3960,96.5), Vector2(4000,94.8), Vector2(4040,94.5),
	Vector2(4080,95.3), Vector2(4120,96.6), Vector2(4160,97.7), Vector2(4200,98.6), Vector2(4240,99.1), Vector2(4280,99.5),
	Vector2(4320,100.5), Vector2(4360,101.9), Vector2(4400,102.8), Vector2(4440,103.2), Vector2(4480,103.4), Vector2(4520,102.4),
	Vector2(4560,100.1), Vector2(4600,98.3), Vector2(4640,97.7), Vector2(4653,97.7)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data: Turn 5 is the hairpin at the end of the back
# straight, and Turn 15 the long right onto the start straight.
const BENDS := [
	[2,6,"TURN 1"], [7,10,"TURN 2"], [11,16,"TURN 3"], [17,22,"TURN 4"],
	[23,29,"TURN 5"], [30,34,"TURN 6"], [35,39,"TURN 7"], [40,45,"TURN 8"],
	[46,51,"TURN 9"], [52,55,"TURN 10"], [56,59,"TURN 11"], [60,65,"TURN 12"],
	[66,72,"TURN 13"], [73,83,"TURN 14"], [85,98,"TURN 15"]
]
const BRAKING := [0, 2, 4, 10, 12]
const Map := preload("res://src/tracks/portimao_map.gd")
# Wall colours of the buildings, which Map.FOOTPRINTS index: white, cream, pale grey and the blue
# glass of the Torre VIP.
const FACADES := [Color("#f1efe9"),Color("#e8dcc4"),Color("#cfd0cc"),Color("#6f8fa8")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.281,-0.960)
	land_tint = Color("#6d6747")
	# Typical air temperature at the race, on an autumn afternoon in the Algarve, in °C.
	usual_temp_c = 22.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Turn 4 on the run to the Turn 5 hairpin,
	# Sector 2 ends exiting Turn 11 approaching Turn 12.
	sector_splits = Vector2(bends[3].y+120.0-LINE,bends[10].y+40.0-LINE)/length_m
	# The pit lane runs on the right of the start straight, in front of the pit building. On the
	# map it leaves the road inside Turn 15 and rejoins just before Turn 1; here it runs the length
	# of the straight between them.
	pit_from = -560.0
	pit_to = 250.0
	pit_box_from = -200.0
	pit_side = 1.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber: positive camber at Turn 1, the Turn 5 hairpin, Turn 8,
	# Turn 14, and the sweeping downhill Turn 15 onto the main straight.
	apply_banking([
		[bends[0].x,bends[0].y,3.0],
		[bends[4].x,bends[4].y,3.5],
		[bends[7].x,bends[7].y,3.0],
		[bends[13].x,bends[13].y,2.5],
		[bends[14].x,bends[14].y,4.0]
	],45.0)
	# The sprint ends after the Turn 5 hairpin.
	sprint_finish = bends[4].y+50

func _init() -> void:
	# The circuit sits on rolling Algarve hills: dry grass and scrub that rise and fall with the
	# road and on into Mediterranean hillside slopes beyond it.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 50.0
	upland_rise = 0.0
	upland_reach = Vector2(55.0,240.0)
	upland_grade = 0.3
	upland_seed = 2008
	# Dry Algarve golden-olive scrub hillsides and crisp Portuguese red-and-white kerbs.
	grass_color = Color("#8f8a58")
	verge_color = Color("#9b9662")
	curb_light = Color("#f2f0e6")
	curb_dark = Color("#c8322b")

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	apply_dem_hills()

# Blends the surrounding terrain (beyond 55 m from any part of the road) into the real-world
# EU-DEM 25 m Algarve heightfield from portimao_map.gd, while preserving road clearance and smooth
# embankments. Zero runtime cost: bakes directly into the existing 12 m terrain grid.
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

# Outside run-off at Turn 1, Turn 3, Turn 4, Turn 5, Turn 8, Turns 10-11, and Turns 13-15.
func has_outside_runoff(s: float) -> bool:
	for i in [0,2,3,4,7,9,10,12,13,14]:
		if s>=bends[i].x-14 and s<=bends[i].y+10: return true
	return false

# Real-life Portimão mixes wide paved tarmac run-off (T1, T3, T5, T11, T13, T14/T15) with
# gravel traps at outer T4, T8 and T10.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0,2,4,10,12,13,14]:
		if at>=bends[i].x-16 and at<=bends[i].y+12: return true
	return false

# Iconic Portuguese red/green and Algarve blue painted tarmac run-off aprons.
const APRON_RED := Color("#b8332a")
const APRON_GREEN := Color("#2d7a47")
const APRON_BLUE := Color("#235a9c")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	for i in [0,4,13,14]:
		if at>=bends[i].x-16 and at<=bends[i].y+12:
			return APRON_RED if posmod(floori(at/8.0),2)==0 else APRON_GREEN
	for i in [2,10,12]:
		if at>=bends[i].x-16 and at<=bends[i].y+12:
			return APRON_BLUE if posmod(floori(at/8.0),2)==0 else APRON_RED
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-300 or in_landmark_zone(s,side)

func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,flat(location))

func build_scenery() -> void:
	build_start_bridge("P O R T I M Ã O")
	build_corner_boards(BENDS,BRAKING)
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the right of the start straight, in front of the pit building, and the main
	# grandstand (Bancada Principal) facing them on the left, where OpenStreetMap puts it.
	build_pit_garages(Color("#d2232a"))
	for section in range(13):
		grandstand(LINE-290+section*29,-18,27.5,6 if section%3==1 else 5,Color("#d2232a") if section%2==0 else Color("#1f5aa6"),true)
	crowd_spots.append(road(LINE-120,-26)+Vector3.UP*3.0)
	build_big_screen(bends[0].x+20.0,outside_of(bends[0])*44.0)
	build_landmarks()
	# Tall covered stands round the lap, before the rest of the dressing takes the ground.
	gather_boxes(self)
	var stands := Dressing.new(self)
	stands.mark_taken()
	stands.tall_stands(tree_allowed,[STAND_RED,STAND_BLUE])
	build_dressing()
	# Belts of umbrella pine and cork oak behind the tyre walls and farther out on the hills, so
	# trees stand against the sky all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(2011,[Vector2(30.0,52.0),Vector2(72.0,108.0)],{"stone_pine":0.55,"broadleaf":0.45},tree_allowed,28.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2008
	# Mediterranean umbrella pines, cork oaks and olive scrub on the dry Algarve hills.
	tree_mix = {"stone_pine":0.55,"broadleaf":0.45}
	build_forest(rng,620)

# Signature batched Portimão landmarks (zero extra draw calls via SceneryBatch):
# - Torre VIP blue-glass crown and observation deck accents on the infield tower
# - Race Control tower overlooking the start/finish straight and pit exit
# - Overhead pedestrian / sponsor bridges across the start/finish crest and before Turn 5
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_s := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Torre VIP glass crown and red roof trim above the cylindrical tower at plan (205.3, 60.1).
	var vip_pos := Vector3(205.3*plan_scale,0.0,60.1*plan_scale)
	var vip_floor := forest_floor(vip_pos)
	for k in range(3):
		var rot := Basis(Vector3.UP,k*PI/3.0)
		scenery.add_box(Vector3(38.0,2.8,16.0),Transform3D(rot,vip_floor+Vector3.UP*18.9),paint,shade,false,Color("#4c7596"))
		scenery.add_box(Vector3(41.0,0.65,17.2),Transform3D(rot,vip_floor+Vector3.UP*20.6),paint,shade,false,STAND_RED)
	scenery.add_box(Vector3(14.0,3.2,14.0),Transform3D(Basis.IDENTITY,vip_floor+Vector3.UP*22.2),paint,shade,false,Color("#e8e4da"))
	scenery.add_box(Vector3(15.2,0.5,15.2),Transform3D(Basis.IDENTITY,vip_floor+Vector3.UP*24.0),paint,flat_s,false,STAND_BLUE)
	# Race Control tower on the inside right of the start/finish straight near pit exit.
	var ts := LINE+90.0
	var tf := forest_floor(road(ts,34.0))
	if clear_of_road(tf,24.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(8.0,15.0,8.0),Transform3D(tb,tf+Vector3.UP*7.5),paint,shade,true,Color("#f1efe9"))
		scenery.add_box(Vector3(10.8,3.4,10.8),Transform3D(tb,tf+Vector3.UP*16.2),paint,shade,false,Color("#3c5a72"))
		scenery.add_box(Vector3(11.4,0.65,11.4),Transform3D(tb,tf+Vector3.UP*18.2),paint,shade,false,STAND_RED)
		scenery.add_box(Vector3(8.4,0.75,8.4),Transform3D(tb,tf+Vector3.UP*10.5),paint,flat_s,false,STAND_BLUE)
	# Overhead pedestrian / sponsor bridges across the start/finish crest and approaching Turn 5.
	for site: Array in [[LINE+190.0,Color("#e6e4dc"),STAND_RED],[bends[4].x-180.0,Color("#394854"),STAND_BLUE]]:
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
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_s,false,stripe_c)

# Race-weekend dressing (dressing.gd), not from the map: stands outside the heavy braking corners,
# fans on the grass slopes, walls with boards down the straights, and crowds on the way into the
# braking corners. The Algarve hillsides and infield stay open and authentic rather than filled
# with generic lots.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#d2232a")
const STAND_BLUE := Color("#1f5aa6")
var crowd_ground: Array = []
func build_dressing() -> void:
	var dressing := Dressing.new(self)
	for i: int in [2,4,12]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-50.0
		var k := 0
		while s<bend.y+10.0:
			if not in_landmark_zone(s,side) and not in_building(flat(road(s,side*38.0)),8.0) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_RED if k%2==0 else STAND_BLUE,k%3==1,true)
			s += 33.0
			k += 1
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2009
	for i: int in [0,7,9,13]:
		var slope := dressing.hillside_crowd(bends[i].x-90.0,bends[i].y+30.0,outside_of(bends[i]),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>450.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	for i: int in BRAKING:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Serra de Monchique to the north, and the town of Portimão and the coast to the south-east.
	return [[300,60,"hills",4.0,0.55],[120,200,"city",0.6,0.45]]
