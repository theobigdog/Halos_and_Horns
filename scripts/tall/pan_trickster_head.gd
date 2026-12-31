# The Pan-Pipe Prankster's head (pan_trickster.gd, a demon on the shared men's figure). An ORIGINAL face, no one's
# likeness: a nod through general traits only. A satyr trickster, built on man_face.gd's men's skull and face (MF; the
# same HEAD_C / HEAD_R as every man's head, so crowns and halos fit the same); started from a copy of sysop_head.gd's
# man_face path (nothing is shared at run time), with:
#   - a demon's warm russet skin, golden goat's eyes (a level, bar-shaped pupil) and long pointed goat ears turned out
#     and a little back, furred toward their tips;
#   - a mischievous grin: both corners up, his left hitched higher, the cheeks lifted with it, his left brow cocked;
#   - a goatee: a moustache joined round the mouth to a beard on the chin that draws out to a little goat's point (the
#     skin itself pushed out where it grows, no shell: beard_sd / beard_th, the same mask in SHADER);
#   - tousled dark curls: one shell over the scalp with curls drawn in the shader, a few loose ringlets springing out
#     from under it over the forehead, the temples and the nape;
#   - round gold wire spectacles (GLASSES): a saddle bridge resting on his nose, the temples back over his curls and
#     hooked down behind the roots of his goat ears; clear lenses (their own see-through material, no shadow).
#   (Dec 14, Ted: "no glasses please", and they came off; Dec 15, his wife: "Pan-pipe prankster should have glasses",
#   these were built, new and round; then Ted kept his call, so GLASSES is false: built but off.)
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#
#   add(sk, role, palette)   the head, ears, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull()                   head and hair points above y 1.97 in head-bone space (crowns fit to it)
#   surface(dir)             the skin's surface point the way `dir` points from HEAD_C (model space)
#   hair_r(dir)              how far the hair (or the skin, where there is none) is from HEAD_C that way
#   neck_skin(y)             his neck's (or the torso sheath's) radius at y: a collar stands on it
#   material(palette)        its shader (one for skin and hair)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns and halos fit the same)
const HEAD_R := Vector3(0.119, 0.17, 0.153)
const DC := HEAD_C
const DR := HEAD_R

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#b65b42",
	"tan": "#a54a33",
	"hair": "#4e301d", "hair_dark": "#1e120a", "hair_light": "#c08a5c",
	"eyes": "#e9b223", "eyes_ring": "#6e3c06", "hazel": "#f6d55a",
	"brows": "#2c1a10", "lashes": "#23130a", "lids": "#94432f",
	"lips": "#8e3b2a", "lips_low": "#9c4734", "blush": "#c65640",
	"mouth": "#44180f", "stubble": "#4a2a1a", "beard": "#4e301d",
	"ear_fur": "#6e4428",
	"frame": "#d8aa48", "frame_dark": "#6e4a14",
}

const P_SKIN := 0.0
const P_HAIR := 1.0      # the shell over the scalp
const P_LOCK := 2.0      # the loose ringlets
const P_FRAME := 4.0     # the spectacles' gold wire

const GLASSES := false   # (Dec 15 night: Ted kept his Dec 14 call, "no glasses"; true puts them back)

# Where the face's features are (from HEAD_C).
const EYE_W := 0.0236
const MOUTH_Y := -0.0715      # the closed mouth's line at its middle
const MOUTH_W := 0.0325
const GRIN_L := 0.0108        # his left corner drawn up by (a cheeky, lopsided grin)
const GRIN_R := 0.0048
const CHIN_LO := -0.128

# The hairline by the angle round the head (0 the front, PI the back): a little low across the forehead (the curls
# tumble on to it), round the temples, short sideburns, round over the ears, the nape.
const HAIRLINE := [[0.0, 0.078], [0.2, 0.08], [0.4, 0.088], [0.55, 0.09], [0.68, 0.084], [0.8, 0.066],
		[0.92, 0.05], [1.05, 0.036], [1.15, 0.006], [1.25, -0.008], [1.36, -0.01], [1.46, 0.012], [1.56, 0.03],
		[1.85, 0.028], [2.1, -0.012], [2.45, -0.06], [2.8, -0.086], [3.1416, -0.092]]
# Where the hair reaches its full depth above the line.
const FADE_TOP := [[0.0, 0.081], [0.4, 0.093], [0.55, 0.096], [0.72, 0.09], [0.9, 0.07], [1.2, 0.062],
		[1.7, 0.066], [2.2, 0.05], [2.7, 0.02], [3.1416, 0.01]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	K.put(sk, "PanTrickster_Skin", _skin_mesh(), one)
	K.put(sk, "PanTrickster_Hair", _hair_mesh(), one)
	if GLASSES:
		K.put(sk, "PanTrickster_Glasses", _glasses_mesh(), one)
		var lens := K.put(sk, "PanTrickster_Lenses", _lens_mesh(), lens_material())
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	_hair_mesh()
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


static func hair_r(dir: Vector3) -> float:
	var d := dir.normalized()
	return maxf(_cap_r(d).length(), _head_r(d).length())


# ---------------- small tools ----------------

static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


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


# ---------------- the goatee (the same mask is in SHADER's beard_sd) ----------------
# Signed distance (roughly, metres of face) inside the beard: > 0 where it grows. A moustache over the upper lip, joined
# down beside the mouth to the beard on the chin, which narrows as it goes under; the lips kept clear, never on the
# neck, the cheeks clean.
static func beard_sd(q: Vector3) -> float:
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(ax, q.z)
	var mtop := minf(MF.NOSE_Y - 0.0115, lip_top(q.x) + 0.0095)
	var t := clampf((MOUTH_Y - y) / (MOUTH_Y - CHIN_LO), 0.0, 1.0)
	var w := lerpf(MOUTH_W + 0.0095, 0.014, pow(t, 1.3))
	var sd := minf(mtop - y, w - ax)
	var dy := maxf(y - lip_top(q.x), lip_bot(q.x) - y)
	var dl := maxf(dy, ax - MOUTH_W)
	sd = minf(sd, dl - 0.0016)
	var nz := q.z + DC.z - M.neck_zc(q.y + DC.y)
	var dn := Vector2(q.x, nz / 1.05).length() - 0.074
	sd = minf(sd, dn - 0.008)
	sd = minf(sd, (0.8 - az) * 0.1)
	return sd


# How far the beard stands off the skin there (0 outside it): short over the lip, fuller on the chin, drawn out under
# the chin's middle into a little goat's point (down and forward).
static func beard_th(q: Vector3) -> float:
	var sd := beard_sd(q)
	if sd <= 0.0:
		return 0.0
	var ax := absf(q.x)
	var az := atan2(ax, q.z)
	var th := 0.0026 + 0.0016 * g2(q.x, q.y - MF.CHIN_Y + 0.004, 0.026, 0.03)
	th -= 0.0009 * smoothstep(MOUTH_Y - 0.006, MOUTH_Y + 0.004, q.y) * (1.0 - smoothstep(0.036, 0.05, ax))
	th += 0.0135 * exp(-pow(q.x / 0.0105, 2.0)) * smoothstep(MF.CHIN_Y + 0.006, CHIN_LO - 0.002, q.y) * smoothstep(0.045, 0.095, q.z)
	var clump := K.noise2(az * 9.0 + (1.7 if q.x < 0.0 else 0.0), q.y * 70.0) - 0.5
	th *= 1.0 + 0.2 * clump
	return maxf(th, 0.0012) * smoothstep(0.0, 0.003, sd)


# The neck's radius at y (the torso's sheath under it, down where that is wider): the collar stands on this.
static func neck_skin(y: float) -> float:
	return maxf(K.curve(M.NECK, minf(y, 2.04)), M.neck_base_r(y) if y < 1.94 else 0.0)


# ---------------- the face: man_face.gd's ----------------
const FACE := {"eye": MF.EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": MOUTH_W, "jaw": 0.02}


# The head's surface (the skin) the way `d` points (from HEAD_C): MF's skull and face with his own mouth on it and the
# goatee pushed out of it.
static func _head_r(d: Vector3) -> Vector3:
	var p := MF.surface(d, FACE)
	# (the skin's lowest rows stop inside the figure's neck instead of running on down it)
	var nz := p.z + DC.z - M.neck_zc(p.y + DC.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	if d.z > 0.0:
		p.z += _mouth_z(p) * smoothstep(0.25, 0.75, d.z)
	return p + p.normalized() * beard_th(p)


# His mouth on MF's face, as a push forward (his own lips, seam, corners and grin; MF gives the nose, eyes and cheeks).
static func _mouth_z(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := 0.0
	# the philtrum
	var ph := smoothstep(MF.NOSE_Y - 0.009, MF.NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.008, MOUTH_Y + 0.013, y)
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
	# the grin: both cheeks lifted by it (his left more), a crease curving round beside each corner
	z += 0.0032 * g2(x - 0.048, y + 0.045, 0.017, 0.015) + 0.0021 * g2(x + 0.048, y + 0.047, 0.017, 0.015)
	var sx := signf(x)
	var lc := Vector2(ax - MOUTH_W - 0.0052 + 60.0 * pow(y - cy - 0.0005, 2.0), y - cy - 0.0005)
	z -= 0.0005 * (1.0 if sx > 0.0 else 0.65) * exp(-pow(lc.x / 0.0016, 2.0)) * exp(-pow(lc.y / 0.0065, 2.0)) * smoothstep(0.0, 0.01, ax)
	return z


# ---------------- the hair ----------------

# The shell over the scalp: under the skin below HAIRLINE, crossing it just over that line, then standing well off the
# skull all over (a mop of curls), lumpy where the curls bunch. SHADER paints it and the skin under it with the same
# function of the rest position, so wherever the two cross the colour is the same.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var az := atan2(absf(p.x), p.z)
	var line := K.profile(HAIRLINE, az)
	var top := maxf(K.profile(FADE_TOP, az), line + 0.004)
	var mm := smoothstep(line - 0.003, line + 0.003, p.y)
	var side_v := 0.0075 + 0.008 * smoothstep(line, top + 0.02, p.y)
	var top_v := 0.019 + 0.008 * smoothstep(-0.7, 0.85, d.z) + 0.004 * smoothstep(0.6, 0.95, d.y)
	var tw := maxf(smoothstep(0.4, 0.66, d.y), smoothstep(0.95, 0.6, atan2(absf(d.x), d.z)) * smoothstep(line - 0.002, line + 0.009, p.y))
	var vol := lerpf(side_v, top_v, tw)
	# (the curls bunching: soft lumps, finer at the sides)
	var lump := K.noise2(az * 6.5 + (2.3 if d.x < 0.0 else 0.0), d.y * 7.0) - 0.5
	lump += 0.5 * (K.noise2(az * 13.0 + 5.0, d.y * 14.0) - 0.5)
	vol *= 1.0 + 0.32 * lump
	return p + d * lerpf(-0.005, vol, mm)


# Where the hairline crosses the head going up the way `dir` (level) points: its elevation.
static func _line_e(dir: Vector3, drop := 0.0) -> float:
	var want := K.profile(HAIRLINE, atan2(absf(dir.x), dir.z)) - drop
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 24:
		var mid := (lo + hi) * 0.5
		if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < want:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HAIR)
	var pts := PackedVector3Array()
	var lat := 20
	var lon := 64
	var rows := []
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var dir := Vector3(sin(ph), 0, cos(ph))
		var e0 := _line_e(dir, 0.007)
		for i in lat + 1:
			var v := float(i) / lat
			var e := lerpf(e0, PI * 0.5, pow(v, 1.45))
			var p: Vector3 = DC + _cap_r(dir * cos(e) + Vector3.UP * sin(e))
			rows[i].append(p)
			pts.append(p)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	for i in CURLS.size():
		b.group()
		_curl(b, CURLS[i], i, pts)
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# The loose ringlets, each a tapering tube wound in a spiral, springing from under the shell just above the hairline
# and falling past it: [angle round from the front (+ his left), how far above the line it starts (radians), how far it
# falls (metres), the spiral's radius, turns, how far out it leans].
const CURLS := [
	[-0.36, 0.08, 0.032, 0.007, 1.25, 0.45], [-0.04, 0.09, 0.028, 0.0066, 1.15, 0.4], [0.3, 0.085, 0.034, 0.007, 1.3, 0.45],
	[1.05, 0.06, 0.034, 0.007, 1.3, 0.45], [-1.05, 0.06, 0.034, 0.007, 1.3, 0.45],
	[1.95, 0.05, 0.036, 0.0072, 1.35, 0.4], [-1.95, 0.05, 0.036, 0.0072, 1.35, 0.4],
	[2.65, 0.045, 0.036, 0.0072, 1.35, 0.35], [-2.65, 0.045, 0.036, 0.0072, 1.35, 0.35], [3.1416, 0.045, 0.032, 0.007, 1.3, 0.35],
]


static func _curl(b, C: Array, i: int, pts: PackedVector3Array) -> void:
	b.paint(Color(fposmod(0.37 * i + 0.11, 1.0), 0, 0, 1), P_LOCK)
	var a0: float = C[0]
	var dir := Vector3(sin(a0), 0.0, cos(a0))
	var e := _line_e(dir) + float(C[1])
	var d0 := dir * cos(e) + Vector3.UP * sin(e)
	var start: Vector3 = DC + _cap_r(d0) - d0 * 0.004
	# (down the head's surface there, leaning out from it)
	var out := d0
	var down := (Vector3.DOWN - out * Vector3.DOWN.dot(out)).normalized()
	var axis := (down + out * float(C[5])).normalized()
	var e1 := out
	var e2 := axis.cross(e1).normalized()
	e1 = e2.cross(axis).normalized()
	var fall: float = C[2]
	var R: float = C[3]
	var turns: float = C[4]
	var n := 14
	var path := []
	for k in n + 1:
		var t := float(k) / n
		var ang := t * turns * TAU + float(i) * 1.3
		var r := R * (0.35 + 0.65 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.35 * t)
		path.append(start + axis * (fall * t) + (e1 * cos(ang) + e2 * sin(ang)) * r + out * 0.004 * smoothstep(0.0, 0.3, t))
	b.round_tube(path, out, 6, func(t: float) -> float: return 0.0058 * (1.0 - 0.6 * t) * (0.75 + 0.25 * smoothstep(0.0, 0.15, t)))
	for p in path:
		pts.append(p)


# ---------------- the head: skin, ears, neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	# rows closest through the face (and closer still at the mouth and the eyes), columns closest at the front
	var ths := _spread(64, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) \
				+ 1.4 * exp(-pow((th - 1.62) / 0.12, 2.0)) + 1.6 * exp(-pow((th - 0.7) / 0.14, 2.0)))
	var phs := _spread(72, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 72:
			var ph: float = phs[j]
			var p: Vector3 = DC + _head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["skin_pts"] = pts
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	# the neck, down into the torso's sheath (M.NECK), skinned chest-to-head as the figure's neck is (COLOR.a 0.5: plain
	# skin in SHADER, so where the torso's sheath dives into it the two are one colour)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	M.neck(b, 2.04, 21, 48)
	_cache["skin"] = M.true_normals(b, b.commit())
	return _cache["skin"]


# A goat's ear: long, leaf-shaped and pointed, out from the side of the head and a little back and down, its front a
# soft bowl, the tip turned back a touch. COLOR.g 1 marks it (SHADER furs it toward the tip and the rim).
const EAR_LEN := 0.074
const EAR_W := 0.0235
const EAR_TH := 0.0062


static func ear_frame(s: float) -> Array:
	var root := DC + MF.EAR * Vector3(s, 1, 1) + Vector3(-0.006 * s, 0.002, 0.0)
	var L := Vector3(0.84 * s, -0.2, -0.5).normalized()
	var n0 := Vector3(0.25 * s, 0.35, 1.0)
	var N := (n0 - L * n0.dot(L)).normalized()
	var W := N.cross(L).normalized()
	if W.y < 0.0:
		W = -W
	return [root, L, N, W]


static func _ear(b, s: float) -> void:
	var f := ear_frame(s)
	var root: Vector3 = f[0]
	var L: Vector3 = f[1]
	var N: Vector3 = f[2]
	var W: Vector3 = f[3]
	b.paint(Color(1, 1, 0.0, 1), P_SKIN)     # (COLOR.b 0: the ear)
	var c := root + L * EAR_LEN * 0.5
	var surf := func(d: Vector3) -> Vector3:
		var u := clampf((d.y + 1.0) * 0.5, 0.0, 1.0)      # 0 the root .. 1 the tip
		var wf := pow(maxf(sin(PI * (0.2 + 0.8 * u)), 0.0), 0.75)
		var th := EAR_TH * (0.55 + 0.45 * (1.0 - u))
		var bowl := 0.85 * maxf(0.0, 1.0 - d.x * d.x * 1.3) * smoothstep(0.05, 0.3, u) * (1.0 - smoothstep(0.75, 0.95, u)) if d.z > 0.0 else 0.0
		var along := (u - 0.5) * EAR_LEN
		var droop := -0.010 * u * u
		var back := -0.008 * pow(u, 3.0)
		return L * along + W * (d.x * EAR_W * wf + droop) + N * (d.z * th * (1.0 - bowl)) + Vector3(0.0, 0.0, back)
	# (the blob's rows, faced by where each quad lies in the ear's own unbent, unit-sized frame: a leaf this thin and
	# this bent can't be faced from its middle)
	var lat := 10
	var lon := 14
	var rows := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		for j in lon:
			var ph := TAU * float(j) / lon
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var q := p - c
		var u := clampf(q.dot(L) / EAR_LEN + 0.5, 0.0, 1.0)
		q -= W * (-0.010 * u * u) + Vector3(0.0, 0.0, -0.008 * pow(u, 3.0))
		return L * (q.dot(L) / (EAR_LEN * 0.5)) + W * (q.dot(W) / EAR_W) + N * (q.dot(N) / EAR_TH), true)


# ---------------- the spectacles (rigid on the head) ----------------
# Round gold wire rims a touch below his eyes' middles (clear of his brows, the cocked one too), set out in front of
# his lashes and cheeks and bowed a little round his face; a saddle bridge arching up off each rim's inner side and
# resting on the bridge of his nose; at each rim's outer side a small hinge and the temple straight back over his
# skin and curls to the root of his goat ear, over its top and hooked down behind it against his head.

const GL_C := Vector2(0.0474, 0.0062)   # a lens's middle (from DC; x his left)
const GL_R := 0.0182                     # its radius (to the wire's middle)
const GL_K := 2.4                        # the rims' bow back toward the temples (z drops GL_K * x^2)
const GL_WIRE := 0.00125                 # the rims' wire (radius)
const GL_TEMPLE := 0.00105


# The face's front (MF's solid) at (x, y) from DC.
static func _face_z(x: float, y: float) -> float:
	var lo := 0.0
	var hi := 0.22
	for i in 28:
		var mid := (lo + hi) * 0.5
		if MF.sdf(Vector3(x, y, mid), FACE) > 0.0:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# A rim's point at angle th (0 its outer side, PI / 2 its top), in the face plane from DC; s the side.
static func _gl_rim(s: float, th: float) -> Vector2:
	return Vector2((GL_C.x + cos(th) * GL_R) * s, GL_C.y + sin(th) * GL_R)


# The rims' plane: z (from DC) at x, set so every rim and lens point clears his face by a few millimetres.
static func _gl_z(x: float) -> float:
	if not _cache.has("gl_z0"):
		var z0 := -INF
		for s: float in [-1.0, 1.0]:
			for i in 40:
				var th := TAU * i / 40.0
				for k: float in [1.0 + GL_WIRE / GL_R * 1.6, 0.7, 0.35]:
					var q := Vector2((GL_C.x + cos(th) * GL_R * k) * s, GL_C.y + sin(th) * GL_R * k)
					z0 = maxf(z0, _face_z(q.x, q.y) + (0.0072 if k > 0.9 else 0.0095) + GL_K * q.x * q.x)
		z0 = maxf(z0, _face_z(0.0, GL_C.y + 0.008) + 0.0035)
		_cache["gl_z0"] = z0
	return float(_cache["gl_z0"]) - GL_K * x * x


static func _gl3(s: float, th: float) -> Vector3:
	var p := _gl_rim(s, th)
	return DC + Vector3(p.x, p.y, _gl_z(p.x))


# A point `lift` over his hair (or his skin where there is none) the way `d` points from DC.
static func _over(d: Vector3, lift: float) -> Vector3:
	var dn := d.normalized()
	return DC + dn * (hair_r(dn) + lift)


# A temple's path (model space) for side s: the hinge, then back along the side of his head at about the lenses'
# height, over the top of his ear's root and down behind it.
static func temple_path(s: float) -> Array:
	# (the end piece: out from the rim's outer side and back round his face to the hinge, clear of his cheekbone)
	var p0 := _gl3(s, 0.1)
	var pts := [p0 + Vector3(-0.0008 * s, 0.0, 0.0), p0 + Vector3(0.0058 * s, 0.0002, -0.0016),
			p0 + Vector3(0.0112 * s, 0.0004, -0.0072), p0 + Vector3(0.0146 * s, 0.0005, -0.0145)]
	var root: Vector3 = ear_frame(s)[0]
	root -= DC
	var az_root := atan2(absf(root.x), root.z)
	# [azimuth round from his front, height from DC, how far over the hair or skin]
	var steps := [[0.74, 0.0092, 0.0024], [0.9, 0.0095, 0.0022], [1.08, 0.0097, 0.0054], [1.22, 0.0098, 0.0052],
			[1.36, 0.0098, 0.0034], [1.5, 0.0098, 0.0019], [az_root - 0.08, 0.0096, 0.0016], [az_root + 0.04, 0.0082, 0.0016],
			[az_root + 0.15, 0.0025, 0.0016], [az_root + 0.24, -0.0052, 0.003], [az_root + 0.3, -0.0105, 0.0052]]
	for e in steps:
		var az: float = e[0]
		var y: float = e[1]
		var d := Vector3(sin(az) * s, y / 0.11, cos(az))
		pts.append(_over(d, float(e[2])))
	return K.spline(pts, 26)


static func _glasses_mesh() -> ArrayMesh:
	if _cache.has("glasses"):
		return _cache["glasses"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_FRAME)
	var nseg := 30
	var th_b := PI - 0.42      # (where the bridge leaves each rim: its inner side, a little above the middle)
	for s: float in [-1.0, 1.0]:
		# the rim: a closed ring of round wire
		b.group()
		var ring := []
		for i in nseg + 1:
			ring.append(_gl3(s, TAU * float(i % nseg) / nseg))
		b.round_tube(ring, Vector3.FORWARD, 6, func(_t: float) -> float: return GL_WIRE, false)
		# the hinge: a small barrel at the end piece's back
		b.group()
		var p0 := _gl3(s, 0.1)
		_hinge(b, p0 + Vector3(0.0118 * s, 0.0004, -0.0078), s)
		# the end piece and the temple
		b.group()
		var path := temple_path(s)
		var pc := path.size()
		b.round_tube(path, Vector3.UP, 5, func(t: float) -> float:
			# (a touch thicker toward the tip, where it curls round behind the ear)
			return GL_TEMPLE * (1.0 + 0.25 * smoothstep(0.7, 1.0, t)))
	# the saddle bridge: up off one rim's inner side, arching over and down on to the bridge of his nose, and up
	# and down to the other
	b.group()
	var bl := _gl3(-1.0, th_b)
	var br := _gl3(1.0, th_b)
	var yb := maxf(bl.y, br.y) - DC.y + 0.0026
	var zn := _face_z(0.0, yb) + GL_WIRE + 0.0002
	var mid := DC + Vector3(0.0, yb, minf(zn, _gl_z(0.0)))
	var bpath := K.spline([bl, bl.lerp(mid, 0.45) + Vector3(0, 0.0022, 0.0006), mid, br.lerp(mid, 0.45) + Vector3(0, 0.0022, 0.0006), br], 14)
	b.round_tube(bpath, Vector3.FORWARD, 6, func(_t: float) -> float: return GL_WIRE * 0.95, true)
	_cache["glasses"] = b.commit()
	return _cache["glasses"]


# A hinge: a small barrel standing on the rim's outer side.
static func _hinge(b, c: Vector3, s: float) -> void:
	var up := Vector3.UP
	var out := Vector3(s, 0.0, 0.25).normalized()
	b.blob(c, 4, 8, func(d: Vector3) -> Vector3: return up * d.y * 0.0034 + out * d.x * 0.0019 + out.cross(up) * d.z * 0.0019)


# The lenses: clear, flat discs filling the rims (their own see-through material).
static func _lens_mesh() -> ArrayMesh:
	if _cache.has("lens"):
		return _cache["lens"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), 0.0)
	for s: float in [-1.0, 1.0]:
		b.group()
		var c := DC + Vector3(GL_C.x * s, GL_C.y, _gl_z(GL_C.x * s))
		var ci: int = b.add(c, Vector2(c.x - DC.x, c.y - DC.y))
		var n := 24
		var ids := []
		for i in n:
			var p := _gl3(s, TAU * i / n)
			ids.append(b.add(p, Vector2(p.x - DC.x, p.y - DC.y)))
		for i in n:
			b.tri(ci, ids[i], ids[(i + 1) % n], Vector3.BACK)
	_cache["lens"] = b.commit()
	return _cache["lens"]


static func lens_material() -> ShaderMaterial:
	return K.material("pan_lens", LENS_SHADER, {})


const LENS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec3 n = normalize(NORMAL);
	float fres = pow(1.0 - clamp(abs(dot(n, normalize(VIEW))), 0.0, 1.0), 3.0);
	// a soft diagonal sheen across each lens
	float streak = exp(-pow(abs((UV.x * 0.8 + UV.y * 1.6 - 0.032 * sign(UV.x)) / 0.006), 2.0));
	ALBEDO = vec3(0.9, 0.92, 0.9);
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	ALPHA = clamp(0.04 + 0.3 * fres + 0.14 * streak, 0.0, 0.5);
	EMISSION = vec3(0.1, 0.1, 0.11) * streak;
}
"""


# ---------------- the material ----------------

static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k]).linear_to_srgb()
	return K.material("pan_trickster_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _table(name: String, t: Array) -> String:
	var a := []
	var y := []
	for r in t:
		a.append("%.4f" % r[0])
		y.append("%.4f" % r[1])
	return "const float %s_A[%d] = float[%d](%s);\nconst float %s_Y[%d] = float[%d](%s);\n" % [name, t.size(), t.size(),
			", ".join(a), name, t.size(), t.size(), ", ".join(y)]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var consts := "const vec3 DC = %s;\nconst vec3 DRV = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\nconst vec3 EAR = %s;\n" \
			% [_v3(DC), _v3(DR), MF.EYE.x, MF.EYE.y, EYE_W, _v3(DC + MF.EAR)]
	consts += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float CHIN_Y = %.5f;\nconst float CHIN_LO = %.5f;\n" \
			% [MF.NOSE_Y, MOUTH_Y, MOUTH_W, MF.CHIN_Y, CHIN_LO]
	consts += "const float GRIN_L = %.5f;\nconst float GRIN_R = %.5f;\n" % [GRIN_L, GRIN_R]
	consts += _table("HL", HAIRLINE) + _table("HE", FADE_TOP)
	consts += "float hl_tab(float az) {\n\tfloat y = HL_Y[0];\n\tfor (int i = 0; i < %d; i++) { if (az > HL_A[i]) { float k = clamp((az - HL_A[i]) / (HL_A[i + 1] - HL_A[i]), 0.0, 1.0); y = mix(HL_Y[i], HL_Y[i + 1], k * k * (3.0 - 2.0 * k)); } }\n\treturn y;\n}\n" % (HAIRLINE.size() - 1)
	consts += "float he_tab(float az) {\n\tfloat y = HE_Y[0];\n\tfor (int i = 0; i < %d; i++) { if (az > HE_A[i]) { float k = clamp((az - HE_A[i]) / (HE_A[i + 1] - HE_A[i]), 0.0, 1.0); y = mix(HE_Y[i], HE_Y[i + 1], k * k * (3.0 - 2.0 * k)); } }\n\treturn y;\n}\n" % (FADE_TOP.size() - 1)
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 tan_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 hazel_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 blush_col; uniform vec3 mouth_col;
uniform vec3 stubble_col; uniform vec3 beard_col;
uniform vec3 ear_fur_col;
uniform vec3 frame_col; uniform vec3 frame_dark_col;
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
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
// (an integer hash: lattice corners are whole numbers; other callers' fractions are told apart at 1/64)
float h3(vec3 p) { return float(hu(uvec3(ivec3(floor(p * 64.0 + 0.5)))) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

vec3 strand_dir(vec3 pos, vec3 n, float v) {
	vec3 dp1 = dFdx(pos);
	vec3 dp2 = dFdy(pos);
	vec3 t = cross(dp2, n) * dFdx(v) + cross(n, dp1) * dFdy(v);
	float l = length(t);
	return l > 1e-14 ? t / l : unit(cross(n, vec3(1.0, 0.0, 0.0)), vec3(0.0, 1.0, 0.0));
}

// Kajiya-Kay along the strands: a soft band of sheen across them, never a hot spot
float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

// ---- the mouth (sysop_head.gd's curves)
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

vec3 skin_base(vec3 p) { return skin_col * (0.985 + 0.03 * n3(p * 140.0)); }

// ---- the goatee's mask (pan_trickster_head.gd's beard_sd)
float beard_sd(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	float mtop = min(NOSE_Y - 0.0115, lip_top(q.x) + 0.0095);
	float t = clamp((MOUTH_Y - y) / (MOUTH_Y - CHIN_LO), 0.0, 1.0);
	float w = mix(MOUTH_W + 0.0095, 0.014, pw(t, 1.3));
	float sd = min(mtop - y, w - ax);
	float dy = max(y - lip_top(q.x), lip_bot(q.x) - y);
	float dl = max(dy, ax - MOUTH_W);
	sd = min(sd, dl - 0.0016);
	float yy = q.y + DC.y;
	float nz = q.z + DC.z - (-0.006 + 0.012 * (yy - 1.84) / 0.2);
	float dn = length(vec2(q.x, nz / 1.05)) - 0.074;
	sd = min(sd, dn - 0.008);
	sd = min(sd, (0.8 - az) * 0.1);
	return sd;
}

// ---- the shave: a faint shadow just round the beard's edge (the cheeks clean-shaven), lips clear
float stubble(vec3 q) {
	float s = smoothstep(-0.007, 0.0, beard_sd(q)) * 0.55;
	float dy = max(q.y - lip_top(q.x), lip_bot(q.x) - q.y);
	float dl = max(dy, abs(q.x) - MOUTH_W - 0.0006);
	s *= smoothstep(0.0, 0.0018, dl);
	return clamp(s, 0.0, 1.0);
}

// the beard's hair: coarse, clumped, falling down and a little out; ragged at its edge
vec4 beard(vec3 p, vec3 q) {
	float bsd = beard_sd(q);
	float az = at2(abs(q.x), q.z);
	float rag = 0.0048 * (n3(vec3(az * 34.0, q.y * 110.0, 3.0)) - 0.5) + 0.0028 * (n3(p * 1300.0) - 0.5);
	float cov = smoothstep(-0.0008, 0.0008, bsd + rag * 0.45);
	if (cov <= 0.0) { return vec4(0.0); }
	float sa = az * 70.0 + q.y * 30.0 * sign(q.x);
	float wob = 0.35 * n3(vec3(q.y * 160.0, az * 9.0, 1.0));
	float cl = fract(sa + wob);
	float tone = 0.8 + 0.26 * n3(vec3(az * 26.0, q.y * 80.0, 5.0)) + 0.08 * h3(vec3(floor(sa + wob), 5.0, 2.0));
	float fine = n3(vec3(az * 900.0, q.y * 220.0, 7.0));
	float far_b = smoothstep(0.3, 1.0, fwidth(sa));
	tone = mix(tone, 0.92, far_b);
	fine = mix(fine, 0.5, smoothstep(0.3, 1.0, length(fwidth(p)) * 900.0));
	vec3 col = mix(hair_dark_col, beard_col, 0.66 + 0.34 * fine) * tone * (0.95 + 0.05 * sin(cl * 3.1416));
	// coarser and darker in the deep of the chin, lighter where it thins at the cheeks
	col = mix(col, col * 1.12, smoothstep(0.004, 0.0, bsd) * 0.6);
	return vec4(col, cov * (0.75 + 0.25 * smoothstep(0.0, 0.004, bsd)));
}

// ---- the hair: the long top swept back, the taper at the sides and the nape
float top_w(vec3 q, float line) {
	vec3 dn = unit(q / DRV, vec3(0.0, 1.0, 0.0));
	float az = at2(abs(dn.x), dn.z);
	return max(smoothstep(0.4, 0.66, dn.y), smoothstep(0.95, 0.6, az) * smoothstep(line - 0.002, line + 0.009, q.y));
}

// his curls: soft bobbles over the scalp, a fine twist round each; `al` runs round them
vec3 top_hair(vec3 q, out float al, out float fine) {
	vec3 dn = unit(q / DRV, vec3(0.0, 1.0, 0.0));
	float az = at2(dn.x, dn.z);
	float el = asin(clamp(dn.y, -1.0, 1.0));
	vec2 u = vec2(az * cos(el), el) * 17.0;
	u += 0.5 * vec2(n3(vec3(u * 0.5, 1.0)), n3(vec3(u * 0.5, 7.0))) - 0.25;
	// tight curls as soft bobbles (the nearest of jittered points: no rows, no grid), each its own tone, the strands
	// winding round it as a fine twist, dark in the seams between
	vec2 iu = floor(u);
	float f1 = 9.0;
	vec2 best = vec2(0.0);
	vec2 bid = iu;
	for (int yy = -1; yy <= 1; yy++) {
		for (int xx = -1; xx <= 1; xx++) {
			vec2 cc = iu + vec2(float(xx), float(yy));
			vec2 jp = cc + vec2(h3(vec3(cc, 1.0)), h3(vec3(cc, 2.0))) * 0.8 + 0.1;
			float dd = length(u - jp);
			if (dd < f1) { f1 = dd; best = u - jp; bid = cc; }
		}
	}
	float sd = h3(vec3(bid, 3.0));
	float ang = at2(best.y, best.x);
	al = ang;
	float far_c = smoothstep(0.25, 0.8, fwidth(u.x));
	float bob = 1.0 - smoothstep(0.15, 0.62, f1);
	float twist = 0.5 + 0.5 * sin(ang * 3.0 + f1 * 14.0 + sd * 6.2832);
	twist = mix(twist, 0.5, smoothstep(0.2, 0.6, fwidth(f1 * 14.0)));
	float g1 = n3(vec3(u * 9.0, sd * 30.0));
	g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fwidth(u.x * 9.0)));
	float tone = 0.88 + 0.22 * sd;
	bob = mix(bob, 0.55, far_c);
	fine = 0.45 * twist + 0.55 * g1;
	return mix(hair_dark_col, hair_col, 0.3 + 0.45 * bob + 0.2 * twist * bob + 0.15 * g1) * tone;
}

vec3 side_hair(vec3 p, out float fine) {
	float k = 1500.0;
	float sn = n3(vec3(p.x * k, p.y * 380.0, p.z * k));
	sn = mix(sn, 0.5, smoothstep(0.4, 1.2, length(fwidth(p)) * k));
	fine = sn;
	return mix(hair_dark_col, hair_col, 0.35 + 0.5 * sn);
}

float hl_jit(float az) { return 0.0014 * (n3(vec3(az * 26.0, 1.0, 2.0)) - 0.5) + 0.0008 * (n3(vec3(az * 90.0, 5.0, 1.0)) - 0.5); }

// the hair on the scalp (the skin's paint and the shell's, the same): its colour, how much covers, and for the sheen the
// top's weight, the strands' along-coordinate and their fine variation
vec4 scalp(vec3 p, vec3 q, out float wt, out float al, out float fine) {
	float az = at2(abs(q.x), q.z);
	float line = hl_tab(az);
	float top = max(he_tab(az), line + 0.004);
	wt = top_w(q, line);
	float dl = q.y - line - hl_jit(az) + 0.0008 * (n3(p * 2600.0) - 0.5);
	float fw = max(fwidth(dl), 1e-5);
	float hl = smoothstep(-0.0016 - fw, 0.0016 + fw, dl);
	// the taper: the skin showing through low at the sides and the nape, full by FADE_TOP
	float lo_a = 0.9;     // (shaggy: no taper, full down to the line)
	float fade = mix(lo_a, 1.0, smoothstep(line, top, q.y));
	float grain = 0.75 + 0.5 * n3(p * 1600.0);
	float a = clamp(fade * mix(grain, 1.0, fade * fade), 0.0, 1.0);
	a = mix(a, 1.0, wt);
	float f1;
	float f2;
	vec3 t = top_hair(q, al, f1);
	vec3 s = side_hair(p, f2);
	// (curls all over: a little finer and closer where the hair is short at the sides and the nape)
	wt = mix(0.75, 1.0, wt);
	fine = mix(f2, f1, wt);
	vec3 col = mix(s, t, wt);
	// the hair just at the front line a touch lighter and finer (it thins to the skin)
	col = mix(col, col * 1.1, (1.0 - smoothstep(0.0, 0.006, dl)) * 0.5);
	return vec4(col, hl * a);
}

// ---- the eyes: t -1 at the inner corner .. 1 the outer; a level gaze, the upper lid a little hooded by the brow
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0089 * pw(k, 0.62) + 0.0007 * t - 0.0004; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0044 * pw(k, 0.85) + 0.0012 * t + 0.0008; }

vec4 eye(vec2 q, float side, out float wet) {
	wet = 0.0;
	float W = EYE_W;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		vec3 white = vec3(0.977, 0.992, 0.982) * (1.0 - 0.14 * smoothstep(0.4, 1.0, abs(t)));
		white = mix(white, white * vec3(0.72, 0.66, 0.64), smoothstep(-0.0065, 0.0, q.y - up));
		vec2 ic = vec2(0.0004 * side, 0.0008);
		vec2 iq = (q - ic) / vec2(0.0118, 0.0122);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// a goat's golden eye: amber out to a dark rim, bright gold round the pupil, fine streaks; the pupil a level bar
		vec3 iris = mix(eyes_col * 1.15, eyes_col * 0.75, smoothstep(-0.9, 0.9, iq.y) * 0.6);
		float streak = 0.5 + 0.5 * sin(ang * 29.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.82 + 0.3 * streak * smoothstep(0.3, 0.85, r);
		iris = mix(iris, hazel_col, (1.0 - smoothstep(0.25, 0.55, length(iq * vec2(0.7, 1.4)))) * 0.75);
		iris = mix(iris, eyes_ring_col, smoothstep(0.8, 0.98, r));
		float pb = length(vec2(max(abs(iq.x) - 0.4, 0.0), iq.y)) / 0.17;
		iris = mix(iris, vec3(0.02, 0.016, 0.012), 1.0 - smoothstep(0.85, 1.1, pb));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		vec2 g1 = ic + vec2(-0.0032 * side, 0.0035);
		vec2 g2 = ic + vec2(0.0029 * side, -0.003);
		float glint = inside(length(q - g1) - 0.0019);
		glint = max(glint, inside(length(q - g2) - 0.0008) * 0.7);
		col = mix(col, vec3(1.0), glint * in_iris);
		wet = 1.0;
		cov = inside(din);
	}
	// the lash line: a firm dark upper line, thickening to the outer corner; a soft lower one
	float lw = mix(0.0015, 0.0024, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.05, abs(q.x)));
	float low_line = band(q.y - lo + 0.0003, 0.0004) * smoothstep(-0.6, 0.3, t) * (1.0 - smoothstep(W * 0.9, W, abs(q.x))) * 0.5;
	float crease = band(q.y - up - 0.0036 + 0.0014 * t * t, 0.0005) * (1.0 - smoothstep(0.5, 0.95, abs(t + 0.05))) * 0.3;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.5 + 0.05, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.7, 0.6, 0.56), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// a light outdoor tan: a touch more sun across the nose and the cheekbones, the forehead
	float sun = exp(-pw(f.x / 0.07, 2.0) - pw((f.y + 0.012) / 0.03, 2.0)) * 0.7 + exp(-pw(f.x / 0.05, 2.0) - pw((f.y - 0.06) / 0.025, 2.0)) * 0.3;
	c = mix(c, tan_col, sun * 0.22);
	// gentle contour: the sides of the face and the temples turn a little away (no dark bands)
	c *= 1.0 - 0.03 * smoothstep(0.08, 0.115, ax) * smoothstep(0.02, -0.08, f.y);
	c *= 1.0 - 0.035 * smoothstep(0.08, 0.105, ax) * smoothstep(0.02, 0.06, f.y);
	// light on the forehead, the bridge and tip of the nose, the cheekbones
	vec3 glow = c * vec3(1.07, 1.05, 1.03);
	c = mix(c, glow, exp(-pw(f.x / 0.034, 2.0) - pw((f.y - 0.058) / 0.022, 2.0)) * 0.4);
	c = mix(c, glow, exp(-pw(f.x / 0.0048, 2.0) - pw((f.y + 0.006) / 0.026, 2.0)) * 0.55);
	c = mix(c, glow * 1.02, exp(-pw(f.x / 0.006, 2.0) - pw((f.y - NOSE_Y - 0.003) / 0.005, 2.0)) * 0.5);
	// the cheekbones: a soft lit band up and back toward the ear, a very soft shade well under it (not a hollow)
	float cb = f.y + 0.008 - 0.22 * (ax - 0.062);
	c = mix(c, glow * 1.02, exp(-pw((ax - 0.07) / 0.024, 2.0) - pw(cb / 0.009, 2.0)) * 0.5);
	c *= 1.0 - 0.025 * exp(-pw((ax - 0.076) / 0.026, 2.0) - pw((cb + 0.026) / 0.016, 2.0));
	// warmth in the cheeks, the nose's tip, the ears' side (fair skin flushes a little)
	float bl = exp(-pw((ax - 0.056) / 0.022, 2.0) - pw((f.y + 0.026) / 0.018, 2.0));
	c = mix(c, blush_col, bl * 0.1);
	c = mix(c, blush_col, exp(-pw(f.x / 0.007, 2.0) - pw((f.y - NOSE_Y - 0.001) / 0.005, 2.0)) * 0.08);
	// the nose: a shade under its tip, the nostrils, the soft creases round its wings
	c *= 1.0 - 0.06 * exp(-pw(f.x / 0.0095, 2.0) - pw((f.y - NOSE_Y + 0.0104) / 0.0026, 2.0));
	// (light through the tip and its underside: warm, so the shadow under the tip never reads as a dark blob)
	c = mix(c, c * vec3(1.22, 1.08, 1.0), exp(-pw(f.x / 0.009, 2.0) - pw((f.y - NOSE_Y + 0.0055) / 0.0045, 2.0)) * 0.6);
	vec2 nq = vec2(ax, f.y) - vec2(0.0082, NOSE_Y - 0.0074);
	nq = vec2(nq.x * 0.94 + nq.y * 0.34, -nq.x * 0.34 + nq.y * 0.94);
	float nd = length(nq / vec2(0.0036, 0.0016)) - 1.0;
	c = mix(c, c * vec3(0.55, 0.43, 0.4), inside(nd) * 0.5);
	c *= 1.0 - 0.14 * exp(-pw(max(nd, 0.0) / 0.5, 2.0)) * (1.0 - inside(nd));
	float wing = length((vec2(ax, f.y) - vec2(0.013, NOSE_Y - 0.003)) / vec2(0.0066, 0.006));
	c *= 1.0 - 0.12 * exp(-pw((wing - 1.05) / 0.16, 2.0)) * smoothstep(0.014, 0.018, ax) * smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.004, f.y);
	c = mix(c, c * 1.06, exp(-pw((ax - 0.0126) / 0.0035, 2.0) - pw((f.y - NOSE_Y + 0.0005) / 0.003, 2.0)) * 0.5);
	// the bridge's sides: a faint shade where it meets the eye's corner (defines it without a dark spot)
	c *= 1.0 - 0.04 * exp(-pw((ax - 0.012) / 0.005, 2.0) - pw((f.y + 0.006) / 0.016, 2.0));
	// the lids
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.008, 0.0, ly) * step(0.0, ly) * smoothstep(1.25, 0.6, abs(q.x / EYE_W - 0.1));
	c = mix(c, lids_col, shadow * 0.32);
	// under the strong brow: a soft shade over the lid's outer half
	c *= 1.0 - 0.05 * exp(-pw((ax - EYE.x - 0.004) / 0.016, 2.0) - pw((f.y - EYE.y - 0.011) / 0.005, 2.0));
	// the faint crinkles at the eyes' outer corners (three fine lines fanning out)
	vec2 o = vec2(EYE_W + 0.0028, 0.0012);
	float crk = 0.0;
	float d1 = seg_d(q, o + vec2(0.0006, 0.0012), o + vec2(0.0072, 0.0034));
	float d2 = seg_d(q, o + vec2(0.0009, -0.0004), o + vec2(0.0084, -0.0012));
	float d3 = seg_d(q, o + vec2(0.0004, -0.0022), o + vec2(0.0066, -0.0054));
	crk = max(crk, exp(-pw(d1 / 0.0006, 2.0)) * 0.6);
	crk = max(crk, exp(-pw(d2 / 0.00065, 2.0)));
	crk = max(crk, exp(-pw(d3 / 0.0006, 2.0)) * 0.6);
	c = mix(c, c * vec3(0.8, 0.72, 0.68), crk * 0.35);
	// brows: thick, straight and dark brown, low on the brow ridge, drawn as fine hairs; a clean gap between them
	// (his left brow cocked: higher and arched, the trickster's tell)
	float cock = side > 0.0 ? 1.0 : 0.0;
	vec2 bq = vec2(ax - EYE.x + 0.0012, f.y - EYE.y - 0.0212 - 0.0026 * cock);
	float bt = bq.x / 0.0285;
	float arch = (0.0008 + 0.0022 * cock) * exp(-pw((bt - 0.25) / 0.6, 2.0)) - 0.0014 * smoothstep(0.6, 1.1, bt) + (0.0003 - 0.0016 * cock) * bt;
	float by = bq.y - arch;
	float bw = mix(0.0062, 0.0024, smoothstep(-0.1, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.1, -0.6, bt));
	float ang = mix(1.15, -0.06, smoothstep(-0.95, -0.35, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5200.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.6, 2.0, fwidth(hs));
	hairs = mix(hairs, 0.55, far_b);
	float edge = abs(by) / bw + 0.3 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.06, edge)) * smoothstep(-1.1, -0.8, bt + 0.12 * (hairs - 0.5)) * (1.0 - smoothstep(0.92, 1.08, bt));
	brow *= (0.66 + 0.34 * hairs) * mix(0.78, 1.0, smoothstep(-1.0, -0.45, bt));
	vec3 bc = mix(brows_col * 1.7, brows_col, hairs);
	c = mix(c, bc, clamp(brow, 0.0, 1.0) * 0.95);
	// the eyes
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5 && wet > 0.5) { rough = 0.18; spec = 0.3; }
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
	if (lo_l > 0.4 || up_l > 0.4) { rough = 0.34; spec = 0.45; }
	// the upper lip's edge catching the light (a soft ridge, not a line)
	c = mix(c, c * 1.04, exp(-pw((f.y - yu - 0.0007) / 0.0008, 2.0)) * in_m * 0.5);
	// the seam: a fine dark line where the lips meet, deeper toward the corners
	c = mix(c, mouth_col, band(f.y - ml, 0.00032 + 0.0002 * am) * in_m * (0.55 + 0.3 * am));
	float cy = mline(side * MOUTH_W);
	vec2 cq = vec2(ax - MOUTH_W - 0.0002, f.y - cy);
	c = mix(c, mouth_col, exp(-pw(cq.x / 0.0014, 2.0) - pw(cq.y / 0.0011, 2.0)) * 0.55);
	c *= 1.0 - 0.1 * exp(-pw((ax - MOUTH_W - 0.0024) / 0.0026, 2.0) - pw((f.y - cy) / 0.0034, 2.0));
	// his left corner: the grin's small crease curving round beside it, lit on the cheek's side
	vec2 lc = vec2(ax - MOUTH_W - 0.0052 + 60.0 * pw(f.y - cy - 0.0005, 2.0), f.y - cy - 0.0005);
	float lcm = exp(-pw(lc.y / 0.0062, 2.0)) * (f.x > 0.0 ? 1.0 : 0.65);
	c *= 1.0 - 0.15 * exp(-pw(lc.x / 0.001, 2.0)) * lcm;
	c = mix(c, c * 1.05, exp(-pw((lc.x - 0.0025) / 0.002, 2.0)) * lcm);
	// the soft shade under the lower lip
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - lip_bot(0.0) + 0.0035) / 0.0025, 2.0));
	spec = mix(spec, 0.5, exp(-pw((ax - 0.068) / 0.02, 2.0) - pw((f.y + 0.004) / 0.012, 2.0)) * 0.5);
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.5;
	float spec = 0.42;
	vec3 back = skin_col * vec3(0.9, 0.42, 0.3) * 0.28;
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
	vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
	float fuzz = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.5);
	vec3 q = rp - DC;
	bool neck = vcol.a < 0.75;
	float hair_a = 0.0;
	vec3 hair_c = vec3(0.0);
	float shine = 0.0;
	if (part < 1.5) {
		// (the skin, and the hair's shell painted as the skin under it is, so where the two cross nothing changes)
		c = skin_base(rp);
		if (!neck && q.y > -0.18 && q.z > 0.02 && abs(q.x) < 0.14) {
			c = face(c, rp, rough, spec);
		}
		if (vcol.b < 0.5) {
			// a goat's ear: warm and flushed in its bowl, short fur growing in from the rim and over the tip
			vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
			float u = clamp(length(eq) / 0.066, 0.0, 1.0);
			c = mix(c, blush_col, 0.25 * (1.0 - u));
			float fur = smoothstep(0.45, 0.9, u);
			float fs = n3(vec3(rp.x * 900.0, rp.y * 2600.0, rp.z * 900.0));
			fs = mix(fs, 0.5, smoothstep(0.4, 1.2, length(fwidth(rp)) * 1500.0));
			c = mix(c, ear_fur_col * (0.8 + 0.4 * fs), fur * 0.85);
			rough = mix(rough, 0.75, fur);
			spec = mix(spec, 0.2, fur);
			rim = mix(rim, 0.4, fur);
		}
		if (!neck && q.y < -0.1) {
			c *= 1.0 - 0.1 * smoothstep(-0.225, -0.17, q.y) * smoothstep(-0.12, -0.155, q.y) * smoothstep(-0.02, 0.04, q.z);
		}
		// the stubble (on the head and the neck alike: one function of the rest position): a cool shadow in the skin
		// that reads at a distance, fine dark hairs up close
		float st = stubble(q);
		if (st > 0.0) {
			c = mix(c, mix(c * vec3(0.85, 0.85, 0.9), stubble_col, 0.2), st * 0.68);
			float k = 4200.0;
			float dots = smoothstep(0.56, 0.78, n3(rp * k));
			dots = mix(dots, 0.2, smoothstep(0.35, 1.1, length(fwidth(rp)) * k));
			c = mix(c, stubble_col, dots * st * 0.45);
			rough = mix(rough, 0.62, st);
			spec = mix(spec, 0.3, st);
		}
		// the scruffy beard over it (the skin pushed out there by beard_th)
		vec4 bd = beard(rp, q);
		if (bd.a > 0.0) {
			c = mix(c, bd.rgb, bd.a);
			rough = mix(rough, 0.7, bd.a);
			spec = mix(spec, 0.2, bd.a);
			rim = mix(rim, 0.35, bd.a);
		}
	}
	if (part < 1.5 && !neck && q.y > -0.15 && vcol.b > 0.5) {
		// the hair on the skin and the shell over it, painted the same
		float wt;
		float al;
		float fine;
		vec4 h = scalp(rp, q, wt, al, fine);
		if (h.a > 0.0) {
			hair_c = h.rgb;
			hair_a = h.a;
			vec3 t_top = strand_dir(VERTEX, nv, al);
			vec3 t_side = strand_dir(VERTEX, nv, q.y);
			t_side *= sign(dot(t_side, t_top) + 1e-4);
			vec3 tf = unit(mix(t_side, t_top, wt), t_top);
			shine = (kk(tf, nv, vv, lv, -0.05, 120.0) * 0.7 + kk(tf, nv, vv, lv, 0.08, 18.0) * 0.3) * (0.7 + 0.5 * fine) * (0.35 + 0.65 * wt);
		}
	} else if (part > 1.5 && part < 3.5) {
		// the lifted locks and the loose strands: strands along each, every lock its own tone, a darker root where it
		// lies into the hair under it
		float seed = vcol.r;
		bool strand = part > 2.5;
		float along = UV.y;
		float s = UV.x * (strand ? 6.0 : 60.0);
		float wob = 0.12 * sin(along * 5.0 + seed * 9.0);
		float sw = s + wob;
		float s1 = h3(vec3(floor(sw), seed * 23.0, 1.0)) * (0.82 + 0.18 * sin(fract(sw) * 3.1416));
		s1 = mix(s1, 0.5, smoothstep(0.3, 0.9, fwidth(sw)));
		float sw2 = s * 2.3 - wob;
		float s2 = h3(vec3(floor(sw2), seed * 7.0, 4.0));
		s2 = mix(s2, 0.5, smoothstep(0.2, 0.6, fwidth(sw2)));
		float fine = 0.6 * s1 + 0.4 * s2;
		float tone = 0.94 + 0.14 * h3(vec3(seed * 17.0, 3.0, 1.0));
		float up = sin(UV.x * 6.2832);
		float occ = strand ? 1.0 : 0.86 + 0.14 * smoothstep(-0.05, 0.3, up);
		// (the colour of the top's hair where the lock lies, its own strands over it: it reads as part of the hair)
		vec3 under = mix(hair_dark_col, hair_col, 0.8);
		hair_c = under * (0.82 + 0.3 * fine) * tone * occ;
		hair_a = 1.0;
		vec3 tn = strand_dir(VERTEX, nv, along);
		shine = (kk(tn, nv, vv, lv, -0.05, 80.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 20.0) * 0.3) * (0.7 + 0.5 * fine) * occ;
	}
	if (hair_a > 0.0) {
		vec3 hc = hair_c + hair_light_col * (shine * 0.3 + fuzz * 0.08);
		c = mix(c, hc * min(1.0, 0.86 / max(max(hc.r, hc.g), max(hc.b, 1e-3))), hair_a);
		rough = mix(rough, 0.55, hair_a);
		spec = mix(spec, 0.18, hair_a);
		rim = mix(rim, 0.35, hair_a);
		back = mix(back, hair_col * 0.25, hair_a);
	}
	float metal = 0.0;
	if (part > 3.5) {
		// the spectacles: polished gold wire, a little darker where it is worn
		float g = n3(rp * 700.0);
		c = mix(frame_dark_col, frame_col, 0.82 + 0.18 * g);
		rough = 0.24;
		spec = 0.6;
		metal = 0.65;
		rim = 0.0;
		back = vec3(0.0);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	METALLIC = metal;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
