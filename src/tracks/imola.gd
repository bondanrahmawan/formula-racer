extends "res://src/tracks/mapped_city.gd"

# Imola, Autodromo Enzo e Dino Ferrari: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/it-1953.geojson
# The trace starts on the start/finish line and runs anticlockwise.
const LAP_METRES := 4909.0
const POINTS := [
	Vector2(0,0), Vector2(0,-32.61), Vector2(40.92,-236.6), Vector2(47.6,-309.3),
	Vector2(47.47,-351.61), Vector2(25.56,-563.57), Vector2(-0.54,-667.48), Vector2(-9.28,-680.32),
	Vector2(-17.04,-686.42), Vector2(-24.18,-688.15), Vector2(-57.53,-695.33), Vector2(-68.17,-700.84),
	Vector2(-77.35,-713.67), Vector2(-127.47,-808.9), Vector2(-143.67,-823), Vector2(-529.37,-972.5),
	Vector2(-539.63,-974.19), Vector2(-552.07,-973.78), Vector2(-611.45,-956.59), Vector2(-620.9,-956.46),
	Vector2(-632.53,-961.63), Vector2(-640.51,-967.48), Vector2(-799.78,-1148.55), Vector2(-808.86,-1153.67),
	Vector2(-819.56,-1155.43), Vector2(-830.98,-1152.97), Vector2(-844.56,-1146.03), Vector2(-851.89,-1137.18),
	Vector2(-854.76,-1127.2), Vector2(-854.33,-1111.93), Vector2(-811.94,-817.06), Vector2(-809.14,-783.46),
	Vector2(-811.24,-733.72), Vector2(-815.98,-697.63), Vector2(-824.65,-648.44), Vector2(-833.19,-597.99),
	Vector2(-837.95,-571.84), Vector2(-834.39,-555.42), Vector2(-827.99,-543.02), Vector2(-812.1,-527.1),
	Vector2(-782.52,-511.27), Vector2(-720.03,-487.23), Vector2(-692.71,-481.8), Vector2(-661.78,-480.39),
	Vector2(-630.38,-485.67), Vector2(-460.31,-524.02), Vector2(-449.63,-523.69), Vector2(-437.33,-518.77),
	Vector2(-404.02,-498.23), Vector2(-360.95,-471.38), Vector2(-356.73,-463.4), Vector2(-355.47,-452.76),
	Vector2(-358.6,-445.32), Vector2(-374.39,-404.47), Vector2(-375.88,-391.96), Vector2(-367.29,33.96),
	Vector2(-369.55,39.48), Vector2(-382.16,44.98), Vector2(-393.22,49.11), Vector2(-395.94,53.76),
	Vector2(-396.04,62.74), Vector2(-323.67,231.87), Vector2(-311.37,253.17), Vector2(-261.48,323.35),
	Vector2(-224.01,363.4), Vector2(-184.01,402.14), Vector2(-88.64,496.76), Vector2(-74.59,515.97),
	Vector2(-63.96,536.9), Vector2(-6.54,661.61), Vector2(2.81,670.95), Vector2(17.4,672.1),
	Vector2(28.93,669.4), Vector2(108.46,630.46), Vector2(115.9,621.53), Vector2(118.77,611.79),
	Vector2(119.14,598.18), Vector2(116.22,587.33), Vector2(49.87,419.55), Vector2(25.93,359.99),
	Vector2(13.7,327.55), Vector2(6.86,299.25), Vector2(3.15,280.14)
]
# Lap distance and altitude in metres: EU-DEM 25 m elevation sampled every 20 m along the mapped
# trace through OpenTopoData, gently smoothed and kept every 40 m. Preserves the climb from Tosa
# to the 73 m Piratella crest, the dip into Acque Minerali, the climb to Variante Alta, and the
# steep plunge down to Rivazza.
# https://www.opentopodata.org/datasets/eudem/
const PROFILE := [
	Vector2(0,41.6), Vector2(40,41.8), Vector2(80,42.3), Vector2(120,43.2), Vector2(160,43.8), Vector2(200,43.5),
	Vector2(240,42.2), Vector2(280,41.7), Vector2(320,42), Vector2(360,43.3), Vector2(400,45.3), Vector2(440,45.8),
	Vector2(480,45), Vector2(520,44.1), Vector2(560,43.7), Vector2(600,43.7), Vector2(640,43.8), Vector2(680,44),
	Vector2(720,44.7), Vector2(760,45.2), Vector2(800,45.1), Vector2(840,44.6), Vector2(880,43.8), Vector2(920,43),
	Vector2(960,42.5), Vector2(1000,42.7), Vector2(1040,43.5), Vector2(1080,44.1), Vector2(1120,44.3), Vector2(1160,44.2),
	Vector2(1200,43.9), Vector2(1240,43.6), Vector2(1280,43.7), Vector2(1320,44.2), Vector2(1360,44.9), Vector2(1400,45.5),
	Vector2(1440,46.1), Vector2(1480,46.6), Vector2(1520,46.8), Vector2(1560,47), Vector2(1600,47.7), Vector2(1640,48.9),
	Vector2(1680,50.7), Vector2(1720,53.9), Vector2(1760,56.6), Vector2(1800,57.7), Vector2(1840,58.9), Vector2(1880,60.5),
	Vector2(1920,62), Vector2(1960,63.6), Vector2(2000,65.2), Vector2(2040,66.6), Vector2(2080,68.1), Vector2(2120,69.7),
	Vector2(2160,71), Vector2(2200,72.3), Vector2(2240,73.1), Vector2(2280,73.3), Vector2(2320,73.1), Vector2(2360,72.7),
	Vector2(2400,71.2), Vector2(2440,68.7), Vector2(2480,66.7), Vector2(2520,65.1), Vector2(2560,62.9), Vector2(2600,60.4),
	Vector2(2640,58.3), Vector2(2680,57), Vector2(2720,56.3), Vector2(2760,55.8), Vector2(2800,55.4), Vector2(2840,54.8),
	Vector2(2880,54.8), Vector2(2920,56), Vector2(2960,57.7), Vector2(3000,59.2), Vector2(3040,60.5), Vector2(3080,61.8),
	Vector2(3120,63.1), Vector2(3160,63.8), Vector2(3200,64.1), Vector2(3240,65.3), Vector2(3280,67.2), Vector2(3320,69.3),
	Vector2(3360,70.9), Vector2(3400,71.4), Vector2(3440,70.8), Vector2(3480,69.9), Vector2(3520,69.6), Vector2(3560,69.6),
	Vector2(3600,68.9), Vector2(3640,67.4), Vector2(3680,65.9), Vector2(3720,64.9), Vector2(3760,64.4), Vector2(3800,63.6),
	Vector2(3840,62.8), Vector2(3880,62), Vector2(3920,61), Vector2(3960,58.6), Vector2(4000,54.6), Vector2(4040,49.7),
	Vector2(4080,45.6), Vector2(4120,43.5), Vector2(4160,42.4), Vector2(4200,41.5), Vector2(4240,41.1), Vector2(4280,40.8),
	Vector2(4320,40.3), Vector2(4360,39.7), Vector2(4400,39.5), Vector2(4440,39.7), Vector2(4480,40.3), Vector2(4520,41),
	Vector2(4560,41.4), Vector2(4600,41), Vector2(4640,40.1), Vector2(4680,39.6), Vector2(4720,39.5), Vector2(4760,39.8),
	Vector2(4800,39.9), Vector2(4840,40.2), Vector2(4880,41), Vector2(4909,41.6)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[6,14,"TAMBURELLO"], [15,21,"VILLENEUVE"], [22,29,"TOSA"],
	[36,43,"PIRATELLA"], [45,54,"ACQUE MINERALI"], [55,60,"VARIANTE ALTA"],
	[69,72,"RIVAZZA 1"], [73,77,"RIVAZZA 2"]
]

const Map := preload("res://src/tracks/imola_map.gd")
# Wall colours of the mapped buildings: Emilia-Romagna ochre plaster, modern concrete pit/paddock,
# warm Italian terracotta/sienna, and cream limestone villas.
const FACADES := [Color("#d8be98"), Color("#d2cfc6"), Color("#b6684c"), Color("#e4dccb")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.9999,-0.0136)
	land_tint = Color("#4c613e")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 20.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 2
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends climbing out of Tosa toward Piratella,
	# Sector 2 ends after Variante Alta on the descent toward Rivazza.
	sector_splits = Vector2(bends[2].y+180.0-LINE,bends[5].y+140.0-LINE)/length_m
	pit_from = -250.0
	pit_to = 170.0
	pit_box_from = -100.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber: positive camber at Tosa, Acque Minerali, Rivazza 1 & 2,
	# and a slight off-camber natural crown over the crest at Piratella.
	apply_banking([
		[bends[2].x,bends[2].y,3.5],
		[bends[3].x,bends[3].y,-2.0],
		[bends[4].x,bends[4].y,3.5],
		[bends[6].x,bends[6].y,3.0],
		[bends[7].x,bends[7].y,3.0]
	],40.0)
	# The sprint ends after the Villeneuve chicane.
	sprint_finish = bends[1].y+50

func _init() -> void:
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 45.0
	upland_rise = 0.0
	# Warm Emilia-Romagna hillside grass and Imola's iconic Italian green-and-red kerbs.
	grass_color = Color("#7e8a54")
	verge_color = Color("#87925b")
	curb_light = Color("#2d8a4e")
	curb_dark = Color("#c9332b")

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	apply_dem_hills()

# Blends the surrounding terrain (beyond 55 m from any part of the road) into the real-world
# EU-DEM 25 m Emilia-Romagna heightfield from imola_map.gd, while preserving road clearance and
# smooth embankments. Zero runtime cost: bakes directly into the existing 12 m terrain grid.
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

# Outside run-off at Tamburello, Villeneuve, Tosa, Piratella, Acque Minerali, Variante Alta,
# and Rivazza 1 & 2.
func has_outside_runoff(s: float) -> bool:
	for i in [0,1,2,3,4,5,6,7]:
		if s>=bends[i].x-14 and s<=bends[i].y+10: return true
	return false

# Real Imola is famous for gravel traps at Tamburello, Villeneuve, Tosa, Piratella, Acque Minerali,
# and Rivazza 1/2, with paved tarmac run-off at Variante Alta.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	return at>=bends[5].x-16 and at<=bends[5].y+12

# Italian green-and-red painted tarmac apron through Variante Alta.
const APRON_GREEN := Color("#2a7545")
const APRON_RED := Color("#b8342c")
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	if at>=bends[5].x-16 and at<=bends[5].y+12:
		return APRON_GREEN if posmod(floori(at/8.0),2)==0 else APRON_RED
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# Signature batched Imola landmarks (zero extra draw calls via SceneryBatch):
# - Race Control / Timing Tower on the pit straight beside pit exit
# - Yellow TOSA footbridge 170 m before Tosa and brick bell tower on the outside
# - Overhead pedestrian / sponsor bridge on the descent toward Rivazza
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_s := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Iconic Imola Control / Timing Tower on the inside right of the pit straight.
	var ts := LINE+90.0
	var tf := forest_floor(road(ts,34.0))
	if clear_of_road(tf,24.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.4,15.5,7.4),Transform3D(tb,tf+Vector3.UP*7.75),paint,shade,true,Color("#e2ddd2"))
		scenery.add_box(Vector3(9.8,3.6,9.8),Transform3D(tb,tf+Vector3.UP*16.5),paint,shade,false,Color("#394854"))
		scenery.add_box(Vector3(10.2,0.7,10.2),Transform3D(tb,tf+Vector3.UP*18.65),paint,shade,false,Color("#c9332b"))
		scenery.add_box(Vector3(7.8,0.8,7.8),Transform3D(tb,tf+Vector3.UP*11.0),paint,flat_s,false,Color("#2d8a4e"))
	# Braking for Tosa: yellow footbridge over the road 170 m before the corner.
	var tosa := bends[2]
	var side := outside_of(tosa)
	var bridge_at := tosa.x-170.0
	var ahead := direction(bridge_at)
	if clear_of_road(road(bridge_at,-18.0),13.0) and clear_of_road(road(bridge_at,18.0),13.0):
		build_footbridge(bridge_at,ahead,paint,shade)
	# Emilia-Romagna / Santerno sponsor bridge on the fast descent toward Rivazza.
	var riv_s := bends[6].x-240.0
	var mid := road(riv_s)
	var right := across(riv_s)
	var along := direction(riv_s)
	along.y = 0.0
	along = along.normalized()
	var bbasis := Basis(right,Vector3.UP,-along)
	var deck_y := mid.y+6.8
	var half_span := BARRIER+2.5
	if clear_of_road(mid-right*half_span,12.0) and clear_of_road(mid+right*half_span,12.0):
		for bside: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*bside*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(bbasis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(bbasis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,Color("#2f4f45"))
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(bbasis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_s,false,Color("#c9332b"))
	# Brick bell tower on the outside approaching Tosa (batched boxes + clean spire).
	var tower_at := tosa.x-95.0
	var lane := side*40.0
	var t_foot := forest_floor(road(tower_at,lane))
	if not clear_of_road(t_foot,24.0): return
	var t_basis := Basis(Vector3.UP,atan2(-direction(tower_at).x,-direction(tower_at).z))
	scenery.add_box(Vector3(6.0,26.0,6.0),Transform3D(t_basis,t_foot+Vector3.UP*13.0),paint,shade,true,Color("#a8553e"))
	scenery.add_box(Vector3(6.8,4.5,6.8),Transform3D(t_basis,t_foot+Vector3.UP*28.25),paint,shade,false,Color("#7f3e2e"))
	for face in range(4):
		var f_basis := t_basis*Basis(Vector3.UP,face*PI/2)
		var face_pos := t_foot+Vector3.UP*27.8+f_basis*Vector3(0,0,3.5)
		scenery.add_box(Vector3(2.0,2.0,0.13),Transform3D(f_basis,face_pos),paint,flat_s,false,Color("#f1dfbf"))
		scenery.add_box(Vector3(0.15,0.78,0.12),Transform3D(f_basis,face_pos+f_basis*Vector3(0,0.28,0.12)),paint,flat_s,false,Color("#383632"))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 5.0
	cone.height = 7.0
	cone.radial_segments = 4
	cone.rings = 0
	var roof_pose := Transform3D(t_basis*Basis(Vector3.UP,PI/4),t_foot+Vector3.UP*34.0)
	scenery.add(cone,roof_pose,paint,shade,Color("#5c2a22"))
	landmark_zones.append(Vector3(tower_at-30.0,tower_at+30.0,side))

func build_footbridge(bridge_at: float, ahead: Vector3, paint: StandardMaterial3D, shade: GeometryInstance3D.ShadowCastingSetting) -> void:
	var yaw := atan2(-ahead.x,-ahead.z)
	var b_basis := Basis(Vector3.UP,yaw)
	var deck_pos := road(bridge_at)+Vector3.UP*7.4
	scenery.add_box(Vector3(38.0,1.1,2.8),Transform3D(b_basis,deck_pos),paint,shade,false,Color("#f2c230"))
	for lane: float in [-18.0,18.0]:
		var foot := forest_floor(road(bridge_at,lane))
		var ph := maxf(4.0,deck_pos.y+0.6-foot.y)
		scenery.add_box(Vector3(1.3,ph,1.3),Transform3D(b_basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c9a02a"))
	var title := Label3D.new()
	title.text = "TOSA"
	title.font_size = 72
	title.pixel_size = 0.02
	title.modulate = Color("#24302f")
	title.outline_size = 0
	title.position = deck_pos-ahead*1.45
	title.rotation.y = yaw
	add_child(title)

func build_scenery() -> void:
	build_start_bridge("I M O L A")
	build_corner_boards(BENDS,[0,1,2,3,5,6])
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on one side of the start straight and a grandstand on the other.
	build_pit_garages(Color("#b8463c"))
	# The main grandstand runs most of the way down the start straight, from before the pit
	# entrance to beyond the start bridge.
	for section in range(-3,9):
		grandstand(LINE-60+section*29,-18,27.5,5 if section%3==1 else 4,STAND_RED if section%2==0 else STAND_YELLOW,true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# A second stand on the outside of Tosa.
	var corner := bends[2]
	var middle := (corner.x+corner.y)*0.5
	var outside := outside_of(corner)
	var tosa_front := verge_floor(middle,outside*30)
	if not in_building(flat(tosa_front),8.0):
		grandstand(middle,outside*30,24,4,STAND_RED,false,true)
	crowd_spots.append(road(middle,outside*34)+Vector3.UP*3.0)
	build_landmarks()
	build_countryside()
	build_dressing()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1953
	tree_mix = {"broadleaf":0.56,"poplar":0.24,"conifer":0.20}
	build_forest(rng,780)

func build_countryside() -> void:
	var tosa := bends[2].x
	var alta := bends[5].x
	# Short hedges trace field boundaries; narrow poplars and cypresses frame the hill crests.
	planted_rows = [
		["bush",tosa+110,-24,48,1.6,1.55],["broadleaf",tosa+126,-38,14,7,10],
		["bush",bends[4].x-105,24,52,1.6,1.65],["broadleaf",bends[4].x-98,39,17,7,11],
		["poplar",alta-158,48,15,7,13],["bush",alta-161,44,62,1.7,1.8],
		["poplar",alta+85,-52,12,7,11],["bush",alta+92,-47,46,1.6,1.6]]
	var rivazza := bends[6]
	var outside := outside_of(rivazza)
	for s: float in [rivazza.y+12.0,rivazza.y+39.0]:
		var front := verge_floor(s,outside*23)
		if not in_building(flat(front),8.0):
			grandstand(s,outside*23,21,4,Color("#a64a36"),false,true)
		crowd_spots.append(verge_floor(s,outside*26)+Vector3.UP*3)

# Race-weekend dressing (dressing.gd), not from the map: stands at Tamburello, Villeneuve and
# Variante Alta, spectators on the grass slopes at Piratella, Acque Minerali and Rivazza, walls
# with boards down the straights, and crowds on the way into the braking corners.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#9d453e")
const STAND_YELLOW := Color("#e0b23a")
func build_dressing() -> void:
	var dressing := Dressing.new(self)
	for i: int in [0,1,5]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		var k := 0
		while s<bend.y+10.0:
			var front := verge_floor(s,side*30.0)
			if not in_landmark_zone(s,side) and not in_pits(front,12.0) and clear_of_road(front,26.0) and not in_building(flat(front),8.0) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_RED if k%2==0 else STAND_YELLOW,k%3==1,true)
			s += 33.0
			k += 1
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1955
	for i: int in [3,4,6]:
		var slope := dressing.hillside_crowd(bends[i].x-70.0,bends[i].y+20.0,outside_of(bends[i]),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	dressing.wall_straights()
	# Crowds along both sides on the way into each braking corner.
	for i: int in [0,1,2,5,6]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)

# The slopes the hillside crowds stand on (dressing.gd hillside_crowd()), kept free of trees.
var crowd_ground: Array = []

func tree_allowed(location: Vector3) -> bool:
	return not in_building(flat(location),4.0) and not Dressing.in_crowd(crowd_ground,flat(location))

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The first hills of the Apennines to the south, the town of Imola to the north.
	return [[110,270,"hills",3.0,0.65],[290,60,"city",0.7,0.5]]
