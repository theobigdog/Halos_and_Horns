# The Oddest Cadet's wings, the angel (cadet_angel.gd): a keyboard fanned out like feathers. Long ivory keys are the flight
# feathers, as wide at the tip as at the middle, thick, with a darker front lip; the shorter black keys lie over them on both
# faces, in twos and threes, as the coverts; along the leading edge a graphite and walnut arm with knobs, a row of sixteen
# step lights running outward, big round caps over the joints and short patch cables coming out from under them.
# In span sections ("Arm" > "Forearm" > "Hand") for wing_motion.gd, the structure of the Disco Angel's.
#
# Now and then a run is played along a wing: a key dips a little and lights from inside, over half a second in and a good second
# out, then the next one. The colors are cadet_look.gd's.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const L = preload("res://scripts/tall/cadet_look.gd")

const WING_ROOT := Vector3(0.1, 1.715, -0.17)
const WING_SCALE := 1.34
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.43, 0.61)
const G_HAND := Vector2(0.65, 0.62)
const T_WRIST := 2.0 / 3.0

const INNER := 7               # ivory keys on the arm and forearm...
const OUTER := 9               # ...and on the hand
const BLACK_AFTER := [0, 1, 3, 4, 5]   # which of every seven ivory keys have a black one after them
const KEY_W := 0.037           # an ivory key's half width, its half thickness at the tip
const KEY_T := 0.0085
const ROLL := 0.26             # each key turned about its length, so its edge lies over the next one's

# What a part is made of (COLOR.a, in tenths)
enum { IVORY, BLACK, WALNUT, PANEL, CAP, METAL, KNOB, LAMP, CABLE }

static var _cache := {}


static func material() -> ShaderMaterial:
	var p := {}
	for k: String in ["suit", "suit_shade", "panel", "panel_hi", "wood", "wood_dark", "metal", "metal_dark", "light", "light2", "light3", "knob"]:
		p[k + "_col"] = C.c3(L.VARIANTS["angel"][k])
	return K.material("cadet_angel_wing", "shader_type spatial;\nrender_mode diffuse_burley;\n" + C.LIB + L.WAVE + WING, p)


static func materials() -> Array:
	return [material()]


static func wings() -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes := _wing_meshes(side)
		var joints := [Vector3.ZERO, _pt(G_ELBOW, 0.0, side), _pt(G_WRIST, 0.0, side)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Cadet_Keys"
			mi.mesh = meshes[k]
			mi.material_override = material()
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


# ---------------- the wing's plan (a plane: x out from the back, y up; z its depth, + toward his front) ----------------

# A point of the plan in the wing node's space, the wing swept back a little toward its tip.
static func _pt(q: Vector2, z: float, side: float) -> Vector3:
	var out := absf(q.x)
	return Vector3(q.x * side, q.y, z - 0.12 * out * out - 0.04 * maxf(-q.y, 0.0) * out) * WING_SCALE


# The leading edge at t (0 the shoulder, 1/3 the elbow, 2/3 the wrist, 1 the hand's tip): one smooth curve.
static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, G_ELBOW, G_WRIST, G_HAND]
	var f := clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(f), 2)
	var s := f - i
	var p0: Vector2 = pts[i - 1] if i > 0 else (pts[0] as Vector2) * 2.0 - pts[1]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[i + 1]
	var p3: Vector2 = pts[i + 2] if i + 2 < 4 else (pts[3] as Vector2) * 2.0 - pts[2]
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


static func _along(t: float) -> Vector2:
	return (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()


# Across the wing at t: square to the leading edge, toward the trailing edge.
static func _across(t: float) -> Vector2:
	var tg := _along(t)
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


# The ivory keys, from his back outward: [t of the root, direction, length, half width at the root]. On the arm they hang side
# by side; on the hand they fan out, narrow where they start under the arm.
static func _plan() -> Array:
	var out := []
	for i in INNER:
		var f := float(i) / (INNER - 1)
		out.append([lerpf(0.1, 0.632, f), lerpf(-1.46, -1.36, f), lerpf(0.42, 0.555, smoothstep(0.0, 1.0, f)), KEY_W * 0.96])
	for i in OUTER:
		var s := float(i) / (OUTER - 1)
		out.append([lerpf(0.69, 0.985, s), lerpf(-1.15, -0.27, s), lerpf(0.585, 0.745, sin(s * PI * 0.62)) - 0.05 * pow(s, 4.0), KEY_W * 0.42])
	return out


# ---------------- the meshes ----------------

static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := []
	for k in 3:
		var bg = K.Bag.new()
		bg.use(["chest"])
		bags.append(bg)
	var plan := _plan()
	for j in plan.size():
		_ivory(bags[_sec(plan[j][0])], side, plan[j], j)
	for j in plan.size() - 1:
		if j % 7 in BLACK_AFTER:
			for face: float in [1.0, -1.0]:
				_black(bags[_sec((float(plan[j][0]) + float(plan[j + 1][0])) * 0.5)], side, plan[j], plan[j + 1], j, face)
	_arm(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# Rings of points joined up, every point with its own UVs. closed: the last point joins the first; cap: the last ring filled in.
# outs: which way each quad faces, where that isn't simply away from the middle; crisp: the cap meets the sides in an edge.
static func _loft(b, rings: Array, uvs: Array, uv2s: Array, closed := true, cap := false, outs := [], crisp := false) -> void:
	b.group()
	var n: int = rings[0].size()
	var ids := []
	var mids := []
	for i in rings.size():
		var row := []
		var c := Vector3.ZERO
		for j in n:
			row.append(b.add(rings[i][j], uvs[i][j], uv2s[i][j]))
			c += (rings[i][j] as Vector3) / n
		ids.append(row)
		mids.append(c)
	for i in rings.size() - 1:
		var m: Vector3 = ((mids[i] as Vector3) + (mids[i + 1] as Vector3)) * 0.5
		for j in (n if closed else n - 1):
			var j2 := (j + 1) % n
			var o: Vector3 = outs[i][j] if not outs.is_empty() else ((rings[i][j] as Vector3) + rings[i][j2] + rings[i + 1][j] + rings[i + 1][j2]) * 0.25 - m
			b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
			b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)
	if cap:
		var e := rings.size() - 1
		var uv := Vector2.ZERO
		var uv2 := Vector2.ZERO
		for j in n:
			uv += (uvs[e][j] as Vector2) / n
			uv2 += (uv2s[e][j] as Vector2) / n
		var last: Array = ids[e]
		if crisp:
			b.group()
			last = []
			for j in n:
				last.append(b.add(rings[e][j], uvs[e][j], uv2s[e][j]))
		var m: int = b.add(mids[e], uv, uv2)
		for j in (n if closed else n - 1):
			b.tri(m, last[j], last[(j + 1) % n], (mids[e] as Vector3) - (mids[0] as Vector3))


# A key's middle line at u (0 root .. 1 tip): [the point in the plan, its depth]. It bends a little on the way, in the wing's
# plane and forward out of it, so it is no plank.
static func _line(p: Array, u: float) -> Array:
	var dir := Vector2.from_angle(p[1])
	var len: float = p[2]
	var hand := smoothstep(0.6, 0.75, float(p[0]))
	return [_edge(p[0]) + _across(p[0]) * 0.02 + dir * len * u + dir.orthogonal() * len * lerpf(0.012, 0.05, hand) * u * u,
			lerpf(0.06, 0.075, hand) * len * pow(u, 1.6) - 0.004]


# One ivory key: a long bar, its edges and corners rounded. UV: across (-1..1), along (0 root .. 1 tip). UV2: how far from its
# front end (as built), and which face (1 his front, -1 his back). COLOR: its number, its half width.
static func _ivory(b, side: float, p: Array, num: int) -> void:
	b.paint(Color(num / 63.0, KEY_W * WING_SCALE * 10.0, 0.0, IVORY / 10.0), 0.0)
	var len: float = p[2]
	var perp := Vector2.from_angle(p[1]).orthogonal()
	perp = perp if perp.dot(Vector2(1, 0.4)) > 0.0 else -perp         # (toward the wing's tip)
	var rad := KEY_W * 0.42                                          # its corners, seen from above
	var rings := []
	var uvs := []
	var uv2s := []
	for st: Array in [[0.0, 0], [0.25, 0], [0.5, 0], [0.76, 0], [1.0, rad], [1.0, rad * 0.5], [1.0, rad * 0.16], [1.0, 0.0]]:
		var u: float = float(st[0]) - (float(st[1]) / len if st[0] == 1.0 else 0.0)
		var end: float = (1.0 - u) * len
		var inset := rad - sqrt(maxf(rad * rad - pow(maxf(rad - end, 0.0), 2.0), 0.0))
		var hw := lerpf(p[3], KEY_W, smoothstep(0.0, 0.5, u)) - inset
		var ht := lerpf(0.0062, KEY_T, smoothstep(0.1, 0.7, u)) * (0.62 if end < 0.001 else 1.0)
		var bv := ht * 0.62
		var c := _line(p, u)
		var ring := []
		var uv := []
		var uv2 := []
		for q: Array in [[-1, 0, 1, 1], [0, 0, 1, 1], [1, 0, 1, 1], [1, 1, 1, 0], [1, 1, -1, 0], [1, 0, -1, 1], [0, 0, -1, 1], [-1, 0, -1, 1], [-1, 1, -1, 0], [-1, 1, 1, 0]]:
			var x: float = float(q[0]) * (hw if q[1] == 1 else hw - bv)
			var y: float = float(q[2]) * (ht if q[3] == 1 else ht - bv) * (1.12 if q[0] == 0 else 1.0)
			ring.append(_pt((c[0] as Vector2) + perp * (x * cos(ROLL) - y * sin(ROLL)), float(c[1]) + x * sin(ROLL) + y * cos(ROLL), side))
			uv.append(Vector2(x / maxf(hw, 1e-4), u))
			uv2.append(Vector2(end * WING_SCALE, clampf(y / ht, -1.0, 1.0)))
		rings.append(ring)
		uvs.append(uv)
		uv2s.append(uv2)
	_loft(b, rings, uvs, uv2s, true, true)


# One black key over the seam between two ivory ones, standing on that face of the wing: narrower on top than below, its front
# end sloped down. (The ivory ones lie like shingles, so there is a step under it: it stands mostly on the higher one, and
# its side reaches down to the lower.) UV and COLOR as the ivory's, UV2.y how high (0 at the ivory .. 1 its top).
static func _black(b, side: float, p: Array, q: Array, num: int, face: float) -> void:
	b.paint(Color(num / 63.0, KEY_W * 0.6 * WING_SCALE * 10.0, 0.5 + 0.5 * face, BLACK / 10.0), 0.0)
	var frac := 0.56 if face < 0.0 else 0.53
	var len := (float(p[2]) + float(q[2])) * 0.5 * frac
	var perp := Vector2.from_angle((float(p[1]) + float(q[1])) * 0.5).orthogonal()
	perp = perp if perp.dot(Vector2(1, 0.4)) > 0.0 else -perp
	var hw1 := KEY_W * 0.58
	var h1 := 0.0235
	var low := -0.016
	var rings := []
	var uvs := []
	var uv2s := []
	# [distance from its front end, how high, how wide there]
	for st: Array in [[len, 0.1, 0.0], [len * 0.7, 0.9, 0.0], [len * 0.4, 1.0, 0.0], [0.036, 1.0, 0.0], [0.013, 0.82, 0.0], [0.0025, 0.5, 0.04], [0.0, 0.3, 0.14]]:
		var end: float = st[0]
		var u := (1.0 - end / len) * frac
		var a := _line(p, u)
		var c := _line(q, u)
		var mid := ((a[0] as Vector2) + (c[0] as Vector2)) * 0.5 - perp * face * 0.009 * smoothstep(0.0, 0.2, u)
		var gap := (a[0] as Vector2).distance_to(c[0])
		var hw := minf(hw1, gap * 0.42) * (1.0 - float(st[2]))
		var z0 := (float(a[1]) + float(c[1])) * 0.5 + face * 0.0125
		var h: float = h1 * float(st[1])
		var ring := []
		var uv := []
		var uv2 := []
		for s: Vector2 in [Vector2(-1.0, 0.0), Vector2(-0.88, 0.84), Vector2(-0.64, 1.0), Vector2(0.64, 1.0), Vector2(0.88, 0.84), Vector2(1.0, 0.0)]:
			ring.append(_pt(mid + perp * s.x * hw, z0 + face * (h * s.y if s.y > 0.0 else low * clampf(end / 0.03, 0.6, 1.0)), side))
			uv.append(Vector2(s.x, u / frac))
			uv2.append(Vector2(end * WING_SCALE, s.y))
		rings.append(ring)
		uvs.append(uv)
		uv2s.append(uv2)
	_loft(b, rings, uvs, uv2s, false, true)


# ---------------- the arm ----------------

static func _depth(t: float) -> float:          # its half depth
	return lerpf(0.035, 0.0215, smoothstep(0.3, 1.0, t))


static func _reach(t: float) -> float:          # how far behind the leading edge its panel runs
	return lerpf(0.062, 0.041, smoothstep(0.35, 1.0, t))


# The step lights: [first t, last t, how many] on each section.
const LAMPS := [[0.085, 0.265, 5], [0.41, 0.59, 5], [0.735, 0.93, 6]]
const LAMP_D := 0.0215         # their row, behind the leading edge


static func _arm(bags: Array, side: float) -> void:
	var first := 0
	for k in 3:
		var b = bags[k]
		var t0 := k / 3.0 if k > 0 else 0.03
		var t1 := (k + 1) / 3.0 - (0.02 if k == 2 else 0.0)
		var row: Array = LAMPS[k]
		var step: float = (float(row[1]) - float(row[0])) / (int(row[2]) - 1)
		# the walnut along the front, rounded over; then the graphite panel behind it, its two faces flat
		for part in 2:
			var rings := []
			var uvs := []
			var uv2s := []
			for i in 6:
				var t := lerpf(t0, t1, i / 5.0)
				var e := _edge(t)
				var dn := _across(t)
				var hz := _depth(t)
				var r := _reach(t)
				var sec := []
				if part == 0:
					for s: Vector2 in [Vector2(0.012, 0.9), Vector2(-0.002, 0.9), Vector2(-0.0115, 0.66), Vector2(-0.017, 0.24), Vector2(-0.017, -0.24), Vector2(-0.0115, -0.66), Vector2(-0.002, -0.9), Vector2(0.012, -0.9)]:
						sec.append(Vector2(s.x * lerpf(1.0, 0.75, smoothstep(0.5, 1.0, t)), s.y * hz))
				else:
					for s: Vector2 in [Vector2(0.007, 0.92), Vector2(0.0095, 1.0), Vector2(r - 0.008, 1.0), Vector2(r, 0.76), Vector2(r, -0.76), Vector2(r - 0.008, -1.0), Vector2(0.0095, -1.0), Vector2(0.007, -0.92)]:
						sec.append(Vector2(s.x, s.y * hz))
				var ring := []
				var uv := []
				var uv2 := []
				for s: Vector2 in sec:
					ring.append(_pt(e + dn * s.x, s.y, side))
					uv.append(Vector2(s.x, s.y) * WING_SCALE)
					uv2.append(Vector2(first + (t - float(row[0])) / step, t))
				rings.append(ring)
				uvs.append(uv)
				uv2s.append(uv2)
			b.paint(Color(0, 0, r_unit(t0), (WALNUT if part == 0 else PANEL) / 10.0), 0.0)
			_loft(b, rings, uvs, uv2s, part == 1)
		for i in int(row[2]):
			for face: float in [1.0, -1.0]:
				_lamp(b, side, float(row[0]) + step * i, face, first + i)
		first += int(row[2])
	for face: float in [1.0, -1.0]:
		for e: Array in [[0, 0.108, 0.4], [0, 0.1975, -0.9], [1, 0.4775, 1.3], [1, 0.5675, -0.3]]:
			_knob(bags[e[0]], side, e[1], face, e[2])
		# the cables: out from under a joint's cap, over the keys' roots and into a jack of the section beside it
		for e: Array in [[0, 1.0 / 3.0, 0.265, 1], [1, 1.0 / 3.0, 0.425, 0], [1, T_WRIST, 0.605, 2], [2, T_WRIST, 0.755, 0 if face > 0.0 else 1]]:
			_cable(bags[e[0]], side, e[1], e[2], face, e[3])
	_cap(bags[0], side, 0.034, 0.033)
	_cap(bags[1], side, 1.0 / 3.0, 0.05)
	_cap(bags[2], side, T_WRIST, 0.046)
	_tip(bags[2], side)


static func r_unit(t: float) -> float:
	return fposmod(t * 7.31 + 0.2, 1.0)


# Something turned, standing on the wing square to its plane at plan point q: prof rows of [radius, depth]. UV: the point across
# it in the part's radius `big`; UV2.x its distance from the middle, the same.
static func _turned(b, side: float, q: Vector2, big: float, prof: Array, sides: int, cap := true, crisp := false) -> void:
	var rings := []
	var uvs := []
	var uv2s := []
	var outs := []
	for i in prof.size():
		var r: Array = prof[i]
		var ring := []
		var o := []
		var uv := []
		var uv2 := []
		for j in sides:
			var d := Vector2.from_angle(TAU * j / sides)
			ring.append(_pt(q + d * float(r[0]), r[1], side))
			uv.append(d * float(r[0]) / big)
			uv2.append(Vector2(float(r[0]) / big, 0.0))
			if i < prof.size() - 1:
				var up := signf(float(prof[-1][1]) + float(prof[0][1]))
				var rise := (float(prof[i + 1][1]) - float(r[1])) * up
				o.append(Vector3(d.x * side, d.y, 0.0) * rise + Vector3(0, 0, up) * (float(r[0]) - float(prof[i + 1][0])))
		rings.append(ring)
		uvs.append(uv)
		uv2s.append(uv2)
		outs.append(o)
	_loft(b, rings, uvs, uv2s, true, cap, outs, crisp)


# The round cap over a joint, on both faces: a metal rim, a groove, a graphite middle with a pointer like a big knob's.
static func _cap(b, side: float, t: float, r: float) -> void:
	var q := _edge(t) + _across(t) * 0.02
	var z := _depth(t) + 0.004
	for face: float in [1.0, -1.0]:
		b.paint(Color(0, 0, r_unit(t + face), CAP / 10.0), 0.0)
		for part: Array in [[[r, 0.0], [r, z - 0.002], [r * 0.94, z + 0.002]], [[r * 0.94, z + 0.002], [r * 0.745, z + 0.002], [r * 0.7, z - 0.002]],
				[[r * 0.69, z - 0.002], [r * 0.665, z + 0.0075], [r * 0.6, z + 0.0105]]]:
			_turned(b, side, q, r, part.map(func(p: Array) -> Array: return [p[0], float(p[1]) * face]), 15, part[2][1] > z + 0.01)


# The metal end of the hand.
static func _tip(b, side: float) -> void:
	b.paint(Color(0, 0, 0.4, METAL / 10.0), 0.0)
	var rings := []
	var uvs := []
	var uv2s := []
	var tg := _along(0.985)
	var e := _edge(0.955)
	var dn := _across(0.985)
	for st: Array in [[0.0, 1.0], [0.003, 1.1], [0.022, 1.1], [0.031, 0.86], [0.036, 0.5]]:
		var ring := []
		var uv := []
		var uv2 := []
		for j in 10:
			var a := TAU * j / 10
			var s := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.7) * 0.0275, signf(sin(a)) * pow(absf(sin(a)), 0.7) * 0.0225) * float(st[1])
			ring.append(_pt(e + tg * float(st[0]) + dn * (0.0125 + s.x), s.y, side))
			uv.append(Vector2(float(j) / 10, float(st[0]) / 0.036))
			uv2.append(Vector2(0.9, 0.0))
		rings.append(ring)
		uvs.append(uv)
		uv2s.append(uv2)
	_loft(b, rings, uvs, uv2s, true, true)


static func _knob(b, side: float, t: float, face: float, turn: float) -> void:
	var q := _edge(t) + _across(t) * (_reach(t) - 0.0185)
	var z := _depth(t)
	b.paint(Color(0, 0, turn / TAU + 0.5, KNOB / 10.0), 0.0)
	_turned(b, side, q, 0.0165, [[0.0165, (z - 0.001) * face], [0.0156, (z + 0.0042) * face], [0.0112, (z + 0.0054) * face], [0.0102, (z + 0.0145) * face]], 10, true, true)


static func _lamp(b, side: float, t: float, face: float, num: int) -> void:
	var z := _depth(t)
	b.paint(Color(num / 63.0, 0, 0, LAMP / 10.0), 0.0)
	_turned(b, side, _edge(t) + _across(t) * LAMP_D, 0.0072, [[0.0072, (z - 0.0005) * face], [0.0048, (z + 0.0034) * face]], 7)


# A patch cable from under the cap at t_cap to a plug standing in the panel at t. tint: 0 amber, 1 cyan, 2 pink.
static func _cable(b, side: float, t_cap: float, t: float, face: float, tint: int) -> void:
	var a := _edge(t_cap) + _across(t_cap) * 0.02
	var j := _edge(t) + _across(t) * (_reach(t) - 0.017)
	var z := _depth(t)
	var out := (_across(t_cap) + (j - a).normalized() * 0.35).normalized()
	var mid := (a + j) * 0.5
	var pts := []
	for q: Array in [[a + out * 0.04, z * 0.86], [a + out * 0.07, z * 1.2], [mid + out * 0.068, z + 0.02], [j + out * 0.03, z + 0.036], [j + out * 0.004, z + 0.036], [j, z + 0.022]]:
		pts.append(_pt(q[0], float(q[1]) * face, side))
	b.paint(Color(0, 0, tint / 2.0, CABLE / 10.0), 0.0)
	var path: Array = K.spline(pts, 11)
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	var rings := []
	var uvs := []
	var uv2s := []
	for i in path.size():
		var ring := []
		var uv := []
		var uv2 := []
		for k in 5:
			var w := TAU * k / 5
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(w) + (fr[i][1] as Vector3) * sin(w)) * 0.0062)
			uv.append(Vector2(k / 5.0, i / 11.0))
			uv2.append(Vector2.ZERO)
		rings.append(ring)
		uvs.append(uv)
		uv2s.append(uv2)
	_loft(b, rings, uvs, uv2s)
	b.paint(Color(0, 0, 0.3, METAL / 10.0), 0.0)
	_turned(b, side, j, 0.0092, [[0.0092, (z - 0.001) * face], [0.0074, (z + 0.0042) * face], [0.006, (z + 0.022) * face], [0.004, (z + 0.0245) * face]], 7)


# ---------------- the shader ----------------

const WING := """
uniform vec3 suit_col; uniform vec3 suit_shade_col; uniform vec3 panel_col; uniform vec3 panel_hi_col; uniform vec3 wood_col; uniform vec3 wood_dark_col;
uniform vec3 metal_col; uniform vec3 metal_dark_col; uniform vec3 light_col; uniform vec3 light2_col; uniform vec3 light3_col; uniform vec3 knob_col;
varying flat float kind;
varying flat float num;
varying flat vec2 own;      // (a key's half width; a free number)
varying flat float lit;     // how far a key is lit from inside
varying flat vec3 tone;     // ...in which color
varying vec3 rp;

// a run along the wing's 16 keys every 18 s, outward and then back, the two wings half a run apart: one key at a time
float played(float key, float t) {
	float run = floor(t / 18.0);
	float at = mod(t, 18.0) - 0.8 * (mod(run, 2.0) < 0.5 ? key : 15.0 - key) - 0.6;
	return smoothstep(0.0, 0.55, at) * (1.0 - smoothstep(0.55, 1.8, at));
}

void vertex() {
	kind = floor(COLOR.a * 10.0 + 0.5);
	num = floor(COLOR.r * 63.0 + 0.5);
	own = vec2(COLOR.g * 0.1, COLOR.b);
	rp = VERTEX;
	lit = 0.0;
	tone = light_col;
	if (kind < 0.5) {
		float t = TIME + (VERTEX.x > 0.0 ? 9.0 : 0.0);
		lit = played(num, t);
		float run = mod(floor(t / 18.0), 4.0);
		tone = run < 0.5 || (run > 1.5 && run < 2.5) ? light_col : (run < 1.5 ? light2_col : light3_col);
		VERTEX.z += 0.013 * lit * UV.y * UV.y;       // (the key goes down under the finger)
	}
}

void fragment() {
	vec3 n = NORMAL;
	vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
	float sky = smoothstep(-0.2, 0.9, r.y);
	float face = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 c = suit_col;
	vec3 e = vec3(0.0);
	float rough = 0.6;
	float met = 0.0;
	float px = max(length(fwidth(rp)), 1e-5);            // a pixel, in meters
	float fine = 1.0 - smoothstep(0.002, 0.006, px);       // small lines go before they are thinner than a pixel
	float far = smoothstep(0.012, 0.034, px);              // where a key is a pixel or two wide: its shaded sides calm down
	float grain = (n3(rp * vec3(90.0, 90.0, 90.0)) - 0.5) * fine;

	if (kind < 0.5) {
		// ivory: satin, a shade warmer toward its edges and its front end
		float x = UV.x;
		float end = UV2.x;
		float f = UV2.y;
		float edge = (1.0 - abs(x)) * own.x;
		c = mix(knob_col, suit_col, 0.35 + 0.3 * fract(num * 0.618));
		c *= 0.93 + 0.09 * sky;
		c = mix(c, c * vec3(1.0, 0.93, 0.8), 0.35 * smoothstep(0.012, 0.0, edge) + 0.25 * smoothstep(0.1, 0.0, end));
		float flank = 1.0 - smoothstep(0.55, 0.9, abs(f));    // its sides and its front end
		c = mix(c, mix(suit_shade_col, suit_col, 0.25) * vec3(1.0, 0.94, 0.84), 0.75 * flank * (1.0 - 0.7 * far));
		// the top is a plate of its own: a seam all round just under it, and across it where the front lip begins
		float lip = abs(end - 0.034);
		float w = max(0.0011, px * 0.7);
		c *= 1.0 - 0.4 * (1.0 - smoothstep(w * 0.6, w * 1.5, lip)) * fine * step(0.6, abs(f));
		c *= 1.0 - 0.1 * smoothstep(0.034, 0.03, end) * step(0.6, abs(f));
		// the shade of the key lying over its edge, of the black keys and of the arm
		float under = f > 0.0 ? x : -x;
		c *= 1.0 - 0.45 * (1.0 - 0.75 * far) * smoothstep(-0.35, -1.0, under) * smoothstep(1.0, 0.7, UV.y);
		c *= mix(0.55, 1.0, smoothstep(0.08, 0.62, UV.y));
		c *= 1.0 + 0.03 * grain;
		// played: lit from inside, most toward its front, its rim brightest
		float in_l = lit * smoothstep(0.05, 0.75, UV.y);
		c = mix(c, mix(tone, vec3(1.0), 0.18), 0.72 * in_l);
		e = lin(tone) * in_l * (0.34 + 0.22 * smoothstep(0.02, 0.0, edge) + 0.2 * smoothstep(0.12, 0.0, end));
		rough = 0.5;
	} else if (kind < 1.5) {
		// black: graphite, its rounded top catching the sky
		float h = UV2.y;
		c = mix(panel_col * 0.8, panel_col * 1.2, smoothstep(0.2, 1.0, h));
		c = mix(c, panel_hi_col * 1.35, 0.55 * pow(sky, 1.6) * smoothstep(0.3, 0.9, h));
		c = mix(c, panel_hi_col * 1.5, 0.4 * (1.0 - far) * smoothstep(0.5, 0.75, abs(UV.x)) * smoothstep(0.95, 0.7, abs(UV.x)) * smoothstep(0.6, 0.95, h));
		c *= mix(0.6, 1.0, smoothstep(0.0, 0.3, UV.y));
		c *= vec3(1.0, 0.97, 0.92) * (1.0 + 0.08 * grain);
		rough = 0.5;
	} else if (kind < 2.5) {
		// walnut: long grain, a coat of oil
		float s = UV2.y * 1.45;
		float g = n3(vec3(s * 9.0, UV * 160.0 + 3.0)) * 0.6 + n3(vec3(s * 30.0, UV * 420.0)) * 0.4 * fine;
		c = mix(wood_dark_col, wood_col, smoothstep(0.2, 0.7, g));
		c = mix(c, wood_col * 1.35, 0.35 * smoothstep(0.55, 0.85, n3(vec3(s * 4.0, UV * 70.0))));
		c *= 0.86 + 0.35 * pow(sky, 1.5);
		rough = 0.5;
	} else if (kind < 3.5) {
		// the panel: graphite, a brushed metal line where it meets the walnut, a bezel round every step light
		float d = UV.x;
		c = mix(panel_col, panel_hi_col, 0.22 + 0.35 * sky);
		c *= vec3(1.0, 0.97, 0.92) * (1.0 + 0.12 * grain);
		float line = 1.0 - smoothstep(0.0145 - px * 0.6, 0.0145 + px * 0.6, d);
		c = mix(c, metal(metal_dark_col * 0.8, metal_col * 0.8, vec3(0.93), r), line);
		c *= 1.0 - 0.3 * smoothstep(0.004, 0.0, abs(d - 0.0165)) * (1.0 - line);
		float li = UV2.x;
		float i = clamp(floor(li + 0.5), 0.0, 15.0);
		float flat_face = smoothstep(0.0, 0.002, abs(UV.y) - 0.024);
		vec2 q = vec2((li - i) * 0.066, d - 0.0288);
		float dist = length(q);
		c *= 1.0 - 0.45 * smoothstep(0.0125 + px, 0.0115, dist) * fine;
		e = lin(light_col) * cad_step(i, 16.0, TIME) * 0.22 * exp(-dist * dist * 2600.0) * flat_face;
		rough = 0.55;
	} else if (kind < 4.5) {
		// a joint's cap: turned metal rim, dark groove, graphite middle with a pointer
		float rad = UV2.x;
		float turn = 0.5 + 0.5 * sin(rad * 150.0);
		vec3 m = metal(metal_dark_col * 0.7, metal_col * 0.76, vec3(0.92), r);
		m *= 1.0 - 0.1 * turn * fine;
		vec3 g = mix(panel_col, panel_hi_col, 0.3 + 0.55 * sky);
		float a = own.y * 6.2831853;
		vec2 q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * UV;
		float pw = px / 0.065;
		float point = (1.0 - smoothstep(0.045 - pw, 0.045 + pw, abs(q.x))) * smoothstep(0.12 - pw, 0.12 + pw, q.y);
		g = mix(g, knob_col, point * 0.95 * (1.0 - far));
		float in_g = 1.0 - smoothstep(0.7 - pw, 0.7 + pw, rad);
		c = mix(m, g, in_g);
		c *= 1.0 - 0.6 * smoothstep(0.05, 0.0, abs(rad - 0.715));
		met = 0.2 * (1.0 - in_g);
		rough = 0.5;
	} else if (kind < 5.5) {
		c = metal(metal_dark_col * 0.7, metal_col * 0.76, vec3(0.92), r);
		met = 0.2;
		rough = 0.5;
	} else if (kind < 6.5) {
		// a knob: ivory on a graphite skirt, one dark line for a pointer
		float rad = UV2.x;
		float pw = px / 0.022;
		c = knob_col * vec3(1.0, 0.97, 0.9) * (0.88 + 0.1 * sky);
		c = mix(c, mix(panel_col * 0.8, panel_hi_col, 0.6 * sky), smoothstep(0.71 - pw, 0.71 + pw, rad));
		float a = own.y * 6.2831853;
		vec2 q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * UV;
		c = mix(c, panel_col, (1.0 - smoothstep(0.09 - pw, 0.09 + pw, abs(q.x))) * step(0.0, q.y) * step(rad, 0.62) * fine);
		rough = 0.55;
	} else if (kind < 7.5) {
		// a step light: a small lens, barely lit until the row reaches it
		float on = cad_step(num, 16.0, TIME);
		float mid = pow(face, 1.5);
		c = mix(light_col * vec3(0.5, 0.42, 0.34) + 0.25 * smoothstep(0.55, 0.9, sky), mix(light_col, vec3(1.0, 0.95, 0.8), 0.6 * mid), on);
		c = mix(c, panel_col, 0.7 * far * (1.0 - on));
		e = lin(light_col) * (0.14 * (1.0 - far) + 0.78 * on) * (0.55 + 0.45 * mid);
		rough = 0.45;
	} else {
		// a patch cable: a colored jacket with a light traveling slowly inside it
		vec3 t = own.y < 0.25 ? light_col : (own.y < 0.75 ? light2_col : light3_col);
		float w = 0.5 + 0.5 * sin(UV.y * 5.0 - TIME * 1.2566371 + own.y * 4.0);
		c = t * (0.62 + 0.3 * sky);
		c = mix(c, vec3(1.0), 0.18 * face * w);
		e = lin(t) * (0.12 + 0.24 * w) * (0.5 + 0.5 * face);
		rough = 0.5;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	EMISSION = e;
	METALLIC = met;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
"""
