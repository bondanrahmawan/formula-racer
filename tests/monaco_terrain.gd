extends SceneTree

const Monaco := preload("res://src/tracks/monaco.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var track := Monaco.new()
	root.add_child(track)
	var clearance := INF
	for i in range(track.centres.size()-1):
		var s := i*track.STEP
		for lane: float in [-track.half_width,0.0,track.half_width]:
			var point := track.road(s,lane)
			clearance = minf(clearance,point.y-track.forest_floor(point).y)
	var depth := INF
	for x in range(-20,21,2):
		for z in range(-37,38,2):
			var surface := track.basin*Vector3(x,0,z)
			depth = minf(depth,surface.y-track.forest_floor(surface).y)
	var valid := clearance>0.0 and depth>0.5
	for x in [-1,1]:
		for z in [-1,1]:
			var corner := track.basin*Vector3(x*(track.BASIN_HALF.x+1.4),0,z*(track.BASIN_HALF.y+1.4))
			valid = valid and track.clear_of_road(corner,track.half_width+1.0)
	for index in [3,5]:
		var s: float = track.bends[index].x-20.0
		for lane: float in [-22,22]:
			var drop := track.road(s).y-track.forest_floor(track.road(s,lane)).y
			print("DROP ",index," lane ",lane," ",drop)
			valid = valid and absf(drop)<8.0
	print("CLEARANCE ",clearance," BASIN depth ",depth)
	if not valid: push_error("Monaco road clearance, hillside or harbour depth outside limits")
	quit(0 if valid else 1)
