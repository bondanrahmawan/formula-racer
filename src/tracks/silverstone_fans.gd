extends "res://src/tracks/dressing.gd"

# Silverstone's race weekend: standing crowds, the main stage, the Boxpark fan park, big screens,
# food stalls and campsites. Which part of the circuit each belongs to follows the 2027 ticket and
# general admission maps. Those are not to scale, so the exact positions are placed by eye, on
# ground OpenStreetMap shows as open or as car park. Positions are in plan metres (silverstone_map.gd).

# Pieces spread thin over the park are drawn in squares this wide, to need few batches.
const SPREAD_CELL := 1600.0

# Standing viewing areas: [from, to, side, reach], from and to in lap metres from the line, side -1
# for the left, reach in metres behind the barrier.
const STANDING := [
	# Before the Abbey stands, and outside The Loop and Aintree.
	[870.0,1060.0,-1.0,20.0],[1075.0,1175.0,-1.0,20.0],
	# The Wellington enclosure, across the road from the main stage.
	[1190.0,1780.0,-1.0,18.0],
	# Inside Brooklands and Luffield.
	[1925.0,2165.0,1.0,20.0],
	# Along the old pits to Copse, and after Copse.
	[2640.0,2840.0,-1.0,18.0],[3165.0,3320.0,-1.0,20.0],
	# The banks at Becketts and Chapel, and all of the Hangar Straight's outside.
	[3590.0,3675.0,-1.0,24.0],[3925.0,3975.0,-1.0,24.0],[4055.0,4780.0,-1.0,24.0],
	# The inside before the Hangar stand, in front of Boxpark.
	[4160.0,4325.0,1.0,16.0],
	# Between the Landostand and the Vale stand.
	[5080.0,5215.0,-1.0,20.0],
]

# Groups of eight simple people added to each 8 by 4 m of a standing area, on average.
const PACKED := 2.25

# The ground of the main stage and its audience, of the fan park, and of the campsites beyond Stowe
# and behind Vale.
const STAGE_GROUND := Rect2(-170,-1010,110,92)
const BOXPARK_GROUND := Rect2(448,-536,76,84)
const CAMPSITES := [
	[[762,40],[890,40],[905,60],[905,150],[770,365],[734,365],[754,290],[762,200]],
	[[330,425],[368,440],[408,555],[207,555],[265,500],[318,440]],
]
const MOST_CAMP_PITCHES := 420

# Big screens: [x, z, x and z of the spectators it faces].
const SCREENS := [
	[75,-290,-30,-270],[250,-560,165,-570],[-408,-722,-500,-715],[-432,-862,-520,-862],[-20,-882,-20,-800],
	[455,-700,575,-800],[553,-352,640,-340],[602,262,700,285],[372,192,320,345],[92,205,20,320],[-45,-1228,-30,-1370],
]
const CANOPIES := [Color("#c8423a"),Color("#f2c230"),Color("#2f5f8a"),Color("#3f7d52"),Color("#e07b39"),Color("#f2efe6")]
const CONTAINERS := [Color("#23272b"),Color("#b5472f"),Color("#2f5f8a"),Color("#d08a2e"),Color("#3b4147"),Color("#3f7d52")]
const STEEL := Color("#2b3036")

# What stands, for the tests.
var screens := 0
var stalls := 0
var pitches := 0
var slopes: Array = []
static var camp_rings: Array[PackedVector2Array] = []

# Whether a plan point lies on the stage's ground, the fan park or a campsite.
static func on_fan_ground(at: Vector2) -> bool:
	if STAGE_GROUND.has_point(at) or BOXPARK_GROUND.has_point(at): return true
	if camp_rings.is_empty():
		for camp: Array in CAMPSITES: camp_rings.append(ring(camp))
	for outline in camp_rings:
		if Geometry2D.is_point_in_polygon(at,outline): return true
	return false

static func ring(points: Array) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for p: Array in points: outline.append(Vector2(p[0],p[1]))
	return outline

func build_fans(random: RandomNumberGenerator) -> void:
	packing.seed = 1952
	cell = SPREAD_CELL
	main_stage(random)
	boxpark(random)
	for site: Array in SCREENS: big_screen(site)
	food_stalls(random)
	cell = SceneryBatch.CELL
	for area: Array in STANDING:
		var slope := hillside_crowd(track.LINE+area[0],track.LINE+area[1],area[2],random,track.spectator_ground,area[3],2,SHIRTS,6.0,PACKED)
		if not slope.is_empty(): slopes.append(slope)
	for bank: Array in track.Map.STANDING_BANKS: fill_terrace(bank[1],random)
	for camp: Array in CAMPSITES:
		var outline := PackedVector2Array()
		for p in ring(camp): outline.append(p*track.plan_scale)
		pitches += lay_camp(outline,random,MOST_CAMP_PITCHES-pitches)

# A frame on the ground at a plan point, +Z pointing along facing.
func ground_frame(at: Vector2, facing: Vector2) -> Transform3D:
	var ahead := Vector3(facing.x,0,facing.y).normalized()
	return Transform3D(Basis(Vector3.UP.cross(ahead),Vector3.UP,ahead),track.forest_floor(track.plan_point(at)))

# One spectator on the ground at a point of the frame, facing +Z give or take.
func stand_person(place: Transform3D, at: Vector3, random: RandomNumberGenerator, on_floor := true) -> void:
	var spot := place*at
	if on_floor: spot = track.forest_floor(spot)
	var look := Basis(Vector3.UP,random.randf_range(-0.5,0.5)).scaled(Vector3(1,random.randf_range(0.9,1.1),1))
	track.scenery.add(person,Transform3D(place.basis*look,spot),people,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		SHIRTS[random.randi_range(0,SHIRTS.size()-1)],0.0,-1.0,true)

# A group of simple people on level ground at a point of the frame, facing +Z.
func stand_clump(place: Transform3D, at: Vector3) -> void:
	add_clump(Transform3D(place.basis,track.forest_floor(place*at)))

# A lit video screen on the +Z side of the point, size metres wide and high.
func lit_panel(place: Transform3D, at: Vector3, size: Vector2) -> void:
	put(place,at,Vector3(size.x+0.8,size.y+0.8,0.8),STEEL)
	track.scenery.add_box(Vector3(size.x,size.y,0.12),place*Transform3D(Basis.IDENTITY,at+Vector3(0,0,0.45)),
		track.night_material(Color("#2c5f8f"),Color("#4d92cc")),GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color.WHITE,false,cell)

# The main stage by the Wellington Straight, its back to the north, with its audience between it
# and the road.
func main_stage(random: RandomNumberGenerator) -> void:
	var s: float = track.plan_scale
	var ground_middle := STAGE_GROUND.get_center()
	claim(ground_frame(ground_middle,Vector2.DOWN),STAGE_GROUND.size*0.5*s)
	var place := ground_frame(Vector2(ground_middle.x,STAGE_GROUND.position.y+14.0),Vector2.DOWN)
	track.landmark_spots.append(place.origin)
	put(place,Vector3(0,0.2,0),Vector3(34,3.6,16),Color("#1d2024"),true)
	put(place,Vector3(0,8.5,-7.2),Vector3(34,13,0.6),Color("#171a1e"))
	for x: float in [-17.0,17.0]:
		for z: float in [-7.0,8.0]: put(place,Vector3(x,7.5,z),Vector3(1.0,19,1.0),Color("#8f979d"),true)
	put(place,Vector3(0,17.2,0.5),Vector3(38,1.0,18),Color("#dfe3e4"))
	put(place,Vector3(0,16.2,9.4),Vector3(38,2.2,0.5),track.STAND_BLUE)
	put(place,Vector3(0,14.8,4.0),Vector3(30,0.5,0.5),Color("#c9ced1"))
	lit_panel(place,Vector3(0,8.6,-6.4),Vector2(18,8))
	for x: float in [-24.0,24.0]:
		# A screen on a tower beside the stage, and a column of speakers inside it.
		put(place,Vector3(x,3.0,0),Vector3(10,8,3),STEEL,true)
		lit_panel(place,Vector3(x,11.0,0.6),Vector2(10,7))
		put(place,Vector3(x*0.62,11.0,8.6),Vector3(1.4,7.0,1.4),Color("#121417"))
	# The mixing tower in the middle of the audience.
	put(place,Vector3(0,2.5,38),Vector3(7,6,5),Color("#33383d"),true)
	put(place,Vector3(0,5.8,38),Vector3(8.4,0.4,6.4),Color("#dfe3e4"))
	var x := -46.0
	while x<=46.0:
		var z := 13.0
		while z<=72.0:
			# Packed at the front, thinner toward the back and the sides.
			var keen := 0.85-z*0.0085-absf(x)*0.006
			if random.randf()<keen and not (absf(x)<5.0 and absf(z-38.0)<4.5):
				var spot := place*Vector3(x+random.randf_range(-0.5,0.5),0,z+random.randf_range(-0.5,0.5))
				var toward := Transform3D(Basis(Vector3.UP,PI)*place.basis,spot)
				stand_person(toward,Vector3.ZERO,random)
			z += 1.7
		x += 1.6
	# Groups between them, all but solid at the front, on a grid clear of the mixing tower.
	var facing := Transform3D(Basis(Vector3.UP,PI)*place.basis,place.origin)
	for row in range(14):
		for column in range(-11,12):
			var spot := Vector3(column*CLUMP_SIZE,0,15.0+row*CLUMP_SIZE)
			if absf(spot.x)<6.0 and absf(spot.z-38.0)<5.5: continue
			if packing.randf()<1.25-spot.z*0.011-absf(spot.x)*0.009: stand_clump(facing,Vector3(-spot.x,0,-spot.z))
	# Food along both edges of the audience.
	for side: float in [-1.0,1.0]:
		for k in range(5): kiosk(place,Vector3(side*52.0,0,16.0+k*11.0),random)

# Boxpark, the fan park inside the start of the Hangar Straight: bars in shipping containers round
# three sides of a yard, some with a terrace on the roof, and a screen over the yard's far end.
func boxpark(random: RandomNumberGenerator) -> void:
	var place := ground_frame(BOXPARK_GROUND.get_center(),Vector2.RIGHT)
	claim(place,Vector2(BOXPARK_GROUND.size.y,BOXPARK_GROUND.size.x)*0.5*track.plan_scale)
	track.landmark_spots.append(place.origin)
	for k in range(9):
		for side: float in [-1.0,1.0]:
			container(place,Vector3(side*30.0,0,-26.0+k*6.3),PI*0.5,-side,k%3!=1,random)
		container(place,Vector3(-25.2+k*6.3,0,-33.0),0.0,1.0,k%2==0,random)
	put(place,Vector3(-6,3.0,-28.5),Vector3(0.7,8,0.7),STEEL,true)
	put(place,Vector3(6,3.0,-28.5),Vector3(0.7,8,0.7),STEEL,true)
	lit_panel(place,Vector3(0,10.0,-28.5),Vector2(14,7.5))
	# An entrance arch toward the road.
	for x: float in [-9.0,9.0]: put(place,Vector3(x,3.2,30),Vector3(2.4,8.4,2.4),CONTAINERS[1],true)
	put(place,Vector3(0,8.2,30),Vector3(20.4,2.2,2.5),CONTAINERS[0])
	put(place,Vector3(0,8.2,31.3),Vector3(15,0.8,0.1),Color("#f2efe6"))
	for k in range(6): kiosk(place,Vector3(-17.0+(k%2)*34.0,0,-12.0+floori(k/2.0)*14.0),random)
	for k in range(420):
		var at := Vector3(random.randf_range(-24,24),0,random.randf_range(-24,28))
		if absf(absf(at.x)-17.0)<2.6: continue
		stand_person(Transform3D(place.basis*Basis(Vector3.UP,random.randf_range(0,TAU)),place*at),Vector3.ZERO,random)

	# Groups in the middle of the yard, watching its screen.
	var facing := Transform3D(Basis(Vector3.UP,PI)*place.basis,place.origin)
	for row in range(12):
		for column in range(6):
			if packing.randf()<0.95-row*0.04: stand_clump(facing,Vector3(-10.0+column*CLUMP_SIZE,0,22.0-row*CLUMP_SIZE))

# A 6 m shipping container with a lit hatch on one long side; two high, or with people on its roof.
func container(place: Transform3D, at: Vector3, turn: float, hatch: float, stacked: bool, random: RandomNumberGenerator) -> void:
	var basis := place.basis*Basis(Vector3.UP,turn)
	var spot := Transform3D(basis,track.forest_floor(place*at))
	put(spot,Vector3(0,1.0,0),Vector3(6.06,3.2,2.44),CONTAINERS[random.randi_range(0,CONTAINERS.size()-1)],true)
	var front := 1.0 if (basis.z.dot(place.basis*Vector3(-at.x if absf(at.x)>26.0 else 0.0,0,1.0 if absf(at.x)<=26.0 else 0.0)))>0.0 else -1.0
	put(spot,Vector3(0,1.5,front*1.24),Vector3(4.2,1.3,0.08),Color("#f0c987"))
	put(spot,Vector3(0,2.35,front*1.9),Vector3(4.6,0.12,1.4),CANOPIES[random.randi_range(0,CANOPIES.size()-1)])
	if stacked:
		put(spot,Vector3(0,3.9,0),Vector3(6.06,2.6,2.44),CONTAINERS[random.randi_range(0,CONTAINERS.size()-1)])
		put(spot,Vector3(0,3.9,front*1.24),Vector3(4.6,1.5,0.08),Color("#4c6473"))
	else:
		put(spot,Vector3(0,3.1,front*1.2),Vector3(6.06,0.9,0.06),Color("#c9ced1"))
		for k in range(5): stand_person(Transform3D(spot.basis,spot.origin+Vector3.UP*2.6),Vector3(-2.4+k*1.2,0,random.randf_range(-0.6,0.6)),random,false)

# A big screen on two legs, facing the spectators. Checked against the buildings themselves: the
# boxes mark_taken() draws round curved barriers cover open ground too.
func big_screen(site: Array) -> void:
	var at := Vector2(site[0],site[1])
	var place := ground_frame(at,Vector2(site[2],site[3])-at)
	if not track.clear_of_road(place.origin,track.BARRIER+7.0) or track.in_pits(place.origin,9.0) or not track.spectator_ground(place.origin) or track.in_building(track.flat(place.origin),9.0):
		push_warning("Silverstone: no room for the screen at %s" % at)
		return
	claim(place,Vector2(7.6,1.5))
	for x: float in [-4.5,4.5]: put(place,Vector3(x,2.0,0),Vector3(0.7,8.0,0.7),Color("#4b5259"),true)
	lit_panel(place,Vector3(0,9.4,0),Vector2(14,7.6))
	put(place,Vector3(0,5.0,0.44),Vector3(14,0.7,0.06),track.STAND_BLUE)
	screens += 1

# Food behind the seats and the standing areas: a tent between two kiosks behind every other bay of
# a stand and every STALL_STEP metres of crowd, where there is room.
const STALL_STEP := 75.0
func food_stalls(random: RandomNumberGenerator) -> void:
	for item: Array in track.Map.STAND_BANKS+track.STAND_SITES:
		var sections: Array = item[2]
		for i in range(0,sections.size()-1,2):
			var a: Array = sections[i]
			var b: Array = sections[i+1]
			var front := Vector2(a[0]+b[0],a[1]+b[1])*0.5
			var rear := Vector2(a[2]+b[2],a[3]+b[3])*0.5
			var away := (rear-front).normalized()
			stall(ground_frame(rear+away*11.0,-away),random)
	for area: Array in STANDING:
		var s: float = area[0]+STALL_STEP*0.5
		while s<area[1]:
			var road_frame := frame(track.LINE+s,area[2]*(track.BARRIER+area[3]+9.0))
			var toward: Vector3 = -road_frame.basis.x
			stall(Transform3D(Basis(Vector3.UP.cross(toward),Vector3.UP,toward),track.forest_floor(road_frame.origin)),random)
			s += STALL_STEP

func stall(place: Transform3D, random: RandomNumberGenerator) -> void:
	const HALF := Vector2(10.0,4.0)
	if not track.clear_of_road(place.origin,track.BARRIER+10.0) or track.in_pits(place.origin,14.0): return
	if not track.spectator_ground(place.origin) or not room_for(place.origin,HALF,place.basis): return
	claim(place,HALF)
	build_tent(Transform3D(place.basis,place.origin),CANOPIES[random.randi_range(0,CANOPIES.size()-1)])
	for x: float in [-7.4,7.4]: kiosk(place,Vector3(x,0,0),random)
	for k in range(9): stand_person(place,Vector3(random.randf_range(-9,9),0,random.randf_range(4.2,7.0)),random)
	stalls += 1

# A food kiosk under a coloured canopy, at a point of the frame.
func kiosk(place: Transform3D, at: Vector3, random: RandomNumberGenerator) -> void:
	var spot := Transform3D(place.basis,track.forest_floor(place*at))
	put(spot,Vector3(0,0.9,0),Vector3(3.0,2.6,3.0),Color("#efece3"),true,true)
	put(spot,Vector3(0,2.45,0),Vector3(3.6,0.3,3.6),CANOPIES[random.randi_range(0,CANOPIES.size()-1)],false,true)

# People standing on the steps of a standing terrace (silverstone.gd standing_steps()).
func fill_terrace(sections: Array, random: RandomNumberGenerator) -> void:
	for i in range(sections.size()-1):
		var front: Vector3 = track.standing_point(sections,i,0.0,0,0.0)
		var end: Vector3 = track.standing_point(sections,i,1.0,0,0.0)
		var along := (end-front).slide(Vector3.UP)
		var toward: Vector3 = (front-track.standing_point(sections,i,0.0,track.STANDING_STEPS-1,1.0)).slide(Vector3.UP).normalized()
		var basis := Basis(Vector3.UP.cross(toward),Vector3.UP,toward)
		var count := maxi(1,floori(along.length()/0.9))
		for k in range(track.STANDING_STEPS):
			for n in range(count):
				if random.randf()>0.62: continue
				var spot: Vector3 = track.standing_point(sections,i,(n+random.randf_range(0.2,0.8))/count,k,random.randf_range(0.3,0.7))
				stand_person(Transform3D(basis,spot),Vector3.ZERO,random,false)
		# Two groups deep between them, on the slope through the steps.
		var bays := maxi(1,floori(along.length()/CLUMP_SIZE))
		for n in range(bays):
			var low: Vector3 = track.standing_point(sections,i,(n+0.5)/bays,0,0.0)
			var high: Vector3 = track.standing_point(sections,i,(n+0.5)/bays,track.STANDING_STEPS-1,1.0)
			var run := high-low
			var slope := Basis(basis.x,Vector3.UP,-run*0.5/CLUMP_SIZE)
			for deep: float in [0.25,0.75]: add_clump(Transform3D(slope,low+run*deep))
