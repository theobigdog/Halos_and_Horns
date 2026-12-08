# The Pearly-gates Bouncer's head (pearly_bouncer.gd; Dec 8, rebased). An ORIGINAL face, no one's likeness: heaven's
# big, good-natured doorman, cool behind his shades. Built the way rowan_head.gd was: on amari_head.gd's proven men's
# head (its skull, face proportions, squared jaw at about 116 degrees, cheeks, eyes, nose, the figure's neck with its
# Adam's apple, the same HEAD_C / HEAD_R so crowns and halos fit the same), with these changes:
#   - fully bald: a smooth scalp with a soft sheen over the dome, no hair geometry and no painted hair;
#   - a calm, closed-mouth half-smile, his left corner drawn up (rowan_head.gd's closed lips), the cheek over it
#     lifted a little; no smile lines or open grin;
#   - the jaw a little broader (JAW_W 0.097 against Amari's 0.093, a fuller angle) and the neck a little thicker above
#     the collar (NECK_GROW): within Amari's proportions, the skull the same size;
#   - clean-shaven (the jaw's joins soft, as on Rowan's clean-shaven jaw), warmer golden-brown skin, heavier brows with
#     a gentle arch, his left one a touch higher;
#   - wraparound sunglasses (shades_mesh: a dark shield resting on the bridge of his nose, a gold brow bar, slim arms
#     back over the ears), painted by pearly_bouncer.gd's SHADER (parts P_LENS, P_FRAME);
#   - a security earpiece in his right ear, its clear coiled wire curling down the back of his neck into his collar
#     (earpiece_mesh, part P_WIRE).
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#
#   add(sk, role, palette)   the head, ears and neck on the skeleton (palette overrides PALETTE keys)
#   hull()                   head points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
#   surface(dir)             the skin's surface point the way `dir` points from HEAD_C (model space)
#   neck_skin(y)             his neck's (or the torso sheath's) radius at y: the shirt collar stands on it
#   shades_mesh(), earpiece_mesh()
#   material(palette)        its shader
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns and halos fit the same)
const HEAD_R := Vector3(0.119, 0.17, 0.153)
const DC := HEAD_C
const DR := HEAD_R

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#b5835f",
	"eyes": "#4a2a14", "eyes_ring": "#1f1009",
	"brows": "#1c130d", "lashes": "#0b0807", "lids": "#7a4a34",
	"lips": "#8e5446", "lips_low": "#a0604f", "blush": "#c07050",
	"mouth": "#4a1d16",
}

const P_SKIN := 0.0
# (the shades and the earpiece are painted by pearly_bouncer.gd's SHADER: its part ids)
const P_LENS := 20.0
const P_FRAME := 21.0
const P_WIRE := 22.0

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

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	K.put(sk, "Bouncer_Skin", _skin_mesh(), material(palette))


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["skin_pts"] as PackedVector3Array):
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
const NECK_GROW := 0.07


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


# ---------------- the shades ----------------
# A wraparound shield: columns by the angle round his head (az, 0 his front, + his left) out to SHADE_AZ at the
# temples, each column from the lower edge (two lens lobes under the eyes, a notch over the nose's bridge, rising
# toward the temples) to the upper (just under the brows, so they show over it). Its radius round HEAD_C is the
# face's own under the column plus a clearance, smoothed along the shield (one clean curve that never touches the
# brow, the bridge of the nose or the cheekbones), tilted in a little at the bottom.
const SHADE_AZ := 1.2
const SHADE_COLS := 45
const SHADE_ROWS := 7
const SHADE_T := 0.0022        # its thickness


# A column's angle: closer together over the nose and the eyes (the notch and the lobes), wider at the temples.
static func _shade_az(i: int) -> float:
	var u := float(i) / (SHADE_COLS - 1) * 2.0 - 1.0
	return SHADE_AZ * signf(u) * pow(absf(u), 1.35)


static func shade_top(az: float) -> float:
	var t := absf(az) / SHADE_AZ
	return EYE.y + 0.0145 + 0.0015 * t * t - 0.006 * pow(smoothstep(0.82, 1.0, t), 1.5)


static func shade_bot(az: float) -> float:
	var t := absf(az) / SHADE_AZ
	var bx := absf(sin(az)) * 0.15
	var notch := exp(-pow(bx / 0.0095, 2.0))
	var lobe := g2(bx - 0.043, 0.0, 0.024, 1.0)
	return EYE.y - 0.0125 - 0.0085 * lobe + 0.0175 * notch + 0.009 * pow(smoothstep(0.62, 1.0, t), 1.3)


# The face's horizontal distance from HEAD_C's axis at (az, y) (y from HEAD_C).
static func _face_rh(az: float, y: float) -> float:
	var dir := Vector3(sin(az), 0.0, cos(az))
	var lo := -1.2
	var hi := 1.2
	for k in 22:
		var mid := (lo + hi) * 0.5
		if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < y:
			lo = mid
		else:
			hi = mid
	var e := (lo + hi) * 0.5
	var p := _head_r(dir * cos(e) + Vector3.UP * sin(e))
	return Vector2(p.x, p.z).length()


# The shield's radius by column (smoothed), cached.
static func _shade_r() -> Array:
	if _cache.has("shade_r"):
		return _cache["shade_r"]
	var need := []
	for i in SHADE_COLS:
		var az := _shade_az(i)
		var m := 0.0
		for k in 9:
			var y := lerpf(shade_bot(az) - 0.002, shade_top(az) + 0.002, k / 8.0)
			m = maxf(m, _face_rh(az, y))
		# (resting on the bridge of his nose: barely clear of it in the middle, more over the cheeks and temples)
		var clear := lerpf(0.0012, 0.0055, smoothstep(0.08, 0.6, absf(az) / SHADE_AZ))
		need.append(m + clear)
	var r := need.duplicate()
	for pass_i in 4:
		for it in 6:
			var nr := r.duplicate()
			for i in range(1, SHADE_COLS - 1):
				nr[i] = 0.25 * float(r[i - 1]) + 0.5 * float(r[i]) + 0.25 * float(r[i + 1])
			r = nr
		for i in SHADE_COLS:
			r[i] = maxf(float(r[i]), float(need[i]))
	for it in 3:
		var nr := r.duplicate()
		for i in range(1, SHADE_COLS - 1):
			nr[i] = 0.25 * float(r[i - 1]) + 0.5 * float(r[i]) + 0.25 * float(r[i + 1])
		r = nr
	for i in SHADE_COLS:
		r[i] = maxf(float(r[i]), float(need[i]))
	_cache["shade_r"] = r
	return r


static func _shade_pt(i: int, v: float, inner: float) -> Vector3:
	var r: Array = _shade_r()
	var az := _shade_az(i)
	var y := lerpf(shade_bot(az), shade_top(az), v)
	var rr := float(r[i]) - 0.0035 * (1.0 - v) - inner
	return DC + Vector3(sin(az) * rr, y, cos(az) * rr)


static func shades_mesh() -> ArrayMesh:
	if _cache.has("shades"):
		return _cache["shades"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_LENS)
	var front := []
	var back := []
	for i in SHADE_COLS:
		var fr := []
		var bk := []
		for k in SHADE_ROWS:
			var v := float(k) / (SHADE_ROWS - 1)
			fr.append(_shade_pt(i, v, 0.0))
			bk.append(_shade_pt(i, v, SHADE_T))
		front.append(fr)
		back.append(bk)
	var out := func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - DC.z)
	var inw := func(p: Vector3) -> Vector3: return -Vector3(p.x, 0.0, p.z - DC.z)
	b.group()
	b.grid(front, out)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_LENS)
	b.grid(back, inw)
	# the rims: top, bottom and the two ends
	b.paint(Color(1, 1, 1, 0.2), P_LENS)
	for k: int in [0, SHADE_ROWS - 1]:
		var strip := []
		for i in SHADE_COLS:
			strip.append([front[i][k], back[i][k]])
		b.group()
		b.grid(strip, func(_p: Vector3) -> Vector3: return Vector3.UP if k > 0 else Vector3.DOWN)
	for i: int in [0, SHADE_COLS - 1]:
		var strip := []
		for k in SHADE_ROWS:
			strip.append([front[i][k], back[i][k]])
		b.group()
		var sx := 1.0 if i > 0 else -1.0
		b.grid(strip, func(_p: Vector3) -> Vector3: return Vector3(sx, 0.0, 0.0))
	# the gold brow bar along the top edge, and the arms back over the ears
	b.paint(Color(1, 1, 1, 1), P_FRAME)
	var bar := []
	for i in SHADE_COLS:
		bar.append(_shade_pt(i, 1.0, SHADE_T * 0.5) + Vector3(0, 0.0006, 0))
	b.group()
	b.round_tube(bar, Vector3.UP, 6, func(t: float) -> float:
		return 0.0019 * lerpf(0.75, 1.0, smoothstep(0.0, 0.08, minf(t, 1.0 - t))))
	for s: float in [-1.0, 1.0]:
		var i0 := SHADE_COLS - 1 if s > 0.0 else 0
		var a0 := _shade_pt(i0, 0.72, SHADE_T * 0.5)
		var pts := [a0]
		for e: Array in [[1.32, 0.019, 0.004], [1.5, 0.017, 0.004], [1.66, 0.014, 0.003], [1.8, 0.006, 0.006], [1.9, -0.008, 0.006]]:
			var az: float = float(e[0]) * s
			var y: float = e[1]
			var rh := _face_rh(az, y) + float(e[2])
			pts.append(DC + Vector3(sin(az) * rh, y, cos(az) * rh))
		var path := K.spline(pts, 18)
		var cnt := path.size()
		b.group()
		b.sweep(path, Vector3.UP, 6, func(ii: int, j: int) -> Vector2:
			var t := float(ii) / (cnt - 1)
			var a := TAU * j / 6.0
			var h := lerpf(0.0042, 0.0028, t)
			return Vector2(cos(a) * 0.0011, sin(a) * h), true)
	_cache["shades"] = b.commit()
	return _cache["shades"]


# ---------------- the earpiece ----------------
# In his right ear (x < 0): a small bud in the bowl, a short clear tube back over the lobe, then a coiled wire curling
# down the back of his neck and diving under his collar. Skinned to his head above the jaw, the figure's neck rule
# below, so it lies on his neck as it turns.
static func _wire_w(p: Vector3) -> Dictionary:
	var hd := smoothstep(1.985, 2.03, p.y)
	if hd >= 1.0:
		return {"head": 1.0}
	var w := M.body_weights(p)
	var out := {}
	for k in w:
		out[k] = float(w[k]) * (1.0 - hd)
	out["head"] = float(out.get("head", 0.0)) + hd
	return M._top4(out)


static func _neck_off(y: float, a: float, off: float) -> Vector3:
	var r := neck_skin(y) * _flare(y, -sin(a)) + off
	return Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(y))


static func earpiece_mesh() -> ArrayMesh:
	if _cache.has("ear"):
		return _cache["ear"]
	var b := K.Bag.new()
	b.use(_wire_w)
	var s := -1.0
	var ec := DC + EAR * Vector3(s, 1, 1)
	# the bud: a little rounded plug in the ear's bowl
	b.paint(Color(1, 1, 1, 1), P_WIRE)
	b.group()
	var bud := ec + Vector3(-0.004, -0.002, 0.003)
	b.blob(bud, 5, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0055, 0.0045, 0.0045))
	# the tube: from the bud back over the top of the lobe and down behind the ear
	var tube := [bud + Vector3(-0.002, 0.0, -0.002), ec + Vector3(-0.011, -0.012, -0.012), ec + Vector3(-0.006, -0.03, -0.024),
			ec + Vector3(0.004, -0.05, -0.03)]
	b.group()
	b.round_tube(K.spline(tube, 10), Vector3.UP, 5, func(_t: float) -> float: return 0.0016)
	# the coil: down the back of his neck (a little to his right of the spine) into the collar
	var top: Vector3 = tube[-1]
	var ca := PI + 0.95
	var pts := [top]
	for y: float in [2.0, 1.975, 1.95, 1.93, 1.912]:
		pts.append(_neck_off(y, ca + 0.08 * (2.0 - y) / 0.1, 0.0075 if y > 1.92 else 0.004))
	var axis := K.spline(pts, 30)
	var fr := K.frames(axis, Vector3(-1, 0, 0))
	# the helix round that line, sampled finely enough to follow its turns
	var fine := []
	var acc := 0.0
	for i in axis.size() - 1:
		var a: Vector3 = axis[i]
		var c: Vector3 = axis[i + 1]
		var seg := a.distance_to(c)
		for k in 5:
			var t := k / 5.0
			var p := a.lerp(c, t)
			var f0: Array = fr[i]
			var f1: Array = fr[i + 1]
			var side := (f0[0] as Vector3).lerp(f1[0], t).normalized()
			var up := (f0[1] as Vector3).lerp(f1[1], t).normalized()
			var d := acc + seg * t
			var ph := d / 0.0055 * TAU
			var rc := 0.0034 * smoothstep(0.0, 0.012, d)
			fine.append(p + (side * cos(ph) + up * sin(ph)) * rc)
		acc += seg
	fine.append(axis[-1])
	b.group()
	b.round_tube(fine, Vector3.UP, 5, func(_t: float) -> float: return 0.00115)
	_cache["ear"] = b.commit()
	return _cache["ear"]


# ---------------- the material ----------------

static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	return K.material("pearly_bouncer_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 blush_col; uniform vec3 mouth_col;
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

vec3 skin_base(vec3 p) { return skin_col * (0.97 + 0.05 * n3(p * 140.0)); }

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
	c *= 1.0 - 0.05 * smoothstep(0.075, 0.11, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.06 * smoothstep(0.078, 0.104, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.03 * exp(-pw((ax - 0.074) / 0.018, 2.0) - pw((f.y + 0.05) / 0.02, 2.0));
	// light on the forehead, the bridge and tip of the nose, the cheekbones (a warm glow on deep skin)
	vec3 glow = c * vec3(1.16, 1.1, 1.04);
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
	// the crinkles at the eyes' outer corners (three fine lines fanning out) and the lifted lower lid's crease
	vec2 o = vec2(EYE_W + 0.0028, 0.0014);
	float crk = 0.0;
	float d1 = seg_d(q, o + vec2(0.0006, 0.0012), o + vec2(0.0078, 0.0036));
	float d2 = seg_d(q, o + vec2(0.0009, -0.0004), o + vec2(0.0092, -0.001));
	float d3 = seg_d(q, o + vec2(0.0004, -0.0022), o + vec2(0.0072, -0.0058));
	crk = max(crk, exp(-pw(d1 / 0.0006, 2.0)) * 0.7);
	crk = max(crk, exp(-pw(d2 / 0.00065, 2.0)));
	crk = max(crk, exp(-pw(d3 / 0.0006, 2.0)) * 0.75);
	c = mix(c, c * vec3(0.78, 0.7, 0.66), crk * 0.6);
	float under = band(q.y - (lid_lo(lt) - 0.0046 + 0.0018 * lt * lt), 0.00045) * smoothstep(-0.7, -0.2, lt) * (1.0 - smoothstep(0.75, 1.05, lt));
	c = mix(c, c * vec3(0.76, 0.68, 0.64), under * 0.6);
	c = mix(c, c * 1.08, exp(-pw((q.y - lid_lo(lt) + 0.0025) / 0.0018, 2.0)) * smoothstep(-0.8, -0.3, lt) * (1.0 - smoothstep(0.7, 1.0, lt)) * 0.6);
	// brows: heavy and dark with a gentle arch peaking two thirds out, his left a touch higher (over the shades), drawn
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
		c *= 1.0 - 0.16 * smoothstep(-0.225, -0.17, q.y) * smoothstep(-0.12, -0.155, q.y) * smoothstep(-0.02, 0.04, q.z);
	}
	// the scalp: bare, smooth and a little polished (a soft sheen over the dome, a hint of warmth on top)
	if (!neck) {
		float dome = smoothstep(0.045, 0.13, q.y);
		c = mix(c, c * vec3(1.04, 1.0, 0.97), dome * 0.5);
		rough = mix(rough, 0.34, dome);
		spec = mix(spec, 0.55, dome);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""