extends RefCounted

# Art direction, not survey measurements. The inset is a fraction of the lap.
# Main mix, inset mix, inset start and span, peak joint rise in millimetres.
enum { FRESH, WEATHERED, STREET, COARSE, SMOOTH, CONCRETE, REPAIRED }
const SURFACES := {
	"monza":[FRESH,WEATHERED,0.52,0.16,7],
	"spa":[COARSE,FRESH,0.08,0.24,10],
	"suzuka":[COARSE,SMOOTH,0.48,0.12,8],
	"imola":[WEATHERED,REPAIRED,0.37,0.15,11],
	"interlagos":[REPAIRED,FRESH,0.69,0.19,14],
	"silverstone":[SMOOTH,COARSE,0.61,0.18,7],
	"monaco":[STREET,REPAIRED,0.43,0.22,14],
	"zandvoort":[FRESH,COARSE,0.26,0.21,8],
	"mexico":[SMOOTH,WEATHERED,0.75,0.14,10],
	"bahrain":[COARSE,REPAIRED,0.41,0.11,8],
	"jeddah":[SMOOTH,STREET,0.18,0.24,7],
	"spielberg":[SMOOTH,FRESH,0.51,0.23,8],
	"austin":[REPAIRED,SMOOTH,0.07,0.25,15],
	"hungaroring":[WEATHERED,SMOOTH,0.11,0.22,9],
	"barcelona":[SMOOTH,COARSE,0.63,0.19,6],
	"montreal":[STREET,FRESH,0.59,0.28,12],
	"melbourne":[STREET,SMOOTH,0.26,0.33,10],
	"las_vegas":[STREET,FRESH,0.54,0.31,12],
	"baku":[STREET,REPAIRED,0.32,0.21,13],
	"singapore":[STREET,CONCRETE,0.42,0.024,15],
	"abu_dhabi":[SMOOTH,FRESH,0.31,0.22,6],
	"shanghai":[FRESH,SMOOTH,0.48,0.27,7],
	"portimao":[COARSE,WEATHERED,0.22,0.15,9],
	"sepang":[WEATHERED,COARSE,0.58,0.26,10],
	"miami":[FRESH,STREET,0.45,0.27,8],
}
const BRIGHTNESS := [0.84,1.16,1.07,1.03,0.96,1.34,1.06]
const WEAR := [0.12,0.85,0.73,0.46,0.32,0.54,0.96]
var lift := PackedFloat32Array()
var mix_at := PackedByteArray()
var texture: ImageTexture
var seed_offset: float
var trees := {}
var spans: Array[Vector2] = []

func _init(course) -> void:
	var spec: Array = SURFACES[course.circuit_id]
	var n: int = course.centres.size()-1
	seed_offset = float(hash(course.circuit_id)%997)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(course.circuit_id)
	var first := roundi(n*spec[2])
	var last := first+roundi(n*spec[3])
	lift.resize(n+1)
	mix_at.resize(n)
	# Broad settlement and raised joints use the existing two-metre collision
	# vertices. Keep the lap seam and starting grid clear of discontinuities.
	var joints := [first,last]
	var j := rng.randi_range(90,140)
	while j<n-60:
		joints.append(j)
		j += rng.randi_range(65,155)
	for joint: int in joints:
		var radius := rng.randi_range(2,4)
		var height: float = spec[4]*0.001*rng.randf_range(0.62,1.0)
		if joint!=first and joint!=last and rng.randf()<0.5: height *= -1.0
		for k in range(-radius+1,radius):
			lift[joint+k] = height*(0.5+0.5*cos(PI*k/radius))
	if course.circuit_id=="interlagos":
		# Settled pavement before Descida do Lago and on the climb from
		# Junção. The same millimetre offsets feed the tyre and road meshes.
		for section: Vector2 in [Vector2(course.bends[2].x-156,145),Vector2(course.bends[8].y+52,265)]:
			for i in range(ceili(section.x/course.STEP),floori((section.x+section.y)/course.STEP)):
				var d: float = i*course.STEP-section.x
				var fade := sin(PI*d/section.y)
				lift[i] += fade*fade*(0.008*sin(d*0.28)+0.005*sin(d*0.44))
	# A segment can have joints at both ends. Encode each independently
	# at half strength for maintenance cuts and full strength for new paving.
	var cuts := PackedFloat32Array()
	cuts.resize(n+1)
	for joint: int in joints:
		if joint>0 and joint<n:
			cuts[joint] = 1.0 if joint==first or joint==last else 0.5
	var data := Image.create(2,n,false,Image.FORMAT_RGBA8)
	for i in range(n):
		var kind: int = spec[1] if i>=first and i<last else spec[0]
		mix_at[i] = kind
		data.set_pixel(1,i,Color(cuts[i],cuts[i+1],0,1))
		var edge: Vector2 = course.profile_edges.edges[i]
		data.set_pixel(0,i,Color(-edge.x/16.0,edge.y/16.0,kind/6.0,absf(lift[i])*50.0))
	texture = ImageTexture.create_from_image(data)

func tint(base: Color, i: int) -> Color:
	var brightness: float = BRIGHTNESS[mix_at[i]]
	return Color(base.r*brightness,base.g*brightness,base.b*brightness)

func stripe(i: int, chalk: Color, asphalt: Color) -> Color:
	var wear: float = WEAR[mix_at[i]]
	var age := 0.5+0.5*sin(floorf(i/29.0)*17.1+seed_offset)
	return chalk.lerp(asphalt,0.04+wear*age*0.38)

# Store only coarse canopy occupancy. Sample once when building the water map.
func canopy(at: Vector2, height: float) -> void:
	if height>=6.0: trees[Vector2i((at/12.0).floor())] = true

func shade(course, s: float, side: float) -> float:
	var cover: float = course.tunnel_cover(s)
	for span in spans:
		var gap := absf(wrapf(s-span.x,-course.length_m*0.5,course.length_m*0.5))
		cover = maxf(cover,1.0-smoothstep(span.y,span.y+6.0,gap))
	if not trees.is_empty():
		for lane: float in [16.0,25.0]:
			var p: Vector3 = course.road(s,side*lane)
			if trees.has(Vector2i((Vector2(p.x,p.z)/12.0).floor())): return maxf(cover,0.65)
	return cover
