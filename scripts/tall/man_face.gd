# The men's skull and face, shared by the male angels' tall heads (Dec 13, the owner-only set's owner's note: "The male
# angels' heads and face shapes need to be reworked. Please start with the Mother Nature angel's head base-structure.
# Give the face a squared off, manly jaw/jawline."). Mother Nature's head is woman_face.gd (WF); this is WF's structure
# (the same egg skull with temples, a brow over real eye sockets, cheekbones turning back into side planes, a lofted
# lower face that can't bulge, a convex profile, classic proportions) made a man's:
#   - a squared jaw: the lower face holds its width down to an angle under each ear (wider gonion, about 116 degrees in
#     profile: the ramus leans back), the jawline crisp under the ears, then straight in to a broad chin whose front is
#     flat with square corners (from the front a broad squared U, never a V);
#   - a longer lower third, the chin forward and deeper;
#   - a heavier, lower, straighter brow ridge and deeper sockets;
#   - no young cheek apples; a larger straighter nose (the bridge rising higher, the tip not upturned, broader wings);
#   - thinner lips (or none, `lips` 0, for a head that shapes its own mouth on top).
# No makeup here or in the heads built on it: each head paints its own brows (thick, straight), eyes, hair and beard.
# General traits only, no one's likeness.
#
# Space: the men's heads' DESIGN space, units from the men's HEAD_C (0, 2.093, 0.016) in model space, +X his left, +Y up,
# +Z his front, NOT grown (the men's heads aren't). Inside, the solid is built in WF's units and drawn S times about O, so
# every WF number below reads the same as in woman_face.gd.
#
#   sdf(q, o)            the head as a solid (> 0 inside, roughly a distance), q from HEAD_C
#   surface(d, o)        the skin the way d points from HEAD_C (the outermost crossing): what a head's _head_r returns
#   surface_fast(d, o)   the same from a cached 1-degree table (for hair placement only, never the skin itself)
#   o (Dictionary, all optional, MEN'S units): "eye" (Vector2 an eye's middle), "eye_w" (the painted eye's half width),
#     "mouth_w", "smile" (MF's own lips' width and corner lift), "lips" (0..1: MF's own lips; 0 for a head that adds its own
#     mouth), "nose" (the nose's projection scale), "chin" (the chin forward/back, men's units), "jaw" (extra jaw width,
#     a fraction: 0.03 is 3% wider at the angle)
# Feature places (men's units from HEAD_C; the heads' painting reads them): EYE, EYE_W, BROW_Y, NOSE_Y, MOUTH_Y, CHIN_Y,
# EAR (the ear's middle, on the skull's side), GONION (the jaw's angle).
extends RefCounted

const WF = preload("res://scripts/tall/woman_face.gd")

const S := 1.15
const O := Vector3(0.0, 0.0015, 0.004)

# (WF units)
const W_NOSE_Y := -0.032
const W_MOUTH_Y := -0.0655
const W_CHIN_Y := -0.1
const W_EAR := Vector3(0.0887, -0.012, -0.022)
const W_GONION := Vector3(0.066, -0.08, -0.036)

# (men's units)
const EYE := Vector2(0.0398 * S, 0.0056 * S + 0.0015)
const EYE_W := 0.0238
const BROW_Y := 0.0265 * S + 0.0015
const NOSE_Y := W_NOSE_Y * S + 0.0015
const MOUTH_Y := W_MOUTH_Y * S + 0.0015
const MOUTH_W := 0.03
const SMILE := 0.003
const CHIN_Y := W_CHIN_Y * S + 0.0015
const EAR := Vector3(W_EAR.x * S, W_EAR.y * S + 0.0015, W_EAR.z * S + 0.004)
const GONION := Vector3(W_GONION.x * S, W_GONION.y * S + 0.0015, W_GONION.z * S + 0.004)

# The lower face from the front (WF units): its half width by height. It holds its width lower than a woman's, to the
# jaw's angle under each ear, then runs in to a broad chin.
const FACE_W := [[-0.128, 0.022], [-0.122, 0.032], [-0.116, 0.04], [-0.108, 0.047], [-0.099, 0.054], [-0.09, 0.06],
		[-0.081, 0.065], [-0.072, 0.068], [-0.06, 0.0695], [-0.046, 0.0718], [-0.03, 0.0738], [-0.014, 0.0752],
		[0.002, 0.0758], [0.012, 0.0752]]
# The profile (WF units): the face's front at the middle by height, before the nose and lips. The chin deeper and
# further down than a woman's, its front nearly upright (flat), the fold under the lower lip.
const FACE_Z := [[-0.128, 0.08], [-0.122, 0.104], [-0.116, 0.1195], [-0.109, 0.1252], [-0.101, 0.1266], [-0.093, 0.1258],
		[-0.087, 0.124], [-0.081, 0.1233], [-0.0725, 0.1245], [-0.062, 0.127], [-0.052, 0.1262], [-0.045, 0.125],
		[-0.038, 0.1215], [-0.03, 0.1175], [-0.02, 0.1125], [-0.005, 0.1065], [0.01, 0.1035]]

const DEFAULTS := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W, "eye": EYE, "lips": 1.0, "nose": 1.1, "chin": 0.0,
		"jaw": 0.0}

static var _cache := {}


# The options filled in, with their WF-unit forms (keys starting "w") for the solid.
static func opts(o: Dictionary) -> Dictionary:
	var out := DEFAULTS.duplicate()
	for k in o:
		out[k] = o[k]
	var e: Vector2 = out["eye"]
	out["weye"] = Vector2(e.x / S, (e.y - O.y) / S)
	out["wew"] = float(out["eye_w"]) / S
	out["wmw"] = float(out["mouth_w"]) / S
	out["wsmile"] = float(out["smile"]) / S
	out["wchin"] = float(out["chin"]) / S
	return out


static func _full(o: Dictionary) -> Dictionary:
	return o if o.has("weye") else opts(o)


# ---------------- helpers (WF's) ----------------

static func _el(p: Vector3, c: Vector3, r: Vector3) -> float:
	var e := (p - c) / r
	var k0 := e.length()
	var k1 := (e / r).length()
	return -k0 * (k0 - 1.0) / maxf(k1, 1e-9)


static func _cap(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ba := b - a
	var t := clampf((p - a).dot(ba) / ba.length_squared(), 0.0, 1.0)
	return lerpf(ra, rb, t) - (p - a - ba * t).length()


static func _u(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


static func _i(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


static func _turn(v: Vector3, a: float) -> Vector3:
	var c := cos(a)
	var s := sin(a)
	return Vector3(c * v.x - s * v.z, v.y, s * v.x + c * v.z)


static func _g(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func face_w(y: float) -> float:
	return WF._curve(FACE_W, y)


# The jaw's corners drawn in a little (Dec 15, Ted's wife: the men's faces are "SO MUCH better", but the jaw "a little
# less wide and boxy when viewed from the front. Just make very subtle changes... I don't want them to look feminine").
# A share off the lower face's width, most round the jaw's angle and the corners of the chin (y about -0.092, WF units),
# nothing at the cheekbones; at most JAW_IN (about 3 mm a side at real size). The angle, the crisp jawline and the
# broad flat chin are unchanged, so it stays a man's jaw: only less of a box from the front.
const JAW_IN := 0.058
const JAW_IN_Y := -0.093
const JAW_IN_S := 0.022
static func jaw_narrow(y: float) -> float:
	var t := (y - JAW_IN_Y) / JAW_IN_S
	return 1.0 - JAW_IN * exp(-t * t)


# v0.15 (the owner-only set's note, Dec 17: jaws narrower, toward the Doom Herald's goatee width): the lower face drawn
# in toward the chin, a quarter narrower at the chin and nothing above the mouth. Every man on this face gets it.
const JAW_TAPER := 0.25
static func _taper(y: float) -> float:
	return 1.0 - JAW_TAPER * smoothstep(-0.035, -0.105, y)


static func face_z(y: float) -> float:
	return WF._curve(FACE_Z, y)


# A 2D superellipse (power n), > 0 inside: n 2 an ellipse, higher squarer.
static func _se2(p: Vector2, r: Vector2, n: float) -> float:
	var e := Vector2(absf(p.x) / r.x, absf(p.y) / r.y)
	var k0 := pow(pow(e.x, n) + pow(e.y, n), 1.0 / n)
	return (1.0 - k0) * minf(r.x, r.y)


# ---------------- the solid ----------------

static func sdf(q: Vector3, o: Dictionary) -> float:
	o = _full(o)
	return _sdf_w((q - O) / S, o) * S


# The solid in WF units (woman_face.gd's sdf, made a man's: see the header).
static func _sdf_w(q: Vector3, o: Dictionary) -> float:
	var p := Vector3(absf(q.x), q.y, q.z)
	# the skull: WF's egg, a little broader
	var cx := p.x / ((1.0 - 0.13 * smoothstep(-0.05, 0.11, p.z)) * (1.0 - 0.09 * smoothstep(0.03, -0.06, p.y)))
	var f := _el(Vector3(cx, p.y, p.z), Vector3(0.0, 0.03, -0.024), Vector3(0.106, 0.116, 0.118))
	if p.z < -0.08 and p.y > -0.02:
		return f
	# the forehead, sloping back a touch more as it rises
	f = _u(f, _el(p, Vector3(0.0, 0.041, 0.042), Vector3(0.07, 0.07, 0.084)), 0.03)
	# the brow ridge: heavier, lower and straighter than a woman's, a soft shelf over the eyes ending at the outer brow
	f = _u(f, _el(p, Vector3(0.0, 0.0235, 0.0905), Vector3(0.066, 0.0155, 0.031)), 0.022)
	f = _u(f, _el(p, Vector3(0.0, 0.019, 0.105), Vector3(0.016, 0.011, 0.016)), 0.014)
	# the temples hollow in behind the outer brow
	f = _i(f, -_el(p, Vector3(0.093, 0.03, 0.074), Vector3(0.012, 0.022, 0.026)), 0.022)
	# the cheekbones, turning back into the side plane (the arch on to the ear)
	f = _u(f, _el(p, Vector3(0.054, -0.009, 0.062), Vector3(0.023, 0.019, 0.04)), 0.03)
	f = _u(f, _el(p, Vector3(0.069, -0.008, 0.02), Vector3(0.012, 0.01, 0.05)), 0.014)
	# (the broad flat front of the upper jaw under the eyes; no young apples of the cheeks)
	f = _u(f, _el(p, Vector3(0.027, -0.01, 0.07), Vector3(0.031, 0.019, 0.038)), 0.02)
	# (nothing of the skull or the cheekbones stands out past the lower face's outline below the cheekbones)
	var jw := (1.0 + float(o["jaw"]) * smoothstep(-0.02, -0.08, p.y)) * jaw_narrow(p.y) * _taper(p.y)
	var wl := face_w(p.y) * jw
	var clip := wl - 0.001 + 0.3 * smoothstep(-0.042, 0.0, p.y) + 0.6 * maxf(-0.032 - p.z, 0.0) + 0.03 * smoothstep(0.045, -0.005, p.z) - p.x
	f = _i(f, clip, 0.022)
	# the lower face: WF's horseshoe sections, squarer toward the chin (a flat front with square corners)
	var zf := face_z(p.y) + float(o["wchin"]) * smoothstep(-0.08, -0.105, p.y)
	var sq := smoothstep(-0.085, -0.11, p.y)
	var dz := wl * wl / lerpf(0.052, 0.064, sq)
	var lf := _se2(Vector2(p.x, maxf(p.z - (zf - dz), 0.0)), Vector2(wl, dz), lerpf(2.0, 3.1, sq))
	# (its back edge, the ramus under the ear, leaning back as it rises: with the underside, about 116 degrees)
	lf = _i(lf, p.z + 0.036 + 0.2 * (p.y - W_GONION.y), 0.022)
	# (its underside: one straight line in profile from under the chin to the angle under the ear, lower than a woman's;
	# the edge crisper, so the jawline reads under the ears and the chin's corners stay square)
	var yb := lerpf(W_GONION.y, -0.115, clampf((p.z + 0.036) / 0.151, 0.0, 1.0))
	lf = _i(lf, (p.y - yb) * 0.95, lerpf(0.02, 0.013, smoothstep(0.0, 0.1, p.z)))
	# (its top hides under the cheekbones and the eyes)
	lf = _i(lf, 0.004 - p.y, 0.02)
	f = _u(f, lf, 0.02)
	# (a man's flat cheeks under the cheekbones: filled out level to the jaw, no hollow to catch a dark patch; inside the
	# lower face's outline, so the face stays widest at the cheekbones)
	f = _u(f, _el(p, Vector3(0.049, -0.034, 0.058), Vector3(0.021, 0.03, 0.042)), 0.03)
	# the neck (inside the figure's neck under the jaw: a man's, as thick as M.NECK)
	f = _u(f, _cap(p, Vector3(0.0, -0.2, -0.0155), Vector3(0.0, -0.05, -0.0155), 0.058, 0.058), 0.008)
	if p.z < 0.07 or p.y < -0.14 or p.y > 0.08:
		return f
	# the eye sockets, a little deeper under the heavier brow; the eyes rounding the lids out of them
	var ew := float(o["wew"])
	var ey: Vector2 = o["weye"]
	var pe := _turn(p - Vector3(ey.x, ey.y, 0.118), WF.EYE_TURN) + Vector3(0.0, 0.0, 0.118)
	f = _i(f, -_el(pe, Vector3(0.001, 0.002, 0.13), Vector3(ew + 0.0065, 0.0195, 0.0285)), 0.012)
	f = _u(f, _el(pe, Vector3(0.0, -0.0005, 0.096), Vector3(ew * 1.12, 0.018, 0.02)), 0.006)
	# the nose: larger and straighter than a woman's; the bridge rising higher between the eyes, a firm tip (not turned
	# up), broader wings
	var nk := float(o["nose"])
	if p.x < 0.037 and p.y < 0.034 and p.y > -0.058:
		var tip := Vector3(0.0, W_NOSE_Y + 0.0022, 0.1285 + 0.016 * nk)
		var root := Vector3(0.0, 0.008, WF.NASION.y - 0.0085)
		var pn := Vector3(p.x * lerpf(1.35, 1.0, smoothstep(0.0, W_NOSE_Y, p.y)), p.y, p.z)
		var end := tip + Vector3(0.0, 0.004, -0.002)
		var t := clampf((p.y - root.y) / (end.y - root.y), 0.0, 1.0)
		var za := lerpf(root.z, end.z, t) - 0.003 * t * (1.0 - t) + 0.006
		var c := lerpf(0.022, 0.0115, smoothstep(0.05, 0.6, t))
		var nose := ((za - p.z) - pn.x * pn.x / c) / sqrt(1.0 + pow(2.0 * pn.x / c, 2.0))
		nose = _i(nose, root.y + 0.006 - p.y, 0.012)
		nose = _i(nose, p.y - end.y + 0.004, 0.005)
		nose = _u(nose, _el(p, tip, Vector3(0.0074, 0.0068, 0.0072)), 0.006)
		nose = _u(nose, _cap(p, tip + Vector3(0, -0.0035, -0.0035), Vector3(0.0, W_NOSE_Y - 0.0058, 0.1215), 0.0042, 0.0036), 0.0025)
		nose = _u(nose, _el(p, Vector3(0.0, W_NOSE_Y - 0.0012, tip.z - 0.0105), Vector3(0.0108, 0.006, 0.0074)), 0.005)
		nose = _u(nose, _el(p, Vector3(0.0088, W_NOSE_Y - 0.003, 0.1175 + 0.004 * nk), Vector3(0.0063, 0.0058, 0.0094)), 0.009)
		f = _u(f, nose, 0.013)
	# the lips (thinner than a woman's) and the fold under them
	var lips := float(o["lips"])
	if p.z > 0.09 and p.x < 0.05 and p.y < -0.035:
		f += _mouth(q, o, lips) * smoothstep(0.09, 0.11, p.z)
	return f


static func smile_y_w(x: float, o: Dictionary) -> float:
	var m := clampf(x / float(o["wmw"]), -1.3, 1.3)
	return W_MOUTH_Y + float(o["wsmile"]) * m * m


# The lips and what is round them as a push outward (WF units). With lips 0 only the fold under the lower lip stays
# (the head shapes its own mouth on the surface).
static func _mouth(q: Vector3, o: Dictionary, lips: float) -> float:
	var x := q.x
	var y := q.y
	var ax := absf(x)
	var mw := float(o["wmw"])
	var z := 0.0
	if lips > 0.0:
		var ph := smoothstep(W_NOSE_Y - 0.009, W_NOSE_Y - 0.013, y) * smoothstep(W_MOUTH_Y + 0.004, W_MOUTH_Y + 0.009, y)
		z += 0.0008 * exp(-pow((ax - 0.004) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
		var my := smile_y_w(x, o)
		var bw := WF.bow(x) * 0.6
		var wide := 0.0188 * mw / WF.MOUTH_W
		z += lips * 0.0033 * exp(-pow((y - my - 0.003 - bw * 0.7) / 0.0027, 2.0)) * exp(-pow(x / wide, 4.0))
		z += lips * 0.0046 * exp(-pow((y - my + 0.0058) / 0.0041, 2.0)) * exp(-pow(x / (wide * 0.92), 4.0))
		z -= lips * 0.001 * exp(-pow((y - my) / 0.001, 2.0)) * (1.0 - smoothstep(0.85, 1.1, ax / mw))
		z -= lips * 0.0014 * _g(ax - mw - 0.001, y - smile_y_w(mw, o), 0.0035, 0.004)
	# the fold under the lower lip, the chin rounding forward under it
	z -= 0.0022 * _g(x, y - W_MOUTH_Y + 0.0165, 0.017, 0.004)
	return z


# ---------------- the surface ----------------

# The outermost crossing of the solid along d (from HEAD_C, men's units).
static func surface(d: Vector3, o: Dictionary) -> Vector3:
	o = _full(o)
	var dir := d.normalized()
	var t := 0.25
	var f := sdf(dir * t, o)
	var out_t := t
	var n := 0
	while f < 0.0 and n < 90:
		out_t = t
		t -= maxf(-f * 0.8, 0.0013)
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


# From a 1-degree table of the surface's distance (filled as it is asked for), bilinear: for hair placement only.
static func surface_fast(d: Vector3, o: Dictionary) -> Vector3:
	o = _full(o)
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
