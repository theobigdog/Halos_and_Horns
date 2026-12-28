# What every look of the tree house (tree_house_looks.gd) shares: where its deck, stair, railing, walls and openings are, their solids (the same
# in every look: what one climbs, stands on and fits through never changes), and drawing helpers of a size between the pen's and a whole roof.
extends RefCounted

const Pen = preload("res://scripts/yard_sale_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

const DECK := 2.4
const HX := 1.6            # the deck: half as wide, and from z Z0 to Z1
const Z0 := -2.95
const Z1 := 0.05
const RUN := 2.45          # the stair's
const SX := -0.85          # its middle
const SW := 0.42           # half as wide
const WX := 1.15           # the hut's walls
const WZ0 := -2.72
const WZ1 := -1.02
const WM := (WZ0 + WZ1) * 0.5
const EAVE := DECK + 1.62
const RAIL := DECK + 0.80
const GAP := 0.10          # where the front railing starts, beside the stair
const DOOR := [-0.42, 0.42, DECK, DECK + 1.42]
const WINDOW := [-0.34, 0.34, DECK + 0.62, DECK + 1.22]
const ALONG_Z := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)   # a board lying along z


static func posts() -> Array:
	return [Vector3(-HX + 0.12, 0, Z0 + 0.12), Vector3(HX - 0.12, 0, Z0 + 0.12), Vector3(-HX + 0.12, 0, Z1 - 0.12), Vector3(HX - 0.12, 0, Z1 - 0.12)]


# The railing's three runs, along the ground: [from, to].
static func rails() -> Array:
	var p := posts()
	return [[p[2], p[0]], [p[3], p[1]], [Vector3(GAP, 0, Z1 - 0.12), p[3]]]


# The hut's walls: [middle of the foot line, along, outward, half as long, [what is open: from, to, foot, head]]
static func walls() -> Array:
	return [[Vector3(0, 0, WZ1), Vector3.RIGHT, Vector3.BACK, WX, [DOOR]], [Vector3(0, 0, WZ0), Vector3.RIGHT, Vector3.FORWARD, WX, []],
			[Vector3(WX, 0, WM), Vector3.BACK, Vector3.RIGHT, (WZ1 - WZ0) * 0.5, [WINDOW]], [Vector3(-WX, 0, WM), Vector3.BACK, Vector3.LEFT, (WZ1 - WZ0) * 0.5, [WINDOW]]]


# Everything solid but the roof, exactly as the first look has it (test_tree_house_looks.gd holds the two together).
static func solids(k: Pen) -> void:
	for p: Vector3 in posts():
		k.cyl(p + Vector3(0, (DECK + 0.93) * 0.5, 0), 0.09, DECK + 0.93)
	k.box(Vector3(0, DECK - 0.06, (Z0 + Z1) * 0.5), Vector3(HX * 2.0, 0.12, Z1 - Z0))
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(SX + sx * (SW + 0.035), 0.56, Z1 + RUN - 0.15), Vector3(0.05, 1.12, 0.05))
	k.hull([Vector3(SX - SW, 0, Z1 + RUN + 0.05), Vector3(SX + SW, 0, Z1 + RUN + 0.05), Vector3(SX - SW, DECK, Z1), Vector3(SX + SW, DECK, Z1), Vector3(SX - SW, DECK - 0.3, Z1), Vector3(SX + SW, DECK - 0.3, Z1),
			Vector3(SX - SW, 0, Z1 + RUN - 0.25), Vector3(SX + SW, 0, Z1 + RUN - 0.25)])
	for r: Array in rails():
		var a: Vector3 = r[0] + Vector3.UP * RAIL
		var b: Vector3 = r[1] + Vector3.UP * RAIL
		var d := b - a
		k.box((a + b) * 0.5 - Vector3.UP * 0.38, Vector3(0.05 if absf(d.x) < 0.1 else absf(d.x), 0.86, 0.05 if absf(d.z) < 0.1 else absf(d.z)))
	for w: Array in walls():
		var al: Vector3 = w[1]
		var out: Vector3 = w[2]
		for r: Array in Pen.cut(-w[3], w[3], DECK, EAVE, w[4]):
			k.box((w[0] as Vector3) + al * ((r[0] + r[1]) * 0.5) + Vector3.UP * ((r[2] + r[3]) * 0.5), Vector3(r[1] - r[0], 0.06, r[3] - r[2]), Basis(al, out, al.cross(out).normalized()))


# ---------------------------------------------------------------- where things lie on a wall

static func on_wall(w: Array, u: float, y: float, off := 0.0) -> Vector3:
	return (w[0] as Vector3) + (w[1] as Vector3) * u + Vector3.UP * y + (w[2] as Vector3) * off


static func upright(w: Array) -> Basis:   # (for a board: its grain up, its face out)
	return Basis(Vector3.UP, w[2], Vector3.UP.cross(w[2]))


static func level(w: Array) -> Basis:     # (its grain along the wall)
	return Basis(w[1], w[2], (w[1] as Vector3).cross(w[2]).normalized())


# For words and plates: x to the reader's right, y up, z out of the wall.
static func facing(w: Array, u: float, y: float, off: float, turn := 0.0) -> Transform3D:
	var out: Vector3 = w[2]
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out) * Basis(Vector3.BACK, turn), on_wall(w, u, y, off))


# What stands upright side by side along a wall, `step` wide, cut off at the openings: f(place of its middle, how tall, how wide, which, wall).
static func uprights(step: float, f: Callable, top := EAVE) -> void:
	var ws := walls()
	for wi in ws.size():
		var w: Array = ws[wi]
		var n := roundi(w[3] * 2.0 / step)
		for i in n:
			var u0: float = -w[3] + w[3] * 2.0 * i / n
			var u1: float = -w[3] + w[3] * 2.0 * (i + 1) / n
			for r: Array in Pen.cut(u0, u1, DECK, top, w[4]):   # (one that reaches into an opening is sawn off beside it)
				if r[1] - r[0] > 0.012:
					f.call(on_wall(w, (r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5), r[3] - r[2], r[1] - r[0], i, w, wi)


# What lies level along a wall, `step` high, cut off at the openings: f(place of its middle, how long, course, wall, which wall).
static func courses(step: float, f: Callable, y0 := DECK, y1 := EAVE) -> void:
	var ws := walls()
	var n := roundi((y1 - y0) / step)
	for wi in ws.size():
		var w: Array = ws[wi]
		for i in n:
			var y := lerpf(y0, y1, (i + 0.5) / n)
			for s: Array in Pen._spans(-w[3], w[3], y, w[4]):
				f.call(on_wall(w, (s[0] + s[1]) * 0.5, y), s[1] - s[0], i, w, wi)


# A frame of boards round every opening, inside and out alike; a sill under the windows.
static func frames(k: Pen, col: Color, sub: int, wide := 0.085, thick := 0.10, sill := true) -> void:
	for w: Array in walls():
		for h: Array in w[4]:
			for sg: float in [-1.0, 1.0]:
				k.board(on_wall(w, (h[1] if sg > 0.0 else h[0]) + sg * wide * 0.42, (h[2] - 0.005 + h[3]) * 0.5), Vector3(h[3] - h[2] + 0.005, thick, wide), upright(w), col, sub, 0.007)
			k.board(on_wall(w, (h[0] + h[1]) * 0.5, h[3] + wide * 0.40), Vector3(h[1] - h[0] + wide * 2.0 + 0.03, thick + 0.012, wide), level(w), col, sub, 0.007)
			if sill and h[2] > DECK + 0.1:
				k.board(on_wall(w, (h[0] + h[1]) * 0.5, h[2] - 0.022, 0.03), Vector3(h[1] - h[0] + wide * 2.0 + 0.06, 0.036, 0.19), Basis(w[1], Vector3.UP, (w[1] as Vector3).cross(Vector3.UP)), col, sub, 0.007)


static func corners(k: Pen, col: Color, sub: int, wide := 0.10, top := EAVE + 0.005) -> void:   # (a little past the walls each way: no two faces in one plane)
	for sx: float in [-1.0, 1.0]:
		for z: float in [WZ0, WZ1]:
			k.board(Vector3(sx * WX, (DECK - 0.005 + top) * 0.5, z), Vector3(top - DECK + 0.005, wide, wide), Basis(Vector3.UP, Vector3.BACK, Vector3.UP.cross(Vector3.BACK)), col, sub, 0.010)


# ---------------------------------------------------------------- the deck and the stair

static func deck(k: Pen, n: int, col: Callable, sub: int, end := Color(-1, 0, 0), ragged := 0.0) -> void:
	for i in n:
		var z := Z0 + (Z1 - Z0) * (i + 0.5) / n
		k.board(Vector3(ragged * 0.5 * (Pen.h(i, 43) - 0.5), DECK - 0.021, z), Vector3(HX * 2.0 + 0.05 + ragged * Pen.h(i, 42), 0.042, (Z1 - Z0) / n - 0.008), Basis(Vector3.UP, 0.05 * ragged * (Pen.h(i, 44) - 0.5)), col.call(i), sub, 0.006, 0, end)


static func beams(k: Pen, col: Color, sub: int, braces := true) -> void:
	for sx: float in [-1.0, 1.0]:
		k.board(Vector3(sx * (HX - 0.12), DECK - 0.115, (Z0 + Z1) * 0.5), Vector3(Z1 - Z0 + 0.06, 0.14, 0.075), ALONG_Z, col, sub, 0.008)
		for e: Array in [[Z0 + 0.12, 1.0], [Z1 - 0.12, -1.0]] if braces else []:
			var a := Vector3(sx * (HX - 0.12), DECK - 0.80, e[0])
			var b := Vector3(sx * (HX - 0.12), DECK - 0.18, float(e[0]) + 0.62 * float(e[1]))
			k.board((a + b) * 0.5, Vector3(a.distance_to(b), 0.05, 0.07), Pen.basis_x(b - a), col, sub, 0.006)


# f(which, the middle of its top, how far up 0..1) for each of the nine treads.
static func treads(f: Callable) -> void:
	for i in 9:
		var t := (i + 1) / 10.0
		f.call(i, Vector3(SX, DECK * t, Z1 + RUN * (1.0 - t) - 0.03), t)


# The two boards the treads sit between: [foot, head] each.
static func strings() -> Array:
	return [-1.0, 1.0].map(func(sx: float) -> Array: return [Vector3(SX + sx * SW, 0.02, Z1 + RUN), Vector3(SX + sx * SW, DECK - 0.09, Z1 + 0.02)])


# The line of the hand rail each side: [foot of its post, points along it].
static func handrails() -> Array:
	return [-1.0, 1.0].map(func(sx: float) -> Array:
		var x := SX + sx * (SW + 0.035)
		var c := Vector3(x, 0.0, Z1 + RUN - 0.15)
		return [c, [c + Vector3(0, 1.04, 0.0), c + Vector3(0, 1.85, -1.10), Vector3(x, DECK + 0.86, Z1 - 0.10)]])


# n places along each run of the railing, both ends left out: f(place on the top rail's line, along, which run, which one).
static func pickets(step: float, f: Callable) -> void:
	var rs := rails()
	for ri in rs.size():
		var a: Vector3 = rs[ri][0] + Vector3.UP * RAIL
		var b: Vector3 = rs[ri][1] + Vector3.UP * RAIL
		var n := roundi(a.distance_to(b) / step)
		for i in range(1, n):
			f.call(a.lerp(b, float(i) / n), (b - a).normalized(), ri, i)


# ---------------------------------------------------------------- roofs

# A tongue of a roof tile or a feather: w wide, l long, its tip round (1), pointed (0) or square (2); hung at xf's origin, down its -y, face +z.
static func tongue(w: float, l: float, tip := 1) -> PackedVector2Array:
	var hw := w * 0.5
	if tip == 0:
		return PackedVector2Array([Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, -l * 0.55), Vector2(0, -l), Vector2(-hw, -l * 0.55)])
	if tip == 2:
		return PackedVector2Array([Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, -l), Vector2(-hw, -l)])
	return PackedVector2Array([Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, -l + hw * 0.9), Vector2(hw * 0.72, -l + hw * 0.28), Vector2(0, -l), Vector2(-hw * 0.72, -l + hw * 0.28), Vector2(-hw, -l + hw * 0.9)])


# Tiles over a flat slope: `top` its upper edge's middle, `al` along that, `down` the slope, `nn` out of it.
static func tiles(k: Pen, top: Vector3, al: Vector3, down: Vector3, nn: Vector3, wide: float, long: float, w: float, step: float, col: Callable, sub: int, tip := 1, lift := 0.10) -> void:
	var rows := roundi(long / step)
	var n := roundi(wide / w)
	w = wide / n
	step = long / rows
	for r in range(rows - 1, -1, -1):
		for i in range(0, n + (r % 2)):
			var u := -wide * 0.5 + w * (i + (0.5 if r % 2 == 0 else 0.0))
			var ww := w - 0.008
			if r % 2 == 1 and i in [0, n]:   # (half ones at the ends)
				ww = w * 0.5 - 0.006
				u += w * 0.25 * (1.0 if i == 0 else -1.0)
			var tilt := Basis(al, 0.0)
			var y := -down.normalized()
			var z := nn
			var b := Basis(y.cross(z), y, z) * Basis(Vector3.RIGHT, -lift)
			var at := top + al * u + down.normalized() * (step * r) + nn * (0.016 + 0.004 * ((r + i) % 2))
			k.plate(tongue(ww, step * 1.42, tip if ww > w * 0.7 else 2), 0.012, Transform3D(b * tilt, at), col.call(r, i, rows), sub)


# The solid of a roof built up of level outlines: rings of places, one hull between each two.
static func stacked(k: Pen, rings: Array) -> void:
	for i in rings.size() - 1:
		k.hull((rings[i] as Array) + (rings[i + 1] as Array))


# A roof slope as one board, solid: its ridge edge from r0 to r1, going down by `down`, `thick` under its face.
static func slope(k: Pen, r0: Vector3, r1: Vector3, down: Vector3, thick: float, col: Color, sub: int, solid := true) -> void:
	var al := (r1 - r0).normalized()
	var nn := al.cross(down).normalized()
	if nn.y < 0.0:
		nn = -nn
	k.board((r0 + r1) * 0.5 + down * 0.5 - nn * thick * 0.5, Vector3(down.length(), thick, r0.distance_to(r1)), Basis(down.normalized(), nn, down.normalized().cross(nn)), col, sub, 0.006)
	if solid:
		k.hull([r0, r1, r0 + down, r1 + down, r0 - nn * thick, r1 - nn * thick, r0 + down - nn * thick, r1 + down - nn * thick])


# The two gable ends under a plain ridge, solid like the walls.
static func gables(k: Pen, ridge: float, col: Color, sub: int) -> void:
	for z: float in [WZ0, WZ1]:
		k.plate(PackedVector2Array([Vector2(-WX, EAVE), Vector2(WX, EAVE), Vector2(0, ridge - 0.03)]), 0.035, Transform3D(Basis(), Vector3(0, 0, z)), col, sub)
		k.hull([Vector3(-WX, EAVE, z - 0.03), Vector3(WX, EAVE, z - 0.03), Vector3(0, ridge - 0.04, z - 0.03), Vector3(-WX, EAVE, z + 0.03), Vector3(WX, EAVE, z + 0.03), Vector3(0, ridge - 0.04, z + 0.03)])


# An ellipse of places round (0, y, WM + dz), half as wide as rx and rz; p > 2 squares it.
static func oval(n: int, rx: float, rz: float, y: float, p := 2.0, dx := 0.0, dz := 0.0) -> Array:
	var out := []
	for i in n:
		var c := cos(TAU * i / n)
		var s := sin(TAU * i / n)
		var m := pow(pow(absf(c), p) + pow(absf(s), p), -1.0 / p)
		out.append(Vector3(dx + rx * c * m, y, WM + dz + rz * s * m))
	return out


# ---------------------------------------------------------------- small things

static func star(points: int, r: float, inner: float, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		out.append(Vector2.from_angle(PI * 0.5 + turn + PI * i / points) * (r if i % 2 == 0 else r * inner))
	return out


static func crescent(r: float, turn := 0.0, n := 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		out.append(Vector2.from_angle(lerpf(-2.1, 2.1, float(i) / n) + turn) * r)
	var c := Vector2.from_angle(PI + turn) * r * 0.42
	for i in range(1, n):
		var a := lerpf(1.63, -1.63, float(i) / n)
		out.append(c + Vector2.from_angle(a + turn) * r * 0.80)
	return out


static func disc(n: int, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(Vector2.from_angle(TAU * i / n) * r)
	return out


# Something wound round and up a post: from y0 to y1, r off its middle, `turns` times.
static func spiral(c: Vector3, r: float, y0: float, y1: float, turns: float, from: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var t := float(i) / n
		var a := from + TAU * turns * t
		out.append(c + Vector3(cos(a) * r, lerpf(y0, y1, t), sin(a) * r))
	return out


# A thorn or a spike: a cone from `at` along `d`, a little bent up.
static func thorn(k: Pen, at: Vector3, d: Vector3, long: float, r: float, col: Color, sub: int, n := 5, bend := 0.25) -> void:
	k.tube([at, at + d * long * 0.5, at + d * long * 0.96 + Vector3.UP * long * bend], [r, r * 0.55, 0.0004], n, col, sub, 0)


# A rivet or a stud: a low dome at `at`, facing `out`.
static func rivet(k: Pen, at: Vector3, out: Vector3, r: float, col: Color, sub := S.METAL, n := 6) -> void:
	k.lathe(at, [[r, 0.0], [r * 0.72, r * 0.5], [0.0, r * 0.68]], n, col, sub, Pen.basis_y(out))
