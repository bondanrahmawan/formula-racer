extends SceneTree

const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
var race: Race
var ticks := 0
var failures := 0
var before_braking := 0.0
var left_grid := false
var largest_rival_offset := 0.0
var player_peak_speed := 0.0
var highest_gear := 1
var start := 0.0

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.profile.persist = false
	# Run on Monza with default controls, whatever the local save holds. Nothing here saves.
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.apply_options()
	race.select_circuit("monza",false)
	# A fixed start-light hold keeps every run the same.
	race.start_rng.seed = 1
	race.start_session("sprint")
	check(race.cars.size()==11,"eleven cars on grid")
	check(race.cars[0].s < race.cars[1].s,"player starts at the back")
	start = race.start_station(0)
	key(KEY_W,true)
	physics_frame.connect(step)

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)

func step() -> void:
	ticks += 1
	var car := race.cars[0]
	if ticks==150:
		check(absf(car.s-start)<0.20,"countdown holds grid with throttle pressed")
		var bend: Vector2 = race.track.bends[0]
		var curb := race.track.road((bend.x+bend.y)*0.5,race.track.half_width+0.52)
		var space := race.get_world_3d().direct_space_state
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(curb+Vector3.UP,curb+Vector3.DOWN))
		check(not hit.is_empty() and absf(hit.position.y-curb.y-0.04)<0.01,"wheel-contact surface includes the raised curb")
		key(KEY_D,true)
		check(race.driver(0.1).x>0,"keyboard steering responds right")
		key(KEY_D,false)
	if ticks==395:
		before_braking = car.speed
		print("Throttle check: station=",car.s," speed=",car.speed," throttle=",car.gas," W held=",Input.is_physical_key_pressed(KEY_W))
		left_grid = car.s>start+12.0
		check(left_grid and before_braking>8.0,"keyboard throttle moves player down the straight")
		key(KEY_W,false)
		key(KEY_S,true)
	if ticks==450:
		var deceleration := (before_braking-car.speed)/(55.0/60.0)
		print("Mean braking deceleration m/s2: ",snappedf(deceleration,0.01))
		check(deceleration>8.0,"brake reduces speed by at least 8 m/s per second")
		key(KEY_S,false)
	if ticks>380 and ticks<2580:
		for i in range(1,6):
			largest_rival_offset = maxf(largest_rival_offset,absf(race.cars[i].lane))
	if ticks==2580:
		for i in range(1,6):
			var rival := race.cars[i]
			print("Rival ",i," station=",snappedf(rival.s,0.1)," lateral=",snappedf(rival.lane,0.1))
			check(race.results.has(i),"rival %d completes the sprint and finishes" % i)
		print("Maximum rival lateral distance in metres: ",snappedf(largest_rival_offset,0.1))
		check(largest_rival_offset < race.track.half_width+1.1,"rivals stay on the road or curb")
		key(KEY_R,true)
		key(KEY_R,false)
	if ticks==2590:
		check(race.countdown<=0,"one press of R does not restart")
		key(KEY_R,true)
	if ticks==2690:
		key(KEY_R,false)
		check(race.countdown>2.5 and race.results.is_empty(),"restart restores countdown and clears results")
		check(absf(car.s-start)<0.25 and car.speed<0.3,"restart returns player to stationary grid slot")
		axis(JOY_AXIS_LEFT_X,0.08)
		Input.flush_buffered_events()
		check(is_zero_approx(race.driver(1.0/60).x),"small controller stick drift stays inside dead zone")
	if ticks>2690 and ticks<5200:
		var command := race.rival_input(car)
		axis(JOY_AXIS_LEFT_X,command.x)
		axis(JOY_AXIS_TRIGGER_RIGHT,command.y)
		axis(JOY_AXIS_TRIGGER_LEFT,command.z)
		Input.flush_buffered_events()
		player_peak_speed = maxf(player_peak_speed,car.speed)
		highest_gear = maxi(highest_gear,car.gear)
	if ticks==5200:
		check(race.finished and race.results.has(0),"controller axis events drive the player through the sector finish")
		check(player_peak_speed>16.0 and highest_gear>=2,"player reaches racing speed through automatic gears")
		check(race.frozen_result>=1 and race.frozen_result<=race.cars.size(),"sector result records a valid finishing place")
		var restart := InputEventJoypadButton.new()
		restart.button_index = JOY_BUTTON_X
		restart.pressed = true
		Input.parse_input_event(restart)
		Input.flush_buffered_events()
	if ticks==5210:
		check(not race.finished and race.countdown>2.5,"the controller restart button resets the completed sector")
		quit(1 if failures else 0)
