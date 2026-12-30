# The Skunk Diva's head (Dec 17 rebuild from scratch, to the owner's picture: "make her look as close to this as
# possible"). An anthropomorphic skunk, glamorous and wicked-cheeky, her head a little big for the body (a cartoon
# animal's, as ferret_witch_head.gd's):
#   - ONE seamless shell (the union of a few smooth convex parts seen from one middle, C): a round skull, wide fluffy
#     cheeks, a short muzzle ending in a small glossy black nose, a soft U chin. Black fur, a white blaze up the bridge
#     of her nose to the forehead, cream muzzle, cheeks, chin and throat (the throat's cream runs on down her neck to the
#     chest), a mask round her eyes a shade lighter than her black fur under arched black brows (angled down to her nose: sly);
#     all drawn by skunk_fur.gd (SF) so the black and cream match her body exactly;
#   - big glowing teal eyes, heavy lids lined black with a flicked wing and lashes;
#   - an open fanged grin: the mouth a pocket pressed into the shell (straight back, so the shader paints it from the
#     same outline), black lips, two small upper fangs hanging from the roof of her mouth (only their points show
#     below the upper lip), a pink tongue, a smirk higher on her left;
#   - round ears high on the sides of her head, black with a dusky pink inside, poking out of her hair;
#   - her hair: a cap over the skull (its hairline a soft rise out of the fur), a side-swept fringe (a wide WHITE
#     streak on her right falling beside her face to the jaw, black on her left), and the long fall down past her
#     shoulders to mid-back (drape_hair.gd's one sheet, roomier and wavier), its ends cut into wisps in the shader.
# Strands are short, broken wisps (never long parallel lines: they read as wood grain). Colours are written as seen and
# turned linear once; lattice noise uses SF's integer hash. Everything is built at C's scale and drawn GROW times bigger
# (grow()); CUSTOM0 keeps the built points, so every mask in the shader is measured in the shapes below.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const SF = preload("res://scripts/tall/skunk_fur.gd")
const DH = preload("res://scripts/tall/drape_hair.gd")

# The head's middle as built (every part of the shell contains it).
const C := Vector3(0.0, 2.04, 0.02)

const GROW := 1.24
const GROW_Y0 := 1.95
const GROW_Y1 := 1.99
const DROP := 0.022     # and set this much lower (a short neck, her chin close over the ruff)

const P_FUR := 0.0       # the shell and the neck
const P_NOSE := 1.0
const P_EYE := 2.0
const P_TOOTH := 3.0
const P_EAR := 4.0       # COLOR.r: the inner face
const P_HAIR := 5.0      # the cap over her skull
const P_LOCK := 6.0      # a lock: COLOR.rgb its direction (* 0.5 + 0.5), COLOR.a how white; UV.y root to tip
const P_FALL := 7.0      # the long hair (drape_hair.gd's sheet)
const P_LASH := 8.0
const P_TUFT := 9.0      # cream cheek tufts (fur): COLOR.rgb their direction

const EYE := Vector2(0.036, 0.018)   # an eye's middle from C (x out, y up)
const EYE_R := 0.0178
const NOSE_Y := -0.013
const M_W := 0.031                   # the mouth's half width
const M_Y := -0.037                  # its corners' height (from C)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"mask_col": "#2c2b33", "liner_col": "#0c0b0f", "iris_col": "#34dcd2", "iris_dark_col": "#0a5a63",
	"iris_glow_col": "#2ee8d8", "pupil_col": "#061417", "sclera_col": "#f1efe9", "nose_col": "#131116",
	"mouth_col": "#7a2232", "mouth_deep_col": "#2a070e", "tongue_col": "#e07088", "tooth_col": "#f6f2e8",
	"ear_in_col": "#9d9aa3", "hair_col": "#3a3942", "hair_dark_col": "#08080a", "hair_hi_col": "#5e6578",
	"streak_col": "#f3efe8", "streak_dark_col": "#a8a4a8",
}

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D) -> void:
	var mat := material()
	K.put(sk, "SkunkDiva_Head", head_mesh(), mat)
	K.put(sk, "SkunkDiva_Hair", fall_mesh(), mat)


# Points over the top of her head and hair (the cap, never the ears or the fringe's loose locks) in head-bone space.
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	var hy := grow(C).y + 0.05
	for p: Vector3 in (_cache["cap_pts"] as PackedVector3Array):
		var q := grow(p)
		if q.y > hy:
			out.append(to_bone * q)
	_cache["hull"] = out
	return out


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func smax(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	return lerpf(b, a, h) + k * h * (1.0 - h)


# n + 1 values from lo to hi, spaced 1 / dens(value) apart.
static func spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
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


# A grid of rows (each a closed loop if wrap), each vertex its own colour, ONE winding for all of it chosen by a vote
# against out(p).
static func grid_col(b, rows: Array, cols: Array, out: Callable, wrap := true) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	var part: float = b.cur_part
	for i in rows.size():
		for j in n:
			b.paint(cols[i][j] if cols.size() > 0 else b.cur_col, part)
			b.add(rows[i][j], Vector2(float(j) / maxf(n - 1, 1), float(i) / maxf(rows.size() - 1, 1)))
	var ncols := n if wrap else n - 1
	var vote := 0.0
	for i in rows.size() - 1:
		for j in ncols:
			var j2 := (j + 1) % n
			var a: Vector3 = rows[i][j]
			var bb: Vector3 = rows[i][j2]
			var c: Vector3 = rows[i + 1][j2]
			var o: Vector3 = out.call((a + bb + c) / 3.0)
			vote += signf((bb - a).cross(c - a).dot(o)) * (bb - a).cross(c - a).length()
	for i in rows.size() - 1:
		for j in ncols:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			if vote > 0.0:
				b.idx.append_array([a, c, bb, a, d, c])
			else:
				b.idx.append_array([a, bb, c, a, c, d])


static func blob_fixed(b, c: Vector3, lat: int, lon: int, surf: Callable) -> void:
	var rows := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		for j in lon:
			var ph := TAU * float(j) / lon
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	grid_col(b, rows, [], func(p: Vector3) -> Vector3: return p - c, true)


# The drawn point: GROW times the built one about a point in the neck (and DROP lower), easing in between GROW_Y0 and GROW_Y1.
static func grow(p: Vector3) -> Vector3:
	var pv := Vector3(0.0, GROW_Y0, F.neck_zc(GROW_Y0))
	var k := smoothstep(GROW_Y0, GROW_Y1, p.y)
	return pv + (p - pv) * (1.0 + (GROW - 1.0) * k) - Vector3(0.0, DROP * k, 0.0)


# A mesh grown (if asked) with its rest normals copied into CUSTOM1 (the fur's lie is laid out from them).
static func finish(m: ArrayMesh, grown: bool) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	if grown:
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in vv.size():
			vv[i] = grow(vv[i])
		arr[Mesh.ARRAY_VERTEX] = vv
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return SF.with_rest_normals(tmp)


# ---------------- the head's surface ----------------

# Where a ray from C along d leaves an ellipsoid (centre c, radii r, both from C); C is inside every part.
static func _ell(d: Vector3, c: Vector3, r: Vector3) -> float:
	var dd := d / r
	var cc := c / r
	var a := dd.dot(dd)
	var bq := -2.0 * dd.dot(cc)
	var k := cc.dot(cc) - 1.0
	var disc := maxf(bq * bq - 4.0 * a * k, 0.0)
	return (-bq + sqrt(disc)) / (2.0 * a)


# The muzzle: a short skunk snout, from between the cheeks tapering to a rounded end under the nose (< 1 inside).
# (Dec 18, Ted: the first was pushed in so flat it made her look dim. It now reaches 2.3 cm further forward, the nose
# clearly ahead of her eyes, the cheeks tapering into it; round 6 trimmed half a centimetre off round 5's 2.8 cm,
# Ted: "just a tiny bit too long".)
static func _muzzle_f(q: Vector3) -> float:
	var tz := clampf(q.z / 0.145, 0.0, 1.0)
	var rx := lerpf(0.042, 0.0175, pow(tz, 0.8))
	var ry := lerpf(0.037, 0.0185, pow(tz, 0.9))
	var yc := lerpf(0.0, -0.019, tz)
	var z := (q.z - 0.0635) / 0.0815
	return pow(absf(q.x) / rx, 2.2) + pow(absf(q.y - yc) / ry, 2.2) + pow(absf(z), 4.0)


# The lower jaw: under the muzzle, rounding to a soft U chin.
static func _jaw_f(q: Vector3) -> float:
	var tz := clampf(q.z / 0.117, 0.0, 1.0)
	var rx := lerpf(0.044, 0.022, pow(tz, 0.85))
	var ry := lerpf(0.045, 0.023, tz)
	var yc := lerpf(-0.035, -0.058, tz)
	var z := (q.z - 0.0465) / 0.0685
	return pow(absf(q.x) / rx, 2.0) + pow(absf(q.y - yc) / ry, 2.0) + pow(absf(z), 3.0)


static func _bis(d: Vector3, f: Callable, hi0: float) -> float:
	var lo := 0.0
	var hi := hi0
	if float(f.call(d * hi)) < 1.0:
		return hi
	for i in 18:
		var m := (lo + hi) * 0.5
		if float(f.call(d * m)) < 1.0:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


# The skull, the throat and the cheeks (no muzzle or jaw: the hair's cap is measured from this).
static func _fast_r(d: Vector3) -> float:
	var r := _ell(d, Vector3(0.0, 0.03, -0.028), Vector3(0.088, 0.086, 0.094))              # the skull: round
	r = smax(r, _ell(d, Vector3(0.0, -0.056, -0.036), Vector3(0.064, 0.064, 0.068)), 0.024)   # the throat, full
	r = smax(r, _ell(d, Vector3(0.044, -0.026, 0.006), Vector3(0.054, 0.05, 0.06)), 0.022)   # her left cheek
	r = smax(r, _ell(d, Vector3(-0.044, -0.026, 0.006), Vector3(0.054, 0.05, 0.06)), 0.022)
	return r


static func _radius(d: Vector3) -> float:
	var r := _fast_r(d)
	r = smax(r, _bis(d, _muzzle_f, 0.3), 0.022)
	r = smax(r, _bis(d, _jaw_f, 0.3), 0.012)
	return r


# Her brows' line (from C) at |x|: low by her nose, arching up and over (a sly, wicked look).
static func brow_y(ax: float) -> float:
	return EYE.y + 0.026 + 0.011 * smoothstep(0.012, 0.05, ax) - 0.004 * smoothstep(0.05, 0.068, ax)


# The surface the way d points (from C): the union, sockets for the eyes, a ridge under each brow, a little stop
# between the eyes, plump whisker pads over the lip.
static func _base(d: Vector3) -> Vector3:
	var p := d * _radius(d)
	if p.z > -0.04:
		var f := smoothstep(-0.04, 0.0, p.z)
		var ax := absf(p.x)
		var push := 0.0
		push -= 0.0075 * g2(ax - EYE.x, p.y - EYE.y, 0.022, 0.018)
		push += 0.003 * g(p.y - brow_y(ax) + 0.002, 0.005) * smoothstep(0.01, 0.02, ax) * smoothstep(0.075, 0.06, ax)
		push -= 0.0025 * g(p.x, 0.011) * g(p.y - EYE.y - 0.006, 0.02)
		push += 0.003 * g2(ax - 0.022, p.y + 0.029, 0.014, 0.009) * smoothstep(0.07, 0.1, p.z)
		p += d * push * f
	return p


# The mouth (shared with the shader's mouth_v): > 0 inside the open grin at face position (x, y) from C, in metres.
static func mouth_top(x: float) -> float:
	var u := clampf(x / M_W, -1.0, 1.0)
	return M_Y + 0.0018 * u - 0.004 * (1.0 - u * u)


static func mouth_v(x: float, y: float) -> float:
	var u := clampf(x / M_W, -1.0, 1.0)
	var k := 1.0 - u * u
	var yc := M_Y + 0.0018 * u
	var yt := yc - 0.004 * k
	var yb := yc - 0.022 * pow(k, 0.6)
	return minf(minf(y - yb, yt - y), M_W - absf(x))


# The surface with the mouth pressed in (straight back: its outline stays where the shader paints it).
static func _surf(d: Vector3) -> Vector3:
	var p := _base(d)
	if p.z > 0.05 and absf(p.x) < M_W + 0.002 and p.y < -0.02:
		var v := mouth_v(p.x, p.y)
		if v > 0.0:
			var dep := 0.022 * smoothstep(0.0, 0.0035, v)
			dep *= 1.0 - 0.5 * g(p.x, 0.015) * smoothstep(-0.05, -0.056, p.y)   # the tongue, forward
			p.z -= dep
	return p


# The base surface at face position (x, y) (from C), the front-facing one.
static func surface_at(x: float, y: float) -> Vector3:
	var d := Vector3(x, y, 0.08).normalized()
	for i in 8:
		var p := _base(d)
		d = (d + Vector3((x - p.x) * 6.0, (y - p.y) * 6.0, 0.0)).normalized()
	return C + _base(d)


static func eye_center(s: float) -> Vector3:
	var rim := surface_at(EYE.x * s, EYE.y)
	return Vector3(EYE.x * s, rim.y, rim.z - 0.0085)


# ---------------- her hair's cap ----------------

# The hairline's elevation (from C) round her head (az 0 her front): over the forehead, down past the temples, behind
# the ears, low at the nape.
static func _hairline(az: float) -> float:
	return K.curve([[0.0, 0.74], [0.9, 0.52], [1.5, 0.08], [2.1, -0.5], [PI, -0.78]], absf(az))


static func _hair_m(d: Vector3) -> float:
	var az := atan2(d.x, d.z)
	var el := asin(clampf(d.y, -1.0, 1.0))
	var hl := _hairline(az)
	return smoothstep(hl - 0.03, hl + 0.1, el)


# How thick her hair stands off her skull: fuller at the sides and over the crown.
static func _cap_t(d: Vector3) -> float:
	var az := atan2(d.x, d.z)
	var el := asin(clampf(d.y, -1.0, 1.0))
	return 0.01 + 0.018 * g(absf(az) - 1.95, 0.8) * g(el - 0.05, 0.6) + 0.006 * g(el - 1.1, 0.4)


# The cap the way d points: off the skull where her hair grows, sunk inside it elsewhere (so it rises out softly).
static func _cap_len(d: Vector3) -> float:
	var m := _hair_m(d)
	return _fast_r(d) + _cap_t(d) * m - 0.012 * (1.0 - m)


# The hair the long fall lies on (never inside her face).
static func _dh_len(d: Vector3) -> float:
	return _fast_r(d) + maxf(_cap_t(d) * _hair_m(d), 0.004)


# A point laid on her hair (or face), `lift` off it.
static func _on(p: Vector3, lift: float) -> Vector3:
	var d := (p - C).normalized()
	return C + d * (maxf(_cap_len(d), _radius(d)) + lift)


# A point pushed out until it is `lift` off her hair (or her face, below the hairline).
static func _over(p: Vector3, lift: float) -> Vector3:
	var rel := p - C
	var d := rel.normalized()
	var need := maxf(_cap_len(d), _radius(d)) + lift
	if rel.length() < need:
		return C + d * need
	return p


# ---------------- the mesh ----------------

static func neck_r(y: float) -> float:
	return maxf(K.curve(F.NECK, clampf(y, 1.84, 2.04)), F.neck_skin_r(clampf(y, 1.84, 2.04))) + 0.0016


static func neck_point(y: float, a: float, d: float) -> Vector3:
	var r := neck_r(y) + d
	return Vector3(cos(a) * r, y, sin(a) * r * 1.05 + F.neck_zc(clampf(y, 1.84, 2.04)))


const ROWS := 42
const COLS := 56
const CAP_ROWS := 16
const CAP_COLS := 40


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 1), P_FUR)
	# rows closest at the mouth, the nose and the eyes; columns closest at the front (the face)
	var ths := spread(ROWS, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.6 * exp(-pow((th - 1.08) / 0.2, 2.0)) + 1.2 * exp(-pow((th - 1.4) / 0.15, 2.0)) \
				+ 2.2 * exp(-pow((th - 1.82) / 0.2, 2.0)))
	var phs := spread(COLS, -PI, PI, func(ph: float) -> float:
		return 1.0 + 3.2 * exp(-pow(ph / 0.55, 2.0)))
	var rows := []
	for th: float in ths:
		var row := []
		for j in COLS:
			var ph: float = phs[j]
			row.append(C + _surf(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	grid_col(b, rows, [], func(p: Vector3) -> Vector3: return p - C, true)
	# the neck: from inside the torso's sheath up inside the throat
	b.group()
	b.use(F.rule())
	b.paint(Color(0, 0, 0, 1), P_FUR)
	var nr := []
	for i in 11:
		var y := lerpf(1.9, 2.05, float(i) / 10.0)
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			var q := neck_point(y, a, 0.015 * smoothstep(1.9, 2.0, y))
			var rel := q - C
			var lim := _radius(rel.normalized()) * 0.96
			if rel.length() > lim:
				q = C + rel.normalized() * lerpf(rel.length(), lim, smoothstep(1.95, 2.0, y))
			ring.append(q)
		nr.append(ring)
	b.tube(nr, false)
	b.use(K.HEAD)
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_EYE)
		var ec := eye_center(s)
		var ax := Vector3(0.3 * s, 0.03, 0.95).normalized()
		var side := Vector3(0, 1, 0).cross(ax).normalized()
		blob_fixed(b, ec, 10, 16, func(dd: Vector3) -> Vector3:
			var q := Vector3(dd.dot(side), dd.y, dd.dot(ax))
			return side * q.x * EYE_R * 1.08 + Vector3.UP * q.y * EYE_R + ax * q.z * EYE_R)
		_lashes(b, s, ec)
		_ear(b, s)
		_tufts(b, s)
	_nose(b)
	_teeth(b)
	_cap(b)
	_fringe(b)
	_cache["head"] = finish(b.commit(), true)
	return _cache["head"]


# The nose: a small glossy button, a rounded triangle wider on top.
static func _nose(b) -> void:
	var tip := surface_at(0.0, NOSE_Y)
	var cen := tip + Vector3(0.0, 0.0015, -0.0035)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_NOSE)
	blob_fixed(b, cen, 9, 16, func(dd: Vector3) -> Vector3:
		var w := 0.0118 * (0.68 + 0.32 * clampf(dd.y * 0.5 + 0.5, 0.0, 1.0))
		return Vector3(dd.x * w, dd.y * 0.0076, dd.z * 0.0088))


# ---------------- her fangs ----------------
# (Round 8, rebuilt from scratch. Ted: the row of regular teeth made her look goofy, and "the canines STILL come from
# the lips". Now only two small upper fangs and nothing else: each hangs from the roof of her mouth a few millimetres
# behind the upper lip, its root running up out of sight inside her head, so only its point shows below the lip, and
# nothing touches the lip. The pocket is pressed into a coarse grid, so its walls are not where mouth_v puts them: near
# the corners its roof IS the lip (the shader's black line runs a long way back along it). So the fangs hang where the
# roof is mouth-coloured, a little under half way out to the corners (as in the picture), and each is placed on the
# shell as built: the lip's front straight ahead of it and the roof straight above it are found by casting rays at the
# shell's triangles.)
# Each fang: [|x| (from C), how far its middle is behind the lip's front (measured at the lower edge of the black
# line)]. Not quite mirrored: the grin is higher on her left and the grid cuts the pocket differently on each side, and
# each is as far out toward its corner and as close behind the lip as the mouth-coloured roof allows.
const FANG_LEFT := Vector2(0.0127, 0.004)
const FANG_RIGHT := Vector2(0.0146, 0.0032)
const FANG_R := 0.0014      # its radius where it leaves the roof (its widest; its root above narrows)
const FANG_SHOW := 0.0038   # how far its point hangs below where its front leaves the roof


static func _teeth(b) -> void:
	# the shell's triangles round the mouth (the shell is the bag's first smoothing group)
	var tris := PackedVector3Array()
	for i in range(0, b.idx.size(), 3):
		var a: int = b.idx[i]
		if b.grp[a] != 0:
			continue
		var q: Vector3 = b.v[a] - C
		if absf(q.x) < 0.045 and q.y < -0.015 and q.y > -0.075 and q.z > 0.04:
			tris.append(b.v[a])
			tris.append(b.v[b.idx[i + 1]])
			tris.append(b.v[b.idx[i + 2]])
	for s: float in [-1.0, 1.0]:
		_fang(b, s, tris)


# How far along a ray the nearest of the triangles is (-1 if none).
static func _cast(tris: PackedVector3Array, from: Vector3, dir: Vector3) -> float:
	var best := -1.0
	for i in range(0, tris.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(from, dir, tris[i], tris[i + 1], tris[i + 2])
		if hit != null:
			var d := ((hit as Vector3) - from).length()
			if best < 0.0 or d < best:
				best = d
	return best


# The height of the roof of her mouth straight above face position (x, z) (from C).
static func _roof(tris: PackedVector3Array, x: float, z: float) -> float:
	var top := mouth_top(x)
	var y0 := top - 0.004
	var up := _cast(tris, C + Vector3(x, y0, z), Vector3.UP)
	if up < 0.0 or y0 + up > top + 0.002:
		return top - 0.002
	return y0 + up


# A fang on side s: a round tooth, widest where it leaves the roof, its sides bowing a little as it narrows to a point;
# its root runs on up into her head, its front curves a little forward and its point a little back (and in toward her
# middle). UV.y runs root 0 .. point 1 (it leaves the roof a third of the way along): the shader shades it by that.
static func _fang(b, s: float, tris: PackedVector3Array) -> void:
	var at: Vector2 = FANG_LEFT if s > 0.0 else FANG_RIGHT
	var x := at.x * s
	var top := mouth_top(x)
	var ahead := _cast(tris, C + Vector3(x, top - 0.0006, 0.2), Vector3.FORWARD)
	var zc := (0.2 - ahead if ahead >= 0.0 else surface_at(x, top).z - C.z - 0.004) - at.y
	var yr := _roof(tris, x, zc)
	var j := C + Vector3(x, yr, zc)
	var tip := C + Vector3(x - s * 0.0003, _roof(tris, x, zc + FANG_R) - FANG_SHOW, zc - 0.0002)
	var root := C + Vector3(x, yr + 0.0022, zc - 0.0004)
	var path := K.spline([root, j, j.lerp(tip, 0.5) + Vector3(0.0, 0.0, 0.0003), tip], 15)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TOOTH)
	b.round_tube(path, Vector3.BACK, 16, func(t: float) -> float:
		if t <= 1.0 / 3.0:
			return FANG_R * (0.8 + 0.6 * t)
		return maxf(FANG_R * pow(maxf(1.0 - (t - 1.0 / 3.0) * 1.5, 0.0), 0.72), 0.00012))


# A lock: a soft blade along the points (its face up `nrm`), widest near the root, tapering to a point. COLOR carries
# its direction and how white it is.
static func _lock(b, pts: Array, wid: float, thick: float, white: float, part: float, segs := 10, sides := 8, blunt := 0.0) -> void:
	var path := K.spline(pts, segs)
	var cnt := path.size()
	var flow: Vector3 = ((path[cnt - 1] as Vector3) - (path[0] as Vector3)).normalized()
	var nrm: Vector3 = ((path[0] as Vector3) - C).normalized()
	b.group()
	b.paint(Color(flow.x * 0.5 + 0.5, flow.y * 0.5 + 0.5, flow.z * 0.5 + 0.5, white), part)
	b.sweep(path, nrm, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / sides
		var w := wid * (0.75 + 0.25 * sin(PI * minf(t * 1.6, 1.0))) * lerpf(pow(1.0 - t, 0.85), 1.0 - t * 0.6, blunt) + 0.0004
		var th := thick * pow(1.0 - t, 0.6) + 0.0003
		var y := sin(a) * th * (1.0 if sin(a) > 0.0 else 0.5)
		return Vector2(cos(a) * w, y))


# Lashes: three flicked up and out from the outer end of each upper lid, longer toward the corner. (Round 8, Ted: one
# grew out of her eyeball. They now root on the lid itself, just above the lid line the eye shader draws, on the eye's
# real (wider, turned out) shape, and leave it outward, so none comes out of the white.)
static func _lashes(b, s: float, ec: Vector3) -> void:
	var gz := Vector3(0.05 * s, 0.02, 1.0).normalized()
	var sx := Vector3(0, 1, 0).cross(gz).normalized()
	var sy := gz.cross(sx)
	var ax := Vector3(0.3 * s, 0.03, 0.95).normalized()
	var side := Vector3(0, 1, 0).cross(ax).normalized()
	for k in 3:
		var ux := 0.42 + 0.17 * k
		var lx := s * ux
		var ly := 0.46 + 0.14 * ux + 0.07
		var fz := sqrt(maxf(1.0 - lx * lx - ly * ly, 0.0))
		var d := (gz * fz + sx * lx + sy * ly).normalized()
		var r := EYE_R / sqrt(pow(d.dot(side) / 1.08, 2.0) + d.y * d.y + pow(d.dot(ax), 2.0))
		var root := ec + d * r * 0.99
		var L := 0.008 + 0.003 * k
		var out := (Vector3(s, 0.0, -0.15).normalized() * 0.7 + d * 0.7).normalized()
		var pts := [root, root + out * L * 0.45 + Vector3(0, L * 0.3, 0.002), root + out * L + Vector3(0, L * 0.75, 0.0)]
		_lock(b, pts, 0.0021, 0.0007, 0.0, P_LASH, 4, 4)


# A round ear high on the side of her head, tipped out, poking out of her hair: black fur behind, a dusky pink cup.
static func _ear(b, s: float) -> void:
	var dir := Vector3(0.8 * s, 0.58, -0.1).normalized()
	var root := C + dir * _cap_len(dir)
	var up := Vector3(0.52 * s, 0.85, -0.06).normalized()
	var face := Vector3(0.4 * s, 0.05, 1.0)
	face = (face - up * face.dot(up)).normalized()
	var side := up.cross(face).normalized()
	var cen := root + up * 0.017
	var rows := []
	var cols := []
	for i in 11:
		var th := PI * float(i) / 10.0
		var row := []
		var crow := []
		for j in 14:
			var ph := TAU * float(j) / 14.0
			var dd := Vector3(sin(th) * cos(ph), -cos(th), sin(th) * sin(ph))   # x along side, y up, z to her front
			var rx := 0.025 * (1.0 - 0.22 * maxf(dd.y, 0.0))
			var ry := 0.03 * (1.0 if dd.y > 0.0 else 0.85)
			var cup := 0.011 * dd.z * dd.z if dd.z > 0.0 else 0.0
			row.append(cen + side * dd.x * rx + up * dd.y * ry + face * (dd.z * 0.0095 - cup))
			var inner := smoothstep(0.15, 0.45, dd.z) * (1.0 - smoothstep(0.6, 0.82, Vector2(dd.x, dd.y).length()))
			crow.append(Color(inner, 0, 0, 1))
		rows.append(row)
		cols.append(crow)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_EAR)
	grid_col(b, rows, cols, func(p: Vector3) -> Vector3: return p - cen, true)


# Fluffy cream tufts flaring out from her cheeks at the jaw.
static func _tufts(b, s: float) -> void:
	for k in 4:
		var y0 := -0.024 - 0.012 * k
		var root := surface_at(0.06 * s, y0) - Vector3(0.0, 0.0, 0.008)
		var tip := C + Vector3((0.094 + 0.003 * k) * s, y0 - 0.022 - 0.003 * k, -0.002 - 0.007 * k)
		var mid := _over(root.lerp(tip, 0.55), 0.0015)
		_lock(b, [root, mid, tip], 0.0165 - 0.001 * k, 0.0035, 1.0, P_TUFT, 4, 6)


# The cap over her skull: a grid of directions from just under the hairline (sunk in there) up to the crown.
static func _cap(b) -> void:
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HAIR)
	var rows := []
	var pts := PackedVector3Array()
	for i in CAP_ROWS + 1:
		var t := float(i) / CAP_ROWS
		var row := []
		for j in CAP_COLS:
			var az := -PI + TAU * j / CAP_COLS
			var el := lerpf(_hairline(az) - 0.16, PI * 0.5 - 0.001, t)
			var d := Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))
			var p := C + d * _cap_len(d)
			row.append(p)
			pts.append(p)
		rows.append(row)
	grid_col(b, rows, [], func(p: Vector3) -> Vector3: return p - C, true)
	_cache["cap_pts"] = pts


# The side-swept fringe: from the part (a little to her right of centre) a wide WHITE streak arches up and over her
# right temple and falls beside her face to the jaw; black hair sweeps the other way over her left temple; more black
# behind each, framing her face.
const FRINGE := [
	# [points (from C)], width, thickness, white
	[[Vector3(-0.002, 0.112, 0.05), Vector3(-0.028, 0.124, 0.058), Vector3(-0.062, 0.108, 0.062), Vector3(-0.088, 0.055, 0.06),
		Vector3(-0.098, 0.0, 0.052), Vector3(-0.096, -0.05, 0.05), Vector3(-0.09, -0.085, 0.056)], 0.032, 0.01, 1.0],
	[[Vector3(-0.012, 0.12, 0.02), Vector3(-0.045, 0.126, 0.035), Vector3(-0.08, 0.1, 0.04), Vector3(-0.103, 0.04, 0.035),
		Vector3(-0.11, -0.02, 0.028), Vector3(-0.108, -0.068, 0.026), Vector3(-0.098, -0.1, 0.036)], 0.03, 0.01, 1.0],
	[[Vector3(-0.006, 0.112, 0.04), Vector3(-0.018, 0.13, 0.05), Vector3(-0.03, 0.14, 0.035), Vector3(-0.048, 0.135, 0.01)],
		0.02, 0.008, 1.0],
	[[Vector3(0.006, 0.116, 0.05), Vector3(0.036, 0.126, 0.062), Vector3(0.07, 0.1, 0.06), Vector3(0.093, 0.052, 0.05),
		Vector3(0.104, 0.0, 0.035), Vector3(0.106, -0.045, 0.024)], 0.036, 0.01, 0.0],
	[[Vector3(-0.04, 0.115, -0.02), Vector3(-0.086, 0.08, -0.01), Vector3(-0.113, 0.02, -0.01), Vector3(-0.12, -0.04, -0.02),
		Vector3(-0.112, -0.085, -0.02)], 0.034, 0.011, 0.0],
	[[Vector3(0.04, 0.115, -0.01), Vector3(0.086, 0.085, 0.0), Vector3(0.113, 0.025, -0.005), Vector3(0.121, -0.04, -0.015),
		Vector3(0.112, -0.085, -0.018)], 0.034, 0.011, 0.0],
]


static func _fringe(b) -> void:
	for l: Array in FRINGE:
		var pts := []
		var raw: Array = l[0]
		for k in raw.size():
			var lift := 0.003 + 0.004 * float(k) / (raw.size() - 1)
			var p := C + (raw[k] as Vector3)
			# over her head it lies on the hair; beside her face it hangs, never inside it
			pts.append(_on(p, lift) if (raw[k] as Vector3).y > 0.01 else _over(p, lift))
		_lock(b, pts, l[1], l[2], l[3], P_LOCK, 12, 8, 0.35)


# The long hair: drape_hair.gd's one sheet laid on her cap, roomier and wavier than the women's.
static func fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var hc := grow(C)
	var cap := DH.cap_from(func(d: Vector3) -> Vector3: return grow(C + d * _dh_len(d)) - hc, hc)
	var m := DH.sheet(cap, hc, {"part": P_FALL, "paint": Color(0.5, 0.0, 0.0, 0.9), "top": 2.19, "fall_y": 2.04,
		"back_end": 1.46, "back_side_end": 1.52, "front_end": 1.6, "wave_l": 0.105, "wave": 0.042, "hang": 0.095,
		"cols": 44, "rows": 26})
	_cache["fall"] = SF.with_rest_normals(_volume(m))
	return _cache["fall"]


# The picture's big hair (Dec 17, round 2): below her ears the sheet swings OUT at her sides, wider than her shoulders
# at its widest and a little back (behind her arms), in loose S-waves; the middle of her back and the hair lying on
# her chest move least. Every vertex (both faces) moves by its own place, so the sheet stays one piece; normals redone.
static func _volume(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cu: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in v.size():
		var p := v[i]
		var zc := lerpf(grow(C).z, 0.0, smoothstep(2.04, 1.8, p.y))
		var h := Vector2(p.x, p.z - zc)
		if h.length() < 1e-5:
			continue
		var a := atan2(h.x, h.y)                              # 0 her front, PI her back
		var ws := absf(sin(a)) * (0.6 if h.y > 0.0 else 1.0)  # her sides most
		var t := smoothstep(2.03, 1.66, p.y)                  # down the fall
		var fl := 0.16 * t * ws
		var out := h.normalized()
		var sx := signf(p.x) if absf(p.x) > 1e-4 else 0.0
		var wave := 0.04 * sin((2.04 - p.y) * 26.0 + a * 1.7) * smoothstep(2.0, 1.8, p.y) * ws
		var d := Vector3(out.x * fl + sx * (fl * 0.55 + wave), 0.0, out.y * fl * 0.5 - 0.05 * t * ws)
		v[i] = p + d
		cu[i * 4] = v[i].x
		cu[i * 4 + 2] = v[i].z
	# smooth normals again (welded by place, as Bag.commit does)
	var sums := {}
	for k in idx.size() / 3:
		var ia := idx[k * 3]
		var ib := idx[k * 3 + 1]
		var ic := idx[k * 3 + 2]
		var fn := (v[ic] - v[ia]).cross(v[ib] - v[ia])
		for j: int in [ia, ib, ic]:
			var key := Vector3i(roundi(v[j].x * 4000.0), roundi(v[j].y * 4000.0), roundi(v[j].z * 4000.0))
			sums[key] = (sums.get(key, Vector3.ZERO) as Vector3) + fn
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var key := Vector3i(roundi(v[i].x * 4000.0), roundi(v[i].y * 4000.0), roundi(v[i].z * 4000.0))
		var s: Vector3 = sums.get(key, nrm[i])
		if s.length_squared() > 1e-20:
			nrm[i] = s.normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_CUSTOM0] = cu
	arr[Mesh.ARRAY_NORMAL] = nrm
	var out_m := ArrayMesh.new()
	out_m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return DH.renormal(out_m)



# ---------------- the material ----------------

static func material() -> ShaderMaterial:
	var p := SF.params()
	for k: String in PALETTE:
		p[k] = Color(PALETTE[k])
	return K.material("skunk_diva_head", _code(), p)


static func _f(x: float) -> String:
	return "%.5f" % x


static func _code() -> String:
	var ec := eye_center(1.0)
	var u := ""
	for k: String in PALETTE:
		u += "uniform vec3 %s;\n" % k
	var body := HEAD_GLSL.replace("$HC", "vec3(%s, %s, %s)" % [_f(C.x), _f(C.y), _f(C.z)]) \
			.replace("$EC", "vec3(%s, %s, %s)" % [_f(ec.x), _f(ec.y), _f(ec.z)]) \
			.replace("$MW", _f(M_W)).replace("$MY", _f(M_Y)).replace("$EX", _f(EYE.x)).replace("$EY", _f(EYE.y)) \
			.replace("$ER", _f(EYE_R))
	return "shader_type spatial;\nrender_mode diffuse_burley;\n" + SF.UNIFORMS + u + SF.FUR_GLSL + body


const HEAD_GLSL := """
varying vec3 rp;
varying vec3 rn;
varying vec4 vcol;
varying float pidv;

void vertex() {
	rp = CUSTOM0.xyz;
	pidv = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vcol = COLOR;
}

float gs(float x, float s) { return exp(-(x / s) * (x / s)); }

float mouth_top(float x) {
	float u = clamp(x / $MW, -1.0, 1.0);
	return $MY + 0.0018 * u - 0.004 * (1.0 - u * u);
}
float mouth_v(vec2 m) {
	float u = clamp(m.x / $MW, -1.0, 1.0);
	float k = 1.0 - u * u;
	float yc = $MY + 0.0018 * u;
	float yt = yc - 0.004 * k;
	float yb = yc - 0.022 * pow(max(k, 0.0), 0.6);
	return min(min(m.y - yb, yt - m.y), $MW - abs(m.x));
}
float brow_y(float ax) {
	return $EY + 0.026 + 0.011 * smoothstep(0.012, 0.05, ax) - 0.004 * smoothstep(0.05, 0.068, ax);
}
float seg_d(vec2 p, vec2 a, vec2 b, out float t) {
	vec2 ab = b - a;
	t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * t);
}

// How cream her face is at q (from C): the muzzle, cheeks up to just under the eyes, the chin, the throat on down her
// neck, and the white blaze up the bridge of her nose to the forehead.
float face_cream(vec3 q) {
	float ax = abs(q.x);
	float az = atan(q.x, q.z + 0.03);
	float line = -0.004 - 0.012 * smoothstep(0.03, 0.075, ax) + 0.006 * (1.0 - smoothstep(0.0, 0.02, ax));
	float lower = (1.0 - smoothstep(line - 0.003, line + 0.003, q.y)) * (1.0 - smoothstep(1.15, 1.4, abs(az)));
	float azn = atan(q.x, q.z + 0.025);
	float throat = (1.0 - smoothstep(-0.075, -0.055, q.y)) * (1.0 - smoothstep(0.85, 1.1, abs(azn)));
	float bw = mix(0.0042, 0.013, smoothstep(0.0, 0.075, q.y));
	float blaze = (1.0 - smoothstep(bw * 0.75, bw * 1.25, ax)) * smoothstep(-0.02, -0.012, q.y) * smoothstep(0.0, 0.03, q.z);
	return max(max(lower, throat), blaze);
}

// The fur's lie on her head: back and out from her nose, down her throat and neck.
vec3 face_flow(vec3 q) {
	vec3 f = normalize(q - vec3(0.0, -0.016, 0.16));
	return normalize(mix(f, vec3(0.0, -1.0, 0.0), 1.0 - smoothstep(-0.09, -0.05, q.y)) + vec3(0.0, -0.001, 0.0));
}

vec3 tangent_of(float a, vec3 P, vec3 N) {
	vec3 t = dFdx(P) * dFdx(a) + dFdy(P) * dFdy(a);
	t -= N * dot(t, N);
	return dot(t, t) > 1e-20 ? normalize(t) : vec3(0.0, -1.0, 0.0);
}

// Hair at strand coordinate s (one unit a strand), along 0 root .. 1 tip: clumps, and strands broken along their
// length into short wisps of their own tone with a few bright flecks (never long parallel lines), a sheen band across
// the strands (Kajiya-Kay along T). white 0 black .. 1 her white streak. Colour as seen.
vec3 hair_paint(float s, float along, float seed, float white, vec3 T, vec3 N, vec3 V) {
	float aa = smoothstep(0.35, 1.0, fwidth(s));
	float sid = floor(s);
	float sf = fract(s);
	float lenk = 4.0 + 7.0 * sk_h3(vec3(sid, seed, 3.0));
	float seg = floor(along * lenk + sk_h3(vec3(sid, seed, 4.0)) * 5.0);
	float sv = sk_h3(vec3(sid, seg, seed + 11.0)) * (0.75 + 0.25 * sin(sf * 3.1416));
	sv = mix(sv, 0.5, aa);
	float clump = n3(vec3(s * 0.09, along * 2.6, seed * 1.7));
	float fl = step(0.94, sk_h3(vec3(sid, floor(along * 26.0), seed + 7.0))) * (1.0 - aa);
	vec3 blk = mix(hair_dark_col, hair_col, 0.2 + 0.8 * clump) * (0.5 + 0.8 * sv);
	blk += hair_hi_col * fl * 0.12;
	vec3 wht = mix(streak_dark_col, streak_col, 0.2 + 0.8 * clump) * (0.74 + 0.32 * sv);
	vec3 c = mix(blk, wht, white);
	vec3 L = normalize(vec3(0.25, 0.85, 0.45));
	vec3 H = normalize(L + V);
	float th = dot(T, H);
	float sn = sqrt(max(1.0 - th * th, 0.0));
	float kk = pow(sn, 70.0) * 0.8 + pow(sn, 14.0) * 0.25;
	kk *= smoothstep(-0.1, 0.4, dot(N, L)) * (0.6 + 0.6 * sv);
	c += mix(hair_hi_col, streak_col * 0.6, white) * kk * 0.8;
	return c;
}

void fragment() {
	int pid = int(pidv + 0.5);
	vec3 q = rp - $HC;
	vec3 n = normalize(rn);
	vec3 c = vec3(0.5);
	float rough = 0.6;
	float spec = 0.35;
	vec3 emit = vec3(0.0);
	float hb = 0.0;
	float sheen = 0.0;
	if (pid == 0 || pid == 4 || pid == 9) {
		float cream = 0.0;
		float fluff = 0.3;
		vec3 fl;
		if (pid == 9) {
			fl = vcol.rgb * 2.0 - 1.0;
			cream = 1.0;
			fluff = 1.0;
		} else if (pid == 4) {
			fl = vec3(0.0, 1.0, 0.0);
		} else {
			fl = face_flow(q);
			cream = face_cream(q);
			fluff = 0.2 + 0.6 * smoothstep(0.045, 0.085, abs(q.x)) * (1.0 - smoothstep(-0.01, 0.01, q.y));
		}
		float rr;
		c = skunk_fur(rp, n, fl, cream, fluff, hb, rr);
		rough = rr;
		sheen = 1.0 - cream;
		if (pid == 4) {
			c = mix(c, ear_in_col * (0.8 + 0.2 * clamp(hb / 0.0012, 0.0, 1.0)), vcol.r);
			sheen *= 1.0 - vcol.r;
		}
		if (pid == 0) {
			float ax = abs(q.x);
			float front = smoothstep(0.0, 0.035, q.z);
			// the bandit mask round her eyes, up to the brows
			float by = brow_y(ax);
			float em = (1.0 - smoothstep(-0.002, 0.003, q.y - by)) * smoothstep(-0.022, -0.012, q.y)
					* (1.0 - smoothstep(0.066, 0.082, ax)) * front * (1.0 - cream);
			c = mix(c, mask_col * (0.85 + 0.25 * clamp(hb / 0.0012, 0.0, 1.0)), em);
			// the brows: black, thick by her nose, thinning out
			float bt = mix(0.0046, 0.0026, smoothstep(0.02, 0.065, ax));
			float bs = (1.0 - smoothstep(bt * 0.6, bt, abs(q.y - by + 0.0005))) * smoothstep(0.011, 0.02, ax)
					* (1.0 - smoothstep(0.058, 0.07, ax)) * front;
			c = mix(c, liner_col, bs);
			// eyeliner round each eye, heavier over it, a flicked wing at the outer corner
			vec2 el = vec2((ax - $EX) / ($ER * 1.1), (q.y - $EY) / ($ER * 1.02));
			float de = length(el);
			float upper = smoothstep(-0.2, 0.4, el.y);
			float liner = smoothstep(0.86, 0.97, de) * (1.0 - smoothstep(1.06 + 0.14 * upper, 1.14 + 0.2 * upper, de)) * front;
			float tw;
			float dw = seg_d(vec2(ax, q.y), vec2($EX + $ER * 0.9, $EY + 0.003), vec2($EX + $ER + 0.012, $EY + 0.011), tw);
			liner = max(liner, (1.0 - smoothstep(0.0012 * (1.0 - tw) + 0.0004, 0.0021 * (1.0 - tw) + 0.0007, dw)) * front);
			c = mix(c, liner_col, liner);
			// the open grin
			if (q.z > 0.03 && ax < $MW + 0.012 && q.y < -0.02 && q.y > -0.085) {
				float mv = mouth_v(q.xy);
				float inside = smoothstep(0.0003, 0.0009, mv);
				vec3 mc = mix(mouth_col, mouth_deep_col, smoothstep(0.002, 0.011, mv));
				float tg = gs(q.x, 0.015) * (1.0 - smoothstep(-0.057, -0.051, q.y));
				mc = mix(mc, tongue_col * (0.82 + 0.18 * smoothstep(0.0, 0.006, abs(q.x))), tg);
				float lip = 1.0 - smoothstep(0.0012, 0.0024, abs(mv + 0.0006));
				c = mix(c, mc, inside);
				c = mix(c, liner_col, lip * (1.0 - inside));
				float tc;
				float cy = $MY + 0.0018 * sign(q.x);
				float dc = seg_d(vec2(ax, q.y), vec2($MW - 0.001, cy), vec2($MW + 0.006, cy + 0.0065), tc);
				c = mix(c, liner_col, (1.0 - smoothstep(0.0006, 0.0013, dc)) * (1.0 - tc * 0.5));
				rough = mix(rough, 0.3, inside);
				spec = mix(spec, 0.5, inside);
				hb *= 1.0 - max(inside, lip);
				sheen *= 1.0 - inside;
			}
		}
	} else if (pid == 2) {
		float s = q.x < 0.0 ? -1.0 : 1.0;
		vec3 ec = $EC;
		ec.x *= s;
		vec3 e = normalize(rp - ec);
		vec3 gz = normalize(vec3(0.05 * s, 0.02, 1.0));
		vec3 sx = normalize(cross(vec3(0.0, 1.0, 0.0), gz));
		vec3 sy = cross(gz, sx);
		vec2 lc = vec2(dot(e, sx), dot(e, sy));
		float rr = dot(e, gz) > 0.0 ? length(lc) : 2.0;
		float ir = 0.66;
		float iris = 1.0 - smoothstep(ir - 0.03, ir, rr);
		float ang = atan(lc.y, lc.x);
		vec3 ic = mix(iris_col, iris_dark_col, smoothstep(0.15, 0.6, rr) * 0.5 + smoothstep(0.0, 0.5, lc.y) * 0.45);
		ic *= 0.8 + 0.35 * n3(vec3(ang * 5.0, rr * 9.0, 2.0));
		ic = mix(ic, iris_dark_col * 0.45, smoothstep(ir - 0.12, ir - 0.02, rr));
		float pup = 1.0 - smoothstep(0.23, 0.27, length(vec2(lc.x * 1.25, lc.y + 0.03)));
		ic = mix(ic, pupil_col, pup);
		c = mix(sclera_col * (0.82 + 0.18 * (1.0 - min(rr, 1.0))), ic, iris);
		emit = iris_glow_col * iris * (1.0 - pup) * (0.35 + 0.4 * (1.0 - smoothstep(0.1, 0.55, rr)));
		float hl = (1.0 - smoothstep(0.08, 0.11, length(lc - vec2(-0.2, 0.2)))) + (1.0 - smoothstep(0.03, 0.05, length(lc - vec2(0.2, -0.17))));
		float lid_y = 0.46 + 0.14 * lc.x * s;
		float lid = smoothstep(lid_y - 0.02, lid_y, lc.y);
		float lin = smoothstep(lid_y - 0.17, lid_y - 0.11, lc.y);
		float low = 1.0 - smoothstep(-0.82, -0.74, lc.y);
		c = mix(c, liner_col, max(lin, low * 0.8));
		c = mix(c, mask_col, lid);
		c += vec3(1.0) * hl * (1.0 - lin);
		emit = emit * (1.0 - lin) + vec3(0.6) * hl * (1.0 - lin);
		rough = 0.08;
		spec = 0.6;
	} else if (pid == 1) {
		c = nose_col;
		rough = 0.22;
		spec = 0.6;
	} else if (pid == 3) {
		// a fang (UV.y root 0 .. point 1; it leaves the roof of her mouth a third of the way along): ivory, warmer and
		// shadowed where it leaves the roof, paler toward its point, its round sides shading off, a small glossy highlight
		float al = clamp((UV.y - 0.333) / 0.667, 0.0, 1.0);
		vec3 tn = normalize(NORMAL);
		vec3 tv = normalize(VIEW);
		c = mix(tooth_col * vec3(0.92, 0.87, 0.77), tooth_col, smoothstep(0.05, 0.8, al));
		c *= mix(0.68, 1.0, smoothstep(0.0, 0.28, al));
		c *= mix(0.74, 1.0, sqrt(clamp(dot(tn, tv), 0.0, 1.0)));
		float hl = pow(clamp(dot(tn, normalize(tv + vec3(-0.35, 0.55, 0.45))), 0.0, 1.0), 16.0);
		// (a faint glow of its own, so it still reads in the shade of her mouth)
		emit = c * 0.3 * smoothstep(0.0, 0.3, al) + vec3(0.85) * hl * smoothstep(0.1, 0.45, al);
		rough = 0.28;
		spec = 0.55;
	} else if (pid == 8) {
		c = liner_col;
		rough = 0.6;
	} else {
		// hair: the cap (5), the fringe's locks (6), the long fall (7)
		vec3 V = VIEW;
		float along;
		float s;
		float white = 0.0;
		float seed;
		if (pid == 5) {
			vec3 W = normalize(vec3(-0.12, 0.95, 0.3));
			vec3 qd = normalize(q - vec3(0.0, 0.0, -0.01));
			along = acos(clamp(dot(qd, W), -1.0, 1.0)) / 2.2;
			vec3 e1 = normalize(cross(W, vec3(0.0, 0.0, 1.0)));
			vec3 e2 = cross(e1, W);
			s = atan(dot(qd, e1), dot(qd, e2)) * 40.0;
			seed = 3.0;
			white = (1.0 - smoothstep(-0.008, 0.0, q.x)) * smoothstep(-0.05, -0.03, q.x) * smoothstep(0.0, 0.04, q.z);
		} else if (pid == 6) {
			along = UV.y;
			vec3 fd = vcol.rgb * 2.0 - 1.0;
			seed = floor(fd.x * 13.0 + fd.z * 7.0 + fd.y * 5.0) + 20.0;
			s = UV.x * 60.0 + seed * 3.7;
			white = vcol.a;
			if (along > 0.95 - 0.12 * sk_h3(vec3(floor(UV.x * 7.0), seed, 1.0))) { discard; }
		} else {
			along = UV.y;
			s = UV.x * 200.0;
			seed = 1.0;
			// the ends cut into wisps: each clump its own length, pointed
			float cx = UV.x * 30.0 + 0.6 * sin(UV.y * 5.0);
			float cid = floor(cx);
			float tip = 0.97 - 0.3 * sk_h3(vec3(cid, 2.0, 9.0)) - 0.12 * abs(fract(cx) * 2.0 - 1.0);
			if (along > tip) { discard; }
		}
		vec3 T = tangent_of(along, VERTEX, NORMAL);
		c = hair_paint(s, along, seed, white, T, NORMAL, V);
		if (pid == 7) {
			c *= mix(0.72, 1.0, UV2.x) * (FRONT_FACING ? 1.0 : 0.8);
		}
		if (pid == 5) {
			// a little darker where it rises out of the fur
			c *= 0.8 + 0.2 * smoothstep(0.0, 0.25, along);
		}
		rough = 0.5;
		spec = 0.3;
	}
	if (hb > 0.0) {
		NORMAL = bump(NORMAL, VERTEX, hb);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO += pow(max(sheen_col, vec3(0.0)), vec3(2.2)) * fres * 0.12 * sheen;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) * 1.6;
}
"""
