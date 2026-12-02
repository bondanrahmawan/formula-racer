extends Node3D

# Skid marks where a tyre slides on the road, and dust where a car runs over grass or curbs.
const Car := preload("res://car.gd")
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

func _ready() -> void:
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
	for puff: CPUParticles3D in dust.values():
		puff.emitting = false
		puff.restart()
		puff.emitting = false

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

func dust_for(car: Car) -> CPUParticles3D:
	if dust.has(car): return dust[car]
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
	add_child(puff)
	dust[car] = puff
	return puff

func update_car(car: Car) -> void:
	if not last_points.has(car):
		last_points[car] = [Vector3(NAN,0,0),Vector3(NAN,0,0),Vector3(NAN,0,0),Vector3(NAN,0,0)]
		hold[car] = [0,0,0,0]
	var points: Array = last_points[car]
	var held: Array = hold[car]
	var grass := 0
	var curb := 0
	for i in range(4):
		var on_road: bool = car.visible and car.wheel_grounded[i] and car.wheel_surface[i]<2
		if car.wheel_grounded[i] and car.speed>4:
			if car.wheel_surface[i]==2: grass += 1
			elif car.wheel_surface[i]==1: curb += 1
		var point: Vector3 = car.wheel_contact[i]
		if car.wheel_slide[i]>MARK_SLIP and (car.speed>3 or absf(car.slip_ratios[i])>0.3): held[i] = MARK_HOLD
		elif held[i]>0: held[i] -= 1
		if on_road and held[i]>0:
			var previous: Vector3 = points[i]
			if not is_nan(previous.x):
				add_mark(previous,point,car.wheel_normal[i],car.wheel_slide[i]-MARK_SLIP)
			points[i] = point
		else:
			points[i] = Vector3(NAN,0,0)
	var puff := dust_for(car)
	var stirring := car.visible and (grass>0 or (curb>0 and car.speed>15))
	if stirring:
		puff.global_position = car.global_transform*Vector3(0,0.1,-1.4)
		# Thicker dust at speed, and much lighter from curbs than from grass.
		var tint := Color("#9a8a62") if grass>0 else Color("#cfc9bd")
		tint.a = clampf(car.speed/30.0,0.3,1.0)*(1.0 if grass>0 else 0.35)
		puff.color = tint
	puff.emitting = stirring
