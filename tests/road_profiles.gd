extends SceneTree

const Race := preload("res://src/race/race.gd")
const Track := Race.Track
var failures := 0
var race: Race

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(race.profile.circuit+" "+label)

func run() -> void:
	var ids := Array(OS.get_cmdline_user_args())
	if ids.is_empty(): ids = Race.COURSE_PATHS.keys()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://road_profiles_test.cfg"
	race.profile.circuit = ids[0]
	race.profile.options.grid_size = 22
	root.add_child(race)
	race.set_spectate(true)
	for id in ids:
		if race.profile.circuit!=id: race.select_circuit(id,false)
		race.start_session("race")
		race.countdown = 0
		race.grid_intro = 0
		check(race.track.circuit_id==id and race.cars.size()==22 and race.driver_lines.size()==22,"grid")
		var first := race.cars[0].s
		for tick in range(65): await physics_frame
		check(race.cars[0].s>first,"race start")
		check_road(race.track)
		check_boundaries(race.track)
		for car in race.cars:
			check(car.boundaries==race.track.boundaries and car.road_profile==race.track.profile_edges and car.position.is_finite(),"car profile")
		print(id," cars=",race.cars.size()," failures=",failures)
	race.queue_free()
	await process_frame
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func check_road(course: Track) -> void:
	var target := 12.5 if course.circuit_id in ["monaco","baku","zandvoort"] else 13.0 if course.circuit_id in ["imola","interlagos"] else 16.0
	var n := course.centres.size()-1
	var total := 0.0
	var counted := 0
	var passage := INF
	var smallest := INF
	var largest := 0.0
	var shift := 0.0
	var jump := 0.0
	var excess := 0.0
	var misses := 0
	var clearance := INF
	var space := course.get_world_3d().direct_space_state
	for i in range(n):
		var s := i*Track.STEP
		var edges := course.profile_edges.at(s)
		var width := edges.y-edges.x
		var radius := Track.bend_radius(course.centres[posmod(i-1,n)],course.centres[i],course.centres[i+1])
		clearance = minf(clearance,radius-maxf(-edges.x,edges.y)-Race.Car.CURB_WIDTH)
		# Baku's Old City passage has its own width. The rest keeps the usual range.
		if course.circuit_id=="baku" and course.castle_at(s)>0.0:
			passage = minf(passage,width)
		else:
			total += width
			counted += 1
			smallest = minf(smallest,width)
		largest = maxf(largest,width)
		shift = maxf(shift,absf(edges.x+edges.y))
		jump = maxf(jump,edges.distance_to(course.profile_edges.at(s+Track.STEP)))
		var bounds := course.limits_at(s)
		for line in race.driver_lines:
			excess = maxf(excess,maxf(bounds.x-line[i],line[i]-bounds.y))
		# Sample inside triangles, away from ambiguous ray hits on shared seams.
		s += 0.63
		edges = course.profile_edges.at(s)
		for lane: float in [edges.x+0.35,0.0,edges.y-0.35]:
			var at := course.road(s,lane)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.2,at-Vector3.UP*0.2,1))
			# The crown is a shared triangle edge. If the ray lands exactly
			# on it, require both adjacent faces within a millimetre.
			if lane==0.0 and hit.is_empty():
				var supported := true
				for offset: float in [-0.001,0.001]:
					var point := course.road(s,offset)
					var adjacent := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.2,point-Vector3.UP*0.2,1))
					if adjacent.is_empty() or absf(adjacent.position.y-point.y)>0.025:
						supported = false
				if supported:
					print("Crown seam supported on both sides at ",s)
					continue
			if hit.is_empty() or absf(hit.position.y-at.y)>0.025:
				misses += 1
				if misses<=12: print("collision at ",s," lane ",lane," expected ",at.y," got ",hit.get("position",Vector3.INF).y," face ",hit.get("face_index",-1))
	print("width metres %.3f..%.3f mean %.3f step %.3f line excess %.4f collision misses %d" % [smallest,largest,total/counted,jump,excess,misses])
	if course.circuit_id=="baku":
		print("old city passage width metres %.3f" % passage)
		check(absf(passage-7.6)<0.001,"old city passage width")
		# The cars' quick edge check has to know the passage on every lap.
		for lap in range(3):
			for i in range(n):
				var s := i*Track.STEP
				var edges := course.profile_edges.at(s)
				if course.profile_edges.clearance_at(s+lap*course.length_m)>minf(-edges.x,edges.y)+0.001:
					check(false,"edge check at %d m on lap %d" % [i*2,lap+1])
					break
	# The lap mean was set before Baku's passage closed in, so its other roads average 0.02 m more.
	check(absf(total/counted-target)<(0.03 if course.circuit_id=="baku" else 0.001) and largest-smallest>0.25 and shift>0.04,"width and asymmetry")
	check(largest<=course.half_width*2+0.001 and smallest>=2*target-course.half_width*2-0.001,"width range")
	check(jump<0.13 and excess<0.001,"continuous edges and legal lines")
	check(clearance>0,"inside kerb cannot fold")
	check(misses==0,"collision under both edges and crown")
	check(course.profile_edges.at(-1).is_equal_approx(course.profile_edges.at(course.length_m-1)),"lap wrap")
	for s: float in [Track.LINE+course.pit_from,Track.LINE+course.pit_to]:
		check(course.pit_join<=course.edge_at(s,course.pit_side)-Track.LINE_MARGIN+0.001,"pit joins")
	for i in range(ceili(course.pit_length()/Track.STEP)):
		var d := i*Track.STEP+0.63
		var s := Track.LINE+course.pit_from+d
		var lane := course.pit_lane_at(d)
		var point := course.pit_road(s,lane)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.2,point-Vector3.UP*0.2,1))
		if hit.is_empty() or absf(hit.position.y-point.y)>0.025:
			print("pit ",s," lane ",lane," curb ",course.curb_at(s,lane)," edge ",course.edge_at(s,lane)," delta ",hit.get("position",Vector3.INF).y-point.y)
			check(false,"pit lane collision at "+str(s))
			break

func check_boundaries(course: Track) -> void:
	var bounds := course.boundaries
	var space := course.get_world_3d().direct_space_state
	var kinds := {}
	var materials := {}
	var probes := 0
	var misses := 0
	var outside := 0
	var escape := 0
	var single := 0
	var wall_hits := 0
	var austrian_exits := {}
	var bad_band := 0
	for side: float in [-1,1]:
		for i in range(course.centres.size()-1):
			var s := (i+0.41)*Track.STEP
			var cell := bounds.at(s,side)
			var edge := course.edge_at(s,side)
			var width := course.kerb_width(s,side)
			if cell.apron: outside += 1
			if cell.escape: escape += 1
			if width>0:
				kinds[cell.kind] = true
				if course.kerb_width(s,-side)==0: single += 1
				if i%3==0:
					var at := course.road(s,side*(edge+width*0.74))
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.22,at-Vector3.UP*0.22,1))
					probes += 1
					if hit.is_empty() or absf(hit.position.y-at.y-cell.height(3,0.41))>0.018:
						misses += 1
						if misses<=3: print("kerb mismatch ",s," side ",side," kind ",cell.kind," delta ",hit.get("position",Vector3.INF).y-at.y)
			var start := edge+width
			if course.circuit_id=="spielberg" and side<0 and cell.corner in [9,10] and cell.kind==Track.Boundary.Kerb.EXIT and cell.layers.z==Track.Boundary.Ground.PAINT:
				if cell.surface(start+2.49,0.41)==Track.Boundary.Ground.SHALLOW and cell.surface(start+2.51,0.41)==Track.Boundary.Ground.PAINT:
					austrian_exits[cell.corner] = true
			for j in range(4):
				var end := lerpf(cell.ends[j],cell.next_ends[j],0.41)
				if end<start-0.001 or end>bounds.wall_at(s,side)+0.001: bad_band += 1
				if end-start>0.04:
					var material := cell.surface((start+end)*0.5,0.41)
					materials[material] = true
				start = end
			if i%64==0 and course.barrier_allowed(s,side) and not cell.access:
				var wall := bounds.wall_at(s,side)
				var p := course.verge_floor(s,side*wall)+Vector3.UP*0.51
				var v := course.across(s)*side*0.65
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p-v,p+v,1))
				if not hit.is_empty() and hit.collider.is_in_group(Track.BARRIER_GROUP): wall_hits += 1
	print("kerb kinds ",kinds.keys()," probes ",probes," misses ",misses," layers ",materials.keys()," invalid bands ",bad_band," wall hits ",wall_hits)
	check(kinds.size()>=2 and single>0 and misses==0,"individual kerbs and collision")
	# Zandvoort has no paved escape road beside a bend: its run-off is grass, gravel and asphalt strips.
	check(outside>0 and (escape>0 or course.circuit_id=="zandvoort") and materials.size()>=3 and bad_band==0,"runoff bands")
	if course.circuit_id=="spielberg": check(austrian_exits.size()==2,"2.5 m of gravel before paint at both exits")
	if course.circuit_id=="monaco":
		check(not materials.has(Track.Boundary.Ground.DEEP) and not materials.has(Track.Boundary.Ground.SHALLOW),"paved street runoff")
	check(wall_hits>=10,"wall impact surfaces")
	check(bounds.access_s>=0 and course.has_node("RecoveryShield"),"protected recovery lane")
	if bounds.access_s>=0:
		var s := bounds.access_s+1.0
		var side := bounds.access_side
		var p := course.verge_floor(s,side*bounds.wall_at(s,side))+Vector3.UP*0.5
		var v := course.across(s)*side
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p-v,p+v*5,1))
		check(not hit.is_empty() and hit.position.distance_to(p)>3.0 and hit.collider.is_in_group(Track.BARRIER_GROUP),"recovery opening and rear shield")
