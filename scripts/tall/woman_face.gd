# The women's skull and face, shared by every women's tall head (Ted, Dec 8 night: "the female faces still need some
# TLC... they look like the foreheads just continue into sort of ear shapes"). Rebuilt from scratch: the old heads
# were a stretched sphere with the features as millimetre bumps on its front (a wide flat disc of a face whose temples
# and cheeks stood out sideways past the hair, no side planes, a flat profile). This one is built as a solid, the way
# a face is: a skull, a forehead that rounds back at its sides into the hair, a brow ridge over real eye sockets,
# temples that hollow in behind the outer brow, high cheekbones that turn back into side planes toward the ears, a
# midface under them carrying the lips, a jaw from an angle under each ear tapering to a soft rounded U chin, a nose
# with a real bridge to a tip forward of the cheeks. Stylized (big eyes, a small nose and mouth, a youthful soft
# fullness), but with the structure of a real face. General traits only, no one's likeness.
# Softened (Dec 8, the lead's round 5: the first version read handsome rather than pretty): the brow barely
# projects (forehead to bridge one gentle curve), the bridge starts low between the eyes (NASION is where the old one
# began: the nose now rises 1 cm under it) and runs straight to softly scooped to a small, slightly upturned tip, narrow
# nostrils' wings, a shorter lower face with a smaller softer chin, rounder jaw angles set higher and further back,
# apples of the cheeks under the eyes, a fuller lower lip.
#
# Everything is in the heads' DESIGN space: units from DC (the head's centre), +X her left, +Y up, +Z her front, before
# the heads grow it GROW times about PIVOT (as every tall women's head does). A head keeps its own hair, eyes, makeup and
# colours; only the surface under them and the places of the features come from here.
#
#   sdf(q, o)              the head as a solid (> 0 inside, roughly a distance in design units), q from DC
#   surface(d, o)          the skin the way d points from DC (the outermost crossing): what a head's _head_r returns
#   surface_fast(d, o)     the same from a cached 1-degree table (for hair placement: sub-millimetre off the face's
#                          fine features, much faster); never for the skin itself
#   shell(b, lat, lon, o)  the skin as one grid into a K.Bag (rows packed on the face, columns packed to the front)
#   shader_consts(o)       GLSL consts the heads' shaders use for the painted features (EYE, NOSE_Y, MOUTH_Y ...)
#   o (a Dictionary, all optional): "mouth_w", "smile" (the lips' width and the corners' lift), "eye_w" (the painted
#                          eye's half width: the lids are shaped to it), "eye" (Vector2: an eye's middle, x out from
#                          the nose, y from DC; default EYE: the sockets and lids follow it), "cheeks" (0..1 extra soft fullness),
#                          "nose" (scale of the nose's projection), "chin" (forward/back of the chin, design units)
#
# Feature places (design units from DC; the heads' painting and hair read them):
#   EYE (x, y) an eye's middle; EYE_W its painted half width; BROW_Y the brows' middle; NASION the top of the nose's
#   bridge; NOSE_Y the tip's height; MOUTH_Y the mouth's line in the middle; CHIN_Y the chin's fullest; TEMPLE the
#   temple's hollow (hair should cover it); EAR the ear's middle (under the hair); GONION the jaw's angle.
#   HAIR_SIDES: hairline rows (signed angle round the head from the front, height) for the sides and back that cover
#   the temples and the ears (mirror them for her right): a head writes its own forehead rows (|angle| < ~0.85) into
#   its HAIRLINE and ends them in these, or the side of the skull shows past the cheekbones as "ear shapes".
extends RefCounted

const DC := Vector3(0.0, 2.1015, 0.014)
const GROW := 1.05
const PIVOT := Vector3(0.0, 2.4, 0.014)

const EYE := Vector2(0.0398, 0.0056)
const EYE_W := 0.0258
const BROW_Y := 0.0301
const NASION := Vector2(0.0128, 0.1212)     # (y, z) the bridge's top, between the eyes
const NOSE_Y := -0.032
const MOUTH_Y := -0.0655
const MOUTH_W := 0.0222
const SMILE := 0.0045
const CHIN_Y := -0.097
const TEMPLE := Vector3(0.074, 0.034, 0.072)
const EAR := Vector3(0.088, -0.012, -0.014)
const GONION := Vector3(0.06, -0.066, -0.033)
const EYE_TURN := 0.32

const HAIR_SIDES := [[0.88, 0.03], [1.05, 0.0], [1.25, -0.028], [1.45, -0.052], [1.75, -0.07], [2.2, -0.085],
		[3.1416, -0.092], [4.08, -0.085]]

# The lower face from the front: its half width by height (straight, slightly hollow lines from under the cheekbones
# to the angles of the jaw at the mouth's level, about 0.8 of the cheekbones' width; a smooth taper from there to a
# broad U chin whose flat front is about 0.35 of it). And the profile: the face's front at the middle by height, before
# the nose and lips (the upper lip a touch ahead of the lower, the fold under it, the chin forward to the lower lip).
const FACE_W := [[-0.119, 0.015], [-0.11, 0.024], [-0.1, 0.0345], [-0.088, 0.047], [-0.077, 0.0565], [-0.066, 0.0635],
		[-0.052, 0.0685], [-0.036, 0.072], [-0.02, 0.0745], [-0.005, 0.075], [0.01, 0.074]]
const FACE_Z := [[-0.121, 0.078], [-0.113, 0.105], [-0.105, 0.1195], [-0.097, 0.1238], [-0.088, 0.1226], [-0.082, 0.1226],
		[-0.0725, 0.1237], [-0.062, 0.128], [-0.052, 0.1268], [-0.045, 0.125], [-0.038, 0.121], [-0.03, 0.117], [-0.02, 0.112],
		[-0.005, 0.106], [0.01, 0.103]]
# The same profile for the cheeks, without the upper lip's step (Dec 30: carried across the whole width of the face, the
# step drew a faint line from the mouth out to both sides wherever the light was hard). front_z eases from FACE_Z to this
# one from the mouth's corners (CHEEK_IN of the mouth's half width) outward over CHEEK_EASE. The two tables are the same
# from the chin's front down and from the nose's tip up: change one, change both.
const CHEEK_Z := [[-0.121, 0.078], [-0.113, 0.105], [-0.105, 0.1195], [-0.097, 0.1238], [-0.088, 0.1226], [-0.082, 0.1226],
		[-0.0725, 0.1241], [-0.062, 0.1252], [-0.052, 0.1252], [-0.045, 0.1239], [-0.038, 0.121], [-0.03, 0.117], [-0.02, 0.112],
		[-0.005, 0.106], [0.01, 0.103]]
const CHEEK_IN := 0.85
const CHEEK_EASE := 0.028

const DEFAULTS := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W, "eye": EYE, "cheeks": 0.0, "nose": 0.85, "chin": 0.0}

static var _cache := {}


static func opts(o: Dictionary) -> Dictionary:
	var out := DEFAULTS.duplicate()
	for k in o:
		out[k] = o[k]
	return out


# ---------------- field helpers ----------------

# An ellipsoid, > 0 inside (a close distance estimate).
static func _el(p: Vector3, c: Vector3, r: Vector3) -> float:
	var e := (p - c) / r
	var k0 := e.length()
	var k1 := (e / r).length()
	return -k0 * (k0 - 1.0) / maxf(k1, 1e-9)


# A tapered capsule from a (radius ra) to b (rb), > 0 inside.
static func _cap(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ba := b - a
	var t := clampf((p - a).dot(ba) / ba.length_squared(), 0.0, 1.0)
	return lerpf(ra, rb, t) - (p - a - ba * t).length()


# Smooth union / intersection of > 0-inside fields.
static func _u(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


static func _i(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


# v turned about +Y by -a (into a frame turned by a: its +x end set back).
static func _turn(v: Vector3, a: float) -> Vector3:
	var c := cos(a)
	var s := sin(a)
	return Vector3(c * v.x - s * v.z, v.y, s * v.x + c * v.z)


static func _g(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func smile_y(x: float, o: Dictionary) -> float:
	var m := clampf(x / float(o["mouth_w"]), -1.3, 1.3)
	return MOUTH_Y + float(o["smile"]) * m * m


static func bow(x: float) -> float:
	var ax := absf(x)
	return 0.0012 * exp(-pow((ax - 0.0048) / 0.0036, 2.0)) - 0.0005 * exp(-pow(x / 0.0018, 2.0))


# ---------------- the solid ----------------

static func sdf(q: Vector3, o: Dictionary) -> float:
	var p := Vector3(absf(q.x), q.y, q.z)
	# the skull: an egg, broadest behind and above the ears, narrowing to the forehead
	var cx := p.x / ((1.0 - 0.13 * smoothstep(-0.05, 0.11, p.z)) * (1.0 - 0.09 * smoothstep(0.03, -0.06, p.y)))
	var f := _el(Vector3(cx, p.y, p.z), Vector3(0.0, 0.03, -0.024), Vector3(0.097, 0.122, 0.116))
	if p.z < -0.08 and p.y > -0.02:
		return f
	# the forehead: a broad round, sloping back as it rises, its sides turning back into the skull
	f = _u(f, _el(p, Vector3(0.0, 0.043, 0.044), Vector3(0.068, 0.07, 0.084)), 0.03)
	# the brow ridge, ending at the outer brow: barely there (a woman's brow hardly projects: forehead to bridge is one
	# gentle curve in profile, not a shelf)
	f = _u(f, _el(p, Vector3(0.0, 0.024, 0.087), Vector3(0.062, 0.017, 0.03)), 0.03)
	# the temples hollow in behind the outer brow, above the cheekbone
	f = _i(f, -_el(p, Vector3(0.088, 0.03, 0.074), Vector3(0.016, 0.026, 0.03)), 0.022)
	# the cheekbones: high, the face's widest, standing a little out at the side and turning back into the side plane
	# (the arch on to the ear)
	f = _u(f, _el(p, Vector3(0.053, -0.009, 0.062), Vector3(0.023, 0.019, 0.04)), 0.03)
	f = _u(f, _el(p, Vector3(0.068, -0.008, 0.02), Vector3(0.012, 0.01, 0.05)), 0.014)
	# (between them and the nose, under the eyes: the broad flat front of the upper jaw)
	f = _u(f, _el(p, Vector3(0.027, -0.01, 0.07), Vector3(0.031, 0.019, 0.038)), 0.02)
	# (the apples of the cheeks: a young soft fullness just under the eyes toward the front, high above the mouth)
	f = _u(f, _el(p, Vector3(0.036, -0.019, 0.087), Vector3(0.02, 0.015, 0.021)), 0.022)
	# (nothing of the skull or the cheekbones may stand out past the lower face's outline below the cheekbones: from
	# the front the face is widest at the cheekbones, never lower down)
	var wl := face_w(p.y)
	var clip := wl - 0.001 + 0.3 * smoothstep(-0.042, 0.0, p.y) + 0.6 * maxf(-0.032 - p.z, 0.0) + 0.03 * smoothstep(0.045, -0.005, p.z) - p.x
	f = _i(f, clip, 0.022)
	# the lower face: at each height a cross-section rounded in front (the arch of the jaws), its sides turning back
	# flat to the jaw's back edge; its width follows face_w (straight, slightly hollow lines from under the cheekbones
	# to the angles of the jaw at the mouth's level, then a smooth taper to a broad U chin), its front follows face_z
	# (the profile: the upper lip a touch ahead of the lower, the chin forward to about the lower lip; beside the mouth the
	# lips' step fades out, so the cheeks run down in one curve)
	var ch := float(o["chin"])
	var zf := front_z(p.x, p.y, float(o["mouth_w"])) + ch * smoothstep(-0.075, -0.1, p.y)
	var dz := wl * wl / 0.052
	# (a horseshoe from above: the front a broad even curve, the sides running straight back from its widest)
	var lf := _el2(Vector2(p.x, maxf(p.z - (zf - dz), 0.0)), Vector2(wl, dz))
	# (its back edge: the jaw's ramus, under the ear)
	lf = _i(lf, p.z + 0.036, 0.03)
	# (its underside: one straight line in profile from under the chin up to the angle of the jaw under the ear; the angle
	# and the jawline's edge well rounded, so in three-quarter view the jaw turns softly instead of at a corner)
	var yb := lerpf(-0.069, -0.1145, clampf((p.z + 0.036) / 0.146, 0.0, 1.0))
	lf = _i(lf, (p.y - yb) * 0.95, 0.032)
	# (its top hides under the cheekbones and the eyes)
	lf = _i(lf, 0.004 - p.y, 0.02)
	f = _u(f, lf, 0.02)
	var full := float(o["cheeks"])
	if full > 0.0:
		f = _u(f, _el(p, Vector3(0.044, -0.022, 0.07), Vector3(0.02, 0.022, 0.03) * (0.6 + 0.4 * full)), 0.03)
	# the neck (hidden under the neck's own mesh below the jaw)
	f = _u(f, _cap(p, Vector3(0.0, -0.2, -0.01), Vector3(0.0, -0.05, -0.01), 0.052, 0.052), 0.008)
	if p.z < 0.07 or p.y < -0.13 or p.y > 0.08:
		return f
	# the eye sockets under the brow, the eyes rounding the lids out of them
	var ew := float(o["eye_w"])
	# (both turned with the face's curve, the outer corner set back)
	var ey: Vector2 = o["eye"]
	var pe := _turn(p - Vector3(ey.x, ey.y, 0.118), EYE_TURN) + Vector3(0.0, 0.0, 0.118)
	f = _i(f, -_el(pe, Vector3(0.001, 0.002, 0.13), Vector3(ew + 0.006, 0.02, 0.026)), 0.012)
	f = _u(f, _el(pe, Vector3(0.0, 0.0, 0.096), Vector3(ew * 1.12, 0.019, 0.02)), 0.006)
	# the nose: small, straight to softly scooped in profile; its bridge rises low between the eyes (it doesn't stand
	# proud at eye level) and runs to a small, slightly upturned tip; narrow nostrils' wings against the cheeks
	var nk := float(o["nose"])
	if p.x < 0.032 and p.y < 0.03 and p.y > -0.055:
		var tip := Vector3(0.0, NOSE_Y + 0.004, 0.1285 + 0.016 * nk)
		var root := Vector3(0.0, 0.003, NASION.y - 0.0105)
		var pn := Vector3(p.x * lerpf(1.45, 1.0, smoothstep(0.0, NOSE_Y, p.y)), p.y, p.z)
		# (the bridge: a rounded ridge whose section only widens going back into the face (a parabola across it), so its
		# sides never overhang the cheek (round bars did, and faced away from a camera in front: a pinhole beside the
		# nose) and shade in a soft gradient (flat steep sides drew a thin dark stroke on the side away from the sun))
		var end := tip + Vector3(0.0, 0.004, -0.002)
		var t := clampf((p.y - root.y) / (end.y - root.y), 0.0, 1.0)
		var za := lerpf(root.z, end.z, t) - 0.0072 * t * (1.0 - t) + 0.006
		var c := lerpf(0.02, 0.0095, smoothstep(0.05, 0.6, t))
		var nose := ((za - p.z) - pn.x * pn.x / c) / sqrt(1.0 + pow(2.0 * pn.x / c, 2.0))
		nose = _i(nose, root.y + 0.006 - p.y, 0.012)
		nose = _i(nose, p.y - end.y + 0.004, 0.005)
		nose = _u(nose, _el(p, tip, Vector3(0.0064, 0.006, 0.0066)), 0.006)
		# (the underside, from the tip back and a little down to the lip, the tip turned up: rounded, no ledge)
		nose = _u(nose, _cap(p, tip + Vector3(0, -0.003, -0.0035), Vector3(0.0, NOSE_Y - 0.0055, 0.1215), 0.0038, 0.0033), 0.0025)
		# (the lobule: one soft mass from the tip out to the nostrils' wings, so no groove between them catches a line of
		# shade)
		nose = _u(nose, _el(p, Vector3(0.0, NOSE_Y - 0.0008, tip.z - 0.0095), Vector3(0.0095, 0.0055, 0.0068)), 0.005)
		nose = _u(nose, _el(p, Vector3(0.0076, NOSE_Y - 0.0028, 0.1175 + 0.004 * nk), Vector3(0.0056, 0.0052, 0.0088)), 0.009)
		f = _u(f, nose, 0.013)
	# the fine forms of the front: lips, philtrum, the fold under the lip
	if p.z > 0.09 and p.x < 0.045 and p.y < -0.035:
		f += _mouth(q, o) * smoothstep(0.09, 0.11, p.z)
	return f


# The lower face's half width at height y (design units): the jaw's line seen from the front.
static func face_w(y: float) -> float:
	return _curve(FACE_W, y)


# The face's front at the middle (before the lips and the nose) at height y: the profile.
static func face_z(y: float) -> float:
	return _curve(FACE_Z, y)


# The face's front at x (from the middle, >= 0) and height y: face_z under and round the lips, the cheeks' smooth profile
# beside them (mw: the mouth's half width).
static func front_z(x: float, y: float, mw: float) -> float:
	var z := face_z(y)
	var x0 := mw * CHEEK_IN
	if x <= x0 or y <= -0.088 or y >= -0.03:
		return z
	return lerpf(z, _curve(CHEEK_Z, y), smoothstep(x0, x0 + CHEEK_EASE, x))


# Cubic Hermite through [[y, v], ...] sorted by y (Catmull-Rom slopes), flat past the ends.
static func _curve(tab: Array, y: float) -> float:
	var n := tab.size()
	if y <= float(tab[0][0]):
		return float(tab[0][1])
	if y >= float(tab[n - 1][0]):
		return float(tab[n - 1][1])
	var i := 0
	while float(tab[i + 1][0]) < y:
		i += 1
	var x0: float = tab[i][0]
	var x1: float = tab[i + 1][0]
	var v0: float = tab[i][1]
	var v1: float = tab[i + 1][1]
	var m0 := (v1 - float(tab[i - 1][1])) / (x1 - float(tab[i - 1][0])) if i > 0 else (v1 - v0) / (x1 - x0)
	var m1 := (float(tab[i + 2][1]) - v0) / (float(tab[i + 2][0]) - x0) if i + 2 < n else (v1 - v0) / (x1 - x0)
	var h := x1 - x0
	var t := (y - x0) / h
	var t2 := t * t
	var t3 := t2 * t
	return (2 * t3 - 3 * t2 + 1) * v0 + (t3 - 2 * t2 + t) * h * m0 + (-2 * t3 + 3 * t2) * v1 + (t3 - t2) * h * m1


# A 2D ellipse, > 0 inside.
static func _el2(p: Vector2, r: Vector2) -> float:
	var e := p / r
	var k0 := e.length()
	if k0 < 1.0:
		return (1.0 - k0) * minf(r.x, r.y)
	var k1 := (e / r).length()
	return -k0 * (k0 - 1.0) / maxf(k1, 1e-9)


# The lips and what is round them, as a push outward (design units) by x, y on the face's front.
static func _mouth(q: Vector3, o: Dictionary) -> float:
	var x := q.x
	var y := q.y
	var ax := absf(x)
	var mw := float(o["mouth_w"])
	var z := 0.0
	# the philtrum: two soft ridges from under the nose to the bow's peaks
	var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.004, MOUTH_Y + 0.009, y)
	z += 0.0008 * exp(-pow((ax - 0.0038) / 0.0017, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
	# the lips: the upper one with its bow, the lower one fuller and a touch behind it; the line between them
	var my := smile_y(x, o)
	var bw := bow(x)
	var wide := 0.0188 * mw / MOUTH_W
	z += 0.0046 * exp(-pow((y - my - 0.0036 - bw * 0.7) / 0.0032, 2.0)) * exp(-pow(x / wide, 4.0))
	z += 0.0068 * exp(-pow((y - my + 0.0068) / 0.0048, 2.0)) * exp(-pow(x / (wide * 0.92), 4.0))
	z -= 0.0011 * exp(-pow((y - my) / 0.0011, 2.0)) * (1.0 - smoothstep(0.85, 1.1, ax / mw))
	# (the corners tuck in; the smile lifts the cheeks a little beside them)
	z -= 0.0016 * _g(ax - mw - 0.001, y - smile_y(mw, o), 0.0035, 0.004)
	z += 0.0012 * _g(ax - mw - 0.006, y - my - 0.006, 0.007, 0.008)
	# the soft fold under the lower lip, the chin rounding forward under it
	z -= 0.0024 * _g(x, y - my + 0.0175, 0.015, 0.004)
	return z


# ---------------- the surface ----------------

# The outermost crossing of the solid along d (from DC): marched in from outside, then halved down.
static func surface(d: Vector3, o: Dictionary) -> Vector3:
	# (any key the dictionary lacks takes its default: one missing key fills them all in)
	for k in DEFAULTS:
		if not o.has(k):
			o = opts(o)
			break
	var dir := d.normalized()
	var t := 0.2
	var f := sdf(dir * t, o)
	var out_t := t
	var n := 0
	while f < 0.0 and n < 80:
		out_t = t
		t -= maxf(-f * 0.8, 0.0012)
		if t < 0.02:
			return dir * 0.02
		f = sdf(dir * t, o)
		n += 1
	var lo := t
	var hi := out_t
	for i in 14:
		var mid := (lo + hi) * 0.5
		if sdf(dir * mid, o) >= 0.0:
			lo = mid
		else:
			hi = mid
	return dir * ((lo + hi) * 0.5)


# From a 1-degree table of the surface's distance (filled as it is asked for), bilinear.
static func surface_fast(d: Vector3, o: Dictionary) -> Vector3:
	# (any key the dictionary lacks takes its default: one missing key fills them all in)
	for k in DEFAULTS:
		if not o.has(k):
			o = opts(o)
			break
	var key := o.hash()
	if not _cache.has(key):
		var arr := PackedFloat32Array()
		arr.resize(181 * 361)
		arr.fill(-1.0)
		_cache[key] = arr
	var tab: PackedFloat32Array = _cache[key]
	var dir := d.normalized()
	var el := rad_to_deg(asin(clampf(dir.y, -1.0, 1.0))) + 90.0
	var az := rad_to_deg(atan2(dir.x, dir.z)) + 180.0
	var i0 := clampi(int(floorf(el)), 0, 179)
	var j0 := clampi(int(floorf(az)), 0, 359)
	var fe := clampf(el - i0, 0.0, 1.0)
	var fa := clampf(az - j0, 0.0, 1.0)
	var r := [0.0, 0.0, 0.0, 0.0]
	for k in 4:
		var i := i0 + (k >> 1)
		var j := j0 + (k & 1)
		var idx := i * 361 + j
		if tab[idx] < 0.0:
			var e := deg_to_rad(i - 90.0)
			var a := deg_to_rad(j - 180.0)
			tab[idx] = surface(Vector3(cos(e) * sin(a), sin(e), cos(e) * cos(a)), o).length()
		r[k] = tab[idx]
	var rr := lerpf(lerpf(r[0], r[1], fa), lerpf(r[2], r[3], fa), fe)
	return dir * rr


# The skin as one grid (from the chin's underside round to the crown, every column round the head), rows packed
# between the chin and the brows, columns packed toward the front: the features get the triangles.
static func shell(b, lat: int, lon: int, o: Dictionary, c := Vector3.ZERO) -> void:
	o = opts(o)
	var rows := []
	var dens := func(th: float) -> float:
		return 1.0 + 1.2 * smoothstep(0.3, 0.42, th) * smoothstep(0.85, 0.7, th) + 1.6 * smoothstep(0.3, 0.55, th) * smoothstep(2.2, 1.9, th) + 2.2 * smoothstep(0.75, 0.95, th) * smoothstep(1.85, 1.65, th)
	var cum := [0.0]
	var steps := 400
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(PI * (k + 0.5) / steps)))
	var total: float = cum[steps]
	var kk := 0
	for i in lat + 1:
		var want := total * i / lat
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var th := PI * (kk + clampf((want - float(cum[kk])) / (float(cum[kk + 1]) - float(cum[kk])), 0.0, 1.0)) / steps
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), 1.7)
			row.append(c + surface(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)), o))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)


static func shader_consts(o := {}) -> String:
	var oo := opts(o)
	return ("const vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\nconst float NOSE_Y = %.5f;\n" +
			"const float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float SMILE = %.5f;\nconst float CHIN_Y = %.5f;\n" +
			"const float BROW_Y = %.5f;\n") % [oo["eye"].x, oo["eye"].y, float(oo["eye_w"]), NOSE_Y, MOUTH_Y, float(oo["mouth_w"]),
			float(oo["smile"]), CHIN_Y, BROW_Y]


# ---------------- the skin on the skeleton ----------------

# The model-space height (after GROW about PIVOT) below which the skin is the lower face: under the nose.
static func jaw_cut() -> float:
	return PIVOT.y + (DC.y + NOSE_Y - 0.01 - PIVOT.y) * GROW


# Puts a head's skin (its finished mesh, model space) on the skeleton as two pieces drawn alike: the lower face (every
# triangle under cut: the lips, the chin, the jaw and its underside) casts no shadow, the rest does. (Dec 9, Ted: "the
# neck and just below the neckline now has shadow": the neck mesh takes no shadows, so the chin's shadow began exactly
# where the body's skin takes over from it, a ragged dark band round the base of the neck. The brow and nose still
# shade the face, the hair still casts the head's shadow.) Returns the upper piece (named name); the lower one is
# name with "_Skin" made "_Jaw".
static func put_skin(sk: Skeleton3D, name: String, mesh: ArrayMesh, mat: Material, cut := -1.0) -> MeshInstance3D:
	var K = load("res://scripts/tall/tall_kit.gd")
	if cut < 0.0:
		cut = jaw_cut()
	var key := "split_%d_%.4f" % [mesh.get_instance_id(), cut]
	if not _cache.has(key):
		_cache[key] = _split(mesh, cut)
	var pair: Array = _cache[key]
	var mi: MeshInstance3D = K.put(sk, name, pair[0], mat)
	var jaw: MeshInstance3D = K.put(sk, name.replace("_Skin", "_Jaw") if name.contains("_Skin") else name + "Jaw", pair[1], mat)
	jaw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _split(m: ArrayMesh, cut: float) -> Array:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var up := PackedInt32Array()
	var lo := PackedInt32Array()
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		if v[a].y < cut and v[b].y < cut and v[c].y < cut:
			lo.append_array([a, b, c])
		else:
			up.append_array([a, b, c])
	var out := []
	for part in [up, lo]:
		arr[Mesh.ARRAY_INDEX] = part
		var mm := ArrayMesh.new()
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.append(mm)
	return out


# ---------------- the neck (the women's heads' own shadowless *Head_Neck mesh) ----------------

# A head's neck as its own mesh, not grown (model space; COLOR.a 0.5 marks it for the heads' shaders), the one Liora's and
# the Pegasus's heads drew first. (Dec 10, Ted: "Solenne, Storm Seraph, Rising Phoenix, Pegasus Maiden, Mother Nature,
# and Sun Priestess all still have the grey rectangle across their necks": on five of them it was the choker, which in
# the Wardrobe's light, its sun behind her, read as a dull grey bar across the neck; the chokers are gone, so the join
# they hid must not show.) Where the body's skin (tall_figure.gd's torso and its neck sheath) is outside the neck it goes
# in under it steeply, so the two cross in one clean line where the body turns its normals to the neck's (~1.93), and
# down there it is shaded with those very normals (F._neck_normal), easing to its own by 1.975; everywhere above it
# stands a clear 1.6 mm outside the body's skin (nearly level, the two flickered through each other as a grey mesh;
# crossing at a shallow angle the line showed in scallops). `renormal`: the head's own normal fix-up (or an empty
# Callable). Rings 2.5 mm apart from 1.9 to 1.96, 1 cm elsewhere.
static func neck_mesh(neck: Array, part: float, renormal := Callable(), around := 24) -> ArrayMesh:
	var key := "neck_%s_%.1f_%d" % [str(neck.hash()), part, around]
	if _cache.has(key):
		return _cache[key]
	var K = load("res://scripts/tall/tall_kit.gd")
	var F = load("res://scripts/tall/tall_figure.gd")
	var b = K.Bag.new()
	b.use(["chest", "head"])
	b.paint(Color(1, 1, 1, 0.5), part)
	var ys := []
	for i in 6:
		ys.append(1.84 + 0.01 * i)
	for i in 24:
		ys.append(1.9 + 0.0025 * i)
	for i in 9:
		ys.append(1.96 + 0.01 * i)
	var rings := []
	for y: float in ys:
		var t := (y - 1.84) / 0.2
		var r: float = K.curve(neck, y)
		var round := torso_round(y) if y < 1.975 else PackedFloat32Array()
		var ring := []
		for j in around:
			var a := TAU * j / around
			var rj := r
			if not round.is_empty():
				var tr := _round_at(round, a)
				rj = maxf(r - 0.004, tr + 0.0016 - 3.0 * maxf(tr - r, 0.0))
			ring.append(Vector3(cos(a) * rj, y, sin(a) * rj * 1.05 - 0.006 + 0.012 * t))
		rings.append(ring)
	b.tube(rings, false)
	var m: ArrayMesh = b.commit()
	if renormal.is_valid():
		m = renormal.call(m)
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var w := 1.0 - smoothstep(1.95, 1.975, v[i].y)
		if w > 0.0:
			var an := atan2((v[i].z - F.neck_zc(v[i].y)) / 1.05, v[i].x)
			n[i] = n[i].lerp(F._neck_normal(v[i].y, an), w).normalized()
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache[key] = out
	return out


# The body's torso surface round the neck at height y (tall_figure.gd's torso_point, sheath and fillet included): its
# radius in the neck's ellipse (x, and z / 1.05 about neck_zc) by direction, one value a degree.
static func torso_round(y: float) -> PackedFloat32Array:
	var F = load("res://scripts/tall/tall_figure.gd")
	var zc: float = F.neck_zc(y)
	var out := PackedFloat32Array()
	out.resize(360)
	out.fill(-1.0)
	var best := PackedFloat32Array()
	best.resize(360)
	best.fill(9.0)
	for k in 1440:
		var p: Vector3 = F.torso_point(y, TAU * k / 1440.0)
		var v := Vector2(p.x, (p.z - zc) / 1.05)
		var deg := fposmod(atan2(v.y, v.x), TAU) * 360.0 / TAU
		var bin := int(roundf(deg)) % 360
		var off := absf(deg - roundf(deg))
		if off < best[bin]:
			best[bin] = off
			out[bin] = v.length()
	for pass_i in 8:
		for d in 360:
			if out[d] < 0.0:
				var l := out[(d + 359) % 360]
				var nn := out[(d + 1) % 360]
				out[d] = maxf(l, nn) if l < 0.0 or nn < 0.0 else 0.5 * (l + nn)
	return out


static func _round_at(round: PackedFloat32Array, a: float) -> float:
	var deg := fposmod(a, TAU) * 360.0 / TAU
	var i := int(floorf(deg)) % 360
	return lerpf(round[i], round[(i + 1) % 360], deg - floorf(deg))
