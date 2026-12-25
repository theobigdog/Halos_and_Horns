# The shapes the giant nursery is made of (day_care_shapes.gd): boxes with rolled edges, turned things, bent rods, cut-out boards, sheets.
# A Bag gathers them by material name (day_care_shaders.gd) with their own normals, so edges stay crisp and nothing is smoothed by guess.
# UV is meters, x along the grain; UV2 = (0, a number of its own); a color's alpha is the material's.
extends RefCounted

var b := {}                 # material -> [points, normals, colors, uvs, uv2s]
var seed_ := 0.37


func _to(mat: String) -> Array:
	if not b.has(mat):
		b[mat] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]
	return b[mat]


# A corner: [place, normal, color, uv]. A triangle whose front is the side its normals are on (Godot winds clockwise).
func tri(mat: String, p: Array, q: Array, r: Array) -> void:
	var n: Vector3 = p[1] + q[1] + r[1]
	var x: Vector3 = (q[0] - p[0]).cross(r[0] - p[0])
	if x.length_squared() < 1e-12:
		return
	var o := _to(mat)
	for c: Array in ([p, r, q] if x.dot(n) > 0.0 else [p, q, r]):
		o[0].append(c[0])
		o[1].append(c[1])
		o[2].append(c[2])
		o[3].append(c[3])
		o[4].append(Vector2(0, seed_))


func quad(mat: String, p: Array, q: Array, r: Array, s: Array) -> void:
	tri(mat, p, q, r)
	tri(mat, p, r, s)


func next() -> void:        # (another board: another grain)
	seed_ = fposmod(seed_ + 0.61803, 1.0)


# A box with rolled edges. The grain runs along its longest side. Alpha: 1 in a face, falling to 0 at the edge over `rub` meters.
func box(mat: String, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), steps := 2, rub := 0.09, grain := -1) -> void:
	next()
	var h := s * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.95)
	var long := grain if grain >= 0 else s.max_axis_index()
	var a1 := Color(col, col.a)
	for f in 6:
		var ax := f / 2
		var sg := 1.0 if f % 2 == 0 else -1.0
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		if w == long:
			var t := u
			u = w
			w = t
		var cu := _cuts(h[u], r, steps, rub)
		var cw := _cuts(h[w], r, steps, rub)
		var g := []
		for i in cu.size():
			var row := []
			for j in cw.size():
				var p := Vector3.ZERO
				p[ax] = sg * h[ax]
				p[u] = cu[i][0]
				p[w] = cw[j][0]
				var core := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
				var d := (p - core).normalized()
				row.append([c + bas * (core + d * r), bas * d, Color(a1, a1.a * minf(cu[i][1], cw[j][1])), Vector2(cu[i][0], cw[j][0] + ax * 0.7)])
			g.append(row)
		for i in cu.size() - 1:
			for j in cw.size() - 1:
				quad(mat, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1])


# Where a face is cut along one side: [place, how far from the edge (0..1)].
static func _cuts(h: float, r: float, steps: int, rub: float) -> Array:
	var out := []
	for i in range(steps, 0, -1):
		out.append([-(h - r) - r * tan(PI * 0.25 * i / steps), 0.25 * (1.0 - float(i) / steps)])
	out.append([-(h - r), 0.3])
	var m := minf(rub, (h - r) * 0.8)
	out.append([-(h - r) + m, 1.0])
	out.append([(h - r) - m, 1.0])
	out.append([h - r, 0.3])
	for i in range(1, steps + 1):
		out.append([(h - r) + r * tan(PI * 0.25 * i / steps), 0.25 * (1.0 - float(i) / steps)])
	return out


# Turned round y: prof [[radius, height, color?], ...] from the foot up the outside. Corners sharper than 40 degrees stay sharp.
func turn(mat: String, xf: Transform3D, prof: Array, n: int, col: Color) -> void:
	next()
	var m := prof.size()
	var nb := xf.basis.orthonormalized()
	var along := 0.0
	var dirs := []
	for i in m - 1:
		dirs.append((Vector2(prof[i + 1][0], prof[i + 1][1]) - Vector2(prof[i][0], prof[i][1])).normalized())
	var c0 := col
	for i in m - 1:
		var p0 := Vector2(prof[i][0], prof[i][1])
		var p1 := Vector2(prof[i + 1][0], prof[i + 1][1])
		if p0.distance_to(p1) < 1e-5:
			continue
		if prof[i].size() > 2:
			c0 = prof[i][2]
		var c1: Color = prof[i + 1][2] if prof[i + 1].size() > 2 else c0
		var d: Vector2 = dirs[i]
		var n0: Vector2 = (d + dirs[i - 1]).normalized() if i > 0 and d.dot(dirs[i - 1]) > 0.766 else d
		var n1: Vector2 = (d + dirs[i + 1]).normalized() if i < m - 2 and d.dot(dirs[i + 1]) > 0.766 else d
		var next_along := along + p0.distance_to(p1)
		var r := maxf(p0.x, p1.x)
		for j in n:
			var q := []
			for e: Array in [[p0, n0, j, along, c0], [p1, n1, j, next_along, c1], [p1, n1, j + 1, next_along, c1], [p0, n0, j + 1, along, c0]]:
				var a := TAU * (int(e[2]) % n) / n
				var o := Vector3(cos(a), 0, sin(a))
				var flat_ := absf(d.x) > 0.95   # (a lid or a foot: its grain runs straight across)
				q.append([xf * (o * e[0].x + Vector3.UP * e[0].y), nb * (o * e[1].y - Vector3.UP * e[1].x).normalized(), e[4], Vector2(o.x, o.z) * e[0].x if flat_ else Vector2(e[3], TAU * r * float(e[2]) / n)])
			quad(mat, q[0], q[1], q[2], q[3])
		along = next_along


func rod(mat: String, a: Vector3, z: Vector3, r: float, col: Color, n := 10, cap := true) -> void:   # a straight one with rounded ends
	var y := (z - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
	var l := a.distance_to(z)
	var c := r * 0.35
	turn(mat, Transform3D(Basis(x, y, x.cross(y)), a), [[0.0, 0.0], [r - c, 0.0], [r, c], [r, l - c], [r - c, l], [0.0, l]] if cap else [[r, 0.0], [r, l]], n, col)


# A bent rod along pts; r a number, or one for each point. closed: a loop.
func tube(mat: String, pts: Array, r, col: Color, n := 8, closed := false) -> void:
	next()
	var m := pts.size()
	var rings := []
	var side := Vector3.ZERO
	var along := 0.0
	var first := Vector3.ZERO
	for i in m + (1 if closed else 0):
		var p: Vector3 = pts[i % m]
		var t: Vector3 = ((pts[(i + 1) % m] if closed else pts[mini(i + 1, m - 1)]) - (pts[(i - 1 + m) % m] if closed else pts[maxi(i - 1, 0)])).normalized()
		if i == 0:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
			first = side
		elif closed and i == m:
			side = first
		else:
			side = (side - t * side.dot(t)).normalized()
		if i > 0:
			along += p.distance_to(pts[(i - 1) % m])
		var up := t.cross(side)
		var rr: float = r[i % m] if r is Array else r
		var ring := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			var d := side * cos(a) + up * sin(a)
			ring.append([p + d * rr, d, col, Vector2(along, TAU * rr * j / n)])
		rings.append(ring)
	for i in rings.size() - 1:
		for j in n:
			quad(mat, rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1])
	if not closed:
		for e: int in [0, m - 1]:
			var t: Vector3 = ((pts[0] - pts[1]) if e == 0 else (pts[m - 1] - pts[m - 2])).normalized()
			for j in range(1, n - 1):
				tri(mat, [rings[e][0][0], t, col, Vector2.ZERO], [rings[e][j][0], t, col, Vector2.ZERO], [rings[e][j + 1][0], t, col, Vector2.ZERO])


# A board cut out along `outline` (x, y; either way round), `deep` thick from z = 0 to its front at z = deep, its front edge rolled by `bev`.
# back: the back too. soft: how sharp a corner of the outline may be and still be rounded over (cosine).
func plate(mat: String, xf: Transform3D, outline: PackedVector2Array, deep: float, bev: float, col: Color, back := false, soft := 0.75) -> void:
	next()
	var o := outline
	if Geometry2D.is_polygon_clockwise(o):
		o = o.duplicate()
		o.reverse()
	var m := o.size()
	var nb := xf.basis.orthonormalized()
	var en := []              # each edge's outward normal
	for i in m:
		var d := (o[(i + 1) % m] - o[i]).normalized()
		en.append(Vector2(d.y, -d.x))
	var inner := PackedVector2Array()
	for i in m:
		var n0: Vector2 = en[(i - 1 + m) % m]
		var n1: Vector2 = en[i]
		var mid := (n0 + n1).normalized()
		inner.append(o[i] - mid * bev / maxf(mid.dot(n1), 0.35))
	var idx := Geometry2D.triangulate_polygon(inner)
	var b2 := bev
	while idx.is_empty() and b2 > 0.0005:   # (horns and clefts: each corner goes to the nearest spot of the outline drawn in properly)
		var best := PackedVector2Array()
		for q: PackedVector2Array in Geometry2D.offset_polygon(o, -b2, Geometry2D.JOIN_ROUND):
			if q.size() > best.size():
				best = q
		b2 *= 0.6
		if best.size() < 3:
			continue
		var line := PackedVector2Array()
		for i in m:
			var near := best[0]
			for j in best.size():
				var c := Geometry2D.get_closest_point_to_segment(o[i], best[j], best[(j + 1) % best.size()])
				if c.distance_squared_to(o[i]) < near.distance_squared_to(o[i]):
					near = c
			inner[i] = near
			if line.is_empty() or line[-1].distance_to(near) > 0.0004:
				line.append(near)
		if line[0].distance_to(line[-1]) < 0.0004:
			line.remove_at(line.size() - 1)
		idx = Geometry2D.triangulate_polygon(line)
		if not idx.is_empty():
			var pts := PackedInt32Array()
			for i in idx:            # (back to the corners' own numbers)
				var at := 0
				for j in m:
					if inner[j].distance_to(line[i]) <= 0.0004:
						at = j
						break
				pts.append(at)
			idx = pts
	if idx.is_empty():
		push_error("day_care_kit: a board that can't be cut out (%d corners, %s)" % [m, mat])
	for sd: int in ([1, -1] if back else [1]):
		var n := nb * Vector3(0, 0, sd)
		for i in range(0, idx.size(), 3):
			var q := []
			for e in 3:
				var p := inner[idx[i + e]]
				q.append([xf * Vector3(p.x, p.y, deep if sd > 0 else 0.0), n, col, p])
			tri(mat, q[0], q[1], q[2])
	var at := 0.0
	var edge := Color(col, col.a * (0.35 if deep < 0.4 else 0.8))
	for i in m:
		var j := (i + 1) % m
		var n0: Vector2 = en[i]
		var na: Vector2 = (n0 + en[(i - 1 + m) % m]).normalized() if n0.dot(en[(i - 1 + m) % m]) > soft else n0
		var nz: Vector2 = (n0 + en[j]).normalized() if n0.dot(en[j]) > soft else n0
		var l := o[i].distance_to(o[j])
		var out := func(p: Vector2, z: float, n: Vector2, up: float, c: Color, u: float) -> Array:
			return [xf * Vector3(p.x, p.y, z), nb * Vector3(n.x * sqrt(1.0 - up * up), n.y * sqrt(1.0 - up * up), up), c, Vector2(u, z)]
		var lo := bev if back else 0.0
		quad(mat, out.call(o[i], lo, na, 0.0, edge, at), out.call(o[j], lo, nz, 0.0, edge, at + l), out.call(o[j], deep - bev, nz, 0.0, edge, at + l), out.call(o[i], deep - bev, na, 0.0, edge, at))
		quad(mat, out.call(o[i], deep - bev, na, 0.25, edge, at), out.call(o[j], deep - bev, nz, 0.25, edge, at + l), out.call(inner[j], deep, nz, 0.95, col, at + l), out.call(inner[i], deep, na, 0.95, col, at))
		if back:
			quad(mat, out.call(o[i], bev, na, -0.25, edge, at), out.call(o[j], bev, nz, -0.25, edge, at + l), out.call(inner[j], 0.0, nz, -0.95, col, at + l), out.call(inner[i], 0.0, na, -0.95, col, at))
		at += l


# A flat frame lying on a face: outer half sizes a, inner half sizes i, standing `deep` out.
func frame(mat: String, xf: Transform3D, a: Vector2, i: Vector2, deep: float, bev: float, col: Color) -> void:
	next()
	var nb := xf.basis.orthonormalized()
	var cs := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in 4:
		var c0: Vector2 = cs[k]
		var c1: Vector2 = cs[(k + 1) % 4]
		var out := (c0 + c1) * 0.5
		var rows := [[a, 0.0, 0.0, 1.0, 0.3], [a, deep - bev, 0.0, 1.0, 0.3], [a - Vector2(bev, bev), deep, 0.9, 1.0, 1.0], [i + Vector2(bev, bev), deep, 0.9, -1.0, 1.0], [i, deep - bev, 0.0, -1.0, 0.3], [i, 0.0, 0.0, -1.0, 0.3]]
		for e in 5:
			var q := []
			for w: Array in [[rows[e], c0], [rows[e + 1], c0], [rows[e + 1], c1], [rows[e], c1]]:
				var t: Array = w[0]
				var p: Vector2 = t[0] * w[1]
				var up: float = 1.0 if e == 2 else t[2]
				var n := Vector3(out.x * t[3] * sqrt(1.0 - up * up), out.y * t[3] * sqrt(1.0 - up * up), up)
				var along := p.x if absf(out.y) > 0.5 else p.y
				q.append([xf * Vector3(p.x, p.y, t[1]), nb * n, Color(col, col.a * t[4]), Vector2(along, float(t[0].x) + t[1])])
			quad(mat, q[0], q[1], q[2], q[3])


# A sheet of rows x cols points, at.call(u, v) -> place, u and v 0..1; its front is the side `flip` says. uv: meters over its whole width and height.
func sheet(mat: String, rows: int, cols: int, at: Callable, col: Color, uv: Vector2, flip := false, both := false) -> void:
	next()
	var g := []
	for i in rows + 1:
		var row := []
		for j in cols + 1:
			var u := float(j) / cols
			var v := float(i) / rows
			var p: Vector3 = at.call(u, v)
			var du: Vector3 = at.call(minf(u + 0.004, 1.0), v) - at.call(maxf(u - 0.004, 0.0), v)
			var dv: Vector3 = at.call(u, minf(v + 0.004, 1.0)) - at.call(u, maxf(v - 0.004, 0.0))
			var n := du.cross(dv)
			if n.length_squared() < 1e-14:
				n = p - (at.call(0.5, 0.5) as Vector3)
			n = n.normalized() * (-1.0 if flip else 1.0)
			row.append([p, n, col, Vector2(u * uv.x, v * uv.y)])
		g.append(row)
	for i in rows:
		for j in cols:
			quad(mat, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1])
			if both:
				var q := []
				for c: Array in [g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]]:
					q.append([c[0], -c[1], c[2], c[3]])
				quad(mat, q[0], q[1], q[2], q[3])


# A round thing with a shape of its own: half sizes r, squareness e (1 an egg, under 1 squarer), lump(direction) -> how much further out.
func puff(mat: String, xf: Transform3D, r: Vector3, col: Color, lat := 12, lon := 18, e := 1.0, lump := Callable()) -> void:
	var at := func(u: float, v: float) -> Vector3:
		var th := PI * (v - 0.5)
		var a := TAU * u
		var d := Vector3(cos(th) * cos(a), sin(th), cos(th) * sin(a))
		var p := Vector3(signf(d.x) * pow(absf(d.x), e), signf(d.y) * pow(absf(d.y), e), signf(d.z) * pow(absf(d.z), e)) * r
		return xf * (p * (1.0 + (float(lump.call(d)) if lump.is_valid() else 0.0)))
	next()
	var g := []
	for i in lat + 1:
		var row := []
		for j in lon + 1:
			var u := float(j % lon) / lon
			var v := float(i) / lat
			var p: Vector3 = at.call(u, v)
			var vv := clampf(v, 0.02, 0.98)
			var n: Vector3 = ((at.call(u, vv + 0.01) as Vector3) - at.call(u, vv - 0.01)).cross((at.call(u + 0.005, vv) as Vector3) - at.call(u - 0.005, vv)).normalized()
			if i == 0 or i == lat:
				n = xf.basis.orthonormalized() * Vector3(0, -1 if i == 0 else 1, 0)
			row.append([p, n, col, Vector2(u * TAU * maxf(r.x, r.z), v * PI * r.y)])
		g.append(row)
	var mid := xf.origin
	for i in lat:
		for j in lon:
			for q: Array in [[g[i][j], g[i + 1][j], g[i + 1][j + 1]], [g[i][j], g[i + 1][j + 1], g[i][j + 1]]]:
				if (q[0][1] as Vector3).dot(q[0][0] - mid) < 0.0:
					for c: Array in q:
						c[1] = -c[1]
				tri(mat, q[0], q[1], q[2])


# [[name, mesh], ...], by material.
func meshes() -> Array:
	var out := []
	for mat: String in b:
		var o: Array = b[mat]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = o[0]
		a[Mesh.ARRAY_NORMAL] = o[1]
		a[Mesh.ARRAY_COLOR] = o[2]
		a[Mesh.ARRAY_TEX_UV] = o[3]
		a[Mesh.ARRAY_TEX_UV2] = o[4]
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.index()
		out.append([mat, st.commit()])
	return out


func triangles() -> int:
	var n := 0
	for mat: String in b:
		n += b[mat][0].size() / 3
	return n
