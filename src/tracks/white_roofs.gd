extends RefCounted

# White cloth roofs, tents and canopies of a circuit in one mesh, seen from both sides.
const CLOTH := Color("#f1f0ea")
var track
var surface := SurfaceTool.new()

func _init(course) -> void:
	track = course
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func face(a: Vector3, b: Vector3, c: Vector3, tint := CLOTH) -> void:
	# The front of a face, whose corners run clockwise, is its upper side.
	var normal := (c-a).cross(b-a).normalized()
	var corners := [a,b,c]
	if normal.y<0:
		normal = -normal
		corners = [a,c,b]
	for point: Vector3 in corners:
		surface.set_normal(normal)
		surface.set_color(tint)
		surface.add_vertex(point)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint := CLOTH) -> void:
	face(a,b,c,tint)
	face(a,c,d,tint)

# A roof from its eaves, an outline on the ground plane, up to one peak over their middle.
func pyramid(eaves: PackedVector2Array, low: float, high: float) -> void:
	var middle := Vector2.ZERO
	for point in eaves: middle += point/eaves.size()
	for k in range(eaves.size()):
		var a := eaves[k]
		var b := eaves[(k+1)%eaves.size()]
		face(Vector3(a.x,low,a.y),Vector3(b.x,low,b.y),Vector3(middle.x,high,middle.y))

# A stretched tent: its cloth hangs from a peak over the middle of the eaves, steep at the peak and
# flat at the edge, so its sides are hollow.
func hollow(eaves: Array[Vector3], peak: Vector3) -> void:
	var ring: Array[Vector3] = []
	for point in eaves:
		var at := point.lerp(peak,0.55)
		at.y = lerpf(point.y,peak.y,0.3)
		ring.append(at)
	for k in range(eaves.size()):
		var next := (k+1)%eaves.size()
		quad(eaves[k],eaves[next],ring[next],ring[k])
		face(ring[k],ring[next],peak)

# A thin post from foot to top, two crossed blades of cloth's material.
func post(foot: Vector3, top: Vector3, wide: float, tint := CLOTH) -> void:
	for blade: Vector3 in [Vector3.RIGHT*wide*0.5,Vector3.BACK*wide*0.5]:
		quad(foot-blade,foot+blade,top+blade,top-blade,tint)

# A round canopy held up by the mast through its middle, its cloth rising to the mast's head.
func round_canopy(at: Vector2, radius: float) -> void:
	const SIDES := 16
	var floor: float = track.forest_floor(Vector3(at.x,0,at.y)).y
	for k in range(SIDES):
		var a := at+Vector2.from_angle(TAU*k/SIDES)*radius
		var b := at+Vector2.from_angle(TAU*(k+1)/SIDES)*radius
		face(Vector3(a.x,floor+19.0,a.y),Vector3(b.x,floor+19.0,b.y),Vector3(at.x,floor+24.0,at.y))
	track.scenery.add_box(Vector3(0.9,27.0,0.9),Transform3D(Basis.IDENTITY,Vector3(at.x,floor+13.5,at.y)),track.material(Color.WHITE),
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,CLOTH)

# glow is the share of the light on the upper side that comes through the cloth.
func finish(label: String, glow := 0.0) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = surface.commit()
	var cloth: StandardMaterial3D = track.material(Color.WHITE)
	if glow>0.0:
		cloth = cloth.duplicate()
		cloth.backlight_enabled = true
		cloth.backlight = Color(glow,glow,glow)
	node.material_override = cloth
	track.add_child(node)
