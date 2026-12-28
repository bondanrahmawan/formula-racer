extends RefCounted

# Dune scrub, marram and rough grass over open ground. The scrub grows in thickets: each piece is
# a low clump of several bushes about twelve metres across that reaches into its neighbours, so
# that a few thousand pieces cover a square kilometre. Near the camera a clump is drawn as faceted
# bushes, further off as simpler ones. Marram stands in patches of tufts on the sand and straw.
# Short rough grass covers the open ground near the road, on both sides of the barrier. All of it
# is planted after everything else is built, and only on ground that is free.

const Map := preload("res://src/tracks/zandvoort_map.gd")

# One spot for a clump or a patch of marram in each square this many metres across.
const SPACING := 9.0
const CELL := 160.0
const NEAR_REACH := 190.0
const FAR_REACH := 1000.0
const MARRAM_CELL := 80.0
const MARRAM_REACH := 140.0
# Marram is planted only this near the road: further off it would never be drawn.
const MARRAM_LANE := 130.0
# Rough grass: how far it is drawn, and how far from the centreline it is planted.
const GRASS_CELL := 60.0
const GRASS_REACH := 80.0
const GRASS_TUFTS := 48
# The roadside planting runs in rows this many metres apart, out to this lane.
const ROW := 5.0
const ROADSIDE := 42.0
# Metres the planting starts behind the barrier: grass, then scrub, which also keeps this far from
# the centreline.
const GRASS_BEHIND := 2.5
const SCRUB_BEHIND := 6.0
const ROAD_CLEAR := 19.0
# Ground taken by other scenery, in squares this many metres across.
const FREE_CELL := 3.0
# Sea buckthorn, privet, hawthorn and burnet rose, from silver green to dark green.
const SCRUB := [Color("#74825a"),Color("#62754a"),Color("#4f653c"),Color("#7d8559"),Color("#586c42")]

var track
var rng := RandomNumberGenerator.new()
var near_clump: ArrayMesh
var far_clump: ArrayMesh
var marram: ArrayMesh
var grass: ArrayMesh
var marram_paint: Material
var grass_paint: Material
var origin := Vector2.ZERO
var columns := 0
var rows := 0
var taken := PackedByteArray()
var clump_count := 0
var marram_count := 0
var grass_count := 0

func _init(owner, seed_value: int) -> void:
	track = owner
	rng.seed = seed_value
	near_clump = clump(8,[Vector2(0.52,0.0),Vector2(0.50,0.42),Vector2(0.33,0.82),Vector2(0.02,1.0)],6)
	far_clump = clump(5,[Vector2(0.56,0.0),Vector2(0.46,0.55),Vector2(0.02,1.0)],5)
	marram = marram_patch()
	grass = grass_patch()
	marram_paint = blade_paint("marram",MARRAM_REACH)
	grass_paint = blade_paint("rough_grass",GRASS_REACH)

# Kept with the ground's materials, so that rain, night and the baked shade reach the blades too.
func blade_paint(key: String, reach: float) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://src/tracks/dune_grass.gdshader")
	finish.set_shader_parameter("reach",reach)
	finish.set_shader_parameter("wet",track.wet)
	track.ground_materials[key] = finish
	return finish

# Several bushes in one mesh, a unit across and a unit tall.
func clump(count: int, profile: Array, sides: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(count):
		# One in the middle, the others round it.
		var out := 0.0 if k==0 else (0.31 if k%2==1 else 0.38)
		var turn := TAU*k/maxf(count-1,1)+0.4*sin(k*2.3)
		var foot := Vector3(cos(turn)*out,0,sin(turn)*out)
		var wide := 0.44 if k==0 else 0.37+0.07*sin(k*1.9)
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

# Short grass in a patch about five metres across: small tufts of three thin blades.
func grass_patch() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tuft in range(GRASS_TUFTS):
		var turn := tuft*2.39996
		var foot := Vector3(cos(turn),0,sin(turn))*(2.8*sqrt((tuft+0.5)/GRASS_TUFTS))
		for blade in range(3):
			var angle := TAU*blade/3.0+tuft*1.7
			var out := Vector3(cos(angle),0,sin(angle))
			var aside := Vector3(-out.z,0,out.x)*0.035
			var root := foot+out*0.04
			var tip := root+out*0.13+Vector3.UP*(0.24+0.10*sin(tuft*2.9+blade*2.1))
			for vertex: Vector3 in [root-aside,root+aside,tip]:
				surface.set_color(Color.WHITE if vertex==tip else Color(0.84,0.85,0.82))
				surface.set_normal(Vector3.UP)
				surface.add_vertex(vertex)
	return surface.commit()

# How much of the ground under a clump this wide is scrub, from 0 to 1.
func scrub_share(chance: Callable, at: Vector2, size: float) -> float:
	var share := 0.0
	for off: Vector2 in [Vector2(size,0),Vector2(-size,0),Vector2(0,size),Vector2(0,-size)]:
		share += chance.call(at+off*0.4).x
	return share*0.25

# Plants the ground. chance says how likely scrub, marram and rough grass are at a plan point, as
# Vector3(scrub, marram, grass), and open whether anything may grow there.
func plant(chance: Callable, open: Callable) -> void:
	mark_taken()
	plant_verge()
	plant_roadside(chance,open)
	for z in range(floori(track.ground_size.z/SPACING)):
		for x in range(floori(track.ground_size.x/SPACING)):
			var at := origin+(Vector2(x,z)+Vector2(rng.randf_range(0.2,0.8),rng.randf_range(0.2,0.8)))*SPACING
			var odds: Vector3 = chance.call(at)
			if odds==Vector3.ZERO: continue
			var scrub := rng.randf()<odds.x
			if not scrub and rng.randf()>odds.y: continue
			var here := Vector3(at.x,0,at.y)
			# Clumps shrink towards a thicket's edge, so that sand paths stay open.
			var size := lerpf(6.0,14.0,scrub_share(chance,at,14.0))*rng.randf_range(0.9,1.1) if scrub else 5.0
			# The embankment beside the road is planted by plant_roadside().
			if not track.clear_of_road(here,track.embankment_most+size*0.3): continue
			if not scrub and track.clear_of_road(here,MARRAM_LANE): continue
			if not is_free(at,size*0.36) or not open.call(here): continue
			here = track.forest_floor(here)
			var east: float = (track.forest_floor(here+Vector3(4,0,0)).y-track.forest_floor(here-Vector3(4,0,0)).y)/8.0
			var south: float = (track.forest_floor(here+Vector3(0,0,4)).y-track.forest_floor(here-Vector3(0,0,4)).y)/8.0
			if scrub: add_clump(here,Vector2(east,south),size,rng.randf_range(1.4,2.8))
			else: add_marram(here,Vector2(east,south))

# Rough grass between the road and the barrier, clear of the kerbs, the run-off and the pit lane.
func plant_verge() -> void:
	var s := 0.0
	while s<track.length_m:
		for side: float in [-1.0,1.0]:
			if not track.barrier_allowed(s,side): continue
			var cell = track.boundaries.at(s,side)
			var last: float = track.wall_at(s,side)-1.6
			var lane: float = track.edge_at(s,side)+track.kerb_width(s,side)+2.6
			while lane<=last:
				var out := lane+rng.randf_range(-0.3,0.3)
				if cell.surface(out-1.8,0.0)==0 and cell.surface(out+1.8,0.0)==0:
					var here: Vector3 = track.verge_floor(s,side*out)
					if not track.in_pits(here,4.0): add_grass(here,slope_at(s,side,out),0.62)
				lane += 3.4
		s += 3.8

# The embankment behind the barrier, where the ground is a surface of its own: smaller clumps,
# rough grass and marram along both sides of the lap.
func plant_roadside(chance: Callable, open: Callable) -> void:
	var s := 0.0
	while s<track.length_m:
		for side: float in [-1.0,1.0]:
			if not track.barrier_allowed(s,side): continue
			var wall: float = track.wall_at(s,side)
			var lane := wall+GRASS_BEHIND+1.0
			while lane<ROADSIDE:
				var out := lane+rng.randf_range(-1.0,1.0)
				lane += ROW
				var here: Vector3 = track.verge_floor(s+rng.randf_range(-1.5,1.5),side*out)
				var at := Vector2(here.x,here.z)
				var odds: Vector3 = chance.call(at)
				if odds==Vector3.ZERO: continue
				var scrub := out>wall+SCRUB_BEHIND and rng.randf()<odds.x
				var tufts := not scrub and rng.randf()<odds.y
				if not scrub and not tufts and rng.randf()>odds.z: continue
				var size := rng.randf_range(6.0,8.0) if scrub else 5.0
				if not track.clear_of_road(here,ROAD_CLEAR if scrub else wall+1.5): continue
				if track.in_pits(here,8.0) or not is_free(at,size*0.36) or not open.call(here): continue
				var grade := slope_at(s,side,out)
				if scrub: add_clump(here,grade,size,rng.randf_range(1.0,2.0))
				elif tufts: add_marram(here,grade)
				else: add_grass(here,grade,rng.randf_range(0.9,1.3))
		s += ROW

# The slope of the ground beside the road, along and away from it, turned to the plan's axes.
func slope_at(s: float, side: float, out: float) -> Vector2:
	var outward: Vector3 = track.across(s)*side
	var along := outward.cross(Vector3.UP)
	var climb: float = (track.verge_floor(s,side*(out+1.5)).y-track.verge_floor(s,side*(out-1.5)).y)/3.0
	var ahead: float = (track.verge_floor(s+2.0,side*out).y-track.verge_floor(s-2.0,side*out).y)/4.0
	if track.direction(s).dot(along)<0.0: ahead = -ahead
	return Vector2(outward.x,outward.z)*climb+Vector2(along.x,along.z)*ahead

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
	track.scenery.add(marram,on_slope(at,grade,size,size),marram_paint,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		Color("#747a4a").lerp(Color("#979060"),rng.randf()),0.0,MARRAM_REACH+MARRAM_CELL*0.5,false,MARRAM_CELL)
	marram_count += 1

# Rough grass in the colour of the ground it stands on: straw on dry ground, olive elsewhere.
func add_grass(at: Vector3, grade: Vector2, tall: float) -> void:
	var straw: bool = track.plants_at(Vector2(at.x,at.z)) in [Map.Plants.BARE,Map.Plants.STRAW]
	var dark := Color("#77724c") if straw else Color("#575a38")
	var pale := Color("#8b8458") if straw else Color("#6c6844")
	track.scenery.add(grass,on_slope(at,grade,1.0,tall),grass_paint,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		dark.lerp(pale,rng.randf()),0.0,GRASS_REACH+GRASS_CELL*0.5,false,GRASS_CELL)
	grass_count += 1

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
