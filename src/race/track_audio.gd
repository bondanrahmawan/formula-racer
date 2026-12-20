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

# Filtered noise for continuous contact, decaying resonances for strikes.
func sample(kind: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var raw := PackedFloat32Array()
	raw.resize(Sound.RATE+800)
	var low := 0.0
	var mid := 0.0
	var drip := 0.0
	for i in range(raw.size()):
		var t := float(i)/Sound.RATE
		var noise := rng.randf_range(-1,1)
		low += 0.055*(noise-low)
		mid += 0.42*(noise-mid)
		drip *= 0.97
		if rng.randf()<0.018: drip = noise
		match kind:
			"grass": raw[i] = (mid-low)*(0.64+0.34*sin(97*t))+drip*0.35
			"water": raw[i] = (noise-mid)*0.42+low+0.17*drip
			"paint": raw[i] = mid-low+0.16*sin(2700*t)
			"rain": raw[i] = drip*(0.65+0.35*sin(7200*t))
			"floor": raw[i] = mid+0.38*noise+drip*sin(8400*t)
			"joint": raw[i] = exp(-48*t)*(sin(910*t)+0.6*noise)
			"spring": raw[i] = exp(-21*t)*(sin(460*t)+low*2)
			"wrench": raw[i] = (0.6*sin(3500*t)+mid)*pow(maxf(0,sin(240*t)),3)
			"diesel": raw[i] = low+0.42*sin(251*t)+0.22*sin(503*t)+mid*maxf(0,sin(126*t))
			"motor": raw[i] = 0.38*sin(2200*t)+0.22*sin(4400*t)+0.26*sin(1100*t)+low
	var clip := Sound.loop_from(raw,0 if kind in ["joint","spring"] else 800,0.8)
	if kind in ["joint","spring"]:
		clip.loop_mode = AudioStreamWAV.LOOP_DISABLED
		clip.data = clip.data.slice(0,11024)
	return clip

func start() -> void:
	if voices.is_empty():
		for key in ["grass","water","paint","rain","floor","joint","spring","wrench","diesel","motor","pa"]:
			var spatial: bool = key in ["diesel","motor","pa"]
			var voice = AudioStreamPlayer3D.new() if spatial else AudioStreamPlayer.new()
			if spatial:
				voice.unit_size = 105 if key=="motor" else 32
				voice.max_distance = 480 if key=="motor" else 155
			if key=="pa":
				voice.stream = load(PA) if ResourceLoader.exists(PA) else AudioStreamWAV.load_from_file(PA)
			else: voice.stream = sample(key)
			add_child(voice)
			voices[key] = voice
	next_pa = 2.0
	scan = 0.0

func stop() -> void:
	for voice in voices.values(): voice.stop()
	if is_instance_valid(listener): listener.clear_tunnel_echo()
	listener = null
	distant = null

func level(key: String, volume: float, pitch := 1.0, trigger := false) -> void:
	var voice = voices[key]
	if volume<0.0001:
		if voice.playing: voice.stop()
		return
	voice.pitch_scale = pitch
	voice.volume_db = linear_to_db(volume)
	if trigger or not voice.playing: voice.play()

func surroundings(race, car: Car, dt: float, gain: float) -> void:
	var track = race.track
	var zone: Vector4 = track.acoustics.at(car.s)
	var left := 1.0-smoothstep(1,13,track.wall_at(car.s,-1)+car.lane)
	var right := 1.0-smoothstep(1,13,track.wall_at(car.s,1)-car.lane)
	var out: float = car.lane*track.pit_side
	var pit := float(race.pit_phase[race.watch_car]!=0 or (out>track.edge_at(car.s,track.pit_side) and out<=track.paved_pit_side(car.s)))
	var roof := zone.z*(1.0-smoothstep(10,12,absf(car.lane)))
	var target := Vector4(
		minf(1,0.62*maxf(left,right)+0.44*zone.w+0.7*roof+0.55*pit),
		minf(1,0.22*zone.x+0.78*zone.y+0.42*zone.w+0.8*roof+0.32*pit),
		minf(1,0.12*zone.x+0.34*zone.y+0.28*zone.w+roof+0.39*pit),
		0.68*(right-left))
	reflection = reflection.lerp(target,1.0-exp(-dt*22))
	car.set_tunnel_echo(reflection.x,reflection.y,reflection.z,0.36+0.54*zone.x,reflection.w)
	var rain: float = race.sky_wetness*(1.0-roof)
	race.rain_voice.volume_db = linear_to_db(maxf(0.00001,race.RAIN_LEVEL*rain*gain))
	level("rain",gain*rain*(0.06+0.17*zone.y+0.12*zone.x+0.22*pit),1.2-0.45*zone.x+0.3*pit)
	var remaining: float = race.pit_timer[race.watch_car]
	var gun := pit>0 and remaining>0 and fposmod(remaining,1.25)<0.62
	level("wrench",0.32*gain if gun else 0.0,0.92+0.14*sin(remaining*23))

func sources(race, car: Car, gain: float, dt: float) -> void:
	scan -= dt
	if scan<=0:
		scan = 0.15
		distant = null
		var best := 480.0
		var lap: float = race.track.length_m
		for other: Car in race.cars:
			if other==car or not other.visible or other.speed<8: continue
			var distance := car.global_position.distance_to(other.global_position)
			if distance<80 or distance>=best or absf(wrapf(car.s-other.s,-lap/2,lap/2))<distance+110: continue
			best = distance
			distant = other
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
	if gain<=0: voices.diesel.stop()
	if is_instance_valid(distant) and distant.visible and distant.speed>=8:
		voices.motor.global_position = distant.global_position
		level("motor",0.095*car.engine_gain,clampf(distant.rpm/7000,0.55,1.5))
	else: voices.motor.stop()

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
	sources(race,car,gain,dt)
	var water := 0.0
	var grass := 0.0
	var paint := 0.0
	var roll := smoothstep(1,35,car.speed)
	for i in range(4):
		if not car.wheel_grounded[i]: continue
		water += car.wheel_water[i]*0.25
		grass += 0.25 if car.wheel_surface[i]==Car.GRASS else 0.0
		paint += 0.25*car.on_paint[i]
		if absf(car.s-previous_s)>6 or car.wheel_surface[i]!=Car.ROAD: continue
		var station := car.wheel_station(car.wheel_contact[i]-car.global_position)
		var row := floori(station/race.track.STEP)
		if row==floori((station-car.s+previous_s)/race.track.STEP): continue
		var lifts: PackedFloat32Array = race.track.pavement_profile.lift
		var k := posmod(row,lifts.size()-1)
		var height := absf(lifts[k])
		if height>0.002 and height>absf(lifts[posmod(k-1,lifts.size()-1)]) and height>=absf(lifts[k+1]):
			level("joint",gain*roll*height*25,0.85 if i>=2 else 1.1,true)
	previous_s = car.s
	if car.bump>0.22 and previous_bump<=0.22: level("spring",gain*0.48*car.bump,0.9,true)
	previous_bump = car.bump
	if gain<=0:
		voices.spring.stop()
		voices.joint.stop()
	var strike := Time.get_ticks_msec()-int(race.effects.floor_spark_at.get(car,-400))
	level("floor",gain*0.32*(1.0-smoothstep(35,260,strike)),0.7+0.5*roll)
	level("grass",gain*roll*sqrt(grass)*0.33,0.65+0.65*roll)
	level("water",gain*roll*water*0.38,0.8+0.55*roll)
	level("paint",gain*roll*sqrt(paint)*0.19,0.6+0.8*roll)
