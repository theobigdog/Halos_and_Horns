# The bigger beach structures, drawn for beach_pieces.gd (read its header): the rowing boat, the lifeguard tower, the resort's sign, the surfboard rack.
extends RefCounted

const Kit = preload("res://scripts/beach_pieces_kit.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

const RED := Color(0.91, 0.29, 0.13)
const WHITE := Color(0.95, 0.93, 0.87)
const TEAL := Color(0.10, 0.63, 0.64)
const YELLOW := Color(0.98, 0.76, 0.25)
const NAVY := Color(0.09, 0.17, 0.25)
const BLEACHED := Color(0.74, 0.65, 0.52)
const TEAK := Color(0.66, 0.44, 0.25)
const HEMP := Color(0.82, 0.70, 0.48)
const BRASS := Color(0.87, 0.66, 0.31)
const GOLD := Color(1.0, 0.80, 0.34)
const IRON := Color(0.27, 0.25, 0.25)
const HORN := Color(0.78, 0.13, 0.08)
const CREAM := Color(0.96, 0.90, 0.76)


static func draw(k: Kit, kind: String, look: int) -> void:
	match kind:
		"rowing_boat": _boat(k, look)
		"lifeguard_tower": _tower(k, look)
		"resort_sign": _sign(k, look)
		"surf_rack": _rack(k, look)


static func _halo(k: Kit, c: Vector3, r: float, thick := 0.0, tilt := 12.0, about := Vector3(0.7, 0, 0.7)) -> void:
	k.ring(c, Basis(about.normalized(), deg_to_rad(tilt)), r, thick if thick > 0.0 else r * 0.13, 18, 7, Kit.a(GOLD, 0.8), S.GLOW)


# ---------------------------------------------------------------- the rowing boat: stern -z, bow +z. t: -1 the stern to 1 the bow

const LONG := 1.745
const STRAKES := [0.0, 0.17, 0.335, 0.49, 0.645, 0.80, 1.0]

static func _beam_at(t: float) -> float:
	return 0.705 - 0.225 * pow((-0.1 - t) / 0.9, 2.0) if t < -0.1 else 0.705 * (1.0 - pow((t + 0.1) / 1.1, 2.5)) + 0.022


static func _sheer(t: float) -> float:
	return 0.475 + (0.205 if t > 0.0 else 0.095) * t * t


static func _keel(t: float) -> float:
	return 0.055 + 0.20 * pow(maxf(0.0, (t - 0.5) / 0.5), 2.0) + 0.05 * pow(maxf(0.0, (-0.6 - t) / 0.4), 2.0)


# A place on the hull: q 0 at the keel to 1 at the sheer, `out` metres outside the planks' middle.
static func _hull(t: float, q: float, side: float, out := 0.0) -> Array:   # [place, which way is out]
	var at := func(qq: float) -> Vector2:
		var an := qq * PI * 0.5
		return Vector2(_beam_at(t) * pow(maxf(sin(an), 0.0), 0.75), lerpf(_keel(t), _sheer(t), pow(maxf(1.0 - cos(an), 0.0), 1.15)))
	var p: Vector2 = at.call(q)
	var d: Vector2 = (at.call(minf(q + 0.02, 1.02)) as Vector2) - (at.call(maxf(q - 0.02, 0.0)) as Vector2)
	var n := Vector2(d.y, -d.x).normalized()
	p += n * out
	var rake := 0.30 * pow(maxf(t - 0.5, 0.0) * 2.0, 2.0) * pow(1.0 - minf(q, 1.0), 1.6)   # (the bow, cut away below)
	return [Vector3(maxf(p.x, 0.0) * side, p.y, t * LONG - rake), Vector3(n.x * side, n.y, 0.0)]


static func _width(t: float, y: float, inset := 0.016) -> float:   # half the inside, at height y
	var f := (y - _keel(t)) / (_sheer(t) - _keel(t))
	if f <= 0.0:
		return 0.0
	var q := acos(clampf(1.0 - pow(f, 1.0 / 1.15), -1.0, 1.0)) / (PI * 0.5)
	return maxf((_hull(t, minf(q, 1.0), 1.0, -inset)[0] as Vector3).x, 0.0)


static func _boat(k: Kit, look: int, deck := 0.16) -> void:   # deck: how high its floor lies (boat_props.gd: higher)
	var hell := look == 3
	var body: Color = [WHITE, TEAL, TEAK, Color(0.14, 0.11, 0.10)][look]
	var top: Color = [RED, CREAM, Color(0.42, 0.22, 0.11), Color(0.19, 0.12, 0.10)][look]
	var inner: Color = [Color(0.80, 0.70, 0.55), Color(0.80, 0.70, 0.55), Color(0.72, 0.50, 0.29), Color(0.16, 0.12, 0.11)][look]
	var seat: Color = [TEAL.lerp(WHITE, 0.12), YELLOW, Color(0.60, 0.38, 0.20), Color(0.17, 0.12, 0.11)][look]
	var ps: int = [S.PAINT, S.PAINT, S.VARNISH, S.CHAR][look]
	var ws: int = [S.WOOD, S.WOOD, S.VARNISH, S.CHAR][look]
	var metal := IRON if hell else BRASS
	var cut := 0.74                     # (the bulkhead under the foredeck)
	var cols := 24
	for side: float in [-1.0, 1.0]:
		for s in 6:
			var c := (top if s == 5 else body).darkened(0.05 * Kit.h(s, int(side) + 4))
			var q0: float = STRAKES[s]
			var q1: float = STRAKES[s + 1]
			var face := func(i: int, j: int) -> Array:
				var t := lerpf(-1.0, 1.0, float(j) / cols)
				var lap := 1.0 - smoothstep(0.80, 1.0, t)
				var e := _hull(t, lerpf(q0, q1, i), side, lerpf(0.018 if s > 0 else 0.008, 0.005, i) * lap + 0.002)
				return [e[0], Kit.a(c.darkened(0.24) if i == 1 and s < 5 else c, 1.0 if i == 1 else 0.55), Vector2(t * LONG, i * 0.13 + s * 0.2)]   # (darker where the next plank laps over it)
			k.sheet(1, cols, face, Vector3(side, -0.6, 0), ps)
			if s > 0:                    # the plank's lower edge, standing out over the one below
				k.sheet(1, cols, func(i: int, j: int) -> Array:
					var t := lerpf(-1.0, 1.0, float(j) / cols)
					var lap := 1.0 - smoothstep(0.80, 1.0, t)
					return [_hull(t, q0, side, (0.018 if i == 0 else 0.004) * lap + 0.002)[0], Kit.a(c.darkened(0.25), 0.3), Vector2(t * LONG, i * 0.014)], Vector3(-side * 0.6, -1, 0), ps)
			k.sheet(1, 1, func(i: int, j: int) -> Array:   # its sawn end, at the stern
				var o: float = -0.013 if j == 0 else ((0.020 if s > 0 else 0.010) if i == 0 else 0.007)
				return [_hull(-1.0, q1 if i else q0, side, o)[0], Kit.a(c.darkened(0.2), 0.4), Vector2(o, i * 0.13)], Vector3(0, 0, -1), ps)
			var ic := inner.darkened(0.10 * Kit.h(s, int(side) + 14))
			k.sheet(1, cols - 3, func(i: int, j: int) -> Array:
				var t := lerpf(-0.99, cut + 0.035, float(j) / (cols - 3))
				return [_hull(t, lerpf(q0, q1, i), side, -0.012)[0], Kit.a(ic, 1.0), Vector2(t * LONG, i * 0.12 + s * 0.17)], Vector3(-side, 0.8, 0), ws)
		# the gunwale over both skins
		var rail := []
		for j in cols + 1:
			var t := lerpf(-1.0, 1.0, float(j) / cols)
			rail.append((_hull(t, 1.0, side, 0.003)[0] as Vector3) + Vector3(0, 0.002, 0))
		k.tube(rail, _same(Vector2(0.029, 0.019), cols + 1), 8, seat if not hell else body, ps, 3, false, Vector3(side, 0, 0))
		# ribs
		for i in 9:
			var t := -0.86 + i * 0.19
			var pts := []
			for j in 8:
				pts.append(_hull(t, lerpf(0.34, 0.965, j / 7.0), side, -0.022)[0])
			k.tube(pts, _same(Vector2(0.013, 0.012), 8), 6, inner.darkened(0.1), ws, 0, false, Vector3.BACK)
		# a rowlock on its block
		var z := -0.27
		var g: Vector3 = _hull(z / LONG, 1.0, side, 0.0)[0]
		k.board(g + Vector3(-side * 0.006, 0.026, 0), Vector3(0.20, 0.030, 0.05), Basis(Vector3.UP, PI * 0.5), seat, ps, 0.006)
		k.lathe(g + Vector3(-side * 0.006, 0.04, 0), [[0.020, 0.0], [0.020, 0.006], [0.010, 0.010], [0.010, 0.022]], 10, metal, S.METAL)
		var u := []
		for j in 9:
			var an := lerpf(-0.30, PI + 0.30, j / 8.0)
			u.append(g + Vector3(-side * 0.006, 0.105 - sin(an) * 0.042, cos(an) * 0.036))
		k.tube(u, 0.0068, 7, metal, S.METAL)
		# an oar, shipped along the side
		var ob := Basis(Vector3.UP, side * 0.035) * Basis(Vector3.RIGHT, -PI * 0.5)
		var oc := Vector3(side * 0.445, 0.453, -0.40)
		k.lathe(oc, [[0.0, -1.03], [0.017, -1.025], [0.019, -0.93], [0.014, -0.91], [0.021, -0.88], [0.022, 0.30], [0.017, 0.62], [0.0, 0.66]], 9, Color(0.78, 0.60, 0.38) if not hell else body, S.VARNISH if not hell else S.CHAR, ob)
		k.lathe(oc, [[0.0225, 0.02], [0.0265, 0.025], [0.0265, 0.145], [0.0225, 0.15]], 9, Color(0.36, 0.20, 0.12), S.GLOSS, ob)
		var blade := PackedVector2Array([Vector2(-0.016, 0.50), Vector2(-0.030, 0.60), Vector2(-0.066, 0.74), Vector2(-0.070, 1.06), Vector2(-0.05, 1.10), Vector2(0.05, 1.10), Vector2(0.070, 1.06), Vector2(0.066, 0.74), Vector2(0.030, 0.60), Vector2(0.016, 0.50)])
		k.plate(blade, 0.016, Transform3D(ob * Basis(Vector3.UP, side * 1.05), oc), top if look != 1 else RED, S.PAINT if not hell else S.CHAR)
	# keel, stem, transom
	k.board(Vector3(0, 0.032, -0.36), Vector3(2.72, 0.064, 0.042), Basis(Vector3.UP, PI * 0.5), top, ps, 0.006, 4)
	var stem := []
	for p: Array in [[0.55, 0.0], [0.72, 0.0], [0.86, 0.0], [1.0, 0.0], [1.0, 0.25], [1.0, 0.45], [1.0, 0.64], [1.0, 0.82], [1.0, 1.0]]:
		var e: Vector3 = _hull(p[0], p[1], 1.0)[0]
		stem.append(Vector3(0, e.y - (0.018 if p[1] == 0.0 else 0.0), e.z + 0.012 * smoothstep(0.0, 0.3, float(p[1]))))
	stem.append(Vector3(0, 0.712, 1.766))
	k.tube(stem, _same(Vector2(0.026, 0.034), 10), 8, top, ps, 3, false, Vector3.RIGHT)
	for f: Array in [[-1.0, -0.007, -1.0], [-0.985, 0.030, 1.0]]:
		k.sheet(7, 6, func(i: int, j: int) -> Array:
			var e := _hull(-1.0, lerpf(0.02, 1.0, i / 7.0), 1.0, -0.002)
			var p: Vector3 = e[0]
			return [Vector3(p.x * (j / 3.0 - 1.0), p.y, -LONG + float(f[1])), Kit.a(top if f[2] < 0 else inner, 1.0), Vector2(p.x * (j / 3.0 - 1.0), p.y)], Vector3(0, 0, f[2]), ps if f[2] < 0 else ws)
	k.board(Vector3(0, _sheer(-1.0) + 0.004, -LONG + 0.014), Vector3(0.96, 0.034, 0.052), Basis(), seat if not hell else body, ps, 0.008)
	# the floor, five boards
	var m := func(z: float) -> float: return _width(z / LONG, deck)
	var half := 0.60   # how far out they reach
	for i in 15:
		half = maxf(half, m.call(lerpf(-LONG + 0.03, cut * LONG, i / 14.0)))
	for b in 5:
		var fc := inner.darkened(0.16 * Kit.h(b, 21))
		k.sheet(14, 3, func(i: int, j: int) -> Array:
			var z := lerpf(-LONG + 0.03, cut * LONG, i / 14.0)
			var w: float = m.call(z)
			var x0 := clampf(half * (-1.0 + 0.4 * b), -w, w)
			var x1 := clampf(half * (-1.0 + 0.4 * (b + 1)), -w, w)
			var x: float = [x0, minf(x0 + 0.008, (x0 + x1) * 0.5), maxf(x1 - 0.008, (x0 + x1) * 0.5), x1][j]
			return [Vector3(x, deck if j == 1 or j == 2 else deck - 0.008, z), Kit.a(fc, 1.0 if j == 1 or j == 2 else 0.4), Vector2(z, x)], Vector3.UP, ws)
	if deck > 0.2:   # (so high over the keel it has an underside)
		k.sheet(14, 1, func(i: int, j: int) -> Array:
			var z := lerpf(-LONG + 0.03, cut * LONG, i / 14.0)
			var x: float = m.call(z) * (j * 2.0 - 1.0)
			return [Vector3(x, deck - 0.012, z), Kit.a(inner.darkened(0.3), 0.4), Vector2(z, x)], Vector3.DOWN, ws)
	# the foredeck and its bulkhead
	k.sheet(6, 8, func(i: int, j: int) -> Array:
		var t := lerpf(cut, 0.985, i / 6.0)
		var w: float = maxf(_beam_at(t) - 0.012, 0.004)
		var s := j / 4.0 - 1.0
		return [Vector3(w * s, _sheer(t) - 0.012 + 0.016 * (1.0 - s * s), t * LONG), Kit.a(seat.darkened(0.12 * float(j % 2)) if not hell else body, 1.0), Vector2(t * LONG, w * s)], Vector3.UP, ps)
	k.sheet(4, 6, func(i: int, j: int) -> Array:
		var y := lerpf(0.10, _sheer(cut) - 0.006, i / 4.0)
		var w := maxf(_width(cut, y, 0.004), 0.01)
		return [Vector3(w * (j / 3.0 - 1.0), y, cut * LONG), Kit.a(inner, 1.0), Vector2(w * (j / 3.0 - 1.0), y)], Vector3.FORWARD, ws)
	k.board(Vector3(0, _sheer(cut) + 0.004, cut * LONG - 0.012), Vector3(_beam_at(cut) * 2.0 - 0.03, 0.030, 0.05), Basis(), seat if not hell else body, ps, 0.007)
	# thwarts
	for z: float in [-0.72, 0.32]:
		var w := _width(z / LONG, 0.41) + 0.004
		k.board(Vector3(0, 0.4125, z), Vector3(w * 2.0, 0.035, 0.235), Basis(), seat, ps, 0.008)
		k.box(Vector3(0, 0.4125, z), Vector3(w * 2.0, 0.035, 0.235))
	# its name, on both bows
	var words: String = ["ROWDEMPTION", "SAINT OAR SINNER", "LAST OAR-DEAL", "OAR ELSE"][look]
	var ink: Color = [WHITE, NAVY, GOLD, Color(1.0, 0.46, 0.12, 0.9)][look]
	for side: float in [-1.0, 1.0]:
		k.words(words, func(u: float, v: float, w: float) -> Array:
			var t := 0.44 - side * u / LONG
			var e := _hull(t, 0.80, side, 0.020)
			var on: Vector3 = (e[0] as Vector3).lerp(_hull(t, 1.0, side, 0.007)[0], 0.17 + v / 0.150)
			return [on + (e[1] as Vector3) * (0.0065 + w), e[1]], 0.076 if look != 1 else 0.066, ink, {"weight": 0.19, "bounce": 0.6, "first": 1.15, "gap": 0.24, "sub": S.GLOW if hell else S.GLOSS})
	# the painter: from its ring, over the deck, coiled
	k.ring(Vector3(0, 0.60, 1.795), Kit.basis_y(Vector3(1, 0.25, 0)), 0.030, 0.0055, 14, 6, metal)
	var coil := []
	for i in 40:
		var t := i / 39.0
		var an := t * TAU * 3.0 + 1.6
		var lay := floorf(t * 2.999)
		coil.append(Vector3(cos(an) * (0.118 - 0.022 * t), _sheer(0.82) + 0.024 + 0.022 * lay, 1.42 + sin(an) * (0.105 - 0.022 * t)))
	k.tube(coil, 0.0135, 6, HEMP if not hell else HEMP.darkened(0.55), S.ROPE)
	k.tube([coil[39], Vector3(0.03, _sheer(0.9) + 0.07, 1.56), Vector3(0.035, _sheer(0.97) + 0.045, 1.70), Vector3(0.045, 0.655, 1.79), Vector3(0.02, 0.585, 1.815)], 0.0135, 6, HEMP if not hell else HEMP.darkened(0.55), S.ROPE)
	# who watches over it
	if hell:
		for sx: float in [-1.0, 1.0]:
			k.horn(Vector3(sx * 0.014, 0.700, 1.762), Vector3(sx, 0, 0), 0.062, 0.011, HORN, 7)
	else:
		_halo(k, Vector3(0, 0.735, 1.766), 0.046, 0.007, 14.0)
		k.tube([Vector3(0, 0.70, 1.766), Vector3(0.0, 0.735, 1.725)], 0.003, 4, metal, S.METAL, 0)
	# solids: the floor and all under it, the sides in short straight pieces, both ends
	var base := []
	for j in 8:
		var z := lerpf(-LONG, cut * LONG, j / 7.0)
		var w: float = m.call(z)
		base.append_array([Vector3(w, deck, z), Vector3(-w, deck, z), Vector3(w * 0.35, maxf(_keel(z / LONG), 0.0), z), Vector3(-w * 0.35, maxf(_keel(z / LONG), 0.0), z)])
	base.append_array([Vector3(0, 0, -1.7), Vector3(0, 0, 1.0)])
	k.hull(base)
	var cuts := [-1.0, -0.72, -0.40, -0.08, 0.24, 0.52, cut]
	for side: float in [-1.0, 1.0]:
		for i in 6:
			for r: Array in [[0.42, 0.70], [0.70, 1.0]]:
				var pts := []
				for t: float in [cuts[i], cuts[i + 1]]:
					for q: float in r:
						pts.append(_hull(t, q, side, 0.012)[0])
						pts.append(_hull(t, q, side, -0.016)[0])
				k.hull(pts)
	var bow := []
	for t: float in [cut, 0.87, 1.0]:
		for sx: float in [-1.0, 1.0]:
			bow.append(Vector3(sx * _beam_at(t), _sheer(t) + 0.004, t * LONG))
			bow.append(_hull(t, 0.55, sx, 0.0)[0])
			bow.append(_hull(t, 0.2, sx, 0.0)[0])
	k.hull(bow)
	k.box(Vector3(0, _sheer(-1.0) * 0.5 + 0.06, -LONG + 0.014), Vector3(0.90, _sheer(-1.0) - 0.08, 0.05))


static func _same(v: Variant, n: int) -> Array:
	var out := []
	for i in n:
		out.append(v)
	return out


# ---------------------------------------------------------------- the lifeguard tower: the steps go up on the left of the front (+z)

const FLOOR := 1.5

static func _post(k: Kit, x: float, z: float, y0: float, y1: float, w: float, col: Color, sub := S.PAINT) -> void:
	k.board(Vector3(x, (y0 + y1) * 0.5, z), Vector3(y1 - y0, w, w), Basis(Vector3.BACK, PI * 0.5), col, sub, 0.008, 0, BLEACHED)
	k.box(Vector3(x, (y0 + y1) * 0.5, z), Vector3(w, y1 - y0, w))


# A wall of lapped boards from a to b (on the ground plan), y0 to y1; hole: [from, to (metres along), low, high].
static func _wall(k: Kit, a: Vector2, b: Vector2, y0: float, y1: float, out: Vector3, col: Color, hole := []) -> void:
	var long := a.distance_to(b)
	var dir := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
	var n := roundi((y1 - y0) / 0.155)
	var step := (y1 - y0) / n
	var lean := Basis(dir, (1.0 if dir.cross(Vector3.UP).dot(out) > 0.0 else -1.0) * -0.075)
	for i in n:
		var y := y0 + (i + 0.5) * step
		var runs := [[0.0, long]]
		if not hole.is_empty() and y > float(hole[2]) and y < float(hole[3]):
			runs = [[0.0, hole[0]], [hole[1], long]]
		for r: Array in runs:
			if float(r[1]) - float(r[0]) < 0.03:
				continue
			var mid := (float(r[0]) + float(r[1])) * 0.5
			var c := Vector3(a.x, y, a.y) + dir * mid
			k.board(c + out * 0.004, Vector3(float(r[1]) - float(r[0]), step + 0.018, 0.020), lean * Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), col.darkened(0.07 * Kit.h(i, int(mid * 31.0))), S.PAINT, 0.004)
	var solid := [[0.0, long, y0, y1]]
	if not hole.is_empty():
		solid = [[0.0, hole[0], y0, y1], [hole[1], long, y0, y1], [hole[0], hole[1], y0, hole[2]], [hole[0], hole[1], hole[3], y1]]
	for s: Array in solid:
		if float(s[1]) - float(s[0]) > 0.01 and float(s[3]) - float(s[2]) > 0.01:
			k.box(Vector3(a.x, (float(s[2]) + float(s[3])) * 0.5, a.y) + dir * (float(s[0]) + float(s[1])) * 0.5, Vector3(float(s[1]) - float(s[0]), float(s[3]) - float(s[2]), 0.045), Basis(dir, Vector3.UP, dir.cross(Vector3.UP)))


static func _tower(k: Kit, look: int) -> void:
	var wall: Color = [WHITE, TEAL.lerp(WHITE, 0.18)][look]
	var trim: Color = [RED, WHITE][look]
	var roof: Color = [RED, YELLOW][look]
	var wood := BLEACHED
	# stilts, beams, the platform's planks
	for sx: float in [-1.0, 1.0]:
		_post(k, sx * 1.10, -1.50, 0.0, FLOOR - 0.045, 0.13, wood, S.WOOD)
		_post(k, sx * 1.10, 0.06, 0.0, FLOOR - 0.045, 0.13, wood, S.WOOD)
		for z: float in [-1.50, 0.06]:   # knees
			for d: Array in [[Vector3(-sx, 0, 0), 0.0], [Vector3(0, 0, 1.0 if z < -1 else -1.0), 1.0]]:
				var a := Vector3(sx * 1.10, 1.02, z)
				var b: Vector3 = a + (d[0] as Vector3) * 0.33 + Vector3.UP * 0.33
				k.board((a + b) * 0.5, Vector3(0.50, 0.055, 0.085), Kit.basis_x(b - a, (d[0] as Vector3).cross(Vector3.UP)), wood.darkened(0.08), S.WOOD, 0.006)
	for z: float in [-1.50, 0.06]:
		k.board(Vector3(0, 1.385, z), Vector3(2.07, 0.13, 0.09), Basis(), wood.darkened(0.06), S.WOOD, 0.006)
	for x: float in [-0.62, 0.0, 0.62]:
		k.board(Vector3(x, 1.402, -0.72), Vector3(1.47, 0.10, 0.06), Basis(Vector3.UP, PI * 0.5), wood.darkened(0.14), S.WOOD, 0.005)
	for i in 9:
		var c := wood.lerp(Color(0.60, 0.57, 0.52), 0.6 * Kit.h(i, 31)).darkened(0.12 * Kit.h(i, 32))
		k.board(Vector3(0, FLOOR - 0.0225, -1.505 + 0.1975 * i), Vector3(2.38 - 0.03 * Kit.h(i, 33), 0.045, 0.186), Basis(), c, S.WOOD, 0.005, 0, c.lightened(0.06))
	k.box(Vector3(0, FLOOR - 0.0225, -0.715), Vector3(2.38, 0.045, 1.76))
	k.box(Vector3(0, 1.385, 0.06), Vector3(2.07, 0.13, 0.09))
	k.box(Vector3(0, 1.385, -1.50), Vector3(2.07, 0.13, 0.09))
	# the steps
	for i in 4:
		var y := 0.3 * (i + 1)
		var z := 1.415 - 0.36 * i
		var c := wood.darkened(0.1 * Kit.h(i, 41))
		k.board(Vector3(-0.65, y - 0.029, z), Vector3(0.84, 0.058, 0.375), Basis(), c, S.WOOD, 0.007)
		k.box(Vector3(-0.65, y - 0.029, z), Vector3(0.84, 0.058, 0.375))
		k.board(Vector3(-0.65, y + 0.002, z + 0.155), Vector3(0.80, 0.006, 0.040), Basis(), trim, S.PAINT, 0.002, 8)
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(-0.65 + sx * 0.44, 0.735, 0.865)
		var dir := Vector3(0, 1.2, -1.44)
		k.board(c, Vector3(1.80, 0.23, 0.045), Kit.basis_x(dir), trim if look == 0 else wall, S.PAINT, 0.007, 0, BLEACHED)
		k.box(c, Vector3(1.80, 0.23, 0.045), Kit.basis_x(dir))
	# a rail up the steps' outer side
	_post(k, -1.09, 1.36, 0.0, 1.24, 0.065, trim)
	var up := Vector3(0, 1.075, -1.30)
	k.board(Vector3(-1.09, 1.80, 0.71), Vector3(up.length() + 0.06, 0.045, 0.066), Kit.basis_x(up), wall if look == 0 else trim, S.PAINT, 0.010)
	k.board(Vector3(-1.09, 1.47, 0.71), Vector3(up.length() + 0.02, 0.028, 0.054), Kit.basis_x(up), trim, S.PAINT, 0.006)
	k.box(Vector3(-1.09, 1.63, 0.71), Vector3(up.length(), 0.38, 0.05), Kit.basis_x(up))
	# the platform's rail
	for p: Array in [[-1.09, 0.06], [1.09, 0.06], [-0.17, 0.06]]:
		_post(k, p[0], p[1], FLOOR, 2.42, 0.075, trim)
		k.egg(Vector3(p[0], 2.445, p[1]), Vector3(0.040, 0.040, 0.040), 6, 10, BRASS, S.METAL)
	for r: Array in [[Vector3(0.46, 0, 0.06), 1.20, 0.0], [Vector3(1.09, 0, -0.20), 0.46, 1.0], [Vector3(-1.09, 0, -0.20), 0.46, 1.0]]:
		var b := Basis(Vector3.UP, PI * 0.5 * float(r[2]))
		k.board((r[0] as Vector3) + Vector3.UP * 2.355, Vector3(r[1], 0.045, 0.085), b, wall if look == 0 else trim, S.PAINT, 0.010)
		for y: float in [1.68, 1.90, 2.12]:
			k.board((r[0] as Vector3) + Vector3.UP * y, Vector3(r[1], 0.055, 0.028), b, trim, S.PAINT, 0.006)
		k.box((r[0] as Vector3) + Vector3.UP * 1.94, Vector3(r[1], 0.88, 0.05), b)
	# the cabin
	var y1 := 3.53
	for p: Array in [[-1.10, -1.555], [1.10, -1.555], [-1.10, -0.46], [1.10, -0.46], [-0.10, -0.46]]:
		_post(k, p[0], p[1], FLOOR, y1, 0.085, trim)
	_wall(k, Vector2(-1.06, -1.555), Vector2(1.06, -1.555), FLOOR, y1, Vector3.FORWARD, wall)
	_wall(k, Vector2(-0.06, -0.46), Vector2(1.06, -0.46), FLOOR, y1, Vector3.BACK, wall)
	for sx: float in [-1.0, 1.0]:
		_wall(k, Vector2(sx * 1.10, -1.515), Vector2(sx * 1.10, -0.50), FLOOR, y1, Vector3(sx, 0, 0), wall, [0.22, 0.80, 2.28, 2.90])
		for e: Array in [[2.28, 0.035], [2.90, 0.0]]:   # the window's sill and head, and its sides
			k.board(Vector3(sx * 1.11, float(e[0]), -1.005), Vector3(0.68, 0.04, 0.10), Basis(Vector3.UP, PI * 0.5), trim, S.PAINT, 0.007)
		for z: float in [-1.312, -0.698]:
			k.board(Vector3(sx * 1.11, 2.59, z), Vector3(0.58, 0.045, 0.075), Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), trim, S.PAINT, 0.006)
	k.board(Vector3(-0.60, 3.44, -0.46), Vector3(0.93, 0.14, 0.05), Basis(), wall, S.PAINT, 0.006)
	k.box(Vector3(-0.60, 3.44, -0.46), Vector3(0.93, 0.14, 0.05))
	# inside: a locker to sit on
	k.board(Vector3(0, 1.90, -1.36), Vector3(2.08, 0.045, 0.37), Basis(), seat_color(look), S.PAINT, 0.008)
	for i in 6:
		k.board(Vector3(-0.8625 + 0.345 * i, 1.69, -1.21), Vector3(0.38, 0.335, 0.03), Basis(Vector3.BACK, PI * 0.5), wall.darkened(0.05 + 0.05 * Kit.h(i, 52)), S.PAINT, 0.006)
	k.box(Vector3(0, 1.711, -1.36), Vector3(2.08, 0.423, 0.37))
	# the roof: a gable to the front, lapped boards, a red ridge
	var lean := atan2(0.42, 1.20)
	for sx: float in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, -sx * lean)
		for i in 6:
			var u := (i + 0.5) / 6.0
			var c := Vector3(sx * 1.185 * (1.0 - u), 3.545 + 0.42 * u, -0.965)
			k.board(c + b * Vector3(0, 0.012, 0), Vector3(1.278 + 0.012 * (i % 2), 0.026, 0.232), b * Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, sx * 0.055), (roof if i % 2 == 0 else WHITE).darkened(0.06 * Kit.h(i, 61)), S.PAINT, 0.005)
		k.hull([Vector3(sx * 1.19, 3.575, -1.605), Vector3(sx * 1.19, 3.575, -0.325), Vector3(0, 3.985, -1.605), Vector3(0, 3.985, -0.325), Vector3(sx * 1.17, 3.53, -1.605), Vector3(sx * 1.17, 3.53, -0.325), Vector3(0, 3.92, -1.605), Vector3(0, 3.92, -0.325)])
	k.board(Vector3(0, 3.988, -0.965), Vector3(1.31, 0.035, 0.12), Basis(Vector3.UP, PI * 0.5), trim if look == 0 else TEAL, S.PAINT, 0.012)
	k.box(Vector3(0, 3.985, -0.965), Vector3(0.12, 0.04, 1.31))
	for f: Array in [[-0.452, 1.0], [-1.562, -1.0]]:
		var tri := PackedVector2Array([Vector2(-1.13, 3.52), Vector2(1.13, 3.52), Vector2(0.04, 3.925), Vector2(-0.04, 3.925)])
		k.plate(tri, 0.03, Transform3D(Basis(), Vector3(0, 0, f[0])), wall, S.PAINT)
		var fx := Transform3D(Basis(Vector3.UP, 0.0 if f[1] > 0 else PI), Vector3(0, 0, float(f[0]) + 0.016 * float(f[1])))
		k.ring(fx * Vector3(0, 3.79, 0.016), fx.basis * Basis(Vector3.RIGHT, deg_to_rad(68)), 0.105, 0.013, 24, 7, Kit.a(GOLD, 0.7), S.GLOW)
		for sx: float in [-1.0, 1.0]:
			k.plate(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.075, -0.012), Vector2(0.125, 0.03), Vector2(0.140, 0.10), Vector2(0.122, 0.155), Vector2(0.105, 0.09), Vector2(0.075, 0.05), Vector2(0.03, 0.045)] if sx > 0 else [Vector2(-0.03, 0.045), Vector2(-0.075, 0.05), Vector2(-0.105, 0.09), Vector2(-0.122, 0.155), Vector2(-0.140, 0.10), Vector2(-0.125, 0.03), Vector2(-0.075, -0.012), Vector2(-0.03, 0.0)]), 0.016, fx * Transform3D(Basis(), Vector3(0, 3.585, 0.012)), HORN, S.GLOSS)
	# the awning over the front
	var bar := Vector3(0, 3.375, 0.20)
	k.tube([Vector3(-1.06, bar.y, bar.z), Vector3(1.06, bar.y, bar.z)], 0.014, 8, wall, S.GLOSS)
	for sx: float in [-1.0, 1.0]:
		k.tube([Vector3(sx * 1.03, 2.98, -0.40), Vector3(sx * 1.03, bar.y, bar.z)], 0.011, 7, wall, S.GLOSS, 1)
		k.egg(Vector3(sx * 1.075, bar.y, bar.z), Vector3.ONE * 0.022, 5, 8, BRASS, S.METAL)
	for g in 9:
		var c := Kit.a((trim if look == 0 else TEAL) if g % 2 == 0 else WHITE, 0.0)
		var wide := 2.10 / 9.0
		k.sheet(4, 3, func(i: int, j: int) -> Array:
			var t := i / 4.0
			var s := j / 3.0
			return [Vector3(-1.05 + (g + s) * wide, lerpf(3.55, 3.393, t) - 0.030 * sin(PI * t) * (0.7 + 0.3 * sin(PI * s)), lerpf(-0.415, 0.215, t)), c, Vector2(s * wide, t * 0.65), Vector2(minf(s, 1.0 - s) * wide + 0.0001, 1.0)], Vector3.UP, 0, k.cloth)
		k.sheet(2, 6, func(i: int, j: int) -> Array:
			var t := i / 2.0
			var s := j / 6.0
			var deep := 0.060 + 0.055 * sin(PI * s)
			return [Vector3(-1.05 + (g + s) * wide, 3.393 - deep * t, 0.215 + 0.010 * sin(t * PI * 0.5) + 0.006 * t * sin(g * 2.0 + j)), c, Vector2(s * wide, 0.65 + deep * t), Vector2(minf(s, 1.0 - s) * wide + 0.0001, deep * (1.0 - t))], Vector3.BACK, 0, k.cloth)
	k.box(Vector3(0, 3.440, -0.10), Vector3(2.10, 0.03, 0.655), Basis(Vector3.RIGHT, atan2(0.157, 0.63)))
	# the life ring: hung on the wall, minding its own halo
	var lr := Vector3(0.50, 2.62, -0.36)
	var ringed := []
	var rc := []
	for i in 4:
		for e: Array in [[-0.36, WHITE], [0.0, WHITE], [0.36, WHITE], [0.36, RED], [0.65, RED], [0.92, RED], [1.21, RED]]:   # (four bands: a place said twice where the color changes)
			var an := PI * 0.5 * i + PI * 0.25 + float(e[0])
			ringed.append(lr + Vector3(cos(an), sin(an), 0) * 0.215)
			rc.append(e[1])
	k.tube(ringed, 0.062, 10, rc, S.GLOSS, 0, true, Vector3.BACK)
	for i in 4:
		var pts := []
		for j in 7:
			var an := PI * 0.5 * i + PI * 0.25 + PI * 0.5 * j / 6.0 - PI * 0.25 + PI * 0.25
			pts.append(lr + Vector3(cos(an), sin(an), 0) * (0.283 + 0.030 * sin(PI * j / 6.0)) + Vector3(0, 0, 0.012))
		k.tube(pts, 0.0085, 6, HEMP, S.ROPE, 0)
		var a0 := PI * 0.5 * i + PI * 0.25
		k.ring(lr + Vector3(cos(a0), sin(a0), 0) * 0.215, Kit.basis_y(Vector3(-sin(a0), cos(a0), 0)), 0.066, 0.0075, 12, 5, HEMP.lightened(0.15), S.ROUGH)
	k.tube([lr + Vector3(0, 0.27, 0), lr + Vector3(0, 0.42, -0.06)], 0.0085, 6, HEMP, S.ROPE, 0)
	k.egg(lr + Vector3(0, 0.42, -0.055), Vector3(0.022, 0.022, 0.030), 5, 8, BRASS, S.METAL)
	_halo(k, lr + Vector3(0, 0.345, 0.045), 0.125, 0.014, 16.0, Vector3(1, 0, 0.35))
	for sx: float in [-1.0, 1.0]:
		k.tube([lr + Vector3(sx * 0.10, 0.25, 0.01), lr + Vector3(sx * 0.115, 0.345 + sx * 0.005, 0.040)], 0.0035, 4, BRASS, S.METAL, 0)
	k.cyl(lr, 0.28, 0.12, Basis(Vector3.RIGHT, PI * 0.5))
	# the notice board on the rail: two rules
	for i in 4:
		k.board(Vector3(0.46, 1.665 + 0.158 * i, 0.128), Vector3(1.10 + 0.03 * Kit.h(i, 71), 0.026, 0.159), Basis(Vector3.RIGHT, PI * 0.5), CREAM.darkened(0.05 * Kit.h(i, 72)), S.PAINT, 0.005)
	k.box(Vector3(0.46, 1.90, 0.128), Vector3(1.12, 0.63, 0.03))
	for sx: float in [-1.0, 1.0]:
		k.board(Vector3(0.46 + sx * 0.40, 1.90, 0.104), Vector3(0.66, 0.024, 0.06), Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), trim, S.PAINT, 0.005)
	var face := func(y: float) -> Callable: return Kit.flat(Transform3D(Basis(), Vector3(0.46, y, 0.1452)))
	var red := RED if look == 0 else TEAL.darkened(0.25)
	k.words("NO DIVING", face.call(2.055), 0.092, red, {"weight": 0.21, "bounce": 0.35, "wide": 1.1})
	k.words("FROM GRACE", face.call(1.925), 0.092, red, {"weight": 0.21, "bounce": 0.35, "wide": 1.1})
	k.board(Vector3(0.46, 1.888, 0.1445), Vector3(0.82, 0.006, 0.010), Basis(), YELLOW, S.PAINT, 0.001, 32)
	k.words("WINGS ARE NOT A", face.call(1.785), 0.064, NAVY, {"weight": 0.19, "bounce": 0.3, "gap": 0.24})
	k.words("FLOTATION DEVICE", face.call(1.675), 0.064, NAVY, {"weight": 0.19, "bounce": 0.3, "gap": 0.24})
	# who is on duty: along the platform's edge, and big on the back
	k.board(Vector3(0.46, 1.404, 0.172), Vector3(1.40, 0.155, 0.024), Basis(), trim, S.PAINT, 0.006)
	k.words("AFTERLIFEGUARD", Kit.flat(Transform3D(Basis(), Vector3(0.46, 1.360, 0.1882))), 0.088, WHITE if look == 0 else RED, {"weight": 0.21, "bounce": 0.2, "wide": 1.15})
	k.board(Vector3(0, 2.72, -1.592), Vector3(1.94, 0.27, 0.024), Basis(), trim, S.PAINT, 0.007)
	k.words("AFTERLIFEGUARD", Kit.flat(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 2.640, -1.6082))), 0.155, WHITE if look == 0 else RED, {"weight": 0.21, "bounce": 0.4, "wide": 1.05})
	# the flag: on the front corner, a halo sewn on both sides
	var fp := Vector3(1.145, 0, 0.125)
	k.lathe(fp, [[0.016, 1.52], [0.014, 4.14]], 9, wall, S.GLOSS)
	k.lathe(fp, [[0.014, 4.13], [0.026, 4.145], [0.028, 4.16], [0.018, 4.182], [0.0, 4.19]], 10, BRASS, S.METAL)
	for y: float in [1.62, 2.30]:
		k.board(fp + Vector3(-0.025, y, -0.018), Vector3(0.075, 0.03, 0.05), Basis(), BRASS, S.METAL, 0.004)
	var fc: Array = [[RED, WHITE], [YELLOW, TEAL]][look]
	k.sheet(7, 12, func(i: int, j: int) -> Array:
		var u := j / 12.0
		var v := (i if i < 4 else i - 1) / 6.0
		var c: Color = fc[0] if i < 4 else fc[1]
		return [fp + Vector3(-0.0, 4.115 - 0.30 * v - 0.03 * u, 0.012 + 0.50 * u), Kit.a(c, 0.75 * u), Vector2(u * 0.5, v * 0.30), Vector2(minf(v, 1.0 - v) * 0.30 + 0.0001, (1.0 - u) * 0.5 + 0.0001)], Vector3.RIGHT, 0, k.cloth)


static func seat_color(look: int) -> Color:
	return TEAL.lerp(WHITE, 0.15) if look == 0 else YELLOW


# ---------------------------------------------------------------- the resort's sign, the same on both sides

static func _sign(k: Kit, look: int) -> void:
	var hell := look == 1
	var paper := CREAM if not hell else Color(0.12, 0.42, 0.46)
	var inks: Array = [RED, TEAL, Color(0.95, 0.60, 0.13)] if not hell else [CREAM, YELLOW, Color(1.0, 0.52, 0.24)]
	var trunk := Color(0.62, 0.49, 0.35)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 1.86
		var bend := func(p: Vector3) -> Vector3: return p + Vector3(-sx * 0.035 * sin(p.y * 1.05), 0, 0.02 * sin(p.y * 1.7 + sx))
		# a palm's trunk: the stubs of old leaves in rings, each standing out over the next
		var prof := [[0.0, 0.0]]
		for i in 12:
			var y := 2.98 * i / 12.0
			var r := 0.155 - 0.045 * smoothstep(0.0, 0.7, y) - 0.012 * y / 3.0 + 0.028 * exp(-y * 7.0)
			var c := trunk.darkened(0.22 * Kit.h(i, 81 + int(sx)))
			prof.append([r, y, c.darkened(0.25)])
			prof.append([r + 0.017, y + 2.98 / 12.0 * 0.90, c.lightened(0.10)])
		prof.append([0.100, 2.98, trunk])
		prof.append([0.0, 3.0, trunk.darkened(0.3)])
		k.lathe(Vector3(x, 0, 0), prof, 12, trunk, S.WOOD, Basis(), bend)
		k.cyl(Vector3(x - sx * 0.02, 1.5, 0), 0.135, 3.0)
		# leaves cut out of board and painted, and a pair of coconuts
		for i in 7:
			var an := TAU * i / 7.0 + 0.35
			var d := Vector3(cos(an), 0, sin(an))
			var reach := Vector2(0.36 / maxf(absf(d.x), 0.001), 0.33 / maxf(absf(d.z), 0.001))
			var far := minf(0.42, minf(reach.x, reach.y))
			var gr: Color = Color(0.25, 0.55, 0.28).lerp(Color(0.55, 0.68, 0.30), Kit.h(i, 84)) if not hell or sx < 0 else Color(0.62, 0.20, 0.10).lerp(Color(0.86, 0.42, 0.14), Kit.h(i, 84))
			for up: float in [1.0, -1.0]:
				k.sheet(6, 2, func(a: int, b: int) -> Array:
					var t := a / 6.0
					var s := b - 1.0
					var w := 0.085 * pow(sin(PI * clampf(t * 0.93 + 0.07, 0.0, 1.0)), 0.7) * (1.0 - 0.25 * float(a % 2))
					var mid := bend.call(Vector3(0, 2.985, 0)) as Vector3 + d * far * t + Vector3.UP * (0.13 * sin(t * 2.6) - 0.16 * t * t)
					return [Vector3(x, 0, 0) + mid + d.cross(Vector3.UP) * s * w - Vector3.UP * (0.045 * absf(s) * w / 0.085 + (0.0 if up > 0 or b != 1 else 0.14 * w)), Kit.a(gr.darkened(0.0 if b == 1 else 0.12), 0.55), Vector2(t * 0.4, s * w)], Vector3.UP * up, S.PAINT)
		for i in 2:
			k.egg(Vector3(x - sx * 0.09 + (i - 0.5) * 0.10, 2.90 - 0.03 * i, 0.10 if i == 0 else -0.10), Vector3(0.058, 0.064, 0.058), 5, 7, Color(0.42, 0.27, 0.15), S.ROUGH, Basis(), 0.04)
		# rope round the trunk, over the board's ends
		for y: float in [1.88, 2.52]:
			k.wound(bend.call(Vector3(0, y, 0)) * Vector3(1, 0, 1) + Vector3(x, 0, 0), 0.128 if y < 2.0 else 0.119, y, 3, 0.022, 12, HEMP)
		# stones at its foot
		for i in 3:
			var an := TAU * i / 3.0 + sx
			var r := 0.060 + 0.045 * Kit.h(i, 86 + int(sx))
			k.egg(Vector3(x + cos(an) * 0.205, r * 0.70, sin(an) * 0.205), Vector3(r * 1.2, r * 0.62, r), 5, 8, Color(0.72, 0.65, 0.56).darkened(0.2 * Kit.h(i, 87)), S.ROUGH, Basis(Vector3.UP, an), 0.10)
	# one post minds a halo, the other grew horns
	_halo(k, Vector3(-1.875, 3.255, 0), 0.165, 0.021, 13.0, Vector3(0.3, 0, 1))
	for i in 3:
		var an := TAU * i / 3.0 + 0.5
		k.tube([Vector3(-1.86, 2.98, 0), Vector3(-1.875 + cos(an) * 0.155, 3.245 + 0.035 * cos(an) * 0.9, sin(an) * 0.155)], 0.005, 5, BRASS, S.METAL, 0)
	for s2: float in [-1.0, 1.0]:
		k.horn(Vector3(1.85 + s2 * 0.055, 2.99, 0), Vector3(s2, 0, 0), 0.33, 0.045, HORN, 10)
		k.lathe(Vector3(1.85 + s2 * 0.055, 2.985, 0), [[0.056, 0.0], [0.058, 0.018], [0.046, 0.034], [0.040, 0.036]], 12, BRASS, S.METAL)
	# the board: five planks, trimmed top and bottom
	for i in 5:
		var c := paper.darkened(0.06 * Kit.h(i, 91))
		k.board(Vector3(0.02 * (Kit.h(i, 92) - 0.5), 1.835 + 0.2125 * i, 0), Vector3(3.50 + 0.10 * Kit.h(i, 93), 0.2135, 0.050), Basis(), c, S.PAINT, 0.008, 0, BLEACHED)
	k.box(Vector3(0, 2.26, 0), Vector3(3.56, 1.07, 0.06))
	for y: float in [1.752, 2.768]:
		k.board(Vector3(0, y, 0), Vector3(3.44, 0.060, 0.074), Basis(), TEAL if not hell else RED, S.PAINT, 0.010)
	# the sun behind it, in shades: this is a holiday
	for i in 9:
		var an := PI * (i + 0.5) / 9.0
		var d := Vector2(cos(an), sin(an))
		var o := d.orthogonal()
		k.plate(PackedVector2Array([d * 0.36 + o * 0.052, d * 0.36 - o * 0.052, d * (0.60 if i % 2 == 0 else 0.53)]), 0.026, Transform3D(Basis(), Vector3(0, 2.79, 0)), RED if i % 2 == 0 else YELLOW, S.PAINT)
	var disc := PackedVector2Array()
	for i in 21:
		disc.append(Vector2(cos(PI * i / 20.0), sin(PI * i / 20.0)) * 0.375)
	k.box(Vector3(0, 2.95, 0), Vector3(0.62, 0.36, 0.05))
	k.plate(disc, 0.044, Transform3D(Basis(), Vector3(0, 2.785, 0)), YELLOW if not hell else Color(0.98, 0.55, 0.16), S.PAINT)
	for z: float in [1.0, -1.0]:
		var f := Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), Vector3(0, 0, 0))
		for sx: float in [-1.0, 1.0]:
			k.plate(PackedVector2Array([Vector2(-0.085, 0.045), Vector2(0.085, 0.045), Vector2(0.080, -0.015), Vector2(0.045, -0.055), Vector2(-0.035, -0.055), Vector2(-0.075, -0.015)]), 0.020, f * Transform3D(Basis(), Vector3(sx * 0.105, 2.955, 0.030)), Color(0.07, 0.08, 0.10), S.GLOSS)
		k.plate(PackedVector2Array([Vector2(-0.20, 0.0), Vector2(0.20, 0.0), Vector2(0.20, 0.022), Vector2(-0.20, 0.022)]), 0.016, f * Transform3D(Basis(), Vector3(0, 2.982, 0.028)), Color(0.07, 0.08, 0.10), S.GLOSS)
		var grin := func(u: float, v: float, w: float) -> Array: return [f * Vector3(u, v, 0.0262 + w), f.basis.z]
		k._stroke(PackedVector2Array([Vector2(-0.10, 2.868), Vector2(-0.055, 2.846), Vector2(0.0, 2.838), Vector2(0.055, 2.846), Vector2(0.115, 2.878)]), false, 0.016, 0.0, 0.0, grin, Color(0.55, 0.16, 0.08), S.GLOSS)
		# the words
		var on := func(y: float) -> Callable: return Kit.flat(f * Transform3D(Basis(), Vector3(0, y, 0.0292)))
		var dark := Color(0.12, 0.20, 0.25) if not hell else Color(0.05, 0.13, 0.16)
		k.words("THE LAST", on.call(2.415), 0.245, inks[0], {"weight": 0.25, "wide": 1.12, "gap": 0.30, "bounce": 0.8, "raise": 0.016, "cols": [inks[1], inks[1], inks[1], inks[0]], "shadow": [dark, 0.012, -0.014]})
		k.words("RESORT", on.call(1.845), 0.445, inks[0], {"weight": 0.27, "wide": 1.18, "gap": 0.31, "bounce": 0.8, "raise": 0.022, "cols": inks, "shadow": [dark, 0.018, -0.020]})
		for sx: float in [-1.0, 1.0]:   # a flourish on either side of the small line
			var wave := PackedVector2Array()
			for i in 11:
				wave.append(Vector2(sx * (1.04 + 0.52 * i / 10.0), 2.535 + 0.034 * sin(TAU * i / 10.0)))
			k._stroke(wave, false, 0.026, 0.0, 0.0, on.call(0.0), inks[2], S.GLOSS)
	# the little board that hangs under it
	for sx: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.tube([Vector3(sx * 0.98, 1.735, z * 0.020), Vector3(sx * 0.98, 1.60, z * 0.030), Vector3(sx * 0.98, 1.49, z * 0.030)], 0.010, 5, HEMP, S.ROPE, 0)
			k.egg(Vector3(sx * 0.98, 1.478, z * 0.030), Vector3(0.020, 0.018, 0.016), 4, 6, HEMP.darkened(0.1), S.ROUGH)
	for i in 2:
		k.board(Vector3(0.015 * i, 1.225 + 0.205 * i, 0), Vector3(2.36 - 0.05 * i, 0.206, 0.038), Basis(), (TEAL if not hell else Color(0.20, 0.13, 0.13)).darkened(0.07 * i), S.PAINT, 0.007, 0, BLEACHED)
	k.box(Vector3(0, 1.3275, 0), Vector3(2.36, 0.41, 0.044))
	var lines: Array = [["CHECK IN.", "CHECK YOUR SINS."], ["NO REFUNDS", "IN THE AFTERLIFE."]][look]
	for z: float in [0.0, PI]:
		for i in 2:
			k.words(lines[i], Kit.flat(Transform3D(Basis(Vector3.UP, z), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 1.362 - 0.195 * i, 0.0232))), 0.118, CREAM if i == 1 or hell else YELLOW, {"weight": 0.2, "wide": 1.08, "gap": 0.25, "bounce": 0.5, "first": 1.18})


# ---------------------------------------------------------------- the surfboard rack

# A board standing on its tail: how wide (half) and how thick it is, v 0 the tail to 1 the nose.
static func _plan(what: int, v: float) -> float:
	match what:
		0: return 0.272 * pow(1.0 - pow(absf(v * 2.0 - 1.0), 3.2), 0.5) * lerpf(0.94, 1.0, smoothstep(0.0, 0.5, v)) + (0.10 * (1.0 - smoothstep(0.0, 0.05, v)))
		1: return 0.268 * pow(maxf(1.0 - pow(absf(v - 0.46) / 0.54, 2.6), 0.0), 0.72) * smoothstep(-0.22, 0.12, v) + 0.125 * (1.0 - smoothstep(0.0, 0.16, v))
	return 0.248 * pow(maxf(1.0 - pow(absf(v - 0.44) / 0.56, 2.0), 0.0), 0.82) + 0.075 * (1.0 - smoothstep(0.0, 0.14, v))


static func _surfboard(k: Kit, what: int, foot: Vector3, lean: float) -> void:
	var tall: float = [2.17, 1.72, 1.96][what]
	var back: Color = [WHITE, Color(0.86, 0.24, 0.10), Color(0.99, 0.86, 0.58)][what]
	var xf := Transform3D(Basis(Vector3.RIGHT, -lean), foot)
	var was := k.at
	k.at = k.at * xf
	for s: float in [1.0, -1.0]:
		var keep: float = k._n
		k.sheet(22, 8, func(i: int, j: int) -> Array:
			var v := i / 22.0
			v = 0.5 - 0.5 * cos(PI * v)     # (rows closer at both ends)
			var w := maxf(_plan(what, v), 0.0)
			var c: float = [-1.0, -0.90, -0.66, -0.33, 0.0, 0.33, 0.66, 0.90, 1.0][j]
			var y := v * tall
			if what == 1:
				y += 0.15 * (1.0 - absf(c)) * (1.0 - smoothstep(0.0, 0.13, v))   # the swallow's tail
			var thick := 0.031 * pow(sin(PI * clampf(v * 0.90 + 0.06, 0.0, 1.0)), 0.55) * sqrt(maxf(1.0 - pow(absf(c), 3.0), 0.0))
			var z := s * thick + 0.13 * pow(maxf(v - 0.45, 0.0), 2.0)
			return [Vector3(c * w, y, z), Kit.a(back, 1.0), Vector2(c * w * s, y)], Vector3(0, 0, s), S.SURF)
		for q in range(k.solid.v.size() - 23 * 9, k.solid.v.size()):   # (its number is its painting)
			k.solid.uv2[q].y = float(what)
	for f: float in ([0.0] if what == 0 else [-0.105, 0.105] if what == 1 else [-0.085, 0.0, 0.085]):
		var y := 0.24 if f != 0.0 or what == 0 else 0.13
		var big := 1.3 if what == 0 else 0.85
		k.plate(PackedVector2Array([Vector2(0.0, -0.06) * big, Vector2(0.0, 0.07) * big, Vector2(0.05, 0.035) * big, Vector2(0.115, -0.045) * big, Vector2(0.10, -0.062) * big, Vector2(0.05, -0.045) * big]), 0.009, Transform3D(Basis(Vector3.UP, PI * 0.5 + f * 1.5), Vector3(f, y, -0.018)), [Color(0.95, 0.72, 0.22), Color(0.15, 0.13, 0.15), RED][what], S.GLOSS)
	k.box(Vector3(0, tall * 0.5, 0.004), Vector3(0.50, tall, 0.062))
	k.at = was


static func _rack(k: Kit, look: int) -> void:
	var lean := deg_to_rad(9.0)
	# the box of sand the boards stand in
	for z: float in [-0.13, 0.36]:
		for i in 2:
			k.board(Vector3(0, 0.083 + 0.158 * i, z), Vector3(2.28, 0.155, 0.035), Basis(), (BLEACHED if z < 0 or i == 0 else TEAL).darkened(0.06 * i), S.WOOD if z < 0 or i == 0 else S.PAINT, 0.006, 0, BLEACHED.lightened(0.05))
	for sx: float in [-1.0, 1.0]:
		k.board(Vector3(sx * 1.115, 0.155, 0.115), Vector3(0.455, 0.29, 0.035), Basis(Vector3.UP, PI * 0.5), BLEACHED.darkened(0.08), S.WOOD, 0.006)
	k.sheet(6, 22, func(i: int, j: int) -> Array:
		var x := lerpf(-1.10, 1.10, j / 22.0)
		var z := lerpf(-0.114, 0.344, i / 6.0)
		return [Vector3(x, 0.232 + 0.006 * sin(x * 7.0 + z * 9.0) + 0.004 * sin(x * 17.0 - z * 21.0), z), Color(0.93, 0.83, 0.62), Vector2(x, z)], Vector3.UP, S.ROUGH)
	k.box(Vector3(0, 0.117, 0.115), Vector3(2.28, 0.234, 0.52))
	k.box(Vector3(0, 0.16, 0.36), Vector3(2.28, 0.32, 0.036))
	k.box(Vector3(0, 0.16, -0.13), Vector3(2.28, 0.32, 0.036))
	# the frame: two uprights with their struts, a padded rail, pegs between the boards
	var rz := -0.185
	for sx: float in [-1.0, 1.0]:
		var c := BLEACHED.darkened(0.10 * Kit.h(int(sx) + 3, 95))
		k.lathe(Vector3(sx * 1.10, 0, rz), [[0.0, 0.0], [0.046, 0.0], [0.045, 0.7], [0.041, 1.50], [0.030, 1.525], [0.0, 1.53]], 12, c, S.WOOD)
		k.cyl(Vector3(sx * 1.10, 0.765, rz), 0.045, 1.53)
		var a := Vector3(sx * 1.10, 0.02, -0.41)
		var b := Vector3(sx * 1.10, 1.02, rz)
		k.tube([a, b], 0.032, 9, c.darkened(0.08), S.WOOD, 1)
		k.wound(Vector3(sx * 1.10, 0, rz), 0.043, 1.195, 4, 0.0135, 12, HEMP)
		k.wound(Vector3(sx * 1.10, 0, rz), 0.044, 0.93, 3, 0.0135, 12, HEMP)
	k.lathe(Vector3(-1.10, 1.25, rz + 0.012), [[0.0, 0.0], [0.034, 0.0], [0.034, 2.2], [0.0, 2.2]], 11, BLEACHED.darkened(0.05), S.WOOD, Kit.basis_y(Vector3.RIGHT))
	k.box(Vector3(0, 1.25, rz + 0.012), Vector3(2.2, 0.066, 0.066))
	var there: Array = [0, 1, 2] if look == 0 else [0, 2]
	for i in 3:
		var x := (i - 1) * 0.71
		k.wound(Vector3(x - 0.10, 1.25, rz + 0.012), 0.033, 0.0, 8, 0.0135, 9, HEMP.lightened(0.08), Kit.basis_y(Vector3.RIGHT))
		if i in there:
			var what: int = [0, 1, 2][i]
			_surfboard(k, what, Vector3(x, 0.195, 0.125 if what != 1 else 0.115), lean)
	for x: float in [-1.0, -0.355, 0.355, 1.0]:
		var d := Vector3(0, 0.13, 1.0).normalized()
		k.tube([Vector3(x, 1.25, rz + 0.03), Vector3(x, 1.25, rz + 0.03) + d * 0.24], 0.0155, 8, TEAK, S.VARNISH, 0)
		k.egg(Vector3(x, 1.25, rz + 0.03) + d * 0.245, Vector3.ONE * 0.023, 5, 8, BRASS, S.METAL)
	# the price
	k.words("BOARD RENTAL: CASH OR SOUL", Kit.flat(Transform3D(Basis(), Vector3(0, 0.196, 0.3817))), 0.092, CREAM, {"weight": 0.2, "gap": 0.22, "bounce": 0.35, "first": 1.12})
	# on the posts: a halo, and a tail with a leash hung on it
	_halo(k, Vector3(-1.10, 1.625, rz), 0.078, 0.0105, 13.0)
	for i in 3:
		var an := TAU * i / 3.0
		k.tube([Vector3(-1.10, 1.52, rz), Vector3(-1.10 + cos(an) * 0.073, 1.622, rz + sin(an) * 0.073)], 0.0032, 4, BRASS, S.METAL, 0)
	var tail := []
	for i in 9:
		var t := i / 8.0
		tail.append(Vector3(1.10, 1.44 - 0.12 * sin(t * PI * 0.9) + 0.15 * t * t, rz + 0.03 + 0.20 * t))
	k.tube(tail, [0.017, 0.016, 0.015, 0.0145, 0.013, 0.012, 0.011, 0.010, 0.009], 8, HORN, S.GLOSS)
	k.plate(PackedVector2Array([Vector2(0.0, 0.010), Vector2(-0.010, 0.040), Vector2(0.024, 0.030), Vector2(0.080, 0.0), Vector2(0.024, -0.030), Vector2(-0.010, -0.040), Vector2(0.0, -0.010)]), 0.014, Transform3D(Basis(Vector3(0, 0.9, 0.44).normalized(), Vector3(1, 0, 0), Vector3(0, 0.44, -0.9).normalized()), tail[8]), HORN, S.GLOSS)
	for j in 3:
		var loop := []
		for i in 14:
			var an := TAU * i / 14.0
			loop.append(Vector3(1.10 + sin(an) * (0.035 + 0.008 * j), 1.345 - 0.10 - 0.012 * j - cos(an) * -(0.10 + 0.012 * j), rz + 0.105 + 0.017 * j))
		k.tube(loop, 0.0068, 6, TEAL if j != 1 else TEAL.lightened(0.2), S.GLOSS, 0, true)
	if look == 1:   # a tag on the empty place
		var tx := 0.0
		k.tube([Vector3(tx - 0.10, 1.215, rz + 0.055), Vector3(tx, 1.10, rz + 0.075), Vector3(tx + 0.10, 1.215, rz + 0.055)], 0.0045, 5, HEMP, S.ROPE, 0)
		k.board(Vector3(tx, 1.005, rz + 0.075), Vector3(0.42, 0.20, 0.018), Basis(), CREAM, S.PAINT, 0.005)
		for i in 2:
			k.words(["GONE", "UNDER"][i], Kit.flat(Transform3D(Basis(), Vector3(tx, 1.018 - 0.088 * i, rz + 0.0882))), 0.066, [RED, NAVY][i], {"weight": 0.21, "bounce": 0.4, "wide": 1.1})
