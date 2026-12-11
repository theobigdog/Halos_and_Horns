# Boop's head (boop.gd, the messenger angel; Dec 11, Ted's "one more" pair). An ORIGINAL face, no one's likeness (a
# nod through theme only: no real face is modelled). Built on amari_head.gd's proven men's head through its first
# copy, rowan_head.gd (Amari's skull, face proportions, squared jaw at about 116 degrees, cheeks, eyes, the figure's
# neck with its Adam's apple, the same HEAD_C / HEAD_R so crowns and halos fit the same), with these changes:
#   - warm fair skin, a ruddy flush over the nose and cheeks (a man who is outdoors all day on his rounds);
#   - friendly blue-grey eyes with the faint crinkles of someone who laughs a lot; thick brown brows;
#   - a big lopsided grin: closed lips, his left corner drawn well up with a crease beside it, the right only a little;
#   - a scruffy beard: the skin pushed out where it grows (amari_head.gd's way: no shell, no edges to z-fight), uneven
#     and clumpy, fullest on the chin, with a stubble fringe running up past its ragged cheek line and down his throat
#     (beard_sd / beard_th here, the same mask in SHADER);
#   - shaggy, messy sandy-brown hair: Rowan's shell made fuller and lumpier all round (no tidy taper), his locks lifted
#     every which way on top, a ragged fringe over his forehead, tufts over the ears and a scraggly fringe at the nape
#     flicking out over his collar (HANGS, _hang).
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#
#   add(sk, role, palette)   the head, ears, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull()                   head and hair points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
#   surface(dir)             the skin's surface point the way `dir` points from HEAD_C (model space)
#   neck_skin(y)             his neck's (or the torso sheath's) radius at y: the shirt collar stands on it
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
	"skin": "#e7b996",
	"tan": "#dc9c7c",
	"hair": "#a87c52", "hair_dark": "#4a321c", "hair_light": "#f0d49c",
	"eyes": "#6f93b0", "eyes_ring": "#283848", "hazel": "#8d7e5a",
	"brows": "#4a3220", "lashes": "#1d140c", "lids": "#b47c64",
	"lips": "#bc7264", "lips_low": "#c98476", "blush": "#e08f78",
	"mouth": "#5a2c26", "stubble": "#5a4028", "beard": "#a07046",
}

const P_SKIN := 0.0
const P_HAIR := 1.0      # the shell over the scalp
const P_LOCK := 2.0      # the lifted locks at the front
const P_STRAND := 3.0    # loose strands

# Where the face's features are (from HEAD_C).
const EYE := Vector2(0.0445, 0.0078)
const EYE_W := 0.0236
const NOSE_Y := -0.036
const MOUTH_Y := -0.0715      # the closed mouth's line at its middle
const MOUTH_W := 0.0305
const GRIN_L := 0.0062        # his left corner drawn well up by this
const GRIN_R := 0.0016        # his right, a little
const CHIN_Y := -0.121
const CHIN_LO := -0.128
const CHIN_TIP := 0.3
const CHIN_FILL := 0.08
const EAR := Vector3(0.111, -0.02, -0.024)

# The hairline by the angle round the head (0 the front, PI the back): a natural line across the forehead, a little
# higher over the outer brows (a gentle M), the temples' corners, short sideburns to about the ear's middle, round over
# the ears, a low tapered nape.
const HAIRLINE := [[0.0, 0.081], [0.2, 0.083], [0.4, 0.093], [0.55, 0.096], [0.68, 0.088], [0.8, 0.067],
		[0.92, 0.05], [1.05, 0.038], [1.15, 0.008], [1.25, -0.006], [1.36, -0.008], [1.46, 0.012], [1.56, 0.032],
		[1.85, 0.03], [2.1, -0.01], [2.45, -0.058], [2.8, -0.084], [3.1416, -0.09]]
# Where the taper reaches the hair's full density (at the front the long hair: no taper).
const FADE_TOP := [[0.0, 0.081], [0.4, 0.093], [0.55, 0.096], [0.72, 0.09], [0.9, 0.07], [1.2, 0.062],
		[1.7, 0.066], [2.2, 0.05], [2.7, 0.02], [3.1416, 0.01]]

# Model-space rest points.
const ANCHORS := {
	"ear_l": Vector3(0.119, 2.058, -0.01), "ear_r": Vector3(-0.119, 2.058, -0.01),
	"brow": Vector3(0.0, 2.13, 0.172), "chin": Vector3(0.0, 1.969, 0.166),
	"crown": Vector3(0.0, 2.3, 0.0), "nape": Vector3(0.0, 2.0, -0.075),
}

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	K.put(sk, "Boop_Skin", _skin_mesh(), one)
	K.put(sk, "Boop_Hair", _hair_mesh(), one)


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


# ---------------- the beard (the same mask is in SHADER's beard_sd) ----------------
# Where the stubble's cheek line runs by the angle round the face (az from the front).
static func cheek_line(az: float) -> float:
	return -0.064 + 0.018 * smoothstep(0.4, 0.85, az) + 0.026 * smoothstep(0.8, 1.15, az) + 0.026 * smoothstep(1.1, 1.32, az)


# Signed distance (roughly, metres of face) inside the beard: > 0 where it grows. A ragged cheek line a little under
# the stubble's (so a fringe of stubble shows above it), a moustache over the upper lip joined down past the mouth's
# corners, the lips kept clear, a scruffy neckline under the jaw, stopping in front of the ears.
static func beard_sd(q: Vector3) -> float:
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(ax, q.z)
	var sd := cheek_line(az) - 0.006 - y
	var mtop := minf(NOSE_Y - 0.0105, lip_top(q.x) + 0.0105)
	var ex := ax / (MOUTH_W + 0.0075)
	var ey := (y - MOUTH_Y + 0.004) / 0.05
	sd = maxf(sd, minf(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035))
	var dy := maxf(y - lip_top(q.x), lip_bot(q.x) - y)
	var dl := maxf(dy, ax - MOUTH_W)
	sd = minf(sd, dl - 0.0016)
	var nz := q.z + DC.z - M.neck_zc(q.y + DC.y)
	var dn := Vector2(q.x, nz / 1.05).length() - 0.074
	sd = minf(sd, dn - 0.011)
	sd = minf(sd, (1.45 + 0.1 * smoothstep(-0.03, -0.09, y) - az) * 0.1)
	return sd


# How far the beard stands off the skin there (0 outside it): uneven clumps, fullest on the chin, thin at the
# sideburns and over the lip.
static func beard_th(q: Vector3) -> float:
	var sd := beard_sd(q)
	if sd <= 0.0:
		return 0.0
	var ax := absf(q.x)
	var az := atan2(ax, q.z)
	var th := 0.0032 + 0.0042 * g2(q.x, q.y - CHIN_Y + 0.004, 0.034, 0.03)
	th -= 0.0012 * smoothstep(-0.035, 0.0, q.y)                                                     # the sideburns
	th -= 0.0016 * smoothstep(MOUTH_Y - 0.006, MOUTH_Y + 0.004, q.y) * (1.0 - smoothstep(0.036, 0.05, ax))   # the moustache
	var clump := K.noise2(az * 9.0 + (1.7 if q.x < 0.0 else 0.0), q.y * 70.0) - 0.5
	th *= 1.0 + 0.55 * clump
	return maxf(th, 0.0012) * smoothstep(0.0, 0.004, sd)


# The neck's radius at y (the torso's sheath under it, down where that is wider): the collar stands on this.
static func neck_skin(y: float) -> float:
	return maxf(K.curve(M.NECK, minf(y, 2.04)), M.neck_base_r(y) if y < 1.94 else 0.0)


# ---------------- the jaw (tall_head_m.gd's mandible: squared, about 116 degrees) ----------------
const JAW_G := Vector2(-0.004, -0.094)
const JAW_MP := 20.0
const JAW_RT := 6.0
const JAW_W := 0.087
const POG := Vector2(0.146, -0.113)
const JAW_U := [[-0.04, 1.0], [0.0, 1.0], [0.04, 0.86], [0.08, 0.63], [0.11, 0.45], [0.135, 0.36], [0.17, 0.24]]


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
	# the chin: square, two soft pads either side of the middle, carried a little forward
	if d.z > 0.2:
		var cy := p.y - CHIN_Y
		var f := smoothstep(0.2, 0.6, d.z)
		p.z += 0.0017 * (g2(p.x - 0.0145, cy, 0.011, 0.011) + g2(p.x + 0.0145, cy, 0.011, 0.011)) * f
		p.z += 0.003 * g2(p.x, cy - 0.004, 0.02, 0.014) * f
	# the scruffy beard over it all (amari_head.gd's way: the skin itself pushed out)
	return p + p.normalized() * beard_th(p)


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
	p.x *= 1.0 - 0.21 * smoothstep(0.0, 0.85, low) * (0.62 + 0.38 * front)
	# the cheeks under the cheekbones: only just leaner (no hollow)
	p.x *= 1.0 - 0.018 * exp(-pow((low - 0.46) / 0.26, 2.0)) * exp(-pow((d.z - 0.45) / 0.5, 2.0))
	p.z *= 1.0 - 0.06 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.42, -0.3, d.z) * (1.0 - 0.5 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.53 * lift_u * smoothstep(-0.2, -0.8, d.y)
	# the angle of the jaw, fuller out under the ear, and its plane carried forward toward the chin
	var jaw := exp(-pow((d.y + 0.7) / 0.2, 2.0)) * exp(-pow((d.z - 0.05) / 0.38, 2.0))
	p.x += 0.007 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	var ridge := exp(-pow((low - 0.76) / 0.12, 2.0)) * smoothstep(-0.25, 0.1, d.z) * (1.0 - smoothstep(0.3, 0.55, d.z))
	p.x += 0.004 * signf(d.x) * ridge * smoothstep(0.25, 0.55, absf(d.x))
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
		# the nose: straight and strong, a defined bridge from between the brows to a firm tip; neat wings
		var nb := smoothstep(0.034, 0.01, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := smoothstep(0.014, NOSE_Y + 0.004, y)
		z += (0.0072 + 0.0075 * rise) * exp(-pow(x / (0.0066 + 0.0028 * rise), 2.0)) * nb
		z += 0.0092 * g2(x, y - NOSE_Y - 0.0016, 0.0088, 0.0078)                                   # the tip
		z += 0.0032 * (g2(x - 0.013, y - NOSE_Y + 0.003, 0.0062, 0.0056) + g2(x + 0.013, y - NOSE_Y + 0.003, 0.0062, 0.0056))
		p.x += 0.0012 * signf(x) * g2(ax - 0.0146, y - NOSE_Y + 0.003, 0.0055, 0.0055) * f
		z -= 0.0016 * g2(x, y - NOSE_Y + 0.0106, 0.015, 0.0028)                                      # tucked under it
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
		z += 0.0097 * g2(ax - EYE.x * 0.85, y - EYE.y - 0.029, 0.042, 0.0105)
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


# ---------------- the hair ----------------

# How much of the long top a direction is (1 the top and the front's long hair, 0 the taper at the sides and nape).
# The same weight is in SHADER (top_w).
static func _top_w(d: Vector3, y: float, line: float) -> float:
	var az := atan2(absf(d.x), d.z)
	return maxf(smoothstep(0.4, 0.66, d.y), smoothstep(0.95, 0.6, az) * smoothstep(line - 0.002, line + 0.009, y))


# The shell over the scalp: under the skin below HAIRLINE, crossing it just over that line; at the sides and the nape a
# short taper's depth off the skin (barely off it low down), and over the top the long hair standing well off the
# skull, fullest at the front where it lifts away from the hairline and is swept back. SHADER paints it and the skin
# under it with the same function of the rest position, so wherever the two cross the colour is the same.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var az := atan2(absf(p.x), p.z)
	var line := K.profile(HAIRLINE, az)
	var top := maxf(K.profile(FADE_TOP, az), line + 0.004)
	var mm := smoothstep(line - 0.003, line + 0.003, p.y)
	# (shaggy: full at the sides and the back too, no taper, and lumpy all over)
	var side_v := 0.0055 + 0.0095 * smoothstep(line, top + 0.02, p.y)
	var top_v := 0.011 + 0.016 * smoothstep(-0.7, 0.85, d.z) + 0.002 * smoothstep(0.6, 0.95, d.y)
	top_v += 0.004 * exp(-pow((d.z - 0.5) / 0.3, 2.0)) * smoothstep(0.45, 0.8, d.y)
	var vol := lerpf(side_v, top_v, _top_w(d, p.y, line))
	vol *= 0.78 + 0.44 * K.noise2(az * 4.2 + (3.1 if d.x < 0.0 else 0.0), d.y * 5.5)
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
	var lon := 84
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
	# the lifted locks at the front, swept back over the top
	for L in LOCKS:
		b.group()
		_lock(b, L, pts)
	# two loose strands out of place
	for S in STRANDS:
		b.group()
		_strand(b, S)
	# the shag: a ragged fringe, tufts over the ears, a scraggly fringe at the nape flicking out
	for i in HANGS.size():
		b.group()
		_hang(b, HANGS[i], i, pts)
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# [where across the front (radians round, + his left), how far back (radians), half width, lift, tone seed]
const LOCKS := [
	[-0.42, 0.95, 0.0125, 0.0034, 0.15], [-0.2, 1.05, 0.0135, 0.0042, 0.62], [0.02, 1.1, 0.014, 0.0046, 0.33],
	[0.24, 1.02, 0.013, 0.004, 0.81], [0.44, 0.9, 0.0118, 0.0032, 0.47], [-0.08, 0.8, 0.011, 0.0036, 0.9],
	[0.14, 0.78, 0.0105, 0.0034, 0.05],
]


# A point over the shell: `a` round from the front (as the locks' first number), `t` 0..1 back from the hairline.
static func _over_shell(a: float, s0: float, t: float, back_len: float, lift: float) -> Vector3:
	var dir := Vector3(sin(a), 0.0, cos(a))
	var e := s0 + t * back_len
	# (past straight up the lock goes on back over the crown: the same plane, carried over)
	var d := dir * cos(e) + Vector3.UP * sin(e)
	return DC + _cap_r(d) + d * lift


static func _lock(b, L: Array, pts: PackedVector3Array) -> void:
	var a0: float = L[0]
	var back_len: float = L[1]
	var w0: float = L[2]
	var h0: float = L[3]
	b.paint(Color(float(L[4]), 0, 0, 1), P_LOCK)
	var dir0 := Vector3(sin(a0), 0.0, cos(a0))
	var s0 := _line_e(dir0) + 0.035
	var n := 12
	var path := []
	var ws := []
	var hs := []
	for i in n + 1:
		var t := float(i) / n
		# fanning out a little as it goes back, and turning a touch toward the side it is on
		var a := a0 * (1.0 + 0.35 * t)
		var rise := 0.0012 * exp(-pow((t - 0.16) / 0.16, 2.0))
		path.append(_over_shell(a, s0, t, back_len, rise))
		ws.append(1.15 * w0 * (0.55 + 0.45 * smoothstep(0.0, 0.2, t)) * (1.0 - 0.9 * smoothstep(0.45, 1.0, t)))
		hs.append(2.6 * h0 * pow(sin(PI * clampf(t * 0.92 + 0.06, 0.0, 1.0)), 0.7) * (1.0 - 0.6 * smoothstep(0.5, 1.0, t)))
	var sides := 8
	var up0: Vector3 = ((path[0] as Vector3) - DC).normalized()
	b.sweep(path, up0, sides, func(i: int, j: int) -> Vector2:
		var ang := TAU * j / sides
		var s := sin(ang)
		var w: float = ws[i]
		var h: float = hs[i]
		var y := (h * pow(s, 0.8) - 0.0012) if s > 0.0 else (0.003 * s - 0.0012)
		return Vector2(cos(ang) * w, y))
	for p in path:
		pts.append(p)


# Loose strands, each a thin tapering ribbon: [where across (radians round), how far back it leaves the shell (radians
# over it), where it ends (from DC)]. One flicks forward off the front on his right, one lifts off the top on his left.
const STRANDS := [
	[-0.3, 0.12, Vector3(-0.052, 0.088, 0.142)],
	[0.3, 0.42, Vector3(0.75, 0.0, 0.0045)],      # (a Vector3 with y 0: [how far back it ends, -, its lift there])
]


# Hanging locks, each a tapering flat lock lying over the shell and falling past the hairline: [angle round from the
# front (+ his left), how far above the hairline it leaves the shell (radians), how far below the hairline it ends
# (metres of drop), how far it flicks out at its end, a sideways twist (radians round), half width].
const HANGS := [
	# the fringe: uneven, swept a little to his right, clear of the brows
	[-0.34, 0.5, 0.016, 0.006, -0.16, 0.012], [-0.14, 0.55, 0.024, 0.007, -0.12, 0.013], [0.06, 0.52, 0.02, 0.008, -0.1, 0.012],
	[0.25, 0.48, 0.026, 0.006, -0.05, 0.011], [0.44, 0.42, 0.014, 0.008, 0.04, 0.01],
	# over the ears
	[1.2, 0.45, 0.03, 0.012, 0.1, 0.013], [1.42, 0.42, 0.036, 0.016, 0.06, 0.014], [-1.25, 0.45, 0.032, 0.013, -0.08, 0.013],
	[-1.46, 0.4, 0.038, 0.016, -0.05, 0.014], [1.68, 0.45, 0.04, 0.016, 0.0, 0.014], [-1.7, 0.42, 0.042, 0.017, 0.03, 0.014],
	# the nape: a scraggly fringe over his collar, flicking out
	[2.1, 0.5, 0.05, 0.02, 0.1, 0.016], [-2.15, 0.5, 0.052, 0.021, -0.1, 0.016], [2.45, 0.5, 0.06, 0.022, 0.12, 0.017],
	[-2.5, 0.5, 0.058, 0.024, -0.12, 0.017], [2.8, 0.5, 0.064, 0.02, 0.08, 0.017], [-2.82, 0.5, 0.06, 0.022, -0.06, 0.017],
	[3.1, 0.5, 0.066, 0.02, 0.04, 0.017],
]


static func _hang(b, L: Array, i: int, pts: PackedVector3Array) -> void:
	b.paint(Color(fposmod(0.37 * i + 0.11, 1.0), 0, 0, 1), P_LOCK)
	var a0: float = L[0]
	var twist: float = L[4]
	var w0: float = L[5]
	var dir0 := Vector3(sin(a0), 0.0, cos(a0))
	var e_line := _line_e(dir0)
	var path := []
	var n := 6
	# over the shell from above the hairline down to it
	for k in n:
		var t := float(k) / n
		var a := a0 + twist * t * 0.5
		var dir := Vector3(sin(a), 0.0, cos(a))
		var e := lerpf(e_line + float(L[1]), e_line + 0.02, t)
		var d := dir * cos(e) + Vector3.UP * sin(e)
		path.append(DC + _cap_r(d) + d * 0.0018)
	# then hanging free: down past the hairline, out from the head and flicking at the end
	var last: Vector3 = path[-1]
	var a1 := a0 + twist
	var out := Vector3(sin(a1), 0.0, cos(a1))
	var drop: float = L[2]
	var flick: float = L[3]
	var stand := 0.003 + 0.003 * smoothstep(0.6, 1.4, absf(a0))
	flick *= lerpf(1.0, 0.45, smoothstep(0.6, 1.2, absf(a0)))
	for k in range(1, 6):
		var t := float(k) / 5.0
		path.append(last + Vector3(0.0, -drop * t, 0.0) + out * (stand * t + flick * t * t * t))
	var sp := K.spline(path, 10)
	var m := sp.size()
	var up0 := ((sp[0] as Vector3) - DC).normalized()
	b.sweep(sp, up0, 6, func(j: int, s: int) -> Vector2:
		var t := float(j) / (m - 1)
		var ang := TAU * s / 6.0
		var w := w0 * (0.75 + 0.35 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.85 * smoothstep(0.45, 1.0, t))
		var h := 0.0046 * (1.0 - 0.6 * t)
		return Vector2(cos(ang) * w, sin(ang) * h))
	for p in sp:
		pts.append(p)


static func _strand(b, S: Array) -> void:
	b.paint(Color(0.5, 0, 0, 1), P_STRAND)
	var a: float = S[0]
	var dir := Vector3(sin(a), 0.0, cos(a))
	var s0 := _line_e(dir) + 0.035
	var p0 := _over_shell(a, s0, S[1], 1.0, -0.0015)
	var p1 := _over_shell(a, s0, float(S[1]) - 0.06, 1.0, 0.003)
	var e3: Vector3 = S[2]
	var end: Vector3 = DC + e3 if e3.y != 0.0 else _over_shell(a * 1.25, s0, e3.x, 1.0, e3.z)
	var mid := p1.lerp(end, 0.45) + (p1 - DC).normalized() * 0.007
	var path := K.spline([p0, p1, mid, end], 18)
	var up0 := (p1 - DC).normalized()
	b.sweep(path, up0, 8, func(i: int, j: int) -> Vector2:
		var t := float(i) / 18.0
		var ang := TAU * j / 8.0
		var w := 0.0042 * (1.0 - 0.8 * t) * (0.6 + 0.4 * smoothstep(0.0, 0.15, t))
		return Vector2(cos(ang) * w, sin(ang) * 0.0011))


# ---------------- the head: skin, ears, neck ----------------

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
	return K.material("boop_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
			% [_v3(DC), _v3(DR), EYE.x, EYE.y, EYE_W, _v3(DC + EAR)]
	consts += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float CHIN_Y = %.5f;\n" \
			% [NOSE_Y, MOUTH_Y, MOUTH_W, CHIN_Y]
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

// ---- the mouth (boop_head.gd's curves)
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

// ---- the stubble: how thick it grows here (0..1), a function of the rest position, so the head and the neck agree
float stubble(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	// the cheek line: low beside the mouth, along under the cheekbone, up into the sideburn in front of the ear
	float cl = -0.064 + 0.018 * smoothstep(0.4, 0.85, az) + 0.026 * smoothstep(0.8, 1.15, az) + 0.026 * smoothstep(1.1, 1.32, az);
	float jit = 0.0025 * (n3(vec3(az * 34.0, y * 90.0, 1.0)) - 0.5) + 0.0015 * (n3(q * 1400.0) - 0.5);
	float s = smoothstep(cl + 0.009, cl - 0.012, y + jit);
	// over the upper lip, up to just under the nose, out past the mouth's corners into the cheeks
	float mo = smoothstep(NOSE_Y - 0.007, NOSE_Y - 0.014, y + jit * 0.4) * (1.0 - smoothstep(MOUTH_W + 0.004, MOUTH_W + 0.02, ax + jit));
	s = max(s, mo);
	// not on the nose's wings, nor behind the sideburn (the scalp's hair takes over there)
	s *= smoothstep(1.5, 1.36, az);
	// the lips clear, a soft edge round them
	float dy = max(y - lip_top(q.x), lip_bot(q.x) - y);
	float dl = max(dy, ax - MOUTH_W - 0.0006);
	s *= smoothstep(0.0, 0.0018 + 0.0006 * n3(q * 900.0), dl);
	// a little thinner just under the lower lip's middle; down the throat it fades out
	s *= 1.0 - 0.3 * exp(-pw(q.x / 0.008, 2.0) - pw((y - lip_bot(0.0) + 0.006) / 0.004, 2.0));
	s *= smoothstep(-0.185, -0.142, y + jit);
	return clamp(s * (0.95 + 0.05 * n3(q * 600.0)), 0.0, 1.0);
}

vec3 skin_base(vec3 p) { return skin_col * (0.985 + 0.03 * n3(p * 140.0)); }

// ---- the beard's mask (boop_head.gd's beard_sd)
float beard_sd(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	float cl = -0.064 + 0.018 * smoothstep(0.4, 0.85, az) + 0.026 * smoothstep(0.8, 1.15, az) + 0.026 * smoothstep(1.1, 1.32, az);
	float sd = cl - 0.006 - y;
	float mtop = min(NOSE_Y - 0.0105, lip_top(q.x) + 0.0105);
	float ex = ax / (MOUTH_W + 0.0075);
	float ey = (y - MOUTH_Y + 0.004) / 0.05;
	sd = max(sd, min(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035));
	float dy = max(y - lip_top(q.x), lip_bot(q.x) - y);
	float dl = max(dy, ax - MOUTH_W);
	sd = min(sd, dl - 0.0016);
	float yy = q.y + DC.y;
	float nz = q.z + DC.z - (-0.006 + 0.012 * (yy - 1.84) / 0.2);
	float dn = length(vec2(q.x, nz / 1.05)) - 0.074;
	sd = min(sd, dn - 0.011);
	sd = min(sd, (1.45 + 0.1 * smoothstep(-0.03, -0.09, y) - az) * 0.1);
	return sd;
}

// the beard's hair: coarse, clumped, falling down and a little out; ragged at its edge
vec4 beard(vec3 p, vec3 q) {
	float bsd = beard_sd(q);
	float az = at2(abs(q.x), q.z);
	float rag = 0.0048 * (n3(vec3(az * 34.0, q.y * 110.0, 3.0)) - 0.5) + 0.0028 * (n3(p * 1300.0) - 0.5);
	float cov = smoothstep(-0.0016, 0.0014, bsd + rag);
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

// the top's strands: `sa` across them (round an axis along z, a little under the head's middle), `al` along them
vec3 top_hair(vec3 q, out float al, out float fine) {
	float yb = q.y + 0.06;
	float sa = at2(q.x, yb);
	al = at2(length(vec2(q.x, yb)), q.z);
	float wob = 0.03 * (n3(vec3(al * 7.0, sa * 3.0, 2.0)) - 0.5);
	float lk = (sa + wob) * 12.0;
	float lf = fract(lk);
	float tone = 0.76 + 0.4 * h3(vec3(floor(lk), 3.0, 7.0));
	float round_ = 0.7 + 0.3 * pw(sin(lf * 3.1416), 0.6);
	float far_l = smoothstep(0.25, 0.8, fwidth(lk));
	tone = mix(tone, 0.98, far_l);
	round_ = mix(round_, 0.93, far_l);
	float s1 = (sa + wob * 0.6) * 160.0;
	float g1 = h3(vec3(floor(s1), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s1) * 3.1416));
	g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fwidth(s1)));
	float s2 = (sa - wob * 0.3) * 360.0;
	float g2 = h3(vec3(floor(s2), 7.0, 1.0));
	g2 = mix(g2, 0.5, smoothstep(0.3, 0.9, fwidth(s2)));
	fine = 0.45 * g1 + 0.3 * g2 + 0.25 * clamp((tone - 0.76) / 0.4, 0.0, 1.0);
	return mix(hair_dark_col, hair_col, 0.62 + 0.38 * fine) * tone * round_;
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
		vec3 white = vec3(0.94, 0.91, 0.88) * (1.0 - 0.14 * smoothstep(0.4, 1.0, abs(t)));
		white = mix(white, white * vec3(0.72, 0.66, 0.64), smoothstep(-0.0065, 0.0, q.y - up));
		vec2 ic = vec2(0.0004 * side, 0.0008);
		vec2 iq = (q - ic) / vec2(0.0108, 0.0112);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// hazel-green: green out to a dark rim, warm amber-brown round the pupil, fine streaks
		vec3 iris = mix(eyes_col * 1.2, eyes_col * 0.7, smoothstep(-0.9, 0.9, iq.y) * 0.7);
		float streak = 0.5 + 0.5 * sin(ang * 29.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.82 + 0.3 * streak * smoothstep(0.3, 0.85, r);
		iris = mix(iris, hazel_col, (1.0 - smoothstep(0.3, 0.6, r)) * 0.8);
		iris = mix(iris, eyes_ring_col, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.02, 0.018, 0.016), 1.0 - smoothstep(0.28, 0.33, r));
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
	vec2 bq = vec2(ax - EYE.x + 0.0012, f.y - EYE.y - 0.0212);
	float bt = bq.x / 0.0285;
	float arch = 0.0008 * exp(-pw((bt - 0.3) / 0.7, 2.0)) - 0.0014 * smoothstep(0.6, 1.1, bt) + 0.0003 * bt;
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
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (abs(rp.x) > 0.09) {
			float ear = exp(-dot(eq.yz / vec2(0.036, 0.024), eq.yz / vec2(0.036, 0.024)));
			c = mix(c, blush_col, ear * 0.2);
			c *= 1.0 - 0.2 * exp(-dot(eq.yz / vec2(0.014, 0.009), eq.yz / vec2(0.014, 0.009))) * smoothstep(0.11, 0.116, abs(rp.x));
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
	if (part < 1.5 && !neck && q.y > -0.15) {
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
	} else if (part > 1.5) {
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
		float al0;
		float f0;
		vec3 under = top_hair(q, al0, f0);
		hair_c = under * (0.82 + 0.3 * fine) * tone * occ;
		hair_a = 1.0;
		vec3 tn = strand_dir(VERTEX, nv, along);
		shine = (kk(tn, nv, vv, lv, -0.05, 80.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 20.0) * 0.3) * (0.7 + 0.5 * fine) * occ;
	}
	if (hair_a > 0.0) {
		vec3 hc = hair_c + hair_light_col * (shine * 0.3 + fuzz * 0.08);
		c = mix(c, min(hc, vec3(0.7)), hair_a);
		rough = mix(rough, 0.55, hair_a);
		spec = mix(spec, 0.18, hair_a);
		rim = mix(rim, 0.35, hair_a);
		back = mix(back, hair_col * 0.25, hair_a);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
