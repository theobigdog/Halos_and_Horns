# The solid shapes the Master Crafter (theo_angel.gd) is made of: plates with a raised edge and a real thickness, tubes, turned
# pieces, bevelled boxes, light lines that know how far along they are (for the slow pulse), and soft shapes from signed distances.
# Everything goes into a tall_kit Bag, in whatever space its points are given in. Written to spend few triangles: an edge is two
# strips, a light line is a ridge of two, a node a small dome; what is too fine for that is painted (theo_angel_mat.gd).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")


# A grid of points as triangles, all turned the way `out` says at its middle. cols: a Color each (COLOR), or [] for the bag's own.
static func sheet(b, pts: Array, uvs: Array, uv2s: Array, cols: Array, out: Vector3) -> void:
	var nr := pts.size()
	var nc: int = pts[0].size()
	var base: int = b.v.size()
	var keep: Color = b.cur_col
	for i in nr:
		for j in nc:
			if not cols.is_empty():
				b.cur_col = cols[i][j]
			b.add(pts[i][j], uvs[i][j] if not uvs.is_empty() else Vector2(float(j) / (nc - 1), float(i) / (nr - 1)), uv2s[i][j] if not uv2s.is_empty() else Vector2.ZERO)
	b.cur_col = keep
	var sum := Vector3.ZERO
	var mi := nr / 2
	var mj := nc / 2
	for di: int in [-1, 0]:
		for dj: int in [-1, 0]:
			var i0 := clampi(mi + di, 0, nr - 2)
			var j0 := clampi(mj + dj, 0, nc - 2)
			var a: Vector3 = pts[i0][j0]
			sum += ((pts[i0][j0 + 1] as Vector3) - a).cross((pts[i0 + 1][j0 + 1] as Vector3) - a)
	var flip := sum.dot(out) > 0.0
	for i in nr - 1:
		for j in nc - 1:
			var p := base + i * nc + j
			var q := p + 1
			var r := p + nc + 1
			var s := p + nc
			if flip:
				b.idx.append_array([p, r, q, p, s, r])
			else:
				b.idx.append_array([p, q, r, p, r, s])


# A solid plate over a surface: P.call(u, v, h) is the point h metres off it (u across, v down, 0..1). Options:
#   thick (how far its edge goes down), rim (how high the edge stands), rw (how wide it is, m), edges [u0, u1, v0, v1] which have
#   one, rolled (a flat-topped edge, for the armor: one strip more), g / bl (COLOR.g, .b for the shader)
# UV: metres from its middle line across, metres down it; UV2: half its width there, its length; COLOR.r 1 on the edge.
static func plate(b, P: Callable, nu: int, nv: int, o := {}) -> void:
	var th: float = o.get("thick", 0.008)
	var rim: float = o.get("rim", 0.004)
	var rw: float = o.get("rw", 0.011)
	var e: Array = o.get("edges", [1, 1, 1, 1])
	var g: float = o.get("g", 0.0)
	var bl: float = o.get("bl", 0.0)
	var rolled: bool = o.get("rolled", false)
	var lv := 0.0
	var last: Vector3 = P.call(0.5, 0.0, 0.0)
	for i in range(1, 9):
		var p: Vector3 = P.call(0.5, i / 8.0, 0.0)
		lv += p.distance_to(last)
		last = p
	var vs := _steps(nv, minf(rw / maxf(lv, 0.001), 0.2), e[2], e[3], rolled)
	var hs := [-th, rim, rim * 0.92, 0.0]
	var pts := []
	var uvs := []
	var uv2s := []
	var cols := []
	for q: Array in vs:
		var v: float = q[0]
		var lu := 0.0
		last = P.call(0.0, v, 0.0)
		for i in range(1, 9):
			var p: Vector3 = P.call(i / 8.0, v, 0.0)
			lu += p.distance_to(last)
			last = p
		var row := []
		var ur := []
		var u2 := []
		var cr := []
		for s: Array in _steps(nu, minf(rw / maxf(lu, 0.001), 0.24), e[0], e[1], rolled):
			var lvl: int = mini(s[1], q[1])
			row.append(P.call(s[0], v, hs[mini(lvl, 3)]))
			ur.append(Vector2((float(s[0]) - 0.5) * lu, v * lv))
			u2.append(Vector2(lu * 0.5, lv))
			cr.append(Color(1.0 if lvl <= 2 else 0.0, g, bl, 1.0))
		pts.append(row)
		uvs.append(ur)
		uv2s.append(u2)
		cols.append(cr)
	b.group()
	sheet(b, pts, uvs, uv2s, cols, (P.call(0.5, 0.5, 0.01) as Vector3) - (P.call(0.5, 0.5, 0.0) as Vector3))


# [where, how far in from the edge (0 its foot, 1 its top, 2 the inner side of a rolled one's top, 3 the field)]
static func _steps(n: int, e: float, r0, r1, rolled: bool) -> Array:
	var out := []
	var foot := [[0.0, 0], [e * 0.22, 1], [e, 2], [e * 1.4, 3]] if rolled else [[0.0, 0], [e * 0.4, 1], [e * 1.35, 3]]
	var inn: float = foot[-1][0]
	if r0:
		out.append_array(foot)
	else:
		out.append([0.0, 9])
	var a: float = inn if r0 else 0.0
	var c: float = 1.0 - inn if r1 else 1.0
	for i in range(1, n):
		out.append([lerpf(a, c, float(i) / n), 9])
	if r1:
		for i in foot.size():
			out.append([1.0 - float(foot[foot.size() - 1 - i][0]), foot[foot.size() - 1 - i][1]])
	else:
		out.append([1.0, 9])
	return out


# A tube along a path. r: a number or r(t). UV2.x the metres along it from s0, UV.x round. Returns how far along it ends.
static func tube(b, path: Array, r, sides := 6, s0 := 0.0, caps := true, flat := 1.0, up0 := Vector3(0.02, 0.1, 1.0)) -> float:
	var fr: Array = K.frames(path, up0.normalized())
	var n := path.size()
	var base: int = b.v.size()
	var s := s0
	b.group()
	for i in n:
		if i > 0:
			s += (path[i] as Vector3).distance_to(path[i - 1])
		var rr: float = r.call(float(i) / (n - 1)) if r is Callable else r
		if i > 0 and i < n - 1:          # (sharp corners keep their width)
			rr /= _corner(path[i - 1], path[i], path[i + 1])
		for j in sides:
			var a := TAU * j / sides
			b.add((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr + (fr[i][1] as Vector3) * sin(a) * rr * flat, Vector2(float(j) / sides, float(i) / (n - 1)), Vector2(s, float(i) / (n - 1)))
	for i in n - 1:
		var mid: Vector3 = ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var p := base + i * sides + j
			var q := base + i * sides + j2
			var u := base + (i + 1) * sides + j2
			var w := base + (i + 1) * sides + j
			var o: Vector3 = (b.v[p] + b.v[q] + b.v[u] + b.v[w]) * 0.25 - mid
			b.tri(p, q, u, o)
			b.tri(p, u, w, o)
	if caps:
		for e: int in [0, n - 1]:
			var out: Vector3 = (path[e] as Vector3) - (path[1 if e == 0 else n - 2] as Vector3)
			for j in range(1, sides - 1):
				b.tri(base + e * sides, base + e * sides + j, base + e * sides + j + 1, out)
	return s


static func _corner(a: Vector3, p: Vector3, c: Vector3) -> float:
	return maxf(sqrt(maxf(0.5 + 0.5 * (p - a).normalized().dot((c - p).normalized()), 0.0)), 0.6)


# A line of light on a surface P(u, v, h) through the corners `pts` (u, v), h off it: a low ridge, its sides down on the surface.
# A round node at each index in `nodes`. UV2.x the metres along it from s0; COLOR.r 0 (a node 1). Returns how far along it ends.
static func trace(b, P: Callable, pts: Array, r: float, s0: float, nodes := [], h := 0.003, node_r := 0.0, step := 0.034) -> float:
	var path := []
	var up := []
	var at := []
	for i in pts.size():
		var a: Vector2 = pts[i]
		at.append(path.size())
		if i == pts.size() - 1:
			path.append(P.call(a.x, a.y, h))
			up.append(((P.call(a.x, a.y, h + 0.01) as Vector3) - (path[-1] as Vector3)).normalized())
			break
		var c: Vector2 = pts[i + 1]
		var n := maxi(1, int(ceilf((P.call(a.x, a.y, h) as Vector3).distance_to(P.call(c.x, c.y, h)) / step)))
		for k in n:
			var q := a.lerp(c, float(k) / n)
			path.append(P.call(q.x, q.y, h))
			up.append(((P.call(q.x, q.y, h + 0.01) as Vector3) - (path[-1] as Vector3)).normalized())
	var s1 := ridge(b, path, up, r, s0, h)
	for i: int in nodes:
		var d := s0
		for k in range(1, int(at[i]) + 1):
			d += (path[k] as Vector3).distance_to(path[k - 1])
		node(b, path[at[i]], up[at[i]], node_r if node_r > 0.0 else r * 3.2, d)
	return s1


# The ridge itself: along `path`, `up` the way out at each point; r half its width, h how far its foot is under the path.
static func ridge(b, path: Array, up: Array, r: float, s0: float, h: float) -> float:
	var keep: Color = b.cur_col
	b.cur_col = Color(0, keep.g, keep.b, keep.a)
	var n := path.size()
	var base: int = b.v.size()
	var s := s0
	b.group()
	for i in n:
		if i > 0:
			s += (path[i] as Vector3).distance_to(path[i - 1])
		var t: Vector3 = ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := t.cross(up[i]).normalized()
		var rr := r
		if i > 0 and i < n - 1:
			rr /= _corner(path[i - 1], path[i], path[i + 1])
		var foot: Vector3 = (path[i] as Vector3) - (up[i] as Vector3) * (h + 0.0008)
		b.add(foot + side * rr * 1.25, Vector2(0.0, 0.0), Vector2(s, 0.0))
		b.add((path[i] as Vector3) + (up[i] as Vector3) * r * 0.8, Vector2(0.5, 0.0), Vector2(s, 0.0))
		b.add(foot - side * rr * 1.25, Vector2(1.0, 0.0), Vector2(s, 0.0))
	for i in n - 1:
		for j in 2:
			var p := base + i * 3 + j
			b.tri(p, p + 1, p + 4, up[i])
			b.tri(p, p + 4, p + 3, up[i])
	b.cur_col = keep
	return s


# A round glowing node: a small dome.
static func node(b, c: Vector3, n: Vector3, r: float, s: float, sides := 9) -> void:
	var keep: Color = b.cur_col
	b.cur_col = Color(1, keep.g, keep.b, keep.a)
	var x := n.cross(Vector3(0.1, 1.0, 0.05)).normalized()
	var y := n.cross(x)
	b.group()
	var base: int = b.v.size()
	for q: Array in [[1.0, -0.3], [0.86, 0.38]]:
		for j in sides:
			var a := TAU * j / sides
			b.add(c + (x * cos(a) + y * sin(a)) * r * float(q[0]) + n * r * float(q[1]), Vector2(q[0], 0), Vector2(s, 0))
	var m: int = b.add(c + n * r * 0.68, Vector2.ZERO, Vector2(s, 0))
	for j in sides:
		var j2 := (j + 1) % sides
		var o: Vector3 = (b.v[base + j] as Vector3) - c + n * r * 0.2
		b.tri(base + j, base + j2, base + sides + j2, o)
		b.tri(base + j, base + sides + j2, base + sides + j, o)
		b.tri(m, base + sides + j, base + sides + j2, n)
	b.cur_col = keep


# A turned piece: [radius, height] rows round the local z of T. sharp: no smoothing between rows.
static func lathe(b, T: Transform3D, prof: Array, segs: int, sharp := false, turn := 0.0) -> void:
	for i in prof.size() - 1:
		if i == 0 or sharp:
			b.group()
		var base: int = b.v.size()
		for k in 2:
			for j in segs + 1:
				var a := TAU * j / segs + turn
				var q: Array = prof[i + k]
				b.add(T * Vector3(cos(a) * float(q[0]), sin(a) * float(q[0]), float(q[1])), Vector2(float(j) / segs, float(i + k) / (prof.size() - 1)), Vector2(float(q[0]), float(q[1])))
		var r0: float = prof[i][0]
		var r1: float = prof[i + 1][0]
		var dz: float = float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var am := TAU * (j + 0.5) / segs + turn
			var out := T.basis * Vector3(cos(am) * dz, sin(am) * dz, r0 - r1)
			if r0 > 0.0:      # (a ring that is a point has no width)
				b.tri(base + j, base + j + 1, base + segs + j + 2, out)
			if r1 > 0.0:
				b.tri(base + j, base + segs + j + 2, base + segs + j + 1, out)


# A box with bevelled edges, its faces flat. back: with its -z face too (one lying on something leaves it out).
static func box(b, T: Transform3D, size: Vector3, bev: float, back := false) -> void:
	var h := size * 0.5
	var P := func(d: Vector3, k: int) -> Vector3:
		var q := d * h
		for a in 3:
			if a != k:
				q[a] -= bev * signf(q[a])
		return T * q
	var quad := func(p: Array, uv := []) -> void:
		b.group()
		var ids := []
		var o := Vector3.ZERO
		for i in p.size():
			ids.append(b.add(p[i], uv[i] if not uv.is_empty() else Vector2.ZERO, Vector2(size.x, size.y)))
			o += (p[i] as Vector3) - T.origin
		b.tri(ids[0], ids[1], ids[2], o)
		if p.size() == 4:
			b.tri(ids[0], ids[2], ids[3], o)
	var S := [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]
	for k in 3:
		for s: float in [-1.0, 1.0]:
			if k == 2 and s < 0.0 and not back:
				continue
			var p := []
			var uv := []
			for q: Array in S:
				var d := Vector3.ZERO
				d[k] = s
				d[(k + 1) % 3] = q[0]
				d[(k + 2) % 3] = q[1]
				p.append(P.call(d, k))
				uv.append(Vector2(d.x, d.y))
			quad.call(p, uv)
	for k in 3:      # the edges along axis k
		for q: Array in S:
			var p := []
			var behind := false
			for e: Array in [[-1.0, 1], [1.0, 1], [1.0, 2], [-1.0, 2]]:
				var d := Vector3.ZERO
				d[k] = e[0]
				d[(k + 1) % 3] = q[0]
				d[(k + 2) % 3] = q[1]
				behind = behind or (k != 2 and d.z < 0.0)
				p.append(P.call(d, (k + int(e[1])) % 3))
			if back or not behind:
				quad.call(p)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in ([-1.0, 1.0] if back else [1.0]):
				var d := Vector3(sx, sy, sz)
				quad.call([P.call(d, 0), P.call(d, 1), P.call(d, 2)])


# A plain little cube.
static func cube(b, T: Transform3D, size: float) -> void:
	for k in 3:
		for s: float in [-1.0, 1.0]:
			b.group()
			var ids := []
			for q: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var d := Vector3.ZERO
				d[k] = s
				d[(k + 1) % 3] = q[0]
				d[(k + 2) % 3] = q[1]
				ids.append(b.add(T * (d * size * 0.5)))
			var o := Vector3.ZERO
			o[k] = s
			b.tri(ids[0], ids[1], ids[2], T.basis * o)
			b.tri(ids[0], ids[2], ids[3], T.basis * o)


# A cut stone, pointed, flat sided (along local z).
static func crystal(b, T: Transform3D, len: float, r: float, sides := 6) -> void:
	lathe(b, T, [[r * 0.8, -len * 0.1], [r, len * 0.15], [r * 0.86, len * 0.62], [0.0, len]], sides, true)


# A frame at point p looking out along n, its y as near `up` as it goes.
static func frame(p: Vector3, n: Vector3, up := Vector3.UP) -> Transform3D:
	n = n.normalized()
	var x := up.cross(n).normalized()
	return Transform3D(Basis(x, n.cross(x), n), p)


# ---------------------------------------------------------------- soft shapes: signed distances

static func ell(q: Vector3, c: Vector3, r: Vector3) -> float:
	var d := (q - c) / r
	var k0 := d.length()
	return k0 * (k0 - 1.0) / maxf((d / r).length(), 1e-6)


static func cap(p: Vector3, a: Vector3, c: Vector3, ra: float, rc: float) -> float:
	var ac := c - a
	var h := clampf((p - a).dot(ac) / ac.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ac * h) - lerpf(ra, rc, h)


static func smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


# How far from c along dir the surface of sd is.
static func cast(c: Vector3, dir: Vector3, sd: Callable, far: float) -> float:
	var t := 0.0
	var step := far / 24.0
	while t < far:
		if float(sd.call(c + dir * (t + step))) > 0.0:
			var lo := t
			var hi := t + step
			for i in 10:
				var m := (lo + hi) * 0.5
				if float(sd.call(c + dir * m)) > 0.0:
					hi = m
				else:
					lo = m
			return (lo + hi) * 0.5
		t += step
	return far
