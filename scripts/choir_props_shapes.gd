# The shapes of choir_props.gd. build(id, k) fills k: bucket -> SurfaceTool, buckets as fine_kit.gd's and well_done_shaders.gd's, and
# "cp_paper" (choir_props.gd). Meters, y up, front +z. The music stand and the chair stand about by the dozen: count their triangles.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const R = preload("res://scripts/museum_room.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const GILT := Color(0.93, 0.7, 0.32, 0.15)
const BRASS := Color(0.86, 0.68, 0.36, 0.05)
const BLACK := Color(0.115, 0.12, 0.125, 1.0)   # (japanned iron)
const VELVET := Color(0.03, 0.275, 0.3)
const WALNUT := Color(0.37, 0.225, 0.135)
const SPRUCE := Color(0.86, 0.68, 0.44)
const IVORY := Color(0.93, 0.89, 0.78, 1.0)
const PEACOCK := Color(0.045, 0.36, 0.38, 1.0)
const GOLD_INK := Color(0.78, 0.56, 0.2, 1.0)
const CLOTH := Color(0.075, 0.2, 0.165, 0.93)   # (the pebbled cloth of the case: its alpha says so)
const RUBBER := Color(0.07, 0.07, 0.075, 0.2)
const DESK := 0.262   # half the width of the music stand's desk
const PAGE := Vector2(0.212, 0.285)
const COLUMN := Vector3(-0.4, 0.0, 0.0)   # the harp's


static func build(id: String, k: Dictionary) -> void:
	match id:
		"choir_music_stand": _music_stand(k)
		"choir_chair": _chair(k)
		"choir_harp": _harp(k)
		"choir_case": _case(k)
		"choir_hat_box": _hat_box(k)


static func _al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# ---------------------------------------------------------------- small shapes

# A round bar along pts, radii[i] a number or Vector2(half width along `side`, half depth). UV: once round, meters along. alpha < 0: a
# twisted cord's (its thickness, x 10). closed: a ring (`side` its axis).
static func _rod(st: SurfaceTool, pts: Array, radii, n: int, col: Color, side := Vector3.RIGHT, closed := false) -> void:
	var m := pts.size()
	var rows := []
	var sd := side
	var along := 0.0
	for i in m:
		var a: Vector3 = pts[(i - 1 + m) % m] if closed else pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[(i + 1) % m] if closed else pts[mini(i + 1, m - 1)]
		var t := (b - a).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.01:
			sd = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT)
		sd = sd.normalized()
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var r = radii[i] if radii is Array else radii
		rows.append([pts[i], sd, t.cross(sd), r if r is Vector2 else Vector2(r, r), along])
	if closed:
		var e: Array = rows[0].duplicate()
		e[4] = along + (pts[0] as Vector3).distance_to(pts[m - 1])
		rows.append(e)
	var c := col
	if c.a < 0.0:
		c.a = rows[0][3].x * 20.0
	var at := func(i: int, j: int) -> Array:
		var q: Array = rows[i]
		var a := TAU * (j % n) / n
		return [q[0] + q[1] * cos(a) * q[3].x + q[2] * sin(a) * q[3].y, c, Vector2(float(j) / n, q[4])]
	FK.sheet(st, rows.size() - 1, n, at, false, 0.3)
	if closed:
		return
	for e: int in [0, m - 1]:
		var out: Vector3 = ((pts[0] as Vector3) - pts[1] if e == 0 else (pts[m - 1] as Vector3) - pts[m - 2]).normalized()
		var tip := [pts[e] + out * rows[e][3].y * 0.4, c, Vector2(0.5, rows[e][4])]
		for j in n:
			FK.tri(st, tip, at.call(e, j), at.call(e, j + 1), out)


static func _hoop(st: SurfaceTool, c: Vector3, axis: Vector3, r: float, thick: float, segs: int, n: int, col: Color) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := axis.cross(u)
	var pts := []
	for i in segs:
		pts.append(c + (u * cos(TAU * i / segs) + w * sin(TAU * i / segs)) * r)
	_rod(st, pts, thick, n, col, axis, true)


# Turned on a lathe, standing at `at`, its foot to its head along `up`. prof as FK.turn's.
static func _turned(st: SurfaceTool, at: Vector3, prof: Array, n: int, up := Vector3.UP) -> void:
	FK.into(st, Transform3D(F._aim(up), at), func(t: SurfaceTool) -> void: FK.turn(t, prof, n, 0.3))


static func _ball(st: SurfaceTool, at: Vector3, r: float, col: Color, lat := 5, lon := 8) -> void:
	FK.into(st, Transform3D(Basis(), at), func(t: SurfaceTool) -> void: FK.egg(t, Vector3.ONE * r, col, lat, lon, 0.3))


# A feather, carved on both its faces: from `at` along dir, its flat side to `out`, its tip swept by `bend` and
# curling out by `curl`. 24 triangles.
static func _feather(st: SurfaceTool, at: Vector3, dir: Vector3, out: Vector3, long: float, wide: float, high: float, bend: float, col: Color, curl := 0.0) -> void:
	var side := dir.cross(out).normalized()
	for f: float in [1.0, -1.0]:
		FK.sheet(st, 4, 2, func(i: int, j: int) -> Array:
			var v: float = [0.0, 0.16, 0.5, 0.82, 1.0][i]
			var half: float = wide * 0.5 * [0.0, 0.72, 1.0, 0.74, 0.0][i]
			var x := (j - 1.0) * half
			var z: float = f * high * [0.0, 0.8, 1.0, 0.8, 0.0][i] if j == 1 else 0.0
			return [at + dir * long * v + side * (x + bend * long * v * v) + out * (z + curl * v * v), col, Vector2(x, v * long)], f < 0.0, 0.4)


# A wing in the plane of `right` and `up`, its root at `at`: n feathers fanned from a0 (at the root) to a1 (at its bent top), the outer
# ones the longest, short ones laid over their roots, a bone along the top.
static func _wing(st: SurfaceTool, at: Vector3, right: Vector3, up: Vector3, size: float, n: int, a0: float, a1: float, col: Color, cover := 0, bone := 5) -> void:
	var out := right.cross(up).normalized()
	var arm := func(t: float) -> Vector3: return at + (right * (0.44 * t - 0.1 * t * t) + up * (0.3 * sqrt(t) + 0.04 * t)) * size
	for i in n:
		var t := (i + 0.25) / float(n - 0.5)
		var a := lerpf(a0, a1, t)
		_feather(st, arm.call(t) + out * size * 0.012 * (i % 2), right * cos(a) + up * sin(a), out, size * lerpf(0.42, 0.78, t), size * 0.2, size * 0.035, -0.16, col)
	for i in cover:
		var t := (i + 0.6) / float(cover)
		var a := lerpf(a0, a1, t) + 0.05
		for f: float in [1.0, -1.0]:
			_feather(st, arm.call(t) + out * f * size * 0.03, right * cos(a) + up * sin(a), out * f, size * lerpf(0.22, 0.34, t), size * 0.15, size * 0.03, -0.12 * f, col)
	if bone > 0:
		var pts := []
		for i in 5:
			pts.append(arm.call(i / 4.0))
		_rod(st, pts, [size * 0.05, size * 0.052, size * 0.048, size * 0.04, size * 0.026], bone, col, out)


# A flat bar with its edges planed off, along pts in a plane of one z: hh half its height there, tt half its thickness. Crisp along its
# edges, smooth along its bend. UV: meters along, across.
static func _beam(st: SurfaceTool, pts: Array, hh: Array, tt: Array, b: float, col: Color) -> void:
	var m := pts.size()
	var rows := []
	var along := 0.0
	for i in m:
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var n := Vector3(-t.y, t.x, 0.0)
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var h: float = hh[i]
		var d: float = tt[i]
		var row := []
		for e: Array in [[-h + b, d], [h - b, d], [h, d - b], [h, -d + b], [h - b, -d], [-h + b, -d], [-h, -d + b], [-h, d - b]]:
			row.append([(pts[i] as Vector3) + n * e[0] + Vector3(0, 0, e[1]), col, Vector2(along, e[0] + e[1])])
		rows.append(row)
	for j in 8:
		FK.grp(st, 0.3)
		for i in m - 1:
			var q := [rows[i][j], rows[i + 1][j], rows[i + 1][(j + 1) % 8], rows[i][(j + 1) % 8]]
			var mid: Vector3 = (q[0][0] + q[1][0] + q[2][0] + q[3][0]) * 0.25
			FK.quad(st, q[0], q[1], q[2], q[3], mid - ((pts[i] as Vector3) + pts[i + 1]) * 0.5)
	for e: int in [0, m - 1]:
		FK.grp(st, 0.3)
		var out: Vector3 = (pts[0] as Vector3) - pts[1] if e == 0 else (pts[m - 1] as Vector3) - pts[m - 2]
		for j in range(1, 7):
			FK.tri(st, rows[e][0], rows[e][j], rows[e][j + 1], out)


# ---------------------------------------------------------------- the music stand

# Three cabriole legs of black iron under a turned brass hub, a column that slides up, a sheet-iron desk with a brass bead round it and
# a brass ledge; on its back (what the house sees) a halo between two wings. Open on it: two pages, a loose one behind them.
static func _music_stand(k: Dictionary) -> void:
	var ir := FK.s(k, "x_lacquer")
	var g := FK.s(k, "x_gilt")
	var pa := FK.s(k, "cp_paper")
	for a: float in [PI / 6.0, PI * 5.0 / 6.0, -PI * 0.5]:
		var dir := Vector3(cos(a), 0, sin(a))
		var pts := []
		var rad := []
		var line := FK.curve([[0.012, 0.205], [0.052, 0.232], [0.108, 0.188], [0.165, 0.085], [0.218, 0.03], [0.264, 0.018]], 3)
		for i in line.size():
			var v := float(i) / (line.size() - 1)
			pts.append(dir * line[i][0] + Vector3(0, line[i][1], 0))
			rad.append(Vector2(lerpf(0.0085, 0.0065, v), lerpf(0.0125, 0.0075, v)))
		_rod(ir, pts, rad, 8, BLACK, Vector3(-dir.z, 0, dir.x))
		_ball(g, dir * 0.266 + Vector3(0, 0.0145, 0), 0.0145, GILT)
	_turned(g, Vector3.ZERO, [[0.0, 0.112, GILT], [0.0105, 0.119], [0.0135, 0.131], [0.0075, 0.146], [0.019, 0.16], [0.0245, 0.183], [0.0245, 0.232], [0.0195, 0.25], [0.0125, 0.258], [0.0165, 0.267], [0.0115, 0.278]], 12)
	_turned(ir, Vector3.ZERO, [[0.0115, 0.27, BLACK], [0.0115, 0.61]], 12)
	_turned(g, Vector3.ZERO, [[0.0113, 0.585, GILT], [0.0165, 0.591], [0.0165, 0.6, null, true], [0.0135, 0.604], [0.0135, 0.622], [0.0165, 0.626], [0.0165, 0.635], [0.0075, 0.642]], 12)
	_turned(g, Vector3.ZERO, [[0.0078, 0.638, BRASS], [0.0078, 1.05]], 10)
	_turned(g, Vector3(0.012, 0.613, 0.0), [[0.004, 0.0, GILT], [0.004, 0.012], [0.0115, 0.013], [0.0125, 0.018], [0.0115, 0.0225], [0.0, 0.0235]], 10, Vector3.RIGHT)

	# the desk: u to the right, v up it, n out of its face
	var lean := deg_to_rad(24.0)
	var d := Transform3D(Basis(Vector3.RIGHT, Vector3(0, cos(lean), -sin(lean)), Vector3(0, sin(lean), cos(lean))), Vector3(0, 0.915, 0.078))
	_turned(g, Vector3(-0.034, 1.048, -0.002), [[0.0, 0.0, GILT], [0.0115, 0.002], [0.0135, 0.008], [0.0105, 0.015], [0.0105, 0.053], [0.0135, 0.06], [0.0115, 0.066], [0.0, 0.068]], 10, Vector3.RIGHT)

	var top := func(x: float) -> float:
		var u := absf(x)
		var y := 0.318 + 0.044 * (0.5 + 0.5 * cos(PI * minf(u / 0.17, 1.0)))
		return y - 0.034 * (1.0 - sqrt(maxf(0.0, 1.0 - pow(maxf(u - (DESK - 0.034), 0.0) / 0.034, 2.0))))
	var xs := [-0.262, -0.2595, -0.25, -0.234, -0.17, -0.128, -0.085, -0.042, 0.0, 0.042, 0.085, 0.128, 0.17, 0.234, 0.25, 0.2595, 0.262]
	for f: float in [1.0, -1.0]:
		var n := 0.0 if f > 0.0 else -0.003
		FK.grp(ir, 0.3)
		for i in xs.size() - 1:
			var q := []
			for e: Vector2 in [Vector2(xs[i], 0), Vector2(xs[i + 1], 0), Vector2(xs[i + 1], top.call(xs[i + 1])), Vector2(xs[i], top.call(xs[i]))]:
				q.append([d * Vector3(e.x, e.y, n), BLACK, e])
			FK.quad(ir, q[0], q[1], q[2], q[3], d.basis.z * f)
	var edge := [d * Vector3(-DESK, -0.004, -0.0015), d * Vector3(-DESK, 0.15, -0.0015)]
	for x: float in xs:
		edge.append(d * Vector3(x, top.call(x), -0.0015))
	edge.append_array([d * Vector3(DESK, 0.15, -0.0015), d * Vector3(DESK, -0.004, -0.0015)])
	_rod(g, edge, 0.0048, 6, GILT, d.basis.z)
	F.run(g, [[-0.006, -0.004, 0.1], [0.045, -0.004, 0.1], [0.0495, 0.0005, 0.0], [0.0495, 0.016, 0.1], [0.0465, 0.0195, 0.0], [0.0435, 0.016, 0.1, true], [0.0435, 0.0015, 0.1, true], [-0.006, 0.0015, 0.1, true], [-0.006, -0.004, 0.1]], -0.266, 0.266, GILT, d, true, 0.3)
	for sg: float in [-1.0, 1.0]:
		_turned(g, d * Vector3(sg * 0.262, 0.006, 0.0465), [[0.0085, 0.0, GILT], [0.0125, 0.006], [0.0095, 0.0125], [0.0, 0.015]], 8, Vector3(sg, 0, 0))
		# a wire finger that holds the page
		_rod(g, [d * Vector3(sg * 0.15, 0.01, 0.049), d * Vector3(sg * 0.148, 0.03, 0.04), d * Vector3(sg * 0.14, 0.062, 0.0265), d * Vector3(sg * 0.112, 0.082, 0.0275)], 0.0022, 5, BRASS)

	# what the house sees
	var bk := d * Vector3(0, 0.228, -0.006)
	_hoop(g, bk, d.basis.z, 0.031, 0.0042, 18, 5, GILT)
	for sg: float in [-1.0, 1.0]:
		_wing(g, bk + d.basis.x * sg * 0.03 - d.basis.y * 0.022, d.basis.x * sg, d.basis.y, 0.145, 5, -0.34, 0.38, GILT, 0, 4)

	# the music
	var v0 := 0.0035
	var lift := func(s: float) -> float: return 0.0045 + 0.0165 * sin(PI * pow(s, 0.6)) * (1.0 - 0.3 * s) + 0.0025 * s
	var cut := [0.0, 0.04, 0.12, 0.24, 0.42, 0.68, 1.0]
	for sg: float in [-1.0, 1.0]:
		var at := func(j: int, v: float, how: float) -> Array:   # (left to right on either page)
			var s: float = cut[j] if sg > 0.0 else cut[6 - j]
			var x := s * PAGE.x
			return [d * Vector3(sg * x, v0 + v, lift.call(s) + (0.004 * s if v > 0.1 else 0.0)), _al(IVORY, how), Vector2(x if sg > 0.0 else PAGE.x - x, v)]
		FK.sheet(pa, 1, 6, func(i: int, j: int) -> Array: return at.call(j, PAGE.y * i, 0.0), false, 0.37 + 0.2 * sg)
		FK.grp(pa, 0.5)
		var dn := func(q: Array) -> Array:
			var p: Vector3 = d.affine_inverse() * (q[0] as Vector3)
			return [d * Vector3(p.x, p.y, 0.0002), _al(IVORY.darkened(0.1), 1.0), q[2]]
		for j in 6:
			FK.quad(pa, at.call(j, PAGE.y, 1.0), at.call(j + 1, PAGE.y, 1.0), dn.call(at.call(j + 1, PAGE.y, 1.0)), dn.call(at.call(j, PAGE.y, 1.0)), d.basis.y)
		FK.grp(pa, 0.5)
		var rim := 6 if sg > 0.0 else 0
		FK.quad(pa, at.call(rim, 0.0, 1.0), at.call(rim, PAGE.y, 1.0), dn.call(at.call(rim, PAGE.y, 1.0)), dn.call(at.call(rim, 0.0, 1.0)), d.basis.x * sg)
	FK.grp(pa, 0.86)
	var q2 := []
	for e: Vector2 in [Vector2(0, 0), Vector2(PAGE.x, 0), PAGE, Vector2(0, PAGE.y)]:
		var p := (e - PAGE * 0.5).rotated(-0.07)
		q2.append([d * Vector3(p.x + 0.128, p.y + 0.164, 0.0042), _al(IVORY, 0.0), e])
	FK.quad(pa, q2[0], q2[1], q2[2], q2[3], d.basis.z)


# ---------------------------------------------------------------- the gilt chair

# A ballroom chair: turned front legs, back legs that run on up into the back, a corded velvet cushion, and in the open back a halo
# held between two wings.
static func _chair(k: Dictionary) -> void:
	var g := FK.s(k, "x_gilt")
	var ve := FK.s(k, "w_velvet")
	for sg: float in [-1.0, 1.0]:
		_turned(g, Vector3(sg * 0.203, 0.0, 0.183), [[0.0, 0.0, GILT], [0.0105, 0.0], [0.0128, 0.008], [0.009, 0.022], [0.0135, 0.034], [0.0095, 0.046], [0.0128, 0.19], [0.0168, 0.312], [0.0118, 0.332],
				[0.0185, 0.345], [0.0118, 0.358], [0.0178, 0.374], [0.0185, 0.41]], 10)
		var post := []
		var rad := []
		for e: Array in [[0.176, 0.005, -0.238, 0.0105], [0.177, 0.11, -0.222, 0.0118], [0.179, 0.27, -0.2, 0.0138], [0.181, 0.43, -0.188, 0.0152], [0.185, 0.55, -0.196, 0.0138], [0.191, 0.71, -0.218, 0.0122], [0.2, 0.87, -0.248, 0.0108]]:
			post.append(Vector3(sg * e[0], e[1], e[2]))
			rad.append(e[3])
		_rod(g, post, rad, 8, GILT)
		_turned(g, post[6] - Vector3(0, 0.004, -0.0007), [[0.0112, -0.004, GILT], [0.0165, 0.002], [0.0165, 0.007], [0.0085, 0.012], [0.0145, 0.023], [0.0115, 0.034], [0.0, 0.042]], 8, (post[6] - post[5]).normalized())
		_turned(g, post[4], [[0.0135, -0.008, GILT], [0.0185, -0.002], [0.0185, 0.003], [0.013, 0.009]], 8, (post[5] - post[3]).normalized())
		_rod(g, [Vector3(sg * 0.203, 0.165, 0.183), Vector3(sg * 0.196, 0.165, -0.01), Vector3(sg * 0.178, 0.165, -0.215)], [0.0062, 0.0098, 0.0062], 6, GILT)
	_rod(g, [Vector3(-0.203, 0.215, 0.183), Vector3(0, 0.215, 0.183), Vector3(0.203, 0.215, 0.183)], [0.0062, 0.0098, 0.0062], 6, GILT, Vector3.UP)
	_rod(g, [Vector3(-0.178, 0.215, -0.207), Vector3(0, 0.215, -0.207), Vector3(0.178, 0.215, -0.207)], [0.0062, 0.0098, 0.0062], 6, GILT, Vector3.UP)

	# the seat: wider in front
	var wide := func(p: Vector3) -> Vector3: return Vector3(p.x * (1.0 + 0.48 * p.z), p.y, p.z + 0.002)
	F.loft(g, [[0.41, 0.4, 0.036, 0.4, GILT], [0.428, 0.418, 0.04, 0.404, GILT], [0.428, 0.418, 0.04, 0.428, GILT, true], [0.416, 0.406, 0.036, 0.433, GILT], [0.424, 0.414, 0.038, 0.4405, GILT], [0.404, 0.394, 0.034, 0.445, GILT]], wide, 1, 4, 0.3)
	F.loft(ve, [[0.4, 0.39, 0.034, 0.441, VELVET], [0.416, 0.406, 0.04, 0.449, VELVET], [0.418, 0.408, 0.042, 0.459, VELVET], [0.402, 0.392, 0.04, 0.47, VELVET], [0.35, 0.34, 0.05, 0.4805, VELVET], [0.24, 0.23, 0.06, 0.4875, VELVET], [0.1, 0.095, 0.04, 0.4895, VELVET]], wide, 2, 4, 0.4)
	_rod(ve, P.round_rect(0.424, 0.414, 0.042, 4).map(func(p: Vector2) -> Vector3: return wide.call(Vector3(p.x, 0.4475, p.y))), 0.0052, 5, Color(0.72, 0.52, 0.2), Vector3.UP, true)   # (a gold cord round it)
	# carved on its front rail: a boss, three leaves to either side
	var rail := Transform3D(Basis(), Vector3(0, 0.416, 0.2105))
	_turned(g, rail.origin, [[0.0125, 0.0, GILT], [0.0125, 0.003], [0.0085, 0.0045], [0.0065, 0.0075], [0.0, 0.009]], 10, Vector3.BACK)
	for sg: float in [-1.0, 1.0]:
		for i in 3:
			_relief(g, rail, Vector2(sg * (0.018 + 0.05 * i), 0.0), sg, 0.056 - 0.006 * i, GILT)

	# the back: `on` a place on it, y the height
	var on := func(x: float, y: float) -> Vector3:
		var z := lerpf(-0.196, -0.218, (y - 0.55) / 0.16) if y < 0.71 else lerpf(-0.218, -0.248, (y - 0.71) / 0.16)
		return Vector3(x, y, z)
	var crest := []
	var lower := []
	var thick := []
	for i in 13:
		var u := i / 6.0 - 1.0
		crest.append(on.call(u * 0.2, 0.856 + 0.046 * (0.5 + 0.5 * cos(PI * u))))
		thick.append(Vector2(0.0086, lerpf(0.0085, 0.0165, 0.5 + 0.5 * cos(PI * u))))
	for i in 5:
		var u := i / 2.0 - 1.0
		lower.append(on.call(u * 0.186, 0.572 - 0.012 * (1.0 - u * u)))
	_rod(g, crest, thick, 8, GILT, Vector3.BACK)
	_rod(g, lower, Vector2(0.0075, 0.0105), 6, GILT, Vector3.BACK)
	var up: Vector3 = (on.call(0, 0.8) - on.call(0, 0.64)).normalized()
	var c: Vector3 = on.call(0, 0.728)
	_hoop(g, c, Vector3.RIGHT.cross(up), 0.052, 0.0072, 20, 6, GILT)
	for e: Array in [[on.call(0, 0.565), 0.105, 1.0], [on.call(0, 0.89), 0.106, -1.0]]:   # (from the rails to the halo, turned)
		_turned(g, e[0], [[0.0062, 0.0, GILT], [0.0062, 0.036], [0.0115, 0.05], [0.0115, 0.056], [0.0058, 0.068], [0.0065, e[1]]], 6, up * e[2])
	for sg: float in [-1.0, 1.0]:
		_wing(g, c + Vector3(sg * 0.05, 0, 0) - up * 0.03, Vector3(sg, 0, 0), up, 0.168, 5, -0.28, 0.98, GILT, 0, 5)


# ---------------------------------------------------------------- the harp

const BOARD_0 := Vector2(-0.31, 0.205)   # the soundboard's middle line, foot to head
const BOARD_1 := Vector2(0.345, 1.275)

# A concert harp in gold and walnut, seen from the side: the column with its crown and a halo over it on the left, the neck swinging
# down and up to the shoulder, the soundbox leaning away from the column's foot, 24 strings, a wing along each side of the neck.
static func _harp(k: Dictionary) -> void:
	var g := FK.s(k, "x_gilt")
	var wd := FK.s(k, "x_stave")
	var pa := FK.s(k, "cp_paper")


	# the base: moulded, on four ball feet, a rose on each side
	var mid := Vector3(-0.185, 0, 0)
	var shift := func(p: Vector3) -> Vector3: return p + mid
	F.loft(g, [[0.54, 0.4, 0.05, 0.036, GILT], [0.572, 0.432, 0.06, 0.042, GILT], [0.572, 0.432, 0.06, 0.062, GILT, true], [0.55, 0.41, 0.05, 0.07, _al(GILT, 0.4)], [0.522, 0.382, 0.045, 0.09, GILT, true], [0.512, 0.372, 0.045, 0.1, GILT],
			[0.506, 0.366, 0.045, 0.158, GILT], [0.522, 0.382, 0.05, 0.168, GILT, true], [0.522, 0.382, 0.05, 0.178, GILT], [0.49, 0.35, 0.045, 0.19, GILT], [0.44, 0.3, 0.04, 0.2, GILT]], shift, 3, 4, 0.3)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_turned(g, mid + Vector3(sx * 0.243, 0, sz * 0.18), [[0.0, 0.0, GILT], [0.016, 0.0], [0.03, 0.009], [0.033, 0.021], [0.026, 0.034], [0.018, 0.04]], 12)
	for sz: float in [-1.0, 1.0]:
		var face := Transform3D(Basis(Vector3.UP, 0.0 if sz > 0.0 else PI), mid + Vector3(0, 0.129, sz * 0.185))
		R._rosette(g, face, 0.03, GILT)
		for sg: float in [-1.0, 1.0]:
			for i in 3:
				_relief(g, face, Vector2(sg * (0.04 + 0.045 * i), 0.0), sg, 0.05 - 0.006 * i, GILT)

	# seven pedals out of the back of it
	for i in 7:
		var a := (i - 3) * 0.27
		var dir := Vector3(cos(a), 0, sin(a) * 1.25).normalized()
		var from := mid + Vector3(0.262 * minf(1.0, cos(a) * 1.35), 0.078, 0.19 * clampf(sin(a) * 1.35, -1.0, 1.0)) - dir * 0.03
		_rod(g, [from, from + dir * 0.065, from + dir * 0.092 + Vector3(0, -0.008, 0)], 0.0055, 5, BRASS)
		F.board(g, from + dir * 0.106 + Vector3(0, -0.006, 0), Vector3(0.042, 0.009, 0.024), BRASS, 0, 0.003, 0.0, Basis(Vector3.UP, -atan2(dir.z, dir.x)), 0.3)

	# the soundbox: s along it, w half its width, d how deep its round back is
	var s0 := Vector3(BOARD_0.x, BOARD_0.y, 0)
	var s1 := Vector3(BOARD_1.x, BOARD_1.y, 0)
	var ax := (s1 - s0).normalized()
	var back := Vector3(ax.y, -ax.x, 0)
	var long := s0.distance_to(s1)
	var half := func(t: float) -> float: return lerpf(0.158, 0.05, pow(maxf(t, 0.0), 0.85))
	var deep := func(t: float) -> float: return lerpf(0.165, 0.072, t)
	var shell := func(t: float, a: float, up: float) -> Vector3:   # (a: 0 one edge of the board, PI the other)
		return s0 + ax * long * t + Vector3(0, 0, cos(a) * (half.call(t) + up)) + back * pow(maxf(sin(a), 0.0), 0.8) * (deep.call(t) + up)
	FK.sheet(wd, 10, 12, func(i: int, j: int) -> Array:
		var t := lerpf(-0.03, 1.0, i / 10.0)
		var a := PI * j / 12.0
		return [shell.call(t, a, 0.0), WALNUT, Vector2(t * long, (a - PI * 0.5) * 0.12)], false, 0.21)
	FK.grp(wd, 0.62)
	for j in range(1, 11):   # (its head, under the neck)
		FK.tri(wd, [shell.call(1.0, 0.0, 0.0), WALNUT, Vector2.ZERO], [shell.call(1.0, PI * j / 12.0, 0.0), WALNUT, Vector2(0.02, 0)], [shell.call(1.0, PI * (j + 1) / 12.0, 0.0), WALNUT, Vector2(0.02, 0.02)], ax)
	FK.grp(wd, 0.62)
	for i in 6:
		for sg: float in [-1.0, 1.0]:
			var q := []
			for e: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]:
				var t := (i + e.x) / 6.0
				var w: float = half.call(t) * e.y * sg
				q.append([s0 + ax * long * t + Vector3(0, 0, w), SPRUCE, Vector2(t * long, w)])
			FK.quad(wd, q[0], q[1], q[2], q[3], -back)
	for sg: float in [-1.0, 1.0]:   # gold beads down both edges of the board
		var pts := []
		for i in 7:
			pts.append(s0 + ax * long * i / 6.0 + Vector3(0, 0, sg * half.call(i / 6.0)))
		_rod(g, pts, 0.0085, 6, GILT)
		for i in 5:   # and leaves painted in gold beside the strings
			var t := 0.07 + 0.075 * i
			var at := s0 + ax * long * t + Vector3(0, 0, sg * 0.024) - back * 0.001
			_feather(g, at, (ax * 0.72 + Vector3(0, 0, sg * 0.7)).normalized(), -back, 0.082 - 0.008 * i, 0.03, 0.003, 0.18 * sg, GILT)
	F.board(wd, s0 + ax * long * 0.5 - back * 0.003, Vector3(long * 0.985, 0.012, 0.016), WALNUT, 0, 0.003, 0.0, Basis(ax, -back, ax.cross(-back)), 0.4)
	for i in 4:   # holes in its back, rimmed with gold
		var t := 0.2 + 0.17 * i
		FK.grp(pa, 0.5)
		var c: Vector3 = shell.call(t, PI * 0.5, 0.0025)
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(shell.call(t + sin(a) * 0.046, PI * 0.5 + cos(a) * (0.17 + 0.05 * i), 0.0025))
		for j in 14:
			FK.tri(pa, [c, Color(0.05, 0.035, 0.03, 1.0), Vector2.ZERO], [ring[j], Color(0.05, 0.035, 0.03, 1.0), Vector2.ZERO], [ring[(j + 1) % 14], Color(0.05, 0.035, 0.03, 1.0), Vector2.ZERO], back)
		_rod(g, ring, 0.0045, 5, GILT, back, true)

	# the column: a turned foot in a ring of leaves, flutes, a capital, the crown, a halo over it
	var col := COLUMN
	_turned(g, col, [[0.058, 0.196, GILT], [0.058, 0.214, null, true], [0.046, 0.222], [0.052, 0.238], [0.044, 0.252], [0.034, 0.262, null, true], [0.0335, 0.338], [0.0265, 0.343]], 20)
	FK.into(g, Transform3D(Basis(), col), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0315, 0.335, GILT], [0.031, 0.6], [0.0275, 1.4]], 40, 0.3, func(_v: float, a: float) -> float: return 1.0 - 0.1 * pow(0.5 + 0.5 * cos(a * 10.0), 0.8)))
	_turned(g, col, [[0.0235, 1.384, GILT], [0.036, 1.392], [0.036, 1.4, null, true], [0.0295, 1.408], [0.031, 1.45], [0.04, 1.492], [0.052, 1.515, null, true], [0.058, 1.52], [0.058, 1.532, null, true], [0.046, 1.54], [0.046, 1.6, null, true],
			[0.056, 1.606], [0.056, 1.618, null, true], [0.043, 1.624], [0.047, 1.652], [0.044, 1.668], [0.028, 1.684], [0.01, 1.69], [0.007, 1.735], [0.0, 1.737]], 20)
	for i in 8:
		var b := Basis(Vector3.UP, TAU * (i + 0.5) / 8.0)
		var o := b * Vector3.BACK
		_feather(g, col + o * 0.031 + Vector3(0, 0.256, 0), Vector3.UP, o, 0.092, 0.034, 0.007, 0.0, GILT, 0.024)
		_feather(g, col + o * 0.0275 + Vector3(0, 1.412, 0), Vector3.UP, o, 0.098, 0.034, 0.008, 0.0, GILT, 0.044)
		_feather(g, col + o * 0.046 + Vector3(0, 1.612, 0), (o * 0.3 + Vector3.UP).normalized(), o, 0.088, 0.03, 0.006, 0.0, GILT)
		_ball(g, col + o * 0.0735 + Vector3(0, 1.698, 0), 0.0075, GILT, 4, 6)
	_hoop(g, col + Vector3(0, 1.735, 0), Vector3(0.16, 1.0, 0.1).normalized(), 0.05, 0.0062, 22, 6, GILT)
	_rod(g, [col + Vector3(-0.049, 1.7425, 0), col + Vector3(0, 1.733, 0), col + Vector3(0.049, 1.7265, 0)], 0.0028, 5, GILT)

	# the neck
	var line := FK.curve([[0.61, 1.565], [0.69, 1.577], [0.8, 1.545], [0.92, 1.462], [1.05, 1.385], [1.17, 1.35], [1.275, 1.35], [1.36, 1.333], [1.42, 1.286]], 3)   # (1 m to the right: curve() is for a lathe, its first number never under 0)
	var pts := []
	var hh := []
	var tt := []
	for i in line.size():
		var v := float(i) / (line.size() - 1)
		pts.append(Vector3(line[i][0] - 1.0, line[i][1], 0))
		hh.append(lerpf(0.036, 0.043, smoothstep(0.0, 0.25, v)) + 0.01 * smoothstep(0.7, 1.0, v))
		tt.append(lerpf(0.018, 0.047, smoothstep(0.84, 1.0, v)))
	_beam(wd, pts, hh, tt, 0.006, WALNUT)
	# a brass plate on each side of it, a vine cut in it, a pin to every string
	var from := 2
	var to := 20
	for sg: float in [-1.0, 1.0]:
		var rows := [[], [], [], []]
		var along := 0.0
		for i in range(from, to + 1):
			var t: Vector3 = ((pts[i + 1] as Vector3) - pts[i - 1]).normalized()
			var n := Vector3(-t.y, t.x, 0)
			if i > from:
				along += (pts[i] as Vector3).distance_to(pts[i - 1])
			for e in 4:
				var o: float = [-0.031, -0.0295, 0.0145, 0.016][e]
				var z: float = tt[i] + (0.0042 if e == 1 or e == 2 else -0.001)
				rows[e].append([(pts[i] as Vector3) + n * o + Vector3(0, 0, sg * z), BRASS, Vector2(along, [-1.05, -1.0, 1.0, 1.05][e])])
		for e in 3:
			FK.grp(g, 1.3)
			for i in to - from:
				FK.quad(g, rows[e][i], rows[e][i + 1], rows[e + 1][i + 1], rows[e + 1][i], [Vector3(0, -1, sg * 0.3), Vector3(0, 0, sg), Vector3(0, 1, sg * 0.3)][e])
		for i: int in [0, to - from]:
			FK.grp(g, 0.3)
			FK.quad(g, rows[0][i], rows[1][i], rows[2][i], rows[3][i], Vector3(-1 if i == 0 else 1, 0, 0))
		var wx := Vector3(cos(0.3), 0, sg * sin(0.3))
		_wing(g, Vector3(-0.365, 1.558, sg * 0.03), wx, Vector3.UP, 0.245, 7, -0.34, 0.7, GILT, 5, 6)
		_turned(g, Vector3(0.402, 1.302, sg * 0.041), [[0.036, 0.0, GILT], [0.0375, 0.005], [0.033, 0.0085], [0.026, 0.007, null, true], [0.022, 0.0115], [0.0135, 0.0125], [0.0115, 0.0175], [0.0, 0.0205]], 16, Vector3(0, 0, sg))   # (a boss on the scroll)
	for i in 24:
		var f := i / 23.0
		var foot := s0 + ax * long * lerpf(0.045, 0.95, f)
		var x := lerpf(-0.325, 0.315, f)
		var y := 0.0
		for j in pts.size() - 1:
			if x >= pts[j].x and x <= pts[j + 1].x:
				y = lerpf(pts[j].y, pts[j + 1].y, (x - pts[j].x) / (pts[j + 1].x - pts[j].x))
				break
		var head := Vector3(x, y - 0.012, 0)
		var r := lerpf(0.0024, 0.0013, f)
		var tone := PEACOCK.lightened(0.05) if i % 7 == 3 else (Color(0.16, 0.13, 0.12, 1.0) if i % 7 == 6 else IVORY)
		_string(FK.s(k, "strings__harp"), i, foot - back * 0.006, head, r, _al(BRASS, 0.0) if i < 7 else tone)
		for sg: float in [-1.0, 1.0]:
			_turned(g, head + Vector3(0, 0.0045 if i % 2 == 0 else -0.0045, sg * 0.021), [[0.0042, 0.0, GILT], [0.0036, 0.009], [0.0, 0.0105]], 5, Vector3(0, 0, sg))


# (in 8 lengths, so that it can bend, and with its number: harp_strings.gd)
static func _string(st: SurfaceTool, number: int, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	FK.sheet(st, 8, 3, func(i: int, j: int) -> Array:
		var an := TAU * (j % 3) / 3.0
		return [a.lerp(b, i / 8.0) + Vector3(cos(an) * r, 0, sin(an) * r), col, Vector2(j / 3.0, i / 8.0)], true, number)


# A leaf in low relief on a face looking along xf's z, pointing to sg's side.
static func _relief(st: SurfaceTool, xf: Transform3D, at: Vector2, sg: float, long: float, col: Color) -> void:
	_feather(st, xf * Vector3(at.x, at.y, 0.0), xf.basis * Vector3(sg, 0, 0), xf.basis.z, long, 0.024, 0.006, 0.0, col)


# ---------------------------------------------------------------- the instrument case

const SQ := 3.2   # how square its section is

# [half its width, the height, half its depth] from the foot to the head of it
const CASE := [[0.15, 0.02, 0.106], [0.182, 0.045, 0.12], [0.205, 0.105, 0.129], [0.2135, 0.19, 0.133], [0.205, 0.295, 0.133], [0.172, 0.405, 0.13], [0.137, 0.495, 0.127], [0.128, 0.57, 0.126], [0.141, 0.65, 0.124],
	[0.163, 0.735, 0.121], [0.165, 0.805, 0.117], [0.143, 0.875, 0.11], [0.101, 0.935, 0.1], [0.072, 0.99, 0.092], [0.0615, 1.06, 0.086], [0.0685, 1.135, 0.083], [0.0735, 1.185, 0.08], [0.06, 1.232, 0.064], [0.0, 1.25, 0.0]]

static var _rows := []   # [[half width, height, half depth], ...]: CASE, drawn smooth


static func _half(y: float) -> Vector4:   # (half width, half depth, how much each grows a meter up)
	for i in _rows.size() - 1:
		if y <= _rows[i + 1][1] or i == _rows.size() - 2:
			var a: Array = _rows[i]
			var b: Array = _rows[i + 1]
			var h: float = b[1] - a[1]
			var f: float = clampf((y - a[1]) / h, 0.0, 1.0)
			return Vector4(lerpf(a[0], b[0], f), lerpf(a[2], b[2], f), (b[0] - a[0]) / h, (b[2] - a[2]) / h)
	return Vector4.ZERO


# On its skin at height y, a round it (0: +x, PI / 2: the front), `up` off it.
static func _skin(y: float, a: float, up: float) -> Vector3:
	var h := _half(y)
	var c := cos(a)
	var s := sin(a)
	var u := signf(c) * pow(absf(c), 2.0 / SQ)
	var v := signf(s) * pow(absf(s), 2.0 / SQ)
	var p := Vector3(u * h.x, y, v * h.y)
	if up == 0.0:
		return p
	var hx := maxf(h.x, 0.004)
	var hy := maxf(h.y, 0.004)
	var n := Vector3(signf(u) * pow(absf(u), SQ - 1.0) / hx, -(pow(absf(u), SQ) * h.z / hx + pow(absf(v), SQ) * h.w / hy), signf(v) * pow(absf(v), SQ - 1.0) / hy).normalized()
	return p + n * up


static func _case(k: Dictionary) -> void:
	var sk := FK.s(k, "x_leather")
	var g := FK.s(k, "x_gilt")
	var pl := FK.s(k, "x_plastic")
	var pa := FK.s(k, "cp_paper")
	if _rows.is_empty():
		var fine := FK.curve(CASE.map(func(e: Array) -> Array: return [e[0], e[1]]), 2)
		for e: Array in fine:
			var j := 0
			while j < CASE.size() - 2 and e[1] > CASE[j + 1][1]:
				j += 1
			_rows.append([e[0], e[1], lerpf(CASE[j][2], CASE[j + 1][2], (e[1] - CASE[j][1]) / (CASE[j + 1][1] - CASE[j][1]))])
	var around := 26
	FK.sheet(pa, _rows.size() - 1, around, func(i: int, j: int) -> Array:
		var a := TAU * (j % around) / around
		return [_skin(_rows[i][1], a, 0.0), CLOTH, Vector2(TAU * j / around * 0.17, _rows[i][1])], true, 0.3)
	FK.grp(pa, 0.3)
	for j in range(1, around - 1):
		FK.tri(pa, [_skin(0.02, 0.0, 0.0), CLOTH, Vector2.ZERO], [_skin(0.02, TAU * j / around, 0.0), CLOTH, Vector2.ZERO], [_skin(0.02, TAU * (j + 1) / around, 0.0), CLOTH, Vector2.ZERO], Vector3.DOWN)
	# two feet across under it, shod with brass: they carry it upright
	for sx: float in [-1.0, 1.0]:
		F.board(pl, Vector3(sx * 0.112, 0.0135, 0), Vector3(0.036, 0.024, 0.318), RUBBER, 2, 0.004, 0.0, Basis(), 0.3)
		for sz: float in [-1.0, 1.0]:
			F.board(g, Vector3(sx * 0.112, 0.0135, sz * 0.158), Vector3(0.0395, 0.027, 0.034), BRASS, 0, 0.005, 0.0, Basis(), 0.3)

	# the seam where it opens: a brass strip all round with the join down its middle
	var path := []
	for i in _rows.size():
		path.append(Vector2(_rows[i][0], _rows[i][1]))
	for i in range(_rows.size() - 2, -1, -1):
		path.append(Vector2(-_rows[i][0], _rows[i][1]))
	var sect := [Vector2(-0.0115, -0.004), Vector2(-0.0105, 0.0032), Vector2(-0.002, 0.0038), Vector2(0.0, 0.0008), Vector2(0.002, 0.0038), Vector2(0.0105, 0.0032), Vector2(0.0115, -0.004)]
	var skirt := []
	for i in path.size():
		var t: Vector2 = ((path[mini(i + 1, path.size() - 1)] as Vector2) - path[maxi(i - 1, 0)]).normalized()
		skirt.append(Vector2(t.y, -t.x))
	for s in 6:
		FK.grp(g, 0.3)
		var a: Vector2 = sect[s]
		var b: Vector2 = sect[s + 1]
		for i in path.size() - 1:
			var q := []
			for e: Array in [[i, a], [i + 1, a], [i + 1, b], [i, b]]:
				var p: Vector2 = path[e[0]] + skirt[e[0]] * e[1].y
				q.append([Vector3(p.x, p.y, e[1].x), BRASS, Vector2(i * 0.04, e[1].x)])
			var n: Vector2 = (skirt[i] + skirt[i + 1]) * 0.5 * (b.x - a.x)
			FK.quad(g, q[0], q[1], q[2], q[3], Vector3(n.x, n.y, a.y - b.y))

	# hardware on the seam: +x opens, -x is hinged. A frame's x runs across the seam, y up it, z out.
	var frame := func(y: float, sg: float) -> Transform3D:
		var h := _half(y)
		var n := Vector3(sg, -h.z, 0).normalized()
		var t := Vector3(-n.y, n.x, 0) * sg
		return Transform3D(Basis(t.cross(n), t, n), Vector3(sg * h.x, y, 0))
	for y: float in [0.24, 0.76, 1.06]:
		var fr: Transform3D = frame.call(y, 1.0)
		F.board(g, fr * Vector3(0, 0, 0.0045), Vector3(0.044, 0.05, 0.005), BRASS, 1, 0.0015, 0.0, fr.basis, 0.3)
		F.board(g, fr * Vector3(-0.003, 0, 0.0095), Vector3(0.028, 0.032, 0.007), GILT, 1, 0.0025, 0.0, fr.basis, 0.5)
		_turned(g, fr * Vector3(0.017, -0.017, 0.0095), [[0.0038, 0.0, BRASS], [0.0038, 0.034], [0.0, 0.0345]], 7, fr.basis.y)
	for y: float in [0.2, 0.76, 1.06]:
		var fr: Transform3D = frame.call(y, -1.0)
		F.board(g, fr * Vector3(0, 0, 0.004), Vector3(0.04, 0.04, 0.004), BRASS, 1, 0.0012, 0.0, fr.basis, 0.3)
		_turned(g, fr * Vector3(0, -0.022, 0.0075), [[0.0, -0.0015, GILT], [0.0052, 0.0], [0.0052, 0.044], [0.0, 0.0455]], 8, fr.basis.y)

	# the handle, in its waist
	var y0 := 0.475
	var y1 := 0.635
	var grip := []
	var rad := []
	for i in 9:
		var u := i / 8.0
		var y := lerpf(y0, y1, u)
		grip.append(Vector3(_half(y).x + 0.012 + 0.036 * pow(sin(PI * u), 0.5), y, 0))
		rad.append(Vector2(lerpf(0.0075, 0.0125, sin(PI * u)), lerpf(0.0045, 0.0085, sin(PI * u))))
	_rod(sk, grip, rad, 8, Color(0.2, 0.115, 0.07, 1.0), Vector3.BACK)
	for y: float in [y0, y1]:
		var fr: Transform3D = frame.call(y, 1.0)
		F.board(g, fr * Vector3(0, 0, 0.0045), Vector3(0.034, 0.034, 0.0055), BRASS, 1, 0.0015, 0.0, fr.basis, 0.3)
		_hoop(g, fr * Vector3(0, 0, 0.0115), Vector3.UP, 0.0095, 0.0024, 10, 5, GILT)

	# brass on the four corners it stands on
	for q in 4:
		var mid := PI * 0.25 + PI * 0.5 * q
		var patch := func(i: int, j: int, up: float) -> Array:
			var v := i / 5.0
			var y := lerpf(0.021, 0.118, v)
			var a := mid + (j / 3.0 - 1.0) * 0.42 * sqrt(maxf(1.0 - v * v * 0.96, 0.0))
			return [_skin(y, a, up), BRASS, Vector2(a * 0.17, y)]
		FK.sheet(g, 5, 6, func(i: int, j: int) -> Array: return patch.call(i, j, 0.0028), true, 0.3)
		for side in 3:
			FK.grp(g, 0.3)
			for i in (6 if side == 2 else 5):
				var e0: Array = [i, 0] if side == 0 else ([i, 6] if side == 1 else [5, i])
				var e1: Array = [i + 1, 0] if side == 0 else ([i + 1, 6] if side == 1 else [5, i + 1])
				var p0: Array = patch.call(e0[0], e0[1], 0.0028)
				var p1: Array = patch.call(e1[0], e1[1], 0.0028)
				var out: Vector3 = p0[0] - (patch.call(2, 3, 0.0028)[0] as Vector3)
				FK.quad(g, p0, p1, patch.call(e1[0], e1[1], -0.002), patch.call(e0[0], e0[1], -0.002), out)
		for e: Vector2 in [Vector2(0.04, -0.27), Vector2(0.04, 0.27), Vector2(0.098, 0.0)]:
			var at := _skin(e.x, mid + e.y, 0.0022)
			_turned(g, at, [[0.0048, 0.0, GILT], [0.0, 0.0032]], 6, (_skin(e.x, mid + e.y, 0.01) - at).normalized())

	# where it has been: a star, a cloud, a halo
	_sticker(pa, Vector2(0.062, 0.245), Vector2(0.066, 0.066), -0.22, 1.0, Color(0.07, 0.19, 0.3, 0.25), 0.21)
	_sticker(pa, Vector2(-0.028, 0.765), Vector2(0.076, 0.058), 0.18, 1.0, Color(0.36, 0.62, 0.68, 0.5), 0.63)
	_sticker(pa, Vector2(-0.075, 0.33), Vector2(0.05, 0.05), 0.35, 1.0, Color(0.05, 0.34, 0.35, 0.75), 0.44)
	_sticker(pa, Vector2(0.04, 0.3), Vector2(0.07, 0.053), -0.15, -1.0, Color(0.36, 0.62, 0.68, 0.5), 0.82)


# A round sticker on the case's front (face 1) or back (-1), its half sizes r, turned by `turn`.
static func _sticker(st: SurfaceTool, c: Vector2, r: Vector2, turn: float, face: float, col: Color, seed: float) -> void:
	FK.sheet(st, 3, 24, func(i: int, j: int) -> Array:
		var a := TAU * (j % 24) / 24.0
		var q := Vector2(cos(a), sin(a)) * i / 3.0
		var p := c + (q * r).rotated(turn)
		var h := _half(p.y)
		var z := h.y * pow(1.0 - pow(absf(p.x) / h.x, SQ), 1.0 / SQ) + 0.002
		return [Vector3(p.x * face, p.y, z * face), col, q], true, seed)


# ---------------------------------------------------------------- the hat box

# A drum of straight sides about the y axis, prof [[radius, height, new group?], ...], traced up the outside and in over the top; each of
# its n faces in one color: paint(i, j).
static func _drum(st: SurfaceTool, prof: Array, n: int, paint: Callable) -> void:
	FK.grp(st, 0.3)
	for i in prof.size() - 1:
		if i > 0 and prof[i].size() > 2:
			FK.grp(st, 0.3)
		var a: Array = prof[i]
		var b: Array = prof[i + 1]
		for j in n:
			var q := []
			var c: Color = paint.call(i, j)
			for e: Array in [[a, j], [a, j + 1], [b, j + 1], [b, j]]:
				var an := TAU * (int(e[1]) % n) / n
				q.append([Vector3(cos(an) * e[0][0], e[0][1], sin(an) * e[0][0]), c, Vector2(an * 0.24, e[0][1])])
			var m := TAU * (j + 0.5) / n
			var out := Vector3(cos(m) * (b[1] - a[1]), a[0] - b[0], sin(m) * (b[1] - a[1]))
			if float(b[0]) < 0.0001:
				FK.tri(st, q[0], q[1], q[2], out)
			elif float(a[0]) < 0.0001:
				FK.tri(st, q[0], q[2], q[3], out)
			else:
				FK.quad(st, q[0], q[1], q[2], q[3], out)


static func _hat_box(k: Dictionary) -> void:
	var pa := FK.s(k, "cp_paper")
	var c := FK.s(k, "x_bullion")
	const N := 40
	var stripe := func(_i: int, j: int) -> Color: return PEACOCK if (j / 2) % 2 == 0 else IVORY
	_drum(pa, [[0.0, 0.0], [0.2335, 0.0, true], [0.2335, 0.268]], N, stripe)
	_drum(pa, [[0.2325, 0.25], [0.2455, 0.25, true], [0.2455, 0.327], [0.2375, 0.336, true], [0.194, 0.338], [0.1875, 0.3381], [0.0, 0.3395]], N, func(i: int, j: int) -> Color:
		return PEACOCK if i < 3 else (IVORY if i == 3 else (GOLD_INK if i == 4 else stripe.call(i, j))))
	var cord := Color(0.95, 0.72, 0.3, -1.0)
	_hoop(c, Vector3(0, 0.2535, 0), Vector3.UP, 0.246, 0.0045, 30, 4, cord)
	# the cord it is carried by: out of the lid on one side, over the top, in at the other, tied in a bow
	var over := []
	for e: Vector2 in [Vector2(0.247, 0.29), Vector2(0.2535, 0.312), Vector2(0.2495, 0.337), Vector2(0.232, 0.3455), Vector2(0.13, 0.3465), Vector2(0.0, 0.348)]:
		over.append(Vector3(e.x, e.y, 0))
	for i in range(4, -1, -1):
		over.append(Vector3(-over[i].x, over[i].y, 0))
	_rod(c, over, 0.0055, 5, cord, Vector3.BACK)
	for sg: float in [-1.0, 1.0]:
		_ball(c, Vector3(sg * 0.248, 0.286, 0), 0.0095, _al(cord, 0.1), 4, 6)
		var bow := []
		for i in 12:   # a loop of the bow: out, round and back into the knot
			var a := TAU * i / 11.0
			var out := 0.5 - 0.5 * cos(a)
			bow.append(Vector3(sg * (0.004 + 0.112 * out), 0.353 + 0.034 * sin(PI * out * 0.8), 0.04 * sin(a) * sqrt(out) + 0.026 * out))
		_rod(c, bow, 0.005, 5, cord, Vector3.UP)
		var tail := [Vector3(sg * 0.004, 0.353, 0.004), Vector3(sg * 0.03, 0.352, 0.036), Vector3(sg * 0.052, 0.3445, 0.078), Vector3(sg * 0.082, 0.344, 0.104)]
		_rod(c, tail, 0.0046, 5, cord, Vector3.UP)
		_turned(c, tail[3], [[0.0046, 0.0, _al(cord, 0.05)], [0.0085, 0.005], [0.006, 0.011], [0.01, 0.034], [0.0, 0.035]], 6, (tail[3] - tail[2]).normalized())
	_ball(c, Vector3(0, 0.354, 0.002), 0.0125, _al(cord, 0.12), 5, 8)
