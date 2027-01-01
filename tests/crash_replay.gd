extends SceneTree

# Exercise the recorder without rendering or a race. One call per sample makes the
# boundaries exact. Timings are diagnostic only, and exclude generating the inputs.
const Replay := preload("res://src/race/replay.gd")
const DT := 1.0/Replay.RATE
const AFTER := int(Replay.CRASH_AFTER*Replay.RATE)
const KEEP := int((Replay.CRASH_BEFORE+Replay.CRASH_AFTER)*Replay.RATE)

class SampleCar:
	var global_transform := Transform3D.IDENTITY
	var s := 0.0
	var visible := true

	func write_look(buf: PackedFloat32Array, offset: int) -> void:
		for j in range(Replay.Car.REPLAY_FLOATS): buf[offset+j] = s*32+j

class PlaybackCar extends Node3D:
	func replay_body() -> Node3D:
		return PlaybackCar.new()

	func pose(_a: PackedFloat32Array, _b: PackedFloat32Array, _share: float, _offset: int) -> void:
		pass

var replay := Replay.new()
var cars: Array[SampleCar] = []
var sample := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func record_samples(count: int) -> int:
	var longest := 0
	for tick in range(count):
		sample += 1
		for i in range(cars.size()):
			var car := cars[i]
			car.s = sample*16+i
			car.visible = (sample+i)%3!=0
			car.global_transform.origin = Vector3(sample,i,-sample)
		var started := Time.get_ticks_usec()
		replay.record(cars,DT)
		longest = maxi(longest,Time.get_ticks_usec()-started)
	return longest

func matches(frame: Dictionary, number: int) -> bool:
	if frame.looks.size()!=Replay.Car.REPLAY_FLOATS*cars.size(): return false
	for field in [frame.poses,frame.stations,frame.shown]:
		if field.size()!=cars.size(): return false
	for i in range(cars.size()):
		var station := number*16+i
		if frame.poses[i]!=Transform3D(Basis.IDENTITY,Vector3(number,i,-number)): return false
		if frame.stations[i]!=station or frame.shown[i]!=((number+i)%3!=0): return false
		for j in range(Replay.Car.REPLAY_FLOATS):
			if frame.looks[i*Replay.Car.REPLAY_FLOATS+j]!=station*32+j: return false
	return true

func verify_clip(label: String, last: int, count := KEEP) -> void:
	check(replay.has_crash() and replay.crash.size()==count,label+" frame count")
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	for i in range(replay.crash.size()):
		var frame := replay.crash[i]
		if not matches(frame,last-count+1+i):
			check(false,"%s frame %d has the wrong sample or car data" % [label,i])
			return
		digest.update(var_to_bytes([frame.poses,frame.stations,frame.shown,frame.looks]))
	print(label," sha256=",digest.finish().hex_encode())

func capture(label: String) -> int:
	replay.mark_crash()
	record_samples(AFTER/2)
	replay.mark_crash() # A second hit during capture must not restart the timer.
	record_samples(AFTER/2)
	var last := sample
	if label=="first": check(not replay.has_crash(),"no partial crash is visible")
	# record() finalizes before writing the next sample.
	var before := OS.get_static_memory_usage()
	var elapsed := record_samples(1)
	print(label," completion_us=",elapsed," memory_delta_bytes=",OS.get_static_memory_usage()-before)
	verify_clip(label,last)
	return last

func _initialize() -> void:
	run.call_deferred()

func replace_during_playback(old_last: int) -> void:
	var models := []
	for i in range(cars.size()):
		models.append(PlaybackCar.new())
		root.add_child(models.back())
	replay.view = Replay.VIEWS.find("CHASE")
	replay.play(null,models,"crash")
	var latest := capture("replacement during playback")
	record_samples(Replay.MAX_FRAMES*2)
	check(replay.playing and replay.reel.size()==KEEP,"playing reel retains its length")
	for i in range(replay.reel.size()):
		if not matches(replay.reel[i],old_last-KEEP+1+i):
			check(false,"playing reel overwritten at frame %d" % i)
			break
	replay.show_frame(1.0)
	check(replay.puppets[0].global_position.x==old_last-KEEP+1+Replay.RATE,"playback follows the old crash")
	replay.stop()
	for model in models: model.free()
	verify_clip("saved after playback",latest)
	latest = capture("reuse after playback")
	record_samples(Replay.MAX_FRAMES*2)
	verify_clip("reuse after wraps",latest)

func run() -> void:
	root.add_child(replay)
	for i in range(22): cars.append(SampleCar.new())
	record_samples(Replay.MAX_FRAMES-40)
	capture("first")
	var last := capture("overlapping replacement")
	var longest := record_samples(Replay.MAX_FRAMES*2)
	print("two wraps max_record_us=",longest)
	verify_clip("after two wraps",last)
	check(replay.frames.size()==Replay.MAX_FRAMES,"bounded ring")
	for i in range(Replay.MAX_FRAMES):
		if not matches(replay._ring_slot(i),sample-Replay.MAX_FRAMES+i+1):
			check(false,"live replay damaged at frame %d" % i)
			break
	last = capture("replacement after wraps")
	replace_during_playback(last)
	replay.mark_crash()
	replay.clear()
	check(not replay.has_crash() and not replay.has_frames(),"clear removes both replays")
	cars.resize(2)
	record_samples(AFTER+1)
	check(not replay.has_crash(),"clear cancels the pending hit")
	replay.mark_crash()
	replay.hold(DT)
	record_samples(1)
	last = sample
	record_samples(1)
	verify_clip("short finish",last,AFTER+2)
	record_samples(KEEP)
	verify_clip("held finish",last,AFTER+2)
	replay.free()
	print("FAILURES ",failures)
	quit(1 if failures else 0)
