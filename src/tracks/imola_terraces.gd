extends RefCounted

# The large uncovered spectator banks use a single strip of seating per
# site. The aisles and spectators are baked once, not drawn as instances.
const SHIRTS := [0xcc2722ff,0x981d21ff,0xe9362aff,0xb31e1cff,0xedca48ff,
	0x1d2c44ff,0xf4f1eaff,0x303743ff,0x3668a1ff]

static func crowd_material() -> StandardMaterial3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1980
	var img := Image.create(256,128,false,Image.FORMAT_RGB8)
	img.fill(Color("#31323a"))
	for row in 16:
		for col in 64:
			var x := 4*col
			var y := 8*row
			if col%32<2:
				img.fill_rect(Rect2i(x,y,4,7),Color("#bab2a0"))
				continue
			var shirt := Color.hex(SHIRTS[rng.randi_range(0,SHIRTS.size()-1)])
			img.fill_rect(Rect2i(x,y+2,4,5),shirt.darkened(rng.randf_range(0.0,0.3)))
			img.fill_rect(Rect2i(x+1,y,2,3),Color("#dca67e").darkened(rng.randf_range(0.0,0.48)))
	# Reserve a plain strip for the concrete base.
	img.fill_rect(Rect2i(0,0,256,8),Color("#928e88"))
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func panel(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: float = 0, v: float = 0) -> void:
	var normal := (b-a).cross(d-a).normalized()
	if normal.y<0: normal = -normal
	var points := [a,b,c,d]
	var uv := [Vector2(u,1),Vector2(v,1),Vector2(v,0.063),Vector2(u,0.063)]
	for i in [0,2,1,0,3,2]:
		st.set_normal(normal)
		st.set_uv(uv[i] if v>u else Vector2(0.5,0.03))
		st.add_vertex(points[i])

static func bank(track, mat: Material, label: String, start: float, end: float, lane: float, depth: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var steps := ceili((end-start)/8.0)
	var previous_front := Vector3.ZERO
	var previous_back := Vector3.ZERO
	var outline := PackedVector2Array()
	var u := 0.0
	for i in range(steps+1):
		var s := lerpf(start,end,float(i)/steps)
		var front: Vector3 = track.verge_floor(s,lane)+Vector3.UP*1.6
		var back: Vector3 = track.verge_floor(s,lane+signf(lane)*depth)
		back.y = maxf(front.y+depth*0.48,back.y+1.2)
		# Reserve the full viewing corridor, including the gap to the fence.
		outline.append(track.flat(track.road(s,signf(lane)*(track.BARRIER+3.0))))
		outline.insert(0,track.flat(back))
		var bottom := Vector3.DOWN*5.0
		if i==0 or i==steps:
			panel(st,front,back,back+bottom-Vector3.UP*(back.y-front.y),front+bottom)
		if i>0:
			var next := u+front.distance_to(previous_front)/40.0
			panel(st,previous_front,front,back,previous_back,u,next)
			panel(st,previous_front+bottom,front+bottom,front,previous_front)
			var base := Vector3(back.x,front.y-5.0,back.z)
			var last := Vector3(previous_back.x,previous_front.y-5.0,previous_back.z)
			panel(st,previous_back,back,base,last)
			u = next
		previous_front = front
		previous_back = back
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = st.commit()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add_child(item)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	track.building_outlines.append(outline)
	track.building_rects.append(bounds)
	track.taken_ground.append(bounds)
	track.crowd_spots.append(track.verge_floor((start+end)*0.5,lane)+Vector3.UP*4)
