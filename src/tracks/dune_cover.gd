extends RefCounted

# Dune scrub and marram grass over open ground. The scrub grows in thickets: each piece is a
# clump of several bushes about ten metres across, so that a few thousand pieces cover a square
# kilometre. Near the camera a clump is drawn as faceted bushes, further off as simpler ones.
# Marram stands in patches of tufts on the open ground between the thickets and behind the
# barrier. It is planted after everything else is built, and only on ground that is free.

# One spot for a clump or a patch of marram in each square this many metres across.
const SPACING := 9.0
const CELL := 160.0
const NEAR_REACH := 190.0
const FAR_REACH := 1000.0
const MARRAM_CELL := 80.0
const MARRAM_REACH := 150.0
# Marram is planted only this near the road: further off it would never be drawn.
const MARRAM_LANE := 130.0
# No thicket stands nearer than this to the centreline.
const ROAD_CLEAR := 27.0
# Ground taken by other scenery, in squares this many metres across.
const FREE_CELL := 3.0
# Sea buckthorn, privet, hawthorn and burnet rose, from silver green to dark green.
const SCRUB := [Color("#7d8a5a"),Color("#66794a"),Color("#536a3e"),Color("#8a8f62"),Color("#5d7145")]

var track
var rng := RandomNumberGenerator.new()
var near_clump: ArrayMesh
var far_clump: ArrayMesh
var marram: ArrayMesh
var paint: Material
var origin := Vector2.ZERO
var columns := 0
var rows := 0
var taken := PackedByteArray()
var thickets := FastNoiseLite.new()
var clump_count := 0
var marram_count := 0

func _init(owner, seed_value: int) -> void:
	track = owner
	rng.seed = seed_value
	thickets.seed = seed_value
	thickets.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	thickets.frequency = 0.016
	thickets.fractal_octaves = 2
	near_clump = clump(8,[Vector2(0.40,0.0),Vector2(0.50,0.42),Vector2(0.33,0.82),Vector2(0.02,1.0)],6)
	far_clump = clump(5,[Vector2(0.50,0.0),Vector2(0.46,0.55),Vector2(0.02,1.0)],5)
	marram = marram_patch()
	paint = track.material(Color.WHITE)

# Several bushes in one mesh, a unit across and a unit tall.
func clump(count: int, profile: Array, sides: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(count):
		# One in the middle, the others round it.
		var out := 0.0 if k==0 else (0.30 if k%2==1 else 0.36)
		var turn := TAU*k/maxf(count-1,1)+0.4*sin(k*2.3)
		var foot := Vector3(cos(turn)*out,0,sin(turn)*out)
		var wide := 0.40 if k==0 else 0.30+0.07*sin(k*1.9)
		var tall := 1.0 if k==0 else 0.68+0.22*sin(k*2.7)
		var shade := 0.92+0.10*sin(k*3.1)
		for band in range(profile.size()-1):
			for side in range(sides):
				var points := PackedVector3Array()
				for ring: int in [band,band+1]:
					var section: Vector2 = profile[ring]
					for j in range(2):
						var angle := TAU*((side+j)%sides)/sides+k
						var radius := section.x*wide*(1.0+0.12*sin(3.0*angle+ring+k))
						points.append(foot+Vector3(cos(angle)*radius,section.y*tall,sin(angle)*radius))
				var normal := (points[2]-points[0]).cross(points[1]-points[0]).normalized()
				var tint := shade*(0.80 if band==0 else 0.95+0.07*band)
				for j: int in [0,1,2,1,3,2]:
					surface.set_color(Color(tint,tint,tint))
					surface.set_normal(normal)
					surface.add_vertex(points[j])
	surface.index()
	return surface.commit()

# Tufts of long grass in a patch about five metres across.
func marram_patch() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tuft in range(11):
		var turn := tuft*2.4
		var foot := Vector3(cos(turn),0,sin(turn))*(0.75*sqrt(tuft))
		for blade in range(7):
			var angle := TAU*blade/7.0+tuft
			var out := Vector3(cos(angle),0,sin(angle))
			var aside := Vector3(-out.z,0,out.x)*0.07
			var root := foot+out*0.14
			var tip := root+out*0.34+Vector3.UP*(0.70+0.28*sin(tuft*1.7+blade*2.1))
			for vertex: Vector3 in [root-aside,root+aside,tip]:
				surface.set_color(Color.WHITE if vertex==tip else Color(0.78,0.78,0.72))
				surface.set_normal(Vector3.UP)
				surface.add_vertex(vertex)
	return surface.commit()

# Plants the ground. thicket says how likely scrub and marram are at a plan point, as
# Vector2(scrub, marram), and open whether anything may grow there.
func plant(chance: Callable, open: Callable) -> void:
	mark_taken()
	plant_roadside(chance,open)
	for z in range(floori(track.ground_size.z/SPACING)):
		for x in range(floori(track.ground_size.x/SPACING)):
			var at := origin+(Vector2(x,z)+Vector2(rng.randf_range(0.2,0.8),rng.randf_range(0.2,0.8)))*SPACING
			var odds: Vector2 = chance.call(at)
			if odds==Vector2.ZERO: continue
			# Thickets fill the ground where the noise is high and leave the dune open where it is low.
			var level := thickets.get_noise_2d(at.x,at.y)
			var roll := rng.randf()
			var scrub := roll<odds.x*smoothstep(-0.62,-0.12,level)
			if not scrub and rng.randf()>odds.y: continue
			var here := Vector3(at.x,0,at.y)
			var size := rng.randf_range(9.5,13.5) if scrub else 5.0
			# The embankment beside the road is planted by plant_roadside().
			if not track.clear_of_road(here,track.embankment_most+size*0.5): continue
			if not scrub and track.clear_of_road(here,MARRAM_LANE): continue
			if not is_free(at,size*0.42) or not open.call(here): continue
			here = track.forest_floor(here)
			var east: float = (track.forest_floor(here+Vector3(4,0,0)).y-track.forest_floor(here-Vector3(4,0,0)).y)/8.0
			var south: float = (track.forest_floor(here+Vector3(0,0,4)).y-track.forest_floor(here-Vector3(0,0,4)).y)/8.0
			if scrub: add_clump(here,Vector2(east,south),size,rng.randf_range(1.5,3.1))
			else: add_marram(here,Vector2(east,south))

# The embankment behind the barrier, where the ground is a surface of its own: smaller clumps and
# marram along both sides of the lap.
func plant_roadside(chance: Callable, open: Callable) -> void:
	var s := 0.0
	while s<track.length_m:
		for side: float in [-1.0,1.0]:
			if not track.barrier_allowed(s,side): continue
			for lane: float in [22.5,27.5,33.0,39.0]:
				var out := lane+rng.randf_range(-1.8,1.8)
				var here: Vector3 = track.verge_floor(s+rng.randf_range(-2.5,2.5),side*out)
				var at := Vector2(here.x,here.z)
				var odds: Vector2 = chance.call(at)
				if odds==Vector2.ZERO: continue
				var level := thickets.get_noise_2d(at.x,at.y)
				var scrub := out>ROAD_CLEAR+2.5 and rng.randf()<odds.x*smoothstep(-0.55,0.0,level)
				if not scrub and rng.randf()>odds.y: continue
				var size := rng.randf_range(5.0,7.0) if scrub else 5.0
				if not track.clear_of_road(here,(ROAD_CLEAR if scrub else 20.5)): continue
				if track.in_pits(here,8.0) or not is_free(at,size*0.42) or not open.call(here): continue
				# The surface's slope along and away from the road, turned to the plan's axes.
				var outward: Vector3 = track.across(s)*side
				var along := outward.cross(Vector3.UP)
				var climb: float = (track.verge_floor(s,side*(out+1.5)).y-track.verge_floor(s,side*(out-1.5)).y)/3.0
				var ahead: float = (track.verge_floor(s+2.0,side*out).y-track.verge_floor(s-2.0,side*out).y)/4.0
				if track.direction(s).dot(along)<0.0: ahead = -ahead
				var grade := Vector2(outward.x,outward.z)*climb+Vector2(along.x,along.z)*ahead
				if scrub: add_clump(here,grade,size,rng.randf_range(1.0,2.0))
				else: add_marram(here,grade)
		s += 6.0

# A pose whose foot lies on ground of this slope (rise per metre east and south) while the plant
# stands upright.
func on_slope(at: Vector3, grade: Vector2, wide: float, tall: float) -> Transform3D:
	var turned := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(wide,tall,wide))
	turned.x.y = grade.x*turned.x.x+grade.y*turned.x.z
	turned.z.y = grade.x*turned.z.x+grade.y*turned.z.z
	return Transform3D(turned,at)

func add_clump(at: Vector3, grade: Vector2, wide: float, tall: float) -> void:
	var pose := on_slope(at+Vector3.DOWN*0.2,grade,wide,tall)
	var tint: Color = SCRUB[rng.randi_range(0,SCRUB.size()-1)]
	tint = tint.lerp(SCRUB[rng.randi_range(0,SCRUB.size()-1)],0.5)
	var off := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add(near_clump,pose,track.tree_material,off,tint,0.0,NEAR_REACH,false,CELL)
	track.scenery.add(far_clump,pose,track.tree_material,off,tint,NEAR_REACH,FAR_REACH,false,CELL)
	clump_count += 1

func add_marram(at: Vector3, grade: Vector2) -> void:
	var size := rng.randf_range(0.8,1.35)
	track.scenery.add(marram,on_slope(at,grade,size,size),paint,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		Color("#929a5c").lerp(Color("#c4b67c"),rng.randf()),0.0,MARRAM_REACH,true,MARRAM_CELL)
	marram_count += 1

# The footprints of everything built so far. Every box counts, down to the thin slabs of the
# service roads.
func mark_taken() -> void:
	origin = Vector2(track.ground_centre.x-track.ground_size.x*0.5,track.ground_centre.z-track.ground_size.z*0.5)
	columns = ceili(track.ground_size.x/FREE_CELL)
	rows = ceili(track.ground_size.z/FREE_CELL)
	taken.resize(columns*rows)
	taken.fill(0)
	track.scenery.sync_footprints()
	for rect: Rect2 in track.scenery.box_footprints: mark(rect)
	for rect: Rect2 in track.taken_ground: mark(rect)
	var into: Transform3D = track.global_transform.affine_inverse()
	for node in track.find_children("*","VisualInstance3D",true,false):
		if track.is_surface_mesh(node): continue
		var box: AABB = into*node.global_transform*node.get_aabb()
		mark(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))

func mark(rect: Rect2) -> void:
	if rect.size.x>120.0 or rect.size.y>120.0: return
	var low := ((rect.position-origin)/FREE_CELL).floor()
	var high := ((rect.end-origin)/FREE_CELL).floor()
	for z in range(maxi(int(low.y),0),mini(int(high.y)+1,rows)):
		for x in range(maxi(int(low.x),0),mini(int(high.x)+1,columns)):
			taken[z*columns+x] = 1

func is_free(at: Vector2, reach: float) -> bool:
	var low := ((at-origin-Vector2(reach,reach))/FREE_CELL).floor()
	var high := ((at-origin+Vector2(reach,reach))/FREE_CELL).floor()
	for z in range(maxi(int(low.y),0),mini(int(high.y)+1,rows)):
		for x in range(maxi(int(low.x),0),mini(int(high.x)+1,columns)):
			if taken[z*columns+x]!=0: return false
	return true
