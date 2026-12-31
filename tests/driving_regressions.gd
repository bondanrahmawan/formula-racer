extends SceneTree

const Race := preload("res://src/race/race.gd")
const Track := Race.Track
const Car := preload("res://src/car/car.gd")
const Guide := preload("res://src/race/racing_guide.gd")
const DT := 1.0/60.0
var race: Race
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else:
		push_error(label)
		failures += 1

func run() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.random_faults = false
	race.profile.persist = false
	race.profile.options = race.profile.DEFAULTS.duplicate()
	race.profile.pads = race.profile.PADS.duplicate()
	race.profile.options.grid_size = 22
	race.apply_options()
	race.select_circuit("monaco",false)
	race.set_weather(false)
	race.start_session("race")
	check(race.cars.size()==22,"22 cars on grid")
	race.set_physics_process(false)
	race.countdown = 0
	var dust := race.effects.dust
	check(race.cars.all(func(car: Car) -> bool: return dust.has(car) and not dust[car].emitting),"grid cars have idle dust emitters before braking")
	check(dust[race.cars[0]].draw_pass_1==dust[race.cars[1]].draw_pass_1 and dust[race.cars[0]].process_material!=dust[race.cars[1]].process_material,"cars share the dust sprite and keep independent particle motion")
	await boundaries()
	air()
	controls()
	aids()
	guide()
	surface_response()
	traffic_parity()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func traffic_parity() -> void:
	if not race.cars[0].native_wheels or not ClassDB.class_has_method(&"FormulaWheels",&"traffic"): return
	race.countdown = 0
	check(race.cars.size()==22,"22 cars in traffic parity test")
	if race.cars.size()!=22: return
	const T := Race.Traffic
	var lap := race.track.length_m
	var stations := [-156.0,-150.0,-95.0,-40.0,-12.0,-1.0,0.0,0.1,1.0,5.0,10.5,
		11.0,12.0,22.0,39.9,40.0,95.0,150.0,151.0,lap-5.0,lap+3.0,2.0*lap+9.0]
	# Test both search radii, including the circuit seam and cars off line.
	if ClassDB.class_has_method(&"FormulaWheels",&"project_grid"):
		var same := true
		for pass_index in range(32):
			for i in range(race.cars.size()):
				var car := race.cars[i]
				car.s = float(stations[i])+lap*pass_index/32.0
				car.position = race.track.road(car.s+(i%5-2)*3.8,(i%9-4)*3.1)
			if not race.project_grid():
				same = false
				break
			for i in range(race.cars.size()):
				var car := race.cars[i]
				if race._projection[Race.GridProjection.RESULT+i]!=race.track.progress(car.position,car.s):
					same = false
		check(same,"704 native grid projections match the original search exactly")
	var forward := Vector3(0,0.1,1).normalized()
	for i in range(race.cars.size()):
		var car := race.cars[i]
		var s: float = stations[i]
		var lane := 0.73*(i%4)
		car.place(forward*wrapf(s,-lap/2,lap/2)*0.85+Vector3.RIGHT*lane,forward,s,lane)
		car.speed = 30.0
		car.linear_velocity = forward*(2.3+(i%6)*1.5)
	race.cars[4].visible = false
	race.cars[8].collision_layer = 0
	race.cars[0].native_wheels = false
	race.update_air()
	var tow := PackedFloat64Array()
	var wake := PackedFloat64Array()
	for car in race.cars:
		tow.append(car.tow)
		wake.append(car.wake)
	race.cars[0].native_wheels = true
	race.update_air()
	check(race._batched_traffic,"native traffic on the full grid")
	if not race._batched_traffic: return
	var batch := race._traffic
	var count := race.cars.size()
	var same_air := true
	var same_neighbors := true
	for i in range(count):
		same_air = same_air and tow[i]==race.cars[i].tow and wake[i]==race.cars[i].wake
		var used := 0
		for j in range(count):
			var gap := race._traffic_gaps[i*count+j]
			if i==j or gap<=-95.0 or gap>150.0: continue
			var k := i*count+used
			var close := gap
			if absf(gap)<40:
				close = signf(gap)*minf(absf(gap),race.cars[i].global_position.distance_to(race.cars[j].global_position))
			same_neighbors = same_neighbors and batch[T.INDEX+k]==j and batch[T.GAP+k]==gap and batch[T.CLOSE+k]==close
			used += 1
		same_neighbors = same_neighbors and batch[T.NEIGHBORS+i]==used
	check(same_air,"identical tow and wake across lap boundaries")
	check(same_neighbors,"identical candidate order, wrapped gaps and close distances")

func boundaries() -> void:
	var track := race.track
	var car := race.cars[0]
	for curb in [false,true]:
		var station := track.LINE+track.pit_to+20.0
		var side := -track.pit_side
		while station<track.length_m and not (track.curb_at(station-4,side)==curb and track.curb_at(station,side)==curb and track.curb_at(station+4,side)==curb):
			station += track.STEP
		check(station<track.length_m,"found Monaco test section")
		var edge := track.edge_at(station,side)+track.kerb_width(station,side)
		for delta in [-0.15,0.15]:
			race.countdown = 0
			var lane: float = side*(edge+delta)
			car.place(track.road(station,lane),track.direction(station),station,lane,track.surface_up(station))
			race.clocks[0].last_legal = station
			race.clocks[0].was_outside = false
			race.update_progress(0,DT)
			check(race.clocks[0].was_outside==(delta>0),"Monaco lap limit at %.2f m with curb %s" % [edge,curb])
		race.countdown = 1.0
		var lane := side*(track.edge_at(station,side)-0.35)
		car.place(track.road(station,lane),track.direction(station),station,lane,track.surface_up(station))
		for tick in range(12):
			await physics_frame
			race.update_progress(0,DT)
			car.drive(0,0,1,DT)
		if curb:
			check(car.wheel_surface.count(Car.ROAD)==2 and car.wheel_surface.count(Car.CURB)==2,"Monaco wheels straddling a kerb")
		else:
			check(car.wheel_surface.count(Car.ROAD)==4 and car.surface_grip.count(1.0)==2,"two wheels on concrete beside Monaco asphalt")

func air() -> void:
	var follower := race.cars[0]
	var leader := race.cars[1]
	var forward := Vector3(0,0.1,1).normalized()
	follower.place(Vector3.ZERO,forward,100,0)
	leader.place(forward*40.0,forward,140,0)
	follower.speed = 30.0
	leader.linear_velocity = forward*30.0
	race.update_air()
	check(follower.tow>0.0,"moving leader gives tow up a 10 percent grade across 4 m of elevation")
	leader.position = follower.position+forward*10.0
	leader.s = 110
	race.update_air()
	check(follower.wake>0.0,"nearby moving leader gives dirty air")
	leader.linear_velocity = Vector3.ZERO
	race.update_air()
	check(follower.tow==0 and follower.wake==0,"stationary leader gives neither tow nor dirty air")
	leader.linear_velocity = forward*30.0
	leader.s += race.track.length_m*0.5
	race.update_air()
	check(follower.tow==0 and follower.wake==0,"car on a different section gives no tow")

func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func controls() -> void:
	race.profile.options.dead_zone = 0.30
	race.profile.bind_controls()
	for sensitivity in [0.5,1.5]:
		race.profile.options.sensitivity = sensitivity
		for direction in [-1.0,1.0]:
			axis(JOY_AXIS_LEFT_X,direction)
			check(is_equal_approx(race.driver(DT).x,direction),"stick reaches full lock at response %s in direction %s" % [sensitivity,direction])
		axis(JOY_AXIS_LEFT_X,0.85)
		check(race.driver(DT).x>0 and race.driver(DT).x<1,"partial stick retains steering travel")
	axis(JOY_AXIS_LEFT_X,0.12)
	axis(JOY_AXIS_TRIGGER_LEFT,0.25)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.25)
	var command := race.driver(DT)
	check(command.x==0 and command.y>0 and command.y<0.3 and command.z>0 and command.z<0.3,"stick dead zone suppresses drift and preserves light throttle and brake")
	# Worn triggers that rest at 10% leave both pedals fully released.
	axis(JOY_AXIS_TRIGGER_LEFT,0.10)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.10)
	command = race.driver(DT)
	check(command.y==0 and command.z==0,"triggers resting at 10% leave the pedals released")
	axis(JOY_AXIS_TRIGGER_LEFT,1.0)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	command = race.driver(DT)
	check(command.y==1 and command.z==1,"full trigger travel gives full throttle and brake")
	axis(JOY_AXIS_TRIGGER_LEFT,0.0)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	# A worn trigger that rests at 30% is measured from there: released it gives no brake, and
	# fully pressed it gives full brake.
	race.pedals.rest.brake = 0.3
	axis(JOY_AXIS_TRIGGER_LEFT,0.3)
	var worn_rest := race.pedals.value("brake")
	axis(JOY_AXIS_TRIGGER_LEFT,1.0)
	var worn_full := race.pedals.value("brake")
	axis(JOY_AXIS_TRIGGER_LEFT,0.0)
	race.pedals.rest.brake = 0.0
	check(worn_rest==0.0 and worn_full==1.0,"a trigger worn to rest at 30% gives no brake released and full brake pressed")
	race.profile.pads.left = JOY_BUTTON_A
	race.profile.pads.right = JOY_BUTTON_B
	race.profile.bind_controls()
	race.grid_intro = 0
	race.hud.using_pad = true
	check(race.control_hints().contains("A / B  Steer"),"steering hint uses remapped controls")

func aids() -> void:
	var car := race.cars[0]
	car.place(Vector3.ZERO,Vector3.FORWARD,0,0)
	car.speed = 65
	car.linear_velocity = Vector3.FORWARD*car.speed
	car.fit_new_tyres(Car.Tyres.SOFT)
	car.set_tyre_temperature(95)
	car.wheel_grounded.fill(true)
	car.wheel_normal.fill(Vector3.UP)
	car.wheel_surface.fill(Car.ROAD)
	car.wheel_water.fill(0)
	var dry := car.cornering_accel()
	var dry_lock := car.steer_limit()
	for surface in [Car.GRASS,Car.GRAVEL]:
		car.wheel_surface.fill(surface)
		check(car.cornering_accel()<dry*0.65 and car.steer_limit()<dry_lock,"aids account for surface %d" % surface)
	car.wheel_surface.fill(Car.ROAD)
	car.wear.fill(1)
	check(car.cornering_accel()<dry*0.75,"aids account for worn tires")
	car.wear.fill(0)
	car.wheel_water.fill(1)
	check(car.cornering_accel()<dry*0.35,"aids account for standing water and aquaplaning off the dry line")

func guide() -> void:
	var track := race.track
	race.profile.setups[race.profile.circuit] = Car.CarSetup.make(1,Car.CarSetup.LONG)
	race.refresh_guide()
	var usual := track.default_setup()
	var wrong := Guide.reached_speeds(track,race.player_plan)
	track.set_setup(race.player_setup())
	var expected := Guide.reached_speeds(track,race.player_plan)
	var kinds := Guide.classify(track,race.player_plan)
	track.set_setup(usual)
	check(wrong!=expected and race.guide.reached==expected and race.guide.kinds==kinds,"guide colors and speed trace use the player's gearing and wings")
	race.telemetry.record(race.cars[0],track.length_m,0.0,track.length_m)
	race.telemetry.best = race.telemetry.lap
	var graph := race.telemetry_graph()
	var trace_ok := true
	for i in range(graph.planned.size()):
		var v := track.sample(expected,track.LINE+i*race.Telemetry.BIN)
		if not is_equal_approx(graph.planned[i],v): trace_ok = false
	check(trace_ok and graph.planned.size()==race.Telemetry.samples(race.telemetry.best),"time trial graph samples the custom setup speed trace")
	var dry := race.player_plan.duplicate()
	race.rain_change_at = -1
	var clear_light := race.sun.light_energy
	race.rain_change_at = race.elapsed
	race.update_weather(0.0)
	check(race.wet and is_equal_approx(race.sun.light_energy,clear_light),"rain begins while the sky is still clear")
	race.update_weather(Race.SKY_CHANGE_SECONDS*0.5)
	const RAIN_DAYLIGHT := 0.45
	check(race.sun.light_energy<clear_light and race.sun.light_energy>RAIN_DAYLIGHT,"the daylight dims gradually into rain")
	race.update_weather(Race.RAIN_SOAK)
	check(is_equal_approx(race.sun.light_energy,RAIN_DAYLIGHT),"the sky reaches the rain lighting")
	var soaked := race.player_plan.duplicate()
	var corner := 0
	for i in range(dry.size()):
		if dry[i]-soaked[i]>dry[corner]-soaked[corner]: corner = i
	check(soaked[corner]<dry[corner]-1.0,"rain lowers corner speeds during a dry-start race")
	race.cars[0].fit_new_tyres(Car.Tyres.WET)
	race.refresh_guide()
	check(race.player_plan[corner]>soaked[corner] and race.player_plan[corner]<dry[corner],"pit tire change uses current standing water")
	race.cars[0].fit_new_tyres(Car.Tyres.SOFT)
	race.rain_change_at = race.elapsed
	race.update_weather(0.0)
	race.update_weather(Race.SKY_CHANGE_SECONDS*0.5)
	check(not race.wet and race.sun.light_energy>RAIN_DAYLIGHT and race.sun.light_energy<clear_light,"the sky clears gradually after rain")
	race.update_weather(Race.DRY_LINE)
	check(is_equal_approx(race.sun.light_energy,clear_light),"dry daylight returns")
	check(race.player_plan==dry and track.car_setup==usual,"drying restores the dry guide and preserves the rival setup")

# Exercise individual contacts on real Monza profiles after the driving checks.
func surface_response() -> void:
	race.select_circuit("monza",false)
	race.start_session("race")
	check(race.cars.size()==22,"surface checks on a 22-car grid")
	var car := race.cars[0]
	var track := race.track
	var samples := {}
	var ridge := Vector2.ZERO
	var absorber := Vector2.ZERO
	for side: float in [-1,1]:
		for i in range(track.centres.size()-1):
			var station := (i+0.5)*Track.STEP
			var cell := track.boundaries.at(station,side)
			var edge := track.edge_at(station,side)
			var width := track.kerb_width(station,side)
			if cell.kind==Track.Boundary.Kerb.SAUSAGE and cell.height(3,0.5)>0.09:
				ridge = Vector2(station,side*(edge+0.75*width))
			if cell.wall_keep<0.8:
				absorber = Vector2(station,side*(cell.wall-1.5))
			var start := edge+width
			for k in range(4):
				var end := (cell.ends[k]+cell.next_ends[k])*0.5
				if end-start>0.1:
					var distance := (start+end)*0.5
					samples[cell.surface(distance,0.5)] = Vector2(station,side*distance)
				start = end
	var drag := {}
	for layer: int in samples:
		var spot: Vector2 = samples[layer]
		var edge := track.edge_at(spot.x,spot.y)
		car._rolling_resistance[0] = 0
		car.surface_grip[0] = 1
		car.boundary_contact(0,spot.x,spot.y,edge,0,3000)
		var dry := car.surface_grip[0]
		drag[layer] = car._rolling_resistance[0]
		if layer in [Track.Boundary.Ground.SHALLOW,Track.Boundary.Ground.DEEP]:
			check(car.wheel_surface[0]==Car.GRAVEL and car.deep_gravel[0]==(layer==Track.Boundary.Ground.DEEP),"only deep gravel can strand a car")
		if layer in [Track.Boundary.Ground.GRASS,Track.Boundary.Ground.TURF,Track.Boundary.Ground.PAINT]:
			car.boundary_contact(0,spot.x,spot.y,edge,1,3000)
			check(car.surface_grip[0]<dry,"wet surface reduces grip on layer "+str(layer))
	check(drag.get(Track.Boundary.Ground.DEEP,0)>drag.get(Track.Boundary.Ground.SHALLOW,INF),"deep gravel slows more than shallow")
	check(ridge!=Vector2.ZERO and absorber!=Vector2.ZERO,"anti-cut ridge and absorbing wall on Monza")
	var edge := track.edge_at(ridge.x,ridge.y)
	car.speed = 50
	car.boundary_contact(0,ridge.x,ridge.y,edge,0,3000)
	var hit := car.floor_damage
	car.boundary_contact(0,ridge.x,ridge.y,edge,0,3000)
	check(hit>0 and hit==car.floor_damage,"one floor damage event per fast ridge crossing")
	car.s = absorber.x
	car.lane = absorber.y
	var wall := track.get_node("TyreWalls").get_child(0)
	car.take_hit(Vector3.ZERO,Vector3.BACK,0,10,wall)
	check(car.last_hit>0 and car.last_hit<10,"absorbing wall reduces damage impulse")
