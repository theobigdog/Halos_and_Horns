# The pen the funfair's structures (funfair_pieces.gd) are drawn with: yard_sale_pen.gd's, with striped canvas roofs on a point, scalloped
# valances, rows of bulbs, horned finials, pennants and signs with bulbs round them. No random numbers but its own seeds.
extends "res://scripts/yard_sale_pen.gd"

const CRIMSON := Color(0.74, 0.10, 0.13)
const CREAM := Color(0.97, 0.88, 0.70)
const GOLD := Color(1.0, 0.72, 0.24)
const PLUM := Color(0.38, 0.14, 0.47)
const MARIGOLD := Color(0.98, 0.60, 0.15)
const TEAL := Color(0.07, 0.48, 0.49)
const PINK := Color(0.95, 0.36, 0.56)
const INK := Color(0.12, 0.08, 0.14)
const BULB := Color(1.0, 0.80, 0.42)
const IRON := Color(0.27, 0.24, 0.29)
const HEMP := Color(0.82, 0.70, 0.48)
const PINE := Color(0.72, 0.54, 0.36)
# stripe, stripe, trim
const SETS := [[CRIMSON, CREAM, GOLD], [PLUM, MARIGOLD, GOLD], [TEAL, CREAM, GOLD], [INK, MARIGOLD, CRIMSON]]
const SET_NAMES := ["Red and cream", "Plum and marigold", "Teal and cream", "Black and marigold"]


# How high a canvas roof is, t of the way from its eave (0) to its point (1): it hangs, flat at the eave and steep at the top.
static func hang(t: float) -> float:
	return 0.42 * t + 0.58 * pow(t, 2.3)


# A striped canvas roof on a point over the corners `base` (x, z; in order round it), its eave y0 up, its point y1. each: stripes to a side.
# drop: how deep its valance hangs. Solid, a hand thick, on top.
func canopy(base: Array, y0: float, y1: float, each: int, cols: Array, drop := 0.34, end := 0.97, rows := 8) -> void:
	var mid := Vector2.ZERO
	for q: Vector2 in base:
		mid += q / base.size()
	var nr := 0
	for i in base.size():
		var p: Vector2 = base[i]
		var q: Vector2 = base[(i + 1) % base.size()]
		var out := ((p + q) * 0.5 - mid).normalized()
		var wide := p.distance_to(q) / each
		var slope := p.distance_to(mid)
		for s in each:
			var col: Color = cols[nr % 2]
			nr += 1
			var place := func(t: float, u: float) -> Vector3:
				var e := p.lerp(q, (s + u) / each).lerp(mid, t)
				return Vector3(e.x, lerpf(y0, y1, hang(t)) + 0.018 * sin(PI * u) * (1.0 - t), e.y)
			sheet(rows, 2, func(a2: int, b2: int) -> Array:
				var t := end * a2 / rows
				var u := b2 / 2.0
				return [place.call(t, u), a(col, 0.0), Vector2(u * wide * (1.0 - t), t * slope), Vector2(minf(u, 1.0 - u) * wide * (1.0 - t) + 0.001, 1.0)], Vector3(out.x, 1.5, out.y), 0, cloth)
			# the valance: a tongue to each stripe, edged
			for band in 2:
				var c2: Color = col if band == 0 else cols[2]
				sheet(2 if band == 0 else 1, 6, func(a2: int, b2: int) -> Array:
					var u := b2 / 6.0
					var deep := drop * (0.62 + 0.38 * pow(sin(PI * clampf(u, 0.0, 1.0)), 0.7))
					var v := (deep - 0.045) * a2 / 2.0 if band == 0 else deep - 0.045 * (1 - a2)
					var e := p.lerp(q, (s + u) / each) + out * (0.012 + 0.05 * v)
					return [Vector3(e.x, y0 + 0.01 - v, e.y), a(c2, 0.35 * v), Vector2(u * wide, v), Vector2(1.0, deep - v + 0.001 if band == 1 else 1.0)], Vector3(out.x, 0, out.y), 0, cloth)
		# a rope sewn into the eave, and one up each corner
		tube([Vector3(p.x, y0 + 0.012, p.y), Vector3(q.x, y0 + 0.012, q.y)], 0.020, 7, cols[2], S.GLOSS)
		var up := []
		for r in 7:
			var t := end * r / 6.0
			var e := p.lerp(mid, t)
			up.append(Vector3(e.x, lerpf(y0, y1, hang(t)) + 0.012, e.y))
		tube(up, 0.017, 6, cols[2], S.GLOSS)
		var cuts := [0.0, 0.34, 0.68, 1.0]
		for r in 3:
			var pts := []
			for t: float in [cuts[r], cuts[r + 1]]:
				for e: Vector2 in [p.lerp(mid, minf(t, 0.985)), q.lerp(mid, minf(t, 0.985))]:
					pts.append(Vector3(e.x, lerpf(y0, y1, hang(t)), e.y))
					pts.append(Vector3(e.x, lerpf(y0, y1, hang(t)) - 0.10, e.y))
			hull(pts)


static func rect(hx: float, hz: float) -> Array:
	return [Vector2(-hx, hz), Vector2(hx, hz), Vector2(hx, -hz), Vector2(-hx, -hz)]


static func ngon(n: int, apothem: float) -> Array:   # (its first side looks to +z)
	var out := []
	for i in n:
		var an := PI * 0.5 + PI / n - TAU * i / n
		out.append(Vector2(cos(an), sin(an)) * apothem / cos(PI / n))
	return out


# A gold ball with two horns on a turned foot: what every point here ends in. Gives the height of its top.
func finial(c: Vector3, s := 1.0, col := GOLD, horns := CRIMSON) -> void:
	lathe(c, [[0.0, -0.10 * s], [0.10 * s, -0.10 * s], [0.115 * s, 0.0], [0.05 * s, 0.05 * s], [0.045 * s, 0.10 * s], [0.075 * s, 0.13 * s], [0.0, 0.15 * s]], 14, col, S.METAL)
	egg(c + Vector3(0, 0.24 * s, 0), Vector3(0.12, 0.12, 0.12) * s, 9, 14, col, S.METAL)
	for sx: float in [-1.0, 1.0]:
		horn(c + Vector3(sx * 0.075 * s, 0.30 * s, 0), Vector3(sx, 0, 0), 0.24 * s, 0.040 * s, horns, 8)


# A pennant in the wind on a thin pole that stands on c.
func pennant(c: Vector3, tall: float, long: float, one: Color, two: Color) -> void:
	tube([c, c + Vector3(0, tall, 0)], 0.018, 7, PINE, S.WOOD, 2)
	egg(c + Vector3(0, tall + 0.02, 0), Vector3(0.035, 0.035, 0.035), 5, 8, GOLD, S.METAL)
	for band in 3:
		var col := one if band % 2 == 0 else two
		sheet(8, 1, func(i: int, j: int) -> Array:
			var u := i / 8.0
			var v := (band + j) / 3.0
			var half := 0.19 * (1.0 - 0.82 * u)
			return [c + Vector3(0.02 + long * u, tall - 0.21 + half * (1.0 - 2.0 * v) - 0.05 * u, 0.05 * sin(u * 5.0)), a(col, 0.9 * u), Vector2(long * u, v * 0.38), Vector2(1.0, 1.0)], Vector3.BACK, 0, cloth)


# Bulbs along a line of places, `gap` metres apart or as near as fits, each in its little brass cup. out: which way they look. foot: the cups' undersides show.
func bulbs(pts: Array, gap: float, out: Vector3, r := 0.034, closed := false, foot := false, cols := [BULB]) -> void:
	var line := pts.duplicate()
	if closed:
		line.append(pts[0])
	var long := 0.0
	for i in line.size() - 1:
		long += (line[i] as Vector3).distance_to(line[i + 1])
	var n := maxi(roundi(long / gap), 1)
	var to := out.normalized()
	for i in (n if closed else n + 1):
		var left := long * i / n
		var at_ := line[0] as Vector3
		for q in line.size() - 1:
			var d := (line[q] as Vector3).distance_to(line[q + 1])
			if left <= d + 0.0001:
				at_ = (line[q] as Vector3).lerp(line[q + 1], left / maxf(d, 0.0001))
				break
			left -= d
		lathe(at_, ([[0.0, -0.004]] if foot else []) + [[r * 0.75, -0.004], [r * 0.72, r * 0.5]], 7, GOLD.darkened(0.3), S.METAL, basis_y(to))
		egg(at_ + to * r * 1.0, Vector3(r, r * 1.12, r), 5, 7, a(cols[i % cols.size()], 1.0), S.GLOW, basis_y(to), 0.0, 1)


# A post of square timber with a painted band at its foot and head. Solid.
func post(foot: Vector3, tall: float, thick: float, col: Color, trim: Color) -> void:
	board(foot + Vector3(0, tall * 0.5, 0), Vector3(tall, thick, thick), Basis(Vector3.BACK, PI * 0.5), col, S.PAINT, 0.008, 2)
	for y: float in [0.09, tall - 0.12]:
		board(foot + Vector3(0, y, 0), Vector3(thick + 0.03, 0.05, thick + 0.03), Basis(), trim, S.PAINT, 0.006)
	box(foot + Vector3(0, tall * 0.5, 0), Vector3(thick, tall, thick))


# Boards upright side by side from x0 to x1 (along `al` through o), y0 to y1, in turns of two colors. Solid as one.
func planks(o: Vector3, al: Vector3, out: Vector3, x0: float, x1: float, y0: float, y1: float, cols: Array, wide := 0.24, thick := 0.035, solid_too := true, sub := S.PAINT) -> void:
	var n := maxi(roundi((x1 - x0) / wide), 1)
	var w := (x1 - x0) / n
	for i in n:
		var c: Color = cols[i % cols.size()]
		board(o + al * (x0 + w * (i + 0.5)) + Vector3.UP * ((y0 + y1) * 0.5), Vector3(y1 - y0, thick, w - 0.004), Basis(Vector3.UP, out, Vector3.UP.cross(out)), c.darkened(0.07 * h(i, int(x0 * 10.0) + 40)), sub, 0.005, 2 if y0 < 0.01 else 0)
	if solid_too:
		box(o + al * ((x0 + x1) * 0.5) + Vector3.UP * ((y0 + y1) * 0.5), Vector3(x1 - x0, y1 - y0, maxf(thick, 0.08)), Basis(al, Vector3.UP, al.cross(Vector3.UP)))


# A sign: a board with its top bowed up and its ends cut in, lettering, a gilt edge and bulbs round it. xf: its middle, looking to +z.
func sign(xf: Transform3D, wide: float, tall: float, text: String, face: Color, ink: Color, edge_ := GOLD, lit := true, below := "") -> void:
	var o := PackedVector2Array()
	var hx := wide * 0.5
	var hy := tall * 0.5
	for i in 13:
		var u := -1.0 + 2.0 * i / 12.0
		o.append(Vector2(u * hx, hy * (0.72 + 0.42 * (1.0 - u * u))))
	o.append_array(PackedVector2Array([Vector2(hx * 0.965, hy * 0.35), Vector2(hx * 0.965, -hy * 0.35), Vector2(hx, -hy * 0.72), Vector2(hx * 0.90, -hy), Vector2(-hx * 0.90, -hy), Vector2(-hx, -hy * 0.72), Vector2(-hx * 0.965, -hy * 0.35), Vector2(-hx * 0.965, hy * 0.35)]))
	plate(o, 0.05, xf, face, S.GLOSS)
	var rim := []
	var inner := []
	for q in o:
		rim.append(xf * Vector3(q.x, q.y, 0.026))
		inner.append(xf * Vector3(q.x * (1.0 - 0.055 / hx), q.y * (1.0 - 0.055 / hy), 0.028))
	tube(rim, 0.017, 6, edge_, S.METAL, 0, true)
	var room := tall * (0.46 if below == "" else 0.40)
	words(text, flat(xf * Transform3D(Basis(), Vector3(0, -room * 0.5 if below == "" else -room * 0.18, 0.0262))), room, ink, {"weight": 0.23, "gap": 0.24, "bounce": 0.25, "fit": wide * 0.80, "shadow": [INK, 0.012, -0.012]})
	if below != "":
		words(below, flat(xf * Transform3D(Basis(), Vector3(0, -hy * 0.74, 0.0262))), tall * 0.18, ink, {"weight": 0.2, "gap": 0.28, "fit": wide * 0.74})
	if lit:
		bulbs(inner, 0.17, xf.basis.z, 0.022, true)


# A star with n points, flat: its outline.
static func star(n: int, r: float, r2: float, turn := 0.0) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n * 2:
		o.append(Vector2.from_angle(PI * 0.5 + turn + PI * i / n) * (r if i % 2 == 0 else r2))
	return o
