extends RefCounted

# Monaco's trackside hotels and the Casino: the twin towers and domes on the mapped outlines, the
# balconies along the streets, and the terraces hired out for the race with their spectators.
const Stands := preload("res://src/tracks/monaco_stands.gd")
const STONE := Color("#eae2d6")
const COPPER := Color("#547b71")
const GOLD := Color("#c9a24a")
# Places in plan metres inside the buildings whose roofs and balconies are hired out, and how
# many metres from the road their guests still line the edge.
const TERRACES := [[Vector2(-5,-170),48.0],[Vector2(14,-210),48.0],[Vector2(-34,-27),60.0],[Vector2(-25,60),60.0],
	[Vector2(540,-395),60.0],[Vector2(610,-490),70.0],[Vector2(768,-470),75.0]]
# The storeys above the street with a balcony, less one.
const BALCONIES := 8
const STOREY := 3.6
# Casino Square, which the Casino, the Hotel de Paris and the Cafe de Paris face.
const SQUARE := Vector2(574,-452)

var track
var crowd
var rng := RandomNumberGenerator.new()
var paint: StandardMaterial3D

func _init(owner, dressing) -> void:
	track = owner
	crowd = dressing
	rng.seed = 1879
	paint = track.material(Color.WHITE)

func build() -> void:
	var hired := {}
	for k: int in track.building_tops:
		var outline: PackedVector2Array = track.building_outlines[k]
		for terrace: Array in TERRACES:
			# A building cut by the road's band keeps several pieces, all of them hired.
			if near_outline(outline,terrace[0]*track.plan_scale)<12.0: hired[k] = terrace[1]
	for k: int in track.building_tops:
		build_balconies(k,hired.has(k))
		if hired.has(k): build_terrace(k,hired[k])
	build_casino()
	build_hotel_de_paris()
	build_cafe_de_paris()

static func near_outline(outline: PackedVector2Array, at: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(at,outline): return 0.0
	var best := INF
	for k in range(outline.size()):
		best = minf(best,at.distance_to(Geometry2D.get_closest_point_to_segment(at,outline[k],outline[(k+1)%outline.size()])))
	return best

# The edges of a building that face the road within reach metres of its centreline, each as a
# frame at its middle, +X inward and +Z along it, with its length.
func facing_edges(outline: PackedVector2Array, reach: float) -> Array:
	var found := []
	for k in range(outline.size()):
		var a := outline[k]
		var b := outline[(k+1)%outline.size()]
		var whole := a.distance_to(b)
		if whole<4.0: continue
		var out := Vector2(b.y-a.y,a.x-b.x)/whole
		var pieces := maxi(1,ceili(whole/14.0))
		for piece in range(pieces):
			var middle := a.lerp(b,(piece+0.5)/pieces)
			if track.clear_of_road(Vector3(middle.x,0,middle.y),reach): continue
			var road: Vector2 = track.nearest_road(middle)
			if (road-middle).normalized().dot(out)<0.35: continue
			# Nothing else may stand between this wall and the road.
			if track.in_building(middle+out*3.0,0.0): continue
			var inward := Vector3(-out.x,0,-out.y)
			found.append([Transform3D(Basis(inward,Vector3.UP,inward.cross(Vector3.UP)),Vector3(middle.x,0,middle.y)),whole/pieces])
	return found

func add(place: Transform3D, at: Vector3, size: Vector3, tint: Color, shadows := false, extra := false) -> void:
	track.scenery.add_box(size,place*Transform3D(Basis.IDENTITY,at),paint,
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,tint,extra)

func build_balconies(k: int, hired: bool) -> void:
	var span: Vector2 = track.building_tops[k]
	var floors := floori((span.y-span.x-1.5)/STOREY)
	if floors<2: return
	for edge: Array in facing_edges(track.building_outlines[k],34.0):
		var place: Transform3D = edge[0]
		var length: float = edge[1]-0.8
		# On a slope the lowest storeys lie below the street on the uphill side.
		var lowest := maxi(1,ceili((track.forest_floor(place*Vector3(-1.2,0,0)).y+2.4-span.x)/STOREY))
		for storey in range(lowest,mini(floors,lowest+BALCONIES-1)):
			var y := span.x+storey*STOREY
			var height := storey-lowest
			add(place,Vector3(-0.6,y,0),Vector3(1.2,0.24,length),STONE,false,height>4)
			add(place,Vector3(-1.16,y+0.5,0),Vector3(0.07,0.8,length),Color("#c9c4b8"),false,height>2)
			if height>4 and not hired: continue
			var at := -length*0.5+0.5
			while at<length*0.5:
				if rng.randf()<(0.6 if hired else 0.14):
					Stands.add_person(track,crowd,place*Transform3D(Basis.IDENTITY,Vector3(-0.65,y+0.1,at)),rng,height>1)
				at += 0.8

# Guests three deep along a hired roof, behind its parapet, with parasols at their backs.
func build_terrace(k: int, reach: float) -> void:
	var span: Vector2 = track.building_tops[k]
	for edge: Array in facing_edges(track.building_outlines[k],reach):
		var place: Transform3D = edge[0]
		var length: float = edge[1]
		add(place,Vector3(0.12,span.y+0.5,0),Vector3(0.14,1.0,length),STONE)
		var at := -length*0.5+0.4
		while at<length*0.5:
			for row in range(3):
				if rng.randf()<0.62:
					Stands.add_person(track,crowd,place*Transform3D(Basis.IDENTITY,Vector3(0.7+row*0.9,span.y,at+rng.randf_range(-0.2,0.2))),rng,row>0)
			at += 0.75
		for post in range(floori(length/5.0)):
			var z := -length*0.5+2.5+post*5.0
			add(place,Vector3(4.6,span.y+1.2,z),Vector3(0.09,2.4,0.09),Color("#d8d8d2"),false,true)
			add(place,Vector3(4.6,span.y+2.45,z),Vector3(3.2,0.14,3.2),Color("#f1ece0") if post%2==0 else Stands.RED)

# The index of the mapped building nearest a plan point.
func building_at(plan: Vector2) -> int:
	var best := -1
	var least := 25.0
	for k: int in track.building_tops:
		var d := near_outline(track.building_outlines[k],plan*track.plan_scale)
		if d<least:
			least = d
			best = k
	return best

# A wall of a building as a frame on its roof's edge, +X inward, from two plan points on it.
func wall_frame(k: int, a: Vector2, b: Vector2) -> Transform3D:
	a *= track.plan_scale
	b *= track.plan_scale
	var out := (b-a).normalized().orthogonal()
	if out.dot(SQUARE*track.plan_scale-a)<0.0: out = -out
	var inward := Vector3(-out.x,0,-out.y)
	var middle := (a+b)*0.5
	return Transform3D(Basis(inward,Vector3.UP,inward.cross(Vector3.UP)),Vector3(middle.x,track.building_tops[k].y,middle.y))

func dome(place: Transform3D, at: Vector3, radius: float, height: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = height
	sphere.radial_segments = 12
	sphere.rings = 5
	sphere.material = track.material(COPPER)
	var cap := MeshInstance3D.new()
	cap.mesh = sphere
	cap.transform = place*Transform3D(Basis.IDENTITY,at)
	track.add_child(cap)
	add(place,at+Vector3.UP*(height*0.5+0.9),Vector3(0.22,2.2,0.22),GOLD)

# The front on Casino Square: twin towers under copper domes, a clock between them and the glass
# canopy over the steps.
func build_casino() -> void:
	var k := building_at(Vector2(603,-425))
	if k<0: return
	var place := wall_frame(k,Vector2(602,-433),Vector2(588,-419))
	for z: float in [-9.0,9.0]:
		add(place,Vector3(3.2,4.0,z),Vector3(5.6,9.0,5.6),Color("#ecd9ae"),true)
		add(place,Vector3(3.2,5.2,z),Vector3(5.8,3.0,2.2),Color("#5b5140"))
		add(place,Vector3(3.2,5.2,z),Vector3(2.2,3.0,5.8),Color("#5b5140"))
		add(place,Vector3(3.2,8.7,z),Vector3(6.4,0.6,6.4),STONE)
		dome(place,Vector3(3.2,9.0,z),3.0,5.6)
	add(place,Vector3(1.2,1.9,0),Vector3(2.0,4.0,9.0),Color("#f0e0b8"))
	add(place,Vector3(0.1,2.1,0),Vector3(0.2,2.4,2.4),Color("#f7f3e6"))
	add(place,Vector3(1.2,4.2,0),Vector3(2.6,0.5,10.0),GOLD)
	var top: float = track.building_tops[k].y-track.forest_floor(place*Vector3(-2.4,0,0)).y
	add(place,Vector3(-2.4,5.2-top,0),Vector3(5.0,0.3,12.0),Color("#8fa9a4"))
	for z: float in [-5.5,5.5]: add(place,Vector3(-4.6,2.4-top,z),Vector3(0.3,5.4,0.3),Color("#6b6250"))
	# The long roof of the gaming rooms and the opera behind.
	var ridge: Vector2 = Vector2(640,-440)*track.plan_scale
	add(Transform3D(place.basis,Vector3(ridge.x,track.building_tops[k].y,ridge.y)),Vector3(0,1.6,0),Vector3(30,3.4,34),COPPER)

func build_hotel_de_paris() -> void:
	var k := building_at(Vector2(540,-395))
	if k<0: return
	# The frame lies 6.1 m outside the mapped wall.
	var place := wall_frame(k,Vector2(566,-405),Vector2(547,-433))
	for z: float in [-13.0,0.0,13.0]:
		add(place,Vector3(10.6,1.2,z),Vector3(6.2,2.6,6.2),Color("#e6d1a9"))
		dome(place,Vector3(10.6,2.75,z),3.45,4.8)

# Red awnings over the terrace on the square, and its guests.
func build_cafe_de_paris() -> void:
	var k := building_at(Vector2(610,-490))
	if k<0: return
	var place := wall_frame(k,Vector2(584,-484),Vector2(615,-454))
	for bay in range(-4,5):
		var spot: Vector3 = place*Vector3(-2.4,0,bay*4.4)
		place.origin.y = track.forest_floor(spot).y
		var awning := place*Transform3D(Basis(Vector3.BACK,0.16),Vector3(-2.4,3.7,bay*4.4))
		track.scenery.add_box(Vector3(5.0,0.16,4.2),awning,paint,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Stands.RED)
		for seat in range(5):
			Stands.add_person(track,crowd,place*Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-4.6,-1.0),0.3,bay*4.4+rng.randf_range(-1.9,1.9))),rng)
