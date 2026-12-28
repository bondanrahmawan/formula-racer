extends RefCounted

# Monaco's greenery between the buildings: the surveyed street trees, the parks and lawns beside the
# road with their shrubs and flower beds, the round garden on Casino Square, and flower troughs,
# clipped hedges, oleanders and trees along the pavements. The trees and lawns stand where
# OpenStreetMap has them (monaco_green.gd and monaco_map.gd GREEN); the troughs, hedges, shrubs and
# flowers are placed by hand and by rule, because the map lists none.

const Green := preload("res://src/tracks/monaco_green.gd")
const Map := preload("res://src/tracks/monaco_map.gd")
const Woodland := preload("res://src/tracks/woodland.gd")
const GroundCover := preload("res://src/tracks/ground_cover.gd")

# The round garden on Casino Square, in plan metres, and its radius in metres.
const SQUARE := Vector2(585,-450)
const SQUARE_RADIUS := 13.5
# Metres along the road of a planted piece of pavement, as long as a block of the crowd.
const BLOCK := 6.0
# How far from the road the shrubs and flower beds of the parks are planted, and the park trees:
# the woodland (woodland.gd) plants its own from 29 m.
const SHRUB_REACH := 62.0
const TREE_REACH := 29.0
const PARK_SPACING := 4.2
# Metres at which the small plants are left out of view, beyond the middle of their square.
const REACH := 170.0
const CELL := 110.0
# A crown reaches no nearer to the road's centreline than this.
const CROWN_LANE := 8.9
const STONE := [Color("#d8ccb6"),Color("#cfc3ad"),Color("#e2d8c6")]
const LEAF := Color("#587747")
const FLOWERS := [
	[Color("#d8222e"),Color("#f4efe6"),Color("#e2414a")],
	[Color("#e0508f"),Color("#f2b7cf"),Color("#8a4fae")],
	[Color("#f0b72e"),Color("#e8702a"),Color("#f4e26a")]]

var track
var dressing
var woods
var rng := RandomNumberGenerator.new()
var trunks: Array[Vector2] = []
# Shared by every visit to the circuit, like the woodland's crowns.
static var beds: Array[ArrayMesh] = []
static var hedge: ArrayMesh
static var shrubs: Array[ArrayMesh] = []

func _init(owner, furniture) -> void:
	track = owner
	dressing = furniture
	rng.seed = 1861
	woods = Woodland.new(track,rng,track.tree_material)
	if beds.is_empty():
		for colours: Array in FLOWERS: beds.append(bed_mesh(colours,beds.size()))
		hedge = hedge_mesh()
		for blossom: Color in [Color("#ec7fae"),Color("#c4287c"),Color("#f4efe6")]: shrubs.append(shrub_mesh(blossom,shrubs.size()))

# The lawns, for the picture the ground is painted with (ground_cover.gd).
static func cover() -> Array:
	var areas := []
	for outline: Array in Map.GREEN+Green.LAWNS: areas.append([GroundCover.GRASS,0,outline])
	var disc := []
	for k in range(24):
		var at := SQUARE+Vector2.from_angle(TAU*k/24)*SQUARE_RADIUS
		disc.append_array([at.x,at.y])
	areas.append([GroundCover.GRASS,0,disc])
	return areas

func build() -> void:
	plant_surveyed_trees()
	plant_square()
	plant_parks()
	plant_pavements()
	plant_slopes()

# --- Meshes, one unit high, for the tree shader ------------------------------------------------

# A bank of flowers over low leaves, one unit each way.
static func bed_mesh(colours: Array, number: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 40+number
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(CLIPPED)
	loaf(st,[Vector2(0.5,0.0),Vector2(0.47,0.42),Vector2(0.3,0.62)],4,Color("#4c7038"),random)
	for row in range(4):
		for k in range(11):
			var at := Vector3((row-1.5)*0.225+random.randf_range(-0.06,0.06),0,(k-5.0)*0.089+random.randf_range(-0.03,0.03))
			at.y = 0.5+0.34*(1.0-pow(absf(at.x)*2.0,2.0))+random.randf_range(-0.05,0.09)
			# Flowers of one colour stand together, in bands along the bed.
			var colour: Color = colours[0 if row in [0,3] else (1 if (k/3+row)%2==0 else 2)]
			tuft(st,at,Vector3(0.115,0.15,0.045),colour.darkened(random.randf_range(0.0,0.14)),random.randf()*TAU)
	return st.commit()

# Tells tree.gdshader to leave a mesh's trimmed shape alone.
const CLIPPED := Vector2(0.5,0.0)

# A clipped hedge: flat-topped with rounded shoulders, one unit each way.
static func hedge_mesh() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 71
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(CLIPPED)
	loaf(st,[Vector2(0.47,0.0),Vector2(0.5,0.35),Vector2(0.49,0.72),Vector2(0.44,0.88),Vector2(0.33,0.97),Vector2(0.14,1.0)],4,LEAF.darkened(0.12),random)
	return st.commit()

# A flowering shrub, oleander or bougainvillea: leafy whorls with blossom on their outside.
func shrub_mesh(blossom: Color, number: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 90+number
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var a := i*2.4
		var centre := Vector3(cos(a)*0.2,0.3+i*0.095,sin(a)*0.2)
		var size := Vector3(0.36,0.36,0.34)*(1.0-0.05*i)
		woods.cluster(st,centre,size,Color("#57793f"),6,a)
		for k in range(9):
			var rise := random.randf_range(-0.25,1.1)
			var out := Vector3(0,sin(rise),cos(rise)).rotated(Vector3.UP,random.randf()*TAU)
			tuft(st,centre+out*size*0.9,Vector3(0.075,0.07,0.075),blossom.darkened(random.randf_range(0.0,0.16)),random.randf()*TAU)
	return st.commit()

# A small four-sided bunch of petals, pointed at the top.
static func tuft(st: SurfaceTool, at: Vector3, half: Vector3, colour: Color, turn: float) -> void:
	var rim: Array[Vector3] = []
	for k in range(4): rim.append(at+(Vector3.RIGHT.rotated(Vector3.UP,turn+TAU*k/4)*half))
	for k in range(4):
		var a := rim[k]
		var b := rim[(k+1)%4]
		var out := ((a+b)*0.5-at).normalized()
		st.set_normal((out+Vector3.UP*1.3).normalized())
		st.set_color(colour*(1.0 if k%2==0 else 0.93))
		for point: Vector3 in [b,a,at+Vector3.UP*half.y]: st.add_vertex(point)

# A clipped body along Z whose half section is given as [half width, height] from the foot up, a
# little uneven and shaded smoothly round, closed at the ends and open below.
static func loaf(st: SurfaceTool, half: Array, pieces: int, colour: Color, random: RandomNumberGenerator) -> void:
	var section: Array[Vector2] = []
	for point: Vector2 in half: section.append(Vector2(-point.x,point.y))
	for k in range(half.size()-1,-1,-1): section.append(half[k])
	var rings := []
	var tones := []
	var outward := PackedVector3Array()
	for k in range(section.size()):
		var way := section[mini(k+1,section.size()-1)]-section[maxi(k-1,0)]
		outward.append(Vector3(-way.y,way.x,0).normalized())
	for j in range(pieces+1):
		var tone := PackedColorArray()
		for point in section: tone.append(colour*random.randf_range(0.93,1.06)*lerpf(0.8,1.05,clampf(point.y,0.0,1.0)))
		tones.append(tone)
		var ring := PackedVector3Array()
		# The ends are drawn in a little at the top.
		var end := 1.0 if j==0 or j==pieces else 0.0
		for point in section:
			var loose := random.randf_range(-0.008,0.008) if point.y>0.1 else 0.0
			ring.append(Vector3(point.x*(1.0-0.06*end)+loose,point.y+loose,(float(j)/pieces-0.5)*(1.0-0.03*end*point.y)))
		rings.append(ring)
	for j in range(pieces):
		for k in range(section.size()-1):
			for corner: Vector2i in [Vector2i(j,k),Vector2i(j,k+1),Vector2i(j+1,k),Vector2i(j,k+1),Vector2i(j+1,k+1),Vector2i(j+1,k)]:
				st.set_normal(outward[corner.y])
				st.set_color(tones[corner.x][corner.y])
				st.add_vertex(rings[corner.x][corner.y])
	for ring: PackedVector3Array in [rings[0],rings[pieces]]:
		st.set_normal(Vector3(0,0,signf(ring[0].z)))
		st.set_color(colour*0.95)
		for k in range(1,section.size()-1):
			for point: Vector3 in [ring[0],ring[k],ring[k+1]]: st.add_vertex(point)

# --- Placing -----------------------------------------------------------------------------------

func small(mesh: Mesh, pose: Transform3D, tint := Color.WHITE) -> void:
	track.scenery.add(mesh,pose,track.tree_material,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,tint,0.0,REACH,true,CELL)

func shade(least := 0.9) -> Color:
	var tone := rng.randf_range(least,1.08)
	return Color(tone,tone*rng.randf_range(0.97,1.02),tone*rng.randf_range(0.93,1.0))

func plant_tree(kind: String, floor: Vector3, height: float, width: float) -> void:
	var turn := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(width,height,width))
	woods.add_tree(kind,Transform3D(turn,floor+Vector3.DOWN*0.2),shade(),false)
	trunks.append(Vector2(floor.x,floor.z))

func near_trunk(at: Vector2, reach: float) -> bool:
	for trunk in trunks:
		if trunk.distance_squared_to(at)<reach*reach: return true
	return false

# Whether a plant may stand here: on dry land, off the buildings, the stands, the pits, the tunnel
# and every part of the road, with room metres to spare.
func may_plant(s: float, floor: Vector3, room: float, lane: float) -> bool:
	var at: Vector2 = track.flat(floor)
	return track.tunnel_cover(s)==0.0 and track.on_dry_ground(floor) and track.clear_of_road(floor,lane) \
		and not track.in_pits(floor,room+1.5) and not track.in_building(at,room) and not track.in_stand(at) \
		and not track.Dressing.in_crowd(track.crowd_ground,at)

# The surveyed trees, each moved out where its crown would hang over the rail.
func plant_surveyed_trees() -> void:
	for tree: Array in Green.TREES:
		var at: Vector2 = Vector2(tree[0],tree[1])*track.plan_scale
		var place: Vector2 = track.station_near(at)
		var side := signf(place.y)
		var kind := "conifer"
		var roll := rng.randf()
		match int(tree[2]):
			0: kind = "palm" if roll<0.42 else ("broadleaf" if roll<0.82 else "stone_pine")
			2: kind = "stone_pine" if roll<0.75 else "conifer"
			3: kind = "broadleaf"
		var look: Dictionary = Woodland.SPECIES[kind]
		var height := rng.randf_range(look.low,lerpf(look.low,look.high,0.55))
		if int(tree[2])==1: height = 4.5
		var width: float = height*look.width
		var lane := maxf(absf(place.y),maxf(track.wall_at(place.x,side)+2.0,CROWN_LANE+width*0.55))
		if lane-absf(place.y)>4.5: continue
		var floor: Vector3 = dressing.ground(place.x,side*lane)
		if lane>absf(place.y)+0.01: at = track.flat(floor)
		else: floor = Vector3(at.x,floor.y,at.y)
		if may_plant(place.x,floor,0.8,lane-1.0) and dressing.room_for(floor,Vector2(0.4,0.4),Basis.IDENTITY): plant_tree(kind,floor,height,width)

# Casino Square: palms and flowers round a lawn inside a clipped hedge.
func plant_square() -> void:
	var middle: Vector2 = SQUARE*track.plan_scale
	var radius: float = SQUARE_RADIUS*track.plan_scale
	var spot := func(angle: float, out: float) -> Transform3D:
		var at := middle+Vector2.from_angle(angle)*out
		return Transform3D(Basis(Vector3.UP,-angle),track.forest_floor(Vector3(at.x,0,at.y)))
	for k in range(36):
		# Four ways in.
		if k%9==4: continue
		var angle := TAU*k/36
		small(hedge,spot.call(angle,radius-0.6)*Transform3D(Basis.from_scale(Vector3(0.8,1.0,2.45)),Vector3.DOWN*0.1),shade())
		small(beds[0 if k%2==0 else 1],spot.call(angle,radius-2.3)*Transform3D(Basis.from_scale(Vector3(1.6,0.75,2.1)),Vector3.DOWN*0.08))
	for k in range(8):
		var place: Transform3D = spot.call(TAU*(k+0.5)/8,radius-4.6)
		plant_tree("palm",place.origin,rng.randf_range(7.5,9.5),4.0)
	for k in range(10):
		small(beds[2 if k%2==0 else 0],spot.call(TAU*k/10,3.4)*Transform3D(Basis.from_scale(Vector3(1.8,0.9,2.0)),Vector3.DOWN*0.08))
	for k in range(5): small(shrubs[k%3],spot.call(TAU*k/5,1.4)*Transform3D(Basis.from_scale(Vector3(1.8,1.7,1.8)),Vector3.DOWN*0.1),shade())

# The parks and lawns near the road: shrubs, flower beds and, short of the woodland, trees.
func plant_parks() -> void:
	for flat_points: Array in Map.GREEN+Green.LAWNS+Green.BEDS:
		var outline: PackedVector2Array = track.world_outline(flat_points)
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for point in outline: bounds = bounds.expand(point)
		var flowers: bool = flat_points in Green.BEDS
		var spacing := 1.9 if flowers else PARK_SPACING
		for z in range(ceili(bounds.size.y/spacing)):
			for x in range(ceili(bounds.size.x/spacing)):
				var at := bounds.position+(Vector2(x,z)+Vector2(rng.randf_range(0.15,0.85),rng.randf_range(0.15,0.85)))*spacing
				var roll := 0.6 if flowers else rng.randf()
				if roll>0.74 or not Geometry2D.is_point_in_polygon(at,outline): continue
				var place: Vector2 = track.station_near(at)
				var lane := absf(place.y)
				if lane>SHRUB_REACH or lane<track.wall_at(place.x,signf(place.y))+5.4: continue
				var floor: Vector3 = dressing.ground(place.x,place.y)
				floor = Vector3(at.x,floor.y,at.y)
				if not may_plant(place.x,floor,1.3,14.6) or not dressing.room_for(floor,Vector2(0.9,0.9),Basis.IDENTITY): continue
				if roll<0.11:
					if lane>TREE_REACH or near_trunk(at,5.0): continue
					var kind: String = ["palm","stone_pine","broadleaf","conifer"][rng.randi_range(0,3)]
					var look: Dictionary = Woodland.SPECIES[kind]
					var height := rng.randf_range(look.low,lerpf(look.low,look.high,0.6))
					plant_tree(kind,floor,height,height*look.width)
				elif roll<0.34:
					var height := rng.randf_range(0.9,1.9)
					woods.add_tree("bush",Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(height*1.4,height,height*1.4)),floor+Vector3.DOWN*0.15),shade(),true,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
				elif roll<0.52:
					var height := rng.randf_range(1.3,2.4)
					small(shrubs[rng.randi_range(0,2)],Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(height*1.05,height,height*1.05)),floor+Vector3.DOWN*0.12),shade())
				else:
					# Beds lie on the slope, along the road.
					var way: Basis = dressing.frame(place.x,place.y).basis
					small(beds[rng.randi_range(0,2)],Transform3D(lie(floor,way)*Basis.from_scale(Vector3(rng.randf_range(1.5,2.1),0.7,rng.randf_range(2.2,3.4))),floor+Vector3.DOWN*0.1))

# Scrub on the ground the map leaves blank: thick on the steep slopes, a plant here and there on the
# level.
func plant_slopes() -> void:
	for step in range(int(track.length_m/4.0)):
		for side: float in [-1.0,1.0]:
			for band in range(7):
				var s := step*4.0+rng.randf_range(0.0,4.0)
				var lane := lerpf(track.wall_at(s,side)+5.6,SHRUB_REACH,(band+rng.randf())/7.0)
				var roll := rng.randf()
				var floor: Vector3 = dressing.ground(s,side*lane)
				var way: Basis = dressing.frame(s,side*lane).basis
				var rise := absf(track.forest_floor(floor+way.x*1.5).y-track.forest_floor(floor-way.x*1.5).y)/3.0
				if roll>lerpf(0.05,0.62,smoothstep(0.15,0.45,rise)): continue
				var at: Vector2 = track.flat(floor)
				# A bend brings another part of the road nearer than the one it was measured from.
				if track.ground_cover.kind_at(at)!=GroundCover.OPEN or not may_plant(s,floor,1.6,14.6) or not dressing.room_for(floor,Vector2(1.1,1.1),Basis.IDENTITY): continue
				var kind := rng.randf()
				if kind<0.14 and not near_trunk(at,5.0):
					var tree: String = "stone_pine" if kind<0.08 else "broadleaf"
					var height := rng.randf_range(5.0,8.0)
					plant_tree(tree,floor,height,height*Woodland.SPECIES[tree].width)
				elif kind<0.78:
					var height := rng.randf_range(1.0,2.3)
					woods.add_tree("bush",Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(height*1.5,height,height*1.5)),floor+Vector3.DOWN*0.25),shade(0.8),true,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
				else:
					var height := rng.randf_range(1.4,2.4)
					small(shrubs[rng.randi_range(0,2)],Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(height*1.15,height,height*1.15)),floor+Vector3.DOWN*0.2),shade())

# A frame's basis tilted to lie on the hillside at a point.
func lie(floor: Vector3, way: Basis) -> Basis:
	var ahead: Vector3 = track.forest_floor(floor+way.z*1.5)-track.forest_floor(floor-way.z*1.5)
	var out: Vector3 = track.forest_floor(floor+way.x*1.5)-track.forest_floor(floor-way.x*1.5)
	var up := ahead.cross(out).normalized()
	if up.y<0.5: return way
	return Basis(up.cross(-ahead.normalized()).normalized()*signf(up.cross(-ahead.normalized()).dot(way.x)),up,ahead.normalized()).orthonormalized()

# Planted lengths of pavement between the lengths where the crowd stands: more of them beside the
# parks and on the stretches where the map lists no tree.
func plant_pavements() -> void:
	for side: float in [-1.0,1.0]:
		var s := 0.0
		var left := 2
		var planted := false
		var palms := true
		var style := 0
		while s<track.length_m:
			if left==0:
				planted = not planted
				var park: bool = track.ground_cover.kind_at(track.flat(track.road(s+12.0,side*21.0)))==GroundCover.GRASS
				left = rng.randi_range(3,5) if planted and park else (rng.randi_range(2,4) if planted else rng.randi_range(2,3 if park else 4))
				if planted:
					palms = rng.randf()<0.55
					style = rng.randi_range(0,2)
			if planted: plant_block(s,side,style,palms,left)
			left -= 1
			s += BLOCK

# One block: a stone trough of flowers behind the rail, a hedge or flowering shrubs behind it and a
# tree at the back, by the buildings.
func plant_block(s: float, side: float, style: int, palms: bool, number: int) -> void:
	var near := 0.0
	for k in range(4): near = maxf(near,track.wall_at(s+BLOCK*k/3.0,side)+1.2)
	var middle := s+BLOCK*0.5
	var place: Transform3D = dressing.frame(middle,side*(near+1.6))
	if track.tunnel_cover(s)>0.0 or track.tunnel_cover(s+BLOCK)>0.0 or track.in_pits(place.origin,6.0): return
	if not track.clear_of_road(place.origin,near-0.5) or not dressing.room_for(place.origin,Vector2(1.8,BLOCK*0.5),place.basis): return
	for along: float in [s+0.2,middle,s+BLOCK-0.2]:
		for lane: float in [near+0.3,near+2.2]:
			var at: Vector3 = track.road(along,side*lane)
			if not track.spectator_ground(along,side,at) or track.in_building(track.flat(at),0.5) or track.in_stand(track.flat(at)) or not track.on_dry_ground(at): return
	dressing.claim(place,Vector2(1.7,BLOCK*0.5-0.05))
	# The row follows the street up and down the hill.
	var row := func(lane: float) -> Transform3D:
		var foot: Vector3 = dressing.ground(middle,side*lane)
		var along: Vector3 = (dressing.ground(s+BLOCK,side*lane)-dressing.ground(s,side*lane)).normalized()
		if along.dot(place.basis.z)<0.0: along = -along
		var out: Vector3 = (place.basis.x-along*place.basis.x.dot(along)).normalized()
		return Transform3D(Basis(out,along.cross(out),along),foot)
	var trough: Transform3D = row.call(near+0.35)
	dressing.put(trough,Vector3(0,0.25,0),Vector3(1.0,1.0,5.7),STONE[style],true,true)
	for z: float in [-1.4,1.4]:
		small(beds[(style+(0 if z<0.0 else number%2))%3],trough*Transform3D(Basis.from_scale(Vector3(0.94,0.72,2.75)),Vector3(0,0.68,z)))
	var back: Transform3D = row.call(near+1.75)
	if style==0:
		for z: float in [-1.45,1.45]: small(hedge,back*Transform3D(Basis.from_scale(Vector3(0.95,1.65,2.95)),Vector3(0,-0.1,z)),shade())
	else:
		for z: float in [-2.0,0.0,2.0]:
			var height := rng.randf_range(1.7,2.5)
			var turned := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.9,height,1.9))
			small(shrubs[(style+number)%3],back*Transform3D(turned,Vector3(0,-0.12,z+rng.randf_range(-0.2,0.2))),shade())
	var height := rng.randf_range(7.0,9.0) if palms else rng.randf_range(4.6,6.0)
	var width := height*(0.44 if palms else 0.5)
	var lane := maxf(near+2.3,CROWN_LANE+width*0.55)
	var floor: Vector3 = dressing.ground(middle,side*lane)
	var at: Vector2 = track.flat(floor)
	if lane<near+4.0 and not near_trunk(at,4.5) and not track.in_building(at,1.0) and track.on_dry_ground(floor): plant_tree("palm" if palms else "broadleaf",floor,height,width)
