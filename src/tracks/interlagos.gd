extends "res://src/tracks/mapped_city.gd"

# Interlagos, Autodromo Jose Carlos Pace: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/br-1940.geojson
# The trace starts on the start/finish line and runs anticlockwise.
const LAP_METRES := 4309.0
const POINTS := [
	Vector2(0,0), Vector2(0,-234.4), Vector2(-0.03,-259.1), Vector2(-2.6,-274.01),
	Vector2(-10.97,-297.76), Vector2(-16.49,-305.28), Vector2(-25.49,-311.97), Vector2(-35.42,-314.65),
	Vector2(-46.95,-315.21), Vector2(-53.44,-313.68), Vector2(-75.41,-301.9), Vector2(-97.62,-287.19),
	Vector2(-105.73,-283.89), Vector2(-115.4,-283.06), Vector2(-124.51,-284.84), Vector2(-136.44,-292.4),
	Vector2(-159.68,-316.44), Vector2(-179.22,-331.13), Vector2(-194.4,-339.54), Vector2(-208.79,-345.32),
	Vector2(-222.2,-349.59), Vector2(-242.82,-352.39), Vector2(-258.96,-353), Vector2(-279.54,-351.08),
	Vector2(-299.83,-345.42), Vector2(-320.81,-336.25), Vector2(-338.75,-325.04), Vector2(-353.97,-312.09),
	Vector2(-366.09,-299.37), Vector2(-377.31,-284.47), Vector2(-427.38,-202.2), Vector2(-450.39,-160.37),
	Vector2(-489.55,-89.41), Vector2(-538.49,1.54), Vector2(-621.51,149.83), Vector2(-651.42,203.32),
	Vector2(-672.47,240.83), Vector2(-682.24,258.29), Vector2(-687.17,269.65), Vector2(-688.85,281.04),
	Vector2(-688.04,289.29), Vector2(-684.34,299.78), Vector2(-675.44,310.12), Vector2(-664.18,318.65),
	Vector2(-646.92,327.14), Vector2(-595.19,351.99), Vector2(-574.51,359.86), Vector2(-561.05,362.3),
	Vector2(-544.3,364.22), Vector2(-527.85,363.65), Vector2(-512.29,359.17), Vector2(-497.53,354.94),
	Vector2(-481.99,347.71), Vector2(-466.13,337.22), Vector2(-443.74,320.15), Vector2(-369,259.64),
	Vector2(-324.57,221.97), Vector2(-286.68,189.72), Vector2(-246.03,157.74), Vector2(-224.33,139.68),
	Vector2(-207.7,126.18), Vector2(-196.67,118.92), Vector2(-185.58,115.47), Vector2(-170.72,114.14),
	Vector2(-155.24,116.08), Vector2(-132.9,122.42), Vector2(-118.56,128.77), Vector2(-107.61,135.62),
	Vector2(-98.21,143.22), Vector2(-82.53,157.84), Vector2(-75.55,168.25), Vector2(-71.6,177.77),
	Vector2(-68.76,190.8), Vector2(-68.36,207.55), Vector2(-68.79,232.02), Vector2(-69.71,254.29),
	Vector2(-73.61,294.63), Vector2(-76.57,310.97), Vector2(-81.07,327.15), Vector2(-88.11,338.54),
	Vector2(-95.94,343.18), Vector2(-100.86,344.32), Vector2(-106.75,344.75), Vector2(-114.37,343.7),
	Vector2(-121.65,339.75), Vector2(-129,334.41), Vector2(-146.74,311.91), Vector2(-154.25,304.34),
	Vector2(-160.4,299.65), Vector2(-167.4,296.23), Vector2(-174.07,293.94), Vector2(-181.81,292.97),
	Vector2(-193.04,294.09), Vector2(-207.75,300.97), Vector2(-217.16,309.33), Vector2(-223.68,319.47),
	Vector2(-226.72,328.8), Vector2(-228.08,340.16), Vector2(-226.16,349.84), Vector2(-220.29,366.18),
	Vector2(-213.94,377), Vector2(-191.32,414.43), Vector2(-180.37,436.33), Vector2(-173.74,455.04),
	Vector2(-171.46,478.37), Vector2(-172.29,506.4), Vector2(-173.67,523.16), Vector2(-175.92,537.97),
	Vector2(-179.97,549.55), Vector2(-186.69,556.43), Vector2(-191.79,560.28), Vector2(-198.52,560.72),
	Vector2(-203.98,560.69), Vector2(-210.31,557.91), Vector2(-217.19,552.8), Vector2(-243.28,501.15),
	Vector2(-266.1,457.59), Vector2(-270.45,451.64), Vector2(-280.23,440.27), Vector2(-289.92,432.59),
	Vector2(-298.3,427.56), Vector2(-308.96,422.85), Vector2(-319.01,418.99), Vector2(-330.91,415.8),
	Vector2(-350.33,413.65), Vector2(-365.82,414.59), Vector2(-383.26,419.39), Vector2(-401.86,427.9),
	Vector2(-413.36,436.99), Vector2(-425.81,447.32), Vector2(-460.34,479.63), Vector2(-499.19,518.06),
	Vector2(-542.67,559.77), Vector2(-546.15,565.07), Vector2(-548.42,571.83), Vector2(-548.3,579.1),
	Vector2(-546.64,587.34), Vector2(-541.48,595.45), Vector2(-527.58,608), Vector2(-506.42,622.54),
	Vector2(-463.62,652.66), Vector2(-455,657.53), Vector2(-443.64,662.42), Vector2(-419.12,666),
	Vector2(-397.3,667.85), Vector2(-349.03,669.87), Vector2(-332.51,668.63), Vector2(-299.09,663.82),
	Vector2(-282.51,661.1), Vector2(-242.07,651.11), Vector2(-225.5,645.17), Vector2(-210.69,637.51),
	Vector2(-195.55,629.37), Vector2(-182.56,620.2), Vector2(-170.13,608.72), Vector2(-157.51,593.26),
	Vector2(-146.16,576.21), Vector2(-126.03,540.64), Vector2(-102.46,495.39), Vector2(-83.35,451.98),
	Vector2(-58.15,406.92), Vector2(-40.56,372.65), Vector2(-26.95,349.29), Vector2(-19.86,331.6),
	Vector2(-12.94,306.86), Vector2(-6.7,277), Vector2(-4.25,254.09), Vector2(-3.12,226.94),
	Vector2(-3.11,187.43), Vector2(-0.68,62.87)
]
# Lap distance and altitude in metres: SRTM 30 m elevation sampled every 20 m along the mapped
# trace through OpenTopoData, gently smoothed and kept every 40 m. Preserves the drop through
# the Senna S and Curva do Sol down to the 745 m bowl at Descida do Lago, the infield climb
# through Ferradura and dip into Pinheirinho/Mergulho, and the steep climb up Subida dos Boxes.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,787.4), Vector2(40,786.8), Vector2(80,786.1), Vector2(120,786.5), Vector2(160,787.4), Vector2(200,787.7),
	Vector2(240,787.4), Vector2(280,786.5), Vector2(320,784.9), Vector2(360,782.7), Vector2(400,780.4), Vector2(440,778.0),
	Vector2(480,776.1), Vector2(520,774.8), Vector2(560,774.1), Vector2(600,773.3), Vector2(640,771.7), Vector2(680,770.1),
	Vector2(720,769.2), Vector2(760,768.3), Vector2(800,766.6), Vector2(840,764.4), Vector2(880,762.3), Vector2(920,761.4),
	Vector2(960,761.7), Vector2(1000,761.7), Vector2(1040,760.0), Vector2(1080,757.5), Vector2(1120,756.0), Vector2(1160,755.6),
	Vector2(1200,755.7), Vector2(1240,755.5), Vector2(1280,754.4), Vector2(1320,752.6), Vector2(1360,751.4), Vector2(1400,750.2),
	Vector2(1440,747.9), Vector2(1480,745.9), Vector2(1520,745.2), Vector2(1560,745.2), Vector2(1600,745.6), Vector2(1640,745.7),
	Vector2(1680,745.8), Vector2(1720,746.1), Vector2(1760,747.3), Vector2(1800,750.2), Vector2(1840,753.6), Vector2(1880,755.5),
	Vector2(1920,756.3), Vector2(1960,758.4), Vector2(2000,762.1), Vector2(2040,765.5), Vector2(2080,767.4), Vector2(2120,768.9),
	Vector2(2160,770.4), Vector2(2200,771.5), Vector2(2240,771.2), Vector2(2280,770.3), Vector2(2320,768.8), Vector2(2360,766.5),
	Vector2(2400,763.9), Vector2(2440,761.9), Vector2(2480,761.3), Vector2(2520,762.7), Vector2(2560,765.0), Vector2(2600,767.5),
	Vector2(2640,770.2), Vector2(2680,772.5), Vector2(2720,773.6), Vector2(2760,772.3), Vector2(2800,769.4), Vector2(2840,766.2),
	Vector2(2880,763.1), Vector2(2920,759.8), Vector2(2960,757.0), Vector2(3000,754.9), Vector2(3040,753.1), Vector2(3080,751.7),
	Vector2(3120,751.1), Vector2(3160,751.7), Vector2(3200,753.3), Vector2(3240,755.2), Vector2(3280,756.9), Vector2(3320,758.5),
	Vector2(3360,760.2), Vector2(3400,762.5), Vector2(3440,765.9), Vector2(3480,769.6), Vector2(3520,773.3), Vector2(3560,776.9),
	Vector2(3600,779.4), Vector2(3640,780.8), Vector2(3680,781.7), Vector2(3720,782.6), Vector2(3760,783.9), Vector2(3800,785.4),
	Vector2(3840,785.2), Vector2(3880,783.3), Vector2(3920,781.3), Vector2(3960,780.5), Vector2(4000,781.3), Vector2(4040,782.6),
	Vector2(4080,783.1), Vector2(4120,782.3), Vector2(4160,781.3), Vector2(4200,781.9), Vector2(4240,784.4), Vector2(4280,786.7),
	Vector2(4309,787.4)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,15,"S DO SENNA"], [16,29,"CURVA DO SOL"], [37,52,"DESCIDA DO LAGO"],
	[60,72,"FERRADURA"], [76,85,"LARANJINHA"], [86,99,"PINHEIRINHO"],
	[107,114,"BICO DE PATO"], [116,127,"MERGULHO"], [132,138,"JUNÇÃO"]
]

const Map := preload("res://src/tracks/interlagos_map.gd")
# Wall colours of the mapped buildings: São Paulo warm plaster, pit/paddock concrete,
# terracotta brick, apartment tower concrete/glass, and ochre/pastel hillside facades.
const FACADES := [Color("#e2d8c5"),Color("#d5d8dc"),Color("#c47758"),Color("#a6b3ba"),Color("#e6be7a")]

const BRAZIL_GREEN := Color("#1d8a46")
const BRAZIL_YELLOW := Color("#f0c419")

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.25,0.968)
	land_tint = Color("#4d623b")
	city_tint = Color("#8b929a")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 24.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends exiting Curva do Sol onto the Reta Oposta,
	# Sector 2 ends exiting Junção onto Subida dos Boxes.
	sector_splits = Vector2(bends[1].y+60.0-LINE,bends[8].y+40.0-LINE)/length_m
	pit_from = -220.0
	pit_to = 150.0
	pit_box_from = -100.0
	# The pit lane runs on the left of the start straight, inside the lap.
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber: positive camber at Curva do Sol, Ferradura, Laranjinha,
	# and Junção so the car loads naturally through Interlagos's bowl corners.
	apply_banking([
		[bends[1].x,bends[1].y,3.5],
		[bends[3].x,bends[3].y,3.0],
		[bends[4].x,bends[4].y,3.0],
		[bends[8].x,bends[8].y,4.0]
	],40.0)
	# The sprint ends after the Senna S and Curva do Sol.
	sprint_finish = bends[1].y+50

func _init() -> void:
	# The circuit lies in a bowl between low hills on the edge of São Paulo: rolling ground that
	# follows the road down to the lake and back up to the pits, rather than a plain under it.
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 46.0
	upland_rise = 0.0
	upland_reach = Vector2(60.0,230.0)
	upland_seed = 1940
	# Lush subtropical São Paulo hillside grass and Interlagos's iconic green-and-yellow kerbs.
	grass_color = Color("#6a7f46")
	verge_color = Color("#748a4e")
	curb_light = BRAZIL_YELLOW
	curb_dark = BRAZIL_GREEN

func has_outside_runoff(s: float) -> bool:
	# Runoff on the outside of Senna S, Curva do Sol, Descida do Lago, Ferradura,
	# Pinheirinho, Bico de Pato and Junção.
	for i in [0, 1, 2, 3, 5, 6, 8]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# Real-life Interlagos mixes paved tarmac run-off (Senna S, Curva do Sol, Junção) with
# gravel traps at Descida do Lago, Ferradura, Pinheirinho and Bico de Pato.
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	for i in [0, 1, 8]:
		if at>=bends[i].x-14 and at<=bends[i].y+12: return true
	return false

# Signature Brazilian green-and-yellow striped tarmac run-off aprons at Senna S and Junção.
func runoff_color_at(s: float) -> Color:
	var at := fposmod(s,length_m)
	for i in [0, 8]:
		if at>=bends[i].x-14 and at<=bends[i].y+12:
			return BRAZIL_GREEN if posmod(floori(at/8.0),2)==0 else BRAZIL_YELLOW
	return super.runoff_color_at(s)

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# Signature batched Interlagos landmarks (zero extra draw calls via SceneryBatch):
# - São Paulo apartment tower cluster rising beyond the outside of Descida do Lago
# - Interlagos Race Control / Paddock tower on the inside of the pit straight
# - Overhead sponsor bridges across the Reta Oposta and Subida dos Boxes
func build_landmarks() -> void:
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lago := bends[2]
	var side := outside_of(lago)
	var towers := [[-70.0,85.0,44.0,"#d9c7a3"],[-40.0,120.0,58.0,"#a9b8b4"],[-10.0,95.0,36.0,"#c98f6b"],[25.0,135.0,52.0,"#e3ddd0"],[55.0,105.0,40.0,"#8fa3ad"]]
	for spec: Array in towers:
		var at: float = lago.x+float(spec[0])
		var h: float = float(spec[2])
		var foot := forest_floor(road(at,side*float(spec[1])))
		if not clear_of_road(foot,22.0) or in_building(flat(foot),10.0): continue
		var tb := Basis(Vector3.UP,atan2(-direction(at).x,-direction(at).z))
		var centre := foot+Vector3.UP*(h*0.5-1.5)
		scenery.add_box(Vector3(16.0,h+3.0,16.0),Transform3D(tb,centre),paint,shade,true,Color(spec[3]))
		scenery.add_box(Vector3(16.4,3.0,16.4),Transform3D(tb,centre+Vector3.UP*(h*0.5-5.0)),paint,flat_sh,false,Color("#3b4a52"))
		for floor_row in range(3):
			scenery.add_box(Vector3(16.2,1.2,16.2),Transform3D(tb,centre+Vector3.UP*(floor_row*4.0)),paint,flat_sh,false,Color("#82969a"))
	landmark_zones.append(Vector3(lago.x-110.0,lago.x+90.0,side))
	# Interlagos Race Control / Paddock tower on the inside left of the start straight.
	var ts := LINE-20.0
	var tf := forest_floor(road(ts,pit_side*34.0))
	if clear_of_road(tf,20.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.5,16.0,7.5),Transform3D(tb,tf+Vector3.UP*8.0),paint,shade,true,Color("#e4e2da"))
		scenery.add_box(Vector3(10.0,3.6,10.0),Transform3D(tb,tf+Vector3.UP*17.2),paint,shade,false,Color("#2f404c"))
		scenery.add_box(Vector3(10.4,0.7,10.4),Transform3D(tb,tf+Vector3.UP*19.3),paint,shade,false,BRAZIL_GREEN)
		scenery.add_box(Vector3(7.9,0.8,7.9),Transform3D(tb,tf+Vector3.UP*11.5),paint,flat_sh,false,BRAZIL_YELLOW)
	# Overhead sponsor bridges across the Reta Oposta and Subida dos Boxes.
	for site: Array in [[bends[1].y+240.0,Color("#245e3b"),BRAZIL_YELLOW],[bends[8].y+320.0,Color("#2c3f4d"),BRAZIL_GREEN]]:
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
		for bside: float in [-1.0,1.0]:
			var pfoot := forest_floor(mid+right*bside*half_span)
			var ph := maxf(2.0,deck_y+1.4-pfoot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,pfoot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat_sh,false,stripe_c)

func build_scenery() -> void:
	build_start_bridge("I N T E R L A G O S")
	build_corner_boards(BENDS,[0, 2, 3, 5, 6, 8])
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	# Pit garages on the left of the start straight and a grandstand on the right.
	build_pit_garages(Color("#2f7a5a"))
	for section in range(4):
		var gs := LINE-60+section*29
		if not in_building(flat(road(gs,18)),6.0):
			grandstand(gs,18,27.5,5,Color("#488369"),true)
	crowd_spots.append(road(LINE-15,26)+Vector3.UP*3.0)
	# A second stand on the outside of the Senna S, standing on the ground.
	var corner := bends[0]
	var middle := (corner.x+corner.y)*0.5
	var outside := 1.0 if Vector2(direction(corner.x).x,direction(corner.x).z).cross(Vector2(direction(corner.y).x,direction(corner.y).z))<0 else -1.0
	if not in_building(flat(verge_floor(middle,outside*30)),6.0):
		grandstand(middle,outside*30,24,4,Color("#488369"),false,true)
	crowd_spots.append(verge_floor(middle,outside*34)+Vector3.UP*3.0)
	# Stands along the climb to the line, on the slope outside the pits.
	for s: float in [length_m-470.0,length_m-440.0,length_m-410.0,length_m-380.0]:
		if not in_building(flat(verge_floor(s,30)),6.0):
			grandstand(s,30,28,6,Color("#e0b23a"),false,true)
	crowd_spots.append(verge_floor(length_m-425.0,34)+Vector3.UP*3.0)
	build_landmarks()
	build_lake()
	# Dressing that reuses the trackside pieces (trackside.gd), placed on ground still free.
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	build_climb(dressing)
	build_corner_stands()
	# Tall stands round the bends and along the straights, off the crowded banks and mapped buildings.
	keep_banks_clear()
	gather_boxes(self)
	var stands := Dressing.new(self)
	stands.mark_taken()
	stands.tall_stands(dressing_open,[Color("#e0b23a"),Color("#488369")])
	# Taken again, so the crowds keep off the new stands and mapped buildings.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	build_bank_crowds(dressing)
	# Belts of subtropical trees behind the stands and infield, last, so they find the ground left.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(1940,[Vector2(30.0,50.0),Vector2(70.0,100.0)],{"broadleaf":0.68,"palm":0.22,"conifer":0.10},dressing_open,25.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1940
	tree_mix = {"broadleaf":0.68,"palm":0.22,"conifer":0.10}
	build_forest(rng,520)

# A lake in the infield inside Descida do Lago, which the corner is named for: the ground is
# carved into a shallow basin under a level sheet of water, with a gentle shore round it.
const LAKE := Vector2(70.0,42.0)
var lake_centre := Vector3.INF
var lake_heading := 0.0
var lake_level := 0.0
func build_rolling_heights() -> void:
	super.build_rolling_heights()
	apply_dem_hills()
	var lago: Vector2 = bends[2]
	var inside := -outside_of(lago)
	for offset: float in [0.0,-60.0,60.0,-120.0,120.0]:
		for lane: float in [120.0,150.0,180.0]:
			var s := (lago.x+lago.y)*0.5+offset
			var at := road(s,inside*lane)
			if not clear_of_road(at,LAKE.x+45.0): continue
			lake_centre = at
			var ahead := direction(s)
			lake_heading = atan2(ahead.x,ahead.z)
			carve_lake()
			return

# Blends the surrounding terrain (beyond 55 m from any part of the road) into the real-world
# SRTM 30 m São Paulo / Interlagos heightfield from interlagos_map.gd, while preserving road
# clearance and smooth embankments. Zero runtime cost: bakes directly into the 12 m terrain grid.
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

# Where a ground point lies in the lake's ellipse: 1 on its shore, less inside it.
func lake_reach(at: Vector2) -> float:
	if lake_centre==Vector3.INF: return INF
	var local := (at-Vector2(lake_centre.x,lake_centre.z)).rotated(lake_heading)
	return Vector2(local.y/LAKE.x,local.x/LAKE.y).length()

func carve_lake() -> void:
	var rim := INF
	for z in range(hill_rows):
		for x in range(hill_columns):
			var r := lake_reach(hill_origin+Vector2(x,z)*grid_spacing)
			if r>=1.0 and r<1.3: rim = minf(rim,hill_heights[z*hill_columns+x])
	if rim==INF:
		lake_centre = Vector3.INF
		return
	lake_level = rim-0.4
	for z in range(hill_rows):
		for x in range(hill_columns):
			var r := lake_reach(hill_origin+Vector2(x,z)*grid_spacing)
			var k := z*hill_columns+x
			if r<1.0: hill_heights[k] = minf(hill_heights[k],lake_level-0.3-2.5*(1.0-r*r))
			elif r<1.6: hill_heights[k] = minf(hill_heights[k],lerpf(lake_level+0.2,hill_heights[k],smoothstep(1.0,1.6,r)))

func build_lake() -> void:
	if lake_centre==Vector3.INF: return
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector3(lake_centre.x,lake_level,lake_centre.z)
	var ring: Array[Vector3] = []
	for k in range(33):
		var angle := TAU*k/32.0
		var local := Vector2(cos(angle)*LAKE.y,sin(angle)*LAKE.x).rotated(-lake_heading)
		ring.append(middle+Vector3(local.x,0,local.y))
	for k in range(0,32,2):
		add_quad(water,middle,ring[k],ring[k+2],ring[k+1])
	water.set_material(water_material(Color("#466f70")))
	var item := MeshInstance3D.new()
	item.name = "Lake"
	item.mesh = water.commit()
	add_child(item)

func tree_allowed(location: Vector3) -> bool:
	return lake_reach(Vector2(location.x,location.z))>1.25 and not in_building(flat(location),4.0)

# The crowds on the grass banks are instanced people the dressing cannot see, so the ground they
# stand on is noted here, filed by KEEP_CELL square, and the tall stands and tree belts keep off it.
const BANK_PATCHES := [[2170.0,2290.0],[2340.0,2450.0],[2520.0,2610.0],[2650.0,2760.0]]
const KEEP_CELL := 32.0
const KEEP_GAP := 10.0
var kept := {}
func keep_banks_clear() -> void:
	for patch: Array in BANK_PATCHES:
		var s: float = patch[0]
		while s<=patch[1]:
			var depth := 20.0
			while depth<=66.0:
				var at := road(s,-depth)
				var key := Vector2i(floori(at.x/KEEP_CELL),floori(at.z/KEEP_CELL))
				if not kept.has(key): kept[key] = []
				kept[key].append(Vector2(at.x,at.z))
				depth += 6.0
			s += 6.0

func dressing_open(location: Vector3) -> bool:
	if not tree_allowed(location): return false
	var at := Vector2(location.x,location.z)
	var cell := Vector2i(floori(at.x/KEEP_CELL),floori(at.y/KEEP_CELL))
	for dz in range(-1,2):
		for dx in range(-1,2):
			for spot: Vector2 in kept.get(cell+Vector2i(dx,dz),[]):
				if at.distance_to(spot)<KEEP_GAP: return false
	return true

# The climb from Junção to the pits: a concrete wall with a catch fence and boards on the
# outside, and a run of stands behind it with the mapped Cidade Dutra neighbourhood beyond.
const Dressing := preload("res://src/tracks/dressing.gd")
const CLIMB := Vector2(3420.0,3820.0)
func build_climb(dressing: Dressing) -> void:
	var side := -pit_side
	dressing.wall_run(CLIMB.x,CLIMB.y,side)
	for k in range(11):
		var gs := CLIMB.x+22.0+k*35.0
		if not in_building(flat(verge_floor(gs,side*28.0)),6.0):
			grandstand(gs,side*28.0,31,8 if k%3==0 else 6,Color("#e0b23a") if k%2==0 else Color("#488369"),k%4==1,true)
	crowd_spots.append(verge_floor(CLIMB.x+200.0,side*32.0)+Vector3.UP*3.0)

# Stands on the left of the run down to the Senna S and round the outside of Curva do Sol.
func build_corner_stands() -> void:
	for at: float in [236.0,268.0]:
		if not in_building(flat(verge_floor(at,-30.0)),6.0):
			grandstand(at,-30.0,28,5,Color("#488369"),true,true)
	var sol: Vector2 = bends[1]
	var side := outside_of(sol)
	var s := sol.x+20.0
	var k := 0
	while s<sol.y-10.0:
		if not in_building(flat(verge_floor(s,side*28.0)),6.0):
			grandstand(s,side*28.0,26,5,Color("#e0b23a") if k%2==0 else Color("#3d6fa5"),false,true)
		s += 36.0
		k += 1
	crowd_spots.append(verge_floor((sol.x+sol.y)*0.5,side*32.0)+Vector3.UP*3.0)

# A bank spot only has to be behind every barrier: the road along the top of the bank is nearer
# than trackside.gd allows for its own pieces.
func bank_free(dressing: Dressing, place: Transform3D, half: Vector2) -> bool:
	return clear_of_road(place.origin,BARRIER+1.5) and not in_pits(place.origin,1.0) and not in_building(flat(place.origin),2.0) and dressing.room_for(place.origin,half,place.basis)

# The height of the ground that shows at a point beside station s. Where another part of the lap
# runs above, its embankment covers the ground trackside.gd would stand pieces on.
func bank_surface(at: Vector3, s: float) -> Vector3:
	var nearest := -1
	var best := INF
	# Every fourth point, 8 m apart, is near enough to find the embankment.
	for i in range(0,centres.size()-1,4):
		if absf(wrapf(i*STEP-s,-length_m*0.5,length_m*0.5))<150.0: continue
		var gap := Vector2(centres[i].x-at.x,centres[i].z-at.z).length_squared()
		if gap<best:
			best = gap
			nearest = i
	# Refined along the road from that point.
	var other := nearest*STEP
	other += clampf((at-road(other)).dot(direction(other)),-4.0,4.0)
	var lane := (at-road(other)).dot(across(other))
	if absf(lane)<embankment_reach_at(other,signf(lane)): at.y = maxf(at.y,verge_floor(other,lane).y)
	return at

# Crowds on the high grass banks left of the infield loops, with flags and a few tents.
func build_bank_crowds(dressing: Dressing) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1943
	for patch: Array in BANK_PATCHES:
		var s: float = patch[0]
		while s<patch[1]:
			var depth := 22.0
			while depth<64.0:
				var at := s+rng.randf_range(-0.6,0.6)
				var lane := -(depth+rng.randf_range(-0.7,0.7))
				var spot := dressing.frame(at,lane)
				spot.origin = bank_surface(spot.origin,at)
				if rng.randf()<0.6 and bank_free(dressing,spot,Vector2(0.4,0.4)):
					var look := Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.5,0.5))
					scenery.add(dressing.person,Transform3D(spot.basis*look.scaled(Vector3(1,rng.randf_range(0.9,1.1),1)),spot.origin),dressing.people,
						GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Trackside.SHIRTS[rng.randi_range(0,Trackside.SHIRTS.size()-1)],0.0,-1.0,true)
				depth += 2.2
			s += 1.6
		for i in range(12):
			var at := rng.randf_range(patch[0],patch[1])
			var lane := -rng.randf_range(23.0,62.0)
			var pole := dressing.frame(at,lane)
			pole.origin = bank_surface(pole.origin,at)
			if not bank_free(dressing,pole,Vector2(0.3,0.3)): continue
			dressing.put(pole,Vector3(0,2.0,0),Vector3(0.08,4.0,0.08),Color("#8a9194"),true)
			scenery.add_box(Vector3(1.6,1.0,0.03),pole*Transform3D(Basis.IDENTITY,Vector3(0.84,3.5,0)),dressing.flags,
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Trackside.SHIRTS[rng.randi_range(2,Trackside.SHIRTS.size()-1)])
		# Keeps the woodland off the crowd; the slopes are planted below.
		landmark_zones.append(Vector3(patch[0],patch[1],-1.0))
	crowd_spots.append(dressing.ground(2400.0,-34.0)+Vector3.UP*2.0)
	plant_banks(dressing,rng)

# Bushes and small trees on the upper slopes, above most of the crowd and in the gaps in it.
func plant_banks(dressing: Dressing, rng: RandomNumberGenerator) -> void:
	var wood := Woodland.new(self,rng,tree_material)
	var s := 2160.0
	while s<2770.0:
		var depth := 28.0
		while depth<80.0:
			var at := s+rng.randf_range(-1.8,1.8)
			var spot := dressing.frame(at,-(depth+rng.randf_range(-1.8,1.8)))
			spot.origin = bank_surface(spot.origin,at)
			depth += 4.5
			# Only where the ground has risen well above the road.
			var roll := rng.randf()
			if roll>0.42 or spot.origin.y-road(at).y<2.5 or not bank_free(dressing,spot,Vector2(0.8,0.8)): continue
			var kind := "bush" if roll<0.3 else ("palm" if roll<0.33 else "broadleaf")
			var height := rng.randf_range(1.2,2.4) if kind=="bush" else rng.randf_range(4.5,7.5)
			var width: float = height*Woodland.SPECIES[kind].width
			var light := rng.randf_range(0.8,1.0)
			scenery.add(wood.models[kind],Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(width,height,width)),spot.origin+Vector3.DOWN*0.3),
				tree_material,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,Color(light,light,light*0.94),0.0,400.0,kind=="bush")
		s += 5.0

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# São Paulo all round, its towers highest toward the city centre to the north.
	return [[320,70,"city",2.4,0.45],[70,320,"city",1.2,0.5]]
