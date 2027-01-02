extends SceneTree

# Isolated geometry checks. Run the full_laps and race_baseline tests for driving.
const Spa := preload("res://src/tracks/spa.gd")
const Ground := Spa.Boundary.Ground
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else:
		failures += 1
		push_error(label)

func run() -> void:
	var track := Spa.new()
	root.add_child(track)
	# Sample the same layers used for tyre contact, measured from the centreline.
	for sample: Array in [
		[1080,-1,14,Ground.PAINT,"Raidillon stripes"],
		[1080,1,14,Ground.GRASS,"inside grass bank"],
		[1250,1,14,Ground.PAINT,"Kemmel shoulder"],
		[3730,1,14,Ground.DEEP,"Pouhon entry gravel"],
		[4000,1,14,Ground.ASPHALT,"Pouhon paved exit"],
		[6180,1,14,Ground.ASPHALT,"Blanchimont paved exit"],
		[6670,1,11,Ground.PAINT,"Bus Stop first apex"],
		[6720,-1,11,Ground.PAINT,"Bus Stop second apex"],
		[6800,-1,13,Ground.ASPHALT,"escape road"],
		[6800,-1,17,Ground.DEEP,"gravel beyond escape road"]
	]:
		var cell := track.boundaries.at(sample[0],sample[1])
		check(cell.surface(sample[2],0.0)==sample[3],sample[4])
	# In the longitudinal profile, the road must obscure Kemmel on the climb,
	# then fall below the driver's sightline as the car reaches the summit.
	check(clearance(track,1160,1380)<0,"blind crest")
	check(clearance(track,1280,1380)>0,"Kemmel visible beyond crest")
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func clearance(track: Spa, start: int, target: int) -> float:
	var eye := track.road(start).y+1.25
	var road := track.road(target).y
	var margin := INF
	for s in range(start+2,target,2):
		var ray := lerpf(eye,road,float(s-start)/(target-start))
		margin = minf(margin,ray-track.road(s).y)
	return margin
