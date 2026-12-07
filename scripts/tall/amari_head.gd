# Amari's head (Dec 7: Ted asked for better men's faces; his reference photos gave only general traits, so this is an
# ORIGINAL face, no one's likeness): the friendliest face in the game. A man's head for the tall men's figure
# (tall_figure_m.gd, M), the same scale, neck and build approach as tall_head_m.gd (HEAD_C / HEAD_R, its squared jaw at
# about 116 degrees, the figure's neck with its Adam's apple), but a face of its own, in its own shader:
#   - deep warm brown skin; high cheekbones; a strong squared jaw and a defined chin (a soft U, never a V: Ted's note);
#   - a big, bright open smile: full lips parted over a row of clean upper teeth (painted, recessed a little behind the
#     lips), the cheeks lifted into smile lines at the nose's wings, crinkles at the eyes' outer corners;
#   - dark brown, kind eyes, a little deep-set under a strong brow ridge and straight dark brows; the lower lids lifted
#     by the smile;
#   - a broad nose with rounded nostrils;
#   - close-cropped black hair: a thin shell over the scalp with a crisp, straight line-up at the front, sharp corners
#     at the temples and sideburns down into the beard; a fade at the sides and the nape (the shell barely off the skin
#     there, dense up top, the skin showing through lower down). Shell and skin are painted by one function of the rest
#     position (SHADER's scalp() and beard_sd()), so where they cross there is no seam;
#   - a neatly trimmed short black beard: a moustache joined round the mouth's corners to a full short beard along the
#     jaw and chin, its cheek line crisp, a clean margin round the lips, a neat neckline. The beard is the skin pushed
#     out a few millimetres where it grows (no separate shell: no edges to z-fight), painted short and coily.
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#
#   add(sk, role, palette)   the head, ears, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull()                   head and hair points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
#   surface(dir)             the skin's surface point the way `dir` points from HEAD_C (model space)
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
	"skin": "#a37c63",
	"hair": "#382d29", "hair_dark": "#120e0d", "hair_light": "#8c847e",
	"eyes": "#6a3a1a", "eyes_ring": "#1f1009",
	"brows": "#1e1612", "lashes": "#0b0807", "lids": "#6e4230",
	"lips": "#7a4238", "lips_low": "#975a4c", "blush": "#b8664c",
	"teeth": "#f5f0e6", "mouth": "#3a1310",
}

const P_SKIN := 0.0
const P_HAIR := 1.0

# Where the face's features are (from HEAD_C).
const EYE := Vector2(0.0445, 0.0078)
const EYE_W := 0.0238
const NOSE_Y := -0.036
const MOUTH_Y := -0.069       # the smile's middle line (the corners rise 8.4 mm above it)
const MOUTH_W := 0.033
const CHIN_Y := -0.121
const CHIN_LO := -0.128
const CHIN_TIP := 0.75
const CHIN_FILL := 0.13
const EAR := Vector3(0.111, -0.02, -0.024)

# The painted hairline (the line-up and the fade's lower edge) by the angle round the head (0 the front, PI the back):
# straight across the forehead, a sharp corner at each temple, short sideburns down to the beard, round over the ears,
# a low tapered nape.
const HAIRLINE := [[0.0, 0.081], [0.4, 0.08], [0.62, 0.077], [0.72, 0.072], [0.8, 0.058], [0.95, 0.05], [1.07, 0.045],
		[1.17, -0.01], [1.3, -0.02], [1.42, -0.02], [1.5, 0.03], [1.62, 0.036], [1.85, 0.03], [2.1, -0.01], [2.45, -0.058],
		[2.8, -0.084], [3.1416, -0.09]]
# Where the fade reaches the top's full density (at the front the line-up: no fade).
const FADE_TOP := [[0.0, 0.081], [0.4, 0.08], [0.62, 0.077], [0.72, 0.072], [0.9, 0.052], [1.2, 0.042], [1.7, 0.05],
		[2.2, 0.03], [2.7, 0.0], [3.1416, -0.01]]

# Model-space rest points.
const ANCHORS := {
	"ear_l": Vector3(0.119, 2.058, -0.01), "ear_r": Vector3(-0.119, 2.058, -0.01),
	"brow": Vector3(0.0, 2.13, 0.172), "chin": Vector3(0.0, 1.969, 0.162),
	"crown": Vector3(0.0, 2.29, 0.0), "nape": Vector3(0.0, 2.0, -0.075),
}

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	K.put(sk, "Amari_Skin", _skin_mesh(), one)
	K.put(sk, "Amari_Hair", _hair_mesh(), one)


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
# m = x / MOUTH_W. The opening runs between mouth_top (the upper lip's lower edge) and mouth_bot (the lower lip's upper
# edge), meeting at the corners (m = 1) 8.4 mm above MOUTH_Y: a broad smile, wide open in the middle.

static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func mouth_top(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y + 0.0038 + 0.0046 * m * m


static func mouth_bot(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y - 0.0062 + 0.0146 * m * m


# The upper lip's top (its border with the skin, a soft cupid's bow) and the lower lip's bottom.
static func lip_top(x: float) -> float:
	var m := _m(x)
	var ax := absf(x)
	var bow := 0.0054 + 0.0008 * exp(-pow((ax - 0.0056) / 0.0032, 2.0)) - 0.0006 * exp(-pow(x / 0.0022, 2.0))
	return mouth_top(x) + bow * pow(maxf(1.0 - m * m, 0.0), 0.55)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mouth_bot(x) - 0.007 * pow(maxf(1.0 - m * m, 0.0), 0.6)


# The smile line from the nose's wing down past the mouth's corner: its |x| at height y (from HEAD_C).
static func fold_x(y: float) -> float:
	return 0.026 + 0.018 * smoothstep(-0.03, -0.074, y)


# ---------------- the beard (the same mask is in SHADER) ----------------
# Signed distance (roughly, metres of face) inside the beard: > 0 where it grows.
static func beard_sd(q: Vector3) -> float:
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(ax, q.z)
	# a short boxed beard: under a crisp cheek line rising from beside the chin, along the jaw, into the sideburns
	var sd_a := (-0.086 + 0.094 * pow(smoothstep(0.4, 1.32, az), 3.2)) - y
	# the moustache over the upper lip, carried down past the mouth's corners into the goatee on the chin
	var mr := minf(ax / MOUTH_W, 1.3)
	var mtop := minf(NOSE_Y - 0.0112, lip_top(q.x) + 0.0105 * (1.0 - 0.4 * mr * mr))
	var ex := ax / (MOUTH_W + 0.0062)
	var ey := (y - MOUTH_Y + 0.004) / 0.052
	var sd_b := minf(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035)
	# the sideburns, down in front of the ears to the jaw
	var sd := maxf(sd_a, sd_b)
	# a clean margin round the lips: narrow over the upper lip, wider at the corners and under the lower lip
	var dy := maxf(y - lip_top(q.x), lip_bot(q.x) - y)
	var dl := maxf(dy, ax - MOUTH_W)
	var margin := lerpf(0.0024, 0.0007, smoothstep(MOUTH_Y - 0.003, MOUTH_Y + 0.004, y)) + 0.0006 * smoothstep(0.75, 1.0, ax / MOUTH_W)
	sd = minf(sd, dl - margin)
	# a neat neckline, clear of the neck
	var nz := q.z + DC.z - M.neck_zc(q.y + DC.y)
	var dn := Vector2(q.x, nz / 1.05).length() - 0.074
	sd = minf(sd, dn - 0.013)
	# the sideburns stop in front of the ears
	sd = minf(sd, (1.44 + 0.05 * smoothstep(0.01, -0.03, y) + 0.12 * smoothstep(-0.045, -0.095, y) - az) * 0.1)
	return sd


# How far the beard stands off the skin there (0 outside it).
static func beard_th(q: Vector3) -> float:
	var sd := beard_sd(q)
	if sd <= 0.0:
		return 0.0
	var ax := absf(q.x)
	var th := 0.0017 + 0.0012 * g2(q.x, q.y - CHIN_Y - 0.004, 0.03, 0.03)
	th -= 0.0006 * smoothstep(-0.03, 0.005, q.y)                                                   # the sideburns
	th -= 0.0006 * smoothstep(MOUTH_Y - 0.004, MOUTH_Y + 0.006, q.y) * (1.0 - smoothstep(0.036, 0.05, ax))   # the moustache
	return maxf(th, 0.001) * smoothstep(0.0, 0.003, sd)


# ---------------- the jaw (tall_head_m.gd's mandible: squared, about 116 degrees) ----------------
const JAW_G := Vector2(-0.004, -0.094)
const JAW_MP := 20.0
const JAW_RT := 6.0
const JAW_W := 0.093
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
	var d_front := _smax(z - (POG.x - 11.0 * lo * lo), z - (POG.x + 0.002 - 0.5 * (y - POG.y)), 0.014)
	var zr := JAW_G.x - (y - JAW_G.y) * tan(rt)
	var w := JAW_W * (0.93 + 0.07 * smoothstep(-0.05, -0.095, y)) * lerpf(0.7, 1.0, smoothstep(zr - 0.02, zr + 0.003, z))
	var d_lat := (ax - w * K.curve(JAW_U, z)) * 0.9
	var d := _smax(d_low, d_front, 0.03)
	d = _smax(d, d_lat, 0.011)
	return maxf(maxf(d, y - 0.012), -0.08 - z)


# The head's surface the way `d` points (from HEAD_C): the face, the jaw joined on, the beard over them.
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
	var r := _smax(t0, (lo + hi) * 0.5, 0.024)
	p = u * r
	# the chin: a soft pad either side of the middle (the beard rounds over it)
	if d.z > 0.2:
		var cy := p.y - CHIN_Y
		p.z += 0.0012 * (g2(p.x - 0.013, cy, 0.011, 0.011) + g2(p.x + 0.013, cy, 0.011, 0.011)) * smoothstep(0.2, 0.6, d.z)
	return p + u * beard_th(p)


# The face (everything but the lower jaw) the way `d` points (from HEAD_C).
static func _base_r(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.85 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	# the skull: flatter sides, a full round back of the head, narrowing a little over the temples to the crown
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.06 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.06 * smoothstep(0.0, 0.75, d.y)
	p.z *= 1.0 + 0.07 * back * exp(-pow((d.y - 0.12) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	p.z *= 1.0 - 0.03 * front * smoothstep(0.3, 0.8, d.y)
	p.y *= 1.0 - 0.055 * smoothstep(0.5, 1.0, d.y)
	# temples
	p.x *= 1.0 - 0.05 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.3) / 0.22, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: holding its width down to a real angle under each ear, then in to a broad chin
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.3, 1.0, low), 1.6)
	p.x *= 1.0 - 0.45 * nar * (0.45 + 0.55 * front) - 0.04 * pow(low, 3.0) * front
	p.x *= 1.0 - 0.17 * smoothstep(0.02, 0.62, low) * (0.4 + 0.6 * front)
	# lean cheeks under the high cheekbones (shallow: the smile lifts them)
	p.x *= 1.0 - 0.05 * exp(-pow((low - 0.46) / 0.26, 2.0)) * exp(-pow((d.z - 0.45) / 0.5, 2.0))
	p.z *= 1.0 - 0.06 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.42, -0.3, d.z) * (1.0 - 0.5 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.53 * lift_u * smoothstep(-0.2, -0.8, d.y)
	# the angle of the jaw, fuller out under the ear, and its plane carried forward toward the chin
	var jaw := exp(-pow((d.y + 0.7) / 0.2, 2.0)) * exp(-pow((d.z - 0.05) / 0.38, 2.0))
	p.x += 0.011 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	var ridge := exp(-pow((low - 0.76) / 0.12, 2.0)) * smoothstep(-0.25, 0.1, d.z) * (1.0 - smoothstep(0.3, 0.55, d.z))
	p.x += 0.006 * signf(d.x) * ridge * smoothstep(0.25, 0.55, absf(d.x))
	# the chin: broad, a soft U
	var tip := CHIN_TIP * (1.0 - smoothstep(CHIN_LO, CHIN_LO + 0.065, p.y)) * smoothstep(0.2, 0.6, d.z)
	p.x *= 1.0 + tip + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.02, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.07 * smoothstep(0.35, 0.95, absf(d.x))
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
		var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.006, MOUTH_Y + 0.011, y)
		z += 0.0008 * exp(-pow((ax - 0.0042) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
		# the mouth: the teeth's arch carries it forward; full lips parted over the teeth, the teeth a little behind them
		z += 0.0105 * g2(x, y - MOUTH_Y + 0.004, 0.033, 0.022)
		z += 0.0090 * g2(x, y + 0.084, 0.032, 0.03)
		var m := clampf(x / MOUTH_W, -1.3, 1.3)
		var yt := mouth_top(x)
		var yu := lip_top(x)
		var hu := maxf((yu - yt) * 0.5, 0.0006)
		z += 0.0030 * exp(-pow((y - yt - hu) / (hu + 0.0016), 2.0)) * exp(-pow(m / 1.02, 8.0))       # upper lip
		var yb := mouth_bot(x)
		var yl := lip_bot(x)
		var hl := maxf((yb - yl) * 0.5, 0.0006)
		z += 0.0042 * exp(-pow((y - yb + hl) / (hl + 0.0016), 2.0)) * exp(-pow(m / 0.96, 8.0))       # lower lip
		var od := maxf(y - yt, yb - y)
		z -= 0.0024 * (1.0 - smoothstep(-0.0025, 0.0008, od)) * exp(-pow(m / 1.0, 8.0))               # the opening
		z -= 0.0017 * g2(ax - MOUTH_W - 0.0012, y - MOUTH_Y - 0.0084, 0.0045, 0.005)                   # the corners
		z -= 0.0016 * g2(x, y - lip_bot(0.0) + 0.0055, 0.015, 0.0034)                                  # under the lip
		# the smile: the cheeks lifted into round apples, ending in a soft crease along the smile line
		var s := ax - fold_x(y)
		var wy := smoothstep(-0.02, -0.032, y) * smoothstep(-0.09, -0.074, y)
		z += 0.0052 * g2(ax - 0.053, y + 0.032, 0.022, 0.019) * lerpf(1.0, smoothstep(-0.002, 0.007, s), wy)
		z -= 0.0007 * exp(-pow(s / 0.0026, 2.0)) * wy
		# the eyes, a little deep-set: a deeper socket under a strong, straight brow ridge; the lower lids lifted by the
		# smile
		z -= 0.0086 * g2(ax - EYE.x, y - EYE.y, 0.024, 0.016)
		z += 0.0048 * g2(ax - EYE.x, y - EYE.y, 0.016, 0.0102)
		z += 0.0084 * g2(ax - EYE.x * 0.85, y - EYE.y - 0.029, 0.042, 0.0105)
		z += 0.0034 * g2(x, y - EYE.y - 0.022, 0.016, 0.012)
		z += 0.0014 * g2(ax - EYE.x - 0.002, y - EYE.y + 0.0095, 0.015, 0.004)
		# high cheekbones running back to the temple
		z += 0.0038 * g2(ax - 0.063, y + 0.002, 0.024, 0.013)
		z += 0.0032 * g2(ax - 0.079, y - 0.004, 0.02, 0.01)
		p.x += 0.0048 * signf(x) * g2(ax - 0.077, y - 0.001, 0.026, 0.016)
		z -= 0.0010 * g2(ax - 0.07, y + 0.058, 0.028, 0.028)
		p.z += z * f
	return p


# ---------------- the hair ----------------

# The shell over the scalp: under the skin below HAIRLINE, crossing it just over that line, then standing a short
# crop's depth off it (a few millimetres at the line-up, barely off the skin low in the fade, fuller over the top).
# SHADER paints it and the skin under it with the same function of the rest position (scalp()), so wherever the two
# cross the colour is the same: no seam, however they cross.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var az := atan2(absf(p.x), p.z)
	var line := K.profile(HAIRLINE, az)
	var top := maxf(K.profile(FADE_TOP, az), line + 0.004)
	var mm := smoothstep(line - 0.0025, line + 0.0025, p.y)
	var fr := smoothstep(0.3, 0.85, d.z)
	var side_v := 0.0006 + 0.0042 * smoothstep(line, top + 0.03, p.y)
	var front_v := 0.0028 + 0.0024 * smoothstep(line, line + 0.03, p.y)
	var vol := lerpf(side_v, front_v, fr) + 0.001 * smoothstep(0.5, 0.95, d.y)
	return p + d * lerpf(-0.005, vol, mm)


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HAIR)
	var pts := PackedVector3Array()
	var lat := 22
	var lon := 72
	var rows := []
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var dir := Vector3(sin(ph), 0, cos(ph))
		var want := K.profile(HAIRLINE, minf(ph, TAU - ph)) - 0.007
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
			var e := lerpf(e0, PI * 0.5, pow(v, 1.6))
			var p: Vector3 = DC + _cap_r(dir * cos(e) + Vector3.UP * sin(e))
			rows[i].append(p)
			pts.append(p)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# ---------------- the head: skin, ears, neck ----------------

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
	M.neck(b, 2.04, 21, 48)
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


# ---------------- the material ----------------

static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	return K.material("amari_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
	var consts := "const vec3 DC = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\nconst vec3 EAR = %s;\n" \
			% [_v3(DC), EYE.x, EYE.y, EYE_W, _v3(DC + EAR)]
	consts += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float CHIN_Y = %.5f;\n" \
			% [NOSE_Y, MOUTH_Y, MOUTH_W, CHIN_Y]
	consts += _table("HL", HAIRLINE) + _table("HE", FADE_TOP)
	consts += "float hl_tab(float az) {\n\tfloat y = HL_Y[0];\n\tfor (int i = 0; i < %d; i++) { if (az > HL_A[i]) { float k = clamp((az - HL_A[i]) / (HL_A[i + 1] - HL_A[i]), 0.0, 1.0); y = mix(HL_Y[i], HL_Y[i + 1], k * k * (3.0 - 2.0 * k)); } }\n\treturn y;\n}\n" % (HAIRLINE.size() - 1)
	consts += "float he_tab(float az) {\n\tfloat y = HE_Y[0];\n\tfor (int i = 0; i < %d; i++) { if (az > HE_A[i]) { float k = clamp((az - HE_A[i]) / (HE_A[i + 1] - HE_A[i]), 0.0, 1.0); y = mix(HE_Y[i], HE_Y[i + 1], k * k * (3.0 - 2.0 * k)); } }\n\treturn y;\n}\n" % (FADE_TOP.size() - 1)
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 blush_col; uniform vec3 teeth_col; uniform vec3 mouth_col;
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
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

// ---- the mouth (amari_head.gd's curves)
float mm(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float mouth_top(float x) { float m = mm(x); return MOUTH_Y + 0.0038 + 0.0046 * m * m; }
float mouth_bot(float x) { float m = mm(x); return MOUTH_Y - 0.0062 + 0.0146 * m * m; }
float lip_top(float x) {
	float m = mm(x);
	float bow = 0.0054 + 0.0008 * exp(-pw((abs(x) - 0.0056) / 0.0032, 2.0)) - 0.0006 * exp(-pw(x / 0.0022, 2.0));
	return mouth_top(x) + bow * pw(max(1.0 - m * m, 0.0), 0.55);
}
float lip_bot(float x) { float m = mm(x); return mouth_bot(x) - 0.007 * pw(max(1.0 - m * m, 0.0), 0.6); }
float fold_x(float y) { return 0.026 + 0.018 * smoothstep(-0.03, -0.074, y); }

// ---- the beard's mask (amari_head.gd's beard_sd)
float neck_zc(float y) { return -0.006 + 0.012 * (y - 1.84) / 0.2; }
float beard_sd(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	float sd_a = (-0.086 + 0.094 * pw(smoothstep(0.4, 1.32, az), 3.2)) - y;
	float mr = min(ax / MOUTH_W, 1.3);
	float mtop = min(NOSE_Y - 0.0112, lip_top(q.x) + 0.0105 * (1.0 - 0.4 * mr * mr));
	float ex = ax / (MOUTH_W + 0.0062);
	float ey = (y - MOUTH_Y + 0.004) / 0.052;
	float sd_b = min(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035);
	float sd = max(sd_a, sd_b);
	float dy = max(y - lip_top(q.x), lip_bot(q.x) - y);
	float dl = max(dy, ax - MOUTH_W);
	float margin = mix(0.0024, 0.0007, smoothstep(MOUTH_Y - 0.003, MOUTH_Y + 0.004, y)) + 0.0006 * smoothstep(0.75, 1.0, ax / MOUTH_W);
	sd = min(sd, dl - margin);
	float nz = q.z + DC.z - neck_zc(q.y + DC.y);
	float dn = length(vec2(q.x, nz / 1.05)) - 0.074;
	sd = min(sd, dn - 0.013);
	sd = min(sd, (1.44 + 0.05 * smoothstep(0.01, -0.03, y) + 0.12 * smoothstep(-0.045, -0.095, y) - az) * 0.1);
	return sd;
}

// short, tight black hair: fine coils, a soft sheen
vec3 coils(vec3 p, float lit) {
	float s1 = 760.0;
	float fw = length(fwidth(p)) * s1;
	float n1 = mix(n3(p * s1), 0.5, smoothstep(0.4, 1.2, fw));
	float n2 = n3(p * 300.0 + 7.0);
	vec3 col = mix(hair_dark_col, hair_col * 1.25, 0.35 + 0.65 * n2);
	col *= 0.75 + 0.5 * n1;
	col = mix(col, hair_light_col * 0.6, lit * smoothstep(0.6, 0.95, n1) * 0.45);
	return col;
}

vec3 skin_base(vec3 p) { return skin_col * (0.97 + 0.05 * n3(p * 140.0)); }

// the hair on the scalp (the skin's paint and the shell's, the same): the line-up crisp, the fade under the top dense up
// high and the skin showing through lower down at the sides and the nape
vec4 scalp(vec3 p, vec3 q) {
	float az = at2(abs(q.x), q.z);
	float line = hl_tab(az);
	float top = he_tab(az);
	float dl = q.y - line;
	float fw = max(fwidth(dl), 1e-5);
	float hl = smoothstep(-0.0003 - fw, 0.0005 + fw, dl);
	float lo_a = mix(0.9, 0.6, smoothstep(1.35, 1.75, az)) + 0.1 * (1.0 - smoothstep(0.6, 0.8, az)) - 0.08 * smoothstep(2.4, 3.0, az);
	float fade = mix(lo_a, 1.0, smoothstep(line, max(top, line + 0.004), q.y));
	float grain = 0.75 + 0.5 * n3(p * 1600.0);
	float a = clamp(fade * mix(grain, 1.0, fade * fade), 0.0, 1.0);
	return vec4(coils(p, 0.3 + 0.7 * smoothstep(0.03, 0.12, q.y)), hl * a);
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
	// warmth in the lifted cheeks
	float bl = exp(-pw((ax - 0.054) / 0.02, 2.0) - pw((f.y + 0.03) / 0.016, 2.0));
	c = mix(c, blush_col, bl * 0.08);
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
	// the smile lines: a soft crease from the nose's wings down past the corners of the mouth, lit on the cheek's side
	float s = ax - fold_x(f.y);
	float wy = smoothstep(-0.026, -0.034, f.y) * smoothstep(-0.088, -0.074, f.y);
	c *= 1.0 - 0.2 * exp(-pw(s / 0.0018, 2.0)) * wy;
	c = mix(c, c * 1.1, exp(-pw((s - 0.006) / 0.0045, 2.0)) * wy);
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
	// brows: strong, straight and dark, sitting low over the eye, drawn as fine hairs
	vec2 bq = vec2(ax - EYE.x + 0.0015, f.y - EYE.y - 0.0205);
	float bt = bq.x / 0.028;
	float arch = 0.0012 * exp(-pw((bt - 0.35) / 0.7, 2.0)) - 0.0016 * smoothstep(0.6, 1.1, bt) + 0.0004 * bt;
	float by = bq.y - arch;
	float bw = mix(0.0054, 0.0016, smoothstep(-0.1, 1.05, bt)) * (0.7 + 0.3 * smoothstep(-1.1, -0.55, bt));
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
	// the mouth: a broad open smile, the upper teeth showing between full lips
	float mx = f.x / MOUTH_W;
	float yt = mouth_top(f.x);
	float yb = mouth_bot(f.x);
	float yu = lip_top(f.x);
	float yl = lip_bot(f.x);
	float am = abs(mx);
	float in_m = step(am, 1.0);
	// the lips (the upper a shade darker, the lower fuller and warmer, a soft light on it)
	float up_l = inside(f.y - yu) * inside(yt - f.y) * in_m;
	float lo_l = inside(yl - f.y) * inside(f.y - yb) * in_m;
	vec3 lu = lips_col * (0.9 + 0.12 * smoothstep(yt, yu, f.y));
	c = mix(c, lu, up_l * 0.92);
	vec3 ll = mix(lips_low_col, lips_col, smoothstep(yb - 0.002, yb, f.y) * 0.6);
	ll = mix(ll, ll * 1.22, exp(-pw((f.x + 0.003) / 0.008, 2.0) - pw((f.y - (yb + yl) * 0.5) / 0.0016, 2.0)) * 0.5);
	c = mix(c, ll, lo_l * 0.92);
	if (lo_l > 0.4 || up_l > 0.4) { rough = 0.32; spec = 0.5; }
	// the opening: the upper teeth, their edges following the lower lip's curve; the mouth dark under them and in its
	// corners
	float od = max(f.y - yt, yb - f.y);
	float in_o = inside(od) * in_m;
	if (in_o > 0.0) {
		float te = MOUTH_Y - 0.0036 + 0.0114 * mx * mx;
		// round the arch: each tooth a little narrower toward the corners (as seen)
		float aa = ax;
		float b0 = 0.0;
		float b1 = 0.0075;
		float k = 0.0;
		float bnd[6] = float[6](0.0075, 0.0137, 0.019, 0.0236, 0.0274, 0.0305);
		for (int i = 0; i < 6; i++) { if (aa > bnd[i]) { b0 = bnd[i]; k = float(i + 1); } }
		b1 = k < 5.5 ? bnd[int(min(k, 5.0))] : 0.034;
		float tw = clamp((aa - b0) / max(b1 - b0, 1e-4), 0.0, 1.0);
		float xg = min(abs(aa - b0), abs(aa - b1));
		vec3 tc = teeth_col * (0.9 + 0.12 * sin(tw * 3.1416));
		// the incisors' edges a touch translucent; the canines' tips rounding to a point (only just)
		float edge_y = te + 0.0006 * (1.0 - sin(tw * 3.1416)) * step(0.5, k);
		tc = mix(tc, tc * vec3(0.86, 0.9, 0.96), smoothstep(edge_y + 0.0018, edge_y, f.y) * 0.4);
		tc *= 1.0 - 0.55 * band(xg, 0.00022) * 0.6;
		tc *= 1.0 - 0.5 * smoothstep(0.45, 1.0, am);
		tc *= 1.0 - 0.38 * smoothstep(-0.0028, 0.0, f.y - yt);
		float tooth = inside(edge_y - f.y);
		vec3 dark = mouth_col * (1.0 - 0.4 * smoothstep(0.3, 0.9, am));
		// a glimpse of the lower teeth's tips just over the lower lip, in the middle
		float lower_t = inside(yb + 0.0012 - f.y) * (1.0 - smoothstep(0.25, 0.55, am));
		dark = mix(dark, teeth_col * 0.45, lower_t * 0.35);
		vec3 mc = mix(dark, tc, tooth);
		mc = mix(mc, mouth_col * 0.6, smoothstep(0.72, 0.98, am));
		c = mix(c, mc, in_o);
		if (in_o > 0.5) { rough = 0.75; spec = 0.12; }
		if (tooth * in_o > 0.5 && am < 0.6) { rough = 0.3; spec = 0.45; }
	}
	// the line round the opening, and the corners tucked in
	c = mix(c, mouth_col * 0.9, band(od, 0.00035) * in_m * 0.6);
	vec2 cq = vec2(ax - MOUTH_W, f.y - (MOUTH_Y + 0.0084));
	c = mix(c, mouth_col, inside(length(cq / vec2(1.0, 1.3)) - 0.0011) * 0.7);
	c *= 1.0 - 0.12 * exp(-pw((ax - MOUTH_W - 0.0028) / 0.0026, 2.0) - pw((f.y - MOUTH_Y - 0.0084) / 0.0036, 2.0));
	// the soft shade under the lower lip
	c *= 1.0 - 0.1 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - lip_bot(0.0) + 0.0035) / 0.0025, 2.0));
	spec = mix(spec, 0.55, exp(-pw((ax - 0.068) / 0.02, 2.0) - pw((f.y + 0.004) / 0.012, 2.0)) * 0.6);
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
	// a soft velvet fuzz on hair and beard at grazing angles (short hair catching the light round its outline)
	float fuzz = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.5);
	vec3 q = rp - DC;
	float hair_a = 0.0;
	vec3 hair_c = vec3(0.0);
	bool neck = vcol.a < 0.75;
	if (part < 0.5) {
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
	} else {
		// the hair's shell: painted as the skin under it is (beard and scalp), so where the two cross there is no seam
		c = skin_base(rp);
	}
	{
		if (!neck) {
			// the beard: short, neat, a crisp edge
			float bsd = beard_sd(q);
			float fwb = max(fwidth(bsd), 1e-5);
			float beard = smoothstep(-0.0002 - fwb, 0.0007 + fwb, bsd);
			if (beard > 0.0) {
				// the edge's last half millimetre a little broken (hair, not paint)
				beard *= mix(0.55 + 0.6 * n3(rp * 2200.0), 1.0, smoothstep(0.0, 0.0012, bsd));
				hair_a = clamp(beard, 0.0, 1.0);
				hair_c = coils(rp, 0.9) * (0.9 + 0.15 * smoothstep(0.0, 0.004, bsd));
			}
			// the hair on the skin (the shell over it is painted the same)
			if (q.y > -0.15) {
				vec4 h = scalp(rp, q);
				hair_c = mix(hair_c, h.rgb, h.a);
				hair_a = max(hair_a, h.a);
			}
		}
	}
	if (hair_a > 0.0) {
		vec3 hc = hair_c + hair_light_col * fuzz * 0.16;
		c = mix(c, hc, hair_a);
		rough = mix(rough, 0.85, hair_a);
		spec = mix(spec, 0.14, hair_a);
		rim = mix(rim, 0.45, hair_a);
		back = mix(back, hair_col * 0.2, hair_a);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
