# The noble coach of a medieval street, in red and gold (village_street.gd lists it and puts it up).
#   the body      bellied like a boat below its waist, windows and a shut door each side, eight faces (four sides, four cut corners):
#                 _on() says where a place on any of them is, and nearly everything on the body is laid out with it
#   on top        a gilded cornice, carved crests along the eaves, a low dome of slate-colored hide, five finials
#   underneath    two red beams from axle to axle, a turning ring in front; four steel C-springs, the body hung from them by straps
#   front, back   the driver's tufted bench over its boot, a footboard on scrolled irons, a short pole; a footman's platform, two grips
# The arms on its doors are the game's own: a halo over a pair of horns.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")

const OWN := []   # (buckets with a material of this file's own)

const RED := Color(0.47, 0.035, 0.05)
const RED_D := Color(0.33, 0.025, 0.04)
const SLATE := Color(0.185, 0.225, 0.295)
const NIGHT := Color(0.09, 0.11, 0.19)
const DARK := Color(0.035, 0.025, 0.03)
const JAPAN := Color(0.075, 0.07, 0.085)
const WALNUT := Color(0.36, 0.235, 0.15)
const CLOTH := Color(0.55, 0.05, 0.06, 0.85)
const LACE := Color(0.88, 0.65, 0.25, 1.0)
const IRON := Color(0.17, 0.175, 0.19, 0.12)
const HIDE := Color(0.24, 0.13, 0.08)

const WAIST := 1.3
const EAVES := 1.98
# The body's outline: [height, half its width, half its length, how much of each corner is cut off].
const BODY := [[0.62, 0.34, 0.43, 0.05], [0.635, 0.405, 0.5, 0.052], [0.665, 0.468, 0.572, 0.056], [0.715, 0.53, 0.65, 0.064], [0.79, 0.588, 0.727, 0.073],
		[0.89, 0.64, 0.8, 0.082], [1.01, 0.678, 0.855, 0.09], [1.15, 0.702, 0.892, 0.097], [1.3, 0.715, 0.915, 0.1], [1.98, 0.8, 1.02, 0.1]]
const DOOR := 0.012   # (how far a door stands out)
const DOOR_W := 0.33

const R_BACK := 0.575
const R_FRONT := 0.475
const Z_BACK := -1.25
const Z_FRONT := 1.22
const WHEEL_X := 0.885

# Moldings: [across, up, how bright its gold is], from one side over the top to the other.
const BEAD := [[-0.011, -0.004, 0.0], [-0.0045, 0.0145, 1.0], [0.0045, 0.0145, 1.0], [0.011, -0.004, 0.0]]
const THIN := [[-0.007, -0.003, 0.05], [-0.002, 0.009, 1.0], [0.003, 0.008, 0.9], [0.007, -0.003, 0.05]]


# What a color from Creative changes, as a row of choir_colors.gd (which does it): the red of its woodwork, wheels, seat and curtains, and the
# blue panels, a deeper shade of the same. Gilt, lace, iron, leather straps, walnut and glass stay.
static func color_row() -> Array:
	return ["Paint color", RED, {"x_lacquer": [RED, RED.lightened(0.05), SLATE, SLATE.lightened(0.1), NIGHT], "x_damask": [Color(CLOTH, 1.0)], "x_leather": [Color(CLOTH, 1.0)]}]


# (null: fine_kit.gd's)
static func material(_bucket: String) -> Material:
	return null


static func draw(_id: String, k: Dictionary) -> void:
	_shell(k)
	for f in 2:
		_door(k, f)
	_moldings(k)
	_corners(k)
	_roof(k)
	_under(k)
	_hung(k)
	_front(k)
	_back(k)
	for sx: float in [-1.0, 1.0]:
		_wheel(k, Vector3(sx * WHEEL_X, R_BACK, Z_BACK), R_BACK, 14, 36, sx)
		_wheel(k, Vector3(sx * WHEEL_X, R_FRONT, Z_FRONT), R_FRONT, 12, 32, sx)
		_lantern(k, sx)
		_step(k, sx)
	_solid(k)


# ---------------------------------------------------------------- the body's outline

# Half its width, half its length, its corner's cut, and how fast the first two grow, at height y.
static func _hold(y: float) -> Array:
	var i := 0
	while i < BODY.size() - 2 and y > float(BODY[i + 1][0]):
		i += 1
	var a: Array = BODY[i]
	var b: Array = BODY[i + 1]
	var t := clampf((y - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var s := []
	for q: int in [i, i + 1]:
		var lo: Array = BODY[maxi(q - 1, 0)]
		var hi: Array = BODY[mini(q + 1, BODY.size() - 1)]
		s.append(Vector2(float(hi[1]) - float(lo[1]), float(hi[2]) - float(lo[2])) / (float(hi[0]) - float(lo[0])))
	var g: Vector2 = (s[0] as Vector2).lerp(s[1], t)
	return [lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t), g.x, g.y]


# Which way face f looks at height y: 0 +x, 1 -x (u runs along z), 2 +z, 3 -z (u along x), 4 to 7 the cut corners.
static func _face(f: int, y: float) -> Vector3:
	var h := _hold(y)
	if f < 2:
		return Vector3(1.0 - 2.0 * f, -float(h[3]), 0).normalized()
	if f < 4:
		return Vector3(0, -float(h[4]), 5.0 - 2.0 * f).normalized()
	var c := _way(f)
	return Vector3(c.x, -(float(h[3]) + float(h[4])) * 0.7071, c.z).normalized()


static func _way(f: int) -> Vector3:   # (the same, level)
	return [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0.7071, 0, 0.7071), Vector3(-0.7071, 0, 0.7071), Vector3(-0.7071, 0, -0.7071), Vector3(0.7071, 0, -0.7071)][f]


# The place on face f, u across it and y high, `out` off its skin.
static func _on(f: int, u: float, y: float, out := 0.0) -> Vector3:
	var h := _hold(y)
	var w := _way(f)
	var n := _face(f, y) * out
	if f < 2:
		return Vector3(w.x * float(h[0]), y, u) + n
	if f < 4:
		return Vector3(u, y, w.z * float(h[1])) + n
	var c: float = h[2]
	return Vector3(signf(w.x) * (float(h[0]) - c * 0.5), y, signf(w.z) * (float(h[1]) - c * 0.5)) + Vector3(-w.z, 0, w.x) * u + n


static func _half(f: int, y: float) -> float:   # (how far face f reaches from its middle)
	var h := _hold(y)
	return float(h[1]) - float(h[2]) if f < 2 else (float(h[0]) - float(h[2]) if f < 4 else float(h[2]) * 0.7071)


# The eight corners round the body as it is at height `ref`, `o` outside it, at height y.
static func _ring8(ref: float, o: float, y: float) -> Array:
	var h := _hold(ref)
	var x: float = float(h[0]) + o
	var z: float = float(h[1]) + o
	var c: float = float(h[2]) + o * 0.586
	return [Vector3(x, y, z - c), Vector3(x - c, y, z), Vector3(c - x, y, z), Vector3(-x, y, z - c), Vector3(-x, y, c - z), Vector3(c - x, y, -z), Vector3(x - c, y, -z), Vector3(x, y, c - z)]


static func _ring4(c: Vector3, hx: float, hz: float, y: float) -> Array:
	return [c + Vector3(hx, y, hz), c + Vector3(-hx, y, hz), c + Vector3(-hx, y, -hz), c + Vector3(hx, y, -hz)]


# ---------------------------------------------------------------- the kit

static func _g(t: float) -> Color:   # (gold, from the deep of a hollow, 0, to a rubbed ridge, 1)
	var c := Color(0.34, 0.165, 0.045).lerp(Color(0.77, 0.51, 0.16), smoothstep(0.0, 0.6, t)).lerp(Color(0.95, 0.72, 0.3), smoothstep(0.55, 1.0, t))
	c.a = lerpf(1.0, 0.35, t)
	return c


static func _al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# A shape on a face is a list of rows from the bottom up: [height, its left end, its right end].
# Its corners rounded by r, or bitten out by r; left and right: how far it reaches at each height.
static func _shape(y0: float, y1: float, left: Callable, right: Callable, r: float, bitten := false, n := 3, step := 0.1) -> Array:
	var out := []
	for i in n + 1:
		var a := PI * 0.5 * i / n
		var y := y0 + r * (sin(a) if bitten else 1.0 - cos(a)) + (0.0008 * i if bitten else 0.0)
		var d := r * (cos(a) if bitten else 1.0 - sin(a))
		out.append([y, float(left.call(y)) + d, float(right.call(y)) - d])
	var m := maxi(1, ceili((y1 - y0 - 2.0 * r) / step))
	for i in range(1, m):
		var y := lerpf(y0 + r, y1 - r, float(i) / m)
		out.append([y, float(left.call(y)), float(right.call(y))])
	for i in range(n, -1, -1):
		var a := PI * 0.5 * i / n
		var y := y1 - r * (sin(a) if bitten else 1.0 - cos(a)) - (0.0008 * i if bitten else 0.0)
		var d := r * (cos(a) if bitten else 1.0 - sin(a))
		out.append([y, float(left.call(y)) + d, float(right.call(y)) - d])
	return out


# An opening with a flat arch over it.
static func _arched(y0: float, y1: float, u0: float, u1: float, rise: float) -> Array:
	var c := (u0 + u1) * 0.5
	var w := (u1 - u0) * 0.5
	var out := [[y0, u0 + 0.02, u1 - 0.02], [y0 + 0.02, u0, u1]]
	for i in 6:
		var a := PI * 0.5 * i / 5.0
		out.append([y1 - rise * (1.0 - sin(a)), c - w * cos(a), c + w * cos(a)])
	return out


# A shape's outline, against the clock as seen from outside: [places, which way each looks].
static func _loop(f: int, rows: Array, out := 0.0) -> Array:
	var q := []
	for r: Array in rows:
		q.append(Vector2(r[2], r[0]))
	for i in range(rows.size() - 1, -1, -1):
		q.append(Vector2(rows[i][1], rows[i][0]))
	var keep := []
	for i in q.size():
		if (q[i] as Vector2).distance_to(q[(i + 1) % q.size()]) > 0.002:
			keep.append(q[i])
	var y: float = rows[0][0]
	if (_on(f, 0.1, y) - _on(f, 0.0, y)).dot(Vector3.UP.cross(_way(f))) < 0.0:
		keep.reverse()
	return [keep.map(func(p: Vector2) -> Vector3: return _on(f, p.x, p.y, out)), keep.map(func(p: Vector2) -> Vector3: return _face(f, p.y))]


# What fills a shape, `lift` off the skin.
static func _field(st: SurfaceTool, f: int, rows: Array, lift: float, col: Color, seed := 0.1) -> void:
	MS._sheet(st, rows.size() - 1, 1, func(i: int, j: int) -> Array:
		var y: float = rows[i][0]
		var u: float = rows[i][1 + j]
		return [_on(f, u, y, lift), col, Vector2(y, u)], _face(f, float(rows[rows.size() / 2][0])), seed)


# The same of n upright boards, each its own tone, a groove between them (its outer edges lie under the frame).
static func _boards(k: Dictionary, f: int, rows: Array, lift: float, n: int, seed: float) -> void:
	var st := FK.s(k, "x_lacquer")
	var out := _face(f, float(rows[rows.size() / 2][0]))
	for b in n:
		var sd := MS._h(b, seed)
		var c := SLATE.lightened(0.16 * (sd - 0.5)) if sd > 0.5 else SLATE.darkened(0.4 * (0.5 - sd))
		var left := 0.003 if b > 0 else 0.0
		var right := -0.003 if b < n - 1 else 0.0
		for e: Array in [[0.0, 0.0, left, 0.0], [0.0, left, right, 1.0], [1.0, right, 0.0, 0.0]]:   # (its two rounded edges, its face)
			if e[1] == e[2] and float(e[3]) < 0.5:
				continue
			MS._sheet(st, rows.size() - 1, 1, func(i: int, j: int) -> Array:
				var y: float = rows[i][0]
				var w: float = (float(rows[i][2]) - float(rows[i][1])) / n
				var face: bool = float(e[3]) > 0.5
				var u: float = float(rows[i][1]) + w * (b + (float(j) if face else float(e[0]))) + float(e[1 + j])
				var low: bool = not face and e[1 + j] == 0.0
				return [_on(f, u, y, lift - (0.004 if low else 0.0)), _al(c.darkened(0.5) if low else c, 0.4 if low else 1.0), Vector2(y + b, u)], out, sd)


# A molding run along pts (nrm: which way each looks): prof [across, up, brightness or a color], from its left over the top. Sharp
# turns are mitered; closed: round and back to the first.
static func _run(st: SurfaceTool, pts: Array, nrm: Array, prof: Array, closed := false, col = null, seed := 0.1) -> void:
	var m := pts.size()
	var last := m if closed else m - 1
	var rings := []
	var sides := []
	var parts := [0]
	var run := 0.0
	for i in last + 1:
		var p: Vector3 = pts[i % m]
		var a: Vector3 = (p - (pts[(i + m - 1) % m] as Vector3)).normalized() if closed or i > 0 else Vector3.ZERO
		var b: Vector3 = ((pts[(i + 1) % m] as Vector3) - p).normalized() if closed or i < last else a
		if a == Vector3.ZERO:
			a = b
		var t := (a + b).normalized()
		var n: Vector3 = nrm[i % m]
		var s := t.cross(n).normalized()
		var turn := (a - b).normalized() if a.dot(b) < 0.9999 else Vector3.ZERO
		var over := 1.0 / maxf(t.dot(a), 0.45) - 1.0
		if i > 0:
			run += p.distance_to(pts[i - 1])
		var ring := []
		for e: Array in prof:
			var o := s * float(e[0]) + n * float(e[1])
			o += turn * o.dot(turn) * over
			var c: Color = _al(col, e[2]) if col is Color else (e[2] if e[2] is Color else _g(e[2]))
			ring.append([p + o, c, Vector2(run, e[0])])
		rings.append(ring)
		sides.append([s, n, t])
		if i > 0 and i < last and a.dot(b) < 0.8:
			parts.append(i)
	parts.append(last)
	for q in parts.size() - 1:
		FK.grp(st, seed)
		for i in range(parts[q], parts[q + 1]):
			for j in prof.size() - 1:
				var out: Vector3 = (sides[i][0] as Vector3) * (float(prof[j][1]) - float(prof[j + 1][1])) + (sides[i][1] as Vector3) * (float(prof[j + 1][0]) - float(prof[j][0]))
				FK.quad(st, rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1], out)
	if closed:
		return
	for e: int in [0, last]:
		FK.grp(st, seed)
		for j in range(1, prof.size() - 1):
			FK.tri(st, rings[e][0], rings[e][j], rings[e][j + 1], (sides[e][2] as Vector3) * (-1.0 if e == 0 else 1.0))


# A band round something with flat sides: ring.call(o, y) its corners, rows [o, y, brightness or a color, a sharp edge?] from the bottom
# up. seed 1 and over: a strap with a vine cut in it. gap: left out of the two long sides that far each way (the doors). ends: its first
# and third side in the dark (the joint beside a door).
static func _band(st: SurfaceTool, ring: Callable, rows: Array, seed := 0.1, gap := 0.0, ends := false) -> void:
	var rings := rows.map(func(r: Array) -> Array: return ring.call(r[0], r[1]))
	var n: int = (rings[0] as Array).size()
	var mid := Vector3.ZERO
	for p: Vector3 in rings[0]:
		mid += p / n
	for i in n:
		var spans := [[0.0, 1.0]]
		var dim := ends and i % 2 == 0
		var a0: Vector3 = rings[0][i]
		var b0: Vector3 = rings[0][(i + 1) % n]
		if gap > 0.0 and absf(a0.x - b0.x) < 0.01:
			var g := gap / absf(a0.z - b0.z)
			spans = [[0.0, 0.5 - g], [0.5 + g, 1.0]]
		var face := (b0 - a0).cross(Vector3.UP).normalized()
		if face.dot((a0 + b0) * 0.5 - mid) < 0.0:
			face = -face
		for sp: Array in spans:
			FK.grp(st, seed)
			for j in rows.size() - 1:
				if j > 0 and (rows[j] as Array).size() > 3:
					FK.grp(st, seed)
				var q := []
				for e: Array in [[j, 0], [j, 1], [j + 1, 1], [j + 1, 0]]:
					var r: Array = rows[e[0]]
					var t: float = sp[e[1]]
					var p := (rings[e[0]][i] as Vector3).lerp(rings[e[0]][(i + 1) % n], t)
					var v: float = lerpf(-1.0, 1.0, float(e[0]) / (rows.size() - 1)) if seed >= 1.0 else float(r[1])
					q.append([p, (r[2] if r[2] is Color else _g(r[2])).darkened(0.35 if dim else 0.0), Vector2(a0.distance_to(b0) * t, v)])
				FK.quad(st, q[0], q[1], q[2], q[3], face * (float(rows[j + 1][1]) - float(rows[j][1])) - Vector3.UP * (float(rows[j + 1][0]) - float(rows[j][0])))


# A squared timber through pts, w and h its half sizes (w towards `side`; a number, or one for each), its cut edges gilded.
static func _timber(k: Dictionary, pts: Array, w, h, side: Vector3, col := RED, r := 0.009, gilt := true, bucket := "x_lacquer") -> void:
	var m := pts.size()
	var rings := []
	var run := 0.0
	var out := []
	for i in m:
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var s := (side - t * side.dot(t)).normalized()
		var u := s.cross(t)
		var a: float = w[i] if w is Array else w
		var b: float = h[i] if h is Array else h
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var ring := []
		for q: Array in [[a - r, -b], [a, r - b], [a, b - r], [a - r, b], [r - a, b], [-a, b - r], [-a, r - b], [r - a, -b]]:
			ring.append([(pts[i] as Vector3) + s * float(q[0]) + u * float(q[1]), Vector2(run, float(q[0]) + float(q[1]))])
		rings.append(ring)
		out.append([s, u])
	for j in 8:
		var edge := j % 2 == 0
		var st := FK.s(k, "x_gilt" if edge and gilt else bucket)
		var c := _g(0.8) if edge and gilt else (_al(col, 0.45) if edge else _al(col, 1.0))
		FK.grp(st, 0.2)
		var a := PI * 0.25 * (j - 1)
		for i in m - 1:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, (j + 1) % 8], [i, (j + 1) % 8]]:
				q.append([rings[e[0]][e[1]][0], c, rings[e[0]][e[1]][1]])
			FK.quad(st, q[0], q[1], q[2], q[3], (out[i][0] as Vector3) * cos(a) + (out[i][1] as Vector3) * sin(a))
	for e: int in [0, m - 1]:
		var st := FK.s(k, bucket)
		var o: Vector3 = (pts[0] - pts[1]) if e == 0 else (pts[m - 1] - pts[m - 2])
		FK.grp(st, 0.3)
		var q: Array = (rings[e] as Array).map(func(p: Array) -> Array: return [p[0], _al(col.darkened(0.15), 1.0), p[1]])
		for j in range(1, 7):
			FK.tri(st, q[0], q[j], q[j + 1], o)


# A block, full size s, its edges cut off by r (in bucket eb, if it is given: gilded edges).
static func _brick(k: Dictionary, b: String, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), eb := "", ecol := Color.WHITE) -> void:
	var h := s * 0.5
	var st := FK.s(k, b)
	var se := FK.s(k, eb if eb != "" else b)
	var ce := ecol if eb != "" else _al(col, 0.4 if b == "x_lacquer" else col.a)
	var long := s.max_axis_index()
	var at := func(sg: Vector3, ax: int, color: Color) -> Array:
		var p := sg * (h - Vector3.ONE * r)
		p[ax] = sg[ax] * h[ax]
		return [c + bas * p, color, Vector2(p[long], p[(long + 1) % 3] + p[(long + 2) % 3])]
	for ax in 3:
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for d: float in [-1.0, 1.0]:
			var q := []
			for e: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var sg := Vector3.ZERO
				sg[ax] = d
				sg[u] = e[0]
				sg[w] = e[1]
				q.append(at.call(sg, ax, col))
			var o := Vector3.ZERO
			o[ax] = d
			FK.grp(st, 0.35)
			FK.quad(st, q[0], q[1], q[2], q[3], bas * o)
			for d2: float in [-1.0, 1.0]:   # (the edge between u and w, along ax)
				var a := Vector3.ZERO
				a[u] = d
				a[w] = d2
				var lo := a
				lo[ax] = -1.0
				var hi := a
				hi[ax] = 1.0
				FK.grp(se, 0.35)
				FK.quad(se, at.call(lo, u, ce), at.call(hi, u, ce), at.call(hi, w, ce), at.call(lo, w, ce), bas * a)
	for i in 8:
		var sg := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		FK.grp(se, 0.35)
		FK.tri(se, at.call(sg, 0, ce), at.call(sg, 1, ce), at.call(sg, 2, ce), bas * sg)


# A smooth line through pts, n steps a stretch.
static func _soft(pts: Array, n := 4) -> Array:
	var out := []
	var m := pts.size()
	for i in m - 1:
		for j in n:
			out.append(pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, m - 1)], float(j) / n))
	out.append(pts[m - 1])
	return out


# A line with only the points it needs: one wherever it has turned by `turn` since the last, or run 0.16 m.
static func _even(pts: Array, turn: float) -> Array:
	var out := [pts[0]]
	var from: Vector3 = (pts[1] - pts[0] as Vector3).normalized()
	for i in range(1, pts.size() - 1):
		var d: Vector3 = (pts[i + 1] - pts[i] as Vector3).normalized()
		if d.angle_to(from) > turn or (pts[i] as Vector3).distance_to(out[-1]) > 0.16:
			out.append(pts[i])
			from = d
	out.append(pts[-1])
	return out


# A scroll from the eye at a to the eye at b: it unwinds from the first by t0 radians, bends by bow, and winds up again by t1 (minus:
# the other way round). wind: how much of it the two spirals take. [Vector2, how far along 0..1].
static func _curl(a: Vector2, b: Vector2, t0: float, t1: float, bow := 0.0, wind := Vector2(0.32, 0.32), fine := 0.62) -> Array:
	var raw := [Vector2.ZERO]
	var head := []
	var n := 240
	for i in n:
		var t := (i + 0.5) / n
		var th := bow * (clampf((t - wind.x) / (1.0 - wind.x - wind.y), 0.0, 1.0) - 0.5)
		th -= t0 * (1.0 - log(1.0 + minf(t / wind.x, 1.0) * 5.0) / log(6.0))
		th += t1 * (1.0 - log(1.0 + minf((1.0 - t) / wind.y, 1.0) * 5.0) / log(6.0))
		head.append(th)
		raw.append((raw[i] as Vector2) + Vector2(cos(th), sin(th)) / n)
	var whole: Vector2 = raw[n]
	var turn := (b - a).angle() - whole.angle()
	var s := a.distance_to(b) / whole.length()
	var out := [[a, 0.0]]
	var from: float = head[0]
	var since := 0
	for i in range(1, n):
		if absf(float(head[i]) - from) > fine or i - since > 40:
			out.append([a + (raw[i] as Vector2).rotated(turn) * s, float(i) / n])
			from = head[i]
			since = i
	out.append([b, 1.0])
	return out


# A scroll cut in relief: lay.call(place, how high) puts it on what it lies on. w its half width, h its height, both least at its eyes.
# round: it stands free, so it has a back (flat, as a carver leaves it).
static func _relief(st: SurfaceTool, lay: Callable, line: Array, w: float, h: float, round := false, ends := Vector2(0.4, 0.4), eyes := [0, 1], seed := 0.2) -> void:
	var m := line.size()
	var rings := []
	for i in m:
		var p: Vector2 = line[i][0]
		var t := ((line[mini(i + 1, m - 1)][0] as Vector2) - (line[maxi(i - 1, 0)][0] as Vector2)).normalized()
		var s := Vector2(t.y, -t.x)
		var f: float = line[i][1]
		var big := lerpf(lerpf(ends.x, ends.y, f), 1.0, pow(sin(PI * f), 0.7))
		var ring := [[lay.call(p - s * w * big, 0.0 if round else -0.002), _g(0.12), Vector2(f, -1)], [lay.call(p, h * lerpf(big, 1.0, 0.4)), _g(1.0), Vector2(f, 0)], [lay.call(p + s * w * big, 0.0 if round else -0.002), _g(0.12), Vector2(f, 1)]]
		if round:
			ring.append(ring[0])
		rings.append(ring)
	FK.grp(st, seed)
	var up: Vector3 = lay.call(line[0][0], 1.0) - lay.call(line[0][0], 0.0)
	for i in m - 1:
		for j in (3 if round else 2):
			if j == 2:
				FK.grp(st, seed)
			FK.quad(st, rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1], -up if j == 2 else up)
	for q: int in eyes:
		var e := q * (m - 1)
		var r := w * (ends.x if e == 0 else ends.y) * 1.9
		_boss(st, lay.call(line[e][0], -0.001), up, r, h * 1.15 + 0.001)
		if round:
			_boss(st, lay.call(line[e][0], 0.001), -up, r, h * 0.4)


# A round boss, r wide each way and h high.
static func _boss(st: SurfaceTool, at: Vector3, d: Vector3, r: float, h: float, n := 6) -> void:
	FK.into(st, Transform3D(MS._to(d), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r, 0.0, _g(0.15)], [r * 0.72, h * 0.75, _g(0.85)], [0.0, h, _g(1.0)]], n, 0.3))


# A leaf cut in relief from `a` along `d`, l long, w its half width, h high along its ridge: pointed, deep at its edges.
static func _leaf(st: SurfaceTool, lay: Callable, a: Vector2, d: Vector2, l: float, w: float, h: float, bend := 0.0, rows := 4) -> void:
	var s := Vector2(-d.y, d.x)
	var up: Vector3 = lay.call(a, 1.0) - lay.call(a, 0.0)
	MS._sheet(st, rows, 2, func(i: int, j: int) -> Array:
		var t := float(i) / rows
		var wide := w * maxf(sin(PI * pow(0.1 + 0.9 * t, 0.72)), 0.0)
		var p := a + d * l * t + s * (wide * (j - 1.0) + bend * l * t * t)
		return [lay.call(p, h * (0.45 + 1.1 * t - 1.25 * t * t) if j == 1 else -0.002), _g(1.0 - 0.45 * absf(t - 0.6) if j == 1 else 0.08), p], up, 0.4)


# A spray of n leaves from one place, the middle one along d.
static func _palm(st: SurfaceTool, lay: Callable, a: Vector2, d: Vector2, l: float, w: float, h: float, n := 5, spread := 0.55) -> void:
	for i in n:
		var q := i - (n - 1) * 0.5
		var turned := d.rotated(q * spread)
		_leaf(st, lay, a, turned, l * (1.0 - 0.13 * absf(q) - 0.02 * q * q), w, h * (1.0 - 0.12 * absf(q)), signf(q) * 0.12, 4 if q == 0.0 else 3)


# A petal that stands free: round, so that it has a back.
static func _petal(st: SurfaceTool, lay: Callable, a: Vector2, d: Vector2, l: float, w: float, h: float) -> void:
	FK.sweep(st, [lay.call(a, 0.0), lay.call(a + d * l * 0.62, h * 0.2), lay.call(a + d * l, 0.0)], [Vector2(w * 0.4, h * 0.5), Vector2(w, h), Vector2(0.003, 0.003)], [_g(0.15), _g(1.0), _g(0.9)], 4, 0.2, lay.call(a + Vector2(-d.y, d.x), 0.0) - lay.call(a, 0.0), false)


# A flat bar bent through pts: w wide along `side` (half; a number or one for each), th thick (half).
static func _ribbon(st: SurfaceTool, pts: Array, side: Vector3, w, th, face, edge: Color, seed := 0.2) -> void:
	var m := pts.size()
	var rings := []
	var ns := []
	var run := 0.0
	for i in m:
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var n := t.cross(side).normalized()
		var s := n.cross(t)
		var a: float = w[i] if w is Array else w
		var b: float = th[i] if th is Array else th
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var ring := []
		for q: Array in [[-a, -b], [a, -b], [a, b], [-a, b]]:
			ring.append([(pts[i] as Vector3) + s * float(q[0]) + n * float(q[1]), Vector2(run, q[0])])
		rings.append(ring)
		ns.append([-n, s, n, -s])
	for j in 4:
		FK.grp(st, seed)
		var c: Color = edge if j % 2 else face
		for i in m - 1:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, (j + 1) % 4], [i, (j + 1) % 4]]:
				q.append([rings[e[0]][e[1]][0], c, rings[e[0]][e[1]][1]])
			FK.quad(st, q[0], q[1], q[2], q[3], (ns[i][j] as Vector3) + ns[i + 1][j])
	for e: int in [0, m - 1]:
		var q: Array = (rings[e] as Array).map(func(p: Array) -> Array: return [p[0], edge, p[1]])
		FK.grp(st, seed)
		FK.quad(st, q[0], q[1], q[2], q[3], (pts[0] - pts[1]) if e == 0 else (pts[m - 1] - pts[m - 2]))


# A turned gilt thing on `at`, along d: [radius, height, brightness or a color] (left out: between its neighbors').
static func _gilt_turn(k: Dictionary, at: Vector3, d: Vector3, prof: Array, n: int, bucket := "x_gilt") -> void:
	var full := []
	for i in prof.size():
		var e: Array = prof[i]
		if e.size() > 2:
			full.append([e[0], e[1], e[2] if e[2] is Color else _g(e[2])])
			continue
		var j := i
		while (prof[j] as Array).size() < 3:
			j += 1
		var from: Color = full[i - 1][2]
		var to: Color = prof[j][2] if prof[j][2] is Color else _g(prof[j][2])
		full.append([e[0], e[1], from.lerp(to, 1.0 / (j - i + 1))])
	MS._turn(FK.s(k, bucket), Transform3D(MS._to(d), at), full, n, 0.3)


# ---------------------------------------------------------------- the body

static func _shell(k: Dictionary) -> void:
	var red := FK.s(k, "x_lacquer")
	for f in 8:
		var rows := []
		for b: Array in BODY:
			if float(b[0]) <= WAIST:
				rows.append([b[0], -_half(f, b[0]), _half(f, b[0])])
		_field(red, f, rows, 0.0, RED_D)
		if f > 3:
			_field(red, f, [[WAIST, -_half(f, WAIST), _half(f, WAIST)], [EAVES, -_half(f, EAVES), _half(f, EAVES)]], 0.0, RED_D)
	var ring := _ring8(0.62, 0.0, 0.62)
	FK.grp(red)
	for i in range(1, 7):
		FK.tri(red, [ring[0], DARK, Vector2.ZERO], [ring[i], DARK, Vector2.ZERO], [ring[i + 1], DARK, Vector2.ZERO], Vector3.DOWN)
	# the two ends: a wide window each
	for f: int in [2, 3]:
		var win := _arched(1.405, 1.87, -0.36, 0.36, 0.075)
		var lo := func(y: float) -> float: return -_half(f, y)
		var hi := func(y: float) -> float: return _half(f, y)
		_round_it(red, f, WAIST, EAVES, lo, hi, win, 0.0)
		_window(k, f, win, 0.0, 3)
		for sg: float in [-1.0, 1.0]:   # slate panels beside it
			var l := func(y: float) -> float: return 0.428 if sg > 0.0 else 0.022 - _half(f, y)
			var r := func(y: float) -> float: return _half(f, y) - 0.022 if sg > 0.0 else -0.428
			_panel(k, f, _shape(1.375, 1.895, l, r, 0.028, true, 2, 1.0), 2, 0.3 + sg)
		var edge := func(s: float) -> Callable: return func(y: float) -> float: return s * (_half(f, y) - 0.035)
		var low := _shape(0.735, 1.222, edge.call(-1.0), edge.call(1.0), 0.05, true, 3, 0.13)
		_field(red, f, low, 0.006, RED)
		_frame(k, f, low)
	# the quarters: a window over a belly of boards
	for f in 2:
		for sg: float in [-1.0, 1.0]:
			var win := _arched(1.405, 1.87, 0.405 if sg > 0.0 else -0.775, 0.775 if sg > 0.0 else -0.405, 0.065)
			var lo := func(y: float) -> float: return DOOR_W - 0.01 if sg > 0.0 else -_half(f, y)
			var hi := func(y: float) -> float: return _half(f, y) if sg > 0.0 else 0.01 - DOOR_W
			_round_it(red, f, WAIST, EAVES, lo, hi, win, 0.0)
			_window(k, f, win, 0.0, 2)
			var l := func(y: float) -> float: return DOOR_W + 0.034 if sg > 0.0 else 0.03 - _half(f, y)
			var r := func(y: float) -> float: return _half(f, y) - 0.03 if sg > 0.0 else -DOOR_W - 0.034
			_panel(k, f, _shape(0.735, 1.222, l, r, 0.045, true, 3, 0.13), 4, 0.2 + f + sg * 0.4)
			_sprig(k, f, sg)


# A panel of boards in its gilt frame.
static func _panel(k: Dictionary, f: int, rows: Array, n: int, seed: float) -> void:
	_boards(k, f, rows, 0.006, n, seed)
	_frame(k, f, rows)


static func _frame(k: Dictionary, f: int, rows: Array, lift := 0.0, prof := BEAD) -> void:
	var l := _loop(f, rows, lift)
	_run(FK.s(k, "x_gilt"), l[0], l[1], prof, true)


# The skin round an opening, from y0 to y1 and from lo to hi.
static func _round_it(st: SurfaceTool, f: int, y0: float, y1: float, lo: Callable, hi: Callable, win: Array, lift: float) -> void:
	var m := win.size() - 1
	var at := func(u: float, y: float) -> Array: return [_on(f, u, y, lift), RED, Vector2(y, u)]
	var out := _face(f, 1.6)
	MS._sheet(st, m, 1, func(i: int, j: int) -> Array: return at.call(lo.call(win[i][0]) if j == 0 else win[i][1], win[i][0]), out)
	MS._sheet(st, m, 1, func(i: int, j: int) -> Array: return at.call(hi.call(win[i][0]) if j == 0 else win[i][2], win[i][0]), out)
	MS._sheet(st, 1, 3, func(i: int, j: int) -> Array:
		var y: float = win[0][0] if i == 1 else y0
		return at.call([lo.call(y), win[0][1], win[0][2], hi.call(y)][j], y), out)
	MS._sheet(st, 1, 2, func(i: int, j: int) -> Array:
		var y: float = win[m][0] if i == 0 else y1
		return at.call([lo.call(y), win[m][1], hi.call(y)][j], y), out)


# What is in an opening: its molded frame, a pane, two curtains all but drawn, a scalloped valance with a tassel, and the dark behind.
static func _window(k: Dictionary, f: int, win: Array, lift: float, scallops: int) -> void:
	var red := FK.s(k, "x_lacquer")
	var l := _loop(f, win, lift)
	_run(red, l[0], l[1], [[0.0, -0.072, 0.9], [0.0, -0.008, 0.9]], true, RED_D)
	_run(FK.s(k, "x_gilt"), l[0], l[1], [[0.0015, -0.013, 0.1], [-0.003, 0.006, 0.7], [0.005, 0.013, 1.0], [0.013, -0.003, 0.05]], true)
	_run(red, l[0], l[1], [[0.011, -0.002, 0.7], [0.017, 0.014, 0.8], [0.03, 0.016, 0.7], [0.036, -0.004, 1.0]], true, RED)
	var m := win.size() - 1
	var y0: float = win[0][0]
	var ys: float = win[2][0]
	var u0: float = win[2][1]
	var u1: float = win[2][2]
	var uc := (u0 + u1) * 0.5
	var out := _face(f, 1.6)
	_field(red, f, [[y0 - 0.01, u0 - 0.01, u1 + 0.01], [float(win[m][0]) + 0.01, u0 - 0.01, u1 + 0.01]], lift - 0.07, DARK)
	# (the pane bows out a little: a flat one mirrors the sky all over at once. Its rim is let into the frame.)
	var pane := [win[0], win[2], win[4], win[m]]
	MS._sheet(FK.s(k, "x_glass"), 3, 4, func(i: int, j: int) -> Array:
		var q := j * 0.5 - 1.0
		var u := uc + (float(pane[i][2]) - uc + 0.012) * q
		return [_on(f, u, float(pane[i][0]) + (0.008 if i == 3 else (-0.006 if i == 0 else 0.0)), lift - 0.028 + 0.055 * (u1 - u0) * (1.0 - q * q)), Color(0.1, 0.12, 0.13, 0.08), Vector2(u, i)], out, 0.3)
	var n := 4 * roundi((u1 - u0) / 0.145)
	for sg: float in [-1.0, 1.0]:
		var from := u1 + 0.003 if sg > 0.0 else u0 - 0.003
		MS._sheet(FK.s(k, "x_damask"), 2, n, func(i: int, j: int) -> Array:
			var t := float(j) / n
			var y := lerpf(y0 - 0.008, ys + 0.02, i * 0.5)
			var u := lerpf(from, uc + sg * [0.03, 0.013, 0.004][i], t)
			var fold := sin(PI * 0.5 * j + 0.4)
			return [_on(f, u, y, lift - 0.05 + 0.0105 * fold), CLOTH.darkened(0.3 - 0.25 * fold), Vector2(u * 1.7, y)], out, 0.3 + 0.1 * sg)
	var c := 4 * scallops
	var hem := func(j: int) -> float: return ys - 0.028 - 0.034 * sin(PI * (j % 4) / 4.0)
	var deep := func(j: int, i: int) -> float: return lift - 0.031 + 0.006 * sin(PI * (j % 4) / 4.0) * (1.0 - i * 0.25)
	var arch := [2, 4, m]
	MS._sheet(FK.s(k, "x_damask"), 3, c, func(i: int, j: int) -> Array:
		var r: Array = win[arch[maxi(i - 1, 0)]]
		var u := lerpf(r[1], r[2], float(j) / c)
		var y: float = hem.call(j) if i == 0 else float(r[0])
		return [_on(f, u, y, deep.call(j, i)), CLOTH.darkened(0.12 if i else 0.0), Vector2(u, y * 1.3)], out, 0.6)
	for e: Array in [["x_galloon", 0.0135, 0.0, 0.0048], ["x_bullion", 0.0015, -0.028, 0.0008]]:
		var lace: bool = e[0] == "x_galloon"
		MS._sheet(FK.s(k, e[0]), 1, c, func(i: int, j: int) -> Array:
			var u := lerpf(u0, u1, float(j) / c)
			return [_on(f, u, float(hem.call(j)) + float(e[2 - i]), float(deep.call(j, 0)) + float(e[3])), LACE if lace else _al(LACE.darkened(0.28 * (1 - i)), 0.1), Vector2(u, i * 2.0 - 1.0) if lace else Vector2(u * 62.0, 0.03 * i)], out, 0.2)
	for j in range(1, scallops):
		_tassel(k, _on(f, lerpf(u0, u1, float(j) / scallops), hem.call(0), lift - 0.027))


static func _tassel(k: Dictionary, at: Vector3, s := 1.0) -> void:
	var g := _al(LACE, 0.08)
	FK.into(FK.s(k, "x_bullion"), Transform3D(Basis().scaled(Vector3(s, s, s)), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0, -0.074, g.darkened(0.5)], [0.0125, -0.073, g.darkened(0.2)], [0.005, -0.027, g.darkened(0.35)], [0.0105, -0.013, g.lightened(0.1)], [0.0, 0.004, g]], 7, 0.4))


# Two little scrolls and a spray of leaves in a quarter panel's upper corner, by the door, and one low down.
static func _sprig(k: Dictionary, f: int, sg: float) -> void:
	var st := FK.s(k, "x_gilt")
	var lay := func(p: Vector2, h: float) -> Vector3: return _on(f, sg * p.x, p.y, 0.006 + h)
	var c := (DOOR_W + _half(f, 1.1)) * 0.5
	for s: float in [-1.0, 1.0]:
		_relief(st, lay, _curl(Vector2(c + s * 0.025, 1.158), Vector2(c + s * 0.125, 1.148), s * 3.2, -s * 5.2, 0.0, Vector2(0.3, 0.42)), 0.0095, 0.012, false, Vector2(0.4, 0.4), [1])
	_palm(st, lay, Vector2(c, 1.185), Vector2(0, -1), 0.13, 0.017, 0.013, 5, 0.42)
	_palm(st, lay, Vector2(c - 0.02, 0.775), Vector2(0, 1), 0.075, 0.013, 0.011, 3, 0.6)


# A door, shut: its own skin a little proud, a window, a panel with the arms on it, hinges in front and a handle behind.
static func _door(k: Dictionary, f: int) -> void:
	var red := FK.s(k, "x_lacquer")
	var gt := FK.s(k, "x_gilt")
	var out := _way(f)
	var side := func(s: float) -> Callable: return func(_y: float) -> float: return s * DOOR_W
	var whole := _shape(0.765, 1.932, side.call(-1.0), side.call(1.0), 0.06, false, 3, 0.09).filter(func(r: Array) -> bool: return float(r[0]) < 1.8)
	whole.append([1.932, -DOOR_W, DOOR_W])
	var low := []
	for r: Array in whole:
		if float(r[0]) < WAIST:
			low.append(r)
	low.append([WAIST, -DOOR_W, DOOR_W])
	_field(red, f, low, DOOR, RED)
	var win := _arched(1.405, 1.87, -0.222, 0.222, 0.075)
	var hi := func(_y: float) -> float: return DOOR_W
	var lo := func(_y: float) -> float: return -DOOR_W
	_round_it(red, f, WAIST, 1.932, lo, hi, win, DOOR)
	_window(k, f, win, DOOR, 2)
	var l := _loop(f, whole, 0.0)
	_run(red, l[0], l[1], [[-0.004, DOOR, 0.6], [0.0, DOOR - 0.004, 0.5], [0.0, -0.006, 1.0]], true, RED_D)
	var inner := _shape(0.777, 1.908, func(_y: float) -> float: return 0.013 - DOOR_W, func(_y: float) -> float: return DOOR_W - 0.013, 0.05, false, 3, 0.12)
	_frame(k, f, inner, DOOR, THIN)
	# the panel and the arms
	var rows := _shape(0.815, 1.228, func(_y: float) -> float: return -0.268, func(_y: float) -> float: return 0.268, 0.05, true, 3, 0.16)
	_field(red, f, rows, DOOR + 0.006, RED.lightened(0.03))
	_frame(k, f, rows, DOOR)
	_arms(k, f)
	# its share of the rail at the waist
	var x := float(_hold(WAIST)[0]) + DOOR
	_rail(k, func(o: float, y: float) -> Array: return _ring4(Vector3(out.x * (x - 0.03), 0, 0), 0.03 + o, DOOR_W + 0.0015, y), 0.0, true)
	# three hinges, the handle on its rose
	for y: float in [0.86, 1.13, 1.7]:
		_gilt_turn(k, _on(f, DOOR_W + 0.002, y - 0.03, 0.011), Vector3.UP, [[0.0, -0.012, 0.6], [0.0095, 0.0, 0.7], [0.0095, 0.06, 0.8], [0.0, 0.072, 1.0]], 7)
	var at := Vector3(out.x * (x + 0.03), WAIST, -0.268)
	_gilt_turn(k, at, out, [[0.027, -0.004, 0.2], [0.025, 0.007, 1.0], [0.0085, 0.015, 0.3], [0.0085, 0.03, 0.8], [0.013, 0.036, 1.0], [0.0, 0.044, 1.0]], 10)
	FK.sweep(gt, [at + out * 0.028 + Vector3(0, 0, -0.004), at + out * 0.031 + Vector3(0, -0.002, 0.03), at + out * 0.03 + Vector3(0, -0.009, 0.062), at + out * 0.033 + Vector3(0, -0.004, 0.09)], [0.0065, 0.0065, 0.0055, 0.009], [_g(0.5), _g(0.9), _g(0.8), _g(1.0)], 6, 0.3)


# A gold halo over a pair of horns, on a night-blue shield between two scrolls.
static func _arms(k: Dictionary, f: int) -> void:
	var gt := FK.s(k, "x_gilt")
	var base := DOOR + 0.006
	var c := 1.03
	var lay := func(p: Vector2, h: float) -> Vector3: return _on(f, p.x, c + p.y, base + h)
	var rows := [[c - 0.154, -0.002, 0.002]]
	for e: Vector2 in [Vector2(0.03, -0.141), Vector2(0.06, -0.119), Vector2(0.086, -0.088), Vector2(0.105, -0.045), Vector2(0.112, 0.0), Vector2(0.109, 0.055), Vector2(0.104, 0.085), Vector2(0.118, 0.115), Vector2(0.098, 0.127), Vector2(0.045, 0.1271)]:
		rows.append([c + e.y, -e.x, e.x])
	MS._sheet(FK.s(k, "x_lacquer"), rows.size() - 1, 4, func(i: int, j: int) -> Array:
		var q := j * 0.5 - 1.0
		var w: float = rows[i][2]
		return [_on(f, w * q, rows[i][0], base + 0.006 + 0.016 * (1.0 - q * q) * minf(w / 0.1, 1.0)), NIGHT, Vector2(w * q, rows[i][0])], _face(f, c), 0.4)
	var l := _loop(f, rows, base)
	_run(gt, l[0], l[1], [[-0.008, 0.003, 0.05], [-0.003, 0.0175, 1.0], [0.003, 0.0175, 1.0], [0.01, -0.003, 0.05]], true)
	var on := func(p: Vector2, h: float) -> Vector3: return lay.call(p, 0.018 + h)
	var ring := []
	for i in 21:
		var a := TAU * i / 20.0
		ring.append([Vector2(cos(a) * 0.052, 0.074 + sin(a) * 0.019), 0.5])
	_relief(gt, on, ring, 0.0072, 0.009, false, Vector2.ONE, [])
	for sg: float in [-1.0, 1.0]:
		var horn := _soft([Vector2(sg * 0.026, -0.086), Vector2(sg * 0.047, -0.062), Vector2(sg * 0.068, -0.03), Vector2(sg * 0.069, 0.005), Vector2(sg * 0.045, 0.04)], 4)
		FK.grp(gt, 0.2)
		var last := []
		for i in horn.size():   # ringed from its root to its middle, ending in a point
			var t := float(i) / (horn.size() - 1)
			var way: Vector2 = ((horn[mini(i + 1, horn.size() - 1)] as Vector2) - horn[maxi(i - 1, 0)]).normalized()
			var ridge := (1.07 if i % 2 else 0.92) if t < 0.62 else 1.0
			var w := lerpf(0.0205, 0.001, pow(t, 1.25)) * ridge
			var s := Vector2(way.y, -way.x) * w
			var q := [[on.call((horn[i] as Vector2) - s, -0.004), _g(0.1), Vector2(t, 0)], [on.call(horn[i], w * 0.95 + 0.002), _g(1.0 if i % 2 or t > 0.62 else 0.6), Vector2(t, 0.5)], [on.call((horn[i] as Vector2) + s, -0.004), _g(0.1), Vector2(t, 1)]]
			for j in (2 if i > 0 else 0):
				FK.quad(gt, last[j], q[j], q[j + 1], last[j + 1], _face(f, c))
			last = q
		FK.sweep(gt, [on.call(Vector2(sg * 0.009, -0.07), 0.002), on.call(Vector2(sg * 0.027, -0.086), 0.013), on.call(Vector2(sg * 0.045, -0.102), 0.002)], [0.005, 0.0075, 0.005], _g(1.0), 6, 0.2)   # (a collar at its root)
		_relief(gt, lay, _curl(Vector2(sg * 0.158, 0.075), Vector2(sg * 0.162, -0.09), sg * -5.2, sg * -5.2, sg * -0.9, Vector2(0.28, 0.28), 0.5), 0.0125, 0.014)
		for e: Vector2 in [Vector2(0.105, 0.99), Vector2(0.085, -0.99)]:   # leaves along its back
			_leaf(gt, lay, Vector2(sg * 0.222, signf(e.y) * 0.004), Vector2(sg * 0.14, e.y).normalized(), e.x, 0.0165, 0.0145, sg * signf(e.y) * 0.18)
	_palm(gt, lay, Vector2(0, 0.128), Vector2(0, 1), 0.052, 0.0105, 0.012, 3, 0.75)


# The rail round its waist: a red roll between two gilt beads.
static func _rail(k: Dictionary, ring: Callable, gap: float, ends := false) -> void:
	_band(FK.s(k, "x_gilt"), ring, [[-0.004, 1.254, 0.0], [0.013, 1.261, 0.8], [0.016, 1.27, 1.0], [0.007, 1.281, 0.1]], 0.2, gap, ends)
	_band(FK.s(k, "x_lacquer"), ring, [[0.004, 1.278, RED_D], [0.025, 1.285, RED], [0.032, 1.3, RED.lightened(0.05)], [0.025, 1.315, RED], [0.004, 1.322, RED_D]], 0.2, gap, ends)
	_band(FK.s(k, "x_gilt"), ring, [[0.007, 1.319, 0.1], [0.019, 1.328, 1.0], [0.014, 1.339, 0.8], [-0.004, 1.345, 0.0]], 0.2, gap, ends)


static func _moldings(k: Dictionary) -> void:
	var gt := FK.s(k, "x_gilt")
	_rail(k, func(o: float, y: float) -> Array: return _ring8(WAIST, o, y), DOOR_W - 0.004)
	# its foot
	_band(gt, func(o: float, y: float) -> Array: return _ring8(0.665, o, y), [[-0.03, 0.632, 0.0], [0.002, 0.637, 0.7], [0.017, 0.652, 1.0], [0.018, 0.667, 0.9], [0.0, 0.684, 0.05]], 0.2)
	# the cornice: a bead, a frieze with a vine cut in it, an ogee, a fillet
	var top := func(o: float, y: float) -> Array: return _ring8(EAVES, o, y)
	_band(gt, top, [[-0.006, 1.92, 0.0], [0.011, 1.926, 0.8], [0.013, 1.936, 1.0], [0.003, 1.945, 0.1]], 0.2)
	_band(gt, top, [[0.006, 1.942, _al(_g(0.75), 1.0)], [0.006, 1.99, _al(_g(0.75), 1.0)]], 1.3)
	_band(gt, top, [[0.0, 1.988, 0.0], [0.02, 1.994, 0.9], [0.022, 2.006, 0.35], [0.034, 2.022, 0.5], [0.058, 2.034, 0.9], [0.07, 2.04, 0.5, true], [0.07, 2.058, 1.0, true], [0.062, 2.062, 0.2], [0.078, 2.072, 0.9], [0.08, 2.086, 1.0], [0.066, 2.095, 0.7], [-0.04, 2.1, 0.3]], 0.2)


# The four cut corners: slate between two gilt beads, a carved bracket under the cornice, a string of husks down the belly.
static func _corners(k: Dictionary) -> void:
	var gt := FK.s(k, "x_gilt")
	for f in range(4, 8):
		for part: Array in [[0.7, 1.262, 0.065], [1.34, 1.925, 1.0]]:
			var e := func(s: float) -> Callable: return func(y: float) -> float: return s * (_half(f, y) - 0.006)
			_boards(k, f, _shape(part[0], part[1], e.call(-1.0), e.call(1.0), 0.002, false, 1, part[2]), 0.006, 1, 0.13 * f + float(part[0]))
			for s: float in [-1.0, 1.0]:
				var pts := []
				var nrm := []
				var n: int = 6 if float(part[0]) < 1.0 else 1
				for i in n + 1:
					var y := lerpf(part[0], part[1], float(i) / n)
					pts.append(_on(f, s * _half(f, y), y))
					nrm.append((_face(f, y) + _face((0 if _way(f).x > 0.0 else 1) if s * _way(f).x * _way(f).z < 0.0 else (2 if _way(f).z > 0.0 else 3), y)).normalized())
				_run(gt, pts, nrm, [[-0.009, -0.004, 0.05], [-0.004, 0.0085, 0.95], [0.004, 0.0085, 0.95], [0.009, -0.004, 0.05]])
		var lay := func(p: Vector2, h: float) -> Vector3: return _on(f, p.x, p.y, 0.004 + h)
		for i in 4:   # husks
			_palm(gt, lay, Vector2(0, 1.232 - 0.105 * i + 0.003 * i * i), Vector2(0, -1), 0.108 - 0.01 * i, 0.017 - 0.0015 * i, 0.017 - 0.0015 * i, 3, 0.36)
		_boss(gt, lay.call(Vector2(0, 1.24), 0.0), _face(f, 1.24), 0.017, 0.016, 8)
		# the bracket: from the side two rolls, solid to the wall behind it
		var w := _way(f)
		var across := Vector3(-w.z, 0, w.x)
		var line := [Vector2(-0.01, 1.917), Vector2(0.045, 1.919), Vector2(0.074, 1.907), Vector2(0.084, 1.882), Vector2(0.074, 1.855), Vector2(0.05, 1.825), Vector2(0.036, 1.785), Vector2(0.034, 1.745), Vector2(0.044, 1.722),
				Vector2(0.044, 1.7), Vector2(0.03, 1.684), Vector2(-0.01, 1.68)]
		var m := line.size()
		var wide := func(y: float) -> float: return lerpf(0.029, 0.044, clampf((y - 1.69) / 0.2, 0.0, 1.0))
		var place := func(q: Vector2) -> Vector3: return _on(f, 0.0, q.y) + w * q.x
		_ribbon(gt, line.map(place), across, line.map(func(q: Vector2) -> float: return wide.call(q.y)), 0.0035, _g(0.92), _g(0.6))
		for s: float in [-1.0, 1.0]:
			MS._sheet(gt, m - 1, 1, func(i: int, j: int) -> Array:
				var q: Vector2 = line[i]
				return [place.call(q if j == 0 else Vector2(-0.01, q.y)) + across * s * (float(wide.call(q.y)) - 0.006), _g(0.5 if j == 0 else 0.1), q], across * s, 0.3)
			for q: Array in [[Vector2(0.05, 1.885), 0.024], [Vector2(0.024, 1.704), 0.0145]]:   # (the eyes of the rolls)
				_boss(gt, (place.call(q[0]) as Vector3) + across * s * (float(wide.call((q[0] as Vector2).y)) - 0.0075), across * s, q[1], 0.012, 8)
		var front := func(q: Vector2, h: float) -> Vector3:   # (down its face)
			for i in m - 1:
				var a: Vector2 = line[i]
				var b: Vector2 = line[i + 1]
				if i > 1 and i < m - 2 and q.y <= a.y and q.y >= b.y:
					return place.call(Vector2(lerpf(a.x, b.x, (a.y - q.y) / (a.y - b.y)) + 0.003 + h, q.y)) + across * q.x
			return place.call(Vector2(0.03, q.y)) + across * q.x
		_palm(gt, front, Vector2(0, 1.9), Vector2(0, -1), 0.17, 0.02, 0.013, 3, 0.16)
		if f > 5:   # (in front the lanterns hang there)
			for i in 3:
				_palm(gt, lay, Vector2(0, 1.6 - 0.066 * i), Vector2(0, -1), 0.074 - 0.008 * i, 0.0125 - 0.0015 * i, 0.013, 3, 0.36)


# ---------------------------------------------------------------- on top

static func _roof(k: Dictionary) -> void:
	var gt := FK.s(k, "x_gilt")
	var h := _hold(EAVES)
	var at := func(t: float, a: float) -> Vector3:   # (t 0 at the eaves, 1 at the middle)
		var s := lerpf(1.0, 0.17, t)
		var p := 2.0 / lerpf(8.0, 5.0, t)
		return Vector3((float(h[0]) - 0.03) * s * signf(cos(a)) * pow(absf(cos(a)), p), 2.092 + 0.135 * (1.0 - pow(s, 2.3)), (float(h[1]) - 0.03) * s * signf(sin(a)) * pow(absf(sin(a)), p))
	MS._sheet(FK.s(k, "x_leather"), 5, 24, func(i: int, j: int) -> Array: return [at.call(i / 5.0, TAU * (j % 24) / 24.0), SLATE.darkened(0.55), Vector2(j, i)], Vector3.UP, 0.4)
	var deck := _ring8(EAVES, -0.02, 2.091)   # (what shows in the corners, between the hide and the cornice)
	FK.grp(FK.s(k, "x_lacquer"))
	for i in range(1, 7):
		FK.tri(FK.s(k, "x_lacquer"), [deck[0], RED_D, Vector2.ZERO], [deck[i], RED_D, Vector2(0, 1)], [deck[i + 1], RED_D, Vector2(1, 1)], Vector3.UP)
	for q in 4:   # a gilt rib up each hip
		var a := PI * 0.25 + PI * 0.5 * q
		var pts := []
		var nrm := []
		for i in 6:
			pts.append(at.call(i / 5.0, a))
			var d := (at.call(i / 5.0 + 0.01, a) - at.call(i / 5.0 - 0.01, a) as Vector3).normalized()
			nrm.append(d.cross(Vector3.UP).cross(d).normalized())
		_run(gt, pts, nrm, [[-0.016, -0.006, 0.05], [-0.007, 0.008, 0.9], [0.007, 0.008, 0.9], [0.016, -0.006, 0.05]])
	# the stepped base of the crown, and the crown
	for e: Array in [[0.17, 0.2, 2.18, 2.262], [0.105, 0.118, 2.25, 2.322]]:
		var ring := func(o: float, y: float) -> Array: return _ring4(Vector3.ZERO, float(e[0]) + o, float(e[1]) + o, y)
		_band(FK.s(k, "x_lacquer"), ring, [[0.0, e[2], RED_D], [0.0, float(e[3]) - 0.018, RED]], 0.2)
		_band(gt, ring, [[-0.004, float(e[3]) - 0.026, 0.0], [0.007, float(e[3]) - 0.02, 0.7], [0.02, float(e[3]) - 0.012, 1.0], [0.02, e[3], 1.0, true], [-0.1, float(e[3]) + 0.002, 0.4]], 0.2)
	_gilt_turn(k, Vector3(0, 2.32, 0), Vector3.UP, [[0.06, 0.0, 0.3], [0.056, 0.014, 0.95], [0.03, 0.026, 0.2], [0.066, 0.046, 0.8], [0.079, 0.062, 1.0], [0.07, 0.082, 0.9], [0.027, 0.108, 0.15], [0.044, 0.13, 1.0], [0.023, 0.157, 0.45], [0.018, 0.208, 0.3], [0.031, 0.23, 1.0], [0.015, 0.247, 0.3], [0.021, 0.26, 0.95], [0.0, 0.279, 1.0]], 13)
	for q in 4:   # a little dome on each corner, its finial
		var c := _way(4 + q)
		var p := Vector3(signf(c.x) * (float(h[0]) - 0.02), 2.085, signf(c.z) * (float(h[1]) - 0.02))
		_gilt_turn(k, p, Vector3.UP, [[0.088, 0.02, RED], [0.081, 0.05, RED], [0.062, 0.075, RED.lightened(0.05)], [0.038, 0.092, RED]], 14, "x_lacquer")
		_gilt_turn(k, p, Vector3.UP, [[0.0, 0.0, 0.1], [0.09, 0.0, 0.2], [0.099, 0.012, 1.0], [0.095, 0.022, 0.9], [0.084, 0.028, 0.1]], 14)
		_gilt_turn(k, p + Vector3(0, 0.086, 0), Vector3.UP, [[0.044, 0.0, 0.2], [0.04, 0.011, 1.0], [0.018, 0.02, 0.15], [0.05, 0.043, 0.9], [0.052, 0.058, 1.0], [0.02, 0.083, 0.15], [0.029, 0.099, 1.0], [0.015, 0.12, 0.5], [0.012, 0.15, 0.35], [0.021, 0.164, 1.0], [0.011, 0.178, 0.4], [0.0, 0.204, 1.0]], 10)
		for sg: float in [-1.0, 1.0]:   # leaves lying on the dome's two outer sides
			var d := c.rotated(Vector3.UP, sg * 0.62)
			var s := d.cross(Vector3.UP)
			_leaf(gt, func(u: Vector2, up: float) -> Vector3:
				var r := lerpf(0.09, 0.052, pow(clampf(u.y / 0.062, 0.0, 1.0), 1.8)) + up
				var b := u.x / 0.085
				return p + (d * cos(b) + s * sin(b)) * r + Vector3(0, 0.022 + u.y, 0), Vector2.ZERO, Vector2(0, 1), 0.066, 0.03, 0.01)
	_crest(k, 0, 0.77)
	_crest(k, 1, 0.77)
	_crest(k, 2, 0.555)
	_crest(k, 3, 0.555)


# The carved crest along an eave: scrolls lying on the cornice, rising to a palmette in the middle. It stands free, so it has a back.
static func _crest(k: Dictionary, f: int, reach: float) -> void:
	var gt := FK.s(k, "x_gilt")
	var h := _hold(EAVES)
	var n := _way(f)
	var side := Vector3(-n.z, 0, n.x)
	var foot := n * (float(h[0 if f < 2 else 1]) + 0.035) + Vector3(0, 2.092, 0)
	var lay := func(p: Vector2, up: float) -> Vector3: return foot + side * p.x + Vector3.UP * p.y + n * up
	for sg: float in [-1.0, 1.0]:
		var scrolls := [[0.68, 0.064, 0.45, 0.074, 0.02], [0.34, 0.074, 0.12, 0.102, 0.022]] if reach > 0.7 else [[0.44, 0.078, 0.13, 0.102, 0.023]]
		for e: Array in scrolls:
			_relief(gt, lay, _curl(Vector2(sg * float(e[0]), e[1]), Vector2(sg * float(e[2]), e[3]), sg * -5.4, sg * -5.4, sg * -0.5, Vector2(0.27, 0.29), 0.7), e[4], 0.016, true, Vector2(0.5, 0.5))
		for e: Array in ([[0.4, 0.0, 0.115], [0.4, 0.5, 0.085], [0.4, -0.5, 0.085], [0.735, -0.25, 0.075]] if reach > 0.7 else [[0.5, -0.25, 0.08], [0.29, 0.25, 0.07], [0.29, -0.35, 0.07]]):
			_petal(gt, lay, Vector2(sg * float(e[0]), 0.012), Vector2(0, 1).rotated(sg * float(e[1])), e[2], 0.0145, 0.011)
	for i in 7:   # the palmette
		var a := (i - 3) * 0.4
		_petal(gt, lay, Vector2(sin(a), cos(a)) * 0.018 + Vector2(0, 0.012), Vector2(sin(a), cos(a)), [0.075, 0.105, 0.135, 0.16, 0.135, 0.105, 0.075][i], 0.0155, 0.012)
	_boss(gt, lay.call(Vector2(0, 0.026), 0.003), n, 0.028, 0.019, 9)
	_boss(gt, lay.call(Vector2(0, 0.026), -0.003), -n, 0.028, 0.019, 9)


# ---------------------------------------------------------------- underneath

# A wheel (its outer side towards sx): felloes with a gilt face, an iron tire, a gilt cap and a lobed collar on its hub.
static func _wheel(k: Dictionary, c: Vector3, r: float, spokes: int, n: int, sx: float) -> void:
	var xf := Transform3D(MS._to(Vector3(sx, 0, 0)), c)
	var red := FK.s(k, "x_lacquer")
	var gt := FK.s(k, "x_gilt")
	MS._turn(red, xf, [[r - 0.028, 0.028, RED], [r - 0.061, 0.025, RED], [r - 0.061, -0.025, RED_D], [r - 0.028, -0.028, RED]], n, 0.3)
	MS._turn(gt, xf, [[r - 0.006, 0.031, _g(0.7)], [r - 0.016, 0.036, _g(1.0)], [r - 0.027, 0.034, _g(0.8)], [r - 0.033, 0.024, _g(0.0)]], n, 0.3)
	MS._turn(gt, xf, [[r - 0.033, -0.026, _g(0.3)], [r - 0.006, -0.033, _g(0.8)]], n, 0.3)
	MS._turn(FK.s(k, "x_iron"), xf, [[r - 0.009, -0.0305, IRON], [r, -0.029], [r, 0.029], [r - 0.009, 0.0305]], n, 0.3)
	for i in spokes:
		var a := TAU * (i + 0.5) / spokes
		var d := xf.basis * Vector3(cos(a), 0, sin(a))
		var o := Vector3(sx, 0, 0)
		FK.sweep(red, [c + d * 0.07 - o * 0.014, c + d * (r * 0.5) - o * 0.003, c + d * (r - 0.058)], [Vector2(0.0155, 0.024), Vector2(0.0115, 0.0145), Vector2(0.0155, 0.0155)], [RED_D, RED, RED_D], 6, MS._h(i, r), d.cross(o), false)
	MS._turn(red, xf, [[0.0, -0.125, DARK], [0.05, -0.125, RED_D], [0.058, -0.08, RED], [0.075, -0.045, RED], [0.075, 0.03, RED]], 13, 0.3)
	MS._turn(gt, xf, [[0.05, -0.112, _g(0.1)], [0.064, -0.1, _g(1.0)], [0.055, -0.084, _g(0.1)]], 13, 0.3)
	MS._turn(gt, xf, [[0.066, 0.008, _g(0.1)], [0.121, 0.013, _g(0.2)], [0.112, 0.024, _g(1.0)], [0.076, 0.03, _g(0.15)]], spokes * 2, 0.3, func(v: float, a: float) -> float: return 1.0 + (0.17 * cos(a * spokes) if v < 0.7 else 0.0))
	MS._turn(gt, xf, [[0.082, 0.022, _g(0.1)], [0.086, 0.036, _g(1.0)], [0.078, 0.046, _g(0.8)], [0.063, 0.05, _g(0.15)], [0.066, 0.066, _g(0.95)], [0.056, 0.078, _g(0.25)], [0.045, 0.1, _g(1.0)], [0.0, 0.115, _g(1.0)]], 14, 0.3)


# Axles, the ring the front one turns under, the two beams between them.
static func _under(k: Dictionary) -> void:
	var gt := FK.s(k, "x_gilt")
	for e: Array in [[R_BACK, Z_BACK], [R_FRONT, Z_FRONT]]:
		var y: float = e[0]
		var z: float = e[1]
		_timber(k, [Vector3(-0.72, y, z), Vector3(-0.6, y, z), Vector3(0.6, y, z), Vector3(0.72, y, z)], [0.036, 0.05, 0.05, 0.036], [0.036, 0.055, 0.055, 0.036], Vector3.BACK)
		for sx: float in [-1.0, 1.0]:
			_gilt_turn(k, Vector3(sx * 0.7, y, z), Vector3(sx, 0, 0), [[0.045, 0.0, 0.1], [0.057, 0.01, 1.0], [0.054, 0.032, 0.9], [0.045, 0.044, 0.2]], 12)
	# over the back axle and over the front one's ring: a bolster, its ends scrolled up under the springs
	for e: Array in [[Z_BACK, 0.672, 0.05], [Z_FRONT, 0.636, 0.045]]:
		var y: float = e[1]
		_timber(k, [Vector3(-0.63, y + 0.012, e[0]), Vector3(-0.5, y, e[0]), Vector3(0.5, y, e[0]), Vector3(0.63, y + 0.012, e[0])], 0.062, [0.03, e[2], e[2], 0.03], Vector3.BACK)
	MS._turn(FK.s(k, "x_iron"), MS._at(Vector3(0, 0, Z_FRONT)), [[0.205, 0.545, IRON], [0.265, 0.545]], 24, 0.3)
	MS._turn(gt, MS._at(Vector3(0, 0, Z_FRONT)), [[0.215, 0.561, _g(0.1)], [0.263, 0.561, _g(0.4)], [0.27, 0.568, _g(1.0)], [0.263, 0.576, _g(0.6)], [0.215, 0.576, _g(0.1)]], 24, 0.3)
	MS._turn(FK.s(k, "x_iron"), MS._at(Vector3(0, 0, Z_FRONT)), [[0.205, 0.528, IRON], [0.262, 0.528], [0.262, 0.563]], 24, 0.3)
	for sx: float in [-1.0, 1.0]:
		var path := _soft([Vector3(sx * 0.3, 0.655, Z_BACK - 0.1), Vector3(sx * 0.3, 0.63, Z_BACK + 0.1), Vector3(sx * 0.3, 0.535, -0.72), Vector3(sx * 0.3, 0.505, 0.0), Vector3(sx * 0.3, 0.53, 0.7), Vector3(sx * 0.3, 0.605, Z_FRONT - 0.12), Vector3(sx * 0.3, 0.63, Z_FRONT + 0.09)], 2)
		_timber(k, path, 0.032, 0.042, Vector3.RIGHT)
		for z: float in [Z_BACK - 0.105, Z_FRONT + 0.095]:   # each end dressed with a gilt cap
			_brick(k, "x_gilt", Vector3(sx * 0.3, 0.655 if z < 0.0 else 0.634, z), Vector3(0.078, 0.098, 0.022), 0.006, _g(0.75))
	for z: float in [-0.42, 0.42]:   # crossbars, pinned through
		_timber(k, [Vector3(-0.35, 0.512, z), Vector3(0.35, 0.512, z)], 0.03, 0.022, Vector3.BACK)
		for sx: float in [-1.0, 1.0]:
			_boss(gt, Vector3(sx * 0.348, 0.512, z), Vector3(sx, 0, 0), 0.015, 0.012, 8)


# Four C-springs, straps from their tips to loops under the body's corners.
static func _hung(k: Dictionary) -> void:
	var gt := FK.s(k, "x_gilt")
	var black := FK.s(k, "x_lacquer")
	for sz: float in [-1.0, 1.0]:
		var z0 := Z_BACK if sz < 0.0 else Z_FRONT
		var y0 := 0.718 if sz < 0.0 else 0.677
		for sx: float in [-1.0, 1.0]:
			var x := sx * 0.565
			var at := func(d: float, y: float) -> Vector3: return Vector3(x, y0 + y, z0 + sz * d)
			var path := _soft([at.call(-0.13, 0.012), at.call(0.04, 0.012), at.call(0.2, 0.07), at.call(0.292, 0.22), at.call(0.283, 0.4), at.call(0.17, 0.545), at.call(0.02, 0.59), at.call(-0.075, 0.555), at.call(-0.095, 0.5)], 12)
			path = _even(path, 0.29)
			var near := func(d: float, y: float) -> int:   # (which of its points lies nearest)
				var best := 1
				for i in range(1, path.size() - 1):
					if (path[i] as Vector3).distance_to(at.call(d, y)) < (path[best] as Vector3).distance_to(at.call(d, y)):
						best = i
				return best
			var m := path.size() - 1
			_ribbon(black, path, Vector3.RIGHT, 0.031, range(m + 1).map(func(i: int) -> float: return lerpf(0.0085, 0.005, float(i) / m)), JAPAN, JAPAN.lightened(0.1))
			for q: Array in [[int(near.call(0.17, 0.545)) + 1, 0.0145], [int(near.call(0.29, 0.31)) + 1, 0.026]]:   # (a second and a third leaf, each shorter)
				var p := []
				for i in int(q[0]):
					var t: Vector3 = ((path[i + 1] as Vector3) - path[maxi(i - 1, 0)]).normalized()
					p.append((path[i] as Vector3) + Vector3(0, -t.z * sz, t.y * sz) * float(q[1]))
				_ribbon(black, p, Vector3.RIGHT, 0.029, 0.0062, JAPAN, JAPAN.lightened(0.1))
			# clips round the leaves
			for i: int in [near.call(-0.05, 0.012), near.call(0.25, 0.14)]:
				var t: Vector3 = ((path[i + 1] as Vector3) - path[i - 1]).normalized()
				var bas := Basis(Vector3.RIGHT, t, Vector3.RIGHT.cross(t))
				_brick(k, "x_gilt", (path[i] as Vector3) + Vector3(0, -t.z * sz, t.y * sz) * 0.011, Vector3(0.076, 0.034, 0.05), 0.005, _g(0.75), bas)
			for s: float in [-1.0, 1.0]:   # a gilt eye on the tip
				_gilt_turn(k, (path[m] as Vector3) + Vector3(s * 0.028, 0, 0), Vector3(s, 0, 0), [[0.021, -0.006, 0.2], [0.02, 0.006, 0.9], [0.0, 0.014, 1.0]], 10)
			# the strap: over the tip and down to the loop, a buckle on it
			var loop := Vector3(sx * 0.49, 0.8, sz * 0.866)
			var tip: Vector3 = path[m]
			var a := [path[near.call(0.095, 0.575)], path[near.call(-0.03, 0.58)], path[m - 1]].map(func(p: Vector3) -> Vector3: return p + (p - at.call(0.03, 0.4) as Vector3).normalized() * 0.014)
			a.append(tip.lerp(loop, 0.25) + Vector3(0, 0, -sz * 0.012))
			a.append(tip.lerp(loop, 0.6) + Vector3(0, 0, -sz * 0.004))
			a.append(loop + Vector3(0, 0.01, 0))
			_ribbon(FK.s(k, "x_leather"), _soft(a, 2), Vector3.RIGHT, 0.0245, 0.0045, HIDE, HIDE.lightened(0.15))
			var mid := tip.lerp(loop, 0.62)
			var dn := (loop - tip).normalized()
			var o := dn.cross(Vector3.RIGHT).normalized() * (-sz)
			o = o if o.z * sz > 0.0 else -o
			var r := Vector3.RIGHT
			_run(gt, [mid - r * 0.031 - dn * 0.022, mid + r * 0.031 - dn * 0.022, mid + r * 0.031 + dn * 0.022, mid - r * 0.031 + dn * 0.022], [o, o, o, o], [[-0.006, -0.012, 0.1], [-0.004, 0.012, 0.9], [0.004, 0.012, 1.0], [0.006, -0.012, 0.1], [-0.006, -0.012, 0.1]], true)
			FK.sweep(gt, [mid - dn * 0.02 + o * 0.01, mid + dn * 0.022 + o * 0.013], [0.0035, 0.003], _g(1.0), 5)
			# the loop: a plate on the body, an iron out of it, an eye the strap goes through
			var f := 2 if sz > 0.0 else 3
			var root := _on(f, loop.x, 0.775)
			FK.sweep(gt, _soft([root - Vector3(0, 0.012, sz * 0.06), root + Vector3(0, -0.012, sz * 0.05), loop + Vector3(0, -0.018, sz * 0.005)], 2), [Vector2(0.026, 0.016), Vector2(0.024, 0.014), Vector2(0.022, 0.012), Vector2(0.02, 0.011), Vector2(0.018, 0.01)], _g(0.7), 6, 0.2, Vector3.RIGHT)
			FK.sweep(gt, [loop + Vector3(-0.036, 0, 0), loop + Vector3(0.036, 0, 0)], [0.0095, 0.0095], _g(0.95), 6)
			for s: float in [-1.0, 1.0]:
				_boss(gt, loop + Vector3(s * 0.032, 0, 0), Vector3(s, 0, 0), 0.017, 0.012, 8)


# The step under a door, on two jointed irons: it folds up under the sill.
static func _step(k: Dictionary, sx: float) -> void:
	var gt := FK.s(k, "x_gilt")
	for z: float in [-0.145, 0.145]:
		_ribbon(gt, _soft([Vector3(sx * 0.33, 0.614, z), Vector3(sx * 0.44, 0.61, z), Vector3(sx * 0.535, 0.55, z), Vector3(sx * 0.575, 0.47, z), Vector3(sx * 0.63, 0.392, z), Vector3(sx * 0.68, 0.36, z), Vector3(sx * 0.735, 0.348, z)], 1), Vector3.BACK, 0.0065, 0.009, _g(0.8), _g(0.6))
		for e: Vector2 in [Vector2(0.553, 0.51), Vector2(0.665, 0.368)]:   # the pins it folds on
			_boss(gt, Vector3(sx * e.x, e.y, z + signf(z) * 0.006), Vector3(0, 0, signf(z)), 0.014, 0.009, 7)
	_brick(k, "x_oak", Vector3(sx * 0.54, 0.557, 0), Vector3(0.12, 0.016, 0.33), 0.004, WALNUT, Basis(), "x_gilt", _g(0.85))
	_brick(k, "x_oak", Vector3(sx * 0.7, 0.366, 0), Vector3(0.15, 0.018, 0.35), 0.0045, WALNUT, Basis(), "x_gilt", _g(0.85))


# ---------------------------------------------------------------- in front

static func _front(k: Dictionary) -> void:
	var gt := FK.s(k, "x_gilt")
	# the boot it all stands on
	_brick(k, "x_lacquer", Vector3(0, 0.88, 1.3), Vector3(0.74, 0.42, 0.36), 0.012, RED_D, Basis(), "x_gilt", _g(0.8))
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.37
		var n := Vector3(sx, 0, 0)
		_run(gt, [Vector3(x, 0.72, 1.3 + 0.14 * sx), Vector3(x, 0.72, 1.3 - 0.14 * sx), Vector3(x, 0.93, 1.3 - 0.14 * sx), Vector3(x, 0.93, 1.3 + 0.14 * sx)], [n, n, n, n], BEAD, true)
	# the bench: a board, a cushion buttoned down, a hammercloth hanging from it all round
	_brick(k, "x_lacquer", Vector3(0, 1.1, 1.32), Vector3(0.98, 0.03, 0.48), 0.008, RED, Basis(), "x_gilt", _g(0.8))
	_cushion(k, Transform3D(Basis(), Vector3(0, 1.112, 1.325)), Vector3(0.475, 0.125, 0.222), 16, 8)
	_cushion(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.14), Vector3(0, 1.36, 1.115)), Vector3(0.45, 0.07, 0.125), 16, 4)
	_brick(k, "x_lacquer", Vector3(0, 1.33, 1.106), Vector3(0.95, 0.36, 0.026), 0.007, RED, Basis(Vector3.RIGHT, -0.14), "x_gilt", _g(0.8))
	_hammercloth(k)
	for sx: float in [-1.0, 1.0]:   # its arms, each a scroll of gilt iron
		var line := _curl(Vector2(1.15, 1.44), Vector2(1.49, 1.22), -4.6, -4.8, -0.9, Vector2(0.2, 0.28), 0.4)
		_ribbon(gt, line.map(func(e: Array) -> Vector3: return Vector3(sx * 0.492, (e[0] as Vector2).y, (e[0] as Vector2).x)), Vector3.RIGHT, 0.0125, line.map(func(e: Array) -> float: return 0.005 + 0.006 * sin(PI * float(e[1]))), _g(0.9), _g(0.6))
		# the footboard's irons
		var iron := _curl(Vector2(1.36, 0.62), Vector2(1.79, 0.8), 1.6, 5.0, 0.7, Vector2(0.15, 0.3), 0.42)
		_ribbon(gt, iron.map(func(e: Array) -> Vector3: return Vector3(sx * 0.3, (e[0] as Vector2).y, (e[0] as Vector2).x)), Vector3.RIGHT, 0.015, iron.map(func(e: Array) -> float: return 0.006 + 0.007 * sin(PI * float(e[1]))), _g(0.9), _g(0.6))
	# the footboard, sloping up to a lip
	var tilt := Basis(Vector3.RIGHT, -0.3)
	for i in 3:
		_brick(k, "x_oak", Vector3(0, 0.815, 1.52) + tilt * Vector3(0, 0, 0.115 * i), Vector3(0.8, 0.024, 0.112), 0.004, WALNUT.darkened(0.2 * MS._h(i)), tilt)
	_brick(k, "x_lacquer", Vector3(0, 0.815, 1.52) + tilt * Vector3(0, 0.03, 0.305), Vector3(0.86, 0.1, 0.026), 0.008, RED, tilt, "x_gilt", _g(0.85))
	var lip := func(p: Vector2, h: float) -> Vector3: return Vector3(0, 0.815, 1.52) + tilt * Vector3(p.x, 0.03 + p.y, 0.318 + h)
	for sg: float in [-1.0, 1.0]:
		_palm(gt, lip, Vector2(sg * 0.02, 0.0), Vector2(sg, 0), 0.15, 0.014, 0.011, 3, 0.2)
	_boss(gt, lip.call(Vector2.ZERO, -0.001), tilt * Vector3.BACK, 0.028, 0.016, 10)
	# the pole between its two cheeks, a bar across it for the traces
	for sx: float in [-1.0, 1.0]:
		_timber(k, [Vector3(sx * 0.13, 0.475, 1.12), Vector3(sx * 0.07, 0.475, 1.6)], 0.022, 0.032, Vector3.RIGHT)
	var pole := Transform3D(MS._to(Vector3(0, 0.035, 1).normalized()), Vector3(0, 0.468, 1.3))
	MS._turn(FK.s(k, "x_lacquer"), pole, [[0.0, 0.0, RED], [0.047, 0.0], [0.046, 0.3], [0.037, 0.89]], 12, 0.3)
	MS._turn(gt, pole, [[0.044, 0.33, _g(0.1)], [0.054, 0.337, _g(1.0)], [0.054, 0.352, _g(0.9)], [0.042, 0.36, _g(0.1)]], 12, 0.3)
	MS._turn(gt, pole, [[0.035, 0.85, _g(0.1)], [0.045, 0.857, _g(1.0)], [0.041, 0.87, _g(0.4)], [0.041, 0.92, _g(0.8)], [0.049, 0.932, _g(1.0)], [0.026, 0.948, _g(0.15)], [0.037, 0.969, _g(1.0)], [0.029, 0.99, _g(0.9)], [0.0, 1.002, _g(1.0)]], 13, 0.3)
	_timber(k, [Vector3(-0.46, 0.53, 1.555), Vector3(0.46, 0.53, 1.555)], 0.024, 0.022, Vector3.BACK)
	for x: float in [-0.44, -0.2, 0.2, 0.44]:
		_gilt_turn(k, Vector3(x, 0.55, 1.555), Vector3.UP, [[0.015, -0.004, 0.2], [0.014, 0.012, 0.5], [0.023, 0.03, 1.0], [0.0, 0.043, 1.0]], 9)


# A buttoned cushion: half its width, its height, half its depth.
static func _cushion(k: Dictionary, xf: Transform3D, s: Vector3, cols: int, rows: int) -> void:
	var hide := Color(0.46, 0.04, 0.05)
	var buttons := []
	var at := func(i: int, j: int) -> Vector3:
		var u := clampf((j - 1.0) / (cols - 2.0) * 2.0 - 1.0, -1.0, 1.0)
		var v := clampf((i - 1.0) / (rows - 2.0) * 2.0 - 1.0, -1.0, 1.0)
		var rim := i == 0 or i == rows or j == 0 or j == cols
		if rim:
			return Vector3(u * (s.x - 0.006), 0.0, v * (s.z - 0.006))
		var edge := (1.0 - pow(absf(u), 9.0) * 0.4) * (1.0 - pow(absf(v), 5.0) * 0.4)
		var deep := 0.0
		if (i % 4 == 0 and j % 4 == 0) or (i % 4 == 2 and j % 4 == 2):
			deep = 0.3
		elif (i + j) % 2 == 0 and i % 2 == 1:
			deep = 0.09   # (the pleats from button to button)
		return Vector3(u * s.x, s.y * (edge - deep), v * s.z)
	for i in range(1, rows):
		for j in range(1, cols):
			if ((i % 4 == 0 and j % 4 == 0) or (i % 4 == 2 and j % 4 == 2)) and i > 1 and i < rows - 1 and j > 1 and j < cols - 1:
				buttons.append(xf * (at.call(i, j) as Vector3))
	MS._sheet(FK.s(k, "x_leather"), rows, cols, func(i: int, j: int) -> Array:
		var p: Vector3 = at.call(i, j)
		return [xf * p, hide.darkened(clampf(0.75 - p.y / s.y * 0.85, 0.0, 0.6)), Vector2(p.x, p.z)], xf.basis.y, 0.4)
	for p: Vector3 in buttons:
		_boss(FK.s(k, "x_gilt"), p, xf.basis.y, 0.0095, 0.007, 6)


static func _hammercloth(k: Dictionary) -> void:
	var way := [Vector3(-0.485, 0, 1.115), Vector3(-0.485, 0, 1.555), Vector3(0.485, 0, 1.555), Vector3(0.485, 0, 1.115)]
	var line := []   # [place, which way it hangs out]
	for q in 3:
		var a: Vector3 = way[q]
		var b: Vector3 = way[q + 1]
		var n := 18 if q == 1 else 8
		var o := (b - a).cross(Vector3.UP).normalized()
		o = o if o.dot((a + b) * 0.5 - Vector3(0, 0, 1.33)) > 0.0 else -o
		for i in (n + 1 if q == 2 else n):
			line.append([a.lerp(b, float(i) / n), (o + (line[-1][1] as Vector3 if i == 0 and q > 0 else o)).normalized()])
	var m := line.size() - 1
	var run := func(j: int) -> float: return j * 0.0535
	var at := func(j: int, y: float, up: float) -> Vector3:
		var full := clampf((1.09 - y) / 0.2, 0.0, 1.3)
		return (line[j][0] as Vector3) + Vector3(0, y, 0) + (line[j][1] as Vector3) * (0.006 + full * (0.016 + 0.013 * sin(PI * 0.5 * j + 0.5)) + up)
	var out := func(p: Vector3) -> Vector3: return p - Vector3(0, p.y, 1.33)
	MS._sheet(FK.s(k, "x_damask"), 2, m, func(i: int, j: int) -> Array:
		var y: float = [1.09, 1.0, 0.905][i]
		return [at.call(j, y, 0.0), CLOTH.darkened(0.16 - 0.14 * sin(PI * 0.5 * j + 0.5)), Vector2(run.call(j), y)], out, 0.5)
	MS._sheet(FK.s(k, "x_galloon"), 1, m, func(i: int, j: int) -> Array: return [at.call(j, 0.908 + 0.034 * i, 0.003), LACE, Vector2(run.call(j), i * 2.0 - 1.0)], out, 0.2)
	MS._sheet(FK.s(k, "x_bullion"), 1, m, func(i: int, j: int) -> Array: return [at.call(j, 0.866 + 0.044 * i, 0.001), _al(LACE.darkened(0.25 * (1 - i)), 0.1), Vector2(float(run.call(j)) * 55.0, 0.044 * i)], out, 0.2)


# A lantern on a scrolled arm at a front corner, a candle burning in it.
static func _lantern(k: Dictionary, sx: float) -> void:
	var gt := FK.s(k, "x_gilt")
	var f := 4 if sx > 0.0 else 5
	var w := _way(f)
	var foot := _on(f, 0.0, 1.45)
	foot.y = 0.0
	var c := foot + w * 0.135 + Vector3(0, 1.47, 0)
	var line := _curl(Vector2(0.024, 1.4), Vector2(0.135, 1.402), 3.6, 5.0, 0.8, Vector2(0.24, 0.3))
	_ribbon(gt, line.map(func(e: Array) -> Vector3: return foot + w * (e[0] as Vector2).x + Vector3.UP * (e[0] as Vector2).y), Vector3(-w.z, 0, w.x), 0.011, 0.0055, _g(0.9), _g(0.55))
	_gilt_turn(k, _on(f, 0.0, 1.4, 0.002), w, [[0.034, 0.0, 0.1], [0.031, 0.009, 1.0], [0.016, 0.015, 0.4], [0.0, 0.03, 1.0]], 12)
	var hex := func(o: float, y: float) -> Array:
		return range(6).map(func(i: int) -> Vector3: return c + Vector3(cos(TAU * i / 6.0) * o, y, sin(TAU * i / 6.0) * o))
	_gilt_turn(k, c, Vector3.UP, [[0.012, -0.054, 0.2], [0.018, -0.046, 1.0], [0.01, -0.036, 0.3], [0.03, -0.012, 0.9]], 10)
	_band(gt, hex, [[0.024, -0.016, 0.1], [0.048, -0.004, 0.8], [0.058, 0.0, 0.9, true], [0.058, 0.012, 1.0, true], [0.0, 0.013, 0.4]], 0.2)
	_band(FK.s(k, "x_glass"), hex, [[0.05, 0.011, Color(0.75, 0.6, 0.36, 0.05)], [0.061, 0.176, Color(0.75, 0.6, 0.36, 0.05)]], 0.2)
	for i in 6:
		var a: Vector3 = hex.call(0.053, 0.008)[i]
		var b: Vector3 = hex.call(0.064, 0.18)[i]
		FK.sweep(gt, [a, b], [0.0055, 0.0055], _g(0.8), 4, 0.2, Vector3.RIGHT, false)
	_band(gt, hex, [[0.05, 0.172, 0.1], [0.072, 0.175, 0.7], [0.076, 0.183, 1.0, true], [0.07, 0.194, 0.6, true], [0.05, 0.212, 0.9], [0.036, 0.236, 0.6], [0.026, 0.246, 0.8]], 0.2)
	_gilt_turn(k, c + Vector3(0, 0.24, 0), Vector3.UP, [[0.03, 0.0, 0.2], [0.032, 0.008, 1.0], [0.013, 0.016, 0.2], [0.02, 0.03, 1.0], [0.012, 0.044, 0.5], [0.0, 0.062, 1.0]], 10)
	MS._turn(FK.s(k, "x_wax"), MS._at(c), [[0.017, 0.012, Color(0.93, 0.87, 0.7)], [0.0165, 0.082], [0.006, 0.086], [0.0, 0.084]], 8, 0.3)
	MS._turn(FK.s(k, "x_hot"), MS._at(c), [[0.0, 0.084, Color(1, 0.6, 0.2, 1.0)], [0.009, 0.096], [0.0085, 0.108], [0.0, 0.134]], 6, 0.3)


# ---------------------------------------------------------------- behind

# Where the footman stands: boards on two scrolled irons, a gilt rim; the grips he holds on to.
static func _back(k: Dictionary) -> void:
	var gt := FK.s(k, "x_gilt")
	var y := 0.785
	for i in 5:
		_brick(k, "x_oak", Vector3(0, y, -1.333 - 0.1215 * i), Vector3(0.9, 0.026, 0.1185), 0.004, WALNUT.darkened(0.25 * MS._h(i, 0.3)))
	var ring := func(o: float, h: float) -> Array: return _ring4(Vector3(0, y, -1.576), 0.45 + o, 0.3035 + o, h)
	_band(FK.s(k, "x_lacquer"), ring, [[-0.02, -0.01, RED_D], [-0.02, -0.04, RED_D, true], [0.008, -0.04, RED_D, true], [0.008, 0.014, RED]], 0.2)
	_band(gt, ring, [[0.002, -0.0375, 0.1], [0.016, -0.039, 1.0], [0.016, -0.029, 0.9], [0.002, -0.022, 0.1]], 0.2)
	_band(gt, ring, [[0.004, 0.004, 0.1], [0.018, 0.01, 1.0], [0.016, 0.021, 1.0], [0.006, 0.0245, 0.7], [-0.012, 0.0125, 0.1]], 0.2)
	for sx: float in [-1.0, 1.0]:
		_timber(k, [Vector3(sx * 0.27, y - 0.032, -1.2), Vector3(sx * 0.27, y - 0.032, -1.855)], 0.022, 0.02, Vector3.RIGHT)
		var line := _curl(Vector2(-1.33, 0.64), Vector2(-1.785, 0.675), -1.2, -5.0, -0.8, Vector2(0.12, 0.3), 0.5)
		_ribbon(gt, line.map(func(e: Array) -> Vector3: return Vector3(sx * 0.27, (e[0] as Vector2).y, (e[0] as Vector2).x)), Vector3.RIGHT, 0.015, line.map(func(e: Array) -> float: return 0.006 + 0.007 * sin(PI * float(e[1]))), _g(0.9), _g(0.6))
		# a grip
		var p0 := _on(3, sx * 0.545, 1.49)
		var p1 := _on(3, sx * 0.545, 1.78)
		var o := _face(3, 1.6)
		for p: Vector3 in [p0, p1]:
			_gilt_turn(k, p, o, [[0.03, 0.0, 0.1], [0.027, 0.012, 1.0], [0.013, 0.018, 0.3], [0.0115, 0.044, 0.7], [0.0, 0.047, 0.5]], 10)
		FK.sweep(gt, _soft([p0 + o * 0.036, p0 + o * 0.066 + Vector3(0, 0.03, 0), (p0 + p1) * 0.5 + o * 0.074, p1 + o * 0.066 - Vector3(0, 0.03, 0), p1 + o * 0.036], 2), [0.009, 0.0095, 0.01, 0.013, 0.0145, 0.013, 0.01, 0.0095, 0.009], [_g(0.4), _g(0.8), _g(0.8), _g(1.0), _g(1.0), _g(1.0), _g(0.8), _g(0.8), _g(0.4)], 7, 0.3)
	# a sunburst cartouche on the back panel
	var lay := func(p: Vector2, h: float) -> Vector3: return _on(3, p.x, 1.03 + p.y, 0.006 + h)
	for sg: float in [-1.0, 1.0]:
		_relief(gt, lay, _curl(Vector2(sg * 0.12, 0.07), Vector2(sg * 0.4, 0.09), sg * 5.0, sg * -5.2, 0.0, Vector2(0.36, 0.36)), 0.0175, 0.016)
		_relief(gt, lay, _curl(Vector2(sg * 0.11, -0.06), Vector2(sg * 0.33, -0.1), sg * -5.0, sg * 5.0, 0.0, Vector2(0.36, 0.36)), 0.016, 0.015)
		_palm(gt, lay, Vector2(sg * 0.2, 0.0), Vector2(sg, 0), 0.16, 0.017, 0.015, 3, 0.3)
	for i in 12:
		var a := TAU * i / 12.0
		_leaf(gt, lay, Vector2(cos(a), sin(a)) * 0.04, Vector2(cos(a), sin(a)), 0.066 if i % 2 else 0.05, 0.012, 0.014, 0.0, 3)
	_boss(gt, lay.call(Vector2.ZERO, 0.0), _face(3, 1.03), 0.045, 0.024, 14)


# ---------------------------------------------------------------- what is solid

static func _solid(k: Dictionary) -> void:
	var v: GDScript = load("res://scripts/village_street.gd")
	v.hull(k, _ring8(0.665, -0.02, 0.63), _ring8(0.95, 0.01, 0.95))
	v.hull(k, _ring8(0.95, 0.01, 0.95), _ring8(EAVES, 0.01, 2.0))
	v.hull(k, _ring8(EAVES, 0.075, 1.99), _ring8(EAVES, 0.075, 2.1))
	v.hull(k, _ring8(EAVES, 0.075, 2.1), _ring4(Vector3.ZERO, 0.17, 0.2, 2.235).slice(0, 0) + _flat8(0.3, 0.42, 2.21))
	v.box(k, Vector3(0, 0.96, 1.23), Vector3(0.98, 0.54, 0.66))
	v.box(k, Vector3(0, 0.55, 0.0), Vector3(0.66, 0.19, 2.7))
	v.box(k, Vector3(0, 0.765, 1.63), Vector3(0.84, 0.13, 0.3))
	v.box(k, Vector3(0, 0.755, -1.495), Vector3(0.93, 0.09, 0.69))
	# Hip high one plain body, from the footboard to the boards behind, its sides flat along the middle of the wheels' rims, its corners cut
	# off: one runs round it with the key held, and used to be caught at each wheel and in the pockets before and behind them (Dec 29). Its
	# foot is more than a step up: under that it is open, and nobody is lifted onto it from inside. Its top is lower than an angel feels for a
	# ledge. Over it, too steep to stand on, up to the doors.
	# (models.gd no_foothold: like the cars, nothing here is stepped up onto from beside it.)
	var w: GDScript = load("res://scripts/village_wagons.gd")
	v.hull(k, w._outline8(0.89, -1.86, 1.79, 0.11, 0.55), w._outline8(0.89, -1.86, 1.79, 0.11, 0.74))
	v.hull(k, _ring4(Vector3.ZERO, 0.89, 0.88, 0.73), _ring4(Vector3.ZERO, 0.72, 0.88, 1.28))
	for sx: float in [-1.0, 1.0]:
		w._wheel_solid(k, v, sx * (WHEEL_X - 0.034), sx * (WHEEL_X - 0.01), R_BACK, Z_BACK)
		w._wheel_solid(k, v, sx * (WHEEL_X - 0.034), sx * (WHEEL_X - 0.01), R_FRONT, Z_FRONT)


static func _flat8(x: float, z: float, y: float) -> Array:   # (eight corners in _ring8's order)
	var c := 0.05
	return [Vector3(x, y, z - c), Vector3(x - c, y, z), Vector3(c - x, y, z), Vector3(-x, y, z - c), Vector3(-x, y, c - z), Vector3(c - x, y, -z), Vector3(x - c, y, -z), Vector3(x, y, c - z)]
