# The Skunk Diva's head (the squirrel angel / skunk demon pair, Dec 10: Ted's tribute "for mr squirrel tail and his
# wife": a nod through theme only, never a likeness), and the one shader every part of her is painted with. An
# ORIGINAL anthropomorphic skunk: cheeky, warm, a little wicked, glamorous rather than gross.
#   - a skunk's head: a round skull, full fluffy cheeks, a short neat muzzle tapering to a small glossy black nose, a
#     small rounded chin; ONE seamless shell, the union of a few smooth convex parts seen from one middle (_radius, as
#     hellhound_head.gd's), so it has no seams and no stacked strips;
#   - big almond eyes with chartreuse irises that glow a little (she's a demon), long lashes flicked up at the outer
#     corners, a smoky plum shadow on the lids; a smile curling up at the corners with one tiny fang showing;
#   - small rounded ears, dusky pink inside; a tuft of white fur on her crown and fluffy cheek tufts swept back;
#   - glossy blue-black fur, the white blaze running from the bridge of her nose up over her head and down her nape,
#     splitting into two stripes down her back (skunk_demon.gd builds the body; the shader paints the stripes);
#   - her crown (skunk_demon.gd's CROWN): two small ivory horns curling back from her brow, plum at the tips.
# Fur (body, head, locks, tail) is drawn in the shader from the REST position and the rest normal (CUSTOM1, added by
# finish()), as the Hellhound's: strands along a flow, clumps, a sheen at the edges (bluer and glossier here).
# Lattice noise uses an integer hash (never the sin hash). Colours are written as seen, turned linear once.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")

# The head's middle for its surface (every part contains it).
const C := Vector3(0.0, 2.045, 0.02)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#2b2a33", "fur": "#2b2a33", "fur_dark": "#0e0d12", "fur_tip": "#6c6c84", "sheen": "#8e9ac4",
	"white": "#ecebe6", "white_dark": "#b4b2ad", "white_tip": "#ffffff", "muzzle": "#302f37",
	"eye": "#a6e22e", "eye_hot": "#f4ffa0", "eye_ring": "#2f5a0a", "pupil": "#050806", "shadow": "#6a2a6e",
	"nose": "#141216", "lip": "#08070a", "tooth": "#f4efe4", "lash": "#060507",
	"claw": "#2a2630", "claw_tip": "#d8d2dc", "pad": "#3a2a32", "bean": "#c4808e", "ear_in": "#c4949f",
	"satin": "#2a1430", "satin_hi": "#8a4ca0", "top": "#5a2370", "top_hi": "#a45ec8", "sequin": "#f2e2ff",   # (her halter: HALTERS[HALTER_OPT] below)
	"tulle": "#151218", "tulle_hi": "#6b3a8a", "sparkle": "#c8ff7a",
	"band": "#ff6a10", "band_dark": "#c2400a", "band_stripe": "#fff4e8",
	"gem": "#8a1a8a", "gem_hot": "#ff7ae6", "metal": "#c9cbd6", "metal_dark": "#4a4c58",
	"horn": "#e9dfcd", "horn_dark": "#9a8c78", "horn_tip": "#5a2a62",
}

const P_FUR := 0.0         # the body (the stripes from where it is; the bandeau painted round her bust)
const P_FACE := 1.0        # the head's shell
const P_NOSE := 2.0
const P_EYE := 3.0
const P_TOOTH := 4.0
const P_CLAW := 5.0        # UV.y along it (the point lighter)
const P_TULLE := 6.0       # the skirt (COLOR.r 1 the upper tier; UV.y down it; COLOR.g 1 the inner face)
const P_BAND := 7.0        # DJ orange: COLOR.r 0 the terry wristband (UV round, along), 1 the satin ribbon (UV.y along)
const P_GEM := 8.0
const P_HORN := 9.0        # UV.y root to tip
const P_EAR := 10.0        # COLOR.r: the ear's inner face
const P_LOCK := 11.0       # a lock of fur: COLOR.rgb its direction (* 0.5 + 0.5); UV.y along
const P_PAD := 12.0
const P_LASH := 13.0
const P_METAL := 14.0      # the buckle's rim, the belt's keeper
const P_TAIL := 15.0       # the tail: COLOR.rgb the fur's direction, COLOR.a how white
const P_SATIN := 16.0      # the belt

const EYE := Vector2(0.039, 0.02)   # an eye's middle from C (x out, y up)
const EYE_R := 0.0168

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "SkunkDemon_Head", head_mesh(), mat)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > C.y + 0.075:
			out.append(to_bone * grow(p))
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


# A mesh with its rest normals copied into CUSTOM1 (the fur's strands are laid out from the normal at rest).
static func finish(m: ArrayMesh, grown := false) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	if grown:
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in vv.size():
			vv[i] = grow(vv[i])
		arr[Mesh.ARRAY_VERTEX] = vv
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c1 := PackedFloat32Array()
	c1.resize(nrm.size() * 4)
	for i in nrm.size():
		c1[i * 4] = nrm[i].x
		c1[i * 4 + 1] = nrm[i].y
		c1[i * 4 + 2] = nrm[i].z
		c1[i * 4 + 3] = 1.0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# A lock of fur: a pointed, slightly fat blade along the points (its face up `nrm`, the root a little sunk in), widest
# a third of the way, rounded on top and flatter under. Its direction goes in COLOR (the shader lays the strands
# along it).
static func lock(b, pts: Array, nrm: Vector3, wid: float, thick: float, part := P_LOCK, segs := 8, sides := 8) -> void:
	var path := K.spline(pts, segs)
	var cnt := path.size()
	var flow: Vector3 = ((path[cnt - 1] as Vector3) - (path[0] as Vector3)).normalized()
	b.group()
	b.paint(Color(flow.x * 0.5 + 0.5, flow.y * 0.5 + 0.5, flow.z * 0.5 + 0.5, 1.0), part)
	b.sweep(path, nrm, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / sides
		var w := wid * (0.62 + 0.38 * sin(PI * minf(t * 1.5, 1.0) * 0.5 + 0.35)) * pow(1.0 - t, 0.75) + 0.0004
		var th := thick * pow(1.0 - t, 0.6) + 0.0003
		var y := sin(a) * th * (1.0 if sin(a) > 0.0 else 0.45)
		return Vector2(cos(a) * w, y), true)


# A ruff of fur: a shell lying out from a line of roots (each with its outward normal, the way its fur runs and how
# long it is there), its free edge cut into soft points (`teeth` of them, starting `phase` into one), closed
# underneath (hellhound_head.gd's). COLOR carries the fur's direction; UV.y runs root to edge. out(p): outward.
static func ruff(b, roots: Array, nrms: Array, outs: Array, lens: Array, teeth: float, phase: float, thick: float,
		out: Callable, wrap := false, push := Callable(), rows_n := 6) -> void:
	var n := roots.size()
	var top := []
	var bot := []
	var cols := []
	for i in rows_n + 1:
		var v := float(i) / rows_n
		var rt := []
		var rb := []
		var cr := []
		for j in n:
			var u := float(j) / (n if wrap else n - 1)
			var x := u * teeth + phase
			var tooth := 1.0 - absf(fposmod(x, 1.0) * 2.0 - 1.0)
			tooth = tooth * tooth * (3.0 - 2.0 * tooth)
			var L: float = float(lens[j]) * (0.58 + 0.42 * tooth)
			var o: Vector3 = outs[j]
			var nr: Vector3 = nrms[j]
			var p: Vector3 = (roots[j] as Vector3) + o * (L * v) + nr * (thick * (0.55 + 0.45 * tooth) * sin(PI * minf(v * 1.15, 1.0)) - thick * 0.4 * (1.0 - v))
			if push.is_valid():
				p = push.call(p, v)
			rt.append(p)
			rb.append(p - nr * (thick * 0.7 * sin(PI * v * 0.5 + PI * 0.5)) * (1.0 - v * v))
			cr.append(Color(o.x * 0.5 + 0.5, o.y * 0.5 + 0.5, o.z * 0.5 + 0.5, 1.0))
		top.append(rt)
		bot.append(rb)
		cols.append(cr)
	b.group()
	b.paint(Color(0.5, 0.5, 0.5, 1.0), P_LOCK)
	grid_col(b, top, cols, out, wrap)
	b.group()
	grid_col(b, bot, cols, func(p: Vector3) -> Vector3: return -out.call(p), wrap)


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


# The muzzle: short and neat, from between the cheeks to a small rounded end under the nose, its bridge sloping gently
# down (< 1 inside).
static func _muzzle_f(q: Vector3) -> float:
	var tz := clampf(q.z / 0.13, 0.0, 1.0)
	var rx := lerpf(0.043, 0.017, pow(tz, 0.9))
	var ry := lerpf(0.04, 0.019, tz)
	var yc := lerpf(0.0, -0.01, tz)
	var z := (q.z - 0.058) / 0.076
	return pow(absf(q.x) / rx, 2.2) + pow(absf(q.y - yc) / ry, 2.2) + pow(absf(z), 4.0)


# The lower jaw: under the muzzle, shorter, rounding to a small chin.
static func _jaw_f(q: Vector3) -> float:
	var tz := clampf(q.z / 0.1, 0.0, 1.0)
	var rx := lerpf(0.04, 0.016, pow(tz, 0.85))
	var ry := lerpf(0.045, 0.017, tz)
	var yc := lerpf(-0.03, -0.034, tz)
	var z := (q.z - 0.045) / 0.065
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


# The union's distance from C along d: a round skull, the throat, full cheeks, the muzzle and the jaw, softly maxed.
static func _radius(d: Vector3) -> float:
	var r := _ell(d, Vector3(0.0, 0.04, -0.03), Vector3(0.084, 0.09, 0.096))              # the skull
	r = smax(r, _ell(d, Vector3(0.0, -0.045, -0.045), Vector3(0.064, 0.06, 0.07)), 0.024)   # the throat
	r = smax(r, _ell(d, Vector3(0.04, -0.014, 0.0), Vector3(0.058, 0.05, 0.058)), 0.022)     # her left cheek
	r = smax(r, _ell(d, Vector3(-0.04, -0.014, 0.0), Vector3(0.058, 0.05, 0.058)), 0.022)
	r = smax(r, _bis(d, _muzzle_f, 0.3), 0.024)
	r = smax(r, _bis(d, _jaw_f, 0.3), 0.012)
	return r


# The surface the way d points (from C): the union, sockets for the eyes, a soft brow over each, a little stop
# between them.
static func _base(d: Vector3) -> Vector3:
	var p := d * _radius(d)
	if p.z > -0.04:
		var f := smoothstep(-0.04, 0.0, p.z)
		var ax := absf(p.x)
		var push := 0.0
		push -= 0.0075 * g2(ax - EYE.x, p.y - EYE.y, 0.021, 0.016)
		push += 0.004 * g2(ax - EYE.x - 0.004, p.y - EYE.y - 0.024, 0.026, 0.009)
		push -= 0.003 * g(p.x, 0.012) * g(p.y - EYE.y - 0.01, 0.02)
		p += d * push * f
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
	return Vector3(EYE.x * s, rim.y, rim.z - 0.0065)


static func eye_axis(s: float) -> Vector3:
	return Vector3(0.3 * s, 0.03, 0.95).normalized()


# Her mouth's line (from C): a smile, the corners curling up.
static func mouth_y(z: float) -> float:
	return -0.031 + 0.011 * smoothstep(0.095, 0.045, z)


# ---------------- the mesh ----------------

# The neck's radius at height y: the women's head neck (F.NECK), never inside the torso's sheath.
static func neck_r(y: float) -> float:
	return maxf(K.curve(F.NECK, clampf(y, 1.84, 2.04)), F.neck_skin_r(clampf(y, 1.84, 2.04))) + 0.0016


static func neck_point(y: float, a: float, d: float) -> Vector3:
	var r := neck_r(y) + d
	return Vector3(cos(a) * r, y, sin(a) * r * 1.05 + F.neck_zc(clampf(y, 1.84, 2.04)))


const ROWS := 62
const COLS := 76

# The whole head is drawn GROW times the size it is built at (about a point in the neck just over the ruff), easing in
# between GROW_Y0 and GROW_Y1 so the neck widens into it (a cartoon animal's head, a little big). Only the drawn
# points move: CUSTOM0 keeps the built ones, so every mask in the shader is still measured in the shapes above.
const GROW := 1.1
const GROW_Y0 := 1.95
const GROW_Y1 := 1.99

static func grow(p: Vector3) -> Vector3:
	var pv := Vector3(0.0, GROW_Y0, F.neck_zc(GROW_Y0))
	return pv + (p - pv) * (1.0 + (GROW - 1.0) * smoothstep(GROW_Y0, GROW_Y1, p.y))

static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 1), P_FACE)
	# rows closest at the eyes and the mouth, columns closest at the front (the face)
	var ths := spread(ROWS, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * exp(-pow((th - 1.42) / 0.2, 2.0)) + 1.4 * exp(-pow((th - 1.85) / 0.2, 2.0)))
	var phs := spread(COLS, -PI, PI, func(ph: float) -> float:
		return 1.0 + 3.0 * exp(-pow(ph / 0.6, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in COLS:
			var ph: float = phs[j]
			var p: Vector3 = C + _base(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	grid_col(b, rows, [], func(p: Vector3) -> Vector3: return p - C, true)
	_cache["head_pts"] = pts
	# the neck: from inside the torso's sheath up inside the throat
	b.group()
	b.use(F.rule())
	b.paint(Color(0, 0, 0, 1), P_FUR)
	var nr := []
	for i in 12:
		var y := lerpf(1.9, 2.05, float(i) / 11.0)
		var ring := []
		for j in 28:
			var a := TAU * j / 28.0
			var q := neck_point(y, a, 0.0)
			var rel := q - C
			var lim := _radius(rel.normalized()) * 0.96
			if rel.length() > lim:
				q = C + rel.normalized() * lerpf(rel.length(), lim, smoothstep(1.95, 2.0, y))
			ring.append(q)
		nr.append(ring)
	b.tube(nr, false)
	b.use(K.HEAD)
	for s: float in [-1.0, 1.0]:
		_ear(b, s)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_EYE)
		var ec := eye_center(s)
		var ax := eye_axis(s)
		var side := Vector3(0, 1, 0).cross(ax).normalized()
		blob_fixed(b, ec, 10, 16, func(dd: Vector3) -> Vector3:
			# almond: wider than tall, its outer corner lifted a little (a cat-eye)
			var q := Vector3(dd.dot(side), dd.y, dd.dot(ax))
			var r := Vector3(EYE_R * 1.18, EYE_R * 0.92, EYE_R)
			return side * q.x * r.x + Vector3.UP * (q.y + 0.2 * q.x * s) * r.y + ax * q.z * r.z)
		_lashes(b, s)
	_nose(b)
	_fang(b)
	_head_locks(b)
	_cache["head"] = finish(b.commit(), true)
	return _cache["head"]


# The nose: small, a rounded triangle wider at the top, glossy black, two little nostrils.
static func _nose(b) -> void:
	var d := Vector3(0.0, -0.075, 1.0).normalized()
	var tip := C + d * _radius(d)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_NOSE)
	blob_fixed(b, tip + Vector3(0, 0.002, -0.004), 10, 16, func(dd: Vector3) -> Vector3:
		var w := 0.0115 * (1.0 + 0.3 * clampf(dd.y, -1.0, 1.0))
		var k := pow(pow(absf(dd.x) / w, 2.5) + pow(absf(dd.y) / 0.0085, 2.5) + pow(absf(dd.z) / 0.009, 2.5), -1.0 / 2.5)
		return dd * k)


# One tiny fang over the lower lip, on her left (the cheek in the smile).
static func _fang(b) -> void:
	var z := 0.098
	var root := surface_at(0.0105, mouth_y(z) + 0.0015)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TOOTH)
	var path := K.spline([root + Vector3(0, 0.002, -0.003), root + Vector3(0.0005, -0.003, 0.0005), root + Vector3(0.001, -0.0075, 0.0)], 5)
	b.round_tube(path, Vector3(0, 0, 1), 6, func(t: float) -> float: return 0.0026 * (1.0 - t) + 0.0002)


# Lashes: five along the outer half of each upper lid, longer toward the corner, flicked up and out.
static func _lashes(b, s: float) -> void:
	var ec := eye_center(s)
	var ax := eye_axis(s)
	var side := Vector3(0, 1, 0).cross(ax).normalized() * s
	for k in 5:
		var a := lerpf(0.55, 0.08, float(k) / 4.0)          # round the lid from near the top to the outer corner
		var root := ec + side * cos(a) * EYE_R * 1.12 + Vector3.UP * sin(a) * EYE_R * 0.86 + ax * 0.0045
		var L := lerpf(0.009, 0.016, float(k) / 4.0)
		var dir := (side * (0.5 + 0.5 * float(k) / 4.0) + Vector3.UP * 0.9 + ax * 0.3).normalized()
		var pts := [root, root + dir * L * 0.5 + ax * 0.002, root + dir * L + Vector3.UP * 0.002 - ax * 0.001]
		lock(b, pts, ax, 0.0026, 0.0009, P_LASH, 5, 5)


static func _ear(b, s: float) -> void:
	var d0 := Vector3(0.068 * s, 0.085, -0.035).normalized()
	var c := C + d0 * _radius(d0) * 0.9
	var along := Vector3(0.5 * s, 1.0, -0.12).normalized()
	var fn := Vector3(0.45 * s, 0.0, 1.0)
	fn = (fn - along * fn.dot(along)).normalized()
	var across := along.cross(fn).normalized()
	if across.x * s < 0.0:
		across = -across
	var L := 0.058
	var W := 0.04
	var T := 0.015
	b.group()
	var rows := []
	var cols := []
	var lat := 14
	var lon := 16
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		var crow := []
		for j in lon:
			var ph := TAU * float(j) / lon
			var dd := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
			var t := (dd.y + 1.0) * 0.5
			var v := dd.x
			var w := dd.z
			# rounded: full at the base, a round top
			var prof := sqrt(maxf(1.0 - pow(t, 2.2), 0.0)) * (0.8 + 0.2 * (1.0 - t)) + 0.02
			var vv := v * W * prof
			var hollow := -0.009 * prof * maxf(1.0 - v * v * 1.3, 0.0) * smoothstep(0.05, 0.3, t) * smoothstep(-0.2, 0.6, w)
			var back := T * prof * w * (1.0 if w > 0.0 else 0.75)
			row.append(c + along * (t * L) + across * vv + fn * (back + hollow))
			crow.append(Color(clampf(w * 1.6, 0.0, 1.0) * smoothstep(0.85, 0.5, absf(v)) * smoothstep(0.95, 0.7, t), 0, 0, 1))
		rows.append(row)
		cols.append(crow)
	b.paint(Color(0, 0, 0, 1), P_EAR)
	grid_col(b, rows, cols, func(p: Vector3) -> Vector3: return p - c - along * along.dot(p - c), true)


# Fluffy cheek tufts swept back below her ears, and a white tuft on her crown (in the blaze).
static func _head_locks(b) -> void:
	var roots := []
	var nrms := []
	var outs := []
	var lens := []
	var n := 40
	for j in n:
		var th := lerpf(0.42 * PI, 1.58 * PI, float(j) / (n - 1))
		var radial := Vector3(sin(th), cos(th), 0.0)
		var d := (radial + Vector3(0, 0, -0.35)).normalized()
		roots.append(C + d * _radius(d) * 0.94 + Vector3(0, -0.004, 0))
		nrms.append(d)
		var side := absf(sin(th))
		outs.append((radial * (0.75 + 0.25 * side) + Vector3(0.0, -0.3, -0.75)).normalized())
		lens.append((0.022 + 0.026 * side) * (0.7 + 0.3 * smoothstep(0.42 * PI, 0.7 * PI, minf(th, TAU - th))))
	ruff(b, roots, nrms, outs, lens, 9.0, 0.3, 0.007, func(p: Vector3) -> Vector3:
		return p - (C + Vector3(0, 0, -0.04)), false, func(p: Vector3, v: float) -> Vector3:
			var rel := p - C
			var dn := rel.normalized()
			var lim := _radius(dn) + 0.002 + 0.004 * v
			return C + dn * lim if rel.length() < lim else p)


# ---------------- the crown: small ivory horns ----------------

# Two small horns from her brow (before her ears), curling up and back and a little out, ridged, ivory, plum at the
# tips. In head-bone space (rigid), fitted to any head the hull describes in skunk_demon.gd's crown().
static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var d0 := Vector3(0.036, 0.1, 0.035).normalized()
		var r0 := C + Vector3(d0.x * side, d0.y, d0.z) * _radius(d0) * 0.97
		var rel := [Vector3(0.0, 0.0, 0.0), Vector3(0.006, 0.026, -0.004), Vector3(0.016, 0.048, -0.02),
				Vector3(0.026, 0.058, -0.045), Vector3(0.032, 0.052, -0.068), Vector3(0.034, 0.038, -0.08)]
		var pts := []
		for q: Vector3 in rel:
			pts.append(to_bone * grow(r0 + Vector3(q.x * side, q.y, q.z)))
		var path := K.spline(pts, 20)
		var cnt := path.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_HORN)
		b.sweep(path, to_bone.basis * Vector3.FORWARD, 10, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 10.0
			var r := lerpf(0.0125, 0.0012, pow(t, 0.85)) * GROW * (1.0 + 0.04 * sin(t * 34.0) * (1.0 - t))
			return Vector2(cos(a) * r, sin(a) * r * 1.1), true)
	_cache["horns"] = finish(b.commit_rigid())
	return _cache["horns"]


# ---------------- the materials ----------------

# Her halter's colours (Dec 11, Ted: "The pink of Skunk Diva's top is far too loud. Please make it match the skirt, or
# at least complement it a lot more... make me a few versions"): HALTER_OPT picks one, a static switch for Ted's call.
#   0 plum: deep plum sequins, the skirt's own plum glow brought up to a jewel tone (the default)
#   1 jet: black sequins with violet and the skirt's green sparkle in their glints (matches it outright)
#   2 mauve: a smoky orchid, softer than the old pink, beside the skirt's plum
const HALTER_OPT := 0
const HALTERS := [
	{"top": "#5a2370", "top_hi": "#a45ec8", "sequin": "#f2e2ff"},
	{"top": "#1e1924", "top_hi": "#6b3a8a", "sequin": "#d4ff8a"},
	{"top": "#8a4d84", "top_hi": "#c792c2", "sequin": "#fff0fa"},
]

static func material(skin_hex := "") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	var ht: Dictionary = HALTERS[HALTER_OPT]
	for k in ht:
		params[k + "_col"] = Color(ht[k])
	if skin_hex != "" and not Color(skin_hex).is_equal_approx(Color(PALETTE["fur"])):
		# a skin colour from the Wardrobe tints her dark fur (the white stays white)
		var tint := Color(skin_hex)
		for k in ["fur", "fur_dark", "fur_tip", "muzzle"]:
			var c0: Color = params[k + "_col"]
			params[k + "_col"] = c0.lerp(tint * clampf(0.35 + c0.get_luminance() * 2.0, 0.3, 1.0), 0.55)
	var code := "shader_type spatial;\nrender_mode diffuse_burley;\n" + _shader_code()
	return K.material("skunk_demon", code, params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _shader_code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$C", _v3(C)).replace("$EYE", _v3(eye_center(1.0))).replace("$EAX", _v3(eye_axis(1.0)))
	code = code.replace("$NECKZ", "%.5f" % F.neck_zc(1.95))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_tip_col; uniform vec3 sheen_col;
uniform vec3 white_col; uniform vec3 white_dark_col; uniform vec3 white_tip_col; uniform vec3 muzzle_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 eye_ring_col; uniform vec3 pupil_col; uniform vec3 shadow_col;
uniform vec3 nose_col; uniform vec3 lip_col; uniform vec3 tooth_col; uniform vec3 lash_col;
uniform vec3 claw_col; uniform vec3 claw_tip_col; uniform vec3 pad_col; uniform vec3 bean_col; uniform vec3 ear_in_col;
uniform vec3 top_col; uniform vec3 top_hi_col; uniform vec3 sequin_col;
uniform vec3 satin_col; uniform vec3 satin_hi_col; uniform vec3 tulle_col; uniform vec3 tulle_hi_col; uniform vec3 sparkle_col;
uniform vec3 band_col; uniform vec3 band_dark_col; uniform vec3 band_stripe_col;
uniform vec3 gem_col; uniform vec3 gem_hot_col; uniform vec3 metal_col; uniform vec3 metal_dark_col;
uniform vec3 horn_col; uniform vec3 horn_dark_col; uniform vec3 horn_tip_col;
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vcol;
varying vec2 uvv;

const vec3 HC = $C;
const vec3 EYE_C = $EYE;
const vec3 EYE_AX = $EAX;
const float NECK_Z = $NECKZ;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vcol = COLOR;
	uvv = UV;
}

// ---- integer-hash lattice noise
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h3(vec3 p) {
	ivec3 c = ivec3(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u)));
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float aa(float v, float x) { return mix(v, 0.5, smoothstep(0.35, 1.0, fwidth(x))); }
float aa3(float v, vec3 q) { vec3 w = fwidth(q); return mix(v, 0.5, smoothstep(0.35, 1.0, max(w.x, max(w.y, w.z)))); }
float g1(float x, float s) { return exp(-(x / s) * (x / s)); }
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * N - gv);
}

// Which way the fur lies on her body at rest (down her trunk and legs, out along her arms, back over her head).
vec3 body_flow(vec3 p) {
	float ax = abs(p.x);
	vec3 f = vec3(0.0, -1.0, 0.0);
	if (p.y > 1.6 && ax > 0.24) {
		f = mix(f, vec3(sign(p.x), -0.15, 0.0), smoothstep(0.24, 0.34, ax));
	}
	return normalize(f);
}

// The white: the blaze up her face and over her head, down her nape, splitting into two stripes down her back to the
// root of her tail (skunk_demon.gd carries them on up it). 0 black .. 1 white.
float stripe(vec3 p, vec3 n) {
	vec3 q = p - HC;
	float w = 0.0;
	if (p.y > 1.97) {
		// the head: a thin blaze up the bridge of her nose, widening over her crown and down the back of her head
		float wid = mix(0.0055, 0.034, smoothstep(0.075, -0.09, q.z));
		float y0 = mix(0.012, -0.16, smoothstep(-0.02, -0.08, q.z));
		w = (1.0 - smoothstep(wid * 0.75, wid, abs(q.x))) * smoothstep(y0 - 0.004, y0 + 0.004, q.y) * smoothstep(0.112, 0.095, q.z);
	} else {
		// the back (behind her middle): one stripe down the nape, two down the back to the tail
		float back = smoothstep(0.0, -0.35, n.z) * step(p.z, NECK_Z + 0.03);
		float y = p.y;
		float sep = 0.068 * smoothstep(1.86, 1.66, y) * mix(0.72, 1.0, smoothstep(1.25, 1.45, y));
		float hw = mix(0.036, 0.026, smoothstep(1.9, 1.6, y)) * smoothstep(1.2, 1.25, y);
		float d = abs(abs(p.x) - sep);
		w = (1.0 - smoothstep(hw * 0.7, hw, d)) * back;
	}
	// a feathered, furry edge
	float e = n3(p * 140.0);
	return clamp(w * 1.25 - 0.25 + (e - 0.5) * 0.5 * w * (1.0 - w) * 4.0, 0.0, 1.0);
}

// Fur: strands along the flow, gathered in clumps; returns its colour, its height (for the bump) in h.
vec3 fur(vec3 p, vec3 anchor, vec3 n, vec3 flow, float tip, vec3 base, vec3 dark, vec3 tipc, float graze, float squeeze, out float h) {
	vec3 f = flow - n * dot(flow, n);
	if (dot(f, f) < 1e-5) { f = cross(n, vec3(0.0, 0.0, 1.0)); }
	f = normalize(f);
	vec3 pl = p - anchor;
	float along = dot(pl, f);
	vec3 q1 = pl * 58.0 + f * along * (mix(58.0, 13.0, squeeze) - 58.0);
	vec3 q2 = pl * 190.0 + f * along * (mix(190.0, 42.0, squeeze) - 190.0);
	float clump = aa3(n3(q1 + vec3(1.3, 0.0, 0.0)), q1 * 1.6);
	float strand = aa3(n3(q2 + vec3(4.1, 0.0, 0.0)), q2 * 1.4);
	float calm = mix(1.0, 0.35, graze);
	clump = mix(0.5, clump, calm);
	strand = mix(0.5, strand, calm);
	float v = 0.72 * clump + 0.28 * strand;
	h = (strand * 0.0003 + clump * 0.0012) * calm;
	vec3 c = mix(dark, base, smoothstep(0.08, 0.62, v));
	c = mix(c, tipc, tip * smoothstep(0.45, 0.95, v));
	return c;
}

void fragment() {
	vec3 p = rp;
	vec3 n0 = normalize(rn);
	vec3 c = fur_col;
	vec3 emit = vec3(0.0);
	float h = 0.0;
	float rough = 0.5;
	float spec = 0.5;
	float metal = 0.0;
	float fuzz = 0.0;
	bool is_fur = part < 0.5 || abs(part - 11.0) < 0.5 || abs(part - 1.0) < 0.5 || abs(part - 10.0) < 0.5 || abs(part - 15.0) < 0.5;
	if (is_fur) {
		// ---- fur: the body, the locks, the head, the outsides of the ears, the tail
		vec3 flow = body_flow(p);
		float tip = 0.3;
		vec3 q = p - HC;
		float wt = stripe(p, n0);
		if (abs(part - 11.0) < 0.5 || abs(part - 15.0) < 0.5) {
			flow = vcol.rgb * 2.0 - 1.0;
			tip = 0.3 + 0.7 * smoothstep(0.3, 1.0, uvv.y);
		}
		if (abs(part - 15.0) < 0.5) {
			wt = vcol.a;
			tip = 0.45;
		}
		vec3 base = fur_col;
		if (abs(part - 1.0) < 0.5) {
			// the head: back from the nose over the skull, down the cheeks; the muzzle a shade lighter
			flow = normalize(vec3(sign(q.x) * 0.45 * smoothstep(0.02, 0.08, abs(q.x)), -0.2 - 0.5 * smoothstep(0.0, -0.06, q.y), -1.0));
			base = mix(fur_col, muzzle_col, smoothstep(0.04, 0.11, q.z) * smoothstep(0.03, -0.01, q.y));
		}
		if (abs(part - 10.0) < 0.5) { flow = vec3(0.0, 1.0, 0.0); }
		vec3 anchor = (abs(part - 1.0) < 0.5 || abs(part - 10.0) < 0.5) ? HC : vec3(0.0, 1.5, 0.0);
		float graze = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		graze = graze * graze;
		float squeeze = abs(part - 1.0) < 0.5 ? 0.35 : 1.0;
		if (abs(part - 10.0) < 0.5) { graze = max(graze, 0.6); squeeze = 0.0; }
		if (abs(part - 11.0) < 0.5) { graze = max(graze, 0.45); }
		// (under her jaw and down her throat the fur lies straight down, calmer)
		float throat_calm = smoothstep(1.92, 2.02, p.y) * smoothstep(-0.03, 0.03, n0.z) * step(part, 1.5) * smoothstep(-0.02, -0.06, q.y);
		graze = max(graze, 0.6 * throat_calm);
		vec3 bk = fur(p, anchor, n0, flow, tip, base, fur_dark_col, fur_tip_col, graze, squeeze, h);
		float hw = 0.0;
		vec3 wh = fur(p, anchor, n0, flow, tip, white_col, white_dark_col, white_tip_col, graze, squeeze, hw);
		c = mix(bk, wh, wt);
		h = mix(h, hw * 0.4, wt);
		fuzz = 1.0;
		// glossy: a cool sheen on the black, the white matte
		rough = mix(0.74, 0.84, wt);
		spec = mix(0.3, 0.24, wt);
		if (abs(part - 11.0) < 0.5) { rough = 0.86; spec = 0.2; }
		if (part < 0.5) {
			// her top (Dec 11, Ted: the plum bandeau barely showed on her dark fur): a sequinned halter (HALTER_OPT) round
			// her bust, a silver piping at both edges, two straps up from its top to tie behind her neck under the ruff
			float yb0 = 1.545;
			float yb1 = 1.71 - 0.025 * smoothstep(0.0, -0.1, p.z);
			float band = smoothstep(yb0 - 0.002, yb0 + 0.002, p.y) * smoothstep(yb1 + 0.002, yb1 - 0.002, p.y) * step(abs(p.x), 0.27);
			// the halter straps: from the top's edge over each breast in toward the neck (front only)
			float sy = clamp((p.y - 1.69) / 0.2, 0.0, 1.0);
			float sx = mix(0.085, 0.042, sy);
			float strap = (1.0 - smoothstep(0.011, 0.014, abs(abs(p.x) - sx))) * step(1.69, p.y) * step(p.y, 1.92)
					* smoothstep(-0.01, 0.03, p.z);
			band = max(band, strap);
			if (band > 0.0) {
				// sequins: rows of small round discs, each tilted its own way so a few catch the light
				vec2 sq = vec2(atan(p.x, p.z) * 0.14, p.y) / 0.0055;
				sq.x += 0.5 * mod(floor(sq.y), 2.0);
				vec2 cell = floor(sq);
				vec2 f = fract(sq) - 0.5;
				float disc = 1.0 - smoothstep(0.36, 0.46, length(f));
				float rnd = h3(vec3(cell, 7.0));
				float far = smoothstep(0.25, 0.7, max(fwidth(sq.x), fwidth(sq.y)));
				float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
				vec3 sc = mix(top_col, top_hi_col, 0.25 + 0.5 * rnd * disc);
				float glint = pow(rnd, 6.0) * disc * (1.0 - far);
				sc = mix(sc, sequin_col, glint * 0.8 + rim * 0.25);
				sc = mix(sc, top_col * (0.85 + 0.3 * rnd), (1.0 - disc) * 0.35 * (1.0 - far));
				sc = mix(sc, mix(top_col, top_hi_col, 0.45), far);
				float pipe = max(1.0 - smoothstep(0.002, 0.004, abs(p.y - yb0 - 0.003)), 1.0 - smoothstep(0.002, 0.004, abs(p.y - yb1 + 0.003)));
				pipe *= 1.0 - strap;
				sc = mix(sc, metal_col, pipe * 0.85);
				c = mix(c, sc, band);
				emit += sequin_col * glint * 0.35 * band;
				h = mix(h, 0.0005 * disc * (1.0 - far), band);
				fuzz *= 1.0 - band;
				rough = mix(rough, 0.22, band);
				spec = mix(spec, 0.75, band);
			}
			// pads under her hands and paws, toe beans
			if ((abs(p.x) > 0.975 && n0.y < -0.55) || (p.y < 0.035 && n0.y < -0.4)) {
				c = pad_col * (0.8 + 0.3 * n3(p * 400.0));
				if (p.y < 0.035) {
					vec2 tq = vec2(abs(p.x) - 0.1453, p.z - 0.16);
					float bean = 1.0 - smoothstep(0.009, 0.012, length(vec2(abs(abs(tq.x) - 0.014) - 0.0, tq.y)));
					c = mix(c, bean_col, bean);
				}
				fuzz = 0.0;
				rough = 0.6;
			}
		}
		if (abs(part - 1.0) < 0.5) {
			// the face: a smoky plum shadow on the lids, a dark rim round each eye, the smile, the philtrum
			float ax = abs(q.x);
			vec2 e = vec2(ax - EYE_C.x, p.y - EYE_C.y);
			float lid = exp(-pow(e.x / 0.026, 2.0) - pow((e.y - 0.012) / 0.012, 2.0)) * step(0.0, e.y + 0.004) * step(0.0, q.z);
			c = mix(c, shadow_col * 0.55, lid * 0.55);
			emit += shadow_col * lid * 0.05;
			float rim = exp(-pow((length(e * vec2(0.85, 1.1)) - 0.0185) / 0.0025, 2.0)) * step(0.0, q.z);
			c = mix(c, lip_col, rim * 0.8);
			float my = -0.031 + 0.011 * smoothstep(0.095, 0.045, q.z);
			float mouth = exp(-pow((q.y - my) / 0.0022, 2.0)) * smoothstep(0.035, 0.05, q.z) * step(ax, 0.035);
			float phil = (1.0 - smoothstep(0.0008, 0.0016, ax)) * step(my, q.y) * step(q.y, -0.012) * smoothstep(0.08, 0.1, q.z);
			c = mix(c, shadow_col * 0.75, max(mouth, phil) * 0.9);
			fuzz *= 1.0 - mouth;
		}
		if (abs(part - 10.0) < 0.5) {
			// the inner face of the ear: dusky pink skin, fine pale hair along the rim
			float inn = vcol.r;
			vec3 eq = p - HC;
			float hair = aa3(n3(vec3(eq.x * 150.0, eq.y * 45.0, eq.z * 150.0)), vec3(eq.x * 150.0, eq.y * 45.0, eq.z * 150.0));
			vec3 deep = ear_in_col * (0.75 + 0.3 * n3(p * 200.0));
			c = mix(c, mix(deep, white_col * 0.8, smoothstep(0.45, 0.8, hair) * 0.6), smoothstep(0.2, 0.6, inn));
			fuzz *= 1.0 - 0.4 * inn;
		}
		// the fur's cool sheen at grazing angles (glossy black)
		float rimv = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
		c += sheen_col * rimv * 0.3 * fuzz * (1.0 - 0.7 * wt);
	} else if (abs(part - 2.0) < 0.5) {
		// ---- the nose: glossy black leather, pebbled, two little nostrils
		vec3 q = p - HC;
		float pb = aa3(n3(p * 900.0), p * 900.0);
		c = nose_col * (0.8 + 0.35 * pb);
		h += 0.0003 * pb;
		rough = 0.25;
		spec = 0.7;
	} else if (abs(part - 3.0) < 0.5) {
		// ---- the eyes: a big chartreuse iris glowing a little, a round pupil, a catch-light, a dark ring
		vec3 ec = vec3(EYE_C.x * sign(p.x), EYE_C.y, EYE_C.z);
		vec3 ax = vec3(EYE_AX.x * sign(p.x), EYE_AX.y, EYE_AX.z);
		vec3 d = p - ec;
		vec3 lat = d - ax * dot(d, ax);
		vec2 e = vec2(dot(lat, normalize(cross(vec3(0, 1, 0), ax))) * sign(p.x), lat.y) / 0.0168;
		float r = length(e * vec2(0.92, 1.0));
		vec3 ic = mix(eye_hot_col, eye_col, smoothstep(0.08, 0.5, r));
		ic = mix(ic, eye_ring_col, smoothstep(0.55, 0.78, r));
		float rays = 0.85 + 0.15 * sin(atan(e.y, e.x) * 22.0);
		ic *= mix(1.0, rays, smoothstep(0.2, 0.6, r));
		float pupil = 1.0 - smoothstep(0.24, 0.3, length(e * vec2(1.5, 0.95)));
		ic = mix(ic, pupil_col, pupil);
		float outer = smoothstep(0.78, 0.86, r);
		ic = mix(ic, vec3(0.02), outer);
		float glint = 1.0 - smoothstep(0.06, 0.11, length(e - vec2(-0.22, 0.3)));
		c = ic * 0.6;
		emit = ic * (1.0 - pupil) * (1.0 - outer) * 0.55;
		c = mix(c, vec3(1.0), glint);
		emit += vec3(1.0) * glint * 0.5;
		rough = 0.08;
		spec = 0.8;
	} else if (abs(part - 4.0) < 0.5) {
		c = tooth_col;
		rough = 0.3;
		spec = 0.6;
	} else if (abs(part - 13.0) < 0.5) {
		c = lash_col;
		rough = 0.4;
		spec = 0.4;
	} else if (abs(part - 5.0) < 0.5) {
		// ---- claws: dark, glossy, pale at the point
		c = mix(claw_col, claw_tip_col, smoothstep(0.45, 1.0, uvv.y));
		rough = 0.25;
		spec = 0.6;
	} else if (abs(part - 12.0) < 0.5) {
		c = pad_col * (0.8 + 0.3 * n3(p * 400.0));
		rough = 0.6;
	} else if (abs(part - 6.0) < 0.5) {
		// ---- the skirt's tulle: layered black net with a plum glow in its folds, a scatter of green sparkles
		float down = uvv.y;
		float net = aa(0.5 + 0.5 * sin(p.x * 2400.0 + p.z * 2400.0) * sin(p.y * 2400.0), p.y * 2400.0 / 6.2832);
		float folds = 0.5 + 0.5 * sin(atan(p.x, p.z + 0.02) * 36.0 + down * 3.0);
		c = mix(tulle_col, tulle_hi_col, 0.25 * folds + 0.35 * down * down);
		c *= 0.85 + 0.15 * net;
		float inner = vcol.g;
		c = mix(c, tulle_hi_col * 0.5, inner * 0.5);
		vec3 sq = floor(p * 260.0);
		float sp = step(0.985, h3(sq + vec3(3.0, 1.0, 7.0)));
		float tw = 0.5 + 0.5 * sin(TIME * 3.0 + h3(sq) * 40.0);
		emit += sparkle_col * sp * tw * 0.9 * (1.0 - inner);
		rough = 0.7;
		spec = 0.3;
	} else if (abs(part - 7.0) < 0.5) {
		// ---- DJ orange: the terry wristband (two thin white stripes round it) and the satin ribbon
		if (vcol.r < 0.5) {
			float loops = n3(vec3(uvv.x * 160.0, uvv.y * 30.0, 1.0)) * 0.6 + n3(vec3(uvv.x * 330.0, uvv.y * 60.0, 3.0)) * 0.4;
			c = mix(band_dark_col, band_col, 0.55 + 0.45 * loops);
			float st = 1.0 - smoothstep(0.035, 0.06, abs(abs(uvv.y - 0.5) - 0.24));
			c = mix(c, band_stripe_col * (0.85 + 0.15 * loops), st);
			h += 0.0005 * loops;
			rough = 0.95;
			spec = 0.15;
		} else {
			float sheen = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5);
			c = mix(band_dark_col, band_col * 1.15, 0.45 + 0.55 * sheen);
			rough = 0.22;
			spec = 0.7;
		}
	} else if (abs(part - 8.0) < 0.5) {
		// ---- the heart gem: deep plum glass, glowing pink in its heart
		float f = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
		c = gem_col * 0.5;
		emit = mix(gem_col, gem_hot_col, f) * (0.35 + 0.5 * f);
		rough = 0.05;
		spec = 0.9;
	} else if (abs(part - 14.0) < 0.5) {
		c = mix(metal_dark_col, metal_col, 0.6 + 0.4 * n3(p * 300.0));
		metal = 0.9;
		rough = 0.25;
	} else if (abs(part - 16.0) < 0.5) {
		// ---- the belt: black satin
		float sheen = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
		c = mix(vec3(0.03, 0.025, 0.035), satin_hi_col * 0.7, sheen * 0.7);
		rough = 0.3;
		spec = 0.6;
	} else if (abs(part - 9.0) < 0.5) {
		// ---- horns: ivory, finely ridged, darkening to plum at the tips
		float t = uvv.y;
		float ridge = aa(0.5 + 0.5 * sin(t * 60.0), t * 60.0 / 6.2832);
		c = mix(horn_col, horn_dark_col, 0.25 * ridge + 0.2 * smoothstep(0.0, 0.15, -t + 0.15));
		c = mix(c, horn_tip_col, smoothstep(0.55, 1.0, t));
		h += 0.0003 * ridge;
		rough = 0.35;
		spec = 0.55;
	}
	NORMAL = bump(NORMAL, VERTEX, h * 2.2);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
"""
