extends "res://src/tracks/mapped_track.gd"

# A mapped circuit whose road follows a measured height profile, laid on coarse hillside
# ground that always stays below the road.
const GRID := 32.0
const VERGE := 13.0
var grass_color := Color("#839057")
var verge_color := Color("#84935c")
var hill_origin := Vector2.ZERO
var hill_columns := 0
var hill_rows := 0
var hill_heights := PackedFloat32Array()

# Profile points are lap distance and altitude in metres; the last point closes the lap.
func apply_profile(profile: Array, lap_metres: float) -> void:
	var envelope := Curve.new()
	envelope.min_value = -60
	envelope.max_value = 60
	for i in range(profile.size()):
		var here: Vector2 = profile[i]
		var prev: Vector2 = profile[i-1] if i>0 else profile[-2]-Vector2(lap_metres,0)
		var after: Vector2 = profile[i+1] if i+1<profile.size() else profile[1]+Vector2(lap_metres,0)
		var before_grade := (here.y-prev.y)/(here.x-prev.x)
		var after_grade := (after.y-here.y)/(after.x-here.x)
		var grade := 0.0
		if before_grade*after_grade>0:
			grade = 2*before_grade*after_grade/(before_grade+after_grade)
		envelope.add_point(Vector2(here.x/lap_metres,here.y-profile[0].y),grade*lap_metres,grade*lap_metres)
	for i in range(centres.size()):
		var point := centres[i]
		point.y = envelope.sample(fposmod(i*STEP-LINE,length_m)/length_m)
		centres[i] = point
	# The published lap length includes the climbs. Scale the plan view while
	# preserving the measured heights.
	var horizontal_scale := 1.0
	for iteration in range(3):
		var total := 0.0
		var derivative := 0.0
		for i in range(centres.size()-1):
			var delta := centres[i+1]-centres[i]
			var planar_squared := delta.x*delta.x+delta.z*delta.z
			var distance := sqrt(planar_squared*horizontal_scale*horizontal_scale+delta.y*delta.y)
			total += distance
			derivative += planar_squared*horizontal_scale/maxf(distance,0.00001)
		horizontal_scale += (lap_metres-total)/derivative
	for i in range(centres.size()):
		centres[i] *= Vector3(horizontal_scale,1,horizontal_scale)

func build_ground() -> void:
	var extent := Vector2(ground_size.x,ground_size.z)
	hill_origin = Vector2(ground_centre.x,ground_centre.z)-extent/2
	hill_columns = ceili(extent.x/GRID)+1
	hill_rows = ceili(extent.y/GRID)+1
	hill_heights.resize(hill_columns*hill_rows)
	# Keep the coarse hillside below the road in every grid cell that it crosses.
	for z in range(hill_rows):
		for x in range(hill_columns):
			var at := hill_origin+Vector2(x,z)*GRID
			var height := INF
			for i in range(0,centres.size()-1,16):
				var p := centres[i]
				var distance := at.distance_to(Vector2(p.x,p.z))
				height = minf(height,p.y+maxf(0,distance-78)*0.22)
			hill_heights[z*hill_columns+x] = height-1.5
	var terrain := SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	terrain.set_material(material(grass_color))
	for z in range(hill_rows-1):
		for x in range(hill_columns-1):
			add_quad(terrain,hill_vertex(x,z),hill_vertex(x+1,z),hill_vertex(x,z+1),hill_vertex(x+1,z+1))
	add_ground_mesh(terrain)

	var shoulder := SurfaceTool.new()
	shoulder.begin(Mesh.PRIMITIVE_TRIANGLES)
	shoulder.set_material(material(verge_color))
	var faces := PackedVector3Array()
	for i in range(centres.size()-1):
		var s := i*STEP
		# Beside the pit lane the level ground reaches past the paved edge.
		var right_verge := VERGE if paved_right(s)==0.0 and paved_right(s+STEP)==0.0 else PIT_EDGE+2.0
		var left := road(s,-VERGE)
		var right := road(s,right_verge)
		var next_left := road(s+STEP,-VERGE)
		var next_right := road(s+STEP,right_verge)
		# Collision spans both tires and the runoff. The road paint sits just above it.
		faces.append_array(PackedVector3Array([left,next_left,right,right,next_left,next_right]))
		for side in [-1,1]:
			var inner := road(s,side*HALF_WIDTH)+Vector3.DOWN*0.015
			var end_inner := road(s+STEP,side*HALF_WIDTH)+Vector3.DOWN*0.015
			var verge := road(s,side*VERGE if side<0 else right_verge)
			var end_verge := road(s+STEP,side*VERGE if side<0 else right_verge)
			add_quad(shoulder,inner,verge,end_inner,end_verge)
			var outer := forest_floor(road(s,side*26))
			var end_outer := forest_floor(road(s+STEP,side*26))
			add_quad(shoulder,verge,outer,end_verge,end_outer)
			faces.append_array(PackedVector3Array([verge,end_verge,outer,outer,end_verge,end_outer]))
	add_ground_mesh(shoulder)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var ground := StaticBody3D.new()
	ground.add_child(collision)
	add_child(ground)

func hill_vertex(x: int,z: int) -> Vector3:
	return Vector3(hill_origin.x+x*GRID,hill_heights[z*hill_columns+x],hill_origin.y+z*GRID)

func forest_floor(location: Vector3) -> Vector3:
	var uv := (Vector2(location.x,location.z)-hill_origin)/GRID
	var x := clampi(floori(uv.x),0,hill_columns-2)
	var z := clampi(floori(uv.y),0,hill_rows-2)
	var dx := clampf(uv.x-x,0,1)
	var dz := clampf(uv.y-z,0,1)
	var a := hill_heights[z*hill_columns+x]
	var b := hill_heights[z*hill_columns+x+1]
	var c := hill_heights[(z+1)*hill_columns+x]
	var d := hill_heights[(z+1)*hill_columns+x+1]
	if dx+dz<=1:
		location.y = a+dx*(b-a)+dz*(c-a)
	else:
		location.y = d+(1-dx)*(c-d)+(1-dz)*(b-d)
	return location

func add_quad(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.y<0: normal = -normal
	for vertex in [a,b,c,b,d,c]:
		surface.set_normal(normal)
		surface.add_vertex(vertex)

func add_ground_mesh(surface: SurfaceTool) -> void:
	surface.index()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	add_child(mesh)
