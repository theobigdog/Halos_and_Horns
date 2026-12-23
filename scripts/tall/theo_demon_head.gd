# The Griefer's head (theo_demon.gd): the shared men's skull and face (man_face.gd) as a demon of our own, dusky red.
#   - a stern, shut mouth; a heavy level brow; sunken cheeks; long pointed ears;
#   - narrow, level green eyes: a dark-rimmed iris and a black upright pupil, a low steady glow; deep dusky shadow all
#     round them and under them;
#   - dark tousled hair swept up off the forehead, silver and green in it at the front and the sides, dark behind;
#   - a short beard: gray, silver on the chin.
# Built in rest space, skinned to the head bone (the neck shared with the chest); the crown rides hull().
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns and halos fit the same)
const HEAD_R := Vector3(0.119, 0.17, 0.153)
const DC := HEAD_C
const DR := HEAD_R

# Colors as seen (the shader turns them linear).
const SKIN := "#5e3034"
const PALETTE := {
	"skin": SKIN,
	"tan": "#50262b",
	"hair": "#29262a", "hair_dark": "#0e0d10", "hair_light": "#98a09c",
	"eyes": "#6fe05a", "eyes_ring": "#0c3a14", "white": "#6d9a62",
	"brows": "#151214", "lashes": "#0b080a", "lids": "#5a2426",
	"lips": "#5e2628", "lips_low": "#74312f", "blush": "#a0463a",
	"mouth": "#120506", "stubble": "#1f1a1c", "beard": "#4a474b", "silver": "#c3c8c4", "green": "#2f9a52",
}

const P_SKIN := 0.0
const P_HAIR := 1.0      # the shell over the scalp
const P_LOCK := 2.0      # the tousled locks over it

# Where the face's features are (from HEAD_C).
const EYE := MF.EYE
const EYE_W := 0.0212
const NOSE_Y := MF.NOSE_Y
const MOUTH_Y := -0.0715      # the line between his lips at its middle
const MOUTH_W := 0.0318
const CORNER_L := -0.0052     # how far the mouth's corners are drawn up (down: stern)
const CORNER_R := -0.0056
const CHIN_Y := MF.CHIN_Y
const EAR := MF.EAR

# The hairline by the angle round the head (0 the front, PI the back): a natural line across the forehead, a little
# higher over the outer brows (a gentle M), the temples' corners, short sideburns to about the ear's middle, round over
# the ears, a low tapered nape.
const HAIRLINE := [[0.0, 0.083], [0.2, 0.086], [0.4, 0.099], [0.55, 0.104], [0.68, 0.093], [0.8, 0.069],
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
	K.put(sk, "TheoDemon_Skin", _skin_mesh(), one)
	K.put(sk, "TheoDemon_Hair", _hair_mesh(), one)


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
# m = x / MOUTH_W. Closed: the lips meet along mline.

static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func mline(x: float) -> float:
	var m := _m(x)
	var lift := CORNER_L * pow(smoothstep(0.15, 1.0, m), 1.6) if m > 0.0 else CORNER_R * pow(smoothstep(0.15, 1.0, -m), 1.6)
	return MOUTH_Y + -0.0002 * m * m + lift - 0.0004 * exp(-pow(x / 0.006, 2.0))


# The upper lip's top (its border with the skin, a soft cupid's bow) and the lower lip's bottom (the fuller lip).
static func lip_top(x: float) -> float:
	var m := _m(x)
	var ax := absf(x)
	var bow := 0.0048 + 0.0007 * exp(-pow((ax - 0.0056) / 0.0032, 2.0)) - 0.0006 * exp(-pow(x / 0.0022, 2.0))
	return mline(x) + bow * pow(maxf(1.0 - m * m, 0.0), 0.55)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mline(x) - 0.0062 * pow(maxf(1.0 - m * m, 0.0), 0.62)


# ---------------- the beard (the same mask is in SHADER's beard_sd) ----------------
# The beard's top edge by the angle round the face (az from the front): over the jaw, rising to the sideburns.
static func strap_top(az: float) -> float:
	return -0.071 + 0.012 * smoothstep(0.3, 0.8, az) + 0.01 * smoothstep(0.8, 1.15, az) + 0.03 * smoothstep(1.15, 1.4, az)


# Signed distance (roughly, metres of face) inside the beard: > 0 where it grows. Along the jaw, a moustache joined down
# round the mouth to the chin, the lips kept clear, a neat neckline under the jaw, stopping in front of the ears.
static func beard_sd(q: Vector3) -> float:
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(ax, q.z)
	var sd := strap_top(az) - y
	var mtop := minf(NOSE_Y - 0.0095, lip_top(q.x) + 0.0142)
	var ex := ax / (MOUTH_W + 0.0085)
	var ey := (y - MOUTH_Y + 0.006) / 0.052
	sd = maxf(sd, minf(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035))
	var dy := maxf(y - lip_top(q.x), lip_bot(q.x) - y)
	var dl := maxf(dy, ax - MOUTH_W)
	sd = minf(sd, dl - 0.0016)
	var nz := q.z + DC.z - M.neck_zc(q.y + DC.y)
	var dn := Vector2(q.x, nz / 1.05).length() - 0.074
	sd = minf(sd, dn - 0.011)
	sd = minf(sd, (1.45 + 0.1 * smoothstep(-0.03, -0.09, y) - az) * 0.1)
	return sd


# How far the beard stands off the skin there (0 outside it): short and even (groomed), a little fuller on the chin,
# thinner over the lip and up the sideburns.
static func beard_th(q: Vector3) -> float:
	var sd := beard_sd(q)
	if sd <= 0.0:
		return 0.0
	var ax := absf(q.x)
	var az := atan2(ax, q.z)
	var th := 0.0062 + 0.0105 * g2(q.x, q.y - CHIN_Y + 0.006, 0.034, 0.03)
	th -= 0.0012 * smoothstep(-0.05, 0.0, q.y)
	th -= 0.0008 * smoothstep(MOUTH_Y - 0.006, MOUTH_Y + 0.004, q.y) * (1.0 - smoothstep(0.036, 0.05, ax))
	var clump := K.noise2(az * 15.0 + (1.7 if q.x < 0.0 else 0.0), q.y * 60.0) - 0.5
	th *= 1.0 + 0.4 * clump
	return maxf(th, 0.0012) * smoothstep(0.0, 0.003, sd)


# The neck's radius at y (the torso's sheath under it, down where that is wider): the collar stands on this.
static func neck_skin(y: float) -> float:
	return maxf(K.curve(M.NECK, minf(y, 2.04)), M.neck_base_r(y) if y < 1.94 else 0.0)


# ---------------- the face: man_face.gd's (MF), as every man's ----------------
const FACE := {"eye": MF.EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": MOUTH_W, "jaw": 0.03}


# The head's surface (the skin) the way `d` points (from HEAD_C): MF's skull and face, his own mouth and scowl on it and
# the beard over it all (the skin itself pushed out).
static func _head_r(d: Vector3) -> Vector3:
	var p := MF.surface(d, FACE)
	# (the skin's lowest rows stop inside the figure's neck instead of running on down it)
	var nz := p.z + DC.z - M.neck_zc(p.y + DC.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	if d.z > 0.0:
		p.z += (_mouth_z(p) + _grim_z(p)) * smoothstep(0.25, 0.75, d.z)
	return p + p.normalized() * beard_th(p)


# His scowl on MF's face, as a push forward.
static func _grim_z(p: Vector3) -> float:
	var ax := absf(p.x)
	var y := p.y
	# the brow ridge: a heavy shelf over the eyes, low by the nose and rising outward
	var yb := EYE.y + 0.0145 + 0.13 * (ax - 0.02) - 1.2 * maxf(ax - 0.066, 0.0)
	var on := smoothstep(0.004, 0.014, ax) * smoothstep(0.088, 0.07, ax)
	var dy := y - yb
	var z := 0.0098 * on * exp(-pow(dy / (0.0125 if dy > 0.0 else 0.0062), 2.0))
	# the furrows between the brows, two creases and the knot between them
	z -= 0.0026 * exp(-pow((ax - 0.0062) / 0.0022, 2.0)) * exp(-pow((y - EYE.y - 0.021) / 0.013, 2.0))
	z += 0.0022 * exp(-pow(p.x / 0.004, 2.0)) * exp(-pow((y - EYE.y - 0.02) / 0.012, 2.0))
	# two worry lines over them
	for k in 2:
		var yl := EYE.y + 0.045 + 0.0145 * k - 0.006 * cos(ax * 60.0)
		z -= 0.0011 * exp(-pow((y - yl) / 0.0022, 2.0)) * smoothstep(0.055, 0.03, ax)
	# sharp cheekbones over sunken cheeks
	z += 0.0032 * g2(ax - 0.066, y + 0.008 - 0.2 * (ax - 0.066), 0.02, 0.0085)
	z -= 0.0052 * g2(ax - 0.062, y + 0.037, 0.016, 0.015)
	# the fold from the nose down past the mouth's corner
	var fx := ax - 0.021 - 0.42 * maxf(-0.043 - y, 0.0)
	z -= 0.0022 * exp(-pow(fx / 0.003, 2.0)) * smoothstep(-0.034, -0.046, y) * smoothstep(-0.092, -0.074, y)
	z += 0.0016 * exp(-pow((fx - 0.008) / 0.006, 2.0)) * smoothstep(-0.034, -0.046, y) * smoothstep(-0.09, -0.07, y)
	return z


# His mouth: the lips, the lower fuller, and the dents round them.
static func _mouth_z(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := 0.0
	# the philtrum
	var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.008, MOUTH_Y + 0.013, y)
	z += 0.0008 * exp(-pow((ax - 0.0042) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	var ml := mline(x)
	var yu := lip_top(x)
	var hu := maxf((yu - ml) * 0.5, 0.0006)
	z += 0.0026 * exp(-pow((y - ml - hu) / (hu + 0.0014), 2.0)) * exp(-pow(m / 1.02, 8.0))  # upper lip
	var yl := lip_bot(x)
	var hl := maxf((ml - yl) * 0.5, 0.0006)
	z += 0.0038 * exp(-pow((y - ml + hl) / (hl + 0.0016), 2.0)) * exp(-pow(m / 0.98, 8.0))  # lower lip
	# where they meet, deeper toward the corners
	var op := exp(-pow((y - ml) / 0.0007, 6.0)) * exp(-pow(m / 1.0, 8.0))
	z -= (0.0018 + 0.0016 * m * m) * op
	var cy := mline(signf(x) * MOUTH_W)
	z -= 0.0014 * g2(ax - MOUTH_W - 0.0008, y - cy, 0.0042, 0.0042)                                # the corners
	z -= 0.0014 * g2(x, y - lip_bot(0.0) + 0.0055, 0.015, 0.0034)                                  # under the lip
	# a crease curving round beside each corner
	var lc := Vector2(ax - MOUTH_W - 0.0052 + 60.0 * pow(y - cy - 0.0005, 2.0), y - cy - 0.0005)
	z -= 0.0006 * exp(-pow(lc.x / 0.0016, 2.0)) * exp(-pow(lc.y / 0.0065, 2.0))
	return z


# ---------------- the hair ----------------

# How much of the long top a direction is (1 the top and the front's long hair, 0 the shorter sides and nape).
# The same weight is in SHADER (top_w).
static func _top_w(d: Vector3, y: float, line: float) -> float:
	var az := atan2(absf(d.x), d.z)
	return maxf(smoothstep(0.4, 0.66, d.y), smoothstep(0.95, 0.6, az) * smoothstep(line - 0.002, line + 0.009, y))


# The shell over the scalp: under the skin below HAIRLINE, crossing it just over that line; close at the sides and the
# nape, standing well off the skull over the top. SHADER paints it and the skin under it with the same function of the
# rest position, so wherever the two cross the color is the same.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var az := atan2(absf(p.x), p.z)
	var line := K.profile(HAIRLINE, az)
	var top := maxf(K.profile(FADE_TOP, az), line + 0.004)
	var mm := smoothstep(line - 0.003, line + 0.003, p.y)
	var side_v := 0.0075 + 0.006 * smoothstep(line, top + 0.02, p.y)
	var top_v := 0.017 + 0.012 * smoothstep(-0.7, 0.85, d.z) + 0.004 * smoothstep(0.6, 0.95, d.y)
	var tw := _top_w(d, p.y, line)
	top_v += 0.004 * sin(d.z * 13.0 + d.x * 4.5 + 0.6) * smoothstep(0.35, 0.75, d.y) + 0.0045 * sin(d.x * 26.0 + d.z * 6.0) * smoothstep(0.3, 0.7, d.y)
	var vol := lerpf(side_v, top_v, tw)
	vol *= 0.85 + 0.3 * K.noise2(az * 4.2 + (3.1 if d.x < 0.0 else 0.0), d.y * 5.5)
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
	var lat := 13
	var lon := 50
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
	for i in LOCKS.size():
		_lock(b, LOCKS[i], i)
	_beard_ends(b)
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# The tousled locks, each lying over the shell from where it leaves it:
# [round the head it starts (0 the front, + his left), up from the hairline (radians over the skull), how far it runs on
# back (radians), how far it swings round as it goes, how high it lifts, its half width, silver 0..1, green 0..1,
# how much its end curls up]
const FRONT := 14
const LOCKS := [
	# the front: long loose waves off the hairline, up and over toward his left, silver and green in them
	[-0.68, 0.03, 0.4, 0.72, 0.024, 0.0115, 0.35, 0.5, 0.012], [-0.55, -0.01, 0.46, 0.84, 0.034, 0.0125, 0.75, 0.3, 0.014],
	[-0.42, -0.02, 0.4, 0.9, 0.041, 0.013, 0.95, 0.12, 0.022], [-0.29, -0.02, 0.42, 0.98, 0.044, 0.0125, 0.55, 0.45, 0.014],
	[-0.16, -0.02, 0.32, 0.95, 0.044, 0.013, 0.9, 0.15, 0.024], [-0.03, -0.02, 0.36, 0.92, 0.041, 0.012, 0.4, 0.6, 0.016],
	[0.1, -0.01, 0.26, 0.86, 0.036, 0.012, 0.75, 0.25, 0.024], [0.24, 0.0, 0.3, 0.74, 0.029, 0.0115, 0.35, 0.45, 0.016],
	[0.38, 0.01, 0.2, 0.6, 0.021, 0.0105, 0.6, 0.25, 0.018],
	# and thinner ones loose over those, their ends flicked up, one the other way
	[-0.5, 0.07, 0.55, 0.66, 0.041, 0.0068, 0.5, 0.45, 0.034], [-0.25, 0.06, 0.52, 0.72, 0.052, 0.0072, 0.95, 0.05, 0.034],
	[-0.03, 0.06, 0.46, 0.64, 0.052, 0.0068, 0.3, 0.7, 0.04], [0.17, 0.07, 0.4, 0.66, 0.044, 0.0064, 0.8, 0.2, 0.034],
	[-0.36, 0.12, 0.44, -0.3, 0.034, 0.0066, 0.4, 0.35, 0.03],
	# behind them, over the top: dark, a green or a gray streak here and there, each its own way
	[-0.5, 0.36, 0.7, 0.5, 0.024, 0.0165, 0.2, 0.15, 0.022], [-0.2, 0.42, 0.85, -0.35, 0.028, 0.017, 0.2, 0.5, 0.02],
	[0.12, 0.38, 0.75, 0.45, 0.03, 0.0165, 0.35, 0.1, 0.024], [0.46, 0.34, 0.85, 0.3, 0.022, 0.016, 0.1, 0.4, 0.018],
	[-0.95, 0.72, 0.8, -0.35, 0.013, 0.017, 0.2, 0.15, 0.016], [0.95, 0.7, 0.8, 0.45, 0.013, 0.017, 0.2, 0.15, 0.016],
	# down the back of his head, dark, their ends lifting at the nape
	[2.62, 1.95, -1.25, 0.12, 0.012, 0.0205, 0.1, 0.1, 0.012], [3.02, 2.0, -1.5, -0.1, 0.014, 0.0215, 0.15, 0.45, 0.014],
	[3.5, 1.95, -1.3, 0.1, 0.012, 0.021, 0.1, 0.05, 0.013], [2.86, 1.3, -1.15, -0.16, 0.011, 0.018, 0.05, 0.1, 0.013],
	[3.3, 1.2, -1.1, 0.16, 0.011, 0.0185, 0.1, 0.3, 0.013],
	# the sides, brushed back over his ears: silver
	[-1.0, 0.09, 0.08, -0.8, 0.006, 0.011, 0.8, 0.3, 0.006], [1.0, 0.09, 0.08, 0.8, 0.006, 0.011, 0.8, 0.3, 0.006],
	[-1.12, 0.23, 0.08, -0.9, 0.007, 0.012, 0.5, 0.45, 0.007], [1.12, 0.23, 0.08, 0.9, 0.007, 0.012, 0.5, 0.45, 0.007],
]
# Thin ones that fall loose on his forehead: [where round, how far they drop, how far they lean sideways, half width, silver]
const STRAYS := [[-0.47, 0.044, -0.016, 0.0058, 0.5], [-0.36, 0.034, 0.013, 0.005, 0.95], [-0.24, 0.026, -0.009, 0.0045, 0.3]]


static func _over_shell(a: float, e: float, lift: float) -> Vector3:
	var d := Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))
	return DC + _cap_r(d) + d * lift


# One strand: a smooth curve through `pts`, soft and lens-shaped across, thin at its root and drawn out to a fine end.
static func _strand(b, pts: Array, up0: Vector3, w: float, steps: int, sides: int) -> void:
	b.group()
	b.sweep(K.spline(pts, steps), up0, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / steps
		var r := w * (0.5 + 0.55 * smoothstep(0.0, 0.35, t)) * pow(maxf(1.0 - pow(t, 2.1), 0.0), 0.85) + 0.0004
		var ang := TAU * j / sides
		return Vector2(cos(ang) * r, sin(ang) * r * (0.62 if sin(ang) > 0.0 else 0.35)))


static func _lock(b, L: Array, k: int) -> void:
	var a0: float = L[0]
	var s0 := _line_e(Vector3(sin(a0), 0.0, cos(a0))) + float(L[1])
	# (few points and an even curve through them: a lock never has a corner in it)
	var pts := []
	for i in 6:
		var t := i / 5.0
		var a := a0 + float(L[3]) * t + 0.06 * sin(TAU * t * 0.85 + 1.7 * k) * smoothstep(0.0, 0.5, t)
		var rise := float(L[4]) * sin(PI * pow(t, 0.62)) + float(L[8]) * t * t - (0.011 if i == 0 else 0.0)
		pts.append(_over_shell(a, s0 + float(L[2]) * t, rise))
	b.paint(Color(fposmod(0.37 * k + 0.11, 1.0), float(L[6]), float(L[7]), 1), P_LOCK)
	_strand(b, pts, ((pts[0] as Vector3) - DC).normalized(), float(L[5]) * 1.08, 14 if k < FRONT else 9, 6 if k < FRONT else 5)
	if k < STRAYS.size():
		var S: Array = STRAYS[k]
		var p0 := _over_shell(S[0], _line_e(Vector3(sin(S[0]), 0.0, cos(S[0]))) + 0.12, -0.004)
		var o := (p0 - DC).normalized()
		var drop: float = S[1]
		var lean: float = S[2]
		b.paint(Color(0.3 + 0.2 * k, float(S[4]), 0.3, 1), P_LOCK)
		_strand(b, [p0, p0 + o * 0.014 + Vector3(-lean * 0.3, -drop * 0.1, 0.006), p0 + Vector3(-lean * 0.2, -drop * 0.6, 0.024),
				p0 + Vector3(lean * 0.6, -drop * 1.15, 0.0235), p0 + Vector3(lean * 1.7, -drop * 1.4, 0.026)], o, float(S[3]), 11, 5)


# Soft tufts lying on the beard down over the edge of his jaw, their ends just past it and drawing in under the chin, so its
# outline is hair and not a cut.
static func _beard_ends(b) -> void:
	for k in 23:
		var u := (k - 11) / 11.0
		var az := signf(u) * pow(absf(u), 1.2) + 0.02 * sin(k * 2.7)
		# (the edge: where the beard stands furthest out and down)
		var fall := Vector3(sin(az) * 0.42, -0.9, cos(az) * 0.42)
		var at := -0.4
		var most := -INF
		for i in 30:
			var e := -0.4 - i * 0.03
			var p := _head_r(Vector3(sin(az) * cos(e), sin(e), cos(az) * cos(e)))
			if beard_sd(p) > 0.002 and p.dot(fall) > most:
				most = p.dot(fall)
				at = e
		var pts := []
		for q: Array in [[0.17 + 0.03 * sin(k * 3.3), -0.0042], [0.09, 0.0004], [0.015, 0.0016]]:
			var e := at + float(q[0])
			var d := Vector3(sin(az) * cos(e), sin(e), cos(az) * cos(e))
			pts.append(DC + _head_r(d) + d * float(q[1]))
		var o := Vector3(sin(az), 0.0, cos(az))
		var chin := g2(az, 0.0, 0.5, 1.0)
		var len := (0.0065 + 0.0045 * chin) * (1.0 + 0.35 * sin(k * 4.1))
		var last: Vector3 = pts[2]
		pts.append(last + Vector3(-last.x * 0.05 * chin, -0.6 * len, 0.0) - o * 0.0005)
		pts.append(last + Vector3(-last.x * 0.13 * chin, -1.15 * len, 0.0) - o * 0.0045)
		b.paint(Color(fposmod(0.29 * k + 0.4, 1.0), lerpf(0.12, 0.7, chin) + 0.12 * sin(k * 2.3), 0.0, 1), P_LOCK)
		_strand(b, pts, o, 0.0074 + 0.0012 * sin(k * 5.3), 5, 5)


# ---------------- the head: skin, ears, neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	# rows closest through the face (and closer still at the mouth and the eyes), columns closest at the front
	var ths := _spread(43, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) \
				+ 1.4 * exp(-pow((th - 1.62) / 0.12, 2.0)))
	var phs := _spread(52, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 52:
			var ph: float = phs[j]
			var p: Vector3 = DC + _head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["skin_pts"] = pts
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 0, 1), P_SKIN)     # (green 0: no hair is painted on it)
		_ear(b, s)
	# the neck, down into the torso's sheath (M.NECK), skinned chest-to-head as the figure's neck is (COLOR.a 0.5: plain
	# skin in SHADER, so where the torso's sheath dives into it the two are one colour)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	M.neck(b, 2.04, 13, 30)
	_cache["skin"] = M.true_normals(b, b.commit())
	return _cache["skin"]


# An ear: turned out and a little forward, the top leaning back; a rolled rim, a soft bowl, a lobe.
static func _ear(b, s: float) -> void:
	var c := DC + EAR * Vector3(s, 1, 1)
	var out := Vector3(s, 0.0, 0.3).normalized()
	var up := Vector3(0.0, 1.0, -0.22).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 10, 12, func(d: Vector3) -> Vector3:
		var u := d.x * s
		var v := d.y
		var w := d.z
		var lobe := lerpf(0.76, 1.0, smoothstep(-0.9, 0.1, v))
		lobe *= 1.0 - 0.35 * smoothstep(0.2, 1.0, v)
		var rr := v * v + w * w
		var bowl := 0.0056 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0013 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		var tip := pow(maxf(v, 0.0), 2.2)
		return out * (u * 0.0125 - bowl + rim + 0.003 + 0.026 * tip) + up * (v * 0.032 + 0.036 * tip) + fwd * (w * 0.021 * lobe - 0.024 * tip))


# ---------------- the material ----------------

static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k]).linear_to_srgb()
	return K.material("theo_demon_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
	consts += "const float GRIN_L = %.5f;\nconst float GRIN_R = %.5f;\n" % [CORNER_L, CORNER_R]
	consts += _table("HL", HAIRLINE) + _table("HE", FADE_TOP)
	consts += "float hl_tab(float az) {\n\tfloat y = HL_Y[0];\n\tfor (int i = 0; i < %d; i++) { if (az > HL_A[i]) { float k = clamp((az - HL_A[i]) / (HL_A[i + 1] - HL_A[i]), 0.0, 1.0); y = mix(HL_Y[i], HL_Y[i + 1], k * k * (3.0 - 2.0 * k)); } }\n\treturn y;\n}\n" % (HAIRLINE.size() - 1)
	consts += "float he_tab(float az) {\n\tfloat y = HE_Y[0];\n\tfor (int i = 0; i < %d; i++) { if (az > HE_A[i]) { float k = clamp((az - HE_A[i]) / (HE_A[i + 1] - HE_A[i]), 0.0, 1.0); y = mix(HE_Y[i], HE_Y[i + 1], k * k * (3.0 - 2.0 * k)); } }\n\treturn y;\n}\n" % (FADE_TOP.size() - 1)
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 tan_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 white_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 blush_col; uniform vec3 mouth_col;
uniform vec3 stubble_col; uniform vec3 beard_col; uniform vec3 silver_col; uniform vec3 green_col;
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

// the light falling into the partings between the locks
vec3 relief(vec3 n, vec3 pos, float h) {
	vec3 dx = dFdx(pos);
	vec3 dy = dFdy(pos);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = (dFdx(h) * r1 + dFdy(h) * r2) * sign(det);
	float k = max(abs(det), 1e-12);
	g /= k;
	float l = length(g);
	return unit(n - g * min(1.0, 0.9 / max(l, 1e-6)), n);
}

// Kajiya-Kay along the strands: a soft band of sheen across them, never a hot spot
float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

// ---- the mouth (the script's curves)
float mm(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float mline(float x) {
	float m = mm(x);
	float lift = m > 0.0 ? GRIN_L * pw(smoothstep(0.15, 1.0, m), 1.6) : GRIN_R * pw(smoothstep(0.15, 1.0, -m), 1.6);
	return MOUTH_Y + -0.0002 * m * m + lift - 0.0004 * exp(-pw(x / 0.006, 2.0));
}
float lip_top(float x) {
	float m = mm(x);
	float bow = 0.0048 + 0.0007 * exp(-pw((abs(x) - 0.0056) / 0.0032, 2.0)) - 0.0006 * exp(-pw(x / 0.0022, 2.0));
	return mline(x) + bow * pw(max(1.0 - m * m, 0.0), 0.55);
}
float lip_bot(float x) { float m = mm(x); return mline(x) - 0.0062 * pw(max(1.0 - m * m, 0.0), 0.62); }

// his skin: not one flat red. Broad warmer and duller shifts, darker blotches, fine pores up close (faded to their
// average where they'd shimmer), darker toward the crown and the back of the neck.
vec3 skin_base(vec3 p) {
	vec3 c = skin_col * (0.94 + 0.12 * n3(p * 45.0)) * (0.985 + 0.03 * n3(p * 140.0));
	c = mix(c, c * vec3(1.12, 0.98, 0.86), smoothstep(0.35, 0.75, n3(p * 18.0 + vec3(2.3))) * 0.6);
	c = mix(c, c * vec3(0.6, 0.5, 0.62), smoothstep(0.5, 0.85, n3(p * 24.0 + vec3(7.1))) * 0.5);
	float k = 1100.0;
	float po = n3(p * k);
	po = mix(po, 0.5, smoothstep(0.3, 1.0, length(fwidth(p)) * k));
	c *= 0.96 + 0.08 * po;
	vec3 q = p - DC;
	c *= 1.0 - 0.12 * smoothstep(0.05, 0.12, q.y) - 0.1 * smoothstep(0.0, -0.08, q.z) * smoothstep(-0.05, -0.2, q.y);
	return c;
}

// ---- the beard's mask (the script's beard_sd)
float strap_top(float az) {
	return -0.071 + 0.012 * smoothstep(0.3, 0.8, az) + 0.01 * smoothstep(0.8, 1.15, az) + 0.03 * smoothstep(1.15, 1.4, az);
}
float beard_sd(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	float sd = strap_top(az) - y;
	float mtop = min(NOSE_Y - 0.0095, lip_top(q.x) + 0.0142);
	float ex = ax / (MOUTH_W + 0.0085);
	float ey = (y - MOUTH_Y + 0.006) / 0.052;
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

// ---- a faint shadow just round the beard's edge, the lips clear
float stubble(vec3 q) {
	float s = smoothstep(-0.007, 0.0, beard_sd(q)) * 0.55 * smoothstep(-0.17, -0.14, q.y);
	float dy = max(q.y - lip_top(q.x), lip_bot(q.x) - q.y);
	float dl = max(dy, abs(q.x) - MOUTH_W - 0.0006);
	s *= smoothstep(0.0, 0.0018, dl);
	return clamp(s, 0.0, 1.0);
}

// the beard: short hairs lying down and a little out from the mouth, in soft tufts: dark over the lip and the
// cheeks with gray hairs through it, going silver on the chin; ragged at its edge
vec4 beard(vec3 p, vec3 q) {
	float bsd = beard_sd(q);
	float az = at2(abs(q.x), q.z);
	float rag = mix(0.012, 0.005, smoothstep(0.045, 0.03, abs(q.x)) * smoothstep(-0.078, -0.07, q.y)) * (n3(vec3(az * 44.0, q.y * 60.0, 3.0)) - 0.5) + 0.0028 * (n3(p * 1300.0) - 0.5);
	float cov = smoothstep(-0.0008, 0.0008, bsd + rag * 0.45);
	float px = length(fwidth(p));
	if (cov <= 0.0) { return vec4(0.0); }
	// hairs falling from the cheeks and the lip and drawing in to the chin; tufts a few millimetres across, each leaning
	// a little its own way (the warp stays far under a tuft's width, or the hairs close into rings)
	float ac = at2(q.x, q.z + 0.02) * 0.13 * (1.0 + 2.2 * (q.y - MOUTH_Y) * smoothstep(0.0, 0.03, MOUTH_Y - q.y) * -1.0);
	ac += 0.0035 * (n3(vec3(q.x * 55.0, q.y * 40.0, 8.0)) - 0.5);
	float tuft = n3(vec3(ac * 190.0, q.y * 34.0, 5.0)) * 0.6 + n3(vec3(ac * 460.0, q.y * 62.0, 2.0)) * 0.4;
	tuft = mix(smoothstep(0.2, 0.8, tuft), 0.5, smoothstep(0.35, 1.1, px * 460.0));
	float fine = n3(vec3(ac * 1500.0, q.y * 170.0, 3.0));
	fine = mix(fine, 0.5, smoothstep(0.35, 1.1, px * 1500.0));
	float k = 0.55 * tuft + 0.45 * fine;
	// where it has gone silver
	float chin = 0.85 * exp(-pw(q.x / 0.027, 2.0)) * smoothstep(MOUTH_Y - 0.01, MOUTH_Y - 0.036, q.y);
	float sides = 0.2 * smoothstep(0.036, 0.05, abs(q.x)) * smoothstep(-0.05, -0.09, q.y);
	float lip = 0.08 * smoothstep(MOUTH_Y, MOUTH_Y + 0.004, q.y) * smoothstep(0.045, 0.03, abs(q.x));
	float sil = clamp(max(chin, max(sides, lip)) + 0.5 * (tuft - 0.5), 0.0, 1.0);
	vec3 dark = mix(hair_dark_col * 1.3, beard_col * 0.85, smoothstep(0.2, 0.85, k));
	vec3 pale = mix(beard_col, silver_col * 0.82, smoothstep(0.15, 0.85, k));
	vec3 col = mix(dark, pale, sil);
	col = mix(col, silver_col * 0.92, smoothstep(0.72, 0.88, fine) * 0.35 * (1.0 - sil));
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
	float wob = 0.06 * (n3(vec3(al * 7.0, sa * 3.0, 2.0)) - 0.5) + 0.015 * (n3(vec3(al * 30.0, sa * 9.0, 6.0)) - 0.5);
	float lk = (sa + wob) * 12.0;
	float lf = fract(lk);
	float tone = 0.9 + 0.14 * h3(vec3(floor(lk), 3.0, 7.0));
	float round_ = 0.86 + 0.14 * pw(sin(lf * 3.1416), 0.6);
	float far_l = smoothstep(0.25, 0.8, fwidth(lk));
	tone = mix(tone, 0.97, far_l);
	round_ = mix(round_, 0.95, far_l);
	// fine strands, each fading in and out along itself
	float s1 = (sa + wob * 0.6) * 160.0;
	float g1 = n3(vec3(s1, al * 9.0, 5.0));
	g1 = mix(g1, 0.5, smoothstep(0.35, 1.0, fwidth(s1)));
	float s2 = (sa - wob * 0.3) * 360.0;
	float g2 = n3(vec3(s2, al * 14.0, 1.0));
	g2 = mix(g2, 0.5, smoothstep(0.35, 1.0, fwidth(s2)));
	fine = 0.45 * g1 + 0.3 * g2 + 0.25 * clamp((tone - 0.9) / 0.14, 0.0, 1.0);
	vec3 col = mix(hair_dark_col, hair_col, 0.84 + 0.16 * fine) * tone * round_;
	col = mix(col, col * 0.85, smoothstep(0.55, 0.8, n3(vec3(sa * 8.0, al * 3.0, 11.0))) * 0.5);
	// silver and green in it at the front; behind, only a green streak or two
	float fr = smoothstep(0.0, 0.07, q.z);
	float sk = n3(vec3((sa + wob) * 9.0, al * 1.6, 21.0));
	float gk = n3(vec3((sa + wob) * 11.0 + 5.0, al * 1.3, 33.0));
	col = mix(col, silver_col * (0.5 + 0.4 * fine), smoothstep(0.55, 0.75, sk) * fr * 0.6);
	col = mix(col, green_col * (0.45 + 0.6 * fine), smoothstep(0.68 - 0.1 * fr, 0.84 - 0.06 * fr, gk) * (0.4 + 0.3 * fr));
	return col;
}

vec3 side_hair(vec3 p, out float fine, out float tuft) {
	float k = 1500.0;
	// short soft dashes (not lines): a little longer down than across
	float sn = n3(vec3(p.x * k, p.y * 900.0, p.z * k));
	sn = mix(sn, 0.5, smoothstep(0.4, 1.2, length(fwidth(p)) * k));
	// locks swept back over the ear at the sides, falling to the nape behind (two lays of hair, one going over to the other)
	vec3 q = p - DC;
	float az = at2(abs(q.x), q.z);
	float bk = smoothstep(1.75, 2.45, az + 1.2 * (n3(vec3(q.y * 30.0, az * 4.0, 3.0)) - 0.5));
	// (by direction alone: the shell's bumps in and out must not bend the strands)
	vec3 u = unit(q / DRV, vec3(0.0, 1.0, 0.0)) * DRV;
	vec2 ls = vec2(u.y * 0.8 + u.z * 0.6, u.z * 0.8 - u.y * 0.6);
	vec2 lb = vec2(at2(u.x, -u.z) * 0.125 + 0.012 * sin(u.y * 34.0 + 2.0), u.y);
	float s1 = n3(vec3(ls.x * 190.0 + 1.2 * n3(vec3(ls.y * 22.0, ls.x * 30.0, 2.0)), ls.y * 15.0, 4.0));
	float s2 = n3(vec3(ls.x * 560.0, ls.y * 26.0, 9.0));
	float b1 = n3(vec3(lb.x * 170.0 + 1.6 * n3(vec3(lb.y * 24.0, lb.x * 30.0, 6.0)), lb.y * 17.0, 14.0));
	float b2 = n3(vec3(lb.x * 520.0, lb.y * 28.0, 19.0));
	float lk = mix(s1, b1, bk);
	float lk2 = mix(s2, b2, bk);
	sn = clamp(0.26 * sn + 0.42 * smoothstep(0.1, 0.9, lk) + 0.32 * lk2, 0.0, 1.0);
	tuft = lk;
	fine = sn;
	// silver at the temples and over the ears, dark behind; pale flecks through it
	vec3 c = mix(hair_dark_col, hair_col, 0.5 + 0.6 * sn);
	c = mix(c, mix(hair_col * 0.7, hair_light_col, smoothstep(0.25, 0.95, sn) * 0.85), smoothstep(-0.12, -0.03, q.z) * smoothstep(0.1, 0.045, q.y) * 0.75 * (1.0 - 0.7 * bk));
	// silver brushed back from the temples with a green cast in it; dark at the nape
	float tm = smoothstep(-0.075, 0.0, q.z) * smoothstep(-0.06, -0.01, q.y);
	c = mix(c, mix(hair_col * 1.1, silver_col * 0.9, smoothstep(0.3, 0.8, sn)), tm * 0.7);
	float gs = mix(n3(vec3(ls.x * 120.0, ls.y * 11.0, 14.0)), n3(vec3(lb.x * 110.0, lb.y * 9.0, 24.0)), bk);
	c = mix(c, green_col * (0.35 + 0.6 * sn), smoothstep(0.6, 0.76, gs) * mix(0.22 + 0.4 * tm, 0.3, bk) * smoothstep(-0.09, -0.03, q.y));
	return c;
}

float hl_jit(float az) { return 0.0014 * (n3(vec3(az * 26.0, 1.0, 2.0)) - 0.5) + 0.0008 * (n3(vec3(az * 90.0, 5.0, 1.0)) - 0.5); }

// the hair on the scalp (the skin's paint and the shell's, the same): its colour, how much covers, and for the sheen the
// top's weight, the strands' along-coordinate and their fine variation
vec4 scalp(vec3 p, vec3 q, out float wt, out float al, out float fine, out float tuft) {
	float az = at2(abs(q.x), q.z);
	float line = hl_tab(az);
	float top = max(he_tab(az), line + 0.004);
	wt = top_w(q, line);
	float dl = q.y - line - hl_jit(az) + 0.0008 * (n3(p * 2600.0) - 0.5);
	float fw = max(fwidth(dl), 1e-5);
	float hl = smoothstep(-0.0016 - fw, 0.0016 + fw, dl);
	// the taper: the skin showing through low at the sides and the nape, full by FADE_TOP
	float lo_a = 0.9;
	float fade = mix(lo_a, 1.0, smoothstep(line, top, q.y));
	float grain = 0.75 + 0.5 * n3(p * 1600.0);
	float a = clamp(fade * mix(grain, 1.0, fade * fade), 0.0, 1.0);
	a = mix(a, 1.0, wt);
	float f1;
	float f2;
	vec3 t = top_hair(q, al, f1);
	vec3 s = side_hair(p, f2, tuft);
	fine = mix(f2, f1, wt);
	vec3 col = mix(s, t, wt);
	// the hair just at the front line a touch lighter and finer (it thins to the skin)
	col = mix(col, col * 1.1, (1.0 - smoothstep(0.0, 0.006, dl)) * 0.5);
	return vec4(col, hl * a);
}

// ---- the eyes: t -1 at the inner corner .. 1 the outer; narrow and level, the upper lid straight under the brow
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0062 * pw(k, 0.5) * (1.0 - 0.1 * t) - 0.0004; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0068 * pw(k, 0.8) * (1.0 + 0.16 * t) + 0.0004; }

vec4 eye(vec2 q, float side, out float wet, out float glow) {
	wet = 0.0;
	glow = 0.0;
	float W = EYE_W;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		// a pale green eyeball, a bright iris with a dark rim, a black upright pupil: a low steady glow
		vec2 iq = q - vec2(-0.0008, 0.0004);
		float r = length(iq) / 0.0096;
		vec3 g = white_col * (1.0 - 0.35 * smoothstep(0.55, 1.0, abs(t)));
		float an = at2(iq.y, iq.x);
		float fib = n3(vec3(an * 7.0 + 30.0, r * 2.2, 4.0));
		vec3 ir = mix(vec3(0.76, 1.0, 0.55), eyes_col, smoothstep(0.25, 0.7, r)) * (0.82 + 0.3 * fib);
		ir = mix(ir, eyes_ring_col, smoothstep(0.74, 0.97, r));
		float ira = 1.0 - smoothstep(0.98, 1.08, r);
		g = mix(g, ir, ira);
		float pd = length(iq / vec2(0.0035, 0.0043)) - 1.0;
		float pup = 1.0 - smoothstep(-0.12, 0.12, pd);
		g = mix(g, vec3(0.008, 0.015, 0.01), pup);
		float lid = smoothstep(-0.0042, 0.0, q.y - up);
		g *= 1.0 - 0.6 * lid;
		// a small light in it
		float cl = 1.0 - smoothstep(0.0009, 0.0015, length(q - vec2(-0.0032 * side - 0.0008, 0.0032)));
		g = mix(g, vec3(0.95, 1.0, 0.92), cl * 0.85);
		col = g;
		wet = 1.0;
		cov = inside(din);
		glow = cov * (1.0 - pup) * mix(0.16, 1.0, ira * (1.0 - smoothstep(0.8, 1.0, r))) * (1.0 - 0.5 * lid);
	}
	// the lash line: a firm dark upper line, thickening to the outer corner; a soft lower one
	float lw = mix(0.0018, 0.0026, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.05, abs(q.x)));
	float low_line = band(q.y - lo + 0.0004, 0.0006) * (1.0 - smoothstep(W * 0.9, W, abs(q.x))) * 0.75;
	float crease = band(q.y - up - 0.0036 + 0.0014 * t * t, 0.0005) * (1.0 - smoothstep(0.5, 0.95, abs(t + 0.05))) * 0.3;
	col = mix(col, lashes_col, lash);
	glow *= 1.0 - lash;
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.5 + 0.02, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.5, 0.4, 0.4), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec, inout vec3 emit) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// a contour strong enough to read on deep red: hollows under the cheekbones, a shade down the sides of the nose and
	// under the lower lip, the jaw's edge; warm light on the brow, the bridge, the cheekbones' tops and the chin.
	// Round his eyes a deep dusky ring, wider and heavier under them, down to the inner corners
	vec2 so = vec2(ax - EYE.x + 0.0015, f.y - EYE.y);
	float ring = exp(-pw(so.x / 0.0275, 4.0) - pw((so.y + 0.0015) / 0.0165, 2.0));
	float bag = exp(-pw((so.x + 0.002) / 0.022, 2.0) - pw((so.y + 0.0135 - 9.0 * so.x * so.x) / 0.0085, 2.0));
	c = mix(c, c * vec3(0.27, 0.19, 0.24), clamp(ring * 0.86 + bag * 0.62, 0.0, 0.96));
	c = mix(c, c * vec3(0.55, 0.47, 0.54), 0.6 * exp(-pw((ax - 0.072) / 0.018, 2.0) - pw((f.y + 0.034 + 0.25 * (0.07 - ax)) / 0.017, 2.0)));
	// the furrows between his brows, the lines over them, the folds from the nose, the creases under the eyes
	float ln = exp(-pw((ax - 0.0064 - 0.1 * max(f.y - EYE.y - 0.02, 0.0)) / 0.0013, 2.0)) * exp(-pw((f.y - EYE.y - 0.019) / 0.0105, 2.0)) * 0.75;
	for (int k = 0; k < 2; k++) {
		float yl = EYE.y + 0.045 + 0.0145 * float(k) - 0.006 * cos(ax * 60.0);
		ln = max(ln, exp(-pw((f.y - yl) / 0.0012, 2.0)) * smoothstep(0.055, 0.025, ax) * 0.42);
	}
	float fx = ax - 0.021 - 0.42 * max(-0.043 - f.y, 0.0);
	ln = max(ln, exp(-pw(fx / 0.0032, 2.0)) * smoothstep(-0.032, -0.046, f.y) * smoothstep(-0.085, -0.07, f.y) * 0.42);
	float uy = f.y - EYE.y + 0.0135 - 14.0 * pw(ax - EYE.x + 0.004, 2.0) + 0.12 * (ax - EYE.x);
	ln = max(ln, exp(-pw(uy / 0.0013, 2.0)) * smoothstep(0.024, 0.014, abs(ax - EYE.x + 0.004)) * 0.45);
	c = mix(c, c * vec3(0.32, 0.24, 0.28), ln);
	c *= 1.0 - 0.1 * exp(-pw((ax - 0.016) / 0.006, 2.0) - pw((f.y - NOSE_Y - 0.012) / 0.018, 2.0));
	c *= 1.0 - 0.12 * exp(-pw(f.x / 0.02, 2.0) - pw((f.y - MOUTH_Y + 0.016) / 0.006, 2.0));
	c *= 1.0 - 0.22 * smoothstep(0.075, 0.1, ax) * smoothstep(-0.03, -0.08, f.y);
	vec3 warm = c * vec3(1.14, 1.17, 1.0);
	c = mix(c, warm, exp(-pw(f.x / 0.045, 2.0) - pw((f.y - 0.065) / 0.028, 2.0)) * 0.45);
	c = mix(c, warm, exp(-pw(f.x / 0.007, 2.0) - pw((f.y - 0.01) / 0.03, 2.0)) * 0.4);
	c = mix(c, warm, exp(-pw((ax - 0.062) / 0.018, 2.0) - pw((f.y + 0.008) / 0.012, 2.0)) * 0.45);
	c = mix(c, warm, exp(-pw(f.x / 0.016, 2.0) - pw((f.y - CHIN_Y - 0.012) / 0.012, 2.0)) * 0.3);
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
	q.y -= 0.055 * q.x - 0.0002;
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
	vec2 bq = vec2(ax - EYE.x + 0.0012, f.y - EYE.y - 0.0152);
	float bt = bq.x / 0.0285;
	float arch = 0.001 * exp(-pw((bt - 0.3) / 0.6, 2.0)) - 0.0024 * smoothstep(0.55, 1.1, bt) + 0.0046 * bt - 0.0014 * smoothstep(-0.4, -1.0, bt);   // (heavy and near level, drawn down a little to his nose)
	float by = bq.y - arch;
	float bw = mix(0.0078, 0.0036, smoothstep(0.0, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.1, -0.6, bt));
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
	// the eyes' light on the lids round them: only a breath of it
	float spill = exp(-pw((ax - EYE.x) / 0.02, 2.0) - pw((f.y - EYE.y) / 0.0085, 2.0));
	emit += pow(eyes_col, vec3(2.2)) * spill * 0.022;
	// the eyes
	float wet;
	float eglow;
	vec4 e = eye(q, side, wet, eglow);
	c = mix(c, e.rgb, e.a);
	emit += pow(clamp(e.rgb, 0.0, 1.0), vec3(2.2)) * eglow * 0.95;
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
	c = mix(c, mouth_col, band(f.y - ml, 0.0007) * in_m * 0.95);
	float cy = mline(side * MOUTH_W);
	vec2 cq = vec2(ax - MOUTH_W - 0.0002, f.y - cy);
	c = mix(c, mouth_col, exp(-pw(cq.x / 0.0014, 2.0) - pw(cq.y / 0.0011, 2.0)) * 0.55);
	c *= 1.0 - 0.1 * exp(-pw((ax - MOUTH_W - 0.0024) / 0.0026, 2.0) - pw((f.y - cy) / 0.0034, 2.0));
	// a small crease curving round beside each corner, lit on the cheek's side
	vec2 lc = vec2(ax - MOUTH_W - 0.0052 + 60.0 * pw(f.y - cy - 0.0005, 2.0), f.y - cy - 0.0005);
	float lcm = exp(-pw(lc.y / 0.0062, 2.0));
	c *= 1.0 - 0.15 * exp(-pw(lc.x / 0.001, 2.0)) * lcm;
	c = mix(c, c * 1.05, exp(-pw((lc.x - 0.0025) / 0.002, 2.0)) * lcm);
	// the soft shade under the lower lip
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - lip_bot(0.0) + 0.0035) / 0.0025, 2.0));
	spec = mix(spec, 0.36, exp(-pw((ax - 0.068) / 0.02, 2.0) - pw((f.y + 0.004) / 0.012, 2.0)) * 0.5);
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.62;
	float spec = 0.3;
	vec3 back = skin_col * vec3(0.8, 0.3, 0.3) * 0.25;
	vec3 emit = vec3(0.0);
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
			c = face(c, rp, rough, spec, emit);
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
		float rpw = length(fwidth(rp));
		if (st > 0.0) {
			c = mix(c, mix(c * vec3(0.85, 0.85, 0.9), stubble_col, 0.2), st * 0.68);
			float k = 4200.0;
			float dots = smoothstep(0.56, 0.78, n3(rp * k));
			dots = mix(dots, 0.2, smoothstep(0.35, 1.1, rpw * k));
			c = mix(c, stubble_col, dots * st * 0.45);
			rough = mix(rough, 0.62, st);
			spec = mix(spec, 0.3, st);
		}
		// the beard over it (the skin pushed out there by beard_th)
		vec4 bd = beard(rp, q) * smoothstep(-0.18, -0.16, q.y);
		if (bd.a > 0.0) {
			c = mix(c, bd.rgb, bd.a);
			rough = mix(rough, 0.7, bd.a);
			spec = mix(spec, 0.2, bd.a);
			rim = mix(rim, 0.35, bd.a);
		}
	}
	if (part < 1.5 && !neck && q.y > -0.15 && vcol.g > 0.5) {
		// the hair on the skin and the shell over it, painted the same
		float wt;
		float al;
		float fine;
		float tuft;
		vec4 h = scalp(rp, q, wt, al, fine, tuft);
		// (the slopes are worked out for the skin beside the hair as well: they come from the pixels next door)
		vec3 nr = relief(nv, VERTEX, mix(tuft * 0.004, fine * 0.0022, wt) * h.a);
		vec3 t_top = strand_dir(VERTEX, nr, al);
		vec3 t_side = strand_dir(VERTEX, nr, q.y);
		if (h.a > 0.0) {
			hair_c = h.rgb;
			hair_a = h.a;
			nv = nr;
			NORMAL = nv;
			t_side *= sign(dot(t_side, t_top) + 1e-4);
			vec3 tf = unit(mix(t_side, t_top, wt), t_top);
			shine = (kk(tf, nv, vv, lv, -0.05, 120.0) * 0.7 + kk(tf, nv, vv, lv, 0.08, 18.0) * 0.3) * (0.85 + 0.2 * fine) * (0.35 + 0.65 * wt);
		}
	} else if (part > 1.5) {
		// the locks: strands along each, every one its own tone, silver or green as it was noted, dark where it lies into
		// the hair under it
		float seed = vcol.r;
		float along = UV.y;
		float sw = UV.x * 44.0 + 0.9 * sin(along * 5.0 + seed * 9.0);
		float s1 = n3(vec3(sw, along * 3.0, seed * 23.0));
		s1 = mix(s1, 0.5, smoothstep(0.35, 1.0, fwidth(sw)));
		float bw = n3(vec3(UV.x * 15.0 + 0.5 * sin(along * 4.0 + seed * 5.0), along * 1.6, seed * 31.0));
		float gw = n3(vec3(UV.x * 13.0 + 0.6 * sin(along * 3.0 + seed * 7.0), along * 1.4, seed * 17.0 + 40.0));
		float fine = 0.5 * s1 + 0.5 * bw;
		float up = sin(UV.x * 6.2832);
		float occ = 0.34 + 0.66 * smoothstep(-0.35, 0.5, up);
		hair_c = mix(hair_dark_col, hair_col * 1.3, 0.2 + 0.8 * fine);
		// silver and green as streaks through dark hair, never a whole lock of either
		float sil = smoothstep(0.62 - 0.6 * vcol.g, 1.08 - 0.42 * vcol.g, bw * 0.75 + 0.25 * s1) * smoothstep(0.02, 0.3, vcol.g) * mix(0.35, 1.0, smoothstep(0.02, 0.45, along));
		float grn = smoothstep(0.62 - 0.55 * vcol.b, 1.08 - 0.38 * vcol.b, gw * 0.8 + 0.2 * s1) * smoothstep(0.02, 0.3, vcol.b) * mix(0.25, 1.0, smoothstep(0.02, 0.5, along));
		hair_c = mix(hair_c, silver_col * (0.62 + 0.62 * s1), sil * 0.9);
		hair_c = mix(hair_c, green_col * (0.5 + 0.7 * s1), grn * 0.78);
		hair_c *= occ * mix(0.7, 1.0, smoothstep(0.0, 0.2, along));
		hair_a = 1.0;
		nv = relief(nv, VERTEX, 0.0016 * s1 + 0.0024 * bw);
		NORMAL = nv;
		vec3 tn = strand_dir(VERTEX, nv, along);
		shine = (kk(tn, nv, vv, lv, -0.05, 80.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 20.0) * 0.3) * (0.6 + 0.6 * fine) * occ;
	}
	if (hair_a > 0.0) {
		vec3 hc = hair_c + hair_light_col * (shine * 0.3 + fuzz * 0.08);
		c = mix(c, hc * min(1.0, 0.86 / max(max(hc.r, hc.g), max(hc.b, 1e-3))), hair_a);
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
	EMISSION = emit;
}
"""
