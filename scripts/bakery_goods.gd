# The bakery's goods and kit, drawn into the building's dressing (bakery.gd) and into some of its props
# (bakery_props.gd): every cake, pastry and loaf behind its glass, the till, the bread in the oven, the tools.
# Each takes the SurfaceTool(s) to draw into (bakery.gd's buckets: food, china, steel...) and where to put it.
# Food colours carry what they are made of in ALPHA (bakery_props.gd's FOOD_SHADER reads it).
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const ICING := 1.0     # buttercream, fondant (soft, sugary, not shiny)
const GLAZE := 0.875   # poured glaze, ganache (a wet sheen)
const SPONGE := 0.75
const CRUST := 0.5
const GLOSS := 0.25
const MATT := 0.0

const GOLD := Color(0.86, 0.68, 0.3)
const WHITE := Color(0.97, 0.97, 0.95)
const CHOC := Color(0.3, 0.16, 0.09)
const SPRINKLES := [Color(0.95, 0.3, 0.45, GLOSS), Color(0.98, 0.82, 0.2, GLOSS), Color(0.3, 0.7, 0.95, GLOSS),
		Color(0.45, 0.85, 0.4, GLOSS), Color(0.98, 0.97, 0.94, GLOSS), Color(0.75, 0.45, 0.95, GLOSS)]


static func _c(r: float, g: float, b: float, a: float) -> Color:
	return Color(r, g, b, a)


static func _k(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


# ---------------------------------------------------------------- shapes (each through a transform)

# Turned round local y: prof = [[r, y], ...]. col: a Color, or colf(band, sector); radf(ring, point) scales a
# ring's radius at one point (pleats, piped ridges); twist turns each ring on from the last (a swirl).
static func _rev(st: SurfaceTool, xf: Transform3D, prof: Array, n: int, col, radf := Callable(), twist := 0.0) -> void:
	var rings := []
	for i in prof.size():
		var p: Array = prof[i]
		var ring := []
		for j in n:
			var a := TAU * j / n + twist * i
			var r: float = float(p[0]) * (float(radf.call(i, j)) if radf.is_valid() else 1.0)
			ring.append(Vector3(cos(a) * r, float(p[1]), sin(a) * r))
		rings.append(ring)
	P.grp(st)
	for i in prof.size() - 1:
		var r0: float = prof[i][0]
		var r1: float = prof[i + 1][0]
		var dy: float = float(prof[i + 1][1]) - float(prof[i][1])
		for j in n:
			var v00: Vector3 = rings[i][j]
			var v01: Vector3 = rings[i][(j + 1) % n]
			var v10: Vector3 = rings[i + 1][j]
			var v11: Vector3 = rings[i + 1][(j + 1) % n]
			var am := TAU * (j + 0.5) / n + twist * (i + 0.5)
			var out := Vector3(cos(am), 0, sin(am)) * dy + Vector3.UP * -(r1 - r0)
			if out.length() < 0.000001:
				continue
			out = xf.basis * out
			var cc: Color = col.call(i, j) if col is Callable else col
			if r0 < 0.00001:
				CP._tri(st, xf * v00, xf * v10, xf * v11, cc, out)
			elif r1 < 0.00001:
				CP._tri(st, xf * v00, xf * v10, xf * v01, cc, out)
			elif twist != 0.0:
				# (a twisted swirl: split on the short diagonal and wind both halves the same way, the way the whole quad
				# faces: turned one by one to `out`, sheared halves on the tiers turned inside out and the piped tiers
				# showed their insides: the roof sign's cupcakes, Dec 9 sweep)
				var tris := [[v00, v01, v10], [v01, v11, v10]]
				if v00.distance_squared_to(v11) < v01.distance_squared_to(v10):
					tris = [[v00, v01, v11], [v00, v11, v10]]
				var ws := []
				var wsum := Vector3.ZERO
				for t: Array in tris:
					ws.append((t[1] - t[0]).cross(t[2] - t[0]))
					wsum += ws[ws.size() - 1]
				var sg := 1.0 if (xf.basis * wsum).dot(out) > 0.0 else -1.0
				for q in 2:
					CP._tri(st, xf * tris[q][0], xf * tris[q][1], xf * tris[q][2], cc, xf.basis * ws[q] * sg)
			else:
				CP._quad(st, xf * v00, xf * v10, xf * v11, xf * v01, cc, out)
	P.grp0(st)


# An egg round its middle c (half sizes r), lumpy if asked, `top` its colour up top, flat underneath below -flat. (bottom false: no cap under it, for one sat on something)
static func _egg(st: SurfaceTool, xf: Transform3D, c: Vector3, r: Vector3, col: Color, lat := 5, lon := 10, top := Color(-1, 0, 0), lump := 0.0, phase := 0.0, flat := 1.0, bottom := true) -> void:
	if top.r < 0.0:
		top = col
	var pts := []
	for i in lat + 1:
		var t := PI * i / lat
		var row := []
		for j in lon:
			var a := TAU * j / lon
			var k := 1.0 + lump * (sin(a * 3.0 + phase + t * 2.0) * 0.6 + sin(a * 5.0 - phase * 1.7 + t * 3.0) * 0.4) * sin(t)
			row.append(Vector3(cos(a) * sin(t) * r.x * k, maxf(-cos(t), -flat) * r.y, sin(a) * sin(t) * r.z * k))
		pts.append(row)
	P.grp(st)
	for i in lat:
		if i == 0 and not bottom:
			continue
		var cc := col.lerp(top, float(i) / maxf(lat - 1, 1))
		for j in lon:
			var v00: Vector3 = pts[i][j]
			var v01: Vector3 = pts[i][(j + 1) % lon]
			var v10: Vector3 = pts[i + 1][j]
			var v11: Vector3 = pts[i + 1][(j + 1) % lon]
			var out := xf.basis * ((v00 + v11) * 0.5)
			if i == 0:
				CP._tri(st, xf * (c + v00), xf * (c + v10), xf * (c + v11), cc, out)
			elif i == lat - 1:
				CP._tri(st, xf * (c + v00), xf * (c + v10), xf * (c + v01), cc, out)
			else:
				CP._quad(st, xf * (c + v00), xf * (c + v10), xf * (c + v11), xf * (c + v01), cc, out)
	P.grp0(st)


# A tube along pts (radius per point or one for all; colour per point or one), its ends capped. flat squashes it
# across `ref` (a direction at its start); star/nst/twist give it piped ridges.
static func _tube(st: SurfaceTool, pts: Array, radii, col, n := 8, caps := true, flat := 1.0, ref := Vector3.ZERO, star := 0.0, nst := 0, twist := 0.0) -> void:
	var m := pts.size()
	var rings := []
	var tans := []
	var side := ref if ref != Vector3.ZERO else Vector3.RIGHT
	for i in m:
		var t: Vector3
		if i == 0:
			t = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		elif i == m - 1:
			t = ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT)
		side = side.normalized()
		var up := t.cross(side)
		var r: float = float(radii[i]) if radii is Array else float(radii)
		var ring := []
		for j in n:
			var a := TAU * j / n
			var s := 1.0 + star * cos(nst * a + twist * i)
			ring.append((pts[i] as Vector3) + (side * cos(a) * flat + up * sin(a)) * r * s)
		rings.append(ring)
		tans.append(t)
	P.grp(st)
	for i in m - 1:
		var cc: Color = col[i] if col is Array else col
		var mid := ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		for j in n:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var c: Vector3 = rings[i + 1][(j + 1) % n]
			var d: Vector3 = rings[i][(j + 1) % n]
			CP._quad(st, a, b, c, d, cc, (a + c) * 0.5 - mid)
	if caps:
		for e: Array in [[0, -1.0], [m - 1, 1.0]]:
			var i: int = e[0]
			var r: float = float(radii[i]) if radii is Array else float(radii)
			if r < 0.0001:
				continue
			var cc: Color = col[mini(i, m - 2)] if col is Array else col
			P.grp(st)
			for j in n:
				CP._tri(st, pts[i], rings[i][j], rings[i][(j + 1) % n], cc, (tans[i] as Vector3) * float(e[1]))
	P.grp0(st)


# A box (middle c, full size s, turned by bas) through xf; `top` its own colour; no underside unless asked.
static func _box(st: SurfaceTool, xf: Transform3D, c: Vector3, s: Vector3, col: Color, top := Color(-1, 0, 0), bottom := false, bas := Basis()) -> void:
	if top.r < 0.0:
		top = col
	var h := s * 0.5
	var ax := [bas.x, bas.y, bas.z]
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			if i == 1 and sg < 0.0 and not bottom:
				continue
			var n: Vector3 = ax[i] * sg
			var a1: Vector3 = ax[(i + 1) % 3] * h[(i + 1) % 3]
			var a2: Vector3 = ax[(i + 2) % 3] * h[(i + 2) % 3]
			var fc: Vector3 = c + n * h[i]
			var cc := top if (i == 1 and sg > 0.0) else (col if i != 1 else col.darkened(0.15))
			P.grp(st)
			CP._quad(st, xf * (fc - a1 - a2), xf * (fc + a1 - a2), xf * (fc + a1 + a2), xf * (fc - a1 + a2), cc, xf.basis * n)
	P.grp0(st)


# A soft box through xf (kitchen_parts' sb, which only works in place).
static func _sb(st: SurfaceTool, xf: Transform3D, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis()) -> void:
	P.into(st, xf, func(t: SurfaceTool) -> void: P.sb(t, c, s, r, col, bas))


# A picture from the 1024 px atlas on a flat rectangle (centre, half right, half up, facing n) into a UV bucket.
static func _pic(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, n: Vector3, px: Rect2, col := Color.WHITE) -> void:
	var u0 := px.position.x / 1024.0
	var u1 := px.end.x / 1024.0
	var v0 := px.position.y / 1024.0
	var v1 := px.end.y / 1024.0
	_uvt(st, c - right - up, c + right - up, c + right + up, Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0), col, n)
	_uvt(st, c - right - up, c + right + up, c - right + up, Vector2(u0, v1), Vector2(u1, v0), Vector2(u0, v0), col, n)


static func _uvt(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
	for e: Array in [[a, ua], [b, ub], [c, uc]]:
		st.set_color(col)
		st.set_uv(e[1])
		st.add_vertex(e[0])


# A sprinkle: a little rod of sugar lying on a surface.
static func _sprinkle(st: SurfaceTool, xf: Transform3D, at: Vector3, dir: Vector3, col: Color, len := 0.012) -> void:
	var a := xf * (at - dir * len * 0.5)
	var b := xf * (at + dir * len * 0.5)
	var t := (b - a).normalized()
	var u := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := t.cross(u)
	var r := len * 0.18 * xf.basis.get_scale().x
	var ring := []
	for j in 3:
		var ang := TAU * j / 3.0
		ring.append((u * cos(ang) + v * sin(ang)) * r)
	for j in 3:
		var p0: Vector3 = ring[j]
		var p1: Vector3 = ring[(j + 1) % 3]
		CP._quad(st, a + p0, b + p0, b + p1, a + p1, col, p0 + p1)   # (no end caps on a sprinkle a millimetre across...)
	if r > 0.004:   # (...but the roof sign's are centimetres, and open ends showed: Dec 9 sweep)
		CP._tri(st, a + ring[0], a + ring[1], a + ring[2], col, -t)
		CP._tri(st, b + ring[0], b + ring[1], b + ring[2], col, t)


# ---------------------------------------------------------------- cupcakes

# [case colour, its stripe, the baked top, the frosting, how it is piped (0 a tall swirl, 1 a rose, 2 a dome),
# what sits on it]
const CUPS := [
	[Color(0.96, 0.62, 0.74, MATT), Color(0.99, 0.97, 0.94, MATT), Color(0.8, 0.55, 0.28, CRUST), Color(0.98, 0.7, 0.79, ICING), 0, "cherry"],
	[Color(0.88, 0.72, 0.4, GLOSS), Color(0.88, 0.72, 0.4, GLOSS), Color(0.34, 0.19, 0.11, CRUST), Color(0.4, 0.23, 0.14, ICING), 1, "pearls"],
	[Color(0.62, 0.86, 0.78, MATT), Color(0.99, 0.97, 0.94, MATT), Color(0.8, 0.55, 0.28, CRUST), Color(0.97, 0.93, 0.82, ICING), 2, "sprinkles"],
	[Color(0.78, 0.66, 0.92, MATT), Color(0.78, 0.66, 0.92, MATT), Color(0.8, 0.55, 0.28, CRUST), Color(0.82, 0.7, 0.95, ICING), 0, "flower"],
	[Color(0.55, 0.12, 0.14, MATT), Color(0.99, 0.97, 0.94, MATT), Color(0.55, 0.13, 0.12, CRUST), Color(0.98, 0.96, 0.91, ICING), 1, "berry"],
	[Color(0.99, 0.95, 0.75, MATT), Color(0.99, 0.95, 0.75, MATT), Color(0.82, 0.6, 0.3, CRUST), Color(0.99, 0.9, 0.52, ICING), 2, "lemon"],
	[Color(0.46, 0.3, 0.2, MATT), Color(0.46, 0.3, 0.2, MATT), Color(0.34, 0.19, 0.11, CRUST), Color(0.68, 0.9, 0.78, ICING), 0, "choc"],
	[Color(0.62, 0.78, 0.96, MATT), Color(0.99, 0.97, 0.94, MATT), Color(0.8, 0.55, 0.28, CRUST), Color(0.66, 0.82, 0.98, ICING), 1, "macaron"],
]

const SWIRL := [[0.033, 0.052], [0.042, 0.06], [0.041, 0.07], [0.034, 0.079], [0.033, 0.087], [0.024, 0.098], [0.02, 0.105], [0.009, 0.118], [0.0, 0.123]]
const SWIRL_LO := [[0.033, 0.052], [0.043, 0.063], [0.035, 0.078], [0.028, 0.093], [0.012, 0.112], [0.0, 0.12]]
const SWIRL_TINY := [[0.033, 0.052], [0.043, 0.064], [0.032, 0.084], [0.016, 0.106], [0.0, 0.12]]
const ROSE := [[0.033, 0.052], [0.044, 0.058], [0.046, 0.066], [0.04, 0.076], [0.027, 0.084], [0.011, 0.089], [0.0, 0.09]]
const DOME := [[0.033, 0.052], [0.043, 0.058], [0.042, 0.07], [0.032, 0.082], [0.016, 0.089], [0.0, 0.091]]


# A cupcake 12 cm tall (scale it as wanted): a pleated paper case, its baked top, piped buttercream, a topping.
static func cupcake(st: SurfaceTool, xf: Transform3D, v: int, n := 12, lip := false) -> void:
	var cu: Array = CUPS[posmod(v, CUPS.size())]
	var la: Color = cu[0]
	var lb: Color = cu[1]
	var nn := maxi(8, n + n % 2)
	# (a small one, n < 20, stands on something: no floor to its case and no turned foot, and its baked top only where it shows
	# round the frosting; the frosting hides the middle)
	var small := n < 20
	var pleat := 1 if small else 2
	# (lip: the paper turns over its rim and down inside, for a big one seen from above: between the rim and the cake's
	# overhang the inside of the case showed, see-through: the roof sign's, Dec 9 sweep)
	var case_prof: Array = [[0.03, 0.0], [0.0405, 0.044]] if small else [[0.0, 0.0], [0.03, 0.0], [0.0305, 0.002], [0.0405, 0.044]]
	if lip:
		case_prof = case_prof + [[0.039, 0.0446], [0.0375, 0.04]]
	_rev(st, xf, case_prof, nn,
			func(_i: int, j: int) -> Color: return la if (j / 2) % 2 == 0 else lb,
			func(i: int, j: int) -> float: return 1.0 + ((0.05 if j % 2 == 0 else -0.05) if i >= pleat else 0.0))
	var top: Color = cu[2]
	_rev(st, xf, [[0.03, 0.04], [0.0435, 0.047], [0.04, 0.056], [0.0, 0.058]] if small else [[0.03, 0.04], [0.0435, 0.047], [0.04, 0.056], [0.02, 0.062], [0.0, 0.063]], nn, top)
	var style: int = cu[4]
	var prof: Array = [SWIRL if n >= 14 else (SWIRL_LO if n >= 10 else SWIRL_TINY), ROSE, DOME][style]
	var few := n < 10
	var fc: Color = cu[3]
	var last := prof.size() - 1
	if style == 2:
		_rev(st, xf, prof, nn, fc)
	else:
		var nst := 8 if n >= 20 else (6 if n >= 12 else (5 if n >= 10 else 4))
		var nf := nst * 3
		_rev(st, xf, prof, nf, fc, func(i: int, j: int) -> float:
			return 1.0 + (0.12 * cos(TAU * nst * j / nf) if i > 0 and i < last else 0.0), 0.42 if style == 0 else 0.9)
	var ytop: float = prof[last][1]
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + v * 7
	match String(cu[5]):
		"cherry":
			_egg(st, xf, Vector3(0, ytop + 0.008, 0), Vector3(0.012, 0.011, 0.012), _c(0.72, 0.03, 0.08, GLOSS), 3 if few else 4, 6 if few else 8)
			_tube(st, [xf * Vector3(0, ytop + 0.017, 0), xf * Vector3(0.004, ytop + 0.03, 0.002), xf * Vector3(0.012, ytop + 0.038, 0.0)], 0.0013 * xf.basis.get_scale().x, _c(0.35, 0.4, 0.15, MATT), 4)
			for i in (0 if few else 6):
				_sprinkle_on(st, xf, prof, rng, SPRINKLES[i % SPRINKLES.size()])
		"sprinkles":
			for i in (6 if few else 14):
				_sprinkle_on(st, xf, prof, rng, SPRINKLES[i % SPRINKLES.size()])
		"pearls":
			for i in (3 if few else 6):
				var a := TAU * i / (3.0 if few else 6.0)
				var ri := 2 + (i % 2)
				var p: Array = prof[ri]
				_egg(st, xf, Vector3(cos(a) * float(p[0]) * 1.05, float(p[1]), sin(a) * float(p[0]) * 1.05), Vector3.ONE * 0.0045, _c(0.92, 0.82, 0.55, GLOSS), 2 if few else 3, 5 if few else 6)
			_egg(st, xf, Vector3(0, ytop + 0.003, 0), Vector3.ONE * 0.006, _c(0.92, 0.82, 0.55, GLOSS), 2 if few else 3, 5 if few else 6)
		"flower":
			for i in 5:
				var a := TAU * i / 5.0
				_egg(st, xf, Vector3(cos(a) * 0.008, ytop + 0.002, sin(a) * 0.008), Vector3(0.008, 0.003, 0.008), _c(0.99, 0.97, 0.95, ICING), 2 if few else 3, 6 if few else 7)
			_egg(st, xf, Vector3(0, ytop + 0.004, 0), Vector3.ONE * 0.004, _c(0.99, 0.82, 0.25, GLOSS), 2 if few else 3, 5 if few else 6)
		"berry":
			_egg(st, xf, Vector3(0, ytop + 0.007, 0), Vector3(0.01, 0.012, 0.01), _c(0.86, 0.15, 0.3, GLOSS), 3 if few else 4, 6 if few else 8, Color(-1, 0, 0), 0.25, float(v))
			_egg(st, xf, Vector3(0.004, ytop + 0.004, 0.012), Vector3(0.007, 0.002, 0.004), _c(0.3, 0.6, 0.2, GLOSS), 2 if few else 3, 5 if few else 6)
		"lemon":
			var b := Basis(Vector3.RIGHT, 1.2)
			_rev(st, Transform3D(xf.basis * b, xf * Vector3(0, ytop + 0.004, 0)), [[0.0, -0.002], [0.016, -0.002], [0.017, 0.0], [0.016, 0.002], [0.0, 0.002]], 7 if few else 10,
					func(i: int, _j: int) -> Color: return _c(0.99, 0.86, 0.3, GLOSS) if i == 1 or i == 2 else _c(0.99, 0.95, 0.7, GLOSS))
			for i in (0 if few else 6):
				_sprinkle_on(st, xf, prof, rng, _c(0.99, 0.97, 0.9, GLOSS))
		"choc":
			_box(st, xf, Vector3(0.0, ytop - 0.002, 0.0), Vector3(0.028, 0.03, 0.003), CHOC.lightened(0.05), CHOC.lightened(0.1), true, Basis(Vector3.FORWARD, 0.35) * Basis(Vector3.UP, 0.5))
			for i in (0 if few else 5):
				_sprinkle_on(st, xf, prof, rng, _c(0.3, 0.17, 0.1, GLOSS))
		"macaron":
			macaron(st, Transform3D(xf.basis * Basis(Vector3.RIGHT, 1.1).scaled(Vector3.ONE * 0.45), xf * Vector3(0, ytop - 0.004, -0.004)), _c(0.98, 0.72, 0.8, CRUST), _c(0.99, 0.95, 0.9, ICING), 1)


# A sprinkle somewhere on a piped frosting (its profile), lying along it.
static func _sprinkle_on(st: SurfaceTool, xf: Transform3D, prof: Array, rng: RandomNumberGenerator, col: Color) -> void:
	var i := rng.randi_range(1, prof.size() - 3)
	var f := rng.randf()
	var p0: Array = prof[i]
	var p1: Array = prof[i + 1]
	var r := lerpf(float(p0[0]), float(p1[0]), f) * 1.08 + 0.0015
	var y := lerpf(float(p0[1]), float(p1[1]), f)
	var a := rng.randf() * TAU
	var dir := Vector3(-sin(a), rng.randf_range(-0.6, 0.6), cos(a)).normalized()
	_sprinkle(st, xf, Vector3(cos(a) * r, y, sin(a) * r), dir, col, 0.011)


# A macaron standing on its back (its axis local y): two shells with their frilly feet, a filling between.
# lod 0 for close up, 1 for one in a crowd; back false leaves out the flat of a crowd one's back (stuck on something).
static func macaron(st: SurfaceTool, xf: Transform3D, shell: Color, fill: Color, lod := 0, back := true) -> void:
	var foot := shell.lightened(0.12)
	if lod > 0:
		_rev(st, xf, ([[0.0, 0.0]] if back else []) + [[0.028, 0.0], [0.0345, 0.006], [0.03, 0.012], [0.0345, 0.018], [0.028, 0.026], [0.0, 0.029]], 7,
				func(i: int, _j: int) -> Color: return fill if i + (0 if back else 1) == 2 or i + (0 if back else 1) == 3 else shell)
		return
	var prof := [[0.0, 0.0], [0.024, 0.0], [0.032, 0.002], [0.0345, 0.0055], [0.034, 0.009], [0.0305, 0.0095], [0.0315, 0.0125], [0.0305, 0.0155],
			[0.034, 0.016], [0.0345, 0.0195], [0.032, 0.023], [0.024, 0.0275], [0.012, 0.0295], [0.0, 0.03]]
	_rev(st, xf, prof, 9, func(i: int, _j: int) -> Color:
		if i == 3 or i == 8:
			return foot
		if i >= 4 and i <= 7:
			return fill
		return shell, func(i: int, j: int) -> float: return 1.0 + (0.035 * (1.0 if j % 2 == 0 else -1.0) if i == 3 or i == 4 or i == 8 or i == 9 else 0.0))


# ---------------------------------------------------------------- the case's goods

# A china tray (centre on the deck, full size).
static func tray(st: SurfaceTool, c: Vector3, w: float, d: float) -> void:
	var hx := w * 0.5
	var hz := d * 0.5
	var o := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var i := [Vector3(-hx + 0.012, 0, -hz + 0.012), Vector3(hx - 0.012, 0, -hz + 0.012), Vector3(hx - 0.012, 0, hz - 0.012), Vector3(-hx + 0.012, 0, hz - 0.012)]
	var y0 := c.y + 0.006
	var y1 := c.y + 0.016
	var y2 := c.y + 0.012
	P.grp(st)
	CP._quad(st, c + (i[0] as Vector3) + Vector3(0, y2 - c.y, 0), c + (i[1] as Vector3) + Vector3(0, y2 - c.y, 0), c + (i[2] as Vector3) + Vector3(0, y2 - c.y, 0), c + (i[3] as Vector3) + Vector3(0, y2 - c.y, 0), Color(0.99, 0.94, 0.95), Vector3.UP)
	for f in 4:
		var g := (f + 1) % 4
		var oa: Vector3 = c + (o[f] as Vector3)
		var ob: Vector3 = c + (o[g] as Vector3)
		var ia: Vector3 = c + (i[f] as Vector3)
		var ib: Vector3 = c + (i[g] as Vector3)
		var out := ((o[f] as Vector3) + (o[g] as Vector3)) * 0.5
		P.grp(st)
		CP._quad(st, Vector3(oa.x, c.y, oa.z), Vector3(ob.x, c.y, ob.z), Vector3(ob.x, y0, ob.z), Vector3(oa.x, y0, oa.z), WHITE, out)
		P.grp(st)
		CP._quad(st, Vector3(oa.x, y0, oa.z), Vector3(ob.x, y0, ob.z), Vector3(ib.x, y1, ib.z), Vector3(ia.x, y1, ia.z), WHITE, out + Vector3.UP * 0.5)
		CP._quad(st, Vector3(ia.x, y1, ia.z), Vector3(ib.x, y1, ib.z), Vector3(ib.x, y2, ib.z), Vector3(ia.x, y2, ia.z), WHITE.darkened(0.02), -out + Vector3.UP * 0.2)
	P.grp0(st)


# A group of one kind of goodie on its tray (c: the tray's top, w x d the room on it), several of them.
# seed: anything, to vary them.
static func group(st: SurfaceTool, kind: String, c: Vector3, w: float, d: float, seed: float) -> void:
	var s := int(absf(seed) * 100.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var y := c.y + 0.001
	var grid := func(nx: int, nz: int) -> Array:
		var out := []
		for i in nx:
			for j in nz:
				out.append(Vector3(c.x + (i - (nx - 1) * 0.5) * w / nx, y, c.z + (j - (nz - 1) * 0.5) * d / nz))
		return out
	match kind:
		"cupcake":
			var at: Array = _three(c, y, w, d)
			for i in at.size():
				cupcake(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.75), at[i]), [0, 3, 6][i], 12)
		"tart":
			for p: Vector3 in _three(c, y, w, d):
				tart(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.4), p), rng.randi())
		"eclair":
			var cols := [_c(0.28, 0.15, 0.08, GLAZE), _c(0.62, 0.42, 0.26, GLAZE), _c(0.97, 0.72, 0.8, GLAZE)]
			var at: Array = grid.call(1, 3)
			for i in at.size():
				eclair(st, Transform3D(Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.1, 0.1)).scaled(Vector3.ONE * 1.5), (at[i] as Vector3) + Vector3(0.03 * (i - 1), 0, 0)), cols[i], i)
		"slice":
			var at: Array = _three(c, y, w, d)
			for i in at.size():
				slice(st, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * 1.2), (at[i] as Vector3) + Vector3(0, 0, -0.06)), i % 2)
		"bar":
			for p: Vector3 in grid.call(3, 2):
				lemon_bar(st, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)).scaled(Vector3.ONE * 1.3), p))
		"donut":
			var glazes := [_c(0.97, 0.62, 0.74, GLAZE), _c(0.3, 0.16, 0.09, GLAZE), _c(0.98, 0.95, 0.88, GLAZE)]
			var at: Array = _three(c, y, w, d)
			for i in at.size():
				donut(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at[i]), 0.095, glazes[i % 3], i != 1, i, 7, 11)
		"croissant":
			for p: Vector3 in _three(c, y, w, d):
				croissant(st, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * 1.45), p))
		"roll":
			for p: Vector3 in _three(c, y, w, d):
				cinnamon_roll(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.4), p))
		"puff":
			for p: Vector3 in _three(c, y, w, d):
				cream_puff(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.6), p))
		"macaron":
			var shells := [[_c(0.97, 0.66, 0.76, CRUST), _c(0.98, 0.93, 0.9, ICING)], [_c(0.72, 0.88, 0.62, CRUST), _c(0.98, 0.95, 0.88, ICING)],
					[_c(0.8, 0.7, 0.95, CRUST), _c(0.4, 0.22, 0.14, GLAZE)], [_c(0.99, 0.88, 0.52, CRUST), _c(0.99, 0.96, 0.85, ICING)]]
			var at: Array = [Vector3(c.x - w * 0.22, y, c.z - d * 0.25), Vector3(c.x + w * 0.22, y, c.z - d * 0.25), Vector3(c.x - w * 0.22, y, c.z + d * 0.25), Vector3(c.x + w * 0.22, y, c.z + d * 0.25)]
			for i in at.size():
				var sh: Array = shells[(i + s) % shells.size()]
				var p: Vector3 = at[i]
				macaron(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, 0.3).scaled(Vector3.ONE * 1.6), p + Vector3(0, 0.012, 0)), sh[0], sh[1])


# Three of a kind on a tray: two at the back, one in front.
static func _three(c: Vector3, y: float, w: float, d: float) -> Array:
	return [Vector3(c.x - w * 0.24, y, c.z - d * 0.22), Vector3(c.x + w * 0.24, y, c.z - d * 0.22), Vector3(c.x, y, c.z + d * 0.24)]


# A fruit tart: a fluted pastry shell, vanilla custard, strawberries, blueberries and a slice of kiwi, glazed.
static func tart(st: SurfaceTool, xf: Transform3D, seed: int) -> void:
	var shell := _c(0.86, 0.62, 0.32, CRUST)
	var cust := _c(0.99, 0.9, 0.62, ICING)
	_rev(st, xf, [[0.0, 0.0], [0.05, 0.0], [0.058, 0.004], [0.064, 0.022], [0.059, 0.027], [0.054, 0.024], [0.0, 0.025]], 16,
			func(i: int, _j: int) -> Color: return cust if i >= 5 else shell,
			func(i: int, j: int) -> float: return 1.0 + ((0.045 if j % 2 == 0 else -0.01) if i >= 2 and i <= 4 else 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_rev(st, Transform3D(xf.basis * Basis(Vector3.RIGHT, 0.25), xf * Vector3(0.0, 0.03, 0.0)), [[0.0, -0.002], [0.019, -0.002], [0.02, 0.0], [0.019, 0.002], [0.0, 0.003]], 9,
			func(i: int, _j: int) -> Color: return _c(0.55, 0.75, 0.25, GLOSS) if i == 1 or i == 2 else (_c(0.75, 0.86, 0.45, GLOSS) if i == 0 else _c(0.45, 0.68, 0.2, GLOSS)))
	for i in 2:
		var a := PI * i + 0.6
		var bas := Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, 0.5)
		_egg(st, Transform3D(xf.basis * bas, xf * Vector3(cos(a) * 0.036, 0.034, sin(a) * 0.036)), Vector3.ZERO, Vector3(0.016, 0.009, 0.013), _c(0.85, 0.1, 0.14, GLOSS), 3, 7, _c(0.95, 0.55, 0.5, GLOSS))
	for i in 4:
		var a := TAU * i / 4.0 + 0.2
		_egg(st, xf, Vector3(cos(a) * 0.042, 0.031, sin(a) * 0.042) + Vector3(rng.randf_range(-0.004, 0.004), 0, rng.randf_range(-0.004, 0.004)), Vector3.ONE * 0.0075, _c(0.2, 0.22, 0.45, GLOSS), 3, 5)


# An eclair: a long choux finger, glazed on top, a drizzle of white across it.
static func eclair(st: SurfaceTool, xf: Transform3D, glaze: Color, seed: int) -> void:
	_egg(st, xf, Vector3(0, 0.02, 0), Vector3(0.025, 0.02, 0.085), _c(0.8, 0.55, 0.28, CRUST), 5, 12, _c(0.72, 0.45, 0.2, CRUST), 0.05, float(seed), 0.8)
	_egg(st, xf, Vector3(0, 0.027, 0), Vector3(0.0235, 0.0145, 0.08), glaze, 4, 12, glaze.lightened(0.04), 0.0, 0.0, 0.2)
	var pts := []
	for i in 7:
		var z := -0.06 + i * 0.02
		var x := (0.017 if i % 2 == 0 else -0.017)
		pts.append(xf * Vector3(x, 0.0415 - absf(x) * 0.35, z))
	_tube(st, pts, 0.0016, _c(0.98, 0.96, 0.92, ICING), 4)


# A wedge of layer cake, its point to the front (+z): layers of sponge and cream, iced round the back, a rosette.
static func slice(st: SurfaceTool, xf: Transform3D, kind: int) -> void:
	var sp := _c(0.36, 0.2, 0.12, SPONGE) if kind == 0 else _c(0.96, 0.84, 0.58, SPONGE)
	var cr := _c(0.97, 0.93, 0.86, ICING) if kind == 0 else _c(0.97, 0.68, 0.76, ICING)
	var ice := _c(0.3, 0.16, 0.09, GLAZE) if kind == 0 else _c(0.98, 0.96, 0.92, ICING)
	var layers := [[sp, 0.03], [cr, 0.01], [sp, 0.03], [cr, 0.01], [sp, 0.03], [ice, 0.008]]
	var rr := 0.13
	var half := 0.38
	var segs := 5
	var arc := func(k: int, y: float) -> Vector3:
		var a := lerpf(-half, half, float(k) / segs)
		return Vector3(sin(a) * rr, y, -cos(a) * rr + rr * 0.55)
	var tip := func(y: float) -> Vector3: return Vector3(0, y, rr * 0.55)
	var y := 0.0
	P.grp(st)
	for L: Array in layers:
		var col: Color = L[0]
		var y1: float = y + float(L[1])
		for sd: int in [0, segs]:   # the two cut faces
			var e0: Vector3 = arc.call(sd, y)
			var e1: Vector3 = arc.call(sd, y1)
			var out := (e0 - (tip.call(y) as Vector3)).cross(Vector3.UP) * (-1.0 if sd == 0 else 1.0)
			CP._quad(st, xf * (tip.call(y) as Vector3), xf * e0, xf * e1, xf * (tip.call(y1) as Vector3), col, xf.basis * out)
		for k in segs:   # the iced back
			var a0: Vector3 = arc.call(k, y)
			var a1: Vector3 = arc.call(k + 1, y)
			var b1: Vector3 = arc.call(k + 1, y1)
			var b0: Vector3 = arc.call(k, y1)
			CP._quad(st, xf * a0, xf * a1, xf * b1, xf * b0, ice if kind == 0 else _c(0.98, 0.96, 0.92, ICING), xf.basis * ((a0 + a1) * 0.5 - Vector3(0, y, rr * 0.55)))
		y = y1
	for k in segs:
		CP._tri(st, xf * (tip.call(y) as Vector3), xf * (arc.call(k, y) as Vector3), xf * (arc.call(k + 1, y) as Vector3), ice, xf.basis * Vector3.UP)
	P.grp0(st)
	# a rosette on the back of the top and a berry on it
	var rp := Vector3(0, y, -rr * 0.25)
	_rev(st, Transform3D(xf.basis, xf * rp), [[0.012, -0.003], [0.02, 0.004], [0.017, 0.013], [0.008, 0.02], [0.0, 0.022]], 15, cr if kind == 1 else _c(0.97, 0.93, 0.86, ICING),
			func(i: int, j: int) -> float: return 1.0 + (0.14 * cos(TAU * 5.0 * j / 15.0) if i > 0 and i < 4 else 0.0), 0.8)
	if kind == 0:
		_egg(st, xf, rp + Vector3(0, 0.026, 0), Vector3(0.009, 0.009, 0.009), _c(0.72, 0.03, 0.08, GLOSS), 4, 8)
	else:
		_egg(st, xf, rp + Vector3(0, 0.026, 0), Vector3(0.011, 0.012, 0.011), _c(0.85, 0.1, 0.14, GLOSS), 4, 8, _c(0.3, 0.55, 0.2, GLOSS))


# A lemon bar: shortbread under lemon curd, dusted with sugar.
static func lemon_bar(st: SurfaceTool, xf: Transform3D) -> void:
	_box(st, xf, Vector3(0, 0.011, 0), Vector3(0.08, 0.022, 0.08), _c(0.9, 0.7, 0.42, CRUST))
	_box(st, xf, Vector3(0, 0.0335, 0), Vector3(0.08, 0.023, 0.08), _c(0.99, 0.85, 0.32, GLOSS), _c(0.99, 0.96, 0.86, MATT))


# A donut lying flat (its underside at y = 0): ring radius r, glaze over its top with drips down its outside, a
# lip where the glaze ends. tube x sides as round as needed.
static func donut(st: SurfaceTool, xf: Transform3D, r: float, glaze: Color, sprinkled: bool, seed: int, tube := 10, sides := 20) -> void:
	var small := r * 0.42
	var big := r - small
	var dough := _c(0.82, 0.55, 0.28, CRUST)
	var g := small * 0.09
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed
	var phase := rng.randf() * TAU
	var glazed := func(i: int, j: int) -> bool:   # (quad i round the tube from the bottom, j round the ring)
		var t := -PI * 0.5 + TAU * (i + 0.5) / tube
		var a := TAU * (j + 0.5) / sides
		var drip := 0.2 + 0.55 * pow(maxf(0.0, sin(a * 3.0 + phase) * sin(a * 5.0 + phase * 2.0)), 2.0)
		return t > -drip and t < PI + 0.3
	var pt := func(i: int, j: int, lift: float) -> Vector3:
		var t := -PI * 0.5 + TAU * i / tube
		var a := TAU * j / sides
		var rad := small + lift
		return Vector3(cos(a) * (big + cos(t) * rad), small + sin(t) * rad, sin(a) * (big + cos(t) * rad))
	var mid := func(j: float) -> Vector3:
		var a := TAU * j / sides
		return Vector3(cos(a) * big, small, sin(a) * big)
	P.grp(st)
	for i in tube:
		for j in sides:
			var on: bool = glazed.call(i, j)
			var lift := g if on else 0.0
			var v00: Vector3 = pt.call(i, j, lift)
			var v01: Vector3 = pt.call(i, j + 1, lift)
			var v10: Vector3 = pt.call(i + 1, j, lift)
			var v11: Vector3 = pt.call(i + 1, j + 1, lift)
			CP._quad(st, xf * v00, xf * v10, xf * v11, xf * v01, glaze if on else dough, xf.basis * ((v00 + v11) * 0.5 - (mid.call(j + 0.5) as Vector3)))
			if not on:
				continue
			# the glaze's edge: a lip down to the dough wherever the next quad is bare
			for e: Array in [[i - 1, j, 0], [i + 1, j, 1], [i, j - 1, 2], [i, j + 1, 3]]:
				if glazed.call(posmod(e[0], tube), posmod(e[1], sides)):
					continue
				var a0: Vector3
				var a1: Vector3
				var ends: Array = [[Vector3(i, j, 0), Vector3(i, j + 1, 0)], [Vector3(i + 1, j, 0), Vector3(i + 1, j + 1, 0)],
						[Vector3(i, j, 0), Vector3(i + 1, j, 0)], [Vector3(i, j + 1, 0), Vector3(i + 1, j + 1, 0)]][int(e[2])]
				a0 = ends[0]
				a1 = ends[1]
				var p0: Vector3 = pt.call(int(a0.x), int(a0.y), 0.0)
				var p1: Vector3 = pt.call(int(a1.x), int(a1.y), 0.0)
				var q0: Vector3 = pt.call(int(a0.x), int(a0.y), g)
				var q1: Vector3 = pt.call(int(a1.x), int(a1.y), g)
				var cen := (v00 + v11) * 0.5
				CP._quad(st, xf * p0, xf * p1, xf * q1, xf * q0, glaze.darkened(0.06), xf.basis * ((p0 + p1) * 0.5 - cen))
	P.grp0(st)
	if sprinkled:
		for i in 18:
			var a := rng.randf() * TAU
			var t := rng.randf_range(0.35, 1.9)
			var rad := small + g + 0.001
			var on := Vector3(cos(a) * (big + cos(t) * rad), small + sin(t) * rad, sin(a) * (big + cos(t) * rad))
			var dir := Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)).normalized()
			_sprinkle(st, xf, on, dir, SPRINKLES[rng.randi() % SPRINKLES.size()], r * 0.15)


# A croissant: a crescent of rolled, flaky layers (each roll a little fatter than the gap after it), golden,
# darker where it browned. Lying on y = 0, about 16 cm tip to tip.
static func croissant(st: SurfaceTool, xf: Transform3D) -> void:
	var pts := []
	var radii := []
	var cols := []
	var m := 11
	for i in m:
		var f := float(i) / (m - 1)
		var a := lerpf(-1.25, 1.25, f)
		var rr := 0.034 * pow(sin(PI * lerpf(0.08, 0.92, f)), 0.8) * (1.0 if i % 2 == 0 else 0.86)
		var droop := 0.012 * pow(absf(f - 0.5) * 2.0, 2.0)
		pts.append(Vector3(sin(a) * 0.07, maxf(rr * 0.78, 0.004) - droop * 0.5, -cos(a) * 0.05 + 0.03))
		radii.append(rr)
		cols.append(_c(0.82, 0.55, 0.24, CRUST).darkened(0.25 * pow(absf(f - 0.5) * 2.0, 1.5) + (0.04 if i % 2 == 1 else 0.0)))
	var tmp := P.begin()
	_tube(tmp, pts, radii, cols, 8, true, 0.78, Vector3.UP)
	P.into(st, xf, func(t: SurfaceTool) -> void:
		var arr := tmp.commit_to_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		P.grp(t)
		for k in verts.size():
			t.set_color(cs[k])
			t.add_vertex(verts[k])
		P.grp0(t))


# A cinnamon roll: a coil of dough, the cinnamon swirl showing on top, drizzled with white icing.
static func cinnamon_roll(st: SurfaceTool, xf: Transform3D) -> void:
	var dough := _c(0.86, 0.6, 0.32, CRUST)
	var h := 0.042
	_rev(st, xf, [[0.0, 0.0], [0.06, 0.0], [0.067, 0.012], [0.065, 0.034], [0.054, h], [0.0, h + 0.004]], 14, dough,
			func(i: int, j: int) -> float: return 1.0 + (0.05 * float(j) / 16.0 if i >= 1 else 0.0))
	var sp := []
	for k in 18:
		var a := k * 0.78
		var rad := 0.006 + 0.0021 * a
		sp.append(xf * Vector3(cos(a) * rad, h + 0.0035 - rad * 0.06, sin(a) * rad))
	_tube(st, sp, 0.0035 * xf.basis.get_scale().x, _c(0.48, 0.24, 0.1, CRUST), 3)
	var dr := []
	for k in 7:
		var z := -0.045 + k * 0.015
		dr.append(xf * Vector3(0.04 if k % 2 == 0 else -0.04, h + 0.002 + 0.006 * (1.0 - absf(z) / 0.05), z))
	_tube(st, dr, 0.0025 * xf.basis.get_scale().x, _c(0.99, 0.97, 0.93, GLAZE), 3)


# A cream puff: a crisp choux bun split round its middle, piped cream showing, its lid dusted with sugar.
static func cream_puff(st: SurfaceTool, xf: Transform3D) -> void:
	var choux := _c(0.84, 0.58, 0.28, CRUST)
	_egg(st, xf, Vector3(0, 0.02, 0), Vector3(0.045, 0.02, 0.045), choux, 3, 10, choux.darkened(0.06), 0.12, 1.0, 0.85)
	_rev(st, xf, [[0.03, 0.022], [0.046, 0.026], [0.047, 0.034], [0.03, 0.038]], 15, _c(0.99, 0.97, 0.92, ICING),
			func(i: int, j: int) -> float: return 1.0 + (0.08 * cos(TAU * 5.0 * j / 15.0) if i == 1 or i == 2 else 0.0), 0.3)
	_egg(st, xf, Vector3(0, 0.038, 0), Vector3(0.04, 0.022, 0.04), choux, 4, 10, _c(0.97, 0.95, 0.9, CRUST), 0.14, 2.0, 0.25)


# ---------------------------------------------------------------- the shop windows and the plinth

# A china cake stand: a foot, a stem with a gilded collar, a plate whose top is at.y + h, radius r.
static func stand(china: SurfaceTool, brass: SurfaceTool, at: Vector3, r: float, h: float) -> void:
	P.lathe(china, [[0.0, 0.0, WHITE], [r * 0.5, 0.0], [r * 0.12, h * 0.4], [r * 0.12, h - 0.03], [r, h - 0.012],
			[r * 1.02, h], [0.0, h]], at, 16)
	P.lathe(brass, [[r * 0.13, h * 0.5 - 0.012, GOLD], [r * 0.17, h * 0.5], [r * 0.13, h * 0.5 + 0.012]], at, 10)
	P.lathe(brass, [[r * 1.021, h - 0.012, GOLD], [r * 1.035, h - 0.004], [r * 1.021, h + 0.0015]], at, 16)


# A cake on its stand for the window: naked sponge layers with cream between (kind 0 vanilla and berries, 1
# chocolate with a ganache drip and cherries), its top heaped with fruit.
static func stand_cake(food: SurfaceTool, china: SurfaceTool, brass: SurfaceTool, at: Vector3, kind: int) -> void:
	stand(china, brass, at, 0.2, 0.2)
	var y := 0.2
	var sp := _c(0.94, 0.8, 0.55, SPONGE) if kind == 0 else _c(0.36, 0.2, 0.12, SPONGE)
	var cr := _c(0.98, 0.95, 0.9, ICING) if kind == 0 else _c(0.97, 0.9, 0.82, ICING)
	var r := 0.15
	var prof := [[0.0, y], [r - 0.004, y]]
	var cols := [sp, sp]
	var yy := y
	for i in 3:
		prof.append([r, yy + 0.008])
		cols.append(sp)
		prof.append([r + 0.002, yy + 0.04])
		cols.append(cr)
		yy += 0.045
		prof.append([r + 0.004, yy + 0.008])
		cols.append(cr if i < 2 else (cr if kind == 0 else _c(0.28, 0.15, 0.08, GLAZE)))
		yy += 0.01
	prof.append([r - 0.012, yy + 0.008])
	prof.append([0.0, yy + 0.01])
	cols.append(cols[cols.size() - 1])
	cols.append(cols[cols.size() - 1])
	_rev(food, Transform3D(Basis(), at), prof, 13, func(i: int, _j: int) -> Color: return cols[i])
	var top := yy + 0.01
	if kind == 1:   # the ganache running down
		for i in 6:
			var a := TAU * i / 6.0 + 0.2
			var o := Vector3(cos(a), 0, sin(a))
			var drop := 0.025 + 0.03 * float((i * 7) % 3)
			_tube(food, [at + o * (r + 0.006) + Vector3(0, top - 0.004, 0), at + o * (r + 0.007) + Vector3(0, top - drop, 0)], 0.008, _c(0.28, 0.15, 0.08, GLAZE), 5)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var p := at + Vector3(cos(a) * 0.09, top + 0.01, sin(a) * 0.09)
		if kind == 0:
			_egg(food, Transform3D.IDENTITY, p, Vector3(0.017, 0.019, 0.017), _c(0.84, 0.1, 0.14, GLOSS), 3, 7, _c(0.3, 0.55, 0.2, GLOSS))
		else:
			_egg(food, Transform3D.IDENTITY, p, Vector3(0.014, 0.013, 0.014), _c(0.62, 0.02, 0.07, GLOSS), 3, 7)
	rose(food, Transform3D(Basis(), at + Vector3(0, top, 0)), 0.05, _c(0.98, 0.95, 0.9, ICING) if kind == 1 else _c(0.97, 0.7, 0.78, ICING))


# The grand cupcake tower in the left window: three gilded china tiers on a turned brass column, cupcakes all
# round each, a big one crowning it.
static func cupcake_tower(food: SurfaceTool, china: SurfaceTool, brass: SurfaceTool, at: Vector3, look: int) -> void:
	P.lathe(china, [[0.24, 0.0, WHITE], [0.25, 0.02], [0.2, 0.06], [0.08, 0.1], [0.0, 0.1]], at, 18)
	var tiers := [[0.46, 0.12, 14], [0.35, 0.44, 11], [0.24, 0.74, 8]]   # (Quirky, Dec 7: twice the cupcakes, 34 with the top one)
	P.lathe(brass, [[0.0, 0.09, GOLD], [0.05, 0.09], [0.042, 0.15], [0.064, 0.22], [0.036, 0.3], [0.032, 0.42], [0.036, 0.6], [0.03, 0.7],
			[0.028, 0.96], [0.055, 0.98], [0.0, 0.995]], at, 10)
	for ti in tiers.size():
		var t: Array = tiers[ti]
		var r: float = t[0]
		var y: float = t[1]
		var nc: int = t[2]
		# a scalloped china plate with a gilded edge, a gilded collar on the post
		var plate := P.begin()
		CP._lathe(plate, [[0.04, y - 0.025], [r, y], [r * 1.01, y + 0.014], [0.0, y + 0.012]], 18,
				CP._flat(WHITE), at, func(i: int, a: float) -> float: return 1.0 + (0.03 * cos(a * 12.0) if i >= 1 else 0.0))
		var arr := plate.commit_to_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		P.grp(china)
		for v in vs:
			china.set_color(WHITE)
			china.add_vertex(v)
		P.grp0(china)
		var rim := P.begin()
		CP._lathe(rim, [[r * 1.012, y + 0.002], [r * 1.022, y + 0.008], [r * 1.012, y + 0.015]], 18, CP._flat(GOLD), at,
				func(_i: int, a: float) -> float: return 1.0 + 0.03 * cos(a * 12.0))
		var ra := rim.commit_to_arrays()
		var rv: PackedVector3Array = ra[Mesh.ARRAY_VERTEX]
		P.grp(brass)
		for v in rv:
			brass.set_color(GOLD)
			brass.add_vertex(v)
		P.grp0(brass)
		P.lathe(brass, [[0.05, y - 0.04, GOLD], [0.07, y - 0.02], [0.05, y - 0.005]], at, 10)
		for i in nc:
			var a := TAU * (i + 0.5 * (ti % 2)) / nc
			var cr := r - (0.075 if nc < 7 else 0.085)
			cupcake(food, Transform3D(Basis(Vector3.UP, -a + 1.0).scaled(Vector3.ONE * 1.5), at + Vector3(cos(a) * cr, y + 0.012, sin(a) * cr)), i + look + ti, 8)
	cupcake(food, Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 2.3), at + Vector3(0, 0.99, 0)), look * 2 + 3, 12)


# A macaron tower: a cone of macarons in rings, every colour, standing on their edges, a sugar rose on top.
static func macaron_tower(food: SurfaceTool, china: SurfaceTool, brass: SurfaceTool, at: Vector3, lod := 1) -> void:
	P.lathe(china, [[0.25, 0.0, WHITE], [0.26, 0.015], [0.25, 0.025], [0.0, 0.025]], at, 20)
	P.lathe(brass, [[0.255, 0.003, GOLD], [0.265, 0.012], [0.255, 0.022]], at, 20)
	var r0 := 0.2
	var r1 := 0.04
	var y0 := 0.025
	var y1 := 0.74
	P.lathe(china, [[r0 - 0.03, y0, Color(0.96, 0.9, 0.88)], [r1 - 0.015, y1 - 0.02], [0.0, y1 - 0.01]], at, 12)
	var shells := [[_c(0.97, 0.66, 0.76, CRUST), _c(0.98, 0.93, 0.9, ICING)], [_c(0.72, 0.88, 0.62, CRUST), _c(0.98, 0.95, 0.88, ICING)],
			[_c(0.8, 0.7, 0.95, CRUST), _c(0.98, 0.93, 0.96, ICING)], [_c(0.99, 0.88, 0.52, CRUST), _c(0.99, 0.96, 0.85, ICING)],
			[_c(0.62, 0.8, 0.97, CRUST), _c(0.98, 0.97, 0.95, ICING)], [_c(0.55, 0.33, 0.22, CRUST), _c(0.35, 0.2, 0.12, GLAZE)]]
	var slope := atan2(r0 - r1, y1 - y0)
	var rings := 4
	var k := 0
	for ri in rings:
		var f := (ri + 0.5) / rings
		var y := lerpf(y0, y1, f) - 0.035
		var r := lerpf(r0, r1, f) - 0.02
		var n := maxi(3, int(TAU * r / 0.12))
		for i in n:
			var a := TAU * (i + 0.5 * (ri % 2)) / n
			var o := Vector3(cos(a), 0, sin(a))
			var up := (o * cos(slope) + Vector3.UP * sin(slope)).normalized()
			var side := Vector3.UP.cross(o).normalized()
			var bas := Basis(side, up, side.cross(up)).scaled(Vector3.ONE * 1.7)
			var sh: Array = shells[(k + ri) % shells.size()]
			macaron(food, Transform3D(bas, at + o * (r + 0.006) + Vector3(0, y, 0)), sh[0], sh[1], lod, lod == 0)
			k += 1
	macaron(food, Transform3D(Basis().scaled(Vector3.ONE * 1.5), at + Vector3(0, y1 - 0.01, 0)), shells[0][0], shells[0][1], lod)
	rose(food, Transform3D(Basis(), at + Vector3(0, y1 + 0.03, 0)), 0.05, _c(0.98, 0.78, 0.84, ICING))


# A sugar rose: five-petalled rings of piped icing round a bud.
static func rose(st: SurfaceTool, xf: Transform3D, s: float, col: Color) -> void:
	for ring in 2:
		var rr := s * (0.75 - ring * 0.3)
		var y0 := -s * 0.1 + ring * s * 0.15
		_rev(st, xf, [[rr * 0.4, y0], [rr, y0 + s * 0.2], [rr * 1.02, y0 + s * 0.38], [rr * 0.6, y0 + s * 0.36]], 15, col.darkened(0.06 * (1 - ring)),
				func(i: int, j: int) -> float: return 1.0 + (0.18 * cos(TAU * 5.0 * j / 15.0 + ring * 1.3) if i >= 1 else 0.0), 0.0)
	_egg(st, xf, Vector3(0, s * 0.3, 0), Vector3(s * 0.25, s * 0.28, s * 0.25), col.darkened(0.12), 3, 7)


# The donut stand in the right window: a painted board with an arched crest, brass pegs, glazed donuts hanging
# from them, their glazed faces to the street.
static func donut_stand(food: SurfaceTool, k: Dictionary, at: Vector3) -> void:
	var paint := _k(k, "paint")
	var brass := _k(k, "brass")
	var w := 0.6
	var h := 0.78
	var outline := []
	for i in 9:   # the arched crest
		var a := PI * i / 8.0
		outline.append(Vector2(cos(a) * w * 0.5, h - 0.12 + sin(a) * 0.12))
	outline.append_array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0)])
	var pts := []
	for p: Vector2 in outline:
		pts.append(Vector2(p.x, -p.y))
	P.into(paint, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, 0.04, -0.1)), func(t: SurfaceTool) -> void:
		P.slab(t, pts, -0.015, 0.015, Color(0.97, 0.95, 0.9)))
	_box(paint, Transform3D.IDENTITY, at + Vector3(0, 0.02, -0.06), Vector3(w + 0.06, 0.04, 0.26), Color(0.95, 0.92, 0.86))
	var glazes := [_c(0.97, 0.62, 0.74, GLAZE), _c(0.3, 0.16, 0.09, GLAZE), _c(0.62, 0.45, 0.85, GLAZE), _c(0.99, 0.82, 0.35, GLAZE)]
	var r := 0.095
	var i := 0
	for row in 2:
		for col in 2:
			var peg := at + Vector3((col - 0.5) * 0.28, 0.36 + row * 0.28, -0.085)
			_tube(brass, [peg, peg + Vector3(0, 0.01, 0.075)], 0.007, GOLD, 6)
			var small := r * 0.42
			var hole := r - 2.0 * small
			var c := peg + Vector3(0, -(hole + 0.007), 0.035)
			var bas := Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, i * 1.1)
			donut(food, Transform3D(bas, c - bas * Vector3(0, small, 0)), r, glazes[i], i % 2 == 0, i + 20, 7, 12)
			i += 1
	P.lathe(brass, [[0.0, 0.0, GOLD], [0.02, 0.0], [0.03, 0.02], [0.0, 0.04]], at + Vector3(0, 0.04 + h, -0.1), 8)


# The cake on the plinth: three tiers of white fondant with pink beaded borders and swags, sugar roses on top
# and tumbling down the front.
static func tiered(food: SurfaceTool, at: Vector3) -> void:
	var fond := _c(0.98, 0.96, 0.93, ICING)
	var pink := _c(0.97, 0.66, 0.76, ICING)
	var tiers := [[0.24, 0.13], [0.17, 0.11], [0.11, 0.09]]
	var y := 0.0
	var xf := Transform3D(Basis(), at)
	for t: Array in tiers:
		var r: float = t[0]
		var h: float = t[1]
		_rev(food, xf, [[0.0, y], [r, y + 0.006], [r, y + h - 0.01], [r - 0.012, y + h], [0.0, y + h + 0.001]], 24, fond)
		_beads(food, xf, r, y + 0.005, 0.011, pink, 36 if r > 0.2 else 27)
		var n := int(TAU * r / 0.13)
		for i in n:   # swags of piping round the side
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var pts := []
			for s in 5:
				var f := s / 4.0
				var a := lerpf(a0, a1, f)
				pts.append(at + Vector3(cos(a) * (r + 0.004), y + h - 0.025 - sin(f * PI) * h * 0.3, sin(a) * (r + 0.004)))
			_tube(food, pts, 0.0045, pink, 3)
		y += h
	_beads(food, xf, 0.11 - 0.012, y - 0.002, 0.008, pink, 21)
	for sp: Array in [[Vector3(0, y, 0), 0.07], [Vector3(0.12, 0.13, 0.2), 0.055]]:
		var p: Vector3 = sp[0]
		rose(food, Transform3D(Basis(Vector3.RIGHT, 0.35 if p.z > 0.1 else 0.0), at + p + Vector3(0, 0.004, 0)), sp[1],
				_c(0.92, 0.42, 0.56, ICING) if p.z < 0.15 else _c(0.98, 0.8, 0.85, ICING))


# A border of piped beads round a tier: a rolled ring whose radius swells and pinches.
static func _beads(st: SurfaceTool, xf: Transform3D, r: float, y: float, s: float, col: Color, n: int) -> void:
	var nb := n / 3
	var prof := []
	for k in 4:
		var t := PI * k / 3.0 - PI * 0.5
		prof.append([r + cos(t) * s * 0.6, y + sin(t) * s])
	_rev(st, xf, prof, n, col, func(i: int, j: int) -> float:
		if i == 0 or i == 3:
			return 1.0
		return 1.0 + (s * 0.6 / r) * (absf(cos(PI * nb * j / n)) - 0.6) * 1.4)


# ---------------------------------------------------------------- the till

# The cash register, made as a layer cake: the cash drawer a layer of sponge (a chocolate-bar handle), cream
# between, the key deck a slope of pink fondant with macaron keys and an eclair for the long key, a ganache
# readout box with the price flag popped up over it, the shop's name plate on its back, a candy-cane crank on
# its side, a cherry on top, a roll of receipt paper. Its keys face -z (the clerk).
static func register(food: SurfaceTool, atlas: SurfaceTool, paint: SurfaceTool, c: Vector3, bas: Basis) -> void:
	var xf := Transform3D(bas, c)
	var sponge := _c(0.9, 0.68, 0.38, SPONGE)
	var cream := _c(0.98, 0.95, 0.88, ICING)
	var pink := _c(0.97, 0.7, 0.79, ICING)
	_sb(food, xf, Vector3(0, 0.065, 0), Vector3(0.5, 0.13, 0.42), 0.025, _c(0.99, 0.9, 0.9, ICING))   # (fondant over the sponge)
	_sb(food, xf, Vector3(0, 0.143, 0), Vector3(0.515, 0.03, 0.435), 0.014, cream)
	# the drawer front and its chocolate-bar handle
	_sb(food, xf, Vector3(0, 0.066, -0.212), Vector3(0.42, 0.09, 0.02), 0.008, sponge.darkened(0.08))
	_sb(food, xf, Vector3(0, 0.07, -0.228), Vector3(0.17, 0.036, 0.016), 0.005, _c(0.32, 0.17, 0.1, GLAZE))
	for i in 4:
		_box(food, xf, Vector3(-0.06 + i * 0.04, 0.07, -0.238), Vector3(0.034, 0.028, 0.008), _c(0.36, 0.2, 0.12, GLAZE), _c(0.38, 0.21, 0.12, GLAZE), true)
	# the key deck: a wedge of fondant, piped rope round its top edges
	var x0 := -0.235
	var x1 := 0.235
	var zf := -0.2
	var zb := 0.2
	var yb := 0.155
	var yf := 0.235
	var yt := 0.36
	var A := Vector3(x0, yb, zf)
	var B := Vector3(x1, yb, zf)
	var C := Vector3(x1, yb, zb)
	var D := Vector3(x0, yb, zb)
	var Af := Vector3(x0, yf, zf)
	var Bf := Vector3(x1, yf, zf)
	var Ct := Vector3(x1, yt, zb)
	var Dt := Vector3(x0, yt, zb)
	P.grp(food)
	CP._quad(food, xf * A, xf * B, xf * Bf, xf * Af, pink, bas * Vector3.FORWARD)
	CP._quad(food, xf * D, xf * C, xf * Ct, xf * Dt, pink, bas * Vector3.BACK)
	P.grp(food)
	CP._quad(food, xf * Af, xf * Bf, xf * Ct, xf * Dt, pink.lightened(0.03), bas * Vector3(0, zb - zf, -(yt - yf)))
	P.grp(food)
	CP._quad(food, xf * A, xf * Af, xf * Dt, xf * D, pink, bas * Vector3.LEFT)
	CP._quad(food, xf * B, xf * Bf, xf * Ct, xf * C, pink, bas * Vector3.RIGHT)
	P.grp0(food)
	for e: Array in [[Af, Bf], [Bf, Ct], [Ct, Dt], [Dt, Af], [A + Vector3(0, 0.01, -0.004), B + Vector3(0, 0.01, -0.004)]]:
		var pts := []
		for s in 7:
			pts.append(xf * (e[0] as Vector3).lerp(e[1], s / 6.0))
		_tube(food, pts, 0.011, cream, 5, true, 1.0, Vector3.ZERO, 0.22, 5, 1.4)
	# the keys: macarons in rows on the slope, an eclair for the long one
	var slope_n := Vector3(0, zb - zf, -(yt - yf)).normalized()
	var along := (Dt - Af).normalized()
	var kb := Basis(Vector3.RIGHT, slope_n, Vector3.RIGHT.cross(slope_n))
	var key_cols := [[_c(0.62, 0.8, 0.97, CRUST), _c(0.98, 0.97, 0.95, ICING)], [_c(0.99, 0.88, 0.52, CRUST), _c(0.99, 0.96, 0.85, ICING)],
			[_c(0.72, 0.88, 0.62, CRUST), _c(0.98, 0.95, 0.88, ICING)], [_c(0.8, 0.7, 0.95, CRUST), _c(0.98, 0.93, 0.96, ICING)]]
	for row in 3:
		for col in 4:
			if (row == 0 and col >= 2) or (row == 2 and (col == 0 or col == 3)):
				continue
			var p := Af.lerp(Dt, 0.22 + row * 0.27) + Vector3(-0.14 + col * 0.093, 0, 0) - along * 0.0 + Vector3(x1 * 0.0, 0, 0)
			p.x = -0.14 + col * 0.093
			var kc: Array = key_cols[(row + col) % 4]
			macaron(food, Transform3D(bas * kb.scaled(Vector3.ONE * 0.62), xf * (p + slope_n * 0.002)), kc[0], kc[1], 1, false)
	var ep := Af.lerp(Dt, 0.22)
	ep.x = 0.095
	eclair(food, Transform3D(bas * kb * Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 0.7), xf * (ep + slope_n * 0.001 - kb * Vector3(0, 0.012, 0))), _c(0.3, 0.16, 0.09, GLAZE), 3)
	# the readout: a box of ganache along the back, the price flag up over it (seen from both sides)
	var gan := _c(0.3, 0.16, 0.09, GLAZE)
	_sb(food, xf, Vector3(0, 0.39, 0.15), Vector3(0.3, 0.12, 0.1), 0.02, gan)
	var rope := []
	for s in 7:
		rope.append(xf * Vector3(-0.15 + s * 0.05, 0.452, 0.15))
	_tube(food, rope, 0.009, cream, 5, true, 1.0, Vector3.ZERO, 0.22, 5, 1.4)
	_box(paint, xf, Vector3(0, 0.53, 0.15), Vector3(0.25, 0.125, 0.016), GOLD, GOLD, true)
	for sg: float in [-1.0, 1.0]:
		# (its right runs the other way on the back, so the price reads true from the till too: Quirky, Dec 7)
		_pic(atlas, xf * Vector3(0, 0.53, 0.15 + sg * 0.0085), bas * Vector3(0.115 * sg, 0, 0), bas * Vector3(0, 0.0575, 0), bas * Vector3(0, 0, sg), Rect2(768, 480, 256, 128))
	_tube(paint, [xf * Vector3(-0.1, 0.45, 0.15), xf * Vector3(-0.1, 0.466, 0.15)], 0.006, GOLD, 6)
	_tube(paint, [xf * Vector3(0.1, 0.45, 0.15), xf * Vector3(0.1, 0.466, 0.15)], 0.006, GOLD, 6)
	# the name plate on its back, to the customers
	_box(paint, xf, Vector3(0, 0.258, zb + 0.004), Vector3(0.35, 0.165, 0.008), GOLD.darkened(0.1), GOLD.darkened(0.1), true)
	_pic(atlas, xf * Vector3(0, 0.258, zb + 0.0085), bas * Vector3(0.165, 0, 0), bas * Vector3(0, 0.0785, 0), bas * Vector3.BACK, Rect2(768, 612, 256, 122))
	# the cherry on top
	_egg(food, xf, Vector3(0.11, 0.473, 0.13), Vector3(0.024, 0.023, 0.024), _c(0.72, 0.03, 0.08, GLOSS), 4, 9)
	_tube(food, [xf * Vector3(0.11, 0.49, 0.13), xf * Vector3(0.115, 0.52, 0.125), xf * Vector3(0.13, 0.54, 0.12)], 0.0025, _c(0.35, 0.4, 0.15, MATT), 4)
	# the crank: a candy cane on the right side, red and white
	var hub := Vector3(x1 + 0.012, 0.25, 0.06)
	P.into(food, Transform3D(bas * Basis(Vector3.FORWARD, PI * 0.5), xf * hub), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.012, cream], [0.04, -0.012], [0.042, 0.0], [0.03, 0.012], [0.0, 0.014]], Vector3.ZERO, 14))
	var cane := []
	var stripes := []
	for s in 7:
		var a := PI * s / 6.0
		cane.append(xf * (hub + Vector3(0.03, 0.035 * cos(a) + 0.0, -0.035 * sin(a) + 0.0) + Vector3(0, 0, 0)))
	for s in range(1, 7):
		cane.append(xf * (hub + Vector3(0.03, -0.035 - s * 0.028, -s * 0.012)))
	for s in cane.size():
		stripes.append(_c(0.85, 0.08, 0.12, GLOSS) if s % 2 == 0 else _c(0.98, 0.97, 0.95, GLOSS))
	_tube(food, cane, 0.011, stripes, 6)
	# the receipt roll on its left: paper on a spindle, a curl of it out over the top
	var rc := Vector3(x0 - 0.035, 0.31, 0.12)
	P.into(paint, Transform3D(bas * Basis(Vector3.FORWARD, PI * 0.5), xf * rc), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.035, Color(0.98, 0.97, 0.93)], [0.035, -0.035], [0.036, 0.0], [0.035, 0.035], [0.0, 0.035]], Vector3.ZERO, 14)
		P.lathe(t, [[0.0, -0.045, GOLD], [0.01, -0.045], [0.01, 0.045], [0.0, 0.045]], Vector3.ZERO, 8))
	var strip := []
	for s in 6:
		var a := PI * 0.5 - s * 0.35
		strip.append(rc + Vector3(0, cos(a) * 0.036 + s * 0.004, sin(a) * 0.036 - s * 0.012))
	for s in strip.size() - 1:
		var p0: Vector3 = strip[s]
		var p1: Vector3 = strip[s + 1]
		var hw := Vector3(0.028, 0, 0)
		var n := (p1 - p0).cross(Vector3.RIGHT)
		CP._quad(paint, xf * (p0 - hw), xf * (p0 + hw), xf * (p1 + hw), xf * (p1 - hw), Color(0.98, 0.97, 0.93), bas * n)
		CP._quad(paint, xf * (p0 - hw), xf * (p0 + hw), xf * (p1 + hw), xf * (p1 - hw), Color(0.95, 0.94, 0.9), bas * -n)


# ---------------------------------------------------------------- the back counter's shelf

# A striped cake box with its printed lid (the atlas), a ribbon round it.
static func cake_box(paint: SurfaceTool, atlas: SurfaceTool, at: Vector3, w: float, h: float, col: Color) -> void:
	var d := w * 0.8
	var hx := w * 0.5
	var hz := d * 0.5
	var cream := col.lerp(Color(0.99, 0.97, 0.95), 0.6)
	var n := 12
	P.grp(paint)
	for f in 4:   # each side, in stripes
		var o: Vector3 = [Vector3(0, 0, hz), Vector3(hx, 0, 0), Vector3(0, 0, -hz), Vector3(-hx, 0, 0)][f]
		var sd: Vector3 = [Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 0, 1)][f]
		var len := w if f % 2 == 0 else d
		for i in n:
			var a: Vector3 = at + o + sd * (-len * 0.5 + len * i / n)
			var b: Vector3 = at + o + sd * (-len * 0.5 + len * (i + 1) / n)
			CP._quad(paint, a, b, b + Vector3(0, h - 0.04, 0), a + Vector3(0, h - 0.04, 0), col if i % 2 == 0 else cream, o)
	P.grp0(paint)
	# the lid: a little proud of the box, its rim in the stripe colour, the print on top
	var l := 0.003
	var y0 := at.y + h - 0.045
	var y1 := at.y + h
	var c0 := [Vector3(-hx - l, 0, -hz - l), Vector3(hx + l, 0, -hz - l), Vector3(hx + l, 0, hz + l), Vector3(-hx - l, 0, hz + l)]
	for f in 4:
		var a: Vector3 = at + c0[f]
		var b: Vector3 = at + c0[(f + 1) % 4]
		var o := ((a + b) * 0.5 - at)
		o.y = 0.0
		P.grp(paint)
		CP._quad(paint, Vector3(a.x, y0, a.z), Vector3(b.x, y0, b.z), Vector3(b.x, y1, b.z), Vector3(a.x, y1, a.z), col.darkened(0.05), o)
		var ai := Vector3(a.x - signf(a.x - at.x) * l, y0, a.z - signf(a.z - at.z) * l)
		var bi := Vector3(b.x - signf(b.x - at.x) * l, y0, b.z - signf(b.z - at.z) * l)
		CP._quad(paint, Vector3(a.x, y0, a.z), Vector3(b.x, y0, b.z), bi, ai, col.darkened(0.2), Vector3.DOWN)
	P.grp0(paint)
	_pic(atlas, Vector3(at.x, y1, at.z), Vector3(hx + l, 0, 0), Vector3(0, 0, -(hz + l)), Vector3.UP, Rect2(0, 512, 256, 256))
	# the ribbon round its middle, and its bow
	var rib := Color(0.66, 0.24, 0.4)
	_box(paint, Transform3D.IDENTITY, Vector3(at.x, at.y + (h - 0.04) * 0.5, at.z), Vector3(0.03, h - 0.04, d + 0.004), rib, rib, false)
	_box(paint, Transform3D.IDENTITY, Vector3(at.x, y1 - 0.004, at.z), Vector3(0.03, 0.01, d + 2.0 * l + 0.004), rib, rib, false)
	for sg: float in [-1.0, 1.0]:
		_egg(paint, Transform3D.IDENTITY, Vector3(at.x + sg * 0.025, y1 + 0.006, at.z), Vector3(0.024, 0.008, 0.014), rib, 3, 8)


# Sprinkles filling a jar: a column of them, every colour (or one kind), a heaped top.
static func sprinkle_fill(food: SurfaceTool, at: Vector3, r: float, h: float, kind: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 200 + kind
	var pal: Array = [SPRINKLES, [_c(0.3, 0.17, 0.1, GLOSS), _c(0.38, 0.22, 0.13, GLOSS), _c(0.24, 0.13, 0.08, GLOSS)],
			[_c(0.98, 0.75, 0.82, GLOSS), _c(0.99, 0.97, 0.95, GLOSS), _c(0.95, 0.6, 0.72, GLOSS)], [_c(0.92, 0.78, 0.4, GLOSS), _c(0.98, 0.9, 0.6, GLOSS)]][kind % 4]
	var cols := []
	for i in 6 * 12:
		cols.append(pal[rng.randi() % pal.size()])
	var prof := []
	for i in 5:
		prof.append([r, 0.004 + h * i / 4.0])
	prof.append([0.0, h + 0.012])
	_rev(food, Transform3D(Basis(), at), prof, 12, func(i: int, j: int) -> Color: return cols[(i * 12 + j) % cols.size()])


# A sheet pan: a rolled rim round a shallow tray (size: x and z before it turns by yaw).
static func sheet_pan(st: SurfaceTool, at: Vector3, size: Vector2, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var h := 0.022
	var i := 0.01
	var col := Color(0.8, 0.81, 0.82)
	var top := [Vector3(-hx, h, -hz), Vector3(hx, h, -hz), Vector3(hx, h, hz), Vector3(-hx, h, hz)]
	var bot := [Vector3(-hx + i, 0, -hz + i), Vector3(hx - i, 0, -hz + i), Vector3(hx - i, 0, hz - i), Vector3(-hx + i, 0, hz - i)]
	var fl := [Vector3(-hx + i + 0.003, 0.003, -hz + i + 0.003), Vector3(hx - i - 0.003, 0.003, -hz + i + 0.003), Vector3(hx - i - 0.003, 0.003, hz - i - 0.003), Vector3(-hx + i + 0.003, 0.003, hz - i - 0.003)]
	P.grp(st)
	CP._quad(st, xf * fl[0], xf * fl[1], xf * fl[2], xf * fl[3], col.darkened(0.04), xf.basis * Vector3.UP)
	CP._quad(st, xf * bot[0], xf * bot[1], xf * bot[2], xf * bot[3], col.darkened(0.2), xf.basis * Vector3.DOWN)
	for f in 4:
		var g := (f + 1) % 4
		var o: Vector3 = ((top[f] as Vector3) + (top[g] as Vector3)) * 0.5
		o.y = 0.0
		P.grp(st)
		CP._quad(st, xf * bot[f], xf * bot[g], xf * top[g], xf * top[f], col, xf.basis * o)
		var ti: Vector3 = top[f]   # (the inside meets the outside at the rim: a 4 mm gap showed between them, Dec 9 sweep)
		var tj: Vector3 = top[g]
		CP._quad(st, xf * fl[f], xf * fl[g], xf * tj, xf * ti, col.darkened(0.06), xf.basis * -o)
	P.grp0(st)
	var rim := []
	for f in 5:
		rim.append(xf * ((top[f % 4] as Vector3) - Vector3(signf(top[f % 4].x) * 0.002, -0.002, signf(top[f % 4].z) * 0.002)))
	_tube(st, rim, 0.0055, col.lightened(0.05), 6, false)


# ---------------------------------------------------------------- bread

# Where the loaf's top is over (x, z): the highest of its upward faces (tris: [a, b, c] in its own space).
static func _top_y(tris: Array, x: float, z: float) -> float:
	var best := -1.0
	for t: Array in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var d := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
		if absf(d) < 0.0000001:
			continue
		var u := ((x - a.x) * (c.z - a.z) - (c.x - a.x) * (z - a.z)) / d
		var v := ((b.x - a.x) * (z - a.z) - (x - a.x) * (b.z - a.z)) / d
		if u < -0.0001 or v < -0.0001 or u + v > 1.0001:
			continue
		best = maxf(best, a.y + (b.y - a.y) * u + (c.y - a.y) * v)
	return best


# A loaf: shape 0 a round boule, 1 a batard, 2 a baguette (-1: by seed). bake from pale dough (0) to deep golden
# (1). Its scoring lies ON the crust: each cut has opened into a pale bloom with a darker raised ear along one
# side, laid on the loaf's own faces (no gap, no float).
static func loaf(st: SurfaceTool, xf: Transform3D, seed: int, bake := 1.0, shape := -1) -> void:
	if shape < 0:
		shape = 0 if seed % 3 == 0 else 1
	var L: float = [0.1, 0.16, 0.36][shape]
	var R: float = [0.1, 0.085, 0.042][shape]
	var H: float = [0.085, 0.075, 0.036][shape]
	var nl: int = [8, 9, 16][shape]
	var nb := 10
	var crust := Color(0.92, 0.8, 0.58).lerp(Color(0.74, 0.46, 0.2), bake)
	var top := crust.darkened(0.12 * bake)
	crust.a = CRUST
	top.a = CRUST
	var hc := 0.3 * H
	var grid := []
	for i in nl + 1:
		var s := -cos(PI * i / nl)
		var k := pow(maxf(0.0, 1.0 - s * s), 0.5 if shape < 2 else 0.35)
		var row := []
		for j in nb:
			var b := TAU * j / nb
			var sy := sin(b)
			var y := hc + H * k * (sy if sy > 0.0 else sy * 0.3)
			row.append(Vector3(L * s, y, R * k * cos(b)))
		grid.append(row)
	var tris := []
	P.grp(st)
	for i in nl:
		for j in nb:
			var v00: Vector3 = grid[i][j]
			var v01: Vector3 = grid[i][(j + 1) % nb]
			var v10: Vector3 = grid[i + 1][j]
			var v11: Vector3 = grid[i + 1][(j + 1) % nb]
			var cen := (v00 + v11) * 0.5
			var out := cen - Vector3(cen.x * 0.5, hc, 0)
			var cc := crust.lerp(top, clampf((cen.y - hc) / H, 0.0, 1.0))
			if i == 0:
				CP._tri(st, xf * v00, xf * v10, xf * v11, cc, xf.basis * out)
				tris.append([v00, v10, v11])
			elif i == nl - 1:
				CP._tri(st, xf * v00, xf * v10, xf * v01, cc, xf.basis * out)
				tris.append([v00, v10, v01])
			else:
				CP._quad(st, xf * v00, xf * v10, xf * v11, xf * v01, cc, xf.basis * out)
				tris.append([v00, v10, v11])
				tris.append([v00, v11, v01])
	P.grp0(st)
	# the cuts, in its own space: [from, to] over the top
	var cuts := []
	match shape:
		0:
			if seed % 2 == 0:
				cuts = [[Vector2(-0.065, 0), Vector2(0.065, 0)], [Vector2(0, -0.065), Vector2(0, 0.065)]]
			else:
				for q in 4:
					var a := PI * 0.5 * q
					var e := Vector2(cos(a), sin(a))
					var sd := Vector2(-e.y, e.x)
					cuts.append([e * 0.042 - sd * 0.05, e * 0.042 + sd * 0.05])
		1:
			if seed % 2 == 0:
				cuts = [[Vector2(-0.12, 0.012), Vector2(0.12, 0.008)]]
			else:
				for q in 3:
					var x := -0.08 + q * 0.08
					cuts.append([Vector2(x - 0.035, -0.04), Vector2(x + 0.035, 0.04)])
		2:
			for q in 5:
				var x := -0.25 + q * 0.125
				cuts.append([Vector2(x - 0.065, -0.012), Vector2(x + 0.065, 0.012)])
	var bloom := Color(0.94, 0.82, 0.6).lerp(Color(0.86, 0.64, 0.36), bake * 0.6)
	bloom.a = CRUST
	var ear := top.darkened(0.15)
	var wid := 0.012 if shape < 2 else 0.008
	for cut: Array in cuts:
		var p0: Vector2 = cut[0]
		var p1: Vector2 = cut[1]
		var dir := (p1 - p0).normalized()
		var sd := Vector2(-dir.y, dir.x)
		var m := 8
		var rows := []
		for q in m + 1:
			var f := float(q) / m
			var p := p0.lerp(p1, f)
			var w := wid * pow(sin(PI * f), 0.6)
			var row := []
			for e: Array in [[-1.0, 0.0006], [-0.2, 0.0035], [0.5, 0.004], [1.0, 0.0006]]:
				var at := p + sd * w * float(e[0])
				var y := _top_y(tris, at.x, at.y)
				if y < 0.0:
					y = hc
				var lift: float = float(e[1]) * pow(sin(PI * f), 0.5)
				if float(e[0]) > 0.0 and float(e[0]) < 1.0:
					lift += 0.002 * pow(sin(PI * f), 0.5)
				row.append(Vector3(at.x, y + maxf(lift, 0.0006), at.y))
			rows.append(row)
		P.grp(st)
		for q in m:
			for e in 3:
				var cc: Color = bloom if e == 0 else (bloom.lerp(ear, 0.5) if e == 1 else ear)
				var a: Vector3 = rows[q][e]
				var b: Vector3 = rows[q][e + 1]
				var c: Vector3 = rows[q + 1][e + 1]
				var d: Vector3 = rows[q + 1][e]
				CP._quad(st, xf * a, xf * b, xf * c, xf * d, cc, xf.basis * Vector3.UP)
		P.grp0(st)


# ---------------------------------------------------------------- the bakery's kit

# A baker's peel, hanging from the hole in its handle's end (local: the handle down -y, the blade flat in x-y).
# Wood: a broad blade of maple with a bevelled front, a stout ash handle let into it, a brass ferrule. Metal: a
# steel blade riveted to the handle with two straps.
static func peel(wood: SurfaceTool, steel: SurfaceTool, xf: Transform3D, metal: bool) -> void:
	var ash := Color(0.72, 0.55, 0.36)
	var hl := 1.15
	_tube(wood, [xf * Vector3(0, -0.012, 0), xf * Vector3(0, -hl * 0.5, 0), xf * Vector3(0, -hl, 0)], [0.019, 0.021, 0.024], ash, 10)
	# the hanging loop of leather through a hole across its end (Ted, Dec 10: the loops went through the pegs). It
	# lies square to the peg (local x-y; the peg runs out along local z), so the peg goes through the loop and the
	# loop's top rests on the peg's top: xf's origin is 17 mm under the peg's middle where the peel hangs, the peg
	# 14 mm round, the leather 5 mm. Round over the peg, then straight down into the sides of the handle.
	# (its two ends are hidden inside the handle)
	var loop := [Vector3(0.011, -0.03, 0), Vector3(0.0215, -0.02, 0), Vector3(0.0235, -0.006, 0)]
	for s in range(1, 6):
		var a := PI * 0.5 - PI * s / 6.0
		loop.append(Vector3(sin(a) * 0.024, 0.0121 + cos(a) * 0.024, 0))
	loop.append_array([Vector3(-0.0235, -0.006, 0), Vector3(-0.0215, -0.02, 0), Vector3(-0.011, -0.03, 0)])
	_tube(wood, loop.map(func(p: Vector3) -> Vector3: return xf * p), 0.005, Color(0.3, 0.18, 0.1), 5, false)
	var by := -hl - 0.02
	var bw := 0.44 if not metal else 0.4
	var bl := 0.5 if not metal else 0.46
	if not metal:
		var maple := Color(0.84, 0.66, 0.42)
		var out := P.round_rect(bw, bl, 0.08, 4)
		# (a round_rect lies in x-z: stood up so its z runs down the peel)
		var pts := []
		for p: Vector2 in out:
			pts.append(p)
		P.into(wood, xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, by - bl * 0.5, 0)), func(t: SurfaceTool) -> void:
			P.slab(t, pts, -0.011, 0.011, maple, Vector3.ZERO, maple.darkened(0.12)))
		# the shoulder where the handle goes in, and the brass ferrule
		_egg(wood, xf, Vector3(0, by + 0.035, 0), Vector3(0.07, 0.07, 0.022), maple.darkened(0.04), 4, 12)
		P.into(steel, xf, func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0235, by + 0.06, GOLD], [0.027, by + 0.065], [0.027, by + 0.115], [0.0235, by + 0.12]], Vector3.ZERO, 12))
		for s: float in [-1.0, 1.0]:
			_egg(steel, xf, Vector3(0, by + 0.09, s * 0.026), Vector3(0.006, 0.006, 0.003), GOLD.darkened(0.1), 3, 6)
	else:
		var st_col := Color(0.74, 0.75, 0.77)
		_box(steel, xf, Vector3(0, by - bl * 0.5, 0), Vector3(bw, bl, 0.004), st_col, st_col, true)
		_tube(steel, [xf * Vector3(-bw * 0.5, by - bl, 0), xf * Vector3(bw * 0.5, by - bl, 0)], 0.004, st_col.lightened(0.05), 6)
		for s: float in [-1.0, 1.0]:
			_box(steel, xf, Vector3(0, by + 0.06, s * 0.027), Vector3(0.05, 0.2, 0.006), st_col.darkened(0.15), st_col.darkened(0.15), true)
			for r in 3:
				_egg(steel, xf, Vector3(0, by + 0.0 + r * 0.06, s * 0.031), Vector3(0.007, 0.007, 0.004), st_col.lightened(0.1), 3, 6)


# A French rolling pin lying across x, len long.
static func rolling_pin(wood: SurfaceTool, at: Vector3, len: float) -> void:
	var r := 0.028
	var h := len * 0.5 + 0.08
	P.into(wood, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), at + Vector3(0, r, 0)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -h, Color(0.82, 0.64, 0.42)], [r * 0.45, -h], [r * 0.6, -h + 0.006], [r * 0.75, -h + 0.08], [r, -len * 0.3], [r, len * 0.3], [r * 0.75, h - 0.08], [r * 0.6, h - 0.006], [r * 0.45, h], [0.0, h]], Vector3.ZERO, 14))


# A mixing bowl: a rolled rim, a flat foot, its inside drawn too.
static func bowl(st: SurfaceTool, at: Vector3, r: float, h: float, col := Color(0.82, 0.83, 0.85)) -> void:
	P.lathe(st, [[0.0, 0.0, col], [r * 0.5, 0.0], [r * 0.85, h * 0.45], [r, h], [r * 1.03, h + 0.006],
			[r * 0.95, h], [r * 0.6, h * 0.3], [0.0, 0.007]], at, 14)


# A proving basket: a coil of cane, ridged, flour in it.
static func banneton(wood: SurfaceTool, at: Vector3, r: float) -> void:
	var cane := Color(0.82, 0.66, 0.42)
	var prof := [[0.0, 0.0, cane], [r * 0.75, 0.0]]
	for i in 4:
		var y := 0.004 + i * 0.016
		var rr := lerpf(r * 0.78, r, float(i) / 3.0)
		prof.append([rr + 0.004, y + 0.008, cane.darkened(0.06 * (i % 2))])
		prof.append([rr, y + 0.016])
	prof.append([r - 0.008, 0.068, Color(0.93, 0.9, 0.84)])
	prof.append([0.0, 0.03])
	P.lathe(wood, prof, at, 12)


# A flour sifter: a steel can with a squeeze handle, a mesh under it.
static func sifter(steel: SurfaceTool, at: Vector3) -> void:
	var col := Color(0.8, 0.81, 0.83)
	P.lathe(steel, [[0.0, 0.01, Color(0.6, 0.6, 0.6)], [0.06, 0.01, col], [0.07, 0.15], [0.075, 0.16], [0.066, 0.15, Color(0.92, 0.9, 0.85)], [0.0, 0.13]], at, 14)
	P.tube(steel, [at + Vector3(0.07, 0.13, 0), at + Vector3(0.13, 0.12, 0), at + Vector3(0.14, 0.05, 0), at + Vector3(0.07, 0.04, 0)], 0.006, col, 6)
	P.tube(steel, [at + Vector3(0.08, 0.12, 0), at + Vector3(0.115, 0.07, 0)], 0.004, col, 5)


# A proofing cabinet: stainless, a glass door with racks of trays behind it, a control panel up top, castors.
static func cabinet(steel: SurfaceTool, glass: SurfaceTool, chrome: SurfaceTool, at: Vector3, size: Vector3) -> void:
	var col := Color(0.8, 0.81, 0.83)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var y0 := at.y + 0.1
	var y1 := at.y + size.y
	var t := 0.03
	for b: Array in [[Vector3(-hx + t * 0.5, 0, 0), Vector3(t, 0, size.z)], [Vector3(hx - t * 0.5, 0, 0), Vector3(t, 0, size.z)], [Vector3(0, 0, -hz + t * 0.5), Vector3(size.x - 2 * t, 0, t)]]:
		var c: Vector3 = at + (b[0] as Vector3)
		var s: Vector3 = b[1]
		P.hbox(steel, Vector3(c.x, (y0 + y1 - 0.18) * 0.5, c.z), Vector3(s.x, y1 - 0.18 - y0, s.z), col)
	P.hbox(steel, Vector3(at.x, y0 + 0.015, at.z), Vector3(size.x, 0.03, size.z), col.darkened(0.05))
	P.hbox(steel, Vector3(at.x, y1 - 0.09, at.z), Vector3(size.x, 0.18, size.z), col)   # (the head: the controls)
	P.hbox(steel, Vector3(at.x, y1 - 0.09, at.z + hz + 0.006), Vector3(size.x - 0.1, 0.12, 0.012), Color(0.16, 0.17, 0.19))
	P.knob(chrome, Vector3(at.x - 0.2, y1 - 0.09, at.z + hz + 0.012), Vector3.BACK, 0.025, Color(0.85, 0.86, 0.88), true)
	P.knob(chrome, Vector3(at.x - 0.08, y1 - 0.09, at.z + hz + 0.012), Vector3.BACK, 0.025, Color(0.85, 0.86, 0.88), true)
	P.hbox(steel, Vector3(at.x + 0.15, y1 - 0.09, at.z + hz + 0.013), Vector3(0.16, 0.06, 0.004), Color(0.2, 0.55, 0.35))
	# the door: a frame round its glass, a long handle
	var dz := at.z + hz - 0.01
	var dh := y1 - 0.18 - y0
	for e: Array in [[Vector3(-hx + 0.04, 0, 0), Vector3(0.08, dh, 0.02)], [Vector3(hx - 0.04, 0, 0), Vector3(0.08, dh, 0.02)],
			[Vector3(0, dh * 0.5 - 0.04, 0), Vector3(size.x - 0.16, 0.08, 0.02)], [Vector3(0, -dh * 0.5 + 0.04, 0), Vector3(size.x - 0.16, 0.08, 0.02)]]:
		var c: Vector3 = Vector3(at.x, y0 + dh * 0.5, dz) + (e[0] as Vector3)
		P.hbox(steel, c, e[1], col.lightened(0.04))
	CP._quad(glass, Vector3(at.x - hx + 0.08, y0 + 0.08, dz), Vector3(at.x + hx - 0.08, y0 + 0.08, dz), Vector3(at.x + hx - 0.08, y0 + dh - 0.08, dz), Vector3(at.x - hx + 0.08, y0 + dh - 0.08, dz), Color.WHITE, Vector3.BACK)
	P.tube(chrome, [Vector3(at.x + hx - 0.04, y0 + dh * 0.3, dz + 0.01), Vector3(at.x + hx - 0.04, y0 + dh * 0.3, dz + 0.05), Vector3(at.x + hx - 0.04, y0 + dh * 0.7, dz + 0.05), Vector3(at.x + hx - 0.04, y0 + dh * 0.7, dz + 0.01)], 0.012, Color(0.85, 0.86, 0.88), 8)
	# inside: runners and empty trays
	for i in 4:
		var y := y0 + 0.2 + i * 0.36
		sheet_pan(steel, Vector3(at.x, y, at.z), Vector2(size.x - 2 * t - 0.02, size.z - 0.12), 0.0)
	# castors
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := at + Vector3(sx * (hx - 0.07), 0, sz * (hz - 0.07))
			P.lathe(chrome, [[0.012, 0.06, Color(0.75, 0.76, 0.78)], [0.012, 0.1], [0.0, 0.1]], p, 8)
			P.into(chrome, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), p + Vector3(0, 0.035, 0)), func(tt: SurfaceTool) -> void:
				P.lathe(tt, [[0.0, -0.014, Color(0.12, 0.12, 0.13)], [0.035, -0.014], [0.036, 0.0], [0.035, 0.014], [0.0, 0.014]], Vector3.ZERO, 12))


# A steel work bench: a thick top with an upstand at the back, an undershelf, legs on feet.
static func bench(steel: SurfaceTool, at: Vector3, size: Vector3) -> void:
	var col := Color(0.8, 0.81, 0.83)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var top := at.y + size.y
	P.hbox(steel, Vector3(at.x, top - 0.02, at.z), Vector3(size.x, 0.04, size.z), col)
	P.hbox(steel, Vector3(at.x, top + 0.05, at.z - hz + 0.01), Vector3(size.x, 0.1, 0.02), col.darkened(0.03))
	P.hbox(steel, Vector3(at.x, at.y + 0.2, at.z), Vector3(size.x - 0.08, 0.025, size.z - 0.08), col.darkened(0.06))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(at.x + sx * (hx - 0.05), at.y, at.z + sz * (hz - 0.05))
			P.lathe(steel, [[0.0, 0.0, Color(0.3, 0.3, 0.32)], [0.025, 0.0], [0.025, 0.03, col], [0.02, 0.035], [0.02, size.y - 0.04], [0.0, size.y - 0.04]], p, 10)


# A kitchen scale: a base with its dial to the front, a steel pan on top.
static func scale(steel: SurfaceTool, china: SurfaceTool, at: Vector3) -> void:
	_box(china, Transform3D.IDENTITY, at + Vector3(0, 0.05, 0), Vector3(0.2, 0.1, 0.18), Color(0.95, 0.6, 0.66), Color(0.96, 0.64, 0.7))
	P.into(china, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, 0.06, 0.088)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.006, Color(0.98, 0.97, 0.94)], [0.055, 0.006], [0.06, 0.0], [0.06, -0.006]], Vector3.ZERO, 14))
	P.tube(steel, [at + Vector3(0, 0.06, 0.096), at + Vector3(0.03, 0.09, 0.096)], 0.002, Color(0.7, 0.1, 0.1), 4)
	P.lathe(steel, [[0.02, 0.1, Color(0.78, 0.79, 0.81)], [0.02, 0.115], [0.12, 0.12], [0.14, 0.155], [0.11, 0.125], [0.0, 0.124]], at, 16)


# A china cup of piping bags, nozzles up.
static func piping_cup(china: SurfaceTool, paint: SurfaceTool, at: Vector3) -> void:
	P.lathe(china, [[0.0, 0.0, Color(0.62, 0.82, 0.86)], [0.05, 0.0], [0.06, 0.13], [0.064, 0.135], [0.057, 0.13], [0.0, 0.03]], at, 14)
	for i in 3:
		var a := TAU * i / 3.0
		var tilt := Basis(Vector3(cos(a + 1.5), 0, sin(a + 1.5)), 0.22)
		var base := at + Vector3(cos(a) * 0.018, 0.02, sin(a) * 0.018)
		P.into(paint, Transform3D(tilt, base), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, 0.0, Color(0.96, 0.95, 0.92)], [0.03, 0.16], [0.012, 0.22, Color(0.85, 0.86, 0.88)], [0.0, 0.25]], Vector3.ZERO, 8))


# A storage jar or tin (i picks which): pastel china, a lid with a knob, a label.
static func canister(china: SurfaceTool, paint: SurfaceTool, at: Vector3, i: int) -> void:
	var cols := [Color(0.95, 0.72, 0.78), Color(0.72, 0.88, 0.82), Color(0.98, 0.9, 0.66), Color(0.78, 0.76, 0.95), Color(0.97, 0.96, 0.93)]
	var col: Color = cols[posmod(i, cols.size())]
	var h := 0.18 + 0.04 * (posmod(i, 3) - 1)
	var r := 0.075 if i % 2 == 0 else 0.065
	P.lathe(china, [[0.0, 0.0, col], [r, 0.01], [r, h * 0.3], [r + 0.001, h * 0.3, Color(0.98, 0.97, 0.94)], [r + 0.001, h * 0.65], [r, h * 0.65, col], [r * 0.9, h]], at, 10)
	P.lathe(paint, [[r * 0.92, h - 0.004, col.darkened(0.08)], [r * 1.04, h], [r * 1.04, h + 0.02], [0.02, h + 0.03], [0.022, h + 0.05], [0.0, h + 0.055]], at, 10)


# Wire shelving: chrome posts, wire decks, tubs and bags and stacked pans on them.
static func wire_shelf(chrome: SurfaceTool, paint: SurfaceTool, at: Vector3, size: Vector3) -> void:
	var col := Color(0.82, 0.83, 0.85)
	var hx := size.x * 0.5 - 0.015
	var hz := size.z * 0.5 - 0.015
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := at + Vector3(sx * hx, 0, sz * hz)
			_tube(chrome, [p, p + Vector3(0, size.y, 0)], 0.013, col, 6)
	var decks := [0.18, 0.66, 1.14, 1.62]
	for y: float in decks:
		var yy := at.y + y
		var ring := [at + Vector3(-hx, y, -hz), at + Vector3(hx, y, -hz), at + Vector3(hx, y, hz), at + Vector3(-hx, y, hz), at + Vector3(-hx, y, -hz)]
		_tube(chrome, ring, 0.007, col, 5, false)
		for k in 6:
			var z := lerpf(-hz, hz, (k + 0.5) / 6.0)
			_tube(chrome, [at + Vector3(-hx, y + 0.004, z), at + Vector3(hx, y + 0.004, z)], 0.003, col, 3, false)
		if y > 1.0:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = int(y * 100.0)
		var x := -hx + 0.08
		while x < hx - 0.12:
			var kind := rng.randi() % 3
			if kind == 0:   # a tub with a lid
				var c := Color(0.97, 0.96, 0.93)
				P.lathe(paint, [[0.0, 0.0, c], [0.08, 0.0], [0.09, 0.16], [0.095, 0.165, Color(0.9, 0.42, 0.5) if rng.randf() < 0.5 else Color(0.4, 0.62, 0.85)], [0.095, 0.18], [0.0, 0.185]], Vector3(at.x + x + 0.06, yy + 0.008, at.z), 10)
				x += 0.22
			elif kind == 1:   # a paper bag of sugar, folded over at the top
				_box(paint, Transform3D.IDENTITY, Vector3(at.x + x + 0.08, yy + 0.008 + 0.13, at.z), Vector3(0.16, 0.26, 0.11), Color(0.86, 0.74, 0.55), Color(0.8, 0.68, 0.5))
				_box(paint, Transform3D.IDENTITY, Vector3(at.x + x + 0.08, yy + 0.008 + 0.27, at.z - 0.01), Vector3(0.158, 0.02, 0.06), Color(0.82, 0.7, 0.5))
				x += 0.22
			else:   # a stack of tins
				for s in 2:
					sheet_pan(chrome, Vector3(at.x + x + 0.12, yy + 0.008 + s * 0.026, at.z), Vector2(0.24, 0.36), 0.0)
				x += 0.3
