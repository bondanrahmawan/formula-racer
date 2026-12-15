extends RefCounted

# Monaco's grandstands and standing areas, from the 2026 and 2027 seating guides (f1monaco.com,
# oversteer48.com, thef1spectator.com) set against the OpenStreetMap shoreline and buildings. The
# guides give each stand's corner and side; its ends are estimates, good to about 20 m.
const RED := Color("#b5322c")
const WHITE := Color("#e9e4da")
const BLUE := Color("#2f4f7a")
const SECTION := 15.0
const ROW := 1.45
# [name, from, to, lane of the front row (negative on the driver's left), rows, covered, colour,
# on a pontoon in the harbour], in metres from the start line.
const SITES := [
	["A1",254,284,12.6,8,false,RED,false],
	["B",932,984,-12.6,10,false,RED,false],
	# One guide leaves C out and none says which side it is on: the outside of Portier, where the
	# corner and the one before it are both in view.
	["C",1496,1514,-12.6,5,false,WHITE,false],
	["K",2484,2572,12.6,9,false,RED,false],
	["E",2590,2614,12.6,8,false,WHITE,false],
	["N",2648,2668,-23.0,6,false,WHITE,true],
	["O",2674,2714,-23.0,8,false,RED,true],
	["P",2721,2745,-23.0,6,false,WHITE,true],
	["L",2757,2785,12.6,8,false,RED,false],
	["T",2814,2932,-12.6,10,true,RED,false],
	["V",3030,3060,-12.6,8,false,RED,false],
	["X1",3146,3157,-11.8,5,false,WHITE,false],
	["X2",3160,3186,-11.8,5,false,RED,false]
]
# Zone Z, standing on low platforms inside the approach to Tabac: from, to, near and far lanes.
const ZONE_Z := [2364.0,2408.0,-10.9,-16.4]
# Secteur Rocher, the hillside of the Rock above La Rascasse and Anthony Noghes: from and to on
# the driver's left.
const ROCHER := [2993.0,3125.0]

# The ground a stand takes, as an outline round its front and back.
static func outline_of(track, site: Array, margin := 1.5) -> PackedVector2Array:
	var side := signf(site[3])
	var near: float = absf(site[3])-1.5-margin
	var far: float = absf(site[3])+site[4]*ROW+margin
	var outline := PackedVector2Array()
	var steps := maxi(1,ceili((site[2]-site[1]+margin*2.0)/4.0))
	for k in range(steps+1):
		var s: float = track.LINE+lerpf(site[1]-margin,site[2]+margin,float(k)/steps)
		outline.append(track.flat(track.road(s,side*near)))
		outline.insert(0,track.flat(track.road(s,side*far)))
	return outline

static func outlines(track) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for site: Array in SITES: found.append(outline_of(track,site))
	return found

static func on_pontoon(track, at: Vector2, margin: float) -> bool:
	for site: Array in SITES:
		if site[7] and Geometry2D.is_point_in_polygon(at,outline_of(track,site,margin)): return true
	return false

static func build(track) -> void:
	for site: Array in SITES:
		var count := maxi(1,roundi((site[2]-site[1])/SECTION))
		var length: float = float(site[2]-site[1])/count
		for k in range(count):
			var s: float = track.LINE+site[1]+(k+0.5)*length
			track.grandstand(s,site[3],length-0.4,site[4],site[6],site[5],not site[7])
			if site[7]: pontoon(track,s,site[3],length,site[4])
		track.crowd_spots.append(track.road(track.LINE+(site[1]+site[2])*0.5,site[3])+Vector3.UP*4.0)

# The floating deck under a stand in the harbour.
static func pontoon(track, s: float, lane: float, length: float, rows: int) -> void:
	var outward: Vector3 = track.across(s)*signf(lane)
	var depth := rows*ROW+3.0
	var middle: Vector3 = track.road(s,lane)+outward*(depth*0.5-2.2)
	track.scenery.add_box(Vector3(depth,1.5,length+0.1),Transform3D(Basis(outward,Vector3.UP,outward.cross(Vector3.UP)),
		Vector3(middle.x,track.road(s).y-1.2,middle.z)),track.material(Color.WHITE),GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Color("#8e897c"))

# The crowd standing in Zone Z, three low steps deep. dressing gives the figures.
static func build_zone_z(track, dressing, rng: RandomNumberGenerator) -> void:
	var from: float = track.LINE+ZONE_Z[0]
	var to: float = track.LINE+ZONE_Z[1]
	var paint: StandardMaterial3D = track.material(Color.WHITE)
	const STEPS := 3
	var depth: float = absf(ZONE_Z[3]-ZONE_Z[2])/STEPS
	var s := from
	while s<to:
		for step in range(STEPS):
			var place: Transform3D = dressing.frame(s+2.0,ZONE_Z[2]-(step+0.5)*depth)
			var rise := 0.35+step*0.45
			track.scenery.add_box(Vector3(depth,rise+0.5,4.02),place*Transform3D(Basis.IDENTITY,Vector3(0,rise*0.5-0.25,0)),paint,
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Color("#a7a196"))
			for k in range(8):
				if rng.randf()<0.2: continue
				var at := Vector3(rng.randf_range(-0.6,0.6),rise,-1.8+k*0.5)
				add_person(track,dressing,place*Transform3D(Basis.IDENTITY,at),rng)
		s += 4.0
	track.crowd_spots.append(track.road((from+to)*0.5,ZONE_Z[2])+Vector3.UP*2.0)

# One spectator standing at a place, facing back along its +X axis, toward the road.
static func add_person(track, dressing, place: Transform3D, rng: RandomNumberGenerator, extra := true) -> void:
	var look := Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.4,0.4)).scaled(Vector3(1,rng.randf_range(0.9,1.08),1))
	track.scenery.add(dressing.person,Transform3D(place.basis*look,place.origin),dressing.people,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,dressing.SHIRTS[rng.randi_range(0,dressing.SHIRTS.size()-1)],0.0,-1.0,extra)
