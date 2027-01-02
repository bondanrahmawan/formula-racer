extends RefCounted

# All distances are metres from the centreline except kerb widths and heights.
# The corner numbers index each circuit's BENDS (some entries group an entire chicane).
enum Kerb { NONE, FLAT, BEVEL, RIBBED, RAISED, STEPPED, SAUSAGE, RECESSED, EXIT }
enum Ground { GRASS, TURF, PAINT, ASPHALT, DIRTY, CONCRETE, SHALLOW, DEEP, DRAIN }
const WIDTH := [0.0,0.74,0.86,0.94,0.92,1.04,1.08,0.96,1.34]
const RUMBLE := [0.0,0.12,0.58,1.35,1.18,1.42,1.9,0.88,0.38]
# Five cross-section samples, inner edge to outer edge. The narrow tall
# ridge of an anti-cut kerb is on its outer half.
const HEIGHTS := [
	[0,0,0,0,0], [0,0,0,0,0], [0,12,24,12,0], [0,14,24,19,0],
	[0,25,54,42,0], [0,17,18,50,0], [0,12,24,96,0],
	[0,-8,-16,-6,0], [0,6,10,7,0]
]
# Authored estimates: usual apex, special apexes, paved escape/bypass bends,
# turf exits, straight wall offset, maximum apron reach, service access bend.
const VENUES := {
	"monza": [Kerb.BEVEL,{1:Kerb.STEPPED,3:Kerb.SAUSAGE,7:Kerb.RIBBED},[1,3,7],[4,5],16.4,19.3,4],
	"spa": [Kerb.RIBBED,{1:Kerb.RAISED,2:Kerb.FLAT,3:Kerb.BEVEL,13:Kerb.STEPPED},[4,13],[8,10],16.8,20.0,6],
	"suzuka": [Kerb.RIBBED,{4:Kerb.STEPPED,6:Kerb.BEVEL,9:Kerb.SAUSAGE},[9],[2,7],16.3,18.4,6],
	"imola": [Kerb.RAISED,{1:Kerb.STEPPED,2:Kerb.STEPPED,4:Kerb.STEPPED,5:Kerb.STEPPED,6:Kerb.STEPPED},[1,6],[],16.1,18.2,3],
	"interlagos": [Kerb.BEVEL,{1:Kerb.STEPPED,6:Kerb.RAISED,9:Kerb.RIBBED},[1,3],[4,9],16.2,18.5,3],
	"silverstone": [Kerb.FLAT,{4:Kerb.RAISED,10:Kerb.RIBBED,11:Kerb.STEPPED,14:Kerb.RAISED},[3,14],[9,12],17.1,20.0,6],
	"monaco": [Kerb.FLAT,{1:Kerb.BEVEL,6:Kerb.RAISED,10:Kerb.STEPPED,13:Kerb.SAUSAGE},[1,10],[],9.4,11.4,10],
	"zandvoort": [Kerb.RIBBED,{1:Kerb.RAISED,3:Kerb.FLAT,10:Kerb.STEPPED},[],[],11.0,18.1,8],
	"mexico": [Kerb.BEVEL,{2:Kerb.SAUSAGE,5:Kerb.STEPPED,13:Kerb.FLAT},[1,4,12],[7,10],16.7,19.0,4],
	"bahrain": [Kerb.RIBBED,{1:Kerb.RAISED,8:Kerb.BEVEL,10:Kerb.STEPPED},[1,4,10],[12],17.2,20.0,4],
	"jeddah": [Kerb.FLAT,{1:Kerb.STEPPED,13:Kerb.BEVEL,22:Kerb.RIBBED},[],[],11.4,16.9,13],
	"spielberg": [Kerb.RIBBED,{1:Kerb.STEPPED,3:Kerb.RAISED,9:Kerb.BEVEL,10:Kerb.BEVEL},[1,3],[],16.8,19.8,4],
	"austin": [Kerb.BEVEL,{1:Kerb.FLAT,5:Kerb.RIBBED,15:Kerb.RAISED,19:Kerb.STEPPED},[1,11,12],[8,19],17.2,20.2,11],
	"hungaroring": [Kerb.RIBBED,{1:Kerb.BEVEL,6:Kerb.SAUSAGE,7:Kerb.STEPPED},[1,6],[4,11],16.0,18.2,2],
	"barcelona": [Kerb.BEVEL,{1:Kerb.RAISED,5:Kerb.RIBBED,10:Kerb.STEPPED},[1,10],[3,9,12],16.9,19.6,10],
	"montreal": [Kerb.RAISED,{3:Kerb.STEPPED,8:Kerb.RIBBED,13:Kerb.SAUSAGE,14:Kerb.BEVEL},[1,3,8,13],[7],12.0,16.5,10],
	"melbourne": [Kerb.BEVEL,{1:Kerb.RAISED,6:Kerb.FLAT,9:Kerb.RIBBED},[],[5,9],12.0,16.6,3],
	"las_vegas": [Kerb.FLAT,{1:Kerb.RAISED,7:Kerb.BEVEL,15:Kerb.STEPPED},[1,5,14],[],12.0,16.8,5],
	"baku": [Kerb.FLAT,{3:Kerb.BEVEL,8:Kerb.RAISED,15:Kerb.STEPPED},[1,3,15],[],9.4,16.4,3],
	"singapore": [Kerb.RAISED,{1:Kerb.STEPPED,5:Kerb.FLAT,13:Kerb.BEVEL},[1,7,14],[],12.0,16.5,7],
	"abu_dhabi": [Kerb.BEVEL,{5:Kerb.RAISED,6:Kerb.STEPPED,9:Kerb.FLAT},[5,6,9],[11,14],17.0,19.6,5],
	"shanghai": [Kerb.BEVEL,{3:Kerb.RECESSED,6:Kerb.RAISED,14:Kerb.STEPPED},[],[],17.1,19.8,6],
	"portimao": [Kerb.RIBBED,{1:Kerb.BEVEL,5:Kerb.RAISED,11:Kerb.STEPPED},[1,5],[8,14],16.6,19.4,5],
	"sepang": [Kerb.BEVEL,{1:Kerb.RIBBED,9:Kerb.RAISED,15:Kerb.STEPPED},[],[6,13],17.0,20.1,4],
	"miami": [Kerb.FLAT,{1:Kerb.BEVEL,14:Kerb.STEPPED,15:Kerb.RAISED},[1,11,17],[],12.0,16.6,11],
}

# Metres a wall may move sideways per STEP outside a surveyed run-off area.
const WALL_FLARE := 0.36

class Section:
	var kind := Kerb.NONE
	var width := 0.0
	var wall := 0.0
	var corner := 0
	var route := 0.0
	var wall_keep := 1.0
	var escape := false
	var access := false
	var protected_exit := false
	var apron := false
	# A surveyed run-off area: its row in the course's runoff_zones, or -1.
	var zone := -1
	# Most the wall may move sideways per STEP.
	var flare := WALL_FLARE
	# Ordered bands from the kerb outward. At a change of material the
	# common endpoints are shared by the mesh and the wheel query.
	var ends := Vector4.ZERO
	var layers := Vector4i.ZERO
	var next_ends := Vector4.ZERO
	var next_width := 0.0
	var start_scale := 1.0
	var end_scale := 1.0

	func surface(lane: float, t: float) -> int:
		if access or (protected_exit and lane>=wall): return Ground.ASPHALT
		for i in range(4):
			if lane<lerpf(ends[i],next_ends[i],t): return layers[i]
		return Ground.GRASS

	func height(column: int, fraction: float) -> float:
		var amplitude := lerpf(start_scale,end_scale,fraction)
		if kind==Kerb.RIBBED:
			amplitude *= 0.48+0.52*absf(cos(fraction*TAU))
		return HEIGHTS[kind][column]*0.001*amplitude

var left: Array[Section] = []
var right: Array[Section] = []
var step: float
var length_m: float
var street: bool
var access_s := -1.0
var access_side := 0.0

func at(s: float, side: float) -> Section:
	var i := int(fposmod(s,length_m)/step)%left.size()
	return left[i] if side<0 else right[i]

func kerb_width(s: float, side: float) -> float:
	var cell := at(s,side)
	return lerpf(cell.width,cell.next_width,fposmod(s,step)/step)

func wall_at(s: float, side: float) -> float:
	var t := fposmod(s,length_m)/step
	var i := int(t)%left.size()
	var row := left if side<0 else right
	return lerpf(row[i].wall,row[(i+1)%row.size()].wall,t-floorf(t))

func _init(course) -> void:
	var spec: Array = VENUES[course.circuit_id]
	length_m = course.length_m
	step = course.STEP
	# Zandvoort's barriers stand as close to the road as a street circuit's, with grass before them.
	street = spec[4]<14.0 and course.circuit_id!="zandvoort"
	var n: int = course.centres.size()-1
	for i in range(n):
		left.append(Section.new())
		right.append(Section.new())
	for j in range(course.bends.size()):
		var bend: Vector2 = course.bends[j]
		var span := fposmod(bend.y-bend.x,length_m)
		var previous := 0.0
		for k in range(-9,ceili((span+30)/step)):
			var i := posmod(roundi(bend.x/step)+k,n)
			var s := i*step
			var d := k*step
			var turn: float = course.turn_ahead(s-12.0,26.0)
			if absf(turn)<0.018:
				if previous==0: turn = course.turn_ahead(bend.x,clampf(span,12,38))
				else: turn = previous
			previous = turn
			var inside := signf(turn)
			if inside==0: continue
			var apex := at(s,inside)
			var exit_strip := at(s,-inside)
			var number := j+1
			var join: float = course.pit_progress(s+step*0.5)
			var merge: bool = join<course.pit_taper or (join>course.pit_length()-course.pit_merge() and join<=course.pit_length())
			if d>=-3 and d<span and (not merge or inside!=course.pit_side) and absf(turn)>0.025:
				apex.kind = spec[1].get(number,spec[0])
				apex.corner = number
			if d>span*0.54 and d<span+18 and (not merge or -inside!=course.pit_side) and exit_strip.kind==Kerb.NONE:
				exit_strip.kind = Kerb.EXIT if not street else Kerb.FLAT
				exit_strip.corner = number
			if -inside==course.pit_side and course.pit_beside(s+step*0.5): continue
			exit_strip.corner = number
			exit_strip.apron = course.has_outside_runoff(s) or number in spec[3]
			# Flare the wall before the braking zone and taper it back after the exit.
			if exit_strip.apron:
				var fan := smoothstep(-18.0,12.0,d)*(1.0-smoothstep(span*0.6,span+30.0,d))
				exit_strip.wall = maxf(exit_strip.wall,lerpf(spec[4],spec[5],0.35+0.65*fan))
	# Keep an escape lane on the approach side even as a chicane changes
	# direction. Its painted guide bends back towards the circuit on exit.
	for number: int in spec[2]:
		var bend: Vector2 = course.bends[number-1]
		var span := fposmod(bend.y-bend.x,length_m)
		var turn: float = course.turn_ahead(bend.x,minf(span,36.0))
		var side := -signf(turn)
		if side==0: continue
		var end := minf(span+14.0,104.0)
		if course.circuit_id=="imola" and number==6:
			# Keep the paved bypass on entry only, clear of the gravel exit.
			end = span*0.5
		for k in range(-14,ceili(end/step)):
			var s := fposmod(roundi(bend.x/step)*step+k*step,length_m)
			if side==course.pit_side and course.pit_beside(s+step*0.5): continue
			var cell := at(s,side)
			var d := k*step
			cell.escape = true
			cell.apron = true
			cell.corner = number
			cell.route = smoothstep(-28.0,8.0,d)*(1.0-smoothstep(end*0.45,end,d))
			cell.wall = maxf(cell.wall,lerpf(spec[4],spec[5],0.4+0.6*cell.route))
	if course.circuit_id=="monza": _monza_chicanes(course)
	if course.circuit_id=="spa": _bus_stop_trap(course)
	_survey_zones(course)
	for side: float in [-1.0,1.0]:
		var row := left if side<0 else right
		for i in range(n):
			var cell := row[i]
			var s := i*step
			var edge: float = course.edge_at(s,side)
			cell.width = minf(WIDTH[cell.kind],course.bank_reach-edge)
			cell.wall = maxf(cell.wall,spec[4]+(edge-course.half_width)*0.42)
			if course.circuit_id=="suzuka":
				cell.wall = course.suzuka_wall(s,side,cell.wall)
			if course.circuit_id=="monaco" and not cell.escape:
				# Keep space for the kerb, drain and rail. Ease back to the
				# standard clearance at pit merges and the shared hairpin rail.
				var gap := 2.65
				for j in [1,2,4,6,7,8,10,11,12,13]:
					var bend: Vector2 = course.bends[j]
					var weight := smoothstep(bend.x-44,bend.x,s)*(1.0-smoothstep(bend.y,bend.y+44,s))
					var margin := 1.72 if j==8 else (1.9 if j in [4,6,7,13] else 2.16)
					gap = minf(gap,lerpf(2.65,margin,weight))
				cell.wall = maxf(edge+cell.width+0.38,lerpf(cell.wall,edge+gap,clampf((2.65-gap)*3,0,1)))
			elif course.circuit_id=="baku" and not cell.escape:
				# An even gap, wide enough for the kerbs, keeps the wall parallel to the road.
				cell.wall = lerpf(cell.wall,edge+maxf(1.55,cell.width+0.48),course.castle_at(s))
			elif course.circuit_id=="miami" and side<0 and not cell.escape:
				# Leave room for the bank between T19 and the pit complex.
				var last: Vector2 = course.bends[18]
				var pinch := smoothstep(last.x-45,last.x,s)*(1.0-smoothstep(last.y,last.y+46,s))
				cell.wall = lerpf(cell.wall,minf(cell.wall,12.4),pinch)
			elif course.circuit_id=="montreal" and side>0 and not cell.escape:
				var exit: float = course.bends[13].y
				var close := smoothstep(exit-36,exit-3,s)*(1.0-smoothstep(exit+34,exit+80,s))
				cell.wall = lerpf(cell.wall,maxf(10.95,edge+cell.width+0.48),close)
			elif course.circuit_id=="jeddah" and not cell.escape:
				# Clear sight lines at 8 and 10. The larger setbacks are
				# on the right at 14 and on the left at 20.
				for j in [7,9,13,19]:
					if (j==13 and side<0) or (j==19 and side>0): continue
					var corner: Vector2 = course.bends[j]
					var opening := smoothstep(corner.x-80,corner.x,s)*(1.0-smoothstep(corner.y,corner.y+78,s))
					var setback := 7.5 if j==13 else (5.0 if j==19 else 1.4)
					cell.wall = maxf(cell.wall,spec[4]+setback*opening)
			elif course.circuit_id=="barcelona":
				# FIA specifies which barriers moved. The added clearance
				# and the length of each transition are estimates.
				var bend: Vector2 = course.bends[4 if side<0 else 5]
				var begin := bend.x-75 if side<0 else bend.x-35
				var end := bend.x+28 if side<0 else bend.y+42
				cell.wall += 2.5*smoothstep(begin,begin+32,s)*(1.0-smoothstep(end-30,end,s))
			elif course.circuit_id=="spielberg" and cell.apron and cell.corner in [3,4,6,7]:
				cell.wall += (3.4 if cell.corner in [3,4] else 2.0)*smoothstep(17,19.8,cell.wall)
			elif course.circuit_id=="spa" and cell.apron:
				var extra := 0.0
				if cell.corner in [2,3]: extra = 5.5
				elif cell.corner in [6,7,8,10,11,12]: extra = 3.0
				cell.wall += extra*smoothstep(17,20,cell.wall)
		# Limit the angle of the wall as it opens into an escape road.
		for direction: int in [-1,1]:
			for k in range(n+30):
				var i := posmod(k*direction,n)
				var beside := row[posmod(i-direction,n)]
				row[i].wall = maxf(row[i].wall,beside.wall-maxf(row[i].flare,beside.flare))
		# The barrier stays on the road's side of the pit lane's own path.
		if course.pit_route!=null and side==course.pit_side:
			for i in range(n): row[i].wall = minf(row[i].wall,maxf(course.pit_room(i*step)-1.2,course.edge_at(i*step,side)+row[i].width+0.48))
		for i in range(n):
			var cell := row[i]
			var s := i*step
			var next := row[(i+1)%n]
			cell.next_width = minf(WIDTH[cell.kind],course.bank_reach-course.edge_at(s+step,side))
			if row[posmod(i-1,n)].kind!=cell.kind: cell.start_scale = 0.0
			if next.kind!=cell.kind: cell.end_scale = 0.0
			_layers(course,s,side,cell,spec)
		for i in range(n):
			var cell := row[i]
			var next := row[(i+1)%n]
			if next.kind==cell.kind and next.layers==cell.layers:
				cell.next_ends = next.ends
			else:
				var inner: float = course.edge_at((i+1)*step,side)+cell.next_width
				var shift: float = inner-course.edge_at(i*step,side)-cell.width
				var end := maxf(inner,next.wall-0.23)
				cell.next_ends = Vector4(minf(end,cell.ends.x+shift),minf(end,cell.ends.y+shift),end,next.wall)
	_find_access(course,course.bends[spec[6]-1].x)

# The run-off straight on from the Bus Stop, on the left once the road has turned back: asphalt,
# then the gravel trap at its far end. OpenStreetMap maps the trap 33 to 75 m past the last turn
# and from 15 m out; the asphalt before it is an estimate.
const BUS_STOP_TRAP := Vector2(33.0,75.0)
const BUS_STOP_ASPHALT := 15.0
func _bus_stop_trap(course) -> void:
	var exit: float = course.bends[12].y
	for k in range(floori(12.0/step),ceili(96.0/step)):
		var cell := at(exit+k*step,-1.0)
		if cell.escape: continue
		var d := k*step
		cell.apron = true
		cell.corner = 13
		cell.wall = maxf(cell.wall,lerpf(16.8,22.0,smoothstep(12.0,30.0,d)*(1.0-smoothstep(76.0,96.0,d))))

# FIA Monza 2026 competition notes, section 12. Bends 0, 2 and 6
# contain Turns 1, 4 and 8. Local transitions are estimates.
func _monza_chicanes(course) -> void:
	for j in [0,2,6]:
		var entry: float = course.bends[j].x
		var side := -1.0 if j==0 else 1.0
		for i in range(roundi((entry-100)/step),roundi(entry/step)):
			var cell := at(i*step,side)
			cell.kind = Kerb.RECESSED
			cell.corner = j+1
	var roggia: Vector2 = course.bends[2]
	for i in range(roundi(roggia.x/step),roundi((roggia.y+28)/step)):
		var s := i*step
		var fraction := inverse_lerp(roggia.x,roggia.y,s)
		# End the bypass before the second apex. Keep the gravel strip
		# clear of the rejoin and of the inside kerb at Turn 5.
		if fraction>0.23 and fraction<0.57:
			var strip := at(s,1)
			strip.escape = false
			strip.apron = true
			strip.kind = Kerb.FLAT
			strip.corner = 3
		if fraction>0.55:
			var outside := at(s,-1)
			outside.apron = true
			outside.corner = 3

# Metres between a surveyed run-off's wall and the middle of any other part of the road.
const CLEAR_OF_LEG := 34.0

# The run-off areas measured from aerial pictures (track.gd, runoff_zones). Each replaces the
# standard apron on its stretch. The wall stops short of any other part of the road.
func _survey_zones(course) -> void:
	for index in range(course.runoff_zones.size()):
		var zone: Array = course.runoff_zones[index]
		var from: float = zone[0]+course.LINE
		var span: float = zone[1]-zone[0]
		var side: float = zone[2]
		var opening: float = zone[7]
		var closing: float = zone[8]
		var steepest := 0.0
		var cells: Array[Section] = []
		for k in range(ceili(span/step)+1):
			var s := fposmod(roundi(from/step)*step+k*step,length_m)
			if side==course.pit_side and course.pit_beside(s+step*0.5): continue
			var cell := at(s,side)
			var base := maxf(cell.wall,VENUES[course.circuit_id][4])
			var share := minf(clampf(k*step/opening,0.0,1.0),clampf((span-k*step)/closing,0.0,1.0))
			var deepest := 0.0
			if zone[3] is Array:
				var along: float = zone[0]+k*step
				deepest = zone[3][0].y
				share = 1.0
				for j in range(1,zone[3].size()):
					var a: Vector2 = zone[3][j-1]
					var b: Vector2 = zone[3][j]
					if along>a.x: deepest = lerpf(a.y,b.y,clampf((along-a.x)/(b.x-a.x),0.0,1.0))
			else: deepest = zone[3]
			var wall := maxf(base,lerpf(base,deepest,share))
			while wall>base and not course.clear_of_road(course.road(s,side*wall),minf(wall-2.0,CLEAR_OF_LEG)): wall -= 1.0
			cell.wall = maxf(base,wall)
			cell.zone = index
			cell.apron = true
			cell.escape = false
			if not cells.is_empty(): steepest = maxf(steepest,absf(cell.wall-cells[-1].wall))
			cells.append(cell)
		for cell in cells: cell.flare = maxf(WALL_FLARE,steepest) if zone[3] is Array else minf(maxf(WALL_FLARE,steepest),step*1.5)

func _layers(course, s: float, side: float, cell: Section, spec: Array) -> void:
	var inner: float = course.edge_at(s,side)+cell.width
	var outer := cell.wall
	cell.ends = Vector4.ONE*inner
	if side==course.pit_side and course.pit_beside(s+step*0.5): return
	if course.circuit_id=="spa" and course.spa_layers(s,side,cell,inner): return
	if course.circuit_id=="suzuka" and course.suzuka_layers(s,side,cell,inner): return
	if course.circuit_id=="silverstone":
		var slab: float = course.slab_width(s,side)
		if slab>0:
			cell.layers = Vector4i(Ground.GRASS,Ground.CONCRETE,Ground.GRASS,Ground.DRAIN)
			cell.ends = Vector4(10.8,10.8+slab,outer-0.23,outer)
			return
	if not cell.apron and (not street or course.circuit_id=="melbourne"): return
	var first := Ground.CONCRETE if street else Ground.GRASS
	var middle := Ground.ASPHALT
	var last := Ground.DIRTY
	var border := 0.32 if street else 0.65
	var split := lerpf(inner,outer,0.73)
	if not cell.apron:
		middle = Ground.CONCRETE
	elif cell.escape:
		first = Ground.ASPHALT
		middle = Ground.ASPHALT
		split = minf(outer,inner+1.8+3.2*cell.route)
	elif not course.runoff_paved_at(s) and course.has_outside_runoff(s):
		middle = Ground.SHALLOW
		last = Ground.DEEP
		split = inner+2.1
	else:
		first = Ground.PAINT
		middle = Ground.PAINT
	if cell.zone>=0:
		var zone: Array = course.runoff_zones[cell.zone]
		first = zone[4]
		middle = zone[4]
		last = zone[5]
		split = inner+zone[6]
		if zone[4]==Ground.SHALLOW:
			first = Ground.GRASS
			split = inner+border+zone[6]
		elif zone.size()>9:
			first = Ground.PAINT
			border = zone[9]
	elif cell.corner in spec[3] and cell.kind==Kerb.EXIT and not cell.escape:
		first = Ground.TURF
		border = 0.8
	if course.circuit_id=="barcelona" and cell.corner==13 and side<0 and cell.apron:
		first = Ground.PAINT
		border = 1.85
		middle = Ground.SHALLOW
		last = Ground.DEEP
		split = inner+3.6
	if course.circuit_id=="imola" and not cell.escape and cell.apron:
		if cell.corner in [2,4,5,6] and not course.runoff_paved_at(s):
			# Short grass verge into exposed gravel. Piratella's exit
			# retains a narrow painted margin before the gravel.
			first = Ground.PAINT if cell.corner==4 and side>0 else Ground.GRASS
			border = maxf(0.0,1.5-cell.width) if first==Ground.PAINT else 0.38
			middle = Ground.SHALLOW
			last = Ground.DEEP
			split = inner+border+1.65
	if course.circuit_id=="monza" and cell.corner==3:
		var roggia: Vector2 = course.bends[2]
		var fraction := inverse_lerp(roggia.x,roggia.y,s)
		if side>0 and fraction>0.23 and fraction<0.57:
			first = Ground.PAINT
			border = 1.0-cell.width
			middle = Ground.SHALLOW
			split = inner+border+2.5
			last = Ground.ASPHALT
		elif side<0 and fraction>0.55:
			first = Ground.ASPHALT
			middle = Ground.ASPHALT if fraction<0.94 else Ground.SHALLOW
			last = Ground.DEEP
			split = inner+(4.2 if fraction<0.94 else 2.1)
	if course.circuit_id=="spa" and cell.corner==13 and side<0 and cell.apron and not cell.escape:
		var past: float = fposmod(s-course.bends[12].y,length_m)
		first = Ground.ASPHALT
		middle = Ground.ASPHALT
		last = Ground.DEEP if past>=BUS_STOP_TRAP.x and past<=BUS_STOP_TRAP.y else Ground.ASPHALT
		split = BUS_STOP_ASPHALT
	if course.circuit_id=="spielberg" and cell.corner in [9,10] and side<0 and not course.runoff_paved_at(s):
		# FIA 2024 event layout, 2.5 m of gravel then a painted apron.
		first = Ground.SHALLOW
		middle = Ground.SHALLOW
		last = Ground.PAINT
		border = 0.0
		split = inner+course.EXIT_GRAVEL
	var drain := maxf(inner,outer-0.23)
	var lip := minf(inner+border,drain)
	cell.ends = Vector4(lip,clampf(split,lip,drain),drain,maxf(inner,outer))
	cell.layers = Vector4i(first,middle,last,Ground.DRAIN)

func _find_access(course, start: float) -> void:
	# A protected opening on a straight, with an overlapping wall behind it.
	for k in range(16,ceili(length_m/4)):
		var s := floorf(fposmod(start-k*4,length_m)/4)*4
		if s<20 or s>length_m-24: continue
		if absf(course.turn_ahead(s-16,36))>0.045: continue
		for side: float in [-1.0,1.0]:
			var clear := true
			for offset in range(-16,21,4):
				var cell := at(s+offset,side)
				if cell.apron or cell.kind!=Kerb.NONE or course.tunnel_cover(s+offset)>0 or not course.barrier_allowed(s+offset,side) or not course.clear_of_road(course.road(s+offset,side*(cell.wall+4.0)),cell.wall+2.0):
					clear = false
					break
			if not clear: continue
			access_s = s
			access_side = side
			for offset in range(-12,16,2):
				var cell := at(s+offset,side)
				cell.protected_exit = true
				cell.access = offset>=0 and offset<4
			return
