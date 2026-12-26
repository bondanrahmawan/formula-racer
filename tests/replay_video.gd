extends SceneTree

# Saves short videos through the FormulaVideo DLL without a race or a window: known pictures go in,
# and the file must be an MP4 of the right length holding H.264 and AAC. A folder that does not
# exist is made, a bad path fails with a note, and nothing is left behind. How the picture is read
# from the graphics card needs a window and is not checked here.
const Video := preload("res://src/race/replay_video.gd")
const FOLDER := "user://replay_video_test/new"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func until(done: Callable) -> bool:
	var from := Time.get_ticks_msec()
	while not done.call():
		if Time.get_ticks_msec()-from>10000: return false
		await process_frame
	return true

# The length in seconds that the file's movie header gives.
func length_of(data: PackedByteArray) -> float:
	var at := -1
	for i in range(data.size()-24):
		if data[i]==0x6d and data[i+1]==0x76 and data[i+2]==0x68 and data[i+3]==0x64:	# mvhd
			at = i+4
			break
	if at<0: return 0.0
	var number := func(from: int) -> int: return data[from]<<24 | data[from+1]<<16 | data[from+2]<<8 | data[from+3]
	# Version 1 holds its times in 64 bits.
	if data[at]==1: return float(number.call(at+24)*4294967296+number.call(at+28))/number.call(at+20)
	return float(number.call(at+16))/number.call(at+12)

func has(data: PackedByteArray, tag: String) -> bool:
	return data.hex_encode().contains(tag.to_ascii_buffer().hex_encode())

func run() -> void:
	if not Video.available():
		print("SKIP replay video checks: native/bin/formula_video.dll is not built")
		quit()
		return
	Engine.max_fps = 60
	var video := Video.new()
	root.add_child(video)
	video.folder = FOLDER
	video.begin()
	check(video.holding() and video.visible,"the replay is held under a note while the encoder opens")
	check(await until(func() -> bool: return video.step==Video.Step.SAVE),"the encoder opens")
	check(not video.visible and not video.holding(),"the note is gone before the first picture")
	var picture := Image.create_empty(video.size.x,video.size.y,false,Image.FORMAT_RGBA8)
	var began := Time.get_ticks_usec()
	while Time.get_ticks_usec()-began<1500000:
		await process_frame
		picture.fill(Color.from_hsv(video.stamp*0.5,0.8,0.8))
		video.send_image(picture,roundi(video.stamp*1000000.0))
	video.end()
	check(AudioServer.get_bus_effect_count(0)==0,"the sound tap is taken off again")
	check(await until(func() -> bool: return not video.closing),"the file is closed")
	check(video.note.text.begins_with("Saved") and video.visible,"a note names the file")
	var data := FileAccess.get_file_as_bytes(video.path)
	var length := length_of(data)
	print("%s: %d bytes, %.2f s, %d pictures, %d left out, hardware %d" % [video.size,data.size(),length,Video.info(Video.PICTURES),Video.info(Video.LEFT_OUT),Video.info(Video.HARDWARE)])
	check(has(data.slice(0,64),"ftyp") and has(data,"avc1") and has(data,"mp4a"),"it is an MP4 with H.264 pictures and AAC sound")
	check(absf(length-1.5)<0.25,"as long as what was recorded")
	var first := video.path
	# A second video in the same second of the clock gets its own name.
	check(video.new_path()!=first,"another video never takes the same name")
	video.begin()
	await until(func() -> bool: return video.step==Video.Step.OPEN)
	video.end()
	check(await until(func() -> bool: return Video.info(Video.STATE)==Video.FAILED) and not FileAccess.file_exists(video.path),"a video called off before its first picture leaves no file")
	# Leaving the game in the middle closes the file.
	video.begin()
	await until(func() -> bool: return video.step==Video.Step.SAVE)
	for i in range(10):
		await process_frame
		video.send_image(picture,roundi(video.stamp*1000000.0))
	root.remove_child(video)
	check(Video.info(Video.STATE)==Video.DONE and has(FileAccess.get_file_as_bytes(video.path),"moov"),"leaving the game closes the file so it plays")
	root.add_child(video)
	DirAccess.remove_absolute(video.path)
	DirAccess.remove_absolute(first)
	# A file stands where the folder should be.
	var blocked := FileAccess.open("user://replay_video_test/blocked",FileAccess.WRITE)
	blocked.close()
	video.folder = "user://replay_video_test/blocked"
	video.begin()
	check(await until(func() -> bool: return not video.active) and video.note.text.contains("could not"),"a folder that cannot be made is reported")
	DirAccess.remove_absolute("user://replay_video_test/blocked")
	DirAccess.remove_absolute(FOLDER)
	check(DirAccess.remove_absolute("user://replay_video_test")==OK,"nothing is left behind")
	video.free()
	print("Replay video checks finished with %d failures" % failures)
	quit(1 if failures>0 else 0)
