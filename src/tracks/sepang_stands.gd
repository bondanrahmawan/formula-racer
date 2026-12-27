extends RefCounted

# Sepang's grandstands and roofs and the mall between the two wings of the main grandstand, from
# OpenStreetMap outlines, © OpenStreetMap contributors, ODbL, and the aerial photograph of July 2025.
# Heights, and what stands in the mall, are estimates.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const Terraces := preload("res://src/tracks/terrace_batch.gd")
const WhiteRoofs := preload("res://src/tracks/white_roofs.gd")
const Dressing := preload("res://src/tracks/dressing.gd")
const SEATS := Color("#d8dde3")
const STEEL := Color("#e4e6e4")
const UP := Vector3.UP

# The covered stands K1, outside Turns 1 and 2, and F, outside Turns 7 and 8: flat x, z points of the
# front and the rear edge in plan metres.
const K1_FRONT := [-13.7,-712.0,10.6,-711.8,33.2,-711.0,54.3,-705.5,74.6,-693.6,88.9,-676.9,99.5,-665.8,106.5,-658.4,124.6,-645.0,153.4,-634.0]
const K1_REAR := [-13.4,-742.2,10.9,-742.0,35.5,-742.0,66.9,-734.3,94.5,-718.4,115.6,-695.1,127.4,-681.9,141.4,-671.0,160.8,-664.9]
const F_FRONT := [87.2,461.2,-48.5,541.8]
const F_REAR := [104.0,489.5,-31.7,570.2]
# The curved roof over the walk along the top of the C2 hillstand.
const C2_INNER := [-223.4,194.9,-224.7,181.6,-227.6,173.1,-233.5,166.6,-239.8,162.2,-249.8,160.2,-256.3,161.0,-298.5,166.1,-319.7,167.1,-340.9,166.4,-365.6,162.9,-393.0,157.2,-414.6,149.7,-432.8,141.7,-456.6,128.5,-479.6,114.0,-492.9,103.4,-500.0,96.9,-507.8,89.3,-515.4,80.4,-523.8,69.8,-539.3,47.7,-544.5,37.3,-549.2,26.9,-553.4,16.5,-557.0,5.2,-559.3,-6.7,-560.6,-15.3,-561.2,-26.6]
const C2_OUTER := [-236.1,196.0,-237.2,184.1,-242.3,177.0,-249.5,174.3,-255.0,174.7,-297.0,179.8,-319.4,181.0,-342.9,180.5,-367.0,176.8,-387.9,172.6,-408.1,167.4,-425.8,159.9,-441.7,152.2,-465.5,139.5,-485.8,127.2,-502.9,113.5,-513.6,103.5,-525.3,90.3,-534.4,78.3,-547.6,59.6,-556.6,43.8,-561.5,32.3,-565.8,20.1,-569.8,8.0,-572.1,-3.7,-573.9,-14.4,-574.5,-26.2]

# The main grandstand has one wing along each straight, back to back: [from, to] in metres from the
# start line, the lane of the front and rear row, and the lanes its tent roof spans.
const WINGS := [[-253.0,323.0],[4470.0,5038.0]]
const ROWS := Vector2(-18.5,-34.5)
const ROOF := Vector2(-14.5,-37.5)
const BAY := 10.3
const EAVES := 15.0
const PEAK := 6.0
# The round tent over the seats inside Turn 15.
const ROUND_TENT := Vector2(-36.0,298.0)
const ROUND_REACH := 27.0

static func build(track) -> void:
	var roofs := WhiteRoofs.new(track)
	var atlas := Tribune.new(SEATS)
	var main := Terraces.new(track,atlas.mat,Color("#eceae4"))
	main.back_detail = true
	for wing: Array in WINGS:
		main.bank(along_road(track,wing[0],wing[1],24),false,0.55,true)
		tent_row(track,roofs,wing[0],wing[1])
		var beats := roundi((wing[1]-wing[0])/190.0)
		for k in range(beats): track.crowd_spots.append(track.road(track.LINE+lerpf(wing[0],wing[1],(k+0.5)/beats),-26)+UP*5.0)
	main.back_detail = false
	main.bank(along_road(track,5058.0,5236.0,16),false,0.5)
	round_tent(track,roofs)
	main.finish("MainGrandstand")
	track.taken_ground.append_array(main.bays)
	var covered := Terraces.new(track,atlas.mat,Color("#eceae4"))
	covered.roof_tint = WhiteRoofs.CLOTH
	for stand: Array in [[K1_FRONT,K1_REAR,8,0.42],[F_FRONT,F_REAR,8,0.42]]:
		var front := spread(stand[0],stand[2]*2)
		var rear := spread(stand[1],stand[2]*2)
		var sections := []
		for k in range(front.size()): sections.append([front[k].x,front[k].y,rear[k].x,rear[k].y])
		covered.bank(sections,true,stand[3])
		masts(track,roofs,front,rear,stand[3])
		var middle: Vector3 = track.plan_point(front[front.size()/2])
		track.crowd_spots.append(track.forest_floor(middle)+UP*5.0)
	covered.finish("GrandstandsK1F")
	track.taken_ground.append_array(covered.bays)
	walk_roof(track,roofs)
	for line: Array in MALL_CANOPIES: mall_canopy(track,roofs,line)
	roofs.finish("PetalRoof",0.55)

# Cross sections [front x, front z, rear x, rear z] in plan metres, following the road on the left.
static func along_road(track, from: float, to: float, count: int) -> Array:
	var sections := []
	for k in range(count+1):
		var s: float = track.LINE+lerpf(from,to,float(k)/count)
		var front: Vector2 = track.flat(track.road(s,ROWS.x))/track.plan_scale
		var rear: Vector2 = track.flat(track.road(s,ROWS.y if from<5040.0 else -29.0))/track.plan_scale
		sections.append([front.x,front.y,rear.x,rear.y])
	return sections

# count+1 points at even distances along a line of flat x, z points.
static func spread(line: Array, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in range(0,line.size(),2): points.append(Vector2(line[k],line[k+1]))
	var total := 0.0
	for k in range(points.size()-1): total += points[k].distance_to(points[k+1])
	var out := PackedVector2Array([points[0]])
	var run := 0.0
	var k := 0
	for n in range(1,count):
		var want := total*n/count
		while run+points[k].distance_to(points[k+1])<want:
			run += points[k].distance_to(points[k+1])
			k += 1
		out.append(points[k].lerp(points[k+1],(want-run)/points[k].distance_to(points[k+1])))
	out.append(points[-1])
	return out

# A row of peaked tents over a wing, one to each BAY metres, on masts behind the seats.
static func tent_row(track, roofs: WhiteRoofs, from: float, to: float) -> void:
	var count := roundi((to-from)/BAY)
	for k in range(count):
		var corners: Array[Vector3] = []
		for corner: Vector2 in [Vector2(0,ROOF.x),Vector2(1,ROOF.x),Vector2(1,ROOF.y),Vector2(0,ROOF.y)]:
			var s: float = track.LINE+lerpf(from,to,(k+corner.x)/count)
			var at: Vector3 = track.road(s,corner.y)
			at.y = track.road(s).y+EAVES
			corners.append(at)
		var middle := (corners[0]+corners[1]+corners[2]+corners[3])*0.25
		# The cloth is cut in an arch between its corners.
		var eaves: Array[Vector3] = []
		for n in range(4):
			var next := corners[(n+1)%4]
			eaves.append(corners[n])
			var half := corners[n].lerp(next,0.5)
			eaves.append(half.lerp(middle,0.06)+UP*(1.6 if n%2==0 else 0.0))
		roofs.hollow(eaves,middle+UP*PEAK)
		roofs.post(middle+UP*(PEAK-0.4),middle+UP*(PEAK+2.6),0.35)
		var foot: Vector3 = track.forest_floor(corners[3])
		roofs.post(foot,corners[3],0.7,STEEL)
		var front := corners[0].lerp(corners[3],0.2)
		roofs.post(corners[3]+Vector3.DOWN*4.0,front+UP*0.3,0.45,STEEL)

static func round_tent(track, roofs: WhiteRoofs) -> void:
	const PANELS := 16
	var middle: Vector3 = track.plan_point(ROUND_TENT)
	var ground: float = track.forest_floor(middle).y
	middle.y = ground+EAVES
	var eaves: Array[Vector3] = []
	for k in range(PANELS):
		eaves.append(middle+Vector3(cos(TAU*k/PANELS),0,sin(TAU*k/PANELS))*ROUND_REACH)
		eaves.append(middle+Vector3(cos(TAU*(k+0.5)/PANELS),0,sin(TAU*(k+0.5)/PANELS))*ROUND_REACH*0.95+UP*1.4)
		if k%2==0: roofs.post(Vector3(eaves[-2].x,ground-1.0,eaves[-2].z),eaves[-2],0.6,STEEL)
	roofs.hollow(eaves,middle+UP*8.5)
	roofs.post(Vector3(middle.x,ground-1.0,middle.z),middle+UP*12.0,1.0,STEEL)

# Masts behind a covered stand, with a stay from each to the front of the roof.
static func masts(track, roofs: WhiteRoofs, front: PackedVector2Array, rear: PackedVector2Array, rise: float) -> void:
	for k in range(0,front.size(),2):
		var near: Vector3 = track.forest_floor(track.plan_point(front[k]))
		var far: Vector3 = track.forest_floor(track.plan_point(rear[k]))
		var span := (far-near).slide(UP)
		var top: float = maxf(far.y+1.5,near.y+1.7+span.length()*rise)+3.2
		var foot := far+span.normalized()*1.4
		var head := Vector3(foot.x,top+7.0,foot.z)
		roofs.post(foot+Vector3.DOWN,head,0.7,STEEL)
		roofs.post(head,Vector3(near.x,top+1.4,near.z).lerp(Vector3(far.x,top,far.z),0.15),0.25,STEEL)

# The low vaulted roof on posts over the walk along the top of the C2 hillstand.
static func walk_roof(track, roofs: WhiteRoofs) -> void:
	const PARTS := 48
	var inner := spread(C2_INNER,PARTS)
	var outer := spread(C2_OUTER,PARTS)
	var last: Array[Vector3] = []
	for k in range(PARTS+1):
		var row: Array[Vector3] = []
		for u: float in [0.0,0.5,1.0]:
			row.append(track.forest_floor(track.plan_point(inner[k].lerp(outer[k],u))))
		var floor := maxf(row[0].y,maxf(row[1].y,row[2].y))
		if k%3==0:
			for post: Vector3 in [row[0].lerp(row[2],0.15),row[0].lerp(row[2],0.85)]:
				roofs.post(track.forest_floor(post)+Vector3.DOWN*0.5,Vector3(post.x,floor+5.0,post.z),0.5,STEEL)
		for n in range(3): row[n].y = floor+[5.4,6.8,4.6][n]
		for n in range(2):
			if k>0: roofs.quad(last[n],row[n],row[n+1],last[n+1])
		last = row
		track.taken_ground.append(Rect2(row[1].x-9.0,row[1].z-9.0,18.0,18.0))

# The red and white cloth canopies that wind along the mall, a post every fourth panel: flat x, z
# points in plan metres.
const MALL_CANOPIES := [[-88,-290,-90,-265,-85,-250,-76,-240,-69,-225,-68,-205,-75,-185,-88,-171],
	[-60,-290,-59,-270,-53,-255,-48,-250],[-48,-200,-56,-185,-60,-160,-57,-145,-46,-126,-39,-118]]
static func mall_canopy(track, roofs: WhiteRoofs, line: Array) -> void:
	var count := (line.size()-2)*3
	var points := spread(line,count)
	var last: Array[Vector3] = []
	for k in range(count+1):
		var along := (points[mini(k+1,count)]-points[maxi(k-1,0)]).normalized()
		var floor: Vector3 = track.forest_floor(track.plan_point(points[k]))
		var across := Vector3(-along.y,0,along.x)*1.5
		var row: Array[Vector3] = [floor-across+UP*3.4,floor+UP*4.3,floor+across+UP*3.4]
		if k%4==0: roofs.post(floor+Vector3.DOWN*0.3,row[1],0.25,STEEL)
		if k>0:
			for n in range(2): roofs.quad(last[n],row[n],row[n+1],last[n+1],Color("#c8433c") if k%2==0 else WhiteRoofs.CLOTH)
		last = row

# Whether a flat point in game metres is within reach of a canopy of the mall.
static func by_canopy(track, at: Vector2, reach: float) -> bool:
	for line: Array in MALL_CANOPIES:
		for point in spread(line,line.size()*2):
			if (point*track.plan_scale).distance_to(at)<reach: return true
	return false

# The mall: a small stage at its open north end with an audience, food tents and kiosks down both
# sides, a screen, and fans walking between them.
const MALL := [Vector2(-66.0,-318.0),Vector2(-48.0,150.0)]
static func fill_mall(track, dressing: Dressing, random: RandomNumberGenerator) -> void:
	var down: Vector2 = (MALL[1]-MALL[0]).normalized()
	var ahead := Vector3(down.x,0,down.y)
	var basis := Basis(UP.cross(ahead),UP,ahead)
	var place := func(z: float, x: float) -> Transform3D:
		var at: Vector2 = MALL[0].lerp(MALL[1],(z-MALL[0].y)/(MALL[1].y-MALL[0].y))
		return Transform3D(basis,track.forest_floor(track.plan_point(at)+basis.x*x))
	var stage: Transform3D = place.call(-318.0,0.0)
	dressing.put(stage,Vector3(0,0.3,0),Vector3(15,2.4,9),Color("#1d2024"),true)
	dressing.put(stage,Vector3(0,4.6,-4.2),Vector3(15,7.0,0.5),Color("#171a1e"))
	for x: float in [-7.8,7.8]:
		for z: float in [-4.2,4.6]: dressing.put(stage,Vector3(x,4.0,z),Vector3(0.6,9.4,0.6),Color("#8f979d"),true)
	dressing.put(stage,Vector3(0,8.7,0.2),Vector3(17,0.7,10.5),Color("#dfe3e4"))
	track.scenery.add_box(Vector3(9,4.6,0.12),stage*Transform3D(Basis.IDENTITY,Vector3(0,5.0,-3.8)),
		track.night_material(Color("#2c5f8f"),Color("#4d92cc")),GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color.WHITE)
	track.crowd_spots.append(stage.origin+UP*3.0)
	for z in range(-250,140,25):
		# The mall narrows from 45 m in the north to 13 m in the south.
		var half := lerpf(20.0,5.5,inverse_lerp(-318.0,130.0,z))
		for side: float in [-1.0,1.0]:
			var spot: Transform3D = place.call(z,side*(half-3.0))
			if by_canopy(track,Vector2(spot.origin.x,spot.origin.z),6.5): continue
			if (z/25)%3==0:
				if half>9.0: dressing.build_tent(spot,Color("#00a19c"))
			else:
				dressing.put(spot,Vector3(0,0.9,0),Vector3(3.0,2.6,3.0),Color("#efece3"),true,true)
				dressing.put(spot,Vector3(0,2.45,0),Vector3(3.6,0.3,3.6),[Color("#c8312f"),Color("#00a19c"),Color("#f2c12e")][posmod(z/25,3)],false,true)
	for k in range(420):
		var z := random.randf_range(-300.0,140.0) if k>150 else random.randf_range(-308.0,-280.0)
		var half := lerpf(20.0,5.5,inverse_lerp(-318.0,130.0,z))-5.5
		var spot: Transform3D = place.call(z,random.randf_range(-half,half))
		var turn := random.randf_range(0.0,TAU) if k>150 else PI
		track.scenery.add(dressing.person,Transform3D(spot.basis*Basis(UP,turn),spot.origin),dressing.people,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[random.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,Dressing.DETAIL_REACH,true)
