extends SceneTree

const Monaco := preload("res://src/tracks/monaco.gd")
const Stands := preload("res://src/tracks/monaco_stands.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var track := Monaco.new()
	root.add_child(track)
	var faults := PackedStringArray()
	var clearance := INF
	for i in range(track.centres.size()-1):
		var s := i*track.STEP
		for lane: float in [-track.half_width,0.0,track.half_width]:
			var point := track.road(s,lane)
			clearance = minf(clearance,point.y-track.forest_floor(point).y)
			if track.in_sea(track.flat(point)): faults.append("water under the road at lap %d" % (s-track.LINE))
			if track.in_building(track.flat(point),0.0) and track.tunnel_cover(s)==0.0 and minf(s-track.tunnel_start,track.tunnel_end-s)<-1.0: faults.append("building on the road at lap %d" % (s-track.LINE))
	if clearance<=0.0: faults.append("ground above the road")
	# The bed stays under the water, up to the last few metres beside the quay walls.
	var depth := INF
	var ground := Rect2(track.hill_origin,Vector2(track.hill_columns-1,track.hill_rows-1)*track.grid_spacing)
	var x := ground.position.x
	while x<ground.end.x:
		var z := ground.position.y
		while z<ground.end.y:
			var at := Vector2(x,z)
			if track.in_sea(at) and track.shore_distance_near(at)>track.grid_spacing*1.5:
				depth = minf(depth,track.water_level()-track.forest_floor(Vector3(x,0,z)).y)
			z += 11.0
		x += 11.0
	if depth<0.5: faults.append("harbour bed above the water")
	# From the chicane to the pool the harbour lies open on the driver's left.
	for lap in range(2200,2640,20):
		if not track.in_sea(track.flat(track.road(track.LINE+lap,-28.0))): faults.append("no water on the left at lap %d" % lap)
	# The pit lane where it runs beside the start straight, and the garages behind it where they stand.
	var origin: float = track.LINE+track.pit_from
	var beside := Vector2(track.pit_stretches[0].y,track.pit_stretches[1].x)
	var pits := PackedVector2Array()
	for k in range(31): pits.append(track.flat(track.road(origin+lerpf(beside.x,beside.y,k/30.0),track.pit_side*track.PIT_WALL)))
	for k in range(30,-1,-1): pits.append(track.flat(track.road(origin+lerpf(beside.x,beside.y,k/30.0),track.pit_side*track.PIT_EDGE)))
	# As mapped, the lane leaves the road after La Rascasse, before Anthony Noghes, and rejoins it
	# after Sainte Devote.
	var leaves: float = origin+track.length_m+track.pit_stretches[0].x
	if leaves<track.bends[13].y or leaves>track.bends[14].x: faults.append("pit entry not between La Rascasse and Anthony Noghes")
	if track.LINE+track.pit_to<track.bends[0].y: faults.append("pit exit before the end of Sainte Devote")
	# Its own path keeps clear of every part of the road, the buildings, the water and the hills.
	var apart := INF
	var steepest := 0.0
	for stretch in track.pit_route.stretches:
		for k in range(stretch.points.size()):
			var point: Vector3 = stretch.points[k]
			apart = minf(apart,stretch.gaps[k]-track.PitRoute.inside(stretch,k)-track.half_width)
			if k>0: steepest = maxf(steepest,absf(point.y-stretch.points[k-1].y)/track.flat(point).distance_to(track.flat(stretch.points[k-1])))
			if track.in_sea(track.flat(point)): faults.append("water under the pit lane at %d m" % (stretch.start+k*2))
			for out: float in [-4.4,0.0,4.4]:
				var at: Vector3 = point+stretch.rights[k]*out
				if track.in_building(track.flat(at),0.0): faults.append("building on the pit lane at %d m" % (stretch.start+k*2))
				if track.forest_floor(at).y>point.y: faults.append("ground above the pit lane at %d m" % (stretch.start+k*2))
	print("PIT PATH ",snappedf(apart,0.1)," m from the road's edge to its wall; steepest ",snappedf(steepest*100.0,0.1),"%")
	# Rail outside both ends of the lane, joined to the path's outer wall and in front of the buildings.
	var mouths: Array = track.pit_mouth_rails()
	var joins := 0
	for k in range(mouths.size()):
		var piece: Array = mouths[k]
		if track.in_building(track.flat(piece[0]),0.3) or track.in_building(track.flat(piece[1]),0.3): faults.append("building through the pit lane's rail")
		for end in [piece[0],piece[1]]:
			for wall in [[track.pit_route.stretches[0],0],[track.pit_route.stretches[1],-1]]:
				var foot: Vector3 = wall[0].points[wall[1]]+wall[0].rights[wall[1]]*track.PitRoute.OUTER_WALL
				if track.flat(foot).distance_to(track.flat(end))<0.6: joins += 1
	if joins!=2: faults.append("open side at the end of the pit lane's path: %d of 2 joined" % joins)
	if apart<1.0: faults.append("the pit lane's wall stands on the road")
	if steepest>0.12: faults.append("the pit lane is too steep")
	var row := PackedVector2Array()
	var first: float = track.LINE+track.pit_from+track.pit_box_at(0)-8.0
	var last: float = track.LINE+track.pit_from+track.pit_box_at(10)+8.0
	for lane: float in [track.PIT_EDGE,track.PIT_EDGE+track.PIT_GARAGE_DEPTH]:
		row.append(track.flat(track.road(first if lane==track.PIT_EDGE else last,track.pit_side*lane)))
		row.append(track.flat(track.road(last if lane==track.PIT_EDGE else first,track.pit_side*lane)))
	var sections := 0
	for site: Array in Stands.SITES:
		sections += maxi(1,roundi((site[2]-site[1])/Stands.SECTION))
		var outline := Stands.outline_of(track,site,0.0)
		for k in range(outline.size()):
			for step in range(5):
				var at := outline[k].lerp(outline[(k+1)%outline.size()],step/5.0)
				if track.in_building(at,0.0): faults.append("stand %s in a building" % site[0])
				if track.pit_route.nearest(at.x,at.y).x<track.PitRoute.OUTER_WALL+0.5: faults.append("stand %s in the pit lane's path" % site[0])
				if track.in_sea(at) and not site[7]: faults.append("stand %s in the water" % site[0])
		for lane: PackedVector2Array in [pits,row]:
			if not Geometry2D.intersect_polygons(outline,lane).is_empty(): faults.append("stand %s in the pits" % site[0])
		for other: Array in Stands.SITES:
			if other!=site and not Geometry2D.intersect_polygons(outline,Stands.outline_of(track,other,0.0)).is_empty():
				faults.append("stand %s overlaps %s" % [site[0],other[0]])
	var built := track.find_children("Grandstand*","",true,false).size()
	if built!=sections: faults.append("%d of %d stand sections built" % [built,sections])
	for index in [3,5]:
		var s: float = track.bends[index].x-20.0
		for lane: float in [-22,22]:
			var drop := track.road(s).y-track.forest_floor(track.road(s,lane)).y
			print("DROP ",index," lane ",lane," ",drop)
			if absf(drop)>=8.0: faults.append("steep ground beside bend %d" % index)
	print("CLEARANCE ",clearance," HARBOUR depth ",depth," STANDS ",built,"/",sections)
	for fault in faults: print("FAULT ",fault)
	if not faults.is_empty(): push_error("Monaco's road, harbour or stands are out of place")
	quit(0 if faults.is_empty() else 1)
