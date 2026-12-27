extends RefCounted

# Fans standing over a mapped lawn, in CELL squares each facing the nearest part of the lap, with a
# chance FILL of a fan on each SPACING square of open ground, and groups of simple people between
# them as on the slopes (trackside.gd pack_cell()). It suits a lawn that wraps round a corner far
# from the road, where fans set out along the road would land behind it.
const Dressing := preload("res://src/tracks/dressing.gd")
const CELL := 8.0
const SPACING := 1.8
const FILL := 0.45
var track
var dressing: Dressing
# Whether fans may stand at a ground point.
var open: Callable

func _init(course, pieces: Dressing, allowed: Callable) -> void:
	track = course
	dressing = pieces
	open = allowed

# Fills outline, in game metres, as far as reach metres behind the wall.
func fill(outline: PackedVector2Array, rng: RandomNumberGenerator, reach := INF) -> void:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	var fans := 0
	for row in range(ceili(bounds.size.y/CELL)):
		for column in range(ceili(bounds.size.x/CELL)):
			var cell := Rect2(bounds.position+Vector2(column,row)*CELL,Vector2.ONE*CELL)
			var middle := cell.get_center()
			if not [middle,cell.position,cell.end,Vector2(cell.position.x,cell.end.y),Vector2(cell.end.x,cell.position.y)].any(
					func(corner: Vector2) -> bool: return Geometry2D.is_point_in_polygon(corner,outline)): continue
			var near: Vector2 = track.station_near(middle)
			var outward: Vector2 = middle-track.flat(track.road(near.x))
			if outward.length()<track.BARRIER+3.0 or outward.length()>track.wall_at(near.x,signf(near.y))+reach: continue
			outward = outward.normalized()
			var facing := Basis(Vector3(outward.x,0,outward.y),Vector3.UP,Vector3(outward.x,0,outward.y).cross(Vector3.UP))
			var used := false
			var steps := roundi(CELL/SPACING)
			for k in range(steps*steps):
				if rng.randf()>FILL: continue
				var at := cell.position+(Vector2(k%steps,floori(float(k)/steps))+Vector2(rng.randf_range(0.15,0.85),rng.randf_range(0.15,0.85)))*SPACING
				var floor := ground(at)
				if not Geometry2D.is_point_in_polygon(at,outline) or not open.call(floor): continue
				if not dressing.room_for(floor,Vector2(0.4,0.4),facing): continue
				var look := Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.5,0.5))
				track.scenery.add(dressing.person,Transform3D(facing*look.scaled(Vector3(1,rng.randf_range(0.9,1.1),1)),floor),dressing.people,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[rng.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,Dressing.DETAIL_REACH,true)
				used = true
				fans += 1
			pack(outline,middle,outward)
			if used:
				dressing.mark(cell)
				track.taken_ground.append(cell)
	if fans>0: track.crowd_spots.append(ground(bounds.get_center())+Vector3.UP*2.0)

# Groups on the two halves of a lawn square, turned to face the lap, where their ground is all lawn.
func pack(outline: PackedVector2Array, middle: Vector2, outward: Vector2) -> void:
	const DEPTH := 4.0
	var along := outward.orthogonal()
	for near: float in [-DEPTH,0.0]:
		var corner := middle-along*CELL*0.5+outward*near
		var clear := true
		for u: float in [0.5,CELL*0.5,CELL-0.5]:
			for v: float in [0.5,DEPTH-0.5]:
				var at := corner+along*u+outward*v
				if not Geometry2D.is_point_in_polygon(at,outline) or not open.call(Vector3(at.x,0,at.y)): clear = false
		if not clear: continue
		var foot := ground(corner)
		dressing.pack_cell(foot,(ground(corner+along*CELL)-foot)/CELL,(ground(corner+outward*DEPTH)-foot)/DEPTH,
			Dressing.PACKED,CELL,1)

func ground(at: Vector2) -> Vector3:
	return track.forest_floor(Vector3(at.x,0,at.y))
