extends RefCounted

# Pictures painted on run-off areas. Each shape is [colour, layer, [x, z, ...]] in game metres on
# the plan. A shape is cut along the strips the run-off is drawn from, so it lies flat on them, and
# a higher layer lies over a lower one.
const LIFT := 0.013
const LAYER := 0.004

# spans: [from, to (metres past the line), side] for a surveyed run-off (track.gd runoff_zones), with
# [near lane, far lane] added for ground elsewhere.
static func build(track, label: String, spans: Array, shapes: Array) -> void:
	var outlines: Array[PackedVector2Array] = []
	var bounds: Array[Rect2] = []
	for shape: Array in shapes:
		var outline := PackedVector2Array()
		var flat: Array = shape[2]
		for i in range(0,flat.size(),2): outline.append(Vector2(flat[i],flat[i+1]))
		var rect := Rect2(outline[0],Vector2.ZERO)
		for point in outline: rect = rect.expand(point)
		outlines.append(outline)
		bounds.append(rect)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	var step: float = track.STEP
	var drawn := false
	for span: Array in spans:
		var side: float = span[2]
		for k in range(floori(span[0]/step),ceili(span[1]/step)):
			var s := fposmod(roundi(track.LINE/step)*step+k*step,track.length_m)
			var near := lanes(track,s,side,span,false)
			var far := lanes(track,s,side,span,true)
			for j in range(near.size()-1):
				if near[j+1]-near[j]<0.001 and far[j+1]-far[j]<0.001: continue
				var a: Vector3 = track.verge_floor(s,side*near[j])
				var b: Vector3 = track.verge_floor(s,side*near[j+1])
				var c: Vector3 = track.verge_floor(s+step,side*far[j])
				var d: Vector3 = track.verge_floor(s+step,side*far[j+1])
				for face: Array in [[a,b,c],[b,d,c]]:
					if cut(surface,face,shapes,outlines,bounds): drawn = true
	if not drawn: return
	var item := MeshInstance3D.new()
	item.name = label
	surface.index()
	item.mesh = surface.commit()
	item.material_override = track.material(Color.WHITE)
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.add_child(item)

# The lanes that part the run-off's strips at one end of a road segment, from the kerb outwards.
static func lanes(track, s: float, side: float, span: Array, end: bool) -> PackedFloat32Array:
	if span.size()>3: return PackedFloat32Array([span[3],span[4]])
	var cell = track.boundaries.at(s,side)
	var ends: Vector4 = cell.next_ends if end else cell.ends
	var inner: float = track.edge_at(s+(track.STEP if end else 0.0),side)+(cell.next_width if end else cell.width)
	var list := PackedFloat32Array([inner,maxf(inner,minf(track.bank_reach,ends[3]))])
	for i in range(4): list.append(maxf(list[1],ends[i]))
	return list

static func cut(surface: SurfaceTool, face: Array, shapes: Array, outlines: Array[PackedVector2Array], bounds: Array[Rect2]) -> bool:
	var a: Vector3 = face[0]
	var across: Vector3 = face[1]-a
	var along: Vector3 = face[2]-a
	var area := across.x*along.z-across.z*along.x
	if absf(area)<0.002: return false
	var triangle := PackedVector2Array([Vector2(a.x,a.z),Vector2(a.x+across.x,a.z+across.z),Vector2(a.x+along.x,a.z+along.z)])
	var box := Rect2(triangle[0],Vector2.ZERO).expand(triangle[1]).expand(triangle[2])
	var drawn := false
	for k in range(shapes.size()):
		if not bounds[k].intersects(box): continue
		for piece in Geometry2D.intersect_polygons(triangle,outlines[k]):
			var corners := Geometry2D.triangulate_polygon(piece)
			surface.set_color(Color(shapes[k][0]))
			for index in corners:
				var at := piece[index]-triangle[0]
				var u := (at.x*along.z-at.y*along.x)/area
				var v := (across.x*at.y-across.z*at.x)/area
				surface.add_vertex(Vector3(piece[index].x,a.y+across.y*u+along.y*v+LIFT+LAYER*shapes[k][1],piece[index].y))
				drawn = true
	return drawn
