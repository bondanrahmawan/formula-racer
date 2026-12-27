extends SceneTree

const Monaco := preload("res://src/tracks/monaco.gd")
const Stands := preload("res://src/tracks/monaco_stands.gd")

# Where the standing people are, read before the scenery goes to the graphics card, which gives
# nothing back in a run without a window.
func standing_people(track: Node3D) -> Array[Vector3]:
	var people: Array[Vector3] = []
	for key: Array in track.scenery.groups:
		var size: Vector3 = key[0].get_aabb().size
		if size.y>1.2 and size.y<1.6 and size.x<0.6:
			for pose: Transform3D in track.scenery.groups[key][0]: people.append(pose.origin)
	return people

func _initialize() -> void:
	run.call_deferred()

# The space the cars drive through, as short lines: across the road at four heights and along it in
# five lanes. RAY_CELL is the size in metres of the squares the lines are looked up by.
const RAY_CELL := 8.0
func road_rays(track: Node3D) -> Array:
	var rays := []
	for i in range(track.centres.size()-1):
		var s: float = i*track.STEP
		for height: float in [0.4,1.2,2.5,4.0]:
			var up := Vector3.UP*height
			rays.append([track.road(s,-track.half_width+0.5)+up,track.road(s,track.half_width-0.5)+up,s])
			for lane: float in [-5.0,-2.5,0.0,2.5,5.0]:
				rays.append([track.road(s,lane)+up,track.road(s+track.STEP,lane)+up,s])
	return rays

# Which of the lines a drawn surface crosses: line number -> the surface's node.
func crossed(track: Node3D, rays: Array) -> Dictionary:
	var cells := {}
	for k in range(rays.size()):
		var box := AABB(rays[k][0],Vector3.ZERO).expand(rays[k][1])
		for z in range(floori(box.position.z/RAY_CELL),floori(box.end.z/RAY_CELL)+1):
			for x in range(floori(box.position.x/RAY_CELL),floori(box.end.x/RAY_CELL)+1):
				if not cells.has(Vector2i(x,z)): cells[Vector2i(x,z)] = []
				cells[Vector2i(x,z)].append(k)
	var lowest := INF
	var highest := -INF
	for point: Vector3 in track.centres:
		lowest = minf(lowest,point.y)
		highest = maxf(highest,point.y+5.0)
	var found := {}
	for item: MeshInstance3D in track.find_children("*","MeshInstance3D",true,false):
		if item.mesh==null or not item.is_visible_in_tree(): continue
		for surface in range(item.mesh.get_surface_count()):
			var arrays := item.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = item.global_transform*(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var order := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX]!=null: order = arrays[Mesh.ARRAY_INDEX]
			if order.is_empty(): order = PackedInt32Array(range(points.size()))
			for j in range(0,order.size()-2,3):
				var a := points[order[j]]
				var b := points[order[j+1]]
				var c := points[order[j+2]]
				if maxf(a.y,maxf(b.y,c.y))<lowest or minf(a.y,minf(b.y,c.y))>highest: continue
				var box := AABB(a,Vector3.ZERO).expand(b).expand(c)
				for z in range(floori(box.position.z/RAY_CELL),floori(box.end.z/RAY_CELL)+1):
					for x in range(floori(box.position.x/RAY_CELL),floori(box.end.x/RAY_CELL)+1):
						for k: int in cells.get(Vector2i(x,z),[]):
							var from: Vector3 = rays[k][0]
							var to: Vector3 = rays[k][1]
							if maxf(from.y,to.y)<box.position.y or minf(from.y,to.y)>box.end.y: continue
							if Geometry3D.segment_intersects_triangle(from,to,a,b,c)!=null: found[k] = item
	return found

func run() -> void:
	var track := Monaco.new()
	track.defer_build = true
	root.add_child(track)
	var people: Array[Vector3] = []
	for step: Callable in track.build_steps().values():
		if step==track.batch_scenery: people = standing_people(track)
		step.call()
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
	# Nothing is drawn where the cars drive: a wall there need not be solid to be wrong.
	var rays := road_rays(track)
	var on_road := rays.size()
	# The hairpin's two legs run side by side with a rail between them.
	for pair: Vector2i in track.side_by_side(track.centres.size()-1,2.0*(track.half_width+track.RAIL_OFFSET),track.LEGS_APART):
		var lap: float = pair.x*track.STEP-track.LINE
		if pair.x>=pair.y or lap<1240 or lap>1285: continue
		var up := Vector3.UP*(maxf(track.centres[pair.x].y,track.centres[pair.y].y)+0.6)
		rays.append([track.centres[pair.x]*Vector3(1,0,1)+up,track.centres[pair.y]*Vector3(1,0,1)+up,pair.x*track.STEP])
	var hits := crossed(track,rays)
	var blocked := {}
	var railed := 0
	for k: int in hits:
		if k>=on_road: railed += 1
		else: blocked[roundi(rays[k][2]-track.LINE)] = hits[k].name
	for lap: int in blocked: faults.append("%s drawn across the road at lap %d" % [blocked[lap],lap])
	print("RAIL between the hairpin's legs at ",railed," of ",rays.size()-on_road," places")
	if rays.size()-on_road<15 or railed<rays.size()-on_road: faults.append("open ground between the hairpin's legs")
	# Everyone at road level stands behind the rail, and nobody on the island inside the hairpin.
	var inside := 0
	var island := 0
	for person: Vector3 in people:
		var place: Vector2 = track.station_near(track.flat(person))
		if absf(person.y-track.road(place.x).y)>2.5 or absf(place.y)>25.0: continue
		if absf(place.y)<track.wall_at(place.x,signf(place.y))+0.3:
			inside += 1
			if inside<=5: print("PERSON lap ",roundi(place.x-track.LINE)," lane ",snappedf(place.y,0.1))
		if place.y<0.0 and place.y>-20.0 and place.x>track.bends[5].x and place.x<track.bends[5].y: island += 1
	print("PEOPLE ",people.size()," in front of the rail ",inside," inside the hairpin ",island)
	if people.size()<1000: faults.append("only %d people found" % people.size())
	if inside>0: faults.append("%d people in front of the rail" % inside)
	if island>0: faults.append("%d people inside the hairpin" % island)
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
