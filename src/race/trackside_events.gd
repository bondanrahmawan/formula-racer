extends Node3D

const Sound := preload("res://src/car/motor_sound.gd")
var crew := Node3D.new()
var mechanics: Array[Node3D] = []
var guns: Array[AudioStreamPlayer3D] = []
var signal_lamp: MeshInstance3D
var red := StandardMaterial3D.new()
var green := StandardMaterial3D.new()
var flag := Node3D.new()
var deployed := 0.0
var previous_service := 0.0

func box(parent: Node3D,at: Vector3,size: Vector3,color: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	piece.mesh = mesh
	piece.position = at
	parent.add_child(piece)
	return piece

func _ready() -> void:
	add_child(crew)
	var sound := wheel_gun()
	for i in range(4):
		var mechanic := Node3D.new()
		crew.add_child(mechanic)
		box(mechanic,Vector3(0,0.25,0),Vector3(0.40,0.5,0.42),Color("#293440"))
		box(mechanic,Vector3(0,0.66,0),Vector3(0.47,0.45,0.40),Color("#cc9637"))
		box(mechanic,Vector3(0,1.03,0),Vector3(0.29,0.31,0.31),Color("#f1dfc1"))
		var gun := AudioStreamPlayer3D.new()
		gun.stream = sound
		gun.position.y = 0.32
		mechanic.add_child(gun)
		guns.append(gun)
		mechanics.append(mechanic)
	box(crew,Vector3(2.05,1.0,-3.1),Vector3(0.10,2.0,0.10),Color("#474f54"))
	signal_lamp = box(crew,Vector3(2.05,2.06,-3.1),Vector3(0.49,0.36,0.35),Color.WHITE)
	for mat in [red,green]: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color("#ff352b")
	green.albedo_color = Color("#39ee87")
	add_child(flag)
	box(flag,Vector3(0,1.7,0),Vector3(0.09,3.4,0.09),Color("#b9b5a6"))
	for x in range(6):
		for y in range(4):
			box(flag,Vector3(0.14+x*0.28,2.48+y*0.27,0.10*sin(x*1.4)),Vector3(0.29,0.275,0.12),Color.WHITE if (x+y)%2==0 else Color("#15181c"))
	reset()

func wheel_gun() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(roundi(Sound.RATE*0.27)*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for i in range(data.size()/2):
		var t := float(i)/Sound.RATE
		var pulse := exp(-fmod(t,0.028)*130)
		var envelope := minf(t*200,1.0)*minf((0.27-t)*45,1.0)
		var sample := pulse*(rng.randf_range(-0.5,0.5)+0.28*sin(TAU*680*t))
		data.encode_s16(i*2,roundi(26000*envelope*sample))
	return Sound.clip_from(data,false)

func reset() -> void:
	crew.hide()
	flag.hide()
	deployed = 0.0
	previous_service = 0.0
	for gun in guns: gun.stop()

func service(track,car,phase: int,time_left: float,duration: float,dt: float,gain: float) -> void:
	var s: float = track.LINE+track.pit_from+track.pit_box_at(0)
	var gap: float = track.pit_box_at(0)-track.pit_approach(car.s)
	crew.visible = phase>0 and absf(gap)<22.0
	if not crew.visible:
		deployed = 0.0
		previous_service = 0.0
		return
	var outward: Vector3 = track.across(s)*track.pit_side
	crew.transform = Transform3D(Basis(outward,Vector3.UP,outward.cross(Vector3.UP)),track.road(s,track.PIT_BOX*track.pit_side))
	deployed = move_toward(deployed,1.0 if phase==2 else 0.0,dt*3)
	var lamp := green if phase==3 else red
	if signal_lamp.material_override!=lamp: signal_lamp.material_override = lamp
	var progress := duration-time_left if phase==2 else 0.0
	for i in range(4):
		var side := -1.0 if i%2==0 else 1.0
		var axle := -1.20 if i<2 else 1.25
		var waiting := Vector3(2.6,0,axle*1.55)
		if phase==1: waiting.x += smoothstep(3.0,18.0,gap)*1.25
		var wheel := crew.to_local(car.global_transform*Vector3(-side*1.18,0, -axle))
		mechanics[i].position = waiting.lerp(Vector3(wheel.x,0,wheel.z),deployed)
		var cue := 0.40+i*0.12
		if phase==2 and ((previous_service<cue and progress>=cue) or (previous_service<cue+1.22 and progress>=cue+1.22)):
			guns[i].volume_db = linear_to_db(maxf(gain*0.65,0.00001))
			guns[i].play()
	previous_service = progress
