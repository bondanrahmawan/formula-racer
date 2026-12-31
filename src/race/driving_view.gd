extends RefCounted

enum Mount { CHASE, NOSE, COCKPIT, T_CAM }

# Car space, +Z forward. The cockpit near plane clears the visor behind the halo.
const EYES := [Vector3.ZERO,Vector3(0,0.74,1.42),Vector3(0,0.835,0.047),Vector3(0,1.19,-0.31)]
const PITCH := [0.0,0.045,0.106,0.24]

# Both mirror inserts share one short-range rear camera. Only the active
# onboard camera requests frames, including when following a replay.
class Mirrors extends MeshInstance3D:
	const Body := preload("res://src/car/car_body.gd")
	var viewport := SubViewport.new()
	var rear := Camera3D.new()
	var next_refresh := 0

	func _ready() -> void:
		viewport.size = Vector2i(384,88)
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		viewport.msaa_3d = Viewport.MSAA_DISABLED
		viewport.positional_shadow_atlas_size = 0
		viewport.disable_3d = false
		add_child(viewport)
		# The race and replay cameras already supply an interpolated pose.
		rear.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		viewport.add_child(rear)
		rear.current = true
		rear.near = 2.50
		rear.far = 115.0
		rear.fov = 27
		rear.cull_mask = get_parent().cull_mask
		var glass := StandardMaterial3D.new()
		glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glass.albedo_texture = viewport.get_texture()
		glass.albedo_color = Color("#d7e6ee")
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(glass)
		for side: float in [-1,1]:
			var centre := Body.MIRROR*Vector3(side,1,1)
			for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				st.set_uv(Vector2(0.5+side*(corner.x*0.52-0.02),corner.y))
				st.add_vertex(centre+Vector3((corner.x-0.5)*0.154*side,(0.5-corner.y)*0.058,-0.001))
		mesh = st.commit()
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func follow(pose: Transform3D) -> void:
		global_transform = pose
		var now := Time.get_ticks_msec()
		if not visible or now>=next_refresh:
			rear.global_transform = pose.translated_local(Vector3(0,1.0,0))
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			next_refresh = now+40
		visible = true

static func hide_mirrors(camera: Camera3D) -> void:
	var mirrors := camera.get_node_or_null("Mirrors")
	if mirrors: mirrors.hide()

static func onboard(camera: Camera3D, pose: Transform3D, mount: int, lean := Vector3.ZERO, shake := Vector3.ZERO) -> void:
	camera.near = 0.194 if mount==Mount.COCKPIT else 0.05
	var eye: Vector3 = EYES[mount]+lean
	# Bound the displacement even on heavy impacts so the lens stays outside the body.
	eye += Vector3(-shake.x,shake.y,clampf(-shake.z,-0.012,0.012)).limit_length(0.032)
	camera.global_position = pose*eye
	camera.look_at(camera.global_position+pose.basis.z-pose.basis.y*PITCH[mount],pose.basis.y)

	if mount==Mount.COCKPIT and DisplayServer.get_name()!="headless":
		var mirrors := camera.get_node_or_null("Mirrors") as Mirrors
		if mirrors==null:
			mirrors = Mirrors.new()
			mirrors.name = "Mirrors"
			camera.add_child(mirrors)
		mirrors.follow(pose.translated_local(Vector3.UP*lean.y))
	else:
		hide_mirrors(camera)

static func chase(camera: Camera3D, origin: Vector3, forward: Vector3, up: Vector3) -> void:
	hide_mirrors(camera)
	camera.near = 0.35
	camera.global_position = origin-forward*7.6+up*3.1
	camera.look_at(origin+forward*10.0+up*0.75,up)
