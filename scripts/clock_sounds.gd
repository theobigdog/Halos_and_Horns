# The sounds of clock_props.gd, all worked out here: strikes on bells, gongs and rods, a cuckoo's two pipes with their bellows, small
# doors, the works running as the hands go round. prop_anim_sounds.gd get_sound asks make().
extends RefCounted

const RATE := 22050
const ALL := ["k_ring", "k_door", "k_cuckoo", "k_run", "k_bong", "k_ding", "k_clank", "k_bar_0", "k_bar_1", "k_bar_2", "k_bar_3", "k_doom"]


static func make(rng: RandomNumberGenerator, what: String) -> PackedFloat32Array:
	match what:
		"k_ring": return _school_bell(rng)
		"k_door": return _door(rng)
		"k_cuckoo": return _cuckoo(rng)
		"k_run": return _run(rng)
		# a long coiled gong wire, struck by a felted hammer
		"k_bong": return _struck(rng, 2.6, 0.012, [[130.4, 0.5, 1.3], [131.1, 0.4, 1.5], [262.3, 0.9, 1.7], [391.8, 0.75, 2.1], [524.9, 0.4, 2.8], [659.0, 0.3, 3.4], [988.0, 0.14, 5.5], [1420.0, 0.07, 8.0]], 0.35)
		"k_ding": return _struck(rng, 1.7, 0.004, [[784.0, 0.8, 2.6], [786.5, 0.5, 2.9], [1571.0, 0.35, 4.2], [2140.0, 0.4, 5.0], [3320.0, 0.16, 8.0], [4630.0, 0.08, 13.0]], 0.3)
		"k_clank": return _struck(rng, 1.9, 0.002, [[415.0, 0.55, 2.1], [418.2, 0.4, 2.4], [838.0, 0.7, 2.9], [997.0, 0.6, 3.3], [1256.0, 0.4, 4.0], [1690.0, 0.38, 5.5], [2480.0, 0.25, 8.0], [3710.0, 0.14, 13.0]], 0.6)
		"k_doom": return _struck(rng, 3.0, 0.006, [[61.0, 0.7, 0.9], [92.0, 0.6, 1.1], [123.5, 0.9, 1.2], [146.0, 0.75, 1.3], [185.5, 0.5, 1.6], [262.0, 0.35, 2.3], [371.0, 0.22, 3.4], [607.0, 0.12, 5.5]], 0.5)
	if what.begins_with("k_bar_"):   # tuned bars, up a chord and home: G C E, then C
		var f: float = [392.0, 523.3, 659.3, 261.6][int(what.trim_prefix("k_bar_"))]
		return _struck(rng, 1.9, 0.005, [[f, 0.9, 1.9], [f * 1.0021, 0.4, 2.1], [f * 2.756, 0.28, 4.8], [f * 5.404, 0.1, 10.0], [f * 2.0, 0.12, 3.6]], 0.22)
	return PackedFloat32Array([0.0])


static func _new(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(RATE * seconds))
	return b


# One blow: its own notes [hz, how loud, how fast they die], no two starting quite alike, under the knock of the hammer.
static func _struck(rng: RandomNumberGenerator, long: float, soft: float, tones: Array, knock: float) -> PackedFloat32Array:
	var b := _new(long)
	var ph := []
	for q: Array in tones:
		ph.append(rng.randf_range(0.0, TAU))
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.25)
		var s := 0.0
		for j in tones.size():
			var q: Array = tones[j]
			s += sin(TAU * float(q[0]) * t + float(ph[j])) * float(q[1]) * exp(-t * float(q[2]))
		s = s * smoothstep(0.0, soft, t) + lp * knock * 2.2 * exp(-t * 130.0) + knock * 0.5 * sin(TAU * 170.0 * t) * exp(-t * 60.0)
		b[i] = s * 0.32 * (1.0 - smoothstep(long * 0.7, long, t))
	return b


# An electric bell: the hammer hits it some 22 times a second, never quite evenly.
static func _school_bell(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(2.1)
	var tones := [[1180.0, 0.6, 5.0], [1187.0, 0.4, 5.5], [2465.0, 0.6, 7.0], [3380.0, 0.45, 9.0], [5120.0, 0.2, 14.0]]
	var amp := [0.0, 0.0, 0.0, 0.0, 0.0]
	var next := 0.0
	var hit := 0.0
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		if t >= next and t < 1.3:
			hit = rng.randf_range(0.75, 1.0)
			next = t + rng.randf_range(0.041, 0.05)
			for j in 5:
				amp[j] = float(amp[j]) * 0.55 + hit * rng.randf_range(0.6, 1.0) * 0.5
		hit *= exp(-260.0 / RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.5)
		var s := lp * hit * 0.8
		for j in 5:
			amp[j] = float(amp[j]) * exp(-float(tones[j][2]) / RATE)
			s += sin(TAU * float(tones[j][0]) * t) * float(amp[j]) * float(tones[j][1])
		b[i] = s * 0.4 * (1.0 - smoothstep(1.7, 2.1, t))
	return b


# Two little wooden doors: a spring, and the clack of them.
static func _door(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.28)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.3)
		var s := lp * 0.25 * exp(-t * 24.0)
		for e: Array in [[0.012, 1.0, 760.0], [0.031, 0.7, 930.0], [0.115, 0.35, 700.0]]:
			var h := t - float(e[0])
			if h > 0.0:
				s += float(e[1]) * (sin(TAU * float(e[2]) * h) * exp(-h * 95.0) + 0.5 * sin(TAU * 1.83 * float(e[2]) * h) * exp(-h * 140.0) + lp * 1.4 * exp(-h * 220.0))
		b[i] = s * 0.6 * (1.0 - smoothstep(0.2, 0.28, t))
	return b


# "Cuck-oo": two stopped pipes a third apart, each with the breath of its own small bellows and the lid that shuts it.
static func _cuckoo(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.8)
	var ph := 0.0
	var lp := 0.0
	var lq := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.3)
		lq = lerpf(lq, lp, 0.1)
		var s := 0.0
		for e: Array in [[0.02, 0.2, 698.5], [0.29, 0.34, 554.4]]:
			var h := t - float(e[0])
			var long: float = e[1]
			if h < 0.0 or h > long + 0.05:
				continue
			var env := smoothstep(0.0, 0.028, h) * (1.0 - smoothstep(long - 0.06, long + 0.03, h)) * (1.0 - 0.3 * h / long)
			ph += TAU * float(e[2]) * (1.0 - 0.05 * exp(-h * 70.0) - 0.02 * h / long + lq * 0.012) / RATE
			s += env * (sin(ph) + 0.16 * sin(ph * 3.0) + 0.05 * sin(ph * 5.0) + 0.05 * sin(ph * 2.0) + (lp - lq) * 0.32)
			s += (lp - lq) * 0.9 * exp(-pow((h - 0.006) / 0.007, 2.0))
		b[i] = s * 0.5
	return b


# The works let go: wheels whirring, a catch ticking over their teeth, slower toward the end.
static func _run(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(2.6)
	var lp := 0.0
	var hum := 0.0
	var turn := 0.0
	var h := 1.0
	var pitch := 1.0
	var hard := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var fast := smoothstep(0.0, 0.2, t) * (1.0 - 0.75 * smoothstep(1.5, 2.6, t))
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.35)
		turn += fast * 27.0 / RATE
		if turn >= 1.0:
			turn -= rng.randf_range(0.94, 1.06)
			h = 0.0
			pitch = rng.randf_range(0.92, 1.09)
			hard = rng.randf_range(0.5, 1.0)
		h += 1.0 / RATE
		hum += TAU * 96.0 * fast / RATE
		var tick := hard * (sin(TAU * 2350.0 * pitch * h) * exp(-h * 330.0) + 0.6 * sin(TAU * 1130.0 * pitch * h) * exp(-h * 210.0) + lp * 1.1 * exp(-h * 420.0))
		b[i] = (tick * 0.75 + (0.09 * sin(hum) + 0.07 * sin(hum * 2.02) + lp * 0.07) * fast) * 0.7 * (1.0 - smoothstep(2.35, 2.6, t))
	return b
