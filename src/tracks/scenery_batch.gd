extends Node3D

# Static scenery drawn in few draw calls. Pieces that share a mesh, a material and a shadow
# setting are drawn together: one MultiMesh for each square of ground (CELL metres across unless
# a piece asks for another size), so whatever lies out of view is still left out. Small pieces
# stop being drawn at a distance where they would be a few pixels across; larger ones are always
# drawn, unless a piece gives its own distances.
const Woodland := preload("res://src/tracks/woodland.gd")
const CELL := 160.0
# Reach in metres by the piece's largest dimension: under 1.5 m, under 6 m, larger.
const SMALL := 1.5
const SMALL_REACH := 300.0
const MEDIUM := 6.0
const MEDIUM_REACH := 1000.0
# A box standing on the ground darkens toward its foot, where the ground and its neighbours hide
# the sky: BASE_SHADE of its colour at the foot. A low box darkens over its whole height, a box
# taller than TALL over its lowest quarter.
const BASE_SHADE := 0.65
const TALL := 4.0

# Unit cubes: a box piece is one of these scaled to the box's size. Boxes that stand on the
# ground use the ones shaded toward their foot; boxes held up off it, or tipped over, use the
# plain one.
var unit_box := BoxMesh.new()
var low_box := shaded_box(1)
var tall_box := shaded_box(4)
var groups := {}
var box_poses: Array[Transform3D] = []
var box_footprints: Array[Rect2] = []
var box_heights := PackedFloat32Array()
var _footprint_cursor := 0
# Pieces left out with Low graphics are drawn under this node.
var extras := Node3D.new()
var near_woodland_meshes: Dictionary = {}
var far_woodland_mesh: Mesh
var box_material_canonicalizer: Callable
var woodland_batches := []
var extra_batches := []
var woodland_extras_visible := true
# Every batch finish() made, for settings that change how far some are drawn.
var drawn: Array[MultiMeshInstance3D] = []

# Incrementally projects newly added box_poses into 2D footprints once so Trackside, Town,
# and Woodland do not re-project the same boxes multiple times per build.
func sync_footprints() -> void:
	var total := box_poses.size()
	if _footprint_cursor>=total: return
	box_footprints.resize(total)
	box_heights.resize(total)
	for i in range(_footprint_cursor,total):
		var p: Transform3D = box_poses[i]
		var bx := p.basis.x
		var by := p.basis.y
		var bz := p.basis.z
		var hx := (absf(bx.x)+absf(by.x)+absf(bz.x))*0.5
		var hy := absf(bx.y)+absf(by.y)+absf(bz.y)
		var hz := (absf(bx.z)+absf(by.z)+absf(bz.z))*0.5
		box_footprints[i] = Rect2(p.origin.x-hx,p.origin.z-hz,hx*2.0,hz*2.0)
		box_heights[i] = hy
	_footprint_cursor = total

func _ready() -> void:
	extras.name = "Extras"
	add_child(extras)
	extras.visibility_changed.connect(_update_woodland_visibility)

func _update_woodland_visibility() -> void:
	if woodland_extras_visible==extras.visible: return
	woodland_extras_visible = extras.visible
	for batch: Array in woodland_batches:
		var multimesh: MultiMesh = batch[0]
		multimesh.visible_instance_count = -1 if extras.visible else batch[1]
	for batch: Array in extra_batches:
		var multimesh: MultiMesh = batch[0]
		multimesh.visible_instance_count = -1 if extras.visible else batch[1]

# A unit cube in rows from foot to top, coloured from BASE_SHADE at the foot to white.
func shaded_box(rows: int) -> ArrayMesh:
	var box := BoxMesh.new()
	box.subdivide_height = rows-1
	var arrays := box.get_mesh_arrays()
	var colors := PackedColorArray()
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var shade := lerpf(BASE_SHADE,1.0,clampf((vertex.y+0.5)*rows,0.0,1.0))
		colors.append(Color(shade,shade,shade))
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# Adds a piece: mesh placed by pose, in this node's space, drawn with material and tinted by
# tint. It is drawn from begin to end metres away; an end below zero picks one by its size,
# and zero draws it at any distance. An extra piece is left out with Low graphics. cell is the
# size of the square of ground it is drawn with.
func add(mesh: Mesh, pose: Transform3D, material: Material, shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
		tint := Color.WHITE, begin := 0.0, end := -1.0, extra := false, cell := CELL) -> void:
	var is_box: bool = mesh==unit_box or mesh==low_box or mesh==tall_box
	if is_box and box_material_canonicalizer.is_valid():
		var mapped: Array = box_material_canonicalizer.call(material)
		if mapped.size()==2:
			material = mapped[0]
			tint = tint*(mapped[1] as Color)
	if end<0.0:
		var extent := mesh.get_aabb().size*pose.basis.get_scale()
		var size := maxf(extent.x,maxf(extent.y,extent.z))
		# A square is measured from its middle, so its reach allows for its half diagonal.
		if is_box and box_material_canonicalizer.is_valid():
			end = MEDIUM_REACH+cell*0.71 if size<MEDIUM else 0.0
		else:
			end = SMALL_REACH+cell*0.71 if size<SMALL else (MEDIUM_REACH+cell*0.71 if size<MEDIUM else 0.0)
	var square := Vector2i(floori(pose.origin.x/cell),floori(pose.origin.z/cell))
	var key := [mesh,material,shadows,cell,square,begin,end,extra]
	if not groups.has(key): groups[key] = [[],[],false]
	groups[key][0].append(pose)
	groups[key][1].append(tint)
	if tint!=Color.WHITE: groups[key][2] = true
	if is_box: box_poses.append(pose)

# Adds a box of size placed by pose. grounded says it stands on the ground, so its foot is
# shaded when it stands upright.
func add_box(size: Vector3, pose: Transform3D, material: Material, shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
		grounded := false, tint := Color.WHITE, extra := false, cell := CELL) -> void:
	var mesh: Mesh = unit_box
	if grounded and pose.basis.y.normalized().y>0.9:
		mesh = tall_box if size.y*pose.basis.get_scale().y>TALL else low_box
	add(mesh,pose*Transform3D(Basis.from_scale(size),Vector3.ZERO),material,shadows,tint,0.0,-1.0,extra,cell)

# A batch drawn at any distance with at most MERGE_MOST pieces joins the others of its kind in
# a block MERGE_SQUARES squares across. Bounded non-tree small batches merge in MERGE_BOUNDED
# squares and widen their reach by one original cell half-diagonal so nothing culls sooner.
# Tree batches keep their cell so near/far LOD centres remain synchronized.
const MERGE_MOST := 16
const MERGE_STATIC_BOXES := 512
const MERGE_SQUARES := 6
const MERGE_BOUNDED := 2
const MERGE_BOUNDED_BOXES := 5

func merge_small_batches() -> void:
	for key: Array in groups.keys():
		# Only combine larger groups for opaque, unlimited static boxes.
		# Keep range-controlled batches centred on their original LOD cells.
		var is_static_box: bool = box_material_canonicalizer.is_valid() and (key[0]==unit_box or key[0]==low_box or key[0]==tall_box)
		if key[5]==0.0 and key[6]>0.0 and is_static_box:
			var square: Vector2i = key[4]
			var cell: float = key[3]
			var block := key.duplicate()
			block[3] = cell*MERGE_BOUNDED_BOXES
			block[4] = Vector2i(floori(square.x/float(MERGE_BOUNDED_BOXES)),floori(square.y/float(MERGE_BOUNDED_BOXES)))
			block[6] = float(key[6])+cell*(MERGE_BOUNDED_BOXES-1)*0.71
			block.append("bounded_box")
			if not groups.has(block): groups[block] = [[],[],false]
			groups[block][0].append_array(groups[key][0])
			groups[block][1].append_array(groups[key][1])
			if groups[key][2]: groups[block][2] = true
			groups.erase(key)
			continue
		var limit := MERGE_MOST
		if key[5]==0.0 and key[6]==0.0 and (key[0]==unit_box or key[0]==low_box or key[0]==tall_box):
			var mat := key[1] as BaseMaterial3D
			if mat!=null and mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
				limit = MERGE_STATIC_BOXES
		if groups[key][0].size()>limit: continue
		if key[5]==0.0 and key[6]==0.0:
			var square: Vector2i = key[4]
			var block := key.duplicate()
			block[4] = Vector2i(floori(square.x/float(MERGE_SQUARES)),floori(square.y/float(MERGE_SQUARES)))
			block.append("block")
			if not groups.has(block): groups[block] = [[],[],false]
			groups[block][0].append_array(groups[key][0])
			groups[block][1].append_array(groups[key][1])
			if groups[key][2]: groups[block][2] = true
			groups.erase(key)
		elif key[5]==0.0 and key[6]>0.0 and not near_woodland_meshes.has(key[0]) and not (key[0].resource_name in ["VergeGrass","VergeStone"]):
			var square: Vector2i = key[4]
			var cell: float = key[3]
			var block := key.duplicate()
			block[3] = cell*MERGE_BOUNDED
			block[4] = Vector2i(floori(square.x/float(MERGE_BOUNDED)),floori(square.y/float(MERGE_BOUNDED)))
			block[6] = float(key[6])+cell*0.71
			block.append("bounded_block")
			if not groups.has(block): groups[block] = [[],[],false]
			groups[block][0].append_array(groups[key][0])
			groups[block][1].append_array(groups[key][1])
			if groups[key][2]: groups[block][2] = true
			groups.erase(key)

# Builds the draw batches. Call once, after every piece is added.
func finish() -> void:
	# Footprints are construction data. Retain the box poses for geometry checks.
	box_footprints.clear()
	box_heights.clear()
	_footprint_cursor = 0
	merge_small_batches()
	var tree_cells := {}
	for key: Array in groups:
		var poses: Array = groups[key][0]
		var tints: Array = groups[key][1]
		var partner := []
		var paired := false
		# Near trees can use the same base prefix as distant trees. Only
		# combine matching species, material, cell, shadow mode and range.
		var distant: bool = key[0]==far_woodland_mesh and key[2]==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				and key[5]>0.0 and key[6]==0.0
		var is_woodland: bool = distant or near_woodland_meshes.has(key[0])
		var is_box_pair: bool = box_material_canonicalizer.is_valid() and (key[0]==unit_box or key[0]==low_box or key[0]==tall_box)
		if is_woodland or is_box_pair:
			partner = key.duplicate()
			partner[7] = not key[7]
			paired = groups.has(partner)
		if paired and key[7]: continue
		# The batch stands at the middle of its pieces, where its distance is measured from.
		# Distance-culled LOD batches (near/far pairs) share their cell's horizontal centre so
		# transitions never overlap or gap.
		var middle := Vector3.ZERO
		for pose: Transform3D in poses: middle += pose.origin
		middle /= poses.size()
		if key[5]>0.0 or key[6]>0.0:
			var cell: float = key[3]
			var square: Vector2i = key[4]
			middle.x = (square.x+0.5)*cell
			middle.z = (square.y+0.5)*cell
		var base_count := poses.size()
		var use_colors: bool = groups[key][2]
		if paired:
			poses.append_array(groups[partner][0])
			tints.append_array(groups[partner][1])
			if groups[partner][2]: use_colors = true
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = use_colors
		multimesh.mesh = key[0]
		multimesh.instance_count = poses.size()
		if paired:
			if is_woodland: woodland_batches.append([multimesh,base_count])
			else: extra_batches.append([multimesh,base_count])
			multimesh.visible_instance_count = -1 if extras.visible else base_count
		for i in range(poses.size()):
			multimesh.set_instance_transform(i,poses[i].translated(-middle))
			if use_colors: multimesh.set_instance_color(i,tints[i])
		var item := MultiMeshInstance3D.new()
		item.position = middle
		item.multimesh = multimesh
		item.material_override = key[1]
		item.cast_shadow = key[2]
		item.visibility_range_begin = key[5]
		item.visibility_range_end = key[6]
		if distant or (near_woodland_meshes.has(key[0]) and key[6]==Woodland.NEAR_REACH):
			if not tree_cells.has(key[4]): tree_cells[key[4]] = []
			tree_cells[key[4]].append(item)
		drawn.append(item)
		(extras if key[7] else self).add_child(item)
	groups.clear()
	# Distance culling uses the world AABB centre. A species near the edge of
	# a cell must switch at the same distance as the combined distant crowns.
	for cell_items: Array in tree_cells.values():
		if cell_items.size()<2: continue
		var first: MultiMeshInstance3D = cell_items[0]
		var bounds := first.transform*first.multimesh.get_aabb()
		for item: MultiMeshInstance3D in cell_items:
			bounds = bounds.merge(item.transform*item.multimesh.get_aabb())
		if not bounds.has_volume(): continue
		# Keep the common centre for distance checks, but only include this
		# batch's trees in the camera and shadow frustum tests. Batch nodes
		# have translation only. Mirror the larger extent on each axis.
		var centre := bounds.get_center()
		for item: MultiMeshInstance3D in cell_items:
			var local := centre-item.position
			var box := item.multimesh.get_aabb()
			var radius := (local-box.position).max(box.end-local)
			# Leave room for crown variation and wind without enlarging the original cell.
			radius = (radius+Vector3.ONE*4.0).min(bounds.size*0.5)
			item.custom_aabb = AABB(local-radius,2.0*radius)
