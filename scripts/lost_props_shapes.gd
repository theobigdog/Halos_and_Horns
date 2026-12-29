# The shapes of the lost things (lost_props.gd): umbrellas left open, suitcases, backpacks, rolled-up pairs of socks, a box of marbles.
# Each is one bag of triangles of one material (lost_props_shaders.gd). Meters, front +z, up y.
# big_umbrella() is the same umbrella made big and upright, for the ones that hang in the hall.
extends RefCounted

const S = preload("res://scripts/winter_shapes.gd")   # (Bag, skin, tube, turn, egg, smooth)
const M = preload("res://scripts/lost_props_shaders.gd")
const FK = preload("res://scripts/fine_kit.gd")
const Fold = preload("res://scripts/umbrella_fold.gd")

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

const STEEL := Color(0.62, 0.64, 0.68)
const BRASS := Color(0.95, 0.72, 0.34)
const WHITE := Color(0.965, 0.945, 0.895)

# cloth, handle, metal (and the cloth of every other panel)
const UMBRELLAS := {
	"red": [Color(0.8, 0.11, 0.1), Color(0.5, 0.27, 0.12), BRASS],
	"yellow": [Color(0.97, 0.72, 0.12), Color(0.66, 0.42, 0.2), STEEL],
	"blue": [Color(0.09, 0.27, 0.6), Color(0.42, 0.24, 0.13), STEEL, Color(0.42, 0.68, 0.88)],
	"green": [Color(0.12, 0.45, 0.25), Color(0.58, 0.34, 0.16), BRASS],
	"pink": [Color(0.94, 0.45, 0.6), Color(0.72, 0.5, 0.28), BRASS],
}


static func build(id: String) -> S.Bag:
	var a := id.split("_")
	match a[1]:
		"umbrella": return umbrella(UMBRELLAS.keys().find(a[2]))
		"suitcase": return suitcase(a[2])
		"backpack": return _grown(daypack(), 1.1) if a[2] == "purple" else _grown(rucksack(), 1.08)
		"socks": return _grown(socks(a[2]), 1.04)
	return marbles()


# The whole thing, k times as big (so there is something to hide as).
static func _grown(b: S.Bag, k: float) -> S.Bag:
	for i in b.v.size():
		b.v[i] *= k
	return b


# ---------------------------------------------------------------- tools

static func at(x: float, y: float, z: float, bas := Basis()) -> Transform3D:
	return Transform3D(bas, Vector3(x, y, z))


# Its y axis along `d` (for what is turned round something that doesn't stand up).
static func along(d: Vector3, p: Vector3) -> Transform3D:
	d = d.normalized()
	var x := d.cross(Z if absf(d.z) < 0.9 else Y).normalized()
	return Transform3D(Basis(x, d, x.cross(d)), p)


# A board with its edges broken: full size s, its grain along its longest side; c carries its substance. 44 triangles.
static func board(b: S.Bag, xf: Transform3D, s: Vector3, e: float, c: Color, uv2 := Vector2.ZERO) -> void:
	var h := s * 0.5
	var l := s.max_axis_index()
	var worn := c.lightened(0.14)
	worn.a = c.a
	var pt := func(ax: int, sg: Vector3) -> Vector3:
		var p := sg * (h - Vector3.ONE * e)
		p[ax] = sg[ax] * h[ax]
		return p
	var v := func(p: Vector3, n: Vector3, ax: int, edge: bool) -> Array:
		var uv := Vector2(100.0 + p[(l + 1) % 3], p[(l + 2) % 3]) if ax == l else Vector2(p[l], p[3 - ax - l])
		return [xf * p, (xf.basis * n).normalized(), worn if edge else c, uv, uv2]
	for ax in 3:
		var i := (ax + 1) % 3
		var j := (ax + 2) % 3
		for sg: float in [1.0, -1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var q := []
			for o: Array in [[1, 1], [1, -1], [-1, -1], [-1, 1]]:
				var k := n
				k[i] = o[0]
				k[j] = o[1]
				q.append(v.call(pt.call(ax, k), n, ax, false))
			b.quad(q[0], q[1], q[2], q[3])
		for si: float in [1.0, -1.0]:   # the four edges running along this axis
			for sj: float in [1.0, -1.0]:
				var n := Vector3.ZERO
				n[i] = si
				n[j] = sj
				var k0 := n
				var k1 := n
				k0[ax] = 1.0
				k1[ax] = -1.0
				var f := i if i != l else j
				b.quad(v.call(pt.call(i, k0), n, f, true), v.call(pt.call(i, k1), n, f, true), v.call(pt.call(j, k1), n, f, true), v.call(pt.call(j, k0), n, f, true))
	for x: float in [1.0, -1.0]:
		for y: float in [1.0, -1.0]:
			for z: float in [1.0, -1.0]:
				var n := Vector3(x, y, z)
				var f := (l + 1) % 3
				b.tri(v.call(pt.call(0, n), n, f, true), v.call(pt.call(1, n), n, f, true), v.call(pt.call(2, n), n, f, true))


# S.skin, turned so that its middle row faces `out` in column j.
static func skin(b: S.Bag, g: Array, out: Vector3, wrap := false, j := 0) -> void:
	var i := g.size() / 2
	var du: Vector3 = (g[mini(i + 1, g.size() - 1)][j][0] as Vector3) - g[i - 1][j][0]
	var dv: Vector3 = (g[i][j + 1][0] as Vector3) - g[i][j][0]
	S.skin(b, g, dv.cross(du).dot(out) < 0.0, wrap)


# A grid as S.skin takes it, one smooth surface, but every strip between two rows with a color and a uv2 of its own: band(row) -> [color, uv2].
static func banded(b: S.Bag, g: Array, band: Callable) -> void:   # (wrapped, its outer side out as S.turn's)
	var m := g.size()
	var n: int = g[0].size()
	var nor := []
	for i in m:
		var c := Vector3.ZERO
		for j in n - 1:
			c += g[i][j][0]
		c /= n - 1
		var row := []
		for j in n:
			var du: Vector3 = (g[mini(i + 1, m - 1)][j][0] as Vector3) - g[maxi(i - 1, 0)][j][0]
			var dv: Vector3 = (g[i][j + 1 if j < n - 1 else 1][0] as Vector3) - g[i][j - 1 if j > 0 else n - 2][0]
			if dv.length_squared() < 1e-10:   # (a pole: straight out along the axis)
				var near := Vector3.ZERO
				for q in n - 1:
					near += g[i + 1 if i == 0 else i - 1][q][0]
				row.append((c - near / (n - 1)).normalized())
			else:
				row.append(dv.cross(du).normalized())
		nor.append(row)
	for i in m - 1:
		var how: Array = band.call(i)
		for j in n - 1:
			var q := []
			for e: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var c: Array = g[e.x][e.y]
				q.append([c[0], nor[e.x][e.y], how[0], c[2], how[1]])
			b.quad(q[0], q[1], q[2], q[3])


# A strap in the air: pts its middle line, sides which way its width runs, hw half its width, th its thickness; soft edges, both ends shut.
# plain: a narrow one, of half the triangles.
static func strap(b: S.Bag, pts: Array, sides: Array, hw: float, th: float, c: Color, uv2: Vector2, loop := false, plain := false) -> void:
	var SEC := [[1.0, -0.3], [1.0, 0.3], [0.86, 0.5], [-0.86, 0.5], [-1.0, 0.3], [-1.0, -0.3], [-0.86, -0.5], [0.86, -0.5]]
	if plain:
		SEC = [[1.0, 0.0], [0.8, 0.5], [-0.8, 0.5], [-1.0, 0.0], [0.0, -0.5]]
	var n := SEC.size()
	var g := []
	var m := pts.size()
	var run := 0.0
	for i in (m + 1 if loop else m):
		var p: Vector3 = pts[i % m]
		var t: Vector3 = ((pts[(i + 1) % m] if loop or i < m - 1 else p) as Vector3) - (pts[(i - 1 + m) % m] if loop or i > 0 else p)
		t = t.normalized()
		var sd: Vector3 = sides[i % m]
		sd = (sd - t * sd.dot(t)).normalized()
		var up := t.cross(sd)
		if i > 0:
			run += p.distance_to(pts[(i - 1) % m])
		var row := []
		for j in n:
			var s: Array = SEC[j]
			var s1: Array = SEC[(j + 1) % n]
			var out := (sd * (float(s1[1]) - float(s[1])) * th - up * (float(s1[0]) - float(s[0])) * hw).normalized()
			row.append([[p + sd * float(s[0]) * hw + up * float(s[1]) * th, out, c, Vector2(run, float(s[0]) * hw), uv2], [p + sd * float(s1[0]) * hw + up * float(s1[1]) * th, out, c, Vector2(run, float(s1[0]) * hw), uv2]])
		g.append(row)
	for i in g.size() - 1:
		for j in n:
			b.quad(g[i][j][0], g[i][j][1], g[i + 1][j][1], g[i + 1][j][0])
	if loop:
		return
	for e: int in [0, m - 1]:
		var out: Vector3 = ((pts[0] as Vector3) - pts[1] if e == 0 else (pts[m - 1] as Vector3) - pts[m - 2]).normalized()
		for j in range(1, n - 1):
			b.tri([g[e][0][0][0], out, c, Vector2.ZERO, uv2], [g[e][j][0][0], out, c, Vector2.ZERO, uv2], [g[e][j + 1][0][0], out, c, Vector2.ZERO, uv2])


# A buckle's frame: a rounded rectangle of wire, w x h, in xf's x and y, its tongue across it.
static func buckle(b: S.Bag, xf: Transform3D, w: float, h: float, r: float, c: Color, tongue := true) -> void:
	var pts := []
	for q: Array in [[1, 0.6], [0.7, 1], [-0.7, 1], [-1, 0.6], [-1, -0.6], [-0.7, -1], [0.7, -1], [1, -0.6]]:
		pts.append(xf * Vector3(float(q[0]) * w * 0.5, float(q[1]) * h * 0.5, 0.0))
	S.tube(b, pts, r, c, 5 if tongue else 4, Vector2.ZERO, true)
	if tongue:
		S.tube(b, [xf * Vector3(0, h * 0.5, r * 0.4), xf * Vector3(0, 0, r * 1.5), xf * Vector3(0, -h * 0.56, r * 1.3)], r * 0.75, c, 4, Vector2.ZERO)


# A domed stud standing out along d.
static func stud(b: S.Bag, p: Vector3, d: Vector3, r: float, c: Color, n := 7) -> void:
	S.turn(b, along(d, p), [[r, -0.003], [r, r * 0.16], [r * 0.66, r * 0.5], [0.0, r * 0.66]], n, c, Vector2.ZERO)


# ---------------------------------------------------------------- stuffed things

# A soft-cornered body: |x/h|^p + ... = 1 round c, then bent by bend(place). Everything sewn to it is laid on by the same sum, so nothing floats
# and nothing sinks in: q is a place told from its middle, brought out to its skin, `out` meters above it.
class Soft:
	var c := Vector3.ZERO
	var h := Vector3.ONE
	var p := 4.0
	var bend := Callable()

	func _init(mid: Vector3, half: Vector3, power: float, bent := Callable()) -> void:
		c = mid
		h = half
		p = power
		bend = bent

	func at(q: Vector3, out := 0.0) -> Vector3:
		var u := (q / h).abs()
		var s := q * pow(pow(u.x, p) + pow(u.y, p) + pow(u.z, p), -1.0 / p)
		if out != 0.0:
			var w := (s / h).abs()
			s += Vector3(signf(s.x) * pow(w.x, p - 1.0) / h.x, signf(s.y) * pow(w.y, p - 1.0) / h.y, signf(s.z) * pow(w.z, p - 1.0) / h.z).normalized() * out
		return bend.call(c + s) if bend.is_valid() else c + s

	# The way it faces at q, t1 and t2 two ways along it there.
	func facing(q: Vector3, t1: Vector3, t2: Vector3, out := 0.0) -> Vector3:
		var n := (at(q + t1 * 0.004, out) - at(q - t1 * 0.004, out)).cross(at(q + t2 * 0.004, out) - at(q - t2 * 0.004, out)).normalized()
		return n if n.dot(at(q, out + 0.01) - at(q, out)) > 0.0 else -n

	# Something lying on it at q: x along `way`, z off it.
	func frame(q: Vector3, way: Vector3, out := 0.0) -> Transform3D:
		var x := (at(q + way * 0.004, out) - at(q - way * 0.004, out)).normalized()
		var other := way.cross(q).normalized()
		var z := facing(q, way, other, out)
		z = (z - x * z.dot(x)).normalized()
		return Transform3D(Basis(x, z.cross(x), z), at(q, out))


const CUTS := [-1.0, -0.84, -0.5, 0.0, 0.5, 0.84, 1.0]


# The skin of a stuffed body. rows: where it is cut going up; ink(axis, side, how high -1..1) -> color; rub: how rubbed at its edges.
static func stuffed(b: S.Bag, o: Soft, cx: Array, cy: Array, cz: Array, col: Callable, rub := 0.5, skip := []) -> void:
	var cuts := [cx, cy, cz]
	for ax in 3:
		var ui := (ax + 1) % 3
		var wi := (ax + 2) % 3
		var cu: Array = cuts[ui]
		var cw: Array = cuts[wi]
		for sg: float in [1.0, -1.0]:
			if [ax, sg] in skip:
				continue
			var t1 := Vector3.ZERO
			var t2 := Vector3.ZERO
			t1[ui] = 1.0
			t2[wi] = 1.0
			var g := []
			for a: float in cu:
				var row := []
				for d: float in cw:
					var q := Vector3.ZERO
					q[ax] = sg * o.h[ax]
					q[ui] = a * o.h[ui]
					q[wi] = d * o.h[wi]
					var edge := maxf(smoothstep(0.7, 1.0, absf(a)), smoothstep(0.7, 1.0, absf(d)))
					row.append([o.at(q), o.facing(q, t1, t2), Color.WHITE, Vector2(q[ui], q[wi]), Vector2(0, edge * rub)])
				g.append(row)
			for i in cu.size() - 1:
				for j in cw.size() - 1:
					var hi := 0.0 if ax == 1 else ((float(cu[i]) + float(cu[i + 1])) * 0.5 if ui == 1 else (float(cw[j]) + float(cw[j + 1])) * 0.5)
					var c: Color = col.call(ax, sg, hi if ax != 1 else sg)
					var q := []
					for e: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
						var v: Array = (g[e.x][e.y] as Array).duplicate()
						v[2] = c
						q.append(v)
					b.quad(q[0], q[1], q[2], q[3])


# A point u (0..1) along a line of points.
static func _on(path: Array, u: float) -> Vector3:
	var f := clampf(u, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(f), path.size() - 2)
	return (path[i] as Vector3).lerp(path[i + 1], f - i)


# A strip of something sewn on a stuffed body along `path` (places told from its middle), its width along `side`: sec [[across -1..1, height], ...].
# lift(u): how much higher it runs there; trim(s): how much of the path it goes, s across (a rounded end). Its ends are tucked in. Gives its rows.
static func lay(b: S.Bag, o: Soft, path: Array, side: Vector3, sec: Array, hw: float, rows: int, c: Color, uv2: Vector2, lift := Callable(), trim := Callable()) -> Array:
	var g := []
	var run := 0.0
	var was := Vector3.ZERO
	for i in range(-1, rows + 2):
		var u := clampf(float(i) / rows, 0.0, 1.0)
		var up: float = lift.call(u) if lift.is_valid() else 0.0
		var mid := o.at(_on(path, u), up)
		if i > 0:
			run += mid.distance_to(was)
		was = mid
		var row := []
		for s: Array in sec:
			var uu: float = u * (float(trim.call(s[0])) if trim.is_valid() else 1.0)
			var high: float = float(s[1]) + up if i >= 0 and i <= rows else -0.003
			row.append([o.at(_on(path, uu) + side * float(s[0]) * hw, high), c, Vector2(run, float(s[0]) * hw), uv2])
		g.append(row)
	var m := g.size() / 2
	var a := _on(path, float(m - 1) / rows)
	var n: int = sec.size() / 2
	var du: Vector3 = (g[m + 1][n][0] as Vector3) - g[m - 1][n][0]
	var dv: Vector3 = (g[m][n + 1][0] as Vector3) - g[m][n - 1][0]
	S.skin(b, g, dv.cross(du).dot(o.at(a, 0.02) - o.at(a)) < 0.0)
	return g


const TAPE := [[-1.0, -0.002], [-1.0, 0.0016], [-0.42, 0.0024], [-0.3, 0.0054], [0.3, 0.0054], [0.42, 0.0024], [1.0, 0.0016], [1.0, -0.002]]
const FLAT := [[-1.0, -0.002], [-1.0, 0.0026], [-0.86, 0.0038], [0.86, 0.0038], [1.0, 0.0026], [1.0, -0.002]]
const DEEP := [[-1.0, -0.0062], [-1.0, 0.0026], [-0.86, 0.0038], [0.86, 0.0038], [1.0, 0.0026], [1.0, -0.0062]]   # (one that runs over the edge of something)
const CLOTH := [[-1.0, -0.002], [-1.0, 0.004], [-0.94, 0.0068], [-0.5, 0.007], [0.0, 0.0072], [0.5, 0.007], [0.94, 0.0068], [1.0, 0.004], [1.0, -0.002]]


# ---------------------------------------------------------------- the umbrella

const RIBS := 8
const REACH := 0.55       # a rib's length, seen from above
const STRAP := 0.044      # how thick it is where it is tied up


# Upright, the foot of its crook at y 0 on the axis of its shaft, scaled by k. tall: from there to its crown; dome: how far its rim hangs
# below that. rows, cols: how finely a panel is cut. open: 1, or on its way to furled, 0 (umbrella_fold.gd).
static func _umbrella(b: S.Bag, xf: Transform3D, k: float, look: int, tall: float, dome: float, rows: int, cols: int, hooked := 0.0, open := 1.0) -> void:
	var u: Array = UMBRELLAS.values()[look]
	var cloth := M.ink("canopy", u[0])
	var steel := M.ink("metal", Color(0.3, 0.31, 0.34))
	var bright := M.ink("metal", u[2])
	var wood := M.ink("cane", u[1])
	var t := xf * Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO)
	var rib := func(v: float) -> Vector2: return Vector2(REACH * v, tall - dome * v * v)
	var now := Fold.Rib.new(rib, 0.04, open)
	var on := func(a0: float, f: float, v: float, down: float) -> Vector3:   # f -1..1 across the panel between the ribs at a0 and the next
		var e := 1.0 - f * f
		var s := v * (1.0 - 0.075 * e * v * v)
		var p: Vector2 = rib.call(s)
		var a1 := a0 + TAU / RIBS
		var q := Vector3(cos(a0) * p.x, p.y, sin(a0) * p.x).lerp(Vector3(cos(a1) * p.x, p.y, sin(a1) * p.x), f * 0.5 + 0.5)
		var am := (a0 + a1) * 0.5
		var into := Vector3(cos(am) * -0.4, -0.92, sin(am) * -0.4)
		return Fold.cloth(now, RIBS, a0, f, s, q + into * (0.016 * e * sin(PI * pow(v, 0.8) * 0.86) + down), STRAP, down)
	# the runner that holds the stretchers: down the shaft it goes, not as far as the handle
	var run := tall - dome * 0.93
	if open < 1.0:
		var far: Vector2 = (rib.call(0.52) as Vector2) - Vector2(0.014, run + 0.011)
		var to := now.over(0.52, -0.011)
		run = maxf(to.y - sqrt(maxf(far.length_squared() - pow(to.x - 0.014, 2.0), 0.0)), 0.325)
	for i in RIBS:
		var a0 := TAU * (i + 0.5) / RIBS
		var skins := []
		var panel := M.ink("canopy", u[3]) if u.size() > 3 and i % 2 == 1 else cloth
		for inside: int in [0, 1]:
			var g := []
			for r in rows + 1:
				var v := float(r) / rows
				var row := []
				for c in cols + 1:
					var f := 2.0 * c / cols - 1.0
					row.append([t * (on.call(a0, f, v, 0.0025 * inside) as Vector3), panel, Vector2(f * v * sin(PI / RIBS) + 10.0 * look, v * (1.0 - 0.075 * (1.0 - f * f) * v * v) + 10.0 * inside), Vector2(0, REACH * k)])
				g.append(row)
			S.skin(b, g, inside == 1)
			skins.append(g[rows])
		var out := Vector3(cos(a0 + PI / RIBS), -0.5, sin(a0 + PI / RIBS)).normalized()
		out = (xf.basis * out).normalized()
		for c in cols:
			var q := []
			for e: Array in [skins[0][c], skins[0][c + 1], skins[1][c + 1], skins[1][c]]:
				q.append([e[0], out, e[1], e[2], e[3]])
			b.quad(q[0], q[1], q[2], q[3])
		# its rib, the little cap on the rib's end, the stretcher that holds it up
		var d := Vector3(cos(a0), 0, sin(a0))
		var pts := []
		for r in 7:
			var p := now.over(lerpf(0.035, 1.0, r / 6.0), -0.0062)
			pts.append(t * (d * p.x + Y * p.y))
		S.tube(b, pts, 0.0029 * k, steel, 4, Vector2.ZERO)
		var p0 := now.at(0.975)
		var p1 := now.at(1.0)
		var dir := (d * (p1.x - p0.x) + Y * (p1.y - p0.y)).normalized()
		p1 = now.over(1.0, -0.003)
		var at := d * p1.x + Y * p1.y
		S.tube(b, [t * (at - dir * 0.013), t * (at + dir * 0.004), t * (at + dir * 0.011), t * (at + dir * 0.0165)], [0.0052 * k, 0.0075 * k, 0.0068 * k, 0.0], bright, 6, Vector2.ZERO)
		var m := now.over(0.52, -0.011)
		var joint := d * m.x + Y * m.y
		S.tube(b, [t * (d * 0.014 + Y * run), t * joint], 0.0026 * k, steel, 4, Vector2.ZERO)
		var along := now.at(0.55) - now.at(0.52)
		var w := (d * along.x + Y * along.y).normalized() * 0.011
		S.tube(b, [t * (joint - w), t * (joint + w)], 0.0062 * k, steel, 4, Vector2.ZERO)
	# up the shaft
	S.tube(b, [t * Vector3(0, 0.25, 0), t * Vector3(0, tall - 0.004, 0)], 0.0068 * k, bright, 9, Vector2.ZERO)
	S.turn(b, t * at(0, run - (tall - dome * 0.93), 0), [[0.0068, tall - dome - 0.045], [0.0115, tall - dome - 0.043], [0.0115, tall - dome * 0.93 - 0.012], [0.0185, tall - dome * 0.93 - 0.007], [0.0185, tall - dome * 0.93 + 0.007], [0.0068, tall - dome * 0.93 + 0.009]], 10, steel, Vector2.ZERO)
	S.turn(b, t, [[0.0068, tall - 0.024], [0.023, tall - 0.02], [0.023, tall - 0.007], [0.0068, tall - 0.004]], 10, steel, Vector2.ZERO)
	S.turn(b, t, [[0.036, tall - 0.004], [0.031, tall + 0.003], [0.013, tall + 0.008], [0.0095, tall + 0.013]], 12, cloth, Vector2(0, REACH * k))
	S.turn(b, t, [[0.0118, tall + 0.008], [0.0118, tall + 0.016], [0.0085, tall + 0.02], [0.0066, tall + 0.062], [0.0045, tall + 0.068], [0.0, tall + 0.069]], 9, bright, Vector2.ZERO)
	# the crook
	const BEND := 0.047
	const THICK := 0.0125
	var hook := [Vector3(0, 0.262, 0), Vector3(0, 0.17, 0), Vector3(0, BEND + THICK, 0)]
	var round_it := 14 if k > 1.5 else 8   # (a big one is seen from nearer)
	for i in range(1, round_it + 1):
		var a := PI * 1.08 * i / round_it
		hook.append(Vector3(BEND - cos(a) * BEND, BEND + THICK - sin(a) * BEND, 0))
	hook.append((hook[-1] as Vector3) + Vector3(-0.002, 0.018, 0))
	hook.append((hook[-1] as Vector3) + Vector3(0, 0.006, 0))
	hook.append((hook[-1] as Vector3) + Vector3(0, 0.003, 0))
	var thick := []
	for i in hook.size():
		thick.append(THICK * k)
	thick[0] = 0.0098 * k
	thick[-2] = THICK * 0.78 * k
	thick[-1] = 0.0
	S.tube(b, hook.map(func(p: Vector3) -> Vector3: return t * (Basis(Y, hooked) * p)), thick, wood, 13 if k > 1.5 else 9, Vector2(0, 0.3))
	S.turn(b, t, [[0.0098, 0.246], [0.0126, 0.249], [0.0126, 0.266], [0.0104, 0.271], [0.0068, 0.273]], 10, bright, Vector2.ZERO)


# ---------------------------------------------------------------- the big ones that hang in the hall

const BIG := 2.3636       # 2.6 m across
const BIG_TALL := 0.9035  # its crown at 2.14 m, its ferrule's tip at 2.3
const BIG_DOME := 0.2115


# Upright, y 0 the foot of its crook, its shaft on the axis. look: the colors in the order of UMBRELLAS.
static func big_umbrella(k: Dictionary, look: int) -> void:
	var b := S.Bag.new()
	_umbrella(b, Transform3D(), BIG, clampi(look, 0, UMBRELLAS.size() - 1), BIG_TALL, BIG_DOME, 9, 8)
	pour(b, FK.s(k, "lp_thing"))


# [furled, going from one to the other]: umbrella_fold.gd
static func big_umbrella_stages(look: int) -> Array:
	look = clampi(look, 0, UMBRELLAS.size() - 1)
	return Fold.of_bag("big", func(b: S.Bag, u: float) -> void: _umbrella(b, Transform3D(), BIG, look, BIG_TALL, BIG_DOME, 9, 8, 0.0, u),
			func(b: S.Bag) -> void: _strap(b, Transform3D(), BIG, look, BIG_TALL, BIG_DOME))


# What a furled one is tied up with: a band of its own cloth, and its stud.
static func _strap(b: S.Bag, xf: Transform3D, k: float, look: int, tall: float, dome: float) -> void:
	var t := xf * Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO)
	var y := Fold.Rib.new(func(v: float) -> Vector2: return Vector2(REACH * v, tall - dome * v * v), 0.04, 0.0).at(Fold.TIED).y
	var u: Array = UMBRELLAS.values()[look]
	S.turn(b, t * at(0, y, 0), [[STRAP - 0.002, -0.0125], [STRAP + 0.0018, -0.0115], [STRAP + 0.003, 0.0], [STRAP + 0.0018, 0.0115], [STRAP - 0.002, 0.0125]], 20, M.ink("web", (u[0] as Color).darkened(0.25)), Vector2(0.0125 * k, 0))
	S.turn(b, t * at(0, y, 0), [[STRAP - 0.002, 0.0125], [STRAP - 0.002, -0.0125]], 20, M.ink("web", (u[0] as Color).darkened(0.4)), Vector2.ZERO)   # (its inside, over the hollows between the folds)
	S.turn(b, t, [[0.0, tall - 0.004], [0.036, tall - 0.004]], 12, M.ink("canopy", u[0]), Vector2(0, REACH * k))   # (under the cap: furled, the cloth is narrower than it)
	stud(b, t * Vector3(STRAP + 0.0025, y, 0), (t.basis * X).normalized(), 0.0075 * k, M.ink("metal", u[2]), 9)


static func big_umbrella_solids() -> Array:
	var out := []
	var top := BIG_TALL * BIG
	var pts := PackedVector3Array([Vector3(0, top, 0)])
	for v: float in [0.3, 0.55, 0.8, 1.0]:
		for i in RIBS:
			var a := TAU * (i + 0.5) / RIBS
			var r := REACH * BIG * v
			pts.append(Vector3(cos(a) * r, top - BIG_DOME * BIG * v * v, sin(a) * r))
	for i in RIBS:   # (its underside, a hand higher than its rim)
		var a := TAU * (i + 0.5) / RIBS
		pts.append(Vector3(cos(a) * 1.05, top - BIG_DOME * BIG * 0.98, sin(a) * 1.05))
	var c := ConvexPolygonShape3D.new()
	c.points = pts
	out.append([c, Vector3.ZERO])
	var shaft := CylinderShape3D.new()
	shaft.radius = 0.03
	shaft.height = top - BIG_DOME * BIG - 0.14
	out.append([shaft, Vector3(0, 0.14 + shaft.height * 0.5, 0)])
	var crook := BoxShape3D.new()
	crook.size = Vector3(0.28, 0.24, 0.06)
	out.append([crook, Vector3(0.11, 0.12, 0)])
	return out


# A bag into one of a kind's buckets, whose normals are worked out again from its smoothing groups: corners that share a place and a normal
# share a group. (Kept in UV2.x too, where fine_kit.gd's place() looks for it: no substance of the umbrella reads that.)
static func pour(b: S.Bag, st: SurfaceTool) -> void:
	for i in b.v.size():
		var n := (b.n[i] * 24.0).round()
		var g := (int(n.x) + 40) * 6561 + (int(n.y) + 40) * 81 + int(n.z) + 40
		st.set_smooth_group(g)
		st.set_normal(b.n[i])
		st.set_uv2(Vector2(g, b.w[i].y))
		st.set_uv(b.u[i])
		st.set_color(b.c[i])
		st.add_vertex(b.v[i])


# ---------------------------------------------------------------- the umbrella left on the floor

const HOOKED := -2.0      # which way the crook of a loose one is turned
const AWAY := -0.15       # and which way it was set down


const TALL := 0.865
const DOME := 0.215


# Set down open: it leans on the crook and on the tips of two ribs.
static func umbrella(look: int) -> S.Bag:
	var b := S.Bag.new()
	_umbrella(b, _set_down(), 1.0, look, TALL, DOME, 7, 6, HOOKED)
	return b


# ...and furled where it lies, [furled, going from one to the other] (umbrella_fold.gd): as its cloth comes in it comes down, and rolls over till
# its crook lies flat. It turns a little as well, so that all of it stays within the box it had. Its middle stays where it was, its foot on the floor.
static var _lies := Transform3D()   # where the furled one is, for its strap
static func umbrella_stages(look: int) -> Array:
	var draw := func(b: S.Bag, u: float) -> void:
		var xf := _set_down() if u >= 1.0 else _lying_at(u)
		_umbrella(b, xf, 1.0, look, TALL, DOME, 7, 6, HOOKED, u)
		if u < 1.0:
			var by := _foot_of(umbrella(look)) - _foot_of(b)
			for i in b.v.size():
				b.v[i] += by
			_lies = xf.translated(by)
	return Fold.of_bag("hand", draw, func(b: S.Bag) -> void: _strap(b, _lies, 1.0, look, TALL, DOME))


static func _foot_of(b: S.Bag) -> Vector3:   # (the middle of its box, on the floor)
	var box := AABB(b.v[0], Vector3.ZERO)
	for p: Vector3 in b.v:
		box = box.expand(p)
	return Vector3(box.get_center().x, box.position.y, box.get_center().z)


# How it lies when it is u open: on its crook and on the lowest of its cloth.
static func _lying_at(u: float) -> Transform3D:
	var r := Fold.Rib.new(func(v: float) -> Vector2: return Vector2(REACH * v, TALL - DOME * v * v), 0.04, u)
	var roll := Basis(Y, -1.14 * smoothstep(0.0, 1.0, 1.0 - u))
	var cloth := []
	for i in RIBS:
		var a0 := TAU * (i + 0.5) / RIBS
		for v: float in [0.3, 0.571, 0.8, 1.0]:
			var tip := r.at(v)
			cloth.append(roll * Vector3(cos(a0) * tip.x, tip.y - 0.004 * u, sin(a0) * tip.x))
			for f: float in [-0.5, 0.0, 0.5]:
				var at0 := Vector3(cos(a0), 0, sin(a0)).lerp(Vector3(cos(a0 + TAU / RIBS), 0, sin(a0 + TAU / RIBS)), f * 0.5 + 0.5) * REACH * v
				cloth.append(roll * Fold.cloth(r, RIBS, a0, f, v, at0 + Y * (TALL - DOME * v * v), STRAP))
	var crook := []
	for a in 24:
		var t := TAU * a / 24.0
		for side: float in [-0.0125, 0.0125]:
			crook.append(roll * (Basis(Y, HOOKED) * Vector3(0.047 + cos(t) * 0.0595, 0.0595 + sin(t) * 0.0595, side * absf(sin(t)))))
	var lo := 0.3
	var hi := PI * 0.5
	for i in 24:
		var m := (lo + hi) * 0.5
		var bas := Basis(X, m)
		var low := func(them: Array) -> float: return them.map(func(p: Vector3) -> float: return (bas * p).y).min()
		if low.call(cloth) > low.call(crook):
			lo = m
		else:
			hi = m
	return Transform3D(Basis(Y, lerpf(-0.6, AWAY, u)) * Basis(X, lo) * roll, Vector3.ZERO)


static func _set_down() -> Transform3D:
	# how far it must tip over until those three stand equally high
	var tip := Vector3(0, TALL - DOME - 0.004, REACH * cos(PI / RIBS) + 0.012)
	var lo := 0.3
	var hi := 1.5
	for i in 30:
		var m := (lo + hi) * 0.5
		var bas := Basis(X, m)
		var low := 1e9
		for a in 25:   # (the underside of the crook)
			var t := TAU * a / 24.0
			low = minf(low, (bas * (Basis(Y, HOOKED) * Vector3(0.047 + cos(t) * 0.0595, 0.0595 + sin(t) * 0.0595, 0))).y)
		if (bas * tip).y > low:
			lo = m
		else:
			hi = m
	return Transform3D(Basis(Y, AWAY) * Basis(X, lo), Vector3.ZERO)


# ---------------------------------------------------------------- the suitcase

const CASE := Vector3(0.74, 0.47, 0.25)
const ROUND := 0.034
const SEAM := 0.034        # where its lid begins
# shell, trim, metal, stickers in front and behind; straps round it, caps of metal
const CASES := {
	"brown": [Color(0.47, 0.27, 0.14), Color(0.3, 0.16, 0.09), BRASS, 1, 2, true, false],
	"teal": [Color(0.1, 0.42, 0.43), Color(0.62, 0.38, 0.2), STEEL, 3, 4, false, true],
	"burgundy": [Color(0.42, 0.09, 0.13), Color(0.2, 0.11, 0.08), BRASS, 5, 6, false, false],
}


static func suitcase(which: String) -> S.Bag:
	var b := S.Bag.new()
	var d: Array = CASES[which]
	var h := CASE * 0.5
	var mid := Vector3(0, 0.012 + h.y, 0)
	var xf := Transform3D(Basis(), mid)
	var trim := M.ink("leather", d[1])
	var brass := M.ink("metal", d[2])
	_shell(b, xf, h, M.ink("hide", d[0]), d[3], d[4])
	_caps(b, xf, h, brass if d[6] else trim, d[6], brass)
	# the seam: two lips of metal, a gap between them
	var g := []
	var dark := M.ink("metal", (d[2] as Color).darkened(0.8))
	for s: Array in [[-0.010, -0.002], [-0.009, 0.0042], [-0.0022, 0.0042], [0.0, 0.0002], [0.0022, 0.0042], [0.009, 0.0042], [0.010, -0.002]]:
		var row := []
		for q: Array in _round(h.x, h.y, ROUND, 3):
			row.append([xf * (Vector3(q[0].x, q[0].y, SEAM + float(s[0])) + Vector3(q[1].x, q[1].y, 0) * float(s[1])), dark if s[0] == 0.0 else brass, Vector2.ZERO, Vector2(0, 0.35)])
		g.append(row)
	skin(b, g, X, true)
	# the handle: a leather grip on two loops
	var top := mid.y + h.y
	var hz := SEAM - 0.034
	for sx: float in [-1.0, 1.0]:
		board(b, at(sx * 0.092, top + 0.002, hz), Vector3(0.046, 0.005, 0.03), 0.0015, brass, Vector2(0, 0.3))
		buckle(b, Transform3D(Basis(Z, sx * 0.25) * Basis(Y, PI * 0.5), Vector3(sx * 0.089, top + 0.014, hz)), 0.022, 0.026, 0.0026, brass, false)
		stud(b, Vector3(sx * 0.108, top + 0.0045, hz), Y, 0.004, brass, 6)
	var grip := S.smooth([Vector3(-0.0885, 0.021, 0), Vector3(-0.078, 0.035, 0.001), Vector3(-0.045, 0.0465, 0.002), Vector3(0, 0.05, 0.003), Vector3(0.045, 0.0465, 0.002), Vector3(0.078, 0.035, 0.001), Vector3(0.0885, 0.021, 0)], 2)
	S.tube(b, grip.map(func(p: Vector3) -> Vector3: return p + Vector3(0, top, hz)), [0.0065, 0.0082, 0.0095, 0.0118, 0.0135, 0.0142, 0.0145, 0.0142, 0.0135, 0.0118, 0.0095, 0.0082, 0.0065], M.ink("leather", (d[1] as Color).darkened(0.1)), 7, Vector2(0, 0.6))
	if d[5]:   # two straps right round it, buckled in front
		for sx: float in [-1.0, 1.0]:
			var x := sx * 0.2
			var pts := []
			var sides := []
			var path := _round(h.z, h.y, ROUND, 3)
			path.pop_back()
			for i in path.size():
				var q: Array = path[i]
				var q1: Array = path[(i + 1) % path.size()]
				var stops := [0.0]
				if absf(q[0].x - q1[0].x) < 1e-5:   # (down its great faces, over their bulge)
					stops = [0.0, 0.25, 0.5, 0.75] if q[0].x > 0.0 else [0.0, 0.5]
				for t: float in stops:
					var p: Vector2 = (q[0] as Vector2).lerp(q1[0], t)
					var o: Vector2 = q[1]
					var up := 0.0042 + (_dome(Vector2(x / h.x, p.y / h.y)) if absf(p.x) > h.z - 1e-5 else 0.0)
					pts.append(mid + Vector3(x + sx * 0.003 * sin(TAU * (i + t) / path.size()), p.y + o.y * up, p.x + o.x * up))
					sides.append(-X)
			strap(b, pts, sides, 0.0175, 0.0052, trim, Vector2(0.0175, 0.5), true, true)
			var z := h.z + 0.0105
			var y := mid.y + 0.085 + sx * 0.012
			buckle(b, at(x, y, z + 0.0035), 0.05, 0.036, 0.0031, brass)
			strap(b, [Vector3(x, y + 0.028, z), Vector3(x, y + 0.016, z + 0.0045), Vector3(x, y, z + 0.0072), Vector3(x, y - 0.03, z + 0.0055), Vector3(x + sx * 0.002, y - 0.075, z + 0.0035), Vector3(x + sx * 0.005, y - 0.118, z + 0.0065)], [X, X, X, X, X, X], 0.0165, 0.0042, trim, Vector2(0.0165, 0.6))
			strap(b, [Vector3(x - 0.0205, y - 0.05, z - 0.006), Vector3(x - 0.02, y - 0.05, z + 0.0075), Vector3(x + 0.02, y - 0.05, z + 0.0075), Vector3(x + 0.0205, y - 0.05, z - 0.006)], [Y, Y, Y, Y], 0.006, 0.0032, trim, Vector2(0, 0.4))
		_lock(b, Vector3(0, top, SEAM), brass)
	else:
		for sx: float in [-1.0, 1.0]:
			_lock(b, Vector3(sx * 0.235, top, SEAM), brass)
		if not d[6]:   # a second handle at its end
			var ez := SEAM - 0.042
			for sy: float in [-1.0, 1.0]:
				board(b, at(h.x + 0.003, mid.y + sy * 0.07, ez), Vector3(0.007, 0.034, 0.03), 0.002, brass, Vector2(0, 0.3))
			var pull := S.smooth([Vector3(0.004, -0.07, 0), Vector3(0.016, -0.06, 0), Vector3(0.024, 0, 0), Vector3(0.016, 0.06, 0), Vector3(0.004, 0.07, 0)], 2)
			strap(b, pull.map(func(p: Vector3) -> Vector3: return p + Vector3(h.x, mid.y, ez)), pull.map(func(_p: Vector3) -> Vector3: return Z), 0.0125, 0.007, trim, Vector2(0.0125, 0.6))
	for sx: float in [-1.0, 1.0]:   # its feet
		for sz: float in [-1.0, 1.0]:
			S.turn(b, Transform3D(Basis(X, PI), Vector3(sx * 0.29, 0.0135, sz * 0.066)), [[0.016, -0.002], [0.015, 0.008], [0.011, 0.0135], [0.0, 0.0135]], 7, brass, Vector2(0, 0.6))
	return b


# Points round a rectangle with round corners, half sizes hx, hy: [[place, way out], ...], the first again at the end.
static func _round(hx: float, hy: float, r: float, k: int) -> Array:
	var out := []
	for q in 4:
		var c := Vector2([1, -1, -1, 1][q] * (hx - r), [1, 1, -1, -1][q] * (hy - r))
		for m in k + 1:
			var a := PI * 0.5 * (q + float(m) / k)
			out.append([c + Vector2(cos(a), sin(a)) * r, Vector2(cos(a), sin(a))])
	out.append(out[0])
	return out


# The case itself: a box with its edges rolled, its two great faces a little domed.
static func _shell(b: S.Bag, xf: Transform3D, h: Vector3, c: Color, front: int, back: int) -> void:
	for f in 6:
		var ax := f / 2
		var ui := (ax + 1) % 3
		var wi := (ax + 2) % 3
		var sg := 1.0 if f % 2 == 0 else -1.0
		var cuts := func(half: float) -> Array:
			var o := half - ROUND
			var arc := ROUND * tan(PI * 0.125)
			return [-half, -o - arc, -o, -o * 0.5, 0.0, o * 0.5, o, o + arc, half] if ax == 2 else [-half, -o - arc, -o, o, o + arc, half]
		var pt := func(a: float, d: float) -> Array:
			var p := Vector3.ZERO
			p[ax] = h[ax] * sg
			p[ui] = a
			p[wi] = d
			var core := p.clamp(-h + Vector3.ONE * ROUND, h - Vector3.ONE * ROUND)
			var n := (p - core).normalized()
			p = core + n * ROUND
			if ax == 2:
				var u := a / h.x
				var w := d / h.y
				p.z += sg * _dome(Vector2(u, w))
				n = (n + Vector3(0.014 * u / h.x * (1.0 - w * w), 0.014 * w / h.y * (1.0 - u * u), 0.0)).normalized()
			var edge := maxf(absf(a) - h[ui] + ROUND * 1.25, absf(d) - h[wi] + ROUND * 1.25) / ROUND
			return [xf * p, (xf.basis * n).normalized(), c, Vector2(a, d), Vector2((front if sg > 0.0 else back) if ax == 2 else 0, clampf(edge, 0.0, 1.0))]
		var cu: Array = cuts.call(h[ui])
		var cw: Array = cuts.call(h[wi])
		for i in cu.size() - 1:
			for j in cw.size() - 1:
				b.quad(pt.call(cu[i], cw[j]), pt.call(cu[i + 1], cw[j]), pt.call(cu[i + 1], cw[j + 1]), pt.call(cu[i], cw[j + 1]))


# A cap over each corner: a shell of its own, 3 mm out, cut just as the case under it is; sewn on or riveted.
static func _caps(b: S.Bag, xf: Transform3D, h0: Vector3, c: Color, riveted: bool, rivet: Color) -> void:
	const WIDE := 0.078
	var h := h0 + Vector3.ONE * 0.003
	var r := ROUND + 0.003
	var far := [0.0, r * (1.0 - tan(PI * 0.125)), r]
	var cut := func(i: int, j: int) -> Vector2:   # how far from its two edges; its rim a quarter of a circle
		if i == 3 and j == 3:
			return Vector2.ONE * WIDE * sqrt(0.5)
		if i == 3:
			return Vector2(sqrt(WIDE * WIDE - float(far[j]) * float(far[j])), far[j])
		return Vector2(far[i], sqrt(WIDE * WIDE - float(far[i]) * float(far[i])) if j == 3 else far[j])
	for k in 8:
		var s := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1)
		for ax in 3:
			var ui := (ax + 1) % 3
			var wi := (ax + 2) % 3
			var pt := func(i: int, j: int) -> Array:
				var e: Vector2 = cut.call(i, j)
				var p := Vector3.ZERO
				p[ax] = h[ax]
				p[ui] = h[ui] - e.x
				p[wi] = h[wi] - e.y
				var core := p.min(h - Vector3.ONE * r)
				var n := (p - core).normalized()
				p = core + n * r
				if ax == 2:
					p.z += _dome(Vector2(1.0 - e.x / h.x, 1.0 - e.y / h.y))
				return [xf * (p * s), (xf.basis * (n * s)).normalized(), c, Vector2(atan2(e.y, e.x) * WIDE, e.length()), Vector2(WIDE, 0.85 - 0.5 * e.length() / WIDE) if not riveted else Vector2(0, 0.5)]
			for i in 3:
				for j in 3:
					b.quad(pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1))
			var rim := [[3, 0], [3, 1], [3, 2], [3, 3], [2, 3], [1, 3], [0, 3]]
			for i in rim.size() - 1:   # its edge
				var q := []
				for o: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 0.005], [i, 0.005]]:
					var v: Array = pt.call(rim[o[0]][0], rim[o[0]][1])
					var e: Vector2 = (cut.call(rim[o[0]][0], rim[o[0]][1]) as Vector2).normalized()
					var inn := Vector3.ZERO
					inn[ax] = s[ax]
					var way := Vector3.ZERO
					way[ui] = -e.x * s[ui]
					way[wi] = -e.y * s[wi]
					q.append([(v[0] as Vector3) - xf.basis * inn * float(o[1]), (xf.basis * (way + inn * 0.4)).normalized(), v[2], v[3], v[4]])
				b.quad(q[0], q[1], q[2], q[3])
			if riveted and ax == 2:
				var p := Vector3(h.x - 0.047, h.y - 0.047, h.z + 0.0007)
				stud(b, xf * (p * s), xf.basis * Vector3(0, 0, s.z), 0.0062, rivet, 7)


# How far its great faces bulge at (u, w), both -1..1 across them.
static func _dome(q: Vector2) -> float:
	return 0.007 * (1.0 - q.x * q.x) * (1.0 - q.y * q.y)


# A sprung lock over the seam, on top.
static func _lock(b: S.Bag, p: Vector3, c: Color) -> void:
	board(b, Transform3D(Basis(), p + Vector3(0, 0.0045, -0.03)), Vector3(0.048, 0.007, 0.036), 0.002, c, Vector2(0, 0.35))
	board(b, Transform3D(Basis(X, 0.06), p + Vector3(0, 0.0085, 0.0045)), Vector3(0.036, 0.0055, 0.05), 0.0018, c, Vector2(0, 0.2))
	S.turn(b, Transform3D(Basis(), p + Vector3(0, 0.007, -0.034)), [[0.0085, 0.0], [0.0085, 0.0045], [0.0066, 0.0062], [0.0, 0.0062]], 9, c, Vector2(0, 0.1))


# ---------------------------------------------------------------- the backpacks

# How the day pack has sunk together: fat at its foot, folded where it is empty, its top gone over to one side.
static func _slump(p: Vector3) -> Vector3:
	var t := clampf(p.y / 0.49, 0.0, 1.1)
	var fat := 1.0 + 0.09 * exp(-pow((p.y - 0.1) / 0.09, 2.0)) - 0.09 * t * t
	var folds := smoothstep(0.2, 0.3, p.y) * (1.0 - smoothstep(0.4, 0.47, p.y))
	var f := 0.0092 * sin(p.y * 42.0 + p.x * 10.0 + 1.5 * sin(p.x * 10.0) + 0.7) * folds
	return Vector3(p.x * fat + f * signf(p.x) * minf(absf(p.x) * 9.0, 1.0) + 0.034 * t * t, maxf(p.y - 0.052 * t * t * (1.0 + p.x * 2.6), 0.0), p.z * fat + f * clampf(p.z * 14.0, -1.0, 1.0) + 0.03 * t * t)


# Up one side of a body, over its top and down the other, z in front of its middle.
static func _arch(hx: float, hy: float, z: float, from: float) -> Array:
	var pts := []
	for q: Array in [[1, from], [1, 0.25], [1, 0.62], [0.96, 0.87], [0.78, 1], [0.4, 1], [0, 1], [-0.4, 1], [-0.78, 1], [-0.96, 0.87], [-1, 0.62], [-1, 0.25], [-1, from]]:
		pts.append(Vector3(float(q[0]) * hx, float(q[1]) * hy, z))
	return pts


# Round the outer half of a pocket on a pack's side, y above its middle.
static func _half_round(o: Soft, sx: float, y: float) -> Array:
	var pts := []
	for i in 9:
		var a := PI * i / 8.0
		pts.append(Vector3(sx * sin(a) * o.h.x, y, -cos(a) * o.h.z))
	return pts


# A day pack: a zip over its top, a pocket with one of its own, a bottle in its side, padded straps.
static func daypack() -> S.Bag:
	var b := S.Bag.new()
	const MAIN := Color(0.4, 0.23, 0.52)
	const DARK := Color(0.2, 0.13, 0.29)
	const LIVELY := Color(0.98, 0.7, 0.2)
	var bend := func(p: Vector3) -> Vector3: return _slump(p)
	var o := Soft.new(Vector3(0, 0.245, -0.012), Vector3(0.158, 0.245, 0.092), 3.8, bend)
	var canvas := M.ink("canvas", MAIN)
	var dark := M.ink("canvas", DARK)
	var hard := M.ink("plastic", Color(0.12, 0.11, 0.13))
	var web := M.ink("web", DARK)
	var tooth := M.ink("metal", Color(0.86, 0.72, 0.42))
	var pull := M.ink("cord", LIVELY)
	stuffed(b, o, CUTS, [-1.0, -0.86, -0.68, -0.4, -0.12, 0.08, 0.22, 0.34, 0.46, 0.58, 0.7, 0.8, 0.9, 1.0], [-1.0, -0.8, -0.35, 0.35, 0.8, 1.0], func(ax: int, sg: float, hi: float) -> Color:
		return dark if hi < -0.68 or ax == 2 and sg < 0.0 else canvas)
	# the zip
	var path := _arch(o.h.x, o.h.y, 0.03, -0.15)
	lay(b, o, path, Z, TAPE, 0.0145, 24, M.ink("zip", DARK), Vector2.ZERO)
	_slider(b, o, _on(path, 0.31), _on(path, 0.33) - _on(path, 0.31), tooth, pull)
	# a cord sewn into its front edge
	var pipe := []
	var edge := _round(o.h.x * 0.99, o.h.y * 0.985, 0.05, 4)
	for i in edge.size() - 1:
		var p: Vector2 = edge[i][0]
		var p1: Vector2 = edge[i + 1][0]
		var stops := [0.0]
		if absf(p.x - p1.x) < 1e-5:   # (in and out of every fold)
			stops = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9]
		elif absf(p.y - p1.y) < 1e-5 and p.y > 0.0:
			stops = [0.0, 0.25, 0.5, 0.75]
		for t: float in stops:
			var q := p.lerp(p1, t)
			pipe.append(o.at(Vector3(q.x, q.y, o.h.z * 0.86), 0.0012))
	S.tube(b, pipe, 0.0042, M.ink("yarn", LIVELY), 5, Vector2.ZERO, true)
	# the pocket in front
	var k := Soft.new(Vector3(0, 0.148, 0.098), Vector3(0.122, 0.122, 0.05), 3.4, bend)
	stuffed(b, k, CUTS, [-1.0, -0.82, -0.45, 0.0, 0.45, 0.82, 1.0], [-0.6, 0.0, 0.6, 1.0], func(_ax: int, _sg: float, _hi: float) -> Color: return canvas, 0.7, [[2, -1.0]])
	var zip := _arch(k.h.x, k.h.y, 0.012, 0.0)
	lay(b, k, zip, Z, TAPE, 0.013, 16, M.ink("zip", DARK), Vector2.ZERO)
	_slider(b, k, _on(zip, 0.66), _on(zip, 0.64) - _on(zip, 0.66), tooth, pull)
	# a woven strip across the pocket, sewn down in loops
	lay(b, k, [Vector3(-0.118, 0.03, 0.05), Vector3(0, 0.03, 0.05), Vector3(0.118, 0.03, 0.05)], Y, FLAT, 0.0125, 8, web, Vector2(0.0125, 0), func(u: float) -> float: return 0.0035 * absf(sin(u * PI * 4.0)))
	# a stretchy pocket each side, a bottle in one
	for sx: float in [-1.0, 1.0]:
		var side := Soft.new(Vector3(sx * 0.15, 0.114, -0.012), Vector3(0.042 if sx > 0.0 else 0.03, 0.091, 0.066), 3.2, bend)
		stuffed(b, side, [-1.0, 0.0, 0.5, 0.84, 1.0] if sx > 0.0 else [-1.0, -0.84, -0.5, 0.0, 1.0], [-1.0, -0.7, -0.2, 0.3, 0.75, 1.0], [-1.0, -0.7, 0.0, 0.7, 1.0], func(_ax: int, _sg: float, _hi: float) -> Color: return dark, 0.6, [[0, -sx]])
		lay(b, side, _half_round(side, sx, side.h.y * 0.86), Y, FLAT, 0.0085, 10, M.ink("web", LIVELY), Vector2.ZERO)
	var bottle := Transform3D(Basis(Z, -0.05) * Basis(X, 0.04), bend.call(Vector3(0.156, 0.205, -0.012)))
	S.turn(b, bottle, [[0.029, -0.06], [0.0305, -0.02], [0.0305, 0.075], [0.0285, 0.089], [0.0205, 0.1], [0.0195, 0.106]], 14, M.ink("metal", Color(0.62, 0.8, 0.84)), Vector2(0, 0.1))
	S.turn(b, bottle, [[0.0235, 0.103], [0.0242, 0.106], [0.0242, 0.127], [0.0225, 0.1305], [0.0, 0.1305]], 14, M.ink("plastic", DARK), Vector2(0, 0.5))
	S.tube(b, S.smooth([bottle * Vector3(-0.02, 0.129, 0), bottle * Vector3(-0.013, 0.147, 0), bottle * Vector3(0.013, 0.147, 0), bottle * Vector3(0.02, 0.129, 0)], 2), 0.0036, M.ink("plastic", DARK), 5, Vector2(0, 0.4))
	# straps that draw it in, a clasp on each
	for sx: float in [-1.0, 1.0]:
		var draw := [Vector3(sx * o.h.x, 0.085, -0.07), Vector3(sx * o.h.x, 0.08, 0.0), Vector3(sx * o.h.x, 0.076, 0.075), Vector3(sx * 0.13, 0.074, 0.092), Vector3(sx * 0.095, 0.072, 0.092)]
		lay(b, o, draw, Y, DEEP, 0.0095, 13, web, Vector2(0.0095, 0))
		_clasp(b, o.frame(Vector3(sx * o.h.x, 0.077, 0.02), Z, 0.0075), hard)
	_carry(b, bend, [Vector3(0.052, 0.462, -0.093), Vector3(0.062, 0.452, -0.122), Vector3(0.078, 0.38, -0.15), Vector3(0.1, 0.27, -0.156), Vector3(0.112, 0.17, -0.142), Vector3(0.116, 0.115, -0.124)], 0.028, 0.0145, dark, web, hard, [Vector3(0.12, 0.085, -0.112), Vector3(0.105, 0.06, -0.07)], 0.022)
	var loop := S.smooth([Vector3(-0.038, 0.472, -0.082), Vector3(-0.032, 0.5, -0.09), Vector3(0, 0.516, -0.094), Vector3(0.032, 0.5, -0.09), Vector3(0.038, 0.472, -0.082)], 2)
	strap(b, loop.map(bend), loop.map(func(_p: Vector3) -> Vector3: return Z), 0.0115, 0.0045, web, Vector2(0.0115, 0))
	# a small woolly ball on the pocket's zip
	var from := k.at(_on(zip, 0.66), 0.008)
	var hang := from + Vector3(-0.012, -0.045, 0.03)
	S.tube(b, [from, hang], 0.0018, M.ink("yarn", WHITE), 4, Vector2.ZERO)
	_pompom(b, hang + Vector3(0, -0.012, 0.0), 0.021, LIVELY)
	return b


# A zip's slider with its pull hanging from it.
static func _slider(b: S.Bag, o: Soft, q: Vector3, way: Vector3, metal: Color, cord: Color) -> void:
	var f := o.frame(q, way.normalized(), 0.0054)
	board(b, f * at(0, 0, 0.002), Vector3(0.019, 0.013, 0.0055), 0.0018, metal)
	var p := f * Vector3(0, 0, 0.0052)
	var off := p + f.basis.z * 0.010 + Vector3(0, -0.012, 0)
	S.tube(b, [p, off, off + Vector3(0, -0.022, 0.001), off + Vector3(0, -0.026, 0.001)], [0.0022, 0.003, 0.0042, 0.0016], cord, 5, Vector2(0.003, 0))


# A plastic clasp lying in f's x and y: two halves, one pushed into the other.
static func _clasp(b: S.Bag, f: Transform3D, c: Color) -> void:
	board(b, f * at(-0.009, 0, 0), Vector3(0.026, 0.027, 0.0095), 0.0028, c, Vector2(0, 0.45))
	board(b, f * at(0.0145, 0, -0.0005), Vector3(0.022, 0.0225, 0.0075), 0.0022, c, Vector2(0, 0.45))


# The two straps one carries it by. One of them has slid outward.
static func _carry(b: S.Bag, bend: Callable, pts: Array, hw: float, th: float, c: Color, web: Color, hard: Color, tail: Array, loose: float) -> void:
	for sx: float in [-1.0, 1.0]:
		var line := []
		for i in pts.size():
			var p: Vector3 = pts[i]
			var away := loose * sin(PI * i / (pts.size() - 0.5)) if sx < 0.0 else 0.0
			line.append(bend.call(Vector3(sx * (p.x + away * 1.6), p.y, p.z - away * 0.5)))
		var run := S.smooth(line, 2)
		var way := Vector3(1.0, 0.18 * sx, 0.0).normalized()
		strap(b, run, run.map(func(_p: Vector3) -> Vector3: return way), hw, th, c, Vector2(0, 0.22))
		var foot: Vector3 = line[-1]
		var low := [foot + Vector3(0, 0.012, 0), foot + Vector3(0, -0.012, 0.0)]
		for q: Vector3 in tail:
			low.append(bend.call(Vector3(sx * q.x, q.y, q.z)))
		strap(b, low, [-X, -X, -X, -X], 0.0115, 0.0036, web, Vector2(0.0115, 0), false, true)
		board(b, Transform3D(Basis(X, 0.35), foot + Vector3(0, 0.0, -0.001)), Vector3(0.04, 0.026, 0.011), 0.003, hard, Vector2(0, 0.45))


static func _pompom(b: S.Bag, c: Vector3, r: float, col: Color) -> void:
	var g := []
	for i in 9:
		var th := PI * i / 8
		var row := []
		for j in 13:
			var a := TAU * (j % 12) / 12
			var k := 1.0 + 0.05 * sin(a * 3.0 + th * 5.0) * sin(th)
			row.append([c + Vector3(cos(a) * sin(th), -cos(th), -sin(a) * sin(th)) * r * k, M.ink("felt", col), Vector2(a, th) * r, Vector2(1, 0)])
		g.append(row)
	S.skin(b, g, false, true)


# How the rucksack has sunk: the other way, and less.
static func _sag(p: Vector3) -> Vector3:
	var t := clampf(p.y / 0.42, 0.0, 1.3)
	var fat := 1.0 + 0.1 * exp(-pow((p.y - 0.09) / 0.085, 2.0)) - 0.05 * t * t
	var folds := smoothstep(0.13, 0.2, p.y) * (1.0 - smoothstep(0.32, 0.4, p.y))
	var f := 0.0085 * sin(p.y * 44.0 - p.x * 12.0 + 1.6 * sin(p.x * 9.0 + 1.0)) * folds
	return Vector3(p.x * fat + f * signf(p.x) * minf(absf(p.x) * 9.0, 1.0) - 0.026 * t * t, maxf(p.y - 0.03 * t * t * (1.0 - p.x * 2.4), 0.0), p.z * fat + f * clampf(p.z * 14.0, -1.0, 1.0) + 0.012 * t * t)


# A walker's rucksack: a flap buckled down by two leather straps, a leather foot, a blanket rolled on top, a patch.
static func rucksack() -> S.Bag:
	var b := S.Bag.new()
	const OLIVE := Color(0.4, 0.42, 0.22)
	const HIDE := Color(0.46, 0.26, 0.13)
	var bend := func(p: Vector3) -> Vector3: return _sag(p)
	var o := Soft.new(Vector3(0, 0.2, -0.018), Vector3(0.152, 0.2, 0.1), 3.4, bend)
	var canvas := M.ink("canvas", OLIVE)
	var hide := M.ink("leather", HIDE)
	var brass := M.ink("metal", BRASS)
	stuffed(b, o, CUTS, [-1.0, -0.86, -0.62, -0.3, -0.05, 0.2, 0.42, 0.64, 0.86, 1.0], [-1.0, -0.8, -0.35, 0.35, 0.8, 1.0], func(_ax: int, _sg: float, hi: float) -> Color: return hide if hi < -0.62 else canvas)
	# a cord where the leather is sewn on
	var seam := []
	for q: Array in _round(o.h.x, o.h.z, 0.045, 4):
		seam.append(o.at(Vector3(q[0].x, -0.62 * o.h.y, q[0].y), 0.0008))
	seam.pop_back()
	S.tube(b, seam, 0.0036, M.ink("leather", HIDE.darkened(0.25)), 4, Vector2(0, 0.6), true)
	# pockets: one in front under a flap of its own, one each side
	var k := Soft.new(Vector3(0, 0.112, 0.092), Vector3(0.094, 0.08, 0.042), 3.2, bend)
	stuffed(b, k, CUTS, [-1.0, -0.8, -0.35, 0.2, 0.7, 1.0], [-0.6, 0.1, 0.7, 1.0], func(_ax: int, _sg: float, _hi: float) -> Color: return canvas, 0.8, [[2, -1.0]])
	var lid := lay(b, k, [Vector3(0, 0.08, -0.02), Vector3(0, 0.08, 0.02), Vector3(0, 0.075, 0.042), Vector3(0, 0.03, 0.042), Vector3(0, -0.012, 0.042)], X, CLOTH, 0.098, 7, M.ink("canvas", OLIVE.lightened(0.05)), Vector2(0, 0.6), Callable(), func(s: float) -> float: return 1.0 - 0.13 * pow(absf(s), 5.0))
	_bind(b, lid, hide, 0.0036)
	stud(b, k.at(Vector3(0, 0.004, 0.042), 0.0066), k.facing(Vector3(0, 0.004, 0.042), X, Y), 0.0105, brass, 8)
	for sx: float in [-1.0, 1.0]:
		var side := Soft.new(Vector3(sx * 0.142, 0.12, -0.015), Vector3(0.042, 0.076, 0.062), 3.2, bend)
		stuffed(b, side, [-1.0, 0.0, 0.5, 0.84, 1.0] if sx > 0.0 else [-1.0, -0.84, -0.5, 0.0, 1.0], [-1.0, -0.7, -0.2, 0.3, 0.75, 1.0], [-1.0, -0.7, 0.0, 0.7, 1.0], func(_ax: int, _sg: float, _hi: float) -> Color: return canvas, 0.7, [[0, -sx]])
		lay(b, side, _half_round(side, sx, side.h.y * 0.8), Y, FLAT, 0.008, 10, hide, Vector2(0.008, 0.4))
	# the great flap, from behind over the top and down the front
	var way := [Vector3(0, 0.1, -0.1), Vector3(0, 0.17, -0.1), Vector3(0, 0.2, -0.075), Vector3(0, 0.2, 0.0), Vector3(0, 0.2, 0.075), Vector3(0, 0.17, 0.1), Vector3(0, 0.1, 0.1), Vector3(0, 0.03, 0.1)]
	var flap := lay(b, o, way, X, CLOTH.map(func(s: Array) -> Array: return [s[0], float(s[1]) * 1.32 if float(s[1]) > 0.0 else s[1]]), 0.156, 12, M.ink("canvas", OLIVE.lightened(0.04)), Vector2(0, 0.5), Callable(), func(s: float) -> float: return 1.0 - 0.1 * pow(absf(s), 5.0))
	_bind(b, flap, hide, 0.0044)
	# its straps, down over the edge of the flap to a buckle, their ends hanging loose
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.082
		lay(b, o, [Vector3(x, 0.2, 0.05), Vector3(x, 0.19, 0.095), Vector3(x, 0.1, 0.1), Vector3(x, 0.03, 0.1), Vector3(x, -0.02, 0.1), Vector3(x, -0.075 - 0.012 * sx, 0.1)], X, DEEP, 0.0135, 12, hide, Vector2(0.0135, 0.5), func(u: float) -> float: return lerpf(0.0098, 0.0014, smoothstep(0.63, 0.74, u)))
		buckle(b, o.frame(Vector3(x, 0.006, 0.1), X, 0.0085), 0.041, 0.031, 0.0027, brass)
		var e := o.frame(Vector3(x, -0.045, 0.1), X, 0.0065)
		strap(b, [e * Vector3(-0.0165, 0, -0.006), e * Vector3(-0.016, 0, 0.0015), e * Vector3(0.016, 0, 0.0015), e * Vector3(0.0165, 0, -0.006)], [e.basis.y, e.basis.y, e.basis.y, e.basis.y], 0.005, 0.003, hide, Vector2(0, 0.5), false, true)
	# the patch
	var mend := Vector2(0.041, 0.036)
	var pg := []
	for i in range(-1, 6):
		var row := []
		var u := clampf(i / 4.0, 0.0, 1.0) * 2.0 - 1.0
		for j in range(-1, 6):
			var s := clampf(j / 4.0, 0.0, 1.0) * 2.0 - 1.0
			var q := Vector2(s * mend.x, u * mend.y).rotated(0.11)
			row.append([o.at(Vector3(q.x + 0.004, q.y + 0.092, 0.1), 0.0112 if i in range(0, 5) and j in range(0, 5) else 0.0085), M.ink("mend", Color(0.72, 0.2, 0.16)), Vector2(s * mend.x, u * mend.y), mend])
		pg.append(row)
	skin(b, pg, Z, false, 3)
	# the blanket, rolled up, two straps round it
	var roll := Transform3D(Basis(Y, 0.05) * Basis(Z, -PI * 0.5 + 0.055), bend.call(Vector3(0.0, 0.462, -0.03)))
	_blanket(b, roll, 0.15, 0.052)
	for sx: float in [-1.0, 1.0]:
		var pts := []
		for i in 14:
			var a := TAU * i / 14.0
			pts.append(roll * (Vector3(cos(a), 0, -sin(a)) * (_rolled(a, sx * 0.55, 0.052) + 0.0022) + Y * sx * 0.083))
		strap(b, pts, pts.map(func(_p: Vector3) -> Vector3: return roll.basis.y), 0.0095, 0.0038, hide, Vector2(0.0095, 0.5), true, true)
		var out := (roll.basis.inverse() * Vector3(0, 0.45, 1.0)).slide(Y).normalized()   # (its buckle in front, a little up)
		buckle(b, roll * Transform3D(Basis(Y, out.cross(Y), out), out * 0.0595 + Y * sx * 0.083), 0.03, 0.022, 0.0023, brass, false)
	_carry(b, bend, [Vector3(0.05, 0.36, -0.118), Vector3(0.058, 0.345, -0.142), Vector3(0.072, 0.28, -0.16), Vector3(0.094, 0.2, -0.158), Vector3(0.108, 0.135, -0.146), Vector3(0.112, 0.1, -0.136)], 0.0225, 0.0085, hide, hide, brass, [Vector3(0.112, 0.07, -0.122), Vector3(0.098, 0.052, -0.078)], 0.03)
	return b


# A leather edge round a flap: down one side of its rows, across its end, up the other.
static func _bind(b: S.Bag, g: Array, c: Color, r: float) -> void:
	var pts := []
	var last := g.size() - 2
	for i in range(2, last + 1):
		pts.append((g[i][1][0] as Vector3).lerp(g[i][2][0], 0.3))
	for j in range(2, g[0].size() - 2):
		pts.append(((g[last][j][0] as Vector3) * 2.0 + g[last + 1][j][0]) / 3.0)
	for i in range(last, 1, -1):
		pts.append((g[i][-2][0] as Vector3).lerp(g[i][-3][0], 0.3))
	S.tube(b, pts, r, c, 4, Vector2(0, 0.7))


# How thick a rolled blanket is, a round it, y -1..1 along it: its last edge makes a step.
static func _rolled(a: float, y: float, r: float) -> float:
	return r * (1.0 - 0.13 * smoothstep(0.96, 1.0, absf(y)) + 0.022 * sin(a * 2.0 + y * 3.0)) + 0.004 * smoothstep(0.95, 1.2, a) * smoothstep(1.8, 1.55, a)


# A rolled blanket, its axis y, half length hl: broad stripes at its ends, its layers showing there.
static func _blanket(b: S.Bag, xf: Transform3D, hl: float, r: float) -> void:
	const WOOL := Color(0.7, 0.2, 0.15)
	const CREAM := Color(0.93, 0.87, 0.74)
	const DEEP := Color(0.16, 0.2, 0.27)
	const N := 16
	var ys := [-1.0, -0.975, -0.9, -0.8, -0.74, -0.68, 0.0, 0.68, 0.74, 0.8, 0.9, 0.975, 1.0]
	var g := []
	for y: float in ys:
		var row := []
		for j in N + 1:
			var a := TAU * (j % N) / N
			var rr := _rolled(a, y, r)
			row.append([xf * Vector3(cos(a) * rr, y * hl, -sin(a) * rr), WOOL, Vector2(cos(a), y) * r, Vector2.ZERO])
		g.append(row)
	banded(b, g, func(i: int) -> Array:
		var y := absf((float(ys[i]) + float(ys[i + 1])) * 0.5)
		return [M.ink("felt", CREAM if y > 0.68 and y < 0.74 or y > 0.8 and y < 0.9 else DEEP if y >= 0.74 and y < 0.8 else WOOL), Vector2.ZERO])
	for sg: float in [-1.0, 1.0]:   # its rolled end: rings going in like a staircase
		var e := []
		for p: Array in [[0.87, 0.0], [0.68, 0.006], [0.63, -0.005], [0.42, 0.005], [0.36, -0.006], [0.0, 0.002]]:
			var row := []
			for j in N + 1:
				var a := TAU * (j % N) / N
				var rr := r * float(p[0]) * (1.0 + (0.025 * sin(a * 2.0 + sg * 3.0) if p[0] == 0.87 else 0.0)) + (0.004 * smoothstep(0.95, 1.2, a) * smoothstep(1.8, 1.55, a) if p[0] == 0.87 else 0.0)
				row.append([xf * Vector3(cos(a) * rr, sg * (hl + float(p[1])), -sin(a) * rr), M.ink("felt", WOOL.darkened(0.55) if float(p[1]) < 0.0 else WOOL.lightened(0.06)), Vector2(cos(a), sin(a)) * r, Vector2.ZERO])
			e.append(row)
		_flat_end(b, e, (xf.basis.y * sg).normalized())


# Rings lying in one another, all of them facing n.
static func _flat_end(b: S.Bag, g: Array, n: Vector3) -> void:
	for i in g.size() - 1:
		for j in g[0].size() - 1:
			var q := []
			for c: Array in [g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]]:
				q.append([c[0], n, c[1], c[2], c[3]])
			b.quad(q[0], q[1], q[2], q[3])


# ---------------------------------------------------------------- the rolled-up pair of socks

const BALL := 0.2          # how big a ball it is
const STITCH := 0.0078     # from one row to the next; 140 stitches round its middle
# pattern: main wool, the turned-over cuff (the same wool, washed paler: a cuff of another color looks like a hat), the toes
const SOCKS := {
	"stripes": [Color(0.13, 0.42, 0.44), Color(0.17, 0.5, 0.52), Color(0.93, 0.58, 0.14)],
	"argyle": [Color(0.27, 0.29, 0.36), Color(0.36, 0.385, 0.47), Color(0.72, 0.2, 0.22)],
	"dots": [Color(0.52, 0.42, 0.72), Color(0.6, 0.5, 0.8), Color(0.93, 0.42, 0.34)],
}


# From the ball's own axis to where it lies: a little squashed, flat where it touches the floor.
static func _lying(p: Vector3) -> Vector3:
	return Vector3(p.x * 1.12, maxf(p.y * 0.8 + 0.16, 0.0), p.z * 0.94)


# Two socks laid together and rolled up from the toes, the cuff of the outer one turned back over the roll: a ball, a ribbed cuff round its mouth,
# and in the mouth the last turn of the roll, and both socks' feet hanging out of it over the cuff.
static func socks(which: String) -> S.Bag:
	var b := S.Bag.new()
	const N := 32
	var d: Array = SOCKS[which]
	var pat: int = M.KNIT[which]
	var xf := along(Vector3(-0.62, 0.72, 0.5), Vector3.ZERO)
	var lump := func(th: float, a: float) -> float:
		var open := smoothstep(1.7, 2.45, th)
		return 1.0 + (0.03 * sin(2.0 * a + 0.6) + 0.018 * sin(3.0 * a - 1.0 + th * 2.0)) * sin(th) + 0.022 * sin(7.0 * a + th) * open - 0.05 * exp(-pow((th - 1.02) / 0.2, 2.0)) * (0.5 + 0.5 * sin(a + 2.2))
	var on := func(rho: float, h: float, a: float, k: float) -> Vector3:
		return _lying(xf * (Vector3(cos(a) * rho, h, -sin(a) * rho * (1.0 - 0.24 * smoothstep(0.08, 0.17, h))) * k))   # (its mouth a wide slit)
	# the ball: fewer stitches a round toward its back, as one takes them in knitting
	var ths := [0.0, 0.1, 0.24, 0.42, 0.62, 0.82, 1.02, 1.22, 1.42, 1.62, 1.82, 2.0, 2.16]
	var g := []
	for th: float in ths:
		var row := []
		for j in N + 1:
			var a := TAU * (j % N) / N
			row.append([on.call(sin(th) * BALL, -cos(th) * BALL, a, lump.call(th, a)), Color.WHITE, Vector2(140.0 * j / N, th * BALL / STITCH), Vector2.ZERO])
		g.append(row)
	banded(b, g, func(i: int) -> Array:
		var s := sin((float(ths[i]) + float(ths[i + 1])) * 0.5)
		return [M.ink("knit", d[0]), Vector2(pat, 1.0 if s > 0.62 else 2.0 if s > 0.36 else 5.0 if s > 0.14 else 10.0)])
	# the cuff turned back over it, round its mouth and in
	var prof := []
	for e: Array in [[2.06, -0.004], [2.03, 0.007], [2.05, 0.0145], [2.11, 0.017], [2.2, 0.017], [2.31, 0.017], [2.42, 0.0165]]:
		prof.append([sin(e[0]) * (BALL + float(e[1])), -cos(e[0]) * (BALL + float(e[1])), e[0]])
	for e: Array in [[0.126, 0.1765], [0.112, 0.1755], [0.103, 0.166], [0.099, 0.145], [0.095, 0.115]]:
		prof.append([e[0], e[1], 2.45])
	g = []
	var run := 0.0
	for i in prof.size():
		if i > 0:
			run += Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i - 1][0], prof[i - 1][1]))
		var row := []
		for j in N + 1:
			var a := TAU * (j % N) / N
			row.append([on.call(prof[i][0], prof[i][1], a, lump.call(prof[i][2], a)), Color.WHITE, Vector2(112.0 * j / N, run / STITCH), Vector2.ZERO])
		g.append(row)
	var last := prof.size() - 2
	banded(b, g, func(i: int) -> Array:
		return [M.ink("knit", (d[1] as Color).darkened(0.0 if i < last - 1 else 0.3 if i == last - 1 else 0.55)), Vector2(M.KNIT["rib"], 1)])
	# the roll inside: its last turn, a hollow in its middle
	g = []
	for e: Array in [[0.102, 0.112], [0.09, 0.143], [0.067, 0.154], [0.045, 0.143], [0.036, 0.118], [0.0, 0.108]]:
		var row := []
		for j in 17:
			var a := TAU * (j % 16) / 16
			row.append([on.call(e[0], float(e[1]) + 0.006 * sin(a * 2.0 + 1.0) * minf(float(e[0]) * 30.0, 1.0), a, 1.0), Color.WHITE, Vector2(62.0 * j / 16.0, float(e[0]) / STITCH), Vector2.ZERO])
		g.append(row)
	banded(b, g, func(i: int) -> Array: return [M.ink("knit", (d[0] as Color).darkened([0.4, 0.12, 0.12, 0.45, 0.6][i])), Vector2(1 if pat == 1 else 0, 1)])
	# both feet came loose, one to the front and one to the back: without them the pair looks like a ball with a hat on
	var out := xf.basis.inverse() * Vector3(0.3, -0.5, 0.85)
	out = Vector3(out.x, 0.0, out.z).normalized()
	_foot(b, xf, out, d, pat)
	_foot(b, xf, out.rotated(Y, 2.5), d, pat)
	return b


# A sock's foot hanging out of the mouth toward `out` (told by the ball's axis), flat, over the cuff and down the ball.
static func _foot(b: S.Bag, xf: Transform3D, out: Vector3, d: Array, pat: int) -> void:
	const N := 14
	# how far out, how high, half its width, half its thickness
	const LINE := [[0.015, 0.115, 0.036, 0.022], [0.035, 0.175, 0.045, 0.026], [0.068, 0.218, 0.052, 0.027], [0.112, 0.236, 0.056, 0.027], [0.156, 0.222, 0.058, 0.028], [0.194, 0.188, 0.059, 0.029],
		[0.222, 0.142, 0.059, 0.030], [0.238, 0.092, 0.056, 0.029], [0.244, 0.058, 0.047, 0.025], [0.245, 0.036, 0.030, 0.017], [0.245, 0.026, 0.0, 0.0]]
	var side := Y.cross(out)
	var g := []
	var run := 0.0
	for i in LINE.size():
		var at := Vector2(LINE[i][0], LINE[i][1])
		var was := Vector2(LINE[maxi(i - 1, 0)][0], LINE[maxi(i - 1, 0)][1])
		var next := Vector2(LINE[mini(i + 1, LINE.size() - 1)][0], LINE[mini(i + 1, LINE.size() - 1)][1])
		run += at.distance_to(was)
		var way := (next - was).normalized()
		var flat := side.cross(out * way.x + Y * way.y)
		var row := []
		for j in N + 1:
			var a := TAU * (j % N) / N
			row.append([_lying(xf * (out * at.x + Y * at.y + side * cos(a) * float(LINE[i][2]) - flat * sin(a) * float(LINE[i][3]))), Color.WHITE, Vector2(36.0 * j / N, run / STITCH), Vector2.ZERO])
		g.append(row)
	banded(b, g, func(i: int) -> Array: return [M.ink("knit", d[0] if i < 6 else d[2]), Vector2(pat if i < 6 else 0, 1.0 if i < 8 else 3.0)])


# ---------------------------------------------------------------- the box of marbles

# (where they came to lie, dropped into the box and settled once, long ago: x, y, z, radius, and how far down it can be seen: _ball's low)
const HEAP := [[-0.0396, 0.2529, 0.0574, 0.031, -1.1], [-0.0342, 0.2523, -0.0178, 0.036, -1.1], [0.0676, 0.2443, -0.0568, 0.036, -1.1], [0.0800, 0.2247, 0.1162, 0.036, -1.1], [0.0202, 0.2223, -0.0207, 0.025, -0.6], [-0.0370, 0.2217, -0.0830, 0.036, -1.1],
	[-0.1195, 0.2209, -0.0134, 0.031, -1.1], [0.1119, 0.2154, -0.0209, 0.028, -0.6], [-0.1032, 0.2123, -0.0790, 0.031, -1.1], [0.1423, 0.2120, 0.1086, 0.028, -1.1], [0.0635, 0.2119, 0.0209, 0.036, -0.6], [-0.1624, 0.2101, 0.0888, 0.031, -1.1],
	[0.0131, 0.2090, 0.1098, 0.025, -1.1], [0.0653, 0.2083, -0.1060, 0.025, -0.6], [-0.0104, 0.2079, 0.0264, 0.031, -0.1], [0.1173, 0.2077, -0.0731, 0.025, -0.6], [0.1132, 0.2077, 0.0609, 0.028, -0.6], [-0.0693, 0.2064, -0.0226, 0.022, -0.1],
	[-0.1711, 0.2062, -0.0069, 0.022, -1.1], [0.0261, 0.2057, 0.0647, 0.022, -0.6], [0.0186, 0.2055, -0.1103, 0.022, -0.6], [0.1614, 0.2034, -0.0441, 0.028, -1.1], [-0.0265, 0.2033, 0.0798, 0.025, -0.6], [-0.0728, 0.2025, 0.0431, 0.031, -0.6],
	[-0.1356, 0.1995, 0.0358, 0.025, -0.6], [0.0162, 0.1977, -0.0641, 0.025, -0.1], [-0.0201, 0.1941, -0.0297, 0.025, 0.05], [-0.1500, 0.1740, -0.0503, 0.036, -0.25], [0.1550, 0.1690, -0.0950, 0.031, -0.25], [0.1550, 0.1690, 0.0455, 0.031, -0.25],
	[-0.0680, 0.1690, 0.0950, 0.031, -0.25], [0.0494, 0.1690, 0.0950, 0.031, 0.05], [-0.0653, 0.1660, -0.0980, 0.028, -0.1], [-0.1083, 0.1660, 0.0051, 0.028, 0.05], [-0.0094, 0.1660, -0.0980, 0.028, 0.05], [0.0962, 0.1660, -0.0980, 0.028, -0.1],
	[0.1082, 0.1660, 0.0980, 0.028, 0.05], [0.1104, 0.1660, 0.0055, 0.028, 0.05], [-0.1347, 0.1630, 0.1010, 0.025, -0.25], [-0.1610, 0.1630, 0.0586, 0.025, -0.1], [0.1610, 0.1630, 0.1008, 0.025, -0.25], [-0.0060, 0.1630, 0.1010, 0.025, -0.1],
	[0.0836, 0.1630, 0.0511, 0.025, 0.05], [-0.1181, 0.1630, -0.1010, 0.025, -0.25], [-0.1610, 0.1630, 0.0086, 0.025, -0.1], [0.1610, 0.1630, -0.0098, 0.025, -0.25], [-0.1095, 0.1630, 0.0579, 0.025, -0.1], [0.0434, 0.1630, -0.1010, 0.025, 0.05]]
const GLASS := [Color(0.12, 0.42, 0.85), Color(0.92, 0.3, 0.12), Color(0.1, 0.62, 0.36), Color(0.98, 0.76, 0.14), Color(0.62, 0.2, 0.7), Color(0.05, 0.66, 0.72), Color(0.9, 0.2, 0.34), Color(0.95, 0.52, 0.14)]


static func marbles() -> S.Bag:
	var b := S.Bag.new()
	const PINE := Color(0.76, 0.55, 0.32)   # (oiled)
	const RIM := 0.19
	var wood := M.ink("wood", PINE)
	var brass := M.ink("metal", BRASS)
	var cord := M.ink("cord", Color(0.86, 0.78, 0.6))
	board(b, at(0, 0.006, 0), Vector3(0.4, 0.012, 0.28), 0.0022, wood, Vector2(0, 0.13))
	var tall := RIM - 0.0125
	for sz: float in [1.0, -1.0]:
		board(b, at(0, 0.0125 + tall * 0.5, sz * 0.133), Vector3(0.4, tall, 0.014), 0.0022, wood, Vector2(1, 0.35 + sz * 0.2))
	for sx: float in [1.0, -1.0]:
		board(b, at(sx * 0.193, 0.0125 + tall * 0.5, 0), Vector3(0.014, tall, 0.252), 0.0022, wood, Vector2(2, 0.6 + sx * 0.15))
		# a loop of cord to lift it by, through two holes
		S.tube(b, S.smooth([Vector3(sx * 0.196, 0.145, -0.045), Vector3(sx * 0.213, 0.143, -0.043), Vector3(sx * 0.2235, 0.115, -0.026), Vector3(sx * 0.224, 0.104, 0.0), Vector3(sx * 0.2215, 0.117, 0.028), Vector3(sx * 0.212, 0.143, 0.044), Vector3(sx * 0.196, 0.145, 0.045)], 2), 0.0062, cord, 7, Vector2(0.0062, 0))
	# a dark cloth under them
	var q := []
	for c: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		q.append([Vector3(c[0] * 0.187, 0.152, c[1] * 0.127), Y, M.ink("felt", Color(0.09, 0.12, 0.1)), Vector2(c[0], c[1]) * 0.1, Vector2.ZERO])
	b.quad(q[0], q[1], q[2], q[3])
	# a clasp in front, waiting for its lid
	board(b, at(0, 0.158, 0.1412), Vector3(0.046, 0.04, 0.0036), 0.0012, brass, Vector2(0, 0.5))
	S.tube(b, S.smooth([Vector3(-0.012, 0.164, 0.141), Vector3(-0.012, 0.162, 0.1505), Vector3(0.0, 0.152, 0.1525), Vector3(0.012, 0.162, 0.1505), Vector3(0.012, 0.164, 0.141)], 2), 0.0024, brass, 5, Vector2(0, 0.3))
	for p: Vector2 in [Vector2(-0.018, 0.143), Vector2(0.018, 0.143), Vector2(-0.018, 0.173), Vector2(0.018, 0.173)]:
		stud(b, Vector3(p.x, p.y, 0.1428), Z, 0.003, brass, 5)
	# the lid, leaning on its back
	var lid := Transform3D(Basis(Y, 0.02) * Basis(X, atan2(0.075, RIM - 0.004)), Vector3(0.012, 0.003, -0.2392)) * at(0, 0.139, 0)
	board(b, lid, Vector3(0.4, 0.278, 0.013), 0.0025, wood, Vector2(3, 0.81))
	for x: float in [-0.13, 0.13]:   # (what keeps it straight, and in its place when it is on)
		board(b, lid * at(x, 0.0, 0.0125), Vector3(0.034, 0.238, 0.0125), 0.0025, M.ink("wood", PINE.darkened(0.08)), Vector2(0, 0.22 + x))
		for y: float in [-0.09, 0.09]:
			stud(b, lid * Vector3(x, y, 0.0185), lid.basis.z, 0.0045, brass, 6)
	S.turn(b, lid * Transform3D(Basis(X, -PI * 0.5), Vector3(0, 0, -0.006)), [[0.011, -0.002], [0.009, 0.004], [0.008, 0.01], [0.015, 0.0165], [0.0155, 0.021], [0.011, 0.026], [0.0, 0.0275]], 12, brass, Vector2(0, 0.4))
	# the marbles
	var dice := S.Dice.new(77)
	for i in HEAP.size():
		var e: Array = HEAP[i]
		var sort: int = [0, 1, 0, 3, 2, 0, 1, 3, 0, 2][i % 10]
		_ball(b, Vector3(e[0], e[1], e[2]), e[3], M.ink("marble", GLASS[(i * 5 + i / 8) % GLASS.size()]), Vector2(dice.f(), sort), e[4])
	return b


static var _ico := []   # the triangles of a ball of 80


# A round ball; low: nothing of it that faces further down than that (it lies on others).
static func _ball(b: S.Bag, c: Vector3, r: float, col: Color, uv2: Vector2, low: float) -> void:
	if _ico.is_empty():
		var f := (1.0 + sqrt(5.0)) * 0.5
		var v := []
		for p: Vector3 in [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f), Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)]:
			v.append(p.normalized())
		var t := []
		for q: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
			var a: Vector3 = v[q[0]]
			var d: Vector3 = v[q[1]]
			var e: Vector3 = v[q[2]]
			var ad := (a + d).normalized()
			var de := (d + e).normalized()
			var ea := (e + a).normalized()
			t.append_array([[a, ad, ea], [ad, d, de], [ea, de, e], [ad, de, ea]])
		_ico = t
	for t: Array in _ico:
		if ((t[0] as Vector3).y + t[1].y + t[2].y) / 3.0 < low:
			continue
		var q := []
		for n: Vector3 in t:
			q.append([c + n * r, n, col, Vector2.ZERO, uv2])
		b.tri(q[0], q[1], q[2])
