extends RefCounted

# Short mono loops shared by all six positional emitters.
static func loop_sample(tires: bool) -> AudioStreamWAV:
	const RATE := 22050
	var bytes := PackedByteArray()
	bytes.resize(RATE*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 291
	for i in range(RATE):
		var phase := TAU*float(i)/RATE
		var wave := 0.38*sin(phase*95) + 0.22*sin(phase*190) + 0.13*sin(phase*285) + 0.08*sin(phase*475)
		if tires:
			wave = sin(phase*860 + 1.8*sin(phase*71))*0.39 + rng.randf_range(-0.16,0.16)
		bytes.encode_s16(i*2,roundi(wave*22000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = RATE
	clip.data = bytes
	return clip

static func impact_sample() -> AudioStreamWAV:
	const RATE := 22050
	var frames := int(RATE*0.19)
	var data := PackedByteArray()
	data.resize(frames*2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 981
	for i in range(frames):
		var t := float(i)/RATE
		var wave := exp(-t*27)*(sin(TAU*76*t)*0.60+noise.randf_range(-0.37,0.37))
		data.encode_s16(i*2,roundi(wave*24000))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = data
	return clip
