extends RefCounted

# Imola's stands: those OpenStreetMap maps (Map.STANDS) on their own outlines, and the temporary
# ones it lacks from the official 2025 seating map.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const RED := Color("#b32928")
const BLUE := Color("#305383")
const CONCRETE := Color("#928e88")
# The stands beside the main straight have rows of seats; the others step up the hillsides.
const STRAIGHT := ["I","M","A"]
const SECTION := 30.0
const ROW := 1.45
const MOST_DEPTH := 25.0
# No stand reaches nearer the centreline than this.
const LEAST_LANE := 20.0

# Open temporary stands that are on the official 2025 map and not on OpenStreetMap: [name, from,
# to, side], in metres from the start line, -1 left and 1 right. That map is a drawing, not to
# scale, so their places are estimates, good to about 40 m.
const ESTIMATED := [
	["V1",1135,1215,-1.0],["V2",1220,1313,-1.0],["V3",1370,1445,-1.0],["T2",2040,2120,1.0],
	["AM4",2745,2815,-1.0],["AM5",2930,3010,1.0],["G4",3420,3490,-1.0],
	["G1",3395,3465,1.0],["G2",3470,3550,1.0],["G3",3555,3635,1.0]
]
const ESTIMATED_LANE := 30.0
const ESTIMATED_ROWS := 5

static func build(track, mapped: Array) -> void:
	var terraces := Terraces.new(track,Tribune.new(RED).mat,CONCRETE)
	var heard := {}
	for stand: Array in mapped:
		var outline := PackedVector2Array()
		for i in range(0,stand[2].size(),2): outline.append(Vector2(stand[2][i],stand[2][i+1])*track.plan_scale)
		var name: String = stand[0]
		if name in STRAIGHT:
			straight_stand(track,outline,stand[1])
		else:
			# Tribuna R lies between two parts of the lap and faces the way out of Rivazza.
			var sections := facing_road(track,outline,track.bends[-1].y,track.length_m,-1.0) if name=="R" else along_outline(track,outline)
			terraces.bank(sections.map(func(p: Array): return [p[0].x/track.plan_scale,p[0].y/track.plan_scale,
				p[1].x/track.plan_scale,p[1].y/track.plan_scale]))
		keep_clear(track,outline)
		# One crowd sound for each stand, from the middle of its first part.
		if not heard.has(name): heard[name] = middle(outline)
	terraces.finish("HillsideStands")
	for site: Array in ESTIMATED:
		var count := maxi(1,roundi((site[2]-site[1])/SECTION))
		var length: float = float(site[2]-site[1])/count
		for k in range(count):
			var s: float = track.LINE+site[1]+(k+0.5)*length
			var lane: float = site[3]*ESTIMATED_LANE
			if track.in_building(track.flat(track.road(s,lane)),10.0): continue
			track.grandstand(s,lane,length-0.6,ESTIMATED_ROWS,BLUE if site[3]<0.0 else RED,false,true)
		heard[site[0]] = track.flat(track.road(track.LINE+(site[1]+site[2])*0.5,site[3]*ESTIMATED_LANE))
	for at: Vector2 in heard.values():
		track.crowd_spots.append(track.forest_floor(Vector3(at.x,0,at.y))+Vector3.UP*4.0)

# Rows of seats along the road over an outline's length, each section as near and as deep as the
# outline is at its middle.
static func straight_stand(track, outline: PackedVector2Array, covered: bool) -> void:
	var first := station_of(track,outline[0])
	var from := first.x
	var to := first.x
	for point in outline:
		# Counted from the first corner, since a stand may lie across the start of the lap.
		var s := first.x+wrapf(station_of(track,point).x-first.x,-track.length_m*0.5,track.length_m*0.5)
		from = minf(from,s)
		to = maxf(to,s)
	var side := signf(first.y)
	var count := maxi(1,roundi((to-from)/SECTION))
	var length := (to-from)/count
	for k in range(count):
		var s := from+(k+0.5)*length
		var reach := crossing(track,outline,s,side)
		if reach.is_empty(): continue
		var rows := clampi(roundi((reach[1]-reach[0])/ROW),3,8)
		track.grandstand(s,side*maxf(reach[0],LEAST_LANE),length-0.6,rows,RED,covered,true)

# Cross sections [front, rear] of a long outline, about every 20 m along the tightest box round
# it, the front being the long side nearer the road.
static func along_outline(track, outline: PackedVector2Array) -> Array:
	var least := INF
	var axis := Vector2.RIGHT
	var box := Rect2()
	for i in range(outline.size()):
		var along := (outline[(i+1)%outline.size()]-outline[i]).normalized()
		var turned := Transform2D(along,along.orthogonal(),Vector2.ZERO).affine_inverse()*outline
		var bounds := Rect2(turned[0],Vector2.ZERO)
		for point in turned: bounds = bounds.expand(point)
		if bounds.get_area()>=least: continue
		least = bounds.get_area()
		axis = along
		box = bounds
	var frame := Transform2D(axis,axis.orthogonal(),Vector2.ZERO)
	# The box's corners in order: two ends of one long side, then those of the other.
	var corners := [box.position,Vector2(box.end.x,box.position.y),Vector2(box.position.x,box.end.y),box.end]
	if box.size.y>box.size.x: corners = [corners[0],corners[2],corners[1],corners[3]]
	for i in range(4): corners[i] = frame*corners[i]
	if absf(station_of(track,(corners[0]+corners[1])*0.5).y)>absf(station_of(track,(corners[2]+corners[3])*0.5).y):
		corners = [corners[2],corners[3],corners[0],corners[1]]
	var sections := []
	var count := maxi(1,roundi(corners[0].distance_to(corners[1])/20.0))
	for k in range(count+1):
		var share := float(k)/count
		sections.append([corners[0].lerp(corners[1],share),corners[2].lerp(corners[3],share)])
	return sections

# Cross sections [front, rear] of an outline as seen from the road between two stations.
static func facing_road(track, outline: PackedVector2Array, from: float, to: float, side: float) -> Array:
	var sections := []
	var s := from
	while s<to:
		var reach := crossing(track,outline,s,side)
		if not reach.is_empty():
			sections.append([track.flat(track.road(s,side*reach[0])),track.flat(track.road(s,side*minf(reach[1],reach[0]+MOST_DEPTH)))])
		s += 12.0
	return sections

# The nearest stretch of an outline straight out from station s, as [near, far] metres from the
# centreline, or [] where it is not beside that station.
static func crossing(track, outline: PackedVector2Array, s: float, side: float) -> Array:
	var origin: Vector2 = track.flat(track.road(s))
	var found := []
	for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([origin,track.flat(track.road(s,side*90.0))]),outline):
		var a := origin.distance_to(part[0])
		var b := origin.distance_to(part[-1])
		if found.is_empty() or minf(a,b)<found[0]: found = [minf(a,b),maxf(a,b)]
	# Another part of the lap may be nearer.
	if found.is_empty() or absf(station_of(track,track.flat(track.road(s,side*found[0]))).y)<found[0]-1.0: return []
	return found

# The station nearest a ground point, and the point's lane there.
static func station_of(track, at: Vector2) -> Vector2:
	var best := INF
	var found := Vector2.ZERO
	var centres: PackedVector3Array = track.centres
	for i in range(centres.size()-1):
		var a := Vector2(centres[i].x,centres[i].z)
		var along := Vector2(centres[i+1].x,centres[i+1].z)-a
		var share := clampf((at-a).dot(along)/along.length_squared(),0.0,1.0)
		var offset := at-a-along*share
		if offset.length_squared()>=best: continue
		best = offset.length_squared()
		found = Vector2((i+share)*track.STEP,offset.length()*signf(along.cross(offset)))
	return found

static func middle(outline: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for point in outline: sum += point
	return sum/outline.size()

# Keeps trees, crowds and trackside pieces off a stand's ground.
static func keep_clear(track, outline: PackedVector2Array) -> void:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	track.building_outlines.append(outline)
	track.building_rects.append(bounds)
	track.taken_ground.append(bounds)
