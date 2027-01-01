# The angels' STARTER body (AB; Dec 8 night, Ted: new players start with two of four simple sets per team, "fairly
# interchangeable pieces ... the taller, better graphics", "not necessarily as amazing quality as the other ones").
# ONE unisex figure for all four angel starter sets (angel_novice.gd, angel_sentinel.gd, angel_pilgrim.gd,
# angel_herald.gd), so EVERY head fits EVERY upper and EVERY lower: a lean, graceful, slightly stylized youthful
# figure, neither clearly a man nor a woman. Built like the men's figure (tall_figure_m.gd, whose surface code is
# copied here and retuned: no edits to it): the rig's joints at the men's rests (no narrowed shoulders: the body kind
# "angel_starter" is not "woman"), a slimmer torso with a soft waist and no bust, a gentle chest plane, slim contoured
# arms, lean legs, slender hands and feet, a neck between the two figures' with no Adam's apple.
#
# THE SEAMS every piece respects (so any head / upper / lower join cleanly):
#   NECK     the head owns the neck (angel_head.gd: NECK below, a shadowless mesh from 1.84 into the head); the upper's
#            torso runs up into its sheath (as M's), bare skin above each set's neckline.
#   WAIST    the lower's hips run from the crotch up to LOWER_TOP (1.42) hugging the body (d <= LOWER_D above
#            LOWER_HUG_Y 1.22, then free to flare); the upper's torso comes down to UPPER_HEM (1.28-1.30) at least
#            UPPER_D off the body, so it always laps over the lower's waistband. Nothing on an upper hangs lower than
#            UPPER_HEM within 3 cm of the hips (a satchel on the left hip stands further out; the Herald's horn rides
#            the lower on the right).
#   WRISTS   the upper owns arms and hands (sleeves, bracers, cuffs).
#   ANKLES   the lower owns legs and feet (sandals, boots, shoes).
#   SHOULDERS a hood's cowl (a head piece) stays outside COWL_CLEAR off the torso over the trapezius and chest, which
#            every upper stays inside of there (necklines, straps, capes at most 2.4 cm off the body within 0.17 of the
#            neck).
#   BACK     wings (with the upper) root WING_ROOT behind the back; nothing on an upper stands more than 3 cm off it.
#
# One shader (`material`) paints every upper and lower piece by part id (P_*), the cloth colour in COLOR (as seen),
# and for the bodice (P_BODICE) the signed distance to the garment's edge in UV2.x (skin past it), so the painted edge
# and the cloth's thickness step are one and the same line. Skin is painted the same as angel_head.gd's (SKIN_GLSL).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")      # (only its collarbones: M.use_bones, for a neckline that bares them)

# ---------------------------------------------------------------- the seams
const LOWER_TOP := 1.42
const LOWER_D := 0.004
const LOWER_HUG_Y := 1.22
const UPPER_HEM := 1.285
const UPPER_D := 0.011
const COWL_CLEAR := 0.034
# (Dec 13: at z -0.175 the wings' roots stood 23-37 mm off the back (the Novice's bare-backed upper furthest). Now the
# wing's front sits ~6 mm inside the Novice's back and ~20 mm inside the Sentinel's armour, at rest: no gap on any set.)
const WING_ROOT := Vector3(0.085, 1.70, -0.132)

# ---------------------------------------------------------------- landmarks (model space, at rest)
const NECK_Y := 1.9
const TOP_Y := 1.975
const SHOULDER_Y := 1.88
const ARMPIT_Y := 1.725
const CHEST_Y := 1.66
const WAIST_Y := 1.41
const HIP_Y := 1.12
const HIP_W := 0.214
const CROTCH_Y := 0.955
const JOINT := Vector3(0.254409, 1.821344, 0.0)
const ARM_Y := 1.821344
const ELBOW_X := 0.628734
const WRIST_X := 0.979294
const HAND_X := 1.075267

# The head's neck: [y, radius], depth radius * 1.05, centre z neck_zc(y) (between the two figures', no Adam's apple)
const NECK := [[1.84, 0.088], [1.9, 0.083], [1.918, 0.0715], [1.95, 0.0685], [2.04, 0.068]]
const NECK_SHEATH := [[1.84, 0.064], [1.86, 0.08], [1.875, 0.0888], [1.89, 0.0888], [1.9, 0.0868], [1.91, 0.0822],
		[1.92, 0.0768], [1.927, 0.0734], [1.935, 0.0688], [1.945, 0.0652], [1.96, 0.0642], [1.975, 0.064]]
const SHEATH_K := 0.012

# ---------------------------------------------------------------- the torso
# [y, half width, half depth, centre z]: a lean V from the shoulders to a soft waist (0.166), hips a little fuller
# (0.214: neither a man's straight line nor a woman's flare), a slim ribcage, no bust.
const TORSO := [
	[0.955, 0.04, 0.04, -0.012], [0.975, 0.088, 0.065, -0.013], [1.0, 0.135, 0.087, -0.014], [1.04, 0.183, 0.101, -0.015],
	[1.08, 0.206, 0.109, -0.015], [1.12, 0.214, 0.112, -0.014], [1.17, 0.209, 0.11, -0.011], [1.23, 0.195, 0.106, -0.006],
	[1.3, 0.179, 0.103, -0.002], [1.36, 0.169, 0.101, 0.001], [1.41, 0.166, 0.101, 0.003], [1.47, 0.17, 0.104, 0.005],
	[1.54, 0.179, 0.108, 0.007], [1.6, 0.187, 0.11, 0.007], [1.66, 0.192, 0.11, 0.005], [1.72, 0.193, 0.107, 0.002],
	[1.78, 0.19, 0.102, -0.002], [1.82, 0.186, 0.099, -0.005], [1.85, 0.182, 0.097, -0.006], [1.868, 0.176, 0.094, -0.007],
	[1.877, 0.169, 0.092, -0.008], [1.886, 0.158, 0.088, -0.009], [1.894, 0.144, 0.083, -0.01], [1.901, 0.128, 0.078, -0.011],
	[1.908, 0.11, 0.071, -0.012], [1.916, 0.089, 0.063, -0.013], [1.924, 0.07, 0.053, -0.013], [1.932, 0.051, 0.042, -0.013],
	[1.942, 0.031, 0.028, -0.012], [1.958, 0.014, 0.014, -0.011],
]
const EXP := [[0.955, 2.0], [1.02, 2.15], [1.12, 2.25], [1.41, 2.2], [1.6, 2.3], [1.72, 2.4], [1.8, 2.4], [1.86, 2.3],
		[1.9, 2.1], [1.958, 2.0]]
const SEAT := 0.026

static var _cache := {}
static var _cols := {}


static func _col(table: Array, k: int) -> Array:
	var key := Vector2i(table.size() * 1000 + int(table[0][0] * 1000.0) + int(table[1][1] * 100000.0), k)
	var c = _cols.get(key)
	if c == null:
		c = table.map(func(r): return [r[0], r[k]])
		_cols[key] = c
	return c


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A gentle chest plane (no pectoral shelf, no bust): the upper chest full under the collarbones, easing into the ribs.
const CHEST := 0.013
const CHEST_TOP := 1.872
static func _chest(y: float, x: float) -> float:
	if y >= CHEST_TOP or y <= 1.48:
		return 0.0
	var ax := absf(x)
	var u := CHEST_TOP - y
	var ramp := sqrt(u * u + 0.016 * 0.016) - 0.016
	var down := 1.0 - exp(-ramp / 0.06)
	var under := smoothstep(1.5, 1.63, y)
	var across := smoothstep(0.2, 0.1, ax) * lerpf(0.88, 1.0, smoothstep(0.004, 0.03, ax))
	return CHEST * down * under * across


static func _front(y: float, x: float) -> float:
	return _chest(y, x) + 0.004 * g(y - 1.24, 0.07) * g(x, 0.1)


const CLAVICLE := 0.0018
static func _collarbones(y: float, ax: float) -> float:
	var along := smoothstep(0.014, 0.05, ax) * smoothstep(0.18, 0.13, ax)
	if along <= 0.0:
		return 0.0
	var yc := 1.866 + 0.016 * smoothstep(0.02, 0.17, ax)
	return along * (CLAVICLE * g(y - yc, 0.011) - 0.0008 * g(y - yc + 0.022, 0.014))


static func _seat(y: float, x: float) -> float:
	var vy := g(y - 1.09, 0.09 if y > 1.09 else 0.05)
	var a := maxf(g(x - 0.075, 0.06), g(x + 0.075, 0.06))
	var mid := 0.55 * g(x, 0.065)
	var lobe := 0.5 * (a + mid + sqrt((a - mid) * (a - mid) + 0.006)) - 0.039
	return SEAT * vy * clampf(lobe, 0.0, 1.0)


static func neck_zc(y: float) -> float:
	return -0.006 + 0.012 * (y - 1.84) / 0.2


static func neck_base_r(y: float) -> float:
	return K.curve(NECK_SHEATH, y)


static func neck_skin_r(y: float) -> float:
	return maxf(K.curve(NECK, y), neck_base_r(y) if y < 1.94 else 0.0)


static func _smax(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	return lerpf(b, a, h) + k * h * (1.0 - h)


# The torso's surface at height y, angle a (0 the left, PI / 2 the front). Round the neck it never falls inside the
# neck's sheath.
static func torso_point(y: float, a: float, _bridge := 0.0, over := false) -> Vector3:
	var p := _torso_raw(y, a)
	if y > 1.835:
		var zc := neck_zc(y)
		var v := Vector2(p.x, p.z - zc)
		var l := v.length()
		if l > 1e-6:
			var u := v / l
			var rho := 1.0 / sqrt(u.x * u.x + (u.y / 1.05) * (u.y / 1.05))
			var d := _smax(l / rho, neck_base_r(y), SHEATH_K) * rho
			p = Vector3(u.x * d, y, zc + u.y * d)
	if M._bones > 0.0 and y > 1.785:
		return M.boned(p, NECK, over, smoothstep(0.135, 0.095, absf(p.x)))      # (gone before the arm's root)
	return p


static func _torso_raw(y: float, a: float) -> Vector3:
	var hw := K.curve(_col(TORSO, 1), y)
	var hd := K.curve(_col(TORSO, 2), y)
	var zc := K.curve(_col(TORSO, 3), y)
	var e := K.curve(EXP, y)
	var c := cos(a)
	var s := sin(a)
	var x := signf(c) * pow(absf(c), 2.0 / e) * hw
	var z := signf(s) * pow(absf(s), 2.0 / e) * hd
	if s > 0.0:
		z += _front(y, x) * smoothstep(0.0, 0.6, s)
		if M._bones <= 0.0:
			z += _collarbones(y, absf(x)) * smoothstep(0.2, 0.7, s)
	else:
		z -= _seat(y, x) * smoothstep(0.0, 0.6, -s)
		z += 0.006 * g(x, 0.024) * smoothstep(1.2, 1.35, y) * smoothstep(1.86, 1.7, y) * (-s)
		z -= 0.008 * g(y - 1.7, 0.075) * g(absf(x) - 0.08, 0.042) * (-s)
	x += signf(x) * 0.004 * g(y - 1.66, 0.07) * smoothstep(0.55, 0.95, absf(c))
	return Vector3(x, y, z + zc)


static func torso_normal(y: float, a: float, _bridge := 0.0) -> Vector3:
	var e := 0.002
	var da := torso_point(y, a + e) - torso_point(y, a - e)
	var dy := torso_point(minf(y + e, TOP_Y), a) - torso_point(maxf(y - e, CROTCH_Y), a)
	var n := da.cross(dy).normalized()
	var p := torso_point(y, a)
	if n.dot(Vector3(p.x, 0.0, p.z - K.curve(_col(TORSO, 3), y))) < 0.0:
		n = -n
	return n


static func torso_out(y: float, a: float, d: float, _bridge := 1.0) -> Vector3:
	if d == 0.0:
		return torso_point(y, a)
	return torso_point(y, a, 0.0, true) + torso_normal(y, a) * d


# The angle (for torso_point) of the point on the front / back at this x.
static func front_a(y: float, x: float) -> float:
	var hw := K.curve(_col(TORSO, 1), y)
	var e := K.curve(EXP, y)
	return acos(clampf(signf(x) * pow(minf(absf(x) / hw, 1.0), e * 0.5), -1.0, 1.0))


static func torso_half_w(y: float) -> float:
	return K.curve(_col(TORSO, 1), y)


static func torso_half_d(y: float) -> float:
	return K.curve(_col(TORSO, 2), y)


static func torso_zc(y: float) -> float:
	return K.curve(_col(TORSO, 3), y)


static func torso_ys(y0 := CROTCH_Y, y1 := TOP_Y) -> Array:
	var key := "ys_%.3f_%.3f_%s" % [y0, y1, M._bones > 0.0]
	if _cache.has(key):
		return _cache[key]
	var out := [y0]
	var y := y0
	while y < y1 - 0.004:
		var step := 0.026
		step = minf(step, lerpf(0.026, 0.008, g(y - 1.9, 0.06)))
		step = minf(step, lerpf(0.026, 0.01, g(y - 0.97, 0.03)))
		if M._bones > 0.0:
			step = minf(step, lerpf(0.026, 0.0058, smoothstep(1.812, 1.843, y) * smoothstep(1.93, 1.9, y)))   # the collarbones
		y = minf(y + step, y1)
		out.append(y)
	if out[-1] < y1:
		out.append(y1)
	_cache[key] = out
	return out


const ROOT_DIP := 0.0015
const ROOT_DIP_IN := 0.008
static func _root_dip(y: float, a: float) -> float:
	var aa := wrapf(a, -PI, PI)
	if absf(aa) > PI * 0.5:
		aa = signf(aa) * PI - aa
	if absf(aa) >= FOOT_A or y < FOOT_BOT or y > FOOT_TOP:
		return 0.0
	var sn := aa / FOOT_A
	var c := sqrt(maxf(1.0 - sn * sn, 0.0))
	var half := (FOOT_TOP - FOOT_BOT) * 0.5
	var mid := (FOOT_TOP + FOOT_BOT) * 0.5 - FOOT_Y
	var yt := FOOT_Y + c * half + c * c * mid
	var yb := FOOT_Y - c * half + c * c * mid
	var m := minf(minf(y - yb, yt - y), (FOOT_A - absf(aa)) * 0.12)
	if m <= 0.0:
		return 0.0
	return ROOT_DIP * smoothstep(0.0, ROOT_DIP_IN, m)


# ---------------------------------------------------------------- garments on the torso
# A torso garment from y0 to y1, `segs` round: dfn(p0: Vector3, y, a) -> [d, edge] for the base point p0 on the skin
# (d its offset out, edge its signed distance to the garment's edge, < 0 on the cloth: written to UV2.x). Open ends;
# the skin under the arms' roots is drawn ROOT_DIP inside as the bare figure's is.
static func torso_garment(b, y0: float, y1: float, segs: int, dfn: Callable, ys := []) -> void:
	var rows := []
	var u2 := []
	var uvs := []
	var list: Array = ys if not ys.is_empty() else torso_ys(y0, y1)
	var ds := []
	# (segs + 1 round: the last column repeats the first, so UV.x runs 0 .. 1 without a jump at the back)
	for i in list.size():
		var y: float = list[i]
		var row := []
		var r2 := []
		var ru := []
		var dr := []
		for s in segs + 1:
			var a := TAU * s / segs - PI * 0.5
			var p0 := torso_point(y, a)
			var n := torso_normal(y, a)
			var de = dfn.call(p0, y, a)
			if M._bones > 0.0 and y > 1.785:
				# (the cloth goes over the collarbones without their hollows)
				p0 = p0.lerp(torso_point(y, a, 0.0, true), smoothstep(0.008, -0.002, float(de.y)))
			var p := p0 + n * (float(de.x) - _root_dip(y, a))
			row.append(p)
			if de is Vector4:
				r2.append(Vector2(de.z, de.w))
				ru.append(Vector2(de.y, float(s) / segs))
			else:
				r2.append(Vector2(de.y, 0.0))
				ru.append(Vector2(float(s) / segs, float(i) / maxf(list.size() - 1, 1)))
			dr.append(float(de.x))
		rows.append(row)
		u2.append(r2)
		uvs.append(ru)
		ds.append(dr)
	# (where the cloth's offset steps, at a neckline, the mesh keeps its own normals so the lip shows)
	var steady := PackedByteArray()
	for i in list.size():
		for s in segs + 1:
			var d0: float = ds[i][s]
			var ok := absf(float(ds[maxi(i - 1, 0)][s]) - d0) < 0.0004 and absf(float(ds[mini(i + 1, list.size() - 1)][s]) - d0) < 0.0004
			steady.append(1 if ok else 0)
	_mark(b, ["t", b.v.size(), list, segs + 1, steady, segs])
	b.grid(rows, func(p: Vector3) -> Vector3:
		return Vector3(p.x, 0.0, p.z - torso_zc(clampf(p.y, CROTCH_Y, TOP_Y))), false, uvs, u2)


# A neckline: [front y, side y, back y, V depth, V half width]: the edge's height at the polar angle phi round the
# neck's axis (0 the left, PI / 2 the front), the V cut into the front. Its signed distance (y - edge: > 0 skin).
static func neck_edge(phi: float, nl: Array) -> float:
	var s := sin(phi)
	var c := cos(phi)
	var y: float
	if s >= 0.0:
		y = lerpf(float(nl[1]), float(nl[0]), pow(s, 1.6))
	else:
		y = lerpf(float(nl[1]), float(nl[2]), pow(-s, 1.6))
	if s > 0.0 and float(nl[3]) > 0.0:
		var t := absf(c) / float(nl[4])
		y -= float(nl[3]) * maxf(0.0, 1.0 - t) * maxf(0.0, 1.0 - t * 0.2)
	return y


static func neck_sd(p: Vector3, nl: Array) -> float:
	var phi := atan2((p.z - neck_zc(p.y)) / 1.05, p.x)
	return p.y - neck_edge(phi, nl)


# The usual bodice field: cloth `d` out below the neckline (and inside `cuff` along the arms), skin past it, the step
# eased over 3 mm either side of the edge; the hem a little further out (UPPER_D at UPPER_HEM).
static func bodice_field(nl: Array, d: float, cuff := 9.0) -> Callable:
	return func(p0: Vector3, _y := 0.0, _a := 0.0) -> Vector2:
		var e := neck_sd(p0, nl) if absf(p0.x) < 0.24 else -1.0
		e = maxf(e, absf(p0.x) - cuff)
		var on := 1.0 - smoothstep(-0.0035, 0.0025, e)
		var hem := smoothstep(UPPER_HEM + 0.06, UPPER_HEM, p0.y) * (UPPER_D - d)
		return Vector2((d + maxf(hem, 0.0)) * on, e)


# ---------------------------------------------------------------- the arms
# [x, centre drop, height radius, depth radius]: slim, between the two figures'.
const ARM := [
	[0.13, -0.025, 0.079, 0.067], [0.18, -0.021, 0.078, 0.069], [0.23, -0.012, 0.0715, 0.069], [0.28, -0.005, 0.0645, 0.0665],
	[0.34, -0.002, 0.0595, 0.0625], [0.4, 0.0, 0.0532, 0.0552], [0.46, 0.0, 0.0502, 0.0522], [0.52, 0.0, 0.0477, 0.05],
	[0.58, 0.0, 0.0423, 0.0455], [0.635, 0.0, 0.0374, 0.042], [0.69, 0.0, 0.041, 0.0472], [0.75, 0.0, 0.0405, 0.0468],
	[0.82, 0.0, 0.0376, 0.0452], [0.88, 0.0, 0.0326, 0.0418], [0.94, 0.0, 0.0296, 0.039], [0.985, 0.0, 0.0278, 0.0376],
]
const ARM_X0 := 0.13
const ARM_ZS := [[0.12, 0.0], [0.254, 0.0], [0.629, -0.0215], [0.979, -0.0028], [1.1, -0.0028]]
const DELTOID := 0.014
const BICEPS := 0.0085
const TRICEPS := 0.0098
const OLECRANON := 0.0045
const FOREARM := 0.0128
const FLEXORS := 0.0062


static func _arm_shape(x: float, phi: float) -> float:
	var c := cos(phi)
	var top := maxf(c, 0.0)
	var v_end := 0.395 + 0.065 * top * sqrt(top)
	var delt := DELTOID * smoothstep(-0.55, 0.45, c) * (lerpf(0.5, 1.0, smoothstep(0.27, 0.33, x)) if x <= 0.33 else smoothstep(v_end, 0.33, x))
	var bi := BICEPS * g(_ang(phi, PI * 0.5), 0.75) * g(x - 0.49, 0.07)
	var tri := TRICEPS * g(_ang(phi, -2.05), 0.85) * g(x - 0.44, 0.085)
	var ole := OLECRANON * g(_ang(phi, -PI * 0.5), 0.55) * g(x - 0.628, 0.02)
	var fore := smoothstep(0.62, 0.69, x) * smoothstep(0.95, 0.7, x)
	var brach := FOREARM * g(_ang(phi, 0.45), 0.95) * fore
	var flex := FLEXORS * g(_ang(phi, -2.4), 0.9) * smoothstep(0.63, 0.69, x) * smoothstep(0.88, 0.7, x)
	return delt + bi + tri + ole + brach + flex


static func _ang(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


static func arm_r(x: float) -> float:
	if x < ARM_JOIN:
		return 0.5 * (K.curve(_col(ARM, 2), x) + K.curve(_col(ARM, 3), x))
	var c := arm_center(1.0, x)
	var r := 0.0
	for j in 16:
		r = maxf(r, (_arm_tube_point(1.0, x, TAU * j / 16.0) - c).length())
	return r


static func arm_center(side: float, x: float) -> Vector3:
	return Vector3(x * side, ARM_Y + K.curve(_col(ARM, 1), x), K.curve(ARM_ZS, x))


static func arm_point(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	if x < ARM_JOIN:
		var s := clampf((x - ARM_X0) / (ARM_JOIN - ARM_X0), 0.0, 1.0)
		var p := _flare(s, phi)
		if d != 0.0:
			p += _flare_normal(s, phi) * d
		p.x *= side
		return p
	return _arm_tube_point(side, x, phi, d)


static func arm_normal(side: float, x: float, phi: float) -> Vector3:
	if x < ARM_JOIN:
		var s := clampf((x - ARM_X0) / (ARM_JOIN - ARM_X0), 0.0, 1.0)
		var n := _flare_normal(s, phi)
		n.x *= side
		return n
	var c := arm_center(side, x)
	return (_arm_tube_point(side, x, phi) - c).normalized()


static func _arm_tube_point(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	var c := arm_center(side, x)
	var m := _arm_shape(x, phi) + d
	return c + Vector3(0, cos(phi) * (K.curve(_col(ARM, 2), x) + m), sin(phi) * (K.curve(_col(ARM, 3), x) + m))


const ARM_JOIN := 0.3
const FOOT_Y := 1.795
const FOOT_TOP := 1.902
const FOOT_BOT := 1.72
const FOOT_A := 1.1
const FOOT_LEAVE := 0.8
const FOOT_ARRIVE := 0.8
static var _feet := {}


static func _foot(phi: float) -> Array:
	var key := snappedf(fposmod(phi, TAU), 0.00001) + (10.0 if M._bones > 0.0 else 0.0)   # (the old hint's gone with them on)
	var f = _feet.get(key)
	if f != null:
		return f
	var was := M._smooth
	M._smooth = true
	var c := cos(phi)
	var y := FOOT_Y + c * (FOOT_TOP - FOOT_BOT) * 0.5 + c * c * ((FOOT_TOP + FOOT_BOT) * 0.5 - FOOT_Y)
	var a := FOOT_A * sin(phi)
	var p := torso_point(y, a)
	var n := torso_normal(y, a)
	var d := _arm_tube_point(1.0, ARM_JOIN, phi) - p
	var t := (d - n * n.dot(d)).normalized()
	var e := 0.001
	var py := (torso_point(y + e, a) - torso_point(y - e, a)) / (2.0 * e)
	var pa := (torso_point(y, a + e) - torso_point(y, a - e)) / (2.0 * e)
	var m00 := py.dot(py)
	var m01 := py.dot(pa)
	var m11 := pa.dot(pa)
	var det := m00 * m11 - m01 * m01
	var r0 := py.dot(t)
	var r1 := pa.dot(t)
	var step := Vector2((m11 * r0 - m01 * r1) / det, (m00 * r1 - m01 * r0) / det)
	var e2 := 0.003
	var wp := torso_point(y + step.x * e2, a + step.y * e2)
	var wm := torso_point(y - step.x * e2, a - step.y * e2)
	var bend := (wp - 2.0 * p + wm) / (e2 * e2)
	M._smooth = was
	f = [p, n, t, d.length(), Vector2(y, a), step, bend]
	_feet[key] = f
	return f


static func _flare(s: float, phi: float) -> Vector3:
	var f := _foot(phi)
	var p1 := _arm_tube_point(1.0, ARM_JOIN, phi)
	if s >= 1.0:
		return p1
	var chord: float = f[3]
	var l0 := chord * FOOT_LEAVE
	var t0: Vector3 = (f[2] as Vector3) * l0
	var t1 := (_arm_tube_point(1.0, ARM_JOIN + 0.004, phi) - _arm_tube_point(1.0, ARM_JOIN - 0.004, phi)).normalized() * chord * FOOT_ARRIVE
	var a0: Vector3 = f[6] * (l0 * l0)
	var s2 := s * s
	var s3 := s2 * s
	var s4 := s3 * s
	var s5 := s4 * s
	var h0 := 1.0 - 10.0 * s3 + 15.0 * s4 - 6.0 * s5
	var h1 := s - 6.0 * s3 + 8.0 * s4 - 3.0 * s5
	var h2 := 0.5 * s2 - 1.5 * s3 + 1.5 * s4 - 0.5 * s5
	var h4 := -4.0 * s3 + 7.0 * s4 - 3.0 * s5
	var h5 := 10.0 * s3 - 15.0 * s4 + 6.0 * s5
	return h0 * (f[0] as Vector3) + h1 * t0 + h2 * a0 + h4 * t1 + h5 * p1


static func _flare_normal(s: float, phi: float) -> Vector3:
	var e := 0.002
	var s0 := clampf(s - e, 0.0, 1.0)
	var s1 := clampf(s + e, 0.0, 1.0)
	var ds := _flare(s1, phi) - _flare(s0, phi)
	var dp := _flare(s, phi + e) - _flare(s, phi - e)
	var n := dp.cross(ds).normalized()
	var ref: Vector3 = ((_foot(phi)[1] as Vector3) * (1.0 - s) + Vector3(0.0, cos(phi), sin(phi)) * s)
	return n if n.dot(ref) >= 0.0 else -n


static func arm_xs(x0 := ARM_X0, x1 := 0.985) -> Array:
	var out := [x0]
	var x := x0
	while x < x1 - 0.004:
		var step := 0.034
		step = minf(step, lerpf(0.034, 0.006, g(x - ARM_X0, 0.025)))
		step = minf(step, lerpf(0.034, 0.014, g(x - 0.24, 0.09)))
		step = minf(step, lerpf(0.034, 0.018, g(x - ELBOW_X, 0.05)))
		step = minf(step, lerpf(0.034, 0.022, g(x - WRIST_X, 0.04)))
		x = minf(x + step, x1)
		out.append(x)
	if out[-1] < x1:
		out.append(x1)
	return out


# The arm as a garment from x0 to x1 (the bodice's sleeve and the skin past its cuff in one tube): dfn as
# torso_garment's (p0 the skin point; y unused, a = phi).
static func arm_garment(b, side: float, x0: float, x1: float, sides: int, dfn: Callable) -> void:
	var xs := arm_xs(x0, x1)
	_mark(b, ["r", b.v.size(), xs, sides, side])
	var rows := []
	var u2 := []
	var uvs := []
	for i in xs.size():
		var x: float = xs[i]
		var row := []
		var r2 := []
		var ru := []
		for j in sides:
			var phi := TAU * j / sides
			var p0 := arm_point(side, x, phi)
			var de: Vector2 = dfn.call(p0, x, phi)
			row.append(p0 + arm_normal(side, x, phi) * de.x if de.x != 0.0 else p0)
			r2.append(Vector2(de.y, 0.0))
			ru.append(Vector2(float(j) / sides, x))
		rows.append(row)
		u2.append(r2)
		uvs.append(ru)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var x := clampf(absf(p.x), ARM_X0, 1.0)
		return p - arm_center(signf(p.x), x) if x >= ARM_JOIN else (p - Vector3(0.0, FOOT_Y, 0.0)) * Vector3(1, 1, 1), true, uvs, u2)


# A plain tube round the arm from x0 to x1, `d(x, phi)` out (sleeves, bracers, cuffs).
static func arm_tube(b, side: float, x0: float, x1: float, dfn: Callable, sides := 20, caps := false) -> void:
	var rings := []
	for x: float in arm_xs(x0, x1):
		var ring := []
		for j in sides:
			var phi := TAU * j / sides
			ring.append(arm_point(side, x, phi, float(dfn.call(x, phi))))
		rings.append(ring)
	b.tube(rings, caps)


# ---------------------------------------------------------------- true normals
static func _mark(b, entry: Array) -> void:
	var marks: Array = b.get_meta("f_true", [])
	marks.append(entry)
	b.set_meta("f_true", marks)


static func _neck_normal(y: float, a: float) -> Vector3:
	var da := neck_point(y, a + 0.002) - neck_point(y, a - 0.002)
	var dy := neck_point(y + 0.002, a) - neck_point(y - 0.002, a)
	var n := da.cross(dy).normalized()
	var p := neck_point(y, a)
	if n.dot(Vector3(p.x, 0.0, p.z - neck_zc(y))) < 0.0:
		n = -n
	return n


static func neck_point(y: float, a: float) -> Vector3:
	var r := K.curve(NECK, y)
	return Vector3(cos(a) * r, y, sin(a) * r * 1.05 + neck_zc(y))


# (as M.bare_normal, on this body)
static func _bare_normal(y: float, a: float, n: Vector3) -> Vector3:
	M._smooth = true
	var n0 := torso_normal(y, a)
	var w := smoothstep(1.815, 1.845, y) * smoothstep(1.932, 1.914, y) * smoothstep(0.13, 0.095, absf(torso_point(y, a).x)) * smoothstep(0.0, 0.3, sin(a))
	if w > 0.02:
		var avg := Vector3.ZERO
		for k in range(-3, 4):
			avg += torso_normal(y + k * 0.008, a) * g(k, 2.2)
		n = (n0.lerp(avg.normalized(), w).normalized() + n - n0).normalized()
	M._smooth = false
	return n


static func true_normals(b, m: ArrayMesh) -> ArrayMesh:
	if not b.has_meta("f_true"):
		return m
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for e: Array in b.get_meta("f_true"):
		var base: int = e[1]
		var list: Array = e[2]
		var n_round: int = e[3]
		if e[0] == "t":
			for i in list.size():
				for j in n_round:
					var a := TAU * j / (int(e[5]) if e.size() > 5 else n_round) - PI * 0.5
					var n := torso_normal(list[i], a)
					if M._bones > 0.0 and list[i] > 1.79 and list[i] < 1.95 and sin(a) > 0.0:
						n = _bare_normal(list[i], a, n)
					var to_neck := smoothstep(1.905, 1.94, float(list[i]))
					if to_neck > 0.0:
						var p := torso_point(list[i], a)
						var an := atan2((p.z - neck_zc(list[i])) / 1.05, p.x)
						n = n.lerp(_neck_normal(list[i], an), to_neck).normalized()
					# (a garment's thickness step keeps the mesh's own normal across it)
					var k := base + i * n_round + j
					var steady = e[4]
					if steady is PackedByteArray and steady[i * n_round + j] == 0:
						continue
					nrm[k] = n
		else:
			var side: float = e[4]
			for i in list.size():
				var x: float = list[i]
				if x >= ARM_JOIN - 1e-5:
					break
				var s := clampf((x - ARM_X0) / (ARM_JOIN - ARM_X0), 0.0, 1.0)
				for j in n_round:
					var n := _flare_normal(s, TAU * j / n_round)
					n.x *= side
					nrm[base + i * n_round + j] = n
	arr[Mesh.ARRAY_NORMAL] = nrm
	var fmt := 0
	var shifts := [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT,
			Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]
	for c in 4:
		if arr[Mesh.ARRAY_CUSTOM0 + c] != null:
			fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << int(shifts[c])
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# ---------------------------------------------------------------- the hand (slender)
static func hand(b, side: float, d := 0.0) -> void:
	var z0 := K.curve(ARM_ZS, 1.0) + 0.004
	var rings := []
	for i in 7:
		var t := float(i) / 6.0
		var x := lerpf(0.972, 1.084, t)
		var hw := lerpf(0.0355, 0.0405, smoothstep(0.0, 0.45, t)) - 0.003 * smoothstep(0.85, 1.0, t) + d
		var hh := lerpf(0.0262, 0.0148, smoothstep(0.0, 0.7, t)) + d
		var knuck := 0.002 * g(t - 0.86, 0.1)
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			var up := sin(a)
			ring.append(Vector3(x * side, ARM_Y + up * (hh + (knuck if up > 0.0 else 0.0)) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.tube(rings, false)
	for f in 4:
		var z := z0 + lerpf(0.027, -0.026, f / 3.0)
		var len: float = [0.084, 0.094, 0.089, 0.071][f]
		var x0 := 1.074
		var path := K.spline([Vector3(x0 * side, ARM_Y - 0.001, z), Vector3((x0 + len * 0.45) * side, ARM_Y - 0.005, z),
				Vector3((x0 + len * 0.78) * side, ARM_Y - 0.013, z), Vector3((x0 + len) * side, ARM_Y - 0.024, z)], 7)
		var r := (0.0091 if f < 3 else 0.0081) + d
		b.round_tube(path, Vector3.UP, 7, func(t: float) -> float:
			var knuckle := 1.0 + 0.06 * g(t - 0.42, 0.07) + 0.04 * g(t - 0.76, 0.06)
			return r * (1.0 - 0.27 * t) * knuckle * sqrt(maxf(1.0 - pow(smoothstep(0.82, 1.0, t), 2.0) * 0.85, 0.0)))
	var thumb := K.spline([Vector3(0.988 * side, ARM_Y - 0.006, z0 + 0.03), Vector3(1.03 * side, ARM_Y - 0.012, z0 + 0.054),
			Vector3(1.064 * side, ARM_Y - 0.021, z0 + 0.062)], 6)
	b.round_tube(thumb, Vector3.UP, 7, func(t: float) -> float: return (0.0113 + d) * (1.0 - 0.27 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.8, 1.0, t), 2.0) * 0.85, 0.0)))


# ---------------------------------------------------------------- the legs (lean)
const LEG := [[0.09, 0.034], [0.16, 0.0335], [0.21, 0.0355], [0.28, 0.0435], [0.38, 0.0535], [0.47, 0.0585], [0.56, 0.0545],
		[0.62, 0.0555], [0.67, 0.0595], [0.75, 0.0705], [0.85, 0.0815], [0.95, 0.0905], [1.05, 0.0965], [1.13, 0.0935], [1.2, 0.083]]
const LEG_TOP := 1.2
const LEG_BOT := 0.09
const HIP_X := 0.145303
const KNEE := Vector3(0.145303, 0.613806, 0.019722)
const ANKLE := Vector3(0.145303, 0.150525, -0.063673)


static func leg_r(y: float) -> float:
	return K.curve(LEG, y)


static func leg_center(side: float, y: float) -> Vector3:
	var z: float
	if y > KNEE.y:
		z = lerpf(KNEE.z, 0.0, clampf((y - KNEE.y) / (1.181 - KNEE.y), 0.0, 1.0))
	else:
		z = lerpf(ANKLE.z, KNEE.z, clampf((y - ANKLE.y) / (KNEE.y - ANKLE.y), 0.0, 1.0))
	var x := HIP_X - 0.02 * smoothstep(0.72, 1.08, y)
	return Vector3(x * side, y, z)


static func leg_point(side: float, y: float, a: float, d := 0.0) -> Vector3:
	var r := leg_r(y)
	var c := leg_center(side, y)
	var sx := sin(a)
	var cz := cos(a)
	var calf := g(y - 0.47, 0.1)
	var kf := 1.0 - 0.12 * calf + 0.06 * g(y - 0.6, 0.03) + 0.03 * g(y - 0.86, 0.12)
	var kb := 1.0 + 0.24 * calf - 0.07 * g(y - 0.64, 0.04)
	var ko := 1.0 + 0.03 * g(y - 1.0, 0.12) + 0.04 * g(y - 0.5, 0.07)
	var ki := 1.0 - 0.05 * smoothstep(0.85, 0.5, y) + 0.03 * g(y - 0.44, 0.06)
	var rx := r * (ko if sx > 0.0 else ki) + d
	var rz := r * (kf if cz > 0.0 else kb) + d
	return c + Vector3(sx * rx * side, 0.0, cz * rz)


static func leg_ys(y0 := LEG_TOP, y1 := LEG_BOT) -> Array:
	var out := [y0]
	var y := y0
	while y > y1 + 0.004:
		var step := 0.055
		step = minf(step, lerpf(0.055, 0.024, g(y - KNEE.y, 0.06)))
		step = minf(step, lerpf(0.055, 0.022, g(y - 0.16, 0.05)))
		y = maxf(y - step, y1)
		out.append(y)
	return out


# A tube round the leg from y0 down to y1, dfn(y, a) out.
static func leg_tube(b, side: float, y0: float, y1: float, dfn: Callable, sides := 18, caps := false) -> void:
	var rings := []
	for y: float in leg_ys(y0, y1):
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(leg_point(side, y, a, float(dfn.call(y, a))))
		rings.append(ring)
	b.tube(rings, caps)


# A foot (or a shoe over it, `d` fuller), heel to toe, flat on the floor; `toe` lengthens the toe (boots).
static func foot(b, side: float, d := 0.0, toe := 0.0, sides := 14) -> void:
	var x := HIP_X * side
	var path := K.spline([Vector3(x, 0.052, -0.104 - d * 0.5), Vector3(x, 0.06, -0.04), Vector3(x, 0.048, 0.058), Vector3(x, 0.034, 0.138),
			Vector3(x, 0.027, 0.19 + toe)], 13)
	var n := path.size()
	b.sweep(path, Vector3.UP, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.034 + 0.0075 * sin(PI * clampf(t * 1.25 - 0.1, 0.0, 1.0)) - 0.016 * smoothstep(0.8, 1.0, t) + d
		var h := lerpf(0.052, 0.023, smoothstep(0.2, 1.0, t)) * lerpf(0.7, 1.0, sqrt(smoothstep(0.0, 0.16, t))) + d
		var a := TAU * j / float(sides)
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.003))
		var round_end := (1.0 - 0.3 * smoothstep(0.9, 1.0, t)) * lerpf(0.55, 1.0, sqrt(smoothstep(0.0, 0.16, t)))
		return Vector2(cos(a) * w * round_end, yy), true)


# A sole under the foot (sandals, boots): a flat slab th thick, `d` wider than the foot.
static func sole(b, side: float, d: float, th: float, heel := 0.0) -> void:
	var x := HIP_X * side
	var rows := []
	var n := 16
	for k in 2:
		var ring := []
		for j in n:
			var a := TAU * j / n
			var t := 0.5 + 0.5 * sin(a)            # 0 heel .. 1 toe
			var z := lerpf(-0.108, 0.205, t)
			var w := (0.03 + 0.012 * sin(PI * clampf(t * 1.2 - 0.05, 0.0, 1.0)) - 0.012 * smoothstep(0.85, 1.0, t)) * absf(cos(a)) * 1.25 + d
			w = minf(w, 0.05)
			var y := 0.0005 + (th + heel * smoothstep(0.35, 0.15, t)) * k
			ring.append(Vector3(x + w * signf(cos(a)) * side, y, z))
		rows.append(ring)
	b.tube(rows, true)


# ---------------------------------------------------------------- skirts (lowers)
# A skirt round the hips and both legs: hugging the hips (the torso, `d` out) down to HIP_Y, below it a rounded
# A-line, `flare` wider per unit drop (and a touch deeper).
static func skirt_point(y: float, a: float, d: float, flare: float) -> Vector3:
	if y >= HIP_Y:
		return torso_out(y, a, d)
	var p0 := torso_out(HIP_Y, a, d)
	var zc := torso_zc(HIP_Y)
	var drop := HIP_Y - y
	var fl := flare * drop + 0.05 * flare * drop * drop
	var k := Vector2(p0.x, p0.z - zc)
	var w := torso_half_w(HIP_Y) + d
	var dd := torso_half_d(HIP_Y) + d
	var sx := (w + fl + 0.024 * smoothstep(0.0, 0.14, drop)) / w
	var sz := (dd + fl * 0.85 + 0.026 * smoothstep(0.0, 0.14, drop)) / dd
	return Vector3(k.x * sx, y, zc + k.y * sz + 0.008 * smoothstep(0.0, 0.3, drop))


static func skirt(b, y0: float, y1: float, d: float, flare: float, segs := 44, rows := 26, hem_wave := 0.0) -> void:
	var rr := []
	var uvs := []
	for i in rows + 1:
		var t := float(i) / rows
		var y := lerpf(y0, y1, t)
		var ring := []
		var ru := []
		for s in segs:
			var a := TAU * s / segs - PI * 0.5
			var p := skirt_point(y, a, d, flare)
			if hem_wave > 0.0:
				var fold := sin(a * 9.0) * hem_wave * smoothstep(HIP_Y, y1, y)
				var c := Vector3(p.x, 0.0, p.z - torso_zc(HIP_Y)).normalized()
				p += c * fold
			ring.append(p)
			ru.append(Vector2(float(s) / segs, t))
		rr.append(ring)
		uvs.append(ru)
	b.grid(rr, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - torso_zc(HIP_Y)), true, uvs)


# ---------------------------------------------------------------- bands, straps and rolls
# A closed band round a ring of points (a hem roll, a belt): each point pushed out along `outs` (unit) by r * cos,
# up by h * sin, `sides` round.
static func roll(b, pts: Array, outs: Array, r: float, h: float, sides := 6, closed := true) -> void:
	var rings := []
	var n := pts.size()
	for j in sides:
		var ph := TAU * j / sides
		var ring := []
		for i in n:
			var o: Vector3 = outs[i]
			ring.append((pts[i] as Vector3) + o * (r * cos(ph)) + Vector3.UP * (h * sin(ph)))
		rings.append(ring)
	# (rows are the around-the-roll rings; grid across them, wrapped both ways)
	var rows := []
	for j in sides + 1:
		rows.append(rings[j % sides])
	b.grid(rows, func(p: Vector3) -> Vector3:
		var best := 0
		var bd := 1e9
		for i in n:
			var dd := p.distance_squared_to(pts[i])
			if dd < bd:
				bd = dd
				best = i
		return p - (pts[best] as Vector3), closed)


# Closed rings joined into a tube with UV.x running 0 .. 1 round each ring without a jump (the first point repeated
# at the end), UV.y 0 .. 1 along; `cen(i)` each ring's middle for the outward direction.
static func seam_tube(b, rings: Array) -> void:
	var rows := []
	var uvs := []
	var cens := []
	for i in rings.size():
		var r: Array = rings[i]
		var row := r.duplicate()
		row.append(r[0])
		rows.append(row)
		var ru := []
		for j in row.size():
			ru.append(Vector2(float(j) / r.size(), float(i) / maxf(rings.size() - 1, 1)))
		uvs.append(ru)
		var c := Vector3.ZERO
		for p in r:
			c += p / r.size()
		cens.append(c)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var best := 0
		var bd := 1e9
		for i in cens.size():
			var dd := absf((p - (cens[i] as Vector3)).length_squared())
			if dd < bd:
				bd = dd
				best = i
		return p - (cens[best] as Vector3), false, uvs)


# A flat band along a path lying on a surface: `nfn(p) -> outward normal`, `w` wide, `th` thick (a strap, a belt).
static func strap(b, path: Array, nfn: Callable, w: float, th: float) -> void:
	var n := path.size()
	var rows := [[], [], [], []]
	for i in n:
		var p: Vector3 = path[i]
		var t := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var o: Vector3 = nfn.call(p)
		var s := t.cross(o).normalized()
		rows[0].append(p - s * w * 0.5)
		rows[1].append(p - s * w * 0.5 + o * th)
		rows[2].append(p + s * w * 0.5 + o * th)
		rows[3].append(p + s * w * 0.5)
	var tr := []
	for i in n:
		tr.append([rows[0][i], rows[1][i], rows[2][i], rows[3][i]])
	b.tube(tr, true)


# The outward normal of the body near p (torso by height; arms and legs by their own lines): for straps.
static func body_out(p: Vector3) -> Vector3:
	var y := clampf(p.y, CROTCH_Y + 0.01, TOP_Y - 0.01)
	var v := Vector3(p.x, 0.0, p.z - torso_zc(y))
	return v.normalized() if v.length_squared() > 1e-8 else Vector3.FORWARD


# ---------------------------------------------------------------- skin weights (M's rule)
const SHOULDER_CONE := Vector2(-0.31, 0.87)


static func body_weights(p: Vector3) -> Dictionary:
	var w := {}
	var ax := absf(p.x)
	var sd := "l" if p.x >= 0.0 else "r"
	var hips := smoothstep(1.33, 1.2, p.y)
	var chest := smoothstep(1.5, 1.64, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	var arm := 0.0
	if p.y > 1.55:
		var v := Vector3(ax - JOINT.x, p.y - JOINT.y, p.z - JOINT.z)
		var l := v.length()
		if l > 1e-5:
			arm = smoothstep(SHOULDER_CONE.x, SHOULDER_CONE.y, v.x / l) * smoothstep(1.55, 1.65, p.y)
	var legw := 0.0
	if p.y < 1.19:
		legw = smoothstep(1.19, 0.99, p.y)
		legw *= 1.0 - 0.45 * smoothstep(-0.04, -0.11, p.z) * smoothstep(0.96, 1.08, p.y)
	var trunk := 1.0 - arm - legw
	if hips > 0.0:
		w["hips"] = hips * trunk
	if spine > 0.0:
		w["spine"] = spine * trunk
	if chest > 0.0:
		var c := chest * trunk
		if p.y > 1.84:
			var rr := Vector2(p.x, (p.z + 0.0024) / 1.05).length()
			var near := 1.0 - smoothstep(0.09, 0.14, rr)
			if near > 0.0:
				var nw := K.auto_weights(p, ["chest", "head"])
				var hd: float = float(nw.get("head", 0.0)) * near
				if hd > 0.0:
					w["head"] = c * hd
					c *= 1.0 - hd
		w["chest"] = c
	if arm > 0.0:
		var lo := smoothstep(ELBOW_X - 0.035, ELBOW_X + 0.035, ax)
		var wr := smoothstep(WRIST_X - 0.03, WRIST_X + 0.02, ax)
		var ha := smoothstep(HAND_X - 0.01, HAND_X + 0.02, ax)
		var shares := {"upperarm": 1.0 - lo, "lowerarm": lo * (1.0 - wr), "wrist": wr * (1.0 - ha), "hand": ha}
		for k in shares:
			if shares[k] > 0.0:
				w[k + "." + sd] = arm * shares[k]
	if legw > 0.0:
		var left := smoothstep(-0.035, 0.035, p.x)
		var kn := smoothstep(KNEE.y + 0.045, KNEE.y - 0.035, p.y)
		var an := smoothstep(ANKLE.y + 0.03, ANKLE.y - 0.03, p.y)
		var to := smoothstep(0.03, 0.1, p.z) * smoothstep(0.09, 0.05, p.y)
		var shares := {"upperleg": 1.0 - kn, "lowerleg": kn * (1.0 - an), "foot": an * (1.0 - to), "toes": an * to}
		for k in shares:
			if shares[k] > 0.0:
				if left > 0.0:
					w[k + ".l"] = legw * shares[k] * left
				if left < 1.0:
					w[k + ".r"] = legw * shares[k] * (1.0 - left)
	return _top4(w)


static func _top4(w: Dictionary) -> Dictionary:
	if w.size() <= 4:
		var s := 0.0
		for k in w:
			s += w[k]
		var o := {}
		for k in w:
			if w[k] > 0.0005:
				o[k] = w[k] / s
		return o
	var all := []
	for k in w:
		all.append([k, w[k]])
	all.sort_custom(func(x, y): return x[1] > y[1])
	var sum := 0.0
	for i in 4:
		sum += all[i][1]
	var out := {}
	for i in 4:
		out[all[i][0]] = all[i][1] / sum
	return out


static func rule() -> Callable:
	return body_weights


# A skirt or robe: the trunk at the top, easing onto the nearer thigh lower down (and, below the knee, a little of
# the shin, so a calf-length hem swings with the legs instead of letting them through).
static func skirt_weights(p: Vector3) -> Dictionary:
	var t := maxf(smoothstep(1.2, 0.35, p.y) * 0.62, 0.33 * smoothstep(1.2, 1.08, p.y))
	var s := smoothstep(-0.1, 0.1, p.x)
	var shin := 0.25 * smoothstep(0.62, 0.35, p.y)
	var out := {}
	if t > 0.0:
		out["upperleg.l"] = t * s * (1.0 - shin)
		out["upperleg.r"] = t * (1.0 - s) * (1.0 - shin)
	if shin > 0.0:
		out["lowerleg.l"] = t * s * shin
		out["lowerleg.r"] = t * (1.0 - s) * shin
	var hips := smoothstep(1.33, 1.2, p.y)
	var chest := smoothstep(1.5, 1.64, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	for k in [["hips", hips], ["spine", spine], ["chest", chest]]:
		if k[1] > 0.0:
			out[k[0]] = float(k[1]) * (1.0 - t)
	return _top4(out)


static func skirt_rule() -> Callable:
	return skirt_weights


# A shorter skirt (to the knee): it follows the thighs much more (`k` of each thigh by the hem, the two sides parting
# over a narrow middle), so a striding or crouching knee carries the cloth with it instead of coming through.
static func robe_rule(k := 0.85, top := 1.17, bot := 0.8) -> Callable:
	return func(p: Vector3) -> Dictionary:
		var t := k * smoothstep(top, bot, p.y)
		var s := smoothstep(-0.045, 0.045, p.x)
		var shin := 0.3 * smoothstep(0.64, 0.5, p.y)
		var out := {}
		if t > 0.0:
			out["upperleg.l"] = t * s * (1.0 - shin)
			out["upperleg.r"] = t * (1.0 - s) * (1.0 - shin)
		if shin > 0.0:
			out["lowerleg.l"] = t * s * shin
			out["lowerleg.r"] = t * (1.0 - s) * shin
		var hips := smoothstep(1.33, 1.2, p.y)
		var chest := smoothstep(1.5, 1.64, p.y)
		var spine := maxf(1.0 - hips - chest, 0.0)
		for kk in [["hips", hips], ["spine", spine], ["chest", chest]]:
			if kk[1] > 0.0:
				out[kk[0]] = float(kk[1]) * (1.0 - t)
		return _top4(out)


# A robe's skirt over moving legs (Ted, Jan 1: thighs out through the robe at every step and jump): the cloth goes with the
# leg behind it exactly as that leg's own skin does (the nearest spot on it), from the hip down to just above the knee; lower
# it hangs on with the thigh. In the middle (`x_split` each side) between the two. Over the hips the trunk's own rule.
static func robe_weights(p: Vector3, x_split := 0.045, knee := 0.74) -> Dictionary:
	var out := {}
	var up := smoothstep(1.14, 1.24, p.y)
	if up > 0.0:
		var w := body_weights(Vector3(p.x * 0.6, maxf(p.y, 1.21), p.z * 0.8))
		for k in w:
			out[k] = float(w[k]) * up
	var s := smoothstep(-x_split, x_split, p.x)
	for side: float in [-1.0, 1.0]:
		var part := (s if side > 0.0 else 1.0 - s) * (1.0 - up)
		if part <= 0.0:
			continue
		var y := clampf(p.y, knee, 1.14)
		var c := leg_center(side, y)
		var d := Vector2(p.x - c.x, p.z - c.z).limit_length(leg_r(y) * 0.95)
		var q := Vector3(c.x + d.x, y, c.z + d.y)
		if q.x * side < 0.02:
			q.x = 0.02 * side
		var w := body_weights(q)
		for k in w:
			out[k] = float(out.get(k, 0.0)) + float(w[k]) * part
	return _top4(out)

static func plate_rule(bone: String, stiff := 0.6) -> Callable:
	return func(p: Vector3) -> Dictionary:
		var w := body_weights(p)
		var has := float(w.get(bone, 0.0))
		if has <= 0.0:
			return w
		var target := lerpf(has, 1.0, stiff * smoothstep(0.25, 0.75, has))
		var rest := 1.0 - has
		var out := {}
		for k in w:
			if k == bone:
				out[k] = target
			elif rest > 1e-6:
				out[k] = float(w[k]) * (1.0 - target) / rest
		return _top4(out)


# ================================================================ the bare figure (an upper's skin parts, a lower's)
# The upper's skin: the torso from the hem up into the neck's sheath and both arms with hands, in one mesh, painted as
# the bodice field says (cloth `d` out below a neckline and inside a cuff, skin past). `col` the cloth's colour.
static func upper_skin(b, col: Color, nl: Array, d: float, cuff: float, y0 := UPPER_HEM, cloth_a := 1.0) -> void:
	var f := bodice_field(nl, d, cuff)
	b.use(rule())
	b.group()
	b.paint(Color(col.r, col.g, col.b, cloth_a), P_BODICE)
	torso_garment(b, y0, TOP_Y, 40, f)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(col.r, col.g, col.b, cloth_a), P_BODICE)
		arm_garment(b, side, ARM_X0, 0.985, 18, f)
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		hand(b, side)


# The hem's roll round the bottom of the bodice (UPPER_HEM), `r` round, in `col` (part p).
static func hem_roll(b, y: float, d: float, r: float, col: Color, p := P_CLOTH, segs := 40) -> void:
	var pts := []
	var outs := []
	for s in segs:
		var a := TAU * s / segs - PI * 0.5
		pts.append(torso_out(y, a, d))
		outs.append(torso_normal(y, a))
	b.group()
	b.paint(col, p)
	roll(b, pts, outs, r, r * 1.3, 6)


# ================================================================ the shader
const P_SKIN := 0.0
const P_CLOTH := 1.0       # woven cloth, COLOR.rgb; COLOR.a < 0.75 a coarser linen slub
const P_METAL := 2.0       # polished metal, COLOR.rgb its tint (silver, gold, brass)
const P_LEATHER := 3.0
const P_ROPE := 4.0        # twisted rope (UV.y along, UV.x round)
const P_TRIM := 5.0        # a gold-embroidered band (UV.x along)
const P_WRAP := 6.0        # strips of cloth wound round a limb (by rest position)
const P_BODICE := 7.0      # cloth or skin by UV2.x (the edge's signed distance)
const P_EMBLEM := 8.0      # cloth with a sun on it (UV2 the sun's coordinates, radius 1)
const P_STRIPE := 9.0      # cloth in two colours: COLOR.rgb and `stripe_col`, stripes along UV.x
const P_SANDAL := 10.0     # a foot with sandal straps painted on

# Skin, as angel_head.gd paints it (the two must match at the neck): a soft even tone, warmth in the knuckles,
# elbows and knees.
const SKIN_GLSL := """
float sk_h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float sk_n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(sk_h3(i), sk_h3(i + vec3(1, 0, 0)), f.x), mix(sk_h3(i + vec3(0, 1, 0)), sk_h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(sk_h3(i + vec3(0, 0, 1)), sk_h3(i + vec3(1, 0, 1)), f.x), mix(sk_h3(i + vec3(0, 1, 1)), sk_h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 skin_base(vec3 p, vec3 sc) { return sc * (0.975 + 0.04 * sk_n3(p * 120.0)); }
"""

const SHADER := """
shader_type spatial;
render_mode diffuse_burley$CULL;
uniform vec3 skin_col;
uniform vec3 trim_col;
uniform vec3 stripe_col;
uniform vec3 emblem_col;
uniform float bones = 0.0;      // (a neckline that bares his collarbones)
varying vec3 rp;
varying float part;
varying vec4 vc;
varying vec2 ed;

$SKIN

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vc = COLOR;
	ed = UV2;
}

float pw(float x, float y) { return pow(abs(x), y); }
float aa_step(float e, float x) { float fw = max(fwidth(x), 1e-5); return smoothstep(e - fw, e + fw, x); }

vec3 weave(vec3 c, vec2 uv, vec3 p, float linen) {
	// a fine plain weave in the rest position's two strongest axes, fading where it would shimmer
	vec2 q = vec2(p.x + p.z * 0.7, p.y) * 900.0;
	float fw = length(fwidth(q));
	float w = 0.5 + 0.25 * (sin(q.x) + sin(q.y));
	w = mix(w, 0.5, smoothstep(0.6, 1.6, fw));
	c *= 0.95 + 0.08 * w;
	if (linen > 0.0) {
		float slub = sk_n3(vec3(p.x * 40.0, p.y * 700.0, p.z * 40.0));
		c *= 1.0 - linen * 0.07 * smoothstep(0.55, 0.9, slub);
	}
	// soft folds in the cloth: low, broad shading so it isn't flat paint
	c *= 0.96 + 0.06 * sk_n3(p * vec3(18.0, 7.0, 18.0));
	return c;
}

void fragment() {
	vec3 c = vc.rgb;
	float rough = 0.85;
	float spec = 0.3;
	float metal = 0.0;
	vec3 back = vec3(0.0);
	float rim = 0.0;
	int k = int(part + 0.5);
	bool skin = false;
	if (k == 7) {
		// the bodice: skin past the edge, a turned hem along it
		float e = ed.x;
		float cloth = 1.0 - aa_step(0.0, e);
		if (cloth < 0.5) { skin = true; }
		else {
			c = weave(vc.rgb, UV, rp, vc.a < 0.75 ? 1.0 : 0.0);
			float hem = smoothstep(-0.0062, -0.0042, e);
			c = mix(c, mix(c, trim_col, 0.85) * 0.95, hem);
			c *= 1.0 - 0.18 * smoothstep(-0.0075, -0.0062, e) * (1.0 - hem);
		}
	}
	if (k == 0 || k == 10 || skin) {
		c = skin_base(rp, skin_col) * mix(1.0, bone_ao_m(rp), bones);
		// warmth at the knuckles, elbows and knees (where the skin is thin)
		float ax = abs(rp.x);
		c = mix(c, c * vec3(1.05, 0.9, 0.88), 0.25 * exp(-pw((ax - 0.63) / 0.03, 2.0)) * step(1.7, rp.y));
		c = mix(c, c * vec3(1.05, 0.9, 0.88), 0.2 * exp(-pw((ax - 1.08) / 0.015, 2.0)));
		c = mix(c, c * vec3(1.04, 0.9, 0.88), 0.2 * exp(-pw((rp.y - 0.62) / 0.04, 2.0)) * step(rp.y, 1.0));
		rough = 0.55; spec = 0.4;
		back = skin_col * vec3(0.6, 0.3, 0.22) * 0.25;
		rim = 0.18;
		if (k == 10) {
			// sandal straps: a band over the toes, one over the instep, one round the ankle
			float z = rp.z;
			float s1 = 1.0 - smoothstep(0.009, 0.011, abs(z - 0.115));
			float s2 = (1.0 - smoothstep(0.009, 0.011, abs(z - 0.035 - (rp.y - 0.05) * 0.4))) * step(0.03, rp.y);
			float s3 = (1.0 - smoothstep(0.008, 0.01, abs(rp.y - 0.12 - 0.12 * (z + 0.06)))) * step(z, 0.04);
			float st = max(s1, max(s2, s3)) * step(0.012, rp.y);
			c = mix(c, vc.rgb * (0.9 + 0.1 * sk_n3(rp * 600.0)), st);
			if (st > 0.5) { rough = 0.7; spec = 0.25; back = vec3(0.0); }
		}
	} else if (k == 1) {
		c = weave(c, UV, rp, vc.a < 0.75 ? 1.0 : 0.0);
	} else if (k == 2) {
		// metal: tinted, polished, a little brushed
		float br = sk_n3(vec3(rp.x * 30.0, rp.y * 500.0, rp.z * 30.0));
		c = c * (0.92 + 0.12 * br);
		metal = 0.85; rough = 0.3 + 0.1 * br; spec = 0.6;
	} else if (k == 3) {
		float gr = sk_n3(rp * 420.0) * 0.6 + sk_n3(rp * 90.0) * 0.4;
		c *= 0.86 + 0.22 * gr;
		rough = 0.62; spec = 0.35;
	} else if (k == 4) {
		// rope: twisted strands round it
		float t = fract(UV.y * 260.0 + UV.x * 3.0);
		float ridge = 1.0 - abs(t - 0.5) * 2.0;
		float fw = fwidth(UV.y * 260.0);
		ridge = mix(ridge, 0.6, smoothstep(0.3, 0.9, fw));
		c *= 0.72 + 0.36 * smoothstep(0.0, 0.8, ridge);
		rough = 0.9;
	} else if (k == 5) {
		// gold embroidery: a running chain of little suns / diamonds along the band
		float u = UV.x * 70.0;
		float cell = fract(u) - 0.5;
		float v = UV.y - 0.5;
		float dia = abs(cell) + abs(v) * 1.2;
		float fw = max(fwidth(u), 1e-4);
		float stitch = 1.0 - smoothstep(0.3 - fw, 0.32 + fw, dia);
		vec3 gold = trim_col;
		c = mix(c * 0.9, gold, 0.35 + 0.65 * stitch);
		metal = 0.35 * stitch; rough = mix(0.8, 0.4, stitch); spec = mix(0.3, 0.6, stitch);
	} else if (k == 6) {
		// wraps: strips wound round the limb, each overlapping the one under it
		float a = atan(rp.z + 0.02, abs(rp.x) - 0.14);
		float s = rp.y * 38.0 + a / 6.2832 * 1.0;
		float f = fract(s);
		float fw = fwidth(s);
		float edge = smoothstep(0.0, 0.08 + fw, f) * (1.0 - 0.35 * smoothstep(0.7, 1.0, f));
		edge = mix(edge, 0.85, smoothstep(0.2, 0.6, fw));
		c = weave(c, UV, rp, 1.0) * (0.72 + 0.32 * edge);
	} else if (k == 8) {
		if (UV.x > 0.0) { discard; }
		c = weave(c, UV, rp, 0.0);
		// the sun: a disc and sixteen rays, alternately straight and wavy-tipped
		vec2 q = ed;
		float r = length(q);
		float ang = atan(q.y, q.x);
		float ray = abs(fract(ang / 6.2832 * 16.0) - 0.5) * 2.0;     // 0 on a ray's line
		float big = step(0.5, fract(ang / 6.2832 * 8.0 + 0.0625));
		float len = mix(0.78, 1.0, big);
		float fw = max(fwidth(r), 1e-4);
		float rays = (1.0 - smoothstep(0.32 - fw * 8.0, 0.36 + fw * 8.0, ray * (r * 1.4 + 0.2))) * (1.0 - smoothstep(len - fw, len + fw, r)) * smoothstep(0.44, 0.48, r);
		float disc = 1.0 - smoothstep(0.38 - fw, 0.38 + fw, r);
		float ring = (1.0 - smoothstep(0.012, 0.012 + fw * 2.0, abs(r - 0.42)));
		float sun = max(max(disc, rays), ring);
		vec3 sc = mix(emblem_col, emblem_col * vec3(1.1, 0.92, 0.7), smoothstep(0.0, 0.38, r));
		c = mix(c, sc, sun);
		metal = 0.3 * sun; rough = mix(rough, 0.45, sun); spec = mix(spec, 0.55, sun);
		// the tabard's gilt edging (UV.x: the distance to its edge, < 0 on it)
		float te = UV.x;
		float tfw = max(fwidth(te), 1e-5);
		float edging = smoothstep(-0.0095 - tfw, -0.0085 + tfw, te) * (1.0 - smoothstep(-0.0025 - tfw, -0.0015 + tfw, te));
		c = mix(c, trim_col * (0.9 + 0.1 * sk_n3(rp * 500.0)), edging);
		metal = max(metal, 0.35 * edging); rough = mix(rough, 0.45, edging);
	} else if (k == 9) {
		float u = UV.x * 16.0;
		float fw = max(fwidth(u), 1e-4);
		float st = smoothstep(0.5 - fw, 0.5 + fw, abs(fract(u) - 0.5) * 2.0);
		c = mix(weave(c, UV, rp, 0.0), weave(stripe_col, UV, rp, 0.0), st);
		// a thin gold piping between
		float pip = 1.0 - smoothstep(0.03, 0.03 + fw * 2.0, abs(abs(fract(u) - 0.5) * 2.0 - 0.5));
		c = mix(c, trim_col, pip * 0.8);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""


# The one material for a set's pieces: skin as passed (or the set's own), its trim, stripe and emblem colours.
static func material(key: String, skin_hex: String, cols := {}, two_sided := false) -> ShaderMaterial:
	var params := {"skin_col": Color(skin_hex), "trim_col": Color(cols.get("trim", "#d9b45a")),
			"stripe_col": Color(cols.get("stripe", "#ffffff")), "emblem_col": Color(cols.get("emblem", "#f0c040"))}
	var code := SHADER.replace("$CULL", ", cull_disabled" if two_sided else "").replace("$SKIN", SKIN_GLSL + M.bone_code())
	if cols.get("bones", false):
		params["bones"] = 1.0
	return K.material("angel_starter_" + key + ("2" if two_sided else ""), code, params)


# ================================================================ wings (each set its own look, one builder)
# Built as choir_cherub.gd's / lightkeeper.gd's: three span sections for the articulated wing system ("Arm" from the
# shoulder, its child "Forearm" pivoting at the elbow, its child "Hand" at the wrist), the leading edge one smooth
# curve, rows of coverts behind it, the flight feathers hanging from just behind the bones; every feather a cupped
# vane whose outline is geometry. A starter's wing: medium, a little rounded, simple. `look`:
#   white, cream, shade, edge (colours as seen), tip (the primaries' tips) and tip_k (how far up the tip colour runs, 0
#   none), bars (dark bars across the flight feathers, 0 none), scale.
const G_ELBOW := Vector2(0.17, 0.29)
const G_WRIST := Vector2(0.36, 0.47)
const G_HAND := Vector2(0.53, 0.42)
const T_WRIST := 2.0 / 3.0


static func wings(look: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var sc: float = look.get("scale", 1.0)
	var mat := K.material("angel_starter_wing", WING_SHADER, {"white_col": Color(look.get("white", "#fbfaf6")),
			"cream_col": Color(look.get("cream", "#efe6d6")), "shade_col": Color(look.get("shade", "#cfd3e0")),
			"edge_col": Color(look.get("edge", "#f0d58a")), "tip_col": Color(look.get("tip", "#ffffff")),
			"tip_k": float(look.get("tip_k", 0.0)), "bars": float(look.get("bars", 0.0))})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes := _wing_meshes(side, sc)
		var joints := [Vector3.ZERO, _wj(G_ELBOW, side, sc), _wj(G_WRIST, side, sc)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Feathers"
			mi.mesh = meshes[k]
			mi.material_override = mat
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


static func _wj(q: Vector2, side: float, sc: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0)) * sc


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.15 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, G_ELBOW, G_WRIST, G_HAND]
	var f := clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(f), 2)
	var s := f - i
	var p0: Vector2 = pts[i - 1] if i > 0 else (pts[0] as Vector2) * 2.0 - pts[1]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[i + 1]
	var p3: Vector2 = pts[i + 2] if i + 2 < 4 else (pts[3] as Vector2) * 2.0 - pts[2]
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.64, -1.42, t / T_WRIST)
	return lerpf(-1.42, -0.5, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.9))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.7 * lerpf(1.0, 0.55, smoothstep(0.5, 1.0, t))


static var _edge_pts := PackedVector2Array()


static func _fields(q: Vector2) -> Vector2:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return Vector2(1.0 - smoothstep(0.015, 0.14, d), smoothstep(0.06, 0.36, d))


static func _vane(b, side: float, sc: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float,
		shape: int, kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.6, 0.0) / 0.4, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.68, 0.0) / 0.32, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.45, 0.0) / 0.55, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * sc, Vector2(v, u), Vector2(seed, len * sc)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.16, 0.34, 0.52, 0.68, 0.8, 0.9, 0.97, 1.0]
const US_SECONDARY := [0.0, 0.25, 0.5, 0.7, 0.85, 0.95, 1.0]
const US_COVERT := [0.0, 0.5, 0.85, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float, sc: float) -> Array:
	var key := "wing_%d_%.3f" % [int(side), sc]
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# primaries: nine, fanned from the hand
	for i in 9:
		var s := float(i) / 8.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.02
		var a := lerpf(-1.48, -0.5, pow(s, 0.95))
		var len := lerpf(0.46, 0.55, s) - 0.08 * pow(s, 4.0)
		var z := (0.001 + 0.007 * s) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[2], side, sc, root, Vector2(cos(a), sin(a)), len, 0.048, 0.6, z, 0, 0.0, _wh(i + 0.5), s, US_PRIMARY,
				VS_FLIGHT, 0.009, 0.035 * len * _thick(t), 0.03)
	# secondaries and tertials along the forearm and arm
	for i in 13:
		var f := float(i) / 12.0
		var t := lerpf(T_WRIST - 0.015, 0.03, f)
		var root := _edge(t) + _edge_dn(t) * 0.04
		var a := _dir_a(t)
		var len := lerpf(0.45, 0.36, smoothstep(0.0, 0.7, f)) + 0.02 * smoothstep(0.8, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + (-0.006 + 0.008 * t)) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[_sec(t)], side, sc, root, Vector2(cos(a), sin(a)), len, 0.056, 0.8, z, 1, 1.0, _wh(i + 20.5), f,
				US_SECONDARY, VS_FLIGHT, 0.007, 0.03 * len * out, 0.015)
	# coverts above (face 1) and beneath (-1): [row, offset behind the edge, length, half width, count, t from, t to, depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.09, 0.21, 0.044, 12, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.04, 0.18, 0.034, 6, T_WRIST + 0.005, 0.97, 0.016],
			["lesser", 0.035, 0.1, 0.036, 11, 0.0, T_WRIST - 0.02, 0.025],
			["marginal", 0.012, 0.065, 0.028, 14, 0.0, 0.975, 0.034],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "lesser":
				continue
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.82, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + (-0.006 + 0.008 * t) * face) * _thick(t) - 0.0026 * float(i % 2) * face
				_vane(bags[_sec(t)], side, sc, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						_wh(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.009 * face, 0.002 * face)
	_edge_tube(bags, side, sc)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


static func _wh(x: float) -> float:
	var h := int(x * 1000.0) * 374761393 + 668265263
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


static func _edge_tube(bags: Array, side: float, sc: float) -> void:
	var sides := 8
	var n := 7
	for k in 3:
		var b = bags[k]
		b.group()
		var ids := []
		var cens := []
		for i in n:
			var t := (float(k) + float(i) / (n - 1)) / 3.0
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))
			var aw := 0.022 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.05 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 1.0, 0.0, 1.0), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph))) * sc, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0)) * sc)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 cream_col; uniform vec3 shade_col; uniform vec3 edge_col; uniform vec3 tip_col;
uniform float tip_k; uniform float bars;
varying float kind;
varying vec2 sl;
varying vec4 vc;
varying flat int seedv;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
	seedv = int(floor(UV2.x * 4096.0 + 0.5));
}

uvec3 pcg3(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 hi3(int a, int b, int c) { return vec3(pcg3(uvec3(ivec3(a, b, c)))) / 4294967295.0; }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float len = sl.y;
	float pale = vc.g;
	float deep = vc.b;
	vec3 h = hi3(seedv, int(kind + 0.5), 3);
	vec3 col;
	if (kind > 2.5) {
		col = mix(white_col, edge_col, 0.3);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
	} else {
		col = mix(white_col, cream_col, (1.0 - smoothstep(0.0, 0.55, u)) * 0.6);
		col = mix(col, cream_col, deep * 0.25);
		col = mix(col, mix(white_col, edge_col, 0.35), pale * 0.3);
		// the flight feathers' tips (and, with bars, soft dark bars across them)
		if (kind < 1.5) {
			float tip = smoothstep(1.0 - tip_k, 1.0 - tip_k * 0.4, u) * step(0.001, tip_k);
			col = mix(col, tip_col, tip);
			if (bars > 0.0) {
				float bu = u * len * 26.0 + h.x;
				float fwb = fwidth(bu);
				float bar = smoothstep(0.62, 0.72, abs(fract(bu) - 0.5) * 2.0) * smoothstep(0.25, 0.4, u);
				bar = mix(bar, 0.3, smoothstep(0.3, 0.8, fwb));
				col = mix(col, tip_col * 0.85, bar * bars);
			}
		}
		if (!FRONT_FACING) { col = mix(col, shade_col, 0.18); }
		float av = abs(v);
		float ph = (u * len - av * 0.025) * 600.0;
		float barbs = 0.5 + 0.5 * sin(ph + h.x * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.965 + 0.05 * barbs;
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u));
		col = mix(col, cream_col * 0.92, rl * 0.5);
		col *= 1.0 - 0.1 * smoothstep(0.65, 1.0, av) * (kind > 1.5 ? 1.2 : 1.0);
		col *= 1.0 - 0.1 * (1.0 - smoothstep(0.0, 0.4, u)) * (kind > 1.5 ? 0.8 : 1.0);
		col *= 0.975 + 0.04 * h.y;
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	BACKLIGHT = vec3(0.16, 0.15, 0.14);
}
"""
