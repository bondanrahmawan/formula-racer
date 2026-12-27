extends SceneTree

# Tyre temperature and wet weather. First the tyre tables and a car on open ground: tyres
# warm with speed and sliding, cool toward the road and much faster in water, grip less when
# cold, and each compound suits its own amount of water. Then races at Monza: rain that starts
# soaks the road and sends rivals in for intermediates, rain that stops dries the racing line
# first, a wet start fits rain tyres, and the panel shows the tyres. Nothing here saves.
const Car := preload("res://src/car/car.gd")
const Tyres := preload("res://src/car/tyres.gd")
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const DT := 1.0/60
const AREA := Vector3(50000,0,0)
var failures := 0
var made: Array[Node] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func wait(seconds: float) -> void:
	for k in range(roundi(seconds/DT)):
		await physics_frame

func run() -> void:
	tables()
	await open_ground()
	for node in made: node.queue_free()
	made.clear()
	await physics_frame
	await races()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func tables() -> void:
	# Each compound is the best choice for its own amount of water.
	var best := func(water: float) -> int:
		var choice := Tyres.SOFT
		for c in [Tyres.HARD,Tyres.INTER,Tyres.WET]:
			if Tyres.road_grip(c,water)>Tyres.road_grip(choice,water): choice = c
		return choice
	print("grip at water 0, 0.45, 0.9: soft %.2f %.2f %.2f, inter %.2f %.2f %.2f, wet %.2f %.2f %.2f" % [Tyres.road_grip(Tyres.SOFT,0),Tyres.road_grip(Tyres.SOFT,0.45),Tyres.road_grip(Tyres.SOFT,0.9),Tyres.road_grip(Tyres.INTER,0),Tyres.road_grip(Tyres.INTER,0.45),Tyres.road_grip(Tyres.INTER,0.9),Tyres.road_grip(Tyres.WET,0),Tyres.road_grip(Tyres.WET,0.45),Tyres.road_grip(Tyres.WET,0.9)])
	check(best.call(0.1)==Tyres.SOFT and best.call(0.45)==Tyres.INTER and best.call(0.9)==Tyres.WET,"slicks suit a dry road, intermediates a damp one and wets standing water")
	check(Tyres.suited(0.1)==Tyres.SOFT and Tyres.suited(0.45)==Tyres.INTER and Tyres.suited(0.9)==Tyres.WET,"the suggested tyre follows the same order")
	check(is_equal_approx(Tyres.road_grip(Tyres.WET,1.0),Car.WET_GRIP),"full wets in standing water keep the grip the rain plans assume")
	check(Tyres.aquaplane_keep(Tyres.SOFT,1.0,70.0)<0.7 and Tyres.aquaplane_keep(Tyres.WET,1.0,60.0)==1.0 and Tyres.aquaplane_keep(Tyres.SOFT,0.4,70.0)==1.0,"slicks float on standing water at speed; wets and a damp road do not")
	check(Tyres.temperature_keep(Tyres.SOFT,95.0)==1.0 and Tyres.temperature_keep(Tyres.SOFT,50.0)<0.9 and Tyres.temperature_keep(Tyres.SOFT,140.0)<0.85,"a tyre grips fully only inside its temperature window")
	check(Tyres.wear_factor(Tyres.INTER,115.0,0.0)>3.0 and Tyres.wear_factor(Tyres.SOFT,95.0,1.0)<0.6,"an overheated tyre wears fast; water slows wear")

func new_car() -> Car:
	var car := Car.new()
	car.setup(Color.RED,{"engine":Sound.engine_sample(true),"engine_off":Sound.engine_sample(false),"exhaust":Sound.exhaust_sample(),"curb":Sound.curb_sample(),"shift":Sound.shift_sample(),"pop":Sound.pop_sample(),"tires":Sound.tire_sample(),"impact":Sound.impact_sample()})
	root.add_child(car)
	made.append(car)
	return car

func start(car: Car, at: Vector3, speed: float, celsius: float, water := 0.0) -> void:
	car.place(at,Vector3(0,0,1),0,0)
	car.prepare(0.0,0.0,0.0)
	car.wetness = water
	car.line_wetness = water
	car.road_c = 30.0
	car.set_tyre_temperature(celsius)
	await physics_frame
	await physics_frame
	if speed>0.0: car.launch_at(speed)

func hold(car: Car, seconds: float, speed: float, steer := 0.0) -> void:
	for k in range(roundi(seconds/DT)):
		car.drive(steer,clampf((speed-car.speed)*0.5,0,1),clampf((car.speed-speed)*0.3,0,1),DT)
		await physics_frame

func mean(values: PackedFloat32Array) -> float:
	return (values[0]+values[1]+values[2]+values[3])*0.25

# Mean sideways acceleration over the second half of 3 s at full right lock at 40 m/s, with
# the tyres held at one temperature.
func corner_at(car: Car, celsius: float) -> float:
	await start(car,AREA+Vector3(-600,0,-600),40.0,celsius)
	var total := 0.0
	for k in range(180):
		car.set_tyre_temperature(celsius)
		car.drive(1.0,clampf((40.0-car.speed)*0.5,0,1),clampf((car.speed-40.0)*0.3,0,1),DT)
		await physics_frame
		if k>=90: total += absf(car.lateral_accel)
	return total/90.0

func open_ground() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(6000,1,6000)
	shape.shape = form
	ground.add_child(shape)
	ground.position = AREA+Vector3(0,-0.5,0)
	root.add_child(ground)
	made.append(ground)
	var car := new_car()
	# Speed warms cold tyres; a stopped car's tyres cool toward the road.
	await start(car,AREA+Vector3(0,0,-2500),50.0,60.0)
	await hold(car,15.0,50.0)
	var cruising := mean(car.tyre_temp)
	await start(car,AREA+Vector3(0,0,-2500),0.0,100.0)
	await hold(car,10.0,0.0)
	var parked := mean(car.tyre_temp)
	print("tyres from 60 C after 15 s at 50 m/s: %.1f C; from 100 C after 10 s stopped: %.1f C" % [cruising,parked])
	check(cruising>70.0,"driving at speed warms the tyres")
	check(parked<95.0 and parked>30.0,"a stopped car's tyres cool toward the road")
	# Sliding through a bend adds heat; water takes it away.
	await start(car,AREA+Vector3(800,0,-800),35.0,80.0)
	await hold(car,6.0,35.0,1.0)
	var cornering := mean(car.tyre_temp)
	await start(car,AREA+Vector3(-800,0,-2500),35.0,80.0)
	await hold(car,6.0,35.0)
	var straight := mean(car.tyre_temp)
	await start(car,AREA+Vector3(1600,0,-2500),35.0,80.0,1.0)
	await hold(car,6.0,35.0)
	var soaked := mean(car.tyre_temp)
	print("tyres from 80 C after 6 s at 35 m/s: full lock %.1f C, straight %.1f C, straight in standing water %.1f C" % [cornering,straight,soaked])
	check(cornering>straight+2.0,"sliding through a bend heats the tyres")
	check(soaked<straight-8.0,"water cools the tyres")
	# Cold tyres grip less.
	var warm := await corner_at(car,95.0)
	var cold := await corner_at(car,40.0)
	print("cornering at 40 m/s: tyres at 95 C %.1f m/s2, at 40 C %.1f m/s2" % [warm,cold])
	check(cold<warm*0.95,"cold tyres corner with less grip")
	# The drying line: a wheel on the rubbered line runs in less water than one off it.
	await start(car,AREA+Vector3(-1600,0,-2500),20.0,90.0)
	car.wetness = 0.8
	car.line_wetness = 0.1
	car.line_lane = 0.0
	await hold(car,0.2,20.0)
	var on_line := mean(car.wheel_water)
	car.line_lane = 6.0
	await hold(car,0.2,20.0)
	var off_line := mean(car.wheel_water)
	print("water under the wheels: on the line %.2f, 6 m from it %.2f" % [on_line,off_line])
	check(on_line<0.2 and off_line>0.7,"the racing line holds less water than the rest of the road")

func races() -> void:
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.laps = 3
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	race.select_circuit("monza",false)
	await physics_frame
	# A dry Time Trial runs on warm slicks, and the panel shows their temperature.
	race.start_session("trial")
	var player := race.cars[0]
	check(player.compound==Tyres.SOFT and absf(player.tyre_temp[0]-Tyres.window_centre(Tyres.SOFT))<1.0,"a Time Trial starts on warm soft tyres")
	race.refresh_hud()
	check(race.hud.condition_label.text.contains("TYRES") and race.hud.condition_label.text.contains("°C"),"the panel shows the tyre temperatures")
	player.fit_new_tyres(Tyres.SOFT)
	race.refresh_hud()
	print("panel on tyres from the blankets: ",race.hud.condition_label.text)
	check(race.hud.condition_label.text.contains("COLD"),"the panel marks cold tyres")
	# A race in changing weather: the rain starts and soaks the road.
	race.profile.options.weather = 3
	race.start_session("race")
	check(race.cars[1].compound==Tyres.SOFT and absf(race.cars[1].tyre_temp[2]-(Tyres.window_centre(Tyres.SOFT)-Race.FORMATION_BELOW))<1.0,"a dry race starts on slicks just below their window, after the formation lap")
	while race.countdown>0: await physics_frame
	race.rain_change_at = race.elapsed+0.5
	await wait(1.0)
	check(race.wet and race.message.contains("Rain starting") and race.rain.emitting,"rain can start during a race")
	await wait(29.0)
	var pavement: ShaderMaterial = race.track.pavement_materials.values()[0]
	print("after 29 s of rain: road water %.2f, line %.2f, shader %.2f" % [race.wetness,race.line_wetness,pavement.get_shader_parameter("wetness")])
	check(race.wetness>0.4 and absf(float(pavement.get_shader_parameter("wetness"))-race.wetness)<0.02,"rain soaks the road and the road shows it")
	var called := 0
	for i in range(1,race.cars.size()):
		if (race.pit_called[i] or race.pit_phase[i]>0 or race.clocks[i].stops>0) and race.next_compound[i]==Tyres.INTER: called += 1
	print("rivals boxing for intermediates: %d of %d" % [called,race.cars.size()-1])
	check(called==race.cars.size()-1,"every rival calls for intermediates as the road gets wet")
	race.refresh_hud()
	check(race.hud.condition_label.text.begins_with("RAIN") and race.hud.condition_label.text.contains("PIT"),"the panel shows the rain and reminds the driver to stop")
	race.pit_called[0] = false
	race.menu.show_page("pit_tyres")
	race.menu_command("box_inter")
	check(race.pit_called[0] and race.next_compound[0]==Tyres.INTER,"the driver can box for intermediates")
	# The rain stops: the racing line dries before the rest of the road.
	race.wetness = 1.0
	race.line_wetness = 1.0
	race.rain_change_at = race.elapsed+0.2
	await wait(20.0)
	print("20 s after the rain stopped: road water %.2f, line %.2f" % [race.wetness,race.line_wetness])
	check(not race.wet and race.line_wetness<race.wetness-0.08,"once the rain stops the racing line dries first")
	race.refresh_hud()
	check(race.hud.condition_label.text.begins_with("DRYING"),"the panel shows the road drying")
	# A wet start: rain tyres for everyone, the player's choice of slicks included.
	race.profile.options.weather = 0
	race.profile.options.start_tyre = Tyres.SOFT
	race.set_weather(true)
	race.start_session("race")
	var on_wets := true
	for car in race.cars:
		if car.compound!=Tyres.WET: on_wets = false
	check(on_wets and is_equal_approx(race.cars[0].tyre_grip(),1.0),"a race in standing water starts on full wets, with the grip the rain plans assume")
	race.profile.options.start_tyre = Tyres.INTER
	race.set_weather(false)
	race.start_session("race")
	check(race.cars[0].compound==Tyres.INTER and race.cars[1].compound==Tyres.SOFT,"in the dry the driver may still choose intermediates")
	check(not race.tyre_suits(Tyres.INTER) and race.tyre_suits(Tyres.HARD),"intermediates do not suit a dry road; any slick does")
