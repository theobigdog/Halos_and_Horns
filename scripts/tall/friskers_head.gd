# Friskers' head (Dec 10; Ted's note: "An animal-keeper/lover Angel named 'Friskers'"): a fresh copy of
# season_summer_head.gd (itself pearly_bouncer_head.gd's, built on amari_head.gd's men's head and passed in review).
# The skull, jaw, soft U chin and ears are kept exactly (an ORIGINAL face, no one's likeness). Friskers' own layer:
#   - a warm, open smile (both corners lifted, a smile crease at each), the crinkled kind eyes of someone who laughs
#     at his animals all day; leaf-green eyes; a few freckles across the nose (he lives outdoors);
#   - a mop of short chestnut curls: the hair's ONE shell (its front edge the smooth HAIRLINE curve, as Summer's) is
#     pushed up into round curls (_curls(): a fixed Fibonacci scatter of lumps over the scalp), its vertex COLOR.r the
#     curl's crest (1) or the crevice between curls (0), so the shader shades every curl round with no extra geometry;
#     smaller and closer at the sides and nape. Shell and skin are painted by one function (scalp()): no seam;
#   - a short, neatly trimmed chestnut beard and moustache, painted (beard(): from the sideburns along the jaw to the
#     chin, the lips left clear), a touch darker than his hair.
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#
#   add(sk, role, palette)   the head, ears, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull()                   head and hair points above y 1.97 in head-bone space (the crown fits to it)
#   surface(dir)             the skin's surface point the way `dir` points from HEAD_C (model space)
#   neck_skin(y)             his neck's (or the torso sheath's) radius at y
#   material(palette)        its shader (one for skin and hair)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns and halos fit the same)
const HEAD_R := Vector3(0.119, 0.17, 0.153)
const DC := HEAD_C
const DR := HEAD_R

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#e7b896",
	"hair": "#7e4d2b", "hair_dark": "#4a2c17", "hair_light": "#d6a473", "hair_tip": "#a9744a", "beard": "#86522d",
	"eyes": "#4e8a2e", "eyes_ring": "#1f3a14",
	"brows": "#5c3218", "lashes": "#2e1a0e", "lids": "#c99272",
	"lips": "#bf7666", "lips_low": "#cc8574", "blush": "#ec9278",
	"mouth": "#5a2018", "freckle": "#b06a44",
}

const P_SKIN := 0.0
const P_HAIR := 1.0

# Where the face's features are (from HEAD_C).
const EYE := Vector2(0.0445, 0.0078)
const EYE_W := 0.0238
const NOSE_Y := -0.036
const MOUTH_Y := -0.0715      # the closed mouth's line at its middle
const MOUTH_W := 0.0300
const GRIN_L := 0.0042        # both corners drawn up: a warm, open smile
const GRIN_R := 0.0038
const CHIN_Y := -0.121
const CHIN_LO := -0.128
const CHIN_TIP := 0.3
const CHIN_FILL := 0.08
const EAR := Vector3(0.111, -0.02, -0.024)
# The skull's changes from Amari's (a bald head shows its whole shape).
const BACK_BULGE := 0.03     # the occiput's fullness (Amari 0.07)
const BACK_SHORT := 0.04     # the back of the head a little shorter
const DOME_LOW := 0.03       # the dome a little lower than Amari's (no hair on it)
const FOREHEAD := 0.0        # the forehead's top (Amari -0.03: sloping back)
const NAPE_IN := 0.3        # the skull's lower back drawn in toward the neck (Amari 0.2)
const NAPE_DROP := 1.0       # how far the skull's base at the back comes down toward the neck

# Model-space rest points.
const ANCHORS := {
	"ear_l": Vector3(0.119, 2.058, -0.01), "ear_r": Vector3(-0.119, 2.058, -0.01),
	"brow": Vector3(0.0, 2.13, 0.172), "chin": Vector3(0.0, 1.969, 0.164),
	"crown": Vector3(0.0, 2.29, 0.0), "nape": Vector3(0.0, 2.0, -0.075),
}

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + his left, +-PI the back), one
# smooth curve (K.curve; the shader's `hairline` is the same sum): a soft rounded line across the forehead, easing down
# over the temples into short sideburns, up round the ears, and a neat nape well above the neck. Rows past +-PI keep
# it smooth across the back.
const HAIRLINE := [[-4.08, -0.042], [-3.1416, -0.048], [-2.6, -0.04], [-2.2, -0.014], [-1.95, 0.016], [-1.75, 0.029],
		[-1.55, 0.022], [-1.4, 0.006], [-1.25, 0.01], [-1.08, 0.03], [-0.85, 0.056], [-0.55, 0.073], [-0.25, 0.08],
		[0.0, 0.082], [0.25, 0.08], [0.55, 0.073], [0.85, 0.056], [1.08, 0.03], [1.25, 0.01], [1.4, 0.006],
		[1.55, 0.022], [1.75, 0.029], [1.95, 0.016], [2.2, -0.014], [2.6, -0.04], [3.1416, -0.048], [4.08, -0.042]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	K.put(sk, "Friskers_Skin", _skin_mesh(), one)
	K.put(sk, "Friskers_Hair", _hair_mesh(), one)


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


# ---------------- the jaw (tall_head_m.gd's mandible: squared, about 116 degrees) ----------------
const JAW_G := Vector2(-0.004, -0.094)
const JAW_MP := 20.0
const JAW_RT := 6.0
const JAW_W := 0.097           # (Amari 0.093: a bouncer's jaw, a little broader)
const POG := Vector2(0.139, -0.113)
const JAW_U := [[-0.04, 1.0], [0.0, 1.0], [0.04, 0.86], [0.08, 0.65], [0.11, 0.49], [0.135, 0.4], [0.17, 0.27]]


static func _jaw_sdf(q: Vector3) -> float:
	var z := q.z
	var y := q.y
	var ax := absf(q.x)
	var mp := deg_to_rad(JAW_MP)
	var rt := deg_to_rad(JAW_RT)
	var d_low := (z - JAW_G.x) * -sin(mp) + (y - JAW_G.y) * -cos(mp)
	var lo := minf(y - POG.y, 0.0)
	var d_front := _smax(z - (POG.x - 11.0 * lo * lo), z - (POG.x + 0.002 - 0.5 * (y - POG.y)), 0.016)
	var zr := JAW_G.x - (y - JAW_G.y) * tan(rt)
	var w := JAW_W * (0.93 + 0.07 * smoothstep(-0.05, -0.095, y)) * lerpf(0.7, 1.0, smoothstep(zr - 0.02, zr + 0.003, z))
	var d_lat := (ax - w * K.curve(JAW_U, z)) * 0.9
	var d := _smax(d_low, d_front, 0.04)
	d = _smax(d, d_lat, 0.02)
	return maxf(maxf(d, y - 0.012), -0.08 - z)


# The head's surface the way `d` points (from HEAD_C): the face with the jaw joined on.
static func _head_r(d: Vector3) -> Vector3:
	var p := _base_r(d)
	p *= 1.0 - (0.06 * smoothstep(-0.088, -0.12, p.y) + 0.14 * smoothstep(-0.105, -0.135, p.y)) * smoothstep(-0.03, 0.03, p.z)
	var t0 := p.length()
	var u := p / t0
	var lo := 0.0
	var hi := 0.3
	for i in 22:
		var mid := (lo + hi) * 0.5
		if _jaw_sdf(u * mid) < 0.0:
			lo = mid
		else:
			hi = mid
	var r := _smax(t0, (lo + hi) * 0.5, 0.04)
	p = u * r
	# the chin: two soft pads either side of the middle, carried only a little forward
	if d.z > 0.2:
		var cy := p.y - CHIN_Y
		var f := smoothstep(0.2, 0.6, d.z)
		p.z += 0.0017 * (g2(p.x - 0.0145, cy, 0.011, 0.011) + g2(p.x + 0.0145, cy, 0.011, 0.011)) * f
		p.z += 0.0018 * g2(p.x, cy - 0.004, 0.02, 0.014) * f
	return p


# The face (everything but the lower jaw) the way `d` points (from HEAD_C).
static func _base_r(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.85 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	# the skull: flatter sides, a full round back of the head, narrowing a little over the temples to the crown
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.06 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.06 * smoothstep(0.0, 0.75, d.y)
	# (bald, the back of his head shows whole: a rounder, shorter back than Amari's, the crown over his ears, not behind)
	p.z *= 1.0 + BACK_BULGE * back * exp(-pow((d.y - 0.12) / 0.45, 2.0)) - BACK_SHORT * back
	p.z *= 1.0 - NAPE_IN * back * smoothstep(-0.15, -0.85, d.y)
	p.z *= 1.0 + FOREHEAD * front * smoothstep(0.3, 0.8, d.y)
	p.y *= 1.0 - 0.055 * smoothstep(0.5, 1.0, d.y) - DOME_LOW * smoothstep(0.25, 1.0, d.y)
	# temples
	p.x *= 1.0 - 0.05 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.3) / 0.22, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: holding its width down to a real angle under each ear, then in to a broad chin
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.3, 1.0, low), 1.6)
	p.x *= 1.0 - 0.45 * nar * (0.45 + 0.55 * front) - 0.04 * pow(low, 3.0) * front
	p.x *= 1.0 - 0.17 * smoothstep(0.02, 0.62, low) * (0.4 + 0.6 * front)
	# the cheeks under the cheekbones: only just leaner (no hollow)
	p.x *= 1.0 - 0.018 * exp(-pow((low - 0.46) / 0.26, 2.0)) * exp(-pow((d.z - 0.45) / 0.5, 2.0))
	p.z *= 1.0 - 0.06 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.42, -0.3, d.z) * (1.0 - 0.5 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	# (at the back the skull's base comes down into the neck rather than standing out over it in a shelf)
	lift_u *= 1.0 - NAPE_DROP * smoothstep(-0.12, -0.7, d.z)
	p.y *= 1.0 - 0.53 * lift_u * smoothstep(-0.2, -0.8, d.y)
	# the angle of the jaw, fuller out under the ear, and its plane carried forward toward the chin
	var jaw := exp(-pow((d.y + 0.7) / 0.2, 2.0)) * exp(-pow((d.z - 0.05) / 0.38, 2.0))
	p.x += 0.012 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	var ridge := exp(-pow((low - 0.76) / 0.12, 2.0)) * smoothstep(-0.25, 0.1, d.z) * (1.0 - smoothstep(0.3, 0.55, d.z))
	p.x += 0.006 * signf(d.x) * ridge * smoothstep(0.25, 0.55, absf(d.x))
	# the chin: broad, a soft U
	var tip := CHIN_TIP * (1.0 - smoothstep(CHIN_LO, CHIN_LO + 0.065, p.y)) * smoothstep(0.2, 0.6, d.z)
	p.x *= 1.0 + tip + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.02, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.045 * smoothstep(0.25, 1.0, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the nose: a straight, slightly lower bridge widening to a broad, rounded tip; full, rounded wings
		var nb := smoothstep(0.03, 0.006, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := smoothstep(0.012, NOSE_Y + 0.004, y)
		z += (0.0036 + 0.0056 * rise) * exp(-pow(x / (0.0085 + 0.004 * rise), 2.0)) * nb
		z += 0.0074 * g2(x, y - NOSE_Y - 0.0015, 0.0112, 0.0084)                                   # the round tip
		z += 0.0044 * (g2(x - 0.0152, y - NOSE_Y + 0.0032, 0.0074, 0.0064) + g2(x + 0.0152, y - NOSE_Y + 0.0032, 0.0074, 0.0064))
		p.x += 0.0016 * signf(x) * g2(ax - 0.017, y - NOSE_Y + 0.003, 0.006, 0.006) * f
		z -= 0.0016 * g2(x, y - NOSE_Y + 0.0108, 0.017, 0.0028)                                      # tucked under it
		# the philtrum
		var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.008, MOUTH_Y + 0.013, y)
		z += 0.0008 * exp(-pow((ax - 0.0042) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
		# the mouth: the teeth's arch carries it forward; closed lips, the lower fuller; a seam where they meet
		z += 0.0075 * g2(x, y + 0.073, 0.033, 0.022)
		z += 0.0085 * g2(x, y + 0.084, 0.032, 0.03)
		var m := clampf(x / MOUTH_W, -1.3, 1.3)
		var ml := mline(x)
		var yu := lip_top(x)
		var hu := maxf((yu - ml) * 0.5, 0.0006)
		z += 0.0028 * exp(-pow((y - ml - hu) / (hu + 0.0016), 2.0)) * exp(-pow(m / 1.02, 8.0))       # upper lip
		var yl := lip_bot(x)
		var hl := maxf((ml - yl) * 0.5, 0.0006)
		z += 0.0046 * exp(-pow((y - ml + hl) / (hl + 0.0018), 2.0)) * exp(-pow(m / 0.98, 8.0))       # lower lip
		z -= 0.0009 * exp(-pow((y - ml) / 0.0009, 2.0)) * exp(-pow(m / 1.05, 8.0))                     # the seam
		var cy := mline(signf(x) * MOUTH_W)
		z -= 0.0014 * g2(ax - MOUTH_W - 0.0008, y - cy, 0.0042, 0.0042)                                # the corners
		z -= 0.0014 * g2(x, y - lip_bot(0.0) + 0.0055, 0.015, 0.0034)                                  # under the lip
		# the grin: his left cheek lifted a little by it, a small crease beside that corner; the right only just
		z += 0.0024 * g2(x - 0.047, y + 0.047, 0.017, 0.015) + 0.0009 * g2(x + 0.047, y + 0.047, 0.017, 0.015)
		var lc := Vector2(x - MOUTH_W - 0.0052 + 60.0 * pow(y - cy - 0.0005, 2.0), y - cy - 0.0005)
		z -= 0.0005 * exp(-pow(lc.x / 0.0016, 2.0)) * exp(-pow(lc.y / 0.0065, 2.0)) * smoothstep(0.0, 0.01, x)
		# the eyes, a little deep-set: a deeper socket under a strong, straight brow ridge
		z -= 0.0086 * g2(ax - EYE.x, y - EYE.y, 0.024, 0.016)
		z += 0.0048 * g2(ax - EYE.x, y - EYE.y, 0.016, 0.0102)
		z += 0.0084 * g2(ax - EYE.x * 0.85, y - EYE.y - 0.029, 0.042, 0.0105)
		z += 0.0038 * g2(x, y - EYE.y - 0.023, 0.017, 0.012)
		z += 0.0010 * g2(ax - EYE.x - 0.002, y - EYE.y + 0.0095, 0.015, 0.004)
		# high cheekbones running back to the temple
		z += 0.0038 * g2(ax - 0.063, y + 0.002, 0.024, 0.013)
		z += 0.0032 * g2(ax - 0.079, y - 0.004, 0.02, 0.01)
		p.x += 0.0048 * signf(x) * g2(ax - 0.077, y - 0.001, 0.026, 0.016)
		# the cheeks under them full and smooth (no hollow, no crease where the cheekbone ends)
		z += 0.0034 * g2(ax - 0.058, y + 0.036, 0.024, 0.024)
		z += 0.0045 * g2(ax - 0.074, y + 0.045, 0.022, 0.03)
		p.z += z * f
	return p


# ---------------- the head: skin, ears, neck ----------------

# His neck is the figure's (M.neck), NECK_GROW thicker above the collar.
const NECK_GROW := 0.0         # (the Bouncer's 0.07; his shirt collar is fitted to the figure's neck)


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
	var ths := _spread(70, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) \
				+ 1.4 * exp(-pow((th - 1.62) / 0.12, 2.0)))
	var phs := _spread(80, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 80:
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
	var base := b.v.size()
	M.neck(b, 2.04, 21, 44)
	# a bouncer's neck: a little thicker from the collar up (round its own middle line, so the Adam's apple keeps its place)
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i]
		var zc := M.neck_zc(p.y)
		var hv := Vector2(p.x, (p.z - zc) / 1.05)
		var k := _neck_grow(p.y) * _flare(p.y, -hv.y / maxf(hv.length(), 1e-6))
		b.v[i] = Vector3(p.x * k, p.y, zc + (p.z - zc) * k)
	_cache["skin"] = M.true_normals(b, b.commit())
	return _cache["skin"]


# An ear: turned out and a little forward, the top leaning back; a rolled rim, a soft bowl, a lobe.
static func _ear(b, s: float) -> void:
	var c := DC + EAR * Vector3(s, 1, 1)
	var out := Vector3(s, 0.0, 0.3).normalized()
	var up := Vector3(0.0, 1.0, -0.22).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 9, 12, func(d: Vector3) -> Vector3:
		var u := d.x * s
		var v := d.y
		var w := d.z
		var lobe := lerpf(0.76, 1.0, smoothstep(-0.9, 0.1, v))
		var rr := v * v + w * w
		var bowl := 0.0056 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0013 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		return out * (u * 0.012 - bowl + rim + 0.003) + up * (v * 0.03) + fwd * (w * 0.0175 * lobe))


# ---------------- the hair ----------------

static func _hairline(p: Vector3) -> float:
	return K.curve(HAIRLINE, atan2(p.x, p.z))


# The shell over the scalp: under the skin below the hairline, crossing it just under the line, thin there, standing a
# short crop's depth off the skull at the sides, lifting over the top with a gentle forward sweep and a few loose
# swells, tapered close at the nape.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.004, line + 0.004, p.y + 0.003)
	var up := smoothstep(0.1, 0.75, d.y)
	var back_low := smoothstep(0.0, -0.6, d.z) * smoothstep(0.35, -0.2, d.y)
	var vol := 0.0032 + 0.0062 * up
	vol += 0.0055 * smoothstep(0.15, 0.7, d.z) * smoothstep(0.25, 0.7, d.y)
	vol += 0.004 * up
	var cf := _curl_field(d)
	vol += cf.x * lerpf(0.55, 1.0, up)
	vol *= 1.0 - 0.6 * back_low
	vol *= lerpf(0.25, 1.0, smoothstep(line, line + 0.02, p.y))
	return p + d * lerpf(-0.006, vol, m)


# The curls: round lumps on a Fibonacci scatter of directions over the scalp (fixed seed: every screen the same),
# bigger over the top, smaller at the sides and nape. -> (height off the cap, crest 0 between curls .. 1 on top of one)
static var _curl_pts := []

static func _curls() -> Array:
	if not _curl_pts.is_empty():
		return _curl_pts
	var rng := RandomNumberGenerator.new()
	rng.seed = 51723
	var n := 190
	for i in n:
		var y := 1.0 - 2.0 * (float(i) + 0.5) / n
		var r := sqrt(maxf(1.0 - y * y, 0.0))
		var a := float(i) * 2.39996 + rng.randf_range(-0.12, 0.12)
		var d := Vector3(r * sin(a), y, r * cos(a)).normalized()
		if d.y < -0.45:
			continue
		var top := smoothstep(-0.2, 0.7, d.y)
		_curl_pts.append([d, lerpf(0.12, 0.2, top) * rng.randf_range(0.75, 1.3), lerpf(0.005, 0.0135, top) * rng.randf_range(0.7, 1.3)])
	return _curl_pts


static func _curl_field(d: Vector3) -> Vector2:
	var h := 0.0
	var crest := 0.0
	for c: Array in _curls():
		var cd: Vector3 = c[0]
		var dt := d.dot(cd)
		if dt < 0.9:
			continue
		var ang := acos(clampf(dt, -1.0, 1.0)) / float(c[1])
		var w := exp(-ang * ang * 1.6)
		h = maxf(h, float(c[2]) * w)
		crest = maxf(crest, w)
	return Vector2(h, crest)


# Where d lies on the curl it is most on: an offset in that curl's own tangent plane, in its radii (for the shader's
# spiral of strands round each curl).
static func _curl_local(d: Vector3) -> Vector2:
	var best := -1.0
	var out := Vector2.ZERO
	for c: Array in _curls():
		var cd: Vector3 = c[0]
		var dt := d.dot(cd)
		if dt < 0.9:
			continue
		var ang := acos(clampf(dt, -1.0, 1.0)) / float(c[1])
		var w := float(c[2]) * exp(-ang * ang * 1.6)
		if w > best:
			best = w
			var t1 := cd.cross(Vector3.UP if absf(cd.y) < 0.95 else Vector3.RIGHT).normalized()
			var t2 := cd.cross(t1)
			var off := d - cd * dt
			out = Vector2(off.dot(t1), off.dot(t2)) / maxf(sin(float(c[1])), 1e-4)
	return out


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HAIR)
	var pts := PackedVector3Array()
	var lat := 28
	var lon := 90
	var rows := []
	var crests := []
	for i in lat + 1:
		rows.append([])
		crests.append([])
	for j in lon:
		var ph := TAU * j / lon
		var dir := Vector3(sin(ph), 0, cos(ph))
		var want := K.curve(HAIRLINE, ph if ph <= PI else ph - TAU) - 0.008
		var lo := -PI * 0.5
		var hi := PI * 0.5
		for k in 24:
			var mid := (lo + hi) * 0.5
			if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < want:
				lo = mid
			else:
				hi = mid
		var e0 := (lo + hi) * 0.5
		for i in lat + 1:
			var v := float(i) / lat
			var e := lerpf(e0, PI * 0.5, pow(v, 1.3))
			var dd := dir * cos(e) + Vector3.UP * sin(e)
			var p: Vector3 = DC + _cap_r(dd)
			rows[i].append(p)
			var lo2 := _curl_local(dd)
			crests[i].append(Color(_curl_field(dd).y, clampf(0.5 + 0.5 * lo2.x, 0.0, 1.0), clampf(0.5 + 0.5 * lo2.y, 0.0, 1.0), 1.0))
			pts.append(p)
	var base: int = b.v.size()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	# (each vertex's COLOR.r: the curl's crest, for the shader's shading of the curls)
	for i in lat + 1:
		for j in lon:
			b.col[base + i * lon + j] = crests[i][j]
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# ---------------- the material ----------------

static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	return K.material("friskers_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var consts := "const vec3 DC = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\nconst vec3 EAR = %s;\n" \
			% [_v3(DC), EYE.x, EYE.y, EYE_W, _v3(DC + EAR)]
	consts += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float CHIN_Y = %.5f;\n" \
			% [NOSE_Y, MOUTH_Y, MOUTH_W, CHIN_Y]
	consts += "const float GRIN_L = %.5f;\nconst float GRIN_R = %.5f;\n" % [GRIN_L, GRIN_R]
	var ha := []
	var hy := []
	for r in HAIRLINE:
		ha.append("%.4f" % r[0])
		hy.append("%.4f" % r[1])
	consts += "const int HL_N = %d;\nconst float HL_A[%d] = float[%d](%s);\nconst float HL_Y[%d] = float[%d](%s);\n" % [HAIRLINE.size(),
			HAIRLINE.size(), HAIRLINE.size(), ", ".join(ha), HAIRLINE.size(), HAIRLINE.size(), ", ".join(hy)]
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 blush_col; uniform vec3 mouth_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col; uniform vec3 hair_tip_col; uniform vec3 freckle_col;
uniform vec3 beard_col;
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

// ---- the mouth (pearly_bouncer_head.gd's curves: rowan_head.gd's closed lips)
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

vec3 skin_base(vec3 p) { return skin_col * (0.975 + 0.04 * n3(p * 140.0)); }

// an integer hash (freckles: a lattice that never crawls)
float ih(ivec3 c) {
	uint h = uint(c.x) * 374761393u + uint(c.y) * 668265263u + uint(c.z) * 2147483647u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h & 65535u) / 65535.0;
}

// The hairline's height at the signed angle az round the head: K.curve over HAIRLINE (cubic Hermite, each row's slope
// from its neighbours), the same smooth curve the hair's shell is built on.
float hairline(float az) {
	int i = 0;
	for (int k = 0; k < HL_N - 2; k++) {
		if (az > HL_A[k + 1]) { i = k + 1; }
	}
	float x0 = HL_A[i];
	float x1 = HL_A[i + 1];
	float v0 = HL_Y[i];
	float v1 = HL_Y[i + 1];
	float h = x1 - x0;
	float m0 = i == 0 ? (v1 - v0) / h : (v1 - HL_Y[max(i - 1, 0)]) / (x1 - HL_A[max(i - 1, 0)]);
	float m1 = i + 2 >= HL_N ? (v1 - v0) / h : (HL_Y[min(i + 2, HL_N - 1)] - v0) / (HL_A[min(i + 2, HL_N - 1)] - x0);
	float t = clamp((az - x0) / h, 0.0, 1.0);
	float t2 = t * t;
	float t3 = t2 * t;
	return (2.0 * t3 - 3.0 * t2 + 1.0) * v0 + (t3 - 2.0 * t2 + t) * h * m0 + (-2.0 * t3 + 3.0 * t2) * v1 + (t3 - t2) * h * m1;
}

// short chestnut curls: each curl (crest 1 on its top, 0 in the crevice between) dark in its crevice, warm on its
// round top, with fine strands swirling round it and a copper sheen where the light tops it (low contrast strands:
// strong lines read as wood grain)
vec3 curlhair(vec3 p, vec3 q, vec4 cv) {
	float crest = cv.r;
	// the curl's own spiral: locks of strands winding round its middle (cv.gb: where on the curl, in its radii)
	vec2 o = cv.gb * 2.0 - 1.0;
	float r = length(o);
	float ang = atan(o.y, o.x);
	float sp = ang * 2.0 + r * 9.0;
	float fsp = fwidth(sp);
	float lock = 0.5 + 0.5 * sin(sp);
	lock = mix(lock, 0.5, smoothstep(0.8, 2.5, fsp));
	float s1 = 1100.0;
	float fw = length(fwidth(p)) * s1;
	float strands = mix(n3(vec3(ang * 40.0 + r * 30.0, r * 12.0, floor(p.y * 400.0))), 0.5, smoothstep(0.35, 1.1, fw));
	float top = smoothstep(-0.02, 0.12, q.y);
	float cr = smoothstep(0.1, 0.95, crest);
	vec3 col = mix(hair_dark_col, hair_col, 0.55 + 0.45 * cr);
	col *= 0.86 + 0.2 * lock * smoothstep(0.1, 0.5, cr);
	col = mix(col, hair_tip_col, top * pow(cr, 2.0) * 0.5 * (0.5 + 0.5 * lock));
	col *= 0.95 + 0.08 * strands;
	col = mix(col, hair_light_col, top * pow(cr, 4.0) * smoothstep(0.6, 0.95, lock) * 0.3);
	return col;
}

// the hair on the scalp (the skin's paint and the shell's, the same): one clean line, a touch darker at its roots
vec4 scalp(vec3 p, vec3 q, vec4 cv) {
	float dl = q.y - hairline(at2(q.x, q.z));
	float fw = max(fwidth(dl), 1e-5);
	float hl = smoothstep(-0.0007 - fw, 0.0009 + fw, dl);
	vec3 hc = curlhair(p, q, cv) * mix(0.8, 1.0, smoothstep(0.0, 0.006, dl));
	return vec4(hc, hl);
}

// his short trimmed beard (q from DC): from the sideburns along the jaw to the chin and up round the mouth into a
// moustache, the lips left clear; soft-edged like a close crop. -> its cover
float beard(vec3 q) {
	float ax = abs(q.x);
	float aaz = abs(at2(q.x, q.z));
	// the cheek line: low by the mouth, rising along the jaw to the sideburns
	float ytop = mix(-0.071, -0.056, smoothstep(0.3, 0.95, aaz));
	ytop = mix(ytop, 0.002, smoothstep(1.0, 1.4, aaz));
	float main_ = smoothstep(0.006, -0.004, q.y - ytop) * (1.0 - smoothstep(1.4, 1.5, aaz));
	// a trim moustache over the upper lip, down round the corners of the mouth into the beard
	float lt = lip_top(q.x);
	float mus = smoothstep(0.0115 - 0.004 * pw(ax / MOUTH_W, 2.0), 0.0085 - 0.004 * pw(ax / MOUTH_W, 2.0), q.y - lt) * (1.0 - smoothstep(MOUTH_W * 1.05, MOUTH_W * 1.35, ax));
	mus = max(mus, smoothstep(MOUTH_W * 0.85, MOUTH_W * 1.0, ax) * (1.0 - smoothstep(MOUTH_W * 1.3, MOUTH_W * 1.5, ax)) * smoothstep(0.008, 0.005, q.y - lt));
	float m = max(main_, mus);
	// the lips, clear (with a little margin), and a clean line under the lower lip each side of a small tuft
	float lips = step(q.y, lip_top(q.x) + 0.0012) * step(lip_bot(q.x) - 0.0016 - 0.0016 * smoothstep(0.004, 0.012, ax), q.y) * (1.0 - smoothstep(MOUTH_W * 1.02, MOUTH_W * 1.12, ax));
	m *= 1.0 - lips;
	// under the jaw it fades out before the neck's front (a neat line)
	m *= smoothstep(-0.152, -0.132, q.y);
	m *= smoothstep(-0.07, -0.02, q.z);
	return m;
}

// ---- the eyes: smiling (the lower lid lifted, the upper a little lowered); t -1 at the inner corner .. 1 the outer
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0092 * pw(k, 0.62) + 0.0006 * t - 0.0004; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.003 * pw(k, 0.9) + 0.0018 * t + 0.0012; }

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
		vec3 white = vec3(0.93, 0.9, 0.86) * (1.0 - 0.16 * smoothstep(0.4, 1.0, abs(t)));
		white = mix(white, white * vec3(0.7, 0.64, 0.62), smoothstep(-0.0065, 0.0, q.y - up));
		vec2 ic = vec2(0.0004 * side, 0.0012);
		vec2 iq = (q - ic) / vec2(0.0112, 0.0116);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		vec3 iris = mix(eyes_col * 1.35, eyes_ring_col, smoothstep(-0.9, 0.9, iq.y) * 0.75);
		float streak = 0.5 + 0.5 * sin(ang * 31.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.8 + 0.32 * streak * smoothstep(0.32, 0.85, r);
		iris = mix(iris, vec3(0.62, 0.38, 0.16), (1.0 - smoothstep(0.32, 0.55, r)) * 0.35);
		iris = mix(iris, eyes_ring_col * 0.6, smoothstep(0.82, 0.98, r));
		iris = mix(iris, vec3(0.02, 0.015, 0.012), 1.0 - smoothstep(0.3, 0.35, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// the catchlights: bright and kind
		vec2 g1 = ic + vec2(-0.0033 * side, 0.0036);
		vec2 g2 = ic + vec2(0.003 * side, -0.003);
		float glint = inside(length(q - g1) - 0.0022);
		glint = max(glint, inside(length(q - g2) - 0.0009) * 0.75);
		col = mix(col, vec3(1.0), glint * in_iris);
		wet = 1.0;
		cov = inside(din);
	}
	// the lash line: a firm dark upper line, thickening to the outer corner; a soft lower one
	float lw = mix(0.0016, 0.0026, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.05, abs(q.x)));
	float low_line = band(q.y - lo + 0.0003, 0.0004) * smoothstep(-0.6, 0.3, t) * (1.0 - smoothstep(W * 0.9, W, abs(q.x))) * 0.6;
	float crease = band(q.y - up - 0.0042 + 0.0014 * t * t, 0.0005) * (1.0 - smoothstep(0.5, 0.95, abs(t + 0.05))) * 0.35;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.5 + 0.04, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.62, 0.52, 0.48), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// contour: the sides of the face, under the cheekbones, the temples
	c *= 1.0 - 0.03 * smoothstep(0.075, 0.11, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.06 * smoothstep(0.078, 0.104, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.012 * exp(-pw((ax - 0.074) / 0.018, 2.0) - pw((f.y + 0.05) / 0.02, 2.0));
	// light on the forehead, the bridge and tip of the nose, the cheekbones (a warm glow on deep skin)
	vec3 glow = c * vec3(1.08, 1.06, 1.02);
	c = mix(c, glow, exp(-pw(f.x / 0.034, 2.0) - pw((f.y - 0.058) / 0.022, 2.0)) * 0.4);
	c = mix(c, glow, exp(-pw(f.x / 0.0055, 2.0) - pw((f.y + 0.008) / 0.024, 2.0)) * 0.5);
	c = mix(c, glow * 1.04, exp(-pw(f.x / 0.007, 2.0) - pw((f.y - NOSE_Y - 0.003) / 0.005, 2.0)) * 0.5);
	// the cheekbones: a lit band running up and back from under the eye toward the ear, a soft shade under it
	float cb = f.y + 0.008 - 0.22 * (ax - 0.062);
	c = mix(c, glow * 1.03, exp(-pw((ax - 0.07) / 0.024, 2.0) - pw(cb / 0.0075, 2.0)) * 0.6);
	c *= 1.0 - 0.02 * exp(-pw((ax - 0.074) / 0.022, 2.0) - pw((cb + 0.02) / 0.01, 2.0));
	// warmth in the cheeks
	float bl = exp(-pw((ax - 0.054) / 0.02, 2.0) - pw((f.y + 0.03) / 0.016, 2.0));
	c = mix(c, blush_col, bl * 0.14);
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
	// the crinkles at the eyes' outer corners (three fine lines fanning out) and the lifted lower lid's crease
	vec2 o = vec2(EYE_W + 0.0028, 0.0014);
	float crk = 0.0;
	float d1 = seg_d(q, o + vec2(0.0006, 0.0012), o + vec2(0.0078, 0.0036));
	float d2 = seg_d(q, o + vec2(0.0009, -0.0004), o + vec2(0.0092, -0.001));
	float d3 = seg_d(q, o + vec2(0.0004, -0.0022), o + vec2(0.0072, -0.0058));
	crk = max(crk, exp(-pw(d1 / 0.0006, 2.0)) * 0.7);
	crk = max(crk, exp(-pw(d2 / 0.00065, 2.0)));
	crk = max(crk, exp(-pw(d3 / 0.0006, 2.0)) * 0.75);
	float under = band(q.y - (lid_lo(lt) - 0.0046 + 0.0018 * lt * lt), 0.00045) * smoothstep(-0.7, -0.2, lt) * (1.0 - smoothstep(0.75, 1.05, lt));
	c = mix(c, c * vec3(0.8, 0.72, 0.68), under * 0.2);
	c = mix(c, c * 1.08, exp(-pw((q.y - lid_lo(lt) + 0.0025) / 0.0018, 2.0)) * smoothstep(-0.8, -0.3, lt) * (1.0 - smoothstep(0.7, 1.0, lt)) * 0.6);
	// brows: full, sun-lightened, with a gentle arch peaking two thirds out, his left a touch higher, drawn
	// as fine hairs
	vec2 bq = vec2(ax - EYE.x + 0.0015, f.y - EYE.y - 0.0212 - (side > 0.0 ? 0.0011 : 0.0));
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
	// each corner: the smile's small crease curving round beside it, lit on the cheek's side
	vec2 lc = vec2(ax - MOUTH_W - 0.0052 + 60.0 * pw(f.y - cy - 0.0005, 2.0), f.y - cy - 0.0005);
	float lcm = exp(-pw(lc.y / 0.0062, 2.0));
	c *= 1.0 - 0.15 * exp(-pw(lc.x / 0.001, 2.0)) * lcm;
	c = mix(c, c * 1.05, exp(-pw((lc.x - 0.0025) / 0.002, 2.0)) * lcm);
	// the soft shade under the lower lip
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - lip_bot(0.0) + 0.0035) / 0.0025, 2.0));
	spec = mix(spec, 0.5, exp(-pw((ax - 0.068) / 0.02, 2.0) - pw((f.y + 0.004) / 0.012, 2.0)) * 0.5);
	// sun: a warm flush over the nose and cheeks, a few faint freckles across them (one per lattice cell at most, off
	// its middle, most missing; faded where they would shimmer)
	float sunz = exp(-pw(f.x / 0.06, 2.0) - pw((f.y + 0.014) / 0.022, 2.0));
	c = mix(c, c * vec3(1.05, 0.94, 0.88), sunz * 0.3);
	{
		vec2 fq = f * 420.0;
		ivec2 ci = ivec2(floor(fq));
		vec2 fl = fract(fq);
		float fr = 0.0;
		for (int dx = -1; dx <= 1; dx++) {
			for (int dy = -1; dy <= 1; dy++) {
				ivec3 cc = ivec3(ci.x + dx, ci.y + dy, 11);
				float h1v = ih(cc);
				vec2 off = vec2(ih(cc + ivec3(0, 0, 7)), ih(cc + ivec3(0, 0, 13))) * 0.7 + 0.15;
				float rr = 0.16 + 0.18 * ih(cc + ivec3(0, 0, 29));
				float d = length(vec2(float(dx), float(dy)) + off - fl) - rr;
				fr = max(fr, step(0.72, h1v) * (1.0 - smoothstep(-0.1, 0.1, d)));
			}
		}
		float fz = exp(-pw(f.x / 0.05, 2.0) - pw((f.y + 0.018) / 0.016, 2.0));
		fz *= 1.0 - inside(max(abs(f.y - EYE.y) - 0.012, abs(ax - EYE.x) - EYE_W * 1.2));
		fr = mix(fr, 0.06, smoothstep(0.25, 0.7, fwidth(fq.x)));
		c = mix(c, freckle_col, fr * fz * 0.22);
	}
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.5;
	float spec = 0.45;
	vec3 back = skin_col * vec3(0.6, 0.36, 0.28) * 0.22;
	float rim = 0.22;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
	vec3 q = rp - DC;
	bool neck = vcol.a < 0.75;
	c = skin_base(rp);
	if (!neck && q.y > -0.18 && q.z > 0.02 && abs(q.x) < 0.14) {
		c = face(c, rp, rough, spec);
	}
	vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
	if (abs(rp.x) > 0.09) {
		float ear = exp(-dot(eq.yz / vec2(0.036, 0.024), eq.yz / vec2(0.036, 0.024)));
		c = mix(c, blush_col, ear * 0.16);
		c *= 1.0 - 0.22 * exp(-dot(eq.yz / vec2(0.014, 0.009), eq.yz / vec2(0.014, 0.009))) * smoothstep(0.11, 0.116, abs(rp.x));
	}
	if (!neck && q.y < -0.1) {
		c *= 1.0 - 0.08 * smoothstep(-0.225, -0.17, q.y) * smoothstep(-0.12, -0.155, q.y) * smoothstep(-0.02, 0.04, q.z);
	}
	// the beard: close-cropped chestnut, fine short hairs, darker at its roots, its edge soft
	if (q.y < 0.02 && q.y > -0.17 && (!neck || q.y > -0.14)) {
		float bm = beard(q);
		if (bm > 0.0) {
			float s1 = 2600.0;
			float fwb = length(fwidth(rp)) * s1;
			float hairs = mix(n3(vec3(rp.x * s1, rp.y * 900.0, rp.z * s1)), 0.5, smoothstep(0.35, 1.1, fwb));
			float tuft = n3(rp * 160.0);
			vec3 bc = mix(beard_col * 0.72, beard_col * 1.12, 0.35 + 0.4 * tuft + 0.25 * hairs);
			float edge = smoothstep(0.0, 1.0, bm);
			c = mix(c, bc, edge * (0.78 + 0.12 * hairs));
			rough = mix(rough, 0.85, edge);
			spec = mix(spec, 0.18, edge);
			back = mix(back, beard_col * 0.15, edge);
		}
	}
	// the hair (skin and shell painted alike, so where the shell crosses the skin there is no seam)
	if (!neck && q.y > -0.12) {
		vec4 h = scalp(rp, q, vcol);
		float fuzz = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.5);
		c = mix(c, h.rgb + hair_light_col * fuzz * 0.12, h.a);
		rough = mix(rough, 0.8, h.a);
		spec = mix(spec, 0.2, h.a);
		rim = mix(rim, 0.4, h.a);
		back = mix(back, hair_col * 0.2, h.a);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""