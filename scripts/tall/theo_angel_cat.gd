# The Master Crafter's cat (theo_angel.gd): all black, a real cat's head (head_sd: flat between the ears, wide at the cheeks, a short
# muzzle with two whisker pads, a small chin). Its eyes are painted into the face's own surface (theo_angel_mat.gd CAT), so nothing
# stands proud of the fur. It lies over his right shoulder, chest and shoulders up, one forepaw on the armor and the other hanging
# over its edge, its back round behind his neck, its tail up on his other side; a thin dark red collar with a few studs and a lit red
# stone, its own small ring of light overhead.
# Rigid on the chest bone, alive in its shader (theo_angel_mat.gd CAT) on its own clock (`phase`, from its own fixed-seed
# RandomNumberGenerator, one of six values so the materials are shared): it breathes, looks about and holds each look, flicks an ear,
# swishes its tail and gives a slow cat's blink. Nothing flashes, and nothing it does looks at anyone.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/theo_angel_mat.gd")
const Halo = preload("res://scripts/tall/theo_angel_halo.gd")

const HEAD := Vector3(-0.261, 2.104, 0.088)      # its head's middle (model space, at rest)
const YAW := 0.16                                # its face turned a little toward his
const PITCH := 0.06
const FACE := Vector3(0.95, 1.12, 1.0)           # (the shader's list is the same)
const NECK_C := Vector3(-0.2555, 2.055, 0.055)   # the collar's middle; the head turns about a point just under it

# (CUSTOM0.w; the shader's list is the same)
const P_BODY := 0.0
const P_HEAD := 1.0
const P_EAR := 2.0       # COLOR.r its side (0 its right, 1 its left), .g 1 the back of it; UV across -1..1, up 0..1
const P_TAIL := 3.0      # UV2.y along
const P_NOSE := 5.0
const P_WHISKER := 6.0
const P_COLLAR := 7.0    # UV.x round, UV2.x across -1..1
const P_GEM := 8.0
const P_LIGHT := 9.0     # COLOR.r 1 a stone, UV2.x how far round

static var _cache := {}
static var _count := 0


static func add(sk: Skeleton3D, _m: Material = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150 + _count * 7919
	_count += 1
	K.hang(sk, "chest", "TA_Cat", _mesh(), Mat.cat(snappedf(rng.randf() * 96.0, 16.0)))


static func _hb() -> Basis:
	return Basis(Vector3.UP, YAW) * Basis(Vector3.RIGHT, PITCH)


static func _h(p: Vector3) -> Vector3:           # head space (its face along +z) -> model space
	return HEAD + _hb() * p


static func _f(p: Vector3) -> Vector3:           # the same for its face, as head_sd has it: drawn a little taller and narrower
	return _h(p * FACE)


# ================================================================ the shapes: signed distances

# Its head (head space: +z its nose, +y up).
static func head_sd(p: Vector3) -> float:
	var a := Vector3(absf(p.x), p.y, p.z)
	# the skull, its corners under the ears, the cheeks: widest low down
	var e := Q.ell(a, Vector3(0, 0.002, -0.012), Vector3(0.0535, 0.0475, 0.05))
	e = Q.smin(e, Q.ell(a, Vector3(0.033, 0.018, -0.014), Vector3(0.0235, 0.021, 0.024)), 0.02)
	e = Q.smin(e, Q.ell(a, Vector3(0.0345, -0.0095, 0.0015), Vector3(0.029, 0.0225, 0.0285)), 0.02)
	# (flat between the ears)
	e = -Q.smin(-e, 0.0425 - a.y - 0.16 * a.z, 0.02)
	# the jaw, narrowing to the chin
	e = Q.smin(e, Q.ell(a, Vector3(0, -0.031, 0.02), Vector3(0.0285, 0.0175, 0.033)), 0.018)
	# the forehead, the brow over each eye, the bridge of the nose
	e = Q.smin(e, Q.ell(a, Vector3(0, 0.0185, 0.0195), Vector3(0.036, 0.0195, 0.0225)), 0.014)
	e = Q.smin(e, Q.cap(a, Vector3(0.014, 0.0155, 0.0375), Vector3(0.042, 0.0195, 0.0215), 0.0055, 0.005), 0.016)
	e = Q.smin(e, Q.cap(a, Vector3(0, 0.0165, 0.036), Vector3(0, -0.013, 0.0585), 0.0085, 0.0068), 0.014)
	# the eyes' hollows, and the eyes' own round lying in them
	e = -Q.smin(-e, Q.ell(a, Vector3(0.0272, 0.0005, 0.0525), Vector3(0.0165, 0.013, 0.013)), 0.007)
	e = Q.smin(e, a.distance_to(Vector3(0.0254, 0.0002, 0.0262)) - 0.0165, 0.003)
	# the muzzle: its root, the two pads, the chin
	e = Q.smin(e, Q.ell(a, Vector3(0, -0.0235, 0.047), Vector3(0.0205, 0.0125, 0.02)), 0.009)
	e = Q.smin(e, Q.ell(a, Vector3(0.0098, -0.0258, 0.061), Vector3(0.0118, 0.0088, 0.0112)), 0.003)
	return Q.smin(e, Q.ell(a, Vector3(0, -0.0392, 0.052), Vector3(0.0112, 0.0074, 0.0118)), 0.004)


# Its chest, shoulders and neck (model space).
static func chest_sd(p: Vector3) -> float:
	var e := Q.ell(p, Vector3(-0.253, 2.008, 0.0), Vector3(0.056, 0.051, 0.07))
	e = Q.smin(e, Q.ell(p, Vector3(-0.2575, 1.995, 0.062), Vector3(0.0375, 0.043, 0.0345)), 0.022)
	e = Q.smin(e, Q.ell(p, Vector3(-0.2165, 1.999, 0.04), Vector3(0.0205, 0.034, 0.033)), 0.018)
	e = Q.smin(e, Q.ell(p, Vector3(-0.2985, 1.997, 0.034), Vector3(0.0205, 0.0345, 0.033)), 0.018)
	return Q.smin(e, Q.cap(p, Vector3(-0.2545, 2.02, 0.035), HEAD + Vector3(0.003, -0.022, -0.016), 0.0475, 0.0455), 0.02)


# A paw (its own space: +z where the toes point, +y the back of the paw): four toes.
static func paw_sd(p: Vector3) -> float:
	var e := Q.ell(p, Vector3(0, 0.0, -0.004), Vector3(0.0195, 0.0155, 0.02))
	for k in 4:
		var x := (k - 1.5) * 0.0098
		e = Q.smin(e, Q.ell(p, Vector3(x, -0.002, 0.0135 - absf(k - 1.5) * 0.0026), Vector3(0.0062, 0.0098, 0.0108)), 0.0022)
	return e


# A closed skin round c: rings about the axis T.z (its front pole), closer together in front, cast out to sd.
static func _skin(b, c: Vector3, T: Basis, rings: int, segs: int, sd: Callable, far: float, dense: float, put: Callable) -> void:
	b.group()
	var base: int = b.v.size()
	for i in rings + 1:
		var t := float(i) / rings
		var th := PI * (dense * t + (1.0 - dense) * t * t)
		for j in (1 if i == 0 or i == rings else segs):
			var f := TAU * (j + 0.5) / segs
			var d := T * Vector3(sin(th) * cos(f), sin(th) * sin(f), cos(th))
			b.add(put.call(c + d * Q.cast(c, d, sd, far)))
	var at := func(i: int, j: int) -> int: return base if i == 0 else (base + 1 + (i - 1) * segs + (j % segs if i < rings else 0))
	var mid: Vector3 = put.call(c)
	for i in rings:
		for j in segs:
			var p: int = at.call(i, j); var q: int = at.call(i, j + 1); var u: int = at.call(i + 1, j + 1); var w: int = at.call(i + 1, j)
			var out: Vector3 = (b.v[p] + b.v[q] + b.v[u] + b.v[w]) * 0.25 - mid
			if i > 0:
				b.tri(p, q, u, out)
			if i < rings - 1:
				b.tri(p, u, w, out)


static func _mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["chest"])
	# ---- the body: chest and shoulders up on his armor, the back round behind his neck
	b.paint(Color(1, 1, 1), P_BODY)
	_skin(b, Vector3(-0.256, 2.012, 0.025), Basis.IDENTITY, 15, 26, chest_sd, 0.16, 0.8, func(p: Vector3) -> Vector3: return p)
	_limb(b, [[Vector3(-0.245, 2.01, -0.015), 0.054], [Vector3(-0.23, 2.022, -0.04), 0.0585], [Vector3(-0.19, 2.022, -0.085), 0.056], [Vector3(-0.13, 2.012, -0.13), 0.0515], [Vector3(-0.06, 2.008, -0.158), 0.056],
			[Vector3(0.01, 2.012, -0.17), 0.0645], [Vector3(0.055, 2.006, -0.172), 0.053], [Vector3(0.085, 2.0, -0.176), 0.03]], 12, true)
	# (a hind leg drawn up on his other shoulder, the foot hanging)
	_limb(b, [[Vector3(0.022, 2.012, -0.196), 0.03], [Vector3(0.04, 1.992, -0.208), 0.039], [Vector3(0.066, 1.968, -0.212), 0.031], [Vector3(0.085, 1.944, -0.206), 0.0195], [Vector3(0.093, 1.918, -0.205), 0.0165], [Vector3(0.095, 1.9, -0.212), 0.0175]], 9, true)
	# ---- the forelegs: its right one lies on the armor, the paw flat on the slope; the left comes round from the elbow and hangs over the edge
	for q: Array in [
			[[Vector3(-0.2965, 1.997, 0.044), Vector3(-0.3075, 1.978, 0.071), Vector3(-0.3105, 1.954, 0.102), Vector3(-0.31, 1.9325, 0.128)], Vector3(-0.3095, 1.9155, 0.1495), Vector3(-0.02, -0.66, 0.75), Vector3(0, 0.75, 0.66)],
			[[Vector3(-0.2175, 1.998, 0.048), Vector3(-0.2055, 1.976, 0.085), Vector3(-0.2145, 1.9555, 0.126), Vector3(-0.2335, 1.9345, 0.163)], Vector3(-0.241, 1.9015, 0.1835), Vector3(-0.1, -0.97, 0.2), Vector3(-0.05, 0.2, 0.97)]]:
		var pts: Array = q[0]
		var path: Array = K.spline([pts[0], pts[1], pts[2], pts[3], q[1]], 11)
		b.paint(Color(1, 1, 1), P_BODY)
		Q.tube(b, path, func(t: float) -> float: return K.curve([[0.0, 0.025], [0.28, 0.0228], [0.55, 0.0192], [0.8, 0.0165], [1.0, 0.0165]], t), 10, 0.0, false)
		var z := (q[2] as Vector3).normalized()
		var x := (q[3] as Vector3).cross(z).normalized()
		var P := Transform3D(Basis(x, z.cross(x), z), q[1])
		_skin(b, Vector3(0, -0.001, 0.0), Basis.IDENTITY, 9, 18, paw_sd, 0.04, 0.85, func(p: Vector3) -> Vector3: return P * p)
	# ---- the head
	b.paint(Color(1, 1, 1), P_HEAD)
	_skin(b, Vector3(0, -0.006, 0.006), Basis.IDENTITY, 30, 48, head_sd, 0.09, 0.62, _f)
	# ---- the ears: wide at the foot, at the corners of its head, cupped forward and a little out
	for s: float in [-1.0, 1.0]:
		for back: bool in [false, true]:
			b.group()
			b.paint(Color(0.5 + 0.5 * s, 1 if back else 0, 0), P_EAR)
			var rows := []
			var uvs := []
			for i in 8:
				var v: float = [-0.14, 0.06, 0.24, 0.42, 0.6, 0.77, 0.91, 1.0][i]
				var row := []
				var ur := []
				var arch := 4.0 * maxf(v, 0.0) * (1.0 - v)
				var near := Vector3(0.0125, 0.0365, 0.0065).lerp(Vector3(0.0555, 0.0745, -0.0105), v) + Vector3(-0.0016, 0.0032, 0) * arch
				var far := Vector3(0.0615, 0.0165, -0.0035).lerp(Vector3(0.0578, 0.074, -0.0115), v) + Vector3(0.0036, 0, 0) * arch
				for j in 7:
					var x := j / 3.0 - 1.0
					var bow := 0.0185 * pow(1.0 - v, 0.75) * (1.0 - x * x)
					var c := near.lerp(far, (x + 1.0) * 0.5) + Vector3(-0.22, 0.0, -1.0) * (bow + (0.0022 if back else 0.0) * (1.0 - x * x))
					row.append(_f(Vector3(c.x * s, c.y, c.z)))
					ur.append(Vector2(x, maxf(v, 0.0)))
				rows.append(row)
				uvs.append(ur)
			Q.sheet(b, rows, uvs, [], [], _hb() * Vector3(0.2 * s, 0, 1.0) * (-1.0 if back else 1.0))
	# ---- the nose: a small wedge, wide on top, the whiskers from the pads, two hairs over each eye
	b.group()
	b.paint(Color(1, 1, 1), P_NOSE)
	b.blob(_f(Vector3(0, -0.0165, 0.0688)), 6, 10, func(d: Vector3) -> Vector3: return _hb() * Vector3(d.x * 0.0074 * (0.68 + 0.44 * d.y), d.y * 0.0046, d.z * 0.0036 + d.y * -0.0016))
	b.paint(Color(1, 1, 1), P_WHISKER)
	for s: float in [-1.0, 1.0]:
		for q: Array in [[Vector3(0.0165, -0.0225, 0.0625), Vector3(0.047, 0.004, -0.014), 0.013], [Vector3(0.017, -0.026, 0.062), Vector3(0.05, -0.0045, -0.013), 0.0125],
				[Vector3(0.0155, -0.0295, 0.061), Vector3(0.042, -0.0125, -0.012), 0.011], [Vector3(0.02, 0.0165, 0.041), Vector3(0.012, 0.0185, 0.007), 0.004], [Vector3(0.0235, 0.017, 0.039), Vector3(0.019, 0.0155, 0.004), 0.005]]:
			var path := []
			for i in 6:
				var t := i / 5.0
				var p: Vector3 = (q[0] as Vector3) + (q[1] as Vector3) * t - Vector3(0, float(q[2]) * t * t, 0)
				path.append(_f(Vector3(p.x * s, p.y, p.z)))
			Q.tube(b, path, func(t: float) -> float: return 0.00034 * (1.0 - 0.7 * t), 3, 0.0, false)
	# ---- the tail, up on his other side
	b.paint(Color(1, 1, 1), P_TAIL)
	Q.tube(b, K.spline([Vector3(0.06, 2.006, -0.172), Vector3(0.13, 1.996, -0.19), Vector3(0.215, 2.005, -0.185), Vector3(0.262, 2.07, -0.17), Vector3(0.248, 2.155, -0.16), Vector3(0.232, 2.225, -0.155),
			Vector3(0.262, 2.285, -0.15), Vector3(0.305, 2.275, -0.145)], 24), func(t: float) -> float: return lerpf(0.026, 0.0165, smoothstep(0.0, 0.5, t)) * sqrt(maxf(1.0 - pow(smoothstep(0.86, 1.0, t), 2.0) * 0.94, 0.0)), 8)
	# ---- its collar: a thin band, studs painted on it, the stone hanging from it
	b.paint(Color(1, 1, 1), P_COLLAR)
	var ax := Vector3(0.02, 0.86, 0.36).normalized()
	var x := ax.cross(Vector3(0, 0, 1)).normalized()
	var y := ax.cross(x)
	b.group()
	var band := []
	var bu := []
	var b2 := []
	for q: Array in [[-1.0, 0.0455, -0.004], [-0.75, 0.0508, -0.0035], [0.75, 0.0508, 0.0035], [1.0, 0.0455, 0.004]]:
		var row := []
		var ur := []
		var u2 := []
		for i in 25:
			var a := TAU * (i % 24) / 24.0
			row.append(NECK_C + (x * cos(a) + y * sin(a)) * float(q[1]) + ax * float(q[2]))
			ur.append(Vector2(i / 24.0, 0))
			u2.append(Vector2(q[0], 0))
		band.append(row)
		bu.append(ur)
		b2.append(u2)
	Q.sheet(b, band, bu, b2, [], (x * cos(PI) + y * sin(PI)))
	var fr := (_hb() * Vector3(0, 0, 1))
	fr = (fr - ax * fr.dot(ax)).normalized()
	var low := NECK_C + fr * 0.0527
	var gem := low + Vector3(0, -0.0225, 0.011)
	b.paint(Color(1, 1, 1), P_COLLAR)
	Q.tube(b, [low + Vector3(0, 0.003, -0.001), low.lerp(gem, 0.45) + Vector3(0, 0.002, 0.003)], 0.0018, 5, 0.0, false)
	b.paint(Color(1, 1, 1), P_GEM)
	var T := Q.frame(gem, Vector3(fr.x, 0.22, fr.z))
	T.basis = T.basis * Basis.from_scale(Vector3(0.0125, 0.0165, 1.0))
	Q.lathe(b, T, [[0.0, -0.007], [1.0, -0.001], [0.93, 0.0035], [0.5, 0.0085], [0.0, 0.0085]], 4, true)
	# ---- its halo (the shader has its middle, radius, tilt and stones too: RING_C ...)
	Halo.ring(b, _h(Vector3(0, 0.136, 0.0)), 0.072, 0.0021, 6, 0.0092, 0.3, 28, 3, P_LIGHT)
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


# A round limb through [point, radius] rows, smoothed.
static func _limb(b, pts: Array, sides: int, caps: bool) -> void:
	b.paint(Color(1, 1, 1), P_BODY)
	var path := []
	var rad := []
	for p: Array in pts:
		path.append(p[0])
		rad.append(p[1])
	Q.tube(b, path, func(t: float) -> float: return rad[clampi(roundi(t * (rad.size() - 1)), 0, rad.size() - 1)], sides, 0.0, caps)
