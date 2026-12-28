# Three hellish tree houses (tree_house_looks.gd): a nest woven round a rib cage, a forge of riveted iron, a lair of char and thorns.
extends RefCounted

const P = preload("res://scripts/tree_house_looks_parts.gd")
const Pen = preload("res://scripts/yard_sale_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

const BONE := Color(0.89, 0.84, 0.70)
const DUSK := Color(0.30, 0.22, 0.17)
const IRON := Color(0.30, 0.29, 0.31)
const RUST := Color(0.50, 0.29, 0.18)
const EMBER := Color(1.0, 0.42, 0.10)
const PITCH := Color(0.17, 0.145, 0.15)
const PLUM := Color(0.25, 0.14, 0.24)


static func draw(k: Pen, look: int) -> void:
	match look:
		0: _nest(k)
		1: _forge(k)
		2: _thorns(k)


# ---------------------------------------------------------------- the bone nest

# A long bone from a to b: a shaft that waists, two knuckles at each end.
static func _bone(k: Pen, a: Vector3, b: Vector3, r: float, col := BONE, knuckle := 1.55) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.8 else Vector3.RIGHT).normalized()
	var pts := []
	var rs := []
	for i in 6:
		var t := i / 5.0
		pts.append(a.lerp(b, t) + s * r * 0.25 * sin(t * PI))
		rs.append(r * (0.72 + 0.50 * pow(absf(t * 2.0 - 1.0), 2.4)))
	k.tube(pts, rs, 8, col, S.GLOSS)
	for e: Array in [[a, -d], [b, d]]:
		for sg: float in [-1.0, 1.0]:
			k.egg((e[0] as Vector3) + s * sg * r * 0.72 + (e[1] as Vector3) * r * 0.15, Vector3.ONE * r * knuckle * 0.74, 5, 7, col.lightened(0.04), S.GLOSS)


static func _nest(k: Pen) -> void:
	P.solids(k)
	var ps := P.posts()
	for i in 4:   # a post is two thigh bones, bound with cord where they meet and under the deck
		var p: Vector3 = ps[i]
		_bone(k, p + Vector3(0, 0.07, 0), p + Vector3(0, 1.20, 0), 0.085, BONE.darkened(0.05 * i), 1.45)
		_bone(k, p + Vector3(0, 1.30, 0), p + Vector3(0, 2.36, 0), 0.085, BONE.darkened(0.05 * (3 - i)), 1.45)
		k.tube([p + Vector3(0, 1.14, 0), p + Vector3(0, 1.35, 0)], 0.076, 9, Color(0.30, 0.13, 0.10), S.ROUGH)   # (what the cord is wound round)
		k.wound(p, 0.082, 1.15, 6, 0.016, 10, Color(0.42, 0.18, 0.13))
		_bone(k, p + Vector3(0, P.DECK, 0), p + Vector3(0, P.DECK + 0.90, 0), 0.055, BONE.darkened(0.03))
	P.beams(k, DUSK, S.WOOD)
	P.deck(k, 16, func(i: int) -> Color: return DUSK.lightened(0.10 * Pen.h(i, 3)), S.WOOD, DUSK.lightened(0.12), 0.09)
	# twigs, stuffed under the rim as a bird would
	for i in 132:
		var side := i % 4
		var t := Pen.h(i, 51)
		var c := Vector3.ZERO
		var al := Vector3.BACK
		match side:
			0: c = Vector3(-P.HX - 0.02, 0, lerpf(P.Z0, P.Z1, t))
			1: c = Vector3(P.HX + 0.02, 0, lerpf(P.Z0, P.Z1, t))
			2: c = Vector3(lerpf(-P.HX, P.HX, t), 0, P.Z0 - 0.02)
			3: c = Vector3(lerpf(-0.02, P.HX, t), 0, P.Z1 + 0.02)
		if side > 1:
			al = Vector3.RIGHT
		var out := al.cross(Vector3.UP) * (1.0 if side in [1, 3] else -1.0)
		if out.dot(c - Vector3(0, 0, P.WM)) < 0.0:
			out = -out
		c.y = 2.335 - 0.19 * Pen.h(i, 52)
		var long := 0.22 + 0.24 * Pen.h(i, 53)
		var d := (al + Vector3.UP * (Pen.h(i, 54) - 0.5) * 0.55 + out * (Pen.h(i, 55) - 0.5) * 0.30).normalized()
		if side == 3 and c.x - long * 0.5 < -0.40:
			c.x = -0.40 + long * 0.5
		var o := out * 0.055 * Pen.h(i, 56)
		k.tube([c + o - d * long * 0.5, c + o + out * 0.02 + Vector3.UP * 0.012, c + o + d * long * 0.5], [0.006, 0.0125, 0.0045], 5, DUSK.lerp(Color(0.52, 0.38, 0.25), Pen.h(i, 57)), S.WOOD, 0)
	# the stair: rungs of round wood in threes, between two crooked poles
	for s: Array in P.strings():
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var pts := []
		for i in 9:
			pts.append(a.lerp(b, i / 8.0) - Vector3(0, 0.02, 0) + Vector3(0.012 * sin(i * 2.1), 0.012 * cos(i * 1.7), 0))
		k.tube(pts, 0.048, 9, DUSK.lightened(0.05), S.WOOD)
	P.treads(func(i: int, at: Vector3, _t: float) -> void:
		for q in 3:
			var z := at.z - 0.078 + 0.078 * q
			k.tube([Vector3(at.x - 0.47, at.y - 0.036, z), Vector3(at.x, at.y - 0.040, z + 0.008 * (Pen.h(i, q) - 0.5)), Vector3(at.x + 0.47, at.y - 0.036, z)], 0.036, 8, DUSK.lerp(Color(0.52, 0.38, 0.25), Pen.h(i, q + 4)), S.WOOD)
		for sg: float in [-1.0, 1.0]:
			k.board(at + Vector3(sg * 0.365, 0.0025, 0), Vector3(0.022, 0.009, 0.235), Basis(), Color(0.42, 0.18, 0.13), S.ROUGH, 0.003))
	for h: Array in P.handrails():
		var c: Vector3 = h[0]
		_bone(k, c + Vector3(0, 0.03, 0), c + Vector3(0, 1.10, 0), 0.040)
		k.tube(h[1], 0.019, 7, Color(0.42, 0.18, 0.13), S.ROPE)
	# the railing: long bones on top, ribs for pickets, their points curling out
	for r: Array in P.rails():
		var a: Vector3 = r[0] + Vector3.UP * P.RAIL
		var b: Vector3 = r[1] + Vector3.UP * P.RAIL
		var d := (b - a).normalized()
		var n := maxi(roundi(a.distance_to(b) / 0.95), 1)
		for i in n:
			_bone(k, a.lerp(b, float(i) / n) + d * 0.06, a.lerp(b, float(i + 1) / n) - d * 0.06, 0.036, BONE.darkened(0.06 * Pen.h(i, 8)))
		k.tube([a - Vector3.UP * 0.70, b - Vector3.UP * 0.70], 0.022, 7, DUSK, S.WOOD)
	P.pickets(0.155, func(at: Vector3, al: Vector3, ri: int, i: int) -> void:
		var out := al.cross(Vector3.UP)
		if out.dot(at - Vector3(0, at.y, P.WM)) < 0.0:
			out = -out
		var tall := 0.10 + 0.07 * Pen.h(i, ri + 3)
		var pts := [at - Vector3.UP * 0.775, at - Vector3.UP * 0.45 + out * 0.036, at - Vector3.UP * 0.10 + out * 0.040, at + Vector3.UP * tall * 0.5 + out * 0.055, at + Vector3.UP * tall + out * 0.105]
		k.tube(pts, [0.021, 0.020, 0.017, 0.012, 0.002], 6, BONE.darkened(0.10 * Pen.h(i, 9)), S.GLOSS, 1))
	_bone(k, Vector3(P.GAP, P.DECK, P.Z1 - 0.12), Vector3(P.GAP, P.DECK + 0.86, P.Z1 - 0.12), 0.045)
	# walls of wattle: withies woven in and out of stakes
	for wi in 4:
		var w: Array = P.walls()[wi]
		var stakes := roundi(w[3] * 2.0 / 0.165)
		for i in range(1, stakes):
			var u: float = -w[3] + w[3] * 2.0 * i / stakes
			for r: Array in Pen.cut(u - 0.02, u + 0.02, P.DECK, P.EAVE, w[4]):
				if r[1] - r[0] > 0.03:
					k.tube([P.on_wall(w, u, r[2]), P.on_wall(w, u, r[3])], 0.017, 6, DUSK.darkened(0.2), S.WOOD)
		var n := 18
		for j in n:
			var y := lerpf(P.DECK, P.EAVE, (j + 0.5) / n)
			for s: Array in Pen._spans(-w[3], w[3], y, w[4]):
				var pts := [P.on_wall(w, s[0], y)]
				for i in range(1, stakes):
					var u: float = -w[3] + w[3] * 2.0 * i / stakes
					if u > s[0] + 0.03 and u < s[1] - 0.03:
						pts.append(P.on_wall(w, u, y + 0.006 * (Pen.h(i, j) - 0.5), 0.019 * (1.0 if (i + j) % 2 else -1.0)))
				pts.append(P.on_wall(w, s[1], y))
				var flat := []
				flat.resize(pts.size())
				flat.fill(Vector2(0.0150, 0.0510))
				k.tube(pts, flat, 4, DUSK.lerp(Color(0.56, 0.40, 0.25), Pen.h(j, wi * 5 + 2) * 0.8), S.WOOD, 3, false, w[2])
	P.corners(k, DUSK.darkened(0.1), S.WOOD, 0.085)
	for w: Array in P.walls():   # its openings are framed in bone
		for h: Array in w[4]:
			for sg: float in [-1.0, 1.0]:
				var u: float = (h[1] if sg > 0.0 else h[0]) + sg * 0.045
				_bone(k, P.on_wall(w, u, h[2] + 0.03, 0.010), P.on_wall(w, u, h[3] + 0.02, 0.010), 0.040)
			_bone(k, P.on_wall(w, h[0] - 0.06, h[3] + 0.055, 0.014), P.on_wall(w, h[1] + 0.06, h[3] + 0.055, 0.014), 0.040)
			if h[2] > P.DECK + 0.1:
				_bone(k, P.on_wall(w, h[0] - 0.06, h[2] - 0.045, 0.014), P.on_wall(w, h[1] + 0.06, h[2] - 0.045, 0.014), 0.040)
	# the roof: a hide stretched over a rib cage, the backbone for its ridge
	var RX := 1.42
	var UP := 0.90
	var low := P.EAVE - 0.10
	var z0 := P.WZ0 - 0.20
	var z1 := P.WZ1 + 0.22
	var arc := func(a: float, z: float, more: float) -> Vector3:   # (a: 0 the ridge, 1 the eave)
		var t := a * PI * 0.5
		return Vector3(sin(t) * (RX + more), low + cos(t) * (UP + more), z)
	var hide := Color(0.46, 0.21, 0.15)
	for sx: float in [-1.0, 1.0]:
		for side: float in [1.0, -1.0]:
			k.sheet(9, 36, func(i: int, j: int) -> Array:
				var z := lerpf(z0, z1, j / 36.0)
				var sag := -0.030 * absf(sin(PI * 6.0 * j / 36.0)) * sin(PI * minf(i / 9.0, 0.93))
				var a := i / 9.0 * (1.0 - 0.045 * absf(sin(PI * 6.0 * j / 36.0)))
				var p: Vector3 = arc.call(a, z, sag + 0.005 * side)
				p.x *= sx
				var spot := smoothstep(0.55, 0.75, Pen.h(i / 3 * 7 + j / 5, 60))
				return [p, Pen.a(hide.lerp(Color(0.62, 0.36, 0.23), spot * 0.7).darkened(0.12 * Pen.h(i, j)), 1.0), Vector2(z, a * 1.7)], Vector3(sx * side, 0.8 * side, 0), S.ROUGH)
		for q in 5:   # its solid, in five strips
			var b0 := q / 5.0
			var b1 := (q + 1) / 5.0
			var pts := []
			for z: float in [z0, z1]:
				for e: Array in [[b0, 0.02], [b1, 0.02], [b0, -0.05], [b1, -0.05]]:
					var p: Vector3 = arc.call(e[0], z, e[1])
					pts.append(Vector3(p.x * sx, p.y, p.z))
			k.hull(pts)
		for j in 7:   # ribs, their ends curling up past the eave
			var z := lerpf(z0, z1, j / 6.0)
			var pts := []
			var rs := []
			for i in 11:
				var p: Vector3 = arc.call(i / 10.0, z, 0.020)
				pts.append(Vector3(p.x * sx, p.y, p.z))
				rs.append(lerpf(0.040, 0.030, i / 10.0))
			pts.append(Vector3(sx * (RX + 0.05), low - 0.10, z))
			rs.append(0.024)
			pts.append(Vector3(sx * (RX + 0.13), low - 0.17, z + 0.01))
			rs.append(0.015)
			pts.append(Vector3(sx * (RX + 0.225), low - 0.16, z + 0.02))
			rs.append(0.002)
			k.tube(pts, rs, 7, BONE.darkened(0.07 * Pen.h(j, 12)), S.GLOSS, 0)
	for j in 17:   # the backbone
		var z := lerpf(z0 - 0.05, z1 + 0.05, j / 16.0)
		var y := low + UP + 0.045
		k.egg(Vector3(0, y, z), Vector3(0.080, 0.062, 0.055), 6, 9, BONE.darkened(0.05 * (j % 2)), S.GLOSS)
		P.thorn(k, Vector3(0, y + 0.03, z), Vector3(0, 0.95, -0.30).normalized(), 0.17 + 0.05 * sin(PI * j / 16.0), 0.030, BONE, S.GLOSS, 5, 0.0)
	for e: Array in [[P.WZ0, -1.0], [P.WZ1, 1.0]]:   # both ends boarded up with old wood under the arch
		var o := PackedVector2Array([Vector2(-P.WX - 0.10, P.EAVE - 0.02)])
		var hu := []
		for i in 13:
			var p: Vector3 = arc.call(1.0 - i / 6.0 if i <= 6 else i / 6.0 - 1.0, 0.0, -0.045)
			var q := Vector2(p.x * (-1.0 if i < 6 else 1.0), p.y)
			if q.y > P.EAVE + 0.02:
				o.append(q)
				hu.append_array([Vector3(q.x, q.y, float(e[0]) - 0.03), Vector3(q.x, q.y, float(e[0]) + 0.03)])
		o.append(Vector2(P.WX + 0.10, P.EAVE - 0.02))
		k.plate(o, 0.034, Transform3D(Basis(), Vector3(0, 0, e[0])), DUSK, S.WOOD)
		for sg: float in [-1.0, 1.0]:
			hu.append_array([Vector3(sg * P.WX, P.EAVE, float(e[0]) - 0.03), Vector3(sg * P.WX, P.EAVE, float(e[0]) + 0.03)])
		k.hull(hu)
	_skull(k, Vector3(0, P.EAVE + 0.30, P.WZ1 + 0.13))
	# something small and dry on strings at the corners
	for sg: float in [-1.0, 1.0]:
		var c := Vector3(sg * 1.30, P.EAVE - 0.13, P.WZ1 + 0.20)
		k.tube([c, c - Vector3(0, 0.44, 0)], 0.005, 5, Color(0.42, 0.18, 0.13), S.ROPE, 0)
		_bone(k, c + Vector3(-0.07, -0.16, 0), c + Vector3(0.07, -0.17, 0), 0.013)
		_bone(k, c + Vector3(-0.05, -0.27, 0.01), c + Vector3(0.05, -0.26, 0), 0.012)
		k.egg(c - Vector3(0, 0.45, 0), Vector3(0.030, 0.040, 0.030), 6, 8, BONE, S.GLOSS)


# A horned beast's skull looking out along +z.
static func _skull(k: Pen, c: Vector3) -> void:
	var b := BONE.lightened(0.05)
	k.egg(c, Vector3(0.185, 0.165, 0.150), 10, 14, b, S.GLOSS, Basis(), 0.03)
	k.egg(c + Vector3(0, -0.150, 0.055), Vector3(0.105, 0.165, 0.105), 9, 12, b, S.GLOSS, Basis(Vector3.RIGHT, -0.22), 0.03)
	for sg: float in [-1.0, 1.0]:
		k.egg(c + Vector3(sg * 0.125, -0.085, 0.060), Vector3(0.060, 0.050, 0.070), 6, 9, b.darkened(0.04), S.GLOSS)   # (cheek)
		k.egg(c + Vector3(sg * 0.080, 0.012, 0.112), Vector3(0.052, 0.043, 0.040), 7, 10, Color(0.07, 0.04, 0.04), S.ROUGH, Basis(Vector3.BACK, sg * 0.35))
		k.egg(c + Vector3(sg * 0.078, 0.006, 0.146), Vector3(0.017, 0.015, 0.010), 5, 7, Pen.a(EMBER, 1.0), S.GLOW)
		k.tube([c + Vector3(sg * 0.012, 0.030, 0.150), c + Vector3(sg * 0.080, 0.072, 0.142), c + Vector3(sg * 0.160, 0.055, 0.085)], [0.020, 0.026, 0.014], 7, b, S.GLOSS)
		k.egg(c + Vector3(sg * 0.030, -0.215, 0.165), Vector3(0.014, 0.026, 0.012), 5, 7, Color(0.07, 0.04, 0.04), S.ROUGH, Basis(Vector3.BACK, -sg * 0.3))
		var pts := []
		var rs := []
		for i in 9:
			var t := i / 8.0
			pts.append(c + Vector3(sg * (0.14 + 0.40 * sin(t * 2.2)), 0.09 + 0.10 * t + 0.40 * t * t, -0.02 + 0.13 * sin(t * PI)))
			rs.append(0.056 * (1.0 - 0.96 * pow(t, 1.3)))
		var cs := []
		for i in 9:
			cs.append(Color(0.34, 0.24, 0.19).lerp(Color(0.10, 0.07, 0.07), i / 8.0))
		k.tube(pts, rs, 9, cs, S.GLOSS)
		k.ring(pts[1], Pen.basis_y((pts[2] as Vector3) - pts[0]), 0.050, 0.009, 12, 5, Color(0.42, 0.18, 0.13), S.ROPE)
	for i in 6:
		k.tube([c + Vector3((i - 2.5) * 0.028, -0.275, 0.135 - 0.012 * absf(i - 2.5)), c + Vector3((i - 2.5) * 0.030, -0.335, 0.140 - 0.012 * absf(i - 2.5))], [0.012, 0.002], 5, BONE.lightened(0.15), S.GLOSS, 1)


# ---------------------------------------------------------------- the forge

static func _forge(k: Pen) -> void:
	P.solids(k)
	# posts: girders, riveted, with a brazier of coals on each front one
	var ps := P.posts()
	for i in 4:
		var p: Vector3 = ps[i]
		k.board(p + Vector3(0, 0.015, 0), Vector3(0.30, 0.03, 0.30), Basis(), IRON.darkened(0.15), S.METAL, 0.006)
		for sg: float in [-1.0, 1.0]:
			k.board(p + Vector3(0, 1.20, sg * 0.072), Vector3(2.32, 0.018, 0.150), Basis(Vector3.UP, Vector3.BACK, Vector3.UP.cross(Vector3.BACK)), IRON.lerp(RUST, 0.25 * Pen.h(i, 3)), S.METAL, 0.004)
			for q in 6:
				for sx: float in [-1.0, 1.0]:
					P.rivet(k, p + Vector3(sx * 0.050, 0.22 + 0.37 * q, sg * 0.080), Vector3(0, 0, sg), 0.014, IRON.lightened(0.10), S.METAL, 5)
			for sx: float in [-1.0, 1.0]:
				P.rivet(k, p + Vector3(sx * 0.12, 0.029, sg * 0.12), Vector3.UP, 0.020, IRON.lightened(0.1))
		k.board(p + Vector3(0, 1.20, 0), Vector3(2.32, 0.018, 0.140), Basis(Vector3.UP, Vector3.RIGHT, Vector3.UP.cross(Vector3.RIGHT)), IRON.darkened(0.1), S.METAL, 0.004)
		k.lathe(p + Vector3(0, P.DECK, 0), [[0.075, 0.0], [0.075, 0.03], [0.045, 0.04], [0.045, 0.80], [0.060, 0.82], [0.060, 0.87], [0.0, 0.88]], 12, IRON, S.METAL)
		if i < 2:
			k.lathe(p + Vector3(0, P.DECK + 0.87, 0), [[0.034, 0.0], [0.050, 0.03], [0.0, 0.075]], 6, IRON.lightened(0.05), S.METAL)
		else:
			var c := p + Vector3(0, P.DECK + 0.87, 0)
			k.lathe(c, [[0.040, 0.0], [0.075, 0.04], [0.115, 0.105], [0.128, 0.112], [0.112, 0.115], [0.085, 0.075], [0.0, 0.065]], 12, IRON.darkened(0.1), S.METAL)
			for q in 8:
				var a := TAU * q / 8.0
				var rr := 0.062 if q % 2 else 0.030
				k.egg(c + Vector3(cos(a) * rr, 0.098 + 0.022 * Pen.h(q, i), sin(a) * rr), Vector3(0.034, 0.026, 0.030), 5, 7, Pen.a(EMBER, 0.95) if q % 3 else Color(0.12, 0.10, 0.10), S.GLOW if q % 3 else S.ROUGH, Basis(Vector3.UP, a), 0.10)
	for sx: float in [-1.0, 1.0]:
		k.board(Vector3(sx * (P.HX - 0.12), P.DECK - 0.115, (P.Z0 + P.Z1) * 0.5), Vector3(P.Z1 - P.Z0 + 0.06, 0.14, 0.06), P.ALONG_Z, IRON.darkened(0.05), S.METAL, 0.006)
		for e: Array in [[P.Z0 + 0.12, 1.0], [P.Z1 - 0.12, -1.0]]:   # (gussets)
			k.plate(PackedVector2Array([Vector2(0.06, 0), Vector2(0.44, 0), Vector2(0.06, -0.44)]), 0.028, Transform3D(Basis(Vector3(0, 0, e[1]), Vector3.UP, Vector3(0, 0, e[1]).cross(Vector3.UP)), Vector3(sx * (P.HX - 0.12), P.DECK - 0.18, e[0])), RUST, S.METAL)
			for q in 3:
				for sg: float in [-1.0, 1.0]:
					P.rivet(k, Vector3(sx * (P.HX - 0.12) + sg * 0.013, P.DECK - 0.225, float(e[0]) + float(e[1]) * (0.13 + 0.11 * q)), Vector3(sg, 0, 0), 0.013, IRON.lightened(0.1), S.METAL, 5)
	P.deck(k, 8, func(i: int) -> Color: return IRON.lerp(RUST, 0.45 * Pen.h(i, 3)), S.METAL)
	for i in 8:
		var z := P.Z0 + (P.Z1 - P.Z0) * (i + 0.5) / 8.0
		for q in 7:   # (ridges, so that nobody slips)
			k.board(Vector3(-1.44 + 0.48 * q, P.DECK + 0.001, z), Vector3(0.19, 0.008, 0.020), Basis(Vector3.UP, 0.7 if (q + i) % 2 else -0.7), IRON.lightened(0.10), S.METAL, 0.003)
	# the stair: gratings between two channels
	for s: Array in P.strings():
		k.board((s[0] + s[1]) * 0.5, Vector3((s[0] as Vector3).distance_to(s[1]), 0.17, 0.030), Pen.basis_x(s[1] - s[0]), IRON, S.METAL, 0.005)
	P.treads(func(i: int, at: Vector3, _t: float) -> void:
		for q in 6:
			k.board(at + Vector3(0, -0.020, -0.105 + 0.042 * q), Vector3(0.82, 0.040, 0.013), Basis(), IRON.lerp(RUST, 0.5 * Pen.h(i, q)), S.METAL, 0.003)
		for q in 5:
			k.board(at + Vector3(-0.32 + 0.16 * q, -0.024, 0), Vector3(0.012, 0.030, 0.225), Basis(), IRON.darkened(0.1), S.METAL, 0.003)
		k.board(at + Vector3(0, -0.020, 0.122), Vector3(0.82, 0.044, 0.010), Basis(), Color(0.82, 0.55, 0.12), S.PAINT, 0.003))
	for h: Array in P.handrails():
		k.lathe(h[0], [[0.055, 0.0], [0.055, 0.015], [0.026, 0.02], [0.026, 1.10], [0.036, 1.11], [0.036, 1.14], [0.0, 1.15]], 10, IRON, S.METAL)
		k.tube(h[1], 0.021, 8, RUST, S.METAL)
	# the railing: pipes, bars and tongues of flame cut out of plate; a chain looped along the front
	for ri in 3:
		var r: Array = P.rails()[ri]
		var a: Vector3 = r[0] + Vector3.UP * P.RAIL
		var b: Vector3 = r[1] + Vector3.UP * P.RAIL
		k.tube([a, b], 0.030, 10, IRON, S.METAL, 0)
		k.tube([a - Vector3.UP * 0.70, b - Vector3.UP * 0.70], 0.022, 8, IRON, S.METAL, 0)
	var flame := PackedVector2Array([Vector2(-0.050, 0), Vector2(0.050, 0), Vector2(0.066, 0.12), Vector2(0.040, 0.24), Vector2(0.058, 0.38), Vector2(0.018, 0.30), Vector2(0.004, 0.52), Vector2(-0.034, 0.33), Vector2(-0.050, 0.40), Vector2(-0.066, 0.17)])
	P.pickets(0.112, func(at: Vector3, al: Vector3, ri: int, i: int) -> void:
		if i % 2:
			k.board(at - Vector3.UP * 0.35, Vector3(0.68, 0.018, 0.018), Basis(Vector3.UP, al.cross(Vector3.UP), Vector3.UP.cross(al.cross(Vector3.UP))), IRON.darkened(0.08), S.METAL, 0.003)
		else:
			var f := PackedVector2Array()
			for q: Vector2 in flame:
				f.append(Vector2(q.x * (1.0 if (i / 2 + ri) % 2 else -1.0), q.y * (0.88 + 0.24 * Pen.h(i, ri))))
			k.plate(f, 0.012, Transform3D(Basis(al, Vector3.UP, al.cross(Vector3.UP)), at - Vector3.UP * 0.685), Color(0.62, 0.24, 0.10).lerp(Color(0.80, 0.42, 0.14), Pen.h(i, 6)), S.METAL))
	k.lathe(Vector3(P.GAP, P.DECK, P.Z1 - 0.12), [[0.060, 0.0], [0.060, 0.02], [0.036, 0.03], [0.036, 0.82], [0.050, 0.83], [0.050, 0.87], [0.0, 0.88]], 10, IRON, S.METAL)
	var f0 := Vector3(P.GAP + 0.06, P.RAIL - 0.03, P.Z1 - 0.075)
	var f1 := Vector3(P.HX - 0.20, P.RAIL - 0.03, P.Z1 - 0.075)
	for loop in 2:
		var p0 := f0.lerp(f1, loop * 0.5)
		var p1 := f0.lerp(f1, loop * 0.5 + 0.5)
		for q in 13:
			var t := (q + 0.5) / 13.0
			var c := p0.lerp(p1, t) - Vector3.UP * (0.20 * sin(PI * t))
			var d := ((p1 - p0) - Vector3.UP * (0.20 * PI * cos(PI * t))).normalized()
			var pts := []
			var up := Vector3.BACK if q % 2 else d.cross(Vector3.BACK).normalized()
			for e in 10:
				pts.append(c + d * cos(TAU * e / 10.0) * 0.036 + up * sin(TAU * e / 10.0) * 0.020)
			k.tube(pts, 0.0068, 5, IRON.lightened(0.05), S.METAL, 0, true, d.cross(up))
	# walls: plates with a finger of light between them, as if the inside were all fire
	for wi in 4:
		var w: Array = P.walls()[wi]
		for r: Array in Pen.cut(-w[3] + 0.01, w[3] - 0.01, P.DECK + 0.014, P.EAVE - 0.014, w[4]):
			k.board(P.on_wall(w, (r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5), Vector3(r[1] - r[0], 0.010, r[3] - r[2]), P.level(w), Pen.a(EMBER.darkened(0.12), 0.75), S.GLOW, 0.001)
		var nu := 4 if wi < 2 else 3
		for i in nu:
			for j in 3:
				var u0: float = -w[3] + w[3] * 2.0 * i / nu
				var u1: float = -w[3] + w[3] * 2.0 * (i + 1) / nu
				var v0: float = [P.DECK, P.DECK + 0.60, P.DECK + 1.24][j]
				var v1: float = [P.DECK + 0.60, P.DECK + 1.24, P.EAVE][j]
				for r: Array in Pen.cut(u0, u1, v0, v1, w[4]):
					if r[1] - r[0] < 0.05 or r[3] - r[2] < 0.05:
						continue
					var hu: float = (r[1] - r[0]) * 0.5 - 0.007
					var hv: float = (r[3] - r[2]) * 0.5 - 0.007
					var c := P.on_wall(w, (r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5)
					k.board(c, Vector3(hu * 2.0, 0.052, hv * 2.0), P.level(w), IRON.lerp(RUST, 0.75 * Pen.h(i * 3 + j, wi + 60)).darkened(0.10 * Pen.h(j, i)), S.METAL, 0.007)
					var nx := maxi(roundi(hu * 2.0 / 0.17), 1)
					for sg: float in [-1.0, 1.0]:
						for q in nx + 1:
							P.rivet(k, c + (w[1] as Vector3) * lerpf(-hu + 0.032, hu - 0.032, float(q) / nx) + Vector3.UP * sg * (hv - 0.030) + (w[2] as Vector3) * 0.026, w[2], 0.0135, IRON.lightened(0.12), S.METAL, 5)
	P.corners(k, IRON.darkened(0.12), S.METAL, 0.10)
	P.frames(k, IRON.darkened(0.20), S.METAL, 0.070, 0.10)
	# by the door: two gears that fit each other, and what one takes to the fire
	var fw: Array = P.walls()[0]
	_gear(k, P.facing(fw, 0.80, P.DECK + 1.02, 0.060, 0.08), 0.215, 14, Color(0.60, 0.40, 0.18))
	_gear(k, P.facing(fw, 0.945, P.DECK + 0.64, 0.060, 0.02), 0.125, 8, IRON.lightened(0.06))
	k.tube([P.on_wall(fw, -0.98, P.DECK + 1.30, 0.06), P.on_wall(fw, -0.56, P.DECK + 1.30, 0.06)], 0.010, 6, IRON.lightened(0.1), S.METAL)
	var hx := -0.86
	k.tube([P.on_wall(fw, hx, P.DECK + 1.295, 0.066), P.on_wall(fw, hx, P.DECK + 0.74, 0.066)], 0.014, 7, Color(0.44, 0.30, 0.19), S.WOOD)
	k.board(P.on_wall(fw, hx, P.DECK + 0.73, 0.072), Vector3(0.17, 0.062, 0.062), P.level(fw), IRON.lightened(0.04), S.METAL, 0.010)
	for sg: float in [-1.0, 1.0]:   # (tongs)
		k.tube([P.on_wall(fw, -0.67 + sg * 0.012, P.DECK + 1.295, 0.068), P.on_wall(fw, -0.67 + sg * 0.030, P.DECK + 0.95, 0.068), P.on_wall(fw, -0.67 - sg * 0.004, P.DECK + 0.84, 0.068 + 0.004 * sg), P.on_wall(fw, -0.67 - sg * 0.045, P.DECK + 0.74, 0.068), P.on_wall(fw, -0.67 - sg * 0.010, P.DECK + 0.66, 0.068)], 0.0085, 6, IRON.lightened(0.02), S.METAL)
	# the roof: two saw teeth, each with a grate in its upright face where the fire looks out
	var over := P.WX + 0.20
	for t: Array in [[P.WZ1 + 0.20, P.WM - 0.02, 0.66], [P.WM - 0.02, P.WZ0 - 0.18, 0.80]]:
		var zf: float = t[0]
		var zb: float = t[1]
		var hi: float = P.EAVE + t[2]
		var foot := P.EAVE + 0.0
		var zi := zf + 0.026   # (solid to the face of its frame, and to where the sheets end)
		var zo := zb - 0.036
		k.hull([Vector3(-over, foot, zi), Vector3(over, foot, zi), Vector3(-over, foot, zo), Vector3(over, foot, zo), Vector3(-over, foot + 0.07, zo), Vector3(over, foot + 0.07, zo), Vector3(-over, hi, zi), Vector3(over, hi, zi)])
		k.board(Vector3(0, foot + 0.025, (zf + zb) * 0.5), Vector3(over * 2.0, 0.05, zf - zb - 0.012), Basis(), IRON.darkened(0.2), S.METAL, 0.005)
		for sx: float in [-1.0, 1.0]:
			k.plate(PackedVector2Array([Vector2(zb + 0.01, foot + 0.04), Vector2(zf - 0.01, foot + 0.04), Vector2(zf - 0.01, hi - 0.03), Vector2(zb + 0.01, foot + 0.055)]), 0.024, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(sx * (over - 0.02), 0, 0)), RUST.darkened(0.1), S.METAL)
			for q in 5:
				P.rivet(k, Vector3(sx * (over - 0.008), foot + 0.085, lerpf(zf - 0.10, zb + 0.24, q / 4.0)), Vector3(sx, 0, 0), 0.014, IRON.lightened(0.1), S.METAL, 5)
		var down := Vector3(0, foot + 0.055 - hi, zb - zf)
		for q in 5:   # the slope, in five sheets, each lapped over its neighbor
			var x := lerpf(-over, over, (q + 0.5) / 5.0)
			var nn := Vector3(0, absf(down.z), -absf(down.y)).normalized()
			k.board(Vector3(x, (hi + foot + 0.055) * 0.5, (zf + zb) * 0.5) + nn * (0.012 + 0.007 * (q % 2)), Vector3(down.length() + 0.07, 0.016, over * 2.0 / 5.0 + 0.03), Basis(down.normalized(), nn, down.normalized().cross(nn)), IRON.lerp(RUST, 0.30 + 0.65 * Pen.h(q, int(hi * 100.0))), S.METAL, 0.004)
			for e in 5 if q < 4 else 0:
				P.rivet(k, Vector3(x + over / 5.0, 0, 0) + Vector3(0, hi, zf) + down * (0.12 + 0.19 * e) + nn * 0.027, nn, 0.012, IRON.lightened(0.1), S.METAL, 5)
		# the grate
		k.board(Vector3(0, (foot + hi) * 0.5 + 0.015, zf - 0.045), Vector3(over * 2.0 - 0.10, 0.012, hi - foot - 0.10), Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Pen.a(EMBER, 0.95), S.GLOW, 0.001)
		for y: float in [foot + 0.075, hi - 0.035]:
			k.board(Vector3(0, y, zf - 0.012), Vector3(over * 2.0, 0.050, 0.075), Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), IRON, S.METAL, 0.007)
		for q in 23:
			var x := lerpf(-over + 0.035, over - 0.035, q / 22.0)
			var fat := q in [0, 11, 22]
			k.board(Vector3(x, (foot + hi) * 0.5 + 0.02, zf - 0.016), Vector3(hi - foot - 0.13, 0.030, 0.070 if fat else 0.024), Basis(Vector3.UP, Vector3.BACK, Vector3.UP.cross(Vector3.BACK)), IRON.darkened(0.12), S.METAL, 0.004)
	# the stack, soot at its mouth, the fire down it
	var s := Vector3(0.66, 0, P.WZ0 + 0.36)
	k.lathe(s, [[0.235, P.EAVE + 0.20], [0.235, P.EAVE + 0.36], [0.205, P.EAVE + 0.385], [0.180, 5.12], [0.205, 5.13], [0.205, 5.18], [0.176, 5.19], [0.170, 5.42], [0.215, 5.46], [0.215, 5.53], [0.150, 5.53], [0.145, 5.44], [0.145, 5.42]], 18, IRON.lerp(RUST, 0.35), S.METAL)
	k.lathe(s, [[0.146, 5.425], [0.0, 5.445]], 12, Pen.a(EMBER, 1.0), S.GLOW)
	for q in 12:
		P.rivet(k, s + Vector3(cos(TAU * q / 12.0) * 0.234, P.EAVE + 0.29, sin(TAU * q / 12.0) * 0.234), Vector3(cos(TAU * q / 12.0), 0, sin(TAU * q / 12.0)), 0.015, IRON.lightened(0.1), S.METAL, 5)
	k.cyl(s + Vector3(0, (P.EAVE + 0.2 + 5.53) * 0.5, 0), 0.195, 5.53 - P.EAVE - 0.2)
	var v := Vector3(-0.74, P.EAVE + 0.10, P.WZ0 + 0.30)   # (a small pipe with its head turned away)
	k.tube([v, v + Vector3(0, 0.68, 0), v + Vector3(0.02, 0.78, 0), v + Vector3(0.09, 0.84, 0), v + Vector3(0.22, 0.85, 0)], 0.052, 12, RUST, S.METAL, 1)
	k.tube([v + Vector3(0.18, 0.848, 0), v + Vector3(0.235, 0.85, 0)], 0.066, 12, IRON, S.METAL)
	k.tube([v + Vector3(0.236, 0.85, 0), v + Vector3(0.239, 0.85, 0)], 0.045, 10, Color(0.05, 0.04, 0.04), S.ROUGH)
	# over the door an anvil, cut out of plate, on two hooks
	var an := PackedVector2Array([Vector2(-0.20, 0.0), Vector2(0.20, 0.0), Vector2(0.19, 0.05), Vector2(0.09, 0.09), Vector2(0.08, 0.16), Vector2(0.20, 0.20), Vector2(0.21, 0.29), Vector2(-0.17, 0.29), Vector2(-0.36, 0.26), Vector2(-0.20, 0.18), Vector2(-0.08, 0.15), Vector2(-0.09, 0.09), Vector2(-0.19, 0.05)])
	k.plate(an, 0.026, Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0.02, P.EAVE + 0.17, P.WZ1 + 0.245)), Color(0.16, 0.15, 0.17), S.METAL)


static func _gear(k: Pen, xf: Transform3D, r: float, teeth: int, col: Color) -> void:
	var o := PackedVector2Array()
	for i in teeth:
		var a := TAU * i / teeth
		var s := TAU / teeth
		for e: Array in [[-0.30, 0.84], [-0.19, 1.0], [0.19, 1.0], [0.30, 0.84]]:
			o.append(Vector2.from_angle(a + s * float(e[0])) * r * float(e[1]))
	k.plate(o, 0.030, xf, col, S.METAL)
	var z := xf.basis.z
	k.lathe(xf.origin + z * 0.014, [[r * 0.62, 0.0], [r * 0.60, 0.006], [r * 0.50, 0.006], [r * 0.48, 0.0]], 18, col.darkened(0.25), S.METAL, Pen.basis_y(z))
	k.lathe(xf.origin + z * 0.014, [[r * 0.26, 0.0], [r * 0.26, 0.022], [r * 0.16, 0.030], [0.0, 0.032]], 12, col.lightened(0.10), S.METAL, Pen.basis_y(z))


# ---------------------------------------------------------------- the thorn lair

# A bramble along pts, thorns all along it; `clear`: no thorn points within 60 degrees of this way (into a doorway).
static func _bramble(k: Pen, pts: Array, r: float, col: Color, step := 0.10, long := 0.085, clear := Vector3.ZERO, seed := 0) -> void:
	var rs := []
	for i in pts.size():
		rs.append(r * (1.0 - 0.55 * i / float(pts.size() - 1)))
	k.tube(pts, rs, 7, col, S.CHAR, 3)
	var run := step * 0.5
	var nr := seed
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var x := Pen.basis_x(d)
		var l := a.distance_to(b)
		while run < l:
			nr += 1
			var an := nr * 2.4 + seed
			var out := x.y * cos(an) + x.z * sin(an)
			if clear == Vector3.ZERO or out.dot(clear) < 0.35:
				P.thorn(k, a + d * run + out * float(rs[i]) * 0.6, (out + d * 0.35).normalized(), long * (0.75 + 0.5 * Pen.h(nr, 2)), r * 0.42, Color(0.40, 0.20, 0.22), S.GLOSS, 4, 0.15)
			run += step
		run -= l


static func _thorns(k: Pen) -> void:
	P.solids(k)
	var ps := P.posts()
	for i in 4:   # posts: burnt trunks on roots, a bramble climbing each
		var p: Vector3 = ps[i]
		k.lathe(p, [[0.0, -0.02], [0.150, -0.02], [0.112, 0.10], [0.090, 0.35], [0.080, 1.5], [0.088, 2.2], [0.080, 2.7], [0.058, 3.26], [0.0, 3.36]], 11, Pen.a(PITCH, 0.8), S.CHAR, Basis(), func(q: Vector3) -> Vector3: return q + Vector3(0.022 * sin(q.y * 2.1 + i), 0, 0.020 * cos(q.y * 1.7 + i * 2.0)))
		for q in 5:
			var a := TAU * q / 5.0 + i
			var o := Vector3(cos(a), 0, sin(a))
			k.tube([p + o * 0.05 + Vector3(0, 0.17, 0), p + o * 0.15 + Vector3(0, 0.055, 0), p + o * 0.29 + Vector3(0, 0.004, 0)], [0.045, 0.036, 0.006], 6, Pen.a(PITCH, 0.3), S.CHAR, 0)
		var sg := 1.0 if i in [0, 3] else -1.0
		_bramble(k, P.spiral(p, 0.105, 0.05, 2.30, 2.3 * sg, 1.3 * i, 26), 0.021, Pen.a(Color(0.20, 0.12, 0.13), 0.0), 0.13, 0.080, Vector3.ZERO, i * 31)
	P.beams(k, Pen.a(PITCH, 0.4), S.CHAR)
	P.deck(k, 16, func(i: int) -> Color: return Pen.a(PITCH.lightened(0.05 * Pen.h(i, 3)), 1.0), S.CHAR, Color(-1, 0, 0), 0.10)
	for s: Array in P.strings():
		k.board((s[0] + s[1]) * 0.5, Vector3((s[0] as Vector3).distance_to(s[1]), 0.17, 0.05), Pen.basis_x(s[1] - s[0]), PITCH, S.CHAR, 0.012)
	P.treads(func(i: int, at: Vector3, _t: float) -> void:
		k.board(at - Vector3(0, 0.022, 0), Vector3(0.86 + 0.05 * Pen.h(i, 5), 0.044, 0.235), Basis(Vector3.UP, 0.05 * (Pen.h(i, 46) - 0.5)), PITCH.lightened(0.04 * Pen.h(i, 6)), S.CHAR, 0.010))
	for h: Array in P.handrails():
		var c: Vector3 = h[0]
		k.tube([c - Vector3(0, 0.01, 0), c + Vector3(0.012, 0.5, 0.01), c + Vector3(0, 1.12, 0), c + Vector3(0.01, 1.25, 0.03)], [0.040, 0.030, 0.026, 0.003], 8, Pen.a(PITCH, 0.3), S.CHAR, 0)
		var along: Array = h[1]
		var pts := []
		for q in 21:
			var t := q / 10.0
			var e: Vector3 = (along[0] as Vector3).lerp(along[1], t) if t < 1.0 else (along[1] as Vector3).lerp(along[2], t - 1.0)
			pts.append(e + Vector3(0, 0.022 * sin(q * 1.9), 0))
		_bramble(k, pts, 0.022, Pen.a(Color(0.20, 0.12, 0.13), 0.0), 0.16, 0.060, Vector3(_inward(c.x), 0, 0), 17)
	# the railing: a hedge of brambles, three deep, a black rose here and there
	for ri in 3:
		var r: Array = P.rails()[ri]
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var d := (b - a).normalized()
		var out := d.cross(Vector3.UP)
		if out.dot(a.lerp(b, 0.5) - Vector3(0, 0, P.WM)) < 0.0:
			out = -out
		var n := roundi(a.distance_to(b) / 0.13)
		for q in 4:
			var pts := []
			for i in n + 1:
				var t := float(i) / n
				var y: float = [0.13, 0.38, 0.62, 0.79][q] + ([0.10, 0.14, 0.12, 0.022][q] as float) * sin(i * ([1.05, 0.85, 1.2, 1.5][q] as float) + q * 2.0 + ri)
				pts.append(a.lerp(b, t) + Vector3.UP * (P.DECK + y) + out * 0.026 * cos(i * 1.3 + q * 1.8))
			_bramble(k, pts, 0.030 if q == 3 else 0.022, Pen.a(Color(0.20, 0.12, 0.13), 0.0), 0.105, 0.075, Vector3.ZERO, ri * 13 + q * 7)
		for i in range(1, n, 3):   # (stakes through it)
			var p := a.lerp(b, (i + 0.5) / n)
			k.tube([p + Vector3.UP * P.DECK, p + Vector3.UP * (P.DECK + 0.45) + d * 0.02, p + Vector3.UP * (P.DECK + 0.90 + 0.08 * Pen.h(i, ri)) - d * 0.012], [0.026, 0.022, 0.003], 6, PITCH, S.CHAR, 1)
		for i in range(2, n - 1, 4):
			var p := a.lerp(b, (i + 0.2) / n) + Vector3.UP * (P.DECK + 0.30 + 0.38 * Pen.h(i, ri + 5)) + out * 0.045
			_rose(k, p, (out + Vector3.UP * 0.5).normalized(), 0.046)
	k.tube([Vector3(P.GAP, P.DECK - 0.01, P.Z1 - 0.12), Vector3(P.GAP + 0.01, P.DECK + 0.5, P.Z1 - 0.11), Vector3(P.GAP, P.DECK + 0.98, P.Z1 - 0.12)], [0.050, 0.040, 0.004], 8, PITCH, S.CHAR, 0)
	# walls of burnt poles, shoulder to shoulder
	P.uprights(0.112, func(at: Vector3, tall: float, wide: float, i: int, w: Array, wi: int) -> void:
		var y := Vector3.UP * tall * 0.5
		var o: Vector3 = (w[2] as Vector3) * 0.010 * (Pen.h(i, wi) - 0.5)
		k.tube([at - y + o, at + o * -1.0, at + y + o], [Vector2(wide * 0.60, 0.044), Vector2(wide * 0.56, 0.040), Vector2(wide * 0.58, 0.042)], 7, Pen.a(PITCH.lightened(0.07 * Pen.h(i, wi + 4)), 1.0 if i % 3 else 0.2), S.CHAR, 3, false, w[1]))
	for sx: float in [-1.0, 1.0]:
		for z: float in [P.WZ0, P.WZ1]:
			k.tube([Vector3(sx * P.WX, P.DECK, z), Vector3(sx * (P.WX + 0.01), P.DECK + 0.8, z), Vector3(sx * P.WX, P.EAVE + 0.02, z)], [0.080, 0.068, 0.072], 9, PITCH, S.CHAR)
	P.frames(k, Pen.a(PITCH.lightened(0.05), 0.4), S.CHAR, 0.070, 0.12)
	# two brambles meet over the door, one hangs over each window
	var f: Array = P.walls()[0]
	for sg: float in [-1.0, 1.0]:
		var pts := []
		for q in 15:
			var t := q / 14.0
			var u := sg * (0.575 + 0.030 * sin(t * 7.0)) if t < 0.68 else sg * lerpf(0.575, -0.10, (t - 0.68) / 0.32)
			var y := P.DECK + t / 0.68 * 1.36 if t < 0.68 else P.DECK + 1.36 + 0.22 * sin((t - 0.68) / 0.32 * PI * 0.62)
			pts.append(P.on_wall(f, u, y, 0.095 + 0.018 * cos(t * 9.0 + sg)))
		_bramble(k, pts, 0.036, Pen.a(Color(0.20, 0.12, 0.13), 0.0), 0.085, 0.105, Vector3(-sg, -0.25, 0).normalized(), 40 + int(sg))
	for wi: int in [2, 3]:
		var w: Array = P.walls()[wi]
		var pts := []
		for q in 13:
			var t := q / 12.0
			pts.append(P.on_wall(w, lerpf(-0.66, 0.66, t), P.DECK + 1.36 + 0.06 * sin(t * 8.0), 0.075 + 0.012 * cos(q * 1.7)))
		_bramble(k, pts, 0.026, Pen.a(Color(0.20, 0.12, 0.13), 0.0), 0.095, 0.090, Vector3.DOWN, 70 + wi)
		_rose(k, P.on_wall(w, 0.30, P.DECK + 1.40, 0.115), w[2], 0.060)
	# the roof: a crooked hat of black scales, thorns round its brim, two eyes in it that do not blink
	var ring := func(t: float, a: float) -> Vector3:   # (t: 0 the brim, 1 the tip)
		var rr := lerpf(1.0, 0.0, pow(t, 0.62)) + 0.03
		var lean := Vector3(0.42 * pow(t, 2.2), 0, -0.16 * t * t)
		var y := 0.03 + 1.42 * pow(t, 0.92) - 0.16 * smoothstep(0.86, 1.0, t)
		var wave := 0.05 * (1.0 - t) * sin(a * 5.0 + 0.6)
		return Vector3(cos(a) * (1.50 * rr + wave), P.EAVE + y - 0.035 * (1.0 - t) * sin(a * 4.0), P.WM + sin(a) * (1.24 * rr + wave)) + lean
	k.sheet(12, 28, func(i: int, j: int) -> Array:
		var p: Vector3 = ring.call(i / 12.0, TAU * j / 28.0)
		return [p, Pen.a(PLUM.darkened(0.35), 1.0), Vector2(j * 0.25, i * 0.15)], Vector3.UP, S.PAINT)
	var under := PackedVector2Array()
	for j in 28:
		var p: Vector3 = ring.call(0.0, TAU * j / 28.0)
		under.append(Vector2(p.x, -(p.z - P.WM)) * 0.985)
	k.plate(under, 0.070, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, P.EAVE + 0.020, P.WM)), Pen.a(PITCH, 0.2), S.CHAR)
	var rows := 11
	for r in rows:
		var t := 0.012 + 0.82 * r / rows
		var c0: Vector3 = ring.call(t, 0.0)
		var c1: Vector3 = ring.call(t, PI)
		var n := maxi(roundi(PI * c0.distance_to(c1) * 0.92 / 0.205), 7)
		for i in n:
			var a := TAU * (i + 0.5 * (r % 2)) / n
			var here: Vector3 = ring.call(t, a)
			var up: Vector3 = ring.call(minf(t + 0.10, 1.0), a)
			var al: Vector3 = ((ring.call(t, a + 0.05) as Vector3) - ring.call(t, a - 0.05)).normalized()
			var y := (up - here).normalized()
			var nn := al.cross(y).normalized()
			if nn.dot(here - Vector3(0, P.EAVE, P.WM) + Vector3.UP * 0.3) < 0.0:
				nn = -nn
			var x := y.cross(nn).normalized()
			var b := Basis(x, y, nn).orthonormalized() * Basis(Vector3.RIGHT, -0.13)
			var w: float = TAU * 0.5 * (c0.distance_to(c1)) / n * 1.02
			var col := PLUM.lerp(Color(0.12, 0.10, 0.14), Pen.h(i, r + 80)).lerp(Color(0.44, 0.13, 0.16), 0.55 if Pen.h(i, r + 90) > 0.86 else 0.0)
			k.plate(P.tongue(w, 0.235, 0), 0.014, Transform3D(b, here + y * 0.150 + nn * (0.016 + 0.004 * (2 if i == n - 1 and n % 2 else i % 2))), col, S.GLOSS)
	var tip := []   # its tip, bent over
	for t: float in [0.78, 0.89, 1.0]:
		var c := Vector3.ZERO
		for j in 4:
			c += ring.call(t, TAU * j / 4.0) / 4.0
		tip.append(c)
	tip.append((tip[2] as Vector3) + Vector3(0.10, -0.03, -0.02))
	tip.append((tip[2] as Vector3) + Vector3(0.18, -0.12, -0.03))
	k.tube(tip, [0.200, 0.125, 0.065, 0.036, 0.003], 9, PLUM.darkened(0.25), S.GLOSS, 0)
	var stack := []
	for t: float in [0.0, 0.12, 0.30, 0.52, 0.76]:
		var pts := []
		for j in 14:
			pts.append(ring.call(t, TAU * j / 14.0))
		if t == 0.0:
			stack.append(pts.map(func(q: Vector3) -> Vector3: return Vector3(q.x, P.EAVE - 0.02, q.z)))
		stack.append(pts)
	stack.append([tip[2] + Vector3(0.05, 0, 0), tip[2] + Vector3(-0.05, 0, 0), tip[2] + Vector3(0, 0, 0.05), tip[2] + Vector3(0, 0, -0.05)])
	P.stacked(k, stack)
	for j in 30:   # the crown of thorns round the brim
		var a := TAU * j / 30.0
		var p: Vector3 = ring.call(0.0, a)
		var o := Vector3(cos(a), 0, sin(a))
		P.thorn(k, p - o * 0.04, (o + Vector3.UP * (0.55 if j % 2 else 0.05)).normalized(), 0.20 if j % 2 else 0.14, 0.026, Color(0.32, 0.15, 0.17), S.GLOSS, 5, 0.35)
	for j in 9:   # fangs over the way in
		var a := PI * 0.5 + (j - 4) * 0.115
		var p: Vector3 = ring.call(0.0, a)
		var l := 0.13 + 0.05 * (1 if j % 2 else 0)
		k.tube([Vector3(p.x, P.EAVE + 0.01, p.z - 0.07), Vector3(p.x, P.EAVE - l * 0.6, p.z - 0.062), Vector3(p.x, P.EAVE - l, p.z - 0.075)], [0.024, 0.015, 0.001], 6, BONE, S.GLOSS, 0)
	for sg: float in [-1.0, 1.0]:
		var a := PI * 0.5 - sg * 0.30
		var here: Vector3 = ring.call(0.235, a)
		var up: Vector3 = ring.call(0.335, a)
		var al: Vector3 = -((ring.call(0.235, a + 0.05) as Vector3) - ring.call(0.235, a - 0.05)).normalized()
		var y := (up - here).normalized()
		var nn := al.cross(y).normalized()
		var bs := Transform3D(Basis(al, nn.cross(al).normalized(), nn).orthonormalized() * Basis(Vector3.BACK, sg * 0.38), here + nn * 0.062)
		var lid := PackedVector2Array()
		var lens := PackedVector2Array()
		for q in 8:
			lens.append(Vector2(lerpf(-0.165, 0.165, q / 8.0), 0.040 * sin(PI * q / 8.0)))
		for q in 8:
			lens.append(Vector2(lerpf(0.165, -0.165, q / 8.0), -0.072 * sin(PI * q / 8.0)))
		for v: Vector2 in lens:
			lid.append(v * Vector2(1.22, 1.55))
		k.plate(lid, 0.060, bs * Transform3D(Basis(), Vector3(0, 0, -0.022)), PITCH, S.ROUGH)
		k.plate(lens, 0.016, bs * Transform3D(Basis(), Vector3(0, 0, 0.012)), Pen.a(Color(1.0, 0.62, 0.08), 1.0), S.GLOW)
		k.plate(PackedVector2Array([Vector2(0, 0.036), Vector2(0.017, -0.010), Vector2(0, -0.066), Vector2(-0.017, -0.010)]), 0.010, bs * Transform3D(Basis(), Vector3(0, 0, 0.020)), Color(0.06, 0.02, 0.03), S.GLOSS)


static func _inward(x: float) -> float:   # (toward the middle of the stair)
	return 1.0 if x < P.SX else -1.0


# A rose gone black at its edges: petals round a bud.
static func _rose(k: Pen, at: Vector3, out: Vector3, r: float) -> void:
	var b := Pen.basis_y(out)
	k.egg(at + out * r * 0.45, Vector3(0.42, 0.50, 0.42) * r, 5, 7, Color(0.62, 0.06, 0.09), S.GLOSS, b)
	for q in 5:
		var a := TAU * q / 5.0
		var d := b * Vector3(cos(a), 0, sin(a))
		k.egg(at + d * r * 0.55 + out * r * 0.22, Vector3(0.52, 0.17, 0.46) * r, 5, 7, Color(0.46, 0.05, 0.08).darkened(0.12 * (q % 2)), S.GLOSS, Pen.basis_y((out * 0.75 + d * 0.65).normalized()))
