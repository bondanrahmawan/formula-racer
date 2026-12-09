extends "res://src/tracks/hill_track.gd"

# Bahrain International Circuit, Sakhir, Grand Prix layout: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/bh-2002.geojson
# The trace starts on the start/finish line and runs clockwise.
const LAP_METRES := 5412.0
const POINTS := [
	Vector2(0,0), Vector2(0,-337.16), Vector2(2.74,-558.05), Vector2(6.66,-568.06),
	Vector2(15.41,-569.86), Vector2(24.96,-567.56), Vector2(32.2,-562.54), Vector2(79.03,-517.68),
	Vector2(91.54,-513.36), Vector2(105.1,-514.74), Vector2(183.59,-542.62), Vector2(202.5,-545.26),
	Vector2(219.71,-544.63), Vector2(742.07,-458.51), Vector2(759.99,-453.78), Vector2(769.75,-444.16),
	Vector2(772.4,-431.55), Vector2(770.94,-419.49), Vector2(765.43,-405.77), Vector2(754.62,-391.79),
	Vector2(741.94,-380.42), Vector2(724.55,-366.25), Vector2(663.22,-317.93), Vector2(614.34,-264.18),
	Vector2(602.3,-251.72), Vector2(592.79,-234.21), Vector2(571.74,-182.68), Vector2(564.35,-171.46),
	Vector2(552.68,-163.35), Vector2(541.08,-156.68), Vector2(522.26,-154.05), Vector2(465.17,-161.91),
	Vector2(449.8,-160.93), Vector2(434.01,-157.37), Vector2(421.11,-150.23), Vector2(405.64,-135.11),
	Vector2(294.36,14.27), Vector2(283.45,24.58), Vector2(267.54,27.58), Vector2(257.34,20.08),
	Vector2(253.3,4.4), Vector2(253.23,-19.63), Vector2(276.38,-186.02), Vector2(289.47,-290.17),
	Vector2(291.3,-310.69), Vector2(287.78,-329.5), Vector2(283.29,-343.5), Vector2(274.61,-357.38),
	Vector2(226.13,-396.97), Vector2(219.55,-399.9), Vector2(212.51,-397.7), Vector2(208.62,-390.25),
	Vector2(195.01,-261.84), Vector2(192.69,-176.34), Vector2(188.68,-22.61), Vector2(187.26,137.95),
	Vector2(185.34,284.28), Vector2(188.4,308.22), Vector2(198.29,322.18), Vector2(213.29,329.55),
	Vector2(234.08,333.2), Vector2(255.31,331.05), Vector2(281.73,325.08), Vector2(308.63,311.21),
	Vector2(331.15,294.34), Vector2(352.98,270.71), Vector2(366.03,247.76), Vector2(389.56,181.03),
	Vector2(402.97,152.85), Vector2(416.1,136.24), Vector2(433.47,121.07), Vector2(454.38,107.36),
	Vector2(483.74,99.2), Vector2(516.18,97.74), Vector2(539.4,102.44), Vector2(570.57,116.25),
	Vector2(652.69,154.23), Vector2(669.61,165.88), Vector2(684.18,179.61), Vector2(691.64,192.52),
	Vector2(700.84,206.95), Vector2(701.2,220.07), Vector2(694.49,233.82), Vector2(680.69,247.89),
	Vector2(661.62,263.11), Vector2(57.57,623.89), Vector2(46.54,629.98), Vector2(28.78,631.03),
	Vector2(20.88,623.91), Vector2(-7.89,566.98), Vector2(-10.93,544.04), Vector2(-11.54,500.56),
	Vector2(-10.49,261.92)
]
# Lap distance and altitude in metres: SRTM 30 m elevation sampled every 20 m along the
# mapped trace through OpenTopoData, smoothed over about 50 m and kept every 100 m.
# https://www.opentopodata.org/datasets/srtm/
const PROFILE := [
	Vector2(0,6), Vector2(100,9), Vector2(200,9), Vector2(300,7.2), Vector2(400,10.8), Vector2(499,6),
	Vector2(599,8), Vector2(699,11), Vector2(799,14), Vector2(899,15), Vector2(999,18.8), Vector2(1099,21.8),
	Vector2(1199,23.2), Vector2(1298,25), Vector2(1398,23.2), Vector2(1498,27.8), Vector2(1598,25.8), Vector2(1698,25),
	Vector2(1798,22.8), Vector2(1898,19), Vector2(1998,17), Vector2(2098,16), Vector2(2197,15), Vector2(2297,13.8),
	Vector2(2397,15), Vector2(2497,14.8), Vector2(2597,13.2), Vector2(2697,12.8), Vector2(2797,13), Vector2(2897,13.8),
	Vector2(2996,13.2), Vector2(3096,12), Vector2(3196,11.2), Vector2(3296,13), Vector2(3396,16), Vector2(3496,17),
	Vector2(3596,18.8), Vector2(3696,23), Vector2(3795,27.5), Vector2(3895,28), Vector2(3995,23.8), Vector2(4095,23.8),
	Vector2(4195,22), Vector2(4295,22.8), Vector2(4395,20), Vector2(4495,17), Vector2(4595,13.2), Vector2(4694,14),
	Vector2(4794,13), Vector2(4894,11.2), Vector2(4994,11), Vector2(5094,7.5), Vector2(5194,10), Vector2(5294,6.2),
	Vector2(5394,6), Vector2(5412,6)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,6,"TURN 1"], [7,9,"TURN 2"], [10,12,"TURN 3"], [13,20,"TURN 4"],
	[22,25,"TURN 5"], [26,30,"TURN 6"], [31,35,"TURN 7"], [36,41,"TURN 8"],
	[44,47,"TURN 9"], [48,51,"TURN 10"], [56,66,"TURN 11"], [67,74,"TURN 12"],
	[76,83,"TURN 13"], [85,88,"TURN 14"], [89,90,"TURN 15"]
]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.028,-1.0)
	land_tint = Color("#b59a72")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 25.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -220.0
	pit_to = 150.0
	pit_box_from = -100.0
	apply_profile(PROFILE,LAP_METRES)
	# The Grand Prix runs after sunset under floodlights.
	night_race = true
	# The sprint ends after Turn 4.
	sprint_finish = bends[3].y+50

func _init() -> void:
	# Desert that rises and falls with the road, with low stony rises away from it, rather than a
	# plain far below it.
	rolling_terrain = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 44.0
	upland_rise = 9.0
	upland_reach = Vector2(60.0,240.0)
	upland_seed = 2004
	# Desert sand and stone.
	grass_color = Color("#c8ad7f")
	verge_color = Color("#bba27a")
	# The run-off at the heavy braking zones is paved, not gravel.
	runoff_paved = true

func has_outside_runoff(s: float) -> bool:
	# Wide paved runoff at the heavy braking zones.
	for i in [0, 3, 7, 9, 10, 13]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

# No scrub on the pit garages, the main grandstand or the tower beside the line.
func tree_excluded(s: float,side: float) -> bool:
	return (s>LINE-120 and s<LINE+140) or in_landmark_zone(s,side)

# The circuit's tower stands behind the pit garages, beside the start line.
func build_landmarks() -> void:
	var at := LINE+40.0
	var tower := landmark_block(Vector3(16,34,16),at,46.0,0.0,Color("#d9cdb4"),20.0)
	if tower!=null:
		for level in range(1,8):
			var band := block(Vector3(16.4,1.1,16.4),tower.position+Vector3.UP*(level*4.2-17.0),Color("#4f5f66"))
			band.rotation.y = tower.rotation.y
		var crown := block(Vector3(20,1.4,20),tower.position+Vector3.UP*17.6,Color("#efe6d3"))
		crown.rotation.y = tower.rotation.y
		for k in range(3):
			var ring := block(Vector3(19-k*3,0.72,19-k*3),tower.position+Vector3.UP*(19+k*1.55),Color("#bd7d55"))
			ring.basis = crown.basis

func build_scenery() -> void:
	build_start_bridge("B A H R A I N")
	build_corner_boards(BENDS,[0, 3, 7, 9, 10, 13])
	# Pit garages on the right of the start straight and a grandstand on the left.
	build_pit_garages(Color("#b8945a"))
	for section in range(4):
		grandstand(LINE-60+section*29,-18,27.5,5,Color("#aa7542"),true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# A stand on the outside of Turn 1, standing on the ground.
	var corner := bends[0]
	var middle := (corner.x+corner.y)*0.5
	var outside := outside_of(corner)
	grandstand(middle,outside*32,26,4,Color("#aa7542"),false,true)
	crowd_spots.append(verge_floor(middle,outside*36)+Vector3.UP*3.0)
	build_landmarks()
	build_outcrops()
	build_pumpjacks()
	# Tall stands round the bends and along the straights.
	gather_boxes(self); var stands := Dressing.new(self); stands.mark_taken()
	stands.tall_stands(tree_allowed,[Color("#aa7542"),Color("#b8423a")])
	build_dressing()
	# Belts of date palms and scrub behind them, last, on the sand still free.
	gather_boxes(self); var belts := Dressing.new(self); belts.mark_taken()
	belts.tree_belts(2009,[Vector2(22.0,40.0),Vector2(50.0,75.0),Vector2(90.0,120.0)],{"palm":0.8,"bush":0.2},belt_open,18.0,5.5)
	# Walled compounds and low flat-roofed houses of the villages round Sakhir, out in the desert
	# beyond the outcrops' nearest reach.
	var villages := Town.new(self,2010)
	villages.pitched_share = 0.0
	villages.empty_share = 0.45
	villages.floors = Vector2i(1,2)
	villages.tall_share = 0.03
	villages.tall_floors = Vector2i(4,7)
	villages.build()
	# Low desert scrub, sparse and well back from the road.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	tree_mix = {"palm":1.0}
	build_forest(rng,90)

# Race-weekend and desert dressing: more stands at the braking corners, fans on the sand banks,
# walls with boards down the straights, crowds on the way into the braking corners, palm groves,
# and villages of tents, buildings and parked cars.
const Dressing := preload("res://src/tracks/dressing.gd")
func build_dressing() -> void:
	for i: int in [0,3,9,13]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-70.0
		var k := 0
		while s<bend.y+10.0:
			grandstand(s,side*30.0,27,7 if k%3==1 else 5,Color("#aa7542") if k%2==0 else Color("#b8423a"),k%3==1,true)
			s += 33.0
			k += 1
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	# Stands at the two other braking corners, Turn 8 and Turn 11, where there is room.
	for i: int in [7,10]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		var k := 0
		while s<bend.y+20.0:
			var place := dressing.frame(s,side*34.5)
			if dressing.allowed(s,side*34.5,place,Vector2(5.0,14.0)) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,Color("#aa7542") if k%2==0 else Color("#b8423a"),k%3==1,true)
				dressing.claim(place,Vector2(5.0,14.0))
			s += 30.0
			k += 1
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2007
	# Fans on the sand banks outside the slower bends, on the first 200 m of each at most.
	for i: int in [1,2,4,5,6,8,11,12]:
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-60.0,minf(bend.y+20.0,bend.x+140.0),outside_of(bend),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# Walls with boards down the straights; the long ones on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner. Their ground is taken
	# afterwards, so the palm groves keep off them.
	for i: int in [0,3,7,9,10,13]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from<=50.0: continue
			dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)
			var s := from
			while s<bends[i].x-10.0:
				dressing.claim(dressing.frame(s+3.0,side*(BARRIER+8.5)),Vector2(4.0,3.0))
				s += 6.0
	dressing.villages(rng,tree_allowed,Color("#e6d7b8"),Color("#b8945a"))
	# Palm groves between the villages.
	var s := LINE+200.0
	while s<length_m-150.0:
		for lane: float in [-34.0,34.0]:
			if rng.randf()<0.7:
				var at := road(s+rng.randf_range(-20.0,20.0),signf(lane)*(absf(lane)+rng.randf_range(-4.0,22.0)))
				dressing.palm_grove(at,13.0,rng.randi_range(8,16),rng)
		s += 75.0
	dressing.fill_infield(2008,tree_allowed,Color("#e6d7b8"),Color("#b8945a"))

# Whether a palm, or a piece of the dressing, may stand at this ground point: off the sand banks
# the fans stand on.
var crowd_ground: Array = []
func tree_allowed(location: Vector3) -> bool:
	return not Dressing.in_crowd(crowd_ground,Vector2(location.x,location.z))

# The villages keep to a band of desert well back from the circuit.
const VILLAGE_GAP := 200.0
const VILLAGE_REACH := 600.0
func town_allowed(location: Vector3) -> bool:
	return clear_of_road(location,VILLAGE_GAP) and not clear_of_road(location,VILLAGE_REACH)

# The belts also keep off the outcrops and the pumpjacks, which the dressing cannot see.
func belt_open(location: Vector3) -> bool:
	if not tree_allowed(location): return false
	var at := Vector2(location.x,location.z)
	for rock: Vector3 in outcrops:
		if at.distance_to(Vector2(rock.x,rock.z))<50.0: return false
	for well: Vector3 in pumpjacks:
		if at.distance_to(Vector2(well.x,well.z))<12.0: return false
	return true

# Outcrops of banded sandstone stand out of the desert well back from the road: a few blocks of
# rock each, sunk into the sand, with darker bands of strata. The smallest go with Low graphics.
var outcrops: Array[Vector3] = []
var pumpjacks: Array[Vector3] = []
func build_outcrops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2005
	var rock := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var placed := 0
	for k in range(40):
		if placed==16: break
		var s := rng.randf_range(LINE+300.0,length_m-200.0)
		var side := -1.0 if rng.randf()<0.5 else 1.0
		var centre := forest_floor(road(s,side*rng.randf_range(130.0,300.0)))
		if not clear_of_road(centre,90.0): continue
		placed += 1
		outcrops.append(centre)
		for piece in range(rng.randi_range(2,4)):
			# A butte: a broad base and one or two narrower tiers set back on top of it.
			var at := centre+Vector3(rng.randf_range(-20.0,20.0),0,rng.randf_range(-20.0,20.0))
			var turn := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
			var colour := Color("#b8925f").lerp(Color("#9c7247"),rng.randf())
			var foot := forest_floor(at).y-1.5
			var size := Vector3(rng.randf_range(14.0,28.0),rng.randf_range(5.0,10.0),rng.randf_range(12.0,24.0))
			for tier in range(rng.randi_range(1,3)):
				var shift := turn*Vector3(rng.randf_range(-0.15,0.15)*size.x,0,rng.randf_range(-0.15,0.15)*size.z)
				var middle := Vector3(at.x,foot+size.y*0.5,at.z)+shift
				scenery.add_box(size,Transform3D(turn,middle),rock,shade,tier==0,colour,size.x<8.0)
				# Bands of darker strata across the faces.
				for band in range(int(size.y/3.0)):
					scenery.add_box(Vector3(size.x+0.2,0.45,size.z+0.2),Transform3D(turn,Vector3(middle.x,foot+2.2+band*3.0,middle.z)),rock,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,colour.darkened(0.22),true)
				foot += size.y
				size = Vector3(size.x*rng.randf_range(0.5,0.75),rng.randf_range(3.0,7.0),size.z*rng.randf_range(0.5,0.75))
				colour = colour.lightened(0.05)

# Pumpjacks of the oil field beside Sakhir, nodding in the desert beyond the back of the circuit: a
# skid, an A-frame, a walking beam with its horse head over the well and a crank at the other end,
# and a red lamp on the frame that glows at night.
func build_pumpjacks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2006
	var steel := material(Color.WHITE)
	var lamp := night_material(Color("#b3261e"),Color("#ff3b2f"))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var placed := 0
	for k in range(60):
		if placed==12: break
		var s := rng.randf_range(LINE+400.0,length_m-300.0)
		var side := -1.0 if rng.randf()<0.5 else 1.0
		var foot := forest_floor(road(s,side*rng.randf_range(90.0,260.0)))
		if not clear_of_road(foot,70.0): continue
		var crowded := false
		for rock: Vector3 in outcrops: crowded = crowded or Vector2(rock.x-foot.x,rock.z-foot.z).length()<60.0
		if crowded: continue
		placed += 1
		pumpjacks.append(foot)
		var turn := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
		var grey := Color("#5b6064")
		var yellow := Color("#d6a331")
		scenery.add_box(Vector3(2.2,0.6,9.0),Transform3D(turn,foot+Vector3.UP*0.3),steel,shade,true,grey)
		for leg: float in [-1.0,1.0]:
			var post := Transform3D(turn*Basis(Vector3.BACK,leg*0.18),foot+Vector3.UP*2.9+turn*Vector3(leg*0.55,0,0))
			scenery.add_box(Vector3(0.35,5.4,0.35),post,steel,shade,false,grey)
		var nod := rng.randf_range(-0.15,0.15)
		var pivot := foot+Vector3.UP*5.6
		scenery.add_box(Vector3(0.55,0.7,9.5),Transform3D(turn*Basis(Vector3.RIGHT,nod),pivot),steel,shade,false,yellow)
		var head := pivot+turn*Basis(Vector3.RIGHT,nod)*Vector3(0,0,-4.9)
		scenery.add_box(Vector3(0.7,2.6,1.1),Transform3D(turn*Basis(Vector3.RIGHT,nod),head+Vector3.DOWN*0.6),steel,shade,false,yellow)
		var crank := foot+Vector3.UP*1.6+turn*Vector3(0,0,3.6)
		scenery.add_box(Vector3(1.6,2.4,1.6),Transform3D(turn,crank),steel,shade,false,grey,true)
		scenery.add_box(Vector3(0.5,0.5,0.5),Transform3D(turn,foot+Vector3.UP*6.3),lamp,flat,false,Color.WHITE)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Low desert ridges all round.
	return [[0,360,"hills",0.45,0.6]]
