extends RefCounted

# Design estimates keyed to each layout's BENDS list (one-based, including
# grouped corners). Wide exits, constrained sections, then local undulations
# [bend, metres relative to entry, height in mm, half length in metres].
# Retain the mapped plan and surveyed height profile underneath these changes.
const FEATURES := {
	"monza": [[1,8],[3,4,5,7],[[1,-80,-9,24],[7,26,8,21]]],
	"spa": [[1,4,13],[2,3,7,10],[[2,12,-18,35],[3,24,15,42]]],
	"suzuka": [[1,6],[2,4,5,9],[[4,-32,9,24],[7,18,-11,30]]],
	"imola": [[3,7],[1,2,5,6],[[5,12,-15,26],[6,-24,11,21]]],
	"interlagos": [[1,3],[5,6,7,9],[[1,-45,12,22],[9,30,-14,25]]],
	"silverstone": [[3,6,15],[4,10,11,14],[[6,-68,-8,25],[9,-40,7,30]]],
	"monaco": [[2,9],[5,6,7,12,13,14],[[4,32,16,20],[10,-42,-12,22]]],
	"zandvoort": [[1,3,12],[2,5,6,10],[[4,10,14,30],[10,-28,-9,20]]],
	"mexico": [[1,4,17],[8,12,13,14,15],[[4,-56,-10,22],[12,18,8,19]]],
	"bahrain": [[1,4,11,15],[8,9,10],[[1,-58,8,24],[10,-18,-10,22]]],
	"jeddah": [[1,13,27],[4,5,9,22,23],[[13,-60,-8,26],[22,12,7,25]]],
	"spielberg": [[1,3,4],[6,7,9,10],[[3,-12,13,32],[4,18,-12,28]]],
	"austin": [[1,11,12],[4,5,6,14,15],[[1,-20,15,32],[12,-55,-14,24]]],
	"hungaroring": [[1,2,14],[6,7,8,9,11],[[2,18,-12,24],[6,-25,10,22]]],
	"barcelona": [[1,4,10],[5,7,8,12],[[5,16,-10,25],[9,-20,9,26]]],
	"montreal": [[1,10],[3,4,8,13,14],[[8,-32,12,21],[13,-55,-11,23]]],
	"melbourne": [[1,3,11],[6,7,9,13],[[3,-50,-11,24],[11,-30,9,22]]],
	"las_vegas": [[1,5,14],[7,8,9,15,16],[[5,-40,11,23],[14,-84,-13,26]]],
	"baku": [[1,3,16,20],[8,9,10,11,12],[[8,22,13,21],[15,-28,-14,26]]],
	"singapore": [[1,7,14],[5,10,11,12,13],[[7,-44,14,21],[13,-24,-12,22]]],
	"abu_dhabi": [[5,6,9],[11,12,13,14],[[6,-62,-7,25],[12,18,6,20]]],
	"shanghai": [[1,6,14],[2,3,9,10],[[1,65,-12,29],[14,-70,11,26]]],
	"portimao": [[1,3,5],[8,9,11,14],[[8,26,15,32],[11,15,-14,30]]],
	"sepang": [[1,4,15],[2,8,9,12],[[4,-36,11,28],[9,10,-10,22]]],
	"miami": [[1,11,17],[6,7,13,14,15],[[14,6,12,22],[17,-48,-9,23]]],
}

# Signed left and right offsets in metres. No track reference is retained by cars.
var edges := PackedVector2Array()
var crown := PackedFloat32Array()
var slopes := PackedFloat32Array()
var step: float
var length_m: float

func at(s: float) -> Vector2:
	var t := fposmod(s,length_m)/step
	var i := int(t)%(edges.size()-1)
	return edges[i].lerp(edges[i+1],t-floorf(t))

func _init(course) -> void:
	step = course.STEP
	length_m = course.length_m
	var n: int = course.centres.size()-1
	var features: Array = FEATURES[course.circuit_id]
	var reduction := 0.25 if course.half_width<7.0 else 0.5
	var average: float = course.half_width-reduction
	edges.resize(n+1)
	crown.resize(n+1)
	slopes.resize(n+1)
	if course.banks.is_empty(): course.banks.resize(n)
	# Vary each shoulder separately. Use local heading change so the outside
	# switches within esses, including those stored as a single named bend.
	for j in range(course.bends.size()):
		var bend: Vector2 = course.bends[j]
		var span := fposmod(bend.y-bend.x,length_m)
		var wide: bool = features[0].has(j+1)
		var tight: bool = features[1].has(j+1)
		for k in range(-int(90/step),ceili((span+74)/step)):
			var i := posmod(roundi(bend.x/step)+k,n)
			var d := k*step
			var weight := smoothstep(-90.0,0.0,d)*(1.0-smoothstep(span,span+74.0,d))
			var turn := clampf(course.turn_ahead(i*step-16,32)*2.2,-1.0,1.0)
			var width := 0.58 if wide else (-0.88 if tight else -0.18)
			var entry := 0.32*(1.0-smoothstep(-45.0,16.0,d))
			var shift := -turn*(0.23+0.18*smoothstep(0.35,0.9,d/maxf(span,1.0)))
			edges[i] = edges[i].lerp(Vector2(shift-width-entry,shift+width+entry),weight)
			# Blend mild crossfall into otherwise unbanked bends.
			var slope: float = course.banks[i]
			course.banks[i] -= turn*weight*0.005*(1.0-smoothstep(0.0,0.018,absf(slope)))
	for patch: Array in features[2]:
		var station: float = course.bends[patch[0]-1].x+patch[1]
		var reach := ceili(float(patch[3])/step)
		for k in range(-reach,reach+1):
			var i := posmod(roundi(station/step)+k,n)
			course.centres[i].y += patch[2]*0.0005*(1.0+cos(PI*k*step/patch[3]))
	course.centres[n] = course.centres[0]
	# Taper the cross section to the flat deck before its first collision face.
	var deck := PackedFloat32Array()
	deck.resize(n)
	deck.fill(1.0)
	if course.circuit_id in ["singapore","suzuka"]:
		for i in range(n):
			if course.shoulder_skipped(i*step):
				for k in range(-16,17):
					var j := posmod(i+k,n)
					deck[j] = minf(deck[j],smoothstep(2.0,16.0,absf(k)))
	# Overlapping bank ramps can switch sign abruptly. Ease those joins
	# through level over 48 metres to avoid a step across the wheelbase.
	var original: PackedFloat32Array = course.banks.duplicate()
	for i in range(n):
		if absf(original[i]-original[posmod(i-1,n)])<0.012: continue
		var left := original[posmod(i-12,n)]
		var right := original[(i+12)%n]
		for k in range(-12,13):
			course.banks[posmod(i+k,n)] = lerpf(left,right,smoothstep(-12.0,12.0,k))
	var mean := Vector2.ZERO
	for i in range(n):
		var grid := 1.0-smoothstep(70.0,210.0,absf(wrapf(i*step-course.LINE,-length_m/2,length_m/2)))
		edges[i] = edges[i].lerp(Vector2(-1,1),grid)
		mean += edges[i]
		# Let banking drain the road in turns. Keep bridge decks planar.
		course.banks[i] *= deck[i]
		slopes[i] = tan(course.banks[i])
		var crossfall := 1.0-smoothstep(0.0,0.016,absf(course.banks[i]))
		crown[i] = 0.005*crossfall*deck[i]
	mean /= n
	# Filter small heading fluctuations before normalizing the width.
	for pass_index in range(3):
		var source := edges.duplicate()
		for i in range(n):
			edges[i] = (source[posmod(i-3,n)]+source[i]*2+source[(i+3)%n])*0.25
	# Preserve the mean and the existing maximum clearance on each side.
	var peak := 1.0
	for i in range(n):
		var delta := (edges[i]-mean).abs()
		peak = maxf(peak,maxf(delta.x,delta.y))
	for i in range(n):
		edges[i] = Vector2(-average,average)+(edges[i]-mean)*(reduction/peak)
	edges[n] = edges[0]
	crown[n] = crown[0]
	slopes[n] = slopes[0]
