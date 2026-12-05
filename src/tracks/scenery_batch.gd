extends Node3D

# Static scenery drawn in few draw calls. Pieces that share a mesh, a material and a shadow
# setting are drawn together: one MultiMesh for each CELL-metre square of ground, so whatever
# lies out of view is still left out. Small pieces stop being drawn at a distance where they
# would be a few pixels across; larger ones are always drawn.
const CELL := 160.0
# Reach in metres by the piece's largest dimension: under 1.5 m, under 6 m, larger.
const SMALL := 1.5
const SMALL_REACH := 300.0
const MEDIUM := 6.0
const MEDIUM_REACH := 1000.0
# A cell is measured from its middle, so its reach allows for its half diagonal.
const CELL_MARGIN := CELL*0.71

# A unit cube: a box piece is this cube scaled to the box's size.
var unit_box := BoxMesh.new()
var groups := {}
var box_poses: Array[Transform3D] = []

# Adds a piece: mesh placed by pose, in this node's space, drawn with material.
func add(mesh: Mesh, pose: Transform3D, material: Material, shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> void:
	var extent := mesh.get_aabb().size*pose.basis.get_scale()
	var size := maxf(extent.x,maxf(extent.y,extent.z))
	var reach := SMALL_REACH if size<SMALL else (MEDIUM_REACH if size<MEDIUM else 0.0)
	var cell := Vector2i(floori(pose.origin.x/CELL),floori(pose.origin.z/CELL))
	var key := [mesh,material,shadows,cell,reach]
	if not groups.has(key): groups[key] = []
	groups[key].append(pose)
	if mesh==unit_box: box_poses.append(pose)

func add_box(size: Vector3, pose: Transform3D, material: Material, shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> void:
	add(unit_box,pose*Transform3D(Basis.from_scale(size),Vector3.ZERO),material,shadows)

# Builds the draw batches. Call once, after every piece is added.
func finish() -> void:
	for key: Array in groups:
		var poses: Array = groups[key]
		# The batch stands at the middle of its pieces, where its distance is measured from.
		var middle := Vector3.ZERO
		for pose: Transform3D in poses: middle += pose.origin
		middle /= poses.size()
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = key[0]
		multimesh.instance_count = poses.size()
		for i in range(poses.size()):
			multimesh.set_instance_transform(i,poses[i].translated(-middle))
		var item := MultiMeshInstance3D.new()
		item.position = middle
		item.multimesh = multimesh
		item.material_override = key[1]
		item.cast_shadow = key[2]
		if key[4]>0.0: item.visibility_range_end = key[4]+CELL_MARGIN
		add_child(item)
	groups.clear()
