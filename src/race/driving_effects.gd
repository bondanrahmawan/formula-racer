extends Node3D

# Skid marks where a tyre slides on the road, dust where a car runs over grass or curbs, and
# sparks and pieces of carbon from hard contact.
const Car := preload("res://src/car/car.gd")
# Combined slip above peak grip, where 1 is the peak, leaves a mark.
const MARK_SLIP := 1.15
const MARK_WIDTH := 0.30
const MARK_LIMIT := 3000
var marks := MultiMeshInstance3D.new()
var mark_count := 0
var next_mark := 0
# Last marked point per car and wheel; NAN.x means no mark is in progress.
var last_points := {}
# Ticks each wheel keeps marking after its slip drops, so a mark does not break into dashes.
var hold := {}
const MARK_HOLD := 4
var dust := {}
var spray := {}
# On a wet road the tyres leave no rubber and the grass throws no dust; the cars throw spray.
var wet := false
# Sparks and debris come from small pools used in turn; bursts counts every burst thrown.
const BURST_POOL := 6
var sparks: Array[CPUParticles3D] = []
var debris: Array[CPUParticles3D] = []
var next_burst := 0
var bursts := 0
var debris_bursts := 0

func _ready() -> void:
	for k in range(BURST_POOL):
		sparks.append(new_sparks())
		debris.append(new_debris())
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	# Lie flat: the quad faces +Y, with its length along Z.
	quad.orientation = PlaneMesh.FACE_Y
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.07,0.07,0.08)
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = paint
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = quad
	multi.instance_count = MARK_LIMIT
	multi.visible_instance_count = 0
	marks.multimesh = multi
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marks)

func clear() -> void:
	mark_count = 0
	next_mark = 0
	marks.multimesh.visible_instance_count = 0
	last_points.clear()
	hold.clear()
	for puff: CPUParticles3D in dust.values()+spray.values():
		puff.emitting = false
		puff.restart()
		puff.emitting = false

func new_sparks() -> CPUParticles3D:
	var flash := CPUParticles3D.new()
	flash.amount = 56
	flash.lifetime = 0.45
	flash.one_shot = true
	flash.explosiveness = 0.95
	flash.local_coords = false
	flash.emitting = false
	flash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flash.emission_sphere_radius = 0.25
	flash.spread = 70
	flash.initial_velocity_min = 4.0
	flash.initial_velocity_max = 12.0
	flash.gravity = Vector3(0,-12,0)
	flash.scale_amount_min = 0.5
	flash.scale_amount_max = 1.5
	var heat := Gradient.new()
	heat.set_color(0,Color(1.0,0.95,0.6,1.0))
	heat.set_color(1,Color(0.9,0.25,0.08,0.0))
	heat.add_point(0.4,Color(1.0,0.62,0.18,1.0))
	flash.color_ramp = heat
	var dot := QuadMesh.new()
	dot.size = Vector2(0.11,0.11)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.billboard_keep_scale = true
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot.material = look
	flash.mesh = dot
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)
	return flash

func new_debris() -> CPUParticles3D:
	var pieces := CPUParticles3D.new()
	pieces.amount = 12
	pieces.lifetime = 1.4
	pieces.one_shot = true
	pieces.explosiveness = 1.0
	pieces.local_coords = false
	pieces.emitting = false
	pieces.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	pieces.emission_sphere_radius = 0.3
	pieces.spread = 75
	pieces.initial_velocity_min = 3.0
	pieces.initial_velocity_max = 7.5
	pieces.gravity = Vector3(0,-9.8,0)
	pieces.angular_velocity_min = -540
	pieces.angular_velocity_max = 540
	pieces.scale_amount_min = 0.6
	pieces.scale_amount_max = 1.3
	var chip := BoxMesh.new()
	chip.size = Vector3(0.12,0.035,0.09)
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color("#1c2228")
	carbon.roughness = 0.5
	chip.material = carbon
	pieces.mesh = chip
	pieces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	flash.direction = aim
	flash.initial_velocity_max = lerpf(7.0,14.0,strength)
	flash.restart()
	flash.emitting = true
	bursts += 1
	if strength>=0.45:
		pieces.global_position = at
		pieces.direction = aim
		pieces.restart()
		pieces.emitting = true
		debris_bursts += 1

func add_mark(from: Vector3, to: Vector3, normal: Vector3, strength: float) -> void:
	var along := to-from
	var length := along.length()
	if length<0.05 or length>3.0: return
	var forward := along/length
	var side := normal.cross(forward).normalized()
	var up := forward.cross(side)
	var basis := Basis(side*MARK_WIDTH,up,forward*length)
	var place := Transform3D(basis,(from+to)*0.5+normal*0.018)
	marks.multimesh.set_instance_transform(next_mark,place)
	marks.multimesh.set_instance_color(next_mark,Color(1,1,1,clampf(0.4+strength*0.3,0.4,0.7)))
	next_mark = (next_mark+1)%MARK_LIMIT
	mark_count = mini(mark_count+1,MARK_LIMIT)
	marks.multimesh.visible_instance_count = mark_count

func spray_for(car: Car) -> CPUParticles3D:
	if spray.has(car): return spray[car]
	var cloud := new_puff()
	cloud.amount = 70
	cloud.lifetime = 0.8
	cloud.emission_box_extents = Vector3(0.9,0.15,0.2)
	cloud.direction = Vector3(0,0.35,-1)
	cloud.spread = 18
	cloud.initial_velocity_min = 3.0
	cloud.initial_velocity_max = 7.0
	cloud.gravity = Vector3(0,-2.0,0)
	cloud.scale_amount_min = 1.2
	cloud.scale_amount_max = 2.6
	add_child(cloud)
	spray[car] = cloud
	return cloud

func dust_for(car: Car) -> CPUParticles3D:
	if dust.has(car): return dust[car]
	var puff := new_puff()
	add_child(puff)
	dust[car] = puff
	return puff

func new_puff() -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.amount = 48
	puff.lifetime = 0.9
	puff.local_coords = false
	puff.emitting = false
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puff.emission_box_extents = Vector3(0.8,0.1,0.3)
	puff.direction = Vector3(0,1,0)
	puff.spread = 35
	puff.initial_velocity_min = 1.0
	puff.initial_velocity_max = 2.6
	puff.gravity = Vector3(0,-1.2,0)
	puff.damping_min = 1.5
	puff.damping_max = 2.5
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0,Color(1,1,1,0.55))
	fade.set_color(1,Color(1,1,1,0))
	puff.color_ramp = fade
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
	cloud.material = look
	puff.mesh = cloud
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puff

func update_car(car: Car,view := Vector3.INF) -> void:
	if not last_points.has(car):
		last_points[car] = [Vector3(NAN,0,0),Vector3(NAN,0,0),Vector3(NAN,0,0),Vector3(NAN,0,0)]
		hold[car] = [0,0,0,0]
	var points: Array = last_points[car]
	var held: Array = hold[car]
	var grass := 0
	var curb := 0
	var gravel := 0
	for i in range(4):
		var on_road: bool = car.visible and car.wheel_grounded[i] and car.wheel_surface[i]<2
		if car.wheel_grounded[i] and car.speed>4:
			if car.wheel_surface[i]==2: grass += 1
			elif car.wheel_surface[i]==3: gravel += 1
			elif car.wheel_surface[i]==1: curb += 1
		var point: Vector3 = car.wheel_contact[i]
		if car.wheel_slide[i]>MARK_SLIP and (car.speed>3 or absf(car.slip_ratios[i])>0.3): held[i] = MARK_HOLD
		elif held[i]>0: held[i] -= 1
		if on_road and held[i]>0 and not wet:
			var previous: Vector3 = points[i]
			if not is_nan(previous.x):
				add_mark(previous,point,car.wheel_normal[i],car.wheel_slide[i]-MARK_SLIP)
			points[i] = point
		else:
			points[i] = Vector3(NAN,0,0)
	var puff := dust_for(car)
	var stirring := car.visible and (gravel>0 or (not wet and (grass>0 or (curb>0 and car.speed>15))))
	if stirring:
		puff.global_position = car.global_transform*Vector3(0,0.1,-1.4)
		# Thicker dust at speed, and much lighter from curbs than from grass.
		# Gravel throws stones even in the rain.
		var tint := Color("#9a8a62") if grass>0 else Color("#cfc9bd")
		if gravel>0: tint = Color("#a8977a")
		tint.a = clampf(car.speed/30.0,0.3,1.0)*(1.0 if grass>0 or gravel>0 else 0.35)
		puff.color = tint
	puff.emitting = stirring
	var cloud := spray_for(car)
	var throwing := car.visible and wet and car.speed>10
	if throwing:
		cloud.global_position = car.global_transform*Vector3(0,0.35,-1.5)
		cloud.direction = car.global_transform.basis*Vector3(0,0.35,-1)
		var density := 0.50
		if view.is_finite():
			var offset := car.to_local(view)
			var overlap := (1.0-smoothstep(0.9,3.6,absf(offset.x)))*(1.0-smoothstep(2.5,5.0,absf(offset.y)))
			density += 0.44*overlap*smoothstep(1.0,6.0,-offset.z)*(1.0-smoothstep(20.0,55.0,-offset.z))
		cloud.color = Color(0.82,0.85,0.88,density*smoothstep(9.0,48.0,car.speed))
	cloud.emitting = throwing
