# The Hellhound's head (the Hellhound / Pegasus Knight pair, Dec 8: Ted's "Hellhounds vs Pegasi?"), and the one shader
# every part of him is painted with. An ORIGINAL design (the SDXL pictures in tools/previews/concepts/beasts/
# hellhound_demon_* were mood only): a lean, powerful hound-man out of hell, menacing but a game character, with a
# bit of a grin about him.
#   - a wolf-hound's head: a rounded skull, a long tapering muzzle with a glossy black nose, a strong lower jaw, broad
#     cheeks with a ruff of fur swept back from them; the head's surface is ONE shell, the union of a few smooth convex
#     parts (skull, muzzle, jaw, cheeks, throat) seen from one middle (_radius: each part's far crossing along a ray,
#     softly maxed), so it has no seams and no stacked strips;
#   - a grin: the lip line runs back along the muzzle and curls up at the corners; upper fangs hang over the lower lip,
#     two little lower fangs poke up outside the upper one (the whimsy); standing about the jaw drops now and then
#     (scripts/mouth_rig.gd sets `mouth_open` on his own copy: the vertex shader turns the jaw and the lower teeth);
#   - glowing ember eyes under a heavy brow, a glowing streak slanting up off each brow;
#   - tall pointed ears, cupped, a bite taken out of his left one; dark, ember-warm skin inside;
#   - his crown (hellhound.gd's CROWN): short charred horns swept back from his brow, red-hot at the tips.
# Fur (body, head, the locks of the ruff, the tail) is drawn in the shader from the REST position and the rest normal
# (CUSTOM1, added by finish()): strands along a flow (down the body, out along the arms, back along the muzzle; a
# lock's own direction from its COLOR), clumps, a soft sheen at the edges, ember cracks glowing through it in patches
# and the heart glowing through his chest. Lattice noise uses an integer hash (never the sin hash).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const StoneGLSL = preload("res://scripts/stone_glsl.gd")

# The head's middle for its surface: at the mouth's height, at the root of the muzzle (every part contains it).
const C := Vector3(0.0, 2.075, 0.05)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#54403a", "fur": "#54403a", "fur_dark": "#33241f", "fur_tip": "#94786a", "sheen": "#c29e8c", "muzzle": "#8e7b6e",
	"fur_light": "#a48e80",
	"ember": "#ff5512", "ember_hot": "#ffc865", "ember_deep": "#a8180a",
	"eye": "#ff5a0a", "eye_hot": "#fff0a0",
	"nose": "#1b1615", "lip": "#0d0909", "mouth": "#320808", "gum": "#7a2222", "tooth": "#ecdfc0", "tongue": "#b8443e",
	"claw": "#1b1717", "claw_tip": "#a39a8c", "pad": "#221a1a", "ear_in": "#5a2a22",
	"leather": "#6a4029", "leather_dark": "#2a1810", "iron": "#6c6c74", "iron_dark": "#1c1c20", "rust": "#6e3a20",
	"cloth": "#6e2622", "cloth_dark": "#2a0e0c",
	"horn": "#211b1b", "horn_tip": "#ff6a1a",
}

# Part ids (CUSTOM0.w)
const P_FUR := 0.0         # the body's own shell (flow worked out from where it is)
const P_FACE := 1.0        # the head's shell (COLOR.r: in the mouth's slot, .g: the lip)
const P_NOSE := 2.0
const P_EYE := 3.0
const P_TOOTH := 4.0       # COLOR.a 1 the upper teeth, 0.5 the lower (they go with the jaw)
const P_CLAW := 5.0        # UV.y along it (the point lighter)
const P_LEATHER := 6.0     # COLOR.b 1 a strap with rivets (UV2.x metres along it)
const P_IRON := 7.0        # COLOR.g 1 a spike (UV.y along: its point red-hot)
const P_CLOTH := 8.0       # COLOR.r 1 the kilt's front panel (the sigil), UV.y down it (the ragged hem)
const P_HORN := 9.0
const P_EAR := 10.0        # COLOR.r: the ear's inner face
const P_LOCK := 11.0       # a lock of fur: COLOR.rgb its direction (* 0.5 + 0.5), COLOR.a how ember its tip; UV.y along
const P_PAD := 12.0
const P_TONGUE := 13.0     # goes with the jaw

# The face's features (from C).
const EYE := Vector2(0.041, 0.08)
const EYE_R := 0.0155
const Z_CORNER := 0.025       # the mouth's corners (z from C)
const NOSE_C := Vector3(0.0, 0.025, 0.25)
const JAW_PIVOT := Vector3(0.0, 0.0, -0.06)
const JAW_TURN := 0.2

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "Hellhound_Head", head_mesh(), mat)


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


# n + 1 values from lo to hi, spaced 1 / dens(value) apart (amari_head.gd's).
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
# against out(p) (gargoyle_head.gd's grid_fixed).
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


# A lock of fur: a pointed, slightly fat blade along the points (lying on the body with its face up `nrm`, the root a
# little sunk in), widest a third of the way, rounded on top and flatter under, tapering to a point. Its direction goes
# in COLOR (the shader lays the strands along it), `ember` how much its tip glows.
static func lock(b, pts: Array, nrm: Vector3, wid: float, thick: float, ember := 0.0, part := P_LOCK, segs := 8, sides := 8) -> void:
	var path := K.spline(pts, segs)
	var cnt := path.size()
	var flow: Vector3 = ((path[cnt - 1] as Vector3) - (path[0] as Vector3)).normalized()
	b.group()
	b.paint(Color(flow.x * 0.5 + 0.5, flow.y * 0.5 + 0.5, flow.z * 0.5 + 0.5, ember), part)
	b.sweep(path, nrm, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / sides
		var w := wid * (0.62 + 0.38 * sin(PI * minf(t * 1.5, 1.0) * 0.5 + 0.35)) * pow(1.0 - t, 0.75) + 0.0006
		var th := thick * pow(1.0 - t, 0.6) + 0.0004
		var y := sin(a) * th * (1.0 if sin(a) > 0.0 else 0.45)
		return Vector2(cos(a) * w, y), true)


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


# The muzzle: a wedge from a wide base between the eyes to a blunt end under the nose pad, its bridge flat on top and
# sloping gently down to the nose, its sides rounding into the lips (< 1 inside).
static func _muzzle_f(q: Vector3) -> float:
	var tz := clampf((q.z + 0.03) / 0.28, 0.0, 1.0)
	var rx := lerpf(0.052, 0.031, pow(tz, 0.85))
	var ry := lerpf(0.058, 0.045, tz)
	var yc := lerpf(0.034, 0.014, tz)
	var z := (q.z - 0.105) / 0.15
	return pow(absf(q.x) / rx, 2.4) + pow(absf(q.y - yc) / ry, 2.2) + pow(absf(z), 4.0)


# The lower jaw: under the muzzle and following it, a little shorter, narrowing the same way to a rounded chin.
static func _jaw_f(q: Vector3) -> float:
	var tz := clampf((q.z + 0.03) / 0.235, 0.0, 1.0)
	var rx := lerpf(0.04, 0.023, pow(tz, 0.85))
	var ry := lerpf(0.05, 0.028, tz)
	var yc := lerpf(-0.046, -0.032, tz)
	var z := (q.z - 0.075) / 0.13
	return pow(absf(q.x) / rx, 2.2) + pow(absf(q.y - yc) / ry, 2.0) + pow(absf(z), 3.0)


# Where a ray from C along d leaves a convex part given by f (bisection: f < 1 at C).
static func _bis_muzzle(d: Vector3) -> float:
	var lo := 0.0
	var hi := 0.32
	if _muzzle_f(d * hi) < 1.0:
		return hi
	for i in 18:
		var m := (lo + hi) * 0.5
		if _muzzle_f(d * m) < 1.0:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


static func _bis_jaw(d: Vector3) -> float:
	var lo := 0.0
	var hi := 0.3
	if _jaw_f(d * hi) < 1.0:
		return hi
	for i in 18:
		var m := (lo + hi) * 0.5
		if _jaw_f(d * m) < 1.0:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


# The union's distance from C along d: a broad, low skull, the throat (deep, to take a thick neck), the cheekbones
# wide behind the eyes, the muzzle and the jaw, softly maxed (the muzzle's join soft: no tube stuck on a ball).
static func _radius(d: Vector3) -> float:
	var r := _ell(d, Vector3(0.0, 0.062, -0.052), Vector3(0.09, 0.09, 0.108))             # the skull
	r = smax(r, _ell(d, Vector3(0.0, -0.04, -0.06), Vector3(0.075, 0.07, 0.085)), 0.024)    # the throat
	r = smax(r, _ell(d, Vector3(0.04, 0.012, -0.03), Vector3(0.07, 0.055, 0.062)), 0.02)    # his left cheekbone
	r = smax(r, _ell(d, Vector3(-0.04, 0.012, -0.03), Vector3(0.07, 0.055, 0.062)), 0.02)
	r = smax(r, _bis_muzzle(d), 0.03)
	r = smax(r, _bis_jaw(d), 0.014)
	return r


static func mouth_y(z: float) -> float:
	return -0.007 + 0.019 * smoothstep(0.1, Z_CORNER, z)


static func mouth_h(z: float) -> float:
	return 0.0036 * smoothstep(Z_CORNER, Z_CORNER + 0.04, z)


# The surface the way d points (from C), without the mouth's slot: the union, then a heavy brow ridge over each eye
# (sloping up toward the outside), the sockets under it, the stop between the brows, a groove down the bridge.
static func _base(d: Vector3) -> Vector3:
	var p := d * _radius(d)
	if p.z > -0.06:
		var f := smoothstep(-0.06, -0.005, p.z)
		var ax := absf(p.x)
		var push := 0.0
		var yb := EYE.y + 0.021 + 0.18 * (ax - EYE.x)
		push += 0.017 * g2(ax - EYE.x - 0.002, p.y - yb, 0.03, 0.012)
		push -= 0.009 * g2(ax - EYE.x, p.y - EYE.y, 0.02, 0.015)
		push -= 0.005 * g(p.x, 0.013) * g(p.y - EYE.y - 0.022, 0.025)
		push -= 0.003 * g(p.x, 0.012) * smoothstep(0.035, 0.06, p.y) * smoothstep(0.03, 0.1, p.z)
		p += d * push * f
	return p


# The mouth's slot at a point (from C): 0 outside .. 1 in it, and the lip rolled round it.
static func _slot(p: Vector3) -> Vector2:
	if p.z < Z_CORNER - 0.012 or p.y > 0.04 or p.y < -0.05:
		return Vector2.ZERO
	var hh := mouth_h(p.z)
	var dy := absf(p.y - mouth_y(p.z))
	var in_m := (1.0 - smoothstep(hh - 0.0035, hh + 0.001, dy)) * smoothstep(Z_CORNER, Z_CORNER + 0.012, p.z)
	var lip := exp(-pow((dy - hh - 0.005) / 0.0065, 2.0)) * smoothstep(Z_CORNER - 0.008, Z_CORNER + 0.015, p.z)
	return Vector2(in_m, lip)


# The surface with the slot cut in: [point (from C), slot, lip].
static func surface(d: Vector3) -> Array:
	var p := _base(d)
	var s := _slot(p)
	if s.x > 0.0 or s.y > 0.0:
		# in toward the muzzle's middle (sideways along its sides, back at its front)
		var axis := Vector3(0.0, p.y, minf(p.z, 0.18))
		var inward := axis - p
		if inward.length() > 1e-4:
			inward = inward.normalized()
		p += inward * (0.015 * s.x - 0.0035 * s.y)
	return [p, s.x, s.y]


# The base surface at face position (x, y) (from C), the front-facing one.
static func surface_at(x: float, y: float) -> Vector3:
	var d := Vector3(x, y, 0.08).normalized()
	for i in 8:
		var p := _base(d)
		d = (d + Vector3((x - p.x) * 6.0, (y - p.y) * 6.0, 0.0)).normalized()
	return C + _base(d)


static func eye_center(s: float) -> Vector3:
	var rim := surface_at(EYE.x * s, EYE.y)
	return Vector3(EYE.x * s, rim.y, rim.z - 0.004)


static func eye_axis(s: float) -> Vector3:
	return Vector3(0.22 * s, 0.06, 0.97).normalized()


# ---------------- the mesh ----------------

# The neck's radius at height y (before his build): the figure's neck thickened up to the size of the back of his head,
# never inside the torso's sheath (whose dive into the neck stays hidden).
static func neck_r(y: float) -> float:
	var r := K.curve(M.NECK, clampf(y, 1.84, 2.04)) + 0.004 - 0.01 * smoothstep(1.875, 1.84, y)
	if y >= 1.86:
		r = maxf(r, K.curve(M.NECK_SHEATH, minf(y, 1.975)) + 0.003)
	return maxf(r, lerpf(r, 0.098, smoothstep(1.87, 1.97, y)))


# A point on his neck (after his build) at height y, angle a (0 his left, PI / 2 his front), d out from it.
static func neck_point(y: float, a: float, d: float) -> Vector3:
	var r := neck_r(y) + d
	return bulk(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(clampf(y, 1.84, 2.04))))

const ROWS := 70
const COLS := 84

# The muzzle is built long and then drawn shorter in front of the eyes (everything past SHORT_FROM, z from C, is
# squeezed to SHORT_K of its length, easing in over SHORT_EASE): a wolf's muzzle, not a crocodile's.
const SHORT_FROM := 0.1
const SHORT_EASE := 0.04
const SHORT_K := 0.78

static func shorten_z(z: float) -> float:
	var x := z - SHORT_FROM
	if x <= 0.0:
		return z
	var r := x * x / (2.0 * SHORT_EASE) if x < SHORT_EASE else x - SHORT_EASE * 0.5
	return z - (1.0 - SHORT_K) * r


static func shorten(p: Vector3) -> Vector3:
	return Vector3(p.x, p.y, C.z + shorten_z(p.z - C.z))


static func shorten_all(a: PackedVector3Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(a.size())
	for i in a.size():
		o[i] = shorten(a[i])
	return o


# The whole head is drawn GROW times the size it is built at (about a point in the neck just over the collar),
# easing in between GROW_Y0 and GROW_Y1 so the neck widens into it. Only the drawn points move: CUSTOM0 keeps the
# built ones, so every mask in the shader is still measured in the shapes above.
const GROW := 1.25
const GROW_Y0 := 1.955
const GROW_Y1 := 1.995

static func grow_k(y: float) -> float:
	return 1.0 + (GROW - 1.0) * smoothstep(GROW_Y0, GROW_Y1, y)


static func grow_pivot() -> Vector3:
	if not _cache.has("grow_pv"):
		var z := 0.5 * (neck_point(GROW_Y0, PI * 0.5, 0.0).z + neck_point(GROW_Y0, -PI * 0.5, 0.0).z)
		_cache["grow_pv"] = Vector3(0.0, GROW_Y0, z)
	return _cache["grow_pv"]


# (Dec 14, Ted: "Please shorten the Hellhound's neck a little (bringing the head closer to the torso)".) The head comes
# down by DROP, the neck between the collar's top and the head taking it up (easing in from NECK_LO, so the collar,
# which sits on the neck as built, and everything under it stay put; from NECK_HI up, the whole head moves). Everything
# drawn through grow() follows: the head, its neck, ears, horns, the ruff and the flames on the back of his head, the hull.
const DROP := 0.03
const NECK_LO := 1.95
const NECK_HI := 2.0

static func drop_k(y: float) -> float:
	return smoothstep(NECK_LO, NECK_HI, y)


static func grow(p: Vector3) -> Vector3:
	var pv := grow_pivot()
	return pv + (p - pv) * grow_k(p.y) + Vector3(0.0, -DROP * drop_k(p.y), 0.0)


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 1), P_FACE)
	# rows closest at the mouth (the equator) and the eyes, columns closest at the front (the muzzle)
	var ths := spread(ROWS, 0.0, PI, func(th: float) -> float:
		return 1.0 + 3.4 * exp(-pow((th - 1.55) / 0.16, 2.0)) + 1.4 * exp(-pow((th - 2.2) / 0.28, 2.0)))
	var phs := spread(COLS, -PI, PI, func(ph: float) -> float:
		return 1.0 + 5.0 * exp(-pow(ph / 0.5, 2.0)))
	var rows := []
	var cols := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		var crow := []
		for j in COLS:
			var ph: float = phs[j]
			var s := surface(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			var p: Vector3 = C + (s[0] as Vector3)
			row.append(p)
			crow.append(Color(s[1], s[2], 0.0, 1.0))
			pts.append(p)
		rows.append(row)
		cols.append(crow)
	grid_col(b, rows, cols, func(p: Vector3) -> Vector3: return p - C, true)
	_cache["head_pts"] = shorten_all(pts)
	# the neck: thick, leaning forward a little, its foot in the body's (hellhound.gd bulks the same figure), its top
	# inside the throat
	b.group()
	b.use(M.rule())
	b.paint(Color(0, 0, 0, 0.5), P_FUR)
	var nr := []
	for i in 13:
		var y := lerpf(1.84, 2.04, float(i) / 12.0)
		var ring := []
		for j in 28:
			var a := TAU * j / 28.0
			var q := neck_point(y, a, 0.0)
			# up under the jaw it tucks inside the head's own shell (no rim where the two meet)
			var rel := q - C
			var lim := _radius(rel.normalized()) * 0.97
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
		blob_fixed(b, ec, 10, 14, func(d: Vector3) -> Vector3:
			# almond: wider than tall, a touch flattened front to back
			return d * Vector3(EYE_R * 1.15, EYE_R * 0.85, EYE_R) + ax * 0.0 )
	_nose(b)
	_teeth(b)
	_tongue(b)
	_head_locks(b)
	b.v = shorten_all(b.v)
	_cache["head"] = finish(b.commit(), true)
	return _cache["head"]


# The nose pad: a broad wedge of black leather on the end of the muzzle, flat in front, wider at the top than the
# bottom, the top leaning out over the lip, two comma-shaped nostrils pressed into its front and a cleft down the
# middle under them (a superellipsoid, sculpted).
static func _nose(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_NOSE)
	blob_fixed(b, C + NOSE_C, 14, 22, func(d: Vector3) -> Vector3:
		var w := 0.027 * (1.0 + 0.18 * d.y)
		var hgt := 0.019
		var dep := 0.019
		var k := pow(pow(absf(d.x) / w, 3.0) + pow(absf(d.y) / hgt, 3.0) + pow(absf(d.z) / dep, 3.0), -1.0 / 3.0)
		var q := d * k
		var front := smoothstep(0.2, 0.9, d.z)
		# the nostrils: a comma each side, low on the front, curling out and up
		var nx := absf(q.x) - 0.011 - 0.004 * clampf(q.y / 0.01, -1.0, 1.0) * 0.0
		var nos := g2(nx, q.y + 0.002, 0.0055, 0.0042) * front
		nos += 0.6 * g2(absf(q.x) - 0.018, q.y - 0.001, 0.004, 0.005) * front
		q.z -= 0.0045 * minf(nos, 1.0)
		# the cleft down the middle below the nostrils
		q.z -= 0.0018 * g(q.x, 0.0024) * smoothstep(0.004, -0.008, q.y) * front
		q.z += 0.004 * maxf(d.y, 0.0) * maxf(d.z, 0.0)     # (the top leaning out)
		return q)


# The teeth: a big fang each side hanging over his lower lip, a little fang each side poking up outside his upper lip
# (the cheek of him), small incisors across the front between them, a few cheek teeth along each side in the slot
# (seen when the jaw drops). [x or side, z (from C), upper?, length, radius, kind 0 incisor / 1 fang / 2 cheek tooth]
static func _teeth(b) -> void:
	var list := []
	for s: float in [-1.0, 1.0]:
		list.append([s, 0.2, true, 0.026, 0.006, 1])
		list.append([s, 0.178, false, 0.016, 0.0046, 1])
	for k in 4:
		list.append([(k - 1.5) * 0.0085, 0.0, true, 0.007, 0.003, 0])
	for e in list:
		var upper: bool = e[2]
		var kind: int = e[5]
		var z: float = e[1]
		var x: float
		var dirn := -1.0 if upper else 1.0
		var y_gum := mouth_y(z) + mouth_h(z) * (1.0 if upper else -1.0)
		var root: Vector3
		var out := Vector3.ZERO
		if kind == 0:
			# across the front: on the front of the muzzle, set back into the slot
			x = e[0]
			var d := Vector3(x, y_gum, 0.26).normalized()
			var p: Vector3 = (surface(d)[0] as Vector3)
			root = Vector3(x, y_gum, p.z - 0.004)
			out = Vector3(0, 0, 1)
		else:
			var s: float = e[0]
			var d := Vector3(s * 0.04, y_gum, z).normalized()
			var p: Vector3 = _base(d)
			# (the side of the muzzle there: the fangs stand just outside the other lip)
			var px := p.x
			out = Vector3(signf(s), 0, 0)
			root = Vector3(px - s * (0.006 if kind == 2 else 0.003), y_gum, p.z)
		var len: float = e[3]
		var r: float = e[4]
		var tip := root + Vector3(0, dirn * len, 0) + out * (0.0035 if kind == 1 else 0.0)
		if kind == 1:
			tip += Vector3(0, 0, 0.003 if upper else -0.002)
		var mid := root.lerp(tip, 0.5) + out * (0.0025 if kind == 1 else 0.0)
		b.group()
		b.paint(Color(1, 1, 1, 1.0 if upper else 0.5), P_TOOTH)
		b.round_tube(K.spline([C + root - Vector3(0, dirn * 0.004, 0), C + mid, C + tip], 5), out if out != Vector3.ZERO else Vector3.FORWARD, 7,
				func(t: float) -> float: return r * pow(1.0 - t * 0.96, 0.8 if kind == 1 else 0.5))


# The tip of his tongue lolling out of the left side of his mouth over the lower lip (the whimsy in a hellhound).
static func _tongue(b) -> void:
	var rel := [Vector3(0.012, -0.0085, 0.136), Vector3(0.032, -0.0095, 0.132), Vector3(0.045, -0.015, 0.128),
			Vector3(0.05, -0.027, 0.125), Vector3(0.048, -0.039, 0.123)]
	var pts := []
	for q: Vector3 in rel:
		pts.append(C + q)
	var path := K.spline(pts, 12)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_TONGUE)
	b.sweep(path, Vector3(0, 0, 1), 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 10.0
		var w := 0.0085 * (1.0 - 0.25 * t) * (1.0 if t < 0.85 else sqrt(maxf(1.0 - (t - 0.85) / 0.15, 0.0)) * 0.9 + 0.1)
		var th := 0.0026 * (1.0 if t < 0.85 else 0.6)
		var groove := -0.0012 * exp(-pow(sin(a) / 0.35, 2.0)) * (1.0 if cos(a) > 0.0 else 0.0)
		return Vector2(sin(a) * w, cos(a) * (th + groove)), true)


# A tall pointed ear standing up and out from the top corner of his skull: thick (a rolled rim all round, a deep cupped
# hollow in front), furred inside (COLOR.r: the inner face, the shader draws long pale hair growing up out of the
# hollow), a bite out of the back edge of his left one.
static func _ear(b, s: float) -> void:
	var d0 := Vector3(0.056 * s, 0.13, -0.05).normalized()
	var c := C + d0 * _radius(d0) * 0.93
	var along := Vector3(0.3 * s, 1.0, -0.08).normalized()
	var fn := Vector3(0.5 * s, 0.0, 1.0)
	fn = (fn - along * fn.dot(along)).normalized()
	var across := along.cross(fn).normalized()
	if across.x * s < 0.0:
		across = -across
	var L := 0.12
	var W := 0.05
	var T := 0.024
	b.group()
	var rows := []
	var cols := []
	var lat := 16
	var lon := 18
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
			var prof := pow(sin(PI * clampf(0.12 + 0.88 * t, 0.0, 1.0)), 0.35) * (1.0 - 0.85 * pow(t, 1.15))
			var vv := v * W * prof
			if s > 0.0 and v > 0.3:
				vv *= 1.0 - 0.45 * g(t - 0.6, 0.05)
			# the hollow: the front face pressed deep in between the rolled rims
			var hollow := -0.016 * prof * maxf(1.0 - v * v * 1.25, 0.0) * smoothstep(0.0, 0.3, t) * smoothstep(-0.2, 0.6, w)
			var rim := 0.003 * prof * smoothstep(0.5, 0.9, absf(v)) * maxf(w, 0.0)
			var back := T * prof * w * (1.0 if w > 0.0 else 0.8)
			var p := c + along * (t * L) + across * vv + fn * (back + hollow + rim)
			row.append(p)
			crow.append(Color(clampf(w * 1.6, 0.0, 1.0) * smoothstep(0.9, 0.55, absf(v)) * smoothstep(0.98, 0.75, t), 0, 0, 1))
		rows.append(row)
		cols.append(crow)
	b.paint(Color(0, 0, 0, 1), P_EAR)
	grid_col(b, rows, cols, func(p: Vector3) -> Vector3: return p - c - along * along.dot(p - c), true)


# The cheek ruff: two layers of fur flaring back from behind his cheeks and under his jaw, round to just below his
# ears; each layer ONE shell whose free edge is cut into soft points (ruff()), the back layer longer, its points
# between the front layer's.
static func _head_locks(b) -> void:
	for layer in 2:
		var roots := []
		var nrms := []
		var outs := []
		var lens := []
		var n := 60
		for j in n:
			var th := lerpf(0.3 * PI, 1.7 * PI, float(j) / (n - 1))
			var radial := Vector3(sin(th), cos(th), 0.0)
			var d := (radial + Vector3(0, 0, -0.55 - 0.35 * layer)).normalized()
			roots.append(C + d * _radius(d) * 0.95)
			nrms.append(d)
			var low := maxf(-cos(th), 0.0)
			var side := absf(sin(th)) * smoothstep(-0.4, 0.3, cos(th) * -1.0 + 0.35)
			outs.append((radial * (0.6 + 0.5 * side) + Vector3(0.0, -0.25 - 0.2 * low, -0.85 + 0.35 * side)).normalized())
			lens.append((0.055 + 0.03 * low + 0.035 * side) * (1.0 + 0.35 * layer) * (0.75 + 0.25 * smoothstep(0.3 * PI, 0.6 * PI, minf(th, TAU - th))))
		ruff(b, roots, nrms, outs, lens, 11.0 - layer, 0.5 * layer, 0.012, 0.0, func(p: Vector3) -> Vector3:
			return p - (C + Vector3(0, 0, -0.06)), false, func(p: Vector3, v: float) -> Vector3:
				var rel := p - C
				var dn := rel.normalized()
				var lim := _radius(dn) + 0.003 + 0.006 * v
				return C + dn * lim if rel.length() < lim else p)


# A ruff of fur: a shell lying out from a line of roots (each with its outward normal, the way its fur runs and how
# long it is there), its free edge cut into soft points (`teeth` of them along it, starting `phase` into one), a
# little volume in each tuft, closed underneath. COLOR carries the fur's direction and `ember` (how much the points
# glow); UV.y runs root to edge. out(p): which way is outward.
static func ruff(b, roots: Array, nrms: Array, outs: Array, lens: Array, teeth: float, phase: float, thick: float,
		ember: float, out: Callable, wrap := false, push := Callable()) -> void:
	var n := roots.size()
	var rows_n := 6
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
			cr.append(Color(o.x * 0.5 + 0.5, o.y * 0.5 + 0.5, o.z * 0.5 + 0.5, ember * smoothstep(0.45, 1.0, v) * (0.5 + 0.5 * tooth)))
		top.append(rt)
		bot.append(rb)
		cols.append(cr)
	b.group()
	b.paint(Color(0.5, 0.5, 0.5, 0.0), P_LOCK)
	grid_col(b, top, cols, out, wrap)
	b.group()
	grid_col(b, bot, cols, func(p: Vector3) -> Vector3: return -out.call(p), wrap)


# ---------------- his build ----------------
# The men's figure made into a lean, powerful hound-man by moving every point built on it through one smooth field
# (hellhound.gd builds the body, harness and kilt on the figure's surfaces, then bulks them; weights stay those of the
# figure's own points, so he bends exactly as it does): a deep chest, a waist tucked in under it like a hound's, broad
# shoulders and a thick neck carried a little forward; corded forearms; haunch-like thighs, calves high and lean, slim
# ankles over big paws.
const HUNCH := 0.035
const ARM_F := [[0.17, 1.0], [0.28, 1.14], [0.4, 1.16], [0.52, 1.1], [0.63, 1.06], [0.72, 1.3], [0.84, 1.24], [0.95, 1.1],
		[1.0, 1.12], [1.2, 1.12]]
# down the leg (y): [y, out, in, front, back]
const LEG_F := [[0.0, 0.95, 0.95, 0.95, 1.0], [0.16, 1.0, 0.96, 0.94, 1.26], [0.25, 1.06, 1.0, 0.98, 1.22], [0.4, 1.3, 1.14, 1.12, 1.58],
		[0.5, 1.32, 1.16, 1.14, 1.56], [0.62, 1.2, 1.1, 1.18, 1.24], [0.8, 1.54, 1.2, 1.46, 1.58], [0.95, 1.48, 1.17, 1.4, 1.58],
		[1.08, 1.26, 1.08, 1.2, 1.32], [1.2, 1.0, 1.0, 1.0, 1.0]]

static var _zct := PackedFloat32Array()


static func _tab(t: Array, x: float, col: int) -> float:
	if x <= float(t[0][0]):
		return t[0][col]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			var f := (x - x0) / (x1 - x0)
			f = f * f * (3.0 - 2.0 * f)
			return lerpf(t[i][col], t[i + 1][col], f)
	return t[t.size() - 1][col]


# The trunk's middle (front to back) at height y, the neck's above.
static func _zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var zc := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.04)), smoothstep(1.86, 1.95, y))


static func hunch(y: float) -> float:
	return HUNCH * smoothstep(1.5, 1.95, y)


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	# a deep chest and broad back up top, the waist tucked in under it, the hips as they were; a thick neck
	var sx := 1.0 + 0.03 * g(y - 1.7, 0.14) - 0.12 * g(y - 1.37, 0.11) + 0.07 * smoothstep(1.87, 1.96, y)
	var sz: float
	if dz > 0.0:
		sz = 1.0 + 0.24 * g(y - 1.66, 0.11) - 0.16 * g(y - 1.36, 0.09)
	else:
		sz = 1.0 + 0.12 * g(y - 1.72, 0.13) - 0.05 * g(y - 1.38, 0.1) + 0.08 * g(y - 1.05, 0.07)
	sz = lerpf(sz, sx, smoothstep(1.88, 1.96, y))
	var q := Vector3(p.x * sx, y, zc + dz * sz + hunch(y))
	# the trapezius heaped up into the neck
	q.y += 0.022 * smoothstep(1.76, 1.9, y) * g(absf(p.x) - 0.14, 0.07)
	return q


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1)
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.3, f, smoothstep(0.3, 0.45, ax))
	var q := c + d * f
	q.x = p.x
	q.z += HUNCH * 0.6 * smoothstep(0.5, 0.26, ax)
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var d := p - c
	var fx := _tab(LEG_F, p.y, 1) if d.x * side > 0.0 else lerpf(1.0, _tab(LEG_F, p.y, 2), smoothstep(0.0, 0.06, absf(p.x)))
	var fz := _tab(LEG_F, p.y, 3 if d.z > 0.0 else 4)
	return Vector3(c.x + d.x * fx, p.y, c.z + d.z * fz)


# A point of the figure (rest, model space) moved to where it is on him.
static func bulk(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.08, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(_leg_f(p), wl)
	return q


# ---------------- the crown: short charred horns ----------------

# Two short horns swept back from his brow over his skull, ridged, charred black, red-hot toward their tips. In
# head-bone space (rigid), fitted to any head the hull describes in hellhound.gd's crown().
static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var rel := [Vector3(0.034, 0.112, 0.012), Vector3(0.046, 0.15, -0.004), Vector3(0.06, 0.178, -0.035),
				Vector3(0.072, 0.19, -0.075), Vector3(0.078, 0.186, -0.108)]
		# (rooted on his brow, whatever the skull's shape)
		var d0 := Vector3(0.036, 0.12, 0.0).normalized()
		var shift: Vector3 = d0 * _radius(d0) * 0.96 - (rel[0] as Vector3)
		var pts := []
		for q: Vector3 in rel:
			var qq: Vector3 = q + shift * (1.0 - 0.5 * float(pts.size()) / 4.0)
			pts.append(to_bone * grow(C + Vector3(qq.x * side, qq.y, qq.z)))
		var path := K.spline(pts, 22)
		var cnt := path.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_HORN)
		b.sweep(path, to_bone.basis * Vector3.FORWARD, 10, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 10.0
			var r := lerpf(0.018, 0.0015, pow(t, 0.9)) * GROW * (1.0 + 0.018 * sin(t * 30.0 + a) * (1.0 - t))
			return Vector2(cos(a) * r, sin(a) * r * 1.12), true)
	_cache["horns"] = finish(b.commit_rigid())
	return _cache["horns"]


# ---------------- the materials ----------------

static func material(skin_hex := "") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "" and not Color(skin_hex).is_equal_approx(Color(PALETTE["fur"])):
		# a skin colour from the Wardrobe tints his fur (a red-brown or an ash-grey hound)
		var tint := Color(skin_hex)
		for k in ["fur", "fur_dark", "fur_tip", "muzzle", "fur_light"]:
			var c0: Color = params[k + "_col"]
			params[k + "_col"] = c0.lerp(tint * (c0.get_luminance() / maxf(tint.get_luminance(), 0.05)) * 1.4, 0.5)
	var code := "shader_type spatial;\nrender_mode diffuse_burley;\n" + StoneGLSL.LIB + _shader_code()
	return K.material("hellhound", code, params)


static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func flame_material() -> ShaderMaterial:
	var params := {"deep_col": Color("#8a0e04"), "mid_col": Color("#ff3a08"), "hot_col": Color("#ff9a1e"), "core_col": Color("#fff1b0")}
	return K.material("hellhound_flame", FLAME_SHADER, params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _shader_code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$C", _v3(C)).replace("$EYE", _v3(eye_center(1.0))).replace("$EAX", _v3(eye_axis(1.0))).replace("$GROW", "%.4f" % GROW)
	code = code.replace("$NOSE", _v3(shorten(C + NOSE_C))).replace("$JAWP", _v3(JAW_PIVOT))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_tip_col; uniform vec3 sheen_col; uniform vec3 muzzle_col; uniform vec3 fur_light_col;
uniform vec3 ember_col; uniform vec3 ember_hot_col; uniform vec3 ember_deep_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col;
uniform vec3 nose_col; uniform vec3 lip_col; uniform vec3 mouth_col; uniform vec3 gum_col; uniform vec3 tooth_col; uniform vec3 tongue_col;
uniform vec3 claw_col; uniform vec3 claw_tip_col; uniform vec3 pad_col; uniform vec3 ear_in_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 iron_col; uniform vec3 iron_dark_col; uniform vec3 rust_col;
uniform vec3 cloth_col; uniform vec3 cloth_dark_col;
uniform vec3 horn_col; uniform vec3 horn_tip_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vcol;
varying vec2 uvv;
varying vec2 uv2v;

const vec3 HC = $C;
const vec3 EYE_C = $EYE;
const vec3 EYE_AX = $EAX;
const vec3 NOSE_P = $NOSE;
const vec3 JAW_PIVOT = $JAWP;
const float JAW_TURN = 0.2;
const float GROW_K = $GROW;
const float Z_CORNER = 0.025;
const vec3 HEART = vec3(0.04, 1.655, 0.16);

float mouth_y(float z) { return -0.007 + 0.019 * smoothstep(0.1, Z_CORNER, z); }
float face_jaw(vec3 q) {
	return smoothstep(0.003, -0.008, q.y - mouth_y(q.z)) * smoothstep(Z_CORNER - 0.05, Z_CORNER + 0.02, q.z) * smoothstep(-0.075, -0.045, q.y);
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vcol = COLOR;
	uvv = UV;
	uv2v = UV2;
	if (mouth_open > 0.001 && (abs(part - 1.0) < 0.5 || abs(part - 4.0) < 0.5 || abs(part - 13.0) < 0.5)) {
		vec3 q = rp - HC;
		float w = abs(part - 4.0) < 0.5 ? (COLOR.a < 0.75 ? 1.0 : 0.0) : (abs(part - 13.0) < 0.5 ? 1.0 : face_jaw(q));
		if (w > 0.0) {
			float a = JAW_TURN * mouth_open * w;
			vec3 r = q - JAW_PIVOT;
			float ca = cos(a);
			float sa = sin(a);
			VERTEX += vec3(0.0, r.y * ca - r.z * sa - r.y, r.y * sa + r.z * ca - r.z) * GROW_K;
		}
	}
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
float fbm(vec3 p) { return 0.5 * n3(p) + 0.27 * n3(p * 2.03 + 7.1) + 0.15 * n3(p * 4.11 + 3.3) + 0.08 * n3(p * 8.3 + 1.7); }
float aa(float v, float x) { return mix(v, 0.5, smoothstep(0.35, 1.0, fwidth(x))); }
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * N - gv);
}

// Which way the fur lies at a point of his body at rest (down his trunk and legs, out along his arms to the hands,
// back along his head).
vec3 body_flow(vec3 p) {
	float ax = abs(p.x);
	vec3 f = vec3(0.0, -1.0, 0.0);
	if (p.y > 1.6 && ax > 0.24) {
		f = mix(f, vec3(sign(p.x), -0.15, 0.0), smoothstep(0.24, 0.34, ax));
	}
	if (p.y > 1.93) {
		f = mix(f, vec3(0.0, -0.4, -1.0), smoothstep(1.93, 2.0, p.y));
	}
	return normalize(f);
}

// Fur: strands along the flow, gathered in clumps; returns its colour, its height (for the bump) in h. The noise is 3D,
// squeezed along the flow (measured from a nearby anchor: a flat (s, t) frame turning over a curved surface made
// tight concentric bands, like wood grain).
float aa3(float v, vec3 q) { vec3 w = fwidth(q); return mix(v, 0.5, smoothstep(0.35, 1.0, max(w.x, max(w.y, w.z)))); }
vec3 fur(vec3 p, vec3 anchor, vec3 n, vec3 flow, float tip, vec3 base, float graze, float squeeze, out float h) {
	vec3 f = flow - n * dot(flow, n);
	if (dot(f, f) < 1e-5) { f = cross(n, vec3(0.0, 0.0, 1.0)); }
	f = normalize(f);
	vec3 pl = p - anchor;
	float along = dot(pl, f);
	vec3 q1 = pl * 58.0 + f * along * (mix(58.0, 13.0, squeeze) - 58.0);
	vec3 q2 = pl * 190.0 + f * along * (mix(190.0, 42.0, squeeze) - 190.0);
	float clump = aa3(n3(q1 + vec3(1.3, 0.0, 0.0)), q1 * 1.6);
	float strand = aa3(n3(q2 + vec3(4.1, 0.0, 0.0)), q2 * 1.4);
	// (softer still at grazing angles, where the pattern is squeezed into a few pixels)
	float calm = mix(1.0, 0.35, graze);
	clump = mix(0.5, clump, calm);
	strand = mix(0.5, strand, calm);
	float v = 0.72 * clump + 0.28 * strand;
	h = (strand * 0.0003 + clump * 0.0012) * calm;
	// (on the lighter grounds the dark between the clumps is only a shade darker: no camouflage blotches)
	vec3 dk = mix(fur_dark_col, base * 0.62, smoothstep(0.3, 0.5, dot(base, vec3(0.333))));
	vec3 c = mix(dk, base, smoothstep(0.08, 0.62, v));
	c = mix(c, fur_tip_col, tip * smoothstep(0.45, 0.95, v));
	return c;
}

// Ember cracks glowing through the fur, in patches (straight-edged, stone_glsl's st_crack on the plane the rest normal
// faces most).
float cracks(vec3 p, vec3 n) {
	vec3 an = abs(n);
	vec2 q = (an.x > an.y && an.x > an.z) ? p.zy : ((an.y > an.z) ? p.xz : p.xy);
	float patch = smoothstep(0.56, 0.68, fbm(p * 2.6 + vec3(5.0, 1.0, 3.0)));
	if (patch <= 0.0) { return 0.0; }
	return st_crack(q + vec2(17.0, 3.0), 13.0, 0.55, 0.0022) * patch;
}
float crack_halo(vec3 p, vec3 n) {
	vec3 an = abs(n);
	vec2 q = (an.x > an.y && an.x > an.z) ? p.zy : ((an.y > an.z) ? p.xz : p.xy);
	float patch = smoothstep(0.56, 0.68, fbm(p * 2.6 + vec3(5.0, 1.0, 3.0)));
	if (patch <= 0.0) { return 0.0; }
	return st_crack(q + vec2(17.0, 3.0), 13.0, 0.55, 0.009) * patch;
}
float g1(float x, float s) { return exp(-(x / s) * (x / s)); }

void fragment() {
	vec3 p = rp;
	vec3 n0 = normalize(rn);
	vec3 c = fur_col;
	vec3 emit = vec3(0.0);
	float h = 0.0;
	float rough = 0.78;
	float spec = 0.3;
	float metal = 0.0;
	float fuzz = 0.0;
	float pulse = 0.82 + 0.18 * sin(TIME * 2.1 + p.y * 7.0) * sin(TIME * 0.73 + p.x * 5.0);
	if (part < 0.5 || abs(part - 11.0) < 0.5 || abs(part - 1.0) < 0.5 || abs(part - 10.0) < 0.5) {
		// ---- fur: the body, the locks, the head, the outsides of the ears
		vec3 flow = body_flow(p);
		float tip = 0.25;
		vec3 base = fur_col;
		if (abs(part - 11.0) < 0.5) {
			flow = vcol.rgb * 2.0 - 1.0;
			tip = 0.3 + 0.7 * smoothstep(0.3, 1.0, uvv.y);
		}
		vec3 q = p - HC;
		if (abs(part - 1.0) < 0.5) {
			// the head: back along the muzzle and over the skull, down the cheeks; the muzzle shorter and a shade lighter
			flow = normalize(vec3(sign(q.x) * 0.35 * smoothstep(0.03, 0.09, abs(q.x)), -0.25 - 0.5 * smoothstep(0.0, -0.06, q.y), -1.0));
			float chin = smoothstep(0.0, -0.02, q.y - mouth_y(q.z)) * smoothstep(0.02, 0.1, q.z);
			flow = normalize(mix(flow, vec3(0.0, -1.0, -0.4), chin));
			// lighter on the muzzle's sides and underneath, the lower jaw and the throat; dark down the bridge and round the eyes
			float mz = smoothstep(0.03, 0.11, q.z) * smoothstep(0.045, 0.015, q.y);
			float jaw = smoothstep(0.0, -0.02, q.y - mouth_y(q.z)) * smoothstep(-0.06, 0.02, q.z);
			float throat = smoothstep(-0.03, -0.07, q.y) * smoothstep(-0.12, -0.04, q.z);
			base = mix(fur_col, muzzle_col, clamp(max(mz, max(jaw * 0.9, throat * 0.7)), 0.0, 1.0));
		}
		if (abs(part - 10.0) < 0.5) {
			flow = vec3(0.0, 1.0, 0.0);
		}
		vec3 anchor = (abs(part - 1.0) < 0.5 || abs(part - 10.0) < 0.5) ? HC : vec3(0.0, 1.5, 0.0);
		float graze = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		graze = graze * graze;
		// the ears and the loose locks are small and turn every way: their pattern always calmer
		float squeeze = 1.0;
		if (abs(part - 10.0) < 0.5) { graze = max(graze, 0.6); squeeze = 0.0; }
		// under his jaw and down the front of his neck the fur lies straight down, calmer (it streaked there)
		float throat_calm = smoothstep(1.9, 2.0, p.y) * smoothstep(-0.03, 0.03, n0.z) * step(part, 1.5) * smoothstep(-0.02, -0.06, p.y - HC.y);
		graze = max(graze, 0.6 * throat_calm);
		squeeze *= 1.0 - 0.5 * throat_calm;
		if (abs(part - 11.0) < 0.5) { graze = max(graze, 0.45); }
		// lighter grey-brown where the form turns toward you: his chest and belly, the insides of his arms and legs
		if (part < 0.5) {
			float chest = g1(p.x, 0.1) * smoothstep(1.4, 1.55, p.y) * smoothstep(1.92, 1.78, p.y) * smoothstep(-0.1, 0.5, n0.z) * step(0.0, p.z);
			float belly = g1(p.x, 0.07) * smoothstep(1.2, 1.32, p.y) * smoothstep(1.5, 1.4, p.y) * smoothstep(0.0, 0.6, n0.z) * step(0.0, p.z);
			float arm_in = smoothstep(0.3, 0.4, abs(p.x)) * step(1.55, p.y) * smoothstep(-0.1, -0.6, n0.y);
			float leg_in = step(p.y, 1.12) * step(0.15, p.y) * smoothstep(-0.05, -0.6, n0.x * sign(p.x)) * smoothstep(0.5, 0.0, abs(n0.y));
			base = mix(base, fur_light_col, clamp(max(max(chest, belly * 0.7), max(arm_in * 0.85, leg_in * 0.85)), 0.0, 1.0) * 0.9);
		}
		c = fur(p, anchor, n0, flow, tip, base, graze, squeeze, h);
		fuzz = 1.0;
		rough = 0.72;
		// ember cracks through it (not on the face's front), a warm glow round them, and the edges of him lit by them
		float cr = cracks(p, n0);
		float halo = crack_halo(p, n0);
		emit += ember_deep_col * halo * 0.45 * pulse;
		c += ember_deep_col * 0.1 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		if (abs(part - 1.0) < 0.5) {
			cr *= smoothstep(0.02, -0.04, q.z);
		}
		emit += ember_col * cr * 1.6 * pulse;
		c = mix(c, ember_deep_col * 0.6, cr * 0.6);
		// a lock's tip glowing like a coal
		if (abs(part - 11.0) < 0.5 && vcol.a > 0.0) {
			float hot = vcol.a * smoothstep(0.45, 1.0, uvv.y);
			emit += mix(ember_deep_col, ember_col, hot) * hot * 1.4 * pulse;
		}
		// the heart, glowing through his chest under the fur
		if (part < 0.5 && p.z > 0.06) {
			vec3 hd = p - HEART;
			float ang = atan(hd.x, -hd.y);
			float rr = length(hd.xy * vec2(1.0, 0.85));
			// a flame-shaped heart: round below, licking up to a point, its edge wavering
			float edge = 0.052 * (1.0 - 0.45 * smoothstep(0.6, 2.8, abs(ang))) * (0.88 + 0.16 * n3(vec3(ang * 3.0, TIME * 1.8, 2.0)));
			float beat = 0.7 + 0.3 * pow(abs(sin(TIME * 2.4)), 6.0) + 0.15 * pow(abs(sin(TIME * 2.4 + 0.45)), 10.0);
			float core = 1.0 - smoothstep(edge * 0.25, edge, rr);
			float halo = 1.0 - smoothstep(edge, edge * 2.1, rr);
			float sv = clamp(h / 0.0019, 0.0, 1.0);
			vec3 hc = mix(ember_col, ember_hot_col, core * core);
			emit += hc * (core * (1.6 - 0.9 * sv) + halo * 0.35) * beat;
			c = mix(c, ember_deep_col * 0.5, halo * 0.6);
		}
		if (abs(part - 1.0) < 0.5) {
			// the face: dark round the eyes, a glowing streak slanting up off each brow, the lips black, the slot
			// the mouth's inside (dark red gums by the teeth, black further in)
			float ax = abs(q.x);
			vec2 e = vec2(ax - EYE_C.x, (p.y - EYE_C.y));
			c *= 1.0 - 0.45 * exp(-dot(e, e) / 0.0006);
			float bx = ax - EYE_C.x - 0.008;
			float by = p.y - EYE_C.y - 0.024 - 0.4 * bx;
			float streak = exp(-by * by / 0.0000045) * smoothstep(-0.012, 0.0, bx) * smoothstep(0.05, 0.02, bx) * step(-0.02, q.z);
			emit += ember_col * streak * 1.5 * pulse;
			float lip = vcol.g;
			c = mix(c, lip_col, smoothstep(0.25, 0.6, lip));
			float slot = vcol.r;
			if (slot > 0.02) {
				vec3 m = mix(gum_col, mouth_col, smoothstep(0.35, 0.9, slot));
				c = mix(c, m, smoothstep(0.02, 0.3, slot));
				fuzz *= 1.0 - smoothstep(0.02, 0.3, slot);
				rough = mix(rough, 0.4, smoothstep(0.02, 0.3, slot));
			}
		}
		if (abs(part - 10.0) < 0.5) {
			// the inner face of the ear: dark skin, ember-warm in its hollow, fine hair along the rim
			float inn = vcol.r;
			vec3 eq = p - HC;
			float hair = aa3(n3(vec3(eq.x * 150.0, eq.y * 45.0, eq.z * 150.0)), vec3(eq.x * 150.0, eq.y * 45.0, eq.z * 150.0));
			vec3 deep = ear_in_col * (0.75 + 0.3 * n3(p * 200.0));
			vec3 furin = mix(fur_tip_col, fur_light_col * 1.15, hair);
			c = mix(c, mix(deep, furin, smoothstep(0.35, 0.75, hair) * 0.85), smoothstep(0.2, 0.6, inn));
			emit += ember_deep_col * smoothstep(0.6, 1.0, inn) * (1.0 - hair) * 0.3 * pulse;
			fuzz *= 1.0 - 0.3 * inn;
		}
		// his hands' and paws' undersides: leathery pads (the palm faces down at rest)
		if (part < 0.5 && ((abs(p.x) > 0.975 && n0.y < -0.55) || (p.y < 0.05 && n0.y < -0.4))) {
			c = pad_col * (0.8 + 0.3 * n3(p * 400.0));
			fuzz = 0.0;
			rough = 0.6;
		}
	} else if (abs(part - 2.0) < 0.5) {
		// ---- the nose: glossy black leather, pebbled, two nostrils curling out at its front
		vec3 q = p - NOSE_P;
		float pb = aa3(n3(p * 700.0), p * 700.0);
		c = nose_col * (0.8 + 0.35 * pb);
		h += 0.0004 * pb;
		vec2 nq = vec2(abs(q.x) - 0.014, q.y + 0.002);
		float nos = exp(-dot(nq * vec2(1.0, 1.6), nq * vec2(1.0, 1.6)) / 0.00005) * smoothstep(0.0, 0.012, q.z);
		c *= 1.0 - 0.85 * nos;
		h -= 0.002 * nos;
		rough = 0.5;
		spec = 0.4;
	} else if (abs(part - 3.0) < 0.5) {
		// ---- the eyes: glowing embers, a hot core, a dark slit
		vec3 ec = vec3(EYE_C.x * sign(p.x), EYE_C.y, EYE_C.z);
		vec3 ax = vec3(EYE_AX.x * sign(p.x), EYE_AX.y, EYE_AX.z);
		vec3 d = p - ec;
		vec3 lat = d - ax * dot(d, ax);
		vec2 e = vec2(dot(lat, normalize(cross(vec3(0, 1, 0), ax))), lat.y) / 0.0165;
		float r = length(e * vec2(1.0, 1.15));
		float slit = 1.0 - smoothstep(0.1, 0.2, abs(e.x) + 0.12 * e.y * e.y);
		vec3 ic = mix(eye_hot_col, eye_col, smoothstep(0.1, 0.75, r));
		ic = mix(ic, ember_deep_col, smoothstep(0.75, 1.0, r));
		ic *= 1.0 - 0.75 * slit * step(r, 0.85);
		c = ic * 0.4;
		emit = ic * (2.2 - 1.4 * slit);
		rough = 0.15;
		spec = 0.7;
	} else if (abs(part - 4.0) < 0.5) {
		// ---- teeth: ivory, yellowed toward the gum
		c = tooth_col * (0.9 + 0.12 * n3(p * 600.0));
		rough = 0.35;
		spec = 0.5;
	} else if (abs(part - 5.0) < 0.5) {
		// ---- claws: black horn, glossy, paler at the point
		c = mix(claw_col, claw_tip_col, smoothstep(0.55, 1.0, uvv.y));
		c *= 0.85 + 0.2 * n3(vec3(uvv.x * 30.0, uvv.y * 4.0, 0.0));
		rough = 0.3;
		spec = 0.55;
	} else if (abs(part - 6.0) < 0.5) {
		// ---- leather: grained, darker and worn at the edges, stitched; a strap's rivets
		float gr = n3(p * 700.0) * 0.6 + n3(p * 160.0) * 0.4;
		c = mix(leather_dark_col, leather_col, 0.45 + 0.55 * gr);
		h += 0.0004 * gr;
		rough = 0.62;
		spec = 0.35;
		if (vcol.b > 0.5) {
			// rivets every 5 cm down the middle of a strap's outer face (UV.x 0.25), stitching along both edges
			float across = uvv.x;
			float face = 1.0 - smoothstep(0.0, 0.06, abs(across - 0.25) - 0.18);
			c *= 0.7 + 0.3 * face;
			float along = uv2v.x / 0.05;
			vec2 rv = vec2((fract(along) - 0.5) * 0.05, (across - 0.25) * 0.11);
			float rivet = 1.0 - smoothstep(0.0032, 0.0042, length(rv));
			c = mix(c, iron_col * 1.2, rivet);
			h += 0.0012 * rivet * (1.0 - smoothstep(0.0, 0.0042, length(rv)));
			metal = rivet * 0.8;
			float st = step(0.5, fract(uv2v.x / 0.008)) * (1.0 - smoothstep(0.0, 0.012, abs(abs(across - 0.25) - 0.165)));
			c *= 1.0 - 0.35 * st;
		}
	} else if (abs(part - 7.0) < 0.5) {
		// ---- iron: dark, hammered, rust in the pits; a spike's point red-hot
		float hm = fbm(p * 90.0);
		c = mix(iron_dark_col, iron_col, 0.35 + 0.65 * hm);
		c = mix(c, rust_col, smoothstep(0.62, 0.8, fbm(p * 45.0 + 3.0)) * 0.6);
		h += 0.0003 * hm;
		metal = 0.7;
		rough = 0.42;
		spec = 0.5;
		if (vcol.g > 0.5) {
			float hot = smoothstep(0.55, 1.0, uvv.y);
			emit += mix(ember_deep_col, ember_col, hot) * hot * 1.8 * pulse;
			c = mix(c, ember_deep_col * 0.3, hot);
		}
	} else if (abs(part - 8.0) < 0.5) {
		// ---- the kilt: dark wool, its hem ragged and smouldering, the front panel's sigil glowing
		float wv = aa(0.5 + 0.5 * sin(p.x * 1800.0) * sin(p.y * 1800.0), p.x * 1800.0);
		c = mix(cloth_dark_col, cloth_col, 0.55 + 0.3 * fbm(p * 30.0) + 0.15 * wv);
		rough = 0.88;
		spec = 0.2;
		// the hem: torn into ragged tongues, charred and glowing at the edge (UV.y down the panel)
		float tear = 0.9 - 0.14 * fbm(vec3(p.x * 40.0 + p.z * 40.0, 0.0, 3.0)) - 0.06 * n3(vec3(p.x * 160.0 + p.z * 160.0, 1.0, 1.0));
		float down = uvv.y;
		if (down > tear) { discard; }
		float burn = 1.0 - smoothstep(0.0, 0.05, tear - down);
		c = mix(c, vec3(0.02), burn * 0.8);
		emit += ember_col * smoothstep(0.75, 1.0, burn) * 1.3 * pulse;
		if (vcol.r > 0.5) {
			// the sigil: a flame in a broken ring with three claw marks across its foot
			vec2 s = vec2(p.x, p.y - 0.985);
			float r = length(s);
			float ring = (1.0 - smoothstep(0.0025, 0.0045, abs(r - 0.052))) * step(0.012, abs(atan(s.x, s.y) - 2.6));
			float fy = clamp((s.y + 0.035) / 0.075, 0.0, 1.0);
			float fw = 0.026 * pow(max(sin(3.1416 * fy), 0.0), 0.8) * (1.0 - 0.6 * fy);
			float fx = s.x - 0.008 * sin(fy * 6.0) * fy;
			float flame = (1.0 - smoothstep(fw - 0.004, fw, abs(fx))) * step(0.0, s.y + 0.035) * step(s.y, 0.04);
			float inner = (1.0 - smoothstep(fw * 0.45 - 0.003, fw * 0.45, abs(fx - 0.004))) * step(0.25, fy);
			float glyph = max(ring, flame - inner * 0.7);
			emit += mix(ember_col, ember_hot_col, inner) * glyph * 1.7 * pulse;
			c = mix(c, ember_deep_col * 0.4, glyph);
		}
	} else if (abs(part - 9.0) < 0.5) {
		// ---- horns: charred black and ridged, cracked with embers, red-hot toward the tip
		float t = uvv.y;
		float ridge = aa(0.5 + 0.5 * sin(t * 46.0), t * 46.0 / 6.2832);
		c = horn_col * (0.94 + 0.08 * ridge) * (0.88 + 0.24 * n3(p * 300.0));
		h += 0.0003 * ridge;
		float hot = smoothstep(0.55, 1.0, t);
		float cr = st_crack(vec2(uvv.x * 0.25, t * 0.6) + vec2(3.0, 1.0), 30.0, 0.6, 0.0016);
		emit += mix(ember_deep_col, horn_tip_col, hot) * (hot * hot * 2.0 + cr * 0.9) * pulse;
		rough = 0.45;
		spec = 0.4;
	} else if (abs(part - 13.0) < 0.5) {
		// ---- the tongue's tip, lolling out of the side of his mouth: wet, a groove down its middle, darker underneath
		c = tongue_col * (0.85 + 0.2 * n3(p * 900.0));
		c *= 0.7 + 0.3 * smoothstep(-0.6, 0.4, n0.y);
		rough = 0.28;
		spec = 0.6;
	} else if (abs(part - 12.0) < 0.5) {
		c = pad_col * (0.8 + 0.3 * n3(p * 400.0));
		rough = 0.6;
	}
	NORMAL = bump(NORMAL, VERTEX, h * 1.6);
	// the fur's soft sheen at grazing angles
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	c += sheen_col * rim * 0.28 * fuzz;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) * 1.0;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
"""


# The flames (his mane, the nape, the tip of his tail): each tongue is a ribbon of points up its own axis, turned in
# the vertex shader to face the camera about that axis (never seen edge-on as a blade): UV2.x how far across (signed),
# UV2.y the tongue's length, UV.y root to tip, COLOR.rgb its axis (* 0.5 + 0.5), COLOR.a a seed. The fragment draws a
# tongue of fire in it: a full, round belly low down licking up to a wavering point (sometimes two), white-hot at the
# root and in the middle, orange, then deep red at the edges and the tip; the root glows into the fur. Unshaded,
# soft-edged, swaying.
const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 deep_col;
uniform vec3 mid_col;
uniform vec3 hot_col;
uniform vec3 core_col;
uniform float bright = 1.7;
varying vec2 uvv;
varying float seed;

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(vec2 p) {
	ivec2 c = ivec2(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) + 2654435769u));
	return float(h & 16777215u) / 16777215.0;
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	uvv = UV;
	seed = COLOR.a * 61.0;
	vec3 axis = normalize(COLOR.rgb * 2.0 - 1.0);
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 vd = cam - VERTEX;
	vec3 across = cross(axis, vd);
	if (dot(across, across) < 1e-8) { across = vec3(1.0, 0.0, 0.0); }
	across = normalize(across);
	float v = UV.y;
	float w = sin(TIME * 3.1 + seed + v * 4.0) * 0.6 + sin(TIME * 5.3 + seed * 1.7 + v * 6.5) * 0.4;
	VERTEX += across * (UV2.x + w * 0.09 * UV2.y * v * v);
	VERTEX += axis * (0.04 * UV2.y * v * sin(TIME * 2.3 + seed * 2.1));
}

void fragment() {
	float v = uvv.y;
	float u = uvv.x * 2.0 - 1.0;
	float t = TIME;
	float a = n2(vec2(u * 1.3 + seed, v * 2.4 - t * 2.1));
	float b = n2(vec2(u * 2.8 - seed * 0.7, v * 4.8 - t * 3.3));
	u += (a - 0.5) * 0.9 * v;
	// the outline: a round belly low down, licking up to a point
	float belly = sin(3.14159 * min(v * 1.9 + 0.12, 1.0));
	float wid = (v < 0.3 ? belly : pow(max(1.0 - v, 0.0) / 0.7, 0.85)) * (0.86 + 0.3 * (b - 0.5));
	float body = wid - abs(u);
	// the top breaks up into licks and a stray second point
	float brk = n2(vec2(u * 2.0 + seed * 3.1, v * 3.6 - t * 2.7));
	body -= smoothstep(0.45, 1.0, v) * (brk - 0.35) * 0.6;
	if (body < -0.08) { discard; }
	float heat = clamp(body / max(wid, 0.08), 0.0, 1.0) * (1.0 - 0.7 * v);
	heat = max(heat, (1.0 - smoothstep(0.0, 0.22, v)) * 0.75 * clamp(1.0 - abs(u), 0.0, 1.0));
	vec3 c = mix(deep_col, mid_col, smoothstep(0.0, 0.2, heat));
	c = mix(c, hot_col, smoothstep(0.25, 0.55, heat));
	c = mix(c, core_col, smoothstep(0.6, 0.9, heat));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * bright;
	ALPHA = smoothstep(-0.08, 0.1, body) * (1.0 - 0.35 * smoothstep(0.55, 1.0, v)) * smoothstep(0.0, 0.05, v);
}
"""
