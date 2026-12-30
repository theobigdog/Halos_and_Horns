# The music store's fine work, second pass (Ted, Dec 6): a kit that gives every vertex its own normal and a UV in
# metres (u along a piece's length, which is the way any wood grain runs), and the shaders that read it: the AI wood
# picture (assets/textures/music_store/wood.png), amp tolex and grille cloth, engraved plates, window glass with its
# painted decals, neon glass. music_store.gd says where things go; this file says how they are made.
#
# Winding: every triangle is turned to face its normal (Godot draws clockwise faces), so callers only say which way
# a face looks. Lathe profiles: a surface faces (-dy, dr) of the way it is traced, so trace an OUTSIDE top to
# bottom and an inside bottom to top.
extends RefCounted

const TEX := "res://assets/textures/music_store/"
const RM = preload("res://scripts/refined_models.gd")

static var _mats := {}


# ---------------------------------------------------------------- the kit

static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
	var nn := n.normalized()
	for e: Array in [[a, ua], [b, ub], [c, uc]]:
		st.set_color(col)
		st.set_normal(nn)
		st.set_uv(e[1])
		st.add_vertex(e[0])


# A triangle with a normal at each corner (smooth surfaces); faces the way the normals agree on.
static func tri_n(st: SurfaceTool, p: Array, n: Array, col: Color, uv: Array) -> void:
	var avg: Vector3 = (n[0] + n[1] + n[2])
	var order := [0, 1, 2]
	if ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).dot(avg) > 0.0:
		order = [0, 2, 1]
	for i: int in order:
		st.set_color(col)
		st.set_normal((n[i] as Vector3).normalized())
		st.set_uv(uv[i])
		st.add_vertex(p[i])


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, ud := Vector2.ZERO) -> void:
	tri(st, a, b, c, n, col, ua, ub, uc)
	tri(st, a, c, d, n, col, ua, uc, ud)


# A box `size` round xf's origin. UV in metres: u along the box's longest side (on its ends, along the longer of
# the other two). `skip` = local face normals to leave out (faces against something, never seen).
static func box(st: SurfaceTool, xf: Transform3D, size: Vector3, col: Color, skip := []) -> void:
	var h := size * 0.5
	var e := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var L := 0 if size.x >= size.y and size.x >= size.z else (1 if size.y >= size.z else 2)
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			var nl: Vector3 = e[i] * sg
			if nl in skip:
				continue
			var i1 := (i + 1) % 3
			var i2 := (i + 2) % 3
			var ua := L if L != i else (i1 if size[i1] >= size[i2] else i2)
			var va := 3 - i - ua
			var fc: Vector3 = nl * h[i]
			var cs := []
			var uvs := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var lp: Vector3 = fc + (e[i1] as Vector3) * h[i1] * q.x + (e[i2] as Vector3) * h[i2] * q.y
				cs.append(xf * lp)
				uvs.append(Vector2(lp[ua], lp[va]))
			quad(st, cs[0], cs[1], cs[2], cs[3], xf.basis * nl, col, uvs[0], uvs[1], uvs[2], uvs[3])


# A flat shape (outline in local x, y) pushed out from z0 to z1 in xf's frame: front, back, sides. UV = local x, y.
static func prism(st: SurfaceTool, xf: Transform3D, poly: PackedVector2Array, z0: float, z1: float, col: Color, back := true, sides := true) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		return
	var nz := xf.basis * Vector3.BACK
	for t in idx.size() / 3:
		var a: Vector2 = poly[idx[t * 3]]
		var b: Vector2 = poly[idx[t * 3 + 1]]
		var c: Vector2 = poly[idx[t * 3 + 2]]
		tri(st, xf * Vector3(a.x, a.y, z1), xf * Vector3(b.x, b.y, z1), xf * Vector3(c.x, c.y, z1), nz, col, a, b, c)
		if back:
			tri(st, xf * Vector3(a.x, a.y, z0), xf * Vector3(b.x, b.y, z0), xf * Vector3(c.x, c.y, z0), -nz, col, a, b, c)
	if not sides:   # (paint: a skin on the wall, no edges to see)
		return
	var n := poly.size()
	var cw := Geometry2D.is_polygon_clockwise(poly)
	var run := 0.0
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var d := b - a
		var out := Vector2(d.y, -d.x) if not cw else Vector2(-d.y, d.x)
		var nl := xf.basis * Vector3(out.x, out.y, 0.0)
		var r1 := run + d.length()
		quad(st, xf * Vector3(a.x, a.y, z0), xf * Vector3(b.x, b.y, z0), xf * Vector3(b.x, b.y, z1), xf * Vector3(a.x, a.y, z1), nl, col,
				Vector2(run, z0), Vector2(r1, z0), Vector2(r1, z1), Vector2(run, z1))
		run = r1


# Turned round xf's y axis: prof = [[r, y], ...] (see the header for which way it faces). Normals are smoothed
# along the profile except where it turns by more than `crease` degrees. UV: round the turn in metres, along the
# profile in metres.
static func lathe(st: SurfaceTool, xf: Transform3D, prof: Array, col: Color, n := 16, crease := 40.0) -> void:
	var m := prof.size()
	var seg := []   # each segment's (radial, up) normal
	for i in m - 1:
		var dr: float = float(prof[i + 1][0]) - float(prof[i][0])
		var dy: float = float(prof[i + 1][1]) - float(prof[i][1])
		seg.append(Vector2(-dy, dr).normalized())
	var arc := [0.0]
	for i in m - 1:
		arc.append(float(arc[i]) + Vector2(float(prof[i + 1][0]) - float(prof[i][0]), float(prof[i + 1][1]) - float(prof[i][1])).length())
	for i in m - 1:
		var na: Vector2 = seg[i]
		var nb: Vector2 = seg[i]
		if i > 0 and absf(rad_to_deg((seg[i - 1] as Vector2).angle_to(seg[i]))) < crease:
			na = ((seg[i - 1] as Vector2) + (seg[i] as Vector2)).normalized()
		if i < m - 2 and absf(rad_to_deg((seg[i] as Vector2).angle_to(seg[i + 1]))) < crease:
			nb = ((seg[i] as Vector2) + (seg[i + 1] as Vector2)).normalized()
		var r0: float = prof[i][0]
		var y0: float = prof[i][1]
		var r1: float = prof[i + 1][0]
		var y1: float = prof[i + 1][1]
		if absf(r0) < 0.00001 and absf(r1) < 0.00001:
			continue
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var p := [xf * (d0 * r0 + Vector3.UP * y0), xf * (d0 * r1 + Vector3.UP * y1), xf * (d1 * r1 + Vector3.UP * y1), xf * (d1 * r0 + Vector3.UP * y0)]
			var nn := [xf.basis * (d0 * na.x + Vector3.UP * na.y), xf.basis * (d0 * nb.x + Vector3.UP * nb.y), xf.basis * (d1 * nb.x + Vector3.UP * nb.y), xf.basis * (d1 * na.x + Vector3.UP * na.y)]
			var rr := maxf(absf(r0), absf(r1))
			var uv := [Vector2(a0 * rr, arc[i]), Vector2(a0 * rr, arc[i + 1]), Vector2(a1 * rr, arc[i + 1]), Vector2(a1 * rr, arc[i])]
			if absf(r0) > 0.00001:
				tri_n(st, [p[0], p[1], p[3]], [nn[0], nn[1], nn[3]], col, [uv[0], uv[1], uv[3]])
			if absf(r1) > 0.00001:
				tri_n(st, [p[1], p[2], p[3]], [nn[1], nn[2], nn[3]], col, [uv[1], uv[2], uv[3]])


# A round tube through pts (closed = a loop), radius r, `sides` round; open ends are capped with a rounded tip.
static func tube(st: SurfaceTool, pts: Array, r: float, col: Color, sides := 8, closed := false, caps := true) -> void:
	var n := pts.size()
	if n < 2:
		return
	var frames := []
	var side := Vector3.ZERO
	for i in n:
		var t: Vector3
		if closed:
			t = ((pts[(i + 1) % n] as Vector3) - pts[(i - 1 + n) % n]).normalized()
		elif i == 0:
			t = ((pts[1] as Vector3) - pts[0]).normalized()
		elif i == n - 1:
			t = ((pts[i] as Vector3) - pts[i - 1]).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - pts[i - 1]).normalized()
		if side == Vector3.ZERO:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		side = (side - t * side.dot(t))
		if side.length() < 0.001:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		frames.append([t, side, t.cross(side)])
	var segs := n if closed else n - 1
	var along := 0.0
	for i in segs:
		var i2 := (i + 1) % n
		var fa: Array = frames[i]
		var fb: Array = frames[i2]
		var len: float = ((pts[i2] as Vector3) - pts[i]).length()
		for j in sides:
			var a0 := TAU * j / sides
			var a1 := TAU * (j + 1) / sides
			var oa0: Vector3 = (fa[1] as Vector3) * cos(a0) + (fa[2] as Vector3) * sin(a0)
			var oa1: Vector3 = (fa[1] as Vector3) * cos(a1) + (fa[2] as Vector3) * sin(a1)
			var ob0: Vector3 = (fb[1] as Vector3) * cos(a0) + (fb[2] as Vector3) * sin(a0)
			var ob1: Vector3 = (fb[1] as Vector3) * cos(a1) + (fb[2] as Vector3) * sin(a1)
			var p0: Vector3 = pts[i] + oa0 * r
			var p1: Vector3 = pts[i2] + ob0 * r
			var p2: Vector3 = pts[i2] + ob1 * r
			var p3: Vector3 = pts[i] + oa1 * r
			var u0 := Vector2(along, a0 * r)
			var u1 := Vector2(along + len, a0 * r)
			var u2 := Vector2(along + len, a1 * r)
			var u3 := Vector2(along, a1 * r)
			tri_n(st, [p0, p1, p2], [oa0, ob0, ob1], col, [u0, u1, u2])
			tri_n(st, [p0, p2, p3], [oa0, ob1, oa1], col, [u0, u2, u3])
		along += len
	if caps and not closed:
		for e: Array in [[0, -1.0], [n - 1, 1.0]]:
			var f: Array = frames[e[0]]
			var c: Vector3 = pts[e[0]]
			var t: Vector3 = (f[0] as Vector3) * float(e[1])
			var tip := c + t * r * 0.6
			for j in sides:
				var a0 := TAU * j / sides
				var a1 := TAU * (j + 1) / sides
				var o0: Vector3 = (f[1] as Vector3) * cos(a0) + (f[2] as Vector3) * sin(a0)
				var o1: Vector3 = (f[1] as Vector3) * cos(a1) + (f[2] as Vector3) * sin(a1)
				var m0 := c + o0 * r * 0.75 + t * r * 0.4
				var m1 := c + o1 * r * 0.75 + t * r * 0.4
				var nm0 := (o0 + t).normalized()
				var nm1 := (o1 + t).normalized()
				tri_n(st, [c + o0 * r, c + o1 * r, m1], [o0, o1, nm1], col, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
				tri_n(st, [c + o0 * r, m1, m0], [o0, nm1, nm0], col, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
				tri_n(st, [m0, m1, tip], [nm0, nm1, t], col, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


static func sphere(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, lat := 8, lon := 12) -> void:
	for i in lat:
		for j in lon:
			var pts := []
			var nrm := []
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var t := PI * q.x / lat
				var a := TAU * q.y / lon
				var d := Vector3(cos(a) * sin(t), -cos(t), sin(a) * sin(t))
				pts.append(c + d * r)
				nrm.append((d / r).normalized())
			var z := Vector2.ZERO
			if i > 0:
				tri_n(st, [pts[0], pts[2], pts[3]], [nrm[0], nrm[2], nrm[3]], col, [z, z, z])
			if i < lat - 1:
				tri_n(st, [pts[0], pts[1], pts[2]], [nrm[0], nrm[1], nrm[2]], col, [z, z, z])


# A mitred picture frame round xf's origin in its x-y plane: outer size, band width, from z0 to z1. Each side is its
# own piece (u along it, so the grain follows it round the corners).
static func frame(st: SurfaceTool, xf: Transform3D, outer: Vector2, band: float, z0: float, z1: float, col: Color) -> void:
	for k in 4:
		var horiz := k % 2 == 0
		var half_len := (outer.x if horiz else outer.y) * 0.5
		var off := (outer.y if horiz else outer.x) * 0.5 - band * 0.5
		var poly := PackedVector2Array([Vector2(-half_len, band * 0.5), Vector2(half_len, band * 0.5), Vector2(half_len - band, -band * 0.5), Vector2(-half_len + band, -band * 0.5)])
		# piece k: lying along local x, its outer edge at +y, then turned into place
		var rot := Basis(Vector3.BACK, [PI, PI * 0.5, 0.0, -PI * 0.5][k] + 0.0)
		var place := Transform3D(rot, rot * Vector3(0, off, 0))
		prism(st, xf * place, poly, z0, z1, col)


# ---------------------------------------------------------------- flat shapes

static func ellipse(c: Vector2, rx: float, ry: float, ang: float, n := 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(ang))
	return out


static func rect(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


static func _bez(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t


# Merge shapes into as few outlines as they make (holes dropped).
static func merged(shapes: Array) -> Array:
	var acc := [shapes[0]]
	for i in range(1, shapes.size()):
		var next := []
		var cur: PackedVector2Array = shapes[i]
		var rest := []
		for a: PackedVector2Array in acc:
			var m := Geometry2D.merge_polygons(a, cur)
			if m.size() == 1 or (m.size() > 1 and not Geometry2D.is_polygon_clockwise(m[1]) == Geometry2D.is_polygon_clockwise(m[0])):
				cur = m[0]
			else:
				rest.append(a)
		next.append(cur)
		acc = rest + next
	return acc


# A note as a printed one is drawn: the head an oval leaning back, the stem on its right going up (or on its left
# going down, for a note on or above the middle line), a flag that swings out to the right and curls back toward
# the head. `h` = one stave space (head height). kind: 0 crotchet, 1 quaver, 2 semiquaver. Origin = head's middle.
static func note_shapes(h: float, kind: int, down := false) -> Array:
	var head := ellipse(Vector2.ZERO, h * 0.66, h * 0.46, 0.36, 14)
	var sx := h * 0.6
	var top := h * 3.4
	var sw := h * 0.11
	var stem := rect(sx - sw, h * 0.08, sx, top) if not down else rect(-sx, -top, -sx + sw, -h * 0.08)
	var out := [head, stem]
	for f in kind:
		var y := top - f * h * 0.75
		var pts := PackedVector2Array()
		for i in 9:
			pts.append(_bez(Vector2(sx, y), Vector2(sx + h * 0.15, y - h * 0.9), Vector2(sx + h * 1.15, y - h * 1.0), Vector2(sx + h * 0.75, y - h * 2.35), i / 8.0))
		for i in 9:
			pts.append(_bez(Vector2(sx + h * 0.75, y - h * 2.35), Vector2(sx + h * 0.9, y - h * 1.35), Vector2(sx + h * 0.2, y - h * 1.25), Vector2(sx - h * 0.02, y - h * 0.65), i / 8.0))
		if down:   # (the same flag hung from the bottom of a stem on the left, curling up)
			var flip := PackedVector2Array()
			for i in range(pts.size() - 1, -1, -1):
				flip.append(Vector2(pts[i].x - 2.0 * sx + sw, -pts[i].y))
			pts = flip
		out.append(pts)
	return merged(out)


# Two quavers joined by a beam: heads at (0,0) and (dx, dy).
static func beamed_shapes(h: float, dx: float, dy: float) -> Array:
	var sx := h * 0.6
	var top := h * 3.4
	var shapes := [ellipse(Vector2.ZERO, h * 0.66, h * 0.46, 0.36, 22), ellipse(Vector2(dx, dy), h * 0.66, h * 0.46, 0.36, 22)]
	var t0 := top
	var t1 := top + dy * 0.5
	shapes.append(rect(sx - h * 0.11, h * 0.08, sx, t0 + h * 0.1))
	shapes.append(rect(dx + sx - h * 0.11, dy + h * 0.08, dx + sx, t1 + h * 0.1))
	shapes.append(PackedVector2Array([Vector2(sx - h * 0.11, t0 - h * 0.45), Vector2(dx + sx, t1 - h * 0.45), Vector2(dx + sx, t1 + h * 0.12), Vector2(sx - h * 0.11, t0 + h * 0.12)]))
	return merged(shapes)


# A treble clef as a stroke of varying width (pts in units of one stave space, its curl round the G line at y = 0).
const CLEF := [Vector2(0.35, -0.55), Vector2(0.9, -0.15), Vector2(0.95, 0.55), Vector2(0.3, 0.95), Vector2(-0.45, 0.6), Vector2(-0.7, -0.2),
		Vector2(-0.35, -0.95), Vector2(0.4, -1.1), Vector2(1.0, -0.6), Vector2(1.05, 0.4), Vector2(0.55, 1.5), Vector2(0.0, 2.5),
		Vector2(0.05, 3.6), Vector2(0.55, 4.05), Vector2(0.75, 3.4), Vector2(0.35, 2.3), Vector2(0.1, 0.6), Vector2(0.15, -1.2),
		Vector2(0.2, -2.2), Vector2(-0.15, -2.7), Vector2(-0.6, -2.5)]
const CLEF_W := [0.12, 0.2, 0.3, 0.32, 0.3, 0.26, 0.22, 0.2, 0.2, 0.22, 0.22, 0.2, 0.17, 0.14, 0.17, 0.2, 0.15, 0.12, 0.12, 0.14, 0.16]


# A stroke of varying width (a painted mark) as quads in xf's x-y plane, from z0 to z1, with sides.
static func stroke(st: SurfaceTool, xf: Transform3D, pts: Array, widths: Array, z0: float, z1: float, col: Color, per := 5) -> void:
	var line := []
	var wid := []
	var n := pts.size()
	for i in n - 1:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var d: Vector2 = pts[mini(i + 2, n - 1)]
		for j in per:
			line.append(b.cubic_interpolate(c, a, d, float(j) / per))
			wid.append(lerpf(float(widths[i]), float(widths[i + 1]), float(j) / per))
	line.append(pts[n - 1])
	wid.append(widths[n - 1])
	var nz := xf.basis * Vector3.BACK
	var L := []
	var R := []
	for i in line.size():
		var t: Vector2 = ((line[mini(i + 1, line.size() - 1)] as Vector2) - line[maxi(i - 1, 0)]).normalized()
		var o := Vector2(-t.y, t.x) * float(wid[i]) * 0.5
		L.append((line[i] as Vector2) + o)
		R.append((line[i] as Vector2) - o)
	for i in line.size() - 1:
		var a: Vector2 = L[i]
		var b: Vector2 = L[i + 1]
		var c: Vector2 = R[i + 1]
		var d: Vector2 = R[i]
		quad(st, xf * Vector3(a.x, a.y, z1), xf * Vector3(b.x, b.y, z1), xf * Vector3(c.x, c.y, z1), xf * Vector3(d.x, d.y, z1), nz, col, a, b, c, d)
		for e: Array in [[a, b], [c, d]]:
			var p: Vector2 = e[0]
			var q: Vector2 = e[1]
			var dd := q - p
			var o3 := xf.basis * Vector3(dd.y, -dd.x, 0.0)
			var mid := (p + q) * 0.5 - ((line[i] as Vector2) + (line[i + 1] as Vector2)) * 0.5
			if o3.dot(xf.basis * Vector3(mid.x, mid.y, 0.0)) < 0.0:
				o3 = -o3
			quad(st, xf * Vector3(p.x, p.y, z0), xf * Vector3(q.x, q.y, z0), xf * Vector3(q.x, q.y, z1), xf * Vector3(p.x, p.y, z1), o3, col)
	for e: Array in [[0, -1.0], [line.size() - 1, 1.0]]:   # (the two ends)
		var i: int = e[0]
		var a: Vector2 = L[i]
		var b: Vector2 = R[i]
		var t: Vector2 = ((line[mini(i + 1, line.size() - 1)] as Vector2) - line[maxi(i - 1, 0)]).normalized() * float(e[1])
		quad(st, xf * Vector3(a.x, a.y, z0), xf * Vector3(b.x, b.y, z0), xf * Vector3(b.x, b.y, z1), xf * Vector3(a.x, a.y, z1), xf.basis * Vector3(t.x, t.y, 0.0), col)


# ---------------------------------------------------------------- materials

const WOOD_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float gloss = 0.45;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float s = h21(floor(COLOR.rg * 255.0) + floor(COLOR.b * 255.0) * 0.37);
	vec2 q = vec2(UV.y / 0.3 + s * 7.0, UV.x / 1.25 + s * 3.0);
	vec3 w = mix(vec3(0.5), pow(texture(wood, q).rgb, vec3(1.0 / 2.2)), 0.7);   // (as seen: its middle grey x 2 = 1)
	ALBEDO = col * w * 2.0;
	ROUGHNESS = gloss;
	SPECULAR = 0.35;
	float hh = dot(w, vec3(0.333)) * 0.0012;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""

# Amp covering: pebbled vinyl (COLOR.a under 0.5) or woven grille cloth with a fleck of tinsel (a over 0.5).
const AMP_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec2 q = UV;
	float px = max(fwidth(q.x), fwidth(q.y));
	float hh;
	if (COLOR.a < 0.5) {
		// tolex: little pebbles, a sheen worn on the edges is the light's job
		vec2 c = q * 420.0;
		vec2 id = floor(c);
		vec2 f = fract(c) - 0.5 - (vec2(h21(id), h21(id + 7.0)) - 0.5) * 0.5;
		float peb = 1.0 - smoothstep(0.15, 0.45, length(f));
		peb = mix(peb, 0.4, smoothstep(0.0006, 0.002, px));
		col *= 0.85 + 0.25 * peb + 0.1 * vn(q * 30.0);
		hh = peb * 0.0004;
		ROUGHNESS = 0.5 - 0.1 * peb;
		SPECULAR = 0.4;
	} else {
		// grille cloth: a basket weave, a thread of tinsel every so often
		vec2 c = q * 260.0;
		float wx = 0.5 + 0.5 * sin(c.x * 6.2832);
		float wy = 0.5 + 0.5 * sin(c.y * 6.2832);
		float over = step(0.5, fract((floor(c.x) + floor(c.y)) * 0.5));
		float weave = mix(wx, wy, over);
		weave = mix(weave, 0.5, smoothstep(0.001, 0.004, px));
		float tinsel = step(0.93, h21(vec2(floor(c.y), 3.0))) * (1.0 - smoothstep(0.001, 0.004, px));
		col *= 0.7 + 0.5 * weave;
		col = mix(col, vec3(0.75, 0.7, 0.55), tinsel * 0.5);
		hh = weave * 0.0006;
		ROUGHNESS = mix(0.9, 0.35, tinsel);
		SPECULAR = 0.3;
	}
	ALBEDO = col;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.001, 0.004, px)));
}
"""

# An engraved plate: brushed metal in the vertex colour, the lettering cut in and filled dark (the picture's alpha),
# a polished bevel round the edge (UV beyond 0..1 is the bevel). UV.x 0..1 across, UV.y 0..1 down; COLOR.a = which
# line of the picture (an atlas of 8 plates, 2 across, 4 down).
const PLATE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D words : filter_linear_mipmap, repeat_disable;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float id = floor(COLOR.a * 8.0 + 0.5);
	vec2 cell = vec2(mod(id, 2.0), floor(id / 2.0));
	vec2 uv = clamp(UV, vec2(0.0), vec2(1.0));
	float ink = texture(words, (cell + uv) / vec2(2.0, 4.0)).a;
	float brush = h21(vec2(floor(UV.y * 900.0), 1.0)) * 0.5 + h21(vec2(floor(UV.y * 2600.0), 2.0)) * 0.5;
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float glint = pow(max(0.0, 1.0 - abs(rv.x * 2.0 + rv.y)), 6.0);
	col *= 0.78 + 0.22 * brush;
	col += col * glint * 0.6;
	col = mix(col, vec3(0.03, 0.025, 0.02), ink);
	ALBEDO = col;
	METALLIC = 0.55 * (1.0 - ink);
	ROUGHNESS = mix(0.32, 0.8, ink);
	EMISSION = col * glint * 0.15 * (1.0 - ink);
}
"""

# Window glass, with whatever is painted on it: UV 0..1 over the pane; COLOR.a picks the picture (0 = none,
# 1 = decal_left, 2 = decal_right as COLOR.a * 4); the picture's alpha is paint, everything else glass.
const GLASS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley;
uniform sampler2D decal_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D decal_b : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec3 nn = normalize(NORMAL);
	vec3 vv = normalize(VIEW);
	float facing = abs(dot(nn, vv));
	float fres = pow(max(1.0 - facing, 0.0), 3.0);
	vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, FRONT_FACING ? nn : -nn), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.6, rw.y);
	vec3 col = mix(vec3(0.55, 0.66, 0.68), vec3(0.75, 0.85, 0.95), sky);
	float a = 0.1 + 0.5 * fres + 0.08 * sky;
	float which = floor(COLOR.a * 4.0 + 0.5);
	vec4 d = vec4(0.0);
	if (which > 0.5 && which < 1.5) { d = texture(decal_a, UV); }
	if (which > 1.5) { d = texture(decal_b, UV); }
	// seen from behind, a painted window shows the back of the paint: duller
	vec3 paint = FRONT_FACING ? d.rgb : d.rgb * 0.75;
	ALBEDO = mix(col, paint, d.a);
	ALPHA = mix(a, 1.0, d.a);
	ROUGHNESS = mix(0.04, 0.45, d.a);
	SPECULAR = mix(0.9, 0.5, d.a);
	METALLIC = d.a * smoothstep(0.25, 0.5, d.r - d.b) * 0.5;
	EMISSION = vec3(0.7, 0.8, 0.9) * sky * (0.05 + 0.25 * fres) * (1.0 - d.a);
}
"""

# Neon glass: the gas glows in the colour, whitest where you look straight through the tube's middle.
const NEON_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec3 tint = vec3(1.0, 0.3, 0.6);
uniform float core_white = 0.55;   // how near white the tube's middle burns (orange keeps its colour with less)
uniform float bright = 1.0;
void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 core = mix(tint, vec3(1.0), core_white);
	vec3 col = mix(tint * 0.75, core, pow(facing, 2.0));
	ALBEDO = col;
	EMISSION = col * (1.6 + 1.4 * pow(facing, 3.0)) * bright;
}
"""


# The DJ booth's moving parts, on TIME alone (no script): `mode` picks what the surface is.
#   0 a record: UV -1..1 over the disc (its radius 1); it turns at 33 1/3 clockwise seen from above, which only the
#     label shows (grooves are round); the sheen stays put with the light. COLOR.rgb = the label (as seen), COLOR.a its
#     design and where it starts round.
#   1 a platter's rim: the strobe dots going round (UV.x = the lathe's round-the-turn metres, `rim` its radius).
#   2 a level meter: UV.x across, UV.y up its length (0 = the bottom); COLOR.a * 8 = which meter. Twelve segments
#     bouncing to a beat at 124 a minute, green, two amber, two red.
#   3 the laptop's screen: two decks' waveforms scrolling past a play line.
#   4 a slipmat: orange felt with acorns printed round it, turning with the platter (UV as a record's).
const DJ_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform float rim = 0.166;
uint pcg(uint v) { uint s = v * 747796405u + 2891336453u; uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u; return (w >> 22u) ^ w; }
float ih(int n) { return float(pcg(uint(n))) / 4294967295.0; }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	float a = ih(c.x * 7919 + c.y * 104729);
	float b = ih((c.x + 1) * 7919 + c.y * 104729);
	float d = ih(c.x * 7919 + (c.y + 1) * 104729);
	float e = ih((c.x + 1) * 7919 + (c.y + 1) * 104729);
	return mix(mix(a, b, f.x), mix(d, e, f.x), f.y);
}
vec2 turn(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
// an acorn standing on its point at the origin, `s` tall: 1 inside, 0 out
float acorn(vec2 p, float s) {
	p /= s;
	float nut = length((p - vec2(0.0, 0.38)) / vec2(0.3, 0.4));
	float cap = length((p - vec2(0.0, 0.72)) / vec2(0.38, 0.16));
	float stalk = step(abs(p.x - 0.03), 0.05) * step(0.75, p.y) * step(p.y, 0.98);
	return max(max(step(nut, 1.0), step(cap, 1.0) * 2.0), stalk * 2.0);
}
void fragment() {
	vec3 col = vec3(0.0);
	vec3 glow = vec3(0.0);
	float rough = 0.5;
	float metal = 0.0;
	float spec = 0.5;
	vec3 tint = max(COLOR.rgb, vec3(0.0));
	if (mode == 0 || mode == 4) {
		vec2 p = UV;
		float r = length(p);
		float px = fwidth(r);
		vec2 q = turn(p, TIME * 3.49 + COLOR.a * 6.2832);
		if (mode == 0) {
			// the reflected view, flattened onto the record: light streaks across the grooves along it
			vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
			vec2 dir = normalize(vec2(rv.x, -rv.z) + 0.0001);
			vec2 pd = p / max(r, 0.001);
			float s1 = pow(abs(dot(pd, dir)), 30.0);
			float groove = 0.5 + 0.5 * sin(r * 520.0);
			groove = mix(0.5, groove, 1.0 - smoothstep(0.002, 0.008, px));
			float gap = 1.0 - smoothstep(0.0015, 0.004 + px, abs(fract(r * 5.0 + 0.35) - 0.5) / 5.0);
			gap *= step(0.37, r) * step(r, 0.95);
			col = vec3(0.022, 0.022, 0.026) * (0.8 + 0.4 * groove);
			float shine = s1 * (0.45 + 0.55 * groove) * 0.3 * step(0.36, r) + gap * 0.03;
			col += vec3(shine) + gap * 0.02;
			glow = vec3(shine) * 0.2;
			rough = mix(0.32, 0.18, gap);
			spec = 0.6;
			if (r > 0.985) { col = vec3(0.03); glow = vec3(0.0); }   // (the rolled edge)
			if (r < 0.34) {
				// the label, which turns: an acorn, a title in bars, the rim of the label a shade darker
				vec3 lab = tint;
				float design = floor(COLOR.a * 4.0 + 0.5);
				float ac = acorn(q - vec2(0.0, 0.05), 0.2);
				vec3 ink = design < 1.5 ? vec3(0.08, 0.05, 0.03) : vec3(0.98, 0.95, 0.88);
				lab = mix(lab, ink, step(0.5, ac) * (ac > 1.5 ? 1.0 : 0.85));
				float bars = step(abs(q.y + 0.13), 0.012) * step(abs(q.x), 0.16) + step(abs(q.y + 0.18), 0.009) * step(abs(q.x + 0.03), 0.1);
				bars += step(abs(q.y - 0.27), 0.01) * step(abs(q.x), 0.09);
				lab = mix(lab, ink, min(bars, 1.0) * 0.9);
				lab *= 1.0 - 0.2 * smoothstep(0.3, 0.32, r);
				col = lab;
				glow = vec3(0.0);
				rough = 0.7;
				spec = 0.3;
			}
			if (r < 0.03) { col = vec3(0.7, 0.7, 0.72); metal = 0.8; rough = 0.25; }
		} else {
			// felt: fuzz, then the print, then darker where it's worn round the middle
			float fuzz = vn(p * 70.0) * 0.6 + vn(p * 190.0) * 0.4;
			col = tint * (0.82 + 0.3 * fuzz);
			float ring = step(abs(r - 0.93), 0.018) + step(abs(r - 0.6), 0.01);
			col = mix(col, vec3(0.05, 0.04, 0.035), min(ring, 1.0) * 0.9);
			for (int k = 0; k < 3; k++) {
				vec2 c = turn(vec2(0.0, 0.76), float(k) * 2.0944);
				vec2 a = turn(q - c, -float(k) * 2.0944);
				float ac = acorn(a + vec2(0.0, 0.11), 0.24);
				col = mix(col, vec3(0.06, 0.04, 0.03), step(0.5, ac) * 0.9);
				vec2 dt = turn(vec2(0.0, 0.76), float(k) * 2.0944 + 1.0472);
				col = mix(col, vec3(0.97, 0.93, 0.85), (1.0 - step(0.035, length(q - dt))) * 0.9);
			}
			rough = 0.95;
			spec = 0.2;
		}
	} else if (mode == 1) {
		float a = UV.x / rim;
		float spin = (a - TIME * 3.49) / 6.2832 * 32.0;
		vec2 d = vec2((fract(spin) - 0.5) * 6.2832 * rim / 32.0, (fract(UV.y / 0.0085) - 0.5) * 0.0085);
		float dd = 1.0 - smoothstep(0.0022, 0.0029, length(d));
		float brush = vn(vec2(UV.x * 30.0, UV.y * 2000.0));
		col = vec3(0.6, 0.61, 0.63) * (0.85 + 0.2 * brush);
		col = mix(col, vec3(0.92, 0.93, 0.95), dd);
		metal = 0.75;
		rough = mix(0.38, 0.2, dd);
	} else if (mode == 2) {
		float id = floor(COLOR.a * 8.0 + 0.5);
		float beat = TIME * 2.0667;
		float kick = exp(-fract(beat) * 4.5);
		float st = floor(beat * 4.0);
		float j = ih(int(st) * 31 + int(id) * 977);
		float j2 = ih(int(st) * 17 + int(id) * 571 + 3);
		float lvl = clamp(0.28 + 0.52 * kick + 0.3 * j - 0.12 * j2 - 0.06 * mod(id, 2.0), 0.05, 1.0);
		float seg = floor(UV.y * 12.0);
		float inseg = fract(UV.y * 12.0);
		float lit = step((seg + 0.5) / 12.0, lvl);
		vec3 led = seg < 8.0 ? vec3(0.25, 1.0, 0.3) : (seg < 10.0 ? vec3(1.0, 0.72, 0.1) : vec3(1.0, 0.15, 0.08));
		float shape = step(0.16, inseg) * step(inseg, 0.84) * step(0.12, UV.x) * step(UV.x, 0.88);
		col = mix(vec3(0.02), mix(led * 0.12, led, lit), shape);
		glow = led * lit * shape * 1.6;
		rough = 0.3;
	} else if (mode == 3) {
		vec2 u = UV;
		col = vec3(0.02, 0.025, 0.05);
		for (int k = 0; k < 2; k++) {
			float yc = k == 0 ? 0.7 : 0.3;
			float colx = floor(u.x * 90.0 + TIME * (k == 0 ? 24.0 : 18.0));
			float amp = 0.04 + 0.13 * ih(int(colx) * 13 + k * 7001) * (0.6 + 0.4 * step(0.5, fract(colx / 8.0)));
			float on = step(abs(u.y - yc), amp) * step(0.2, fract(u.x * 90.0 + TIME * (k == 0 ? 24.0 : 18.0)));
			vec3 wc = k == 0 ? vec3(1.0, 0.45, 0.08) : vec3(0.2, 0.6, 1.0);
			col = mix(col, wc, on);
			glow += wc * on * 0.8;
		}
		float play = 1.0 - step(0.004, abs(u.x - 0.5));
		col = mix(col, vec3(1.0), play);
		glow += vec3(0.8) * play;
		glow += col * 0.25;
		rough = 0.15;
		spec = 0.6;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
}
"""
const DJ_MODES := ["dj_vinyl", "dj_strobe", "dj_led", "dj_screen", "dj_slip"]


static func _sh(code: String, key: String) -> ShaderMaterial:
	if not _mats.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_mats[key] = sm
	return _mats[key]


# The materials of the buckets this kit fills (music_store.gd's _mat asks here for any name it doesn't know).
static func mat(m: String) -> Material:
	match m:
		"wood", "wood_dark":
			var sm := _sh(WOOD_SHADER, m)
			sm.set_shader_parameter("wood", load(TEX + "wood.png"))
			sm.set_shader_parameter("gloss", 0.38 if m == "wood" else 0.55)
			return sm
		"amp": return _sh(AMP_SHADER, "amp")
		"plate":
			var sm := _sh(PLATE_SHADER, "plate")
			sm.set_shader_parameter("words", load(TEX + "plates.png"))
			return sm
		"glass":
			var sm := _sh(GLASS_SHADER, "glass")
			sm.set_shader_parameter("decal_a", load(TEX + "decal_left.png"))
			sm.set_shader_parameter("decal_b", load(TEX + "decal_right.png"))
			return sm
		"neon_pink", "neon_blue", "neon_red", "neon_orange":
			var sm := _sh(NEON_SHADER, m)
			sm.set_shader_parameter("tint", {"neon_pink": Vector3(1.0, 0.25, 0.62), "neon_blue": Vector3(0.3, 0.78, 1.0), "neon_red": Vector3(1.0, 0.18, 0.1), "neon_orange": Vector3(1.0, 0.16, 0.008)}[m])
			if m == "neon_orange":
				sm.set_shader_parameter("core_white", 0.12)
				sm.set_shader_parameter("bright", 0.45)
			return sm
		"dj_vinyl", "dj_strobe", "dj_led", "dj_screen", "dj_slip":   # (one shader, a material per mode)
			if not _mats.has("dj_shader"):
				var sh: Shader = load("res://scripts/shader_ahead.gd").of(DJ_SHADER)
				_mats["dj_shader"] = sh
			if not _mats.has(m):
				var sm := ShaderMaterial.new()
				sm.shader = _mats["dj_shader"]
				sm.set_shader_parameter("mode", DJ_MODES.find(m))
				_mats[m] = sm
			return _mats[m]
		"fur": return RM._paint(Color.WHITE, 0.82, 0.0)
		"castiron": return RM._paint(Color.WHITE, 0.86, 0.0)
		"satin": return RM._paint(Color.WHITE, 0.42, 0.6)
		"chrome": return RM._paint(Color.WHITE, 0.22, 0.85)
		"black": return RM._paint(Color.WHITE, 0.72, 0.0)
		"rubber": return RM._paint(Color.WHITE, 0.95, 0.0)
		"enamel": return RM._paint(Color.WHITE, 0.3, 0.0)
		"jewel": return RM._glow(Color(1.0, 0.12, 0.08), 2.2)
	return RM._paint(Color.WHITE, 0.6, 0.0)
