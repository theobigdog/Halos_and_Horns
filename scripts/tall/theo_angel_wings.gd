# The Master Crafter's wings (theo_angel.gd): long emerald feathers fanned from up-and-out round to down, two shorter layers over
# them, small bright ones up the arm; red circuit lines run out along the feathers from a branching line on the arm, each to a round
# glowing node. Laid out flat (x out, y up from the floor, model space), then bent back a little.
# One mesh and one shader a side (theo_angel_mat.gd WING), jointed by wing_motion.gd: every feather is an island of the mesh and turns
# with the joint its root is on. The light on a feather is tied to it by an empty triangle, so the two are one island and move as one;
# the line up the arm is cut into short lengths, each its own island, with nodes over the joins.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/theo_angel_mat.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

const Z := -0.175
const ROOT := Vector3(0.1, 1.72, Z)
# the long feathers' tips, from the top one round to the lowest
const TIPS := [Vector2(0.76, 2.7), Vector2(0.9, 2.735), Vector2(1.0, 2.655), Vector2(1.065, 2.53), Vector2(1.09, 2.385), Vector2(1.075, 2.235),
		Vector2(1.035, 2.1), Vector2(0.975, 1.975), Vector2(0.905, 1.86), Vector2(0.825, 1.755), Vector2(0.735, 1.66), Vector2(0.635, 1.575), Vector2(0.53, 1.51)]
const ROOTS := [Vector2(0.42, 2.2), Vector2(0.43, 2.16), Vector2(0.425, 2.11), Vector2(0.405, 2.05), Vector2(0.375, 1.99), Vector2(0.34, 1.93), Vector2(0.3, 1.87), Vector2(0.255, 1.8)]
const ARM := [Vector2(0.1, 1.7), Vector2(0.17, 1.84), Vector2(0.25, 1.98), Vector2(0.335, 2.12), Vector2(0.42, 2.25), Vector2(0.49, 2.35)]
# where along a feather its rows are: close together where its outline turns (the shoulder of the vane, the tip)
const LONG := [0.0, 0.2, 0.44, 0.68, 0.83, 0.93, 0.983, 1.0]
const MID := [0.0, 0.24, 0.55, 0.8, 0.93, 0.985, 1.0]
const SHORT := [0.0, 0.34, 0.72, 0.92, 1.0]
const BEHIND := [0.0, 0.4, 0.75, 0.93, 1.0]
const FIVE := [-1.0, -0.5, 0.0, 0.5, 1.0]
const THREE := [-1.0, 0.0, 1.0]

static var _cache := {}


static func _at(t: Array, x: float) -> Vector2:
	var f := clampf(x, 0.0, 1.0) * (t.size() - 1)
	var i := mini(int(f), t.size() - 2)
	var s := f - i
	var p0: Vector2 = t[maxi(i - 1, 0)]
	var p1: Vector2 = t[i]
	var p2: Vector2 = t[i + 1]
	var p3: Vector2 = t[mini(i + 2, t.size() - 1)]
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


# flat -> bent: back as it goes out, the outer feathers curling forward again a touch
static func bend(p: Vector3, side: float) -> Vector3:
	var out := maxf(p.x - 0.12, 0.0)
	return Vector3(p.x * side, p.y, p.z + Z - 0.2 * out + 0.13 * out * out)


# One feather. Returns the index of a vertex of it (for the light on it to tie on to).
static func _feather(b, side: float, root: Vector2, tip: Vector2, hw: float, z0: float, z1: float, bow: float, tone: float, l0: float, l1: float, seed: float, us: Array, vs: Array) -> int:
	var d := tip - root
	var len := d.length()
	d /= len
	var perp := Vector2(-d.y, d.x)
	var base: int = b.v.size()
	b.group()
	b.paint(Color(tone, l0, l1, clampf(root.distance_to(Vector2(0.1, 1.7)) / 1.6, 0.0, 1.0)), 0.0)
	for u: float in us:
		var w := hw * (0.4 + 0.6 * smoothstep(0.0, 0.42, u)) * pow(maxf(1.0 - pow(u, 5.0), 0.0), 0.66)
		var c := root + d * len * u + perp * bow * len * 4.0 * u * (1.0 - u)
		for v: float in vs:
			var e := c + perp * v * w * (1.0 if v > 0.0 else 0.86) - d * absf(v) * w * 0.35
			# the vane arches up to its quill, and leans like a roof tile so one edge lies over the next feather
			var z := lerpf(z0, z1, u) + 0.0075 * (1.0 - v * v) * smoothstep(1.0, 0.7, u) + 0.0045 * v
			b.add(bend(Vector3(e.x, e.y, z), side), Vector2(v, u), Vector2(seed, len))
	var n := vs.size()
	for i in us.size() - 1:
		for j in n - 1:
			var p := base + i * n + j
			b.tri(p, p + 1, p + n + 1, Vector3.BACK)
			if i < us.size() - 2:      # (the last row is one point)
				b.tri(p, p + n + 1, p + n, Vector3.BACK)
	return base


# Everything added since `from` is light: a line 4, a node 5 (in UV.x); tied to vertex `to`.
static func _lit(b, from: int, to: int) -> void:
	for i in range(from, b.v.size()):
		b.uv[i] = Vector2(4.0 + b.col[i].r, 0.0)
	if to >= 0 and b.v.size() > from:
		b.idx.append_array([to, from, from])


static func _mesh(side: float) -> ArrayMesh:
	var f := K.Bag.new()
	f.use(["chest"])
	var lines := []
	# half as many again behind the long ones, so no gap shows between two
	for i in 12:
		var t := (i + 0.5) / 12.0
		_feather(f, side, _at(ROOTS, t), _at(TIPS, t).lerp(_at(ROOTS, t), 0.3), 0.056, -0.012, -0.014, (-0.055 - 0.03 * absf(t - 0.35)), 0.05, 0.0, 0.0, K.hash1(i + 60.5), BEHIND, THREE)
	# the long ones
	for i in 13:
		var t := i / 12.0
		var root := _at(ROOTS, t)
		var tip: Vector2 = TIPS[i]
		var l1 := 0.6 + 0.16 * (K.hash1(i * 3.1) - 0.5)
		var bow := -0.055 - 0.03 * absf(t - 0.35)
		var at := _feather(f, side, root, tip, 0.0585, 0.0 + 0.0016 * i, -0.004, bow, 0.22 + 0.2 * K.hash1(i + 0.4), 0.3, l1, K.hash1(i + 0.5), LONG, FIVE)
		lines.append([root, tip, l1, bow, at])
	# the second and third layers over them
	for i in 13:
		var t := (i + 0.35) / 13.0
		var r := _at(ROOTS, t)
		_feather(f, side, r, r.lerp(_at(TIPS, t), 0.63), 0.05, 0.022, 0.012, (-0.055 - 0.03 * absf(t - 0.35)), 0.4 + 0.2 * K.hash1(i + 7.4), 0.2, 0.95, K.hash1(i + 20.5), MID, FIVE)
	for i in 13:
		var t := (i + 0.7) / 13.0
		var r := _at(ROOTS, t).lerp(_at(ARM, 0.95 - 0.8 * t), 0.35)
		_feather(f, side, r, r.lerp(_at(TIPS, t), 0.42), 0.044, 0.04, 0.027, -0.035, 0.6 + 0.2 * K.hash1(i + 9.4), 0.25, 0.9, K.hash1(i + 40.5), MID, THREE)
	# the small bright ones up the arm, in four rows, their points up and out
	for row in 4:
		var n: int = [15, 15, 14, 13][row]
		for i in n:
			var t := (i + 0.5 * (row % 2)) / float(n - 1) * 0.98
			var a := _at(ARM, t)
			var tg := (_at(ARM, minf(t + 0.03, 1.0)) - _at(ARM, maxf(t - 0.03, 0.0))).normalized()
			var nn := Vector2(tg.y, -tg.x)                 # out, away from his head
			var off: float = [0.0, 0.026, 0.056, 0.09][row]
			var turn: float = [0.08, -0.3, -0.62, -0.92][row] - 0.25 * (1.0 - t) * row / 3.0
			var dir := tg.rotated(turn)
			var len: float = [0.115, 0.125, 0.14, 0.155][row] * (0.85 + 0.3 * K.hash1(i * 1.7 + row * 31.0)) * lerpf(0.85, 1.25, smoothstep(0.6, 1.0, t))
			var r := a + nn * off - tg * 0.03
			_feather(f, side, r, r + dir * len, 0.03, 0.062 - 0.006 * row, 0.055 - 0.008 * row, 0.03, 0.95 - 0.12 * row + 0.1 * K.hash1(i * 7.7 + row), 0.0, 0.0, K.hash1(i + 80.0 + row * 20.0), SHORT, THREE)
	# ---- the light: a line up the arm, a branch to every long feather, out along it to its node
	f.paint(Color(0, 0, 0), 0.0)
	var P := func(x: float, y: float, h: float) -> Vector3: return bend(Vector3(x, y, h), side)
	# (it rides on the short feathers' tops: only its ridge stands up, not a wall down to the arm)
	var on_top := func(x: float, y: float, h: float) -> Vector3: return bend(Vector3(x, y, 0.063 + h), side)
	var trunk := func(t: float) -> Vector2: return _at(ARM, 0.12 + 0.8 * t) + Vector2(0.085, -0.055) * lerpf(0.9, 1.0, t)
	var s0 := 0.18
	var s := s0
	for i in 12:      # (its lengths overlap a little, so a bent joint opens no gap)
		var a: Vector2 = trunk.call(i / 12.0)
		var c: Vector2 = trunk.call((i + 1) / 12.0)
		var d := (c - a).normalized() * 0.0015
		var from: int = f.v.size()
		Q.trace(f, on_top, [a - d * (0.0 if i == 0 else 1.0), c + d], 0.0036, s, [0] if i in [0, 6] else [], 0.003 + 0.0002 * (i % 2), 0.012, 0.2)
		_lit(f, from, -1)
		s += a.distance_to(c)
	for i in lines.size():
		var l: Array = lines[i]
		var root: Vector2 = l[0]
		var tip: Vector2 = l[1]
		var d := tip - root
		var perp := Vector2(-d.y, d.x)
		var on := func(u: float) -> Vector2: return root + d * u + perp * float(l[3]) * 4.0 * u * (1.0 - u)
		var ti := clampf(1.0 - i / 12.0, 0.0, 1.0)
		var from: Vector2 = trunk.call(ti)
		var u0 := 0.24 + 0.05 * (i % 2)
		var a: Vector2 = on.call(u0)
		# (a square-cornered way over from the arm's line: level, then at forty-five degrees)
		var mid := Vector2(a.x - (a.y - from.y) * signf(a.x - from.x) * (1.0 if a.y > from.y else -1.0), from.y)
		if (mid.x - from.x) * (a.x - from.x) < 0.0 or absf(mid.x - from.x) > absf(a.x - from.x):
			mid = from.lerp(a, 0.5)
		var pts := [from, mid]
		for k in 7:
			pts.append(on.call(lerpf(u0, float(l[2]), k / 6.0)))
		# (it lies on the short feathers near his arm and sinks to the long ones further out)
		var lift := func(x: float, y: float, h: float) -> Vector3:
			var q := Vector2(x, y)
			var u := clampf((q - root).dot(d) / d.length_squared(), 0.0, 1.0)
			return bend(Vector3(x, y, lerpf(0.064, 0.017, smoothstep(0.18, 0.7, u)) + h - 0.003), side)
		var v0: int = f.v.size()
		var s1 := Q.trace(f, lift, pts, 0.0031, s0 + 0.1 + 0.55 * ti, [0, pts.size() - 1], 0.003, 0.0125, 0.07)
		# a short side branch with a node of its own on every other one
		if i % 2 == 0 and i < 12:
			var p0: Vector2 = on.call(float(l[2]) * 0.72)
			var dn := d.normalized()
			var sd := perp.normalized() * (0.034 if i % 4 == 0 else -0.034)
			var v1: int = f.v.size()
			Q.trace(f, lift, [p0, p0 + dn * 0.03 + sd, p0 + dn * 0.085 + sd], 0.0024, s1 - 0.12, [2], 0.003, 0.0085, 0.2)
			_lit(f, v1, l[4])
		_tie(f, v0, l[4])
	return f.commit_rigid()


# (a line and its nodes are separate pieces: each is tied to the feather)
static func _tie(b, from: int, to: int) -> void:
	_lit(b, from, -1)
	var last := -1
	for i in range(from, b.v.size()):
		if b.grp[i] != last:
			last = b.grp[i]
			b.idx.append_array([to, i, i])


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := Mat.wing()
	for side: float in [-1.0, 1.0]:
		if not _cache.has(side):
			var mesh := _mesh(side)
			var joints := []
			for p: Vector2 in [ARM[0], ARM[2], ARM[4], ARM[5]]:
				joints.append(bend(Vector3(p.x, p.y, 0.03), 1.0) - Vector3.ZERO)
			WingMotion.tag(mesh, WingMotion.feathered(joints[0], joints[1], joints[2], joints[3]))
			_cache[side] = mesh
		var w := Node3D.new()
		w.name = "L" if side < 0.0 else "R"
		w.position = Vector3(ROOT.x * side, ROOT.y, ROOT.z)
		n.add_child(w)
		var mi := MeshInstance3D.new()
		mi.mesh = _cache[side]
		mi.material_override = mat
		mi.position = -w.position
		w.add_child(mi)
	return n
