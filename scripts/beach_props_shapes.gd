# The shapes of the beach things (beach_props.gd): a lounger, a surfboard in its stand, a swim ring, a cooler, a stack of towels, a
# beach bag. Each is one bag of triangles of one material (beach_props_shaders.gd). Metres, front +z, up y.
extends RefCounted

const S = preload("res://scripts/winter_shapes.gd")   # (Bag, skin, tube, turn, egg, smooth)
const M = preload("res://scripts/beach_props_shaders.gd")

const TEAK := Color(0.83, 0.62, 0.38)
const BRASS := Color(0.98, 0.74, 0.34)
const STEEL := Color(0.8, 0.82, 0.85)
const ORANGE := Color(0.93, 0.265, 0.12)
const WHITE := Color(0.965, 0.945, 0.895)
const TURQ := Color(0.045, 0.62, 0.65)
const DEEP := Color(0.03, 0.29, 0.38)
const TAN := Color(0.62, 0.34, 0.16)
const STRAW := Color(0.9, 0.73, 0.45)
const X := Vector3.RIGHT
const Y := Vector3.UP


static func build(id: String) -> S.Bag:
	match id:
		"beach_lounger": return lounger()
		"beach_surfboard": return surfboard()
		"beach_ring": return ring()
		"beach_cooler": return cooler()
		"beach_towels": return towels()
	return basket()


# ---------------------------------------------------------------- tools

static func at(x: float, y: float, z: float, bas := Basis()) -> Transform3D:
	return Transform3D(bas, Vector3(x, y, z))


# Its y axis along `d` (for what is turned round something that doesn't stand up).
static func along(d: Vector3, p: Vector3) -> Transform3D:
	d = d.normalized()
	var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Y).normalized()
	return Transform3D(Basis(x, d, x.cross(d)), p)


# A board with its edges broken: full size s, its grain along its longest side. 44 triangles.
static func board(b: S.Bag, xf: Transform3D, s: Vector3, e: float, kind: String, col: Color, seed := 0.0, gloss := 0.0) -> void:
	var h := s * 0.5
	var l := s.max_axis_index()
	var c := M.ink(kind, col)
	var worn := M.ink(kind, col.lightened(0.12))
	var pt := func(ax: int, sg: Vector3) -> Vector3:
		var p := sg * (h - Vector3.ONE * e)
		p[ax] = sg[ax] * h[ax]
		return p
	var v := func(p: Vector3, n: Vector3, ax: int, edge: bool) -> Array:
		var uv := Vector2(100.0 + p[(l + 1) % 3], p[(l + 2) % 3]) if ax == l else Vector2(p[l], p[3 - ax - l] + ax * 0.31)
		return [xf * p, (xf.basis * n).normalized(), worn if edge else c, uv, Vector2(seed, gloss if kind == "plastic" else (1.0 if edge else 0.0))]
	for ax in 3:
		var i := (ax + 1) % 3
		var j := (ax + 2) % 3
		for sg: float in [1.0, -1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var q := []
			for o: Array in [[1, 1], [1, -1], [-1, -1], [-1, 1]]:
				var k := n
				k[i] = o[0]
				k[j] = o[1]
				q.append(v.call(pt.call(ax, k), n, ax, false))
			b.quad(q[0], q[1], q[2], q[3])
		for si: float in [1.0, -1.0]:   # the four edges running along this axis
			for sj: float in [1.0, -1.0]:
				var n := Vector3.ZERO
				n[i] = si
				n[j] = sj
				var k0 := n
				var k1 := n
				k0[ax] = 1.0
				k1[ax] = -1.0
				var f := i if i != l else j
				b.quad(v.call(pt.call(i, k0), n, f, true), v.call(pt.call(i, k1), n, f, true), v.call(pt.call(j, k1), n, f, true), v.call(pt.call(j, k0), n, f, true))
	for x: float in [1.0, -1.0]:
		for y: float in [1.0, -1.0]:
			for z: float in [1.0, -1.0]:
				var n := Vector3(x, y, z)
				var f := (l + 1) % 3
				b.tri(v.call(pt.call(0, n), n, f, true), v.call(pt.call(1, n), n, f, true), v.call(pt.call(2, n), n, f, true))


# A shape sawn out of a plank: poly in xf's x (the grain) and y, th thick along its z, edges broken by e. Corners softer than `soft`
# are rounded in the shading.
static func cut(b: S.Bag, xf: Transform3D, poly: Array, th: float, e: float, kind: String, col: Color, uv2 := Vector2.ZERO, soft := 0.7) -> void:
	var n := poly.size()
	var area := 0.0
	for i in n:
		area += (poly[i] as Vector2).cross(poly[(i + 1) % n])
	if area < 0.0:
		poly = poly.duplicate()
		poly.reverse()
	var en := []
	for i in n:
		var d: Vector2 = ((poly[(i + 1) % n] as Vector2) - poly[i]).normalized()
		en.append(Vector2(d.y, -d.x))
	var inner := PackedVector2Array()
	for i in n:
		var a: Vector2 = en[(i - 1 + n) % n]
		var vn: Vector2 = (a + (en[i] as Vector2)).normalized()
		inner.append((poly[i] as Vector2) - vn * e / maxf(vn.dot(en[i]), 0.45))
	var c := M.ink(kind, col)
	var worn := M.ink(kind, col.lightened(0.12))
	var ev := Vector2(uv2.x, 1.0) if kind == "paint" else uv2
	var t := Geometry2D.triangulate_polygon(inner)
	var h := th * 0.5
	for sg: float in [1.0, -1.0]:
		var nn := (xf.basis * Vector3(0, 0, sg)).normalized()
		for i in range(0, t.size(), 3):
			var q := []
			for k in 3:
				var p := inner[t[i + k]]
				q.append([xf * Vector3(p.x, p.y, sg * h), nn, c, p, uv2])
			b.tri(q[0], q[1], q[2])
	for i in n:
		var j := (i + 1) % n
		var o: Vector2 = en[i]
		var ni: Vector2 = (o + en[(i - 1 + n) % n]).normalized() if o.dot(en[(i - 1 + n) % n]) > soft else o
		var nj: Vector2 = (o + en[j]).normalized() if o.dot(en[j]) > soft else o
		var pi: Vector2 = poly[i]
		var pj: Vector2 = poly[j]
		var v := func(p: Vector2, z: float, nr: Vector2, nz: float) -> Array:
			return [xf * Vector3(p.x, p.y, z), (xf.basis * Vector3(nr.x, nr.y, nz)).normalized(), worn if nz != 0.0 else c, Vector2(p.x + 0.4 * p.y, p.y * 0.3 + z + 0.7), ev]
		b.quad(v.call(pi, h - e, ni, 0.0), v.call(pj, h - e, nj, 0.0), v.call(pj, e - h, nj, 0.0), v.call(pi, e - h, ni, 0.0))
		for sg: float in [1.0, -1.0]:
			b.quad(v.call(inner[i], sg * h, ni, sg), v.call(inner[j], sg * h, nj, sg), v.call(pj, sg * (h - e), nj, sg), v.call(pi, sg * (h - e), ni, sg))


# Points of a smooth line through pts (Vector2).
static func curve(pts: Array, n := 4) -> Array:
	var out := []
	for p: Vector3 in S.smooth(pts.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 0)), n):
		out.append(Vector2(p.x, p.y))
	return out


# Skins stacked up a rounded box: rows [half x, half z, corner radius, y, color], going up the outside; half x 0 closes it in the middle.
# uv(p, how far round 0..1, row) -> [uv, uv2]. bend moves a corner after all is said.
static func loft(b: S.Bag, xf: Transform3D, rows: Array, k: int, uv := Callable(), bend := Callable()) -> void:
	var g := []
	for i in rows.size():
		var r: Array = rows[i]
		var rad: float = minf(r[2], minf(r[0], r[1]))
		var pts := []
		for q in 4:
			var sx: float = [1.0, -1.0, -1.0, 1.0][q]
			var sz: float = [-1.0, -1.0, 1.0, 1.0][q]
			for m in k + 1:
				var a := PI * 0.5 * (q + float(m) / k)
				pts.append(Vector3(sx * (float(r[0]) - rad) + cos(a) * rad, r[3], sz * (float(r[1]) - rad) - sin(a) * rad) if float(r[0]) > 0.0 else Vector3(0, r[3], 0))
		pts.append(pts[0])
		var row := []
		for j in pts.size():
			var p: Vector3 = pts[j]
			var u: Array = uv.call(p, float(j) / (pts.size() - 1), i) if uv.is_valid() else [Vector2(p.x + p.z, p.y), Vector2.ZERO]
			row.append([xf * (bend.call(p) if bend.is_valid() else p), r[4], u[0], u[1]])
		g.append(row)
	S.skin(b, g, false, true)


# A stuffed or folded thing drawn along a line: rows [middle, way up, half width, section scale up, scale down], sec [[x -1..1, height -1..1], ...]
# round it (a sixth entry in a row: its cloth runs that many times longer than its middle line, round a fold), uv(x in metres, run, row, col) -> [color, uv, uv2]. Its ends pinch shut where the scales are 0.
static func pad(b: S.Bag, xf: Transform3D, rows: Array, sec: Array, uv: Callable, high := Callable()) -> void:
	var g := []
	var run := 0.0
	for i in rows.size():
		var r: Array = rows[i]
		if i > 0:
			run += (r[0] as Vector3).distance_to(rows[i - 1][0]) * (float(r[5]) if r.size() > 5 else 1.0)
		var row := []
		for j in sec.size() + 1:
			var s: Array = sec[j % sec.size()]
			var hh: float = float(s[1]) * (float(r[3]) if float(s[1]) > 0.0 else float(r[4]))
			if high.is_valid():
				hh = high.call(i, float(s[0]), hh)
			var x: float = (signf(s[0]) if absf(s[0]) > 0.98 and float(r[3]) + float(r[4]) == 0.0 else float(s[0])) * float(r[2])
			var u: Array = uv.call(x, run, i, j % sec.size())
			row.append([xf * ((r[0] as Vector3) + X * x + (r[1] as Vector3) * hh), u[0], u[1], u[2]])
		g.append(row)
	S.skin(b, g, false, true)


# A rolled towel lying along xf's x: half length hl, radius r, pattern k; its outer edge lies on it as a lip, its layers show at the ends.
static func roll(b: S.Bag, xf: Transform3D, hl: float, r: float, k: int, end: Color, n := 22) -> void:
	const LIP := 0.009
	var pt := func(x: float, f: float, j: int, shrink := 0.0) -> Array:
		var a := TAU * j / n
		var rr := (r - LIP + LIP * j / n - shrink) * f
		return [Vector3(x, cos(a) * rr, sin(a) * rr), a, rr]
	var g := []
	for e: Array in [[-hl, 0.007], [-hl + 0.004, 0.0025], [-hl + 0.014, 0.0], [-hl * 0.35, -0.0015], [hl * 0.35, -0.0015], [hl - 0.014, 0.0], [hl - 0.004, 0.0025], [hl, 0.007]]:
		var row := []
		for j in n + 1:
			var p: Array = pt.call(e[0], 1.0, j, e[1])
			row.append([xf * (p[0] as Vector3), M.ink("terry"), Vector2(e[0], float(p[1]) * r), Vector2(k, 0)])
		g.append(row)
	S.skin(b, g)
	var nz := (xf.basis * Vector3(0, 0, 1)).normalized()
	for i in g.size() - 1:
		var q := []
		for c: Array in [g[i][n], g[i + 1][n], g[i + 1][0], g[i][0]]:
			q.append([c[0], nz, c[1], c[2], c[3]])
		b.quad(q[0], q[1], q[2], q[3])
	for sg: float in [-1.0, 1.0]:
		var gg := []
		for f: float in [0.0, 0.3, 0.68, 1.0]:
			var row := []
			for j in n + 1:
				var p: Array = pt.call(sg * (hl + 0.007 * (1.0 - f)), f, j, 0.007)
				var v: Vector3 = p[0]
				row.append([xf * v, M.ink("roll", end), Vector2(v.y, v.z), Vector2(k, 0)])
			gg.append(row)
		if sg > 0.0:
			gg.reverse()
		_pole_skin(b, gg, (xf.basis * Vector3(sg, 0, 0)).normalized())


# A nearly flat round face, all of it facing n.
static func _pole_skin(b: S.Bag, g: Array, n: Vector3) -> void:
	for i in g.size() - 1:
		for j in g[0].size() - 1:
			var q := []
			for c: Array in [g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]]:
				q.append([c[0], n, c[1], c[2], c[3]])
			b.quad(q[0], q[1], q[2], q[3])


# A domed bolt head on a washer, standing out along d.
static func bolt(b: S.Bag, p: Vector3, d: Vector3, r: float, col := BRASS, n := 8) -> void:
	S.turn(b, along(d, p), [[r, -0.004], [r, 0.002], [r * 0.72, r * 0.42], [0.0, r * 0.6]], n, M.ink("metal", col), Vector2.ZERO)


static func rod(b: S.Bag, a: Vector3, c: Vector3, r: float, kind: String, col: Color, n := 6, uv2 := Vector2.ZERO) -> void:
	S.tube(b, [a, c], r, M.ink(kind, col), n, uv2)


# ---------------------------------------------------------------- the lounger

const SEAT := 0.364        # the top of its slats
const HEAD := 0.7          # how much of the cushion lies on the back


static func lounger() -> S.Bag:
	var b := S.Bag.new()
	var wheel_y := 0.088
	for sx: float in [-1.0, 1.0]:
		board(b, at(sx * 0.3, 0.315, 0), Vector3(0.034, 0.07, 1.86), 0.004, "wood", TEAK, 0.31 + 0.2 * sx)
		# at the head: a leg outside the rail, leaning out, and its brace; at the foot: one inside it, down to the axle
		var lean := Basis(X, 0.13)
		board(b, at(sx * 0.33, 0.1705, -0.735, lean), Vector3(0.034, 0.335, 0.056), 0.004, "wood", TEAK.darkened(0.06), 0.4 + 0.1 * sx)
		board(b, at(sx * 0.3, 0.212, -0.63, Basis(X, 0.85)), Vector3(0.026, 0.25, 0.034), 0.003, "wood", TEAK.lightened(0.05), 0.7 + 0.1 * sx)
		board(b, at(sx * 0.27, 0.2, 0.72), Vector3(0.034, 0.288, 0.062), 0.004, "wood", TEAK.darkened(0.06), 0.15 + 0.1 * sx)
		board(b, at(sx * 0.27, 0.22, 0.625, Basis(X, -0.8)), Vector3(0.026, 0.24, 0.034), 0.003, "wood", TEAK.lightened(0.05), 0.55 + 0.1 * sx)
		bolt(b, Vector3(sx * 0.347, 0.315, -0.751), X * sx, 0.0125)
		bolt(b, Vector3(sx * 0.317, 0.315, 0.72), X * sx, 0.0125)
		_wheel(b, Transform3D(Basis(Vector3.BACK, -PI * 0.5 * sx), Vector3(sx * 0.322, wheel_y, 0.72)))
		# the hinge of the back: a plate on the rail with its pin through, a strap up the back's upright
		var oct := []
		for i in 8:
			oct.append(Vector2(cos(TAU * (i + 0.5) / 8), sin(TAU * (i + 0.5) / 8)) * Vector2(0.04, 0.031))
		cut(b, at(sx * 0.3175, 0.316, -0.186, Basis(Vector3.BACK, Y, Vector3.LEFT)), oct, 0.009, 0.0015, "metal", BRASS, Vector2.ZERO, 0.99)
		bolt(b, Vector3(sx * 0.322, 0.316, -0.186), X * sx, 0.0145, BRASS.lightened(0.1), 10)
		for dz: float in [-0.027, 0.027]:
			bolt(b, Vector3(sx * 0.321, 0.316, -0.186 + dz), X * sx, 0.0042, BRASS.darkened(0.15), 6)
		# the rack its prop bar stands in
		var teeth := [Vector2(-0.875, 0.3), Vector2(-0.875, 0.36)]
		for i in 4:
			var z := -0.835 + i * 0.075
			teeth.append_array([Vector2(z, 0.37), Vector2(z + 0.012, 0.35), Vector2(z + 0.03, 0.35), Vector2(z + 0.048, 0.37)])
		teeth.append_array([Vector2(-0.545, 0.36), Vector2(-0.52, 0.3)])
		cut(b, at(sx * 0.276, 0, 0, Basis(Vector3.BACK, Y, Vector3.LEFT)), teeth, 0.022, 0.002, "wood", TEAK.lightened(0.08), Vector2(0.22, 0))
	for e: Array in [[-0.905, 0.0], [0.905, 0.3]]:
		board(b, at(0, 0.316, e[0]), Vector3(0.576, 0.058, 0.03), 0.004, "wood", TEAK.lightened(0.04), 0.62 + float(e[1]))
	board(b, at(0, 0.15, -0.758, Basis(X, 0.13)), Vector3(0.635, 0.042, 0.024), 0.003, "wood", TEAK, 0.18)
	board(b, at(0, 0.2, 0.72), Vector3(0.52, 0.04, 0.024), 0.003, "wood", TEAK, 0.48)
	rod(b, Vector3(-0.35, wheel_y, 0.72), Vector3(0.35, wheel_y, 0.72), 0.0085, "metal", STEEL)
	for i in 11:   # the seat
		board(b, at(0, SEAT - 0.009, -0.095 + i * 0.0995), Vector3(0.65, 0.018, 0.073), 0.003, "wood", TEAK.lightened([0.0, 0.12, 0.05, 0.17, 0.02, 0.1][i % 6]), 0.07 + i * 0.083)
	# the back, 45 degrees up: x across, y up along it, z out of its front
	var d := Vector3(0, 1, -1).normalized()
	var back := Transform3D(Basis(X, d, X.cross(d)), Vector3(0, SEAT, -0.165))
	for sx: float in [-1.0, 1.0]:
		board(b, back * at(sx * 0.262, 0.362, -0.032), Vector3(0.03, 0.75, 0.04), 0.004, "wood", TEAK.darkened(0.04), 0.85 + 0.1 * sx)
		board(b, back * at(sx * 0.2785, 0.085, -0.032), Vector3(0.006, 0.15, 0.022), 0.0015, "metal", BRASS)
	for i in 7:
		board(b, back * at(0, 0.062 + i * 0.097, -0.008), Vector3(0.546, 0.071, 0.016), 0.003, "wood", TEAK.lightened([0.08, 0.0, 0.14, 0.04][i % 4]), 0.11 + i * 0.13)
	var top := [Vector2(0.288, 0.05)]
	top.append_array(curve([Vector2(0.28, 0.06), Vector2(0.262, 0.033), Vector2(0.2, 0.01), Vector2(0.11, 0.014), Vector2(0.0, 0.034), Vector2(-0.11, 0.014), Vector2(-0.2, 0.01), Vector2(-0.262, 0.033), Vector2(-0.28, 0.06)], 2))
	top.append_array([Vector2(-0.288, 0.05), Vector2(-0.283, 0.0), Vector2(-0.262, -0.042), Vector2(0.262, -0.042), Vector2(0.283, 0.0)])
	cut(b, back * at(0, 0.735, -0.014), top, 0.028, 0.004, "wood", TEAK.lightened(0.06), Vector2(0.93, 0))
	# the prop bar: two arms from the back down to a rod lying in the racks
	var foot := Vector3(0, 0.359, -0.739)
	board(b, back * at(0, 0.4, -0.03), Vector3(0.52, 0.05, 0.026), 0.003, "wood", TEAK, 0.29)
	for sx: float in [-1.0, 1.0]:
		rod(b, back * Vector3(sx * 0.2, 0.4, -0.05), foot + X * sx * 0.2, 0.0065, "metal", BRASS)
		bolt(b, back * Vector3(sx * 0.2, 0.4, -0.048), back.basis * Vector3.FORWARD, 0.015)
	rod(b, foot - X * 0.284, foot + X * 0.284, 0.008, "metal", BRASS)
	_cushion(b)
	var rolled := back * at(0.012, 0.56, 0.114, Basis(Vector3.BACK, 0.02) * Basis(X, 2.4))
	roll(b, rolled, 0.205, 0.056, 0, TURQ, 20)
	for x: float in [-0.118, 0.118]:   # (two straps keep it rolled)
		S.turn(b, rolled * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x, 0, 0)), [[0.052, -0.013], [0.0605, -0.0125], [0.0615, 0.0], [0.0605, 0.0125], [0.052, 0.013]], 18, M.ink("leather", TAN), Vector2.ZERO, Vector2(0.38, 1))
	# a rope to pull it along by
	S.tube(b, S.smooth([Vector3(-0.09, 0.316, -0.905), Vector3(-0.09, 0.3, -0.93), Vector3(-0.055, 0.235, -0.94), Vector3(0.0, 0.215, -0.943), Vector3(0.055, 0.235, -0.94), Vector3(0.09, 0.3, -0.93), Vector3(0.09, 0.316, -0.905)], 2), 0.0075, M.ink("rope", Color(0.93, 0.86, 0.7)), 6, Vector2(0.0075, 0))
	return b


# Axis y, its outer side up: a rubber tire on a wooden disc, a brass hub.
static func _wheel(b: S.Bag, xf: Transform3D) -> void:
	S.turn(b, xf, [[0.062, -0.017], [0.078, -0.019], [0.0868, -0.011], [0.088, 0.0], [0.0868, 0.011], [0.078, 0.019], [0.062, 0.017]], 20, M.ink("rubber", Color(0.2, 0.19, 0.2)), Vector2.ZERO)
	for sg: float in [-1.0, 1.0]:
		var g := []
		for r: float in [0.0, 0.066]:
			var row := []
			for j in 21:
				var a := TAU * (j % 20) / 20
				var p := Vector3(cos(a) * r, sg * 0.0115, sin(a) * r)
				row.append([xf * p, M.ink("wood", TEAK.lightened(0.1)), Vector2(p.x, p.z), Vector2(0.37, 0)])
			g.append(row)
		_pole_skin(b, g, (xf.basis * Vector3(0, sg, 0)).normalized())
	S.turn(b, xf, [[0.024, 0.008], [0.023, 0.017], [0.0165, 0.019], [0.015, 0.031], [0.0, 0.034]], 10, M.ink("metal", BRASS), Vector2.ZERO)
	for i in 4:
		var a := TAU * (i + 0.5) / 4
		bolt(b, xf * Vector3(cos(a) * 0.044, 0.0115, sin(a) * 0.044), xf.basis.y, 0.005, BRASS, 6)


# Where the cushion's middle line is r metres from its top, and which way is up there.
static func _lie(r: float) -> Array:
	var d := Vector3(0, 1, -1).normalized()
	var n := X.cross(d)
	var c := Vector3(0, SEAT + 0.034, -0.137)
	const B := 0.075
	if r < HEAD - B:
		return [c + d * (HEAD - r), n]
	if r > HEAD + B:
		return [c + Vector3.BACK * (r - HEAD), Y]
	var f := (r - HEAD + B) / (2.0 * B)
	return [(c + d * B) * (1 - f) * (1 - f) + c * 2.0 * f * (1 - f) + (c + Vector3.BACK * B) * f * f, n.slerp(Y, f)]


static func _cushion(b: S.Bag) -> void:
	const L := 1.75
	const PANELS := 10
	var rows := []
	var puff := []
	rows.append(_lie(0.0) + [0.279, 0.0, 0.0])
	puff.append(0.0)
	for p in PANELS:
		for f: float in ([0.0, 0.16, 0.5, 0.84] if p > 0 else [0.05, 0.16, 0.5, 0.84]):
			var u := pow(sin(PI * f), 0.55)
			rows.append(_lie(L * (p + f) / PANELS) + [0.285, 0.031, 0.036])
			puff.append(u if p > 0 or f > 0.4 else maxf(u, 0.75))
	rows.append(_lie(L - 0.009) + [0.285, 0.031, 0.036])
	puff.append(0.6)
	rows.append(_lie(L) + [0.279, 0.0, 0.0])
	puff.append(0.0)
	var sec := [[1.0, 0.0], [0.99, 0.6], [0.93, 0.97], [0.55, 1.0], [0.0, 1.0], [-0.55, 1.0], [-0.93, 0.97], [-0.99, 0.6], [-1.0, 0.0], [-0.985, -0.7], [-0.93, -1.0], [0.93, -1.0], [0.985, -0.7]]
	pad(b, Transform3D(), rows, sec, func(x: float, run: float, i: int, j: int) -> Array:
		var crease: float = 1.0 - 0.3 * (1.0 - puff[i]) * (1.0 if absf(sec[j][0]) < 0.95 and sec[j][1] > 0.0 else 0.0)
		return [M.ink("cloth", Color.WHITE * crease), Vector2(x, run), Vector2(1, 0)]
	, func(i: int, s: float, h: float) -> float:
		return h if h <= 0.0 or absf(s) > 0.8 else lerpf(0.0235, 0.04 - 0.004 * absf(s), puff[i]))
	for h: float in [0.0205, -0.0225]:   # piping round it, above and below
		var pts := []
		for i in 23:
			var l := _lie(lerpf(0.022, L - 0.022, i / 22.0))
			pts.append((l[0] as Vector3) + (l[1] as Vector3) * h - X * 0.2835)
		var e := _lie(L - 0.002)
		var o := _lie(0.002)
		var w := []
		for i in range(22, -1, -1):
			w.append((pts[i] as Vector3) * Vector3(-1, 1, 1))
		pts.append_array([(e[0] as Vector3) + (e[1] as Vector3) * h - X * 0.266, (e[0] as Vector3) + (e[1] as Vector3) * h + X * 0.266])
		pts.append_array(w)
		pts.append_array([(o[0] as Vector3) + (o[1] as Vector3) * h + X * 0.266, (o[0] as Vector3) + (o[1] as Vector3) * h - X * 0.266])
		pts = pts.slice(11) + pts.slice(0, 11)   # (closed where it runs straight)
		S.tube(b, pts, 0.0062, M.ink("cloth", WHITE), 5, Vector2.ZERO, true)


# ---------------------------------------------------------------- the surfboard

const LONG := 1.945        # the board alone
const TAIL := 0.05         # its tail's height


# [half width, half thickness, how far forward] at f (0 tail, 1 nose).
static func _shape(f: float) -> Array:
	const W := [[0.0, 0.052], [0.006, 0.078], [0.03, 0.106], [0.1, 0.157], [0.2, 0.207], [0.34, 0.246], [0.48, 0.26], [0.6, 0.251], [0.72, 0.221], [0.83, 0.17], [0.91, 0.112], [0.96, 0.064], [0.988, 0.028], [1.0, 0.0]]
	var i := 0
	while i < W.size() - 2 and f > float(W[i + 1][0]):
		i += 1
	var t := (f - float(W[i][0])) / (float(W[i + 1][0]) - float(W[i][0]))
	var m := func(k: int) -> float:   # (the slope at a point, its two stretches weighed)
		var a := maxi(k - 1, 0)
		var c := mini(k + 1, W.size() - 1)
		return (float(W[c][1]) - float(W[a][1])) / (float(W[c][0]) - float(W[a][0]))
	var l := float(W[i + 1][0]) - float(W[i][0])
	var hw := (2 * t * t * t - 3 * t * t + 1) * float(W[i][1]) + (t * t * t - 2 * t * t + t) * l * float(m.call(i)) + (3 * t * t - 2 * t * t * t) * float(W[i + 1][1]) + (t * t * t - t * t) * l * float(m.call(i + 1))
	var th := 0.034 * pow(maxf(sin(PI * lerpf(0.09, 0.985, f)), 0.0), 0.55)
	return [maxf(hw, 0.0), th if f < 1.0 else 0.002, 0.075 * pow(maxf(f - 0.55, 0.0) / 0.45, 2.3) + 0.012 * pow(maxf(0.2 - f, 0.0) / 0.2, 2.0)]


static func surfboard() -> S.Bag:
	var b := S.Bag.new()
	var g := []
	var fs := [0.0, 0.003, 0.012, 0.03, 0.06, 0.1]
	for i in 24:
		fs.append(0.1 + 0.8 * (i + 1) / 24.0)
	fs.append_array([0.925, 0.948, 0.967, 0.981, 0.991, 0.9975, 1.0])
	var sec := [1.0, 0.985, 0.93, 0.78, 0.42, 0.0, -0.42, -0.78, -0.93, -0.985, -1.0, -0.985, -0.93, -0.78, -0.42, 0.0, 0.42, 0.78, 0.93, 0.985]
	for i in fs.size():
		var f: float = fs[i]
		var o := _shape(f)
		var row := []
		for j in sec.size() + 1:
			var s: float = sec[j % sec.size()]
			var under := j % sec.size() < 10
			var dome := pow(1.0 - pow(absf(s), 5.0 if under else 2.6), 0.5)
			var z: float = float(o[2]) + float(o[1]) * dome * (-0.9 if under else 1.0) * (0.35 if i == 0 else 1.0)
			var p := Vector3(s * float(o[0]), TAIL + f * LONG, z)
			row.append([p, M.ink("board"), Vector2(p.x, p.y), Vector2(0, s)])
		g.append(row)
	S.skin(b, g, false, true)
	_pole_skin(b, [g[0].map(func(c: Array) -> Array: return [Vector3(0, TAIL, 0.012), c[1], c[2], c[3]]), g[0]], Vector3.DOWN)
	# fins, raked like horns
	for e: Array in [[0.0, 0.17, 0.118, 0.155, TURQ, 0.0], [-0.125, 0.33, 0.085, 0.12, ORANGE, 0.1], [0.125, 0.33, 0.085, 0.12, ORANGE, -0.1]]:
		var hh: float = e[3]
		var dd: float = e[2]
		var fin := curve([Vector2(-0.012, hh), Vector2(dd * 0.3, hh * 0.86), Vector2(dd * 0.72, hh * 0.5), Vector2(dd * 0.96, hh * 0.1), Vector2(dd, -hh * 0.06)], 3)
		fin.append_array(curve([Vector2(dd * 0.9, -hh * 0.04), Vector2(dd * 0.62, hh * 0.14), Vector2(dd * 0.35, hh * 0.18), Vector2(-0.012, hh * 0.1)], 2))
		var o := _shape((float(e[1]) - TAIL) / LONG)
		cut(b, Transform3D(Basis(Y, float(e[5])) * Basis(Vector3.FORWARD, Y, X), Vector3(e[0], e[1], float(o[2]) - float(o[1]) * 0.86)), fin, 0.0095, 0.0032, "plastic", e[4], Vector2(0, 0.95), 0.6)
	# the grip, in three pieces
	for i in 3:
		var y0 := 0.165 + i * 0.066
		var gg := []
		for y: float in [y0, y0 + 0.004, y0 + 0.056, y0 + 0.06]:
			var row := []
			var edge := y == y0 or y == y0 + 0.06
			for j in 9:
				var s := lerpf(-0.8, 0.8, j / 8.0)
				var o := _shape((y - TAIL) / LONG)
				var up := -0.003 if edge or j in [0, 8] else 0.0055
				row.append([Vector3(s * float(o[0]) * (1.012 if j in [0, 8] else 1.0), y, float(o[2]) + float(o[1]) * pow(1.0 - pow(absf(s), 2.6), 0.5) + up), M.ink("pad", DEEP), Vector2(s * float(o[0]), y), Vector2.ZERO])
			gg.append(row)
		S.skin(b, gg)
	# the leash: from its plug twice round the board, its cuff hanging down in front
	var plug := _shape((0.39 - TAIL) / LONG)
	var pz: float = float(plug[2]) + float(plug[1])
	S.turn(b, along(Vector3.BACK, Vector3(0, 0.39, pz)), [[0.017, -0.004], [0.017, 0.003], [0.013, 0.005], [0.0, 0.004]], 12, M.ink("plastic", Color(0.12, 0.13, 0.15)), Vector2(0, 0.6))
	var way := [Vector3(0, 0.39, pz - 0.002), Vector3(0.006, 0.392, pz + 0.014), Vector3(0.05, 0.402, pz + 0.013)]
	for i in 27:
		var a := PI * 0.5 - TAU * (0.09 + 0.0795 * i)
		var y := 0.412 + 0.0022 * i
		var o := _shape((y - TAIL) / LONG)
		var cx := signf(cos(a)) * pow(absf(cos(a)), 0.6)
		var cz := signf(sin(a)) * pow(absf(sin(a)), 0.45)
		way.append(Vector3(cx * (float(o[0]) + 0.006), y + 0.004 * sin(a * 3.0), float(o[2]) + cz * (float(o[1]) + 0.007)))
	way.append_array([Vector3(-0.092, 0.462, pz + 0.014), Vector3(-0.114, 0.44, pz + 0.017), Vector3(-0.118, 0.418, pz + 0.022)])
	S.tube(b, way, 0.0045, M.ink("plastic", Color(0.16, 0.75, 0.76)), 5, Vector2(0, 0.9))
	var cuff := along(Vector3(-0.2, 0.12, 1.0), Vector3(-0.121, 0.365, pz + 0.024))
	S.turn(b, cuff, [[0.044, -0.019], [0.0495, -0.02], [0.052, 0.0], [0.0495, 0.02], [0.044, 0.019], [0.042, 0.0], [0.044, -0.019]], 18, M.ink("cloth", ORANGE), Vector2.ZERO, Vector2(0.31, 1))
	board(b, cuff * Transform3D(Basis(Y, 2.2), Basis(Y, 2.2) * Vector3(0.052, 0, 0)), Vector3(0.007, 0.03, 0.045), 0.002, "cloth", DEEP)
	# the stand: two boards across, clamping the tail, one from front to back between their feet
	var side := [Vector2(0.31, 0.0), Vector2(0.31, 0.03)]
	side.append_array(curve([Vector2(0.305, 0.108), Vector2(0.285, 0.08), Vector2(0.24, 0.068), Vector2(0.17, 0.082), Vector2(0.1, 0.112), Vector2(0.0, 0.122)], 2))
	side.append_array([Vector2(0.0, 0.03), Vector2(0.19, 0.03), Vector2(0.225, 0.0)])
	var whole := side.slice(0, side.size() - 3)
	for i in range(side.size() - 5, -1, -1):
		whole.append((side[i] as Vector2) * Vector2(-1, 1))
	whole.append_array([Vector2(-0.225, 0.0), Vector2(-0.19, 0.03), Vector2(0.19, 0.03), Vector2(0.225, 0.0)])
	for sg: float in [-1.0, 1.0]:
		cut(b, at(0, 0, 0.006 + sg * 0.0375), whole, 0.026, 0.0035, "wood", TEAK.lightened(0.05 + 0.04 * sg), Vector2(0.4 + 0.2 * sg, 0))
		for sx: float in [-1.0, 1.0]:
			bolt(b, Vector3(sx * 0.155, 0.062, 0.006 + sg * 0.0505), Vector3.BACK * sg, 0.0125, BRASS, 10)
	for sx: float in [-1.0, 1.0]:   # (wing nuts in front)
		for dx: float in [-1.0, 1.0]:
			S.egg(b, at(sx * 0.155 + dx * 0.013, 0.062 + dx * sx * 0.005, 0.0645, Basis(Vector3.BACK, sx * 0.38)), Vector3(0.0105, 0.0065, 0.0028), 5, 8, M.ink("metal", BRASS), Vector2.ZERO)
		rod(b, Vector3(sx * 0.155, 0.062, -0.03), Vector3(sx * 0.155, 0.062, 0.042), 0.005, "metal", STEEL)
	var deep := [Vector2(-0.245, 0.0), Vector2(-0.17, 0.0), Vector2(-0.14, 0.024), Vector2(0.14, 0.024), Vector2(0.17, 0.0), Vector2(0.245, 0.0), Vector2(0.245, 0.028)]
	deep.append_array(curve([Vector2(0.238, 0.088), Vector2(0.215, 0.07), Vector2(0.17, 0.068), Vector2(0.11, 0.092), Vector2(0.062, 0.108)], 2))
	deep.append_array([Vector2(0.052, 0.108), Vector2(0.046, 0.046), Vector2(-0.046, 0.046), Vector2(-0.052, 0.108)])
	deep.append_array(curve([Vector2(-0.062, 0.108), Vector2(-0.11, 0.092), Vector2(-0.17, 0.068), Vector2(-0.215, 0.07), Vector2(-0.238, 0.088)], 2))
	deep.append(Vector2(-0.245, 0.028))
	cut(b, at(0, 0, 0.004, Basis(Vector3.BACK, Y, Vector3.LEFT)), deep, 0.04, 0.0035, "wood", TEAK.darkened(0.05), Vector2(0.77, 0))
	return b


# ---------------------------------------------------------------- the swim ring

const BIG := 0.306         # its middle circle
const TUBE := 0.14


static func ring() -> S.Bag:
	var b := S.Bag.new()
	var c := Vector3(0, TUBE * 0.94, 0.03)
	const N := 60
	const K := 18
	var g := []
	for i in K + 1:
		var f := TAU * (i % K) / K
		var v := float(i) / K * 2.0
		v = v if v <= 1.0 else 2.0 - v
		var row := []
		for j in N + 1:
			var a := TAU * (j % N) / N
			var r := TUBE * (1.0 + 0.012 * sin(a * 3.0 + 1.0) + 0.008 * sin(a * 7.0))
			var y := maxf(sin(f) * r, -TUBE * 0.94)
			row.append([c + Vector3(cos(a) * (BIG + cos(f) * r), y, -sin(a) * (BIG + cos(f) * r)), M.ink("vinyl"), Vector2(TAU * j / N * 0.32, v * 0.44), Vector2(1, v)])
		g.append(row)
	S.skin(b, g, false, true)
	var lip := []   # the weld round its outside
	for e: Array in [[-0.004, -0.0025], [0.006, -0.0014], [0.006, 0.0014], [-0.004, 0.0025]]:
		var row := []
		for j in N + 1:
			var a := TAU * (j % N) / N
			var r := BIG + TUBE * (1.0 + 0.012 * sin(a * 3.0 + 1.0) + 0.008 * sin(a * 7.0)) + float(e[0])
			row.append([c + Vector3(cos(a) * r, e[1], -sin(a) * r), M.ink("vinyl", Color(0.92, 0.92, 0.92)), Vector2(TAU * j / N * 0.32, 0.0), Vector2(1, 0.0)])
		lip.append(row)
	S.skin(b, lip, false, true)
	# the rope, held by five tabs
	var way := []
	const TABS := 5
	for t in TABS:
		var a0 := -PI * 0.5 + TAU * t / TABS   # (0 is +x, going round by the back; the first tab is in front)
		for i in 9:
			var f := i / 9.0
			var a := a0 + TAU / TABS * f
			var hang := sin(PI * f)
			var lat := 0.12 - 0.42 * pow(hang, 0.8)
			var r := BIG + cos(lat) * (TUBE + 0.013 + 0.004 * hang)
			way.append(c + Vector3(cos(a) * r, sin(lat) * (TUBE + 0.013), -sin(a) * r))
		var o := Vector3(cos(a0), 0, -sin(a0))
		var out := (o * cos(0.12) + Y * sin(0.12)).normalized()
		var tan := o.cross(Y)
		var frame := Basis(tan, out, tan.cross(out))
		S.egg(b, Transform3D(frame, c + o * BIG + out * (TUBE - 0.001)), Vector3(0.044, 0.0065, 0.036), 7, 14, M.ink("vinyl", TURQ), Vector2(0, 0.02))
		S.egg(b, Transform3D(frame, c + o * BIG + out * (TUBE + 0.013)), Vector3(0.016, 0.0125, 0.0165), 7, 10, M.ink("vinyl", TURQ.lightened(0.1)), Vector2(0, 0.02))
	S.tube(b, way, 0.0068, M.ink("rope", Color(0.97, 0.93, 0.82)), 6, Vector2(0.0068, 0), true)
	# the valve, on the slope of its inside, its stopper on a strap
	var va := -0.95
	var vo := Vector3(cos(va), 0, -sin(va))
	var up := (Y * sin(1.95) + vo * cos(1.95)).normalized()
	var valve := along(up, c + vo * BIG + up * (TUBE - 0.001))
	var clear := M.ink("plastic", Color(0.93, 0.95, 0.94))
	S.turn(b, valve, [[0.026, -0.004], [0.025, 0.0025], [0.013, 0.004]], 16, clear, Vector2(0, 0.9))
	S.turn(b, valve, [[0.0115, 0.0], [0.0115, 0.012], [0.0145, 0.0125], [0.0148, 0.0165], [0.012, 0.0185], [0.0, 0.019]], 14, clear, Vector2(0, 0.9))
	S.tube(b, S.smooth([valve * Vector3(0.012, 0.0155, 0), valve * Vector3(0.027, 0.013, 0.004), valve * Vector3(0.0235, 0.001, 0.008)], 3), 0.0024, clear, 5, Vector2(0, 0.9))
	# little wings behind, spread out flat to either side: six long feathers under four short ones, a gold arm over their roots
	var arm_at := func(th: float, over: float) -> Vector3:
		return c + Vector3(sin(th) * (BIG + 0.62 * (TUBE + over)), 0.785 * (TUBE + over), -cos(th) * (BIG + 0.62 * (TUBE + over)))
	for sx: float in [-1.0, 1.0]:
		var flip := Vector3(sx, 1, 1)
		for i in 10:
			var short := i >= 6
			var f := (i - 6) / 3.0 if short else i / 5.0
			var th := lerpf(0.2, 0.8, f) if short else lerpf(0.13, 0.86, f)
			var way2 := lerpf(0.42, 1.0, f) if short else lerpf(0.26, 1.16, pow(f, 0.9))
			var rise := 0.4 if short else 0.27
			var dir := Vector3(sin(way2) * cos(rise), sin(rise), -cos(way2) * cos(rise))
			var p: Vector3 = arm_at.call(th, 0.024 if short else 0.004 + 0.0035 * (i % 2))
			var face := Vector3(0.22 * cos(way2) + 0.1, 1.0, 0.22 * sin(way2) + 0.2)   # (each a little over the next, like tiles)
			_feather(b, (p - dir * 0.02) * flip, dir * flip, face * flip, lerpf(0.1, 0.125, f) if short else lerpf(0.158, 0.25, f), lerpf(0.036, 0.043, f) if short else lerpf(0.04, 0.052, f),
					0.015 if short else 0.0165, Color(0.99, 0.99, 0.975) if short else Color(0.985, 0.985, 0.97).lerp(Color(0.74, 0.92, 0.94), 0.0 if i % 2 == 0 else 0.6), 0.016)
		var arm := []
		var fat := []
		for i in 11:
			var f := i / 10.0
			arm.append((arm_at.call(lerpf(0.05, 0.95, f), 0.018) as Vector3) * flip)
			fat.append(0.0245 * pow(sin(PI * f), 0.45) if i in range(1, 10) else 0.0)
		S.tube(b, arm, fat, M.ink("vinyl", Color(1.0, 0.78, 0.3)), 10, Vector2(0, 0.02))
	return b


# A blown-up feather from p along dir, its flat side toward `face`, two sheets welded along its rim.
static func _feather(b: S.Bag, p: Vector3, dir: Vector3, face: Vector3, l: float, hw: float, th: float, col: Color, bend: float) -> void:
	face = (face - dir * face.dot(dir)).normalized()
	var side := face.cross(dir)
	var g := []
	for i in 10:
		var t: float = [0.0, 0.12, 0.26, 0.42, 0.58, 0.72, 0.84, 0.93, 0.98, 1.0][i]
		var w: float = hw * [0.0, 0.62, 0.82, 0.95, 1.0, 0.95, 0.78, 0.53, 0.28, 0.0][i]
		var h: float = th * [0.0, 0.8, 0.95, 1.0, 1.0, 0.95, 0.8, 0.55, 0.3, 0.0][i]
		var c := p + dir * l * t + face * bend * t * t
		var row := []
		for j in 13:
			var a := TAU * (j % 12) / 12
			row.append([c + side * cos(a) * w + face * sin(a) * h, M.ink("vinyl", col), Vector2(l * t, cos(a) * w), Vector2(0, minf(w * (1.0 - absf(cos(a))), l * minf(t, 1.0 - t) + 0.002))])
		g.append(row)
	S.skin(b, g, false, true)


# ---------------------------------------------------------------- the cooler

static func cooler() -> S.Bag:
	var b := S.Bag.new()
	var body := M.ink("cooler", TURQ)
	var dark := M.ink("cooler", TURQ.darkened(0.12))
	var white := M.ink("plastic", Color(0.95, 0.96, 0.95))
	var flat := func(p: Vector3, _f: float, _i: int) -> Array: return [Vector2(p.x if absf(p.z) > 0.12 else p.z, p.y), Vector2(1, 0)]
	loft(b, Transform3D(), [[0.0, 0.0, 0.0, 0.012, dark], [0.286, 0.158, 0.045, 0.012, dark]], 5, flat)
	loft(b, Transform3D(), [[0.286, 0.158, 0.045, 0.012, dark], [0.297, 0.169, 0.05, 0.02, dark], [0.299, 0.171, 0.052, 0.046, dark], [0.297, 0.169, 0.05, 0.05, dark], [0.2915, 0.1635, 0.048, 0.053, dark], [0.292, 0.164, 0.048, 0.059, dark],
			[0.299, 0.171, 0.052, 0.062, body], [0.3015, 0.1735, 0.052, 0.067, body], [0.3125, 0.1815, 0.054, 0.272, body], [0.3115, 0.1805, 0.054, 0.278, body], [0.3075, 0.1765, 0.052, 0.281, dark], [0.308, 0.177, 0.052, 0.286, dark],
			[0.321, 0.19, 0.056, 0.289, body], [0.3245, 0.1935, 0.057, 0.294, body], [0.3265, 0.1955, 0.057, 0.33, body], [0.3245, 0.1935, 0.056, 0.337, body], [0.318, 0.187, 0.054, 0.34, body]], 5, flat)
	var plain := func(p: Vector3, _f: float, _i: int) -> Array: return [Vector2(p.x, p.z), Vector2(0, 0.5)]
	loft(b, Transform3D(), [[0.318, 0.187, 0.054, 0.34, white], [0.296, 0.165, 0.045, 0.34, white], [0.292, 0.161, 0.043, 0.336, white], [0.286, 0.155, 0.04, 0.235, M.ink("plastic", Color(0.7, 0.8, 0.84))]], 5, plain)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.turn(b, at(sx * 0.235, 0, sz * 0.115), [[0.0, 0.0], [0.02, 0.0], [0.024, 0.004], [0.026, 0.016]], 12, M.ink("rubber", Color(0.2, 0.2, 0.22)), Vector2.ZERO)
	# what is in it
	var gg := []
	for i in 6:
		var row := []
		for j in 10:
			var x := lerpf(-0.292, 0.292, j / 9.0)
			var z := lerpf(0.161, -0.161, i / 5.0)
			row.append([Vector3(x, 0.268 + 0.012 * sin(x * 31.0 + i) * cos(z * 40.0 + j * 2.0), z), M.ink("ice", Color(0.72, 0.87, 0.94)), Vector2(x, z), Vector2.ZERO])
		gg.append(row)
	S.skin(b, gg)
	var dice := S.Dice.new(77)
	for i in 30:
		var x := lerpf(-0.255, 0.255, (i % 10) / 9.0) + dice.r(-0.014, 0.014)
		var z: float = [0.125, 0.07, -0.02][i / 10] + dice.r(-0.014, 0.014)
		var s := dice.r(0.034, 0.045)
		board(b, at(x, 0.284 + dice.r(-0.004, 0.014) + (0.012 if i / 10 == 1 else 0.0), z, Basis.from_euler(Vector3(dice.r(-0.7, 0.7), dice.r(0, 3), dice.r(-0.7, 0.7)))), Vector3(s, s * dice.r(0.8, 1.0), s * dice.r(0.85, 1.05)), 0.0055, "ice", Color(0.78, 0.92, 0.97).lightened(dice.r(0.0, 0.4)))
	for e: Array in [[Vector3(-0.115, 0.26, 0.078), Vector3(-0.16, 1.0, 0.05), Color(0.12, 0.55, 0.3), Color(0.98, 0.76, 0.3)], [Vector3(0.062, 0.26, 0.098), Vector3(0.2, 1.0, 0.02), Color(0.72, 0.34, 0.08), ORANGE]]:
		var xf := along(e[1], e[0])
		S.turn(b, xf, [[0.03, 0.0], [0.0285, 0.028], [0.0215, 0.05], [0.0152, 0.072], [0.0135, 0.1], [0.0133, 0.117], [0.0158, 0.119], [0.0158, 0.126], [0.0132, 0.128]], 14, M.ink("glass", e[2]), Vector2.ZERO)
		var cap := []
		for r: Array in [[0.0172, 0.1235, 0.12], [0.0166, 0.1275, 0.07], [0.0155, 0.1325, 0.0], [0.0125, 0.1352, 0.0], [0.0, 0.1362, 0.0]]:
			var row := []
			for j in 43:
				var a := TAU * (j % 42) / 42
				var rr: float = float(r[0]) * (1.0 + float(r[2]) * (0.5 if j % 2 == 0 else -0.5))
				row.append([xf * Vector3(cos(a) * rr, r[1], -sin(a) * rr), M.ink("metal", e[3]), Vector2(j / 42.0, r[1]), Vector2.ZERO])
			cap.append(row)
		S.skin(b, cap, false, true)
	# the lid, left ajar over the bottles: its hinge at the origin, its front at z 0.4
	var lid := at(0, 0.347, -0.197, Basis(X, -0.232))
	var mid := lid * at(0, 0, 0.203)
	var top := M.ink("cooler", Color(0.96, 0.955, 0.93))
	var blank := func(p: Vector3, _f: float, _i: int) -> Array: return [Vector2(p.x, p.y + p.z), Vector2.ZERO]
	loft(b, mid, [[0.0, 0.0, 0.0, 0.02, white], [0.286, 0.155, 0.04, 0.02, white], [0.291, 0.16, 0.043, 0.016, white], [0.293, 0.162, 0.044, 0.002, white], [0.297, 0.166, 0.045, 0.0, white]], 5, plain)
	loft(b, mid, [[0.297, 0.166, 0.045, 0.0, top], [0.326, 0.195, 0.056, 0.0, top], [0.331, 0.2, 0.058, 0.004, top], [0.332, 0.201, 0.058, 0.018, top], [0.3285, 0.1975, 0.057, 0.0205, top], [0.3285, 0.1975, 0.057, 0.0245, top], [0.332, 0.201, 0.058, 0.027, top],
			[0.331, 0.2, 0.058, 0.05, top], [0.326, 0.195, 0.057, 0.0575, top], [0.316, 0.185, 0.054, 0.0605, top], [0.282, 0.151, 0.045, 0.0605, top], [0.276, 0.145, 0.043, 0.058, top], [0.273, 0.142, 0.042, 0.0525, top]], 5, blank)
	loft(b, mid, [[0.273, 0.142, 0.042, 0.0525, top], [0.0, 0.0, 0.0, 0.0525, top]], 5, func(p: Vector3, _f: float, _i: int) -> Array: return [Vector2(p.x, -p.z), Vector2(2, 0)])
	for sx: float in [-1.0, 1.0]:
		for i in 3:   # (ribs let into the lid, either side of its mark)
			board(b, mid * at(sx * (0.165 + i * 0.034), 0.0535, 0), Vector3(0.015, 0.008, 0.2), 0.003, "plastic", Color(0.93, 0.925, 0.9), 0.0, 0.4)
	# rubber latches hanging from it, what they hook on, hinges behind
	for sx: float in [-1.0, 1.0]:
		var hang: Vector3 = mid * Vector3(sx * 0.205, 0.022, 0.2)
		board(b, Transform3D(Basis(X, -0.1), hang + Vector3(0, -0.03, 0.0065)), Vector3(0.04, 0.088, 0.013), 0.0035, "plastic", ORANGE, 0.0, 0.5)
		board(b, Transform3D(Basis(X, -0.1), hang + Vector3(0, -0.068, 0.0115)), Vector3(0.062, 0.019, 0.017), 0.005, "plastic", ORANGE.darkened(0.06), 0.0, 0.5)
		board(b, Transform3D(Basis(X, -0.1), hang + Vector3(0, 0.004, 0.007)), Vector3(0.052, 0.018, 0.018), 0.004, "plastic", ORANGE.darkened(0.06), 0.0, 0.5)
		board(b, at(sx * 0.205, 0.304, 0.196), Vector3(0.052, 0.02, 0.014), 0.004, "plastic", Color(0.95, 0.94, 0.9), 0.0, 0.5)
		rod(b, Vector3(sx * 0.2 - 0.045, 0.342, -0.203), Vector3(sx * 0.2 + 0.045, 0.342, -0.203), 0.0085, "metal", STEEL, 8)
		board(b, at(sx * 0.2, 0.318, -0.1965), Vector3(0.07, 0.036, 0.008), 0.002, "metal", STEEL)
	# the handle, swung back
	var grip := []
	for sx: float in [1.0, -1.0]:
		var arm := [Vector3(0.336, 0.312, 0.0), Vector3(0.3485, 0.308, -0.012), Vector3(0.35, 0.29, -0.06), Vector3(0.35, 0.235, -0.19), Vector3(0.341, 0.224, -0.217), Vector3(0.31, 0.22, -0.2245), Vector3(0.09, 0.22, -0.2245)]
		if sx < 0.0:
			arm = arm.map(func(p: Vector3) -> Vector3: return p * Vector3(-1, 1, 1))
			arm.reverse()
		grip.append_array(S.smooth(arm, 3))
		S.turn(b, along(X * sx, Vector3(sx * 0.322, 0.312, 0.0)), [[0.027, 0.0], [0.027, 0.006], [0.023, 0.0095], [0.0, 0.01]], 16, M.ink("plastic", Color(0.95, 0.94, 0.9)), Vector2(0, 0.5))
		bolt(b, Vector3(sx * 0.3465, 0.312, 0.0), X * sx, 0.0125, STEEL)
	S.tube(b, grip, 0.0062, M.ink("metal", STEEL), 7, Vector2.ZERO)
	var gr := []
	for i in 13:
		var x := lerpf(-0.105, 0.105, i / 12.0)
		gr.append([0.0135 + (0.0022 if i % 2 == 1 else 0.0), x])
	gr.push_front([0.006, -0.108])
	gr.append([0.006, 0.108])
	S.turn(b, along(X, Vector3(0, 0.22, -0.2245)), gr, 12, M.ink("rubber", ORANGE.darkened(0.05)), Vector2.ZERO)
	# the drain, its plug on a cord
	var dr := along(X, Vector3(0.298, 0.088, 0.085))
	S.turn(b, dr, [[0.028, 0.0], [0.028, 0.008], [0.024, 0.0105], [0.016, 0.0105]], 18, white, Vector2(0, 0.5))
	var knob := []
	for r: Array in [[0.0175, 0.008], [0.0175, 0.022], [0.0155, 0.025], [0.0, 0.0255]]:
		var row := []
		for j in 25:
			var a := TAU * (j % 24) / 24
			var rr: float = float(r[0]) * (1.0 + (0.045 if j % 2 == 0 else -0.045))
			row.append([dr * Vector3(cos(a) * rr, r[1], -sin(a) * rr), M.ink("plastic", ORANGE), Vector2(j / 24.0, r[1]), Vector2(0, 0.5)])
		knob.append(row)
	S.skin(b, knob, false, true)
	S.tube(b, S.smooth([Vector3(0.318, 0.088, 0.07), Vector3(0.326, 0.068, 0.045), Vector3(0.316, 0.075, 0.02), Vector3(0.304, 0.1, 0.012)], 3), 0.0025, M.ink("rubber", Color(0.2, 0.2, 0.22)), 5, Vector2.ZERO)
	bolt(b, Vector3(0.3032, 0.1, 0.012), X, 0.0085, STEEL)
	return b


# ---------------------------------------------------------------- the towels

static func towels() -> S.Bag:
	var b := S.Bag.new()
	var y := 0.0
	# pattern, half width, half depth, layer, turned round, a touch askew, shifted
	for e: Array in [[2, 0.284, 0.212, 0.0282, 0.0, 0.014, Vector2(0.0, 0.0)], [1, 0.278, 0.206, 0.0285, PI, -0.022, Vector2(0.004, 0.002)], [3, 0.28, 0.209, 0.0278, 0.0, 0.03, Vector2(-0.004, -0.001)], [4, 0.274, 0.203, 0.0288, PI, -0.012, Vector2(0.002, 0.001)]]:
		y = _towel(b, e, y)
	return b


# One towel folded in four, lying on y; gives the height of its top.
static func _towel(b: S.Bag, e: Array, y0: float) -> float:
	var th: float = e[3]
	var hd: float = e[2]
	var hw: float = e[1]
	var kind: int = e[0]
	var xf := Transform3D(Basis(Y, float(e[4]) + float(e[5])), Vector3((e[6] as Vector2).x, y0, (e[6] as Vector2).y))
	var rows := []
	var half := th * 0.5
	var mids := [0.0]
	for l in 4:
		var yy := half + l * th
		var dir := 1.0 if l % 2 == 0 else -1.0
		var in0 := hd - half
		for i in 5:
			var z := lerpf(-in0, in0, i / 4.0) * dir
			if l == 0 and i == 0 or l == 3 and i == 4:
				z = signf(z) * (hd - 0.004)
			rows.append([Vector3(0, yy, z), Y * dir, hw, half * 1.02, half * 1.02])
		if l < 3:   # round to the next
			for i in range(1, 4):
				var a := PI * i / 4.0
				rows.append([Vector3(0, yy + half - half * cos(a), dir * (in0 + half * sin(a) * 0.95)), Vector3(0, cos(a), -dir * sin(a)) * dir, hw - 0.002 * sin(a), half * 0.98, half * 0.98, 2.0])
	for first: bool in [true, false]:   # its two ends, sewn flat
		var r: Array = (rows[0] if first else rows[rows.size() - 1]).duplicate()
		r[0] = (r[0] as Vector3) + Vector3(0, 0, 0.006 * signf((r[0] as Vector3).z))
		r[3] = 0.0
		r[4] = 0.0
		rows.insert(0 if first else rows.size(), r)
	var total := 0.0
	var run_top := 0.0
	for i in range(1, rows.size()):
		total += (rows[i][0] as Vector3).distance_to(rows[i - 1][0]) * (2.0 if rows[i].size() > 5 else 1.0)
		if i == rows.size() - 4:
			run_top = total   # (the middle of its top layer)
	var sec := [[1.0, 0.0], [0.991, 0.7], [0.965, 1.0], [0.5, 1.0], [0.0, 1.0], [-0.5, 1.0], [-0.965, 1.0], [-0.991, 0.7], [-1.0, 0.0], [-0.991, -0.7], [-0.965, -1.0], [-0.5, -1.0], [0.0, -1.0], [0.5, -1.0], [0.965, -1.0], [0.991, -0.7]]
	var g_top := 4.0 * th
	pad(b, xf, rows, sec, func(x: float, run: float, i: int, j: int) -> Array:
		var r: Vector3 = rows[i][0]
		var in_fold := 1.0 - 0.32 * (1.0 if absf(sec[j][1]) >= 1.0 and absf(sec[j][0]) > 0.9 and r.y > half * 1.5 and r.y < g_top - half * 1.5 else 0.0)
		return [M.ink("terry", Color.WHITE * in_fold), Vector2(x, run_top - run), Vector2(kind, 0)]
	, func(i: int, s: float, h: float) -> float:   # (soft: no two layers lie quite alike)
		return h * (1.0 + 0.06 * sin(i * 1.7 + s * 4.0 + kind * 2.0)) - signf(h) * 0.0016 * pow(absf(s), 6.0))
	# its fringe, on the ends that show
	if float(e[4]) > 1.0:
		var dice := S.Dice.new(kind * 31 + 5)
		var yarn := M.ink("yarn", WHITE if kind == 4 else Color(1.0, 0.78, 0.32))
		for l: int in [0, 3]:
			var yy := half + l * th
			var many := 62 if l == 3 else 44
			for i in many:
				var x := lerpf(-hw + 0.01, hw - 0.01, i / float(many - 1)) + dice.r(-0.0015, 0.0015)
				var z0 := -hd + 0.003
				var pts := [Vector3(x, yy, z0), Vector3(x, yy - 0.004, z0 - 0.0085), Vector3(x + dice.r(-0.0025, 0.0025), yy - dice.r(0.026, 0.033), z0 - dice.r(0.0085, 0.0115))]
				if l == 0:   # (these lie on the towel below)
					pts = [pts[0], Vector3(x + dice.r(-0.002, 0.002), yy - 0.002, z0 - 0.007), Vector3(x + dice.r(-0.004, 0.004), yy - 0.005, z0 - 0.007 - dice.r(0.006, 0.01))]
				S.tube(b, pts.map(func(p: Vector3) -> Vector3: return xf * p), [0.0026, 0.0027, 0.0031], yarn, 4, Vector2.ZERO)
	return y0 + 4.0 * th - 0.001


# ---------------------------------------------------------------- the beach bag

const TALL := 0.376        # its wall, 16 plaits high
const ROUND := 1.5344      # how far round it is, as its pattern counts


static func _wall(a: float, y: float, off := 0.0) -> Vector3:
	var f := pow(clampf(y / TALL, 0.0, 1.0), 0.75)
	var hx := lerpf(0.222, 0.286, f) + off
	var hz := lerpf(0.128, 0.176, f) + off
	return Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.82) * hx, y + 0.014 * cos(2.0 * a) * f, -signf(sin(a)) * pow(absf(sin(a)), 0.82) * hz)


static func basket() -> S.Bag:
	var b := S.Bag.new()
	const N := 40
	var pole := func(y: float, r1: float, col: Color, up: bool) -> void:   # a floor
		var g := []
		for f: float in [0.0, 1.0]:
			var row := []
			for j in N + 1:
				var p := _wall(TAU * (j % N) / N, r1)
				row.append([Vector3(p.x * f, y, p.z * f), col, Vector2(p.x * f, p.z * f), Vector2.ZERO])
			g.append(row)
		_pole_skin(b, g, Y if up else Vector3.DOWN)
	# the wall, in three stretches: plain, the dyed zigzag, plain
	for part: Array in [[0, 6], [6, 10], [10, 16]]:
		var g := []
		for i in (int(part[1]) - int(part[0])) * 2 + 1:
			var v := float(part[0]) + i * 0.5
			var crest := i % 2 == 1
			var row := []
			for j in N + 1:
				var col := STRAW.darkened(0.0 if crest else 0.22)
				var u2 := Vector2(1, (v - 6.0) / 4.0) if part[0] == 6 else Vector2.ZERO
				row.append([_wall(TAU * (j % N) / N, v * TALL / 16.0, 0.0055 if crest else -0.002), M.ink("straw", col), Vector2(ROUND * j / N, v), u2])
			g.append(row)
		S.skin(b, g, false, true)
	pole.call(0.0, 0.0, M.ink("cloth", STRAW.darkened(0.3)), false)
	var hem := []
	for j in N:
		hem.append(_wall(TAU * j / N, TALL + 0.002, -0.001))
	S.tube(b, hem, 0.0105, M.ink("rope", STRAW.lightened(0.08)), 7, Vector2(0.0115, 0), true)
	var foot := []
	for j in N:
		foot.append(_wall(TAU * j / N, 0.0, 0.001) + Vector3(0, 0.0075 - 0.0, 0))
	S.tube(b, foot, 0.0085, M.ink("rope", STRAW.darkened(0.05)), 5, Vector2(0.0085, 0), true)
	var line := []   # its lining, folded over the edge
	for e: Array in [[TALL + 0.002, -0.004, 1.0], [TALL - 0.02, -0.011, 0.95], [0.3, -0.013, 0.7]]:
		var row := []
		for j in N + 1:
			row.append([_wall(TAU * (j % N) / N, e[0], e[1]), M.ink("cloth", WHITE.darkened(1.0 - float(e[2]))), Vector2(ROUND * j / N, e[0]), Vector2.ZERO])
		line.append(row)
	S.skin(b, line, false, true)
	# a towel stuffed in, up to a little under the rim
	var heap := []
	for f: float in [1.0, 0.78, 0.5, 0.22, 0.0]:
		var row := []
		for j in N + 1:
			var a := TAU * (j % N) / N
			var p := _wall(a, 0.325, -0.008) * Vector3(f, 0, f)
			p.y = 0.312 + 0.026 * (1.0 - f * f) + 0.014 * sin(p.x * 38.0 + 1.0) * sin(p.z * 41.0 + p.x * 12.0) * minf(f * 3.0, 1.0)
			row.append([p, M.ink("terry", Color.WHITE * lerpf(1.0, 0.72, smoothstep(0.6, 1.0, f))), Vector2(p.x + 0.35 * p.z, p.z), Vector2(1, 0)])
		heap.append(row)
	S.skin(b, heap, false, true)
	roll(b, along(Vector3(-0.42, 0.95, 0.12), Vector3(-0.175, 0.4, 0.045)) * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO), 0.105, 0.047, 0, WHITE.lerp(TURQ, 0.2), 20)
	_hat(b, along(Vector3(0.12, 0.33, 1.0), Vector3(-0.012, 0.418, -0.07)))
	_lotion(b, Transform3D(Basis(Vector3.BACK, -0.14) * Basis(X, -0.1), Vector3(0.168, 0.316, 0.05)))
	_shades(b)
	# the handles: rolled leather, a tab riveted on at each foot
	for sz: float in [1.0, -1.0]:
		var pts := [Vector3(0.108, 0.262, 0.0), Vector3(0.108, 0.33, 0.0), Vector3(0.109, 0.4, 0.176), Vector3(0.099, 0.49, 0.152), Vector3(0.071, 0.566, 0.126), Vector3(0.0, 0.602, 0.112)]
		for i in 2:
			pts[i].z = absf(_wall(1.17, pts[i].y).z) + 0.017
		if sz < 0.0:   # (the one behind stands up straight, behind the hat)
			for i in range(2, 6):
				pts[i] = Vector3(pts[i].x, float(pts[i].y) - 0.008 * (i - 2), [0.187, 0.186, 0.18, 0.176][i - 2])
		var arc := pts.map(func(p: Vector3) -> Vector3: return p * Vector3(1, 1, sz))
		for i in range(4, -1, -1):
			arc.append((arc[i] as Vector3) * Vector3(-1, 1, 1))
		S.tube(b, S.smooth(arc, 3), 0.0092, M.ink("leather", TAN), 7, Vector2.ZERO)
		for sx: float in [-1.0, 1.0]:
			var p0 := _wall(1.17, 0.232)
			var p1 := _wall(1.17, 0.334)
			var up := Vector3(0, p1.y - p0.y, (absf(p1.z) - absf(p0.z)) * sz).normalized()
			var out := up.cross(X) * -signf(up.cross(X).z * sz) * -1.0
			var tab := Transform3D(Basis(up, out.cross(up), out), Vector3(sx * 0.108, (p0.y + p1.y) * 0.5, sz * (absf(p0.z) + absf(p1.z)) * 0.5) + out * 0.0075)
			var shape := []
			for q: Array in [[0.053, 0.0], [0.045, 0.019], [0.02, 0.0225], [-0.02, 0.0225], [-0.04, 0.0185], [-0.052, 0.0], [-0.04, -0.0185], [-0.02, -0.0225], [0.02, -0.0225], [0.045, -0.019]]:
				shape.append(Vector2(q[0], q[1]))
			cut(b, tab, shape, 0.008, 0.002, "leather", TAN.darkened(0.06), Vector2(0.0225, 0), 0.6)
			bolt(b, tab * Vector3(-0.036, 0, 0.0035), out, 0.0068)
	# three pompoms on a cord from the left tab
	var from := Vector3(-0.108, 0.236, absf(_wall(1.17, 0.236).z) + 0.014)
	for e: Array in [[Vector3(-0.142, 0.166, 0.0), 0.0205, ORANGE], [Vector3(-0.103, 0.128, 0.0), 0.022, Color(1.0, 0.78, 0.28)], [Vector3(-0.07, 0.172, 0.0), 0.0195, WHITE]]:
		var p: Vector3 = e[0]
		p.z = absf(_wall(1.2, p.y).z) + 0.012
		rod(b, from, p, 0.0022, "yarn", WHITE.darkened(0.1), 4)
		_pompom(b, p, e[1], e[2])
	return b


static func _pompom(b: S.Bag, c: Vector3, r: float, col: Color) -> void:
	var g := []
	var dice := S.Dice.new(int(r * 1e5))
	for i in 10:
		var th := PI * i / 9
		var row := []
		for j in 15:
			var a := TAU * (j % 14 + 0.5 * (i % 2)) / 14
			var d := Vector3(cos(a) * sin(th), -cos(th), -sin(a) * sin(th))
			var k: float = dice.r(0.87, 1.13) if i > 0 and i < 9 else 1.0
			row.append([c + d * r * k, M.ink("yarn", col.darkened(0.45 * (1.13 - k) / 0.26)), Vector2(j / 14.0, th * r), Vector2.ZERO] if j < 14 else row[0])
		g.append(row)
	S.skin(b, g, false, true)


# A straw sun hat, its crown along y.
static func _hat(b: S.Bag, xf: Transform3D) -> void:
	const N := 28
	var straw := STRAW.lightened(0.22)
	var prof := [[0.168, -0.004], [0.1705, 0.0005], [0.168, 0.004], [0.13, 0.0035], [0.084, 0.008], [0.0795, 0.02]]
	var crown := [[0.0785, 0.032], [0.076, 0.056], [0.066, 0.074], [0.045, 0.083], [0.0, 0.086]]
	var under := [[0.0, 0.05], [0.06, 0.045], [0.076, 0.004], [0.1, -0.003], [0.13, -0.004], [0.168, -0.004]]
	var v := 0.0
	for p: Array in [under, prof, [[0.0795, 0.02], [0.082, 0.0205], [0.0815, 0.0315], [0.0785, 0.032]], crown]:
		var g := []
		var band: bool = p.size() == 4
		for i in p.size():
			if i > 0:
				v += Vector2(p[i][0], p[i][1]).distance_to(Vector2(p[i - 1][0], p[i - 1][1]))
			var row := []
			for j in N + 1:
				var a := TAU * (j % N) / N
				var r: float = p[i][0]
				var wave := 0.013 * sin(a * 2.0 + 0.7) * smoothstep(0.085, 0.17, r) + 0.006 * sin(a * 5.0) * smoothstep(0.1, 0.17, r)
				row.append([xf * Vector3(cos(a) * r, float(p[i][1]) + wave, -sin(a) * r), M.ink("cloth", ORANGE) if band else M.ink("straw", straw), Vector2(0.0165 * 30.0 * j / N, v / 0.0115) if not band else Vector2(j * 0.0165, v), Vector2.ZERO])
			g.append(row)
		S.skin(b, g, false, true)


# The bottle of sun cream, its foot at the origin.
static func _lotion(b: S.Bag, xf: Transform3D) -> void:
	var body := M.ink("lotion", Color(1.0, 0.73, 0.2))
	var uv := func(p: Vector3, _f: float, _i: int) -> Array: return [Vector2(p.x, p.y - 0.098), Vector2(1 if p.z > 0.0 else 0, 0)]
	loft(b, xf, [[0.031, 0.016, 0.016, 0.0, body], [0.036, 0.021, 0.02, 0.006, body], [0.0365, 0.0215, 0.02, 0.052, body], [0.0365, 0.0215, 0.02, 0.146, body], [0.033, 0.0195, 0.019, 0.158, body], [0.02, 0.0165, 0.0165, 0.168, body], [0.016, 0.016, 0.016, 0.171, body]], 5, uv)
	S.turn(b, xf, [[0.0185, 0.169], [0.0195, 0.172], [0.0195, 0.196], [0.0175, 0.2], [0.0, 0.2005]], 16, M.ink("plastic", ORANGE), Vector2(0, 0.7))
	S.turn(b, xf, [[0.0199, 0.187], [0.0203, 0.188], [0.0199, 0.189]], 16, M.ink("plastic", ORANGE.darkened(0.3)), Vector2(0, 0.4))


# Sunglasses hooked over the rim in front, their upper corners drawn out into little horns.
static func _shades(b: S.Bag) -> void:
	var xf := at(0.0, 0.392, 0.2, Basis(Vector3.BACK, 0.09) * Basis(X, -0.16))
	var red := M.ink("plastic", ORANGE)
	for sx: float in [-1.0, 1.0]:
		var rim := []
		for q: Array in [[0.0085, 0.014], [0.03, 0.0195], [0.056, 0.0215], [0.0645, 0.013], [0.0605, -0.006], [0.048, -0.0195], [0.03, -0.0215], [0.0145, -0.0135], [0.008, 0.0]]:
			rim.append(Vector3(sx * float(q[0]), q[1], 0))
		var loop := S.smooth(rim + [rim[0]], 2)
		loop.pop_back()
		cut(b, xf, loop.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)), 0.003, 0.0008, "lens", Color(0.1, 0.13, 0.2), Vector2.ZERO)
		S.tube(b, loop.map(func(p: Vector3) -> Vector3: return xf * p), 0.0038, red, 6, Vector2(0, 0.9), true)
		S.tube(b, S.smooth([xf * Vector3(sx * 0.058, 0.019, 0), xf * Vector3(sx * 0.0685, 0.024, 0), xf * Vector3(sx * 0.0745, 0.034, 0)], 2), [0.0048, 0.0044, 0.0036, 0.0022, 0.0002], red, 7, Vector2(0, 0.9))
		S.tube(b, S.smooth([xf * Vector3(sx * 0.063, 0.015, -0.001), xf * Vector3(sx * 0.066, 0.016, -0.014), Vector3(sx * 0.064, 0.401, 0.12), Vector3(sx * 0.055, 0.352, 0.05)], 3), 0.0034, red, 5, Vector2(0, 0.9))
	S.tube(b, S.smooth([xf * Vector3(-0.01, 0.0125, 0), xf * Vector3(0, 0.0165, 0.001), xf * Vector3(0.01, 0.0125, 0)], 2), 0.0036, red, 6, Vector2(0, 0.9))
