extends SceneTree

# Engine features that new circuits need: altitude (thinner air), night lighting and banked
# bends. Banking is driven on a test-only oval, tests/banked_oval.gd, with one banked and one
# flat bend of the same radius. Nothing here saves.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const Oval := preload("res://tests/banked_oval.gd")
const LIMIT_SECONDS := 150
var race: Race
var failures := 0

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func begin() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	var banks_only := OS.get_cmdline_user_args().has("zandvoort_only")
	if banks_only:
		race.profile.circuit = "zandvoort"
		race.profile.options.grid_size = 22
	root.add_child(race)
	if banks_only:
		race.set_spectate(true)
		race.start_session("race")
		check(race.cars.size()==22,"22-car banking grid")
		await zandvoort_banks()
		race.queue_free()
		await process_frame
		print("FAILURES ",failures)
		quit(1 if failures else 0)
		return
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.keys = Profile.KEYS.duplicate()
	race.profile.pads = Profile.PADS.duplicate()
	race.apply_options()
	race.set_weather(false)
	race.start_rng.seed = 1
	altitude()
	wind()
	night()
	await banking()
	quit(1 if failures else 0)

func altitude() -> void:
	check(is_equal_approx(Track.density_at(0.0),1.0),"air at sea level has full density")
	var mexico := Track.density_at(2240.0)
	print("air density at 2240 m: ",snappedf(mexico,0.001))
	check(mexico>0.79 and mexico<0.81,"air at 2240 m is about 80% of sea level")
	var hot := Track.density_at(0.0,35.0)
	print("air at sea level and 35 °C: ",snappedf(hot,0.001))
	check(absf(hot-288.15/308.15)<0.001,"air at 35 °C is about 6.5% thinner than at 15 °C")
	check(absf(Track.density_at(2240.0,15.0-0.0065*2240.0)-mexico)<0.001,"at the standard temperature for its altitude the air matches the standard atmosphere")
	for id: String in Profile.CIRCUITS:
		race.select_circuit(id,false)
		var track := race.track
		var density := track.air_density
		var lap := track.estimate_plan(track.speed_plan(0.82,0.75),track.line_length)
		track.air_density = 1.0
		track.top_speed = Track.CAR_TOP_SPEED
		var sea_lap := track.estimate_plan(track.speed_plan(0.82,0.75),track.line_length)
		track.air_density = density
		track.top_speed = minf(Track.CAR_TOP_SPEED*pow(density,-1.0/3.0),Track.GEARED_TOP_SPEED)
		print(id,"  altitude ",roundi(track.altitude_m)," m  usual ",track.usual_temp_c," °C  air ",snappedf(density*100,0.1),"%  planned lap ",Profile.clock_time(lap),"  at sea level ",Profile.clock_time(sea_lap))
		check(race.cars.all(func(car) -> bool: return is_equal_approx(car.air_density,density)),"%s every car breathes the circuit's air" % id)
		check(not is_nan(track.usual_temp_c) and is_equal_approx(density,Track.density_at(track.altitude_m,track.usual_temp_c)),"%s air follows its altitude and usual race-day temperature" % id)
		# Against the standard 15 °C at sea level: altitude and warmer air both thin it.
		match id:
			"interlagos": check(density>0.86 and density<0.91,"interlagos air is 9 to 14% thinner")
			"spa": check(density>0.92 and density<0.96,"spa air is 4 to 8% thinner")
			"mexico": check(density>0.72 and density<0.77,"mexico city air is about 25% thinner")
			"spielberg": check(density>0.87 and density<0.91,"red bull ring air is 9 to 13% thinner")
			"hungaroring": check(density>0.92 and density<0.95,"hungaroring air is 5 to 8% thinner")
			_: check(density>0.93,"%s air is within 7%% of sea level" % id)

func night() -> void:
	race.select_circuit("monza",false)
	race.menu.show_page("race_options")
	check(race.profile.options.time_of_day==0 and not race.night,"Time of day starts on Circuit, which is day at Monza")
	check(race.sun.shadow_enabled,"the day sun casts shadows on Standard graphics")
	check(row("Time of day    Circuit (day)"),"the menu says Circuit means day here")
	race.menu.step_option("time_of_day")
	check(race.profile.options.time_of_day==1 and not race.night,"Time of day switches to Day")
	race.menu.step_option("time_of_day")
	var track := race.track
	check(race.profile.options.time_of_day==2 and race.night,"Time of day switches to Night")
	check(track.floodlights!=null and track.floodlights.visible,"floodlight masts stand at night")
	check(race.env.fog_enabled and not race.sun.shadow_enabled and race.sun.sky_mode==DirectionalLight3D.SKY_MODE_LIGHT_ONLY,"night has dark mist, no sun shadow and no sun in the sky")
	var masts := track.floodlight_count
	var nearest := INF
	for child in track.floodlights.get_children():
		# The glow halos sit on the mast heads, so the masts alone measure the clearance.
		if not child is MeshInstance3D:
			continue
		var vertices: PackedVector3Array = (child as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for k in range(0,vertices.size(),6):
			for j in range(0,track.centres.size(),3):
				var c := track.centres[j]
				nearest = minf(nearest,Vector2(c.x-vertices[k].x,c.z-vertices[k].z).length())
	print("monza floodlight masts ",masts,"  nearest part to the centreline ",snappedf(nearest,0.1)," m")
	check(masts>=80,"monza has floodlights all round the lap")
	check(nearest>track.half_width+4.0,"no floodlight part stands over the road or curbs")
	race.set_weather(true)
	check(race.night and race.env.fog_density>0.005 and race.rain.emitting,"rain at night thickens the mist")
	race.set_weather(false)
	race.select_circuit("spa",false)
	check(race.night and race.track.floodlights!=null and race.track.floodlights.visible,"night carries over to the next circuit")
	race.menu.step_option("time_of_day")
	check(race.profile.options.time_of_day==0 and not race.night,"Circuit means day at Spa")
	check(race.track.floodlights.visible==false,"floodlights hide by day")
	race.track.night_race = true
	race.refresh_night()
	race.menu.show_page("race_options")
	check(race.night and row("Time of day    Circuit (night)"),"Circuit runs a night race at night")
	race.track.night_race = false
	race.refresh_night()
	check(not race.night and race.sun.shadow_enabled,"day returns with sun shadows")
	check(Profile.DEFAULTS.time_of_day==0 and Profile.TIME_NAMES.size()==3,"Time of day is a saved setting")
	race.select_circuit("bahrain",false)
	race.menu.show_page("race_options")
	check(race.track.night_race and race.night and race.track.floodlights!=null and race.track.floodlights.visible,"Bahrain is a night race under floodlights")
	check(row("Time of day    Circuit (night)"),"the menu says Circuit means night at Bahrain")
	race.menu.step_option("time_of_day")
	check(race.profile.options.time_of_day==1 and not race.night,"Day overrides the night race")
	race.menu.step_option("time_of_day")
	race.menu.step_option("time_of_day")
	race.select_circuit("monza",false)
	check(race.profile.options.time_of_day==0 and not race.night,"Circuit returns to day at Monza")
	race.select_circuit("jeddah",false)
	check(race.track.night_race and race.night and race.track.floodlights!=null and race.track.floodlights.visible,"Jeddah is a night race under floodlights")
	# Turn 13 is a long left-hander, so its outside, the high side, is on the right: a positive slope.
	var turn_13: Vector2 = race.track.bends[12]
	var slope: float = race.track.bank_at((turn_13.x+turn_13.y)*0.5)
	print("jeddah turn 13: bank ",snappedf(rad_to_deg(slope),0.1)," deg")
	check(absf(rad_to_deg(slope)-12.0)<0.5,"jeddah turn 13 is banked at 12 degrees, rising toward the outside")
	race.select_circuit("monza",false)

func row(prefix: String) -> bool:
	return Array(race.menu.captions()).any(func(text: String) -> bool: return text.begins_with(prefix))

func banking() -> void:
	await zandvoort_banks()
	race.profile.options.laps = 2
	race.load_course(Oval)
	race.grid_order.clear()
	race.reset_grid()
	var track := race.track as Oval
	await physics_frame
	await physics_frame
	var banked := track.bends[0]
	var flat := track.bends[1]
	var banked_apex := (banked.x+banked.y)*0.5
	var flat_apex := (flat.x+flat.y)*0.5
	var outside := track.outside_of(banked)
	var rise := track.road(banked_apex,outside*track.bank_reach).y-track.road(banked_apex,-outside*track.bank_reach).y
	var expected := 2*track.bank_reach*tan(deg_to_rad(Oval.BANK_DEGREES))
	print("banked bend: outside edge ",snappedf(rise,0.01)," m above the inside (",snappedf(expected,0.01)," m planned)")
	check(absf(rise-expected)<0.1,"the banked bend raises its outside edge")
	var flat_rise := track.road(flat_apex,track.bank_reach).y-track.road(flat_apex,-track.bank_reach).y
	check(absf(flat_rise)<0.01,"the flat bend stays level")
	check(track.surface_up(banked_apex).dot(Vector3.UP)<cos(deg_to_rad(Oval.BANK_DEGREES-1.0)),"the surface leans in the banked bend")
	# Wheel rays must land on the visible surface, across the road, curbs and verge.
	var space := race.get_world_3d().direct_space_state
	var worst := 0.0
	var worst_at := ""
	for station in [banked.x-20,banked.x+10,banked_apex,banked.y-10,flat_apex]:
		for lane in [-12.5,-10.0,-9.55,-8.0,-4.0,0.0,4.0,8.0,9.55,10.0,12.5]:
			var surface := track.road(station,lane)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(surface+Vector3.UP*4,surface-Vector3.UP*4))
			if hit.is_empty():
				worst = INF
				continue
			if absf(hit.position.y-surface.y)>worst:
				worst = absf(hit.position.y-surface.y)
				worst_at = "station %.1f lane %.2f" % [station,lane]
	print("largest gap between the drawn road and its collision ",snappedf(worst*100,0.1)," cm at ",worst_at)
	check(worst<0.05,"the collision surface follows the banked road")
	var banked_plan := track.target_speed(banked_apex)
	var flat_plan := track.target_speed(flat_apex)
	print("rival plan through the 70 m bends: banked ",snappedf(banked_plan*3.6,1)," km/h, flat ",snappedf(flat_plan*3.6,1)," km/h")
	check(banked_plan>flat_plan*1.2,"the rivals plan to carry more speed through the banked bend")
	# Every car, the player on the rival logic, races two laps.
	race.start_session("race")
	var ticks := 0
	var widest := 0.0
	var player_banked := 0.0
	var player_flat := 0.0
	var fastest_banked := 0.0
	while ticks<60*LIMIT_SECONDS:
		var command := race.rival_input(race.cars[0])
		axis(JOY_AXIS_LEFT_X,command.x)
		axis(JOY_AXIS_TRIGGER_RIGHT,command.y)
		axis(JOY_AXIS_TRIGGER_LEFT,command.z)
		Input.flush_buffered_events()
		await physics_frame
		ticks += 1
		var done := true
		for i in range(race.cars.size()):
			var car := race.cars[i]
			widest = maxf(widest,absf(car.lane))
			if race.clocks[i].lap<3: done = false
			var at := fposmod(car.s,track.length_m)
			if race.clocks[i].lap==2 and absf(at-banked_apex)<4:
				fastest_banked = maxf(fastest_banked,car.speed)
				if i==0: player_banked = car.speed
			if i==0 and race.clocks[i].lap==2 and absf(at-flat_apex)<4: player_flat = car.speed
		if done: break
	var recoveries := 0
	for clock in race.clocks: recoveries += clock.recoveries
	var contacts := 0
	for car in race.cars: contacts += car.car_contacts
	print("second lap: player ",snappedf(player_banked*3.6,1)," km/h at the banked apex, ",snappedf(player_flat*3.6,1)," km/h at the flat apex; fastest car at the banked apex ",snappedf(fastest_banked*3.6,1)," km/h")
	print("widest lane ",snappedf(widest,0.1)," m  recoveries ",recoveries,"  car-to-car contacts ",contacts,"  seconds ",snappedf(ticks/60.0,0.1))
	check(ticks<60*LIMIT_SECONDS,"every car completes two laps of the oval")
	check(recoveries==0,"no car needs a recovery on the oval")
	check(widest<track.half_width+1.1,"every car stays on the road or curb through both bends")
	check(player_banked>player_flat*1.2,"the banking lets the car corner over 20% faster")
	check(player_banked>banked_plan*0.92,"the car reaches the planned banked speed")

# Zandvoort's two banked bends: their angle, their high side on the outside, and wheel rays
# landing on the drawn road across and around them.
func zandvoort_banks() -> void:
	if race.profile.circuit!="zandvoort": race.select_circuit("zandvoort",false)
	# The new circuit's collision reaches the physics world on the next physics frames.
	await physics_frame
	await physics_frame
	var track := race.track
	var space := race.get_world_3d().direct_space_state
	var worst := 0.0
	var worst_at := ""
	var edge_misses := 0
	# Each bend's tilt from edge to edge at its middle, in degrees as AHN measures the real road,
	# positive where the right side is higher.
	var surveyed := [-7.0,-3.0,13.0,5.4,-5.0,-5.7,-1.8,-2.4,1.6,4.0,-5.9,-17.2]
	check(track.bends.size()==surveyed.size(),"zandvoort has twelve bends")
	for i in range(track.bends.size()):
		var at: float = (track.bends[i].x+track.bends[i].y)*0.5
		var reach := track.half_width
		var tilt := rad_to_deg(atan((track.road(at,reach).y-track.road(at,-reach).y)/(2.0*reach)))
		print("zandvoort bend ",i+1," tilts ",snappedf(tilt,0.1)," deg, surveyed ",surveyed[i])
		check(absf(tilt-surveyed[i])<0.6,"zandvoort bend %d tilts as surveyed" % (i+1))
	# Hugenholtz steepens toward the outside, the Arie Luyendyk is an even slope.
	for spec in [[2,10.0,17.0,"Hugenholtz"],[11,17.2,17.2,"Arie Luyendyk"]]:
		var bend: Vector2 = track.bends[spec[0]]
		var middle := (bend.x+bend.y)*0.5
		var slope := track.bank_at(middle)
		var high := track.road(middle,track.bank_reach*signf(slope)).y-track.road(middle,-track.bank_reach*signf(slope)).y
		print("zandvoort ",spec[3],": bank ",snappedf(rad_to_deg(absf(slope)),0.1)," deg, outside edge ",snappedf(high,0.01)," m above the inside")
		var centre := track.road(middle).y
		var inner := rad_to_deg(atan((centre-track.road(middle,-signf(slope)*6).y)/6))
		var outer := rad_to_deg(atan((track.road(middle,signf(slope)*6).y-centre)/6))
		print("  inside half ",snappedf(inner,0.1)," deg, outside half ",snappedf(outer,0.1)," deg")
		check(absf(inner-float(spec[1]))<1.0 and absf(outer-float(spec[2]))<1.0,"zandvoort %s cross section" % spec[3])
		# The outside of the bend is on the side the road turns away from, judged over its first
		# 20 m: Hugenholtz turns nearly half a circle, so its entry and exit do not tell.
		var a := track.direction(bend.x+5)
		var b := track.direction(bend.x+25)
		var outside := 1.0 if Vector2(a.x,a.z).cross(Vector2(b.x,b.z))<0 else -1.0
		check(signf(slope)==outside,"zandvoort %s rises toward the outside" % spec[3])
		for station in range(int(bend.x)-80,int(bend.y)+80,8):
			for lane in [-12.5,-9.55,-6.0,-2.0,0.0,2.0,6.0,9.55,12.5]:
				if track.paved_pit_side(station)>0.0 and lane*track.pit_side>8.0: continue
				var surface := track.road(station,lane)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(surface+Vector3.UP*4,surface-Vector3.UP*4))
				if hit.is_empty():
					# A ray exactly on the shared edge of two collision triangles can pass between
					# them; 2 cm away it must land.
					edge_misses += 1
					surface = track.road(station+0.02,lane+0.02)
					hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(surface+Vector3.UP*4,surface-Vector3.UP*4))
				var gap := INF if hit.is_empty() else absf(hit.position.y-surface.y)
				if gap>worst:
					worst = gap
					worst_at = "station %d lane %.2f" % [station,lane]
	print("zandvoort largest gap between the drawn road and its collision ",snappedf(worst*100,0.1)," cm at ",worst_at,"; rays exactly on a triangle edge that passed through ",edge_misses)
	check(worst<0.05,"zandvoort's collision surface follows its banked bends")

func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)

# Wind: the plan follows the car's speed through the air along each stretch of the lap.
func wind() -> void:
	race.select_circuit("monza",false)
	var track := race.track
	var still_lap := track.estimate_plan(track.speed_plan(0.82,0.75),track.line_length)
	check(is_equal_approx(Track.balance_speed(0.02,14.3,0.0028,0.0),sqrt(14.3/(0.02-0.0028))),"in still air a bend's speed limit is the closed-form one")
	var straight := track.direction(Track.LINE)
	race.session_wind = -Vector3(straight.x,0,straight.z).normalized()*5.0
	race.set_weather(false)
	var main := floori(Track.LINE/Track.STEP)
	var windy_lap := track.estimate_plan(track.speed_plan(0.82,0.75),track.line_length)
	print("monza, 5 m/s headwind on the main straight: top speed there ",snappedf(track.top_at(main)*3.6,0.1)," km/h (still air ",snappedf(track.top_speed*3.6,0.1),"), planned lap ",Profile.clock_time(windy_lap)," (still air ",Profile.clock_time(still_lap),")")
	print("  banner: ",race.air_report)
	check(absf(track.tail_at(main)+5.0)<0.3,"the plan sees the headwind along the main straight")
	check(track.top_at(main)<track.top_speed-1.0,"a headwind lowers the plan's top speed on that straight")
	check(windy_lap!=still_lap and absf(windy_lap-still_lap)<still_lap*0.01,"a 5 m/s wind changes the planned lap by under 1%")
	check(race.cars.all(func(car) -> bool: return car.wind.is_equal_approx(track.wind)),"every car feels the circuit's wind")
	check(race.air_report.contains("headwind on the main straight") and race.air_report.contains("18 km/h"),"the start banner names the wind and its direction")
	race.calm_air()
	race.set_weather(false)
	check(track.tailwinds.is_empty() and race.air_report.contains("still air"),"calm air leaves no wind in the plan")
