extends "res://src/tracks/hill_track.gd"

# Circuit of the Americas, Austin: projected longitude/latitude in metres, rotated to put the start/finish straight along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/us-2012.geojson
# The trace runs anticlockwise. Its first point is moved 17 m up the straight onto the start line,
# which lies 323 m beyond the timing line (the race is 323 m short of 56 laps), located from
# Formula 1 timing position data.
const LAP_METRES := 5513.0
const POINTS := [
	Vector2(0,0), Vector2(0,-194.14), Vector2(-3.46,-249.67), Vector2(-9.02,-290.37),
	Vector2(-12.31,-304.48), Vector2(-14.27,-309.43), Vector2(-18.59,-313.25), Vector2(-24.2,-315.29),
	Vector2(-30.44,-314.74), Vector2(-35.26,-313.11), Vector2(-39.42,-309.06), Vector2(-97.75,-216.69),
	Vector2(-125.1,-174.47), Vector2(-134.84,-163.14), Vector2(-144.31,-154.86), Vector2(-156.15,-146.16),
	Vector2(-168.58,-139.82), Vector2(-185.23,-133.06), Vector2(-201.69,-130.15), Vector2(-217.28,-128.66),
	Vector2(-235.41,-129.46), Vector2(-250.95,-133.8), Vector2(-270.59,-140.77), Vector2(-377.22,-178.75),
	Vector2(-421.04,-194.12), Vector2(-432.84,-195.54), Vector2(-445.28,-195.09), Vector2(-455.7,-194.78),
	Vector2(-467.98,-191.64), Vector2(-478.18,-188.55), Vector2(-507.11,-178.64), Vector2(-518.76,-178.09),
	Vector2(-532.7,-177.92), Vector2(-545.51,-182.22), Vector2(-554.94,-186.39), Vector2(-576.05,-198.59),
	Vector2(-594.03,-206.88), Vector2(-606.56,-209.93), Vector2(-616.6,-210.04), Vector2(-628.4,-207.89),
	Vector2(-639.6,-201.79), Vector2(-658.54,-191.12), Vector2(-670.32,-183.95), Vector2(-684.24,-177.15),
	Vector2(-695.73,-173.9), Vector2(-707.52,-171.75), Vector2(-720.31,-171.03), Vector2(-732.68,-171.38),
	Vector2(-748.28,-174.19), Vector2(-764.62,-178.63), Vector2(-780.37,-185.01), Vector2(-795.57,-193.19),
	Vector2(-806.66,-201.93), Vector2(-814.08,-210.53), Vector2(-819.43,-217.95), Vector2(-825.36,-232.17),
	Vector2(-850.22,-333.11), Vector2(-853.05,-342.54), Vector2(-859.04,-350.06), Vector2(-866.09,-353.91),
	Vector2(-886.88,-361.44), Vector2(-914.58,-367.65), Vector2(-937.23,-370.01), Vector2(-963.96,-369.12),
	Vector2(-982.44,-369.64), Vector2(-995.82,-372.87), Vector2(-1007.34,-378.94), Vector2(-1014.68,-384.76),
	Vector2(-1022.84,-394.99), Vector2(-1028.76,-409.2), Vector2(-1030.97,-421.96), Vector2(-1029.62,-434.72),
	Vector2(-1027.93,-442.58), Vector2(-1024.93,-451.49), Vector2(-1020.85,-460.65), Vector2(-1019.37,-470.56),
	Vector2(-1021.91,-478.74), Vector2(-1026.82,-484.91), Vector2(-1162.4,-594.51), Vector2(-1172.04,-600.72),
	Vector2(-1179.17,-603.77), Vector2(-1186.08,-604.78), Vector2(-1342.79,-607.27), Vector2(-1480.26,-609.73),
	Vector2(-1534.74,-609.22), Vector2(-1562.96,-604.31), Vector2(-1568.58,-601.18), Vector2(-1572.08,-596.3),
	Vector2(-1572,-591.2), Vector2(-1571.69,-584.93), Vector2(-1569.37,-579.52), Vector2(-1565.13,-574.91),
	Vector2(-1558.14,-569.53), Vector2(-1399.05,-463.43), Vector2(-1292.1,-386.35), Vector2(-1178.21,-298.07),
	Vector2(-1047.65,-188.15), Vector2(-968.81,-117.07), Vector2(-897.41,-50.15), Vector2(-695.07,153.2),
	Vector2(-670.71,174.48), Vector2(-666.19,176.05), Vector2(-661.02,174.14), Vector2(-658.08,171.06),
	Vector2(-656.08,164.3), Vector2(-651.42,136.6), Vector2(-622.15,30.25), Vector2(-603.8,-20.77),
	Vector2(-599.58,-26.35), Vector2(-590.76,-31.16), Vector2(-582.85,-32.3), Vector2(-574.15,-29.77),
	Vector2(-569.04,-25.85), Vector2(-560.39,-17.5), Vector2(-530.72,26.49), Vector2(-529.49,32.15),
	Vector2(-529.97,38.32), Vector2(-531.24,45.11), Vector2(-534.46,52.84), Vector2(-550.7,79.56),
	Vector2(-556.87,90.38), Vector2(-560.43,102.69), Vector2(-566.61,152.01), Vector2(-566.74,158.63),
	Vector2(-564.93,165.18), Vector2(-561.82,170.69), Vector2(-542.97,199.33), Vector2(-538.37,204.39),
	Vector2(-533.76,205.89), Vector2(-527.65,206.06), Vector2(-521.62,203.46), Vector2(-517.32,197.08),
	Vector2(-469.49,74.59), Vector2(-446.85,22.36), Vector2(-437.59,12.03), Vector2(-426.63,4.02),
	Vector2(-416.64,-1.11), Vector2(-406.23,-5.72), Vector2(-385.62,-12.68), Vector2(-361.55,-18.7),
	Vector2(-350.34,-18.91), Vector2(-336.75,-15.23), Vector2(-323.64,-8.96), Vector2(-270.74,17.99),
	Vector2(-261.88,24.82), Vector2(-254.73,32.9), Vector2(-243.54,49.43), Vector2(-233.87,65.84),
	Vector2(-227.07,83.65), Vector2(-220.83,104.14), Vector2(-217.98,124.49), Vector2(-217.5,139.36),
	Vector2(-223.13,154.06), Vector2(-252.55,256.83), Vector2(-269.96,332.57), Vector2(-270.93,341.34),
	Vector2(-268.84,349.14), Vector2(-264.35,357.98), Vector2(-258.67,364.4), Vector2(-248.71,371.71),
	Vector2(-236.19,379.93), Vector2(-225.1,386.34), Vector2(-32.03,487.99), Vector2(-18.87,492.01),
	Vector2(-10.31,490.97), Vector2(-2.7,487.85), Vector2(0.38,482.44), Vector2(1.65,475.65),
	Vector2(2.2,467.96), Vector2(2.92,333.46)
]
# Lap distance and altitude in metres, from the start line: USGS 3DEP heights (the 10 m national
# dataset, which matches the 1 m lidar flown here in 2017 to within 0.1 m at six checked points),
# sampled every 20 m along the mapped trace through OpenTopoData, smoothed over about 60 m and kept
# every 40 m. The road climbs about 26 m from the line to Turn 1.
# https://www.opentopodata.org/datasets/ned/
const PROFILE := [
	Vector2(0,155.2), Vector2(40,156.4), Vector2(80,158.4), Vector2(120,161.1), Vector2(160,164.7), Vector2(200,169.1),
	Vector2(240,174.1), Vector2(280,178.8), Vector2(320,181.6), Vector2(360,180.9), Vector2(400,177.4), Vector2(439,172.8),
	Vector2(479,169.0), Vector2(519,166.1), Vector2(559,164.0), Vector2(599,162.9), Vector2(639,162.6), Vector2(679,163.2),
	Vector2(719,164.3), Vector2(759,165.0), Vector2(799,165.1), Vector2(839,164.9), Vector2(879,164.3), Vector2(919,163.6),
	Vector2(959,163.0), Vector2(999,162.8), Vector2(1039,162.9), Vector2(1079,162.6), Vector2(1119,162.3), Vector2(1159,162.3),
	Vector2(1199,162.8), Vector2(1239,163.6), Vector2(1278,164.5), Vector2(1318,165.1), Vector2(1358,165.1), Vector2(1398,164.6),
	Vector2(1438,164.5), Vector2(1478,165.5), Vector2(1518,167.5), Vector2(1558,169.6), Vector2(1598,171.7), Vector2(1638,173.7),
	Vector2(1678,175.3), Vector2(1718,176.0), Vector2(1758,175.8), Vector2(1798,174.9), Vector2(1838,173.0), Vector2(1878,170.4),
	Vector2(1918,167.8), Vector2(1958,165.7), Vector2(1998,164.2), Vector2(2038,163.3), Vector2(2077,163.0), Vector2(2117,163.2),
	Vector2(2157,164.1), Vector2(2197,165.5), Vector2(2237,166.6), Vector2(2277,166.4), Vector2(2317,164.5), Vector2(2357,162.1),
	Vector2(2397,160.2), Vector2(2437,159.1), Vector2(2477,158.7), Vector2(2517,159.0), Vector2(2557,160.0), Vector2(2597,161.2),
	Vector2(2637,162.1), Vector2(2677,162.7), Vector2(2717,163.0), Vector2(2757,162.9), Vector2(2797,162.5), Vector2(2837,161.8),
	Vector2(2877,160.9), Vector2(2916,160.3), Vector2(2956,160.0), Vector2(2996,160.0), Vector2(3036,160.1), Vector2(3076,160.3),
	Vector2(3116,160.4), Vector2(3156,160.6), Vector2(3196,160.6), Vector2(3236,160.5), Vector2(3276,160.3), Vector2(3316,160.0),
	Vector2(3356,159.4), Vector2(3396,158.8), Vector2(3436,158.3), Vector2(3476,157.8), Vector2(3516,157.5), Vector2(3556,158.0),
	Vector2(3596,158.9), Vector2(3636,159.9), Vector2(3676,160.6), Vector2(3716,160.8), Vector2(3755,160.3), Vector2(3795,159.6),
	Vector2(3835,159.0), Vector2(3875,158.6), Vector2(3915,158.6), Vector2(3955,158.8), Vector2(3995,158.9), Vector2(4035,159.1),
	Vector2(4075,159.3), Vector2(4115,159.7), Vector2(4155,160.3), Vector2(4195,160.9), Vector2(4235,161.5), Vector2(4275,162.1),
	Vector2(4315,162.6), Vector2(4355,162.6), Vector2(4395,162.2), Vector2(4435,161.2), Vector2(4475,159.8), Vector2(4515,158.1),
	Vector2(4554,156.8), Vector2(4594,156.1), Vector2(4634,155.8), Vector2(4674,156.0), Vector2(4714,155.8), Vector2(4754,154.7),
	Vector2(4794,153.0), Vector2(4834,151.8), Vector2(4874,151.2), Vector2(4914,151.3), Vector2(4954,152.0), Vector2(4994,153.2),
	Vector2(5034,154.3), Vector2(5074,154.8), Vector2(5114,154.8), Vector2(5154,154.9), Vector2(5194,154.9), Vector2(5234,154.9),
	Vector2(5274,154.9), Vector2(5314,154.9), Vector2(5354,154.9), Vector2(5393,154.9), Vector2(5433,154.8), Vector2(5473,154.9),
	Vector2(5513,155.2)
]
# Entry and exit point indices on the mapped trace, in driving order. The numbering and each
# corner's apex come from Formula 1 timing data.
const BENDS := [
	[4,10,"TURN 1"], [12,21,"TURN 2"], [24,29,"TURN 3"], [30,34,"TURN 4"],
	[35,40,"TURN 5"], [42,55,"TURN 6"], [56,62,"TURN 7"], [63,73,"TURN 8"],
	[74,77,"TURN 9"], [78,81,"TURN 10"], [84,92,"TURN 11"], [99,104,"TURN 12"],
	[107,111,"TURN 13"], [113,118,"TURN 14"], [126,131,"TURN 15"], [133,136,"TURN 16"],
	[137,142,"TURN 17"], [143,151,"TURN 18"], [154,159,"TURN 19"], [162,168,"TURN 20"]
]
const BRAKING := [0, 10, 11, 14, 19]

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(-0.78,0.626)
	land_tint = Color("#7d8455")
	city_tint = Color("#8a8f96")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 28.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 1
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -280.0
	pit_to = 190.0
	pit_box_from = -120.0
	# The pit lane runs on the left of the start straight, inside the lap.
	pit_side = -1.0
	apply_profile(PROFILE,LAP_METRES)
	# The sprint ends after the esses, beyond Turn 6.
	sprint_finish = bends[5].y+50

func _init() -> void:
	# Rolling prairie that rises with the road to the hill at Turn 1 and eases into low hills
	# away from it, rather than a plain below the road.
	rolling_terrain = true
	service_vehicles = true
	grid_spacing = 12.0
	terrain_clearance_grade = 0.3
	fill_grade = 0.2
	embankment_width = 30.0
	embankment_most = 44.0
	upland_rise = 9.0
	upland_reach = Vector2(60.0,240.0)
	upland_seed = 2012
	# Dry Texas grass.
	grass_color = Color("#8f9560")
	verge_color = Color("#959a63")
	# Wide asphalt run-off outside the heavy braking zones.
	runoff_paved = true

func has_outside_runoff(s: float) -> bool:
	for i in [0, 10, 11, 14, 18, 19]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# The observation tower stands in the infield beside Turns 16 to 18: a slim core, a deck near
# the top and a red canopy of steel tubes falling from its crown to the ground.
var tower_at := Vector3.INF
func build_tower() -> void:
	var middle := (bends[16].x+bends[16].y)*0.5
	var inside := -outside_of(bends[16])
	for lane: float in [90.0,120.0,150.0,70.0]:
		var core := landmark_block(Vector3(6,77,6),middle,inside*lane,0.0,Color("#c9ccca"),40.0)
		if core==null: continue
		tower_at = core.position
		var crown := core.position+Vector3.UP*38.5
		var deck := block(Vector3(15,4.5,15),crown-Vector3.UP*4.0,Color("#eef0ee"))
		deck.rotation.y = core.rotation.y
		var red := Color("#c8321f")
		for k in range(14):
			var angle := TAU*k/14.0
			var foot := core.position+Vector3(cos(angle)*24.0,-38.5,sin(angle)*24.0)
			var length := crown.distance_to(foot)
			var tube := block(Vector3(0.7,0.7,length),(crown+foot)*0.5,red)
			tube.look_at(foot)
		landmark_zones.append(Vector3(middle-120.0,middle+120.0,inside))
		return

func build_scenery() -> void:
	build_start_bridge("A U S T I N")
	build_corner_boards(BENDS,BRAKING)
	# Pit garages on the left of the start straight and a grandstand on the right.
	build_pit_garages(Color("#2c4f8f"))
	for section in range(5):
		grandstand(LINE-90+section*29,18,27.5,6,Color("#a33b32"),true)
	crowd_spots.append(road(LINE-15,26)+Vector3.UP*3.0)
	# Stands on the hill outside Turn 1 and around the stadium section, standing on the ground
	# rather than at the road's height.
	for bend_index in [0, 11, 14]:
		var corner: Vector2 = bends[bend_index]
		var middle := (corner.x+corner.y)*0.5
		var outside := outside_of(corner)
		grandstand(middle,outside*32,32,6,Color("#2c4f8f"),false,true)
		crowd_spots.append(verge_floor(middle,outside*36)+Vector3.UP*3.0)
	build_tower()
	build_hillside_crowd()
	build_amphitheatre()
	# Tall covered stands round the lap, before the rest of the dressing takes the ground.
	gather_boxes(self)
	var stands := Dressing.new(self)
	stands.mark_taken()
	stands.tall_stands(tree_allowed,[STAND_RED,STAND_BLUE])
	build_dressing()
	# Belts of live oak and Ashe juniper behind the tyre walls and farther out on the prairie, so
	# trees stand against the sky all round the lap.
	gather_boxes(self)
	var belts := Dressing.new(self)
	belts.mark_taken()
	belts.tree_belts(2015,[Vector2(35.0,55.0),Vector2(75.0,105.0)],{"broadleaf":0.62,"conifer":0.38},tree_allowed,28.0)
	# Clumps of live oak and Ashe juniper on the prairie.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2012
	tree_mix = {"broadleaf":0.62,"conifer":0.33,"poplar":0.05}
	build_forest(rng,250)

# Race-weekend dressing (dressing.gd), not from the map: more stands round the outside of the
# braking corners and the Esses, fans on the prairie slopes through the Esses and the stadium
# section, walls with boards down the back straight, crowds on the way into the braking corners,
# and villages of tents, low buildings and parked cars.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#a33b32")
const STAND_BLUE := Color("#2c4f8f")
var crowd_ground: Array = []
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	for i: int in BRAKING+[1,5,7]:
		var bend: Vector2 = bends[i]
		var side := outside_of(bend)
		var s := bend.x-60.0
		var k := 0
		while s<bend.y+20.0:
			# Each stand's footprint: rows reaching about 9 m back from 30 m out, 27 m long.
			var place := dressing.frame(s,side*34.5)
			if dressing.allowed(s,side*34.5,place,Vector2(5.0,14.0)) and dressing.level_enough(s,side*30.0,12.0):
				grandstand(s,side*30.0,27,6 if k%3==1 else 5,STAND_RED if k%2==0 else STAND_BLUE,k%3==1,true)
				dressing.claim(place,Vector2(5.0,14.0))
			s += 30.0
			k += 1
	# Taken again, so nothing lands on the new stands.
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2013
	# On the first 200 m of each bend at most.
	for i: int in [2,4,6,8,13,17]:
		var bend: Vector2 = bends[i]
		var slope := dressing.hillside_crowd(bend.x-60.0,minf(bend.y+20.0,bend.x+140.0),outside_of(bend),rng)
		if not slope.is_empty(): crowd_ground.append(slope)
	# The long straights have walls on both sides.
	for straight: Array in dressing.wall_straights():
		if straight[1]-straight[0]>600.0: dressing.wall_run(straight[0],straight[1],-straight[2])
	# Crowds along both sides on the way into each braking corner and a few slower ones.
	for i: int in BRAKING+[5,12,15]:
		var from := bends[i].x-150.0
		if i>0: from = maxf(bends[i-1].y+20.0,from)
		for side: float in [-1.0,1.0]:
			if bends[i].x-from>50.0: dressing.crowd_line(from,bends[i].x-10.0,side,rng,tree_allowed)
	dressing.villages(rng,tree_allowed,Color("#ece5d6"),STAND_BLUE)
	dressing.fill_infield(2014,tree_allowed,Color("#ece5d6"),STAND_BLUE)

func tree_allowed(location: Vector3) -> bool:
	return not Dressing.in_crowd(crowd_ground,Vector2(location.x,location.z))

const SHIRTS := [Color("#d24a3a"),Color("#f0eee6"),Color("#2f5d9c"),Color("#f2a33a"),Color("#3b3b3f"),
	Color("#5aa06a"),Color("#e7d36b"),Color("#9c4f8e")]
const BLANKETS := [Color("#c43c33"),Color("#2e6aa8"),Color("#e8b23c"),Color("#f1ece1"),Color("#3d8a5a")]

# General admission on the hill beyond Turn 1: fans on blankets in groups across the slope, under
# a few pop-up shades, looking down on the hairpin. People and blankets are left out with Low
# graphics, the shades stay.
func build_hillside_crowd() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	var canvas := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hairpin: Vector2 = bends[0]
	var middle := (hairpin.x+hairpin.y)*0.5
	var outside := outside_of(hairpin)
	for row in range(11):
		for k in range(30):
			var s := middle-120.0+k*5.6+rng.randf_range(-1.8,1.8)
			var lane := outside*(54.0+row*5.6+rng.randf_range(-1.8,1.8))
			var foot := forest_floor(road(s,lane))
			if not clear_of_road(foot,46.0) or rng.randf()<0.2: continue
			var turn := Basis(Vector3.UP,atan2(-direction(s).x,-direction(s).z)+rng.randf_range(-0.4,0.4))
			var blanket: Color = BLANKETS[rng.randi_range(0,BLANKETS.size()-1)]
			scenery.add_box(Vector3(2.0,0.06,2.6),Transform3D(turn,foot+Vector3.UP*0.04),canvas,flat,false,blanket,true)
			for person in range(rng.randi_range(2,4)):
				var standing := rng.randf()<0.25
				var height := 1.7 if standing else 0.95
				var spot := foot+turn*Vector3(rng.randf_range(-0.7,0.7),0,rng.randf_range(-0.9,0.9))
				var shirt: Color = SHIRTS[rng.randi_range(0,SHIRTS.size()-1)]
				scenery.add_box(Vector3(0.5,height,0.34),Transform3D(turn,spot+Vector3.UP*height*0.5),canvas,shade,true,shirt,true)
			if rng.randf()<0.12:
				# A pop-up shade: a square canopy on four legs.
				var top: Color = [Color.WHITE,Color("#2c4f8f"),Color("#c8321f")][rng.randi_range(0,2)]
				scenery.add_box(Vector3(3.2,0.12,3.2),Transform3D(turn,foot+Vector3.UP*2.7+turn*Vector3(0,0,-2.4)),canvas,shade,false,top)
				for corner: Vector2 in [Vector2(-1.5,-1.5),Vector2(1.5,-1.5),Vector2(-1.5,1.5),Vector2(1.5,1.5)]:
					var leg := foot+turn*Vector3(corner.x,0,corner.y-2.4)
					scenery.add_box(Vector3(0.07,2.7,0.07),Transform3D(Basis.IDENTITY,leg+Vector3.UP*1.35),canvas,flat,false,Color("#bfc3c4"))
	landmark_zones.append(Vector3(middle-130.0,middle+60.0,outside))

# The amphitheatre in the infield near the tower: a white sail of a canopy over the stage and a
# bowl of terraced seats rising away from it, its back to the nearest road.
func build_amphitheatre() -> void:
	var sweep: Vector2 = bends[16]
	var middle := (sweep.x+sweep.y)*0.5
	var inside := -outside_of(bends[16])
	for offset: float in [-190.0,190.0,-260.0,260.0,-130.0]:
		for lane: float in [150.0,190.0,120.0,230.0]:
			var s := middle+offset
			var centre := forest_floor(road(s,inside*lane))
			if not clear_of_road(centre,72.0): continue
			if tower_at!=Vector3.INF and Vector2(tower_at.x-centre.x,tower_at.z-centre.z).length()<95.0: continue
			lay_amphitheatre(s,centre,inside)
			landmark_zones.append(Vector3(s-90.0,s+90.0,inside))
			return

var amphitheatre_at := Vector3.INF
func lay_amphitheatre(s: float, centre: Vector3, inside: float) -> void:
	amphitheatre_at = centre
	var canvas := material(Color.WHITE)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The bowl opens toward the road: the stage's back is to it.
	var away := across(s)*inside
	away = Vector3(away.x,0,away.z).normalized()
	var facing := Basis.looking_at(-away,Vector3.UP)
	var floor := centre.y
	# Stage, back wall and a canopy tilted up toward the seats on four masts.
	scenery.add_box(Vector3(24,1.6,12),Transform3D(facing,centre+Vector3.UP*0.8),canvas,shade,true,Color("#4a4c50"))
	scenery.add_box(Vector3(26,9,0.8),Transform3D(facing,centre+Vector3.UP*4.5-away*6.4),canvas,shade,true,Color("#2b2d31"))
	scenery.add_box(Vector3(34,0.5,24),Transform3D(facing*Basis(Vector3.RIGHT,-0.16),centre+Vector3.UP*15.0+away*3.0),canvas,shade,false,Color("#f4f4f1"))
	for corner: Vector2 in [Vector2(-15,-8),Vector2(15,-8),Vector2(-15,13),Vector2(15,13)]:
		var mast := centre+facing.x*corner.x+away*corner.y
		var height := 13.6+corner.y*0.16
		scenery.add_box(Vector3(0.6,height,0.6),Transform3D(Basis.IDENTITY,mast+Vector3.UP*height*0.5),canvas,shade,true,Color("#d9dcdc"))
	# Grassed terraces in arcs round the stage, each one stepping up from the last and resting on
	# the ground, with a coloured lip of seats, and a grass bank behind the last.
	var turf := grass_color.lightened(0.08)
	for row in range(11):
		var radius := 24.0+row*3.2
		var segments := ceili(radius*2.4/4.0)
		for k in range(segments+1):
			var angle := lerpf(-1.2,1.2,float(k)/segments)
			var outward := away.rotated(Vector3.UP,angle)
			var spot := centre+outward*radius
			var ground := forest_floor(spot).y
			var top := maxf(floor+0.6+minf(row,9)*0.55,ground+0.4)
			var turn := Basis.looking_at(-outward,Vector3.UP)
			var width := radius*2.4/segments
			if row==10:
				# The bank falls from the top terrace to the ground at about 1 in 2.5.
				var rise := maxf(top-ground,0.5)
				var tilt := atan2(rise,rise*2.5)
				var run := rise*2.5
				var middle_bank := Vector3(spot.x,top-rise*0.5,spot.z)+outward*(run*0.5-1.6)
				scenery.add_box(Vector3(width+0.6,0.8,sqrt(rise*rise+run*run)),Transform3D(turn*Basis(Vector3.RIGHT,tilt),middle_bank),canvas,shade,false,turf)
				continue
			var depth := top-ground+1.0
			scenery.add_box(Vector3(width+0.3,depth,3.2),Transform3D(turn,Vector3(spot.x,top-depth*0.5,spot.z)),canvas,shade,true,turf)
			scenery.add_box(Vector3(width,0.45,0.8),Transform3D(turn,Vector3(spot.x,top+0.22,spot.z)-outward*0.6),canvas,flat,false,Color("#a33b32") if row%3!=1 else Color("#2c4f8f"),true)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# Austin's skyline far to the north-west, low prairie hills elsewhere.
	return [[285,325,"city",0.8,0.3],[325,285,"hills",0.4,0.6]]
