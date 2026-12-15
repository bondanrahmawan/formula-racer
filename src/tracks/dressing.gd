extends "res://src/tracks/trackside.gd"

# Extra pieces a circuit may add to fill open ground, beyond the furniture every circuit gets
# from trackside.gd: walls with boards, car parks, hospitality tents, low buildings and groves.
# A circuit builds its own, calls mark_taken() so that nothing lands on what already stands, then
# places what suits it.

const Woodland := preload("res://src/tracks/woodland.gd")

# A concrete wall with a catch fence and boards behind the barrier, on one side from one station
# to another.
func wall_run(from: float, to: float, side: float) -> void:
	var lane: float = side*(track.BARRIER+1.4)
	var runs := []
	var s := from
	var piece := 0
	while s<to:
		var a: Vector3 = track.verge_floor(s,lane)
		var b: Vector3 = track.verge_floor(s+4.0,lane)
		if track.barrier_allowed(s,side) and track.clear_of_road((a+b)*0.5,track.BARRIER-1.0):
			var along := (b-a).normalized()
			var basis := Basis(Vector3.UP.cross(along).normalized(),Vector3.UP,along)
			var middle := (a+b)*0.5
			track.scenery.add_box(Vector3(0.4,1.8,a.distance_to(b)+0.1),Transform3D(basis,middle+Vector3.UP*0.7),paint,
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON,true,Color("#d9d6cf"))
			var scheme: Array = BOARDS[(piece/6)%BOARDS.size()]
			for face: float in [-0.23,0.23]:
				track.scenery.add_box(Vector3(0.05,0.8,3.8),Transform3D(basis,middle+Vector3.UP*0.95+basis.x*face),paint,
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
# than the barrier may give less, down to its walls.
func hillside_crowd(from: float, to: float, side: float, random: RandomNumberGenerator, open := Callable(),
		reach := 28.0, lines := 2, shirts: Array = SHIRTS, start := 6.0) -> Array:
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
			for k in range(5*lines):
				if random.randf()>0.6: continue
				var u := ((k%5)*1.6+random.randf_range(0.2,1.4))/BLOCK
				var v := (floori(k/5.0)+random.randf_range(0.15,0.85))/lines
				var spot := Transform3D(cell.basis,corner+along*u+outward*v)
				var look := Basis(Vector3.UP,PI*0.5+random.randf_range(-0.5,0.5))
				track.scenery.add(person,Transform3D(spot.basis*look.scaled(Vector3(1,random.randf_range(0.9,1.1),1)),spot.origin),people,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,shirts[random.randi_range(0,shirts.size()-1)],0.0,-1.0,true)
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
		put(place,Vector3(face*(size.x*0.5+0.03),size.y*0.55,0),Vector3(0.06,1.2,size.z*0.85),Color("#4f636c"))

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
		track.scenery.add(woodland.models[kind],Transform3D(Basis(Vector3.UP,random.randf_range(0,TAU)).scaled(Vector3(width,height,width)),
			track.forest_floor(at)+Vector3.DOWN*0.25),track.tree_material,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,Color.WHITE,0.0,500.0,kind=="bush")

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
				track.scenery.add(woods.models[kind],Transform3D(Basis(Vector3.UP,random.randf_range(0,TAU)).scaled(Vector3(width,height,width)),
					at+Vector3.DOWN*0.25),track.tree_material,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,Color.WHITE,0.0,0.0,kind=="bush")
				claim(Transform3D(Basis.IDENTITY,at),Vector2(2.0,2.0))
		s += step
