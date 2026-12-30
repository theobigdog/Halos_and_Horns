# The Air Elemental's head (the four Elementals, Dec 8: Ted's pick, the Seasons' demons), his crown, his build and the
# one shader every part of him is painted with. An ORIGINAL design (the SDXL pictures in
# tools/previews/concepts/beasts/elem_air_* were mood only): a violet storm wraith of wind and smoke, menacing but a
# game character with a twinkle in him.
#   - a gaunt, long goat-like demon's head on a lean neck: a sloping brow over deep-set eyes that glow white-violet (a
#     slow blink), heavy brow ridges slanting down over them (a scowl), high cheekbones with hollows under them, a narrow
#     muzzle with slit nostrils, pointed ears swept back, a grin of needle teeth with two long fangs, a wisp of smoke for
#     a mane of smoke streaming back off the back of his skull;
#   - the lower jaw is its own rigid piece on a hinge (scripts/mouth_rig.gd drops it now and then standing about): open,
#     a storm crackles in his throat;
#   - his crown (horns_storm): long ridged ram's horns curling down and round beside his head, the tips flicking up and
#     out, and violet lightning arcing between them over his skull (three bolts, one at a time, crackling);
#   - bulk(): the men's figure (tall_figure_m.gd) made his: broad shoulders, a deep chest, a waist pulled in (a V), long
#     sinewy arms with big forearms; the legs left lean (his smoke wraps them).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by the Bag. One shader (SHADER)
# paints everything from the rest position (CUSTOM0.xyz), part id (CUSTOM0.w), the rest normal (CUSTOM1.xyz, finish()),
# COLOR and the UVs: sinewy dark violet skin, crackling lightning (a cell lattice re-rolled many times a second, an
# integer hash, never the sin hash), smoke, horn, claw, eye, teeth, mouth, the whirlwind and the leaf caught in it.
# Colours are written as seen and turned linear once.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#5e3c8c", "skin_dark": "#1f1033", "skin_rim": "#a884dc",
	"smoke": "#4a3b66", "smoke_lit": "#a493c8", "smoke_dark": "#17111f",
	"bolt": "#a874ff", "bolt_hot": "#f4eaff",
	"horn": "#2a2230", "horn_tip": "#b3a9bf",
	"claw": "#0f0b14",
	"eye": "#b98cff", "eye_hot": "#ffffff",
	"tooth": "#ece4f2", "mouth": "#1c0828", "gum": "#55206a",
	"leaf": "#86c043", "leaf_dark": "#3f7a22", "wind": "#d6cbef",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0        # his skin (body, limbs, neck)
const P_HEAD := 1.0        # the head's skin; COLOR.r how much of it is mouth (palate, tongue, throat)
const P_SMOKE := 2.0       # smoke streamers (UV2.x along 0..1 from the root, UV2.y across -1..1; COLOR.g its length, .a a seed)
const P_SPIKE := 3.0       # horns and claws (UV2.x along to the tip); COLOR.a 1 a claw, 0.6 a horn
const P_EYE := 4.0         # UV: the eye's own coordinates (-1..1 along, -1..1 up)
const P_TOOTH := 5.0       # UV2.x along to the tip
const P_BOLT := 6.0        # the lightning between his horns (COLOR.a which bolt: 0, 1/3, 2/3)
const P_LEAF := 7.0        # the leaf caught in the whirlwind at his feet (it tumbles round)
const P_WIND := 8.0        # the whirlwind's streaks (UV2 as smoke; it turns)

# ---------------- the head's shape (model space, at rest) ----------------
# the head: a surface of directions round HEAD_C (half sizes HEAD_R); face places measured from HEAD_C (x, y)
const HEAD_C := Vector3(0.0, 2.1, 0.006)
const HS := 1.15                                # the head drawn this much bigger than the numbers below (all from HEAD_C)
const LIP_GAP := 0.0032                         # the lips apart this much, shut
const HEAD_R := Vector3(0.082, 0.106, 0.098)
const EYE := Vector2(0.036, 0.008)              # his left eye's middle on the face
const EYE_R := Vector3(0.0185, 0.0081, 0.0067)  # its half sizes (along, up, out)
const EYE_TILT := -0.3                          # its long axis turned (the inner end lower: a scowl)
const NOSE_Y := -0.03
const MOUTH_Y := -0.062                         # the mouth line's middle
const MW := 0.052                               # the mouth's half width
const HINGE := Vector3(0.0, 2.046, -0.033)      # the jaw's hinge, behind the mouth's corners
const JAW_OPEN := 0.3                           # radians, its widest
const WEB_X := 0.05                             # how far out the mouth's corner skins hang

# the whirlwind at his right foot (its axis, model space) and the leaf caught in it
const WIND_C := Vector3(-0.3, 0.0, 0.05)
const LEAF_C := Vector3(-0.3 + 0.068, 0.12, 0.05)

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial, with_mouth: bool) -> void:
	K.put(sk, "Air_Head", head_mesh(), mat)
	K.put(sk, "Air_Neck", neck_mesh(), mat)
	var jaw := K.hang(sk, "head", "AirJaw", jaw_mesh(), mat).get_child(0) as MeshInstance3D
	K.hang(sk, "head", "AirMouthWeb", web_mesh(), mat)
	if with_mouth:
		MouthRig.hinge_jaw(sk, jaw, HINGE, JAW_OPEN)


# (from the chin to the very top of his skull: it stopped at 62% of the way until Dec 22, and horns hung off his cheeks)
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 21:
		var th := PI * float(i) / 20.0
		for j in 24:
			out.append(to_bone * (HEAD_C + _base(_head_dir(th, TAU * float(j) / 24.0))))
	_cache["hull"] = out
	return out


# His skull from the brow up, for a crown that lies on it (Characters.crown_hull): fitted to hull(), which has his chin too, the
# king's band slid down over his brow.
static func worn_hull() -> PackedVector3Array:
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 20:
		for j in 40:
			out.append(to_bone * (HEAD_C + _base(_head_dir(PI * lerpf(0.4, 1.0, i / 19.0), TAU * j / 40.0))))
	return out


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func _c(table: Array, x: float) -> float:
	return K.curve(table, x)


# A mesh with its rest normals in CUSTOM1.
static func finish(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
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


# Rings (closed loops, all the same length) joined into a tube with ONE winding for all of it (a vote of its quads
# against the outward direction from each ring's middle), each end closed with a fan. Vertex colours from col(i, j).
static func loft(b, rings: Array, col: Callable, caps := true) -> void:
	var n: int = rings[0].size()
	var base: int = b.v.size()
	var cen := []
	for r in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p / n
		cen.append(c)
	for i in rings.size():
		for j in n:
			b.paint(col.call(i, j), b.cur_part)
			b.add(rings[i][j], Vector2(float(j) / n, float(i) / maxf(rings.size() - 1, 1)), Vector2(float(i) / maxf(rings.size() - 1, 1), float(j) / n))
	var vote := 0.0
	for i in rings.size() - 1:
		var mid: Vector3 = (cen[i] + cen[i + 1]) * 0.5
		for j in n:
			var a: int = base + i * n + j
			var bb: int = base + i * n + (j + 1) % n
			var c: int = base + (i + 1) * n + (j + 1) % n
			var o: Vector3 = (b.v[a] + b.v[c]) * 0.5 - mid
			vote += signf((b.v[bb] - b.v[a]).cross(b.v[c] - b.v[a]).dot(o))
	for i in rings.size() - 1:
		for j in n:
			var a: int = base + i * n + j
			var bb: int = base + i * n + (j + 1) % n
			var c: int = base + (i + 1) * n + (j + 1) % n
			var d: int = base + (i + 1) * n + j
			if vote > 0.0:
				b.idx.append_array([a, c, bb, a, d, c])
			else:
				b.idx.append_array([a, bb, c, a, c, d])
	if caps:
		for e in [0, rings.size() - 1]:
			b.paint(col.call(e, 0), b.cur_part)
			var m: int = b.add(cen[e], Vector2(0.5, 0.5), Vector2(float(e) / maxf(rings.size() - 1, 1), 0.0))
			var out: Vector3 = (cen[e] as Vector3) - (cen[1 if e == 0 else rings.size() - 2] as Vector3)
			for j in n:
				b.tri(m, base + e * n + j, base + e * n + (j + 1) % n, out)


# n + 1 values from lo to hi, spaced 1 / dens(value) apart (closer where dens is bigger).
static func spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 600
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


# A curved cone (a claw, an ear, a tooth): from `root` along `dir` for `len`, bending toward `bend` as it goes, radius
# r at the root to a point. UV2.x along it.
static func spike(b, root: Vector3, dir: Vector3, len: float, r: float, bend := Vector3.ZERO, sides := 7, segs := 6, flat := 1.0) -> void:
	var pts := []
	var d := dir.normalized()
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(root + d * len * t + bend * len * t * t)
	var fr := K.frames(pts, Vector3.UP if absf(d.y) < 0.9 else Vector3.FORWARD)
	var rings := []
	for i in pts.size():
		var t := float(i) / segs
		var rr := r * pow(1.0 - t, 1.1) + 0.0006
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((pts[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr * flat + (fr[i][1] as Vector3) * sin(a) * rr)
		rings.append(ring)
	b.group()
	var base: int = b.v.size()
	b.tube(rings, true)
	for k in range(base, b.v.size()):
		b.uv2[k] = Vector2(b.uv2[k].x, 0.0)


# A ribbon of smoke along `path`: each point's across direction `acr` and face normal `nrm` given; half width hw(t),
# thickness th(t) (t 0..1 along). A flat closed tube (its section an ellipse), UV2 = (along, across -1..1) for the
# shader's wisps; COLOR.g its length, .a its seed.
static func ribbon(b, path: Array, acr: Array, nrm: Array, hw: Callable, th: Callable, seed: float, part := P_SMOKE, sides := 8) -> void:
	var cnt := path.size()
	var length := 0.0
	for i in range(1, cnt):
		length += (path[i] as Vector3).distance_to(path[i - 1])
	var rings := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var w: float = hw.call(t)
		var h: float = th.call(t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + (acr[i] as Vector3) * cos(a) * w + (nrm[i] as Vector3) * sin(a) * h)
		rings.append(ring)
	b.group()
	b.paint(Color(0, length, 0, seed), part)
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in cnt:
		for j in sides:
			b.uv2[base + i * sides + j] = Vector2(float(i) / (cnt - 1), cos(TAU * j / sides))


# A ribbon along a path with its across direction from the frames (turned by twist(t) radians about the path).
static func ribbon_free(b, pts: Array, up0: Vector3, n: int, hw: Callable, th: Callable, twist: Callable, seed: float, part := P_SMOKE, sides := 8) -> void:
	var path := K.spline(pts, n)
	var fr := K.frames(path, up0)
	var acr := []
	var nrm := []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var tw: float = twist.call(t)
		var sd: Vector3 = fr[i][0]
		var up: Vector3 = fr[i][1]
		acr.append(sd * cos(tw) + up * sin(tw))
		nrm.append(up * cos(tw) - sd * sin(tw))
	ribbon(b, path, acr, nrm, hw, th, seed, part, sides)


# ---------------- the head ----------------
# (rebuilt as a surface of directions round HEAD_C, the imp's way: a tall skull, a heavy scowling brow shelf, deep
# sockets, high sharp cheekbones over gaunt hollows, a short broad demon's nose, the mouth pushed a little forward. Under
# the mouth line, in front of the hinge, the head folds up flat into the palate: the lower jaw is its own blob, hinged.)

# The mouth line (y, from HEAD_C) at x: a wide grim line, its corners drawn up a little.
static func mouth_rel(x: float) -> float:
	var t := clampf(absf(x) / (MW * HS), 0.0, 1.0)
	return (MOUTH_Y + 0.011 * t * t) * HS


static func mouth_y(x: float) -> float:
	return HEAD_C.y + mouth_rel(x)


# The head the way `d` points (unit), from HEAD_C: no palate fold.
static func _base(d: Vector3) -> Vector3:
	var p := d * HEAD_R
	var front := smoothstep(-0.2, 0.6, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	# a tall skull, fuller behind; the face under it shorter
	p.y *= 1.0 if d.y > 0.0 else 0.86
	p.z *= 1.0 + 0.08 * back * g(d.y - 0.2, 0.5)
	# the face's plane: flatter across the front than a ball
	if d.z > 0.0:
		p.x *= 1.0 + 0.1 * smoothstep(0.2, 0.9, d.z) * g(d.y - 0.05, 0.6)
	# pinched temples, the lower face narrowing to the jaw
	p.x *= 1.0 - 0.06 * g(d.y - 0.5, 0.2) * front
	p.x *= 1.0 - 0.15 * smoothstep(0.15, 0.85, -d.y) * (0.4 + 0.6 * front)
	# the jaw: the lower face carried down to a longer chin in front, its angle a little out at the back
	p.y -= 0.024 * smoothstep(0.15, 0.9, -d.y) * smoothstep(-0.1, 0.6, d.z)
	p.x *= 1.0 + 0.16 * g(d.y + 0.55, 0.24) * g(d.z + 0.15, 0.3)
	if d.z > 0.0:
		var f := smoothstep(0.05, 0.55, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the brow: a heavy shelf over each eye, lower toward the middle (a scowl), meeting over the nose in a knot
		var yb := EYE.y + 0.017 + 0.32 * (ax - 0.02)
		var brow := g(y - yb, 0.0105) * smoothstep(0.09, 0.062, ax)
		z += 0.018 * brow
		p.y += 0.004 * brow
		z += 0.006 * g2(x, y - EYE.y - 0.012, 0.012, 0.012)
		# deep sockets
		z -= 0.02 * g2(ax - EYE.x, y - EYE.y + 0.002, 0.021, 0.015)
		# the nose: a bridge down from the knot, a short broad tip, flared wings
		z += 0.011 * g(x, 0.011) * smoothstep(EYE.y + 0.012, EYE.y - 0.006, y) * smoothstep(NOSE_Y - 0.008, NOSE_Y + 0.008, y)
		z += 0.013 * g2(x, y - NOSE_Y, 0.014, 0.011)
		z += 0.0065 * g2(ax - 0.015, y - NOSE_Y + 0.004, 0.009, 0.007)
		# the muzzle round the mouth, pushed forward; a groove down to the lip
		z += 0.017 * g2(x, y - MOUTH_Y - 0.006, 0.058, 0.03)
		z -= 0.002 * g2(x, y - NOSE_Y + 0.016, 0.004, 0.008)
		# high sharp cheekbones, gaunt hollows under them
		z += 0.011 * g2(ax - 0.058, y + 0.006, 0.02, 0.013)
		p.x += signf(x) * 0.008 * g2(ax - 0.074, y + 0.004, 0.024, 0.016) * f
		z -= 0.009 * g2(ax - 0.057, y + 0.042, 0.017, 0.018)
		# a strong chin, a U from the front, standing forward below the lower lip (the underside behind it a plane in shade)
		z += 0.026 * g2(x, y + 0.094, 0.03, 0.02)
		p.z += z * f
	# a low crest from the brow back over the skull, where the storm runs between his horns
	p.y += 0.004 * g(p.x, 0.012) * smoothstep(0.2, 0.6, d.y) * smoothstep(-0.6, 0.2, d.z)
	return p * HS


# The palate fold: in front of the hinge, below the mouth line, the head is folded up flat. [point, how much folded]
static func _fold(p: Vector3) -> Array:
	var my := mouth_rel(p.x)
	var w := smoothstep(HINGE.z - HEAD_C.z - 0.035, HINGE.z - HEAD_C.z + 0.005, p.z)
	if p.y >= my or w <= 0.0:
		return [p, 0.0]
	var q := p
	q.y = lerpf(p.y, my, w)
	return [q, w * smoothstep(0.0, 0.008, my - p.y)]


static func _head_dir(th: float, ph: float) -> Vector3:
	return Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))


# The head's front surface at face position (x, y) (from HEAD_C), no fold.
static func surface_at(x: float, y: float) -> Vector3:
	var d := Vector3(x / (HEAD_R.x * HS), y / (HEAD_R.y * HS), 0.0)
	d.z = sqrt(maxf(0.04, 1.0 - d.x * d.x - d.y * d.y))
	d = d.normalized()
	for i in 10:
		var p := _base(d)
		d = (d + Vector3((x - p.x) / (HEAD_R.x * HS), (y - p.y) / (HEAD_R.y * HS), 0.0)).normalized()
	return HEAD_C + _base(d)


# The upper head: COLOR.r how much of it is mouth (the palate fold).
static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 1), P_HEAD)
	# rows closest through the brow, eyes and mouth; columns closest at the front
	var ths := spread(60, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.2 * g(th - 1.55, 0.22) + 1.6 * g(th - 2.08, 0.2) + 0.6 * g(th - 2.4, 0.25))
	var phs := spread(70, -PI, PI, func(ph: float) -> float: return 1.0 + 2.4 * g(ph, 0.95))
	phs.pop_back()
	var rows := []
	var cols := []
	for th: float in ths:
		var row := []
		var crow := []
		for ph: float in phs:
			var fo := _fold(_base(_head_dir(th, ph)))
			row.append(HEAD_C + (fo[0] as Vector3))
			crow.append(fo[1])
		rows.append(row)
		cols.append(crow)
	b.group()
	var n: int = phs.size()
	var base: int = b.v.size()
	for i in rows.size():
		for j in n:
			b.paint(Color(cols[i][j], 0, 0, 1), P_HEAD)
			b.add(rows[i][j], Vector2(float(j) / n, float(i) / (rows.size() - 1)))
	for i in rows.size() - 1:
		for j in n:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var dd := base + (i + 1) * n + j
			var o: Vector3 = _head_dir((ths[i] + ths[i + 1]) * 0.5, phs[j])
			b.tri(a, bb, c, o)
			b.tri(a, c, dd, o)
	for s: float in [-1.0, 1.0]:
		_eye(b, s)
		_ear(b, s)
	_upper_teeth(b)
	_mane(b)
	_cache["head"] = finish(b.commit())
	return _cache["head"]


# The eye's frame: [centre, along its length, up, out of the face].
static func eye_frame(s: float) -> Array:
	var p := surface_at(EYE.x * HS * s, EYE.y * HS)
	var px := surface_at(EYE.x * HS * s + 0.003, EYE.y * HS) - surface_at(EYE.x * HS * s - 0.003, EYE.y * HS)
	var py := surface_at(EYE.x * HS * s, EYE.y * HS + 0.003) - surface_at(EYE.x * HS * s, EYE.y * HS - 0.003)
	var n := px.cross(py).normalized()
	if n.z < 0.0:
		n = -n
	var fwd := px.normalized() * s
	var upv := n.cross(fwd).normalized()
	if upv.y < 0.0:
		upv = -upv
	fwd = upv.cross(n).normalized()
	if fwd.x * s < 0.0:
		fwd = -fwd
	var tilt := Basis(n, EYE_TILT * s)
	fwd = tilt * fwd
	upv = tilt * upv
	return [p - n * 0.002, fwd, upv, n]


static func _eye(b, s: float) -> void:
	var f := eye_frame(s)
	var c: Vector3 = f[0]
	var lat := 10
	var lon := 18
	var rows := []
	var uvs := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		var urow := []
		for j in lon:
			var ph := TAU * float(j) / lon
			var d := Vector3(sin(th) * cos(ph), sin(th) * sin(ph), -cos(th))
			var pinch := 1.0 - 0.45 * pow(absf(d.x), 3.0)
			var p := c + (f[1] as Vector3) * d.x * EYE_R.x + (f[2] as Vector3) * d.y * EYE_R.y * pinch + (f[3] as Vector3) * d.z * EYE_R.z * pinch
			p -= (f[3] as Vector3) * 0.005 * d.x * d.x
			row.append(p)
			urow.append(Vector2(d.x, d.y))
		rows.append(row)
		uvs.append(urow)
	b.paint(Color(0, 0, 0, 1), P_EYE)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true, uvs)


# A long pointed ear swept back and up from the side of his skull, below where the horn curls.
static func _ear(b, s: float) -> void:
	var root := HEAD_C + _base(Vector3(s, 0.02, -0.12).normalized())
	root.x -= s * 0.01
	b.paint(Color(0, 0, 0, 1), P_HEAD)
	spike(b, root, Vector3(0.7 * s, 0.22, -0.68), 0.085, 0.02, Vector3(0.1 * s, 0.25, -0.08), 8, 7, 0.42)


# A few uneven teeth just inside the upper lip (gaps between them, no two alike: seen between the lips and when he opens
# up), and a long fang either side hanging down outside over his lower lip, the left a little longer than the right.
const UPPER_TEETH := [[-0.82, 0.0062, 0.0032, 0.05], [-0.6, 0.0085, 0.0036, -0.08], [-0.17, 0.0072, 0.0038, 0.04],
		[0.02, 0.0054, 0.0031, -0.03], [0.21, 0.0092, 0.0037, 0.1], [0.66, 0.0066, 0.0033, -0.06], [0.84, 0.0078, 0.0034, 0.0]]

static func _upper_teeth(b) -> void:
	b.paint(Color(0, 0, 0, 1), P_TOOTH)
	var mw := MW * HS
	for t: Array in UPPER_TEETH:
		var x: float = float(t[0]) * mw
		var root := surface_at(x, mouth_rel(x) + 0.003) + Vector3(0, 0, -0.006)
		spike(b, root, Vector3(float(t[3]), -1.0, 0.1), t[1], t[2], Vector3(0, 0, -0.15), 6, 4)
	for s: float in [-1.0, 1.0]:
		var x := 0.034 * HS * s
		var root := surface_at(x, mouth_rel(x) + 0.004) + Vector3(0, 0, -0.003)
		spike(b, root, Vector3(0.05 * s, -1.0, 0.16), 0.021 if s > 0.0 else 0.018, 0.0044, Vector3(0, 0, 0.12), 7, 6)


# A mane of smoke streaming back off the back of his skull: wisps from a line round the back, back and a little up,
# curling at the ends, as if he faced into his own wind.
static func _mane(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7719
	for k in 9:
		var u := float(k) / 8.0
		var a := lerpf(0.3, PI - 0.3, u)
		var dir := Vector3(cos(a) * 0.85, sin(a) * 0.7 + 0.15, -0.8 + rng.randf_range(-0.05, 0.05)).normalized()
		var root := HEAD_C + _base(dir)
		var out := (root - HEAD_C).normalized()
		var lenk := rng.randf_range(0.85, 1.15) * lerpf(1.0, 0.75, absf(u - 0.5) * 2.0)
		var back := Vector3(out.x * 0.45, 0.25 + 0.15 * rng.randf(), -1.0).normalized()
		var pts := [root - out * 0.008, root + back * 0.06 * lenk + out * 0.012,
				root + back * 0.13 * lenk + Vector3(out.x * 0.03, 0.02, 0.0),
				root + back * 0.2 * lenk + Vector3(out.x * 0.05 + rng.randf_range(-0.02, 0.02), 0.05, 0.02),
				root + back * 0.24 * lenk + Vector3(out.x * 0.07, 0.085, 0.045)]
		var wid := rng.randf_range(0.017, 0.024)
		ribbon_free(b, pts, out, 22,
				func(t: float) -> float: return wid * (0.55 + 0.9 * sin(PI * clampf(t * 0.9 + 0.08, 0.0, 1.0))) * (1.0 - 0.5 * t),
				func(t: float) -> float: return 0.004 * (1.0 - 0.6 * t) + 0.0006,
				func(t: float) -> float: return 0.9 * t * t, rng.randf(), P_SMOKE, 6)


# ---------------- the lower jaw (rigid on the head bone; hinged by MouthRig) ----------------
# (the head's own surface under the mouth line: shut, it is exactly the lower face; behind the hinge it tucks in, inside
# the head and the neck, so its back never shows as it turns)

# The polar angle where the head's surface comes down to the lower lip, round the head at `ph`.
static func _lip_th(ph: float) -> float:
	var lo := 0.0
	var hi := PI * 0.55
	for i in 24:
		var m := (lo + hi) * 0.5
		var p := _base(_head_dir(m, ph))
		if p.y > mouth_rel(p.x) - LIP_GAP:
			hi = m
		else:
			lo = m
	return (lo + hi) * 0.5


static func _jaw_pt(th: float, ph: float) -> Vector3:
	var p := _base(_head_dir(th, ph))
	var zb := HINGE.z - HEAD_C.z
	var k := smoothstep(zb - 0.085, zb - 0.045, p.z)
	var tucked := Vector3(p.x * 0.8, p.y + 0.006, lerpf(p.z, zb - 0.05, 0.3))
	var q := tucked.lerp(p, k)
	return HEAD_C + q * 1.004


static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(["head"])
	var phs := spread(56, -PI, PI, func(ph: float) -> float: return 1.0 + 2.2 * g(ph, 1.0))
	phs.pop_back()
	var n: int = phs.size()
	var nr := 16
	var top := []
	var base: int = b.v.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HEAD)
	for i in nr + 1:
		var t := float(i) / nr
		for j in n:
			var th0 := _lip_th(phs[j])
			var th := lerpf(th0, 0.0, pow(t, 1.25))
			var p := _jaw_pt(th, phs[j])
			b.add(p, Vector2(float(j) / n, t))
			if i == 0:
				top.append(p)
	for i in nr:
		for j in n:
			var j2 := (j + 1) % n
			var o: Vector3 = (b.v[base + i * n + j] + b.v[base + (i + 1) * n + j2]) * 0.5 - (HEAD_C + Vector3(0, -0.06, -0.01))
			b.tri(base + i * n + j, base + i * n + j2, base + (i + 1) * n + j2, o)
			b.tri(base + i * n + j, base + (i + 1) * n + j2, base + (i + 1) * n + j, o)
	# the floor of his mouth: a fan in from the lip, sunk a little in the middle
	b.group()
	b.paint(Color(1, 0, 0, 1), P_HEAD)
	var c0 := b.add(HEAD_C + Vector3(0, mouth_rel(0.0) - LIP_GAP - 0.01, -0.03))
	var ring0: int = b.v.size()
	for p: Vector3 in top:
		b.add(p.lerp(HEAD_C + Vector3(0, p.y - HEAD_C.y, -0.03), 0.04))
	for j in n:
		b.tri(c0, ring0 + j, ring0 + (j + 1) % n, Vector3.UP)
	# a few uneven lower teeth along the front of the floor (inside the upper head while shut)
	b.paint(Color(0, 0, 0, 1), P_TOOTH)
	var mw := MW * HS
	for t: Array in [[-0.55, 0.0068, 0.0031], [-0.12, 0.0056, 0.003], [0.3, 0.0074, 0.0033], [0.7, 0.006, 0.003]]:
		var x: float = float(t[0]) * mw
		var zf := surface_at(x, mouth_rel(x) - LIP_GAP).z - 0.007
		spike(b, Vector3(x, mouth_y(x) - LIP_GAP - 0.002, zf), Vector3(0.0, 1.0, 0.1), t[1], t[2], Vector3.ZERO, 6, 3)
	# two short tusks either side, standing up outside the upper lip (wider apart than the upper fangs)
	for s: float in [-1.0, 1.0]:
		var x := 0.045 * HS * s
		var root := surface_at(x, mouth_rel(x) - LIP_GAP - 0.004) + Vector3(0, 0, -0.0025)
		spike(b, root, Vector3(0.12 * s, 1.0, 0.18), 0.015 if s > 0.0 else 0.0135, 0.0042, Vector3(0.0, 0.0, -0.1), 7, 5)
	_cache["jaw"] = finish(b.commit_rigid())
	return _cache["jaw"]


# The skin at each corner of the mouth (the dragon's pattern): a fan about the hinge, hidden in the jaw while shut.
static func web_mesh() -> ArrayMesh:
	if _cache.has("web"):
		return _cache["web"]
	var b := K.Bag.new()
	b.use(["head"])
	var ph0 := -0.03
	var ph1 := atan2(HINGE.y - (mouth_y(MW * HS) - LIP_GAP), 0.06 - HINGE.z) + JAW_OPEN + 0.03
	var reach := 0.085
	var nr := 7
	var na := 7
	for s: float in [-1.0, 1.0]:
		for face in 2:
			var rows := []
			for i in nr + 1:
				var row := []
				var f := float(i) / nr
				for j in na + 1:
					var u := float(j) / na
					var ph := lerpf(ph0, ph1, u)
					var r := lerpf(0.015, reach * (1.0 - 0.3 * sin(PI * u)), f)
					row.append(Vector3(s * WEB_X, HINGE.y - sin(ph) * r, HINGE.z + cos(ph) * r))
				rows.append(row)
			b.paint(Color(0.0 if face == 0 else 0.6, 0, 0, 1), P_HEAD)
			b.group()
			var out := Vector3(s, 0, 0) if face == 0 else Vector3(-s, 0, 0)
			b.grid(rows, func(_p: Vector3) -> Vector3: return out)
	_cache["web"] = finish(b.commit_rigid())
	return _cache["web"]


# ---------------- the neck (the figure's: its foot slips into the torso's sheath) ----------------

static func neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	var rings := []
	# (Dec 17: from 1.84, not 1.8: his head is worn on the plain men's body too, and the foot's wide flare below that
	# came out through the back of another man's shirt. On his own body his chest takes over a little higher.)
	var ys := spread(24, 1.84, 2.07, func(y: float) -> float: return 1.0 + 1.6 * g(y - 1.87, 0.04))
	for y: float in ys:
		var ring := []
		for j in 32:
			var a := TAU * j / 32.0
			# lean (about 60% of his head's width), narrowing a little up under the skull, flaring at its foot: just
			# outside the curve his chest is pressed to (see neck_slope), so the two meet in one smooth line
			var r := neck_slope(y, cos(a)) + 0.0025
			r *= lerpf(1.0, 0.93, smoothstep(1.96, 2.04, y))
			r -= 0.006 * smoothstep(1.875, 1.845, y)   # its foot slipping under the chest, at a shallow angle (no lip)
			# its top goes up under the back of the jaw and into the skull: the throat flattened back behind the mouth,
			# so nothing of the neck stands in the mouth when the jaw drops (see neck_depth)
			var fr := maxf(sin(a), 0.0)
			var dep := neck_depth(y, r, true) if fr > 0.0 else neck_depth(y, r, false)
			# the cords of his neck down the sides of the throat
			r += 0.004 * g(absf(cos(a)) - 0.55, 0.2) * smoothstep(0.0, 0.5, sin(a)) * smoothstep(1.86, 1.92, y) * smoothstep(2.0, 1.95, y)
			ring.append(bulk(Vector3(cos(a) * r, y, neck_z(y) + sin(a) * dep), true))
		rings.append(ring)
	b.group()
	b.tube(rings, false)
	_cache["neck"] = finish(b.commit())
	return _cache["neck"]


# ---------------- his build: the men's figure (M) made his ----------------
# (elemental_air.gd builds the body on M's surfaces, then moves every point through bulk(); the weights stay those of
# the figure's own points, so he bends exactly as it does.)
const ARM_F := [[0.17, 1.0], [0.27, 1.16], [0.36, 1.12], [0.46, 1.04], [0.56, 0.98], [0.63, 0.96], [0.72, 1.16], [0.82, 1.12],
		[0.93, 0.98], [1.0, 1.0], [1.2, 1.0]]
static var _zct := PackedFloat32Array()


static func _tab(t: Array, x: float, col: int) -> float:
	if x <= float(t[0][0]):
		return t[0][col]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			return lerpf(t[i][col], t[i + 1][col], (x - x0) / (x1 - x0))
	return t[t.size() - 1][col]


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


# The neck's middle (front to back): the figure's, set back under his skull toward the top, so it meets his head
# behind the jaw and the jaw's underside stands clear in front of it.
static func neck_z(y: float) -> float:
	return M.neck_zc(y) - 0.016 * smoothstep(1.9, 1.99, y)


# How far the neck reaches forward (front) or back from its middle at height y, for radius r: round (x 1.05), but its
# throat slopes back under the jaw from about 1.9 up, so nothing of it stands in the mouth when the jaw drops.
static func neck_depth(y: float, r: float, front: bool) -> float:
	if not front:
		return r * 1.05
	var up := smoothstep(1.9, 2.03, y)
	return maxf(r * 1.05 * lerpf(1.0, 0.2, up) - 0.035 * up, 0.004)


# The slope from the top of his chest up into his neck (radius round the neck's axis, depth x 1.05): the figure's sheath
# flares out round the base of the neck (made to sit under collars) and dives in under it, a ring on a bare neck. On him
# the torso is pressed in to this curve there (a lean neck flaring into the trapezius), and his neck stands just outside it.
const NECK_R := 0.059
static func neck_slope(y: float, side := 1.0) -> float:
	var t := 1.0 - clampf((y - 1.8) / 0.15, 0.0, 1.0)
	# flaring into his chest at the throat (along its slope) and into the trapezius at the sides
	return NECK_R + 0.066 * (0.9 + 0.1 * side * side) * pow(t, 1.6)


static func _torso_f(p: Vector3, is_neck := false) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	# broad through the chest and shoulder blades, the waist pulled in (a V), the hips lean
	var sx := 0.95 + 0.16 * g(y - 1.71, 0.15) - 0.07 * g(y - 1.37, 0.1) + 0.02 * g(y - 1.1, 0.06)
	var sz := (1.0 + 0.13 * g(y - 1.66, 0.11) - 0.08 * g(y - 1.38, 0.1)) if dz > 0.0 else (1.0 + 0.1 * g(y - 1.72, 0.13) - 0.06 * g(y - 1.36, 0.1))
	var neck := smoothstep(1.86, 1.95, y)
	sx = lerpf(sx, 1.0, neck)
	sz = lerpf(sz, 1.0, neck)
	var q := Vector3(p.x * sx, y, zc + dz * sz)
	if is_neck:
		q = p   # the neck is built to the curve the chest is pressed to: not widened with the chest
	if not is_neck and y > 1.79 and y < 2.02:
		var nz := neck_z(y)
		var ndz := q.z - nz
		var v := Vector2(q.x, ndz / 1.05)
		var tg := neck_slope(y, v.x / maxf(v.length(), 1e-6))
		# the neck's own section here (its throat sloping back under the jaw): measured in it
		var kd := neck_depth(y, tg, ndz > 0.0) / tg
		v = Vector2(q.x, ndz / kd)
		var l := v.length()
		tg = neck_slope(y, v.x / maxf(l, 1e-6))
		if l > tg + 0.0008 and l > 1e-6:
			var bw := smoothstep(1.79, 1.81, y) * smoothstep(2.02, 2.0, y)
			# (high up, all of it but the nape: there the chest is only the sheath, which must go in under the receding throat)
			var ex := 3.0 * smoothstep(1.9, 1.94, y) * smoothstep(-0.4, 0.3, v.y / l)
			var l2 := lerpf(tg + 0.0008, l, smoothstep(tg + 0.03 + ex, tg + 0.065 + ex, l))   # just inside the neck (no ring showing)
			var l3 := lerpf(l, l2, bw)
			v *= l3 / l
			q.x = v.x
			q.z = nz + v.y * kd
	# the trapezius sloping up into the neck
	q.y += 0.018 * smoothstep(1.78, 1.9, y) * g(absf(p.x) - 0.14, 0.07)
	return q


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1)
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.3, f, smoothstep(0.3, 0.48, ax))
	var q := c + d * f
	q.x = p.x
	return q


# A point of the figure (rest, model space) moved to where it is on him.
static func bulk(p: Vector3, is_neck := false) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p, is_neck)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.08, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(p, wl)
	return q


# ---------------- the crown: storm-ram horns with lightning between them ----------------

# Long ridged ram's horns from the top of his brow, up and back, curling down behind and round beside his head, the
# tips flicking forward and up and out; violet lightning arcing between them over his skull. Any demon can wear it:
# built for his head and fitted to whatever head the hull describes (scaled to its width, set on its top).
# (his left horn: a spiral about HORN_C in the plane of his side, from the root on top of his brow up, back, down behind
# and round to the front, its radius shrinking, drifting outward as it goes; the tip flicks out and up)
const HORN_ROOT := Vector3(0.048, 2.188, 0.032)
const HORN_C := Vector3(0.0, 2.118, -0.066)
const HORN_TURN := 6.75        # radians from the root to the tip
const HORN_R := 0.029
const HORN_K := 0.8            # the whole spiral drawn this much smaller about its root

static func crown(hull_pts: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "StormHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = crown_mesh()
	mi.material_override = mat
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


static func horn_path(s: float) -> Array:
	var p := []
	var dz := HORN_ROOT.z - HORN_C.z
	var dy := HORN_ROOT.y - HORN_C.y
	var th0 := atan2(dy, dz)
	var r0 := Vector2(dz, dy).length()
	var n := 84
	for i in n + 1:
		var u := float(i) / n
		var d := HORN_TURN * u
		var th := th0 + d
		var r := r0 * (1.0 - 0.52 * d / TAU)
		var x := HORN_ROOT.x + 0.13 * smoothstep(0.0, 1.25, d) + 0.05 * d / TAU + 0.035 * smoothstep(5.6, HORN_TURN, d)
		var q := Vector3(x, HORN_C.y + sin(th) * r, HORN_C.z + cos(th) * r)
		# the tip flicks up and out
		q.y += 0.03 * smoothstep(5.8, HORN_TURN, d)
		q = HORN_ROOT + (q - HORN_ROOT) * HORN_K
		p.append(Vector3(q.x * s, q.y, q.z))
	return p


static func crown_mesh() -> ArrayMesh:
	if _cache.has("crown"):
		return _cache["crown"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for s: float in [-1.0, 1.0]:
		_horn(b, s, to_bone)
	_bolts(b, to_bone)
	_cache["crown"] = finish(b.commit_rigid())
	return _cache["crown"]


static func _horn(b, s: float, to_bone: Transform3D) -> void:
	var path0 := horn_path(s)
	var path := []
	for q: Vector3 in path0:
		path.append(to_bone * q)
	var cnt := path.size()
	var sides := 14
	b.paint(Color(0, 0, 0, 0.6), P_SPIKE)
	b.group()
	var base: int = b.v.size()
	# (the spiral's inside: the frames' up is kept toward the curl's middle, so the horn's flat face lies inward)
	b.sweep(path, to_bone.basis * Vector3(-s, 0.3, 0.0).normalized(), sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / float(sides)
		# ridged rings (a ram's), thinning to a point; the section a rounded triangle
		var r := lerpf(HORN_R, 0.002, pow(t, 1.25)) * (1.0 + 0.06 * pow(absf(sin(t * 95.0)), 4.0) * (1.0 - t))
		r *= 1.0 + 0.22 * smoothstep(0.07, 0.0, t)
		r *= 1.0 + 0.1 * cos(3.0 * a + 0.4)
		return Vector2(cos(a) * r, sin(a) * r * 0.86), true)
	for q in range(base, b.v.size()):
		b.uv2[q] = Vector2(b.uv[q].y, b.uv[q].x)


# Three jagged bolts from the top of one horn's curl to the other's, arching over his skull (the shader shows one at a
# time, re-picking many times a second: it crackles), each with a fork or two.
static func _bolts(b, to_bone: Transform3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4421
	var pa: Vector3 = horn_path(1.0)[13]
	var pb := Vector3(-pa.x, pa.y, pa.z)
	for k in 3:
		var mid := Vector3(rng.randf_range(-0.03, 0.03), 2.335 + rng.randf_range(-0.03, 0.03), pa.z + rng.randf_range(-0.04, 0.03))
		var pts := []
		var n := 18
		for i in n + 1:
			var t := float(i) / n
			var q := pa.lerp(mid, t).lerp(mid.lerp(pb, t), t)
			if i > 0 and i < n:
				q += Vector3(rng.randf_range(-0.016, 0.016), rng.randf_range(-0.02, 0.02), rng.randf_range(-0.016, 0.016))
			pts.append(q)
		_bolt(b, pts, 0.0032, k, to_bone)
		# a fork or two off it
		for f in 2:
			var i0 := rng.randi_range(4, n - 4)
			var o: Vector3 = pts[i0]
			var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
			var fp := [o]
			for i in 4:
				o = o + dir * 0.016 + Vector3(rng.randf_range(-0.008, 0.008), rng.randf_range(-0.008, 0.008), rng.randf_range(-0.008, 0.008))
				fp.append(o)
			_bolt(b, fp, 0.0018, k, to_bone)


static func _bolt(b, pts: Array, r: float, k: int, to_bone: Transform3D) -> void:
	var path := []
	for q: Vector3 in pts:
		path.append(to_bone * q)
	b.paint(Color(0, 0, 0, float(k) / 3.0), P_BOLT)
	b.group()
	var cnt := path.size()
	var base: int = b.v.size()
	b.sweep(path, Vector3.UP, 5, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 5.0
		var rr := r * (0.4 + 0.6 * sin(PI * clampf(t * 0.9 + 0.05, 0.0, 1.0)))
		return Vector2(cos(a), sin(a)) * rr, true)
	for q in range(base, b.v.size()):
		b.uv2[q] = Vector2(b.uv[q].y, 0.0)


# ---------------- the material ----------------

static func material() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("elemental_air", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


# A material of one body's own, the same shader and values (the throat's storm brightens with his jaw alone).
static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var f := eye_frame(1.0)
	var code := SHADER.replace("$EYE_C", _v3(f[0])).replace("$EYE_F", _v3(f[1])).replace("$EYE_U", _v3(f[2])) \
			.replace("$EYE_N", _v3(f[3])).replace("$WIND_C", _v3(WIND_C)).replace("$LEAF_C", _v3(LEAF_C)).replace("$NOSE_P", _v3(surface_at(0.0125 * HS, (NOSE_Y - 0.006) * HS)))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 skin_rim_col;
uniform vec3 smoke_col; uniform vec3 smoke_lit_col; uniform vec3 smoke_dark_col;
uniform vec3 bolt_col; uniform vec3 bolt_hot_col;
uniform vec3 horn_col; uniform vec3 horn_tip_col; uniform vec3 claw_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col;
uniform vec3 tooth_col; uniform vec3 mouth_col; uniform vec3 gum_col;
uniform vec3 leaf_col; uniform vec3 leaf_dark_col; uniform vec3 wind_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vc;
varying vec2 uvv;
varying vec2 uv2v;

const vec3 EYE_C = $EYE_C;
const vec3 EYE_F = $EYE_F;
const vec3 EYE_U = $EYE_U;
const vec3 EYE_N = $EYE_N;
const vec3 NOSE_P = $NOSE_P;
const vec3 WIND_C = $WIND_C;
const vec3 LEAF_C = $LEAF_C;

vec3 rot_y(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z); }
vec3 rot_x(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x, c * v.y - s * v.z, s * v.y + c * v.z); }

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vc = COLOR;
	uvv = UV;
	uv2v = UV2;
	if (part > 1.5 && part < 2.5) {
		// smoke flutters, more toward its free end
		float f = sin(TIME * 2.3 + rp.y * 31.0 + rp.x * 23.0 + vc.a * 9.0) + 0.5 * sin(TIME * 3.7 + rp.z * 40.0 + vc.a * 5.0);
		VERTEX += NORMAL * 0.0045 * f * smoothstep(0.0, 0.6, UV2.x);
	} else if (part > 6.5 && part < 7.5) {
		// the leaf (rigid on his foot, so VERTEX is at rest here): tumbling, carried round the whirlwind, bobbing
		vec3 p = VERTEX - LEAF_C;
		vec3 nn = NORMAL;
		float tb = TIME * 3.3;
		p = rot_x(p, tb); nn = rot_x(nn, tb);
		p = rot_y(p, TIME * 1.9); nn = rot_y(nn, TIME * 1.9);
		vec3 q = LEAF_C + p;
		float an = TIME * 2.4;
		vec3 d = rot_y(q - WIND_C, an);
		d.y += 0.03 * sin(TIME * 1.3) + 0.012 * sin(TIME * 3.1);
		VERTEX = WIND_C + d;
		NORMAL = rot_y(nn, an);
	} else if (part > 7.5) {
		// the whirlwind turning
		float an = TIME * 2.0;
		VERTEX = WIND_C + rot_y(VERTEX - WIND_C, an);
		NORMAL = rot_y(NORMAL, an);
	}
}

// ---- integer-hash lattice noise
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
uint ih3(ivec3 c) { return ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u))); }
float h3(vec3 p) { return float(ih3(ivec3(floor(p))) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * n3(p) + 0.27 * n3(p * 2.03 + 7.1) + 0.15 * n3(p * 4.11 + 3.3) + 0.08 * n3(p * 8.3 + 1.7); }
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 nb = normalize(abs(det) * N - gv + N * 1e-9);
	return normalize(mix(N, nb, smoothstep(0.35, 0.75, dot(nb, N))));
}

// Lightning crawling over him: the edges between cells of a jittered lattice (warped, so they zigzag), only where a
// slow mask lets them through; the lattice re-rolls several times a second (it crackles).
// Returns the bolt's core (x) and its glow round it (y).
vec2 lightning(vec3 p, float size, float amount) {
	float beat = floor(TIME * 9.0);
	vec3 w = p + (vec3(n3(p * 26.0 + beat), n3(p * 26.0 + 5.3 + beat), n3(p * 26.0 + 9.1 + beat)) - 0.5) * size * 0.9;
	vec3 q = w / size;
	vec3 i = floor(q);
	vec3 f = fract(q);
	float d1 = 9.0; float d2 = 9.0;
	for (int x = -1; x <= 1; x++) { for (int y = -1; y <= 1; y++) { for (int z = -1; z <= 1; z++) {
		vec3 o = vec3(float(x), float(y), float(z));
		uint h = ih3(ivec3(i + o) + ivec3(int(beat) * 7, 0, 0));
		vec3 jit = vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
		vec3 r = o + jit - f;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}}}
	float edge = sqrt(d2) - sqrt(d1);
	float mask = smoothstep(0.74 - 0.28 * amount, 0.8 - 0.28 * amount, n3(p * 9.0 + vec3(beat * 1.7, 0.0, beat * 0.9)));
	// which patches are lit this beat: soft noise, not a grid of cells (a cell edge cut his face down the middle)
	float on = smoothstep(0.42, 0.52, n3(p * 2.3 + vec3(beat * 1.37, beat * 0.61, beat * 0.93) + 0.37));
	return vec2(1.0 - smoothstep(0.0, 0.03, edge), 1.0 - smoothstep(0.0, 0.14, edge)) * mask * on;
}

void fragment() {
	vec3 c = skin_col;
	vec3 emit = vec3(0.0);
	float rough = 0.55;
	float spec = 0.4;
	float h = 0.0;
	float flick = 0.75 + 0.25 * sin(TIME * 23.0) * sin(TIME * 7.3 + 1.0);
	if (part < 1.5) {
		// ---- skin: dark violet, sinewy (fibres along the limbs and down the trunk), lighter over the forms
		bool head = part > 0.5;
		float arm = smoothstep(0.3, 0.4, abs(rp.x)) * step(1.55, rp.y);
		float fib = n3(rp * 45.0);
		if (head) { fib = 0.3 + 0.4 * n3(rp * 110.0); }
		float mott = fbm(rp * 8.0);
		float top = smoothstep(-0.2, 0.8, rn.y);
		c = mix(skin_dark_col, skin_col, 0.45 + 0.45 * mott + 0.15 * top);
		c = mix(c, skin_rim_col, 0.1 * smoothstep(0.5, 0.95, fib) * (0.5 + 0.5 * top));
		c *= 0.96 + 0.06 * fib;
		h += 0.00015 * fib;
		if (!head) {
			float front = smoothstep(0.25, 0.65, rn.z) * step(abs(rp.x), 0.2);
			float ax = abs(rp.x);
			// smoke swirling under his skin: a slow domain-warped drift of dark violet, paler wisps in it
			vec3 wq = rp * 4.5 + vec3(fbm(rp * 2.5 + vec3(0.0, TIME * 0.04, 0.0)), fbm(rp * 2.5 + 4.3), fbm(rp * 2.5 + 8.7)) * 1.8;
			float sw = fbm(wq + vec3(0.0, -TIME * 0.07, 0.0));
			vec3 smk = mix(smoke_dark_col * 2.2, smoke_col * 1.45, smoothstep(0.25, 0.75, sw));
			smk = mix(smk, smoke_lit_col * 0.85, 0.45 * smoothstep(0.58, 0.8, sw));
			float legs = smoothstep(1.04, 0.72, rp.y);
			c = mix(c, smk, mix(0.32 * smoothstep(0.3, 0.7, sw), 0.85, legs));
			// the abdominals: gentle rounded pads either side of a soft line down his middle (shading, not a grid)
			float pads = 0.0;
			for (int r = 0; r < 3; r++) {
				float yc = 1.335 + 0.098 * float(r);
				pads += exp(-pow(abs((ax - 0.036) / 0.026), 2.0) - pow(abs((rp.y - yc) / 0.04), 2.0));
			}
			pads *= front;
			h += 0.0016 * pads;
			c *= 1.0 + 0.07 * pads - 0.06 * (1.0 - smoothstep(0.0, 0.008, ax)) * step(1.3, rp.y) * step(rp.y, 1.58) * front;
			// soft shade under the pectorals and down the breastbone
			float pec = (1.0 - smoothstep(0.0, 0.02, abs(rp.y - (1.6 + 0.35 * ax * ax)))) * smoothstep(0.17, 0.12, ax) * front;
			float sternum = (1.0 - smoothstep(0.0, 0.01, ax)) * step(1.58, rp.y) * step(rp.y, 1.84) * front;
			c *= 1.0 - 0.12 * pec - 0.1 * sternum;
			h -= 0.0008 * (pec + sternum);
			// the storm's heart: a violet glow under his breastbone
			float core = exp(-pow(ax / 0.05, 2.0) - pow(abs((rp.y - 1.64) / 0.07), 2.0)) * front;
			emit += lin(bolt_col) * core * 0.35 * (0.8 + 0.2 * flick);
		}
		// lightning crawling over his skin: most on his chest, back, shoulders and forearms, some everywhere
		float amount = head ? 0.12 : (0.34 + 0.6 * exp(-pow(abs(rp.x) / 0.09, 2.0) - pow(abs((rp.y - 1.64) / 0.14), 2.0))
				+ 0.3 * exp(-pow(abs(rp.x) / 0.12, 2.0) - pow(abs((rp.y - 1.6) / 0.2), 2.0)) * step(rn.z, -0.2)
				+ 0.45 * arm * exp(-pow(abs((abs(rp.x) - 0.78) / 0.14), 2.0)) + 0.3 * exp(-pow(abs((abs(rp.x) - 0.3) / 0.08), 2.0)) * step(1.7, rp.y)
				- 0.25 * smoothstep(1.0, 0.5, rp.y));
		vec2 lb = lightning(rp, 0.07, clamp(amount, 0.0, 1.0));

		c = mix(c, bolt_hot_col, lb.x * 0.85);
		emit += lin(bolt_col) * lb.y * 0.45 * flick + lin(bolt_hot_col) * lb.x * 2.4 * flick;
		// the jaw's underside in its own shade, and the throat in the jaw's shadow, so face and neck read apart
		if (head) { c *= 1.0 - 0.38 * smoothstep(-0.2, -0.7, rn.y) * step(rp.y, 2.03); }
		else { c *= 1.0 - 0.22 * smoothstep(1.93, 1.985, rp.y) * smoothstep(-0.2, 0.5, rn.z); }
		rough = 0.5 + 0.2 * (1.0 - fib);
		spec = 0.45;
		if (head) {
			// the mouth: dark, ridged palate, a storm in the throat (brighter as the jaw drops)
			float m = vc.r;
			if (m > 0.001) {
				float ridge = 0.5 + 0.5 * sin(rp.z * 300.0);
				vec3 mc = mix(mouth_col, gum_col, 0.3 * ridge + 0.4 * smoothstep(0.016, 0.0, abs(rp.x)) * step(rp.y, 2.012));
				float throat = smoothstep(0.075, -0.03, rp.z);
				vec2 tb = lightning(rp * 2.0, 0.05, 1.0);
				mc = mix(mc, bolt_col * 0.5, throat * 0.5);
				c = mix(c, mc, m);
				emit += (lin(bolt_col) * (0.05 + 1.2 * throat) + lin(bolt_hot_col) * tb.x * 3.0 * throat) * m * (0.3 + 0.7 * mouth_open) * flick;
				rough = mix(rough, 0.3, m);
				h *= 1.0 - m;
			}
			// the nostrils: two dark slits at the tip of his muzzle
			for (int k = 0; k < 2; k++) {
				float sx = k == 0 ? 1.0 : -1.0;
				vec2 q = vec2(rp.x * sx - NOSE_P.x, rp.y - NOSE_P.y);
				float slot = exp(-pow(abs((q.x - q.y * 0.7) / 0.0028), 2.0) - pow(abs(q.y / 0.0042), 2.0)) * step(NOSE_P.z - 0.012, rp.z);
				c = mix(c, vec3(0.02, 0.0, 0.03), slot);
			}
			// soot round each eye under the brow, a faint glow spilling from it
			vec3 ev = rp - EYE_C * vec3(sign(rp.x), 1.0, 1.0);
			float near = exp(-dot(ev, ev) / (0.022 * 0.022)) * step(2.05, rp.y);
			c *= 1.0 - 0.5 * near;
			emit += lin(eye_col) * 0.25 * exp(-dot(ev, ev) / (0.011 * 0.011));
		}
	} else if (part < 2.5) {
		// ---- smoke: dark and soft, rolling along the streamer, its edges and its end blown away into wisps
		float along = uv2v.x;
		float across = uv2v.y;
		float seed = vc.a;
		float len = max(vc.g, 0.05);
		float s = along * len * 9.0;
		float n = fbm(vec3(s - TIME * 0.5, across * 1.3 + seed * 11.0, seed * 7.0));
		// filaments running along it, drifting faster than the body of it
		float fil = n3(vec3(s * 0.8 - TIME * 0.8, across * 6.0 + seed * 5.0, seed * 3.0));
		float nw = n3(vec3(s * 3.0 - TIME * 1.2, across * 5.0, seed * 13.0));
		float eat = (0.16 + 0.5 * smoothstep(0.5, 1.0, along)) * nw + 0.14 * fil + 0.85 * smoothstep(0.8, 1.0, along) * (0.6 + 0.4 * nw);
		// (a loop, the sash: COLOR.b 1, no end to blow away)
		eat = mix(eat, 0.12 * nw + 0.1 * fil, step(0.5, vc.b));
		float edge = 1.0 - abs(across) - eat;
		// (the edge thins out in a stipple, so it melts into what is behind instead of ending in a hard line)
		float ign = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (edge < 0.0 || smoothstep(0.0, 0.3, edge) < ign * 0.9) { discard; }
		c = mix(smoke_col * 1.05, smoke_lit_col * 0.8, 0.15 + 0.75 * n);
		c = mix(c, smoke_lit_col, 0.55 * smoothstep(0.5, 0.85, fil) * (0.45 + 0.55 * n));
		c *= 0.75 + 0.35 * smoothstep(-0.6, 0.8, rn.y);
		c = mix(c, smoke_lit_col, 0.35 * (1.0 - smoothstep(0.0, 0.2, edge)));
		// the storm flickering inside it now and then
		float glow = smoothstep(0.72, 0.95, n3(vec3(s * 0.6, seed * 9.0, floor(TIME * 6.0 + seed * 3.0))));
		emit += lin(bolt_col) * glow * (0.12 + 0.5 * smoothstep(0.6, 0.9, n)) * flick;
		rough = 0.92;
		spec = 0.12;
	} else if (part < 3.5) {
		// ---- horns and claws: dark at the root to a pale polished tip; horns ringed
		float t = uv2v.x;
		bool claw = vc.a > 0.8;
		c = mix(horn_col, claw ? claw_col : horn_col * 0.8, t);
		if (!claw) {
			float ring = 0.5 + 0.5 * sin(t * 140.0);
			c = mix(c, horn_tip_col, smoothstep(0.5, 1.0, t) * 0.75);
			c *= 0.8 + 0.25 * ring;
			h += 0.0;
			c *= mix(0.7, 1.0, smoothstep(0.0, 0.15, t));
		}
		c *= 0.93 + 0.1 * n3(rp * 120.0);
		rough = mix(0.5, 0.18, t);
		spec = 0.6;
	} else if (part < 4.5) {
		// ---- the eyes: glowing white-violet, hotter at the middle, no pupil; a slow blink now and then
		vec2 e = uvv;
		float r = length(e * vec2(1.0, 1.4));
		vec3 ec = mix(eye_hot_col, eye_col, smoothstep(0.0, 0.9, r));
		float cyc = mod(TIME + 0.9, 4.7);
		float lid = smoothstep(0.0, 0.08, cyc) * (1.0 - smoothstep(0.12, 0.22, cyc));
		float shut = step(1.0 - 2.0 * lid, e.y);
		c = mix(ec * 0.4, skin_dark_col, shut);
		emit += lin(ec) * 3.2 * (1.0 - shut);
		rough = 0.15;
		spec = 0.8;
	} else if (part < 5.5) {
		// ---- teeth: pale, darker at the gum
		float t = uv2v.x;
		c = mix(tooth_col * 0.55, tooth_col * 1.05, smoothstep(0.0, 0.6, t));
		c *= 0.92 + 0.1 * n3(rp * 400.0);
		rough = 0.35;
		spec = 0.5;
	} else if (part < 6.5) {
		// ---- the lightning between his horns: one bolt of the three at a time, picked anew many times a second,
		// now and then none
		float slot = floor(TIME * 11.0);
		float pick = floor(h3(vec3(slot, 5.0, 2.0)) * 4.0);
		float id = floor(vc.a * 3.0 + 0.5);
		if (abs(pick - id) > 0.5) { discard; }
		c = bolt_hot_col;
		emit = lin(bolt_hot_col) * 5.0 + lin(bolt_col) * 3.0;
		rough = 1.0;
		spec = 0.0;
	} else if (part < 7.5) {
		// ---- the leaf: a bright little green leaf with a midrib, caught in his wind
		vec2 l = uvv;
		float vein = 1.0 - smoothstep(0.0, 0.08, abs(l.y - 0.5));
		c = mix(leaf_col, leaf_dark_col, 0.35 * n3(rp * 300.0) + 0.3 * vein);
		if (!FRONT_FACING) { c *= 0.8; }
		rough = 0.5;
		spec = 0.35;
		BACKLIGHT = lin(leaf_col) * 0.4;
	} else {
		// ---- the whirlwind: pale streaks of wind spiralling up, the gaps between them clear
		float along = uv2v.x;
		float across = uv2v.y;
		float seed = vc.a;
		float s = fract(along * 4.0 - TIME * 1.6 + seed * 3.7 + 0.15 * across);
		float streak = smoothstep(0.0, 0.15, s) * smoothstep(0.85, 0.45, s);
		float nw = n3(vec3(along * 14.0 - TIME * 2.0, across * 2.0, seed * 9.0));
		float edge = 1.0 - abs(across) - 0.6 * nw - 0.4 * (1.0 - streak) - 0.5 * smoothstep(0.85, 1.0, along) - 0.4 * smoothstep(0.12, 0.0, along);
		if (edge < 0.0) { discard; }
		c = mix(wind_col, smoke_lit_col, 0.4 * nw);
		emit += lin(wind_col) * 0.25 * streak + lin(bolt_col) * 0.15 * nw;
		rough = 0.8;
		spec = 0.1;
	}
	NORMAL = bump(NORMAL, VERTEX, h * 1.3 * smoothstep(0.06, 0.3, abs(dot(NORMAL, VIEW))));
	ALBEDO = lin(c);
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""
