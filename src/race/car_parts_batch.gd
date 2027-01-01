extends Node3D

const Car := preload("res://src/car/car.gd")
const ROT_Z_90 := Basis(Vector3.BACK, PI * 0.5)
const MAX_CARS := 22
const NEAR_TYRES_SQ := (Car.FAR_BODY + Car.FAR_OVERLAP) * (Car.FAR_BODY + Car.FAR_OVERLAP)
const NEAR_RIMS_SQ := 105.0 * 105.0
const NEAR_LAMP_SQ := 160.0 * 160.0
const RIM_X := [0.28 * 0.5 + 0.003, -(0.28 * 0.5 + 0.003), 0.375 * 0.5 + 0.003, -(0.375 * 0.5 + 0.003)]

var _race: Node = null
var _active_layer := 1

var front_tyres: MultiMeshInstance3D
var rear_tyres: MultiMeshInstance3D
var left_rims: MultiMeshInstance3D
var right_rims: MultiMeshInstance3D
var wishbones: MultiMeshInstance3D
var lamps_on: MultiMeshInstance3D
var lamps_off: MultiMeshInstance3D
var _rim_mat: ShaderMaterial
var _lamp_on_mesh: BoxMesh
var _lamp_off_mesh: BoxMesh
var _all_batches: Array[MultiMeshInstance3D] = []
var _last_counts := PackedInt32Array([-1, -1, -1, -1, -1, -1, -1])

# Shared with native/parts.hpp. Seven output buffers, active counts,
# mesh rotation and rim offsets precede 22 rows of local part poses.
const HEADER := 10
const STRIDE := 17
var _pack := []
var native_parts := false

func _make_batch(capacity: int, shadow: GeometryInstance3D.ShadowCastingSetting, use_colors := false, use_custom := false, mat: Material = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = use_colors
	mm.use_custom_data = use_custom
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = shadow
	mmi.extra_cull_margin = 16384.0
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if mat != null:
		mmi.material_override = mat
	mmi.layers = _active_layer
	add_child(mmi)
	_all_batches.append(mmi)
	return mmi

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rim_mat = ShaderMaterial.new()
	_rim_mat.shader = preload("res://src/car/wheel_finish_instanced.gdshader")
	front_tyres = _make_batch(MAX_CARS * 2, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	rear_tyres = _make_batch(MAX_CARS * 2, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	left_rims = _make_batch(MAX_CARS * 2, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, true, true, _rim_mat)
	right_rims = _make_batch(MAX_CARS * 2, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, true, true, _rim_mat)
	wishbones = _make_batch(MAX_CARS * 4, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_lamp_on_mesh = BoxMesh.new()
	_lamp_on_mesh.size = Vector3(0.28, 0.19, 0.08)
	_lamp_off_mesh = BoxMesh.new()
	_lamp_off_mesh.size = Vector3(0.28, 0.19, 0.08)
	lamps_on = _make_batch(MAX_CARS, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	lamps_on.multimesh.mesh = _lamp_on_mesh
	lamps_off = _make_batch(MAX_CARS, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	lamps_off.multimesh.mesh = _lamp_off_mesh
	native_parts = not OS.has_feature("double") and Car.WheelLayout.available() and ClassDB.class_has_method(&"FormulaWheels",&"pack_parts")
	if native_parts:
		_pack.resize(HEADER+STRIDE*MAX_CARS)
		for i in 7:
			var mm := _all_batches[i].multimesh
			var buffer := PackedFloat32Array()
			buffer.resize(mm.instance_count*(20 if mm.use_colors else 12))
			_pack[i] = buffer
		_pack[7] = PackedFloat32Array([0,0,0,0,0,0,0])
		_pack[8] = Transform3D(ROT_Z_90,Vector3.ZERO)
		_pack[9] = Color(RIM_X[0],RIM_X[1],RIM_X[2],RIM_X[3])

func bind(race: Node) -> void:
	_race = race

func set_active_layer(layer: int) -> void:
	_active_layer = layer
	for mmi in _all_batches:
		mmi.layers = layer

func clear() -> void:
	for i in _all_batches.size():
		if _last_counts[i] != 0:
			_all_batches[i].multimesh.visible_instance_count = 0
			_last_counts[i] = 0

func _sync_meshes(sample: Car) -> void:
	if front_tyres.multimesh.mesh != sample.tyre_mesh:
		front_tyres.multimesh.mesh = sample.tyre_mesh
		rear_tyres.multimesh.mesh = sample.rear_tyre_mesh
		left_rims.multimesh.mesh = sample.hub_mesh
		right_rims.multimesh.mesh = sample.opposite_hub_mesh
		wishbones.multimesh.mesh = Car._shared_wishbone_mesh
	if _lamp_on_mesh.material == null and Car._shared_lamp_on != null:
		_lamp_on_mesh.material = Car._shared_lamp_on
		_lamp_off_mesh.material = Car._shared_lamp_off

func _set_count(slot: int, count: int) -> void:
	if _last_counts[slot] != count:
		_all_batches[slot].multimesh.visible_instance_count = count
		_last_counts[slot] = count

func _process(_dt: float) -> void:
	if _race == null or _race._is_headless:
		return
	if not _race.session_active or _race.replay.playing or _race.cars.is_empty():
		clear()
		return
	_sync_meshes(_race.cars[0])
	var camera: Camera3D = _race.camera
	var eye := camera.global_position
	var mirrors := camera.get_node_or_null("Mirrors") as Node3D
	var single_view := camera.current and (mirrors==null or not mirrors.visible)
	var planes: Array[Plane] = []
	if single_view: planes = camera.get_frustum()
	var shadows: bool = _race.sun.shadow_enabled
	# A tyre can cast into view even if its car is offscreen. Allow 5 m
	# around the whole car plus 10 m for shadows at low sun on slopes.
	# With mirrors the same batch must also supply the rear camera.
	var behind := camera.global_basis.z if single_view else Vector3.ZERO
	var rear_limit := 15.0 if shadows else 5.0
	var ft_mm := front_tyres.multimesh
	var rt_mm := rear_tyres.multimesh
	var lr_mm := left_rims.multimesh
	var rr_mm := right_rims.multimesh
	var wb_mm := wishbones.multimesh
	var lon_mm := lamps_on.multimesh
	var loff_mm := lamps_off.multimesh
	var ft_n := 0
	var rt_n := 0
	var lr_n := 0
	var rr_n := 0
	var wb_n := 0
	var lon_n := 0
	var loff_n := 0
	var row := HEADER
	for car: Car in _race.cars:
		if not car.visible or not car._parts_batched:
			continue
		var pose := car.get_global_transform_interpolated()
		var relative := pose.origin-eye
		if relative.dot(behind)>rear_limit: continue
		var d2 := relative.length_squared()
		var show_tyres := (not car.far_body.visible) or d2 <= NEAR_TYRES_SQ
		var show_rims := d2 <= NEAR_RIMS_SQ
		var show_lamp := d2 <= NEAR_LAMP_SQ
		if not show_tyres and not show_lamp and not show_rims: continue
		# Five metres encloses the wheel corners, links and rear light even
		# at full suspension travel. Offscreen tyres can still cast shadows.
		for plane in planes:
			if plane.distance_to(pose.origin)>5.0:
				show_rims = false
				show_lamp = false
				show_tyres = show_tyres and shadows
				break
		if not show_tyres and not show_lamp and not show_rims: continue
		if native_parts:
			_pack[row] = pose
			_pack[row+1] = car.wheel_finish.stripe if show_rims else null
			if show_rims: _pack[row+2] = Color(car.wheel_finish.glow,0,0,0)
			_pack[row+3] = null
			_pack[row+4] = null
			if show_lamp:
				_pack[row+(3 if car.rear_lamp.material_override==car.lamp_on else 4)] = car.rear_lamp.transform
		if show_tyres:
			var stripe := car.wheel_finish.stripe
			var custom := Color(car.wheel_finish.glow, 0.0, 0.0, 0.0)
			for w in 4:
				if not car.spin_nodes[w].visible:
					if native_parts: _pack[row+5+w] = null
					continue
				var holder_node := car.wheel_nodes[w]
				var spin_node := car.spin_nodes[w]
				# Hubs only translate and steer around Y.
				var holder_t := holder_node.transform
				var spin_t := Transform3D(Basis(Vector3.RIGHT, car.turned[w]), spin_node.position)
				if native_parts:
					_pack[row+5+w] = holder_t
					_pack[row+9+w] = spin_t
					continue
				var ww := pose * holder_t * spin_t
				var mesh_b := ww.basis * ROT_Z_90
				if w < 2:
					ft_mm.set_instance_transform(ft_n, Transform3D(mesh_b, ww.origin))
					ft_n += 1
				else:
					rt_mm.set_instance_transform(rt_n, Transform3D(mesh_b, ww.origin))
					rt_n += 1
				if show_rims:
					var rt := Transform3D(mesh_b, ww * Vector3(RIM_X[w], 0.0, 0.0))
					if w % 2 == 0:
						lr_mm.set_instance_transform(lr_n, rt)
						lr_mm.set_instance_color(lr_n, stripe)
						lr_mm.set_instance_custom_data(lr_n, custom)
						lr_n += 1
					else:
						rr_mm.set_instance_transform(rr_n, rt)
						rr_mm.set_instance_color(rr_n, stripe)
						rr_mm.set_instance_custom_data(rr_n, custom)
						rr_n += 1
		elif native_parts:
			for w in 4: _pack[row+5+w] = null
		if show_rims:
			# Catch-up ticks can move the same hub several times before a
			# picture is submitted. Only the final local pose is displayed.
			for axle_side in 2:
				if car._wishbone_height[axle_side]!=car.wheel_nodes[axle_side].position.y:
					car.update_wishbones(axle_side)
			for k in 4:
				if native_parts:
					_pack[row+13+k] = car.wishbones[k].transform
					continue
				wb_mm.set_instance_transform(wb_n, pose * car.wishbones[k].transform)
				wb_n += 1
		if native_parts:
			row += STRIDE
			continue
		if show_lamp:
			if car.rear_lamp.material_override == car.lamp_on:
				lon_mm.set_instance_transform(lon_n, pose * car.rear_lamp.transform)
				lon_n += 1
			else:
				loff_mm.set_instance_transform(loff_n, pose * car.rear_lamp.transform)
				loff_n += 1
	if native_parts:
		if row<_pack.size(): _pack[row] = null
		ClassDB.class_call_static(&"FormulaWheels",&"pack_parts",_pack)
		var sizes: PackedFloat32Array = _pack[7]
		for i in 7:
			var count := int(sizes[i])
			if count>0: _all_batches[i].multimesh.buffer = _pack[i]
			_set_count(i,count)
		return
	_set_count(0, ft_n)
	_set_count(1, rt_n)
	_set_count(2, lr_n)
	_set_count(3, rr_n)
	_set_count(4, wb_n)
	_set_count(5, lon_n)
	_set_count(6, loff_n)
