# The Disco Angel's head (disco_angel.gd). An ORIGINAL face, no one's likeness: a cool, dignified man on the men's
# shared face (man_face.gd, MF), built the way pearly_bouncer_head.gd is (its skin grid, neck and face paint are where
# this started), with:
#   - deep warm brown skin, lit cheekbones, brow and nose; a squared jaw, a soft U chin; a confident half-smile (closed
#     lips, his left corner drawn up);
#   - a neat goatee: a slim moustache joined round the mouth to a short chin beard, a bare notch either side of the soul
#     patch. It is the face's own skin pushed out where it grows (goatee_sd, the same mask in SHADER), no shell;
#   - white-framed shades (shades_mesh): two dark lenses in chunky white acetate rims, a keyhole bridge, broad arms
#     running back into his hair, a gold stud at each hinge;
#   - THE AFRO (hair_mesh): big, round, soft. A solid heart (an ellipsoid round AFRO_C with lumps of its own, grown out
#     of the hairline along a rounded underside) under SHELLS thin shells that are cut to curls by SHADER's noise, higher
#     curls reaching further out: the outline is broken and soft, the curls fine. The hairline is painted on the scalp
#     under it (HAIRLINE), its edge broken, so the roots read as growing. How high each lump stands goes in COLOR.r.
#     It stops above his collar and in front of the wings' roots, and covers his ears (so he has none).
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#
#   add(sk, role, palette)   the head on the skeleton (palette overrides PALETTE keys)
#   hull()                   the hair's and head's points above y 1.97 in head-bone space (crowns fit to it)
#   surface(dir)             the skin's surface point the way `dir` points from HEAD_C (model space)
#   neck_skin(y)             his neck's radius at y
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")
const TRIM = preload("res://scripts/tall/trim_hidden.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns and halos fit the same)
const DC := HEAD_C

# The skin is written the way every other men's head and body takes it (so Wardrobe skins and mixed bodies match): it
# is drawn darker than its hex. Everything else is as seen.
const PALETTE := {
	"skin": "#a88067",
	"hair": "#252021", "hair_dark": "#0a0809", "hair_light": "#6a5b54",
	"brows": "#120c0a", "lids": "#40211a",
	"lips": "#6b352c", "lips_low": "#844a3d", "blush": "#8a4028", "mouth": "#240c0a",
	"frame": "#eceef2", "frame_shade": "#a9aebb", "lens": "#0e0d12", "lens_low": "#4a3028", "stud": "#e8ad35",
}

const P_SKIN := 0.0
const P_HAIR := 1.0
const P_LENS := 2.0
const P_FRAME := 3.0
const P_STUD := 4.0

# Where the face's features are (from HEAD_C).
const EYE := MF.EYE
const EYE_W := 0.0238
const NOSE_Y := MF.NOSE_Y
const MOUTH_Y := -0.0715      # the closed mouth's line at its middle
const MOUTH_W := 0.0325
const GRIN_L := 0.0078        # his left corner drawn up by this
const GRIN_R := 0.0032        # his right, barely
const CHIN_Y := MF.CHIN_Y

# The hairline: its height (from HEAD_C) by the angle round the head (0 the front, PI the back): a soft round line over
# the forehead, in at the temples, a short sideburn before the ear, behind the ear and low across the nape.
const HAIRLINE := [[0.0, 0.088], [0.3, 0.084], [0.55, 0.071], [0.75, 0.052], [0.93, 0.036], [1.07, 0.012], [1.2, -0.018],
		[1.34, -0.044], [1.6, -0.052], [2.0, -0.064], [2.5, -0.082], [3.1416, -0.088]]

# The afro.
const AFRO_C := Vector3(0.0, 2.208, -0.032)
const AFRO_R := Vector3(0.258, 0.258, 0.232)
const AFRO_LOW := [[0.0, 0.12], [0.4, 0.06], [0.75, -0.14], [1.05, -0.42], [1.5, -0.6], [2.2, -0.6], [3.1416, -0.56]]   # its underside turns in below this elevation
const SHELLS := 6
const FUZZ := 0.026            # how far the outermost shell stands off the heart

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	K.put(sk, "DiscoAngel_Skin", _skin_mesh(), one)
	K.put(sk, "DiscoAngel_Hair", hair_mesh(), one)
	K.put(sk, "DiscoAngel_Fuzz", fuzz_mesh(), hair_material(palette)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	K.put(sk, "DiscoAngel_Shades", shades_mesh(), one)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	hair_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for k in ["skin_pts", "hair_pts"]:
		for p: Vector3 in (_cache[k] as PackedVector3Array):
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


static func surface(dir: Vector3) -> Vector3:
	return DC + _head_r(dir.normalized())


# ---------------- small tools ----------------

static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func _smax(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


# n + 1 values from lo to hi, spaced 1 / dens(value) apart.
static func _spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 800
	var cum := [0.0]
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(lerpf(lo, hi, (k + 0.5) / steps))))
	var total: float = cum[steps]
	var out := []
	var kk := 0
	for i in n + 1:
		var want := total * i / n
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var f := clampf((want - float(cum[kk])) / maxf(float(cum[kk + 1]) - float(cum[kk]), 1e-9), 0.0, 1.0)
		out.append(lerpf(lo, hi, (kk + f) / steps))
	return out



# ---------------- the mouth (the same curves are in SHADER) ----------------
# m = x / MOUTH_W. Closed: the lips meet along mline, his left corner (m = 1) drawn up GRIN_L, his right GRIN_R.

static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func mline(x: float) -> float:
	var m := _m(x)
	var lift := GRIN_L * pow(smoothstep(0.15, 1.0, m), 1.6) if m > 0.0 else GRIN_R * pow(smoothstep(0.15, 1.0, -m), 1.6)
	return MOUTH_Y + 0.0009 * m * m + lift - 0.0004 * exp(-pow(x / 0.006, 2.0))


# The upper lip's top (its border with the skin, a soft cupid's bow) and the lower lip's bottom (the fuller lip).
static func lip_top(x: float) -> float:
	var m := _m(x)
	var ax := absf(x)
	var bow := 0.006 + 0.0008 * exp(-pow((ax - 0.0056) / 0.0032, 2.0)) - 0.0007 * exp(-pow(x / 0.0022, 2.0))
	return mline(x) + bow * pow(maxf(1.0 - m * m, 0.0), 0.55)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mline(x) - 0.0082 * pow(maxf(1.0 - m * m, 0.0), 0.62)


# ---------------- the goatee (the same mask is in SHADER) ----------------
# Signed distance (roughly) inside it: > 0 where it grows.
static func goatee_sd(q: Vector3) -> float:
	var ax := absf(q.x)
	var y := q.y
	# one soft-cornered patch from over the lip, round the mouth, to the chin's underside
	var ex := ax / (MOUTH_W + 0.0074 - 0.013 * smoothstep(-0.075, -0.122, y))
	var ey := (y - MOUTH_Y + 0.0035) / 0.0535
	var sd := (1.0 - pow(pow(ex, 2.6) + pow(absf(ey), 2.6), 1.0 / 2.6)) * 0.034
	# the moustache: slim, a gap under the nose, its top line falling to the corners
	var mr := minf(ax / MOUTH_W, 1.4)
	sd = minf(sd, minf(NOSE_Y - 0.0135, lip_top(q.x) + 0.0094 * (1.0 - 0.3 * mr * mr)) - y)
	sd = minf(sd, ax * 0.5 + 0.0016 + maxf(0.0, lip_top(q.x) - y) * 4.0)      # (thinner under the nose)
	# a clean margin round the lips
	var dl := maxf(maxf(y - lip_top(q.x), lip_bot(q.x) - y), ax - MOUTH_W)
	sd = minf(sd, dl - 0.0014)
	# bare notches either side of the soul patch
	var nq := Vector2((ax - 0.0185) / 0.0086, (y - lip_bot(q.x) + 0.0008) / 0.0042)
	sd = minf(sd, (nq.length() - 1.0) * 0.0045)
	return sd


static func goatee_th(q: Vector3) -> float:
	var sd := goatee_sd(q)
	if sd <= 0.0 or q.z < 0.0:
		return 0.0
	var th := 0.0014 + 0.0022 * g2(q.x, q.y - CHIN_Y - 0.006, 0.026, 0.022)
	return th * smoothstep(0.0, 0.0035, sd)


# ---------------- the face: man_face.gd's (MF; Dec 13, the men's heads reworked onto one shared skull) ----------------
const FACE := {"eye": EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": MOUTH_W, "jaw": 0.03, "nose": 1.04}


# The head's surface (the skin) the way `d` points (from HEAD_C): MF's skull and face (a squared jaw, a soft U chin),
# with his own mouth on it.
static func _head_r(d: Vector3) -> Vector3:
	var p := MF.surface(d, FACE)
	# (the skin's lowest rows stop inside the figure's neck instead of running on down it)
	var nz := p.z + DC.z - M.neck_zc(p.y + DC.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	if d.z > 0.0:
		p.z += (_mouth_z(p) + _nose_z(p)) * smoothstep(0.25, 0.75, d.z)
	return p + p.normalized() * goatee_th(p)


# His nose: the tip's point taken back and rounded out to the sides, the bridge filled so the line down it is straight.
static func _nose_z(p: Vector3) -> float:
	var dy := p.y - NOSE_Y
	return -0.0052 * g2(p.x, dy - 0.0015, 0.0085, 0.0068) + 0.0024 * g2(p.x, dy - 0.0165, 0.0075, 0.009) \
			+ 0.0018 * g2(absf(p.x) - 0.0105, dy + 0.0005, 0.0055, 0.0065)


# His mouth on MF's face, as a push forward (his own lips, seam, corners and smile; MF gives the nose, eyes and cheeks).
static func _mouth_z(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := 0.0
	# the philtrum
	var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.008, MOUTH_Y + 0.013, y)
	z += 0.0008 * exp(-pow((ax - 0.0042) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
	# the mouth: closed lips, the lower fuller; a seam where they meet
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	var ml := mline(x)
	var yu := lip_top(x)
	var hu := maxf((yu - ml) * 0.5, 0.0006)
	z += 0.0023 * exp(-pow((y - ml - hu) / (hu + 0.0016), 2.0)) * exp(-pow(m / 1.02, 8.0))       # upper lip
	var yl := lip_bot(x)
	var hl := maxf((ml - yl) * 0.5, 0.0006)
	z += 0.0033 * exp(-pow((y - ml + hl) / (hl + 0.0018), 2.0)) * exp(-pow(m / 0.98, 8.0))       # lower lip
	z -= 0.0009 * exp(-pow((y - ml) / 0.0009, 2.0)) * exp(-pow(m / 1.05, 8.0))                     # the seam
	var cy := mline(signf(x) * MOUTH_W)
	z -= 0.0014 * g2(ax - MOUTH_W - 0.0008, y - cy, 0.0042, 0.0042)                                # the corners
	z -= 0.0014 * g2(x, y - lip_bot(0.0) + 0.0055, 0.015, 0.0034)                                  # under the lip
	# the grin: his left cheek lifted a little by it, a small crease beside that corner; the right only just
	z += 0.0024 * g2(x - 0.047, y + 0.047, 0.017, 0.015) + 0.0009 * g2(x + 0.047, y + 0.047, 0.017, 0.015)
	var lc := Vector2(x - MOUTH_W - 0.0052 + 60.0 * pow(y - cy - 0.0005, 2.0), y - cy - 0.0005)
	z -= 0.0005 * exp(-pow(lc.x / 0.0016, 2.0)) * exp(-pow(lc.y / 0.0065, 2.0)) * smoothstep(0.0, 0.01, x)
	return z




# ---------------- the head: skin, neck ----------------

# His neck is the figure's (M.neck), NECK_GROW thicker above the collar.
const NECK_GROW := 0.02


static func _neck_grow(y: float) -> float:
	return 1.0 + NECK_GROW * smoothstep(1.86, 1.93, y)


# Up under his skull the back and sides of the neck swell out to meet it (the muscles at the nape), so the skull's
# base sits on the neck instead of standing out over it in a ledge. back_t: -1 his front .. 1 straight back.
const NAPE_FLARE := 0.2


static func _flare(y: float, back_t: float) -> float:
	return 1.0 + NAPE_FLARE * smoothstep(1.955, 2.035, y) * smoothstep(-0.55, 0.6, back_t)


# The neck's radius at y (the torso's sheath under it, down where that is wider): the collar stands on this.
static func neck_skin(y: float) -> float:
	return maxf(K.curve(M.NECK, minf(y, 2.04)) * _neck_grow(y), M.neck_base_r(y) if y < 1.94 else 0.0)


static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	# rows closest through the face (and closer still at the mouth and the eyes), columns closest at the front
	var ths := _spread(62, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) \
				+ 1.4 * exp(-pow((th - 1.62) / 0.12, 2.0)))
	var phs := _spread(70, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 70:
			var ph: float = phs[j]
			var p: Vector3 = DC + _head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["skin_pts"] = pts
	# the neck, down into the torso's sheath (M.NECK), skinned chest-to-head as the figure's neck is (COLOR.a 0.5: plain
	# skin in SHADER, so where the torso's sheath dives into it the two are one colour)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var base := b.v.size()
	M.neck(b, 2.04, 17, 36)
	# a bouncer's neck: a little thicker from the collar up (round its own middle line, so the Adam's apple keeps its place)
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i]
		var zc := M.neck_zc(p.y)
		var hv := Vector2(p.x, (p.z - zc) / 1.05)
		var k := _neck_grow(p.y) * _flare(p.y, -hv.y / maxf(hv.length(), 1e-6))
		b.v[i] = Vector3(p.x * k, p.y, zc + (p.z - zc) * k)
	# (the scalp well inside the hair is never seen)
	_cache["skin"] = TRIM.cull(M.true_normals(b, b.commit()), func(c: Vector3, _part: float, _cs: Array) -> bool:
		return c.y - DC.y > K.profile(HAIRLINE, absf(atan2(c.x, c.z - DC.z))) + 0.01)
	return _cache["skin"]


# ---------------- the afro ----------------

static func _hi(x: int, y: int, z: int) -> float:
	var h := (x * 73856093) ^ (y * 19349663) ^ (z * 83492791)
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


static func _n3(p: Vector3) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var x := int(i.x)
	var y := int(i.y)
	var z := int(i.z)
	return lerpf(lerpf(lerpf(_hi(x, y, z), _hi(x + 1, y, z), f.x), lerpf(_hi(x, y + 1, z), _hi(x + 1, y + 1, z), f.x), f.y),
			lerpf(lerpf(_hi(x, y, z + 1), _hi(x + 1, y, z + 1), f.x), lerpf(_hi(x, y + 1, z + 1), _hi(x + 1, y + 1, z + 1), f.x), f.y), f.z)


# How high the hair's lumps stand that way from its middle (0..1): soft big ones and smaller ones on them.
static func _lump(d: Vector3) -> float:
	return clampf(0.55 * _n3(d * 4.2 + Vector3(9.1, 3.3, 5.7)) + 0.45 * _n3(d * 10.5 + Vector3(2.2, 8.4, 1.9)), 0.0, 1.0)


static func _afro_pt(ph: float, e: float) -> Vector3:
	var d := Vector3(sin(ph) * cos(e), sin(e), cos(ph) * cos(e))
	return AFRO_C + d * AFRO_R * (0.955 + 0.09 * _lump(d))


# The hair's surface at column angle ph (0 his front) and v (0 the hairline .. 1 the top); `out` 0 the heart .. 1 the
# outermost shell. Returns [point, how free of the roots (0..1), its lump].
static var _roots := {}


static func _hair_pt(ph: float, v: float, out: float) -> Array:
	var az := absf(wrapf(ph, -PI, PI))
	var key := snappedf(ph, 0.00001)
	if not _roots.has(key):
		var dir := Vector3(sin(ph), 0, cos(ph))
		var want := K.profile(HAIRLINE, az)
		var lo := -PI * 0.5
		var hi := PI * 0.5
		for k in 22:
			var mid := (lo + hi) * 0.5
			if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < want:
				lo = mid
			else:
				hi = mid
		var e0 := (lo + hi) * 0.5
		var dd := dir * cos(e0) + Vector3.UP * sin(e0)
		_roots[key] = [DC + _head_r(dd) - dd * 0.004, dir]
	var root: Vector3 = _roots[key][0]
	var flat: Vector3 = _roots[key][1]
	var el := K.profile(AFRO_LOW, az)
	var p: Vector3
	var free := 1.0
	const UNDER := 0.24
	if v < UNDER:
		# the rounded underside: out from the roots and round into the ball
		var s := v / UNDER
		var p1 := _afro_pt(ph, el)
		var tg := (_afro_pt(ph, el + 0.05) - p1).normalized()
		var reach := root.distance_to(p1)
		var c0 := root + (flat * 0.8 + Vector3.UP * 0.35 * smoothstep(1.0, 0.3, az)) * reach * 0.42
		var c1 := p1 - tg * reach * 0.42
		var q := 1.0 - s
		p = root * q * q * q + c0 * 3.0 * q * q * s + c1 * 3.0 * q * s * s + p1 * s * s * s
		free = smoothstep(0.0, 0.8, s)
	else:
		p = _afro_pt(ph, lerpf(el, PI * 0.5, (v - UNDER) / (1.0 - UNDER)))
	var d := (p - AFRO_C).normalized()
	var lump := _lump(d)
	if out > 0.0:
		var j := 0.72 + 0.5 * _n3(d * 21.0 + Vector3(out * 9.0, 4.0, 2.0))
		p += ((p - AFRO_C) / AFRO_R / AFRO_R).normalized() * FUZZ * out * j * lerpf(0.12, 1.0, free)
	return [p, free, lump]


static func _hair_grid(b, lat: int, lon: int, out: float, pts) -> void:
	var ids := []
	for i in lat + 1:
		var row := []
		for j in lon:
			var r := _hair_pt(TAU * j / lon - PI, float(i) / lat, out)
			b.paint(Color(r[2], out, r[1], 1.0), P_HAIR)
			row.append(b.add(r[0]))
			if pts != null:
				pts.append(r[0])
		ids.append(row)
	b.group()
	for g in range(b.grp.size() - (lat + 1) * lon, b.grp.size()):
		b.grp[g] = b.cur_grp
	for i in lat:
		for j in lon:
			var j2 := (j + 1) % lon
			# (the face's own turn: from the row and column directions, so the underside faces down and the ball out)
			var a: int = ids[i][j]
			var c: int = ids[i + 1][j2]
			var across: Vector3 = b.v[ids[i][j2]] - b.v[a] if i < lat - 1 else b.v[ids[i][j2]] - b.v[a]
			var up: Vector3 = b.v[ids[i + 1][j]] - b.v[a]
			var o := across.cross(up) * -1.0
			b.tri(a, ids[i][j2], c, -o)
			if i < lat - 1:
				b.tri(a, c, ids[i + 1][j], -o)


# The solid heart.
static func hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var pts := PackedVector3Array()
	var pl := []
	_hair_grid(b, 26, 50, 0.0, pl)
	for p in pl:
		pts.append(p)
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# The shells that SHADER cuts to curls.
static func fuzz_mesh() -> ArrayMesh:
	if _cache.has("fuzz"):
		return _cache["fuzz"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for s in SHELLS:
		_hair_grid(b, 17, 38, float(s + 1) / SHELLS, null)
	_cache["fuzz"] = b.commit()
	return _cache["fuzz"]


# ---------------- the shades ----------------
# Everything lies on one smooth curved sheet in front of his face: at angle az round HEAD_C's upright its radius is the
# face's own (its furthest over the frame's height) plus a clearance, smoothed along. _sheet(x, y, off) is its point
# at x across (from HEAD_C), y up, `off` in front of it.
const SH_AZ := 1.0
const SH_N := 41
const LENS_C := Vector2(0.0438, 0.002)     # a lens's middle
const LENS_H := Vector2(0.0302, 0.0224)     # its half sizes
const RIM_W := 0.0043                       # half the rim's width
const RIM_T := 0.0036                       # half its depth


static func _face_rh(az: float, y: float) -> float:
	var dir := Vector3(sin(az), 0.0, cos(az))
	var lo := -1.2
	var hi := 1.2
	for k in 12:
		var mid := (lo + hi) * 0.5
		if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < y:
			lo = mid
		else:
			hi = mid
	var e := (lo + hi) * 0.5
	var p := _head_r(dir * cos(e) + Vector3.UP * sin(e))
	return Vector2(p.x, p.z).length()


static func _sheet_r() -> Array:
	if _cache.has("sheet"):
		return _cache["sheet"]
	var need := []
	for i in SH_N:
		var az := lerpf(-SH_AZ, SH_AZ, float(i) / (SH_N - 1))
		var m := 0.0
		for k in 8:
			var y := lerpf(LENS_C.y - LENS_H.y - 0.002, LENS_C.y + LENS_H.y + 0.003, k / 7.0)
			# (the nose stands in the gap between the lenses: only the bridge's height counts there)
			if absf(az) < 0.12:
				y = lerpf(0.004, 0.016, k / 7.0)
			m = maxf(m, _face_rh(az, y))
		need.append(m + 0.0052)
	var r := need.duplicate()
	for p in 5:
		for it in 5:
			var nr := r.duplicate()
			for i in range(1, SH_N - 1):
				nr[i] = 0.25 * float(r[i - 1]) + 0.5 * float(r[i]) + 0.25 * float(r[i + 1])
			r = nr
		for i in SH_N:
			r[i] = maxf(float(r[i]), float(need[i]))
	for it in 4:
		var nr := r.duplicate()
		for i in range(1, SH_N - 1):
			nr[i] = 0.25 * float(r[i - 1]) + 0.5 * float(r[i]) + 0.25 * float(r[i + 1])
		r = nr
	_cache["sheet"] = r
	return r


static func _sheet(x: float, y: float, off := 0.0) -> Vector3:
	var r := _sheet_r()
	var az := asin(clampf(x / 0.14, -0.95, 0.95))
	var rr := 0.14
	for it in 4:
		var f := clampf((az + SH_AZ) / (2.0 * SH_AZ), 0.0, 1.0) * (SH_N - 1)
		var i := mini(int(f), SH_N - 2)
		rr = lerpf(r[i], r[i + 1], f - i)
		az = asin(clampf(x / rr, -0.95, 0.95))
	rr += off + 0.05 * (y - LENS_C.y)          # (leaning a little: the brow further out than the cheek)
	return DC + Vector3(sin(az) * rr, y, cos(az) * rr)


# A lens's outline at angle a (0 toward his outside, PI / 2 up), k its size: a soft square, flatter on top, its lower
# inside corner cut away for the nose.
static func _lens_xy(side: float, a: float, k := 1.0, grow := 0.0) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	var e := 2.0 / 3.1
	var x := signf(c) * pow(absf(c), e)
	var y := signf(s) * pow(absf(s), e)
	x *= 1.0 - 0.16 * maxf(-y, 0.0) * (1.0 if x < 0.0 else 0.55)
	y += 0.07 * x * maxf(y, 0.0)               # (the outer top corner lifted)
	return Vector2(side * (LENS_C.x + x * (LENS_H.x * k + grow)), LENS_C.y + y * (LENS_H.y * k + grow))


static func shades_mesh() -> ArrayMesh:
	if _cache.has("shades"):
		return _cache["shades"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var n := 30
	for side: float in [-1.0, 1.0]:
		# the lens: rings from its middle out, swelling forward a little
		b.group()
		b.paint(Color(1, 1, 1, 1), P_LENS)
		var rows := []
		var uvs := []
		for i in 6:
			var k := float(i) / 5.0
			var row := []
			var uvr := []
			for j in n:
				var q := _lens_xy(side, TAU * j / n, k)
				row.append(_sheet(q.x, q.y, 0.0022 * (1.0 - k * k)))
				uvr.append(Vector2((q.x * side - LENS_C.x) / LENS_H.x, (q.y - LENS_C.y) / LENS_H.y))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z - DC.z), true, uvs)
		# the rim: a rounded bar round it
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FRAME)
		var rings := []
		var mids := []
		for j in n + 1:
			var a := TAU * float(j % n) / n
			var w := RIM_W * (1.0 + 0.3 * maxf(sin(a), 0.0))         # (heavier along the brow)
			var q := _lens_xy(side, a, 1.0, RIM_W * 0.75)
			var q2 := _lens_xy(side, a, 1.0, RIM_W * 0.75 + 0.002)
			var cen := _sheet(q.x, q.y)
			var ip := (_sheet(q2.x, q2.y) - cen).normalized()
			var fo := Vector3(cen.x, 0, cen.z - DC.z).normalized()
			fo = (fo - ip * fo.dot(ip)).normalized()
			var ring := []
			for m in 8:
				var t := TAU * m / 8.0
				var cx := signf(cos(t)) * pow(absf(cos(t)), 0.62) * w
				var cy := signf(sin(t)) * pow(absf(sin(t)), 0.62) * RIM_T
				ring.append(cen + ip * cx + fo * cy)
			rings.append(ring)
			mids.append(cen)
		var base: int = b.v.size()
		for ring in rings:
			for p in ring:
				b.add(p)
		for j in n:
			for m in 8:
				var m2 := (m + 1) % 8
				var i0 := base + j * 8
				var i1 := base + (j + 1) * 8
				var o: Vector3 = (b.v[i0 + m] + b.v[i0 + m2] + b.v[i1 + m] + b.v[i1 + m2]) * 0.25 - ((mids[j] as Vector3) + mids[j + 1]) * 0.5
				b.tri(i0 + m, i0 + m2, i1 + m2, o)
				b.tri(i0 + m, i1 + m2, i1 + m, o)
		# the arm: from the outer top corner back along his temple into the hair
		var h0 := _lens_xy(side, 0.62, 1.0, RIM_W * 0.6)
		var pts := [_sheet(h0.x, h0.y - 0.004, -0.001)]
		for e: Array in [[0.86, 0.013, 0.0042], [1.05, 0.012, 0.0042], [1.25, 0.01, 0.0045], [1.5, 0.006, 0.005], [1.7, 0.0, 0.006]]:
			var rh := _face_rh(float(e[0]), float(e[1])) + float(e[2])
			pts.append(DC + Vector3(sin(float(e[0])) * rh * side, float(e[1]), cos(float(e[0])) * rh))
		var path := K.spline(pts, 14)
		var cnt := path.size()
		b.group()
		b.sweep(path, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 8.0
			return Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.7) * 0.0019, signf(sin(a)) * pow(absf(sin(a)), 0.7) * lerpf(0.0068, 0.0046, smoothstep(0.0, 0.6, t))), true)
		# the gold stud at the hinge
		b.group()
		b.paint(Color(1, 1, 1, 1), P_STUD)
		var sq := _lens_xy(side, 0.6, 1.0, RIM_W * 0.8)
		var sc := _sheet(sq.x, sq.y - 0.0015, RIM_T + 0.0002)
		b.blob(sc, 5, 8, func(d: Vector3) -> Vector3: return d * 0.0019)
	# the bridge: a broad arch over his nose
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FRAME)
	var bp := []
	for i in 9:
		var x := lerpf(-0.0135, 0.0135, i / 8.0)
		bp.append(_sheet(x, LENS_C.y + 0.0088 + 0.0028 * (1.0 - pow(x / 0.0135, 2.0)), 0.0002))
	b.sweep(bp, Vector3.UP, 8, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 8.0
		return Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.7) * 0.0031, signf(sin(a)) * pow(absf(sin(a)), 0.7) * 0.0046), true)
	_cache["shades"] = b.commit()
	return _cache["shades"]


# ---------------- the material ----------------

static func _params(palette: Dictionary) -> Dictionary:
	var params := {}
	for k in PALETTE:
		var c: String = palette.get(k, PALETTE[k])
		params[k + "_col"] = Color(c) if k == "skin" else Color(c).linear_to_srgb()
	return params


static func material(palette := {}) -> ShaderMaterial:
	return K.material("disco_angel_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), _params(palette))


# The fuzz's: the same paint, cut to curls.
static func hair_material(palette := {}) -> ShaderMaterial:
	return K.material("disco_angel_fuzz", "shader_type spatial;\nrender_mode diffuse_burley;\n#define FUZZ_CUT\n" + _code(), _params(palette))


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var c := "const vec3 DC = %s;\nconst vec3 AFRO_C = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\n" \
			% [_v3(DC), _v3(AFRO_C), EYE.x, EYE.y, EYE_W]
	c += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float CHIN_Y = %.5f;\n" \
			% [NOSE_Y, MOUTH_Y, MOUTH_W, CHIN_Y]
	c += "const float GRIN_L = %.5f;\nconst float GRIN_R = %.5f;\n" % [GRIN_L, GRIN_R]
	var a := []
	var y := []
	for r in HAIRLINE:
		a.append("%.4f" % r[0])
		y.append("%.4f" % r[1])
	var n := HAIRLINE.size()
	c += "const float HL_A[%d] = float[%d](%s);\nconst float HL_Y[%d] = float[%d](%s);\n" % [n, n, ", ".join(a), n, n, ", ".join(y)]
	c += "float hairline(float az) {\n\tfloat y = HL_Y[0];\n\tfor (int i = 0; i < %d; i++) { if (az > HL_A[i]) { float k = clamp((az - HL_A[i]) / (HL_A[i + 1] - HL_A[i]), 0.0, 1.0); y = mix(HL_Y[i], HL_Y[i + 1], k * k * (3.0 - 2.0 * k)); } }\n\treturn y;\n}\n" % (n - 1)
	_cache["code"] = SHADER.replace("$CONSTS", c)
	return _cache["code"]


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 brows_col; uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 blush_col; uniform vec3 mouth_col;
uniform vec3 frame_col; uniform vec3 frame_shade_col; uniform vec3 lens_col; uniform vec3 lens_low_col; uniform vec3 stud_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

$CONSTS

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vcol = COLOR;
}

float pw(float x, float y) { return pow(abs(x), y); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

// ---- the mouth (mline, lip_top, lip_bot above)
float mm(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float mline(float x) {
	float m = mm(x);
	float lift = m > 0.0 ? GRIN_L * pw(smoothstep(0.15, 1.0, m), 1.6) : GRIN_R * pw(smoothstep(0.15, 1.0, -m), 1.6);
	return MOUTH_Y + 0.0009 * m * m + lift - 0.0004 * exp(-pw(x / 0.006, 2.0));
}
float lip_top(float x) {
	float m = mm(x);
	float bow = 0.006 + 0.0008 * exp(-pw((abs(x) - 0.0056) / 0.0032, 2.0)) - 0.0007 * exp(-pw(x / 0.0022, 2.0));
	return mline(x) + bow * pw(max(1.0 - m * m, 0.0), 0.55);
}
float lip_bot(float x) { float m = mm(x); return mline(x) - 0.0082 * pw(max(1.0 - m * m, 0.0), 0.62); }
float fold_x(float y) { return 0.026 + 0.018 * smoothstep(-0.03, -0.074, y); }

vec3 skin_base(vec3 p) { return skin_col * (0.97 + 0.05 * n3(p * 140.0)); }

// ---- the eyes: smiling (the lower lid lifted, the upper a little lowered); t -1 at the inner corner .. 1 the outer
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0092 * pw(k, 0.62) + 0.0006 * t - 0.0004; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.003 * pw(k, 0.9) + 0.0018 * t + 0.0012; }

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// contour: the sides of the face, under the cheekbones, the temples
	c *= 1.0 - 0.05 * smoothstep(0.075, 0.11, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.06 * smoothstep(0.078, 0.104, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.03 * exp(-pw((ax - 0.074) / 0.018, 2.0) - pw((f.y + 0.05) / 0.02, 2.0));
	// light on the forehead, the bridge and tip of the nose, the cheekbones (a warm glow on deep skin)
	vec3 glow = c * vec3(1.3, 1.24, 1.16);
	c = mix(c, glow, exp(-pw(f.x / 0.034, 2.0) - pw((f.y - 0.058) / 0.022, 2.0)) * 0.4);
	c = mix(c, glow, exp(-pw(f.x / 0.0055, 2.0) - pw((f.y + 0.008) / 0.024, 2.0)) * 0.5);
	c = mix(c, glow * 1.04, exp(-pw(f.x / 0.007, 2.0) - pw((f.y - NOSE_Y - 0.003) / 0.005, 2.0)) * 0.5);
	// the cheekbones: a lit band running up and back from under the eye toward the ear, a soft shade under it
	float cb = f.y + 0.008 - 0.22 * (ax - 0.062);
	c = mix(c, glow * 1.03, exp(-pw((ax - 0.07) / 0.024, 2.0) - pw(cb / 0.0075, 2.0)) * 0.6);
	c *= 1.0 - 0.06 * exp(-pw((ax - 0.074) / 0.022, 2.0) - pw((cb + 0.02) / 0.01, 2.0));
	// warmth in the cheeks
	float bl = exp(-pw((ax - 0.054) / 0.02, 2.0) - pw((f.y + 0.03) / 0.016, 2.0));
	c = mix(c, blush_col, bl * 0.05);
	// the nose: a shade under its tip, rounded nostrils, the creases round its wings
	c *= 1.0 - 0.12 * exp(-pw(f.x / 0.011, 2.0) - pw((f.y - NOSE_Y + 0.0105) / 0.0028, 2.0));
	vec2 nq = vec2(ax, f.y) - vec2(0.0098, NOSE_Y - 0.0074);
	nq = vec2(nq.x * 0.94 + nq.y * 0.34, -nq.x * 0.34 + nq.y * 0.94);
	float nd = length(nq / vec2(0.0042, 0.0019)) - 1.0;
	c = mix(c, c * vec3(0.5, 0.4, 0.37), inside(nd) * 0.6);
	c *= 1.0 - 0.18 * exp(-pw(max(nd, 0.0) / 0.5, 2.0)) * (1.0 - inside(nd));
	// the wings: a soft crease round each, lit on top
	float wing = length((vec2(ax, f.y) - vec2(0.0152, NOSE_Y - 0.0032)) / vec2(0.0078, 0.0068));
	c *= 1.0 - 0.18 * exp(-pw((wing - 1.05) / 0.16, 2.0)) * smoothstep(0.016, 0.021, ax) * smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.004, f.y);
	c = mix(c, c * 1.1, exp(-pw((ax - 0.0148) / 0.004, 2.0) - pw((f.y - NOSE_Y + 0.0005) / 0.003, 2.0)) * 0.5);
	// the lines from the nose (calm: only a hint of them) from the nose's wings down past the corners of the mouth, lit on the cheek's side
	float s = ax - fold_x(f.y);
	float wy = smoothstep(-0.026, -0.034, f.y) * smoothstep(-0.088, -0.074, f.y);
	c *= 1.0 - 0.06 * exp(-pw(s / 0.0022, 2.0)) * wy;
	c = mix(c, c * 1.03, exp(-pw((s - 0.006) / 0.0045, 2.0)) * wy);
	// the lids
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.008, 0.0, ly) * step(0.0, ly) * smoothstep(1.25, 0.6, abs(q.x / EYE_W - 0.1));
	c = mix(c, lids_col, shadow * 0.45);
	// deep-set: a little shade in the socket's inner corner and under the brow
	c *= 1.0 - 0.1 * exp(-pw((ax - EYE.x + 0.017) / 0.007, 2.0) - pw((f.y - EYE.y - 0.004) / 0.007, 2.0));
	// brows: heavy and dark with a gentle arch peaking two thirds out, his left a touch higher (over the shades), drawn
	// as fine hairs
	vec2 bq = vec2(ax - EYE.x + 0.0015, f.y - EYE.y - 0.0262 - (side > 0.0 ? 0.0011 : 0.0));
	float bt = bq.x / 0.028;
	float arch = 0.0024 * exp(-pw((bt - 0.3) / 0.62, 2.0)) - 0.0024 * smoothstep(0.55, 1.12, bt) + 0.0002 * bt;
	float by = bq.y - arch;
	float bw = mix(0.0060, 0.0021, smoothstep(-0.1, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.1, -0.55, bt));
	float ang = mix(1.2, -0.06, smoothstep(-0.95, -0.35, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5200.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.6, 2.0, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.3 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.06, edge)) * smoothstep(-1.12, -0.78, bt + 0.12 * (hairs - 0.5)) * (1.0 - smoothstep(0.9, 1.08, bt));
	brow *= (0.62 + 0.38 * hairs) * mix(0.8, 1.0, smoothstep(-1.0, -0.4, bt));
	vec3 bc = mix(brows_col * 1.9, brows_col, hairs);
	c = mix(c, bc, clamp(brow, 0.0, 1.0) * 0.95);
	// the mouth: closed, the lips meeting along mline; the upper lip a shade darker, the lower fuller with a soft light
	float ml = mline(f.x);
	float yu = lip_top(f.x);
	float yl = lip_bot(f.x);
	float am = abs(f.x / MOUTH_W);
	float in_m = 1.0 - smoothstep(0.96, 1.04, am);
	float up_l = soft_in(f.y - yu, 0.0003) * inside(ml - f.y) * in_m;
	float lo_l = soft_in(yl - f.y, 0.0005) * inside(f.y - ml) * in_m;
	vec3 lu = lips_col * (0.9 + 0.1 * smoothstep(ml, yu, f.y));
	c = mix(c, lu, up_l * 0.85);
	vec3 ll = mix(lips_low_col, lips_col, smoothstep(ml - 0.002, ml, f.y) * 0.5);
	ll = mix(ll, ll * 1.15, exp(-pw((f.x + 0.002) / 0.009, 2.0) - pw((f.y - (ml + yl) * 0.5 + 0.0006) / 0.0018, 2.0)) * 0.5);
	c = mix(c, ll, lo_l * 0.85);
	if (lo_l > 0.4 || up_l > 0.4) { rough = 0.46; spec = 0.4; }
	// the upper lip's edge catching the light (a soft ridge, not a line)
	c = mix(c, c * 1.04, exp(-pw((f.y - yu - 0.0007) / 0.0008, 2.0)) * in_m * 0.5);
	// the seam: a fine dark line where the lips meet, deeper toward the corners
	c = mix(c, mouth_col, band(f.y - ml, 0.00032 + 0.0002 * am) * in_m * (0.55 + 0.3 * am));
	float cy = mline(side * MOUTH_W);
	vec2 cq = vec2(ax - MOUTH_W - 0.0002, f.y - cy);
	c = mix(c, mouth_col, exp(-pw(cq.x / 0.0014, 2.0) - pw(cq.y / 0.0011, 2.0)) * 0.55);
	c *= 1.0 - 0.1 * exp(-pw((ax - MOUTH_W - 0.0024) / 0.0026, 2.0) - pw((f.y - cy) / 0.0034, 2.0));
	// his left corner: the half-smile's small crease curving round beside it, lit on the cheek's side
	vec2 lc = vec2(f.x - MOUTH_W - 0.0052 + 60.0 * pw(f.y - cy - 0.0005, 2.0), f.y - cy - 0.0005);
	float lcm = exp(-pw(lc.y / 0.0062, 2.0)) * step(0.0, f.x);
	c *= 1.0 - 0.15 * exp(-pw(lc.x / 0.001, 2.0)) * lcm;
	c = mix(c, c * 1.05, exp(-pw((lc.x - 0.0025) / 0.002, 2.0)) * lcm);
	// the soft shade under the lower lip
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - lip_bot(0.0) + 0.0035) / 0.0025, 2.0));
	spec = mix(spec, 0.5, exp(-pw((ax - 0.068) / 0.02, 2.0) - pw((f.y + 0.004) / 0.012, 2.0)) * 0.5);
	return c;
}

// ---- the goatee's mask (goatee_sd, line for line)
float goatee_sd(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float ex = ax / (MOUTH_W + 0.0074 - 0.013 * (1.0 - smoothstep(-0.122, -0.075, y)));
	float ey = (y - MOUTH_Y + 0.0035) / 0.0535;
	float sd = (1.0 - pw(pw(ex, 2.6) + pw(ey, 2.6), 1.0 / 2.6)) * 0.034;
	float mr = min(ax / MOUTH_W, 1.4);
	sd = min(sd, min(NOSE_Y - 0.0135, lip_top(q.x) + 0.0094 * (1.0 - 0.3 * mr * mr)) - y);
	sd = min(sd, ax * 0.5 + 0.0016 + max(0.0, lip_top(q.x) - y) * 4.0);
	float dl = max(max(y - lip_top(q.x), lip_bot(q.x) - y), ax - MOUTH_W);
	sd = min(sd, dl - 0.0014);
	vec2 nq = vec2((ax - 0.0185) / 0.0086, (y - lip_bot(q.x) + 0.0008) / 0.0042);
	sd = min(sd, (length(nq) - 1.0) * 0.0045);
	return sd;
}

// ---- tight curls: how high a curl stands at p (0..1): little crooked ridges in two sizes, on clumps; faded to their
// average before they are finer than a pixel
float ridge(vec3 p) { return 1.0 - abs(2.0 * n3(p) - 1.0); }
float curls(vec3 p, out float fine) {
	float fw = length(fwidth(p));
	vec3 w = p + (vec3(n3(p * 60.0), n3(p * 60.0 + 17.0), n3(p * 60.0 + 41.0)) - 0.5) * 0.016;
	float a = mix(ridge(w * 130.0), 0.6, smoothstep(0.45, 1.1, fw * 130.0));
	fine = mix(ridge(w * 330.0 + 5.0), 0.6, smoothstep(0.45, 1.1, fw * 270.0));
	float cl = n3(p * 34.0 + 3.0);
	return clamp(a * a * 0.62 + fine * 0.2 + cl * 0.34 - 0.06, 0.0, 1.0);
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.5;
	float spec = 0.45;
	vec3 back = skin_col * vec3(0.6, 0.36, 0.28) * 0.22;
	float rim = 0.22;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
	vec3 q = rp - DC;
	bool neck = vcol.a < 0.75;
	if (part > 0.5 && part < 1.5) {
		// ---- the afro. Its curls are read along the line from its middle, so every shell has the same ones
		vec3 d = rp - AFRO_C;
		float fine;
		float h = curls(unit(d, vec3(0.0, 1.0, 0.0)) * 0.27 + d * 0.12, fine);
		float t = vcol.g;
#ifdef FUZZ_CUT
		if (h + (n3(rp * 640.0) - 0.5) * 0.16 * (1.0 - smoothstep(0.3, 0.9, length(fwidth(rp)) * 640.0)) < 0.14 + 0.66 * t) { discard; }
#endif
		float up = clamp(max(h * 0.6, t) , 0.0, 1.0);
		c = mix(hair_dark_col, hair_col, 0.12 + 0.88 * smoothstep(0.1, 0.75, h * 0.55 + t * 0.6));
		c = mix(c, hair_light_col, 0.2 * smoothstep(0.62, 1.0, fine) * smoothstep(0.3, 0.9, h));
		c *= 0.62 + 0.62 * smoothstep(0.25, 0.75, vcol.r);        // the lumps: their hollows deeper
		c *= mix(0.6, 1.0, vcol.b);                                // dark at the roots
		float f = 1.0 - clamp(dot(nv, vv), 0.0, 1.0);
		c += hair_light_col * pw(f, 2.2) * 0.2 * (0.4 + 0.6 * fine) * vcol.b;
		vec3 tip = vec3(h, fine, n3(d * 120.0 + 9.0)) - vec3(0.45, 0.5, 0.5);
		NORMAL = unit(nv + tip * 0.75, nv);
		rough = 0.78;
		spec = 0.22;
		rim = 0.12;
		back = vec3(0.0);
	} else if (part < 0.5) {
		c = skin_base(rp);
		if (!neck && q.y > -0.18 && q.z > 0.02 && abs(q.x) < 0.14) {
			c = face(c, rp, rough, spec);
		}
		if (!neck && q.y < -0.1) {
			c *= 1.0 - 0.16 * smoothstep(-0.225, -0.17, q.y) * smoothstep(-0.12, -0.155, q.y) * smoothstep(-0.02, 0.04, q.z);
		}
		if (!neck) {
			float hair_a = 0.0;
			if (q.z > 0.0) {
				float sd = goatee_sd(q);
				float fw = max(fwidth(sd), 1e-5);
				float g = smoothstep(-0.0003 - fw, 0.0009 + fw, sd);
				g *= mix(0.5 + 0.7 * n3(rp * 2100.0), 1.0, smoothstep(0.0, 0.0016, sd));
				hair_a = clamp(g, 0.0, 1.0) * 0.96;
				// (a barber's shadow along the jaw: barely there)
				float az = at2(abs(q.x), q.z);
				float jaw = smoothstep(-0.062, -0.085, q.y) * smoothstep(1.35, 1.1, az) * smoothstep(0.03, 0.05, q.z);
				hair_a = max(hair_a, jaw * 0.13 * (0.6 + 0.8 * n3(rp * 1700.0)));
			}
			// the hairline: the roots on the scalp, the line's edge soft and broken
			float hl = q.y - hairline(at2(abs(q.x), q.z));
			float br = (n3(rp * 420.0) - 0.5) * 0.009 + (n3(rp * 1500.0) - 0.5) * 0.006;
			hair_a = max(hair_a, smoothstep(-0.006, 0.0025, hl + br));
			// (the hair over it shades the skin just under it)
			c *= 1.0 - 0.3 * smoothstep(-0.03, 0.0, hl);
			vec3 hc = mix(hair_dark_col, hair_col, 0.3 + 0.7 * mix(n3(rp * 900.0), 0.5, smoothstep(0.4, 1.2, length(fwidth(rp)) * 900.0)));
			c = mix(c, hc, hair_a);
			rough = mix(rough, 0.85, hair_a);
			spec = mix(spec, 0.16, hair_a);
			back *= 1.0 - hair_a;
		}
	} else if (part < 2.5) {
		// ---- the lenses: near black, a smoky brown toward the bottom, a soft window of light leaning across the top
		c = mix(lens_low_col, lens_col, smoothstep(-1.0, 0.35, UV.y));
		vec3 r = reflect(-vv, nv);
		float band = smoothstep(0.1, 0.42, UV.y + UV.x * 0.35 * (rp.x > 0.0 ? 1.0 : -1.0)) * smoothstep(0.98, 0.6, UV.y + UV.x * 0.35 * (rp.x > 0.0 ? 1.0 : -1.0));
		c = mix(c, vec3(0.62, 0.68, 0.8), band * 0.12 * (0.6 + 0.4 * clamp(r.y + 0.5, 0.0, 1.0)));
		rough = 0.12;
		spec = 0.6;
		rim = 0.0;
		back = vec3(0.0);
	} else if (part < 3.5) {
		// ---- white acetate, glossy, turning grey at its sides
		c = mix(frame_shade_col, frame_col, 0.25 + 0.75 * pw(clamp(dot(nv, vv), 0.0, 1.0), 0.8));
		rough = 0.22;
		spec = 0.5;
		rim = 0.0;
		back = vec3(0.0);
	} else {
		c = stud_col;
		metal = 0.55;
		rough = 0.3;
		emit = c * 0.12;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
