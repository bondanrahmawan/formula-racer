extends RefCounted

# The player's car data along each timed lap, one sample every BIN metres from the line.
# Units: speed in m/s, throttle and brake from 0 to 1, steer in radians of front-wheel angle
# (positive left), gear, rpm, lateral and longitudinal acceleration in g (positive left and
# forward), slide as the most-used tyre's combined slip (1 is peak grip), tow as the share of
# air drag lost to a car ahead, and aero_front as the front share of the downforce.
const BIN := 2.0
const CHANNELS := ["speed","throttle","brake","steer","gear","rpm","lateral_g","long_g","slide","tow","aero_front"]
# ALL_CHANNELS adds channels older saved laps lack, so a lap is valid without them: lane, the car's
# offset from the centreline in metres (positive right), which the Time Trial ghost drives along;
# and the 2026 hybrid's: ers_kw, the MGU-K's power in kW (positive deploying, negative
# harvesting), store_mj, the energy in the store in MJ, ice_kw, the engine's power in kW,
# fuel_flow, the fuel burnt in kg an hour, and aero_flap, the active aero flaps from 0 (Corner
# Mode) to 1 (Straight Mode). Without the hybrid, ers_kw and store_mj are 0.
const ALL_CHANNELS := ["speed","throttle","brake","steer","gear","rpm","lateral_g","long_g","slide","tow","aero_front","lane","ers_kw","store_mj","ice_kw","fuel_flow","aero_flap"]
const G := 9.81
# The lap being recorded, its number, and the session's best clean lap.
var lap := {}
var lap_number := -1
var best := {}
# Every channel's value at the previous tick, so samples fall exactly on each BIN mark.
var previous := {}

func _init() -> void:
	lap = empty()

func reset() -> void:
	lap = empty()
	lap_number = -1
	best = {}
	previous = {}

static func empty() -> Dictionary:
	var data := {}
	for channel: String in ALL_CHANNELS: data[channel] = PackedFloat32Array()
	return data

static func samples(data: Dictionary) -> int:
	var values: PackedFloat32Array = data.get("speed",PackedFloat32Array())
	return values.size()

# True when every channel is present, finite and covers a whole lap of this length.
static func valid(data: Variant, length_m := 0.0) -> bool:
	if not data is Dictionary: return false
	var count := -1
	for channel: String in CHANNELS:
		var values: Variant = data.get(channel)
		if not values is PackedFloat32Array: return false
		if count<0: count = values.size()
		if values.size()!=count: return false
		for value in values:
			if not is_finite(value): return false
	return count>=20 and (length_m<=0.0 or count>=floori(length_m/BIN)-2)

# Starts lap number, keeping the finished lap as the session best when keep is true.
func next_lap(number: int, keep: bool) -> void:
	if keep and samples(lap)>0: best = lap
	lap = empty()
	lap_number = number

# Called every tick with the car distance metres into the lap and before metres at the previous
# tick. Adds a sample for every BIN mark passed before length_m, each channel interpolated
# between the two ticks to the mark (gear: whichever tick is nearer).
func record(car: Node, distance: float, before: float, length_m := INF) -> void:
	var slide := 0.0
	for i in range(4): slide = maxf(slide,car.wheel_slide[i])
	var now := {"speed":car.speed,"throttle":car.gas,"brake":car.brake_pedal,"steer":car.wheel_angle,
		"gear":float(car.gear),"rpm":car.rpm,"lateral_g":car.lateral_accel/G,"long_g":car.long_accel/G,
		"slide":slide,"tow":car.tow,"aero_front":car.aero_front,"lane":car.lane,
		"ers_kw":car.ers_power/1000.0,"store_mj":car.power_unit.stored/1e6 if car.power_unit else 0.0,
		"ice_kw":car.ice_power/1000.0,"fuel_flow":car.fuel_flow()*3600.0,"aero_flap":car.flap}
	var count := samples(lap)
	while count*BIN<=distance and count*BIN<length_m:
		var share := 1.0
		if not previous.is_empty() and distance>before: share = clampf((count*BIN-before)/(distance-before),0.0,1.0)
		for channel: String in ALL_CHANNELS:
			var value: float = now[channel]
			if share<1.0:
				if channel=="gear": value = previous[channel] if share<0.5 else value
				else: value = lerpf(previous[channel],value,share)
			var stored: PackedFloat32Array = lap[channel]
			lap[channel] = PackedFloat32Array()
			stored.append(value)
			lap[channel] = stored
		count += 1
	previous = now
