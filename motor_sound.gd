extends RefCounted

const RATE := 22050
# The engine loops hold a 120 Hz firing note: played at pitch rpm/3000, they rise from
# 120 Hz at idle to about 390 Hz at the limiter.
const ENGINE_NOTE := 120.0
const ENGINE_NOTE_RPM := 3000.0

static func clip_from(data: PackedByteArray, looping: bool) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	if looping:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = data.size()/2
	clip.data = data
	return clip

# Engine under load: strong odd harmonics and a rasp that pulses with each firing.
# Engine off load: a hollow, quieter note with an uneven burble. Both loops last one second,
# a whole number of cycles of every partial, so they repeat without a click.
static func engine_sample(on_load: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 517 if on_load else 733
	var f := ENGINE_NOTE
	for i in range(RATE):
		var t := float(i)/RATE
		var p := TAU*f*t
		var wave := 0.0
		if on_load:
			wave = 0.34*sin(p)+0.20*sin(2*p+0.4)+0.17*sin(3*p+1.1)+0.10*sin(4*p)+0.09*sin(5*p+0.7)+0.05*sin(7*p)+0.04*sin(9*p+2.0)
			var pulse := 0.5+0.5*sin(p)
			wave += rng.randf_range(-0.13,0.13)*pulse*pulse
		else:
			wave = 0.40*sin(p)+0.12*sin(2*p+0.9)+0.05*sin(3*p)+0.03*sin(0.5*p)
			wave *= 0.75+0.25*sin(TAU*7.0*t)*sin(TAU*3.0*t)
			wave += rng.randf_range(-0.04,0.04)
		data.encode_s16(i*2,roundi(clampf(wave,-1,1)*23000.0))
	return clip_from(data,true)

# A gear change: a short mechanical click over a dip and bark from the exhaust.
static func shift_sample() -> AudioStreamWAV:
	var frames := int(RATE*0.14)
	var data := PackedByteArray()
	data.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(frames):
		var t := float(i)/RATE
		var click := exp(-t*180)*rng.randf_range(-0.8,0.8)
		var bark := exp(-t*30)*(sin(TAU*190*t)*0.45+rng.randf_range(-0.25,0.25))*clampf(t*90,0,1)
		data.encode_s16(i*2,roundi(clampf(click+bark,-1,1)*22000))
	return clip_from(data,false)

# Lifting off at high revs: three uneven pops from the exhaust.
static func pop_sample() -> AudioStreamWAV:
	var frames := int(RATE*0.42)
	var data := PackedByteArray()
	data.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var starts := [0.0,0.11,0.27]
	for i in range(frames):
		var t := float(i)/RATE
		var wave := 0.0
		for k in range(starts.size()):
			var since: float = t-starts[k]
			if since>=0:
				wave += exp(-since*65)*(rng.randf_range(-0.7,0.7)+0.4*sin(TAU*95*since))*(1.0-k*0.22)
		data.encode_s16(i*2,roundi(clampf(wave,-1,1)*23000))
	return clip_from(data,false)

# Tyre squeal loop shared by all six positional emitters.
static func tire_sample() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 291
	for i in range(RATE):
		var phase := TAU*float(i)/RATE
		var wave := sin(phase*860 + 1.8*sin(phase*71))*0.39 + rng.randf_range(-0.16,0.16)
		data.encode_s16(i*2,roundi(wave*22000.0))
	return clip_from(data,true)

static func impact_sample() -> AudioStreamWAV:
	var frames := int(RATE*0.19)
	var data := PackedByteArray()
	data.resize(frames*2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 981
	for i in range(frames):
		var t := float(i)/RATE
		var wave := exp(-t*27)*(sin(TAU*76*t)*0.60+noise.randf_range(-0.37,0.37))
		data.encode_s16(i*2,roundi(wave*24000))
	return clip_from(data,false)
