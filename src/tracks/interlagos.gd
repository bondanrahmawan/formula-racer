extends "res://src/tracks/hill_track.gd"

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
# Lap distance and altitude in metres: SRTM 30 m elevation sampled every 20 m along the
# mapped trace through OpenTopoData, smoothed over about 50 m and kept every 100 m.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,786.8), Vector2(100,786.4), Vector2(200,787.5), Vector2(300,785.7), Vector2(400,780.4), Vector2(500,775.7),
	Vector2(600,773.1), Vector2(700,769.7), Vector2(800,766.4), Vector2(900,761.8), Vector2(1000,761.4), Vector2(1100,757),
	Vector2(1200,755.7), Vector2(1300,753.5), Vector2(1400,749.9), Vector2(1500,745.7), Vector2(1600,745.6), Vector2(1700,746),
	Vector2(1800,750.2), Vector2(1900,755.8), Vector2(2000,761.9), Vector2(2100,768), Vector2(2200,771.5), Vector2(2300,769.3),
	Vector2(2400,764.1), Vector2(2500,762.4), Vector2(2600,767.4), Vector2(2700,772.8), Vector2(2800,769.4), Vector2(2900,761.6),
	Vector2(3000,755.1), Vector2(3100,751.6), Vector2(3200,753.6), Vector2(3300,757.8), Vector2(3400,762.7), Vector2(3500,771.5),
	Vector2(3600,779.2), Vector2(3700,782.2), Vector2(3800,784.8), Vector2(3900,782.5), Vector2(4000,781.4), Vector2(4100,782.6),
	Vector2(4200,782.5), Vector2(4300,786.7), Vector2(4309,786.8)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,15,"S DO SENNA"], [16,29,"CURVA DO SOL"], [37,52,"DESCIDA DO LAGO"],
	[60,72,"FERRADURA"], [76,85,"LARANJINHA"], [86,99,"PINHEIRINHO"],
	[107,114,"BICO DE PATO"], [116,127,"MERGULHO"], [132,138,"JUNÇÃO"]
]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.25,0.968)
	land_tint = Color("#5a6b4c")
	city_tint = Color("#8b929a")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 24.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -220.0
	pit_to = 150.0
	pit_box_from = -100.0
	# The pit lane runs on the left of the start straight, inside the lap.
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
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
	upland_rise = 12.0
	upland_reach = Vector2(60.0,230.0)
	upland_seed = 1940
	grass_color = Color("#939b66")
	verge_color = Color("#8f9862")

func has_outside_runoff(s: float) -> bool:
	# Runoff on the outside of the heavy braking zones.
	for i in [0, 2, 5, 6, 8]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# At the end of the Reta Oposta, a cluster of city tower blocks rises beyond the outside of
# Descida do Lago, in line with the braking zone.
func build_landmarks() -> void:
	var lago := bends[2]
	var side := outside_of(lago)
	var towers := [[-70.0,85.0,44.0,"#d9c7a3"],[-40.0,120.0,58.0,"#a9b8b4"],[-10.0,95.0,36.0,"#c98f6b"],[25.0,135.0,52.0,"#e3ddd0"],[55.0,105.0,40.0,"#8fa3ad"]]
	for spec: Array in towers:
		var at: float = lago.x+float(spec[0])
		var tower := landmark_block(Vector3(16,spec[2],16),at,side*float(spec[1]),0.0,Color(spec[3]),20.0)
		if tower==null: continue
		# A darker band of windows near the top of each block.
		var band := block(Vector3(16.4,3.0,16.4),tower.position+Vector3.UP*(float(spec[2])*0.5-5.0),Color("#3b4a52"))
		band.rotation.y = tower.rotation.y
		for floor_row in range(3):
			var glazing := block(Vector3(16.2,1.2,16.2),tower.position+Vector3.UP*(floor_row*4.0),Color("#82969a"))
			glazing.basis = band.basis
	landmark_zones.append(Vector3(lago.x-110.0,lago.x+90.0,side))

func build_scenery() -> void:
	build_start_bridge("I N T E R L A G O S")
	build_corner_boards(BENDS,[0, 2, 3, 5, 6, 8])
	# Pit garages on the left of the start straight and a grandstand on the right.
	build_pit_garages(Color("#2f7a5a"))
	for section in range(4):
		grandstand(LINE-60+section*29,18,27.5,5,Color("#488369"),true)
	crowd_spots.append(road(LINE-15,26)+Vector3.UP*3.0)
	# A second stand on the outside of the Senna S, standing on the ground.
	var corner := bends[0]
	var middle := (corner.x+corner.y)*0.5
	var outside := 1.0 if Vector2(direction(corner.x).x,direction(corner.x).z).cross(Vector2(direction(corner.y).x,direction(corner.y).z))<0 else -1.0
	grandstand(middle,outside*30,24,4,Color("#488369"),false,true)
	crowd_spots.append(verge_floor(middle,outside*34)+Vector3.UP*3.0)
	# Stands along the climb to the line, on the slope outside the pits.
	for s: float in [length_m-470.0,length_m-440.0,length_m-410.0,length_m-380.0]:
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
	build_neighbourhoods()
	# Tall stands round the bends and along the straights, off the crowded banks.
	keep_banks_clear()
	gather_boxes(self)
	var stands := Dressing.new(self)
	stands.mark_taken()
	stands.tall_stands(dressing_open,[Color("#e0b23a"),Color("#488369")])
	# Taken again, so the crowds and the infield keep off the new stands and houses.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	build_bank_crowds(dressing)
	dressing.fill_infield(1944,func(at: Vector3) -> bool: return lake_reach(Vector2(at.x,at.z))>=1.7)
	# Belts of trees behind the stands and the infield, last, so they find the ground left.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(1940,[Vector2(30.0,50.0),Vector2(70.0,100.0)],{"broadleaf":0.7,"palm":0.15,"conifer":0.15},dressing_open,25.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1940
	tree_mix = {"broadleaf":0.7,"palm":0.2,"conifer":0.1}
	build_forest(rng,560)

# A lake in the infield inside Descida do Lago, which the corner is named for: the ground is
# carved into a shallow basin under a level sheet of water, with a gentle shore round it.
const LAKE := Vector2(70.0,42.0)
var lake_centre := Vector3.INF
var lake_heading := 0.0
var lake_level := 0.0
func build_rolling_heights() -> void:
	super.build_rolling_heights()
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
	return lake_reach(Vector2(location.x,location.z))>1.25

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
# outside, a run of stands behind it and houses up the slope beyond them.
const Dressing := preload("res://src/tracks/dressing.gd")
const CLIMB := Vector2(3420.0,3820.0)
func build_climb(dressing: Dressing) -> void:
	var side := -pit_side
	dressing.wall_run(CLIMB.x,CLIMB.y,side)
	for k in range(11):
		grandstand(CLIMB.x+22.0+k*35.0,side*28.0,31,8 if k%3==0 else 6,Color("#e0b23a") if k%2==0 else Color("#488369"),k%4==1,true)
	crowd_spots.append(verge_floor(CLIMB.x+200.0,side*32.0)+Vector3.UP*3.0)

# Stands on the left of the run down to the Senna S and round the outside of Curva do Sol.
func build_corner_stands() -> void:
	for at: float in [236.0,268.0]:
		grandstand(at,-30.0,28,5,Color("#488369"),true,true)
	var sol: Vector2 = bends[1]
	var side := outside_of(sol)
	var s := sol.x+20.0
	var k := 0
	while s<sol.y-10.0:
		grandstand(s,side*28.0,26,5,Color("#e0b23a") if k%2==0 else Color("#3d6fa5"),false,true)
		s += 36.0
		k += 1
	crowd_spots.append(verge_floor((sol.x+sol.y)*0.5,side*32.0)+Vector3.UP*3.0)

# A bank spot only has to be behind every barrier: the road along the top of the bank is nearer
# than trackside.gd allows for its own pieces.
func bank_free(dressing: Dressing, place: Transform3D, half: Vector2) -> bool:
	return clear_of_road(place.origin,BARRIER+1.5) and not in_pits(place.origin,1.0) and dressing.room_for(place.origin,half,place.basis)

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

# Hillside neighbourhoods of São Paulo pressed up to the circuit's edge: small houses of two
# and three storeys, packed close in bright paint and bare brick with flat roofs, climbing the
# slopes beyond Curva do Sol and outside Ferradura and Laranjinha.
const HOUSE_COLOURS := [Color("#e07a5f"),Color("#f2cc8f"),Color("#81b29a"),Color("#3d85c6"),Color("#e9e4d8"),
	Color("#b5654a"),Color("#a85544"),Color("#f4a259"),Color("#d16ba5"),Color("#c9c2b2")]
func build_neighbourhoods() -> void:
	var houses := Town.new(self,1941)
	# Houses keep off the stands already built.
	var built := Trackside.new(self)
	gather_boxes(self)
	built.mark_taken()
	for rects: Array in built.taken.values():
		for rect: Rect2 in rects: houses.claim(rect)
	houses.wall_colours = HOUSE_COLOURS
	houses.pitched_share = 0.0
	houses.floors = Vector2i(1,3)
	houses.tall_share = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1942
	# [from, to, side, nearest lane]
	for patch: Array in [[bends[1].y-40.0,bends[2].x-160.0,outside_of(bends[1]),62.0],
			[bends[3].x-60.0,bends[4].y+40.0,outside_of(bends[3]),62.0],
			[CLIMB.x,CLIMB.y,-pit_side,52.0]]:
		var s: float = patch[0]
		var column := 0
		while s<patch[1]:
			var lane: float = patch[3]+rng.randf_range(0.0,10.0)
			var row := 0
			while lane<210.0:
				# Plots stray from their rows and turn this way and that, with gaps for yards.
				var p := road(s+rng.randf_range(-4.0,4.0),float(patch[2])*(lane+rng.randf_range(-4.0,4.0)))
				if rng.randf()>0.12:
					houses.plot(Vector2(p.x,p.z),rng.randf_range(6.0,12.0),rng.randf_range(7.0,13.0),atan2(-direction(s).x,-direction(s).z)+rng.randf_range(-0.45,0.45))
				lane += rng.randf_range(10.0,15.0)
				# A street every few houses up the slope.
				row += 1
				if row%4==0: lane += 8.0
			# And streets running up it.
			column += 1
			s += rng.randf_range(10.0,14.0)+(9.0 if column%5==0 else 0.0)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# São Paulo all round, its towers highest toward the city centre to the north.
	return [[320,70,"city",2.4,0.45],[70,320,"city",1.2,0.5]]
