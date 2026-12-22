extends RefCounted

# The mapped tribunes share one small mipmapped crowd atlas. The top strip
# stays white for the concrete, fascia and roof on the same mesh.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const SHIRTS := [0xe76a22ff,0xf68023ff,0xce4622ff,0x202941ff,0x324666ff,
	0xb52427ff,0xe7e3daff,0x292630ff,0x52697bff]
const WALL := Color("#727781")
const STEEL := Color("#c7cdd1")
const FASCIA := Color("#233149")
const SOLID := Vector2(0.5,0.05)

static func crowd_texture() -> ImageTexture:
	var img := Image.create(768,768,false,Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	img.fill_rect(Rect2i(0,96,768,672),Color("#282731"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1970
	var palette := []
	for tint in SHIRTS: palette.append(Color.hex(tint))
	for row in 28:
		for col in 64:
			var x := col*12
			var y := 96+row*24
			if col%32<2:
				img.fill_rect(Rect2i(x,y,12,22),WALL)
				continue
			Tribune.draw_fan(img,rng,x,y,FASCIA,palette,0.91+0.06*sin(floorf(col/8.0)+row*0.18))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, seats := false) -> void:
	var normal := (b-a).cross(d-a).normalized()
	var corners := [a,b,c,d]
	var uv := [Vector2(0,1),Vector2(1,1),Vector2(1,0.125),Vector2(0,0.125)]
	for i in [0,2,1,0,3,2]:
		st.set_color(tint)
		st.set_normal(normal)
		st.set_uv(uv[i] if seats else SOLID)
		st.add_vertex(corners[i])

static func front_height(track, point: Vector3, rear: Vector3, rise: float) -> float:
	return maxf(track.forest_floor(point).y+2.8,track.forest_floor(point+rear).y+1.5-rise)

# Each bank follows the long axis of its surveyed sections. The right-hand
# normal points away from the spectators' view towards the back row.
const AXES := {
	"StartZiel": Vector2.UP, "Steiermark": Vector2.UP,
	"RedBull": Vector2(1,-0.315), "Nord": Vector2.LEFT,
	"Ost": Vector2(-1,-0.17), "T10": Vector2(-1,-0.16),
	"Mitte": Vector2(-1,0.435), "T3": Vector2(-0.16,1),
	"T8": Vector2(-0.16,1), "Schonberg": Vector2(-0.264,1)
}
# The two stands with a roof.
const COVERED := ["StartZiel","Nord"]
# A bank is heard from its middle, and a long one every this many metres.
const SOUND_SPACING := 140.0

static func bank_at(centre: Vector2) -> String:
	if centre.x<0 and centre.y<400: return "Steiermark" if centre.y < -245 else "StartZiel"
	if centre.x>900: return "T3"
	if centre.x>700: return "Schonberg"
	if centre.y < -350: return "RedBull"
	if centre.y < -120: return "Mitte"
	if centre.y < 100: return "T8"
	if centre.x>500: return "Nord"
	return "Ost" if centre.x>125 else "T10"

static func build(track, footprints: Array) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = crowd_texture()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sections := {}
	var heard := {}
	for item: Array in footprints:
		if item[2] not in [2,3]: continue
		var coords: Array = item[3]
		var outline := PackedVector2Array()
		for i in range(0,coords.size(),2):
			outline.append(Vector2(coords[i],coords[i+1])*track.plan_scale)
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for point in outline: bounds = bounds.expand(point)
		track.building_outlines.append(outline)
		track.building_rects.append(bounds)
		var group := bank_at(bounds.get_center()/track.plan_scale)
		var covered := COVERED.has(group)
		if not sections.has(group):
			var fresh := SurfaceTool.new()
			fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
			fresh.set_material(mat)
			sections[group] = fresh
		# Project the irregular survey outlines onto the long axis of each bank.
		var along: Vector2 = AXES[group].normalized()
		var back := Vector2(along.y,-along.x)
		var rect := Rect2(Vector2(outline[0].dot(along),outline[0].dot(back)),Vector2.ZERO)
		for point in outline:
			rect = rect.expand(Vector2(point.dot(along),point.dot(back)))
		var depth := minf(rect.size.y,16.0 if group=="StartZiel" else 27.0)
		var front := along*rect.position.x+back*rect.position.y
		var a := Vector3(front.x,0,front.y)
		var b := a+Vector3(along.x,0,along.y)*rect.size.x
		var rise := Vector3.UP*minf(12.0,depth*0.51)
		var rear := Vector3(back.x,0,back.y)*depth
		a.y = front_height(track,a,rear,rise.y)
		b.y = front_height(track,b,rear,rise.y)
		var st: SurfaceTool = sections[group]
		var c := b+rear+rise
		var d := a+rear+rise
		var down := Vector3.DOWN*7.0
		var middle := (a+c)*0.5
		if not heard.has(group): heard[group] = []
		if heard[group].all(func(spot: Vector3): return spot.distance_to(middle)>SOUND_SPACING):
			heard[group].append(middle)
			track.crowd_spots.append(middle)
		quad(st,a,b,c,d,Color("#d3d6db") if covered else Color("#efebe3"),true)
		Tribune.aisles(st,a,b,c,d,0.0,1.0)
		quad(st,a+down,b+down,b,a,FASCIA)
		quad(st,c,d,a+rear+down,b+rear+down,WALL)
		quad(st,a,d,a+rear+down,a+down,WALL)
		quad(st,c,b,b+down,b+rear+down,WALL)
		if covered:
			var lip := rise+Vector3.UP*4.5-rear*0.12
			var beam := Vector3.UP*3.0
			quad(st,a+lip,b+lip,c+beam,d+beam,STEEL)
			quad(st,a+lip-Vector3.UP,b+lip-Vector3.UP,b+lip,a+lip,STEEL)
			quad(st,d,c,c+beam,d+beam,FASCIA)
			var soffit := Vector3.UP*0.46
			quad(st,a+lip-soffit,b+lip-soffit,c+beam-soffit,d+beam-soffit,WALL)
			var bays := maxi(1,ceili(rect.size.x/9.0))
			for k in bays:
				var t := (k+0.5)/bays
				var post := d.lerp(c,t)
				var tip := a.lerp(b,t)+lip
				var joint := (post+beam).lerp(tip,0.46)
				quad(st,post,joint,joint-Vector3.UP*0.25,post-Vector3.UP*0.25,STEEL)
				quad(st,post+beam,tip,tip-Vector3.UP*0.68,post+beam-Vector3.UP*0.68,WALL)
	for group: String in sections:
		var stand := MeshInstance3D.new()
		stand.name = group
		stand.mesh = sections[group].commit()
		stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		track.scenery.add_child(stand)
