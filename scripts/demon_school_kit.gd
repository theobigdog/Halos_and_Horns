# The shapes the demon school's dressing is made of (demon_school.gd and its _room / _out files put them
# together). Every vertex is written with its own normal and UV, so nothing needs SurfaceTool.generate_normals or
# smoothing groups, and nothing goes through P.into() (which drops UV). Every shape is closed: tubes and lathes
# get their ends, prisms their faces and sides (Ted, Dec 6, note 28: "objects whose ends aren't drawn").
# Colours are as seen (the dressing's shader turns them linear); alpha is for the shader (what kind of thing).
extends RefCounted


static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


# While set, every vertex's UV is uv_fn.call(position, uv) instead: how the room marks what its shader moves (a clock
# hand's pivot, how far along a worm a vertex is). Set it, draw, and clear it again (Callable()).
static var uv_fn := Callable()


static func _v(st: SurfaceTool, p: Vector3, n: Vector3, col: Color, uv: Vector2) -> void:
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(uv_fn.call(p, uv) if uv_fn.is_valid() else uv)
	st.add_vertex(p)


# A triangle facing `out` (Godot's front face winds clockwise seen from the front), flat-shaded.
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	var n := out.normalized()
	if (b - a).cross(c - a).dot(n) > 0.0:
		_v(st, a, n, col, ua)
		_v(st, c, n, col, uc)
		_v(st, b, n, col, ub)
	else:
		_v(st, a, n, col, ua)
		_v(st, b, n, col, ub)
		_v(st, c, n, col, uc)


# A smooth triangle: its own normal at each corner (wound by their average).
static func tri_n(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, cb := Color(-1, 0, 0), cc := Color(-1, 0, 0)) -> void:
	if cb.r < 0.0:
		cb = col
	if cc.r < 0.0:
		cc = col
	var out := na + nb + nc
	if out.length() < 0.0001:
		out = (b - a).cross(c - a) * -1.0
	if (b - a).cross(c - a).dot(out) > 0.0:
		_v(st, a, na, col, ua)
		_v(st, c, nc, cc, uc)
		_v(st, b, nb, cb, ub)
	else:
		_v(st, a, na, col, ua)
		_v(st, b, nb, cb, ub)
		_v(st, c, nc, cc, uc)


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color, ua := Vector2(0, 0), ub := Vector2(1, 0), uc := Vector2(1, 1), ud := Vector2(0, 1)) -> void:
	tri(st, a, b, c, out, col, ua, ub, uc)
	tri(st, a, c, d, out, col, ua, uc, ud)


# A box: xf places its middle and turns it, s is its full size. UV on each face is in metres (times uvs).
static func box(st: SurfaceTool, xf: Transform3D, s: Vector3, col: Color, uvs := 1.0, skip := -1) -> void:
	var h := s * 0.5
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			var face := i * 2 + (0 if sg < 0.0 else 1)
			if face == skip:
				continue
			var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
			var n: Vector3 = ax[i] * sg
			var a1: Vector3 = ax[(i + 1) % 3]
			var a2: Vector3 = ax[(i + 2) % 3]
			var e1: float = h[(i + 1) % 3]
			var e2: float = h[(i + 2) % 3]
			var fc: Vector3 = n * h[i]
			var pts := [fc - a1 * e1 - a2 * e2, fc + a1 * e1 - a2 * e2, fc + a1 * e1 + a2 * e2, fc - a1 * e1 + a2 * e2]
			var uvs4 := [Vector2(-e1, -e2) * uvs, Vector2(e1, -e2) * uvs, Vector2(e1, e2) * uvs, Vector2(-e1, e2) * uvs]
			var wn := (xf.basis * n).normalized()
			quad(st, xf * pts[0], xf * pts[1], xf * pts[2], xf * pts[3], wn, col, uvs4[0], uvs4[1], uvs4[2], uvs4[3])


# A box between two corners (no turn).
static func ab(st: SurfaceTool, p0: Vector3, p1: Vector3, col: Color, uvs := 1.0) -> void:
	box(st, Transform3D(Basis(), (p0 + p1) * 0.5), (p1 - p0).abs(), col, uvs)


# A box with its edges bevelled by r (a slab of wood, a sign board): 18 faces + 8 corner triangles.
static func bevel_box(st: SurfaceTool, xf: Transform3D, s: Vector3, r: float, col: Color, uvs := 1.0) -> void:
	var h := s * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.9)
	var inner := h - Vector3.ONE * r
	# the 6 faces, shrunk
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
			var n: Vector3 = ax[i] * sg
			var a1: Vector3 = ax[(i + 1) % 3]
			var a2: Vector3 = ax[(i + 2) % 3]
			var e1: float = inner[(i + 1) % 3]
			var e2: float = inner[(i + 2) % 3]
			var fc: Vector3 = n * h[i]
			var wn := (xf.basis * n).normalized()
			quad(st, xf * (fc - a1 * e1 - a2 * e2), xf * (fc + a1 * e1 - a2 * e2), xf * (fc + a1 * e1 + a2 * e2), xf * (fc - a1 * e1 + a2 * e2), wn, col,
					Vector2(-e1, -e2) * uvs, Vector2(e1, -e2) * uvs, Vector2(e1, e2) * uvs, Vector2(-e1, e2) * uvs)
	# the 12 edge strips
	for i in 3:
		var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
		var along: Vector3 = ax[i]
		var p: Vector3 = ax[(i + 1) % 3]
		var q: Vector3 = ax[(i + 2) % 3]
		var ea: float = inner[i]
		for sp: float in [-1.0, 1.0]:
			for sq: float in [-1.0, 1.0]:
				var c0: Vector3 = p * sp * h[(i + 1) % 3] + q * sq * inner[(i + 2) % 3]
				var c1: Vector3 = p * sp * inner[(i + 1) % 3] + q * sq * h[(i + 2) % 3]
				var n := (p * sp + q * sq).normalized()
				var wn := (xf.basis * n).normalized()
				quad(st, xf * (c0 - along * ea), xf * (c0 + along * ea), xf * (c1 + along * ea), xf * (c1 - along * ea), wn, col,
						Vector2(-ea, 0) * uvs, Vector2(ea, 0) * uvs, Vector2(ea, r) * uvs, Vector2(-ea, r) * uvs)
	# the 8 corners
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var a := Vector3(sx * h.x, sy * inner.y, sz * inner.z)
				var b := Vector3(sx * inner.x, sy * h.y, sz * inner.z)
				var c := Vector3(sx * inner.x, sy * inner.y, sz * h.z)
				tri(st, xf * a, xf * b, xf * c, xf.basis * Vector3(sx, sy, sz), col)


# A round rod along pts (radius r, or one radius a point), smooth sides, both ends closed. caps: true (both ends),
# false (neither: both are buried in something), or 1 (the first end only) / 2 (the last only).
static func tube(st: SurfaceTool, pts: Array, r, col: Color, sides := 8, caps = true) -> void:
	var n := pts.size()
	if n < 2:
		return
	var radii: Array = []
	for i in n:
		radii.append(float(r[mini(i, r.size() - 1)]) if r is Array else float(r))   # (a short list: its last radius on to the end)
	var rings := []
	var norms := []
	var side := Vector3.RIGHT
	var first: Vector3 = (pts[1] - pts[0]).normalized()
	if absf(first.dot(side)) > 0.9:
		side = Vector3.UP
	var dist := 0.0
	var dists := [0.0]
	# a ring (its last point on its first): both ends take the seam's mean direction and the last ring IS the
	# first, or the two rings at the seam stood apart, slanted, and left a slit with faces crossed in it
	var loop: bool = n > 3 and (pts[0] as Vector3).distance_to(pts[n - 1]) < 0.00001
	var seam: Vector3 = ((pts[1] - pts[0]).normalized() + (pts[n - 1] - pts[n - 2]).normalized()).normalized() if loop else Vector3.ZERO
	for i in n:
		var t: Vector3
		if loop and (i == 0 or i == n - 1):
			t = seam
		elif i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[i] - pts[i - 1]).normalized()
		else:
			t = ((pts[i + 1] - pts[i]).normalized() + (pts[i] - pts[i - 1]).normalized()).normalized()
		if i > 0:
			dist += (pts[i] as Vector3).distance_to(pts[i - 1])
			dists.append(dist)
		side = (side - t * side.dot(t))
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT)
		side = side.normalized()
		var up := t.cross(side)
		var ring := []
		var nr := []
		for j in sides:
			var a := TAU * j / sides
			var d := side * cos(a) + up * sin(a)
			ring.append(pts[i] + d * float(radii[i]))
			nr.append(d)
		rings.append(ring)
		norms.append(nr)
	if loop:
		rings[n - 1] = rings[0]
		norms[n - 1] = norms[0]
	for i in n - 1:
		for j in sides:
			var j1 := (j + 1) % sides
			var u0 := float(j) / sides
			var u1 := float(j + 1) / sides
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var c: Vector3 = rings[i + 1][j1]
			var d: Vector3 = rings[i][j1]
			var y0: float = dists[i]
			var y1: float = dists[i + 1]
			tri_n(st, a, b, c, norms[i][j], norms[i + 1][j], norms[i + 1][j1], col, Vector2(u0, y0), Vector2(u0, y1), Vector2(u1, y1))
			tri_n(st, a, c, d, norms[i][j], norms[i + 1][j1], norms[i][j1], col, Vector2(u0, y0), Vector2(u1, y1), Vector2(u1, y0))
	var ends := [0, n - 1] if (caps is bool and caps) else ([0] if (caps is int and caps == 1) else ([n - 1] if (caps is int and caps == 2) else []))
	if not ends.is_empty():
		for e in ends:
			if float(radii[e]) < 0.0005:
				continue
			var t: Vector3 = ((pts[1] - pts[0]) if e == 0 else (pts[n - 1] - pts[n - 2])).normalized() * (-1.0 if e == 0 else 1.0)
			var ring: Array = rings[e]
			for j in sides:
				tri(st, pts[e], ring[j], ring[(j + 1) % sides], t, col, Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5))


# Turned round the y axis of xf: prof = [Vector2(radius, y), ...] traced bottom to top (a radius of 0 at an end
# closes it there; otherwise that end gets a flat lid, unless `lids` is off). Smooth round, crisp along the profile.
static func lathe(st: SurfaceTool, prof: Array, xf: Transform3D, n: int, col: Color, cols := [], lids := true) -> void:
	for i in prof.size() - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		var c: Color = cols[i] if i < cols.size() else col
		var dr := p1.x - p0.x
		var dy := p1.y - p0.y
		var sn := Vector2(dy, -dr).normalized()   # (outward, up)
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var v00 := xf * (d0 * p0.x + Vector3.UP * p0.y)
			var v01 := xf * (d1 * p0.x + Vector3.UP * p0.y)
			var v10 := xf * (d0 * p1.x + Vector3.UP * p1.y)
			var v11 := xf * (d1 * p1.x + Vector3.UP * p1.y)
			var n0 := (xf.basis * (d0 * sn.x + Vector3.UP * sn.y)).normalized()
			var n1 := (xf.basis * (d1 * sn.x + Vector3.UP * sn.y)).normalized()
			var u0 := float(j) / n
			var u1 := float(j + 1) / n
			# (Dec 9, Ted: "doesn't render on top": these two tests were swapped, so a segment closing to the axis,
			# a bell's or a bottle's top, a cone's point, a bowl's bottom, drew only its degenerate half: a hole)
			if p1.x > 0.0001:
				tri_n(st, v00, v10, v11, n0, n0, n1, c, Vector2(u0, p0.y), Vector2(u0, p1.y), Vector2(u1, p1.y))
			if p0.x > 0.0001:
				tri_n(st, v00, v11, v01, n0, n1, n1, c, Vector2(u0, p0.y), Vector2(u1, p1.y), Vector2(u1, p0.y))
	# lids where an end is open
	for e in ([0, prof.size() - 1] if lids else []):
		var p: Vector2 = prof[e]
		if p.x <= 0.0001:
			continue
		var up := (xf.basis * (Vector3.DOWN if e == 0 else Vector3.UP)).normalized()
		var c: Color = (cols[0] if e == 0 and cols.size() > 0 else (cols[cols.size() - 1] if cols.size() > 0 else col))
		var mid := xf * (Vector3.UP * p.y)
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			tri(st, mid, xf * (Vector3(cos(a0), 0, sin(a0)) * p.x + Vector3.UP * p.y), xf * (Vector3(cos(a1), 0, sin(a1)) * p.x + Vector3.UP * p.y), up, c,
					Vector2(0.5, 0.5), Vector2(0.5 + cos(a0) * 0.5, 0.5 + sin(a0) * 0.5), Vector2(0.5 + cos(a1) * 0.5, 0.5 + sin(a1) * 0.5))


# A closed cylinder of radius r from y0 to y1 in xf's space.
static func cyl(st: SurfaceTool, xf: Transform3D, r: float, y0: float, y1: float, n: int, col: Color) -> void:
	lathe(st, [Vector2(r, y0), Vector2(r, y1)], xf, n, col)


# An egg / ball round xf's origin, radii r, smooth. bump: a callable(dir) -> scale, or null. tint: a
# callable(dir) -> Color for a colour of its own at each corner (an apple's bite, its rot), or null.
# With a bump the normals are worked out from the bumped surface itself (neighbouring points), so it shades as shaped.
static func ball(st: SurfaceTool, xf: Transform3D, r: Vector3, col: Color, lat := 6, lon := 10, bump: Callable = Callable(), tint: Callable = Callable()) -> void:
	var at := func(t: float, a: float) -> Vector3:
		var d := Vector3(cos(a) * sin(t), -cos(t), sin(a) * sin(t))
		var k := 1.0
		if bump.is_valid():
			k = bump.call(d)
		return Vector3(d.x * r.x, d.y * r.y, d.z * r.z) * k
	var pt := func(i: int, j: int) -> Array:
		var t := PI * i / lat
		var a := TAU * j / lon
		var d := Vector3(cos(a) * sin(t), -cos(t), sin(a) * sin(t))
		var p: Vector3 = at.call(t, a)
		var nn := Vector3(d.x / r.x, d.y / r.y, d.z / r.z).normalized()
		if bump.is_valid() and i > 0 and i < lat:
			var e := 0.25
			var g: Vector3 = (at.call(t + PI / lat * e, a) - at.call(t - PI / lat * e, a)).cross(at.call(t, a + TAU / lon * e) - at.call(t, a - TAU / lon * e))
			if g.length() > 1e-9:
				nn = g.normalized() * signf(g.dot(nn))
		var c := col
		if tint.is_valid():
			c = tint.call(d)
		return [xf * p, (xf.basis * nn).normalized(), Vector2(float(j) / lon, float(i) / lat), c]
	for i in lat:
		for j in lon:
			var a: Array = pt.call(i, j)
			var b: Array = pt.call(i + 1, j)
			var c: Array = pt.call(i + 1, j + 1)
			var d: Array = pt.call(i, j + 1)
			if i > 0:
				tri_n(st, a[0], b[0], d[0], a[1], b[1], d[1], a[3], a[2], b[2], d[2], b[3], d[3])
			if i < lat - 1:
				tri_n(st, b[0], c[0], d[0], b[1], c[1], d[1], b[3], b[2], c[2], d[2], c[3], d[3])


# A flat ribbon along pts (each with the normal of the surface it lies on): a stroke of chalk or ink, a thread, a
# strip of tape. w: its width (one, or one a point). UV: u along it in metres, v 0..1 across. Faces the normals.
static func strip(st: SurfaceTool, pts: Array, nrms: Array, w, col: Color) -> void:
	var n := pts.size()
	if n < 2:
		return
	var ls := []
	var rs := []
	var us := [0.0]
	for i in n:
		var t: Vector3
		if i == 0:
			t = pts[1] - pts[0]
		elif i == n - 1:
			t = pts[i] - pts[i - 1]
		else:
			t = (pts[i + 1] - pts[i]).normalized() + (pts[i] - pts[i - 1]).normalized()
		var nn: Vector3 = (nrms[i] as Vector3).normalized()
		var side := t.cross(nn).normalized()
		var hw := float(w[i] if w is Array else w) * 0.5
		ls.append(pts[i] + side * hw)
		rs.append(pts[i] - side * hw)
		if i > 0:
			us.append(float(us[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	for i in n - 1:
		var n0: Vector3 = nrms[i]
		var n1: Vector3 = nrms[i + 1]
		tri_n(st, ls[i], rs[i], rs[i + 1], n0, n0, n1, col, Vector2(us[i], 0), Vector2(us[i], 1), Vector2(us[i + 1], 1))
		tri_n(st, ls[i], rs[i + 1], ls[i + 1], n0, n1, n1, col, Vector2(us[i], 0), Vector2(us[i + 1], 1), Vector2(us[i + 1], 0))


# A flat shape (outline in xf's x/y, counter-clockwise or not) pushed `depth` along xf's z, both faces and sides.
# UV on the faces is the outline's own x/y (times uvs).
static func prism(st: SurfaceTool, pts: PackedVector2Array, depth: float, xf: Transform3D, col: Color, side_col := Color(-1, 0, 0), uvs := 1.0) -> void:
	if side_col.r < 0.0:
		side_col = col
	var idx := Geometry2D.triangulate_polygon(pts)
	if idx.is_empty():
		pts.reverse()
		idx = Geometry2D.triangulate_polygon(pts)
	var hz := depth * 0.5
	var fz := (xf.basis * Vector3.BACK).normalized()
	for k in range(0, idx.size(), 3):
		var a := pts[idx[k]]
		var b := pts[idx[k + 1]]
		var c := pts[idx[k + 2]]
		tri(st, xf * Vector3(a.x, a.y, hz), xf * Vector3(b.x, b.y, hz), xf * Vector3(c.x, c.y, hz), fz, col, a * uvs, b * uvs, c * uvs)
		tri(st, xf * Vector3(a.x, a.y, -hz), xf * Vector3(b.x, b.y, -hz), xf * Vector3(c.x, c.y, -hz), -fz, col, a * uvs, b * uvs, c * uvs)
	var n := pts.size()
	var cen := Vector2.ZERO
	for p in pts:
		cen += p
	cen /= n
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var e := b - a
		var out2 := Vector2(e.y, -e.x)
		if out2.dot((a + b) * 0.5 - cen) < 0.0:
			out2 = -out2
		# (a side of a concave outline can face toward the middle: test against the polygon itself)
		var mid := (a + b) * 0.5 + out2.normalized() * 0.0005
		if Geometry2D.is_point_in_polygon(mid, pts):
			out2 = -out2
		var on := (xf.basis * Vector3(out2.x, out2.y, 0)).normalized()
		quad(st, xf * Vector3(a.x, a.y, -hz), xf * Vector3(b.x, b.y, -hz), xf * Vector3(b.x, b.y, hz), xf * Vector3(a.x, a.y, hz), on, side_col,
				Vector2(0, 0), Vector2(e.length(), 0), Vector2(e.length(), depth), Vector2(0, depth))


# A flat card in xf's x/y plane facing xf's +z, w x h, UV (u0, v0) at the top left to (u1, v1) at the bottom right.
static func card(st: SurfaceTool, xf: Transform3D, w: float, h: float, col: Color, uv0 := Vector2(0, 0), uv1 := Vector2(1, 1), two_sided := false) -> void:
	var a := xf * Vector3(-w * 0.5, h * 0.5, 0)
	var b := xf * Vector3(w * 0.5, h * 0.5, 0)
	var c := xf * Vector3(w * 0.5, -h * 0.5, 0)
	var d := xf * Vector3(-w * 0.5, -h * 0.5, 0)
	var n := (xf.basis * Vector3.BACK).normalized()
	quad(st, a, b, c, d, n, col, uv0, Vector2(uv1.x, uv0.y), uv1, Vector2(uv0.x, uv1.y))
	if two_sided:
		quad(st, a, b, c, d, -n, col, uv0, Vector2(uv1.x, uv0.y), uv1, Vector2(uv0.x, uv1.y))


# A transform whose z (the card's face) points along n, its y as near up as it can.
static func facing(at: Vector3, n: Vector3, spin := 0.0) -> Transform3D:
	n = n.normalized()
	var up := Vector3.UP if absf(n.y) < 0.95 else Vector3.BACK
	var x := up.cross(n).normalized()
	var y := n.cross(x)
	var bas := Basis(x, y, n)
	if spin != 0.0:
		bas = bas * Basis(Vector3.BACK, spin)
	return Transform3D(bas, at)


# A transform at `at` whose y runs along `dir` (for posts, legs, struts).
static func along(at: Vector3, dir: Vector3) -> Transform3D:
	var y := dir.normalized()
	var x := (Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).cross(y).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


# A bucket of the dressing by name (made on first use).
static func s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = begin()
	return k[m]


# A book's page block (a box): UV.y runs across the leaves (local x) on every face that shows their edges, so
# the page shader's lines lie the way the leaves do.
# edges_only: only the top, foot and fore-edge (the block is shut between a book's covers, its back in the spine).
static func pages(st: SurfaceTool, xf: Transform3D, s: Vector3, col: Color, edges_only := false) -> void:
	var h := s * 0.5
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			if edges_only and (i == 0 or (i == 2 and sg > 0.0)):
				continue
			var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
			var n: Vector3 = ax[i] * sg
			var a1: Vector3 = ax[(i + 1) % 3]
			var a2: Vector3 = ax[(i + 2) % 3]
			var e1: float = h[(i + 1) % 3]
			var e2: float = h[(i + 2) % 3]
			var fc: Vector3 = n * h[i]
			var pts := [fc - a1 * e1 - a2 * e2, fc + a1 * e1 - a2 * e2, fc + a1 * e1 + a2 * e2, fc - a1 * e1 + a2 * e2]
			var uvs := []
			for p: Vector3 in pts:
				if i == 0:
					uvs.append(Vector2(p.z, p.y))
				else:
					uvs.append(Vector2(p.y if i == 2 else p.z, p.x))
			quad(st, xf * pts[0], xf * pts[1], xf * pts[2], xf * pts[3], (xf.basis * n).normalized(), col, uvs[0], uvs[1], uvs[2], uvs[3])


# A flat round disc facing xf's +z, radius r, n sides; its UV a circle of radius uvr round uvc (a picture's round
# middle: a clock face).
static func disc(st: SurfaceTool, xf: Transform3D, r: float, n: int, col: Color, uvc := Vector2(0.5, 0.5), uvr := 0.5) -> void:
	var nn := (xf.basis * Vector3.BACK).normalized()
	for j in n:
		var a0 := TAU * j / n
		var a1 := TAU * (j + 1) / n
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		tri(st, xf * Vector3.ZERO, xf * Vector3(d0.x * r, d0.y * r, 0), xf * Vector3(d1.x * r, d1.y * r, 0), nn, col,
				uvc, uvc + Vector2(d0.x, -d0.y) * uvr, uvc + Vector2(d1.x, -d1.y) * uvr)


# A flat outline (pts in xf's x/y) as a single face toward xf's +z (a decal: scorch, a stain, a chalk mark).
static func flat(st: SurfaceTool, xf: Transform3D, pts: PackedVector2Array, col: Color, two_sided := false) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	var nn := (xf.basis * Vector3.BACK).normalized()
	for k in range(0, idx.size(), 3):
		var a := pts[idx[k]]
		var b := pts[idx[k + 1]]
		var c := pts[idx[k + 2]]
		tri(st, xf * Vector3(a.x, a.y, 0), xf * Vector3(b.x, b.y, 0), xf * Vector3(c.x, c.y, 0), nn, col, a, b, c)
		if two_sided:
			tri(st, xf * Vector3(a.x, a.y, 0), xf * Vector3(b.x, b.y, 0), xf * Vector3(c.x, c.y, 0), -nn, col, a, b, c)


# A ragged round outline (a burn, a stain): radius r, n points, its own RandomNumberGenerator.
static func blob(rng: RandomNumberGenerator, r: Vector2, n := 12, rough := 0.3) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for j in n:
		var a := TAU * j / n
		var k := 1.0 + rng.randf_range(-rough, rough)
		pts.append(Vector2(cos(a) * r.x, sin(a) * r.y) * k)
	return pts
