class_name ProceduralSounds
## Synthesizes all game audio (UI, footsteps, weapons, music) as AudioStreamWAV.
## 16-bit mono PCM at 22050 Hz, generated once and cached.

static var _cache := {}

const RATE := 22050


static func make(name: String) -> AudioStreamWAV:
	if _cache.has(name):
		return _cache[name]
	var samples := _samples(name)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32000.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	stream.data = data
	if name == "music_menu" or name.begins_with("ambient_"):
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	_cache[name] = stream
	return stream


# ------------------------------------------------------------------ synthesis

static func _samples(name: String) -> PackedFloat32Array:
	match name:
		"ui_click": return _blip(880.0, 0.06, 0.5)
		"ui_hover": return _blip(620.0, 0.045, 0.25)
		"ui_back": return _blip(420.0, 0.07, 0.35)
		"shot": return _shot()
		"dry": return _append(_blip(1500.0, 0.025, 0.3), _blip(900.0, 0.03, 0.2))
		"reload_start": return _append(_noise_burst(0.05, 600.0, 0.3), _blip(480.0, 0.06, 0.35))
		"reload_end": return _append(_blip(820.0, 0.04, 0.4), _blip(1250.0, 0.05, 0.45))
		"hit": return _noise_burst(0.08, 900.0, 0.4)
		"jump": return _blip(300.0, 0.09, 0.2, 180.0)
		"land": return _thump()
		"footstep_concrete": return _step(1500.0)
		"footstep_sand": return _step(700.0)
		"footstep_metal": return _step_metal()
		"footstep_wood": return _step(900.0)
		"capture_tick": return _blip(760.0, 0.07, 0.3)
		"capture_done": return _two_tone(520.0, 780.0)
		"pickup": return _two_tone(600.0, 900.0)
		"deliver": return _chord([523.0, 659.0, 784.0], 0.7, 0.4)
		"match_start": return _two_tone(440.0, 660.0)
		"victory": return _melody([523.0, 659.0, 784.0, 1046.0])
		"defeat": return _melody([392.0, 330.0, 262.0])
		"music_menu": return _menu_music()
		"ambient_wind": return _wind()
		"ambient_warehouse": return _wind()
		"ambient_city": return _wind()
		_:
			return _blip(500.0, 0.05, 0.3)


static func _tone(freq: float, dur: float, vol: float, decay := 6.0, freq_end := -1.0) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var fe := freq_end if freq_end > 0.0 else freq
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(freq, fe, float(i) / n)
		var phase := TAU * f * t
		var env := exp(-decay * t) * minf(t * 400.0, 1.0)
		out[i] = sin(phase) * env * vol
	return out


static func _blip(freq: float, dur: float, vol: float, freq_end := -1.0) -> PackedFloat32Array:
	return _tone(freq, dur, vol, 18.0, freq_end)


static func _two_tone(f1: float, f2: float) -> PackedFloat32Array:
	return _append(_blip(f1, 0.12, 0.4), _blip(f2, 0.18, 0.4))


static func _chord(freqs: Array, dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-2.2 * t) * minf(t * 200.0, 1.0)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * t)
		out[i] = s / freqs.size() * env * vol
	return out


static func _melody(freqs: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for f in freqs:
		out = _append(out, _blip(float(f), 0.22, 0.4))
	return out


static func _noise(dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = randf() * 2.0 - 1.0
	return out


static func _lowpass(samples: PackedFloat32Array, alpha: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(samples.size())
	var acc := 0.0
	for i in samples.size():
		acc += alpha * (samples[i] - acc)
		out[i] = acc
	return out


static func _noise_burst(dur: float, cutoff: float, vol: float) -> PackedFloat32Array:
	var n := _lowpass(_noise(dur), clampf(cutoff / RATE, 0.01, 1.0))
	var out := PackedFloat32Array()
	out.resize(n.size())
	for i in n.size():
		var t := float(i) / RATE
		out[i] = n[i] * exp(-30.0 * t) * vol
	return out


static func _shot() -> PackedFloat32Array:
	var crack := _noise_burst(0.16, 3500.0, 0.85)
	var boom := _tone(120.0, 0.22, 0.7, 20.0, 55.0)
	return _mix(crack, boom)


static func _thump() -> PackedFloat32Array:
	return _mix(_tone(90.0, 0.14, 0.5, 22.0), _noise_burst(0.1, 500.0, 0.25))


static func _step(cutoff: float) -> PackedFloat32Array:
	return _noise_burst(0.09, cutoff, 0.3)


static func _step_metal() -> PackedFloat32Array:
	return _mix(_noise_burst(0.07, 2000.0, 0.25), _blip(1900.0, 0.09, 0.12))


static func _wind() -> PackedFloat32Array:
	var dur := 6.0
	var n := int(dur * RATE)
	var base := _lowpass(_noise(dur), 0.02)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var sway := 0.55 + 0.45 * sin(TAU * t / dur * 3.0) * sin(TAU * t / dur)
		out[i] = base[i] * sway * 0.5
	return out


static func _menu_music() -> PackedFloat32Array:
	## Slow industrial pad loop: Am - F - C - G, two bars each, subtle pulse.
	var chords := [
		[110.0, 220.0, 261.6], [87.3, 174.6, 220.0],
		[130.8, 261.6, 329.6], [98.0, 196.0, 246.9],
	]
	var bar := 3.0
	var total := int(chords.size() * bar * RATE)
	var out := PackedFloat32Array()
	out.resize(total)
	for ci in chords.size():
		var chord: Array = chords[ci]
		var start := int(ci * bar * RATE)
		var n := int(bar * RATE)
		for i in n:
			var t := float(i) / RATE
			var fade_in := minf(t / 0.8, 1.0)
			var fade_out := minf((bar - t) / 1.2, 1.0)
			var s := 0.0
			for f in chord:
				s += sin(TAU * float(f) * t) * 0.55 + sin(TAU * float(f) * 2.0 * t) * 0.12
			var pulse := 1.0 + 0.12 * sin(TAU * 2.0 * t)
			out[start + i] += s / 3.3 * fade_in * fade_out * pulse
	for i in total:
		out[i] = clampf(out[i] * 0.5, -1.0, 1.0)
	return out


# ------------------------------------------------------------------- mixing

static func _append(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.append_array(a)
	out.append_array(b)
	return out


static func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var size := maxi(a.size(), b.size())
	var out := PackedFloat32Array()
	out.resize(size)
	for i in size:
		var va := a[i] if i < a.size() else 0.0
		var vb := b[i] if i < b.size() else 0.0
		out[i] = clampf(va + vb, -1.0, 1.0)
	return out
