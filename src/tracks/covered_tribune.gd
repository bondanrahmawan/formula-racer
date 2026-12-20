extends RefCounted

# Long permanent stands. Each site has one surface, including the front
# wall, tiers, access gallery and canopy. All positions are track-local.
const CONCRETE := Color("#858b90")
const GLASS := Color("#25303c")
const LIGHT := Color("#d6dce0")
const UP := Vector3.UP
var mat := StandardMaterial3D.new()

func _init(accent: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = accent.to_rgba32()
	var colours := [accent,accent,Color("#262833"),Color("#284975"),Color("#d9dce2"),
		Color("#b32925"),Color("#e97929"),Color("#424651")]
	var image := Image.create(256,160,false,Image.FORMAT_RGB8)
	# A white band at the top supplies the solid panels in the same atlas.
	image.fill(Color.WHITE)
	image.fill_rect(Rect2i(0,32,256,128),GLASS)
	for row in 16:
		for col in 64:
			var x := col*4
			var y := 32+row*8
			if col%32<2:
				image.fill_rect(Rect2i(x,y,4,7),CONCRETE)
				continue
			var turnout := 0.84+0.12*sin(floorf(col/8.0)*2.4+accent.h*TAU+row*0.15)
			if rng.randf()>turnout:
				image.fill_rect(Rect2i(x,y+3,4,4),accent.darkened(0.32))
				continue
			var shirt: Color = colours[rng.randi_range(0,colours.size()-1)]
			image.fill_rect(Rect2i(x,y+2,4,5),shirt.darkened(rng.randf_range(0,0.3)))
			image.fill_rect(Rect2i(x+1,y,2,3),Color("#d59c76").darkened(rng.randf_range(0,0.52)))
	image.generate_mipmaps()
	mat.albedo_texture = ImageTexture.create_from_image(image)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true

static func panel(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, u := 0.0, v := 0.0) -> void:
	var normal := (b-a).cross(d-a).normalized()
	if normal.y<0: normal = -normal
	var points := [a,b,c,d]
	var uv := [Vector2(u,1),Vector2(v,1),Vector2(v,0.201),Vector2(u,0.201)]
	for i in [0,2,1,0,3,2]:
		st.set_color(tint)
		st.set_normal(normal)
		st.set_uv(uv[i] if v>u else Vector2(0.5,0.1))
		st.add_vertex(points[i])

# Cross sections run from the track to the back of the stand. The roof
# shelters the upper deck, leaving the lower terrace open to the sky.
func build(track, label: String, start: float, end: float, lane: float, depth: float,
		lower: float, fascia: Color, overhang := 2.0, roof_relief := 0.0, front_height := 1.9) -> void:
	if track.venue!=null: fascia = fascia.lerp(track.venue.accent,0.20)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var count := ceili((end-start)/12.0)
	var first: Vector3 = track.verge_floor(start,lane)
	var finish: Vector3 = track.verge_floor(end,lane)
	var axis := (finish-first).slide(UP).normalized()
	var out := axis.cross(UP)*signf(lane)
	var last: Array[Vector3] = []
	var outline := PackedVector2Array()
	var u := 0.0
	for i in range(count+1):
		var s := lerpf(start,end,float(i)/count)
		var front: Vector3 = track.verge_floor(s,lane)
		var base := first.lerp(finish,float(i)/count)
		front = Vector3(base.x,maxf(front.y,track.forest_floor(base).y),base.z)
		var back: Vector3 = track.forest_floor(front+out*depth)
		outline.append(track.flat(front))
		outline.insert(0,track.flat(back))
		var a := front+UP*front_height
		var b := a+out*lower+UP*(lower*0.42)
		var c := b+UP*(2.4 if lower>0 else 0.0)
		var d := c+out*(depth-lower)+UP*((depth-lower)*0.54)
		d.y = maxf(d.y,back.y+2.0)
		var e := d+UP*3.0
		var lip := e-out*(depth-lower+overhang)+UP*1.6
		# Alternating high and low points of a tensioned fabric canopy.
		if roof_relief!=0 and i%2==1:
			lip += UP*roof_relief
			e -= UP*roof_relief*0.35
		var foot := minf(front.y,back.y)-3.0
		var row: Array[Vector3] = [Vector3(a.x,foot,a.z),a,b,c,d,e,lip,lip-UP*0.8,Vector3(d.x,foot,d.z)]
		if i==0 or i==count:
			var mid := Vector3(b.x,foot,b.z)
			if lower>0: panel(st,row[0],a,b,mid,CONCRETE)
			panel(st,mid,c,d,row[8],CONCRETE)
		if i>0:
			var v := u+a.distance_to(last[1])/42.0
			panel(st,last[0],row[0],a,last[1],CONCRETE)
			if lower>0:
				panel(st,last[1],a,b,last[2],Color.WHITE,u,v)
				panel(st,last[2],b,c,last[3],GLASS)
			panel(st,last[3],c,d,last[4],Color("#c3c6ca"),u,v)
			panel(st,last[4],d,e,last[5],GLASS)
			panel(st,last[5],e,lip,last[6],LIGHT)
			panel(st,last[6],lip,row[7],last[7],fascia)
			panel(st,last[8],row[8],d,last[4],CONCRETE)
			# Roof rib at each structural bay.
			panel(st,e,lip,row[7],e-UP*0.6,CONCRETE)
			var joint := e.lerp(lip,0.36)
			panel(st,d,joint,joint-UP*0.23,d-UP*0.28,fascia)
			u = v
		last = row
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = st.commit()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add_child(item)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for p in outline: bounds = bounds.expand(p)
	track.building_rects.append(bounds)
	track.building_outlines.append(outline)
	track.taken_ground.append(bounds)
	track.crowd_spots.append(track.verge_floor((start+end)*0.5,lane)+UP*5.0)
