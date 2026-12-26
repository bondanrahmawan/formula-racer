extends CanvasLayer

# Saves a replay as an MP4 with sound while it plays, through the FormulaVideo DLL
# (native/video.cpp). begin() holds the replay still for a moment under a note, long enough to
# measure how fast it draws and to open the encoder; the note then goes, so it is not in the
# video. end() closes the file and says where it went.

# Sent when saving starts, changes its frame rate or ends; the race then sets its frame limit.
signal changed
const EXTENSION := "res://native/bin/video.gdextension"
const VIDEO := &"FormulaVideo"
enum { IDLE, OPENING, RUNNING, FINISHING, DONE, FAILED }	# FormulaVideo's states
enum { STATE, RESULT, PICTURES, LEFT_OUT, HARDWARE, COPY_WORST_US, COPY_TOTAL_US }	# and what info() tells
enum Step { OFF, MEASURE, OPEN, SAVE }
# Seconds the note is shown before saving starts, and seconds after it.
const NOTE_BEFORE := 0.8
const NOTE_AFTER := 4.0
const OPEN_LIMIT := 5.0
# Below this many frames a second while measuring, the video is 720p at 30.
const FAST_ENOUGH := 55.0
# Bits for each pixel of each picture: 12 Mbit/s for 1080p at 60, 5.5 at 720p.
const BITS := 0.097

var folder := ""		# Set by tests; otherwise Formula Racer in the user's Videos.
var active := false
var fps := 60
var path := ""
var size := Vector2i.ZERO
var direct := true		# Pictures come straight from OpenGL, not through an Image.
var step := Step.OFF
var waited := 0.0
var drawn := 0
var stamp := 0.0
var began_us := 0
var sound_sent := 0
var closing := false
var note_left := 0.0
var capture: AudioEffectCapture
var note := Label.new()

func _init() -> void:
	layer = 21		# Over the replay's labels and the menu.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	note.position = Vector2(36,28)
	note.add_theme_font_size_override("font_size",24)
	note.add_theme_color_override("font_color",Color("#f2c230"))
	note.add_theme_color_override("font_outline_color",Color("#10181c"))
	note.add_theme_constant_override("outline_size",8)
	add_child(note)

static func available() -> bool:
	if not ClassDB.class_exists(VIDEO):
		if not OS.has_feature("windows") or not OS.has_feature("x86_64"): return false
		if not FileAccess.file_exists(EXTENSION): return false
		GDExtensionManager.load_extension(EXTENSION)
	return ClassDB.class_exists(VIDEO)

static func info(which: int) -> int:
	return ClassDB.class_call_static(VIDEO,&"info",which)

# The replay stands still while this is true.
func holding() -> bool:
	return step==Step.MEASURE or step==Step.OPEN

func begin() -> void:
	if active or closing or not available(): return
	active = true
	step = Step.MEASURE
	waited = 0.0
	drawn = 0
	fps = 60
	path = ""
	tell("Saving video   ·   F12 / Y  stops")
	get_tree().set_group("hide_in_pictures","picture_hold",true)
	changed.emit()

func end() -> void:
	if not active: return
	var was := step
	active = false
	step = Step.OFF
	if RenderingServer.frame_post_draw.is_connected(take_picture): RenderingServer.frame_post_draw.disconnect(take_picture)
	if capture!=null:
		send_sound()
		for i in range(AudioServer.get_bus_effect_count(0)-1,-1,-1):
			if AudioServer.get_bus_effect(0,i)==capture: AudioServer.remove_bus_effect(0,i)
		capture = null
	if was==Step.OPEN or was==Step.SAVE: ClassDB.class_call_static(VIDEO,&"finish",0)
	closing = was==Step.SAVE
	visible = false
	get_tree().set_group("hide_in_pictures","picture_hold",false)
	changed.emit()

func tell(text: String, seconds := INF) -> void:
	note.text = text
	note_left = seconds
	visible = true

func _process(dt: float) -> void:
	if closing: check_closed()
	if not active:
		if visible:
			note_left -= dt
			visible = note_left>0.0
		return
	waited += dt
	match step:
		Step.MEASURE:
			drawn += 1
			# The first quarter second still has the frame limit from before.
			if waited<0.25: drawn = 0
			elif waited>=NOTE_BEFORE:
				open(drawn/(waited-0.25)>=FAST_ENOUGH)
		Step.OPEN:
			var state := info(STATE)
			if state==RUNNING: start()
			elif state==FAILED or waited>OPEN_LIMIT: fail()
		Step.SAVE:
			if info(STATE)==FAILED:
				fail()
				return
			stamp += dt
			# Pictures carry the replay's own time, which keeps the motion even. It is set back to
			# the computer's when the two part, so the sound stays with the picture.
			var real := (Time.get_ticks_usec()-began_us)/1000000.0
			if absf(real-stamp)>0.08: stamp = maxf(real,stamp-dt+0.001)
			send_sound()

func open(fast: bool) -> void:
	fps = 60 if fast else 30
	# The texture's own get_size() is larger than the picture in a window over 720p.
	var from := Vector2i(1280,720)
	if DisplayServer.get_name()!="headless": from = get_viewport().get_texture().get_image().get_size()
	var height := mini(from.y,1080 if fast else 720)
	@warning_ignore("integer_division")
	size = Vector2i(roundi(float(from.x)*height/from.y)/2*2,height/2*2)
	path = new_path()
	waited = 0.0
	step = Step.OPEN
	if path=="" or ClassDB.class_call_static(VIDEO,&"start",path,size.x,size.y,fps,roundi(size.x*size.y*fps*BITS),roundi(AudioServer.get_mix_rate()))==0:
		fail()
		return
	changed.emit()

func start() -> void:
	step = Step.SAVE
	visible = false
	direct = DisplayServer.get_name()!="headless"
	stamp = 0.0
	sound_sent = 0
	capture = AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0,capture)
	began_us = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(take_picture)

func fail() -> void:
	end()
	closing = false
	tell("The video could not be saved",NOTE_AFTER)

func take_picture() -> void:
	var at := roundi(stamp*1000000.0)
	if direct:
		# The viewport's own texture: the one behind get_texture() is a stand-in without a handle.
		var handle := RenderingServer.texture_get_native_handle(RenderingServer.viewport_get_texture(get_viewport().get_viewport_rid()))
		direct = handle!=0 and ClassDB.class_call_static(VIDEO,&"grab",handle,at)==1
	if not direct: send_image(get_viewport().get_texture().get_image(),at)

func send_image(picture: Image, at: int) -> void:
	if picture==null or picture.is_empty(): return
	if picture.get_size()!=size: picture.resize(size.x,size.y,Image.INTERPOLATE_BILINEAR)
	picture.convert(Image.FORMAT_RGBA8)
	ClassDB.class_call_static(VIDEO,&"image",picture.get_data(),at)

func send_sound() -> void:
	var rate := AudioServer.get_mix_rate()
	var waiting := capture.get_frames_available()
	if waiting>0:
		ClassDB.class_call_static(VIDEO,&"sound",capture.get_buffer(waiting),waiting)
		sound_sent += waiting
	# Sound lost in a long stall is made up with silence, so what follows stays with the picture.
	var missing := roundi((Time.get_ticks_usec()-began_us)/1000000.0*rate)-sound_sent
	if missing>rate*0.25:
		var silence := PackedVector2Array()
		silence.resize(missing)
		ClassDB.class_call_static(VIDEO,&"sound",silence,missing)
		sound_sent += missing

func check_closed() -> void:
	var state := info(STATE)
	if state!=DONE and state!=FAILED: return
	closing = false
	if state==DONE: tell("Saved   "+path.get_file(),NOTE_AFTER)
	else: tell("The video could not be saved",NOTE_AFTER)

func new_path() -> String:
	var where := folder
	if where=="":
		where = OS.get_system_dir(OS.SYSTEM_DIR_MOVIES)
		if where=="": where = OS.get_user_data_dir()
		where = where.path_join("Formula Racer")
	where = ProjectSettings.globalize_path(where)
	if not DirAccess.dir_exists_absolute(where) and DirAccess.make_dir_recursive_absolute(where)!=OK: return ""
	var stem := where.path_join("replay-"+Time.get_datetime_string_from_system().replace("-","").replace(":","").replace("T","-"))
	var to := stem+".mp4"
	var copy := 2
	while FileAccess.file_exists(to):
		to = "%s-%d.mp4" % [stem,copy]
		copy += 1
	return to

# Leaving the game closes the file first, so it plays.
func _exit_tree() -> void:
	end()
	if closing: ClassDB.class_call_static(VIDEO,&"finish",1)
	closing = false
