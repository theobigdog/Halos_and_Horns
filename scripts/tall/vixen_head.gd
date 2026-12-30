# The Foxfire Swindler's head (demon; the match for the animal-keeper angel, Dec 10: Ted's "maybe some Trickster demon
# to match?"), and the one shader every part of him is painted with. An ORIGINAL design: a sly, grinning fox trickster
# out of a hellish carnival (the one the animals run from).
#   - a fox's head: a broad skull flat on top, wide cheeks flaring into white tufts, a long slim muzzle tapering to a
#     small black button nose, a slender pointed jaw; the head's surface is ONE shell, the union of a few smooth convex
#     parts seen from one middle (_radius: each part's far crossing along a ray, softly maxed): no seams, no strips;
#   - a grin: the lip line runs back along the muzzle and curls up at the corners, a little fang over the lower lip
#     each side; standing about the jaw drops now and then (scripts/mouth_rig.gd sets `mouth_open` on his own copy);
#   - half-lidded amber eyes with slit pupils, a dark line from each eye's inner corner down the side of the muzzle;
#   - big pointed ears, black-backed, white fur in their hollows;
#   - his crown (vixen.gd's CROWN): two small ebony horns curling back, ringed in gold, a little bell on the left one.
# Fur (body, head, locks, tail) is drawn in the shader from the REST position and the rest normal (CUSTOM1, added by
# finish()): strands along a flow, clumps, a soft sheen at the edges. Ember-red over most of him; white on the muzzle,
# cheeks, throat, chest and the tail's tip; charcoal "socks" from below the elbows and the knees down. Lattice noise
# uses an integer hash (never the sin hash). Started from a copy of hellhound_head.gd; nothing is shared at run time.
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const StoneGLSL = preload("res://scripts/stone_glsl.gd")

# The head's middle for its surface: at the mouth's height, at the root of the muzzle (every part contains it).
const C := Vector3(0.0, 2.075, 0.05)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#c4461c", "fur": "#c4461c", "fur_dark": "#7c2410", "fur_tip": "#ec9a52", "sheen": "#ffc690", "muzzle": "#f3ebe0",
	"fur_light": "#e0743a", "sock": "#2a2526", "sock_tip": "#4a4142",
	"ember": "#ff6a14", "ember_hot": "#ffd070", "ember_deep": "#a8240a",
	"eye": "#ffae1a", "eye_hot": "#fff2a8",
	"nose": "#161213", "lip": "#1a1213", "mouth": "#3a0c0c", "gum": "#8a2a2e", "tooth": "#f2e8d0", "tongue": "#c24a4c",
	"claw": "#1b1717", "claw_tip": "#8a8278", "pad": "#262022", "ear_in": "#3a2224",
	"leather": "#7a1e22", "leather_dark": "#2e0a0c", "iron": "#d6a43c", "iron_dark": "#6a4612", "rust": "#8a6420",
	"cloth": "#2c2630", "cloth_dark": "#121014", "stripe": "#c79a3a",
	"vest": "#5a1c4e", "vest_dark": "#160f16", "velvet": "#9a1424",
	"card": "#f4eee0", "card_red": "#c0141e", "card_black": "#141214", "card_back": "#7a1020",
	"horn": "#161214", "horn_tip": "#3a2e30",
}

# Part ids (CUSTOM0.w)
const P_FUR := 0.0         # the body's own shell (flow worked out from where it is)
const P_FACE := 1.0        # the head's shell (COLOR.r: in the mouth's slot, .g: the lip)
const P_NOSE := 2.0
const P_EYE := 3.0
const P_TOOTH := 4.0       # COLOR.a 1 the upper teeth, 0.5 the lower (they go with the jaw)
const P_CLAW := 5.0        # UV.y along it (the point lighter)
const P_LEATHER := 6.0     # COLOR.b 1 a strap with rivets (UV2.x metres along it)
const P_IRON := 7.0        # brass (gold): buttons, buckles, the bell, the horns' rings
const P_CLOTH := 8.0       # the breeches: charcoal with a gold pinstripe; COLOR.r 1 a cuff
const P_HORN := 9.0
const P_EAR := 10.0        # COLOR.r: the ear's inner face
const P_LOCK := 11.0       # a lock of fur: COLOR.rgb its direction (* 0.5 + 0.5), COLOR.a how white; UV.y along
const P_PAD := 12.0
const P_TONGUE := 13.0     # goes with the jaw
const P_VEST := 14.0       # the waistcoat: harlequin diamonds; COLOR.r 1 gold piping, COLOR.g 1 the lining, COLOR.b a pocket welt
const P_CARD := 15.0       # a playing card: UV over its face (0..1), COLOR.r its suit (0 spades, 1 hearts, 2 diamonds, 3 clubs) / 4, COLOR.g 1 its back
const P_TAIL := 16.0       # the tail: COLOR.rgb the fur's direction, UV.y root to tip (white at the tip)
const P_VELVET := 17.0     # crimson velvet: the bow tie, the neckband, the stolen pet collar

# The face's features (from C).
const EYE := Vector2(0.044, 0.079)
const EYE_R := 0.0145
const Z_CORNER := 0.03        # the mouth's corners (z from C)
const NOSE_C := Vector3(0.0, 0.021, 0.272)
const JAW_PIVOT := Vector3(0.0, 0.0, -0.06)
const JAW_TURN := 0.2

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "Vixen_Head", head_mesh(), mat)


# Dec 11 (Ted: "The Foxfire Swindler's snout is just a little too long and narrow, please widen and shorten a little"):
# past the eyes the drawn muzzle (head shell, nose, teeth) is drawn SNOUT_K shorter and up to SNOUT_W wider about its
# middle, below the eyes only. Drawn points only (finish(), before grow): CUSTOM0 keeps the built ones, so every mask
# in the shader still lines up. Dec 11, again (Ted: "still too long"): SNOUT_K 0.84 -> 0.66, a touch wider so it
# stays a fox's wedge.
const SNOUT_Z0 := 0.09
const SNOUT_EASE := 0.04
const SNOUT_K := 0.66
const SNOUT_W := 1.2

static func snout(p: Vector3) -> Vector3:
	var q := p - C
	var w := (SNOUT_W - 1.0) * smoothstep(SNOUT_Z0, SNOUT_Z0 + 0.08, q.z) * (1.0 - smoothstep(0.05, 0.085, q.y)) \
		* (1.0 - smoothstep(0.055, 0.095, absf(q.x)))
	var x := q.z - SNOUT_Z0
	if x > 0.0:
		var r := x * x / (2.0 * SNOUT_EASE) if x < SNOUT_EASE else x - SNOUT_EASE * 0.5
		q.z -= (1.0 - SNOUT_K) * r
	q.x *= 1.0 + w
	return C + q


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
			vv[i] = grow(snout(vv[i]))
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
	if grown:
		# the drawn normals follow the snout's squeeze (wider: x leans in; shorter: z leans out)
		var src: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var dn := nrm.duplicate()
		for i in dn.size():
			var q := src[i] - C
			var w := (SNOUT_W - 1.0) * smoothstep(SNOUT_Z0, SNOUT_Z0 + 0.08, q.z) * (1.0 - smoothstep(0.05, 0.085, q.y)) \
				* (1.0 - smoothstep(0.055, 0.095, absf(q.x)))
			var kz := 1.0 - (1.0 - SNOUT_K) * clampf((q.z - SNOUT_Z0) / SNOUT_EASE, 0.0, 1.0)
			dn[i] = Vector3(dn[i].x / (1.0 + w), dn[i].y, dn[i].z / kz).normalized()
		arr[Mesh.ARRAY_NORMAL] = dn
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
	var tz := clampf((q.z + 0.03) / 0.31, 0.0, 1.0)
	var rx := lerpf(0.047, 0.015, pow(tz, 0.8))
	var ry := lerpf(0.05, 0.024, tz)
	var yc := lerpf(0.034, 0.013, tz)
	var z := (q.z - 0.118) / 0.165
	return pow(absf(q.x) / rx, 2.4) + pow(absf(q.y - yc) / ry, 2.2) + pow(absf(z), 4.0)


# The lower jaw: under the muzzle and following it, a little shorter, narrowing the same way to a rounded chin.
static func _jaw_f(q: Vector3) -> float:
	var tz := clampf((q.z + 0.03) / 0.26, 0.0, 1.0)
	var rx := lerpf(0.03, 0.011, pow(tz, 0.8))
	var ry := lerpf(0.036, 0.014, tz)
	var yc := lerpf(-0.034, -0.019, tz)
	var z := (q.z - 0.088) / 0.142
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
	var r := _ell(d, Vector3(0.0, 0.055, -0.042), Vector3(0.09, 0.076, 0.094))           # the skull, broad and flat on top
	r = smax(r, _ell(d, Vector3(0.0, -0.036, -0.03), Vector3(0.056, 0.054, 0.062)), 0.024)   # the throat
	r = smax(r, _ell(d, Vector3(0.036, 0.01, -0.038), Vector3(0.058, 0.042, 0.05)), 0.02)    # his left cheek
	r = smax(r, _ell(d, Vector3(-0.036, 0.01, -0.038), Vector3(0.058, 0.042, 0.05)), 0.02)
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
		push += 0.008 * g2(ax - EYE.x - 0.002, p.y - yb, 0.03, 0.012)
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
	var lip := exp(-pow((dy - hh - 0.0028) / 0.0032, 2.0)) * smoothstep(Z_CORNER - 0.008, Z_CORNER + 0.015, p.z)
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
	return maxf(r, lerpf(r, 0.08, smoothstep(1.87, 1.97, y)))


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
const SHORT_K := 0.88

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


static func grow(p: Vector3) -> Vector3:
	var pv := grow_pivot()
	return pv + (p - pv) * grow_k(p.y)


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
	# (no tongue: a closed, sly grin)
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
		var w := 0.0165 * (1.0 + 0.18 * d.y)
		var hgt := 0.0125
		var dep := 0.013
		var k := pow(pow(absf(d.x) / w, 3.0) + pow(absf(d.y) / hgt, 3.0) + pow(absf(d.z) / dep, 3.0), -1.0 / 3.0)
		var q := d * k
		var front := smoothstep(0.2, 0.9, d.z)
		# the nostrils: a comma each side, low on the front, curling out and up
		var nx := absf(q.x) - 0.0068 - 0.004 * clampf(q.y / 0.01, -1.0, 1.0) * 0.0
		var nos := g2(nx, q.y + 0.0014, 0.0034, 0.0027) * front
		nos += 0.6 * g2(absf(q.x) - 0.011, q.y - 0.0006, 0.0025, 0.0032) * front
		q.z -= 0.003 * minf(nos, 1.0)
		# the cleft down the middle below the nostrils
		q.z -= 0.0012 * g(q.x, 0.0024) * smoothstep(0.004, -0.008, q.y) * front
		q.z += 0.0025 * maxf(d.y, 0.0) * maxf(d.z, 0.0)     # (the top leaning out)
		return q)


# The teeth: a little fang each side hanging over his lower lip (the grin), two tiny lower ones, small incisors across
# the front. [x or side, z (from C), upper?, length, radius, kind 0 incisor / 1 fang]
static func _teeth(b) -> void:
	var list := []
	for s: float in [-1.0, 1.0]:
		list.append([s, 0.205, true, 0.017, 0.0042, 1])
		list.append([s * 0.6, 0.235, false, 0.006, 0.0022, 1])
	for k in 4:
		list.append([(k - 1.5) * 0.005, 0.0, true, 0.005, 0.002, 0])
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
# hollow); black on the back.
static func _ear(b, s: float) -> void:
	var d0 := Vector3(0.064 * s, 0.125, -0.045).normalized()
	var c := C + d0 * _radius(d0) * 0.93
	var along := Vector3(0.36 * s, 1.0, -0.06).normalized()
	var fn := Vector3(0.42 * s, 0.0, 1.0)
	fn = (fn - along * fn.dot(along)).normalized()
	var across := along.cross(fn).normalized()
	if across.x * s < 0.0:
		across = -across
	var L := 0.172
	var W := 0.074
	var T := 0.02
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
			var prof := pow(maxf(1.0 - t, 0.0), 0.8) * pow(smoothstep(0.0, 0.14, t), 0.45)
			var vv := v * W * prof
			if false:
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


# The cheek tufts: two layers of white fur flaring out and down from his cheeks and under his jaw (a fox's
# ears; each layer ONE shell whose free edge is cut into soft points (ruff()), the back layer longer, its points
# between the front layer's.
static func _head_locks(b) -> void:
	for layer in 1:
		var roots := []
		var nrms := []
		var outs := []
		var lens := []
		var n := 60
		for j in n:
			var th := lerpf(0.38 * PI, 1.62 * PI, float(j) / (n - 1))
			var radial := Vector3(sin(th), cos(th), 0.0)
			var d := (radial * 0.95 + Vector3(0, -0.12, -0.3 - 0.3 * layer)).normalized()
			roots.append(C + d * _radius(d) * 0.95)
			nrms.append(d)
			var low := maxf(-cos(th), 0.0)
			var cheek := absf(sin(th)) * g(cos(th) + 0.25, 0.45)
			outs.append((radial * (0.6 + 0.25 * cheek) + Vector3(0.0, -0.35 - 0.25 * low, -0.75)).normalized())
			lens.append((0.026 + 0.034 * cheek + 0.012 * low) * (1.0 + 0.3 * layer))
		ruff(b, roots, nrms, outs, lens, 12.0 - layer, 0.5 * layer, 0.013, 1.0, func(p: Vector3) -> Vector3:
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
			cr.append(Color(o.x * 0.5 + 0.5, o.y * 0.5 + 0.5, o.z * 0.5 + 0.5, ember))
		top.append(rt)
		bot.append(rb)
		cols.append(cr)
	b.group()
	b.paint(Color(0.5, 0.5, 0.5, 0.0), P_LOCK)
	grid_col(b, top, cols, out, wrap)
	b.group()
	grid_col(b, bot, cols, func(p: Vector3) -> Vector3: return -out.call(p), wrap)


# The men's figure made into a lean, light-footed fox-man by moving every point built on it through one smooth field
# (vixen.gd builds the body, waistcoat and breeches on the figure's surfaces, then bulks them; weights stay those of the
# figure's own points, so he bends exactly as it does): a slim chest, a narrow waist, a neck carried a little forward,
# slender arms, springy thighs, lean calves, slim ankles over neat paws.
const HUNCH := 0.02
const ARM_F := [[0.17, 1.0], [0.28, 0.97], [0.4, 0.95], [0.52, 0.92], [0.63, 0.92], [0.72, 0.98], [0.84, 0.94], [0.95, 0.9],
		[1.0, 1.0], [1.2, 1.0]]
# down the leg (y): [y, out, in, front, back]
const LEG_F := [[0.0, 0.9, 0.9, 0.9, 0.95], [0.16, 0.92, 0.9, 0.9, 1.12], [0.25, 0.96, 0.94, 0.94, 1.1], [0.4, 1.1, 1.04, 1.02, 1.3],
		[0.5, 1.12, 1.06, 1.04, 1.3], [0.62, 1.06, 1.02, 1.06, 1.1], [0.8, 1.24, 1.1, 1.2, 1.3], [0.95, 1.24, 1.1, 1.18, 1.36],
		[1.08, 1.14, 1.04, 1.1, 1.2], [1.2, 1.0, 1.0, 1.0, 1.0]]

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
	var sx := 1.0 - 0.08 * g(y - 1.37, 0.11) + 0.02 * smoothstep(1.87, 1.96, y)
	var sz: float
	if dz > 0.0:
		sz = 1.0 + 0.12 * g(y - 1.66, 0.11) - 0.1 * g(y - 1.36, 0.09)
	else:
		sz = 1.0 + 0.06 * g(y - 1.72, 0.13) - 0.03 * g(y - 1.38, 0.1) + 0.06 * g(y - 1.05, 0.07)
	sz = lerpf(sz, sx, smoothstep(1.88, 1.96, y))
	var q := Vector3(p.x * sx, y, zc + dz * sz + hunch(y))
	# the trapezius heaped up into the neck
	q.y += 0.012 * smoothstep(1.76, 1.9, y) * g(absf(p.x) - 0.14, 0.07)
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


# ---------------- the crown: small ringed horns ----------------

# Two small horns rising from the top of his head just inside the ears, sweeping back and hooking up at the tips, glossy
# ebony with fine spiral ridges, each ringed twice in gold; a little gold bell hangs from the left one's upper ring (the
# trickster's jingle). In head-bone space (rigid), fitted to any head the hull describes in vixen.gd's crown().
const HORN_BACK := Vector3(0.002, 0.0, -0.025)
const HORN_TAPER := 0.8

static func horn_r(t: float) -> float:
	return lerpf(0.0115, 0.0012, pow(t, 0.85)) * GROW


static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	var down := (to_bone.basis * Vector3.DOWN).normalized()
	for side: float in [-1.0, 1.0]:
		# Dec 11 (Ted: "his horns pierce his ears"): rooted further forward on his brow and kept in front of the ears'
		# inner edges all the way up, curling back and hooking up at the tip (they ran back through the ears' roots)
		var rel := [Vector3(0.026, 0.108, 0.046), Vector3(0.031, 0.134, 0.05), Vector3(0.036, 0.157, 0.044),
				Vector3(0.039, 0.174, 0.03), Vector3(0.037, 0.186, 0.016), Vector3(0.032, 0.2, 0.016)]
		# Dec 14 (Ted: "his horns are popping out way too close to his eyes, can we separate just a tiny bit from each
		# other, and then push them back a bit towards the ears, without clipping them"): every point moved by HORN_BACK,
		# the root all of it and less toward the tip (HORN_TAPER), so the curl over the top stays clear of the ears. Back
		# on the skull the roots also come apart (the skull widens behind the brow): 5.1 -> 6.4 cm between them (grown model units),
		# 3.6 -> 4.4 cm from the eye, the ears still 2.7 cm clear of the rings (3.0 before; tools: a scratch clearance check)
		# (rooted on his brow, whatever the skull's shape)
		var d0 := (Vector3(0.026, 0.11, 0.046) + HORN_BACK).normalized()
		var shift: Vector3 = d0 * _radius(d0) * 0.95 - ((rel[0] as Vector3) + HORN_BACK)
		var pts := []
		for q: Vector3 in rel:
			var qq: Vector3 = q + HORN_BACK * (1.0 - HORN_TAPER * float(pts.size()) / 5.0) + shift * (1.0 - 0.5 * float(pts.size()) / 5.0)
			pts.append(to_bone * grow(C + Vector3(qq.x * side, qq.y, qq.z)))
		var path := K.spline(pts, 22)
		var cnt := path.size()
		var fr: Array = K.frames(path, to_bone.basis * Vector3.FORWARD)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_HORN)
		b.sweep(path, to_bone.basis * Vector3.FORWARD, 10, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 10.0
			var r := horn_r(t) * (1.0 + 0.03 * sin(t * 34.0 + a) * (1.0 - t))
			return Vector2(cos(a) * r, sin(a) * r * 1.08), true)
		# two gold rings round it
		for tr: float in [0.2, 0.42]:
			var i := int(tr * (cnt - 1))
			var c: Vector3 = path[i]
			var u: Vector3 = fr[i][0]
			var v: Vector3 = fr[i][1]
			var tg: Vector3 = fr[i][2]
			var R := horn_r(tr) * 1.04 + 0.0012
			var rings := []
			for k in 14:
				var a := TAU * k / 14.0
				var cc := c + (u * cos(a) + v * sin(a)) * R
				var out := (cc - c).normalized()
				var ring := []
				for m in 6:
					var bq := TAU * m / 6.0
					ring.append(cc + (out * cos(bq) + tg * sin(bq)) * 0.0021)
				rings.append(ring)
			rings.append(rings[0])
			b.group()
			b.paint(Color(1, 1, 1, 1), P_IRON)
			b.tube(rings, false)
			if side > 0.0 and tr > 0.3:
				# the bell, hanging off the ring's outer side on a little loop
				var hang := c + u.slide(down).normalized() * R * 0.2 + down * (R + 0.002)
				if u.dot(Vector3(side, 0, 0)) < 0.0:
					hang = c - u.slide(down).normalized() * R * 0.2 + down * (R + 0.002)
				var bc := hang + down * 0.012
				b.group()
				b.blob(bc, 7, 12, func(d: Vector3) -> Vector3:
					# a round shoulder flaring to a lipped mouth (d.y up the bell's own axis: bone space, close enough)
					var yy := -d.dot(down)
					var w := 0.0085 * (0.62 + 0.42 * smoothstep(0.4, -0.85, yy))
					var flat := d - down * d.dot(down)
					return flat * w * 1.05 - down * yy * 0.0095)
				b.group()
				b.blob(bc + down * 0.0095, 4, 8, func(d: Vector3) -> Vector3: return d * 0.0028)
				# its loop
				b.group()
				b.round_tube([hang - down * 0.002, hang + down * 0.0035, bc - down * 0.007], Vector3.FORWARD, 5, func(_t: float) -> float: return 0.0011)
	_cache["horns"] = finish(b.commit_rigid())
	return _cache["horns"]


# ---------------- the materials ----------------

static func material(skin_hex := "") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "" and not Color(skin_hex).is_equal_approx(Color(PALETTE["fur"])):
		# a skin colour from the Wardrobe recolours his fur alone (a silver, an arctic, a sooty or a violet fox): each fur
		# tone takes the colour's hue, keeping its own offset from the base red, and its saturation and brightness scaled
		# by how the colour stands to that red; the white, the socks, the clothes stay. (Ted, Dec 11: the old tint
		# multiplied by a luminance ratio, so saturated colours blew past white and halfway mixes went muddy.)
		var tint := Color(skin_hex)
		var base := Color(PALETTE["fur"])
		for k in ["fur", "fur_dark", "fur_tip", "fur_light", "sheen"]:
			var c0: Color = params[k + "_col"]
			params[k + "_col"] = Color.from_hsv(fposmod(tint.h + c0.h - base.h, 1.0),
					clampf(tint.s * c0.s / base.s, 0.0, 1.0), clampf(c0.v * tint.v / base.v, 0.0, 1.0))
	# (Godot turns a Color sent to a vec3 uniform linear, and the shader does it again: send them as seen, pre-undone)
	for k in params:
		params[k] = (params[k] as Color).linear_to_srgb()
	var code := "shader_type spatial;\nrender_mode diffuse_burley;\n" + StoneGLSL.LIB + _shader_code()
	return K.material("vixen", code, params)


static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func flame_material() -> ShaderMaterial:
	var params := {"deep_col": Color("#b02a06"), "mid_col": Color("#ff6a10"), "hot_col": Color("#ffb432"), "core_col": Color("#fff4c4")}
	for k in params:
		params[k] = (params[k] as Color).linear_to_srgb()
	return K.material("vixen_flame", FLAME_SHADER, params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _shader_code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$C", _v3(C)).replace("$EYE", _v3(eye_center(1.0))).replace("$EAX", _v3(eye_axis(1.0))).replace("$GROW", "%.4f" % GROW)
	code = code.replace("$NOSE", _v3(shorten(C + NOSE_C))).replace("$JAWP", _v3(JAW_PIVOT)).replace("$ZC", "%.4f" % Z_CORNER)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_tip_col; uniform vec3 sheen_col; uniform vec3 muzzle_col; uniform vec3 fur_light_col;
uniform vec3 ember_col; uniform vec3 ember_hot_col; uniform vec3 ember_deep_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col;
uniform vec3 nose_col; uniform vec3 lip_col; uniform vec3 mouth_col; uniform vec3 gum_col; uniform vec3 tooth_col; uniform vec3 tongue_col;
uniform vec3 claw_col; uniform vec3 claw_tip_col; uniform vec3 pad_col; uniform vec3 ear_in_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 iron_col; uniform vec3 iron_dark_col; uniform vec3 rust_col;
uniform vec3 cloth_col; uniform vec3 cloth_dark_col; uniform vec3 stripe_col;
uniform vec3 horn_col; uniform vec3 horn_tip_col;
uniform vec3 sock_col; uniform vec3 sock_tip_col; uniform vec3 vest_col; uniform vec3 vest_dark_col; uniform vec3 velvet_col;
uniform vec3 card_col; uniform vec3 card_red_col; uniform vec3 card_black_col; uniform vec3 card_back_col;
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
const float Z_CORNER = $ZC;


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
vec3 fur(vec3 p, vec3 anchor, vec3 n, vec3 flow, float tip, vec3 base, vec3 dk, vec3 tipc, float graze, float squeeze, out float h) {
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
	vec3 c = mix(dk, base, smoothstep(0.08, 0.62, v));
	c = mix(c, tipc, tip * smoothstep(0.45, 0.95, v));
	return c;
}

float g1(float x, float s) { return exp(-(x / s) * (x / s)); }

// How far into a charcoal "sock" a point of his body is (at rest): from just below the elbows and the knees down, the
// edge ragged like a fox's.
float sock_k(vec3 p) {
	float ragged = (n3(p * 34.0) - 0.5) * 0.06;
	float arm = smoothstep(0.68, 0.76, abs(p.x) + ragged) * step(1.55, p.y);
	float leg = smoothstep(0.7, 0.66, p.y + ragged * 0.3) * step(p.y, 1.0);
	return max(arm, leg);
}

// The white bib down the front of his neck and chest (seen in the waistcoat's V).
float bib_k(vec3 p, vec3 n) {
	float ragged = (n3(p * 30.0) - 0.5) * 0.025;
	float w = 0.05 + 0.05 * smoothstep(1.62, 1.9, p.y);
	return smoothstep(0.012, -0.012, abs(p.x) + ragged - w) * smoothstep(1.5, 1.6, p.y) * smoothstep(-0.2, 0.3, n.z) * step(0.0, p.z);
}

// Pips: a playing card's suits, drawn as distance-ish shapes in a unit box (q from the middle, y up): < 0 inside.
float pip(vec2 q, float suit) {
	if (suit < 0.5) {
		// spades: an upside-down heart with a flared stem
		vec2 s = vec2(abs(q.x), -q.y + 0.12) * 1.25;
		float b = s.x * s.x + s.y * s.y - 0.25;   // (under 0 inside the shape, so never pow())
		float hr = b * b * b - s.x * s.x * s.y * s.y * s.y * 0.6;
		float stem = max(abs(q.x) - 0.03 - 0.12 * smoothstep(-0.15, -0.42, q.y), max(q.y + 0.05, -q.y - 0.42));
		return min(hr * 40.0, stem);
	} else if (suit < 1.5) {
		vec2 s = vec2(abs(q.x), q.y + 0.05) * 1.2;
		float b = s.x * s.x + s.y * s.y - 0.25;
		return (b * b * b - s.x * s.x * s.y * s.y * s.y * 0.6) * 40.0;
	} else if (suit < 2.5) {
		return abs(q.x) / 0.62 + abs(q.y) - 0.42;
	}
	// clubs: three round leaves and a stem
	float a = length(q - vec2(0.0, 0.17)) - 0.15;
	float b = length(vec2(abs(q.x) - 0.15, q.y + 0.04)) - 0.15;
	float stem = max(abs(q.x) - 0.03 - 0.1 * smoothstep(-0.1, -0.4, q.y), max(q.y, -q.y - 0.42));
	return min(min(a, b), stem);
}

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
	bool is_lock = abs(part - 11.0) < 0.5;
	bool is_face = abs(part - 1.0) < 0.5;
	bool is_ear = abs(part - 10.0) < 0.5;
	bool is_tail = abs(part - 16.0) < 0.5;
	if (part < 0.5 || is_lock || is_face || is_ear || is_tail) {
		// ---- fur: the body, the locks, the head, the ears, the tail
		vec3 flow = body_flow(p);
		float tip = 0.25;
		float white = 0.0;
		float sock = 0.0;
		float dark = 0.0;
		vec3 q = p - HC;
		if (is_lock) {
			flow = vcol.rgb * 2.0 - 1.0;
			tip = 0.3 + 0.5 * smoothstep(0.3, 1.0, uvv.y);
			white = vcol.a;
			sock = sock_k(p) * (1.0 - white);
		}
		if (is_tail) {
			flow = vcol.rgb * 2.0 - 1.0;
			// the white tip, its edge ragged; a darker grizzle along the top of it
			white = smoothstep(0.79, 0.86, uvv.y + (n3(p * 28.0) - 0.5) * 0.06);
			dark = 0.35 * smoothstep(0.2, 0.9, n0.y) * smoothstep(0.1, 0.3, uvv.y) * (1.0 - white);
			tip = 0.45;
		}
		if (is_face) {
			// the head: back along the muzzle and over the skull, down the cheeks
			flow = normalize(vec3(sign(q.x) * 0.35 * smoothstep(0.03, 0.09, abs(q.x)), -0.25 - 0.5 * smoothstep(0.0, -0.06, q.y), -1.0));
			float chin = smoothstep(0.0, -0.02, q.y - mouth_y(q.z)) * smoothstep(0.02, 0.1, q.z);
			flow = normalize(mix(flow, vec3(0.0, -1.0, -0.4), chin));
			// white below a line from the nose back under the eyes (the muzzle's sides, the lips, the cheeks), the jaw
			// and the throat; red over the bridge, the brow and the back of the head
			float ragged = (n3(p * 45.0) - 0.5) * 0.008;
			float line = mix(0.058, 0.011, smoothstep(-0.02, 0.25, q.z)) + ragged;
			float face_w = smoothstep(0.004, -0.004, q.y - line) * smoothstep(-0.11, -0.05, q.z);
			float throat = smoothstep(-0.035, -0.06, q.y) * smoothstep(-0.14, -0.08, q.z);
			white = clamp(max(face_w, throat), 0.0, 1.0);
			// the dark "tear" line from each eye's inner corner down the side of the muzzle toward the mouth
			vec2 a = vec2(EYE_C.z - HC.z + 0.006, EYE_C.y - HC.y - 0.012);
			vec2 b = vec2(a.x + 0.052, a.y - 0.028);
			vec2 s = vec2(q.z, q.y);
			float tt = clamp(dot(s - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
			float dl = length(s - (a + (b - a) * tt));
			float tear = (1.0 - smoothstep(0.0025, 0.0055 - 0.002 * tt, dl)) * smoothstep(0.012, 0.022, abs(q.x)) * (1.0 - 0.6 * tt);
			dark = max(dark, tear);
			white *= 1.0 - tear;
		}
		if (is_ear) {
			flow = vec3(0.0, 1.0, 0.0);
		}
		if (part < 0.5) {
			white = bib_k(p, n0);
			sock = sock_k(p) * (1.0 - white);
		}
		vec3 base = mix(fur_col, muzzle_col, white);
		vec3 dk = mix(fur_dark_col, muzzle_col * 0.8, white);
		vec3 tipc = mix(fur_tip_col, muzzle_col * 1.04, white);
		base = mix(base, sock_col, sock);
		dk = mix(dk, sock_col * 0.55, sock);
		tipc = mix(tipc, sock_tip_col, sock);
		base = mix(base, fur_dark_col * 0.55, dark);
		dk = mix(dk, fur_dark_col * 0.35, dark);
		if (is_ear) {
			// the back of the ear black from a little way up (the inner face is drawn below)
			float up = smoothstep(0.1, 0.16, q.y + (n3(p * 40.0) - 0.5) * 0.02) * (1.0 - smoothstep(0.05, 0.35, vcol.r));
			base = mix(base, sock_col * 0.7, up);
			dk = mix(dk, sock_col * 0.4, up);
			tipc = mix(tipc, sock_tip_col, up);
		}
		vec3 anchor = (is_face || is_ear) ? HC : vec3(0.0, 1.5, 0.0);
		float graze = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		graze = graze * graze;
		float squeeze = 1.0;
		if (is_ear) { graze = max(graze, 0.6); squeeze = 0.0; }
		float throat_calm = smoothstep(1.9, 2.0, p.y) * smoothstep(-0.03, 0.03, n0.z) * step(part, 1.5) * smoothstep(-0.02, -0.06, p.y - HC.y);
		graze = max(graze, 0.6 * throat_calm);
		squeeze *= 1.0 - 0.5 * throat_calm;
		if (is_lock) { graze = max(graze, 0.45); }
		c = fur(p, anchor, n0, flow, tip, base, dk, tipc, graze, squeeze, h);
		fuzz = 1.0;
		rough = 0.72;
		if (is_face) {
			// the lips black, the slot the mouth's inside (dark red gums by the teeth, black further in)
			float lip = vcol.g;
			c = mix(c, lip_col, smoothstep(0.25, 0.6, lip));
			float slot = vcol.r;
			if (slot > 0.02) {
				vec3 m = mix(gum_col, mouth_col, smoothstep(0.35, 0.9, slot));
				c = mix(c, m, smoothstep(0.02, 0.3, slot));
				fuzz *= 1.0 - smoothstep(0.02, 0.3, slot);
				rough = mix(rough, 0.4, smoothstep(0.02, 0.3, slot));
			}
			// a black rim round each eye (the liner a fox has)
			vec2 e = vec2(abs(q.x) - EYE_C.x, p.y - EYE_C.y);
			c *= 1.0 - 0.6 * exp(-dot(e, e) / 0.00028);
		}
		if (is_ear) {
			// the inner face of the ear: dark skin deep in its hollow, long white hair up out of it
			float inn = vcol.r;
			vec3 eq = p - HC;
			float hair = aa3(n3(vec3(eq.x * 150.0, eq.y * 45.0, eq.z * 150.0)), vec3(eq.x * 150.0, eq.y * 45.0, eq.z * 150.0));
			vec3 deep = mix(muzzle_col * 0.82, ear_in_col, 0.25);
			vec3 furin = mix(muzzle_col * 0.9, muzzle_col * 1.02, hair);
			c = mix(c, mix(furin, deep, smoothstep(0.85, 1.0, inn) * 0.6), smoothstep(0.05, 0.35, inn));
			fuzz *= 1.0 - 0.3 * inn;
		}
		// his hands' and paws' undersides: leathery pads (the palm faces down at rest)
		if (part < 0.5 && ((abs(p.x) > 0.975 && n0.y < -0.55) || (p.y < 0.05 && n0.y < -0.4))) {
			c = pad_col * (0.8 + 0.3 * n3(p * 400.0));
			fuzz = 0.0;
			rough = 0.6;
		}
	} else if (abs(part - 2.0) < 0.5) {
		// ---- the nose: a glossy black button, pebbled, two nostrils at its front
		vec3 q = p - NOSE_P;
		float pb = aa3(n3(p * 900.0), p * 900.0);
		c = nose_col * (0.8 + 0.35 * pb);
		h += 0.0003 * pb;
		vec2 nq = vec2(abs(q.x) - 0.0085, q.y + 0.0014);
		float nos = exp(-dot(nq * vec2(1.0, 1.6), nq * vec2(1.0, 1.6)) / 0.00002) * smoothstep(0.0, 0.008, q.z);
		c *= 1.0 - 0.85 * nos;
		h -= 0.0015 * nos;
		rough = 0.35;
		spec = 0.55;
	} else if (abs(part - 3.0) < 0.5) {
		// ---- the eyes: amber, lit from within, slit pupils, the upper lid lowered (a sly, half-lidded look)
		vec3 ec = vec3(EYE_C.x * sign(p.x), EYE_C.y, EYE_C.z);
		vec3 ax = vec3(EYE_AX.x * sign(p.x), EYE_AX.y, EYE_AX.z);
		vec3 d = p - ec;
		vec3 lat = d - ax * dot(d, ax);
		vec2 e = vec2(dot(lat, normalize(cross(vec3(0, 1, 0), ax))), lat.y) / 0.0152;
		float eo = e.x * sign(p.x);    // (toward the outer corner)
		float r = length(e * vec2(1.0, 1.15));
		float slit = 1.0 - smoothstep(0.08, 0.17, abs(e.x - 0.08 * sign(p.x)) + 0.1 * e.y * e.y);
		vec3 ic = mix(eye_hot_col, eye_col, smoothstep(0.05, 0.7, r));
		ic = mix(ic, ember_deep_col, smoothstep(0.7, 1.0, r));
		ic *= 1.0 - 0.85 * slit * step(r, 0.85);
		float lid = smoothstep(0.0, 0.08, e.y - (0.16 + 0.22 * eo));
		c = mix(ic * 0.45, fur_dark_col * 0.25, lid);
		emit = ic * (1.4 - 1.0 * slit) * (1.0 - lid);
		rough = mix(0.12, 0.7, lid);
		spec = mix(0.75, 0.3, lid);
	} else if (abs(part - 4.0) < 0.5) {
		// ---- teeth
		c = tooth_col * (0.9 + 0.12 * n3(p * 600.0));
		rough = 0.35;
		spec = 0.5;
	} else if (abs(part - 5.0) < 0.5) {
		// ---- claws: black, glossy, paler at the point
		c = mix(claw_col, claw_tip_col, smoothstep(0.55, 1.0, uvv.y));
		c *= 0.85 + 0.2 * n3(vec3(uvv.x * 30.0, uvv.y * 4.0, 0.0));
		rough = 0.3;
		spec = 0.55;
	} else if (abs(part - 6.0) < 0.5) {
		// ---- leather (the belt, the coiled leash): crimson, grained, darker at the edges, stitched; brass studs
		float gr = n3(p * 700.0) * 0.6 + n3(p * 160.0) * 0.4;
		c = mix(leather_dark_col, leather_col, 0.45 + 0.55 * gr);
		h += 0.0004 * gr;
		rough = 0.55;
		spec = 0.38;
		float across = uvv.x;
		float face = 1.0 - smoothstep(0.0, 0.06, abs(across - 0.25) - 0.18);
		c *= 0.7 + 0.3 * face;
		float st = step(0.5, fract(uv2v.x / 0.008)) * (1.0 - smoothstep(0.0, 0.012, abs(abs(across - 0.25) - 0.165)));
		c *= 1.0 - 0.35 * st;
		if (vcol.b > 0.5) {
			float along = uv2v.x / 0.045;
			vec2 rv = vec2((fract(along) - 0.5) * 0.045, (across - 0.25) * 0.1);
			float rivet = 1.0 - smoothstep(0.0028, 0.0036, length(rv));
			c = mix(c, iron_col, rivet);
			h += 0.001 * rivet * (1.0 - smoothstep(0.0, 0.0036, length(rv)));
			metal = rivet * 0.85;
			rough = mix(rough, 0.3, rivet);
		}
	} else if (abs(part - 7.0) < 0.5) {
		// ---- brass: polished gold, a little tarnish in the hollows
		float hm = fbm(p * 120.0);
		c = mix(iron_dark_col, iron_col, 0.55 + 0.45 * hm);
		c = mix(c, rust_col, smoothstep(0.66, 0.82, fbm(p * 60.0 + 3.0)) * 0.35);
		metal = 0.85;
		rough = 0.28;
		spec = 0.6;
	} else if (abs(part - 8.0) < 0.5) {
		// ---- the breeches: charcoal twill, a fine gold pinstripe round the legs (round the hips above them)
		float wv = aa(0.5 + 0.5 * sin((p.x + p.y) * 2600.0), (p.x + p.y) * 2600.0);
		c = mix(cloth_dark_col, cloth_col, 0.6 + 0.25 * fbm(p * 30.0) + 0.15 * wv);
		float ang;
		if (p.y < 0.98 || abs(p.x) > 0.1) {
			ang = atan(p.z, abs(p.x) - 0.145) * 0.105;
		} else {
			ang = atan(p.z, p.x) * 0.2;
		}
		float sv = ang / 0.022;
		float line = 1.0 - smoothstep(0.035, 0.09, abs(fract(sv) - 0.5) * 2.0 - 0.9 + 0.9);
		line = aa(line, sv);
		float pin = 1.0 - smoothstep(0.0, 0.08, abs(fract(sv) - 0.5));
		pin = mix(pin, 0.12, smoothstep(0.3, 1.0, fwidth(sv)));
		c = mix(c, stripe_col, pin * 0.55 * (1.0 - vcol.r));
		rough = 0.82;
		spec = 0.25;
		fuzz = 0.25;
		if (vcol.r > 0.5) {
			c *= 0.75;
		}
	} else if (abs(part - 9.0) < 0.5) {
		// ---- horns: glossy ebony, a fine spiral ridge, a touch lighter toward the tip
		float t = uvv.y;
		float ridge = aa(0.5 + 0.5 * sin(t * 60.0 + uvv.x * 6.2832), t * 60.0 / 6.2832);
		c = mix(horn_col, horn_tip_col, smoothstep(0.4, 1.0, t)) * (0.9 + 0.15 * ridge);
		h += 0.00025 * ridge;
		rough = 0.24;
		spec = 0.65;
	} else if (abs(part - 13.0) < 0.5) {
		c = tongue_col * (0.85 + 0.2 * n3(p * 900.0));
		rough = 0.28;
		spec = 0.6;
	} else if (abs(part - 12.0) < 0.5) {
		c = pad_col * (0.8 + 0.3 * n3(p * 400.0));
		rough = 0.6;
	} else if (abs(part - 14.0) < 0.5) {
		// ---- the waistcoat: plum and black harlequin diamonds, each edged in a hairline of gold; a satin sheen
		float u = atan(p.x, p.z) * 0.15;
		vec2 dd = vec2(u / 0.036, (p.y - 1.4) / 0.062);
		float da = dd.x + dd.y;
		float db = dd.x - dd.y;
		float chk = mod(floor(da) + floor(db), 2.0);
		float fw = max(fwidth(da), fwidth(db));
		chk = mix(chk, 0.5, smoothstep(0.3, 0.9, fw));
		float ed = min(min(fract(da), 1.0 - fract(da)), min(fract(db), 1.0 - fract(db)));
		float gl = (1.0 - smoothstep(0.02, 0.05, ed)) * (1.0 - smoothstep(0.2, 0.6, fw));
		float dm = fbm(p * 70.0);
		c = mix(vest_col, vest_dark_col, chk) * (0.9 + 0.18 * dm);
		c = mix(c, stripe_col * 0.85, gl * 0.7);
		rough = 0.5;
		spec = 0.45;
		fuzz = 0.35;
		if (vcol.g > 0.5) {
			// the lining (seen at the armholes and the edges): crimson satin
			c = velvet_col * (0.85 + 0.2 * dm);
			rough = 0.4;
		}
		if (vcol.b > 0.5) {
			// a pocket's welt: a darker band
			c *= 0.6;
		}
		if (vcol.r > 0.5) {
			// gold piping
			c = mix(iron_dark_col, iron_col, 0.6 + 0.4 * n3(p * 500.0));
			metal = 0.7;
			rough = 0.32;
			spec = 0.6;
			fuzz = 0.0;
		}
	} else if (abs(part - 15.0) < 0.5) {
		// ---- a playing card: an ivory face with a big pip in the middle and small ones in two corners; the back crimson
		// with a gold lattice and border (UV: across its width, up its height)
		vec2 uv = uvv;
		vec2 asp = vec2(0.7, 1.0);
		float suit = floor(vcol.r * 4.0 + 0.5);
		bool red = suit > 0.5 && suit < 2.5;
		if (vcol.g > 0.5) {
			vec2 g = (uv - 0.5) * asp * 14.0;
			float lat = min(abs(fract(g.x + g.y) - 0.5), abs(fract(g.x - g.y) - 0.5));
			float border = step(min(min(uv.x, 1.0 - uv.x) * 0.7, min(uv.y, 1.0 - uv.y)), 0.06);
			c = mix(card_back_col, stripe_col, max(1.0 - smoothstep(0.06, 0.14, lat), border * (1.0 - step(min(min(uv.x, 1.0 - uv.x) * 0.7, min(uv.y, 1.0 - uv.y)), 0.035))));
			c = mix(c, card_col, step(min(min(uv.x, 1.0 - uv.x) * 0.7, min(uv.y, 1.0 - uv.y)), 0.035));
		} else {
			vec3 ink = red ? card_red_col : card_black_col;
			c = card_col * (0.95 + 0.06 * n3(p * 400.0));
			float big = pip((uv - 0.5) * asp / 0.42, suit);
			float k1 = pip((uv - vec2(0.15, 0.86)) * asp / 0.14, suit);
			float k2 = pip(-(uv - vec2(0.85, 0.14)) * asp / 0.14, suit);
			float ink_k = 1.0 - smoothstep(-0.01, 0.01, min(big, min(k1, k2)));
			c = mix(c, ink, ink_k);
		}
		rough = 0.45;
		spec = 0.4;
	} else if (abs(part - 17.0) < 0.5) {
		// ---- crimson velvet (the bow tie, the neckband, the stolen collar): a deep pile, bright at the grazing edges;
		// gold studs where COLOR.b says (UV2.x metres along a strap)
		float pile = n3(p * 900.0);
		c = velvet_col * (0.75 + 0.2 * pile);
		rough = 0.85;
		spec = 0.2;
		fuzz = 0.7;
		if (vcol.b > 0.5) {
			float along = uv2v.x / 0.03;
			vec2 rv = vec2((fract(along) - 0.5) * 0.03, (uvv.x - 0.25) * 0.08);
			float stud = 1.0 - smoothstep(0.0022, 0.003, length(rv));
			c = mix(c, iron_col, stud);
			metal = stud * 0.85;
			fuzz *= 1.0 - stud;
		}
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
