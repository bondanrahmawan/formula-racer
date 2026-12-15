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
	# The pit lane over its whole length, and the garages behind it where they stand.
	var pits := PackedVector2Array()
	for k in range(int(track.pit_length()/10.0)+1): pits.append(track.flat(track.road(track.LINE+track.pit_from+k*10.0,track.pit_side*track.PIT_WALL)))
	for k in range(int(track.pit_length()/10.0),-1,-1): pits.append(track.flat(track.road(track.LINE+track.pit_from+k*10.0,track.pit_side*track.PIT_EDGE)))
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
