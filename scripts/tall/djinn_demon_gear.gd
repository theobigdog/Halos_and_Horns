# The Cursed Djinn's trousers, boots and belt (djinn_demon.gd): wide indigo trousers, gathered over the tops of heavy black
# boots with polished steel caps; a broad belt with a mended iron plate for a buckle, two fat powder pouches beside it, a
# loop of chain. Model space at rest (tall_kit.gd).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")

static var _cache := {}


static func legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	_trousers(b)
	_boots(b)
	_belt(b)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ the trousers

# How full the cloth hangs by height, and where it is gathered into the boot.
const FULL := [[0.37, 0.007], [0.395, 0.022], [0.43, 0.043], [0.48, 0.047], [0.56, 0.043], [0.66, 0.037], [0.78, 0.030], [0.9, 0.026], [1.0, 0.022], [1.2, 0.012]]
const SEAT_Y := 0.958          # where the legs part
const HIP_D := 0.0165          # how far the cloth stands off at the crotch; over the hips it draws in (_hip_d)
const CUFF_Y := 0.372


static func _wrinkle(side: float, y: float, an: float) -> float:
	var cx := cos(an)
	var sx := sin(an)
	# long folds falling down the leg, gathering into tight ones over the boot; slanting pulls behind the knee and at the hip
	var fall := smoothstep(1.02, 0.8, y)
	var w := 0.75 * fall * sin(an * 5.0 + 1.3 * side + 1.6 * sin(y * 5.0 + side) + 1.2 * sin(an * 2.0 + side))
	var ga := smoothstep(0.53, 0.42, y)
	w = lerpf(w, sin(an * 9.0 + 1.1 * sin(an * 2.0 + side) + 7.0 * y), ga * 0.75)
	w += 0.8 * G.g(y - 0.63, 0.075) * (0.35 + 0.65 * maxf(-cx, 0.0)) * G.crease((1.12 - y) * 15.0 + 0.9 * sx + 1.5 * K.noise2(cx * 1.7 + side * 3.0, y * 9.0))
	w += 0.5 * G.g(y - 0.99, 0.085) * G.crease((1.12 - y) * 10.0 - 1.1 * absf(sx) + side)
	w += 0.5 * (K.noise2(cx * 2.2 + side * 5.0, y * 14.0 + sx * 2.2) - 0.5)
	# the cloth sags over the boot in two rolls
	w += 0.7 * ga * sin((y - 0.37) * 75.0 + 1.3 * sin(an + side))
	return w


# One piece, like real ones: each half runs from the waistband down round his hip and on into the leg, its inner side
# starting at the crotch (so there is no edge where a leg goes into the seat).
#   columns 0..HALF: from the middle of his front round the outside to the middle of his back; then the inside of the leg
const HALF := 16
const INNER := 6
const A0 := -0.95              # round the leg, where its inner side begins (from the front toward the outside)


static func _trousers(b) -> void:
	for side: float in [-1.0, 1.0]:
		var rows := []
		var cols := []
		var ys := [1.402, 1.36, 1.31, 1.25, 1.19, 1.13, 1.08, 1.035, 0.997, SEAT_Y]
		var y := 0.94
		while y > CUFF_Y:
			ys.append(y)
			y -= lerpf(0.040, 0.019, maxf(maxf(smoothstep(0.52, 0.44, y), G.g(y - 0.63, 0.06)), smoothstep(0.86, 0.95, y)))
		ys.append(CUFF_Y)
		for yy: float in ys:
			var row := []
			var cc := []
			for j in HALF + INNER + 1:
				var an := 0.0
				var hip := Vector3.ZERO
				# how far the cloth has gone over from hanging on his hips to hanging round this leg: from high on the outside,
				# at once where the legs part
				var wide := pow(maxf(sin(PI * minf(float(j) / HALF, 1.0)), 0.0), 0.4)
				var wt := clampf((lerpf(SEAT_Y, 1.18, wide) - yy) / lerpf(0.13, 0.30, wide), 0.0, 1.0)
				var w := lerpf(pow(wt, 0.7), smoothstep(0.0, 1.0, wt), wide)
				var hy := maxf(yy, SEAT_Y)
				if j <= HALF:
					var u := float(j) / HALF
					an = lerpf(A0, PI - A0, u)
					hip = M.torso_th(hy, PI * u * side, _hip_d(hy), 1.0)
				else:
					var v := float(j - HALF) / INNER
					an = lerpf(PI - A0, TAU + A0, v)
					var back := M.torso_th(SEAT_Y, PI * side, HIP_D, 1.0)
					var front := M.torso_th(SEAT_Y, 0.0, HIP_D, 1.0)
					hip = back.lerp(front, v)
				if j == 0 or j >= HALF:
					hip.x = 0.0
				hip.y = yy
				var wr := _wrinkle(side, yy, an) * smoothstep(1.12, 1.0, yy)
				var full := K.curve(FULL, yy)
				# (never fuller than half the gap between his legs on the inside)
				var inn := maxf(-sin(an), 0.0)
				var d := minf(full, lerpf(1.0, 0.030, inn)) + wr * minf(0.0035 + full * 0.17, 0.0095) * (1.0 - 0.35 * inn)
				var q := hip
				if w > 0.0:
					q = hip.lerp(M.leg_point(side, yy, an, maxf(d, 0.005)), w)
				# pulls running out and up from the crotch
				var ax := absf(q.x)
				var pull := (G.crease((1.10 - yy) * 15.0 - 9.0 * ax) - 0.25) * G.g(yy - 1.0, 0.085) * smoothstep(0.0, 0.03, ax) * smoothstep(0.22, 0.12, ax)
				if j > 0 and j < HALF:
					q += Vector3(0, 0, signf(q.z)) * 0.0035 * pull
				row.append(q)
				var li := clampf(0.80 + 0.30 * wr * smoothstep(1.0, 0.9, yy) + 0.24 * pull, 0.25, 1.1) * lerpf(0.55, 1.0, smoothstep(CUFF_Y, CUFF_Y + 0.035, yy))
				li *= 1.0 - 0.45 * (1.0 if j > HALF else 0.0) * smoothstep(0.80, 0.95, yy)
				cc.append(Color(li, 0, clampf(an / TAU, 0.0, 1.0)))
			# (one even line down the outside, from the hip to the thigh)
			var t := (yy - 0.84) / 0.30
			if t > 0.0 and t < 1.0:
				var want := lerpf(absf(M.leg_point(side, 0.84, PI * 0.5, K.curve(FULL, 0.84)).x), absf(M.torso_th(1.14, PI * 0.5 * side, _hip_d(1.14), 1.0).x), t) + 0.006 * sin(PI * t)
				var dx := want - absf((row[HALF / 2] as Vector3).x)
				for j in range(1, HALF):
					row[j] += Vector3(side * dx * pow(sin(PI * j / HALF), 2.0), 0, 0)
			rows.append(row)
			cols.append(cc)
		var seat := ys.find(SEAT_Y)
		b.group()
		b.paint(Color.WHITE, Q.CLOTH)
		# the hips: front to back only
		var top := rows.slice(0, seat + 1).map(func(r): return r.slice(0, HALF + 1))
		var topc := cols.slice(0, seat + 1).map(func(r): return r.slice(0, HALF + 1))
		var grp: int = b.cur_grp
		G.grid_c(b, top, topc, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z))
		b.cur_grp = grp
		G.grid_c(b, rows.slice(seat), cols.slice(seat), func(p: Vector3) -> Vector3:
			var c := M.leg_center(side, p.y)
			return Vector3(p.x - c.x, -0.04 * smoothstep(0.88, 0.95, p.y), p.z - c.z))


static func _hip_d(y: float) -> float:
	return lerpf(HIP_D, 0.0065, smoothstep(1.02, 1.2, y))


# ================================================================ the boots

static func _shaft_d(y: float) -> float:
	return lerpf(0.016, 0.0195, smoothstep(0.1, 0.35, y)) + 0.0036 * sin(y * 92.0) * G.g(y - 0.18, 0.06)


static func _boots(b) -> void:
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 0, 0), Q.BOOT)
		var shaft := []
		for y: float in [0.415, 0.408, 0.4, 0.36, 0.31, 0.26, 0.22, 0.19, 0.16, 0.13, 0.1, 0.07]:
			var ring := []
			for j in 16:
				ring.append(M.leg_point(side, y, TAU * j / 16.0, _shaft_d(y) - (0.006 if y > 0.41 else 0.0)))
			shaft.append(ring)
		b.tube(shaft, false)
		_foot(b, side)
		# straps: one under the gathered cloth, one over the instep, a steel buckle on the outside of each
		for q: Array in [[0.345, 0.0135, 0.0, 1.15], [0.172, 0.0125, 0.02, 0.95]]:
			var sy: float = q[0]
			var srings := []
			for e: Array in [[-1.0, -0.003], [-0.92, 0.0045], [0.92, 0.0045], [1.0, -0.003]]:
				var ring := []
				for j in 16:
					var a := TAU * j / 16.0
					var y := sy + float(q[1]) * float(e[0]) + float(q[2]) * cos(a)
					ring.append(M.leg_point(side, y, a, _shaft_d(y) + 0.0035 + float(e[1])))
				srings.append(ring)
			b.group()
			b.paint(Color(1, 0, 0), Q.LEATHER)
			b.tube(srings, false)
			var a0: float = q[3]
			var bp := M.leg_point(side, sy + float(q[2]) * cos(a0), a0, _shaft_d(sy) + 0.0125)
			b.paint(Color(1, 0, 0), Q.STEEL)
			G.buckle(b, bp, Vector3(sin(a0) * side, 0, cos(a0)), Vector3.UP, 0.018, 0.016, 0.0031)
			for k in 2:
				var ar := a0 - 0.55 - 0.3 * k
				var rp := M.leg_point(side, sy + float(q[2]) * cos(ar), ar, _shaft_d(sy) + 0.008)
				Q.rivet(b, rp, Vector3(sin(ar) * side, 0, cos(ar)), 0.0042)


# The foot: rings along it, a thick sole with a heel and lugs cut into its edge, a polished steel cap over the toes.
const Z0 := -0.137
const Z1 := 0.238
const WIDE := [[0.0, 0.041], [0.2, 0.046], [0.45, 0.054], [0.62, 0.060], [0.78, 0.0585], [0.9, 0.050], [1.0, 0.034]]
const TOP := [[0.0, 0.12], [0.1, 0.134], [0.28, 0.14], [0.42, 0.128], [0.58, 0.104], [0.74, 0.093], [0.88, 0.083], [1.0, 0.062]]
const SOLE := [[0.0, 0.044], [0.22, 0.044], [0.3, 0.036], [0.45, 0.029], [0.6, 0.027], [1.0, 0.029]]


static func _foot_ring(side: float, t: float, d: float, n: int, low := 0.0) -> Array:
	var z := lerpf(Z0, Z1, t) + d * smoothstep(0.85, 1.0, t)
	var re := pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)
	var top := K.curve(TOP, t) + d * re
	var bot := K.curve(SOLE, t) - 0.001 + low
	var w := K.curve(WIDE, t) * re + 0.0004 + d * re
	var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004
	var xin := 0.004 * smoothstep(0.5, 1.0, t)
	var ring := []
	for j in n:
		var a := TAU * j / n
		var cx := cos(a)
		var sy := sin(a)
		ring.append(Vector3((M.HIP_X - xin) * side + signf(cx) * pow(absf(cx), 0.74) * w, (top + bot) * 0.5 + signf(sy) * pow(absf(sy), 0.74 if sy > 0.0 else 0.45) * hh, z))
	return ring


static func _foot(b, side: float) -> void:
	var rings := []
	var srings := []
	var nr := 11
	for i in nr + 1:
		var t := 0.5 - 0.5 * cos(float(i) / nr * PI)
		rings.append(_foot_ring(side, t, 0.0, 12))
		var re := pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)
		var sw := K.curve(WIDE, t) * re + 0.0055 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s1 := K.curve(SOLE, t) + 0.0015
		var xin := 0.004 * smoothstep(0.5, 1.0, t)
		var sring := []
		for q: Vector2 in [Vector2(0.94, -1), Vector2(1, -0.2), Vector2(1, 0.72), Vector2(0.93, 1), Vector2(-0.93, 1), Vector2(-1, 0.72), Vector2(-1, -0.2), Vector2(-0.94, -1)]:
			sring.append(Vector3((M.HIP_X - xin) * side + q.x * sw, lerpf(0.014 * arch, s1, q.y * 0.5 + 0.5), lerpf(Z0 - 0.003, Z1 + 0.004, t)))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 0, 0), Q.BOOT)
	b.tube(rings, true)
	b.group()
	b.paint(Color(0.9, 1, 0), Q.BOOT)
	b.tube(srings, true)
	# the steel cap
	var cap := []
	for q: Array in [[0.655, -0.001], [0.66, 0.0035], [0.675, 0.0048], [0.74, 0.0048], [0.82, 0.0048], [0.89, 0.0048], [0.945, 0.0048], [0.98, 0.0048], [0.996, 0.0048], [1.0, 0.0046]]:
		cap.append(_foot_ring(side, q[0], q[1], 14, 0.003))
	b.group()
	b.paint(Color(1, 0, 0), Q.STEEL)
	b.tube(cap, true)
	for k in 5:
		var a := lerpf(0.35, PI - 0.35, k / 4.0)
		var r0: Array = _foot_ring(side, 0.69, 0.0052, 36, 0.003)
		var p: Vector3 = r0[int(a / TAU * 36.0)]
		Q.rivet(b, p, Vector3(cos(a), sin(a), 0.1), 0.0042)


# ================================================================ the belt

static func hip(th: float, y: float, d: float) -> Vector3:
	return M.torso_th(y, th, d, 1.0)


const BELT_Y := 1.322
const BELT_H := 0.034


static func _belt(b) -> void:
	var y_of := func(th: float) -> float: return BELT_Y - 0.012 * cos(th)
	b.paint(Color(1, 1, 0), Q.LEATHER)
	G.plate(b, func(s: float, t: float, d: float) -> Vector3:
		var th := lerpf(-PI, PI, s)
		return hip(th, float(y_of.call(th)) + BELT_H * (1.0 - 2.0 * t), 0.011 + d), 32, 4, 0.0, 0.0095, 0.02, Color(1, 1, 0))
	# the buckle: an iron plate, broken across once and mended with a fat bead
	var c := hip(0.0, BELT_Y - 0.012, 0.022)
	var at := func(s: float, t: float, d: float) -> Vector3:
		var x := (s - 0.5) * 0.118
		var y := (0.5 - t) * 0.088
		# (its corners cut off)
		var k := maxf(absf(x) / 0.059 + absf(y) / 0.044 - 1.62, 0.0)
		x -= signf(x) * k * 0.022
		y -= signf(y) * k * 0.018
		return Vector3(c.x + x, c.y + y, c.z + d - 3.2 * x * x)
	b.paint(Color(1, 0.3, 0), Q.IRON)
	var base: int = b.v.size()
	G.plate(b, at, 9, 7, -0.006, 0.0085, 0.08, Color(1, 0.3, 0))
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i] - c
		b.col[i].g = clampf(1.02 - absf(p.x * 0.55 + p.y + 0.004) / 0.03, 0.12, 1.0)
	var seam := []
	for i in 13:
		var x := lerpf(-0.052, 0.052, i / 12.0)
		var y := -0.004 - x * 0.55 + 0.004 * sin(i * 1.9)
		seam.append(Vector3(c.x + x, c.y + y, c.z + 0.0085 - 3.2 * x * x))
	Q.weld(b, seam, 0.0066)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			if sx * sy > 0.0:
				var p := Vector3(c.x + 0.041 * sx, c.y + 0.03 * sy, c.z + 0.0085 - 3.2 * 0.041 * 0.041)
				Q.rivet(b, p, Vector3(0, 0, 1), 0.0068, Q.STEEL, 8)
	# the pouches: two in front, clear of the coat
	for q: Array in [[0.60, 1.0, 1.0], [-0.60, 1.0, 1.05]]:
		_pouch(b, q[0], q[1], q[2])
	# the chain from the buckle's side round to his right hip
	b.paint(Color(0.95, 0.35, 0), Q.IRON)
	var h1 := hip(-0.28, 1.287, 0.026)
	var h2 := hip(-1.02, 1.285, 0.028)
	G.chain(b, K.spline([h1, h1.lerp(h2, 0.2) + Vector3(0.0, -0.085, 0.022), h1.lerp(h2, 0.55) + Vector3(-0.012, -0.145, 0.034), h1.lerp(h2, 0.86) + Vector3(-0.008, -0.09, 0.02), h2], 22), 0.030, 0.0046)
	for h: Vector3 in [h1, h2]:
		var n := Vector3(h.x, 0, h.z).normalized()
		b.paint(Color(1, 0, 0), Q.STEEL)
		G.torus(b, h + n * 0.003, n.cross(Vector3.UP), 0.0095, 0.0028, 10, 5)


# A fat leather pouch on the belt at `th` round him: a bag full to its seams, a flap buttoned down over it, and a little of
# the powder spilt along its edge.
static func _pouch(b, th: float, kw: float, kh: float) -> void:
	var n := Vector3(sin(th), 0, cos(th))
	var s := Vector3.UP.cross(n).normalized()
	var hw := 0.036 * kw
	var hh := 0.047 * kh
	var c := hip(th, BELT_Y - 0.016, 0.0165) + Vector3(0, -0.026 * kh, 0) + n * 0.017
	var bones := M.body_weights(hip(th, BELT_Y, 0.0))
	b.use(func(_p: Vector3) -> Dictionary: return bones)
	b.group()
	b.paint(Color(0.92, 0, 0), Q.LEATHER)
	b.blob(c, 8, 12, func(d: Vector3) -> Vector3:
		var x := d.dot(s)
		var z := d.dot(n)
		var y := d.y
		var p := 4.2
		var k := pow(pow(absf(x), p) + pow(absf(y), p) + pow(absf(z), 2.6), -1.0 / 3.4)
		var full := 1.0 + 0.07 * sin(x * 9.0 + th * 3.0) * smoothstep(0.2, -0.8, y) + 0.10 * smoothstep(0.3, -0.7, y)
		return s * x * k * hw * full + Vector3.UP * y * k * hh + n * z * k * 0.0225 * full)
	# the flap
	b.paint(Color(1, 1, 0), Q.LEATHER)
	var flap := func(u: float, t: float, d: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		var back := lerpf(-0.018, 0.0295, smoothstep(0.0, 0.42, t))
		var y := hh + 0.004 - (hh * 1.12) * smoothstep(0.30, 1.0, t) * (1.0 - 0.2 * x * x)
		y -= 0.006 * absf(smoothstep(0.0, 0.42, t) * 2.0 - 1.0)
		var up := lerpf(1.0, 0.0, smoothstep(0.2, 0.46, t))
		return c + s * x * hw * 1.1 + Vector3.UP * (y + d * up) + n * (back + d * (1.0 - up) - 0.004 * x * x + 0.004 * smoothstep(0.4, 0.8, t))
	G.plate(b, flap, 5, 9, -0.001, 0.0065, 0.1, Color(1, 1, 0))
	var p: Vector3 = flap.call(0.5, 0.84, 0.0065)
	Q.rivet(b, p, n, 0.0078, Q.STEEL, 9)
	b.use(M.rule())
