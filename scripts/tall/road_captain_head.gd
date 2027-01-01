# Heaven's Road Captain's head (the angel RoadCaptain, road_captain.gd; Dec 22): a kind, tough old uncle. An ORIGINAL
# face, no one's likeness, on the men's shared face (man_face.gd, MF); the paint starts from Winter's
# (season_winter_head.gd):
#   - weathered, ruddy skin, laugh lines, a faint smile under the beard, thick charcoal brows over the frames;
#   - a big full beard down to the notch of his collarbones: the face's OWN skin pushed out to a round volume (_beard_out:
#     two ellipsoids, the jaw's fullness and the long rounded end), never a shell; painted in fine strands (beard() in
#     SHADER). Its lower end rides partly on his chest (_beard_rule), so it lies on it when he looks down;
#   - a thick moustache (_tache_mesh): one smooth lofted sweep a side, rooted in the beard, parted under the nose, its
#     ends turned up a little;
#   - thick swept-back hair, steel grey going silver at the temples: ONE shell close to the skull (_cap_r), its volume a
#     quiff over the forehead, broad soft locks running back from it; every strand runs from the hairline back to the
#     nape in one flow (comb(): the same in SHADER), into the sideburns and so into the beard;
#   - black shades (_shades_mesh): thick frames fitted to the actual skin with pads on the nose's sides, dark lenses
#     that take the sky, arms over the temples, over the ears' roots and hooked down behind them.
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag, all on the head bone (the
# neck chest-to-head).
#
#   add(sk, role, palette) ; hull() ; surface(dir) ; material(palette)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns and halos fit the same)
const HEAD_R := Vector3(0.119, 0.17, 0.153)
const DC := HEAD_C
const DR := HEAD_R

# Colours as seen (the shader turns them linear).
const PALETTE := {      # (Color -> vec3 uniforms arrive linear: material() turns them back, SHADER turns them once)
	"skin": "#e5c5af",
	"hair": "#858a92", "hair_dark": "#393c43", "hair_light": "#d5dae0",
	"beard": "#bcc0c5", "beard_dark": "#5d6169",
	"eyes": "#6b4a2e", "eyes_ring": "#2c1c10", "eyes_light": "#a87b4a", "eye_glow": "#000000",
	"brows": "#6e6d70", "lashes": "#3a3030", "lids": "#b9836a",
	"lips": "#b57868", "lips_low": "#c08576", "mouth": "#5a2f29",
	"frame": "#1b1b1e", "lens": "#0e1013", "lens_sky": "#8fa3b8", "steel": "#c9ced4",
}

const P_SKIN := 0.0
const P_HAIR := 1.0
const P_TACHE := 2.0     # the moustache (UV.x round it from its root, UV.y along)
const P_FRAME := 20.0
const P_LENS := 21.0     # (UV the lens, -1..1)
const P_STEEL := 22.0    # the hinges' pins

# Where the face's features are (from HEAD_C): MF's.
const EYE := MF.EYE
const EYE_W := 0.0236
const NOSE_Y := MF.NOSE_Y
const MOUTH_Y := -0.0735       # the closed mouth's line at its middle
const MOUTH_W := 0.0285
const GRIN := 0.0034           # (a small warm smile)
const CHIN_Y := MF.CHIN_Y
const EAR := MF.EAR


# The hairline by the angle round the head (0 the front, PI the back), ONE smooth curve through every row (K.curve; the
# shader's hl_tab is the same): an older man's, a little back at the temples, down into sideburns that run into the
# beard, up over the ears, low at the nape.
const HAIRLINE := [[0.0, 0.074], [0.25, 0.079], [0.45, 0.087], [0.6, 0.088], [0.75, 0.08], [0.9, 0.06], [1.05, 0.03],
		[1.2, -0.004], [1.35, -0.024], [1.5, -0.02], [1.6, 0.012], [1.72, 0.032], [1.85, 0.018], [2.0, -0.03], [2.3, -0.085],
		[2.7, -0.108], [3.1416, -0.114]]

# Model-space rest points.
const ANCHORS := {
	"ear_l": Vector3(0.119, 2.058, -0.01), "ear_r": Vector3(-0.119, 2.058, -0.01),
	"brow": Vector3(0.0, 2.13, 0.168), "chin": Vector3(0.0, 1.966, 0.164),
	"crown": Vector3(0.0, 2.3, 0.0), "nape": Vector3(0.0, 1.98, -0.11),
}

const FACE := {"eye": EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": MOUTH_W, "jaw": 0.03}

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	K.put(sk, "RC_Skin", _skin_mesh(), one)
	K.put(sk, "RC_Hair", _hair_mesh(), one)
	K.put(sk, "RC_Moustache", _tache_mesh(), one)
	K.put(sk, "RC_Shades", _shades_mesh(), one)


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


static func _smooth_path(path: Array, passes: int) -> void:
	for pass_i in passes:
		var src := path.duplicate()
		for i in range(1, path.size() - 1):
			path[i] = (src[i - 1] as Vector3) * 0.25 + (src[i] as Vector3) * 0.5 + (src[i + 1] as Vector3) * 0.25


# ---------------- the mouth (the same curves are in SHADER) ----------------
# m = x / MOUTH_W. Closed: the lips meet along mline, the corners level.

static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func mline(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y + 0.0009 * m * m + GRIN * pow(smoothstep(0.15, 1.0, absf(m)), 1.6) - 0.0004 * exp(-pow(x / 0.006, 2.0))


static func lip_top(x: float) -> float:
	var m := _m(x)
	var ax := absf(x)
	var bow := 0.0052 + 0.0008 * exp(-pow((ax - 0.0056) / 0.0032, 2.0)) - 0.0007 * exp(-pow(x / 0.0022, 2.0))
	return mline(x) + bow * pow(maxf(1.0 - m * m, 0.0), 0.55)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mline(x) - 0.0072 * pow(maxf(1.0 - m * m, 0.0), 0.62)


# ---------------- the head's surface (MF) ----------------

static func _head_r(d: Vector3) -> Vector3:
	return _beard_out(_bare(d))


# The bare face the way d points, before the beard.
static func _bare(d: Vector3) -> Vector3:
	var p := MF.surface(d, FACE)
	# (behind the beard, under the ears, one soft slope from the side of his head down into the neck: no jaw corner, no
	# step, ending just inside the figure's neck)
	var az := atan2(absf(p.x), p.z)
	var fw := smoothstep(1.0, 1.4, az) * smoothstep(2.6, 2.1, az) * smoothstep(LOFT_TOP + 0.012, LOFT_TOP - 0.012, p.y)
	if fw > 0.0:
		var nzc := M.neck_zc(p.y + DC.y) - DC.z
		var hv := Vector2(p.x, (p.z - nzc) / 1.05)
		hv *= lerpf(hv.length(), _loft(az, p.y), fw) / maxf(hv.length(), 1e-5)
		p = Vector3(hv.x, p.y, nzc + hv.y * 1.05)
	if d.z > 0.0:
		p.z += _mouth_z(p) * smoothstep(0.25, 0.75, d.z)
		# (round old cheeks, lifted by the smile)
		p += p.normalized() * 0.0045 * g2(absf(p.x) - 0.06, p.y + 0.034, 0.024, 0.02) * smoothstep(0.2, 0.6, d.z)
	return p


const LOFT_TOP := -0.012       # that slope: from here (under the ear's middle)...
const LOFT_BOT := -0.112       # ...to here

static func _loft(az: float, y: float) -> float:
	var t := clampf((LOFT_TOP - y) / (LOFT_TOP - LOFT_BOT), 0.0, 1.0)
	return lerpf(_loft_r(az), K.curve(M.NECK, clampf(y + DC.y, 1.95, 2.04)) - 0.0016, t * t * (3.0 - 2.0 * t))


# How far the side of his head stands from the neck's axis at LOFT_TOP, by the angle round it (kept: asked for often).
static func _loft_r(az: float) -> float:
	if not _cache.has("loft"):
		var tab := []
		for i in 25:
			var a := PI * i / 24.0
			var dir := Vector3(sin(a), 0, cos(a))
			var e := _elev_at(dir, LOFT_TOP)
			var q := _head_fast(dir * cos(e) + Vector3.UP * sin(e))
			tab.append([a, Vector2(q.x, (q.z - M.neck_zc(q.y + DC.y) + DC.z) / 1.05).length()])
		_cache["loft"] = tab
	return K.curve(_cache["loft"], az)


# ---------------- the beard (the same mask is in SHADER's beard_sd) ----------------
# A full beard: from the sideburns down the cheeks, round the jaw and well under the chin; the lower lip kept clear.
static func strap_top(az: float) -> float:
	return -0.064 + 0.014 * smoothstep(0.35, 0.8, az) + 0.022 * smoothstep(0.8, 1.12, az) + 0.045 * smoothstep(1.12, 1.35, az)


# Signed distance (roughly, metres of face) inside the beard: > 0 where it grows.
static func beard_sd(q: Vector3) -> float:
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(ax, q.z)
	var sd := strap_top(az) - y
	var mtop := minf(NOSE_Y - 0.0115, lip_top(q.x) + 0.0125)
	var ex := ax / (MOUTH_W + 0.024)
	var ey := (y - MOUTH_Y + 0.006) / 0.052
	sd = maxf(sd, minf(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035))
	var dy := maxf(y - lip_top(q.x), lip_bot(q.x) - y)
	var dl := maxf(dy, ax - MOUTH_W)
	sd = minf(sd, dl - 0.0012)
	sd = minf(sd, (1.44 + 0.08 * smoothstep(-0.03, -0.09, y) - az) * 0.055)
	return sd


# The beard's volume: the skin is blown out along its own direction to two ellipsoids melted together (from HEAD_C): the
# fullness round his jaw, and the long end, rounded, down to the notch of his collarbones. Thin along its edges.
const BEARD_C := Vector3(0.0, -0.098, 0.05)
const BEARD_R := Vector3(0.0985, 0.082, 0.11)
const BEARD_C2 := Vector3(0.0, -0.148, 0.09)
const BEARD_R2 := Vector3(0.077, 0.1, 0.066)

# How far out along d (from HEAD_C) an ellipsoid's far side is; 0 if d misses it.
static func _far(d: Vector3, c: Vector3, r: Vector3) -> float:
	var o := -c / r
	var e := d / r
	var a := e.dot(e)
	var b := o.dot(e)
	var disc := b * b - a * (o.dot(o) - 1.0)
	return maxf((-b + sqrt(disc)) / a, 0.0) if disc > 0.0 else 0.0


static func _beard_out(p: Vector3) -> Vector3:
	var sd := beard_sd(p)
	if sd <= 0.0:
		return p
	var l := p.length()
	var d := p / l
	var f1 := _far(d, BEARD_C, BEARD_R)
	var f2 := _far(d, BEARD_C2, BEARD_R2)
	var h0 := clampf(0.5 + 0.5 * (f1 - f2) / 0.03, 0.0, 1.0)
	var far := lerpf(f2, f1, h0) + 0.03 * h0 * (1.0 - h0)
	var thin := l + 0.004
	var h := clampf(0.5 + 0.5 * (far - thin) / 0.016, 0.0, 1.0)
	var full := lerpf(thin, far, h) + 0.016 * h * (1.0 - h)
	var th := (full - l) * smoothstep(0.0, 0.026, sd)
	th = maxf(th, 0.0035 * smoothstep(0.0, 0.004, sd))
	# the clumps: broad locks running down round it, deeper where it is full, waving a little
	var q := d * (l + th)
	var u := atan2(q.x, q.z - 0.02)
	var w := u + 0.06 * sin(q.y * 48.0 + 2.0 * sin(u * 3.0))
	var k := smoothstep(0.006, 0.03, th)
	var ridge := 0.5 + 0.5 * cos(w * 13.0 + 1.3 * sin(w * 5.0 + 1.0))
	th += k * 0.0062 * (pow(ridge, 0.7) - 0.6) * smoothstep(-0.25, -0.2, q.y)
	return d * (l + maxf(th, 0.0))


# The beard's lower end is carried half by his chest: it lies on it when he looks down.
static func _beard_rule(p: Vector3) -> Dictionary:
	var c := 0.55 * smoothstep(1.985, 1.86, p.y) * smoothstep(0.03, 0.09, p.z)
	return {"head": 1.0 - c, "chest": c} if c > 0.0 else {"head": 1.0}


# ---------------- the moustache ----------------
# One side's middle line [x, y, half its height, half its thickness], from HEAD_C: out from under the nose, down over the
# lip's corner, its end turned up a little.
const TACHE := [[-0.002, -0.0565, 0.0095, 0.009], [0.012, -0.0578, 0.0142, 0.0135], [0.027, -0.0655, 0.0172, 0.016],
		[0.043, -0.0775, 0.0165, 0.0155], [0.058, -0.088, 0.0135, 0.0125], [0.072, -0.0925, 0.009, 0.0085], [0.0845, -0.089, 0.003, 0.0035]]

static func _tache_mesh() -> ArrayMesh:
	if _cache.has("tache"):
		return _cache["tache"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_TACHE)
	var n := 17
	var sides := 12
	var pts := []
	var size := []
	for e: Array in TACHE:
		pts.append(Vector3(e[0], e[1], _face_z(maxf(float(e[0]), 0.0), float(e[1])) + 0.0025))
		size.append(Vector3(e[2], e[3], 0.0))
	# (the skin under it dips at the lips: the middle line runs smoothly over that)
	for _pass in 2:
		for i in range(1, pts.size() - 1):
			pts[i].z = lerpf(pts[i].z, maxf(pts[i].z, (pts[i - 1].z + pts[i + 1].z) * 0.5), 0.7)
	var path := K.spline(pts, n)
	var sz := K.spline(size, n)
	for s: float in [-1.0, 1.0]:
		var rings := []
		for i in n:
			var t := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
			var out := Vector3((path[i] as Vector3).x * 7.0, -0.12, 1.0)
			out = (out - t * out.dot(t)).normalized()
			var up := out.cross(t).normalized()
			if up.y < 0.0:
				up = -up
			var f := float(i) / (n - 1)
			var ring := []
			for j in sides:
				var a := TAU * j / sides       # (0 at its root, in the beard)
				var g := 1.0 + 0.055 * cos(a * 4.0 + 3.0 * f) * smoothstep(0.0, 0.2, f) * smoothstep(1.0, 0.7, f)
				var q: Vector3 = (path[i] as Vector3) + up * sin(a) * (sz[i] as Vector3).x * g - out * cos(a) * (sz[i] as Vector3).y * g
				ring.append(DC + Vector3(q.x * s, q.y, q.z))
			rings.append(ring)
		b.group()
		b.tube(rings, true, [], true)
	_cache["tache"] = b.commit()
	return _cache["tache"]


# The skin from MF's cached table (hair placement only).
static func _head_fast(d: Vector3) -> Vector3:
	return MF.surface_fast(d, FACE)


# His closed mouth on MF's face, as a push forward: lips (a man's, not full), the seam, the corners.
static func _mouth_z(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := 0.0
	var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.008, MOUTH_Y + 0.013, y)
	z += 0.0008 * exp(-pow((ax - 0.0042) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	var ml := mline(x)
	var yu := lip_top(x)
	var hu := maxf((yu - ml) * 0.5, 0.0006)
	z += 0.0022 * exp(-pow((y - ml - hu) / (hu + 0.0016), 2.0)) * exp(-pow(m / 1.02, 8.0))       # upper lip
	var yl := lip_bot(x)
	var hl := maxf((ml - yl) * 0.5, 0.0006)
	z += 0.0032 * exp(-pow((y - ml + hl) / (hl + 0.0018), 2.0)) * exp(-pow(m / 0.98, 8.0))       # lower lip
	z -= 0.0009 * exp(-pow((y - ml) / 0.0009, 2.0)) * exp(-pow(m / 1.05, 8.0))                     # the seam
	z -= 0.0012 * g2(ax - MOUTH_W - 0.0008, y - mline(MOUTH_W), 0.0042, 0.0042)                    # the corners
	return z


# ---------------- the hair over his head ----------------

# The comb: every hair lies in a plane through the line from COMB_F (inside his brow) to COMB_N (under the nape's edge), so
# all of them run from the hairline back over his head to the nape in one flow, with no seam and no star. x: which hair
# (0 the middle, + his left; the whole head of hair swept a little to one side), y: how far along (0 the front .. PI).
const COMB_F := Vector3(0.0, -0.02, 0.15)
const COMB_N := Vector3(0.0, -0.155, -0.085)
static func comb(q: Vector3) -> Vector2:
	var l := (COMB_N - COMB_F).normalized()
	var r := q - (COMB_F + COMB_N) * 0.5
	var w := r.y * -l.z + r.z * l.y
	var al := atan2(Vector2(q.x, w).length(), -r.dot(l))
	return Vector2(atan2(q.x, w) + 0.16 * sin(al), al)


# The shell over the scalp: under the skin below HAIRLINE, crossing it just under that line, then close over the skull:
# short at the sides, following the back of his head and thinning into the nape; its volume is the quiff, lifted off the
# forehead and swept back, in broad soft locks (comb()).
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_fast(d)
	var az := atan2(absf(p.x), p.z)
	var line := K.curve(HAIRLINE, az)
	var mm := smoothstep(line - 0.003, line + 0.0035, p.y)
	var topw := smoothstep(0.045, 0.135, p.y)
	var front := smoothstep(-0.07, 0.1, p.z)
	var back := smoothstep(-0.02, -0.13, p.z)
	var vol := lerpf(0.0058, 0.0125, topw) - 0.0035 * back
	var quiff := topw * smoothstep(0.1, 0.055, absf(p.x)) * front
	vol += 0.0225 * quiff
	vol -= 0.0125 * back * smoothstep(line + 0.03, line + 0.1, p.y)      # (the skull under it is not drawn there)
	var ramp := smoothstep(line - 0.002, line + 0.03, p.y)
	vol = lerpf(0.0014, vol, ramp)
	# the locks: rounded, with narrow valleys, each cresting at its own place along
	var c := comb(p)
	var lock := pow(absf(cos(c.x * 7.4 - 0.72)), 1.1)
	var amp := ramp * (0.0034 + 0.0125 * quiff + 0.0045 * topw)
	vol += amp * (lock - 0.62)
	vol += ramp * 0.006 * topw * (0.35 + 0.65 * front) * sin(c.y * 7.0 + 2.4 * sin(c.x * 2.6 + 0.6))
	var out := p + d * lerpf(-0.005, vol, mm)
	# (down the nape it runs smoothly from the skull onto his neck, thinning to its edge)
	if out.y < 0.0 and az > 1.75:
		var nzc := M.neck_zc(out.y + DC.y) - DC.z
		var hv := Vector2(out.x, (out.z - nzc) / 1.05)
		var r := lerpf(hv.length(), maxf(hv.length(), _loft(az, out.y) + 0.0045), mm * smoothstep(2.6, 2.1, az) * smoothstep(0.0, -0.02, out.y))
		var nr := K.curve(M.NECK, clampf(out.y + DC.y, 1.95, 2.04)) + 0.0024 + 0.004 * smoothstep(line, line + 0.05, out.y)
		var h := clampf(0.5 + 0.5 * (r - nr) / 0.022, 0.0, 1.0)
		var want := lerpf(nr, r, h) + 0.022 * h * (1.0 - h) * 0.6
		want = lerpf(minf(r, nr - 0.007), want, mm)
		want = lerpf(r, want, smoothstep(0.0, -0.035, out.y) * smoothstep(1.75, 2.0, az))
		hv *= want / maxf(hv.length(), 1e-5)
		out = Vector3(hv.x, out.y, nzc + hv.y * 1.05)
	return out


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HAIR)
	var pts := PackedVector3Array()
	var lat := 22
	var lon := 80
	var rows := []
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var az := minf(ph, TAU - ph)
		var dir := Vector3(sin(ph), 0, cos(ph))
		var e0 := _elev_at(dir, K.curve(HAIRLINE, az) - 0.008)
		for i in lat + 1:
			var v := float(i) / lat
			var e := lerpf(e0, PI * 0.5, pow(v, 1.3))
			var p: Vector3 = DC + _cap_r(dir * cos(e) + Vector3.UP * sin(e))
			rows[i].append(p)
			pts.append(p)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# The elevation (from DC) at which the skin reaches height y (design) going up the way `dir` (level) points.
static func _elev_at(dir: Vector3, y: float) -> float:
	var lo := -PI * 0.5 + 0.05
	var hi := PI * 0.5
	for k in 26:
		var mid := (lo + hi) * 0.5
		if _head_fast(dir * cos(mid) + Vector3.UP * sin(mid)).y < y:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# The front of his face (skin and beard) at (x, y) from DC: z from DC.
static func _face_z(x: float, y: float) -> float:
	var d := Vector3(x / DR.x, y / (DR.y * 0.9), 0.8)
	d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
	d = d.normalized()
	var p := _head_r(d)
	for k in 16:
		d += Vector3((x - p.x) / DR.x, (y - p.y) / (DR.y * 0.9), 0.0) * 0.8
		d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
		d = d.normalized()
		p = _head_r(d)
	return p.z


# ---------------- the shades (built as the Saucier's glasses, brimstone_head.gd: placed against the actual skin) ----------------

const GL_C := Vector2(0.0462, 0.0022)    # a lens's middle (from DC; x his left)
const GL_A := 0.0302                     # its half width
const GL_B := 0.0232                     # its half height
const GL_K := 3.1                        # the frames' curve back toward the temples
const GL_W := 0.0040                     # the rim's half width in the face plane (more along the top)
const GL_D := 0.0034                     # its half depth


# A lens's rim, t 0..1 round it from its outer side, up over the top: a soft trapezoid, wider and squarer along the top,
# the outer lower corner drawn down, the inner lower one cut back off his nose.
static func _gl_rim(s: float, t: float, k := 1.0) -> Vector2:
	var th := TAU * t
	var c := cos(th)
	var sn := sin(th)
	var e := 1.0 / pow(pow(absf(c) / GL_A, 3.4) + pow(absf(sn) / GL_B, 3.4), 1.0 / 3.4)
	e *= 1.0 - 0.17 * exp(-pow((th - 3.95) / 0.5, 2.0)) - 0.05 * exp(-pow((th - 5.5) / 0.5, 2.0)) + 0.05 * exp(-pow((th - 0.62) / 0.4, 2.0))
	return Vector2((GL_C.x + c * e * k) * s, GL_C.y + sn * e * k + 0.0016 * c)


static func _gl_z(x: float) -> float:
	if not _cache.has("gl_z0"):
		var z0 := -INF
		for i in 48:
			var p := _gl_rim(1.0, float(i) / 48.0)
			for kk: float in [0.0, 0.4, 0.75, 1.0, 1.2]:
				var q := Vector2(GL_C.x, GL_C.y).lerp(p, kk)
				z0 = maxf(z0, _face_z(q.x, q.y) + (GL_D + 0.0012 if kk > 0.9 else 0.0035) + GL_K * q.x * q.x)
		_cache["gl_z0"] = z0
	return float(_cache["gl_z0"]) - GL_K * x * x


static func _gl3(s: float, t: float, k := 1.0, dz := 0.0) -> Vector3:
	var p := _gl_rim(s, t, k)
	return DC + Vector3(p.x, p.y, _gl_z(p.x) + dz)


static func _gl_n(p: Vector3) -> Vector3:
	return Vector3(2.0 * GL_K * (p.x - DC.x), 0.0, 1.0).normalized()


# The outermost of skin (with the beard) and the hair shell the way q points (from DC), lifted `lift` off it: model space.
static func _outer(q: Vector3, lift: float) -> Vector3:
	var d := q.normalized()
	var a := _head_r(d)
	var c := _cap_r(d)
	return DC + (a if a.length() > c.length() else c) + d * lift


# The arm's path from the hinge back (his left; mirrored): [a point from DC (its direction counts), how far off the
# head it stands]: over the temple, just over the top of the ear, hooked down behind it, where it ends.
const TEMPLE := [
	[Vector3(0.092, 0.0165, 0.05), 0.0036], [Vector3(0.104, 0.0195, 0.01), 0.0034], [Vector3(0.108, 0.0225, -0.012), 0.003],
	[Vector3(0.108, 0.0225, -0.025), 0.003], [Vector3(0.106, 0.0135, -0.0365), 0.0022], [Vector3(0.102, -0.001, -0.0405), 0.002],
	[Vector3(0.098, -0.0145, -0.039), 0.0018],
]


static func _sq(v: float, e: float) -> float:
	return signf(v) * pow(absf(v), e)


static func _shades_mesh() -> ArrayMesh:
	if _cache.has("shades"):
		return _cache["shades"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var nseg := 26
	for s: float in [-1.0, 1.0]:
		var cen := DC + Vector3(GL_C.x * s, GL_C.y, _gl_z(GL_C.x))
		# the rim: a flattened rounded box round the lens, deeper along the top
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FRAME)
		var rings := []
		for i in nseg:
			var t := float(i) / nseg
			var p := _gl3(s, t)
			var tg := (_gl3(s, t + 0.004) - _gl3(s, t - 0.004)).normalized()
			var nz := _gl_n(p)
			var nr := tg.cross(nz).normalized()
			if nr.dot(p - cen) < 0.0:
				nr = -nr
			var top := smoothstep(-0.1, 0.8, sin(TAU * t))
			var wr := GL_W * (0.8 + 0.55 * top + 0.35 * exp(-pow((TAU * t - 0.55) / 0.4, 2.0)))
			var ring := []
			for j in 8:
				var an := TAU * (j + 0.5) / 8.0
				ring.append(p + nr * (_sq(cos(an), 0.55) * wr + wr * 0.5) + nz * _sq(sin(an), 0.55) * GL_D)
			rings.append(ring)
		rings.append(rings[0])
		b.tube(rings, false)
		# the lens: a gently domed dark glass set in the rim
		b.group()
		b.paint(Color(1, 1, 1, 1), P_LENS)
		var rows := []
		var uvs := []
		for kk: float in [0.0005, 0.35, 0.7, 1.0]:
			var row := []
			var ur := []
			for i in nseg:
				var q := _gl3(s, float(i) / nseg, kk, 0.0002 + 0.0022 * (1.0 - kk * kk))
				row.append(q)
				ur.append(Vector2((q.x - cen.x) / GL_A, (q.y - cen.y) / GL_B))
			rows.append(row)
			uvs.append(ur)
		b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), true, uvs)
		# the pad moulded into the rim's inner lower corner, resting on the side of his nose
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_FRAME)
		var r0 := _gl3(s, 0.575)
		var px := (r0.x - DC.x) * 0.8
		var py := r0.y - DC.y
		var pad := DC + Vector3(px, py, _face_z(px, py) + 0.0012)
		b.round_tube(K.spline([r0 + Vector3(0, 0.004, 0), r0.lerp(pad, 0.55), pad, pad + Vector3(0.001 * s, -0.004, -0.0015)], 7),
				Vector3.FORWARD, 7, func(t: float) -> float: return 0.0034 * (1.0 - 0.45 * absf(t * 2.0 - 1.0)), true)
		# the arm: a broad one, from the rim's outer upper corner back over the temple and down behind the ear
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FRAME)
		var h0 := _gl3(s, 0.075, 1.06)
		var temple := [h0 + Vector3(-0.001 * s, 0.0, 0.0005), h0 + Vector3(0.0032 * s, 0.0, -0.0065)]
		for k in TEMPLE.size():
			var tq: Vector3 = TEMPLE[k][0]
			temple.append(_outer(Vector3(tq.x * s, tq.y, tq.z), float(TEMPLE[k][1])))
		var path := K.spline(temple, 17)
		var pc := path.size()
		for i in range(2, pc):
			var rel: Vector3 = (path[i] as Vector3) - DC
			var o := _outer(rel, lerpf(0.0036, 0.0018, float(i) / (pc - 1))) - DC
			if o.length() > rel.length():
				path[i] = DC + o
		_smooth_path(path, 2)
		b.sweep(path, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / (pc - 1)
			var an := TAU * j / 8.0
			return Vector2(_sq(cos(an), 0.6) * lerpf(0.0030, 0.0020, smoothstep(0.0, 0.5, t)),
					_sq(sin(an), 0.6) * lerpf(0.0090, 0.0036, smoothstep(0.0, 0.6, t))), true)
		# two steel pins at the hinge
		b.group()
		b.paint(Color(1, 1, 1, 1), P_STEEL)
		for dy: float in [0.0022, -0.0022]:
			var hp := _gl3(s, 0.085, 1.09) + Vector3(0, dy - 0.001, 0)
			b.blob(hp + _gl_n(hp) * (GL_D + 0.0001), 4, 7, func(dd: Vector3) -> Vector3: return dd * 0.0011)
	# the bridge: one thick piece over his nose from rim to rim
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FRAME)
	var bl := _gl3(-1.0, 0.405)
	var br := _gl3(1.0, 0.405)
	var mid := DC + Vector3(0.0, bl.y - DC.y + 0.0016, _gl_z(0.0))
	var bpath := K.spline([bl, (bl + mid) * 0.5 + Vector3(0, 0.0012, 0.0), mid, (br + mid) * 0.5 + Vector3(0, 0.0012, 0.0), br], 12)
	for i in bpath.size():
		var bp: Vector3 = bpath[i]
		bp.z = maxf(bp.z, DC.z + _face_z(bp.x, bp.y - DC.y) + 0.0042)
		bpath[i] = bp
	b.sweep(bpath, Vector3.UP, 8, func(_i: int, j: int) -> Vector2:
		var an := TAU * j / 8.0
		return Vector2(_sq(cos(an), 0.6) * 0.0032, _sq(sin(an), 0.6) * 0.0052), true)
	_cache["shades"] = b.commit()
	return _cache["shades"]


# ---------------- the head: skin, ears, neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	# rows closest through the face (and closer still at the mouth and the eyes), columns closest at the front
	var ths := _spread(62, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.2 * smoothstep(0.1, 0.25, th) * smoothstep(1.1, 0.8, th) + 2.4 * smoothstep(0.35, 0.6, th) * smoothstep(2.2, 1.9, th) + 1.2 * exp(-pow((th - 1.1) / 0.12, 2.0)) \
				+ 1.4 * exp(-pow((th - 1.62) / 0.12, 2.0)))
	var phs := _spread(70, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var uvs := []
	var uv2s := []
	var gain := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		var ur := []
		var u2 := []
		var gr := []
		for j in 70:
			var ph: float = phs[j]
			var q := _bare(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(q)
			ur.append(Vector2(q.x, q.y))      # (the bare face's point: SHADER's beard and moustache are drawn by it)
			u2.append(Vector2(q.z, 0.0))
			gr.append(_beard_out(q).length() - q.length())
		rows.append(row)
		uvs.append(ur)
		uv2s.append(u2)
		gain.append(gr)
	# (under the jaw the beard's push is eased between neighbours: no lone point sticks out)
	for _pass in 2:
		var src := gain.duplicate(true)
		for i in range(1, ths.size() - 1):
			if float(ths[i]) > 0.8:
				break
			for j in 70:
				gain[i][j] = 0.4 * float(src[i][j]) + 0.15 * (float(src[i - 1][j]) + float(src[i + 1][j]) + float(src[i][(j + 1) % 70]) + float(src[i][(j + 69) % 70]))
	for i in rows.size():
		for j in 70:
			var q: Vector3 = rows[i][j]
			rows[i][j] = DC + q + q.normalized() * float(gain[i][j])
			pts.append(rows[i][j])
	b.use(_beard_rule)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true, uvs, uv2s)
	b.use(K.HEAD)
	var skin_n: int = b.v.size()
	# (the skull well under the hair, and what is down inside the neck, are never seen: not drawn)
	var keep := PackedInt32Array()
	for t in range(0, b.idx.size(), 3):
		var lo := INF
		for k in 3:
			var q: Vector3 = (b.v[b.idx[t + k]] as Vector3) - DC
			lo = minf(lo, q.y - K.curve(HAIRLINE, atan2(absf(q.x), q.z)))
		var deep := true
		for k in 3:
			var q: Vector3 = b.v[b.idx[t + k]]
			deep = deep and q.y < 1.99 and Vector2(q.x, (q.z - M.neck_zc(q.y)) / 1.05).length() < K.curve(M.NECK, q.y) - 0.0012
		if lo < 0.022 and not deep:
			keep.append_array([b.idx[t], b.idx[t + 1], b.idx[t + 2]])
	b.idx = keep
	_cache["skin_pts"] = pts
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	# the neck, down into the torso's sheath (M.NECK), skinned chest-to-head as the figure's neck is (COLOR.a 0.5: plain
	# skin in SHADER)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	M.neck(b, 2.04, 13, 36)
	_cache["skin"] = _blend_neck(M.true_normals(b, b.commit()), skin_n)
	return _cache["skin"]


# Where the head's skin runs down into the neck it takes the neck's own normals, so the two shade as one.
static func _blend_neck(m: ArrayMesh, n: int) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in n:
		var p := v[i]
		var hv := Vector2(p.x, (p.z - M.neck_zc(p.y)) / 1.05)
		var w := smoothstep(LOFT_BOT + 0.05, LOFT_BOT + 0.015, p.y - DC.y) * smoothstep(0.012, 0.004, hv.length() - K.curve(M.NECK, p.y))
		if w > 0.0:
			nrm[i] = nrm[i].lerp(M._neck_normal(p.y, atan2(hv.y, hv.x)), w).normalized()
	arr[Mesh.ARRAY_NORMAL] = nrm
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# An ear, standing out toward the back: round its own middle, a rolled rim, the fold inside it, the bowl, the little flap in
# front, a soft rounded lobe; then round its back into his head. COLOR.r: how much light gets in there.
static func _ear(b, s: float) -> void:
	var c := DC + Vector3(0.1085 * s, -0.0125, -0.0215)
	var out := Vector3(0.88 * s, 0.0, 0.47).normalized()
	var up := Vector3(0.0, 1.0, -0.2).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	if fwd.z < 0.0:
		fwd = -fwd
	var sides := 20
	var rows := []
	var cols := []
	for e: Array in [[0.03, 0], [0.26, 0], [0.42, 0], [0.55, 0], [0.68, 0], [0.8, 0], [0.92, 0], [1.0, 0], [1.0, -0.0035], [0.86, -0.0065], [0.62, -0.014], [0.55, -0.024]]:
		var k: float = e[0]
		var row := []
		var cr := []
		for j in sides:
			var th := TAU * j / sides          # (0 forward, PI / 2 up)
			var cw := cos(th)
			var sv := sin(th)
			var low := smoothstep(-0.35, -0.95, sv)
			var rw := 0.0178 * (1.0 - 0.3 * low) * (1.0 - 0.16 * smoothstep(0.2, 1.0, cw))
			var h := 0.0
			var lit := 1.0
			if float(e[1]) == 0.0:
				var open := 1.0 - smoothstep(0.35, 0.95, cw) * smoothstep(0.75, 0.1, sv)      # (no rim in front of the bowl)
				open *= 1.0 - 0.85 * low
				h += 0.0036 * g2(k - 0.94, 0.0, 0.1, 1.0) * open
				var fold := smoothstep(0.35, -0.3, cw) * (1.0 - low)
				h += 0.0034 * g2(k - 0.55, 0.0, 0.1, 1.0) * fold
				h -= 0.0024 * g2(k - 0.76, 0.0, 0.08, 1.0) * open
				h -= 0.0078 * smoothstep(0.52, 0.2, k) * (1.0 - 0.0 * low)
				h += 0.0034 * g2(k - 0.6, th if th < PI else th - TAU, 0.16, 0.42)            # (the flap)
				lit = 1.0 - 0.5 * smoothstep(0.5, 0.15, k) - 0.22 * g2(k - 0.76, 0.0, 0.09, 1.0) * open
			else:
				h = e[1]
			row.append(c + fwd * (cw * rw * k + 0.001) + up * (sv * 0.0312 * k - 0.0006) + out * (h + 0.0015))
			cr.append(Color(lit, 1, 1, 1))
		rows.append(row)
		cols.append(cr)
	var base: int = b.v.size()
	for i in rows.size():
		for j in sides:
			b.paint(cols[i][j], P_SKIN)
			b.add(rows[i][j])
	# (wound by its middle, which faces out)
	var q0: Vector3 = rows[1][0]
	var flip: bool = ((rows[1][1] as Vector3) - q0).cross((rows[2][1] as Vector3) - q0).dot(out) > 0.0
	for i in rows.size() - 1:
		for j in sides:
			var j2 := (j + 1) % sides
			var q := [base + i * sides + j, base + i * sides + j2, base + (i + 1) * sides + j2, base + (i + 1) * sides + j]
			b.idx.append_array([q[0], q[2], q[1], q[0], q[3], q[2]] if flip else [q[0], q[1], q[2], q[0], q[2], q[3]])
	b.paint(Color(1, 1, 1), P_SKIN)


# ---------------- the material ----------------

static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]) if k == "skin" else Color(PALETTE[k]).linear_to_srgb()   # (skin as every skin sends it, so mixed pieces match)
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k]) if k == "skin" else Color(palette[k]).linear_to_srgb()
	return K.material("road_captain_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
	consts += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float CHIN_Y = %.5f;\nconst float GRIN = %.5f;\n" \
			% [NOSE_Y, MOUTH_Y, MOUTH_W, CHIN_Y, GRIN]
	consts += "const vec3 COMB_F = %s;\nconst vec3 COMB_N = %s;\n" % [_v3(COMB_F), _v3(COMB_N)]
	consts += _table("HL", HAIRLINE)
	consts += HL_GLSL.replace("$HL_N", str(HAIRLINE.size()))
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


# The hairline's height at the angle az round the head: K.curve over HAIRLINE (cubic Hermite, each row's slope from its
# neighbours), the same smooth curve the hair shell's edge is built on.
const HL_GLSL := """
float hl_tab(float az) {
	if (az <= HL_A[0]) { return HL_Y[0]; }
	if (az >= HL_A[$HL_N - 1]) { return HL_Y[$HL_N - 1]; }
	int i = 0;
	for (int k = 0; k < $HL_N - 2; k++) {
		if (az > HL_A[k + 1]) { i = k + 1; }
	}
	float x0 = HL_A[i];
	float x1 = HL_A[i + 1];
	float v0 = HL_Y[i];
	float v1 = HL_Y[i + 1];
	float h = x1 - x0;
	float m0 = i == 0 ? (v1 - v0) / h : (v1 - HL_Y[max(i - 1, 0)]) / (x1 - HL_A[max(i - 1, 0)]);
	float m1 = i + 2 >= $HL_N ? (v1 - v0) / h : (HL_Y[min(i + 2, $HL_N - 1)] - v0) / (HL_A[min(i + 2, $HL_N - 1)] - x0);
	float t = clamp((az - x0) / h, 0.0, 1.0);
	float t2 = t * t;
	float t3 = t2 * t;
	return (2.0 * t3 - 3.0 * t2 + 1.0) * v0 + (t3 - 2.0 * t2 + t) * h * m0 + (-2.0 * t3 + 3.0 * t2) * v1 + (t3 - t2) * h * m1;
}
"""

const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 eyes_light_col; uniform vec3 eye_glow_col;
uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 mouth_col;
uniform vec3 beard_col; uniform vec3 beard_dark_col;
uniform vec3 frame_col; uniform vec3 lens_col; uniform vec3 lens_sky_col; uniform vec3 steel_col;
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

vec3 strand_dir(vec3 pos, vec3 n, float v) {
	vec3 dp1 = dFdx(pos);
	vec3 dp2 = dFdy(pos);
	vec3 t = cross(dp2, n) * dFdx(v) + cross(n, dp1) * dFdy(v);
	float l = length(t);
	return l > 1e-14 ? t / l : unit(cross(n, vec3(1.0, 0.0, 0.0)), vec3(0.0, 1.0, 0.0));
}

// The way the comb runs at q, in view space: worked out in the rest pose and turned with his head (the turn read from the two
// positions' derivatives: the same over the whole head, so no facet shows in the sheen).
vec3 comb_dir(vec3 q, vec3 rest, vec3 pos, vec3 n) {
	vec3 a1 = unit(dFdx(pos), vec3(1.0, 0.0, 0.0));
	vec3 a2 = dFdy(pos);
	a2 = unit(a2 - a1 * dot(a1, a2), vec3(0.0, 1.0, 0.0));
	vec3 b1 = unit(dFdx(rest), vec3(1.0, 0.0, 0.0));
	vec3 b2 = dFdy(rest);
	b2 = unit(b2 - b1 * dot(b1, b2), vec3(0.0, 1.0, 0.0));
	vec3 a3 = cross(a1, a2);
	vec3 b3 = cross(b1, b2);
	vec3 nr = b1 * dot(a1, n) + b2 * dot(a2, n) + b3 * dot(a3, n);
	vec3 l = normalize(COMB_N - COMB_F);
	vec3 t = unit(cross(cross(l, q - (COMB_F + COMB_N) * 0.5), nr), l);
	t *= dot(t, l) < 0.0 ? -1.0 : 1.0;
	return a1 * dot(b1, t) + a2 * dot(b2, t) + a3 * dot(b3, t);
}

// Kajiya-Kay along the strands: a soft band of sheen across them
float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

// ---- the mouth (season_winter_head.gd's curves)
float mm(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float mline(float x) { float m = mm(x); return MOUTH_Y + 0.0009 * m * m + GRIN * pw(smoothstep(0.15, 1.0, abs(m)), 1.6) - 0.0004 * exp(-pw(x / 0.006, 2.0)); }
float lip_top(float x) {
	float m = mm(x);
	float bow = 0.0052 + 0.0008 * exp(-pw((abs(x) - 0.0056) / 0.0032, 2.0)) - 0.0007 * exp(-pw(x / 0.0022, 2.0));
	return mline(x) + bow * pw(max(1.0 - m * m, 0.0), 0.55);
}
float lip_bot(float x) { float m = mm(x); return mline(x) - 0.0072 * pw(max(1.0 - m * m, 0.0), 0.62); }

// a height h (metres) pressed into the normal
vec3 bump(vec3 n, vec3 pos, float h) {
	vec3 dx = dFdx(pos);
	vec3 dy = dFdy(pos);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return unit(abs(det) * n - g, n);
}

// ---- the beard: its mask (beard_sd in the script) and its hair
float strap_top(float az) {
	return -0.064 + 0.014 * smoothstep(0.35, 0.8, az) + 0.022 * smoothstep(0.8, 1.12, az) + 0.045 * smoothstep(1.12, 1.35, az);
}
float beard_sd(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	float sd = strap_top(az) - y;
	float mtop = min(NOSE_Y - 0.0115, lip_top(q.x) + 0.0125);
	float ex = ax / (MOUTH_W + 0.024);
	float ey = (y - MOUTH_Y + 0.006) / 0.052;
	sd = max(sd, min(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035));
	float dy = max(y - lip_top(q.x), lip_bot(q.x) - y);
	float dl = max(dy, ax - MOUTH_W);
	sd = min(sd, dl - 0.0012);
	sd = min(sd, (1.44 + 0.08 * smoothstep(-0.03, -0.09, y) - az) * 0.055);
	return sd;
}
// strands: x across them (radians-ish), al along them; h their height for bump()
vec3 grey_strands(float x, float al, float dens, vec3 dark, vec3 light, out float fine) {
	float lockn = n3(vec3(x * dens * 0.11, al * 0.35, 1.0));
	float st = n3(vec3(x * dens, al, 4.0));
	float fi = n3(vec3(x * dens * 2.6, al * 1.7, 7.0));
	float fw = fwidth(x * dens);
	st = mix(st, 0.5, smoothstep(0.35, 1.1, fw));
	fi = mix(fi, 0.5, smoothstep(0.14, 0.5, fw));
	fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
	return mix(dark, light, 0.3 + 0.7 * smoothstep(0.12, 0.8, 0.5 * st + 0.28 * fi + 0.22 * lockn));
}
// the full beard: long strands down round it from the cheeks, silver on its front, greyer at the sides and deep in the
// clumps; short and thin along its upper edge
vec4 beard(vec3 p, vec3 q0, vec3 q, out float fine) {
	fine = 0.5;
	float bsd = beard_sd(q0);
	float az = at2(abs(q.x), q.z);
	float rag = 0.006 * (n3(vec3(az * 44.0, q.y * 90.0, 3.0)) - 0.5) + 0.003 * (n3(p * 1100.0) - 0.5);
	float cov = smoothstep(-0.0012, 0.0016, bsd + rag * 0.6);
	if (cov <= 0.0) { return vec4(0.0); }
	float u = at2(q.x, q.z - 0.02);
	float x = u + 0.06 * sin(q.y * 48.0 + 2.0 * sin(u * 3.0)) + 0.05 * (n3(vec3(u * 7.0, q.y * 24.0, 2.0)) - 0.5);
	vec3 col = grey_strands(x, q.y * 42.0, 64.0, beard_dark_col, beard_col, fine);
	// the clumps' valleys (the script's ridge), the sides and the underside greyer
	float w = u + 0.06 * sin(q.y * 48.0 + 2.0 * sin(u * 3.0));
	float ridge = 0.5 + 0.5 * cos(w * 13.0 + 1.3 * sin(w * 5.0 + 1.0));
	col *= 0.8 + 0.2 * smoothstep(0.0, 0.55, ridge);
	col = mix(col, col * vec3(0.72, 0.73, 0.76), 0.55 * smoothstep(0.75, 1.25, az));
	col *= 1.0 - 0.28 * smoothstep(-0.2, -0.25, q.y);
	// just under the lip, and beside it: darker, deeper
	col *= 1.0 - 0.3 * exp(-pw(max(bsd, 0.0) / 0.006, 2.0)) * smoothstep(0.05, 0.03, abs(q.x)) * step(q.y, MOUTH_Y + 0.02);
	return vec4(col, cov * (0.7 + 0.3 * smoothstep(0.0, 0.006, bsd)));
}

// the moustache's own strands, along it (UV.x round it from its root, UV.y along)
vec3 tache(vec2 uv, float side, out float fine) {
	float x = uv.x * 0.75 + 0.05 * sin(uv.y * 9.0 + uv.x * 12.0);
	vec3 c = grey_strands(x + side * 3.0, uv.y * 7.0, 64.0, beard_dark_col, beard_col * 1.06, fine);
	float lock = 0.5 + 0.5 * cos(uv.x * 25.13 + 3.0 * uv.y);
	c *= 0.82 + 0.18 * smoothstep(0.0, 0.6, lock);
	// its underside, and the parting under his nose, in shade
	c *= 1.0 - 0.35 * smoothstep(0.62, 0.86, uv.x);
	return c * (1.0 - 0.4 * smoothstep(0.1, 0.0, uv.y));
}

vec3 skin_base(vec3 p) { return skin_col * (0.975 + 0.04 * n3(p * 140.0)); }

// ---- white-silver hair over his head: swept back, strands running front to back. Soft streaks of smooth noise stretched
// along the strands (never hashed bands: those read as wood grain), faded to their average where they would shimmer.
vec3 silver(vec3 q, out float al, out float fine) {
	// (comb() in the script)
	vec3 l = normalize(COMB_N - COMB_F);
	vec3 r = q - (COMB_F + COMB_N) * 0.5;
	float cw = r.y * -l.z + r.z * l.y;
	al = at2(length(vec2(q.x, cw)), -dot(r, l));
	float sa = at2(q.x, cw) + 0.16 * sin(al);
	// (the sideburns turn down into the beard)
	sa = mix(sa, 1.08 - q.z * 5.0, smoothstep(0.062, -0.012, q.y) * smoothstep(-0.034, 0.0, q.z) * smoothstep(0.09, 0.05, q.z));
	float x = sa + 0.03 * (n3(vec3(al * 2.0, sa * 2.0, 2.0)) - 0.5);
	float lockn = n3(vec3(x * 21.0, al * 1.1, 1.0));
	float st = n3(vec3(x * 88.0, al * 1.7, 4.0));
	float fi = n3(vec3(x * 210.0, al * 2.6, 7.0));
	float fw = length(vec2(dFdx(x), dFdy(x)));
	st = mix(st, 0.5, smoothstep(0.35, 0.9, fw * 88.0));
	fi = mix(fi, 0.5, smoothstep(0.35, 0.9, fw * 210.0));
	fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
	// steel grey over the top, silver at the temples and the sides, a few white streaks swept back
	vec3 hc = mix(hair_dark_col, hair_col, 0.22 + 0.78 * smoothstep(0.15, 0.8, 0.45 * st + 0.3 * fi + 0.25 * lockn));
	float side_w = smoothstep(0.75, 1.35, abs(sa));
	hc = mix(hc, mix(hair_col, hair_light_col, 0.35) * (0.72 + 0.36 * st), 0.5 * side_w);
	hc = mix(hc, hair_light_col * (0.7 + 0.3 * st), 0.3 * smoothstep(0.5, 0.85, n3(vec3(x * 26.0, al * 1.1, 12.0))));
	// (the script's locks: their valleys darker)
	float lock = pw(cos(sa * 7.4 - 0.72), 1.1);
	hc *= 0.7 + 0.3 * smoothstep(0.0, 0.6, lock);
	return hc;
}

// ---- the eyes: level, a little stern; the Storm Seraph's glowing iris. t -1 at the inner corner .. 1 the outer
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0082 * pw(k, 0.62) + 0.0004 * t - 0.0008; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0042 * pw(k, 0.9) + 0.0012 * t + 0.0006; }

vec4 eye(vec2 q, float side, out float wet, inout vec3 emit) {
	wet = 0.0;
	float W = EYE_W;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		vec3 white = vec3(0.935, 0.950, 0.940) * (1.0 - 0.18 * smoothstep(0.4, 1.0, abs(t)));
		white = mix(white, white * vec3(0.7, 0.68, 0.7), smoothstep(-0.0065, 0.0, q.y - up));
		vec2 ic = vec2(0.0004 * side, 0.0004);
		vec2 iq = (q - ic) / vec2(0.0112, 0.0114);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// storm-ice blue: a bright ring round the pupil fading out through fine streaks to a dark limbal ring; it glows
		// from within, brightest round the pupil
		vec3 iris = mix(eyes_col * 1.05, eyes_ring_col * 1.6, smoothstep(-0.2, 1.0, iq.y) * 0.45);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		float streak2 = n3(vec3(ang * 9.0, r * 6.0, 2.0));
		iris *= 0.8 + 0.26 * streak * smoothstep(0.32, 0.8, r) + 0.12 * streak2;
		float ring = (1.0 - smoothstep(0.34, 0.66, r)) * smoothstep(0.25, 0.35, r);
		iris = mix(iris, eyes_light_col, ring * 0.75);
		iris = mix(iris, eyes_ring_col * 0.6, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.015, 0.01, 0.012), 1.0 - smoothstep(0.26, 0.31, r));
		float in_iris = inside(r - 1.0);
		float lidded = 1.0 - 0.7 * smoothstep(-0.0042, 0.0, q.y - up);
		emit += eye_glow_col * in_iris * lidded * (0.2 + 0.42 * ring) * smoothstep(0.27, 0.34, r) * (1.0 - smoothstep(0.85, 1.0, r));
		col = mix(white, iris, in_iris);
		col *= mix(vec3(1.0), vec3(0.74, 0.66, 0.66), smoothstep(-0.0038, 0.0, q.y - up));
		vec2 g1 = ic + vec2(-0.0032 * side, 0.0035);
		vec2 g2 = ic + vec2(0.0029 * side, -0.003);
		float glint = inside(length(q - g1) - 0.0019);
		glint = max(glint, inside(length(q - g2) - 0.0008) * 0.6);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// a natural lash line (no liner): a soft dark upper line, a faint lower one
	float lw = mix(0.0012, 0.0019, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.05, abs(q.x)));
	float low_line = band(q.y - lo + 0.0003, 0.0004) * smoothstep(-0.6, 0.3, t) * (1.0 - smoothstep(W * 0.9, W, abs(q.x))) * 0.35;
	float crease = band(q.y - up - 0.0036 + 0.0012 * t * t, 0.0005) * (1.0 - smoothstep(0.5, 0.95, abs(t + 0.05))) * 0.4;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.5 + 0.05, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.7, 0.62, 0.62), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec, inout vec3 emit) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// gentle contour: the sides of the face and the temples turn a little away (the shape does most of it)
	c *= 1.0 - 0.025 * smoothstep(0.08, 0.115, ax) * smoothstep(0.02, -0.08, f.y);
	c *= 1.0 - 0.035 * smoothstep(0.078, 0.104, ax) * smoothstep(0.02, 0.06, f.y);
	vec3 glow = c * vec3(1.05, 1.05, 1.05);
	c = mix(c, glow, exp(-pw(f.x / 0.034, 2.0) - pw((f.y - 0.058) / 0.022, 2.0)) * 0.35);
	c = mix(c, glow, exp(-pw(f.x / 0.005, 2.0) - pw((f.y + 0.008) / 0.026, 2.0)) * 0.4);
	// weathered: ruddy across the cheeks and the nose
	c = mix(c, c * vec3(1.03, 0.78, 0.7), 0.42 * exp(-pw((ax - 0.056) / 0.026, 2.0) - pw((f.y + 0.036) / 0.019, 2.0)));
	c = mix(c, c * vec3(1.03, 0.77, 0.69), 0.4 * exp(-pw(f.x / 0.016, 2.0) - pw((f.y - NOSE_Y) / 0.013, 2.0)));
	// the nose: a shade under its tip, the nostrils, the soft creases round its wings
	c *= 1.0 - 0.06 * exp(-pw(f.x / 0.0105, 2.0) - pw((f.y - NOSE_Y + 0.0104) / 0.0026, 2.0));
	vec2 nq = vec2(ax, f.y) - vec2(0.0095, NOSE_Y - 0.0074);
	nq = vec2(nq.x * 0.94 + nq.y * 0.34, -nq.x * 0.34 + nq.y * 0.94);
	float nd = length(nq / vec2(0.0038, 0.0016)) - 1.0;
	c = mix(c, c * vec3(0.56, 0.46, 0.46), inside(nd) * 0.5);
	c *= 1.0 - 0.12 * exp(-pw(max(nd, 0.0) / 0.5, 2.0)) * (1.0 - inside(nd));
	float wing = length((vec2(ax, f.y) - vec2(0.015, NOSE_Y - 0.003)) / vec2(0.007, 0.006));
	c *= 1.0 - 0.1 * exp(-pw((wing - 1.05) / 0.16, 2.0)) * smoothstep(0.016, 0.02, ax) * smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.004, f.y);
	// his years (v0.15: a distinguished man in his sixties): three fine lines across the forehead (wavering), a crease
	// between the brows, a soft fold from beside each nostril down toward the mouth's corner
	for (int k = 0; k < 3; k++) {
		float yk = 0.043 + 0.0105 * float(k) + 0.003 * pw(f.x / 0.04, 2.0) + 0.0009 * sin(f.x * 80.0 + float(k) * 2.1);
		float wk = (1.0 - smoothstep(0.026, 0.056 - 0.006 * float(k), ax)) * (0.5 + 0.5 * n3(vec3(f.x * 110.0, float(k), 2.0)));
		c *= 1.0 - 0.14 * exp(-pw((f.y - yk) / 0.0012, 2.0)) * wk;
		c = mix(c, c * 1.03, exp(-pw((f.y - yk - 0.0022) / 0.0015, 2.0)) * wk);
	}
	c *= 1.0 - 0.1 * exp(-pw((ax - 0.0045) / 0.0013, 2.0) - pw((f.y - 0.028) / 0.007, 2.0));
	vec2 na = vec2(0.019, NOSE_Y - 0.002);
	vec2 nb = vec2(MOUTH_W + 0.009, MOUTH_Y - 0.008) - na;
	vec2 np = vec2(ax, f.y) - na;
	float nh = clamp(dot(np, nb) / dot(nb, nb), 0.0, 1.0);
	c *= 1.0 - 0.17 * exp(-pw(length(np - nb * nh) / 0.0019, 2.0)) * smoothstep(0.0, 0.15, nh) * (1.0 - 0.5 * nh);
	// the lids
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.008, 0.0, ly) * step(0.0, ly) * smoothstep(1.25, 0.6, abs(q.x / EYE_W - 0.1));
	c = mix(c, lids_col, shadow * 0.35);
	c *= 1.0 - 0.08 * exp(-pw((ax - EYE.x + 0.017) / 0.007, 2.0) - pw((f.y - EYE.y - 0.004) / 0.007, 2.0));
	// (his years) three fine lines fanning from each eye's outer corner, a soft fold under each eye
	vec2 ko = vec2(EYE_W + 0.0028, 0.0012);
	for (int k = 0; k < 3; k++) {
		float ka = -0.45 + 0.45 * float(k);
		vec2 kd = vec2(cos(ka), sin(ka));
		vec2 kr = q - ko;
		float kt = dot(kr, kd);
		float kw = abs(dot(kr, vec2(-kd.y, kd.x)));
		c *= 1.0 - 0.16 * exp(-pw(kw / 0.0006, 2.0)) * smoothstep(-0.0005, 0.001, kt) * (1.0 - smoothstep(0.005, 0.011, kt));
	}
	float fold = band(q.y - (lid_lo(lt) - 0.0052 + 0.0018 * lt * lt), 0.0005) * smoothstep(-0.7, -0.2, lt) * (1.0 - smoothstep(0.75, 1.05, lt));
	c = mix(c, c * vec3(0.8, 0.74, 0.74), fold * 0.6);
	// brows: straight and silver, low and level over the eye, a little heavier at their inner ends (stern), drawn as fine
	// hairs
	vec2 bq = vec2(ax - EYE.x + 0.0015, f.y - EYE.y - 0.0262);
	float bt = bq.x / 0.029;
	float arch = 0.0034 * exp(-pw((bt - 0.12) / 0.6, 2.0)) - 0.0045 * smoothstep(0.35, 1.1, bt) - 0.0018 * bt;   // (raised and kind)
	float by = bq.y - arch;
	float bw = mix(0.0064, 0.0034, smoothstep(-0.1, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.1, -0.55, bt));
	float ang = mix(1.2, 0.04, smoothstep(-0.95, -0.35, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5000.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.6, 2.0, fwidth(hs));
	hairs = mix(hairs, 0.55, far_b);
	float edge = abs(by) / bw + 0.3 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.06, edge)) * smoothstep(-1.12, -0.78, bt + 0.12 * (hairs - 0.5)) * (1.0 - smoothstep(0.9, 1.08, bt));
	brow *= (0.68 + 0.32 * hairs) * mix(0.85, 1.0, smoothstep(-1.0, -0.4, bt));
	vec3 bc = mix(brows_col * 0.78, brows_col, hairs);
	c *= 1.0 - 0.08 * (1.0 - smoothstep(0.5, 1.4, abs(by + bw * 0.9) / bw)) * smoothstep(-1.0, -0.7, bt) * (1.0 - smoothstep(1.0, 1.2, bt));
	c = mix(c, bc, clamp(brow, 0.0, 1.0) * 0.95);
	// the eyes
	float wet;
	vec4 e = eye(q, side, wet, emit);
	c = mix(c, e.rgb, e.a);
	if (wet > 0.5) { rough = 0.18; spec = 0.3; }
	// (in the shade of his dark glasses)
	c *= 1.0 - 0.62 * (1.0 - smoothstep(0.75, 1.15, length(vec2((ax - 0.046) / 0.036, (f.y - 0.003) / 0.026))));
	// the mouth: closed and level, natural lips (no colour added)
	float ml = mline(f.x);
	float yu = lip_top(f.x);
	float yl = lip_bot(f.x);
	float am = abs(f.x / MOUTH_W);
	float in_m = 1.0 - smoothstep(0.96, 1.04, am);
	float up_l = soft_in(f.y - yu, 0.0004) * inside(ml - f.y) * in_m;
	float lo_l = soft_in(yl - f.y, 0.0006) * inside(f.y - ml) * in_m;
	vec3 lu = lips_col * (0.9 + 0.08 * smoothstep(ml, yu, f.y));
	c = mix(c, lu, up_l * 0.7);
	vec3 ll = mix(lips_low_col, lips_col, smoothstep(ml - 0.002, ml, f.y) * 0.5);
	c = mix(c, ll, lo_l * 0.7);
	if (lo_l > 0.4 || up_l > 0.4) { rough = 0.4; spec = 0.38; }
	c = mix(c, mouth_col, band(f.y - ml, 0.0003 + 0.0002 * am) * in_m * (0.5 + 0.3 * am));
	float cy = mline(MOUTH_W);
	vec2 cq = vec2(ax - MOUTH_W - 0.0002, f.y - cy);
	c = mix(c, mouth_col, exp(-pw(cq.x / 0.0014, 2.0) - pw(cq.y / 0.0011, 2.0)) * 0.4);
	c *= 1.0 - 0.07 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - lip_bot(0.0) + 0.0035) / 0.0025, 2.0));
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.52;
	float spec = 0.42;
	vec3 emit = vec3(0.0);
	vec3 back = skin_col * vec3(0.9, 0.42, 0.3) * 0.26;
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
	if (part < 0.5) {
		c = skin_base(rp);
		if (!neck && q.y > -0.18 && q.z > 0.02 && abs(q.x) < 0.14) {
			c = face(c, rp, rough, spec, emit);
		}
		if (!neck) {
			// the beard over it (the skin pushed out there by beard_th)
			float bf;
			vec3 q0 = vec3(UV, UV2.x);
			vec4 bd = beard(rp, q0, q, bf);
			if (bd.a > 0.0) {
				NORMAL = bump(nv, VERTEX, (bf - 0.5) * 0.0022 * bd.a);
				vec3 tb = strand_dir(VERTEX, nv, q.y);
				bd.rgb += beard_col * 0.2 * kk(tb, NORMAL, vv, lv, 0.0, 22.0) * (0.5 + bf);
				c = mix(c, bd.rgb, bd.a);
				rough = mix(rough, 0.72, bd.a);
				spec = mix(spec, 0.2, bd.a);
				rim = mix(rim, 0.1, bd.a);
				back = mix(back, beard_col * 0.12, bd.a);
			}
		}
		c *= mix(vec3(0.62, 0.5, 0.48), vec3(1.0), vcol.r);     // (down inside his ear)
		if (!neck) {
			// the hair on the scalp above the line (the shell over it is hair all through)
			float az = at2(abs(q.x), q.z);
			float dl = q.y - hl_tab(az) + 0.006 * (n3(vec3(az * 90.0, q.y * 40.0, 2.0)) - 0.42) + 0.0008 * (n3(rp * 2600.0) - 0.5);
			float hl = smoothstep(-0.0018, 0.0022, dl);
			if (hl > 0.0 && q.y > -0.15) {
				float al;
				float fine;
				vec3 sc = silver(q, al, fine);
				float sa = hl * mix(0.55 + 0.45 * n3(rp * 1800.0), 1.0, smoothstep(0.0, 0.006, dl));
				hair_c = sc;
				hair_a = sa;
			}
		}
	} else if (part < 1.5) {
		float al;
		float fine;
		hair_c = silver(q, al, fine);
		hair_a = 1.0;
		nv = bump(nv, VERTEX, (fine - 0.5) * 0.0024);
		NORMAL = nv;
		vec3 tn = comb_dir(q, rp, VERTEX, nv);
		shine = (kk(tn, nv, vv, lv, -0.05, 90.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 16.0) * 0.3) * (0.7 + 0.5 * fine);
	} else if (part < 2.5) {
		float mf;
		c = tache(UV, rp.x < 0.0 ? 0.0 : 1.0, mf);
		vec3 tm = strand_dir(VERTEX, nv, UV.y);
		NORMAL = bump(nv, VERTEX, (mf - 0.5) * 0.002);
		c += beard_col * 0.2 * kk(tm, NORMAL, vv, lv, 0.0, 22.0) * (0.5 + mf);
		rough = 0.72;
		spec = 0.2;
		rim = 0.1;
		back = beard_col * 0.12;
	} else if (part < 20.5) {
		// the frames: polished black acetate
		vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, nv), 0.0)).xyz;
		c = frame_col * 1.1 + vec3(0.1, 0.105, 0.115) * smoothstep(0.1, 0.9, rw.y);
		rough = 0.22;
		spec = 0.5;
		back = vec3(0.0);
		rim = 0.0;
	} else if (part < 21.5) {
		// the lenses: near-black, the sky lying across their upper half in a soft band, a slow falloff below
		vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, nv), 0.0)).xyz;
		float skyb = smoothstep(-0.05, 0.75, rw.y + 0.32 * UV.y + 0.1 * UV.x);
		c = mix(lens_col, lens_sky_col * 0.5, 0.6 * skyb * skyb);
		c += lens_sky_col * 0.3 * smoothstep(0.1, 0.0, abs(UV.y * 0.8 - 0.42 + 0.5 * UV.x)) * smoothstep(1.0, 0.6, length(UV));
		rough = 0.1;
		spec = 0.5;
		back = vec3(0.0);
		rim = 0.0;
	} else {
		c = steel_col;
		rough = 0.25;
		spec = 0.6;
		back = vec3(0.0);
	}
	if (hair_a > 0.0) {
		vec3 hc = hair_c + hair_light_col * (shine * 0.26 + fuzz * 0.06);
		c = mix(c, min(hc, vec3(0.95)), hair_a);
		rough = mix(rough, 0.55, hair_a);
		spec = mix(spec, 0.2, hair_a);
		rim = mix(rim, 0.4, hair_a);
		back = mix(back, hair_col * 0.3, hair_a);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""

