# The Ferret Witch's head (demon; Dec 13, Ted: "she deserves a naughty witch too - maybe if a ferret skin worked on an
# existing demon body, some sort of ferret-weasel-looking demon"), her crown (a witch's hat with little horns through
# it) and the one shader every part of her is painted with. An ORIGINAL anthropomorphic ferret witch: cheeky, warm,
# a bit of a pest, never scary.
#   - a ferret's head: a long, low skull flat on top, plump cheeks, a blunt little muzzle ending in a pink button nose,
#     a small rounded chin; ONE seamless shell, the union of a few smooth convex parts seen from one middle (_radius, as
#     skunk_demon_head.gd's, which it started from), drawn a little big (GROW) as a cartoon animal's head is;
#   - the sable ferret's colours: a dark "bandit mask" across her eyes, a cream blaze up between them, a white muzzle
#     and chin, cream cheeks and bib, warm sable fur over her crown and down her nape;
#   - big glossy garnet eyes (a faint ember glow: she's a demon) under sly half-lids, lashes flicked out; a lopsided
#     grin curling up on her left with two little fangs; whiskers off dotted whisker pads;
#   - and she can't keep still, she is casing the place (PEST, a round of 12 s from TIME): she sniffs the air, nose and muzzle
#     wriggling and whiskers fanned out, peers to one side and the other with an animal's amber shine in her eyes, flicks an ear,
#     blinks, and gives a slow wink with the eye on her grin's side;
#   - small round ears low on the sides of her head, cream-rimmed, dusky pink inside; fluffy cheek tufts;
#   - her crown (ferret_witch.gd's CROWN): a patched, crumpled witch's hat, its tall crown bent over at the tip with a
#     brass crescent moon hanging off it, a mustard band with a brass buckle, two small ivory horns poking out through
#     torn holes near its foot. Any demon can wear it (fitted to the hull: crown()).
# Fur (body, head, locks, tail) is drawn in the shader from the REST position and the rest normal (CUSTOM1, added by
# finish()): strands along a flow, clumps, a soft sheen at the edges. Lattice noise uses an integer hash (never the sin
# hash). Colours are written as seen and turned linear once.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")

# The head's middle for its surface (every part contains it).
const C := Vector3(0.0, 2.04, 0.02)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#5a3c28", "fur": "#5a3c28", "fur_dark": "#24170f", "fur_tip": "#8a6a4c", "sheen": "#d8b48a",
	"cream": "#eadcc0", "cream_dark": "#cbb696", "cream_tip": "#fff8ea", "white": "#f6f1e8",
	"mask": "#2a1c14", "mask_dark": "#120b07",
	"eye": "#8a1426", "eye_hot": "#ff6a3a", "eye_ring": "#2a0610", "pupil": "#060304",
	"nose": "#e08a94", "nose_dark": "#9a4a56", "lip": "#2a1612", "tooth": "#f6f0e2", "lash": "#0c0806",
	"claw": "#2a2220", "claw_tip": "#e4dcd2", "pad": "#5a3a3a", "ear_in": "#b07c74",
	"cloth": "#5a3278", "cloth_dark": "#2a163a", "cloth_hi": "#7a52a0",
	"under": "#2f4a3e", "under_dark": "#141f1a",
	"patch1": "#c9972e", "patch2": "#5e7a34", "patch3": "#2e7a7a", "patch4": "#a0789a", "stitch": "#eedc9a",
	"lace": "#d9a836",
	"stripe1": "#6b3fa0", "stripe2": "#17121c", "boot": "#1e1612", "boot_hi": "#5a4638",
	"leather": "#3a2418", "metal": "#d8a83c", "metal_dark": "#6a4612",
	"hat": "#2a2034", "hat_dark": "#0f0b14", "hat_in": "#3e2350", "ribbon": "#d29a2a", "ribbon_dark": "#7a5210",
	"horn": "#ece2cf", "horn_dark": "#9c8e78", "horn_tip": "#5a2a52",
	"iron": "#2a2a2e", "brew": "#6adf3a", "brew_hot": "#d8ff8a",
	"whisker": "#1a1210",
}

const P_FUR := 0.0         # the body (her dress's bodice and sleeves painted on it, fur where it isn't)
const P_FACE := 1.0        # the head's shell
const P_NOSE := 2.0
const P_EYE := 3.0
const P_TOOTH := 4.0
const P_CLAW := 5.0        # UV.y along it (the point lighter)
const P_SKIRT := 6.0       # COLOR.r 1 the outer tier (0 the petticoat); COLOR.g 1 the inner face; UV.y down it
const P_LEG := 7.0         # her legs and feet: striped stockings, pointed boots (and their curled toes)
const P_HAT := 8.0         # the hat's felt (COLOR.r 1 the brim's underside lining; UV the cone's round and up)
const P_HORN := 9.0        # UV.y root to tip
const P_EAR := 10.0        # COLOR.r: the ear's inner face
const P_LOCK := 11.0       # a lock of fur: COLOR.rgb its direction (* 0.5 + 0.5); UV.y along
const P_LASH := 13.0
const P_METAL := 14.0      # brass: buckles, the moon, eyelets
const P_TAIL := 15.0       # the tail: COLOR.rgb the fur's direction, COLOR.a how dark (the tip)
const P_LEATHER := 16.0    # the belt (UV2.x along it)
const P_RIBBON := 17.0     # mustard satin: the hat's band, the bow on her tail
const P_IRON := 18.0       # the cauldron charm
const P_BREW := 19.0       # its bubbling brew
const P_SLEEVE := 20.0     # the bell cuffs (COLOR.g 1 the inner face)
const P_WHISK := 21.0

const EYE := Vector2(0.04, 0.019)   # an eye's middle from C (x out, y up)
const EYE_R := 0.0185

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "FerretWitch_Head", head_mesh(), mat).set_meta("card_time", 7.0)      # (her card has the wink)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > C.y + 0.07:
			out.append(to_bone * grow(p))
	_cache["hull"] = out
	return out


# The same with the back of the skull further down (but no snout), for a crown that lies on the head (Characters.crown_hull): a
# band sits lower behind than hull() reaches.
static func worn_hull() -> PackedVector3Array:
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > C.y + 0.07 or (p.z < C.z and p.y > C.y - 0.06):
			out.append(to_bone * grow(p))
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
# underneath. COLOR carries the fur's direction; UV.y runs root to edge. out(p): outward.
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


# The muzzle: a blunt little ferret's muzzle, from between the cheeks to a rounded end under the nose, its bridge
# running nearly level from the brow (< 1 inside).
static func _muzzle_f(q: Vector3) -> float:
	var tz := clampf(q.z / 0.145, 0.0, 1.0)
	var rx := lerpf(0.044, 0.02, pow(tz, 0.95))
	var ry := lerpf(0.04, 0.0205, tz)
	var yc := lerpf(0.0, -0.012, tz)
	var z := (q.z - 0.064) / 0.083
	return pow(absf(q.x) / rx, 2.2) + pow(absf(q.y - yc) / ry, 2.2) + pow(absf(z), 4.0)


# The lower jaw: under the muzzle, shorter, rounding to a small chin.
static func _jaw_f(q: Vector3) -> float:
	var tz := clampf(q.z / 0.11, 0.0, 1.0)
	var rx := lerpf(0.041, 0.017, pow(tz, 0.85))
	var ry := lerpf(0.044, 0.016, tz)
	var yc := lerpf(-0.03, -0.035, tz)
	var z := (q.z - 0.05) / 0.07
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


# The union's distance from C along d: a long low skull, the throat, plump cheeks, the muzzle and the jaw, softly maxed.
static func _radius(d: Vector3) -> float:
	var r := _ell(d, Vector3(0.0, 0.032, -0.036), Vector3(0.087, 0.083, 0.104))             # the skull
	r = smax(r, _ell(d, Vector3(0.0, -0.045, -0.048), Vector3(0.062, 0.058, 0.07)), 0.024)   # the throat
	r = smax(r, _ell(d, Vector3(0.042, -0.013, 0.0), Vector3(0.057, 0.049, 0.06)), 0.022)    # her left cheek
	r = smax(r, _ell(d, Vector3(-0.042, -0.013, 0.0), Vector3(0.057, 0.049, 0.06)), 0.022)
	r = smax(r, _bis(d, _muzzle_f, 0.3), 0.024)
	r = smax(r, _bis(d, _jaw_f, 0.3), 0.012)
	return r


# The surface the way d points (from C): the union, sockets for the eyes, a soft brow over each, a little stop
# between them, plump whisker pads either side of the muzzle.
static func _base(d: Vector3) -> Vector3:
	var p := d * _radius(d)
	if p.z > -0.04:
		var f := smoothstep(-0.04, 0.0, p.z)
		var ax := absf(p.x)
		var push := 0.0
		push -= 0.0072 * g2(ax - EYE.x, p.y - EYE.y, 0.022, 0.017)
		push += 0.0035 * g2(ax - EYE.x - 0.004, p.y - EYE.y - 0.025, 0.026, 0.009)
		push -= 0.0028 * g(p.x, 0.012) * g(p.y - EYE.y - 0.01, 0.02)
		push += 0.0035 * g2(ax - 0.02, p.y + 0.024, 0.014, 0.011) * smoothstep(0.08, 0.11, p.z)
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
	return Vector3(EYE.x * s, rim.y, rim.z - 0.0068)


static func eye_axis(s: float) -> Vector3:
	return Vector3(0.32 * s, 0.03, 0.95).normalized()


# Her mouth's line (from C) at depth z on side s: a grin, curling higher on her left (the cheeky side).
static func mouth_y(z: float, s: float) -> float:
	return -0.033 + (0.011 + (0.006 if s > 0.0 else 0.0)) * smoothstep(0.112, 0.055, z)


# ---------------- the mesh ----------------

# The neck's radius at height y: the women's head neck (F.NECK), never inside the torso's sheath.
static func neck_r(y: float) -> float:
	return maxf(K.curve(F.NECK, clampf(y, 1.84, 2.04)), F.neck_skin_r(clampf(y, 1.84, 2.04))) + 0.0016


static func neck_point(y: float, a: float, d: float) -> Vector3:
	var r := neck_r(y) + d
	return Vector3(cos(a) * r, y, sin(a) * r * 1.05 + F.neck_zc(clampf(y, 1.84, 2.04)))


const ROWS := 60
const COLS := 74

# The whole head is drawn GROW times the size it is built at (about a point in the neck just over the ruff), easing in
# between GROW_Y0 and GROW_Y1 so the neck widens into it (a cartoon animal's head, a little big, as the Skunk Diva's).
# Only the drawn points move: CUSTOM0 keeps the built ones, so every mask in the shader is measured in the shapes above.
const GROW := 1.26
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
		return 1.0 + 2.4 * exp(-pow((th - 1.42) / 0.2, 2.0)) + 1.4 * exp(-pow((th - 1.86) / 0.2, 2.0)))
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
			# round and big, its outer corner lifted a touch
			var q := Vector3(dd.dot(side), dd.y, dd.dot(ax))
			var r := Vector3(EYE_R * 1.1, EYE_R * 0.98, EYE_R)
			return side * q.x * r.x + Vector3.UP * (q.y + 0.12 * q.x * s) * r.y + ax * q.z * r.z)
		_lashes(b, s)
		_whiskers(b, s)
	_nose(b)
	_fangs(b)
	_head_locks(b)
	_cache["head"] = finish(b.commit(), true)
	return _cache["head"]


# The nose: a pink button, a rounded triangle wider at the top, two little nostrils (painted).
static func _nose(b) -> void:
	var d := Vector3(0.0, -0.07, 1.0).normalized()
	var tip := C + d * _radius(d)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_NOSE)
	blob_fixed(b, tip + Vector3(0, 0.002, -0.0045), 10, 16, func(dd: Vector3) -> Vector3:
		var w := 0.0118 * (1.0 + 0.32 * clampf(dd.y, -1.0, 1.0))
		var k := pow(pow(absf(dd.x) / w, 2.5) + pow(absf(dd.y) / 0.0088, 2.5) + pow(absf(dd.z) / 0.0095, 2.5), -1.0 / 2.5)
		return dd * k)


# Two little fangs over the lower lip, the one on the grin's side a touch longer.
static func _fangs(b) -> void:
	for s: float in [-1.0, 1.0]:
		var z := 0.104
		var root := surface_at(0.0115 * s, mouth_y(z, s) + 0.0016)
		var L := 0.0082 if s > 0.0 else 0.0068
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TOOTH)
		var path := K.spline([root + Vector3(0, 0.002, -0.003), root + Vector3(0.0004 * s, -L * 0.4, 0.0006), root + Vector3(0.0008 * s, -L, 0.0)], 5)
		b.round_tube(path, Vector3(0, 0, 1), 6, func(t: float) -> float: return 0.0027 * (1.0 - t) + 0.0002)


# Lashes: five along the outer half of each upper lid, longer toward the corner, flicked up and out.
static func _lashes(b, s: float) -> void:
	var ec := eye_center(s)
	var ax := eye_axis(s)
	var side := Vector3(0, 1, 0).cross(ax).normalized() * s
	for k in 5:
		var a := lerpf(0.6, 0.1, float(k) / 4.0)          # round the lid from near the top to the outer corner
		var root := ec + side * cos(a) * EYE_R * 1.08 + Vector3.UP * sin(a) * EYE_R * 0.8 + ax * 0.0048
		var L := lerpf(0.009, 0.017, float(k) / 4.0)
		var dir := (side * (0.55 + 0.5 * float(k) / 4.0) + Vector3.UP * 0.85 + ax * 0.3).normalized()
		var pts := [root, root + dir * L * 0.5 + ax * 0.002, root + dir * L + Vector3.UP * 0.002 - ax * 0.001]
		lock(b, pts, ax, 0.0026, 0.0009, P_LASH, 5, 5)


# Three whiskers each side off the whisker pad, out, back and drooping a little (tapered, not hair-thin: at game
# distance a thinner one would shimmer).
static func _whiskers(b, s: float) -> void:
	for k in 3:
		var y := -0.019 - 0.0055 * k
		var r0 := surface_at(0.024 * s, y) - Vector3(0, 0, 0.002)
		var dir := Vector3(s, 0.16 - 0.15 * k, -0.22).normalized()
		var L := 0.075 - 0.008 * k
		var path := K.spline([r0, r0 + dir * L * 0.35, r0 + dir * L * 0.7 + Vector3(0, -0.004, 0), r0 + dir * L + Vector3(0, -0.011, 0)], 6)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_WHISK)
		b.round_tube(path, Vector3.UP, 4, func(t: float) -> float: return 0.0014 * (1.0 - 0.7 * t))


# A small round ear low on the side of her head, tipped out: cream-rimmed, pink inside.
const EAR_Y := 0.016
const EAR_UP := 0.66
static func _ear(b, s: float) -> void:
	# (Dec 14: set a little lower and tipped further out than at first: their tops came up through her hat's brim just
	# outside the crown's foot, a cream sliver under the band seen up close)
	var d0 := Vector3(0.082 * s, EAR_Y, -0.05).normalized()
	var c := C + d0 * _radius(d0) * 0.9
	var along := Vector3(0.8 * s, EAR_UP, -0.15).normalized()
	var fn := Vector3(0.35 * s, 0.05, 1.0)
	fn = (fn - along * fn.dot(along)).normalized()
	var across := along.cross(fn).normalized()
	if across.y < 0.0:
		across = -across
	var L := 0.038
	var W := 0.032
	var T := 0.013
	b.group()
	var rows := []
	var cols := []
	var lat := 12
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
			# round: full at the base, a round top (a half disc)
			var prof := sqrt(maxf(1.0 - pow(t, 2.0), 0.0)) * (0.85 + 0.15 * (1.0 - t)) + 0.03
			var vv := v * W * prof
			var hollow := -0.008 * prof * maxf(1.0 - v * v * 1.3, 0.0) * smoothstep(0.05, 0.3, t) * smoothstep(-0.2, 0.6, w)
			var back := T * prof * w * (1.0 if w > 0.0 else 0.75)
			row.append(c + along * (t * L) + across * vv + fn * (back + hollow))
			crow.append(Color(clampf(w * 1.6, 0.0, 1.0) * smoothstep(0.8, 0.45, absf(v)) * smoothstep(0.9, 0.6, t), 0, 0, 1))
		rows.append(row)
		cols.append(crow)
	b.paint(Color(0, 0, 0, 1), P_EAR)
	grid_col(b, rows, cols, func(p: Vector3) -> Vector3: return p - c - along * along.dot(p - c), true)


# Fluffy cheek tufts swept back below her ears (cream).
static func _head_locks(b) -> void:
	var roots := []
	var nrms := []
	var outs := []
	var lens := []
	var n := 40
	for j in n:
		var th := lerpf(0.45 * PI, 1.55 * PI, float(j) / (n - 1))
		var radial := Vector3(sin(th), cos(th), 0.0)
		var d := (radial + Vector3(0, 0, -0.3)).normalized()
		roots.append(C + d * _radius(d) * 0.94 + Vector3(0, -0.006, 0))
		nrms.append(d)
		var side := absf(sin(th))
		outs.append((radial * (0.75 + 0.25 * side) + Vector3(0.0, -0.3, -0.75)).normalized())
		lens.append((0.02 + 0.026 * side) * (0.7 + 0.3 * smoothstep(0.45 * PI, 0.7 * PI, minf(th, TAU - th))))
	ruff(b, roots, nrms, outs, lens, 9.0, 0.3, 0.007, func(p: Vector3) -> Vector3:
		return p - (C + Vector3(0, 0, -0.04)), false, func(p: Vector3, v: float) -> Vector3:
			var rel := p - C
			var dn := rel.normalized()
			var lim := _radius(dn) + 0.002 + 0.004 * v
			return C + dn * lim if rel.length() < lim else p)


# ---------------- the crown: a witch's hat with horns through it ----------------
# Built for her own (grown) head in model space at rest, hung on the head bone by ferret_witch.gd's crown(), which
# scales and seats it on any other head the hull describes.

const HAT_TILT := Vector3(-0.1, 0.0, 0.1)    # tipped back and toward her left, rakish
# the crown's foot (half width, half depth; Dec 14: a little roomier, 0.116 x 0.13 before: the back of her skull came out
# through the felt just above the brim)
const HAT_R := Vector2(0.12, 0.137)
const BRIM_R := Vector2(0.25, 0.262)
const HAT_H := 0.33

# The hat's own frame: its foot's middle and its basis (up its axis).
static func hat_frame() -> Transform3D:
	var o := grow(C + Vector3(0.0, 0.068, -0.03))
	var bs := Basis.from_euler(HAT_TILT)
	return Transform3D(bs, o)


# The crown's spine (in the hat's frame): up, buckling back at two thirds, the tip flopping back and to her left.
static func _cone_path() -> Array:
	if not _cache.has("cone_path"):
		var pts := [Vector3(0, -0.012, 0), Vector3(0, 0.06, -0.004), Vector3(0.004, 0.14, -0.016), Vector3(0.008, 0.215, -0.036),
				Vector3(0.016, 0.268, -0.07), Vector3(0.036, 0.296, -0.122), Vector3(0.066, 0.29, -0.17), Vector3(0.09, 0.262, -0.198)]
		_cache["cone_path"] = K.spline(pts, 30)
	return _cache["cone_path"]


static func _cone_r(t: float) -> Vector2:
	var k := pow(1.0 - t, 0.95) * (1.0 + 0.05 * sin(PI * minf(t * 1.6, 1.0))) + 0.012
	# crumpled where it buckles
	k *= 1.0 - 0.07 * exp(-pow((t - 0.55) / 0.07, 2.0))
	return HAT_R * k


# The brim's top (k 0 at the crown's foot .. 1 its edge), angle a (0 her left, PI/2 her front), in the hat's frame:
# a soft wave round it, drooping at the front and back.
static func _brim_pt(a: float, k: float, under: bool) -> Vector3:
	var r0 := Vector2(cos(a) * HAT_R.x, sin(a) * HAT_R.y)
	var r1 := Vector2(cos(a) * BRIM_R.x, sin(a) * BRIM_R.y) * (1.0 + 0.03 * sin(a * 5.0 + 0.7))
	var q := r0.lerp(r1, k)
	var fb := sin(a) * sin(a)
	var y := -0.006 - (0.022 * fb + 0.006) * pow(k, 1.8) + 0.008 * sin(a * 5.0 + 0.7) * k * k + 0.01 * cos(a) * cos(a) * pow(k, 2.5)
	var th := 0.0055 * (1.0 - 0.35 * k) + 0.002
	if under:
		y -= th
	return Vector3(q.x, y, q.y)


# Where each horn comes out through the hat (model space): [left, right]; the shader tears the felt round them.
static func horn_holes() -> Array:
	if not _cache.has("holes"):
		hat_mesh()
	return _cache["holes"]


static func _horn_pts(s: float) -> Array:
	var fr := hat_frame()
	var rel := [Vector3(0.05, 0.004, 0.05), Vector3(0.085, 0.03, 0.054), Vector3(0.118, 0.064, 0.05), Vector3(0.142, 0.1, 0.036),
			Vector3(0.152, 0.136, 0.014), Vector3(0.148, 0.162, -0.008)]
	var out := []
	for q: Vector3 in rel:
		out.append(fr * Vector3(q.x * s, q.y, q.z))
	return out


static func hat_mesh() -> ArrayMesh:
	if _cache.has("hat"):
		return _cache["hat"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var fr := hat_frame()
	# the crown: a crumpled cone along its spine (UV.x round, UV.y up)
	var path := _cone_path()
	var frs: Array = K.frames(path, Vector3(0, 0, 1))
	var sides := 24
	var rings := []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var r := _cone_r(t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			var dent := 1.0 + 0.035 * (K.noise2(a * 1.3 + 2.0, t * 3.0) - 0.5) * smoothstep(0.1, 0.4, t)
			var p: Vector3 = (path[i] as Vector3) + ((frs[i][0] as Vector3) * cos(a) * r.x + (frs[i][1] as Vector3) * sin(a) * r.y) * dent
			ring.append(fr * p)
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HAT)
	b.tube(rings, true)
	# the brim: its cross-section (top out, round the edge, under back in) carried round
	var n := 50
	var kr := 7
	var secs := []
	for j in n + 1:
		var a := TAU * (j % n) / n
		var sec := []
		for i in kr + 1:
			sec.append(fr * _brim_pt(a, float(i) / kr, false))
		for i in range(kr, -1, -1):
			sec.append(fr * _brim_pt(a, float(i) / kr, true))
		secs.append(sec)
	b.group()
	var base: int = b.v.size()
	b.paint(Color(0, 0, 0, 1), P_HAT)
	b.tube(secs, false)
	# (the underside: the lining)
	var m: int = (kr + 1) * 2
	for j in n + 1:
		for i in range(0, m):
			var c: Color = b.col[base + j * m + i]
			c.g = 1.0
			if i > kr:
				c.r = 1.0
			b.col[base + j * m + i] = c
	# the band: a mustard ribbon round the crown's foot, a brass buckle on its front. (Dec 14: its lower edge goes down
	# into the brim: it stopped 3.6 mm above it, and in that slit, seen up close, the fur under the hat showed through)
	var band := []
	for k in 5:
		var u := float(k) / 4.0
		var t := lerpf(0.0, 0.075, u)
		var i := int(t * (path.size() - 1))
		var r := _cone_r(t) + Vector2.ONE * (0.003 + 0.0015 * pow(sin(PI * u), 0.4))
		var ring := []
		for j in 40:
			var a := TAU * j / 40.0
			ring.append(fr * ((path[i] as Vector3) + ((frs[i][0] as Vector3) * cos(a) * r.x + (frs[i][1] as Vector3) * sin(a) * r.y)))
		band.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_RIBBON)
	b.tube(band, false)
	_buckle(b, fr)
	# the horns, coming up through torn holes in the felt
	var holes := []
	for s: float in [1.0, -1.0]:
		var pts := _horn_pts(s)
		var hp := K.spline(pts, 22)
		var cnt := hp.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_HORN)
		b.sweep(hp, fr.basis * Vector3(0, 0, 1), 10, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 10.0
			var r := lerpf(0.0155, 0.0014, pow(t, 0.8)) * (1.0 + 0.05 * sin(t * 36.0) * (1.0 - t))
			return Vector2(cos(a) * r, sin(a) * r * 1.08), true)
		# where it leaves the cone: the first point outside the crown's surface (in the hat's frame)
		var inv := fr.affine_inverse()
		var hole := pts[2] as Vector3
		for i in cnt:
			var q: Vector3 = inv * (hp[i] as Vector3)
			var t := clampf(q.y / 0.3, 0.0, 1.0)
			var r := _cone_r(t)
			if pow(q.x / r.x, 2.0) + pow(q.z / r.y, 2.0) > 1.0:
				hole = hp[i]
				break
		holes.append(hole)
	_cache["holes"] = holes
	_moon(b, fr, path, frs)
	_cache["hat"] = finish(b.commit_rigid())
	return _cache["hat"]


# A brass buckle on the band's front: a rounded square frame, a bar across it.
static func _buckle(b, fr: Transform3D) -> void:
	var path := _cone_path()
	var t := 0.048
	var i := int(t * (path.size() - 1))
	var r := _cone_r(t)
	var c := fr * ((path[i] as Vector3) + Vector3(0, 0, r.y + 0.008))
	var nz := (fr.basis * Vector3(0, 0, 1)).normalized()
	var ux := (fr.basis * Vector3(1, 0, 0)).normalized()
	var uy := (fr.basis * Vector3(0, 1, 0)).normalized()
	var loop := []
	for k in 25:
		var a := TAU * k / 24.0
		var q := Vector2(cos(a), sin(a))
		q = q.sign() * Vector2(pow(absf(q.x), 0.45), pow(absf(q.y), 0.45))
		loop.append(c + ux * q.x * 0.019 + uy * q.y * 0.0135)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	b.round_tube(loop, nz, 6, func(_t: float) -> float: return 0.0028, false)
	b.group()
	b.round_tube([c - uy * 0.018 + nz * 0.001, c + uy * 0.018 + nz * 0.001], ux, 6, func(_t: float) -> float: return 0.0022)


# A little brass crescent moon hanging off the hat's bent tip on a short loop.
static func _moon(b, fr: Transform3D, path: Array, _frs: Array) -> void:
	var tip := fr * (path[path.size() - 1] as Vector3)
	var c := tip + Vector3(0.0, -0.05, 0.0)
	var face := (fr.basis * Vector3(0.6, 0, 0.8)).normalized()
	var side := Vector3.UP.cross(face).normalized()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	b.round_tube([tip + Vector3(0, -0.004, 0), tip + Vector3(0.001, -0.016, 0.0), c + Vector3(0, 0.022, 0)], face, 5, func(_t: float) -> float: return 0.0018)
	var arc := []
	for k in 15:
		var a := lerpf(-2.3, 2.3, k / 14.0)
		arc.append(c + (Vector3.UP * cos(a) + side * sin(a)) * 0.02)
	b.group()
	b.round_tube(arc, face, 8, func(t: float) -> float: return 0.0072 * pow(sin(PI * t), 0.8) + 0.0006)


# ---------------- the materials ----------------

static func material(skin_hex := "") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "" and not Color(skin_hex).is_equal_approx(Color(PALETTE["fur"])):
		# a skin colour from the Wardrobe tints her sable fur and her mask (the cream stays cream)
		var tint := Color(skin_hex)
		for k in ["fur", "fur_dark", "fur_tip", "mask", "mask_dark"]:
			var c0: Color = params[k + "_col"]
			params[k + "_col"] = c0.lerp(tint * clampf(0.35 + c0.get_luminance() * 2.0, 0.3, 1.0), 0.6)
	var code := "shader_type spatial;\nrender_mode diffuse_burley;\n" + _shader_code()
	return K.material("ferret_witch", code, params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _shader_code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var holes := horn_holes()
	var code := SHADER.replace("$C", _v3(C)).replace("$EYE", _v3(eye_center(1.0))).replace("$EAX", _v3(eye_axis(1.0)))
	code = code.replace("$NECKZ", "%.5f" % F.neck_zc(1.95)).replace("$HOLE_L", _v3(holes[0])).replace("$HOLE_R", _v3(holes[1]))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_tip_col; uniform vec3 sheen_col;
uniform vec3 cream_col; uniform vec3 cream_dark_col; uniform vec3 cream_tip_col; uniform vec3 white_col;
uniform vec3 mask_col; uniform vec3 mask_dark_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 eye_ring_col; uniform vec3 pupil_col;
uniform vec3 nose_col; uniform vec3 nose_dark_col; uniform vec3 lip_col; uniform vec3 tooth_col; uniform vec3 lash_col;
uniform vec3 claw_col; uniform vec3 claw_tip_col; uniform vec3 pad_col; uniform vec3 ear_in_col;
uniform vec3 cloth_col; uniform vec3 cloth_dark_col; uniform vec3 cloth_hi_col; uniform vec3 under_col; uniform vec3 under_dark_col;
uniform vec3 patch1_col; uniform vec3 patch2_col; uniform vec3 patch3_col; uniform vec3 patch4_col; uniform vec3 stitch_col;
uniform vec3 lace_col; uniform vec3 stripe1_col; uniform vec3 stripe2_col; uniform vec3 boot_col; uniform vec3 boot_hi_col;
uniform vec3 leather_col; uniform vec3 metal_col; uniform vec3 metal_dark_col;
uniform vec3 hat_col; uniform vec3 hat_dark_col; uniform vec3 hat_in_col; uniform vec3 ribbon_col; uniform vec3 ribbon_dark_col;
uniform vec3 horn_col; uniform vec3 horn_dark_col; uniform vec3 horn_tip_col;
uniform vec3 iron_col; uniform vec3 brew_col; uniform vec3 brew_hot_col; uniform vec3 whisker_col;
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vcol;
varying vec2 uvv;

const vec3 HC = $C;
const vec3 EYE_C = $EYE;
const vec3 EYE_AX = $EAX;
const float NECK_Z = $NECKZ;
const vec3 HOLE_L = $HOLE_L;
const vec3 HOLE_R = $HOLE_R;

// ---- what she is up to (left: 1 for the eye or ear on her left)
float beat(float t, float a, float b, float c, float d) { return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t)); }
float sniff() {
	float t = mod(TIME, 12.0);
	return beat(t, 0.4, 0.6, 2.0, 2.3) + beat(t, 8.2, 8.4, 9.3, 9.6);
}
float peer() {      // which way she looks, -1 her right .. 1 her left
	float t = mod(TIME, 12.0);
	return -beat(t, 2.75, 2.85, 3.75, 3.85) + beat(t, 3.8, 3.9, 5.1, 5.2) - 0.7 * beat(t, 9.9, 10.0, 10.8, 10.9);
}
float shine() { float t = mod(TIME, 12.0); return beat(t, 2.6, 2.9, 5.0, 5.6) + beat(t, 6.2, 6.5, 7.4, 8.0) + 0.7 * beat(t, 9.8, 10.0, 10.8, 11.3); }
float shut_eye(float left) {
	float t = mod(TIME, 12.0);
	return max(max(beat(t, 2.45, 2.52, 2.56, 2.68), beat(t, 9.7, 9.77, 9.81, 9.93)), left * beat(t, 6.6, 6.78, 7.05, 7.35));
}
float ear(float left) {
	float t = mod(TIME, 12.0);
	return left > 0.5 ? beat(t, 3.95, 4.02, 4.06, 4.3) + beat(t, 4.35, 4.42, 4.46, 4.8) : beat(t, 2.95, 3.02, 3.06, 3.35) + beat(t, 11.0, 11.07, 11.1, 11.4);
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vcol = COLOR;
	uvv = UV;
	vec3 q = rp - HC;
	float sd = q.x < 0.0 ? -1.0 : 1.0;
	float ax = abs(q.x);
	bool face = part > 0.5 && part < 2.5 || abs(part - 4.0) < 0.5 || abs(part - 21.0) < 0.5;
	if (face) {
		float s = sniff();
		// (the muzzle: all of it at the nose, none at the cheeks)
		float m = part > 1.5 && part < 2.5 ? 1.0 : smoothstep(0.066, 0.112, q.z) * (1.0 - smoothstep(0.022, 0.044, ax)) * smoothstep(-0.055, -0.028, q.y);
		VERTEX += m * s * vec3(0.0032 * sin(TIME * TAU * 3.0), 0.0042 * abs(sin(TIME * TAU * 4.5)) + 0.002, 0.0014 * sin(TIME * TAU * 4.5));
		// (the corner of her grin goes up with the wink)
		float grin = beat(mod(TIME, 12.0), 6.45, 6.75, 7.2, 7.7);
		VERTEX.y += 0.006 * grin * exp(-pow(length(vec2(q.x - 0.036, q.y + 0.02)) / 0.014, 2.0)) * step(0.0, q.z);
		if (part > 20.5) {
			float out_ = max(ax - 0.024, 0.0);
			VERTEX.z += out_ * (0.34 * s + 0.12 * s * sin(TIME * TAU * 4.5 + sd));
			VERTEX.y += out_ * (0.16 * s * sin(TIME * TAU * 4.5 + 1.0) + 0.05 * sin(TIME * TAU / 3.0 + sd + rp.y * 90.0)) * 1.26 + 0.003 * s;
		}
	} else if (abs(part - 10.0) < 0.5) {
		float t = smoothstep(0.066, 0.112, ax);
		VERTEX += vec3(-sd * 0.006, -0.022, -0.017) * t * ear(sd * 0.5 + 0.5);
	} else if (abs(part - 13.0) < 0.5) {
		VERTEX.y -= 0.019 * shut_eye(sd * 0.5 + 0.5);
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
float aa(float v, float x) { return mix(v, 0.5, smoothstep(0.35, 1.0, fwidth(x))); }
float aa3(float v, vec3 q) { vec3 w = fwidth(q); return mix(v, 0.5, smoothstep(0.35, 1.0, max(w.x, max(w.y, w.z)))); }
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * N - gv);
}

// Which way the fur lies on her body at rest (down her trunk and legs, out along her arms).
vec3 body_flow(vec3 p) {
	float ax = abs(p.x);
	vec3 f = vec3(0.0, -1.0, 0.0);
	if (p.y > 1.6 && ax > 0.24) {
		f = mix(f, vec3(sign(p.x), -0.15, 0.0), smoothstep(0.24, 0.34, ax));
	}
	return normalize(f);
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

// The ferret's cream: 0 sable .. 1 cream (2 white on the muzzle), from where it is on her at rest.
float cream_body(vec3 p, vec3 n) {
	// her bib: the throat and the top of her chest, at the front
	float front = smoothstep(-0.25, 0.35, n.z);
	float bib = front * smoothstep(1.62, 1.78, p.y) * (1.0 - smoothstep(0.08, 0.14, abs(p.x)));
	return bib;
}

// The face's colours (q from the head's middle): r = cream, g = mask, b = white.
vec3 face_marks(vec3 q, vec3 n) {
	float ax = abs(q.x);
	float e = n3(q * 260.0) - 0.5;
	// the bandit mask: a band across her eyes, widest at their outer corners, running back toward her ears
	float my = q.y - 0.019 - 0.004 * smoothstep(0.03, 0.08, ax);
	float mw = mix(0.012, 0.024, smoothstep(0.012, 0.06, ax));
	float mask = (1.0 - smoothstep(mw * 0.75, mw, abs(my) + e * 0.005)) * smoothstep(0.004, 0.016, ax) * smoothstep(-0.06, 0.0, q.z);
	mask *= 1.0 - smoothstep(0.08, 0.105, q.z);
	// the cream blaze up between the eyes, the cream cheeks and chin
	float blaze = (1.0 - smoothstep(0.009, 0.015, ax + e * 0.004)) * smoothstep(-0.02, 0.01, q.z) * step(q.y, 0.075);
	float cheeks = smoothstep(0.012, -0.004, q.y + e * 0.006) * smoothstep(-0.05, 0.0, q.z);
	float cr = max(blaze, cheeks);
	// white: the muzzle and the chin
	float white = smoothstep(-0.006, -0.018, q.y + e * 0.004) * smoothstep(0.03, 0.07, q.z);
	white = max(white, smoothstep(0.1, 0.13, q.z) * step(q.y, 0.01));
	mask *= 1.0 - blaze;
	return vec3(clamp(cr, 0.0, 1.0), clamp(mask, 0.0, 1.0), clamp(white, 0.0, 1.0));
}

// Patches sewn on (u round, v up, in metres): returns the patch colour in rgb and how much in a.
vec4 patches(vec2 uv, float which) {
	for (int i = 0; i < 5; i++) {
		float fi = float(i) + which * 5.0;
		int n = which < 0.5 ? 5 : 1;
		if (i >= n) { break; }
		// [u, v] middles in metres (u round her from her front toward her left, v up from a point the caller picks)
		vec2 c = which < 0.5 ? (i == 0 ? vec2(0.2, -0.12) : (i == 1 ? vec2(-0.28, -0.02) : (i == 2 ? vec2(0.62, -0.08) : (i == 3 ? vec2(-0.72, -0.16) : vec2(0.02, 0.07))))) : (which < 1.5 ? vec2(0.06, 0.0) : vec2(0.1, -0.12));
		vec2 hs = vec2(0.04, 0.036) + vec2(h3(vec3(fi, 3.0, 1.0)), h3(vec3(fi, 4.0, 2.0))) * 0.022;
		if (which > 0.5) { hs *= 0.7; }
		float rot = (h3(vec3(fi, 5.0, 7.0)) - 0.5) * 0.5;
		vec2 d = uv - c;
		d = mat2(vec2(cos(rot), sin(rot)), vec2(-sin(rot), cos(rot))) * d;
		vec2 a = abs(d) - hs;
		float inside = 1.0 - smoothstep(-0.0015, 0.0, max(a.x, a.y));
		if (inside > 0.0) {
			float k = mod(fi, 4.0);
			vec3 pc = k < 0.5 ? patch1_col : (k < 1.5 ? patch2_col : (k < 2.5 ? patch3_col : patch4_col));
			// each its own weave: a check, stripes, plain
			float chk = step(0.5, fract(d.x * 55.0)) + step(0.5, fract(d.y * 55.0));
			float strp = step(0.5, fract((d.x + d.y) * 40.0));
			float m = mod(fi, 3.0);
			float pat = m < 0.5 ? (mod(chk, 2.0) * 0.22) : (m < 1.5 ? strp * 0.18 : 0.0);
			pc *= 0.88 + 0.12 * n3(vec3(d * 300.0, fi)) - pat;
			// big cross stitches round its edge
			float edge = -max(a.x, a.y);
			float run = abs(d.x) > abs(d.y) * hs.x / hs.y ? d.y : d.x;
			float st = (1.0 - smoothstep(0.0012, 0.0024, abs(edge - 0.0045))) * step(0.35, fract(run * 70.0));
			pc = mix(pc, stitch_col, st);
			return vec4(pc, inside);
		}
	}
	return vec4(0.0);
}

// The dress's cloth: a plum wool with a weave and soft folds.
vec3 cloth(vec3 p, vec3 base, vec3 dark, float folds) {
	float w = aa3(n3(p * vec3(900.0, 300.0, 900.0)), p * 900.0);
	float wv = aa(0.5 + 0.5 * sin(p.y * 1600.0) * sin((p.x + p.z) * 1600.0), p.y * 1600.0 / 6.283);
	vec3 c = mix(dark, base, 0.72 + 0.28 * folds);
	c *= 0.9 + 0.12 * w + 0.05 * wv;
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
		float tip = 0.35;
		vec3 q = p - HC;
		float cr = 0.0;
		float mk = 0.0;
		float wh = 0.0;
		if (part < 0.5) { cr = cream_body(p, n0); }
		if (abs(part - 11.0) < 0.5 || abs(part - 15.0) < 0.5) {
			flow = vcol.rgb * 2.0 - 1.0;
			tip = 0.3 + 0.7 * smoothstep(0.3, 1.0, uvv.y);
			if (abs(part - 11.0) < 0.5) {
				// the neck ruff cream at her front, sable behind; the cheek tufts cream
				cr = p.y > 1.97 ? 1.0 : smoothstep(-0.02, 0.05, p.z - NECK_Z);
			}
		}
		if (abs(part - 15.0) < 0.5) {
			mk = vcol.a;
			cr = (1.0 - vcol.a) * 0.25;
			tip = 0.5;
		}
		vec3 base = fur_col;
		if (abs(part - 1.0) < 0.5) {
			// the head: back from the nose over the skull, down the cheeks
			flow = normalize(vec3(sign(q.x) * 0.45 * smoothstep(0.02, 0.08, abs(q.x)), -0.2 - 0.5 * smoothstep(0.0, -0.06, q.y), -1.0));
			vec3 fm = face_marks(q, n0);
			cr = fm.r; mk = fm.g; wh = fm.b;
			// (under her chin and down her throat, cream)
			cr = max(cr, smoothstep(-0.03, -0.06, q.y) * smoothstep(-0.07, -0.02, q.z));
		}
		if (abs(part - 10.0) < 0.5) { flow = vec3(0.0, 1.0, 0.0); cr = 0.35; }
		vec3 anchor = (abs(part - 1.0) < 0.5 || abs(part - 10.0) < 0.5) ? HC : vec3(0.0, 1.5, 0.0);
		float graze = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		graze = graze * graze;
		float squeeze = abs(part - 1.0) < 0.5 ? 0.35 : 1.0;
		if (abs(part - 10.0) < 0.5) { graze = max(graze, 0.6); squeeze = 0.0; }
		if (abs(part - 11.0) < 0.5) { graze = max(graze, 0.45); }
		float throat_calm = smoothstep(1.92, 2.02, p.y) * smoothstep(-0.03, 0.03, n0.z) * step(part, 1.5) * smoothstep(-0.02, -0.06, q.y);
		graze = max(graze, 0.6 * throat_calm);
		float hs = 0.0;
		vec3 sab = fur(p, anchor, n0, flow, tip, base, fur_dark_col, fur_tip_col, graze, squeeze, hs);
		float hc2 = 0.0;
		vec3 crm = fur(p, anchor, n0, flow, tip, cream_col, mix(cream_dark_col, cream_col, 0.45), cream_tip_col, graze, squeeze, hc2);
		float hm = 0.0;
		vec3 msk = fur(p, anchor, n0, flow, tip * 0.5, mask_col, mask_dark_col, fur_col, graze, squeeze, hm);
		c = mix(sab, crm, cr);
		c = mix(c, mix(crm, white_col, 0.7), wh);
		c = mix(c, msk, mk);
		h = mix(hs, hc2 * 0.2, cr);
		fuzz = 1.0;
		rough = 0.8;
		spec = 0.26;
		if (abs(part - 11.0) < 0.5) { rough = 0.86; spec = 0.2; }
		if (part < 0.5) {
			// her dress, painted on the body: a plum bodice laced up the front under a scoop neckline (her cream bib in
			// it), sleeves to the elbow (the bell cuffs are their own part); fur on her forearms and hands
			float ax = abs(p.x);
			bool on_arm = ax > 0.26 && p.y > 1.7;
			float dress = 0.0;
			float front = smoothstep(-0.05, 0.05, n0.z);
			if (!on_arm) {
				float lineF = 1.762 + 3.4 * p.x * p.x;
				float lineB = 1.85 + 1.2 * p.x * p.x;
				float line = mix(lineB, lineF, front);
				line = ax > 0.15 ? 2.0 : line;
				line = mix(line, 2.0, smoothstep(0.11, 0.16, ax));
				dress = 1.0 - smoothstep(line - 0.002, line + 0.002, p.y);
			} else {
				dress = 1.0 - smoothstep(0.6, 0.604, ax);
			}
			if (dress > 0.0) {
				float folds = 0.5 + 0.5 * sin(p.y * 60.0 + atan(p.x, p.z) * 3.0);
				vec3 dc = cloth(p, cloth_col, cloth_dark_col, folds * 0.3);
				if (!on_arm) {
					// the lacing: two rows of brass eyelets and criss-crossed mustard laces up her front
					float fz = smoothstep(0.0, 0.08, n0.z);
					float ly = p.y;
					float lace_on = step(1.2, ly) * step(ly, 1.69) * fz;
					float ex = abs(ax - 0.026);
					float cell = fract((ly - 1.2) / 0.034);
					float eyelet = (1.0 - smoothstep(0.0032, 0.0045, length(vec2(ex, (cell - 0.5) * 0.034)))) * lace_on;
					float xl = p.x / 0.026;
					float diag1 = abs(xl - (cell * 2.0 - 1.0));
					float diag2 = abs(xl + (cell * 2.0 - 1.0));
					float lc = (1.0 - smoothstep(0.1, 0.2, min(diag1, diag2))) * step(ax, 0.026) * lace_on;
					dc = mix(dc, cloth_dark_col * 0.6, step(ax, 0.022) * lace_on * 0.6);
					dc = mix(dc, lace_col, lc);
					dc = mix(dc, metal_col, eyelet);
					metal = mix(0.0, 0.8, eyelet);
					// a neckline trim: a mustard stitched edge
					float edgeL = abs(p.y - (front > 0.5 ? (1.762 + 3.4 * p.x * p.x) : (1.85 + 1.2 * p.x * p.x)));
					float trim = (1.0 - smoothstep(0.003, 0.0045, edgeL)) * step(ax, 0.15);
					dc = mix(dc, lace_col * 0.85, trim);
					// one patch on her left side
					vec4 pt = patches(vec2(atan(p.x, p.z) * 0.12, p.y - 1.45), 2.0);
					dc = mix(dc, pt.rgb, pt.a * step(1.25, p.y));
				} else {
					// the sleeve: its seam, a darker band over the shoulder, a mended tear
					float seam = 1.0 - smoothstep(0.0015, 0.003, abs(ax - 0.33));
					dc = mix(dc, cloth_dark_col, seam * 0.6);
				}
				c = mix(c, dc, dress);
				fuzz *= 1.0 - dress;
				rough = mix(rough, 0.9, dress);
				spec = mix(spec, 0.22, dress);
				h = mix(h, 0.0002, dress);
			}
			// pads under her hands
			if (ax > 0.975 && n0.y < -0.55) {
				c = pad_col * (0.8 + 0.3 * n3(p * 400.0));
				fuzz = 0.0;
				rough = 0.6;
			}
		}
		if (abs(part - 1.0) < 0.5) {
			// the face: a dark rim round each eye, the grin, the philtrum, whisker dots
			float ax = abs(q.x);
			vec2 e = vec2(ax - EYE_C.x, p.y - EYE_C.y);
			float rim = exp(-pow(abs((length(e * vec2(0.88, 1.06)) - 0.0195) / 0.0026), 2.0)) * step(0.0, q.z);
			c = mix(c, mask_dark_col, rim * 0.85);
			float lift = q.x > 0.0 ? 0.017 : 0.011;
			float my = -0.033 + lift * smoothstep(0.112, 0.055, q.z);
			float mouth = exp(-pow(abs((q.y - my) / 0.0021), 2.0)) * smoothstep(0.04, 0.056, q.z) * step(ax, 0.036);
			float phil = (1.0 - smoothstep(0.0008, 0.0016, ax)) * step(my, q.y) * step(q.y, -0.013) * smoothstep(0.095, 0.115, q.z);
			c = mix(c, lip_col, max(mouth, phil) * 0.9);
			// a dimple at the grin's high corner
			float dim = exp(-pow(length(vec2(q.x - 0.036, q.y + 0.017)) / 0.0035, 2.0)) * step(0.0, q.x);
			c = mix(c, lip_col, dim * 0.35);
			vec2 wp = vec2(ax - 0.02, q.y + 0.023);
			float dots = 0.0;
			for (int k = 0; k < 3; k++) {
				for (int l = 0; l < 2; l++) {
					dots = max(dots, 1.0 - smoothstep(0.0011, 0.0019, length(wp - vec2(float(l) * 0.007 - 0.0035, float(k) * -0.0055 + 0.0045))));
				}
			}
			c = mix(c, lip_col, dots * 0.7 * smoothstep(0.07, 0.09, q.z));
			fuzz *= 1.0 - mouth;
		}
		if (abs(part - 10.0) < 0.5) {
			// the inner face of the ear: dusky pink skin, a cream rim
			float inn = vcol.r;
			vec3 eq = p - HC;
			vec3 deep = ear_in_col * (0.75 + 0.3 * n3(p * 200.0));
			c = mix(c, deep, smoothstep(0.2, 0.6, inn));
			c = mix(c, cream_col, (1.0 - smoothstep(0.0, 0.25, inn)) * 0.5);
			fuzz *= 1.0 - 0.4 * inn;
		}
		// the fur's warm sheen at grazing angles
		float rimv = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
		c += sheen_col * rimv * 0.16 * fuzz;
	} else if (abs(part - 2.0) < 0.5) {
		// ---- the nose: a pink button, pebbled, two little nostrils, darker in the split
		vec3 q = p - HC;
		float pb = aa3(n3(p * 900.0), p * 900.0);
		c = nose_col * (0.85 + 0.25 * pb);
		vec2 nq = vec2(abs(q.x) - 0.0055, q.y + 0.0105);
		float nos = 1.0 - smoothstep(0.0018, 0.003, length(nq * vec2(1.0, 1.6)));
		float split = (1.0 - smoothstep(0.0006, 0.0013, abs(q.x))) * step(q.y, -0.007);
		c = mix(c, nose_dark_col * 0.6, max(nos, split * 0.7));
		h += 0.0003 * pb;
		rough = 0.3;
		spec = 0.6;
	} else if (abs(part - 3.0) < 0.5) {
		// ---- the eyes: big and glossy, a garnet iris with an ember glow, a big pupil, two catch-lights, sly lids
		float sx = sign(p.x);
		vec3 ec = vec3(EYE_C.x * sx, EYE_C.y, EYE_C.z);
		vec3 ax = vec3(EYE_AX.x * sx, EYE_AX.y, EYE_AX.z);
		vec3 d = p - ec;
		vec3 lat = d - ax * dot(d, ax);
		vec2 e = vec2(dot(lat, normalize(cross(vec3(0, 1, 0), ax))) * sx, lat.y) / 0.0185;
		vec2 e0 = e;                      // (the lids stay with the ball, the iris goes where she looks)
		e.x -= 0.34 * peer() * sx;
		float r = length(e * vec2(0.95, 1.0));
		float edge = smoothstep(0.8, 0.88, length(e0 * vec2(0.95, 1.0)));
		vec3 ic = mix(eye_hot_col, eye_col, smoothstep(0.1, 0.55, r));
		ic = mix(ic, eye_ring_col, smoothstep(0.6, 0.8, r));
		float rays = 0.88 + 0.12 * sin(atan(e.y, e.x) * 20.0);
		ic *= mix(1.0, rays, smoothstep(0.25, 0.6, r));
		float pupil = 1.0 - smoothstep(0.34, 0.4, length(e * vec2(1.05, 0.95) - vec2(0.0, -0.03)));
		ic = mix(ic, pupil_col, pupil);
		float outer = max(smoothstep(0.8, 0.88, r), edge);
		ic = mix(ic, vec3(0.02), outer);
		float glint = 1.0 - smoothstep(0.08, 0.13, length(e0 - vec2(-0.25 * sx, 0.3)));
		float glint2 = 1.0 - smoothstep(0.03, 0.06, length(e0 - vec2(0.2 * sx, -0.22)));
		c = ic * 0.55;
		float lit = shine();
		emit = ic * (1.0 - pupil) * (1.0 - outer) * 0.32;
		emit += mix(vec3(1.0, 0.6, 0.24), vec3(1.0, 0.84, 0.5), smoothstep(0.62, 0.4, r)) * (1.0 - outer) * (1.0 - 0.9 * pupil) * (1.0 - smoothstep(0.5, 0.86, r) * 0.75) * rays * lit * 1.05;
		c = mix(c, vec3(1.0), max(glint, glint2 * 0.8));
		emit += vec3(1.0) * glint * 0.35;
		// the upper lid, half down and slanting up toward the outside (sly), a dark lash line on its edge
		float lidy = (sx > 0.0 ? 0.4 : 0.64) - 0.18 * (e0.x * sx);
		float shut = shut_eye(sx * 0.5 + 0.5);
		lidy = mix(lidy + 0.12 * lit, -0.42 + 0.3 * e0.x * e0.x, shut);
		float lid = smoothstep(lidy - 0.03, lidy + 0.03, e0.y);
		float lline = exp(-pow(abs((e0.y - lidy) / 0.07), 2.0));
		// (a shut lid is her warm sable, the lashes a dark curve across it, or a wink would look like a missing eye)
		lid = max(lid, smoothstep(0.75, 1.0, shut));
		c = mix(c, mix(mask_col * 0.9, fur_tip_col * 0.85, shut), lid);
		emit *= 1.0 - lid;
		// (and a line of the shine is left under it, a smile of light)
		float slit = (e0.y - lidy + 0.02) / 0.075;
		emit += vec3(1.0, 0.62, 0.26) * exp(-slit * slit) * smoothstep(0.7, 1.0, shut) * lit * (1.0 - smoothstep(0.6, 0.86, length(e0))) * 0.8;
		c = mix(c, lash_col, lline * 0.9);
		rough = mix(0.06, 0.8, lid);
		spec = mix(0.85, 0.25, lid);
	} else if (abs(part - 4.0) < 0.5) {
		c = tooth_col;
		rough = 0.3;
		spec = 0.6;
	} else if (abs(part - 13.0) < 0.5) {
		c = lash_col;
		rough = 0.4;
		spec = 0.4;
	} else if (abs(part - 21.0) < 0.5) {
		c = whisker_col;
		rough = 0.35;
		spec = 0.5;
	} else if (abs(part - 5.0) < 0.5) {
		// ---- claws: dark, glossy, pale at the point
		c = mix(claw_col, claw_tip_col, smoothstep(0.45, 1.0, uvv.y));
		rough = 0.25;
		spec = 0.6;
	} else if (abs(part - 6.0) < 0.5 || abs(part - 20.0) < 0.5) {
		// ---- the skirt (outer tier patched plum wool, the petticoat a moss-green under it) and the bell cuffs
		float outer_t = abs(part - 20.0) < 0.5 ? 1.0 : vcol.r;
		float inner = vcol.g;
		float down = uvv.y;
		float th = atan(p.x, p.z);
		float folds = 0.5 + 0.5 * sin(th * 13.0 + down * 2.0 + 0.6 * sin(th * 5.0));
		vec3 base = mix(under_col, cloth_col, outer_t);
		vec3 dark = mix(under_dark_col, cloth_dark_col, outer_t);
		c = cloth(p, base, dark, folds);
		if (outer_t > 0.5 && inner < 0.5 && abs(part - 6.0) < 0.5) {
			vec4 pt = patches(vec2(th * 0.3, p.y - 0.95), 0.0);
			c = mix(c, pt.rgb, pt.a);
		}
		// frayed, darker toward the ragged hem
		c *= 1.0 - 0.25 * smoothstep(0.75, 1.0, down);
		c = mix(c, dark * 0.6, inner * 0.55);
		rough = 0.92;
		spec = 0.2;
	} else if (abs(part - 7.0) < 0.5) {
		// ---- legs: purple and black striped stockings, pointed black boots with a mustard strap
		float boot = 1.0 - smoothstep(0.215, 0.22, p.y);
		float stripes = step(0.5, fract(p.y / 0.052));
		vec3 sc = mix(stripe2_col, stripe1_col, stripes);
		float knit = aa(0.5 + 0.5 * sin(atan(p.x - sign(p.x) * 0.145, p.z) * 60.0), atan(p.x - sign(p.x) * 0.145, p.z) * 60.0 / 6.283);
		sc *= 0.88 + 0.14 * knit;
		float top = 1.0 - smoothstep(0.865, 0.87, p.y);
		sc = mix(sc, stripe2_col, (1.0 - smoothstep(0.012, 0.016, abs(p.y - 0.85))) * top);
		c = mix(fur_col, sc, top);
		rough = 0.85;
		spec = 0.25;
		if (boot > 0.0) {
			float sheen = pow(1.0 - min(abs(dot(NORMAL, VIEW)), 1.0), 2.0);
			vec3 bc = mix(boot_col, boot_hi_col, 0.15 + 0.5 * sheen) * (0.9 + 0.12 * n3(p * 500.0));
			float strap = (1.0 - smoothstep(0.009, 0.012, abs(p.y - 0.13 - 0.25 * max(p.z + 0.02, 0.0)))) * step(p.y, 0.2);
			bc = mix(bc, ribbon_col * 0.9, strap);
			float sole = 1.0 - smoothstep(0.008, 0.012, p.y);
			bc = mix(bc, boot_col * 0.5, sole);
			c = mix(c, bc, boot);
			rough = mix(rough, 0.4, boot);
			spec = mix(spec, 0.55, boot);
		}
	} else if (abs(part - 8.0) < 0.5) {
		// ---- the hat: dusty black-plum felt, crumpled, a sewn patch, torn holes round the horns; violet lining under
		float felt = n3(p * 420.0) * 0.6 + n3(p * 90.0) * 0.4;
		c = mix(hat_dark_col, hat_col, 0.55 + 0.45 * felt);
		c = mix(c, hat_in_col * 0.9, vcol.r);
		vec4 pt = patches(vec2(atan(p.x, p.z + 0.03) * 0.11, p.y - 2.27), 1.0);
		c = mix(c, pt.rgb * 0.85, pt.a * (1.0 - vcol.g));
		// the horn holes: frayed dark edges
		float dh = min(length(p - HOLE_L), length(p - HOLE_R));
		float fray = n3(p * 700.0);
		float hole = 1.0 - smoothstep(0.018, 0.024 + 0.006 * fray, dh);
		c = mix(c, hat_dark_col * 0.4, hole);
		h += 0.0004 * felt;
		rough = 0.95;
		spec = 0.15;
	} else if (abs(part - 9.0) < 0.5) {
		// ---- horns: ivory, finely ridged, darkening to plum at the tips
		float t = uvv.y;
		float ridge = aa(0.5 + 0.5 * sin(t * 60.0), t * 60.0 / 6.2832);
		c = mix(horn_col, horn_dark_col, 0.25 * ridge + 0.2 * smoothstep(0.0, 0.15, -t + 0.15));
		c = mix(c, horn_tip_col, smoothstep(0.6, 1.0, t));
		h += 0.0003 * ridge;
		rough = 0.35;
		spec = 0.55;
	} else if (abs(part - 14.0) < 0.5) {
		c = mix(metal_dark_col, metal_col, 0.6 + 0.4 * n3(p * 300.0));
		metal = 0.6;
		rough = 0.3;
	} else if (abs(part - 16.0) < 0.5) {
		// ---- the belt: worn leather, stitched along both edges
		float sheen = pow(1.0 - min(abs(dot(NORMAL, VIEW)), 1.0), 2.0);
		c = leather_col * (0.8 + 0.3 * n3(p * 300.0)) + sheen * 0.08;
		float edge = 1.0 - smoothstep(0.003, 0.0045, abs(abs(uvv.y - 0.5) - 0.36));
		c = mix(c, stitch_col * 0.7, edge * step(0.5, fract(uvv.x * 260.0)));
		rough = 0.55;
		spec = 0.4;
	} else if (abs(part - 17.0) < 0.5) {
		float sheen = pow(1.0 - min(abs(dot(NORMAL, VIEW)), 1.0), 1.5);
		c = mix(ribbon_dark_col, ribbon_col * 1.1, 0.45 + 0.55 * sheen);
		rough = 0.3;
		spec = 0.6;
	} else if (abs(part - 18.0) < 0.5) {
		// ---- the cauldron: black iron, a little rust, a green glow licking its rim from inside
		float pit = n3(p * 600.0);
		c = iron_col * (0.75 + 0.35 * pit);
		c = mix(c, vec3(0.32, 0.18, 0.1), smoothstep(0.7, 0.9, n3(p * 140.0)) * 0.4);
		metal = 0.5;
		rough = 0.55;
		emit = brew_col * vcol.g * 0.18;
	} else if (abs(part - 19.0) < 0.5) {
		// ---- the brew: bubbling green, gently (under 1 Hz, soft: nothing to flash)
		float t = TIME * 0.55;
		float bub = n3(vec3(p.x * 300.0, p.z * 300.0, t));
		c = mix(brew_col, brew_hot_col, smoothstep(0.5, 0.9, bub) * vcol.r + 0.15);
		emit = c * 0.35;
		rough = 0.15;
		spec = 0.6;
	}
	NORMAL = bump(NORMAL, VERTEX, h * 2.2);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
"""
