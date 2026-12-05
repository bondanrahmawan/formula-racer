extends "res://src/tracks/mapped_track.gd"

# A mapped circuit whose road follows a measured height profile, laid on coarse hillside
# ground that always stays below the road.
const GRID := 32.0
const VERGE := 13.0
var embankment_width := 26.0
# How steeply the ground rises away from the road beyond 78 m, in metres per metre.
var hillside_grade := 0.22
# The most the hillside climbs above the road, in metres. Beyond it the ground levels out, so
# distant mountains and towns in the sky backdrop show over it.
var hillside_rise := 6.0
# On level country the ground eases between the road's own heights instead of rising into hills
# away from the road; it still stays below every part of the road.
var level_ground := false
var grass_color := Color("#839057")
var verge_color := Color("#84935c")
var hill_origin := Vector2.ZERO
var hill_columns := 0
var hill_rows := 0
var hill_heights := PackedFloat32Array()

# Profile points are lap distance and altitude in metres; the last point closes the lap.
# The circuit's air density follows the profile's mean altitude.
func apply_profile(profile: Array, lap_metres: float) -> void:
	var area := 0.0
	for k in range(profile.size()-1):
		var from_point: Vector2 = profile[k]
		var to_point: Vector2 = profile[k+1]
		area += (from_point.y+to_point.y)*0.5*(to_point.x-from_point.x)
	altitude_m = area/maxf(profile[-1].x-profile[0].x,1.0)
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
	plan_scale *= horizontal_scale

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
			var weighted := 0.0
			var weights := 0.0
			for i in range(0,centres.size()-1,16):
				var p := centres[i]
				var distance := at.distance_to(Vector2(p.x,p.z))
				height = minf(height,p.y+minf(maxf(0,distance-78)*hillside_grade,hillside_rise))
				var weight := 1.0/maxf(distance*distance,400.0)
				weighted += p.y*weight
				weights += weight
			if level_ground: height = minf(height,weighted/weights)
			hill_heights[z*hill_columns+x] = height-1.5
	var terrain := SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	terrain.set_material(ground_material(grass_color))
	for z in range(hill_rows-1):
		for x in range(hill_columns-1):
			add_quad(terrain,hill_vertex(x,z),hill_vertex(x+1,z),hill_vertex(x,z+1),hill_vertex(x+1,z+1))
	add_ground_mesh(terrain)
	build_skirt()

	var shoulder := SurfaceTool.new()
	shoulder.begin(Mesh.PRIMITIVE_TRIANGLES)
	shoulder.set_material(ground_material(verge_color,true))
	var faces := PackedVector3Array()
	for i in range(centres.size()-1):
		var s := i*STEP
		if shoulder_skipped(s+STEP*0.5): continue
		# Beside the pit lane the level ground reaches past the paved edge.
		var pit_verge := VERGE if paved_pit_side(s)==0.0 and paved_pit_side(s+STEP)==0.0 else PIT_EDGE+2.0
		var left_verge := pit_verge if pit_side<0 else VERGE
		var right_verge := pit_verge if pit_side>0 else VERGE
		# Collision spans both tires and the runoff. The road paint sits just above it.
		# A banked road bends to level at the curb edge, so the surface is split there, and in
		# narrow strips across the road: where the bank eases in, each step's surface twists.
		var lanes := [-left_verge,right_verge]
		if not banks.is_empty():
			lanes = [-left_verge,-bank_reach,-bank_reach*0.5,0.0,bank_reach*0.5,bank_reach,right_verge]
		for k in range(lanes.size()-1):
			var left := road(s,lanes[k])
			var right := road(s,lanes[k+1])
			var next_left := road(s+STEP,lanes[k])
			var next_right := road(s+STEP,lanes[k+1])
			faces.append_array(PackedVector3Array([left,next_left,right,right,next_left,next_right]))
		for side in [-1,1]:
			var inner := road(s,side*half_width)+Vector3.DOWN*0.015
			var end_inner := road(s+STEP,side*half_width)+Vector3.DOWN*0.015
			var reach: float = left_verge if side<0 else right_verge
			var verge := road(s,side*reach)
			var end_verge := road(s+STEP,side*reach)
			if not banks.is_empty():
				var kink := road(s,side*bank_reach)+Vector3.DOWN*0.015
				var end_kink := road(s+STEP,side*bank_reach)+Vector3.DOWN*0.015
				add_quad(shoulder,inner,kink,end_inner,end_kink,s)
				inner = kink
				end_inner = end_kink
			add_quad(shoulder,inner,verge,end_inner,end_verge,s)
			var outer := forest_floor(road(s,side*embankment_width))
			var end_outer := forest_floor(road(s+STEP,side*embankment_width))
			add_quad(shoulder,verge,outer,end_verge,end_outer,s)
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

# Beyond the hillside grid the land runs on toward the horizon, so the ground meets the sky's
# distant scenery instead of ending at an edge: rings of coarse, low hills out from the grid's
# rim, or the sea in the directions where the backdrop has it. SKIRT_RINGS are the rings'
# distances out from the rim in metres; the last lies inside the camera's view distance.
const SKIRT_RINGS := [0.0,70.0,220.0,520.0,1100.0,2000.0,3200.0]
# The hills rise at most this many metres above the rim, and the sea lies this far below the
# lowest part of the road.
const SKIRT_RELIEF := 34.0
const SEA_BELOW_ROAD := 1.2

func build_skirt() -> void:
	var rim: Array[Vector2i] = []
	for x in range(hill_columns): rim.append(Vector2i(x,0))
	for z in range(1,hill_rows): rim.append(Vector2i(hill_columns-1,z))
	for x in range(hill_columns-2,-1,-1): rim.append(Vector2i(x,hill_rows-1))
	for z in range(hill_rows-2,0,-1): rim.append(Vector2i(0,z))
	var middle := Vector2(ground_centre.x,ground_centre.z)
	var east := Vector2(-north.y,north.x)
	var sea_level := INF
	for point in centres: sea_level = minf(sea_level,point.y-SEA_BELOW_ROAD)
	var relief := FastNoiseLite.new()
	relief.seed = 23
	relief.frequency = 0.0016
	relief.fractal_octaves = 2
	var far_land := grass_color.lerp(land_tint,0.7)
	# Each rim point's ring of points out to the horizon, and their colours.
	var points: Array[PackedVector3Array] = []
	var colours: Array[PackedColorArray] = []
	for cell in rim:
		var start := hill_vertex(cell.x,cell.y)
		var out := (Vector2(start.x,start.z)-middle).normalized()
		var bearing := fposmod(rad_to_deg(atan2(out.dot(east),out.dot(north))),360.0)
		var sea := sea_share(bearing)
		# Where the sea lies, the land falls to it over a distance that suits the drop.
		var fall := maxf(220.0,(start.y-sea_level)*4.0)
		var ring := PackedVector3Array()
		var tints := PackedColorArray()
		for d: float in SKIRT_RINGS:
			var at := Vector2(start.x,start.z)+out*d
			var hill := (0.35+0.65*relief.get_noise_2d(at.x,at.y))*minf(d*0.014,SKIRT_RELIEF)
			var shore := sea*smoothstep(0.0,fall,d)
			ring.append(Vector3(at.x,lerpf(start.y+hill,sea_level,shore),at.y))
			var land := grass_color.lerp(far_land,smoothstep(0.0,1500.0,d))
			tints.append(land.lerp(sea_tint,smoothstep(0.6,0.95,shore)))
		points.append(ring)
		colours.append(tints)
	var skirt := SurfaceTool.new()
	skirt.begin(Mesh.PRIMITIVE_TRIANGLES)
	skirt.set_material(ground_material(Color.WHITE))
	for k in range(rim.size()):
		var j := (k+1)%rim.size()
		for r in range(SKIRT_RINGS.size()-1):
			var corners := [points[k][r],points[j][r],points[k][r+1],points[j][r+1]]
			var tints := [colours[k][r],colours[j][r],colours[k][r+1],colours[j][r+1]]
			var normal: Vector3 = (corners[2]-corners[0]).cross(corners[1]-corners[0]).normalized()
			if normal.y<0: normal = -normal
			for v: int in [0,1,2,1,3,2]:
				skirt.set_color(tints[v])
				skirt.set_normal(normal)
				skirt.add_vertex(corners[v])
	skirt.index()
	var mesh := MeshInstance3D.new()
	mesh.name = "Horizon"
	mesh.mesh = skirt.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

# Share of the sea in the backdrop at a bearing in degrees from north: 1 within a stretch of sea,
# easing to 0 over 8 degrees at its ends.
func sea_share(bearing: float) -> float:
	var share := 0.0
	for item: Array in backdrop():
		if item[2]!="sea": continue
		var span := fposmod(float(item[1])-float(item[0]),360.0)
		if span==0.0: span = 360.0
		var into := fposmod(bearing-float(item[0]),360.0)
		if into>span: continue
		share = maxf(share,smoothstep(0.0,8.0,into)*smoothstep(0.0,8.0,span-into))
	return share

# True where a circuit builds the road's surface and sides itself, such as on a bridge.
func shoulder_skipped(_s: float) -> bool:
	return false

# Concrete walls 1.1 m high along both sides of a street circuit, wall_lane metres from the
# centreline, with a catch fence fence_height metres tall on top where it is given, or at BARRIER behind run-off. They are left out beside the pit lane, and where two
# parts of the lap run side by side one wall serves both.
func build_concrete_walls(wall_lane: float, fence_height := 0.0) -> void:
	var fence_runs := []
	var concrete := SurfaceTool.new()
	concrete.begin(Mesh.PRIMITIVE_TRIANGLES)
	concrete.set_material(material(Color("#d9d6cf")))
	var segments := centres.size()-1
	for side in [-1,1]:
		for i in range(0,segments,2):
			var s := i*STEP
			if side*pit_side>0 and pit_approach(s)>=-8 and pit_approach(s)<pit_length()+8: continue
			var end := mini(i+2,segments)*STEP
			var lane := wall_lane
			if runoff_sides[i]==side or runoff_sides[mini(i+1,segments-1)]==side: lane = BARRIER
			var a := verge_floor(s,side*lane)
			var b := verge_floor(end,side*lane)
			if not clear_of_road((a+b)*0.5,lane-1.2): continue
			if side<0:
				add_quad(concrete,b,a,b+Vector3.UP*1.1,a+Vector3.UP*1.1)
			else:
				add_quad(concrete,a,b,a+Vector3.UP*1.1,b+Vector3.UP*1.1)
			fence_runs.append([a+Vector3.UP*1.1,b+Vector3.UP*1.1,-across(s)*side])
	var walls := MeshInstance3D.new()
	walls.name = "ConcreteWalls"
	concrete.generate_normals()
	walls.mesh = concrete.commit()
	add_child(walls)
	make_barrier(walls,true)
	if fence_height>0.0: build_catch_fence(fence_runs,fence_height)

# Level verge out to VERGE metres, then the embankment down to the hillside.
func verge_floor(s: float, lane: float) -> Vector3:
	if absf(lane)<=VERGE: return road(s,lane)
	var side := signf(lane)
	var top := road(s,side*VERGE)
	var bottom := forest_floor(road(s,side*embankment_width))
	return top.lerp(bottom,clampf((absf(lane)-VERGE)/(embankment_width-VERGE),0.0,1.0))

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

# A flat quad; with a station, its UV.x carries metres along the lap (a and b at station, c and d
# STEP further on), for the verge's mown stripes.
func add_quad(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,station := NAN) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.y<0: normal = -normal
	var stations := [0.0,0.0,STEP,0.0,STEP,STEP]
	var vertices := [a,b,c,b,d,c]
	for k in range(6):
		if not is_nan(station): surface.set_uv(Vector2(station+stations[k],0.0))
		surface.set_normal(normal)
		surface.add_vertex(vertices[k])

func add_ground_mesh(surface: SurfaceTool) -> void:
	surface.index()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	add_child(mesh)

# Banked bends as [from station, to station, degrees], stations in metres along the lap. The
# outside of the bend is raised: the side is read from the road's direction across the range.
# The slope eases in and out over ramp metres on each side so the road never kinks.
func apply_banking(sections: Array, ramp := 60.0) -> void:
	var n := centres.size()-1
	var slopes := PackedFloat32Array()
	slopes.resize(n)
	slopes.fill(0.0)
	for section: Array in sections:
		var from_s: float = section[0]
		var to_s: float = section[1]
		# Sum the heading changes: a hairpin turns more than half a circle.
		var turn := 0.0
		var first := floori(fposmod(from_s,length_m)/STEP)
		for k in range(ceili(fposmod(to_s-from_s,length_m)/STEP)):
			turn += angle_difference(headings[(first+k)%n],headings[(first+k+1)%n])
		# A right-hander (positive turn) is banked with its left side higher: a negative slope.
		var angle := -signf(turn)*deg_to_rad(float(section[2]))
		var span := fposmod(to_s-from_s,length_m)
		for i in range(n):
			var d := fposmod(i*STEP-from_s+ramp,length_m)
			if d>span+2*ramp: continue
			var weight := smoothstep(0.0,ramp,d)*(1.0-smoothstep(span+ramp,span+2*ramp,d))
			if absf(angle*weight)>absf(slopes[i]): slopes[i] = angle*weight
	banks = slopes
