# The Prismatic Fiend's head, crest of rainbow fire, ram horns, build and shaders (prismatic_fiend.gd is the body; Dec 8
# late, the Prismatic pair: Ted's "a new 'prismatic' set of skins based on these gemini-generated images"). The character
# in tools/previews/concepts/prismatic/prismatic_demon_ref.png, in the game's tall stylized look; the Prismatic Seraph is
# his twin (the same rainbow: one pure and pearlescent, one burning and dark).
#   - the face: the men's skull (amari_head.gd's, by way of elemental_fire_head.gd: the same scale, neck and jaw rules)
#     made a fiend's: a strong jaw to a soft-U chin, a heavy brow slanting down to a scowl, high hard cheekbones, a short
#     sharp nose, big pointed ears flared out sideways, and a wide fanged grin (two long fangs above, two below, a row of
#     pointed teeth between, a hot glow behind them);
#   - the eyes: almond slits tilted up at the outer corners, burning orange with no more than a ghost of a pupil; their
#     light spills onto the brow and cheeks;
#   - the skin: dark charcoal-violet, smooth and hard, the muscles shaded so they read from across a map; glowing
#     orange rune lines down his breastbone, under his pectorals and across his belly round a sigil (one shader for the
#     head and the body: SHADER);
#   - the crest: on the crown of his head between the horns a bed of fire, and tall tongues of RAINBOW fire rising off it
#     (flame ribbons: FLAME_SHADER turns each to the camera about its own axis, the hue running up the flame from a
#     white-gold heart through orange, yellow, green and blue to violet at the tips and flowing as it burns; no
#     particles);
#   - the crown (horns_prismatic): big curled ram horns, ridged, dark, a thread of rainbow fire in the grooves;
#   - his build: the men's figure (tall_figure_m.gd, M) moved through bulk(): broad shoulders and a deep chest, big arms,
#     a hard narrow waist with the abdominals showing, powerful thighs.
# Model space at rest (tall_kit.gd), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const DC := Vector3(0.0, 2.093, 0.016)     # (the men's head centre: crowns and halos fit the same)
const DR := Vector3(0.117, 0.168, 0.152)

# Colours as seen (the shaders turn them linear).
const PALETTE := {
	"skin": "#5f4b70", "skin_dark": "#231a2c", "skin_hi": "#a58fc0", "rim": "#c0603e",
	"rune": "#ff6a14", "rune_hot": "#ffd068",
	"eye": "#ff7a18", "eye_hot": "#fff0b8", "tooth": "#e6dac2", "mouth": "#2a080b",
	"horn": "#2e262c", "horn_hi": "#7a6b70", "claw": "#120e12",
	"metal": "#3a3742", "metal_hi": "#8c8898", "trim": "#b27a34",
	"cloth": "#2c1820", "cloth_hi": "#5a2a3a", "leather": "#3a2a22", "haft": "#2a201e",
}
# The rainbow (the Seraph's too): red, orange, yellow, green, blue, violet, as seen.


# Part ids (CUSTOM0.w)
const P_SKIN := 0.0      # the body's skin (COLOR.a < 0.75 on the head's mesh: the neck, plain body skin)
const P_FACE := 1.0      # the head (the painted face, the crest's bed)
const P_ARMOUR := 2.0    # dark plate (UV2.x along it, UV2.y across -1..1: rims and the rune inlay); COLOR.r a seed
const P_HORN := 3.0      # horns, claws, spikes (UV2.x along to the tip); COLOR.a 1 a horn, 0.5 a claw, 0.3 a spike
const P_CLOTH := 4.0     # the ragged loincloth (UV.x across 0..1, UV.y down 0..1); COLOR.r a seed, COLOR.g its hem
const P_GLAIVE := 5.0    # the glaive (UV2.x along, UV2.y across -1..1); COLOR.a 1 the blade, 0 the haft, 0.5 its fittings
const P_LEATHER := 6.0   # straps, the belt, wraps

# Where the face's features are (from DC).
const EYE := Vector2(0.0425, 0.0105)
const EYE_W := 0.0232
const EYE_TILT := 0.36       # radians: the outer corners up
const NOSE_Y := -0.033
const MOUTH_Y := -0.071      # the grin's middle (its corners rise MOUTH_UP above it)
const MOUTH_W := 0.05
const MOUTH_UP := 0.022
const SMIRK := 0.003         # his left corner (+x) that much higher
const CHIN_Y := -0.114
const CHIN_LO := -0.122
const CHIN_TIP := 0.27
const CHIN_FILL := 0.1
const EAR := Vector3(0.108, -0.008, -0.026)

# The crest's edge (where the fire bed starts) by the angle round the head (0 the front, PI the back): a long oval on
# the crown of his head, between the horns' roots.
const HAIRLINE := [[0.0, 0.098], [0.3, 0.1], [0.6, 0.108], [0.9, 0.118], [1.2, 0.124], [1.57, 0.126], [1.9, 0.122],
		[2.3, 0.112], [2.7, 0.1], [3.1416, 0.094]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial, fire: ShaderMaterial) -> void:
	K.put(sk, "Fiend_Head", head_mesh(), mat)
	var mi := K.put(sk, "Fiend_Crest", crest_mesh(), fire)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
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

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func _smax(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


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


# ---------------- the grin (the same curves are in SHADER) ----------------
# m = x / MOUTH_W. The opening runs between mouth_top and mouth_bot, meeting at the corners MOUTH_UP above MOUTH_Y,
# his left corner a little higher (SMIRK) and both hooking up at the very end.

static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func _lift(x: float) -> float:
	var m := _m(x)
	return SMIRK * m + 0.003 * smoothstep(0.78, 1.0, absf(m))


static func mouth_top(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y + 0.0046 + (MOUTH_UP - 0.0046) * m * m + _lift(x)


static func mouth_bot(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y - 0.0095 + (MOUTH_UP + 0.0095) * pow(absf(m), 1.7) + _lift(x)


static func lip_top(x: float) -> float:
	var m := _m(x)
	return mouth_top(x) + 0.0032 * pow(maxf(1.0 - m * m, 0.0), 0.5)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mouth_bot(x) - 0.0042 * pow(maxf(1.0 - m * m, 0.0), 0.6)


# The grin's crease from the nose's wing round past each corner: its |x| at height y (from DC).
static func fold_x(y: float) -> float:
	return 0.03 + 0.032 * smoothstep(-0.026, -0.07, y)


# ---------------- the jaw (the men's mandible, a strong one: broad at the angle, a soft-U chin) ----------------
const JAW_G := Vector2(-0.008, -0.094)
const JAW_MP := 26.0
const JAW_RT := 7.0
const JAW_W := 0.09
const POG := Vector2(0.151, -0.11)
const JAW_U := [[-0.04, 1.0], [0.0, 1.0], [0.04, 0.88], [0.08, 0.7], [0.11, 0.54], [0.135, 0.44], [0.17, 0.3]]


static func _jaw_sdf(q: Vector3) -> float:
	var z := q.z
	var y := q.y
	var ax := absf(q.x)
	var mp := deg_to_rad(JAW_MP)
	var rt := deg_to_rad(JAW_RT)
	var d_low := (z - JAW_G.x) * -sin(mp) + (y - JAW_G.y) * -cos(mp)
	var lo := minf(y - POG.y, 0.0)
	var d_front := _smax(z - (POG.x - 11.0 * lo * lo), z - (POG.x + 0.002 - 0.75 * (y - POG.y)), 0.014)
	var zr := JAW_G.x - (y - JAW_G.y) * tan(rt)
	var w := JAW_W * (0.93 + 0.07 * smoothstep(-0.05, -0.095, y)) * lerpf(0.7, 1.0, smoothstep(zr - 0.02, zr + 0.003, z))
	var d_lat := (ax - w * K.curve(JAW_U, z)) * 0.9
	var d := _smax(d_low, d_front, 0.045)
	d = _smax(d, d_lat, 0.03)
	return maxf(maxf(d, y - 0.012), -0.08 - z)


static func _head_r(d: Vector3) -> Vector3:
	var p := _base_r(d)
	p *= 1.0 - (0.06 * smoothstep(-0.09, -0.122, p.y) + 0.14 * smoothstep(-0.107, -0.137, p.y)) * smoothstep(-0.03, 0.03, p.z)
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
	var r := _smax(t0, (lo + hi) * 0.5, 0.034)
	p = u * r
	if d.z > 0.2:
		var cy := p.y - CHIN_Y
		# the chin pushed forward to a point in profile (still a U from the front)
		p.z += 0.0095 * g2(p.x, cy + 0.002, 0.021, 0.015) * smoothstep(0.2, 0.6, d.z)
		# the jaw muscle bunched at the angle
		p.x += signf(p.x) * 0.006 * g2(absf(p.x) - 0.075, p.y + 0.07, 0.018, 0.026) * smoothstep(-0.3, 0.2, d.z)
	return p


# The face (everything but the lower jaw) the way `d` points (from DC).
static func _base_r(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.85 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.06 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.05 * smoothstep(0.0, 0.75, d.y)
	p.z *= 1.0 - 0.04 * back * exp(-pow((d.y - 0.12) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	p.z *= 1.0 - 0.03 * front * smoothstep(0.3, 0.8, d.y)
	p.y *= 1.0 - 0.055 * smoothstep(0.5, 1.0, d.y)
	# hollow temples
	p.x *= 1.0 - 0.06 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.3) / 0.22, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: in from under the ears to a strong chin (broader than the Fire Elemental's imp)
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.3, 1.0, low), 1.5)
	p.x *= 1.0 - 0.4 * nar * (0.45 + 0.55 * front) - 0.05 * pow(low, 3.0) * front
	p.x *= 1.0 - 0.12 * smoothstep(0.02, 0.62, low) * (0.4 + 0.6 * front)
	# hard cheeks under the high cheekbones
	p.x *= 1.0 - 0.06 * exp(-pow((low - 0.46) / 0.24, 2.0)) * exp(-pow((d.z - 0.45) / 0.5, 2.0))
	p.z *= 1.0 - 0.06 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.42, -0.3, d.z) * (1.0 - 0.5 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.53 * lift_u * smoothstep(-0.2, -0.8, d.y)
	var jaw := exp(-pow((d.y + 0.7) / 0.2, 2.0)) * exp(-pow((d.z - 0.05) / 0.38, 2.0))
	p.x += 0.011 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	# the chin: a soft U, broad
	var tip := CHIN_TIP * (1.0 - smoothstep(CHIN_LO, CHIN_LO + 0.065, p.y)) * smoothstep(0.2, 0.6, d.z)
	p.x *= 1.0 + tip + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.02, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.07 * smoothstep(0.35, 0.95, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var side := 1.0 if x >= 0.0 else -1.0
		var z := 0.0
		# the nose: a short straight bridge to a sharp tip, small flared wings
		var nb := smoothstep(0.03, 0.006, y) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.008, y)
		var rise := smoothstep(0.012, NOSE_Y + 0.004, y)
		z += (0.011 + 0.019 * rise) * exp(-pow(x / (0.0068 + 0.003 * rise), 2.0)) * nb
		z += 0.019 * g2(x, y - NOSE_Y - 0.0035, 0.0075, 0.0068)
		z += 0.0062 * (g2(x - 0.0125, y - NOSE_Y + 0.0018, 0.0058, 0.0048) + g2(x + 0.0125, y - NOSE_Y + 0.0018, 0.0058, 0.0048))
		z -= 0.0035 * g2(x, y - NOSE_Y + 0.0092, 0.013, 0.0026)
		# the nostrils: dark pits under the wings
		z -= 0.0032 * (g2(x - 0.0085, y - NOSE_Y + 0.0045, 0.0032, 0.0024) + g2(x + 0.0085, y - NOSE_Y + 0.0045, 0.0032, 0.0024))
		# the grin: the teeth's arch carries the mouth forward; thin lips round a wide opening, the teeth set back in it
		z += 0.0105 * g2(x, y - MOUTH_Y - 0.004, 0.045, 0.025)
		z += 0.008 * g2(x, y + 0.087, 0.034, 0.028)
		var m := clampf(x / MOUTH_W, -1.3, 1.3)
		var yt := mouth_top(x)
		var yb := mouth_bot(x)
		z += 0.0018 * exp(-pow((y - lip_top(x) + 0.0012) / 0.0026, 2.0)) * exp(-pow(m / 1.0, 8.0))
		z += 0.0022 * exp(-pow((y - lip_bot(x) - 0.0016) / 0.003, 2.0)) * exp(-pow(m / 0.95, 8.0))
		var od := maxf(y - yt, yb - y)
		z -= 0.0042 * (1.0 - smoothstep(-0.003, 0.0008, od)) * exp(-pow(m / 1.0, 8.0))
		# the corners dug in
		var cy := mouth_top(MOUTH_W * side) + 0.0005
		z -= 0.0026 * g2(ax - MOUTH_W - 0.0015, y - cy, 0.0045, 0.0055)
		# the cheeks pushed up by the grin, a crease along the fold
		var s := ax - fold_x(y)
		var wy := smoothstep(-0.018, -0.03, y) * smoothstep(-0.09, -0.07, y)
		z += 0.0052 * g2(ax - 0.06, y + 0.03, 0.02, 0.017) * lerpf(1.0, smoothstep(-0.002, 0.007, s), wy)
		z -= 0.0011 * exp(-pow(s / 0.0024, 2.0)) * wy
		# deep sockets under a heavy brow, the eye a narrow almond in them
		var cs := cos(EYE_TILT)
		var sn := sin(EYE_TILT)
		var ex := ax - EYE.x
		var ey := y - EYE.y
		var er := Vector2(ex * cs + ey * sn, -ex * sn + ey * cs)
		z -= 0.0115 * g2(er.x, er.y, 0.026, 0.015)
		z += 0.0042 * g2(er.x, er.y, 0.017, 0.0072)
		# the brow: a heavy ridge slanting hard down toward the nose (the scowl), meeting over it in a knot
		var by := y - EYE.y - 0.021 + 0.42 * (EYE.x - ax) * smoothstep(0.06, 0.0, ax) - 0.16 * (ax - EYE.x)
		z += 0.033 * exp(-pow(by / 0.0125, 2.0)) * smoothstep(0.1, 0.06, ax) * smoothstep(0.0, 0.012, ax + 0.004)
		z += 0.008 * g2(x, y - EYE.y - 0.014, 0.014, 0.013)
		# hard cheekbones running back to the temple
		z += 0.014 * g2(ax - 0.064, y + 0.006, 0.023, 0.011)
		z += 0.01 * g2(ax - 0.08, y - 0.001, 0.018, 0.009)
		p.x += 0.014 * signf(x) * g2(ax - 0.078, y + 0.001, 0.024, 0.014)
		z -= 0.0048 * g2(ax - 0.07, y + 0.05, 0.022, 0.02)
		p.z += z * f
	return p


# ---------------- the head mesh: skin, ears, neck ----------------

static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_FACE)
	var ths := _spread(70, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) \
				+ 1.6 * exp(-pow((th - 1.6) / 0.14, 2.0)))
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
	# the neck, into the torso's sheath (COLOR.a 0.5: the body's skin, so where the sheath dives in they match)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	_neck(b)
	_cache["head"] = M.true_normals(b, b.commit())
	return _cache["head"]


# His neck: a strong column with no flare at its foot (the figure's neck widens into a collar there, which bare read as
# a ring round it); low down it tucks inside the torso, which tapers up into it (prismatic_fiend.gd _strong_neck).
const NECK_R := [[1.84, 0.071], [1.89, 0.075], [1.93, 0.0795], [1.97, 0.0785], [2.04, 0.0765]]
static func neck_r(y: float) -> float:
	return K.curve(NECK_R, y)


static func _neck(b) -> void:
	var rings := []
	for i in 21:
		var y := lerpf(1.84, 2.04, float(i) / 20.0)
		var r := neck_r(y)
		var ring := []
		for j in 40:
			var a := TAU * j / 40.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(y)))
		rings.append(ring)
	b.tube(rings, false)


# A big pointed ear flared out sideways and a little back and up from beside the head (a bat's or a fiend's, not an
# elf's swept-back leaf): a broad cupped leaf, its rim rolled, rooted inside the skull in front of where a man's ear is.
static func _ear(b, s: float) -> void:
	var root := DC + EAR * Vector3(s, 1, 1)
	var pts := [root + Vector3(-0.008 * s, -0.004, 0.012), root + Vector3(0.006 * s, 0.002, -0.004),
			root + Vector3(0.026 * s, 0.006, -0.016), root + Vector3(0.048 * s, 0.01, -0.03), root + Vector3(0.068 * s, 0.014, -0.046)]
	var path := K.spline(pts, 14)
	var n := path.size()
	var fr := K.frames(path, Vector3(0.0, 1.0, 0.35).normalized())
	var rings := []
	for i in n:
		var t := float(i) / (n - 1)
		var w := 0.031 * sin(PI * clampf(0.08 + t * 0.92, 0.0, 1.0)) * (1.0 - 0.4 * t) * lerpf(1.0, 0.18, smoothstep(0.72, 1.0, t)) + 0.0012
		var th := 0.005 * (1.0 - 0.6 * t) + 0.0008
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			var u := cos(a)
			var v := sin(a)
			# cupped: the middle of the face drawn in, the rim rolled
			var cup := -0.0042 * (1.0 - u * u) * smoothstep(0.05, 0.3, t) * (1.0 - smoothstep(0.75, 1.0, t)) if v > 0.0 else 0.0
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * (v * th + cup) + (fr[i][1] as Vector3) * (u * w))
		rings.append(ring)
	b.tube(rings, true)


# ---------------- the crest, where the fire starts ----------------

static func _hairline_y(az: float) -> float:
	return K.profile(HAIRLINE, az)


# ---------------- flames: ribbons of living fire ----------------
# A tongue of flame along `pts` (root first; its centre line), half width `wid` at its belly. Every vertex sits on the
# centre line; FLAME_SHADER spreads it across (UV2.x, signed) about the line's own direction there (NORMAL, skinned with
# it), so a flame is never seen edge-on, and draws the fire. UV.y 0 at the root .. 1 at the ribbon's end (the flame's
# tip is at 0.8: above it, the licks that break away), UV2.y its length; COLOR.r a seed, .g how strongly it rises
# toward the sky (bending up whichever way the limb is turned), .b how hot (0 a deep outer flame .. 1 a bright one).
static func tongue(b, pts: Array, wid: float, seed: float, rise: float, heat: float, segs := 9) -> void:
	var path := K.spline(pts, segs)
	var n := path.size()
	var L := 0.0
	for i in n - 1:
		L += ((path[i + 1] as Vector3) - (path[i] as Vector3)).length()
	var tans: Array = b.get_meta("flame_tans", [])
	var base: int = b.v.size()
	b.group()
	b.paint(Color(fposmod(seed * 0.6180339, 1.0), rise, heat, 1.0), 0.0)
	for i in n:
		var t := float(i) / (n - 1)
		var tg: Vector3 = ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		for sd: float in [-1.0, 1.0]:
			b.add(path[i], Vector2(0.5 + 0.5 * sd, t), Vector2(sd * wid, L))
			tans.append(tg)
	for i in n - 1:
		var a := base + i * 2
		b.idx.append_array([a, a + 1, a + 3, a, a + 3, a + 2])
	b.set_meta("flame_tans", tans)


# The bag's flame ribbons as a mesh: NORMAL is each point's direction along its flame (what the shader turns about).
static func flame_commit(b, rigid := false) -> ArrayMesh:
	var m: ArrayMesh = b.commit_rigid() if rigid else b.commit()
	var arr := m.surface_get_arrays(0)
	var tans: Array = b.get_meta("flame_tans", [])
	var nrm := PackedVector3Array()
	for t: Vector3 in tans:
		nrm.append(t)
	arr[Mesh.ARRAY_NORMAL] = nrm
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	out.custom_aabb = AABB(Vector3(-1.6, -0.2, -1.0), Vector3(3.2, 3.2, 2.0))
	return out


# The crest: wild tongues of flame rising straight out of his scalp and swept hard back, as if he were running into a
# wind: tallest down the middle and toward the back, shorter at the front and sides, each with its own kink, warm at
# the root and rainbow toward the tip (FLAME_SHADER). Back to front in the mesh (the front ones drawn last).
static func crest_mesh() -> ArrayMesh:
	if _cache.has("crest"):
		return _cache["crest"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40417
	var spots := []
	# rows from the front of the scalp (v 0) to the back (v 1), across it (u -1..1): [v, count, length]
	var rows := [[0.0, 4, 0.12], [0.14, 6, 0.19], [0.28, 7, 0.25], [0.42, 7, 0.29], [0.56, 7, 0.3], [0.7, 6, 0.28],
			[0.84, 5, 0.23], [0.96, 4, 0.17]]
	for r in rows:
		var cnt: int = r[1]
		for k in cnt:
			var u := (float(k) + 0.5) / cnt * 2.0 - 1.0 + rng.randf_range(-0.07, 0.07)
			var L: float = float(r[2]) * (1.0 - 0.38 * u * u) * rng.randf_range(0.7, 1.25)
			spots.append([float(r[0]) + rng.randf_range(-0.035, 0.035), u, L])
	var made := []
	var seed := 3.0
	for s: Array in spots:
		var v: float = s[0]
		var u: float = s[1]
		var L: float = s[2]
		var dir := Vector3(u * 0.5, 1.0, lerpf(0.66, -0.78, v)).normalized()
		var root := _cap_surface(dir)
		var n := (root - DC).normalized()
		var back := Vector3(u * 0.25, 0.0, -1.0).normalized()
		# out of the scalp, then laid back by the wind, the tip lifting a little; a kink each
		var d0 := (n * 0.7 + Vector3.UP * 0.25 + back * 0.45).normalized()
		var d1 := (back + Vector3.UP * (0.3 + 0.15 * rng.randf()) + Vector3(u * 0.2, 0.0, 0.0)).normalized()
		var kink := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 0.6), 0.0) * L * 0.09
		var pts := [root - n * 0.006, root + d0 * L * 0.22, root + d0 * L * 0.32 + d1 * L * 0.2 + kink,
				root + d0 * L * 0.36 + d1 * L * 0.5 - kink * 0.5, root + d0 * L * 0.38 + d1 * L * 0.74 + kink * 0.4]
		var heat := 0.15 + 0.35 * rng.randf() * (1.0 - 0.4 * absf(u))
		made.append([root.z, pts, L, heat, seed])
		seed += 1.0
	made.sort_custom(func(a, c): return a[0] < c[0])
	for e: Array in made:
		var L: float = e[2]
		tongue(b, e[1], L * 0.2, e[4], 0.12, e[3], 7)
	_cache["crest"] = flame_commit(b)
	return _cache["crest"]


# The bed's surface the way `dir` points from DC (walked up to just over the crest's edge if it is below it).
static func _cap_surface(dir: Vector3) -> Vector3:
	var d := dir.normalized()
	var p := _head_r(d)
	var az := atan2(absf(p.x), p.z)
	if p.y < _hairline_y(az) + 0.008:
		for i in 40:
			d = (d + Vector3.UP * 0.03).normalized()
			p = _head_r(d)
			az = atan2(absf(p.x), p.z)
			if p.y >= _hairline_y(az) + 0.008:
				break
	return DC + _head_r(d) + d * 0.001


# ---------------- his build: the men's figure (M) made a fiend's ----------------
# prismatic_fiend.gd builds the body on M's surfaces, then moves every point through bulk(); the weights stay those of
# the figure's own points, so he bends exactly as it does: broad shoulders and a deep chest, big arms, a hard narrow
# waist with the abdominals showing, powerful thighs.
const ARM_F := [[0.17, 1.0], [0.26, 1.16], [0.34, 1.24], [0.42, 1.2], [0.52, 1.18], [0.6, 1.08], [0.66, 1.12],
		[0.74, 1.28], [0.85, 1.22], [0.95, 1.1], [1.0, 1.12], [1.2, 1.12]]
# down the leg (y): [y, out, in, front, back]
const LEG_F := [[0.0, 1.0, 1.0, 1.0, 1.0], [0.1, 1.0, 1.0, 1.0, 1.0], [0.2, 0.95, 0.92, 0.95, 1.0],
		[0.38, 1.08, 0.98, 0.98, 1.26], [0.5, 1.08, 0.98, 0.98, 1.22], [0.62, 1.06, 1.0, 1.08, 1.06], [0.75, 1.22, 1.04, 1.18, 1.18],
		[0.9, 1.28, 1.05, 1.22, 1.24], [1.05, 1.18, 1.03, 1.14, 1.18], [1.2, 1.06, 1.0, 1.05, 1.05]]
static var _zct := PackedFloat32Array()


static func _tab(t: Array, x: float, col: int) -> float:
	if x <= float(t[0][0]):
		return t[0][col]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			var k := (x - x0) / (x1 - x0)
			k = k * k * (3.0 - 2.0 * k)
			return lerpf(t[i][col], t[i + 1][col], k)
	return t[t.size() - 1][col]


static func _zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var zc := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.04)), smoothstep(1.86, 1.95, y))


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var top := smoothstep(1.84, 1.9, y)
	var sx := 1.04 + 0.13 * g(y - 1.74, 0.13) + 0.02 * g(y - 1.12, 0.1) - 0.05 * g(y - 1.38, 0.08)
	var sz := (1.04 + 0.16 * g(y - 1.67, 0.11) + 0.03 * g(y - 1.32, 0.1)) if dz > 0.0 else (1.04 + 0.12 * g(y - 1.73, 0.12) + 0.03 * g(y - 1.08, 0.08))
	sx = lerpf(sx, 1.0, top)
	sz = lerpf(sz, 1.0, top)
	var q := Vector3(p.x * sx, y, zc + dz * sz)
	var ax := absf(p.x)
	# the trapezius heaped up from the neck out to the shoulders
	q.y += 0.016 * smoothstep(1.78, 1.88, y) * g(ax - 0.16, 0.07)
	# the chest: two great slabs of pectoral, squared off along their lower edge (where the shader's groove and the
	# rune run), parted down the breastbone
	if dz > 0.0 and y > 1.5 and y < 1.88:
		var pl := 1.598 + 0.045 * smoothstep(0.07, 0.19, ax)
		var pec := g(ax - 0.09, 0.065) * smoothstep(pl - 0.014, pl + 0.016, y) * g(y - 1.7, 0.09)
		q.z += (0.019 * pec - 0.004 * g(p.x, 0.009) * smoothstep(1.58, 1.63, y) * smoothstep(1.84, 1.78, y)) * smoothstep(0.0, 0.03, dz)
	if dz > 0.0 and y > 1.15 and y < 1.62:
		# the abdominals: three rows either side of a groove down the middle, the lowest fading into the belly
		var col := g(ax - 0.036, 0.026) * smoothstep(0.08, 0.055, ax)
		var rows := 0.0
		for ry: float in [1.535, 1.455, 1.375]:
			rows += g(y - ry, 0.026)
		rows += 0.6 * g(y - 1.29, 0.04)
		q.z += (0.0115 * rows * col - 0.0045 * g(p.x, 0.0058) * smoothstep(1.2, 1.3, y)) * smoothstep(0.0, 0.03, dz)
		# the obliques' line over the hips
		q.z -= 0.003 * g(ax - 0.1 - 0.25 * (1.3 - y), 0.012) * smoothstep(1.15, 1.22, y) * smoothstep(1.4, 1.3, y)
	return q


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1)
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.4, f, smoothstep(0.3, 0.48, ax))
	var q := c + d * f
	q.x = p.x
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var d := p - c
	var fx := _tab(LEG_F, p.y, 1) if d.x * side > 0.0 else lerpf(1.0, _tab(LEG_F, p.y, 2), smoothstep(0.0, 0.06, absf(p.x)))
	var fz := _tab(LEG_F, p.y, 3 if d.z > 0.0 else 4)
	return Vector3(c.x + d.x * fx, p.y, c.z + d.z * fz)


# A point of the figure (rest, model space) moved to where it is on him.
static func bulk(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.1, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(_leg_f(p), wl)
	return q


# A mesh with its rest normals in CUSTOM1.
static func finish(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c1 := PackedFloat32Array()
	c1.resize(nrm.size() * 4)
	for i in nrm.size():
		c1[i * 4] = nrm[i].x
		c1[i * 4 + 1] = nrm[i].y
		c1[i * 4 + 2] = nrm[i].z
		c1[i * 4 + 3] = 1.0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# ---------------- the crown: curled ram horns ----------------

# Any demon can wear them: built for his head and fitted to whatever head the hull describes (scaled to its width, set
# on its top), as the Fire Elemental's are.
static func crown(hull_pts: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "PrismaticHorns"
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
	mi.material_override = mat
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


# A ram's horn (model space, his left; x mirrored): out of the top of his head beside the crest, back over and down
# behind the ear, round under it and forward past it, the tip carrying on forward, out and a little up beside his
# cheek: most of a turn of a spiral that tightens as it goes, drifting outward so it passes clear outside the ear.
const HORN_C := Vector3(0.0, 0.058, -0.048)      # the curl's centre (from DC; x is set along the horn)
static func horn_path(s: float) -> Array:
	var bk := Vector3(0.12, 0.0, -1.0).normalized()
	var pts := [DC + Vector3(0.042 * s, 0.108, 0.02)]
	var n := 15
	var last := Vector3.ZERO
	var tan := Vector3.ZERO
	for i in n:
		var t := float(i) / (n - 1)
		var ph := lerpf(-0.45, 4.4, t)
		var r := lerpf(0.094, 0.05, pow(t, 0.9))
		var x := 0.06 + 0.125 * smoothstep(0.0, 0.33, t) + 0.035 * smoothstep(0.33, 0.85, t)
		var q := HORN_C + Vector3(x, 0.0, 0.0) + (Vector3.UP * cos(ph) + bk * sin(ph)) * r
		pts.append(DC + q * Vector3(s, 1, 1))
		last = q
		tan = (Vector3.UP * -sin(ph) + bk * cos(ph)).normalized()
	# the tip: up out of the turn, hooking forward and in toward his temple (a ram's, never back at the ear)
	var p1 := last + (tan * 0.55 + Vector3(-0.15, 0.0, 0.6)).normalized() * 0.03
	var p2 := p1 + Vector3(-0.35, 0.25, 0.9).normalized() * 0.026
	for q: Vector3 in [p1, p2]:
		pts.append(DC + q * Vector3(s, 1, 1))
	return K.spline(pts, 60)


static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HORN)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var path := horn_path(side)
		var cnt := path.size()
		var pb := []
		for p: Vector3 in path:
			pb.append(to_bone * p)
		var base: int = b.v.size()
		b.group()
		# (the section's up: out of the curl, so the flat of the horn faces the side of his head)
		b.sweep(pb, to_bone.basis * Vector3(side, 0.0, 0.0), 10, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 10.0
			# a ram's horn: thick, a rounded triangle in section, ridged across all the way, thinning to a blunt point
			var r := lerpf(0.056, 0.007, pow(t, 0.9))
			r *= 1.0 + 0.25 * smoothstep(0.08, 0.0, t)
			var tri := 1.0 + 0.12 * cos(3.0 * a + 0.5)
			return Vector2(cos(a) * r * tri * 0.9, sin(a) * r * tri), true)
		for k in range(base, b.v.size()):
			var i := (k - base) / 10
			b.uv2[k] = Vector2(clampf(float(i) / (cnt - 1), 0.0, 1.0), 0.0)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


# ---------------- the materials ----------------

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


# The rainbow as GLSL, the Prismatic Seraph's own (so the twins share one): hue(h) round the colour wheel,
# spectrum(t) 0 red .. 1 violet; rb(h) walks the spectrum there and back (no jump from violet to red), for anything
# that cycles. Colours as seen (pow 2.2 at the end).
static func rainbow_code() -> String:
	return """
vec3 hue(float h) {
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}
vec3 spectrum(float t) {
	return hue(clamp(t, 0.0, 1.0) * 0.8);
}
vec3 rb(float h) {
	return spectrum(abs(fract(h) * 2.0 - 1.0));
}
"""


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var consts := "const vec3 DC = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\nconst float EYE_TILT = %.4f;\n" \
			% [_v3(DC), EYE.x, EYE.y, EYE_W, EYE_TILT]
	consts += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float MOUTH_UP = %.5f;\nconst float SMIRK = %.5f;\n" \
			% [NOSE_Y, MOUTH_Y, MOUTH_W, MOUTH_UP, SMIRK]
	consts += "const vec3 EAR = %s;\n" % _v3(DC + EAR)
	consts += _table("HL", HAIRLINE)
	consts += "float hl_tab(float az) {\n\tfloat y = HL_Y[0];\n\tfor (int i = 0; i < %d; i++) { if (az > HL_A[i]) { float k = clamp((az - HL_A[i]) / (HL_A[i + 1] - HL_A[i]), 0.0, 1.0); y = mix(HL_Y[i], HL_Y[i + 1], k * k * (3.0 - 2.0 * k)); } }\n\treturn y;\n}\n" % (HAIRLINE.size() - 1)
	# the torso's middle (front to back) by height: which side of him a point is on
	var zt := []
	for i in 21:
		var yy := 0.95 + 0.05 * i
		zt.append([yy, _zc(yy)])
	consts += _table("ZC", zt)
	consts += "float zc_tab(float y) {\n\tfloat f = clamp((y - 0.95) / 0.05, 0.0, 19.999);\n\tint i = int(f);\n\treturn mix(ZC_Y[i], ZC_Y[i + 1], f - float(i));\n}\n"
	consts += rainbow_code()
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


static func material() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("prismatic_fiend", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


# Two-sided (the loincloth's layers, the glaive's thin blade).
static func material2() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("prismatic_fiend2", "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + _code(), params)


static func flame_material() -> ShaderMaterial:
	return K.material("prismatic_fiend_flame", FLAME_SHADER.replace("$RAINBOW", rainbow_code()), {})


# One shader for his skin, face, crest's bed, horns, claws, armour, cloth and glaive: everything is painted from the
# rest position (CUSTOM0) and part id, so the runes and inlays stay put on him as he moves.
const SHADER := """
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 skin_hi_col; uniform vec3 rim_col;
uniform vec3 rune_col; uniform vec3 rune_hot_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 tooth_col; uniform vec3 mouth_col;
uniform vec3 horn_col; uniform vec3 horn_hi_col; uniform vec3 claw_col;
uniform vec3 metal_col; uniform vec3 metal_hi_col; uniform vec3 trim_col;
uniform vec3 cloth_col; uniform vec3 cloth_hi_col; uniform vec3 leather_col; uniform vec3 haft_col;
varying vec3 rp;
varying float part;
varying vec4 vc;
varying vec2 uvv;
varying vec2 uv2v;

$CONSTS

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
	uvv = UV;
	uv2v = UV2;
}

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
uint ih3(ivec3 c) { return ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u))); }
float h3(vec3 p) { return float(ih3(ivec3(floor(p))) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * n3(p) + 0.27 * n3(p * 2.03 + 7.1) + 0.15 * n3(p * 4.11 + 3.3) + 0.08 * n3(p * 8.3 + 1.7); }
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float pw(float x, float y) { return pow(abs(x), y); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }
float g1(float x, float s) { return exp(-(x / s) * (x / s)); }
float pulse_at(vec3 p) { return 0.8 + 0.2 * sin(TIME * 1.7 - p.y * 4.0 + 4.0 * n3(p * 2.0)); }

// muscle drawn into the skin (the mesh carries the forms; this shades them so they read from across a map):
// x = how much a groove darkens it (1 none), y = how much a muscle's crown catches the light
vec2 muscle(vec3 p) {
	float ax = abs(p.x);
	float y = p.y;
	if (ax > 0.25 || y < 1.12 || y > 1.9) { return vec2(1.0, 0.0); }
	float dz = p.z - zc_tab(y);
	float fr = smoothstep(-0.02, 0.03, dz);
	float bk = smoothstep(0.02, -0.03, dz);
	float groove = 0.0;
	float crown = 0.0;
	float lo = 1.595 + 0.045 * smoothstep(0.07, 0.19, ax);
	groove += 0.9 * g1(y - lo + 0.006, 0.012) * smoothstep(0.21, 0.17, ax) * fr;
	groove += 0.6 * g1(ax, 0.006) * smoothstep(1.56, 1.6, y) * smoothstep(1.86, 1.8, y) * fr;
	crown += g1(ax - 0.09, 0.05) * g1(y - 1.68, 0.055) * fr;
	float ab = smoothstep(1.24, 1.3, y) * smoothstep(1.6, 1.56, y) * fr;
	groove += 0.75 * g1(ax, 0.0048) * ab;
	groove += 0.55 * (g1(y - 1.497, 0.006) + g1(y - 1.417, 0.006) + 0.7 * g1(y - 1.338, 0.007)) * smoothstep(0.08, 0.06, ax) * ab;
	groove += 0.65 * g1(ax - 0.075, 0.007) * ab;
	float row = 0.0;
	for (int i = 0; i < 3; i++) { row += g1(y - (1.535 - 0.08 * float(i)), 0.024); }
	crown += 0.75 * row * g1(ax - 0.037, 0.019) * ab;
	float side = smoothstep(0.11, 0.15, ax) * smoothstep(1.4, 1.48, y) * smoothstep(1.7, 1.62, y) * (1.0 - 0.6 * bk);
	float rib = 0.5 + 0.5 * cos((y + 0.25 * (ax - 0.12)) * 6.2832 / 0.034);
	groove += 0.4 * smoothstep(0.55, 1.0, rib) * side;
	crown += 0.3 * smoothstep(0.6, 0.0, rib) * side;
	groove += 0.7 * g1(ax, 0.007) * smoothstep(1.2, 1.28, y) * smoothstep(1.88, 1.8, y) * bk;
	vec2 sb = vec2((ax - 0.092) / 0.058, (y - 1.71) / 0.088);
	float e = length(sb);
	groove += 0.65 * g1(e - 1.0, 0.12) * smoothstep(0.2, -0.5, sb.y + 0.4 * sb.x) * bk;
	crown += 0.8 * smoothstep(1.0, 0.2, e) * bk;
	crown += 0.5 * g1(ax - 0.037, 0.021) * smoothstep(1.2, 1.3, y) * smoothstep(1.62, 1.5, y) * bk;
	return vec2(1.0 - 0.55 * clamp(groove, 0.0, 1.0), clamp(crown, 0.0, 1.0));
}

// his skin: dark charcoal-violet, smooth and hard, a faint mottle and a fine grain; warmer and lighter on the crowns
vec3 hide(vec3 p) {
	float m = fbm(p * 22.0);
	vec3 c = mix(skin_dark_col, skin_col, 0.75 + 0.25 * smoothstep(0.25, 0.8, m));
	c *= 0.93 + 0.1 * n3(p * 260.0);
	return c;
}

// screen-space bump from a height (metres) in the rest frame (infernal_dragon_head.gd's)
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V); vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N); vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 nb = normalize(abs(det) * N - gv + N * 1e-9);
	return normalize(mix(N, nb, smoothstep(0.35, 0.75, dot(nb, N))));
}

// cracks in his hide: where two irregular cells meet (the two nearest feature points, on the integer hash), only in
// patches; 0..1 how much crack here
float cracks(vec3 p) {
	vec3 q = p * 24.0;
	vec3 i = floor(q);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 c = i + vec3(float(x), float(y), float(z));
				uint h = ih3(ivec3(c));
				vec3 o = vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
				float d = length(c + o - q);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
	}
	float e = 1.0 - smoothstep(0.0, 0.06, d2 - d1);
	return e * smoothstep(0.42, 0.62, n3(p * 6.0 + 3.0));
}

// The sigil on the plate over his breastbone: a ring round a tongue of flame rising from its foot, six small crescents
// round it opening outward (curved strokes only). 0..1 how much line here.
float sigil(vec3 p) {
	vec2 q = vec2(p.x, p.y - 1.665);
	float w = 0.0026;
	float r = band(length(q) - 0.031, w);
	float fy = (q.y + 0.022) / 0.042;
	float fw = 0.013 * sin(3.1416 * clamp(fy, 0.0, 1.0)) * (1.0 - 0.45 * clamp(fy, 0.0, 1.0)) + 0.0005;
	float flx = q.x - 0.004 * sin(fy * 5.0);
	r = max(r, band(abs(flx) - fw, w * 0.9) * step(0.0, fy) * step(fy, 1.0));
	for (int i = 0; i < 6; i++) {
		float an = 6.2832 * (float(i) + 0.5) / 6.0;
		vec2 dir = vec2(cos(an), sin(an));
		vec2 cq = q - dir * 0.046;
		r = max(r, band(length(cq) - 0.0075, w * 0.8) * step(0.0, dot(cq, dir) + 0.002));
	}
	return r;
}

// The runes on his front: lines that follow his muscles' borders (glowing like the picture's orange seams), down his
// breastbone to a sigil (a ring round a tongue of flame), hooks curling off the ends. 0..1 how much line here.
float runes(vec3 p) {
	float ax = abs(p.x);
	float y = p.y;
	if (y < 1.24 || y > 1.88 || ax > 0.23) { return 0.0; }
	float dz = p.z - zc_tab(y);
	float fr = smoothstep(0.02, 0.05, dz);
	if (fr <= 0.0) { return 0.0; }
	float w = 0.0026;
	float r = 0.0;
	// down the breastbone, broken by the sigil
	float sy = 1.665;
	r = max(r, band(ax, w) * smoothstep(1.3, 1.33, y) * smoothstep(1.86, 1.83, y) * smoothstep(0.035, 0.04, abs(y - sy)));
	// the sigil: a ring, and a tongue of flame inside it rising from its foot
	vec2 q = vec2(p.x, y - sy);
	r = max(r, band(length(q) - 0.031, w));
	float fy = (q.y + 0.022) / 0.042;
	float fw = 0.013 * sin(3.1416 * clamp(fy, 0.0, 1.0)) * (1.0 - 0.45 * clamp(fy, 0.0, 1.0)) + 0.0005;
	float flx = q.x - 0.004 * sin(fy * 5.0);
	r = max(r, band(abs(flx) - fw, w * 0.9) * step(0.0, fy) * step(fy, 1.0));
	// under each pectoral: the line along its lower edge, rising toward the armpit and hooking up at the end
	float lo = 1.595 + 0.045 * smoothstep(0.07, 0.19, ax) - 0.004;
	r = max(r, band(y - lo, w) * smoothstep(0.045, 0.06, ax) * smoothstep(0.19, 0.17, ax));
	vec2 hk = vec2(ax - 0.17, y - (lo + 0.028));
	r = max(r, band(length(hk) - 0.028, w) * step(hk.x, 0.0) * step(0.0, hk.y + 0.006) * smoothstep(0.024, 0.014, hk.x + 0.03));
	// over the collarbones: arcs out from the top of the breastbone
	float cy = 1.83 - 0.6 * pw(ax, 1.6);
	r = max(r, band(y - cy, w) * smoothstep(0.012, 0.03, ax) * smoothstep(0.15, 0.13, ax));
	// on the belly: a chevron of short hooks either side of the middle, between the abdominals
	for (int i = 0; i < 2; i++) {
		float by = 1.5 - 0.08 * float(i);
		vec2 bq = vec2(ax - 0.062, y - by);
		r = max(r, band(length(bq) - 0.018, w * 0.9) * step(0.0, -bq.x) * step(0.0, bq.y));
	}
	return r * fr;
}

// ---- the grin (prismatic_fiend_head.gd's curves)
float mm(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float lift(float x) { float m = mm(x); return SMIRK * m + 0.003 * smoothstep(0.78, 1.0, abs(m)); }
float mouth_top(float x) { float m = mm(x); return MOUTH_Y + 0.0046 + (MOUTH_UP - 0.0046) * m * m + lift(x); }
float mouth_bot(float x) { float m = mm(x); return MOUTH_Y - 0.0095 + (MOUTH_UP + 0.0095) * pw(m, 1.7) + lift(x); }
float lip_top(float x) { float m = mm(x); return mouth_top(x) + 0.0032 * pw(max(1.0 - m * m, 0.0), 0.5); }
float lip_bot(float x) { float m = mm(x); return mouth_bot(x) - 0.0042 * pw(max(1.0 - m * m, 0.0), 0.6); }

// an almond eye burning orange, hotter at its heart, the ghost of a slit; q in the eye's own frame
vec4 eye(vec2 q, float side, out vec3 em) {
	em = vec3(0.0);
	float t = clamp(q.x / EYE_W, -1.0, 1.0);
	float k = max(1.0 - t * t, 0.0);
	float up = 0.0074 * pw(k, 0.75) + 0.0014 * t;
	float lo = -0.0044 * pw(k, 0.9) + 0.0008 * t;
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - EYE_W);
	float cov = inside(din + 0.0004);
	vec3 col = vec3(0.0);
	if (din < 0.004) {
		float mid = (up + lo) * 0.5;
		float r = length(vec2((q.x - 0.002 * side) / EYE_W, (q.y - mid) / max(up - lo, 1e-4) * 1.6));
		col = mix(eye_hot_col, eye_col, smoothstep(0.1, 0.9, r));
		col = mix(col, rune_col * vec3(0.9, 0.4, 0.3), smoothstep(0.8, 1.2, r));
		float px = q.x - 0.002 * side;
		float slit = inside(abs(px) - 0.0007 * (1.0 - smoothstep(0.0, 0.006, abs(q.y - mid))) - 0.0002);
		slit *= step(abs(q.y - mid), 0.005);
		col = mix(col, eye_col * 0.45, slit * 0.6);
		float fl = 0.9 + 0.1 * sin(TIME * 6.0 + side * 2.0) * sin(TIME * 2.7);
		em = lin(col) * mix(3.4, 1.4, slit) * fl * cov;
	}
	float lash = band(q.y - up - 0.0011, 0.0011) * (1.0 - smoothstep(EYE_W * 0.95, EYE_W * 1.12, abs(q.x)));
	col = mix(col, skin_dark_col * 0.4, lash);
	cov = max(cov, lash);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout vec3 emit, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// the sockets: dark round the eyes
	float cs = cos(EYE_TILT);
	float sn = sin(EYE_TILT);
	vec2 e0 = vec2(ax - EYE.x, f.y - EYE.y);
	vec2 q = vec2(e0.x * cs + e0.y * sn, -e0.x * sn + e0.y * cs);
	float sock = exp(-pw(q.x / 0.028, 2.0) - pw(q.y / 0.017, 2.0));
	c = mix(c, skin_dark_col * 0.5, sock * 0.65);
	// the eyes' light on the brow, the cheeks and the bridge of the nose
	float spill = exp(-pw(q.x / 0.032, 2.0) - pw((q.y - 0.002) / 0.021, 2.0));
	emit += lin(eye_col) * spill * 0.18;
	vec3 em;
	vec4 e = eye(q, side, em);
	c = mix(c, e.rgb, e.a);
	emit = mix(emit, em, e.a);
	if (e.a > 0.5) { rough = 0.25; spec = 0.4; }
	// dark slit nostrils
	vec2 nq = vec2(ax - 0.009, f.y - NOSE_Y + 0.0062);
	nq = vec2(nq.x * 0.8 + nq.y * 0.6, -nq.x * 0.6 + nq.y * 0.8);
	float nos = inside(length(nq / vec2(0.0036, 0.0013)) - 1.0);
	c = mix(c, skin_dark_col * 0.2, nos);
	// the grin
	float mx = f.x / MOUTH_W;
	float am = abs(mx);
	float yt = mouth_top(f.x);
	float yb = mouth_bot(f.x);
	float in_m = step(am, 1.0);
	float lips = (inside(f.y - lip_top(f.x)) * inside(yt - f.y) + inside(lip_bot(f.x) - f.y) * inside(f.y - yb)) * in_m;
	c = mix(c, skin_dark_col * 0.6, lips * 0.8);
	if (lips > 0.5) { rough = 0.35; spec = 0.5; }
	float od = max(f.y - yt, yb - f.y);
	float in_o = inside(od) * in_m;
	if (in_o > 0.0) {
		// a row of pointed teeth above and below meeting, a long fang either side of each (the canines), the hot glow
		// of his throat in the gaps
		float hgt = max(yt - yb, 1e-4);
		float per = 0.0064 * (1.0 - 0.3 * am * am);
		float u = fract(f.x / per + 0.5);
		float tri = 1.0 - abs(u * 2.0 - 1.0);
		float u2 = fract(f.x / per);
		float tri2 = 1.0 - abs(u2 * 2.0 - 1.0);
		float upper = inside((yt - f.y) - hgt * 0.5 * tri - 0.0006);
		float lower = inside((f.y - yb) - hgt * 0.44 * tri2 - 0.0006);
		// the fangs: long and curved, reaching past the middle to the other lip
		float fx = ax - 0.024;
		float fang_u = inside(abs(fx + 0.0015 * (yt - f.y) / hgt) - 0.0026 * clamp((f.y - (yt - hgt * 0.95)) / (hgt * 0.95), 0.0, 1.0));
		fang_u *= step(yt - hgt * 0.95, f.y);
		float fx2 = ax - 0.015;
		float fang_l = inside(abs(fx2) - 0.002 * clamp((yb + hgt * 0.8 - f.y) / (hgt * 0.8), 0.0, 1.0)) * step(f.y, yb + hgt * 0.8);
		float tooth = max(max(upper, lower), max(fang_u, fang_l)) * (1.0 - smoothstep(0.88, 1.0, am));
		float fire = n3(vec3(f.x * 600.0, f.y * 600.0 - TIME * 4.0, TIME));
		vec3 throat = mix(rune_col, rune_hot_col, 0.3 + 0.5 * fire);
		throat = mix(throat, mouth_col, smoothstep(0.55, 1.0, am));
		vec3 tc = tooth_col * (0.78 + 0.22 * smoothstep(0.0, 0.8, max(tri * upper, tri2 * lower)));
		c = mix(c, mix(throat * 0.3, tc, tooth), in_o);
		emit = mix(emit, lin(throat) * (1.6 + 0.9 * fire) * (1.0 - tooth) * (1.0 - 0.6 * am) + lin(rune_col) * tooth * 0.08, in_o);
		if (in_o > 0.5) { rough = mix(0.8, 0.3, tooth); spec = mix(0.1, 0.5, tooth); }
	}
	// the grin's creases
	float s = ax - (0.03 + 0.032 * smoothstep(-0.026, -0.07, f.y));
	float wy = smoothstep(-0.018, -0.03, f.y) * smoothstep(-0.09, -0.07, f.y);
	c *= 1.0 - 0.35 * exp(-pw(s / 0.0022, 2.0)) * wy;
	// the brow's knot darker, the cheekbones' crowns catching the light
	c *= 1.0 - 0.25 * exp(-pw(f.x / 0.012, 2.0) - pw((f.y - EYE.y - 0.02) / 0.012, 2.0));
	c = mix(c, skin_hi_col, 0.22 * exp(-pw((ax - 0.07) / 0.02, 2.0) - pw((f.y + 0.004) / 0.01, 2.0)));
	return c;
}

// the scalp under the crest's tongues: dark, rough hide with embers glowing in its cracks, combed back with the fire
// (no ring: the tongues themselves make the crest)
vec3 cap(vec3 p, inout vec3 emit, inout float rough) {
	vec3 q = p - DC;
	float sa = at2(q.x, q.z);
	float a = fbm(vec3(q.x * 40.0, q.y * 30.0, q.z * 26.0 + TIME * 0.25));
	float k = n3(vec3(q.x * 70.0, q.y * 60.0, q.z * 50.0 - TIME * 0.4));
	float crack = smoothstep(0.08, 0.0, abs(a - 0.5)) * 0.8 + 0.4 * smoothstep(0.75, 0.95, k);
	vec3 hot = mix(rune_col, rune_hot_col, smoothstep(0.4, 0.9, k));
	vec3 c = mix(skin_dark_col * 0.75, skin_col * 0.6, 0.35 * a);
	emit += lin(hot) * crack * (0.55 + 0.25 * sin(TIME * 1.3 + sa * 5.0));
	rough = 0.8;
	return c;
}

// a rune inlay's glow: the rainbow flowing along it
vec3 inlay(float along, float seed) {
	return rb(along * 0.6 + seed - TIME * 0.18);
}

void fragment() {
	vec3 c = skin_col;
	vec3 emit = vec3(0.0);
	float rough = 0.5;
	float spec = 0.45;
	float rim = 0.3;
	if (part < 0.5 || (part < 1.5 && vc.a < 0.75)) {
		c = hide(rp);
		vec2 mu = muscle(rp);
		c *= mu.x;
		c = mix(c, skin_hi_col, 0.32 * mu.y);
		// a rough hide, cracked in patches (the cracks a little darker, felt by the light)
		float ck = cracks(rp);
		NORMAL = bump(NORMAL, VERTEX, 0.0011 * fbm(rp * 85.0) + 0.0005 * n3(rp * 260.0) - 0.0014 * ck);
		c *= 1.0 - 0.4 * ck;
		// the runes, glowing orange and breathing slowly; the skin round them warmed
		float r = runes(rp);
		float breath = 0.75 + 0.25 * sin(TIME * 1.4 + 0.6 * sin(TIME * 0.37));
		vec3 rc = mix(rune_col, rune_hot_col, 0.35 + 0.3 * n3(rp * 80.0 + TIME * 0.4));
		c = mix(c, rc * 0.5, r);
		emit += lin(rc) * r * 2.6 * breath;
		emit += lin(rune_col) * 0.05 * smoothstep(0.0, 1.0, r) * breath;
		rough = 0.7 - 0.08 * mu.y;
		spec = 0.34;
		// where the neck rises out of the shoulders: matte, no shine to draw a ring round it
		float nb = smoothstep(1.84, 1.88, rp.y) * smoothstep(1.97, 1.93, rp.y) * smoothstep(0.17, 0.12, abs(rp.x));
		spec *= 1.0 - 0.45 * nb;
		rough = mix(rough, 0.7, 0.6 * nb);
	} else if (part < 1.5) {
		vec3 q = rp - DC;
		float line = hl_tab(at2(abs(q.x), q.z));
		float wob = 0.006 * (n3(rp * 90.0) - 0.5) + 0.005 * (n3(rp * 23.0) - 0.5);
		float e1 = smoothstep(line - 0.012, line + 0.006, q.y + wob);
		float e2 = smoothstep(line + 0.0, line + 0.03, q.y + wob);
		c = hide(rp);
		rough = 0.6;
		spec = 0.34;
		NORMAL = bump(NORMAL, VERTEX, 0.0007 * fbm(rp * 110.0) + 0.0003 * n3(rp * 300.0));
		bool front = q.z > 0.02 && q.y > -0.17 && abs(q.x) < 0.15;
		if (front && e1 < 0.99) {
			c = face(c, rp, emit, rough, spec);
		}
		// toward the crest the hide darkens, scorched (soft: no ring)
		c = mix(c, skin_dark_col * 0.7, smoothstep(line - 0.03, line + 0.01, q.y + wob) * 0.6);
		if (e2 > 0.0) {
			vec3 e_cap = vec3(0.0);
			float r_cap = 0.7;
			vec3 cf = cap(rp, e_cap, r_cap);
			c = mix(c, cf, e2);
			emit = mix(emit, e_cap, e2);
			rough = mix(rough, r_cap, e2);
			spec = mix(spec, 0.2, e2);
		}
		// the ears: a warm glow through the thin of them
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (abs(rp.x) > 0.105) {
			float thin = smoothstep(0.015, 0.07, length(eq));
			c = mix(c, rim_col * 0.35, thin * 0.35 * smoothstep(0.105, 0.13, abs(rp.x)));
		}
	} else if (part < 2.5) {
		// ---- dark plate: blackened steel, brushed, the light running along its edges in a dull bronze trim; a rune
		// inlay down its middle and along its rim burning with the rainbow
		float along = uv2v.x;
		float across = uv2v.y;
		float aa = abs(across);
		vec3 base = metal_col * (0.8 + 0.35 * fbm(rp * 40.0));
		base *= 0.92 + 0.12 * n3(vec3(rp.x * 400.0, rp.y * 40.0, rp.z * 400.0));
		float trim = max(smoothstep(0.82, 0.9, aa), max(smoothstep(0.06, 0.0, along), smoothstep(0.92, 0.99, along)));
		c = mix(base, trim_col * 0.75, trim);
		// the inlay: ONE rune seam down the middle of a plate that carries one (COLOR.a 1), a line broken by small
		// crescents off either side, curling into a hook at each end; the rainbow flowing along it. No rings, no rims.
		vec2 sq = vec2(along * 3.0, across);
		float a0 = 0.15 * 3.0;
		float a1 = 0.85 * 3.0;
		float inl = band(across, 0.03) * step(a0, sq.x) * step(sq.x, a1);
		vec2 hk0 = sq - vec2(a0, -0.16);
		inl = max(inl, band(length(hk0) - 0.16, 0.03) * step(hk0.x, 0.0));
		vec2 hk1 = sq - vec2(a1, 0.16);
		inl = max(inl, band(length(hk1) - 0.16, 0.03) * step(0.0, hk1.x));
		float sp = (sq.x - a0) / (a1 - a0) * 4.0 + 0.5;
		float ci = floor(sp);
		float sd = mod(ci, 2.0) < 1.0 ? 1.0 : -1.0;
		vec2 cq = vec2((fract(sp) - 0.5) * (a1 - a0) / 4.0, across - sd * 0.12);
		inl = max(inl, band(length(cq) - 0.08, 0.026) * step(0.0, sd * cq.y + 0.01) * step(0.5, ci) * step(ci, 3.5));
		inl *= step(0.75, vc.a);
		// the belt's great plate: a seam inset round its shield outline, across its top and down its middle
		if (vc.a > 0.85 && vc.a < 0.95) {
			float o = band(aa - 0.66, 0.05) * smoothstep(0.08, 0.14, along) * smoothstep(0.97, 0.9, along);
			o = max(o, band(along - 0.12, 0.03) * step(aa, 0.68));
			o = max(o, band(across, 0.045) * step(0.12, along) * step(along, 0.78));
			inl = o;
		}
		vec3 ic = inlay(along + aa * 0.3, vc.r);
		c = mix(c, ic * 0.4, inl);
		emit += lin(ic) * inl * 2.4 * pulse_at(rp);
		// the plate over his breastbone carries his orange sigil instead
		if (vc.a > 0.55 && vc.a < 0.65) {
			float r = sigil(rp);
			float breath = 0.75 + 0.25 * sin(TIME * 1.4 + 0.6 * sin(TIME * 0.37));
			vec3 rc = mix(rune_col, rune_hot_col, 0.35 + 0.3 * n3(rp * 80.0 + TIME * 0.4));
			c = mix(c, rc * 0.5, r);
			emit += lin(rc) * r * 2.6 * breath;
			inl = max(inl, r);
		}
		rough = mix(0.42, 0.32, trim);
		spec = 0.7;
		METALLIC = mix(0.35, 0.6, trim) * (1.0 - inl);
		rim = 0.2;
	} else if (part < 3.5) {
		// horns, claws and spikes: a ram's horn ringed with ridges and grooves, a thread of rainbow fire smouldering in the
		// grooves toward the tip; claws glossy black; armour spikes blackened steel to a pale point
		float t = uv2v.x;
		if (vc.a > 0.75) {
			float rr = sin(t * 190.0 + 2.0 * n3(rp * 30.0));
			NORMAL = bump(NORMAL, VERTEX, 0.0024 * (0.5 + 0.5 * rr) * (1.0 - 0.6 * t));
			float ridge = 0.5 + 0.5 * rr;
			c = mix(horn_col, horn_hi_col, 0.25 * ridge + 0.4 * smoothstep(0.6, 1.0, t));
			c *= 0.78 + 0.3 * n3(rp * vec3(300.0, 60.0, 300.0));
			float groove = smoothstep(-0.8, -0.98, rr) * smoothstep(0.35, 0.75, t) * (0.5 + 0.5 * sin(t * 9.0 - TIME * 1.5));
			vec3 hc = rb(t * 0.8 - TIME * 0.15);
			c = mix(c, hc * 0.3, groove * 0.3);
			emit += lin(hc) * groove * 0.12 * pulse_at(rp);
			rough = 0.5 - 0.2 * ridge;
			spec = 0.5;
		} else if (vc.a > 0.4) {
			c = mix(claw_col * 1.6, claw_col, t);
			rough = 0.18;
			spec = 0.7;
		} else {
			c = mix(metal_col, metal_hi_col, smoothstep(0.4, 1.0, t)) * (0.85 + 0.25 * n3(rp * 200.0));
			c = mix(c, trim_col * 0.7, smoothstep(0.12, 0.0, t));
			rough = 0.3;
			spec = 0.7;
			METALLIC = 0.6;
		}
	} else if (part < 4.5) {
		// ---- the loincloth: dark maroon cloth, a coarse weave, torn ragged at the hem, the torn edge burning with
		// rainbow fire (the flame's hue flowing along it), soot above it. UV.x across, UV.y down; COLOR.r a seed,
		// COLOR.g where its hem is (in UV.y).
		float u = uvv.x;
		float v = uvv.y;
		float seed = vc.r * 17.0;
		float weave = 0.5 + 0.25 * sin(rp.y * 1300.0) * sin((rp.x + rp.z) * 1300.0);
		float m = fbm(rp * 26.0 + seed);
		c = mix(cloth_col, cloth_hi_col, 0.25 + 0.4 * m) * (0.85 + 0.25 * weave);
		c *= 0.85 + 0.25 * n3(vec3(u * 90.0 + seed, v * 6.0, 0.0));
		float ta = u * 7.0 + 1.3 * n3(vec3(u * 4.0, seed, 0.0));
		float tooth = abs(fract(ta) - 0.5) * 2.0;
		float hem = vc.g - (0.04 + 0.16 * n3(vec3(floor(ta), seed, 1.0))) * tooth - 0.03 * n3(vec3(u * 40.0, v * 9.0, seed));
		// a torn hole or two up in it (its distance field: > 0 inside the hole)
		float hf = n3(vec3(u * 5.0, v * 4.0, seed + 5.0)) + 0.04 * (n3(vec3(u * 30.0, v * 30.0, seed)) - 0.5);
		float hole = -1.0;
		float burn = max(v - hem, hole);
		if (burn > 0.0) { discard; }
		float d = -burn;
		float fl = n3(vec3(u * 18.0 + seed, v * 10.0 - TIME * 2.2, TIME * 0.5));
		vec3 fc = rb(u * 1.2 + seed * 0.1 - TIME * 0.2 + 0.25 * fl);
		float edge = 1.0 - smoothstep(0.0, 0.012 + 0.03 * fl, d);
		c = mix(c, skin_dark_col * 0.4, (1.0 - smoothstep(0.0, 0.07, d)) * 0.8);
		c = mix(c, fc * 0.5, edge);
		emit += lin(mix(fc, vec3(1.0, 0.95, 0.85), 0.25 * edge)) * edge * (2.2 + 1.2 * fl);
		emit += lin(fc) * (1.0 - smoothstep(0.0, 0.03, d)) * 0.15;
		rough = 0.88;
		spec = 0.15;
		rim = 0.15;
	} else if (part < 5.5) {
		// ---- the glaive: a blackened haft bound in leather; the blade dark steel, a rune channel down its middle and
		// its edges burning with the rainbow; the fittings dull bronze
		float t = uv2v.x;
		float a = uv2v.y;
		if (vc.a > 0.75) {
			float aa = abs(a);
			c = metal_col * (0.85 + 0.3 * fbm(rp * 50.0));
			c = mix(c, metal_hi_col, 0.35 * smoothstep(0.55, 0.85, aa));
			float fire = n3(vec3(t * 30.0 - TIME * 2.5, a * 4.0, TIME * 0.7));
			vec3 fc = rb(t * 0.9 + 0.12 * a - TIME * 0.25);
			float edge = smoothstep(0.72 - 0.15 * fire, 0.97, aa);
			float chan = band(a, 0.06) * smoothstep(0.04, 0.12, t) * smoothstep(0.82, 0.7, t);
			c = mix(c, fc * 0.45, max(edge, chan));
			emit += lin(mix(fc, vec3(1.0, 0.95, 0.85), 0.3 * edge)) * (edge * (2.0 + 1.4 * fire) + chan * 1.8) * pulse_at(rp);
			rough = 0.3;
			spec = 0.7;
			METALLIC = 0.6 * (1.0 - edge);
		} else if (vc.a > 0.25) {
			c = trim_col * (0.7 + 0.3 * n3(rp * 200.0));
			rough = 0.35;
			spec = 0.7;
			METALLIC = 0.7;
		} else {
			float wrap = 0.5 + 0.5 * sin(t * 520.0 + uvv.x * 6.2832);
			float bands = step(0.5, fract(t * 7.0));
			c = mix(haft_col, leather_col * (0.75 + 0.35 * wrap), bands);
			rough = 0.7;
			spec = 0.3;
		}
	} else {
		// ---- leather: straps, the belt; dark, a little worn at the edges
		c = leather_col * (0.75 + 0.35 * fbm(rp * 60.0));
		c *= 0.9 + 0.12 * n3(rp * 400.0);
		rough = 0.66;
		spec = 0.3;
	}
	ALBEDO = lin(c);
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = emit;
	RIM = rim;
	RIM_TINT = 0.6;
}
"""

# Flames: ribbons of fire (see tongue()). Turned to face the camera about their own direction, bent up toward the sky by
# `rise`, swaying and flickering; drawn as a stylized flame: a full belly low down licking up to a wavering point, an
# inner tongue of hotter fire in it, white-gold at the root; the top breaks into licks, and now and then a lick breaks
# away above the tip and rises, shrinking, until it's gone. Its colour is the rainbow running up it from a warm heart
# (orange, yellow, green, blue, violet at the tips) and flowing upward as it burns. Unshaded, soft-edged.
const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform float bright = 1.5;
varying vec2 uvv;
varying float seed;
varying float heat;

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(vec2 p) {
	ivec2 c = ivec2(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) + 2654435769u));
	return float(h & 16777215u) / 16777215.0;
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
$RAINBOW

void vertex() {
	uvv = UV;
	seed = COLOR.r * 61.0;
	heat = COLOR.b;
	float rise = COLOR.g;
	float t = UV.y;
	float L = UV2.y;
	vec3 axis = normalize(NORMAL);
	vec3 upm = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	VERTEX += upm * rise * L * t * t * 0.75;
	vec3 dir = normalize(axis + upm * rise * 1.5 * t);
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 across = cross(dir, cam - VERTEX);
	if (dot(across, across) < 1e-10) { across = vec3(1.0, 0.0, 0.0); }
	across = normalize(across);
	float w = sin(TIME * 3.3 + seed + t * 4.5) * 0.6 + sin(TIME * 5.9 + seed * 1.7 + t * 7.0) * 0.4;
	VERTEX += across * (UV2.x * (1.0 + 0.12 * sin(TIME * 4.1 + seed * 3.0)) + w * 0.08 * L * t * t);
	VERTEX += dir * L * 0.07 * t * sin(TIME * 2.6 + seed * 2.1);
}

void fragment() {
	float v = uvv.y;
	float u = uvv.x * 2.0 - 1.0;
	float t = TIME;
	float a = n2(vec2(u * 1.3 + seed, v * 2.6 - t * 2.3));
	float b = n2(vec2(u * 2.9 - seed * 0.7, v * 5.0 - t * 3.6));
	u += (a - 0.5) * 0.7 * v;
	float vb = v / 0.8;
	float wid = (vb < 0.28 ? pow(max(sin(1.5708 * vb / 0.28), 0.0), 0.6) : pow(max(1.0 - vb, 0.0) / 0.72, 0.8)) * (0.86 + 0.28 * (b - 0.5));
	float body = wid - abs(u);
	float brk = n2(vec2(u * 2.2 + seed * 3.1, v * 4.0 - t * 3.0));
	body -= smoothstep(0.4, 1.0, vb) * (brk - 0.38) * 0.55;
	float ph = fract(t * 0.8 + seed * 0.37);
	float lv = 0.8 + 0.22 * ph;
	float lr = 0.11 * (1.0 - ph);
	vec2 ld = vec2((uvv.x * 2.0 - 1.0) - 0.25 * sin(seed + ph * 4.0), (v - lv) * 2.4);
	float lick = lr - length(ld * vec2(1.0, 0.7));
	float shape = max(body, lick * 1.5);
	if (shape < -0.06) { discard; }
	float vi = v / 0.55;
	float wi = (vi < 0.3 ? pow(max(sin(1.5708 * vi / 0.3), 0.0), 0.6) : pow(max(1.0 - vi, 0.0) / 0.7, 0.9)) * 0.5;
	float inner = wi - abs(u * (1.0 + 0.2 * (a - 0.5)));
	float hb = clamp(body / max(wid, 0.08), 0.0, 1.0);
	float h = mix(0.15, 0.55, hb) * (1.0 - 0.6 * vb) + heat * 0.25;
	h = max(h, smoothstep(-0.02, 0.08, inner) * (0.55 + 0.25 * heat));
	h = max(h, (1.0 - smoothstep(0.0, 0.16, v)) * 0.9 * clamp(1.0 - abs(u) * 1.2, 0.0, 1.0));
	// the rainbow up the flame, flowing upward; deeper and darker at the outside, paler in the inner tongue
	float hue = 0.02 + 0.98 * pow(max(v, 0.0), 1.7) + 0.08 * (a - 0.5) + 0.05 * sin(t * 0.45 + seed * 0.3);
	vec3 hc = spectrum(hue);
	vec3 deep = spectrum(hue - 0.03) * 0.55;
	vec3 c = mix(deep, hc, smoothstep(0.08, 0.32, h));
	c = mix(c, mix(hc, vec3(1.0, 0.96, 0.86), 0.45), smoothstep(0.42, 0.72, h));
	c = mix(c, vec3(1.0, 0.97, 0.9), smoothstep(0.8, 0.98, h));
	if (lick > body) { c = mix(hc, vec3(1.0, 0.96, 0.86), smoothstep(0.0, 0.06, lick) * 0.5); }
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * bright;
	ALPHA = smoothstep(-0.06, 0.06, shape) * (0.92 - 0.25 * smoothstep(0.6, 1.0, v)) * smoothstep(0.0, 0.06, v);
}
"""
