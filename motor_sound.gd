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

# Steady rain: soft noise with scattered drops. Two seconds, so the drops do not repeat often.
static func rain_sample() -> AudioStreamWAV:
	var frames := RATE*2
	var data := PackedByteArray()
	data.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1201
	var smooth := 0.0
	var drop := 0.0
	var drop_pitch := 0.0
	for i in range(frames):
		smooth = lerpf(smooth,rng.randf_range(-1,1),0.35)
		if rng.randf()<0.0009:
			drop = rng.randf_range(0.2,0.5)
			drop_pitch = rng.randf_range(1800,3200)
		drop *= 0.996
		var wave := smooth*0.30+drop*sin(TAU*drop_pitch*float(i)/RATE)
		data.encode_s16(i*2,roundi(clampf(wave,-1,1)*20000))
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
