extends RefCounted

# One small opaque, mipmapped atlas for signs mounted on the surveyed walls.
const LETTERS := {
	"A":[14,17,17,31,17,17,17], "B":[30,17,17,30,17,17,30],
	"C":[15,16,16,16,16,16,15], "D":[30,17,17,17,17,17,30],
	"E":[31,16,16,30,16,16,31], "G":[15,16,16,19,17,17,15],
	"I":[31,4,4,4,4,4,31], "L":[16,16,16,16,16,16,31],
	"M":[17,27,21,21,17,17,17], "N":[17,25,25,21,19,19,17],
	"O":[14,17,17,17,17,17,14], "P":[30,17,17,30,16,16,16],
	"R":[30,17,17,30,20,18,17], "S":[15,16,16,14,1,1,30],
	"T":[31,4,4,4,4,4,4], "V":[17,17,17,17,17,10,4],
	"W":[17,17,17,21,21,27,17], "X":[17,17,10,4,10,17,17],
	"Y":[17,17,10,4,4,4,4], "Z":[31,1,2,4,8,16,31]
}

# One-based indices in las_vegas_map, before consolidating the pit fragments.
const SIGNS := {111:"CAESARS",5:"PARIS",13:"ENCORE",14:"PALAZZO",15:"VENETIAN",
	136:"WYNN",207:"CAESARS",52:"BELLAGIO",17:"PARIS",123:"PALAZZO",257:"VENETIAN"}
var panels := SurfaceTool.new()
var atlas := Image.create(128,256,false,Image.FORMAT_RGB8)
var row := 0

func _init() -> void:
	panels.begin(Mesh.PRIMITIVE_TRIANGLES)
	atlas.fill(Color("#14182b"))

func mount(track, outline: PackedVector2Array, height: float, number: int) -> void:
	var title: String = SIGNS.get(number,"")
	if title.is_empty() or row>=16: return
	# Pick a long exterior face looking towards the approach to the resort.
	var target: Vector2 = track.flat(track.road(2950 if number in [13,14,123,136] else (4250 if number in [5,17,207,111,52] else 3490)))
	var best := 0.0
	var centre := Vector2.ZERO
	var axis := Vector2.ZERO
	var top := -INF
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		top = maxf(top,track.forest_floor(Vector3(a.x,0,a.y)).y+height)
		var mid := (a+b)*0.5
		var out := (b-a).orthogonal().normalized()
		var score := out.dot(mid.direction_to(target))*minf(65,a.distance_to(b))
		if score>best and a.distance_to(b)>25:
			centre = mid+out*0.4
			axis = (a-b).normalized()*minf(a.distance_to(b)*0.45,title.length()*3.5)
			best = score
	if best<=0: return
	var ink := Color("#ff5989") if title=="PARIS" else Color("#ffe4a5")
	var y := row*16
	for i in title.length():
		var glyph: Array = LETTERS[title[i]]
		for j in 7:
			for k in 5:
				if glyph[j] & (16>>k):
					atlas.set_pixel(64-title.length()*4+i*8+k,y+4+j,ink)
	var half := axis.length()*0.17
	var middle := Vector3(centre.x,top-half-1.1,centre.y)
	var side := Vector3(axis.x,0,axis.y)
	var u := float(title.length()*4+3)/128
	for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
		panels.set_uv(Vector2(0.5+corner.x*u,(y+7.5-corner.y*6.5)/256.0))
		panels.add_vertex(middle+side*corner.x+Vector3.UP*half*corner.y)
	row += 1

func finish(track) -> void:
	if row==0: return
	atlas.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(atlas)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var item := MeshInstance3D.new()
	item.name = "ResortSigns"
	item.mesh = panels.commit()
	item.material_override = mat
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add_child(item)
