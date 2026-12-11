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
const CHUNK_STEPS := 60
const VISIBILITY_END := 225.0
const FADE_NEAR := 45.0
const FADE_FAR := 150.0
const CHEVRON_HALF_WIDTH := 0.54
# With active aero, a bar across the line where each zone starts (blue) and ends (white), AERO_MARK
# steps long and AERO_HALF_WIDTH either side of the line.
const AERO_START := Color(0.35,0.72,1.0,0.72)
const AERO_END := Color(0.92,0.95,1.0,0.62)
const AERO_MARK := 2
const AERO_HALF_WIDTH := 0.95
# Plan kinds per 2 m step: 0 accelerate, 1 corner, 2 brake.
var kinds := PackedByteArray()
var reached := PackedFloat32Array()

func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Keep self off render layers so self.mesh satisfies get_faces() checks without drawing;
	# distance-culled child chunks on layer 1 do the actual rendering.
	layers = 0
	# The shader feathers the edges, draws the braking chevrons and keeps the distance fade:
	# solid up close, gone 150 m ahead.
	var look := ShaderMaterial.new()
	look.shader = preload("res://src/race/racing_guide.gdshader")
	look.set_shader_parameter("fade_near",FADE_NEAR)
	look.set_shader_parameter("fade_far",FADE_FAR)
	look.set_shader_parameter("width_metres",WIDTH)
	look.set_shader_parameter("chevron_width_metres",CHEVRON_HALF_WIDTH*2.0)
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
			var drive := track.drive_accel(v,track.tail_at(i),i)-track.climb(i)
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

func build(track: Track, plan: PackedFloat32Array, style: int, aero := false) -> void:
	reached = reached_speeds(track,plan)
	kinds = classify_speeds(track,reached)
	# Steps that mark an active aero zone's start or end, and their colours.
	var marks := {}
	var zones := track.aero_zones
	if aero and zones.size()==kinds.size():
		var n := zones.size()
		for i in range(n):
			if zones[i]==1 and zones[(i-1+n)%n]==0:
				for k in range(AERO_MARK): marks[(i+k)%n] = AERO_START
			if zones[i]==1 and zones[(i+1)%n]==0:
				for k in range(AERO_MARK): marks[(i-k+n)%n] = AERO_END
	for child in get_children():
		remove_child(child)
		child.free()
	mesh = null
	visible = style>0
	if style==0: return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One mesh per stretch of track so distant stretches are culled; each is placed at the
	# first corner drawn in it.
	var chunks := {}
	var drawn := 0
	var lift := Vector3.UP*HEIGHT
	for i in range(kinds.size()):
		var kind := kinds[i]
		var marked := marks.has(i)
		if style==1 and kind==0 and not marked: continue
		var color := ACCELERATE
		if kind==1: color = CORNER
		elif kind==2: color = BRAKE
		if marked:
			color = marks[i]
			kind = 0
		var s := i*Track.STEP
		var here := track.line[i]
		var next := track.line[(i+1)%track.line.size()]
		# A braking step is a wider quad; the shader draws a chevron pointing up-track in it and
		# leaves daylight before the next one.
		var half_width := CHEVRON_HALF_WIDTH if kind==2 else (AERO_HALF_WIDTH if marked else WIDTH*0.5)
		var a := track.road(s,here-half_width)+lift
		var b := track.road(s,here+half_width)+lift
		var c := track.road(s+Track.STEP,next-half_width)+lift
		var d := track.road(s+Track.STEP,next+half_width)+lift
		var corners: Array[Vector3] = [a,c,b,b,c,d]
		var uvs: Array[Vector2] = [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]
		if (b-a).cross(c-a).y<0.0:
			corners.reverse()
			uvs.reverse()
		var sector := i/CHUNK_STEPS
		if not chunks.has(sector):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			chunks[sector] = [tool,a]
		var chunk_tool: SurfaceTool = chunks[sector][0]
		var origin: Vector3 = chunks[sector][1]
		# UV2.x marks a braking step for the shader.
		var marker := Vector2(1.0 if kind==2 else 0.0,0.0)
		for k in range(6):
			for tool: SurfaceTool in [surface,chunk_tool]:
				tool.set_color(color)
				tool.set_normal(Vector3.UP)
				tool.set_uv(uvs[k])
				tool.set_uv2(marker)
			surface.add_vertex(corners[k])
			chunk_tool.add_vertex(corners[k]-origin)
		drawn += 1
	if drawn>0:
		mesh = surface.commit()
		for sector: int in chunks:
			var chunk := MeshInstance3D.new()
			chunk.position = chunks[sector][1]
			chunk.mesh = (chunks[sector][0] as SurfaceTool).commit()
			chunk.material_override = material_override
			chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chunk.layers = 1
			chunk.visibility_range_end = VISIBILITY_END
			chunk.visibility_range_end_margin = 15.0
			add_child(chunk)
