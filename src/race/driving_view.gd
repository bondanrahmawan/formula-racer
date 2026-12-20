extends RefCounted

enum Mount { CHASE, NOSE, COCKPIT, T_CAM }

# Car space, +Z forward. The cockpit near plane clears the visor behind the halo.
const EYES := [Vector3.ZERO,Vector3(0,0.72,1.12),Vector3(0,0.91,0.073),Vector3(0,1.265,-0.31)]
const PITCH := [0.0,0.045,0.075,0.24]

static func onboard(camera: Camera3D, pose: Transform3D, mount: int, lean := Vector3.ZERO, shake := Vector3.ZERO) -> void:
	camera.near = 0.185 if mount==Mount.COCKPIT else 0.05
	var eye: Vector3 = EYES[mount]+lean
	# Bound the displacement even on heavy impacts so the lens stays outside the body.
	eye += Vector3(-shake.x,shake.y,clampf(-shake.z,-0.012,0.012)).limit_length(0.032)
	camera.global_position = pose*eye
	camera.look_at(camera.global_position+pose.basis.z-pose.basis.y*PITCH[mount],pose.basis.y)

static func chase(camera: Camera3D, origin: Vector3, forward: Vector3, up: Vector3) -> void:
	camera.near = 0.35
	camera.global_position = origin-forward*7.6+up*3.1
	camera.look_at(origin+forward*10.0+up*0.75,up)
