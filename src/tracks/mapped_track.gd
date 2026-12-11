extends "res://src/tracks/track.gd"

const MAP_LICENSE := """Copyright (c) 2019-2025 Tomislav Bacinger

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE."""

var bends: Array[Vector2] = []
var bend_names := PackedStringArray()
# Game metres per metre of the mapped plan: the lap is scaled to its published length.
var plan_scale := 1.0
# The tightest centreline radius, in metres: road half width plus curb plus 1.5 metres.
func min_radius() -> float:
	return half_width+1.05+1.5
const SMOOTHING_PASSES := 9

# Tyre walls guard each named bend from this many metres before it to this many after; the
# straights between are lined with steel guardrail.
const TYRES_BEFORE := 120.0
const TYRES_AFTER := 40.0
func tyres_at(s: float) -> bool:
	if bends.is_empty(): return true
	for bend in bends:
		var span := fposmod(bend.y-bend.x,length_m)+TYRES_BEFORE+TYRES_AFTER
		if fposmod(s-bend.x+TYRES_BEFORE,length_m)<span: return true
	return false

func build_mapped_layout(points: Array, corner_ranges: Array, lap_metres: float) -> void:
	var path := Curve3D.new()
	path.bake_interval = 1.0
	for i in range(points.size()+1):
		var index := i%points.size()
		var point: Vector2 = points[index]
		var incoming: Vector2 = point-points[posmod(index-1,points.size())]
		var outgoing: Vector2 = points[(index+1)%points.size()]-point
		var tangent := (incoming.normalized()+outgoing.normalized()).normalized()
		var axis := Vector3(tangent.x,0,tangent.y)
		var handle := minf(12.0,minf(incoming.length(),outgoing.length())/3.0)
		path.add_point(Vector3(point.x,0,point.y),-axis*handle,axis*handle)
	var raw_length := path.get_baked_length()
	plan_scale = lap_metres/raw_length
	var count := roundi(lap_metres/STEP)
	length_m = count*STEP
	# Each game station advances STEP metres. Keep the physical lap at published scale.
	var bounds := AABB(Vector3.ZERO,Vector3.ZERO)
	for i in range(count):
		var fraction := fposmod(i*STEP-LINE,length_m)/length_m
		var point := path.sample_baked(fraction*raw_length)*(lap_metres/raw_length)
		centres.append(point)
		bounds = bounds.expand(point)
	# Where each survey point falls along the lap, in metres from the start of the station list.
	var survey := PackedFloat32Array()
	for k in range(points.size()): survey.append(fposmod(point_station(path,k,raw_length),length_m))
	survey.sort()
	spread_survey_bends(count,survey)
	smooth_centreline(count)
	relax_tight_bends(count)
	adjust_centreline(count)
	# A circuit's own adjustment may bend a leg tighter again.
	relax_tight_bends(count)
	centres.append(centres[0])
	for i in range(count):
		var heading := centres[(i+1)%count]-centres[posmod(i-1,count)]
		headings.append(atan2(heading.x,-heading.z))
	headings.append(headings[0])
	for bend: Array in corner_ranges:
		var entry := point_station(path,bend[0],raw_length)
		var exit_station := point_station(path,bend[1],raw_length)
		bends.append(Vector2(entry,exit_station))
		bend_names.append(str(bend[2]))
	sprint_finish = bends[0].y+50
	ground_centre = bounds.get_center()
	ground_size = Vector3(bounds.size.x+520,1,bounds.size.z+520)

# The map trace turns at its survey points; between them it is nearly straight. A real bend turns
# all along its arc, so each station is averaged over a Gaussian whose spread is SURVEY_SPREAD
# times the local spacing between survey points (the shortest of the segment it lies on and the
# two beside it), kept from SPREAD_RANGE.x to SPREAD_RANGE.y metres. Sparse points get spread over their
# gap; a densely surveyed bend, such as a real hairpin, keeps its shape.
const SURVEY_SPREAD := 1.5
const SPREAD_RANGE := Vector2(2.0,25.0)
const TIGHT_KEEP := 1.0
const SPREAD_EASE := 10
const KEEP_FADE := 12

func spread_survey_bends(count: int, survey: PackedFloat32Array) -> void:
	if survey.size()<3: return
	var m := survey.size()
	var spacing := PackedFloat32Array()
	spacing.resize(count)
	var seg := 0
	for i in range(count):
		var s := i*STEP
		while seg<m and survey[seg]<=s: seg += 1
		# Survey points a and b bracket the station; the segments either side count too.
		var a := posmod(seg-1,m)
		var b := seg%m
		var lengths := [fposmod(survey[b]-survey[a],length_m),fposmod(survey[a]-survey[posmod(a-1,m)],length_m),fposmod(survey[(b+1)%m]-survey[b],length_m)]
		spacing[i] = minf(lengths[0],minf(lengths[1],lengths[2]))
	# The spread changes gradually along the lap: the narrowest within SPREAD_EASE stations, then
	# averaged over as many, so a change in survey spacing does not itself put a kink in the road.
	var narrowest := PackedFloat32Array()
	narrowest.resize(count)
	for i in range(count):
		var least := INF
		for k in range(-SPREAD_EASE,SPREAD_EASE+1): least = minf(least,spacing[posmod(i+k,count)])
		narrowest[i] = clampf(SURVEY_SPREAD*least,SPREAD_RANGE.x,SPREAD_RANGE.y)/STEP
	var sigmas := PackedFloat32Array()
	sigmas.resize(count)
	for i in range(count):
		var sum := 0.0
		for k in range(-SPREAD_EASE,SPREAD_EASE+1): sum += narrowest[posmod(i+k,count)]
		sigmas[i] = sum/(2*SPREAD_EASE+1)
	var source := centres.duplicate()
	for i in range(count):
		var sigma := sigmas[i]
		var reach := ceili(sigma*3.0)
		var total := Vector3.ZERO
		var weights := 0.0
		for k in range(-reach,reach+1):
			var w := exp(-k*k/(2.0*sigma*sigma))
			total += source[posmod(i+k,count)]*w
			weights += w
		centres[i] = total/weights
	# A hairpin surveyed point by point is already a real arc: where spreading would bend the
	# centreline tighter than TIGHT_KEEP times the folding radius, it keeps the trace, fading back
	# over KEEP_FADE stations either side.
	var keep := PackedFloat32Array()
	keep.resize(count)
	keep.fill(0.0)
	for i in range(count):
		if bend_radius(centres[posmod(i-1,count)],centres[i],centres[(i+1)%count])<min_radius()*TIGHT_KEEP:
			for k in range(-KEEP_FADE,KEEP_FADE+1):
				var j := posmod(i+k,count)
				keep[j] = maxf(keep[j],1.0-smoothstep(KEEP_FADE*0.5,float(KEEP_FADE),absf(k)))
	for i in range(count): centres[i] = centres[i].lerp(source[i],keep[i])

func smooth_centreline(count: int) -> void:
	# The map trace bends at its survey points. Binomial passes spread each bend over
	# about 6 metres either side, so curvature and rival target speeds change gradually.
	for attempt in range(SMOOTHING_PASSES):
		var source := centres.duplicate()
		for i in range(count):
			centres[i] = (source[posmod(i-2,count)]+source[posmod(i-1,count)]*4+source[i]*6
				+source[(i+1)%count]*4+source[(i+2)%count])/16.0

func relax_tight_bends(count: int) -> void:
	# A centreline radius below the road and curb half width folds the inside edge
	# over itself. Ease those points toward their neighbours until every bend clears it.
	var limit := min_radius()
	for attempt in range(600):
		var moved := false
		for i in range(count):
			var a := centres[posmod(i-1,count)]
			var b := centres[i]
			var c := centres[(i+1)%count]
			if bend_radius(a,b,c)<limit:
				centres[i] = b.lerp((a+c)*0.5,0.5)
				moved = true
		if not moved: return

# A circuit's last change to its open centreline (count stations, not yet closed), before the
# headings are taken from it.
func adjust_centreline(_count: int) -> void:
	pass

# Eases the open centreline (count stations) around map points where the trace makes most of a
# turn at a single point. Each item is [index into points, spread in metres]: the centreline is
# averaged over a Gaussian of that spread around the station nearest the point, fully at the
# point and fading out toward the straights either side.
func ease_points(count: int, points: Array, items: Array) -> void:
	for item: Array in items:
		var target := plan_point(points[item[0]])
		var nearest := 0
		for i in range(count):
			if Vector2(centres[i].x-target.x,centres[i].z-target.z).length()<Vector2(centres[nearest].x-target.x,centres[nearest].z-target.z).length(): nearest = i
		var spread: float = item[1]/STEP
		var reach := ceili(spread*3.0)
		var source := centres.duplicate()
		for offset in range(-reach*2,reach*2+1):
			var i := posmod(nearest+offset,count)
			var total := Vector3.ZERO
			var weights := 0.0
			for k in range(-reach,reach+1):
				var w := exp(-k*k/(2.0*spread*spread))
				total += source[posmod(i+k,count)]*w
				weights += w
			var blend := 1.0-smoothstep(float(reach),float(reach*2),float(absi(offset)))
			centres[i] = source[i].lerp(total/weights,blend)

# Stations, as [index, nearest index], where another part of the lap more than 120 m away along
# it runs closer than reach metres. A coarse pass finds the places; a fine one the nearest points.
func side_by_side(count: int, reach: float) -> Array[Vector2i]:
	var near := {}
	for i in range(0,count,4):
		for j in range(0,count,4):
			var gap := absi(i-j)
			if mini(gap,count-gap)<64: continue
			if Vector2(centres[i].x-centres[j].x,centres[i].z-centres[j].z).length()<reach+10.0:
				for k in range(i-4,i+5): near[posmod(k,count)] = j
	var pairs: Array[Vector2i] = []
	for i: int in near:
		var best := reach
		var at := -1
		for k in range(near[i]-24,near[i]+25):
			var j := posmod(k,count)
			var gap := absi(i-j)
			if mini(gap,count-gap)<60: continue
			var d := Vector2(centres[i].x-centres[j].x,centres[i].z-centres[j].z).length()
			if d<best:
				best = d
				at = j
		if at>=0: pairs.append(Vector2i(i,at))
	return pairs

# A point given in the same plan metres as the circuit's POINTS, on the game's level plane.
func plan_point(point: Vector2) -> Vector3:
	return Vector3(point.x,0,point.y)*plan_scale

func point_station(path: Curve3D,index: int,raw_length: float) -> float:
	return LINE+path.get_closest_offset(path.get_point_position(index))*length_m/raw_length

func corner_marks() -> Array:
	var marks := []
	for k in range(bends.size()): marks.append([(bends[k].x+bends[k].y)*0.5,bend_names[k]])
	return marks

func has_curb(station: float) -> bool:
	var s := fposmod(station,length_m)
	for bend in bends:
		if s>=bend.x-5 and s<=bend.y+5: return true
	return false


func build_corner_boards(corner_ranges: Array, braking_corners: Array) -> void:
	reflector_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	reflector_material.albedo_color = Color("#f2cf76")
	for i in range(corner_ranges.size()):
		var entry := bends[i].x
		var approach := direction(entry-12)
		var turn := direction(entry+18)
		var side := -1.0 if Vector2(approach.x,approach.z).cross(Vector2(turn.x,turn.z))>0 else 1.0
		if braking_corners.has(i):
			for distance: int in [150,100,50]:
				var station := entry-distance
				var lane := cue_lane(station,side)
				if lane==0.0: continue
				sign_at(station,lane,str(distance),3.0,1.5,true)
			var lane := cue_lane(entry-20,side)
			if lane!=0.0:
				var panel := sign_at(entry-20,lane,"",1.35,0.76)
				# An idle marshal panel with a white locator strip, visible under floodlights.
				var strip := block(Vector3(0.98,0.09,0.05),Vector3.ZERO,Color("#eee4cc"))
				strip.reparent(panel,false)
				strip.position = Vector3(0,1.22,0.13)
			for offset: int in [65,40,15]:
				var station := entry-offset
				var marker_lane := cue_lane(station,side)
				if marker_lane==0.0: continue
				var post := block(Vector3(0.18,0.72,0.14),road(station,marker_lane)+Vector3.UP*0.36,Color("#384451"))
				var reflector := block(Vector3(0.22,0.18,0.16),post.position+Vector3.UP*0.22,Color.WHITE)
				reflector.material_override = reflector_material
		board_near(entry+3,side,str(corner_ranges[i][2]),10,1.6)
	board_near(sprint_finish,-1.0,"SPRINT",4.8,1.4)

# A name board beside station s, preferring the given side. On packed street circuits another
# leg of the road can run within reach of the board, so the whole plate must clear every part
# of the road; failing that it moves along the road a little, or is left out.
func board_near(s: float, side: float, caption: String, width: float, height: float) -> Node3D:
	for shift: float in [0.0,-8.0,8.0,-16.0,16.0]:
		var lane := board_lane(s+shift,side,width)
		if lane!=0.0: return sign_at(s+shift,lane,caption,width,height)
	return null

# The lane, nearest the preferred side, where a board width metres wide stands clear of the
# road and the pit lane; 0 where none does.
func board_lane(s: float, side: float, width: float) -> float:
	var margin := board_margin()
	var nearest := margin+width*0.5+0.5
	for preferred: float in [side,-side]:
		if preferred*pit_side>0 and paved_pit_side(s)>0: continue
		for reach: float in [16.0,nearest,20.0,24.0]:
			if reach<nearest: continue
			var lane := preferred*reach
			var clear := true
			for k in range(5):
				var point := road(s,lane+(k/4.0-0.5)*width)
				if not clear_of_road(point,margin) or in_pits(point,1.0):
					clear = false
					break
			if clear: return lane
	return 0.0

# How near any part of a name board may come to a centreline, in metres: past the curb.
func board_margin() -> float:
	return half_width+1.5

var reflector_material := StandardMaterial3D.new()

func cue_lane(s: float,side: float) -> float:
	var first := -pit_side if paved_pit_side(s)>0.0 else side
	for preferred: float in [first,-first]:
		var lane := preferred*12.0
		if lane*pit_side>0 and paved_pit_side(s)>0: continue
		# The 150/100/50 boards are 3 m wide: both plate edges must clear the road too.
		if clear_of_road(road(s,lane),half_width+2.0) and clear_of_road(road(s,lane-1.5),half_width+1.5) \
				and clear_of_road(road(s,lane+1.5),half_width+1.5): return lane
	return 0.0