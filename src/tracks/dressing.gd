extends "res://src/tracks/trackside.gd"

# Extra pieces a circuit may add to fill open ground, beyond the furniture every circuit gets
# from trackside.gd: walls with boards, car parks, hospitality tents, low buildings and groves.
# A circuit builds its own, calls mark_taken() so that nothing lands on what already stands, then
# places what suits it.

const Woodland := preload("res://src/tracks/woodland.gd")
const PACKED_SHADER := preload("res://src/tracks/packed_crowd.gdshader")

# A packed crowd: groups of CLUMP_PEOPLE simple people, one piece each, between the detailed people
# of trackside.gd. A detailed person has three times the triangles of a simple one, so past
# DETAIL_REACH metres, 100 beyond the corner of a square, a packed hillside draws groups only.
const CLUMP_PEOPLE := 8
# A group's width and depth in metres.
const CLUMP_SIZE := 4.0
const DETAIL_REACH := 100.0+SceneryBatch.CELL*0.71
const CROWD_REACH := SceneryBatch.SMALL_REACH+SceneryBatch.CELL*0.71
var clump: ArrayMesh
var packed_people: ShaderMaterial
# Apart from the circuit's own numbers, so that a packed crowd moves nothing else.
var packing := RandomNumberGenerator.new()

# Adds a group whose people face +Z of the pose, drawn from begin to end metres away.
func add_clump(pose: Transform3D, begin := 0.0, end := CROWD_REACH) -> void:
	if clump==null:
		clump = clump_mesh()
		packed_people = ShaderMaterial.new()
		packed_people.shader = PACKED_SHADER
	track.scenery.add(clump,pose,packed_people,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Color.WHITE,begin,end,true)

# Eight people in three staggered lines, each a three-sided body and head with a flat front: 14
# triangles a person. packed_crowd.gdshader dresses them by their UV.
static func clump_mesh() -> ArrayMesh:
	const PLACES := [Vector2(-1.35,1.3),Vector2(0.0,1.35),Vector2(1.35,1.3),Vector2(-0.75,0.0),
		Vector2(0.75,0.05),Vector2(-1.4,-1.3),Vector2(0.05,-1.35),Vector2(1.4,-1.3)]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for who in PLACES.size():
		var at := Vector3(PLACES[who].x,0,PLACES[who].y)
		# Foot and top of the part, half its width, its depth, and whether it is the head.
		for piece: Array in [[0.0,1.05,0.22,0.15,false],[1.05,1.30,0.105,0.11,true]]:
			var corners := [Vector3(-piece[2],0,piece[3]),Vector3(piece[2],0,piece[3]),Vector3(0,0,-piece[3])]
			var foot: Vector3 = Vector3.UP*piece[0]
			var top: Vector3 = Vector3.UP*piece[1]
			for side in 3:
				var a: Vector3 = at+corners[side]
				var b: Vector3 = at+corners[(side+1)%3]
				surface.set_normal((b-a).cross(Vector3.UP).normalized())
				for corner: Array in [[a+foot,0.0],[b+top,0.45],[b+foot,0.0],[a+foot,0.0],[a+top,0.45],[b+top,0.45]]:
					surface.set_uv(Vector2(who,(1.0 if side==0 else 2.0) if piece[4] else corner[1]))
					surface.add_vertex(corner[0])
			surface.set_normal(Vector3.UP)
			for k in [0,2,1]:
				surface.set_uv(Vector2(who,2.0 if piece[4] else 0.45))
				surface.add_vertex(at+corners[k]+top)
	surface.index()
	return surface.commit()

# A concrete wall with a catch fence and boards behind the barrier, on one side from one station
# to another.
func wall_run(from: float, to: float, side: float) -> void:
	var runs := []
	var s := from
	var piece := 0
	while s<to:
		var a: Vector3 = track.verge_floor(s,side*(track.wall_at(s,side)+1.4))
		var b: Vector3 = track.verge_floor(s+4.0,side*(track.wall_at(s+4,side)+1.4))
		if track.barrier_allowed(s,side) and not track.recovery_gap(s,side) and track.clear_of_road((a+b)*0.5,track.BARRIER-1.0):
			var along := (b-a).normalized()
			var basis := Basis(Vector3.UP.cross(along).normalized(),Vector3.UP,along)
			var middle := (a+b)*0.5
			track.scenery.add_box(Vector3(0.4,1.8,a.distance_to(b)+0.1),Transform3D(basis,middle+Vector3.UP*0.7),paint,
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON,true,Color("#d9d6cf"))
			var scheme: Array = BOARDS[(piece/6)%BOARDS.size()]
			for face: float in [-0.23,0.23]:
				track.scenery.add_box(Vector3(0.05,0.8,3.8),Transform3D(basis,middle+Vector3.UP*0.95+basis.x*face),track.board_material,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,scheme[0])
			runs.append([a+Vector3.UP*1.6,b+Vector3.UP*1.6,-track.across(s)*side])
		s += 4.0
		piece += 1
	track.build_catch_fence(runs,2.6)

# Walls with boards down every straight, the gaps between bends long enough to hold one, taking
# the two sides in turn. Returns each as [from, to, side].
func wall_straights() -> Array:
	var built := []
	var side := 1.0
	for i in range(track.bends.size()-1):
		var from: float = track.bends[i].y+30.0
		var to: float = track.bends[i+1].x-90.0
		if to-from<180.0: continue
		wall_run(from,to,side)
		built.append([from,to,side])
		side = -side
	return built

# Villages beside the lap, every so often on either side: tents, a low building, tents, then a
# car park. open says whether a point may be used.
func villages(random: RandomNumberGenerator, open: Callable, wall: Color, roof: Color) -> void:
	var s: float = track.LINE+260.0
	var built := 0
	while s<track.length_m-200.0:
		for lane: float in [-52.0,52.0]:
			var place := frame(s,lane)
			if not allowed(s,lane,place,Vector2(13,13)) or not open.call(place.origin): continue
			if absf(track.forest_floor(place*Vector3(12,0,12)).y-place.origin.y)>2.0: continue
			claim(place,Vector2(13,13))
			match built%4:
				0, 2: hospitality(place)
				1: low_building(place,random,wall,roof)
				3: parking(place,random)
			built += 1
		s += 130.0

# Spectators standing behind the barrier from one station to another, with flags among them.
func crowd_line(from: float, to: float, side: float, random: RandomNumberGenerator, open: Callable) -> void:
	var s := from
	var since_flag := 0.0
	# Room is checked once for each CROWD_BLOCK metres: checking every spectator is slow.
	const CROWD_BLOCK := 6.0
	var block_end := from
	var clear := false
	while s<to:
		if s>=block_end:
			block_end = s+CROWD_BLOCK
			var middle: float = side*(track.BARRIER+8.5)
			var place := frame(s+CROWD_BLOCK*0.5,middle)
			clear = allowed(s+CROWD_BLOCK*0.5,middle,place,Vector2(3.8,CROWD_BLOCK*0.5)) and open.call(place.origin)
		var depth: float = track.BARRIER+5.0
		while clear and depth<track.BARRIER+12.0:
			var at := s+random.randf_range(-0.4,0.4)
			var spot := frame(at,side*(depth+random.randf_range(-0.4,0.4)))
			if random.randf()<0.5:
				var look := Basis(Vector3.UP,PI*0.5+random.randf_range(-0.4,0.4))
				track.scenery.add(person,Transform3D(spot.basis*look.scaled(Vector3(1,random.randf_range(0.9,1.08),1)),spot.origin),people,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,SHIRTS[random.randi_range(0,SHIRTS.size()-1)],0.0,-1.0,true)
			depth += 1.6
		since_flag += 1.2
		if since_flag>=14.0:
			since_flag = 0.0
			var pole := frame(s,side*(track.BARRIER+13.0))
			if allowed(s,side*(track.BARRIER+13.0),pole,Vector2(0.3,0.3)) and open.call(pole.origin):
				put(pole,Vector3(0,2.0,0),Vector3(0.08,4.0,0.08),Color("#8a9194"),true,true)
				track.scenery.add_box(Vector3(1.4,0.9,0.03),pole*Transform3D(Basis.IDENTITY,Vector3(0.74,3.5,0)),flags,
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,SHIRTS[random.randi_range(2,SHIRTS.size()-1)],true)
		s += 1.2

# Whether the ground lane metres beside station s rises or falls less than 2 m over depth metres
# outward from there, so a grounded stand's foundation meets it.
func level_enough(s: float, lane: float, depth: float) -> bool:
	var near: Vector3 = track.verge_floor(s,lane)
	var far: Vector3 = track.forest_floor(track.road(s,lane+signf(lane)*depth))
	return absf(far.y-near.y)<2.0

# Spectators standing on a grass slope on one side from one station to another, from just behind
# the barrier to about 25 m back, in clumps, with flags among them. Returns the ground they stand
# on as [the box round it all, the box of each 8 m block], or [] when none found room, for the
# circuit to keep its trees off (in_crowd()). open, when given, says whether a point may be used.
# reach is how far behind the barrier the crowd stands, lines how many lines of people fill each
# ROW metres of depth, and shirts the colours they wear, the flags taking all but the first two.
# start is how far behind the barrier the crowd begins: a circuit whose walls stand nearer the road
# than the barrier may give less, down to its walls. packed adds that many groups of simple people,
# on average, to each cell: 1 is 8 people in 32 square metres.
func hillside_crowd(from: float, to: float, side: float, random: RandomNumberGenerator, open := Callable(),
		reach := 28.0, lines := 2, shirts: Array = SHIRTS, start := 6.0, packed := 0.0) -> Array:
	const BLOCK := 8.0
	# Room is checked once for each cell of a block, ROW metres deep, and the cell's ground taken
	# as a plane through three of its corners: checking each spectator is slow.
	const ROW := 4.0
	var near: float = track.BARRIER+start
	var deep: float = track.BARRIER+reach
	var blocks: Array[Rect2] = []
	var bounds := Rect2()
	var s := from
	while s<to:
		var patch := Rect2()
		var used := false
		var row := near
		while row<deep:
			var middle := side*(row+ROW*0.5)
			var cell := frame(s+BLOCK*0.5,middle)
			var clear: bool = allowed(s+BLOCK*0.5,middle,cell,Vector2(ROW*0.5,BLOCK*0.5)) and (not open.is_valid() or open.call(cell.origin))
			row += ROW
			if not clear: continue
			var corner := ground(s,side*(row-ROW))
			var along := ground(s+BLOCK,side*(row-ROW))-corner
			var outward := ground(s,side*row)-corner
			if packed>0.0: pack_cell(corner,along/BLOCK,outward/ROW,packed)
			for k in range(5*lines):
				if random.randf()>0.6: continue
				var u := ((k%5)*1.6+random.randf_range(0.2,1.4))/BLOCK
				var v := (floori(k/5.0)+random.randf_range(0.15,0.85))/lines
				var spot := Transform3D(cell.basis,corner+along*u+outward*v)
				var look := Basis(Vector3.UP,PI*0.5+random.randf_range(-0.5,0.5))
				track.scenery.add(person,Transform3D(spot.basis*look.scaled(Vector3(1,random.randf_range(0.9,1.1),1)),spot.origin),people,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,shirts[random.randi_range(0,shirts.size()-1)],0.0,DETAIL_REACH if packed>0.0 else -1.0,true)
				var point := Vector2(spot.origin.x,spot.origin.z)
				patch = patch.expand(point) if used else Rect2(point,Vector2.ZERO)
				used = true
				if random.randf()<0.012:
					put(spot,Vector3(0,2.0,0),Vector3(0.08,4.0,0.08),Color("#8a9194"),true,true)
					track.scenery.add_box(Vector3(1.4,0.9,0.03),spot*Transform3D(Basis.IDENTITY,Vector3(0.74,3.5,0)),flags,
						GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,shirts[random.randi_range(2,shirts.size()-1)],true)
		if used:
			patch = patch.grow(1.5)
			bounds = bounds.merge(patch) if not blocks.is_empty() else patch
			blocks.append(patch)
		s += BLOCK
	# The blocks are taken only once the slope is done: each one's margin reaches into the next
	# block, which would otherwise find its ground taken and leave a gap every other block.
	for patch in blocks: mark(patch)
	if blocks.is_empty(): return []
	track.crowd_spots.append(ground((from+to)*0.5,side*(near+12.0))+Vector3.UP*2.0)
	return [bounds,blocks]

# Groups on one 8 by 4 m cell of a slope, given its corner and its slope for each metre along the
# road and away from it. One more group stands in for the detailed people far away.
func pack_cell(corner: Vector3, along: Vector3, outward: Vector3, packed: float) -> void:
	var sideways := along if along.cross(Vector3.UP).dot(-outward)>0.0 else -along
	var basis := Basis(sideways,Vector3.UP,-outward)
	var count := floori(packed)+(1 if packing.randf()<fposmod(packed,1.0) else 0)
	for k in range(count+1):
		var u: float = [2.0,6.0,4.0][k%3]+packing.randf_range(-0.2,0.2)
		var pose := Transform3D(basis,corner+along*u+outward*2.0)
		if k<count: add_clump(pose)
		else: add_clump(pose,DETAIL_REACH)

# Whether a ground point lies on a slope that hillside_crowd() filled, among the slopes it returned.
static func in_crowd(slopes: Array, at: Vector2) -> bool:
	for slope: Array in slopes:
		if not (slope[0] as Rect2).has_point(at): continue
		for patch: Rect2 in slope[1]:
			if patch.has_point(at): return true
	return false

# The open ground inside the lap: car parks, hospitality tents and low buildings in turn, spread
# over whatever is level and well away from the road. open says whether a point may be used.
func fill_infield(seed_value: int, open: Callable, wall := Color("#e4e0d4"), roof := Color("#2f7a5a")) -> void:
	var outline := PackedVector2Array()
	for i in range(0,track.centres.size()-1,4):
		outline.append(Vector2(track.centres[i].x,track.centres[i].z))
	var area := Rect2(outline[0],Vector2.ZERO)
	for point in outline: area = area.expand(point)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var built := 0
	for row in range(int(area.size.y/46.0)+1):
		for column in range(int(area.size.x/46.0)+1):
			var at := area.position+Vector2(column,row)*46.0+Vector2(random.randf_range(-9.0,9.0),random.randf_range(-9.0,9.0))
			if random.randf()<0.3 or not Geometry2D.is_point_in_polygon(at,outline): continue
			var here := Vector3(at.x,0,at.y)
			if not track.clear_of_road(here,track.half_width+34.0) or track.in_pits(here,30.0) or not open.call(here): continue
			var floor_at: Vector3 = track.forest_floor(here)
			if absf(track.forest_floor(here+Vector3(12,0,0)).y-floor_at.y)>1.6 or absf(track.forest_floor(here+Vector3(0,0,12)).y-floor_at.y)>1.6: continue
			var place := Transform3D(Basis(Vector3.UP,random.randi_range(0,3)*PI*0.5+0.3),floor_at)
			if not room_for(place.origin,Vector2(13,13),place.basis): continue
			claim(place,Vector2(13,13))
			match built%3:
				0: parking(place,random)
				1: hospitality(place)
				2: low_building(place,random,wall,roof)
			built += 1

# A car park of up to fifteen cars, about 26 m square.
func parking(place: Transform3D, random: RandomNumberGenerator) -> void:
	for row in range(3):
		for column in range(5):
			if random.randf()<0.2: continue
			var at: Vector3 = place*Vector3(-8.0+row*7.6,0,-9.0+column*4.4)
			var spot := Transform3D(place.basis*Basis(Vector3.UP,PI*0.5),track.forest_floor(Vector3(at.x,0,at.z)))
			put(spot,Vector3(0,0.55,0),Vector3(1.8,0.75,4.3),CAR_COLOURS[random.randi_range(0,CAR_COLOURS.size()-1)],true,true)
			put(spot,Vector3(0,1.15,-0.2),Vector3(1.6,0.5,2.2),Color("#3a4a55"),false,true)

# Three hospitality tents.
func hospitality(place: Transform3D) -> void:
	var offsets := [Vector3(-6,0,-6),Vector3(6,0,-6),Vector3(0,0,6)]
	for k in range(offsets.size()):
		var at: Vector3 = place*offsets[k]
		build_tent(Transform3D(place.basis,track.forest_floor(Vector3(at.x,0,at.z))),[Color("#c8423a"),Color("#f2c230"),Color("#2f5f8a")][k])

# A flat-roofed building with a band of windows down each long side.
func low_building(place: Transform3D, random: RandomNumberGenerator, wall: Color, roof: Color) -> void:
	var size := Vector3(random.randf_range(10.0,15.0),random.randf_range(4.0,6.5),random.randf_range(16.0,22.0))
	# Sunk a little, so that no corner floats over uneven ground.
	put(place,Vector3(0,size.y*0.5-1.0,0),Vector3(size.x,size.y+2.0,size.z),wall,true)
	put(place,Vector3(0,size.y+0.25,0),Vector3(size.x+0.6,0.5,size.z+0.6),Color("#7b858c") if random.randf()<0.5 else roof)
	for face: float in [-1.0,1.0]:
		var x := size.x*0.5
		var span := size.z*0.85
		var mid := size.y*0.55
		var bays := roundi(span/3.0)
		put(place,Vector3(face*(x+0.03),mid,0),Vector3(0.06,1.4,span),Color("#485e6d"))
		for k in bays+1:
			put(place,Vector3(face*(x+0.13),mid,span*(float(k)/bays-0.5)),Vector3(0.25,1.52,0.12),wall)
		put(place,Vector3(face*(x+0.22),mid+0.82,0),Vector3(0.52,0.18,span+0.4),roof)
		put(place,Vector3(face*(x+0.14),mid-0.74,0),Vector3(0.27,0.10,span+0.15),wall.lightened(0.12))
	put(place,Vector3(0,size.y+0.92,size.z*0.26),Vector3(2.7,0.85,3.1),Color("#858f93"))
	put(place,Vector3(0,size.y+1.38,size.z*0.26),Vector3(2.85,0.12,3.22),Color("#bcc1be"))

# A grove of palms with low bushes between them, radius metres about a point.
var woodland: Woodland
func palm_grove(centre: Vector3, radius: float, count: int, random: RandomNumberGenerator) -> void:
	if woodland==null: woodland = Woodland.new(track,random,track.tree_material)
	for i in range(count):
		var at := centre+Vector3(random.randf_range(-radius,radius),0,random.randf_range(-radius,radius))
		if not track.clear_of_road(at,track.BARRIER+4.0) or track.in_pits(at,8.0) or not room_for(at,Vector2(1.5,1.5),Basis.IDENTITY): continue
		var kind := "palm" if i%3<2 else "bush"
		var height := random.randf_range(7.0,11.0) if kind=="palm" else random.randf_range(1.0,2.0)
		var width: float = height*Woodland.SPECIES[kind].width
		woodland.add_tree(kind,Transform3D(Basis(Vector3.UP,random.randf_range(0,TAU)).scaled(Vector3(width,height,width)),
			track.forest_floor(at)+Vector3.DOWN*0.25),Color.WHITE,kind=="bush")

# Tall covered stands, ten rows deep, on the outside of every bend and about every 120 m down the
# straights, wherever there is room and level ground and open says the point may be used. They
# stand up against the sky where low pieces leave the view open. colours are taken in turn; side,
# when given, says which side a bend's stands go on, by the bend's index.
func tall_stands(open: Callable, colours: Array, side_of := Callable()) -> void:
	var k := 0
	for i in range(track.bends.size()):
		var bend: Vector2 = track.bends[i]
		var side: float = side_of.call(i) if side_of.is_valid() else track.outside_of(bend)
		var s := bend.x-90.0
		while s<bend.y+30.0:
			if tall_stand(s,side,open,colours[k%colours.size()]): k += 1
			s += 30.0
	for i in range(track.bends.size()):
		var to: float = track.bends[i+1].x-100.0 if i+1<track.bends.size() else track.length_m-300.0
		var s: float = track.bends[i].y+60.0
		while s<to:
			for side: float in [-1.0,1.0]:
				if tall_stand(s,side,open,colours[k%colours.size()]):
					k += 1
					break
			s += 120.0

func tall_stand(s: float, side: float, open: Callable, colour: Color) -> bool:
	var place := frame(s,side*38.0)
	if not open.call(place.origin) or not allowed(s,side*38.0,place,Vector2(8.0,14.0)) or not level_enough(s,side*30.0,15.0): return false
	track.grandstand(s,side*30.0,27,10,colour,true,true)
	claim(place,Vector2(8.0,14.0))
	return true

# Heights in metres of the trees tree_belts() plants, by species.
const BELT_HEIGHTS := {"conifer":Vector2(7.0,13.0),"bush":Vector2(1.6,2.8),"broadleaf":Vector2(9.0,16.0),"palm":Vector2(7.0,11.0),
	"stone_pine":Vector2(6.0,11.0),"poplar":Vector2(14.0,22.0)}
# Belts of trees along both sides of the lap, one in each band of lanes [near, far], broken into
# clumps by a slow wave, so the skyline beside the road is never bare for long. Each tree stands
# on the ground itself, at least margin metres from any road, where open allows and there is room.
# mix weighs the species, the first one first.
func tree_belts(seed_value: int, bands: Array, mix: Dictionary, open: Callable, margin: float, step := 7.0) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var woods := Woodland.new(track,random,track.tree_material)
	var weights := 0.0
	for name: String in mix: weights += mix[name]
	var s := 0.0
	while s<track.length_m:
		for side: float in [-1.0,1.0]:
			for band: Vector2 in bands:
				if sin(s/37.0+band.x*0.11+side*1.7)+0.6*sin(s/13.0+side)<-0.2: continue
				var at: Vector3 = track.road(s+random.randf_range(-3.0,3.0),side*random.randf_range(band.x,band.y))
				at = track.forest_floor(at)
				if not track.clear_of_road(at,margin) or track.in_pits(at,20.0) or not open.call(at): continue
				if not room_for(at,Vector2(2.0,2.0),Basis.IDENTITY): continue
				var roll := random.randf()*weights
				var kind: String = mix.keys().back()
				for name: String in mix:
					roll -= mix[name]
					if roll<0.0:
						kind = name
						break
				var tall: Vector2 = BELT_HEIGHTS[kind]
				var height := random.randf_range(tall.x,tall.y)
				var width: float = height*Woodland.SPECIES[kind].width
				woods.add_tree(kind,Transform3D(Basis(Vector3.UP,random.randf_range(0,TAU)).scaled(Vector3(width,height,width)),
					at+Vector3.DOWN*0.25),Color.WHITE,kind=="bush")
				claim(Transform3D(Basis.IDENTITY,at),Vector2(2.0,2.0))
		s += step

# Campsites and car parks mapped round a circuit (a <name>_camps.gd of OpenStreetMap outlines in
# plan units): rows of ridge tents, caravans and camper vans across each campsite, and rows of
# parked cars, back to back between aisles, across each car park, set out along the outline's
# longest side. Only ground on the hillside grid is filled: clear of the road, the pits and mapped
# buildings, free of what already stands, and level enough for the piece. The outlines, in game
# metres, go to track.camp_outlines for the woods to keep out of. The outlines nearest the road
# are filled first, up to MOST_PITCHES and MOST_CARS. Everything here is left out with Low graphics.
const MOST_PITCHES := 900
const MOST_CARS := 2400
const PITCH := Vector2(9.0,8.5)
const CAR_GAP := 2.7
# Across a car park: two rows of cars back to back, CAR_ROWS apart, then an aisle, every CAR_BAND.
const CAR_ROWS := 5.2
const CAR_BAND := 17.0
const CAMP_CANVAS := [Color("#d9772c"),Color("#3d6ea8"),Color("#5f8a3a"),Color("#c9b43c"),Color("#b8433b"),Color("#e2ddcf"),
	Color("#6b5a8e"),Color("#2f7f86")]
const CAMP_FLAGS := [[Color("#c8312f"),Color("#f2f0e8"),Color("#c8312f")],[Color("#c8312f"),Color("#f2f0e8"),Color("#2d4f9b")],
	[Color("#3f7d45"),Color("#f2f0e8"),Color("#c8312f")],[Color("#1d1d1d"),Color("#f2c230"),Color("#c8312f")],[Color("#f2c230"),Color("#f2c230"),Color("#f2c230")]]

func camps_and_parks(data: Script, random: RandomNumberGenerator) -> Vector2i:
	var scale: float = track.plan_scale
	var lots := []
	for kind in range(2):
		for flat_points: Array in (data.CAMPS if kind==0 else data.CAR_PARKS):
			var outline := PackedVector2Array()
			for i in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[i],flat_points[i+1])*scale)
			var middle := Vector2.ZERO
			for p in outline: middle += p
			middle /= outline.size()
			var distance := INF
			for i in range(0,track.centres.size()-1,10):
				distance = minf(distance,middle.distance_to(Vector2(track.centres[i].x,track.centres[i].z)))
			lots.append([kind,distance,outline])
	lots.sort_custom(func(a: Array,b: Array) -> bool: return a[1]<b[1])
	var made := Vector2i.ZERO
	for lot: Array in lots:
		var outline: PackedVector2Array = lot[2]
		var count := lay_camp(outline,random,MOST_PITCHES-made.x) if lot[0]==0 else lay_car_park(outline,random,MOST_CARS-made.y)
		if count>0: track.camp_outlines.append(outline)
		if lot[0]==0: made.x += count
		else: made.y += count
	return made

# The outline's longest side as a unit direction on the ground.
static func longest_side(outline: PackedVector2Array) -> Vector2:
	var best := Vector2.RIGHT
	var length := 0.0
	for i in range(outline.size()):
		var edge := outline[(i+1)%outline.size()]-outline[i]
		if edge.length()>length:
			length = edge.length()
			best = edge/length
	return best

# Whether a piece half (along, across) in size at a point lies inside the outline, on the
# hillside grid, clear of the road, the pits and buildings, and level to within rise metres.
func lot_allows(outline: PackedVector2Array, at: Vector2, along: Vector2, half: Vector2, rise: float) -> bool:
	var grid_end: Vector2 = track.hill_origin+Vector2(track.hill_columns-1,track.hill_rows-1)*track.grid_spacing
	if not Rect2(track.hill_origin,grid_end-track.hill_origin).grow(-20.0).has_point(at): return false
	var side := Vector2(-along.y,along.x)
	for corner: Vector2 in [along*half.x+side*half.y,along*half.x-side*half.y,-along*half.x+side*half.y,-along*half.x-side*half.y]:
		if not Geometry2D.is_point_in_polygon(at+corner,outline): return false
	if not track.clear_of_road(Vector3(at.x,0,at.y),28.0) or near_pits(at): return false
	if track.has_method("in_building") and track.in_building(at,3.0): return false
	var low := INF
	var high := -INF
	for corner: Vector2 in [along*half.x+side*half.y,-along*half.x-side*half.y,along*half.x-side*half.y,-along*half.x+side*half.y]:
		var y: float = track.forest_floor(Vector3(at.x+corner.x,0,at.y+corner.y)).y
		low = minf(low,y)
		high = maxf(high,y)
	return high-low<=rise

# Whether a point lies within 40 m of the pit lane, answered once for each square PIT_SQUARE
# metres across: track.in_pits() walks the whole lane for a point beside it.
const PIT_SQUARE := 10.0
var pit_squares := {}
func near_pits(at: Vector2) -> bool:
	var key := Vector2i((at/PIT_SQUARE).floor())
	if not pit_squares.has(key):
		var middle := (Vector2(key)+Vector2(0.5,0.5))*PIT_SQUARE
		pit_squares[key] = track.in_pits(Vector3(middle.x,0,middle.y),40.0+PIT_SQUARE*0.71)
	return pit_squares[key]

# Rows of cars across a car park; returns how many stand.
func lay_car_park(outline: PackedVector2Array, random: RandomNumberGenerator, most: int) -> int:
	var along := longest_side(outline)
	var side := Vector2(-along.y,along.x)
	var box := lot_box(outline,along)
	var count := 0
	var v := box.position.y+3.0
	while v<box.end.y-2.0 and count<most:
		for row: float in [0.0,CAR_ROWS]:
			var u := box.position.x+1.5
			while u<box.end.x-1.0 and count<most:
				var at := along*u+side*(v+row)
				u += CAR_GAP
				if random.randf()<0.18 or not lot_allows(outline,at,along,Vector2(1.0,2.3),0.9): continue
				var foot: Vector3 = track.forest_floor(Vector3(at.x,0,at.y))
				var facing := Vector3(along.x,0,along.y)
				if row>0.0: facing = -facing
				var place := Transform3D(Basis(facing,Vector3.UP,facing.cross(Vector3.UP)),foot)
				if not room_for(foot,Vector2(1.0,2.3),place.basis): continue
				claim(place,Vector2(1.0,2.3))
				put(place,Vector3(0,0.55,0),Vector3(1.8,0.75,4.3),CAR_COLOURS[random.randi_range(0,CAR_COLOURS.size()-1)],true,true)
				put(place,Vector3(0,1.15,-0.2),Vector3(1.6,0.5,2.2),Color("#3a4a55"),false,true)
				count += 1
		v += CAR_BAND
	return count

# Pitches across a campsite, with a grass track every fifth row; returns how many are used.
func lay_camp(outline: PackedVector2Array, random: RandomNumberGenerator, most: int) -> int:
	var along := longest_side(outline)
	var side := Vector2(-along.y,along.x)
	var box := lot_box(outline,along)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flat_shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var count := 0
	var row := 0
	var v := box.position.y+PITCH.y*0.5
	while v<box.end.y and count<most:
		row += 1
		if row%5==0:
			v += PITCH.y
			continue
		var u := box.position.x+PITCH.x*0.5
		while u<box.end.x and count<most:
			var at := along*(u+random.randf_range(-1.2,1.2))+side*(v+random.randf_range(-1.0,1.0))
			u += PITCH.x*random.randf_range(0.9,1.1)
			var roll := random.randf()
			if roll>0.93 or not lot_allows(outline,at,along,Vector2(3.5,3.5),1.2): continue
			var foot: Vector3 = track.forest_floor(Vector3(at.x,0,at.y))
			var turn := Basis(Vector3.UP,atan2(-along.x,-along.y)+random.randf_range(-0.25,0.25)+(PI*0.5 if random.randf()<0.3 else 0.0))
			if not room_for(foot,Vector2(3.5,3.5),turn): continue
			claim(Transform3D(turn,foot),Vector2(3.5,3.5))
			var canvas: Color = CAMP_CANVAS[random.randi_range(0,CAMP_CANVAS.size()-1)]
			if roll<0.52:
				# A ridge tent: a square-section box turned on its edge, half sunk in the grass.
				var size := random.randf_range(1.5,2.1)
				track.scenery.add_box(Vector3(size,size,random.randf_range(2.4,3.4)),Transform3D(turn*Basis(Vector3.BACK,PI*0.25),foot+Vector3.UP*0.12),
					paint,shade,false,canvas,true,cell)
			elif roll<0.75:
				# A caravan with a coloured band, and the car that pulled it.
				put(Transform3D(turn,foot),Vector3(0,1.45,0),Vector3(2.4,2.4,6.2),Color("#f1ede2") if random.randf()<0.7 else Color("#e3dccb"),true,true)
				put(Transform3D(turn,foot),Vector3(0,1.2,0),Vector3(2.45,0.3,6.25),canvas,false,true)
				put(Transform3D(turn,foot),Vector3(2.6,0.7,-0.8),Vector3(1.8,1.4,4.3),CAR_COLOURS[random.randi_range(0,CAR_COLOURS.size()-1)],true,true)
			else:
				# A camper van with a band of windows and an awning out to one side.
				put(Transform3D(turn,foot),Vector3(0,1.45,0),Vector3(2.3,2.6,6.4),Color("#ece9e0"),true,true)
				put(Transform3D(turn,foot),Vector3(0,2.0,0.6),Vector3(2.35,0.6,4.0),Color("#3a4650"),false,true)
				track.scenery.add_box(Vector3(2.8,0.08,3.6),Transform3D(turn*Basis(Vector3.BACK,0.12),foot+Vector3.UP*2.4+turn*Vector3(2.5,0,0.4)),
					paint,shade,false,canvas,true,cell)
			if random.randf()<0.08:
				# A flag on a pole over the pitch.
				var pole := foot+turn*Vector3(-1.8,0,1.5)
				track.scenery.add_box(Vector3(0.08,6.5,0.08),Transform3D(Basis.IDENTITY,pole+Vector3.UP*3.25),paint,flat_shade,false,Color("#cfd3d4"),true,cell)
				var flag: Array = CAMP_FLAGS[random.randi_range(0,CAMP_FLAGS.size()-1)]
				for band in range(3):
					track.scenery.add_box(Vector3(0.04,0.36,1.6),Transform3D(turn,pole+Vector3.UP*(6.05-band*0.36)+turn*Vector3(0,0,-0.85)),
						paint,flat_shade,false,flag[band],true,cell)
			count += 1
		v += PITCH.y
	return count

# The outline's extent along its longest side (x) and across it (y).
static func lot_box(outline: PackedVector2Array, along: Vector2) -> Rect2:
	var side := Vector2(-along.y,along.x)
	var low := Vector2(INF,INF)
	var high := Vector2(-INF,-INF)
	for p in outline:
		var q := Vector2(p.dot(along),p.dot(side))
		low = low.min(q)
		high = high.max(q)
	return Rect2(low,high-low)
