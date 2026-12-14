extends RefCounted

# Silverstone's grandstands, built on their surveyed outlines: seating rises away from the nearest
# road across the whole outline, walls run down to the ground and covered stands carry a flat roof.
# Every stand shares one crowd texture and one mesh, so all of them cost a single draw call.
const SHIRTS := [0x1f2a44ff,0xeeeae2ff,0xf47b20ff,0x2ab3a6ff,0xc8102eff,0x24489bff,
	0x2b2b30ff,0x8d949bff,0xf2c230ff]
const WALL := Color("#7c8087")
const FASCIA := Color("#25324a")
const ROOF := Color("#d5d8dc")
const SOLID := Vector2(0.5,0.05)
# Seating deeper than this from its front row is drawn level at the top.
const MOST_DEPTH := 30.0
const ROOF_GAP := 4.0
# A row of seats is this many metres across the texture's 64 columns.
const TEXTURE_LENGTH := 32.0

static func crowd_material() -> StandardMaterial3D:
	var image := Image.create(256,256,false,Image.FORMAT_RGB8)
	# A white band at the top gives the walls and roof their solid colour from the same atlas.
	image.fill(Color.WHITE)
	image.fill_rect(Rect2i(0,32,256,224),Color("#2a2a31"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	for row in 28:
		for col in 64:
			var x := col*4
			var y := 32+row*8
			if col%32<1:
				image.fill_rect(Rect2i(x,y,4,7),WALL)
				continue
			var shirt := Color.hex(SHIRTS[rng.randi_range(0,SHIRTS.size()-1)])
			image.fill_rect(Rect2i(x,y+2,4,5),shirt.darkened(rng.randf_range(0.0,0.3)))
			image.fill_rect(Rect2i(x+1,y,2,3),Color("#dba480").darkened(rng.randf_range(0.0,0.5)))
	image.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(image)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

# Distance from a ground point to the nearest centreline point, and that point's index.
static func nearest_road(track, at: Vector2) -> Vector2:
	var best := INF
	var index := 0
	var centres: PackedVector3Array = track.centres
	for i in range(centres.size()-1):
		var d := at.distance_squared_to(Vector2(centres[i].x,centres[i].z))
		if d<best:
			best = d
			index = i
	return Vector2(sqrt(best),index)

static func triangle(st: SurfaceTool, points: Array[Vector3], uvs: Array[Vector2], tint: Color) -> void:
	var normal := (points[1]-points[0]).cross(points[2]-points[0]).normalized()
	if normal.y<0: normal = -normal
	for i in range(3):
		st.set_color(tint)
		st.set_normal(normal)
		st.set_uv(uvs[i])
		st.add_vertex(points[i])

static func wall(st: SurfaceTool, a: Vector3, b: Vector3, a_foot: float, b_foot: float, tint: Color) -> void:
	var low_a := Vector3(a.x,a_foot,a.z)
	var low_b := Vector3(b.x,b_foot,b.z)
	triangle(st,[a,b,low_b],[SOLID,SOLID,SOLID],tint)
	triangle(st,[a,low_b,low_a],[SOLID,SOLID,SOLID],tint)

# An outline from lap stations: the front row lane metres out on side, the back depth metres
# further out, sampled every 8 m.
static func site_outline(track, from: float, to: float, side: float, lane: float, depth: float) -> PackedVector2Array:
	var front := PackedVector2Array()
	var back := PackedVector2Array()
	var steps := maxi(1,ceili((to-from)/8.0))
	for i in range(steps+1):
		var s := lerpf(from,to,float(i)/steps)
		var near: Vector3 = track.road(s,side*lane)
		var far: Vector3 = track.road(s,side*(lane+depth))
		front.append(Vector2(near.x,near.z))
		back.append(Vector2(far.x,far.z))
	back.reverse()
	return front+back

# Whether an outline overlaps a building or stand already built, or comes too near the road.
static func blocked(track, outline: PackedVector2Array) -> bool:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
		if not track.clear_of_road(Vector3(point.x,0,point.y),track.half_width+12.0): return true
	for k in range(track.building_rects.size()):
		if not track.building_rects[k].intersects(bounds): continue
		if not Geometry2D.intersect_polygons(outline,track.building_outlines[k]).is_empty(): return true
	return false

# Builds one stand into st. rise, when above zero, sets the height of the back row over the front.
static func stand(track, st: SurfaceTool, outline: PackedVector2Array, covered: bool, rise := 0.0) -> bool:
	if outline.size()<3 or blocked(track,outline): return false
	var reach := PackedFloat32Array()
	var nearest := INF
	var farthest := 0.0
	var facing := 0
	for point in outline:
		var road := nearest_road(track,point)
		reach.append(road.x)
		if road.x<nearest:
			nearest = road.x
			facing = int(road.y)
		farthest = maxf(farthest,road.x)
	var depth := clampf(farthest-nearest,4.0,MOST_DEPTH)
	if rise<=0.0: rise = minf(14.0,depth*0.5)
	var centres: PackedVector3Array = track.centres
	var ahead := centres[mini(facing+1,centres.size()-1)]-centres[maxi(facing-1,0)]
	var along := Vector2(ahead.x,ahead.z).normalized()
	var base := -INF
	var feet := PackedFloat32Array()
	for point in outline:
		var floor_y: float = track.forest_floor(Vector3(point.x,0,point.y)).y
		feet.append(floor_y-1.5)
		base = maxf(base,floor_y)
	var tops: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var shares := PackedFloat32Array()
	for i in range(outline.size()):
		var share := clampf((reach[i]-nearest)/depth,0.0,1.0)
		shares.append(share)
		tops.append(Vector3(outline[i].x,base+2.2+rise*share,outline[i].y))
		uvs.append(Vector2(outline[i].dot(along)/TEXTURE_LENGTH,1.0-0.875*share))
	var corners := Geometry2D.triangulate_polygon(outline)
	if corners.is_empty(): return false
	for k in range(0,corners.size(),3):
		var a := corners[k]
		var b := corners[k+1]
		var c := corners[k+2]
		triangle(st,[tops[a],tops[b],tops[c]],[uvs[a],uvs[b],uvs[c]],Color.WHITE)
	var roof_y := base+2.2+rise+ROOF_GAP
	for i in range(outline.size()):
		var j := (i+1)%outline.size()
		var front := shares[i]<0.15 and shares[j]<0.15
		wall(st,tops[i],tops[j],feet[i],feet[j],FASCIA if front else WALL)
		if covered:
			# Steel columns at the back corners hold the roof.
			if shares[i]>0.6:
				var post := tops[i]
				wall(st,Vector3(post.x,roof_y,post.z),Vector3(post.x+0.3,roof_y,post.z+0.3),post.y,post.y,WALL)
	if covered:
		for k in range(0,corners.size(),3):
			var roof: Array[Vector3] = []
			for n in range(3):
				var p := tops[corners[k+n]]
				roof.append(Vector3(p.x,roof_y,p.z))
			triangle(st,roof,[SOLID,SOLID,SOLID],ROOF)
		for i in range(outline.size()):
			var j := (i+1)%outline.size()
			if shares[i]<0.15 and shares[j]<0.15:
				var a := Vector3(tops[i].x,roof_y,tops[i].z)
				var b := Vector3(tops[j].x,roof_y,tops[j].z)
				wall(st,a,b,roof_y-0.9,roof_y-0.9,FASCIA)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	track.building_outlines.append(outline)
	track.building_rects.append(bounds)
	track.taken_ground.append(bounds)
	var middle := centres[facing].lerp(Vector3(bounds.get_center().x,centres[facing].y,bounds.get_center().y),0.5)
	track.crowd_spots.append(middle+Vector3.UP*4.0)
	return true

# mapped: [name, covered, outline in plan metres]; sites: [name, from, to, side, lane, depth,
# rise, covered] with stations in metres from the start line. Returns the names built.
static func build(track, mapped: Array, sites: Array) -> PackedStringArray:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(crowd_material())
	var built := PackedStringArray()
	for item: Array in sites:
		var outline := site_outline(track,track.LINE+float(item[1]),track.LINE+float(item[2]),item[3],item[4],item[5])
		if stand(track,st,outline,item[7],item[6]): built.append(item[0])
	for item: Array in mapped:
		var coords: Array = item[2]
		var outline := PackedVector2Array()
		for i in range(0,coords.size(),2): outline.append(Vector2(coords[i],coords[i+1])*track.plan_scale)
		if stand(track,st,outline,item[1]): built.append(item[0])
	var mesh := MeshInstance3D.new()
	mesh.name = "MappedStands"
	mesh.mesh = st.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add_child(mesh)
	return built
