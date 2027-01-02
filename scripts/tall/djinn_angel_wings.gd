# The Blessed Djinn's wings (djinn_angel.gd): feathers forged from steel plate and welded to one another. Twelve long curved blades
# fanned from up-and-out round to down, their points swept up like flames; two shorter layers over them on both faces of the wing (he is
# seen from behind as much as from in front); overlapping plates up the arm. A weld runs down the seam between each two blades and along
# the arm, gold rivets hold the plates. Steel keeps the colors of its heat in from the edges: straw, bronze, violet, blue.
# Laid out flat (x out, y up from the floor, model space), then bent back a little. One mesh and one shader a side (djinn_angel_mat.gd
# WING), jointed by wing_motion.gd: every feather is an island of the mesh and turns with the joint its root is on; the welds and rivets
# on it are tied to it by empty triangles, so they move as one.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/djinn_angel_mat.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

const Z := -0.18
const ROOT := Vector3(0.1, 1.72, Z)
# the long blades' tips, from the top one round to the lowest
const TIPS := [Vector2(0.7, 2.79), Vector2(0.885, 2.81), Vector2(1.03, 2.745), Vector2(1.135, 2.62), Vector2(1.19, 2.465), Vector2(1.195, 2.29),
		Vector2(1.155, 2.115), Vector2(1.08, 1.945), Vector2(0.975, 1.79), Vector2(0.85, 1.665), Vector2(0.705, 1.57), Vector2(0.555, 1.515)]
const ROOTS := [Vector2(0.43, 2.24), Vector2(0.445, 2.19), Vector2(0.44, 2.13), Vector2(0.42, 2.065), Vector2(0.385, 1.995), Vector2(0.345, 1.93), Vector2(0.3, 1.865), Vector2(0.25, 1.8)]
const ARM := [Vector2(0.1, 1.7), Vector2(0.165, 1.84), Vector2(0.245, 1.985), Vector2(0.335, 2.125), Vector2(0.425, 2.255), Vector2(0.49, 2.37)]
const LONG := [0.0, 0.2, 0.42, 0.63, 0.81, 0.945, 1.0]
const MID := [0.0, 0.24, 0.5, 0.74, 0.9, 1.0]
const SHORT := [0.0, 0.36, 0.72, 1.0]
const FIVE := [-1.0, -0.82, 0.0, 0.82, 1.0]
const THREE := [-1.0, 0.0, 1.0]

static var _cache := {}


static func _at(t: Array, x: float) -> Vector2:
	var f := clampf(x, 0.0, 1.0) * (t.size() - 1)
	var i := mini(int(f), t.size() - 2)
	return (t[i] as Vector2).cubic_interpolate(t[i + 1], t[maxi(i - 1, 0)], t[mini(i + 2, t.size() - 1)], f - i)


# flat -> bent: back as it goes out, the outer feathers curling forward again a touch
static func bend(p: Vector3, side: float) -> Vector3:
	var out := maxf(p.x - 0.12, 0.0)
	return Vector3(p.x * side, p.y, p.z + Z - 0.2 * out + 0.13 * out * out)


# A feather's line and half its width, u from its root to its tip: bowed, its point swept up.
static func _mid(f: Dictionary, u: float) -> Vector2:
	var d: Vector2 = f["tip"] - f["root"]
	var perp := Vector2(-d.y, d.x)
	return f["root"] + d * u + perp * float(f["bow"]) * 4.0 * u * (1.0 - u)


static func _half(f: Dictionary, u: float) -> float:
	return float(f["hw"]) * (0.46 + 0.54 * smoothstep(0.0, 0.46, u)) * pow(maxf(1.0 - pow(u, 3.6), 0.0), 0.78)


# A point on a feather: v across it (-1 its lower edge .. 1 its upper), h off its face.
static func _on(f: Dictionary, u: float, v: float, h: float) -> Vector3:
	var c := _mid(f, u)
	var tg := (_mid(f, minf(u + 0.02, 1.0)) - _mid(f, maxf(u - 0.02, 0.0))).normalized()
	var pr := Vector2(-tg.y, tg.x)
	var w := _half(f, u)
	# (the point leans to the upper edge, as a curved blade's does)
	var e := c + pr * (v * w * (1.0 if v > 0.0 else 0.9) + float(f["hw"]) * 0.4 * pow(u, 4.0)) - tg * absf(v) * w * 0.3
	var face: float = f["face"]
	# flat plate with a raised middle and ground edges, each leaning a little over the next
	var up := (0.0035 * smoothstep(1.0, 0.84, absf(v)) + 0.0062 * (1.0 - absf(v))) * smoothstep(1.0, 0.8, u)
	var z := lerpf(f["z0"], f["z1"], u) + face * (up + h) + 0.004 * v
	return bend(Vector3(e.x, e.y, z), float(f["side"]))


# Builds it. Returns the index of a vertex of it (for what is welded on to tie to).
static func _feather(b, f: Dictionary, us: Array, vs: Array, tone: float, heat: float) -> int:
	var root: Vector2 = f["root"]
	var len: float = root.distance_to(f["tip"])
	var base: int = b.v.size()
	b.group()
	b.paint(Color(f["seed"], tone, heat, clampf(root.distance_to(Vector2(0.1, 1.7)) / 1.3, 0.0, 1.0)), 0.0)
	for u: float in us:
		for v: float in vs:
			b.add(_on(f, u, v, 0.0), Vector2(v, u), Vector2(f["hw"], len))
	var n := vs.size()
	var out := Vector3(0, 0, f["face"])
	for i in us.size() - 1:
		for j in n - 1:
			var p := base + i * n + j
			b.tri(p, p + 1, p + n + 1, out)
			if i < us.size() - 2:      # (the last row is one point)
				b.tri(p, p + n + 1, p + n, out)
	return base


# A weld down a feather's edge from u0 to u1.
static func _weld(b, f: Dictionary, u0: float, u1: float, v: float, r: float, n: int, to: int, s0: float, sides := 6) -> void:
	var from: int = b.v.size()
	b.paint(Color(f["seed"], 0.0, 0.0, 0.0), 1.0)
	var path := []
	for i in n + 1:
		path.append(_on(f, lerpf(u0, u1, float(i) / n), v, 0.001))
	Q.tube(b, path, func(t: float) -> float: return r * (1.0 - 0.45 * smoothstep(0.75, 1.0, t)), sides, s0, true, 0.8, Vector3(0, 0, 1))
	for i in range(from, b.v.size()):
		b.col[i].a = clampf(Vector2(absf(b.v[i].x) - 0.1, b.v[i].y - 1.7).length() / 1.3, 0.0, 1.0)
	_tie(b, from, to)


static func _rivet(b, f: Dictionary, u: float, v: float, r: float, to: int) -> void:
	var from: int = b.v.size()
	b.paint(Color(f["seed"], 1.0, 0.0, 0.0), 2.0)
	var p := _on(f, u, v, 0.0)
	Q.lathe(b, Q.frame(p, Vector3(0, 0, f["face"])), [[r, -r * 0.3], [r * 0.8, r * 0.5], [0.0, r * 0.76]], 6)
	_tie(b, from, to)


# (each separate piece added since `from` tied to the feather's vertex `to`)
static func _tie(b, from: int, to: int) -> void:
	var last := -1
	for i in range(from, b.v.size()):
		if b.grp[i] != last:
			last = b.grp[i]
			b.idx.append_array([to, i, i])


static func _mesh(side: float) -> ArrayMesh:
	var b := K.Bag.new()
	b.use(["chest"])
	# ---- the long blades, a weld down the seam each shares with the one under it
	for i in TIPS.size():
		var t := i / float(TIPS.size() - 1)
		var f := {"root": _at(ROOTS, t), "tip": TIPS[i], "hw": 0.066 - 0.008 * t, "bow": -0.075 - 0.045 * sin(PI * t), "z0": 0.0018 * i, "z1": -0.006 + 0.0012 * i, "face": 1.0, "side": side, "seed": K.hash1(i + 0.5)}
		var at := _feather(b, f, LONG, FIVE, 0.75 + 0.25 * K.hash1(i + 3.3), 0.75 + 0.25 * K.hash1(i + 9.1))
		if i < TIPS.size() - 1:
			_weld(b, f, 0.3, 0.6 + 0.08 * K.hash1(i + 5.0), -0.93, 0.0056, 6, at, i * 0.37, 5)
	# ---- two shorter layers, over the front and over the back
	for face: float in [1.0, -1.0]:
		for i in 10:
			var t := (i + 0.5) / 10.0
			var r := _at(ROOTS, t)
			var f := {"root": r, "tip": r.lerp(_at(TIPS, t), 0.62), "hw": 0.058 - 0.006 * t, "bow": -0.06 - 0.03 * sin(PI * t), "z0": (0.03 if face > 0.0 else -0.012) + 0.0016 * i, "z1": (0.021 if face > 0.0 else -0.012) + 0.0008 * i,
					"face": face, "side": side, "seed": K.hash1(i + 20.5 + face)}
			var at := _feather(b, f, MID, FIVE, 0.7 + 0.3 * K.hash1(i + 23.3), 0.5 + 0.2 * K.hash1(i + 29.1))
			if face < 0.0 or i % 2 == 0:
				_weld(b, f, 0.42, 0.74, -0.92, 0.0046, 4, at, i * 0.23, 4)
		for i in 10:
			var t := (i + 0.25) / 10.0
			var r := _at(ROOTS, t).lerp(_at(ARM, 0.95 - 0.8 * t), 0.35)
			var f := {"root": r, "tip": r.lerp(_at(TIPS, t), 0.38), "hw": 0.05, "bow": -0.045, "z0": (0.047 if face > 0.0 else -0.032) + 0.0012 * i, "z1": (0.034 if face > 0.0 else -0.025) + 0.0008 * i,
					"face": face, "side": side, "seed": K.hash1(i + 40.5 + face)}
			var at := _feather(b, f, MID, FIVE, 0.7 + 0.3 * K.hash1(i + 43.3), 0.3 + 0.2 * K.hash1(i + 49.1))
			_rivet(b, f, 0.6, 0.0, 0.0078, at)
		# ---- plates up the arm, in two rows, each over the one above it
		for row in 2:
			var n: int = [9, 8][row]
			for i in n:
				var t := (i + 0.5 * row) / float(n - 0.5)
				var a := _at(ARM, t)
				var tg := (_at(ARM, minf(t + 0.03, 1.0)) - _at(ARM, maxf(t - 0.03, 0.0))).normalized()
				var nn := Vector2(tg.y, -tg.x)
				var r := a + nn * (0.014 + 0.05 * row) - tg * 0.035
				var dir := tg.rotated([-0.12, -0.62][row])
				var f := {"root": r, "tip": r + dir * ([0.15, 0.165][row] * lerpf(0.9, 1.15, t)), "hw": 0.046, "bow": 0.02, "z0": face * (0.058 - 0.008 * row) + 0.01, "z1": face * (0.052 - 0.01 * row) + 0.008, "face": face, "side": side, "seed": K.hash1(i + 60.5 + row * 20.0 + face)}
				var at := _feather(b, f, SHORT, FIVE, 0.85 + 0.15 * K.hash1(i + 63.3), 0.22 + 0.15 * K.hash1(i + 69.1))
				if row == 0:
					_rivet(b, f, 0.68, 0.0, 0.0072, at)
	# ---- the wing's front edge: forged sleeves bent round the arm from the front plates to the back ones, each lapping the next (so a
	# bent joint opens no gap)
	for i in 10:
		var t0 := i / 10.0
		var t1 := minf((i + 1) / 10.0 + 0.035, 1.0)
		var base: int = b.v.size()
		b.group()
		b.paint(Color(K.hash1(i + 90.5), 0.8 + 0.2 * K.hash1(i + 93.3), 0.55, clampf(t0 * 0.6, 0.0, 1.0)), 0.0)
		var len := _at(ARM, t0).distance_to(_at(ARM, t1))
		for k in 4:
			var t := lerpf(t0, t1, k / 3.0)
			var a := _at(ARM, t)
			var tg := (_at(ARM, minf(t + 0.03, 1.0)) - _at(ARM, maxf(t - 0.03, 0.0))).normalized()
			var nn := Vector2(tg.y, -tg.x)
			var fat: float = lerpf(1.0, 0.72, t) * ([1.0, 1.03, 1.0, 0.86][k] as float)
			for j in 9:
				var v := lerpf(-1.0, 1.0, j / 8.0)
				var q := a + nn * (0.016 - 0.044 * cos(v * 1.9) * fat)
				b.add(bend(Vector3(q.x, q.y, 0.01 + 0.05 * sin(v * 1.9) * fat), side), Vector2(v, 0.1 + 0.9 * k / 3.0), Vector2(0.05, len))
		for k in 3:
			for j in 8:
				var p := base + k * 9 + j
				var ax := _at(ARM, lerpf(t0, t1, (k + 0.5) / 3.0))
				var tg := (_at(ARM, minf(t1, 1.0)) - _at(ARM, t0)).normalized()
				var mid: Vector3 = (b.v[p] + b.v[p + 10]) * 0.5
				var c := ax + Vector2(tg.y, -tg.x) * 0.03
				var out := mid - bend(Vector3(c.x, c.y, 0.01), side)
				b.tri(p, p + 1, p + 10, out)
				b.tri(p, p + 10, p + 9, out)
	return b.commit_rigid()


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := Mat.wing()
	for side: float in [-1.0, 1.0]:
		if not _cache.has(side):
			var mesh := _mesh(side)
			var joints := []
			for p: Vector2 in [ARM[0], ARM[2], ARM[4], ARM[5]]:
				joints.append(bend(Vector3(p.x, p.y, 0.01), 1.0))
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
