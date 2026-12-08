extends "res://src/tracks/hill_track.gd"

# Bacinger map, rotated into game coordinates from the grid on Boulevard Albert Ier.
# https://raw.githubusercontent.com/bacinger/f1-circuits/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/mc-1929.geojson
const LAP_METRES := 3337.0
const POINTS := [
	Vector2(0.00,0.00), Vector2(0.00,-39.98), Vector2(2.87,-91.58), Vector2(7.59,-124.82),
	Vector2(12.64,-150.05), Vector2(19.17,-176.08), Vector2(26.72,-193.76), Vector2(34.63,-209.48),
	Vector2(38.77,-219.23), Vector2(41.39,-227.95), Vector2(42.68,-241.58), Vector2(43.63,-249.98),
	Vector2(47.04,-254.55), Vector2(54.43,-256.87), Vector2(71.87,-258.55), Vector2(87.00,-257.08),
	Vector2(107.96,-256.68), Vector2(137.19,-256.23), Vector2(163.29,-257.13), Vector2(230.74,-266.98),
	Vector2(268.35,-271.74), Vector2(302.28,-272.42), Vector2(325.30,-271.06), Vector2(343.94,-274.93),
	Vector2(398.71,-291.97), Vector2(422.53,-298.02), Vector2(456.43,-300.73), Vector2(484.42,-300.68),
	Vector2(511.22,-301.37), Vector2(526.67,-304.45), Vector2(546.16,-313.14), Vector2(563.97,-327.12),
	Vector2(574.66,-339.52), Vector2(580.59,-353.28), Vector2(582.08,-368.34), Vector2(581.54,-382.80),
	Vector2(578.18,-399.11), Vector2(572.88,-414.91), Vector2(562.55,-425.59), Vector2(552.89,-437.63),
	Vector2(548.16,-443.13), Vector2(543.87,-448.91), Vector2(540.26,-461.22), Vector2(540.08,-471.35),
	Vector2(543.57,-479.95), Vector2(551.03,-491.36), Vector2(557.66,-499.18), Vector2(577.56,-518.14),
	Vector2(679.76,-622.33), Vector2(686.92,-629.85), Vector2(696.11,-631.13), Vector2(706.41,-626.52),
	Vector2(713.01,-619.29), Vector2(717.04,-608.83), Vector2(716.61,-597.78), Vector2(715.56,-588.72),
	Vector2(715.39,-581.22), Vector2(718.59,-571.78), Vector2(722.81,-564.33), Vector2(730.51,-549.42),
	Vector2(735.33,-536.49), Vector2(736.84,-528.86), Vector2(739.49,-524.11), Vector2(744.46,-521.94),
	Vector2(750.68,-522.85), Vector2(755.79,-526.85), Vector2(758.08,-533.26), Vector2(755.93,-539.29),
	Vector2(749.16,-545.87), Vector2(730.84,-577.45), Vector2(728.63,-584.73), Vector2(729.49,-591.34),
	Vector2(731.96,-596.16), Vector2(735.02,-600.55), Vector2(746.28,-604.46), Vector2(763.10,-606.33),
	Vector2(772.40,-608.38), Vector2(781.99,-610.73), Vector2(795.18,-613.34), Vector2(809.00,-612.39),
	Vector2(815.73,-607.73), Vector2(816.83,-596.12), Vector2(804.97,-530.87), Vector2(785.28,-464.82),
	Vector2(768.68,-423.37), Vector2(752.64,-394.43), Vector2(727.62,-362.27), Vector2(700.34,-335.93),
	Vector2(661.76,-304.24), Vector2(609.79,-281.75), Vector2(579.32,-271.81), Vector2(520.79,-253.96),
	Vector2(482.07,-246.43), Vector2(425.75,-241.29), Vector2(389.89,-240.77), Vector2(370.78,-239.89),
	Vector2(366.83,-234.95), Vector2(365.92,-230.25), Vector2(364.02,-224.91), Vector2(360.87,-219.85),
	Vector2(352.60,-218.22), Vector2(341.20,-217.93), Vector2(329.87,-226.72), Vector2(323.17,-228.13),
	Vector2(223.19,-229.19), Vector2(173.42,-229.07), Vector2(127.56,-228.40), Vector2(114.88,-228.29),
	Vector2(106.41,-228.04), Vector2(99.57,-222.72), Vector2(87.55,-205.56), Vector2(77.05,-188.74),
	Vector2(68.13,-171.70), Vector2(63.54,-159.33), Vector2(57.43,-137.51), Vector2(51.78,-99.45),
	Vector2(50.84,-89.93), Vector2(52.70,-83.04), Vector2(57.37,-75.97), Vector2(68.42,-65.19),
	Vector2(75.61,-56.42), Vector2(78.04,-47.76), Vector2(77.79,-35.78), Vector2(80.28,47.23),
	Vector2(81.84,61.94), Vector2(82.32,66.62), Vector2(81.14,72.63), Vector2(76.87,76.96),
	Vector2(68.21,81.35), Vector2(59.79,84.08), Vector2(57.18,89.33), Vector2(57.05,101.10),
	Vector2(62.30,128.69), Vector2(67.68,149.67), Vector2(73.81,166.49), Vector2(85.22,189.00),
	Vector2(100.61,209.72), Vector2(112.74,219.19), Vector2(126.55,228.23), Vector2(133.48,232.58),
	Vector2(136.62,237.30), Vector2(139.09,250.79), Vector2(136.05,257.32), Vector2(128.80,260.33),
	Vector2(98.02,263.93), Vector2(81.10,264.22), Vector2(70.17,262.90), Vector2(60.67,260.09),
	Vector2(55.20,254.59), Vector2(52.01,250.21), Vector2(53.14,241.16), Vector2(52.74,233.69),
	Vector2(51.14,224.36), Vector2(37.36,201.40), Vector2(27.91,179.96), Vector2(20.46,163.85),
	Vector2(14.33,134.45), Vector2(3.04,53.44), Vector2(0.48,27.47)
]
const BENDS := [
	[8,15,"SAINTE DEVOTE"],
	[17,26,"BEAU RIVAGE"],
	[27,34,"MASSENET"],
	[38,46,"CASINO"],
	[48,55,"MIRABEAU HAUTE"],
	[61,68,"GRAND HOTEL HAIRPIN"],
	[70,75,"MIRABEAU BAS"],
	[78,82,"PORTIER"],
	[83,90,"TUNNEL"],
	[94,103,"NOUVELLE CHICANE"],
	[106,111,"TABAC"],
	[115,122,"SWIMMING POOL ENTRY"],
	[124,131,"SWIMMING POOL EXIT"],
	[137,144,"LA RASCASSE"],
	[146,153,"ANTHONY NOGHES"]
]

# Half the road's width: Monaco's streets are narrower than a permanent circuit.
const HALF := 6.5
# The two legs of the hotel hairpin run side by side about 14 m apart on the map. Each is eased
# outward until their roads and curbs clear each other by this much, with one rail between them.
const HAIRPIN_CLEARANCE := 0.4
# Steel rails stand this far beyond the road edge, with a catch fence this tall on top, in metres.
const RAIL_OFFSET := 2.9
const FENCE_HEIGHT := 3.2

func build_layout() -> void:
	# True north on the game plane, from fitting the map to its surveyed route.
	north = Vector2(0.139,-0.99)
	land_tint = Color("#7a7a68")
	city_tint = Color("#d2c3ad")
	# Typical air temperature on race day, in °C.
	usual_temp_c = 22.0
	# The usual setup (car_setup.gd), which the rivals run: the fastest the speed plan finds here.
	setup_wing = 9
	set_road_width(HALF)
	# The town climbs the steep hillside behind the harbour, so the ground keeps rising.
	hillside_rise = 200.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	# Approximate heights, in metres above the sea, at lap distances anchored to the corners: the
	# climb from Sainte Devote to Casino Square, the descent through Mirabeau to a level terrace
	# around the hotel hairpin, so its two side-by-side legs stand at one height, then the steep
	# drop past Mirabeau Bas and Portier to the harbour front.
	apply_profile([Vector2(0,3),Vector2(295,4),Vector2(703,28),Vector2(944,43),
		Vector2(1047,42),Vector2(1210,28),Vector2(1420,28),Vector2(1540,17),
		Vector2(1663,6),Vector2(1931,2),Vector2(2843,2),Vector2(LAP_METRES,3)],LAP_METRES)
	rolling_terrain = true
	grid_spacing = 8.0
	terrain_margin = 6.0
	# Steep urban terraces let the upper streets keep their elevation above the tunnel.
	terrain_clearance_grade = 0.82
	embankment_width = 25.0
	# Keep transitions compact between the stacked streets at Mirabeau and Portier.
	embankment_most = embankment_width
	# The town lines the streets in place of trackside furniture.
	trackside_furniture = false
	pit_from = -155
	pit_to = 175
	pit_taper = 58
	pit_box_from = -62
	sprint_finish = bends[3].y+18
	grass_color = Color("#756d64")
	verge_color = Color("#777571")
	tunnel_start = floorf(bends[7].y+16)
	tunnel_end = tunnel_start+10.0*ceilf((floorf(bends[8].y)-tunnel_start)/10.0)

var basin := Transform3D.IDENTITY
const BASIN_HALF := Vector2(20,37.5)

func build_rolling_heights() -> void:
	super.build_rolling_heights()
	var harbour := (bends[10].y+bends[12].x)*0.5
	var heading := direction(harbour)
	basin = Transform3D(Basis(Vector3.UP,atan2(-heading.x,-heading.z)),road(harbour,-46)-Vector3.UP*0.35)
	basin.origin -= basin.basis.x*5.0
	var into := basin.affine_inverse()
	var inland := north.rotated(-PI*0.25)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var point := hill_vertex(x,z)
			var local := into*point
			var edge := (Vector2(local.x,local.z).abs()-BASIN_HALF).max(Vector2.ZERO).length()
			var index := z*hill_columns+x
			if edge<grid_spacing*2.5:
				var bed := basin.origin.y-1.4
				hill_heights[index] = lerpf(minf(point.y,bed),point.y,smoothstep(grid_spacing*1.5,grid_spacing*2.5,edge))
			else:
				# The city rises inland beyond the circuit. Only lift ground clear of all streets.
				var delta := Vector2(point.x-basin.origin.x,point.z-basin.origin.z)
				var rise := clampf(delta.dot(inland)*0.17,0.0,110.0)
				if rise>0.0:
					var closest := INF
					for i in range(0,centres.size()-1,24):
						var p := centres[i]
						closest = minf(closest,Vector2(point.x-p.x,point.z-p.z).length_squared())
					hill_heights[index] += rise*smoothstep(72.0,280.0,sqrt(closest))

func town_allowed(location: Vector3) -> bool:
	var local := basin.affine_inverse()*location
	return absf(local.x)>BASIN_HALF.x+17.0 or absf(local.z)>BASIN_HALF.y+17.0

func tree_allowed(location: Vector3) -> bool:
	var local := basin.affine_inverse()*location
	return absf(local.x)>BASIN_HALF.x+4.0 or absf(local.z)>BASIN_HALF.y+4.0

func adjust_centreline(count: int) -> void:
	var gap := 2.0*(half_width+1.05)+HAIRPIN_CLEARANCE
	var push := PackedVector3Array()
	push.resize(count)
	push.fill(Vector3.ZERO)
	var original := centres.duplicate()
	for attempt in range(4):
		for pair in side_by_side(count,gap+0.3):
			var away := centres[pair.x]-centres[pair.y]
			away.y = 0
			var need := gap+0.3-away.length()
			if need>0: push[pair.x] += away.normalized()*need*0.5
		# Spread each push along the road so the leg bends out gradually.
		for k in range(12):
			var source := push.duplicate()
			for i in range(count):
				push[i] = (source[posmod(i-1,count)]+source[i]*2+source[(i+1)%count])/4.0
		for i in range(count): centres[i] = original[i]+push[i]

# Name boards stand behind the steel rails, never between them and a neighbouring street.
func board_margin() -> float:
	return half_width+RAIL_OFFSET+0.8

# The escape road on the outside of Sainte Devote.
func has_outside_runoff(s: float) -> bool:
	return s>=bends[0].x-12 and s<bends[0].y+10

var tunnel_start: float
var tunnel_end: float
var tunnel_lights: Array[OmniLight3D] = []
var tunnel_bounds := AABB()
var tunnel_lights_on := true

func update_lights(view: Vector3) -> void:
	super.update_lights(view)
	if tunnel_lights.is_empty(): return
	var near := tunnel_bounds.has_point(view)
	if near!=tunnel_lights_on:
		tunnel_lights_on = near
		for light in tunnel_lights:
			light.visible = near

func tunnel_cover(s: float) -> float:
	var station := fposmod(s,length_m)
	return smoothstep(0.0,18.0,minf(station-tunnel_start,tunnel_end-station))

func asphalt_color(s: float) -> Color:
	# Keep the portal gradient visible on graphics settings without sun shadows.
	return super.asphalt_color(s).darkened(snappedf(tunnel_cover(s),0.125)*0.35)

func build_scenery() -> void:
	build_start_bridge("M O N A C O")
	build_pit_garages(Color("#a84d43"))
	build_corner_boards(BENDS,[0,4,5,9,13])
	build_rails()
	build_street_lamps()
	# Follow the road through the tunnel so the portals and roof clear both lanes.
	var lamp := StandardMaterial3D.new()
	lamp.emission_enabled = true
	lamp.emission = Color("#ffe3af")
	lamp.emission_energy_multiplier = 2.0
	for s in range(int(tunnel_start),int(tunnel_end),10):
		var middle := road(s+5)
		var roof := block(Vector3(2*half_width+6,1.2,11),middle+Vector3.UP*7.2,Color("#625e58"))
		roof.look_at(road(s+15)+Vector3.UP*7.2)
		var lining := block(Vector3(0.55,7.4,10.7),road(s+5,-half_width-2.1)+Vector3.UP*3.35,Color("#a39e92"))
		lining.basis = roof.basis
		var stripe := block(Vector3(0.08,0.38,10.7),lining.position+roof.basis.x*0.3-Vector3.UP*1.6,Color("#d2b881"))
		stripe.basis = lining.basis
		var pillar := block(Vector3(0.9,7,1.4),road(s+5,half_width+2.2)+Vector3.UP*3.4,Color("#d7c8b4"))
		pillar.rotation.y = roof.rotation.y
		var strip := block(Vector3(0.45,0.12,6.4),road(s+5,-3.6)+Vector3.UP*6.52,Color("#ffe3af"))
		strip.basis = roof.basis
		strip.material_override = lamp
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if (s-int(tunnel_start))%30==10:
			var light := OmniLight3D.new()
			light.position = strip.position-Vector3.UP*0.3
			light.light_color = lamp.emission
			light.light_energy = 1.3
			light.omni_range = 19.0
			light.omni_attenuation = 0.75
			light.visible = false
			add_child(light)
			tunnel_lights.append(light)
	tunnel_lights_on = false
	if not tunnel_lights.is_empty():
		tunnel_bounds = AABB(tunnel_lights[0].position,Vector3.ZERO)
		for light in tunnel_lights:
			tunnel_bounds = tunnel_bounds.expand(light.position)
		tunnel_bounds = tunnel_bounds.grow(180.0)
	var facades := [Color("#d4ad92"),Color("#e2d4bd"),Color("#d7b591")]
	var windows := SurfaceTool.new()
	windows.begin(Mesh.PRIMITIVE_TRIANGLES)
	windows.set_material(material(Color("#37515b")))
	for s in range(0,int(length_m),31):
		var height := 12.0+float(s%19)
		var side := -1.0 if s<int(bends[7].y) or s>int(bends[13].x) else 1.0
		var lane := side*(half_width+15.0+s%6)
		# The harbour road passes the pit straight, so no building stands where it would reach
		# into the pit lane or its garages (a building is 20 m long).
		if in_pits(road(s,lane),10.0): continue
		var building := landmark_block(Vector3(14,height,20),s,lane,0,facades[s%3],half_width+15.0)
		if building!=null:
			if s<bends[6].x and s%62==0:
				# Awnings face the pavement and follow the orientation of each apartment.
				var cloth := Color("#aa554c") if s%124==0 else Color("#46736c")
				for bay in [-1,0,1]:
					var canopy := block(Vector3(2.3,0.2,4.9),building.to_global(Vector3(-side*7.85,3.3-height/2,bay*6.0)),cloth)
					canopy.basis = building.basis*Basis(Vector3.BACK,side*0.15)
			if s>=bends[2].y and s<=bends[3].y:
				build_roof_pavilions(building,height)
			for floor_index in range(1,int(height/4)):
				var balcony := block(Vector3(14.8,0.35,20.6),building.position+Vector3.UP*(floor_index*4-height/2),Color("#eae2d6"))
				balcony.rotation.y = building.rotation.y
				for bay in range(-2,3):
					var x := -side*7.03
					var y := floor_index*4.0-height/2+0.5
					var z := bay*3.8
					add_quad(windows,building.to_global(Vector3(x,y,z-1.1)),
						building.to_global(Vector3(x,y,z+1.1)),building.to_global(Vector3(x,y+2.2,z-1.1)),
						building.to_global(Vector3(x,y+2.2,z+1.1)))
	var glazing := MeshInstance3D.new()
	glazing.mesh = windows.commit()
	add_child(glazing)
	# Port Hercule lies inside the harbour-front section, on the driver's left.
	var harbour := (bends[10].y+bends[12].x)*0.5
	# The harbour's water moves in small flat-faced waves.
	var water := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = BASIN_HALF*2.0
	surface.subdivide_width = 12
	surface.subdivide_depth = 24
	surface.material = water_material(Color("#467f92"))
	water.mesh = surface
	water.name = "Harbour"
	water.transform = basin
	add_child(water)
	build_quay()
	# Yachts moored in two rows, of a few sizes.
	var sizes := [1.0,0.8,1.25,0.9,1.0,1.4,0.75,1.1,0.85]
	var hull_mesh := yacht_hull()
	for i in range(sizes.size()):
		var size: float = sizes[i]
		var row := i%2
		var at := water.to_global(Vector3(-5.0 if row==0 else 9.0,0.35,-27+floori(i/2.0)*13.0+row*5.0))
		scenery.add(hull_mesh,Transform3D(basin.basis.scaled(Vector3.ONE*size),at),
			material(Color("#ece6d9")),GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		var cabin := block(Vector3(3,1.7,5)*size,at+Vector3.UP*1.1*size,Color("#aebfc2"))
		cabin.rotation.y = water.rotation.y
		var mast := block(Vector3(0.16,8*size,0.16),at+Vector3.UP*4.4*size,Color("#52585a"))
		mast.rotation.y = water.rotation.y
		var upper := block(Vector3(2.8,0.65,4.4)*size,cabin.position+Vector3.UP*1.10*size,Color("#385f70"))
		upper.rotation.y = cabin.rotation.y
		var deck := block(Vector3(3.0,0.14,2.0)*size,at+basin.basis*Vector3(0,0.66,3.7)*size,Color("#b29168"))
		deck.basis = basin.basis
		var pennant := block(Vector3(1.15,0.42,0.05),mast.position+Vector3.UP*3.66*size+water.basis.x*0.52,Color("#c04c43"))
		pennant.rotation.y = mast.rotation.y
	crowd_spots.append(road(bends[3].x,-23))
	for offset: float in [-22.0,0.0,22.0]:
		grandstand(harbour+offset,16,18,3,Color("#a44b45"),false,true)
	crowd_spots.append(road(harbour,20))
	# The town fills the hillside beyond the first row of buildings, and palms grow in its gaps.
	Town.new(self,1929).build()
	build_dressing()
	tree_mix = {"palm":0.7,"broadleaf":0.3}
	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	build_forest(rng,160)

# Race-weekend dressing (dressing.gd), not from the map: spectators packed along the pavements
# behind the debris fences, two or three deep, and small stands wherever there is room between
# the road and the buildings. Nothing stands in the tunnel, the pits or the harbour.
const Dressing := preload("res://src/tracks/dressing.gd")
const STAND_RED := Color("#a44b45")
const STAND_WHITE := Color("#e9e4da")
func build_dressing() -> void:
	gather_boxes(self)
	var dressing := Dressing.new(self)
	dressing.mark_taken()
	var k := 0
	for bend: Vector2 in bends:
		var side := outside_of(bend)
		var s := bend.x-50.0
		while s<bend.y+20.0:
			# Each stand's footprint: rows reaching about 7 m back from 15 m out, 18 m long.
			var place := dressing.frame(s,side*18.5)
			if tunnel_cover(s)==0.0 and tree_allowed(place.origin) and dressing.allowed(s,side*18.5,place,Vector2(4.0,10.0)):
				grandstand(s,side*15.0,18,3,STAND_RED if k%2==0 else STAND_WHITE,false,true)
				dressing.claim(place,Vector2(4.0,10.0))
				k += 1
			s += 22.0
	gather_boxes(self)
	dressing = Dressing.new(self)
	dressing.mark_taken()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1930
	# The pavement runs from the fence, RAIL_OFFSET beyond the kerb, to the buildings' fronts.
	var near: float = half_width+RAIL_OFFSET+1.2
	const BLOCK := 6.0
	for side: float in [-1.0,1.0]:
		var s := 0.0
		while s<length_m:
			var place := dressing.frame(s+BLOCK*0.5,side*(near+1.6))
			var clear := tunnel_cover(s)==0.0 and tunnel_cover(s+BLOCK)==0.0 and not in_pits(place.origin,6.0) \
				and tree_allowed(place.origin) and clear_of_road(place.origin,near-0.5) \
				and dressing.room_for(place.origin,Vector2(1.8,BLOCK*0.5),place.basis)
			var at := s
			while clear and at<s+BLOCK:
				for row in range(3):
					if rng.randf()<0.35: continue
					var spot := dressing.frame(at+rng.randf_range(-0.3,0.3),side*(near+row*1.1+rng.randf_range(-0.2,0.2)))
					var look := Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.4,0.4))
					scenery.add(dressing.person,Transform3D(spot.basis*look.scaled(Vector3(1,rng.randf_range(0.9,1.08),1)),spot.origin),dressing.people,
						GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Dressing.SHIRTS[rng.randi_range(0,Dressing.SHIRTS.size()-1)],0.0,-1.0,true)
				at += 1.0
			s += BLOCK

func yacht_hull() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := PackedVector2Array([Vector2(0,-6),Vector2(1.65,-3.4),Vector2(2,0),
		Vector2(1.8,5.2),Vector2(-1.8,5.2),Vector2(-2,0),Vector2(-1.65,-3.4)])
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		var top := Vector3(a.x,0.62,a.y)
		var next := Vector3(b.x,0.62,b.y)
		add_quad(surface,top,next,Vector3(a.x*0.62,-0.75,a.y*0.85),Vector3(b.x*0.62,-0.75,b.y*0.85))
		for vertex: Vector3 in [Vector3.UP*0.62,top,next]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	return surface.commit()

# Lamps follow the pavement up Beau Rivage and around Casino Square. A tight
# switchback can put a different street or the pit lane behind the first rail.
func build_street_lamps() -> void:
	var iron := Color("#405151")
	var glass := night_material(Color("#f1e5c9"),Color("#ffd891"))
	for s in range(int(bends[0].y)+16,int(bends[4].x),29):
		var lane := -(half_width+5.3)
		var foot := verge_floor(s,lane)
		if not clear_of_road(foot,half_width+2.7) or in_pits(foot,2.5): continue
		block(Vector3(0.34,0.55,0.34),foot+Vector3.UP*0.27,iron)
		block(Vector3(0.16,5.1,0.16),foot+Vector3.UP*2.55,iron)
		var head := block(Vector3(0.52,0.64,0.52),foot+Vector3.UP*5.28,Color("#f1e5c9"))
		head.material_override = glass
		block(Vector3(0.72,0.12,0.72),foot+Vector3.UP*5.65,iron)

func build_roof_pavilions(building: Node3D, height: float) -> void:
	for z: float in [-6.5,6.5]:
		var crown := block(Vector3(6.2,2.6,6.2),building.to_global(Vector3(0,height*0.5+1.2,z)),Color("#e6d1a9"))
		crown.basis = building.basis
		var dome := SphereMesh.new()
		dome.radius = 3.45
		dome.height = 4.8
		dome.radial_segments = 12
		dome.rings = 5
		dome.material = material(Color("#547b71"))
		var cap := MeshInstance3D.new()
		cap.mesh = dome
		cap.position = crown.position+Vector3.UP*1.55
		add_child(cap)

# The stone quay masks the water plane's rim. Floating pontoons run between the moorings.
func quay_piece(size: Vector3, local: Vector3, tint: Color) -> void:
	var piece := block(size,basin*local,tint)
	piece.basis = basin.basis

func build_quay() -> void:
	var stone := Color("#b9aa93")
	for side: float in [-1.0,1.0]:
		quay_piece(Vector3(2.8,2.65,77.8),Vector3(side*20,-0.65,0),stone)
		quay_piece(Vector3(40,2.65,2.8),Vector3(0,-0.65,side*37.5),stone)
		for z in range(-30,31,10):
			quay_piece(Vector3(0.38,0.72,0.38),Vector3(side*20,1.0,z),Color("#41494a"))
	quay_piece(Vector3(1.6,0.5,68),Vector3(1,0.15,-3),Color("#977a5b"))
	for z in [-21,-8,5,18]:
		quay_piece(Vector3(5.5,0.36,0.95),Vector3(-1.8,0.12,z),Color("#b49471"))

# The streets are lined with steel rails instead of tyre walls.
func build_barriers() -> void:
	pass

func build_rails() -> void:
	var steel := SurfaceTool.new()
	steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	steel.set_material(material(Color("#abb1b1")))
	var lane := half_width+RAIL_OFFSET
	var segments := centres.size()-1
	var fence_runs := []
	for side in [-1,1]:
		for i in range(0,segments,2):
			var s := i*STEP
			if side*pit_side>0 and pit_approach(s)>=-8 and pit_approach(s)<pit_length()+8: continue
			var end := mini(i+2,segments)*STEP
			var a := road(s,side*lane)
			var b := road(end,side*lane)
			# The hairpin and harbour switchbacks bring separate streets close together.
			if not clear_of_road((a+b)*0.5,lane-1.2): continue
			if side<0:
				add_quad(steel,b,a,b+Vector3.UP*0.95,a+Vector3.UP*0.95)
			else:
				add_quad(steel,a,b,a+Vector3.UP*0.95,b+Vector3.UP*0.95)
			fence_runs.append([a+Vector3.UP*0.95,b+Vector3.UP*0.95,-across(s)*side])
	# Where two legs run side by side, one rail midway between them serves both.
	var middle := {}
	for pair in side_by_side(segments,2.0*lane):
		if pair.x<pair.y: middle[pair.x] = (centres[pair.x]+centres[pair.y])*0.5
	for i: int in middle:
		if not middle.has(i+1): continue
		var a: Vector3 = middle[i]
		var b: Vector3 = middle[i+1]
		add_quad(steel,a,b,a+Vector3.UP*0.95,b+Vector3.UP*0.95)
		add_quad(steel,b,a,b+Vector3.UP*0.95,a+Vector3.UP*0.95)
	var rails := MeshInstance3D.new()
	steel.generate_normals()
	rails.mesh = steel.commit()
	add_child(rails)
	make_barrier(rails,true)
	build_catch_fence(fence_runs,FENCE_HEIGHT)

# Distant scenery in the sky (track.gd backdrop()).
func backdrop() -> Array:
	# The Mediterranean to the south and east; to the north and west the town climbs the steep
	# hillside to the mountains behind it.
	return [[95,255,"sea",0,0],[250,100,"mountains",11.0,0.85],[255,95,"city",4.0,0.9]]
