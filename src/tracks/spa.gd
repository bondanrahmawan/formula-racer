extends "res://src/tracks/hill_track.gd"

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
const LAP_METRES := 7004.0
# Lap distance and altitude in metres, from the operator's access map, page 3.
# https://www.spa-francorchamps.be/sites/default/files/pdf/en/SF_access-organiser.pdf
const PROFILE := [
	Vector2(0,418), Vector2(220,424), Vector2(310,419), Vector2(690,403),
	Vector2(890,391), Vector2(1130,415), Vector2(1490,446), Vector2(2200,463),
	Vector2(2470,470), Vector2(2870,455), Vector2(3110,438), Vector2(3600,402),
	Vector2(4280,377), Vector2(4740,375), Vector2(5100,373), Vector2(5700,388),
	Vector2(6000,398), Vector2(6540,408), Vector2(7004,418)
]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.498,-0.867)
	land_tint = Color("#3e5a3c")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 18.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 5
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -270.0
	pit_to = 170.0
	pit_box_from = -100.0
	sprint_finish = bends[2].y+75
	apply_profile(PROFILE,LAP_METRES)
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
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 50.0
	upland_rise = 30.0
	upland_reach = Vector2(50.0,240.0)
	upland_grade = 0.32
	upland_seed = 1921
	grass_color = Color("#7a8d52")
	verge_color = Color("#82945a")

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

func has_outside_runoff(s: float) -> bool:
	for i in [0,3,5,12]:
		if s>=bends[i].x-15 and s<=bends[i].y+8: return true
	return false

func tree_excluded(s: float,_side: float) -> bool:
	return s<LINE+300 or s>length_m-220 or (s>bends[1].x-90 and s<bends[2].y+55)

func build_scenery() -> void:
	build_start_bridge("S P A   /   F R A N C O R C H A M P S")
	build_corner_boards(BENDS,[0,3,5,7,8,12])
	var chalet := landmark_block(Vector3(9,4,14),bends[1].x+18,-32,0,Color("#e2d4b6"))
	if chalet!=null:
		for side: float in [-1.0,1.0]:
			var roof := block(Vector3(5.6,0.5,15),chalet.to_global(Vector3(side*2.4,3.0,0)),Color("#983c39"))
			roof.basis = chalet.basis*Basis(Vector3.BACK,-side*0.40)
	sign_at(bends[2].y+160,14,"KEMMEL",7,1.55)
	build_pit_garages(Color("#823f33"))
	# The covered stand on the hillside beside Raidillon, its seats stepping up the slope.
	for section in range(5):
		grandstand(bends[2].y-76+section*16,-22,15,4,Color("#436985"),true,true)
	crowd_spots.append(verge_floor(bends[2].y-44,-29)+Vector3.UP*3.0)
	build_stream()
	build_spruce_plantation()
	build_campsite()
	build_hamlet()
	build_dressing()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1925
	tree_mix = {"conifer":0.65,"broadleaf":0.35}
	build_forest(rng,1150)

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

# Rows of spruce planted on the hillsides along the Kemmel straight, stopping well before the
# braking boards for Les Combes so the corner shows from the end of the climb.
# The plantations come in blocks of different ages, with rides and clearings between them, so
# the straight reads as a forest edge rather than an avenue.
func build_spruce_plantation() -> void:
	var from_s := bends[2].y+260.0
	var to_s := bends[3].x-300.0
	for side: float in [-1.0,1.0]:
		var s := from_s+(40.0 if side>0 else 0.0)
		var block := 0
		while s<to_s-60.0:
			var length := minf(110.0+fposmod(block*67.0+side*23.0,90.0),to_s-s)
			var set_back := 31.0+fposmod(block*5.0+side*3.0,9.0)
			var height := 10.0+fposmod(block*3.1+side*1.7,5.0)
			for row in range(6):
				var spacing := 6.2
				var count := floori((length-row*1.5)/spacing)
				planted_rows.append(["conifer",s+fposmod(row*3.1,spacing),side*(set_back+row*5.4),count,spacing,height+row*0.35])
			s += length+45.0+fposmod(block*41.0,50.0)
			block += 1

# A campsite in a meadow beside the run to Malmedy: tents, camper vans and flags on poles.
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
	var side := -outside_of(bends[4])
	for row in range(5):
		for k in range(9):
			var s := middle-56.0+k*14.0+rng.randf_range(-3.0,3.0)
			var lane := side*(52.0+row*11.0+rng.randf_range(-2.0,2.0))
			var foot := forest_floor(road(s,lane))
			if not clear_of_road(foot,44.0) or rng.randf()<0.12: continue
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

# Race-weekend dressing (dressing.gd), not from the map: stands round the outside of La Source,
# Les Combes, Pouhon and the Bus Stop, fans on the grass banks at Bruxelles, Pouhon, Fagnes and
# Blanchimont, walls with boards down the straights, crowds on the way into the braking corners,
# and villages of tents, low buildings and parked cars. The Kemmel straight keeps its spruce
# plantations: nothing is added along it.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_BLUE := Color("#436985")
const STAND_RED := Color("#a8473b")
var crowd_ground: Array = []
func build_dressing() -> void:
	var dressing := Dressing.new(self)
	for i: int in [0,3,7,12]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-50.0
		var k := 0
		while s<bend.y+10.0:
			var front := verge_floor(s,side*30.0)
			if not in_pits(front,12.0) and clear_of_road(front,26.0) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_BLUE if k%2==0 else STAND_RED,k%3==1,true)
			s += 33.0
			k += 1
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	# On the first 200 m of each bend at most: Pouhon and Fagnes run on for 300 m and more, and
	# filling those banks slows the build.
	for i: int in [5,7,8,11]:
		var slope := dressing.hillside_crowd(bends[i].x-60.0,minf(bends[i].y+20.0,bends[i].x+140.0),outside_of(bends[i]),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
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
	# Crowds along both sides on the way into each braking corner.
	for i: int in [0,3,5,7,8,12]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for lane_side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,lane_side,rng,off_kemmel)
	dressing.villages(rng,off_kemmel,Color("#e7e1d3"),STAND_RED)
	dressing.fill_infield(1930,off_kemmel,Color("#e7e1d3"),STAND_RED)

func tree_allowed(location: Vector3) -> bool:
	return not Dressing.in_crowd(crowd_ground,Vector2(location.x,location.z))

# Whether a ground point is free for dressing: off the crowd slopes, and more than 70 m from the
# Kemmel straight, where the spruce plantations stand.
var kemmel := PackedVector2Array()
func off_kemmel(location: Vector3) -> bool:
	if not tree_allowed(location): return false
	if kemmel.is_empty():
		var s := bends[2].y+200.0
		while s<bends[3].x-240.0:
			var p := road(s)
			kemmel.append(Vector2(p.x,p.z))
			s += 20.0
	var at := Vector2(location.x,location.z)
	for point in kemmel:
		if at.distance_squared_to(point)<70.0*70.0: return false
	return true

# A hamlet of stone houses with slate roofs on the hillside beyond Stavelot.
func build_hamlet() -> void:
	var hamlet := Town.new(self,1928)
	hamlet.wall_colours = [Color("#d8d1c2"),Color("#b7ad9c"),Color("#9b9282"),Color("#e7e1d3")]
	hamlet.roof_colour = Color("#474c55")
	hamlet.floors = Vector2i(1,2)
	hamlet.tall_share = 0.0
	hamlet.pitched_share = 1.0
	var stavelot := bends[9]
	var side := outside_of(stavelot)
	for site: Vector2 in [Vector2(-150,82),Vector2(-118,98),Vector2(-92,76),Vector2(-60,104),
			Vector2(-30,88),Vector2(-128,130),Vector2(-84,138)]:
		var s := stavelot.x+site.x
		var p := road(s,side*site.y)
		hamlet.plot(Vector2(p.x,p.z),rng_size(s,9.0,13.0),rng_size(s+7.0,12.0,17.0),atan2(-direction(s).x,-direction(s).z)+sin(s)*0.3)

# A size between low and high that depends only on the station, so a plot keeps its size.
func rng_size(s: float, low: float, high: float) -> float:
	return lerpf(low,high,0.5+0.5*sin(s*12.9898))

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The wooded hills of the Ardennes on every side.
	return [[0,360,"hills",3.2,0.7]]
