# The shapes of the pool toys (pool_props.gd): rubber duckies, the big ducky float, swim rings, beach balls, air mattresses, and a tub
# of foam noodles. All our own designs. Metres; a toy with a face looks toward +z. What is blown up is x_blown (fine_shaders.gd 170):
# its UVs are metres along the nearest weld and away from it, which is where the film puckers.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const Umbrella = preload("res://scripts/yard_umbrella.gd")
const Chairs = preload("res://scripts/pool_chairs.gd")

const FAR := Vector2(0.0, 9.0)   # (no weld near)
const INK := Color(0.06, 0.05, 0.07, 0.95)
const PAPER := Color(0.98, 0.98, 0.97, 0.9)


static func build(id: String, k: Dictionary) -> void:
	var look := id.get_slice("_", 2)
	match id.get_slice("_", 1):
		"ducky": _ducky(k, look)
		"float": _float(k, look)
		"ring": _ring(k, look)
		"ball": _ball(k, look)
		"mattress": _mattress(k, look)
		"noodles": _noodles(k)


static func _al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


static func _h(i: float, s := 0.0) -> float:
	return fposmod(sin(i * 12.9898 + s * 78.233 + 0.7) * 43758.547, 1.0)


# ---------------------------------------------------------------- shared shapes

# A round pipe along pts: UV u once round, v metres along (rope, foam). r a number, or one for each point.
static func pipe(st: SurfaceTool, pts: Array, r, col: Color, n := 10, seed := 0.2, ends := true) -> void:
	var m := pts.size()
	var rows := []
	var side := Vector3.ZERO
	var along := 0.0
	for i in m:
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		side = (side - t * side.dot(t)).normalized()
		rows.append([pts[i], side, t.cross(side), r[i] if r is Array else r, along])
	MS._sheet(st, m - 1, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var o: Array = rows[i]
		return [(o[0] as Vector3) + ((o[1] as Vector3) * cos(a) + (o[2] as Vector3) * sin(a)) * float(o[3]), col, Vector2(float(j) / n, o[4])],
			func(p: Vector3) -> Vector3: return p - _nearest(p, pts), seed)
	if ends:
		for e: int in [0, m - 1]:
			var o: Array = rows[e]
			var t: Vector3 = ((pts[0] as Vector3) - pts[1]) if e == 0 else ((pts[m - 1] as Vector3) - pts[m - 2])
			t = t.normalized()
			FK.grp(st, seed)
			for j in n:
				var q := []
				for a: float in [TAU * j / n, TAU * ((j + 1) % n) / n]:
					q.append([(o[0] as Vector3) + ((o[1] as Vector3) * cos(a) + (o[2] as Vector3) * sin(a)) * float(o[3]), col, Vector2(a / TAU, o[4])])
				FK.tri(st, [(o[0] as Vector3) + t * float(o[3]) * 0.35, col, Vector2(0, o[4])], q[0], q[1], t)


static func _nearest(p: Vector3, pts: Array) -> Vector3:
	var best: Vector3 = pts[0]
	for i in pts.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best


# The flat hem outside a weld: a thin lip w wide along pts, standing out along outs.
static func hem(st: SurfaceTool, pts: Array, outs: Array, w: float, col: Color, seed := 0.4) -> void:
	const T := 0.0011
	var m := pts.size()
	var rows := []
	var along := 0.0
	for i in m:
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		if m > 2 and (pts[0] as Vector3).is_equal_approx(pts[m - 1]) and (i == 0 or i == m - 1):
			t = ((pts[1] as Vector3) - pts[m - 2]).normalized()
		var o: Vector3 = (outs[i] as Vector3).normalized()
		rows.append([pts[i], o, t.cross(o).normalized(), along])
	var c := _al(col, 0.0)
	for side: float in [1.0, -1.0]:
		MS._sheet(st, m - 1, 1, func(i: int, j: int) -> Array:
			var r: Array = rows[i]
			return [(r[0] as Vector3) + (r[1] as Vector3) * (w if j == 1 else -0.004) + (r[2] as Vector3) * T * side, c, Vector2(r[3], 0.001 + j * 0.004)], (rows[(m - 1) / 2][2] as Vector3) * side, seed)
	MS._sheet(st, m - 1, 1, func(i: int, j: int) -> Array:
		var r: Array = rows[i]
		return [(r[0] as Vector3) + (r[1] as Vector3) * w + (r[2] as Vector3) * T * (1.0 if j == 1 else -1.0), c, Vector2(r[3], 0.006)], rows[(m - 1) / 2][1], seed)


# Something painted or printed on a surface: on(u, v) -> [place, the way out of it] is the surface; the spot's middle is c, its half
# size r, and outline(a) how far out it goes at the angle a (1: an ellipse). Its color goes over to `rim` at the edge, if there is one.
static func spot(st: SurfaceTool, on: Callable, c: Vector2, r: Vector2, col: Color, lift: float, n := 20, turn := 0.0, outline := Callable(), rim := Color(-1, 0, 0), rings := 2) -> void:
	MS._sheet(st, rings, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var f := float(i) / rings * (float(outline.call(a)) if outline.is_valid() else 1.0)
		var q := c + (Vector2(cos(a), sin(a)) * r * f).rotated(turn)
		var e: Array = on.call(q.x, q.y)
		return [(e[0] as Vector3) + (e[1] as Vector3) * lift, col if rim.r < 0.0 else col.lerp(rim, smoothstep(0.45, 1.0, float(i) / rings)), FAR], (on.call(c.x, c.y) as Array)[1], 0.5)


# A flat pouch blown up: outline (corners in its own flat drawing, round a middle at mid), th thick, its hem hw wide. Its face is +z.
static func pouch(st: SurfaceTool, xf: Transform3D, outline: Array, mid: Vector2, th: float, col: Color, hem_col: Color, hw := 0.012, back := true) -> void:
	var m := outline.size()
	var run := [0.0]
	for i in m:
		run.append(float(run[i]) + (outline[i] as Vector2).distance_to(outline[(i + 1) % m]))
	const RINGS := [1.0, 0.975, 0.89, 0.7, 0.38, 0.0]
	for sg: float in ([1.0, -1.0] if back else [1.0]):
		MS._sheet(st, RINGS.size() - 1, m, func(i: int, j: int) -> Array:
			var f: float = RINGS[i]
			var o: Vector2 = outline[j % m]
			var p := mid.lerp(o, f)
			var d := (1.0 - f) * mid.distance_to(o)
			var up := sqrt(maxf(1.0 - f * f, 0.0))
			# (a narrow place can't rise as high as a wide one)
			up *= minf(1.0, 0.55 + mid.distance_to(o) * 1.6)
			return [xf * Vector3(p.x, p.y, sg * th * 0.5 * up), col, Vector2(run[j], d * 1.7)], xf.basis.z * sg, 0.2)
	var pts := []
	var outs := []
	for i in m + 1:
		var o: Vector2 = outline[i % m]
		var t: Vector2 = (outline[(i + 1) % m] as Vector2) - outline[(i - 1 + m) % m]
		var out := Vector2(t.y, -t.x).normalized()
		if out.dot(o - mid) < 0.0:
			out = -out
		pts.append(xf * Vector3(o.x, o.y, 0))
		outs.append(xf.basis * Vector3(out.x, out.y, 0))
	hem(st, pts, outs, hw, hem_col)


# The little valve they are blown up through, its plug pushed in.
static func valve(k: Dictionary, at: Vector3, out: Vector3, col := Color(0.93, 0.94, 0.95, 0.4), part := "", size := 1.0) -> void:
	MS._turn(MS._s(k, "x_plastic", part), Transform3D(MS._to(out).scaled(Vector3.ONE * size), at), [[0.0165, -0.004, col], [0.0165, 0.0012], [0.0085, 0.0022], [0.0072, 0.0035, null, true], [0.0068, 0.0125], [0.0088, 0.0128, null, true], [0.0088, 0.0165], [0.0072, 0.0178], [0.0, 0.0182]], 16, 0.3)


# ---------------------------------------------------------------- the rubber ducky

const DUCKS := {
	"yellow": [Color(1.0, 0.8, 0.09), Color(0.99, 0.47, 0.08), Color(1.0, 0.55, 0.32)],
	"devil": [Color(0.86, 0.11, 0.13), Color(0.99, 0.72, 0.16), Color(0.62, 0.03, 0.12)],
	"angel": [Color(0.9, 0.87, 0.83), Color(0.99, 0.64, 0.2), Color(0.97, 0.6, 0.64)],
}   # (body, bill, cheeks)
const BODY := Vector3(0, 0.125, -0.012)
const HEAD := Vector3(0, 0.294, 0.066)


static func _oval(p: Vector3, c: Vector3, r: Vector3) -> float:   # (how far outside an ellipsoid p is, near enough)
	var q := (p - c) / r
	var a := q.length()
	return a * (a - 1.0) / maxf((q / r).length(), 0.0001)


static func _melt(a: float, b: float, k: float) -> float:   # (two shapes run together over k)
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


static var _tail := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(44.0)), Vector3(0, 0.196, -0.158)).affine_inverse()
static func _duck(p: Vector3) -> float:
	var d := _oval(p, Vector3(0, 0.122, -0.022), Vector3(0.143, 0.124, 0.158))
	d = _melt(d, _oval(p, Vector3(0, 0.133, 0.072), Vector3(0.118, 0.116, 0.095)), 0.07)
	d = _melt(d, _oval(_tail * p, Vector3.ZERO, Vector3(0.062, 0.03, 0.078)), 0.07)
	d = _melt(d, _oval(p, HEAD, Vector3(0.094, 0.09, 0.092)), 0.042)
	var q := Vector3(absf(p.x), p.y, p.z)
	return _melt(d, _oval(q, Vector3(0.043, 0.272, 0.112), Vector3(0.046, 0.042, 0.042)), 0.035)


# From inside it out along d to its skin.
static func _skin(from: Vector3, d: Vector3) -> Vector3:
	var t := 0.05
	for i in 14:
		var f := _duck(from + d * t)
		t -= f * 0.92
		if absf(f) < 0.00004:
			break
	return from + d * maxf(t, 0.0)


static func _skin_out(p: Vector3) -> Vector3:
	const E := 0.0015
	return Vector3(_duck(p + Vector3(E, 0, 0)) - _duck(p - Vector3(E, 0, 0)), _duck(p + Vector3(0, E, 0)) - _duck(p - Vector3(0, E, 0)), _duck(p + Vector3(0, 0, E)) - _duck(p - Vector3(0, 0, E))).normalized()


# One skin from under its belly to the top of its head: rays out of a middle that moves up from the body's to the head's.
static var _hide := []
const HIDE_N := 48
static func _hide_rows() -> Array:
	if not _hide.is_empty():
		return _hide
	var axis := (HEAD - BODY).normalized()
	var fwd := Vector3.RIGHT.cross(axis)
	var rows := []
	for i in 23:
		rows.append([BODY, lerpf(-90.0, 24.0, i / 22.0)])
	for i in range(1, 8):
		rows.append([BODY.lerp(HEAD, i / 8.0), lerpf(24.0, -20.0, i / 8.0)])
	for i in 18:
		rows.append([HEAD, lerpf(-20.0, 90.0, i / 17.0)])
	for r: Array in rows:
		var e := deg_to_rad(r[1])
		var row := PackedVector3Array()
		for j in HIDE_N:
			var a := TAU * j / HIDE_N
			var p := _skin(r[0], (Vector3.RIGHT * sin(a) + fwd * -cos(a)) * cos(e) + axis * sin(e))
			p.y = maxf(p.y, 0.0)   # (it sits on a flat patch)
			row.append(p)
		_hide.append(row)
	return _hide


static func _ducky(k: Dictionary, look: String) -> void:
	var c := _al(DUCKS[look][0], 0.85)
	var bill := _al(DUCKS[look][1], 0.8)
	var st := MS._s(k, "x_softvinyl")
	var hide := _hide_rows()
	MS._sheet(st, hide.size() - 1, HIDE_N, func(i: int, j: int) -> Array: return [hide[i][j % HIDE_N], c, Vector2.ZERO], func(p: Vector3) -> Vector3: return p - _nearest(p, [BODY, HEAD]), 0.2)
	for sx: float in [-1.0, 1.0]:
		_duck_wing(st, sx, c)
	var face := func(u: float, v: float) -> Array:
		var p := _skin(HEAD, Vector3(u, v, 1.0).normalized())
		return [p, _skin_out(p)]
	_bill(st, Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, 0.27, 0.142)), 0.047, 0.066, 0.023, bill, Vector2.ZERO)
	for sx: float in [-1.0, 1.0]:
		spot(st, face, Vector2(sx * 0.93, -0.27), Vector2(0.2, 0.17), _al(DUCKS[look][2], 0.25), 0.0006, 20, 0.0, Callable(), c, 4)
		_eye(st, face, Vector2(sx * 0.52, 0.3), Vector2(0.165, 0.225), sx, 0.0008)
	match look:
		"yellow":   # (a curl on its head)
			for e: Array in [[-0.3, 0.05, 0.9], [0.05, 0.064, 1.0], [0.4, 0.045, 0.85]]:
				var pts := []
				var rr := []
				for i in 8:
					var f := i / 7.0
					pts.append(HEAD + Vector3(sin(float(e[0])) * f * 0.04, 0.083 + sin(f * 2.3) * float(e[1]) * 0.72, -0.012 - (1.0 - cos(f * 2.3)) * float(e[1]) * 0.55))
					rr.append(0.0115 * float(e[2]) * sqrt(maxf(1.0 - f * f, 0.012)))
				pipe(st, pts, rr, c, 10, 0.3)
		"devil":
			var horn := Color(0.17, 0.07, 0.1, 0.9)
			for sx: float in [-1.0, 1.0]:
				var pts := []
				var rr := []
				for i in 10:
					var f := i / 9.0
					pts.append(HEAD + Vector3(sx * (0.046 + 0.034 * sin(f * 1.9)), 0.07 + 0.078 * f, 0.004 + 0.026 * f * f))
					rr.append(0.0185 * pow(1.0 - f, 0.72) + 0.0012)
				pipe(st, pts, rr, horn, 14, 0.3)
				# a brow that means it
				spot(st, face, Vector2(sx * 0.54, 0.6), Vector2(0.27, 0.082), INK, 0.0026, 18, sx * 0.48, func(a: float) -> float: return 1.0 - 0.25 * absf(sin(a * 2.0)))
			# the tail: up out of its feathers, with a spade at its end
			var tail := []
			for i in 13:
				var f := i / 12.0
				tail.append(Vector3(0.014 * sin(f * 5.0), 0.213 + 0.135 * f, -0.2 - 0.05 * sin(f * 3.4) + 0.012 * f))
			pipe(st, tail, 0.0058, horn, 8, 0.3)
			var spade := []
			for p: Vector2 in [Vector2(0.0, 0.052), Vector2(0.013, 0.034), Vector2(0.028, 0.012), Vector2(0.031, 0.0), Vector2(0.024, -0.004), Vector2(0.01, 0.002), Vector2(0.0, 0.0), Vector2(-0.01, 0.002), Vector2(-0.024, -0.004), Vector2(-0.031, 0.0), Vector2(-0.028, 0.012), Vector2(-0.013, 0.034)]:
				spade.append(p)
			for sg: float in [1.0, -1.0]:
				MS._sheet(st, 3, 12, func(i: int, j: int) -> Array:
					var f: float = [1.0, 0.8, 0.4, 0.0][i]
					var p := Vector2(0, 0.015).lerp(spade[j % 12], f)
					return [(tail[12] as Vector3) + Vector3(p.x, p.y - 0.003, sg * 0.0075 * sqrt(maxf(1.0 - f * f, 0.0))), horn, Vector2.ZERO], Vector3(0, 0, sg), 0.3)
			# one tooth over its lip
			MS._turn(st, Transform3D(MS._to(Vector3(0.0, -1.0, 0.16)), Vector3(0.024, 0.2615, 0.1845)), [[0.0052, -0.003, PAPER], [0.0046, 0.004], [0.0022, 0.0095], [0.0, 0.0115]], 10, 0.3)
		"angel":
			var ring := []
			var tip := Basis(Vector3.RIGHT, 0.2)
			var at := HEAD + Vector3(0, 0.127, -0.012)
			for i in 37:
				var a := TAU * (i % 36) / 36.0
				ring.append(at + tip * Vector3(cos(a) * 0.063, 0, sin(a) * 0.063))
			var gold := Color(1.0, 0.8, 0.28, 0.0)
			FK.sweep(MS._s(k, "x_gilt"), ring, ring.map(func(_p: Vector3) -> float: return 0.0088), gold, 12, 0.3, Vector3.UP, false)
			pipe(MS._s(k, "x_gilt"), [HEAD + Vector3(0, 0.07, -0.052), HEAD + Vector3(0, 0.1, -0.066), at + tip * Vector3(0, 0, -0.063)], 0.003, gold, 8, 0.3)


# A wing laid on its side: round in front, three feathers behind, their ends off the body and turned up a little.
static func _duck_wing(st: SurfaceTool, sx: float, c: Color) -> void:
	const N := 44
	var lay := Basis(Vector3.RIGHT, 0.3)   # (pointing up behind)
	var mid := Vector3(0, 0.146, -0.026)
	var edge := func(a: float) -> float:   # (a 0: toward the tail)
		var w := wrapf(a, -PI, PI)
		var back := smoothstep(1.35, 0.7, absf(w))
		return lerpf(0.074 - 0.012 * cos(w), 0.1 + 0.014 * cos(w) - 0.019 * pow(absf(sin(w * 2.55 + PI * 0.5 * 0.0)), 1.0) * 1.0, back)
	var on := func(f: float, a: float, up: float) -> Vector3:
		var r: float = float(edge.call(a)) * f
		var q := lay * Vector3(0, sin(a) * r * 0.78, -cos(a) * r)
		var p := mid + q
		var hit := _skin(Vector3(0, p.y, p.z), Vector3(sx, 0, 0))
		return hit + Vector3(sx * up, 0, 0)
	const RINGS := [1.0, 1.0, 0.95, 0.86, 0.72, 0.55, 0.36, 0.17, 0.0]
	MS._sheet(st, RINGS.size() - 1, N, func(i: int, j: int) -> Array:
		var a := TAU * (j % N) / N
		var w := wrapf(a, -PI, PI)
		var f: float = RINGS[i]
		var lift := 0.011 * smoothstep(1.9, 0.3, absf(w)) * smoothstep(0.35, 1.0, f)
		var up := 0.0195 * pow(maxf(1.0 - pow(f, 3.0), 0.0), 0.6) + lift
		# (the quills between its feathers)
		up -= 0.0045 * smoothstep(1.35, 0.9, absf(w)) * exp(-pow((absf(w) - 0.42) / 0.11, 2.0)) * smoothstep(0.25, 0.6, f)
		return [on.call(f, a, -0.006 if i == 0 else up + 0.001), c, Vector2.ZERO], Vector3(sx, 0, 0), 0.25)


# A smiling bill, its root at xf's origin, w half as wide, l long, h half as thick.
static func _bill(st: SurfaceTool, xf: Transform3D, w: float, l: float, h: float, col: Color, uv: Vector2) -> void:
	const N := 24
	const R := 11
	for low: bool in [true, false]:
		var ll := l * (0.76 if low else 1.0)
		MS._sheet(st, R, N, func(i: int, j: int) -> Array:
			var f := sin(PI * 0.5 * i / R)
			var a := TAU * (j % N) / N
			var round := sqrt(maxf(1.0 - pow(f, 3.4), 0.0))
			var ww := w * (0.86 if low else 1.0) * (0.9 + 0.32 * sin(f * 2.5)) * round
			var x := cos(a) * ww
			var s := sin(a)
			var hh := h * (1.0 - 0.52 * f) * (0.35 + 0.65 * round) * (0.55 if low else 1.0) * (1.0 if i < R else 0.0)
			var y := s * hh * ((0.42 if s < 0.0 else 1.0) if not low else (1.0 if s < 0.0 else 0.5))
			y += h * (1.05 * pow(x / w, 2.0) * (1.0 - 0.35 * f) + 1.0 * f * f - 0.55 * f) - (h * 0.62 if low else 0.0)
			return [xf * Vector3(x, y, ll * f - 0.012 * (l / 0.066)), col.darkened(0.16) if low else col, uv], func(p: Vector3) -> Vector3: return p - xf * Vector3(0, (-0.3 * h if low else 0.3 * h), ll * 0.35), 0.35)


static func _eye(st: SurfaceTool, on: Callable, c: Vector2, r: Vector2, sx: float, lift: float) -> void:
	spot(st, on, c, r, PAPER, lift, 24, sx * 0.1)
	spot(st, on, c + Vector2(-sx * 0.2 * r.x, -0.06 * r.y), r * Vector2(0.68, 0.76), INK, lift * 2.0, 22, sx * 0.1)
	spot(st, on, c + Vector2(-sx * 0.2 * r.x + 0.2 * r.x, 0.26 * r.y), r * 0.25, PAPER, lift * 3.0, 12)
	spot(st, on, c + Vector2(-sx * 0.2 * r.x - 0.2 * r.x, -0.36 * r.y), r * 0.12, PAPER, lift * 3.0, 8)


# ---------------------------------------------------------------- rings, blown up

# Part of a ring: way(th) -> [the middle of the tube there, out from the ring's middle]; r (out, up) the tube's half size. The sheet goes
# from th0 to th1 round it and, round the tube, from low(th) to high(th) (0 its outside, a quarter turn its top). swell(th, ph): how
# much further out.
static func hoop(st: SurfaceTool, way: Callable, r: Vector2, th0: float, th1: float, n: int, low: Callable, high: Callable, m: int, col, seed := 0.2, swell := Callable(), plain := false) -> void:
	MS._sheet(st, n, m, func(i: int, j: int) -> Array:
		var th := lerpf(th0, th1, float(i) / n)
		var ph := lerpf(low.call(th), high.call(th), float(j) / m)
		var e: Array = way.call(th)
		var o: Vector3 = e[1]
		var s: float = swell.call(th, ph) if swell.is_valid() else 0.0
		var p := (e[0] as Vector3) + o * cos(ph) * (r.x + s) + Vector3.UP * sin(ph) * (r.y + s)
		var near := absf(wrapf(ph, -PI * 0.5, PI * 0.5))   # (its welds run round its outside and its inside)
		return [p, col.call(th, ph) if col is Callable else col, FAR if plain else Vector2(Vector2(p.x, p.z).length() * th, near * (r.x + r.y) * 0.5)],
			func(p: Vector3) -> Vector3: return p - _hub(way, p), seed)


static func _hub(way: Callable, p: Vector3) -> Vector3:   # (the middle of the tube nearest p)
	var best := Vector3.ZERO
	var far := 1e9
	for i in 48:
		var c: Vector3 = way.call(TAU * i / 48.0)[0]
		if c.distance_squared_to(p) < far:
			far = c.distance_squared_to(p)
			best = c
	return best


static func _hems(st: SurfaceTool, way: Callable, r: float, w: float, col: Callable, n: int) -> void:
	for sg: float in [1.0, -1.0]:
		var pts := []
		var outs := []
		for i in n + 1:
			var e: Array = way.call(TAU * (i % n) / n)
			pts.append((e[0] as Vector3) + (e[1] as Vector3) * r * sg)
			outs.append((e[1] as Vector3) * sg)
		hem(st, pts, outs, w, col.call(0.0))


const RING_R := 0.36
const RING_T := Vector2(0.123, 0.116)


static func _ring(k: Dictionary, look: String) -> void:
	var st := MS._s(k, "x_blown")
	var way := func(th: float) -> Array:
		var o := Vector3(cos(th), 0, sin(th))
		return [o * RING_R + Vector3(0, RING_T.y, 0), o]
	var flat := func(ph: float) -> Callable: return func(_th: float) -> float: return ph
	match look:
		"candy":
			for i in 8:
				var c := Color(0.89, 0.1, 0.13) if i % 2 == 0 else Color(0.97, 0.97, 0.95)
				hoop(st, way, RING_T, TAU * (i - 0.5) / 8.0, TAU * (i + 0.5) / 8.0, 8, flat.call(-PI), flat.call(PI), 22, c, 0.2)
			_hems(st, way, RING_T.x, 0.007, func(_t: float) -> Color: return Color(0.95, 0.93, 0.92), 64)
			# a line round it to hold on to, in four loops
			var rope := Color(0.93, 0.89, 0.78, 0.13)
			for i in 4:
				var pts := []
				for j in 17:
					var f := j / 16.0
					var th := TAU * (i + f) / 4.0 + TAU / 16.0
					var ph := lerpf(0.62, 0.2, sin(PI * f))
					var e: Array = way.call(th)
					pts.append((e[0] as Vector3) + (e[1] as Vector3) * cos(ph) * (RING_T.x + 0.0065) + Vector3.UP * sin(ph) * (RING_T.y + 0.0065))
				pipe(MS._s(k, "x_rope"), pts, 0.0062, rope, 8, 0.2, false)
				# (each end goes under a tab welded on)
				var th := TAU * i / 4.0 + TAU / 16.0
				var tab := func(u: float, v: float) -> Array:
					var e: Array = way.call(th + u / 0.45)
					var ph := 0.62 + v / RING_T.x
					var out := (e[1] as Vector3) * cos(ph) + Vector3.UP * sin(ph)
					return [(e[0] as Vector3) + (e[1] as Vector3) * cos(ph) * RING_T.x + Vector3.UP * sin(ph) * RING_T.y + out * 0.0125 * exp(-pow(v / 0.016, 4.0)), out]
				spot(st, tab, Vector2.ZERO, Vector2(0.027, 0.042), Color(0.88, 0.09, 0.12) if i % 2 == 1 else Color(0.97, 0.97, 0.95), 0.0016, 24, 0.0, func(a: float) -> float: return 1.0 / pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), 0.2), Color(-1, 0, 0), 5)
		"donut":
			var dough := Color(0.86, 0.6, 0.33)
			var ice := Color(0.98, 0.5, 0.68)
			var outer := func(th: float) -> float: return 0.36 + 0.13 * sin(th * 7.0 + 0.6) + 0.1 * sin(th * 11.0 + 2.0) + 0.05 * sin(th * 4.0)
			var inner := func(th: float) -> float: return PI - 0.42 - 0.11 * sin(th * 5.0 + 1.2) - 0.07 * sin(th * 8.0 + 0.4)
			hoop(st, way, RING_T, 0.0, TAU, 72, func(th: float) -> float: return float(inner.call(th)) - 0.09 - TAU, func(th: float) -> float: return float(outer.call(th)) + 0.09, 16,
					func(_t: float, ph: float) -> Color: return dough.lerp(Color(0.95, 0.78, 0.5), smoothstep(0.6, 0.0, absf(wrapf(ph, -PI * 0.5, PI * 0.5)))), 0.2)   # (paler round its middle, where a real one floats in the fat)
			_hems(st, way, RING_T.x, 0.007, func(_t: float) -> Color: return Color(0.93, 0.76, 0.5), 64)
			# the icing: thick, its edge rolled
			var thick := func(th: float, ph: float) -> float:
				var d := minf(ph - float(outer.call(th)), float(inner.call(th)) - ph) * RING_T.x
				return 0.0135 * sqrt(maxf(1.0 - pow(1.0 - clampf(d / 0.02, 0.0, 1.0), 2.0), 0.0)) - 0.001
			const AT := [0.0, 0.006, 0.02, 0.05, 0.1, 0.2, 0.35, 0.5, 0.65, 0.8, 0.9, 0.95, 0.98, 0.994, 1.0]
			MS._sheet(MS._s(k, "x_softvinyl"), 96, AT.size() - 1, func(i: int, j: int) -> Array:
				var th := TAU * (i % 96) / 96.0
				var ph := lerpf(outer.call(th), inner.call(th), AT[j])
				var e: Array = way.call(th)
				var s: float = thick.call(th, ph)
				return [(e[0] as Vector3) + (e[1] as Vector3) * cos(ph) * (RING_T.x + s) + Vector3.UP * sin(ph) * (RING_T.y + s), _al(ice, 0.9), FAR], Vector3.UP, 0.3)
			var colors := [Color(0.99, 0.86, 0.2), Color(0.25, 0.72, 0.9), Color(0.98, 0.98, 0.96), Color(0.45, 0.8, 0.35), Color(0.93, 0.25, 0.3), Color(0.6, 0.4, 0.85)]
			for i in 52:
				var th := TAU * (i + 0.7 * _h(i, 0.1)) / 52.0
				var ph := lerpf(0.85, PI - 0.85, fposmod(i * 0.618 + 0.1 * _h(i, 0.5), 1.0))
				var e: Array = way.call(th)
				var up := ((e[1] as Vector3) * cos(ph) / RING_T.x + Vector3.UP * sin(ph) / RING_T.y).normalized()
				var along := Vector3(-sin(th), 0, cos(th))
				var turn := PI * _h(i, 0.8)
				var d := along * cos(turn) + up.cross(along) * sin(turn)
				var s: float = thick.call(th, ph)
				var at := (e[0] as Vector3) + (e[1] as Vector3) * cos(ph) * (RING_T.x + s) + Vector3.UP * sin(ph) * (RING_T.y + s)
				FK.into(MS._s(k, "x_softvinyl"), Transform3D(Basis(d.cross(up), d, up), at + up * 0.0015), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.0074, 0.0225, 0.0066), _al(colors[i % 6], 0.9), 6, 8, 0.1, func(q: Vector3) -> float: return 0.16 * (1.0 - absf(q.y)) * absf(q.y) * 2.0))
		"wave":
			var deep := Color(0.05, 0.33, 0.66)
			var mid := Color(0.13, 0.62, 0.82)
			var pale := Color(0.72, 0.92, 0.95)
			# waves all round: round hollows between sharp crests that lean one way
			var crest := func(n: float, off: float, low: float, high: float) -> Callable:
				return func(th: float) -> float:
					var x := fposmod(th * n / TAU + off, 1.0)
					return lerpf(high, low, pow(sin(PI * pow(x, 1.45)), 0.8))
			var edges := [flat.call(-PI * 0.93), crest.call(9.0, 0.0, 0.02, 0.62), crest.call(9.0, 0.0, 0.13, 0.76), crest.call(9.0, 0.45, 0.78, 1.32), crest.call(9.0, 0.45, 0.88, 1.43), flat.call(PI * 1.07)]
			var cols := [deep, Color(0.97, 0.98, 0.98), mid, Color(0.97, 0.98, 0.98), pale]
			for i in 5:
				hoop(st, way, RING_T, 0.0, TAU, 108 if i > 0 else 108, edges[i], edges[i + 1], [10, 1, 4, 1, 9][i], cols[i], 0.2)
			_hems(st, way, RING_T.x, 0.007, func(_t: float) -> Color: return Color(0.55, 0.82, 0.92), 64)
			var on := func(u: float, v: float) -> Array:   # (metres round it and across its top)
				var e: Array = way.call(u / RING_R)
				var ph := PI * 0.5 + v / RING_T.x
				var out := ((e[1] as Vector3) * cos(ph) / RING_T.x + Vector3.UP * sin(ph) / RING_T.y).normalized()
				return [(e[0] as Vector3) + (e[1] as Vector3) * cos(ph) * RING_T.x + Vector3.UP * sin(ph) * RING_T.y, out]
			for i in 7:   # starfish
				var c := Vector2((i + 0.3 * _h(i, 0.6)) / 7.0 * TAU * RING_R, 0.055 + 0.02 * _h(i, 0.2))
				var star := func(a: float) -> float: return lerpf(0.5, 1.0, pow(0.5 + 0.5 * cos(a * 5.0), 1.6))
				spot(st, on, c, Vector2.ONE * (0.034 + 0.008 * _h(i, 0.9)), [Color(0.98, 0.5, 0.36), Color(0.99, 0.78, 0.3)][i % 2], 0.0009, 40, _h(i, 0.4) * TAU, star, Color(-1, 0, 0), 3)
	valve(k, Vector3(cos(2.05) * 0.3, RING_T.y * 1.78 + (0.012 if look == "donut" else 0.0), sin(2.05) * 0.3), Vector3(-cos(2.05) * 0.45, 1, -sin(2.05) * 0.45))


# ---------------------------------------------------------------- the beach ball

const BALLS := {
	"sunset": [Color(0.96, 0.33, 0.3), Color(0.98, 0.95, 0.86), Color(0.99, 0.66, 0.16), Color(0.98, 0.95, 0.86), Color(0.86, 0.22, 0.53), Color(0.98, 0.95, 0.86), Color(0.98, 0.95, 0.86)],
	"ocean": [Color(0.07, 0.3, 0.6), Color(0.97, 0.98, 0.97), Color(0.1, 0.7, 0.75), Color(0.97, 0.98, 0.97), Color(0.52, 0.83, 0.36), Color(0.97, 0.98, 0.97), Color(0.99, 0.82, 0.2)],
}   # six panels, and its caps
const BALL_R := 0.29


static func _ball(k: Dictionary, look: String) -> void:
	k["@Ball"] = Transform3D(Basis(Vector3.RIGHT, 0.42) * Basis(Vector3.BACK, 0.3), Vector3(0, BALL_R, 0))
	var st := MS._s(k, "x_blown", "Ball")
	var cap := deg_to_rad(73.0)
	var at := func(lat: float, f: float, i: int) -> Vector3:   # (a panel swells a little between its welds)
		var a := TAU * (i + f) / 6.0
		var r := BALL_R * (1.0 - 0.02 * pow(absf(2.0 * f - 1.0), 6.0) * cos(lat))
		return Vector3(cos(a) * cos(lat), sin(lat), sin(a) * cos(lat)) * r
	const ACROSS := [0.0, 0.03, 0.1, 0.25, 0.5, 0.75, 0.9, 0.97, 1.0]
	for i in 6:
		MS._sheet(st, 22, 8, func(m: int, j: int) -> Array:
			var lat := lerpf(-cap, cap, m / 22.0)
			var f: float = ACROSS[j]
			return [at.call(lat, f, i), BALLS[look][i], Vector2(BALL_R * lat, minf(f, 1.0 - f) * TAU / 6.0 * cos(lat) * BALL_R)], at.call(0.0, 0.5, i), 0.1 * i)
	for sg: float in [1.0, -1.0]:
		MS._sheet(st, 6, 36, func(m: int, j: int) -> Array:
			var lat := lerpf(cap - deg_to_rad(2.2), PI * 0.5, m / 6.0)
			var a := TAU * (j % 36) / 36.0
			var r := BALL_R + 0.0012
			return [Vector3(cos(a) * cos(lat), sg * sin(lat), sin(a) * cos(lat)) * r, BALLS[look][6], Vector2(TAU * j / 36.0 * 0.08, (lat - cap + 0.04) * BALL_R)], Vector3(0, sg, 0), 0.7)
	valve(k, Vector3(cos(0.52) * cos(1.02), sin(1.02), sin(0.52) * cos(1.02)) * (BALL_R - 0.001), Vector3(cos(0.52) * cos(1.02), sin(1.02), sin(0.52) * cos(1.02)), Color(0.94, 0.95, 0.95, 0.4), "Ball", 0.8)


# ---------------------------------------------------------------- the air mattress

const MATS := {
	"blue": [[Color(0.08, 0.36, 0.76), Color(0.95, 0.97, 0.98)], Color(0.08, 0.36, 0.76)],
	"rainbow": [[Color(0.93, 0.22, 0.27), Color(0.98, 0.55, 0.16), Color(0.99, 0.83, 0.2), Color(0.3, 0.75, 0.38), Color(0.16, 0.55, 0.88), Color(0.55, 0.32, 0.78)], Color(0.97, 0.97, 0.96)],
	"lime": [[Color(0.66, 0.88, 0.2), Color(0.98, 0.42, 0.64)], Color(0.66, 0.88, 0.2)],
}   # its tubes, its pillow
const TUBES := 6
const MAT_W := 0.336       # half its width inside the hem
const MAT_MID := 0.066


static func _mattress(k: Dictionary, look: String) -> void:
	var st := MS._s(k, "x_blown")
	var paint: Array = MATS[look][0]
	var z0 := -0.655
	var z1 := 0.905
	var wide := MAT_W * 2.0 / TUBES
	const DOWN := [0.0, 0.004, 0.014, 0.032, 0.06]
	var zs := []
	for d: float in DOWN:
		zs.append(z0 + d)
	for i in range(1, 8):
		zs.append(lerpf(z0 + 0.06, z1 - 0.06, i / 8.0))
	for i in 5:
		zs.append(z1 - float(DOWN[4 - i]))
	const ACROSS := [-1.0, -0.985, -0.92, -0.75, -0.42, 0.0, 0.42, 0.75, 0.92, 0.985, 1.0]
	for i in TUBES:
		var x0 := -MAT_W + wide * (i + 0.5)
		for sg: float in [1.0, -1.0]:
			MS._sheet(st, zs.size() - 1, ACROSS.size() - 1, func(m: int, j: int) -> Array:
				var s: float = ACROSS[j]
				var d := minf(float(zs[m]) - z0, z1 - float(zs[m]))
				var e := sqrt(maxf(1.0 - pow(1.0 - minf(d / 0.06, 1.0), 2.0), 0.0))
				var up := (0.004 + (MAT_MID - 0.004) * sqrt(maxf(1.0 - s * s, 0.0))) * e
				# (its ends draw in between the welds)
				var z: float = float(zs[m]) + 0.012 * s * s * (1.0 - minf(d / 0.06, 1.0)) * (1.0 if float(zs[m]) < 0.0 else -1.0)
				return [Vector3(x0 + s * wide * 0.5, MAT_MID + sg * up, z), paint[i % paint.size()], Vector2(z, minf((1.0 - absf(s)) * wide * 0.5, d + 0.002))], Vector3(0, sg, 0), 0.13 * i + 0.05)
	# the pillow across its head, fatter, in three
	var p0 := -0.905
	var p1 := -0.668
	const FAT := 0.088
	var xs := []
	for i in 3:
		for s: float in ([-1.0, -0.97, -0.86, -0.6, 0.0, 0.6, 0.86, 0.97] if i < 2 else [-1.0, -0.97, -0.86, -0.6, 0.0, 0.6, 0.86, 0.97, 1.0]):
			xs.append([(i - 1) * MAT_W / 1.5 + s * MAT_W / 3.0, s, i])
	var pz := []
	for f: float in [0.0, 0.02, 0.07, 0.16, 0.3, 0.5, 0.7, 0.84, 0.93, 0.98, 1.0]:
		pz.append(lerpf(p0, p1, f))
	for sg: float in [1.0, -1.0]:
		MS._sheet(st, pz.size() - 1, xs.size() - 1, func(m: int, j: int) -> Array:
			var z: float = pz[m]
			var f := (z - p0) / (p1 - p0) * 2.0 - 1.0
			var x: float = xs[j][0]
			var s: float = xs[j][1]
			var across := 0.78 + 0.22 * sqrt(maxf(1.0 - s * s, 0.0))
			var de := (MAT_W - absf(x)) / 0.07
			across *= sqrt(maxf(1.0 - pow(1.0 - minf(de, 1.0), 2.0), 0.0))
			var up := FAT * pow(maxf(1.0 - f * f, 0.0), 0.5) * across
			var y := MAT_MID + (up * 1.15 if sg > 0.0 else -minf(up, MAT_MID))
			return [Vector3(x, y, z), MATS[look][1], Vector2(x, minf(minf(z - p0, p1 - z), MAT_W - absf(x)))], Vector3(0, sg, 0), 0.8)
	# the hem right round, and the strip between the two
	var rim := Color(0.93, 0.95, 0.97) if look != "lime" else Color(0.98, 0.75, 0.85)
	var pts := Chairs.bent([Vector3(0, MAT_MID, p0), Vector3(MAT_W, MAT_MID, p0), Vector3(MAT_W, MAT_MID, z1), Vector3(-MAT_W, MAT_MID, z1), Vector3(-MAT_W, MAT_MID, p0), Vector3(0, MAT_MID, p0)], 0.03, 5)
	var outs := []
	for i in pts.size():
		var t: Vector3 = (pts[(i + 1) % pts.size()] as Vector3) - pts[i - 1] if i > 0 and i < pts.size() - 1 else Vector3.RIGHT
		outs.append(Vector3(t.z, 0, -t.x).normalized())
	hem(st, pts, outs, 0.02, rim)
	hem(st, [Vector3(-MAT_W, MAT_MID, p1), Vector3(MAT_W, MAT_MID, p1)], [Vector3(0, 0, 1), Vector3(0, 0, 1)], z0 - p1 + 0.012, rim)
	valve(k, Vector3(-MAT_W + wide * 0.5, MAT_MID * 1.95, 0.8), Vector3.UP)
	valve(k, Vector3(MAT_W * 0.66, MAT_MID + FAT * 1.1, -0.79), Vector3.UP)


# ---------------------------------------------------------------- the ducky float

const FLOATS := {
	"yellow": [Color(1.0, 0.82, 0.12), Color(0.99, 0.48, 0.1), Color(1.0, 0.88, 0.35), Color(0.97, 0.97, 0.95)],
	"pink": [Color(0.99, 0.56, 0.72), Color(0.99, 0.72, 0.2), Color(1.0, 0.76, 0.85), Color(0.98, 0.98, 0.97)],
}   # body, bill, its hems, handles
const OVAL := Vector2(0.415, 0.475)
const FAT := Vector2(0.17, 0.16)
# its neck and head from the side: [height, how far forward, half its width, half its depth]
const NECK := [[0.2, 0.462, 0.165, 0.14], [0.29, 0.458, 0.143, 0.133], [0.38, 0.452, 0.124, 0.122], [0.455, 0.452, 0.133, 0.134], [0.535, 0.46, 0.178, 0.174], [0.62, 0.468, 0.212, 0.203], [0.715, 0.468, 0.223, 0.211], [0.81, 0.458, 0.202, 0.193], [0.89, 0.446, 0.15, 0.145], [0.935, 0.438, 0.082, 0.08], [0.952, 0.435, 0.0, 0.0]]


static func _neck_at(f: float) -> Array:   # (f 0..1 up it: [middle, half width, half depth])
	var x := f * (NECK.size() - 1)
	var i := mini(int(x), NECK.size() - 2)
	var t := x - i
	var e := []
	for n in 4:
		var a: float = NECK[maxi(i - 1, 0)][n]
		var b: float = NECK[i][n]
		var c: float = NECK[i + 1][n]
		var d: float = NECK[i + 2][n] if i + 2 < NECK.size() else (c if n != 0 else 2.0 * c - b)
		e.append(cubic_interpolate(b, c, a, d, t))
	if i == NECK.size() - 2:   # (its crown closes round)
		var s := sqrt(maxf(1.0 - t * t, 0.0))
		e[2] = float(NECK[i][2]) * s
		e[3] = float(NECK[i][3]) * s
	return [Vector3(0, e[0], e[1]), maxf(e[2], 0.0), maxf(e[3], 0.0)]


static func _neck_on(f: float, a: float) -> Vector3:   # (a 0: straight ahead)
	var e := _neck_at(f)
	return (e[0] as Vector3) + Vector3(sin(a) * float(e[1]), 0, cos(a) * float(e[2]))


static func _float(k: Dictionary, look: String) -> void:
	var st := MS._s(k, "x_blown")
	var c: Color = FLOATS[look][0]
	var rim: Color = FLOATS[look][2]
	var bill: Color = FLOATS[look][1]
	var way := func(th: float) -> Array:
		var p := Vector3(cos(th) * OVAL.x, FAT.y, sin(th) * OVAL.y)
		return [p, Vector3(cos(th) * OVAL.y, 0, sin(th) * OVAL.x).normalized()]
	hoop(st, way, FAT, 0.0, TAU, 56, func(_t: float) -> float: return -PI, func(_t: float) -> float: return PI, 20, c, 0.2)
	_hems(st, way, FAT.x, 0.011, func(_t: float) -> Color: return rim, 60)
	# the floor of its seat, slack
	for sg: float in [1.0, -1.0]:
		MS._sheet(st, 6, 40, func(i: int, j: int) -> Array:
			var f := i / 6.0
			var a := TAU * (j % 40) / 40.0
			return [Vector3(cos(a) * (OVAL.x - FAT.x + 0.03) * f, 0.055 + 0.045 * f * f + 0.002 * sg, sin(a) * (OVAL.y - FAT.x + 0.03) * f), c.darkened(0.06), Vector2(TAU * j / 40.0 * 0.3, (1.0 - f) * 0.3 + 0.012)], Vector3(0, sg, 0), 0.6)
	# its neck and head: two halves, a face and a back, welded up one side, over the crown and down the other
	var run := [0.0]
	const UP := 36
	for i in UP:
		run.append(float(run[i]) + _neck_on((i + 1.0) / UP, PI * 0.5).distance_to(_neck_on(float(i) / UP, PI * 0.5)))
	MS._sheet(st, UP, 28, func(i: int, j: int) -> Array:
		var a := TAU * (j % 28) / 28.0
		var p := _neck_on(float(i) / UP, a)
		return [p, c, Vector2(run[i], absf(p.z - (_neck_at(float(i) / UP)[0] as Vector3).z))], func(p: Vector3) -> Vector3: return p - Vector3(0, p.y, 0.45), 0.35)
	var pts := []
	var outs := []
	for i in range(5, UP * 2 - 4):   # (the hem)
		var f := float(i) / UP if i <= UP else 2.0 - float(i) / UP
		var a := PI * 0.5 if i <= UP else -PI * 0.5
		var d := _neck_on(minf(f + 0.01, 1.0), a) - _neck_on(f - 0.01, a)
		var out := Vector3(d.y, -d.x, 0) if i <= UP else Vector3(-d.y, d.x, 0)
		if i == UP:
			out = Vector3.UP
		pts.append(_neck_on(f, a))
		outs.append(out)
	hem(st, pts, outs, 0.011, rim)
	_bill(st, Transform3D(Basis(Vector3.RIGHT, 0.02), Vector3(0, 0.632, 0.655)), 0.112, 0.16, 0.05, bill, FAR)
	var face := func(u: float, v: float) -> Array:   # (u radians round its head, v how high, 0..1 of its neck and head)
		var p := _neck_on(v, u)
		var out := (_neck_on(v, u + 0.02) - _neck_on(v, u - 0.02)).cross(_neck_on(v - 0.004, u) - _neck_on(v + 0.004, u))
		return [p, out.normalized() * (1.0 if out.dot(p - Vector3(0, 0.7, 0.46)) > 0.0 else -1.0)]
	var glossy := MS._s(k, "x_softvinyl")
	for sx: float in [-1.0, 1.0]:
		if look == "yellow":
			_eye(glossy, face, Vector2(sx * 0.5, 0.662), Vector2(0.185, 0.05), sx, 0.0016)
			spot(glossy, face, Vector2(sx * 0.92, 0.55), Vector2(0.17, 0.03), Color(1.0, 0.58, 0.36, 0.3), 0.0014, 20, 0.0, Callable(), _al(c, 0.6), 4)
		else:
			_shade(k, face, sx)
	if look == "pink":   # (the bridge of its sunglasses)
		var bridge := []
		for i in 9:
			var e: Array = face.call(lerpf(-0.2, 0.2, i / 8.0), 0.672 + 0.008 * sin(PI * i / 8.0))
			bridge.append((e[0] as Vector3) + (e[1] as Vector3) * 0.02)
		pipe(MS._s(k, "x_plastic"), bridge, 0.0085, Color(0.98, 0.98, 0.97, 0.5), 8, 0.3)
	# a tuft
	for e: Array in [[-0.32, 0.075], [0.06, 0.095], [0.42, 0.07]]:
		var curl := []
		var rr := []
		for i in 8:
			var f := i / 7.0
			curl.append(Vector3(sin(float(e[0])) * f * 0.09, 0.932 + sin(f * 2.2) * float(e[1]), 0.43 - (1.0 - cos(f * 2.2)) * float(e[1]) * 0.7))
			rr.append(0.021 * sqrt(maxf(1.0 - f * f, 0.01)))
		pipe(glossy, curl, rr, _al(c, 0.85), 10, 0.3)
	# wings and a tail: pouches welded on, standing off its sides
	var wing := _feathers()
	for sx: float in [-1.0, 1.0]:
		var out := Vector3(sx * cos(0.42), sin(0.42), 0.0)
		var along := Vector3(sx * 0.12, 0.34, -1.0)
		along = (along - out * along.dot(out)).normalized()
		var up := out.cross(along) * (1.0 if out.cross(along).y > 0.0 else -1.0)
		var b := Basis(along, up, along.cross(up))
		var spot_at := Vector3(sx * (OVAL.x + FAT.x * cos(0.42)), FAT.y * (1.0 + sin(0.42)), -0.04) + out * 0.022
		pouch(st, Transform3D(b.scaled_local(Vector3(1.32, 1.32, 1.0)), spot_at - b * Vector3(0.14, 0.055, 0) * 1.32), wing, Vector2(0.14, 0.055), 0.12, c, rim, 0.01)
	var tail := []
	for i in 28:
		var a := TAU * i / 28.0
		tail.append(Vector2(sin(a) * (0.115 - 0.02 * cos(a)), -cos(a) * 0.15 + 0.012 * absf(sin(a * 1.5))))
	pouch(st, Transform3D(Basis(Vector3.RIGHT, -0.95).scaled_local(Vector3(1.3, 1.25, 1.0)), Vector3(0, 0.4, -0.6)), tail, Vector2(0, 0.0), 0.13, c, rim, 0.01)
	# something to hold on to
	for sx: float in [-1.0, 1.0]:
		var grip := []
		for i in 13:
			var a := PI * i / 12.0
			grip.append(Vector3(sx * 0.33 + sx * 0.012 * sin(a), 0.306 + 0.062 * pow(sin(a), 0.7), 0.17 - cos(a) * 0.075))
		pipe(MS._s(k, "x_plastic"), grip, 0.0115, _al(FLOATS[look][3], 0.35), 10, 0.3)
		for z: float in [0.095, 0.245]:
			MS._turn(MS._s(k, "x_plastic"), Transform3D(Basis(Vector3.BACK, -sx * 0.1), Vector3(sx * 0.33, 0.302, z)), [[0.034, -0.012, _al(FLOATS[look][3], 0.35)], [0.034, 0.004], [0.028, 0.009], [0.012, 0.013], [0.0, 0.0135]], 12, 0.3)
	valve(k, Vector3(-0.36, 0.313, -0.24), Vector3(-0.1, 1, -0.05), Color(0.94, 0.95, 0.96, 0.4), "", 1.5)


# A wing's outline, its shoulder at the front (x toward the tail, y up): three feathers behind.
static func _feathers() -> Array:
	var key := [Vector2(-0.03, 0.0), Vector2(-0.045, 0.06), Vector2(-0.015, 0.118), Vector2(0.06, 0.145), Vector2(0.16, 0.152), Vector2(0.26, 0.172), Vector2(0.325, 0.19), Vector2(0.34, 0.165), Vector2(0.3, 0.115), Vector2(0.318, 0.1), Vector2(0.322, 0.07), Vector2(0.27, 0.035), Vector2(0.272, 0.015), Vector2(0.262, -0.015), Vector2(0.2, -0.045), Vector2(0.11, -0.058), Vector2(0.03, -0.045)]
	var out := []
	var m := key.size()
	for i in m:
		for j in 3:
			out.append((key[i] as Vector2).cubic_interpolate(key[(i + 1) % m], key[(i - 1 + m) % m], key[(i + 2) % m], j / 3.0))
	return out


# One glass of its sunglasses: dark, in a white frame, with an arm going back over its cheek.
static func _shade(k: Dictionary, face: Callable, sx: float) -> void:
	var c := Vector2(sx * 0.545, 0.655)
	var r := Vector2(0.345, 0.082)
	var shape := func(a: float) -> float:   # (nearly round, its outer top corner drawn up)
		return 0.92 + 0.3 * pow(maxf(cos(a - (0.75 if sx > 0.0 else PI - 0.75)), 0.0), 5.0)
	spot(MS._s(k, "x_plastic"), face, c, r, Color(0.05, 0.04, 0.08, 0.98), 0.02, 24, 0.0, shape, Color(0.2, 0.1, 0.24, 0.98), 4)
	var behind := func(u: float, v: float) -> Array:
		var e: Array = face.call(u, v)
		return [(e[0] as Vector3) + (e[1] as Vector3) * 0.0175, -(e[1] as Vector3)]
	spot(MS._s(k, "x_plastic"), behind, c, r, Color(0.05, 0.04, 0.08, 0.98), 0.0, 24, 0.0, shape, Color(-1, 0, 0), 1)
	var ring := []
	for i in 25:
		var a := TAU * (i % 24) / 24.0
		var q := c + Vector2(cos(a), sin(a)) * r * float(shape.call(a))
		var e: Array = face.call(q.x, q.y)
		ring.append((e[0] as Vector3) + (e[1] as Vector3) * 0.02)
	var white := Color(0.98, 0.98, 0.97, 0.5)
	pipe(MS._s(k, "x_plastic"), ring, 0.0115, white, 8, 0.3, false)
	var arm := []
	for i in 9:
		var e: Array = face.call(sx * lerpf(0.92, 1.95, i / 8.0), 0.695 - 0.02 * i / 8.0)
		arm.append((e[0] as Vector3) + (e[1] as Vector3) * lerpf(0.016, 0.006, i / 8.0))
	pipe(MS._s(k, "x_plastic"), arm, 0.0095, white, 8, 0.3)
	var on := func(u: float, v: float) -> Array: return face.call(u, v)
	spot(MS._s(k, "x_plastic"), on, c + Vector2(-0.13, 0.03), Vector2(0.075, 0.012), Color(0.93, 0.95, 1.0, 0.95), 0.0212, 14, 0.12)   # (a gleam)


# ---------------------------------------------------------------- the noodles

const TUB := Color(0.1, 0.62, 0.68, 0.35)
# [where it stands (angle, how far from the middle), how far it leans (degrees), how long, color, how it sways]
const NOODLES := [
	[0.3, 0.115, 7.0, 1.36, Color(0.98, 0.38, 0.36), 0.0],
	[1.65, 0.12, 5.5, 1.5, Color(0.62, 0.86, 0.22), 1.3],
	[2.85, 0.11, 8.0, 1.24, Color(0.2, 0.62, 0.95), 2.7],
	[4.05, 0.12, 6.0, 1.42, Color(0.99, 0.8, 0.18), 3.9],
	[5.25, 0.115, 8.5, 1.18, Color(0.98, 0.5, 0.75), 5.1],
	[0.0, 0.0, 0.0, 1.3, Color(0.58, 0.4, 0.86), 2.0],
]
const FOAM := 0.034
const HOLE := 0.0125


# All of them at rest (0), or swayed as far as they go: 1 the cosine of the wave that runs up them, 2 its sine.
static func _sway(which: int) -> Array:
	var a := Umbrella._begin()
	for n in NOODLES.size():
		var e: Array = NOODLES[n]
		var out := Vector3(cos(e[0]), 0, sin(e[0]))
		var lean := deg_to_rad(e[2])
		var long: float = e[3]
		var side := Vector3(cos(float(e[0]) + 0.9), 0, sin(float(e[0]) + 0.9))
		const M := 22
		var pts := []
		for i in M + 1:
			var f := float(i) / M
			var s := f * long
			var p := out * float(e[1]) + Vector3(0, 0.028, 0)
			if n == 5:   # (the one in the middle has flopped over)
				var g := clampf((s - 0.72) / (long - 0.72), 0.0, 1.0)
				var bend := 2.5 * g
				p += Vector3(0, minf(s, 0.72), 0) + (Vector3(0, sin(bend), 0) + Vector3(-0.35, 0, 0.94) * (1.0 - cos(bend))) * (long - 0.72) / 2.5
			else:
				p += out * (sin(lean) * s + 0.1 * f * f * f) + Vector3.UP * (cos(lean) * s - 0.03 * f * f * f)
			if which > 0:
				var ph := float(e[5]) - 2.6 * f
				var free := pow(maxf(f - 0.28, 0.0) / 0.72, 1.5)
				p += side * 0.17 * free * (cos(ph) if which == 1 else -sin(ph))
				p.y -= 0.02 * free
			pts.append(p)
		var frames := []
		var x := Vector3.RIGHT
		for i in M + 1:
			var t: Vector3 = ((pts[mini(i + 1, M)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
			x = (x - t * x.dot(t)).normalized()
			frames.append([pts[i], x, x.cross(t)])
		var c: Color = _al(e[4], 1.0)
		var on := func(i: int, j: int, r: float) -> Vector3:
			var g := TAU * j / 14.0
			var o: Array = frames[i]
			return (o[0] as Vector3) + ((o[1] as Vector3) * cos(g) + (o[2] as Vector3) * sin(g)) * r
		var seed := 0.13 * n + 0.07
		Umbrella._grid(a, M, 14, func(i: int, j: int) -> Vector3: return on.call(i, j, FOAM), func(i: int, j: int) -> Array: return [c, Vector2(j / 14.0, long * i / M)], seed, false, true)
		# (its end: cut square, and the hole down its middle)
		Umbrella._grid(a, 1, 14, func(i: int, j: int) -> Vector3: return on.call(M, j, FOAM if i == 0 else HOLE), func(i: int, j: int) -> Array: return [_al(c.lightened(0.12), 0.0), Vector2(j / 14.0, i * 0.02)], seed, false, true)
		Umbrella._grid(a, 1, 14, func(i: int, j: int) -> Vector3: return on.call(M - i, j, HOLE), func(i: int, j: int) -> Array: return [_al(c.darkened(0.45 + 0.4 * i), 0.0), Vector2(j / 14.0, i * 0.05)], seed, false, true)
		Umbrella._grid(a, 1, 14, func(i: int, j: int) -> Vector3: return on.call(M - 1, j, HOLE * (1.0 - i)), func(_i: int, j: int) -> Array: return [_al(c.darkened(0.9), 0.0), Vector2(j / 14.0, 0.05)], seed, false, true)
	return a


static func _noodles(k: Dictionary) -> void:
	var st := MS._s(k, "x_plastic")
	# a tub with a fat rolled rim, ribs round it and two rope handles
	MS._turn(st, Transform3D(), [[0.0, 0.004, TUB], [0.165, 0.004], [0.172, 0.0], [0.182, 0.002], [0.187, 0.01], [0.194, 0.09, null, true], [0.199, 0.094], [0.2, 0.104], [0.1975, 0.111], [0.2045, 0.2, null, true], [0.2095, 0.204], [0.2105, 0.214], [0.208, 0.221], [0.219, 0.37, null, true],
			[0.231, 0.374], [0.238, 0.383], [0.238, 0.394], [0.231, 0.402], [0.221, 0.402], [0.2145, 0.396], [0.213, 0.386], [0.186, 0.022, null, true], [0.17, 0.012, null, true], [0.0, 0.012]], 48, 0.2)
	for sx: float in [-1.0, 1.0]:
		var at := func(a: float, y: float) -> Vector3: return Vector3(sx * cos(a) * lerpf(0.2085, 0.2185, (y - 0.221) / 0.149), y, sin(a) * lerpf(0.2085, 0.2185, (y - 0.221) / 0.149))
		for a: float in [-0.3, 0.3]:   # (the eyes the rope goes through, and its knots)
			var p: Vector3 = at.call(a, 0.318)
			var out := Vector3(p.x, 0, p.z).normalized()
			MS._turn(st, Transform3D(MS._to(out), p), [[0.021, -0.004, _al(Color(0.97, 0.97, 0.95), 0.35)], [0.021, 0.004], [0.017, 0.0065], [0.0105, 0.0065], [0.009, 0.002]], 18, 0.3)
		var loop := []
		var a0: Vector3 = at.call(-0.3, 0.318)
		var a1: Vector3 = at.call(0.3, 0.318)
		for i in 15:
			var f := i / 14.0
			var o := pow(sin(PI * f), 0.6)
			loop.append(a0.lerp(a1, f) + Vector3(sx * 0.042 * o + sx * 0.006, -0.066 * o, 0))
		pipe(MS._s(k, "x_rope"), loop, 0.0085, Color(0.94, 0.9, 0.78, 0.17), 10, 0.3)
	var rest := _sway(0)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rest)
	k["~Noodles"] = ["x_foam", [m, m, Chairs.moving(rest, [_sway(1), _sway(2)], AABB(Vector3(-0.8, 0, -0.8), Vector3(1.6, 1.8, 1.6)))]]
