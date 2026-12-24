# The pen the beach structures (beach_pieces.gd) are drawn with: boards with rubbed edges, tubes, turned things, sheets, rope and hand-painted
# lettering, all into two meshes (`solid`, `cloth`: beach_pieces_shaders.gd says what UV, UV2 and COLOR carry). `at` is where the part being drawn
# lies in the piece. Solids go into `shapes` ([shape, place]) beside what is drawn. No random numbers but its own seeds, counted up from 1.
extends RefCounted

const NS = preload("res://scripts/neon_shapes.gd")   # (its alphabet: strokes, one unit tall)
const S = preload("res://scripts/beach_pieces_shaders.gd")


class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()

	func add(p: Vector3, nn: Vector3, col: Color, a: Vector2, b: Vector2) -> int:
		v.append(p)
		n.append(nn)
		c.append(col)
		uv.append(a)
		uv2.append(b)
		return v.size() - 1

	func tri(a: int, b: int, d: int) -> void:   # (turned to face the way its corners' normals do)
		var x := (v[b] - v[a]).cross(v[d] - v[a])
		if x.length_squared() < 1e-15:
			return
		if x.dot(n[a] + n[b] + n[d]) > 0.0:
			ix.append_array([a, d, b])
		else:
			ix.append_array([a, b, d])

	func quad(a: int, b: int, d: int, e: int) -> void:
		tri(a, b, d)
		tri(a, d, e)

	func arrays() -> Array:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = ix
		return arr


var solid := Buf.new()
var cloth := Buf.new()
var at := Transform3D.IDENTITY
var shapes := []
var _n := 0


func num() -> float:
	_n += 1
	return fposmod(_n * 0.61803, 1.0)


# 0..1, always the same for the same i and k.
static func h(i: int, k := 0) -> float:
	return fposmod(sin(i * 12.9898 + k * 78.233 + 1.7) * 4375.85, 1.0)


static func basis_x(x: Vector3, up := Vector3.UP) -> Basis:   # x along `x`, y as near `up` as it goes
	x = x.normalized()
	if absf(x.dot(up)) > 0.99:
		up = Vector3.RIGHT if absf(x.x) < 0.9 else Vector3.BACK
	var z := x.cross(up).normalized()
	return Basis(x, z.cross(x), z)


static func basis_y(y: Vector3) -> Basis:
	y = y.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


static func a(c: Color, al: float) -> Color:
	return Color(c.r, c.g, c.b, al)


# ---------------------------------------------------------------- shapes

# A board: its middle c, size s (x along the grain, y thick, z wide) turned by b, its edges rubbed off by ch. skip: faces left out (bits: +x 1,
# -x 2, +y 4, -y 8, +z 16, -z 32), where it lies against something. end: the color of its sawn ends (left out: painted over).
func board(c: Vector3, s: Vector3, b: Basis, col: Color, sub := S.WOOD, ch := 0.006, skip := 0, end := Color(-1, 0, 0)) -> void:
	var xf := at * Transform3D(b, c)
	var hs := s * 0.5
	ch = minf(ch, minf(hs.x, minf(hs.y, hs.z)) * 0.7)
	var sd := num()
	var id := Vector2(sub, sd)
	var off := Vector2(sd * 13.0, sd * 3.0)
	var put := func(p: Vector3, ax: int, sg: float, cc: Color, i2: Vector2, sawn := false, edge := false) -> int:
		var nn := Vector3.ZERO
		nn[ax] = sg
		var uv := Vector2(p.z, p.y) if sawn else (Vector2(p.x, p.z) if ax == 1 else Vector2(p.x, p.y + hs.z + 0.1)) + off
		if edge:
			uv = Vector2(p.x, p.y + 0.37 * p.z) + off   # (never the same all across the edge)
		return solid.add(xf * p, (xf.basis * nn).normalized(), cc, uv, i2)
	var face := a(col, 1.0)
	var rub := a(col, 0.0)
	for f in 6:
		if skip & (1 << f):
			continue
		var ax := f / 2
		var sg := 1.0 if f % 2 == 0 else -1.0
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		var q := []
		var sawn := ax == 0 and end.r >= 0.0
		for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			var p := Vector3.ZERO
			p[ax] = sg * hs[ax]
			p[u] = k[0] * (hs[u] - ch)
			p[w] = k[1] * (hs[w] - ch)
			q.append(put.call(p, ax, sg, a(end, 1.0) if sawn else face, Vector2(S.END, sd) if sawn else id, sawn))
		solid.quad(q[0], q[1], q[2], q[3])
	for e: Array in [[0, 1, 2], [1, 2, 0], [2, 0, 1]]:   # the rubbed edges: between the faces of two axes, along the third
		for s1: float in [-1.0, 1.0]:
			for s2: float in [-1.0, 1.0]:
				if skip & (1 << (e[0] * 2 + (0 if s1 > 0 else 1))) and skip & (1 << (e[1] * 2 + (0 if s2 > 0 else 1))):
					continue
				var q := []
				for t: float in [-1.0, 1.0]:
					var p1 := Vector3.ZERO
					p1[e[0]] = s1 * hs[e[0]]
					p1[e[1]] = s2 * (hs[e[1]] - ch)
					p1[e[2]] = t * (hs[e[2]] - ch)
					var p2 := p1
					p2[e[0]] = s1 * (hs[e[0]] - ch)
					p2[e[1]] = s2 * hs[e[1]]
					q.append(put.call(p1, e[0], s1, rub, id, false, true))
					q.append(put.call(p2, e[1], s2, rub, id, false, true))
				solid.quad(q[0], q[1], q[3], q[2])
	for k in 8:
		var sg := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1)
		var out := 0
		for ax in 3:
			out += 1 if skip & (1 << (ax * 2 + (0 if sg[ax] > 0 else 1))) else 0
		if out >= 2:
			continue
		var q := []
		for ax in 3:
			var p := sg * (hs - Vector3(ch, ch, ch))
			p[ax] = sg[ax] * hs[ax]
			q.append(put.call(p, ax, sg[ax], rub, id, false, true))
		solid.tri(q[0], q[1], q[2])


# A round thing along pts, r a number or one for each point (Vector2: half width along `side`, half depth). closed: a ring. caps: 1 the first end, 2 the last.
func tube(pts: Array, r, n: int, col, sub := S.METAL, caps := 3, closed := false, side := Vector3.ZERO, buf: Buf = null) -> void:
	if buf == null:
		buf = solid
	var m := pts.size()
	var id := Vector2(sub, num())
	var rope := sub == S.ROPE
	var along := 0.0
	var sd := side
	var last := []
	var count := m + 1 if closed else m
	for i in count:
		var p: Vector3 = pts[i % m]
		var fore: Vector3 = pts[(i + 1) % m] if closed else pts[mini(i + 1, m - 1)]
		var back: Vector3 = pts[(i + m - 1) % m] if closed else pts[maxi(i - 1, 0)]
		var t := (fore - back).normalized()
		if i == 0 and sd == Vector3.ZERO:
			sd = basis_x(t).z
		sd = (sd - t * sd.dot(t)).normalized()
		var up := t.cross(sd)
		var rr: Vector2 = Vector2.ONE * r if r is float else (r[i % m] if r[i % m] is Vector2 else Vector2.ONE * float(r[i % m]))
		var cc: Color = col[i % m] if col is Array else col
		if rope:
			cc.a = rr.x * 10.0
		if i > 0:
			along += p.distance_to(pts[(i - 1) % m])
		var ring := []
		for j in n + 1:
			var an := TAU * j / n
			var d := sd * cos(an) * rr.x + up * sin(an) * rr.y
			var nn := (sd * cos(an) * rr.y + up * sin(an) * rr.x)
			nn = nn.normalized() if nn.length() > 1e-6 else t
			ring.append(buf.add(at * (p + d), (at.basis * nn).normalized(), cc, Vector2(float(j) / n, along) if rope else Vector2(along, an * maxf(rr.x, 0.004)), id))
		if i > 0:
			for j in n:
				buf.quad(last[j], ring[j], ring[j + 1], last[j + 1])
		if not closed and ((i == 0 and caps & 1) or (i == m - 1 and caps & 2)):
			var out := (at.basis * (-t if i == 0 else t)).normalized()
			if rr.x > 0.0005:
				var mid := buf.add(at * p, out, cc, Vector2.ZERO, id if not rope else Vector2(S.WOOD, 0.3))
				var rim := []
				for j in n:
					rim.append(buf.add(buf.v[ring[j]], out, cc, Vector2(cos(TAU * j / n), sin(TAU * j / n)) * rr.x, id if not rope else Vector2(S.WOOD, 0.3)))
				for j in n:
					buf.tri(mid, rim[j], rim[(j + 1) % n])
		last = ring


func ring(c: Vector3, b: Basis, big: float, r: float, n: int, m: int, col, sub := S.METAL) -> void:   # (lying in b's x and z)
	var pts := []
	for i in n:
		pts.append(c + b * Vector3(cos(TAU * i / n) * big, 0, sin(TAU * i / n) * big))
	tube(pts, r, m, col, sub, 0, true, b.y)


# Turned round the y axis through c (b.y up): prof [[radius, height, color?], ...], up the outside, inward over the top. A corner sharper than about
# 45 degrees stays sharp. bend(p) moves its points (a leaning trunk).
func lathe(c: Vector3, prof: Array, n: int, col: Color, sub := S.METAL, b := Basis(), bend := Callable()) -> void:
	var id := Vector2(sub, num())
	var xf := at * Transform3D(b, c)
	var m := prof.size()
	var nrm := []
	var big := 0.0
	for i in m - 1:
		var d := Vector2(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1])
		nrm.append(Vector2(d.y, -d.x).normalized() if d.length() > 1e-6 else Vector2(0, 1))
		big = maxf(big, prof[i][0])
	var y := 0.0
	var cc := col
	var ca := []
	for i in m:
		if prof[i].size() > 2:
			cc = prof[i][2]
		ca.append(cc)
	for i in m - 1:
		var n0: Vector2 = nrm[i]
		var n1: Vector2 = nrm[i]
		if i > 0 and n0.dot(nrm[i - 1]) > 0.7:
			n0 = (n0 + nrm[i - 1]).normalized()
		if i < m - 2 and n1.dot(nrm[i + 1]) > 0.7:
			n1 = (n1 + nrm[i + 1]).normalized()
		var y1 := y + Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i + 1][0], prof[i + 1][1]))
		var last := []
		for j in n + 1:
			var an := TAU * j / n
			var row := []
			for k in 2:
				var e: Array = prof[i + k]
				var nn := n0 if k == 0 else n1
				var p := Vector3(cos(an) * e[0], e[1], sin(an) * e[0])
				if bend.is_valid():
					p = bend.call(p)
				row.append(solid.add(xf * p, (xf.basis * Vector3(cos(an) * nn.x, nn.y, sin(an) * nn.x)).normalized(), ca[i + k], Vector2(y if k == 0 else y1, an * big), id))
			if j > 0:
				solid.quad(last[0], last[1], row[1], row[0])
			last = row
		y = y1


# Rope wound round a post of radius r at c, `turns` times upward from y0: half round strands, one above the other, tucked in at both ends.
func wound(c: Vector3, r: float, y0: float, turns: int, thick: float, n: int, col: Color, b := Basis()) -> void:
	var xf := at * Transform3D(b, c)
	for k in turns:
		var id := Vector2(S.ROPE, num())
		var cc := a(col.darkened(0.12 * h(k, int(c.x * 90.0 + c.z * 70.0))), thick * 10.0)
		var last := []
		for j in n + 1:
			var an := TAU * j / n
			var row := []
			for q in 4:
				var t := -1.15 + 2.3 * q / 3.0
				var rr := r + thick * (0.17 + cos(t))
				if (k == 0 and q == 0) or (k == turns - 1 and q == 3):   # (tucked in)
					rr = r - 0.95 * thick
				var y := y0 + (k + 0.5) * thick * 1.86 + sin(t) * thick
				row.append(solid.add(xf * Vector3(cos(an) * rr, y, sin(an) * rr), (xf.basis * Vector3(cos(an) * cos(t), sin(t), sin(an) * cos(t))).normalized(), cc, Vector2(t / TAU, an * r), id))
			if j > 0:
				for q in 3:
					solid.quad(last[q], last[q + 1], row[q + 1], row[q])
			last = row


func egg(c: Vector3, r: Vector3, lat: int, lon: int, col: Color, sub := S.ROUGH, b := Basis(), lump := 0.0, from := 0) -> void:   # from: rows at its foot left out
	var id := Vector2(sub, num())
	var xf := at * Transform3D(b, c)
	var last := []
	for i in range(from, lat + 1):
		var th := PI * i / lat
		var row := []
		for j in lon + 1:
			var an := TAU * j / lon
			var d := Vector3(cos(an) * sin(th), -cos(th), sin(an) * sin(th))
			var k := 1.0 + lump * (sin(d.x * 5.0 + id.y * 40.0) * cos(d.z * 6.0 + id.y * 9.0) + 0.5 * sin(d.y * 7.0 + id.y * 20.0))
			row.append(solid.add(xf * (d * r * k), (xf.basis * (d / r)).normalized(), col, Vector2(an * r.x, th * r.y), id))
		if not last.is_empty():
			for j in lon:
				solid.quad(last[j], row[j], row[j + 1], last[j + 1])
		last = row


# A sheet of corners rows x cols, fn(i, j) -> [place, color, uv, uv2 (cloth only)], smooth, facing `toward` at its middle.
func sheet(rows: int, cols: int, fn: Callable, toward: Vector3, sub := S.WOOD, buf: Buf = null) -> void:
	var g := []
	for i in rows + 1:
		var row := []
		for j in cols + 1:
			row.append(fn.call(i, j))
		g.append(row)
	var id := Vector2(sub, num())
	var ns := []
	var side := 0.0
	for i in rows + 1:
		for j in cols + 1:
			var du: Vector3 = g[mini(i + 1, rows)][j][0] - g[maxi(i - 1, 0)][j][0]
			var dv: Vector3 = g[i][mini(j + 1, cols)][0] - g[i][maxi(j - 1, 0)][0]
			if dv.length() < 1e-6:   # (a row drawn together to a point)
				dv = g[clampi(i + (1 if i == 0 else -1), 0, rows)][mini(j + 1, cols)][0] - g[clampi(i + (1 if i == 0 else -1), 0, rows)][maxi(j - 1, 0)][0]
			if du.length() < 1e-6:
				du = g[mini(i + 1, rows)][clampi(j + (1 if j == 0 else -1), 0, cols)][0] - g[maxi(i - 1, 0)][clampi(j + (1 if j == 0 else -1), 0, cols)][0]
			var nn := du.cross(dv).normalized()
			side += nn.dot(toward)
			ns.append(nn)
	var sg := 1.0 if side >= 0.0 else -1.0
	var b: Buf = buf if buf != null else solid
	var ids := []
	for i in rows + 1:
		for j in cols + 1:
			var q: Array = g[i][j]
			ids.append(b.add(at * (q[0] as Vector3), (at.basis * (ns[i * (cols + 1) + j] * sg)).normalized(), q[1], q[2], q[3] if q.size() > 3 else id))
	for i in rows:
		for j in cols:
			var k := i * (cols + 1) + j
			b.quad(ids[k], ids[k + 1], ids[k + cols + 2], ids[k + cols + 1])


# A flat shape cut out of a board: its outline in x and y (any way round), `thick` in z about 0, laid down by xf.
func plate(outline: PackedVector2Array, thick: float, xf: Transform3D, col: Color, sub := S.PAINT) -> void:
	var f := at * xf
	var id := Vector2(sub, num())
	var tris := Geometry2D.triangulate_polygon(outline)
	var cc := a(col, 1.0)
	var rub := a(col, 0.0 if sub != S.GLOW and sub != S.GLOSS else col.a)
	for s: float in [1.0, -1.0]:
		var ids := []
		for q in outline:
			ids.append(solid.add(f * Vector3(q.x, q.y, s * thick * 0.5), (f.basis * Vector3(0, 0, s)).normalized(), cc, q, id))
		for i in range(0, tris.size(), 3):
			solid.tri(ids[tris[i]], ids[tris[i + 1]], ids[tris[i + 2]])
	var way := 1.0 if Geometry2D.is_polygon_clockwise(outline) else -1.0
	var n := outline.size()
	for i in n:
		var p := outline[i]
		var q := outline[(i + 1) % n]
		var o := (q - p).orthogonal().normalized() * -way
		if Geometry2D.is_point_in_polygon((p + q) * 0.5 + o * 0.0005, outline):
			o = -o
		var nn := (f.basis * Vector3(o.x, o.y, 0)).normalized()
		var r := []
		for e: Array in [[p, 1.0], [q, 1.0], [q, -1.0], [p, -1.0]]:
			r.append(solid.add(f * Vector3(e[0].x, e[0].y, e[1] * thick * 0.5), nn, rub, Vector2(p.distance_to(e[0]), e[1] * thick * 0.5), id))
		solid.quad(r[0], r[1], r[2], r[3])


# A horn from `foot`, leaning out along `out` (flat) and curling up: `tall` high, r thick at its foot.
func horn(foot: Vector3, out: Vector3, tall: float, r: float, col: Color, n := 8, sub := S.GLOSS) -> void:
	var pts := []
	var rs := []
	var cs := []
	for i in 7:
		var t := i / 6.0
		pts.append(foot + out * tall * (0.52 * sin(t * 2.25)) + Vector3.UP * tall * (0.12 * t + 0.88 * t * t * (1.7 - 0.7 * t)))
		rs.append(r * (1.0 - 0.93 * pow(t, 1.25)))
		cs.append(col.lerp(col.darkened(0.55), smoothstep(0.35, 1.0, t)))
	tube(pts, rs, n, cs, sub, 1)


# ---------------------------------------------------------------- lettering

# Hand-painted capitals along a line: on(u, v, w) -> [place, normal] lays them down (u from the line's middle, v from its foot, w out of the board).
# o: weight (stroke width / height), raise (metres: carved letters standing off; left out: flat paint), cols (a color per letter, in turn), gap, wide,
# bounce (how merrily they stand), first (the size of a word's first letter over the others), shadow ([color, du, dv]), sub. Gives the line's width.
func words(text: String, on: Callable, height: float, col: Color, o := {}) -> float:
	var wt: float = o.get("weight", 0.2)
	var gap: float = o.get("gap", 0.2)
	var wide: float = o.get("wide", 1.0)
	var first: float = o.get("first", 1.0)
	var bounce: float = o.get("bounce", 0.0)
	var u := 0.0
	var set := []      # [letter, left, size]
	var fresh := true
	for i in text.length():
		var ch := text[i]
		var z := first if fresh and ch != " " else 1.0
		fresh = ch == " "
		var w: float = (0.1 if ch in ".:" else float(NS.ABC[ch][0])) * wide * z
		set.append([ch, u, z, w])
		u += w + (gap if i < text.length() - 1 else 0.0)
	var cols: Array = o.get("cols", [col])
	var sub: int = o.get("sub", S.GLOSS)
	var passes := []
	if o.has("shadow"):
		var sh: Array = o["shadow"]
		passes.append([Vector2(sh[1], sh[2]), sh[0], 0.0, 0.0, wt])
	passes.append([Vector2.ZERO, null, float(o.get("raise", 0.0)), 0.0016 if o.has("shadow") else 0.0, wt])
	for ps: Array in passes:
		var nr := 0
		for i in set.size():
			var e: Array = set[i]
			if e[0] == " ":
				continue
			var cc: Color = ps[1] if ps[1] != null else cols[nr % cols.size()]
			nr += 1
			var tilt := bounce * (h(i, 7) - 0.5) * 0.24
			var lift := bounce * (h(i, 3) - 0.5) * 0.13
			var mid := Vector2(float(e[3]) * 0.5, 0.5 * float(e[2]))
			var strokes: Array = [[true, 0.0, [[0.0, -0.02], [0.0, 0.1], [0.1, 0.1], [0.1, -0.02]]]] if e[0] in ".:" else NS.ABC[e[0]][1]
			if e[0] == ":":
				strokes = strokes + [[true, 0.0, [[0.0, 0.5], [0.0, 0.62], [0.1, 0.62], [0.1, 0.5]]]]
			var sn := 0
			for s: Array in strokes:
				var pts := []
				for q: Array in s[2]:
					var x := [float(q[0]) * wide, float(q[1])]
					if q.size() > 2:
						x.append(q[2])
					pts.append(x)
				var line: PackedVector2Array = NS.thinned(NS.fillet(pts, s[0], s[1]), 0.010 if height > 0.4 else (0.015 if height > 0.13 else 0.026), s[0])
				var out := PackedVector2Array()
				for q in line:
					out.append((((q * float(e[2]) - mid).rotated(tilt) + mid) + Vector2(float(e[1]) - u * 0.5, lift)) * height + (ps[0] as Vector2))
				_stroke(out, s[0], ps[4] * height * (0.55 if e[0] in ".:" else 1.0), ps[2], float(ps[3]) + sn * 0.0013, on, cc, sub)
				sn += 1
	return u * height


# One brush stroke, `w` wide: flat, or raised by `up` with sloping sides.
func _stroke(p: PackedVector2Array, closed: bool, w: float, up: float, base: float, on: Callable, col: Color, sub: int) -> void:
	var n := p.size()
	var id := Vector2(sub, 0.37)
	var hw := w * 0.5
	var steps := 4 if w > 0.03 else 3   # (of a round end)
	var top := hw - minf(up * 0.6, hw * 0.4)
	var cc := a(col, 1.0)
	var put := func(q: Vector2, z: float, side: Vector2) -> int:
		var r: Array = on.call(q.x, q.y, z)
		var nn: Vector3 = r[1]
		if side != Vector2.ZERO:
			var e: Array = on.call(q.x + side.x * 0.01, q.y + side.y * 0.01, z)
			nn = (nn * 0.55 + ((e[0] as Vector3) - r[0]).normalized() * 0.83).normalized()
		return solid.add(at * (r[0] as Vector3), (at.basis * nn).normalized(), cc, q, id)
	var last := []
	for i in (n + 1 if closed else n):
		var k := i % n
		var d0 := (p[k] - p[(k + n - 1) % n]).normalized() if closed or k > 0 else (p[1] - p[0]).normalized()
		var d1 := (p[(k + 1) % n] - p[k]).normalized() if closed or k < n - 1 else d0
		var m := (d0.orthogonal() + d1.orthogonal())
		m = d0.orthogonal() if m.length() < 0.2 else m.normalized()
		var long := 1.0 / maxf(m.dot(d0.orthogonal()), 0.62)
		var row := [put.call(p[k] + m * top * long, base + up, Vector2.ZERO), put.call(p[k] - m * top * long, base + up, Vector2.ZERO)]
		if up > 0.0:
			row.append_array([put.call(p[k] + m * top * long, base + up, m), put.call(p[k] + m * hw * long, base - 0.013, m), put.call(p[k] - m * top * long, base + up, -m), put.call(p[k] - m * hw * long, base - 0.013, -m)])
		if i > 0:
			solid.quad(last[0], last[1], row[1], row[0])
			if up > 0.0:
				solid.quad(last[2], last[3], row[3], row[2])
				solid.quad(last[4], last[5], row[5], row[4])
		last = row
	if closed:
		if up == 0.0 and n == 4:   # (a full stop: filled)
			pass
		return
	for e in 2:   # round ends
		var c := p[0] if e == 0 else p[n - 1]
		var d := (p[0] - p[1]).normalized() if e == 0 else (p[n - 1] - p[n - 2]).normalized()
		var mid: int = put.call(c, base + up, Vector2.ZERO)
		var prev := []
		for j in steps + 1:
			var r := d.rotated(-PI * 0.5 + PI * j / float(steps))
			var row := [put.call(c + r * top, base + up, Vector2.ZERO)]
			if up > 0.0:
				row.append_array([put.call(c + r * top, base + up, r), put.call(c + r * hw, base - 0.013, r)])
			if j > 0:
				solid.tri(mid, prev[0], row[0])
				if up > 0.0:
					solid.quad(prev[1], prev[2], row[2], row[1])
			prev = row


# The flat face words() are painted on: its middle foot, turned so that x runs to the reader's right and z out of the board.
static func flat(xf: Transform3D) -> Callable:
	return func(u: float, v: float, w: float) -> Array: return [xf * Vector3(u, v, w), xf.basis.z]


# ---------------------------------------------------------------- solids

func box(c: Vector3, s: Vector3, b := Basis()) -> void:
	var bs := BoxShape3D.new()
	bs.size = s
	shapes.append([bs, at * Transform3D(b, c)])


func cyl(c: Vector3, r: float, tall: float, b := Basis()) -> void:
	var cs := CylinderShape3D.new()
	cs.radius = r
	cs.height = tall
	shapes.append([cs, at * Transform3D(b, c)])


func hull(pts: Array) -> void:
	var cs := ConvexPolygonShape3D.new()
	cs.points = PackedVector3Array(pts.map(func(p: Vector3) -> Vector3: return at * p))
	shapes.append([cs, Transform3D.IDENTITY])


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	for k in 2:
		var b: Buf = solid if k == 0 else cloth
		if not b.ix.is_empty():
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
			m.surface_set_material(m.get_surface_count() - 1, S.material(k == 1))
	return m
