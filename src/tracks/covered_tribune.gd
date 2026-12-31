extends RefCounted

# Long permanent stands. Each site has one surface, including the front
# wall, tiers, access gallery and canopy. All positions are track-local.
const CONCRETE := Color("#858b90")
const GLASS := Color("#25303c")
const LIGHT := Color("#d6dce0")
const UP := Vector3.UP
var mat := StandardMaterial3D.new()

# Race day sells out: the share of seats taken.
const TURNOUT := 0.97

static var _atlas_cache := {}

func _init(accent: Color) -> void:
	var cache_key := accent.to_rgba32()
	if not _atlas_cache.has(cache_key):
		var rng := RandomNumberGenerator.new()
		rng.seed = cache_key
		var colours := [accent,accent,Color("#262833"),Color("#284975"),Color("#d9dce2"),
			Color("#b32925"),Color("#e97929"),Color("#424651"),Color("#007f82"),Color("#edbc4b"),Color("#96bfd0")]
		var image := Image.create(768,480,false,Image.FORMAT_RGB8)
		# One crowd member occupies 12 by 24 pixels. A white strip supplies
		# the solid panels in the same atlas. Rows run from back to front.
		image.fill(Color.WHITE)
		image.fill_rect(Rect2i(0,96,768,384),Color("#242d34"))
		for row in 16:
			for col in 64:
				var x := col*12
				var y := 96+row*24
				if col%32<2:
					image.fill_rect(Rect2i(x,y,12,22),CONCRETE)
					continue
				draw_fan(image,rng,x,y,accent,colours,TURNOUT)
		image.generate_mipmaps()
		_atlas_cache[cache_key] = ImageTexture.create_from_image(image)
	mat.albedo_texture = _atlas_cache[cache_key]
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true

static func draw_fan(image: Image,rng: RandomNumberGenerator,x: int,y: int,seat: Color,colours: Array,turnout: float) -> void:
	image.fill_rect(Rect2i(x+1,y+9,10,12),seat.darkened(0.46))
	image.fill_rect(Rect2i(x+1,y+9,10,2),seat.darkened(0.23))
	if rng.randf()>turnout: return
	var shirt: Color = colours[rng.randi_range(0,colours.size()-1)].darkened(rng.randf_range(0.04,0.36))
	var skin := Color("#efb897").darkened(rng.randf_range(0,0.55))
	var cap := shirt if rng.randf()<0.34 else Color("#3c2e27").lightened(rng.randf_range(0,0.24))
	var top := y+rng.randi_range(1,5)
	var head := x+rng.randi_range(3,5)
	image.fill_rect(Rect2i(head,top+1,4,5),skin)
	image.fill_rect(Rect2i(head,top,4,2),cap)
	image.fill_rect(Rect2i(x+2,top+6,8,10),shirt)
	image.fill_rect(Rect2i(x+1,top+7,10,4),shirt)
	image.fill_rect(Rect2i(x+2,top+13,8,3),shirt.darkened(0.24))
	image.fill_rect(Rect2i(x+1,top+11,2,4),skin.darkened(0.15))
	image.fill_rect(Rect2i(x+9,top+11,2,4),skin.darkened(0.15))
	if rng.randf()<0.22: image.fill_rect(Rect2i(x+3,top+9,6,2),Color("#c6cbca"))

static func panel(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, u := 0.0, v := 0.0) -> void:
	var normal := (b-a).cross(d-a).normalized()
	# The vertex order must turn with the normal: the panels are drawn on both sides, and the light
	# falls on the back of one whose order runs the other way.
	var order := [0,2,1,0,3,2]
	if normal.y<0:
		normal = -normal
		order = [0,1,2,0,2,3]
	var points := [a,b,c,d]
	var uv := [Vector2(u,1),Vector2(v,1),Vector2(v,0.201),Vector2(u,0.201)]
	for i: int in order:
		st.set_color(tint)
		st.set_normal(normal)
		st.set_uv(uv[i] if v>u else Vector2(0.5,0.1))
		st.add_vertex(points[i])

# Align the raised steps with the two concrete aisles on the crowd atlas.
static func aisles(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,u: float,v: float) -> void:
	if v-u<0.0001: return
	for strip in range(floori(u*2),ceili(v*2)):
		var t0 := clampf((strip*0.5-u)/(v-u),0.0,1.0)
		var t1 := clampf((strip*0.5+0.03125-u)/(v-u),0.0,1.0)
		if t1<=t0: continue
		var left := a.lerp(b,t0)
		var right := a.lerp(b,t1)
		var run := d.lerp(c,t0)-left
		var other := d.lerp(c,t1)-right
		var steps := clampi(ceili(run.y/0.19),1,96)
		var lift := UP*(run.y/steps)
		for k in steps:
			var l := left+run*(float(k)/steps)+UP*0.02
			var r := right+other*(float(k)/steps)+UP*0.02
			panel(st,l,r,r+lift,l+lift,Color("#656a6b"))
			panel(st,l+lift,r+lift,r+other/steps,l+run/steps,Color("#c5c1ad"))
		panel(st,left+UP*0.96,left+run+UP*0.96,left+run+UP*1.04,left+UP*1.04,GLASS)
		for post in range(0,steps,8):
			var p := left+run*(float(post)/steps)
			panel(st,p,p+UP,p+UP+run.normalized()*0.08,p+run.normalized()*0.08,GLASS)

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
			aisles(st,last[3],c,d,last[4],u,v)
			if lower>0: aisles(st,last[1],a,b,last[2],u,v)
			panel(st,last[5]-UP*0.38,e-UP*0.38,row[7],last[7],Color("#818d95"))
			panel(st,last[4],d,d+UP*0.24,last[4]+UP*0.24,CONCRETE)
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
	st.index()
	item.mesh = st.commit()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add_child(item)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for p in outline: bounds = bounds.expand(p)
	track.building_rects.append(bounds)
	track.building_outlines.append(outline)
	track.taken_ground.append(bounds)
	track.crowd_spots.append(track.verge_floor((start+end)*0.5,lane)+UP*5.0)
