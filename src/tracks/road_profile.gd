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
# Linear interpolation cannot put either edge closer than its nearest endpoint.
var inner_clearance := INF
# One stretch, in stations, much narrower than the rest of the lap, and the clearance
# inside it. Only cars there pay for the closer edge checks.
var narrow := Vector2(INF,-INF)
var narrow_clearance := INF
var crown := PackedFloat32Array()
var slopes := PackedFloat32Array()
# Where the cross section also folds halfway out on each side: how far, in metres, the road there
# lies above the straight line from its middle to its edge, on the left (x) and right (y). The road
# and collision meshes both have a seam there. Empty on circuits without such a bowl.
var folds := PackedVector2Array()
var step: float
var inv_step := 0.5
var length_m: float

func at(s: float) -> Vector2:
	var t := fposmod(s,length_m)*inv_step
	var i := int(t)%(edges.size()-1)
	return edges[i].lerp(edges[i+1],t-floorf(t))

# A car's station keeps counting up from lap to lap, so it is wrapped here.
func clearance_at(s: float) -> float:
	var at_s := fposmod(s,length_m)
	return narrow_clearance if at_s>narrow.x and at_s<narrow.y else inner_clearance

func _init(course) -> void:
	step = course.STEP
	inv_step = 1.0/step
	length_m = course.length_m
	var n: int = course.centres.size()-1
	var features: Array = FEATURES[course.circuit_id]
	var reduction := 0.25 if course.half_width<7.0 else 0.5
	var average: float = course.half_width-reduction
	edges.resize(n+1)
	crown.resize(n+1)
	slopes.resize(n+1)
	if course.banks.is_empty(): course.banks.resize(n)
	var surveyed: bool = course.circuit_id=="zandvoort"
	if surveyed: folds.resize(n+1)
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
			if surveyed: continue
			# Blend mild crossfall into otherwise unbanked bends.
			var slope: float = course.banks[i]
			course.banks[i] -= turn*weight*0.005*(1.0-smoothstep(0.0,0.018,absf(slope)))
	# The fast approach opens into the first chicane, then narrows
	# through the direction change. Normalize with the rest of the lap.
	if course.circuit_id=="monza":
		for j in [0,2,6]:
			var bend: Vector2 = course.bends[j]
			var entry_side := -1.0 if j==0 else 1.0
			for i in range(floori((bend.x-140)/step),ceili((bend.y+60)/step)):
				var s := i*step
				var approach := smoothstep(bend.x-140,bend.x-40,s)*(1.0-smoothstep(bend.x-40,bend.x+12,s))
				var pinch := smoothstep(bend.x-6,bend.x+22,s)*(1.0-smoothstep(bend.y,bend.y+60,s))
				edges[i] += Vector2.ONE*entry_side*0.32*approach+Vector2(-1,1)*(0.33*approach-0.76*pinch)
	if course.circuit_id=="suzuka":
		# Keep the grid and mean width, but tighten the approaches to Degner
		# and the crossing compared with the open run to Turn 1.
		for i in n:
			var s := i*step
			var pinch := smoothstep(course.bends[2].y-40,course.bends[3].x,s)*(1.0-smoothstep(course.under_station,course.under_station+110,s))
			var crossing := 1.0-smoothstep(45,165,absf(s-course.bridge_station))
			edges[i] += Vector2(1,-1)*(0.44*pinch+0.53*crossing)
		# Close the exit shoulder progressively at each switch of the Esses,
		# then at both Degners. Preserve the lap mean in the final pass.
		for j in [1,3,4]:
			var turn_range: Vector2 = course.bends[j]
			for i in range(floori(turn_range.x/step),ceili((turn_range.y+50)/step)):
				var s := i*step
				var apex := clampf(course.turn_ahead(s-52,44)*2.6,-1,1)
				var weight := smoothstep(turn_range.x,turn_range.x+22,s)*(1.0-smoothstep(turn_range.y,turn_range.y+50,s))
				edges[i] += Vector2(maxf(0,apex),minf(0,apex))*weight*0.85
	# Shape individual approaches before the shared mean-width pass.
	if course.circuit_id in ["austin","shanghai","sepang","mexico","baku","singapore","las_vegas","miami"]:
		for i in range(n):
			var s := i*step
			match course.circuit_id:
				"baku":
					var castle := smoothstep(course.bends[7].x-65,course.bends[7].x,s)*(1.0-smoothstep(course.bends[10].y,course.bends[11].y+30,s))
					var avenue := smoothstep(course.bends[19].y,course.bends[19].y+90,s)*(1.0-smoothstep(length_m-400,length_m-220,s))
					edges[i] += Vector2(1,-1)*(1.1*castle-0.68*avenue)
				"singapore":
					var bridge := smoothstep(course.bends[10].x-15,course.bends[11].x,s)*(1.0-smoothstep(course.bends[12].x,course.bends[12].y+25,s))
					edges[i] += Vector2(0.5,-0.72)*bridge
				"las_vegas":
					var strip := smoothstep(course.bends[11].y,course.bends[11].y+140,s)*(1.0-smoothstep(course.bends[13].x-160,course.bends[13].x,s))
					edges[i] += Vector2(-0.9,0.8)*strip
				"miami":
					var ramps := smoothstep(course.bends[12].x,course.bends[13].x,s)*(1.0-smoothstep(course.bends[14].y,course.bends[15].y,s))
					edges[i] += Vector2(0.8,-0.65)*ramps
				"austin":
					var top: Vector2 = course.bends[0]
					var flare := smoothstep(top.x-154,top.x-8,s)*(1.0-smoothstep(top.x,top.y+44,s))
					edges[i] += Vector2(-0.8,1.32)*flare
				"shanghai":
					var entry: Vector2 = course.bends[0]
					var apex: Vector2 = course.bends[1]
					var spiral := smoothstep(entry.x,apex.x+64,s)*(1.0-smoothstep(apex.y-52,apex.y+32,s))
					edges[i] += Vector2(0.94,-0.72)*spiral
				"sepang":
					for j in [0,3,8,14]:
						var corner: Vector2 = course.bends[j]
						var fan := smoothstep(corner.x-112,corner.x-8,s)*(1.0-smoothstep(corner.x,corner.y,s))
						edges[i] += Vector2(-0.92,0.92)*fan
				"mexico":
					var bowl := smoothstep(course.bends[11].x-12,course.bends[12].x,s)*(1.0-smoothstep(course.bends[14].y,course.bends[15].y,s))
					edges[i] += Vector2(0.43,-0.43)*bowl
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
		if surveyed:
			# Its tilt and heights are surveyed: the bowl's cross section is added, and the
			# middle of the road is brought back to the surveyed height.
			var bowl: Vector3 = course.bowl_at(i*step)
			crown[i] += bowl.y/course.bank_reach
			folds[i] = Vector2(bowl.x-bowl.y*0.5,bowl.z-bowl.y*0.5)
			course.centres[i].y -= (absf(slopes[i])+crown[i])*course.bank_reach
	if not folds.is_empty():
		folds[n] = folds[0]
		course.centres[n] = course.centres[0]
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
		inner_clearance = minf(inner_clearance,minf(-edges[i].x,edges[i].y))
	if course.circuit_id=="baku":
		# The Old City passage, at its real width. The margin covers wheels ahead of
		# or behind the car's own station.
		narrow = Vector2(course.castle_from()-6.0,course.castle_to()+6.0)
		for i in range(floori(narrow.x/step),ceili(narrow.y/step)+1):
			edges[i] = edges[i].lerp(Vector2(-course.CASTLE_HALF,course.CASTLE_HALF),course.castle_at(i*step))
			narrow_clearance = minf(narrow_clearance,minf(-edges[i].x,edges[i].y))
	edges[n] = edges[0]
	crown[n] = crown[0]
	slopes[n] = slopes[0]
