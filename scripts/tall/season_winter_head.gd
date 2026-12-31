# Winter's head (the angel SeasonWinter, season_winter.gd: Winter of the Four Seasons). Rebuilt Dec 13 to a picture from
# the owner-only set's owner on the men's faces (the skull and face from man_face.gd, MF: Mother Nature's head structure
# with a squared, manly jaw); aged in v0.15 (Dec 17, her note and picture: a handsome, distinguished man in his sixties,
# shoulder-length kempt hair, wavy and flowing; Ted: a short white beard and moustache as in the picture, no circlet;
# nothing made more attractive). An ORIGINAL face, no one's likeness:
#   - cool pale skin, no makeup (natural lips, no blush, no liner); his years painted on it: lines across the forehead,
#     a crease between the brows, fine lines at the eyes' outer corners, soft folds under them and down from the nose;
#   - glowing ice-blue eyes (the Storm Seraph's iris: an electric ring round the pupil, a dark limbal ring, a soft glow
#     from within), straight silver brows, low and level, a little stern;
#   - a closed, level mouth under a short, neat white moustache joined round it to a short white beard over the cheeks,
#     jaw and chin (the skin itself pushed out where it grows: beard_sd / beard_th, the same mask in SHADER);
#   - slightly pointed ears showing through the hair at the sides;
#   - silver-white hair: ONE smooth shell over the skull swept back off the forehead (strands and sheen in the shader),
#     the rest falling from it to his shoulders as ONE smooth shell (_fall_mesh) in soft waves, kept clear of his
#     shoulders and back. (Until v0.15 long to the middle of his back, with two thin braids in front and a slim silver
#     circlet across his forehead.)
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag. The head is on the head
# bone; the hair falling from it hands over from the head to the chest down his neck.
#
#   add(sk, role, palette)   the head, ears, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull()                   head and hair points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
#   surface(dir)             the skin's surface point the way `dir` points from HEAD_C (model space)
#   material(palette)        its shader (one for skin, hair and beard)
# Clearances the outfit must leave (season_winter.gd): the hair hangs FALL_CLEAR (7 cm) out from the bare torso behind
# his shoulders, down to about y 1.83.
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
	"skin": "#e6c9b6",
	"hair": "#d4d6d9", "hair_dark": "#7d8088", "hair_light": "#f4f4f2",
	"beard": "#f2f2ef", "beard_dark": "#c2c2bf",
	"eyes": "#4a90da", "eyes_ring": "#13305e", "eyes_light": "#9fe4ff", "eye_glow": "#58b8ff",
	"brows": "#b8b8b6", "lashes": "#4c4955", "lids": "#c9b0ae",
	"lips": "#c99a92", "lips_low": "#d1a59c", "mouth": "#6a3a37",
}

const P_SKIN := 0.0
const P_HAIR := 1.0
const P_FALL := 2.0      # the hair falling to his shoulders, model space

# Where the face's features are (from HEAD_C): MF's.
const EYE := MF.EYE
const EYE_W := 0.0236
const NOSE_Y := MF.NOSE_Y
const MOUTH_Y := -0.0722       # the closed mouth's line at its middle
const MOUTH_W := 0.0285
const GRIN := 0.0004           # (level: barely any lift at the corners)
const CHIN_Y := MF.CHIN_Y
const EAR := MF.EAR

const FALL_CLEAR := 0.07

# The hairline by the angle round the head (0 the front, PI the back), ONE smooth curve through every row (K.curve; the
# shader's hl_tab is the same Hermite sum): a young man's full line across the forehead, down in front of the ears to
# short sideburns, up over the ears (their tips show), low at the nape.
const HAIRLINE := [[0.0, 0.084], [0.25, 0.085], [0.45, 0.087], [0.6, 0.085], [0.75, 0.077], [0.9, 0.058], [1.05, 0.03],
		[1.2, 0.0], [1.35, -0.014], [1.5, -0.01], [1.6, 0.014], [1.72, 0.04], [1.85, 0.04], [2.0, 0.008], [2.3, -0.04],
		[2.7, -0.07], [3.1416, -0.076]]

# Model-space rest points.
const ANCHORS := {
	"ear_l": Vector3(0.119, 2.058, -0.01), "ear_r": Vector3(-0.119, 2.058, -0.01),
	"brow": Vector3(0.0, 2.13, 0.168), "chin": Vector3(0.0, 1.966, 0.164),
	"crown": Vector3(0.0, 2.3, 0.0), "nape": Vector3(0.0, 1.98, -0.11),
}

const FACE := {"eye": EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": MOUTH_W, "jaw": 0.02}

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	K.put(sk, "Winter_Skin", _skin_mesh(), one)
	K.put(sk, "Winter_Hair", _hair_mesh(), one)
	K.put(sk, "Winter_Fall", _fall_mesh(), one)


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
	var p := MF.surface(d, FACE)
	# (the skin's lowest rows stop inside the figure's neck instead of running on down it)
	var nz := p.z + DC.z - M.neck_zc(p.y + DC.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	if d.z > 0.0:
		p.z += _mouth_z(p) * smoothstep(0.25, 0.75, d.z)
	return p + p.normalized() * beard_th(p)


# ---------------- the beard (v0.15; the same mask is in SHADER's beard_sd) ----------------
# A short, neat beard and moustache (the Griefer's, theo_demon_head.gd, kept shorter and tidier): over the cheeks from
# beside the mouth, along the jaw up into short sideburns in front of the ears, the moustache over the upper lip joined
# round the mouth to the chin, the lips kept clear, a neat line under the jaw.
static func strap_top(az: float) -> float:
	return -0.08 + 0.012 * smoothstep(0.3, 0.8, az) + 0.01 * smoothstep(0.8, 1.15, az) + 0.03 * smoothstep(1.15, 1.4, az)


# Signed distance (roughly, metres of face) inside the beard: > 0 where it grows.
static func beard_sd(q: Vector3) -> float:
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(ax, q.z)
	var sd := strap_top(az) - y
	var mtop := minf(NOSE_Y - 0.0115, lip_top(q.x) + 0.0095)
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


# How far the beard stands off the skin there (0 outside it): short and even, a touch fuller on the chin, thinner over
# the lip and up the sideburns.
static func beard_th(q: Vector3) -> float:
	var sd := beard_sd(q)
	if sd <= 0.0:
		return 0.0
	var ax := absf(q.x)
	var az := atan2(ax, q.z)
	var th := 0.0028 + 0.0034 * g2(q.x, q.y - CHIN_Y + 0.002, 0.026, 0.03)
	th -= 0.0009 * smoothstep(-0.05, 0.0, q.y)
	th -= 0.0006 * smoothstep(MOUTH_Y - 0.006, MOUTH_Y + 0.004, q.y) * (1.0 - smoothstep(0.036, 0.05, ax))
	var clump := K.noise2(az * 16.0 + (1.7 if q.x < 0.0 else 0.0), q.y * 110.0) - 0.5
	th *= 1.0 + 0.15 * clump
	return maxf(th, 0.001) * smoothstep(0.0, 0.003, sd)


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

# The shell over the scalp: under the skin below HAIRLINE, crossing it just under that line, then lying smooth over the
# skull (long straight hair swept back: a little lift off the forehead, fuller over the top and the back).
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_fast(d)
	var az := atan2(absf(p.x), p.z)
	var line := K.curve(HAIRLINE, az)
	var mm := smoothstep(line - 0.003, line + 0.0035, p.y)
	var side_v := 0.005 + 0.003 * smoothstep(line, line + 0.05, p.y)
	var top_v := 0.0075 + 0.006 * smoothstep(-0.5, 0.75, d.z) + 0.003 * smoothstep(0.6, 0.95, d.y)
	var tw := maxf(smoothstep(0.35, 0.7, d.y), smoothstep(0.95, 0.55, az))
	var vol := lerpf(side_v, top_v, tw)
	vol += 0.004 * smoothstep(-0.2, -0.7, d.z) * smoothstep(-0.6, 0.1, d.y)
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
	var lat := 22
	var lon := 72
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


# ---------------- the hair falling to his shoulders ----------------

# Head to chest by height: the long hair hangs from the head and lies on the back and the chest.
static func _fall_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.93, 2.06, p.y)
	if h > 0.999:
		return {"head": 1.0}
	var s := (1.0 - h) * smoothstep(1.66, 1.5, p.y) * 0.5
	return {"head": h, "chest": (1.0 - h) - s, "spine": s}


# Keep a point at least `clr` out from his bare torso (shoulders, back, chest) and clear of his neck.
static func _clear(p: Vector3, clr: float) -> Vector3:
	if p.y < 2.07 and p.y > 1.84:
		var zc := M.neck_zc(p.y)
		var v := Vector2(p.x, (p.z - zc) / 1.05)
		var want := K.curve(M.NECK, minf(p.y, 2.04)) + 0.012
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
	# The hair falling to his shoulders: ONE smooth shell. Its top edge lies sunk just under the hair over his head, high on the
	# back of the skull and down behind the ears, and rises out of it within 2 cm; below the fullest of the back of his
	# head it hangs (it never curls back in under the skull), falls clear of his neck and shoulders and on down his back,
	# a little fuller there, ending on a soft U with gentle points. Front and back faces joined round its edges; SHADER
	# combs it straight down.
	b.group()
	b.paint(Color(0.5, 0, 0, 1), P_FALL)
	var nu := 49
	var nv := 30
	var cols := []
	for ju in nu:
		var u := lerpf(-1.0, 1.0, float(ju) / (nu - 1))
		var lk := _lock(u)
		var c: float = lk[1]
		var ytop := DC.y + lerpf(0.07, 0.008, u * u)
		# the ends, at his shoulders (v0.15; were down his back): each lock to its own length, a soft point, the
		# partings between them lifted
		var yend := 1.835 + 0.03 * u * u + 0.4 * float(lk[2]) - 0.02 * pow(c, 0.8)
		var col := []
		for iv in nv:
			var v := float(iv) / (nv - 1)
			var y := ytop - (ytop - yend) * pow(v, 1.2)
			# toward the ends each lock gathers in on itself (the gaps between them open)
			var ue := lerpf(u, float(lk[0]), 0.32 * smoothstep(0.62, 1.0, v))
			var a := ue * lerpf(1.3, 0.78, smoothstep(DC.y - 0.03, 1.9, y))
			var az := PI - a
			var dh := Vector3(sin(az), 0.0, cos(az))
			var tuck := smoothstep(0.0, 0.02, ytop - y) * lerpf(smoothstep(1.0, 0.85, absf(u)), 1.0, smoothstep(2.05, 1.98, y))
			# (soft waves as it falls, each lock its own phase: kempt, flowing)
			var out := lerpf(-0.005, 0.0025, tuck) + 0.006 * smoothstep(2.04, 1.9, y) \
					+ 0.007 * smoothstep(2.02, 1.95, y) * (0.5 + 0.5 * sin(v * 17.0 + u * 5.0))
			var p: Vector3
			if y > DC.y - 0.06:
				p = _cap_at(y, az) + dh * out
			else:
				p = Vector3(dh.x * 0.1, y, DC.z + dh.z * 0.1)
			col.append(p)
		# the drape: walking down, never in under the fullest above by more than a gentle taper; then clear of his
		# neck, shoulders and back
		var best := -INF
		var best_y := 0.0
		for iv in nv:
			var p: Vector3 = col[iv]
			var rh := Vector2(p.x, p.z - DC.z)
			var dirh := rh.normalized()
			var r := rh.length()
			if r > best:
				best = r
				best_y = p.y
			var want := best - 0.12 * (best_y - p.y)
			if r < want:
				p = Vector3(dirh.x * want, p.y, DC.z + dirh.y * want)
			col[iv] = _clear(p, FALL_CLEAR * smoothstep(2.03, 1.95, p.y) + 0.012)
		# (the clearance switches on by height and leaves kinks: smoothed along, the ends kept, then cleared again)
		_smooth_path(col, 3)
		for iv in nv:
			col[iv] = _clear(col[iv], FALL_CLEAR * smoothstep(2.03, 1.95, (col[iv] as Vector3).y) + 0.012)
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
			p += rad * (0.0022 * c - 0.0018 * (1.0 - c) * smoothstep(0.35, 1.0, v)) * smoothstep(0.08, 0.3, v)
			# the waves: each lock swinging a little side to side as it falls
			var tang := Vector3(-rad.z, 0.0, rad.x)
			p += tang * 0.0045 * sin(v * 11.0 + float(ju) * 0.7) * smoothstep(0.15, 0.45, v)
			var edge := 0.3 + 0.7 * sqrt(clampf(1.0 - u * u, 0.0, 1.0))
			var th := lerpf(0.003, 0.014, smoothstep(2.06, 1.9, p.y)) * (1.0 - 0.85 * smoothstep(0.75, 1.0, v)) * edge
			th *= lerpf(1.0, 0.3 + 0.7 * c, smoothstep(0.55, 1.0, v))
			outer.append(p)
			inner.append(p - rad * th)
		inner.reverse()
		rings.append(outer + inner)
	b.tube(rings, false)
	_cache["fall"] = b.commit()
	return _cache["fall"]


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
	var phs := _spread(76, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 76:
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
	# skin in SHADER)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	M.neck(b, 2.04, 21, 48)
	_cache["skin"] = M.true_normals(b, b.commit())
	return _cache["skin"]


# An ear: turned out and a little forward, a rolled rim, a soft bowl, a lobe; its top drawn up and back to a slight point
# (it shows through the hair).
static func _ear(b, s: float) -> void:
	var c := DC + EAR * Vector3(s, 1, 1)
	var out := Vector3(s, 0.0, 0.3).normalized()
	var up := Vector3(0.0, 1.0, -0.3).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 10, 12, func(d: Vector3) -> Vector3:
		var u := d.x * s
		var v := d.y
		var w := d.z
		var lobe := lerpf(0.78, 1.0, smoothstep(-0.9, 0.1, v))
		var tip := smoothstep(0.25, 1.0, v)
		var rr := v * v + w * w
		var bowl := 0.0056 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0013 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		return out * ((u * 0.012 - bowl + rim + 0.003) * (1.0 - 0.35 * tip * tip)) + up * (v * 0.031 * (1.0 + 0.42 * tip * tip)) \
				+ fwd * (w * 0.0178 * lobe * (1.0 - 0.55 * tip * tip) - 0.006 * tip * tip * tip))


# ---------------- the material ----------------

static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	return K.material("season_winter_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 eyes_light_col; uniform vec3 eye_glow_col;
uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 mouth_col;
uniform vec3 beard_col; uniform vec3 beard_dark_col;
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

// ---- the beard (v0.15): its mask (beard_sd in the script) and its hair
float strap_top(float az) {
	return -0.08 + 0.012 * smoothstep(0.3, 0.8, az) + 0.01 * smoothstep(0.8, 1.15, az) + 0.03 * smoothstep(1.15, 1.4, az);
}
float beard_sd(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	float sd = strap_top(az) - y;
	float mtop = min(NOSE_Y - 0.0115, lip_top(q.x) + 0.0095);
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
// short, soft white hair in small tufts, a little greyer deep in; ragged at its edge
vec4 beard(vec3 p, vec3 q) {
	float bsd = beard_sd(q);
	float az = at2(abs(q.x), q.z);
	float rag = 0.004 * (n3(vec3(az * 34.0, q.y * 110.0, 3.0)) - 0.5) + 0.0024 * (n3(p * 1300.0) - 0.5);
	float cov = smoothstep(-0.0008, 0.0008, bsd + rag * 0.45);
	if (cov <= 0.0) { return vec4(0.0); }
	float far_b = smoothstep(0.3, 1.0, length(fwidth(p)) * 700.0);
	float tuft = n3(vec3(az * 14.0, q.y * 140.0, 5.0)) * 0.6 + n3(p * 420.0) * 0.4;
	tuft = mix(tuft, 0.5, far_b);
	float fine = n3(vec3(p.x * 1400.0, p.y * 700.0, p.z * 1400.0));
	fine = mix(fine, 0.5, smoothstep(0.3, 1.0, length(fwidth(p)) * 1400.0));
	vec3 col = mix(beard_dark_col, beard_col, 0.62 + 0.38 * fine) * (0.9 + 0.14 * tuft);
	col = mix(col, col * 0.85, exp(-pw(q.x / 0.012, 2.0) - pw((q.y - CHIN_Y - 0.026) / 0.018, 2.0)) * 0.5);
	return vec4(col, cov * (0.75 + 0.25 * smoothstep(0.0, 0.004, bsd)));
}

vec3 skin_base(vec3 p) { return skin_col * (0.975 + 0.04 * n3(p * 140.0)); }

// ---- white-silver hair over his head: swept back, strands running front to back. Soft streaks of smooth noise stretched
// along the strands (never hashed bands: those read as wood grain), faded to their average where they would shimmer.
vec3 silver(vec3 q, out float al, out float fine) {
	float yb = q.y + 0.06;
	float sa = at2(q.x, yb);
	al = at2(length(vec2(q.x, yb)), q.z);
	float x = sa + 0.02 * (n3(vec3(al * 5.0, sa * 2.0, 2.0)) - 0.5);
	float lockn = n3(vec3(x * 24.0, al * 1.6, 1.0));
	float st = n3(vec3(x * 240.0, al * 5.0, 4.0));
	float fi = n3(vec3(x * 620.0, al * 9.0, 7.0));
	float fw = fwidth(x * 240.0);
	st = mix(st, 0.5, smoothstep(0.3, 1.0, fw));
	fi = mix(fi, 0.5, smoothstep(0.12, 0.45, fw));
	fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
	return mix(hair_dark_col, hair_col, 0.55 + 0.45 * smoothstep(0.15, 0.85, 0.6 * st + 0.4 * fi)) * (0.88 + 0.16 * lockn);
}

// ---- the long hair: combed straight down (x across it in strand units, al down it)
vec3 fall_hair(float x0, float al, out float fine) {
	float x = x0 + 0.04 * (n3(vec3(al * 3.0, x0 * 1.5, 5.0)) - 0.5);
	float lockn = n3(vec3(x * 5.0, al * 1.2, 1.0));
	float st = n3(vec3(x * 60.0, al * 2.5, 4.0));
	float fi = n3(vec3(x * 150.0, al * 4.0, 7.0));
	float fw = fwidth(x * 60.0);
	st = mix(st, 0.5, smoothstep(0.3, 1.0, fw));
	fi = mix(fi, 0.5, smoothstep(0.12, 0.45, fw));
	fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
	return mix(hair_dark_col, hair_col, 0.55 + 0.45 * smoothstep(0.15, 0.85, 0.6 * st + 0.4 * fi)) * (0.86 + 0.18 * lockn);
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
	vec2 bq = vec2(ax - EYE.x + 0.0015, f.y - EYE.y - 0.0196);
	float bt = bq.x / 0.029;
	float arch = 0.0006 * exp(-pw((bt - 0.3) / 0.7, 2.0)) - 0.0012 * smoothstep(0.6, 1.1, bt) + 0.0012 * bt;
	float by = bq.y - arch;
	float bw = mix(0.0056, 0.0022, smoothstep(-0.1, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.1, -0.55, bt));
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
			vec4 bd = beard(rp, q);
			if (bd.a > 0.0) {
				c = mix(c, bd.rgb, bd.a);
				rough = mix(rough, 0.72, bd.a);
				spec = mix(spec, 0.2, bd.a);
				rim = mix(rim, 0.35, bd.a);
			}
		}
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (abs(rp.x) > 0.09) {
			c *= 1.0 - 0.18 * exp(-dot(eq.yz / vec2(0.014, 0.009), eq.yz / vec2(0.014, 0.009))) * smoothstep(0.105, 0.112, abs(rp.x));
		}
		if (!neck) {
			// the hair on the scalp above the line (the shell over it is hair all through)
			float az = at2(abs(q.x), q.z);
			float dl = q.y - hl_tab(az) + 0.0008 * (n3(rp * 2600.0) - 0.5);
			float hl = smoothstep(-0.0012, 0.0012, dl);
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
		vec3 tn = strand_dir(VERTEX, nv, al);
		shine = (kk(tn, nv, vv, lv, -0.05, 90.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 16.0) * 0.3) * (0.7 + 0.5 * fine);
	} else if (part < 2.5) {
		float fine;
		{
			// the long hair: across it in strand units (front and back faces alike), down it
			float ac = UV.x < 0.5 ? UV.x * 2.0 : 2.0 - UV.x * 2.0;
			hair_c = fall_hair(ac * 3.2, UV.y, fine);
			// (its edge and its ends a little darker, deeper in)
			hair_c *= 1.0 - 0.12 * smoothstep(0.85, 1.0, UV.y);
			// its eight locks (the mesh's _lock): each its own tone, shade deep in the partings between them, strand
			// clumps within a lock (faded where they would shimmer), the sheen broken at every lock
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
		}
		hair_a = 1.0;
	}
	if (hair_a > 0.0) {
		vec3 hc = hair_c + hair_light_col * (shine * 0.22 + fuzz * 0.1);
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
