# The shapes of the medieval props (medieval_props.gd: the list, and what E does). build(id, k) fills k: buckets as fine_kit.gd's,
# "x_wood:Part" for a part of its own at k["@Part"], k["!Part"] hidden until E, k["flames"] where flames stand. Metres, front +z.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FW = preload("res://scripts/fine_ware.gd")
const TS = preload("res://scripts/tool_shapes.gd")

const OAK := Color(0.5, 0.34, 0.19)
const OLD := Color(0.42, 0.3, 0.19)
const PINE := Color(0.7, 0.52, 0.32)
const ASH := Color(0.66, 0.49, 0.3)
const DARK := Color(0.33, 0.21, 0.13)
const IRON := Color(0.3, 0.31, 0.33, 0.9)
const IRON_W := Color(0.36, 0.37, 0.39, 0.4)
const HEMP := Color(0.74, 0.6, 0.38)
const SACKING := Color(0.68, 0.55, 0.37, 1.0)
const STRAW := Color(0.86, 0.67, 0.33)
const RED := Color(0.62, 0.1, 0.09, 0.15)
const CREAM := Color(0.9, 0.84, 0.68, 0.3)
const GOLD := Color(0.86, 0.64, 0.2, 0.2)


static func build(id: String, k: Dictionary) -> void:
	match id:
		"med_cauldron": _cauldron(k)
		"med_dummy": _dummy(k)
		"med_handcart": _handcart(k)
		"med_stall": _stall(k)
		"med_lectern": _lectern(k)
		"med_cage": _cage(k)
		"med_bucket": _bucket(k)
		"med_sack": _sack(k)
		"med_apples": _apples(k)
		"med_casks": _casks(k)
		"med_rope": load("res://scripts/rope_coil.gd").build(k)   # (wound anew: Dec 27)
		"med_jar": _jar(k)
		"med_workbench": _workbench(k)
		"med_candles": _candles(k)
		"med_banner": _banner(k)
		"med_tankard": _tankard(k)
		"med_scarecrow": _scarecrow(k)
		"med_churn": _churn(k)
		"med_wheel": _wheel(k)
		"med_throne": _throne(k)


# ---------------------------------------------------------------- the kit

static func _s(k: Dictionary, b: String, part := "") -> SurfaceTool:
	return FK.s(k, b if part == "" else "%s:%s" % [b, part])


static func _h(i: float, s := 0.0) -> float:   # (a number 0..1 of its own for each i)
	return fposmod(sin(i * 12.9898 + s * 78.233 + 0.7) * 43758.547, 1.0)


static func _wood(d: Vector3) -> String:   # (the wood whose grain runs nearest along d)
	var a := d.abs()
	return "x_wood" if a.y >= a.x and a.y >= a.z else ("x_plank" if a.x >= a.z else "x_beam")


# A squared timber from a to b, `w` wide towards `side` and `d` the other way, its edges rubbed round.
static func _beam(k: Dictionary, a: Vector3, b: Vector3, w: float, d: float, col: Color, side := Vector3.RIGHT, part := "", r := 0.007, seed := -1.0) -> void:
	var y := (b - a).normalized()
	var x := side - y * side.dot(y)
	if x.length() < 0.05:
		x = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP)
	x = x.normalized()
	var sd := seed if seed >= 0.0 else _h(a.x * 7.1 + b.y * 13.7 + a.z * 3.3 + b.x * 5.9)
	FK.chunk(_s(k, _wood(y), part), (a + b) * 0.5, Vector3(w, a.distance_to(b), d), r, col.lightened(0.07 * (sd - 0.5)), Basis(x, y, x.cross(y)), sd, 2)


# A board, its middle at c (grain along its longest side).
static func _slab(k: Dictionary, c: Vector3, s: Vector3, col: Color, bas := Basis(), part := "", r := 0.006, seed := -1.0) -> void:
	var sd := seed if seed >= 0.0 else _h(c.x * 7.1 + c.y * 13.7 + c.z * 3.3 + s.x)
	var way := bas.x if s.x >= s.y and s.x >= s.z else (bas.y if s.y >= s.z else bas.z)
	FK.chunk(_s(k, _wood(way), part), c, s, r, col.lightened(0.1 * (sd - 0.5)), bas, sd, 2)


# A sheet (rows x cols corners, at.call(i, j) -> [place, colour, uv]) turned to face `out` (a Vector3, or out.call(place)).
static func _sheet(st: SurfaceTool, rows: int, cols: int, at: Callable, out, seed := 0.1) -> void:
	var i := rows / 2 if rows > 1 else 0
	var j := cols / 2 if cols > 1 else 0
	var a: Vector3 = at.call(i, j)[0]
	var b: Vector3 = at.call(i + 1, j)[0]
	var c: Vector3 = at.call(i + 1, j + 1)[0]
	var o: Vector3 = out.call((a + c) * 0.5) if out is Callable else out
	FK.sheet(st, rows, cols, at, (b - a).cross(c - a).dot(o) > 0.0, seed)


# Turned round +y at `xf` (prof as FK.turn's).
static func _turn(st: SurfaceTool, xf: Transform3D, prof: Array, n := 28, seed := 0.1, rad := Callable(), lift := Callable()) -> void:
	FK.into(st, xf, func(t: SurfaceTool) -> void: FK.turn(t, prof, n, seed, rad, lift))


static func _at(p: Vector3, b := Basis()) -> Transform3D:
	return Transform3D(b, p)


# The turn that lays +y along d.
static func _to(d: Vector3) -> Basis:
	d = d.normalized()
	var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized()
	return Basis(x, d, x.cross(d))


# Coopered staves standing on y = 0 at xf: rad(y01) the outside, h high, n of them, th thick, hollow down to `floor01`.
static func _staves(k: Dictionary, xf: Transform3D, rad: Callable, h: float, n: int, th: float, col: Color, floor01 := 0.0, bucket := "x_wood", part := "", rows := 5) -> void:
	var st := _s(k, bucket, part)
	var axis := func(p: Vector3) -> Vector3: return xf.basis * ((xf.affine_inverse() * p) * Vector3(1, 0, 1))
	for i in n:
		var a0 := TAU * i / n
		var da := TAU / n
		var c := col.lightened(0.16 * (_h(i, 0.4) - 0.5)) if _h(i, 0.4) > 0.5 else col.darkened(0.2 * (0.5 - _h(i, 0.4)))
		var top := h + 0.004 * (_h(i, 0.9) - 0.5)
		var sd := _h(i, 0.2)
		var at := func(r: float, a: float, y: float) -> Vector3: return xf * Vector3(cos(a) * r, y, sin(a) * r)
		var fr := [0.0, 0.1, 0.9, 1.0]
		_sheet(st, rows, 3, func(r: int, j: int) -> Array:
			var v := float(r) / rows
			var edge := 0.0035 if j == 0 or j == 3 else 0.0
			return [at.call(float(rad.call(v)) - edge, a0 + da * fr[j], top * v), c.darkened(0.35 if edge > 0.0 else 0.0), Vector2(j, v)], axis, sd)
		if floor01 < 1.0:
			_sheet(st, 2, 3, func(r: int, j: int) -> Array:
				var v := lerpf(floor01, 1.0, r / 2.0)
				return [at.call(float(rad.call(v)) - th, a0 + da * fr[j], top * v), c.darkened(0.3), Vector2(j, v)], func(p: Vector3) -> Vector3: return -axis.call(p), sd)
		for end: float in [0.0, 1.0]:   # (its two sawn ends)
			_sheet(st, 1, 3, func(r: int, j: int) -> Array:
				var edge := 0.0035 if j == 0 or j == 3 else 0.0
				return [at.call(float(rad.call(end)) - (th if r == 1 else edge), a0 + da * fr[j], top * end), c.lightened(0.06), Vector2.ZERO], xf.basis.y * (end * 2.0 - 1.0), sd)
	FK.into(st, xf * Transform3D(Basis(Vector3.UP, 0.07), Vector3.ZERO), func(t: SurfaceTool) -> void: FK.disc(t, float(rad.call(0.0)) - th * 0.5, 0.005, col.darkened(0.4), n * 2, false))


# An iron hoop round something rad(y01) wide and h high, from y0 to y1 (metres), riveted at its lap.
static func _hoop(k: Dictionary, xf: Transform3D, rad: Callable, h: float, y0: float, y1: float, part := "", lap := 0.9, t := 0.005) -> void:
	var r0: float = rad.call(y0 / h)
	var r1: float = rad.call(y1 / h)
	_turn(_s(k, "x_iron", part), xf, [[r0 * 0.955, y0, IRON], [r0 + t, y0 + 0.001], [r1 + t, y1 - 0.001], [r1 * 0.955, y1]], 32, _h(y0 * 9.0))
	var d := Vector3(cos(lap), 0, sin(lap))
	for s: float in [-0.35, 0.35]:
		TS._rivet(_s(k, "x_iron", part), xf * (d.rotated(Vector3.UP, s * 0.12) * ((r0 + r1) * 0.5 + t) + Vector3(0, (y0 + y1) * 0.5, 0)), xf.basis * d, 0.006)


# A flat round lid or head of boards, facing xf's +y.
static func _head(k: Dictionary, xf: Transform3D, r: float, col: Color, bucket: String, part := "", th := 0.012) -> void:
	FK.into(_s(k, bucket, part), xf, func(t: SurfaceTool) -> void: FK.disc(t, r + 0.007, th - 0.005, DARK.darkened(0.5), 28))   # (dark in the joints)
	var n := 5
	for i in n:
		var x0 := -r + 2.0 * r * i / n + 0.0015
		var x1 := -r + 2.0 * r * (i + 1) / n - 0.0015
		var c := col.lightened(0.12 * (_h(i, 0.7) - 0.4))
		var pts := []
		for j in 6:
			var x := lerpf(x0, x1, j / 5.0)
			pts.append([x, sqrt(maxf(r * r - x * x, 0.0))])
		_sheet(_s(k, bucket, part), 5, 1, func(a: int, b: int) -> Array:
			return [xf * Vector3(pts[a][0], th if a > 0 and a < 5 else th - 0.002, pts[a][1] * (1.0 if b == 1 else -1.0)), c, Vector2(a, b)], xf.basis.y, _h(i, 0.1))


# Laid rope along pts, r thick.
static func _rope(k: Dictionary, pts: Array, r: float, col := HEMP, n := 7, part := "", closed := false) -> void:
	var m := pts.size()
	var run := [0.0]
	for i in range(1, m):
		run.append(float(run[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var rings := []
	var sd := Vector3.UP
	for i in m:
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		if closed:
			t = ((pts[(i + 1) % (m - 1)] as Vector3) - pts[(i + m - 2) % (m - 1)]).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.05:
			sd = t.cross(Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.BACK)
		sd = sd.normalized()
		var up := t.cross(sd)
		var row := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			row.append([(pts[i] as Vector3) + (sd * cos(a) + up * sin(a)) * r, Color(col.r, col.g, col.b, r * 10.0), Vector2(float(j) / n, run[i])])
		rings.append(row)
	if closed:   # (its last ring is its first)
		for j in n + 1:
			rings[m - 1][j][0] = rings[0][j][0]
	var st := _s(k, "x_rope", part)
	var mid := (m - 1) / 2
	_sheet(st, m - 1, n, func(i: int, j: int) -> Array: return rings[i][j], func(p: Vector3) -> Vector3: return p - (pts[mid] + pts[mid + 1]) * 0.5, 0.3)
	if closed:
		return
	for e: int in [0, m - 1]:
		FK.grp(st, 0.3)
		var o: Vector3 = (pts[0] - pts[1]) if e == 0 else (pts[m - 1] - pts[m - 2])
		var tip := [(pts[e] as Vector3) + o.normalized() * r * 0.4, Color(col.r, col.g, col.b, r * 10.0).lightened(0.1), Vector2(0.5, run[e])]
		for j in n:
			FK.tri(st, tip, rings[e][j], rings[e][j + 1], o)


# Rope wound `turns` times round +y at xf, r out, starting at y0.
static func _lash(k: Dictionary, xf: Transform3D, r: float, y0: float, turns: int, t: float, part := "", col := HEMP) -> void:
	var pts := []
	var per := 12
	for i in turns * per + 1:
		var a := TAU * i / per
		pts.append(xf * Vector3(cos(a) * r, y0 + t * 1.9 * i / per, sin(a) * r))
	_rope(k, pts, t, col, 6, part)


# A tuft of straw from `at` along d, spreading: a fat bundle with its ends cut ragged, and loose stalks.
static func _tuft(k: Dictionary, at: Vector3, d: Vector3, len: float, r0: float, r1: float, stalks: int, seed: float, part := "") -> void:
	var b := _to(d)
	var n := 16
	var st := _s(k, "x_straw", part)
	_sheet(st, 3, n, func(i: int, j: int) -> Array:
		var v := i / 3.0
		var a := TAU * (j % n) / n
		var rag := (0.16 * (_h(j % n, seed) - 0.5) if i == 3 else 0.0)
		var r := lerpf(r0, r1, v * v) * (1.0 + 0.16 * (_h(j % n, seed + 0.3) - 0.5))
		return [at + b * Vector3(cos(a) * r, len * (v + rag), sin(a) * r), STRAW.darkened(0.12 * _h(j % n, 0.6)), Vector2(len * v, r1 * a)], func(p: Vector3) -> Vector3: return (p - at) - b.y * (p - at).dot(b.y), seed)
	FK.grp(st, seed)   # (closed inside its end, in shadow)
	for j in n:
		var q := []
		for jj: int in [j, (j + 1) % n]:
			var a := TAU * jj / n
			q.append([at + b * Vector3(cos(a) * r1 * 0.9, len * 0.86, sin(a) * r1 * 0.9), STRAW.darkened(0.45), Vector2(0, r1 * a)])
		FK.tri(st, [at + b * Vector3(0, len * 0.8, 0), STRAW.darkened(0.6), Vector2.ZERO], q[0], q[1], b.y)
	for i in stalks:
		var a := TAU * _h(i, seed)
		var e := Vector3(cos(a), 0, sin(a))
		var p0 := at + b * (e * r0 * 0.7 + Vector3(0, len * 0.2, 0))
		var p1 := at + b * (e * lerpf(r1 * 0.5, r1 * 1.3, _h(i, seed + 0.5)) + Vector3(0, len * lerpf(0.95, 1.25, _h(i, seed + 0.8)), 0))
		_stalk(k, p0, p1, 0.004, part)


static func _stalk(k: Dictionary, a: Vector3, b: Vector3, r: float, part := "") -> void:
	FK.sweep(_s(k, "x_straw", part), [a, (a + b) * 0.5 + Vector3(0, 0.006, 0), b], [r, r, r * 0.8], STRAW.lightened(0.12), 4, 0.5)


# A heap of straw over an oval, h high at its middle: a dark lump, `wisps` flat bunches lying every way over it, stalks sticking out.
static func _heap(k: Dictionary, c: Vector3, rx: float, rz: float, h: float, wisps: int, stalks: int, seed := 0.2) -> void:
	var top := func(u: float, a: float) -> Vector3:
		var lump := 0.1 * sin(a * 3.0 + u * 5.0 + seed * 20.0) + 0.07 * sin(a * 7.0 - u * 9.0) + 0.05 * sin(a * 11.0 + u * 14.0)
		return c + Vector3(cos(a) * rx * u * (1.0 + 0.4 * lump), h * (1.0 - pow(u, 2.4)) * (1.0 + lump) * (1.0 if u < 0.999 else 0.0), sin(a) * rz * u * (1.0 + 0.4 * lump))
	_sheet(_s(k, "x_straw"), 6, 24, func(i: int, j: int) -> Array:
		var p: Vector3 = top.call(i / 6.0, TAU * (j % 24) / 24.0)
		return [p, STRAW.darkened(0.55), Vector2(p.x + p.y * 0.5, p.z + p.y * 0.5)], Vector3.UP, seed)
	var st := _s(k, "x_straw")
	for i in wisps:
		var u := pow(_h(i, seed), 0.62) * 0.94
		var a := TAU * _h(i, seed + 0.41)
		var p: Vector3 = top.call(u, a)
		var up := (top.call(u + 0.06, a) - top.call(u, a) as Vector3).cross(top.call(u, a + 0.2) - top.call(u, a))
		up = (up if up.y > 0.0 else -up).normalized()
		var b := TAU * _h(i, seed + 0.83)
		var d := (Vector3(cos(b), 0, sin(b)) - up * up.dot(Vector3(cos(b), 0, sin(b)))).normalized()
		var s := up.cross(d)
		var L := lerpf(0.05, 0.11, _h(i, 0.31))
		var w := lerpf(0.007, 0.018, _h(i, 0.52))
		var col := STRAW.lightened(0.22 * _h(i, 0.93)) if i % 3 else STRAW.darkened(0.22 * _h(i, 0.93))
		var sd := _h(i, 0.17)
		var lift := 0.004 + 0.012 * _h(i, 0.66)
		var curl := 0.03 * (_h(i, 0.05) - 0.5)
		_sheet(st, 3, 2, func(r: int, q: int) -> Array:
			var v := r / 3.0 * 2.0 - 1.0
			var wide := w * (1.0 if absf(v) < 0.9 else 0.55)
			return [p + d * L * v + s * (wide * (q - 1.0) + curl * v * v) + up * (lift * (1.6 - v * v) + 0.35 * w * (1.0 - absf(q - 1.0))), col, Vector2(L * v, w * (q - 1.0))], up, sd)
	for i in stalks:
		var u := sqrt(_h(i, seed + 0.2)) * 0.95
		var a := TAU * _h(i, seed + 0.67)
		var p: Vector3 = top.call(u, a)
		var d := Vector3(cos(a * 3.0 + i), 0.15 + 0.5 * _h(i, 0.77), sin(a * 3.0 + i)).normalized()
		_stalk(k, p - d * 0.05, p + d * lerpf(0.05, 0.12, _h(i, 0.23)), 0.0032)


# A light apple (FW.apple is the close-up one), r its half width.
static func _apple(k: Dictionary, xf: Transform3D, r: float, col: Color, part := "", seed := 0.3) -> void:
	_turn(_s(k, "x_apple", part), xf, [[0.0, -0.74 * r, col], [0.42 * r, -0.86 * r], [0.84 * r, -0.5 * r], [r, 0.02 * r], [0.9 * r, 0.5 * r], [0.56 * r, 0.8 * r], [0.2 * r, 0.74 * r], [0.0, 0.52 * r]], 14, seed)
	FK.sweep(_s(k, "x_moist", part), [xf * Vector3(0, 0.55 * r, 0), xf * Vector3(0.03 * r, 0.85 * r, 0), xf * Vector3(0.16 * r, 1.14 * r, 0)], [r * 0.05, r * 0.05, r * 0.07], Color(0.32, 0.22, 0.1, 0.1), 5, seed)


# An iron nail's head, seen from `d`.
static func _nail(k: Dictionary, at: Vector3, d: Vector3, r := 0.008, part := "") -> void:
	TS._rivet(_s(k, "x_iron", part), at, d, r, IRON)


# ---------------------------------------------------------------- each one

static func _cauldron(k: Dictionary) -> void:
	var y := 0.16
	var ir := _s(k, "x_iron")
	var c := Color(0.2, 0.205, 0.22, 0.75)
	var prof := FK.curve([[0.0, y, c], [0.16, y + 0.012], [0.33, y + 0.11], [0.415, y + 0.27], [0.405, y + 0.42], [0.352, y + 0.525], [0.345, y + 0.56], [0.392, y + 0.6]], 3)
	prof.append_array([[0.41, y + 0.612, IRON_W], [0.41, y + 0.632], [0.388, y + 0.638], [0.352, y + 0.6, c], [0.33, y + 0.54], [0.345, y + 0.48]])
	_turn(ir, _at(Vector3.ZERO, Basis(Vector3.UP, 0.05)), prof, 44, 0.2)
	for e: Array in [[0.31, 0.4135], [0.345, 0.4145]]:   # a pair of raised rings round its belly
		_turn(ir, Transform3D(), [[e[1] - 0.03, y + e[0] - 0.012, IRON_W], [e[1] + 0.007, y + e[0] - 0.005], [e[1] + 0.007, y + e[0] + 0.005], [e[1] - 0.03, y + e[0] + 0.012]], 44, 0.2)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		TS._loft(ir, [[d * 0.25 + Vector3(0, y + 0.1, 0), 0.055, 0.05, c], [d * 0.31 + Vector3(0, y - 0.03, 0), 0.036, 0.034], [d * 0.325 + Vector3(0, 0.05, 0), 0.026, 0.024], [d * 0.345 + Vector3(0, 0.012, 0), 0.034, 0.03, IRON_W], [d * 0.35, 0.032, 0.028]], d.cross(Vector3.UP), c, 1.0, 2, 12)
	for sx: float in [-1.0, 1.0]:
		FK.chunk(ir, Vector3(sx * 0.368, y + 0.515, 0), Vector3(0.05, 0.045, 0.06), 0.012, IRON, Basis(), 0.4, 2)
		_ring(k, Vector3(sx * 0.402, y + 0.445, 0), 0.078, 0.0125, Basis(Vector3.BACK, PI * 0.5 + sx * 0.12))
	# pottage, thick, with what was in the garden
	var stew := Color(0.5, 0.29, 0.1, 0.55)
	var lv := y + 0.525
	_sheet(_s(k, "x_moist"), 7, 32, func(i: int, j: int) -> Array:
		var r := 0.342 * mini(i, 6) / 6.0
		var a := TAU * (j % 32) / 32.0 + 0.07
		return [Vector3(cos(a) * r, lv + (0.006 * sin(r * 40.0 + a * 2.0) + 0.004 * sin(a * 5.0 + r * 20.0)) * minf(r * 6.0, 1.0) - (0.05 if i == 7 else 0.0), sin(a) * r), stew.lightened(0.08 * _h(i * 7 + j % 32)), Vector2(cos(a) * r, sin(a) * r)], Vector3.UP, 0.3)
	for i in 11:
		var a := i * 2.4
		var r := 0.07 + 0.225 * _h(i, 0.3)
		var p := Vector3(cos(a) * r, lv + 0.008, sin(a) * r)
		var b := Basis.from_euler(Vector3(0.35 * sin(i * 3.0), i * 1.7, 0.3 * cos(i * 2.0)))
		match i % 3:
			0: _turn(_s(k, "x_moist"), Transform3D(b, p), [[0.0, -0.01, Color(0.92, 0.43, 0.08, 0.5)], [0.036, -0.01], [0.038, 0.0], [0.034, 0.012], [0.0, 0.0135, Color(0.96, 0.55, 0.14, 0.5)]], 14, 0.2)
			1: FK.chunk(_s(k, "x_moist"), p, Vector3(0.062, 0.042, 0.05), 0.014, Color(0.86, 0.74, 0.44, 0.35), b, _h(i), 2)
			2: FK.sweep(_s(k, "x_moist"), [p + b * Vector3(-0.04, 0.0, 0), p + b * Vector3(0, 0.008, 0.012), p + b * Vector3(0.045, 0.0, 0)], [Vector2(0.004, 0.003), Vector2(0.018, 0.003), Vector2(0.004, 0.003)], Color(0.3, 0.46, 0.13, 0.4), 6, 0.2, Vector3.BACK)
	for i in 7:
		var a := i * 0.9 + 0.5
		k["!Bub%d" % i] = true
		k["@Bub%d" % i] = Vector3(cos(a), 0, sin(a)) * (0.1 + 0.19 * _h(i, 0.6)) + Vector3(0, lv, 0)
		FK.egg(_s(k, "x_moist", "Bub%d" % i), Vector3(0.036, 0.03, 0.036), stew.lightened(0.16), 6, 10)
	# a wooden ladle left standing in it
	k["@Ladle"] = Transform3D(Basis(Vector3.BACK, -0.42) * Basis(Vector3.RIGHT, 0.16), Vector3(0.1, lv - 0.05, -0.02))
	TS._loft(_s(k, "x_wood", "Ladle"), [[Vector3(0, 0, 0), 0.034, 0.012], [Vector3(0, 0.05, 0), 0.03, 0.013], [Vector3(0, 0.1, 0), 0.013, 0.012], [Vector3(0, 0.34, 0), 0.012, 0.011], [Vector3(0, 0.45, 0), 0.0165, 0.013], [Vector3(0, 0.475, 0), 0.011, 0.009]], Vector3.RIGHT, PINE, 1.0, 3, 12)


# A ring of round iron about c, lying flat until bas turns it.
static func _ring(k: Dictionary, c: Vector3, r: float, t: float, bas := Basis(), part := "", n := 28) -> void:
	FK.sheet(_s(k, "x_iron", part), n, 8, func(i: int, j: int) -> Array:
		var a := TAU * (i % n) / n
		var b := TAU * (j % 8) / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		return [c + bas * (d * (r + cos(b) * t) + Vector3.UP * sin(b) * t), IRON, Vector2(float(i) / n, float(j) / 8.0)], false, 0.3)


# Straw and sacking on a post that turns, a sword's worth of cuts in it, somebody's dented kettle hat.
static func _dummy(k: Dictionary) -> void:
	_beam(k, Vector3(-0.38, 0.045, 0), Vector3(0.38, 0.045, 0), 0.09, 0.1, OLD, Vector3.UP)
	_beam(k, Vector3(0, 0.05, -0.36), Vector3(0, 0.05, 0.36), 0.1, 0.1, OLD.darkened(0.08))
	for i in 4:
		var d := Vector3(cos(PI * 0.5 * i), 0, sin(PI * 0.5 * i))
		_beam(k, d * 0.27 + Vector3(0, 0.09, 0), d * 0.045 + Vector3(0, 0.36, 0), 0.05, 0.045, OLD.lightened(0.05), d.cross(Vector3.UP))
	_turn(_s(k, "x_wood"), Transform3D(), [[0.052, 0.09, OLD], [0.05, 0.6], [0.0, 0.605]], 16)
	_turn(_s(k, "x_iron"), Transform3D(), [[0.05, 0.545, IRON], [0.06, 0.55], [0.06, 0.585], [0.05, 0.59]], 20)
	k["@Dummy"] = Vector3(0, 0.6, 0)
	var P := "Dummy"
	_turn(_s(k, "x_wood", P), Transform3D(), [[0.0, 0.004, OAK], [0.046, 0.004], [0.044, 0.2]], 14)
	# the body: sacking stuffed hard, seamed down the front
	var cl := SACKING
	var lump := func(v: float, a: float) -> float: return 1.0 + 0.035 * sin(a * 3.0 + v * 7.0) + 0.02 * sin(a * 8.0 + v * 19.0)
	var flat := Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.76)), Vector3.ZERO)
	var body := FK.curve([[0.05, 0.13, cl.darkened(0.2)], [0.15, 0.15], [0.205, 0.26], [0.19, 0.42], [0.215, 0.58], [0.225, 0.7], [0.15, 0.81], [0.06, 0.84]], 3)
	_cloth_turn(k, flat, body, 28, P, lump)
	for e: Array in [[0.395, 0.186], [0.415, 0.187], [0.435, 0.189]]:   # rope round the waist
		var pts := []
		for i in 25:
			var a := TAU * i / 24.0
			pts.append(Vector3(cos(a) * (e[1] + 0.016), e[0], sin(a) * (e[1] * 0.76 + 0.014)))
		_rope(k, pts, 0.0115, HEMP, 6, P, true)
	# a target daubed on the chest: rings that follow its curve
	var front := func(x: float, y: float) -> Vector3:
		var r := 0.222 - 0.12 * pow(clampf((y - 0.66) / 0.15, 0.0, 1.0), 2.0) - 0.03 * pow(clampf((0.6 - y) / 0.2, 0.0, 1.0), 2.0)
		return Vector3(x, y, 0.76 * sqrt(maxf(r * r - x * x, 0.0)) + 0.013)
	for e: Array in [[0.0, 0.034, Color(0.62, 0.1, 0.08, 0.9)], [0.064, 0.094, Color(0.62, 0.1, 0.08, 0.9)]]:
		_sheet(_s(k, "x_cloth", P), 1, 26, func(i: int, j: int) -> Array:
			var a := TAU * j / 26.0
			var r: float = e[i]
			return [front.call(cos(a) * r, 0.6 + sin(a) * r), e[2], Vector2(cos(a) * r, sin(a) * r)], Vector3.BACK, 0.2)
	for e: Array in [[Vector3(-0.1, 0.5, 0), 0.6], [Vector3(0.11, 0.7, 0), -0.4], [Vector3(0.03, 0.47, 0), 1.9]]:   # cuts, straw showing
		var p: Vector3 = front.call(e[0].x, e[0].y)
		for i in 4:
			var q := p + Vector3(cos(e[1]), sin(e[1]), 0) * (i - 1.5) * 0.017
			_stalk(k, q - Vector3(0, 0, 0.02), q + Vector3(0.012 * sin(i * 2.0), 0.02 * cos(i * 3.0), 0.034), 0.0035, P)
	# arms: one pole through the shoulders, sleeves of sacking, straw for hands
	_turn(_s(k, "x_plank", P), Transform3D(_to(Vector3.RIGHT), Vector3(-0.44, 0.7, 0)), [[0.0, 0.0, OAK], [0.024, 0.0], [0.024, 0.88], [0.0, 0.88]], 10)
	for sx: float in [-1.0, 1.0]:
		var d := Vector3(sx, 0.02, 0).normalized()
		_cloth_turn(k, Transform3D(_to(d), Vector3(sx * 0.13, 0.7, 0)), FK.curve([[0.0, -0.05, cl], [0.07, -0.03], [0.1, 0.0], [0.09, 0.08], [0.074, 0.18], [0.045, 0.235, cl.darkened(0.15)]], 2), 16, P, lump)
		_lash(k, Transform3D(_to(d), Vector3(sx * 0.345, 0.704, 0)), 0.05, 0.0, 3, 0.009, P)
		_tuft(k, Vector3(sx * 0.36, 0.7, 0), d, 0.2, 0.04, 0.075, 7, 0.2 + 0.3 * sx, P)
	_tuft(k, Vector3(0, 0.17, 0), Vector3.DOWN, 0.12, 0.08, 0.14, 8, 0.7, P)
	# head and hat
	_cloth_turn(k, Transform3D(Basis(), Vector3(0, 0.83, 0)), FK.curve([[0.045, 0.0, cl.darkened(0.12)], [0.095, 0.045], [0.128, 0.14], [0.112, 0.235], [0.05, 0.285], [0.0, 0.29]], 3), 22, P, lump)
	_lash(k, Transform3D(Basis(), Vector3(0, 0.83, 0)), 0.056, -0.006, 2, 0.01, P)
	for sx: float in [-1.0, 1.0]:   # its face: two crosses and a line of stitches
		for a: float in [-0.7, 0.7]:
			var c := Vector3(sx * 0.047, 0.995, 0.124)
			var d := Vector3(cos(a), sin(a), 0.0) * 0.019
			FK.sweep(_s(k, "x_leather", P), [c - d, c + Vector3(0, 0, 0.004), c + d], [0.0042, 0.0046, 0.0042], Color(0.16, 0.1, 0.07), 5)
	for i in 5:
		var x := (i - 2) * 0.017
		FK.sweep(_s(k, "x_leather", P), [Vector3(x, 0.932, 0.1265 - x * x * 5.0), Vector3(x, 0.941, 0.1295 - x * x * 5.0), Vector3(x, 0.95, 0.1285 - x * x * 5.0)], [0.003, 0.0034, 0.003], Color(0.16, 0.1, 0.07), 5)
	var tilt := Transform3D(Basis(Vector3.BACK, 0.12) * Basis(Vector3.RIGHT, -0.06), Vector3(0.0, 1.035, -0.004))
	var hat := FK.curve([[0.118, 0.0, Color(0.38, 0.39, 0.41, 0.55)], [0.215, -0.028, null, false, true], [0.222, -0.022, IRON_W, false, true], [0.135, 0.022, Color(0.38, 0.39, 0.41, 0.55), false, true], [0.133, 0.055], [0.108, 0.12], [0.05, 0.158], [0.0, 0.165]], 2)
	_turn(_s(k, "x_iron", P), tilt, hat, 32, 0.6, func(v: float, a: float) -> float: return 1.0 - 0.05 * exp(-pow(angle_difference(a, 0.9) / 0.3, 2.0)) * smoothstep(0.5, 0.75, v))
	for i in 8:
		var d := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
		TS._rivet(_s(k, "x_iron", P), tilt * (d * 0.134 + Vector3(0, 0.036, 0)), tilt.basis * d, 0.0065)


# Cloth turned round xf's +y, its UVs in metres (inside: a lining, seen from within).
static func _cloth_turn(k: Dictionary, xf: Transform3D, prof: Array, n: int, part := "", rad := Callable(), inside := false) -> void:
	var m := prof.size()
	var run := 0.0
	var rings := []
	var col := Color.WHITE
	for i in m:
		if i > 0:
			run += Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i - 1][0], prof[i - 1][1]))
		if prof[i].size() > 2 and prof[i][2] != null:
			col = prof[i][2]
		var row := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			var r: float = float(prof[i][0]) * (float(rad.call(float(i) / (m - 1), a)) if rad.is_valid() else 1.0)
			row.append([xf * Vector3(cos(a) * r, prof[i][1], sin(a) * r), col, Vector2(0.16 * TAU * j / n, run)])
		rings.append(row)
	var c := xf.origin
	_sheet(_s(k, "x_cloth", part), m - 1, n, func(i: int, j: int) -> Array: return rings[i][j], func(p: Vector3) -> Vector3: return ((p - c) - xf.basis.y.normalized() * (p - c).dot(xf.basis.y.normalized())) * (-1.0 if inside else 1.0), 0.4)


# Two wheels, a bed of boards between raves, shafts to push it by; straw in it. It runs along x, its shafts to the right.
static func _handcart(k: Dictionary) -> void:
	var R := 0.36
	var by := 0.44
	for i in 5:
		_slab(k, Vector3(-0.09, by, -0.228 + 0.114 * i), Vector3(1.12, 0.026, 0.11), PINE.darkened(0.12), Basis(), "", 0.005)
	for sz: float in [-1.0, 1.0]:
		_beam(k, Vector3(-0.66, by - 0.045, sz * 0.24), Vector3(0.93, by - 0.012, sz * 0.24), 0.06, 0.05, OAK, Vector3.UP)
		TS._loft(_s(k, "x_plank"), [[Vector3(0.9, by - 0.014, sz * 0.24), 0.027, 0.022], [Vector3(0.95, by - 0.008, sz * 0.24), 0.018, 0.018], [Vector3(1.04, by + 0.004, sz * 0.24), 0.02, 0.02], [Vector3(1.09, by + 0.01, sz * 0.24), 0.017, 0.017]], Vector3.UP, OAK.lightened(0.08), 1.0, 2, 12)
		for y: float in [0.085, 0.205]:
			_slab(k, Vector3(-0.09, by + y, sz * 0.3), Vector3(1.12, 0.095, 0.02), PINE.darkened(0.05), Basis(Vector3.RIGHT, sz * 0.14), "", 0.005)
		for x: float in [-0.56, -0.09, 0.4]:
			_beam(k, Vector3(x, by - 0.03, sz * 0.302), Vector3(x, by + 0.3, sz * 0.335), 0.05, 0.026, OAK.darkened(0.05))
			for y: float in [0.085, 0.205]:
				_nail(k, Vector3(x, by + y, sz * (0.327 + (y - 0.08) * 0.1)), Vector3(0, 0, sz))
	for x: float in [-0.65, 0.47]:
		for y: float in [0.085, 0.205]:
			_slab(k, Vector3(x, by + y, 0), Vector3(0.02, 0.095, 0.6), PINE.darkened(0.1), Basis(), "", 0.005)
	for sz: float in [-1.0, 1.0]:   # it stands on these when let go
		_beam(k, Vector3(0.5, by - 0.04, sz * 0.2), Vector3(0.56, 0.0, sz * 0.2), 0.045, 0.04, OAK)
	_beam(k, Vector3(0.545, 0.17, -0.2), Vector3(0.545, 0.17, 0.2), 0.035, 0.03, OAK.darkened(0.1))
	k["@Wheels"] = Vector3(-0.13, R, 0)
	_turn(_s(k, "x_iron", "Wheels"), Transform3D(_to(Vector3.BACK), Vector3(0, 0, -0.45)), [[0.0, 0.0, IRON], [0.02, 0.0], [0.02, 0.9], [0.0, 0.9]], 12)
	for sz: float in [-1.0, 1.0]:
		_cartwheel(k, Vector3(0, 0, sz * 0.395), R, "Wheels", sz)
	_heap(k, Vector3(-0.09, by + 0.19, 0), 0.545, 0.29, 0.24, 380, 40)


# A spoked wheel with an iron tyre, its axle along z.
static func _cartwheel(k: Dictionary, c: Vector3, R: float, part: String, face: float, spokes := 8) -> void:
	var xf := Transform3D(_to(Vector3.BACK), c)
	_turn(_s(k, "x_beam", part), xf, [[0.0, -0.075, OAK], [0.045, -0.075], [0.052, -0.05], [0.066, -0.028], [0.066, 0.028], [0.052, 0.05], [0.045, 0.075], [0.0, 0.075]], 18, 0.3)
	for y: float in [-0.052, 0.044]:
		_turn(_s(k, "x_iron", part), xf, [[0.044, y, IRON], [0.056, y], [0.056, y + 0.01], [0.044, y + 0.01]], 18)
	_turn(_s(k, "x_wood", part), xf, [[R - 0.068, -0.022, ASH.darkened(0.1)], [R - 0.012, -0.024], [R - 0.012, 0.024], [R - 0.068, 0.022], [R - 0.068, -0.022]], 36, 0.5)
	_turn(_s(k, "x_iron", part), xf, [[R - 0.025, -0.018, IRON_W], [R - 0.013, -0.026], [R, -0.026], [R, 0.026], [R - 0.013, 0.026], [R - 0.025, 0.018]], 36, 0.2)
	for i in spokes:
		var a := TAU * (i + 0.5) / spokes
		var d := Vector3(cos(a), sin(a), 0)
		TS._loft(_s(k, _wood(d), part), [[c + d * 0.055, 0.022, 0.019], [c + d * (R * 0.5), 0.0155, 0.014], [c + d * (R - 0.06), 0.019, 0.016]], d.cross(Vector3.BACK), ASH, 1.0, 2, 8, Callable(), _h(i))
	for i in spokes / 2:   # the joints between its felloes
		var a := TAU * i / (spokes / 2)
		var d := Vector3(cos(a), sin(a), 0)
		_nail(k, c + d * (R - 0.04) + Vector3(0, 0, face * 0.023), Vector3(0, 0, face), 0.007, part)


static func _stall(k: Dictionary) -> void:
	var W := 0.86
	var D := 0.4
	for sx: float in [-1.0, 1.0]:
		_beam(k, Vector3(sx * W, 0.0, D), Vector3(sx * W, 1.82, D), 0.07, 0.07, OAK)
		_beam(k, Vector3(sx * W, 0.0, -D), Vector3(sx * W, 2.14, -D), 0.07, 0.07, OAK.darkened(0.06))
		_beam(k, Vector3(sx * W, 1.77, D + 0.05), Vector3(sx * W, 2.1, -D - 0.05), 0.05, 0.05, OAK.lightened(0.05))
		_beam(k, Vector3(sx * W, 0.77, D), Vector3(sx * W, 0.77, -D), 0.045, 0.07, OAK)
		_beam(k, Vector3(sx * W, 0.2, D), Vector3(sx * W, 0.2, -D), 0.045, 0.06, OAK.darkened(0.1))
		_beam(k, Vector3(sx * W, 1.45, D), Vector3(sx * (W - 0.24), 1.76, D), 0.04, 0.045, OAK, Vector3.UP)
	_beam(k, Vector3(-W - 0.06, 1.76, D), Vector3(W + 0.06, 1.76, D), 0.06, 0.055, OAK, Vector3.UP)
	_beam(k, Vector3(-W - 0.06, 2.08, -D), Vector3(W + 0.06, 2.08, -D), 0.06, 0.055, OAK, Vector3.UP)
	for i in 5:   # the counter
		_slab(k, Vector3(0, 0.83, -0.36 + 0.2 * i), Vector3(2.0, 0.04, 0.194), PINE.darkened(0.04), Basis(), "", 0.008)
	for i in 10:   # its front, boards nailed upright
		var x := -W + 0.035 + 0.0887 + 0.1665 * i
		_slab(k, Vector3(x, 0.49, D + 0.012), Vector3(0.1655, 0.6 + 0.012 * sin(i * 2.3), 0.02), PINE.darkened(0.16), Basis(), "", 0.004)
		for y: float in [0.24, 0.74]:
			_nail(k, Vector3(x, y, D + 0.023), Vector3.BACK, 0.007)
	_beam(k, Vector3(-W, 0.24, D - 0.012), Vector3(W, 0.24, D - 0.012), 0.05, 0.03, OAK, Vector3.UP)
	for i in 4:   # a shelf behind
		_slab(k, Vector3(0, 0.24, -0.33 + 0.2 * i), Vector3(1.72, 0.022, 0.19), PINE.darkened(0.2), Basis(), "", 0.004)
	# the awning: stripes of heavy wool, sagging between its rails, its front edge cut in scallops
	k["@Awning"] = Vector3(0, 2.205, -D - 0.03)
	var n := 8
	var L := Vector3(0, -0.4, 1.1)
	for i in n:
		var c := RED if i % 2 == 0 else CREAM
		var x0 := -1.02 + 2.04 * i / n
		var x1 := -1.02 + 2.04 * (i + 1) / n
		var top := func(u: float, x: float) -> Vector3:
			return L * u + Vector3(x, -0.022 * sin(PI * u) * (0.7 - 0.3 * cos(x * 7.4)), 0)
		for side: float in [1.0, -1.0]:
			_sheet(_s(k, "x_cloth", "Awning"), 6, 3, func(a: int, b: int) -> Array:
				var p: Vector3 = top.call(a / 6.0, lerpf(x0, x1, b / 3.0))
				return [p + Vector3(0, 0.004 * side, 0), c if side > 0.0 else c.darkened(0.25), Vector2(p.x, a * 0.19)], Vector3(0, side, 0), 0.3)
			_sheet(_s(k, "x_cloth", "Awning"), 3, 8, func(a: int, b: int) -> Array:
				var f := b / 8.0
				var p := L + Vector3(lerpf(x0, x1, f), 0, 0)
				var drop := 0.07 + 0.1 * sqrt(maxf(1.0 - pow(f * 2.0 - 1.0, 2.0), 0.0))
				return [p + Vector3(0, 0.004 - drop * a / 3.0, 0.004 * side + 0.012 * sin(a * 1.2 + i) * a / 3.0), c if side > 0.0 else c.darkened(0.25), Vector2(p.x, drop * a / 3.0)], Vector3(0, 0, side), 0.3)
	for sx: float in [-1.0, 1.0]:   # tied down at its corners
		_rope(k, [Vector3(sx * (W + 0.055), 1.8, D + 0.21), Vector3(sx * (W + 0.05), 1.78, D + 0.1), Vector3(sx * (W + 0.045), 1.76, D + 0.045), Vector3(sx * (W + 0.045), 1.7, D + 0.03), Vector3(sx * (W + 0.05), 1.58, D + 0.035)], 0.009, HEMP, 6)
		_lash(k, _at(Vector3(sx * W, 1.66, D)), 0.052, 0.0, 3, 0.009)


# An open book on a sloping desk: oak, a turned post, four carved feet.
static func _lectern(k: Dictionary) -> void:
	for i in 4:
		var d := Vector3(cos(PI * 0.5 * i + PI * 0.25), 0, sin(PI * 0.5 * i + PI * 0.25))
		var s := d.cross(Vector3.UP)
		TS._loft(_s(k, _wood(d)), [[d * 0.33 + Vector3(0, 0.028, 0), 0.028, 0.03], [d * 0.29 + Vector3(0, 0.05, 0), 0.027, 0.04], [d * 0.2 + Vector3(0, 0.075, 0), 0.026, 0.032], [d * 0.1 + Vector3(0, 0.13, 0), 0.026, 0.055], [d * 0.03 + Vector3(0, 0.16, 0), 0.026, 0.075]], s, OAK.darkened(0.1), 0.45, 2, 16, Callable(), _h(i))
	_turn(_s(k, "x_wood"), Transform3D(), FK.curve([[0.0, 0.1, OAK], [0.075, 0.1], [0.08, 0.2], [0.055, 0.25, null, true], [0.068, 0.28], [0.05, 0.31], [0.042, 0.42], [0.05, 0.6], [0.045, 0.76], [0.034, 0.83], [0.062, 0.86, null, true], [0.062, 0.89], [0.04, 0.92], [0.05, 1.0]], 2), 24)
	var tilt := Basis(Vector3.RIGHT, 0.5)
	var desk := Transform3D(tilt, Vector3(0, 1.07, 0.0))
	_beam(k, Vector3(0, 0.98, -0.12), Vector3(0, 0.98, 0.12), 0.1, 0.06, OAK.darkened(0.12))
	_slab(k, desk * Vector3(0, 0, 0), Vector3(0.66, 0.03, 0.48), OAK, tilt, "", 0.008)
	for sx: float in [-1.0, 1.0]:
		_slab(k, desk * Vector3(sx * 0.335, 0.006, 0), Vector3(0.026, 0.06, 0.5), OAK.darkened(0.14), tilt, "", 0.006)
	_slab(k, desk * Vector3(0, 0.028, 0.245), Vector3(0.7, 0.066, 0.026), OAK.darkened(0.14), tilt, "", 0.007)
	# the book: boards in red hide, two blocks of leaves curving down to its gutter, a ribbon
	var bk := Transform3D(tilt, desk * Vector3(0, 0.0165, 0.02))
	for sx: float in [-1.0, 1.0]:
		FK.chunk(_s(k, "x_leather"), bk * Vector3(sx * 0.148, 0.006, 0), Vector3(0.284, 0.011, 0.38), 0.004, Color(0.43, 0.09, 0.07), tilt, 0.3, 2)
		for z: float in [-0.174, 0.174]:
			FK.chunk(_s(k, "x_coin"), bk * Vector3(sx * 0.275, 0.007, z), Vector3(0.034, 0.0135, 0.036), 0.003, Color(0.8, 0.62, 0.26, 0.0), tilt, 0.4, 2)
	var page := Color(0.93, 0.88, 0.74, 0.0)
	var h := func(u: float) -> float: return 0.014 + 0.03 * sin(PI * pow(u, 0.62)) * (1.0 - 0.45 * u) + 0.012 * (1.0 - u) * smoothstep(0.0, 0.12, u)
	for sx: float in [-1.0, 1.0]:
		var st := _s(k, "x_cloth")
		_sheet(st, 8, 1, func(i: int, j: int) -> Array:
			var u := i / 8.0
			return [bk * Vector3(sx * 0.27 * u, h.call(u), lerpf(-0.18, 0.18, j)), page, Vector2(0.27 * u, 0.36 * j)], bk.basis.y, 0.2)
		for z: float in [-1.0, 1.0]:
			_sheet(st, 8, 1, func(i: int, j: int) -> Array:
				var u := i / 8.0
				return [bk * Vector3(sx * 0.27 * u, h.call(u) if j == 1 else 0.01, z * 0.18), page.darkened(0.14), Vector2(0.27 * u, 0.03 * j)], bk.basis.z * z, 0.2)
		_sheet(st, 1, 1, func(i: int, j: int) -> Array: return [bk * Vector3(sx * 0.27, h.call(1.0) if i == 1 else 0.01, lerpf(-0.18, 0.18, j)), page.darkened(0.14), Vector2(i * 0.02, j)], bk.basis.x * sx, 0.2)
		for i in 11:   # written lines; a big red letter to begin with
			if sx < 0.0 and i < 3:
				_ink(k, bk, h, sx, 0.13, 0.245, -0.14 + 0.026 * i)
			else:
				_ink(k, bk, h, sx, 0.04, 0.245 - 0.05 * _h(i, sx) * float(i in [6, 10]) * 2.0, -0.14 + 0.026 * i)
	_ink(k, bk, h, -1.0, 0.045, 0.108, -0.113, 0.062, Color(0.62, 0.09, 0.07, 0.0))
	_ink(k, bk, h, -1.0, 0.062, 0.091, -0.113, 0.03, Color(0.88, 0.68, 0.24, 0.0), 0.0022)
	TS._loft(_s(k, "x_leather"), [[bk * Vector3(0.0, 0.018, -0.18), 0.009, 0.0012], [bk * Vector3(0.004, 0.022, 0.05), 0.009, 0.0012], [bk * Vector3(0.008, 0.032, 0.2), 0.009, 0.0012], [desk * Vector3(0.012, 0.066, 0.245), 0.009, 0.0012], [desk * Vector3(0.016, 0.05, 0.264), 0.009, 0.0012], [desk * Vector3(0.02, -0.05, 0.272), 0.009, 0.0012]], Vector3.RIGHT, Color(0.7, 0.1, 0.1), 0.3, 1, 8)
	k["!Page"] = true
	k["@Page"] = Transform3D(tilt, bk * Vector3(0, 0.02, 0))
	for side: float in [1.0, -1.0]:
		_sheet(_s(k, "x_cloth", "Page"), 6, 1, func(i: int, j: int) -> Array:
			var u := i / 6.0
			return [Vector3(0.265 * u, 0.018 * sin(PI * u) + 0.001 * side + 0.006, lerpf(-0.178, 0.178, j)), page, Vector2(0.27 * u, 0.36 * j)], Vector3(0, side, 0), 0.2)


# A line of ink lying on a page (h: the page's height across it).
static func _ink(k: Dictionary, bk: Transform3D, h: Callable, sx: float, x0: float, x1: float, z: float, w := 0.0085, col := Color(0.2, 0.13, 0.09, 0.0), up := 0.0012) -> void:
	_sheet(_s(k, "x_cloth"), 5, 1, func(i: int, j: int) -> Array:
		var x := lerpf(x0, x1, i / 5.0)
		return [bk * Vector3(sx * x, float(h.call(x / 0.27)) + up + 0.0006, z + (j - 0.5) * w), col, Vector2(x, z)], bk.basis.y, 0.2)


# Flat bars riveted over round ones, a door that opens, a lock nobody has the key to.
static func _cage(k: Dictionary) -> void:
	var W := 0.42
	var H := 0.92
	_slab(k, Vector3(0, 0.045, 0), Vector3(W * 2.0 + 0.02, 0.05, W * 2.0 + 0.02), OLD.darkened(0.15), Basis(), "", 0.008)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			FK.chunk(_s(k, "x_iron"), Vector3(sx * W, H * 0.5 + 0.01, sz * W), Vector3(0.036, H - 0.02, 0.036), 0.006, IRON, Basis(), 0.2, 2)
			_blob(k, "x_iron", Vector3(sx * W, H + 0.01, sz * W), Vector3(0.028, 0.028, 0.028), IRON_W)
	for y: float in [0.085, 0.5, H - 0.03]:
		for e: Array in [[Vector3(0, y, -W), Vector3(W * 2.0, 0.034, 0.014)], [Vector3(-W, y, 0), Vector3(0.014, 0.034, W * 2.0)], [Vector3(W, y, 0), Vector3(0.014, 0.034, W * 2.0)]]:
			FK.chunk(_s(k, "x_iron"), e[0], e[1], 0.003, IRON, Basis(), _h(y * 5.0), 2)
	for y: float in [0.085, H - 0.03]:
		FK.chunk(_s(k, "x_iron"), Vector3(0, y, W), Vector3(W * 2.0, 0.034, 0.014), 0.003, IRON, Basis(), 0.5, 2)
	for i in 5:
		var x := -W + W * 2.0 * (i + 1) / 6.0
		for e: Array in [[x, -W, 0], [-W, x, 1], [W, x, 1]]:
			_rod(k, Vector3(e[0], 0.07, e[1]), Vector3(e[0], H - 0.02, e[1]))
			var o := Vector3(0, 0, -1) if e[2] == 0 else Vector3(signf(e[0]), 0, 0)
			_nail(k, Vector3(e[0], 0.5, e[1]) + o * 0.009, o, 0.0085)
	for i in 7:   # its roof: bars across, gathered under two straps and a ring to lift it by
		var x := -W + W * 2.0 * i / 6.0
		_rod(k, Vector3(x, H - 0.02, -W), Vector3(x, H - 0.02, W))
	for a: float in [0.0, PI * 0.5]:
		FK.chunk(_s(k, "x_iron"), Vector3(0, H - 0.003, 0), Vector3(W * 2.0 + 0.02, 0.012, 0.045), 0.003, IRON_W, Basis(Vector3.UP, a), 0.6, 2)
	TS._turn(_s(k, "x_iron"), Vector3(0, H, 0), Vector3.UP, [[0.03, 0.0, IRON], [0.026, 0.018], [0.0, 0.022]], 14)
	_ring(k, Vector3(0, H + 0.075, 0), 0.056, 0.0105, Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 0.3))
	# the front: two fixed bars each side of the door
	for sx: float in [-1.0, 1.0]:
		_rod(k, Vector3(sx * 0.285, 0.07, W), Vector3(sx * 0.285, H - 0.02, W), "", 0.014)
	k["@Door"] = Vector3(-0.262, 0.0, W + 0.006)
	for y: float in [0.125, 0.5, 0.855]:
		FK.chunk(_s(k, "x_iron", "Door"), Vector3(0.262, y, 0), Vector3(0.524, 0.032, 0.013), 0.003, IRON_W, Basis(), _h(y), 2)
	for i in 5:
		_rod(k, Vector3(0.012 + 0.125 * i, 0.112, 0), Vector3(0.012 + 0.125 * i, 0.868, 0), "Door")
		_nail(k, Vector3(0.012 + 0.125 * i, 0.5, 0.0065), Vector3.BACK, 0.0085, "Door")
	for y: float in [0.2, 0.78]:   # hinges
		TS._turn(_s(k, "x_iron", "Door"), Vector3(-0.003, y - 0.035, 0.008), Vector3.UP, [[0.0, 0.0, IRON_W], [0.016, 0.0], [0.016, 0.07], [0.0, 0.07]], 12)
	FK.chunk(_s(k, "x_iron", "Door"), Vector3(0.485, 0.5, 0.022), Vector3(0.12, 0.14, 0.036), 0.007, Color(0.24, 0.245, 0.26, 0.7), Basis(), 0.7, 2)
	TS._turn(_s(k, "x_coin", "Door"), Vector3(0.485, 0.512, 0.04), Vector3.BACK, [[0.022, 0.0, Color(0.78, 0.6, 0.26, 0.0)], [0.02, 0.004], [0.0, 0.004]], 16)
	FK.card(_s(k, "x_leather", "Door"), Vector3(0.485, 0.509, 0.0448), Vector2(0.008, 0.024), "", Basis(), Color(0.05, 0.04, 0.04))
	_heap(k, Vector3(0, 0.068, 0), 0.37, 0.36, 0.05, 240, 26, 0.6)


static func _rod(k: Dictionary, a: Vector3, b: Vector3, part := "", r := 0.0105) -> void:
	FK.sweep(_s(k, "x_iron", part), [a, b], [r, r], IRON, 7, _h(a.x * 9.0 + a.z * 5.0), Vector3.RIGHT if absf((b - a).normalized().x) < 0.9 else Vector3.UP)


static func _bucket(k: Dictionary) -> void:
	var h := 0.46
	var rad := func(v: float) -> float: return lerpf(0.2, 0.255, v)
	_staves(k, Transform3D(), rad, h, 15, 0.02, PINE.darkened(0.1), 0.4, "x_wood", "", 3)
	for y: float in [0.055, 0.31]:
		_hoop(k, Transform3D(), rad, h, y, y + 0.034)
	_turn(_s(k, "x_brew"), Transform3D(), [[0.226, h - 0.1, Color(0.24, 0.37, 0.4, 1.0)], [0.12, h - 0.102], [0.0, h - 0.1]], 28)
	for sx: float in [-1.0, 1.0]:   # two staves stand up for the handle
		_slab(k, Vector3(sx * 0.247, h + 0.02, 0), Vector3(0.022, 0.15, 0.1), PINE.darkened(0.16), Basis(Vector3.BACK, -sx * 0.12), "", 0.008)
	k["@Handle"] = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, h + 0.045, 0))
	var pts := []
	for i in 25:
		var a := PI * i / 24.0
		pts.append(Vector3(cos(a) * 0.272, sin(a) * 0.25, 0))
	_rope(k, pts, 0.0145, HEMP, 8, "Handle")
	for sx: float in [-1.0, 1.0]:   # knotted outside
		_blob(k, "x_rope", Vector3(sx * 0.276, -0.004, 0), Vector3(0.026, 0.028, 0.028), Color(HEMP.r, HEMP.g, HEMP.b, 0.14), "Handle")
	TS._loft(_s(k, "x_plank", "Handle"), [[Vector3(-0.075, 0.245, 0), 0.02, 0.02], [Vector3(-0.055, 0.25, 0), 0.026, 0.026], [Vector3(0.055, 0.25, 0), 0.026, 0.026], [Vector3(0.075, 0.245, 0), 0.02, 0.02]], Vector3.UP, ASH, 1.0, 1, 12)


static func _sack(k: Dictionary) -> void:
	var c := SACKING
	var lump := func(v: float, a: float) -> float:
		return 1.0 + (0.05 * sin(a * 2.0 + 0.7) + 0.035 * sin(a * 5.0 + v * 6.0)) * (1.0 - v * 0.6) + 0.12 * sin(a * 9.0) * smoothstep(0.6, 0.95, v)
	_cloth_turn(k, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.86)), Vector3.ZERO), FK.curve([[0.0, 0.0, c.darkened(0.2)], [0.22, 0.0], [0.295, 0.055, c.darkened(0.08)], [0.31, 0.2, c], [0.285, 0.4], [0.235, 0.54], [0.12, 0.645], [0.062, 0.685, c.darkened(0.15)], [0.085, 0.735, c], [0.145, 0.8], [0.17, 0.83, c.lightened(0.06)]], 3), 40, "", lump)
	_cloth_turn(k, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.86)), Vector3.ZERO), [[0.17, 0.83, c.darkened(0.1)], [0.138, 0.8, c.darkened(0.2)], [0.07, 0.735, c.darkened(0.45)], [0.0, 0.715, c.darkened(0.6)]], 40, "", func(v: float, a: float) -> float: return 1.0 + 0.12 * sin(a * 9.0) * (1.0 - v), true)
	_lash(k, Transform3D(Basis(Vector3.BACK, 0.04), Vector3(0, 0.67, 0)), 0.073, 0.0, 3, 0.011)
	_rope(k, [Vector3(0.05, 0.69, 0.05), Vector3(0.075, 0.68, 0.085), Vector3(0.09, 0.63, 0.12), Vector3(0.095, 0.56, 0.165), Vector3(0.088, 0.5, 0.205)], 0.01, HEMP, 6)
	# a patch, sewn on
	var on := func(x: float, y: float) -> Vector3:
		var r := 0.305 - 0.35 * pow(maxf(y - 0.2, 0.0), 2.0) * 1.6
		return Vector3(x, y, 0.86 * sqrt(maxf(r * r * 1.03 - x * x, 0.0)) + 0.012)
	_sheet(_s(k, "x_cloth"), 4, 4, func(i: int, j: int) -> Array:
		var p := Vector2(-0.14 + 0.16 * j / 4.0 + 0.012 * i / 4.0, 0.2 + 0.15 * i / 4.0 + 0.01 * j / 4.0)
		return [on.call(p.x, p.y), Color(0.5, 0.36, 0.24, 0.6), p], Vector3.BACK, 0.8)
	for i in 14:
		var side := i / 4
		var f := (i % 4 + 0.5) / 4.0
		if side == 3 and i % 4 > 1:
			continue
		var p: Vector2 = [Vector2(-0.14 + 0.16 * f, 0.2 + 0.01 * f), Vector2(0.02 + 0.012 * f, 0.21 + 0.15 * f), Vector2(-0.128 + 0.16 * f, 0.35 + 0.01 * f), Vector2(-0.14 + 0.012 * f, 0.2 + 0.3 * f)][side]
		var d := Vector2(0, 0.014) if side in [0, 2] else Vector2(0.014, 0)
		FK.sweep(_s(k, "x_leather"), [on.call(p.x - d.x, p.y - d.y), on.call(p.x, p.y) + Vector3(0, 0, 0.004), on.call(p.x + d.x, p.y + d.y)], [0.003, 0.0036, 0.003], Color(0.2, 0.13, 0.08), 5)


static func _apples(k: Dictionary) -> void:
	var h := 0.72
	var rad := func(v: float) -> float: return 0.3 + 0.062 * sin(PI * clampf(v, 0.0, 1.0))
	_staves(k, Transform3D(), rad, h, 18, 0.022, OAK.lightened(0.06), 0.55)
	for y: Array in [[0.03, 0.07], [0.19, 0.225], [0.5, 0.535], [0.655, 0.695]]:
		_hoop(k, Transform3D(), rad, h, y[0], y[1])
	_turn(_s(k, "x_leather"), Transform3D(), [[0.313, h - 0.09, Color(0.14, 0.06, 0.04)], [0.0, h - 0.07]], 20)   # (the dark between them)
	var i := 0
	for ring: Array in [[0.212, 9, -0.028], [0.108, 5, 0.034], [0.0, 1, 0.078]]:
		for j: int in ring[1]:
			var a: float = TAU * (j + 0.3 * _h(i)) / ring[1] + ring[0]
			var p := Vector3(cos(a) * ring[0], h + ring[2] + 0.012 * _h(i, 0.5), sin(a) * ring[0])
			var green := _h(i, 0.8)
			var c := Color(0.72, 0.07, 0.06) if green < 0.62 else (Color(0.78, 0.36, 0.1) if green < 0.8 else Color(0.5, 0.6, 0.14))
			var xf := Transform3D(Basis.from_euler(Vector3(0.7 * sin(i * 2.1), i * 1.3, 0.7 * cos(i * 1.7))), p)
			var part := "Apple%d" % (i - 10) if i >= 10 else ""
			if part != "":
				k["@" + part] = xf
			_apple(k, xf if part == "" else Transform3D(), 0.074, c, part, _h(i, 0.2))
			i += 1


# Three casks lying on a rack, their heads to the front, a tap in each of the lower two.
static func _casks(k: Dictionary) -> void:
	var L := 0.62
	var rad := func(v: float) -> float: return 0.186 + 0.044 * sin(PI * clampf(v, 0.0, 1.0))
	for z: float in [-0.19, 0.19]:
		_beam(k, Vector3(-0.56, 0.3, z), Vector3(0.56, 0.3, z), 0.08, 0.06, OAK, Vector3.UP)
		for x: float in [-0.5, -0.02, 0.02, 0.5]:   # chocks
			if absf(x) > 0.1:
				_beam(k, Vector3(x, 0.335, z), Vector3(x - signf(x) * 0.055, 0.42, z), 0.06, 0.056, OAK.darkened(0.1))
		_beam(k, Vector3(-0.05, 0.36, z), Vector3(0.05, 0.36, z), 0.05, 0.056, OAK.darkened(0.1), Vector3.UP)
		for sx: float in [-1.0, 1.0]:
			_beam(k, Vector3(sx * 0.5, 0.0, z), Vector3(sx * 0.45, 0.28, z), 0.07, 0.06, OAK.darkened(0.05))
	for sx: float in [-1.0, 1.0]:
		_beam(k, Vector3(sx * 0.475, 0.13, -0.19), Vector3(sx * 0.475, 0.13, 0.19), 0.045, 0.05, OAK.darkened(0.14))
	_beam(k, Vector3(-0.47, 0.13, 0), Vector3(0.47, 0.13, 0), 0.04, 0.05, OAK.darkened(0.14))
	var n := 0
	for c: Vector3 in [Vector3(-0.238, 0.565, 0), Vector3(0.238, 0.565, 0), Vector3(0.0, 0.962, 0)]:
		var xf := Transform3D(Basis(Vector3.BACK, 0.4 * n) * _to(Vector3.BACK), c + Vector3(0, 0, -L * 0.5))
		_staves(k, xf, rad, L, 14, 0.018, [OAK.lightened(0.05), OAK.lightened(0.1), OAK][n], 0.93, "x_beam", "", 4)
		for y: Array in [[0.02, 0.052], [0.15, 0.178], [L - 0.178, L - 0.15], [L - 0.052, L - 0.02]]:
			_hoop(k, xf, rad, L, y[0], y[1], "", 2.0)
		_head(k, xf * Transform3D(Basis(), Vector3(0, L - 0.032, 0)), 0.172, OAK.lightened(0.12), "x_plank")
		_head(k, xf * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.0, 0)), 0.18, OAK, "x_plank", "", -0.004)
		if n < 2:   # a tap, low in its head
			var p := c + Vector3(0, -0.115, L * 0.5 - 0.02)
			TS._turn(_s(k, "x_beam"), p, Vector3.BACK, [[0.0, 0.0, ASH], [0.026, 0.0], [0.02, 0.04], [0.017, 0.06], [0.022, 0.075], [0.022, 0.12], [0.015, 0.128], [0.0, 0.13]], 14)
			TS._turn(_s(k, "x_wood"), p + Vector3(0, 0.0, 0.098), Vector3.DOWN, [[0.0, 0.0, ASH], [0.012, 0.0], [0.0115, 0.05], [0.0, 0.05]], 10)
			TS._loft(_s(k, "x_wood"), [[p + Vector3(0, 0.015, 0.098), 0.008, 0.008], [p + Vector3(0, 0.045, 0.098), 0.008, 0.007], [p + Vector3(0, 0.06, 0.098), 0.024, 0.008], [p + Vector3(0, 0.075, 0.098), 0.02, 0.007]], Vector3.RIGHT, DARK, 1.0, 1, 10)
		else:   # and a bung in the other
			TS._turn(_s(k, "x_beam"), c + Vector3(0, 0.05, L * 0.5 - 0.022), Vector3.BACK, [[0.026, 0.0, ASH], [0.023, 0.022], [0.0, 0.024]], 14)
		n += 1


static func _jar(k: Dictionary) -> void:
	var clay := Color(0.72, 0.4, 0.24, 0.0)
	var slip := Color(0.3, 0.15, 0.1, 1.0)
	var pale := Color(0.9, 0.76, 0.54, 1.0)
	var prof := []
	for e: Array in FK.curve([[0.0, 0.0], [0.15, 0.0], [0.165, 0.02], [0.2, 0.12], [0.285, 0.36], [0.315, 0.56], [0.28, 0.73], [0.18, 0.84], [0.128, 0.895], [0.12, 0.94], [0.15, 0.975], [0.172, 0.985]], 4):
		var y: float = e[1]
		prof.append([e[0], y, clay])
	_turn(_s(k, "x_clay"), Transform3D(), prof, 40, 0.3)
	_turn(_s(k, "x_clay"), Transform3D(), [[0.172, 0.985, clay.lightened(0.05)], [0.176, 0.998], [0.168, 1.008], [0.152, 1.004], [0.118, 0.97, clay.darkened(0.3)], [0.108, 0.93, clay.darkened(0.6)]], 40, 0.3)
	var body := func(y: float) -> float: return _radius_at(prof, y)
	for b: Array in [[0.46, 0.475, slip], [0.482, 0.55, pale], [0.557, 0.572, slip], [0.7, 0.712, slip]]:   # painted bands
		_turn(_s(k, "x_clay"), Transform3D(), [[float(body.call(b[0])) - 0.012, b[0], b[2]], [float(body.call(b[0])) + 0.0032, b[0]], [float(body.call((b[0] + b[1]) * 0.5)) + 0.0036, (b[0] + b[1]) * 0.5], [float(body.call(b[1])) + 0.0032, b[1]], [float(body.call(b[1])) - 0.012, b[1]]], 40, 0.3)
	FK.grp(_s(k, "x_clay"), 0.3)   # waves along the pale one
	for i in 24:
		var q := []
		for e: Array in [[i, 0.492], [i + 0.5, 0.538], [i + 1, 0.492], [i + 0.5, 0.514]]:
			var a := TAU * float(e[0]) / 24.0
			var r: float = float(body.call(e[1])) + 0.0062
			q.append([Vector3(cos(a) * r, e[1], sin(a) * r), slip, Vector2.ZERO])
		var o: Vector3 = q[1][0] * Vector3(1, 0, 1)
		FK.tri(_s(k, "x_clay"), q[0], q[1], q[3], o)
		FK.tri(_s(k, "x_clay"), q[1], q[2], q[3], o)
	for sx: float in [-1.0, 1.0]:
		TS._loft(_s(k, "x_clay"), [[Vector3(sx * 0.12, 0.925, 0), 0.03, 0.012], [Vector3(sx * 0.2, 0.94, 0), 0.024, 0.014], [Vector3(sx * 0.278, 0.9, 0), 0.022, 0.014], [Vector3(sx * 0.305, 0.82, 0), 0.022, 0.014], [Vector3(sx * 0.29, 0.75, 0), 0.026, 0.013], [Vector3(sx * 0.262, 0.7, 0), 0.036, 0.01]], Vector3.BACK, clay.darkened(0.06), 0.75, 3, 12)
	# a cloth tied over its mouth
	var cl := Color(0.83, 0.76, 0.6, 0.6)
	var frill := func(v: float, a: float) -> float: return 1.0 + 0.055 * sin(a * 11.0) * smoothstep(0.55, 1.0, v) + 0.02 * sin(a * 5.0)
	_cloth_turn(k, Transform3D(), [[0.0, 1.034, cl], [0.08, 1.032], [0.145, 1.02], [0.183, 1.0], [0.18, 0.975], [0.146, 0.948, cl.darkened(0.2)], [0.165, 0.925, cl], [0.196, 0.9]], 44, "", frill)
	_cloth_turn(k, Transform3D(), [[0.196, 0.9, cl.darkened(0.15)], [0.16, 0.925, cl.darkened(0.4)]], 44, "", frill, true)
	_lash(k, Transform3D(), 0.152, 0.938, 2, 0.008)


# How wide a turned profile is at height y.
static func _radius_at(prof: Array, y: float) -> float:
	for i in range(1, prof.size()):
		if float(prof[i][1]) >= y:
			var a: Array = prof[i - 1]
			return lerpf(a[0], prof[i][0], inverse_lerp(a[1], prof[i][1], y)) if float(prof[i][1]) > float(a[1]) else float(prof[i][0])
	return prof[prof.size() - 1][0]


static func _workbench(k: Dictionary) -> void:
	var H := 0.84
	for i in 3:
		_slab(k, Vector3(0, H - 0.045, -0.2 + 0.2 * i), Vector3(1.6, 0.09, 0.196), PINE, Basis(), "", 0.008)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_beam(k, Vector3(sx * 0.65, 0.0, sz * 0.24), Vector3(sx * 0.62, H - 0.09, sz * 0.22), 0.1, 0.09, PINE.darkened(0.14))
		_beam(k, Vector3(sx * 0.645, 0.17, -0.23), Vector3(sx * 0.645, 0.17, 0.23), 0.04, 0.07, PINE.darkened(0.2))
		_beam(k, Vector3(sx * 0.625, H - 0.13, -0.24), Vector3(sx * 0.625, H - 0.13, 0.24), 0.05, 0.08, PINE.darkened(0.2))
		for sz: float in [-1.0, 1.0]:   # pegs through the joints
			for x: float in [-0.022, 0.022]:
				TS._turn(_s(k, "x_beam"), Vector3(sx * 0.627 + x, H - 0.16, sz * 0.265), Vector3(0, 0, sz), [[0.011, 0.0, OAK], [0.0105, 0.012], [0.0, 0.014]], 10)
	for i in 3:
		_slab(k, Vector3(0, 0.215, -0.16 + 0.16 * i), Vector3(1.38, 0.022, 0.154), PINE.darkened(0.24), Basis(), "", 0.005)
	# the vice: a long jaw, its iron screw and a bar through that
	k["@Jaw"] = Vector3(-0.42, 0.0, 0.335)
	_slab(k, Vector3(0, 0.63, 0), Vector3(0.2, 0.44, 0.06), OAK.darkened(0.05), Basis(), "Jaw", 0.014)
	k["@Screw"] = Vector3(-0.42, 0.66, 0.36)
	var prof := [[0.0, -0.13, IRON_W]]
	for i in 9:
		prof.append_array([[0.021, -0.13 + 0.014 * i], [0.026, -0.123 + 0.014 * i]])
	prof.append_array([[0.021, 0.0], [0.04, 0.008], [0.04, 0.022], [0.03, 0.03], [0.034, 0.075], [0.026, 0.09], [0.0, 0.094]])
	TS._turn(_s(k, "x_iron", "Screw"), Vector3.ZERO, Vector3.BACK, prof, 18)
	TS._turn(_s(k, "x_plank", "Screw"), Vector3(-0.15, 0, 0.056), Vector3.RIGHT, [[0.0, -0.004, ASH], [0.02, 0.0], [0.021, 0.02], [0.0125, 0.03], [0.0125, 0.27], [0.021, 0.28], [0.02, 0.3], [0.0, 0.304]], 12)
	for x: float in [0.1, 0.3, 0.5]:   # dog holes, and one dog standing in the last
		if x < 0.45:
			TS._dark(k, Vector3(x, H + 0.0006, 0.2), Basis(Vector3.RIGHT, -PI * 0.5), Vector2(0.036, 0.036))
	_slab(k, Vector3(0.5, H + 0.022, 0.2), Vector3(0.036, 0.05, 0.036), OAK, Basis(), "", 0.005)
	for i in 6:   # shavings
		var c := Vector3(-0.2 + 0.14 * i + 0.04 * sin(i * 5.0), H, -0.05 + 0.1 * sin(i * 2.4))
		var a0 := i * 1.1
		var r := 0.02 + 0.007 * _h(i)
		var ax := Vector3(cos(a0), 0, sin(a0))
		var sd := ax.cross(Vector3.UP)
		_sheet(_s(k, "x_straw"), 14, 1, func(a: int, b: int) -> Array:
			var q := a / 14.0 * TAU * 1.3
			var rr := r * (1.0 - 0.28 * a / 14.0)
			return [c + sd * cos(q) * rr + Vector3(0, r + 0.001 + sin(q) * rr, 0) + ax * ((b - 0.5) * 0.034 + a * 0.001), Color(0.93, 0.78, 0.54), Vector2(q * r, b * 0.034)], func(p: Vector3) -> Vector3: return (p - c - Vector3(0, r, 0)) - ax * (p - c).dot(ax), _h(i))


static func _candles(k: Dictionary) -> void:
	var ir := _s(k, "x_iron")
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var pts := [d * 0.02 + Vector3(0, 0.3, 0), d * 0.06 + Vector3(0, 0.2, 0), d * 0.15 + Vector3(0, 0.125, 0), d * 0.24 + Vector3(0, 0.09, 0), d * 0.29 + Vector3(0, 0.03, 0), d * 0.33 + Vector3(0, 0.014, 0), d * 0.355 + Vector3(0, 0.035, 0), d * 0.335 + Vector3(0, 0.058, 0), d * 0.312 + Vector3(0, 0.045, 0)]
		var sm := FW.smooth(pts, 3)
		FK.sweep(ir, sm, sm.map(func(_p): return Vector2(0.014, 0.011)), IRON, 8, _h(i), d.cross(Vector3.UP))
		var up := FW.smooth([d * 0.02 + Vector3(0, 1.12, 0), d * 0.05 + Vector3(0, 1.19, 0), d * 0.15 + Vector3(0, 1.21, 0), d * 0.235 + Vector3(0, 1.25, 0), d * 0.252 + Vector3(0, 1.31, 0)], 3)
		FK.sweep(ir, up, up.map(func(_p): return 0.0095), IRON, 7, _h(i))
	# the shaft: square bar, twisted through its middle
	_sheet(ir, 40, 4, func(i: int, j: int) -> Array:
		var v := i / 40.0
		var a := TAU * j / 4.0 + PI * 0.25 + 9.0 * smoothstep(0.25, 0.75, v)
		return [Vector3(cos(a) * 0.021, lerpf(0.18, 1.28, v), sin(a) * 0.021), IRON.lightened(0.04), Vector2(j, v)], func(p: Vector3) -> Vector3: return p * Vector3(1, 0, 1), 0.3)
	for y: float in [0.27, 0.45, 0.94, 1.13]:
		_turn(ir, Transform3D(), [[0.016, y - 0.02, IRON_W], [0.032, y - 0.008], [0.032, y + 0.008], [0.016, y + 0.02]], 16)
	_turn(ir, _at(Vector3(0, 1.3, 0), Basis(Vector3.UP, 0.05)), [[0.254, 0.0, IRON], [0.268, 0.001], [0.268, 0.039], [0.254, 0.04], [0.254, 0.0]], 36)
	for i in 6:
		var d := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		_nail(k, d * 0.268 + Vector3(0, 1.32, 0), d, 0.008)
	var flames := []
	for i in 7:
		var a := TAU * i / 6.0
		var c := Vector3(cos(a) * 0.262, 1.35, sin(a) * 0.262) if i < 6 else Vector3(0, 1.4, 0)
		_turn(ir, _at(c), [[0.0, -0.012, IRON], [0.02, -0.01], [0.058, 0.008], [0.062, 0.016], [0.056, 0.014], [0.03, 0.002], [0.0, 0.0]], 16)
		if i == 6:
			_turn(ir, Transform3D(), [[0.016, 1.27, IRON], [0.013, 1.39]], 10)
		else:
			_turn(ir, _at(c), [[0.012, -0.02, IRON], [0.012, -0.004]], 8)
		var h := 0.12 + 0.08 * _h(i, 0.3) + (0.05 if i == 6 else 0.0)
		var fl := [Vector3.ZERO]
		FK.place(k, _at(c), func(kk: Dictionary) -> void: fl[0] = _candle(kk, 0.027, h, _h(i, 0.6)))
		flames.append(c + fl[0])
	k["flames"] = flames


# A candle of few triangles (FW.candle is the close-up one). Returns where its flame goes.
static func _candle(k: Dictionary, r: float, h: float, seed: float) -> Vector3:
	var c := Color(0.93, 0.88, 0.74, 0.1)
	var thin := Color(0.97, 0.92, 0.8, 0.9)
	FK.turn(_s(k, "x_wax"), [[r * 1.35, 0.0, c], [r * 1.2, 0.008], [r, 0.02], [r * 0.98, h * 0.6], [r, h * 0.95, thin], [r * 0.8, h], [r * 0.5, h - r * 0.3], [0.0, h - r * 0.35]], 12, seed, func(v: float, a: float) -> float: return 1.0 + 0.1 * sin(a * 3.0 + seed * 20.0) * (1.0 - v))
	FK.sweep(_s(k, "x_moist"), [Vector3(0, h - r * 0.4, 0), Vector3(0.001, h + 0.008, 0), Vector3(0.004, h + 0.018, 0)], [0.0026, 0.0026, 0.002], Color(0.1, 0.08, 0.07, 0.1), 5)
	return Vector3(0.002, h + 0.014, 0)


# A banner to carry before a company: a cross-footed staff, a yard, red and gold cloth cut in three tails. Its device is ours,
# a halo with horns.
static func _banner(k: Dictionary) -> void:
	_beam(k, Vector3(-0.32, 0.04, 0), Vector3(0.32, 0.04, 0), 0.08, 0.09, OAK.darkened(0.12), Vector3.UP)
	_beam(k, Vector3(0, 0.045, -0.3), Vector3(0, 0.045, 0.3), 0.09, 0.09, OAK.darkened(0.16))
	for i in 4:
		var d := Vector3(cos(PI * 0.5 * i), 0, sin(PI * 0.5 * i))
		_beam(k, d * 0.21 + Vector3(0, 0.08, 0), d * 0.03 + Vector3(0, 0.27, 0), 0.04, 0.036, OAK.darkened(0.08), d.cross(Vector3.UP))
	_turn(_s(k, "x_wood"), Transform3D(), [[0.03, 0.06, OAK], [0.028, 0.8], [0.026, 2.02], [0.0, 2.02]], 14)
	var gd := Color(0.86, 0.66, 0.26, 0.0)
	_turn(_s(k, "x_coin"), Transform3D(), FK.curve([[0.0, 1.995, gd], [0.036, 2.01], [0.022, 2.04], [0.045, 2.085], [0.03, 2.125], [0.008, 2.19], [0.0, 2.2]], 3), 16)
	TS._turn(_s(k, "x_plank"), Vector3(-0.42, 1.9, 0.045), Vector3.RIGHT, [[0.0, 0.0, OAK], [0.018, 0.0], [0.018, 0.84], [0.0, 0.84]], 12)
	for sx: float in [-1.0, 1.0]:
		TS._turn(_s(k, "x_coin"), Vector3(sx * 0.415, 1.9, 0.045), Vector3(sx, 0, 0), FK.curve([[0.018, 0.0, gd], [0.03, 0.02], [0.018, 0.045], [0.0, 0.052]], 3), 14)
	_turn(_s(k, "x_coin"), Transform3D(), [[0.018, 1.935, gd], [0.034, 1.94], [0.034, 1.965], [0.018, 1.97]], 16)
	k["@Cloth"] = Vector3(0, 1.9, 0.045)
	var W := 0.36
	var H := 1.22
	var hang := func(x: float, y: float) -> float: return 0.028 + 0.02 * sin(x * 13.0 + 0.6) * smoothstep(0.0, 0.9, -y) + 0.012 * sin(y * 6.0 + x * 4.0)
	var foot := func(x: float) -> float: return -H + 0.24 * absf(fposmod((x + W) / (2.0 * W) * 3.0, 1.0) * 2.0 - 1.0)
	for side: float in [1.0, -1.0]:
		var st := _s(k, "x_cloth", "Cloth")
		for part: Array in [[-W, -W + 0.045, GOLD], [-W + 0.045, 0.0, RED], [0.0, W - 0.045, Color(0.4, 0.05, 0.07, 0.15)], [W - 0.045, W, GOLD]]:
			var cols := 3 if absf(part[1] - part[0]) < 0.1 else 21
			var c: Color = part[2] if side > 0.0 else (part[2] as Color).darkened(0.3)
			_sheet(st, 10, cols, func(i: int, j: int) -> Array:
				var x := lerpf(part[0], part[1], float(j) / cols)
				var y: float = lerpf(-0.012, foot.call(clampf(x, -W + 0.0001, W - 0.0001)), i / 10.0)
				return [Vector3(x, y, float(hang.call(x, y)) + 0.0022 * side), c, Vector2(x, y)], Vector3(0, 0, side), 0.3)
	for i in 7:   # loops over the yard
		var x := -0.33 + 0.11 * i
		for side: float in [1.0, -1.0]:
			_sheet(_s(k, "x_cloth", "Cloth"), 10, 1, func(a: int, b: int) -> Array:
				var q := TAU * a / 10.0
				var r := 0.0235 + 0.0014 * side
				return [Vector3(x + (b - 0.5) * 0.05, sin(q) * r, cos(q) * r), GOLD.darkened(0.1), Vector2(b * 0.05, q * r)], func(p: Vector3) -> Vector3: return (p * Vector3(0, 1, 1)) * side, 0.3)
	# the device, sewn on: a pair of horns, a halo over them
	var lay := func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, float(hang.call(p.x, p.y)) + 0.0065)
	_sheet(_s(k, "x_cloth", "Cloth"), 2, 32, func(i: int, j: int) -> Array:
		var a := TAU * j / 32.0
		var p := Vector2(cos(a) * lerpf(0.094, 0.13, i / 2.0), -0.33 + sin(a) * lerpf(0.02, 0.044, i / 2.0))
		return [lay.call(p), GOLD.lightened(0.1), p], Vector3.BACK, 0.5)
	for sx: float in [-1.0, 1.0]:
		var mid := FW.smooth([Vector3(0.045, -0.74, 0), Vector3(0.1, -0.69, 0), Vector3(0.165, -0.6, 0), Vector3(0.175, -0.5, 0), Vector3(0.12, -0.41, 0)], 4)
		var m := mid.size()
		_sheet(_s(k, "x_cloth", "Cloth"), m - 1, 2, func(i: int, j: int) -> Array:
			var t: Vector3 = ((mid[mini(i + 1, m - 1)] as Vector3) - mid[maxi(i - 1, 0)]).normalized()
			var p3: Vector3 = mid[i] + t.cross(Vector3.BACK) * (j - 1.0) * (0.045 * pow(1.0 - float(i) / (m - 1), 0.8) + 0.0008)
			var p := Vector2(p3.x * sx, p3.y)
			return [lay.call(p), GOLD.lightened(0.1), p], Vector3.BACK, 0.5)


static func _tankard(k: Dictionary) -> void:
	var h := 0.5
	var rad := func(v: float) -> float: return lerpf(0.215, 0.172, pow(v, 0.8))
	_staves(k, Transform3D(), rad, h, 13, 0.02, OAK.lightened(0.08), 0.8, "x_wood", "", 3)
	for y: Array in [[0.03, 0.085], [0.39, 0.435]]:
		_turn(_s(k, "x_pewter"), Transform3D(), [[float(rad.call(y[0] / h)) - 0.014, y[0], Color(0.62, 0.63, 0.65, 0.5)], [float(rad.call(y[0] / h)) + 0.007, y[0] + 0.004], [float(rad.call(y[1] / h)) + 0.007, y[1] - 0.004], [float(rad.call(y[1] / h)) - 0.014, y[1]]], 32)
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			var d := Vector3(cos(a), 0, sin(a))
			TS._rivet(_s(k, "x_pewter"), d * (float(rad.call((y[0] + y[1]) * 0.5 / h)) + 0.006) + Vector3(0, (y[0] + y[1]) * 0.5, 0), d, 0.009, Color(0.7, 0.71, 0.73, 0.5))
	TS._loft(_s(k, "x_wood"), [[Vector3(0.18, 0.425, 0), 0.034, 0.022], [Vector3(0.25, 0.435, 0), 0.032, 0.022], [Vector3(0.325, 0.395, 0), 0.03, 0.021], [Vector3(0.345, 0.29, 0), 0.029, 0.02], [Vector3(0.32, 0.17, 0), 0.029, 0.02], [Vector3(0.26, 0.085, 0), 0.03, 0.02], [Vector3(0.2, 0.062, 0), 0.032, 0.02]], Vector3.BACK, OAK.darkened(0.08), 0.6, 4, 16)
	_turn(_s(k, "x_moist"), Transform3D(), [[0.165, h * 0.82, Color(0.72, 0.42, 0.1, 0.8)], [0.0, h * 0.82]], 20)
	# the head on it, one dribble over the side
	k["@Foam"] = Vector3(0, h - 0.03, 0)
	var foam := Color(0.97, 0.94, 0.85, 0.15)
	FK.egg(_s(k, "x_moist", "Foam"), Vector3(0.156, 0.075, 0.156), foam, 10, 22, 0.1, func(d: Vector3) -> float: return 0.06 * sin(d.x * 9.0 + 1.0) * cos(d.z * 8.0) + 0.03 * sin(d.x * 21.0) * sin(d.z * 19.0))
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var r := 0.105 if i % 3 else 0.06
		var s := 0.042 + 0.018 * _h(i, 0.2)
		var at := Vector3(cos(a) * r, 0.032 + 0.02 * _h(i), sin(a) * r)
		_blob(k, "x_moist", at, Vector3(s, s * 0.75, s), foam, "Foam")
	_blob(k, "x_moist", Vector3(0.05, 0.032, 0.155), Vector3(0.042, 0.03, 0.035), foam, "Foam")
	TS._loft(_s(k, "x_moist"), [[Vector3(0.05, h + 0.005, 0.166), 0.03, 0.016, foam], [Vector3(0.054, h - 0.05, 0.176), 0.026, 0.012], [Vector3(0.056, h - 0.115, 0.18), 0.02, 0.012], [Vector3(0.056, h - 0.17, 0.184), 0.023, 0.014], [Vector3(0.056, h - 0.19, 0.185), 0.012, 0.008]], Vector3.RIGHT, foam, 1.0, 3, 12)


static func _blob(k: Dictionary, b: String, at: Vector3, r: Vector3, col: Color, part := "") -> void:
	FK.into(_s(k, b, part), _at(at), func(t: SurfaceTool) -> void: FK.egg(t, r, col, 6, 10, 0.2))


# Somebody's old tunic on a pole, stuffed; a turnip-sack head, a straw hat; it looks about when nobody is looking.
static func _scarecrow(k: Dictionary) -> void:
	_beam(k, Vector3(0, 0.0, 0), Vector3(0, 1.42, 0), 0.06, 0.055, OLD)
	for a: float in [0.4, 2.5, 4.4]:   # earth and stones it was set up in
		_blob(k, "x_stone", Vector3(cos(a) * 0.1, 0.035, sin(a) * 0.1), Vector3(0.09, 0.055, 0.075), Color(0.5, 0.48, 0.44))
	_turn(_s(k, "x_plank"), Transform3D(_to(Vector3(1, 0.03, 0)), Vector3(-0.56, 1.2, 0)), [[0.0, 0.0, OLD], [0.022, 0.0], [0.02, 1.12], [0.0, 1.12]], 10)
	var cl := Color(0.3, 0.38, 0.3, 0.5)
	var lump := func(v: float, a: float) -> float: return 1.0 + 0.05 * sin(a * 4.0 + v * 5.0) + 0.045 * sin(a * 9.0) * smoothstep(0.45, 0.0, v)
	var flat := Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.66)), Vector3.ZERO)
	_cloth_turn(k, flat, FK.curve([[0.27, 0.56, cl.darkened(0.12)], [0.25, 0.68], [0.185, 0.84], [0.2, 1.0], [0.215, 1.14], [0.15, 1.27], [0.06, 1.31]], 3), 36, "", lump)
	_cloth_turn(k, flat, [[0.27, 0.56, cl.darkened(0.3)], [0.2, 0.64, cl.darkened(0.6)], [0.03, 0.7, cl.darkened(0.7)]], 36, "", func(v: float, a: float) -> float: return 1.0 + (0.05 * sin(a * 4.0) + 0.045 * sin(a * 9.0)) * (1.0 - v), true)
	var pts := []
	for i in 25:
		var a := TAU * i / 24.0
		pts.append(Vector3(cos(a) * 0.202, 0.845 + 0.006 * sin(a * 2.0), sin(a) * 0.139))
	_rope(k, pts, 0.012, HEMP, 6, "", true)
	_rope(k, [Vector3(-0.03, 0.845, 0.15), Vector3(-0.045, 0.79, 0.168), Vector3(-0.05, 0.7, 0.182), Vector3(-0.06, 0.64, 0.188)], 0.01, HEMP, 6)
	for sx: float in [-1.0, 1.0]:
		var d := Vector3(sx, -0.05 + 0.03 * sx, 0).normalized()
		var y := 1.2 + 0.02 * sx
		_cloth_turn(k, Transform3D(_to(d), Vector3(sx * 0.1, y, 0)), FK.curve([[0.0, -0.05, cl], [0.07, -0.035], [0.11, 0.0], [0.092, 0.14], [0.084, 0.3], [0.1, 0.4, cl.darkened(0.08)]], 3), 20, "", func(v: float, a: float) -> float: return 1.0 + 0.05 * sin(a * 3.0 + v * 9.0) + 0.06 * sin(a * 7.0) * v)
		_cloth_turn(k, Transform3D(_to(d), Vector3(sx * 0.1, y, 0)), [[0.1, 0.4, cl.darkened(0.3)], [0.04, 0.34, cl.darkened(0.6)]], 20, "", func(_v: float, a: float) -> float: return 1.0 + 0.05 * sin(a * 3.0 + 9.0) + 0.06 * sin(a * 7.0), true)
		_tuft(k, Vector3(sx * 0.44, y - 0.012, 0), d, 0.21, 0.035, 0.07, 9, 0.4 + 0.3 * sx)
	# two patches on the front of it
	for e: Array in [[Vector2(-0.09, 1.03), Vector2(0.1, 0.12), Color(0.6, 0.28, 0.14, 0.6)], [Vector2(0.09, 0.72), Vector2(0.12, 0.11), Color(0.66, 0.55, 0.34, 0.8)]]:
		_sheet(_s(k, "x_cloth"), 4, 4, func(i: int, j: int) -> Array:
			var p: Vector2 = e[0] + e[1] * Vector2(j / 4.0 - 0.5, i / 4.0 - 0.5)
			var r := 0.215 if p.y > 0.9 else 0.243
			return [Vector3(p.x, p.y, 0.66 * sqrt(maxf(r * r * 1.08 - p.x * p.x, 0.0)) + 0.012), e[2], p], Vector3.BACK, 0.7)
	_tuft(k, Vector3(0, 1.29, 0.0), Vector3.UP, 0.09, 0.05, 0.1, 9, 0.9)
	# the head
	var P := "Head"
	k["@Head"] = Vector3(0, 1.34, 0)
	var hd := Color(0.78, 0.66, 0.45, 0.9)
	_cloth_turn(k, Transform3D(), FK.curve([[0.05, 0.0, hd.darkened(0.2)], [0.115, 0.05], [0.155, 0.15], [0.14, 0.26], [0.06, 0.325], [0.0, 0.33]], 3), 26, P, func(v: float, a: float) -> float: return 1.0 + 0.03 * sin(a * 3.0 + v * 6.0))
	_lash(k, Transform3D(), 0.062, -0.012, 2, 0.01, P)
	var face := func(x: float, y: float) -> Vector3:
		var r := lerpf(0.152, 0.158, sin(clampf(y / 0.3, 0.0, 1.0) * PI))
		return Vector3(x, y, sqrt(maxf(r * r - x * x, 0.0)) + 0.002)
	for sx: float in [-1.0, 1.0]:   # button eyes
		var c: Vector3 = face.call(sx * 0.056, 0.185)
		var o := Vector3(c.x, 0, c.z).normalized()
		TS._turn(_s(k, "x_wood", P), c, o, [[0.024, 0.0, Color(0.13, 0.09, 0.07)], [0.024, 0.006], [0.018, 0.009], [0.014, 0.0065], [0.0, 0.0065]], 14)
	var pts2 := []
	for i in 9:
		var x := -0.08 + 0.02 * i
		pts2.append(face.call(x, 0.085 + 7.0 * x * x))
	FK.sweep(_s(k, "x_leather", P), pts2, pts2.map(func(_p): return 0.004), Color(0.15, 0.09, 0.06), 5)
	for i in range(1, 8):   # stitched across
		var p: Vector3 = pts2[i]
		FK.sweep(_s(k, "x_leather", P), [p - Vector3(0, 0.015, 0), p + Vector3(0, 0, 0.004), p + Vector3(0, 0.015, 0)], [0.003, 0.0038, 0.003], Color(0.15, 0.09, 0.06), 5)
	_turn(_s(k, "x_carrot", P), Transform3D(_to(Vector3(0.1, -0.12, 1.0)), Vector3(0, 0.135, 0.148)), [[0.022, 0.0, Color(0.92, 0.42, 0.08)], [0.019, 0.03], [0.012, 0.08], [0.004, 0.125], [0.0, 0.13]], 10)
	# the hat, plaited, its brim gone wavy
	var hat := Transform3D(Basis(Vector3.BACK, -0.1) * Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.268, -0.012))
	var st := STRAW.darkened(0.08)
	var brim := func(a: float, r: float) -> float: return 0.03 * sin(a * 2.0 + 0.5) * r + 0.014 * sin(a * 5.0) * r
	for side: float in [1.0, -1.0]:
		_sheet(_s(k, "x_straw", P), 4, 36, func(i: int, j: int) -> Array:
			var u := i / 4.0
			var a := TAU * (j % 36) / 36.0
			var r := lerpf(0.145, 0.32 + 0.012 * _h(j % 36, 0.3), u)
			return [hat * Vector3(cos(a) * r, -0.035 * u * u + float(brim.call(a, u)) + 0.004 * side, sin(a) * r), st if side > 0.0 else st.darkened(0.3), Vector2(a * 0.2, r * 1.6)], hat.basis.y * side, 0.3)
	_turn_straw(k, hat, FK.curve([[0.15, -0.004], [0.145, 0.05], [0.125, 0.13], [0.07, 0.165], [0.0, 0.16]], 3), 28, st, P)
	_cloth_turn(k, hat, [[0.155, 0.002, Color(0.55, 0.14, 0.1, 0.4)], [0.153, 0.02], [0.147, 0.042]], 28, P)
	for i in 10:
		var a := TAU * _h(i, 0.15)
		var d := Vector3(cos(a), 0, sin(a))
		_stalk(k, hat * (d * 0.29 + Vector3(0, -0.02 + float(brim.call(a, 0.9)), 0)), hat * (d.rotated(Vector3.UP, 0.15) * 0.375 + Vector3(0, -0.05 + float(brim.call(a, 1.0)), 0)), 0.0035, P)


# Plaited straw turned round xf's +y (the stalks run round it).
static func _turn_straw(k: Dictionary, xf: Transform3D, prof: Array, n: int, col: Color, part := "") -> void:
	var m := prof.size()
	_sheet(_s(k, "x_straw", part), m - 1, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		return [xf * Vector3(cos(a) * prof[i][0], prof[i][1], sin(a) * prof[i][0]), col, Vector2(0.15 * TAU * j / n, i * 0.03)], func(p: Vector3) -> Vector3: return p - xf.origin, 0.3)


static func _churn(k: Dictionary) -> void:
	var h := 0.72
	var rad := func(v: float) -> float: return lerpf(0.215, 0.148, v)
	_staves(k, Transform3D(), rad, h, 14, 0.018, PINE, 0.94, "x_wood", "", 3)
	for y: Array in [[0.04, 0.08], [0.33, 0.362], [0.64, 0.676]]:
		_hoop(k, Transform3D(), rad, h, y[0], y[1])
	_turn(_s(k, "x_plank"), _at(Vector3.ZERO, Basis(Vector3.UP, 0.07)), [[0.0, h - 0.02, PINE.darkened(0.1)], [0.12, h - 0.02], [0.168, h - 0.004], [0.172, h + 0.006], [0.168, h + 0.022], [0.075, h + 0.03, null, true], [0.068, h + 0.062], [0.05, h + 0.072], [0.022, h + 0.074], [0.014, h + 0.05, DARK]], 28)
	k["@Dasher"] = Vector3(0, h, 0)
	_turn(_s(k, "x_wood", "Dasher"), Transform3D(), [[0.0165, -0.2, ASH], [0.0165, 0.4], [0.022, 0.43], [0.025, 0.46], [0.018, 0.485], [0.0, 0.49]], 14)
	for e: Array in [[2.1, 0.03], [2.6, 0.045], [0.9, 0.022]]:   # butter that got away
		var d := Vector3(cos(e[0]), 0, sin(e[0]))
		_blob(k, "x_moist", d * 0.12 + Vector3(0, h + 0.03, 0), Vector3(e[1], 0.012, e[1] * 0.8), Color(0.97, 0.87, 0.5, 0.45))


# A flax wheel: a sloping bench on three legs, the wheel, the flyer it drives, a distaff dressed with wool.
static func _wheel(k: Dictionary) -> void:
	var tilt := Basis(Vector3.BACK, 0.16)
	var c := Vector3(0, 0.4, 0)
	_slab(k, c, Vector3(0.86, 0.05, 0.17), OAK, tilt, "", 0.012)
	for e: Array in [[Vector3(-0.33, 0.33, 0.055), Vector3(-0.42, 0.0, 0.19)], [Vector3(-0.33, 0.33, -0.055), Vector3(-0.42, 0.0, -0.19)], [Vector3(0.33, 0.44, 0), Vector3(0.43, 0.0, 0)]]:
		_turned(k, e[1], e[0], 0.02)
	k["@Wheel"] = Vector3(-0.17, 0.8, 0)
	var R := 0.33
	for sz: float in [-1.0, 1.0]:
		_turned(k, Vector3(-0.17, 0.38, sz * 0.055), Vector3(-0.17, 0.86, sz * 0.066), 0.019)
	var xf := Transform3D(_to(Vector3.BACK), Vector3.ZERO)
	_turn(_s(k, "x_beam", "Wheel"), xf, [[0.0, -0.045, OAK], [0.036, -0.045], [0.042, -0.02], [0.05, 0.0], [0.042, 0.02], [0.036, 0.045], [0.0, 0.045]], 18)
	_turn(_s(k, "x_iron", "Wheel"), xf, [[0.0, -0.1, IRON], [0.009, -0.1], [0.009, 0.1], [0.0, 0.1]], 10)
	_turn(_s(k, "x_wood", "Wheel"), xf, [[R - 0.05, -0.018, ASH], [R - 0.008, -0.021], [R, -0.017], [R - 0.008, 0.0], [R, 0.017], [R - 0.008, 0.021], [R - 0.05, 0.018], [R - 0.05, -0.018]], 44, 0.4)
	for i in 10:
		var a := TAU * i / 10.0
		var d := Vector3(cos(a), sin(a), 0)
		var q := [[0.04, 0.009], [0.09, 0.012], [0.12, 0.008], [0.15, 0.015], [0.185, 0.008], [0.22, 0.012], [R - 0.045, 0.009]]
		TS._loft(_s(k, _wood(d), "Wheel"), q.map(func(e): return [d * float(e[0]), e[1], e[1]]), Vector3.BACK, ASH.darkened(0.06), 1.0, 2, 8, Callable(), _h(i))
	# the maidens, the bobbin between them, wool on it
	for sz: float in [-1.0, 1.0]:
		_turned(k, Vector3(0.3, 0.45, sz * 0.075), Vector3(0.3, 0.74, sz * 0.075), 0.015)
	_beam(k, Vector3(0.3, 0.462, -0.11), Vector3(0.3, 0.462, 0.11), 0.05, 0.035, OAK.darkened(0.08))
	k["@Bobbin"] = Vector3(0.3, 0.69, 0)
	_turn(_s(k, "x_beam", "Bobbin"), xf, [[0.0, -0.1, OAK], [0.007, -0.1], [0.007, -0.062], [0.03, -0.06], [0.03, -0.05], [0.012, -0.048], [0.012, 0.048], [0.03, 0.05], [0.03, 0.06], [0.007, 0.062], [0.007, 0.1], [0.0, 0.1]], 14)
	var wool := Color(0.9, 0.86, 0.76)
	_turn(_s(k, "x_rope", "Bobbin"), xf, [[0.012, -0.047, Color(wool.r, wool.g, wool.b, 0.06)], [0.024, -0.03], [0.027, 0.0], [0.024, 0.03], [0.012, 0.047]], 14)
	for s: float in [-1.0, 1.0]:   # the drive cord, over the wheel and the bobbin
		var a := Vector3(-0.17, 0.8, 0.0) + Vector3(0.05, s, 0).normalized() * (R - 0.002)
		var b := Vector3(0.3, 0.69, 0.055) + Vector3(0.05, s, 0).normalized() * 0.031
		FK.sweep(_s(k, "x_leather"), [a, (a + b) * 0.5 - Vector3(0, 0.004, 0), b], [0.0036, 0.0036, 0.0036], Color(0.7, 0.62, 0.48), 5)
	# the distaff, a cloud of wool round it, a thread down to the bobbin
	_turned(k, Vector3(0.4, 0.46, 0.0), Vector3(0.42, 1.12, 0.0), 0.012)
	FK.into(_s(k, "x_snow"), _at(Vector3(0.418, 0.99, 0)), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(0.07, 0.125, 0.07), wool, 10, 16, 0.4, func(d: Vector3) -> float: return 0.1 * sin(d.y * 9.0 + d.x * 5.0) * cos(d.z * 6.0) + 0.05 * sin(d.x * 17.0 + d.y * 13.0)))
	FK.sweep(_s(k, "x_leather"), [Vector3(0.375, 0.93, 0.03), Vector3(0.34, 0.8, 0.02), Vector3(0.302, 0.716, 0.0)], [0.0034, 0.0028, 0.0028], wool, 5)
	_lash(k, Transform3D(Basis(), Vector3(0.418, 0.985, 0)), 0.071, 0.0, 1, 0.006, "", Color(0.6, 0.14, 0.12))
	# the treadle and its rod
	k["@Treadle"] = Vector3(-0.1, 0.07, -0.13)
	_slab(k, Vector3(0, 0.0, 0.15), Vector3(0.32, 0.018, 0.13), OAK.darkened(0.06), Basis(), "Treadle", 0.005)
	_beam(k, Vector3(-0.14, 0.0, 0.0), Vector3(-0.14, 0.0, 0.2), 0.03, 0.022, OAK, Vector3.RIGHT, "Treadle")
	_beam(k, Vector3(-0.415, 0.07, -0.13), Vector3(0.42, 0.07, -0.05), 0.026, 0.026, OAK.darkened(0.1), Vector3.UP)
	FK.sweep(_s(k, "x_wood"), [Vector3(-0.17, 0.08, 0.1), Vector3(-0.18, 0.42, 0.1), Vector3(-0.17, 0.8, 0.095)], [0.007, 0.008, 0.007], ASH, 7)


# A turned leg or post from a to b: beads and hollows.
static func _turned(k: Dictionary, a: Vector3, b: Vector3, r: float) -> void:
	var L := a.distance_to(b)
	var prof := []
	for e: Array in [[0.0, 0.7], [0.03, 0.85], [0.16, 1.05], [0.2, 0.7], [0.235, 1.35], [0.27, 0.7], [0.36, 1.0], [0.52, 1.3], [0.68, 0.95], [0.75, 0.7], [0.785, 1.3], [0.82, 0.7], [1.0, 0.95]]:
		prof.append([float(e[1]) * r, float(e[0]) * L, OAK.darkened(0.05)])
	prof.push_front([0.0, 0.0, OAK.darkened(0.05)])
	prof.append([0.0, L])
	_turn(_s(k, _wood(b - a)), Transform3D(_to(b - a), a), prof, 14, _h(a.x * 9.0 + b.z * 4.0))


static func _throne(k: Dictionary) -> void:
	var W := 0.33
	var dk := OAK.darkened(0.14)
	for sx: float in [-1.0, 1.0]:
		_beam(k, Vector3(sx * W, 0.0, 0.27), Vector3(sx * W, 0.78, 0.27), 0.085, 0.085, OAK)
		_beam(k, Vector3(sx * W, 0.0, -0.27), Vector3(sx * W, 1.62, -0.31), 0.085, 0.085, OAK)
		for p: Array in [[Vector3(sx * W, 0.775, 0.27), 0.042], [Vector3(sx * W, 1.615, -0.31), 0.052]]:   # turned knobs
			_turn(_s(k, "x_wood"), _at(p[0]), FK.curve([[p[1] * 0.9, 0.0, dk], [p[1] * 0.55, p[1] * 0.4], [p[1], p[1] * 1.3], [p[1] * 0.6, p[1] * 2.1], [0.0, p[1] * 2.35]], 3), 18)
		_beam(k, Vector3(sx * W, 0.7, 0.25), Vector3(sx * W, 0.72, -0.27), 0.075, 0.05, OAK.lightened(0.05))
		FK.chunk(_s(k, "x_leather"), Vector3(sx * W, 0.742, 0.0), Vector3(0.07, 0.034, 0.36), 0.015, Color(0.48, 0.08, 0.07), Basis(Vector3.RIGHT, 0.038), 0.3)
		_slab(k, Vector3(sx * W, 0.29, 0.0), Vector3(0.026, 0.25, 0.48), dk, Basis(), "", 0.005)
		_slab(k, Vector3(sx * W, 0.565, 0.0), Vector3(0.024, 0.26, 0.48), dk, Basis(), "", 0.005)
	_beam(k, Vector3(-W, 0.43, 0.27), Vector3(W, 0.43, 0.27), 0.08, 0.06, OAK, Vector3.UP)
	_beam(k, Vector3(-W, 0.12, 0.27), Vector3(W, 0.12, 0.27), 0.07, 0.055, OAK, Vector3.UP)
	_slab(k, Vector3(0, 0.275, 0.262), Vector3(0.6, 0.25, 0.026), dk, Basis(), "", 0.005)
	_slab(k, Vector3(0, 0.435, 0.0), Vector3(0.64, 0.04, 0.56), OAK, Basis(), "", 0.006)
	_slab(k, Vector3(0, 0.28, -0.275), Vector3(0.6, 0.3, 0.024), dk, Basis(), "", 0.005)
	# seat and back in red hide, buttoned; studs round them
	FK.chunk(_s(k, "x_leather"), Vector3(0, 0.485, 0.01), Vector3(0.565, 0.085, 0.5), 0.036, Color(0.5, 0.08, 0.07), Basis(), 0.5, 3, 0.012)
	var lean := Basis(Vector3.RIGHT, -0.03)
	_slab(k, Vector3(0, 0.98, -0.292), Vector3(0.6, 0.98, 0.03), dk, lean, "", 0.006)
	FK.chunk(_s(k, "x_leather"), Vector3(0, 0.93, -0.262), Vector3(0.5, 0.7, 0.06), 0.028, Color(0.5, 0.08, 0.07), lean, 0.7, 3, 0.01)
	var frame := func(x: float, y: float) -> void: _stud(k, Vector3(x, y, -0.2765 - 0.03 * (y - 0.98)), Vector3.BACK)
	for sx: float in [-1.0, 1.0]:
		for i in 9:
			frame.call(sx * 0.268, 0.62 + 0.083 * i)
	for i in 6:
		frame.call(-0.19 + 0.076 * i, 1.315)
	for p: Vector2 in [Vector2(-0.1, 0.8), Vector2(0.1, 0.8), Vector2(0, 0.93), Vector2(-0.1, 1.06), Vector2(0.1, 1.06)]:
		TS._rivet(_s(k, "x_leather"), Vector3(p.x, p.y, -0.231 - (p.y - 0.8) * 0.03), Vector3.BACK, 0.016, Color(0.4, 0.06, 0.05))
	# its crest: a carved board rising to a point, a gilt sun on it
	var out := [Vector2(-0.3, 0.0), Vector2(-0.3, 0.1), Vector2(-0.2, 0.15), Vector2(-0.13, 0.13), Vector2(-0.08, 0.21), Vector2(0.0, 0.29), Vector2(0.08, 0.21), Vector2(0.13, 0.13), Vector2(0.2, 0.15), Vector2(0.3, 0.1), Vector2(0.3, 0.0)]
	TS._board_at(k, "x_plank", Transform3D(lean, Vector3(0, 1.43, -0.306)), out, 0.03, OAK.lightened(0.04))
	var gd := Color(0.86, 0.66, 0.26, 0.0)
	var c := Vector3(0, 1.54, -0.277)
	TS._turn(_s(k, "x_coin"), c, lean.z, [[0.052, 0.0, gd], [0.05, 0.006], [0.036, 0.014], [0.0, 0.019]], 24)
	for i in 12:
		var a := TAU * i / 12.0
		var d := lean * Vector3(cos(a), sin(a), 0)
		var s := lean * Vector3(-sin(a), cos(a), 0)
		var L := 0.1 if i % 2 == 0 else 0.082
		FK.grp(_s(k, "x_coin"), 0.2)
		for sd: float in [-1.0, 1.0]:
			FK.tri(_s(k, "x_coin"), [c + d * 0.05 + lean.z * 0.007, gd, Vector2.ZERO], [c + d * 0.05 + s * sd * 0.013, gd, Vector2.ZERO], [c + d * L + lean.z * 0.002, gd, Vector2.ZERO], lean.z)


static func _stud(k: Dictionary, at: Vector3, d: Vector3) -> void:
	TS._rivet(_s(k, "x_coin"), at, d, 0.0085, Color(0.82, 0.62, 0.26, 0.0))
