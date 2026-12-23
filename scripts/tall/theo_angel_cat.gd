# The Master Crafter's cat (theo_angel.gd): all black, a real cat's face, tall wide-set ears dusky pink-gray inside, big yellow-green
# eyes. It lies over his right shoulder with its forearms on the armor and its paws hanging over the edge, its back round behind his
# neck, its tail up on his other side; a thin dark red collar with studs and a lit red stone, its own small ring of light overhead.
# Rigid on the chest bone, alive in its shader (theo_angel_mat.gd CAT) on its own clock (`phase`, from its own fixed-seed
# RandomNumberGenerator, one of six values so the materials are shared): it breathes, looks about and holds each look, flicks an ear,
# swishes its tail and gives a slow cat's blink. Nothing flashes, and nothing it does looks at anyone.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/theo_angel_mat.gd")
const Halo = preload("res://scripts/tall/theo_angel_halo.gd")

const HEAD := Vector3(-0.262, 2.116, 0.086)      # its head's middle (model space, at rest)
const YAW := 0.16                                # its face turned a little toward his
const PITCH := 0.06
const NECK_C := Vector3(-0.2555, 2.05, 0.056)   # the collar's middle; the head turns about a point just under it

# (CUSTOM0.w; the shader's list is the same)
const P_BODY := 0.0
const P_HEAD := 1.0
const P_EAR := 2.0       # COLOR.r its side (0 its right, 1 its left), .g 1 the back of it; UV across -1..1, up 0..1
const P_TAIL := 3.0      # UV2.y along
const P_EYE := 4.0       # UV -1..1 across the eye, COLOR.r its side
const P_NOSE := 5.0
const P_WHISKER := 6.0
const P_COLLAR := 7.0    # UV.x round, UV2.x across -1..1
const P_GEM := 8.0
const P_LIGHT := 9.0     # COLOR.r 1 a stone, UV2.x how far round

const EYE := Vector3(0.0292, 0.0045, 0.0445)     # an eye's middle (head space), how far it is turned out
const EYE_TURN := 0.36
const EYE_R := Vector3(0.0148, 0.0140, 0.0115)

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


# ================================================================ the head's shape: a signed distance (head space)

static func head_sd(p: Vector3) -> float:
	var a := Vector3(absf(p.x), p.y, p.z)
	var e := Q.ell(a, Vector3(0, 0.007, -0.006), Vector3(0.0605, 0.0525, 0.055))
	# (full cheeks low down, a flat forehead, a brow over each eye)
	e = Q.smin(e, Q.ell(a, Vector3(0.0315, -0.0165, 0.014), Vector3(0.0325, 0.0275, 0.032)), 0.022)
	e = Q.smin(e, Q.ell(a, Vector3(0.0225, 0.0245, 0.036), Vector3(0.018, 0.009, 0.013)), 0.012)
	# (the bridge of the nose, the two pads of the muzzle, the chin)
	e = Q.smin(e, Q.cap(a, Vector3(0, 0.021, 0.0425), Vector3(0, -0.0105, 0.0595), 0.0115, 0.0072), 0.013)
	e = Q.smin(e, Q.ell(a, Vector3(0.0102, -0.0235, 0.0505), Vector3(0.0142, 0.0106, 0.0138)), 0.011)
	e = Q.smin(e, Q.ell(a, Vector3(0, -0.0375, 0.041), Vector3(0.0135, 0.0095, 0.0125)), 0.01)
	# (the eyes' sockets)
	return -Q.smin(-e, Q.ell(a, Vector3(0.0290, 0.0045, 0.0585), Vector3(0.0158, 0.0142, 0.0125)), 0.007)


static func _mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["chest"])
	# ---- the body: chest over his shoulder, the back round behind his neck
	b.group()
	b.paint(Color(1, 1, 1), P_BODY)
	var spine := [[Vector3(-0.259, 1.974, 0.1), 0.012], [Vector3(-0.2585, 1.984, 0.092), 0.034], [Vector3(-0.257, 1.995, 0.068), 0.0445], [Vector3(-0.25, 2.013, 0.03), 0.054],
			[Vector3(-0.23, 2.024, -0.022), 0.0605], [Vector3(-0.19, 2.022, -0.08), 0.056], [Vector3(-0.13, 2.012, -0.13), 0.0515], [Vector3(-0.06, 2.008, -0.158), 0.056],
			[Vector3(0.01, 2.012, -0.17), 0.0645], [Vector3(0.055, 2.006, -0.172), 0.053], [Vector3(0.085, 2.0, -0.176), 0.03]]
	_limb(b, spine, 12, true)
	_limb(b, [[Vector3(-0.2535, 2.018, 0.04), 0.046], [Vector3(-0.2555, 2.046, 0.052), 0.0425], [HEAD + Vector3(0.004, -0.028, -0.014), 0.043]], 12, false)
	# (a hind leg drawn up on his other shoulder, the foot hanging)
	_limb(b, [[Vector3(0.022, 2.012, -0.196), 0.03], [Vector3(0.04, 1.992, -0.208), 0.039], [Vector3(0.066, 1.968, -0.212), 0.031], [Vector3(0.085, 1.944, -0.206), 0.0195], [Vector3(0.093, 1.918, -0.205), 0.0165], [Vector3(0.095, 1.9, -0.212), 0.0175]], 9, true)
	# ---- the forearms on the armor, the paws hanging over its edge
	for q: Array in [[Vector3(-0.232, 2.008, 0.052), Vector3(-0.226, 1.99, 0.096), Vector3(-0.221, 1.962, 0.138), Vector3(-0.2185, 1.921, 0.158), Vector3(-0.2185, 1.897, 0.164)],
			[Vector3(-0.287, 2.006, 0.04), Vector3(-0.295, 1.985, 0.082), Vector3(-0.2975, 1.955, 0.124), Vector3(-0.298, 1.914, 0.146), Vector3(-0.297, 1.89, 0.152)]]:
		_limb(b, [[q[0], 0.034], [q[1], 0.0285], [q[2], 0.0225], [q[3], 0.0195], [q[4], 0.0175]], 9, false)
		b.group()
		b.paint(Color(1, 1, 1), P_BODY)
		var dn := ((q[4] as Vector3) - (q[3] as Vector3)).normalized()
		var fw := Vector3.RIGHT.cross(dn).normalized()
		if fw.z < 0.0:
			fw = -fw
		b.blob((q[4] as Vector3) + dn * 0.006 + fw * 0.0025, 7, 12, func(d: Vector3) -> Vector3:
			# (four toes: three grooves down its front)
			var toe := 1.0 - 0.075 * maxf(cos(d.x * 10.0), 0.0) * smoothstep(0.1, 0.8, d.z) if absf(d.x) < 0.8 else 1.0
			return (Vector3.RIGHT * d.x * 0.0225 + dn * -d.y * (0.0185 if d.y < 0.0 else 0.02) + fw * d.z * 0.0195) * toe)
	# ---- the head
	b.group()
	b.paint(Color(1, 1, 1), P_HEAD)
	var hc := Vector3(0, -0.002, 0.004)
	b.blob(_h(hc), 18, 26, func(d: Vector3) -> Vector3: return _hb() * (d * Q.cast(hc, d, head_sd, 0.09)))
	# ---- the ears: tall, set wide, cupped forward
	for s: float in [-1.0, 1.0]:
		for back: bool in [false, true]:
			b.group()
			b.paint(Color(0.5 + 0.5 * s, 1 if back else 0, 0), P_EAR)
			var rows := []
			var uvs := []
			for i in 6:
				var v: float = [0.0, 0.26, 0.52, 0.76, 0.92, 1.0][i]
				var row := []
				var ur := []
				for j in 5:
					var x := j / 2.0 - 1.0
					var w := 0.0345 * pow(1.0 - v, 0.72) * (1.0 - 0.12 * v) + 0.0008
					var c := Vector3(0.0375 * s, 0.026, -0.006).lerp(Vector3(0.0565 * s, 0.099, -0.013), v)
					var bow := 0.0165 * pow(1.0 - v, 0.8) * (1.0 - x * x)
					row.append(_h(c + Vector3(x * w * 0.95, -x * s * w * 0.36, -bow + 0.004 * absf(x) - (0.0022 if back else 0.0) * (1.0 - x * x))))
					ur.append(Vector2(x, v))
				rows.append(row)
				uvs.append(ur)
			Q.sheet(b, rows, uvs, [], [], _hb() * Vector3(0, 0, -1.0 if back else 1.0))
	# ---- the eyes: a dome in each socket, turned a little out
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0.5 + 0.5 * s, 0, 0), P_EYE)
		var T := Basis(Vector3.UP, EYE_TURN * s) * Basis(Vector3.RIGHT, -0.06)
		var c := Vector3(EYE.x * s, EYE.y, EYE.z)
		var base: int = b.v.size()
		b.add(_h(c + T * Vector3(0, 0, EYE_R.z)), Vector2.ZERO)
		for k: float in [0.42, 0.76, 1.0]:
			for j in 16:
				var a := TAU * j / 16.0
				b.add(_h(c + T * Vector3(cos(a) * k * EYE_R.x, sin(a) * k * EYE_R.y, EYE_R.z * sqrt(1.0 - k * k * 0.97))), Vector2(cos(a), sin(a)) * k)
		var out := _hb() * T * Vector3(0, 0, 1)
		for j in 16:
			var j2 := (j + 1) % 16
			b.tri(base, base + 1 + j, base + 1 + j2, out)
			for k in 2:
				var p := base + 1 + k * 16
				b.tri(p + j, p + j2, p + 16 + j2, out)
				b.tri(p + j, p + 16 + j2, p + 16 + j, out)
	# ---- the nose, the whiskers
	b.group()
	b.paint(Color(1, 1, 1), P_NOSE)
	b.blob(_h(Vector3(0, -0.0125, 0.0648)), 4, 8, func(d: Vector3) -> Vector3: return _hb() * Vector3(d.x * 0.0062 * (1.0 + 0.45 * d.y), d.y * 0.0038, d.z * 0.004))
	b.paint(Color(1, 1, 1), P_WHISKER)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var p0 := Vector3((0.0155 + 0.002 * (k % 2)) * s, -0.0265 + 0.0042 * k, 0.0605 - 0.002 * (k % 2))
			var path := []
			var far: float = [0.056, 0.07, 0.076, 0.066][k]
			for i in 6:
				var t := i / 5.0
				path.append(_h(p0 + Vector3(far * s * t, (0.0085 * k - 0.009) * t + 0.012 * t - 0.03 * t * t, 0.004 * t - 0.024 * t * t)))
			Q.tube(b, path, func(t: float) -> float: return 0.00062 * (1.0 - 0.75 * t), 3, 0.0, false)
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
	for q: Array in [[-1.0, 0.0425, -0.0064], [-0.8, 0.0482, -0.0058], [0.8, 0.0482, 0.0058], [1.0, 0.0425, 0.0064]]:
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
	var low := NECK_C + fr * 0.0505
	var gem := low + Vector3(0, -0.0255, 0.013)
	b.paint(Color(1, 1, 1), P_COLLAR)
	Q.tube(b, [low + Vector3(0, 0.003, -0.001), low.lerp(gem, 0.45) + Vector3(0, 0.002, 0.003)], 0.0022, 5, 0.0, false)
	b.paint(Color(1, 1, 1), P_GEM)
	var T := Q.frame(gem, Vector3(fr.x, 0.22, fr.z))
	T.basis = T.basis * Basis.from_scale(Vector3(0.0145, 0.0195, 1.0))
	Q.lathe(b, T, [[0.0, -0.007], [1.0, -0.001], [0.93, 0.0035], [0.5, 0.0085], [0.0, 0.0085]], 4, true)
	# ---- its halo
	Halo.ring(b, _h(Vector3(0, 0.152, 0.0)), 0.072, 0.0021, 6, 0.0092, 0.3, 28, 3, P_LIGHT)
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
