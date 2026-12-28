extends RefCounted

# Port Hercule and the open sea beside Monaco: the water, the stone quays and their walls, the
# piers, the moored yachts and the Rainier III swimming pool, from the outlines in monaco_map.gd.
const Map := preload("res://src/tracks/monaco_map.gd")
const Stands := preload("res://src/tracks/monaco_stands.gd")
const STONE := Color("#b9aa93")
const WALL := Color("#a39682")
const TIMBER := Color("#977a5b")
const CELL := 24.0
# The water runs on this far past the edge of the ground, over the horizon's fall to the sea.
const SEA_REACH := 210.0
# The pool's basin in plan metres.
const POOL := Rect2(44,-15,19,50)

var track
var rng := RandomNumberGenerator.new()
var paint: StandardMaterial3D
var piers: Array[PackedVector2Array] = []
# Points along each moored yacht, with its beam, so that none overlaps another.
var moored: Array[Vector3] = []
var hull: ArrayMesh

func _init(owner) -> void:
	track = owner
	rng.seed = 1929
	paint = track.material(Color.WHITE)

func build() -> void:
	build_water()
	build_quays()
	build_piers()
	build_pool()
	moor_yachts()

# The water, in squares cut to its edge so that its small waves have vertices to move.
func build_water() -> void:
	var level: float = track.water_level()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	var size := Vector2(track.ground_size.x,track.ground_size.z)
	var ground := Rect2(Vector2(track.ground_centre.x,track.ground_centre.z)-size*0.5,size).grow(SEA_REACH)
	for k in range(track.sea.size()):
		var outline: PackedVector2Array = track.sea[k]
		var box: Rect2 = track.sea_rects[k].intersection(ground)
		for row in range(ceili(box.size.y/CELL)):
			for column in range(ceili(box.size.x/CELL)):
				var corner := box.position+Vector2(column,row)*CELL
				var square := PackedVector2Array([corner,corner+Vector2(CELL,0),corner+Vector2(CELL,CELL),corner+Vector2(0,CELL)])
				for piece in Geometry2D.intersect_polygons(square,outline):
					for index in Geometry2D.triangulate_polygon(piece):
						surface.add_vertex(Vector3(piece[index].x,level,piece[index].y))
	var water := MeshInstance3D.new()
	water.name = "Harbour"
	water.mesh = surface.commit()
	water.material_override = track.water_material(Color("#3f7d94"))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.add_child(water)

func add_mesh(surface: SurfaceTool, label: String) -> void:
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = surface.commit()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add_child(item)

func new_surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(paint)
	return surface

static func top(surface: SurfaceTool, outline: PackedVector2Array, y: float, tint: Color) -> void:
	surface.set_color(tint)
	surface.set_normal(Vector3.UP)
	for index in Geometry2D.triangulate_polygon(outline):
		surface.add_vertex(Vector3(outline[index].x,y,outline[index].y))

func side(surface: SurfaceTool, a: Vector3, b: Vector3, foot: float, tint: Color) -> void:
	surface.set_color(tint)
	var low_a := Vector3(a.x,foot,a.z)
	var low_b := Vector3(b.x,foot,b.z)
	var normal := (b-a).cross(Vector3.UP).normalized()
	for point: Vector3 in [a,b,low_a,b,low_b,low_a]:
		surface.set_normal(normal)
		surface.add_vertex(point)

# Paved quays with a wall down into the water. Where the water comes close to the road, the road's
# own level verge runs to the wall.
func build_quays() -> void:
	var surface := new_surface()
	var level: float = track.quay_level()
	var foot: float = track.water_level()-1.5
	for flat_points: Array in Map.QUAYS: top(surface,track.world_outline(flat_points),level,STONE)
	for edge: Array in track.shore:
		var middle: Vector2 = (edge[0]+edge[1])*0.5
		if not track.clear_of_road(Vector3(middle.x,0,middle.y),track.QUAY_LANE+1.0): continue
		side(surface,Vector3(edge[0].x,level,edge[0].y),Vector3(edge[1].x,level,edge[1].y),foot,WALL)
	for i in range(track.centres.size()-1):
		var near: float = track.sea_limits[i]
		var next: float = track.sea_limits[i+1]
		if is_inf(near) or is_inf(next): continue
		side(surface,track.road(i*track.STEP,-near),track.road((i+1)*track.STEP,-next),foot,WALL)
	add_mesh(surface,"Quays")

func build_piers() -> void:
	var surface := new_surface()
	var y: float = track.water_level()+0.6
	for flat_points: Array in Map.PIERS:
		var outline: PackedVector2Array = track.world_outline(flat_points)
		piers.append(outline)
		top(surface,outline,y,TIMBER)
		for k in range(outline.size()):
			var a := outline[k]
			var b := outline[(k+1)%outline.size()]
			side(surface,Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),y-0.9,TIMBER.darkened(0.3))
	add_mesh(surface,"Piers")

# The open-air pool between the two chicanes, with its white deck.
func build_pool() -> void:
	var scale: float = track.plan_scale
	var middle := POOL.get_center()*scale
	var floor_y: float = track.road(track.LINE+2690.0).y-0.2
	var half := POOL.size*scale*0.5
	var deck := Color("#e6e3da")
	for item: Array in [[Vector3(half.x+1.5,0,0),Vector3(3,1.4,half.y*2+6)],[Vector3(-half.x-1.5,0,0),Vector3(3,1.4,half.y*2+6)],
			[Vector3(0,0,half.y+1.5),Vector3(half.x*2,1.4,3)],[Vector3(0,0,-half.y-1.5),Vector3(half.x*2,1.4,3)]]:
		track.scenery.add_box(item[1],Transform3D(Basis.IDENTITY,Vector3(middle.x,floor_y-0.7,middle.y)+item[0]),paint,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,deck)
	var water := MeshInstance3D.new()
	water.name = "SwimmingPool"
	var plane := PlaneMesh.new()
	plane.size = half*2.0
	plane.subdivide_width = 3
	plane.subdivide_depth = 8
	water.mesh = plane
	water.material_override = track.water_material(Color("#35a9c9"))
	water.position = Vector3(middle.x,floor_y-0.12,middle.y)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.add_child(water)
	track.taken_ground.append(Rect2(middle-half,half*2.0).grow(3.0))

# Large yachts lie stern to the quay beside the road; smaller ones along both sides of each pier.
const STERN := [[2226.0,2352.0],[2425.0,2562.0],[2815.0,2925.0],[1955.0,2130.0]]
func moor_yachts() -> void:
	hull = track.yacht_hull()
	for stretch: Array in STERN:
		var s: float = stretch[0]
		while s<stretch[1]:
			var size := rng.randf_range(1.8,2.8)
			var at: float = track.LINE+s+size*2.0
			var lane := track_to_water(at)
			if lane>0.0:
				var out: Vector2 = track.flat(-track.across(at))
				moor(track.flat(track.road(at,-lane))+out*(size*5.2+2.0),out,size)
			s += size*4.0+(1.6 if rng.randf()<0.75 else 16.0)
	for outline in piers:
		var longest := 0
		for k in range(outline.size()):
			if edge_length(outline,k)>edge_length(outline,longest): longest = k
		if edge_length(outline,longest)<24.0: continue
		for k in range(outline.size()):
			var length := edge_length(outline,k)
			if length<24.0: continue
			var a := outline[k]
			var along := (outline[(k+1)%outline.size()]-a)/length
			var out := along.orthogonal()
			if Geometry2D.is_point_in_polygon(a+along*length*0.5+out*0.5,outline): out = -out
			var t := 3.0
			while t<length-2.0:
				var size := rng.randf_range(0.8,1.55)
				t += size*2.0
				if rng.randf()<0.86: moor(a+along*t+out*(size*5.2+0.8),out,size)
				t += size*2.0+0.9

# A yacht's colours: hull, upperworks, windows, canopy.
const LOOKS := [
	[Color("#f1eee6"),Color("#f4f2ec"),Color("#2f4450"),Color("#e9e4d6")],
	[Color("#1d2c4a"),Color("#f4f2ec"),Color("#1b242c"),Color("#24385e")],
	[Color("#f1eee6"),Color("#e7e2d6"),Color("#181d22"),Color("#2b4a78")],
	[Color("#4a5259"),Color("#dfe1e0"),Color("#14181c"),Color("#c9ccca")],
	[Color("#dccfae"),Color("#f2ecdd"),Color("#4a3a2c"),Color("#b6532f")],
	[Color("#2c5a5c"),Color("#f0eee6"),Color("#22343a"),Color("#e9e4d6")],
	[Color("#7a2428"),Color("#f0ece4"),Color("#23262b"),Color("#8f2d31")]]
const ENSIGNS := [Color("#c8262e"),Color("#f2f0ea"),Color("#1f3f86"),Color("#e3b32c"),Color("#2f7a4a")]

static func edge_length(outline: PackedVector2Array, k: int) -> float:
	return outline[k].distance_to(outline[(k+1)%outline.size()])

# Metres from the centreline to the water on the driver's left, or 0 where it is further than 45.
func track_to_water(s: float) -> float:
	var lane: float = track.QUAY_LANE-0.5
	while lane<45.0:
		if track.in_sea(track.flat(track.road(s,-lane))): return lane
		lane += 0.5
	return 0.0

# Moors one yacht with its middle at a point and its bow pointing along out, where there is room.
func moor(at: Vector2, out: Vector2, size: float) -> void:
	var points: Array[Vector2] = []
	for k in range(-2,3): points.append(at+out*(k*2.6*size))
	for k in range(points.size()):
		var point := points[k]
		# Only the stern, the first point, lies close to the quay or the pier.
		if not track.in_sea(point) or (k>0 and track.shore_distance_near(point)<size*1.9): return
		if Stands.on_pontoon(track,point,size*2.0+1.0): return
		for outline in piers:
			if Geometry2D.is_point_in_polygon(point,outline): return
		for other in moored:
			if point.distance_to(Vector2(other.x,other.y))<(size+other.z)*2.0: return
	for point in points: moored.append(Vector3(point.x,point.y,size))
	var turn := Basis(Vector3.UP,atan2(-out.x,-out.y))
	var place := Transform3D(turn,Vector3(at.x,track.water_level()+0.3*size,at.y))
	# Her colours come from her berth, which leaves the places of the others as they are.
	var pick := RandomNumberGenerator.new()
	pick.seed = hash(Vector2i(at*4.0))
	var look: Array = LOOKS[pick.rand_weighted(PackedFloat32Array([5.0,2.0,2.0,1.4,1.0,1.0,0.8]))]
	var far: bool = track.clear_of_road(Vector3(at.x,0,at.y),150.0)
	track.scenery.add(hull,Transform3D(turn.scaled(Vector3.ONE*size),place.origin),paint,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,look[0])
	var tiers := 1 if size<1.8 else 3
	var stern := 5.2*size
	var y := 0.62*size
	var length := 5.4*size
	var width := 2.9*size
	for tier in range(tiers):
		var high := 1.25*size if tiers==1 else 2.3
		var back := 0.5*size+tier*0.4*size
		part(place,Vector3(0,y+high*0.5,back),Vector3(width,high,length),look[1])
		part(place,Vector3(0,y+high*0.6,back),Vector3(width+0.06,high*0.36,length*0.92),look[2],true)
		y += high
		length *= 0.74
		width *= 0.86
	part(place,Vector3(0,0.66*size,4.0*size),Vector3(2.9*size,0.1,1.9*size),Color("#b29168"),true)
	part(place,Vector3(0,y+size*0.9,0.6*size),Vector3(0.12*size,1.8*size,0.12*size),Color("#d8dbdc"),far)
	# The ensign on its staff at the stern, a canopy over the after deck and, on some, a
	# line of signal flags from the mast to the bow.
	var flag: Color = ENSIGNS[pick.randi_range(0,ENSIGNS.size()-1)]
	part(place,Vector3(0,1.25*size,stern),Vector3(0.06*size,1.2*size,0.06*size),Color("#e4e2da"),true)
	part(place,Vector3(0.34*size,1.62*size,stern),Vector3(0.66*size,0.42*size,0.03*size),flag,true)
	if tiers>1 or pick.randf()<0.45:
		part(place,Vector3(0,1.72*size,3.9*size),Vector3(2.5*size,0.08*size,1.7*size),look[3],true)
	if tiers>1 and pick.randf()<0.45:
		for k in range(6):
			var t := (k+0.5)/6.0
			part(place,Vector3(0,lerpf(y+size*1.7,1.0*size,t),lerpf(0.5,-5.6,t)*size),Vector3(0.04,0.3,0.42)*size,
				ENSIGNS[k%ENSIGNS.size()],true)

func part(place: Transform3D, at: Vector3, size: Vector3, tint: Color, extra := false) -> void:
	track.scenery.add_box(size,place*Transform3D(Basis.IDENTITY,at),paint,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,tint,extra)
