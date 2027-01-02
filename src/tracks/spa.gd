extends "res://src/tracks/mapped_city.gd"

# Metres in the local plane, oriented along the start straight.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/be-1925.geojson
const POINTS := [
	Vector2(0,0), Vector2(0,-228.26), Vector2(3.38,-236.57), Vector2(11.67,-240.91),
	Vector2(22.59,-238.88), Vector2(31.14,-230.26), Vector2(54.21,-195.39), Vector2(111.27,-112.61),
	Vector2(135.78,-67.69), Vector2(158.46,-16.01), Vector2(176.85,33.73), Vector2(187.38,80.23),
	Vector2(235.14,345.47), Vector2(239.98,361.56), Vector2(251.66,383.24), Vector2(272.08,422.74),
	Vector2(278.22,444.96), Vector2(279.27,470.93), Vector2(277.01,492.69), Vector2(270.96,515.09),
	Vector2(254.71,553.56), Vector2(249.94,567.73), Vector2(247.56,582), Vector2(247.09,602.22),
	Vector2(253.36,763.49), Vector2(257.45,866), Vector2(254.41,901.66), Vector2(250.79,927.38),
	Vector2(241.34,966.67), Vector2(182.17,1207.51), Vector2(93.22,1573.72), Vector2(71.05,1661.3),
	Vector2(65.13,1674.18), Vector2(55.13,1686.51), Vector2(41.63,1693.25), Vector2(25.8,1696.34),
	Vector2(8.18,1695.85), Vector2(-4.23,1698.99), Vector2(-14.9,1704.91), Vector2(-27.12,1716.1),
	Vector2(-34.17,1730.12), Vector2(-62.6,1821.93), Vector2(-71.04,1835.8), Vector2(-81.22,1846.87),
	Vector2(-99.13,1855.3), Vector2(-116.29,1858.15), Vector2(-405.81,1882.44), Vector2(-422.06,1880.42),
	Vector2(-435.38,1873.3), Vector2(-446.9,1861.32), Vector2(-453.52,1846.64), Vector2(-454.78,1830.29),
	Vector2(-451.24,1816.56), Vector2(-444.68,1803.41), Vector2(-433.89,1793.85), Vector2(-419.61,1785.76),
	Vector2(-404.12,1783.24), Vector2(-281.4,1779.28), Vector2(-265.82,1774.89), Vector2(-254.66,1767.96),
	Vector2(-245.7,1757.47), Vector2(-238.46,1742.28), Vector2(-212.93,1610.76), Vector2(-198.81,1559.17),
	Vector2(-145.91,1405.29), Vector2(-113.43,1318.23), Vector2(-108.53,1302.98), Vector2(-106.76,1284.65),
	Vector2(-108.7,1267.78), Vector2(-114.51,1247.55), Vector2(-123.61,1229.65), Vector2(-135.96,1214.12),
	Vector2(-151.2,1201.8), Vector2(-203.35,1167.04), Vector2(-225.4,1157.48), Vector2(-247.44,1152.02),
	Vector2(-271.39,1149.18), Vector2(-293.1,1150.7), Vector2(-320.92,1157.04), Vector2(-342.16,1167.16),
	Vector2(-368.71,1183.97), Vector2(-493.56,1282.77), Vector2(-604.82,1370.54), Vector2(-624.82,1382.64),
	Vector2(-643.47,1388.22), Vector2(-664.65,1388.12), Vector2(-683.3,1383.45), Vector2(-698.46,1375.4),
	Vector2(-711.59,1363.66), Vector2(-720.95,1350.48), Vector2(-734.26,1324.66), Vector2(-744.73,1310.85),
	Vector2(-759.91,1298.56), Vector2(-777.69,1290.8), Vector2(-795.82,1286.94), Vector2(-814.17,1288.6),
	Vector2(-828.51,1294.21), Vector2(-846.78,1302.44), Vector2(-1006.4,1386.06), Vector2(-1019.19,1388.98),
	Vector2(-1032.55,1388.62), Vector2(-1046.46,1384.24), Vector2(-1059.8,1375.44), Vector2(-1068.64,1363.07),
	Vector2(-1101.77,1289.13), Vector2(-1121.19,1245.47), Vector2(-1123.31,1229.78), Vector2(-1124.48,1211.56),
	Vector2(-1122.29,1195.91), Vector2(-1117.3,1178.79), Vector2(-1109.19,1162.94), Vector2(-1096.01,1145.77),
	Vector2(-1081.05,1133.21), Vector2(-1061.7,1117.14), Vector2(-1032.65,1092.68), Vector2(-992.97,1068.92),
	Vector2(-953.98,1050.79), Vector2(-900.2,1032.81), Vector2(-815.08,1010.89), Vector2(-768.73,1004.28),
	Vector2(-732.3,1004.02), Vector2(-549.82,1011.39), Vector2(-522.16,1010.33), Vector2(-494.23,1006.35),
	Vector2(-466.78,999.8), Vector2(-441.08,990.32), Vector2(-415.93,979.37), Vector2(-376.98,955.32),
	Vector2(-342.38,930.45), Vector2(-262.91,872.76), Vector2(-247.09,859.41), Vector2(-233.01,843.4),
	Vector2(-219.29,821.03), Vector2(-211.2,798.51), Vector2(-201.43,733.41), Vector2(-190.4,661.85),
	Vector2(-175.77,573.01), Vector2(-167.14,541.84), Vector2(-155.14,505.8), Vector2(-141.96,473.53),
	Vector2(-129.95,446.59), Vector2(-70.48,324.28), Vector2(-64.58,317.41), Vector2(-56.69,314.63),
	Vector2(-48.39,316.96), Vector2(-37.07,325.88), Vector2(-24.28,333.21), Vector2(-14.5,336.38),
	Vector2(-5.07,333.33), Vector2(0.55,326.95), Vector2(2.4,315.32), Vector2(-0.44,216.48)
]
const BENDS := [
	[1,6,"LA SOURCE"], [12,15,"EAU ROUGE"], [15,23,"RAIDILLON"],
	[31,40,"LES COMBES"], [41,45,"MALMEDY"], [46,56,"BRUXELLES"],
	[57,61,"NO NAME"], [65,80,"POUHON"], [82,97,"FAGNES"],
	[98,103,"STAVELOT"], [105,113,"PAUL FRÈRE"],
	[129,134,"BLANCHIMONT"], [141,150,"BUS STOP"]
]
# The middle of the Formula 1 pit lane in the plane of POINTS, from OpenStreetMap (© OpenStreetMap
# contributors, ODbL), fitted to the route: out of the Bus Stop, inside its second turn, past the
# garages, then across the inside of La Source to the descent. The game's road is wider than the
# real one, so the turn at La Source is one arc that ends further from the road than the real lane.
const PIT_LANE := [
	Vector2(-39.2,324.5), Vector2(-32.3,333.8), Vector2(-24.2,340.1), Vector2(-17.1,345.4), Vector2(-12.9,347.7),
	Vector2(-8.2,349.5), Vector2(-4.0,350.4), Vector2(1.5,350.3), Vector2(5.9,349.2), Vector2(9.4,347.6),
	Vector2(12.6,345.4), Vector2(16.5,341.9), Vector2(18.8,338.8), Vector2(21.4,333.9), Vector2(22.9,329.8),
	Vector2(23.7,325.0), Vector2(25.3,307.7), Vector2(26.1,292.1), Vector2(26.2,267.7), Vector2(26.2,239.0),
	Vector2(26.3,231.4), Vector2(25.4,224.8), Vector2(21.0,204.7), Vector2(16.5,184.7), Vector2(15.4,179.5),
	Vector2(13.5,172.3), Vector2(13.3,160.1), Vector2(13.6,147.9), Vector2(13.5,63.1), Vector2(15.3,-151.4),
	Vector2(15.2,-173.0), Vector2(15.9,-178.0), Vector2(18.0,-182.6), Vector2(21.2,-186.5), Vector2(25.4,-189.3),
	Vector2(30.2,-190.8), Vector2(35.3,-190.9), Vector2(40.2,-189.6), Vector2(44.5,-187.0), Vector2(47.9,-183.4),
	Vector2(60.9,-165.0), Vector2(66.6,-156.8), Vector2(72.2,-148.6), Vector2(77.8,-140.5), Vector2(83.4,-132.3)
]
const LAP_METRES := 7004.0
# Lap distance and altitude in metres: EU-DEM 25 m elevation sampled every 40 m along the mapped
# trace through OpenTopoData and gently smoothed, with the Route du Circuit underpass dip before
# the Bus Stop bridged smoothly. Preserves the 39 m drop into Eau Rouge, the steep climb and blind
# crest at Raidillon, the 471 m peak at Les Combes, and the 365 m low at Stavelot.
# https://www.opentopodata.org/datasets/eudem/
const PROFILE := [
	Vector2(0,417.5), Vector2(40,418.3), Vector2(80,420.4), Vector2(120,423.9), Vector2(160,427.6), Vector2(200,430.5),
	Vector2(240,430.9), Vector2(280,427.9), Vector2(320,425.2), Vector2(360,422.9), Vector2(400,420.8), Vector2(440,419.1),
	Vector2(480,418.1), Vector2(520,416.4), Vector2(560,412.6), Vector2(600,408.4), Vector2(640,405.9), Vector2(680,402.5),
	Vector2(720,399.6), Vector2(760,397.3), Vector2(800,395.0), Vector2(840,393.2), Vector2(880,392.3), Vector2(900,392.2),
	# Local reconstruction within the coarse DEM. Compression, steep run
	# and easing crest based on the circuit's 17% grade and ~40 m rise.
	Vector2(930,393.5), Vector2(960,396.6), Vector2(1000,402.4), Vector2(1040,409.0), Vector2(1080,415.8),
	Vector2(1120,422.4), Vector2(1160,428.0), Vector2(1200,431.5), Vector2(1240,432.9), Vector2(1280,433.4),
	Vector2(1320,434.1), Vector2(1360,435.3), Vector2(1400,436.9), Vector2(1440,438.3), Vector2(1480,439.0), Vector2(1520,439.4), Vector2(1560,439.6), Vector2(1600,439.9), Vector2(1640,440.4),
	Vector2(1680,441.0), Vector2(1720,441.7), Vector2(1760,443.5), Vector2(1800,445.8), Vector2(1840,448.2), Vector2(1880,451.3),
	Vector2(1920,454.2), Vector2(1960,455.8), Vector2(2000,456.6), Vector2(2040,456.6), Vector2(2080,456.7), Vector2(2120,458.0),
	Vector2(2160,459.8), Vector2(2200,461.4), Vector2(2240,462.5), Vector2(2280,462.2), Vector2(2320,460.3), Vector2(2360,459.3),
	Vector2(2400,461.7), Vector2(2440,466.0), Vector2(2480,469.3), Vector2(2520,470.8), Vector2(2560,471.5), Vector2(2600,470.8),
	Vector2(2640,468.9), Vector2(2680,466.8), Vector2(2720,464.9), Vector2(2760,463.8), Vector2(2800,462.5), Vector2(2840,460.1),
	Vector2(2880,456.7), Vector2(2920,452.1), Vector2(2960,448.7), Vector2(3000,447.6), Vector2(3040,446.2), Vector2(3080,444.4),
	Vector2(3120,441.8), Vector2(3160,438.5), Vector2(3200,434.8), Vector2(3240,431.2), Vector2(3280,426.6), Vector2(3320,422.0),
	Vector2(3360,419.4), Vector2(3400,417.3), Vector2(3440,414.8), Vector2(3480,412.3), Vector2(3520,410.0), Vector2(3560,407.6),
	Vector2(3600,405.4), Vector2(3640,403.3), Vector2(3680,400.9), Vector2(3720,397.9), Vector2(3760,394.1), Vector2(3800,390.0),
	Vector2(3840,386.3), Vector2(3880,383.4), Vector2(3920,381.6), Vector2(3960,380.2), Vector2(4000,379.0), Vector2(4040,377.9),
	Vector2(4080,376.9), Vector2(4120,376.5), Vector2(4160,377.0), Vector2(4200,378.3), Vector2(4240,379.9), Vector2(4280,381.9),
	Vector2(4320,383.9), Vector2(4360,383.8), Vector2(4400,381.5), Vector2(4440,378.7), Vector2(4480,376.3), Vector2(4520,374.5),
	Vector2(4560,373.9), Vector2(4600,375.1), Vector2(4640,376.1), Vector2(4680,376.6), Vector2(4720,377.0), Vector2(4760,377.7),
	Vector2(4800,378.1), Vector2(4840,375.7), Vector2(4880,371.0), Vector2(4920,367.1), Vector2(4960,365.3), Vector2(5000,365.5),
	Vector2(5040,368.8), Vector2(5080,373.6), Vector2(5120,376.4), Vector2(5160,376.9), Vector2(5200,376.0), Vector2(5240,375.2),
	Vector2(5280,376.3), Vector2(5320,378.9), Vector2(5360,381.7), Vector2(5400,383.7), Vector2(5440,384.8), Vector2(5480,385.4),
	Vector2(5520,386.0), Vector2(5560,386.6), Vector2(5600,387.8), Vector2(5640,389.6), Vector2(5680,391.5), Vector2(5720,392.8),
	Vector2(5760,393.7), Vector2(5800,394.9), Vector2(5840,397.4), Vector2(5880,400.3), Vector2(5920,402.0), Vector2(5960,401.3),
	Vector2(6000,398.5), Vector2(6040,395.4), Vector2(6080,394.5), Vector2(6120,397.0), Vector2(6160,400.5), Vector2(6200,402.9),
	Vector2(6240,404.3), Vector2(6280,406.0), Vector2(6320,408.3), Vector2(6360,410.3), Vector2(6400,412.3), Vector2(6440,414.2),
	Vector2(6480,415.0), Vector2(6520,415.0), Vector2(6560,414.7), Vector2(6600,414.9), Vector2(6640,415.3), Vector2(6680,415.8),
	Vector2(6720,416.3), Vector2(6760,416.9), Vector2(6800,417.4), Vector2(6840,417.8), Vector2(6880,418.0), Vector2(6920,418.2),
	Vector2(6960,418.0), Vector2(7000,417.6), Vector2(7004,417.5)
]

const Map := preload("res://src/tracks/spa_map.gd")
# Wall colours of the mapped buildings: Ardennes stone/cream, concrete pit complex, dark glass
# hospitality/hotel, and terracotta brick of the Endurance pit building.
const FACADES := [Color("#d9d2c2"),Color("#9a9da0"),Color("#5d6a75"),Color("#625e56")]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.498,-0.867)
	land_tint = Color("#344d33")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 18.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Real Formula 1 sectors: Sector 1 ends on the Kemmel Straight before Les Combes,
	# Sector 2 ends exiting Paul Frère toward Blanchimont.
	sector_splits = Vector2(bends[3].x-120.0-LINE,bends[10].y+80.0-LINE)/length_m
	# Pit in at the Bus Stop, out after La Source. The two parts away from the road follow
	# PIT_LANE; the pit limit covers the straight part between them.
	pit_from = -378.0
	pit_to = 372.0
	pit_taper = 20.0
	# Cars making a stop keep to the inside into the Bus Stop.
	pit_cross_from = -230.0
	# At 14 m/s some cars ran wide into the start of the lane's wall.
	pit_entry_speed = 12.0
	pit_box_from = -100.0
	pit_limit_from = 200.0
	pit_limit_to = 548.0
	for point: Vector2 in PIT_LANE: pit_survey.append(point*plan_scale)
	pit_stretches = [Vector2(20,200),Vector2(518,730)]
	# The road bends hard beside both ends of the lane, so its own path takes over within metres.
	pit_path_join = 8.0
	sprint_finish = bends[2].y+75
	apply_profile(PROFILE,LAP_METRES)
	# Subtle real-life corner camber: positive camber at La Source, Pouhon, Stavelot and Paul
	# Frère, and the off-camber drop at Bruxelles (Rivage). Localized banking only
	# subdivides these corners so straight-line geometry stays lean.
	apply_banking([
		[bends[0].x,bends[0].y,3.0],
		[bends[5].x,bends[5].y,-3.0],
		[bends[7].x,bends[7].y,4.0],
		[bends[9].x,bends[9].y,3.5],
		[bends[10].x,bends[10].y,3.5]
	],45.0)
	# The foot of the dip between La Source and Raidillon, where the road crosses the stream.
	var lowest := INF
	for i in range(floori(bends[0].y/STEP),ceili(bends[2].x/STEP)):
		if centres[i].y<lowest:
			lowest = centres[i].y
			eau_rouge_station = i*STEP

func _init() -> void:
	# The road runs along wooded Ardennes hillsides: rolling ground that rises into hills away
	# from it, rather than a plain below it.
	rolling_terrain = true
	shared_footbridges = false
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 50.0
	upland_rise = 0.0
	upland_reach = Vector2(50.0,240.0)
	upland_grade = 0.32
	upland_seed = 1921
	# Deeper Ardennes hillside green and Spa's Belgian yellow-and-red kerbs.
	grass_color = Color("#526b42")
	verge_color = Color("#627b48")
	curb_light = Color("#e6c229")
	curb_dark = Color("#c8322b")

# The Eau Rouge stream crosses under the road at the foot of the dip, in a valley of its own.
var eau_rouge_station := 0.0
# The stream's course, its bed's height in y, from one side of the road to the other.
var stream := PackedVector3Array()
const STREAM_REACH := 460.0
# The bed lies this far below the road where the road crosses it, and falls this much a metre.
const STREAM_DEPTH := 5.0
const STREAM_FALL := 0.022
# The valley's sides climb this steeply from a bed this many metres either side of the stream.
const VALLEY_GRADE := 0.3
const BED_HALF := 5.0

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	lay_stream()
	if stream.size()<2: return
	# Carve the valley: never raise the ground, only lower it toward the stream.
	var lo := Vector2(INF,INF)
	var hi := Vector2(-INF,-INF)
	for point in stream:
		lo = lo.min(Vector2(point.x,point.z))
		hi = hi.max(Vector2(point.x,point.z))
	var margin := 160.0
	# Other parts of the road nearby, which the valley must not undercut.
	var others := PackedVector2Array()
	for j in range(0,centres.size()-1,3):
		var p := Vector2(centres[j].x,centres[j].z)
		if absf(wrapf(j*STEP-eau_rouge_station,-length_m/2,length_m/2))<200.0: continue
		if p.x>lo.x-margin-150.0 and p.x<hi.x+margin+150.0 and p.y>lo.y-margin-150.0 and p.y<hi.y+margin+150.0: others.append(p)
	var x0 := maxi(0,floori((lo.x-margin-hill_origin.x)/grid_spacing))
	var x1 := mini(hill_columns-1,ceili((hi.x+margin-hill_origin.x)/grid_spacing))
	var z0 := maxi(0,floori((lo.y-margin-hill_origin.y)/grid_spacing))
	var z1 := mini(hill_rows-1,ceili((hi.y+margin-hill_origin.y)/grid_spacing))
	for z in range(z0,z1+1):
		for x in range(x0,x1+1):
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var best := INF
			var level := 0.0
			for k in range(stream.size()-1):
				var a := Vector2(stream[k].x,stream[k].z)
				var b := Vector2(stream[k+1].x,stream[k+1].z)
				var t := clampf((at-a).dot(b-a)/maxf((b-a).length_squared(),0.001),0.0,1.0)
				var d := at.distance_to(a.lerp(b,t))
				if d<best:
					best = d
					level = lerpf(stream[k].y,stream[k+1].y,t)
			var floor_y := level+maxf(0.0,best-BED_HALF)*VALLEY_GRADE
			var near := INF
			for p in others: near = minf(near,at.distance_to(p))
			var k := z*hill_columns+x
			var carved := minf(hill_heights[k],floor_y)
			hill_heights[k] = lerpf(hill_heights[k],carved,smoothstep(50.0,150.0,near))

# The stream runs square across the road at the foot of the dip, then wanders away down its
# valley on one side and up toward its source on the other. It stops well short of any other
# part of the road.
func lay_stream() -> void:
	stream.clear()
	var crossing := road(eau_rouge_station)
	var out := across(eau_rouge_station)
	var ahead := direction(eau_rouge_station)
	ahead.y = 0.0
	ahead = ahead.normalized()
	var bed := crossing.y-STREAM_DEPTH
	# Downstream is the side where the ground lies lower, 300 m out.
	var left := forest_floor(crossing-out*300.0).y
	var right := forest_floor(crossing+out*300.0).y
	var down := -1.0 if left<right else 1.0
	var halves := []
	for side: float in [-1.0,1.0]:
		var half := PackedVector3Array()
		var t := 0.0
		while t<=STREAM_REACH:
			var wander := 16.0*sin(t/62.0)*smoothstep(50.0,140.0,t)
			var at := crossing+out*side*t+ahead*wander
			if t>60.0 and not clear_of_other_road(at,eau_rouge_station,150.0): break
			at.y = bed-STREAM_FALL*t if side==down else bed+STREAM_FALL*0.6*t
			half.append(at)
			t += 10.0
		halves.append(half)
	for k in range(halves[0].size()-1,0,-1): stream.append(halves[0][k])
	stream.append_array(halves[1])

# Whether a point lies margin metres from every part of the road except within 200 m of station s.
func clear_of_other_road(location: Vector3, s: float, margin: float) -> bool:
	for j in range(0,centres.size()-1,3):
		if absf(wrapf(j*STEP-s,-length_m/2,length_m/2))<200.0: continue
		if Vector2(centres[j].x-location.x,centres[j].z-location.z).length_squared()<margin*margin: return false
	return true

# Outside run-off at La Source, Eau Rouge/Raidillon, Les Combes, Malmedy, Bruxelles, No Name,
# Pouhon, Fagnes, Stavelot, Paul Frère and Blanchimont. The Bus Stop's is its escape road, on the
# left (track_boundaries.gd); the pit lane is on its right.
func minimum_reach(s: float, side: float) -> float:
	# Allow space for the bank beyond wider runoff without moving
	# the tree line on the straights. The stream cuts below Raidillon.
	if boundaries!=null and boundaries.at(s,side).apron:
		return maxf(embankment_width,wall_at(s,side)+13.5)
	return embankment_width

func has_outside_runoff(s: float) -> bool:
	for i in range(12):
		if s>=bends[i].x-15 and s<=bends[i].y+10: return true
	return false

# The Bus Stop trap lies beyond the asphalt escape area (track_boundaries.gd).
func runoff_paved_at(s: float) -> bool:
	var at := fposmod(s,length_m)
	if at>=bends[7].x+110 and at<=bends[7].y+12: return true
	for i in [1,2,11,12]:
		if at>=bends[i].x-18 and at<=bends[i].y+12: return true
	return false

# Surface transitions estimated from the 2026 onboard, checked against 2024 and 2025.
# Lanes are measured from the outside of the kerb. Keep the existing walls and drains.
const Ground := Boundary.Ground
func spa_layers(s: float, side: float, cell: Boundary.Section, inner: float) -> bool:
	var drain := maxf(inner,cell.wall-0.23)
	var band := 0.0
	var middle := Ground.ASPHALT
	var last := Ground.ASPHALT
	if side<0 and s>=bends[1].x-12 and s<bends[2].y:
		band = drain-inner
	elif side>0 and s>=bends[2].x-42 and s<bends[2].x+120:
		# Leave the grass wedge on the inside of the climb.
		cell.apron = false
		return true
	elif side>0 and s>=bends[2].x+120 and s<bends[2].y+90:
		band = drain-inner
	elif side<0 and s>=bends[3].x+84 and s<bends[3].y:
		band = 4.0
	elif side>0 and s>=bends[7].x-90 and s<bends[7].y+42:
		band = 1.15
		if s<bends[7].x+110:
			middle = Ground.SHALLOW
			last = Ground.DEEP
	elif side>0 and s>=bends[11].x-32 and s<bends[11].y+102:
		band = 1.35
	elif side>0 and s>=bends[12].x and s<bends[12].x+38:
		band = 4.0
	elif side<0 and s>=bends[12].x-52 and s<bends[12].y:
		band = 4.4 if s<bends[12].x+46 else 3.2
	elif cell.kind==Boundary.Kerb.EXIT and cell.corner in [1,5,7,9,10,11]:
		band = 0.38 if cell.corner==1 else 0.82
		middle = Ground.SHALLOW
		last = Ground.DEEP
	else:
		return false
	cell.apron = true
	var lip := minf(inner+band,drain)
	cell.layers = Vector4i(Ground.PAINT,middle,last,Ground.DRAIN)
	cell.ends = Vector4(lip,minf(lip+2.1,drain),drain,cell.wall)
	return true

const APRON_RED := Color("#b5332b")
const APRON_YELLOW := Color("#d9b426")
const GREEN := Color("#088653")
const WHITE := Color("#eee8d9")
const BLACK := Color("#33353a")
# Each pair is the outer fraction of a longitudinal band and its colour.
const CLIMB := [[0.18,APRON_RED],[0.35,BLACK],[0.51,APRON_RED],[0.68,BLACK],[0.82,APRON_RED],[0.86,WHITE],[1.0,APRON_YELLOW]]
const CREST := [[0.18,BLACK],[0.23,WHITE],[0.52,BLACK],[0.76,APRON_YELLOW],[1.0,APRON_RED]]
const KEMMEL := [[0.42,APRON_YELLOW],[0.5,WHITE],[0.78,APRON_RED],[1.0,BLACK]]
const CHICANE := [[0.24,GREEN],[0.65,APRON_RED],[0.73,WHITE],[1.0,APRON_YELLOW]]
const ISLAND := [[0.25,APRON_RED],[0.51,GREEN],[0.62,WHITE],[1.0,APRON_YELLOW]]
var bus_stop_colour := Color("#00a764")

func draw_apron_paint(s: float, side: float, near: Vector2, far: Vector2) -> bool:
	var bands: Array = [[1.0,GREEN]]
	if s>=bends[1].x-12 and s<bends[2].y+90:
		if side>0: bands = KEMMEL
		elif s<bends[2].x+87: bands = CLIMB
		else: bands = CREST
	elif s>=bends[12].x-52 and s<bends[12].y:
		if side>0: bands = [[1.0,bus_stop_colour]]
		elif s<bends[12].x+46: bands = CHICANE
		else: bands = ISLAND
	elif s<bends[0].y+20: bands = [[1.0,APRON_RED]]
	elif s>=bends[3].x and s<bends[3].y and side<0: bands = [[1.0,APRON_YELLOW]]
	paint_bands(s,side,near,far,bands)
	return true

func paint_bands(s: float, side: float, near: Vector2, far: Vector2, bands: Array) -> void:
	# Keep the colour boundaries continuous when a kerb starts or ends. Only the
	# innermost stripe changes width to accommodate the kerb.
	var at := Vector2(near.x,far.x)
	var origin := at
	if bands==CLIMB or bands==CREST or bands==KEMMEL:
		origin = Vector2(edge_at(s,side),edge_at(s+STEP,side))+Vector2.ONE*Boundary.WIDTH[Boundary.Kerb.EXIT]
	var start := 0.0
	for band: Array in bands:
		var end: float = band[0]
		var to := origin.lerp(Vector2(near.y,far.y),end)
		var a := Vector2(at.x,to.x)
		var b := Vector2(at.y,to.y)
		_draw_strip(s,s+STEP,a*side,b*side,0.009,band[1],Pavement.APRON,Vector4.ZERO,false,true,Vector2(start,end))
		at = to
		start = end

# The bright shoulder stops at the white divider, leaving the pit lane itself clear.
func build_pit_lines(chalk: Color) -> void:
	super.build_pit_lines(chalk)
	for i in range(ceili(pit_taper/STEP)):
		var d := i*STEP
		var s := LINE+pit_from+d
		var a := edge_at(s,pit_side)
		var b := edge_at(s+STEP,pit_side)
		var outer := maxf(a,pit_divider(d)-0.12)
		var end := maxf(b,pit_divider(d+STEP)-0.12)
		if outer>a or end>b:
			_draw_strip(s,s+STEP,Vector2(a,outer),Vector2(b,end),0.026,GREEN,Pavement.MARKING)

# Keep the racing-line shader and its evolving rubber. Darken the worn braking patches
# in the existing road vertices, with a short transition onto each resurfaced section.
func asphalt_color(s: float) -> Color:
	var base := super.asphalt_color(s)
	for j in [0,3,5,7,8,12]:
		var d: float = s-bends[j].x
		if d>=-108 and d<24:
			return base.darkened(0.085*smoothstep(-108,-60,d)*(1.0-smoothstep(-12,24,d)))
	return base

# Ground-level distance boards. Numerals share the static scenery batch so the
# second side of a braking zone costs no extra Label3D nodes.
const DIGITS := {
	"0":[0,1,2,3,4,5], "1":[1,2], "2":[0,1,6,4,3], "5":[0,5,6,2,3]
}
const SEGMENTS := [Vector2(0,2),Vector2(1,1),Vector2(1,-1),Vector2(0,-2),
	Vector2(-1,-1),Vector2(-1,1),Vector2.ZERO]
func build_distance_board(corner: int, station: float, side: float, distance: int, _compact: bool) -> void:
	if corner not in [3,7,12]:
		super.build_distance_board(corner,station,side,distance,false)
		return
	var caption := str(distance)
	var paint := material(Color.WHITE)
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var basis := Basis(Vector3.UP,atan2(-direction(station).x,-direction(station).z))
	for flank: float in [-1.0,1.0]:
		if pit_beside(station) and flank==pit_side: continue
		var lane := flank*(edge_at(station,flank)+2.65)
		var foot := verge_floor(station,lane)
		if not clear_of_road(foot,half_width+1.1): continue
		var pose := Transform3D(basis,foot+Vector3.UP*0.51)
		scenery.add_box(Vector3(1.88,1.02,0.14),pose,paint,flat,false,Color("#155790"))
		for i in range(caption.length()):
			var x := (i-(caption.length()-1)*0.5)*0.53
			for bar: int in DIGITS[caption[i]]:
				var p: Vector2 = SEGMENTS[bar]*0.167
				var size := Vector3(0.41,0.088,0.025) if p.x==0 else Vector3(0.088,0.34,0.025)
				scenery.add_box(size,pose.translated_local(Vector3(x+p.x,p.y,0.08)),paint,flat,false,WHITE)

func tree_excluded(s: float,side: float) -> bool:
	# The pit lane leaves the road at the Bus Stop and comes back to it after La Source.
	if side*pit_side>0 and (s<LINE+pit_to+20.0 or s>length_m+LINE+pit_from-20.0): return true
	return s<LINE+300 or s>length_m-220 or (s>bends[1].x-90 and s<bends[2].y+55)

func build_scenery() -> void:
	build_start_bridge("S P A   /   F R A N C O R C H A M P S")
	build_corner_boards(BENDS,[0,3,5,7,8,12])
	build_buildings(Map.FOOTPRINTS,FACADES)
	taken_ground.append_array(building_rects)
	sign_at(bends[2].y+160,14,"KEMMEL",7,1.55)
	# F1 pit garages on the right of the start/finish straight; every stand is on the official
	# map (STANDS).
	build_pit_garages(Color("#823f33"))
	build_stands()
	build_stream()
	build_landmarks()
	build_spruce_plantation()
	build_campsite()
	build_dressing()
	# Follow the mapped tree line down to Pouhon and along the return
	# from Paul Frère. Preserve gaps at clearings and spectator banks.
	for j in [2,6,10,11]:
		for side: float in [-1,1]:
			# Kemmel already has plantation rows behind the right-hand verge.
			for depth in range(2 if j==2 else 3):
				var lane := side*((23.5 if j in [2,10,11] else 28.0)+depth*11.0)
				var s := bends[j].x-58.0+depth*4.0
				var end := bends[j+1].x-100.0
				while s<end:
					var at := verge_floor(s,lane)
					var kemmel: bool = j==2 and side>0 and s>bends[2].y+94
					if absf(lane)>wall_at(s,side)+4.0 and (kemmel or forest_at(flat(at))==FOREST) and tree_allowed(at):
						var height := (19.0 if kemmel else 15.0)+depth*3.5+2.0*sin(s*0.3)
						planted_rows.append(["conifer",s,lane,1,10.0,height])
					s += 6.5 if kemmel else 10.5
	# Ardennes spruce with some broadleaf, where OpenStreetMap maps the woods (spa_forest.gd,
	# mapped_tree_chance()); the count no longer sets the cover.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1925
	tree_mix = {"conifer":0.78,"broadleaf":0.22}
	build_forest(rng,790)

# The Eau Rouge in its valley: water over a stony bed from the foot of the road's embankment
# on each side, where it leaves a stone culvert under the road, wandering away down the valley.
const WATER := Color("#3d5b5e")
func build_stream() -> void:
	if stream.size()<2: return
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1926
	var stone := SphereMesh.new()
	stone.radial_segments = 6
	stone.rings = 2
	var mouths := []
	for k in range(stream.size()-1):
		var a := stream[k]
		var b := stream[k+1]
		var a_clear := clear_of_road(a,34.0)
		var b_clear := clear_of_road(b,34.0)
		# The culvert's mouth: where the stream comes out of the embankment.
		if a_clear!=b_clear: mouths.append([a if a_clear else b,(b-a) if a_clear else (a-b)])
		if not (a_clear and b_clear): continue
		var ahead := Vector3(b.x-a.x,0,b.z-a.z).normalized()
		var side := Vector3(-ahead.z,0,ahead.x)*2.3
		var corners: Array[Vector3] = []
		for p: Vector3 in [a-side,a+side,b-side,b+side]:
			corners.append(forest_floor(p)+Vector3.UP*0.14)
		add_quad(water,corners[0],corners[1],corners[2],corners[3])
		# Stones along the banks; the small ones go with Low graphics.
		for n in range(2):
			var bank := a.lerp(b,rng.randf())+side*rng.randf_range(1.0,1.5)*(1.0 if rng.randf()<0.5 else -1.0)
			var size := Vector3(rng.randf_range(0.6,1.6),rng.randf_range(0.35,0.8),rng.randf_range(0.5,1.3))
			var turn := Basis(Vector3.UP,rng.randf_range(0,TAU))
			scenery.add(stone,Transform3D(turn*Basis.from_scale(size),forest_floor(bank)),material(Color.WHITE),
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Color("#8d877a").lerp(Color("#5e5a52"),rng.randf()),0.0,-1.0,true)
	var mesh := MeshInstance3D.new()
	mesh.name = "EauRouge"
	var look := water_material(WATER)
	look.set_shader_parameter("height",0.03)
	water.set_material(look)
	mesh.mesh = water.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	for mouth: Array in mouths:
		var at: Vector3 = mouth[0]
		var out: Vector3 = mouth[1]
		out.y = 0.0
		var frame := Basis.looking_at(out.normalized())
		var foot := forest_floor(at)
		# A stone headwall round a dark arch, set into the embankment.
		var wall := Transform3D(frame,foot+frame*Vector3(0,1.3,0.6))
		scenery.add_box(Vector3(7.5,3.0,0.9),wall,material(Color("#8f897d")),GeometryInstance3D.SHADOW_CASTING_SETTING_ON,true)
		scenery.add_box(Vector3(2.6,1.7,0.2),wall*Transform3D(Basis.IDENTITY,Vector3(0,-0.45,-0.5)),material(Color("#26241f")),
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		scenery.add_box(Vector3(8.1,0.35,1.3),wall*Transform3D(Basis.IDENTITY,Vector3(0,1.6,0)),material(Color("#6f6a61")),
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON)

func build_landmarks() -> void:
	# The screen on the right comes into view just as the road drops out of sight.
	add_screen(bends[2].y+24.0,35.0)
	var paint := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Continuous dark glazing and pale projecting slab over the F1 garages.
	for i in range(6):
		var at := LINE-144.0+i*48.0
		var base := road(at,37.5)
		scenery.add_box(Vector3(25.0,0.65,47.95),Transform3D(Basis.IDENTITY,base+Vector3.UP*14.7),paint,flat,false,Color("#c2c6c9"))
		scenery.add_box(Vector3(1.25,4.6,47.4),Transform3D(Basis.IDENTITY,base+Vector3(-11.3,12.1,0)),paint,flat,false,Color("#30404c"))
	# Race Control tower at the La Source end of the garages, before the pit lane turns away.
	var ts := LINE+134.0
	var tf := forest_floor(road(ts,28.0))
	if clear_of_road(tf,22.0):
		var tb := Basis(Vector3.UP,atan2(-direction(ts).x,-direction(ts).z))
		scenery.add_box(Vector3(7.0,14.5,7.0),Transform3D(tb,tf+Vector3.UP*7.25),paint,shade,true,Color("#e4e0d5"))
		scenery.add_box(Vector3(9.4,3.4,9.4),Transform3D(tb,tf+Vector3.UP*15.5),paint,shade,false,Color("#394854"))
		scenery.add_box(Vector3(9.8,0.6,9.8),Transform3D(tb,tf+Vector3.UP*17.5),paint,shade,false,STAND_RED)
		scenery.add_box(Vector3(7.4,0.8,7.4),Transform3D(tb,tf+Vector3.UP*10.2),paint,flat,false,STAND_RED)
	# Keep the crest clear. Overhead boards frame the descent, Kemmel, the approach
	# to Pouhon and the last braking zone.
	for site: Array in [[bends[1].x-106.0,STAND_SLATE,WHITE],[bends[2].y+340.0,STAND_SLATE,APRON_YELLOW],
			[bends[7].x-170.0,STAND_SLATE,WHITE],[bends[12].x-240.0,APRON_YELLOW,STAND_RED]]:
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
		var half_span := maxf(wall_at(bs,-1),wall_at(bs,1))+2.5
		for side: float in [-1.0,1.0]:
			var foot := forest_floor(mid+right*side*half_span)
			var ph := maxf(2.0,deck_y+1.4-foot.y)
			scenery.add_box(Vector3(1.6,ph,2.4),Transform3D(basis,foot+Vector3.UP*(ph*0.5)),paint,shade,true,Color("#c7c4bc"))
		var span_len := half_span*2.0+1.6
		scenery.add_box(Vector3(span_len,2.2,2.6),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)),paint,shade,false,span_c)
		for face: float in [-1.34,1.34]:
			scenery.add_box(Vector3(span_len-2.0,0.65,0.08),Transform3D(basis,Vector3(mid.x,deck_y,mid.z)+along*face),paint,flat,false,stripe_c)

# Rows of spruce planted on the hillside on the right of the Kemmel straight, stopping well
# before the braking boards for Les Combes so the corner shows from the end of the climb. The
# left side is the general admission bank. The plantations come in blocks of different ages, with
# rides and clearings between them, so the straight reads as a forest edge rather than an
# avenue; a row runs only where OpenStreetMap maps woods.
func build_spruce_plantation() -> void:
	var from_s := bends[2].y+300.0
	var to_s := bends[3].x-300.0
	var s := from_s
	var block := 0
	while s<to_s-60.0:
		var length := minf(110.0+fposmod(block*67.0+23.0,90.0),to_s-s)
		var set_back := 31.0+fposmod(block*5.0+3.0,9.0)
		var height := 10.0+fposmod(block*3.1+1.7,5.0)
		for row in range(4):
			var spacing := 6.2
			var lane := set_back+row*8.5
			var first := s+fposmod(row*3.1,spacing)
			var count := 0
			for k in range(floori((length-row*1.5)/spacing)):
				var at := road(first+k*spacing,lane)
				if forest_at(Vector2(at.x,at.z))==FOREST:
					count += 1
					continue
				if count>1: planted_rows.append(["conifer",first+(k-count)*spacing,lane,count,spacing,height+row*0.35])
				count = 0
			var k_end := floori((length-row*1.5)/spacing)
			if count>1: planted_rows.append(["conifer",first+(k_end-count)*spacing,lane,count,spacing,height+row*0.35])
		s += length+45.0+fposmod(block*41.0,50.0)
		block += 1

# A campsite in a meadow beside the run to Malmedy, on the outside toward the Green Zone the
# official map signs there: tents, camper vans and flags on poles. Its ground is kept clear of
# trees (camp_ground).
var camp_ground := Rect2()
const CAMP_COLOURS := [Color("#d9772c"),Color("#3d6ea8"),Color("#5f8a3a"),Color("#c9b43c"),Color("#b8433b"),Color("#e2ddcf")]
const FLAGS := [[Color("#d9772c"),Color("#d9772c"),Color("#d9772c")],[Color("#c8312f"),Color("#c8312f"),Color("#c8312f")],
	[Color("#c8312f"),Color("#f2f0e8"),Color("#2d4f9b")],[Color("#3f7d45"),Color("#f2f0e8"),Color("#3f7d45")]]
func build_campsite() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1927
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var canvas := material(Color.WHITE)
	var middle := bends[3].y+(bends[4].x-bends[3].y)*0.5
	var side := outside_of(bends[4])
	for row in range(5):
		for k in range(9):
			var s := middle-56.0+k*14.0+rng.randf_range(-3.0,3.0)
			var lane := side*(52.0+row*11.0+rng.randf_range(-2.0,2.0))
			var foot := forest_floor(road(s,lane))
			if not clear_of_road(foot,44.0) or in_building(flat(foot),6.0) or on_seats(flat(foot)) or rng.randf()<0.12: continue
			camp_ground = Rect2(flat(foot),Vector2.ZERO).grow(5.0) if camp_ground.size==Vector2.ZERO else camp_ground.merge(Rect2(flat(foot),Vector2.ZERO).grow(5.0))
			var turn := Basis(Vector3.UP,atan2(-direction(s).x,-direction(s).z)+rng.randf_range(-0.5,0.5))
			var colour: Color = CAMP_COLOURS[rng.randi_range(0,CAMP_COLOURS.size()-1)]
			if rng.randf()<0.3:
				# A camper van, with a band of windows and an awning.
				scenery.add_box(Vector3(2.3,2.6,6.4),Transform3D(turn,foot+Vector3.UP*1.45),canvas,shade,true,Color("#ece9e0"))
				scenery.add_box(Vector3(2.35,0.6,4.0),Transform3D(turn,foot+Vector3.UP*2.0+turn*Vector3(0,0,0.6)),canvas,flat,false,Color("#3a4650"))
				scenery.add_box(Vector3(2.8,0.08,3.6),Transform3D(turn*Basis(Vector3.BACK,0.12),foot+Vector3.UP*2.4+turn*Vector3(2.5,0,0.4)),canvas,shade,false,colour,true)
			else:
				# A ridge tent: two sloping sides.
				var size := rng.randf_range(0.8,1.25)
				for slope: float in [-1.0,1.0]:
					var pose := Transform3D(turn*Basis(Vector3.BACK,-slope*0.75),foot+Vector3.UP*0.62*size+turn*Vector3(slope*0.5*size,0,0))
					scenery.add_box(Vector3(1.6*size,0.06,2.8*size),pose,canvas,shade,false,colour,true)
			if rng.randf()<0.22:
				# A flag on a pole over the pitch.
				var pole := foot+turn*Vector3(1.8,0,1.5)
				scenery.add_box(Vector3(0.08,6.0,0.08),Transform3D(Basis.IDENTITY,pole+Vector3.UP*3.0),canvas,flat,true,Color("#c9c6bd"),true)
				var flag: Array = FLAGS[rng.randi_range(0,FLAGS.size()-1)]
				for band in range(3):
					var piece := Transform3D(turn,pole+Vector3.UP*(5.55-band*0.36)+turn*Vector3(0.0,0,-0.85))
					scenery.add_box(Vector3(0.04,0.36,1.6),piece,canvas,flat,false,flag[band],true)

# Stands and general admission banks on the official F1 ticket map
# (https://ticketing.formula1.com/_astro/circuit-Belgium_nhig0g_1s8iNl.svg, the 2027 edition),
# fitted to this lap by its track line (37 m rms over the whole lap). Each stand is placed by the
# front edge of its outline on the map. Where OpenStreetMap maps the stand (Tribune F1, Tribune
# Endurance, Grandstand Silver 1, Tribune RX, Tribune Raidillon and three at La Source,
# (c) OpenStreetMap contributors, ODbL), its outline sets the lap distances and the distance from
# the road; elsewhere the front stands just behind the barrier, or behind the run-off where a
# corner has one. The map draws the road far wider than it is, so it gives no set-back.
# [name, lap distance from, to, side (-1 the driver's left), front metres from the centreline,
# depth in metres, covered]
const STANDS := [
	["Gold 1 Pit",6855.0,7031.0,-1.0,24.0,23.0,true],
	["Gold 9 Bis",44.0,125.0,-1.0,24.0,14.0,false],
	["Gold 9",132.0,206.0,-1.0,24.0,14.0,true],
	["Gold 8",228.0,256.0,-1.0,52.0,22.0,false],
	["Gold 7",258.0,318.0,-1.0,42.0,18.0,true],
	["Gold 7 Ter",330.0,372.0,-1.0,34.0,14.0,false],
	["Silver 1",443.0,557.0,-1.0,34.0,19.0,false],
	["Gold 2",559.0,655.0,-1.0,27.0,30.0,true],
	["Fan Zone",713.0,833.0,-1.0,62.0,25.0,false],
	["Gold 4",995.0,1034.0,-1.0,40.0,15.0,false],
	["Gold 5",990.0,1050.0,1.0,30.0,12.0,false],
	["Gold 3",1042.0,1209.0,-1.0,36.0,30.0,true],
	["Combes 1",2530.0,2591.0,-1.0,26.0,16.0,false],
	["Combes 2",2603.0,2676.0,-1.0,26.0,16.0,true],
	["Combes 3",2689.0,2751.0,-1.0,26.0,16.0,true],
	["Combes 4",2763.0,2819.0,-1.0,26.0,16.0,false],
	["Silver 4",2888.0,2943.0,-1.0,40.0,16.0,true],
	["Speed Corner",3273.0,3526.0,-1.0,28.0,14.0,false],
	["Silver 3",3693.0,3789.0,1.0,40.0,16.0,true],
	["Fan Area",4115.0,4160.0,1.0,34.0,14.0,true],
	["Silver 5",4164.0,4214.0,1.0,30.0,14.0,false],
	["Silver 6",4440.0,4490.0,1.0,30.0,14.0,false],
	["17-27",4790.0,4840.0,-1.0,40.0,14.0,false],
	["Gold 6",6523.0,6585.0,-1.0,26.0,16.0,true],
]
# The general admission banks on the same map: [lap distance from, to, side]. Kemmel on the left
# from the top of Raidillon to the Les Combes braking zone; inside Bruxelles; the Silver 3 hillside
# from No Name to Pouhon, and on round the outside of Pouhon to the Orange Zone; round the outside
# of Stavelot (the 17-27 area); and from Blanchimont down to the Bus Stop on the left. The rest of
# the lap has no public ground: woods, the paddock and the pits.
const GENERAL_ADMISSION := [[1215.0,2300.0,-1.0],[2600.0,3120.0,1.0],[3190.0,3690.0,1.0],[3790.0,4110.0,1.0],
	[4560.0,4785.0,-1.0],[4845.0,5080.0,-1.0],[5800.0,6520.0,-1.0]]

# Each stand a bank of seats rising half a metre for each metre back, cut short where another part
# of the lap passes close behind it, and broken where its front would come within the barrier's
# distance of another part of the lap or a mapped building stands on it.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const STAND_SLATE := Color("#3d4f5e")
const STAND_RED := Color("#b83a32")
var seating: Array[Rect2] = []
func build_stands() -> void:
	var atlas := Tribune.new(STAND_RED)
	var open := Terraces.new(self,atlas.mat,STAND_RED)
	var covered := Terraces.new(self,atlas.mat,STAND_SLATE)
	for stand: Array in STANDS:
		var from: float = stand[1]
		var to: float = stand[2]
		var side: float = stand[3]
		var front: float = stand[4]
		for run: Array in stand_runs(from,to,side,front,stand[5]):
			(covered if stand[6] else open).bank(run,stand[6])
		crowd_spots.append(forest_floor(road(LINE+(from+to)*0.5,side*(front+8.0)))+Vector3.UP*4.0)
	if not open.bays.is_empty(): open.finish("Stands")
	if not covered.bays.is_empty(): covered.finish("CoveredStands")
	seating.append_array(open.bays)
	seating.append_array(covered.bays)
	taken_ground.append_array(seating)
	for bay in seating:
		for z in range(floori(bay.position.y/SEAT_CELL),floori(bay.end.y/SEAT_CELL)+1):
			for x in range(floori(bay.position.x/SEAT_CELL),floori(bay.end.x/SEAT_CELL)+1):
				if not seat_cells.has(Vector2i(x,z)): seat_cells[Vector2i(x,z)] = []
				seat_cells[Vector2i(x,z)].append(bay)

# Whether a plan point lies on a stand. Each stand's bays are filed by SEAT_CELL square.
const SEAT_CELL := 64.0
var seat_cells := {}
func on_seats(at: Vector2) -> bool:
	for bay: Rect2 in seat_cells.get(Vector2i((at/SEAT_CELL).floor()),[]):
		if bay.has_point(at): return true
	return false

# Cross sections in plan metres about every 12 m along the stand's front, from lap distance from
# to to, front metres out on one side and depth metres deep, as runs of neighbouring sections. The
# front is measured along its own line, so a stand round the outside of La Source keeps its
# sections as close as one along a straight.
func stand_runs(from: float, to: float, side: float, front: float, depth: float) -> Array:
	var laps := [from]
	var last := road(LINE+from,side*front)
	var at := from
	while at<to:
		at = minf(at+1.0,to)
		var here := road(LINE+at,side*front)
		if here.distance_to(last)>=12.0 or at>=to:
			laps.append(at)
			last = here
	var runs := []
	var run := []
	for lap: float in laps:
		var s := LINE+lap
		var near := road(s,side*front)
		var reach := depth
		while reach>6.0 and not clear_of_road(road(s,side*(front+reach)),BARRIER+4.0): reach -= 2.0
		var rear := road(s,side*(front+reach))
		if not clear_of_road(near,BARRIER+2.0) or in_building(flat(near),2.0) or in_building(flat(rear),2.0):
			if run.size()>1: runs.append(run)
			run = []
			continue
		run.append([near.x/plan_scale,near.z/plan_scale,rear.x/plan_scale,rear.z/plan_scale])
	if run.size()>1: runs.append(run)
	return runs

# Race-weekend dressing (dressing.gd): fans on the general admission banks, and walls with boards
# down the straights. The infield stays wooded like the real Ardennes rather than filled with
# generic lots.
const Dressing := preload("res://src/tracks/dressing.gd")
var crowd_ground: Array = []
# Campsites and car parks from OpenStreetMap (spa_camps.gd), filled by dressing.gd
# camps_and_parks().
const Camps := preload("res://src/tracks/spa_camps.gd")
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	# Each bank in pieces of up to 160 m, so that its crowd is heard all along it.
	for area: Array in GENERAL_ADMISSION:
		var s: float = area[0]
		while s<area[1]:
			var to := minf(s+160.0,area[1])
			# The Pouhon crowd continues up the hillside behind the wide paved exit.
			var reach := 35.0 if s>=3190 and s<4110 else 28.0
			var slope := dressing.hillside_crowd(LINE+s,LINE+to,area[2],rng,clear_ground,reach)
			if not slope.is_empty(): crowd_ground.append(slope)
			s = to
	# Walls with boards down the straights, as dressing.gd wall_straights() lays them, but not
	# along Kemmel; the long ones on both sides.
	var side := 1.0
	for i in range(bends.size()-1):
		var from: float = bends[i].y+30.0
		var to: float = bends[i+1].x-90.0
		if to-from<180.0 or i==2: continue
		dressing.wall_run(from,to,side)
		if to-from>600.0: dressing.wall_run(from,to,-side)
		side = -side
	dressing.camps_and_parks(Camps,rng)

# Whether a ground point is free for the crowd: clear of mapped buildings, the stands and the
# campsite.
func clear_ground(location: Vector3) -> bool:
	var at := flat(location)
	return not in_building(at,4.0) and not on_seats(at) and not camp_ground.has_point(at)

# No tree on a mapped building, a stand, the campsite or a general admission bank.
func tree_allowed(location: Vector3) -> bool:
	return clear_ground(location) and not Dressing.in_crowd(crowd_ground,flat(location))

# The woods: spa_forest.gd's squares of OpenStreetMap forest and scrub, read once.
const Forest := preload("res://src/tracks/spa_forest.gd")
const OPEN_GROUND := 0
const FOREST := 1
const SCRUB := 2
var forest := PackedByteArray()
func forest_at(at: Vector2) -> int:
	if forest.is_empty(): read_forest()
	var cell := ((at-Forest.ORIGIN)/Forest.CELL).floor()
	if cell.x<0 or cell.y<0 or cell.x>=Forest.COLUMNS or cell.y>=Forest.ROWS.size(): return OPEN_GROUND
	return forest[int(cell.y)*Forest.COLUMNS+int(cell.x)]

func read_forest() -> void:
	forest.resize(Forest.COLUMNS*Forest.ROWS.size())
	var i := 0
	for row: String in Forest.ROWS:
		var count := 0
		for c in row:
			if c>="0" and c<="9":
				count = count*10+int(c)
				continue
			var kind := FOREST if c=="f" else (SCRUB if c=="s" else OPEN_GROUND)
			for k in range(count): forest[i+k] = kind
			i += count
			count = 0

# How likely a tree and a bush are at a ground point (woodland.gd): dense spruce in the mapped
# woods, bushes and a few trees in the scrub, and a lone tree now and then in the meadows.
func mapped_tree_chance(at: Vector2) -> Vector2:
	match forest_at(at):
		FOREST: return Vector2(0.7,0.1)
		SCRUB: return Vector2(0.1,0.45)
	return Vector2(0.004,0.012)

# The hills round the circuit out to about 4 km, from the survey in spa_relief.gd
# (hill_track.gd build_skirt()).
const Relief := preload("res://src/tracks/spa_relief.gd")
func relief_data() -> Script:
	return Relief

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The wooded hills of the Ardennes on every side.
	return [[0,360,"hills",3.2,0.7]]
