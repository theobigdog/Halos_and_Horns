# The Night-shift Guardian's head (night_guardian.gd; Dec 22, rebuilt from scratch): a guardian angel who has been up all
# night, sleepy, amiable, good-looking. An ORIGINAL face, no one's likeness. The skull, jaw, ears, neck and the closed
# half-smile's shape are Summer's (season_summer_head.gd on man_face.gd, MF), unchanged: no warp of his own on the jaw.
# His own layer on top:
#   - paint: heavy upper lids half lowered, his right lower than his left, soft warm bags under the eyes, his left brow
#     up, a lazy crooked smile, a light even stubble; the nose shaded as Rowan's (rowan_head.gd: no dark under its tip);
#   - bed-hair: ONE shell following the skull (_shell_p), combed round a whorl at the back of his crown into broad soft
#     clumps, the strands in SHADER on the same coordinate (`comb`); out of it grow broad tapered locks (LOCKS): up and
#     over to his right, flat on his left where he slept on it, a loose fringe, tousled down the back.
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#   add(sk, role, palette) / hull() / surface(dir) / material(palette): as the other heads'.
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
	"skin": "#efcbae",
	"hair": "#6e4a2e", "hair_dark": "#452c1b", "hair_light": "#b98d5e", "hair_tip": "#8a6240",
	"eyes": "#8a7a48", "eyes_ring": "#3a3c22",
	"brows": "#4a3020", "lashes": "#2a1c14", "lids": "#d8a688",
	"lips": "#d29c88", "lips_low": "#dcaa97", "blush": "#ec9880",
	"mouth": "#6a2c22", "bags": "#c98a6c", "stubble": "#5a4636",
}

const P_SKIN := 0.0
const P_HAIR := 1.0
const P_LOCK := 3.0           # a lock: UV (across, along, both in the shell's comb units), COLOR.r 0 root .. 1 tip, .g shade, .b tone

# Where the face's features are (from HEAD_C).
const EYE := MF.EYE
const EYE_W := 0.0238
const NOSE_Y := MF.NOSE_Y
const MOUTH_Y := -0.0715      # the closed mouth's line at its middle
const MOUTH_W := 0.0315
const GRIN_L := 0.0066        # his left corner drawn up by this
const GRIN_R := 0.0006        # his right, barely
const CHIN_Y := MF.CHIN_Y
const EAR := MF.EAR

# Model-space rest points.
const ANCHORS := {
	"ear_l": Vector3(0.119, 2.058, -0.01), "ear_r": Vector3(-0.119, 2.058, -0.01),
	"brow": Vector3(0.0, 2.13, 0.172), "chin": Vector3(0.0, 1.969, 0.164),
	"crown": Vector3(0.0, 2.29, 0.0), "nape": Vector3(0.0, 2.0, -0.075),
}

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + his left, +-PI the back), one
# smooth curve (K.curve; the shader's `hairline` is the same sum): a soft rounded line across the forehead, easing down
# over the temples into short sideburns, up round the ears, and down over the nape. Rows past +-PI keep
# it smooth across the back.
const HAIRLINE := [[-3.68, -0.066], [-3.1416, -0.076], [-2.6, -0.066], [-2.2, -0.03], [-1.95, 0.012], [-1.75, 0.029],
		[-1.55, 0.022], [-1.4, 0.006], [-1.25, 0.01], [-1.08, 0.03], [-0.85, 0.056], [-0.55, 0.073], [-0.25, 0.08],
		[0.0, 0.082], [0.25, 0.08], [0.55, 0.073], [0.85, 0.056], [1.08, 0.03], [1.25, 0.01], [1.4, 0.006],
		[1.55, 0.022], [1.75, 0.029], [1.95, 0.012], [2.2, -0.03], [2.6, -0.066], [3.1416, -0.076], [3.68, -0.066]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	# (no cast shadow off the face itself: the jaw drew a hard dark edge across his neck; SHADER paints a soft one there)
	K.put(sk, "NightGuardian_Skin", _skin_mesh(), one).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	K.put(sk, "NightGuardian_Hair", _hair_mesh(), one)
	K.put(sk, "NightGuardian_Locks", _locks_mesh(), one)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	_hair_mesh()
	_locks_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for k in ["skin_pts", "hair_pts", "lock_pts"]:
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


# ---------------- the head's surface (man_face.gd, MF) ----------------
# Summer's, as shipped: MF's skull, jaw and face, his closed half-smile on it (MF's own lips off).
const FACE := {"eye": EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": MOUTH_W, "jaw": 0.04}


static func _head_r(d: Vector3) -> Vector3:
	var p := MF.surface(d, FACE)
	# (the skin's lowest rows stop inside the figure's neck instead of running on down it)
	var nz := p.z + DC.z - M.neck_zc(p.y + DC.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	# (the outline runs in one curve from jaw to chin: MF's own dips in just above the chin's corners)
	p.x *= 1.0 + 0.11 * exp(-pow((p.y + 0.106) / 0.013, 2.0)) * smoothstep(-0.03, 0.03, p.z)
	if d.z > 0.0:
		p.z += _mouth_z(p) * smoothstep(0.25, 0.75, d.z)
	return p


# His closed half-smile on MF's face, as a push forward (the lips, the seam, the grin's lifted cheek).
static func _mouth_z(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := 0.0
	# the philtrum
	var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.008, MOUTH_Y + 0.013, y)
	z += 0.0008 * exp(-pow((ax - 0.0042) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
	# closed lips (a man's: not full), a seam where they meet
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	var ml := mline(x)
	var yu := lip_top(x)
	var hu := maxf((yu - ml) * 0.5, 0.0006)
	z += 0.0024 * exp(-pow((y - ml - hu) / (hu + 0.0016), 2.0)) * exp(-pow(m / 1.02, 8.0))       # upper lip
	var yl := lip_bot(x)
	var hl := maxf((ml - yl) * 0.5, 0.0006)
	z += 0.0034 * exp(-pow((y - ml + hl) / (hl + 0.0018), 2.0)) * exp(-pow(m / 0.98, 8.0))       # lower lip
	z -= 0.0009 * exp(-pow((y - ml) / 0.0009, 2.0)) * exp(-pow(m / 1.05, 8.0))                     # the seam
	var cy := mline(signf(x) * MOUTH_W)
	z -= 0.0014 * g2(ax - MOUTH_W - 0.0008, y - cy, 0.0042, 0.0042)                                # the corners
	# the grin: his left cheek lifted a little by it, a small crease beside that corner; the right only just
	z += 0.0022 * g2(x - 0.047, y + 0.047, 0.017, 0.015) + 0.0008 * g2(x + 0.047, y + 0.047, 0.017, 0.015)
	var lc := Vector2(x - MOUTH_W - 0.0052 + 60.0 * pow(y - cy - 0.0005, 2.0), y - cy - 0.0005)
	z -= 0.0005 * exp(-pow(lc.x / 0.0016, 2.0)) * exp(-pow(lc.y / 0.0065, 2.0)) * smoothstep(0.0, 0.01, x)
	return z


# ---------------- the head: skin, ears, neck ----------------

# His neck is the figure's (M.neck), NECK_GROW thicker above the collar.
const NECK_GROW := 0.0         # (the Bouncer's 0.07; Summer's collar is fitted to the figure's neck)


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
	# (the scalp well under the hair is never seen: left out)
	var kept := PackedInt32Array()
	for t in range(0, b.idx.size(), 3):
		var under := true
		for k in 3:
			var q: Vector3 = b.v[b.idx[t + k]] - DC
			under = under and q.y - _hairline(q) > 0.012
		if not under:
			kept.append_array([b.idx[t], b.idx[t + 1], b.idx[t + 2]])
	b.idx = kept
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
	M.neck(b, 2.04, 15, 40)
	# a bouncer's neck: a little thicker from the collar up (round its own middle line, so the Adam's apple keeps its place)
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i]
		var zc := M.neck_zc(p.y)
		var hv := Vector2(p.x, (p.z - zc) / 1.05)
		var k := _neck_grow(p.y) * _flare(p.y, -hv.y / maxf(hv.length(), 1e-6))
		b.v[i] = Vector3(p.x * k, p.y, zc + (p.z - zc) * k)
	_cache["skin"] = _calm(M.true_normals(b, b.commit()), rows.size(), 72)
	return _cache["skin"]


# The skull behind the jaw meets the neck in a tight step under each ear, which catches the light as a dark streak: the
# shading alone is evened out there (the grid's normals averaged with their neighbours'; no point moves).
static func _calm(m: ArrayMesh, rows: int, cols: int) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for pass_n in 10:
		var was := n.duplicate()
		for i in range(1, rows - 1):
			for j in cols:
				var k := i * cols + j
				var q := v[k] - DC
				var w := smoothstep(0.05, 0.075, absf(q.x)) * smoothstep(0.05, 0.02, q.z) * smoothstep(-0.095, -0.075, q.y) * smoothstep(-0.005, -0.025, q.y)
				if w > 0.0:
					var near := was[k - cols] + was[k + cols] + was[i * cols + (j + 1) % cols] + was[i * cols + (j + cols - 1) % cols]
					n[k] = was[k].lerp(near.normalized(), w * 0.8).normalized()
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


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


# ---------------- the hair ----------------

static func _hairline(p: Vector3) -> float:
	return K.curve(HAIRLINE, atan2(p.x, p.z))


# The whorl his hair grows round: at the back of his crown, a little to his left. Every place on his head has a comb
# coordinate s (_dir below, `comb` in SHADER): the angle round the whorl, turning as it goes out from it (SWIRL), so the
# front is swept across to his right. s is constant along a strand; the shell's columns run along it.
const SWIRL := -0.36
const CLUMPS := 15


static func whorl() -> Vector3:
	var a := deg_to_rad(158.0)
	var e := deg_to_rad(66.0)
	return Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))


static func _e1() -> Vector3:
	var w := whorl()
	return (Vector3(0, 0, 1) - w * w.z).normalized()


static func _e2() -> Vector3:
	return whorl().cross(_e1())


# The direction at comb coordinate s, rho radians out from the whorl.
static func _dir(s: float, rho: float) -> Vector3:
	var th := s + SWIRL * rho
	return whorl() * cos(rho) + (_e1() * cos(th) + _e2() * sin(th)) * sin(rho)


# The clumps: which one s is in, counted round (its whole part) and how far across it (its fraction). Uneven widths.
# (the same in SHADER)
static func _clump(s: float) -> float:
	return s * CLUMPS / TAU + 0.42 * sin(s * 2.0 + 1.0) + 0.22 * sin(s * 5.0 + 0.4)


# How far a direction stands on his right (where the hair is messy and up), 0..1, and on his left (slept flat).
static func _right(d: Vector3) -> float:
	return smoothstep(0.1, -0.6, d.x)


static func _left(d: Vector3) -> float:
	return smoothstep(0.15, 0.7, d.x)


# The shell's surface along d (from DC), before its clumps: under the skin below the hairline, rising softly behind it.
static func _shell_r(d: Vector3) -> Vector3:
	var p := MF.surface_fast(d, MF.opts(FACE))
	var line := _hairline(p)
	var m := smoothstep(line - 0.004, line + 0.004, p.y + 0.003)
	var up := smoothstep(0.05, 0.8, d.y)
	var nape := smoothstep(0.0, -0.6, d.z) * smoothstep(0.25, -0.25, d.y)
	var vol := 0.009 + 0.012 * up + 0.006 * _right(d) - 0.005 * _left(d)
	vol += 0.007 * smoothstep(0.1, 0.6, d.z) * smoothstep(0.3, 0.7, d.y)
	vol *= 1.0 - 0.45 * nape
	vol *= lerpf(0.1, 1.0, smoothstep(line, line + 0.04, p.y))
	return p + d * lerpf(-0.006, vol, m)


static func _shell_p(s: float, rho: float) -> Vector3:
	var d := _dir(s, rho)
	var p := _shell_r(d)
	var c := _clump(s)
	var ridge := pow(absf(sin(PI * c)), 0.7)
	var h := 0.0065 * lerpf(0.6, 1.0, K.hash1(fposmod(floorf(c), CLUMPS) * 3.1 + 0.7)) * smoothstep(0.12, 0.7, rho) * (1.0 - 0.5 * _left(d))
	h *= smoothstep(0.004, 0.035, p.y - _hairline(p))
	return p + d * h * (ridge - 0.45)


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HAIR)
	var pts := PackedVector3Array()
	var lat := 15
	var per := 6
	var cols := CLUMPS * per
	var rows := []
	for i in lat + 1:
		rows.append([])
	var c0 := _clump(0.0)
	for j in cols:
		# (the columns stand evenly across each clump: one down every parting)
		var want := ceilf(c0) + float(j) / per
		var lo := -1.0
		var hi := TAU + 1.0
		for k in 30:
			var mid := (lo + hi) * 0.5
			if _clump(mid) < want:
				lo = mid
			else:
				hi = mid
		var s := (lo + hi) * 0.5
		# out from the whorl to just past the hairline
		var r1 := 0.5
		while r1 < 2.7:
			var p := MF.surface_fast(_dir(s, r1), MF.opts(FACE))
			if p.y < _hairline(p) - 0.008:
				break
			r1 += 0.02
		for i in lat + 1:
			var p: Vector3 = DC + _shell_p(s, maxf(r1 * pow(float(i) / lat, 0.85), 0.004))
			rows[i].append(p)
			pts.append(p)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# The locks growing out of the shell, each a broad tapered clump: [its path as [round (degrees from his front, + his
# left), up (degrees), how far off the shell (m)] from its root (under the shell) to its tip, half width, tone].
const LOCKS := [
	# over his brow, swept across and up to his right
	[[[66, 64, -0.012], [34, 60, 0.002], [4, 50, 0.013], [-20, 41, 0.022]], 0.029, 0.2],
	[[[44, 74, -0.012], [0, 66, 0.004], [-27, 54, 0.018], [-44, 44, 0.032]], 0.030, 0.8],
	# his right: messy, up and out
	[[[-10, 80, -0.012], [-46, 69, 0.006], [-62, 57, 0.022], [-71, 48, 0.040]], 0.029, 0.45],
	[[[-30, 60, -0.012], [-54, 48, 0.003], [-72, 37, 0.013], [-87, 29, 0.029]], 0.027, 1.0],
	[[[-110, 74, -0.012], [-99, 56, 0.005], [-99, 41, 0.017], [-105, 30, 0.033]], 0.029, 0.1],
	[[[-52, 40, -0.012], [-69, 30, 0.002], [-85, 21, 0.008], [-99, 13, 0.019]], 0.023, 0.6],
	[[[-134, 62, -0.012], [-128, 44, 0.004], [-129, 27, 0.013], [-136, 13, 0.028]], 0.029, 0.8],
	# a cowlick at his crown
	[[[134, 52, -0.012], [156, 66, -0.001], [188, 75, 0.007], [224, 72, 0.015]], 0.022, 0.5],
	# his left: slept flat
	[[[74, 68, -0.012], [81, 49, 0.000], [90, 32, 0.004], [102, 17, 0.006]], 0.028, 0.35],
	[[[112, 62, -0.012], [118, 43, 0.001], [125, 24, 0.005], [134, 6, 0.012]], 0.029, 0.8],
	# down the back, tousled: an upper row, a lower one from under it over his nape
	[[[164, 60, -0.012], [163, 40, 0.003], [158, 21, 0.009], [148, 3, 0.021]], 0.031, 0.15],
	[[[202, 60, -0.012], [195, 40, 0.004], [191, 19, 0.011], [196, -1, 0.025]], 0.031, 0.95],
	[[[132, 26, -0.012], [139, 8, 0.001], [147, -10, 0.005], [158, -28, 0.013]], 0.027, 0.5],
	[[[178, 24, -0.012], [177, 5, 0.002], [180, -13, 0.006], [187, -31, 0.014]], 0.027, 0.3],
	[[[226, 26, -0.012], [221, 8, 0.002], [215, -10, 0.007], [207, -28, 0.017]], 0.027, 0.7],
	# the fringe: loose, uneven, falling onto his forehead
	[[[30, 58, -0.012], [18, 42, 0.003], [7, 30, 0.009], [-7, 19, 0.008]], 0.020, 0.75],
	[[[8, 56, -0.012], [-4, 41, 0.004], [-14, 28, 0.010], [-27, 16.5, 0.009]], 0.021, 0.25],
	[[[46, 50, -0.012], [39, 38, 0.001], [31, 29, 0.006], [19, 21, 0.006]], 0.016, 0.9],
	[[[-14, 52, -0.012], [-27, 38, 0.003], [-37, 28, 0.009], [-50, 19, 0.011]], 0.019, 0.5],
]


# Every lock but the smallest parts toward its end: a second, slimmer tip beside it, a little shorter and lower. (which
# side it falls on, by turns)
static func _locks_mesh() -> ArrayMesh:
	if _cache.has("locks"):
		return _cache["locks"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	_cache["lock_pts"] = PackedVector3Array()
	for li in LOCKS.size():
		var l: Array = LOCKS[li]
		_lock(b, l[0], float(l[1]), float(l[2]), li * 7.3, 9, 0.0, 1.0)
		if float(l[1]) > 0.0205:
			_lock(b, l[0], float(l[1]) * 0.6, fposmod(float(l[2]) + 0.35, 1.0), li * 7.3 + 3.1, 7, 0.8 if li % 2 == 0 else -0.8, 0.9)
	_cache["locks"] = b.commit()
	return _cache["locks"]


# One lock along its path (LOCKS' rows), n steps: half width w0, `beside` its middle by so many widths, `reach` how far
# along the path it comes (0..1).
static func _lock(b, way: Array, w0: float, tone: float, seed_x: float, n: int, beside: float, reach: float) -> void:
	# across it: its rounded top from edge to edge, then its flatter underside
	var sec := [Vector2(-1.0, 0.0), Vector2(-0.66, 0.68), Vector2(0.0, 1.0), Vector2(0.66, 0.68), Vector2(1.0, 0.0), Vector2(0.5, -0.3), Vector2(-0.5, -0.3)]
	var ds := []
	var ls := []
	for q: Array in way:
		var a := deg_to_rad(float(q[0]))
		var e := deg_to_rad(float(q[1]))
		ds.append(Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)))
		ls.append(Vector3(float(q[2]), 0, 0))
	ds = K.spline(ds, 36)
	ls = K.spline(ls, 36)
	var path := []
	var ups := []
	for i in n + 1:
		var f := float(i) / n * reach * 36.0
		var i0 := mini(int(f), 35)
		var d: Vector3 = (ds[i0] as Vector3).lerp(ds[i0 + 1], f - i0).normalized()
		var on := (ds[mini(i0 + 2, 36)] as Vector3) - (ds[maxi(i0 - 1, 0)] as Vector3)
		var t := float(i) / n
		if beside != 0.0:
			d = (d + d.cross(on.normalized()) * beside * w0 / 0.6 / 0.17 * smoothstep(0.0, 0.7, t)).normalized()
		var lift: float = lerpf((ls[i0] as Vector3).x, (ls[i0 + 1] as Vector3).x, f - i0) - (0.0025 if beside != 0.0 else 0.0)
		var r := maxf(_shell_r(d).length(), MF.surface_fast(d, MF.opts(FACE)).length() + (0.003 if t > 0.6 else 0.0))
		path.append(DC + d * (r + lift))
		ups.append(d)
	var rows := []
	var along := 0.0
	var pts: PackedVector3Array = _cache["lock_pts"]
	b.group()
	for i in n + 1:
		var t := float(i) / n
		var p: Vector3 = path[i]
		var fw: Vector3 = ((path[mini(i + 1, n)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var up: Vector3 = ups[i]
		up = (up - fw * up.dot(fw)).normalized()
		var side := fw.cross(up).normalized()
		if i > 0:
			along += p.distance_to(path[i - 1])
		var w := maxf(w0 * lerpf(0.12 if beside == 0.0 else 0.04, 1.0, smoothstep(0.0, 0.5, t)) * (1.0 - pow(clampf((t - 0.42) / 0.58, 0.0, 1.0), 1.5)), 0.0006)
		var h := maxf(w * lerpf(0.14, 0.42, smoothstep(0.15, 0.65, t)), 0.0005)
		var ring := []
		for q: Vector2 in sec:
			# (it curls round his head across its width, so its edges lie on the shell)
			var drop := (q.x * w) * (q.x * w) / 0.3 * (1.0 - 0.5 * t)
			var pp := p + side * q.x * w + up * (q.y * h - drop)
			b.paint(Color(t, 0.86 if q.y < 0.0 else lerpf(0.86, 1.0, smoothstep(0.0, 0.6, q.y)), tone, 1), P_LOCK)
			ring.append(b.add(pp, Vector2(q.x * w / 0.036 + seed_x, along)))
			pts.append(pp)
		rows.append(ring)
	_cache["lock_pts"] = pts
	for i in n:
		var mid: Vector3 = ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
		for k in sec.size():
			var k2 := (k + 1) % sec.size()
			var o: Vector3 = (b.v[rows[i][k]] + b.v[rows[i][k2]] + b.v[rows[i + 1][k]] + b.v[rows[i + 1][k2]]) * 0.25 - mid
			b.tri(rows[i][k], rows[i][k2], rows[i + 1][k2], o)
			b.tri(rows[i][k], rows[i + 1][k2], rows[i + 1][k], o)


# ---------------- the material ----------------

# The hair colours go in undone (a Color reaches a vec3 uniform darker: linear_to_srgb() undoes that, so the shader's
# pow 2.2 gets them as written). The skin and the face's own tones go in as every other head's do, so a Wardrobe skin
# looks the same on him as on anyone.
const AS_WRITTEN := ["hair", "hair_dark", "hair_light", "hair_tip", "stubble", "bags"]


static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb() if k in AS_WRITTEN else Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k]).linear_to_srgb() if k in AS_WRITTEN else Color(palette[k])
	return K.material("night_guardian_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
	var ha := []
	var hy := []
	for r in HAIRLINE:
		ha.append("%.4f" % r[0])
		hy.append("%.4f" % r[1])
	consts += "const int HL_N = %d;\nconst float HL_A[%d] = float[%d](%s);\nconst float HL_Y[%d] = float[%d](%s);\n" % [HAIRLINE.size(),
			HAIRLINE.size(), HAIRLINE.size(), ", ".join(ha), HAIRLINE.size(), HAIRLINE.size(), ", ".join(hy)]
	consts += "const vec3 WH = %s;\nconst vec3 WE1 = %s;\nconst vec3 WE2 = %s;\nconst float SWIRL = %.4f;\n" % [_v3(whorl()), _v3(_e1()),
			_v3(_e2()), SWIRL]
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 blush_col; uniform vec3 mouth_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col; uniform vec3 hair_tip_col;
uniform vec3 bags_col; uniform vec3 stubble_col;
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

vec3 skin_base(vec3 p) { return skin_col * (0.975 + 0.04 * n3(p * 140.0)); }

// an integer hash (freckles: a lattice that never crawls)
float ih(ivec3 c) {
	uint h = uint(c.x) * 374761393u + uint(c.y) * 668265263u + uint(c.z) * 2147483647u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h & 65535u) / 65535.0;
}

// The hairline's height at the signed angle az round the head: K.curve over HAIRLINE (cubic Hermite, each row's slope
// from its neighbours), the same smooth curve the hair's shell is built on.
float hairline(float az) {
	int i = 0;
	for (int k = 0; k < HL_N - 2; k++) {
		if (az > HL_A[k + 1]) { i = k + 1; }
	}
	float x0 = HL_A[i];
	float x1 = HL_A[i + 1];
	float v0 = HL_Y[i];
	float v1 = HL_Y[i + 1];
	float h = x1 - x0;
	float m0 = i == 0 ? (v1 - v0) / h : (v1 - HL_Y[max(i - 1, 0)]) / (x1 - HL_A[max(i - 1, 0)]);
	float m1 = i + 2 >= HL_N ? (v1 - v0) / h : (HL_Y[min(i + 2, HL_N - 1)] - v0) / (HL_A[min(i + 2, HL_N - 1)] - x0);
	float t = clamp((az - x0) / h, 0.0, 1.0);
	float t2 = t * t;
	float t3 = t2 * t;
	return (2.0 * t3 - 3.0 * t2 + 1.0) * v0 + (t3 - 2.0 * t2 + t) * h * m0 + (-2.0 * t3 + 3.0 * t2) * v1 + (t3 - t2) * h * m1;
}

// ---- the hair. comb(q): x the comb coordinate round his whorl (constant along a strand), y how far out from it (rad)
// (the .gd's _dir turned round); clump(s) as the .gd's _clump.
vec2 comb(vec3 q) {
	vec3 u = unit(q, vec3(0.0, 1.0, 0.0));
	float rho = acos(clamp(dot(u, WH), -1.0, 1.0));
	return vec2(at2(dot(u, WE2), dot(u, WE1)) - SWIRL * rho, rho);
}
float clump(float s) { return s * 15.0 / 6.2831853 + 0.42 * sin(s * 2.0 + 1.0) + 0.22 * sin(s * 5.0 + 0.4); }

// one colour for shell and locks: soft tonal bundles, fine strands in them (low contrast, faded out where they would
// shimmer), warmer toward the tips, one broken band of sheen round the head. x across (about 3.6 cm a unit), y along (m)
vec3 hair_paint(float x, float y, float tone, float tip, vec3 q) {
	float s1 = x * 9.0 + 0.9 * n3(vec3(x * 2.0, y * 18.0, 8.0));
	float s2 = x * 27.0 + 0.8 * n3(vec3(x * 5.0, y * 24.0, 1.0));
	float broad = n3(vec3(x * 3.2, y * 7.0, 2.0));
	float st = mix(n3(vec3(s1, y * 10.0, 5.0)), 0.5, smoothstep(0.45, 1.3, fwidth(s1)));
	float fine = mix(n3(vec3(s2, y * 14.0, 3.0)), 0.5, smoothstep(0.4, 1.2, fwidth(s2)));
	vec3 hc = mix(hair_dark_col, hair_col, 0.52 + 0.24 * broad + 0.34 * tone);
	hc = mix(hc, hair_tip_col, tip * 0.55);
	hc *= 0.85 + 0.18 * st + 0.12 * fine;
	float sheen = exp(-pw((unit(q, vec3(0.0, 1.0, 0.0)).y - 0.7 - 0.14 * (broad - 0.5)) / 0.17, 2.0));
	return mix(hc, hair_light_col, sheen * (0.05 + 0.26 * st * st));
}

vec3 shell_paint(vec3 q) {
	vec2 k = comb(q);
		float cl = clump(k.x);
	float f = abs(sin(3.14159265 * cl));
	float tone = fract(sin(mod(floor(cl), 15.0) * 12.9898) * 43758.5);
	vec3 hc = hair_paint(k.x * 4.0, k.y * 0.15, 0.25 + 0.5 * tone, 0.0, q);
	return hc * mix(1.0, mix(0.8, 1.0, smoothstep(0.0, 0.55, f)), smoothstep(0.2, 0.7, k.y));
}

// the hair on the scalp (the skin's paint and the shell's, the same): one line, its edge soft with short fine hairs
vec4 scalp(vec3 q) {
	float dl = q.y - hairline(at2(q.x, q.z));
	float fw = max(fwidth(dl), 1e-5);
	float s = at2(q.x, q.z) * 230.0;
	float frg = mix(n3(vec3(s, q.y * 60.0, 5.0)), 0.5, smoothstep(0.4, 1.3, fwidth(s)));
	float hl = smoothstep(-0.0026 - fw, 0.0008 + fw, dl + 0.0034 * (frg - 0.5));
	return vec4(shell_paint(q) * mix(0.86, 1.0, smoothstep(0.0, 0.012, dl)), hl);
}

// ---- the eyes: t -1 at the inner corner .. 1 the outer
// (half shut: his left a little more open, under the lifted brow; the outer corners sinking)
float lid_top(float t) { float k = max(1.0 - t * t, 0.0); return 0.0116 * pw(k, 0.6) + 0.0002 * t - 0.0004; }   // the lid's fold
float lid_up(float t, float side) { float k = max(1.0 - t * t, 0.0); return (side > 0.0 ? 0.0047 : 0.0027) * pw(k, 0.62) - 0.0007 * t - 0.0002; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0048 * pw(k, 0.8) + 0.0004 * t + 0.0004; }

vec4 eye(vec2 q, float side, out float wet) {
	wet = 0.0;
	float W = EYE_W;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t, side);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		vec3 white = vec3(0.956, 0.971, 0.961) * (1.0 - 0.14 * smoothstep(0.4, 1.0, abs(t)));
		white = mix(white, vec3(0.9, 0.68, 0.62), 0.25 * smoothstep(0.55, 1.0, abs(t)));
		white = mix(white, white * vec3(0.7, 0.64, 0.62), smoothstep(-0.0042, 0.0, q.y - up));
		vec2 ic = vec2(0.0004, -0.0005);
		vec2 iq = (q - ic) / vec2(0.0101, 0.0103);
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
		vec2 g1 = ic + vec2(-0.0032 * side, side > 0.0 ? 0.0022 : 0.0012);
		vec2 g2 = ic + vec2(0.003 * side, -0.003);
		float glint = inside(length(q - g1) - 0.0019);
		glint = max(glint, inside(length(q - g2) - 0.0009) * 0.75);
		col = mix(col, vec3(1.0), glint * in_iris);
		wet = 1.0;
		cov = inside(din);
	}
	// the lash line: a firm dark upper line, thickening to the outer corner; a soft lower one
	float lw = mix(0.0016, 0.0026, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.05, abs(q.x)));
	float low_line = band(q.y - lo + 0.0003, 0.0004) * smoothstep(-0.6, 0.3, t) * (1.0 - smoothstep(W * 0.9, W, abs(q.x))) * 0.6;
	float crease = band(q.y - lid_top(t), 0.0007) * (1.0 - smoothstep(0.7, 1.0, abs(t))) * 0.62;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.5 + 0.04, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.7, 0.56, 0.5), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

// a night's stubble, light and even (rowan_head.gd's place for it, softer at its edges): over the lip, the chin and
// along the jaw up to the sideburns; a warm tint at a distance, fine short hairs up close
vec3 stubble(vec3 c, vec3 p) {
	vec3 q = p - DC;
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	float cl = -0.06 + 0.012 * smoothstep(0.35, 0.8, az) + 0.026 * smoothstep(0.7, 1.15, az) + 0.026 * smoothstep(1.05, 1.32, az);
	float s = smoothstep(cl + 0.013, cl - 0.016, y);
	float mo = smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.019, y) * (1.0 - smoothstep(MOUTH_W - 0.006, MOUTH_W + 0.016, ax));
	s = max(s, mo);
	s *= smoothstep(1.55, 1.3, az);
	float dl = max(max(y - lip_top(q.x), lip_bot(q.x) - y), ax - MOUTH_W - 0.0006);
	s *= smoothstep(0.0, 0.0024, dl);
	s *= smoothstep(-0.15, -0.115, y);
	float k = 2300.0;
	float dots = mix(smoothstep(0.56, 0.8, n3(p * k)), 0.2, smoothstep(0.35, 1.1, length(fwidth(p)) * k));
	c = mix(c, stubble_col, s * 0.16);
	return mix(c, stubble_col, dots * s * 0.5);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// contour: the sides of the face, under the cheekbones, the temples
	c *= 1.0 - 0.012 * smoothstep(0.075, 0.11, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.03 * smoothstep(0.078, 0.104, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.0 * exp(-pw((ax - 0.074) / 0.018, 2.0) - pw((f.y + 0.05) / 0.02, 2.0));
	// light on the forehead, the bridge and tip of the nose, the cheekbones (a warm glow on deep skin)
	vec3 glow = c * vec3(1.08, 1.06, 1.02);
	c = mix(c, glow, exp(-pw(f.x / 0.034, 2.0) - pw((f.y - 0.058) / 0.022, 2.0)) * 0.4);
	c = mix(c, glow, exp(-pw(f.x / 0.0055, 2.0) - pw((f.y + 0.008) / 0.024, 2.0)) * 0.5);
	c = mix(c, glow * 1.04, exp(-pw(f.x / 0.007, 2.0) - pw((f.y - NOSE_Y - 0.003) / 0.005, 2.0)) * 0.5);
	// the cheekbones: a lit band running up and back from under the eye toward the ear, a soft shade under it
	float cb = f.y + 0.008 - 0.22 * (ax - 0.062);
	c = mix(c, glow * 1.02, exp(-pw((ax - 0.07) / 0.03, 2.0) - pw(cb / 0.012, 2.0)) * 0.3);
	// (no shade under the cheekbones: he is young, his cheeks full)
	// warmth in the cheeks
	float bl = exp(-pw((ax - 0.054) / 0.02, 2.0) - pw((f.y + 0.03) / 0.016, 2.0));
	c = mix(c, blush_col, bl * 0.17);
	c = mix(c, blush_col, 0.12 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - NOSE_Y) / 0.011, 2.0)));   // (his nose too: tired)
	// the nose (rowan_head.gd's): a light shade under its tip, warm so it never reads as a dark blob, the nostrils, the
	// soft creases round its wings
	c *= 1.0 - 0.05 * exp(-pw(f.x / 0.0095, 2.0) - pw((f.y - NOSE_Y + 0.0104) / 0.0026, 2.0));
	c = mix(c, c * vec3(1.24, 1.1, 1.02), exp(-pw(f.x / 0.011, 2.0) - pw((f.y - NOSE_Y + 0.0062) / 0.0052, 2.0)) * 0.75);
	vec2 nq = vec2(ax, f.y) - vec2(0.0082, NOSE_Y - 0.0074);
	nq = vec2(nq.x * 0.94 + nq.y * 0.34, -nq.x * 0.34 + nq.y * 0.94);
	float nd = length(nq / vec2(0.0036, 0.0016)) - 1.0;
	c = mix(c, c * vec3(0.6, 0.46, 0.42), inside(nd) * 0.5);
	c *= 1.0 - 0.1 * exp(-pw(max(nd, 0.0) / 0.5, 2.0)) * (1.0 - inside(nd));
	float wing = length((vec2(ax, f.y) - vec2(0.013, NOSE_Y - 0.003)) / vec2(0.0066, 0.006));
	c *= 1.0 - 0.09 * exp(-pw((wing - 1.05) / 0.16, 2.0)) * smoothstep(0.014, 0.018, ax) * smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.004, f.y);
	c = mix(c, c * 1.06, exp(-pw((ax - 0.0126) / 0.0035, 2.0) - pw((f.y - NOSE_Y + 0.0005) / 0.003, 2.0)) * 0.5);
	// the lines from the nose (calm: only a hint of them) from the nose's wings down past the corners of the mouth, lit on the cheek's side
	float s = ax - fold_x(f.y);
	float wy = smoothstep(-0.026, -0.034, f.y) * smoothstep(-0.088, -0.074, f.y);
	c *= 1.0 - 0.035 * exp(-pw(s / 0.003, 2.0)) * wy;
	c = mix(c, c * 1.02, exp(-pw((s - 0.006) / 0.0045, 2.0)) * wy * 0.0);
	// the lids
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt, side);
	// the heavy upper lid: a rounded fold of skin from the lashes up to its crease, lit on its swell
	float ltop = lid_top(lt);
	float lh = clamp(ly / max(ltop - lid_up(lt, side), 0.0005), 0.0, 1.0);
	float on_lid = step(0.0, ly) * inside(q.y - ltop) * (1.0 - smoothstep(0.86, 1.0, abs(q.x / EYE_W)));
	vec3 lid = mix(lids_col * 0.9, skin_col * 1.02, exp(-pw((lh - 0.42) / 0.3, 2.0)));
	c = mix(c, lid, on_lid * 0.85);
	c *= 1.0 - 0.07 * exp(-pw((q.y - ltop - 0.0016) / 0.0022, 2.0)) * (1.0 - smoothstep(0.7, 1.1, abs(lt)));
	// deep-set: a little shade in the socket's inner corner and under the brow
	c *= 1.0 - 0.05 * exp(-pw((ax - EYE.x + 0.017) / 0.007, 2.0) - pw((f.y - EYE.y - 0.004) / 0.007, 2.0));
	// crinkles at the eyes' outer corners (three fine lines fanning out) and the lifted lower lid's crease
	vec2 o = vec2(EYE_W + 0.0028, 0.0014);
	float crk = 0.0;
	float d1 = seg_d(q, o + vec2(0.0006, 0.0012), o + vec2(0.0078, 0.0036));
	float d2 = seg_d(q, o + vec2(0.0009, -0.0004), o + vec2(0.0092, -0.001));
	float d3 = seg_d(q, o + vec2(0.0004, -0.0022), o + vec2(0.0072, -0.0058));
	crk = max(crk, exp(-pw(d1 / 0.0006, 2.0)) * 0.7);
	crk = max(crk, exp(-pw(d2 / 0.00065, 2.0)));
	crk = max(crk, exp(-pw(d3 / 0.0006, 2.0)) * 0.75);
	// the bags: a soft puff under each eye, lit on its swell, a warm crease along its foot
	float bt0 = q.x / 0.0205;
	float bagx = 1.0 - smoothstep(0.55, 1.12, abs(bt0 + 0.06));
	float yb = -0.0142 + 0.0062 * bt0 * bt0;
	float bagin = smoothstep(yb - 0.002, yb + 0.004, q.y) * (1.0 - smoothstep(-0.0075, -0.0035, q.y));
	c = mix(c, bags_col, (bagin * 0.26 + 0.36 * exp(-pw((q.y - yb) / 0.0034, 2.0))) * bagx);
	c = mix(c, skin_col * 1.05, exp(-pw((q.y - yb - 0.005) / 0.0019, 2.0)) * bagx * 0.4);
	c = mix(c, c * vec3(0.84, 0.7, 0.64), exp(-pw((q.y - yb) / 0.0012, 2.0)) * bagx * 0.5);
	// brows: full, sun-lightened, with a gentle arch peaking two thirds out, his left a touch higher, drawn
	// as fine hairs
	vec2 bq = vec2(ax - EYE.x + 0.0015, f.y - EYE.y - 0.0212 - (side > 0.0 ? 0.0074 : -0.0008));
	float bt = bq.x / 0.028;
	float arch = (side > 0.0 ? 1.9 : 0.6) * 0.0024 * exp(-pw((bt - 0.3) / 0.62, 2.0)) - 0.0024 * smoothstep(0.55, 1.12, bt) + 0.0002 * bt;
	float by = bq.y - arch;
	float bw = mix(0.0056, 0.0020, smoothstep(-0.1, 1.05, bt)) * (0.7 + 0.3 * smoothstep(-1.15, -0.45, bt));
	float ang = mix(1.2, -0.06, smoothstep(-0.95, -0.35, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5200.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.6, 2.0, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.3 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.8, 1.02, edge)) * smoothstep(-1.06, -0.9, bt + 0.12 * (hairs - 0.5)) * (1.0 - smoothstep(0.9, 1.08, bt));
	brow *= (0.62 + 0.38 * hairs) * mix(0.8, 1.0, smoothstep(-1.0, -0.4, bt));
	vec3 bc = mix(brows_col * 1.9, brows_col, hairs);
	c = mix(c, bc, clamp(brow, 0.0, 1.0) * 0.95);
	// the lifted brow folds his forehead a little over it
	if (side > 0.0) {
		float fy = f.y - EYE.y - 0.0415 - 0.0035 * exp(-pw((bt - 0.25) / 0.7, 2.0));
		float fm = exp(-pw((bt - 0.15) / 0.75, 4.0));
		c *= 1.0 - 0.07 * exp(-pw(fy / 0.0012, 2.0)) * fm;
		c = mix(c, c * 1.05, exp(-pw((fy + 0.0028) / 0.002, 2.0)) * fm);
	}
	// the eyes
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5 && wet > 0.5) { rough = 0.18; spec = 0.3; }
	c = stubble(c, p);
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
	c *= 1.0 - 0.04 * exp(-pw(lc.x / 0.001, 2.0)) * lcm;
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
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-vv, nv), 0.0)).xyz;
	float sky = smoothstep(-0.25, 0.85, rv.y);
	float fres = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 3.0);
	if (part > 0.5) {
		// the hair: the shell (combed round his whorl) and the locks growing out of it, one paint; a lock's root melts
		// into the shell's own colour
		vec3 hc;
		if (part > 2.5) {
			float t = clamp(vcol.r, 0.0, 1.0);
			hc = hair_paint(UV.x, UV.y, vcol.b, smoothstep(0.35, 1.0, t), q) * clamp(vcol.g, 0.0, 1.0);
			hc = mix(shell_paint(q), hc, smoothstep(0.08, 0.4, t));
		} else {
			hc = scalp(q).rgb;
		}
		float fuzz = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.5);
		ALBEDO = pow(clamp(hc + hair_light_col * fuzz * 0.1, 0.0, 1.0), vec3(2.2));
		ROUGHNESS = 0.62;
		SPECULAR = 0.16;
		BACKLIGHT = pow(hair_col * 0.4, vec3(2.2));
		EMISSION = pow(clamp(hc, 0.0, 1.0), vec3(2.2)) * 0.07;    // (so the undersides never go black)
		RIM = 0.14;
		RIM_TINT = 0.85;
	} else {
	bool neck = vcol.a < 0.75;
	float glow = 0.0;
	c = skin_base(rp);
	if (neck) {
		c = mix(c, c * vec3(0.86, 0.78, 0.74), smoothstep(-0.145, -0.108, q.y) * smoothstep(-0.03, 0.04, q.z) * 0.6);
		c = stubble(c, rp);
	}
	if (!neck && q.y > -0.18 && q.z > 0.02 && abs(q.x) < 0.14) {
		c = mix(c, face(c, rp, rough, spec), smoothstep(0.02, 0.055, q.z));
		// (a little of the light his skin passes on, under the nose's tip, so its shadow stays soft)
		glow = 0.14 * exp(-pw(q.x / 0.014, 2.0) - pw((q.y - NOSE_Y + 0.006) / 0.006, 2.0))
				+ 0.09 * exp(-pw((q.x - 0.021) / 0.011, 2.0) - pw((q.y - EYE.y - 0.014) / 0.011, 2.0));
	}
	vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
	if (abs(rp.x) > 0.09) {
		float ear = exp(-dot(eq.yz / vec2(0.036, 0.024), eq.yz / vec2(0.036, 0.024)));
		c = mix(c, blush_col, ear * 0.16);
		c *= 1.0 - 0.22 * exp(-dot(eq.yz / vec2(0.014, 0.009), eq.yz / vec2(0.014, 0.009))) * smoothstep(0.11, 0.116, abs(rp.x));
	}
	if (!neck && q.y < -0.1) {
		c *= 1.0 - 0.08 * smoothstep(-0.225, -0.17, q.y) * smoothstep(-0.12, -0.155, q.y) * smoothstep(-0.02, 0.04, q.z);
	}
	// the hair's edge on the skin (painted as the shell is, so where the shell crosses it there is no seam)
	if (!neck && q.y > -0.12) {
		vec4 h = scalp(q);
		c = mix(c, h.rgb, h.a);
		rough = mix(rough, 0.62, h.a);
		spec = mix(spec, 0.16, h.a);
		rim = mix(rim, 0.14, h.a);
		back = mix(back, hair_col * 0.4, h.a);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
	EMISSION = pow(clamp(skin_col, 0.0, 1.0), vec3(2.2)) * clamp(glow, 0.0, 0.3);
	}
}
"""
