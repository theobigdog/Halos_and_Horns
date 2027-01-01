# The Brimstone Saucier's head (his character is brimstone_saucier.gd: a demon chef; the bakery pair with
# sugarwing_seraph.gd). Rebuilt Dec 15 from a reference photo (a tribute the bakery owner asked for: his features carried
# over as a stylized game face, not a portrait). The skin and its beard are lantern_guide_head.gd's way (man_face.gd's
# skull and squared jaw, MF; the beard is the face's own skin pushed out), the long hair season_winter_head.gd's (one
# smooth shell over the skull, one smooth fall down his back). The same HEAD_C / HEAD_R as every man's head, so crowns
# and halos fit the same:
#   - fair, freckled skin (a scatter of small freckles across his nose and cheeks, fainter on the brow and ears);
#   - molten amber eyes (the demon in him) behind black rectangular plastic glasses: thick rims, a keyhole bridge resting
#     on his nose, the arms running back over his hair at the temples to the tops of his ears and tucked in behind them
#     (_glasses_mesh, _lens_mesh; see-through lenses with their own material, casting no shadow);
#   - straight ginger brows, natural and fairly full;
#   - a very full, long ginger beard grown OUT OF the face: thin at a high cheek line, bushy and wide along the jaw, a
#     full moustache over his upper lip, the lower face's skin drawn on down past the chin into a broad, rounded end over
#     the top of his chest (beard_off);
#   - long, straight ginger hair worn back: ONE smooth shell over the skull swept back off his forehead and over the tops
#     of his ears (the ears show, a small demon's point to them), and ONE smooth fall from the back of his head straight
#     down his back past the shoulders (_fall_mesh), kept clear of the jacket's collar, shoulders and back.
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag. The head, its hair and the
# glasses are on the head bone; the long hair hands over from the head to the chest down his neck.
#
#   add(sk, role, palette)   the head, ears, neck, hair, beard and glasses on the skeleton (palette overrides PALETTE keys)
#   hull()                   head and hair points above y 1.97 in head-bone space (crowns fit to it)
#   surface(dir)             the skin's surface point the way `dir` points from HEAD_C (model space)
#   neck_skin(y)             his neck's (or the torso sheath's) radius at y: a collar stands on it
#   material(palette)        its shader (one for skin, hair, beard and the glasses' frames)
# Clearances the outfit must leave (brimstone_saucier.gd): the long hair hangs FALL_CLEAR out from the bare torso behind
# his shoulders and down his back to about y 1.62, NECK_CLEAR out from the neck; the beard's end hangs to about y 1.86 in
# front of his collar.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns and halos fit the same)
const HEAD_R := Vector3(0.119, 0.17, 0.153)
const DC := HEAD_C
const DR := HEAD_R

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#e9b99c",
	"freckle": "#b8683c",
	"hair": "#a6481b", "hair_dark": "#5c210b", "hair_light": "#f6a46a",
	"beard": "#aa461c", "beard_dark": "#58200b",
	"eyes": "#e09a2c", "eyes_ring": "#6a2808", "hazel": "#ffd664",
	"brows": "#9a3e17", "lashes": "#6a3218", "lids": "#d39a88",
	"lips": "#c4877c", "lips_low": "#cf9286", "blush": "#e28d78", "mouth": "#6a3530",
	"frame": "#121012", "frame_hi": "#4a4448",
}

const P_SKIN := 0.0
const P_HAIR := 1.0      # the shell over the scalp
const P_FALL := 2.0      # the long hair down his back
const P_FRAME := 3.0     # the glasses' frames

# Where the face's features are (from HEAD_C).
const EYE := MF.EYE
const EYE_W := 0.0236
const NOSE_Y := MF.NOSE_Y
const MOUTH_Y := -0.0715       # the closed mouth's line at its middle
const MOUTH_W := 0.0285
const GRIN := 0.0022           # both corners drawn up by this (pleased with himself, mostly hidden by the moustache)
const CHIN_Y := MF.CHIN_Y
const EAR := MF.EAR

const FALL_CLEAR := 0.07       # the long hair off his bare back and shoulders
const NECK_CLEAR := 0.022      # ... and off his neck (the jacket's stand collar stands 7 mm off it)

# The hairline by the angle round the head (0 the front, PI the back), ONE smooth curve through every row (K.curve; the
# shader's hl_tab is the same Hermite sum): a full line across the forehead, down in front of the ears to sideburns that
# run into the beard, round up over the ears (they show), low at the nape.
const HAIRLINE := [[0.0, 0.084], [0.25, 0.085], [0.45, 0.088], [0.6, 0.086], [0.75, 0.077], [0.9, 0.058], [1.05, 0.03],
		[1.2, 0.0], [1.35, -0.014], [1.5, -0.01], [1.6, 0.014], [1.72, 0.04], [1.85, 0.04], [2.0, 0.008], [2.3, -0.04],
		[2.7, -0.07], [3.1416, -0.076]]

# Model-space rest points.
const ANCHORS := {
	"ear_l": Vector3(0.119, 2.058, -0.01), "ear_r": Vector3(-0.119, 2.058, -0.01),
	"brow": Vector3(0.0, 2.13, 0.168), "chin": Vector3(0.0, 1.92, 0.18),
	"crown": Vector3(0.0, 2.3, 0.0), "nape": Vector3(0.0, 1.98, -0.11),
}

const FACE := {"eye": EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": MOUTH_W, "jaw": 0.03}

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}, _variant := "") -> void:
	var one := material(palette)
	K.put(sk, "Brimstone_Skin", _skin_mesh(), one)
	K.put(sk, "Brimstone_Hair", _hair_mesh(), one)
	K.put(sk, "Brimstone_Fall", _fall_mesh(), one)
	K.put(sk, "Brimstone_Glasses", _glasses_mesh(), one)
	var lens := K.put(sk, "Brimstone_Lenses", _lens_mesh(), lens_material())
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull(_variant := "") -> PackedVector3Array:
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


# The neck's radius at y (the torso's sheath under it, down where that is wider): the collar stands on this.
static func neck_skin(y: float) -> float:
	return maxf(K.curve(M.NECK, minf(y, 2.04)), M.neck_base_r(y) if y < 1.94 else 0.0)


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
# m = x / MOUTH_W. Closed: the lips meet along mline, both corners drawn up GRIN.

static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func mline(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y + 0.0009 * m * m + GRIN * pow(smoothstep(0.15, 1.0, absf(m)), 1.6) - 0.0004 * exp(-pow(x / 0.006, 2.0))


static func lip_top(x: float) -> float:
	var m := _m(x)
	var ax := absf(x)
	var bow := 0.0056 + 0.0008 * exp(-pow((ax - 0.0056) / 0.0032, 2.0)) - 0.0007 * exp(-pow(x / 0.0022, 2.0))
	return mline(x) + bow * pow(maxf(1.0 - m * m, 0.0), 0.55)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mline(x) - 0.0078 * pow(maxf(1.0 - m * m, 0.0), 0.62)


# ---------------- the beard (the same mask is in SHADER) ----------------
# The beard is the skin itself pushed out (no shell of its own: it grows out of the face, with no rim and no seam).
# Its mask, in two parts (roughly metres of face inside it, > 0 where it grows; q a point on the skin from DC):
#   x  the soft edges: the cheek line and the sideburns, where it starts at nothing and thickens over a few centimetres
#      (and SHADER fades it in as stubble getting denser);
#   y  the crisp edges: round the lips and the neckline under the jaw.
# z: how far in from the soft edge it reaches its full thickness (short in the moustache, long on the cheeks).
static func beard_mask(q: Vector3) -> Vector3:
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(ax, q.z)
	# under a cheek line high on the cheeks (a full beard's), rising from beside the nose to the sideburns, which run on
	# up under the hair (no gap)
	var cl := minf(-0.046 + 0.08 * smoothstep(0.25, 1.2, az), -0.006) + 0.04 * smoothstep(1.0, 1.32, az)
	var sd_a := cl - y
	# the moustache over the upper lip (all of it: it droops to the lips' seam), carried down past the mouth's corners
	var mr := minf(ax / MOUTH_W, 1.3)
	var mtop := minf(NOSE_Y - 0.0092, lip_top(q.x) + 0.0178 * (1.0 - 0.3 * mr * mr))
	var ex := ax / (MOUTH_W + 0.012)
	var ey := (y - MOUTH_Y + 0.004) / 0.056
	var sd_b := minf(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035)
	var soft := maxf(sd_a, sd_b)
	# the sideburns stop just in front of the ears
	soft = minf(soft, (1.5 + 0.05 * smoothstep(0.01, -0.03, y) + 0.12 * smoothstep(-0.045, -0.095, y) - az) * 0.1)
	# the lower lip clear (a clean margin under it); the moustache comes down to the seam over the upper one
	var dy := maxf(y - mline(q.x) - 0.0004, lip_bot(q.x) - y)
	var dl := maxf(dy, ax - MOUTH_W + 0.002)
	var margin := lerpf(0.0011, 0.0003, smoothstep(MOUTH_Y - 0.003, MOUTH_Y + 0.001, y))
	# a neat edge under the jaw, clear of the neck
	var nz := q.z + DC.z - M.neck_zc(q.y + DC.y)
	var dn := Vector2(q.x, nz / 1.05).length() - 0.074
	var hard := minf(dl - margin, dn - 0.014)
	var reach := lerpf(0.022, 0.005, smoothstep(-0.002, 0.004, sd_b - sd_a))
	return Vector3(soft, hard, reach)


static func beard_sd(q: Vector3) -> float:
	var m := beard_mask(q)
	return minf(m.x, m.y)


# How far the beard pushes the skin out at q (from DC; d the direction from DC): out along d, thickening from nothing at
# its soft edges to a bushy fullness along the jaw (wider there than anywhere: it stands out past the jaw's corners),
# clumped; then the long part: the skin under the lips and round the chin drawn on down (a little forward) past the chin,
# so the front of the beard hangs onto the top of his chest and its underside slopes back up to the neckline, narrowing a
# little to a broad rounded end (a soft U). Returns the offset and the fullness (0 at its edge .. 1).
const BEARD_DROP := 0.112      # how far the beard's end hangs below where the chin is
const BEARD_IN := 0.035       # how much it narrows as it hangs (little: it stays broad)
const BEARD_FWD := 0.022      # how far forward its end comes
static func beard_off(q: Vector3, d: Vector3) -> Array:
	var m := beard_mask(q)
	if m.x <= 0.0 or m.y <= 0.0:
		return [Vector3.ZERO, 0.0]
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(q.x, q.z)
	var th := 0.0082 + 0.012 * g2(q.x, y - CHIN_Y, 0.055, 0.05) + 0.015 * g2(ax - 0.066, y + 0.08, 0.04, 0.045)
	# the moustache: full over the lip, thinning to its ends where it joins the beard
	var mo := smoothstep(MOUTH_Y - 0.007, MOUTH_Y + 0.001, y) * (1.0 - smoothstep(MOUTH_W + 0.01, MOUTH_W + 0.022, ax))
	th = lerpf(th, 0.0085 - 0.0016 * smoothstep(0.0, MOUTH_W + 0.012, ax), mo)
	# its sideburns: shorter
	th -= 0.003 * smoothstep(-0.04, -0.01, y) * smoothstep(0.9, 1.25, absf(az))
	# bushy: soft clumps (two sizes), never on the moustache's edge over the lip
	var clump := 0.6 * K.noise2(az * 11.0 + 3.0, y * 75.0) + 0.4 * K.noise2(az * 27.0 + 9.0, y * 160.0)
	th *= 0.8 + 0.42 * clump * (1.0 - 0.6 * mo)
	# the long part
	# (under the mouth it starts at the lower lip and grows on down the chin, so the beard's front runs smoothly from just
	# under the lip to its end instead of dropping away in a cliff)
	var k0 := lerpf(lip_bot(q.x) - 0.002, -0.045, smoothstep(MOUTH_W - 0.004, MOUTH_W + 0.03, ax))
	var k := smoothstep(k0, -0.122, y) * smoothstep(-0.05, 0.08, q.z) * (1.0 - mo)
	k = k * k * (3.0 - 2.0 * k)
	var fs := smoothstep(0.0, m.z, m.x)
	var full := fs * fs * smoothstep(0.0, lerpf(0.007, 0.0028, mo), m.y)
	var hang := Vector3(-q.x * BEARD_IN * k, -BEARD_DROP * k, BEARD_FWD * k)
	# (its end rounded: the middle hangs lowest)
	hang.y *= 1.0 - 0.2 * smoothstep(0.02, 0.075, ax)
	# its locks: bulging out along its length, thickest halfway down
	var lock := K.noise2(q.x * 70.0 + 5.0, k * 5.0) * 0.7 + K.noise2(q.x * 160.0 + 1.0, k * 9.0) * 0.3
	var bulge := Vector3(d.x, 0.0, maxf(d.z, 0.2)).normalized() * (0.005 + 0.01 * lock) * sin(k * PI) * smoothstep(0.0, 0.3, k)
	var off := d * th * full + (hang + bulge) * full
	return [off, full]


# ---------------- the face: man_face.gd's ----------------

# The head's surface (the skin) the way `d` points (from HEAD_C): MF's skull and face (a squared jaw, a soft U chin),
# with his own mouth on it.
static func _head_r(d: Vector3) -> Vector3:
	var p := MF.surface(d, FACE)
	# (the skin's lowest rows stop inside the figure's neck instead of running on down it)
	var nz := p.z + DC.z - M.neck_zc(p.y + DC.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	if d.z > 0.0:
		p.z += _mouth_z(p) * smoothstep(0.25, 0.75, d.z)
	return p


# The skin from MF's cached table (hair and glasses placement only).
static func _head_fast(d: Vector3) -> Vector3:
	return MF.surface_fast(d, FACE)


# The skin with the beard on it, the way d points (from DC).
static func _bearded(d: Vector3) -> Vector3:
	var q := _head_r(d)
	if q.y < 0.04 and q.z > -0.09:
		return q + (beard_off(q, d.normalized())[0] as Vector3)
	return q


# His mouth on MF's face, as a push forward (his own lips, seam, corners and smile; MF gives the nose, eyes and cheeks).
static func _mouth_z(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := 0.0
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	var ml := mline(x)
	var yu := lip_top(x)
	var hu := maxf((yu - ml) * 0.5, 0.0006)
	z += 0.0023 * exp(-pow((y - ml - hu) / (hu + 0.0016), 2.0)) * exp(-pow(m / 1.02, 8.0))       # upper lip
	var yl := lip_bot(x)
	var hl := maxf((ml - yl) * 0.5, 0.0006)
	z += 0.0033 * exp(-pow((y - ml + hl) / (hl + 0.0018), 2.0)) * exp(-pow(m / 0.98, 8.0))       # lower lip
	z -= 0.0009 * exp(-pow((y - ml) / 0.0009, 2.0)) * exp(-pow(m / 1.05, 8.0))                     # the seam
	var cy := mline(MOUTH_W)
	z -= 0.0013 * g2(ax - MOUTH_W - 0.0008, y - cy, 0.0042, 0.0042)                                # the corners
	z -= 0.0013 * g2(x, y - lip_bot(0.0) + 0.0055, 0.015, 0.0034)                                  # under the lip
	z += 0.0022 * (g2(ax - 0.05, y + 0.034, 0.02, 0.017))                                          # the smile's cheeks
	return z


# ---------------- the hair over his head ----------------

# The shell over the scalp: under the skin below HAIRLINE, crossing it just under that line, then lying smooth over the
# skull (long straight hair swept back: a little lift off the forehead, fuller over the top and the back; thick hair).
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_fast(d)
	var az := atan2(absf(p.x), p.z)
	var line := K.curve(HAIRLINE, az)
	var mm := smoothstep(line - 0.003, line + 0.0035, p.y)
	var side_v := 0.006 + 0.0035 * smoothstep(line, line + 0.05, p.y)
	var top_v := 0.009 + 0.006 * smoothstep(-0.5, 0.75, d.z) + 0.003 * smoothstep(0.6, 0.95, d.y)
	var tw := maxf(smoothstep(0.35, 0.7, d.y), smoothstep(0.95, 0.55, az))
	var vol := lerpf(side_v, top_v, tw)
	vol += 0.005 * smoothstep(-0.2, -0.7, d.z) * smoothstep(-0.6, 0.1, d.y)
	# (swept back from the hairline: close there, its fullness gathered over the next few centimetres)
	var ramp := smoothstep(line - 0.002, line + 0.035, p.y)
	vol = lerpf(vol, lerpf(0.0012, vol, ramp * ramp * (3.0 - 2.0 * ramp)), smoothstep(2.0, 1.6, az))
	return p + d * lerpf(-0.005, vol, mm)


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HAIR)
	var pts := PackedVector3Array()
	var lat := 18
	var lon := 60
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


# The hair shell's outside at model height y, signed azimuth az (0 his front, + his left), model space.
static func _cap_at(y: float, az: float) -> Vector3:
	var dir := Vector3(sin(az), 0, cos(az))
	var lo := -PI * 0.5 + 0.05
	var hi := PI * 0.5
	for k in 24:
		var mid := (lo + hi) * 0.5
		if _cap_r(dir * cos(mid) + Vector3.UP * sin(mid)).y + DC.y < y:
			lo = mid
		else:
			hi = mid
	var e := (lo + hi) * 0.5
	return DC + _cap_r(dir * cos(e) + Vector3.UP * sin(e))


# ---------------- the long hair down his back ----------------

# Head to chest by height: the long hair hangs from the head and lies on the back.
static func _fall_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.93, 2.06, p.y)
	if h > 0.999:
		return {"head": 1.0}
	var s := (1.0 - h) * smoothstep(1.66, 1.5, p.y) * 0.5
	return {"head": h, "chest": (1.0 - h) - s, "spine": s}


# Keep a point at least `clr` out from his bare torso (shoulders, back, chest) and NECK_CLEAR clear of his neck.
static func _clear(p: Vector3, clr: float) -> Vector3:
	if p.y < 2.07 and p.y > 1.84:
		var zc := M.neck_zc(p.y)
		var v := Vector2(p.x, (p.z - zc) / 1.05)
		var want := K.curve(M.NECK, minf(p.y, 2.04)) + NECK_CLEAR
		if v.length() < want:
			v = v.normalized() * want
			p = Vector3(v.x, p.y, zc + v.y * 1.05)
	if p.y > 1.975 or p.y < 1.2:
		return p
	var y := p.y
	var hw := K.curve(M._col(M.TORSO, 1), y)
	var hd := K.curve(M._col(M.TORSO, 2), y)
	var tz := K.curve(M._col(M.TORSO, 3), y)
	var a := atan2((p.z - tz) / hd, p.x / hw)
	var s := M.torso_out(y, a, clr, 1.0)
	var c := Vector2(0.0, tz)
	var pr := Vector2(p.x, p.z) - c
	var sr := Vector2(s.x, s.z) - c
	if pr.length() < sr.length():
		return Vector3(s.x, y, s.z)
	return p


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var b := K.Bag.new()
	b.use(_fall_weights)
	# The long hair down his back: ONE smooth shell. Its top edge lies sunk just under the hair over his head, low on the
	# back of the skull (under the toque's band) and down behind the ears, and rises out of it within 2 cm; below the
	# fullest of the back of his head it hangs (it never curls back in under the skull), falls clear of his neck and
	# shoulders and on down his back, ending on a soft U with gentle points. Front and back faces joined round its edges;
	# SHADER combs it straight down.
	b.group()
	b.paint(Color(0.5, 0, 0, 1), P_FALL)
	var nu := 37
	var nv := 24
	var cols := []
	for ju in nu:
		var u := lerpf(-1.0, 1.0, float(ju) / (nu - 1))
		var lk := _lock(u)
		var c: float = lk[1]
		var ytop := DC.y + lerpf(0.045, -0.004, u * u)
		# the ends: each lock hangs to its own length and comes to a soft point, the partings between them lifted
		var yend := 1.625 + 0.05 * u * u + float(lk[2]) - 0.018 * pow(c, 0.8)
		var col := []
		for iv in nv:
			var v := float(iv) / (nv - 1)
			var y := ytop - (ytop - yend) * pow(v, 1.2)
			# toward the ends each lock gathers in on itself (the gaps between them open)
			var ue := lerpf(u, float(lk[0]), 0.12 * smoothstep(0.7, 1.0, v))
			var a := ue * lerpf(1.05, 0.4, smoothstep(DC.y - 0.03, 1.86, y))
			var az := PI - a
			var dh := Vector3(sin(az), 0.0, cos(az))
			var tuck := smoothstep(0.0, 0.02, ytop - y) * lerpf(smoothstep(1.0, 0.85, absf(u)), 1.0, smoothstep(2.05, 1.98, y))
			var out := lerpf(-0.005, 0.0025, tuck) + 0.006 * smoothstep(2.04, 1.9, y)
			var p: Vector3
			if y > DC.y - 0.06:
				p = _cap_at(y, az) + dh * out
			else:
				# below the head: from where it leaves the back of his head (straight on down, a little out) onto its own
				# place on his back, eased; every column the same way, so their order across is kept (no folds)
				var y0 := DC.y - 0.06
				var a0 := ue * lerpf(1.05, 0.4, smoothstep(DC.y - 0.03, 1.86, y0))
				var d0 := Vector3(sin(PI - a0), 0.0, cos(PI - a0))
				var p0 := _cap_at(y0, PI - a0) + d0 * (0.0025 + 0.006 * smoothstep(2.04, 1.9, y0))
				var t := M.torso_out(minf(y, 1.86), -PI * 0.5 + ue * 0.32, FALL_CLEAR + 0.012, 1.0)
				var s := smoothstep(y0, 1.86, y)
				p = Vector3(lerpf(p0.x, t.x, s), y, lerpf(p0.z, t.z, s)) + d0 * 0.012 * sin(s * PI)
			col.append(p)
		for iv in nv:
			col[iv] = _clear(col[iv], FALL_CLEAR * smoothstep(1.97, 1.86, (col[iv] as Vector3).y) + 0.012)
		# (the clearance switches on by height and leaves kinks: smoothed along, the ends kept, then cleared again)
		_smooth_path(col, 3)
		for iv in nv:
			col[iv] = _clear(col[iv], FALL_CLEAR * smoothstep(1.97, 1.86, (col[iv] as Vector3).y) + 0.012)
		cols.append(col)
	var rings := []
	for iv in nv:
		var v := float(iv) / (nv - 1)
		var outer := []
		var inner := []
		for ju in nu:
			var u := lerpf(-1.0, 1.0, float(ju) / (nu - 1))
			var p: Vector3 = cols[ju][iv]
			var zc := lerpf(DC.z, 0.0, smoothstep(2.05, 1.85, p.y))
			var dv := Vector2(p.x, p.z - zc).normalized()
			var rad := Vector3(dv.x, 0.0, dv.y)
			p -= rad * 0.004 * pow(smoothstep(0.8, 1.0, v), 1.5)
			var c: float = _lock(u)[1]
			# each lock a soft ridge down his back, the partings between them a little sunk (more toward the ends)
			p += rad * (0.0012 * c - 0.001 * (1.0 - c) * smoothstep(0.35, 1.0, v)) * smoothstep(0.08, 0.3, v)
			var edge := 0.3 + 0.7 * sqrt(clampf(1.0 - u * u, 0.0, 1.0))
			var th := lerpf(0.003, 0.015, smoothstep(2.06, 1.9, p.y)) * (1.0 - 0.85 * smoothstep(0.75, 1.0, v)) * edge
			th *= lerpf(1.0, 0.3 + 0.7 * c, smoothstep(0.55, 1.0, v))
			outer.append(p)
			inner.append(p - rad * th)
		inner.reverse()
		rings.append(outer + inner)
	b.tube(rings, false)
	_cache["fall"] = b.commit()
	return _cache["fall"]


# The long hair's locks across it (u -1..1, his right to left): [the lock's middle u, how near its middle (1) or a parting
# (0), its own length (m, + is shorter)]. Eight locks, seeded by whole-number hashes so every build matches.
const LOCKS := 8
static func _lock(u: float) -> Array:
	var t := (u + 1.0) * 0.5 * LOCKS
	var li := clampi(int(floor(t)), 0, LOCKS - 1)
	var w := t - li
	var h := float(((li * 73856093) ^ 19349663) & 1023) / 1023.0
	var mid := (li + 0.5) / LOCKS * 2.0 - 1.0
	return [mid, 1.0 - absf(2.0 * w - 1.0), (h - 0.5) * 0.036]


# ---------------- the glasses ----------------
# Black rectangular plastic frames: thick rims (deeper along the top, a soft rounded rectangle round each lens), a
# keyhole bridge over his nose with the rims' inner lower corners turned in to pads resting on its sides, and the arms
# from hinges at the rims' outer corners straight back over the hair at his temples, over the root of each ear and tucked
# down behind it. All on the head bone. The frames are placed against the actual skin, beard and hair (_outer), every
# point kept clear of them.

const GL_C := Vector2(0.0445, 0.0075)    # a lens's middle (from DC; x his left)
const GL_A := 0.0262                     # its half width
const GL_B := 0.0158                     # its half height
const GL_N := 5.0                        # the rounded rectangle's exponent (higher is squarer)
const GL_K := 2.4                        # the frames' curve back toward the temples
const GL_W := 0.0043                     # the rim's half width in the face plane (more along the top)
const GL_D := 0.0028                     # its half depth


# A lens's rim, t 0..1 round it from its outer side, up over the top: Vector2 in the face plane from DC.
static func _gl_rim(s: float, t: float) -> Vector2:
	var th := TAU * t
	var c := absf(cos(th))
	var sn := absf(sin(th))
	var e := 1.0 / pow(pow(c / GL_A, GL_N) + pow(sn / GL_B, GL_N), 1.0 / GL_N)
	var nose := -0.1 * exp(-pow((th - 4.0) / 0.4, 2.0))            # (the inner lower corner cut back off his nose)
	var r := e * (1.0 + nose)
	return Vector2((GL_C.x + cos(th) * r) * s, GL_C.y + sin(th) * r)


# The face's front surface (skin and beard) at (x, y) from DC: z from DC.
static func _face_z(x: float, y: float) -> float:
	var d := Vector3(x / DR.x, y / (DR.y * 0.9), 0.8)
	d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
	d = d.normalized()
	var p := _bearded(d)
	for k in 14:
		d += Vector3((x - p.x) / DR.x, (y - p.y) / (DR.y * 0.9), 0.0)
		d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
		d = d.normalized()
		p = _bearded(d)
	return p.z


# The frames' surface: z (from DC) at x across the face; fitted so the rims clear his brows, cheeks, beard and nose.
static func _gl_z(x: float) -> float:
	if not _cache.has("gl_z0"):
		var z0 := -INF
		for s: float in [-1.0, 1.0]:
			for i in 48:
				var p := _gl_rim(s, float(i) / 48.0)
				z0 = maxf(z0, _face_z(p.x, p.y) + 0.0072 + GL_K * p.x * p.x)
				# (the rim's outer edge too: it is wide, deeper along the top)
				var po := p + (p - Vector2(GL_C.x * s, GL_C.y)).normalized() * GL_W * 2.0
				z0 = maxf(z0, _face_z(po.x, po.y) + GL_D + 0.0016 + GL_K * po.x * po.x)
				for kk in [0.35, 0.7]:
					var q := Vector2(GL_C.x * s, GL_C.y).lerp(p, kk)
					z0 = maxf(z0, _face_z(q.x, q.y) + 0.009 + GL_K * q.x * q.x)
		_cache["gl_z0"] = z0
	return float(_cache["gl_z0"]) - GL_K * x * x


static func _gl3(s: float, t: float, dz := 0.0) -> Vector3:
	var p := _gl_rim(s, t)
	return DC + Vector3(p.x, p.y, _gl_z(p.x) + dz)


static func _gl_n(p: Vector3) -> Vector3:
	return Vector3(2.0 * GL_K * (p.x - DC.x), 0.0, 1.0).normalized()


# The outermost of skin (with the beard) and the hair shell the way q points (from DC), lifted `lift` off it: model space.
static func _outer(q: Vector3, lift: float) -> Vector3:
	var d := q.normalized()
	var a := _bearded(d)
	var c := _cap_r(d)
	return DC + (a if a.length() > c.length() else c) + d * lift


static func _glasses_mesh() -> ArrayMesh:
	if _cache.has("glasses"):
		return _cache["glasses"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var nseg := 40
	for s: float in [-1.0, 1.0]:
		var cen := DC + Vector3(GL_C.x * s, GL_C.y, _gl_z(GL_C.x * s))
		# the rim: a flattened rounded box round the lens, deeper along the top (a strong brow line)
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
			var th := TAU * t
			var top := smoothstep(-0.1, 0.8, sin(th))
			var wr := GL_W * (0.85 + 0.45 * top)
			var dz := GL_D
			var ring := []
			for j in 10:
				var an := TAU * j / 10.0
				var cx := cos(an)
				var sy := sin(an)
				# (a squarish section: flat front and back, rounded edges)
				var sx := signf(cx) * pow(absf(cx), 0.55)
				var sz := signf(sy) * pow(absf(sy), 0.55)
				ring.append(p + nr * (sx * wr + wr * 0.55) + nz * sz * dz)
			rings.append(ring)
		rings.append(rings[0])
		b.tube(rings, false)
		# the pad: the rim's inner lower corner turned in to rest on the side of his nose
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_FRAME)
		var px := 0.0088 * s
		var py := -0.0052
		var pz := _face_z(px, py)
		var pn := Vector3((_face_z(px - 0.001 * s, py) - _face_z(px + 0.001 * s, py)) / 0.002 * s, 0.0, 1.0).normalized()
		var pad := DC + Vector3(px, py, pz) + pn * 0.0014
		var ax := Vector3(0, 1, 0)
		var aw := ax.cross(pn).normalized()
		b.blob(pad, 4, 8, func(dd: Vector3) -> Vector3: return aw * dd.x * 0.0026 + ax * dd.y * 0.0046 + pn * dd.z * 0.0011)
		var r0 := _gl3(s, 0.6)
		var arm := K.spline([r0 + Vector3(0, 0, -0.001), r0.lerp(pad, 0.5) + Vector3(0, 0.0004, 0.0008), pad + pn * 0.0008], 8)
		b.round_tube(arm, Vector3.FORWARD, 6, func(_t: float) -> float: return 0.0013, true)
		# the hinge and the arm: from the rim's outer corner straight back over his temple (over the hair there), over the
		# root of his ear and tucked down behind it
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_FRAME)
		var h0 := _gl3(s, 0.06)
		var hinge := h0 + Vector3(0.0025 * s, 0.0, -0.006)
		var temple := [h0 + Vector3(-0.001 * s, 0.0, 0.0), hinge]
		for k in TEMPLE.size():
			var tq: Vector3 = TEMPLE[k][0]
			temple.append(_outer(Vector3(tq.x * s, tq.y, tq.z), float(TEMPLE[k][1])))
		var path := K.spline(temple, 30)
		var pc := path.size()
		# (the spline cuts across the head's curve between its points: every point past the hinge is kept at least its
		# lift off the hair and skin under it)
		for i in range(2, pc):
			var tt := float(i) / (pc - 1)
			var rel: Vector3 = (path[i] as Vector3) - DC
			var o := _outer(rel, lerpf(0.0034, 0.0027, tt)) - DC
			if o.length() > rel.length():
				path[i] = DC + o
		b.sweep(path, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / (pc - 1)
			var an := TAU * j / 8.0
			var hgt := lerpf(0.0042, 0.0024, smoothstep(0.0, 0.35, t))
			var wid := lerpf(0.0024, 0.0016, smoothstep(0.0, 0.35, t))
			return Vector2(signf(cos(an)) * pow(absf(cos(an)), 0.6) * wid, signf(sin(an)) * pow(absf(sin(an)), 0.6) * hgt), true)
	# the bridge: a keyhole arch over his nose from one rim's inner top to the other's
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FRAME)
	var bl := _gl3(-1.0, 0.43)
	var br := _gl3(1.0, 0.43)
	var mid := DC + Vector3(0.0, maxf(bl.y, br.y) - DC.y + 0.0006, _gl_z(0.0) + 0.0008)
	mid.z = maxf(mid.z, DC.z + _face_z(0.0, mid.y - DC.y) + 0.0045)
	var bpath := K.spline([bl, (bl + mid) * 0.5 + Vector3(0, 0.0012, 0.0004), mid, (br + mid) * 0.5 + Vector3(0, 0.0012, 0.0004), br], 12)
	# (it stands clear of the root of his nose all along)
	for i in bpath.size():
		var bp: Vector3 = bpath[i]
		bp.z = maxf(bp.z, DC.z + _face_z(bp.x - DC.x, bp.y - DC.y) + 0.0045)
		bpath[i] = bp
	b.sweep(bpath, Vector3.FORWARD, 8, func(_i: int, j: int) -> Vector2:
		var an := TAU * j / 8.0
		return Vector2(signf(cos(an)) * pow(absf(cos(an)), 0.6) * 0.0024, signf(sin(an)) * pow(absf(sin(an)), 0.6) * 0.0032), true)
	_cache["glasses"] = b.commit()
	return _cache["glasses"]


# The arm's path from the hinge back (his left; mirrored): [a point from DC (only its direction counts), how far off the
# head/hair it stands]. Back over the temple, rising a little to pass just over the top of the ear, then hooked down
# behind it (clear of the ear's back edge, and in front of the long hair).
const TEMPLE := [
	[Vector3(0.085, 0.016, 0.05), 0.0034], [Vector3(0.1, 0.019, 0.01), 0.003], [Vector3(0.104, 0.0225, -0.015), 0.0028],
	[Vector3(0.103, 0.0235, -0.03), 0.0028], [Vector3(0.097, 0.012, -0.046), 0.0027], [Vector3(0.09, -0.004, -0.054), 0.0026],
]


# The lenses: clear, a faint cool sheen across them (their own see-through material).
static func _lens_mesh() -> ArrayMesh:
	if _cache.has("lens"):
		return _cache["lens"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), 0.0)
	for s: float in [-1.0, 1.0]:
		b.group()
		var c := DC + Vector3(GL_C.x * s, GL_C.y, _gl_z(GL_C.x * s) + 0.0004)
		var ci := b.add(c, Vector2(c.x - DC.x, c.y - DC.y))
		var n := 48
		var ids := []
		for i in n:
			var p := _gl3(s, float(i) / n, -0.0002)
			ids.append(b.add(p, Vector2(p.x - DC.x, p.y - DC.y)))
		for i in n:
			b.tri(ci, ids[i], ids[(i + 1) % n], Vector3.BACK)
	_cache["lens"] = b.commit()
	return _cache["lens"]


static func lens_material() -> ShaderMaterial:
	return K.material("brimstone_lens", LENS_SHADER, {})


const LENS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec3 n = normalize(NORMAL);
	float fres = pow(1.0 - clamp(abs(dot(n, normalize(VIEW))), 0.0, 1.0), 3.0);
	// a soft diagonal sheen across each lens, a faint cool edge where the glass is thickest
	float streak = exp(-pow(abs((UV.x * 0.8 + UV.y * 1.6 - 0.03 * sign(UV.x)) / 0.006), 2.0));
	float edge = smoothstep(0.014, 0.028, length((UV - vec2(0.0445 * sign(UV.x), 0.0075)) * vec2(1.0, 1.5)));
	ALBEDO = mix(vec3(0.9, 0.92, 0.94), vec3(0.7, 0.8, 0.86), edge * 0.5);
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	ALPHA = clamp(0.03 + 0.06 * edge + 0.28 * fres + 0.12 * streak, 0.0, 0.5);
	EMISSION = vec3(0.1, 0.1, 0.11) * streak;
}
"""


# ---------------- the head: skin (the beard pushed out of it), ears, neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	# rows closest through the face (and closer still at the mouth, the eyes and the beard: its long part under the chin
	# is drawn out of a few centimetres of skin), columns closest at the front
	var ths := _spread(56, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) \
				+ 1.4 * exp(-pow((th - 1.62) / 0.12, 2.0)) + 3.0 * exp(-pow((th - 0.74) / 0.22, 2.0)))
	var phs := _spread(72, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var uvs := []
	var uv2s := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		var u := []
		var u2 := []
		for j in 72:
			var ph: float = phs[j]
			var d := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
			var q := _head_r(d)
			var p: Vector3 = DC + q + ((beard_off(q, d)[0] as Vector3) if q.y < 0.04 and q.z > -0.09 else Vector3.ZERO)
			row.append(p)
			pts.append(DC + q)
			# (the skin's own place before the beard pushed it, for SHADER's masks: UV = its x, y from DC, UV2 = its z, 2:
			# ears and neck carry less than 1.5 there)
			u.append(Vector2(q.x, q.y))
			u2.append(Vector2(q.z, 2.0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true, uvs, uv2s)
	_cache["skin_pts"] = pts
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	_tufts(b)
	# the neck, down into the torso's sheath (M.NECK), skinned chest-to-head as the figure's neck is (COLOR.a 0.5: plain
	# skin in SHADER)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	M.neck(b, 2.04, 21, 48)
	_cache["skin"] = M.true_normals(b, b.commit())
	return _cache["skin"]


# Stray tufts round the beard's outline (its rounded end and its sides along the jaw), so its silhouette is soft and
# uneven, not a clean shell: small tapered wisps rooted a little inside the beard, standing out and down with a slight
# curl, each its own length. They carry their root's place on the face (UV, UV2 as the face grid does), so SHADER paints
# them as beard. Placed from a fixed seed: the same on every build. About 15 triangles each.
const TUFT_SEED := 4517
static func _tufts(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TUFT_SEED
	var roots := []
	# its rounded end
	for i in 26:
		var x := lerpf(-0.056, 0.056, (i + rng.randf_range(-0.35, 0.35)) / 25.0)
		roots.append([Vector3(x, rng.randf_range(-0.118, -0.104), 0.1), true])
	# its sides, along the jaw
	for s: float in [-1.0, 1.0]:
		for i in 12:
			var az := rng.randf_range(0.72, 1.2)
			var y := lerpf(-0.03, -0.1, (i + rng.randf()) / 12.0)
			roots.append([Vector3(sin(az) * s * 0.11, y, cos(az) * 0.11), false])
	for r in roots:
		var aim: Vector3 = r[0]
		var d := Vector3(aim.x / DR.x, aim.y / DR.y, aim.z / DR.z).normalized()
		var q := _head_r(d)
		var bo: Array = beard_off(q, d)
		if float(bo[1]) < 0.75:
			continue
		var sp: Vector3 = q + (bo[0] as Vector3)
		var n: Vector3
		if r[1]:
			n = (sp - Vector3(0.0, -0.06, 0.02)).normalized()
		else:
			n = Vector3(sp.x, 0.0, sp.z).normalized()
		var dir := (n * 0.8 + Vector3.DOWN * (0.3 if r[1] else 0.5)
				+ Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.1, 0.1), rng.randf_range(-0.2, 0.2))).normalized()
		var e1 := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		var e2 := dir.cross(e1).normalized()
		var length := rng.randf_range(0.008, 0.014) if r[1] else rng.randf_range(0.008, 0.015)
		var curl := rng.randf_range(-0.6, 0.6)
		var base := DC + sp - n * 0.0025
		var rad := rng.randf_range(0.0026, 0.0036)
		b.group()
		var ids := []
		for k in 3:
			var t := [0.0, 0.4, 0.75][k] as float
			var c := base + dir * length * t + e1 * curl * length * t * t
			var ring := []
			for j in 3:
				var a := TAU * j / 3.0 + 0.6 * t
				var off := (e1 * cos(a) + e2 * sin(a)) * rad * pow(1.0 - t, 0.8)
				ring.append(b.add(c + off, Vector2(q.x, q.y - 0.006 * t), Vector2(q.z, 2.0)))
			ids.append(ring)
		var tip := base + dir * length + e1 * curl * length
		var ti: int = b.add(tip, Vector2(q.x, q.y - 0.006), Vector2(q.z, 2.0))
		for k in 2:
			var cm := base + dir * length * (0.2 + 0.375 * k)
			for j in 3:
				var j2 := (j + 1) % 3
				var a0: int = ids[k][j]
				var a1: int = ids[k][j2]
				var c1: int = ids[k + 1][j2]
				var c0: int = ids[k + 1][j]
				var o: Vector3 = (b.v[a0] + b.v[a1] + b.v[c1] + b.v[c0]) * 0.25 - cm
				b.tri(a0, a1, c1, o)
				b.tri(a0, c1, c0, o)
		for j in 3:
			var a0: int = ids[2][j]
			var a1: int = ids[2][(j + 1) % 3]
			b.tri(a0, a1, ti, (b.v[a0] + b.v[a1]) * 0.5 - (base + dir * length * 0.75))


# An ear: turned out and a little forward, the top leaning back and narrowing to a soft demon's point (kept low: the
# glasses' arms rest over its top); a rolled rim, a soft bowl, a lobe.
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
		var lobe := lerpf(0.8, 1.0, smoothstep(-0.9, 0.1, v))
		lobe *= 1.0 - 0.3 * smoothstep(0.35, 1.0, v)
		var rr := v * v + w * w
		var bowl := 0.0056 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0013 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		var tip := pow(maxf(v, 0.0), 3.0)
		return out * (u * 0.012 - bowl + rim + 0.003 + 0.003 * tip) + up * (v * 0.031) + fwd * (w * 0.018 * lobe - 0.005 * tip))


# ---------------- the material ----------------

static func material(palette := {}, _variant := "") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k]).linear_to_srgb()
	return K.material("brimstone_head_b", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
uniform vec3 skin_col; uniform vec3 freckle_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 beard_col; uniform vec3 beard_dark_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 hazel_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 blush_col; uniform vec3 mouth_col;
uniform vec3 frame_col; uniform vec3 frame_hi_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 uv2v;

$CONSTS

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vcol = COLOR;
	uv2v = UV2;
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

// Kajiya-Kay along the strands: a soft band of sheen across them
float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

// ---- the mouth (brimstone_head.gd's curves)
float mm(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float mline(float x) { float m = mm(x); return MOUTH_Y + 0.0009 * m * m + GRIN * pw(smoothstep(0.15, 1.0, abs(m)), 1.6) - 0.0004 * exp(-pw(x / 0.006, 2.0)); }
float lip_top(float x) {
	float m = mm(x);
	float bow = 0.0056 + 0.0008 * exp(-pw((abs(x) - 0.0056) / 0.0032, 2.0)) - 0.0007 * exp(-pw(x / 0.0022, 2.0));
	return mline(x) + bow * pw(max(1.0 - m * m, 0.0), 0.55);
}
float lip_bot(float x) { float m = mm(x); return mline(x) - 0.0078 * pw(max(1.0 - m * m, 0.0), 0.62); }

// ---- the beard's mask (brimstone_head.gd's beard_mask): x the soft edges (cheek line, sideburns), y the crisp ones
// (round the lips, under the jaw), both > 0 inside; q the skin's own place (before the beard pushed it) from DC
float neck_zc(float y) { return -0.006 + 0.012 * (y - 1.84) / 0.2; }
vec3 beard_mask(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	float cl = min(-0.046 + 0.08 * smoothstep(0.25, 1.2, az), -0.006) + 0.04 * smoothstep(1.0, 1.32, az);
	float sd_a = cl - y;
	float mr = min(ax / MOUTH_W, 1.3);
	float mtop = min(NOSE_Y - 0.0092, lip_top(q.x) + 0.0178 * (1.0 - 0.3 * mr * mr));
	float ex = ax / (MOUTH_W + 0.012);
	float ey = (y - MOUTH_Y + 0.004) / 0.056;
	float sd_b = min(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035);
	float soft = max(sd_a, sd_b);
	soft = min(soft, (1.5 + 0.05 * smoothstep(0.01, -0.03, y) + 0.12 * smoothstep(-0.045, -0.095, y) - az) * 0.1);
	float dy = max(y - mline(q.x) - 0.0004, lip_bot(q.x) - y);
	float dl = max(dy, ax - MOUTH_W + 0.002);
	float margin = mix(0.0011, 0.0003, smoothstep(MOUTH_Y - 0.003, MOUTH_Y + 0.001, y));
	float nz = q.z + DC.z - neck_zc(q.y + DC.y);
	float dn = length(vec2(q.x, nz / 1.05)) - 0.074;
	return vec3(soft, min(dl - margin, dn - 0.014), mix(0.022, 0.005, smoothstep(-0.002, 0.004, sd_b - sd_a)));
}

// fair skin: soft warm mottling, fine pores up close (faded to their average where they would shimmer)
vec3 skin_base(vec3 p) {
	vec3 c = skin_col * (0.975 + 0.04 * n3(p * 140.0));
	c = mix(c, c * vec3(1.03, 0.95, 0.93), smoothstep(0.4, 0.8, n3(p * 22.0 + vec3(3.1))) * 0.4);
	float k = 1100.0;
	float po = n3(p * k);
	po = mix(po, 0.5, smoothstep(0.3, 1.0, length(fwidth(p)) * k));
	return c * (0.975 + 0.05 * po);
}

// freckles: small soft dots, one per cell at its own place and size, some cells empty; `dens` 0..1 how many show. Far
// off they fade to the tint they average to (no shimmer).
float freckles(vec3 p, float dens) {
	float sc = 520.0;
	vec3 g = p * sc;
	vec3 cell = floor(g);
	float f = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 o = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 cc = cell + o - 0.5;
		vec3 cc2 = floor(cc + 0.5);
		float h = h3(cc2 + 7.3);
		if (h > dens) { continue; }
		vec3 at = cc2 + 0.5 + (vec3(h3(cc2 + 1.1), h3(cc2 + 2.7), h3(cc2 + 5.9)) - 0.5) * 0.7;
		float r = 0.18 + 0.2 * h3(cc2 + 9.1);
		float d = length(g - at);
		f = max(f, (1.0 - smoothstep(r * 0.55, r, d)) * (0.55 + 0.45 * h3(cc2 + 4.4)));
	}
	float far_f = smoothstep(0.25, 0.9, length(fwidth(g)));
	return mix(f, dens * 0.16, far_f);
}

// ---- ginger hair over his head: swept back, strands running front to back. Soft streaks of smooth noise stretched
// along the strands (never hashed bands: those read as wood grain), faded to their average where they would shimmer.
vec3 ginger(vec3 q, out float al, out float fine) {
	float yb = q.y + 0.06;
	float sa = at2(q.x, yb);
	al = at2(length(vec2(q.x, yb)), q.z);
	float x = sa + 0.02 * (n3(vec3(al * 5.0, sa * 2.0, 2.0)) - 0.5);
	float lockn = n3(vec3(x * 24.0, al * 1.6, 1.0));
	// (shorter, softer streaks than combed hair: it is thick and a little unruly)
	float st = n3(vec3(x * 240.0, al * 12.0, 4.0));
	float fi = n3(vec3(x * 620.0, al * 22.0, 7.0));
	float fw = fwidth(x * 240.0);
	st = mix(st, 0.5, smoothstep(0.3, 1.0, fw));
	fi = mix(fi, 0.5, smoothstep(0.12, 0.45, fw));
	fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
	vec3 c = mix(hair_dark_col, hair_col, 0.65 + 0.35 * smoothstep(0.15, 0.85, 0.6 * st + 0.4 * fi)) * (0.9 + 0.13 * lockn);
	float fl = mix(smoothstep(0.7, 0.88, n3(vec3(x * 300.0, al * 16.0, 11.0))), 0.1, smoothstep(0.3, 1.0, fw));
	return mix(c, mix(hair_col * 1.3, hair_light_col, 0.4), fl * 0.35);
}

// ---- the long hair: combed straight down (x across it in strand units, al down it)
vec3 fall_hair(float x0, float al, out float fine) {
	float x = x0 + 0.04 * (n3(vec3(al * 3.0, x0 * 1.5, 5.0)) - 0.5);
	float lockn = n3(vec3(x * 5.0, al * 1.2, 1.0));
	float st = n3(vec3(x * 60.0, al * 6.0, 4.0));
	float fi = n3(vec3(x * 150.0, al * 10.0, 7.0));
	float fw = fwidth(x * 60.0);
	st = mix(st, 0.5, smoothstep(0.3, 1.0, fw));
	fi = mix(fi, 0.5, smoothstep(0.12, 0.45, fw));
	fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
	vec3 c = mix(hair_dark_col, hair_col, 0.65 + 0.35 * smoothstep(0.15, 0.85, 0.6 * st + 0.4 * fi)) * (0.9 + 0.14 * lockn);
	float fl = mix(smoothstep(0.7, 0.88, n3(vec3(x * 80.0, al * 8.0, 11.0))), 0.1, smoothstep(0.3, 1.0, fw));
	return mix(c, mix(hair_col * 1.3, hair_light_col, 0.4), fl * 0.35);
}

// ---- the beard's colour: strands combed down toward its rounded end; the moustache's sweep out to each side
vec3 beard_hair(vec3 q, out float al, out float fine) {
	float ax = abs(q.x);
	float mo = smoothstep(MOUTH_Y - 0.006, MOUTH_Y + 0.0, q.y) * (1.0 - smoothstep(MOUTH_W + 0.012, MOUTH_W + 0.022, ax));
	float wid = max(0.03, 0.032 + (q.y + 0.165) * 0.75);
	float across = mix(q.x / wid, (q.y - MOUTH_Y) * 60.0 + ax * 8.0, mo);
	al = mix(q.y, ax, mo);
	float x = across + 0.015 * (n3(vec3(al * 50.0, across * 2.0, 3.0)) - 0.5);
	// bushy, not combed: the strand coordinate wanders in short curls (each little clump its own phase), so the hair
	// breaks into short, varied, slightly curly wisps instead of long regular streaks (those read as wood grain)
	float ph = n3(vec3(x * 9.0, al * 60.0, 21.0)) * 6.2832;
	x += 0.011 * sin(al * 700.0 + ph) * (1.0 - 0.6 * mo);
	float lockn = n3(vec3(x * 6.0, al * 40.0, 1.0));
	float st = n3(vec3(x * 55.0, al * 330.0, 4.0));
	float fi = n3(vec3(x * 130.0, al * 620.0, 7.0));
	float fw = max(fwidth(x * 55.0), fwidth(al * 330.0));
	st = mix(st, 0.5, smoothstep(0.3, 1.0, fw));
	fi = mix(fi, 0.5, smoothstep(0.12, 0.45, fw));
	fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
	// (low contrast: a soft, fuzzy mass with the wisps just showing in it)
	vec3 c = mix(beard_dark_col, beard_col, 0.74 + 0.26 * smoothstep(0.1, 0.9, 0.6 * st + 0.4 * fi)) * (0.9 + 0.12 * lockn);
	// lighter coppery flecks: short wisps of brighter copper here and there (a ginger beard's)
	float fl = smoothstep(0.76, 0.92, n3(vec3(x * 120.0, al * 450.0, 11.0)));
	fl = mix(fl, 0.08, smoothstep(0.3, 1.0, fw));
	vec3 copper = mix(beard_col * 1.35, hair_light_col, 0.45);
	return mix(c, copper, fl * 0.32);
}

// ---- the eyes: a level, pleased gaze; t -1 at the inner corner .. 1 the outer
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0086 * pw(k, 0.62) + 0.0006 * t - 0.0006; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0038 * pw(k, 0.9) + 0.0014 * t + 0.0009; }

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
		vec3 white = vec3(0.977, 0.992, 0.982) * (1.0 - 0.14 * smoothstep(0.4, 1.0, abs(t)));
		white = mix(white, white * vec3(0.72, 0.66, 0.64), smoothstep(-0.0065, 0.0, q.y - up));
		vec2 ic = vec2(0.0004 * side, 0.0009);
		vec2 iq = (q - ic) / vec2(0.0106, 0.011);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// molten amber: gold round the pupil, a darker rim, fine streaks
		vec3 iris = mix(eyes_col * 1.15, eyes_col * 0.72, smoothstep(-0.9, 0.9, iq.y) * 0.6);
		float streak = 0.5 + 0.5 * sin(ang * 29.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.82 + 0.3 * streak * smoothstep(0.3, 0.85, r);
		iris = mix(iris, hazel_col, (1.0 - smoothstep(0.3, 0.6, r)) * 0.7);
		iris = mix(iris, eyes_ring_col, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.02, 0.018, 0.016), 1.0 - smoothstep(0.27, 0.32, r));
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
	float lw = mix(0.0013, 0.0021, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.05, abs(q.x)));
	float low_line = band(q.y - lo + 0.0003, 0.0004) * smoothstep(-0.6, 0.3, t) * (1.0 - smoothstep(W * 0.9, W, abs(q.x))) * 0.45;
	float crease = band(q.y - up - 0.0038 + 0.0014 * t * t, 0.0005) * (1.0 - smoothstep(0.5, 0.95, abs(t + 0.05))) * 0.4;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.5 + 0.05, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.72, 0.6, 0.56), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// gentle contour: the sides of the face and the temples turn a little away
	c *= 1.0 - 0.035 * smoothstep(0.08, 0.115, ax) * smoothstep(0.02, -0.08, f.y);
	c *= 1.0 - 0.05 * smoothstep(0.078, 0.104, ax) * smoothstep(0.02, 0.06, f.y);
	vec3 glow = c * vec3(1.05, 1.04, 1.03);
	c = mix(c, glow, exp(-pw(f.x / 0.034, 2.0) - pw((f.y - 0.058) / 0.022, 2.0)) * 0.4);
	c = mix(c, glow, exp(-pw(f.x / 0.005, 2.0) - pw((f.y + 0.008) / 0.026, 2.0)) * 0.5);
	float cb = f.y + 0.008 - 0.22 * (ax - 0.062);
	c = mix(c, glow * 1.02, exp(-pw((ax - 0.07) / 0.024, 2.0) - pw(cb / 0.0085, 2.0)) * 0.5);
	c *= 1.0 - 0.035 * exp(-pw((ax - 0.074) / 0.022, 2.0) - pw((cb + 0.02) / 0.01, 2.0));
	// fair skin flushes: rosy cheeks over the beard's line, the nose's tip
	float bl = exp(-pw((ax - 0.054) / 0.024, 2.0) - pw((f.y + 0.014) / 0.018, 2.0));
	c = mix(c, blush_col, bl * 0.16);
	c = mix(c, blush_col, exp(-pw(f.x / 0.012, 2.0) - pw((f.y - NOSE_Y - 0.003) / 0.01, 2.0)) * 0.14);
	// freckles: thickest across his nose and the tops of his cheeks, a few on his brow and temples
	float fd = 0.12 + 0.5 * exp(-pw(f.x / 0.06, 2.0) - pw((f.y + 0.01) / 0.03, 2.0)) + 0.18 * exp(-pw((f.y - 0.05) / 0.035, 2.0));
	c = mix(c, freckle_col, freckles(p, clamp(fd, 0.0, 0.8)) * 0.55);
	// the nose: a shade under its tip, the nostrils, the soft creases round its wings
	c *= 1.0 - 0.06 * exp(-pw(f.x / 0.0095, 2.0) - pw((f.y - NOSE_Y + 0.0104) / 0.0026, 2.0));
	c = mix(c, c * vec3(1.16, 1.05, 1.0), exp(-pw(f.x / 0.009, 2.0) - pw((f.y - NOSE_Y + 0.0055) / 0.0045, 2.0)) * 0.5);
	vec2 nq = vec2(ax, f.y) - vec2(0.0085, NOSE_Y - 0.0074);
	nq = vec2(nq.x * 0.94 + nq.y * 0.34, -nq.x * 0.34 + nq.y * 0.94);
	float nd = length(nq / vec2(0.0037, 0.0016)) - 1.0;
	c = mix(c, c * vec3(0.55, 0.43, 0.42), inside(nd) * 0.5);
	c *= 1.0 - 0.14 * exp(-pw(max(nd, 0.0) / 0.5, 2.0)) * (1.0 - inside(nd));
	float wing = length((vec2(ax, f.y) - vec2(0.0138, NOSE_Y - 0.003)) / vec2(0.0068, 0.006));
	c *= 1.0 - 0.12 * exp(-pw((wing - 1.05) / 0.16, 2.0)) * smoothstep(0.015, 0.019, ax) * smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.004, f.y);
	// the lids
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.008, 0.0, ly) * step(0.0, ly) * smoothstep(1.25, 0.6, abs(q.x / EYE_W - 0.1));
	c = mix(c, lids_col, shadow * 0.4);
	c *= 1.0 - 0.07 * exp(-pw((ax - EYE.x + 0.017) / 0.007, 2.0) - pw((f.y - EYE.y - 0.004) / 0.007, 2.0));
	// the faint crinkles at the eyes' outer corners
	vec2 o = vec2(EYE_W + 0.0026, 0.0014);
	float crk = 0.0;
	crk = max(crk, exp(-pw(seg_d(q, o + vec2(0.0006, 0.0012), o + vec2(0.0072, 0.0034)) / 0.0006, 2.0)) * 0.6);
	crk = max(crk, exp(-pw(seg_d(q, o + vec2(0.0009, -0.0004), o + vec2(0.0084, -0.0012)) / 0.00065, 2.0)));
	crk = max(crk, exp(-pw(seg_d(q, o + vec2(0.0004, -0.0022), o + vec2(0.0066, -0.0054)) / 0.0006, 2.0)) * 0.6);
	c = mix(c, c * vec3(0.82, 0.74, 0.72), crk * 0.35);
	// brows: straight, natural and fairly full, ginger like his hair; drawn as fine hairs, a clean gap between them
	vec2 bq = vec2(ax - EYE.x + 0.0012, f.y - EYE.y - 0.0222);
	float bt = bq.x / 0.03;
	float arch = 0.0012 * exp(-pw((bt - 0.3) / 0.7, 2.0)) + 0.0006 * bt - 0.0016 * smoothstep(0.6, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0066, 0.0034, smoothstep(-0.1, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.1, -0.6, bt));
	float ang = mix(1.15, -0.04, smoothstep(-0.95, -0.35, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5000.0 + 2.4 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.6, 2.0, fwidth(hs));
	hairs = mix(hairs, 0.55, far_b);
	float edge = abs(by) / bw + 0.4 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.06, edge)) * smoothstep(-1.1, -0.8, bt + 0.12 * (hairs - 0.5)) * (1.0 - smoothstep(0.98, 1.14, bt + 0.1 * (hairs - 0.5)));
	brow *= (0.7 + 0.3 * hairs) * mix(0.8, 1.0, smoothstep(-1.0, -0.45, bt));
	vec3 bc = mix(brows_col * 0.78, brows_col * 1.12, hairs);
	c *= 1.0 - 0.1 * (1.0 - smoothstep(0.5, 1.5, abs(by + bw * 0.95) / bw)) * smoothstep(-1.0, -0.7, bt) * (1.0 - smoothstep(1.0, 1.2, bt));
	c = mix(c, bc, clamp(brow, 0.0, 1.0) * 0.95);
	// the eyes
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5 && wet > 0.5) { rough = 0.18; spec = 0.3; }
	// the mouth: closed, the lips meeting along mline
	float ml = mline(f.x);
	float yu = lip_top(f.x);
	float yl = lip_bot(f.x);
	float am = abs(f.x / MOUTH_W);
	float in_m = 1.0 - smoothstep(0.96, 1.04, am);
	float up_l = soft_in(f.y - yu, 0.0003) * inside(ml - f.y) * in_m;
	float lo_l = soft_in(yl - f.y, 0.0005) * inside(f.y - ml) * in_m;
	vec3 lu = lips_col * (0.88 + 0.1 * smoothstep(ml, yu, f.y));
	c = mix(c, lu, up_l * 0.85);
	vec3 ll = mix(lips_low_col, lips_col, smoothstep(ml - 0.002, ml, f.y) * 0.5);
	ll = mix(ll, ll * 1.15, exp(-pw((f.x + 0.002) / 0.009, 2.0) - pw((f.y - (ml + yl) * 0.5 + 0.0006) / 0.0018, 2.0)) * 0.5);
	c = mix(c, ll, lo_l * 0.85);
	if (lo_l > 0.4 || up_l > 0.4) { rough = 0.36; spec = 0.42; }
	c = mix(c, mouth_col, band(f.y - ml, 0.00032 + 0.0002 * am) * in_m * (0.55 + 0.3 * am));
	float cy = mline(MOUTH_W);
	vec2 cq = vec2(ax - MOUTH_W - 0.0002, f.y - cy);
	c = mix(c, mouth_col, exp(-pw(cq.x / 0.0014, 2.0) - pw(cq.y / 0.0011, 2.0)) * 0.5);
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - lip_bot(0.0) + 0.0035) / 0.0025, 2.0));
	spec = mix(spec, 0.5, exp(-pw((ax - 0.068) / 0.02, 2.0) - pw((f.y + 0.004) / 0.012, 2.0)) * 0.4);
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.52;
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
	float edge_k = 1.0;     // (the beard's thin edge: no bright outline round it)
	if (part < 0.5) {
		// the skin's own place (the face's grid carries it from before the beard pushed it out: UV and UV2.x)
		vec3 sp = uv2v.y > 1.5 ? DC + vec3(UV, uv2v.x) : rp;
		q = sp - DC;
		c = skin_base(sp);
		if (!neck && q.y > -0.18 && q.z > 0.02 && abs(q.x) < 0.14) {
			c = face(c, sp, rough, spec);
		}
		vec3 eq = vec3(abs(sp.x), sp.y, sp.z) - EAR;
		if (abs(sp.x) > 0.09) {
			float ear = exp(-dot(eq.yz / vec2(0.036, 0.024), eq.yz / vec2(0.036, 0.024)));
			c = mix(c, blush_col, ear * 0.26);
			c = mix(c, freckle_col, freckles(sp, 0.22) * 0.4 * ear);
			c *= 1.0 - 0.2 * exp(-dot(eq.yz / vec2(0.014, 0.009), eq.yz / vec2(0.014, 0.009))) * smoothstep(0.11, 0.116, abs(sp.x));
		}
		if (neck) {
			c = mix(c, freckle_col, freckles(sp, 0.1) * 0.3);
		}
		if (!neck && uv2v.y > 1.5 && q.y < 0.05 && q.z > -0.09) {
			// the beard: the skin itself pushed out, its hair growing in as stubble getting denser over the top
			// centimetre or so (a softly wandering edge), crisp only round the lips and under the jaw
			vec3 bm = beard_mask(q);
			float fw = clamp(bm.z * 0.5, 0.0035, 0.012);
			float wander = 0.008 * (n3(sp * 70.0) - 0.5) + 0.003 * (n3(sp * 300.0) - 0.5);
			float dens = smoothstep(0.0, fw, bm.x + wander * fw / 0.012) * smoothstep(-0.0004, 0.0008, bm.y);
			if (dens > 0.0) {
				float al;
				float fine;
				vec3 bc = beard_hair(q, al, fine);
				float sn = n3(sp * vec3(2600.0, 1500.0, 2600.0));
				float speck = smoothstep(1.0 - dens - 0.1, 1.0 - dens + 0.1, sn);
				speck = mix(speck, dens, smoothstep(0.4, 1.2, length(fwidth(sp)) * 2600.0));
				bc = mix(beard_dark_col * 1.1, bc, smoothstep(0.25, 0.9, dens));
				c = mix(c, c * vec3(0.95, 0.92, 0.92), smoothstep(0.0, 0.5, dens));
				float ax = abs(q.x);
				// the moustache's lower edge, hanging over his mouth: its underside in shade
				float mo_e = smoothstep(-0.0015, 0.0005, q.y - mline(q.x)) * (1.0 - smoothstep(0.0, 0.011, q.y - mline(q.x))) * (1.0 - smoothstep(MOUTH_W + 0.006, MOUTH_W + 0.02, ax));
				bc *= 1.0 - 0.5 * mo_e * mo_e;
				float locks = n3(vec3(q.x * 520.0, q.y * 70.0, 3.0)) * 0.7 + n3(vec3(q.x * 1300.0, q.y * 140.0, 9.0)) * 0.3;
				bc *= 1.0 - 0.4 * mo_e * (1.0 - smoothstep(0.3, 0.65, locks));
				// the hollows between the clumps, and the underside toward his neck, a little darker
				bc *= 0.88 + 0.12 * smoothstep(0.3, 0.7, fine);
				bc *= mix(0.9, 1.0, smoothstep(0.06, 0.12, q.z));
				// toward its outline it goes soft and a little lighter (light caught in loose fuzz), not a hard shell edge
				bc = mix(bc, mix(beard_col * 1.3, hair_light_col, 0.35), fuzz * 0.35 * dens);
				hair_c = bc;
				hair_a = speck * (0.55 + 0.45 * dens);
				edge_k = dens * dens;
				vec3 tn = strand_dir(VERTEX, nv, al);
				// (a broad, broken sheen: a tight one drew long combed highlights down it)
				shine = (kk(tn, nv, vv, lv, -0.05, 24.0) * 0.6 + kk(tn, nv, vv, lv, 0.08, 8.0) * 0.4) * (0.5 + 0.7 * fine) * dens * (1.0 - 0.7 * mo_e) * 0.6;
			}
		}
		if (!neck) {
			// the hair on the scalp above the line (the shell over it is hair all through), down into the sideburns
			float az = at2(abs(q.x), q.z);
			float dl = q.y - hl_tab(az) + 0.0008 * (n3(sp * 2600.0) - 0.5);
			float hl = smoothstep(-0.0012, 0.0012, dl);
			if (hl > 0.0 && q.y > -0.15) {
				float al;
				float fine;
				vec3 sc = ginger(q, al, fine);
				float sa = hl * mix(0.55 + 0.45 * n3(sp * 1800.0), 1.0, smoothstep(0.0, 0.006, dl));
				hair_c = mix(hair_c, sc, sa);
				hair_a = max(hair_a, sa);
				edge_k = max(edge_k, sa);
			}
		}
	} else if (part < 1.5) {
		float al;
		float fine;
		hair_c = ginger(q, al, fine);
		hair_a = 1.0;
		vec3 tn = strand_dir(VERTEX, nv, al);
		shine = (kk(tn, nv, vv, lv, -0.05, 90.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 16.0) * 0.3) * (0.7 + 0.5 * fine);
	} else if (part < 2.5) {
		// the long hair: across it in strand units (front and back faces alike), down it
		float fine;
		float ac = UV.x < 0.5 ? UV.x * 2.0 : 2.0 - UV.x * 2.0;
		hair_c = fall_hair(ac * 3.2, UV.y, fine);
		hair_c *= 1.0 - 0.12 * smoothstep(0.85, 1.0, UV.y);
		// its eight locks (the mesh's _lock): each its own tone, shade deep in the partings between them, strand clumps
		// within a lock (faded where they would shimmer), the sheen broken at every lock
		float lt = ac * 8.17;
		float lc = 1.0 - abs(2.0 * fract(lt) - 1.0);
		float lh = fract(floor(lt) * 0.618034 + 0.31);
		float cl = n3(vec3(ac * 26.0, UV.y * 2.2, 9.0));
		cl = mix(cl, 0.5, smoothstep(0.25, 0.8, fwidth(ac * 26.0)));
		hair_c *= (0.7 + 0.3 * smoothstep(0.0, 0.5, lc)) * (0.92 + 0.16 * lh) * (0.86 + 0.26 * cl);
		vec3 tn = strand_dir(VERTEX, nv, ac);
		float sh = (lh - 0.5) * 0.14;
		shine = (kk(tn, nv, vv, lv, -0.05 + sh, 80.0) * 0.7 + kk(tn, nv, vv, lv, 0.08 + sh, 14.0) * 0.3) * (0.7 + 0.5 * fine);
		shine *= 1.6 * (0.55 + 0.45 * smoothstep(0.1, 0.6, lc));
		hair_a = 1.0;
	} else {
		// the glasses' frames: glossy black acetate, a soft highlight along their edges
		float fr = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.0);
		c = mix(frame_col, frame_hi_col, fr * 0.6);
		rough = 0.22;
		spec = 0.55;
		rim = 0.15;
		back = vec3(0.0);
	}
	if (hair_a > 0.0) {
		vec3 hc = hair_c + hair_light_col * (shine * 0.2 + fuzz * 0.08 * edge_k);
		c = mix(c, min(hc, vec3(0.95)), hair_a);
		rough = mix(rough, 0.55, hair_a);
		spec = mix(spec, 0.2, hair_a);
		rim = mix(rim, 0.35 * edge_k, hair_a);
		back = mix(back, hair_col * 0.3, hair_a);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
