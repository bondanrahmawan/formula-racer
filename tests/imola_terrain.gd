extends SceneTree

# Run with Godot --headless --script tests/imola_terrain.gd.
const Imola := preload("res://src/tracks/imola.gd")
const HillTrack := preload("res://src/tracks/hill_track.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_terrain(Imola.new(),[2250,2800,3400,3900])

# steep_ok lists [from, to] stations, in metres along the lap, where a circuit expects steep
# banks: between two parts of the road at different heights that run close together. max_grade is
# the steepest a bank may be anywhere, for a circuit whose surveyed ground is steep all round the lap.
func check_terrain(track: HillTrack, distances: Array, steep_ok := [], max_grade := INF) -> void:
	root.add_child(track)
	var failures := 0
	var min_clearance := INF
	var steepest := 0.0
	var longest := 0.0
	var overlap := 0.0
	for side: float in [-1.0,1.0]:
		var steep_run := 0.0
		for i in range(track.centres.size()-1):
			var s := i*track.STEP
			# A bridge and its ramps build their own surface and sides.
			if track.shoulder_skipped(s):
				steep_run = 0.0
				continue
			var start := track.bank_start(s,side)
			for lane: float in [0.0,track.half_width,start]:
				var point := track.road(s,lane*side)
				min_clearance = minf(min_clearance,point.y-track.forest_floor(point).y)
			var width := track.embankment_reach_at(s,side)
			var prev := track.road(s,start*side)
			var grade := 0.0
			for k in range(1,track.BANK_STRIPS+1):
				var lane := lerpf(start,width,float(k)/track.BANK_STRIPS)
				var point := track.verge_floor(s,lane*side)
				overlap = maxf(overlap,track.forest_floor(point).y-point.y)
				grade = maxf(grade,absf(point.y-prev.y)*track.BANK_STRIPS/(width-start))
				prev = point
			steepest = maxf(steepest,grade)
			for range_m: Array in steep_ok:
				if s>=range_m[0] and s<=range_m[1]: grade = minf(grade,0.3)
			steep_run = steep_run+track.STEP if grade>0.3 else 0.0
			longest = maxf(longest,steep_run)
		for distance: int in distances:
			var s := track.LINE+distance
			var width := track.embankment_reach_at(s,side)
			var drop := track.road(s,track.VERGE*side).y-track.forest_floor(track.road(s,width*side)).y
			print(distance," m, side ",side,", drop ",snappedf(drop,0.01)," m")
			if absf(drop)>0.25*(width-track.VERGE): failures += 1
	print("Minimum ground clearance ",min_clearance,", maximum grade ",steepest,", longest steep run ",longest)
	if min_clearance<=0.0 or longest>=50.0 or steepest>max_grade: failures += 1
	if track.terrain_margin>=0.0 and overlap>0.01:
		push_error("Terrain above bank collision by %s m" % overlap)
		failures += 1
	print("FAILURES ",failures)
	quit(1 if failures else 0)
