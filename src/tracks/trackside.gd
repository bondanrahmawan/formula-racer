extends RefCounted

# Trackside furniture and spectators along a circuit, placed by its bends: marshal posts and
# advertising boards behind the tyre walls, catch fences at the fast corners, TV camera towers,
# spectator banks with flags and tents at the braking corners, a car park, the paddock behind the
# garages and a footbridge or two over the road. Everything joins the scenery batch, and nothing
# is placed where it would stand on another part of the road, in the pits or on other scenery.

const CROWD_SHADER := preload("res://src/tracks/crowd.gdshader")
const PACKED_SHADER := preload("res://src/tracks/packed_crowd.gdshader")
# A corner whose planned speed is above this, in m/s, has a catch fence on its outside.
const FAST_CORNER := 40.0
# A corner the cars brake for by more than this, in m/s, has spectators.
const BRAKING_DROP := 14.0
const SHIRTS := [Color("#e7ded1"),Color("#474f60"),Color("#b94038"),Color("#447c9c"),Color("#d9a74f"),Color("#3f7d52"),Color("#e07b39"),Color("#f2efe6")]
# Plain board colours, each with the colour of its stripe.
const BOARDS := [[Color("#1d4e89"),Color("#f4f1e8")],[Color("#c8102e"),Color("#f7f2e4")],[Color("#f2c230"),Color("#1f2226")],
	[Color("#2e7d32"),Color("#f4f1e8")],[Color("#5b2a86"),Color("#f2c230")],[Color("#ff7a00"),Color("#1f2226")],[Color("#1f2226"),Color("#e9e4d6")]]
const CAR_COLOURS := [Color("#e9e6df"),Color("#2b2f36"),Color("#9aa3aa"),Color("#8f2d2a"),Color("#2f4f7a"),Color("#d8d2c2"),Color("#4c5b4a"),Color("#c9a640")]

var track
var rng := RandomNumberGenerator.new()
var paint: StandardMaterial3D
var people: ShaderMaterial
var flags: ShaderMaterial
var person: ArrayMesh
# The size in metres of the ground squares that put() and build_tent() draw their pieces with
# (scenery_batch.gd): a circuit may widen it for pieces spread thin, to need fewer batches.
const SceneryBatch := preload("res://src/tracks/scenery_batch.gd")
var cell := SceneryBatch.CELL
# Footprints already taken, kept in BUCKET-metre squares, each listing the footprints that
# reach into it.
const BUCKET := 64.0
var taken := {}

# A packed crowd: groups of CLUMP_PEOPLE simple people, one piece each, between the detailed people
# of person_mesh(). A detailed person has three times the triangles of a simple one, so past
# DETAIL_REACH metres, 100 beyond the corner of a square, a packed crowd draws groups only.
const CLUMP_PEOPLE := 8
# A group's width and depth in metres.
const CLUMP_SIZE := 4.0
const DETAIL_REACH := 100.0+SceneryBatch.CELL*0.71
const CROWD_REACH := SceneryBatch.SMALL_REACH+SceneryBatch.CELL*0.71
# Groups on each 8 by 4 m of a slope, and on each cell behind a barrier or at a braking corner,
# where more of the people are detailed.
const PACKED := 2.25
const LINE_PACKED := 1.75
var clump: ArrayMesh
# The groups' materials, one for each set of shirt colours.
var packed_people := {}
# Apart from the circuit's own numbers, so that a packed crowd moves nothing else.
var packing := RandomNumberGenerator.new()

func _init(owner) -> void:
	track = owner
	rng.seed = int(track.length_m*10.0)
	packing.seed = 1952
	paint = track._shared_box_material(false)
	people = ShaderMaterial.new()
	people.shader = CROWD_SHADER
	flags = ShaderMaterial.new()
	flags.shader = CROWD_SHADER
	flags.set_shader_parameter("flag",true)
	person = person_mesh(1.05)

# A standing or seated spectator in one mesh: the body, white so its instance colour dresses
# it, and the head, marked in UV for the crowd shader to give it a skin tone.
static func person_mesh(body: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tapered jacket, shoulder line and chamfered head. No hidden bottom
	# caps. The shader handles collars, sleeves and hair on the same mesh.
	var waist := 0.18
	var rings := [
		[0.0,waist*0.90,0.13,0.0],
		[body-0.09,0.235,0.146,0.0],
		[body,0.115,0.096,0.0],
		[body,0.09,0.091,1.0],
		[body+0.19,0.112,0.116,1.0],
		[body+0.245,0.074,0.082,1.0]]
	var last := PackedVector3Array()
	for ring: Array in rings:
		var points := PackedVector3Array()
		for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			points.append(Vector3(corner.x*ring[1],ring[0],corner.y*ring[2]))
		if not last.is_empty():
			for i in 4:
				var j := (i+1)%4
				var normal := (points[i]-last[i]).cross(last[j]-last[i]).normalized()
				for v: Vector3 in [last[i],last[j],points[j],last[i],points[j],points[i]]:
					surface.set_normal(normal)
					surface.set_uv(Vector2(v.x,(1.0+(v.y-body)) if ring[3]>0 else (v.y/body)*0.45))
					surface.add_vertex(v)
		last = points
	for i in [0,1,2,0,2,3]:
		surface.set_normal(Vector3.UP)
		surface.set_uv(Vector2(0,1.245))
		surface.add_vertex(last[i])
	surface.index()
	surface.optimize_indices_for_cache()
	var full := surface.commit_to_arrays()
	# Compact 13-triangle LOD1 (3-sided tapered torso + 3-sided head + top cap),
	# preserving UV ranges so crowd.gdshader keeps shirt, skin, and hair tones.
	var lod := SurfaceTool.new()
	lod.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri: Array[Vector3] = [Vector3(-0.22,0.0,0.14),Vector3(0.22,0.0,0.14),Vector3(0.0,0.0,-0.15)]
	var neck: Array[Vector3] = [Vector3(-0.14,body,0.09),Vector3(0.14,body,0.09),Vector3(0.0,body,-0.10)]
	var hbase: Array[Vector3] = [Vector3(-0.10,body,0.09),Vector3(0.10,body,0.09),Vector3(0.0,body,-0.09)]
	var htop: Array[Vector3] = [Vector3(-0.08,body+0.24,0.08),Vector3(0.08,body+0.24,0.08),Vector3(0.0,body+0.24,-0.08)]
	for i in 3:
		var j := (i+1)%3
		var n := (tri[j]-tri[i]).cross(Vector3.UP).normalized()
		for v: Vector3 in [tri[i],neck[j],tri[j],tri[i],neck[i],neck[j]]:
			lod.set_normal(n)
			lod.set_uv(Vector2(v.x,(v.y/body)*0.45))
			lod.add_vertex(v)
		for v: Vector3 in [hbase[i],htop[j],hbase[j],hbase[i],htop[i],htop[j]]:
			lod.set_normal(n)
			lod.set_uv(Vector2(v.x,1.0+(v.y-body)))
			lod.add_vertex(v)
	lod.set_normal(Vector3.UP)
	lod.set_uv(Vector2(0,1.245))
	for i in [0,2,1]: lod.add_vertex(htop[i])
	lod.index()
	lod.optimize_indices_for_cache()
	var lod_arr := lod.commit_to_arrays()
	var offset: int = full[Mesh.ARRAY_VERTEX].size()
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:
		full[channel].append_array(lod_arr[channel])
	var lod_indices: PackedInt32Array = lod_arr[Mesh.ARRAY_INDEX]
	for i in lod_indices.size(): lod_indices[i] += offset
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,full,[],{0.24: lod_indices})
	return mesh

# Adds a group whose people face +Z of the pose, drawn from begin to end metres away.
func add_clump(pose: Transform3D, begin := 0.0, end := CROWD_REACH, shirts: Array = SHIRTS) -> void:
	if clump==null: clump = clump_mesh()
	if not packed_people.has(shirts):
		var dressed := ShaderMaterial.new()
		dressed.shader = PACKED_SHADER
		var colours := PackedVector3Array()
		for shirt: Color in shirts: colours.append(Vector3(shirt.r,shirt.g,shirt.b))
		dressed.set_shader_parameter("shirts",colours)
		dressed.set_shader_parameter("shirt_count",colours.size())
		packed_people[shirts] = dressed
	track.scenery.add(clump,pose,packed_people[shirts],GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Color.WHITE,begin,end,true)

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
	surface.optimize_indices_for_cache()
	var full := surface.commit_to_arrays()
	# Compact 48-triangle LOD1 (8 x 3-sided solid torso+head cones, zero backface holes).
	var lod := SurfaceTool.new()
	lod.begin(Mesh.PRIMITIVE_TRIANGLES)
	for who in PLACES.size():
		var at := Vector3(PLACES[who].x,0,PLACES[who].y)
		for piece: Array in [[0.0,1.08,0.23,0.16,false],[1.02,1.32,0.115,0.115,true]]:
			var corners := [Vector3(-piece[2],0,piece[3]),Vector3(piece[2],0,piece[3]),Vector3(0,0,-piece[3])]
			var foot: Vector3 = Vector3.UP*piece[0]
			var apex: Vector3 = at+Vector3.UP*piece[1]
			for side in 3:
				var a: Vector3 = at+corners[side]+foot
				var b: Vector3 = at+corners[(side+1)%3]+foot
				var n := (b-a).cross(Vector3.UP).normalized()
				var head_uv := (1.0 if side==0 else 2.0) if piece[4] else 0.0
				lod.set_normal(n)
				lod.set_uv(Vector2(who,head_uv))
				lod.add_vertex(a)
				lod.set_uv(Vector2(who,(1.0 if side==0 else 2.0) if piece[4] else 0.45))
				lod.add_vertex(apex)
				lod.set_uv(Vector2(who,head_uv))
				lod.add_vertex(b)
	lod.index()
	lod.optimize_indices_for_cache()
	var lod_arr := lod.commit_to_arrays()
	var offset: int = full[Mesh.ARRAY_VERTEX].size()
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:
		full[channel].append_array(lod_arr[channel])
	var lod_indices: PackedInt32Array = lod_arr[Mesh.ARRAY_INDEX]
	for i in lod_indices.size(): lod_indices[i] += offset
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,full,[],{0.30: lod_indices})
	return mesh

# Groups on one cell of ground, wide metres along the road and 4 m deep, given its corner and its
# slope for each metre along the road and away from it. packed is how many, on average; distant more
# stand in for the detailed people far away.
func pack_cell(corner: Vector3, along: Vector3, outward: Vector3, packed: float, wide: float, distant: int, shirts: Array = SHIRTS) -> void:
	var sideways := along if along.cross(Vector3.UP).dot(-outward)>0.0 else -along
	var basis := Basis(sideways,Vector3.UP,-outward)
	var count := floori(packed)+(1 if packing.randf()<fposmod(packed,1.0) else 0)
	for k in range(count+distant):
		var u: float = wide*[0.25,0.75,0.5][k%3]+packing.randf_range(-0.2,0.2)
		var pose := Transform3D(basis,corner+along*u+outward*2.0)
		if k<count: add_clump(pose,0.0,CROWD_REACH,shirts)
		else: add_clump(pose,DETAIL_REACH,CROWD_REACH,shirts)

# Groups on rows of 4 m deep cells between two stations, the first row lane metres beside the road.
func pack_rows(from: float, to: float, side: float, lane: float, rows: int, packed: float, distant: int) -> void:
	for row in rows:
		var near := side*(lane+row*4.0)
		var corner := ground(from,near)
		pack_cell(corner,(ground(to,near)-corner)/(to-from),(ground(from,near+side*4.0)-corner)*0.25,packed,to-from,distant)

func build() -> void:
	mark_taken()
	if track.bends.is_empty(): return
	if track.venue!=null: track.venue.place(self)
	build_marshal_posts()
	build_ground_cover()
	if not track.trackside_furniture: return
	for i in range(track.bends.size()):
		var bend: Vector2 = track.bends[i]
		var outside: float = track.outside_of(bend)
		build_boards(bend,outside,i)
		if track.target_speed(bend.x)>FAST_CORNER: build_fence(bend,outside)
		if i%2==0: build_camera_tower(bend,outside)
		if track.target_speed(bend.x-150.0)-track.target_speed(bend.x+10.0)>BRAKING_DROP:
			if not build_spectators(bend,outside): build_spectators(bend,-outside)
	track.build_catch_fence(fence_runs,3.4)
	build_paddock()
	build_car_park()
	if track.shared_footbridges: build_footbridges()
	build_service_roads()
	build_aero_markers()
	build_apex_bollards()

# Footprints of the scenery already built, so nothing new stands on it.
func mark_taken() -> void:
	for rect: Rect2 in track.taken_ground: mark(rect)
	var into: Transform3D = track.global_transform.affine_inverse()
	track.scenery.sync_footprints()
	var fps: Array[Rect2] = track.scenery.box_footprints
	var heights: PackedFloat32Array = track.scenery.box_heights
	for i in range(fps.size()):
		var r: Rect2 = fps[i]
		if r.size.x<=120.0 and r.size.y<=120.0 and heights[i]>=0.3:
			mark(r)
	for node in track.find_children("*","VisualInstance3D",true,false):
		if track.is_surface_mesh(node): continue
		var item: VisualInstance3D = node
		take(into*item.global_transform*item.get_aabb())

func take(box: AABB) -> void:
	if box.size.x>120.0 or box.size.z>120.0 or box.size.y<0.3: return
	mark(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))

func room_for(centre: Vector3, half: Vector2, frame: Basis) -> bool:
	var reach := absf(frame.x.x)*half.x+absf(frame.z.x)*half.y
	var depth := absf(frame.x.z)*half.x+absf(frame.z.z)*half.y
	var area := Rect2(centre.x-reach,centre.z-depth,reach*2.0,depth*2.0)
	if track.ground_cover!=null:
		for x: float in [-1.0,0.0,1.0]:
			for z: float in [-1.0,0.0,1.0]:
				if track.on_water(Vector3(centre.x+reach*x,0,centre.z+depth*z)): return false
	for z in range(floori(area.position.y/BUCKET),floori(area.end.y/BUCKET)+1):
		for x in range(floori(area.position.x/BUCKET),floori(area.end.x/BUCKET)+1):
			for rect: Rect2 in taken.get(Vector2i(x,z),[]):
				if rect.intersects(area): return false
	return true

func mark(rect: Rect2) -> void:
	for z in range(floori(rect.position.y/BUCKET),floori(rect.end.y/BUCKET)+1):
		for x in range(floori(rect.position.x/BUCKET),floori(rect.end.x/BUCKET)+1):
			var key := Vector2i(x,z)
			if not taken.has(key): taken[key] = []
			taken[key].append(rect)

# Ground level lane metres beside station s, past the embankment as well.
func ground(s: float, lane: float) -> Vector3:
	if absf(lane)<=track.embankment_reach_at(s,signf(lane)): return track.verge_floor(s,lane)
	return track.forest_floor(track.road(s,lane))

# A frame at the ground lane metres beside station s: +X away from the road, +Y up, +Z along it.
func frame(s: float, lane: float) -> Transform3D:
	var outward: Vector3 = track.across(s)*signf(lane)
	return Transform3D(Basis(outward,Vector3.UP,outward.cross(Vector3.UP)),ground(s,lane))

# Whether a piece of half size half (across, along) may stand at this frame: behind a tyre wall,
# clear of other parts of the road and the pits, and on free ground.
func allowed(s: float, lane: float, place: Transform3D, half: Vector2) -> bool:
	var side := signf(lane)
	if not track.barrier_allowed(s,side) or track.in_landmark_zone(s,side): return false
	if track.boundaries!=null and track.boundaries.at(s,side).protected_exit: return false
	if track.tunnel_cover(s)>0.0: return false
	if not track.clear_of_road(place.origin,absf(lane)-1.5): return false
	if track.in_pits(place.origin,8.0) or not track.on_dry_ground(place.origin): return false
	return room_for(place.origin,half,place.basis)

func claim(place: Transform3D, half: Vector2) -> void:
	var reach := absf(place.basis.x.x)*half.x+absf(place.basis.z.x)*half.y
	var depth := absf(place.basis.x.z)*half.x+absf(place.basis.z.z)*half.y
	mark(Rect2(place.origin.x-reach,place.origin.z-depth,reach*2.0,depth*2.0))

func put(place: Transform3D, at: Vector3, size: Vector3, tint: Color, grounded := false, extra := false) -> void:
	track.scenery.add_box(size,place*Transform3D(Basis.IDENTITY,at),paint,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,grounded,tint,extra,cell)

func build_marshal_posts() -> void:
	var sites: Array[Vector2] = []
	var last := -INF
	for i in track.bends.size():
		var bend: Vector2 = track.bends[i]
		var side: float = track.outside_of(bend)
		var start := bend.x-18.0
		if start-last>64:
			sites.append(Vector2(start,side))
			last = start
		var next: float = track.bends[(i+1)%track.bends.size()].x
		var gap := fposmod(next-bend.y,track.length_m)
		if gap>165:
			sites.append(Vector2(bend.y+23,-side))
			if gap>480: sites.append(Vector2(bend.y+gap*0.54,side))
	for site in sites:
		var s := site.x
		for side: float in [site.y,-site.y]:
			var lane: float = side*(track.wall_at(s,side)+3.4)
			var place := frame(s,lane)
			if not allowed(s,lane,place,Vector2(2.6,2.1)): continue
			if track.has_method("in_building") and track.in_building(Vector2(place.origin.x,place.origin.z),3.0): continue
			claim(place,Vector2(2.6,2.1))
			var local := Color("#d9662b")
			if track.venue!=null:
				local = track.venue.accent
				track.venue.sites.append({"role":"post","s":s,"lane":lane,"position":place.origin})
			var variant := posmod(roundi(s)+int(track.length_m),3)
			put(place,Vector3(-0.35,0.42,0.82),Vector3(0.23,0.78,0.23),Color("#b12b26"))
			put(place,Vector3(-0.35,0.86,0.82),Vector3(0.08,0.13,0.13),Color("#272e33"))
			put(place,Vector3(0.3,3.38,-1.11),Vector3(0.055,2.26+variant*0.66,0.055),Color("#56616a"))
			var camera := place*Transform3D(Basis(Vector3.UP,0.66*side),Vector3(-0.22,2.23,-0.96))
			put(camera,Vector3.ZERO,Vector3(0.55,0.19,0.22),Color("#c7c9c4"))
			put(camera,Vector3(-0.29,0,0),Vector3(0.08,0.14,0.16),Color("#20262e"))
			put(place,Vector3(1.1,1.15,0),Vector3(2.2,2.3,2.6),Color("#e8e4d8"),true)
			put(place,Vector3(1.1,2.42,0),Vector3(2.8+variant*0.23,0.18,3.15+variant*0.16),local)
			put(place,Vector3(-0.02,1.6,0),Vector3(0.08,0.7,2.0),Color("#2f3d45"))
			put(place,Vector3(-0.35,1.8,1.45),Vector3(0.08,3.6,0.08),Color("#8a9194"),true)
			track.scenery.add_box(Vector3(0.9,0.6,0.03),place*Transform3D(Basis.IDENTITY,Vector3(0.12,3.25,1.45)),flags,
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Color("#f2c230"))
			# FIA LED marshal light panel facing oncoming drivers beside the post.
			var panel_pose := place*Transform3D(Basis(Vector3.UP,-0.35*side),Vector3(-1.35,2.05,-1.25))
			put(panel_pose,Vector3.ZERO,Vector3(0.14,0.86,0.92),Color("#1b1f23"))
			put(panel_pose,Vector3(0,-1.0,0),Vector3(0.10,1.25,0.10),Color("#5c646a"),true)
			track.scenery.add_box(Vector3(0.05,0.66,0.74),panel_pose*Transform3D(Basis.IDENTITY,Vector3(-0.07,0,0)),track.flag_panel_material,
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color(fposmod(s,track.length_m)/track.length_m,0,0),false,cell)
			break

# A run of boards behind the tyre wall on the outside of a bend, from the braking zone to the exit.
func build_boards(bend: Vector2, outside: float, index: int) -> void:
	var scheme: Array = BOARDS[(index*3+int(bend.x))%BOARDS.size()]
	var s := bend.x-140.0
	while s<bend.y+30.0:
		var lane: float = outside*(track.wall_at(s,outside)+1.5)
		var place := frame(s,lane)
		if allowed(s,lane,place,Vector2(0.4,4.4)):
			claim(place,Vector2(0.4,4.4))
			if track.illumination!=null: track.illumination.signs.append(Vector3(s,lane,scheme[0].h))
			track.scenery.add_box(Vector3(0.18,1.12,8.6),place*Transform3D(Basis.IDENTITY,Vector3(0,0.95,0)),track.board_material,
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,scheme[0],false,cell)
		s += 9.0

# A catch fence behind the tyre wall on the outside of a fast bend; every bend's runs are built
# as one fence at the end.
var fence_runs := []
func build_fence(bend: Vector2, outside: float) -> void:
	var runs := fence_runs
	var s := bend.x-40.0
	while s<bend.y+40.0:
		var lane: float = outside*(track.wall_at(s,outside)+0.9)
		var a: Vector3 = track.verge_floor(s,lane)
		var b: Vector3 = track.verge_floor(s+4.0,outside*(track.wall_at(s+4.0,outside)+0.9))
		if not track.recovery_gap(s,outside) and not track.recovery_gap(s+4,outside) and track.barrier_allowed(s,outside) and track.barrier_allowed(s+4.0,outside) and track.clear_of_road((a+b)*0.5,absf(lane)-1.2) and not track.in_pits(a,4.0):
			runs.append([a,b,-track.across(s)*outside])
		s += 4.0

# A scaffold tower for a TV camera on the outside of a bend.
func build_camera_tower(bend: Vector2, outside: float) -> void:
	var s := (bend.x+bend.y)*0.5
	var lane: float = outside*(track.BARRIER+8.0)
	var place := frame(s,lane)
	if not allowed(s,lane,place,Vector2(1.4,1.4)): return
	claim(place,Vector2(1.4,1.4))
	track.camera_towers[s] = place*Vector3(-1.25,7.9,0)
	var steel := Color("#7d868b")
	for x: float in [-0.9,0.9]:
		for z: float in [-0.9,0.9]:
			put(place,Vector3(x,3.5,z),Vector3(0.14,7.0,0.14),steel,true)
	for y: float in [2.4,4.8]:
		put(place,Vector3(0,y,-0.9),Vector3(1.9,0.1,0.1),steel)
		put(place,Vector3(0,y,0.9),Vector3(1.9,0.1,0.1),steel)
	put(place,Vector3(0,7.1,0),Vector3(2.4,0.2,2.4),Color("#59626a"))
	put(place,Vector3(-0.5,7.55,0),Vector3(0.55,0.45,0.95),Color("#22272b"))
	track.scenery.add(person,place*Transform3D(Basis.from_scale(Vector3.ONE*0.95),Vector3(0.35,7.2,0)),people,
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON,Color("#d9662b"))
	put(place,Vector3(0,9.6,0),Vector3(2.4,0.12,2.4),Color("#e8e4d8"))
	put(place,Vector3(0.9,8.4,0.9),Vector3(0.08,2.4,0.08),steel)

# Spectators on the ground behind the tyre wall at a braking corner, detailed people with groups of
# simple ones between them, with flags on poles and a tent or two behind them. Returns whether there was room on this side.
func build_spectators(bend: Vector2, side: float) -> bool:
	if not track.spectators_allowed(bend,side): return false
	var from := bend.x-70.0
	var to := bend.x+30.0
	var near: float = track.BARRIER+5.0
	var far: float = track.BARRIER+20.0
	for s: float in [from,(from+to)*0.5,to]:
		for lane: float in [near,far]:
			var place := frame(s,side*lane)
			if not allowed(s,side*lane,place,Vector2(2,2)): return false
	var shirts := SHIRTS.duplicate()
	var s := from
	while s<to:
		var lane := near
		while lane<far-4.0:
			if rng.randf()<0.48+0.19*sin(s*0.082+lane*0.17):
				var spot := frame(s+rng.randf_range(-0.3,0.3),side*(lane+rng.randf_range(-0.3,0.3)))
				var look := Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.4,0.4))
				var height := rng.randf_range(0.9,1.08)
				track.scenery.add(person,Transform3D(spot.basis*look.scaled(Vector3(1,height,1)),spot.origin),people,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,shirts[rng.randi_range(0,shirts.size()-1)],0.0,DETAIL_REACH,true)
			lane += 1.5
		s += 0.95
	for k in 12: pack_rows(lerpf(from,to,k/12.0),lerpf(from,to,(k+1)/12.0),side,near-0.5,3,LINE_PACKED,1)
	# Flags on poles among the crowd.
	for k in range(5):
		var at := frame(rng.randf_range(from,to),side*rng.randf_range(near+1.0,far-6.0))
		put(at,Vector3(0,1.9,0),Vector3(0.06,3.8,0.06),Color("#8a9194"),true,true)
		track.scenery.add_box(Vector3(1.3,0.85,0.03),at*Transform3D(Basis.IDENTITY,Vector3(0.68,3.3,0)),flags,
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,SHIRTS[rng.randi_range(2,SHIRTS.size()-1)],true)
	var tent_s := (from+to)*0.5
	for k in range(2):
		var lane := side*(far+4.0)
		var place := frame(tent_s-14.0+k*22.0,lane)
		if not allowed(tent_s-14.0+k*22.0,lane,place,Vector2(3.4,4.0)): continue
		claim(place,Vector2(3.4,4.0))
		build_tent(place,[Color("#f4f1e8"),Color("#c8423a"),Color("#2f5f8a")][k%3])
	var zone := frame((from+to)*0.5,side*(near+far)*0.5)
	claim(zone,Vector2((far-near)*0.5,(to-from)*0.5))
	track.landmark_zones.append(Vector3(from,to,side))
	# The crowd is heard here as at the grandstands.
	track.crowd_spots.append(zone.origin+Vector3.UP*2.0)
	return true

# A pitched-roof tent, its canvas lit from inside at night.
func build_tent(place: Transform3D, stripe: Color) -> void:
	put(place,Vector3(0,1.25,0),Vector3(5.6,2.5,7.0),Color("#efece3"),true,true)
	put(place,Vector3(-2.82,1.9,0),Vector3(0.05,0.5,7.0),stripe,false,true)
	for x: float in [-1.0,1.0]:
		var slope := Basis(Vector3.BACK,-x*0.42)
		track.scenery.add_box(Vector3(3.2,0.12,7.4),place*Transform3D(slope,Vector3(x*1.42,3.08,0)),track.night_material(Color("#f6f3ea"),Color("#ffd9a0")),
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Color.WHITE,true,cell)

# Team trucks and motorhomes in rows behind the garages.
func build_paddock() -> void:
	var back: float = track.pit_side*(track.PIT_EDGE+track.PIT_GARAGE_DEPTH+track.paddock_offset)
	var start: float = track.LINE+track.pit_box_from
	var colours := SHIRTS.duplicate()
	for k in range(12):
		var s := start+k*15.0
		if track.pit_progress(s)>track.pit_length(): break
		for row in range(2):
			var lane: float = back+track.pit_side*(12.0+row*15.0)
			var place := frame(s,lane)
			if not track.clear_of_road(place.origin,absf(lane)-2.0) or not room_for(place.origin,Vector2(1.6,7.5),place.basis): continue
			claim(place,Vector2(1.6,7.5))
			# The k-th truck and motorhome belong to the team using the k-th box, in its colours
			# (pit_garages.gd), on a circuit with garages.
			if row==0:
				if track.garages!=null:
					team_piece(place,Vector3(0,2.35,-1.2),Vector3(2.5,3.9,13.4),k,0)
					team_piece(place,Vector3(-1.27,1.35,-1.2),Vector3(0.04,0.35,13.0),k,1)
				else: put(place,Vector3(0,2.35,-1.2),Vector3(2.5,3.9,13.4),colours[k%colours.size()],true,true)
				put(place,Vector3(0,2.0,6.9),Vector3(2.5,3.0,2.4),Color("#e8e4d8"),true,true)
				put(place,Vector3(0,0.35,0),Vector3(2.3,0.7,15.5),Color("#2b2f36"),true,true)
			else:
				put(place,Vector3(0,1.95,0),Vector3(2.6,3.3,11.0),Color("#efece3"),true,true)
				put(place,Vector3(-1.32,2.2,0),Vector3(0.05,0.9,10.6),Color("#2f3d45"),false,true)
				if track.garages!=null: team_piece(place,Vector3(-1.32,1.1,0),Vector3(0.05,0.25,10.6),k,0)
				else: put(place,Vector3(-1.32,1.1,0),Vector3(0.05,0.25,10.6),colours[(k+3)%colours.size()],false,true)
	if track.garages!=null: track.garages.finish_paddock(track.scenery.extras)

func team_piece(place: Transform3D, at: Vector3, size: Vector3, index: int, role: int) -> void:
	track.garages.truck_piece(place*Transform3D(Basis.from_scale(size),at),index,role)

# A field of parked cars beside the circuit near the start, where the ground is free.
func build_car_park() -> void:
	var best := Transform3D()
	var found := false
	# Look outward from the start, a little further each way in turn.
	for k in range(24):
		var s: float = track.LINE+(1.0 if k%2==0 else -1.0)*(150.0+floori(k/2.0)*60.0)
		for side: float in [-track.pit_side,track.pit_side]:
			for lane: float in [80.0,110.0]:
				var place := frame(s,side*lane)
				if not track.clear_of_road(place.origin,45.0) or track.in_pits(place.origin,40.0): continue
				if not room_for(place.origin,Vector2(22,32),place.basis): continue
				best = place
				found = true
				break
			if found: break
		if found: break
	if not found: return
	claim(best,Vector2(22,32))
	for row in range(6):
		for column in range(14):
			if rng.randf()<0.18: continue
			var local := Vector3(-18.0+row*7.2,0,-28.0+column*4.3)
			var at: Vector3 = best*local
			at = track.forest_floor(Vector3(at.x,0,at.z))
			var spot := Transform3D(best.basis*Basis(Vector3.UP,PI*0.5),at)
			var colour: Color = CAR_COLOURS[rng.randi_range(0,CAR_COLOURS.size()-1)]
			put(spot,Vector3(0,0.55,0),Vector3(1.8,0.75,4.3),colour,true,true)
			put(spot,Vector3(0,1.15,-0.2),Vector3(1.6,0.5,2.2),Color("#3a4a55"),false,true)

# A footbridge over the road on one or two straights, away from the start, standing on pillars
# behind the tyre walls. A long lap has two.
func build_footbridges() -> void:
	var wanted := 2 if track.length_m>5000.0 else 1
	var built := 0
	var s: float = track.LINE+500.0
	var spacing: float = track.length_m/(wanted+1)
	while built<wanted and s<track.LINE+track.length_m-500.0:
		var straight := absf(track.turn_ahead(s-30.0,60.0))<0.05
		var ok: bool = straight and track.barrier_allowed(s,-1.0) and track.barrier_allowed(s,1.0) and not track.in_landmark_zone(s,-1.0) and not track.in_landmark_zone(s,1.0)
		if ok:
			for lane: float in [-19.0,19.0]:
				var place := frame(s,lane)
				if not track.clear_of_road(track.road(s,lane),13.0) or not room_for(place.origin,Vector2(1.5,2.0),place.basis): ok = false
		if ok:
			build_footbridge(s)
			built += 1
			s += spacing
		else:
			s += 25.0

func build_footbridge(s: float) -> void:
	if track.pavement_profile!=null: track.pavement_profile.spans.append(Vector2(s,2.0))
	var ahead: Vector3 = track.direction(s)
	var yaw := atan2(-ahead.x,-ahead.z)
	var top: float = maxf(track.road(s,-19.0).y,track.road(s,19.0).y)+7.2
	var middle: Vector3 = track.road(s)
	middle.y = top
	var deck: MeshInstance3D = track.block(Vector3(40,1.0,2.8),middle,Color("#dfe3e6"))
	deck.rotation.y = yaw
	deck.name = "Footbridge"
	var band: MeshInstance3D = track.block(Vector3(40.1,0.45,2.9),middle+Vector3.UP*0.1,BOARDS[int(s)%BOARDS.size()][0])
	band.rotation.y = yaw
	# Use the existing span as a distance reference only when it is on the approach.
	for entry: float in track.brake_references:
		var metres := fposmod(entry-s,track.length_m)
		if metres<75.0 or metres>225.0: continue
		var marker: Node3D = track.sign_at(s,0.0,str(roundi(metres)),2.1,1.1,true)
		marker.position = middle+deck.basis.z*1.57-Vector3.UP*1.65
		marker.get_child(1).visible = false
		break
	for edge: float in [-1.3,1.3]:
		var rail: MeshInstance3D = track.block(Vector3(40,1.0,0.08),middle+Vector3.UP*1.0,Color("#b8bdc0"))
		rail.rotation.y = yaw
		rail.position += rail.basis.z*edge
	for lane: float in [-19.0,19.0]:
		var foot: Vector3 = ground(s,lane)
		var pillar: MeshInstance3D = track.block(Vector3(1.4,top-foot.y,1.4),foot+Vector3.UP*(top-foot.y)*0.5,Color("#b8bdc0"))
		pillar.rotation.y = yaw
		track.make_barrier(pillar)
		claim(frame(s,lane),Vector2(1.5,2.0))
	track.landmark_zones.append(Vector3(s-30.0,s+30.0,-1.0))
	track.landmark_zones.append(Vector3(s-30.0,s+30.0,1.0))

# A service road for the marshals' and rescue vehicles behind the barrier along the straights,
# SERVICE_LANE metres beyond it, with lamp posts on its far side that light at night. It is laid
# in pieces that follow the ground, on one side of each straight, and only where a run of at
# least SERVICE_RUN metres is free.
const SERVICE_LANE := 11.0
const SERVICE_WIDTH := 4.0
const SERVICE_PIECE := 8.0
const SERVICE_RUN := 120.0
const LAMP_SPACING := 48.0
const ASPHALT := Color("#55585b")
func build_service_roads() -> void:
	var used := {}
	for side: float in [-track.pit_side,track.pit_side]:
		var lane: float = side*(track.BARRIER+SERVICE_LANE)
		var run: Array[float] = []
		var s: float = track.LINE
		while s<track.LINE+track.length_m:
			var piece := int((s-track.LINE)/SERVICE_PIECE)
			var place := frame(s+SERVICE_PIECE*0.5,lane)
			var ok: bool = not used.has(piece) and absf(track.turn_ahead(s-20.0,SERVICE_PIECE+40.0))<0.06
			ok = ok and allowed(s+SERVICE_PIECE*0.5,lane,place,Vector2(SERVICE_WIDTH*0.5+0.5,SERVICE_PIECE*0.5+1.0))
			if ok:
				run.append(s)
			else:
				lay_service_road(run,lane,side,used)
				run = []
			s += SERVICE_PIECE
		lay_service_road(run,lane,side,used)

func lay_service_road(run: Array[float], lane: float, side: float, used: Dictionary) -> void:
	if run.size()*SERVICE_PIECE<SERVICE_RUN: return
	var head: StandardMaterial3D = track.night_material(Color("#d9d8d0"),Color("#ffe2a8"))
	var steel := Color("#8a9194")
	var shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var since_lamp := LAMP_SPACING*0.5
	for s in run:
		used[int((s-track.LINE)/SERVICE_PIECE)] = true
		var a := ground(s,lane)
		var b := ground(s+SERVICE_PIECE,lane)
		var middle := s+SERVICE_PIECE*0.5
		var ahead := (b-a).normalized()
		var tilt: Vector3 = ground(middle,lane+side*SERVICE_WIDTH*0.5)-ground(middle,lane-side*SERVICE_WIDTH*0.5)
		var across := (tilt-ahead*tilt.dot(ahead)).normalized()
		var up := ahead.cross(across)
		if up.y<0.0:
			across = -across
			up = -up
		var centre := (a+b)*0.5-up*0.10
		if track.venue!=null:
			for k in 4:
				var at := a.lerp(b,k*0.25)
				track.venue.paths.append(Vector2(at.x,at.z))
		track.scenery.add_box(Vector3(SERVICE_WIDTH,0.3,a.distance_to(b)+0.35),Transform3D(Basis(across,up,ahead),centre),paint,shadows,false,ASPHALT)
		claim(frame(middle,lane),Vector2(SERVICE_WIDTH*0.5+0.5,SERVICE_PIECE*0.5+1.0))
		since_lamp += SERVICE_PIECE
		if since_lamp<LAMP_SPACING: continue
		since_lamp = 0.0
		# A lamp post on the far side, its arm reaching back over the road; left out on Low graphics.
		var post := frame(middle,lane+side*(SERVICE_WIDTH*0.5+0.8))
		put(post,Vector3(0,4.0,0),Vector3(0.16,8.0,0.16),steel,true,true)
		put(post,Vector3(-1.0,7.95,0),Vector3(2.1,0.1,0.1),steel,false,true)
		track.scenery.add_box(Vector3(0.9,0.16,0.45),post*Transform3D(Basis.IDENTITY,Vector3(-1.9,7.85,0)),head,shadows,false,Color.WHITE,true)
	if track.service_vehicles:
		park_service_van(run,lane,side)

# One maintenance van per access road. Use the local slope for the wheel
# contact plane and leave the driveable strip and lamp posts clear.
func park_service_van(run: Array[float], lane: float, side: float) -> void:
	var offset := lane+side*5.5
	for i in range(3,run.size()-2,5):
		var s := run[i]
		var place := frame(s,offset)
		var half := Vector2(1.5,3.2)
		if not allowed(s,offset,place,half): continue
		var along := (ground(s+2.0,offset)-ground(s-2.0,offset)).normalized()*side
		var across := (ground(s,offset+side)-ground(s,offset-side)).normalized()
		var up := along.cross(across).normalized()
		if up.y<0.0:
			along = -along
			up = -up
		if up.y<0.985: continue
		place.basis = Basis(across,up,across.cross(up))
		claim(place,half)
		var white := Color("#eeeade")
		var orange := Color("#ea762c")
		var dark := Color("#293642")
		put(place,Vector3(0,0.84,0),Vector3(2.0,0.93,4.9),white,true)
		put(place,Vector3(0,1.72,0.85),Vector3(2.0,1.04,3.2),white)
		put(place,Vector3(0,1.65,-1.35),Vector3(1.92,0.78,1.3),dark)
		put(place,Vector3(0,2.07,-1.35),Vector3(2.0,0.12,1.4),white)
		put(place,Vector3(0,2.22,-1.35),Vector3(1.25,0.2,0.3),orange)
		put(place,Vector3(0,1.02,0),Vector3(2.04,0.24,4.95),orange)
		for x: float in [-0.94,0.94]:
			for z: float in [-1.55,1.55]:
				put(place,Vector3(x,0.32,z),Vector3(0.25,0.68,0.72),Color("#252629"))
		return

# FIA Active Aero / DRS activation marker boards beside the start of each aero straight.
func build_aero_markers() -> void:
	var zones: Array[Vector2] = track.aero_zone_list()
	for zone: Vector2 in zones:
		var s := zone.x
		for side: float in [-1.0,1.0]:
			var lane: float = side*(track.wall_at(s,side)+0.9)
			var place := frame(s,lane)
			if not allowed(s,lane,place,Vector2(0.6,0.8)): continue
			claim(place,Vector2(0.6,0.8))
			put(place,Vector3(0,0.85,0),Vector3(0.08,1.7,0.08),Color("#5f676e"),true)
			put(place,Vector3(-0.04,1.65,0),Vector3(0.10,0.72,1.15),Color("#12171c"))
			put(place,Vector3(-0.09,1.65,0),Vector3(0.04,0.26,0.92),Color("#24d464"))
			break

# Low-poly fluorescent orange apex bollards at chicane and escape-road entries.
func build_apex_bollards() -> void:
	if track.boundaries==null: return
	var placed := {}
	for i in range(track.bends.size()):
		var bend: Vector2 = track.bends[i]
		var s := bend.x+6.0
		for side: float in [-1.0,1.0]:
			var cell_info = track.boundaries.at(s,side)
			if not cell_info.escape and cell_info.kind!=track.Boundary.Kerb.SAUSAGE: continue
			var key := int(s/20.0)*2+(1 if side>0 else 0)
			if placed.has(key): continue
			placed[key] = true
			var lane: float = side*(track.edge_at(s,side)+cell_info.width+0.35)
			var place := frame(s,lane)
			if not track.clear_of_road(place.origin,track.half_width+0.1): continue
			put(place,Vector3(0,0.34,0),Vector3(0.14,0.68,0.14),Color("#ff6a1a"),true,true)
			put(place,Vector3(0,0.54,0),Vector3(0.15,0.12,0.15),Color("#f4f2ea"),false,true)

# Roots and seed heads share one mesh. The triangles face both ways from the road.
func grass_patch() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(17):
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var root := axis*(0.39*sqrt(i/17.0))
		var width := axis.cross(Vector3.UP)*0.027
		var tip := root+Vector3.UP*(0.74+0.24*cos(i*1.7))+axis*0.13
		if i%5==0:
			tip.y = 1.25
			width *= 0.5
		for p: Vector3 in [root-width,root+width,tip,tip,root+width,root-width]:
			st.set_normal((Vector3.UP+axis*0.45).normalized())
			st.set_color(Color(0.83,0.85,0.72) if p.y==0 else Color(1,1,0.83))
			st.add_vertex(p)
		if i%5==0:
			var head := tip+Vector3.UP*0.26+axis*0.05
			st.set_color(Color(1,0.85,0.55))
			for p: Vector3 in [tip-width*2,tip+width*2,head,head,tip+width*2,tip-width*2]:
				st.add_vertex(p)
	# Share the three vertices between both sides. At distance keep
	# the seed stalks and alternate blades once their gaps are subpixel.
	st.index()
	var arrays := st.commit_to_arrays()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var thin := PackedInt32Array()
	var first := 0
	for i in 17:
		var count := 12 if i%5==0 else 6
		if i%2==0 or i%5==0: thin.append_array(indices.slice(first,first+count))
		first += count
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{0.09: thin})
	mesh.resource_name = "VergeGrass"
	return mesh

func build_ground_cover() -> void:
	if track.venue==null or track.boundaries==null: return
	if track.boundaries.street and track.circuit_id!="melbourne": return
	var scatter := RandomNumberGenerator.new()
	scatter.seed = track.venue.seed_value
	var grass := grass_patch()
	var rock := SphereMesh.new()
	rock.resource_name = "VergeStone"
	rock.radial_segments = 5
	rock.rings = 2
	var stone_mat := StandardMaterial3D.new()
	stone_mat.vertex_color_use_as_albedo = true
	stone_mat.vertex_color_is_srgb = true
	stone_mat.roughness = 1.0
	var desert: bool = track.circuit_id in ["bahrain","abu_dhabi","jeddah"]
	var dry: float = track.venue.dryness
	var base: Color = track.verge_color if "verge_color" in track else Color("#72864b")
	for i in range(1,track.centres.size()-2,2):
		var s: float = (i+0.5)*track.STEP
		if track.tunnel_cover(s)>0 or track.shoulder_skipped(s): continue
		for side: float in [-1.0,1.0]:
			var cell = track.boundaries.at(s,side)
			if cell.apron or cell.escape or cell.access or cell.protected_exit or track.recovery_gap(s,side): continue
			if track.pit_beside(s) and side==track.pit_side: continue
			var inner: float = track.edge_at(s,side)+cell.width+0.85
			var outer: float = cell.wall-0.8
			if outer<=inner or scatter.randf()>0.54-dry*0.24: continue
			var lane := scatter.randf_range(inner,outer)
			if cell.surface(lane-0.65,0.5)!=track.Boundary.Ground.GRASS or cell.surface(lane+0.65,0.5)!=track.Boundary.Ground.GRASS: continue
			var pos: Vector3 = track.verge_floor(s,side*lane)
			if not track.clear_of_road(pos,track.half_width+0.5) or not track.on_dry_ground(pos) or track.in_pits(pos,1.0): continue
			var stone := desert and scatter.randf()<0.64
			var tint := base.lightened(0.28).lerp(Color("#c2a468"),scatter.randf_range(0.0,dry))
			if stone: tint = Color("#ad9277")
			var tone := scatter.randf_range(0.78,1.16)
			var w := scatter.randf_range(0.46,1.0)
			var h := scatter.randf_range(0.09,0.18)
			if stone: w *= 0.43
			elif outer-lane<1.4: h *= 1.7
			var basis := Basis(Vector3.UP,scatter.randf_range(0,TAU)).scaled(Vector3(w,h,w*0.8))
			track.scenery.add(rock if stone else grass,Transform3D(basis,pos-Vector3.UP*0.015),
				stone_mat if stone else track.tree_material,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				Color(tint.r*tone,tint.g*tone,tint.b*tone),0.0,130.0,true,80.0)
