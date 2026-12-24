# The shapes the cascade is built from (cascade.gd): moldings run along a path with beveled joints and shaded hollows, scrolls, blossoms.
# `k` is playground.gd's Kit, which gathers the triangles by material.
extends RefCounted

const FT = preload("res://scripts/fountains.gd")


# One triangle with a color per corner, facing `out`.
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
	var flip := (b - a).cross(c - a).dot(out) > 0.0
	for v: Array in ([[a, ca], [c, cc], [b, cb]] if flip else [[a, ca], [b, cb], [c, cc]]):
		st.set_color(v[1])
		st.set_uv(Vector2.ZERO)
		st.add_vertex(v[0])


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color, out: Vector3) -> void:
	tri(st, a, b, c, ca, cb, cc, out)
	tri(st, a, c, d, ca, cc, cd, out)


static func dim(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


# A molding: the outline prof = [[side, up, shade, crisp?], ...], counter-clockwise, run through frames = [[origin, side, up, inset], ...].
# shade darkens a hollow; crisp starts a sharp edge; inset draws the outline in, so two frames 6 mm apart make a beveled end.
static func run(k, st: SurfaceTool, prof: Array, frames: Array, col: Color, closed := true, caps := false) -> void:
	var n := prof.size()
	var edges := n if closed else n - 1
	var nrm := []
	for i in edges:
		var e := Vector2(prof[(i + 1) % n][0], prof[(i + 1) % n][1]) - Vector2(prof[i][0], prof[i][1])
		nrm.append(Vector2(e.y, -e.x).normalized())
	var rings := []
	var flat := []
	for f: Array in frames:
		var ring := []
		var two := PackedVector2Array()
		for i in n:
			var n0: Vector2 = nrm[(i - 1 + n) % n] if closed or i > 0 else nrm[0]
			var n1: Vector2 = nrm[i] if closed or i < n - 1 else nrm[n - 2]
			var p := Vector2(prof[i][0], prof[i][1]) - (n0 + n1).normalized() * float(f[3])
			two.append(p)
			ring.append((f[0] as Vector3) + (f[1] as Vector3) * p.x + (f[2] as Vector3) * p.y)
		rings.append(ring)
		flat.append(two)
	var runs := []   # (stretches of path with one inset, and the bevels between them)
	var from := 0
	for i in range(1, frames.size()):
		var bevel: bool = not is_equal_approx(frames[i][3], frames[i - 1][3])
		if bevel:
			if i - 1 > from:
				runs.append([from, i - 1])
			runs.append([i - 1, i])
			from = i
	if frames.size() - 1 > from:
		runs.append([from, frames.size() - 1])
	for r: Array in runs:
		k.grp(st)
		for i in edges:
			if i > 0 and prof[i].size() > 3 and prof[i][3]:
				k.grp(st)
			var j := (i + 1) % n
			var c0 := dim(col, prof[i][2])
			var c1 := dim(col, prof[j][2])
			var e2: Vector2 = nrm[i]
			for s in range(r[0], r[1]):
				var out: Vector3 = (frames[s][1] + frames[s + 1][1]) * e2.x + (frames[s][2] + frames[s + 1][2]) * e2.y
				quad(st, rings[s][i], rings[s + 1][i], rings[s + 1][j], rings[s][j], c0, c0, c1, c1, out)
	if caps and closed:
		var last := frames.size() - 1
		for e: Array in [[0, (frames[0][0] - frames[1][0])], [last, (frames[last][0] - frames[last - 1][0])]]:
			var idx := Geometry2D.triangulate_polygon(flat[e[0]])
			k.grp(st)
			for t in range(0, idx.size(), 3):
				tri(st, rings[e[0]][idx[t]], rings[e[0]][idx[t + 1]], rings[e[0]][idx[t + 2]], dim(col, prof[idx[t]][2]), dim(col, prof[idx[t + 1]][2]),
						dim(col, prof[idx[t + 2]][2]), e[1])


# Frames of a straight molding along x, from x0 to x1, beveled where it says so.
static func along_x(x0: float, x1: float, ch0 := 0.006, ch1 := 0.006) -> Array:
	var out := []
	if ch0 > 0.0:
		out.append([Vector3(x0, 0, 0), Vector3.BACK, Vector3.UP, ch0])
	out.append([Vector3(x0 + ch0, 0, 0), Vector3.BACK, Vector3.UP, 0.0])
	out.append([Vector3(x1 - ch1, 0, 0), Vector3.BACK, Vector3.UP, 0.0])
	if ch1 > 0.0:
		out.append([Vector3(x1, 0, 0), Vector3.BACK, Vector3.UP, ch1])
	return out


# An S with a curl at both ends, from (0, 0) to (1, 0) between the hearts of its curls: the turning grows toward the ends.
# `lean` > 1 makes the second curl the tighter one.
static func ess(n: int, turn := 10.0, lean := 1.0) -> Array:
	var walk := []
	var worth := [0.0]   # (points are spent where it bends)
	var p := Vector2.ZERO
	var th := 0.0
	for i in 401:
		walk.append(p)
		var s := i / 200.0 - 1.0
		var d := turn * 0.0115 * s * (0.3 + 0.7 * absf(s)) * (lean if s > 0.0 else 1.0)
		th += d
		p += Vector2.from_angle(th) * 0.005
		worth.append(worth[-1] + absf(d) + 0.02)
	var pts := []
	var at := 0
	for i in n + 1:
		while at < 400 and worth[at] < worth[400] * i / n:
			at += 1
		pts.append(walk[at])
	var a: Vector2 = pts[0]
	var d: Vector2 = pts[-1] - a
	var out := []
	for q: Vector2 in pts:
		var r := q - a
		out.append(Vector2(r.dot(d), d.cross(r)) / d.length_squared())
	return out


# A curl: from the outside in, round (0, 0).
static func curl(r0: float, r1: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var f := float(i) / n
		out.append(Vector2.from_angle(lerpf(a0, a1, f)) * lerpf(r0, r1, pow(f, 0.8)))
	return out


# A curl that springs from a drawn stem at its point i, on its left (side 1) or right (-1), and rolls up to a radius of r1.
static func sprig(stem: Array, i: int, side: float, r0: float, r1: float, turns: float, n: int) -> Array:
	var t: Vector2 = (stem[i + 1] - stem[i - 1]).normalized()
	var c: Vector2 = stem[i] + Vector2(-t.y, t.x) * side * r0
	var a0 := (stem[i] - c as Vector2).angle()
	var out := []
	for j in n + 1:
		var f := float(j) / n
		out.append(c + Vector2.from_angle(a0 + side * TAU * turns * f) * lerpf(r0, r1, f))
	return out


# A flat drawing laid on a face as a round gilt line, half sunk in it: o the drawing's origin, u and v its axes on the face.
static func trace(k, st: SurfaceTool, pts: Array, o: Vector3, u: Vector3, v: Vector3, r: float, r_end: float, col: Color, n := 5, both := true) -> void:
	var p3 := []
	var rr := []
	for i in pts.size():
		p3.append(o + u * (pts[i] as Vector2).x + v * (pts[i] as Vector2).y)
		var f := float(i) / (pts.size() - 1)
		rr.append(lerpf(r_end, r, sin(PI * f) if both else 1.0 - f))
	FT._taper(k, st, p3, rr, col, n)


# One petal: a thin closed leaf from `at` along dir, width across, its middle raised by `cup` toward up.
static func petal(k, st: SurfaceTool, at: Vector3, dir: Vector3, up: Vector3, length: float, width: float, cup: float, col: Color, tip: Color) -> void:
	var side := dir.cross(up).normalized() * width * 0.5
	var l := at + dir * length * 0.6 + side + up * cup
	var r := at + dir * length * 0.6 - side + up * cup
	var t := at + dir * length + up * cup * 1.5
	var m := at + dir * length * 0.55 + up * cup * 0.35
	k.grp(st)
	for q: Array in [[at, l, col, tip], [l, t, tip, tip], [t, r, tip, tip], [r, at, tip, col]]:
		tri(st, q[0], q[1], m, q[2], q[3], col, up)
	k.grp(st)
	var b := m - up * maxf(length * 0.12, 0.004)
	for q: Array in [[at, l], [l, t], [t, r], [r, at]]:
		tri(st, q[0], q[1], b, dim(col, 0.8), dim(tip, 0.8), dim(col, 0.75), -up)


# A blossom facing up: rings = [[petals, length, width, how steeply they stand, cup], ...] and a yellow heart.
static func blossom(k, st: SurfaceTool, at: Vector3, up: Vector3, rings: Array, col: Color, tip: Color, heart: Color, heart_r: float, turn := 0.0) -> void:
	up = up.normalized()
	var a := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
	var b := up.cross(a)
	for ri in rings.size():
		var g: Array = rings[ri]
		for i in int(g[0]):
			var an := turn + TAU * (i + 0.5 * ri) / int(g[0])
			var d := (a * cos(an) + b * sin(an)) * cos(float(g[3])) + up * sin(float(g[3]))
			var pu := (up * cos(float(g[3])) - (a * cos(an) + b * sin(an)) * sin(float(g[3])))
			petal(k, st, at + d * heart_r * 0.4 + up * 0.003 * ri, d, pu, g[1], g[2], g[4], dim(col, 0.9), tip)
	k.blob(st, at + up * heart_r * 0.35, Vector3.ONE * heart_r, heart, 2, 6)


# Numbers of our own: the same for everyone.
static func h(i: int) -> float:
	var x := (i * 374761393 + 668265263) & 0xFFFFFFFF
	x = ((x ^ (x >> 13)) * 1274126177) & 0xFFFFFFFF
	return float((x ^ (x >> 16)) & 0xFFFF) / 65535.0
