# Sounds made in code for the household and laundromat things (household_props_moves.gd, laundry_props.gd). prop_anim_sounds.gd asks for them. The
# rest of what they play is already in the game; the closet's gasp and its hangers are files (tools/sound_lab/closet_sounds.py).
# Machines say that they start and that they stop, never that they run: a hum that went on would tell a disguise from a real one by ear.
extends RefCounted

const ALL := ["h_flump", "h_drips", "h_steam", "h_pop", "h_click", "h_vacuum", "h_sew", "h_fan_on", "h_fan_off", "l_washer_on", "l_washer_off", "l_dryer_on", "l_dryer_off"]


static func make(rng: RandomNumberGenerator, name: String) -> PackedFloat32Array:
	match name:
		"h_flump": return _flump(rng)
		"h_drips": return _drips(rng)
		"h_steam": return _steam(rng)
		"h_pop": return _pop(rng)
		"h_click": return _click(rng)
		"h_vacuum": return _motor(rng, 2.65, [[0.0, 0.0], [0.45, 1.0], [2.05, 1.0], [2.60, 0.0]], 118.0, 0.36, 0.50, 2600.0)
		"h_sew": return _sew(rng)
		"h_fan_on": return _motor(rng, 1.30, [[0.0, 0.0], [0.55, 0.8], [0.75, 0.9], [1.28, 0.0]], 62.0, 0.10, 0.34, 900.0)
		"h_fan_off": return _motor(rng, 1.10, [[0.0, 0.0], [0.06, 0.6], [1.08, 0.0]], 48.0, 0.10, 0.26, 700.0)
		"l_washer_on": return _washer(rng, true)
		"l_washer_off": return _washer(rng, false)
		"l_dryer_on": return _motor(rng, 1.60, [[0.0, 0.0], [0.60, 0.9], [0.90, 1.0], [1.58, 0.0]], 46.0, 0.30, 0.40, 620.0, 7.0)
		"l_dryer_off": return _motor(rng, 1.30, [[0.0, 0.0], [0.05, 0.7], [1.28, 0.0]], 40.0, 0.26, 0.30, 480.0, 5.0)
	return PackedFloat32Array([0.0])


static func _new(seconds: float) -> PackedFloat32Array:
	return load("res://scripts/prop_anim_sounds.gd")._new(seconds)


static func _rate() -> float:
	return float(load("res://scripts/prop_anim_sounds.gd").RATE)


# Folded cloth coming down on cloth: dull, soft, a little air squeezed out.
static func _flump(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.32)
	var R := _rate()
	var a := 0.0
	var c := 0.0
	for i in b.size():
		var t := i / R
		var n := rng.randf_range(-1.0, 1.0)
		a = lerpf(a, n, 0.16)
		c = lerpf(c, a, 0.10)
		b[i] = c * 3.4 * minf(t / 0.006, 1.0) * exp(-t * 26.0) + (a - c) * 0.55 * smoothstep(0.0, 0.03, t) * exp(-t * 17.0)
	return b


# The last of the water running off a mop into its pail.
static func _drips(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.0)
	var R := _rate()
	for e: Array in [[0.02, 820.0, 0.30], [0.17, 1060.0, 0.22], [0.29, 700.0, 0.26], [0.52, 940.0, 0.17], [0.78, 1180.0, 0.12]]:
		var i0 := int(float(e[0]) * R)
		var ph := rng.randf() * TAU
		for j in int(0.11 * R):      # (each a bubble closing: its note runs up)
			if i0 + j >= b.size():
				break
			var t := j / R
			ph += TAU * float(e[1]) * (1.0 + 5.0 * t) / R
			b[i0 + j] += sin(ph) * float(e[2]) * minf(t / 0.002, 1.0) * exp(-t * 48.0)
	return b


static func _steam(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.55)
	var R := _rate()
	var lp := 0.0
	var low := 0.0
	for i in b.size():
		var t := i / R
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.62)
		low = lerpf(low, n, 0.18)
		b[i] = (lp - low) * 0.42 * smoothstep(0.0, 0.05, t) * pow(1.0 - t / 0.55, 1.6)
	return b


# A toaster letting go: the catch, the spring, the rack hitting its stop.
static func _pop(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.5)
	var S: GDScript = load("res://scripts/prop_anim_sounds.gd")
	S._tick(b, 0.0, 2300.0, 0.7, 190.0, rng)
	S._tick(b, 0.045, 620.0, 1.0, 75.0, rng)
	S._tick(b, 0.050, 1480.0, 0.6, 110.0, rng)
	for e: Array in [[0.048, 517.0, 0.16, 17.0], [0.048, 843.0, 0.10, 21.0], [0.052, 1391.0, 0.06, 27.0]]:
		S._ping(b, e[0], e[1], e[2], e[3])
	S._tick(b, 0.115, 700.0, 0.35, 90.0, rng)
	return b


static func _click(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.12)
	var S: GDScript = load("res://scripts/prop_anim_sounds.gd")
	S._tick(b, 0.0, 1500.0, 0.7, 230.0, rng)
	S._tick(b, 0.021, 980.0, 0.9, 160.0, rng)
	return b


# A motor and the air it moves. how: [[second, how fast 0..1], ...]; hz its turning at full speed; hum, air: how loud; bright: the air's color, Hz;
# lump: something thuds round in it this many times a second.
static func _motor(rng: RandomNumberGenerator, long: float, how: Array, hz: float, hum: float, air: float, bright: float, lump := 0.0) -> PackedFloat32Array:
	var b := _new(long)
	var R := _rate()
	var a := 0.0
	var c := 0.0
	var ph := 0.0
	var turn := 0.0
	var q := 0
	var wander := 0.0
	for i in b.size():
		var t := i / R
		while q < how.size() - 2 and t > float(how[q + 1][0]):
			q += 1
		var u := clampf((t - float(how[q][0])) / (float(how[q + 1][0]) - float(how[q][0])), 0.0, 1.0)
		var v := lerpf(how[q][1], how[q + 1][1], u * u * (3.0 - 2.0 * u))
		var n := rng.randf_range(-1.0, 1.0)
		wander = lerpf(wander, n, 0.0009)
		ph += TAU * hz * (0.30 + 0.70 * v) * (1.0 + wander * 0.5) / R
		var k := 1.0 - exp(-TAU * bright * (0.35 + 0.65 * v) / R)
		a = lerpf(a, n, k)
		c = lerpf(c, a, 0.020)
		var s := (sin(ph) * 0.5 + sin(ph * 2.0 + 0.6) * 0.34 + sin(ph * 3.0 + 1.1) * 0.16 + sin(ph * 7.0) * 0.07 * v) * (0.86 + 0.14 * sin(ph * 0.5))
		var o := s * hum * v + (a - c) * air * 1.7 * v * v
		if lump > 0.0:
			turn += lump * (0.3 + 0.7 * v) / R
			var w := fposmod(turn, 1.0) / lump
			o += c * 2.6 * v * exp(-w * 30.0) * minf(w / 0.004, 1.0)
		b[i] = o * minf(t / 0.01, 1.0) * minf((long - t) / 0.03, 1.0)
	return b


# A sewing machine's run: the needle's two knocks each turn, quicker and then slower, the motor under them.
static func _sew(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _motor(rng, 2.05, [[0.0, 0.0], [0.35, 1.0], [1.45, 1.0], [2.02, 0.0]], 84.0, 0.12, 0.06, 1500.0)
	var S: GDScript = load("res://scripts/prop_anim_sounds.gd")
	var t := 0.03
	while t < 1.92:
		var v := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(1.45, 2.0, t))
		var gap := lerpf(0.150, 0.058, v)
		var loud := 0.9 + 0.2 * rng.randf()
		S._tick(b, t, 1250.0 + 90.0 * rng.randf(), 0.42 * loud, 170.0, rng)
		S._tick(b, t + gap * 0.46, 760.0 + 60.0 * rng.randf(), 0.36 * loud, 130.0, rng)
		t += gap
	return b


# A washing machine: water running in and the drum taking hold; stopping, the drum running out and the water going down the pipe.
static func _washer(rng: RandomNumberGenerator, on: bool) -> PackedFloat32Array:
	var long := 1.70 if on else 1.50
	var b := _motor(rng, long, [[0.0, 0.0], [0.70, 0.7], [1.00, 0.9], [1.68, 0.0]] if on else [[0.0, 0.0], [0.05, 0.6], [0.95, 0.0], [1.48, 0.0]], 50.0, 0.24, 0.12, 700.0, 4.0)
	var R := _rate()
	var a := 0.0
	var c := 0.0
	var at := 0.0
	for i in b.size():
		var t := i / R
		var n := rng.randf_range(-1.0, 1.0)
		a = lerpf(a, n, 0.34)
		c = lerpf(c, n, 0.07)
		at = lerpf(at, n, 0.0045)
		var run := smoothstep(0.08, 0.25, t) * (1.0 - smoothstep(0.85, 1.55, t)) if on else smoothstep(0.25, 0.45, t) * (1.0 - smoothstep(0.95, 1.46, t))
		b[i] += (a - c) * 0.40 * run * clampf(0.65 + at * 9.0, 0.15, 1.3)
	for j in 14 if on else 18:      # (bubbles in it)
		var t0 := (0.12 + 1.15 * rng.randf()) if on else (0.30 + 0.95 * rng.randf())
		var hz := rng.randf_range(260.0, 620.0)
		var ph := 0.0
		var i0 := int(t0 * R)
		for i in int(0.09 * R):
			if i0 + i >= b.size():
				break
			var t := i / R
			ph += TAU * hz * (1.0 + 4.0 * t) / R
			b[i0 + i] += sin(ph) * 0.11 * minf(t / 0.003, 1.0) * exp(-t * 42.0)
	return b
