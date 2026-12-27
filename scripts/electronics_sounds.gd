# What the electronics sound like (electronics_props.gd, Dec 26). prop_anim_sounds.gd asks for them, in the background as the game starts.
# The music is the band's own (band_music.gd), its recordings out of assets/band put through what each thing would do to them: the
# floor speaker plays two bars of "Slink", the boombox four of "Pandemonium Polka" off a worn tape. The notes of the telephone, the
# laptop, the console and the arcade machine are the little piano of assets/awning_keys. Switches, fans, sparks and drives are made
# here out of noise: several small knocks a hair apart, as real switches are, never one clean click.
extends RefCounted

const ALL := ["e_groove", "e_tape", "e_ring", "e_monitor_on", "e_monitor_off", "e_crt_on", "e_crt_off", "e_tower_on", "e_tower_off", "e_computer_on", "e_computer_off",
		"e_laptop_on", "e_laptop_off", "e_console_on", "e_console_off", "e_arcade_on", "e_arcade_off"]
const RATE := 22050


static func make(rng: RandomNumberGenerator, name: String) -> PackedFloat32Array:
	match name:
		"e_groove": return _groove()
		"e_tape": return _tape(rng)
		"e_ring": return _ring(rng)
		"e_monitor_on": return _monitor(rng, true)
		"e_monitor_off": return _monitor(rng, false)
		"e_crt_on": return _crt(rng, true)
		"e_crt_off": return _crt(rng, false)
		"e_tower_on": return _tower(rng, true)
		"e_tower_off": return _tower(rng, false)
		"e_computer_on": return _computer(rng, true)
		"e_computer_off": return _computer(rng, false)
		"e_laptop_on": return _laptop(rng, true)
		"e_laptop_off": return _laptop(rng, false)
		"e_console_on": return _console(rng, true)
		"e_console_off": return _console(rng, false)
		"e_arcade_on": return _arcade(rng, true)
		"e_arcade_off": return _arcade(rng, false)
	return PackedFloat32Array([0.0])


# ---------------------------------------------------------------- recordings

# `secs` of a recording from `from` on, one channel, at our rate, played `speed` times as fast. In code, off the audio thread: nothing is heard.
static func _clip(path: String, from: float, secs: float, speed := 1.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	var s := load(path) as AudioStreamOggVorbis
	if s == null:
		return out
	var p := s.instantiate_playback()
	p.start(from)
	var hz := AudioServer.get_mix_rate()
	var got: PackedVector2Array = p.mix_audio(speed, int(secs * hz) + 4)
	var step := hz / RATE
	for i in out.size():      # (the mean of what lies under each of ours: enough of a filter for half the rate)
		var a := i * step
		var n := maxi(int(step + 0.5), 1)
		var v := 0.0
		for j in n:
			var g := mini(int(a) + j, got.size() - 1)
			v += got[g].x + got[g].y if g >= 0 else 0.0
		out[i] = v * 0.5 / n
	return out


# One of the little piano's keys, any note, into b at `at`, dying away at `decay` a second.
static func _key(b: PackedFloat32Array, at: float, note: int, loud: float, decay: float, secs := 1.4) -> void:
	var file := clampi(37 + 4 * roundi((note - 37) / 4.0), 37, 93)
	var c := _clip("res://assets/awning_keys/note_%d.ogg" % file, 0.0, secs, pow(2.0, (note - file) / 12.0))
	var peak := 0.0001
	for v in c:
		peak = maxf(peak, absf(v))
	var i0 := int(at * RATE)
	for i in c.size():
		if i0 + i >= b.size():
			break
		b[i0 + i] += c[i] / peak * loud * exp(-decay * i / RATE)


static func _mix(song: String, parts: Dictionary, from: float, secs: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(secs * RATE))
	for p: String in parts:
		var c := _clip("res://assets/band/%s_%s.ogg" % [song, p], from, secs)
		var g: float = parts[p]
		for i in b.size():
			b[i] += c[i] * g
	return b


static func _groove() -> PackedFloat32Array:
	var b := _mix("swing", {"bass": 1.25, "bassdrum": 1.0, "snare": 0.7, "organ": 0.75, "xylophone": 0.3}, 0.0, 5.58)
	var low := 0.0
	for i in b.size():
		var t := float(i) / RATE
		low = lerpf(low, b[i], 0.028)      # (a big box: the bottom comes forward)
		b[i] = tanh((b[i] + low * 0.9) * 1.3) * minf(t / 0.004, 1.0) * (1.0 - smoothstep(5.30, 5.56, t))
	return b


static func _tape(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var src := _mix("polka", {"accordion": 0.9, "tuba": 1.0, "bassdrum": 0.8, "snare": 0.6, "trumpet": 0.8}, 0.0, 5.6)
	var b := PackedFloat32Array()
	b.resize(int(5.98 * RATE))
	var at := 0.0
	var hp := 0.0
	var lp := 0.0
	var lp2 := 0.0
	var hiss := 0.0
	for i in b.size():
		var t := float(i) / RATE
		if t < 0.12:
			continue
		# (the tape: up to speed at once, a little drunk, and dragged to a stop when the key pops up)
		var speed := smoothstep(0.12, 0.22, t) * (1.0 + 0.0035 * sin(t * 6.1) + 0.0012 * sin(t * 39.0)) * (1.0 - smoothstep(5.42, 5.72, t))
		at += speed
		var g := int(at)
		var v := lerpf(src[mini(g, src.size() - 1)], src[mini(g + 1, src.size() - 1)], at - g) * smoothstep(0.02, 0.5, speed)
		hiss = lerpf(hiss, rng.randf_range(-1.0, 1.0), 0.5)
		v += hiss * 0.006 * smoothstep(0.1, 0.4, speed)
		hp = lerpf(hp, v, 0.045)      # (small cones: nothing under 160, little over 5000)
		lp = lerpf(lp, v - hp, 0.75)
		lp2 = lerpf(lp2, lp, 0.75)
		b[i] = tanh(lp2 * 2.6) * 0.6
	_switch(b, 0.0, 420.0, 0.8, rng)
	_switch(b, 5.70, 360.0, 0.9, rng)
	return b


# Two rings: a little run on the piano, and the whole thing buzzing against its stand.
static func _ring(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(3.4)
	for r in 2:
		var t0 := 0.05 + 1.80 * r
		var run := [76, 83, 88, 86, 83, 79, 81, 83, 88]
		for i in run.size():
			_key(b, t0 + i * 0.135, run[i], 0.42, 7.0, 0.6)
			_key(b, t0 + i * 0.135, int(run[i]) - 12, 0.16, 8.0, 0.5)
		var lp := 0.0
		for i in int(1.30 * RATE):
			var t := float(i) / RATE
			var e := smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(1.24, 1.30, t))
			var hum := sin(TAU * 158.0 * t + 0.6 * sin(TAU * 21.0 * t))
			lp = lerpf(lp, rng.randf_range(-1.0, 1.0) * maxf(hum, 0.0), 0.30)
			b[int(t0 * RATE) + i] += (hum * 0.10 + maxf(hum - 0.55, 0.0) * 0.22 + lp * 0.26) * e * (0.72 + 0.28 * sin(TAU * 21.0 * t))
		for i in 26:
			_knock(b, t0 + 0.02 + i / 21.0 * 1.0 + rng.randf() * 0.012, rng.randf_range(700.0, 1500.0), 0.22 * rng.randf(), rng)
	return b


# ---------------------------------------------------------------- made of noise

static func _new(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


# One small knock: a breath of noise ringing for a moment at hz, `loud` at its loudest.
static func _knock(b: PackedFloat32Array, at: float, hz: float, loud: float, rng: RandomNumberGenerator, decay := 70.0) -> void:
	var i0 := int(at * RATE)
	var w := TAU * hz / RATE
	var one := PackedFloat32Array()
	one.resize(int(RATE * minf(6.0 / decay, 0.14)))
	var y1 := 0.0
	var y2 := 0.0
	var peak := 0.0001
	for j in one.size():
		var t := float(j) / RATE
		var y := rng.randf_range(-1.0, 1.0) * exp(-t * 900.0) + 1.94 * cos(w) * y1 - 0.9409 * y2
		y2 = y1
		y1 = y
		one[j] = y * exp(-t * decay)
		peak = maxf(peak, absf(one[j]))
	for j in one.size():
		if i0 + j >= 0 and i0 + j < b.size():
			b[i0 + j] += one[j] / peak * loud * 0.42


# A switch going over: the finger's knock, the spring, the case that answers, a last small rattle. hz: how big it is (low: big).
static func _switch(b: PackedFloat32Array, at: float, hz: float, loud: float, rng: RandomNumberGenerator) -> void:
	_knock(b, at, hz * 0.52, loud * 0.8, rng, 46.0)
	_knock(b, at + 0.002 + 0.003 * rng.randf(), hz * 2.9, loud * 0.45, rng, 110.0)
	_knock(b, at + 0.016 + 0.006 * rng.randf(), hz, loud, rng, 60.0)
	_knock(b, at + 0.019 + 0.004 * rng.randf(), hz * 4.3, loud * 0.35, rng, 140.0)
	_knock(b, at + 0.047 + 0.012 * rng.randf(), hz * 1.7, loud * 0.16, rng, 90.0)


# Air through blades: noise whose low-pass opens and shuts, and the hum of the blades under it. e(t): how fast they turn, 0 to 1.
static func _air(b: PackedFloat32Array, from: float, to: float, e: Callable, loud: float, hum: float, rng: RandomNumberGenerator) -> void:
	var lp := 0.0
	var lp2 := 0.0
	var hp := 0.0
	var ph := 0.0
	for i in range(int(from * RATE), mini(int(to * RATE), b.size())):
		var x: float = e.call(float(i) / RATE)
		var a := 0.02 + 0.22 * x
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), a)
		lp2 = lerpf(lp2, lp, a)
		hp = lerpf(hp, lp2, 0.02)
		ph += TAU * (40.0 + hum * x) / RATE
		b[i] += (lp2 - hp) * loud * x + (sin(ph) + 0.5 * sin(ph * 2.02) + 0.3 * sin(ph * 6.97)) * 0.05 * loud * x * x


static func _monitor(rng: RandomNumberGenerator, on: bool) -> PackedFloat32Array:
	var b := _new(0.45)
	_switch(b, 0.0, 980.0 if on else 860.0, 0.6, rng)
	_knock(b, 0.17 if on else 0.09, 1900.0, 0.28, rng, 90.0)      # (the relay behind the glass)
	_knock(b, 0.174 if on else 0.094, 640.0, 0.22, rng, 60.0)
	return b


# An old tube: the knob, the thump of the coils, the hair on your arm standing up. Off: a crackle that dies on the glass.
static func _crt(rng: RandomNumberGenerator, on: bool) -> PackedFloat32Array:
	var b := _new(1.5 if on else 0.9)
	_switch(b, 0.0, 330.0, 1.0, rng)
	var hp := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		hp = lerpf(hp, n, 0.35)
		if on:
			ph += TAU * (60.0 + 26.0 * exp(-(t - 0.10) * 16.0)) / RATE
			var th := smoothstep(0.09, 0.11, t)
			b[i] += (sin(ph) * 0.60 + sin(ph * 2.0) * 0.30 + sin(ph * 3.0) * 0.16) * th * exp(-(t - 0.10) * 7.0) * 0.55
			b[i] += (n - hp) * 0.075 * smoothstep(0.12, 0.40, t) * (1.0 - smoothstep(0.45, 1.35, t))
			b[i] += sin(TAU * 120.0 * t) * 0.035 * smoothstep(0.2, 0.5, t) * (1.0 - smoothstep(0.7, 1.45, t))
		else:
			b[i] += (n - hp) * 0.16 * smoothstep(0.03, 0.05, t) * exp(-t * 11.0)
	for i in (34 if on else 26):
		var u := rng.randf()
		_knock(b, 0.14 + u * u * (1.1 if on else 0.65), rng.randf_range(2600.0, 6200.0), 0.10 + 0.22 * rng.randf() * (1.0 - u), rng, 160.0)
	return b


static func _tower(rng: RandomNumberGenerator, on: bool) -> PackedFloat32Array:
	var b := _new(2.3 if on else 1.5)
	_switch(b, 0.0, 760.0, 0.55, rng)
	if on:
		_knock(b, 0.10, 300.0, 0.30, rng, 40.0)
		_air(b, 0.10, 2.3, func(t: float) -> float: return smoothstep(0.10, 0.85, t) * (1.0 + 0.5 * sin(PI * clampf((t - 0.3) / 0.9, 0.0, 1.0))) * (1.0 - smoothstep(1.1, 2.25, t)), 1.5, 150.0, rng)
	else:
		_air(b, 0.03, 1.5, func(t: float) -> float: return 0.75 * smoothstep(0.03, 0.08, t) * pow(1.0 - clampf(t / 1.45, 0.0, 1.0), 1.6), 1.5, 150.0, rng)
		_knock(b, 1.24, 520.0, 0.07, rng, 70.0)
	return b


static func _computer(rng: RandomNumberGenerator, on: bool) -> PackedFloat32Array:
	var b := _new(1.9 if on else 1.0)
	_switch(b, 0.0, 240.0, 1.2, rng)
	if not on:
		_air(b, 0.03, 1.0, func(t: float) -> float: return 0.7 * smoothstep(0.03, 0.08, t) * pow(1.0 - clampf(t / 0.95, 0.0, 1.0), 1.7), 1.2, 95.0, rng)
		return b
	_air(b, 0.05, 1.9, func(t: float) -> float: return 0.8 * smoothstep(0.05, 0.7, t) * (1.0 - smoothstep(1.2, 1.88, t)), 1.1, 95.0, rng)
	for g: Array in [[0.52, 9, 0.0145], [0.76, 6, 0.019], [0.95, 13, 0.0115]]:      # (the drive looks for its place)
		for i in int(g[1]):
			_knock(b, float(g[0]) + i * float(g[2]) + 0.0015 * rng.randf(), 420.0 + 40.0 * (i % 3), 0.42, rng, 62.0)
			_knock(b, float(g[0]) + i * float(g[2]) + 0.004, 1500.0, 0.12, rng, 130.0)
	var lp := 0.0
	for i in int(0.15 * RATE):      # (one beep, out of a speaker the size of a coin)
		var t := float(i) / RATE
		lp = lerpf(lp, (1.0 if fmod(t * 932.0, 1.0) < 0.5 else -1.0) + 0.3 * rng.randf_range(-1.0, 1.0), 0.32)
		b[int(1.24 * RATE) + i] += lp * 0.13 * minf(t / 0.003, 1.0) * (1.0 - smoothstep(0.12, 0.15, t))
	return b


static func _laptop(rng: RandomNumberGenerator, on: bool) -> PackedFloat32Array:
	var b := _new(1.6 if on else 1.1)
	_switch(b, 0.0, 1300.0, 0.35, rng)
	var notes := [57, 64, 69, 76] if on else [69, 64, 57]
	for i in notes.size():
		_key(b, 0.09 + (0.055 if on else 0.10) * i, notes[i], 0.34 - 0.03 * i, 3.4, 1.4)
	return b


static func _console(rng: RandomNumberGenerator, on: bool) -> PackedFloat32Array:
	var b := _new(2.2 if on else 1.0)
	_switch(b, 0.0, 380.0, 0.9, rng)
	if not on:
		for i in 3:
			_key(b, 0.08 + 0.085 * i, [73, 68, 61][i], 0.34, 5.5, 0.9)
		return b
	for i in 9:      # (up with the light as it goes round)
		_key(b, 0.12 + 0.085 * i, [49, 56, 61, 65, 68, 73, 77, 80, 85][i], 0.24 + 0.012 * i, 3.2, 1.4)
	for i in 5:
		_knock(b, 0.86 + i * 0.045, 520.0, 0.16, rng, 60.0)      # (the controller shivers on the counter)
	return b


static func _arcade(rng: RandomNumberGenerator, on: bool) -> PackedFloat32Array:
	var b := _new(2.4 if on else 1.0)
	_switch(b, 0.0, 200.0, 1.3, rng)
	if not on:
		for i in 4:
			_key(b, 0.07 + 0.07 * i, [76, 70, 64, 52][i], 0.34, 6.0, 0.8)
		return b
	for e: Array in [[0.12, 3100.0, 0.5], [0.19, 4200.0, 0.42], [0.235, 2700.0, 0.36], [0.31, 3800.0, 0.34], [0.36, 1900.0, 0.30], [0.43, 3300.0, 0.22], [0.47, 5100.0, 0.18]]:      # (somebody's soul rolling down the chute)
		_knock(b, e[0], e[1], e[2], rng, 34.0)
		_knock(b, float(e[0]) + 0.003, float(e[1]) * 0.21, float(e[2]) * 0.7, rng, 60.0)
	var tune := [[0.62, 64], [0.74, 67], [0.86, 71], [0.98, 76], [1.16, 74], [1.28, 76], [1.40, 83]]
	for e: Array in tune:
		_key(b, e[0], e[1], 0.40, 4.6, 1.0)
		_key(b, e[0], int(e[1]) - 24, 0.22, 6.0, 0.6)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * 60.0 / RATE
		b[i] += (sin(ph * 2.0) + 0.4 * sin(ph * 4.0)) * 0.030 * smoothstep(0.03, 0.2, t) * (1.0 - smoothstep(1.6, 2.3, t))
	return b
