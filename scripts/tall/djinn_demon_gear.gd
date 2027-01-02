# The Cursed Djinn from the belly down (djinn_demon.gd): thick bare legs, a skirt of torn black rags with torn red ones over it,
# a belt of chains hung with skulls, the biggest one, horned, under his belly; armored boots with iron hoops, spikes and skulls,
# open over his toes; a thick tail with a glowing blue point. He stands wide (Stance), so his thighs have room.
# It brings its own broad hips, so it sits right under any man's upper too. Model space at rest (tall_kit.gd).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")
const S = preload("res://scripts/tall/djinn_demon_shape.gd")

static var _cache := {}


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# ================================================================ his hips (under the skirt): half width, front, back by height
const WIDE := [[0.42, 0.455], [0.60, 0.430], [0.80, 0.398], [0.95, 0.372], [1.05, 0.350], [1.14, 0.315], [1.22, 0.275], [1.30, 0.238], [1.38, 0.212]]
const FRONT := [[0.42, 0.365], [0.60, 0.350], [0.80, 0.325], [0.95, 0.300], [1.05, 0.270], [1.14, 0.225], [1.22, 0.185], [1.30, 0.158], [1.38, 0.140]]
const BACK := [[0.42, 0.395], [0.60, 0.370], [0.80, 0.335], [0.95, 0.300], [1.05, 0.275], [1.14, 0.245], [1.22, 0.205], [1.30, 0.168], [1.38, 0.142]]


static func hip_r(y: float, th: float) -> float:
	var s := sin(th)
	var c := cos(th)
	return pow(pow(absf(s) / K.curve(WIDE, y), 2.3) + pow(absf(c) / K.curve(FRONT if c > 0.0 else BACK, y), 2.3), -1.0 / 2.3)


static func hip(y: float, th: float, d := 0.0) -> Vector3:
	var r := hip_r(y, th) + d
	return Vector3(sin(th) * r, y, cos(th) * r)


# What the skirt and the belt move with: the hips, then more and more the thigh it hangs over (both in the middle), below the
# knee the shin behind it.
static func skirt_w(p: Vector3) -> Dictionary:
	var t := 0.90 * smoothstep(1.10, 0.74, p.y)
	var s := smoothstep(-0.17, 0.17, p.x)
	var kn := 0.62 * smoothstep(0.66, 0.50, p.y) * smoothstep(0.10, -0.12, p.z)
	var out := {"hips": 1.0 - t}
	if p.y > 1.2:
		var sp := smoothstep(1.2, 1.33, p.y)
		out = {"hips": 1.0 - sp, "spine": sp}
	if t > 0.0:
		# (five bones could pull at one point: the two shins only count where one leg has it nearly alone)
		if s > 0.85 or s < 0.15:
			var b := "l" if s > 0.5 else "r"
			out["upperleg." + b] = t * (1.0 - kn)
			out["lowerleg." + b] = t * kn
		else:
			out["upperleg.l"] = t * s
			out["upperleg.r"] = t * (1.0 - s)
	return M._top4(out)


# ================================================================ his legs (skin): thighs, knees, and the feet in the boots
const LEG := [[0.10, 0.082], [0.18, 0.092], [0.30, 0.112], [0.42, 0.124], [0.52, 0.124], [0.60, 0.122], [0.66, 0.128], [0.76, 0.145], [0.88, 0.160], [1.0, 0.168], [1.12, 0.160], [1.2, 0.14]]
const SPREAD := 0.050          # how far out each leg is moved (Stance)


static func leg_w(side: float) -> Callable:
	var sd := ".l" if side > 0.0 else ".r"
	return func(p: Vector3) -> Dictionary:
		var hips := smoothstep(0.99, 1.19, p.y)
		var kn := smoothstep(M.KNEE.y + 0.055, M.KNEE.y - 0.045, p.y)
		var an := smoothstep(M.ANKLE.y + 0.035, M.ANKLE.y - 0.03, p.y)
		var to := smoothstep(0.06, 0.13, p.z) * smoothstep(0.13, 0.08, p.y)
		return M._top4({"hips": hips, "upperleg" + sd: (1.0 - hips) * (1.0 - kn), "lowerleg" + sd: (1.0 - hips) * kn * (1.0 - an), "foot" + sd: (1.0 - hips) * an * (1.0 - to) + 0.0001, "toes" + sd: (1.0 - hips) * an * to})


static func leg(side: float, y: float, a: float, d := 0.0) -> Vector3:
	var r := K.curve(LEG, y)
	var c := M.leg_center(side, y)
	c.x = M.HIP_X * side
	var sx := sin(a)
	var cz := cos(a)
	r += 0.008 * g(y - 0.615, 0.035) * maxf(cz, 0.0) - 0.012 * g(y - 0.665, 0.012) * smoothstep(-0.4, 0.6, cz)      # the knee and the fat hanging over it
	# (a little flatter inside, where the other leg is)
	return c + Vector3(sx * ((r * 1.04 if sx > 0.0 else minf(r, 0.155) * 0.97) + d) * side, 0.0, cz * (r * (1.0 if cz > 0.0 else 1.05) + d))


static func legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		b.use(leg_w(side))
		b.group()
		b.paint(Color(1, 0, 1, 0.5), Q.P_SKIN)
		var ys := [1.14, 1.07, 1.0, 0.93, 0.86, 0.79, 0.73, 0.695, 0.675, 0.66, 0.645, 0.62, 0.59, 0.56, 0.52, 0.47]
		var rings := []
		for y: float in ys:
			var ring := []
			for j in 20:
				ring.append(leg(side, y, TAU * j / 20.0))
			rings.append(ring)
		var base: int = b.v.size()
		b.tube(rings, false)
		for i in range(base, b.v.size()):
			var p: Vector3 = b.v[i]
			b.col[i].r = lerpf(1.0, 0.55, smoothstep(0.84, 1.05, p.y)) * (1.0 - 0.45 * g(p.y - 0.665, 0.012) * smoothstep(-0.05, 0.08, p.z)) * lerpf(1.0, 0.7, smoothstep(0.03, -0.1, (p.x - M.HIP_X * side) * side))
		_toes(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The front of a fat foot and its five toes, bare in the boot's open end.
const FX := M.HIP_X
static func _toes(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 0.1, 1, 0.5), Q.P_SKIN)
	var c := Vector3((FX + 0.008) * side, 0.088, 0.085)
	b.blob(c, 9, 16, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.088, d.y * 0.068, d.z * 0.135))
	# [x from the foot's middle toward the outside, z, how wide, how high, how long]
	for q: Array in [[-0.047, 0.212, 0.0400, 0.046, 0.066], [0.002, 0.216, 0.0270, 0.037, 0.056], [0.040, 0.202, 0.0245, 0.034, 0.053], [0.072, 0.180, 0.0225, 0.031, 0.050], [0.096, 0.152, 0.0210, 0.028, 0.046]]:
		var t := Vector3((FX + float(q[0])) * side, 0.040 + float(q[3]) * 0.9, q[1])
		b.group()
		b.paint(Color(1, 0.35, 1, 0.5), Q.P_SKIN)
		b.blob(t, 6, 9, func(d: Vector3) -> Vector3: return Vector3(d.x * float(q[2]), d.y * float(q[3]), d.z * float(q[4])))
		var rows := []
		for i in 4:
			var row := []
			for k in 5:
				var u := k / 2.0 - 1.0
				var el := lerpf(0.72, 0.18, i / 3.0)
				var d := Vector3(u * 0.62, sin(el), cos(el)).normalized()
				row.append(t + Vector3(d.x * float(q[2]), d.y * float(q[3]), d.z * float(q[4])) * 1.035)
			rows.append(row)
		b.group()
		b.paint(Color(1, 0, 1, 0.5), Q.P_NAIL)
		b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0.6, 0.8))


# ================================================================ the skirt

# How far down the black cloth hangs round him: long in the middle and behind, high over each thigh in front.
static func hem(th: float) -> float:
	var a := absf(wrapf(th, -PI, PI))
	return 0.47 + 0.30 * g(a - 0.72, 0.30) - 0.03 * sin(th * 3.0 + 0.5)


static func _fold(th: float, y: float) -> float:
	return sin(th * 13.0 + 1.7 * sin(th * 3.0 + 0.4) + 0.8 * sin(y * 5.0 + th))


static func skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(skirt_w)
	# the wrap of black cloth, up under any shirt
	S.cloth(b, func(s: float, t: float) -> Vector3:
		var th := PI * s
		var y := lerpf(1.375, hem(th), t)
		return hip(y, th, 0.016 * _fold(th, y) * smoothstep(1.12, 0.8, y)),
		56, 13, 2.3, 0.86, Q.BLACK, 0.44, S.rise, func(s: float, t: float) -> float: return 0.62 + 0.38 * (0.5 + 0.5 * _fold(PI * s, lerpf(1.3, 0.5, t))), false)
	# red strips over it: [where, where it starts, where it ends, how wide, red]
	var k := 0
	for q: Array in [[0.02, 1.02, 0.36, 0.17, 1], [0.22, 1.03, 0.47, 0.12, 0], [-0.20, 1.03, 0.45, 0.13, 1], [0.44, 1.04, 0.62, 0.12, 1], [-0.44, 1.04, 0.58, 0.12, 1],
			[0.72, 1.05, 0.70, 0.13, 1], [-0.72, 1.05, 0.74, 0.14, 1], [1.02, 1.07, 0.56, 0.15, 1], [-1.02, 1.07, 0.60, 0.15, 0], [1.30, 1.08, 0.40, 0.17, 1], [-1.30, 1.08, 0.44, 0.17, 1],
			[1.62, 1.09, 0.36, 0.17, 1], [-1.62, 1.09, 0.34, 0.18, 1], [1.95, 1.10, 0.42, 0.16, 0], [-1.95, 1.10, 0.38, 0.17, 1], [2.27, 1.10, 0.34, 0.18, 1], [-2.27, 1.10, 0.42, 0.17, 0],
			[2.6, 1.10, 0.40, 0.17, 1], [-2.6, 1.10, 0.34, 0.18, 1], [2.95, 1.10, 0.36, 0.18, 1], [-2.95, 1.10, 0.44, 0.17, 1]]:
		k += 1
		var kk := k
		S.cloth(b, func(s: float, t: float) -> Vector3:
			var y := lerpf(q[1], q[2], t)
			var th: float = float(q[0]) + s * float(q[3]) * 0.5 / hip_r(y, q[0]) * lerpf(0.8, 1.15, t)
			return hip(y, th, 0.016 * _fold(th, y) * smoothstep(1.12, 0.8, y) + 0.012 + 0.004 * (kk % 2) + 0.012 * t * sin(s * 2.2 + kk * 1.7 + t * 5.0)),
			4, 11, q[3], float(q[1]) - float(q[2]), Q.RED if q[4] == 1 else Q.BLACK, fposmod(k * 0.173, 1.0), S.rise, func(s: float, _t: float) -> float: return 0.80 + 0.20 * sin(s * 4.0 + kk))
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ the belt, the boots

static func gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	_belt(b)
	for side: float in [-1.0, 1.0]:
		_boot(b, side)
	_cache["gear"] = b.commit()
	return _cache["gear"]


# The belt's height round him: low in front, under the belly.
static func belt_y(th: float) -> float:
	return lerpf(1.085, 0.985, smoothstep(-0.6, 1.0, cos(th)))


static func _belt(b) -> void:
	b.use(skirt_w)
	# a strap the chains hang on
	var rings := []
	for e: Array in [[0.030, 0.000], [0.026, 0.016], [-0.026, 0.018], [-0.030, 0.000]]:
		var ring := []
		for j in 44:
			var th := TAU * j / 44.0
			ring.append(hip(belt_y(th) + float(e[0]), th, 0.014 + float(e[1])))
		rings.append(ring)
	b.group()
	b.paint(Color(0.8, 0, 0), Q.LEATHER)
	b.tube(rings, false)
	# two chains round it, one sagging between its hooks
	for q: Array in [[0.016, 0.0, 0.046], [-0.018, 0.050, 0.044]]:
		var path := []
		for i in 97:
			var th := TAU * i / 96.0
			path.append(hip(belt_y(th) + float(q[0]) - float(q[1]) * absf(sin(th * 4.0)), th, q[2]))
		S.chain(b, path, 0.092, 0.0114, skirt_w)
	# swags of chain in front and at the sides: [from, to (round him), how deep]
	for q: Array in [[-0.62, -0.10, 0.20], [0.10, 0.62, 0.20], [-0.26, 0.26, 0.30], [0.72, 1.35, 0.15], [-1.35, -0.72, 0.17], [1.9, 2.6, 0.14], [-2.6, -1.9, 0.14]]:
		var path := []
		for i in 15:
			var t := i / 14.0
			var th := lerpf(q[0], q[1], t)
			path.append(hip(belt_y(th) - 0.02 - float(q[2]) * (1.0 - pow(2.0 * t - 1.0, 2.0)), th, 0.046))
		S.chain(b, path, 0.084, 0.0106, skirt_w)
	# skulls along it
	var k := 0
	for q: Array in [[0.52, 0.0, 0.112], [-0.50, -0.01, 0.116], [0.90, 0.01, 0.100], [-0.86, 0.0, 0.118], [1.25, -0.01, 0.108], [-1.22, 0.01, 0.106], [1.75, 0.0, 0.104], [-1.75, 0.0, 0.110],
			[2.30, 0.0, 0.106], [-2.30, 0.0, 0.102], [2.85, -0.01, 0.110], [-2.85, 0.0, 0.110]]:
		k += 1
		_belt_skull(b, q[0], belt_y(q[0]) + float(q[1]), q[2], fposmod(k * 0.271, 1.0), 0.060)
	# three hanging lower on the swags
	_belt_skull(b, 0.0, 0.655, 0.118, 0.31, 0.062)
	_belt_skull(b, -0.36, 0.760, 0.100, 0.52, 0.062)
	_belt_skull(b, 0.36, 0.765, 0.098, 0.77, 0.062)
	# the biggest, horned, right under his belly
	var c := hip(0.885, 0.0, 0.085)
	var w := {"hips": 0.55, "upperleg.l": 0.225, "upperleg.r": 0.225}
	var n := Vector3(0, 0.10, 1).normalized()
	S.skull(b, c, n, Vector3.UP, 0.235, 0.66, w, 2)
	for side: float in [-1.0, 1.0]:
		for h: Array in [[[Vector3(0.060, 0.045, -0.010), Vector3(0.135, 0.055, 0.0), Vector3(0.200, 0.105, 0.016), Vector3(0.212, 0.190, 0.040)], 0.036, 7], [[Vector3(0.030, 0.095, 0.0), Vector3(0.056, 0.135, 0.010), Vector3(0.056, 0.185, 0.026)], 0.019, 4]]:
			var pts: Array = (h[0] as Array).map(func(p: Vector3) -> Vector3: return c + Vector3(p.x * side, p.y, p.z))
			b.use(func(_p: Vector3) -> Dictionary: return w)
			horn(b, pts, h[1], h[2], Q.THORN, 0.75)


static func _belt_skull(b, th: float, y: float, h: float, seed: float, d: float) -> void:
	var c := hip(y, th, d)
	S.skull(b, c, Vector3(sin(th), 0.08, cos(th)), Vector3.UP.rotated(Vector3(sin(th), 0, cos(th)), 0.16 * sin(seed * 40.0)), h, seed, skirt_w(Vector3(c.x, y + 0.04, c.z)))


# A horn along its points, ringed: each ring steps out of the one below.
static func horn(b, pts: Array, r: float, rings_n: int, part: float, worn: float, sides := 8) -> void:
	var path := []
	var rad := []
	var tone := []
	var fine := G.along(K.spline(pts, 40), 200)
	for i in rings_n:
		for q: Array in [[0.0, 0.90, 0.35], [0.30, 1.10, 1.0], [0.85, 1.0, 0.7]]:
			var t := (i + float(q[0])) / rings_n * 0.96
			path.append(fine[int(t * 200.0)])
			rad.append(r * (1.0 - pow(t, 1.6) * 0.93) * float(q[1]))
			tone.append(q[2])
	path.append(fine[200])
	rad.append(0.0006)
	tone.append(1.0)
	b.group()
	b.paint(Color(1, worn, 0), part)
	var base: int = b.v.size()
	b.sweep(path, Vector3(0, 0, 1), sides, func(i: int, j: int) -> Vector2: return Vector2(cos(TAU * j / sides), sin(TAU * j / sides)) * float(rad[i]), false)
	for i in range(base, b.v.size()):
		var k := (i - base) / sides
		b.col[i] = Color(lerpf(0.55, 1.1, tone[k]), worn * lerpf(0.25, 1.0, float(k) / path.size()) * tone[k], 0)


# ---------------------------------------------------------------- a boot

static func _shaft(side: float, y: float, a: float, d: float) -> Vector3:
	return leg(side, y, a, d)


static func _boot(b, side: float) -> void:
	b.use(leg_w(side))
	# the shaft, to just under the knee
	var rings := []
	for e: Array in [[0.545, 0.002], [0.555, 0.016], [0.545, 0.022], [0.49, 0.018], [0.42, 0.016], [0.35, 0.016], [0.28, 0.017], [0.22, 0.019], [0.17, 0.020], [0.12, 0.022], [0.055, 0.026]]:
		var ring := []
		for j in 20:
			ring.append(_shaft(side, e[0], TAU * j / 20.0, e[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(0.95, 0, 0), Q.LEATHER)
	b.tube(rings, false)
	# iron hoops round it, spikes out of them (none on the inside, where the other leg passes)
	for q: Array in [[0.530, 0.021, 8], [0.365, 0.019, 8], [0.195, 0.019, 7]]:
		var y: float = q[0]
		var hoop := []
		for e: Array in [[0.019, 0.012], [0.019, 0.026], [0.0, 0.032], [-0.019, 0.026], [-0.019, 0.012]]:
			var ring := []
			for j in 20:
				ring.append(_shaft(side, y + float(e[0]), TAU * j / 20.0, e[1]))
			hoop.append(ring)
		b.group()
		b.paint(Color(0.95, 0, 0), Q.IRON)
		b.tube(hoop, false)
		for k in int(q[2]):
			var a := lerpf(-0.50, PI + 0.45, float(k) / (int(q[2]) - 1))
			if absf(a) < 0.25:
				continue
			var p := _shaft(side, y, a, 0.026)
			S.spike(b, p, Vector3(sin(a) * side, 0.10, cos(a)), 0.072 if k % 2 == 0 else 0.056, 0.0165)
	# skulls: a big one under the knee, two lower down
	for q: Array in [[0.30, 0.450, 0.128, 1], [-0.12, 0.285, 0.112, 0], [0.78, 0.290, 0.098, 0], [1.25, 0.445, 0.096, 0]]:
		var a: float = q[0]
		var p := _shaft(side, q[1], a, 0.045)
		S.skull(b, p, Vector3(sin(a) * side, 0.06, cos(a)), Vector3.UP, q[2], fposmod(a * 3.1 + side * 0.3, 1.0), leg_w(side).call(p), q[3])
	b.use(leg_w(side))
	_foot(b, side)


# The foot: a thick sole, the heel's counter, three iron straps over his bare instep.
static func _sole_w(t: float) -> Vector2:
	# (how far in and out of the foot's middle it reaches)
	var e := pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 5.0), 0.0), 0.5)
	return Vector2(lerpf(0.082, 0.098, smoothstep(0.2, 0.75, t)), lerpf(0.084, 0.118, smoothstep(0.2, 0.7, t)) - 0.02 * smoothstep(0.8, 1.0, t)) * lerpf(0.25, 1.0, e)


static func _foot(b, side: float) -> void:
	var rings := []
	for i in 14:
		var t := 0.5 - 0.5 * cos(PI * i / 13.0)
		var w := _sole_w(t)
		var z := lerpf(-0.178, 0.292, t)
		var ring := []
		for q: Vector2 in [Vector2(-0.97, 0.0), Vector2(-1.0, 0.012), Vector2(-1.0, 0.040), Vector2(-0.93, 0.050), Vector2(0.93, 0.050), Vector2(1.0, 0.040), Vector2(1.0, 0.012), Vector2(0.97, 0.0)]:
			ring.append(Vector3((FX + (q.x * w.x if q.x < 0.0 else q.x * w.y)) * side, q.y + (0.010 * smoothstep(0.85, 1.0, t)), z))
		rings.append(ring)
	b.group()
	b.paint(Color(0.9, 1, 0), Q.LEATHER)
	b.tube(rings, true)
	# the boot over the heel and the sides of the foot
	var up := []
	for i in 9:
		var t := lerpf(0.01, 0.60, i / 8.0)
		var w := _sole_w(t) * 0.97
		var z := lerpf(-0.178, 0.292, t)
		var h := lerpf(0.145, 0.115, smoothstep(0.1, 0.6, t))
		var ring := []
		for j in 11:
			var a := PI * j / 10.0
			var x := -cos(a)
			ring.append(Vector3((FX + signf(x) * pow(absf(x), 0.7) * (w.x if x < 0.0 else w.y)) * side, 0.044 + pow(sin(a), 0.7) * h, z))
		up.append(ring)
	b.group()
	b.paint(Color(0.9, 0, 0), Q.LEATHER)
	var mid := Vector3(FX * side, 0.06, 0.02)
	b.grid(up, func(p: Vector3) -> Vector3: return p - mid)
	for q: Array in [[0.600, 0.116, 0.022], [0.715, 0.094, 0.019]]:
		var rows := []
		for e: Array in [[-1.0, 0.0], [-0.9, 0.011], [0.9, 0.011], [1.0, 0.0]]:
			var t: float = float(q[0]) + float(e[0]) * float(q[2]) / 0.47
			var w := _sole_w(t)
			var row := []
			for j in 11:
				var a := PI * j / 10.0
				var x := -cos(a)
				row.append(Vector3((FX + signf(x) * pow(absf(x), 0.7) * (w.x if x < 0.0 else w.y)) * side, 0.040 + pow(sin(a), 0.7) * (float(q[1]) + float(e[1])), lerpf(-0.178, 0.292, t)))
			rows.append(row)
		b.group()
		b.paint(Color(0.95, 0, 0), Q.IRON)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - Vector3(FX * side, 0.05, p.z))
		for a: float in [1.0, 1.75, 2.4]:
			var x := -cos(a)
			var w := _sole_w(q[0])
			var p := Vector3((FX + signf(x) * pow(absf(x), 0.7) * (w.x if x < 0.0 else w.y)) * side, 0.040 + pow(sin(a), 0.7) * (float(q[1]) + 0.010), lerpf(-0.178, 0.292, q[0]))
			S.spike(b, p, Vector3(x * side * 0.7, 1.0, 0.25), 0.040, 0.0125)
	for k in 4:
		var t: float = [0.14, 0.32, 0.50, 0.03][k]
		var w := _sole_w(t)
		var out := Vector3(side, 0.2, 0) if k < 3 else Vector3(0, 0.25, -1)
		var p := Vector3((FX + w.y * 0.95) * side, 0.085, lerpf(-0.178, 0.292, t)) if k < 3 else Vector3(FX * side, 0.11, -0.160)
		S.spike(b, p, out, 0.055, 0.0150)


# ================================================================ the tail

static func tail(skin: String) -> Dictionary:
	return {
		"pts": [Vector3(0, 1.03, -0.20), Vector3(-0.01, 0.90, -0.39), Vector3(-0.05, 0.68, -0.57), Vector3(-0.15, 0.49, -0.71), Vector3(-0.30, 0.45, -0.80), Vector3(-0.42, 0.57, -0.84), Vector3(-0.45, 0.76, -0.82)],
		"r": [[0.0, 0.098], [0.25, 0.084], [0.55, 0.064], [0.85, 0.046], [1.0, 0.036]],
		"sides": 12, "n": 34, "col": Color(skin) * Color(0.50, 0.28, 0.33), "col2": Color(skin) * Color(0.56, 0.32, 0.38), "grad": [0.3, 1.0],
		"part": DT_PLAIN, "seg": [17, 0.055],
		"tip": [],
		"swish": 0.8, "stiff": 0.9,
	}
const DT_PLAIN := 0.0


# Its point: a broad barbed arrowhead of the same bright blue skin as his wings, ribbed down the middle.
static func tail_tip() -> ArrayMesh:
	if _cache.has("tip"):
		return _cache["tip"]
	var b := K.Bag.new()
	b.use(["elbowIK.r"])           # (the stand-in for the tail's last bone: demon_tail.gd Sway.BONES)
	b.paint(Color(1, 0, 1), 0.0)
	var c := Vector3(-0.452, 0.752, -0.818)
	var up := Vector3(-0.10, 1.0, 0.06).normalized()
	var side := Vector3(0.55, 0.05, 0.84)
	side = (side - up * side.dot(up)).normalized()
	var n := side.cross(up)
	# [out to the side, up, thickness] from the barb's point in, then up to the tip
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.0, 1.0]:
			var rows := []
			for i in 9:
				var t := i / 8.0
				var spine := c + up * lerpf(-0.015, 0.265, t)
				var edge := c + up * (lerpf(-0.085, 0.265, pow(t, 0.85))) + side * s * 0.115 * (1.0 - pow(t, 1.25)) * (1.0 + 0.10 * sin(t * 9.0))
				var row := []
				for j in 4:
					var u := j / 3.0
					row.append(spine.lerp(edge, u) + n * f * 0.026 * (1.0 - t * 0.9) * (1.0 - u * u) + up * 0.02 * sin(PI * u) * (1.0 - t))
				rows.append(row)
			b.group()
			b.grid(rows, func(_p: Vector3) -> Vector3: return n * f)
	_cache["tip"] = b.commit()
	return _cache["tip"]


static func tip_mat() -> ShaderMaterial:
	return K.material("djinn_demon_tail_tip", "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + TIP)


const TIP := """
varying vec3 rp;
void vertex() { rp = CUSTOM0.xyz; }
void fragment() {
	float m = fbm(rp * 22.0);
	vec2 ve = cracks(vec2(UV.x * 2.2 + 0.4 * m, UV.y * 5.0), 5);
	float vein = smoothstep(0.09, 0.01, ve.x);
	float edge = smoothstep(0.72, 1.0, UV.x);
	vec3 c = mix(vec3(0.02, 0.16, 0.60), vec3(0.08, 0.55, 1.0), clamp(0.1 + 0.8 * m, 0.0, 1.0));
	c = mix(c, vec3(0.35, 0.88, 1.0), clamp(vein * 0.6 + edge * 0.6, 0.0, 1.0));
	NORMAL = bump(normalize(NORMAL), VERTEX, 0.003 * vein + 0.002 * m, 0.8);
	ALBEDO = L(c);
	EMISSION = L(c) * (0.35 + 0.5 * vein + 0.4 * edge);
	ROUGHNESS = 0.45;
}
"""


# ================================================================ he stands wide: each leg moved out from under him, and crouched, his knees apart
# round his belly.
class Stance extends SkeletonModifier3D:
	const OUT := 0.050
	const KNEES := 0.34

	var _l := []
	var _hips := -1

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if _l.is_empty():
			_hips = sk.find_bone("hips")
			for s in ["l", "r"]:
				_l.append([sk.find_bone("upperleg." + s), sk.find_bone("lowerleg." + s)])
		if _hips < 0 or _l[0].has(-1) or _l[1].has(-1):
			return
		var hp := sk.get_bone_global_pose(_hips)
		var turn := (hp * sk.get_bone_global_rest(_hips).affine_inverse()).basis.orthonormalized()
		for i in 2:
			var side := 1.0 if i == 0 else -1.0
			var up := sk.get_bone_global_pose(_l[i][0])
			var par := sk.get_bone_global_pose(sk.get_bone_parent(_l[i][0]))
			var at := up.origin + turn * Vector3(side * OUT, 0, 0)
			# (how far the thigh points forward: nothing standing, all of it in a deep crouch)
			var d := turn.inverse() * (sk.get_bone_global_pose(_l[i][1]).origin - up.origin)
			var fwd := smoothstep(0.75, 1.35, atan2(d.z, maxf(-d.y, 0.0)))
			var b := Basis((turn * Vector3.UP).normalized(), side * KNEES * fwd) * up.basis
			sk.set_bone_pose_position(_l[i][0], par.affine_inverse() * at)
			sk.set_bone_pose_rotation(_l[i][0], (par.basis.inverse() * b).get_rotation_quaternion())
