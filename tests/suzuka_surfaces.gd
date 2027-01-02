extends SceneTree

# Isolated checks of the surface consumed by each wheel and the bridge joins.
const Suzuka := preload("res://src/tracks/suzuka.gd")
const Ground := Suzuka.Boundary.Ground
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else:
		failures += 1
		push_error(label)

func run() -> void:
	var track := Suzuka.new()
	root.add_child(track)
	# Station, side, metres beyond the kerb, expected material.
	for sample: Array in [
		[700,-1,1.2,Ground.PAINT,"Turn 2 exit"],
		[700,-1,4.0,Ground.ASPHALT,"Turn 2 apron"],
		[2160,-1,0.6,Ground.PAINT,"Degner extension"],
		[2160,-1,2.5,Ground.SHALLOW,"Degner gravel"],
		[2290,1,2.0,Ground.PAINT,"Degner 2 inside"],
		[2760,-1,3.0,Ground.PAINT,"hairpin island"],
		[3750,1,4.0,Ground.ASPHALT,"Spoon paved shoulder"],
		[3910,1,3.5,Ground.DEEP,"Spoon exit gravel"],
		[4950,1,4.0,Ground.ASPHALT,"130R escape area"],
		[5230,-1,2.0,Ground.PAINT,"chicane bypass"],
		[5230,-1,7.8,Ground.DEEP,"chicane gravel trap"],
		[5280,1,0.4,Ground.PAINT,"chicane exit"]
	]:
		var cell := track.boundaries.at(sample[0],sample[1])
		var lane: float = track.edge_at(sample[0],sample[1])+cell.width+sample[2]
		check(cell.surface(lane,0.0)==sample[3],sample[4])
	var gap := track.road(track.bridge_station).y-track.road(track.under_station).y
	check(gap>=track.DECK_HEIGHT-0.1,"crossover clearance")
	for side: float in [-1,1]:
		var verge_clear := true
		for offset in range(-36,37,2):
			var s := track.under_station+offset
			if track.embankment_reach_at(s,side)<track.wall_at(s,side):
				verge_clear = false
		check(verge_clear,"lower verge reaches guardrail")
		check(is_equal_approx(track.wall_at(track.bridge_station,side),track.DECK_HALF_WIDTH),"deck width")
		for s: float in [track.deck_start(),track.deck_end()]:
			check(track.barrier_allowed(s,side) and track.deck_edge(s,side).distance_to(track.verge_floor(s,side*track.wall_at(s,side)))<0.05,"guardrail join")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
