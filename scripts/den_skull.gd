# The Demon Den's human skulls, teeth included (DemonDen calls skull() for every one of them: on hooks, on the
# altar, on the throne, at its foot, nailed to pillars, on the skeleton in the cage).
#
# Ted, Nov 30, after four rounds of patching the old ones: "The more I look at all the skulls and bones inside,
# the less I like them, I think they've been worked, and reworked too much. I think we should chuck all of the
# bones and skulls." And: "The current tooth design for the skulls. It's terrible. They look nothing like teeth
# still and have been worked and reworked. Please start from scratch."
#
# So this one starts from anatomy, not from a lump. Life size, in metres: about 14 cm wide, 19 cm front to back,
# 16.5 cm tall without the lower jaw and 20 with it. +z is the face, +y up, the origin about the middle.
#   * The BRAINCASE: a squared-off egg (a superellipsoid, wider behind the ears, turned under at the back) in
#     five rings round the front-to-back axis, coarse at the back. Its lower front is cut flat (a wall at
#     z = 42 mm, not drawn where the face shuts it in) to leave room for the face's hollows, and it is left
#     open where the face grows out of it.
#   * The FACE is hand-placed bone, one half written out and mirrored. It starts from the braincase's own
#     corners round that opening, in the same smooth piece, so the forehead runs into the brow ridges with no
#     seam; then the socket rims, the bridge of the nose, the pillar beside each socket with the hollow temple
#     behind it, the cheekbone, the upper jaw down to the tooth line, the roof of the mouth. Its other loose
#     edges end INSIDE the braincase (the builder checks, and says so in "warn"), so nothing is see-through.
#   * The EYE SOCKETS and the NOSE are real hollows: cones of bone going back from a crisp rim to a black point
#     (a real socket is a cone too).
#   * CHEEKBONES: a bar each side from the cheek back into the skull above the ear.
#   * TEETH (the "tooth" bucket): a horseshoe of fourteen in the upper jaw, their roots inside the bone, the
#     bone's edge worked out from where they stand. Incisors and canines have a narrow neck, swell to full
#     width and thin to a biting edge (a canine's is short: a blunt point); premolars and molars are squat
#     crowns with a flat top. Each has its own slight turn, length and shade; SPECS can knock some out.
#   * The LOWER JAW (some variants): a bar swept round the chin to the jaw's angle, an upright to the hinge,
#     and twelve teeth of its own. It hinges ("gape") where a real one does.
# About 360 to 380 triangles without a jaw, 475 to 515 with one. Everything is worked out once per variant (in
# the skull's own space, cached) and then only moved into place. on_surface() asks that same cached mesh, so
# what the Den lays on a skull (cracks, a hook's break) lies on the bone exactly. `tools/_skull_view.gd` draws
# every variant alone in daylight, counts its triangles and checks on_surface against what was drawn.
extends RefCounted

const VARIANTS := 5   # how many different skulls `variant` can pick (0 .. VARIANTS - 1)

# 0 whole with its jaw; 1 a heavier head, teeth lost; 2 no jaw; 3 a narrower head, no jaw, its brow broken in;
# 4 jaw hanging open, a hole in the crown. 0 and 1 stand the same height (DemonDen rests a 1 at a 0's height).
#   brain = the braincase's half sizes; fw = how wide the face is; brow = mm of extra brow ridge;
#   gape = degrees the jaw hangs open; gone / gone_low = teeth knocked out (+ its right side, - its left,
#   1 = the middle incisor .. 7 = the last molar); dent = holes broken in the braincase [ring, place, depth].
const SPECS := [
	{"jaw": true, "brain": Vector3(0.070, 0.069, 0.090), "fw": 1.0, "brow": 0.0, "gape": 0.0, "gone": [], "gone_low": [], "dent": [], "seed": 1.0},
	{"jaw": true, "brain": Vector3(0.074, 0.066, 0.093), "fw": 1.06, "brow": 3.0, "gape": 0.0, "gone": [2, -5], "gone_low": [-1, 4, 5], "dent": [], "seed": 2.0},
	{"jaw": false, "brain": Vector3(0.070, 0.069, 0.090), "fw": 1.0, "brow": 0.5, "gape": 0.0, "gone": [-3], "gone_low": [], "dent": [], "seed": 3.0},
	{"jaw": false, "brain": Vector3(0.066, 0.072, 0.087), "fw": 0.94, "brow": -1.0, "gape": 0.0, "gone": [1, 2, -4, -6], "gone_low": [], "dent": [[3, 11, 0.016]], "seed": 4.0},
	{"jaw": true, "brain": Vector3(0.069, 0.070, 0.091), "fw": 0.98, "brow": 1.0, "gape": 9.0, "gone": [-1, 6], "gone_low": [2, -3, -6], "dent": [[2, 1, 0.014]], "seed": 5.0},
]

const OLD := Color(0.7, 0.62, 0.46)      # (DemonDen.OLD_BONE: hollows and undersides)
const PALE := Color(0.9, 0.86, 0.72)     # (the great ribs' thin end: the dome and the brow)
const DARK := Color(0.045, 0.035, 0.03)  # the bottom of a hollow
const ENAMEL := Color(0.93, 0.9, 0.78)
const BC := Vector3(0.0, 0.024, -0.012)  # the braincase's middle
const WALL := 0.042                      # the braincase's lower front is cut flat here
const YU := -60.0                        # mm: the upper teeth's gum line
const HINGE := Vector3(0.0, -0.022, -0.006)

# A tooth: [x, z (the middle of its outer face at the gum, mm), turn (degrees its face is turned from straight
# ahead), width, height, thickness front to back, kind (0 incisor, 1 canine, 2 crown with a top, 3 crown without)]
const UPPER := [
	[4.4, 88.0, 7.0, 8.6, 10.5, 7.0, 0], [11.9, 86.2, 22.0, 6.6, 9.2, 6.2, 0], [18.3, 82.2, 42.0, 7.6, 11.2, 7.6, 1],
	[22.8, 76.0, 60.0, 7.0, 8.2, 8.6, 2], [25.8, 69.6, 68.0, 6.8, 7.6, 8.6, 2], [28.6, 61.3, 76.0, 10.2, 7.2, 10.4, 2],
	[30.6, 51.5, 82.0, 9.6, 6.6, 10.2, 2]]
const LOWER := [
	[2.8, 84.5, 6.0, 5.4, 9.5, 5.6, 0], [8.5, 83.6, 18.0, 6.0, 9.5, 5.8, 0], [14.6, 80.6, 40.0, 7.0, 10.5, 7.0, 1],
	[19.4, 75.4, 56.0, 7.0, 8.6, 7.6, 3], [22.8, 69.4, 66.0, 7.0, 7.8, 8.0, 3], [25.8, 60.9, 74.0, 11.0, 7.0, 9.6, 3]]
# (the lower jaw's last molar is left out: it would be in behind the jaw's upright)

static var _cache := {}


# Where the skull's outer surface is along direction d from its middle, in the skull's own space at scale 1
# (+z its face, +y up). Upward, sideways, forward and back it is the outermost bone on that line, exactly as
# drawn. Downward (anything steeper than about 20 degrees below level) it is the point on that line level with
# the lowest thing the skull has that way, teeth and jaw included: what it would rest on, so
# on_surface(Vector3.DOWN).y is the height to stand it at.
static func on_surface(d: Vector3, variant := 0) -> Vector3:
	var data := _data(variant)
	d = d.normalized()
	if d.y < -0.35:
		var far := 0.0
		for p: Vector3 in data["pts"]:
			far = maxf(far, p.dot(d))
		return d * far
	var t := _ray(data["shell"], Vector3.ZERO, d, true)
	return d * (t if t > 0.0 else 0.08)


# One skull into the Den's buckets (k). xf = its place: its middle at xf's origin, its face along xf's +z.
# s = scale (1 = life size).
static func skull(k: Dictionary, xf: Transform3D, s := 1.0, variant := 0) -> void:
	var K = load("res://scripts/demon_den.gd")
	var names := ["bone", "tooth"]
	var sts := [null, null]
	var group := -1
	var bas := xf.basis
	for t: Array in _data(variant)["t"]:
		var b: int = t[0]
		if sts[b] == null:
			sts[b] = K._st(k, names[b])
		if t[1] != group:
			group = t[1]
			K._grp(sts[b])
		K._t(sts[b], xf * (t[2] * s), xf * (t[3] * s), xf * (t[4] * s), t[6], bas * t[5],
				Vector2(0.0, t[9]), Vector2(0.0, t[10]), Vector2(0.0, t[11]), t[7], t[8])


# How many triangles a variant is, and anything its builder was unhappy about (for tools/_skull_view.gd).
static func report(variant: int) -> Dictionary:
	var data := _data(variant)
	return {"triangles": data["t"].size(), "warn": data["warn"]}


# ---------------------------------------------------------------- the mesh, once per variant

# {"t": triangles [bucket, smooth group, a, b, c, which way it faces, colours x 3, UV.y x 3], "shell": the bone
# triangles' corners (for on_surface), "pts": every corner (for resting it on something), "warn": [...]}
static func _data(variant: int) -> Dictionary:
	variant = posmod(variant, VARIANTS)
	if _cache.has(variant):
		return _cache[variant]
	var sp: Dictionary = SPECS[variant]
	var m := {"t": [], "g": 0, "gn": 0, "dark": {}, "warn": [], "hid": PackedVector3Array()}
	_braincase(m, sp)
	var brain := _corners(m, 0)
	brain.append_array(m["hid"])
	_face(m, sp, brain)
	var shut: bool = sp["jaw"] and float(sp["gape"]) < 1.0   # (teeth closed on each other: their tops are never seen)
	for side: float in [1.0, -1.0]:
		_teeth(m, sp, UPPER, side, -1.0, sp["gone"], not shut, not sp["jaw"])
	if sp["jaw"]:
		_jaw(m, sp)
	var tris: Array = m["t"]
	tris.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var data := {"t": tris, "shell": _corners(m, 0), "pts": _corners(m, -1), "warn": m["warn"]}
	_cache[variant] = data
	return data


static func _corners(m: Dictionary, bucket: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for t: Array in m["t"]:
		if bucket < 0 or t[0] == bucket:
			out.append(t[2])
			out.append(t[3])
			out.append(t[4])
	return out


# The far (or near) place a line from o along d meets a triangle of `tris`, as a distance; -1 if it meets none.
static func _ray(tris: PackedVector3Array, o: Vector3, d: Vector3, far: bool) -> float:
	var best := -1.0
	for i in range(0, tris.size(), 3):
		var a := tris[i]
		var e1 := tris[i + 1] - a
		var e2 := tris[i + 2] - a
		var h := d.cross(e2)
		var det := e1.dot(h)
		if absf(det) < 1e-13:
			continue
		var f := 1.0 / det
		var sv := o - a
		var u := f * sv.dot(h)
		if u < -1e-5 or u > 1.00001:
			continue
		var q := sv.cross(e1)
		var v := f * d.dot(q)
		if v < -1e-5 or u + v > 1.00001:
			continue
		var t := f * e2.dot(q)
		if t > 1e-6 and (best < 0.0 or (t > best if far else t < best)):
			best = t
	return best


static func _inside(tris: PackedVector3Array, p: Vector3) -> bool:
	var d := Vector3(0.3712, 0.8431, 0.3891).normalized()
	var n := 0
	for i in range(0, tris.size(), 3):
		var one := PackedVector3Array([tris[i], tris[i + 1], tris[i + 2]])
		if _ray(one, p, d, true) > 0.0:
			n += 1
	return n % 2 == 1


static func _h(i: float, seed: float) -> float:
	return fposmod(sin(i * 12.9898 + seed * 78.233) * 43758.5453, 1.0)


static func _bone(p: Vector3) -> Color:
	return OLD.lerp(PALE, clampf(0.35 + p.y * 6.0 + maxf(p.z, 0.0) * 2.0, 0.0, 1.0))


static func _group(m: Dictionary) -> int:
	m["gn"] += 1
	m["g"] = m["gn"]
	return m["g"]


# A triangle of bone. dk = how dark each corner is (0 bone .. 1 black); without it, what m.dark says of the place.
static func _tri(m: Dictionary, a: Vector3, b: Vector3, c: Vector3, hint: Vector3, dk := [], grp := -1) -> void:
	if (b - a).cross(c - a).length() < 1e-9:
		return
	var pts := [a, b, c]
	var cols := []
	var vs := []
	for i in 3:
		var p: Vector3 = pts[i]
		var d: float = dk[i] if dk.size() == 3 else float(m["dark"].get(p, 0.0))
		cols.append(_bone(p).lerp(DARK, d))
		vs.append(0.6)   # (UV.y the same everywhere: clean bone. A slope in it draws the material's growth lines as stripes)
	m["t"].append([0, m["g"] if grp < 0 else grp, a, b, c, hint, cols[0], cols[1], cols[2], vs[0], vs[1], vs[2]])


static func _poly(m: Dictionary, pts: Array, hint: Vector3) -> void:
	for i in range(1, pts.size() - 1):
		_tri(m, pts[0], pts[i], pts[i + 1], hint)


# Enamel: UV.y 0 at the root, 1 at the tip.
static func _tt(m: Dictionary, a: Vector3, b: Vector3, c: Vector3, hint: Vector3, va: float, vb: float, vc: float, col: Color) -> void:
	m["t"].append([1, m["g"], a, b, c, hint, col, col, col, va, vb, vc])


# The other half: everything from triangle `from` on, again, mirrored in x.
static func _mirror(m: Dictionary, from: int) -> void:
	var tris: Array = m["t"]
	for i in range(from, tris.size()):
		var t: Array = tris[i].duplicate()
		for q: int in [2, 3, 4, 5]:
			var p: Vector3 = t[q]
			t[q] = Vector3(-p.x, p.y, p.z)
		tris.append(t)


# Two rings of the same number of points joined into a tube (faces look away from the tube's middle).
static func _loft(m: Dictionary, s0: Array, s1: Array) -> void:
	var mid := Vector3.ZERO
	for p: Vector3 in s0 + s1:
		mid += p
	mid /= s0.size() * 2.0
	var n := s0.size()
	# (every quad wound the one way the rings run, which way decided once for the whole loft: each turned on its
	# own toward the middle, a quad on the inside of the jaw's bend came out wound against its neighbours, Dec 9
	# sweep)
	var total := 0.0
	for j in n:
		var j1 := (j + 1) % n
		var hint: Vector3 = (s0[j] + s0[j1] + s1[j] + s1[j1]) * 0.25 - mid
		total += ((s1[j1] - s0[j]) as Vector3).cross(s1[j] - s0[j1]).dot(hint)
	var s := 1.0 if total >= 0.0 else -1.0
	for j in n:
		var j1 := (j + 1) % n
		_tri(m, s0[j], s0[j1], s1[j1], ((s0[j1] - s0[j]) as Vector3).cross(s1[j1] - s0[j]) * s)
		_tri(m, s0[j], s1[j1], s1[j], ((s1[j1] - s0[j]) as Vector3).cross(s1[j] - s0[j]) * s)


static func _p(fw: float, x: float, y: float, z: float) -> Vector3:
	return Vector3(x * fw, y, z) * 0.001


static func _ring_of(fw: float, rows: Array) -> Array:
	var out := []
	for r: Array in rows:
		out.append(_p(fw, r[0], r[1], r[2]))
	return out


# ---- the braincase ----

# th = the angle round from the back of the head (0) to the front (PI); ph = the angle round that axis (PI / 2 = up).
static func _brain_pt(th: float, ph: float, sp: Dictionary) -> Vector3:
	var d := Vector3(sin(th) * cos(ph), sin(th) * sin(ph), -cos(th))
	var ax: Vector3 = sp["brain"]
	var e := 2.3
	var r := pow(pow(absf(d.x) / ax.x, e) + pow(absf(d.y) / ax.y, e) + pow(absf(d.z) / ax.z, e), -1.0 / e)
	var p := d * r
	p.x *= 1.0 - 0.07 * d.z   # (widest behind the ears, narrower at the forehead)
	if d.y < 0.0 and d.z < 0.0:   # (the back of the head turns under toward the neck)
		p *= 1.0 - 0.3 * minf(-d.y, -d.z)
	return p + BC


static func _braincase(m: Dictionary, sp: Dictionary) -> void:
	var ths := [30.0, 66.0, 102.0, 135.0, 162.0]
	var n := 12
	var rings := []
	var walled := {}
	for i in ths.size():
		var ring := []
		var count := n if i > 0 else n / 2   # (the ring nearest the back of the head is coarse)
		for j in count:
			var p := _brain_pt(deg_to_rad(ths[i]), PI * 0.5 + TAU * j / count, sp)
			if absf(p.x) < 1e-6:
				p.x = 0.0
			if p.y < 0.02 and p.z > WALL:   # its lower front, cut flat: the face's hollows are in front of it
				p.z = WALL
			ring.append(p)
		for j in range(count / 2 + 1, count):   # (its two halves exactly alike: the face is written once and mirrored onto it)
			var q: Vector3 = ring[j]
			ring[count - j] = Vector3(-q.x, q.y, q.z)
		for p: Vector3 in ring:
			if p.y < 0.02 and p.z >= WALL:
				m["dark"][p] = 0.85
				walled[p] = true
		rings.append(ring)
	m["rings"] = rings
	m["dark"][rings[1][n / 2]] = 0.75   # (underneath, where the spine went in: no hole, just its shadow)
	var back := _brain_pt(0.0, 0.0, sp)
	var front := _brain_pt(PI, 0.0, sp)
	var dents := {}
	for dn: Array in sp["dent"]:
		dents[rings[int(dn[0])][int(dn[1])]] = float(dn[2])
	var list := []
	var last := ths.size() - 1
	for k in n / 2:
		var k1 := (k + 1) % (n / 2)
		list.append([back, rings[0][k], rings[0][k1]])
		list.append([rings[0][k], rings[1][2 * k], rings[1][2 * k + 1]])
		list.append([rings[0][k], rings[1][2 * k + 1], rings[0][k1]])
		list.append([rings[0][k1], rings[1][2 * k + 1], rings[1][(2 * k + 2) % n]])
	for j in n:
		var j1 := (j + 1) % n
		for i in range(1, last):
			list.append([rings[i][j], rings[i][j1], rings[i + 1][j1]])
			list.append([rings[i][j], rings[i + 1][j1], rings[i + 1][j]])
		list.append([front, rings[last][j], rings[last][j1]])
	# Where the face grows out of it the braincase is left open: the face's own bone starts from the corners
	# round that opening (see _face), so forehead and brow shade as one piece.
	var open := {front: true, rings[last][9]: true, rings[last][3]: true}
	var g_bone := _group(m)
	var g_hole := _group(m)
	m["g"] = g_bone
	m["g_bone"] = g_bone
	for t: Array in list:
		var hint: Vector3 = (t[0] + t[1] + t[2]) / 3.0 - BC
		# (the cut-flat wall is shut in behind the face, never seen: it is kept for the builder's own tests, not drawn)
		var shut := 0
		var wide := 0.0
		var gone := false
		for i in 3:
			if walled.has(t[i]):
				shut += 1
			if open.has(t[i]):
				gone = true
			wide = maxf(wide, absf(t[i].x))
		for sd: Array in [[9, 10], [3, 2]]:
			if t.has(rings[3][sd[0]]) and t.has(rings[3][sd[1]]) and t.has(rings[4][sd[1]]):
				gone = true
		if gone or (shut == 3 and wide < 0.04):
			for i in 3:
				m["hid"].append(t[i])
			continue
		var at := -1
		for i in 3:
			if dents.has(t[i]):
				at = i
		if at < 0:
			_tri(m, t[0], t[1], t[2], hint)
			continue
		# A hole broken in: the bone stops at a ragged rim part of the way to the broken corner, and inside
		# it a dark hollow goes down to a point.
		var v: Vector3 = t[at]
		var p: Vector3 = t[(at + 1) % 3]
		var q: Vector3 = t[(at + 2) % 3]
		var rp := v.lerp(p, 0.2 + 0.5 * _h(p.x * 91.0 + p.y * 57.0 + p.z * 33.0, 1.0))
		var rq := v.lerp(q, 0.2 + 0.5 * _h(q.x * 91.0 + q.y * 57.0 + q.z * 33.0, 1.0))
		var deep := v + (BC - v).normalized() * float(dents[v])
		_tri(m, p, q, rq, hint)
		_tri(m, p, rq, rp, hint)
		_tri(m, rp, rq, deep, hint, [0.55, 0.55, 1.0], g_hole)


# ---- the face ----

static func _face(m: Dictionary, sp: Dictionary, brain: PackedVector3Array) -> void:
	var fw: float = sp["fw"]
	var bz: float = sp["brow"]
	# Corners of the braincase's own rings round the opening left for the face: three across the forehead,
	# two down the temple, one on the cut-flat wall behind the socket. Then the crest of the brow ridge.
	var rings: Array = m["rings"]
	var p90: Vector3 = rings[4][0]
	var p60: Vector3 = rings[4][11]
	var p30: Vector3 = rings[4][10]
	var q30: Vector3 = rings[3][10]
	var q0: Vector3 = rings[3][9]
	var qm: Vector3 = rings[3][8]
	var b0 := _p(fw, 0, 27, 82.5 + bz)
	var b1 := _p(fw, 18, 28.5, 82 + bz)
	var b2 := _p(fw, 34, 30, 80 + bz)
	var b3 := _p(fw, 48, 25, 72.5 + bz * 0.6)
	# the socket's rim, from its upper inner corner round over the top
	var o1 := _p(fw, 19.5, 19.5, 77 + bz * 0.5)
	var o2 := _p(fw, 45, 18, 75.5 + bz * 0.5)
	var o3 := _p(fw, 51.5, 11.5, 70 + bz * 0.3)
	var o4 := _p(fw, 51.5, -11, 64.5)
	var o5 := _p(fw, 45, -18.5, 66)
	var o6 := _p(fw, 23, -17.5, 72)
	var o7 := _p(fw, 15.5, -11.5, 74)
	var o8 := _p(fw, 14.5, 12, 75)
	var nas := _p(fw, 0, 14, 78)
	# the nose opening's rim, from the tip of the nasal bones down to the little spine under it
	var h1 := _p(fw, 0, -8, 87)
	var h2 := _p(fw, 5.5, -12, 83.5)
	var h3 := _p(fw, 12.5, -31, 77.5)
	var h4 := _p(fw, 9, -41, 79.5)
	var h5 := _p(fw, 0, -36, 85.5)
	# the pillar beside the socket, the cheekbone, and where they go back into the skull
	var l3 := _p(fw, 55.5, 15, 61)
	var l4 := _p(fw, 56.5, 1, 55)
	var z1 := _p(fw, 64, -14, 54)
	var z2 := _p(fw, 65, -29, 50)
	var k5 := _p(1.0, 36, -13, 33)
	var u4 := _p(1.0, 32, -25, 29)
	# the upper jaw: a row under the nose and cheek, and the tooth line
	var u1 := _p(fw, 16, -41, 76.5)
	var u2 := _p(fw, 30, -38, 68)
	var u3 := _p(fw, 45, -36, 60)
	var m0 := _gum(UPPER, fw, -1, YU)
	var m1 := _gum(UPPER, fw, 1, YU)
	var m2 := _gum(UPPER, fw, 2, YU)
	var m3 := _gum(UPPER, fw, 4, YU)
	var m4 := _gum(UPPER, fw, 5, YU)
	var m5 := _gum(UPPER, fw, 6, YU)
	var pc := _p(fw, 0, YU + 10.0, 58)
	for p: Vector3 in [k5, u4]:
		m["dark"][p] = 0.5
		if not _inside(brain, p):
			m["warn"].append("a face edge at %s is not inside the braincase" % str(p * 1000.0))
	m["dark"][pc] = 0.3

	var ahead := Vector3(0, 0, 1)
	var out := Vector3(1, 0, 1)
	var behind := Vector3(1, 0, -1)
	m["g"] = m["g_bone"]
	var from: int = m["t"].size()
	_poly(m, [p90, p60, b1, b0], Vector3(0, 0.3, 1))
	_poly(m, [p30, b2, b1, p60], ahead)   # (fanned from p30: it sits in a dent of this four-sided piece)
	_poly(m, [q30, b3, b2, p30], Vector3(0.5, 0.5, 1))
	_poly(m, [q30, q0, l3, b3], Vector3(1, 0, 0.3))
	_poly(m, [b0, b1, o1, nas], ahead)
	_poly(m, [b1, b2, o2, o1], ahead)
	_poly(m, [b2, b3, o3, o2], ahead)
	_poly(m, [b3, l3, o3], out)
	_poly(m, [o3, l3, l4, o4], out)
	_poly(m, [o4, l4, z1, o5], out)
	_poly(m, [l3, q0, qm, l4], behind)
	_poly(m, [l4, qm, k5, z1], behind)
	_poly(m, [z1, k5, u4, z2], behind)
	_poly(m, [nas, o1, o8], ahead)
	_poly(m, [nas, o8, h2, h1], ahead)
	_poly(m, [o8, o7, h3, h2], ahead)
	_poly(m, [o7, u1, h3], ahead)
	_poly(m, [h3, u1, h4], ahead)
	_poly(m, [o7, o6, u2, u1], ahead)
	_poly(m, [o6, o5, u3, u2], ahead)
	_poly(m, [o5, z1, z2, u3], out)
	_poly(m, [h5, h4, m1, m0], ahead)
	_poly(m, [h4, u1, m2, m1], ahead)
	_poly(m, [u1, u2, m3, m2], Vector3(0.5, 0, 1))
	_poly(m, [u2, u3, m4, m3], Vector3(1, 0, 0.5))
	_poly(m, [u3, u4, m5, m4], Vector3(1, 0, 0))
	_poly(m, [z2, u4, u3], Vector3(0, -1, 0))
	_mirror(m, from)

	# under the upper jaw: the roof of the mouth, and its back
	_group(m)
	from = m["t"].size()
	var row := [m0, m1, m2, m3, m4, m5]
	for i in 5:
		_tri(m, row[i], row[i + 1], pc, Vector3(0, -1, 0))
	_mirror(m, from)
	var m5l := Vector3(-m5.x, m5.y, m5.z)
	var u4l := Vector3(-u4.x, u4.y, u4.z)
	_tri(m, m5, m5l, pc, Vector3(0, -1, 0))
	_poly(m, [m5, u4, u4l, m5l], Vector3(0, 0, -1))

	# the hollows: each a cone from its rim back to a black point
	_group(m)
	from = m["t"].size()
	var rim := [o1, o2, o3, o4, o5, o6, o7, o8]
	var deep := _p(fw, 26, 0, 52)
	var axis := _p(fw, 31, 1, 72)
	for i in 8:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i + 1) % 8]
		_tri(m, a, b, deep, axis - (a + b + deep) / 3.0, [0.5, 0.5, 1.0])
	var nose := [h1, h2, h3, h4, h5]
	var ndeep := _p(fw, 0, -25, 60)
	var naxis := _p(fw, 0, -25, 84)
	for i in 4:
		var a: Vector3 = nose[i]
		var b: Vector3 = nose[i + 1]
		_tri(m, a, b, ndeep, naxis - (a + b + ndeep) / 3.0, [0.5, 0.5, 1.0])
	_mirror(m, from)

	# the cheekbone's bar, back into the skull above the ear
	_group(m)
	from = m["t"].size()
	var s0 := _ring_of(fw, [[64, -12, 49], [64.5, -29, 48], [57, -21, 49]])
	var s1 := _ring_of(fw, [[65.5, -12.5, 22], [66, -26, 22], [61, -19.5, 22]])
	var s2 := _ring_of(1.0, [[48, -11, -8], [45, -23, -8], [42, -17, -8]])
	for p: Vector3 in s2:
		m["dark"][p] = 0.3
		if not _inside(brain, p):
			m["warn"].append("the cheekbone's end at %s is not inside the braincase" % str(p * 1000.0))
	_loft(m, s0, s1)
	_loft(m, s1, s2)
	# its front end closed (meant to be buried in the cheek; on the great skull it stood clear: Dec 9 sweep)
	_tri(m, s0[0], s0[1], s0[2], (s0[0] + s0[1] + s0[2] - s1[0] - s1[1] - s1[2]) / 3.0)
	_mirror(m, from)


# ---- teeth ----

# The bone's edge at the gum, just outside the teeth: after tooth i of `rows` (between it and the next one), or
# at the middle of the jaw for i = -1. y in mm.
static func _gum(rows: Array, fw: float, i: int, y: float, proud := 0.0013) -> Vector3:
	var row: Array = rows[maxi(i, 0)]
	var yaw := deg_to_rad(float(row[2]))
	var n := Vector3(sin(yaw), 0.0, cos(yaw))
	var a := Vector3(cos(yaw), 0.0, -sin(yaw))
	var half := float(row[3]) * 0.0005 * lerpf(1.0, fw, 0.6)
	var p := Vector3(float(row[0]) * fw, y, float(row[1])) * 0.001
	if i < 0:
		var e0 := p - a * half + n * proud
		return Vector3(0.0, e0.y, e0.z)
	var e := p + a * half
	if i + 1 < rows.size():
		var nx: Array = rows[i + 1]
		var yaw2 := deg_to_rad(float(nx[2]))
		var n2 := Vector3(sin(yaw2), 0.0, cos(yaw2))
		var a2 := Vector3(cos(yaw2), 0.0, -sin(yaw2))
		var p2 := Vector3(float(nx[0]) * fw, y, float(nx[1])) * 0.001
		e = (e + p2 - a2 * (float(nx[3]) * 0.0005 * lerpf(1.0, fw, 0.6))) * 0.5
		n = (n + n2).normalized()
	return e + n * proud


# One side of one jaw. up = -1 the upper jaw's (crowns hang down), +1 the lower's. caps = draw the grinding
# tops of the back teeth (not needed where the jaws are shut on each other); inner = and their tongue side
# (only seen with no lower jaw in the way).
static func _teeth(m: Dictionary, sp: Dictionary, rows: Array, side: float, up: float, gone: Array, caps: bool, inner: bool) -> void:
	var fw: float = sp["fw"]
	var seed: float = sp["seed"] + (0.0 if up < 0.0 else 20.0)
	_group(m)
	for idx in rows.size():
		if gone.has(int(side) * (idx + 1)):
			continue
		var row: Array = rows[idx]
		var j1 := _h(idx * 3.0 + side, seed) - 0.5
		var j2 := _h(idx * 5.0 + side * 2.0, seed + 3.0) - 0.5
		var yaw := deg_to_rad(float(row[2]) + j1 * 6.0)
		var n := Vector3(sin(yaw) * side, 0.0, cos(yaw))   # the way its outer face looks
		var a := Vector3(cos(yaw) * side, 0.0, -sin(yaw))  # along the arch, toward the back
		var w := float(row[3]) * 0.001 * lerpf(1.0, fw, 0.6)
		var h := (float(row[4]) + j2 * 1.2) * 0.001
		var t := float(row[5]) * 0.001
		var kind := int(row[6])
		var yc := YU
		if up > 0.0:   # the lower gum line rises toward the back
			yc = lerpf(-79.5, -73.5, clampf((80.5 - float(row[1])) / 34.5, 0.0, 1.0))
		var p0 := Vector3(float(row[0]) * side * fw, yc, float(row[1])) * 0.001 + n * (j1 * 0.0005)
		var yv := Vector3(0.0, up, 0.0)
		var root := p0 - yv * 0.0025 - n * 0.0016   # (in the bone, behind its face: nothing shows through)
		var tip := p0 + yv * h
		var col := ENAMEL.darkened(0.14 * _h(idx * 7.0 + side, seed + 9.0))
		# (Ted, Dec 1: "we need some natural grooves and 'wearing' in at least some of the teeth". Two in three
		# are worn, each by its own amount: ground shorter, an incisor's edge slanted or chipped at a corner, a
		# back tooth's top cupped. The colour's alpha tells the material how worn, for the dentine showing.)
		var worn := clampf((_h(idx * 11.0 + side * 3.0, seed + 5.0) - 0.34) / 0.66, 0.0, 1.0)
		col.a = 1.0 - 0.9 * worn
		tip -= yv * (h * 0.14 * worn)
		if kind <= 1:
			# A front tooth: a narrow neck in the bone, swelling to its full width just past half way, then in
			# to a thin biting edge (a canine's edge is short: a blunt point). Flat-ish behind.
			var wr := w * 0.36
			var wm := w * 0.5
			var wt := w * (0.44 if kind == 0 else 0.2)
			var lean := (0.0002 if up < 0.0 else -0.0009)
			var mid := p0 + yv * (h * (0.58 if kind == 0 else 0.5)) + n * 0.0007
			var lf := root - a * wr
			var rf := root + a * wr
			var lb := lf - n * (t - 0.0016)
			var rb := rf - n * (t - 0.0016)
			var ml := mid - a * wm
			var mr := mid + a * wm
			var tl := tip - a * wt + n * lean - yv * (h * 0.2 * worn * _h(idx * 13.0 + side, seed + 6.0))
			var tr := tip + a * wt + n * lean - yv * (h * 0.2 * worn * _h(idx * 17.0 + side, seed + 7.0))
			var vm := 0.55
			_tt(m, lf, rf, mr, n, 0, 0, vm, col)
			_tt(m, lf, mr, ml, n, 0, vm, vm, col)
			_tt(m, ml, mr, tr, n, vm, vm, 1, col)
			_tt(m, ml, tr, tl, n, vm, 1, 1, col)
			_tt(m, lb, rb, tr, -n, 0, 0, 1, col)
			_tt(m, lb, tr, tl, -n, 0, 1, 1, col)
			_tt(m, lf, lb, ml, -a, 0, 0, vm, col)
			_tt(m, lb, tl, ml, -a, 0, 1, vm, col)
			_tt(m, rf, rb, mr, a, 0, 0, vm, col)
			_tt(m, rb, tr, mr, a, 0, 1, vm, col)
		else:
			# a squat crown: narrower at the gum, its outer corners cut back so a gap shows between neighbours
			var sec := [Vector2(-0.5, -1.0), Vector2(-0.36, 0.0), Vector2(0.36, 0.0), Vector2(0.5, -1.0)]
			var top := []
			var bot := []
			for q: Vector2 in sec:
				top.append(tip + a * (q.x * w) + n * (q.y * t + 0.0004))
				bot.append(root + a * (q.x * w * 0.82) + n * (q.y * t * 0.8))
			var mid := (root + tip) * 0.5 - n * (t * 0.5)
			for i in (4 if inner else 3):
				var i1 := (i + 1) % 4
				var hint: Vector3 = (top[i] + top[i1] + bot[i] + bot[i1]) * 0.25 - mid
				_tt(m, bot[i], bot[i1], top[i1], hint, 0, 0, 1, col)
				_tt(m, bot[i], top[i1], top[i], hint, 0, 1, 1, col)
			if caps:
				var cup: Vector3 = (top[0] + top[1] + top[2] + top[3]) * 0.25 - yv * (0.0005 + 0.0013 * worn)
				for i in 4:
					_tt(m, top[i], top[(i + 1) % 4], cup, yv, 1, 1, 0.86, col)


# ---- the lower jaw ----

static func _jaw(m: Dictionary, sp: Dictionary) -> void:
	var fw: float = sp["fw"]
	var start: int = m["t"].size()
	_group(m)
	# The body, swept from the chin to the angle. A section is: top outer edge, the bulge low on the outside,
	# the bottom's inner edge, top inner edge.
	var secs := [
		_ring_of(fw, [[0, -79.5, 86.6], [0, -103, 87.5], [0, -110, 78], [0, -81, 73]]),
		_ring_of(fw, [[19.5, -79.5, 81], [21, -102, 80], [19, -108, 70], [12, -81, 68]]),
		_ring_of(fw, [[31.5, -73.5, 46], [39, -95, 44], [36, -99, 41], [20, -76, 44]]),
		_ring_of(fw, [[41, -68, 42], [47, -93, 8], [44, -96, 8], [37, -81, 16]]),
	]
	for s: Array in secs:
		m["dark"][s[2]] = 0.25
		m["dark"][s[3]] = 0.2
	for i in 3:
		_loft(m, secs[i], secs[i + 1])
	# the plate that goes up to the hinge, three-sided (its top is up under the cheekbone)
	var foot := [secs[3][0], secs[3][1], secs[3][3]]
	var head := _ring_of(fw, [[46, -29, 35], [50, -22, -12], [42, -25, 10]])
	_loft(m, foot, head)
	# its top closed (it was left open under the cheekbone: Dec 9 sweep)
	_tri(m, head[0], head[1], head[2], (head[0] + head[1] + head[2] - foot[0] - foot[1] - foot[2]) / 3.0)
	# ...and the rest of the body's end beside the plate's foot (the jaw's angle, left open)
	_tri(m, secs[3][1], secs[3][2], secs[3][3], (secs[3][1] + secs[3][2] + secs[3][3]) / 3.0 - (secs[2][1] + secs[2][2] + secs[2][3]) / 3.0)
	_mirror(m, start)
	for side: float in [1.0, -1.0]:
		_teeth(m, sp, LOWER, side, 1.0, sp["gone_low"], float(sp["gape"]) >= 1.0, false)
	var gape := deg_to_rad(float(sp["gape"]))
	if gape > 0.0:
		var turn := Basis(Vector3.RIGHT, gape)
		var tris: Array = m["t"]
		for i in range(start, tris.size()):
			var t: Array = tris[i]
			for q: int in [2, 3, 4]:
				t[q] = HINGE + turn * (t[q] - HINGE)
			t[5] = turn * t[5]
