# Three tree houses people might have built (tree_house_looks.gd): a pirate lookout under an old sail, a clubhouse of crayons and pencils, a
# scouts' hideout in camouflage.
extends RefCounted

const P = preload("res://scripts/tree_house_looks_parts.gd")
const Pen = preload("res://scripts/yard_sale_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

const GOLD := Color(1.0, 0.76, 0.30)
const HEMP := Color(0.82, 0.70, 0.48)
const INK := Color(0.10, 0.10, 0.14)
const IRON := Color(0.30, 0.29, 0.31)


static func draw(k: Pen, look: int) -> void:
	match look:
		0: _pirate(k)
		1: _crayons(k)
		2: _scouts(k)


# The two slopes of a roof as cloth, one flat color a cell: f(side -1 or 1, along, down) -> color. nz x nx cells a side; `sag` metres in the middle.
static func _canvas(k: Pen, ridge: float, over: float, z0: float, z1: float, nz: int, nx: int, sag: float, f: Callable, lift := 0.0) -> void:
	var s := (ridge - P.EAVE) / P.WX
	for sx: float in [-1.0, 1.0]:
		var nn := Vector3(sx * s, 1, 0).normalized()
		var at := func(u: float, v: float) -> Vector3:   # (u along, v down)
			var x := over * v
			return Vector3(sx * x, ridge - s * x, lerpf(z0, z1, u)) + nn * (lift - sag * sin(PI * v) * (0.55 + 0.45 * absf(sin(PI * 3.0 * u))))
		for i in nz:
			for j in nx:
				var ids := []
				var col: Color = f.call(sx, i, j)
				for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var u := float(q[0]) / nz
					var v := float(q[1]) / nx
					var p: Vector3 = at.call(u, v)
					var n: Vector3 = ((at.call(u + 0.01, v) as Vector3) - p).cross((at.call(u, v + 0.01) as Vector3) - p).normalized()
					if n.dot(nn) < 0.0:
						n = -n
					var long := absf(z1 - z0)
					ids.append(k.cloth.add(p, n, Pen.a(col, 0.0), Vector2(u * long, v * over * 1.15), Vector2(minf(u, 1.0 - u) * long, (1.0 - v) * over * 1.15)))
				k.cloth.quad(ids[0], ids[1], ids[2], ids[3])


static func _canvas_solid(k: Pen, ridge: float, over: float, z0: float, z1: float) -> void:
	var s := (ridge - P.EAVE) / P.WX
	for sx: float in [-1.0, 1.0]:
		var nn := Vector3(sx * s, 1, 0).normalized()
		var e0 := Vector3(0, ridge, z0)
		var e1 := Vector3(0, ridge, z1)
		var d := Vector3(sx * over, -s * over, 0)
		k.hull([e0, e1, e0 + d, e1 + d, e0 - nn * 0.05, e1 - nn * 0.05, e0 + d - nn * 0.05, e1 + d - nn * 0.05])


# ---------------------------------------------------------------- the pirate lookout

static func _pirate(k: Pen) -> void:
	var tar := Color(0.30, 0.20, 0.14)
	var oak := Color(0.62, 0.42, 0.25)
	var red := Color(0.68, 0.15, 0.12)
	P.solids(k)
	var ps := P.posts()
	for i in 4:   # posts: spars, bound with iron and rope
		var p: Vector3 = ps[i]
		k.lathe(p, [[0.0, -0.02], [0.105, -0.02], [0.092, 0.5], [0.084, 2.2], [0.074, 2.95], [0.092, 2.98], [0.092, 3.04], [0.060, 3.07], [0.086, 3.15], [0.078, 3.24], [0.0, 3.32]], 14, oak.darkened(0.25), S.VARNISH)
		for y: float in [0.28, 1.62]:
			k.lathe(p + Vector3(0, y, 0), [[0.080, -0.002], [0.104, 0.004], [0.104, 0.054], [0.080, 0.060]], 14, IRON, S.METAL)
		k.wound(p, 0.088, 0.92, 9, 0.016, 12, HEMP)
		k.wound(p, 0.082, P.DECK - 0.40, 5, 0.016, 12, HEMP)
	P.beams(k, tar, S.WOOD)
	P.deck(k, 16, func(i: int) -> Color: return oak.lightened(0.10).darkened(0.16 * Pen.h(i, 3)), S.VARNISH, oak.lightened(0.12))
	# her side: a red strake with a gold line, all round but at the stair
	for e: Array in [[Vector3(-P.HX - 0.035, 0, P.Z0), Vector3(-P.HX - 0.035, 0, P.Z1 + 0.02), Vector3.LEFT], [Vector3(P.HX + 0.035, 0, P.Z1 + 0.02), Vector3(P.HX + 0.035, 0, P.Z0), Vector3.RIGHT],
			[Vector3(P.HX + 0.02, 0, P.Z0 - 0.022), Vector3(-P.HX - 0.02, 0, P.Z0 - 0.022), Vector3.FORWARD], [Vector3(-0.40, 0, P.Z1 + 0.022), Vector3(P.HX + 0.02, 0, P.Z1 + 0.022), Vector3.BACK]]:
		var d: Vector3 = (e[1] as Vector3) - e[0]
		var b := Basis(d.normalized(), e[2], d.normalized().cross(e[2]))
		k.board(((e[0] as Vector3) + e[1]) * 0.5 + Vector3.UP * (2.306 if absf(d.x) > 0.5 else 2.300), Vector3(d.length(), 0.030, 0.17), b, red, S.PAINT, 0.008)
		k.board(((e[0] as Vector3) + e[1]) * 0.5 + Vector3.UP * 2.300 + (e[2] as Vector3) * 0.017, Vector3(d.length() - 0.01, 0.010, 0.026), b, GOLD, S.METAL, 0.003)
	# the stair: a gangway's boards, tarred strings
	for s: Array in P.strings():
		k.board((s[0] + s[1]) * 0.5, Vector3((s[0] as Vector3).distance_to(s[1]), 0.18, 0.05), Pen.basis_x(s[1] - s[0]), tar, S.WOOD, 0.008, 0, oak)
	P.treads(func(i: int, at: Vector3, _t: float) -> void:
		k.board(at - Vector3(0, 0.02, 0), Vector3(0.80, 0.040, 0.24), Basis(Vector3.UP, 0.02 * (Pen.h(i, 46) - 0.5)), oak.darkened(0.14 * Pen.h(i, 4)), S.VARNISH, 0.007, 0, oak.lightened(0.1))
		k.board(at + Vector3(0, -0.018, 0.122), Vector3(0.80, 0.030, 0.012), Basis(), GOLD.darkened(0.2), S.METAL, 0.003))
	for h: Array in P.handrails():
		k.lathe(h[0], [[0.048, 0.0], [0.048, 0.10], [0.026, 0.16], [0.040, 0.42], [0.024, 0.72], [0.044, 0.90], [0.044, 1.08], [0.030, 1.12], [0.0, 1.14]], 12, oak.darkened(0.15), S.VARNISH)
		k.tube(h[1], 0.024, 8, HEMP, S.ROPE)
		k.ring((h[1][0] as Vector3), Pen.basis_y(((h[1][1] as Vector3) - h[1][0]).normalized()), 0.030, 0.014, 12, 5, HEMP.darkened(0.1), S.ROPE)
	# the railing: a stout cap rail on rope netting
	for ri in 3:
		var r: Array = P.rails()[ri]
		var a: Vector3 = r[0] + Vector3.UP * P.RAIL
		var b: Vector3 = r[1] + Vector3.UP * P.RAIL
		var d := (b - a).normalized()
		k.board((a + b) * 0.5, Vector3(a.distance_to(b) - 0.05, 0.055, 0.115), Pen.basis_x(d), oak.darkened(0.08), S.VARNISH, 0.014)
		k.tube([a - Vector3.UP * 0.72, b - Vector3.UP * 0.72], 0.020, 7, HEMP, S.ROPE, 0)
		var n := roundi(a.distance_to(b) / 0.225)
		var out := d.cross(Vector3.UP)
		for sg: float in [-1.0, 1.0]:   # (two sets of ropes, leaning either way, knotted where they cross)
			for i in range(-3, n + 3):
				var u0 := float(i) + (0.0 if sg > 0.0 else 3.0)
				var u1 := float(i) + (3.0 if sg > 0.0 else 0.0)
				var t0 := 0.0
				var t1 := 1.0
				if u1 != u0:   # (cut off at both posts)
					var lo := (0.0 - u0) / (u1 - u0)
					var hi := (n - u0) / (u1 - u0)
					t0 = maxf(t0, minf(lo, hi))
					t1 = minf(t1, maxf(lo, hi))
				if t1 - t0 < 0.05:
					continue
				var at := func(t: float) -> Vector3: return a.lerp(b, lerpf(u0, u1, t) / n) - Vector3.UP * (0.715 - 0.69 * t) + out * 0.006 * sg
				k.tube([at.call(t0), at.call(t1)], 0.0085, 5, HEMP.darkened(0.12), S.ROPE, 0)
		for j in 3:
			for i in range(0, n + 1):
				var u := i + (0.5 if j == 1 else 0.0)
				if u > 0.2 and u < n - 0.2:
					k.egg(a.lerp(b, u / n) - Vector3.UP * (0.715 - 0.69 * (0.1667 + 0.3333 * j)), Vector3(0.017, 0.015, 0.017), 4, 6, HEMP.darkened(0.2), S.ROUGH)
	k.lathe(Vector3(P.GAP, P.DECK, P.Z1 - 0.12), [[0.055, 0.0], [0.055, 0.10], [0.030, 0.16], [0.044, 0.40], [0.028, 0.66], [0.050, 0.76], [0.050, 0.86], [0.0, 0.89]], 12, oak.darkened(0.15), S.VARNISH)
	_wheel(k, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(0.86, P.DECK + 0.56, P.Z1 - 0.025)), 0.255, oak)
	var bb := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(P.HX - 0.065, P.DECK + 0.45, -1.55))   # (a lifebuoy)
	for q in 4:
		var pts := []
		for i in 9:
			var a := TAU * (q * 2 + i / 8.0) / 8.0
			pts.append(bb * Vector3(cos(a) * 0.19, sin(a) * 0.19, 0))
		k.tube(pts, 0.050, 10, Color(0.95, 0.93, 0.87), S.GLOSS, 0)
		pts = []
		for i in 9:
			var a := TAU * (q * 2 + 1 + i / 8.0) / 8.0
			pts.append(bb * Vector3(cos(a) * 0.19, sin(a) * 0.19, 0))
		k.tube(pts, 0.0505, 10, red, S.GLOSS, 0)
	# the hut: a ship's cabin, tarred planks, a painted band at the height of the windows
	P.courses(0.135, func(at: Vector3, long: float, i: int, w: Array, _wi: int) -> void:
		var band := i in [4, 5]
		k.board(at, Vector3(long, 0.036, 0.133), P.level(w), (red if band else tar.lightened(0.05 * Pen.h(i, 3))), S.PAINT if band else S.WOOD, 0.007))
	for w: Array in P.walls():
		for y: float in [P.DECK + 0.545, P.DECK + 0.815, P.EAVE - 0.03]:
			for s: Array in Pen._spans(-w[3], w[3], y, w[4]):
				k.tube([P.on_wall(w, s[0] + 0.01, y, 0.024), P.on_wall(w, s[1] - 0.01, y, 0.024)], 0.014, 7, GOLD, S.METAL)
	for sx: float in [-1.0, 1.0]:
		for z: float in [P.WZ0, P.WZ1]:
			k.lathe(Vector3(sx * P.WX, P.DECK, z), [[0.0, -0.004], [0.080, 0.0], [0.080, 0.12], [0.056, 0.15], [0.056, 1.42], [0.080, 1.46], [0.080, 1.62], [0.0, 1.624]], 12, tar, S.VARNISH)
			k.tube(P.spiral(Vector3(sx * P.WX, P.DECK, z), 0.058, 0.18, 1.40, 2.5 * sx, 0.0, 34), 0.012, 6, GOLD, S.METAL)
	P.frames(k, oak, S.VARNISH)
	for w: Array in P.walls().slice(2):   # a gun under each window, its lid held up by a rope
		k.board(P.on_wall(w, 0.0, P.DECK + 0.265, 0.020), Vector3(0.34, 0.016, 0.28), P.level(w), Color(0.07, 0.05, 0.05), S.ROUGH, 0.003)
		for sg: float in [-1.0, 1.0]:
			k.board(P.on_wall(w, sg * 0.185, P.DECK + 0.265, 0.030), Vector3(0.33, 0.030, 0.035), P.upright(w), red, S.PAINT, 0.006)
			k.board(P.on_wall(w, 0.0, P.DECK + 0.265 + sg * 0.155, 0.030), Vector3(0.40, 0.032, 0.035), P.level(w), red, S.PAINT, 0.006)
		var o := P.on_wall(w, 0.0, P.DECK + 0.25, 0.02)
		k.lathe(o, [[0.074, 0.0], [0.068, 0.10], [0.078, 0.115], [0.078, 0.135], [0.062, 0.15], [0.060, 0.17], [0.080, 0.20], [0.074, 0.222], [0.046, 0.225], [0.044, 0.14], [0.0, 0.14]], 14, IRON.darkened(0.15), S.METAL, Pen.basis_y(w[2]))
	for w: Array in [P.walls()[0]]:   # a lantern beside the door, and a porthole on the other side
		var c := P.on_wall(w, 0.80, P.DECK + 1.08, 0.12)
		k.tube([P.on_wall(w, 0.80, P.DECK + 1.40, 0.02), P.on_wall(w, 0.80, P.DECK + 1.42, 0.10), c + Vector3(0, 0.20, 0)], 0.010, 6, GOLD.darkened(0.15), S.METAL)
		k.lathe(c, [[0.0, -0.165], [0.060, -0.16], [0.075, -0.13], [0.075, -0.115], [0.056, -0.11]], 8, GOLD, S.METAL)
		k.lathe(c, [[0.054, -0.11], [0.060, 0.09]], 8, Pen.a(Color(1.0, 0.80, 0.42), 0.8), S.GLOW)
		k.lathe(c, [[0.062, 0.09], [0.080, 0.095], [0.040, 0.16], [0.020, 0.20], [0.0, 0.205]], 8, GOLD, S.METAL)
		for q in 8:
			var a := TAU * q / 8.0
			k.tube([c + Vector3(cos(a) * 0.057, -0.115, sin(a) * 0.057), c + Vector3(cos(a) * 0.063, 0.095, sin(a) * 0.063)], 0.0055, 4, GOLD, S.METAL, 0)
		var m := P.on_wall(w, -0.80, P.DECK + 1.08, 0.018)
		k.lathe(m, [[0.0, -0.001], [0.165, 0.0], [0.165, 0.022], [0.150, 0.034], [0.120, 0.034], [0.112, 0.016]], 22, GOLD, S.METAL, Pen.basis_y(Vector3.BACK))
		k.lathe(m, [[0.113, 0.016], [0.06, 0.026], [0.0, 0.029]], 18, Color(0.16, 0.30, 0.36), S.GLOSS, Pen.basis_y(Vector3.BACK))
		for q in 8:
			var a := TAU * q / 8.0
			P.rivet(k, m + Vector3(cos(a) * 0.136, sin(a) * 0.136, 0.034), Vector3.BACK, 0.010, GOLD.darkened(0.2), S.METAL, 5)
	# the roof: an old striped sail over a spar, patched, laced down to the rail
	var ridge := P.EAVE + 0.70
	var z0 := P.WZ0 - 0.04
	var z1 := P.WZ1 + 0.34
	var over := P.WX + 0.30
	P.gables(k, ridge - 0.02, tar.lightened(0.04), S.WOOD)
	_canvas(k, ridge, over, z0, z1, 12, 6, 0.05, func(sx: float, i: int, j: int) -> Color:
		var c := Color(0.93, 0.87, 0.73) if (i / 2) % 2 else red.lightened(0.05)
		if sx > 0.0 and i in [4, 5, 6] and j in [2, 3]:
			c = Color(0.48, 0.44, 0.34)
		return c.darkened(0.06 * Pen.h(i * 7 + j, 3 + int(sx))))
	_canvas_solid(k, ridge, over, z0, z1)
	k.tube([Vector3(0, ridge - 0.045, z0 - 0.05), Vector3(0, ridge - 0.045, z1 + 0.16)], 0.036, 9, oak, S.VARNISH)
	var s := (ridge - P.EAVE) / P.WX
	for sx: float in [-1.0, 1.0]:
		var e := Vector3(sx * over, ridge - s * over, 0)
		k.tube([e + Vector3(0, 0, z0 - 0.02), e + Vector3(0, 0, z1 + 0.04)], 0.020, 7, oak, S.VARNISH)
		for q in 12:
			k.ring(e + Vector3(0, 0, lerpf(z0 + 0.06, z1 - 0.06, q / 11.0)), Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), 0.026, 0.007, 8, 4, HEMP, S.ROPE)
		k.tube([e + Vector3(0, 0, z1), Vector3(sx * (P.HX - 0.12), P.DECK + 0.62, P.Z1 - 0.12)], 0.010, 6, HEMP, S.ROPE)
	# a mast behind it: a barrel to look out of, a black flag
	var m := Vector3(0, 0, P.Z0 + 0.085)
	k.lathe(m, [[0.0, 2.195], [0.050, 2.2], [0.046, 4.6], [0.038, 5.62], [0.052, 5.64], [0.052, 5.67], [0.0, 5.69]], 11, oak.darkened(0.12), S.VARNISH)
	k.cyl(m + Vector3(0, 3.95, 0), 0.045, 3.5)
	k.lathe(m, [[0.0, 4.86], [0.135, 4.86], [0.170, 4.98], [0.180, 5.08], [0.168, 5.20], [0.150, 5.20], [0.158, 5.08], [0.150, 5.05], [0.0, 5.05]], 14, oak, S.VARNISH)
	for y: float in [4.93, 5.14]:
		k.lathe(m + Vector3(0, y, 0), [[0.160, -0.004], [0.180, 0.0], [0.184, 0.030], [0.165, 0.034]], 14, IRON, S.METAL)
	k.cyl(m + Vector3(0, 5.03, 0), 0.17, 0.34)
	var black := Color(0.10, 0.09, 0.11)
	var flag := func(u: float, v: float) -> Vector3: return m + Vector3(0.045 + 0.74 * u, 5.60 - 0.44 * v - 0.05 * u * u, 0.045 * sin(u * 5.0))
	k.sheet(6, 10, func(i: int, j: int) -> Array:
		var u := j / 10.0
		var v := i / 6.0
		return [flag.call(u, v), Pen.a(black, 0.55 * u), Vector2(u * 0.74, v * 0.44), Vector2(minf(1.0 - u, u + 0.03) * 0.74, (1.0 - v) * 0.44)], Vector3.BACK, 0, k.cloth)
	for side: float in [1.0, -1.0]:   # (a skull with horns, and two keys crossed under it)
		var on := func(u: float, v: float, w: float) -> Array:
			var p: Vector3 = flag.call(u / 0.74, v / 0.44)
			return [p + Vector3(0, 0, side * (0.030 + w)), Vector3(0, 0, side)]
		var white := Color(0.94, 0.92, 0.86)
		var line := func(pts: Array, w: float) -> void:
			var n: int = k.solid.v.size()
			k._stroke(PackedVector2Array(pts), false, w, 0.0, 0.0, on, white, S.PAINT)
			n = n
		line.call([Vector2(0.300, 0.165), Vector2(0.370, 0.140), Vector2(0.440, 0.165)], 0.090)
		line.call([Vector2(0.345, 0.225), Vector2(0.395, 0.225)], 0.045)
		line.call([Vector2(0.305, 0.115), Vector2(0.265, 0.085), Vector2(0.262, 0.045)], 0.026)
		line.call([Vector2(0.435, 0.115), Vector2(0.475, 0.085), Vector2(0.478, 0.045)], 0.026)
		line.call([Vector2(0.245, 0.290), Vector2(0.495, 0.385)], 0.028)
		line.call([Vector2(0.245, 0.385), Vector2(0.495, 0.290)], 0.028)
		var dark := func(u: float, v: float, w: float) -> Array:
			var p: Vector3 = flag.call(u / 0.74, v / 0.44)
			return [p + Vector3(0, 0, side * (0.0325 + w)), Vector3(0, 0, side)]
		for sg: float in [-1.0, 1.0]:
			k._stroke(PackedVector2Array([Vector2(0.370 + sg * 0.034, 0.160), Vector2(0.370 + sg * 0.044, 0.166)]), false, 0.036, 0.0, 0.0, dark, black, S.PAINT)
	# her name over the door
	var f := Transform3D(Basis(Vector3.BACK, -0.03), Vector3(0, P.EAVE + 0.17, P.WZ1 + 0.058))
	k.board(f.origin, Vector3(1.26, 0.030, 0.25), f.basis * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), oak.lightened(0.05), S.WOOD, 0.010, 0, oak)
	k.words("THE LEAKY PLANK", Pen.flat(f * Transform3D(Basis(), Vector3(0, -0.062, 0.0158))), 0.125, GOLD.lightened(0.1), {"weight": 0.22, "gap": 0.22, "bounce": 0.5, "fit": 1.12, "shadow": [INK, 0.006, -0.006], "sub": S.PAINT})


# A ship's wheel in xf's x and y.
static func _wheel(k: Pen, xf: Transform3D, r: float, oak: Color) -> void:
	var b := xf.basis * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	k.ring(xf.origin, b, r * 0.72, 0.022, 28, 8, oak, S.VARNISH)
	k.ring(xf.origin + xf.basis.z * 0.020, b, r * 0.72, 0.007, 28, 5, GOLD, S.METAL)
	k.lathe(xf.origin - xf.basis.z * 0.028, [[0.0, -0.001], [0.055, 0.0], [0.055, 0.052], [0.030, 0.060], [0.0, 0.066]], 14, GOLD, S.METAL, Pen.basis_y(xf.basis.z))
	for q in 8:
		var d := xf.basis * Vector3(cos(TAU * q / 8.0), sin(TAU * q / 8.0), 0)
		k.lathe(xf.origin + d * 0.045, [[0.011, 0.0], [0.016, r * 0.28], [0.010, r * 0.50], [0.012, r * 0.62], [0.010, r * 0.66], [0.019, r * 0.80], [0.013, r * 0.95], [0.0, r * 0.97]], 7, oak.darkened(0.06), S.VARNISH, Pen.basis_y(d))


# ---------------------------------------------------------------- the crayon clubhouse

const WAX := [Color(0.90, 0.20, 0.18), Color(0.98, 0.55, 0.14), Color(0.99, 0.82, 0.20), Color(0.36, 0.72, 0.30), Color(0.18, 0.60, 0.80), Color(0.26, 0.34, 0.74), Color(0.58, 0.30, 0.70), Color(0.97, 0.52, 0.68)]


static func _crayons(k: Pen) -> void:
	var white := Color(0.96, 0.95, 0.90)
	P.solids(k)
	var ps := P.posts()
	for i in 4:   # posts: crayons, paper sleeve and all
		var p: Vector3 = ps[i]
		var c: Color = [WAX[0], WAX[4], WAX[3], WAX[6]][i]
		k.lathe(p, [[0.0, -0.02], [0.088, -0.02], [0.088, 0.16]], 18, c, S.GLOSS)
		k.lathe(p, [[0.088, 0.16], [0.094, 0.162], [0.094, 2.22], [0.088, 2.222]], 18, c.lightened(0.28), S.GLOSS)
		k.lathe(p, [[0.088, 2.222], [0.084, 3.06], [0.078, 3.09], [0.036, 3.30], [0.030, 3.325], [0.0, 3.33]], 18, c, S.GLOSS)
		for y: float in [0.26, 0.31, 2.07, 2.12]:
			k.ring(p + Vector3(0, y, 0), Basis(), 0.0925, 0.006, 20, 5, INK, S.GLOSS)
		var wave := []
		for q in 40:
			var a := TAU * q / 40.0
			wave.append(p + Vector3(cos(a) * 0.0925, 1.92 + 0.035 * sin(a * 5.0), sin(a) * 0.0925))
		k.tube(wave, 0.006, 5, INK, S.GLOSS, 0, true)
	P.beams(k, Color(0.90, 0.76, 0.52), S.WOOD)
	P.deck(k, 14, func(i: int) -> Color: return Color(0.90, 0.76, 0.52).darkened(0.10 * Pen.h(i, 3)), S.WOOD, Color(0.95, 0.84, 0.62))
	# the stair: nine steps, counted
	for si in 2:
		var s: Array = P.strings()[si]
		k.board((s[0] + s[1]) * 0.5, Vector3((s[0] as Vector3).distance_to(s[1]), 0.17, 0.045), Pen.basis_x(s[1] - s[0]), white, S.PAINT, 0.009)
	P.treads(func(i: int, at: Vector3, _t: float) -> void:
		var c: Color = WAX[i % 8]
		k.board(at - Vector3(0, 0.02, 0), Vector3(0.80, 0.040, 0.24), Basis(), c, S.PAINT, 0.009)
		var lie := Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0.0, -1.0), Vector3.UP), at + Vector3(0.0, 0.0012, 0.070))
		k.words(str(i + 1), Pen.flat(lie), 0.145, white if i % 8 != 2 else INK, {"weight": 0.22, "bounce": 1.2}))
	for hi in 2:
		var h: Array = P.handrails()[hi]
		_pencil(k, h[0], 1.24, 0.030, WAX[7 if hi else 1])
		k.tube(h[1], 0.019, 7, Color(0.93, 0.90, 0.82), S.ROPE)
	# the railing: colored pencils, and a ruler laid along the top
	for ri in 3:
		var r: Array = P.rails()[ri]
		var a: Vector3 = r[0] + Vector3.UP * P.RAIL
		var b: Vector3 = r[1] + Vector3.UP * P.RAIL
		var d := (b - a).normalized()
		var out := d.cross(Vector3.UP)
		if out.dot(a.lerp(b, 0.5) - Vector3(0, a.y, P.WM)) < 0.0:
			out = -out
		var long := a.distance_to(b) - 0.12
		var mid := (a + b) * 0.5 - Vector3.UP * 0.045 + out * 0.040
		k.board(mid, Vector3(long, 0.016, 0.105), Basis(d, out, d.cross(out)), Color(0.99, 0.84, 0.36), S.VARNISH, 0.004)
		k.board(mid - out * 0.040 - Vector3.UP * 0.60, Vector3(long, 0.030, 0.050), Basis(d, out, d.cross(out)), white, S.PAINT, 0.006)
		var n := floori(long / 0.05)
		var along := Vector3.UP.cross(out)   # (to the reader's right)
		for i in n:
			var tall := 0.052 if i % 10 == 0 else (0.036 if i % 5 == 0 else 0.022)
			k.board(mid + along * (-long * 0.5 + 0.025 + 0.05 * i) + Vector3.UP * (0.050 - tall * 0.5) + out * 0.0086, Vector3(tall, 0.0024, 0.0055), Basis(Vector3.UP, out, Vector3.UP.cross(out)), INK, S.GLOSS, 0.0005, 8)
			if i % 10 == 0 and i > 0:
				k.words(str(i / 10), Pen.flat(Transform3D(Basis(along, Vector3.UP, out), mid + along * (-long * 0.5 + 0.025 + 0.05 * i) + Vector3.UP * -0.045 + out * 0.0092)), 0.036, INK, {"weight": 0.2})
	P.pickets(0.118, func(at: Vector3, _al: Vector3, ri: int, i: int) -> void:
		_pencil(k, at - Vector3.UP * 0.80, 0.86 + 0.09 * Pen.h(i, ri), 0.030, WAX[(i * 3 + ri * 2) % 8]))
	_pencil(k, Vector3(P.GAP, P.DECK, P.Z1 - 0.12), 1.0, 0.044, WAX[0])
	# walls: white boards all four, for drawing on
	P.courses(0.18, func(at: Vector3, long: float, i: int, w: Array, _wi: int) -> void:
		k.board(at, Vector3(long, 0.034, 0.180), P.level(w), white.darkened(0.03 * Pen.h(i, 3)), S.PAINT, 0.003))
	P.corners(k, WAX[4], S.PAINT, 0.10)
	P.frames(k, WAX[2], S.PAINT, 0.085, 0.10)
	for wi in 4:
		_drawings(k, wi)
	for wi: int in [2, 3]:   # flower boxes
		var w: Array = P.walls()[wi]
		k.board(P.on_wall(w, 0.0, P.DECK + 0.475, 0.105), Vector3(0.78, 0.135, 0.13), P.level(w), WAX[0], S.PAINT, 0.012)
		k.board(P.on_wall(w, 0.0, P.DECK + 0.532, 0.105), Vector3(0.72, 0.105, 0.03), P.level(w), Color(0.30, 0.20, 0.14), S.ROUGH, 0.006)
		for q in 7:
			var u := -0.31 + 0.103 * q
			var o := P.on_wall(w, u, P.DECK + 0.545, 0.095 + 0.03 * (q % 2))
			var top := o + Vector3(0, 0.075 + 0.035 * Pen.h(q, wi), 0) + (w[2] as Vector3) * 0.035
			k.tube([o, top], 0.005, 4, Color(0.25, 0.52, 0.22), S.GLOSS, 0)
			var c: Color = WAX[(q * 3 + wi) % 8]
			for e in 5:
				var a := TAU * e / 5.0
				k.egg(top + Pen.basis_y((w[2] as Vector3) + Vector3.UP) * Vector3(cos(a) * 0.022, 0, sin(a) * 0.022), Vector3(0.017, 0.009, 0.017), 4, 6, c, S.GLOSS, Pen.basis_y((w[2] as Vector3) + Vector3.UP))
			k.egg(top + ((w[2] as Vector3) + Vector3.UP).normalized() * 0.006, Vector3.ONE * 0.012, 4, 6, WAX[2] if c != WAX[2] else WAX[1], S.GLOSS)
			k.plate(P.tongue(0.030, 0.075), 0.004, Transform3D(Basis(w[2], 0.9 if q % 2 else -0.9) * P.facing(w, 0, 0, 0).basis, o + (w[2] as Vector3) * 0.03 + Vector3.UP * 0.055), Color(0.32, 0.62, 0.26), S.GLOSS)
	# the roof: a rainbow, a row of round tiles to a color
	var ridge := P.EAVE + 0.80
	P.gables(k, ridge, WAX[2].lightened(0.12), S.PAINT)
	var over := P.WX + 0.26
	var s := (ridge - P.EAVE) / P.WX
	var bow := [WAX[6], WAX[5], WAX[4], WAX[3], WAX[2], WAX[1], WAX[0]]
	for sx: float in [-1.0, 1.0]:
		var down := Vector3(sx, -s, 0) * over
		var nn := Vector3(sx * s, 1, 0).normalized()
		P.slope(k, Vector3(0, ridge, P.WZ0 - 0.22), Vector3(0, ridge, P.WZ1 + 0.24), down, 0.05, Color(0.90, 0.76, 0.52), S.WOOD)
		P.tiles(k, Vector3(0, ridge, P.WM + 0.01) + down * 0.012, Vector3(0, 0, -sx), down * 1.01, nn, 2.18, down.length() * 0.98, 0.218, down.length() * 0.98 / 7.0,
				func(r: int, q: int, _rows: int) -> Color: return (bow[r] as Color).darkened(0.05 * Pen.h(q, r)), S.PAINT)
		for z: float in [P.WZ0 - 0.232, P.WZ1 + 0.252]:
			k.board(Vector3(0, ridge - 0.045, z + 0.002 * sx) + down * 0.5, Vector3(down.length() + 0.04, 0.10, 0.026), Pen.basis_x(down), white, S.PAINT, 0.006)
	k.board(Vector3(0, ridge + 0.040, P.WM + 0.01), Vector3(P.WZ1 - P.WZ0 + 0.50, 0.036, 0.13), P.ALONG_Z, white, S.PAINT, 0.012)
	# a pinwheel on top
	var o := Vector3(0, ridge + 0.05, P.WZ1 + 0.10)
	k.tube([o, o + Vector3(0, 0.40, 0)], 0.012, 7, white, S.PAINT)
	var hub := o + Vector3(0, 0.38, 0.035)
	for q in 6:
		var a := TAU * q / 6.0 + 0.3
		var c: Color = WAX[[0, 2, 4, 0, 2, 4][q]]
		var bs := Transform3D(Basis(Vector3.BACK, a), hub)
		var pts := [bs * Vector3.ZERO, bs * Vector3(0.0, 0.20, 0.0), bs * Vector3(0.105, 0.115, 0.030)]
		var n: Vector3 = ((pts[1] as Vector3) - pts[0]).cross((pts[2] as Vector3) - pts[0]).normalized()
		n = n if n.z > 0.0 else -n
		var x: Vector3 = ((pts[1] as Vector3) - pts[0]).normalized()
		var face := Transform3D(Basis(x, n.cross(x), n), pts[0])
		var o2 := PackedVector2Array()
		for p: Vector3 in pts:
			var v: Vector3 = face.affine_inverse() * p
			o2.append(Vector2(v.x, v.y))
		k.plate(o2, 0.003, face, c, S.GLOSS)
	P.rivet(k, hub + Vector3(0, 0, 0.004), Vector3.BACK, 0.024, WAX[7], S.GLOSS, 9)
	# bunting along the front eave, a sign, and the one rule of the club
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * 1.36, ridge - s * 1.36 - 0.07, P.WZ1 + 0.275)
		var b := Vector3(0, ridge - 0.10, P.WZ1 + 0.275)
		var line := []
		for q in 9:
			line.append(a.lerp(b, q / 8.0) - Vector3.UP * 0.05 * sin(PI * q / 8.0))
		k.tube(line, 0.005, 4, white, S.ROPE, 0)
		for q in 8:
			var c: Vector3 = ((line[q] as Vector3) + line[q + 1]) * 0.5
			var d: Vector3 = ((line[q + 1] as Vector3) - line[q]).normalized() * side * -1.0
			k.plate(PackedVector2Array([Vector2(-0.056, 0), Vector2(0.056, 0), Vector2(0, -0.105)]), 0.005, Transform3D(Basis(d, Vector3.BACK.cross(d), Vector3.BACK), c), WAX[(q + (3 if side > 0.0 else 0)) % 8], S.PAINT)
	var f := Transform3D(Basis(Vector3.BACK, 0.045), Vector3(0, P.EAVE + 0.060, P.WZ1 + 0.050))
	k.board(f.origin, Vector3(1.04, 0.026, 0.23), f.basis * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Color(0.90, 0.76, 0.52), S.WOOD, 0.008, 0, Color(0.95, 0.84, 0.62))
	k.words("SECRET CLUB", Pen.flat(f * Transform3D(Basis(), Vector3(0, -0.062, 0.0138))), 0.128, WAX[0], {"weight": 0.23, "gap": 0.22, "bounce": 1.3, "fit": 0.90, "cols": [WAX[0], WAX[5], WAX[3], WAX[6], WAX[1]], "sub": S.PAINT})


# A colored pencil standing at `foot`: six-sided, sharpened.
static func _pencil(k: Pen, foot: Vector3, tall: float, r: float, col: Color) -> void:
	var p := foot
	k.lathe(p, [[0.0, 0.0], [r, 0.0], [r, tall - r * 4.0]], 6, col, S.GLOSS)
	k.lathe(p, [[r, tall - r * 4.0], [r * 0.40, tall - r * 1.45]], 6, Color(0.93, 0.78, 0.56), S.WOOD)
	k.lathe(p, [[r * 0.40, tall - r * 1.45], [0.0, tall]], 6, col.darkened(0.1), S.GLOSS)


# What somebody drew on wall `wi`, in wax: lines a finger wide, 2 mm off the boards.
static func _drawings(k: Pen, wi: int) -> void:
	var w: Array = P.walls()[wi]
	var xf := P.facing(w, 0.0, P.DECK, 0.0)
	xf.origin = P.on_wall(w, 0.0, P.DECK, 0.0190)
	var flip := 1.0 if xf.basis.x.dot(w[1]) > 0.0 else -1.0
	var nr := [0]
	var line := func(pts: Array, c: Color, wide := 0.020, closed := false) -> void:
		nr[0] += 1
		var o := PackedVector2Array()
		for q: Vector2 in pts:
			o.append(q)
		k._stroke(o, closed, wide, 0.0, 0.0003 * nr[0], Pen.flat(xf), c, S.GLOSS)
	var round_ := func(c: Vector2, r: float, col: Color, wide := 0.020, n := 16) -> void:
		var o := []
		for q in n:
			o.append(c + Vector2.from_angle(TAU * q / n) * r * (1.0 + 0.05 * sin(q * 2.3)))
		line.call(o, col, wide, true)
	match wi:
		0:   # beside the door: a sun, and the club: one with horns, one with a halo
			var c := Vector2(-0.80, 1.20)
			round_.call(c, 0.085, WAX[2].darkened(0.05), 0.030)
			for q in 9:
				var d := Vector2.from_angle(TAU * q / 9.0 + 0.2)
				line.call([c + d * 0.130, c + d * (0.185 if q % 2 else 0.165)], WAX[1], 0.018)
			for e: Array in [[0.66, WAX[0], 0], [0.94, WAX[4], 1]]:
				var x: float = e[0]
				round_.call(Vector2(x, 0.80), 0.070, e[1], 0.018)
				line.call([Vector2(x, 0.725), Vector2(x + 0.008, 0.45)], e[1])
				line.call([Vector2(x - 0.10, 0.56), Vector2(x, 0.64), Vector2(x + 0.10, 0.58)], e[1])
				line.call([Vector2(x - 0.075, 0.24), Vector2(x + 0.008, 0.45), Vector2(x + 0.085, 0.25)], e[1])
				line.call([Vector2(x - 0.032, 0.782), Vector2(x, 0.765), Vector2(x + 0.032, 0.782)], INK, 0.011)
				for sg: float in [-1.0, 1.0]:
					line.call([Vector2(x + sg * 0.024, 0.812), Vector2(x + sg * 0.024, 0.822)], INK, 0.014)
				if e[2] == 0:
					for sg: float in [-1.0, 1.0]:
						line.call([Vector2(x + sg * 0.035, 0.875), Vector2(x + sg * 0.068, 0.905), Vector2(x + sg * 0.066, 0.945)], WAX[1], 0.018)
				else:
					var h := []
					for q in 12:
						h.append(Vector2(x + cos(TAU * q / 12.0) * 0.070, 0.930 + sin(TAU * q / 12.0) * 0.022))
					line.call(h, WAX[2], 0.015, true)
			line.call([Vector2(0.76, 0.575), Vector2(0.84, 0.575)], INK, 0.012)
			for q in 9:
				var x := 0.54 + 0.066 * q
				line.call([Vector2(x, 0.19), Vector2(x + 0.018, 0.235 + 0.02 * (q % 2))], WAX[3], 0.017)
			var fl := Vector2(-0.80, 0.42)
			line.call([fl + Vector2(0, -0.045), fl + Vector2(0.015, -0.25)], WAX[3], 0.022)
			for q in 6:
				round_.call(fl + Vector2.from_angle(TAU * q / 6.0) * 0.075, 0.034, WAX[7], 0.020, 9)
			round_.call(fl, 0.022, WAX[2], 0.028, 8)
			line.call([fl + Vector2(0.012, -0.16), fl + Vector2(0.085, -0.10)], WAX[3], 0.026)
		1:   # the back wall: a rainbow over a house, a dragon with nothing against anyone
			for q in 5:
				var o := []
				for e in 19:
					o.append(Vector2(-0.38, 0.52) + Vector2.from_angle(PI * e / 18.0) * (0.62 - 0.052 * q))
				line.call(o, [WAX[0], WAX[1], WAX[2], WAX[3], WAX[4]][q], 0.040)
			line.call([Vector2(-0.58, 0.18), Vector2(-0.58, 0.44), Vector2(-0.38, 0.62), Vector2(-0.18, 0.44), Vector2(-0.18, 0.18)], WAX[5], 0.024, true)
			line.call([Vector2(-0.43, 0.19), Vector2(-0.43, 0.34), Vector2(-0.33, 0.34), Vector2(-0.33, 0.19)], WAX[0], 0.018)
			line.call([Vector2(0.38, 0.30), Vector2(0.56, 0.24), Vector2(0.76, 0.32), Vector2(0.86, 0.52), Vector2(0.80, 0.74), Vector2(0.90, 0.90), Vector2(1.02, 0.88), Vector2(1.03, 0.80)], WAX[3], 0.055)
			line.call([Vector2(0.60, 0.42), Vector2(0.44, 0.74), Vector2(0.58, 0.68), Vector2(0.66, 0.80), Vector2(0.72, 0.62)], WAX[6], 0.024)
			line.call([Vector2(0.95, 0.915), Vector2(0.95, 0.922)], INK, 0.024)
			for q in 3:
				line.call([Vector2(1.015 + 0.028 * q, 0.755), Vector2(1.005 + 0.040 * q, 0.66 - 0.02 * (q % 2)), Vector2(0.985 + 0.052 * q, 0.58 - 0.05 * (q % 2))], WAX[q % 2], 0.016)
		2:   # a rocket past a moon
			var c := Vector2(-0.60, 0.22)
			line.call([c + Vector2(-0.055, 0), c + Vector2(-0.060, 0.24), c + Vector2(0, 0.38), c + Vector2(0.060, 0.24), c + Vector2(0.055, 0)], WAX[4], 0.022, true)
			round_.call(c + Vector2(0, 0.20), 0.028, WAX[0], 0.014, 9)
			for sg: float in [-1.0, 1.0]:
				line.call([c + Vector2(sg * 0.055, 0.09), c + Vector2(sg * 0.125, -0.02), c + Vector2(sg * 0.055, 0.0)], WAX[0], 0.020)
				line.call([c + Vector2(sg * 0.026, -0.03), c + Vector2(sg * 0.036, -0.13)], WAX[1], 0.022)
			line.call([c + Vector2(0, -0.03), c + Vector2(0, -0.17)], WAX[2], 0.024)
			for q: Vector2 in [Vector2(0.58, 1.36), Vector2(0.70, 0.34), Vector2(0.56, 0.18), Vector2(-0.70, 1.38)]:
				for e in 3:
					var d := Vector2.from_angle(PI * e / 3.0 + q.x) * 0.045
					line.call([q - d, q + d], WAX[2].darkened(0.08), 0.013)
		3:   # hearts, a cat, and arithmetic
			for e: Array in [[Vector2(-0.62, 0.34), 0.13, WAX[0]], [Vector2(-0.52, 1.40), 0.09, WAX[7]], [Vector2(0.66, 1.38), 0.075, WAX[6]]]:
				var o := []
				for q in 20:
					var a := TAU * q / 20.0
					o.append((e[0] as Vector2) + Vector2(pow(sin(a), 3.0), 0.8125 * cos(a) - 0.3125 * cos(2.0 * a) - 0.125 * cos(3.0 * a) - 0.0625 * cos(4.0 * a)) * float(e[1]))
				line.call(o, e[2], 0.024, true)
			var c := Vector2(0.62, 0.26)
			round_.call(c, 0.105, WAX[1], 0.022)
			for sg: float in [-1.0, 1.0]:
				line.call([c + Vector2(sg * 0.095, 0.050), c + Vector2(sg * 0.092, 0.155), c + Vector2(sg * 0.030, 0.105)], WAX[1], 0.020)
				line.call([c + Vector2(sg * 0.040, 0.020), c + Vector2(sg * 0.040, 0.034)], INK, 0.016)
				for q in 2:
					line.call([c + Vector2(sg * 0.050, -0.018 - 0.022 * q), c + Vector2(sg * 0.165, -0.010 - 0.040 * q)], INK, 0.008)
			line.call([c + Vector2(-0.024, -0.042), c + Vector2(0, -0.026), c + Vector2(0.024, -0.042)], INK, 0.012)


# ---------------------------------------------------------------- the scouts' hideout

const CAMO := [Color(0.38, 0.42, 0.24), Color(0.24, 0.31, 0.17), Color(0.46, 0.36, 0.22), Color(0.66, 0.62, 0.42)]


# Four colors in blots, by a place in metres.
static func _camo(x: float, y: float, k0: int) -> Color:
	var v := func(px: float, py: float, s: int) -> float:
		var ix := floori(px)
		var iy := floori(py)
		var fx := smoothstep(0.0, 1.0, px - ix)
		var fy := smoothstep(0.0, 1.0, py - iy)
		var at := func(a: int, b: int) -> float: return Pen.h(a * 57 + b * 131 + 900, s)
		return lerpf(lerpf(at.call(ix, iy), at.call(ix + 1, iy), fx), lerpf(at.call(ix, iy + 1), at.call(ix + 1, iy + 1), fx), fy)
	if v.call(x * 4.2, y * 5.6, k0) > 0.70:
		return CAMO[3]
	if v.call(x * 3.1 + 5.0, y * 4.3, k0 + 1) > 0.60:
		return CAMO[2]
	return CAMO[1] if v.call(x * 2.6, y * 3.4 + 3.0, k0 + 2) > 0.52 else CAMO[0]


static func _scouts(k: Pen) -> void:
	var bark := Color(0.45, 0.34, 0.23)
	var pole := Color(0.62, 0.50, 0.33)
	var cord := Color(0.80, 0.70, 0.50)
	P.solids(k)
	var ps := P.posts()
	for i in 4:   # posts: trunks with the stubs of their branches left on
		var p: Vector3 = ps[i]
		k.lathe(p, [[0.0, -0.02], [0.122, -0.02], [0.100, 0.10], [0.090, 1.2], [0.082, 2.4], [0.072, 3.27], [0.066, 3.30], [0.0, 3.305]], 11, bark, S.ROUGH, Basis(), func(q: Vector3) -> Vector3: return q + Vector3(0.018 * sin(q.y * 2.0 + i), 0, 0.016 * cos(q.y * 1.6 + i * 2.0)))
		k.lathe(p + Vector3(0.018 * sin(6.6 + i), 3.302, 0.016 * cos(5.28 + i * 2.0)), [[0.064, 0.0], [0.0, 0.004]], 11, pole.lightened(0.12), S.END)
		for q in 4:
			var a := i * 1.3 + q * 2.1
			var y := 0.55 + 0.46 * q
			var d := Vector3(cos(a), 0.55, sin(a)).normalized()
			k.tube([p + Vector3(0, y, 0) + d * 0.05, p + Vector3(0, y, 0) + d * (0.13 + 0.05 * Pen.h(q, i))], [0.026, 0.019], 7, bark.darkened(0.1), S.ROUGH, 2)
		k.wound(p, 0.090, P.DECK - 0.34, 7, 0.013, 11, cord)
	for sx: float in [-1.0, 1.0]:   # (round beams, lashed on)
		k.tube([Vector3(sx * (P.HX - 0.12), P.DECK - 0.115, P.Z0 - 0.05), Vector3(sx * (P.HX - 0.12), P.DECK - 0.115, P.Z1 + 0.05)], 0.062, 10, bark, S.ROUGH)
		for e: Array in [[P.Z0 + 0.12, 1.0], [P.Z1 - 0.12, -1.0]]:
			k.tube([Vector3(sx * (P.HX - 0.12), P.DECK - 0.82, e[0]), Vector3(sx * (P.HX - 0.12), P.DECK - 0.16, float(e[0]) + 0.62 * float(e[1]))], 0.034, 8, pole.darkened(0.15), S.WOOD)
	P.deck(k, 17, func(i: int) -> Color: return Color(0.50, 0.42, 0.29).darkened(0.18 * Pen.h(i, 3)), S.WOOD, pole.lightened(0.1), 0.10)
	# the stair: split logs on two poles
	for s: Array in P.strings():
		k.tube([(s[0] as Vector3) - Vector3(0, 0.02, 0), (s[1] as Vector3) - Vector3(0, 0.02, 0)], 0.052, 10, bark, S.ROUGH)
	P.treads(func(i: int, at: Vector3, _t: float) -> void:
		k.board(at - Vector3(0, 0.0185, 0), Vector3(0.95, 0.037, 0.215), Basis(Vector3.UP, 0.03 * (Pen.h(i, 46) - 0.5)), pole.darkened(0.12 * Pen.h(i, 3)), S.WOOD, 0.007, 0, pole.lightened(0.12))
		k.tube([at + Vector3(-0.465, -0.050, 0), at + Vector3(0.465, -0.050, 0)], [Vector2(0.088, 0.040), Vector2(0.084, 0.038)], 9, bark, S.ROUGH, 3, false, Vector3.BACK)
		for sg: float in [-1.0, 1.0]:
			k.ring(at + Vector3(sg * 0.42, -0.045, 0), Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK) * Basis(Vector3.UP, 0.0), 0.075, 0.008, 10, 5, cord, S.ROPE))
	for h: Array in P.handrails():
		k.tube([h[0], (h[0] as Vector3) + Vector3(0, 1.14, 0)], [0.034, 0.028], 9, pole, S.WOOD)
		k.tube(h[1], 0.021, 8, cord, S.ROPE)
	# the railing: poles lashed crosswise, camouflage canvas laced behind them
	for ri in 3:
		var r: Array = P.rails()[ri]
		var a: Vector3 = r[0] + Vector3.UP * P.RAIL
		var b: Vector3 = r[1] + Vector3.UP * P.RAIL
		var d := (b - a).normalized()
		var out := d.cross(Vector3.UP)
		if out.dot(a.lerp(b, 0.5) - Vector3(0, a.y, P.WM)) < 0.0:
			out = -out
		k.tube([a - d * 0.10, b + d * (0.10 if ri < 2 else 0.05)], [0.036, 0.031], 9, pole, S.WOOD)
		k.tube([a - Vector3.UP * 0.70, b - Vector3.UP * 0.70], [0.028, 0.026], 8, pole.darkened(0.1), S.WOOD)
		var n := roundi(a.distance_to(b) / 0.72)
		for i in n:
			var p := a.lerp(b, float(i) / n)
			var q := a.lerp(b, float(i + 1) / n)
			k.tube([p - Vector3.UP * 0.69 + out * 0.040, q - Vector3.UP * 0.01 + out * 0.040], 0.020, 7, pole.darkened(0.06), S.WOOD)
			k.tube([p - Vector3.UP * 0.01 + out * 0.075, q - Vector3.UP * 0.69 + out * 0.075], 0.020, 7, pole.lightened(0.04), S.WOOD)
			var c := (p + q) * 0.5 - Vector3.UP * 0.35 + out * 0.057
			for sg: float in [-1.0, 1.0]:
				k.ring(c, Pen.basis_y((Vector3.UP + d * sg).normalized()), 0.040, 0.0085, 10, 5, cord, S.ROPE)
		var nu := roundi(a.distance_to(b) / 0.078)
		var cells := func(u: int, v: int) -> Color: return _camo(u * 0.078 + ri * 3.7, v * 0.078, 11)
		_screen(k, a - Vector3.UP * 0.66, b - Vector3.UP * 0.66, 0.56, nu, 7, cells, out)
	k.tube([Vector3(P.GAP, P.DECK - 0.01, P.Z1 - 0.12), Vector3(P.GAP, P.DECK + 0.92, P.Z1 - 0.12)], [0.046, 0.040], 9, pole, S.WOOD)
	# the hut: canvas laced to a frame of poles, the same inside and out
	for wi in 4:
		var w: Array = P.walls()[wi]
		var nu := roundi(w[3] * 2.0 / 0.0835)
		var ny := 20
		var du: float = w[3] * 2.0 / nu
		var dy := (P.EAVE - P.DECK) / ny
		for i in nu:
			for j in ny:
				var u0: float = -w[3] + du * i
				var v0 := P.DECK + dy * j
				var col := _camo(u0 + wi * 2.9, v0, 23).darkened(0.05 * Pen.h(i * 31 + j, 7))
				for r: Array in Pen.cut(u0, u0 + du, v0, v0 + dy, w[4]):
					var ids := []
					for q: Array in [[r[0], r[2]], [r[1], r[2]], [r[1], r[3]], [r[0], r[3]]]:
						var bulge := 0.013 * sin(q[0] * 9.0 + wi) * sin((float(q[1]) - P.DECK) * 5.0)
						ids.append(k.cloth.add(P.on_wall(w, q[0], q[1], bulge), w[2], Pen.a(col, 0.0), Vector2(q[0], q[1]), Vector2(w[3] - absf(q[0]), float(q[1]) - P.DECK)))
					k.cloth.quad(ids[0], ids[1], ids[2], ids[3])
		for y: float in [P.DECK + 0.03, P.EAVE - 0.02]:
			for s: Array in Pen._spans(-w[3], w[3], y, w[4]):
				k.tube([P.on_wall(w, s[0], y), P.on_wall(w, s[1], y)], 0.030, 8, pole, S.WOOD)
		for h: Array in w[4]:   # poles round the openings
			for sg: float in [-1.0, 1.0]:
				var u: float = (h[1] if sg > 0.0 else h[0]) + sg * 0.030
				k.tube([P.on_wall(w, u, P.DECK), P.on_wall(w, u, P.EAVE)], 0.030, 8, pole.darkened(0.05), S.WOOD)
			for y: float in ([float(h[3]) + 0.030] if h[2] < P.DECK + 0.1 else [float(h[3]) + 0.030, float(h[2]) - 0.030]):
				k.tube([P.on_wall(w, h[0] - 0.10, y, 0.020), P.on_wall(w, h[1] + 0.10, y, 0.020)], 0.028, 8, pole, S.WOOD)
				for sg: float in [-1.0, 1.0]:
					k.ring(P.on_wall(w, (h[1] if sg > 0.0 else h[0]) + sg * 0.030, y, 0.010), Pen.basis_y((Vector3.UP + (w[1] as Vector3) * sg).normalized()), 0.046, 0.0085, 10, 5, cord, S.ROPE)
	for sx: float in [-1.0, 1.0]:
		for z: float in [P.WZ0, P.WZ1]:
			var c := Vector3(sx * P.WX, 0, z)
			k.tube([c + Vector3(0, P.DECK, 0), c + Vector3(0, P.EAVE + 0.03, 0)], [0.046, 0.040], 9, pole, S.WOOD)
			for q in 7:   # (the lacing)
				k.ring(c + Vector3(0, P.DECK + 0.16 + 0.21 * q, 0), Basis(Vector3.RIGHT, 0.35 if q % 2 else -0.35), 0.048, 0.007, 10, 4, cord, S.ROPE)
	for w: Array in P.walls().slice(2):   # the windows' flaps, rolled up and tied
		var y := P.DECK + 1.315
		k.tube([P.on_wall(w, -0.40, y, 0.070), P.on_wall(w, 0.0, y - 0.006, 0.072), P.on_wall(w, 0.40, y, 0.070)], 0.042, 9, CAMO[1], S.ROUGH)
		for sg: float in [-1.0, 1.0]:
			k.ring(P.on_wall(w, sg * 0.24, y - 0.003, 0.071), Pen.basis_y(w[1]), 0.046, 0.007, 10, 4, cord, S.ROPE)
	# the roof: the same canvas, a net over it, and half the forest in the net
	var ridge := P.EAVE + 0.64
	var z0 := P.WZ0 - 0.24
	var z1 := P.WZ1 + 0.30
	var over := P.WX + 0.30
	var s := (ridge - P.EAVE) / P.WX
	_canvas(k, ridge, over, z0, z1, 26, 18, 0.035, func(sx: float, i: int, j: int) -> Color: return _camo(i * 0.085 + 7.0, j * 0.09 * sx + 3.0, 31).darkened(0.10 + 0.05 * Pen.h(i * 31 + j, 8)))
	_canvas_solid(k, ridge, over, z0, z1)
	for z: float in [P.WZ0, P.WZ1]:
		var rows := 8
		for j in rows:   # (the gables, laced shut)
			var y0 := lerpf(P.EAVE, ridge - 0.03, j / float(rows))
			var y1 := lerpf(P.EAVE, ridge - 0.03, (j + 1) / float(rows))
			var h0 := P.WX * (1.0 - j / float(rows))
			var h1 := P.WX * (1.0 - (j + 1) / float(rows))
			var n := maxi(roundi(h0 * 2.0 / 0.0835), 1)
			for i in n:
				var ids := []
				var col := _camo(-h0 + h0 * 2.0 * i / n + z, y0, 41)
				for q: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
					var x := lerpf(-1.0, 1.0, float(q[0]) / n) * (h1 if q[1] else h0)
					ids.append(k.cloth.add(Vector3(x, y1 if q[1] else y0, z), Vector3(0, 0, signf(z - P.WM)), Pen.a(col, 0.0), Vector2(x, y0), Vector2(1, 1)))
				k.cloth.quad(ids[0], ids[1], ids[2], ids[3])
		k.hull([Vector3(-P.WX, P.EAVE, z - 0.03), Vector3(P.WX, P.EAVE, z - 0.03), Vector3(0, ridge - 0.04, z - 0.03), Vector3(-P.WX, P.EAVE, z + 0.03), Vector3(P.WX, P.EAVE, z + 0.03), Vector3(0, ridge - 0.04, z + 0.03)])
	k.tube([Vector3(0, ridge - 0.030, z0 - 0.12), Vector3(0, ridge - 0.030, z1 + 0.12)], [0.034, 0.030], 9, pole, S.WOOD)
	for z: float in [z0 - 0.055, z1 + 0.055]:   # (two poles crossed at each end)
		for sg: float in [-1.0, 1.0]:
			k.tube([Vector3(sg * (over + 0.06), ridge - s * (over + 0.06) - 0.035, z + 0.026 * sg), Vector3(-sg * 0.20, ridge + s * 0.20 - 0.035, z + 0.026 * sg)], [0.028, 0.022], 8, pole.darkened(0.05), S.WOOD)
		k.ring(Vector3(0, ridge - 0.035, z), Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), 0.062, 0.012, 12, 5, cord, S.ROPE)
	for sx: float in [-1.0, 1.0]:
		var nn := Vector3(sx * s, 1, 0).normalized()
		var on := func(u: float, v: float, up: float) -> Vector3:
			return Vector3(sx * over * v, ridge - s * over * v, lerpf(z0, z1, u)) + nn * (up - 0.035 * sin(PI * v) * (0.55 + 0.45 * absf(sin(PI * 3.0 * u))))
		for q in range(-4, 11):   # the net
			for lean: float in [-1.0, 1.0]:
				var u0 := q / 10.0 + (0.0 if lean > 0.0 else 0.4)
				var pts := []
				for e in 6:
					var v := e / 5.0
					var u := u0 + lean * 0.4 * v
					if u >= 0.0 and u <= 1.0:
						pts.append(on.call(u, v, 0.022 + 0.005 * lean))
				if pts.size() > 1:
					k.tube(pts, 0.0060, 4, Color(0.30, 0.28, 0.18), S.ROPE, 0)
		for i in 200:   # leaves in it, thicker toward the eave
			var u := fposmod(i * 0.61803 + 0.13 * Pen.h(i, 71), 1.0)
			var v := pow(Pen.h(i, 72), 0.72)
			var p: Vector3 = on.call(u, minf(v, 0.985), 0.030 + 0.05 * Pen.h(i, 73))
			var a := TAU * Pen.h(i, 74)
			var al := (Vector3(0, 0, cos(a)) + Vector3(sx, -s, 0).normalized() * (0.35 + absf(sin(a)))).normalized()
			var n := (nn + Vector3(Pen.h(i, 75) - 0.5, 0, Pen.h(i, 76) - 0.5) * 0.9).normalized()
			n = (n - al * n.dot(al)).normalized()
			var long := 0.13 + 0.09 * Pen.h(i, 77)
			var wide := long * 0.40
			var col: Color = [Color(0.27, 0.42, 0.17), Color(0.36, 0.50, 0.20), Color(0.21, 0.33, 0.15), Color(0.52, 0.50, 0.20), Color(0.50, 0.33, 0.16)][int(Pen.h(i, 78) * 4.99)]
			k.plate(PackedVector2Array([Vector2(0, 0), Vector2(-wide * 0.42, long * 0.30), Vector2(-wide * 0.36, long * 0.66), Vector2(0, long), Vector2(wide * 0.36, long * 0.66), Vector2(wide * 0.42, long * 0.30)]), 0.004,
					Transform3D(Basis(al.cross(n), al, n), p), col, S.GLOSS)
	# a periscope through the roof, keeping an eye on the neighbors; an aerial behind
	var c := Vector3(0.44, P.EAVE + 0.30, P.WM + 0.26)
	k.tube([c, c + Vector3(0, 0.80, 0)], 0.036, 12, Color(0.30, 0.34, 0.24), S.GLOSS)
	k.lathe(c + Vector3(0, 0.56, 0), [[0.036, 0.0], [0.046, 0.004], [0.046, 0.05], [0.036, 0.054]], 12, IRON, S.METAL)
	k.tube([c + Vector3(0, 0.80, -0.045), c + Vector3(0, 0.80, 0.115)], 0.050, 12, Color(0.30, 0.34, 0.24), S.GLOSS)
	k.tube([c + Vector3(0, 0.80, 0.110), c + Vector3(0, 0.80, 0.122)], 0.056, 12, IRON, S.METAL)
	k.tube([c + Vector3(0, 0.80, 0.1225), c + Vector3(0, 0.80, 0.1245)], 0.042, 12, Pen.a(Color(0.55, 0.80, 0.86), 0.25), S.GLOW)
	var m := Vector3(-P.WX - 0.02, 0, P.WZ0 - 0.03)
	k.tube([m + Vector3(0, P.DECK + 0.70, -0.06), m + Vector3(0, 4.7, -0.06), m + Vector3(0.05, 5.45, -0.06)], [0.012, 0.009, 0.004], 6, IRON.lightened(0.2), S.METAL)
	k.lathe(m + Vector3(0, 4.42, -0.06), [[0.0, 0.0], [0.022, 0.0], [0.022, 0.10], [0.0, 0.10]], 8, INK, S.GLOSS)
	k.egg(m + Vector3(0.05, 5.46, -0.06), Vector3.ONE * 0.018, 5, 7, Color(0.86, 0.22, 0.16), S.GLOSS)
	# a storm lamp by the door; a board that says so
	var f: Array = P.walls()[0]
	var lamp := P.on_wall(f, 0.80, P.DECK + 0.98, 0.125)
	k.tube([P.on_wall(f, 0.80, P.EAVE - 0.03, 0.02), P.on_wall(f, 0.80, P.EAVE - 0.03, 0.125), lamp + Vector3(0, 0.24, 0)], 0.007, 5, cord, S.ROPE)
	k.lathe(lamp, [[0.0, -0.13], [0.058, -0.13], [0.062, -0.09], [0.040, -0.06], [0.036, -0.045]], 10, Color(0.66, 0.16, 0.12), S.GLOSS)
	k.lathe(lamp, [[0.034, -0.045], [0.052, 0.01], [0.050, 0.05], [0.032, 0.085]], 10, Pen.a(Color(1.0, 0.82, 0.46), 0.8), S.GLOW)
	k.lathe(lamp, [[0.036, 0.085], [0.052, 0.09], [0.034, 0.13], [0.016, 0.14], [0.0, 0.142]], 10, Color(0.66, 0.16, 0.12), S.GLOSS)
	for sg: float in [-1.0, 1.0]:
		k.tube([lamp + Vector3(sg * 0.056, -0.10, 0), lamp + Vector3(sg * 0.070, 0.0, 0), lamp + Vector3(sg * 0.050, 0.11, 0), lamp + Vector3(0, 0.235, 0)], 0.005, 5, IRON.lightened(0.1), S.METAL, 0)
	var b := Transform3D(Basis(Vector3.BACK, -0.05), Vector3(0, P.EAVE + 0.12, P.WZ1 + 0.075))
	k.board(b.origin, Vector3(1.16, 0.028, 0.24), b.basis * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), pole.lightened(0.05), S.WOOD, 0.010, 0, pole.lightened(0.15))
	k.words("NOBODY IS HERE", Pen.flat(b * Transform3D(Basis(), Vector3(0, -0.058, 0.0148))), 0.118, CAMO[1].darkened(0.25), {"weight": 0.21, "gap": 0.22, "bounce": 0.35, "fit": 1.02, "sub": S.PAINT})
	# field glasses on the rail
	var g := Vector3(0.78, P.RAIL + 0.066, P.Z1 - 0.12)
	for sg: float in [-1.0, 1.0]:
		k.lathe(g + Vector3(sg * 0.038, 0, -0.075), [[0.0, 0.0], [0.022, 0.0], [0.022, 0.035], [0.027, 0.045], [0.030, 0.085], [0.036, 0.10], [0.036, 0.155], [0.030, 0.155], [0.028, 0.145], [0.0, 0.145]], 12, INK.lightened(0.05), S.GLOSS, Pen.basis_y(Vector3.BACK))
	k.board(g + Vector3(0, 0.004, -0.01), Vector3(0.05, 0.018, 0.05), Basis(), INK.lightened(0.05), S.GLOSS, 0.004)


# A strip of canvas from a to b, `tall` high, one color a cell.
static func _screen(k: Pen, a: Vector3, b: Vector3, tall: float, nu: int, nv: int, f: Callable, out: Vector3) -> void:
	var long := a.distance_to(b)
	for i in nu:
		for j in nv:
			var ids := []
			var col: Color = f.call(i, j)
			for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var u := float(q[0]) / nu
				var v := float(q[1]) / nv
				ids.append(k.cloth.add(a.lerp(b, u) + Vector3.UP * tall * v, out, Pen.a(col, 0.0), Vector2(u * long, v * tall), Vector2(minf(u, 1.0 - u) * long, minf(v, 1.0 - v) * tall)))
			k.cloth.quad(ids[0], ids[1], ids[2], ids[3])
