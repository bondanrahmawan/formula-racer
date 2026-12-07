extends "res://src/tracks/hill_track.gd"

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
# Lap distance and altitude in metres: EU-DEM 25 m elevation sampled every 20 m along the
# mapped trace through OpenTopoData, smoothed over about 50 m and kept every 100 m.
# https://www.opentopodata.org/datasets/eudem/
const PROFILE := [
	Vector2(0,41.4), Vector2(100,42.7), Vector2(200,43.1), Vector2(300,42.3), Vector2(400,44.6), Vector2(500,44.6),
	Vector2(600,43.8), Vector2(700,44.4), Vector2(800,44.8), Vector2(900,43.5), Vector2(1000,43), Vector2(1100,44),
	Vector2(1200,43.9), Vector2(1300,44.1), Vector2(1400,45.5), Vector2(1500,46.7), Vector2(1600,48), Vector2(1700,52.5),
	Vector2(1800,57.6), Vector2(1900,61.2), Vector2(2000,65.1), Vector2(2100,68.8), Vector2(2200,72), Vector2(2300,73),
	Vector2(2400,70.7), Vector2(2500,65.8), Vector2(2600,60.6), Vector2(2700,56.8), Vector2(2800,55.4), Vector2(2900,55.8),
	Vector2(3000,59.1), Vector2(3100,62.3), Vector2(3200,64.5), Vector2(3300,68.2), Vector2(3400,70.8), Vector2(3500,69.9),
	Vector2(3600,68.5), Vector2(3700,65.6), Vector2(3800,63.6), Vector2(3900,61.1), Vector2(4000,54.1), Vector2(4100,45.3),
	Vector2(4200,41.8), Vector2(4300,40.5), Vector2(4400,39.8), Vector2(4500,40.6), Vector2(4600,40.7), Vector2(4700,39.7),
	Vector2(4800,40), Vector2(4900,41.2), Vector2(4909,41.4)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[6,14,"TAMBURELLO"], [15,21,"VILLENEUVE"], [22,29,"TOSA"],
	[36,43,"PIRATELLA"], [45,54,"ACQUE MINERALI"], [55,60,"VARIANTE ALTA"],
	[69,72,"RIVAZZA 1"], [73,77,"RIVAZZA 2"]
]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(1.0,-0.016)
	land_tint = Color("#56684a")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 20.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 2
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -250.0
	pit_to = 170.0
	pit_box_from = -100.0
	apply_profile(PROFILE,LAP_METRES)
	# The sprint ends after the Villeneuve chicane.
	sprint_finish = bends[1].y+50

func _init() -> void:
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	embankment_width = 30.0
	embankment_most = 34.0
	grass_color = Color("#939b66")
	verge_color = Color("#8f9862")

func has_outside_runoff(s: float) -> bool:
	# Runoff on the outside of the heavy braking zones.
	for i in [0, 1, 2, 5, 6]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# Braking for Tosa: a yellow footbridge over the road 170 m before the corner, then a brick
# bell tower on the outside.
func build_landmarks() -> void:
	var tosa := bends[2]
	var side := outside_of(tosa)
	var bridge_at := tosa.x-170.0
	var ahead := direction(bridge_at)
	# The bridge stands only where both pillars are well clear of every part of the road.
	if clear_of_road(road(bridge_at,-18.0),13.0) and clear_of_road(road(bridge_at,18.0),13.0): build_footbridge(bridge_at,ahead)
	var tower_at := tosa.x-95.0
	var lane := side*40.0
	var tower := landmark_block(Vector3(6,26,6),tower_at,lane,0.0,Color("#a8553e"))
	if tower==null: return
	landmark_block(Vector3(6.8,4.5,6.8),tower_at,lane,26.0,Color("#7f3e2e"))
	var roof := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 5.0
	cone.height = 7.0
	cone.radial_segments = 4
	cone.rings = 0
	cone.material = material(Color("#5c2a22"))
	roof.mesh = cone
	for face in range(4):
		var clock_face := block(Vector3(2.0,2.0,0.13),tower.to_global(Basis(Vector3.UP,face*PI/2)*Vector3(0,14.8,3.5)),Color("#f1dfbf"))
		clock_face.basis = tower.basis*Basis(Vector3.UP,face*PI/2)
		var hand := block(Vector3(0.15,0.78,0.12),clock_face.to_global(Vector3(0,0.28,0.12)),Color("#383632"))
		hand.basis = clock_face.basis
	roof.position = tower.position+Vector3.UP*(13.0+4.5+3.5)
	roof.rotation.y = tower.rotation.y+PI/4
	add_child(roof)
	landmark_zones.append(Vector3(tower_at-30.0,tower_at+30.0,side))

func build_footbridge(bridge_at: float, ahead: Vector3) -> void:
	var deck := block(Vector3(38,1.1,2.8),road(bridge_at)+Vector3.UP*7.4,Color("#f2c230"))
	deck.rotation.y = atan2(-ahead.x,-ahead.z)
	deck.name = "LandmarkBridge"
	for lane in [-18.0,18.0]:
		var pillar := block(Vector3(1.3,12,1.3),road(bridge_at,lane)+Vector3.UP*1.4,Color("#c9a02a"))
		pillar.rotation.y = deck.rotation.y
		make_barrier(pillar)
	var title := Label3D.new()
	title.text = "TOSA"
	title.font_size = 72
	title.pixel_size = 0.02
	title.modulate = Color("#24302f")
	title.outline_size = 0
	title.position = road(bridge_at)+Vector3.UP*7.4-ahead*1.45
	title.rotation.y = deck.rotation.y
	add_child(title)

func build_scenery() -> void:
	build_start_bridge("I M O L A")
	build_corner_boards(BENDS,[0, 1, 2, 3, 5, 6])
	# Pit garages on one side of the start straight and a grandstand on the other.
	build_pit_garages(Color("#b8463c"))
	# The main grandstand runs most of the way down the start straight, from before the pit
	# entrance to beyond the start bridge.
	for section in range(-3,9):
		grandstand(LINE-60+section*29,-18,27.5,5 if section%3==1 else 4,Color("#9d453e") if section%2==0 else Color("#e0b23a"),true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# A second stand on the outside of Tosa.
	var corner := bends[2]
	var middle := (corner.x+corner.y)*0.5
	var outside := 1.0 if Vector2(direction(corner.x).x,direction(corner.x).z).cross(Vector2(direction(corner.y).x,direction(corner.y).z))<0 else -1.0
	grandstand(middle,outside*30,24,4,Color("#9d453e"),false,true)
	crowd_spots.append(road(middle,outside*34)+Vector3.UP*3.0)
	build_landmarks()
	build_countryside()
	build_dressing()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1953
	tree_mix = {"broadleaf":0.65,"poplar":0.18,"conifer":0.17}
	build_forest(rng,760)

func build_countryside() -> void:
	var village := Town.new(self,1954)
	village.floors = Vector2i(1,2)
	village.tall_share = 0.0
	village.pitched_share = 1.0
	var tosa := bends[2].x
	var side := outside_of(bends[2])
	var alta := bends[5].x
	for site: Vector2 in [Vector2(tosa-125,side*68),Vector2(tosa-97,side*78),
			Vector2(tosa-70,side*64),Vector2(alta-86,74),Vector2(alta-60,85),
			Vector2(alta+117,-84),Vector2(alta+143,-78)]:
		var p := road(site.x,site.y)
		village.plot(Vector2(p.x,p.z),10.0,14.0,atan2(-direction(site.x).x,-direction(site.x).z))
	# Short hedges trace field boundaries. Narrow poplars give the farm approaches
	# a distinct silhouette without closing off the views from the crests.
	planted_rows = [
		["bush",tosa+110,-24,48,1.6,1.55],["broadleaf",tosa+126,-38,14,7,10],
		["bush",bends[4].x-105,24,52,1.6,1.65],["broadleaf",bends[4].x-98,39,17,7,11],
		["poplar",alta-158,48,15,7,13],["bush",alta-161,44,62,1.7,1.8],
		["poplar",alta+85,-52,12,7,11],["bush",alta+92,-47,46,1.6,1.6]]
	var rivazza := bends[6]
	var outside := outside_of(rivazza)
	for s: float in [rivazza.y+12.0,rivazza.y+39.0]:
		grandstand(s,outside*23,21,4,Color("#a64a36"),false,true)
		crowd_spots.append(verge_floor(s,outside*26)+Vector3.UP*3)

# Race-weekend dressing (dressing.gd), not from the map: stands at Tamburello, Villeneuve and
# Variante Alta, spectators on the grass slopes at Piratella, Acque Minerali and Rivazza, walls
# with boards down the straights, crowds on the way into the braking corners, and villages of
# tents, low buildings and parked cars on the level ground inside and round the lap.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#9d453e")
const STAND_YELLOW := Color("#e0b23a")
func build_dressing() -> void:
	for i: int in [0,1,5]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		var k := 0
		while s<bend.y+10.0:
			if not in_landmark_zone(s,side) and level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_RED if k%2==0 else STAND_YELLOW,k%3==1,true)
			s += 33.0
			k += 1
		crowd_spots.append(verge_floor((bend.x+bend.y)*0.5,side*34.0)+Vector3.UP*3.0)
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1955
	for i: int in [3,4,6]:
		hillside_crowd(dressing,bends[i].x-70.0,bends[i].y+20.0,outside_of(bends[i]),rng)
	dressing.wall_straights()
	# Crowds along both sides on the way into each braking corner.
	for i: int in [0,1,2,5,6]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)
	dressing.villages(rng,tree_allowed,Color("#efe4d2"),STAND_RED)
	dressing.fill_infield(1956,tree_allowed,Color("#efe4d2"),STAND_RED)

# Whether the ground lane metres beside station s rises or falls less than 2 m over depth metres
# outward from there, so a stand's foundation meets it.
func level_enough(s: float, lane: float, depth: float) -> bool:
	var near := verge_floor(s,lane)
	var far := forest_floor(road(s,lane+signf(lane)*depth))
	return absf(far.y-near.y)<2.0

# Spectators standing and sitting on the grass slope on one side from one station to another,
# from just behind the barrier to about 25 m back, with flags among them. Each 8 m block of the
# slope they stand on is kept free of trees (tree_allowed). Each slope's blocks are filed with
# the box round them all, so most trees need only one test.
var crowd_ground: Array = []
func hillside_crowd(dressing: Dressing, from: float, to: float, side: float, rng: RandomNumberGenerator) -> void:
	const BLOCK := 8.0
	var near := BARRIER+6.0
	var deep := BARRIER+28.0
	var blocks: Array[Rect2] = []
	var bounds := Rect2()
	var s := from
	while s<to:
		var patch := Rect2()
		var used := false
		# Room is checked once for each cell of the block, ROW metres deep: checking every
		# spectator is slow.
		const ROW := 4.0
		var row := near
		while row<deep:
			var middle := side*(row+ROW*0.5)
			var cell := dressing.frame(s+BLOCK*0.5,middle)
			var clear := dressing.allowed(s+BLOCK*0.5,middle,cell,Vector2(ROW*0.5,BLOCK*0.5))
			row += ROW
			if not clear: continue
			# The cell's ground as a plane through three of its corners: finding the ground
			# under every spectator is slow.
			var corner := dressing.ground(s,side*(row-ROW))
			var along := dressing.ground(s+BLOCK,side*(row-ROW))-corner
			var outward := dressing.ground(s,side*row)-corner
			for k in range(10):
				if rng.randf()>0.6: continue
				var u := ((k%5)*1.6+rng.randf_range(0.2,1.4))/BLOCK
				var v := ((2.0 if k>=5 else 0.0)+rng.randf_range(0.3,1.7))/ROW
				var spot := Transform3D(cell.basis,corner+along*u+outward*v)
				var look := Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.5,0.5))
				scenery.add(dressing.person,Transform3D(spot.basis*look.scaled(Vector3(1,rng.randf_range(0.9,1.1),1)),spot.origin),dressing.people,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Trackside.SHIRTS[rng.randi_range(0,Trackside.SHIRTS.size()-1)],0.0,-1.0,true)
				var point := Vector2(spot.origin.x,spot.origin.z)
				patch = patch.expand(point) if used else Rect2(point,Vector2.ZERO)
				used = true
				if rng.randf()<0.012:
					dressing.put(spot,Vector3(0,2.0,0),Vector3(0.08,4.0,0.08),Color("#8a9194"),true,true)
					scenery.add_box(Vector3(1.4,0.9,0.03),spot*Transform3D(Basis.IDENTITY,Vector3(0.74,3.5,0)),dressing.flags,
						GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Trackside.SHIRTS[rng.randi_range(2,Trackside.SHIRTS.size()-1)],true)
		if used:
			patch = patch.grow(1.5)
			bounds = bounds.merge(patch) if not blocks.is_empty() else patch
			blocks.append(patch)
			dressing.mark(patch)
		s += BLOCK
	if not blocks.is_empty(): crowd_ground.append([bounds,blocks])
	crowd_spots.append(dressing.ground((from+to)*0.5,side*(near+12.0))+Vector3.UP*2.0)

func tree_allowed(location: Vector3) -> bool:
	var at := Vector2(location.x,location.z)
	for slope: Array in crowd_ground:
		if not slope[0].has_point(at): continue
		for patch: Rect2 in slope[1]:
			if patch.has_point(at): return false
	return true

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The first hills of the Apennines to the south, the town of Imola to the north.
	return [[110,270,"hills",3.0,0.65],[290,60,"city",0.7,0.5]]
