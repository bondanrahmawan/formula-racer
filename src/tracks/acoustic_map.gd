extends RefCounted

# Forest, stand, overhead structure and street enclosure. Sample once after
# planting. Only the listener needs the full mix, other cars just need wind.
var zones := PackedVector4Array()
var exposure := PackedFloat32Array()
var scale: float

func _init(course) -> void:
	var n := ceili(course.length_m/4.0)
	scale = n/course.length_m
	var pavement = course.pavement_profile
	var city: bool = course.has_method("in_building")
	for i in range(n):
		var s := i/scale
		var at: Vector3 = course.road(s)
		var stand := 0.0
		for spot: Vector3 in course.crowd_spots:
			stand = maxf(stand,1.0-smoothstep(25,100,spot.distance_to(at)))
		var forest := 0.0
		var urban := 0.0
		var walls := 0.0
		for side: float in [-1.0,1.0]:
			walls += 0.5*(1.0-smoothstep(7,24,course.wall_at(s,side)))
			for lane: float in [16.0,25.0,35.0]:
				var p: Vector3 = course.road(s,side*lane)
				var xy := Vector2(p.x,p.z)
				if pavement.trees.has(Vector2i((xy/12.0).floor())): forest += 0.25
				if city and course.in_building(xy,6.0): urban += 0.22
		if course.circuit_id=="baku":
			var castle := smoothstep(course.bends[7].x-48,course.bends[7].x,s)*(1.0-smoothstep(course.bends[10].y,course.bends[11].y,s))
			urban = maxf(urban,castle)
			walls = maxf(walls,castle)
		elif course.circuit_id=="singapore" and not course.on_bridge(s):
			var blocks := smoothstep(course.bends[4].x,course.bends[5].x,s)*(1.0-smoothstep(course.bends[10].x,course.bends[11].x,s))
			urban = maxf(urban,0.94*blocks)
		if course.circuit_id=="mexico":
			# Both banks reflect the engine through the stadium. Keep
			# the sky open and release the reflection on the T16 exit.
			var bowl := smoothstep(course.bends[11].x,course.bends[12].x,s)*(1.0-smoothstep(course.bends[14].y,course.bends[15].y,s))
			stand = maxf(stand,bowl)
			walls = maxf(walls,bowl)
			urban = maxf(urban,0.55*bowl)
		if course.boundaries.street: urban = maxf(urban,0.8*walls)
		var roof: float = course.tunnel_cover(s)
		for span: Vector2 in pavement.spans:
			var gap := absf(wrapf(s-span.x,-course.length_m*0.5,course.length_m*0.5))
			roof = maxf(roof,1.0-smoothstep(span.y,span.y+6.0,gap))
		forest = minf(forest,1)
		urban = minf(urban,1)
		zones.append(Vector4(forest,stand,roof,urban))
		exposure.append(maxf(0.06,1.0-0.36*forest-0.32*stand-0.42*urban-0.22*walls-0.94*roof))
	zones.append(zones[0])
	exposure.append(exposure[0])

func exposure_at(s: float) -> float:
	var x := fposmod(s*scale,exposure.size()-1)
	var i := floori(x)
	return lerpf(exposure[i],exposure[i+1],x-i)

func at(s: float) -> Vector4:
	var x := fposmod(s*scale,zones.size()-1)
	var i := floori(x)
	return zones[i].lerp(zones[i+1],x-i)
