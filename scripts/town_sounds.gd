# The sounds of town_props.gd, all worked out here: a grill's lid, its gas catching, its fire, a tin can struck and popped back out,
# a ball of paper. prop_anim_sounds.gd get_sound asks make().
extends RefCounted

const RATE := 22050
const ALL := ["b_lid", "b_clang", "b_whoomp", "b_fire", "b_gasoff", "b_dent", "b_pops", "b_paper", "b_tin"]
const LOOPED := ["b_fire"]


static func _new(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(RATE * seconds))
	return b


static func make(rng: RandomNumberGenerator, what: String) -> PackedFloat32Array:
	match what:
		"b_lid": return _hinge(rng)
		"b_clang": return _struck(rng, 0.75, [[196.0, 1.0, 9.0], [331.0, 0.7, 11.0], [522.0, 0.45, 14.0], [871.0, 0.3, 20.0], [1490.0, 0.18, 30.0]], [[0.0, 1.0], [0.085, 0.35]])
		"b_whoomp": return _whoomp(rng)
		"b_fire": return _fire(rng)
		"b_gasoff": return _gas_off(rng)
		"b_dent": return _struck(rng, 0.7, [[143.0, 1.0, 13.0], [268.0, 0.75, 14.0], [437.0, 0.5, 17.0], [702.0, 0.4, 22.0], [1180.0, 0.3, 30.0], [2240.0, 0.14, 45.0]], [[0.0, 1.0], [0.06, 0.4], [0.13, 0.22]])
		"b_pops": return _pops(rng)
		"b_paper": return _paper(rng)
		"b_tin": return _struck(rng, 0.45, [[212.0, 1.0, 22.0], [347.0, 0.6, 26.0], [655.0, 0.3, 36.0]], [[0.0, 0.8], [0.11, 0.4], [0.19, 0.18]])
	return PackedFloat32Array([0.0])


# Sheet metal struck: its own notes (hz, how loud, how fast they die), once for each blow [when, how hard], and the crack of the blow.
static func _struck(rng: RandomNumberGenerator, long: float, tones: Array, blows: Array) -> PackedFloat32Array:
	var b := _new(long)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.4)
		var v := 0.0
		for e: Array in blows:
			var h := t - float(e[0])
			if h <= 0.0:
				continue
			var s := 0.0
			for q: Array in tones:
				s += sin(TAU * float(q[0]) * h * (1.0 + 0.012 * exp(-h * 30.0)) + float(q[0])) * float(q[1]) * exp(-h * float(q[2]))
			v += float(e[1]) * (s * 0.3 + lp * 0.8 * exp(-h * 70.0)) * minf(h / 0.0015, 1.0)
		b[i] = v * (1.0 - smoothstep(long * 0.75, long, t))
	return b


# A sheet-steel lid on its two pins: a short dry squeak over a hollow rub.
static func _hinge(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.6)
	var ph := 0.0
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var env := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.38, 0.6, t))
		ph += TAU * (410.0 + 170.0 * sin(t * 7.0) + 40.0 * sin(t * 61.0)) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.07)
		b[i] = (0.2 * (sin(ph) + 0.5 * sin(ph * 2.01) + 0.3 * sin(ph * 3.02)) * (0.55 + 0.45 * sin(t * 173.0)) + lp * 1.1) * env
	return b


# The igniter's three clicks, and all the gas at once: a deep soft thump that runs out into a roar.
static func _whoomp(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.5)
	var lp := 0.0
	var low := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		var v := 0.0
		for c in 3:
			var h := t - 0.045 * c
			if h > 0.0:
				v += n * 0.5 * exp(-h * 420.0)
		var h2 := t - 0.12
		if h2 > 0.0:
			lp = lerpf(lp, n, lerpf(0.16, 0.05, minf(h2 / 0.9, 1.0)))
			low = lerpf(low, lp, 0.12)
			ph += TAU * lerpf(74.0, 38.0, minf(h2 / 0.35, 1.0)) / RATE
			v += sin(ph) * 0.75 * minf(h2 / 0.03, 1.0) * exp(-h2 * 6.0)
			v += (lp * 0.9 + low * 2.4) * smoothstep(0.0, 0.09, h2) * exp(-h2 * 2.6)
		b[i] = v * (1.0 - smoothstep(1.2, 1.5, t))
	return b


# Three seconds of fire that join up with themselves: a low flutter, a hiss, fat spitting on hot iron now and then.
static func _fire(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var long := int(RATE * 3.0)
	var lap := int(RATE * 0.4)
	var raw := PackedFloat32Array()
	raw.resize(long + lap)
	var lp := 0.0
	var low := 0.0
	for i in raw.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.09)
		low = lerpf(low, lp, 0.05)
		raw[i] = low * 5.0 * (0.75 + 0.25 * sin(TAU * t * 5.0 + 1.7 * sin(TAU * t * 2.0))) + (lp - low) * 0.42 + n * 0.02
	var b := PackedFloat32Array()
	b.resize(long)
	for i in long:   # (its end runs over into its beginning)
		var f := minf(float(i) / lap, 1.0)
		b[i] = raw[i] * sqrt(f) + (raw[long + i] * sqrt(1.0 - f) if i < lap else 0.0)
	for c in 22:
		var at := rng.randi_range(0, long - 900)
		var hz := rng.randf_range(900.0, 3200.0)
		var loud := rng.randf_range(0.08, 0.4)
		for j in 800:
			b[at + j] += rng.randf_range(-1.0, 1.0) * sin(TAU * hz * j / RATE) * loud * exp(-j / 130.0)
	return b


static func _gas_off(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.4)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.3)
		b[i] = lp * 0.5 * exp(-t * 11.0) * minf(t / 0.004, 1.0) + sin(TAU * (120.0 - 90.0 * t) * t) * 0.5 * exp(-t * 26.0)
	return b


# Dents pushed out from inside: tin going over its middle, plop, plop, each a little higher.
static func _pops(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.6)
	for e: Array in [[0.0, 0.35, 250.0], [0.14, 0.6, 205.0], [0.21, 1.0, 290.0]]:
		var i0 := int(float(e[0]) * RATE)
		for j in int(RATE * 0.32):
			if i0 + j >= b.size():
				break
			var h := float(j) / RATE
			var hz: float = float(e[2]) * (1.0 + 0.7 * exp(-h * 60.0))
			b[i0 + j] += float(e[1]) * (sin(TAU * hz * h) * exp(-h * 21.0) + 0.35 * sin(TAU * hz * 2.63 * h) * exp(-h * 30.0) + 0.3 * rng.randf_range(-1.0, 1.0) * exp(-h * 160.0)) * minf(h / 0.001, 1.0)
	return b


static func _paper(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.5)
	for c in 34:
		var at := int(pow(rng.randf(), 1.4) * 0.42 * RATE)
		var loud := rng.randf_range(0.15, 0.8)
		var last := 0.0
		for j in 260:
			if at + j >= b.size():
				break
			var n := rng.randf_range(-1.0, 1.0)
			b[at + j] += (n - last * 0.7) * loud * exp(-j / rng.randf_range(38.0, 50.0))
			last = n
	return b
