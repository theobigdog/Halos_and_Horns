# The shapes marble_garden.gd is made of (Dec 23 2026): moldings run along a line or round a square pier, raised frames with
# scooped corners, ridged golden bars and feathers (chiseled: every bar has a sharp ridge, so four facets do the work of a round
# one), spirals. All of them write into the buckets of playground.gd's Kit. Colors as seen.
extends RefCounted

const FT = preload("res://scripts/fountains.gd")


# One triangle facing `out`, left out when it has no area (the tip of a feather).
static func tri(k, st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).length_squared() > 1e-13:
		k.tri(st, a, b, c, col, out)


static func quad(k, st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	tri(k, st, a, b, c, col, out)
	tri(k, st, a, c, d, col, out)


# A molding along x from x0 to x1: prof = [[z, y, crisp?, color?], ...] from the bottom of the front up and over (the outside on its
# left as you go). A crisp point starts a new edge. ends: close both ends with the profile's own outline.
static func run(k, st: SurfaceTool, prof: Array, x0: float, x1: float, col: Color, ends := true) -> void:
	k.grp(st)
	for i in prof.size() - 1:
		var p: Array = prof[i]
		var q: Array = prof[i + 1]
		if p.size() > 3 and p[3] != null:
			col = p[3]
		if i > 0 and p.size() > 2 and p[2]:
			k.grp(st)
		var out := Vector3(0, -(float(q[0]) - float(p[0])), float(q[1]) - float(p[1]))
		quad(k, st, Vector3(x0, p[1], p[0]), Vector3(x1, p[1], p[0]), Vector3(x1, q[1], q[0]), Vector3(x0, q[1], q[0]), col, out)
	if ends:
		var line := PackedVector2Array()
		for p: Array in prof:
			line.append(Vector2(p[0], p[1]))
		var idx := Geometry2D.triangulate_polygon(line)
		for sx: float in [x0, x1]:
			k.grp(st)
			for t in range(0, idx.size(), 3):
				tri(k, st, Vector3(sx, line[idx[t]].y, line[idx[t]].x), Vector3(sx, line[idx[t + 1]].y, line[idx[t + 1]].x), Vector3(sx, line[idx[t + 2]].y, line[idx[t + 2]].x),
						col, Vector3(signf(sx - (x0 + x1) * 0.5), 0, 0))


# The same round a square pier at `at`: prof = [[half width, y, crisp?, color?], ...] going up.
static func square(k, st: SurfaceTool, prof: Array, col: Color, at := Vector3.ZERO) -> void:
	for f in 4:
		var bas := Basis(Vector3.UP, f * PI * 0.5)
		var c := col
		k.grp(st)
		for i in prof.size() - 1:
			var p: Array = prof[i]
			var q: Array = prof[i + 1]
			if p.size() > 3 and p[3] != null:
				c = p[3]
			if i > 0 and p.size() > 2 and p[2]:
				k.grp(st)
			var a: float = p[0]
			var b: float = q[0]
			var out := bas * Vector3(0, -(b - a), float(q[1]) - float(p[1]))
			quad(k, st, at + bas * Vector3(-a, p[1], a), at + bas * Vector3(a, p[1], a), at + bas * Vector3(b, q[1], b), at + bas * Vector3(-b, q[1], b), c, out)


# A rectangle's outline (counter-clockwise), its corners scooped by r in `n` steps (r = 0: plain corners).
static func rect(c: Vector2, half: Vector2, r := 0.0, n := 4) -> Array:
	var out := []
	for i in 4:
		var s: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][i]
		var p := c + s * half
		if r <= 0.0:
			out.append(p)
			continue
		var a0 := PI * 0.5 * (i + 1)   # the scoop runs clockwise round the corner's own point
		for j in n + 1:
			var a := a0 - PI * 0.5 * j / n
			out.append(p + Vector2(cos(a), sin(a)) * r)
	return out


# An outline drawn in by d all round (d < 0: out).
static func inset(poly: Array, d: float) -> Array:
	var out := []
	var m := poly.size()
	for i in m:
		var p: Vector2 = poly[i]
		var e0 := (p - (poly[(i - 1 + m) % m] as Vector2)).normalized()
		var e1 := ((poly[(i + 1) % m] as Vector2) - p).normalized()
		var n0 := Vector2(e0.y, -e0.x)
		var n1 := Vector2(e1.y, -e1.x)
		out.append(p - (n0 + n1) / maxf(1.0 + n0.dot(n1), 0.35) * d)
	return out


# A raised frame on a face: rings = [[drawn in by, height over the face], ...] from the outside in. xf: x and y along the face, z out of it.
static func frame(k, st: SurfaceTool, xf: Transform3D, poly: Array, rings: Array, col: Color) -> void:
	var m := poly.size()
	var lines := []
	for r: Array in rings:
		lines.append(inset(poly, r[0]))
	for i in rings.size() - 1:
		var dh: float = float(rings[i + 1][1]) - float(rings[i][1])
		var di: float = float(rings[i + 1][0]) - float(rings[i][0])
		for j in m:
			var j1 := (j + 1) % m
			var e := ((poly[j1] as Vector2) - (poly[j] as Vector2)).normalized()
			var out := xf.basis * Vector3(e.y * dh, -e.x * dh, di)
			k.grp(st)
			var a: Vector2 = lines[i][j]
			var b: Vector2 = lines[i][j1]
			var c: Vector2 = lines[i + 1][j1]
			var d: Vector2 = lines[i + 1][j]
			quad(k, st, xf * Vector3(a.x, a.y, rings[i][1]), xf * Vector3(b.x, b.y, rings[i][1]), xf * Vector3(c.x, c.y, rings[i + 1][1]), xf * Vector3(d.x, d.y, rings[i + 1][1]), col, out)


# A thin golden line let into a face along an outline: two facets, w wide.
static func inlay(k, st: SurfaceTool, xf: Transform3D, poly: Array, w: float, col: Color, h := 0.007) -> void:
	frame(k, st, xf, poly, [[0.0, -0.004], [w * 0.5, h], [w, -0.004]], col)


# A ridged bar, leaf or feather along `path` (Vector2s in xf's plane): w its width at each point, h how high its ridge stands. `both`: a
# bar in the open, the same behind (h is then half its thickness); else a relief whose edges sink into the face. `lift` raises it.
static func ridge(k, st: SurfaceTool, xf: Transform3D, path: Array, w: Array, h: Array, col: Color, both := false, lift := 0.0, closed := false) -> void:
	var m := path.size()
	var L := []
	var R := []
	for i in m:
		var a: Vector2 = path[(i - 1 + m) % m] if closed else path[maxi(i - 1, 0)]
		var b: Vector2 = path[(i + 1) % m] if closed else path[mini(i + 1, m - 1)]
		var t := (b - a).normalized()
		var n := Vector2(-t.y, t.x) * float(w[i]) * 0.5
		L.append((path[i] as Vector2) + n)
		R.append((path[i] as Vector2) - n)
	var foot := lift if both else -0.004
	for back in ([1.0, -1.0] if both else [1.0]):
		for side in [L, R]:
			k.grp(st)
			for i in (m if closed else m - 1):
				var j := (i + 1) % m
				var p0: Vector2 = path[i]
				var p1: Vector2 = path[j]
				var e0: Vector2 = side[i]
				var e1: Vector2 = side[j]
				var hm := (float(h[i]) + float(h[j])) * 0.5 + (0.0 if both else 0.004)
				var wm := (float(w[i]) + float(w[j])) * 0.25
				var off := ((e0 + e1) - (p0 + p1)).normalized()
				var out := xf.basis * Vector3(off.x * hm, off.y * hm, back * maxf(wm, 0.0005))
				quad(k, st, xf * Vector3(e0.x, e0.y, foot), xf * Vector3(e1.x, e1.y, foot), xf * Vector3(p1.x, p1.y, lift + back * float(h[j])), xf * Vector3(p0.x, p0.y, lift + back * float(h[i])), col, out)
	if not closed:
		for e: Array in [[0, 1], [m - 1, m - 2]]:
			var i: int = e[0]
			if float(w[i]) < 0.004:
				continue
			var p: Vector2 = path[i]
			var d := p - (path[e[1]] as Vector2)
			var out := xf.basis * Vector3(d.x, d.y, 0)
			k.grp(st)
			tri(k, st, xf * Vector3(L[i].x, L[i].y, foot), xf * Vector3(R[i].x, R[i].y, foot), xf * Vector3(p.x, p.y, lift + float(h[i])), col, out)
			if both:
				tri(k, st, xf * Vector3(L[i].x, L[i].y, foot), xf * Vector3(R[i].x, R[i].y, foot), xf * Vector3(p.x, p.y, lift - float(h[i])), col, out)


# A bar of one width: ridge() with the numbers filled in; taper: its width at the far end, as a share.
static func bar(k, st: SurfaceTool, xf: Transform3D, path: Array, w: float, h: float, col: Color, both := false, taper := 1.0, closed := false) -> void:
	var ws := []
	var hs := []
	for i in path.size():
		var t := lerpf(1.0, taper, float(i) / maxi(path.size() - 1, 1))
		ws.append(w * t)
		hs.append(h * t)
	ridge(k, st, xf, path, ws, hs, col, both, 0.0, closed)


# A leaf or feather from `at`, setting out along `ang` (radians) and turning by `bend` on its way, `long` metres, `wide` at its broadest.
# feather: broad nearly to its rounded tip, its edge stepped by the barbs; else a pointed leaf.
static func leaf(k, st: SurfaceTool, xf: Transform3D, at: Vector2, ang: float, long: float, wide: float, h: float, bend: float, col: Color, both := false, feather := true, segs := 5, lift := 0.0) -> void:
	var path := [at]
	var ws := []
	var hs := []
	var p := at
	for i in segs + 1:
		var t := float(i) / segs
		if i > 0:
			var a := ang + bend * (t - 0.5 / segs)
			p += Vector2(cos(a), sin(a)) * long / segs
			path.append(p)
		var s: float
		if feather:
			s = (0.3 + 0.7 * smoothstep(0.0, 0.45, t)) * sqrt(maxf(1.0 - pow(maxf(t - 0.72, 0.0) / 0.28, 2.0), 0.0)) * (1.0 if i % 2 == 0 else 0.86)
		else:
			s = sin(PI * pow(lerpf(0.08, 1.0, t), 0.75))
		if i == segs:
			s = 0.0
		ws.append(wide * s)
		hs.append(h * lerpf(1.0, 0.35, t))
	hs[segs] = 0.002
	ridge(k, st, xf, path, ws, hs, col, both, lift)


# Points on a spiral round c, from radius r0 at angle a0, turning by `turn` radians (its sign says which way) down to r1.
static func spiral(c: Vector2, r0: float, r1: float, a0: float, turn: float, n: int, ease := 1.0) -> Array:
	var out := []
	for i in n + 1:
		var t := float(i) / n
		var a := a0 + turn * t
		out.append(c + Vector2(cos(a), sin(a)) * lerpf(r0, r1, pow(t, ease)))
	return out


# A little ball in the plane of xf (a scroll's end, a stud).
static func ball(k, st: SurfaceTool, xf: Transform3D, at: Vector2, r: float, rz: float, col: Color, lift := 0.0, lat := 4, lon := 7) -> void:
	FT._blob(k, st, xf, Vector3(at.x, at.y, lift), Vector3(r, r, rz), col, lat, lon)
