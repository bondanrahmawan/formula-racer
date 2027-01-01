extends Node

# Replays of a session. Every car's pose, lap station and look (wing damage, wheels, brake glow
# and light, tyre compound) is kept RATE times a second while the
# session runs: the last WINDOW seconds, and, when the player's car hits something hard, the
# CRASH_BEFORE seconds before the hit and CRASH_AFTER after it, kept until the next such hit or
# the next session. A replay moves copies of the cars' bodies and never touches the cars
# themselves, which the replay camera does not see and cannot hear; so a race still running,
# say rivals finishing after the player, runs on while the replay plays.
#
# Left and Right cycle TV and driving views. Holding Down plays at SLOW speed. F12, or Y on a
# controller, saves the replay from that moment as a video, and again ends the video.

signal finished
const Car := preload("res://src/car/car.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const TrackAudio := preload("res://src/race/track_audio.gd")
const RATE := 30.0
const WINDOW := 30.0
const CRASH_BEFORE := 8.0
const CRASH_AFTER := 4.0
const SLOW := 0.25
const DrivingView := preload("res://src/race/driving_view.gd")
const Video := preload("res://src/race/replay_video.gd")
const Podium := preload("res://src/race/podium.gd")
var driving_fov := 65.0
var stations_tv := PackedFloat32Array()
var positions_tv := PackedVector3Array()
# In the TV view the followed car fills about this many metres of the picture across.
const FRAMING := 11.5
const VIEWS := ["TV CAMERA","CHASE","T-CAM","COCKPIT","NOSE"]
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
var shift := AudioStreamPlayer.new()
# Wind and the sounds of the ground, the kerbs, the floor and barriers, by name.
var surfaces := {}
var last_shifts := -1
var current_camera := -1
var label := Label.new()
var help := Label.new()
var layer := CanvasLayer.new()
var video := Video.new()

func _ready() -> void:
	name = "Replay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.far = 4000.0
	camera.cull_mask &= ~LIVE_LAYER
	add_child(camera)
	for key in ["wind","grass","gravel","floor","rub","kerb"]: surfaces[key] = AudioStreamPlayer.new()
	for voice in [motor,coast,tyres,hit,shift]+surfaces.values(): add_child(voice)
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
	add_child(video)
	# Pre-allocate ring slots outside the race start so recording avoids frame hitches.
	frames.resize(MAX_FRAMES)
	_slot_sequences.resize(MAX_FRAMES)
	for i in range(MAX_FRAMES):
		frames[i] = _take_slot()
		# Allocate the backing arrays as well as the dictionaries before
		# lights out. Smaller grids still resize on demand in record().
		var slot := frames[i]
		var count := Car.WheelLayout.Traffic.CAPACITY
		slot.poses.resize(count)
		slot.shown.resize(count)
		slot.gears.resize(count)
		slot.stations.resize(count)
		slot.looks.resize(count*Car.REPLAY_FLOATS)
		slot.audio.resize(count)
		slot.ground.resize(count)
		slot.cues.resize(count)
		_slot_sequences[i] = -1
	# The video shows the replay without its labels.
	video.changed.connect(func() -> void: layer.visible = playing and not video.active)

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
	var looks := PackedFloat32Array()
	return {"gears":PackedByteArray(),"poses":poses,"stations":PackedFloat32Array(),"shown":shown,"looks":looks,"audio":PackedVector4Array(),"ground":PackedVector4Array(),"cues":PackedVector4Array()}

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
	var gears: PackedByteArray = slot.gears
	slot.gears = PackedByteArray()
	if gears.size()!=n: gears.resize(n)
	var audio: PackedVector4Array = slot.audio
	slot.audio = PackedVector4Array()
	if audio.size()!=n: audio.resize(n)
	# Speed, share of the wheels on grass, loose stones and drag along a barrier; then the kerb's
	# level and pitch, whether the floor is striking the road, and the count of gear changes.
	var ground: PackedVector4Array = slot.ground
	slot.ground = PackedVector4Array()
	if ground.size()!=n: ground.resize(n)
	var cues: PackedVector4Array = slot.cues
	slot.cues = PackedVector4Array()
	if cues.size()!=n: cues.resize(n)
	var now_ms := Time.get_ticks_msec()
	var shown: Array[bool] = slot.shown
	if shown.size()!=n: shown.resize(n)
	var looks: PackedFloat32Array = slot.looks
	slot.looks = PackedFloat32Array()
	if looks.size()!=n*Car.REPLAY_FLOATS: looks.resize(n*Car.REPLAY_FLOATS)
	for i in range(n):
		var car := running_cars[i] as Car
		if car!=null:
			poses[i] = car.global_transform
			stations[i] = car.s
			shown[i] = car.visible
			gears[i] = car.gear
			audio[i] = Vector4(car.rpm,car.delivered_load,maxf(car.squeal,car.front_scrub),car.impact)
			var grass := 0.0
			for w in range(4):
				if car.wheel_grounded[w] and car.wheel_surface[w]==Car.GRASS: grass += 0.25
			ground[i] = Vector4(car.speed,grass,car.grit,car.rub)
			cues[i] = Vector4(car.kerb_level,car.kerb_pitch,1.0 if now_ms-car.floor_struck_ms<TrackAudio.STRIKE_MS else 0.0,car.shifts)
			car.write_replay_look(looks,i*Car.REPLAY_FLOATS)
		else:
			var actor = running_cars[i]
			poses[i] = actor.global_transform
			stations[i] = actor.s
			shown[i] = actor.visible
			actor.write_look(looks,i*Car.REPLAY_FLOATS)
	slot.looks = looks
	slot.gears = gears
	slot.audio = audio
	slot.ground = ground
	slot.cues = cues
	slot.stations = stations
	ring_head = (ring_head+1)%MAX_FRAMES
	if ring_count<MAX_FRAMES: ring_count += 1

# Replays the last seconds, or the kept crash when which is "crash", on track with copies of
# these cars. The cars and also_hidden (the effects around them) are kept out of the picture.
func play(on_track, with_cars: Array, which := "last", also_hidden: Array = [], owners: Array = [], follow := 0) -> void:
	if playing: stop()
	focus = clampi(follow,0,maxi(with_cars.size()-1,0))
	if which=="crash":
		reel = crash
		_reel_crash_first_sequence = _crash_first_sequence
		reel_start = 0
		reel_count = crash.size()
		reel_cap = maxi(crash.size(),1)
	else:
		reel = []
		_reel_crash_first_sequence = _next_sequence-ring_count
		reel_start = 0
		reel_count = ring_count
		reel_cap = maxi(ring_count,1)
		for i in range(ring_count):
			reel.append(_ring_slot(i))
	if reel_count<2:
		reel = []
		_reel_crash_first_sequence = -1
		return
	track = on_track
	if track!=null: place_cameras()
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
	last_shifts = -1
	if cars[focus] is Car:
		var car: Car = cars[focus]
		motor.stream = car.engine_voice.stream
		coast.stream = car.engine_off_voice.stream
		tyres.stream = car.tire_voice.stream
		hit.stream = car.impact_voice.stream
		for voice in [motor,coast,tyres]:
			voice.volume_db = -80
			voice.play()
		shift.stream = car.shift_voice.stream
		for key: String in surfaces: surfaces[key].stream = car.curb_voice.stream if key=="kerb" else TrackAudio.stream(key)
	help.text = "Left / Right  camera     Hold Down  slow motion     %sEnter / Escape  end" % ("F12 / Y  save video     " if Video.available() else "")
	layer.visible = true
	show_frame(0.0)

func stop() -> void:
	if not playing: return
	playing = false
	video.end()
	DrivingView.hide_mirrors(camera)
	for voice in [motor,coast,tyres,hit,shift]+surfaces.values(): voice.stop()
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
	# A live rival can damage or repair a wing during a results replay.
	for car in cars:
		if is_instance_valid(car) and car is Car: car.sync_body_layers()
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
	if video.holding(): return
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
	elif Podium.is_picture_key(event):
		get_viewport().set_input_as_handled()
		if not event.pressed or event.is_echo(): return
		if video.active: video.end()
		else: video.begin()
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
		puppets[i].pose(a.looks,b.looks,share,i*Car.REPLAY_FLOATS)
	var pose: Transform3D = puppets[focus].global_transform
	if view==0 and track!=null and not stations_tv.is_empty():
		DrivingView.hide_mirrors(camera)
		var station: float = a.stations[focus]
		var travel := wrapf(b.stations[focus]-station,-track.length_m*0.5,track.length_m*0.5)
		aim(pose.origin,station+travel*share)
	else:
		camera.fov = driving_fov
		if view<=1:
			DrivingView.chase(camera,pose.origin,pose.basis.z,pose.basis.y)
		else:
			var mount := DrivingView.Mount.T_CAM if view==2 else (DrivingView.Mount.COCKPIT if view==3 else DrivingView.Mount.NOSE)
			if view==3 and cars[focus] is Car:
				Car.Steering.readout(puppets[focus].steering,a.gears[focus],lerpf(a.ground[focus].x,b.ground[focus].x,share),lerpf(a.audio[focus].x,b.audio[focus].x,share))
			DrivingView.onboard(camera,pose,mount)

	if cars[focus] is Car:
		var cue: Vector4 = a.audio[focus].lerp(b.audio[focus],share)
		# Only the TV cameras stand still while the car goes past.
		var moving: Vector3 = (b.poses[focus].origin-a.poses[focus].origin)*RATE if view==0 else Vector3.ZERO
		mix_audio(cars[focus],cue,pose.origin,puppets[focus].visible,moving)
		var bumps: Vector4 = a.cues[focus].lerp(b.cues[focus],share)
		bumps.w = a.cues[focus].w
		mix_surfaces(cars[focus],a.ground[focus].lerp(b.ground[focus],share),bumps,pose.origin,puppets[focus].visible,moving)

func mix_audio(car: Car, cue: Vector4, at: Vector3, shown: bool, moving := Vector3.ZERO) -> void:
	var distance := camera.global_position.distance_to(at)
	var gain := minf(1.0,12.0/maxf(1.0,distance)) if shown else 0.0
	var rate := SLOW if Input.is_action_pressed("ui_down") else 1.0
	rate *= Car.doppler(at-camera.global_position,moving*rate)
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

# The ground sounds of the recorded car, at the levels the live race gives them.
func mix_surfaces(car: Car, ground: Vector4, cues: Vector4, at: Vector3, shown: bool, moving := Vector3.ZERO) -> void:
	var distance := camera.global_position.distance_to(at)
	var near := minf(1.0,12.0/maxf(1.0,distance)) if shown else 0.0
	var gain: float = near*car.effects_gain
	var rate := SLOW if Input.is_action_pressed("ui_down") else 1.0
	rate *= Car.doppler(at-camera.global_position,moving*rate)
	var roll := smoothstep(1,35,ground.x)
	var rush := smoothstep(10,78,ground.x)
	# On board the wind is the rush past the driver; from the trackside there is none.
	surface("wind",gain*0.16*rush if view>0 else 0.0,(0.74+0.36*rush)*rate)
	surface("grass",gain*0.33*roll*sqrt(ground.y),(0.65+0.65*roll)*rate)
	surface("gravel",gain*0.36*roll*ground.z,(0.68+0.6*roll)*rate)
	surface("rub",gain*0.36*ground.w,(0.75+0.35*roll)*rate)
	surface("kerb",gain*cues.x,maxf(0.05,cues.y*rate))
	surface("floor",gain*0.30*cues.z,(0.8+0.3*roll)*rate)
	var count := roundi(cues.w)
	if last_shifts>=0 and count!=last_shifts and near>0.0 and car.engine_gain>0.0:
		shift.pitch_scale = rate
		shift.volume_db = linear_to_db(maxf(0.00001,near*car.engine_gain*0.3))
		shift.play()
	last_shifts = count

func surface(key: String, level: float, pitch: float) -> void:
	var voice: AudioStreamPlayer = surfaces[key]
	if level<0.0001:
		if voice.playing: voice.stop()
		return
	voice.pitch_scale = pitch
	voice.volume_db = linear_to_db(level)
	if not voice.playing: voice.play()

# Anchor shots on the platforms built with the scenery. Fill long gaps with
# lower trackside shots. Keep the camera inside the walls through tunnels.
func place_cameras() -> void:
	stations_tv.clear()
	positions_tv.clear()
	var anchors: Array = track.camera_towers.keys()
	if "bends" in track:
		for bend: Vector2 in track.bends:
			var apex := (bend.x+bend.y)*0.5
			if not anchors.has(apex): anchors.append(apex)
	if anchors.is_empty(): anchors.append(0.0)
	anchors.sort()
	for i in range(anchors.size()):
		var s: float = anchors[i]
		var gap: float = (anchors[i+1] if i+1<anchors.size() else anchors[0]+track.length_m)-s
		var count := maxi(1,ceili(gap/180.0))
		for k in range(count):
			var at := s+gap*k/count
			stations_tv.append(at)
			if k==0 and track.camera_towers.has(s):
				positions_tv.append(track.camera_towers[s])
				continue
			var side: float = track.outside_of(Vector2(at-32,at+32))
			if track.pit_beside(at): side = -track.pit_side
			var distance := minf(track.wall_at(at,side)-0.45,track.half_width+5.0)
			var height := 4.7 if k==0 else 3.2
			if track.tunnel_cover(at)>0.0:
				height = 2.6
				distance = track.half_width
			positions_tv.append(track.road(at,side*distance)+Vector3.UP*height)

func camera_index(s: float) -> int:
	var at := wrapf(s-32.0,stations_tv[0],stations_tv[0]+track.length_m)
	return stations_tv.bsearch(at)%stations_tv.size()

func aim(target: Vector3, s: float) -> void:
	var index := camera_index(s)
	if index!=current_camera:
		current_camera = index
		camera.near = 0.15
		camera.position = positions_tv[index]
	var gap := maxf(camera.position.distance_to(target),1.0)
	camera.fov = clampf(rad_to_deg(2.0*atan(FRAMING*0.5/gap)),6.0,44.0)
	camera.look_at(target+Vector3.UP*0.5)
