extends RefCounted

# The player's car data along each timed lap, one sample every BIN metres from the line.
# Units: speed in m/s, throttle and brake from 0 to 1, steer in radians of front-wheel angle
# (positive left), gear, rpm, lateral and longitudinal acceleration in g (positive left and
# forward), slide as the most-used tyre's combined slip (1 is peak grip), tow as the share of
# air drag lost to a car ahead, and aero_front as the front share of the downforce.
const BIN := 2.0
const CHANNELS := ["speed","throttle","brake","steer","gear","rpm","lateral_g","long_g","slide","tow","aero_front"]
const G := 9.81
# The lap being recorded, its number, and the session's best clean lap.
var lap := {}
var lap_number := -1
var best := {}

func _init() -> void:
	lap = empty()

func reset() -> void:
	lap = empty()
	lap_number = -1
	best = {}

static func empty() -> Dictionary:
	var data := {}
	for channel: String in CHANNELS: data[channel] = PackedFloat32Array()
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

# Adds samples for every BIN metres the car has passed, up to distance metres into the lap.
func record(car: Node, distance: float) -> void:
	var count := samples(lap)
	while count*BIN<=distance:
		var slide := 0.0
		for i in range(4): slide = maxf(slide,car.wheel_slide[i])
		var values := {"speed":car.speed,"throttle":car.gas,"brake":car.brake_pedal,"steer":car.wheel_angle,
			"gear":float(car.gear),"rpm":car.rpm,"lateral_g":car.lateral_accel/G,"long_g":car.long_accel/G,
			"slide":slide,"tow":car.tow,"aero_front":car.aero_front}
		for channel: String in CHANNELS:
			var stored: PackedFloat32Array = lap[channel]
			stored.append(values[channel])
			lap[channel] = stored
		count += 1

# The value of a channel at a distance into the lap, interpolated; NAN beyond the samples.
static func value_at(data: Dictionary, channel: String, distance: float) -> float:
	var values: PackedFloat32Array = data.get(channel,PackedFloat32Array())
	var k := floori(distance/BIN)
	if k<0 or k+1>=values.size(): return NAN
	return lerpf(values[k],values[k+1],distance/BIN-k)
