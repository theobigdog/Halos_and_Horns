# The tools the electronics are built with (electronics_shapes.gd, electronics_shapes2.gd). k holds the buckets, "part|material": part
# "body" stays put, any other is a node of its own round k["@piv"][part], which E moves; the materials are electronics_look.gd's.
# A place on a face is a Transform3D: x along it, y up it, z out of it. Everything has its normals written (finish_switches.gd).
extends RefCounted

const S = preload("res://scripts/finish2_b18.gd")
const SW = preload("res://scripts/finish_switches.gd")

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const OUT := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))      # what lies face up, stood up to face z
const ALONG := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))     # what lies face up, turned so that it grows along x: its x is z, its z is up

# the kinds of surface (electronics_look.gd), each with a number of its own behind the point
const P := 0.3     # plastic
const M := 1.3     # metal
const H := 2.3     # holes
const C := 3.3     # cloth
const V := 4.3     # veneer
const PCB := 5.3
const R := 6.3     # rubber
const PAPER := 7.3

const BODY := "body|case"
const LIT := "body|lit"
const GLASS := "body|glass"

const BLACK := Color(0.075, 0.076, 0.083)
const SOOT := Color(0.022, 0.022, 0.026)
const INK := Color(0.86, 0.87, 0.88)
const STEEL := Color(0.72, 0.735, 0.76)
const DARK_STEEL := Color(0.36, 0.37, 0.40)
const GOLD := Color(0.93, 0.70, 0.30)
const COPPER := Color(0.86, 0.47, 0.28)
const EMBER := Color(0.80, 0.20, 0.13)


static func at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(x, y, z))


static func face(o: Vector3, out: Vector3, up := Y) -> Transform3D:
	return Transform3D(Basis(up.cross(out), up, out), o)


static func turn(a: float, axis := Z) -> Transform3D:
	return Transform3D(Basis(axis, a), Vector3.ZERO)


# On a face at xf: an outline pushed out through prof [[how far in, how far out, color?], ...].
static func put(k: Dictionary, b: String, xf: Transform3D, ring: Array, prof: Array, col: Color, kind := P, al := 0.2, opt := {}) -> void:
	var o := {"seed": kind, "al": al, "foot": false, "bev": 0.0005}
	o.merge(opt, true)
	SW._cast(S.bag(k, b), xf * Transform3D(OUT, Vector3.ZERO), ring, prof, col, o)


# The same from a level place, upward (closed underneath).
static func rise(k: Dictionary, b: String, xf: Transform3D, ring: Array, prof: Array, col: Color, kind := P, al := 0.2, opt := {}) -> void:
	var o := {"seed": kind, "al": al, "bev": 0.0005}
	o.merge(opt, true)
	SW._cast(S.bag(k, b), xf, ring, prof, col, o)


# An outline on a face from its corners, y up. Gentle turns come out round, sharp ones sharp.
static func poly(pts: Array) -> Array:
	return SW._outline(pts.map(func(v: Vector2) -> Vector2: return Vector2(v.x, -v.y)))


static func rr(w: float, h: float, r: float, seg := 3) -> Array:
	return SW._soft_rect(w, h, r, seg)


static func circle(r: float, n: int) -> Array:
	return SW._circle(r, n)


# A profile h high whose edges are rounded over: by r at the top, by foot at the bottom.
static func soft(h: float, r: float, foot := 0.0, n := 3) -> Array:
	var out := []
	if foot > 0.0:
		out.append([foot + 0.0008, 0.0])
		for i in n + 1:
			var a := PI * 0.5 * i / n
			out.append([foot * (1.0 - sin(a)), foot * (1.0 - cos(a))])
	else:
		out.append([0.0, 0.0])
	for i in n + 1:
		var a := PI * 0.5 * i / n
		out.append([r * (1.0 - cos(a)), h - r + r * sin(a)])
	out.append([r + 0.0008, h])
	return out


# A box with its long edges rounded (r) and its ends rounded over (e): c its middle, s its size, its length along bas.z.
static func pod(k: Dictionary, b: String, c: Vector3, s: Vector3, r: float, e: float, col: Color, kind := P, al := 0.2, bas := Basis(), seg := 4, opt := {}) -> void:
	var o := {"foot": true, "bev": 0.0}
	o.merge(opt, true)
	put(k, b, Transform3D(bas, c - bas.z * s.z * 0.5), rr(s.x, s.y, r, seg), soft(s.z, e, e), col, kind, al, o)


# A plain box with eased edges (44 triangles), or a bare one (12) with bev 0.
static func box(k: Dictionary, b: String, c: Vector3, s: Vector3, bev: float, col: Color, kind := P, al := 0.2, bas := Basis()) -> void:
	if bev <= 0.0:
		SW._cast(S.bag(k, b), Transform3D(bas, c - bas.y * s.y * 0.5), SW._rect(s.x, s.z), [[0.0, 0.0], [0.0, s.y]], col, {"seed": kind, "bev": 0.0, "al": al, "metres": kind >= 2.0 and kind < 6.0})
		return
	SW._cast(S.bag(k, b), Transform3D(bas, c - bas.y * s.y * 0.5), SW._rect(s.x, s.z), [[bev, 0.0], [0.0, bev], [0.0, s.y - bev], [bev, s.y]], col, {"seed": kind, "bev": 0.0, "al": al, "metres": kind >= 2.0 and kind < 6.0})


# A flat face (2 triangles); its uv in metres from its middle.
static func flat(k: Dictionary, b: String, xf: Transform3D, w: float, h: float, col: Color, kind := P, al := 0.2) -> void:
	var q := []
	for p: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		q.append([Vector3(p.x * w, p.y * h, 0), Z, Color(col.r, col.g, col.b, al), Vector2(p.x * w, p.y * h)])
	S.bag(k, b).quad(xf, q[0], q[1], q[2], q[3], kind)


# Turned round xf's z: rows [[radius, how far out, color?], ...] up the outside, over and down inside.
static func turned(k: Dictionary, b: String, xf: Transform3D, rows: Array, n: int, col: Color, kind := P, al := 0.2) -> void:
	var sub := {}
	S.ring(sub, "t", Vector3.ZERO, Z, rows.map(func(r: Array) -> Array: return [r[0], r[1], al, 0.0] if r.size() < 3 else [r[0], r[1], al, 0.0, r[2]]), n, col, kind)
	var from: SW.Bag = sub["t"]
	var to := S.bag(k, b)
	for i in from.v.size():
		to.v.append(xf * from.v[i])
		to.n.append((xf.basis * from.n[i]).normalized())
	to.c.append_array(from.c)
	to.u.append_array(from.u)
	to.w.append_array(from.w)


# A picture frame: the outline's band of width w, t thick, open in its middle down to `deep` behind its front.
static func frame(k: Dictionary, b: String, xf: Transform3D, ring: Array, w: float, t: float, deep: float, col: Color, kind := P, al := 0.2, e := 0.0015) -> void:
	put(k, b, xf, ring, [[0.0, 0.0], [0.0, t - e], [e * 0.3, t - e * 0.3], [e, t], [w - e, t], [w - e * 0.3, t - e * 0.3], [w, t - e], [w, t - deep]], col, kind, al, {"cap": false, "bev": 0.0})


static func words(k: Dictionary, b: String, xf: Transform3D, txt: String, h: float, fit: float, col: Color, kind := P, al := 0.3) -> void:
	S.words(k, b, xf, txt, h, fit, Color(col.r, col.g, col.b, al), kind)


static func sticker(k: Dictionary, xf: Transform3D, w: float, h: float, seed: float, col := Color(0.92, 0.92, 0.90)) -> void:
	S.sticker(k, xf.origin, w, h, 7.0 + seed, xf.basis, col, BODY)


static func screw(k: Dictionary, xf: Transform3D, r: float, a := 0.4, col := STEEL) -> void:
	var t := xf * turn(a)
	put(k, BODY, t, circle(r, 8), [[0.0, -0.0004], [r * 0.12, r * 0.24], [r * 0.5, r * 0.36]], col, M, 0.5, {"bev": 0.0})
	flat(k, BODY, t * at(0, 0, r * 0.36 + 0.0003), r * 1.1, r * 0.26, SOOT)
	flat(k, BODY, t * at(0, 0, r * 0.36 + 0.0005), r * 0.26, r * 1.1, SOOT)


static func cable(k: Dictionary, pts: Array, r: float, col := BLACK, n := 6, bends := 4) -> void:
	S.pipe(k, BODY, S.bend(pts, bends) if bends > 0 else pts, r, n, Color(col.r, col.g, col.b, 0.3), [2, 2], {"seed": R})


# Thin strokes lying on a face (2 triangles a stretch).
static func stroke(k: Dictionary, b: String, xf: Transform3D, pts: Array, w: float, col: Color, kind := P, al := 0.4, closed := false) -> void:
	var m := pts.size()
	var bag := S.bag(k, b)
	var l := []
	for i in m:
		var a: Vector2 = pts[(i - 1 + m) % m] if closed else pts[maxi(i - 1, 0)]
		var c: Vector2 = pts[(i + 1) % m] if closed else pts[mini(i + 1, m - 1)]
		var t := (c - a).normalized()
		var side := Vector2(-t.y, t.x) * w
		l.append([(pts[i] as Vector2) - side, (pts[i] as Vector2) + side])
	for i in (m if closed else m - 1):
		var q := []
		for p: Vector2 in [l[i][0], l[(i + 1) % m][0], l[(i + 1) % m][1], l[i][1]]:
			q.append([Vector3(p.x, p.y, 0), Z, Color(col.r, col.g, col.b, al), p])
		bag.quad(xf, q[0], q[1], q[2], q[3], kind)


static func oval(rx: float, ry: float, n: int, c := Vector2.ZERO) -> Array:
	return range(n).map(func(i: int) -> Vector2: return c + Vector2(cos(TAU * i / n) * rx, sin(TAU * i / n) * ry))


# One horn's outline, its foot from the origin along x, s high, bending over to the side `way`.
static func horn(s: float, way: float, at_x := 0.0) -> Array:
	var out := []
	for e: Array in [[0.0, 0.0], [0.03, 0.36], [0.15, 0.68], [0.36, 0.90], [0.66, 1.0], [0.50, 0.74], [0.415, 0.42], [0.40, 0.0]]:
		out.append(Vector2((at_x + float(e[0]) * s) * way, float(e[1]) * s))
	if way < 0.0:
		out.reverse()
	return out


# Our mark on everything we make: a pair of horns, a halo afloat between their tips, s high. (HORNS: the right one, x and y)
const HORNS := [[0.040, -0.450], [0.200, -0.425], [0.350, -0.320], [0.455, -0.150], [0.480, 0.030], [0.440, 0.215], [0.335, 0.400], [0.352, 0.215], [0.335, 0.060], [0.275, -0.075], [0.175, -0.160], [0.040, -0.190]]
static func mark(k: Dictionary, b: String, xf: Transform3D, s: float, halo: Color, horns: Color, kind := M, al := 0.8, t := 0.0012) -> void:
	for way: float in [-1.0, 1.0]:
		var pts := HORNS.map(func(e: Array) -> Vector2: return Vector2(float(e[0]) * way, e[1]) * s)
		if way < 0.0:
			pts.reverse()
		put(k, b, xf, poly(pts), [[0.0, 0.0], [s * 0.012, t]], horns, kind, al, {"bev": 0.0})
	stroke(k, b, xf * at(0, s * 0.360, t + 0.0009), oval(s * 0.215, s * 0.092, 16), s * 0.050, halo, kind, al, true)


# ---------------------------------------------------------------- things that light up

# A round light guide at xf, uv.x once round it from the top.
static func hoop(k: Dictionary, b: String, xf: Transform3D, r: float, wide: float, high: float, n: int, kind: float, col := Color(1, 1, 1, 0), squash := 1.0) -> void:
	var bag := S.bag(k, b)
	var rows := [[-1.0, 0.0, -0.8], [0.0, 1.0, 0.0], [1.0, 0.0, 0.8]]
	for i in n:
		for j in rows.size() - 1:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := PI * 0.5 - TAU * float(e[0]) / n
				var row: Array = rows[e[1]]
				var d := Vector3(cos(a), sin(a) * squash, 0)
				q.append([d * (r + float(row[0]) * wide) + Z * float(row[1]) * high, (d * float(row[2]) + Z * (1.0 - absf(row[2]) * 0.8)).normalized(), col, Vector2(float(e[0]) / n, 0.0)])
			bag.quad(xf, q[0], q[1], q[2], q[3], kind)


# A straight one along pts, uv.x from u0 to u1.
static func strip(k: Dictionary, b: String, xf: Transform3D, pts: Array, wide: float, high: float, kind: float, u0 := 0.0, u1 := 1.0, col := Color(1, 1, 1, 0)) -> void:
	var bag := S.bag(k, b)
	var m := pts.size()
	for i in m - 1:
		for j in 2:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var p: Vector2 = pts[e[0]]
				var t: Vector2 = ((pts[mini(int(e[0]) + 1, m - 1)] as Vector2) - pts[maxi(int(e[0]) - 1, 0)]).normalized()
				var s := Vector3(-t.y, t.x, 0)
				var o := float(e[1]) - 1.0
				q.append([Vector3(p.x, p.y, 0) + s * o * wide + Z * high * (1.0 - absf(o)), (s * o + Z).normalized(), col, Vector2(lerpf(u0, u1, float(e[0]) / (m - 1)), 0.0)])
			bag.quad(xf, q[0], q[1], q[2], q[3], kind)


# A small lamp: a lens in a rim.
static func lamp(k: Dictionary, xf: Transform3D, r: float, col: Color, kind := 0.0, low := 0.06, b := LIT) -> void:
	turned(k, BODY, xf, [[r * 1.5, -0.0004], [r * 1.5, r * 0.3], [r * 1.25, r * 0.5], [r, r * 0.4], [r, 0.0]], 9, BLACK, P, 0.6)
	turned(k, b, xf, [[r, r * 0.05], [r * 0.8, r * 0.5], [r * 0.45, r * 0.75], [0.0, r * 0.84]], 9, col, kind, low)


# A flat patch that lights up, w by h.
static func pane(k: Dictionary, b: String, xf: Transform3D, w: float, h: float, col: Color, kind: float, low := 0.0) -> void:
	var q := []
	for p: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		q.append([Vector3((p.x - 0.5) * w, (p.y - 0.5) * h, 0), Z, Color(col.r, col.g, col.b, low), p])
	S.bag(k, b).quad(xf, q[0], q[1], q[2], q[3], kind)


# ---------------------------------------------------------------- sockets, vents, fans

static func port(k: Dictionary, xf: Transform3D, w: float, h: float, tongue := true, col := STEEL) -> void:
	put(k, BODY, xf, SW._rect(w, h), [[0.0, 0.0], [0.0, 0.0016], [0.0008, 0.0016], [0.0008, 0.0002]], col, M, 0.4, {"cap": false, "bev": 0.0})
	flat(k, BODY, xf * at(0, 0, 0.0005), w - 0.0014, h - 0.0014, SOOT, P, 0.0)
	if tongue:
		flat(k, BODY, xf * at(0, h * 0.14, 0.0011), w * 0.72, h * 0.24, Color(0.16, 0.17, 0.20), P, 0.4)


static func jack(k: Dictionary, xf: Transform3D, r: float, col := STEEL, kind := M) -> void:
	turned(k, BODY, xf, [[r, 0.0], [r, 0.0014], [r * 0.82, 0.002], [r * 0.5, 0.002], [r * 0.5, 0.0004]], 10, col, kind, 0.5)
	put(k, BODY, xf, circle(r * 0.52, 8), [[0.0, 0.0002], [0.0, 0.0005]], SOOT, P, 0.0, {"bev": 0.0})


static func inlet(k: Dictionary, xf: Transform3D) -> void:
	put(k, BODY, xf, rr(0.034, 0.028, 0.003, 2), [[0.0, 0.0], [0.0, 0.0022], [0.0042, 0.0022], [0.0042, 0.0004]], BLACK, P, 0.5, {"cap": false})
	flat(k, BODY, xf * at(0, 0, 0.0007), 0.027, 0.0205, SOOT, P, 0.0)
	for e: Array in [[-0.007, -0.003], [0.007, -0.003], [0.0, 0.0045]]:
		box(k, BODY, xf * Vector3(e[0], e[1], 0.0016), Vector3(0.0018, 0.0044, 0.003), 0.0, STEEL, M, 0.6, xf.basis)


# A field of louvers w by h: dark behind, n bars across it.
static func louvers(k: Dictionary, xf: Transform3D, w: float, h: float, n: int, col: Color, kind := P, al := 0.2, bar := 0.5, high := 0.0026) -> void:
	flat(k, BODY, xf * at(0, 0, 0.0004), w, h, SOOT, P, 0.0)
	for i in n:
		box(k, BODY, xf * Vector3(0, h * ((i + 0.5) / n - 0.5), high * 0.5 + 0.0002), Vector3(w, h / n * bar, high), 0.0, col, kind, al, xf.basis)


# What a fan sits in: a square of side s with a round hole of radius r, t thick, its front at xf. (n: 4 more than a multiple of 8, or its
# corners are cut off)
static func mount(k: Dictionary, xf: Transform3D, s: float, r: float, t: float, col: Color, al := 0.3, n := 28) -> void:
	var bag := S.bag(k, BODY)
	var c := Color(col.r, col.g, col.b, al)
	var ring := []
	for i in n:
		var a := TAU * (i + 0.5) / n
		var d := Vector2(cos(a), sin(a))
		ring.append([d * r, d * (s * 0.5 / maxf(absf(d.x), absf(d.y)))])
	for i in n:
		var j := (i + 1) % n
		var a: Vector2 = ring[i][0]
		var b: Vector2 = ring[j][0]
		var ao: Vector2 = ring[i][1]
		var bo: Vector2 = ring[j][1]
		for side: float in [0.0, 1.0]:
			var nn := Z if side == 0.0 else -Z
			var z := -t * side
			bag.quad(xf, [Vector3(a.x, a.y, z), nn, c, a], [Vector3(b.x, b.y, z), nn, c, b], [Vector3(bo.x, bo.y, z), nn, c, bo], [Vector3(ao.x, ao.y, z), nn, c, ao], P)
		bag.quad(xf, [Vector3(a.x, a.y, 0), Vector3(-a.x, -a.y, 0).normalized(), c, a], [Vector3(b.x, b.y, 0), Vector3(-b.x, -b.y, 0).normalized(), c, b],
				[Vector3(b.x, b.y, -t), Vector3(-b.x, -b.y, 0).normalized(), c, b], [Vector3(a.x, a.y, -t), Vector3(-a.x, -a.y, 0).normalized(), c, a], P)
		var o := (ao + bo) * 0.5
		var w := Vector3(signf(o.x), 0, 0) if absf(o.x) > absf(o.y) else Vector3(0, signf(o.y), 0)
		bag.quad(xf, [Vector3(ao.x, ao.y, 0), w, c, ao], [Vector3(bo.x, bo.y, 0), w, c, bo], [Vector3(bo.x, bo.y, -t), w, c, bo], [Vector3(ao.x, ao.y, -t), w, c, ao], P)


# A fan's blades and hub, a part of its own that the light's shader turns about its z (electronics_look.gd, kind 6). Its front at xf.
static func blades(k: Dictionary, part: String, xf: Transform3D, r: float, n: int, deep: float, seed: float, col := Color(0.44, 0.44, 0.48, 0.0)) -> void:
	piv(k, part, xf)
	var bag := S.bag(k, part + "|lit")
	var kind := 6.0 + seed
	var steps := 3
	for i in n:
		var a0 := TAU * i / n
		for j in steps:
			var q := []
			for e: Array in [[j, 0.0], [j + 1, 0.0], [j + 1, 1.0], [j, 1.0]]:
				var f := lerpf(0.30, 0.97, float(e[0]) / steps)
				var wide := TAU / n * lerpf(0.86, 0.98, float(e[0]) / steps)
				var a := a0 + 0.55 * pow(f, 1.6) + wide * (float(e[1]) - 0.5)
				var d := Vector3(cos(a), sin(a), 0)
				var way := Vector3(-sin(a), cos(a), 0)
				q.append([d * r * f + Z * deep * (0.5 - float(e[1])) * 0.8, (Z + way * 0.75).normalized(), col, Vector2.ZERO])
			bag.quad(Transform3D(), q[0], q[1], q[2], q[3], kind)
	turned(k, part + "|lit", Transform3D(), [[r * 0.33, -deep * 0.5], [r * 0.33, deep * 0.4], [r * 0.29, deep * 0.55], [0.0, deep * 0.6]], 14, col.darkened(0.45), kind, 0.0)


# A wire guard over it.
static func guard(k: Dictionary, xf: Transform3D, r: float, rings: int, n: int, col := DARK_STEEL, w := 0.0011) -> void:
	for i in rings:
		var f := r * (1.0 - 0.8 * float(i) / rings)
		turned(k, BODY, xf, [[f + w, 0.0], [f, w * 1.7], [f - w, 0.0]], n, col, M, 0.4)
	for a: float in [PI * 0.25, PI * 0.75]:
		box(k, BODY, xf * Vector3(0, 0, -w * 0.3), Vector3(r * 2.06, w * 1.8, w * 1.8), 0.0, col, M, 0.4, xf.basis * Basis(Z, a))


static func piv(k: Dictionary, part: String, xf: Transform3D) -> void:
	var pv: Dictionary = k.get("@piv", {})
	pv[part] = xf
	k["@piv"] = pv


# ---------------------------------------------------------------- screens

# A screen w by h with its middle at xf, bulging by `bulge` (an old tube) and its corners cut round by r.
static func screen(k: Dictionary, xf: Transform3D, w: float, h: float, program: int, bulge := 0.0, r := 0.0) -> void:
	piv(k, "screen", xf)
	k["@screen"] = [w / h, program]
	var bag := S.bag(k, "screen|screen")
	var n := 1 if bulge <= 0.0 else 10
	var m := 1 if bulge <= 0.0 else 8
	var pt := func(i: int, j: int) -> Array:
		var u := Vector2(float(i) / n, float(j) / m) * 2.0 - Vector2.ONE
		if r > 0.0:   # (squeezed toward a round-cornered shape at its edge)
			var e := maxf(absf(u.x), absf(u.y))
			var full := absf(u.x * u.y) / maxf(e * e, 0.001)
			u *= 1.0 - 0.055 * pow(full, 3.0) * e
		var z := bulge * (1.0 - 0.5 * (u.x * u.x + u.y * u.y))
		var nn := Vector3(u.x * bulge * 2.0 / w, u.y * bulge * 2.0 / h, 1.0).normalized()
		return [Vector3(u.x * w * 0.5, u.y * h * 0.5, z), nn, Color.WHITE, Vector2(u.x * 0.5 + 0.5, 0.5 - u.y * 0.5)]
	for i in n:
		for j in m:
			bag.quad(Transform3D(), pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1), 0.0)
