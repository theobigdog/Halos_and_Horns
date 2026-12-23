# The basics' haberdashery (Dec 22): the trims every plain garment may wear, all real geometry with thickness, laid on
# whatever surface the garment gives (cloth.gd builds the garments and calls these).
# A SURFACE is a Callable(q: Vector2, d: float) -> Vector3: q in metres on the cloth (x across, y up), d off it. cloth.gd's
# on_top / on_sleeve / on_hips / on_leg give one for each part of a garment; flat() gives a plain plane.
# A LINE on it is `run` (an open curve through points) or `ring` (all the way round): [points, outward normals].
#   band     a strip of any cross-section along a line (cuffs, belts, straps)      piping  a raised cord sewn along a line
#   rope     a twisted two-colour cord        applique  a layer of cloth between two edges (yokes, flames)
#   patch    a sewn-on patch, pocket or flap  blade     a leaf, feather, flame tongue, horn: tapered, domed
#   feather  an embroidered feather           plate     a flat metal or leather piece of any outline
#   stud, dome (a low half dome), button, frame (a buckle's), chain, stitches (big hand stitches), tassel, fringe, cone
# Edges for applique: scallops (a cloud's), flames. Everything is a function of position: no RNG.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const P_DENIM := 3.0
const P_CORD := 5.0
const P_METAL := 6.0
# (cloth.gd's shader paints these)
const P_LEATHER := 11.0
const P_ROPE := 12.0       # UV: (metres along, across -1 .. 1); its second colour is the look's "rope2"
const P_CHECK := 13.0      # a woven check in the vertex colour, black and the look's "check2"
const P_STARS := 14.0      # a lining strewn with stars in the look's "star"
const P_SATIN := 15.0      # smooth piping
const P_THREAD := 16.0     # embroidery: satin stitch slanting off a middle rib. UV: (across -1 .. 1, metres along)

# Cross-sections: [across, out, light].
const PIPE := [[-1.0, -0.35, 0.65], [-0.52, 0.86, 1.0], [0.52, 0.86, 1.0], [1.0, -0.35, 0.65]]
const CORD := [[-1.0, -0.35, 0.65], [0.0, 0.94, 1.0], [1.0, -0.35, 0.65]]     # (a thin one: lit as round, two faces wide)


# ================================================================ sheets

# rows of points (all as long), joined; wrap: each row's end meets its start (its first column is repeated at the end, so
# UV runs on). uv(i, j) and uv2(i, j) -> Vector2, tint(i, j) -> Color (a: how open to the light), part(i) -> its cloth.
# Faces turn toward out(p), decided once for the whole sheet: a hem's turned-in lip keeps facing its own way.
static func sheet(b, rows: Array, wrap: bool, out: Callable, uv: Callable, uv2: Callable, tint: Callable, part: Callable) -> int:
	var n: int = rows[0].size()
	var cols := n + 1 if wrap else n
	var base: int = b.v.size()
	for i in rows.size():
		var pt: float = part.call(i)
		for j in cols:
			b.paint(tint.call(i, j), pt)
			b.add(rows[i][j % n], uv.call(i, j), uv2.call(i, j))
	var vote := 0.0
	for i in range(0, rows.size() - 1):
		for j in range(0, cols - 1, 3):
			var a: Vector3 = b.v[base + i * cols + j]
			var nn: Vector3 = ((b.v[base + (i + 1) * cols + j] as Vector3) - a).cross((b.v[base + i * cols + j + 1] as Vector3) - a)
			vote += signf(nn.dot(out.call(a))) * nn.length()
	join(b, base, rows.size(), cols, vote > 0.0)
	return base


# The faces of a grid of vertices already in the bag.
static func join(b, base: int, rows: int, cols: int, up: bool) -> void:
	for i in rows - 1:
		for j in cols - 1:
			var a := base + i * cols + j
			var a1 := a + 1
			var c := a + cols
			var c1 := c + 1
			# (a doubled row, where two colours meet, has nothing between)
			if b.v[a] == b.v[c] and b.v[a1] == b.v[c1]:
				continue
			# (Godot's front is clockwise seen from outside)
			# (nor has a side drawn to a point: a button's middle)
			if b.v[a] != b.v[a1]:
				b.idx.append_array([a, a1, c1] if up else [a, c1, a1])
			if b.v[c] != b.v[c1]:
				b.idx.append_array([a, c1, c] if up else [a, c, c1])


static func shade(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# ================================================================ surfaces and lines

# A plane at p facing n, `up` its up.
static func flat(p: Vector3, n: Vector3, up := Vector3.UP) -> Callable:
	var nn := n.normalized()
	var sx := up.cross(nn).normalized()
	var u := nn.cross(sx)
	return func(q: Vector2, d: float) -> Vector3: return p + sx * q.x + u * q.y + nn * d


static func nrm(on: Callable, q: Vector2, d := 0.0) -> Vector3:
	return ((on.call(q, d + 0.004) as Vector3) - (on.call(q, d) as Vector3)).normalized()


# A smooth curve through 2D points on a surface, n + 1 points.
static func run(on: Callable, pts: Array, n: int, d := 0.0, smooth := true) -> Array:
	var flat3 := []
	for p: Vector2 in pts:
		flat3.append(Vector3(p.x, p.y, 0.0))
	var out := [[], []]
	for p: Vector3 in (K.spline(flat3, n) if smooth else flat3):
		var q := Vector2(p.x, p.y)
		out[0].append(on.call(q, d))
		out[1].append(nrm(on, q, d))
	return out


# All the way round a surface `w` metres round, at height y (a number, or a Callable(q.x) -> height); n points.
static func ring(on: Callable, w: float, y, n: int, d := 0.0) -> Array:
	var out := [[], []]
	for i in n:
		var x := w * (float(i) / n - 0.5)
		var q := Vector2(x, y.call(x) if y is Callable else float(y))
		out[0].append(on.call(q, d))
		out[1].append(nrm(on, q, d))
	return out


# ================================================================ along a line

# A strip along a line: prof is its cross-section [across, out, light (, Color)] from one edge to the other, `k` times as
# big. sewn: stitched along both edges (denim, leather).
static func band(b, line: Array, prof: Array, tint: Color, part: float, closed := false, sewn := false, k := 1.0) -> void:
	var pts: Array = line[0]
	var outs: Array = line[1]
	var n := pts.size()
	var cols := n + 1 if closed else n
	var base: int = b.v.size()
	var sides := []
	var ls := [0.0]
	for j in n:
		var j0 := posmod(j - 1, n) if closed else maxi(j - 1, 0)
		var j1 := (j + 1) % n if closed else mini(j + 1, n - 1)
		sides.append(((pts[j1] as Vector3) - (pts[j0] as Vector3)).cross(outs[j]).normalized())
		ls.append(float(ls[-1]) + (pts[j] as Vector3).distance_to(pts[(j + 1) % n]))
	var e0 := float(prof[0][0])
	var e1 := float(prof[-1][0])
	b.group()
	for i in prof.size():
		var e: Array = prof[i]
		var ed := minf(absf(float(e[0]) - e0), absf(e1 - float(e[0]))) * k if sewn else 1.0
		b.paint(shade(e[3] if e.size() > 3 else tint, float(e[2]) if e.size() > 2 else 1.0), part)
		for j in cols:
			var q := j % n
			b.add((pts[q] as Vector3) + (sides[q] as Vector3) * float(e[0]) * k + (outs[q] as Vector3) * float(e[1]) * k,
					Vector2(float(ls[j]), float(e[0]) * (k if part != P_ROPE and part != P_THREAD else 1.0)), Vector2(ed, 1.0))
	join(b, base, prof.size(), cols, true)


static func piping(b, line: Array, r: float, tint: Color, part := P_SATIN, closed := false) -> void:
	band(b, line, PIPE if r > 0.0045 or part == P_METAL else CORD, tint, part, closed, false, r)


static func rope(b, line: Array, r: float, tint: Color, closed := false) -> void:
	band(b, line, PIPE, tint, P_ROPE, closed, false, r)


# Big stitches one after another along a line of surface points: each `len` long with `gap` between.
static func stitches(b, on: Callable, pts: Array, len: float, gap: float, r: float, tint: Color, slant := 0.0) -> void:
	var left := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var e: Vector2 = pts[i + 1]
		var l := a.distance_to(e)
		if l < 1e-5:
			continue
		var u := (e - a) / l
		var m := int(round(l / (len + gap)))
		for s in maxi(m, 1):
			var c := a + u * l * (s + 0.5) / maxi(m, 1)
			var v := u.rotated(slant)
			var line := [[], []]
			for t: float in [-0.5, -0.32, 0.32, 0.5]:
				var q := c + v * len * t
				line[0].append(on.call(q, r * (-0.4 if absf(t) > 0.4 else 0.5)))
				line[1].append(nrm(on, q))
			band(b, line, [[-1.0, -0.4, 0.8], [0.0, 1.0, 1.0], [1.0, -0.4, 0.8]], tint, P_SATIN, false, false, r)


# Loose threads hanging from a line: one a step, `len` long along `down`.
static func fringe(b, line: Array, len: float, down: Vector3, w: float, tint: Color, part := P_SATIN, seed := 0.0) -> void:
	var pts: Array = line[0]
	var outs: Array = line[1]
	b.group()
	for i in pts.size():
		var p: Vector3 = pts[i]
		var n: Vector3 = outs[i]
		var h := K.hash1(i * 1.93 + seed)
		var s := down.cross(n).normalized()
		b.paint(shade(tint, 0.85 + 0.15 * h), part)
		var l := len * (0.45 + 0.75 * h)
		var a: int = b.add(p - s * w * 0.5 - down * 0.003 + n * 0.0006, Vector2(i * 0.01, 0.0), Vector2.ONE)
		var c: int = b.add(p + s * w * 0.5 - down * 0.003 + n * 0.0006, Vector2(i * 0.01, 0.0), Vector2.ONE)
		var d: int = b.add(p + down * l + s * (h - 0.5) * w * 2.0 + n * (0.0006 + 0.004 * (h - 0.3)), Vector2(i * 0.01, l), Vector2.ONE)
		b.tri(a, c, d, n)


# ================================================================ layers of cloth

# A cloud's edge along y0 from x0 to x1: `n` round bumps hanging down, `r` deep, big and small by turns. m points a bump.
static func scallops(x0: float, x1: float, y0: float, r: float, n: int, m := 7) -> Array:
	var out := []
	var ws := []
	var sum := 0.0
	for i in n:
		var w := [1.0, 0.72, 1.18, 0.84, 1.08][i % 5] as float
		ws.append(w)
		sum += w
	var x := x0
	for i in n:
		var w: float = (x1 - x0) * float(ws[i]) / sum
		for j in m:
			var t := float(j) / m
			out.append(Vector2(x + w * (0.5 - 0.5 * cos(PI * lerpf(t, 0.5 - 0.5 * cos(PI * t), -0.35))), y0 - r * float(ws[i]) * pow(sin(PI * t), 0.72)))
		x += w
	out.append(Vector2(x1, y0))
	return out


# Tongues of flame along y0 from x0 to x1, between lo and hi high, leaning over at their tips.
static func flames(x0: float, x1: float, y0: float, lo: float, hi: float, n: int, seed := 0.0, lean := 0.5, m := 5) -> Array:
	var out := []
	var w := (x1 - x0) / n
	for i in n:
		var a := Vector2(x0 + w * i, y0)
		var e := Vector2(x0 + w * (i + 1), y0)
		var h := lerpf(lo, hi, K.hash1(seed + i * 3.17) * 0.45 + (0.55 if i % 2 == 0 else 0.0))
		var side := lean * (1.0 if K.hash1(seed + i * 5.3 + 2.0) > 0.35 else -0.7)
		var tip := Vector2(a.x + w * (0.5 + side * 0.55), y0 + h)
		var c1 := Vector2(a.x + w * (0.34 - side * 0.35), y0 + h * 0.42)
		var c2 := Vector2(e.x - w * (0.3 + side * 0.32), y0 + h * 0.36)
		for j in m:
			var t := float(j) / m
			out.append(a.lerp(c1, t).lerp(c1.lerp(tip, t), t))
		for j in m:
			var t := float(j) / m
			out.append(tip.lerp(c2, t).lerp(c2.lerp(e, t), t))
	out.append(Vector2(x1, y0))
	return out


# A layer of cloth from the line `base` (its hidden or sewn side) to the line `edge`, as many points in each, `th` thick;
# piped along its edge if `pipe` > 0; soft: its base is as high as the rest (tucked under something, or going on from cloth as high).
static func applique(b, on: Callable, base_y: float, edge: Array, th: float, tint: Color, part: float, pipe := 0.0, pipe_col := Color.WHITE, closed := false, soft := false) -> void:
	var rows := []
	var tall := 0.0
	for q: Vector2 in edge:
		tall = maxf(tall, absf(q.y - base_y))
	var steps := clampi(int(ceil(tall / 0.02)), 2, 5)
	var fr := []
	var ds := []
	for i in steps + 1:
		fr.append(0.95 * i / steps)
		ds.append((th - 0.0007 if soft else 0.0004) if i == 0 else th)
	fr.append(1.0)
	ds.append(-0.0006)
	for i in fr.size():
		var row := []
		for q: Vector2 in edge:
			row.append(on.call(Vector2(q.x, lerpf(base_y, q.y, fr[i])), ds[i]))
		rows.append(row)
	b.group()
	var mid: Vector2 = edge[edge.size() / 2]
	var base: int = b.v.size()
	var n := edge.size()
	for i in fr.size():
		b.paint(shade(tint, 0.7 if i == fr.size() - 1 else 1.0), part)
		for j in n:
			var q: Vector2 = edge[j]
			b.add(rows[i][j], Vector2(q.x, lerpf(base_y, q.y, fr[i])), Vector2(1.0, 1.0))
	var vote := 0.0
	for j in range(0, n - 1, 2):
		var a: Vector3 = rows[0][j]
		vote += ((rows[2][j] as Vector3) - a).cross((rows[0][j + 1] as Vector3) - a).dot(nrm(on, edge[j]))
	join(b, base, fr.size(), n, vote > 0.0)
	if pipe > 0.0:
		piping(b, run(on, edge if not closed else edge.slice(0, n - 1), 0, th * 0.6, false), pipe, pipe_col, P_SATIN, closed)


# A patch sewn on: w x h round `at` (its middle), `th` thick. o: nu, nv; "puff" its middle's fullness; "taper" how much
# narrower its foot; "point" how far its lower edge comes down in the middle; "cut" its lower corners cut off; "tilt".
static func patch(b, on: Callable, at: Vector2, w: float, h: float, th: float, tint: Color, part: float, o := {}) -> void:
	var nu := int(o.get("nu", 6))
	var nv := int(o.get("nv", 6))
	var puff := float(o.get("puff", 0.0))
	var taper := float(o.get("taper", 0.0))
	var point := float(o.get("point", 0.0))
	var cut := float(o.get("cut", 0.0))
	var tilt := float(o.get("tilt", 0.0))
	var base: int = b.v.size()
	b.group()
	for i in nv + 3:
		var v := clampf(float(i - 1) / nv, 0.0, 1.0)
		for j in nu + 3:
			var u := clampf(float(j - 1) / nu, 0.0, 1.0) * 2.0 - 1.0
			var rim := i == 0 or j == 0 or i == nv + 2 or j == nu + 2
			var q := Vector2(u * w * 0.5 * (1.0 - taper * v), h * 0.5 - v * (h - cut * absf(u) * absf(u)) - point * v * (1.0 - absf(u)))
			var ed := minf((1.0 - absf(u)) * w * 0.5, minf(v, 1.0 - v) * h)
			b.paint(shade(tint, 0.6 if rim else 1.0), part)
			b.add(on.call(at + q.rotated(tilt), -0.0006 if rim else th + puff * (1.0 - u * u) * sin(PI * v)), at + q, Vector2(ed, 1.0))
	var a: Vector3 = b.v[base]
	var s: Vector3 = ((b.v[base + nu + 3 + nu + 2] as Vector3) - a)
	var t: Vector3 = ((b.v[base + (nv + 2) * (nu + 3)] as Vector3) - a)
	join(b, base, nv + 3, nu + 3, t.cross(s).dot(nrm(on, at)) > 0.0)


# A tapered, domed shape along a curve of surface points: half as wide as w(t) says (t 0 .. 1; a Vector2: each side its own), `th` thick, `d` off the
# surface; `edge` its rim's colour.
static func blade(b, on: Callable, pts: Array, n: int, w: Callable, th: float, tint: Color, part: float, edge = null, d := 0.0) -> void:
	var flat3 := []
	for p: Vector2 in pts:
		flat3.append(Vector3(p.x, p.y, 0.0))
	var sp := K.spline(flat3, n)
	var base: int = b.v.size()
	var rim: Color = edge if edge != null else tint
	var len := 0.0
	b.group()
	var mid := Vector2.ZERO
	for i in n + 1:
		var p := Vector2(sp[i].x, sp[i].y)
		var e := Vector2(sp[mini(i + 1, n)].x, sp[mini(i + 1, n)].y) - Vector2(sp[maxi(i - 1, 0)].x, sp[maxi(i - 1, 0)].y)
		var side := Vector2(-e.y, e.x).normalized()
		var ww = w.call(float(i) / n)
		var hl: float = ww.x if ww is Vector2 else ww
		var hr: float = ww.y if ww is Vector2 else ww
		if i > 0:
			len += p.distance_to(Vector2(sp[i - 1].x, sp[i - 1].y))
		if i == n / 2:
			mid = p
		for s: Array in [[-1.0, 0.0, 0.7], [-0.78, 0.75, 1.0], [0.0, 1.0, 1.0], [0.78, 0.75, 1.0], [1.0, 0.0, 0.7]]:
			b.paint(shade(rim if absf(s[0]) > 0.7 else tint, s[2]), part)
			var hw := hl if float(s[0]) < 0.0 else hr
			b.add(on.call(p + side * hw * float(s[0]), d - 0.0004 + th * float(s[1]) * smoothstep(0.0, 0.004, hw)), Vector2(s[0], len), Vector2.ONE)
	var o: Vector3 = b.v[base + (n / 2) * 5]
	var vote := ((b.v[base + (n / 2 + 1) * 5] as Vector3) - o).cross((b.v[base + (n / 2) * 5 + 4] as Vector3) - o).dot(nrm(on, mid))
	join(b, base, n + 1, 5, vote > 0.0)


# An embroidered feather along a curve from its quill's end to its tip, `w` its half width, notched here and there.
static func feather(b, on: Callable, pts: Array, w: float, tint: Color, rib: Color, d := 0.0012, n := 22) -> void:
	blade(b, on, pts, n, func(t: float) -> Vector2:
		var k := smoothstep(0.08, 0.36, t) * sqrt(maxf(1.0 - pow(smoothstep(0.4, 1.0, t), 2.0), 0.0))
		# (a barb parted: the vane draws in slowly toward the tip, then starts again)
		var part := func(at: float) -> float: return 1.0 - 0.42 * maxf(1.0 - (at - t) / 0.09, 0.0) * float(t < at)
		return Vector2(maxf(w * k * part.call(0.36) * part.call(0.7), w * 0.07), maxf(0.9 * w * k * part.call(0.53), w * 0.07)), 0.0013, tint, P_THREAD, null, d)
	piping(b, run(on, pts, maxi(n / 2, 6), d + 0.0012), w * 0.075, rib, P_SATIN)


# ================================================================ hard things

# A flat piece of any outline (surface points, round), `th` thick with a bevelled edge.
static func plate(b, on: Callable, outline: Array, th: float, tint: Color, part := P_METAL, bevel := 0.0012, d := 0.0) -> void:
	var n := outline.size()
	var poly := PackedVector2Array(outline)
	var cc := Geometry2D.is_polygon_clockwise(poly)
	var inset := PackedVector2Array()
	for i in n:
		var e0 := (poly[i] - poly[posmod(i - 1, n)]).normalized()
		var e1 := (poly[(i + 1) % n] - poly[i]).normalized()
		var m := Vector2(-(e0.y + e1.y), e0.x + e1.x)
		m = m.normalized() * (-1.0 if cc else 1.0)
		inset.append(poly[i] + m * bevel)
	b.group()
	var base: int = b.v.size()
	for r: Array in [[poly, d - 0.0005, 0.7], [poly, d + th - bevel, 0.95], [inset, d + th, 1.0]]:
		b.paint(shade(tint, r[2]), part)
		for i in n + 1:
			b.add(on.call(r[0][i % n], r[1]), r[0][i % n], Vector2.ONE)
	var n0 := nrm(on, poly[0])
	var o: Vector3 = b.v[base]
	var out2 := poly[0] - inset[0]
	var outv: Vector3 = (on.call(poly[0] + out2, 0.0) as Vector3) - (on.call(poly[0], 0.0) as Vector3)
	join(b, base, 3, n + 1, ((b.v[base + n + 1] as Vector3) - o).cross((b.v[base + 1] as Vector3) - o).dot(outv + n0 * 0.0001) > 0.0)
	b.group()
	b.paint(shade(tint, 1.0), part)
	var first: int = b.v.size()
	for q in inset:
		b.add(on.call(q, d + th), q, Vector2.ONE)
	var tris := Geometry2D.triangulate_polygon(inset)
	for t in tris.size() / 3:
		b.tri(first + tris[t * 3], first + tris[t * 3 + 1], first + tris[t * 3 + 2], n0)


# An ellipse's outline for plate().
static func oval(at: Vector2, rx: float, ry: float, n := 16) -> Array:
	var out := []
	for i in n:
		out.append(at + Vector2(cos(TAU * i / n) * rx, sin(TAU * i / n) * ry))
	return out


# A pointed stud (four-sided) or, round, a dome.
static func stud(b, on: Callable, at: Vector2, r: float, h: float, tint: Color, round := false, d := 0.0) -> void:
	if round:
		var c: Vector3 = on.call(at, d)
		var n := nrm(on, at)
		dome(b, c, n, r, h, tint)
		return
	var tip: Vector3 = on.call(at, d + h)
	for i in 4:
		var a := TAU * i / 4.0
		var e := TAU * (i + 1) / 4.0
		b.group()
		b.paint(shade(tint, 1.0), P_METAL)
		var p: int = b.add(on.call(at + Vector2(cos(a), sin(a)) * r, d - 0.0004))
		var q: int = b.add(on.call(at + Vector2(cos(e), sin(e)) * r, d - 0.0004))
		var t: int = b.add(tip)
		b.tri(p, q, t, (((b.v[p] as Vector3) + b.v[q]) * 0.5 - (on.call(at, d) as Vector3)).normalized() + nrm(on, at))


# A round metal head on a surface at p facing n (nothing under it: its foot is in the cloth).
static func dome(b, p: Vector3, n: Vector3, r: float, h: float, tint: Color) -> void:
	var sx := n.cross(Vector3.UP).normalized()
	var up := sx.cross(n)
	var m := 6 if r < 0.004 else 9
	b.group()
	b.paint(shade(tint, 1.0), P_METAL)
	var base: int = b.v.size()
	for e: Array in [[1.0, -0.15], [0.76, 0.65]]:
		for i in m:
			var a := TAU * i / m
			b.add(p + (sx * cos(a) + up * sin(a)) * r * float(e[0]) + n * h * float(e[1]), Vector2.ZERO, Vector2.ONE)
	var top: int = b.add(p + n * h, Vector2.ZERO, Vector2.ONE)
	for i in m:
		var j := (i + 1) % m
		var out: Vector3 = (b.v[base + i] as Vector3) - p + n * h
		b.tri(base + i, base + j, base + m + j, out)
		b.tri(base + i, base + m + j, base + m + i, out)
		b.tri(base + m + i, base + m + j, top, n)


# A sewn button: a rimmed disc with a dimple.
static func button(b, on: Callable, at: Vector2, r: float, tint: Color, part := 8.0, d := 0.0) -> void:
	var rows := []
	for e: Array in [[1.0, -0.0004, 0.7], [1.02, r * 0.28, 0.95], [0.82, r * 0.42, 1.0], [0.6, r * 0.25, 0.75], [0.0, r * 0.22, 0.9]]:
		rows.append(e)
	b.group()
	var base: int = b.v.size()
	for e: Array in rows:
		b.paint(shade(tint, e[2]), part)
		for i in 11:
			b.add(on.call(at + Vector2(cos(TAU * i / 10.0), sin(TAU * i / 10.0)) * r * float(e[0]), d + float(e[1])), Vector2.ZERO, Vector2.ONE)
	var o: Vector3 = b.v[base + 11]
	join(b, base, rows.size(), 11, ((b.v[base + 22] as Vector3) - o).cross((b.v[base + 12] as Vector3) - o).dot(nrm(on, at)) > 0.0)


# A buckle's frame, w x h, `r` its bar, with a prong; upright on the surface.
static func frame(b, on: Callable, at: Vector2, w: float, h: float, r: float, tint: Color, d := 0.0, tilt := 0.0) -> void:
	var pts := []
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var c := Vector2(cos(a), sin(a))
		var q := Vector2(signf(c.x) * pow(absf(c.x), 0.45) * w * 0.5, signf(c.y) * pow(absf(c.y), 0.45) * h * 0.5)
		pts.append(at + q.rotated(tilt))
	piping(b, run(on, pts, 0, d + r * 0.3, false), r, tint, P_METAL, true)
	piping(b, run(on, [at + Vector2(-w * 0.5, 0).rotated(tilt), at + Vector2(w * 0.56, 0).rotated(tilt)], 3, d + r * 0.7), r * 0.75, tint, P_METAL)


# Links along a path of points.
static func chain(b, path: Array, link: float, r: float, tint: Color) -> void:
	var len := 0.0
	for i in path.size() - 1:
		len += (path[i] as Vector3).distance_to(path[i + 1])
	var n := maxi(int(round(len / (link * 0.72))), 1)
	var sp := K.spline(path, n * 2)
	b.paint(shade(tint, 1.0), P_METAL)
	for i in n:
		var c: Vector3 = sp[i * 2 + 1]
		var t: Vector3 = ((sp[i * 2 + 2] as Vector3) - (sp[i * 2] as Vector3)).normalized()
		var side := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.FORWARD).normalized()
		var up := side.cross(t)
		var s := (side if i % 2 == 0 else up)
		var pts := []
		for q in 7:
			var a := TAU * q / 6.0
			pts.append(c + t * cos(a) * link * 0.5 + s * sin(a) * link * 0.3)
		b.group()
		b.round_tube(pts, up if i % 2 == 0 else side, 3, func(_t: float) -> float: return r, false)


# A tassel hanging from p: a wrapped head and a skirt of threads.
static func tassel(b, p: Vector3, len: float, r: float, tint: Color, head: Color) -> void:
	var rows := []
	for e: Array in [[0.0, 0.3], [-0.05, 0.75], [-0.14, 0.85], [-0.22, 0.6], [-0.26, 0.7], [-0.4, 0.95], [-0.8, 1.05], [-1.0, 1.15]]:
		var row := []
		for j in 12:
			var a := TAU * j / 12.0
			var k := 1.0 - (0.22 if j % 2 == 1 and float(e[0]) < -0.25 else 0.0)
			row.append(p + Vector3(cos(a) * r * float(e[1]) * k, len * (float(e[0]) - (0.06 * K.hash1(j * 2.3) if float(e[0]) < -0.9 else 0.0)), sin(a) * r * float(e[1]) * k))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(q: Vector3) -> Vector3: return Vector3(q.x - p.x, 0.0, q.z - p.z),
			func(i: int, j: int) -> Vector2: return Vector2(j * 0.004, i * 0.01), func(_i: int, _j: int) -> Vector2: return Vector2.ONE,
			func(i: int, j: int) -> Color: return shade(head if i < 5 else tint, 0.72 if j % 2 == 1 and i > 4 else 1.0),
			func(_i: int) -> float: return P_SATIN)


# A stuffed, curved cone (a cloth horn) along a path, r at its foot.
static func cone(b, path: Array, r: float, tint: Color, tip: Color, part: float, sides := 9) -> void:
	var fr: Array = K.frames(path, Vector3.FORWARD)
	var rows := []
	var n := path.size()
	for i in n:
		var t := float(i) / (n - 1)
		var rr := r * pow(maxf(1.0 - t, 0.0), 0.7) + 0.0004
		var row := []
		for j in sides:
			var a := TAU * j / sides
			row.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * rr)
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(q: Vector3) -> Vector3:
			var best := INF
			var c := Vector3.ZERO
			for p: Vector3 in path:
				if p.distance_squared_to(q) < best:
					best = p.distance_squared_to(q)
					c = p
			return q - c,
			func(i: int, j: int) -> Vector2: return Vector2(j * 0.01, i * 0.01), func(_i: int, _j: int) -> Vector2: return Vector2.ONE,
			func(i: int, _j: int) -> Color: return shade(tint.lerp(tip, smoothstep(0.5, 0.8, float(i) / (n - 1))), 0.7 if i == 0 else 1.0),
			func(_i: int) -> float: return part)
