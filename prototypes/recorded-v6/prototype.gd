extends SceneTree

const Race := preload("res://src/race/race.gd")
const SAMPLES := "res://prototypes/recorded-v6/"

func _initialize() -> void:
	call_deferred("start_prototype")

func start_prototype() -> void:
	var low := load_loop("low.wav")
	var mid := load_loop("mid.wav")
	if low == null or mid == null:
		quit(1)
		return
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	current_scene = race
	race.sounds.engine_low = low
	race.sounds.engine = mid
	for car in race.car_pool:
		car.engine_low_voice.stream = low
		car.engine_voice.stream = mid

func load_loop(filename: String) -> AudioStreamWAV:
	var clip := AudioStreamWAV.load_from_file(SAMPLES+filename)
	if clip == null: return null
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = clip.data.size()/2
	return clip
