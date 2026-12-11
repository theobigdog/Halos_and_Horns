# The Alchemist's head (Dec 9, Ted's pick A49 with the A38 face): a copy of season_summer_head.gd (itself
# pearly_bouncer_head.gd's face, which passed review: skull, jaw, soft U chin and the calm closed half-smile kept
# exactly; an ORIGINAL face, no one's likeness). His own layer on top:
#   - fair young skin, no freckles or crow's-feet;
#   - spiky blue hair swept up: ONE surface (Dec 11 rebuild, _hair_mesh): the short crop shell over the scalp (one
#     smooth hairline curve, HAIRLINE, shared by mesh and shader), cropped close at the sides, its spiky locks pulled up
#     out of it over the top, sweeping up and back, tallest over his brow; the crop's blues up to the clear fade's
#     lighter blues at the tips (Ted's #002766 family);
#   - dark round tinted goggles over his eyes: two gold-rimmed eyecups (each cup's back follows his face), a gold
#     bridge, dark blue-black lenses that catch the sky, a dark leather strap round his head over the hair.
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#
#   add(sk, role, palette)   the head, ears, neck, hair and goggles on the skeleton (palette overrides PALETTE keys)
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
	"skin": "#efc6a8",
	"hair": "#2f5da9", "hair_dark": "#0e408f", "hair_light": "#bed7fe", "hair_tip": "#6f99dc",
	"eyes": "#2f5da9", "eyes_ring": "#0e2a5a",
	"brows": "#1c3f7e", "lashes": "#1a2234", "lids": "#d2a08a",
	"lips": "#d49a8c", "lips_low": "#daa394", "blush": "#ee9a86",
	"mouth": "#5a2018", "freckle": "#b06a44",
	"lens": "#0b1426", "lens_hi": "#6f99dc", "gold": "#d4a83c", "gold_dark": "#7a5418", "gold_hi": "#fff1c0",
	"strap": "#2a2018",
}

const P_SKIN := 0.0
const P_HAIR := 1.0
const P_SPIKE := 2.0          # the hair (_hair_mesh): COLOR.r 0 the shell .. 1 a lock's tip, COLOR.g its crease shade
const P_LENS := 20.0
const P_GOLD := 21.0
const P_STRAP := 22.0

# Where the face's features are (from HEAD_C).
const EYE := Vector2(0.0445, 0.0078)
const EYE_W := 0.0238
const NOSE_Y := -0.036
const MOUTH_Y := -0.0715      # the closed mouth's line at its middle
const MOUTH_W := 0.0300
const GRIN_L := 0.0040        # his left corner drawn up by this
const GRIN_R := 0.0004        # his right, barely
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
		[-1.55, 0.022], [-1.4, -0.008], [-1.25, -0.002], [-1.08, 0.016], [-0.85, 0.046], [-0.55, 0.068], [-0.25, 0.078],
		[0.0, 0.08], [0.25, 0.078], [0.55, 0.068], [0.85, 0.046], [1.08, 0.016], [1.25, -0.002], [1.4, -0.008],
		[1.55, 0.022], [1.75, 0.029], [1.95, 0.016], [2.2, -0.014], [2.6, -0.04], [3.1416, -0.048], [4.08, -0.042]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	K.put(sk, "Alchemist_Skin", _skin_mesh(), one)
	K.put(sk, "Alchemist_Hair", _hair_mesh(), one)
	K.put(sk, "Alchemist_Goggles", _goggles_mesh(), one)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	_hair_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for k in ["skin_pts", "hair_pts", "spike_pts"]:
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
	p.x *= 1.0 + 0.014 * exp(-pow((low - 0.46) / 0.26, 2.0)) * exp(-pow((d.z - 0.45) / 0.5, 2.0))
	p.z *= 1.0 - 0.06 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.42, -0.3, d.z) * (1.0 - 0.5 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	# (at the back the skull's base comes down into the neck rather than standing out over it in a shelf)
	lift_u *= 1.0 - NAPE_DROP * smoothstep(-0.12, -0.7, d.z)
	p.y *= 1.0 - 0.53 * lift_u * smoothstep(-0.2, -0.8, d.y)
	# the angle of the jaw, fuller out under the ear, and its plane carried forward toward the chin
	var jaw := exp(-pow((d.y + 0.7) / 0.2, 2.0)) * exp(-pow((d.z - 0.05) / 0.38, 2.0))
	p.x += 0.008 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	var ridge := exp(-pow((low - 0.76) / 0.12, 2.0)) * smoothstep(-0.25, 0.1, d.z) * (1.0 - smoothstep(0.3, 0.55, d.z))
	p.x += 0.003 * signf(d.x) * ridge * smoothstep(0.25, 0.55, absf(d.x))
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
		z -= 0.0001 * exp(-pow(lc.x / 0.0016, 2.0)) * exp(-pow(lc.y / 0.0065, 2.0)) * smoothstep(0.0, 0.01, x)
		# the eyes, a little deep-set: a deeper socket under a strong, straight brow ridge
		z -= 0.0072 * g2(ax - EYE.x, y - EYE.y, 0.024, 0.016)
		z += 0.0048 * g2(ax - EYE.x, y - EYE.y, 0.016, 0.0102)
		z += 0.0062 * g2(ax - EYE.x * 0.85, y - EYE.y - 0.029, 0.042, 0.0105)
		z += 0.0038 * g2(x, y - EYE.y - 0.023, 0.017, 0.012)
		z += 0.0010 * g2(ax - EYE.x - 0.002, y - EYE.y + 0.0095, 0.015, 0.004)
		# high cheekbones running back to the temple
		z += 0.0028 * g2(ax - 0.063, y + 0.002, 0.024, 0.016)
		z += 0.0032 * g2(ax - 0.079, y - 0.004, 0.02, 0.01)
		p.x += 0.0048 * signf(x) * g2(ax - 0.077, y - 0.001, 0.026, 0.016)
		# the cheeks under them full and smooth (no hollow, no crease where the cheekbone ends)
		z += 0.0058 * g2(ax - 0.058, y + 0.034, 0.026, 0.026)
		z += 0.0062 * g2(ax - 0.074, y + 0.042, 0.024, 0.032)
		p.z += z * f
	return p


# ---------------- the head: skin, ears, neck ----------------

# His neck is the figure's (M.neck), NECK_GROW thicker above the collar.
const NECK_GROW := 0.0         # (the Bouncer's 0.07; Summer's collar is fitted to the figure's neck)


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
	var ths := _spread(54, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) \
				+ 1.4 * exp(-pow((th - 1.62) / 0.12, 2.0)))
	var phs := _spread(62, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 62:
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
	M.neck(b, 2.04, 21, 36)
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
	var vol := 0.0055 + 0.0055 * up
	vol += 0.0055 * smoothstep(0.15, 0.7, d.z) * smoothstep(0.25, 0.7, d.y)
	vol += (0.0013 * sin(d.x * 23.0 + d.z * 11.0 + 0.6) * sin(d.z * 17.0 - d.y * 7.0) + 0.0008 * sin(d.x * 41.0 - d.z * 29.0)) * up
	vol *= 1.0 - 0.7 * back_low
	vol *= lerpf(0.2, 1.0, smoothstep(line, line + 0.025, p.y))
	return p + d * lerpf(-0.006, vol, m)


# (Dec 11, Ted: "his spikey hair looks more like he had plastic surgery to install them, rather than being hair".)
# The hair is ONE surface: the shell over his skull (the crop's _cap_r, a little fuller over the top) with his spiky locks
# pulled up out of it, not stuck into it. Each lock gathers its hair from a wide, flat foot streaming up from in front of
# it (the hair combed up into it), narrows with hollow flanks to a point, swept up and back and curling back a little at
# the tip; where locks meet, their feet merge. The grid runs round his ear-to-ear axis (its poles at his ears, under the
# skin: no pole over the top), finest over the crest, and each lock's tip is a grid point, so every lock comes to a point.
# Below the hairline the shell sinks under the skin as the crop's did. COLOR.r how far up a lock (0 the shell .. 1 its
# tip), COLOR.g the shade in the creases at the locks' feet; UV.x across the lock (m, from its middle, offset per lock),
# UV.y up it (m).
const HAIR_NL := 56
const HAIR_NP := 84
const HAIR_P0 := -0.5
const HAIR_P1 := PI + 0.75
const HAIR_CURL := Vector3(0.0, -0.25, -1.0)


static func _hair_dir(i: int, j: int) -> Vector3:
	var u := float(i) / HAIR_NL * 2.0 - 1.0
	var lam := PI * 0.5 * (0.55 * u + 0.45 * u * u * u)
	var ph := lerpf(HAIR_P0, HAIR_P1, float(j) / HAIR_NP)
	return Vector3(sin(lam), cos(lam) * sin(ph), cos(lam) * cos(ph))


static func _hair_base(d: Vector3) -> Vector3:
	return DC + _cap_r(d) + d * 0.006 * smoothstep(0.35, 0.8, d.y)


# The locks, front to back in rows: [grid i, grid j, sweep, length, half width across, foot reach in front, behind].
static func _locks() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 90417
	var rows_n := [5, 6, 6, 6, 5, 4]
	for r in rows_n.size():
		var v := float(r) / (rows_n.size() - 1)
		var cnt: int = rows_n[r]
		for c in cnt:
			var u := (float(c) + 0.5) / cnt * 2.0 - 1.0
			u *= lerpf(0.86, 0.7, v)
			u += rng.randf_range(-0.05, 0.05)
			var dz := lerpf(0.55, -0.7, v) + rng.randf_range(-0.04, 0.04)
			var dir := Vector3(u * 0.7, lerpf(0.62, 0.6, v) + 0.25 * (1.0 - absf(u)), dz).normalized()
			var mid := 1.0 - absf(u)
			var target := asin(dir.x) / (PI * 0.5)
			var uu := target
			for k in 10:
				uu -= (0.55 * uu + 0.45 * uu * uu * uu - target) / (0.55 + 1.35 * uu * uu)
			var gi := clampi(roundi((uu + 1.0) * 0.5 * HAIR_NL), 1, HAIR_NL - 1)
			var gj := clampi(roundi((atan2(dir.y, dir.z) - HAIR_P0) / (HAIR_P1 - HAIR_P0) * HAIR_NP), 1, HAIR_NP - 1)
			var L := (0.05 + 0.045 * pow(mid, 1.2)) * lerpf(1.15, 0.78, v) * rng.randf_range(0.88, 1.1)
			var sweep := Vector3(u * 0.45, 1.0, lerpf(-0.3, -1.25, v)).normalized()
			var wa := (0.017 + 0.006 * mid) * rng.randf_range(0.9, 1.1)
			out.append([gi, gj, sweep, L, wa, wa * 2.3, wa * 1.2])
	return out


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 1, 1, 1), P_SPIKE)
	# the shell's points
	var bp := []
	for i in HAIR_NL + 1:
		var row := []
		for j in HAIR_NP + 1:
			row.append(_hair_base(_hair_dir(i, j)))
		bp.append(row)
	# each lock's foot: its root, the shell's normal there, along its sweep, across it
	var locks := _locks()
	var lk := []
	for l in locks:
		var gi: int = l[0]
		var gj: int = l[1]
		var r: Vector3 = bp[gi][gj]
		var n := ((bp[gi + 1][gj] as Vector3) - (bp[gi - 1][gj] as Vector3)).cross((bp[gi][gj + 1] as Vector3) - (bp[gi][gj - 1] as Vector3)).normalized()
		if n.dot(r - DC) < 0.0:
			n = -n
		var sw: Vector3 = l[2]
		var t := (sw - n * sw.dot(n)).normalized()
		lk.append([r, t, n.cross(t).normalized()])
	var curl := HAIR_CURL.normalized()
	var deep := []   # (a point well under the skin: quads with all four corners so are left out, unseen)
	var pts := PackedVector3Array()
	var idx := []
	for i in HAIR_NL + 1:
		var row := []
		for j in HAIR_NP + 1:
			var p: Vector3 = bp[i][j]
			var q := p - DC
			var up := smoothstep(0.0, 0.025, q.y - _hairline(q))
			deep.append(q.y < _hairline(q) - 0.01)
			var acc := Vector3.ZERO
			var wsum := 0.0
			var cover := 0.0
			var best := -1
			var best_h := 0.0
			var best_x := 0.0
			for k in locks.size():
				var dv: Vector3 = p - (lk[k][0] as Vector3)
				var along: float = dv.dot(lk[k][1])
				var across: float = dv.dot(lk[k][2])
				var wa: float = locks[k][4]
				var wl: float = locks[k][5] if along < 0.0 else locks[k][6]
				var f := 1.0 - sqrt(pow(across / wa, 2.0) + pow(along / wl, 2.0))
				if f <= 0.0:
					continue
				var L: float = locks[k][3]
				var h := L * f * f
				var w := h * h + 1e-9
				acc += ((locks[k][2] as Vector3) * h + curl * (h * h / L) * 0.3) * w
				wsum += w
				cover += f
				if h / L > best_h:
					best_h = h / L
					best = k
					best_x = across
			var pp := p
			if wsum > 0.0:
				pp += acc / wsum * up
			var tl := best_h * up
			var shade := 1.0 - 0.3 * clampf(cover * 1.5, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.45, tl)) * up
			b.paint(Color(tl, shade, 1, 1), P_SPIKE)
			var uvx := best_x + 0.37 * best if best >= 0 else 0.0
			var uvy := best_h * float(locks[best][3]) if best >= 0 else 0.0
			row.append(b.add(pp, Vector2(uvx, uvy)))
			pts.append(pp)
		idx.append(row)
	# triangles wound as the grid runs (the shell's outward side out), so a lock's overhanging underside still faces out
	var a0: Vector3 = bp[HAIR_NL / 2][HAIR_NP / 2]
	var sgn := signf(((bp[HAIR_NL / 2 + 1][HAIR_NP / 2] as Vector3) - a0).cross((bp[HAIR_NL / 2][HAIR_NP / 2 + 1] as Vector3) - a0).dot(a0 - DC))
	for i in HAIR_NL:
		for j in HAIR_NP:
			if deep[i * (HAIR_NP + 1) + j] and deep[(i + 1) * (HAIR_NP + 1) + j] and deep[(i + 1) * (HAIR_NP + 1) + j + 1] \
					and deep[i * (HAIR_NP + 1) + j + 1]:
				continue
			var ia: int = idx[i][j]
			var ib: int = idx[i + 1][j]
			var ic: int = idx[i + 1][j + 1]
			var id: int = idx[i][j + 1]
			for tr in [[ia, ib, ic], [ia, ic, id]]:
				var o: Vector3 = (b.v[tr[1]] - b.v[tr[0]]).cross(b.v[tr[2]] - b.v[tr[0]]) * sgn
				if o.length_squared() < 1e-14:
					continue
				b.tri(tr[0], tr[1], tr[2], o)
	_cache["hair_pts"] = pts
	_cache["spike_pts"] = PackedVector3Array()
	_cache["hair"] = b.commit()
	return _cache["hair"]


# ---------------- the goggles ----------------
# Two round eyecups over his eyes: each a gold cup whose back follows his face (a few millimetres off it all round) and
# whose front holds a slightly domed dark lens, turned a little out to follow the face round; a gold bridge over his
# nose; a leather strap from each cup's outer side round his head (above his ears, rising toward the back, over the
# crop). All on the head bone.
const LENS_R := 0.0235
const CUP_SEGS := 28


# The face's depth (z from DC) at (x, y) from DC: the skin's point found by walking the direction until it lands there.
static func face_z(x: float, y: float) -> float:
	var d := Vector3(x, y, 0.12).normalized()
	for it in 24:
		var p := _head_r(d)
		var r := p.length()
		d = (d + Vector3(x - p.x, y - p.y, 0.0) / r).normalized()
	return _head_r(d).z


# The head's (or the crop's, whichever is outside) horizontal distance from DC's axis at azimuth az, height y (from DC).
static func _rh(az: float, y: float) -> float:
	var dir := Vector3(sin(az), 0.0, cos(az))
	var out := 0.0
	for k in 2:
		var lo := -1.2
		var hi := 1.2
		for i in 22:
			var mid := (lo + hi) * 0.5
			var dd := dir * cos(mid) + Vector3.UP * sin(mid)
			var p := _head_r(dd) if k == 0 else _cap_r(dd)
			if p.y < y:
				lo = mid
			else:
				hi = mid
		var e := (lo + hi) * 0.5
		var de := dir * cos(e) + Vector3.UP * sin(e)
		var q := _head_r(de) if k == 0 else _cap_r(de)
		out = maxf(out, Vector2(q.x, q.z).length())
	return out


# A cup's frame: [lens centre, its normal, its two in-plane axes] (model space), side +1 his left.
static func _cup_frame(side: float) -> Array:
	var key := "cup_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var cx := EYE.x * side
	var cy := EYE.y + 0.001
	var zmax := -INF
	for j in 16:
		var a := TAU * j / 16.0
		zmax = maxf(zmax, face_z(cx + cos(a) * LENS_R * 1.15, cy + sin(a) * LENS_R * 1.15))
	var n := Vector3(0.28 * side, 0.04, 1.0).normalized()
	var c := DC + Vector3(cx, cy, zmax + 0.0085)
	var ua := Vector3.UP.cross(n).normalized()
	var va := n.cross(ua).normalized()
	_cache[key] = [c, n, ua, va]
	return _cache[key]


static func _goggles_mesh() -> ArrayMesh:
	if _cache.has("goggles"):
		return _cache["goggles"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var inner := {}
	var outer := {}
	for side: float in [-1.0, 1.0]:
		var f := _cup_frame(side)
		var c: Vector3 = f[0]
		var n: Vector3 = f[1]
		var ua: Vector3 = f[2]
		var va: Vector3 = f[3]
		# ---- the cup: from a soft pad on his face out to the lens's rim, a little fuller in the middle
		var rings := []
		var ks := [0.0, 0.3, 0.7, 1.0]
		var bulge := [0.0, 0.0022, 0.0018, 0.0]
		var fronts := []
		var backs := []
		for j in CUP_SEGS:
			var a := TAU * j / CUP_SEGS
			var front := c + (ua * cos(a) + va * sin(a)) * (LENS_R + 0.0018)
			var rim := front - DC
			fronts.append(front)
			backs.append(DC + Vector3(rim.x, rim.y, face_z(rim.x, rim.y) + 0.0022))
		for k in ks.size():
			var ring := []
			for j in CUP_SEGS:
				var a := TAU * j / CUP_SEGS
				var dirp := ua * cos(a) + va * sin(a)
				ring.append((backs[j] as Vector3).lerp(fronts[j], float(ks[k])) + dirp * float(bulge[k]))
			rings.append(ring)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.tube(rings, false)
		# ---- the rim: a rolled gold bead round the lens
		var bead := []
		for j in CUP_SEGS + 1:
			var a := TAU * float(j % CUP_SEGS) / CUP_SEGS
			bead.append(c + (ua * cos(a) + va * sin(a)) * (LENS_R + 0.0012) + n * 0.0004)
		b.group()
		b.round_tube(bead, n, 6, func(_t: float) -> float: return 0.0024, false)
		# ---- the lens: a shallow dome just inside the rim (UV: the disc's own coordinates, -1..1)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_LENS)
		var base: int = b.v.size()
		for k in 5:
			var rr := float(k) / 4.0
			for j in CUP_SEGS:
				var a := TAU * j / CUP_SEGS
				b.add(c + (ua * cos(a) + va * sin(a)) * LENS_R * rr + n * (0.0026 * (1.0 - rr * rr) - 0.0004), Vector2(cos(a) * rr, sin(a) * rr))
		for k in 4:
			for j in CUP_SEGS:
				var j2 := (j + 1) % CUP_SEGS
				b.tri(base + k * CUP_SEGS + j, base + k * CUP_SEGS + j2, base + (k + 1) * CUP_SEGS + j2, n)
				b.tri(base + k * CUP_SEGS + j, base + (k + 1) * CUP_SEGS + j2, base + (k + 1) * CUP_SEGS + j, n)
		inner[side] = c - ua * side * (LENS_R + 0.0025)
		outer[side] = [c + ua * side * (LENS_R + 0.0035), n]
	# ---- the bridge: a gold arch over his nose from cup to cup
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var nb := DC + Vector3(0.0, EYE.y + 0.006, face_z(0.0, EYE.y + 0.006) + 0.0045)
	var il: Vector3 = inner[1.0]
	var ir: Vector3 = inner[-1.0]
	var bridge := K.spline([il, il.lerp(nb, 0.6) + Vector3(0, 0.002, 0.001), nb, ir.lerp(nb, 0.6) + Vector3(0, 0.002, 0.001), ir], 12)
	b.group()
	b.round_tube(bridge, Vector3.UP, 6, func(t: float) -> float: return 0.0019 + 0.0004 * cos(t * TAU))
	# ---- the strap: from his left cup's outer side round the back of his head to his right cup, above his ears
	b.paint(Color(1, 1, 1, 1), P_STRAP)
	var path := []
	var o0: Vector3 = outer[1.0][0]
	var az0 := atan2(o0.x - DC.x, o0.z - DC.z) + 0.12
	var y0 := o0.y - DC.y
	var steps := 40
	for i in steps + 1:
		var t := float(i) / steps
		var az := az0 + (TAU - 2.0 * az0) * t
		var back := 0.5 - 0.5 * cos(t * TAU)
		var y := y0 + 0.026 * smoothstep(0.0, 0.16, minf(t, 1.0 - t)) + 0.016 * back
		var r := _rh(az, y) + 0.0035
		path.append(DC + Vector3(sin(az) * r, y, cos(az) * r))
	path.insert(0, (outer[1.0][0] as Vector3) - (outer[1.0][1] as Vector3) * 0.004)
	path.append((outer[-1.0][0] as Vector3) - (outer[-1.0][1] as Vector3) * 0.004)
	var sm := K.spline(path, steps)
	b.group()
	b.sweep(sm, Vector3.UP, 8, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 8.0
		var cx := cos(a)
		var sy := sin(a)
		return Vector2(signf(cx) * pow(absf(cx), 0.5) * 0.0017, signf(sy) * pow(absf(sy), 0.4) * 0.0068), false)
	# a small gold buckle on the strap at the back of his head
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var bk: Vector3 = sm[sm.size() / 2]
	var bo := Vector3(bk.x - DC.x, 0.0, bk.z - DC.z).normalized()
	var bx := Vector3.UP.cross(bo).normalized()
	var frame := []
	for i in 17:
		var a := TAU * float(i % 16) / 16.0
		frame.append(bk + bo * 0.0025 + bx * cos(a) * 0.012 + Vector3.UP * sin(a) * 0.0095)
	b.group()
	b.round_tube(frame, bo, 5, func(_t: float) -> float: return 0.0014, false)
	_cache["goggles"] = b.commit()
	return _cache["goggles"]


# ---------------- the material ----------------

# The hair, goggles and strap colours go in undone (a Color reaches a vec3 uniform darker: linear_to_srgb() undoes that,
# so the shader's pow 2.2 gets them as written). The skin and the face's own tones go in as every other head's do, so a
# Wardrobe skin looks the same on him as on anyone.
const AS_WRITTEN := ["hair", "hair_dark", "hair_light", "hair_tip", "lens", "lens_hi", "gold", "gold_dark", "gold_hi", "strap"]


static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb() if k in AS_WRITTEN else Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k]).linear_to_srgb() if k in AS_WRITTEN else Color(palette[k])
	return K.material("alchemist_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
uniform vec3 lens_col; uniform vec3 lens_hi_col; uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 strap_col;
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

// short sun-bleached hair: fine strands swept forward and out from the crown in soft clumps; honey at the roots, straw
// over the top where the sun reaches (low contrast: strong strand lines read as wood grain)
vec3 sunhair(vec3 p, vec3 q) {
	vec3 n = unit(q, vec3(0.0, 1.0, 0.0));
	vec3 t = q - vec3(0.0, 0.17, -0.05);
	t = unit(t - n * dot(t, n), vec3(0.0, 0.0, 1.0));
	vec3 b = cross(n, t);
	float along = dot(p, t);
	float across = dot(p, b);
	float s1 = 1000.0;
	float fw = length(fwidth(p)) * s1;
	float strands = mix(n3(vec3(across * s1, along * 60.0, 3.0)), 0.5, smoothstep(0.35, 1.1, fw));
	float clump = 0.85 * n3(vec3(across * 70.0, along * 14.0, 9.0)) + 0.15 * n3(vec3(across * 120.0, along * 22.0, 4.0));
	float top = smoothstep(0.0, 0.12, q.y) * smoothstep(-0.12, 0.05, q.z);
	vec3 col = mix(hair_dark_col, hair_col, 0.78 + 0.18 * clump);
	col = mix(col, hair_tip_col, top * (0.3 + 0.45 * clump));
	col *= 0.95 + 0.08 * strands;
	col = mix(col, hair_light_col, top * smoothstep(0.65, 0.92, strands) * 0.3);
	return col;
}

// the hair on the scalp (the skin's paint and the shell's, the same): one clean line, a touch darker at its roots
vec4 scalp(vec3 p, vec3 q) {
	float dl = q.y - hairline(at2(q.x, q.z));
	float fw = max(fwidth(dl), 1e-5);
	// (the edge broken by the strands: short hairs reaching a little past the line)
	float frg = n3(vec3(at2(q.x, q.z) * 260.0, q.y * 40.0, 5.0));
	dl += 0.0016 * (frg - 0.5) * (1.0 - smoothstep(0.3, 1.0, fw * 600.0));
	float hl = smoothstep(-0.0007 - fw, 0.0009 + fw, dl);
	vec3 hc = sunhair(p, q) * mix(0.88, 1.0, smoothstep(0.0, 0.006, dl));
	return vec4(hc, hl);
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
	c *= 1.0 - 0.012 * smoothstep(0.075, 0.11, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.03 * smoothstep(0.078, 0.104, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.0 * exp(-pw((ax - 0.074) / 0.018, 2.0) - pw((f.y + 0.05) / 0.02, 2.0));
	// light on the forehead, the bridge and tip of the nose, the cheekbones (a warm glow on deep skin)
	vec3 glow = c * vec3(1.08, 1.06, 1.02);
	c = mix(c, glow, exp(-pw(f.x / 0.034, 2.0) - pw((f.y - 0.058) / 0.022, 2.0)) * 0.4);
	c = mix(c, glow, exp(-pw(f.x / 0.0055, 2.0) - pw((f.y + 0.008) / 0.024, 2.0)) * 0.5);
	c = mix(c, glow * 1.04, exp(-pw(f.x / 0.007, 2.0) - pw((f.y - NOSE_Y - 0.003) / 0.005, 2.0)) * 0.5);
	// the cheekbones: a lit band running up and back from under the eye toward the ear, a soft shade under it
	float cb = f.y + 0.008 - 0.22 * (ax - 0.062);
	c = mix(c, glow * 1.02, exp(-pw((ax - 0.07) / 0.03, 2.0) - pw(cb / 0.012, 2.0)) * 0.3);
	// (no shade under the cheekbones: he is young, his cheeks full)
	// warmth in the cheeks
	float bl = exp(-pw((ax - 0.054) / 0.02, 2.0) - pw((f.y + 0.03) / 0.016, 2.0));
	c = mix(c, blush_col, bl * 0.2);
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
	c *= 1.0 - 0.0 * exp(-pw(s / 0.0022, 2.0)) * wy;   // (none: he is young)
	c = mix(c, c * 1.02, exp(-pw((s - 0.006) / 0.0045, 2.0)) * wy * 0.0);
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
	// his left corner: the half-smile's small crease curving round beside it, lit on the cheek's side
	vec2 lc = vec2(f.x - MOUTH_W - 0.0052 + 60.0 * pw(f.y - cy - 0.0005, 2.0), f.y - cy - 0.0005);
	float lcm = exp(-pw(lc.y / 0.0062, 2.0)) * step(0.0, f.x);
	c *= 1.0 - 0.04 * exp(-pw(lc.x / 0.001, 2.0)) * lcm;
	c = mix(c, c * 1.05, exp(-pw((lc.x - 0.0025) / 0.002, 2.0)) * lcm);
	// the soft shade under the lower lip
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - lip_bot(0.0) + 0.0035) / 0.0025, 2.0));
	spec = mix(spec, 0.5, exp(-pw((ax - 0.068) / 0.02, 2.0) - pw((f.y + 0.004) / 0.012, 2.0)) * 0.5);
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
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-vv, nv), 0.0)).xyz;
	float sky = smoothstep(-0.25, 0.85, rv.y);
	float fres = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 3.0);
	if (part > 19.5) {
		vec3 emit = vec3(0.0);
		float metal = 0.0;
		if (part < 20.5) {
			// the lenses: dark blue-black tinted glass with the sky in it, a curved streak of light across the top and
			// a small glint below
			vec2 lu = UV;
			float r = length(lu);
			c = mix(lens_col, lens_hi_col * 0.55, sky * 0.32 + fres * 0.5);
			float streak = exp(-pw((r - 0.62) / 0.09, 2.0)) * smoothstep(0.15, 0.55, lu.y - 0.35 * lu.x) * 0.55;
			float dot_ = exp(-pw(length(lu - vec2(0.3, -0.42)) / 0.1, 2.0)) * 0.5;
			c = mix(c, vec3(0.92, 0.95, 1.0), clamp(streak + dot_, 0.0, 1.0));
			c *= 1.0 - 0.35 * smoothstep(0.75, 1.0, r);
			rough = 0.06;
			spec = 0.85;
			rim = 0.0;
			back = vec3(0.0);
		} else if (part < 21.5) {
			// polished gold (metallic about 0.55 and a touch of its own light: at 1.0 it went black under a plain sky)
			c = mix(gold_dark_col, gold_col, 0.45 + 0.55 * sky);
			c = mix(c, gold_hi_col, fres * 0.45 + 0.25 * pw(sky, 6.0));
			emit = gold_col * 0.07;
			metal = 0.55;
			rough = 0.28;
			spec = 0.65;
			rim = 0.1;
			back = vec3(0.0);
		} else {
			// the strap: dark leather, a faint grain, the edges a touch lighter
			c = strap_col * (0.9 + 0.15 * n3(rp * 600.0)) * (1.0 + 0.4 * fres);
			rough = 0.6;
			spec = 0.35;
			rim = 0.1;
			back = vec3(0.0);
		}
		ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
		ROUGHNESS = rough;
		SPECULAR = spec;
		METALLIC = metal;
		EMISSION = pow(emit, vec3(2.2));
		RIM = rim;
		RIM_TINT = 0.5;
	} else if (part > 1.5) {
		// the hair (Dec 11): the shell painted as the scalp's hair is (so it meets the skin's paint without a seam), the
		// locks pulled up out of it: the crop's blues up their feet, through the clear fade's lighter blues to a pale
		// tip, fine strands running up each lock and gathering at its point, a shade in the creases where they meet
		float t = vcol.r;
		vec3 base = scalp(rp, q).rgb;
		vec3 sc = mix(hair_col, hair_tip_col, smoothstep(0.3, 0.92, t));
		sc = mix(sc, hair_light_col, smoothstep(0.85, 1.0, t) * 0.22);
		float fx = UV.x * 900.0;
		float st = mix(n3(vec3(fx, UV.y * 30.0, 2.0)), 0.5, smoothstep(0.35, 1.1, fwidth(fx)));
		float clump = n3(vec3(UV.x * 160.0, UV.y * 8.0, 6.0));
		sc *= (0.9 + 0.12 * clump) * (0.93 + 0.12 * st);
		vec3 hc = mix(base, sc, smoothstep(0.03, 0.35, t)) * vcol.g;
		float fuzz = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.5);
		ALBEDO = pow(clamp(hc + hair_light_col * fuzz * 0.12, 0.0, 1.0), vec3(2.2));
		ROUGHNESS = mix(0.8, 0.55, smoothstep(0.1, 0.5, t));
		SPECULAR = mix(0.2, 0.35, t);
		BACKLIGHT = pow(hair_col * 0.22, vec3(2.2));
		RIM = 0.4;
		RIM_TINT = 0.5;
	} else {
	bool neck = vcol.a < 0.75;
	c = skin_base(rp);
	// the goggles' cups pressing a soft shade round his eyes
	{
		vec2 gq = vec2(abs(q.x) - EYE.x, q.y - EYE.y - 0.001);
		float gd = length(gq) - 0.026;
		c *= 1.0 - 0.18 * exp(-pw(max(gd, 0.0) / 0.004, 2.0)) * step(0.0, q.z) * step(abs(q.x), 0.1);
	}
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
	// the hair (skin and shell painted alike, so where the shell crosses the skin there is no seam)
	if (!neck && q.y > -0.12) {
		vec4 h = scalp(rp, q);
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
}
"""
