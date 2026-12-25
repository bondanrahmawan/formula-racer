extends Node

const Sound := preload("res://src/car/motor_sound.gd")
const Car := preload("res://src/car/car.gd")
const PA := "res://src/race/grandstand_pa.wav"
# In pavement mix order, relative to normal rolling noise.
const TEXTURE := [0.82,1.16,1.09,1.28,0.72,1.13,1.21]
var voices := {}
var listener: Car
var reflection := Vector4.ZERO
var previous_s := 0.0
var previous_bump := 0.0
var scan := 0.0
var next_pa := 0.0
var distant: Car
# How hard the floor scrapes the road, 0 to 1, smoothed so each touch swells and fades.
var scrape := 0.0
var rival_scrape := 0.0
# The same for a car dragging along a barrier or another car.
var grind := 0.0
var rival_grind := 0.0
# The nearest rival making a noise on the ground or a barrier.
var rival: Car
# Each car's flat tyres, lost wings and failed engine when last looked at, so each new one is heard once.
var known := {}

# One-off sounds and their length in seconds; every other sound loops.
const ONCE := {"joint":0.25,"spring":0.25,"puncture":0.9,"snap":0.4,"fail":1.7,"radio":0.15,"cork":0.2}
# Two resonances in hertz, each followed by how long it rings (0 to 1).
const RINGS := {"floor":Vector4(1900,0.92,3300,0.90),"rub":Vector4(540,0.95,1350,0.93),"snap":Vector4(1150,0.95,2700,0.93),"fail":Vector4(330,0.985,870,0.97)}
# Voices heard from a place in the world: how far away each keeps its full level, and its range.
const PLACED := {"diesel":Vector2(32,155),"motor":Vector2(105,480),"pa":Vector2(32,155),
	"rival_grass":Vector2(8,60),"rival_gravel":Vector2(8,60),"rival_floor":Vector2(8,60),"rival_rub":Vector2(8,60),
	"puncture":Vector2(12,120),"snap":Vector2(12,120),"fail":Vector2(12,120)}
const VOICES := ["grass","water","paint","rain","floor","joint","spring","rub","flap","diesel","motor","pa","rival_grass","rival_gravel","rival_floor","rival_rub","puncture","snap","fail"]
# A floor strike grinds for this many milliseconds, about as long as its sparks fly.
const STRIKE_MS := 170
static var bank := {}

# Each sound is generated once and shared by the race, the replay, the radio and the podium.
static func stream(kind: String) -> AudioStreamWAV:
	if not bank.has(kind):
		match kind:
			"gravel": bank[kind] = Sound.gravel_sample()
			"wind": bank[kind] = Sound.wind_sample()
			"flap": bank[kind] = Sound.flat_sample()
			_: bank[kind] = sample(kind)
	return bank[kind]

# Filtered noise for continuous contact, decaying resonances for strikes. Nothing starts at full
# volume: noise that does is heard as a gunshot, and many small ones as radio static.
static func sample(kind: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var length := float(ONCE.get(kind,3.0 if kind in ["grass","floor","rub","rain"] else 1.0))
	var fade := 0 if ONCE.has(kind) else 800
	var raw := PackedFloat32Array()
	raw.resize(int(Sound.RATE*length)+fade)
	var low := 0.0
	var mid := 0.0
	var drop := 0.0
	var tap := 0.0
	var swell := 0.7
	var swell_to := 0.7
	var grain := 0.0
	var knock := 0.0
	var next_knock := 0.0
	var ring := Vector4.ZERO
	var tuning: Vector4 = RINGS.get(kind,Vector4.ZERO)
	var bend := Vector4(2*tuning.y*cos(TAU*tuning.x/Sound.RATE),tuning.y*tuning.y,2*tuning.w*cos(TAU*tuning.z/Sound.RATE),tuning.w*tuning.w)
	for i in range(raw.size()):
		var t := float(i)/Sound.RATE
		var noise := rng.randf_range(-1,1)
		low += 0.055*(noise-low)
		mid += 0.42*(noise-mid)
		match kind:
			"grass":
				# Blades brushing the floor over a soft earth rumble. The swells come at random
				# intervals: a steady beat sounds like a motor.
				if rng.randf()<0.0004: swell_to = rng.randf_range(0.45,1.0)
				swell += 0.0012*(swell_to-swell)
				grain += 0.2*(noise-grain)
				raw[i] = low*1.1+(grain-low)*0.75*swell
			"water","rain":
				# Each drop's tap rises over a few milliseconds and dies away.
				if rng.randf()<0.0035: drop = minf(1.0,drop+rng.randf_range(0.25,0.9))
				drop *= 0.991
				tap += 0.035*(drop-tap)
				raw[i] = (noise-mid)*0.42+low+0.3*mid*tap if kind=="water" else (mid-low)*tap*1.5+low*0.25
			"paint":
				grain += 0.3*(noise-grain)
				raw[i] = (grain-low)*0.9
			"floor":
				# The titanium skid grinding on asphalt: noise through two broad metallic
				# resonances, 1.9 and 3.3 kHz, roughened by the stones in the surface.
				grain += 0.02*(noise-grain)
				ring = Vector4(bend.x*ring.x-bend.y*ring.y+0.1*noise,ring.x,bend.z*ring.z-bend.w*ring.w+0.1*noise,ring.z)
				raw[i] = (ring.x+0.8*ring.z+0.12*mid)*clampf(0.65+4.0*grain,0.2,1.2)
			"rub":
				# Bodywork dragged along a barrier: lower than the floor, and it judders.
				grain += 0.008*(noise-grain)
				ring = Vector4(bend.x*ring.x-bend.y*ring.y+0.055*noise,ring.x,bend.z*ring.z-bend.w*ring.w+0.055*noise,ring.z)
				raw[i] = (0.5*ring.x+0.6*ring.z+0.5*low)*clampf(0.6+7.0*grain,0.15,1.3)
			"joint": raw[i] = (1.0-exp(-140*t))*exp(-30*t)*(0.75*sin(540*t)+1.1*low)
			"spring": raw[i] = (1.0-exp(-110*t))*exp(-21*t)*(0.8*sin(460*t)+low)
			"puncture":
				# A dull pop, then the air rushing out.
				raw[i] = (1.0-exp(-160*t))*exp(-26*t)*(0.7*sin(590*t)+low)+0.6*(noise-mid)*(1.0-exp(-40*t))*exp(-4.6*t)
			"snap":
				# Carbon fibre cracking: a few splinters, each weaker than the last.
				if t>=next_knock and next_knock<0.22:
					drop = 1.0-next_knock*3.2
					next_knock += rng.randf_range(0.025,0.07)
				drop *= 0.995
				tap += 0.03*(drop-tap)
				ring = Vector4(bend.x*ring.x-bend.y*ring.y+0.1*noise*tap,ring.x,bend.z*ring.z-bend.w*ring.w+0.1*noise*tap,ring.z)
				raw[i] = 0.9*ring.x+0.9*ring.z+0.5*mid*tap
			"fail":
				# Loose metal knocking round as the engine runs down, with steam escaping.
				if t>=next_knock and t<1.25:
					drop = 1.0-0.45*t
					next_knock = t+0.035+0.06*t+rng.randf_range(0,0.02)
				drop *= 0.988
				tap += 0.04*(drop-tap)
				ring = Vector4(bend.x*ring.x-bend.y*ring.y+0.042*noise*tap,ring.x,bend.z*ring.z-bend.w*ring.w+0.042*noise*tap,ring.z)
				raw[i] = 0.6*ring.x+0.5*ring.z+0.8*low*tap+0.3*(noise-mid)*minf(t*3.0,1.0)*exp(-1.4*t)
			"radio": raw[i] = (0.28*sin(TAU*1180*t)+0.16*(mid-low))*minf(t*200,1.0)
			"cork": raw[i] = (1.0-exp(-500*t))*exp(-34*t)*(0.8*sin(TAU*(330*t-420*t*t))+0.6*low)
			"fizz":
				if rng.randf()<0.01: drop = rng.randf_range(0.2,0.8)
				drop *= 0.985
				tap += 0.1*(drop-tap)
				raw[i] = (noise-mid)*(0.34+0.4*tap)
			"diesel": raw[i] = low+0.42*sin(251*t)+0.22*sin(503*t)+mid*maxf(0,sin(126*t))
			"motor": raw[i] = 0.38*sin(2200*t)+0.22*sin(4400*t)+0.26*sin(1100*t)+low
		if fade==0: raw[i] *= minf(1.0,(length-t)*60.0)
	var clip := Sound.loop_from(raw,fade,0.8)
	if fade==0: clip.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return clip

func start() -> void:
	if voices.is_empty():
		for key: String in VOICES:
			var voice = AudioStreamPlayer3D.new() if PLACED.has(key) else AudioStreamPlayer.new()
			if PLACED.has(key):
				voice.unit_size = PLACED[key].x
				voice.max_distance = PLACED[key].y
			if key=="pa":
				voice.stream = load(PA) if ResourceLoader.exists(PA) else AudioStreamWAV.load_from_file(PA)
			else: voice.stream = stream(key.trim_prefix("rival_"))
			add_child(voice)
			voices[key] = voice
	next_pa = 2.0
	scan = 0.0

func stop() -> void:
	for voice in voices.values(): voice.stop()
	if is_instance_valid(listener): listener.clear_tunnel_echo()
	listener = null
	distant = null
	rival = null
	known.clear()
	scrape = 0
	rival_scrape = 0
	grind = 0
	rival_grind = 0

func level(key: String, volume: float, pitch := 1.0, trigger := false) -> void:
	var voice = voices[key]
	if volume<0.0001:
		if voice.playing: voice.stop()
		return
	voice.pitch_scale = pitch
	voice.volume_db = linear_to_db(volume)
	if trigger: voice.play()
	elif not voice.playing:
		# Loops start at a random point, so repeated short contacts do not sound identical.
		var clip := voice.stream as AudioStreamWAV
		voice.play(randf()*clip.get_length() if clip!=null and clip.loop_mode!=AudioStreamWAV.LOOP_DISABLED else 0.0)

func surroundings(race, car: Car, dt: float, gain: float) -> void:
	var track = race.track
	var zone: Vector4 = track.acoustics.at(car.s)
	var left := 1.0-smoothstep(1,13,track.wall_at(car.s,-1)+car.lane)
	var right := 1.0-smoothstep(1,13,track.wall_at(car.s,1)-car.lane)
	var out: float = car.lane*track.pit_side
	var pit := float(race.pit_phase[race.watch_car]!=0 or (out>track.edge_at(car.s,track.pit_side) and out<=track.paved_pit_side(car.s)))
	var roof := zone.z*(1.0-smoothstep(10,12,absf(car.lane)))
	if track.circuit_id=="abu_dhabi" and out>track.PIT_WALL and pit>0:
		var d: float = car.s-track.LINE
		roof = smoothstep(36,44,d)*(1.0-smoothstep(84,92,d))
	# Monaco's solid hillside reflects to the right. The left side
	# vents between columns, with less late energy near the openings.
	var gallery: float = track.tunnel_cover(car.s)*roof if track.circuit_id=="monaco" else 0.0
	var opening := gallery*(1.0-smoothstep(-5,3,car.lane))
	var target := Vector4(
		minf(1,0.62*maxf(left,right)+0.44*zone.w+0.7*roof+0.55*pit),
		minf(1,0.22*zone.x+0.78*zone.y+0.42*zone.w+0.8*roof+0.32*pit)*(1.0-0.22*opening),
		minf(1,0.12*zone.x+0.34*zone.y+0.28*zone.w+roof+0.39*pit)*(1.0-0.075*opening),
		0.68*(right-left)+0.28*gallery)
	reflection = reflection.lerp(target,1.0-exp(-dt*22))
	car.set_tunnel_echo(reflection.x,reflection.y,reflection.z,0.36+0.54*zone.x,reflection.w)
	var rain: float = race.sky_wetness*(1.0-roof)
	race.rain_voice.volume_db = linear_to_db(maxf(0.00001,race.RAIN_LEVEL*rain*gain))
	level("rain",gain*rain*(0.06+0.17*zone.y+0.12*zone.x+0.22*pit),1.2-0.45*zone.x+0.3*pit)

# How hard a car's floor is scraping, moved on from the level it had.
func scraped(race, car: Car, was: float, dt: float) -> float:
	return swelled(was,1.0 if strike_age(race,car)<STRIKE_MS else 0.0,dt)

func strike_age(race, car: Car) -> int:
	return Time.get_ticks_msec()-int(race.effects.floor_spark_at.get(car,-400))

func swelled(was: float, wanted: float, dt: float) -> float:
	var now := lerpf(was,wanted,1.0-exp(-dt*(28.0 if wanted>was else 9.0)))
	return now if now>0.01 else 0.0

func on_grass(car: Car) -> float:
	var share := 0.0
	for i in range(4):
		if car.wheel_grounded[i] and car.wheel_surface[i]==Car.GRASS: share += 0.25
	return share

const RIVAL_KEYS: Array[String] = ["rival_grass","rival_gravel","rival_floor","rival_rub"]

# A tyre going flat, a wing breaking off or an engine failing since the last look at the car.
func damage(car: Car, gain: float) -> void:
	var now := Vector3i(car.punctured.count(true),int(car.front_wing>=Car.WING_LOST)+int(car.rear_wing>=Car.WING_LOST),int(car.retired=="engine"))
	var before: Vector3i = known.get(car,now)
	known[car] = now
	if now==before or gain<=0: return
	var pos := car.global_position
	if now.x>before.x:
		voices.puncture.global_position = pos
		level("puncture",gain*0.55,1.0,true)
	if now.y>before.y:
		voices.snap.global_position = pos
		level("snap",gain*0.6,1.0,true)
	if now.z>before.z:
		voices.fail.global_position = pos
		level("fail",gain*0.6,1.0,true)

func find_rival(race, car: Car, gain: float) -> void:
	rival = null
	distant = null
	var nearest := 55.0
	var best_distant := 480.0
	var lap: float = race.track.length_m
	var half_lap := lap*0.5
	var car_pos := car.global_position
	for other: Car in race.cars:
		if other==car: continue
		var dist_sq := car_pos.distance_squared_to(other.global_position)
		if dist_sq<14400.0 and other.visible:
			damage(other,gain)
		else:
			damage(other,0.0)
		if not other.visible: continue
		if other.speed>=4 and dist_sq<nearest*nearest:
			if other.grit>=0.05 or other.rub>0 or on_grass(other)>0 or strike_age(race,other)<STRIKE_MS:
				nearest = sqrt(dist_sq)
				rival = other
		if other.speed>=8 and dist_sq>=6400.0 and dist_sq<best_distant*best_distant:
			var distance := sqrt(dist_sq)
			if absf(wrapf(car.s-other.s,-half_lap,half_lap))>=distance+110:
				best_distant = distance
				distant = other

# The rival's tyres on grass and stones, its floor on the road and its bodywork on a barrier.
func rival_surfaces(race, car: Car, gain: float, dt: float) -> void:
	if not is_instance_valid(rival) or not rival.visible:
		for key in RIVAL_KEYS:
			if voices[key].playing: voices[key].stop()
		rival_scrape = 0
		rival_grind = 0
		return
	var rival_pos := rival.global_position
	var roll := smoothstep(1,35,rival.speed)
	var shift := Car.doppler(rival_pos-car.global_position,rival.linear_velocity-car.linear_velocity)
	rival_scrape = scraped(race,rival,rival_scrape,dt)
	rival_grind = swelled(rival_grind,rival.rub,dt)
	level("rival_grass",gain*roll*sqrt(on_grass(rival))*0.33,(0.65+0.65*roll)*shift)
	level("rival_gravel",gain*0.36*rival.grit*roll,(0.68+0.6*roll)*shift)
	level("rival_floor",gain*0.30*rival_scrape,(0.8+0.3*roll)*shift)
	level("rival_rub",gain*0.36*rival_grind,(0.75+0.35*roll)*shift)
	for key in RIVAL_KEYS:
		if voices[key].playing: voices[key].global_position = rival_pos

func sources(race, car: Car, gain: float, dt: float) -> void:
	scan -= dt
	if scan<=0:
		scan = 0.15
		find_rival(race,car,gain)
		var nearest := 155.0
		for hazard in race.control.hazards:
			if not hazard.has("crew") or not hazard.crew.visible: continue
			var point: Vector3 = hazard.crew.global_position
			var distance := point.distance_to(car.global_position)
			if distance<nearest:
				nearest = distance
				voices.diesel.global_position = point
		level("diesel",gain*0.26 if nearest<155 else 0.0)
		if race.elapsed>=next_pa and gain>0 and not voices.pa.playing:
			nearest = 110
			for spot: Vector3 in race.track.crowd_spots:
				var distance := spot.distance_to(car.global_position)
				if distance<nearest:
					nearest = distance
					voices.pa.global_position = spot
			if nearest<110:
				next_pa = race.elapsed+300
				level("pa",gain*0.35*race.track.venue.occupancy)
	if voices.pa.playing: voices.pa.volume_db = linear_to_db(maxf(0.00001,gain*0.35*race.track.venue.occupancy))
	if gain<=0 and voices.diesel.playing: voices.diesel.stop()
	if is_instance_valid(distant) and distant.visible and distant.speed>=8:
		voices.motor.global_position = distant.global_position
		level("motor",0.095*car.engine_gain,clampf(distant.rpm/7000,0.55,1.5)*Car.doppler(distant.global_position-car.global_position,distant.linear_velocity-car.linear_velocity))
	elif voices.motor.playing: voices.motor.stop()

func update(race, car: Car, dt: float, gain: float) -> void:
	if voices.is_empty() or race.track.acoustics==null: return
	if race.replay.playing or not car.visible:
		if listener!=null: stop()
		return
	if listener!=car:
		stop()
		listener = car
		reflection = Vector4.ZERO
		previous_s = car.s
		previous_bump = car.bump
		scan = 0
	surroundings(race,car,dt,gain)
	damage(car,gain)
	sources(race,car,gain,dt)
	rival_surfaces(race,car,gain,dt)
	var water := 0.0
	var grass := on_grass(car)
	var paint := 0.0
	var roll := smoothstep(1,35,car.speed)
	for i in range(4):
		if not car.wheel_grounded[i]: continue
		water += car.wheel_water[i]*0.25
		paint += 0.25*car.on_paint[i]
		if absf(car.s-previous_s)>6 or car.wheel_surface[i]!=Car.ROAD: continue
		var station := car.wheel_station(car.wheel_contact[i]-car.global_position)
		var row := floori(station/race.track.STEP)
		if row==floori((station-car.s+previous_s)/race.track.STEP): continue
		var lifts: PackedFloat32Array = race.track.pavement_profile.lift
		var k := posmod(row,lifts.size()-1)
		var height := absf(lifts[k])
		if height>0.002 and height>absf(lifts[posmod(k-1,lifts.size()-1)]) and height>=absf(lifts[k+1]):
			level("joint",gain*roll*minf(0.2,height*16),0.85 if i>=2 else 1.0,true)
	previous_s = car.s
	if car.bump>0.22 and previous_bump<=0.22: level("spring",gain*0.20*car.bump,0.9,true)
	previous_bump = car.bump
	if gain<=0:
		voices.spring.stop()
		voices.joint.stop()
	scrape = scraped(race,car,scrape,dt)
	level("floor",gain*0.30*scrape,0.8+0.3*roll)
	grind = swelled(grind,car.rub,dt)
	level("rub",gain*0.36*grind,0.75+0.35*roll)
	# The flat tyre's carcass slaps the road once a turn.
	var flap := 0.0
	var turns := 0.0
	for i in range(4):
		if car.punctured[i] and car.wheel_grounded[i]:
			flap = 0.2*smoothstep(2,15,car.speed)
			turns = maxf(turns,absf(car.spin[i])/TAU)
	level("flap",gain*flap,clampf(turns/10.0,0.1,4.0))
	level("grass",gain*roll*sqrt(grass)*0.33,0.65+0.65*roll)
	level("water",gain*roll*water*0.38,0.8+0.55*roll)
	level("paint",gain*roll*sqrt(paint)*0.19,0.6+0.8*roll)
