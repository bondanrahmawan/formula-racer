extends RefCounted

# The stretches where a pit lane leaves the road's side and follows its own path, as Interlagos's
# does on its way in and inside the Senna S on its way out. Elsewhere the lane is measured from
# the road's centreline. Positions along it are metres into the pit lane, as pit_progress()
# gives them, so a car keeps its place on the lap; each stretch spreads them evenly over its path.

const STEP := 2.0
# Half the paved width, and the walls either side of it, from the middle of the path.
const HALF := 3.6
const WALL := 4.4
const OUTER_WALL := 4.9
# Ground this far from the path lies level with it, then rises or falls at most SLOPE.
const LEVEL := 10.0
const SLOPE := 0.5
const NEAR := 40.0
const CHUNK := 16
# Sideways and braking acceleration a car holds on the path, in m/s².
const GRIP := 9.0
const BRAKES := 7.0

class Stretch:
	var start: float
	var end: float
	var points := PackedVector3Array()
	var rights := PackedVector3Array()
	var speeds := PackedFloat32Array()
	# Distance from the path to the nearest part of the road's centreline.
	var gaps := PackedFloat32Array()
	# Metres driven along the path to each sample. Samples stand STEP apart along the road, and the
	# path can be much shorter or longer than the road beside it.
	var driven := PackedFloat32Array()
	var boxes: Array[Rect2] = []

var stretches: Array[Stretch] = []
var bounds := Rect2()
# Distance from each road station to the nearest part of the path.
var road_gaps := PackedFloat32Array()

# survey is the lane's middle on the plan, in game metres; ranges holds each stretch's ends.
func _init(course, survey: PackedVector2Array, ranges: Array[Vector2]) -> void:
	road_gaps.resize(course.centres.size())
	road_gaps.fill(INF)
	var along := PackedFloat32Array([0.0])
	for i in range(1,survey.size()): along.append(along[i-1]+survey[i].distance_to(survey[i-1]))
	for ends in ranges: stretches.append(_lay(course,survey,along,ends))
	bounds = stretches[0].boxes[0]
	for stretch in stretches:
		for box in stretch.boxes: bounds = bounds.merge(box)

static func _nearest_along(survey: PackedVector2Array, along: PackedFloat32Array, at: Vector2) -> float:
	var best := INF
	var result := 0.0
	for i in range(survey.size()-1):
		var p := Geometry2D.get_closest_point_to_segment(at,survey[i],survey[i+1])
		if at.distance_squared_to(p)<best:
			best = at.distance_squared_to(p)
			result = along[i]+survey[i].distance_to(p)
	return result

static func _at_along(survey: PackedVector2Array, along: PackedFloat32Array, u: float) -> Vector2:
	var i := clampi(along.bsearch(u)-1,0,survey.size()-2)
	return survey[i].lerp(survey[i+1],(u-along[i])/maxf(along[i+1]-along[i],0.001))

static func _eased(values: PackedVector3Array, reach: int) -> PackedVector3Array:
	var result := values.duplicate()
	for i in range(values.size()):
		var total := Vector3.ZERO
		var weights := 0.0
		for j in range(maxi(0,i-reach),mini(values.size(),i+reach+1)):
			var w := exp(-2.0*pow(2.0*(j-i)/reach,2)*0.5)
			total += values[j]*w
			weights += w
		result[i] = total/weights
	return result

func _lay(course, survey: PackedVector2Array, along: PackedFloat32Array, ends: Vector2) -> Stretch:
	const EXTRA := 30
	var join: float = course.pit_path_join
	var stretch := Stretch.new()
	stretch.start = ends.x
	stretch.end = ends.y
	var origin: float = course.LINE+course.pit_from
	var count := roundi((ends.y-ends.x)/STEP)
	var first: Vector3 = course.road(origin+ends.x,course.pit_lane_at(ends.x))
	var last: Vector3 = course.road(origin+ends.y,course.pit_lane_at(ends.y))
	var from := _nearest_along(survey,along,Vector2(first.x,first.z))
	var to := _nearest_along(survey,along,Vector2(last.x,last.z))
	var first_shift := Vector2(first.x,first.z)-_at_along(survey,along,from)
	var last_shift := Vector2(last.x,last.z)-_at_along(survey,along,to)
	var beside := PackedVector3Array()
	var path := PackedVector3Array()
	for k in range(-EXTRA,count+EXTRA+1):
		var d := ends.x+k*STEP
		beside.append(course.road(origin+d,course.pit_lane_at(d)))
		if k<0 or k>count: path.append(beside[-1])
		else:
			var at := _at_along(survey,along,lerpf(from,to,float(k)/count))
			at += first_shift*(1.0-smoothstep(0.0,60.0,k*STEP))+last_shift*(1.0-smoothstep(0.0,60.0,(count-k)*STEP))
			path.append(Vector3(at.x,0,at.y))
	path = _eased(path,8)
	# The path lies level with the road beside it, eased where it is too far from it to matter.
	var stations: int = course.centres.size()-1
	var low := floori((origin+ends.x-60.0)/STEP)
	var high := ceili((origin+ends.y+60.0)/STEP)
	var heights := PackedVector3Array()
	for k in range(path.size()):
		var p := path[k]
		var best := INF
		var nearest := low
		for raw in range(low,high+1):
			var i := posmod(raw,stations)
			var c: Vector3 = course.centres[i]
			var gap := Vector2(p.x-c.x,p.z-c.z).length()
			if gap<best:
				best = gap
				nearest = i
			if k>=EXTRA and k<=count+EXTRA and gap<road_gaps[i]: road_gaps[i] = gap
		heights.append(Vector3(course.road(nearest*STEP,course.pit_side*best).y,best,0))
	road_gaps[stations] = road_gaps[0]
	var eased := _eased(heights,34)
	for k in range(count+1):
		var j := k+EXTRA
		var inset := minf(k,count-k)*STEP
		var p := beside[j].lerp(path[j],smoothstep(0.0,join,inset))
		var level := lerpf(heights[j].x,eased[j].x,smoothstep(course.pit_path_level.x,course.pit_path_level.y,heights[j].y))
		p.y = lerpf(beside[j].y,level,smoothstep(0.0,join,inset))
		stretch.points.append(p)
		stretch.gaps.append(heights[j].y)
	for k in range(count+1):
		if k==0 or k==count:
			stretch.rights.append(course.across(origin+ends.x+k*STEP))
			continue
		var ahead := stretch.points[k+1]-stretch.points[k-1]
		stretch.rights.append(Vector3(-ahead.z,0,ahead.x).normalized())
	stretch.driven.append(0.0)
	for k in range(1,count+1): stretch.driven.append(stretch.driven[k-1]+stretch.points[k].distance_to(stretch.points[k-1]))
	for k in range(count+1):
		var a := stretch.rights[maxi(0,k-3)]
		var b := stretch.rights[mini(count,k+3)]
		var span := stretch.driven[mini(count,k+3)]-stretch.driven[maxi(0,k-3)]
		stretch.speeds.append(minf(90.0,sqrt(GRIP/maxf(a.angle_to(b)/span,0.0001))))
	for k in range(count-1,-1,-1):
		stretch.speeds[k] = minf(stretch.speeds[k],sqrt(stretch.speeds[k+1]**2+2.0*BRAKES*(stretch.driven[k+1]-stretch.driven[k])))
	for k in range(0,count,CHUNK):
		var box := Rect2(Vector2(stretch.points[k].x,stretch.points[k].z),Vector2.ZERO)
		for j in range(k+1,mini(k+CHUNK,count)+1): box = box.expand(Vector2(stretch.points[j].x,stretch.points[j].z))
		stretch.boxes.append(box.grow(NEAR))
	return stretch

# The stretch d metres into the pit lane falls on, or null beside the road.
func stretch_at(d: float) -> Stretch:
	for stretch in stretches:
		if d>=stretch.start and d<=stretch.end: return stretch
	return null

# How far from the path the wall on the road's side stands at a sample. Where the two are close it
# stays in line with the pit wall.
static func inside(stretch: Stretch, k: int) -> float:
	return clampf(stretch.gaps[k]-10.2,1.8,WALL)

# The middle of the path and its level axes: x to the driver's right, z behind.
static func pose(stretch: Stretch, d: float) -> Transform3D:
	var t := clampf((d-stretch.start)/STEP,0.0,stretch.points.size()-1.0)
	var i := mini(int(t),stretch.points.size()-2)
	var right := stretch.rights[i].lerp(stretch.rights[i+1],t-i).normalized()
	return Transform3D(Basis(right,Vector3.UP,right.cross(Vector3.UP)),stretch.points[i].lerp(stretch.points[i+1],t-i))

# Metres into the pit lane of a car last seen at previous; it runs past the ends of the stretch.
static func progress(stretch: Stretch, position: Vector3, previous: float) -> float:
	var middle := floori((previous-stretch.start)/STEP)
	var last := stretch.points.size()-2
	var result := previous
	for reach: int in [3,10]:
		var best := INF
		var nearest := middle
		for i in range(clampi(middle-reach,0,last),clampi(middle+reach,0,last)+1):
			var a := stretch.points[i]
			var way := Vector2(stretch.points[i+1].x-a.x,stretch.points[i+1].z-a.z)
			var f := Vector2(position.x-a.x,position.z-a.z).dot(way)/way.length_squared()
			f = clampf(f,-INF if i==0 else 0.0,INF if i==last else 1.0)
			var gap := Vector2(a.x+way.x*f-position.x,a.z+way.y*f-position.z).length_squared()
			if gap<best:
				best = gap
				nearest = i
				result = stretch.start+(i+f)*STEP
		if best<64.0 and absi(nearest-middle)<reach: break
	return result

# The speed the path's bends allow d metres into the pit lane, on it and braking for it.
# How far a point at an end of a stretch moves so its surface runs on under the ordinary lane,
# whose own pieces end up to one STEP short of it.
static func overlap(stretch: Stretch, first: bool) -> Vector3:
	var last := stretch.points.size()-1
	var way := (stretch.points[0]-stretch.points[1]) if first else (stretch.points[last]-stretch.points[last-1])
	return way.normalized()*2.5+Vector3.DOWN*0.015

# How much further than d a car has driven d metres into the pit lane as the road counts them;
# negative where the path is shorter than the road.
func extra(d: float) -> float:
	var total := 0.0
	for stretch in stretches:
		if d<=stretch.start: break
		var t := minf((d-stretch.start)/STEP,stretch.driven.size()-1.0)
		var i := mini(int(t),stretch.driven.size()-2)
		total += lerpf(stretch.driven[i],stretch.driven[i+1],t-i)-t*STEP
	return total

func speed_at(d: float) -> float:
	var limit := INF
	for stretch in stretches:
		if d>stretch.end or d<stretch.start-250.0: continue
		if d<=stretch.start: limit = minf(limit,sqrt(stretch.speeds[0]**2+2.0*BRAKES*(stretch.start-d)))
		else:
			var t := (d-stretch.start)/STEP
			var i := mini(int(t),stretch.speeds.size()-2)
			limit = minf(limit,lerpf(stretch.speeds[i],stretch.speeds[i+1],t-i))
	return limit

# The distance from a point on the plan to the nearest part of the path, and the path's height
# there; the distance is INF beyond NEAR.
func nearest(x: float, z: float) -> Vector2:
	var at := Vector2(x,z)
	if not bounds.has_point(at): return Vector2(INF,0)
	var best := NEAR*NEAR
	var height := NAN
	for stretch in stretches:
		var points := stretch.points
		for c in range(stretch.boxes.size()):
			if not stretch.boxes[c].has_point(at): continue
			for i in range(c*CHUNK,mini((c+1)*CHUNK,points.size()-1)):
				var a := points[i]
				var b := points[i+1]
				var way := Vector2(b.x-a.x,b.z-a.z)
				var f := clampf(Vector2(x-a.x,z-a.z).dot(way)/way.length_squared(),0.0,1.0)
				var gap := Vector2(a.x+way.x*f-x,a.z+way.y*f-z).length_squared()
				if gap<best:
					best = gap
					height = lerpf(a.y,b.y,f)
	return Vector2(INF,0) if is_nan(height) else Vector2(sqrt(best),height)

# Ground height at a point once it is graded to the path: level near it, sunk below its surface.
func graded(x: float, z: float, height: float, sunk: float, level := LEVEL) -> float:
	var near := nearest(x,z)
	if near.x==INF: return height
	var spread := maxf(0.0,near.x-level)*SLOPE
	return clampf(height,near.y-sunk-spread,near.y-sunk+spread)
