extends Node

# Replays of a session. Every car's pose, lap station and look (wing damage, wheels, brake glow
# and light, tyre compound) is kept RATE times a second while the
# session runs: the last WINDOW seconds, and, when the player's car hits something hard, the
# CRASH_BEFORE seconds before the hit and CRASH_AFTER after it, kept until the next such hit or
# the next session. A replay moves copies of the cars' bodies and never touches the cars
# themselves, which the replay camera does not see and cannot hear; so a race still running,
# say rivals finishing after the player, runs on while the replay plays.
#
# It follows the player's car through one of three views, changed with Left and Right: TV
# cameras beside the road, every CAMERA_SPACING metres on alternate sides, each watching the car
# come up to it, zooming to keep it a steady size, until the car is PASSED metres past; a chase
# view; and an onboard view. Holding Down plays it at SLOW speed; Enter or Escape ends it.

signal finished
const Car := preload("res://src/car/car.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const RATE := 30.0
const WINDOW := 30.0
const CRASH_BEFORE := 8.0
const CRASH_AFTER := 4.0
const SLOW := 0.25
const CAMERA_SPACING := 170.0
const CAMERA_HEIGHT := 6.5
const PASSED := 50.0
# In the TV view the followed car fills about this many metres of the picture across.
const FRAMING := 14.0
const VIEWS := ["TV CAMERA","CHASE","ONBOARD"]
# While a replay plays, the live cars and their effects are drawn only on this render layer,
# which the replay camera leaves out.
const LIVE_LAYER := 1 << 19
const MAX_FRAMES := int(WINDOW*RATE)+4

var frames: Array[Dictionary] = []
var ring_head := 0
var ring_count := 0
var crash: Array[Dictionary] = []
# Sequence numbers stay unique across sessions. The saved crash and a playing crash each
# retain a consecutive range of slots, even after those slots leave the ring.
var _slot_sequences := PackedInt64Array()
var _next_sequence := 0
var _crash_first_sequence := 0
var _reel_crash_first_sequence := -1
var _displaced_slots: Dictionary[int, Dictionary] = {}
var _spare_slots: Array[Dictionary] = []
var since := 0.0
# Seconds of recording left once hold() is called; the replay then keeps those last seconds.
var recording_left := INF
# Seconds left to record after a hit before the crash is kept; below zero when none is pending.
var crash_left := -1.0
var playing := false
var reel: Array[Dictionary] = []
var reel_start := 0
var reel_count := 0
var reel_cap := 1
var clock := 0.0
var view := 0
var cars: Array = []
var puppets: Array[Node3D] = []
# The car the replay camera follows: the player's, or the car watched when spectating.
var focus := 0
var hidden: Array[VisualInstance3D] = []
var hidden_layers := PackedInt32Array()
var layer_owners: Array = []
var track
var camera := Camera3D.new()
var before_camera: Camera3D
# Far above the circuit, so no car, crowd or wind is heard while the replay plays. It joins the
# tree only for a replay: Godot makes the first listener in a viewport current, and kept in the
# tree it would take every 3D sound, the engines included, away from the live race.
var listener := AudioListener3D.new()
# Non-spatial voices follow the recorded car, isolated from live 3D sources.
var motor := AudioStreamPlayer.new()
var coast := AudioStreamPlayer.new()
var tyres := AudioStreamPlayer.new()
var hit := AudioStreamPlayer.new()
var last_impact := 0.0
var current_camera := -1
var label := Label.new()
var help := Label.new()
var layer := CanvasLayer.new()

func _ready() -> void:
	name = "Replay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.far = 4000.0
	camera.cull_mask &= ~LIVE_LAYER
	add_child(camera)
	for voice in [motor,coast,tyres,hit]: add_child(voice)
	listener.position = Vector3(0,100000,0)
	layer.layer = 20
	layer.visible = false
	add_child(layer)
	for item: Label in [label,help]:
		item.add_theme_color_override("font_color",Color("#f2c230") if item==label else Color("#f4efe2"))
		item.add_theme_color_override("font_outline_color",Color("#10181c"))
		item.add_theme_constant_override("outline_size",8 if item==label else 6)
		layer.add_child(item)
	label.position = Vector2(36,28)
	label.add_theme_font_size_override("font_size",34)
	help.position = Vector2(38,74)
	help.add_theme_font_size_override("font_size",17)
	help.text = "Left / Right  camera     Hold Down  slow motion     Enter / Escape  end"

func _notification(what: int) -> void:
	if what==NOTIFICATION_PREDELETE and not listener.is_inside_tree(): listener.free()

func clear() -> void:
	ring_head = 0
	ring_count = 0
	crash = []
	_recycle_displaced_slots()
	since = 0.0
	recording_left = INF
	crash_left = -1.0

# Stops recording seconds from now, so the replay ends a little after, say, the finish.
func hold(seconds: float) -> void:
	recording_left = minf(recording_left,seconds)

func has_frames() -> bool:
	return ring_count>=RATE*2.0

func has_crash() -> bool:
	return not crash.is_empty()

# The player's car has hit something hard: keep the seconds around it once CRASH_AFTER have passed.
func mark_crash() -> void:
	if crash_left<0.0: crash_left = CRASH_AFTER

func _ring_slot(logical_index: int) -> Dictionary:
	var cap := frames.size()
	var start := (ring_head-ring_count+cap)%cap
	return frames[(start+logical_index)%cap]

func _capture_crash() -> void:
	var keep := mini(ring_count,roundi((CRASH_BEFORE+CRASH_AFTER)*RATE))
	crash = []
	_crash_first_sequence = _next_sequence-keep
	for i in range(ring_count-keep,ring_count):
		crash.append(_ring_slot(i))
	_recycle_displaced_slots()

func _crash_retains(sequence: int) -> bool:
	if sequence>=_crash_first_sequence and sequence<_crash_first_sequence+crash.size(): return true
	return playing and _reel_crash_first_sequence>=0 and sequence>=_reel_crash_first_sequence and sequence<_reel_crash_first_sequence+reel_count

func _recycle_displaced_slots() -> void:
	# A spare is allocated only when an overwritten slot is still retained. The pool and the
	# displaced slots together are bounded by the size of two crash clips.
	for sequence: int in _displaced_slots.keys():
		if _crash_retains(sequence): continue
		_spare_slots.append(_displaced_slots[sequence])
		_displaced_slots.erase(sequence)

func _take_slot() -> Dictionary:
	if not _spare_slots.is_empty(): return _spare_slots.pop_back()
	var poses: Array[Transform3D] = []
	var shown: Array[bool] = []
	var looks: Array[PackedFloat32Array] = []
	return {"poses":poses,"stations":PackedFloat32Array(),"shown":shown,"looks":looks,"audio":PackedVector4Array()}

# Called every physics tick of a running session with its cars.
func record(running_cars: Array, dt: float) -> void:
	if crash_left>=0.0:
		crash_left -= dt
		if crash_left<0.0 or recording_left<=0.0:
			crash_left = -1.0
			_capture_crash()
	if recording_left<=0.0: return
	recording_left -= dt
	since += dt
	if since<1.0/RATE: return
	since -= 1.0/RATE
	var n := running_cars.size()
	var slot: Dictionary
	if ring_head<frames.size():
		slot = frames[ring_head]
		var sequence := _slot_sequences[ring_head]
		if _crash_retains(sequence):
			_displaced_slots[sequence] = slot
			slot = _take_slot()
			frames[ring_head] = slot
		_slot_sequences[ring_head] = _next_sequence
	else:
		slot = _take_slot()
		frames.append(slot)
		_slot_sequences.append(_next_sequence)
	_next_sequence += 1
	var poses: Array[Transform3D] = slot.poses
	if poses.size()!=n: poses.resize(n)
	var stations: PackedFloat32Array = slot.stations
	slot.stations = PackedFloat32Array()
	if stations.size()!=n: stations.resize(n)
	var audio: PackedVector4Array = slot.audio
	slot.audio = PackedVector4Array()
	if audio.size()!=n: audio.resize(n)
	var shown: Array[bool] = slot.shown
	if shown.size()!=n: shown.resize(n)
	var looks: Array[PackedFloat32Array] = slot.looks
	while looks.size()<n:
		var buf := PackedFloat32Array()
		buf.resize(17)
		looks.append(buf)
	if looks.size()>n: looks.resize(n)
	for i in range(n):
		var car = running_cars[i]
		poses[i] = car.global_transform
		stations[i] = car.s
		shown[i] = car.visible
		if car is Car:
			audio[i] = Vector4(car.rpm,car.delivered_load,maxf(car.slipped,car.front_scrub),car.impact)
		var look_buf: PackedFloat32Array = looks[i]
		looks[i] = PackedFloat32Array()
		car.write_look(look_buf)
		looks[i] = look_buf
	slot.audio = audio
	slot.stations = stations
	ring_head = (ring_head+1)%MAX_FRAMES
	if ring_count<MAX_FRAMES: ring_count += 1

# Replays the last seconds, or the kept crash when which is "crash", on track with copies of
# these cars. The cars and also_hidden (the effects around them) are kept out of the picture.
func play(on_track, with_cars: Array, which := "last", also_hidden: Array = [], owners: Array = [], follow := 0) -> void:
	focus = clampi(follow,0,maxi(with_cars.size()-1,0))
	if which=="crash":
		reel = crash
		_reel_crash_first_sequence = _crash_first_sequence
		reel_start = 0
		reel_count = crash.size()
		reel_cap = maxi(crash.size(),1)
	else:
		reel = frames
		_reel_crash_first_sequence = -1
		reel_count = ring_count
		reel_cap = maxi(frames.size(),1)
		reel_start = (ring_head-ring_count+reel_cap)%reel_cap
	if reel_count<2: return
	track = on_track
	cars = with_cars
	for car in cars:
		var body: Node3D = car.replay_body()
		body.visible = false
		add_child(body)
		puppets.append(body)
	for item in cars+also_hidden: hide_live(item)
	layer_owners = owners.duplicate()
	for owner in layer_owners:
		if is_instance_valid(owner) and owner.has_method("set_active_layer"):
			owner.set_active_layer(LIVE_LAYER)
	add_child(listener)
	listener.make_current()
	before_camera = get_viewport().get_camera_3d()
	camera.current = true
	current_camera = -1
	clock = 0.0
	playing = true
	last_impact = 0.0
	if cars[focus] is Car:
		var car: Car = cars[focus]
		motor.stream = car.engine_voice.stream
		coast.stream = car.engine_off_voice.stream
		tyres.stream = car.tire_voice.stream
		hit.stream = car.impact_voice.stream
		for voice in [motor,coast,tyres]:
			voice.volume_db = -80
			voice.play()
	layer.visible = true
	show_frame(0.0)

func stop() -> void:
	if not playing: return
	playing = false
	for voice in [motor,coast,tyres,hit]: voice.stop()
	reel = []
	_reel_crash_first_sequence = -1
	_recycle_displaced_slots()
	layer.visible = false
	for puppet in puppets: puppet.queue_free()
	puppets.clear()
	for k in range(hidden.size()):
		if is_instance_valid(hidden[k]): hidden[k].layers = hidden_layers[k]
	hidden.clear()
	hidden_layers.clear()
	for owner in layer_owners:
		if is_instance_valid(owner) and owner.has_method("set_active_layer"):
			owner.set_active_layer(1)
	layer_owners.clear()
	listener.clear_current()
	remove_child(listener)
	if is_instance_valid(before_camera): before_camera.current = true
	finished.emit()

func _process(dt: float) -> void:
	if not playing: return
	var slow := Input.is_action_pressed("ui_down")
	clock += dt*(SLOW if slow else 1.0)
	if clock*RATE>=reel_count-1:
		stop()
		return
	var title := "REPLAY   ·   %s%s" % [VIEWS[view],"   ·   SLOW" if slow else ""]
	if label.text!=title: label.text = title
	label.modulate.a = 0.6+0.4*cos(clock*TAU*0.8)
	show_frame(clock)

func _unhandled_input(event: InputEvent) -> void:
	if not playing: return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START):
		get_viewport().set_input_as_handled()
		stop()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		step_view(1 if event.is_action_pressed("ui_right") else -1)

func step_view(direction: int) -> void:
	view = posmod(view+direction,VIEWS.size())
	current_camera = -1
	if playing: show_frame(clock)

# Moves everything drawn under item to LIVE_LAYER until the replay stops.
func hide_live(item: Node) -> void:
	if item is VisualInstance3D:
		hidden.append(item)
		hidden_layers.append(item.layers)
		item.layers = LIVE_LAYER
	for child in item.get_children(): hide_live(child)

# Puts every car's copy where the car was t seconds into the reel, blending between kept frames.
func show_frame(t: float) -> void:
	var k := mini(floori(t*RATE),reel_count-2)
	var share := clampf(t*RATE-k,0.0,1.0)
	var a: Dictionary = reel[(reel_start+k)%reel_cap]
	var b: Dictionary = reel[(reel_start+k+1)%reel_cap]
	for i in range(mini(puppets.size(),a.poses.size())):
		var from: Transform3D = a.poses[i]
		var to: Transform3D = b.poses[i]
		puppets[i].global_transform = from.interpolate_with(to,share)
		puppets[i].visible = a.shown[i]
		puppets[i].pose(a.looks[i],b.looks[i],share)
	var pose: Transform3D = puppets[focus].global_transform
	match VIEWS[view]:
		"CHASE":
			camera.fov = 70.0
			camera.position = pose*Vector3(0,2.1,-6.8)
			camera.look_at(pose*Vector3(0,0.9,4.0),pose.basis.y)
		"ONBOARD":
			camera.fov = 78.0
			camera.position = pose*Vector3(0,1.1,0.35)
			camera.look_at(pose*Vector3(0,1.0,20.0),pose.basis.y)
		_:
			aim(pose.origin,lerpf(a.stations[focus],b.stations[focus],share))

	if cars[focus] is Car:
		var cue: Vector4 = a.audio[focus].lerp(b.audio[focus],share)
		mix_audio(cars[focus],cue,pose.origin,puppets[focus].visible)

func mix_audio(car: Car, cue: Vector4, at: Vector3, shown: bool) -> void:
	var distance := camera.global_position.distance_to(at)
	var gain := minf(1.0,12.0/maxf(1.0,distance)) if shown else 0.0
	var rate := SLOW if Input.is_action_pressed("ui_down") else 1.0
	motor.pitch_scale = clampf(cue.x/Sound.ENGINE_NOTE_RPM,0.85,3.4)*rate
	coast.pitch_scale = motor.pitch_scale
	tyres.pitch_scale = rate
	motor.volume_db = linear_to_db(maxf(0.00001,gain*car.engine_gain*0.48*cue.y))
	coast.volume_db = linear_to_db(maxf(0.00001,gain*car.engine_gain*0.42*(1.0-cue.y)))
	tyres.volume_db = linear_to_db(maxf(0.00001,gain*car.effects_gain*0.16*cue.z))
	if cue.w>0.12 and last_impact<=0.12 and gain>0:
		hit.pitch_scale = rate
		hit.volume_db = linear_to_db(maxf(0.00001,gain*car.effects_gain*cue.w))
		hit.play()
	last_impact = cue.w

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
