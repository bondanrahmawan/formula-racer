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
# as LOD'd stand-ins beyond.
const NEAR_REACH := 190.0
const CELL := 200.0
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
# Shared across planting passes. Material overrides live on the scenery batches.
static var crowns := {}
static var spruce: ArrayMesh
static var distant: ArrayMesh
static var grain: ImageTexture
static var _noise_lut: ImageTexture

# One seamless, mipmapped field for leaf clusters and ground mottling.
static func grain_texture() -> ImageTexture:
	if grain==null:
		var noise := FastNoiseLite.new()
		noise.seed = 476
		noise.frequency = 0.046
		noise.fractal_octaves = 5
		noise.fractal_gain = 0.64
		var image := noise.get_seamless_image(256,256)
		image.generate_mipmaps()
		grain = ImageTexture.create_from_image(image)
	return grain

# Seamless 256x256 RGB value-noise LUT (period 32 cells per tile, matching
# floor(p) cell noise in road_surface.gdshader and trackside_ground.gdshader).
static func _tile_hash(cx: int, cy: int, seed_offset: int) -> float:
	var hx := float(cx)
	var hy := float(cy)
	var px := fposmod(hx * 0.1031 + float(seed_offset) * 0.017, 1.0)
	var py := fposmod(hy * 0.1030 + float(seed_offset) * 0.029, 1.0)
	var pz := fposmod(hx * 0.0973 + float(seed_offset) * 0.041, 1.0)
	var d := px * (py + 33.33) + py * (pz + 33.33) + pz * (px + 33.33)
	px += d
	py += d
	pz += d
	return fposmod((px + py) * pz, 1.0)

static func _bake_noise_plane(grid: PackedFloat32Array, period: int, seed_offset: int) -> void:
	grid.resize(period * period)
	for y in range(period):
		for x in range(period):
			grid[y * period + x] = _tile_hash(x, y, seed_offset)

static func _sample_noise_plane(grid: PackedFloat32Array, period: int, u: float, v: float) -> float:
	var fx := floorf(u)
	var fy := floorf(v)
	var tx := u - fx
	var ty := v - fy
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var x0 := posmod(int(fx), period)
	var y0 := posmod(int(fy), period)
	var x1 := (x0 + 1) % period
	var y1 := (y0 + 1) % period
	var a := grid[y0 * period + x0]
	var b := grid[y0 * period + x1]
	var c := grid[y1 * period + x0]
	var d := grid[y1 * period + x1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)

static func noise_lut_texture() -> ImageTexture:
	if _noise_lut == null:
		const SIZE := 256
		const PERIOD := 32
		const SCALE := float(PERIOD) / float(SIZE)
		var r_grid := PackedFloat32Array()
		var g_grid := PackedFloat32Array()
		var b_grid := PackedFloat32Array()
		_bake_noise_plane(r_grid, PERIOD, 0)
		_bake_noise_plane(g_grid, PERIOD, 7)
		_bake_noise_plane(b_grid, PERIOD, 19)
		var bytes := PackedByteArray()
		bytes.resize(SIZE * SIZE * 3)
		var idx := 0
		for y in range(SIZE):
			var v := float(y) * SCALE
			for x in range(SIZE):
				var u := float(x) * SCALE
				bytes[idx] = clampi(int(roundf(_sample_noise_plane(r_grid, PERIOD, u, v) * 255.0)), 0, 255)
				bytes[idx + 1] = clampi(int(roundf(_sample_noise_plane(g_grid, PERIOD, u, v) * 255.0)), 0, 255)
				bytes[idx + 2] = clampi(int(roundf(_sample_noise_plane(b_grid, PERIOD, u, v) * 255.0)), 0, 255)
				idx += 3
		var image := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, bytes)
		image.generate_mipmaps()
		_noise_lut = ImageTexture.create_from_image(image)
	return _noise_lut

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
	if crowns.is_empty():
		for name: String in SPECIES: crowns[name] = model(name)
		spruce = model("spruce")
		distant = stand_in_mesh()
	models = crowns
	stand_in = distant
	track.scenery.far_woodland_mesh = stand_in
	track.scenery.near_woodland_meshes[spruce] = true
	for mesh: Mesh in models.values(): track.scenery.near_woodland_meshes[mesh] = true

# Plants the woodland into the scenery batch: count is the circuit's old scatter of trees, which
# sets how much of the ground is wooded; mix weighs the species.
func plant(count: int, mix: Dictionary) -> void:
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
			if track.bare_ground(floor) or not track.tree_allowed(floor): continue
			var species: Dictionary = SPECIES[kind]
			var height := rng.randf_range(species.low,species.high)
			var width: float = height*species.width*rng.randf_range(0.85,1.15)
			var pose := Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(width,height,width)),floor+Vector3.DOWN*0.25)
			var light := rng.randf_range(0.80,1.0)*(0.9+0.16*shade.get_noise_2d(at.x,at.y))
			var irregular := sin(at.x*1.87+at.y*0.77)
			# Share the same cool and warm foliage tints across both viewing distances.
			var tint := Color(light*(0.96+0.09*irregular),light,light*(0.94-0.08*irregular))
			pose.basis.z *= 1.0+0.21*irregular
			pose.basis.y.x += width*0.09*irregular
			if track.venue!=null:
				tint *= Color.WHITE.lerp(Color("#ffdc99"),track.venue.dryness*(0.30+0.22*irregular))
			var extra := rng.randf()>BASE_SHARE
			var shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if kind=="bush" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if kind=="bush":
				track.scenery.add(models[kind],pose,material,shadows,tint,0.0,BUSH_REACH,extra,CELL)
				continue
			if track.pavement_profile!=null: track.pavement_profile.canopy(at,height)
			add_tree(kind,pose,tint,extra)
			var field := Vector2i(((at-field_origin)/FIELD).floor())
			var distance := nearest_distance[field.y*field_columns+field.x]
			if track.venue!=null and distance<95 and absf(irregular)<track.venue.density*0.79:
				# Keep the understorey in the parent tree's cleared planting cell.
				var foot := floor+Vector3(1.95*cos(at.y),0,1.95*sin(at.x))
				foot = track.forest_floor(foot)
				if road_allows(Vector2(foot.x,foot.z)) and track.tree_allowed(foot) and not track.bare_ground(foot) and track.on_dry_ground(foot) and absf(foot.y-floor.y)<1.25:
					var small := Transform3D(Basis(Vector3.UP,at.x).scaled(Vector3(3.2+irregular,1.4+irregular,2.4)),foot-Vector3.UP*0.1)
					track.scenery.add(models["bush"],small,material,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,tint.darkened(0.14),0.0,BUSH_REACH,true,CELL)
					track.venue.understory += 1

func add_tree(kind: String, pose: Transform3D, tint: Color, extra: bool, shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> void:
	var reach := BUSH_REACH if kind=="bush" else NEAR_REACH
	track.scenery.add(models[kind],pose,material,shadows,tint,0.0,reach,extra,CELL)
	if kind=="bush": return
	var far: Color = SPECIES[kind].foliage*tint
	# Pack the crown base in unused instance alpha to keep one far batch.
	far.a = 0.76 if kind=="palm" else (0.61 if kind=="stone_pine" else (0.18 if kind=="conifer" else 0.34))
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
		if occupied[index]==1 or not track.clear_of_road(base,22.0) or track.bare_ground(base) or track.in_pits(base,6.0): continue
		occupied[index] = 2
		var h: float = row[5]*(1.0+0.08*sin(i*4.7))
		var w := h*float(SPECIES[species].width)
		if hedge: w = h*1.65
		if species=="poplar": w = h*0.16
		var pose := Transform3D(Basis(Vector3.UP,i*2.4).scaled(Vector3(w,h,w)),base-Vector3.UP*0.22)
		var tint := Color("#96ad87") if not hedge else Color("#c8ca97")
		if not hedge and track.pavement_profile!=null: track.pavement_profile.canopy(at,h)
		add_tree(species,pose,tint,hedge)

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

# Tapered stems and forked branches. All species use local height 0..1.
func branch(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, bark := TRUNK) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(Vector3.FORWARD).normalized()
	var z := x.cross(axis)
	var sides := 5 if radius>=0.04 else 3
	for k in sides:
		var angle := TAU*k/sides
		var p := x*cos(angle)+z*sin(angle)
		var q := x*cos(angle+TAU/sides)+z*sin(angle+TAU/sides)
		st.set_normal((p+q).normalized())
		st.set_color(bark)
		for point: Vector3 in [a+p*radius,a+q*radius,b+p*radius*0.45,a+q*radius,b+q*radius*0.45,b+p*radius*0.45]:
			st.add_vertex(point)

# A whorl of branches with staggered tips, shaded underneath. Shared
# rim vertices allow smooth normals without smoothing between whorls.
func cluster(st: SurfaceTool, centre: Vector3, size: Vector3, shade: Color, sides: int, phase: float, droop := 0.0) -> void:
	var ring := PackedVector3Array()
	for i in sides:
		var a := phase+TAU*i/sides
		var length := 0.97+0.14*sin(a*3+phase)+0.08*cos(a*5-phase)
		ring.append(Vector3(cos(a)*length,0.23*sin(2*a+phase)-droop*(1.0+0.55*cos(5*a)),sin(a)*length))
	for i in sides:
		var a := ring[i]
		var b := ring[(i+1)%sides]
		var face := [a,b,Vector3.UP,b,a,Vector3.DOWN]
		if droop==0.0:
			# A second, offset ring rounds the shoulders of leafy crowns.
			a.y -= 0.38
			b.y -= 0.38
			var u := a.rotated(Vector3.UP,-PI/sides)*0.84+Vector3.UP*0.85
			var v := b.rotated(Vector3.UP,-PI/sides)*0.84+Vector3.UP*0.85
			face = [b,a,Vector3.DOWN,a,b,u,b,v,u,u,v,Vector3.UP]
		for p: Vector3 in face:
			var n := Vector3(p.x,p.y+0.42,p.z).normalized()
			st.set_normal(n)
			st.set_color(shade*(0.85+0.14*p.y+0.075*sin(p.x*5+p.z*3+phase)))
			st.add_vertex(centre+p*size)

# Keep the close mesh intact. The renderer can use a second index list
# once the omitted detail projects to about a pixel. Both levels share
# the same bounds, material and wind, including during shadow rendering.
func model(name: String) -> ArrayMesh:
	var full := crown_arrays(name,false)
	var mid := crown_arrays(name,true)
	var offset: int = full[Mesh.ARRAY_VERTEX].size()
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR]:
		full[channel].append_array(mid[channel])
	var indices: PackedInt32Array = mid[Mesh.ARRAY_INDEX]
	for i in indices.size(): indices[i] += offset
	var mesh := ArrayMesh.new()
	var error := 0.12 if name=="bush" else (0.08 if name=="spruce" else 0.35)
	var lods := {error: indices}
	if name=="bush":
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var foliage: Color = SPECIES["bush"].foliage
		for i in 2:
			var a := i*PI+0.4
			cluster(st,Vector3(cos(a)*0.16,0.34+i*0.10,sin(a)*0.16),Vector3(0.42,0.46,0.38),foliage,3,a)
		st.index()
		st.optimize_indices_for_cache()
		var far_arr := st.commit_to_arrays()
		var far_offset: int = full[Mesh.ARRAY_VERTEX].size()
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR]:
			full[channel].append_array(far_arr[channel])
		var far_indices: PackedInt32Array = far_arr[Mesh.ARRAY_INDEX]
		for i in far_indices.size(): far_indices[i] += far_offset
		lods[0.28] = far_indices
	if name=="spruce":
		# The instanced cells share one visibility centre with their distant crowns.
		# Fit both index lists to the original conifer bounds before swapping meshes.
		var points: PackedVector3Array = full[Mesh.ARRAY_VERTEX]
		var source := AABB(points[0],Vector3.ZERO)
		for point in points: source = source.expand(point)
		var target: AABB = crowns.conifer.get_aabb()
		for i in points.size():
			points[i] = target.position+(points[i]-source.position)*target.size/source.size
		full[Mesh.ARRAY_VERTEX] = points
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,full,[],lods)
	return mesh

func crown_arrays(name: String, simpler: bool) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foliage: Color = SPECIES["conifer" if name=="spruce" else name].foliage
	match name:
		"spruce":
			branch(st,Vector3.ZERO,Vector3.UP*0.88,0.046)
			spruce_crown(st,foliage,simpler)
		"palm":
			palm(st,foliage,simpler)
		"conifer":
			branch(st,Vector3.ZERO,Vector3.UP*0.86,0.058)
			for i in 7:
				var radius := 0.54-0.064*i
				var height := 0.32+0.099*i
				var at := Vector3(0.04*sin(i*2.4),height,0.035*cos(i*2.4))
				cluster(st,at,Vector3(radius,0.19-0.015*i,radius),foliage.lightened(i*0.016),6 if simpler else 10-i/2,i*2.4,0.37)
		"bush":
			for i in 4:
				var a := i*2.4
				cluster(st,Vector3(cos(a)*0.19,0.31+i*0.065,sin(a)*0.19),Vector3(0.36,0.45,0.32),foliage,4 if simpler else 6,a)
		_:
			var pine := name=="stone_pine"
			var narrow := name=="poplar"
			var fork := 0.55 if pine else (0.14 if narrow else 0.29)
			branch(st,Vector3.ZERO,Vector3.UP*0.82,0.078 if narrow else 0.054)
			# Spiral the larger boughs around a central crown. Stone pines
			# have a clear bole and spread laterally into a shallow canopy.
			for i in 8:
				var angle := i*2.4
				var level := i/7.0
				var reach := (0.36 if pine else 0.33)*(1.0-0.46*level)
				var centre := Vector3(cos(angle)*reach,lerpf(fork+0.16,0.86,level),sin(angle)*reach)
				if i<5 and (not simpler or pine): branch(st,Vector3.UP*(centre.y-0.21),centre,0.038)
				var height := 0.139 if pine else 0.20-0.045*level
				var radius := 0.30-0.06*level
				cluster(st,centre,Vector3(radius,height,radius),foliage.lightened(0.025*(i%3)),4 if simpler else 6,angle)
			cluster(st,Vector3.UP*0.77,Vector3(0.31,0.24,0.31),foliage,4 if simpler else 7,1.6)
	st.index()
	# Keep neighbouring triangles together in both index lists so the GPU
	# can reuse transformed vertices in the colour and shadow passes.
	st.optimize_indices_for_cache()
	return st.commit_to_arrays()

# A closed, deeply notched skirt for each whorl. Upper faces catch light,
# with darker needles under each branch. Adjacent tiers overlap at the stem.
func spruce_crown(st: SurfaceTool, foliage: Color, simpler: bool) -> void:
	var tiers := 6 if simpler else 10
	for i in tiers:
		var t := float(i)/(tiers-1)
		var radius := lerpf(0.49,0.088,t)
		var y := 0.24+0.67*t
		var centre := Vector3(0.025*sin(i*2.4),y,0.022*cos(i*2.4))
		var top := centre+Vector3.UP*lerpf(0.21,0.11,t)
		var base := centre+Vector3.UP*0.035
		var sides := 2*(4 if simpler else 9-floori(4*t))
		var ring := PackedVector3Array()
		for k in sides:
			var angle := TAU*k/sides+i*2.4
			var reach := radius*(1.0 if k%2==0 else 0.56)*(1.0+0.14*sin(k*3.7+i))
			var drop := reach*(0.16+0.06*cos(k*2.2+i))
			ring.append(centre+Vector3(cos(angle)*reach,-drop,sin(angle)*reach))
		var green := foliage.lightened(0.13*t)
		for k in sides:
			var a := ring[k-1]
			var b := ring[k]
			for p: Vector3 in [a,b,top,b,a,base]:
				var radial := (p-centre).slide(Vector3.UP).normalized()
				var up := -0.7 if p==base else (1.0 if p==top else 0.42)
				st.set_normal((radial+Vector3.UP*up).normalized())
				st.set_color(green*(0.52 if p==base else (0.75 if p==top else 1.08)))
				st.add_vertex(p)

func palm(st: SurfaceTool, foliage: Color, simpler: bool) -> void:
	var top := Vector3(0.065,0.87,0)
	branch(st,Vector3.ZERO,top,0.064,PALM_TRUNK)
	for i in 11:
		var angle := i*2.4
		var out := Vector3(cos(angle),0,sin(angle))
		var side := Vector3(-out.z,0,out.x)
		var lift := 0.065+0.04*(i%4)
		var reach := 0.59-0.035*(i%4)
		var left := top
		var right := top
		for j in range(1,5):
			if simpler and j%2!=0: continue
			var t := j*0.25
			var spine := top+out*reach*t+Vector3.UP*(lift*3.2*t-0.45*t*t)
			var width := 0.085*sin(PI*t)
			var a := spine-side*width
			var b := spine+side*width
			st.set_color(foliage.lightened(0.03*(i%3)).darkened(0.032*j))
			st.set_normal((Vector3.UP+out*(t-0.4)).normalized())
			if j>(2 if simpler else 1):
				for v: Vector3 in [left,right,a,left,a,right]: st.add_vertex(v)
			if j<4:
				for v: Vector3 in [right,b,a,right,a,b]: st.add_vertex(v)
			left = a
			right = b

# Unified two-LOD stand-in mesh shared by all distant tree species in one batch per cell.
# LOD0 (~19 tris) covers 150-350 m; LOD1 (9 tris, error=0.45) takes over beyond ~350 m.
# UV.x = 1 activates the species reshape in tree.gdshader via COLOR.a.
func stand_in_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2(1,0))
	var base := Vector3.UP*0.18
	var top := Vector3.UP
	var emit_crown := func(target: SurfaceTool, pt: Vector3, shade: float) -> void:
		target.set_color(Color(shade,shade,shade,1.0))
		target.set_normal((pt-Vector3.UP*0.30).normalized())
		target.add_vertex(pt)
	for i in 4:
		var a := Vector3.RIGHT.rotated(Vector3.UP,-TAU*i/4.0)
		var b := a.rotated(Vector3.UP,-TAU/4.0)
		var p := a*0.66+Vector3.UP*0.42
		var q := b*0.66+Vector3.UP*0.42
		var u := a.rotated(Vector3.UP,-PI/4.0)*0.52+Vector3.UP*0.76
		var v := b.rotated(Vector3.UP,-PI/4.0)*0.52+Vector3.UP*0.76
		emit_crown.call(st,base,0.80)
		emit_crown.call(st,q,0.88)
		emit_crown.call(st,p,0.88)
		emit_crown.call(st,p,0.88)
		emit_crown.call(st,q,0.88)
		emit_crown.call(st,u,0.95)
		emit_crown.call(st,q,0.88)
		emit_crown.call(st,v,0.95)
		emit_crown.call(st,u,0.95)
		emit_crown.call(st,u,0.95)
		emit_crown.call(st,v,0.95)
		emit_crown.call(st,top,1.0)
	st.set_uv(Vector2(0,0))
	st.set_color(Color("#888279"))
	for i in 3:
		var a := Vector3.RIGHT.rotated(Vector3.UP,-TAU*i/3.0)
		var b := a.rotated(Vector3.UP,-TAU/3.0)
		st.set_normal((a+b).normalized())
		for pt: Vector3 in [a*0.06,b*0.06,Vector3.UP*0.94]: st.add_vertex(pt)
	st.index()
	st.optimize_indices_for_cache()
	var full := st.commit_to_arrays()
	var lod := SurfaceTool.new()
	lod.begin(Mesh.PRIMITIVE_TRIANGLES)
	lod.set_uv(Vector2(1,0))
	for i in 3:
		var a := Vector3.RIGHT.rotated(Vector3.UP,-TAU*i/3.0)
		var b := a.rotated(Vector3.UP,-TAU/3.0)
		var p := a*0.64+Vector3.UP*0.54
		var q := b*0.64+Vector3.UP*0.54
		emit_crown.call(lod,base,0.82)
		emit_crown.call(lod,q,0.92)
		emit_crown.call(lod,p,0.92)
		emit_crown.call(lod,p,0.92)
		emit_crown.call(lod,q,0.92)
		emit_crown.call(lod,top,1.0)
	lod.set_uv(Vector2(0,0))
	lod.set_color(Color("#888279"))
	for i in 3:
		var a := Vector3.RIGHT.rotated(Vector3.UP,-TAU*i/3.0)
		var b := a.rotated(Vector3.UP,-TAU/3.0)
		lod.set_normal((a+b).normalized())
		for pt: Vector3 in [a*0.06,b*0.06,Vector3.UP*0.94]: lod.add_vertex(pt)
	lod.index()
	lod.optimize_indices_for_cache()
	var lod_arr := lod.commit_to_arrays()
	var offset: int = full[Mesh.ARRAY_VERTEX].size()
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV]:
		full[channel].append_array(lod_arr[channel])
	var lod_indices: PackedInt32Array = lod_arr[Mesh.ARRAY_INDEX]
	for i in lod_indices.size(): lod_indices[i] += offset
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,full,[],{0.24: lod_indices})
	return mesh
