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
# Plan kinds per 2 m step: 0 accelerate, 1 corner, 2 brake.
var kinds := PackedByteArray()
var reached := PackedFloat32Array()

func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Keep self off render layers so self.mesh satisfies get_faces() checks without drawing;
	# distance-culled child chunks on layer 1 do the actual rendering.
	layers = 0
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_BACK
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
	for child in get_children():
		remove_child(child)
		child.free()
	mesh = null
	visible = style>0
	if style==0: return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chunk_verts := {}
	var chunk_colors := {}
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
		var half_width := 0.54 if kind==2 else WIDTH*0.5
		var a := track.road(s,here-half_width)+lift
		var b := track.road(s,here+half_width)+lift
		var c := track.road(s+Track.STEP,next-half_width)+lift
		var d := track.road(s+Track.STEP,next+half_width)+lift
		var vertices: Array[Vector3] = []
		if kind==2:
			# Two joined strokes point up-track. Leave daylight between successive marks.
			var tip := c.lerp(d,0.5)
			var notch := a.lerp(b,0.5).lerp(tip,0.63)
			var left := a.lerp(c,0.37)
			var right := b.lerp(d,0.37)
			vertices.assign([a,left,notch,notch,left,tip,notch,tip,b,b,tip,right])
		else:
			vertices.assign([a,c,b,b,c,d])
		if (b-a).cross(c-a).y<0.0: vertices.reverse()
		var sector := i/CHUNK_STEPS
		if not chunk_verts.has(sector):
			chunk_verts[sector] = PackedVector3Array()
			chunk_colors[sector] = PackedColorArray()
		var cverts: PackedVector3Array = chunk_verts[sector]
		var ccols: PackedColorArray = chunk_colors[sector]
		for v: Vector3 in vertices:
			surface.set_color(color)
			surface.set_normal(Vector3.UP)
			surface.add_vertex(v)
			cverts.append(v)
			ccols.append(color)
		chunk_verts[sector] = cverts
		chunk_colors[sector] = ccols
		drawn += 1
	if drawn>0:
		mesh = surface.commit()
		for sector: int in chunk_verts:
			var verts: PackedVector3Array = chunk_verts[sector]
			var cols: PackedColorArray = chunk_colors[sector]
			var centroid := Vector3.ZERO
			for v in verts: centroid += v
			centroid /= verts.size()
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for k in range(verts.size()):
				st.set_color(cols[k])
				st.set_normal(Vector3.UP)
				st.add_vertex(verts[k]-centroid)
			var chunk := MeshInstance3D.new()
			chunk.position = centroid
			chunk.mesh = st.commit()
			chunk.material_override = material_override
			chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chunk.layers = 1
			chunk.visibility_range_end = VISIBILITY_END
			chunk.visibility_range_end_margin = 15.0
			add_child(chunk)
