# The shapes of the deck and poolside chairs (pool_props.gd): a broad-armed wooden one with a fan of slats for its back, a folding
# canvas one, a lounger on wheels, an aluminium one woven of plastic webbing. All our own designs. Metres; the sitter faces +z.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const TS = preload("res://scripts/tool_shapes.gd")
const Umbrella = preload("res://scripts/yard_umbrella.gd")

const STEEL := Color(0.72, 0.74, 0.77, 0.5)
const BRASS := Color(0.8, 0.62, 0.3, 0.6)
const SIDE := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))    # (a flat drawing stood up along z)
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))    # (...and laid on its face)


static func build(id: String, k: Dictionary) -> void:
	var look := id.get_slice("_", 2)
	match id.get_slice("_", 1):
		"deck": _deck(k, look)
		"sling": _sling(k, look)
		"lounger": _lounger(k, look)
		"lawn": _lawn(k, look)


# ---------------------------------------------------------------- joinery

static func _al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


static func _h(i: float, s := 0.0) -> float:
	return fposmod(sin(i * 12.9898 + s * 78.233 + 0.7) * 43758.547, 1.0)


# One board is never quite the color of the next.
static func _tone(c: Color, i: float, much := 0.1) -> Color:
	var f := (_h(i, 0.3) - 0.5) * 2.0 * much
	return c.lightened(f) if f > 0.0 else c.darkened(-f)


# A strip of wood along pts, its face looking along outs (one way, or one for each point), hw half as wide (or one for each), ht half
# as thick, its edges chamfered. UVs in metres along and across; alpha 1 on a face, 0 on an edge (x_stave, x_lacquer).
static func slat(st: SurfaceTool, pts: Array, outs, hw, ht: float, col: Color, seed := 0.1, b := 0.003, rub := 0.009) -> void:
	var m := pts.size()
	var rows := []
	var along := 0.0
	for i in m:
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var o: Vector3 = outs[i] if outs is Array else outs
		o = (o - t * o.dot(t)).normalized()
		var x := o.cross(t)
		var w: float = hw[i] if hw is Array else hw
		var bb := minf(b, w * 0.5)
		var r := minf(rub, (w - bb) * 0.5)
		var row := []
		for c: Array in [[-w + bb, ht], [-w + bb + r, ht], [w - bb - r, ht], [w - bb, ht], [w, ht - b], [w, -ht + b], [w - bb, -ht], [w - bb - r, -ht], [-w + bb + r, -ht], [-w + bb, -ht], [-w, -ht + b], [-w, ht - b]]:
			row.append([(pts[i] as Vector3) + x * float(c[0]) + o * float(c[1]), Vector2(along, c[0]), Vector2(along, float(c[1]) + 0.13 * signf(c[0]))])
		rows.append(row)
	for band: Array in [[0, 3, 1.0], [3, 4, 0.0], [4, 5, 0.5], [5, 6, 0.0], [6, 9, 1.0], [9, 10, 0.0], [10, 11, 0.5], [11, 12, 0.0]]:
		FK.grp(st, seed)
		for i in m - 1:
			for j in range(band[0], band[1]):
				var q := []
				for e: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
					var c: Array = rows[e[0]][int(e[1]) % 12]
					var a: float = band[2]
					if a == 1.0:
						a = 0.1 if int(e[1]) in [0, 3, 6, 9] else 1.0
					q.append([c[0], _al(col, a), c[1] if band[2] == 1.0 else c[2]])
				FK.quad(st, q[0], q[1], q[2], q[3], ((q[0][0] as Vector3) + q[2][0]) * 0.5 - ((pts[i] as Vector3) + pts[i + 1]) * 0.5)
	for e: int in [0, m - 1]:   # (the sawn ends)
		var t: Vector3 = ((pts[0] as Vector3) - pts[1]) if e == 0 else ((pts[m - 1] as Vector3) - pts[m - 2])
		FK.grp(st, seed)
		var mid := [pts[e], _al(col, 0.8), Vector2(100.0, 0.0)]
		for j in 12:
			var a: Array = rows[e][j]
			var c: Array = rows[e][(j + 1) % 12]
			var put := func(v: Array) -> Array: return [v[0], _al(col, 0.3), Vector2(100.0 + (v[1] as Vector2).y, (v[2] as Vector2).y - 0.13 * signf((v[2] as Vector2).y))]
			FK.tri(st, mid, put.call(a), put.call(c), t)


# Where a strip from a to b along y has its corners when its ends are round: [places along it, half widths].
static func _round_ends(a: float, b: float, w: float, at_a := true, at_b := true) -> Array:
	var ys := []
	var ws := []
	if at_a:
		for d: float in [84.0, 62.0, 38.0, 16.0]:
			ys.append(a - w * sin(deg_to_rad(d)))
			ws.append(w * cos(deg_to_rad(d)))
	ys.append(a)
	ws.append(w)
	ys.append(b)
	ws.append(w)
	if at_b:
		for d: float in [16.0, 38.0, 62.0, 84.0]:
			ys.append(b + w * sin(deg_to_rad(d)))
			ws.append(w * cos(deg_to_rad(d)))
	return [ys, ws]


# A round wooden rod from a to b.
static func rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, seed := 0.1, n := 12) -> void:
	var t := (b - a).normalized()
	var x := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := t.cross(x)
	var l := a.distance_to(b)
	var c := minf(0.002, r * 0.25)
	var rows := [[0.0, r - c, 0.2], [c, r, 1.0], [l - c, r, 1.0], [l, r - c, 0.2]]
	MS._sheet(st, 3, n, func(i: int, j: int) -> Array:
		var g := TAU * (j % n) / n
		return [a + t * float(rows[i][0]) + (x * cos(g) + y * sin(g)) * float(rows[i][1]), _al(col, rows[i][2]), Vector2(rows[i][0], TAU * j / n * r)], func(p: Vector3) -> Vector3: return p - Geometry3D.get_closest_point_to_segment_uncapped(p, a, b), seed)
	for e: Array in [[a, -t], [b, t]]:
		FK.grp(st, seed)
		for j in n:
			var q := []
			for g: float in [TAU * j / n, TAU * ((j + 1) % n) / n]:
				q.append([(e[0] as Vector3) + (x * cos(g) + y * sin(g)) * (r - c), _al(col, 0.8), Vector2(100.0 + cos(g) * r, sin(g) * r)])
			FK.tri(st, [e[0], _al(col, 0.8), Vector2(100, 0)], q[0], q[1], e[1])


# An outline drawn in by d, or by less where a corner is so tight that it would fold over itself.
static func _drawn_in(q: Array, d: float) -> Array:
	var m := q.size()
	var r := []
	r.resize(m)
	r.fill(d)
	var full := []   # (square to both its edges: tool_shapes.gd's _inset leans to the longer one)
	var way := signf(TS._area(q))
	for i in m:
		var a: Vector2 = ((q[i] as Vector2) - q[(i - 1 + m) % m]).normalized()
		var b: Vector2 = ((q[(i + 1) % m] as Vector2) - q[i]).normalized()
		var n := (Vector2(-a.y, a.x) + Vector2(-b.y, b.x)) * way
		full.append((q[i] as Vector2) + (n / maxf(1.0 + a.dot(b), 0.05)).limit_length(2.4))
	for turn in 8:
		var o := []
		for i in m:
			o.append((q[i] as Vector2).lerp(full[i], r[i]))
		var bad := false
		for i in m:
			var j := (i + 1) % m
			var e: Vector2 = (q[j] as Vector2) - q[i]
			if ((o[j] as Vector2) - o[i]).dot(e) < 0.12 * e.length_squared():
				r[i] *= 0.6
				r[j] *= 0.6
				bad = true
		if not bad:
			return o
	return q.duplicate()


# A board sawn to an outline (q, corners in its own flat drawing), `half` as thick each way, put at xf; the grain runs along `grain`.
static func cut(st: SurfaceTool, xf: Transform3D, q: Array, half: float, col: Color, seed := 0.1, grain := Vector2(0, 1), b := 0.003, rub := 0.009) -> void:
	q = q.duplicate()
	if TS._area(q) < 0.0:
		q.reverse()
	var m := q.size()
	var q1: Array = _drawn_in(q, b)
	var q2: Array = _drawn_in(q1, rub)
	var tri := Geometry2D.triangulate_polygon(PackedVector2Array(q2))
	while tri.is_empty() and rub > 0.0002:   # (a narrow place: the worn border there is narrower too)
		rub *= 0.5
		q2 = _drawn_in(q1, rub)
		tri = Geometry2D.triangulate_polygon(PackedVector2Array(q2))
	assert(not tri.is_empty(), "pool_chairs: an outline that crosses itself")
	var side := Vector2(-grain.y, grain.x)
	var at := func(p: Vector2, z: float) -> Vector3: return xf * Vector3(p.x, p.y, z)
	var face := func(p: Vector2, z: float, a: float) -> Array: return [at.call(p, z), _al(col, a), Vector2(p.dot(grain), p.dot(side))]
	for sg: float in [-1.0, 1.0]:
		FK.grp(st, seed)
		var out := xf.basis.z * sg
		for i in tri.size() / 3:
			FK.tri(st, face.call(q2[tri[i * 3]], half * sg, 1.0), face.call(q2[tri[i * 3 + 1]], half * sg, 1.0), face.call(q2[tri[i * 3 + 2]], half * sg, 1.0), out)
		for i in m:
			var j := (i + 1) % m
			FK.quad(st, face.call(q1[i], half * sg, 0.1), face.call(q1[j], half * sg, 0.1), face.call(q2[j], half * sg, 1.0), face.call(q2[i], half * sg, 1.0), out)
	var sharp := func(i: int) -> bool:
		return absf(((q[i] as Vector2) - q[(i - 1 + m) % m]).angle_to((q[(i + 1) % m] as Vector2) - q[i])) > 0.6
	var first := 0
	for i in m:
		if sharp.call(i):
			first = i
			break
	for band: Array in [[q, -half + b, q, half - b, 0.5], [q1, -half, q, -half + b, 0.0], [q, half - b, q1, half, 0.0]]:
		FK.grp(st, seed)
		for n in m:
			var i := (first + n) % m
			var j := (i + 1) % m
			if sharp.call(i):
				FK.grp(st, seed)
			var d: Vector2 = ((q[j] as Vector2) - q[i]).normalized()
			var ends := absf(d.dot(grain)) < 0.5
			var c := []
			for e: Array in [[band[0][i], band[1]], [band[0][j], band[1]], [band[2][j], band[3]], [band[2][i], band[3]]]:
				var p: Vector2 = e[0]
				c.append([at.call(p, e[1]), _al(col, band[4]), Vector2(100.0 + float(e[1]), p.dot(side)) if ends else Vector2(p.dot(grain), float(e[1]) + 0.2)])
			FK.quad(st, c[0], c[1], c[2], c[3], xf.basis * Vector3(d.y, -d.x, 0.0) + xf.basis.z * (signf(float(band[1]) + float(band[3])) * 0.8))


# The head of a screw or a bolt: a low dome.
static func screw(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col := STEEL, n := 8) -> void:
	MS._turn(st, Transform3D(MS._to(out), at), [[r, -0.001, col], [r * 0.96, r * 0.2], [r * 0.6, r * 0.42], [0.0, r * 0.5]], n, 0.3)


# A path with its corners rounded: r how far before and after each one the bend starts.
static func bent(pts: Array, r, steps := 5) -> Array:
	var out := [pts[0]]
	for i in range(1, pts.size() - 1):
		var p: Vector3 = pts[i]
		var d: float = r[i] if r is Array else r
		if d <= 0.0:
			out.append(p)
			continue
		var a := p + ((pts[i - 1] as Vector3) - p).limit_length(d)
		var b := p + ((pts[i + 1] as Vector3) - p).limit_length(d)
		for s in steps + 1:
			var x := float(s) / steps
			out.append(a.lerp(p, x).lerp(p.lerp(b, x), x))
	out.append(pts[pts.size() - 1])
	return out


static func tube(st: SurfaceTool, pts: Array, r: float, col: Color, n := 10, seed := 0.2, caps := true) -> void:
	var rr := []
	for p in pts:
		rr.append(r)
	FK.sweep(st, pts, rr, col, n, seed, Vector3.RIGHT if absf(((pts[1] as Vector3) - pts[0]).normalized().x) < 0.9 else Vector3.UP, caps)


# ---------------------------------------------------------------- the wooden deck chair

const DECKS := {"natural": Color(0.66, 0.43, 0.25), "white": Color(0.93, 0.93, 0.9), "turquoise": Color(0.16, 0.66, 0.68), "coral": Color(0.95, 0.42, 0.34)}
const LEAN := 25.0                         # (its back, degrees from upright)
const ROOT := Vector3(0, 0.232, -0.137)    # (where the back slats stand)
const TALL := [0.75, 0.725, 0.665, 0.575]  # (a back slat: the middle one, and outward)
const RAIL := [Vector2(0.372, 0.338), Vector2(0.3, 0.352), Vector2(0.2, 0.335), Vector2(0.09, 0.305), Vector2(-0.03, 0.266), Vector2(-0.14, 0.224), Vector2(-0.26, 0.163), Vector2(-0.39, 0.088), Vector2(-0.475, 0.033),
		Vector2(-0.488, 0.014), Vector2(-0.482, 0.0), Vector2(-0.345, 0.0), Vector2(-0.24, 0.062), Vector2(-0.12, 0.124), Vector2(0.02, 0.182), Vector2(0.17, 0.228), Vector2(0.31, 0.25), Vector2(0.368, 0.252)]


# What plays it (E): two mallets out of thin air, a stick with a head of wound yarn each (pool_props.gd says how they move).
const STICK := 0.3        # from the middle of a mallet's head to the end of its handle
const YARN := 0.02        # its head's half width
const STRIKE := 0.43      # how far up a slat it strikes: between the two rows of screws
const FACE := 0.0095      # (a slat's half thickness)
const YARNS := {"natural": Color(0.1, 0.56, 0.62), "white": Color(0.93, 0.3, 0.3), "turquoise": Color(1.0, 0.74, 0.18), "coral": Color(0.14, 0.45, 0.66)}


# The back's own directions: x across, y up along it, z out of its face.
static func back_place() -> Transform3D:
	var up := Vector3(0, cos(deg_to_rad(LEAN)), -sin(deg_to_rad(LEAN)))
	return Transform3D(Basis(Vector3.RIGHT, up, Vector3(0, -up.z, up.y)), ROOT)


# Where the back's slat n stands (0 to 6, from the left): a fan, spread and hollowed a little.
static func slat_place(n: int) -> Transform3D:
	var i := n - 3
	var b := back_place().basis
	var turn := deg_to_rad(2.5) * i
	var y := (b.y * cos(turn) + Vector3.RIGHT * sin(turn)).normalized()
	return Transform3D(Basis(y.cross(b.z), y, b.z), ROOT + Vector3(i * 0.0625, 0, 0) + b.z * (0.0012 * i * i))


# One mallet: the middle of its head at the origin, its handle along +y. And the sparks that come and go with it.
static func _mallet(k: Dictionary, part: String, sparks: String, yarn: Color, seed: float) -> void:
	rod(MS._s(k, "x_stave", part), Vector3(0, 0.01, 0), Vector3(0, STICK, 0), 0.0047, Color(0.88, 0.71, 0.48), seed, 12)
	var y := _al(yarn, 1.0)
	MS._turn(MS._s(k, "x_yarn", part), Transform3D(), [[0.0, -0.0185, y], [0.0075, -0.0179], [0.0138, -0.0147], [0.0182, -0.0084], [YARN, 0.0], [0.0184, 0.0082], [0.0142, 0.0146], [0.0092, 0.0192], [0.0068, 0.0232, y.darkened(0.25)], [0.0066, 0.0275], [0.0046, 0.0285]], 20, seed)
	var st := MS._s(k, "x_yarn", sparks)
	for i in 9:
		var a := TAU * (i * 0.382 + seed)
		var r := 0.026 + 0.018 * _h(i, seed)
		var at := Vector3(cos(a) * r, lerpf(-0.03, STICK * 0.95, (i + 0.5) / 9.0), sin(a) * r)
		_spark(st, at, lerpf(0.011, 0.026, _h(i, seed + 3.0)), _al([Color(1.0, 0.97, 0.82), Color(1.0, 0.86, 0.45), Color(0.8, 0.95, 1.0)][i % 3], 0.0))


# A star with six thin points, one each way, the upright ones longest.
static func _spark(st: SurfaceTool, at: Vector3, r: float, col: Color) -> void:
	for way: Vector3 in [Vector3.UP * r, Vector3.DOWN * r, Vector3.LEFT * r * 0.66, Vector3.RIGHT * r * 0.66, Vector3.BACK * r * 0.66, Vector3.FORWARD * r * 0.66]:
		var u := Vector3(way.y, way.z, way.x).normalized() * r * 0.1
		var v := way.normalized().cross(u)
		var foot := way.normalized() * r * 0.1
		var ring := [u + v, v - u, -u - v, u - v]
		for j in 4:
			var a: Vector3 = ring[j]
			var b: Vector3 = ring[(j + 1) % 4]
			FK.grp(st, 0.5)
			FK.tri(st, [at + foot + a, col, Vector2.ZERO], [at + foot + b, col, Vector2.ZERO], [at + way, col, Vector2.ZERO], a + b)


static func _rail_y(z: float) -> float:
	for i in 8:
		var a: Vector2 = RAIL[i]
		var b: Vector2 = RAIL[i + 1]
		if z <= a.x and z >= b.x:
			return lerpf(a.y, b.y, (z - a.x) / (b.x - a.x))
	return RAIL[0].y


static func _deck(k: Dictionary, look: String) -> void:
	var bare := look == "natural"
	var b := "x_stave" if bare else "x_lacquer"
	var c: Color = DECKS[look]
	var much := 0.13 if bare else 0.02
	var st := MS._s(k, b)
	var hw := MS._s(k, "x_steel")
	var metal := BRASS if bare else STEEL
	for sx: float in [-1.0, 1.0]:
		cut(st, Transform3D(SIDE, Vector3(sx * 0.232, 0, 0)), RAIL, 0.011, _tone(c, 1.0 + sx, much), 0.31 + sx * 0.1, Vector2(0.9, 0.436))
		# the front legs, the arms and what holds them out
		slat(st, [Vector3(sx * 0.2555, 0, 0.29), Vector3(sx * 0.2555, 0.5325, 0.29)], Vector3(sx, 0, 0), [0.043, 0.047], 0.012, _tone(c, 3.0 + sx, much), 0.5 + sx * 0.07)
		for y: float in [0.265, 0.315]:
			screw(hw, Vector3(sx * 0.2675, y, 0.29 + (y - 0.29) * 0.6), Vector3(sx, 0, 0), 0.0085, metal, 10)
		cut(st, Transform3D(Basis(), Vector3(0, 0, 0.29)), [Vector2(sx * 0.2675, 0.5325), Vector2(sx * 0.364, 0.5325), Vector2(sx * 0.364, 0.514), Vector2(sx * 0.34, 0.5), Vector2(sx * 0.31, 0.468), Vector2(sx * 0.292, 0.425), Vector2(sx * 0.284, 0.38), Vector2(sx * 0.2675, 0.366)], 0.011, _tone(c, 6.0 + sx, much), 0.63 + sx * 0.05)
		var arm := []
		for p: Vector2 in [Vector2(0.236, -0.13), Vector2(0.234, 0.05), Vector2(0.23, 0.2), Vector2(0.229, 0.31), Vector2(0.238, 0.362), Vector2(0.262, 0.392), Vector2(0.302, 0.403), Vector2(0.342, 0.394), Vector2(0.369, 0.364), Vector2(0.379, 0.31), Vector2(0.378, 0.22),
				Vector2(0.368, 0.08), Vector2(0.352, -0.08), Vector2(0.336, -0.24), Vector2(0.328, -0.335), Vector2(0.316, -0.356), Vector2(0.29, -0.357), Vector2(0.278, -0.34), Vector2(0.276, -0.25), Vector2(0.262, -0.18)]:
			arm.append(Vector2(p.x * sx, p.y))
		cut(st, Transform3D(FLAT, Vector3(0, 0.545, 0)), arm, 0.0125, _tone(c, 9.0 + sx, much), 0.71 + sx * 0.06, Vector2(0, 1), 0.004, 0.012)
		for p: Vector2 in [Vector2(0.2555, 0.27), Vector2(0.2555, 0.31), Vector2(0.3, -0.283)]:
			screw(hw, Vector3(sx * p.x, 0.5575, p.y), Vector3.UP, 0.006, metal)
	# the seat: a nose, and six slats down the curve of its rails
	slat(st, [Vector3(-0.243, 0.292, 0.3835), Vector3(0.243, 0.292, 0.3835)], Vector3.BACK, 0.042, 0.0105, _tone(c, 11.0, much), 0.15)
	for i in 6:
		var z := 0.347 - 0.0795 * i
		var n := Vector3(0, 0.055, _rail_y(z - 0.0275) - _rail_y(z + 0.0275)).normalized()
		var at := Vector3(0, _rail_y(z), z) + n * 0.0115
		var w := 0.0365
		slat(st, [at - Vector3(0.246, 0, 0), at + Vector3(0.246, 0, 0)], n, w, 0.011, _tone(c, 13.0 + i, much), 0.13 * i + 0.06, 0.004)
		for sx: float in [-1.0, 1.0]:
			screw(hw, at + Vector3(sx * 0.232, 0, 0) + n * 0.011, n, 0.0055, metal)
	# the back: seven slats in a fan, each a part of its own, on three boards
	var up := back_place().basis.y
	var out := back_place().basis.z
	for e: Array in [[0.05, 0.219, 0.028, 0.0], [0.295, 0.338, 0.029, 0.0], [0.53, 0.236, 0.024, 0.0]]:
		var p: Vector3 = ROOT + up * float(e[0]) - out * 0.0215
		var r := _round_ends(-float(e[1]) + 0.02, float(e[1]) - 0.02, 0.02) if float(e[0]) > 0.1 else [[-float(e[1]), float(e[1])], [float(e[2]), float(e[2])]]
		var pts := []
		var ws := []
		for i in r[0].size():
			pts.append(p + Vector3(r[0][i], 0, 0))
			ws.append(maxf(float(r[1][i]) * float(e[2]) / 0.02, 0.004) if float(e[0]) > 0.1 else r[1][i])
		slat(st, pts, -out, ws, 0.0105, _tone(c, 21.0 + float(e[0]) * 9.0, much), 0.44 + float(e[0]))
	for i in range(-3, 4):
		var part := "Slat%d" % (i + 3)
		k["@" + part] = slat_place(i + 3)
		var tall: float = TALL[absi(i)]
		var wide := func(s: float) -> float: return (0.0625 + s * tan(deg_to_rad(2.5))) * 0.5 - 0.0036
		var pts := [Vector3(0, -0.01, 0), Vector3(0, tall * 0.5, 0)]
		var ws := [wide.call(0.0), wide.call(tall * 0.5)]
		var w: float = wide.call(tall)
		for d: float in [0.0, 14.0, 30.0, 48.0, 66.0, 80.0]:   # (its top: a flat arch)
			pts.append(Vector3(0, tall - w * 0.72 + w * 0.72 * sin(deg_to_rad(d)), 0))
			ws.append(w * cos(deg_to_rad(d)))
		slat(MS._s(k, b, part), pts, Vector3.BACK, ws, FACE, _tone(c, 31.0 + i, much), 0.09 + 0.11 * (i + 3), 0.0035)
		for s: float in [0.3, 0.533]:
			screw(MS._s(k, "x_steel", part), Vector3(0, s, FACE), Vector3.BACK, 0.0055, metal)
	for e: Array in [["L", 2, 0.21], ["R", 5, 0.64]]:   # (hidden till E: "!")
		for p: String in ["Mallet" + e[0], "Sparks" + e[0]]:
			k["!" + p] = true
			k["@" + p] = Transform3D(Basis(), slat_place(e[1]) * Vector3(0, STRIKE, 0.12))
		_mallet(k, "Mallet" + e[0], "Sparks" + e[0], YARNS[look], e[2])


# ---------------------------------------------------------------- the canvas deck chair

# Seen from its side (z forward, y up) it is two frames crossing at P and a strut. The front frame goes from its foot F through P
# up to the head rail H; the rear one from the knee rail K through P back to its foot R. The strut hangs on the front frame at J, and
# its bar rests in the notches of the rear one. One angle runs it all: T, at P between the way to H and the way to R.
const F_P := 0.3527
const P_H := 0.964
const K_P := 0.331
const P_R := 0.95
const P_J := 0.3
const J_N := 0.636
const OVER := 0.018         # (the strut's bar lies in a notch, this far over the middle of the rail)
const OPEN := 62.9          # T, degrees
const SHUT := 4.2
const FOOT := 0.0225        # (a rail's half width, and its round end's radius)
const BAR := 0.0165         # the rails the cloth hangs on
const CLOTH := 1.31         # how long the cloth is between them
const HALF := 0.222
const KEYS := 8

const _RED := Color(0.86, 0.12, 0.13)
const _WHITE := Color(0.96, 0.95, 0.9)
const _NAVY := Color(0.1, 0.18, 0.42)
const _CREAM := Color(0.95, 0.89, 0.72)
const _GREEN := Color(0.12, 0.47, 0.3)
# the cloth's stripes: [how wide, color], left to right
const STRIPES := {
	"red": [[1.0, _RED], [1.0, _WHITE], [1.0, _RED], [1.0, _WHITE], [1.0, _RED], [1.0, _WHITE], [1.0, _RED]],
	"blue": [[1.5, _NAVY], [0.25, _WHITE], [0.25, _NAVY], [0.6, _WHITE], [0.25, _NAVY], [0.25, _WHITE], [1.6, _NAVY], [0.25, _WHITE], [0.25, _NAVY], [0.6, _WHITE], [0.25, _NAVY], [0.25, _WHITE], [1.5, _NAVY]],
	"sunset": [[1.0, Color(0.87, 0.2, 0.33)], [1.0, Color(0.96, 0.42, 0.24)], [1.0, Color(0.99, 0.66, 0.2)], [1.0, Color(0.99, 0.86, 0.42)], [1.0, Color(0.99, 0.66, 0.2)], [1.0, Color(0.96, 0.42, 0.24)], [1.0, Color(0.87, 0.2, 0.33)]],
	"green": [[0.8, _GREEN], [1.0, _CREAM], [0.3, _GREEN], [1.0, _CREAM], [1.1, _GREEN], [1.0, _CREAM], [0.3, _GREEN], [1.0, _CREAM], [0.8, _GREEN]],
}
const BEECH := Color(0.8, 0.61, 0.4)


# Where its joints are at u (1 open, 0 folded flat), Vector2(z, y).
static func _joints(u: float) -> Dictionary:
	var t := deg_to_rad(lerpf(SHUT, OPEN, u))
	var fr := sqrt(F_P * F_P + P_R * P_R + 2.0 * F_P * P_R * cos(t))
	var h := F_P * P_R * sin(t) / fr
	# (it folds over its own spot: the middle of its box stays where it is)
	var t1 := deg_to_rad(OPEN)
	var fr1 := sqrt(F_P * F_P + P_R * P_R + 2.0 * F_P * P_R * cos(t1))
	var h1 := F_P * P_R * sin(t1) / fr1
	var knee := fr1 * 0.5 - sqrt(F_P * F_P - h1 * h1) + K_P * sqrt(P_R * P_R - h1 * h1) / P_R + 0.02
	var mid := (1.0 - u) * (knee - fr1 * 0.5 - FOOT) * 0.5
	var F := Vector2(mid + fr * 0.5, FOOT)
	var P := Vector2(F.x - sqrt(F_P * F_P - h * h), FOOT + h)
	var up := (P - F) / F_P
	var back := Vector2(-sqrt(P_R * P_R - h * h), -h) / P_R
	var over := Vector2(back.y, -back.x)   # (square to the rear frame, upward)
	var J := P + up * P_J
	var n := P_J * cos(t) + sqrt(J_N * J_N - pow(P_J * sin(t) - OVER, 2.0))
	return {"F": F, "P": P, "H": P + up * P_H, "K": P - back * K_P, "R": P + back * P_R, "J": J, "N": P + back * n + over * OVER, "up": up, "back": back}


static func _along(at: Vector2, d: Vector2) -> Transform3D:   # (a part whose y runs along d)
	d = d.normalized()
	return Transform3D(Basis(Vector3.RIGHT, Vector3(0, d.y, d.x), Vector3(0, -d.x, d.y)), Vector3(0, at.y, at.x))


static func sling_places(u: float) -> Dictionary:
	var j := _joints(u)
	return {"Front": _along(j["P"], j["up"]), "Rear": _along(j["P"], j["back"]), "Strut": _along(j["J"], (j["N"] as Vector2) - j["J"])}


static func sling_weights(u: float) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(KEYS)
	for i in KEYS:
		w[i] = maxf(1.0 - absf((1.0 - u) * KEYS - (i + 1)), 0.0)
	return w


# How the cloth hangs at u: its curve from rail to rail (z, y), [points], evenly spaced along its length, and round both rails.
const FREE := 24
const LAP := 7
static func _hang(u: float) -> Array:
	var j := _joints(u)
	var H: Vector2 = j["H"]
	var K: Vector2 = j["K"]
	var r := BAR + 0.0018
	var d := (K - H).normalized()
	var na := Vector2(-d.y, d.x)
	var nb := na
	var a := H
	var b := K
	var sag := 0.1
	for turn in 6:   # (it leaves each rail along its own slope)
		a = H + na * r
		b = K + nb * r
		var lo := 0.0
		var hi := 0.6
		for i in 22:
			sag = (lo + hi) * 0.5
			var l := 0.0
			var p := a
			for s in range(1, 33):
				var x := s / 32.0
				var q := a.lerp(b, x) - Vector2(0, 4.0 * sag * x * (1.0 - x))
				l += p.distance_to(q)
				p = q
			if l > CLOTH:
				hi = sag
			else:
				lo = sag
		var ta := ((b - a) - Vector2(0, 4.0 * sag)).normalized()
		var tb := ((b - a) + Vector2(0, 4.0 * sag)).normalized()
		na = Vector2(-ta.y, ta.x)
		nb = Vector2(-tb.y, tb.x)
	var fine := []
	var run := [0.0]
	for s in 97:
		var x := s / 96.0
		var q := a.lerp(b, x) - Vector2(0, 4.0 * sag * x * (1.0 - x))
		q.y = maxf(q.y, 0.012)
		if s > 0:
			run.append(float(run[s - 1]) + q.distance_to(fine[s - 1]))
		fine.append(q)
	var out := []
	for i in range(LAP, 0, -1):   # (round the head rail: over it and down behind)
		out.append(H + na.rotated(deg_to_rad(235.0) * i / LAP) * r)
	var s := 0
	for i in FREE + 1:
		var want: float = _free_at(i) * float(run[96])
		while s < 95 and float(run[s + 1]) < want:
			s += 1
		out.append((fine[s] as Vector2).lerp(fine[s + 1], clampf((want - float(run[s])) / (float(run[s + 1]) - float(run[s])), 0.0, 1.0)))
	for i in range(1, LAP + 1):
		out.append(K + nb.rotated(-deg_to_rad(235.0) * i / LAP) * r)
	return out


# How far along the cloth its rows are, 0..1: close together at the two hems next to the rails.
static func _free_at(i: int) -> float:
	const NEAR := [0.0, 0.026, 0.046]
	if i < 3:
		return float(NEAR[i]) / CLOTH
	if i > FREE - 3:
		return 1.0 - float(NEAR[FREE - i]) / CLOTH
	return lerpf(0.046 / CLOTH, 1.0 - 0.046 / CLOTH, (i - 2.0) / (FREE - 4.0))


static func _canvas(u: float, look: String) -> Array:
	var a := Umbrella._begin()
	var line := _hang(u)
	var rest := _hang(1.0) if u < 1.0 else line
	var run := [0.0]
	for i in range(1, line.size()):
		run.append(float(run[i - 1]) + (rest[i] as Vector2).distance_to(rest[i - 1]))
	var total := 0.0
	for s: Array in STRIPES[look]:
		total += float(s[0])
	var strips := []   # [x from, x to, color, alpha]
	var x := -HALF
	for s: Array in STRIPES[look]:
		var x1 := x + float(s[0]) / total * HALF * 2.0
		strips.append([x, x1, s[1], 1.0])
		x = x1
	const HEM := 0.02
	var left: Array = strips.pop_front()
	var right: Array = strips.pop_back()
	strips.push_front([-HALF + HEM, left[1], left[2], 1.0])
	strips.push_front([-HALF, -HALF + HEM, left[2], 0.5])
	strips.append([right[0], HALF - HEM, right[2], 1.0])
	strips.append([HALF - HEM, HALF, right[2], 0.5])
	var last := line.size() - 1
	var at := func(i: int, px: float) -> Vector3:   # (it hollows a little across, too)
		var p: Vector2 = line[i]
		var free := clampf((i - LAP) / float(FREE), 0.0, 1.0)
		return Vector3(px, maxf(p.y - 0.05 * free * (1.0 - free) * (1.0 - pow(px / HALF, 2.0)), minf(p.y, 0.012)), p.x)
	for e: Array in strips:
		var cols := maxi(1, int(ceil((float(e[1]) - float(e[0])) / 0.036)))
		var c: Color = _al(e[2], e[3])
		for part: Array in [[0, LAP + 1, false], [LAP + 1, LAP + 2, true], [LAP + 2, last - LAP - 2, false], [last - LAP - 2, last - LAP - 1, true], [last - LAP - 1, last, false]]:
			var i0: int = part[0]
			var i1: int = part[1]
			Umbrella._grid(a, i1 - i0, cols, func(i: int, j: int) -> Vector3: return at.call(i0 + i, lerpf(e[0], e[1], float(j) / cols)), func(i: int, j: int) -> Array:
				var px := lerpf(e[0], e[1], float(j) / cols)
				if part[2]:   # (sewn across)
					return [_al(c, 0.5), Vector2(float(run[i0 + i]) - (float(run[i0]) + float(run[i1])) * 0.5, px)]
				return [c, Vector2(px - ((float(e[0]) + float(e[1])) * 0.5 if float(e[3]) < 0.8 else 0.0), run[i0 + i])], 0.2)
	return a


# [at rest open, at rest folded, the one that goes from one to the other]
static func _stages(at: Callable, box: AABB) -> Array:
	var all := []
	for i in KEYS + 1:
		all.append(at.call(1.0 - float(i) / KEYS))
	var out := []
	for e: Array in [all[0], all[KEYS]]:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e)
		out.append(m)
	out.append(moving(all[0], all.slice(1), box))
	return out


# A mesh that goes over into each of `to` (arrays of the same corners elsewhere), by blend shapes.
static func moving(from: Array, to: Array, box: AABB) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var shapes: Array[Array] = []
	for i in to.size():
		m.add_blend_shape("to%d" % i)
		var s := []
		s.resize(Mesh.ARRAY_MAX)
		s[Mesh.ARRAY_VERTEX] = to[i][Mesh.ARRAY_VERTEX]
		s[Mesh.ARRAY_NORMAL] = to[i][Mesh.ARRAY_NORMAL]
		shapes.append(s)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, from, shapes)
	m.custom_aabb = box
	return m


static func _sling(k: Dictionary, look: String) -> void:
	var at := sling_places(1.0)
	for p: String in at:
		k["@" + p] = at[p]
	var c := BEECH
	var pole := func(part: String, x: float, a: float, b: float, w: float, ht: float, seed: float) -> void:
		var r := _round_ends(a, b, w)
		var pts := []
		for y: float in r[0]:
			pts.append(Vector3(x, y, 0))
		slat(MS._s(k, "x_stave", part), pts, Vector3(signf(x), 0, 0), r[1], ht, _tone(c, seed * 31.0, 0.08), seed, 0.0032)
	for sx: float in [-1.0, 1.0]:
		pole.call("Front", sx * 0.3, -F_P, P_H, FOOT, 0.01, 0.2 + sx * 0.07)
		pole.call("Rear", sx * 0.244, -K_P, P_R, FOOT, 0.01, 0.5 + sx * 0.07)
		pole.call("Strut", sx * 0.272, 0.0, J_N - 0.001, 0.0155, 0.0085, 0.8 + sx * 0.05)
		# the notches the strut's bar rests in
		var teeth := []
		for p: Vector2 in [Vector2(0.655, 0.0165), Vector2(0.662, 0.031), Vector2(0.7, 0.037), Vector2(0.709, 0.0237), Vector2(0.735, 0.0237), Vector2(0.739, 0.039), Vector2(0.757, 0.037), Vector2(0.766, 0.0237), Vector2(0.792, 0.0237), Vector2(0.796, 0.039), Vector2(0.83, 0.031), Vector2(0.838, 0.0165)]:
			teeth.append(Vector2(p.y, p.x))
		cut(MS._s(k, "x_stave", "Rear"), Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(sx * 0.244, 0, 0)), teeth, 0.0092, _tone(c, 5.0, 0.05).darkened(0.06), 0.36, Vector2(0, 1), 0.0015, 0.004)
		# bolts: through P, and where the strut hangs
		var bolts := MS._s(k, "x_steel", "Front")
		for y: float in [0.0, P_J]:
			MS._turn(bolts, Transform3D(MS._to(Vector3(sx, 0, 0)), Vector3(sx * 0.3095, y, 0)), [[0.0125, 0.0, STEEL], [0.0125, 0.0018], [0.0085, 0.0022], [0.0082, 0.005], [0.005, 0.0075], [0.0, 0.0082]], 12)
			rod(bolts, Vector3(sx * 0.255, y, 0), Vector3(sx * 0.29, y, 0), 0.0045, STEEL, 0.3, 8)
	rod(MS._s(k, "x_stave", "Front"), Vector3(-0.291, P_H, 0), Vector3(0.291, P_H, 0), BAR, c, 0.12, 14)
	rod(MS._s(k, "x_stave", "Front"), Vector3(-0.291, -F_P, 0), Vector3(0.291, -F_P, 0), 0.011, c.darkened(0.05), 0.42, 10)
	rod(MS._s(k, "x_stave", "Rear"), Vector3(-0.235, -K_P, 0), Vector3(0.235, -K_P, 0), BAR, c, 0.72, 14)
	rod(MS._s(k, "x_stave", "Rear"), Vector3(-0.235, P_R, 0), Vector3(0.235, P_R, 0), 0.0125, c.darkened(0.05), 0.92, 10)
	rod(MS._s(k, "x_stave", "Rear"), Vector3(-0.235, 0.845, 0), Vector3(0.235, 0.845, 0), 0.0105, c.darkened(0.03), 0.22, 10)
	rod(MS._s(k, "x_stave", "Strut"), Vector3(-0.264, J_N, 0), Vector3(0.264, J_N, 0), 0.011, c, 0.62, 10)
	k["~Canvas"] = ["x_awning", _stages(func(u: float) -> Array: return _canvas(u, look), AABB(Vector3(-0.3, 0, -0.9), Vector3(0.6, 1.15, 1.7)))]


# ---------------------------------------------------------------- the lounger

const LOUNGERS := {
	"teak": ["x_stave", Color(0.6, 0.38, 0.2), Color(0.95, 0.94, 0.89), Color(0.16, 0.34, 0.52), [Color(0.18, 0.55, 0.72), Color(0.96, 0.95, 0.9)]],
	"white": ["x_lacquer", Color(0.93, 0.93, 0.91), Color(0.13, 0.65, 0.68), Color(0.96, 0.96, 0.92), [Color(0.96, 0.45, 0.4), Color(0.98, 0.95, 0.88)]],
	"sunny": ["x_stave", Color(0.55, 0.33, 0.18), Color(0.99, 0.78, 0.22), Color(0.97, 0.96, 0.9), [Color(0.93, 0.3, 0.45), Color(0.99, 0.85, 0.35)]],
	"leaves": ["x_stave", Color(0.6, 0.38, 0.2), Color(0.95, 0.895, 0.765), Color(0.07, 0.36, 0.25), [Color(0.09, 0.42, 0.28), Color(0.95, 0.91, 0.8)], "x_jungle"],
	"lemons": ["x_lacquer", Color(0.93, 0.93, 0.91), Color(0.66, 0.88, 0.87), Color(0.99, 0.8, 0.17), [Color(0.99, 0.8, 0.17), Color(0.97, 0.97, 0.93)], "x_lemons"],
}   # wood, its color, cushions, their piping, the towel, and the cloth if it is printed (fine_shaders.gd modes 175, 176)
const PILLOWS := {"leaves": Vector2(0.0, 0.84), "lemons": Vector2(0.03, 0.71)}   # (where their prints are cut for the pillow)
const HINGE := Vector2(-0.17, 0.3205)
const RAISED := 42.0
const PROP_AT := 0.4         # where its prop is hinged, along the back
const PROP := 0.35
const RACK := 0.2715         # how high its foot rests
const WHEEL := 0.1


static func lounger_places(u: float) -> Dictionary:
	var a := deg_to_rad(RAISED) * u
	var back := _along(HINGE, Vector2(-cos(a), sin(a)))
	var j := back * Vector3(0, PROP_AT, -0.02)
	var n := Vector2(j.z - sqrt(PROP * PROP - (j.y - RACK) * (j.y - RACK)), RACK)
	return {"Back": back, "Prop": _along(Vector2(j.z, j.y), n - Vector2(j.z, j.y))}


# How far along cloth that lies high(p) high each place in `ps` is, measured over its curve from the first one.
static func _along_cloth(ps: Array, high: Callable) -> Array:
	var out := [0.0]
	for i in range(1, ps.size()):
		out.append(float(out[i - 1]) + Vector2(float(ps[i]) - float(ps[i - 1]), float(high.call(ps[i])) - float(high.call(ps[i - 1]))).length())
	return out


# A long flat cushion lying on z = z0, `half` wide each way, from y0 to y1, sewn into rolls across it, piped round its edge.
# Printed cloth (x_jungle, x_lemons) is laid over every curve of it, not cast down on it from above, or its print would stretch
# at the rolled edges; it starts v0 up the print. Gives how far up the print it ends: the next cushion goes on from there.
static func cushion(k: Dictionary, part: String, xf: Transform3D, half: float, y0: float, y1: float, z0: float, th: float, rolls: int, col: Color, pipe: Color, cloth := "x_awning", v0 := 0.0) -> float:
	const ROLL := 0.042
	var ys := []
	for d: float in [0.0, 0.003, 0.012, 0.027]:
		ys.append(y0 + d)
		ys.append(y1 - d)
	var seams := []
	for i in range(1, rolls):
		var y := lerpf(y0, y1, float(i) / rolls)
		seams.append(y)
		for d: float in [-0.024, -0.009, -0.003, 0.003, 0.009, 0.024]:
			ys.append(y + d)
	for i in rolls:
		ys.append(lerpf(y0, y1, (i + 0.5) / rolls))
	ys.sort()
	var xs := []
	for d: float in [0.0, 0.003, 0.012, 0.027, 0.07]:
		xs.append(-half + d)
	xs.append(0.0)
	for d: float in [0.07, 0.027, 0.012, 0.003, 0.0]:
		xs.append(half - d)
	var edge := func(d: float) -> float: return sqrt(maxf(1.0 - pow(1.0 - minf(d / ROLL, 1.0), 2.0), 0.0))
	var full := func(x: float, y: float) -> float: return float(edge.call(half - absf(x))) * float(edge.call(minf(y - y0, y1 - y)))
	var mid := z0 + th * 0.45
	var printed := cloth != "x_awning"
	var st := MS._s(k, cloth, part)
	var seam := func(y: float) -> float:
		var g := 0.0
		for s: float in seams:
			g = maxf(g, 1.0 / (1.0 + pow((y - s) / 0.0085, 2.0)))
		return g
	var high := func(x: float, y: float) -> float:
		return th * 0.55 * float(full.call(x, y)) * (1.0 + 0.1 * (1.0 - pow(x / half, 2.0)) - 0.46 * float(seam.call(y)))
	var ys2 := [y0, y0 + 0.003, y0 + 0.012, y0 + ROLL, y1 - ROLL, y1 - 0.012, y1 - 0.003, y1]
	var us := xs   # (where on the cloth each row and column is, above and below)
	var vs := ys
	var us2 := xs
	var vs2 := ys2
	if printed:
		var from := func(ps: Array, by: float) -> Array: return ps.map(func(p: float) -> float: return p + by)
		var roll := lerpf(y0, y1, 0.5 / rolls)
		us = _along_cloth(xs, func(x: float) -> float: return high.call(x, roll))
		vs = from.call(_along_cloth(ys, func(y: float) -> float: return high.call(0.0, y)), v0)
		us2 = _along_cloth(xs, func(x: float) -> float: return th * 0.45 * float(full.call(x, (y0 + y1) * 0.5)))
		vs2 = from.call(_along_cloth(ys2, func(y: float) -> float: return th * 0.45 * float(full.call(0.0, y))), v0)
		us = from.call(us, -0.5 * float(us[-1]))
		us2 = from.call(us2, -0.5 * float(us2[-1]))
	var top := func(i: int, j: int) -> Array:
		var g: float = seam.call(ys[i])
		return [xf * Vector3(xs[j], ys[i], mid + float(high.call(xs[j], ys[i]))), _al(col.darkened(0.28 * g * g), 1.0), Vector2(us[j], vs[i])]
	MS._sheet(st, ys.size() - 1, xs.size() - 1, top, xf.basis.z, 0.15)
	MS._sheet(st, 7, xs.size() - 1, func(i: int, j: int) -> Array:
		return [xf * Vector3(xs[j], ys2[i], mid - th * 0.45 * float(full.call(xs[j], ys2[i]))), _al(col.darkened(0.05), 1.0), Vector2(us2[j], vs2[i])], -xf.basis.z, 0.15)
	var ring := bent([Vector3(0, y0, mid), Vector3(half, y0, mid), Vector3(half, y1, mid), Vector3(-half, y1, mid), Vector3(-half, y0, mid), Vector3(0, y0, mid)], 0.016, 4)
	for i in ring.size():
		ring[i] = xf * (ring[i] as Vector3)
	tube(st, ring, 0.0052, _al(pipe, 0.5 if printed else 1.0), 6, 0.4, false)
	return vs[-1]


static func _lounger(k: Dictionary, look: String) -> void:
	var l: Array = LOUNGERS[look]
	var b: String = l[0]
	var c: Color = l[1]
	var much := 0.12 if b == "x_stave" else 0.02
	var st := MS._s(k, b)
	var steel := MS._s(k, "x_steel")
	for sx: float in [-1.0, 1.0]:
		var r := _round_ends(-0.925, 0.925, 0.034)
		var pts := []
		for z: float in r[0]:
			pts.append(Vector3(sx * 0.32, 0.276, z))
		slat(st, pts, Vector3(sx, 0, 0), r[1], 0.0135, _tone(c, 2.0 + sx, much), 0.2 + sx * 0.08, 0.004)
		# the front legs, and the short ones the axle goes through
		slat(st, [Vector3(sx * 0.2915, 0.0, 0.79), Vector3(sx * 0.2915, 0.303, 0.735)], Vector3(sx, 0, 0), [0.021, 0.034], 0.0145, _tone(c, 5.0 + sx, much), 0.55 + sx * 0.08, 0.004)
		r = _round_ends(WHEEL, 0.29, 0.027, true, false)
		pts = []
		for y: float in r[0]:
			pts.append(Vector3(sx * 0.2915, y, -0.655 - (y - 0.1) * 0.14))
		slat(st, pts, Vector3(sx, 0, 0), r[1], 0.0145, _tone(c, 8.0 + sx, much), 0.75 + sx * 0.08, 0.004)
		for p: Vector2 in [Vector2(0.287, 0.739), Vector2(0.255, 0.744), Vector2(0.285, -0.683), Vector2(0.252, -0.678)]:
			screw(steel, Vector3(sx * 0.3335, p.x, p.y), Vector3(sx, 0, 0), 0.0075, STEEL if b == "x_lacquer" else BRASS, 10)
		_wheel(k, Vector3(sx * 0.351, WHEEL, -0.655), sx, l)
		# the rack its prop stands in
		var teeth := [Vector2(-0.945, 0.243), Vector2(-0.945, 0.268)]
		for i in 8:
			var z := -0.93 + i * 0.045
			teeth.append_array([Vector2(z, 0.262), Vector2(z + 0.019, 0.262), Vector2(z + 0.023, 0.281), Vector2(z + 0.041, 0.274)])
		teeth.append_array([Vector2(-0.56, 0.268), Vector2(-0.55, 0.243)])
		cut(st, Transform3D(SIDE, Vector3(sx * 0.2975, 0, 0)), teeth, 0.0085, _tone(c, 12.0, much).darkened(0.05), 0.33, Vector2(1, 0), 0.0015, 0.003)
	rod(steel, Vector3(-0.357, WHEEL, -0.655), Vector3(0.357, WHEEL, -0.655), 0.008, STEEL, 0.4, 10)
	rod(st, Vector3(-0.28, 0.125, 0.767), Vector3(0.28, 0.125, 0.767), 0.012, _al(c, 1.0), 0.6, 10)
	for z: float in [0.915, -0.915]:
		slat(st, [Vector3(-0.307, 0.27, z), Vector3(0.307, 0.27, z)], Vector3(0, 0, signf(z)), 0.026, 0.011, _tone(c, 15.0 + z, much), 0.5 + z * 0.3)
	for i in 9:
		var z := 0.905 - i * 0.127
		slat(st, [Vector3(-0.316, 0.3185, z), Vector3(0.316, 0.3185, z)], Vector3.UP, 0.032, 0.008, _tone(c, 17.0 + i, much), 0.07 * i + 0.1)
	# its back: two rails, slats, and the bar the prop hangs on
	var at := lounger_places(1.0)
	for p: String in at:
		k["@" + p] = at[p]
	var sb := MS._s(k, b, "Back")
	for sx: float in [-1.0, 1.0]:
		var r := _round_ends(0.0, 0.735, 0.0175)
		var pts := []
		for y: float in r[0]:
			pts.append(Vector3(sx * 0.255, y, -0.0195))
		slat(sb, pts, Vector3.BACK, r[1], 0.0115, _tone(c, 29.0 + sx, much), 0.6 + sx * 0.06)
		slat(MS._s(k, b, "Prop"), [Vector3(sx * 0.222, -0.012, 0), Vector3(sx * 0.222, PROP + 0.004, 0)], Vector3(sx, 0, 0), 0.0125, 0.0075, _tone(c, 32.0 + sx, much), 0.3)
	for i in 6:
		var y := 0.045 + i * 0.13
		slat(sb, [Vector3(-0.302, y, 0), Vector3(0.302, y, 0)], Vector3.BACK, 0.032, 0.008, _tone(c, 40.0 + i, much), 0.09 * i + 0.13)
	rod(MS._s(k, "x_steel", "Back"), Vector3(-0.275, 0, -0.0195), Vector3(0.275, 0, -0.0195), 0.006, STEEL, 0.4, 8)
	rod(MS._s(k, "x_steel", "Back"), Vector3(-0.245, PROP_AT, -0.02), Vector3(0.245, PROP_AT, -0.02), 0.006, STEEL, 0.4, 8)
	rod(MS._s(k, "x_steel", "Prop"), Vector3(-0.3, PROP, 0), Vector3(0.3, PROP, 0), 0.007, STEEL, 0.4, 10)
	# the cushions, a pillow for the head, and a towel rolled up at the foot
	var seat := Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP), Vector3(0, 0.3268, 0.93))
	if l.size() > 5:   # (printed: one length of cloth from the foot to the head, and the pillow cut from it too)
		var on := cushion(k, "Body", seat, 0.292, 0.0, 1.05, 0.0, 0.075, 9, Color.WHITE, l[3], l[5])
		cushion(k, "Back", Transform3D(), 0.292, 0.012, 0.745, 0.0084, 0.075, 6, Color.WHITE, l[3], l[5], on)
		_pillow(MS._s(k, l[5], "Back"), Vector3(0, 0.615, 0.122), Vector3(0.205, 0.088, 0.05), Color.WHITE, l[3], PILLOWS[look])
	else:
		cushion(k, "Body", seat, 0.292, 0.0, 1.05, 0.0, 0.075, 9, l[2], l[3])
		cushion(k, "Back", Transform3D(), 0.292, 0.012, 0.745, 0.0084, 0.075, 6, l[2], l[3])
		_pillow(MS._s(k, "x_awning", "Back"), Vector3(0, 0.615, 0.122), Vector3(0.205, 0.088, 0.05), l[3], l[2])
	_towel(k, Vector3(0.03, 0.4595, 0.765), 0.235, l[4])


# `cut`: which spot of a printed cloth comes to lie on its middle (none: plain cloth).
static func _pillow(st: SurfaceTool, c: Vector3, h: Vector3, col: Color, pipe: Color, cut = null) -> void:
	var out := func(a: float) -> Vector2:   # (its outline: a rectangle with drawn-in sides)
		var s := sin(a)
		var o := cos(a)
		var p := 1.0 / pow(pow(absf(o), 5.0) + pow(absf(s), 5.0), 0.2)
		return Vector2(o * p * h.x * (1.0 - 0.05 * (1.0 - pow(absf(s * p), 2.0))), s * p * h.y * (1.0 - 0.13 * (1.0 - pow(absf(o * p), 2.0))))
	const N := 32
	var at := func(i: int, j: int) -> Vector3:
		var f := sin(PI * 0.5 * i / 6.0)
		var p: Vector2 = out.call(TAU * (j % N) / N)
		p *= f
		var up := pow(1.0 - pow(f, 2.6), 0.62)
		var crease := 0.05 * sin(TAU * 7.0 * j / N) * f * (1.0 - f) * 4.0
		return Vector3(p.x, p.y, h.z * maxf(up - crease * 0.5 * up, 0.0))
	var over := {}   # (printed: how far over its curve each point is from the middle)
	if cut != null:
		for j in N + 1:
			var far := 0.0
			for i in range(1, 7):
				far += (at.call(i, j) as Vector3).distance_to(at.call(i - 1, j))
				over[Vector2i(i, j)] = far
	for sg: float in [1.0, -1.0]:
		MS._sheet(st, 6, N, func(i: int, j: int) -> Array:
			var p: Vector3 = at.call(i, j)
			var uv := Vector2(p.x, p.y)
			if cut != null:
				uv = (cut as Vector2) + uv.normalized() * float(over.get(Vector2i(i, j), 0.0))
			return [c + p * Vector3(1, 1, sg), _al(col, 1.0), uv], func(p: Vector3) -> Vector3: return Vector3(0, 0, sg), 0.5)
	var ring := []
	for j in N + 1:
		var p: Vector2 = out.call(TAU * (j % N) / N)
		ring.append(c + Vector3(p.x, p.y, 0))
	tube(st, ring, 0.0048, _al(pipe, 1.0 if cut == null else 0.5), 6, 0.6, false)


# Rolled up: a spiral, seen at its ends, its last turn's edge along the top.
static func _towel(k: Dictionary, c: Vector3, half: float, cols: Array) -> void:
	const N := 30
	var r := func(j: int) -> float: return 0.0545 + 0.0042 * j / N
	var st := MS._s(k, "x_cloth")
	var bands := [[0.0, 0.1, 1], [0.1, 0.16, 0], [0.16, 0.19, 1], [0.19, 0.25, 0], [0.25, 0.75, 1], [0.75, 0.81, 0], [0.81, 0.84, 1], [0.84, 0.9, 0], [0.9, 1.0, 1]]
	var on := func(x: float, j: int, rr: float) -> Vector3:
		var a := 0.9 - TAU * j / N
		return c + Vector3(x, sin(a) * rr, cos(a) * rr)
	for e: Array in bands:
		var col := _al(cols[int(e[2])], 0.75)
		MS._sheet(st, 1, N, func(i: int, j: int) -> Array:
			var x := lerpf(-half, half, float(e[i]))
			return [on.call(x, j, r.call(j)), col, Vector2(x, TAU * j / N * 0.056)], func(p: Vector3) -> Vector3: return (p - c) * Vector3(0, 1, 1), 0.2)
		MS._sheet(st, 1, 1, func(i: int, j: int) -> Array:
			var x := lerpf(-half, half, float(e[i]))
			return [on.call(x, 0, 0.0545 if j == 0 else 0.0587), col.darkened(0.1), Vector2(x, j * 0.004)], Vector3(0, cos(0.9), -sin(0.9)), 0.2)
	for sx: float in [-1.0, 1.0]:   # (its ends: turn upon turn, the middle drawn in)
		MS._sheet(st, 10, N, func(i: int, j: int) -> Array:
			var f := (i + 1.0) / 11.0 if i < 10 else 1.0
			var rr: float = float(r.call(j)) * f
			var lay := 0.5 + 0.5 * cos(PI * i)
			return [on.call(sx * (half - 0.0045 * lay * float(i < 10) - 0.006 * (1.0 - f)), j, rr), _al((cols[1] as Color).darkened(0.32 * lay), 0.75), Vector2(rr, TAU * j / N * 0.03)], Vector3(sx, 0, 0), 0.3)
		screw(st, c + Vector3(sx * (half - 0.0125), 0, 0), Vector3(sx, 0, 0), 0.0065, _al(cols[1], 0.75), 10)


static func _wheel(k: Dictionary, at: Vector3, sx: float, l: Array) -> void:
	var xf := Transform3D(MS._to(Vector3(sx, 0, 0)), at)
	var tyre := Color(0.09, 0.09, 0.1, 0.15)
	var rim: Color = _al(l[2], 0.45)
	MS._turn(MS._s(k, "x_plastic"), xf, [[0.081, -0.0125, tyre], [0.09, -0.014], [0.097, -0.0105], [0.1, -0.004], [0.1, 0.004], [0.097, 0.0105], [0.09, 0.014], [0.081, 0.0125]], 32, 0.2)
	MS._turn(MS._s(k, "x_plastic"), xf, [[0.066, -0.009, rim], [0.081, -0.0105], [0.0825, 0.0, null, true], [0.081, 0.0105, null, true], [0.066, 0.009], [0.0645, 0.0, null, true], [0.066, -0.009]], 32, 0.4)
	MS._turn(MS._s(k, "x_plastic"), xf, [[0.021, -0.011, rim], [0.021, 0.0125], [0.015, 0.0165], [0.0, 0.0175]], 18, 0.4)
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		slat(MS._s(k, "x_plastic"), [xf * (d * 0.017), xf * (d * 0.0675)], xf.basis.y, [0.0115, 0.0075], 0.006, rim, 0.4, 0.002, 0.002)


# ---------------------------------------------------------------- the lawn chair

const LAWNS := {
	"green": [Color(0.13, 0.56, 0.3), 0.0, Color(0.95, 0.95, 0.91), 1.0, true],
	"orange": [Color(0.96, 0.45, 0.13), 1.0, Color(0.99, 0.8, 0.27), 0.0, true],
	"aqua": [Color(0.12, 0.7, 0.74), 1.0, Color(0.97, 0.55, 0.68), 0.0, false],
}   # the straps lengthwise (alpha 0: with two white stripes), the ones across, wooden arms?
const WIDE := 0.245
const PIPE := 0.0125
const ALU := Color(0.78, 0.8, 0.82, 0.3)


static func _spine() -> Array:   # (the seat and the back from the side: front, down to the bend, up to the top)
	return bent([Vector3(0, 0.44, 0.235), Vector3(0, 0.4, -0.2), Vector3(0, 0.855, -0.345)], 0.075, 6)


# The webbing at a dip d (0 at rest, 1 somebody sits down hard).
static func _web(d: float, look: String) -> Array:
	var a := Umbrella._begin()
	var line := _spine()
	var run := [0.0]
	for i in range(1, line.size()):
		run.append(float(run[i - 1]) + (line[i] as Vector3).distance_to(line[i - 1]))
	var total: float = run[line.size() - 1]
	var bend := 0.4368   # (how far along the seat meets the back)
	var on := func(s: float) -> Array:   # [place, along]
		var i := 0
		while i < line.size() - 2 and float(run[i + 1]) < s:
			i += 1
		var e := [line[i], ((line[i + 1] as Vector3) - line[i]).normalized()]
		e[0] = (line[i] as Vector3) + (e[1] as Vector3) * (s - float(run[i]))
		# (its way turns smoothly in the bend)
		var t0: Vector3 = ((line[i] as Vector3) - line[i - 1]).normalized() if i > 0 else e[1]
		var t2: Vector3 = ((line[i + 2] as Vector3) - line[i + 1]).normalized() if i < line.size() - 2 else e[1]
		var x := clampf((s - float(run[i])) / (float(run[i + 1]) - float(run[i])), 0.0, 1.0)
		e[1] = ((t0 + (e[1] as Vector3)).lerp((e[1] as Vector3) + t2, x)).normalized()
		return e
	var skin := func(x: float, s: float, off: float) -> Vector3:
		var e: Array = on.call(s)
		var t: Vector3 = e[1]
		var n := Vector3(0, -t.z, t.y)   # (up out of the seat, forward out of the back)
		var across := 1.0 - pow(clampf(x / WIDE, -1.0, 1.0), 2.0)
		var seat := sin(PI * clampf(s / bend, 0.0, 1.0))
		var back := sin(PI * clampf((s - bend) / (total - bend), 0.0, 1.0))
		var sag := across * (seat * (0.014 + 0.085 * d) + back * (0.012 + 0.03 * d))
		return (e[0] as Vector3) + Vector3(x, 0, 0) + n * (off + PIPE + 0.0016 - sag)
	var ways := [-0.184, -0.092, 0.0, 0.092, 0.184]                  # the lengthwise ones' middles
	var rungs := [0.055, 0.14, 0.225, 0.31, 0.555, 0.64, 0.725, 0.81]   # the others', along
	const W := 0.0285   # half a strap's width
	const LIFT := 0.0026
	var c: Color = _al(LAWNS[look][0], LAWNS[look][1])
	for i in ways.size():
		var x: float = ways[i]
		var row := []   # [place's middle, along in metres]
		for q in 4:   # (round the front tube)
			var g := deg_to_rad(lerpf(-140.0, -20.0, q / 3.0))
			var e: Array = on.call(0.0)
			var t: Vector3 = e[1]
			row.append([(e[0] as Vector3) + Vector3(x, 0, 0) + (t * sin(g) + Vector3(0, -t.z, t.y) * cos(g)) * (PIPE + 0.0016), (q - 4) * 0.01])
		var stops := [0.0]
		for r in rungs.size():
			stops.append(rungs[r])
			if r < rungs.size() - 1:
				stops.append((float(rungs[r]) + float(rungs[r + 1])) * 0.5)
		stops.append_array([0.39, 0.48, 0.0275, total - 0.02, total])
		stops.sort()
		for s: float in stops:
			row.append([skin.call(x, s, _over(s, rungs, i) * LIFT), s])
		for q in 4:
			var g := deg_to_rad(lerpf(20.0, 140.0, q / 3.0))
			var e: Array = on.call(total)
			var t: Vector3 = e[1]
			row.append([(e[0] as Vector3) + Vector3(x, 0, 0) + (t * sin(g) + Vector3(0, -t.z, t.y) * cos(g)) * (PIPE + 0.0016), total + (q + 1) * 0.01])
		Umbrella._grid(a, row.size() - 1, 2, func(r: int, j: int) -> Vector3: return (row[r][0] as Vector3) + Vector3((j - 1) * W, 0, 0), func(r: int, j: int) -> Array: return [c, Vector2(row[r][1], j - 1.0)], 0.1 * i, true)
	c = _al(LAWNS[look][2], LAWNS[look][3])
	for i in rungs.size():
		var s: float = rungs[i]
		var row := []   # [x, how far off the skin, round the tube?, along]
		var stops := [-WIDE, WIDE, -0.222, 0.222]
		for r in ways.size():
			stops.append(ways[r])
			if r < ways.size() - 1:
				stops.append((float(ways[r]) + float(ways[r + 1])) * 0.5)
		stops.sort()
		for q in 4:
			row.append([-1.0, deg_to_rad(lerpf(-140.0, -20.0, q / 3.0)), true, -WIDE + (q - 4) * 0.01])
		for x: float in stops:
			row.append([x, -_over(x, ways, i) * LIFT, false, x])
		for q in 4:
			row.append([1.0, deg_to_rad(lerpf(20.0, 140.0, q / 3.0)), true, WIDE + (q + 1) * 0.01])
		Umbrella._grid(a, row.size() - 1, 2, func(r: int, j: int) -> Vector3:
			var e: Array = row[r]
			var s1 := s + (j - 1) * W
			if e[2]:
				var o: Array = on.call(s1)
				var t: Vector3 = o[1]
				return (o[0] as Vector3) + Vector3(float(e[0]) * WIDE, 0, 0) + (Vector3.RIGHT * sin(e[1]) + Vector3(0, -t.z, t.y) * cos(e[1])) * (PIPE + 0.0016)
			return skin.call(e[0], s1, e[1]), func(r: int, j: int) -> Array: return [c, Vector2(row[r][3], j - 1.0)], 0.1 * i + 0.05)
	return a


# Over the crossing straps or under them, in turn: +1 or -1 in the middle of each, sliding over between.
static func _over(s: float, at: Array, first: int) -> float:
	if s <= float(at[0]):
		return (1.0 if first % 2 == 0 else -1.0) * smoothstep(float(at[0]) - 0.05, float(at[0]) - 0.01, s)
	for i in at.size() - 1:
		if s <= float(at[i + 1]):
			var x := (s - float(at[i])) / (float(at[i + 1]) - float(at[i]))
			return cos(PI * x) * (1.0 if (first + i) % 2 == 0 else -1.0)
	var last := at.size() - 1
	return (1.0 if (first + last) % 2 == 0 else -1.0) * (1.0 - smoothstep(float(at[last]) + 0.01, float(at[last]) + 0.05, s))


static func _lawn(k: Dictionary, look: String) -> void:
	var st := MS._s(k, "x_steel")
	var line := _spine()
	var loop := []   # (one tube all the way round the seat and the back)
	var pts := [Vector3(0, line[0].y, line[0].z), Vector3(-WIDE, line[0].y, line[0].z)]
	for i in range(1, line.size() - 1):
		pts.append((line[i] as Vector3) + Vector3(-WIDE, 0, 0))
	var top: Vector3 = line[line.size() - 1]
	pts.append_array([Vector3(-WIDE, top.y, top.z), Vector3(WIDE, top.y, top.z)])
	for i in range(line.size() - 2, 0, -1):
		pts.append((line[i] as Vector3) + Vector3(WIDE, 0, 0))
	pts.append_array([Vector3(WIDE, line[0].y, line[0].z), Vector3(0, line[0].y, line[0].z)])
	var rad := []
	for p: Vector3 in pts:
		rad.append(0.045 if absf(p.x) > 0.01 and (p.is_equal_approx(Vector3(p.x, line[0].y, line[0].z)) or p.is_equal_approx(Vector3(p.x, top.y, top.z))) else 0.0)
	loop = bent(pts, rad, 5)
	tube(st, loop, PIPE, ALU, 10, 0.2, false)
	const LOW := 0.016
	var paths := {0.297: [Vector3(0, 0.628, -0.2), Vector3(0, LOW, 0.285)], 0.271: [Vector3(0, 0.628, 0.2), Vector3(0, LOW, -0.315)]}
	for x: float in paths:   # (two pairs of legs, crossing)
		var a: Vector3 = paths[x][0]
		var b: Vector3 = paths[x][1]
		var v := Vector3(x, 0, 0)
		tube(st, bent([a - v, b - v, b + v, a + v], 0.05, 5), PIPE, ALU, 10, 0.5)
		for sx: float in [-1.0, 1.0]:
			tube(MS._s(k, "x_plastic"), [b + Vector3(sx * 0.17, 0, 0), b + Vector3(sx * 0.215, 0, 0)], LOW, Color(0.2, 0.21, 0.22, 0.2), 12, 0.3)
	for sx: float in [-1.0, 1.0]:
		# the bolt where the legs cross, up to the seat; the arm, and the bolt that ties it to the back
		rod(st, Vector3(sx * 0.24, 0.405, 0.0), Vector3(sx * 0.3135, 0.385, 0.0), 0.0055, STEEL, 0.4, 8)
		screw(st, Vector3(sx * 0.31, 0.386, 0.0), Vector3(sx, 0, 0), 0.0105, STEEL, 12)
		rod(st, Vector3(sx * 0.24, 0.637, -0.276), Vector3(sx * 0.29, 0.637, -0.276), 0.0055, STEEL, 0.4, 8)
		var r := _round_ends(-0.275, 0.24, 0.0245)
		var arm := []
		for i in r[0].size():
			var z: float = r[0][i]
			arm.append(Vector3(sx * 0.284, 0.6425 + 0.006 * smoothstep(0.1, 0.24, z), z))
		var wood: bool = LAWNS[look][4]
		slat(MS._s(k, "x_stave" if wood else "x_plastic"), arm, Vector3.UP, r[1], 0.0105, Color(0.62, 0.38, 0.2) if wood else Color(0.94, 0.94, 0.92), 0.4 + sx * 0.1, 0.004)
		for z: float in [-0.2, 0.2]:
			screw(st, Vector3(sx * 0.284, 0.6526 + (0.004 if z > 0.0 else 0.0), z), Vector3.UP, 0.006, STEEL)
	var rest := _web(0.0, look)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rest)
	k["~Web"] = ["x_strap", [m, m, moving(rest, [_web(1.0, look)], AABB(Vector3(-0.35, 0.2, -0.45), Vector3(0.7, 0.75, 0.8)))]]
