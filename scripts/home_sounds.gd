# Sounds made in code for the sandcastle (sandcastle.gd) and the flat screen TV (flat_tv.gd): Dec 25. prop_anim_sounds.gd asks for them.
extends RefCounted

const ALL := ["c_flump", "c_glint", "v_on", "v_off"]


static func make(rng: RandomNumberGenerator, name: String) -> PackedFloat32Array:
	match name:
		"c_flump": return _flump(rng)
		"c_glint": return _glint(rng)
		"v_on": return _tv(rng, true)
		"v_off": return _tv(rng, false)
	return PackedFloat32Array([0.0])


static func _new(seconds: float) -> PackedFloat32Array:
	return load("res://scripts/prop_anim_sounds.gd")._new(seconds)


static func _rate() -> float:
	return float(load("res://scripts/prop_anim_sounds.gd").RATE)


# A heap of damp sand landing on sand: a dull thump, no ring to it, and the grains after it.
static func _flump(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.5)
	var R := _rate()
	var lp := 0.0
	var low := 0.0
	var ph := 0.0
	for i in b.size():
		var t := i / R
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.32)
		low = lerpf(low, n, 0.045)
		ph += TAU * (52.0 + 46.0 * exp(-t * 26.0)) / R
		b[i] = sin(ph) * 0.62 * minf(t / 0.004, 1.0) * exp(-t * 19.0) + low * 1.9 * exp(-t * 15.0) + (lp - low) * 0.2 * smoothstep(0.02, 0.09, t) * exp(-t * 8.0)
	return b


# Glints: six small clear notes running up, each let ring a little, a breath of air under them and two ticks of an ember.
static func _glint(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.3)
	var S: GDScript = load("res://scripts/prop_anim_sounds.gd")
	var notes := [1318.5, 1568.0, 1975.5, 2349.3, 2637.0, 3136.0]
	for i in notes.size():
		S._ping(b, 0.02 + i * 0.075 + 0.012 * rng.randf(), notes[i], 0.10 - 0.008 * i, 6.5)
	S._ping(b, 0.62, 3951.0, 0.05, 5.0)
	S._tick(b, 0.31, 2100.0, 0.7, 60.0, rng)
	S._tick(b, 0.52, 1700.0, 0.6, 60.0, rng)
	var R := _rate()
	var lp := 0.0
	for i in b.size():
		var t := i / R
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.6)
		b[i] += lp * 0.018 * sin(PI * clampf(t / 0.9, 0.0, 1.0))
	return b


# A television coming on: a click no louder than a light switch, two soft notes up; going off, the same two down.
static func _tv(rng: RandomNumberGenerator, on: bool) -> PackedFloat32Array:
	var b := _new(0.55)
	var S: GDScript = load("res://scripts/prop_anim_sounds.gd")
	S._tick(b, 0.0, 1500.0, 1.1, 90.0, rng)
	var R := _rate()
	var notes := [440.0, 659.3] if on else [659.3, 440.0]
	for k in 2:
		var at := 0.05 + 0.13 * k
		for i in range(int(at * R), b.size()):
			var t := i / R - at
			b[i] += (sin(TAU * notes[k] * t) + 0.22 * sin(TAU * notes[k] * 2.0 * t)) * 0.13 * minf(t / 0.012, 1.0) * exp(-t * 9.0)
	var tail := int(0.03 * R)
	for i in tail:
		b[b.size() - 1 - i] *= float(i) / tail
	return b
