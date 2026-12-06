extends Node

# The last WINDOW seconds of a session, replayed from the pause menu through trackside TV
# cameras. Every car's pose and lap station is kept RATE times a second while the session runs.
# A replay moves the cars themselves while the game is paused, then puts each back exactly as
# it was, so the race carries on unchanged. A camera stands every CAMERA_SPACING metres beside
# the road, on alternate sides; the replay follows the player's car from the camera it is coming
# up to, zooming to keep it a steady size, and moves on once the car has passed.

signal finished
const RATE := 30.0
const WINDOW := 30.0
const CAMERA_SPACING := 170.0
const CAMERA_HEIGHT := 6.5
# Cut to the next camera once the car is this far past the current one.
const PASSED := 50.0
# The followed car fills about this many metres of the picture across.
const FRAMING := 14.0

var frames: Array[Dictionary] = []
var since := 0.0
var playing := false
var clock := 0.0
var cars: Array = []
var track
var camera := Camera3D.new()
var before_camera: Camera3D
var live: Array[Transform3D] = []
var live_shown: Array[bool] = []
var current_camera := -1
var label := Label.new()
var layer := CanvasLayer.new()

func _ready() -> void:
	name = "Replay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.far = 4000.0
	add_child(camera)
	layer.layer = 20
	layer.visible = false
	add_child(layer)
	label.text = "REPLAY"
	label.position = Vector2(36,28)
	label.add_theme_font_size_override("font_size",34)
	label.add_theme_color_override("font_color",Color("#f2c230"))
	label.add_theme_color_override("font_outline_color",Color("#10181c"))
	label.add_theme_constant_override("outline_size",8)
	layer.add_child(label)

func clear() -> void:
	frames.clear()
	since = 0.0

func has_frames() -> bool:
	return frames.size()>=RATE*2.0

# Called every physics tick of a running session with its cars.
func record(running_cars: Array, dt: float) -> void:
	since += dt
	if since<1.0/RATE: return
	since -= 1.0/RATE
	var poses: Array[Transform3D] = []
	var stations := PackedFloat32Array()
	var shown: Array[bool] = []
	for car in running_cars:
		poses.append(car.global_transform)
		stations.append(car.s)
		shown.append(car.visible)
	frames.append({"poses":poses,"stations":stations,"shown":shown})
	if frames.size()>WINDOW*RATE: frames.pop_front()

# Replays the kept seconds on track with these cars, with the game paused.
func play(on_track, with_cars: Array) -> void:
	if not has_frames(): return
	track = on_track
	cars = with_cars
	live.clear()
	live_shown.clear()
	for car in cars:
		live.append(car.global_transform)
		live_shown.append(car.visible)
	before_camera = get_viewport().get_camera_3d()
	camera.current = true
	current_camera = -1
	clock = 0.0
	playing = true
	layer.visible = true
	show_frame(0.0)

func stop() -> void:
	if not playing: return
	playing = false
	layer.visible = false
	for i in range(cars.size()):
		cars[i].global_transform = live[i]
		cars[i].visible = live_shown[i]
		cars[i].reset_physics_interpolation()
	if is_instance_valid(before_camera): before_camera.current = true
	finished.emit()

func _process(dt: float) -> void:
	if not playing: return
	clock += dt
	if clock*RATE>=frames.size()-1:
		stop()
		return
	label.modulate.a = 0.55+0.45*cos(clock*TAU*0.8)
	show_frame(clock)

func _unhandled_input(event: InputEvent) -> void:
	if not playing: return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START):
		get_viewport().set_input_as_handled()
		stop()

# Puts every car where it was t seconds into the kept window, blending between kept frames.
func show_frame(t: float) -> void:
	var k := mini(floori(t*RATE),frames.size()-2)
	var share := clampf(t*RATE-k,0.0,1.0)
	var a: Dictionary = frames[k]
	var b: Dictionary = frames[k+1]
	for i in range(mini(cars.size(),a.poses.size())):
		var from: Transform3D = a.poses[i]
		var to: Transform3D = b.poses[i]
		cars[i].global_transform = from.interpolate_with(to,share)
		cars[i].visible = a.shown[i]
		cars[i].reset_physics_interpolation()
	var s: float = lerpf(a.stations[0],b.stations[0],share)
	aim(cars[0].global_position,s)

# The camera the car at station s is coming up to, beside the road on alternate sides.
func camera_index(s: float) -> int:
	return floori((s+PASSED)/CAMERA_SPACING)+1

func camera_spot(index: int) -> Vector3:
	var s: float = index*CAMERA_SPACING
	var side := 1.0 if index%2==0 else -1.0
	var lane: float = side*(track.BARRIER+8.0)
	if not track.clear_of_road(track.road(s,lane),track.BARRIER-1.0): lane = side*(track.half_width+3.0)
	var ground: Vector3 = track.road(s,lane)
	if absf(lane)>track.half_width+4.0: ground.y = maxf(ground.y,track.forest_floor(ground).y)
	return ground+Vector3.UP*CAMERA_HEIGHT

func aim(target: Vector3, s: float) -> void:
	var index := camera_index(s)
	if index!=current_camera:
		current_camera = index
		camera.position = camera_spot(index)
	var gap := maxf(camera.position.distance_to(target),1.0)
	camera.fov = clampf(rad_to_deg(2.0*atan(FRAMING*0.5/gap)),6.0,62.0)
	camera.look_at(target+Vector3.UP*0.5)
