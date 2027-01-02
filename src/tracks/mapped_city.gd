extends "res://src/tracks/hill_track.gd"

# A street circuit among buildings mapped from OpenStreetMap: each building's outline raised to its
# height, with windows drawn by the facade shader (facade.gdshader), cut back from the road and the
# pit garages. A circuit passes its footprints, as its buildings file lists them, and its wall
# colours to build_buildings().
const FACADE_SHADER := preload("res://src/tracks/facade.gdshader")

static func flat(location: Vector3) -> Vector2:
	return Vector2(location.x,location.z)

# The circuit's elevation grid, read on first use from the DEM_* constants of its Map script:
# heights row by row, DEM_STEP plan metres apart from DEM_ORIGIN.
var dem_heights: Array = []
var dem_origin := Vector2.ZERO
var dem_step := 1.0
var dem_columns := 0
var dem_rows := 0

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	apply_dem_hills()

# Blends the terrain more than 55 m from the road into the elevation grid, keeping the road's
# clearance and smooth embankments. It bakes into the terrain grid, so it costs nothing while racing.
func apply_dem_hills() -> void:
	var count := hill_heights.size()
	var road_dist := PackedFloat32Array()
	road_dist.resize(count)
	road_dist.fill(180.0)
	var ceiling := PackedFloat32Array()
	ceiling.resize(count)
	ceiling.fill(INF)
	var radius := ceili(180.0/grid_spacing)
	var stride := maxi(1,floori(grid_spacing/STEP))
	for i in range(0,centres.size()-1,stride):
		var p := centres[i]
		var cell := (Vector2(p.x,p.z)-hill_origin)/grid_spacing
		var verge := PIT_EDGE+2.0 if paved_pit_side(i*STEP)!=0.0 else VERGE
		var clearance := verge+grid_spacing*sqrt(2.0)
		for z in range(maxi(0,floori(cell.y)-radius),mini(hill_rows,ceili(cell.y)+radius+1)):
			for x in range(maxi(0,floori(cell.x)-radius),mini(hill_columns,ceili(cell.x)+radius+1)):
				var d := cell.distance_to(Vector2(x,z))*grid_spacing
				if d>180.0: continue
				var k := z*hill_columns+x
				if d<road_dist[k]: road_dist[k] = d
				var lim := p.y+maxf(0.0,d-clearance)*terrain_clearance_grade-0.35
				if lim<ceiling[k]: ceiling[k] = lim
	for z in range(hill_rows):
		for x in range(hill_columns):
			var k := z*hill_columns+x
			var w := smoothstep(55.0,165.0,road_dist[k])
			if w<=0.0: continue
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var dem_y := sample_dem(at/plan_scale)
			var blended := lerpf(hill_heights[k],dem_y,w)
			hill_heights[k] = minf(blended,ceiling[k])

# The elevation grid's height at a point in plan metres, interpolated between its nearest samples.
func sample_dem(plan_pos: Vector2) -> float:
	if dem_heights.is_empty():
		var map = get_script().Map
		dem_heights = map.DEM_HEIGHTS
		dem_origin = map.DEM_ORIGIN
		dem_step = map.DEM_STEP
		dem_columns = map.DEM_COLS
		dem_rows = map.DEM_ROWS
	var uv := (plan_pos-dem_origin)/dem_step
	var x := clampi(floori(uv.x),0,dem_columns-2)
	var z := clampi(floori(uv.y),0,dem_rows-2)
	var fx := clampf(uv.x-x,0.0,1.0)
	var fz := clampf(uv.y-z,0.0,1.0)
	var a: float = dem_heights[z*dem_columns+x]
	var b: float = dem_heights[z*dem_columns+x+1]
	var c: float = dem_heights[(z+1)*dem_columns+x]
	var d: float = dem_heights[(z+1)*dem_columns+x+1]
	return lerpf(lerpf(a,b,fx),lerpf(c,d,fx),fz)

# The buildings, as world outlines clear of the road, and their bounding boxes.
const BUILDING_BUCKET := 64.0
var building_outlines: Array[PackedVector2Array] = []
var building_rects: Array[Rect2] = []
var building_cells := {}
var _indexed_building_count := 0
var _indexed_last_rect := Rect2()
var facade_material: ShaderMaterial
var _road_bands: Array[PackedVector2Array] = []
var _road_band_rects: Array[Rect2] = []

func set_ultra_scenery(on: bool) -> void:
	super.set_ultra_scenery(on)
	if facade_material!=null and facade_material.shader==FACADE_SHADER:
		facade_material.set_shader_parameter("ultra_detail",on)

func _sync_building_cells() -> void:
	var n := building_rects.size()
	if n==_indexed_building_count and (n==0 or building_rects[n-1]==_indexed_last_rect):
		return
	var start := 0
	if n>_indexed_building_count and _indexed_building_count>0 and building_rects[_indexed_building_count-1]==_indexed_last_rect:
		start = _indexed_building_count
	else:
		building_cells.clear()
	for idx in range(start,n):
		var bounds := building_rects[idx]
		var low_cell := Vector2i((bounds.position/BUILDING_BUCKET).floor())
		var high_cell := Vector2i((bounds.end/BUILDING_BUCKET).floor())
		for cx in range(low_cell.x,high_cell.x+1):
			for cz in range(low_cell.y,high_cell.y+1):
				var bkey := Vector2i(cx,cz)
				if not building_cells.has(bkey): building_cells[bkey] = []
				building_cells[bkey].append(idx)
	_indexed_building_count = n
	_indexed_last_rect = building_rects[n-1] if n>0 else Rect2()

func in_building(at: Vector2, margin: float) -> bool:
	if building_rects.is_empty(): return false
	_sync_building_cells()
	var pad := maxf(margin,0.0)
	var low := Vector2i(((at-Vector2.ONE*pad)/BUILDING_BUCKET).floor())
	var high := Vector2i(((at+Vector2.ONE*pad)/BUILDING_BUCKET).floor())
	if low==high:
		for k: int in building_cells.get(low,[]):
			if not building_rects[k].grow(margin).has_point(at): continue
			var outline := building_outlines[k]
			if Geometry2D.is_point_in_polygon(at,outline): return true
			if margin<=0.0: continue
			for j in range(outline.size()):
				if at.distance_to(Geometry2D.get_closest_point_to_segment(at,outline[j],outline[(j+1)%outline.size()]))<margin: return true
		return false
	var seen := {}
	for cx in range(low.x,high.x+1):
		for cz in range(low.y,high.y+1):
			for k: int in building_cells.get(Vector2i(cx,cz),[]):
				if seen.has(k): continue
				seen[k] = true
				if not building_rects[k].grow(margin).has_point(at): continue
				var outline := building_outlines[k]
				if Geometry2D.is_point_in_polygon(at,outline): return true
				if margin<=0.0: continue
				for j in range(outline.size()):
					if at.distance_to(Geometry2D.get_closest_point_to_segment(at,outline[j],outline[(j+1)%outline.size()]))<margin: return true
	return false

# The road keeps this far clear of every building, beyond the walls where they stand back at the
# escape roads, and the pit straight further, past its garages.
const BUILDING_GAP := BARRIER+3.0
const PIT_BUILDING_GAP := PIT_EDGE+PIT_GARAGE_DEPTH+2.0

# The buildings from OpenStreetMap, each its own outline raised to its height, with the road's
# band cut out of any that the map puts too near it. They are one mesh for each square of ground,
# drawn with the facade shader.
const BUILDING_CELL := 160.0
func build_buildings(footprints: Array, facades: Array) -> void:
	facade_material = ShaderMaterial.new()
	facade_material.shader = FACADE_SHADER
	facade_material.set_shader_parameter("night",night)
	facade_material.set_shader_parameter("wet",wet)
	_build_road_bands()
	var surfaces := {}
	var half := Vector2(ground_size.x,ground_size.z)*0.5-Vector2(20,20)
	var middle := Vector2(ground_centre.x,ground_centre.z)
	var number := 0
	for item: Array in footprints:
		number += 1
		var flat_points: Array = item[3]
		var outline := PackedVector2Array()
		for k in range(0,flat_points.size(),2): outline.append(Vector2(flat_points[k],flat_points[k+1])*plan_scale)
		var centre := Vector2.ZERO
		for point in outline: centre += point
		centre /= outline.size()
		if absf(centre.x-middle.x)>half.x or absf(centre.y-middle.y)>half.y: continue
		for piece in clear_of_road_pieces(outline):
			add_building(surfaces,piece,item[0],item[1],facades[item[2]],number)
	var buildings_root := Node3D.new()
	buildings_root.name = "Buildings"
	add_child(buildings_root)
	surface_roots.append(buildings_root)
	for key: Vector2i in surfaces:
		var surface: SurfaceTool = surfaces[key]
		surface.index()
		var mesh := MeshInstance3D.new()
		mesh.name = "Buildings%d_%d" % [key.x,key.y]
		mesh.mesh = surface.commit()
		mesh.material_override = facade_material
		buildings_root.add_child(mesh)

# Precomputes compact road exclusion polygons (normal road runs and pit-straight runs) with
# their 2D bounding boxes once per build so clear_of_road_pieces() never scans centres or
# recomputes offset_polyline() per building.
func _build_road_bands() -> void:
	_road_bands.clear()
	_road_band_rects.clear()
	const CHUNK_PTS := 40
	var run := PackedVector2Array()
	var run_gap := 0.0
	for i in range(0,centres.size(),2):
		var at := Vector2(centres[i].x,centres[i].z)
		var into := pit_progress(i*STEP)
		var gap := PIT_BUILDING_GAP if into<=pit_length() and (pit_route==null or pit_stretch(i*STEP)==null and into>=pit_taper and into<=pit_length()-pit_merge()) else BUILDING_GAP
		if not run.is_empty() and gap!=run_gap:
			_append_road_band(run,run_gap)
			run = PackedVector2Array()
		run.append(at)
		run_gap = gap
		if run.size()>=CHUNK_PTS:
			_append_road_band(run,run_gap)
			run = PackedVector2Array([at])
	_append_road_band(run,run_gap)
	if pit_route==null: return
	for stretch in pit_route.stretches:
		run = PackedVector2Array()
		for point in stretch.points: run.append(Vector2(point.x,point.z))
		_append_road_band(run,PitRoute.OUTER_WALL+2.5)

func _append_road_band(run: PackedVector2Array, gap: float) -> void:
	if run.is_empty(): return
	if run.size()==1: run.append(run[0]+Vector2(0.01,0))
	for band in Geometry2D.offset_polyline(run,gap,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
		if band.is_empty(): continue
		var rect := Rect2(band[0],Vector2.ZERO)
		for pt in band: rect = rect.expand(pt)
		_road_bands.append(band)
		_road_band_rects.append(rect)

# The parts of outline that lie clear of the road: BUILDING_GAP from it, and PIT_BUILDING_GAP
# from the pit straight.
func clear_of_road_pieces(outline: PackedVector2Array) -> Array[PackedVector2Array]:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	var bound_center := bounds.get_center()
	var bound_radius := bounds.size.length()*0.5
	if clear_of_road(Vector3(bound_center.x,0.0,bound_center.y),bound_radius+PIT_BUILDING_GAP+STEP*3.0) and (pit_route==null or not pit_route.bounds.intersects(bounds)):
		return [outline]
	if _road_bands.is_empty(): _build_road_bands()
	var pieces: Array[PackedVector2Array] = [outline]
	for k in range(_road_bands.size()):
		if not _road_band_rects[k].intersects(bounds): continue
		var kept: Array[PackedVector2Array] = []
		for piece in pieces:
			kept.append_array(Geometry2D.clip_polygons(piece,_road_bands[k]))
		pieces = kept
		if pieces.is_empty(): break
	return pieces

# One building: walls from just below the ground's lowest point under it (or from its underside,
# for a part held up off the ground) to its height above the ground's highest point, and a flat
# roof.
func add_building(surfaces: Dictionary, outline: PackedVector2Array, height: float, underside: float, colour: Color, number: int) -> void:
	var low := INF
	var high := -INF
	for point in outline:
		var y := forest_floor(Vector3(point.x,0,point.y)).y
		low = minf(low,y)
		high = maxf(high,y)
	add_walls(surfaces,outline,low,low-0.6 if underside<=0.0 else high+underside,high+height,colour,number)

# A building's walls from foot to top, with storeys counted from low, and its roof. One under
# 40 square metres is left out.
func add_walls(surfaces: Dictionary, outline: PackedVector2Array, low: float, foot: float, top: float, colour: Color, number: int) -> void:
	var area := 0.0
	for k in range(outline.size()): area += outline[k].cross(outline[(k+1)%outline.size()])
	if absf(area)*0.5<40.0: return
	if illumination!=null: illumination.structure(outline,top-low)
	if area<0.0: outline.reverse()
	var centre := outline[0]
	var cell_size := static_cell_size if static_cell_size>0.0 else BUILDING_CELL
	var key := Vector2i(floori(centre.x/cell_size),floori(centre.y/cell_size))
	if not surfaces.has(key):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[key] = fresh
	var surface: SurfaceTool = surfaces[key]
	# Fade the shade at street level up the wall. Raised floors stay open to light.
	var foot_colour := colour.darkened(0.14) if foot<=low else colour
	var seed_value := float(number)*0.618
	var along := 0.0
	for k in range(outline.size()):
		var a := outline[k]
		var b := outline[(k+1)%outline.size()]
		var edge := b-a
		var normal := Vector3(edge.y,0,-edge.x).normalized()
		var corners := [Vector3(a.x,top,a.y),Vector3(b.x,top,b.y),Vector3(b.x,foot,b.y),Vector3(a.x,foot,a.y)]
		var uvs := [Vector2(along,top-low),Vector2(along+edge.length(),top-low),Vector2(along+edge.length(),foot-low),Vector2(along,foot-low)]
		# Clockwise as seen from outside, which faces the wall outward.
		for index in [0,2,1,0,3,2]:
			surface.set_color(foot_colour if index>=2 else colour)
			surface.set_normal(normal)
			surface.set_uv(uvs[index])
			surface.set_uv2(Vector2(seed_value,top-low))
			surface.add_vertex(corners[index])
		along += edge.length()
	var roof := colour.darkened(0.3)
	var triangles := Geometry2D.triangulate_polygon(outline)
	for t in range(0,triangles.size(),3):
		var p: Array[Vector2] = [outline[triangles[t]],outline[triangles[t+1]],outline[triangles[t+2]]]
		if (p[1]-p[0]).cross(p[2]-p[0])<0.0: p = [p[0],p[2],p[1]]
		for point in p:
			surface.set_color(roof)
			surface.set_normal(Vector3.UP)
			surface.set_uv(Vector2(0,-10))
			surface.set_uv2(Vector2(seed_value,top-low))
			surface.add_vertex(Vector3(point.x,top,point.y))
	building_outlines.append(outline)
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	building_rects.append(bounds)

# No floodlight mast stands in a building.
# A roof slab held up off the ground: its underside underside metres above the highest ground
# under it, thickness metres deep, plain (no windows) and closed below, since it is seen from
# under it.
func add_canopy(surfaces: Dictionary, outline: PackedVector2Array, underside: float, thickness: float, colour: Color) -> void:
	var area := 0.0
	for k in range(outline.size()): area += outline[k].cross(outline[(k+1)%outline.size()])
	if area<0.0: outline.reverse()
	var high := -INF
	for point in outline: high = maxf(high,forest_floor(Vector3(point.x,0,point.y)).y)
	var bottom := high+underside
	var top := bottom+thickness
	var key := Vector2i(floori(outline[0].x/BUILDING_CELL),floori(outline[0].y/BUILDING_CELL))
	if not surfaces.has(key):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[key] = fresh
	var surface: SurfaceTool = surfaces[key]
	var plain := Vector2(0,-10)
	for k in range(outline.size()):
		var a := outline[k]
		var b := outline[(k+1)%outline.size()]
		var edge := b-a
		var normal := Vector3(edge.y,0,-edge.x).normalized()
		var corners := [Vector3(a.x,top,a.y),Vector3(b.x,top,b.y),Vector3(b.x,bottom,b.y),Vector3(a.x,bottom,a.y)]
		for index in [0,2,1,0,3,2]:
			surface.set_color(colour.darkened(0.1))
			surface.set_normal(normal)
			surface.set_uv(plain)
			surface.add_vertex(corners[index])
	var triangles := Geometry2D.triangulate_polygon(outline)
	for t in range(0,triangles.size(),3):
		var p: Array[Vector2] = [outline[triangles[t]],outline[triangles[t+1]],outline[triangles[t+2]]]
		if (p[1]-p[0]).cross(p[2]-p[0])<0.0: p = [p[0],p[2],p[1]]
		for point in p:
			surface.set_color(colour)
			surface.set_normal(Vector3.UP)
			surface.set_uv(plain)
			surface.add_vertex(Vector3(point.x,top,point.y))
		for point in [p[0],p[2],p[1]]:
			surface.set_color(colour.darkened(0.3))
			surface.set_normal(Vector3.DOWN)
			surface.set_uv(plain)
			surface.add_vertex(Vector3(point.x,bottom,point.y))

func mast_allowed(base: Vector3) -> bool:
	return not in_building(flat(base),2.0)

func set_night(value: bool) -> void:
	super.set_night(value)
	if facade_material!=null: facade_material.set_shader_parameter("night",value)

func set_wet(value: bool) -> void:
	super.set_wet(value)
	if facade_material!=null: facade_material.set_shader_parameter("wet",value)

# The station nearest a ground point and the point's lane there, as ImolaStands.station_of() gives
# them, looking only at the centreline within NEAR_REACH metres: searching the whole lap for every
# point slows the circuit's loading.
const ImolaStands := preload("res://src/tracks/imola_stands.gd")
const NEAR_REACH := 200.0
var station_buckets := {}
func station_near(at: Vector2) -> Vector2:
	if station_buckets.is_empty():
		for i in range(centres.size()-1):
			var key := Vector2i(floori(centres[i].x/ROAD_BUCKET),floori(centres[i].z/ROAD_BUCKET))
			if not station_buckets.has(key): station_buckets[key] = []
			station_buckets[key].append(i)
	var best := INF
	var found := Vector2.ZERO
	var reach := ceili(NEAR_REACH/ROAD_BUCKET)
	var home := Vector2i((at/ROAD_BUCKET).floor())
	for z in range(home.y-reach,home.y+reach+1):
		for x in range(home.x-reach,home.x+reach+1):
			for i: int in station_buckets.get(Vector2i(x,z),[]):
				var a := Vector2(centres[i].x,centres[i].z)
				var along := Vector2(centres[i+1].x,centres[i+1].z)-a
				var share := clampf((at-a).dot(along)/along.length_squared(),0.0,1.0)
				var offset := at-a-along*share
				if offset.length_squared()>=best: continue
				best = offset.length_squared()
				found = Vector2((i+share)*STEP,offset.length()*signf(along.cross(offset)))
	return found if best<INF else ImolaStands.station_of(self,at)

# One of the light steel gantries over the road: a leg behind each wall and an open truss.
func build_gantry(s: float) -> void:
	var paint := material(Color.WHITE)
	var steel := Color("#8fa9ba")
	var off := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var right := flat(across(s)).normalized()
	var basis := Basis(Vector3(right.x,0,right.y),Vector3.UP,Vector3(right.x,0,right.y).cross(Vector3.UP))
	var reach := [-(wall_at(s,-1.0)+1.2),wall_at(s,1.0)+1.2]
	var deck := road(s).y+7.2
	for lane: float in reach:
		var foot := forest_floor(road(s,lane))
		scenery.add_box(Vector3(0.5,deck+1.6-foot.y+1.0,0.9),Transform3D(basis,Vector3(foot.x,(deck+1.6+foot.y-1.0)*0.5,foot.z)),paint,off,true,steel)
	var middle := road(s,(reach[0]+reach[1])*0.5)
	var width: float = reach[1]-reach[0]
	for height: float in [0.0,1.5]:
		scenery.add_box(Vector3(width,0.2,0.9),Transform3D(basis,Vector3(middle.x,deck+height,middle.z)),paint,off,false,steel)
	var bays := roundi(width/3.0)
	for k in range(bays):
		var lean := Basis(basis.z,(PI*0.25 if k%2==0 else -PI*0.25))*basis
		var at := middle+basis.x*((k+0.5)/bays-0.5)*width
		scenery.add_box(Vector3(0.14,2.1,0.14),Transform3D(lean,Vector3(at.x,deck+0.75,at.z)),paint,off,false,steel)
