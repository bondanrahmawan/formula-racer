extends Node3D

# Skid marks where a tyre slides on the road, dust where a car runs over grass or curbs, and
# sparks and pieces of carbon from hard contact.
const Car := preload("res://src/car/car.gd")
# Combined slip above peak grip, where 1 is the peak, leaves a mark.
const MARK_SLIP := 1.15
const MARK_WIDTH := 0.30
const MARK_LIMIT := 3000
# One pool per square of the circuit that has marks. The oldest square is wiped only when every
# pool is in use, so this covers the squares a whole circuit crosses.
const MARK_POOLS := 64
const MARK_POOL_LIMIT := 500
const MARK_CELL := 220.0
var marks := Node3D.new()
var mark_pools: Array[MultiMeshInstance3D] = []
var mark_pool_cells: Array[Vector2i] = []
# The pool that holds each square's marks.
var mark_pool_at := {}
var mark_pool_counts := PackedInt32Array()
var mark_pool_next := PackedInt32Array()
var mark_pool_lru := PackedInt32Array()
var mark_clock := 0
var mark_count := 0
var next_mark := 0
# Last marked point per car and wheel; NAN.x means no mark is in progress.
var last_points := {}
# Ticks each wheel keeps marking after its slip drops, so a mark does not break into dashes.
var hold := {}
const MARK_HOLD := 4
var dust := {}
var spray := {}
var puff_mesh: QuadMesh
var puff_fade: GradientTexture1D
# Probe the centre skid under the floor only when suspension travel suggests contact.
var plank_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.DOWN,1)
# Sparks and debris come from small pools used in turn; bursts counts every burst thrown.
const BURST_POOL := 6
var sparks: Array[GPUParticles3D] = []
var debris: Array[GPUParticles3D] = []
var next_burst := 0
var bursts := 0
var debris_bursts := 0
var floor_spark_at := {}
var active_layer := 1
const CarPartsBatch := preload("res://src/race/car_parts_batch.gd")
var parts := CarPartsBatch.new()
var contacts := MultiMeshInstance3D.new()
var _floor_slots := PackedByteArray()
var native_shadows := false
var _shadow_pack := []

func build_contacts() -> void:
	var falloff := GradientTexture2D.new()
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(0.5,0.5)
	falloff.fill_to = Vector2(1,0.5)
	falloff.gradient = Gradient.new()
	falloff.gradient.offsets = PackedFloat32Array([0,0.27,0.62,1])
	falloff.gradient.colors = PackedColorArray([Color(0,0,0,0.78),Color(0,0,0,0.62),Color(0,0,0,0.16),Color.TRANSPARENT])
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = falloff
	ink.vertex_color_use_as_albedo = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2(0.68,0.86)
	quad.material = ink
	contacts.multimesh = MultiMesh.new()
	contacts.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	contacts.multimesh.mesh = quad
	contacts.multimesh.use_colors = true
	contacts.multimesh.instance_count = 22*5
	_floor_slots.resize(contacts.multimesh.instance_count)
	# Unknown until the first use. The same slot can switch between tyre and floor.
	_floor_slots.fill(2)
	native_shadows = not OS.has_feature("double") and Car.WheelLayout.available() and ClassDB.class_has_method(&"FormulaWheels",&"pack_shadows")
	if native_shadows:
		# Output followed by heading, four normals and four points per car.
		_shadow_pack.resize(1+9*22)
		var buffer := PackedFloat32Array()
		buffer.resize(contacts.multimesh.instance_count*16)
		_shadow_pack[0] = buffer
	contacts.multimesh.visible_instance_count = 0
	contacts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contacts.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(contacts)

func update_contacts(cars: Array[Car], eye: Vector3, remotes: Array = [], behind := Vector3.ZERO) -> void:
	var count := 0
	var row := 1
	var mesh := contacts.multimesh
	for index in range(cars.size()):
		var car := cars[index]
		if not car.visible or car.global_position.distance_squared_to(eye)>10000: continue
		var pose := car.get_global_transform_interpolated()
		# Even the floor quad and the outer tyre corners fit inside a 5 m sphere.
		if (pose.origin-eye).dot(behind)>5.0: continue
		var remote := index<remotes.size() and remotes[index]!=null
		var delta := pose.origin-car.global_position
		var centre := Vector3.ZERO
		var normal := Vector3.ZERO
		var start := count
		if native_shadows: _shadow_pack[row] = pose.basis.z
		for i in 4:
			if native_shadows: _shadow_pack[row+1+i] = null
			var up: Vector3
			var point: Vector3
			if remote:
				# Snapshots give hub positions and suspension travel, without contact normals.
				var hub := car.wheel_nodes[i].position
				if hub.y<=Car.MOUNTS[i].y-Car.SPRING_LENGTH+0.001: continue
				up = pose.basis.y
				point = pose*hub-up*Car.WHEEL_RADIUS
			else:
				if not car.wheel_grounded[i]: continue
				up = car.wheel_normal[i]
				point = car.wheel_contact[i]+delta
			if native_shadows:
				_shadow_pack[row+1+i] = up
				_shadow_pack[row+5+i] = point
				count += 1
				continue
			var right := up.cross(pose.basis.z).normalized()
			point += up*0.029
			centre += point
			normal += up
			mesh.set_instance_transform(count,Transform3D(Basis(right,up,right.cross(up)),point))
			if _floor_slots[count]!=0:
				mesh.set_instance_color(count,Color.WHITE)
				_floor_slots[count] = 0
			count += 1
		if native_shadows:
			row += 9
			if count-start==4: count += 1
			continue
		# Fit the floor shadow to the wheel plane and let it lift away on jumps.
		if count-start==4:
			var up := normal.normalized()
			var right := up.cross(pose.basis.z).normalized()
			var floor_basis := Basis(right*3.1,up,right.cross(up)*5.4)
			mesh.set_instance_transform(count,Transform3D(floor_basis,centre*0.25))
			if _floor_slots[count]!=1:
				mesh.set_instance_color(count,Color(1,1,1,0.54))
				_floor_slots[count] = 1
			count += 1
	if native_shadows and count>0:
		if row<_shadow_pack.size(): _shadow_pack[row] = null
		ClassDB.class_call_static(&"FormulaWheels",&"pack_shadows",_shadow_pack)
		mesh.buffer = _shadow_pack[0]
	if mesh.visible_instance_count!=count: mesh.visible_instance_count = count

func set_active_layer(layer: int) -> void:
	active_layer = layer
	parts.set_active_layer(layer)
	contacts.layers = layer
	for mmi: MultiMeshInstance3D in mark_pools: mmi.layers = layer
	for node: GPUParticles3D in sparks: node.layers = layer
	for node: GPUParticles3D in debris: node.layers = layer
	for node: GPUParticles3D in dust.values(): node.layers = layer
	for node: GPUParticles3D in spray.values(): node.layers = layer

func _ready() -> void:
	add_child(parts)
	build_contacts()
	for k in range(BURST_POOL):
		sparks.append(new_sparks())
		debris.append(new_debris())
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	# Lie flat: the quad faces +Y, with its length along Z.
	quad.orientation = PlaneMesh.FACE_Y
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.07,0.07,0.08)
	paint.albedo_texture = skid_texture()
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_BACK
	quad.material = paint
	marks.name = "SkidMarks"
	add_child(marks)
	mark_pool_counts.resize(MARK_POOLS)
	mark_pool_next.resize(MARK_POOLS)
	mark_pool_lru.resize(MARK_POOLS)
	for p in range(MARK_POOLS):
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = quad
		multi.instance_count = MARK_POOL_LIMIT
		multi.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = multi
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 260.0
		mmi.visibility_range_end_margin = 20.0
		mmi.visible = false
		marks.add_child(mmi)
		mark_pools.append(mmi)
		mark_pool_cells.append(Vector2i(2147483647,2147483647))
		mark_pool_counts[p] = 0
		mark_pool_next[p] = 0
		mark_pool_lru[p] = 0

func clear() -> void:
	parts.clear()
	contacts.multimesh.visible_instance_count = 0
	mark_count = 0
	next_mark = 0
	mark_clock = 0
	mark_pool_at.clear()
	for p in range(MARK_POOLS):
		mark_pools[p].visible = false
		mark_pools[p].multimesh.visible_instance_count = 0
		mark_pool_cells[p] = Vector2i(2147483647,2147483647)
		mark_pool_counts[p] = 0
		mark_pool_next[p] = 0
		mark_pool_lru[p] = 0
	last_points.clear()
	hold.clear()
	floor_spark_at.clear()
	dust_until.clear()
	spray_until.clear()
	for puff: GPUParticles3D in dust.values()+spray.values():
		puff.emitting = false
		puff.restart()
		puff.emitting = false
		puff.visible = false

# Particles simulated on the graphics card: the CPU only passes on the emitter's place and
# settings each frame. They stay where they were thrown (world space), so the box the renderer
# culls them by reaches reach metres from the emitter all round, past the farthest particle.
static func emitter(amount: int, lifetime: float, reach: Vector3) -> GPUParticles3D:
	var node := GPUParticles3D.new()
	node.amount = amount
	node.lifetime = lifetime
	node.local_coords = false
	# Step every frame, as the CPU particles did (GPU particles default to 30 steps a second).
	node.fixed_fps = 0
	node.emitting = false
	node.visibility_aabb = AABB(-reach,reach*2.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.process_material = ParticleProcessMaterial.new()
	return node

# The emitter's motion settings: direction, speed, colour. Each emitter has its own.
static func motion(node: GPUParticles3D) -> ParticleProcessMaterial:
	return node.process_material as ParticleProcessMaterial

static func ramp_texture(gradient: Gradient) -> GradientTexture1D:
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	return texture

# Soft-edged tyre track texture: opaque across the tread centre, feathered at both shoulders.
static func skid_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0,Color(1,1,1,0.0))
	grad.set_color(1,Color(1,1,1,0.0))
	grad.add_point(0.22,Color(1,1,1,0.92))
	grad.add_point(0.78,Color(1,1,1,0.92))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0,0.5)
	tex.fill_to = Vector2(1.0,0.5)
	tex.width = 32
	tex.height = 8
	return tex

# Soft glowing core texture for sparks so they bloom smoothly rather than rendering as hard squares.
static func spark_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0,Color(1,1,1,1.0))
	grad.set_color(1,Color(1,0.6,0.2,0.0))
	grad.add_point(0.35,Color(1,0.92,0.65,0.85))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5,0.5)
	tex.fill_to = Vector2(1.0,0.5)
	tex.width = 32
	tex.height = 32
	return tex

var spark_mesh: QuadMesh
var spark_ramp: GradientTexture1D
var debris_mesh: BoxMesh
var dust_until := {}
var spray_until := {}

func new_sparks() -> GPUParticles3D:
	var flash := emitter(56,0.45,Vector3(12,12,12))
	flash.one_shot = true
	flash.explosiveness = 0.95
	var throw := motion(flash)
	throw.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	throw.emission_sphere_radius = 0.25
	throw.spread = 70
	throw.initial_velocity_min = 4.0
	throw.initial_velocity_max = 12.0
	throw.gravity = Vector3(0,-12,0)
	throw.scale_min = 0.5
	throw.scale_max = 1.5
	if spark_ramp==null:
		var heat := Gradient.new()
		heat.set_color(0,Color(2.4,2.0,1.0,1.0))
		heat.set_color(1,Color(0.95,0.22,0.05,0.0))
		heat.add_point(0.4,Color(2.0,0.88,0.24,1.0))
		spark_ramp = ramp_texture(heat)
	throw.color_ramp = spark_ramp
	if spark_mesh==null:
		spark_mesh = QuadMesh.new()
		spark_mesh.size = Vector2(0.16,0.16)
		var look := StandardMaterial3D.new()
		look.albedo_texture = spark_texture()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		look.billboard_keep_scale = true
		look.vertex_color_use_as_albedo = true
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		spark_mesh.material = look
	flash.draw_pass_1 = spark_mesh
	add_child(flash)
	return flash

func new_debris() -> GPUParticles3D:
	var pieces := emitter(12,1.4,Vector3(16,16,16))
	pieces.one_shot = true
	pieces.explosiveness = 1.0
	var throw := motion(pieces)
	throw.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	throw.emission_sphere_radius = 0.3
	throw.spread = 75
	throw.initial_velocity_min = 3.0
	throw.initial_velocity_max = 7.5
	throw.gravity = Vector3(0,-9.8,0)
	throw.angular_velocity_min = -540
	throw.angular_velocity_max = 540
	throw.scale_min = 0.6
	throw.scale_max = 1.3
	if debris_mesh==null:
		debris_mesh = BoxMesh.new()
		debris_mesh.size = Vector3(0.12,0.035,0.09)
		var carbon := StandardMaterial3D.new()
		carbon.albedo_color = Color("#1c2228")
		carbon.roughness = 0.5
		debris_mesh.material = carbon
	pieces.draw_pass_1 = debris_mesh
	add_child(pieces)
	return pieces

# Sparks fly from a contact point, thrown along the direction of travel; strength runs from
# 0 to 1, and from 0.45 up pieces of carbon fly off as well.
func burst(at: Vector3, travel: Vector3, strength: float) -> void:
	var flash := sparks[next_burst]
	var pieces := debris[next_burst]
	next_burst = (next_burst+1)%BURST_POOL
	var aim := (travel.normalized()*0.7+Vector3.UP).normalized()
	flash.global_position = at
	motion(flash).direction = aim
	motion(flash).initial_velocity_max = lerpf(7.0,14.0,strength)
	flash.restart()
	flash.emitting = true
	bursts += 1
	if strength>=0.45:
		pieces.global_position = at
		motion(pieces).direction = aim
		pieces.restart()
		pieces.emitting = true
		debris_bursts += 1

# Light titanium plank sparks when bottoming over a high-speed kerb (does not count as a contact hit).
func floor_sparks(at: Vector3, travel: Vector3) -> void:
	var flash := sparks[next_burst]
	next_burst = (next_burst+1)%BURST_POOL
	var back := (-travel.normalized()*0.85+Vector3.UP*0.35).normalized()
	flash.global_position = at
	motion(flash).direction = back
	motion(flash).initial_velocity_max = 9.0
	flash.restart()
	flash.emitting = true

func _mark_pool_for(pos: Vector3) -> int:
	var cell := Vector2i(floori(pos.x/MARK_CELL),floori(pos.z/MARK_CELL))
	mark_clock += 1
	var found: int = mark_pool_at.get(cell,-1)
	if found>=0:
		mark_pool_lru[found] = mark_clock
		return found
	var oldest := 0
	for p in range(1,MARK_POOLS):
		if mark_pool_lru[p]<mark_pool_lru[oldest]: oldest = p
	mark_pool_at.erase(mark_pool_cells[oldest])
	mark_pool_at[cell] = oldest
	mark_pool_cells[oldest] = cell
	mark_pool_counts[oldest] = 0
	mark_pool_next[oldest] = 0
	mark_pool_lru[oldest] = mark_clock
	var mmi := mark_pools[oldest]
	mmi.position = Vector3((cell.x+0.5)*MARK_CELL,pos.y,(cell.y+0.5)*MARK_CELL)
	mmi.multimesh.visible_instance_count = 0
	mmi.visible = true
	return oldest

func add_mark(from: Vector3, to: Vector3, normal: Vector3, strength: float) -> void:
	var along := to-from
	var length := along.length()
	if length<0.05 or length>3.0: return
	var forward := along/length
	var side := normal.cross(forward).normalized()
	var up := forward.cross(side)
	var basis := Basis(side*MARK_WIDTH,up,forward*length)
	var world_pos := (from+to)*0.5+normal*0.018
	var p := _mark_pool_for(world_pos)
	var mmi := mark_pools[p]
	var place := Transform3D(basis,world_pos-mmi.position)
	var slot := mark_pool_next[p]
	mmi.multimesh.set_instance_transform(slot,place)
	mmi.multimesh.set_instance_color(slot,Color(1,1,1,clampf(0.4+strength*0.3,0.4,0.7)))
	mark_pool_next[p] = (slot+1)%MARK_POOL_LIMIT
	mark_pool_counts[p] = mini(mark_pool_counts[p]+1,MARK_POOL_LIMIT)
	mmi.multimesh.visible_instance_count = mark_pool_counts[p]
	next_mark = (next_mark+1)%MARK_LIMIT
	mark_count = mini(mark_count+1,MARK_LIMIT)

func spray_for(car: Car) -> GPUParticles3D:
	if spray.has(car): return spray[car]
	var cloud := new_puff(70,0.8)
	var throw := motion(cloud)
	throw.emission_box_extents = Vector3(0.9,0.15,0.2)
	throw.direction = Vector3(0,0.35,-1)
	throw.spread = 18
	throw.initial_velocity_min = 3.0
	throw.initial_velocity_max = 7.0
	throw.gravity = Vector3(0,-2.0,0)
	throw.scale_min = 1.2
	throw.scale_max = 2.6
	cloud.layers = active_layer
	add_child(cloud)
	spray[car] = cloud
	return cloud

func dust_for(car: Car) -> GPUParticles3D:
	if dust.has(car): return dust[car]
	var puff := new_puff(48,0.9)
	puff.layers = active_layer
	add_child(puff)
	dust[car] = puff
	return puff

# Dust and spray follow a car, with a tight culling box around the emitter.
func new_puff(amount: int, lifetime: float) -> GPUParticles3D:
	var puff := emitter(amount,lifetime,Vector3(24,9,24))
	var throw := motion(puff)
	throw.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	throw.emission_box_extents = Vector3(0.8,0.1,0.3)
	throw.direction = Vector3(0,1,0)
	throw.spread = 35
	throw.initial_velocity_min = 1.0
	throw.initial_velocity_max = 2.6
	throw.gravity = Vector3(0,-1.2,0)
	throw.damping_min = 1.5
	throw.damping_max = 2.5
	throw.scale_min = 0.6
	throw.scale_max = 1.4
	if puff_mesh==null:
		var fade := Gradient.new()
		fade.set_color(0,Color(1,1,1,0.55))
		fade.set_color(1,Color(1,1,1,0))
		puff_fade = ramp_texture(fade)
		puff_mesh = make_puff_mesh()
	throw.color_ramp = puff_fade
	puff.draw_pass_1 = puff_mesh
	return puff

static func make_puff_mesh() -> QuadMesh:
	var cloud := QuadMesh.new()
	cloud.size = Vector2(1.1,1.1)
	# A soft round puff: opaque centre fading to clear at the edge.
	var soft := Gradient.new()
	soft.set_color(0,Color(1,1,1,0.8))
	soft.set_color(1,Color(1,1,1,0))
	var sprite := GradientTexture2D.new()
	sprite.gradient = soft
	sprite.fill = GradientTexture2D.FILL_RADIAL
	sprite.fill_from = Vector2(0.5,0.5)
	sprite.fill_to = Vector2(1.0,0.5)
	sprite.width = 64
	sprite.height = 64
	var look := StandardMaterial3D.new()
	look.albedo_texture = sprite
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.billboard_keep_scale = true
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Puffs thin out within a few metres of the camera, so the player's own spray and dust do
	# not sheet across the middle of the view.
	look.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	look.distance_fade_min_distance = 2.0
	look.distance_fade_max_distance = 9.0
	cloud.material = look
	return cloud

func plank_contact(car: Car) -> Vector3:
	var pose := car.global_transform
	plank_ray.from = pose*Vector3(0,0.32,-1.0)
	plank_ray.to = pose*Vector3(0,0.08,-1.0)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(plank_ray)
	return Vector3.INF if hit.is_empty() else hit.position

func update_car(car: Car,view := Vector3.INF, remote := false, distance_sq := -1.0, now_ms := -1) -> void:
	if not last_points.has(car):
		last_points[car] = [Vector3(NAN,0,0),Vector3(NAN,0,0),Vector3(NAN,0,0),Vector3(NAN,0,0)]
		hold[car] = [0,0,0,0]
	var points: Array = last_points[car]
	var held: Array = hold[car]
	var grass := 0
	var curb := 0
	var gravel := 0
	var water := 0.0
	var smoke_wheel := -1
	var compressed := false
	var shown := car.visible
	var braking := car.brake_pedal>0.05
	var spray_remote := remote and shown and car.wetness>0.04
	var local_contact := not remote and shown
	var d2 := (distance_sq if distance_sq>=0.0 else car.global_position.distance_squared_to(view)) if view.is_finite() else 0.0
	var far_marks := view.is_finite() and not car.player_audio and d2>260.0*260.0
	var far_from_view := view.is_finite() and not car.player_audio and d2>220.0*220.0
	if far_marks:
		# No marks or particles at this range. Break the trail, retain the
		# original hold counters and stop any emitter left from the near view.
		for i in 4:
			if not is_nan(points[i].x): points[i] = Vector3(NAN,0,0)
		if dust.has(car):
			var puff := dust_for(car)
			if puff.visible: puff.visible = false
			if puff.emitting: puff.emitting = false
		if spray.has(car):
			var cloud := spray_for(car)
			if cloud.visible: cloud.visible = false
			if cloud.emitting: cloud.emitting = false
		return
	for i in range(4):
		# Remote snapshots carry wheel height but no contact or surface data.
		if spray_remote:
			var wheel := car.wheel_nodes[i].position
			if wheel.y>Car.MOUNTS[i].y-Car.SPRING_LENGTH+0.001:
				var offset := car.global_basis*wheel
				var lane := car.lane+offset.dot(car.road_right)
				var depth := car.water_at(lane)
				if car.surface_map!=null and absf(lane)<=car.road_half_width:
					var station := car.wheel_station(offset)
					depth = Car.Evolution.water(car.surface_map.sample_at(station,lane,true),depth,car.wetness,car.surface_map.sampled_residue.g)
				water += 0.25*depth
		var on_road: bool = local_contact and car.wheel_grounded[i] and car.wheel_surface[i]<2
		var locked := braking and on_road and car.locked_wheel(i)
		if on_road:
			water += car.wheel_water[i]*0.25
			if car.spring[i]<=0.09: compressed = true
			if locked and car.speed>18.0 and car.wheel_water[i]<0.25: smoke_wheel = i
		if not remote and car.wheel_grounded[i] and car.speed>4:
			if car.wheel_surface[i]==2: grass += 1
			elif car.wheel_surface[i]==3: gravel += 1
			elif car.wheel_surface[i]==1: curb += 1
		if locked or (car.wheel_slide[i]>MARK_SLIP and (car.speed>3 or absf(car.slip_ratios[i])>0.3)): held[i] = MARK_HOLD
		elif held[i]>0: held[i] -= 1
		if on_road and held[i]>0 and car.wheel_water[i]<0.25:
			var point: Vector3 = car.wheel_contact[i]
			var previous: Vector3 = points[i]
			if not is_nan(previous.x):
				add_mark(previous,point,car.wheel_normal[i],1.0 if locked else car.wheel_slide[i]-MARK_SLIP)
			points[i] = point
		elif not is_nan(points[i].x):
			points[i] = Vector3(NAN,0,0)
	if now_ms<0: now_ms = Time.get_ticks_msec()
	if car.visible and not far_from_view and compressed and car.speed>44.0:
		if now_ms-int(floor_spark_at.get(car,-400))>380:
			var contact := plank_contact(car)
			if contact.is_finite():
				floor_spark_at[car] = now_ms
				car.floor_struck_ms = now_ms
				floor_sparks(contact,car.linear_velocity)
			else:
				floor_spark_at[car] = now_ms-260
	var stirring := car.visible and not far_from_view and (gravel>0 or smoke_wheel>=0 or (car.wetness<0.3 and (grass>0 or (curb>0 and car.speed>15))))
	if stirring or dust.has(car):
		var puff := dust_for(car)
		if stirring:
			if not puff.visible: puff.visible = true
			dust_until[car] = now_ms+int(puff.lifetime*1000.0)+100
			if smoke_wheel>=0 and grass==0 and gravel==0:
				puff.global_position = car.wheel_contact[smoke_wheel]+car.wheel_normal[smoke_wheel]*0.08
				motion(puff).color = Color(0.86,0.87,0.90,clampf(car.speed/42.0,0.32,0.72))
			else:
				puff.global_position = car.global_transform*Vector3(0,0.1,-1.85)
				# Thicker dust at speed, and much lighter from curbs than from grass.
				# Gravel throws stones even in the rain.
				var tint := Color("#9a8a62") if grass>0 else Color("#cfc9bd")
				if gravel>0: tint = Color("#a8977a")
				tint.a = clampf(car.speed/30.0,0.3,1.0)*(1.0 if grass>0 or gravel>0 else 0.35)
				motion(puff).color = tint
		elif puff.visible and (far_from_view or now_ms>int(dust_until.get(car,0))):
			puff.visible = false
		if puff.emitting!=stirring: puff.emitting = stirring
	var throwing := car.visible and not far_from_view and water>0.04 and car.speed>10
	if throwing or spray.has(car):
		var cloud := spray_for(car)
		if throwing:
			if not cloud.visible: cloud.visible = true
			spray_until[car] = now_ms+int(cloud.lifetime*1000.0)+100
			var pose := car.global_transform
			var material := motion(cloud)
			# High enough that the puffs do not cut a hard line into the road.
			cloud.global_position = pose*Vector3(0,0.6,-1.95)
			material.direction = pose.basis*Vector3(0,0.35,-1)
			var density := 0.50
			if view.is_finite():
				var offset := car.to_local(view)
				var overlap := (1.0-smoothstep(0.9,3.6,absf(offset.x)))*(1.0-smoothstep(2.5,5.0,absf(offset.y)))
				density += 0.44*overlap*smoothstep(1.0,6.0,-offset.z)*(1.0-smoothstep(20.0,55.0,-offset.z))
			var tint := Color(0.82,0.85,0.88,density*smoothstep(9.0,48.0,car.speed)*smoothstep(0.04,0.65,water))
			if material.color!=tint: material.color = tint
		elif cloud.visible and (far_from_view or now_ms>int(spray_until.get(car,0))):
			cloud.visible = false
		if cloud.emitting!=throwing: cloud.emitting = throwing
