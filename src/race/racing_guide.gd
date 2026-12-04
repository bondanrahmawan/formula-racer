extends MeshInstance3D

# A coloured line painted along the racing line: red where the speed plan brakes, yellow
# through the slow part of a bend, green where the car can accelerate. "Braking" shows only
# the red and yellow parts. It is drawn clearly near the car and fades out further ahead.
const Track := preload("res://src/tracks/track.gd")
const WIDTH := 0.42
const HEIGHT := 0.036
const BRAKE := Color(1.0,0.29,0.24,0.58)
const CORNER := Color(1.0,0.80,0.24,0.50)
const ACCELERATE := Color(0.25,0.82,0.42,0.34)
# Plan kinds per 2 m step: 0 accelerate, 1 corner, 2 brake.
var kinds := PackedByteArray()
var reached := PackedFloat32Array()

func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	# A minimum distance above the maximum reverses the fade: solid up close, gone far away.
	look.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	look.distance_fade_min_distance = 150.0
	look.distance_fade_max_distance = 45.0
	material_override = look

# Speeds the car reaches when it follows the plan: a forward pass with the car's measured
# acceleration, run twice so the start of the lap knows the speed carried over the line.
static func reached_speeds(track: Track, plan: PackedFloat32Array) -> PackedFloat32Array:
	var n := plan.size()
	var v := plan[0]
	var reached := PackedFloat32Array()
	reached.resize(n)
	for lap in range(2):
		for i in range(n):
			var drive := track.drive_accel(v,track.tail_at(i))-track.climb(i)
			v = minf(plan[i],sqrt(v*v+2.0*maxf(drive,0.0)*track.line_length[i]))
			reached[i] = v
	return reached

static func classify(track: Track, plan: PackedFloat32Array) -> PackedByteArray:
	return classify_speeds(track,reached_speeds(track,plan))

static func classify_speeds(track: Track, speeds: PackedFloat32Array) -> PackedByteArray:
	var n := speeds.size()
	var result := PackedByteArray()
	result.resize(n)
	for i in range(n):
		var change := speeds[(i+1)%n]-speeds[i]
		if change < -0.02: result[i] = 2
		elif absf(track.line_curvature[i])>1.0/220.0 and change<0.25: result[i] = 1
		else: result[i] = 0
	return result

func build(track: Track, plan: PackedFloat32Array, style: int) -> void:
	reached = reached_speeds(track,plan)
	kinds = classify_speeds(track,reached)
	mesh = null
	visible = style>0
	if style==0: return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drawn := 0
	var lift := Vector3.UP*HEIGHT
	for i in range(kinds.size()):
		var kind := kinds[i]
		if style==1 and kind==0: continue
		var color := ACCELERATE
		if kind==1: color = CORNER
		elif kind==2: color = BRAKE
		var s := i*Track.STEP
		var here := track.line[i]
		var next := track.line[(i+1)%track.line.size()]
		var a := track.road(s,here-WIDTH*0.5)+lift
		var b := track.road(s,here+WIDTH*0.5)+lift
		var c := track.road(s+Track.STEP,next-WIDTH*0.5)+lift
		var d := track.road(s+Track.STEP,next+WIDTH*0.5)+lift
		for v in [a,b,c,b,d,c]:
			surface.set_color(color)
			surface.set_normal(Vector3.UP)
			surface.add_vertex(v)
		drawn += 1
	if drawn>0: mesh = surface.commit()
