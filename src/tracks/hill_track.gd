extends "res://src/tracks/mapped_track.gd"

# A mapped circuit whose road follows a measured height profile, laid on coarse hillside
# ground that always stays below the road.
var grid_spacing := 32.0
var rolling_terrain := false
# Horizontal margin beyond the verge before the hillside can rise. A negative
# value reserves a full cell diagonal, including on coarse grids.
var terrain_margin := -1.0
var terrain_clearance_grade := 0.24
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
	# Avoid clipping surveyed peaks such as the climb to Spielberg T3.
	for point: Vector2 in profile:
		var relative: float = point.y-profile[0].y
		envelope.min_value = minf(envelope.min_value,relative)
		envelope.max_value = maxf(envelope.max_value,relative)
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

# Optional baked terrain tint. Leave the vertex format unchanged on untinted grids.
func hill_colours(_vertices: PackedVector3Array, _normals: PackedVector3Array) -> PackedColorArray:
	return PackedColorArray()

func build_ground() -> void:
	var extent := Vector2(ground_size.x,ground_size.z)
	hill_origin = Vector2(ground_centre.x,ground_centre.z)-extent/2
	hill_columns = ceili(extent.x/grid_spacing)+1
	hill_rows = ceili(extent.y/grid_spacing)+1
	hill_heights.resize(hill_columns*hill_rows)
	if rolling_terrain:
		build_rolling_heights()
		clear_runoff_heights()
	else:
		# Keep the coarse hillside below the road in every grid cell that it crosses.
		for z in range(hill_rows):
			for x in range(hill_columns):
				var at := hill_origin+Vector2(x,z)*grid_spacing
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
	var cover := surveyed_cover()
	if not cover.is_empty():
		ground_cover = GroundCover.new(hill_origin,extent,plan_scale,cover,cover_tints,grass_color)
		ground_cover.dig(self)
		ground_cover.build_water(self)
	var grass_mat := ground_material(grass_color)
	# Group the same terrain triangles into larger tiles, limiting the extra geometry
	# drawn at the edge of the camera view on fine grids.
	var chunk_cells := clampi(roundi(500.0/grid_spacing),1,48)
	var grid_normals := PackedVector3Array()
	if rolling_terrain:
		grid_normals.resize(hill_columns*hill_rows)
		for gz in range(hill_rows):
			var z0 := maxi(gz-1,0)
			var z1 := mini(gz+1,hill_rows-1)
			var dz := float(z1-z0)*grid_spacing
			for gx in range(hill_columns):
				var x0 := maxi(gx-1,0)
				var x1 := mini(gx+1,hill_columns-1)
				var dx := float(x1-x0)*grid_spacing
				var hx := (hill_heights[gz*hill_columns+x1]-hill_heights[gz*hill_columns+x0])/maxf(dx,0.001)
				var hz := (hill_heights[z1*hill_columns+gx]-hill_heights[z0*hill_columns+gx])/maxf(dz,0.001)
				grid_normals[gz*hill_columns+gx] = Vector3(-hx,1.0,-hz).normalized()
	for cz in range(0,hill_rows-1,chunk_cells):
		var z_end := mini(cz+chunk_cells,hill_rows-1)
		for cx in range(0,hill_columns-1,chunk_cells):
			var x_end := mini(cx+chunk_cells,hill_columns-1)
			if rolling_terrain:
				var width := x_end-cx+1
				var vertices := PackedVector3Array()
				var normals := PackedVector3Array()
				var indices := PackedInt32Array()
				vertices.resize(width*(z_end-cz+1))
				normals.resize(vertices.size())
				indices.resize((x_end-cx)*(z_end-cz)*6)
				for z in range(cz,z_end+1):
					for x in range(cx,x_end+1):
						var k := (z-cz)*width+x-cx
						vertices[k] = hill_vertex(x,z)
						normals[k] = grid_normals[z*hill_columns+x]
				var k := 0
				for z in range(cz,z_end):
					for x in range(cx,x_end):
						var a := (z-cz)*width+x-cx
						indices[k] = a
						indices[k+1] = a+1
						indices[k+2] = a+width
						indices[k+3] = a+1
						indices[k+4] = a+width+1
						indices[k+5] = a+width
						k += 6
				var arrays := []
				arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX] = vertices
				arrays[Mesh.ARRAY_NORMAL] = normals
				var colours := hill_colours(vertices,normals)
				if not colours.is_empty(): arrays[Mesh.ARRAY_COLOR] = colours
				arrays[Mesh.ARRAY_INDEX] = indices
				var ground_mesh := ArrayMesh.new()
				ground_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				ground_mesh.surface_set_material(0,grass_mat)
				var item := MeshInstance3D.new()
				item.mesh = ground_mesh
				item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ground_meshes.add_child(item)
				continue
			var terrain := SurfaceTool.new()
			terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
			terrain.set_material(grass_mat)
			for z in range(cz,z_end):
				for x in range(cx,x_end):
					add_quad(terrain,hill_vertex(x,z),hill_vertex(x+1,z),hill_vertex(x,z+1),hill_vertex(x+1,z+1))
			add_ground_mesh(terrain)
	build_skirt()
	build_embankment_reaches()

	var verge_mat := ground_material(verge_color,true)
	var shoulder_chunks := {}
	var slope_chunks := {}
	var faces := PackedVector3Array()
	for i in range(centres.size()-1):
		var s := i*STEP
		if shoulder_skipped(s+STEP*0.5): continue
		var sector: Variant = surface_sector(s,220.0)
		if not shoulder_chunks.has(sector):
			var sh := SurfaceTool.new()
			sh.begin(Mesh.PRIMITIVE_TRIANGLES)
			sh.set_material(verge_mat)
			shoulder_chunks[sector] = sh
		var shoulder: SurfaceTool = shoulder_chunks[sector]
		var slopes: SurfaceTool = null
		if rolling_terrain:
			if not slope_chunks.has(sector):
				var sl := SurfaceTool.new()
				sl.begin(Mesh.PRIMITIVE_TRIANGLES)
				sl.set_material(grass_mat)
				slope_chunks[sector] = sl
			slopes = slope_chunks[sector]
		# Beside the pit lane the level ground reaches past the paved edge.
		var pit_verge := VERGE if paved_pit_side(s)==0.0 and paved_pit_side(s+STEP)==0.0 else PIT_EDGE+2.0
		if pit_route!=null: pit_verge = maxf(pit_level(s),pit_level(s+STEP))
		var left_verge := pit_verge if pit_side<0 else VERGE
		var right_verge := pit_verge if pit_side>0 else VERGE
		# Collision spans both tires and the runoff. The road paint sits just above it.
		# A banked road bends to level at the curb edge, so the surface is split there, and in
		# narrow strips across the road: where the bank eases in, each step's surface twists.
		var banked := profile_edges!=null or not banks.is_empty() and (absf(bank_at(s))>0.0005 or absf(bank_at(s+STEP))>0.0005)
		var lanes := [-left_verge,right_verge]
		if banked:
			lanes = [-left_verge,-bank_reach,-bank_reach*0.5,0.0,bank_reach*0.5,bank_reach,right_verge]
		var pit_cut := pit_cut_at(s)
		if pit_cut:
			lanes.pop_back()
			lanes.append_array([CUT_IN,CUT_OUT,PIT_EDGE,CUT_BACK,right_verge])
		for k in range(lanes.size()-1):
			# The recessed channel replaces the road collision under its strip.
			if boundaries!=null and (k==1 or k==4):
				var sign_side := -1.0 if k==1 else 1.0
				var section := boundaries.at(s,sign_side)
				if section.kind==Boundary.Kerb.RECESSED:
					var edge := edge_at(s,sign_side)
					var end_edge := edge_at(s+STEP,sign_side)
					var a := road(s,sign_side*edge)
					var b := road(s+STEP,sign_side*end_edge)
					var c := road(s,sign_side*bank_reach*0.5)
					var d := road(s+STEP,sign_side*bank_reach*0.5)
					faces.append_array(PackedVector3Array([c,d,a,a,d,b]))
					a = road(s,sign_side*(edge+section.width))
					b = road(s+STEP,sign_side*(end_edge+section.next_width))
					c = road(s,sign_side*bank_reach)
					d = road(s+STEP,sign_side*bank_reach)
					faces.append_array(PackedVector3Array([a,b,c,c,b,d]))
					continue
			var left := road(s,lanes[k])
			var right := road(s,lanes[k+1])
			var next_left := road(s+STEP,lanes[k])
			var next_right := road(s+STEP,lanes[k+1])
			if rolling_terrain and k==0:
				left = road(s,-bank_start(s,-1))
				next_left = road(s+STEP,-bank_start(s+STEP,-1))
			if rolling_terrain and k==lanes.size()-2:
				right = road(s,bank_start(s,1))
				next_right = road(s+STEP,bank_start(s+STEP,1))
			faces.append_array(PackedVector3Array([left,next_left,right,right,next_left,next_right]))
		for side in [-1,1]:
			var inner := road(s,side*edge_at(s,side))+Vector3.DOWN*0.015
			var end_inner := road(s+STEP,side*edge_at(s+STEP,side))+Vector3.DOWN*0.015
			var reach: float = left_verge if side<0 else right_verge
			var verge := road(s,side*reach)
			var end_reach := reach
			if rolling_terrain:
				reach = bank_start(s,side)
				end_reach = bank_start(s+STEP,side)
				verge = road(s,side*reach)
			var end_verge := road(s+STEP,side*end_reach)
			if banked:
				var kink := road(s,side*bank_reach)+Vector3.DOWN*0.015
				var end_kink := road(s+STEP,side*bank_reach)+Vector3.DOWN*0.015
				add_quad(shoulder,inner,kink,end_inner,end_kink,s)
				inner = kink
				end_inner = end_kink
			if pit_cut and side>0:
				for lane: float in [CUT_IN,CUT_OUT,PIT_EDGE,CUT_BACK]:
					var next := road(s,lane)-Vector3.UP*0.015
					var next_end := road(s+STEP,lane)-Vector3.UP*0.015
					add_quad(shoulder,inner,next,end_inner,next_end,s)
					inner = next
					end_inner = next_end
			add_quad(shoulder,inner,verge,end_inner,end_verge,s)
			if rolling_terrain:
				var width := embankment_reach_at(s,side)
				var next_width := embankment_reach_at(s+STEP,side)
				for strip in range(1,BANK_STRIPS+1):
					var fraction := float(strip)/BANK_STRIPS
					var a := bank_point(s,side,reach,width,fraction)
					var b := bank_point(s+STEP,side,end_reach,next_width,fraction)
					add_quad(slopes,verge,a,end_verge,b)
					faces.append_array(PackedVector3Array([verge,end_verge,a,a,end_verge,b]))
					verge = a
					end_verge = b
				continue
			var outer := forest_floor(road(s,side*embankment_reach_at(s,side)))
			var end_outer := forest_floor(road(s+STEP,side*embankment_reach_at(s+STEP,side)))
			add_quad(shoulder,verge,outer,end_verge,end_outer,s)
			faces.append_array(PackedVector3Array([verge,end_verge,outer,outer,end_verge,end_outer]))
	if pit_route!=null: add_pit_route_ground(shoulder_chunks,grass_mat,faces)
	for outline in spare_ground(): add_hill_collision(outline,faces)
	for sh: SurfaceTool in shoulder_chunks.values():
		add_ground_mesh(sh)
	if rolling_terrain:
		for sl: SurfaceTool in slope_chunks.values():
			add_ground_mesh(sl)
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
# A circuit with surveyed land round it (relief_data()) gets real hills instead: rings closer
# together, to keep their shape, out to the last of RELIEF_RINGS; the land eases from the grid's
# rim to the survey over RELIEF_BLEND metres, and its wooded slopes take FOREST_TINT.
const RELIEF_RINGS := [0.0,40.0,100.0,180.0,280.0,400.0,540.0,700.0,880.0,1080.0,1300.0,1550.0,1850.0,2200.0,2600.0,3000.0,3400.0]
const RELIEF_BLEND := 300.0
const FOREST_TINT := Color("#34503e")

# The survey of the land round the circuit (a *_relief.gd script: ORIGIN, CELL and ROWS of heights in
# the plan's units, and SEA, the sea's height), or null where there is none.
func relief_data() -> Script:
	return null

# Surveyed land beyond the hillside grid: the game height at a ground point (x, z), or NAN where
# the circuit has no survey; the skirt then makes up low hills there.
var survey := PackedFloat64Array()
var survey_columns := 0
var survey_rows := 0
var survey_sea := -INF
func relief_at(at: Vector2) -> float:
	var data := relief_data()
	if data==null: return NAN
	if survey.is_empty(): read_survey(data)
	var cell: Vector2 = (at/plan_scale-data.ORIGIN)/data.CELL
	if cell.x<0.0 or cell.y<0.0 or cell.x>=survey_columns-1 or cell.y>=survey_rows-1: return NAN
	var x := floori(cell.x)
	var z := floori(cell.y)
	var share := cell-Vector2(x,z)
	var k := z*survey_columns+x
	var near_row := lerpf(survey[k],survey[k+1],share.x)
	var far_row := lerpf(survey[k+survey_columns],survey[k+survey_columns+1],share.x)
	return lerpf(near_row,far_row,share.y)

func read_survey(data: Script) -> void:
	for row: String in data.ROWS:
		var heights := row.split_floats(",")
		survey_columns = heights.size()
		survey.append_array(heights)
	survey_rows = data.ROWS.size()
	survey_sea = data.get_script_constant_map().get("SEA",-INF)

# How wooded surveyed land is at a ground point, from 0 to 1, given its slope in metres per metre:
# by default the steep sides of the hills are wooded and the flatter ground is open.
func relief_forest(_at: Vector2, slope: float) -> float:
	return smoothstep(0.1,0.22,slope)

# The slope of the surveyed land at a ground point, in metres per metre, or 0 at the survey's edge.
func relief_slope(at: Vector2) -> float:
	const STEP_M := 40.0
	var east := relief_at(at+Vector2(STEP_M,0))-relief_at(at-Vector2(STEP_M,0))
	var south := relief_at(at+Vector2(0,STEP_M))-relief_at(at-Vector2(0,STEP_M))
	var slope := Vector2(east,south).length()/(2.0*STEP_M)
	return 0.0 if is_nan(slope) else slope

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
	var surveyed := not is_nan(relief_at(middle))
	var rings: Array = RELIEF_RINGS if surveyed else SKIRT_RINGS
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
		for d: float in rings:
			var at := Vector2(start.x,start.z)+out*d
			var surveyed_height := relief_at(at) if surveyed else NAN
			if not is_nan(surveyed_height):
				var ease := smoothstep(0.0,RELIEF_BLEND,d)
				ring.append(Vector3(at.x,lerpf(start.y,surveyed_height,ease),at.y))
				var open_land := grass_color.lerp(far_land,smoothstep(0.0,1500.0,d))
				var tint := open_land.lerp(FOREST_TINT,relief_forest(at,relief_slope(at))*ease)
				# The survey reads the sea as its surface; the shore is a metre above it.
				var sea_part := 0.0 if is_inf(survey_sea) else 1.0-smoothstep(survey_sea+0.2,survey_sea+1.0,surveyed_height)
				tints.append(tint.lerp(sea_tint,sea_part))
				continue
			var hill := (0.35+0.65*relief.get_noise_2d(at.x,at.y))*minf(d*0.014,SKIRT_RELIEF)
			var shore := sea*smoothstep(0.0,fall,d)
			ring.append(Vector3(at.x,lerpf(start.y+hill,sea_level,shore),at.y))
			var land := grass_color.lerp(far_land,smoothstep(0.0,1500.0,d))
			tints.append(land.lerp(sea_tint,smoothstep(0.6,0.95,shore)))
		points.append(ring)
		colours.append(tints)
	var horizon := Node3D.new()
	horizon.name = "Horizon"
	ground_meshes.add_child(horizon)
	var mat := ground_material(Color.WHITE)
	const WEDGES := 8
	var n := rim.size()
	for w in range(WEDGES):
		var start_k := (w*n)/WEDGES
		var end_k := ((w+1)*n)/WEDGES
		if start_k>=end_k: continue
		var skirt := SurfaceTool.new()
		skirt.begin(Mesh.PRIMITIVE_TRIANGLES)
		skirt.set_material(mat)
		for k in range(start_k,end_k):
			var j := (k+1)%n
			for r in range(rings.size()-1):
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
		mesh.name = "Horizon%d" % w
		mesh.mesh = skirt.commit()
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		horizon.add_child(mesh)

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

# How far from the pit lane's own path its embankment reaches on a side (-1 left, 1 right) before
# it is under the ground there. Toward the road it stops at the road's own verge.
func pit_route_toes(stretch: PitRoute.Stretch, side: float) -> PackedFloat32Array:
	var toes := PackedFloat32Array()
	for k in range(stretch.points.size()):
		var most := 34.0 if side==pit_side else maxf(9.0,stretch.gaps[k]-11.0)
		var toe := 9.0
		while toe<most:
			var at := stretch.points[k]+stretch.rights[k]*side*toe
			if at.y-0.4-(toe-7.5)*EMBANKMENT_SLOPE<forest_floor(at).y-0.3: break
			toe += 1.0
		toes.append(minf(toe,most))
	for way: int in [1,-1]:
		for j in range(1,toes.size()):
			var k := j if way>0 else toes.size()-1-j
			toes[k] = maxf(toes[k],toes[k-way]-1.0)
	return toes

# Outlines in game metres on the plan where cars can reach the hillside itself, away from the level
# ground beside the road: the hillside is solid only there.
func spare_ground() -> Array[PackedVector2Array]:
	return []

# The hillside's own triangles inside an outline, for the ground's collision shape.
func add_hill_collision(outline: PackedVector2Array, faces: PackedVector3Array) -> void:
	var box := Rect2(outline[0],Vector2.ZERO)
	for point in outline: box = box.expand(point)
	var first := ((box.position-hill_origin)/grid_spacing).floor()
	var last := ((box.end-hill_origin)/grid_spacing).ceil()
	for z in range(int(first.y),int(last.y)):
		for x in range(int(first.x),int(last.x)):
			var corners := PackedVector3Array()
			for offset: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
				var at := hill_origin+(Vector2(x,z)+offset)*grid_spacing
				corners.append(forest_floor(Vector3(at.x,0,at.y)))
			var middle := (corners[0]+corners[3])*0.5
			if not Geometry2D.is_point_in_polygon(Vector2(middle.x,middle.z),outline): continue
			for k in [0,2,1,1,2,3]: faces.append(corners[k])

# Grass shoulders beside the pit lane's own path, its embankments down to the ground, and the
# level collision surface under it all.
func add_pit_route_ground(chunks: Dictionary, grass: Material, faces: PackedVector3Array) -> void:
	for stretch in pit_route.stretches:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(grass)
		chunks["pit%d" % roundi(stretch.start)] = surface
		var left := pit_route_toes(stretch,-1.0)
		var right := pit_route_toes(stretch,1.0)
		for k in range(stretch.points.size()-1):
			var rows := []
			for j: int in [k,k+1]:
				var row: Array[Vector3] = []
				# On the road's side the level ground stops short of the road and its kerb.
				var room := clampf(stretch.gaps[j]-bank_reach-0.4,2.4,6.0)
				var l := room if pit_side>0 else 6.0
				var r := room if pit_side<0 else 6.0
				for part: Vector2 in [Vector2(-left[j],-0.4-(left[j]-7.5)*EMBANKMENT_SLOPE),Vector2(-l-1.5,-0.4),Vector2(-l,-0.03),
					Vector2(r,-0.03),Vector2(r+1.5,-0.4),Vector2(right[j],-0.4-(right[j]-7.5)*EMBANKMENT_SLOPE)]:
					row.append(stretch.points[j]+stretch.rights[j]*part.x+Vector3.UP*part.y)
				rows.append(row)
			for part in range(5): add_quad(surface,rows[0][part],rows[0][part+1],rows[1][part],rows[1][part+1])
			var lift := Vector3.UP*0.03
			var a: Vector3 = rows[0][2]+lift
			var b: Vector3 = rows[0][3]+lift
			var c: Vector3 = rows[1][2]+lift
			var d: Vector3 = rows[1][3]+lift
			# Two halves that meet along the middle, which follow a bend closer than one.
			var m := stretch.points[k]
			var n := stretch.points[k+1]
			faces.append_array(PackedVector3Array([a,c,m,m,c,n,m,n,b,b,n,d]))
			if k==0:
				var on := PitRoute.overlap(stretch,true)
				faces.append_array(PackedVector3Array([a+on,a,b+on,b+on,a,b]))
				add_quad(surface,rows[0][2]+on,rows[0][3]+on,rows[0][2],rows[0][3])
			if k==stretch.points.size()-2:
				var on := PitRoute.overlap(stretch,false)
				faces.append_array(PackedVector3Array([c,c+on,d,d,c+on,d+on]))
				add_quad(surface,rows[1][2],rows[1][3],rows[1][2]+on,rows[1][3]+on)

# Concrete walls 1.1 m high along both sides of a street circuit, wall_lane metres from the
# centreline, with a catch fence fence_height metres tall on top where it is given, or at BARRIER behind run-off. They are left out beside the pit lane, and where two
# parts of the lap run side by side one wall serves both.
func build_concrete_walls(wall_lane: float, fence_height := 0.0) -> void:
	const CHUNK := 220.0
	var pieces := []
	var fence_runs := []
	var surfaces := {}
	var faces := PackedVector3Array()
	var wall_mat := barrier_finish(Color("#d9d6cf"))
	var segments := centres.size()-1
	for side in [-1,1]:
		for i in range(0,segments,2):
			var s := i*STEP
			if side*pit_side>0 and pit_approach(s)>=-8 and pit_approach(s)<pit_length()+8: continue
			var end := mini(i+2,segments)*STEP
			if recovery_gap(s,side): continue
			var lane := wall_at(s,side) if boundaries!=null else wall_lane
			var a := verge_floor(s,side*lane)
			var b := verge_floor(end,side*(wall_at(end,side) if boundaries!=null else wall_lane))
			var mid := (a+b)*0.5
			var clearance := minf(wall_lane,lane) if circuit_id=="baku" else wall_lane
			if not clear_of_road(mid,clearance-1.2): continue
			# With the road on the left from the first point to the second.
			pieces.append([b if side<0 else a,a if side<0 else b,-across(s)*side])
			fence_runs.append([a+Vector3.UP*1.1,b+Vector3.UP*1.1,-across(s)*side])
	for piece: Array in spare_wall_pieces():
		pieces.append(piece)
		fence_runs.append([piece[0]+Vector3.UP*1.1,piece[1]+Vector3.UP*1.1,piece[2]])
	for piece: Array in pieces:
		var p0: Vector3 = piece[0]
		var p1: Vector3 = piece[1]
		var mid := (p0+p1)*0.5
		if illumination!=null: illumination.segment(p0,p1,1.1)
		var key := Vector2i(floori(mid.x/CHUNK),floori(mid.z/CHUNK))
		if not surfaces.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(wall_mat)
			surfaces[key] = st
		var p2 := p0+Vector3.UP*1.1
		var p3 := p1+Vector3.UP*1.1
		wall_face(surfaces[key],p0,p1,p2,p3,piece[2],true)
		faces.append_array(PackedVector3Array([p0,p1,p2,p1,p3,p2]))
	var walls := Node3D.new()
	walls.name = "ConcreteWalls"
	add_child(walls)
	surface_roots.append(walls)
	for key: Vector2i in surfaces:
		var st: SurfaceTool = surfaces[key]
		st.generate_normals()
		var chunk := MeshInstance3D.new()
		chunk.name = "ConcreteWalls%d_%d" % [key.x,key.y]
		chunk.mesh = st.commit()
		walls.add_child(chunk)
	if not faces.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		var col := CollisionShape3D.new()
		col.shape = shape
		var body := StaticBody3D.new()
		body.add_to_group(BARRIER_GROUP)
		body.add_child(col)
		walls.add_child(body)
	if fence_height>0.0: build_catch_fence(fence_runs,fence_height)

# Sample the broad landscape every three cells. Inverse fourth power weights
# let a nearby crest dominate without pinning the whole hill to the lowest road.
func build_rolling_heights() -> void:
	const STRIDE := 3
	var columns := ceili(float(hill_columns)/STRIDE)+1
	var rows := ceili(float(hill_rows)/STRIDE)+1
	var field := PackedFloat32Array()
	for z in range(rows):
		for x in range(columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing*STRIDE
			var total := 0.0
			var weights := 0.0
			for i in range(0,centres.size()-1,8):
				var p := centres[i]
				var w := 1.0/(at.distance_squared_to(Vector2(p.x,p.z))+1600.0)
				total += p.y*w*w
				weights += w*w
			field.append(total/weights)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var u := float(x)/STRIDE
			var v := float(z)/STRIDE
			var k := floori(v)*columns+floori(u)
			var a := lerpf(field[k],field[k+1],u-floorf(u))
			var b := lerpf(field[k+columns],field[k+columns+1],u-floorf(u))
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var relief := 2.8*sin(at.x/72.0)*cos(at.y/58.0)+1.6*sin((at.x+at.y)/43.0)
			hill_heights[z*hill_columns+x] = lerpf(a,b,v-floorf(v))+relief
	if upland_rise>0.0 or fill_grade>0.0: shape_hillsides()
	grade_to_pit_route()
	# Limit only nearby vertices, including the pit-side extension.
	var radius := ceili(132.0/grid_spacing)
	for i in range(0,centres.size()-1,4):
		var p := centres[i]
		var cell := (Vector2(p.x,p.z)-hill_origin)/grid_spacing
		var verge := PIT_EDGE+2.0 if paved_pit_side(i*STEP)!=0.0 else VERGE
		if pit_route!=null: verge = pit_level(i*STEP)
		var clearance := verge+(grid_spacing*sqrt(2.0) if terrain_margin<0 else terrain_margin)
		for z in range(maxi(0,floori(cell.y)-radius),mini(hill_rows,ceili(cell.y)+radius+1)):
			for x in range(maxi(0,floori(cell.x)-radius),mini(hill_columns,ceili(cell.x)+radius+1)):
				var distance := cell.distance_to(Vector2(x,z))*grid_spacing
				var limit := p.y+maxf(0.0,distance-clearance)*terrain_clearance_grade-0.35
				var index := z*hill_columns+x
				hill_heights[index] = minf(hill_heights[index],limit)
	# The road's own limits come first; the pit lane only lowers what they left.
	grade_to_pit_route(true)

# Levels the ground around a pit lane's own path. A triangle's corners lie up to a cell's diagonal
# away, so the level part is that much wider than on the banks beside the road.
func grade_to_pit_route(lower_only := false) -> void:
	if pit_route==null: return
	var level := 6.0+grid_spacing*sqrt(2.0)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var graded := pit_route.graded(hill_origin.x+x*grid_spacing,hill_origin.y+z*grid_spacing,hill_heights[k],0.35,level)
			hill_heights[k] = minf(graded,hill_heights[k]) if lower_only else graded

# Hillsides, with rolling terrain. Uplands are hills that climb away from the road, at most
# upland_rise metres above the rolling ground, fading in between upland_reach.x and
# upland_reach.y metres from the nearest part of the road and broken up by a broad noise. Within
# upland_reach.y of the road they climb no more steeply than upland_grade beyond the verge's
# clearance, so the road runs through a valley or a cutting rather than along a ridge. Fill grades the ground up toward the road: no
# lower than the road beyond the verge's clearance, falling away from it at most fill_grade, so
# the road sits on the land rather than on an embankment wherever no lower part of the road
# nearby holds the ground down. The defaults, 0, leave the ground as it is.
var upland_rise := 0.0
var upland_reach := Vector2(45.0,200.0)
var upland_grade := 0.3
var upland_seed := 0
var fill_grade := 0.0

func shape_hillsides() -> void:
	var count := hill_heights.size()
	var support := PackedFloat32Array()
	support.resize(count)
	support.fill(-INF)
	# Each vertex's distance from the nearest part of the road, out to upland_reach.y.
	var road_distance := PackedFloat32Array()
	road_distance.resize(count)
	road_distance.fill(upland_reach.y)
	var ceiling := PackedFloat32Array()
	ceiling.resize(count)
	ceiling.fill(INF)
	var radius := ceili(upland_reach.y/grid_spacing)
	# One centreline point in each cell's width is enough this far out.
	var stride := maxi(1,floori(grid_spacing/STEP))
	for i in range(0,centres.size()-1,stride):
		var p := centres[i]
		var cell := (Vector2(p.x,p.z)-hill_origin)/grid_spacing
		var verge := PIT_EDGE+2.0 if paved_pit_side(i*STEP)!=0.0 else VERGE
		if pit_route!=null: verge = pit_level(i*STEP)
		var clearance := verge+(grid_spacing*sqrt(2.0) if terrain_margin<0 else terrain_margin)
		for z in range(maxi(0,floori(cell.y)-radius),mini(hill_rows,ceili(cell.y)+radius+1)):
			for x in range(maxi(0,floori(cell.x)-radius),mini(hill_columns,ceili(cell.x)+radius+1)):
				var distance := cell.distance_to(Vector2(x,z))*grid_spacing
				if distance>upland_reach.y: continue
				var k := z*hill_columns+x
				road_distance[k] = minf(road_distance[k],distance)
				ceiling[k] = minf(ceiling[k],p.y+maxf(0.0,distance-clearance)*upland_grade-0.35)
				if fill_grade>0.0: support[k] = maxf(support[k],p.y-0.35-maxf(0.0,distance-clearance)*fill_grade)
	var relief := FastNoiseLite.new()
	relief.seed = upland_seed
	relief.frequency = 1.0/420.0
	relief.fractal_octaves = 3
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var lift := upland_rise*smoothstep(upland_reach.x,upland_reach.y,road_distance[k])
			lift *= clampf(0.6+0.6*relief.get_noise_2d(at.x,at.y),0.15,1.0)*upland_share(at)
			var raised := maxf(hill_heights[k]+lift,support[k])
			hill_heights[k] = minf(raised,maxf(ceiling[k],hill_heights[k]))

# Share of the uplands kept at a ground point (x, z): by default they flatten out around the
# start, where the paddock and car park stand.
func upland_share(at: Vector2) -> float:
	var start := road(LINE)
	return smoothstep(220.0,380.0,at.distance_to(Vector2(start.x,start.z)))

const BANK_STRIPS := 4

# Use the same cross section on both sides of a mesh join at pit entry and exit.
func bank_start(s: float, side: float) -> float:
	var start := VERGE
	if side==pit_side and pit_route!=null:
		var level := pit_level(s)
		for k in [8.0,16.0]: level = maxf(level,maxf(pit_level(s-k),pit_level(s+k))-k*0.17)
		start = level
	elif side==pit_side:
		var d := pit_approach(s)
		start = lerpf(PIT_EDGE+2.0,VERGE,smoothstep(0.0,32.0,maxf(-d,d-pit_length())))
	if boundaries!=null:
		var cell := boundaries.at(s,side)
		if cell.apron or cell.protected_exit:
			start = maxf(start,cell.wall+(3.8 if cell.protected_exit else 0.0))
	if side==pit_side: start = minf(start,pit_room(s))
	if embankment_reaches.size()==2:
		start = minf(start,embankment_reach_at(s,side))
	return start

func bank_point(s: float, side: float, start: float, width: float, fraction: float) -> Vector3:
	var point := road(s,side*lerpf(start,width,fraction))
	var base := forest_floor(road(s,side*width))
	var by_pits := side==pit_side and pit_route!=null
	# Beside the pit lane's own path the bank ends under the path, which has its own bank beyond.
	if by_pits and pit_room(s)<INF:
		var near := pit_route.nearest(base.x,base.z)
		if near.x<6.0: base.y = maxf(base.y,near.y-0.35)
	var blend := lerpf(fraction,smoothstep(0.0,1.0,fraction),0.3)
	var relief := base.y-point.y
	point.y = lerpf(point.y,base.y,blend)
	if venue!=null and fraction>0 and fraction<1 and width-start>6.0:
		# The first strip catches water. A cut into rising ground has a steeper
		# shoulder above the channel. Both ends stay welded to the surveyed ground.
		var phase := TAU*fposmod(s,length_m)/length_m
		var ripple := 0.12*sin(phase*33+side)+0.065*sin(phase*71-side)
		var channel := (0.16+0.08*(1.0-venue.dryness)) if fraction==0.25 else 0.0
		var cutting := clampf(relief*0.12,0.0,0.45)
		point.y += (ripple-cutting)*sin(PI*fraction)-channel
	# Where the hillside rises close to the track, keep the collision strips
	# and the foundations of trackside objects on the visible surface.
	if terrain_margin>=0.0 and fraction>0.0 and fraction<1.0:
		point.y = maxf(point.y,forest_floor(point).y+0.015)
	if by_pits and fraction>0.0:
		point.y = minf(point.y,pit_route.graded(point.x,point.z,point.y,0.35 if fraction>=1.0 else 0.15))
	return point

# Level verge out to VERGE metres, then the embankment down to the hillside.
func verge_floor(s: float, lane: float) -> Vector3:
	if absf(lane)<=VERGE: return road(s,lane)
	var side := signf(lane)
	var reach := embankment_reach_at(s,side)
	if rolling_terrain:
		var start := bank_start(s,side)
		if absf(lane)<=start: return road(s,lane)
		if absf(lane)>reach: return forest_floor(road(s,lane))
		var strip := (absf(lane)-start)/(reach-start)*BANK_STRIPS
		var k := floorf(strip)
		return bank_point(s,side,start,reach,k/BANK_STRIPS).lerp(
			bank_point(s,side,start,reach,(k+1.0)/BANK_STRIPS),strip-k)
	var top := road(s,side*VERGE)
	var bottom := forest_floor(road(s,side*reach))
	return top.lerp(bottom,clampf((absf(lane)-VERGE)/(reach-VERGE),0.0,1.0))

# The embankment slopes from the verge no steeper than EMBANKMENT_SLOPE (rise over run): where
# the road stands high above the hillside, as where it climbs away from a dip, it reaches further
# out than embankment_width, up to embankment_most metres from the centreline, so it is not a
# steep ridge. Each centreline point's reach on the left and right, eased along the lap.
const EMBANKMENT_SLOPE := 0.6
var embankment_most := 60.0
var embankment_reaches: Array[PackedFloat32Array] = []

func minimum_reach(s: float, side: float) -> float:
	if runoff_zones.is_empty() or boundaries==null or boundaries.at(s,side).zone<0: return embankment_width
	return maxf(embankment_width,wall_at(s,side)+RUNOFF_BANK)

# Metres of bank beyond the wall of a surveyed run-off area.
const RUNOFF_BANK := 13.5

# Holds the coarse ground below the level run-off areas.
func clear_runoff_heights() -> void:
	var radius := grid_spacing*sqrt(2.0)+1.0
	for zone: Array in runoff_zones:
		var side: float = zone[2]
		var s: float = LINE+zone[0]
		while s<LINE+zone[1]:
			var lane := BARRIER
			var wall := wall_at(s,side)
			while lane<wall+4.0:
				var at := road(s,side*lane)
				var cell := (Vector2(at.x,at.z)-hill_origin)/grid_spacing
				var reach := ceili(radius/grid_spacing)
				for z in range(maxi(0,floori(cell.y)-reach),mini(hill_rows,ceili(cell.y)+reach+1)):
					for x in range(maxi(0,floori(cell.x)-reach),mini(hill_columns,ceili(cell.x)+reach+1)):
						if cell.distance_to(Vector2(x,z))*grid_spacing<radius:
							hill_heights[z*hill_columns+x] = minf(hill_heights[z*hill_columns+x],at.y-0.35)
				lane += 8.0
			# Outside a tight bend the far edge of deep run-off covers more ground than the road.
			var along := road(s,side*wall).distance_to(road(s+4.0,side*wall))
			s += 4.0*minf(1.0,8.0/maxf(along,1.0))

func build_embankment_reaches() -> void:
	embankment_reaches.clear()
	for side: float in [-1.0,1.0]:
		var reach := PackedFloat32Array()
		for i in range(centres.size()):
			var s := i*STEP
			var top := road(s,side*VERGE).y
			var minimum := minimum_reach(s,side)
			var width := minimum
			for attempt in range(3):
				var drop := top-forest_floor(road(s,side*width)).y
				width = clampf(VERGE+drop/EMBANKMENT_SLOPE,minimum,maxf(minimum,embankment_most))
			reach.append(width)
		# The widest reach nearby, then eased, so the embankment's foot runs smoothly.
		var count := reach.size()
		for spread: int in [8,4,4]:
			var source := reach.duplicate()
			for i in range(count):
				var value := 0.0
				if spread==8:
					for j in range(-spread,spread+1): value = maxf(value,source[posmod(i+j,count)])
				else:
					for j in range(-spread,spread+1): value += source[posmod(i+j,count)]
					value /= spread*2+1
				reach[i] = value
		# At switchbacks an embankment can cross the next leg and form a
		# second collision surface above its asphalt. Stop before that kerb.
		for i in range(count-1):
			var s := i*STEP
			var start := bank_reach
			var margin := bank_reach+0.9
			var span := reach[i]-start
			for k in range(1,ceili(span/4.0)+1):
				var offset := minf(span,k*4.0)
				if not clear_of_road(road(s,side*(start+offset)),margin):
					reach[i] = start+maxf(0.0,offset-4.0)
					break
		# Beside the pit lane's own path the road's embankment ends under it, and the path has its own.
		if pit_route!=null and side==pit_side:
			for i in range(count):
				if pit_room(i*STEP)<60.0: reach[i] = minf(reach[i],maxf(pit_route.road_gaps[i],PIT_EDGE+8.0))
		# Limit the change in reach at neighbouring stations without widening it.
		for direction_step in [-1,1]:
			for k in range(count+24):
				var i := posmod(k*int(direction_step),count-1)
				reach[i] = minf(reach[i],reach[posmod(i-direction_step,count-1)]+STEP)
		# Where the wall of a surveyed run-off opens faster than that, the bank still starts outside it.
		if not runoff_zones.is_empty() and boundaries!=null:
			for i in range(count):
				if boundaries.at(i*STEP,side).zone>=0: reach[i] = maxf(reach[i],wall_at(i*STEP,side)+3.0)
		reach[count-1] = reach[0]
		embankment_reaches.append(reach)

# How far from the centreline the embankment reaches at station s on a side (-1 left, 1 right).
func embankment_reach_at(s: float, side: float) -> float:
	if embankment_reaches.is_empty(): return embankment_width
	var reach := embankment_reaches[0 if side<0 else 1]
	var t := fposmod(s,length_m)/STEP
	var i := mini(int(t),reach.size()-2)
	return lerpf(reach[i],reach[i+1],t-i)

func hill_vertex(x: int,z: int) -> Vector3:
	return Vector3(hill_origin.x+x*grid_spacing,hill_heights[z*hill_columns+x],hill_origin.y+z*grid_spacing)

func forest_floor(location: Vector3) -> Vector3:
	var uv := (Vector2(location.x,location.z)-hill_origin)/grid_spacing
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

# A yacht's hull and deck, about 12 m long, for the moored boats beside a harbour.
func yacht_hull() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := PackedVector2Array([Vector2(0,-6),Vector2(1.65,-3.4),Vector2(2,0),
		Vector2(1.8,5.2),Vector2(-1.8,5.2),Vector2(-2,0),Vector2(-1.65,-3.4)])
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		var top := Vector3(a.x,0.62,a.y)
		var next := Vector3(b.x,0.62,b.y)
		add_quad(surface,top,next,Vector3(a.x*0.62,-0.75,a.y*0.85),Vector3(b.x*0.62,-0.75,b.y*0.85))
		for vertex: Vector3 in [Vector3.UP*0.62,top,next]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	return surface.commit()

func add_ground_mesh(surface: SurfaceTool) -> void:
	surface.index()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_meshes.add_child(mesh)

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
