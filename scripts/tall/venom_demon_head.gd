# The Venom Demon's head (Dec 9: one of Ted's three extra demons, "Add all of them"; his picture
# tools/previews/concepts/dec9/poison.png is the brief for the mood: a green winged lizard-demon dripping venom in a toxic
# swamp), and the one shader every part of him is painted with. Kept clearly apart from the Infernal Dragon (a big
# crimson horned dragon) and the Zombie Demon (rotting green): a lean, wiry poison-frog / newt imp, goofy-spooky.
#   - a frog-newt's head: broad and flat, a wide rounded snout, big glossy eyes bulging up out of turrets on top of
#     it, a swollen venom gland behind each eye (they glow and pulse), a round eardrum on each side, two nostril dots;
#     ONE shell, the union of a few smooth parts seen from one middle (_radius, hellhound_head.gd's way: no seams);
#   - a wide grin: the mouth runs right round the snout and curls up under the eyes; a row of small needle teeth shows
#     between the parted lips, two big fangs hang over the lower lip, two little ones poke up outside the upper one;
#     drops of glowing venom hang from the fangs and swell and fall (the vertex shader); standing about, his jaw
#     drops now and then (scripts/mouth_rig.gd sets `mouth_open` on his own copy);
#   - a frill round the back of his head, like a frilled lizard's: violet membrane on nine dark spines, scalloped
#     between them, yellow spots and a black rim (the warning colours), light showing through it;
#   - his crown (venom_demon.gd's CROWN "horns_venom"): two short horns curling back off his skull, glowing venom at
#     the tips.
# The skin (body, head, tail) is glossy and wet-looking, never slimy: bright toxic green, black blotches (3D cells on the
# REST position), a yellow belly, throat and inner limbs, a fine pebbling and a clear coat. Lattice noise uses an integer
# hash (never the sin hash).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

# The head's middle for its surface (every part contains it).
const C := Vector3(0.0, 2.03, 0.071)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#3fcf2e", "skin_dark": "#156016", "skin_hi": "#a6f04a", "belly": "#f5e03a", "belly_dark": "#c99a1c", "belly_fire": "#ff8a1c",
	"spot": "#0d1208", "sheen": "#e8ffd0",
	"venom": "#b8ff2a", "venom_hot": "#f4ffb0", "venom_deep": "#3c9a08",
	"eye": "#e8f020", "eye_hot": "#fffbd0", "pupil": "#050605",
	"lip": "#164a14", "mouth": "#2a0a22", "gum": "#8a3466", "tooth": "#f2f0dc", "tongue": "#b04a8a",
	"claw": "#1a1220", "claw_tip": "#8a6aa8",
	"frill": "#8a3ee6", "frill_edge": "#cf9cff", "frill_rim": "#b4ff2e", "frill_spot": "#ffd62a", "spine": "#1e0f2c",
	"leather": "#9a6a3c", "leather_dark": "#3c2614", "rope": "#9a8456", "rope_dark": "#4a3a20",
	"leaf": "#4a6e22", "leaf_dark": "#22340e", "leaf_vein": "#a8b860", "hide": "#6a4a30",
	"glass": "#1c3a2a", "cork": "#8a6238",
	"horn": "#5a3e7a", "horn_tip": "#b8ff2a",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0        # the body's skin (COLOR.r: a fin's share (the tail's crest: violet), COLOR.g: belly bias)
const P_FACE := 1.0        # the head's shell (COLOR.r: in the mouth's slot, .g: the lip)
const P_EYE := 3.0
const P_TOOTH := 4.0       # COLOR.a 1 the upper teeth, 0.5 the lower (they go with the jaw)
const P_CLAW := 5.0        # UV.y along it (the point lighter)
const P_LEATHER := 6.0     # COLOR.b 1 a rope (UV2.x metres along it: its twist), 0 a leather wrap
const P_GLASS := 7.0       # a vial: UV2.y height in it (0 its foot .. 1 its lip), UV2.x its fill
const P_VENOM := 8.0       # glowing venom: COLOR.g 1 a drip (UV.y down it: it swells and falls), COLOR.r a phase
const P_HORN := 9.0        # UV.y along it (the tip glows)
const P_FRILL := 10.0      # membrane: UV.y root to edge, UV.x across, COLOR.r near a spine
const P_LEAF := 11.0       # a swamp leaf of the loincloth: UV.x across (0.5 its midrib), UV.y down it; COLOR.r a hue
const P_CORK := 12.0
const P_TONGUE := 13.0
const P_SPINE := 14.0      # the frill's and the crest's spines: UV.y along
const P_HIDE := 15.0       # the hide under the leaves: UV.y down it (ragged hem)
const P_GLAND := 16.0      # a venom gland on his back (COLOR.rgb its outward direction * 0.5 + 0.5)

# The face's features (from C).
const TURRET := Vector3(0.054, 0.05, 0.05)      # the eye's turret (x for his left)
const TURRET_R := Vector3(0.037, 0.036, 0.039)
const EYE_AXIS := Vector3(0.6, 0.36, 0.72)
const EYE_R := 0.0265
const EYE_OUT := 0.017
const GLAND := Vector3(0.058, 0.038, -0.06)
const GLAND_R := Vector3(0.03, 0.027, 0.05)
const Z_CORNER := -0.038       # the mouth's corners (z from C)
const JAW_PIVOT := Vector3(0.0, 0.0, -0.07)
const JAW_TURN := 0.22

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "VenomDemon_Head", head_mesh(), mat)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > C.y + 0.045:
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
		if p.y > C.y + 0.045 or (p.z < C.z and p.y > C.y - 0.06):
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
# against out(p). uvs: per-vertex UVs (else the grid's own).
static func grid_col(b, rows: Array, cols: Array, out: Callable, wrap := true, uvs := []) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	var part: float = b.cur_part
	for i in rows.size():
		for j in n:
			b.paint(cols[i][j] if cols.size() > 0 else b.cur_col, part)
			b.add(rows[i][j], uvs[i][j] if uvs.size() > 0 else Vector2(float(j) / maxf(n - 1, 1), float(i) / maxf(rows.size() - 1, 1)))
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


# A mesh with its rest normals copied into CUSTOM1 (the skin's pattern and bumps are laid out from the normal at rest);
# grown: the drawn points moved through grow() (CUSTOM0 keeps the built ones).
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


# A drop of venom hanging from `top` (a thread swelling to a round drop): the shader stretches it down and lets it go.
# phase: when in its cycle it is (0..1).
static func drip(b, top: Vector3, L: float, r: float, phase: float) -> void:
	var path := []
	for i in 11:
		path.append(top + Vector3(0, -L * float(i) / 10.0, 0))
	b.group()
	b.paint(Color(phase, 1.0, L / 0.05, 1.0), P_VENOM)
	b.round_tube(path, Vector3.FORWARD, 8, func(t: float) -> float:
		# a teardrop: narrow where it clings, swelling into a round drop at the end
		if t < 0.72:
			return r * (0.4 + 0.6 * pow(smoothstep(0.0, 0.72, t), 1.6)) + 0.0002
		return r * sqrt(maxf(1.0 - pow((t - 0.72) / 0.28, 2.0), 0.0)) + 0.0002)


# ---------------- the head's surface ----------------

# Where a ray from C along d leaves an ellipsoid (centre c, radii r, both from C); a ray that misses it gets the
# nearest approach (continuous, so a part off to one side makes a soft mound, never a step).
static func _ell(d: Vector3, c: Vector3, r: Vector3) -> float:
	var dd := d / r
	var cc := c / r
	var a := dd.dot(dd)
	var bq := -2.0 * dd.dot(cc)
	var k := cc.dot(cc) - 1.0
	var disc := maxf(bq * bq - 4.0 * a * k, 0.0)
	return (-bq + sqrt(disc)) / (2.0 * a)


# The union's distance from C along d: a broad, flat skull, a wide rounded snout, a broad lower jaw, the throat, full
# cheeks, the eyes' turrets standing up out of the top and the venom glands swelling behind them.
static func _radius(d: Vector3) -> float:
	var r := _ell(d, Vector3(0.0, 0.018, -0.035), Vector3(0.088, 0.058, 0.098))           # the skull
	r = smax(r, _ell(d, Vector3(0.0, 0.006, 0.048), Vector3(0.08, 0.044, 0.104)), 0.02)      # the snout
	r = smax(r, _ell(d, Vector3(0.0, -0.022, 0.03), Vector3(0.082, 0.037, 0.106)), 0.014)    # the lower jaw
	r = smax(r, _ell(d, Vector3(0.0, -0.05, -0.04), Vector3(0.078, 0.07, 0.08)), 0.026)      # the throat pouch
	for s: float in [-1.0, 1.0]:
		r = smax(r, _ell(d, Vector3(0.046 * s, -0.004, -0.03), Vector3(0.058, 0.046, 0.064)), 0.02)   # the cheek
		r = smax(r, _ell(d, Vector3(TURRET.x * s, TURRET.y, TURRET.z), TURRET_R), 0.014)                # the eye's turret
		r = smax(r, _ell(d, Vector3(GLAND.x * s, GLAND.y, GLAND.z), GLAND_R), 0.012)                    # the venom gland
	return r


static func mouth_y(z: float) -> float:
	return -0.006 + 0.021 * smoothstep(0.03, Z_CORNER, z)


static func mouth_h(z: float) -> float:
	return 0.0042 * smoothstep(Z_CORNER + 0.01, Z_CORNER + 0.07, z)


# The surface the way d points (from C), without the mouth's slot: the union, the nostrils pressed in, a groove round
# the foot of each turret (so the eyes sit up in them).
static func _base(d: Vector3) -> Vector3:
	var p := d * _radius(d)
	var push := 0.0
	var ax := absf(p.x)
	push -= 0.0028 * g2(ax - 0.017, p.y - 0.043, 0.005, 0.004) * smoothstep(0.1, 0.14, p.z)
	# a soft crease where the turret rises out of the head
	var tq := Vector3(ax, p.y, p.z) - TURRET
	var tr := Vector3(tq.x / TURRET_R.x, tq.y / TURRET_R.y, tq.z / TURRET_R.z).length()
	push -= 0.0022 * g(tr - 1.18, 0.12)
	return p + d * push


# The mouth's slot at a point (from C): 0 outside .. 1 in it, and the lip rolled round it.
static func _slot(p: Vector3) -> Vector2:
	if p.z < Z_CORNER - 0.014 or p.y > 0.045 or p.y < -0.05:
		return Vector2.ZERO
	var hh := mouth_h(p.z)
	var dy := absf(p.y - mouth_y(p.z))
	var in_m := (1.0 - smoothstep(hh - 0.0032, hh + 0.0008, dy)) * smoothstep(Z_CORNER, Z_CORNER + 0.014, p.z)
	var lip := exp(-pow((dy - hh - 0.0045) / 0.0055, 2.0)) * smoothstep(Z_CORNER - 0.01, Z_CORNER + 0.012, p.z)
	return Vector2(in_m, lip)


# The surface with the slot cut in: [point (from C), slot, lip].
static func surface(d: Vector3) -> Array:
	var p := _base(d)
	var s := _slot(p)
	if s.x > 0.0 or s.y > 0.0:
		# in toward the head's middle line (sideways on his sides, back at his front)
		var axis := Vector3(0.0, p.y, minf(p.z, 0.0))
		var inward := axis - p
		if inward.length() > 1e-4:
			inward = inward.normalized()
		p += inward * (0.014 * s.x - 0.0032 * s.y)
	return [p, s.x, s.y]


# The point of the base surface at angle psi round the snout (0 the front, + his left) at height y (from C).
static func rim_at(psi: float, y: float) -> Vector3:
	var d := Vector3(sin(psi), 0.0, cos(psi)).normalized()
	var p := _base(d)
	for i in 10:
		d = (d + Vector3(0.0, (y - p.y) * 9.0, 0.0)).normalized()
		p = _base(d)
	return p


static func eye_axis(s: float) -> Vector3:
	return Vector3(EYE_AXIS.x * s, EYE_AXIS.y, EYE_AXIS.z).normalized()


static func eye_center(s: float) -> Vector3:
	return C + Vector3(TURRET.x * s, TURRET.y, TURRET.z) + eye_axis(s) * EYE_OUT


# ---------------- the neck and his build ----------------

# The neck's radius at height y (before his build): the figure's own (its foot inside the torso's sheath, as every man's
# head's), widening up into his broad throat: a frog has hardly any neck.
static func neck_r(y: float) -> float:
	var r := K.curve(M.NECK, clampf(y, 1.84, 2.04)) - 0.002
	return maxf(r, lerpf(r, 0.096, smoothstep(1.9, 1.985, y)))


# A point on his neck (after his build) at height y, angle a (0 his left, PI / 2 his front), d out from it.
static func neck_point(y: float, a: float, d: float) -> Vector3:
	var r := neck_r(y) + d
	return bulk(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(clampf(y, 1.84, 2.04))))


# The whole head is drawn GROW times the size it is built at (about a point in the neck), easing in between GROW_Y0
# and GROW_Y1 so the neck widens into it. Only the drawn points move: CUSTOM0 keeps the built ones.
const GROW := 1.32
const GROW_Y0 := 1.935
const GROW_Y1 := 1.99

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


# ---------------- the mesh ----------------

const ROWS := 64
const COLS := 80

static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 1), P_FACE)
	# rows closest at the mouth (the equator) and the eyes, columns closest at the front
	var ths := spread(ROWS, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.6 * exp(-pow((th - 1.62) / 0.14, 2.0)) + 1.2 * exp(-pow((th - 0.75) / 0.3, 2.0)))
	var phs := spread(COLS, -PI, PI, func(ph: float) -> float:
		return 1.0 + 1.6 * exp(-pow(ph / 0.9, 2.0)))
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
	_cache["head_pts"] = pts
	# the neck: lean, its foot in the body's (venom_demon.gd bulks the same figure), its top inside the throat
	b.group()
	b.use(M.rule())
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	var nr := []
	for i in 13:
		var y := lerpf(1.84, 2.04, float(i) / 12.0)
		var ring := []
		for j in 28:
			var a := TAU * j / 28.0
			var q := neck_point(y, a, 0.0)
			var rel := q - C
			var lim := _radius(rel.normalized()) * 0.97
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
		blob_fixed(b, ec, 12, 16, func(d: Vector3) -> Vector3: return d * EYE_R)
	_teeth(b)
	_tongue(b)
	_frill(b)
	_cache["head"] = finish(b.commit(), true)
	return _cache["head"]


# The teeth: a row of small needle teeth hanging from the upper gum right round the snout, a shorter row standing on the
# lower one, two big fangs over the lower lip (a drop of venom hanging off each) and two little ones poking up outside
# the upper lip at the corners of his grin.
static func _tooth(b, root: Vector3, tip: Vector3, out: Vector3, r: float, upper: bool, bend := 0.0) -> void:
	var mid := root.lerp(tip, 0.5) + out * bend
	b.group()
	b.paint(Color(1, 1, 1, 1.0 if upper else 0.5), P_TOOTH)
	b.round_tube(K.spline([root, mid, tip], 5), out, 6, func(t: float) -> float: return r * pow(1.0 - t * 0.95, 0.7))


static func _teeth(b) -> void:
	var fang_psi := 0.5
	# the small teeth
	for upper: bool in [true, false]:
		var n := 16 if upper else 12
		var lim := 1.25 if upper else 1.05
		for k in n:
			var psi := lerpf(-lim, lim, (float(k) + 0.5) / n)
			if upper and absf(absf(psi) - fang_psi) < 0.07:
				continue
			var p := rim_at(psi, mouth_y(0.1))
			for it in 3:
				p = rim_at(psi, mouth_y(p.z) + mouth_h(p.z) * (1.0 if upper else -1.0))
			var out := Vector3(p.x, 0.0, p.z).normalized()
			var root := p - out * 0.0055
			var L := (0.0092 if upper else 0.0072) * (1.0 - 0.35 * smoothstep(0.7, 1.25, absf(psi)))
			var tip := root + Vector3(0, -L if upper else L, 0) + out * 0.0012
			_tooth(b, C + root + Vector3(0, 0.003 if upper else -0.003, 0), C + tip, out, 0.0024, upper)
	# the fangs over the lower lip, and their drops
	for s: float in [-1.0, 1.0]:
		var psi := fang_psi * s
		var p := rim_at(psi, mouth_y(0.1))
		var gum := mouth_y(p.z) + mouth_h(p.z)
		p = rim_at(psi, gum)
		var out := Vector3(p.x, 0.0, p.z).normalized()
		var root := p - out * 0.0025
		var tip := root + Vector3(0, -0.029, 0) + out * 0.0045
		_tooth(b, C + root + Vector3(0, 0.004, 0), C + tip, out, 0.0052, true, 0.002)
		drip(b, C + tip + Vector3(0, 0.0012, 0), 0.026 if s > 0.0 else 0.02, 0.0052, 0.3 if s > 0.0 else 0.75)
		# the little lower fangs at the corners, up outside the upper lip
		var psl := 1.0 * s
		var pl := rim_at(psl, mouth_y(0.0) - mouth_h(0.0))
		var outl := Vector3(pl.x, 0.0, pl.z).normalized()
		var rl := pl + outl * 0.0006
		_tooth(b, C + rl + Vector3(0, -0.004, 0), C + rl + Vector3(0, 0.016, 0) + outl * 0.003, outl, 0.0036, false, 0.0015)
	# a thread of venom from the middle of his lower lip
	var lp := rim_at(0.12, mouth_y(0.12) - mouth_h(0.12) - 0.004)
	drip(b, C + lp + Vector3(0, 0.002, 0), 0.03, 0.0042, 0.55)


# The tip of a forked violet tongue poking out of the corner of his grin on his left (the whimsy).
static func _tongue(b) -> void:
	var p0 := rim_at(0.85, mouth_y(0.02))
	var out := Vector3(p0.x, 0.0, p0.z).normalized()
	var base := C + p0 - out * 0.01
	for fork: float in [-1.0, 1.0]:
		var side := Vector3(0, 1, 0).cross(out).normalized()
		var pts := [base, base + out * 0.016 + Vector3(0, -0.003, 0), base + out * 0.028 + side * fork * 0.006 + Vector3(0, -0.008, 0),
				base + out * 0.036 + side * fork * 0.011 + Vector3(0, -0.006, 0)]
		var path := K.spline(pts, 10)
		var cnt := path.size()
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_TONGUE)
		b.sweep(path, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 8.0
			var w := 0.0042 * (1.0 - 0.75 * t) + 0.0004
			return Vector2(cos(a) * w, sin(a) * w * 0.55), true)


# The frill: a fan of violet membrane round the back of his head and down his jaw's corners, on nine spines, scalloped
# between them (one closed sheet: a front face and a back face meeting at the edge), the spines standing on its front.
# The frill: a big fan standing round the back of his head (a frilled lizard's), rooted on a ring behind his jaw and
# skull, so from the front it frames his face: widest out to his sides, short at his nape (clear of his back) and
# stopping short of his horns on top. Thin violet membrane pleated between spined ribs, scalloped at its edge, yellow
# spots, a lime rim. phi 0 is his nape (the ring's bottom), +-FRILL_PHI its ends up beside his horns.
const FRILL_PHI := 2.1
const FRILL_SPINES := 13
const FRILL_L := 0.2
const FRILL_RING := Vector3(0.09, 0.08, -0.062)   # (half width, half height, how far behind C)
static func _frill_root(phi: float) -> Vector3:
	var q := Vector3(sin(phi) * FRILL_RING.x, -cos(phi) * FRILL_RING.y + 0.008, FRILL_RING.z)
	var d := q.normalized()
	return C + d * minf(q.length(), _radius(d) * 0.93)


static func _frill_out(phi: float) -> Vector3:
	var down := -cos(phi) * (0.3 if cos(phi) > 0.0 else 1.0)
	return Vector3(sin(phi), down, -0.42).normalized()


static func _frill_len(phi: float) -> float:
	var a := absf(phi)
	return FRILL_L * lerpf(0.35, 1.0, smoothstep(0.15, 1.15, a)) * lerpf(1.0, 0.45, smoothstep(1.7, FRILL_PHI, a))


# Its face toward his front (continuous along it).
static func _frill_nrm(phi: float) -> Vector3:
	var tang := (_frill_root(phi + 0.01) - _frill_root(phi - 0.01)).normalized()
	var nn := tang.cross(_frill_out(phi)).normalized()
	return nn if nn.z > 0.0 or phi == 0.0 else nn


static func _frill_phi(p: Vector3) -> float:
	return clampf(atan2(p.x - C.x, -(p.y - C.y)), -FRILL_PHI, FRILL_PHI)


static func _frill(b) -> void:
	var per := 6
	var n := (FRILL_SPINES - 1) * per
	var rows_n := 10
	var front := []
	var behind := []
	var cols := []
	var uvs := []
	for i in rows_n + 1:
		var v := float(i) / rows_n
		var rf := []
		var rb := []
		var cr := []
		var ur := []
		for j in n + 1:
			var u := float(j) / n
			var phi := lerpf(-FRILL_PHI, FRILL_PHI, u)
			var x := float(j) / per
			var gap := int(floorf(minf(x, FRILL_SPINES - 1.001)))
			var fr := x - gap
			var near := 1.0 - minf(fr, 1.0 - fr) * 2.0     # 1 on a rib, 0 between
			var root := _frill_root(phi)
			var o := _frill_out(phi)
			var nrm := _frill_nrm(phi)
			# scalloped: the edge dips between the ribs
			var L := _frill_len(phi) * (0.74 + 0.26 * pow(near, 1.5))
			# pleated like a fan, folding forward and back by turns between the ribs, more toward the edge
			var pleat := 0.011 * sin(PI * fr) * (1.0 if gap % 2 == 0 else -1.0) * smoothstep(0.0, 0.6, v) * (L / FRILL_L)
			var p := root + o * (L * v) + nrm * pleat
			var th := 0.0016 * (1.0 - v * v) + 0.0002
			rf.append(p + nrm * th)
			rb.append(p - nrm * th)
			cr.append(Color(near, v, 0.0, 1.0))
			ur.append(Vector2(u, v))
		front.append(rf)
		behind.append(rb)
		cols.append(cr)
		uvs.append(ur)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FRILL)
	grid_col(b, front, cols, func(p: Vector3) -> Vector3: return _frill_nrm(_frill_phi(p)), false, uvs)
	b.group()
	grid_col(b, behind, cols, func(p: Vector3) -> Vector3: return -_frill_nrm(_frill_phi(p)), false, uvs)
	# the ribs: spines through the membrane, from inside his neck to a little past its edge, bowed back
	for k in FRILL_SPINES:
		var phi := lerpf(-FRILL_PHI, FRILL_PHI, float(k) / (FRILL_SPINES - 1))
		var root := _frill_root(phi)
		var o := _frill_out(phi)
		var nrm := _frill_nrm(phi)
		var L := _frill_len(phi) * 1.09
		var path := [root - o * 0.008, root + o * L * 0.5 - nrm * 0.003, root + o * L - nrm * 0.001]
		b.group()
		b.paint(Color(0, 0, 0, 1), P_SPINE)
		b.round_tube(K.spline(path, 7), nrm, 6, func(t: float) -> float: return 0.0052 * (1.0 - 0.88 * t) + 0.0004)


# ---------------- his build ----------------
# The men's figure made into a lean, wiry imp by moving every point built on it through one smooth field
# (venom_demon.gd builds the body, the belt and the loincloth on the figure's surfaces, then bulks them; weights stay
# the figure's own, so he bends exactly as it does): a narrow ribcage over a pinched waist, a slight hunch with the
# neck carried forward, stringy arms with knobbly elbows, long thin shins, bony knees.
const HUNCH := 0.058
const ARM_F := [[0.17, 0.97], [0.28, 0.9], [0.4, 0.8], [0.52, 0.78], [0.6, 0.8], [0.635, 0.94], [0.68, 0.86], [0.78, 0.84],
		[0.88, 0.8], [0.95, 0.82], [1.0, 0.86], [1.2, 0.86]]
# down the leg (y): [y, out, in, front, back]
const LEG_F := [[0.0, 0.92, 0.92, 0.92, 0.92], [0.16, 0.76, 0.76, 0.8, 0.82], [0.3, 0.78, 0.76, 0.76, 0.9], [0.45, 0.8, 0.78, 0.76, 0.92],		[0.58, 0.88, 0.86, 0.96, 0.84], [0.63, 0.92, 0.9, 1.06, 0.84], [0.72, 0.98, 0.92, 1.02, 1.0], [0.85, 1.1, 1.0, 1.1, 1.12],		[0.97, 1.12, 1.0, 1.1, 1.12], [1.08, 1.05, 1.0, 1.03, 1.05], [1.2, 1.0, 1.0, 1.0, 1.0]]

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
	# a narrow ribcage, the waist pinched in under it, the hips as they were; the neck as thick as it was
	var sx := 1.0 - 0.07 * g(y - 1.72, 0.16) * (1.0 - smoothstep(1.8, 1.9, y)) - 0.16 * g(y - 1.38, 0.1)
	var sz: float
	if dz > 0.0:
		sz = 1.0 - 0.05 * g(y - 1.66, 0.11) - 0.2 * g(y - 1.36, 0.08)
	else:
		sz = 1.0 - 0.06 * g(y - 1.6, 0.18) - 0.06 * g(y - 1.38, 0.1)
	sz = lerpf(sz, sx, smoothstep(1.88, 1.96, y))
	var q := Vector3(p.x * sx, y, zc + dz * sz + hunch(y))
	# the trapezius heaped up the sides of his neck (a frog's head sits on his shoulders)
	q.y += 0.026 * smoothstep(1.76, 1.9, y) * g(absf(p.x) - 0.13, 0.065)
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


# ---------------- the crown: two short curling horns ----------------

# Two short horns rising off the back of his skull behind the eyes, curling back and down, ringed, dark violet-black,
# glowing venom-green at the tips. In head-bone space (rigid), fitted to any head the hull describes (venom_demon.gd).
static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var rel := [Vector3(0.032, 0.058, -0.04), Vector3(0.045, 0.09, -0.058), Vector3(0.062, 0.1, -0.09),
				Vector3(0.075, 0.084, -0.118), Vector3(0.081, 0.058, -0.122), Vector3(0.081, 0.045, -0.1)]
		var d0 := Vector3(0.032, 0.062, -0.04).normalized()
		var shift: Vector3 = d0 * _radius(d0) * 0.94 - (rel[0] as Vector3)
		var pts := []
		for q: Vector3 in rel:
			var qq: Vector3 = q + shift * (1.0 - 0.6 * float(pts.size()) / 5.0)
			pts.append(to_bone * grow(C + Vector3(qq.x * side, qq.y, qq.z)))
		var path := K.spline(pts, 24)
		var cnt := path.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_HORN)
		b.sweep(path, to_bone.basis * Vector3.FORWARD, 10, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 10.0
			var r := lerpf(0.021, 0.0018, pow(t, 0.75)) * GROW * (1.0 + 0.07 * pow(maxf(sin(t * 44.0), 0.0), 3.0) * (1.0 - t))
			return Vector2(cos(a) * r, sin(a) * r), true)
	_cache["horns"] = finish(b.commit_rigid())
	return _cache["horns"]


# ---------------- the materials ----------------

static func material(skin_hex := "") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "" and not Color(skin_hex).is_equal_approx(Color(PALETTE["skin"])):
		# a skin colour from the Wardrobe tints his skin (his spots, belly and frill stay his warning colours)
		var tint := Color(skin_hex)
		for k in ["skin", "skin_dark", "skin_hi"]:
			var c0: Color = params[k + "_col"]
			params[k + "_col"] = c0.lerp(tint * (c0.get_luminance() / maxf(tint.get_luminance(), 0.05)), 0.6)
	var code := "shader_type spatial;\nrender_mode diffuse_burley;\n" + _shader_code()
	return K.material("venom_demon", code, params)


static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _shader_code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$C", _v3(C)).replace("$EYE", _v3(eye_center(1.0))).replace("$EAX", _v3(eye_axis(1.0)))
	code = code.replace("$GROW", "%.4f" % GROW).replace("$JAWP", _v3(JAW_PIVOT)).replace("$GLAND", _v3(GLAND)).replace("$GLR", _v3(GLAND_R))
	code = code.replace("$ZC", "%.4f" % Z_CORNER).replace("$JT", "%.4f" % JAW_TURN).replace("$RADEYE", "%.4f" % EYE_R)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 skin_hi_col; uniform vec3 belly_col; uniform vec3 belly_dark_col; uniform vec3 belly_fire_col;
uniform vec3 spot_col; uniform vec3 sheen_col;
uniform vec3 venom_col; uniform vec3 venom_hot_col; uniform vec3 venom_deep_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 pupil_col;
uniform vec3 lip_col; uniform vec3 mouth_col; uniform vec3 gum_col; uniform vec3 tooth_col; uniform vec3 tongue_col;
uniform vec3 claw_col; uniform vec3 claw_tip_col;
uniform vec3 frill_col; uniform vec3 frill_edge_col; uniform vec3 frill_rim_col; uniform vec3 frill_spot_col; uniform vec3 spine_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 rope_col; uniform vec3 rope_dark_col;
uniform vec3 leaf_col; uniform vec3 leaf_dark_col; uniform vec3 leaf_vein_col; uniform vec3 hide_col;
uniform vec3 glass_col; uniform vec3 cork_col;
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
const float EYE_R = $RADEYE;
const vec3 JAW_PIVOT = $JAWP;
const float JAW_TURN = $JT;
const float GROW_K = $GROW;
const float Z_CORNER = $ZC;
const vec3 GLAND = $GLAND;
const vec3 GLAND_R = $GLR;

float mouth_y(float z) { return -0.006 + 0.021 * smoothstep(0.03, Z_CORNER, z); }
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
	if (mouth_open > 0.001 && (abs(part - 1.0) < 0.5 || abs(part - 4.0) < 0.5)) {
		vec3 q = rp - HC;
		float w = abs(part - 4.0) < 0.5 ? (COLOR.a < 0.75 ? 1.0 : 0.0) : face_jaw(q);
		if (w > 0.0) {
			float a = JAW_TURN * mouth_open * w;
			vec3 r = q - JAW_PIVOT;
			float ca = cos(a);
			float sa = sin(a);
			VERTEX += vec3(0.0, r.y * ca - r.z * sa - r.y, r.y * sa + r.z * ca - r.z) * GROW_K;
		}
	}
	// a drop of venom: gathers, swells and stretches, lets go, and a new one gathers (in the model's down; COLOR.b its
	// built length / 0.05, UV.y down it)
	if (abs(part - 8.0) < 0.5 && COLOR.g > 0.5) {
		float t = fract(TIME * 0.3 + COLOR.r);
		float along = UV.y;
		float k = mix(0.45, 1.0, smoothstep(0.0, 0.7, t)) + 0.9 * smoothstep(0.7, 0.94, t) * along * along;
		k = mix(k, 0.45, smoothstep(0.94, 1.0, t));
		VERTEX.y -= along * COLOR.b * 0.05 * (k - 1.0);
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
float g1(float x, float s) { return exp(-(x / s) * (x / s)); }

// Cells: [distance to the nearest jittered point, that cell's own number].
vec2 cells(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float best = 8.0;
	float id = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 gg = vec3(float(x), float(y), float(z));
				vec3 c = i + gg;
				vec3 o = vec3(h3(c), h3(c + vec3(17.0, 3.0, 5.0)), h3(c + vec3(31.0, 11.0, 7.0)));
				vec3 r = gg + 0.15 + 0.7 * o - f;
				float d = dot(r, r);
				if (d < best) { best = d; id = h3(c + vec3(5.0, 23.0, 13.0)); }
			}
		}
	}
	return vec2(sqrt(best), id);
}

// The warning blotches: black spots of every size (a few big, many small), rounded but uneven (cells on a warped rest
// position), their edges soft; fewer and smaller on the yellow; they soften to their average far off.
float spot_layer(vec3 p, float belly, float scale, float seed, float thr) {
	vec3 q = p * scale + seed;
	q += (vec3(n3(p * 9.0 + seed), n3(p * 9.0 + 4.1), n3(p * 9.0 + 8.3)) - 0.5) * 1.1;
	vec2 c = cells(q);
	float has = step(mix(0.3, 0.66, belly) + thr, c.y);
	float r = mix(0.1, 0.5, pow(fract(c.y * 7.31), 1.6)) * mix(1.0, 0.6, belly);
	float edge = c.x + (n3(q * 3.0) - 0.5) * 0.12;
	float w = max(fwidth(c.x), 0.05);
	float s = has * (1.0 - smoothstep(r - w, r + w * 0.6, edge));
	float far = smoothstep(0.12, 0.4, length(fwidth(q)));
	return mix(s, 0.18 * (1.0 - belly * 0.6), far);
}
float spots(vec3 p, float belly, float scale) {
	return max(spot_layer(p, belly, scale, 0.0, 0.0), spot_layer(p, belly, scale * 2.2, 17.0, 0.3) * 0.85);
}

void fragment() {
	vec3 p = rp;
	vec3 n0 = normalize(rn);
	vec3 c = skin_col;
	vec3 emit = vec3(0.0);
	float h = 0.0;
	float rough = 0.3;
	float spec = 0.6;
	float metal = 0.0;
	float coat = 0.0;
	float wet = 0.0;
	float back = 0.0;
	vec3 back_col = vec3(0.0);
	float pulse = 0.78 + 0.22 * sin(TIME * 2.2 + p.y * 6.0) * sin(TIME * 0.8 + p.x * 4.0);
	if (part < 0.5 || abs(part - 1.0) < 0.5) {
		// ---- skin: the body, the tail, the head
		vec3 q = p - HC;
		bool face = abs(part - 1.0) < 0.5;
		// the yellow: belly, chest and throat (and under his tail), its edge soft and ragged; his lower jaw
		float belly = 0.0;
		bool limb = !face && (abs(p.x) > 0.3 || p.y < 1.05);
		if (!face) {
			float front = g1(p.x, mix(0.07, 0.115, smoothstep(1.38, 1.7, p.y))) * smoothstep(1.16, 1.24, p.y) * smoothstep(1.86, 1.74, p.y) * smoothstep(-0.1, 0.45, n0.z) * step(0.0, p.z);
			float tail_under = vcol.g * smoothstep(-0.1, -0.6, n0.y);
			float throat = g1(p.x, 0.065) * smoothstep(1.8, 1.86, p.y) * smoothstep(-0.1, 0.4, n0.z) * step(0.0, p.z);
			belly = clamp(max(max(front, throat), tail_under), 0.0, 1.0);
		} else {
			float jaw = smoothstep(0.0, -0.016, q.y - mouth_y(q.z)) * smoothstep(-0.06, 0.03, q.z) * smoothstep(-0.2, -0.7, n0.y);
			float throat = smoothstep(-0.03, -0.06, q.y) * smoothstep(-0.11, -0.03, q.z);
			belly = clamp(max(jaw, throat * 0.9), 0.0, 1.0);
		}
		belly = smoothstep(0.3, 0.7, belly + (fbm(p * 11.0) - 0.5) * 0.55 + (n3(p * 38.0) - 0.5) * 0.18);
		// (a fire-belly: yellow on his chest and throat, flushing orange down his belly and under his tail)
		float fire = face ? 0.0 : max(smoothstep(1.52, 1.26, p.y) * step(1.0, p.y), vcol.g * 0.85);
		vec3 bc = mix(belly_col, belly_fire_col, fire * (0.75 + 0.25 * n3(p * 12.0)));
		// the green: deep down his back and the outsides of his limbs, bright lime along his sides and the insides
		float dorsal;
		float side_lit;
		if (face) {
			dorsal = smoothstep(0.0, 0.9, n0.y) * 0.6 + smoothstep(0.0, -0.8, n0.z) * 0.4;
			side_lit = smoothstep(0.4, 0.9, abs(n0.x)) * 0.5;
		} else if (abs(p.x) > 0.3) {
			// arms: their tops and backs dark, their undersides light
			dorsal = smoothstep(-0.2, 0.7, n0.y - 0.4 * n0.z);
			side_lit = smoothstep(0.0, -0.7, n0.y);
		} else if (p.y < 1.05) {
			// legs: outsides and backs dark, insides light
			float outw = n0.x * sign(p.x);
			dorsal = max(smoothstep(0.1, 0.8, outw), smoothstep(0.0, -0.8, n0.z) * 0.8);
			side_lit = smoothstep(0.0, -0.7, outw);
		} else {
			dorsal = smoothstep(0.15, -0.75, n0.z) + smoothstep(0.4, 0.9, n0.y) * 0.5;
			side_lit = smoothstep(0.45, 0.92, abs(n0.x)) * smoothstep(-0.6, 0.0, n0.z + 0.3);
		}
		dorsal = clamp(dorsal, 0.0, 1.0);
		float mott = fbm(p * 6.0 + 2.0);
		vec3 green = mix(skin_col, skin_hi_col, side_lit * 0.75);
		green = mix(green, skin_dark_col * 0.8, dorsal * (0.68 + 0.22 * mott));
		green = mix(green, skin_dark_col, smoothstep(0.55, 0.8, mott) * 0.3);
		green *= 0.9 + 0.16 * fbm(p * 24.0);
		vec3 base = mix(green, bc, belly);
		// warty: raised round warts of every size all over his back and limbs, a fine grain everywhere, finer on the
		// yellow; the warts' tops a shade lighter (they fade far off before they can shimmer)
		float wk = face ? 150.0 : 85.0;
		vec2 wc = cells(p * wk);
		float wr = mix(0.18, 0.42, wc.y);
		float wart = (1.0 - smoothstep(0.0, wr, wc.x)) * step(0.35, wc.y);
		wart *= mix(1.0, 0.25, belly) * (0.55 + 0.45 * dorsal);
		vec2 gc = cells(p * wk * 3.1 + 5.0);
		float grain = 1.0 - smoothstep(0.0, 0.5, gc.x);
		float fade_w = 1.0 - smoothstep(0.25, 0.8, length(fwidth(p * wk)));
		float fade_g = 1.0 - smoothstep(0.25, 0.8, length(fwidth(p * wk * 3.1)));
		h += (0.0011 * wart * wart * fade_w + 0.00022 * grain * fade_g) * (face ? 0.6 : 1.0);
		base *= 1.0 + 0.1 * wart * fade_w;
		// the ribs along his flanks (wiry)
		if (!face && p.y > 1.42 && p.y < 1.72) {
			float flank = smoothstep(0.05, 0.12, abs(p.x)) * smoothstep(0.3, -0.3, n0.z) * smoothstep(-0.6, 0.2, n0.z);
			float rib = pow(0.5 + 0.5 * sin(p.y * 120.0 + abs(p.x) * 40.0), 3.0) * flank;
			h += 0.0009 * rib;
		}
		// the warning spots
		float sp = spots(p, belly, face ? 22.0 : 11.0);
		if (face) {
			// none on the lips, the eye turrets' rims a ring of black
			sp *= 1.0 - smoothstep(0.1, 0.4, vcol.g + vcol.r);
		}
		c = mix(base, spot_col, sp * 0.92);
		// the tail's crest and his feet's webs: violet with yellow dots (COLOR.r its share)
		if (!face && vcol.r > 0.01) {
			float fr = smoothstep(0.05, 0.6, vcol.r);
			float dots = 1.0 - smoothstep(0.18, 0.26, cells(p * 40.0).x);
			vec3 fc = mix(frill_col, frill_edge_col, smoothstep(0.4, 1.0, vcol.r));
			fc = mix(fc, frill_spot_col, dots * smoothstep(0.3, 0.6, vcol.r) * 0.9);
			fc = mix(fc, frill_rim_col, smoothstep(0.85, 1.0, vcol.r));
			c = mix(c, fc, fr);
			back += fr * 0.5;
			back_col = frill_edge_col;
		}
		// wet skin: a sheen, not a mirror
		rough = mix(0.42, 0.5, wart);
		spec = 0.42;
		coat = 0.22;
		wet = 1.0;
		if (face) {
			// the venom glands behind his eyes: swollen, yellow-green, glowing through and pulsing, pitted with pores
			vec3 gq = vec3(abs(q.x), q.y, q.z) - GLAND;
			float gd = length(gq / GLAND_R);
			float gl = 1.0 - smoothstep(0.75, 1.15, gd);
			float pores = 1.0 - smoothstep(0.12, 0.22, cells(p * 260.0).x);
			c = mix(c, mix(venom_deep_col, venom_col, 0.5), gl * 0.75);
			c *= 1.0 - 0.4 * pores * gl;
			emit += venom_col * gl * (1.0 - 0.6 * pores) * 0.9 * pulse * (1.0 - smoothstep(0.0, 1.0, gd) * 0.5);
			// the eardrum: a round disc on each side behind the corner of his grin
			vec2 td = vec2(q.y - 0.016, q.z + 0.012);
			float tr = length(td) / 0.017;
			float tym = (1.0 - smoothstep(0.9, 1.05, tr)) * smoothstep(0.05, 0.07, abs(q.x));
			c = mix(c, mix(skin_dark_col, belly_col * 0.7, smoothstep(0.6, 0.0, tr)), tym * 0.8);
			c = mix(c, spot_col, (1.0 - smoothstep(0.0, 0.12, abs(tr - 1.0))) * tym * 0.0 + (1.0 - smoothstep(0.0, 0.1, abs(tr - 1.0))) * smoothstep(0.05, 0.07, abs(q.x)) * 0.6);
			// the nostrils
			vec2 nq = vec2(abs(q.x) - 0.017, q.y - 0.043);
			float nos = 1.0 - smoothstep(0.0025, 0.004, length(nq)) ;
			c = mix(c, spot_col, nos * smoothstep(0.1, 0.13, q.z));
			// round each eye a black ring and a yellow one (the turret's lid)
			vec3 eq = vec3(abs(q.x), q.y, q.z) - (EYE_C - HC);
			float er = length(eq) / EYE_R;
			c = mix(c, belly_col, (1.0 - smoothstep(0.0, 0.12, abs(er - 1.22))) * 0.8);
			c = mix(c, spot_col, (1.0 - smoothstep(0.0, 0.1, abs(er - 1.05))) * 0.9);
			// the lips: dark green; the slot: the mouth's inside (violet gums by the teeth, near-black further in)
			c = mix(c, lip_col, smoothstep(0.25, 0.6, vcol.g));
			float slot = vcol.r;
			if (slot > 0.02) {
				vec3 m = mix(gum_col, mouth_col, smoothstep(0.35, 0.9, slot));
				c = mix(c, m, smoothstep(0.02, 0.3, slot));
				emit += venom_deep_col * smoothstep(0.5, 1.0, slot) * 0.25 * pulse;
			}
		}
		// his hands' and feet's undersides: paler, softer
		if (!face && p.y < 0.04 && n0.y < -0.4) {
			c = mix(c, belly_dark_col, 0.5);
		}
	} else if (abs(part - 3.0) < 0.5) {
		// ---- the eyes: big wet globes, yellow-green irises glowing a little, a black bar of a pupil
		vec3 ec = vec3(EYE_C.x * sign(p.x), EYE_C.y, EYE_C.z);
		vec3 ax = vec3(EYE_AX.x * sign(p.x), EYE_AX.y, EYE_AX.z);
		vec3 d = p - ec;
		vec3 lat = d - ax * dot(d, ax);
		vec3 sx = normalize(cross(vec3(0, 1, 0), ax));
		vec3 sy = cross(ax, sx);
		vec2 e = vec2(dot(lat, sx), dot(lat, sy)) / EYE_R;
		float facing = dot(normalize(d), ax);
		float r = length(e);
		float iris = smoothstep(-0.05, 0.25, facing);
		float pupil = (1.0 - smoothstep(0.13, 0.19, abs(e.y) + 0.12 * e.x * e.x)) * (1.0 - smoothstep(0.55, 0.62, abs(e.x))) * iris;
		float streak = n3(vec3(atan(e.y, e.x) * 5.0, r * 3.0, 1.0));
		vec3 ic = mix(eye_hot_col, eye_col, smoothstep(0.0, 0.6, r));
		ic = mix(ic, venom_deep_col, smoothstep(0.65, 0.95, r) * 0.7);
		ic *= 0.8 + 0.3 * streak;
		c = mix(spot_col, ic, iris);
		c = mix(c, pupil_col, pupil);
		emit = ic * iris * (1.0 - pupil) * 0.55;
		rough = 0.05;
		spec = 0.9;
		coat = 1.0;
	} else if (abs(part - 4.0) < 0.5) {
		// ---- teeth: needle-white, a green tinge at the gum
		c = tooth_col * (0.9 + 0.12 * n3(p * 600.0));
		c = mix(c, venom_deep_col, smoothstep(0.35, 0.0, uvv.y) * 0.25);
		rough = 0.3;
		spec = 0.6;
	} else if (abs(part - 5.0) < 0.5) {
		// ---- claws: black-violet, glossy, paler at the point
		c = mix(claw_col, claw_tip_col, smoothstep(0.5, 1.0, uvv.y));
		rough = 0.25;
		spec = 0.6;
	} else if (abs(part - 6.0) < 0.5) {
		if (vcol.b > 0.5) {
			// ---- rope: twisted strands (UV2.x metres along, UV.x round)
			float tw = fract(uv2v.x * 90.0 + uvv.x * 3.0);
			float strand = smoothstep(0.0, 0.25, tw) * smoothstep(1.0, 0.7, tw);
			c = mix(rope_dark_col, rope_col, 0.35 + 0.65 * strand) * (0.85 + 0.25 * n3(p * 500.0));
			h += 0.0005 * strand;
			rough = 0.85;
			spec = 0.25;
		} else {
			// ---- leather wraps: grained, darker at the edges of each turn
			float gr = n3(p * 700.0) * 0.6 + n3(p * 160.0) * 0.4;
			float turn = fract(uvv.y * 4.0 + uvv.x * 0.6);
			c = mix(leather_dark_col, leather_col, 0.45 + 0.55 * gr) * (0.7 + 0.3 * smoothstep(0.0, 0.2, turn) * smoothstep(1.0, 0.8, turn));
			h += 0.0004 * gr + 0.0006 * smoothstep(0.0, 0.2, turn) * smoothstep(1.0, 0.8, turn);
			rough = 0.62;
			spec = 0.35;
		}
	} else if (abs(part - 7.0) < 0.5) {
		// ---- a vial: dark green glass, the venom inside glowing up to its fill line, a glint along it
		float y = uv2v.y;
		float fill = uv2v.x;
		float liquid = 1.0 - smoothstep(fill - 0.01, fill + 0.01, y + 0.012 * sin(TIME * 2.0 + p.x * 40.0));
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		vec3 lq = mix(venom_deep_col, venom_col, 0.55 + 0.45 * n3(vec3(p.x * 80.0, p.y * 80.0 - TIME * 0.6, p.z * 80.0)));
		float bub = 1.0 - smoothstep(0.1, 0.16, cells(vec3(p.x * 220.0, p.y * 220.0 - TIME * 3.0, p.z * 220.0)).x);
		c = mix(glass_col, lq * 0.6, liquid);
		emit += (lq * (1.5 + 0.7 * bub) * liquid * pulse + venom_col * fres * 0.4 * liquid);
		c += vec3(0.25) * fres;
		rough = 0.06;
		spec = 0.9;
		coat = 1.0;
	} else if (abs(part - 8.0) < 0.5) {
		// ---- venom: glowing drops and threads
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
		c = venom_col * 0.5;
		emit = mix(venom_col, venom_hot_col, 0.35 + 0.35 * (1.0 - fres)) * (1.1 + 0.3 * pulse);
		rough = 0.05;
		spec = 0.9;
	} else if (abs(part - 9.0) < 0.5) {
		// ---- horns: dark violet-black, ringed, venom glowing up out of the tips
		float t = uvv.y;
		float ring = aa(0.5 + 0.5 * sin(t * 60.0), t * 60.0 / 6.2832);
		c = horn_col * (0.85 + 0.2 * ring) * (0.88 + 0.24 * n3(p * 300.0));
		h += 0.0003 * ring;
		float hot = smoothstep(0.62, 1.0, t);
		c = mix(c, venom_deep_col, hot * 0.6);
		emit += mix(venom_deep_col, horn_tip_col, hot) * hot * hot * 1.6 * pulse;
		rough = 0.35;
		spec = 0.5;
	} else if (abs(part - 10.0) < 0.5) {
		// ---- the frill: violet membrane, lighter toward the edge, yellow spots, a black rim; light shows through it
		float v = uvv.y;
		float near = vcol.r;
		float vein = (1.0 - smoothstep(0.0, 0.05, abs(fract(uvv.x * 48.0 + n3(vec3(uvv.x * 30.0, v * 5.0, 1.0)) * 0.6) - 0.5) - 0.45)) * smoothstep(0.1, 0.4, v);
		c = mix(frill_col * 0.7, frill_edge_col, smoothstep(0.2, 1.0, v));
		c = mix(c, frill_col * 0.5, vein * 0.4);
		vec2 dc = cells(vec3(uvv.x * 34.0, v * 6.5, 2.0));
		float dots = (1.0 - smoothstep(0.1 + 0.16 * dc.y, 0.16 + 0.16 * dc.y, dc.x)) * step(0.25, dc.y);
		c = mix(c, frill_spot_col, dots * smoothstep(0.3, 0.5, v) * smoothstep(0.93, 0.85, v) * 0.95);
		float rim_l = smoothstep(0.86, 0.96, v + 0.03 * (1.0 - near));
		c = mix(c, frill_rim_col, rim_l);
		emit += frill_rim_col * rim_l * 0.35;
		c = mix(c, spine_col, smoothstep(0.85, 1.0, near) * 0.4);
		rough = 0.3;
		spec = 0.5;
		coat = 0.15;
		back = 0.6;
		back_col = frill_edge_col;
	} else if (abs(part - 11.0) < 0.5) {
		// ---- a swamp leaf: a midrib, veins slanting out of it, darker toward its edges, a little withered at the tip
		float x = uvv.x * 2.0 - 1.0;
		float y = uvv.y;
		float rib = 1.0 - smoothstep(0.03, 0.08, abs(x));
		float vn = 1.0 - smoothstep(0.0, 0.12, abs(fract(y * 9.0 - abs(x) * 1.6) - 0.5) * 2.0 - 0.86);
		vec3 lc = mix(leaf_col, mix(leaf_col, vec3(0.55, 0.5, 0.18), 0.5), vcol.r);
		c = mix(lc, leaf_dark_col, smoothstep(0.5, 1.0, abs(x)) * 0.6);
		c = mix(c, leaf_vein_col, max(rib * 0.8, vn * 0.35 * (1.0 - rib)));
		c = mix(c, vec3(0.35, 0.26, 0.1), smoothstep(0.7, 1.0, y) * 0.5 * n3(p * 60.0));
		c *= 0.85 + 0.25 * n3(p * 90.0);
		h += 0.0004 * rib;
		rough = 0.55;
		spec = 0.22;
		back = 0.3;
		back_col = leaf_vein_col * 0.6;
	} else if (abs(part - 12.0) < 0.5) {
		c = cork_col * (0.75 + 0.35 * n3(p * 900.0));
		rough = 0.8;
		spec = 0.2;
	} else if (abs(part - 13.0) < 0.5) {
		c = tongue_col * (0.85 + 0.2 * n3(p * 900.0));
		rough = 0.2;
		spec = 0.7;
	} else if (abs(part - 14.0) < 0.5) {
		c = mix(spine_col, frill_col * 0.6, smoothstep(0.5, 1.0, uvv.y) * 0.5);
		rough = 0.3;
		spec = 0.5;
	} else if (abs(part - 16.0) < 0.5) {
		// ---- a venom gland on his back: a glossy yellow-green blister, glowing from within, a darker pore on top
		float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(venom_col * 0.55, venom_deep_col * 0.7, fres);
		emit = mix(venom_deep_col, venom_col, 1.0 - fres) * (0.75 + 0.35 * pulse) * (0.6 + 0.4 * (1.0 - fres)) * 1.7;
		emit *= 1.0 - 0.7 * smoothstep(0.88, 0.97, dot(n0, normalize(vcol.rgb * 2.0 - 1.0)));
		rough = 0.12;
		spec = 0.8;
		coat = 1.0;
	} else if (abs(part - 15.0) < 0.5) {
		// ---- the hide under the leaves: scraped brown skin, its hem ragged
		float down = uvv.y;
		float tear = 0.92 - 0.14 * fbm(vec3(p.x * 40.0 + p.z * 40.0, 0.0, 3.0)) - 0.07 * n3(vec3(p.x * 160.0 + p.z * 160.0, 1.0, 1.0));
		if (down > tear) { discard; }
		c = hide_col * (0.7 + 0.4 * fbm(p * 40.0));
		c = mix(c, leather_dark_col, (1.0 - smoothstep(0.0, 0.05, tear - down)) * 0.7);
		rough = 0.88;
		spec = 0.08;
	}
	NORMAL = bump(NORMAL, VERTEX, h * 1.6);
	// wet: a bright, tight highlight line along his edges
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	c += sheen_col * rim * 0.06 * wet;
	// (and edge-on, where his hips stretch in a stride, no mirror: a sheet seen edge-on would show the sky)
	float graze = smoothstep(0.55, 0.92, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0)) * wet;
	coat *= 1.0 - 0.9 * graze;
	spec *= 1.0 - 0.7 * graze;
	rough = mix(rough, max(rough, 0.6), graze);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.22;
	BACKLIGHT = pow(max(back_col, vec3(0.0)), vec3(2.2)) * back;
}
"""
