# The Cursed Djinn's head (djinn_demon.gd): a big bald blue man behind black sunglasses. The shared men's skull and face
# (man_face.gd) with a square jaw, and on it:
#   - a heavy brow, one side of it cocked over the glasses, lines in the forehead above that one;
#   - a cocky grin, one smooth curve from corner to corner, his left end longer and higher, open on his upper teeth, one of
#     them steel; the cheek bunched up over it;
#   - a thick neck with two rolls at the nape; small crumpled ears;
#   - black wraparound glasses: two deep lenses in a thick frame, steel hinges, broad arms back over the ears. A slide of
#     light crosses the lenses every few seconds (djinn_demon_look.gd LENS);
#   - the curse's cracks over the right side of his skull and down behind the ear (CRACKS).
# Built in rest space, skinned to the head bone (the neck shared with the chest); the crown rides hull().
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns fit the same)
const DC := HEAD_C
const EYE := MF.EYE
const EYE_W := 0.0225
const NOSE_Y := MF.NOSE_Y
const MOUTH_Y := -0.0715
const FACE := {"eye": MF.EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": 0.034, "jaw": 0.13, "nose": 0.82, "chin": 0.002}

# The grin: its corners (XR his right, XL his left, heights from MOUTH_Y), the line's height at the middle, how far the
# lips part and from where to where (0 his right corner .. 1 his left), the lips' thickness.
const XR := -0.0305
const YR := 0.0004
const XL := 0.0435
const YL := 0.0150
const Y0 := -0.0046
const GAP := 0.0108
const G0 := 0.1
const G1 := 0.97
const UP := 0.0042
const LOW := 0.0062

# The cracks: [how wide, then points (round the head from his front, + his left; up, both in radians)]
const CRACKS := [
	[1.0, Vector2(-2.35, -0.20), Vector2(-2.02, 0.08), Vector2(-1.72, 0.24), Vector2(-1.50, 0.20), Vector2(-1.26, 0.46), Vector2(-0.98, 0.50), Vector2(-0.80, 0.74), Vector2(-0.52, 0.72), Vector2(-0.34, 0.90)],
	[0.7, Vector2(-1.50, 0.20), Vector2(-1.24, 0.17), Vector2(-1.06, 0.27), Vector2(-0.86, 0.22)],
	[0.8, Vector2(-1.26, 0.46), Vector2(-1.52, 0.66), Vector2(-1.66, 0.94), Vector2(-2.10, 1.05)],
	[0.55, Vector2(-0.80, 0.74), Vector2(-0.96, 1.0), Vector2(-0.70, 1.20)],
	[0.7, Vector2(-2.02, 0.08), Vector2(-2.24, 0.36), Vector2(-2.58, 0.42), Vector2(-2.80, 0.68)],
	[0.5, Vector2(-0.98, 0.50), Vector2(-0.76, 0.42), Vector2(-0.60, 0.48)],
]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, skin_hex: String) -> void:
	K.put(sk, "DjinnDemon_Skin", _skin_mesh(), material(skin_hex))
	K.put(sk, "DjinnDemon_Shades", shades_mesh(), Q.gear())


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["skin_pts"] as PackedVector3Array):
		if p.y > 1.97:
			out.append(to_bone * p)
	_cache["hull"] = out
	return out


static func surface(dir: Vector3) -> Vector3:
	return DC + _head_r(dir.normalized())


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func _dir(az: float, e: float) -> Vector3:
	return Vector3(sin(az) * cos(e), sin(e), cos(az) * cos(e))


# n + 1 values from lo to hi, spaced 1 / dens(value) apart.
static func _spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 800
	var cum := [0.0]
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(lerpf(lo, hi, (k + 0.5) / steps))))
	var out := []
	var kk := 0
	for i in n + 1:
		var want := float(cum[steps]) * i / n
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var f := clampf((want - float(cum[kk])) / maxf(float(cum[kk + 1]) - float(cum[kk]), 1e-9), 0.0, 1.0)
		out.append(lerpf(lo, hi, (kk + f) / steps))
	return out


# ---------------- the grin (the same curves are in FACE_GLSL) ----------------

# The line's parabola through the two corners and the middle: y = MOUTH_Y + Y0 + b x + c x^2.
static func _bc() -> Vector2:
	var a := YR - Y0
	var d := YL - Y0
	var c := (a / XR - d / XL) / (XR - XL)
	return Vector2(a / XR - c * XR, c)


static func _t(x: float) -> float:
	return clampf((x - XR) / (XL - XR), 0.0, 1.0)


static func line(x: float) -> float:
	var bc := _bc()
	var xx := clampf(x, XR, XL)
	return MOUTH_Y + Y0 + bc.x * xx + bc.y * xx * xx


# The four edges at x: the upper lip's top and bottom, the lower lip's top and bottom.
static func edges(x: float) -> Vector4:
	var t := _t(x)
	var y := line(x)
	var u := clampf((t - G0) / (G1 - G0), 0.0, 1.0)
	var g := GAP * pow(4.0 * u * (1.0 - u), 0.9) * (0.72 + 0.56 * u)
	var full := pow(maxf(4.0 * t * (1.0 - t), 0.0), 0.6)
	var iu := y + g * 0.4
	var il := y - g * 0.6
	return Vector4(iu + UP * full, iu, il, il - LOW * full)


# The fold from the nose's wing round the corner of the mouth, as three points.
static func fold(left: bool) -> Array:
	var cx := XL if left else -XR
	var cy := MOUTH_Y + (YL if left else YR)
	return [Vector2(0.019, NOSE_Y - 0.001), Vector2(cx + 0.0035, NOSE_Y - 0.007), Vector2(cx + 0.0105, cy - 0.011)]


static func _fold_d(p: Vector2, f: Array) -> Vector2:
	var best := Vector2(1.0, 0.0)
	var a: Vector2 = f[0]
	for i in 6:
		var t := (i + 1) / 6.0
		var c := (f[0] as Vector2) * (1.0 - t) * (1.0 - t) + (f[1] as Vector2) * 2.0 * t * (1.0 - t) + (f[2] as Vector2) * t * t
		var h := clampf((p - a).dot(c - a) / (c - a).length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + (c - a) * h)
		if d < best.x:
			best = Vector2(d, (i + h) / 6.0)
		a = c
	return best


static func _mouth_z(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var z := 0.0
	var e := edges(x)
	var t := _t(x)
	var inm := smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.9, t) * smoothstep(0.0, 0.75, pow(maxf(4.0 * t * (1.0 - t), 0.0), 0.6))
	var hu := maxf((e.x - e.y) * 0.5, 0.0008)
	var hl := maxf((e.z - e.w) * 0.5, 0.0008)
	z += 0.0023 * exp(-pow((y - e.y - hu) / (hu + 0.0016), 2.0)) * inm
	z += 0.003 * exp(-pow((y - e.z + hl) / (hl + 0.0022), 2.0)) * inm
	var g := e.y - e.z
	if g > 0.0:
		z -= 0.0012 * smoothstep(0.0, 0.003, g) * (1.0 - smoothstep(0.0, g * 0.5 + 0.0014, absf(y - (e.y + e.z) * 0.5))) * inm
	# the corners tucked in, the dent under the lower lip
	z -= 0.0024 * g2(x - XL - 0.001, y - line(XL), 0.0055, 0.005)
	z -= 0.0013 * g2(x - XR + 0.001, y - line(XR), 0.005, 0.0046)
	z -= 0.0018 * g2(x - 0.003, y - edges(0.003).w + 0.005, 0.018, 0.004)
	# the cheek bunched up over the high corner, the other a little
	z += 0.0062 * g2(x - 0.053, y + 0.03, 0.02, 0.0165) + 0.002 * g2(x + 0.05, y + 0.035, 0.018, 0.015)
	var left := x > 0.0
	var fd := _fold_d(Vector2(absf(x), y), fold(left))
	z -= (0.0024 if left else 0.0013) * exp(-pow(fd.x / 0.004, 2.0)) * sin(PI * clampf(fd.y * 0.86 + 0.1, 0.0, 1.0))
	return z


# The heavy brow over the glasses: his left one cocked, with the forehead's lines pushed up over it.
static func _brow_y(x: float) -> float:
	var ax := absf(x)
	var cock := smoothstep(-0.006, 0.02, x)
	return EYE.y + 0.0235 + cock * (0.0035 + 0.0065 * exp(-pow((ax - 0.05) / 0.022, 2.0))) - (1.0 - cock) * 0.0035 * smoothstep(0.04, 0.008, ax) - 0.9 * maxf(ax - 0.07, 0.0)


static func _brow_z(p: Vector3) -> float:
	var ax := absf(p.x)
	var dy := p.y - _brow_y(p.x)
	var on := smoothstep(0.002, 0.014, ax) * smoothstep(0.09, 0.07, ax)
	var z := 0.0068 * on * exp(-pow(dy / (0.0115 if dy > 0.0 else 0.0075), 2.0))
	z -= 0.0022 * exp(-pow((p.x + 0.002 - 0.006 * signf(p.x)) / 0.0022, 2.0)) * exp(-pow((p.y - EYE.y - 0.024) / 0.011, 2.0))
	for k in 3:
		var yl := _brow_y(p.x) + 0.0185 + 0.0115 * k
		z -= 0.0013 * exp(-pow((p.y - yl) / 0.002, 2.0)) * smoothstep(0.004, 0.02, p.x) * smoothstep(0.072, 0.05, p.x)
	return z


# The head's surface (the skin) the way `d` points (from HEAD_C).
static func _head_r(d: Vector3) -> Vector3:
	var p := MF.surface(d, FACE)
	# (the skin's lowest rows stop inside the figure's neck instead of running on down it)
	var nz := p.z + DC.z - M.neck_zc(p.y + DC.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	if d.z > 0.0:
		p.z += (_mouth_z(p) + _brow_z(p)) * smoothstep(0.25, 0.75, d.z)
	return p


# ---------------- the head: skin, ears, neck ----------------

# His neck is the figure's, thicker above any collar, flaring out to the skull behind, with two rolls at the nape.
static func _neck_k(y: float, back_t: float) -> float:
	var k := 1.0 + 0.135 * smoothstep(1.9, 1.965, y)
	k *= 1.0 + 0.16 * smoothstep(1.955, 2.035, y) * smoothstep(-0.55, 0.6, back_t)
	var b := smoothstep(0.15, 0.75, back_t)
	return k + b * (0.055 * exp(-pow((y - 1.992) / 0.0095, 2.0)) + 0.06 * exp(-pow((y - 2.02) / 0.0095, 2.0)))


static func neck_skin(y: float) -> float:
	return maxf(K.curve(M.NECK, minf(y, 2.04)) * _neck_k(y, -1.0), M.neck_base_r(y) if y < 1.94 else 0.0)


static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 0, 1), Q.P_SKIN)
	# rows closest through the face (and closer still at the mouth and the brow), columns closest at the front
	var ths := _spread(53, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.2 * smoothstep(0.25, 0.5, th) * smoothstep(2.25, 1.95, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) + 1.8 * exp(-pow((th - 1.82) / 0.13, 2.0)))
	var phs := _spread(58, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 58:
			var ph: float = phs[j]
			var p: Vector3 = DC + _head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["skin_pts"] = pts
	for s: float in [-1.0, 1.0]:
		_ear(b, s)
	# the neck, down into the torso's sheath
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 0, 1, 0.5), Q.P_SKIN)
	var ys := []
	var y := 1.84
	while y < 2.056:
		ys.append(y)
		y += lerpf(0.02, 0.0052, smoothstep(1.955, 1.975, y))
	var rings := []
	for yy: float in ys:
		var ring := []
		for j in 30:
			var a := TAU * j / 30.0
			var k := _neck_k(yy, -sin(a))
			var q := M.neck_point(minf(yy, 2.04), a)
			var zc := M.neck_zc(yy)
			ring.append(Vector3(q.x * k, yy, zc + (q.z - M.neck_zc(minf(yy, 2.04))) * k))
		rings.append(ring)
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in range(base, b.v.size()):
		# (the jaw's shade on his throat, the creases between the rolls)
		var p: Vector3 = b.v[i]
		var back := smoothstep(0.02, -0.05, p.z)
		var li := lerpf(1.0 - 0.38 * smoothstep(1.95, 1.985, p.y) * smoothstep(0.0, 0.05, p.z), 1.0, back)
		li *= 1.0 - 0.34 * back * (exp(-pow((p.y - 2.006) / 0.0055, 2.0)) + 0.8 * exp(-pow((p.y - 1.977) / 0.006, 2.0)) + exp(-pow((p.y - 2.037) / 0.007, 2.0)))
		b.col[i] = Color(li, 0, 1, 0.5)
	_cache["skin"] = b.commit()
	return _cache["skin"]


# An ear, close to the skull, a little thick like a fighter's: the rolled rim from over the hole round the top and down
# behind to the lobe, a groove inside it, the second fold, the deep bowl, and the small flap in front of the hole.
static func _ear(b, s: float) -> void:
	var c := DC + MF.EAR * Vector3(s, 1, 1) + Vector3(0.0035 * s, 0.001, -0.001)
	var out := Vector3(s, 0.0, 0.34).normalized()
	var up := Vector3(0.0, 1.0, -0.24).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.group()
	var base: int = b.v.size()
	var rows := []
	var cols := []
	for i in 12:
		var th := PI * i / 11.0
		var row := []
		for j in 18:
			# (most columns on the side that is seen, few behind)
			var ph := PI * (j + 0.5) / 14.0 if j < 14 else PI + PI * (j - 13.0) / 5.0
			var d := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
			var u := d.x * s
			var v := d.y
			var w := d.z
			var lobe := lerpf(0.7, 1.0, smoothstep(-0.9, 0.1, v))
			var rr := v * v + w * w
			var face := smoothstep(0.0, 0.35, u)
			# (round its middle: 0 straight up, + toward his face)
			var an := atan2(w, v)
			var curl := smoothstep(1.75, 1.2, an) * smoothstep(-2.7, -2.1, an)
			var rim := 0.0036 * exp(-pow((rr - 0.80) / 0.15, 2.0)) * curl
			var groove := 0.0040 * exp(-pow((rr - 0.50) / 0.13, 2.0)) * curl * smoothstep(1.3, 0.6, an)
			var r2 := Vector2(v + 0.10, w - 0.10).length()
			var fold := 0.0034 * exp(-pow((r2 - 0.50) / 0.11, 2.0)) * smoothstep(0.5, -0.3, an) * smoothstep(-2.9, -2.2, an)
			var bowl := 0.0125 * smoothstep(0.50, 0.16, r2)
			var flap := 0.0060 * g2(v + 0.12, w - 0.60, 0.20, 0.15)
			var hgt := (rim - groove + fold - bowl + flap) * face
			row.append(c + out * (u * 0.0125 + hgt + 0.0030 - 0.0038 * w - 0.0050 * smoothstep(-0.2, -1.0, v)) + up * (v * 0.0325) + fwd * (w * 0.0200 * lobe))
			cols.append(Color(1.0 - 0.62 * clampf((groove * 1.9 + bowl * 0.95 - flap) / 0.0098, 0.0, 1.0) * face, 0.38 + 0.3 * clampf((groove + bowl) / 0.01, 0.0, 1.0) - 0.25 * clampf((rim + fold) / 0.003, 0.0, 1.0), 1, 0.5))
		rows.append(row)
	# (outward from behind the hollow, which is deeper than the ear's middle)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c + out * 0.016, true)
	for i in cols.size():
		b.col[base + i] = cols[i]


# ---------------- the glasses ----------------
# One wraparound sheet, columns by the angle round his head, each from the lower edge to the upper; its distance from his
# face smoothed along it, so it never touches brow, nose or cheek. Two deep lenses that sweep up to the temples.
const SHADE_AZ := 1.24
const COLS := 33
const ROWS := 5
const THICK := 0.0026


static func _az(i: int) -> float:
	var u := float(i) / (COLS - 1) * 2.0 - 1.0
	return SHADE_AZ * signf(u) * pow(absf(u), 1.3)


static func _top(az: float) -> float:
	var t := absf(az) / SHADE_AZ
	return EYE.y + 0.0155 + 0.0045 * t - 0.002 * exp(-pow(az / 0.07, 2.0))


static func _bot(az: float) -> float:
	var t := absf(az) / SHADE_AZ
	var bx := absf(sin(az)) * 0.15
	var notch := exp(-pow(bx / 0.0105, 2.0))
	var deep := smoothstep(0.012, 0.03, bx)
	return EYE.y - 0.0095 - 0.0145 * deep * (1.0 - smoothstep(0.3, 1.0, t)) + 0.0155 * notch + 0.0075 * smoothstep(0.45, 1.0, t)


static func _face_rh(az: float, y: float) -> float:
	var dir := Vector3(sin(az), 0.0, cos(az))
	var lo := -1.2
	var hi := 1.2
	for k in 16:
		var mid := (lo + hi) * 0.5
		if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < y:
			lo = mid
		else:
			hi = mid
	var e := (lo + hi) * 0.5
	var p := _head_r(dir * cos(e) + Vector3.UP * sin(e))
	return Vector2(p.x, p.z).length()


static func _radii() -> Array:
	if _cache.has("radii"):
		return _cache["radii"]
	var need := []
	for i in COLS:
		var az := _az(i)
		var m := 0.0
		for k in 6:
			m = maxf(m, _face_rh(az, lerpf(_bot(az) - 0.003, _top(az) + 0.002, k / 5.0)))
		need.append(m + THICK + lerpf(0.0016, 0.0062, smoothstep(0.06, 0.5, absf(az) / SHADE_AZ)))
	var r := need.duplicate()
	for pass_i in 5:
		for it in 7:
			var nr := r.duplicate()
			for i in range(1, COLS - 1):
				nr[i] = 0.25 * float(r[i - 1]) + 0.5 * float(r[i]) + 0.25 * float(r[i + 1])
			r = nr
		for i in COLS:
			r[i] = maxf(float(r[i]), float(need[i]))
	_cache["radii"] = r
	return r


static func _shade(i: int, v: float, inner: float) -> Vector3:
	var az := _az(i)
	var y := lerpf(_bot(az), _top(az), v)
	var rr := float(_radii()[i]) - 0.004 * (1.0 - v) + 0.0016 * sin(PI * v) - inner
	return DC + Vector3(sin(az) * rr, y, cos(az) * rr)


static func shades_mesh() -> ArrayMesh:
	if _cache.has("shades"):
		return _cache["shades"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for side in 2:
		var rows := []
		for i in COLS:
			var row := []
			for k in ROWS:
				row.append(_shade(i, float(k) / (ROWS - 1), 0.0 if side == 0 else THICK))
			rows.append(row)
		b.group()
		b.paint(Color(1, 1, 1, 1.0 if side == 0 else 0.5), Q.LENS)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - DC.z) * (1.0 if side == 0 else -1.0))
	# the frame: a thick bar along the top, a thinner one under the lenses, closed at the temples
	b.paint(Color(1, 1, 1, 1), Q.FRAME)
	var loop := []
	for i in COLS:
		loop.append(_shade(i, 1.0, THICK * 0.5))
	var low := []
	for i in COLS:
		low.append(_shade(COLS - 1 - i, 0.0, THICK * 0.5))
	b.group()
	b.sweep(loop, Vector3.UP, 8, func(_i: int, j: int) -> Vector2:
		var a := TAU * (j + 0.5) / 8.0
		return Vector2(cos(a) * 0.0032, sin(a) * 0.0042))
	b.group()
	b.round_tube(low, Vector3.UP, 6, func(_t: float) -> float: return 0.0023)
	for s: float in [-1.0, 1.0]:
		var i0 := COLS - 1 if s > 0.0 else 0
		# the end piece, its steel hinge, and the arm back over the ear
		b.paint(Color(1, 1, 1, 1), Q.FRAME)
		b.group()
		b.sweep([_shade(i0, -0.08, THICK * 0.5), _shade(i0, 0.5, THICK * 0.5), _shade(i0, 1.1, THICK * 0.5)], Vector3(s, 0, 0), 6, func(_i: int, j: int) -> Vector2:
			return Vector2(cos(TAU * j / 6.0), sin(TAU * j / 6.0)) * 0.0038)
		var a0 := _shade(i0, 0.66, THICK * 0.4)
		var pts := [a0]
		for e: Array in [[1.36, 0.0165, 0.0052], [1.52, 0.0145, 0.005], [1.68, 0.0125, 0.0045], [1.83, 0.008, 0.0065], [1.97, -0.006, 0.0065], [2.06, -0.022, 0.0055]]:
			var az: float = float(e[0]) * s
			var rh := _face_rh(az, e[1]) + float(e[2])
			pts.append(DC + Vector3(sin(az) * rh, e[1], cos(az) * rh))
		var path := K.spline(pts, 20)
		b.group()
		b.sweep(path, Vector3.UP, 8, func(ii: int, j: int) -> Vector2:
			var t := float(ii) / 20.0
			var a := TAU * (j + 0.5) / 8.0
			return Vector2(cos(a) * 0.0017, sin(a) * lerpf(0.0078, 0.0038, smoothstep(0.1, 0.9, t))))
		b.paint(Color(1, 0, 0), Q.STEEL)
		for k in 2:
			var h: Vector3 = path[2] + Vector3(0, 0.0032 - 0.0064 * k, 0)
			Q.rivet(b, h + Vector3(s, 0, 0.35).normalized() * 0.0022, Vector3(s, 0, 0.35), 0.0019)
	_cache["shades"] = b.commit()
	return _cache["shades"]


# ---------------- the paint ----------------

static func material(skin_hex: String) -> ShaderMaterial:
	if not _cache.has("code"):
		var bc := _bc()
		var c := "const vec3 DC = vec3(%.5f, %.5f, %.5f);\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\n" \
				% [DC.x, DC.y, DC.z, EYE.x, EYE.y, NOSE_Y, MOUTH_Y]
		c += "const float XR = %.5f;\nconst float XL = %.5f;\nconst float LB = %.6f;\nconst float LC = %.6f;\nconst float LY = %.6f;\n" % [XR, XL, bc.x, bc.y, MOUTH_Y + Y0]
		c += "const float GAP = %.5f;\nconst float G0 = %.4f;\nconst float G1 = %.4f;\nconst float LUP = %.5f;\nconst float LLO = %.5f;\n" % [GAP, G0, G1, UP, LOW]
		for left: bool in [true, false]:
			for i in 3:
				var f: Vector2 = fold(left)[i]
				c += "const vec2 F%s%d = vec2(%.5f, %.5f);\n" % ["L" if left else "R", i, f.x, f.y]
		_cache["code"] = c + FACE_FNS
		_cache["segs"] = Q.forks(CRACKS, func(az: float, e: float) -> Vector3: return surface(_dir(az, e)), 0.0021)
	return Q.skin("head", skin_hex, _cache["segs"], _cache["code"], FACE_GLSL)


const FACE_FNS := """
float mt(float x) { return clamp((x - XR) / (XL - XR), 0.0, 1.0); }
float mline(float x) { float xx = clamp(x, XR, XL); return LY + LB * xx + LC * xx * xx; }
vec4 edges(float x) {
	float t = mt(x);
	float y = mline(x);
	float u = clamp((t - G0) / (G1 - G0), 0.0, 1.0);
	float g = GAP * pw(4.0 * u * (1.0 - u), 0.9) * (0.72 + 0.56 * u);
	float full = pw(max(4.0 * t * (1.0 - t), 0.0), 0.6);
	float iu = y + g * 0.4;
	float il = y - g * 0.6;
	return vec4(iu + LUP * full, iu, il, il - LLO * full);
}
vec2 fold_d(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 best = vec2(1.0, 0.0);
	vec2 q0 = a;
	for (int i = 1; i <= 6; i++) {
		float t = float(i) / 6.0;
		vec2 q1 = a * (1.0 - t) * (1.0 - t) + b * 2.0 * t * (1.0 - t) + c * t * t;
		vec2 d = q1 - q0;
		float h = clamp(dot(p - q0, d) / dot(d, d), 0.0, 1.0);
		float l = length(p - q0 - d * h);
		if (l < best.x) { best = vec2(l, (float(i) - 1.0 + h) / 6.0); }
		q0 = q1;
	}
	return best;
}
float brow_y(float x) {
	float ax = abs(x);
	float cock = smoothstep(-0.006, 0.02, x);
	return EYE.y + 0.0235 + cock * (0.0035 + 0.0065 * gs(ax - 0.05, 0.022)) - (1.0 - cock) * 0.0035 * smoothstep(0.04, 0.008, ax) - 0.9 * max(ax - 0.07, 0.0);
}
"""

# (pasted into djinn_demon_look.gd's skin shader: c the skin's color so far, rough, spec, h)
const FACE_GLSL := """
	vec2 f = rp.xy - DC.xy;
	float fx = abs(f.x);
	float on_face = step(0.75, vc.a) * smoothstep(0.02, 0.045, rp.z - DC.z);
	vec4 le = edges(f.x);
	float mtt = mt(f.x);
	float in_m = smoothstep(0.0, 0.03, mtt) * smoothstep(1.0, 0.97, mtt) * step(XR, f.x) * step(f.x, XL) * on_face;
	float gap = le.y - le.z;
	float w_in = soft_in(f.y - le.y, 0.0002) * soft_in(le.z - f.y, 0.0002) * in_m * smoothstep(0.0002, 0.0012, gap);
	float w_up = soft_in(f.y - le.x, 0.0004) * inside(le.y - f.y) * in_m;
	float w_lo = soft_in(le.w - f.y, 0.0006) * inside(f.y - le.z) * in_m;
	if (on_face > 0.0) {
		// the sides of the face and the temples turn away, the cheekbones, nose and chin catch the light
		c = mix(c, deep, 0.30 * smoothstep(0.07, 0.11, fx) * smoothstep(0.02, -0.07, f.y) * on_face);
		vec3 hi = c * vec3(1.26, 1.2, 1.08);
		c = mix(c, hi, on_face * (0.55 * gs(f.x, 0.0055) * gs(f.y + 0.006, 0.026) + 0.5 * gs(f.x, 0.008) * gs(f.y - NOSE_Y - 0.003, 0.006)
				+ 0.45 * gs(fx - 0.07, 0.02) * gs(f.y + 0.012 - 0.2 * (fx - 0.062), 0.009) + 0.35 * gs(f.x, 0.02) * gs(f.y + 0.103, 0.01)
				+ 0.35 * gs(f.x, 0.05) * gs(f.y - 0.066, 0.02)));
		// stubble: none. The shadow over a clean jaw, a shade cooler
		c = mix(c, c * vec3(0.82, 0.84, 0.92), on_face * smoothstep(-0.045, -0.085, f.y) * 0.55);
		// the nose: under its tip, the nostrils, the creases round its wings
		c *= 1.0 - 0.22 * on_face * gs(f.x, 0.012) * gs(f.y - NOSE_Y + 0.0105, 0.003);
		vec2 nq = vec2(fx, f.y) - vec2(0.0104, NOSE_Y - 0.0074);
		nq = vec2(nq.x * 0.94 + nq.y * 0.34, -nq.x * 0.34 + nq.y * 0.94);
		float nd = length(nq / vec2(0.0046, 0.0021)) - 1.0;
		c = mix(c, deep * 0.42, on_face * smoothstep(0.35, -0.2, nd) * 0.8);
		float wing = length((vec2(fx, f.y) - vec2(0.0162, NOSE_Y - 0.0032)) / vec2(0.0082, 0.007));
		c = mix(c, deep, on_face * 0.5 * gs(wing - 1.08, 0.17) * smoothstep(0.017, 0.022, fx) * smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.004, f.y));
		// the brows: short thick hair, near black, one cocked; the lines over that one
		float bt = (fx - 0.0115) / 0.054;
		float bw = 0.0056 * smoothstep(-0.02, 0.14, bt) * mix(1.0, 0.38, smoothstep(0.45, 1.0, bt));
		float by = f.y - brow_y(f.x) + 0.001;
		float hair = vn(vec3(f.x * 900.0 + by * 700.0 * sign(f.x), by * 260.0, 3.0));
		float brow = smoothstep(1.15, 0.6, abs(by) / max(bw, 0.0006) + 0.55 * (hair - 0.5)) * smoothstep(0.0, 0.05, bt) * smoothstep(1.02, 0.86, bt);
		c = mix(c, mix(vec3(0.03, 0.035, 0.085), vec3(0.075, 0.09, 0.19), hair), brow * 0.93 * on_face);
		rough = mix(rough, 0.7, brow);
		for (int k = 0; k < 3; k++) {
			float yl = f.y - brow_y(f.x) - 0.0185 - 0.0115 * float(k);
			c = mix(c, deep, on_face * 0.55 * gs(yl, 0.0013) * smoothstep(0.004, 0.02, f.x) * smoothstep(0.072, 0.05, f.x));
		}
		c = mix(c, deep, on_face * 0.6 * gs(f.x + 0.002 - 0.006 * sign(f.x), 0.0016) * gs(f.y - EYE.y - 0.024, 0.01));
		// shade under the glasses, and the dark behind them
		c = mix(c, deep * 0.7, on_face * 0.8 * smoothstep(-0.027, -0.012, f.y) * smoothstep(0.024, 0.015, f.y) * smoothstep(0.012, 0.022, fx));
	}
	if (w_in > 0.0) {
		// his teeth, one of them steel, in shade toward the corners and under the lip
		float tx = abs(f.x - 0.0012);
		float n0 = 0.0; float n1 = 0.0100; float len = 0.0118; float tone = 1.0;
		if (tx > 0.0100) { n0 = 0.0100; n1 = 0.0180; len = 0.0113; tone = 0.975; }
		if (tx > 0.0180) { n0 = 0.0180; n1 = 0.0262; len = 0.0126; tone = 0.95; }
		if (tx > 0.0262) { n0 = 0.0262; n1 = 0.0330; len = 0.0106; tone = 0.9; }
		if (tx > 0.0330) { n0 = 0.0330; n1 = 0.0390; len = 0.0098; tone = 0.85; }
		if (tx > 0.0390) { n0 = 0.0390; n1 = 0.0450; len = 0.0092; tone = 0.8; }
		float tu = (tx - n0) / (n1 - n0);
		vec3 tooth = vec3(0.90, 0.88, 0.82) * tone * (1.0 - 0.1 * pw(tu * 2.0 - 1.0, 3.0));
		if (n0 > 0.017 && n0 < 0.019 && f.x > 0.0) {
			float sh = clamp((le.y - f.y) / 0.010, 0.0, 1.0);
			tooth = mix(vec3(0.20, 0.23, 0.29), vec3(0.80, 0.88, 0.98), smoothstep(0.28, 0.40, sh) * smoothstep(0.62, 0.45, sh));
			tooth += vec3(0.25) * gs(tu - 0.3, 0.10);
		}
		tooth *= 1.0 - 0.42 * gs(min(tx - n0, n1 - tx), 0.00045);
		float yb = le.y + 0.0012 - len + 0.0016 * pw(tu * 2.0 - 1.0, 2.5);
		vec3 dark = vec3(0.05, 0.02, 0.06);
		vec3 ic = mix(dark, tooth, smoothstep(-0.0003, 0.0003, f.y - yb));
		ic *= 1.0 - 0.45 * smoothstep(0.0028, 0.0, le.y - f.y);
		ic = mix(ic, dark, smoothstep(0.88, 0.99, mtt) * 0.7 + smoothstep(0.2, 0.08, mtt) * 0.75);
		c = mix(c, ic, w_in);
		rough = mix(rough, 0.25, w_in);
	}
	vec3 lip = skin_col * vec3(0.74, 0.44, 0.72);
	c = mix(c, lip * (0.8 + 0.2 * smoothstep(le.y, le.x, f.y)), w_up * 0.75);
	c = mix(c, lip * mix(0.85, 1.25, gs(f.y - (le.z + le.w) * 0.5 - 0.0004, 0.0018)), w_lo * 0.75);
	rough = mix(rough, 0.36, max(w_lo, w_up));
	c = mix(c, vec3(0.05, 0.02, 0.07), band(f.y - mline(f.x), 0.0005) * in_m * (1.0 - smoothstep(0.0004, 0.0016, gap)) * 0.75);
	if (on_face > 0.0) {
		vec2 cl = vec2(f.x - XL, f.y - mline(XL));
		vec2 cr = vec2(f.x - XR, f.y - mline(XR));
		c = mix(c, deep * 0.6, on_face * clamp(0.6 * gs(length(cl), 0.003) + 0.35 * gs(length(cl - vec2(0.002, 0.0)), 0.006) + 0.5 * gs(length(cr), 0.0026), 0.0, 1.0));
		vec2 fd = f.x > 0.0 ? fold_d(vec2(fx, f.y), FL0, FL1, FL2) : fold_d(vec2(fx, f.y), FR0, FR1, FR2);
		c = mix(c, deep * 0.9, on_face * (f.x > 0.0 ? 0.62 : 0.4) * gs(fd.x, 0.0021) * sin(3.1416 * clamp(fd.y * 0.86 + 0.1, 0.0, 1.0)));
		c = mix(c, c * vec3(1.2, 1.15, 1.06), on_face * 0.7 * gs(f.x - 0.054, 0.013) * gs(f.y + 0.027, 0.009));
		c = mix(c, deep, on_face * 0.35 * gs(f.x - 0.003, 0.017) * gs(f.y - le.w + 0.004, 0.0032));
	}
"""
