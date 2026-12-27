extends RefCounted

# What covers the ground round a circuit: car parks, concrete, roads, water, pitches and lawns, drawn
# from a list of areas (a *_ground.gd script's COVER) into one picture over the whole terrain. The
# ground shader reads its colours there, so it adds no meshes or draw calls, and the scenery asks
# kind_at() before it plants a tree or stands a house. Water also lowers the terrain, and gets a
# surface of its own.
enum {OPEN, ASPHALT, CONCRETE, SAND, GRASS, WATER, PITCH, GRAVEL, EARTH, WOOD}
# Metres across a pixel of the picture.
const CELL := 2.0
# The bank's slope beside the water, how far below its surface the bed lies and how far the surface
# lies below the lowest ground along its edge, in metres.
const BANK_SLOPE := 0.32
const BED := 2.2
const FREEBOARD := 0.7
# How far from the water's edge its banks reach at most.
const BANK_REACH := 26.0

var colours := {ASPHALT: Color("#77787c"),CONCRETE: Color("#aaa69c"),SAND: Color("#cdb98f"),GRASS: Color("#7f9556"),
	WATER: Color("#3d5b59"),PITCH: Color("#5c8f49"),GRAVEL: Color("#a39b8d"),EARTH: Color("#a4926f"),WOOD: Color("#56693f")}
var origin := Vector2.ZERO
var columns := 0
var rows := 0
var kinds := PackedByteArray()
var texture: ImageTexture
# Each water area's outline in game metres, and its surface's height once the terrain is known.
var waters: Array[PackedVector2Array] = []
var levels := PackedFloat32Array()

func _init(from: Vector2, extent: Vector2, scale: float, cover: Array, tints: Dictionary, grass: Color) -> void:
	origin = from
	columns = ceili(extent.x/CELL)
	rows = ceili(extent.y/CELL)
	colours.merge(tints,true)
	var picture := Image.create(columns,rows,false,Image.FORMAT_RGBA8)
	# Clear pixels hold the grass's colour, so a filtered edge does not darken.
	picture.fill(Color(grass,0.0))
	var kind_picture := Image.create(columns,rows,false,Image.FORMAT_L8)
	for item: Array in cover:
		var points := PackedVector2Array()
		var flat_points: Array = item[2]
		for i in range(0,flat_points.size(),2): points.append(Vector2(flat_points[i],flat_points[i+1])*scale)
		var width: float = item[1]*scale
		var kind: int = item[0]
		if width<=0.0:
			fill(picture,kind_picture,points,kind)
			if kind==WATER: waters.append(points)
			continue
		for i in range(points.size()-1):
			var along := (points[i+1]-points[i]).normalized()
			var side := Vector2(-along.y,along.x)*width*0.5
			# Each piece runs a little past its ends, which closes the gaps on the outside of a bend.
			var past := along*width*0.25
			fill(picture,kind_picture,PackedVector2Array([points[i]-past+side,points[i+1]+past+side,points[i+1]+past-side,points[i]-past-side]),kind)
		if kind==WATER: waters.append_array(Geometry2D.offset_polyline(points,width*0.5,Geometry2D.JOIN_MITER,Geometry2D.END_BUTT))
	kinds = kind_picture.get_data()
	picture.generate_mipmaps()
	texture = ImageTexture.create_from_image(picture)

# Fills an outline row by row, from the points where each row's middle crosses it.
func fill(picture: Image, kind_picture: Image, outline: PackedVector2Array, kind: int) -> void:
	var colour: Color = colours[kind]
	var tone := Color8(kind,kind,kind)
	var low := INF
	var high := -INF
	for point in outline:
		low = minf(low,point.y)
		high = maxf(high,point.y)
	var count := outline.size()
	for row in range(maxi(0,ceili((low-origin.y)/CELL-0.5)),mini(rows-1,floori((high-origin.y)/CELL-0.5))+1):
		var y := origin.y+(row+0.5)*CELL
		var crossings := PackedFloat32Array()
		for i in range(count):
			var a := outline[i]
			var b := outline[(i+1)%count]
			if (a.y<=y)!=(b.y<=y): crossings.append(a.x+(b.x-a.x)*(y-a.y)/(b.y-a.y))
		crossings.sort()
		for k in range(0,crossings.size()-1,2):
			var first := maxi(0,ceili((crossings[k]-origin.x)/CELL-0.5))
			var last := mini(columns-1,floori((crossings[k+1]-origin.x)/CELL-0.5))
			if last<first: continue
			var span := Rect2i(first,row,last-first+1,1)
			picture.fill_rect(span,colour)
			kind_picture.fill_rect(span,tone)

func kind_at(at: Vector2) -> int:
	var x := floori((at.x-origin.x)/CELL)
	var y := floori((at.y-origin.y)/CELL)
	if x<0 or y<0 or x>=columns or y>=rows: return OPEN
	return kinds[y*columns+x]

# Whether trees, tents and houses may stand here.
func is_open(at: Vector2) -> bool:
	return kind_at(at) in [OPEN,GRASS,EARTH,WOOD,SAND]

func paint(material: ShaderMaterial) -> void:
	material.set_shader_parameter("cover_map",texture)
	material.set_shader_parameter("cover_bounds",Vector4(origin.x,origin.y,1.0/(columns*CELL),1.0/(rows*CELL)))

# Cuts the water into the terrain. Along each outline the ground comes down to the water's surface
# exactly at its edge, so the shore is as smooth as the outline and not as coarse as the grid.
func dig(track) -> void:
	var spacing: float = track.grid_spacing
	levels.resize(waters.size())
	for k in range(waters.size()):
		var outline := waters[k]
		var level := INF
		var bounds := Rect2(outline[0],Vector2.ZERO)
		for i in range(outline.size()):
			var a := outline[i]
			var b := outline[(i+1)%outline.size()]
			bounds = bounds.expand(a)
			for step in range(ceili(a.distance_to(b)/20.0)+1):
				var at := a.lerp(b,step/(ceilf(a.distance_to(b)/20.0)+1.0))
				level = minf(level,track.forest_floor(Vector3(at.x,0,at.y)).y)
		level -= FREEBOARD
		levels[k] = level
		var near := bounds.grow(BANK_REACH)
		var first: Vector2 = ((near.position-track.hill_origin)/spacing).ceil()
		var last: Vector2 = ((near.end-track.hill_origin)/spacing).floor()
		for z in range(maxi(0,int(first.y)),mini(track.hill_rows-1,int(last.y))+1):
			for x in range(maxi(0,int(first.x)),mini(track.hill_columns-1,int(last.x))+1):
				var at: Vector2 = track.hill_origin+Vector2(x,z)*spacing
				var distance := INF
				for i in range(outline.size()):
					distance = minf(distance,at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,outline[i],outline[(i+1)%outline.size()])))
				distance = sqrt(distance)
				var index: int = z*track.hill_columns+x
				if Geometry2D.is_point_in_polygon(at,outline): track.hill_heights[index] = level-minf(BED,distance*BANK_SLOPE)
				elif distance<BANK_REACH: track.hill_heights[index] = minf(track.hill_heights[index],level+distance*BANK_SLOPE)

# The water's surfaces, as one mesh reaching a little under the banks.
func build_water(track) -> void:
	if waters.is_empty(): return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	for k in range(waters.size()):
		for outline in Geometry2D.offset_polygon(waters[k],3.0):
			var triangles := Geometry2D.triangulate_polygon(outline)
			for index in triangles: surface.add_vertex(Vector3(outline[index].x,levels[k],outline[index].y))
	var item := MeshInstance3D.new()
	item.name = "Water"
	item.mesh = surface.commit()
	item.material_override = track.water_material(colours[WATER])
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.add_child(item)
