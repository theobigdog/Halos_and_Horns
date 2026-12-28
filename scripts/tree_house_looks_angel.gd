# Three heavenly tree houses (tree_house_looks.gd): a chapel that drifted in on a cloud, a gilded aviary and a star lookout of stained glass.
extends RefCounted

const P = preload("res://scripts/tree_house_looks_parts.gd")
const Pen = preload("res://scripts/yard_sale_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

const WHITE := Color(0.95, 0.94, 0.90)
const PEARL := Color(0.90, 0.89, 0.88)
const GOLD := Color(1.0, 0.78, 0.32)
const SKY := Color(0.50, 0.72, 0.92)
const NIGHT := Color(0.13, 0.16, 0.36)


static func draw(k: Pen, look: int) -> void:
	match look:
		0: _chapel(k)
		1: _aviary(k)
		2: _stars(k)


# A turned baluster from the deck to the top rail.
static func _baluster(k: Pen, foot: Vector3, tall: float, r: float, col: Color, sub: int, n := 8) -> void:
	k.lathe(foot, [[r * 1.25, 0.0], [r * 1.25, tall * 0.07], [r * 0.62, tall * 0.13], [r * 1.35, tall * 0.33], [r * 0.95, tall * 0.55], [r * 0.55, tall * 0.80], [r * 1.05, tall * 0.88], [r * 1.05, tall]], n, col, sub)


# ---------------------------------------------------------------- the cloud chapel

static func _chapel(k: Pen) -> void:
	P.solids(k)
	# columns, turned, gold at the head; over the deck they are the railing's posts with a ball on top
	for p: Vector3 in P.posts():
		k.lathe(p, [[0.0, -0.02], [0.135, -0.02], [0.135, 0.05], [0.105, 0.07], [0.118, 0.11], [0.090, 0.16], [0.078, 1.92], [0.092, 1.95]], 16, WHITE, S.PAINT)
		k.lathe(p + Vector3(0, 1.95, 0), [[0.094, 0.0], [0.100, 0.03], [0.090, 0.06], [0.125, 0.20], [0.130, 0.24], [0.09, 0.24]], 16, GOLD, S.METAL)
		k.lathe(p + Vector3(0, P.DECK, 0), [[0.085, 0.0], [0.085, 0.10], [0.062, 0.13], [0.062, 0.74], [0.085, 0.78], [0.085, 0.86], [0.0, 0.88]], 12, WHITE, S.PAINT)
		k.egg(p + Vector3(0, P.DECK + 0.935, 0), Vector3(0.068, 0.068, 0.068), 8, 12, GOLD, S.METAL)
	P.beams(k, PEARL, S.PAINT, false)
	P.deck(k, 15, func(i: int) -> Color: return PEARL.darkened(0.03 + 0.07 * Pen.h(i, 3)), S.PAINT)
	# the cloud it came on: billows under the rim of the deck, all the way round but at the stair
	var i := 0
	for side: Array in [[Vector3(-1.52, 0, 0.0), Vector3(-1.52, 0, -2.9), 9], [Vector3(-1.4, 0, -2.86), Vector3(1.4, 0, -2.86), 9], [Vector3(1.52, 0, -2.9), Vector3(1.52, 0, 0.0), 9], [Vector3(1.4, 0, -0.03), Vector3(-0.15, 0, -0.03), 5]]:
		for q in side[2]:
			var t: float = (q + 0.5) / float(side[2])
			var r := 0.17 + 0.11 * Pen.h(i, 5)
			var at := (side[0] as Vector3).lerp(side[1], t) + Vector3(0.03 * (Pen.h(i, 6) - 0.5), 2.345 - r * 0.86, 0.03 * (Pen.h(i, 7) - 0.5))
			k.egg(at, Vector3(r * 1.14, r * 0.88, r * 1.14), 9, 14, Color(0.99, 0.99, 1.0), S.GLOSS, Basis(Vector3.UP, 1.7 * i), 0.055)
			if q % 2 == 0:
				k.egg(at.lerp(Vector3(0, at.y, P.WM), 0.16) - Vector3(0, r * 0.45, 0), Vector3(r, r * 0.72, r) * 0.82, 6, 9, Color(0.86, 0.90, 0.98), S.GLOSS, Basis(Vector3.UP, 0.7 * i), 0.055)
			i += 1
	# the stair: white treads, a runner of blue up their middle, gold noses
	for s: Array in P.strings():
		k.board((s[0] + s[1]) * 0.5, Vector3((s[0] as Vector3).distance_to(s[1]), 0.18, 0.05), Pen.basis_x(s[1] - s[0]), WHITE, S.PAINT, 0.009)
	P.treads(func(_i: int, at: Vector3, _t: float) -> void:
		k.board(at - Vector3(0, 0.02, 0), Vector3(0.80, 0.040, 0.24), Basis(), WHITE, S.PAINT, 0.006)
		k.board(at + Vector3(0, 0.001, -0.004), Vector3(0.42, 0.010, 0.236), Basis(), SKY.darkened(0.12), S.PAINT, 0.003)
		k.tube([at + Vector3(-0.39, -0.012, 0.121), at + Vector3(0.39, -0.012, 0.121)], 0.010, 6, GOLD, S.METAL))
	for h: Array in P.handrails():
		_baluster(k, h[0], 1.10, 0.036, WHITE, S.PAINT, 10)
		k.egg((h[0] as Vector3) + Vector3(0, 1.145, 0), Vector3.ONE * 0.052, 7, 10, GOLD, S.METAL)
		k.tube(h[1], 0.021, 8, GOLD, S.METAL)
	# the railing
	for r: Array in P.rails():
		var a: Vector3 = r[0] + Vector3.UP * P.RAIL
		var b: Vector3 = r[1] + Vector3.UP * P.RAIL
		k.board((a + b) * 0.5, Vector3(a.distance_to(b) - 0.1, 0.05, 0.10), Pen.basis_x(b - a), WHITE, S.PAINT, 0.010)
		k.board((a + b) * 0.5 - Vector3.UP * 0.74, Vector3(a.distance_to(b) - 0.1, 0.045, 0.07), Pen.basis_x(b - a), WHITE, S.PAINT, 0.008)
	P.pickets(0.165, func(at: Vector3, _al: Vector3, _ri: int, _i: int) -> void:
		_baluster(k, at - Vector3.UP * 0.720, 0.70, 0.026, WHITE, S.PAINT, 8))
	k.lathe(Vector3(P.GAP, P.DECK, P.Z1 - 0.12), [[0.05, 0.0], [0.05, 0.86], [0.0, 0.88]], 10, WHITE, S.PAINT)
	k.egg(Vector3(P.GAP, P.DECK + 0.915, P.Z1 - 0.12), Vector3.ONE * 0.050, 7, 10, GOLD, S.METAL)
	# walls: white boards, a slim batten over every joint, a blue skirting, corners like flat columns
	P.uprights(0.192, func(at: Vector3, tall: float, wide: float, q: int, w: Array, _wi: int) -> void:
		k.board(at, Vector3(tall, 0.030, wide - 0.002), P.upright(w), WHITE.darkened(0.03 * Pen.h(q, 9)), S.PAINT, 0.003))
	for w: Array in P.walls():
		var n := roundi(w[3] * 2.0 / 0.192)
		for q in range(1, n):
			var u: float = -w[3] + w[3] * 2.0 * q / n
			for r: Array in Pen.cut(u - 0.018, u + 0.018, P.DECK, P.EAVE, w[4]):
				if r[1] - r[0] > 0.03:
					k.board(P.on_wall(w, u, (r[2] + r[3]) * 0.5, 0.022), Vector3(r[3] - r[2], 0.022, 0.034), P.upright(w), Color(0.80, 0.88, 0.95), S.PAINT, 0.006)
		for r: Array in Pen.cut(-w[3], w[3], P.DECK, P.DECK + 0.16, w[4]):
			k.board(P.on_wall(w, (r[0] + r[1]) * 0.5, P.DECK + 0.08, 0.034), Vector3(r[1] - r[0], 0.022, 0.16), P.level(w), SKY, S.PAINT, 0.006)
	P.corners(k, WHITE, S.PAINT, 0.13)
	for sx: float in [-1.0, 1.0]:
		for z: float in [P.WZ0, P.WZ1]:
			k.board(Vector3(sx * P.WX, P.EAVE - 0.09, z), Vector3(0.17, 0.07, 0.17), Basis(), GOLD, S.METAL, 0.016)
			k.board(Vector3(sx * P.WX, P.DECK + 0.07, z), Vector3(0.17, 0.14, 0.17), Basis(), WHITE, S.PAINT, 0.014)
	P.frames(k, WHITE, S.PAINT)
	# the windows' blue shutters, folded back, and a gilt halo over each
	for w: Array in P.walls().slice(2):
		for sg: float in [-1.0, 1.0]:
			k.board(P.on_wall(w, sg * 0.565, P.DECK + 0.92, 0.045), Vector3(0.60, 0.024, 0.20), P.upright(w), SKY.darkened(0.08), S.PAINT, 0.007)
			for q in 5:
				k.board(P.on_wall(w, sg * 0.565, P.DECK + 0.71 + 0.105 * q, 0.062), Vector3(0.155, 0.014, 0.060), P.level(w) * Basis(Vector3.RIGHT, 0.45), SKY.lightened(0.18), S.PAINT, 0.003)
		k.ring(P.on_wall(w, 0.0, P.DECK + 1.435, 0.062), Basis(w[1], w[2], (w[1] as Vector3).cross(w[2])), 0.080, 0.013, 20, 6, GOLD, S.METAL)
	# the roof: feathers, sky blue at the eaves and white at the ridge
	var ridge := P.EAVE + 0.96
	P.gables(k, ridge, WHITE, S.PAINT)
	var over := P.WX + 0.24
	var s := (ridge - P.EAVE) / P.WX
	for sx: float in [-1.0, 1.0]:
		var down := Vector3(sx, -s, 0).normalized() * (over / absf(Vector3(sx, -s, 0).normalized().x))
		var nn := Vector3(sx * s, 1, 0).normalized()
		P.slope(k, Vector3(0, ridge, P.WZ0 - 0.22), Vector3(0, ridge, P.WZ1 + 0.24), down, 0.05, WHITE, S.PAINT)
		P.tiles(k, Vector3(0, ridge, P.WM + 0.01) + down * 0.01, Vector3(0, 0, -sx), down * 1.015, nn, 2.18, down.length() * 0.985, 0.182, 0.152,
				func(r: int, q: int, rows: int) -> Color: return Color(0.97, 0.97, 0.98).lerp(SKY.darkened(0.10), clampf(float(r) / (rows - 1) * 1.15 - 0.08 + 0.12 * (Pen.h(q, r + 11) - 0.5), 0.0, 1.0)), S.PAINT)
		for z: float in [P.WZ0 - 0.235, P.WZ1 + 0.255]:   # (barge boards, scalloped with gold beads)
			k.board(Vector3(0, ridge - 0.06, z + 0.002 * sx) + down * 0.5, Vector3(down.length() + 0.05, 0.15, 0.030), Pen.basis_x(down), WHITE, S.PAINT, 0.007)
			for q in 9:
				k.egg(Vector3(0, ridge - 0.15, z) + down * (0.09 + 0.108 * q), Vector3.ONE * 0.024, 5, 7, GOLD, S.METAL)
	k.tube([Vector3(0, ridge + 0.045, P.WZ0 - 0.25), Vector3(0, ridge + 0.045, P.WZ1 + 0.27)], 0.036, 9, GOLD, S.METAL)
	# over the door a fan of colored glass under a gilt arch
	var f: Array = P.walls()[0]
	var c := P.on_wall(f, 0.0, P.DECK + 1.535, 0.0)
	var glass := [Color(0.98, 0.56, 0.62), Color(1.0, 0.80, 0.36), Color(0.52, 0.80, 0.98), Color(0.99, 0.95, 0.80), Color(0.52, 0.80, 0.98), Color(1.0, 0.80, 0.36), Color(0.98, 0.56, 0.62)]
	for q in 7:
		var a0 := PI * q / 7.0 + 0.025
		var a1 := PI * (q + 1) / 7.0 - 0.025
		k.plate(PackedVector2Array([Vector2.from_angle(a0) * 0.12, Vector2.from_angle(a0) * 0.37, Vector2.from_angle((a0 + a1) * 0.5) * 0.375, Vector2.from_angle(a1) * 0.37, Vector2.from_angle(a1) * 0.12]), 0.016,
				Transform3D(Basis(), c + Vector3(0, 0, 0.044)), Pen.a(glass[q], 0.55), S.GLOW)
		for e: float in [a0 - 0.025, PI] if q == 6 else [a0 - 0.025]:
			k.tube([c + Vector3(cos(e) * 0.10, sin(e) * 0.10, 0.050), c + Vector3(cos(e) * 0.40, sin(e) * 0.40, 0.050)], 0.011, 5, GOLD, S.METAL, 0)
	k.plate(P.disc(16, 0.115), 0.03, Transform3D(Basis(), c + Vector3(0, 0, 0.047)), GOLD, S.METAL)
	var arch := []
	for q in 17:
		arch.append(c + Vector3(cos(PI * q / 16.0) * 0.41, sin(PI * q / 16.0) * 0.41, 0.045))
	k.tube(arch, 0.034, 8, WHITE, S.PAINT)
	for sg: float in [-1.0, 1.0]:   # (a wing either side of it)
		for q in 6:
			var a := PI * 0.5 - sg * (1.02 + 0.13 * q)
			k.plate(P.tongue(0.085, 0.36 - 0.045 * q), 0.014, Transform3D(Basis(Vector3.BACK, a + PI * 0.5), c + Vector3(sg * 0.47, 0.13 - 0.034 * q, 0.036 + 0.010 * q)), GOLD.darkened(0.26 - 0.13 * (q % 3)), S.METAL)
	# the bell under its own little roof, astride the ridge, a halo over it
	var o := Vector3(0, ridge - 0.02, P.WZ1 - 0.30)
	k.board(o + Vector3(0, 0.05, 0), Vector3(0.40, 0.12, 0.40), Basis(), WHITE, S.PAINT, 0.012)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.lathe(o + Vector3(sx * 0.145, 0.10, sz * 0.145), [[0.028, 0.0], [0.020, 0.03], [0.020, 0.27], [0.030, 0.30]], 8, WHITE, S.PAINT)
	k.lathe(o + Vector3(0, 0.12, 0), [[0.085, 0.0], [0.090, 0.012], [0.066, 0.06], [0.054, 0.13], [0.030, 0.17], [0.0, 0.18]], 14, GOLD, S.METAL)
	k.lathe(o + Vector3(0, 0.12, 0), [[0.0, 0.165], [0.046, 0.12], [0.080, 0.0]], 14, GOLD.darkened(0.4), S.METAL)
	k.egg(o + Vector3(0, 0.115, 0), Vector3.ONE * 0.024, 6, 8, GOLD.darkened(0.2), S.METAL)
	k.tube([o + Vector3(0, 0.30, 0), o + Vector3(0, 0.41, 0)], 0.008, 5, GOLD, S.METAL, 0)
	k.lathe(o + Vector3(0, 0.395, 0), [[0.0, 0.0], [0.245, 0.0], [0.245, 0.025], [0.10, 0.16], [0.035, 0.30], [0.0, 0.33]], 4, SKY.darkened(0.12), S.PAINT, Basis(Vector3.UP, PI * 0.25))
	k.ring(o + Vector3(0, 0.79, 0), Basis(Vector3.RIGHT, 0.22), 0.115, 0.016, 22, 7, Pen.a(Color(1.0, 0.84, 0.42), 0.7), S.GLOW)
	k.box(o + Vector3(0, 0.30, 0), Vector3(0.38, 0.62, 0.38))


# ---------------------------------------------------------------- the gilded aviary

const EGGSHELL := Color(0.62, 0.84, 0.84)

static func _aviary(k: Pen) -> void:
	P.solids(k)
	# white posts, a gold vine climbing each
	var ps := P.posts()
	for i in 4:
		var p: Vector3 = ps[i]
		k.lathe(p, [[0.0, -0.02], [0.13, -0.02], [0.13, 0.04], [0.095, 0.08], [0.082, 0.14], [0.080, 2.20], [0.105, 2.28], [0.085, 2.36], [0.066, 2.45], [0.060, 3.16], [0.075, 3.20], [0.0, 3.205]], 14, WHITE, S.PAINT)
		var sg := 1.0 if i in [0, 3] else -1.0
		var vine := P.spiral(p, 0.093, 0.10, 2.20, 2.6 * sg, 0.8 * i, 40)
		k.tube(vine, 0.013, 6, GOLD, S.METAL)
		for q in range(3, 38, 3):
			var v: Vector3 = vine[q]
			var out := (v - p) * Vector3(1, 0, 1)
			var al := ((vine[q + 1] as Vector3) - v).normalized().rotated(out.normalized(), 0.8 * (1.0 if q % 2 else -1.0))
			_leaf(k, v + out.normalized() * 0.006, al, out.normalized(), 0.105, 0.048)
		k.lathe(p + Vector3(0, 3.20, 0), [[0.045, 0.0], [0.040, 0.02], [0.070, 0.07], [0.062, 0.12], [0.022, 0.18], [0.0, 0.22]], 12, GOLD, S.METAL)
	P.beams(k, WHITE, S.PAINT, false)
	for sx: float in [-1.0, 1.0]:   # (gilt scrolls for braces)
		for e: Array in [[P.Z0 + 0.12, 1.0], [P.Z1 - 0.12, -1.0]]:
			var pts := []
			for q in 15:
				var a := TAU * 0.86 * q / 14.0
				pts.append(Vector3(sx * (P.HX - 0.12), 2.02 + sin(a + PI) * (0.21 - 0.010 * q), float(e[0]) + float(e[1]) * (0.31 - cos(a) * (0.21 - 0.010 * q))))
			k.tube(pts, 0.014, 6, GOLD, S.METAL)
	P.deck(k, 15, func(i: int) -> Color: return Color(0.86, 0.80, 0.70).darkened(0.08 * Pen.h(i, 3)), S.VARNISH)
	for e: Array in [[Vector3(-P.HX - 0.03, 2.335, P.Z0), Vector3(-P.HX - 0.03, 2.335, P.Z1)], [Vector3(P.HX + 0.03, 2.335, P.Z0), Vector3(P.HX + 0.03, 2.335, P.Z1)],
			[Vector3(-P.HX, 2.335, P.Z0 - 0.01), Vector3(P.HX, 2.335, P.Z0 - 0.01)], [Vector3(-0.40, 2.335, P.Z1 + 0.012), Vector3(P.HX, 2.335, P.Z1 + 0.012)]]:
		k.board((e[0] + e[1]) * 0.5, Vector3((e[0] as Vector3).distance_to(e[1]), 0.10, 0.022), Pen.basis_x(e[1] - e[0]), GOLD, S.METAL, 0.006)
	# the stair: perches for treads would be cruel, so: varnished boards, a gilt feather let into each
	for s: Array in P.strings():
		k.board((s[0] + s[1]) * 0.5, Vector3((s[0] as Vector3).distance_to(s[1]), 0.17, 0.045), Pen.basis_x(s[1] - s[0]), WHITE, S.PAINT, 0.009)
	P.treads(func(i: int, at: Vector3, _t: float) -> void:
		k.board(at - Vector3(0, 0.02, 0), Vector3(0.80, 0.040, 0.24), Basis(), Color(0.86, 0.80, 0.70).darkened(0.05 * (i % 2)), S.VARNISH, 0.008)
		_leaf(k, at + Vector3(-0.17 if i % 2 else 0.17, 0.002, 0.03), Vector3(1 if i % 2 else -1, 0, -0.12).normalized(), Vector3.UP, 0.34, 0.080))
	for h: Array in P.handrails():
		_baluster(k, h[0], 1.10, 0.034, WHITE, S.PAINT, 10)
		k.lathe((h[0] as Vector3) + Vector3(0, 1.10, 0), [[0.030, 0.0], [0.046, 0.04], [0.016, 0.10], [0.0, 0.13]], 10, GOLD, S.METAL)
		k.tube(h[1], 0.021, 8, GOLD, S.METAL)
	# the railing: gilt bars, bent into hoops at their heads
	for r: Array in P.rails():
		var a: Vector3 = r[0] + Vector3.UP * P.RAIL
		var b: Vector3 = r[1] + Vector3.UP * P.RAIL
		k.tube([a, b], 0.030, 9, WHITE, S.PAINT, 0)
		k.tube([a - Vector3.UP * 0.72, b - Vector3.UP * 0.72], 0.018, 7, GOLD, S.METAL, 0)
		var d := (b - a).normalized()
		var n := roundi(a.distance_to(b) / 0.21)
		for i in n:
			var c := a.lerp(b, (i + 0.5) / n)
			var hw := a.distance_to(b) / n * 0.5
			var pts := [c - d * hw * 0.82 - Vector3.UP * 0.715]
			for q in 8:
				pts.append(c - d * cos(PI * q / 7.0) * hw * 0.82 + Vector3.UP * (-0.20 + sin(PI * q / 7.0) * 0.165))
			pts.append(c + d * hw * 0.82 - Vector3.UP * 0.715)
			k.tube(pts, 0.0095, 6, GOLD, S.METAL, 0)
			k.tube([c - Vector3.UP * 0.715, c - Vector3.UP * 0.30], 0.0085, 6, GOLD, S.METAL, 0)
			k.egg(c - Vector3.UP * 0.285, Vector3(0.017, 0.030, 0.017), 5, 7, GOLD, S.METAL)
	k.lathe(Vector3(P.GAP, P.DECK, P.Z1 - 0.12), [[0.05, 0.0], [0.035, 0.05], [0.035, 0.80], [0.045, 0.84], [0.0, 0.845]], 10, WHITE, S.PAINT)
	k.lathe(Vector3(P.GAP, P.DECK + 0.84, P.Z1 - 0.12), [[0.035, 0.0], [0.050, 0.04], [0.016, 0.10], [0.0, 0.13]], 10, GOLD, S.METAL)
	# the cage: eggshell enamel behind gilt bars, three gilt bands
	for w: Array in P.walls():
		for r: Array in Pen.cut(-w[3], w[3], P.DECK, P.EAVE, w[4]):
			k.board(P.on_wall(w, (r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5), Vector3(r[1] - r[0], 0.034, r[3] - r[2]), P.level(w), EGGSHELL, S.GLOSS, 0.001)
		var n := roundi(w[3] * 2.0 / 0.105)
		for i in range(1, n):
			var u: float = -w[3] + w[3] * 2.0 * i / n
			for r: Array in Pen.cut(u - 0.012, u + 0.012, P.DECK, P.EAVE, w[4]):
				if r[1] - r[0] > 0.02:
					for sg: float in [-1.0, 1.0]:
						k.tube([P.on_wall(w, u, r[2], sg * 0.022), P.on_wall(w, u, r[3], sg * 0.022)], 0.0095, 6, GOLD, S.METAL, 0)
		for y: float in [P.DECK + 0.045, P.DECK + 0.42, P.DECK + 1.50]:
			for s: Array in Pen._spans(-w[3], w[3], y, w[4]):
				for sg: float in [-1.0, 1.0]:
					k.tube([P.on_wall(w, s[0], y, sg * 0.030), P.on_wall(w, s[1], y, sg * 0.030)], 0.014, 7, GOLD, S.METAL, 3)
	P.frames(k, WHITE, S.PAINT, 0.075, 0.11)
	for sx: float in [-1.0, 1.0]:
		for z: float in [P.WZ0, P.WZ1]:
			k.lathe(Vector3(sx * P.WX, P.DECK, z), [[0.0, -0.004], [0.075, 0.0], [0.075, 0.08], [0.052, 0.11], [0.052, 1.48], [0.075, 1.52], [0.075, 1.62], [0.0, 1.624]], 12, WHITE, S.PAINT)
	# its dome, from a cornice as square as the cage to a ring at the top, ribbed in gold
	var N := 40
	var prof := [[1.0, 0.0], [1.045, 0.13], [1.03, 0.27], [0.95, 0.43], [0.81, 0.58], [0.62, 0.71], [0.43, 0.81], [0.27, 0.90], [0.155, 1.00], [0.09, 1.10], [0.062, 1.17]]
	var at_ := func(a: float, t: float) -> Vector3:
		var q := clampi(int(t), 0, prof.size() - 2)
		var m := lerpf(prof[q][0], prof[q + 1][0], t - q)
		var y := lerpf(prof[q][1], prof[q + 1][1], t - q)
		var sq := lerpf(5.0, 2.0, clampf(y / 0.55, 0.0, 1.0))
		var cc := cos(a)
		var ss := sin(a)
		var e := pow(pow(absf(cc), sq) + pow(absf(ss), sq), -1.0 / sq)
		var rx := lerpf(P.WX + 0.10, 0.95, clampf(y / 0.9, 0.0, 1.0))
		var rz := lerpf(0.85 + 0.10, 0.95, clampf(y / 0.9, 0.0, 1.0))
		return Vector3(cc * e * m * rx, P.EAVE + 0.055 + y, P.WM + ss * e * m * rz)
	k.sheet(prof.size() - 1, N, func(i: int, j: int) -> Array:
		return [at_.call(TAU * j / N, i), EGGSHELL.lerp(WHITE, i / 10.0 * 0.7), Vector2(j * 0.16, i * 0.15)], Vector3.UP, S.GLOSS)
	for j in 20:
		var pts := []
		for i in 11:
			var p: Vector3 = at_.call(TAU * (j * 2) / N, i)
			pts.append(p + (p - Vector3(0, P.EAVE + 0.15, P.WM)).normalized() * 0.006)
		k.tube(pts, 0.013, 5, GOLD, S.METAL, 0)
	for e: Array in [[2, 0.012], [5, 0.012]]:
		var pts := []
		for j in N:
			var p: Vector3 = at_.call(TAU * j / N, e[0])
			pts.append(p + (p - Vector3(0, P.EAVE + 0.15, P.WM)).normalized() * 0.012)
		k.tube(pts, e[1], 5, GOLD, S.METAL, 0, true)
	var rim := PackedVector2Array()   # (the cornice: a floor under the dome)
	for j in N:
		var p: Vector3 = at_.call(TAU * j / N, 0)
		rim.append(Vector2(p.x, -(p.z - P.WM)) * 1.035)
	k.plate(rim, 0.075, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, P.EAVE + 0.030, P.WM)), WHITE, S.PAINT)
	var bead := []
	for q: Vector2 in rim:
		bead.append(Vector3(q.x * 1.004, P.EAVE + 0.068, P.WM - q.y * 1.004))
	k.tube(bead, 0.018, 6, GOLD, S.METAL, 0, true)
	var top := Vector3(0, P.EAVE + 0.055 + 1.17, P.WM)
	k.lathe(top, [[0.075, -0.03], [0.085, 0.0], [0.05, 0.03], [0.066, 0.07], [0.02, 0.12], [0.0, 0.125]], 12, GOLD, S.METAL)
	k.ring(top + Vector3(0, 0.235, 0), Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), 0.115, 0.017, 24, 7, GOLD, S.METAL)
	P.stacked(k, [P.oval(16, P.WX + 0.14, 0.99, P.EAVE, 5.0), P.oval(16, P.WX + 0.12, 0.98, P.EAVE + 0.30, 4.0), P.oval(14, 0.92, 0.84, P.EAVE + 0.63), P.oval(12, 0.44, 0.43, P.EAVE + 0.86), P.oval(8, 0.10, 0.10, P.EAVE + 1.20)])
	# over the door two gilt feathers crossed, and a swing nobody has claimed inside
	for sg: float in [-1.0, 1.0]:
		_leaf(k, Vector3(sg * 0.23, P.DECK + 1.56, P.WZ1 + 0.075 + 0.006 * sg), Vector3(-sg * 0.93, 0.36, 0).normalized(), Vector3.BACK, 0.46, 0.105)
	k.egg(Vector3(0, P.DECK + 1.645, P.WZ1 + 0.09), Vector3(0.036, 0.036, 0.022), 6, 9, Color(0.93, 0.40, 0.50), S.GLOSS)
	for sg: float in [-1.0, 1.0]:
		k.tube([Vector3(sg * 0.15, P.EAVE - 0.01, P.WM - 0.35), Vector3(sg * 0.15, P.EAVE - 0.40, P.WM - 0.35)], 0.006, 5, GOLD, S.METAL, 0)
	k.tube([Vector3(-0.19, P.EAVE - 0.40, P.WM - 0.35), Vector3(0.19, P.EAVE - 0.40, P.WM - 0.35)], 0.014, 7, Color(0.70, 0.50, 0.30), S.WOOD)


# A gilt leaf or feather lying along `al`, its face `out`: a midrib and a vane either side, closed underneath.
static func _leaf(k: Pen, at: Vector3, al: Vector3, out: Vector3, long: float, wide: float) -> void:
	var o := PackedVector2Array()
	for i in 7:
		var t := i / 6.0
		o.append(Vector2(-sin(PI * pow(t, 0.75)) * wide * 0.5, t * long))
	for i in range(5, 0, -1):
		var t := i / 6.0
		o.append(Vector2(sin(PI * pow(t, 0.75)) * wide * 0.5, t * long))
	var z := (out - al * out.dot(al)).normalized()
	var b := Basis(al.cross(z), al, z)
	k.plate(o, 0.006, Transform3D(b, at + z * 0.004), GOLD, S.METAL)
	k.tube([at - al * long * 0.10 + z * 0.006, at + al * long * 0.55 + z * 0.010, at + al * long * 0.98 + z * 0.006], [0.0065, 0.0050, 0.001], 5, GOLD.darkened(0.18), S.METAL, 0)


# ---------------------------------------------------------------- the star lookout

static func _stars(k: Pen) -> void:
	P.solids(k)
	var silver := Color(0.82, 0.86, 0.94)
	# posts of night blue, eight-sided, a silver ribbon round each, a star on top of the railing's
	var ps := P.posts()
	for i in 4:
		var p: Vector3 = ps[i]
		k.lathe(p, [[0.0, -0.02], [0.125, -0.02], [0.125, 0.10], [0.090, 0.16], [0.080, 2.24], [0.110, 2.30], [0.110, 2.36], [0.070, 2.42], [0.066, 3.22], [0.0, 3.23]], 8, NIGHT, S.PAINT, Basis(Vector3.UP, PI / 8.0))
		var pts := P.spiral(p, 0.090, 0.18, 2.22, 3.0 if i % 2 else -3.0, i, 44)
		k.tube(pts, pts.map(func(_q) -> Vector2: return Vector2(0.007, 0.022)), 6, silver, S.METAL, 3, false, Vector3.UP)
		k.lathe(p + Vector3(0, 3.225, 0), [[0.050, 0.0], [0.050, 0.02], [0.020, 0.05], [0.0, 0.052]], 8, GOLD, S.METAL)
		for q in 2:
			k.plate(P.star(5, 0.092, 0.42), 0.020, Transform3D(Basis(Vector3.UP, PI * 0.5 * q + PI * 0.25), p + Vector3(0, 3.345, 0)), GOLD, S.METAL)
	P.beams(k, NIGHT.lightened(0.08), S.PAINT)
	P.deck(k, 15, func(i: int) -> Color: return Color(0.30, 0.36, 0.58).darkened(0.16 * Pen.h(i, 3)), S.PAINT)
	# the stair: every tread a step of the moon, from new to full
	for s: Array in P.strings():
		k.board((s[0] + s[1]) * 0.5, Vector3((s[0] as Vector3).distance_to(s[1]), 0.17, 0.045), Pen.basis_x(s[1] - s[0]), NIGHT, S.PAINT, 0.009)
	P.treads(func(i: int, at: Vector3, _t: float) -> void:
		k.board(at - Vector3(0, 0.02, 0), Vector3(0.80, 0.040, 0.24), Basis(), Color(0.30, 0.36, 0.58).darkened(0.06 * (i % 2)), S.PAINT, 0.008)
		var moon := PackedVector2Array()
		var full := -1.0 + 2.0 * i / 8.0   # (the edge of its light: -1 none, 1 all of it)
		for q in 11:
			moon.append(Vector2.from_angle(PI * 0.5 - PI * q / 10.0) * 0.078)
		for q in range(9, 0, -1):
			var v := Vector2.from_angle(PI * 0.5 - PI * q / 10.0) * 0.078
			moon.append(Vector2(-v.x * full, v.y))
		k.plate(P.disc(18, 0.084), 0.004, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0.0015, 0.0)), NIGHT, S.GLOSS)
		if i > 0:
			k.plate(moon, 0.004, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0.0060, 0.0)), Pen.a(Color(1.0, 0.94, 0.74), 0.55), S.GLOW))
	for h: Array in P.handrails():
		k.lathe(h[0], [[0.036, 0.0], [0.036, 0.06], [0.026, 0.10], [0.024, 1.04], [0.036, 1.08], [0.036, 1.12], [0.0, 1.13]], 8, NIGHT, S.PAINT)
		k.plate(P.star(5, 0.070, 0.42), 0.018, Transform3D(Basis(), (h[0] as Vector3) + Vector3(0, 1.185, 0)), GOLD, S.METAL)
		k.tube(h[1], 0.019, 8, silver, S.METAL)
	# the railing: stars and crescents by turns between two rails
	for r: Array in P.rails():
		var a: Vector3 = r[0] + Vector3.UP * P.RAIL
		var b: Vector3 = r[1] + Vector3.UP * P.RAIL
		k.board((a + b) * 0.5, Vector3(a.distance_to(b) - 0.08, 0.045, 0.085), Pen.basis_x(b - a), NIGHT, S.PAINT, 0.009)
		k.board((a + b) * 0.5 - Vector3.UP * 0.73, Vector3(a.distance_to(b) - 0.08, 0.045, 0.060), Pen.basis_x(b - a), NIGHT, S.PAINT, 0.008)
	P.pickets(0.115, func(at: Vector3, al: Vector3, ri: int, i: int) -> void:
		if i % 3 != 2:
			k.tube([at - Vector3.UP * 0.72, at - Vector3.UP * 0.01], 0.0105, 6, silver, S.METAL, 0)
		else:
			k.tube([at - Vector3.UP * 0.72, at - Vector3.UP * 0.01], 0.0060, 5, silver, S.METAL, 0)
			var b := Basis(al, Vector3.UP, al.cross(Vector3.UP))
			var what: int = (i / 3 + ri) % 3
			k.plate(P.star(5, 0.092, 0.42) if what != 1 else P.crescent(0.088, 0.5), 0.022, Transform3D(b, at - Vector3.UP * (0.36 + 0.11 * sin(i * 1.3))), GOLD, S.METAL))
	k.lathe(Vector3(P.GAP, P.DECK, P.Z1 - 0.12), [[0.05, 0.0], [0.042, 0.05], [0.040, 0.84], [0.0, 0.85]], 8, NIGHT, S.PAINT)
	k.plate(P.star(5, 0.075, 0.42), 0.018, Transform3D(Basis(), Vector3(P.GAP, P.DECK + 0.905, P.Z1 - 0.12)), GOLD, S.METAL)
	# walls of glass: a night sky leaded together out of small panes, each lit a little from within; a wainscot under it
	var ws := P.walls()
	for wi in 4:
		var w: Array = ws[wi]
		for r: Array in Pen.cut(-w[3], w[3], P.DECK, P.DECK + 0.40, w[4]):
			k.board(P.on_wall(w, (r[0] + r[1]) * 0.5, P.DECK + 0.20), Vector3(r[1] - r[0], 0.046, 0.40), P.level(w), NIGHT, S.PAINT, 0.004)
		var nu := roundi(w[3] * 2.0 / 0.192)
		var y0 := P.DECK + 0.40
		var ny := 6
		for i in nu:
			for j in ny:
				var u0: float = -w[3] + w[3] * 2.0 * i / nu
				var u1: float = -w[3] + w[3] * 2.0 * (i + 1) / nu
				var v0 := lerpf(y0, P.EAVE, j / float(ny))
				var v1 := lerpf(y0, P.EAVE, (j + 1) / float(ny))
				for r: Array in Pen.cut(u0, u1, v0, v1, w[4]):
					if r[1] - r[0] < 0.03 or r[3] - r[2] < 0.03:
						continue
					var c := P.on_wall(w, (r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5)
					var hu: float = (r[1] - r[0]) * 0.5 - 0.004
					var hv: float = (r[3] - r[2]) * 0.5 - 0.004
					var lean := 1.0 if (i + j) % 2 else -1.0
					var bs := Transform3D(Basis(w[1], Vector3.UP, (w[1] as Vector3).cross(Vector3.UP)), c)
					for h in 2:   # (each pane cut in two, corner to corner)
						var tri := PackedVector2Array([Vector2(-hu, -hv * lean), Vector2(hu, hv * lean), Vector2(hu if h else -hu, -hv * lean if h else hv * lean)])
						k.plate(tri, 0.022, bs, _sky_glass(wi, (r[0] + r[1]) * 0.5 + (0.03 if h else -0.03), (r[2] + r[3]) * 0.5 - P.DECK, i * 7 + j * 3 + h), S.GLOW)
						if h == 0:
							for sg: float in [-1.0, 1.0]:
								k.tube([bs * Vector3(-hu, -hv * lean, sg * 0.011), bs * Vector3(hu, hv * lean, sg * 0.011)], 0.0055, 4, GOLD, S.METAL, 0)
		for i in range(1, nu):   # (the lead between them)
			var u: float = -w[3] + w[3] * 2.0 * i / nu
			for r: Array in Pen.cut(u - 0.008, u + 0.008, y0, P.EAVE, w[4]):
				if r[1] - r[0] > 0.014:
					k.board(P.on_wall(w, u, (r[2] + r[3]) * 0.5), Vector3(r[3] - r[2], 0.036, 0.013), P.upright(w), GOLD, S.METAL, 0.003)
		for j in range(0, ny + 1):
			var y := lerpf(y0, P.EAVE, j / float(ny))
			for s: Array in Pen._spans(-w[3], w[3], y - (0.004 if j == ny else 0.0), w[4]):
				k.board(P.on_wall(w, (s[0] + s[1]) * 0.5, y), Vector3(s[1] - s[0], 0.056 if j in [0, ny] else 0.030, (0.042 if absf(w[2].x) > 0.5 else 0.046) if j == ny else 0.030 if j == 0 else 0.013), P.level(w), GOLD, S.METAL, 0.003)
	P.corners(k, NIGHT, S.PAINT, 0.11)
	P.frames(k, NIGHT.lightened(0.05), S.PAINT, 0.08, 0.10)
	# the moon in the back wall, asleep, seen from both sides
	var moon := PackedVector2Array()
	for q in 23:
		moon.append(Vector2.from_angle(lerpf(0.85, TAU - 0.45, q / 22.0)) * 0.37)
	var from := moon[22] - Vector2(0.17, 0.07)
	var to := moon[0] - Vector2(0.17, 0.07)
	for q in range(1, 14):   # (its hollow side: round a circle a little to the right, from horn to horn)
		var a := lerpf(from.angle() + TAU if from.angle() < 0.0 else from.angle(), to.angle(), q / 14.0)
		moon.append(Vector2(0.17, 0.07) + Vector2.from_angle(a) * lerpf(from.length(), to.length(), q / 14.0))
	var mx := P.facing(P.walls()[1], -0.12, P.DECK + 1.02, 0.0)
	k.plate(moon, 0.050, mx, Color(1.0, 0.95, 0.78, 0.55), S.GLOW)
	for sg: float in [-1.0, 1.0]:
		for run: Array in [Array(moon.slice(0, 23)), Array(moon.slice(22)) + [moon[0]]]:   # (gold round it, in two runs: horn to horn is too sharp a turn)
			k.tube(run.map(func(v: Vector2) -> Vector3: return mx * Vector3(v.x, v.y, sg * 0.025)), 0.011, 5, GOLD, S.METAL)
		k.tube(range(7).map(func(q: int) -> Vector3: return mx * Vector3(-0.235 + 0.018 * q, 0.075 - 0.030 * sin(PI * q / 6.0), sg * 0.027)), 0.007, 5, NIGHT, S.GLOSS)
		k.tube(range(6).map(func(q: int) -> Vector3: return mx * Vector3(-0.190 + 0.016 * q, -0.105 - 0.016 * sin(PI * q / 5.0), sg * 0.027)), 0.006, 5, NIGHT, S.GLOSS)
	for sg: float in [-1.0, 1.0]:   # stars up the door's posts
		for q in 4:
			k.plate(P.star(5, 0.030, 0.42, q * 0.5), 0.008, Transform3D(Basis(), Vector3(sg * 0.455, P.DECK + 0.22 + 0.33 * q, P.WZ1 + 0.054)), GOLD, S.METAL)
	# the roof: a tall pointed hat of night, eight-sided, silver along its edges, stars all over it, a big one at the tip
	var o8 := func(rx: float, rz: float, y: float) -> Array:
		var out := []
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			out.append(Vector3(cos(a) * rx / cos(PI / 8.0), y, P.WM + sin(a) * rz / cos(PI / 8.0)))
		return out
	var rings := [o8.call(P.WX + 0.30, 1.16, P.EAVE + 0.01), o8.call(P.WX - 0.10, 0.80, P.EAVE + 0.26), o8.call(0.50, 0.44, P.EAVE + 0.74), o8.call(0.17, 0.16, P.EAVE + 1.12), o8.call(0.028, 0.028, P.EAVE + 1.36)]
	for q in rings.size() - 1:
		for i in 8:
			var a: Vector3 = rings[q][i]
			var b: Vector3 = rings[q][(i + 1) % 8]
			var c: Vector3 = rings[q + 1][(i + 1) % 8]
			var d: Vector3 = rings[q + 1][i]
			var mid := (a + b) * 0.5 - Vector3(0, P.EAVE, P.WM)
			var col := NIGHT.lerp(Color(0.24, 0.20, 0.48), q / 3.0).darkened(0.06 * (i % 2))
			k.sheet(2, 2, func(ii: int, jj: int) -> Array:
				return [a.lerp(b, jj / 2.0).lerp(d.lerp(c, jj / 2.0), ii / 2.0), Pen.a(col, 1.0), Vector2(jj * 0.3 + q, ii * 0.3 + i)], mid + Vector3.UP * 0.4, S.PAINT)
			if q < 3:   # (stars, laid flat on it)
				var nn := (b - a).cross(d - a).normalized()
				if nn.dot(mid + Vector3.UP * 0.4) < 0.0:
					nn = -nn
				var al := (b - a).normalized()
				var bb := Basis(al, nn.cross(al), nn)
				for e: Array in [[0.30, 0.45, 0.050], [0.68, 0.62, 0.032], [0.55, 0.22, 0.022]] if q < 2 else [[0.5, 0.35, 0.026]]:
					var at := a.lerp(b, fposmod(e[0] + 0.31 * i, 0.62) + 0.19).lerp(d.lerp(c, 0.5), fposmod(e[1] + 0.17 * i, 0.55) + 0.18)
					k.plate(P.star(5, e[2], 0.42, i * 0.7), 0.010, Transform3D(bb, at + nn * 0.003), Pen.a(Color(1.0, 0.88, 0.50), 0.35), S.GLOW)
	for i in 8:
		k.tube(rings.map(func(r: Array) -> Vector3: return r[i]), 0.017, 6, silver, S.METAL, 3)
	k.tube(rings[0], 0.030, 7, GOLD, S.METAL, 0, true)
	var under := PackedVector2Array()
	for v: Vector3 in rings[0]:
		under.append(Vector2(v.x, -(v.z - P.WM)))
	k.plate(under, 0.05, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, P.EAVE + 0.012, P.WM)), NIGHT.lightened(0.05), S.PAINT)
	P.stacked(k, [o8.call(P.WX + 0.32, 1.18, P.EAVE - 0.01), o8.call(P.WX + 0.30, 1.16, P.EAVE + 0.03), rings[1], rings[2], rings[3], rings[4]])
	var tip := Vector3(0, P.EAVE + 1.36, P.WM)
	k.tube([tip - Vector3(0, 0.02, 0), tip + Vector3(0, 0.12, 0)], 0.016, 7, silver, S.METAL)
	for q in 2:
		k.plate(P.star(8, 0.145, 0.40), 0.026, Transform3D(Basis(Vector3.UP, PI * 0.5 * q), tip + Vector3(0, 0.22, 0)), Pen.a(Color(1.0, 0.86, 0.44), 0.6), S.GLOW)
	# a brass telescope on the corner of the railing, looking up
	var m := Vector3(P.HX - 0.12, P.RAIL + 0.02, -0.42)
	k.lathe(m, [[0.045, 0.0], [0.045, 0.015], [0.016, 0.03], [0.016, 0.15], [0.028, 0.17], [0.0, 0.19]], 10, GOLD.darkened(0.1), S.METAL)
	var d := Vector3(0.52, 0.62, 0.40).normalized()
	var e := m + Vector3(0, 0.19, 0)
	for t: Array in [[-0.30, -0.02, 0.030], [-0.04, 0.22, 0.038], [0.20, 0.44, 0.047]]:
		k.tube([e + d * t[0], e + d * t[1]], t[2], 14, GOLD, S.METAL)
		k.tube([e + d * (float(t[1]) - 0.03), e + d * (float(t[1]) + 0.004)], float(t[2]) + 0.005, 14, GOLD.darkened(0.2), S.METAL)
	k.tube([e + d * 0.4395, e + d * 0.4480], 0.040, 14, Pen.a(Color(0.62, 0.80, 1.0), 0.3), S.GLOW)
	k.tube([e - d * 0.34, e - d * 0.30], 0.022, 10, Color(0.12, 0.10, 0.12), S.GLOSS)


# What a pane is colored: night, paler toward the ground; on the back wall a moon, beside the windows and the door stars burst.
static func _sky_glass(wall: int, u: float, y: float, seed: int) -> Color:
	var t := clampf((y - 0.4) / 1.22, 0.0, 1.0)
	var c := Color(0.36, 0.52, 0.86).lerp(Color(0.16, 0.18, 0.50), t).lerp(Color(0.45, 0.30, 0.70), 0.55 * Pen.h(seed, 21))
	var glow := 0.20
	var stars := [[[-0.78, 1.28, 0.20], [0.80, 0.82, 0.17]], [[-0.62, 1.20, 0.16], [0.86, 0.72, 0.15]], [[-0.62, 1.36, 0.13], [0.62, 0.55, 0.14]], [[0.62, 1.36, 0.13], [-0.62, 0.55, 0.14]]]
	for s: Array in stars[wall]:
		var d := Vector2(u - s[0], y - s[1]).length()
		if d < s[2]:
			c = Color(1.0, 0.80, 0.34).lerp(Color(1.0, 0.95, 0.72), Pen.h(seed, 5))
			glow = 0.55
	return Color(c.r, c.g, c.b, glow)
