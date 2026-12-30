# The mesh kit behind glory_dome.gd: indexed buffers with exact normals, one sixth or eighth of a round building made once and
# stamped round, and gold relief (feathers, vines, rings, bosses) laid onto any turned surface.
# Angles run from +z toward +x: a place is (r sin a, y, r cos a). Vertex color as seen; its alpha is the shader's pattern.
extends RefCounted


class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()

	func put(p: Vector3, nn: Vector3, col: Color, u: Vector2) -> int:
		v.append(p)
		n.append(nn)
		c.append(col)
		uv.append(u)
		return v.size() - 1

	# Faces the way its corners' normals do; one with no area is left out.
	func tri(i: int, j: int, k: int) -> void:
		var x := (v[j] - v[i]).cross(v[k] - v[i])
		if x.length_squared() < 1e-14:
			return
		ix.append(i)
		if x.dot(n[i] + n[j] + n[k]) > 0.0:
			ix.append(k)
			ix.append(j)
		else:
			ix.append(j)
			ix.append(k)


# A turned surface as a flat drawing board: p.x runs round it (1 = `half` radians), p.y up it in the same local scale, so what is
# drawn keeps its shape and only shrinks as the surface narrows. h stands off it, in that scale too.
class Surf:
	var prof: PackedVector2Array
	var iso := PackedFloat32Array()
	var half := 0.4
	var turn := 0.0
	var inward := 1.0
	var top := 0.0

	func _init(p: PackedVector2Array, half_angle: float, inside := false) -> void:
		prof = p
		half = half_angle
		inward = -1.0 if inside else 1.0
		var s := 0.0
		iso.append(0.0)
		for i in range(1, p.size()):
			s += p[i].distance_to(p[i - 1]) / (maxf((p[i].x + p[i - 1].x) * 0.5, 0.01) * half)
			iso.append(s)
		top = s

	func _seg(y: float) -> int:
		return clampi(iso.bsearch(y) - 1, 0, prof.size() - 2)

	func point(y: float) -> Vector2:
		var i := _seg(y)
		return prof[i].lerp(prof[i + 1], (y - iso[i]) / (iso[i + 1] - iso[i]))

	func _nrm(i: int) -> Vector2:
		var d := prof[mini(i + 1, prof.size() - 1)] - prof[maxi(i - 1, 0)]
		return Vector2(d.y, -d.x).normalized() * inward

	func at(p: Vector2, h: float) -> Vector3:
		var i := _seg(p.y)
		var f := (p.y - iso[i]) / (iso[i + 1] - iso[i])
		var q := prof[i].lerp(prof[i + 1], f)
		var m := _nrm(i).lerp(_nrm(i + 1), clampf(f, 0.0, 1.0)).normalized()
		q += m * h * q.x * half
		var a := turn + p.x * half
		return Vector3(q.x * sin(a), q.y, q.x * cos(a))


class Kit:
	var bufs := {}
	var shapes := []

	func b(name: String) -> Buf:
		if not bufs.has(name):
			bufs[name] = Buf.new()
		return bufs[name]

	func stamp(src: Kit, xf: Transform3D) -> void:
		for name: String in src.bufs:
			var s: Buf = src.bufs[name]
			var d := b(name)
			var base := d.v.size()
			d.v.append_array(xf * s.v)
			d.n.append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * s.n)
			d.c.append_array(s.c)
			d.uv.append_array(s.uv)
			var mirrored := xf.basis.determinant() < 0.0
			for i in range(0, s.ix.size(), 3):
				d.ix.append(base + s.ix[i])
				d.ix.append(base + s.ix[i + (2 if mirrored else 1)])
				d.ix.append(base + s.ix[i + (1 if mirrored else 2)])

	func triangles() -> int:
		var t := 0
		for name: String in bufs:
			t += (bufs[name] as Buf).ix.size() / 3
		return t

	func commit(material: Callable) -> ArrayMesh:
		var mesh := ArrayMesh.new()
		var names := bufs.keys()
		names.sort()
		for name: String in names:
			var s: Buf = bufs[name]
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = s.v
			arr[Mesh.ARRAY_NORMAL] = s.n
			arr[Mesh.ARRAY_COLOR] = s.c
			arr[Mesh.ARRAY_TEX_UV] = s.uv
			arr[Mesh.ARRAY_INDEX] = s.ix
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material.call(name))
		return mesh

	# A smooth sheet through rows of places, all facing `hint`'s side; wrap: its last column is its first again.
	func sheet(name: String, rows: Array, uvs: Array, col: Color, hint: Vector3, wrap := false) -> void:
		var d := b(name)
		var nr := rows.size()
		var nc: int = rows[0].size()
		var ns := []
		var best := 0.0
		var side := 1.0
		for i in nr:
			var line := PackedVector3Array()
			var up: PackedVector3Array = rows[mini(i + 1, nr - 1)]
			var dn: PackedVector3Array = rows[maxi(i - 1, 0)]
			var me: PackedVector3Array = rows[i]
			for j in nc:
				var dj := me[mini(j + 1, nc - 1)] - me[maxi(j - 1, 0)]
				if wrap and (j == 0 or j == nc - 1):
					dj = me[1] - me[nc - 2]
				var x := (up[j] - dn[j]).cross(dj)
				if x.length_squared() < 1e-16:   # (a row drawn together to a point leans on the row beside it)
					var me2: PackedVector3Array = rows[i - 1 if i > 0 else 1]
					x = (up[j] - dn[j]).cross(me2[mini(j + 1, nc - 1)] - me2[maxi(j - 1, 0)])
				x = x.normalized()
				line.append(x)
				if absf(x.dot(hint)) > best:
					best = absf(x.dot(hint))
					side = signf(x.dot(hint))
			ns.append(line)
		var base := d.v.size()
		for i in nr:
			for j in nc:
				d.put(rows[i][j], ns[i][j] * side, col, uvs[i][j] if not uvs.is_empty() else Vector2(float(j) / (nc - 1), float(i) / (nr - 1)))
		for i in nr - 1:
			for j in nc - 1:
				var p := base + i * nc + j
				d.tri(p, p + nc, p + nc + 1)
				d.tri(p, p + nc + 1, p + 1)

	# Turned: prof (r, y) going up faces out (inward: toward the axis). a0..a1 in radians. UV: u0..u1 round, v 0..1 up the profile.
	# crisp: every step of the profile flat. flutes: [how many, how deep at each profile point].
	func lathe(name: String, prof: Array, a0: float, a1: float, segs: int, col: Color, crisp := false, inward := false, at := Vector3.ZERO, u0 := 0.0, u1 := 1.0, flutes := []) -> void:
		if crisp:
			for i in prof.size() - 1:
				lathe(name, [prof[i], prof[i + 1]], a0, a1, segs, col, false, inward, at, u0, u1)
			return
		var d := b(name)
		var base := d.v.size()
		var np := prof.size()
		var side := -1.0 if inward else 1.0
		for i in np:
			var t: Vector2 = prof[mini(i + 1, np - 1)] - prof[maxi(i - 1, 0)]
			var m := Vector2(t.y, -t.x).normalized() * side
			for j in segs + 1:
				var f := float(j) / segs
				var a := lerpf(a0, a1, f)
				var r: float = prof[i].x
				var out := Vector3(sin(a), 0.0, cos(a))
				var nn := out * m.x + Vector3.UP * m.y
				if not flutes.is_empty():
					var depth: float = flutes[1][i]
					var w := cos((a - a0) * float(flutes[0]))
					r -= depth * (0.5 - 0.5 * w)
					var rise := -depth * 0.5 * float(flutes[0]) * sin((a - a0) * float(flutes[0])) / maxf(r, 0.001)
					nn = (nn - Vector3(cos(a), 0.0, -sin(a)) * rise).normalized()
				d.put(at + Vector3(out.x * r, prof[i].y, out.z * r), nn, col, Vector2(lerpf(u0, u1, f), float(i) / (np - 1)))
		for i in np - 1:
			for j in segs:
				var p := base + i * (segs + 1) + j
				d.tri(p, p + segs + 1, p + segs + 2)
				d.tri(p, p + segs + 2, p + 1)

	func quad(name: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nn: Vector3, col: Color, uvs := []) -> void:
		var d := b(name)
		var u: Array = uvs if not uvs.is_empty() else [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var i := d.put(p0, nn, col, u[0])
		d.put(p1, nn, col, u[1])
		d.put(p2, nn, col, u[2])
		d.put(p3, nn, col, u[3])
		d.tri(i, i + 1, i + 2)
		d.tri(i, i + 2, i + 3)

	# A box with beveled edges, its middle at c. open: "b" and / or "t" leaves out the bottom / the top with their bevels.
	func cbox(name: String, c: Vector3, size: Vector3, ch: float, col: Color, bas := Basis(), open := "") -> void:
		var h := size * 0.5
		var cut := [-1.0 if "b" in open else 0.0, 1.0 if "t" in open else 0.0]
		var d := b(name)
		var at := func(v: Vector3) -> Vector3:   # (an open end runs straight to the box's full height)
			if v.y * float(cut[0]) > 0.0 or v.y * float(cut[1]) > 0.0:
				v.y = signf(v.y) * h.y
			return c + bas * v
		for i in 3:
			var j := (i + 1) % 3
			var k := (i + 2) % 3
			for sg: float in [-1.0, 1.0]:
				if i == 1 and sg in cut:
					continue
				var nn := Vector3.ZERO
				nn[i] = sg
				var pts := []
				for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var v := Vector3.ZERO
					v[i] = sg * h[i]
					v[j] = e.x * (h[j] - ch)
					v[k] = e.y * (h[k] - ch)
					pts.append(at.call(v))
				quad(name, pts[0], pts[1], pts[2], pts[3], bas * nn, col)
		for k in 3:
			var i := (k + 1) % 3
			var j := (k + 2) % 3
			for si: float in [-1.0, 1.0]:
				for sj: float in [-1.0, 1.0]:
					if (i == 1 and si in cut) or (j == 1 and sj in cut):
						continue
					var nn := Vector3.ZERO
					nn[i] = si
					nn[j] = sj
					var pts := []
					for e: Array in [[h[i], h[j] - ch, -1.0], [h[i], h[j] - ch, 1.0], [h[i] - ch, h[j], 1.0], [h[i] - ch, h[j], -1.0]]:
						var v := Vector3.ZERO
						v[i] = si * float(e[0])
						v[j] = sj * float(e[1])
						v[k] = float(e[2]) * (h[k] - ch)
						pts.append(at.call(v))
					quad(name, pts[0], pts[1], pts[2], pts[3], (bas * nn).normalized(), col)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				if sy in cut:
					continue
				for sz: float in [-1.0, 1.0]:
					var sg := Vector3(sx, sy, sz)
					var ids := []
					for i in 3:
						var v := h * sg
						for j in 3:
							if j != i:
								v[j] -= sg[j] * ch
						ids.append(d.put(at.call(v), (bas * sg).normalized(), col, Vector2.ZERO))
					d.tri(ids[0], ids[1], ids[2])

	# A round bar along pts, all of them in a plane whose normal is `flat`; radii one each; `squash` its thickness along that normal.
	# An end with radius 0 is closed by itself; any other end must be buried in something. closed: a ring.
	func rod(name: String, pts: Array, radii: Array, sides: int, col: Color, flat: Vector3, closed := false, squash := 1.0) -> void:
		var d := b(name)
		var base := d.v.size()
		var m := pts.size()
		for i in m + (1 if closed else 0):
			var ii := i % m
			var nx: Vector3 = pts[(ii + 1) % m] if closed else pts[mini(ii + 1, m - 1)]
			var pv: Vector3 = pts[(ii - 1 + m) % m] if closed else pts[maxi(ii - 1, 0)]
			var t := (nx - pv).normalized()
			var u := t.cross(flat).normalized()
			var w := u.cross(t).normalized()
			var r: float = radii[mini(ii, radii.size() - 1)]
			for j in sides + 1:
				var a := TAU * (j + 0.5) / sides
				d.put((pts[ii] as Vector3) + (u * cos(a) + w * sin(a) * squash) * r, (u * cos(a) * squash + w * sin(a)).normalized(), col, Vector2(float(j) / sides, i))
		for i in m - (0 if closed else 1):
			for j in sides:
				var p := base + i * (sides + 1) + j
				d.tri(p, p + sides + 1, p + sides + 2)
				d.tri(p, p + sides + 2, p + 1)

	# A feather seen from both sides: from `at` along dir, w half across it, th half thick along `thin`; bend turns it as it goes (radians).
	func blade(name: String, at: Vector3, dir: Vector3, thin: Vector3, ln: float, w: float, th: float, col: Color, bend := 0.0, shape := [], rows := 5) -> void:
		thin = (thin - dir * thin.dot(dir)).normalized()
		for s: float in [1.0, -1.0]:
			var ps := []
			var us := []
			var p := at
			var f0 := 0.0
			for i in rows:
				var f := 1.0 - pow(1.0 - float(i) / (rows - 1), 1.6)
				var dd := dir.rotated(thin, bend * f)
				p += dd * (f - f0) * ln
				f0 = f
				var ww := w * _wide(f, shape)
				var x := thin.cross(dd)
				ps.append(PackedVector3Array([p - x * ww, p + thin * s * th * (1.0 - f * f), p + x * ww]))
				us.append(PackedVector2Array([Vector2(-1, f), Vector2(0, f), Vector2(1, f)]))
			sheet(name, ps, us, col, thin * s)

	# How wide a feather is at f along it: rounded off like half an egg. Any other outline is read off its list.
	func _wide(f: float, shape: Array) -> float:
		var s: Array = shape if not shape.is_empty() else FEATHER
		if s == FEATHER:
			return lerpf(0.42, 1.0, sin(minf(f / 0.58, 1.0) * PI * 0.5)) if f < 0.58 else sqrt(maxf(1.0 - pow((f - 0.58) / 0.42, 2.0), 0.0))
		var x := f * (s.size() - 1)
		var i := mini(int(x), s.size() - 2)
		return lerpf(s[i], s[i + 1], x - i)

	# ------------------------------------------------ relief: on(p, h) puts a drawn place onto the surface, h off it

	func _up(on: Callable, p: Vector2) -> Vector3:
		return ((on.call(p, 0.05) as Vector3) - (on.call(p, 0.0) as Vector3)).normalized()

	# A feather lying on the surface: foot at `at`, pointing `ang` (radians, 0 along +x), its middle rising to h, its edges sunk in.
	func plume(name: String, on: Callable, at: Vector2, ang: float, ln: float, w: float, h: float, col: Color, bend := 0.0, rows := 4, shape := [], sink := 0.014, barbs := 1.0) -> void:
		var ps := []
		var us := []
		var p := at
		var f0 := 0.0
		for i in rows:
			var f := 1.0 - pow(1.0 - float(i) / (rows - 1), 1.6)   # (rows closer together toward the tip)
			var dd := Vector2.from_angle(ang + bend * f)
			p += dd * (f - f0) * ln
			f0 = f
			var x := dd.orthogonal() * w * _wide(f, shape)
			ps.append(PackedVector3Array([on.call(p - x, -sink), on.call(p, h * (0.7 + 0.3 * f) if i < rows - 1 else -sink), on.call(p + x, -sink)]))
			us.append(PackedVector2Array([Vector2(-1, f * barbs), Vector2(0, f * barbs), Vector2(1, f * barbs)]))
		sheet(name, ps, us, col, _up(on, at + Vector2.from_angle(ang) * ln * 0.5))

	# A half-round stem along drawn places; widths one each (or one for all).
	func vine(name: String, on: Callable, pts: Array, widths: Array, h: float, col: Color, closed := false, sink := 0.014) -> void:
		var ps := []
		var us := []
		var m := pts.size()
		for i in m + (1 if closed else 0):
			var ii := i % m
			var nx: Vector2 = pts[(ii + 1) % m] if closed else pts[mini(ii + 1, m - 1)]
			var pv: Vector2 = pts[(ii - 1 + m) % m] if closed else pts[maxi(ii - 1, 0)]
			var w: float = widths[mini(ii, widths.size() - 1)]
			var x := (nx - pv).normalized().orthogonal() * w
			var p: Vector2 = pts[ii]
			var k := clampf(w / float(widths.max()), 0.0, 1.0)
			ps.append(PackedVector3Array([on.call(p - x, -sink), on.call(p, lerpf(-sink, h, k)), on.call(p + x, -sink)]))
			us.append(PackedVector2Array([Vector2(0, i), Vector2(0.5, i), Vector2(1, i)]))
		sheet(name, ps, us, col, _up(on, pts[m / 2]))

	func ring(name: String, on: Callable, c: Vector2, r: float, w: float, h: float, segs: int, col: Color, sink := 0.014) -> void:
		var pts := []
		for i in segs:
			pts.append(c + Vector2.from_angle(TAU * i / segs) * r)
		vine(name, on, pts, [w], h, col, true, sink)

	# A round boss. flat: a disc standing h off the surface (a pane), UV its middle at 0 and its rim 1 away.
	func boss(name: String, on: Callable, c: Vector2, r: float, h: float, segs: int, col: Color, flat := false, sink := 0.014) -> void:
		var d := b(name)
		var up := _up(on, c)
		var mid := d.put(on.call(c, h), up, col, Vector2.ZERO)
		var rows := [[1.0, h]] if flat else [[0.62, h * 0.75], [1.0, -sink]]
		for e: Array in rows:
			for j in segs + 1:
				var q := Vector2.from_angle(TAU * j / segs)
				var p: Vector3 = on.call(c + q * r * float(e[0]), float(e[1]))
				var out := (p - (on.call(c, e[1]) as Vector3)).normalized()
				d.put(p, up if flat else (up + out * float(e[0]) * 1.3).normalized(), col, q * float(e[0]))
		for j in segs:
			d.tri(mid, mid + 1 + j, mid + 2 + j)
			if not flat:
				var p := mid + 1 + j
				d.tri(p, p + segs + 1, p + segs + 2)
				d.tri(p, p + segs + 2, p + 1)

	# ------------------------------------------------ solids

	func solid_box(c: Vector3, s: Vector3, bas := Basis()) -> void:
		var x := BoxShape3D.new()
		x.size = s
		shapes.append([x, Transform3D(bas, c)])

	func solid_cyl(c: Vector3, r: float, h: float) -> void:
		var x := CylinderShape3D.new()
		x.radius = r
		x.height = h
		shapes.append([x, Transform3D(Basis(), c)])

	# A round floor, solid by the very flats it is drawn with (`segs`, a multiple of 24, from angle 0): a square in the middle and 24
	# small wedges round it, few corners each, so it is quick to stand on. With a `hole` it is a step: only the ring from there out.
	# Never solid_cyl for anything a thing can stand on: on the engine's cylinder a wide flat foot (a bench, a deck chair) sinks in,
	# down through the ground even (Dec 30).
	func solid_disc(r: float, y0: float, y1: float, segs: int, hole := 0.0) -> void:
		var half := r * sqrt(0.5)
		var per := segs / 24
		for w in 24:
			var ends := PackedVector2Array()
			for i in per + 1:
				var out := Vector2.from_angle(TAU * (w * per + i) / segs)
				ends.append(out * r)
				var inner := hole if hole > 0.0 else half / maxf(absf(out.x), absf(out.y))
				if i % per == 0 and inner < r - 0.001:   # (the square's own corners lie on the rim)
					ends.append(out * inner)
			var pts := PackedVector3Array()
			for y: float in [y0, y1]:
				for q in ends:
					pts.append(Vector3(q.y, y, q.x))
			hull(pts)
		if hole == 0.0:
			solid_box(Vector3(0, (y0 + y1) * 0.5, 0), Vector3(half * 2.0, y1 - y0, half * 2.0))

	func hull(pts: PackedVector3Array) -> void:
		var x := ConvexPolygonShape3D.new()
		x.points = pts
		shapes.append([x, Transform3D()])

	# A ring of n wedges: outline = the four (or more) (r, y) corners of its cross-section. Its flats lie as far inside the round as
	# its corners outside it.
	func solid_ring(n: int, outline: Array, cols := 1) -> void:   # (cols: flats to a wedge, for a closer fit with no more wedges)
		var f := 0.5 + 0.5 / cos(PI / (n * cols))
		for i in n:
			var pts := PackedVector3Array()
			for j in cols + 1:
				var a := TAU * (i + float(j) / cols) / n
				for q: Vector2 in outline:
					pts.append(Vector3(sin(a) * q.x * f, q.y, cos(a) * q.x * f))
			hull(pts)

	# One solid lump turned round the axis: its outline must bulge all the way.
	func solid_turned(n: int, outline: Array) -> void:
		var f := 0.5 + 0.5 / cos(PI / n)
		var pts := PackedVector3Array()
		for i in n:
			var a := TAU * i / n
			for q: Vector2 in outline:
				pts.append(Vector3(sin(a) * q.x * f, q.y, cos(a) * q.x * f))
		hull(pts)


const FEATHER := [0.42, 0.86, 1.0, 0.92, 0.0]
const FLAME := [0.55, 1.0, 0.72, 0.36, 0.0]


# Places along a scroll winding in: from radius r0 at angle a0 round c, `turns` round (minus: the other way), to r1.
static func scroll(c: Vector2, r0: float, r1: float, a0: float, turns: float, n: int) -> Array:
	var out := []
	for i in n:
		var f := float(i) / (n - 1)
		out.append(c + Vector2.from_angle(a0 + TAU * turns * f) * lerpf(r0, r1, pow(f, 0.8)))
	return out


static func bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, n: int) -> Array:
	var out := []
	for i in n:
		out.append(a.bezier_interpolate(b, c, d, float(i) / (n - 1)))
	return out


static func ellipse(r: float, h: float, y0: float, r_top: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var t1 := acos(r_top / r)
	for i in n:
		var t := t1 * i / (n - 1)
		out.append(Vector2(r * cos(t), y0 + h * sin(t)))
	return out
