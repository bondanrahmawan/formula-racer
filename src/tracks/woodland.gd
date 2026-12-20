extends RefCounted

# Woodland around a circuit. Trees grow in clumps where a smooth noise is high: thick in the
# middle of a clump, thinning toward its edge, which bushes fringe, with a few lone trees in the
# open between. Near the camera each tree is a faceted model; beyond NEAR_REACH it is a
# few-sided stand-in, all species in one draw for each patch of ground.

# One spot where a tree may grow in each square this many metres across.
const SPACING := 6.5
# No trunk stands nearer than this to the centreline.
const ROAD_CLEAR := 25.0
# Trees are drawn as models out to this distance from the middle of their patch of ground, and
# as stand-ins beyond.
const NEAR_REACH := 300.0
const CELL := 150.0
# Bushes are drawn only this near.
const BUSH_REACH := 200.0
# The road's whereabouts, in squares this many metres across: the nearest centreline point out
# to FIELD_REACH metres, and every point within NEAR_ROAD metres.
const FIELD := 20.0
const FIELD_REACH := 140.0
const NEAR_ROAD := 60.0
# Share of the trees kept with Low graphics.
const BASE_SHARE := 0.4
# Share of the ground a circuit's tree count stands for: count/FULL_COUNT, within these limits.
const FULL_COUNT := 2000.0
const LEAST_COVER := 0.03
const MOST_COVER := 0.45

# Each species: tallest and shortest height in metres, crown width as a share of height, and
# the near model's colours.
const SPECIES := {
	"stone_pine": {"low":6.0,"high":11.0,"width":0.74,"foliage":Color("#526635")},
	"conifer": {"low":6.0,"high":14.0,"width":0.42,"foliage":Color("#3e6654")},
	"broadleaf": {"low":5.0,"high":11.0,"width":0.48,"foliage":Color("#587747")},
	"poplar": {"low":12.0,"high":20.0,"width":0.24,"foliage":Color("#5f7c40")},
	"palm": {"low":7.0,"high":13.0,"width":0.5,"foliage":Color("#5f8545")},
	"bush": {"low":1.2,"high":2.6,"width":1.4,"foliage":Color("#4f6a40")},
}
const TRUNK := Color("#695548")
const PALM_TRUNK := Color("#8b7458")

var track
var rng: RandomNumberGenerator
var material: Material
var models := {}
var stand_in: ArrayMesh
var origin := Vector2.ZERO
var columns := 0
var rows := 0
var occupied := PackedByteArray()
var field_origin := Vector2.ZERO
var field_columns := 0
var field_rows := 0
var nearest := PackedInt32Array()
var nearest_distance := PackedFloat32Array()
var near_points := {}

func _init(owner, random: RandomNumberGenerator, look: Material) -> void:
	track = owner
	rng = random
	material = look
	for name: String in SPECIES: models[name] = model(name)
	stand_in = stand_in_mesh()

# Plants the woodland into the scenery batch: count is the circuit's old scatter of trees, which
# sets how much of the ground is wooded; mix weighs the species.
func plant(count: int, mix: Dictionary) -> void:
	track.scenery.far_woodland_mesh = stand_in
	var cover := clampf(count/FULL_COUNT,LEAST_COVER,MOST_COVER)
	origin = Vector2(track.ground_centre.x-track.ground_size.x*0.5,track.ground_centre.z-track.ground_size.z*0.5)
	columns = floori(track.ground_size.x/SPACING)
	rows = floori(track.ground_size.z/SPACING)
	mark_occupied()
	map_road()
	for row: Array in track.planted_rows:
		plant_row(row)
	var clumps := FastNoiseLite.new()
	clumps.seed = rng.randi()
	clumps.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	clumps.frequency = 0.006
	clumps.fractal_octaves = 3
	var shade := FastNoiseLite.new()
	shade.seed = rng.randi()
	shade.frequency = 0.01
	# A circuit with surveyed woods says how likely a tree and a bush are at each point
	# (mapped_tree_chance(), as Vector2(tree, bush)); the others grow in noise clumps, whose
	# threshold leaves the wooded share of the ground above it.
	var mapped: bool = track.mapped_tree_chance(origin)!=track.NO_TREE_MAP
	var levels := PackedFloat32Array()
	var edge := 0.0
	if not mapped:
		levels.resize(columns*rows)
		for z in range(rows):
			for x in range(columns):
				var at := origin+(Vector2(x,z)+Vector2(0.5,0.5))*SPACING
				levels[z*columns+x] = clumps.get_noise_2d(at.x,at.y)
		var sorted := levels.duplicate()
		sorted.sort()
		edge = sorted[clampi(floori((1.0-cover)*sorted.size()),0,sorted.size()-1)]
	var weights := 0.0
	for name: String in mix: weights += mix[name]
	var thick := thick_chances() if not mapped else PackedFloat32Array()
	for z in range(rows):
		for x in range(columns):
			var kind := ""
			# The random roll is made only on thick ground, so circuits without any plant as before.
			if not thick.is_empty() and thick[z*columns+x]>0.0 and levels[z*columns+x]<=edge:
				var roll := rng.randf()
				if roll<thick[z*columns+x]: kind = pick(mix,weights)
				elif roll<thick[z*columns+x]*1.2: kind = "bush"
			elif mapped:
				var chance: Vector2 = track.mapped_tree_chance(origin+(Vector2(x,z)+Vector2(0.5,0.5))*SPACING)
				var roll := rng.randf()
				if roll<chance.x: kind = pick(mix,weights)
				elif roll<chance.x+chance.y: kind = "bush"
			else:
				var level := levels[z*columns+x]
				if level>edge:
					if rng.randf()<0.55+0.4*smoothstep(edge,edge+0.15,level): kind = pick(mix,weights)
				elif level>edge-0.05:
					if rng.randf()<0.3: kind = "bush"
				elif rng.randf()<0.012:
					kind = pick(mix,weights)
			if kind=="" or occupied[z*columns+x]: continue
			var at := origin+(Vector2(x,z)+Vector2(rng.randf_range(0.15,0.85),rng.randf_range(0.15,0.85)))*SPACING
			if not road_allows(at) or (not track.camp_outlines.is_empty() and track.in_camps(at)): continue
			var floor: Vector3 = track.forest_floor(Vector3(at.x,0,at.y))
			if not track.tree_allowed(floor): continue
			var species: Dictionary = SPECIES[kind]
			var height := rng.randf_range(species.low,species.high)
			var width: float = height*species.width*rng.randf_range(0.85,1.15)
			var pose := Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(width,height,width)),floor+Vector3.DOWN*0.25)
			var light := rng.randf_range(0.80,1.0)*(0.9+0.16*shade.get_noise_2d(at.x,at.y))
			var tint := Color(light,light,light*0.94)
			var irregular := sin(at.x*1.87+at.y*0.77)
			pose.basis.z *= 1.0+0.21*irregular
			pose.basis.y.x += width*0.09*irregular
			if track.venue!=null:
				tint *= Color.WHITE.lerp(Color("#ffdc99"),track.venue.dryness*(0.30+0.22*irregular))
			var extra := rng.randf()>BASE_SHARE
			var shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if kind=="bush":
				track.scenery.add(models[kind],pose,material,shadows,tint,0.0,BUSH_REACH,extra,CELL)
				continue
			if track.pavement_profile!=null: track.pavement_profile.canopy(at,height)
			track.scenery.add(models[kind],pose,material,shadows,tint,0.0,NEAR_REACH,extra,CELL)
			var field := Vector2i(((at-field_origin)/FIELD).floor())
			var distance := nearest_distance[field.y*field_columns+field.x]
			if track.venue!=null and distance<76 and absf(irregular)<track.venue.density*0.36:
				# Keep the understorey in the parent tree's cleared planting cell.
				var foot := floor+Vector3(1.35*cos(at.y),0,1.35*sin(at.x))
				foot = track.forest_floor(foot)
				if track.tree_allowed(foot) and track.on_dry_ground(foot) and absf(foot.y-floor.y)<1.25:
					var small := Transform3D(Basis.from_scale(Vector3(2.6+irregular,1.0+0.55*irregular,2.2)),foot-Vector3.UP*0.1)
					track.scenery.add(models["bush"],small,material,shadows,tint.darkened(0.14),0.0,BUSH_REACH,true,CELL)
					track.venue.understory += 1
			var far: Color = species.foliage*tint
			track.scenery.add(stand_in,pose,material,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,far,NEAR_REACH,0.0,extra,CELL)

# The chance of a tree at each woodland spot from the circuit's thick_woods, or an empty array
# when it has none.
func thick_chances() -> PackedFloat32Array:
	var chances := PackedFloat32Array()
	if track.thick_woods.is_empty(): return chances
	chances.resize(columns*rows)
	for wood: Array in track.thick_woods:
		var area: Rect2 = wood[0]
		var low := Vector2i(((area.position-origin)/SPACING).floor()).max(Vector2i.ZERO)
		var high := Vector2i(((area.end-origin)/SPACING).ceil()).min(Vector2i(columns,rows))
		for z in range(low.y,high.y):
			for x in range(low.x,high.x):
				var at := origin+(Vector2(x,z)+Vector2(0.5,0.5))*SPACING
				var inside := minf(minf(at.x-area.position.x,area.end.x-at.x),minf(at.y-area.position.y,area.end.y-at.y))
				if inside<=0.0: continue
				var chance: float = wood[1]*clampf(inside/track.THICK_EDGE,0.25,1.0)
				chances[z*columns+x] = maxf(chances[z*columns+x],chance)
	return chances

func plant_row(row: Array) -> void:
	var species: String = row[0]
	var hedge := species=="bush"
	for i in range(row[3]):
		var s: float = row[1]+i*row[4]
		var lane: float = row[2]
		var base: Vector3 = track.verge_floor(s,lane)
		var at := Vector2(base.x,base.z)
		var cell := Vector2i(((at-origin)/SPACING).floor())
		if cell.x<0 or cell.x>=columns or cell.y<0 or cell.y>=rows: continue
		var index := cell.y*columns+cell.x
		if occupied[index]==1 or not track.clear_of_road(base,22.0) or track.in_pits(base,6.0): continue
		occupied[index] = 2
		var h: float = row[5]*(1.0+0.08*sin(i*4.7))
		var w := h*float(SPECIES[species].width)
		if hedge: w = h*1.65
		if species=="poplar": w = h*0.16
		var pose := Transform3D(Basis.from_scale(Vector3(w,h,w)),base-Vector3.UP*0.22)
		var tint := Color("#96ad87") if not hedge else Color("#c8ca97")
		if not hedge and track.pavement_profile!=null: track.pavement_profile.canopy(at,h)
		track.scenery.add(models[species],pose,material,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
			tint,0.0,BUSH_REACH if hedge else 0.0,hedge,CELL)

func pick(mix: Dictionary, weights: float) -> String:
	var roll := rng.randf()*weights
	for name: String in mix:
		roll -= mix[name]
		if roll<=0.0: return name
	return mix.keys()[0]

# Marks the tree spots under buildings, stands and every other piece of scenery, with a little
# room around them. Long pieces, such as fences that follow the road, are left to the road's
# own clearance.
func mark_occupied() -> void:
	occupied.resize(columns*rows)
	occupied.fill(0)
	var into: Transform3D = track.global_transform.affine_inverse()
	track.scenery.sync_footprints()
	for r: Rect2 in track.scenery.box_footprints:
		if r.size.x>120.0 or r.size.y>120.0: continue
		var low := ((r.position-origin-Vector2(2,2))/SPACING).floor()
		var high := ((r.end-origin+Vector2(2,2))/SPACING).floor()
		for z in range(maxi(int(low.y),0),mini(int(high.y)+1,rows)):
			for x in range(maxi(int(low.x),0),mini(int(high.x)+1,columns)):
				occupied[z*columns+x] = 1
	for node in track.find_children("*","VisualInstance3D",true,false):
		if track.is_surface_mesh(node): continue
		var item: VisualInstance3D = node
		mark(into*item.global_transform*item.get_aabb())

func mark(box: AABB) -> void:
	if box.size.x>120.0 or box.size.z>120.0: return
	var low := ((Vector2(box.position.x,box.position.z)-origin-Vector2(2,2))/SPACING).floor()
	var high := ((Vector2(box.end.x,box.end.z)-origin+Vector2(2,2))/SPACING).floor()
	for z in range(maxi(int(low.y),0),mini(int(high.y)+1,rows)):
		for x in range(maxi(int(low.x),0),mini(int(high.x)+1,columns)):
			occupied[z*columns+x] = 1

# For each square of the field, the nearest centreline point within FIELD_REACH, and the
# points within NEAR_ROAD of the square, so a tree's clearance is checked against only those.
func map_road() -> void:
	field_origin = origin
	field_columns = ceili(track.ground_size.x/FIELD)
	field_rows = ceili(track.ground_size.z/FIELD)
	nearest.resize(field_columns*field_rows)
	nearest.fill(-1)
	nearest_distance.resize(field_columns*field_rows)
	nearest_distance.fill(INF)
	near_points.clear()
	var reach := ceili(FIELD_REACH/FIELD)
	var centres: PackedVector3Array = track.centres
	for i in range(0,centres.size()-1,4):
		var p := Vector2(centres[i].x,centres[i].z)
		var cell := ((p-field_origin)/FIELD).floor()
		for z in range(maxi(int(cell.y)-reach,0),mini(int(cell.y)+reach+1,field_rows)):
			for x in range(maxi(int(cell.x)-reach,0),mini(int(cell.x)+reach+1,field_columns)):
				var index := z*field_columns+x
				var distance := p.distance_to(field_origin+(Vector2(x,z)+Vector2(0.5,0.5))*FIELD)
				if distance<nearest_distance[index]:
					nearest_distance[index] = distance
					nearest[index] = i
				if distance<NEAR_ROAD+FIELD:
					if not near_points.has(index): near_points[index] = PackedInt32Array()
					near_points[index].append(i)

# Whether a tree may stand at this point: clear of the road, and outside the circuit's own
# treeless stretches near it.
func road_allows(at: Vector2) -> bool:
	var cell := ((at-field_origin)/FIELD).floor()
	if cell.x<0 or cell.y<0 or cell.x>=field_columns or cell.y>=field_rows: return false
	var index := int(cell.y)*field_columns+int(cell.x)
	var closest := nearest[index]
	if closest<0: return true
	var centres: PackedVector3Array = track.centres
	if near_points.has(index):
		var best := INF
		# Centreline points lie 8 m apart, so a point can be up to 4 m nearer the road between them.
		for i: int in near_points[index]:
			var distance := at.distance_to(Vector2(centres[i].x,centres[i].z))
			if distance<best:
				best = distance
				closest = i
		if best<ROAD_CLEAR+4.0: return false
	var heading: float = track.headings[closest]
	var offset := at-Vector2(centres[closest].x,centres[closest].z)
	var side := signf(offset.dot(Vector2(cos(heading),sin(heading))))
	# No tree on a wide embankment where the road stands high above the hillside.
	if near_points.has(index) and offset.length()<track.embankment_reach_at(closest*track.STEP,side)+2.0: return false
	return not track.tree_excluded(closest*track.STEP,side)

# A tree turned about its upright axis: rings of the profile (radius, height as shares of the
# crown width and of the height) joined by flat faces, the lowest trunk_bands bands in bark.
func lathe(surface: SurfaceTool, profile: Array, sides: int, trunk_bands: int, bark: Color, foliage: Color) -> void:
	for band in range(profile.size()-1):
		for side in range(sides):
			var points := PackedVector3Array()
			for ring: int in [band,band+1]:
				var section: Vector2 = profile[ring]
				for k in range(2):
					var angle := TAU*((side+k)%sides)/sides
					var crown := 1.0 if ring>trunk_bands else 0.0
					var radius := section.x*(1.0+crown*(0.14*sin(3.0*angle+ring)+0.08*cos(2.0*angle-ring)))
					points.append(Vector3(cos(angle)*radius,section.y+0.035*crown*sin(angle*2.0+ring),sin(angle)*radius))
			var normal := (points[2]-points[0]).cross(points[1]-points[0]).normalized()
			var shade := bark if band<trunk_bands else foliage.lightened(0.035*(band-trunk_bands))
			# The lowest leaves are in the shade of the rest.
			if band==trunk_bands: shade = shade.darkened(0.12)
			for j: int in [0,1,2,1,3,2]:
				surface.set_color(shade)
				var n := normal
				if band>=trunk_bands:
					var outward := Vector3(points[j].x,0.26,points[j].z).normalized()
					n = normal.lerp(outward,0.48).normalized()
				surface.set_normal(n)
				surface.add_vertex(points[j])

# The near model of a species, one unit wide and one unit tall, standing on its origin.
func bough(surface: SurfaceTool, centre: Vector3, size: Vector3, foliage: Color) -> void:
	var upper := PackedVector3Array()
	var lower := PackedVector3Array()
	for k in 5:
		var angle := k*TAU/5.0+centre.y*7.0
		var radial := Vector3(cos(angle),0,sin(angle))
		upper.append(centre+(radial*0.78+Vector3.UP*(0.61+0.21*sin(angle)))*size)
		lower.append(centre+(radial*0.93-Vector3.UP*(0.55+0.27*cos(angle)))*size)
	for k in 5:
		var n := (k+1)%5
		for v: Vector3 in [upper[k],lower[k],lower[n],upper[k],lower[n],upper[n],
				upper[k],upper[n],centre+Vector3.UP*size.y,lower[n],lower[k],centre-Vector3.UP*size.y]:
			surface.set_color(foliage)
			surface.set_normal((v-centre+Vector3.UP*0.08).normalized())
			surface.add_vertex(v)

func model(name: String) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foliage: Color = SPECIES[name].foliage
	match name:
		"stone_pine":
			lathe(surface,[Vector2(0.045,0.0),Vector2(0.035,0.54),Vector2(0.22,0.67),
				Vector2(0.49,0.7),Vector2(0.56,0.82),Vector2(0.41,0.95),Vector2(0.01,1.0)],8,2,TRUNK,foliage)
		"conifer":
			lathe(surface,[Vector2(0.055,0.0),Vector2(0.045,0.25),Vector2(0.52,0.27),
				Vector2(0.30,0.53),Vector2(0.40,0.50),Vector2(0.01,1.0)],7,1,TRUNK,foliage)
		"broadleaf":
			for i in 3:
				var angle := i*2.4
				var at := Vector3(cos(angle)*0.34,0.52+i*0.123,sin(angle)*0.34)
				bough(surface,at,Vector3(0.36,0.22,0.35),foliage.lightened(0.026*i))
			lathe(surface,[Vector2(0.065,0.0),Vector2(0.055,0.30),Vector2(0.39,0.34),
				Vector2(0.61,0.52),Vector2(0.50,0.74),Vector2(0.24,0.88),Vector2(0.01,0.90)],7,1,TRUNK,foliage)
		"poplar":
			lathe(surface,[Vector2(0.10,0.0),Vector2(0.08,0.12),Vector2(0.62,0.22),
				Vector2(0.92,0.48),Vector2(0.70,0.78),Vector2(0.02,1.0)],6,1,TRUNK,foliage)
		"bush":
			lathe(surface,[Vector2(0.30,0.0),Vector2(0.50,0.36),Vector2(0.40,0.78),Vector2(0.02,1.0)],6,0,TRUNK,foliage)
		"palm":
			palm(surface,foliage)
	surface.set_material(material)
	surface.index()
	return surface.commit()

# A slender, slightly leaning trunk under a crown of drooping fronds, each a blade with a face
# on both sides.
func palm(surface: SurfaceTool, foliage: Color) -> void:
	var trunk := [Vector2(0.07,0.0),Vector2(0.055,0.45),Vector2(0.045,0.88)]
	lathe(surface,trunk,5,2,PALM_TRUNK,foliage)
	var top := Vector3(0,0.86,0)
	for frond in range(7):
		var angle := TAU*frond/7.0+0.3*sin(frond*2.1)
		var out := Vector3(cos(angle),0,sin(angle))
		var aside := Vector3(-out.z,0,out.x)
		var middle := top+out*0.30+Vector3.UP*0.10
		var tip := top+out*0.58-Vector3.UP*0.12
		var points := [top,middle-aside*0.08,middle+aside*0.08,tip]
		var shade := foliage.lightened(0.05*(frond%3))
		for face: Array in [[0,1,2],[1,3,2]]:
			var a: Vector3 = points[face[0]]
			var b: Vector3 = points[face[1]]
			var c: Vector3 = points[face[2]]
			var normal := (c-a).cross(b-a).normalized()
			if normal.y<0: normal = -normal
			# Both windings, so the blade shows from above and below.
			for v: Vector3 in [a,b,c,a,c,b]:
				surface.set_color(shade)
				surface.set_normal(normal)
				surface.add_vertex(v)

# The distant stand-in for every species: a five-sided spindle, lighter on top, coloured by
# its instance.
func stand_in_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bottom := Vector3(0,0.12,0)
	var tip := Vector3(0,1.0,0)
	for side in range(5):
		var a := Vector3(cos(TAU*side/5.0),0,sin(TAU*side/5.0))*0.5+Vector3.UP*0.42
		var b := Vector3(cos(TAU*(side+1)/5.0),0,sin(TAU*(side+1)/5.0))*0.5+Vector3.UP*0.42
		for face: Array in [[a,tip,b,1.0],[a,b,bottom,0.72]]:
			var p: Vector3 = face[0]
			var q: Vector3 = face[1]
			var r: Vector3 = face[2]
			# Faces wind so that (r-p)×(q-p) points out, as in lathe().
			var normal := (r-p).cross(q-p).normalized()
			if normal.dot(p+q+r-Vector3.UP*1.4)<0:
				normal = -normal
				var swap := q
				q = r
				r = swap
			for v: Vector3 in [p,q,r]:
				surface.set_color(Color(face[3],face[3],face[3]))
				surface.set_normal(normal)
				surface.add_vertex(v)
	surface.set_material(material)
	return surface.commit()
