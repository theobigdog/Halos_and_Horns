# The shapes the resort hotel and its pool are put together from (resort_hotel.gd): walls that follow a rounded plan, arches, windows with
# shutters, railings, awnings, roof tiles, flower boxes and letters. Built on playground.gd's Kit; everything goes into one surface.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const SH = preload("res://scripts/resort_hotel_shaders.gd")
const LT = preload("res://scripts/resort_hotel_letters.gd")
const UP := Vector3.UP


# ---------------------------------------------------------------- plans
# A plan is a rectangle's corner (a, b) blown up by a radius: a point on it is a core point plus its normal times the radius, so one list of
# [core, normal] serves every ring round it, at any distance. Bearings are degrees from the front (+z) toward +x.

static func dir(deg: float) -> Vector3:
	return Vector3(sin(deg_to_rad(deg)), 0.0, cos(deg_to_rad(deg)))


static func run(a: float, b: float, from: float, to: float, step := 10.0, mid := Vector3.ZERO) -> Array:
	var out := []
	var q0 := floori(from / 90.0 + 0.0001)
	var q1 := ceili(to / 90.0 - 0.0001)
	for q in range(q0, q1):
		var core := mid + Vector3(a if posmod(q, 4) < 2 else -a, 0.0, b if posmod(q, 4) in [0, 3] else -b)
		var d0 := maxf(from, q * 90.0)
		var d1 := minf(to, (q + 1) * 90.0)
		var n := maxi(1, ceili((d1 - d0) / step - 0.01))
		for i in n + 1:
			var e := [core, dir(lerpf(d0, d1, float(i) / n))]
			if not out.is_empty() and (out[-1][0] as Vector3).is_equal_approx(e[0]) and (out[-1][1] as Vector3).is_equal_approx(e[1]):
				continue
			out.append(e)
	return out


# All the way round (the last one is the first again).
static func loop(a: float, b: float, step := 10.0, mid := Vector3.ZERO) -> Array:
	var out := run(a, b, 0.0, 360.0, step, mid)
	out.append([out[0][0], out[0][1]])
	return out


static func pts(plan: Array, d: float, y: float) -> Array:
	var out := []
	for e: Array in plan:
		out.append((e[0] as Vector3) + (e[1] as Vector3) * d + UP * y)
	return out


# A place on a wall: x along it (to the right as you look at it), y up, z out. At 0, 90, 180, 270 the middle of the straight.
static func spot(a: float, b: float, d: float, deg: float, y: float) -> Transform3D:
	var n := dir(deg)
	var core := Vector3(a * signf(snappedf(n.x, 0.001)), 0.0, b * signf(snappedf(n.z, 0.001)))
	return Transform3D(Basis(UP.cross(n), UP, n), core + n * d + UP * y)


class K extends PG.Kit:
	var s := SurfaceTool.new()

	func _init() -> void:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)

	func st(_part: String) -> SurfaceTool:
		return s

	# What the next parts are made of.
	func m(mode: int, tag := 0.0) -> void:
		s.set_uv2(Vector2(mode, tag))

	func hull(points: Array) -> void:
		var sh := ConvexPolygonShape3D.new()
		sh.points = PackedVector3Array(points)
		shapes.append([sh, Transform3D()])

	# A plain box, six faces (small or half hidden things).
	func bx(c: Vector3, sz: Vector3, col: Color, bas := Basis()) -> void:
		var h := sz * 0.5
		for i in 3:
			var j := (i + 1) % 3
			var k := (i + 2) % 3
			for sg: float in [-1.0, 1.0]:
				var p := []
				var uv := []
				for ab: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var v := Vector3.ZERO
					v[i] = sg * h[i]
					v[j] = ab.x * h[j]
					v[k] = ab.y * h[k]
					p.append(c + bas * v)
					uv.append(Vector2(v[j], v[k]) if h[j] > h[k] else Vector2(v[k], v[j]))
				grp(s)
				quad(s, p[0], p[1], p[2], p[3], col, bas[i] * sg, uv[0], uv[1], uv[2], uv[3])

	# A profile [[out, y, color?, crisp?, mode?, tag?], ...] carried along a plan. Faces point outward on the way up. UV in meters.
	func band(plan: Array, prof: Array, col := Color.WHITE) -> void:
		var along := [0.0]
		for j in range(1, plan.size()):
			var d := float(prof[0][0])
			along.append(along[-1] + ((plan[j][0] + plan[j][1] * d) as Vector3).distance_to(plan[j - 1][0] + plan[j - 1][1] * d))
		var v := 0.0
		grp(s)
		for i in prof.size() - 1:
			var p: Array = prof[i]
			var q: Array = prof[i + 1]
			if p.size() > 2 and p[2] != null:
				col = p[2]
			if p.size() > 3 and p[3] and i > 0:
				grp(s)
			if p.size() > 4:
				m(p[4], p[5] if p.size() > 5 else 0.0)
			var dd := float(q[0]) - float(p[0])
			var dy := float(q[1]) - float(p[1])
			var l := Vector2(dd, dy).length()
			for j in plan.size() - 1:
				var n: Vector3 = ((plan[j][1] as Vector3) + (plan[j + 1][1] as Vector3)).normalized()
				var a: Vector3 = plan[j][0] + plan[j][1] * float(p[0]) + Vector3.UP * float(p[1])
				var b: Vector3 = plan[j + 1][0] + plan[j + 1][1] * float(p[0]) + Vector3.UP * float(p[1])
				var c: Vector3 = plan[j + 1][0] + plan[j + 1][1] * float(q[0]) + Vector3.UP * float(q[1])
				var d: Vector3 = plan[j][0] + plan[j][1] * float(q[0]) + Vector3.UP * float(q[1])
				quad(s, a, b, c, d, col, n * dy - Vector3.UP * dd, Vector2(along[j], v), Vector2(along[j + 1], v), Vector2(along[j + 1], v + l), Vector2(along[j], v + l))
			v += l

	# A flat floor or ceiling over a convex ring of points.
	func fill(ring: Array, up: float, col: Color) -> void:
		grp(s)
		var c := Vector3.ZERO
		for p: Vector3 in ring:
			c += p
		c /= ring.size()
		for i in ring.size():
			var a: Vector3 = ring[i]
			var b: Vector3 = ring[(i + 1) % ring.size()]
			if a.distance_to(b) > 0.001:
				tri(s, c, a, b, col, Vector3.UP * up, Vector2(c.x, c.z), Vector2(a.x, a.z), Vector2(b.x, b.z))

	# The solids of a wall along a plan: one convex block for each pair of points.
	func wall(plan: Array, d0: float, d1: float, y0: float, y1: float) -> void:
		for j in plan.size() - 1:
			var p := []
			for e: Array in [plan[j], plan[j + 1]]:
				for d: float in [d0, d1]:
					for y: float in [y0, y1]:
						p.append(e[0] + e[1] * d + Vector3.UP * y)
			hull(p)

	# A flat shape (points in meters, xf's x and y) with thickness z0..z1. `keep(a, b)`: false for an edge that needs no side.
	func plate(poly: PackedVector2Array, xf: Transform3D, z0: float, z1: float, col: Color, side: Color, back := true, keep := Callable(), smooth := false) -> void:
		var idx := Geometry2D.triangulate_polygon(poly)
		var z := xf.basis.z.normalized()
		grp(s)
		for i in range(0, idx.size(), 3):
			var t := []
			for k in 3:
				t.append(poly[idx[i + k]])
			tri(s, xf * Vector3(t[0].x, t[0].y, z1), xf * Vector3(t[1].x, t[1].y, z1), xf * Vector3(t[2].x, t[2].y, z1), col, z, t[0], t[1], t[2])
		if back:
			grp(s)
			for i in range(0, idx.size(), 3):
				var t := []
				for k in 3:
					t.append(poly[idx[i + k]])
				tri(s, xf * Vector3(t[0].x, t[0].y, z0), xf * Vector3(t[1].x, t[1].y, z0), xf * Vector3(t[2].x, t[2].y, z0), side, -z, t[0], t[1], t[2])
		var cw := Geometry2D.is_polygon_clockwise(poly)
		grp(s)
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			if keep.is_valid() and not keep.call(a, b):
				continue
			if z1 - z0 < 0.0065:
				break      # (paint)
			var e := b - a
			var n2 := Vector2(e.y, -e.x) * (-1.0 if cw else 1.0)
			if not smooth:
				grp(s)
			quad(s, xf * Vector3(a.x, a.y, z0), xf * Vector3(b.x, b.y, z0), xf * Vector3(b.x, b.y, z1), xf * Vector3(a.x, a.y, z1), side, xf.basis * Vector3(n2.x, n2.y, 0.0), a, b, b, a)

	# A profile [[out from the edge, z, crisp?], ...] carried along a flat path with its normals (an arch's frame).
	func frame(path: Array, prof: Array, xf: Transform3D, col: Color) -> void:
		grp(s)
		var at := func(j: int, i: int) -> Vector3:
			var p: Vector2 = path[j][0] + path[j][1] * float(prof[i][0])
			return xf * Vector3(p.x, p.y, float(prof[i][1]))
		var along := 0.0
		for i in prof.size() - 1:
			if prof[i].size() > 2 and prof[i][2]:
				grp(s)
			var de := float(prof[i + 1][0]) - float(prof[i][0])
			var dz := float(prof[i + 1][1]) - float(prof[i][1])
			along = 0.0
			for j in path.size() - 1:
				var nn: Vector2 = ((path[j][1] as Vector2) + (path[j + 1][1] as Vector2)).normalized()
				var l := (path[j][0] as Vector2).distance_to(path[j + 1][0])
				if l < 0.0005:
					continue
				var a: Vector3 = at.call(j, i)
				var b: Vector3 = at.call(j + 1, i)
				quad(s, a, b, at.call(j + 1, i + 1), at.call(j, i + 1), col, xf.basis * Vector3(-nn.x * dz, -nn.y * dz, de),
						Vector2(along, i * 0.05), Vector2(along + l, i * 0.05), Vector2(along + l, (i + 1) * 0.05), Vector2(along, (i + 1) * 0.05))
				along += l

	# A round bar whose radius changes along the way.
	func taper(path: Array, radii: Array, col: Color, n := 8) -> void:
		var rings := []
		var side := Vector3.ZERO
		var c := path.size()
		var along := [0.0]
		for i in c:
			var t: Vector3 = ((path[mini(i + 1, c - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
			if i == 0:
				side = t.cross(Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT).normalized()
			else:
				side = (side - t * side.dot(t)).normalized()
				along.append(along[-1] + (path[i] as Vector3).distance_to(path[i - 1]))
			var up := t.cross(side)
			var r := []
			for j in n + 1:
				var a := TAU * j / n
				r.append((path[i] as Vector3) + (side * cos(a) + up * sin(a)) * float(radii[i]))
			rings.append(r)
		grp(s)
		for i in c - 1:
			var mid := ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
			for j in n:
				var u0 := float(j) / n
				var u1 := float(j + 1) / n
				var out: Vector3 = (rings[i][j] + rings[i][j + 1]) * 0.5 - (path[i] as Vector3)
				if float(radii[i]) < 0.002:
					out = (rings[i + 1][j] + rings[i + 1][j + 1]) * 0.5 - (path[i + 1] as Vector3)
				if float(radii[i + 1]) < 0.002:
					tri(s, rings[i][j], rings[i][j + 1], path[i + 1], col, out, Vector2(u0, along[i]), Vector2(u1, along[i]), Vector2(u0, along[i + 1]))
				elif float(radii[i]) < 0.002:
					tri(s, path[i], rings[i + 1][j], rings[i + 1][j + 1], col, out, Vector2(u0, along[i]), Vector2(u0, along[i + 1]), Vector2(u1, along[i + 1]))
				else:
					quad(s, rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1], col, out, Vector2(u0, along[i]), Vector2(u0, along[i + 1]), Vector2(u1, along[i + 1]), Vector2(u1, along[i]))
		for e: int in [0, c - 1]:
			if float(radii[e]) < 0.002:
				continue
			grp(s)
			var out: Vector3 = (path[0] - path[1]) if e == 0 else (path[c - 1] - path[c - 2])
			for j in n:
				tri(s, path[e], rings[e][j], rings[e][j + 1], col, out)

	# ------------------------------------------------------------ building parts

	# The opening of an arch: jambs from y0 to ys, half an ellipse above; [point, normal away from the opening], left foot to right foot.
	static func arch(hw: float, y0: float, ys: float, rise: float, n := 12) -> Array:
		var out := [[Vector2(-hw, y0), Vector2.LEFT]]
		for i in n + 1:
			var a := PI - PI * i / n
			out.append([Vector2(cos(a) * hw, ys + sin(a) * rise), Vector2(cos(a) / hw, sin(a) / rise).normalized()])
		out.append([Vector2(hw, y0), Vector2.RIGHT])
		return out

	# One face of a wall with that opening in it, at depth z, 2 * half wide, looking out along z * way.
	func arch_face(xf: Transform3D, path: Array, half: float, y0: float, y1: float, z: float, way: float, col: Color) -> void:
		var o := xf.basis.z * way
		var at := func(x: float, y: float) -> Vector3: return xf * Vector3(x, y, z)
		grp(s)
		for sg: float in [-1.0, 1.0]:
			var i := 1 if sg < 0.0 else path.size() - 2
			var hw: float = absf(path[i][0].x)
			var ys: float = path[i][0].y
			var r := [Vector2(sg * half, y1), Vector2(sg * half, y0), Vector2(sg * hw, y0), Vector2(sg * hw, ys), Vector2(sg * hw, y1)]
			for k in range(1, 4):
				tri(s, at.call(r[0].x, r[0].y), at.call(r[k].x, r[k].y), at.call(r[k + 1].x, r[k + 1].y), col, o, r[0], r[k], r[k + 1])
		for i in range(1, path.size() - 2):
			var a: Vector2 = path[i][0]
			var b: Vector2 = path[i + 1][0]
			quad(s, at.call(a.x, a.y), at.call(b.x, b.y), at.call(b.x, y1), at.call(a.x, y1), col, o, a, b, Vector2(b.x, y1), Vector2(a.x, y1))

	func reveal(xf: Transform3D, path: Array, z0: float, z1: float, col: Color) -> void:
		grp(s)
		for i in path.size() - 1:
			var a: Vector2 = path[i][0]
			var b: Vector2 = path[i + 1][0]
			var n: Vector2 = -((path[i][1] as Vector2) + (path[i + 1][1] as Vector2))
			quad(s, xf * Vector3(a.x, a.y, z0), xf * Vector3(b.x, b.y, z0), xf * Vector3(b.x, b.y, z1), xf * Vector3(a.x, a.y, z1), col, xf.basis * Vector3(n.x, n.y, 0.0),
					Vector2(z0, a.y), Vector2(z0, b.y), Vector2(z1, b.y), Vector2(z1, a.y))

	# The solids of a wall with an arch in it.
	func arch_wall(xf: Transform3D, path: Array, half: float, y0: float, y1: float, z0: float, z1: float) -> void:
		var hw: float = absf(path[1][0].x)
		for sg: float in [-1.0, 1.0]:
			var p := []
			for x: float in [hw, half]:
				for y: float in [y0, y1]:
					for z: float in [z0, z1]:
						p.append(xf * Vector3(sg * x, y, z))
			hull(p)
		var i := 1
		while i < path.size() - 2:
			var j := mini(i + 2, path.size() - 2)
			var p := []
			for k in range(i, j + 1):
				for z: float in [z0, z1]:
					p.append(xf * Vector3(path[k][0].x, path[k][0].y, z))
					p.append(xf * Vector3(path[k][0].x, y1, z))
			hull(p)
			i = j

	# An arched window on a wall that curves away with radius `bend` (0: flat): xf at its sill's middle on the wall, looking out.
	# c = {pane, sash, trim, sill, shutter}. shut: 0 none, 1 open shutters.
	func window(xf: Transform3D, hw: float, h: float, rise: float, c: Dictionary, bend := 0.0, shut := 1, n := 8) -> void:
		var path := arch(hw, 0.0, h, rise, n)
		var tall := h + rise
		m(SH.PANE)
		grp(s)
		var o := xf.basis.z
		var mid := Vector2(0.0, h * 0.6)
		for i in path.size():
			var a: Vector2 = path[i][0]
			var b: Vector2 = path[(i + 1) % path.size()][0]
			tri(s, xf * Vector3(mid.x, mid.y, 0.03), xf * Vector3(a.x, a.y, 0.03), xf * Vector3(b.x, b.y, 0.03), c["pane"], o,
					Vector2(0.5, mid.y / tall), Vector2(0.5 + a.x * 0.5 / hw, a.y / tall), Vector2(0.5 + b.x * 0.5 / hw, b.y / tall))
		var sash := []
		for e: Array in path:
			sash.append([e[0], e[1]])
		m(SH.PAINT)
		frame(sash, [[-0.055, 0.03], [-0.055, 0.065], [0.0, 0.072, true]], xf, c["sash"])
		bx(xf * Vector3(0.0, tall * 0.5 - 0.01, 0.045), Vector3(0.036, tall - 0.05, 0.034), c["sash"], xf.basis)
		bx(xf * Vector3(0.0, h, 0.043), Vector3(hw * 2.0 - 0.06, 0.036, 0.03), c["sash"], xf.basis)
		bx(xf * Vector3(0.0, h * 0.48, 0.042), Vector3(hw * 2.0 - 0.06, 0.028, 0.028), c["sash"], xf.basis)
		m(c.get("trim_mode", SH.TERRA))
		var back := -0.05 - (bend - sqrt(maxf(bend * bend - pow(hw + 0.13, 2.0), 0.0)) if bend > 0.0 else 0.0)
		frame(path, [[0.0, 0.03], [0.0, 0.12], [0.1, 0.12, true], [0.13, 0.085], [0.13, back, true]], xf, c["trim"])
		m(SH.STONE)
		bx(xf * Vector3(0.0, -0.045, 0.06), Vector3(hw * 2.0 + 0.42, 0.09, 0.26), c["sill"], xf.basis)
		if shut == 0:
			return
		var off := func(x: float) -> float: return -(bend - sqrt(maxf(bend * bend - x * x, 0.0))) if bend > 0.0 else 0.0
		var sw := hw * 0.92
		for sg: float in [-1.0, 1.0]:
			var x0 := hw + 0.145
			var a := xf * Vector3(sg * x0, 0.03, float(off.call(x0)) + 0.055)
			var b := xf * Vector3(sg * (x0 + sw), 0.03, float(off.call(x0 + sw)) + 0.055)
			var ux := (b - a).normalized()
			var nz := ux.cross(UP) if sg > 0.0 else UP.cross(ux)
			var bas := Basis(ux, UP, nz)
			var poly := PackedVector2Array([Vector2(0, 0), Vector2(sw, 0), Vector2(sw, h + rise * 0.96)])
			for i in range(1, 5):
				var t := PI * 0.5 * i / 4.0
				poly.append(Vector2(sw - sin(t) * sw, h - 0.02 + cos(t) * rise * 0.96))
			m(SH.LOUVER)
			_leaf(poly, Transform3D(bas, a), sw, c["shutter"])

	func _leaf(poly: PackedVector2Array, xf: Transform3D, sw: float, col: Color) -> void:
		var idx := Geometry2D.triangulate_polygon(poly)
		grp(s)
		for i in range(0, idx.size(), 3):
			var a := poly[idx[i]]
			var b := poly[idx[i + 1]]
			var c := poly[idx[i + 2]]
			tri(s, xf * Vector3(a.x, a.y, 0.045), xf * Vector3(b.x, b.y, 0.045), xf * Vector3(c.x, c.y, 0.045), col, xf.basis.z,
					Vector2(a.x / sw, a.y), Vector2(b.x / sw, b.y), Vector2(c.x / sw, c.y))
		m(SH.PAINT)
		var cw := Geometry2D.is_polygon_clockwise(poly)
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var e := (b - a) * (-1.0 if cw else 1.0)
			grp(s)
			quad(s, xf * Vector3(a.x, a.y, -0.05), xf * Vector3(b.x, b.y, -0.05), xf * Vector3(b.x, b.y, 0.045), xf * Vector3(a.x, a.y, 0.045), col.darkened(0.08), xf.basis * Vector3(e.y, -e.x, 0.0))

	# A wooden railing along points on the floor (evenly close together where it bends): posts, two rails, turned balusters. Solid, 0.95 m.
	func rail(path: Array, wood: Color, cap: Color, first := true, last := true, gap := 0.225, posts := 1.25) -> void:
		var at := [0.0]
		for i in range(1, path.size()):
			var d: Vector3 = path[i] - path[i - 1]
			at.append(at[-1] + Vector2(d.x, d.z).length())
		var total: float = at[-1]
		var where := func(t: float) -> Array:
			for i in range(1, path.size()):
				if t <= float(at[i]) + 0.0001 or i == path.size() - 1:
					var f := clampf((t - float(at[i - 1])) / maxf(float(at[i]) - float(at[i - 1]), 0.0001), 0.0, 1.0)
					var d: Vector3 = path[i] - path[i - 1]
					return [(path[i - 1] as Vector3).lerp(path[i], f), Vector3(d.x, 0.0, d.z).normalized()]
			return []
		var ups := []
		for p in path:
			ups.append(UP)
		m(SH.WOOD)
		grain_on = false
		sweep(s, [Vector2(-0.055, 0.88), Vector2(0.055, 0.88), Vector2(0.06, 0.915), Vector2(0.032, 0.945), Vector2(-0.032, 0.945), Vector2(-0.06, 0.915)], path, ups, wood)
		sweep(s, [Vector2(-0.032, 0.085), Vector2(0.032, 0.085), Vector2(0.032, 0.13), Vector2(-0.032, 0.13)], path, ups, wood.darkened(0.08))
		var np := maxi(1, roundi(total / posts))
		for i in np + 1:
			if (i == 0 and not first) or (i == np and not last):
				continue
			var w: Array = where.call(total * i / np)
			var bas := Basis(w[1], UP, (w[1] as Vector3).cross(UP))
			bx(w[0] + UP * 0.5, Vector3(0.1, 1.0, 0.1), wood.lightened(0.05), bas)
			m(SH.PAINT)
			lathe(s, [[0.03, 0.99, cap], [0.06, 1.035], [0.0, 1.1]], 6, w[0])
			m(SH.WOOD)
		m(SH.TURNED)
		for i in np:
			var t0 := total * i / np + 0.05
			var t1 := total * (i + 1) / np - 0.05
			var nb := maxi(1, roundi((t1 - t0) / gap) - 1)
			for k in nb:
				var w: Array = where.call(lerpf(t0, t1, (k + 1.0) / (nb + 1.0)))
				lathe(s, [[0.017, 0.11, wood.lightened(0.1)], [0.036, 0.36], [0.017, 0.9]], 5, w[0])
		for i in path.size() - 1:
			var d: Vector3 = path[i + 1] - path[i]
			var sd := Vector3(d.z, 0.0, -d.x).normalized() * 0.055
			var p := []
			for e: Vector3 in [path[i], path[i + 1]]:
				for sg: float in [-1.0, 1.0]:
					p.append(e + sd * sg - UP * 0.02)
					p.append(e + sd * sg + UP * 0.95)
			hull(p)

	# A striped awning: its edge along the wall and its outer edge, point by point (a stripe between each two), a scalloped valance under it.
	func awning(top: Array, low: Array, ca: Color, cb: Color, drop := 0.2) -> void:
		m(SH.CLOTH)
		var n := top.size() - 1
		var th := 0.02
		for i in n:
			var c := ca if i % 2 == 0 else cb
			var a: Vector3 = top[i]
			var b: Vector3 = top[i + 1]
			var d: Vector3 = low[i]
			var e: Vector3 = low[i + 1]
			var up := (b - a).cross(d - a).normalized()
			if up.y < 0.0:
				up = -up
			grp(s)
			quad(s, a, b, e, d, c, up)
			grp(s)
			var out := Vector3(d.x + e.x - a.x - b.x, 0.0, d.z + e.z - a.z - b.z).normalized()
			quad(s, a - up * th, b - up * th, e - out * 0.005, d - out * 0.005, c.darkened(0.1), -up)
			for f: Array in [[0.0, 1.0], [-0.005, -1.0]]:
				grp(s)
				var o := out * float(f[0])
				var p := [d + o]
				for k in 6:
					var t := k / 5.0
					p.append(d.lerp(e, t) + o - UP * (drop * (0.55 + 0.45 * sin(PI * t))))
				p.append(e + o)
				for k in range(1, p.size() - 1):
					tri(s, p[0], p[k], p[k + 1], c if f[1] > 0.0 else c.darkened(0.1), out * float(f[1]))
		# the two ends
		for i: int in [0, n]:
			var a: Vector3 = top[i]
			var d: Vector3 = low[i]
			var o: Vector3 = ((top[0] - top[1]) if i == 0 else (top[n] - top[n - 1])).normalized()
			var w := Vector3(a.x, d.y, a.z).lerp(d, 0.02)
			var c := ca if (i == 0 or n % 2 == 1) else cb
			grp(s)
			tri(s, a, d, w, c, o)
			grp(s)
			tri(s, a - o * 0.004, d - o * 0.004, w - o * 0.004, c.darkened(0.1), -o)
			grp(s)
			quad(s, d, w, w - o * 0.004, d - o * 0.004, c.darkened(0.1), -UP)
		var step := 3
		var i0 := 0
		while i0 < n:
			var i1 := mini(i0 + step, n)
			var p := []
			for i: int in [i0, i1]:
				p.append(top[i])
				p.append(top[i] - UP * 0.06)
				p.append(low[i])
				p.append(low[i] - UP * 0.1)
			hull(p)
			i0 = i1

	# A skirt of half-round roof tiles round a plan: from (d0, y0) at the wall down to (d1, y1) at the eave.
	func tiles(a: float, b: float, d0: float, y0: float, d1: float, y1: float, wide: float, col: Color) -> void:
		var dm := (d0 + d1) * 0.5
		var arc_l := PI * 0.5 * dm
		var parts := [[a, 0], [arc_l, 1], [b * 2.0, 0], [arc_l, 1], [a * 2.0, 0], [arc_l, 1], [b * 2.0, 0], [arc_l, 1], [a, 0]]
		var total := 0.0
		for e: Array in parts:
			total += e[0]
		var n := roundi(total / wide)
		var at := func(t: float) -> Array:   # (a length along the ring -> core, normal)
			var d := fposmod(t, total)
			var deg := 0.0
			var core := Vector3(0.0, 0.0, b)
			var walk := [Vector3(a, 0, b), Vector3(a, 0, b), Vector3(a, 0, -b), Vector3(a, 0, -b), Vector3(-a, 0, -b), Vector3(-a, 0, -b), Vector3(-a, 0, b), Vector3(-a, 0, b), Vector3(0, 0, b)]
			for i in parts.size():
				var l: float = parts[i][0]
				if d <= l or i == parts.size() - 1:
					var f := d / maxf(l, 0.0001)
					if parts[i][1] == 1:
						return [walk[i], _dir(deg + 90.0 * f)]
					return [core.lerp(walk[i], f), _dir(deg)]
				d -= l
				if parts[i][1] == 1:
					deg += 90.0
				core = walk[i]
			return []
		var slope := Vector2(d1 - d0, y1 - y0)
		var ln := slope.length()
		var up2 := Vector2(-slope.y, slope.x).normalized()   # (out of the slope: outward and up)
		if up2.y < 0.0:
			up2 = -up2
		for j in n:
			var hs := absf(sin(j * 12.9898) * 43758.5453)
			var tint := col.lightened(fmod(hs, 1.0) * 0.12).darkened(fmod(hs * 7.1, 1.0) * 0.12)
			m(SH.BARREL, float(j % 13))
			grp(s)
			var tops := []
			var lows := []
			for k in 4:
				var f := k / 3.0
				var e: Array = at.call((j + f) / n * total)
				var bump := sin(PI * f) * 0.082
				var p0 := Vector2(d0, y0) + up2 * bump
				var p1 := Vector2(d1, y1) + up2 * bump
				tops.append((e[0] as Vector3) + (e[1] as Vector3) * p0.x + UP * p0.y)
				lows.append((e[0] as Vector3) + (e[1] as Vector3) * p1.x + UP * p1.y)
			var e2: Array = at.call((j + 0.5) / n * total)
			var out: Vector3 = (e2[1] as Vector3) * up2.x + UP * up2.y
			for k in 3:
				quad(s, tops[k], tops[k + 1], lows[k + 1], lows[k], tint, out, Vector2(k * 0.25, 0.0), Vector2(k * 0.25 + 0.25, 0.0), Vector2(k * 0.25 + 0.25, ln), Vector2(k * 0.25, ln))
			m(SH.TERRA)
			grp(s)
			for k in 2:
				tri(s, lows[0], lows[k + 1], lows[k + 2], tint.darkened(0.45), (e2[1] as Vector3))
			grp(s)
			for k in 2:
				tri(s, tops[0], tops[k + 1], tops[k + 2], tint, -(e2[1] as Vector3))

	static func _dir(deg: float) -> Vector3:
		return Vector3(sin(deg_to_rad(deg)), 0.0, cos(deg_to_rad(deg)))

	# A box of flowers, `len` long, xf its bottom's middle at the back.
	func flowers(xf: Transform3D, len: float, box: Color, seed: int, blooms: Array, green: Color, wood := true) -> void:
		m(SH.WOOD if wood else SH.TERRA)
		board(s, xf * Vector3(0.0, 0.1, 0.11), Vector3(len, 0.2, 0.22), box, xf.basis, 0.015)
		box_shape(xf * Vector3(0.0, 0.15, 0.11), Vector3(len, 0.3, 0.24), xf.basis)
		m(SH.LEAF)
		var nb := maxi(2, roundi(len / 0.4))
		for i in nb:
			var x := (i + 0.5) / nb - 0.5
			blob(s, xf * Vector3(x * len * 0.96, 0.23, 0.12 + 0.03 * sin(i * 2.4 + seed)), Vector3(len / nb * 0.62, 0.1 + 0.03 * sin(i * 1.7 + seed), 0.13), green, 3, 7, 0.16)
		m(SH.PAINT)
		var nf := roundi(len * 7.0)
		for i in nf:
			var h1 := absf(fmod(sin((i + 1) * 78.233 + seed * 3.1) * 43758.5453, 1.0))
			var h2 := absf(fmod(sin((i + 1) * 39.425 + seed * 7.7) * 23421.631, 1.0))
			var x := ((i + 0.5) / nf - 0.5) * 0.96
			var z := lerpf(-0.02, 0.27, h1)
			var y := 0.27 + 0.08 * sin(PI * clampf(z / 0.26, 0.0, 1.0)) - (0.1 if z > 0.2 else 0.0) + 0.02 * h2
			blob(s, xf * Vector3(x * len, y, z), Vector3(0.05, 0.036, 0.05) * (0.8 + 0.5 * h2), blooms[int(h2 * 97.0) % blooms.size()], 2, 6, 0.25)

	# A climbing plant up a wall: `at(u, v)` gives a point on it and the way out of it; stems from the foot, leaves and blossom in heaps.
	func vine(at: Callable, spots: Array, green: Color, bloom: Color) -> void:
		m(SH.TURNED)
		for l: Array in [[Vector2(0.0, 0.0), Vector2(0.12, 0.45), Vector2(-0.05, 1.0), Vector2(0.14, 1.6), Vector2(-0.24, 2.35)], [Vector2(0.1, 0.0), Vector2(0.3, 0.5), Vector2(0.62, 0.95), Vector2(0.8, 1.35)], [Vector2(0.05, 1.2), Vector2(0.38, 1.6), Vector2(0.2, 2.2)]]:
			var path := []
			var fat := []
			for n in l.size():
				var w: Array = at.call(l[n])
				path.append((w[0] as Vector3) + (w[1] as Vector3) * 0.03)
				fat.append(0.036 - 0.026 * n / (l.size() - 1.0))
			taper(path, fat, Color(0.42, 0.3, 0.2), 5)
		m(SH.LEAF)
		for i in spots.size():
			var e: Array = spots[i]
			var sz: float = e[2]
			for q in 10:      # (folded leaves in a loose rosette, each a closed little wedge)
				var a := q * 2.4 + i * 1.3
				var d := sz * 1.15 * sqrt((q + 0.4) / 10.0)
				var w: Array = at.call(Vector2(e[0] + cos(a) * d, maxf(e[1] + sin(a) * d, 0.2)))
				var n: Vector3 = w[1]
				var side := UP.cross(n).normalized()
				var lift := 0.06 + 0.1 * (1.0 - d / (sz * 1.15)) + 0.012 * (q % 3)
				var run_ := (side * cos(a) + UP * (sin(a) - 0.25) + n * (0.5 + 0.2 * (q % 2))).normalized()
				var over := run_.cross(side * -sin(a) + UP * cos(a)).normalized()
				if over.dot(n) < 0.0:
					over = -over
				var wide := over.cross(run_)
				var ln := 0.2 + 0.05 * sin(i * 1.7 + q * 2.1)
				var o := (w[0] as Vector3) + n * lift
				var tip := o + run_ * ln
				var l1 := o + run_ * ln * 0.45 + wide * ln * 0.4 - over * 0.04
				var r1 := o + run_ * ln * 0.45 - wide * ln * 0.4 - over * 0.04
				var is_leaf := i % 3 == 1 or (q == 9 and i % 2 == 0)
				var tint := (green if is_leaf else bloom).lightened(0.16 * ((q * 3 + i) % 4) / 3.0)
				s.set_smooth_group(-1)
				var mid := (o + tip + l1 + r1) * 0.25
				tri(s, o, tip, l1, tint, (o + tip + l1) / 3.0 - mid)
				tri(s, o, tip, r1, tint, (o + tip + r1) / 3.0 - mid)
				tri(s, o, l1, r1, tint.darkened(0.2), (o + l1 + r1) / 3.0 - mid)
				tri(s, tip, l1, r1, tint.darkened(0.1), (tip + l1 + r1) / 3.0 - mid)

	# ------------------------------------------------------------ letters

	# Words standing on a line (h: the capitals' height), xf at the middle of their foot. Two layers if `face` is given: a fat back, a slimmer front.
	func words(text: String, xf: Transform3D, h: float, r: float, thick: float, col: Color, face = null, gap := 0.16, back := true, fine := 26.0) -> float:
		var sc := h / (1.0 + r * 2.0)
		var wide := -gap
		for ch in text:
			wide += (0.42 if ch == " " else float(LT.W[ch]) + r * 2.0) + gap
		var x := -wide * 0.5
		for ch in text:
			if ch == " ":
				x += 0.42 + gap
				continue
			var g := Transform3D(xf.basis.scaled_local(Vector3(sc, sc, 1.0)), xf * Vector3((x + r) * sc, r * sc, 0.0))
			_letter(ch, r, g, 0.0, thick, col, col.darkened(0.12), back, fine)
			if face != null:
				_letter(ch, r * 0.5, g, thick, thick * 1.3, face, (face as Color).darkened(0.15), false, fine)
			x += float(LT.W[ch]) + r * 2.0 + gap
		return wide * sc

	func _letter(ch: String, r: float, xf: Transform3D, z0: float, z1: float, col: Color, side: Color, back: bool, fine: float) -> void:
		var g: Array = LT.glyph(ch, r, fine)
		var cut: float = g[1]
		var keep := func(a: Vector2, b: Vector2) -> bool: return absf(a.x - cut) > 0.0005 or absf(b.x - cut) > 0.0005
		for poly: PackedVector2Array in g[0]:
			plate(poly, xf, z0, z1, col, side, back, keep, false)

	# (the Kit's own, with the grain running along)
	func sweep(st2: SurfaceTool, prof: Array, path: Array, ups: Array, col: Color, caps := true) -> void:
		var rings := []
		var fr := []
		var along := [0.0]
		for i in path.size():
			var t: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
			var up: Vector3 = ups[i]      # (kept upright on a slope, as a handrail is)
			var side := up.cross(t).normalized()
			if i > 0:
				along.append(along[-1] + (path[i] as Vector3).distance_to(path[i - 1]))
			fr.append([side, up, t])
			var r := []
			for p: Vector2 in prof:
				r.append((path[i] as Vector3) + side * p.x + up * p.y)
			rings.append(r)
		var v := 0.0
		for k in prof.size():
			var k1 := (k + 1) % prof.size()
			var e: Vector2 = (prof[k1] as Vector2) - (prof[k] as Vector2)
			var n2 := Vector2(e.y, -e.x).normalized()
			grp(st2)
			for i in path.size() - 1:
				quad(st2, rings[i][k], rings[i + 1][k], rings[i + 1][k1], rings[i][k1], col, (fr[i][0] as Vector3) * n2.x + (fr[i][1] as Vector3) * n2.y,
						Vector2(along[i], v), Vector2(along[i + 1], v), Vector2(along[i + 1], v + e.length()), Vector2(along[i], v + e.length()))
			v += e.length()
		if caps:
			var idx := Geometry2D.triangulate_polygon(PackedVector2Array(prof))
			for e in [0, path.size() - 1]:
				grp(st2)
				for t in range(0, idx.size(), 3):
					tri(st2, rings[e][idx[t]], rings[e][idx[t + 1]], rings[e][idx[t + 2]], col, -(fr[e][2] as Vector3) if e == 0 else fr[e][2])
