extends "res://src/tracks/hill_track.gd"

# A test-only oval: two 500 m straights joined by two right-hand bends of 70 m radius. The
# first bend is banked at BANK_DEGREES, the second is flat, so the same car can be compared
# through both. The start line sits mid-straight, clear of both bends and the pit lane.
const RADIUS := 70.0
const HALF_STRAIGHT := 250.0
const BANK_DEGREES := 18.0
const BENDS := [[2,12,"BANKED"],[16,26,"FLAT"]]

static func oval_points() -> Array:
	var points := [Vector2(0,0),Vector2(0,-125)]
	for k in range(11):
		var angle := PI*k/10.0
		points.append(Vector2(RADIUS,-HALF_STRAIGHT)+Vector2(-cos(angle),-sin(angle))*RADIUS)
	points.append_array([Vector2(2*RADIUS,-125),Vector2(2*RADIUS,0),Vector2(2*RADIUS,125)])
	for k in range(11):
		var angle := PI*k/10.0
		points.append(Vector2(RADIUS,HALF_STRAIGHT)+Vector2(cos(angle),sin(angle))*RADIUS)
	points.append(Vector2(0,125))
	return points

func build_layout() -> void:
	build_mapped_layout(oval_points(),BENDS,4*HALF_STRAIGHT+TAU*RADIUS)
	apply_banking([[bends[0].x,bends[0].y,BANK_DEGREES]])

func build_scenery() -> void:
	build_start_bridge("B A N K E D   T E S T")
	build_corner_boards(BENDS,[0,1])
