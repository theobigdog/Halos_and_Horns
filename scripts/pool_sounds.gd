# The sounds of the pool things (pool_props.gd), all worked out here: a marimba, a chair falling shut, sprung webbing, a bath
# toy's squeak, vinyl rubbed by a wet hand, water, a mattress letting its air go. prop_anim_sounds.gd get_sound asks make().
extends RefCounted

const RATE := 22050
const ALL := ["p_bar_0", "p_bar_1", "p_bar_2", "p_bar_3", "p_bar_4", "p_bar_5", "p_bar_6", "p_flop", "p_boing", "p_squeak", "p_squeak2", "p_squeak_big", "p_squeak_big2", "p_rub", "p_slosh", "p_pat", "p_wobble", "p_raspberry", "p_pump", "p_noodle"]
# What each slat of the deck chair sounds, from the left: A4 E4 C4 G3 D4 G4 C5 (the longest, in the middle, is the lowest, and up the
# scale they lie left and right of it by turns).
const BARS := [440.0, 329.63, 261.63, 196.0, 293.66, 392.0, 523.25]


static func _new(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(RATE * seconds))
	return b


static func make(rng: RandomNumberGenerator, what: String) -> PackedFloat32Array:
	match what:
		"p_flop": return _flop(rng)
		"p_boing": return _boing()
		"p_squeak": return _squeak(rng, 1.0, 0.36)
		"p_squeak2": return _squeak(rng, 1.28, 0.2)
		"p_squeak_big": return _squeak(rng, 0.6, 0.52)   # (the ducky float's, Dec 29: a big one is lower and longer)
		"p_squeak_big2": return _squeak(rng, 0.76, 0.3)
		"p_rub": return _rub(rng)
		"p_slosh": return _slosh(rng)
		"p_pat": return _pat(rng)
		"p_wobble": return _wobble(rng)
		"p_raspberry": return _raspberry(rng)
		"p_pump": return _pump(rng)
		"p_noodle": return _noodle(rng)
	return _marimba(rng, BARS[clampi(int(what.right(1)), 0, 6)])


# A marimba's bar under a yarn mallet: tuned to its note and to the same note two octaves up (cut thin in the middle, its overtones
# come at 4 and about 10 times), the high ones gone almost at once; a tube under it that takes the note over a moment later and rings
# on, longer the lower it is; and the soft knock of the yarn.
static func _marimba(rng: RandomNumberGenerator, hz: float) -> PackedFloat32Array:
	var ring := 0.31 * pow(196.0 / hz, 0.62)   # (how long the note takes to fall to a third)
	var long := ring * 4.6
	var b := _new(long)
	var lp := 0.0
	var lp2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var bar := sin(TAU * hz * t) * exp(-t / (ring * 0.7))
		var tube := sin(TAU * hz * 1.0012 * t - 0.35) * exp(-t / ring) * (1.0 - exp(-t / 0.011))
		var two := sin(TAU * hz * 3.98 * t + 0.4) * exp(-t / (0.075 * pow(196.0 / hz, 0.5)))
		var ten := sin(TAU * hz * 9.7 * t) * exp(-t / 0.016) if hz * 9.7 < RATE * 0.42 else 0.0
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.16)
		lp2 = lerpf(lp2, lp, 0.3)
		var knock := lp2 * exp(-t / 0.009) + 0.12 * sin(TAU * 118.0 * t) * exp(-t / 0.022)
		b[i] = (bar * 0.42 + tube * 0.5 + two * 0.17 + ten * 0.05 + knock * 0.5) * (0.5 - 0.5 * cos(PI * minf(t / 0.0035, 1.0))) * (1.0 - smoothstep(long * 0.7, long, t))
	return b


# Wood and canvas falling flat: the frame's clap, twice, and the air the cloth drives out.
static func _flop(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.5)
	var lp := 0.0
	var low := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.28)
		low = lerpf(low, lp, 0.045)
		var v := low * 7.0 * exp(-t * 13.0) + (lp - low) * 0.5 * exp(-t * 24.0)
		for hit: Array in [[0.0, 1.0, 310.0], [0.052, 0.55, 365.0]]:
			var h := t - float(hit[0])
			if h > 0.0:
				v += float(hit[1]) * (sin(TAU * float(hit[2]) * h) * exp(-h * 42.0) + 0.5 * sin(TAU * float(hit[2]) * 2.7 * h) * exp(-h * 70.0))
		b[i] = v * 0.36 * minf(t / 0.002, 1.0)
	return b


# Straps under a weight that drops on them: a low twang whose pitch wavers up as it springs back.
static func _boing() -> PackedFloat32Array:
	var b := _new(0.85)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (128.0 + 74.0 * (1.0 - exp(-t * 7.0)) + 26.0 * sin(TAU * 6.6 * t) * exp(-t * 2.5)) / RATE
		b[i] = (sin(ph) + 0.55 * sin(ph * 2.0 + 0.4) + 0.32 * sin(ph * 3.0) + 0.15 * sin(ph * 5.0)) * 0.4 * exp(-t * 4.6) * minf(t / 0.004, 1.0)
	return b


# A bath toy squeezed: air through a small reed. It leaps up, holds, wavers and falls off with a wheeze as it fills again.
static func _squeak(rng: RandomNumberGenerator, high: float, dur: float) -> PackedFloat32Array:
	var b := _new(dur + 0.16)
	var ph := 0.0
	var air := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := clampf(t / dur, 0.0, 1.0)
		var hz := high * (860.0 + 620.0 * smoothstep(0.0, 0.16, f) + 130.0 * sin(PI * f) - 520.0 * smoothstep(0.62, 1.0, f))
		hz *= 1.0 + 0.018 * sin(TAU * 43.0 * t)
		ph += TAU * hz / RATE
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.5)
		var reed := sin(ph + 0.7 * sin(ph)) + 0.4 * sin(ph * 2.0) + 0.22 * sin(ph * 3.0)
		var env := smoothstep(0.0, 0.05, f) * (1.0 - smoothstep(0.72, 1.0, f))
		var wheeze := smoothstep(0.85, 1.0, f) * (1.0 - smoothstep(dur, dur + 0.15, t))
		b[i] = reed * 0.45 * env + air * (0.05 * env + 0.11 * wheeze)
	return b


# A wet hand on blown-up vinyl: stick and slip, a groan that slides about.
static func _rub(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.62)
	var ph := 0.0
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := t / 0.62
		ph += TAU * (250.0 + 210.0 * sin(PI * f) + 45.0 * sin(TAU * 5.0 * t) + 18.0 * lp) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.2)
		var saw := fposmod(ph / TAU, 1.0) * 2.0 - 1.0
		b[i] = (saw * 0.35 + sin(ph * 2.0) * 0.3 + lp * 0.12) * pow(sin(PI * f), 0.8) * (0.7 + 0.3 * sin(TAU * 27.0 * t))
	return b


# Water lapping: a soft swell of low hiss with a few bubbles in it.
static func _slosh(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.75)
	var lp := 0.0
	var low := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.12 + 0.08 * sin(TAU * 1.6 * t))
		low = lerpf(low, lp, 0.02)
		b[i] = (lp - low) * pow(sin(PI * t / 0.75), 1.4)
	for n in 6:
		var i0 := int(rng.randf_range(0.12, 0.5) * RATE)
		var hz := rng.randf_range(420.0, 900.0)
		var ph := 0.0
		for j in int(0.06 * RATE):
			var u := float(j) / (0.06 * RATE)
			ph += TAU * hz * (1.0 + 0.7 * u) / RATE
			b[i0 + j] += sin(ph) * 0.14 * sin(PI * u)
	return b


# A big ball full of air on the floor: a hollow, springy pat that rings inside.
static func _pat(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.36)
	var lp := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.2)
		ph += TAU * (205.0 - 60.0 * minf(t / 0.05, 1.0)) / RATE
		b[i] = (lp * 0.7 * exp(-t * 120.0) + sin(ph) * 0.65 * exp(-t * 21.0) + sin(ph * 3.4) * 0.2 * exp(-t * 34.0) + sin(ph * 5.2) * 0.08 * exp(-t * 40.0)) * minf(t / 0.0015, 1.0)
	return b


# The ring going round on its edge: soft thuds of vinyl, closer and closer, then still.
static func _wobble(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(2.45)
	var at := 0.42
	var gap := 0.3
	while at < 2.3:
		var i0 := int(at * RATE)
		var loud := lerpf(1.0, 0.4, (at - 0.42) / 1.9)
		var hz := lerpf(118.0, 165.0, (at - 0.42) / 1.9)
		var lp := 0.0
		for j in int(0.14 * RATE):
			if i0 + j >= b.size():
				break
			var t := float(j) / RATE
			lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.14)
			b[i0 + j] += (sin(TAU * hz * t) * 0.7 * exp(-t * 34.0) + lp * 0.8 * exp(-t * 60.0)) * loud * minf(t / 0.003, 1.0)
		at += gap
		gap = maxf(gap * 0.87, 0.055)
	return b


# The air going out through a loose valve: a flutter that drops, sticks and starts again, and ends in a sigh.
static func _raspberry(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.3)
	var ph := 0.0
	var lp := 0.0
	var wob := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := t / 1.3
		if i % 900 == 0:
			wob = rng.randf_range(-1.0, 1.0)
		ph += TAU * (lerpf(128.0, 58.0, pow(f, 0.8)) + 15.0 * sin(TAU * 3.1 * t) + 7.0 * wob) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.35)
		var flap := pow(maxf(sin(ph), 0.0), 3.0)
		var env := smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.75, 0.95, f))
		var sigh := smoothstep(0.6, 0.85, f) * (1.0 - smoothstep(0.88, 1.0, f))
		b[i] = (flap * (0.75 + 0.35 * lp) + 0.3 * sin(ph * 2.0) * flap - 0.18) * env + lp * 0.16 * sigh
	return b


# One breath blown into it: a rush of air that rises as the thing fills, a creak of tight vinyl at the end.
static func _pump(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.46)
	var a := 0.0
	var c := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := t / 0.46
		var n := rng.randf_range(-1.0, 1.0)
		a = lerpf(a, n, 0.1 + 0.3 * f)
		c = lerpf(c, a, 0.05)
		ph += TAU * (330.0 + 380.0 * f) / RATE
		b[i] = (a - c) * 0.9 * pow(sin(PI * minf(f * 1.15, 1.0)), 0.7) + sin(ph + 0.8 * sin(ph)) * 0.1 * smoothstep(0.45, 0.7, f) * (1.0 - smoothstep(0.85, 1.0, f))
	return b


# Foam rubbing on foam as the noodles sway: a dry, stuttering squeak.
static func _noodle(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.5)
	var ph := 0.0
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := t / 0.5
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.4)
		ph += TAU * (520.0 + 340.0 * sin(PI * f) + 60.0 * lp) / RATE
		var grip := pow(maxf(sin(TAU * (19.0 + 14.0 * f) * t), 0.0), 0.6)
		b[i] = (sin(ph) * 0.4 + lp * 0.35) * grip * sin(PI * f)
	return b
