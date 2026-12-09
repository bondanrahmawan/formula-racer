extends "res://src/tracks/hill_track.gd"

# Circuit Zandvoort: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/nl-1948.geojson
# The trace starts on the start/finish line and runs clockwise.
const LAP_METRES := 4259.0
const POINTS := [
	Vector2(0,0), Vector2(0,-284.95), Vector2(1.32,-390.06), Vector2(5.89,-403.51),
	Vector2(15.32,-413.91), Vector2(27.44,-420.84), Vector2(40.31,-423.28), Vector2(54.62,-420.29),
	Vector2(66.34,-413.95), Vector2(75.41,-403.75), Vector2(81.21,-390.62), Vector2(80.78,-360.24),
	Vector2(80.99,-269.36), Vector2(85.67,-228.93), Vector2(97.13,-189.51), Vector2(113.95,-155.07),
	Vector2(116.57,-139.31), Vector2(112.73,-126.41), Vector2(102.32,-107.19), Vector2(88.22,-93.53),
	Vector2(49.15,-56.07), Vector2(40.91,-42.07), Vector2(43.17,-27.37), Vector2(47.71,-15.16),
	Vector2(57.59,-4.93), Vector2(70.24,0.07), Vector2(83.44,0.02), Vector2(100.58,-7.55),
	Vector2(174.66,-70.08), Vector2(211.23,-93.88), Vector2(244.94,-109.15), Vector2(276.1,-119.39),
	Vector2(306.7,-126.39), Vector2(329.67,-128.55), Vector2(365.97,-135.26), Vector2(397.86,-145.33),
	Vector2(417.82,-158.88), Vector2(441.24,-176.63), Vector2(466.26,-205.63), Vector2(493.35,-245.24),
	Vector2(513.57,-267.56), Vector2(533.28,-283.29), Vector2(561.46,-298.8), Vector2(584.94,-307.91),
	Vector2(684.41,-342.08), Vector2(708.93,-346.2), Vector2(733.98,-344.41), Vector2(753.94,-337.87),
	Vector2(768.98,-328.33), Vector2(784.57,-316.73), Vector2(796.82,-300.98), Vector2(806.16,-282.82),
	Vector2(812.02,-263.7), Vector2(814.36,-242.77), Vector2(811.11,-217.6), Vector2(791.69,-138.33),
	Vector2(786.43,-104.51), Vector2(782.46,-8.65), Vector2(767.19,5.02), Vector2(746.17,16.72),
	Vector2(724.62,24.43), Vector2(697.98,30.52), Vector2(668.48,32.37), Vector2(635.35,30.55),
	Vector2(599.87,22.37), Vector2(575.16,10.57), Vector2(567.32,0.33), Vector2(565,-12.91),
	Vector2(569.25,-32.48), Vector2(580.3,-48.36), Vector2(599.08,-65.63), Vector2(634.43,-87.24),
	Vector2(667.08,-111.45), Vector2(695.05,-137.94), Vector2(708.07,-158.49), Vector2(708.61,-176.88),
	Vector2(702.54,-194.23), Vector2(689.61,-208.61), Vector2(667.91,-217.57), Vector2(652.12,-216.69),
	Vector2(576.83,-195.77), Vector2(504.73,-165.71), Vector2(431.86,-124.74), Vector2(373.78,-81.58),
	Vector2(338.87,-52.34), Vector2(301.4,-17.58), Vector2(266.51,17.91), Vector2(240.48,52.62),
	Vector2(230.06,63.31), Vector2(220.31,65.3), Vector2(207,57.09), Vector2(190.91,43.77),
	Vector2(175.31,41.2), Vector2(159.12,47.17), Vector2(146.59,60.9), Vector2(142.94,75.52),
	Vector2(144.09,89.13), Vector2(158.03,112), Vector2(276.68,300.46), Vector2(283.04,313.71),
	Vector2(284.95,329.16), Vector2(283.65,343.42), Vector2(280.8,353.38), Vector2(270.19,369.45),
	Vector2(255.93,379.55), Vector2(189.68,408.29), Vector2(175.77,413.2), Vector2(154.68,418.31),
	Vector2(131.41,420.11), Vector2(111.35,419.39), Vector2(81.59,411), Vector2(58.91,397.52),
	Vector2(42.01,384.9), Vector2(25.38,365.3), Vector2(14.86,346.43), Vector2(3.54,313.21),
	Vector2(0.16,287.65), Vector2(-0.19,14.28)
]
# Lap distance and height in metres from AHN, the Dutch national laser height model (0.5 m
# terrain grid, read at 2.5 m through PDOK), sampled every 20 m along the mapped trace and
# smoothed over about 80 m. AHN measures the banked surfaces; the lift the game adds to a
# banked road's centreline was taken out first, so the two are not counted twice.
# https://service.pdok.nl/rws/ahn/wcs/v1_0
const PROFILE := [
	Vector2(0,5.1), Vector2(100,5.2), Vector2(200,5.1), Vector2(300,5.2), Vector2(400,5.8), Vector2(499,6),
	Vector2(599,4.7), Vector2(699,4.6), Vector2(799,5.8), Vector2(899,1), Vector2(999,5.9), Vector2(1099,10.6),
	Vector2(1199,7.2), Vector2(1299,4.3), Vector2(1398,4.4), Vector2(1498,8.4), Vector2(1598,11.1), Vector2(1698,8.7),
	Vector2(1798,4.9), Vector2(1898,6.3), Vector2(1998,6.1), Vector2(2098,4.5), Vector2(2197,3.7), Vector2(2297,3.8),
	Vector2(2397,3.7), Vector2(2497,3.8), Vector2(2597,4.3), Vector2(2697,4.6), Vector2(2797,4.9), Vector2(2897,5.5),
	Vector2(2997,6.7), Vector2(3096,4.9), Vector2(3196,3.4), Vector2(3296,2.7), Vector2(3396,2.6), Vector2(3496,2.8),
	Vector2(3596,3.2), Vector2(3696,2), Vector2(3796,4.3), Vector2(3896,4.4), Vector2(3995,5.3), Vector2(4095,5.9),
	Vector2(4195,5.2), Vector2(4259,5.1)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[2,10,"TARZAN"], [15,18,"GERLACH"], [20,27,"HUGENHOLTZ"], [33,38,"HUNSERUG"],
	[39,42,"SLOTEMAKER"], [44,54,"SCHEIVLAK"], [57,64,"MASTERS"], [65,70,"BOCHT 9"],
	[73,79,"BOCHT 10"], [88,96,"HANS ERNST"], [98,104,"KUMHO"], [105,116,"ARIE LUYENDYK"]
]
# The two banked bends and their published angles in degrees.
const HUGENHOLTZ_BANK := 19.0
const LUYENDYK_BANK := 18.0

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.382,-0.924)
	land_tint = Color("#a7a477")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 19.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 5
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -200.0
	pit_to = 150.0
	pit_box_from = -90.0
	apply_profile(PROFILE,LAP_METRES)
	apply_banking([[bends[2].x,bends[2].y,HUGENHOLTZ_BANK],[bends[11].x,bends[11].y,LUYENDYK_BANK]])
	# The sprint ends beyond the banked Hugenholtz.
	sprint_finish = bends[2].y+50

func _init() -> void:
	rolling_terrain = true
	grid_spacing = 10.0
	terrain_margin = 7.0
	embankment_width = 38.0
	embankment_most = 42.0
	service_vehicles = true
	# Dune grass and sand.
	grass_color = Color("#989864")
	verge_color = Color("#b4aa80")

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	ground_material(grass_color).set_shader_parameter("dune_sand",true)
	# Support the high side of each bowl. A nearby lower street still needs
	# clearance under its road mesh, even when its neighbour is fully banked.
	var nearest := PackedFloat32Array()
	nearest.resize(hill_heights.size())
	nearest.fill(85.0)
	var ceiling := PackedFloat32Array()
	ceiling.resize(hill_heights.size())
	ceiling.fill(INF)
	var supported := hill_heights.duplicate()
	var radius := ceili(85.0/grid_spacing)
	for i in range(0,centres.size()-1,6):
		var centre := Vector2(centres[i].x,centres[i].z)
		var cell := Vector2i(((centre-hill_origin)/grid_spacing).floor())
		var right := Vector2(cos(headings[i]),sin(headings[i]))
		var slope := tan(banks[i])
		var left_clearance := bank_start(i*STEP,-1.0)+grid_spacing
		var right_clearance := bank_start(i*STEP,1.0)+grid_spacing
		for z in range(maxi(0,cell.y-radius),mini(hill_rows,cell.y+radius+2)):
			for x in range(maxi(0,cell.x-radius),mini(hill_columns,cell.x+radius+2)):
				var delta := hill_origin+Vector2(x,z)*grid_spacing-centre
				var distance := delta.length()
				if distance>85.0: continue
				var k := z*hill_columns+x
				nearest[k] = minf(nearest[k],distance)
				var lane := delta.dot(right)
				var edge := centres[i].y+absf(slope)*bank_reach+clampf(lane,-bank_reach,bank_reach)*slope
				var clearance := left_clearance if lane<0.0 else right_clearance
				ceiling[k] = minf(ceiling[k],edge-1.0+maxf(0.0,distance-clearance)*0.34)
				if lane*slope>0.0:
					var support := lerpf(edge-0.9-distance*0.035,hill_heights[k],smoothstep(44.0,82.0,distance))
					supported[k] = maxf(supported[k],support)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var p := hill_vertex(x,z)
			var k := z*hill_columns+x
			# Elongated, broken crests leave hollows between the sandy ridges.
			var wave := sin(p.x/31.0+p.z/53.0+0.65*sin(p.z/46.0))
			var dune := smoothstep(0.05,0.98,wave)*(4.5+2.0*cos(p.z/67.0))
			hill_heights[k] = minf(supported[k]+dune*smoothstep(25,68,nearest[k]),ceiling[k])

func has_outside_runoff(s: float) -> bool:
	# Gravel and sand on the outside of Tarzan, Hans Ernst and the Masters bends.
	for i in [0, 6, 9]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

func build_scenery() -> void:
	build_start_bridge("Z A N D V O O R T")
	build_corner_boards(BENDS,[0, 2, 8, 9])
	# Pit garages on the right of the start straight and a grandstand on the left.
	build_pit_garages(Color("#e07a1f"))
	for section in range(4):
		grandstand(LINE-60+section*29,-18,27.5,5,Color("#dc782a"),true)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# Stands on the dunes outside the two banked bends, rising with the bank.
	for bend_index in [2, 11]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		# The outside of a banked bend is its high side. Hugenholtz turns nearly half a circle, so
		# comparing its entry and exit directions would not tell the side.
		var outside := signf(bank_at(middle))
		grandstand(middle,outside*30,24,4,Color("#dc782a"),false,true)
		if bend_index==2:
			for k in range(5):
				# Hugenholtz lies behind the pit straight: no pole or banner in the pits.
				if in_pits(road(middle-16+k*8,outside*40),3.0): continue
				var pole := landmark_block(Vector3(0.16,8,0.16),middle-16+k*8,outside*40,0,Color("#c0bbb0"))
				if pole!=null:
					var banner := block(Vector3(2.8,1.36,0.10),pole.to_global(Vector3(1.35,3.1,0)),Color("#ec812f"))
					banner.basis = pole.basis
		crowd_spots.append(verge_floor(middle,outside*34)+Vector3.UP*3.0)
	for index: int in [0,9]:
		var side := outside_of(bends[index])
		for offset: float in [-65.0,-36.0]:
			var s := bends[index].x+offset
			var front := verge_floor(s,side*31.0)
			if in_pits(front,18.0) or not clear_of_road(front,25.0): continue
			grandstand(s,side*31,24,5,Color("#da762d"),false,true)
			crowd_spots.append(front+Vector3.UP*3.0)
	# The town of Zandvoort, south of the circuit behind the dunes, and a ring of tall stands round
	# the lap: they stand up against the sky where the low dunes leave the view open.
	build_town()
	build_tall_stands()
	build_dune_paths()
	for index: int in [3,5,9]:
		var side := outside_of(bends[index])
		var s := bends[index].x-26.0
		var lane := side*46.0
		var foot := verge_floor(s,lane)
		if clear_of_road(foot,37.0) and not in_pits(foot,9.0):
			build_viewing_shelter(s,lane)
	build_dressing()
	build_pine_belts()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	tree_mix = {"bush":0.35,"conifer":0.45,"broadleaf":0.2}
	build_forest(rng,700)

# Open-front timber shelters overlook the inland dune paths. Sink each post
# to the local ground while the floor and canopy stay level.
func build_viewing_shelter(s: float, lane: float) -> void:
	var outward := across(s)*signf(lane)
	var frame := Basis(outward,Vector3.UP,outward.cross(Vector3.UP))
	var centre := verge_floor(s,lane)
	var feet: Array[Vector3] = []
	var floor_y := centre.y
	for x: float in [-2.2,2.2]:
		for z: float in [-4.0,4.0]:
			var base := forest_floor(centre+frame*Vector3(x,0,z))
			feet.append(base)
			floor_y = maxf(floor_y,base.y)
	centre.y = floor_y+0.35
	var timber := Color("#846745")
	for base in feet:
		var h := centre.y+3.3-base.y
		var post := block(Vector3(0.23,h+0.2,0.23),base+Vector3.UP*(h*0.5-0.1),timber)
		post.basis = frame
	var floor_deck := block(Vector3(5.3,0.32,9.6),centre,timber)
	floor_deck.basis = frame
	var roof := block(Vector3(6.0,0.28,10.5),centre+Vector3.UP*3.25,Color("#c26535"))
	roof.basis = frame*Basis(Vector3.BACK,-0.09)
	var bench := block(Vector3(0.9,0.5,7.5),centre+outward+Vector3.UP*0.35,Color("#af9274"))
	bench.basis = frame

# Timber sand fences and clumps of marram trace short sections of the dunes.
# Race-weekend dressing (dressing.gd), not from the map: more stands round the outside of the
# bends, fans standing on the dunes all round the lap, walls with boards down the main straight,
# crowds on the way into the braking corners, and villages of tents, low buildings and parked cars
# in the hollows behind the dunes.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_ORANGE := Color("#dc782a")
const STAND_NAVY := Color("#21416b")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	for i: int in [0,1,3,5,6,9]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		var k := 0
		while s<bend.y+20.0:
			# Each stand's footprint: rows reaching about 9 m back from 30 m out, 27 m long.
			var place := dressing.frame(s,side*34.5)
			if dressing.allowed(s,side*34.5,place,Vector2(5.0,14.0)) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_ORANGE if k%2==0 else STAND_NAVY,k%3==1,true)
				dressing.claim(place,Vector2(5.0,14.0))
			s += 30.0
			k += 1
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1952
	# Fans on the dunes outside most bends, on the first 200 m of each at most.
	for i: int in [1,3,4,5,6,7,8,10]:
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-60.0,minf(bend.y+20.0,bend.x+140.0),outside_of(bend),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner.
	for i: int in [0,1,2,3,5,6,8,9,11]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)
	dressing.villages(rng,tree_allowed,Color("#f1ece0"),STAND_ORANGE)
	dressing.fill_infield(1953,tree_allowed,Color("#f1ece0"),STAND_ORANGE)

func tree_allowed(location: Vector3) -> bool:
	return not Dressing.in_crowd(crowd_ground,Vector2(location.x,location.z))

# Zandvoort's apartment blocks and houses, between bearings TOWN_BEARINGS from the circuit's middle,
# kept TOWN_GAP metres back from the road so the dunes stay open in front of them.
const TOWN_BEARINGS := Vector2(140.0,250.0)
const TOWN_GAP := 90.0
func build_town() -> void:
	var town := Town.new(self,1949)
	town.wall_colours = [Color("#efe9dc"),Color("#e2d6c2"),Color("#d9cdb8"),Color("#f4f0e6"),Color("#c9a98a"),Color("#b9806a")]
	town.pitched_share = 0.35
	town.roof_colour = Color("#6d4a3e")
	town.empty_share = 0.25
	town.floors = Vector2i(3,6)
	town.tall_share = 0.12
	town.tall_floors = Vector2i(9,13)
	town.build()

func town_allowed(location: Vector3) -> bool:
	var east := Vector2(-north.y,north.x)
	var offset := Vector2(location.x-ground_centre.x,location.z-ground_centre.z)
	var bearing := fposmod(rad_to_deg(atan2(offset.dot(east),offset.dot(north))),360.0)
	return bearing>TOWN_BEARINGS.x and bearing<TOWN_BEARINGS.y and clear_of_road(location,TOWN_GAP)

# Tall covered stands (dressing.gd tall_stands()) on the outside of every bend and down the
# straights, wherever the dunes leave room and level ground for one. The outside of a banked bend
# is its high side.
func build_tall_stands() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	dressing.tall_stands(tree_allowed,[STAND_ORANGE,STAND_NAVY],func(i: int) -> float:
		return signf(bank_at((bends[i].x+bends[i].y)*0.5)) if i==2 or i==11 else outside_of(bends[i]))

# Belts of dune pine and scrub 55 to 120 m out on both sides, broken into clumps, so that the
# skyline over the low dunes is never bare for long.
func build_pine_belts() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	dressing.tree_belts(1950,[Vector2(55.0,75.0),Vector2(95.0,120.0)],{"conifer":0.7,"bush":0.3},tree_allowed,45.0)

func build_dune_paths() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1949
	var grass := SurfaceTool.new()
	grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in range(8):
		var angle := blade*TAU/8
		var out := Vector3(cos(angle),0,sin(angle))
		var across_blade := Vector3(-out.z,0,out.x)*0.12
		var root := out*rng.randf_range(0.08,0.3)
		for vertex: Vector3 in [root-across_blade,root+across_blade,root+out*0.38+Vector3.UP*rng.randf_range(0.75,1.2)]:
			grass.set_normal(Vector3.UP)
			grass.add_vertex(vertex)
	var tuft := grass.commit()
	var paint := material(Color.WHITE)
	for index: int in [3,4,5,7,8,10]:
		var side := outside_of(bends[index])
		var previous := Vector3.ZERO
		for k in range(22):
			var s := bends[index].x-48.0+k*3.2
			var lane := side*(33.0+2.0*sin(k*0.15))
			var foot := verge_floor(s,lane)
			if not clear_of_road(foot,27.0) or in_pits(foot,7.0):
				previous = Vector3.ZERO
				continue
			var post := Vector3(0.16,1.35,0.17)
			scenery.add_box(post,Transform3D(Basis.IDENTITY,foot+Vector3.UP*0.60),paint,
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON,true,Color("#887357"))
			if previous!=Vector3.ZERO:
				var basis := Basis.looking_at(foot-previous)
				for height: float in [0.45,0.95]:
					var pose := Transform3D(basis,(foot+previous)*0.5+Vector3.UP*height)
					scenery.add_box(Vector3(0.1,0.12,foot.distance_to(previous)),pose,paint,
						GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color("#a48b68"))
			previous = foot
			for clump in range(6):
				var station := s+rng.randf_range(-2.0,2.0)
				var base := verge_floor(station,lane+side*rng.randf_range(1.0,5.0))
				if not clear_of_road(base,24.0) or in_pits(base,4.0): continue
				var scale_factor := rng.randf_range(0.7,1.6)
				var pose := Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale_factor),base)
				scenery.add(tuft,pose,paint,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
					Color("#a7a062").lerp(Color("#cfbb83"),rng.randf()),0.0,175.0,true)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The North Sea beyond the dunes to the west, the town to the south, dunes elsewhere.
	return [[200,340,"sea",0,0],[340,200,"hills",0.8,0.8],[150,205,"city",1.2,0.7]]
