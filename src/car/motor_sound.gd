extends RefCounted

const RATE := 22050
const ENGINE_NOTE_RPM := 3000.0
# Six cylinders on a four-stroke cycle fire three times per crank revolution.
const ENGINE_NOTE := ENGINE_NOTE_RPM*3.0/60.0
const CYLINDER_STRENGTH := [1.0,0.91,1.04,0.95,1.02,0.93]

static func clip_from(data: PackedByteArray, looping: bool) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	if looping:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = data.size()/2
	clip.data = data
	return clip

# Both loaded loops share firing phase, cycle length and combustion variation.
static func engine_sample(on_load: bool, low_register := false) -> AudioStreamWAV:
	var fade := RATE/5
	var raw := PackedFloat32Array()
	raw.resize(RATE*2+fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 517 if on_load else 733
	var burn_strength := 1.0
	var last_firing := -1
	var turbulence := 0.0
	for i in range(raw.size()):
		var turns := float(i)*ENGINE_NOTE/RATE
		var firing := floori(turns)
		var phase := turns-firing
		if firing!=last_firing:
			burn_strength = CYLINDER_STRENGTH[firing%6]*rng.randf_range(0.94,1.06)
			last_firing = firing
		# Unequal collector paths give alternate banks a slightly different arrival time.
		var bank_phase := turns*0.5
		var angle := TAU*(turns+0.035*sin(TAU*bank_phase))
		var bank := 0.16*sin(TAU*bank_phase)+0.045*sin(TAU*turns/6.0)
		var body := 0.50*sin(angle)+0.23*sin(2.0*angle-0.6)
		turbulence = lerpf(turbulence,rng.randf_range(-1,1),0.18)
		if on_load:
			if low_register:
				body = 0.20*sin(angle)+0.39*sin(2.0*angle-0.6)
				body += 0.48*sin(3.0*angle-0.9)+0.24*sin(4.0*angle-1.3)
			else:
				body += 0.32*sin(3.0*angle-0.9)+0.26*sin(4.0*angle-1.3)
			body += 0.09*sin(6.0*angle-1.7)+0.06*sin(7.0*angle-2.2)
			body += turbulence*0.35*exp(-phase*3.0)
		else:
			body = body*0.73+0.09*sin(3.0*angle-1.2)
			bank *= 1.45
		raw[i] = bank+burn_strength*body
	return loop_from(raw,fade,0.63 if on_load else 0.87)

# Ringing in the exhaust collector follows each pressure pulse at high load.
static func exhaust_sample() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE*2*2)
	for i in range(RATE*2):
		var turns := float(i)*ENGINE_NOTE/RATE
		var phase := fposmod(turns,1.0)
		var envelope := smoothstep(0.0,0.04,phase)*exp(-phase*3.4)*(1.0-smoothstep(0.8,1.0,phase))
		var ring := 0.9*sin(TAU*phase*2.0-0.6)+0.50*sin(TAU*phase*3.6)+0.26*sin(TAU*phase*5.4)
		var strength: float = CYLINDER_STRENGTH[floori(turns)%6]
		data.encode_s16(i*2,roundi(ring*envelope*strength*20500))
	return clip_from(data,true)

# Compressor speed changes independently of the engine firing order.
static func turbo_sample() -> AudioStreamWAV:
	var raw := PackedFloat32Array()
	var fade := RATE/5
	raw.resize(RATE*2+fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 539
	var air := 0.0
	for i in range(raw.size()):
		var t := float(i)/RATE
		var white := rng.randf_range(-1,1)
		air = lerpf(air,white,0.45)
		var whistle := sin(TAU*1880.0*t+0.9*sin(TAU*17.0*t))
		raw[i] = 0.32*whistle+0.75*(white-air)
	return loop_from(raw,fade,0.72)

static func road_sample() -> AudioStreamWAV:
	var raw := PackedFloat32Array()
	var fade := RATE/4
	raw.resize(RATE*3+fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 971
	var tread := 0.0
	var chassis := 0.0
	for i in range(raw.size()):
		tread = lerpf(tread,rng.randf_range(-1,1),0.09)
		chassis = lerpf(chassis,tread,0.025)
		raw[i] = chassis*2.8+(tread-chassis)*0.8
	return loop_from(raw,fade,0.9)

# At the reference speed of 40 m/s the wheel crosses twenty curb ridges per second.
static func curb_sample() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE*2)
	for i in range(RATE):
		var t := float(i)/RATE
		var strike := fmod(t,0.05)
		var pulse := exp(-strike*95.0)*minf(strike*1400.0,1.0)
		var wave := pulse*(0.58*sin(TAU*100*t)+0.25*sin(TAU*240*t)+0.12*sin(TAU*480*t))
		data.encode_s16(i*2,roundi(wave*26000))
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

# Menu sounds: a short tick when the selection moves, a rising two-note chime to confirm and
# a falling one to go back.
static func ui_sample(kind: String) -> AudioStreamWAV:
	var length := 0.035 if kind=="move" else 0.11
	var frames := int(RATE*length)
	var data := PackedByteArray()
	data.resize(frames*2)
	for i in range(frames):
		var t := float(i)/RATE
		var wave := 0.0
		match kind:
			"move": wave = sin(TAU*1760.0*t)*exp(-t*140.0)*0.5
			"confirm": wave = sin(TAU*(880.0 if t<0.045 else 1320.0)*t)*exp(-fmod(t,0.045)*38.0)*0.45
			_: wave = sin(TAU*(990.0 if t<0.045 else 660.0)*t)*exp(-fmod(t,0.045)*38.0)*0.4
		var ramp := clampf(t*2000.0,0.0,1.0)*clampf((length-t)*400.0,0.0,1.0)
		data.encode_s16(i*2,roundi(clampf(wave*ramp,-1,1)*20000))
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

# The wash and patter use filtered noise. Drop energy builds over several
# milliseconds so overlapping drops never reset the waveform mid-cycle.
static func rain_sample() -> AudioStreamWAV:
	var fade := RATE/2
	var raw := PackedFloat32Array()
	raw.resize(RATE*5+fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1201
	var wash := 0.0
	var spray := 0.0
	var patter := 0.0
	var drop_energy := 0.0
	var drop_level := 0.0
	for i in range(raw.size()):
		var white := rng.randf_range(-1,1)
		wash = lerpf(wash,white,0.055)
		spray = lerpf(spray,white,0.32)
		patter = lerpf(patter,spray,0.30)
		if rng.randf()<0.0008:
			drop_energy = minf(1.0,drop_energy+rng.randf_range(0.35,0.8))
		drop_energy *= 0.998
		drop_level = lerpf(drop_level,drop_energy,0.009)
		raw[i] = wash*0.42+patter*(0.38+drop_level*0.65)
	return loop_from(raw,fade,0.53)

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

# Encodes a loop, blending its last frames into its first so the repeat has no click.
static func loop_from(samples: PackedFloat32Array, fade: int, gain: float) -> AudioStreamWAV:
	var frames := samples.size()-fade
	var data := PackedByteArray()
	data.resize(frames*2)
	for i in range(frames):
		var value := samples[i]
		if i<fade:
			var w := float(i)/fade
			value = samples[i]*w+samples[frames+i]*(1.0-w)
		data.encode_s16(i*2,roundi(clampf(value*gain,-1,1)*32000))
	return clip_from(data,true)

# Rushing air: low noise with slow gusts and a faint whistle. Played louder and higher with speed.
static func wind_sample() -> AudioStreamWAV:
	var fade := RATE/4
	var raw := PackedFloat32Array()
	raw.resize(RATE*2+fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64
	var low := 0.0
	var band := 0.0
	for i in range(raw.size()):
		var t := float(i)/RATE
		var white := rng.randf_range(-1,1)
		low = lerpf(low,white,0.05)
		band = lerpf(band,white,0.3)
		var gust := 0.75+0.25*sin(TAU*0.5*t+sin(TAU*1.5*t))
		raw[i] = (low*2.4+(band-low)*0.22)*gust
	return loop_from(raw,fade,0.85)

# Upper airflow has a different loop length and noise band from the low rush.
static func fast_wind_sample() -> AudioStreamWAV:
	var fade := RATE/4
	var raw := PackedFloat32Array()
	raw.resize(RATE*3+fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1807
	var low := 0.0
	var upper := 0.0
	for i in range(raw.size()):
		var noise := rng.randf_range(-1,1)
		low = lerpf(low,noise,0.15)
		upper = lerpf(upper,noise,0.52)
		var swell := 0.88+0.12*sin(TAU*float(i)/RATE*0.73)
		raw[i] = (upper-low)*swell
	return loop_from(raw,fade,0.85)

# A crowd: many voices as band-limited noise with slow swells, and an occasional cheer.
static func crowd_sample() -> AudioStreamWAV:
	var fade := RATE/2
	var raw := PackedFloat32Array()
	raw.resize(RATE*4+fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1950
	var low := 0.0
	var mid := 0.0
	var cheer := 0.0
	var cheer_level := 0.0
	for i in range(raw.size()):
		var t := float(i)/RATE
		var white := rng.randf_range(-1,1)
		low = lerpf(low,white,0.08)
		mid = lerpf(mid,white,0.25)
		var murmur := (mid-low)*(0.7+0.3*sin(TAU*0.35*t))*(0.85+0.15*sin(TAU*5.3*t+2.0*sin(TAU*2.1*t)))
		if rng.randf()<0.00003: cheer_level = rng.randf_range(0.4,0.8)
		cheer_level *= 0.99993
		cheer = lerpf(cheer,white,0.55)
		raw[i] = murmur*1.4+(cheer-mid)*cheer_level*0.5
	return loop_from(raw,fade,1.0)

static func note(midi: int) -> float:
	return 440.0*pow(2.0,(midi-69)/12.0)

# Menu music: eight seconds at 120 beats a minute over A minor, F, C and G, with a bass line,
# a soft chord pad, a plucked arpeggio, a kick on the beat and a hi-hat between beats. Every
# part ends inside the loop, so it repeats without a gap.
static func music_sample() -> AudioStreamWAV:
	var bass_notes := [45,41,48,43]
	var chords := [[57,60,64],[53,57,60],[60,64,67],[55,59,62]]
	var pattern := [0,1,2,1]
	var frames := RATE*8
	var data := PackedByteArray()
	data.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 120
	var hiss := 0.0
	for i in range(frames):
		var t := float(i)/RATE
		var bar := int(t/2.0)%4
		var in_bar := t-floorf(t/2.0)*2.0
		var chord: Array = chords[bar]
		var eighth := fmod(t,0.25)
		var f := note(bass_notes[bar])
		var bass := (sin(TAU*f*t)+0.35*sin(TAU*2.0*f*t))*exp(-eighth*7.0)*minf(eighth*300.0,1.0)*0.22
		var pad := 0.0
		var swell := minf(in_bar/0.35,1.0)*minf((2.0-in_bar)/0.12,1.0)
		for tone: int in chord:
			var g := note(tone)
			pad += sin(TAU*g*t)+0.5*sin(TAU*g*1.003*t)+0.18*sin(TAU*2.0*g*t)
		pad *= swell*0.032
		var sixteenth := fmod(t,0.125)
		var step := int(t/0.125)%16
		var h := note(int(chord[pattern[step%4]])+12)
		var arp := (sin(TAU*h*t)+0.25*sin(TAU*2.0*h*t))*exp(-sixteenth*16.0)*minf(sixteenth*400.0,1.0)*0.10
		var beat := fmod(t,0.5)
		var kick := sin(TAU*(48.0*beat+85.0*(1.0-exp(-beat*30.0))/30.0))*exp(-beat*11.0)*0.42
		var white := rng.randf_range(-1,1)
		hiss = lerpf(hiss,white,0.5)
		var off := fmod(t+0.25,0.5)
		var hat := (white-hiss)*exp(-off*55.0)*0.09
		var mix := bass+pad+arp+kick+hat
		mix = mix/(1.0+absf(mix)*0.6)
		data.encode_s16(i*2,roundi(clampf(mix,-1,1)*26000))
	return clip_from(data,true)
