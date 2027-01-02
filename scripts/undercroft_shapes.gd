# The shapes of the undercroft's pieces (undercroft_pieces.gd).
extends RefCounted

# Openings in a 3 m wall: r half the width, spring where the arch begins, rise how far it goes up from there, ring the wedge stones' length.
const ARCH := {"r": 1.05, "spring": 1.5, "rise": 1.05, "ring": 0.37}
# (at least 0.80 m clear over its middle 0.7 m: a crouched demon, 0.70 m tall and 0.46 wide, gets through, a crouched angel, 1.05 m tall, never)
const CRAWL := {"r": 0.65, "spring": 0.74, "rise": 0.08, "ring": 0.27}
const PORTAL := {"spring": 1.65, "orders": [[0.75, 0.93, 0.21], [0.93, 1.11, 0.355], [1.11, 1.29, 0.5]]}
const VAULT_CROWN := 1.1
const VAULT_TOP := 1.4
# The stair: 14 steps; its foot at +z, its top step level with the floor it leads to.
const STEPS := 14
const STAIR_H := 3.0
const GOING := 0.36
const FOOT_Z := 2.45         # the first riser
const NOSE := 0.03
const STAIR_TOP_Z := FOOT_Z + NOSE - GOING * (STEPS - 1)
const BAL_W := 0.32
const BAL_H := 0.86
const NEWEL := Vector2(2.5, 2.42)
const RECESS := {"z0": -1.55, "z1": -0.75, "h": 0.8, "d": 0.8}   # the hiding hole in each side: along z, how high, how deep


# A point on an opening's arch, `out` metres beyond it: a = 0 at its right foot, PI at its left.
static func on_arch(o: Dictionary, a: float, out: float) -> Vector2:
	var r: float = o["r"]
	var rise: float = o["rise"]
	var n := Vector2(cos(a) / r, sin(a) / rise).normalized()
	return Vector2(cos(a) * r, float(o["spring"]) + sin(a) * rise) + n * out


# How high the vault's underside is, u metres from the middle line of a barrel; and back.
static func vault_up(u: float) -> float:
	return VAULT_CROWN * sqrt(maxf(1.0 - u * u * 0.25, 0.0))


static func vault_in(y: float) -> float:
	return 2.0 * sqrt(maxf(1.0 - pow(y / VAULT_CROWN, 2.0), 0.0))


# The line over the front edges of the steps, and half the stair's width (its outside) at z.
static func stair_line(z: float) -> float:
	return clampf(STAIR_H / STEPS * ((FOOT_Z + NOSE - z) / GOING + 1.0), 0.0, STAIR_H)


static func stair_half(z: float) -> float:
	return 1.8 + 0.85 * pow(clampf(z / FOOT_Z, 0.0, 1.0), 2.2)


static func column_plan(h: float, r: float) -> Dictionary:
	var k := r / 0.575
	return {"foot": 0.46 * k, "cap": h - 0.6 * k, "shaft": r * 0.735, "neck": r * 0.68}


const M = preload("res://scripts/refined_masonry.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const Cobweb = preload("res://scripts/cobweb.gd")

const HEWN := 0.55           # a color's alpha: one rough block (undercroft_shaders.gd)


# Triangles with their own normals: corners as arrays, meshed once.
class Bag:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	var uv := Vector2.ZERO      # what a corner gets that says nothing of its own
	var uv2 := Vector2.ZERO

	# Corners a, b, d with normals; it faces the way they point.
	func tri(a: Vector3, na: Vector3, b: Vector3, nb: Vector3, d: Vector3, nd: Vector3, col: Color) -> void:
		var x := (b - a).cross(d - a)
		if x.length_squared() < 1e-14:
			return
		if x.dot(na + nb + nd) > 0.0:
			v.append_array([a, d, b])
			n.append_array([na, nd, nb])
		else:
			v.append_array([a, b, d])
			n.append_array([na, nb, nd])
		for i in 3:
			c.append(col); u.append(uv); w.append(uv2)

	func quad(a: Vector3, na: Vector3, b: Vector3, nb: Vector3, d: Vector3, nd: Vector3, e: Vector3, ne: Vector3, col: Color) -> void:
		tri(a, na, b, nb, d, nd, col)
		tri(a, na, d, nd, e, ne, col)

	# A flat one, facing `out`.
	func face(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, out: Vector3) -> void:
		var q := (d - a).cross(e - b)
		if q.dot(out) < 0.0:
			q = -q
		q = q.normalized()
		quad(a, q, b, q, d, q, e, q, col)

	# What the older kits build, brought in with its normals.
	func take(st: SurfaceTool, xf := Transform3D.IDENTITY) -> void:
		st.generate_normals()
		st.index()
		var a := st.commit_to_arrays()
		if a[Mesh.ARRAY_VERTEX] == null:
			return
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var cc: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in ix:
			v.append(xf * vv[i]); n.append((xf.basis * nn[i]).normalized()); c.append(cc[i]); u.append(uv); w.append(uv2)

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = u
		arr[Mesh.ARRAY_TEX_UV2] = w
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.index()
		return st.commit()


# Our own throw of the dice: the same on every screen, and it leaves the game's alone.
class Dice:
	var s := 1

	func _init(seed: int) -> void:
		s = (seed * 7919 + 104729) & 0x7fffffff

	func f() -> float:
		s = (s * 1103515245 + 12345) & 0x7fffffff
		return float((s >> 8) & 0xffff) / 65536.0

	func r(a: float, b: float) -> float:
		return lerpf(a, b, f())


# A block's own tone: grays of one quarry, a little warmer or cooler, never another color.
static func tone(t: float, base := 0.0, alpha := HEWN) -> Color:
	var g := M.STONE.lightened(0.2 + base).darkened(0.3 * fposmod(t * 7.13, 1.0))
	var warm := fposmod(t * 3.77, 1.0) - 0.4
	return Color(g.r * (1.0 + 0.05 * warm), g.g, g.b * (1.0 - 0.07 * warm), alpha)


# One stone of a wall seen from one side: the four corners of its bed (the joint's middle, `deep` behind the face), pushed out along
# `out` with its edges taken in by `inset`. The joint to the next one is a groove with no hole in it.
static func cell(b: Bag, q: Array, out: Vector3, inset: float, lift: float, col: Color, tilt := Vector2.ZERO) -> void:
	var mid: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var fc := []
	for i in 4:
		var p: Vector3 = q[i]
		var e0: Vector3 = q[(i + 1) % 4] - p
		var e1: Vector3 = q[(i + 3) % 4] - p
		var k0 := minf(inset, e0.length() * 0.45)
		var k1 := minf(inset, e1.length() * 0.45)
		var tl := tilt.x * (1.0 if i in [1, 2] else -1.0) + tilt.y * (1.0 if i > 1 else -1.0)
		fc.append(p + e0.normalized() * k0 + e1.normalized() * k1 + out * (lift + tl))
	var fn: Vector3 = ((fc[2] as Vector3) - fc[0]).cross((fc[3] as Vector3) - fc[1]).normalized()
	if fn.dot(out) < 0.0:
		fn = -fn
	b.quad(fc[0], fn, fc[1], fn, fc[2], fn, fc[3], fn, col)
	for i in 4:
		var j := (i + 1) % 4
		var side: Vector3 = (((q[i] as Vector3) + q[j]) * 0.5 - mid).normalized()
		var sn: Vector3 = (fn * 0.5 + side).normalized()
		b.quad(q[i], sn, q[j], sn, fc[j], fn, fc[i], fn, col.darkened(0.1))


# A skin over rows x cols of places, smooth but across the rows named in `hard`; wrap: the last column is the first again.
# col: a Color, or one per row of quads. at_uv(i, j) -> Vector2, when it matters.
static func skin(b: Bag, g: Array, col, out: Callable, wrap := false, hard := {}, at_uv := Callable(), uv2s := []) -> void:
	var rows := g.size()
	var cols: int = (g[0] as PackedVector3Array).size()
	var across := func(i: int, j: int) -> Vector3:
		var r: PackedVector3Array = g[i]
		if wrap:
			return r[(j + 1) % (cols - 1)] - r[(j + cols - 2) % (cols - 1)]
		return r[mini(j + 1, cols - 1)] - r[maxi(j - 1, 0)]
	var nrm := func(i: int, j: int, lo: int, hi: int) -> Vector3:
		var up: Vector3 = g[mini(i + 1, hi)][j] - g[maxi(i - 1, lo)][j]
		var ac: Vector3 = across.call(i, j)
		if ac.length_squared() < 1e-12:   # (a row drawn together to a point)
			ac = across.call(i + 1 if i < hi else i - 1, j)
		var m := up.cross(ac).normalized()
		return m if m.dot(out.call(i, j)) >= 0.0 else -m
	var lo := 0
	while lo < rows - 1:
		var hi := lo + 1
		while hi < rows - 1 and not hard.has(hi):
			hi += 1
		var ns := []
		for i in range(lo, hi + 1):
			var line := PackedVector3Array()
			for j in cols:
				line.append(nrm.call(i, j, lo, hi))
			ns.append(line)
		for i in range(lo, hi):
			var cc: Color = col[i] if col is Array else col
			if not uv2s.is_empty():
				b.uv2 = uv2s[i]
			for j in cols - 1:
				var from := b.u.size()
				var pa: Vector3 = g[i][j]
				var pb: Vector3 = g[i][j + 1]
				var pc: Vector3 = g[i + 1][j + 1]
				var pd: Vector3 = g[i + 1][j]
				b.quad(pa, ns[i - lo][j], pb, ns[i - lo][j + 1], pc, ns[i + 1 - lo][j + 1], pd, ns[i + 1 - lo][j], cc)
				if at_uv.is_valid():
					for q in range(from, b.u.size()):
						var p: Vector3 = b.v[q]
						b.u[q] = at_uv.call(i, j) if p == pa else (at_uv.call(i, j + 1) if p == pb else (at_uv.call(i + 1, j + 1) if p == pc else at_uv.call(i + 1, j)))
		lo = hi
	b.uv2 = Vector2.ZERO


# A stone cut to an outline (x, y, going round either way; it must see all its edges from its middle), z0 to z1, the edges of both faces
# taken off by bev. shut: outline edges that lie against another stone. tilt: both faces lean that much, m at the edge.
static func prism(b: Bag, pts: PackedVector2Array, z0: float, z1: float, bev: float, col: Color, xf := Transform3D.IDENTITY, shut := [], tilt := Vector2.ZERO, back := true, front := true) -> void:
	var n := pts.size()
	var mid := Vector2.ZERO
	var area := 0.0
	for i in n:
		mid += pts[i] / n
		area += pts[i].cross(pts[(i + 1) % n])
	var half := 0.0
	for p in pts:
		half = maxf(half, maxf(absf(p.x - mid.x), absf(p.y - mid.y)))
	var en := []     # each edge's way out
	for i in n:
		var e := (pts[(i + 1) % n] - pts[i]).normalized()
		en.append(Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x))
	var inner := PackedVector2Array()
	for i in n:
		var n0: Vector2 = en[(i + n - 1) % n]
		var m: Vector2 = n0 + en[i]
		inner.append(pts[i] - m * bev / maxf(0.35, m.dot(n0)))
	var vn := func(i: int, edge: int) -> Vector3:   # (round where the outline only bends a little)
		var o: Vector2 = en[edge]
		var other: Vector2 = en[(i + n - 1) % n] if edge == i else en[i]
		if o.dot(other) > 0.9:
			o = (o + other).normalized()
		return (xf.basis * Vector3(o.x, o.y, 0)).normalized()
	for side in 2:
		if (side == 0 and not front) or (side == 1 and not back):
			continue
		var s := 1.0 if side == 0 else -1.0
		var zf := z1 if side == 0 else z0
		var zi := z1 - bev if side == 0 else z0 + bev
		var lean := func(p: Vector2) -> float: return zf + s * ((p.x - mid.x) * tilt.x + (p.y - mid.y) * tilt.y) / half
		var fn := (xf.basis * Vector3(-tilt.x / half, -tilt.y / half, s)).normalized()
		var hub := Vector2.ZERO
		for p in inner:
			hub += p / n
		var h3 := xf * Vector3(hub.x, hub.y, lean.call(hub))
		for i in n:
			var j := (i + 1) % n
			var a := xf * Vector3(inner[i].x, inner[i].y, lean.call(inner[i]))
			var d := xf * Vector3(inner[j].x, inner[j].y, lean.call(inner[j]))
			if n > 4:
				b.tri(h3, fn, a, fn, d, fn, col)
			b.quad(xf * Vector3(pts[i].x, pts[i].y, zi), vn.call(i, i), xf * Vector3(pts[j].x, pts[j].y, zi), vn.call(j, i), d, fn, a, fn, col)
		if n <= 4:
			for i in range(1, n - 1):
				b.tri(xf * Vector3(inner[0].x, inner[0].y, lean.call(inner[0])), fn, xf * Vector3(inner[i].x, inner[i].y, lean.call(inner[i])), fn,
						xf * Vector3(inner[i + 1].x, inner[i + 1].y, lean.call(inner[i + 1])), fn, col)
	var za := z0 + bev if back else z0
	var zb := z1 - bev if front else z1
	for i in n:
		if i in shut:
			continue
		var j := (i + 1) % n
		b.quad(xf * Vector3(pts[i].x, pts[i].y, za), vn.call(i, i), xf * Vector3(pts[j].x, pts[j].y, za), vn.call(j, i),
				xf * Vector3(pts[j].x, pts[j].y, zb), vn.call(j, i), xf * Vector3(pts[i].x, pts[i].y, zb), vn.call(i, i), col)


# An outline with its corners cut off by k.
static func cut(pts: PackedVector2Array, k: float, only := []) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		if not only.is_empty() and not i in only:
			out.append(pts[i])
			continue
		var a := pts[(i + n - 1) % n]
		var d := pts[(i + 1) % n]
		out.append(pts[i] + (a - pts[i]).limit_length(k))
		out.append(pts[i] + (d - pts[i]).limit_length(k))
	return out


static func rect(x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(minf(x0, x1), minf(y0, y1)), Vector2(maxf(x0, x1), minf(y0, y1)), Vector2(maxf(x0, x1), maxf(y0, y1)), Vector2(minf(x0, x1), maxf(y0, y1))])


# ---------------------------------------------------------------- the vault

const RIB_W := 0.15          # half a rib's width...
const RIB_D := 0.16          # ...and how far it hangs under the web
const RIB_IN := 0.14         # how far its sides go up into the stone
const COURSES := 17          # of the web, corner to corner


# The angles that cut half an ellipse (a wide, c high; 0 at its top) into `n` stones of one length: n + 1 of them, one stone in the middle.
static func _even(a: float, c: float, n: int) -> Array:
	const FINE := 400
	var s := [0.0]
	for i in FINE:
		var t0 := PI * 0.5 * i / FINE
		var t1 := PI * 0.5 * (i + 1) / FINE
		s.append(float(s[i]) + Vector2(a * sin(t1), c * cos(t1)).distance_to(Vector2(a * sin(t0), c * cos(t0))))
	var out := []
	var half: float = s[FINE]
	for i in n + 1:
		var want := absf(float(i) / n * 2.0 - 1.0) * half
		var k := 0
		while k < FINE - 1 and float(s[k + 1]) < want:
			k += 1
		var an := PI * 0.5 * (k + (want - float(s[k])) / maxf(float(s[k + 1]) - float(s[k]), 1e-9)) / FINE
		out.append(an * (-1.0 if i * 2 < n else 1.0))
	return out


# A rib bent over half an ellipse in the plane of `along` and up, prof its section ([across, down], from one side to the other),
# one stone from each angle to the next, a groove at every joint. The stones are the same counted from either end, so any two
# bays meet, however they are turned. shift moves it sideways. shut_y: a wall on its open side (prof's last point), up to there.
static func _rib(b: Bag, along: Vector3, shift: Vector3, reach: float, angles: Array, prof: Array, seed: int, shut_y := -1.0) -> void:
	var side := along.cross(Vector3.UP)
	var place := func(an: float, across: float, down: float) -> Vector3:
		var nrm := (along * sin(an) / reach + Vector3.UP * cos(an) / VAULT_CROWN).normalized()
		var p: Vector3 = shift + along * reach * sin(an) + Vector3.UP * VAULT_CROWN * cos(an) - nrm * down + side * across
		return Vector3(clampf(p.x, -2.0, 2.0), maxf(p.y, 0.02), clampf(p.z, -2.0, 2.0))
	var n := angles.size() - 1
	var m := prof.size()
	var wall := PackedVector2Array([Vector2(-2.0, shut_y), Vector2(-2.0, 0.262)])   # (its corner blocks close it below that)
	var was := Vector2(-2.0, 0.0)
	for i in n:
		var a0: float = angles[i]
		var a1: float = angles[i + 1]
		var d := Dice.new(seed * 31 + mini(i, n - 1 - i))
		var sw := d.r(-0.004, 0.006)
		var col := tone(d.f(), 0.1)
		var len := absf(sin(a1) - sin(a0)) * reach + absf(cos(a1) - cos(a0)) * VAULT_CROWN
		var g := (a1 - a0) * 0.014 / len
		var rings := []
		for e: Array in [[a0, -0.016], [a0 + g, sw], [a1 - g, sw], [a1, -0.016]]:
			var ring := PackedVector3Array()
			for q: Array in prof:
				var free: bool = q.size() < 3      # (a point on the bay's edge stays on it)
				ring.append(place.call(e[0], float(q[0]) + (signf(float(q[0])) * float(e[1]) * 0.6 if free else 0.0), float(q[1]) + (float(e[1]) if float(q[1]) > 0.0 else 0.0)))
			rings.append(ring)
		var am := (a0 + a1) * 0.5
		var lean := (along * cos(am) * reach - Vector3.UP * sin(am) * VAULT_CROWN).normalized()
		var heart: Vector3 = place.call(am, (float(prof[0][0]) + float(prof[m - 1][0])) * 0.5, 0.0)
		for r in 3:
			for k in m - 1:
				var pa: Vector3 = rings[r][k]
				var pb: Vector3 = rings[r][k + 1]
				var pc: Vector3 = rings[r + 1][k + 1]
				var pd: Vector3 = rings[r + 1][k]
				var out := (pb - pa).cross(lean).normalized()
				if out.dot((pa + pc) * 0.5 - heart) < 0.0:
					out = -out
				var na := (out - lean * 0.8).normalized() if r == 0 else out
				var nd := (out + lean * 0.8).normalized() if r == 2 else out
				b.quad(pa, na, pb, na, pc, nd, pd, nd, col if r == 1 else col.darkened(0.12))
		for r in 4:
			var p := Vector2((rings[r][m - 1] as Vector3).dot(along), rings[r][m - 1].y)
			if (was.y - 0.262) * (p.y - 0.262) < 0.0:
				wall.append(was.lerp(p, (0.262 - was.y) / (p.y - was.y)))
			if p.y > 0.262 and wall[wall.size() - 1].distance_to(p) > 0.0001:
				wall.append(p)
			was = p
	if shut_y > 0.0:
		wall.append_array([Vector2(2.0, 0.262), Vector2(2.0, shut_y)])
		var ix := Geometry2D.triangulate_polygon(wall)
		assert(not ix.is_empty(), "undercroft_shapes: the vault's side doesn't close")
		var o := shift.normalized()
		var at := func(q: int) -> Vector3: return shift + along * wall[q].x + Vector3.UP * wall[q].y
		for q in range(0, ix.size(), 3):
			b.tri(at.call(ix[q]), o, at.call(ix[q + 1]), o, at.call(ix[q + 2]), o, Color(M.DARK, 0.5))


static func _vault(look: int) -> Bag:
	var b := Bag.new()
	var d := Dice.new(77)
	# the web: rough blocks in courses that run from the groins out to the bay's four edges
	var ang := _even(2.0, VAULT_CROWN, COURSES)
	var u1 := 2.0 - RIB_W + 0.03
	for s in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * s)
		for j in COURSES:
			var t := [2.0 * sin(ang[j]), 2.0 * sin(ang[j + 1])]
			var u0 := [minf(absf(t[0]) + 0.1, u1 - 0.02), minf(absf(t[1]) + 0.1, u1 - 0.02)]
			var near := minf(u0[0], u0[1])
			if near > u1 - 0.06:
				continue
			var way := func(an: float) -> Vector3: return -Vector3(0, cos(an) / VAULT_CROWN, sin(an) * 0.5).normalized()
			var out: Vector3 = way.call((float(ang[j]) + float(ang[j + 1])) * 0.5)
			var cuts := [near]       # (where it is cut into blocks, u metres from the middle)
			var at: float = near + d.r(0.24, 0.62)
			while at < u1 - 0.2:
				cuts.append(at)
				at += d.r(0.34, 0.66)
			cuts.append(u1)
			for i in cuts.size() - 1:
				var q := []
				for e: Array in [[0, i], [0, i + 1], [1, i + 1], [1, i]]:
					var u: float = maxf(cuts[e[1]], float(u0[e[0]]) + 0.004 * int(e[1]))
					q.append(turn * (Vector3(u, vault_up(t[e[0]]), t[e[0]]) - (way.call(ang[j + int(e[0])]) as Vector3) * 0.02))
				cell(b, q, turn * out, 0.02, 0.016 + d.r(0.0, 0.026), tone(d.f(), -0.05), Vector2(d.r(-0.007, 0.007), d.r(-0.007, 0.007)))
	# the ribs: across both ways, and half of one along each edge (the next bay has the other half)
	var hw := RIB_W
	var full := [[-hw, -RIB_IN], [-hw, 0.07], [-hw + 0.055, RIB_D], [hw - 0.055, RIB_D], [hw, 0.07], [hw, -RIB_IN]]
	var dg := _even(2.0 * sqrt(2.0), VAULT_CROWN, 15)
	for s: float in [-1.0, 1.0]:
		_rib(b, Vector3(1, 0, s).normalized(), Vector3.ZERO, 2.0 * sqrt(2.0), dg, full, 5 + int(s))
	var eg := _even(2.0, VAULT_CROWN, 13)
	for s in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * s)
		var al := turn * Vector3.BACK
		var sh := turn * Vector3(2, 0, 0)
		var sd := signf(al.cross(Vector3.UP).dot(sh))
		_rib(b, al, sh, 2.0, eg, [[-sd * hw, -RIB_IN], [-sd * hw, 0.07], [-sd * (hw - 0.055), RIB_D], [0.0, RIB_D, true]], 3, VAULT_TOP)
	# where they come together in each corner: a moulded block
	for s in 4:
		_springer(b, Basis(Vector3.UP, PI * 0.5 * s), tone(0.31, 0.12))
	_boss(b, look)
	# the slab over it all
	b.face(Vector3(-2, VAULT_TOP, -2), Vector3(2, VAULT_TOP, -2), Vector3(2, VAULT_TOP, 2), Vector3(-2, VAULT_TOP, 2), Color(M.DARK, 0.5), Vector3.UP)
	return b


# A quarter of the block the ribs spring from, in the corner (2, 2).
static func _springer(b: Bag, turn: Basis, col: Color) -> void:
	var prof := [[0.285, 0.0], [0.3, 0.014], [0.3, 0.085], [0.283, 0.1], [0.262, 0.108], [0.245, 0.135], [0.24, 0.19], [0.12, 0.262]]
	var ring := func(q: float, y: float) -> Array:
		var ch := q * 0.34
		return [turn * Vector3(2.0, y, 2.0 - q), turn * Vector3(2.0 - q + ch, y, 2.0 - q), turn * Vector3(2.0 - q, y, 2.0 - q + ch), turn * Vector3(2.0 - q, y, 2.0)]
	var dir := [turn * Vector3(0, 0, -1), turn * Vector3(-1, 0, -1).normalized(), turn * Vector3(-1, 0, 0)]
	for i in prof.size() - 1:
		var r0: Array = ring.call(prof[i][0], prof[i][1])
		var r1: Array = ring.call(prof[i + 1][0], prof[i + 1][1])
		for k in 3:
			b.face(r0[k], r0[k + 1], r1[k + 1], r1[k], col if i in [1, 5] else col.darkened(0.06),
					(dir[k] as Vector3) * (float(prof[i + 1][1]) - float(prof[i][1])) + Vector3.UP * (float(prof[i][0]) - float(prof[i + 1][0])))
		for e: Array in [[0, turn * Vector3(1, 0, 0)], [3, turn * Vector3(0, 0, 1)]]:   # (its ends, up to where the walls over the edge ribs begin)
			var o: Vector3 = e[1]
			var corner := turn * Vector3(2, 0, 2)
			var hi: Vector3 = r1[e[0]] if i < prof.size() - 2 else (r0[e[0]] as Vector3) + Vector3.UP * 0.072
			b.face(r0[e[0]], hi, corner + Vector3.UP * hi.y, corner + Vector3.UP * float(prof[i][1]), col, o)
	var f: Array = ring.call(prof[0][0], 0.0)
	b.face(f[0], f[1], f[2], f[3], col.darkened(0.1), Vector3.DOWN)
	b.tri(f[0], Vector3.DOWN, f[3], Vector3.DOWN, turn * Vector3(2, 0, 2), Vector3.DOWN, col.darkened(0.1))


# The carved stone in the middle, hanging down: a drum with a roll round its rim, and on it a rosette, a halo with its rays, or horns.
static func _boss(b: Bag, look: int) -> void:
	var y := VAULT_CROWN - RIB_D + 0.05
	var col := tone(0.52, 0.2)
	const N := 32
	var rows := [[0.3, 0.1, 0.0], [0.3, -0.05, 0.0], [0.312, -0.066, 0.0], [0.31, -0.09, 0.0], [0.288, -0.104, 0.0], [0.268, -0.096, 0.0], [0.258, -0.074, 0.0]]   # r, y, how much of the carving
	var carve := func(_r: float, _a: float) -> float: return 0.0
	match look:
		0:   # eight petals round a button
			carve = func(r: float, a: float) -> float:
				if r < 0.062:
					return 0.056 * sqrt(maxf(1.0 - pow(r / 0.07, 2.0), 0.0)) + 0.01
				var t := (r - 0.06) / 0.19
				return (0.012 + 0.042 * sin(clampf(t * 1.1 + 0.12, 0.0, 1.0) * PI)) * pow(cos(a * 8.0) * 0.5 + 0.5, 0.6) * (1.0 if t < 1.0 else 0.0)
			for r: float in [0.245, 0.2, 0.15, 0.1, 0.066, 0.055, 0.03, 0.0]:
				rows.append([r, -0.074, 1.0])
		1:   # rays running in to a ring
			carve = func(r: float, a: float) -> float:
				return 0.026 * (cos(a * 16.0) * 0.5 + 0.5) * smoothstep(0.255, 0.2, r) if r > 0.17 else 0.0
			for r: float in [0.25, 0.215, 0.172, 0.0]:
				rows.append([r, -0.074, 1.0])
		_:
			rows.append([0.0, -0.066, 0.0])
	var g := []
	for e: Array in rows:
		var line := PackedVector3Array()
		for j in N + 1:
			var a := TAU * (j % N) / N
			line.append(Vector3(cos(a) * float(e[0]), y + float(e[1]) - float(e[2]) * float(carve.call(float(e[0]), a)), sin(a) * float(e[0])))
		g.append(line)
	skin(b, g, col, func(i: int, j: int) -> Vector3: return Vector3(cos(TAU * j / N), 0, sin(TAU * j / N)) if i < 3 else Vector3.DOWN, true, {1: true, 6: true})
	if look == 1:   # the halo itself, a thick ring
		var ring := []
		for i in 9:
			var a := TAU * (i % 8) / 8.0
			var line := PackedVector3Array()
			for j in N + 1:
				var c := TAU * (j % N) / N
				var r := 0.128 + cos(a) * 0.036
				line.append(Vector3(cos(c) * r, y - 0.082 + sin(a) * 0.036, sin(c) * r))
			ring.append(line)
		skin(b, ring, tone(0.05, 0.3), func(i: int, j: int) -> Vector3: return Vector3(cos(TAU * j / N) * cos(TAU * i / 8.0), sin(TAU * i / 8.0), sin(TAU * j / N) * cos(TAU * i / 8.0)), true)
	elif look >= 2:   # two horns curling out of one brow, seen from below
		for s: float in [-1.0, 1.0]:
			var pts := []
			for i in 10:
				var t := i / 9.0
				var a := lerpf(-1.15, 1.75, t)
				pts.append([Vector3(s * (0.055 + 0.125 * cos(a) * (1.0 - 0.12 * t)), y - 0.07 - 0.05 * sin(t * PI * 0.7), 0.02 - 0.135 * sin(a)), 0.05 * pow(1.0 - t, 0.7) + 0.004])
			_horn(b, pts, tone(0.05, 0.28))
		var brow := []
		for i in 5:
			var th := PI * 0.5 * i / 4.0
			var line := PackedVector3Array()
			for j in 17:
				var c := TAU * (j % 16) / 16.0
				line.append(Vector3(cos(c) * 0.1 * cos(th), y - 0.066 - sin(th) * 0.05, 0.125 + sin(c) * 0.055 * cos(th)))
			brow.append(line)
		skin(b, brow, tone(0.05, 0.28), func(i: int, j: int) -> Vector3: return Vector3(cos(TAU * j / 16.0), -1.5 * i, sin(TAU * j / 16.0)), true)


# A ringed horn along pts ([place, radius], root to tip).
static func _horn(b: Bag, pts: Array, col: Color, sides := 8, ribs := 0.12) -> void:
	var g := []
	var m := pts.size()
	var x := Vector3.UP
	var mids := []
	for i in m:
		var t: Vector3 = ((pts[mini(i + 1, m - 1)][0] as Vector3) - pts[maxi(i - 1, 0)][0]).normalized()
		x = (x - t * x.dot(t)).normalized()
		var z := t.cross(x)
		var r: float = float(pts[i][1]) * (1.0 + (ribs if i % 2 == 1 and i < m - 2 else 0.0))
		var line := PackedVector3Array()
		for j in sides + 1:
			var a := TAU * (j % sides) / sides
			line.append((pts[i][0] as Vector3) + (x * cos(a) + z * sin(a)) * r)
		g.append(line)
		mids.append(pts[i][0])
	var root := PackedVector3Array()
	var tip := PackedVector3Array()
	for j in sides + 1:
		root.append(pts[0][0])
		tip.append(pts[m - 1][0] + ((pts[m - 1][0] as Vector3) - pts[m - 2][0]).normalized() * float(pts[m - 1][1]))
	g.append(tip)
	mids.append(pts[m - 2][0])
	g.push_front(root)
	mids.push_front(pts[1][0])
	var back: Vector3 = ((pts[0][0] as Vector3) - pts[1][0]) * 0.2
	skin(b, g, col, func(i: int, j: int) -> Vector3: return (g[i][j] as Vector3) - mids[i] + (back if i == 1 else Vector3.ZERO), true, {1: true})


# ---------------------------------------------------------------- columns

# Its base and capital are rolls of stone, the shaft is drums of uneven height, no two quite on one line.
static func _column(h: float, r: float) -> Bag:
	var b := Bag.new()
	const N := 32
	var pl := column_plan(h, r)
	var k := r / 0.575
	var dress := tone(0.05, 0.12, 0.5)
	var rows := []       # [radius, height, hard, color, drum number, 1 = may be chipped]
	var add := func(rr: float, y: float, hard := false, col := dress, drum := 0, chip := 0.0) -> void: rows.append([rr, y, hard, col, drum, chip])
	var roll := func(y0: float, y1: float, r0: float, r1: float, bulge: float) -> void:   # (a roll, and the shadow line over it)
		for i in 5:
			var t := i / 4.0
			add.call(lerpf(r0, r1, t) + bulge * sin(t * PI), lerpf(y0, y1, t), i == 0 or i == 4, dress if i < 4 else dress.darkened(0.3))
	add.call(r * 0.985, 0.0, true)
	add.call(r, 0.02 * k)
	add.call(r, 0.125 * k, true)
	add.call(r * 0.97, 0.145 * k, true, dress.darkened(0.25))
	roll.call(0.15 * k, 0.275 * k, r * 0.93, r * 0.9, 0.042 * k)
	roll.call(0.288 * k, 0.372 * k, r * 0.845, r * 0.82, 0.03 * k)
	add.call(r * 0.795, 0.382 * k, true)
	add.call(r * 0.765, 0.42 * k)
	add.call(float(pl["shaft"]) + 0.012, float(pl["foot"]) - 0.006, true, dress.darkened(0.35))
	# the shaft
	var d := Dice.new(int(h * 10.0) + 3)
	var y0: float = pl["foot"]
	var y1: float = pl["cap"]
	var n := 4 if h < 4.0 else 7
	var hs := []
	var sum := 0.0
	for i in n:
		hs.append(d.r(0.8, 1.25))
		sum += hs[i]
	var y := y0
	for i in n:
		var ye := y + (y1 - y0) * float(hs[i]) / sum
		var ra := lerpf(pl["shaft"], pl["neck"], (y - y0) / (y1 - y0)) + d.r(-0.007, 0.007)
		var rb := lerpf(pl["shaft"], pl["neck"], (ye - y0) / (y1 - y0)) + d.r(-0.007, 0.007)
		var c := tone(d.f(), 0.05, 0.5)
		add.call(ra - 0.016, y, true, c.darkened(0.35), i + 1)
		add.call(ra, y + 0.012, false, c, i + 1, 1.0)
		add.call(lerpf(ra, rb, 0.5) + 0.004, (y + ye) * 0.5, false, c, i + 1)
		add.call(rb, ye - 0.012, false, c.darkened(0.35), i + 1, 1.0)
		y = ye
	# the capital: a bead, three rolls stepping out, a thick slab
	var ny: float = pl["cap"]
	add.call(float(pl["neck"]) - 0.016, ny, true, dress)
	roll.call(ny + 0.004, ny + 0.062 * k, r * 0.7, r * 0.7, 0.022 * k)
	roll.call(ny + 0.075 * k, ny + 0.165 * k, r * 0.725, r * 0.755, 0.03 * k)
	roll.call(ny + 0.178 * k, ny + 0.275 * k, r * 0.79, r * 0.83, 0.032 * k)
	roll.call(ny + 0.288 * k, ny + 0.39 * k, r * 0.87, r * 0.92, 0.034 * k)
	add.call(r * 0.945, ny + 0.4 * k, true)
	add.call(r, ny + 0.43 * k)
	add.call(r, h - 0.03 * k)
	add.call(r * 0.965, h, true)
	var g := []
	var hard := {}
	var cols := []
	var uv2s := []
	var ys := []
	for i in rows.size():
		var e: Array = rows[i]
		var line := PackedVector3Array()
		for j in N + 1:
			var a := TAU * (j % N) / N
			var rr: float = e[0]
			if float(e[5]) > 0.0:   # (corners knocked off along the joints)
				for q in 3:
					var qa := TAU * fposmod(sin((float(e[1]) * 7.3 + q * 3.1)) * 91.7, 1.0)
					rr -= 0.03 * smoothstep(0.24, 0.05, absf(wrapf(a - qa, -PI, PI))) * (1.0 if q < 2 else 0.5)
			line.append(Vector3(cos(a) * rr, e[1], sin(a) * rr))
		g.append(line)
		ys.append(e[1])
		if e[2]:
			hard[i] = true
		cols.append(e[3])
		uv2s.append(Vector2(e[4], 0))
	skin(b, g, cols, func(_i: int, j: int) -> Vector3: return Vector3(cos(TAU * j / N), 0, sin(TAU * j / N)), true, hard,
			func(i: int, j: int) -> Vector2: return Vector2(float(j) / N, ys[i]), uv2s)
	for e: Array in [[0, Vector3.DOWN], [g.size() - 1, Vector3.UP]]:
		for j in N:
			b.tri(Vector3(0, ys[e[0]], 0), e[1], g[e[0]][j], e[1], g[e[0]][j + 1], e[1], dress)
	return b


# ---------------------------------------------------------------- blocks and walls

const CORNERS := 8

# A squared block from its eight corners (bit 1 of the number: right, 2: up, 4: front), every edge worn round by bev.
# skip: faces nobody sees (0 left, 1 right, 2 bottom, 3 top, 4 back, 5 front).
static func block(b: Bag, p: Array, bev: float, col: Color, skip := []) -> void:
	var heart := Vector3.ZERO
	for q: Vector3 in p:
		heart += q / 8.0
	var fv := []      # face -> corner number -> place
	var fnn := []
	for f in 6:
		var ax := f / 2
		var o1 := 1 << ((ax + 1) % 3)
		var o2 := 1 << ((ax + 2) % 3)
		var base := (1 << ax) if f % 2 else 0
		var at := {}
		for i: int in [base, base | o1, base | o1 | o2, base | o2]:
			var c: Vector3 = p[i]
			var e1: Vector3 = p[i ^ o1] - c
			var e2: Vector3 = p[i ^ o2] - c
			at[i] = c + e1.normalized() * minf(bev, e1.length() * 0.4) + e2.normalized() * minf(bev, e2.length() * 0.4)
		fv.append(at)
		var n: Vector3 = ((at[base | o1 | o2] as Vector3) - at[base]).cross((at[base | o2] as Vector3) - at[base | o1]).normalized()
		fnn.append(n if n.dot((at[base] as Vector3) + at[base | o1 | o2] - heart * 2.0) > 0.0 else -n)
		if not f in skip:
			b.quad(at[base], fnn[f], at[base | o1], fnn[f], at[base | o1 | o2], fnn[f], at[base | o2], fnn[f], col)
	var worn := col.darkened(0.06)
	for a0 in 3:
		for a1 in range(a0 + 1, 3):
			var third := 1 << (3 - a0 - a1)
			for s in 4:
				var f0 := a0 * 2 + s % 2
				var f1 := a1 * 2 + s / 2
				if f0 in skip and f1 in skip:
					continue
				var i := (s % 2) * (1 << a0) + (s / 2) * (1 << a1)
				b.quad(fv[f0][i], fnn[f0], fv[f0][i | third], fnn[f0], fv[f1][i | third], fnn[f1], fv[f1][i], fnn[f1], worn)
	for i in CORNERS:
		var fs := [i & 1, 2 + ((i >> 1) & 1), 4 + ((i >> 2) & 1)]
		if not (fs[0] in skip and fs[1] in skip) and not (fs[1] in skip and fs[2] in skip) and not (fs[0] in skip and fs[2] in skip):
			b.tri(fv[fs[0]][i], fnn[fs[0]], fv[fs[1]][i], fnn[fs[1]], fv[fs[2]][i], fnn[fs[2]], worn)


static func corners(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var out := []
	for i in CORNERS:
		out.append(Vector3(x1 if i & 1 else x0, y1 if i & 2 else y0, z1 if i & 4 else z0))
	return out


static func box(b: Bag, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, bev: float, col: Color, skip := []) -> void:
	block(b, corners(minf(x0, x1), maxf(x0, x1), y0, y1, z0, z1), bev, col, skip)


const OAK := Color(0.262, 0.212, 0.168)   # old, smoked, never orange in the firelight


# A piece of timber: size along its own axes (bas), the grain along the one numbered `grain`. For the "oak" material.
static func plank(b: Bag, at: Vector3, size: Vector3, grain: int, col: Color, bas := Basis(), bev := 0.0) -> void:
	var c := corners(-size.x * 0.5, size.x * 0.5, -size.y * 0.5, size.y * 0.5, -size.z * 0.5, size.z * 0.5)
	for i in CORNERS:
		c[i] = at + bas * (c[i] as Vector3)
	var from := b.v.size()
	if bev > 0.0:
		block(b, c, bev, col)
	else:
		for f: Array in [[0, 2, 6, 4], [1, 3, 7, 5], [0, 1, 5, 4], [2, 3, 7, 6], [0, 1, 3, 2], [4, 5, 7, 6]]:
			b.face(c[f[0]], c[f[1]], c[f[2]], c[f[3]], col, ((c[f[0]] as Vector3) + c[f[2]]) * 0.5 - at)
	var own := at.x * 3.1 + at.y * 1.7 + at.z * 2.3
	for k in range(from, b.v.size()):
		var l := (b.v[k] - at) * bas   # (into its own axes)
		b.u[k] = Vector2(l[(grain + 1) % 3] + l[(grain + 2) % 3] + own, l[grain] + own * 1.9)


# A turned part round an upright line at `at`: prof [[radius, height, hard edge?], ...] from its foot up. For the "column" material.
static func turned(b: Bag, at: Vector3, prof: Array, n: int, col: Color, uses := 0) -> void:
	var g := []
	var hard := {}
	var wide := 0.0
	for e: Array in prof:
		wide = maxf(wide, e[0])
	for i in prof.size():
		var line := PackedVector3Array()
		for j in n + 1:
			var a := TAU * (j % n) / n
			line.append(at + Vector3(cos(a) * float(prof[i][0]), prof[i][1], sin(a) * float(prof[i][0])))
		g.append(line)
		if (prof[i] as Array).size() > 2:
			hard[i] = true
	var flag := []
	for i in prof.size():
		flag.append(Vector2(-1, 0))
	skin(b, g, col, func(i: int, j: int) -> Vector3: return Vector3(cos(TAU * j / n), (0.5 if i > prof.size() / 2 else -0.5) if float(prof[i][0]) < 0.001 else 0.0, sin(TAU * j / n)), true, hard,
			func(i: int, j: int) -> Vector2: return Vector2(TAU * wide * j / n + at.x * 3.7 + at.z * 1.3 + uses, at.y + float(prof[i][1])), flag)


# A bar of one section carried along a line of places: `side` the way across at each, prof [[across, up], ...] in the upright plane.
static func carried(b: Bag, way: Array, side: Array, prof: Array, col, shut := true) -> void:
	var m := prof.size()
	var lines := []
	for i in way.size():
		var line := PackedVector3Array()
		for q: Array in prof:
			line.append((way[i] as Vector3) + (side[i] as Vector3) * float(q[0]) + Vector3.UP * float(q[1]))
		lines.append(line)
	var mid := Vector2.ZERO
	for q: Array in prof:
		mid += Vector2(q[0], q[1]) / m
	for k in (m if shut else m - 1):
		var k1 := (k + 1) % m
		var e := Vector2(prof[k1][0], prof[k1][1]) - Vector2(prof[k][0], prof[k][1])
		var o := Vector2(e.y, -e.x).normalized()
		if o.dot((Vector2(prof[k][0], prof[k][1]) + Vector2(prof[k1][0], prof[k1][1])) * 0.5 - mid) < 0.0:
			o = -o
		var ns := []
		for i in way.size():
			var t: Vector3 = ((way[mini(i + 1, way.size() - 1)] as Vector3) - way[maxi(i - 1, 0)]).normalized()
			var n3: Vector3 = (side[i] as Vector3) * o.x + Vector3.UP * o.y
			ns.append((n3 - t * n3.dot(t)).normalized())
		for i in way.size() - 1:
			b.quad(lines[i][k], ns[i], lines[i][k1], ns[i], lines[i + 1][k1], ns[i + 1], lines[i + 1][k], ns[i + 1], col[i] if col is Array else col)


# The dungeon walls' own plinth or coping (a profile [[height, half depth], ...]) from x0 to x1, both faces; ends: closed at x0, x1.
static func band(b: Bag, prof: Array, x0: float, x1: float, ends := [true, true]) -> void:
	for i in prof.size() - 1:
		var p := Vector2(prof[i][0], prof[i][1])
		var q := Vector2(prof[i + 1][0], prof[i + 1][1])
		for s: float in [-1.0, 1.0]:
			b.face(Vector3(x0, p.x, s * p.y), Vector3(x1, p.x, s * p.y), Vector3(x1, q.x, s * q.y), Vector3(x0, q.x, s * q.y), M.DARK, Vector3(0, p.y - q.y, s * (q.x - p.x)))
		for e in 2:
			if ends[e]:
				var x: float = [x0, x1][e]
				b.face(Vector3(x, p.x, -p.y), Vector3(x, p.x, p.y), Vector3(x, q.x, q.y), Vector3(x, q.x, -q.y), M.DARK, Vector3(-1 if e == 0 else 1, 0, 0))
	var t: Array = prof[prof.size() - 1]
	if float(t[0]) > 2.0:
		b.face(Vector3(x0, t[0], -t[1]), Vector3(x1, t[0], -t[1]), Vector3(x1, t[0], t[1]), Vector3(x0, t[0], t[1]), M.DARK.lightened(0.05), Vector3.UP)


# The rest of a wall round an opening that reaches up into its coping: the plinth and coping either side of `x` (hidden in the
# opening's stones there), the waist with a hole, and the coping's upper part over a curve that runs inside the ring (radius r).
static func _wall_round(b: Bag, x_foot: float, x_cope: float, spring: float, r: float) -> void:
	for s in 2:
		var e := [true, false] if s == 0 else [false, true]
		var out: float = [-1.5, 1.5][s]
		band(b, M.FOOT, minf(out, x_foot * signf(out)), maxf(out, x_foot * signf(out)), e)
		band(b, M.COPE, minf(out, x_cope * signf(out)), maxf(out, x_cope * signf(out)), e)
	const N := 8
	for i in N:
		var xs := [lerpf(-x_cope, x_cope, float(i) / N), lerpf(-x_cope, x_cope, float(i + 1) / N)]
		var ys := []
		for x: float in xs:
			ys.append(maxf(spring + sqrt(maxf(r * r - x * x, 0.0)), 2.58))
		for s: float in [-1.0, 1.0]:
			b.face(Vector3(xs[0], ys[0], s * 0.375), Vector3(xs[1], ys[1], s * 0.375), Vector3(xs[1], 2.95, s * 0.375), Vector3(xs[0], 2.95, s * 0.375), M.DARK, Vector3(0, 0, s))
	for s: float in [-1.0, 1.0]:
		b.face(Vector3(-x_cope, 2.95, s * 0.375), Vector3(x_cope, 2.95, s * 0.375), Vector3(x_cope, 3.0, s * 0.34), Vector3(-x_cope, 3.0, s * 0.34), M.DARK, Vector3(0, 0.7, s))
	b.face(Vector3(-x_cope, 3.0, -0.34), Vector3(x_cope, 3.0, -0.34), Vector3(x_cope, 3.0, 0.34), Vector3(-x_cope, 3.0, 0.34), M.DARK.lightened(0.05), Vector3.UP)
	var hole := PackedVector2Array([Vector2(-r, 0.0), Vector2(r, 0.0)])
	for i in 17:
		hole.append(Vector2(cos(PI * i / 16.0), sin(PI * i / 16.0)) * r + Vector2(0, spring))
	_waist(b, hole)


static func _waist(b: Bag, hole: PackedVector2Array) -> void:
	var st: SurfaceTool = P.begin()
	M._pierced(st, -1.5, 1.5, hole)
	b.take(st)


# A wedge stone of a ring round an opening `o` (ARCH and the like), from angle a0 to a1, t metres long.
static func _wedge(o: Dictionary, a0: float, a1: float, t: float, from := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 4:
		out.append(on_arch(o, lerpf(a0, a1, i / 3.0), from))
	out.append(on_arch(o, a1, t))
	out.append(on_arch(o, (a0 + a1) * 0.5, t))
	out.append(on_arch(o, a0, t))
	return out


# ---------------------------------------------------------------- the archway

static func _arch() -> Bag:
	var b := Bag.new()
	var d := Dice.new(11)
	_wall_round(b, 1.2, 0.8, ARCH["spring"], 1.2)
	const N := 11
	for i in N:
		var key := i == N / 2
		var a0 := PI * i / N + (0.0 if i == 0 else 0.03 * sin(i * 2.6))
		var a1 := PI * (i + 1) / N + (0.0 if i == N - 1 else 0.03 * sin((i + 1) * 2.6))
		var t := 0.405 if key else d.r(0.31, 0.385)
		var dp := 0.418 if key else d.r(0.384, 0.4)
		prism(b, cut(_wedge(ARCH, a0, a1, t), 0.022, [4, 6]), -dp, dp, 0.02, tone(d.f(), 0.14 if key else 0.06), Transform3D.IDENTITY, [], Vector2(d.r(-0.006, 0.006), d.r(-0.006, 0.006)))
	for s: float in [-1.0, 1.0]:
		var ys := [0.0, 0.42, 0.76, 1.04, 1.35] if s < 0.0 else [0.0, 0.38, 0.68, 1.05, 1.35]
		for i in 4:
			var w: float = [0.4, 0.29, 0.37, 0.3][i]
			var dp: float = [0.394, 0.372, 0.384, 0.374][i] + d.r(-0.003, 0.003)
			prism(b, cut(rect(s * 1.05, s * (1.05 + w), ys[i], ys[i + 1]), 0.012), -dp, dp, 0.018, tone(d.f(), 0.05), Transform3D.IDENTITY, [], Vector2(d.r(-0.005, 0.005), d.r(-0.005, 0.005)))
		# the square impost the ring stands on: a slab, its lower edge hollowed
		var im := tone(0.4, 0.13)
		var x0 := minf(s * 1.05, s * 1.485)
		var x1 := maxf(s * 1.05, s * 1.485)
		prism(b, rect(s * 1.05, s * 1.46, 1.35, 1.4), -0.4, 0.4, 0.012, im.darkened(0.1))
		prism(b, rect(x0, x1, 1.4, 1.5), -0.43, 0.43, 0.014, im)
	return b


# ---------------------------------------------------------------- the crawl hole

static func _crawl() -> Bag:
	var b := Bag.new()
	var d := Dice.new(23)
	var r: float = CRAWL["r"]
	var sp: float = CRAWL["spring"]
	for s in 2:
		var out: float = [-1.5, 1.5][s]
		band(b, M.FOOT, minf(out, 0.78 * signf(out)), maxf(out, 0.78 * signf(out)), [s == 0, s == 1])
	band(b, M.COPE, -1.5, 1.5)
	_waist(b, PackedVector2Array([Vector2(-0.78, 0.0), Vector2(0.78, 0.0), Vector2(0.78, 0.86), Vector2(0.3, 0.95), Vector2(-0.3, 0.95), Vector2(-0.78, 0.86)]))
	# jambs of two or three stones, rubbed round by all that has squeezed through
	for s: float in [-1.0, 1.0]:
		var ys := [0.0, 0.4, 0.74] if s < 0.0 else [0.0, 0.3, 0.52, 0.74]
		for i in ys.size() - 1:
			var w: float = [0.3, 0.24, 0.29][(i + (0 if s < 0.0 else 1)) % 3]
			var dp := d.r(0.384, 0.396) if i == 0 else d.r(0.36, 0.384)
			prism(b, cut(rect(s * r, s * (r + w), ys[i], ys[i + 1]), 0.02), -dp, dp, 0.032, tone(d.f(), 0.02), Transform3D.IDENTITY, [], Vector2(d.r(-0.007, 0.007), d.r(-0.007, 0.007)))
	# the flat arch: nine wedges, joints drawn to one place under the floor
	const N := 9
	var hub := Vector2(0, -0.75)
	var under := func(x: float) -> float: return sp + float(CRAWL["rise"]) * sqrt(maxf(1.0 - x * x / (r * r), 0.0)) if absf(x) < r else sp
	var foot := []
	for i in N + 1:
		# (the two end stones are broad: their outer sides stand upright)
		var x := lerpf(-0.67, 0.67, float(i - 1) / (N - 2)) + 0.018 * sin(i * 2.3) if i > 0 and i < N else (-0.99 if i == 0 else 0.99)
		foot.append(Vector2(x, under.call(x)))
	for i in N:
		var a: Vector2 = foot[N - 1 - i + 1]
		var c: Vector2 = foot[N - 1 - i]
		var t := d.r(0.24, 0.29) + (0.05 if i == N / 2 else 0.0)
		var up := func(p: Vector2, end: bool) -> Vector2: return p + (Vector2.UP * -t if end else (p - hub).normalized() * t)
		var pts := PackedVector2Array([a])
		for q: float in [0.33, 0.67]:
			var x := lerpf(a.x, c.x, q)
			pts.append(Vector2(x, under.call(x)))
		pts.append(c)
		pts.append(up.call(c, i == N - 1))
		pts.append(up.call(a, i == 0))
		var dp := d.r(0.352, 0.378) + (0.022 if i == N / 2 else 0.0)
		prism(b, cut(pts, 0.024, [4, 5]), -dp, dp, 0.03, tone(d.f(), 0.04), Transform3D.IDENTITY, [], Vector2(d.r(-0.007, 0.007), d.r(-0.007, 0.007)))
	return b


# ---------------------------------------------------------------- the stepped portal

static func _portal() -> Array:
	var b := Bag.new()
	var t := Bag.new()
	var d := Dice.new(37)
	var sp: float = PORTAL["spring"]
	_wall_round(b, 1.16, 0.9, sp, 1.2)
	var orders: Array = PORTAL["orders"]
	for k in 3:
		var r0: float = orders[k][0]
		var r1: float = orders[k][1]
		var dp: float = orders[k][2]
		var o := {"r": r0, "spring": sp, "rise": r0}
		var n: int = [9, 11, 13][k]
		for i in n:
			var key := i == n / 2
			var a0 := PI * i / n
			var a1 := PI * (i + 1) / n
			var more := (0.02 if k == 2 else 0.0) + d.r(-0.003, 0.003)
			prism(b, _wedge(o, a0, a1, r1 - r0 + (0.045 if key and k == 2 else 0.0)), -dp - (more if key else more * 0.2), dp + (more if key else more * 0.2), 0.014, tone(d.f(), 0.12 if key else 0.05 + 0.02 * k))
		for s: float in [-1.0, 1.0]:
			var ys: Array = [[0.24, 0.6, 0.93, 1.27, 1.53], [0.24, 0.48, 0.86, 1.2, 1.53], [0.24, 0.66, 0.98, 1.33, 1.53]][k]
			for i in 4:
				prism(b, rect(s * r0, s * r1, ys[i], ys[i + 1]), -dp + d.r(0.0, 0.004), dp - d.r(0.0, 0.004), 0.012, tone(d.f(), 0.03 + 0.02 * k))
			box(b, s * r0, s * (r1 + 0.012), 0.0, 0.24, -dp - 0.018, dp + 0.018, 0.016, tone(0.3 + 0.1 * k, 0.06), [2])
			box(b, s * r0, s * (r1 + 0.014), 1.53, sp, -dp - 0.022, dp + 0.022, 0.014, tone(0.12 + 0.1 * k, 0.12))
	# little round shafts in the corners between the orders, and the same roll carried on round the arch
	for k in 2:
		var x: float = float(orders[k][1]) - 0.058
		var z: float = float(orders[k][2]) + 0.06
		var col := tone(0.05, 0.16)
		for sz: float in [-1.0, 1.0]:
			for s: float in [-1.0, 1.0]:
				turned(t, Vector3(s * x, 0, sz * z), [[0.07, 0.0], [0.07, 0.2, 1], [0.062, 0.215], [0.066, 0.235], [0.058, 0.255], [0.042, 0.275], [0.042, 1.42], [0.054, 1.43], [0.054, 1.445], [0.044, 1.46], [0.062, 1.535]], 10, col)
				box(b, s * x - 0.064, s * x + 0.064, 1.53, sp + 0.004, sz * z - 0.064, sz * z + 0.064, 0.01, tone(0.22, 0.16))
			var g := []
			const N := 18
			for q in 6:
				var line := PackedVector3Array()
				for i in N + 1:
					var c := PI * i / N
					var a := PI + 0.4 - PI * 1.25 * q / 5.0   # (the half that shows: inward and out to the front)
					var rr := x + cos(a) * 0.044
					line.append(Vector3(cos(c) * rr, sp + sin(c) * rr, sz * (z + sin(a) * 0.044)))
				g.append(line)
			var flag := []
			for q in 6:
				flag.append(Vector2(-1, 0))
			skin(t, g, col, func(q: int, i: int) -> Vector3:
				var c := PI * i / N
				return (g[q][i] as Vector3) - Vector3(cos(c) * x, sp + sin(c) * x, sz * z), false, {}, func(q: int, i: int) -> Vector2: return Vector2(q * 0.03, PI * x * i / N), flag)
	return [["Stone", b.mesh(), "stone"], ["Shafts", t.mesh(), "column"]]


# ---------------------------------------------------------------- the great stair

# How far a tread is worn down, x metres from the middle.
static func _wear(x: float, i: int) -> float:
	return (0.016 if i < STEPS - 1 else 0.005) * exp(-x * x / 0.55) * (0.65 + 0.35 * sin(i * 2.4))


# One step's outline from the tread below up over its rounded nose and back: [z, y], `off` metres outside it.
static func _step_line(i: int, off := 0.0) -> Array:
	var zf := FOOT_Z - i * GOING
	var going := GOING if i < STEPS - 1 else zf + 2.75   # (the top one goes back to the floor it leads to: it stopped 15 cm short, and one saw down past it)
	var y := STAIR_H / STEPS * (i + 1)
	var below := maxf(y - STAIR_H / STEPS - 0.03, 0.0)
	return [[zf + off, below if off == 0.0 else y - STAIR_H / STEPS + 0.004], [zf + off, y - 0.064 - off], [zf + NOSE - 0.006 + off, y - 0.06 - off], [zf + NOSE + off, y - 0.046], [zf + NOSE + off, y - 0.014],
			[zf + NOSE - 0.014, y + off], [maxf(zf - going - 0.008, -2.75) if off == 0.0 else maxf(zf - going + off, -2.72), y + off]]


# The way along a balustrade, from its newel up to the top: [places, ways out]. s: which side.
static func _rail_way(s: float, zs: Array) -> Array:
	var way := []
	var side := []
	for z: float in zs:
		way.append(Vector3(s * (stair_half(z) - BAL_W * 0.5), stair_line(z), z))
	for i in way.size():
		var t: Vector3 = (way[mini(i + 1, way.size() - 1)] as Vector3) - way[maxi(i - 1, 0)]
		side.append(Vector3(-t.z, 0, t.x).normalized() * (1.0 if Vector3(-t.z, 0, t.x).x * s > 0.0 else -1.0))
	return [way, side]


static func _stair(look: int) -> Array:
	var b := Bag.new()
	var t := Bag.new()
	var d := Dice.new(51)
	# the steps: three to five slabs each, a groove between
	for i in STEPS:
		var line := _step_line(i)
		var w := stair_half(FOOT_Z - i * GOING) - 0.26
		var n := 3 + int(d.f() * 2.0) + (1 if i < 3 else 0)
		var xs := [-w]
		for k in range(1, n):
			xs.append(lerpf(-w, w, float(k) / n) + d.r(-0.16, 0.16))
		xs.append(w)
		for k in n:
			var xa: float = xs[k]
			var xb: float = xs[k + 1]
			var g := []
			var sink := d.r(-0.003, 0.002)
			for q in line.size():
				var row := PackedVector3Array()
				for e: Array in [[xa, 0.012], [xa + 0.012, 0.0], [(xa + xb) * 0.5, 0.0], [xb - 0.012, 0.0], [xb, 0.012]]:
					var z: float = line[q][0]
					var lim := stair_half(z) - 0.26
					var x := clampf(e[0], -lim, lim)
					var y: float = line[q][1]
					if q >= 2:
						y -= _wear(x, i) * (1.0 if q < 6 else 0.5) - (sink if i < STEPS - 1 else 0.0)
					row.append(Vector3(x, maxf(y - (float(e[1]) if q >= 3 else 0.0), 0.0), z - float(e[1]) * (1.0 if q < 5 else 0.0)))
				g.append(row)
			skin(b, g, tone(d.f(), 0.06), func(q: int, _j: int) -> Vector3: return Vector3(0, -1, 0.5) if q in [1, 2] else Vector3(0, 0.6, 1), false, {1: true, 2: true})
	# the sides, in courses, and the hiding hole in each
	var hz0: float = RECESS["z0"]
	var hz1: float = RECESS["z1"]
	var hm := (hz0 + hz1) * 0.5
	var hr := (hz1 - hz0) * 0.5
	var head := func(z: float) -> float: return float(RECESS["h"]) - 0.14 + 0.14 * sqrt(maxf(1.0 - pow((z - hm) / hr, 2.0), 0.0))
	var wall := Color(M.STONE, 0.75)
	var zs := [2.36, 2.1, 1.8, 1.5, 1.15, 0.75, 0.3, -0.3, hz1]
	var hs := []
	for i in 9:
		hs.append(hm + hr * cos(PI * i / 8.0))
	var up := func(z: float) -> float: return stair_line(z) - 0.09
	for s: float in [-1.0, 1.0]:
		var put := func(za: float, zb: float, ya: float, yb: float) -> void:
			var pa := Vector3(s * stair_half(za), 0, za)
			var pc := Vector3(s * stair_half(zb), 0, zb)
			var na := Vector3(s, 0, -(stair_half(za + 0.05) - stair_half(za - 0.05)) * 10.0).normalized()
			var nc := Vector3(s, 0, -(stair_half(zb + 0.05) - stair_half(zb - 0.05)) * 10.0).normalized()
			b.quad(pa + Vector3.UP * ya, na, pc + Vector3.UP * yb, nc, pc + Vector3.UP * float(up.call(zb)), nc, pa + Vector3.UP * float(up.call(za)), na, wall)
		for i in zs.size() - 1:
			put.call(zs[i], zs[i + 1], 0.0, 0.0)
		for i in 8:
			put.call(hs[i], hs[i + 1], head.call(hs[i]), head.call(hs[i + 1]))
		for e: Array in [[hz0, -2.2], [-2.2, -2.75]]:
			put.call(e[0], e[1], 0.0, 0.0)
		# inside the hole
		var x0 := s * (1.8 - float(RECESS["d"]))
		var x1 := s * 1.8
		var dim := Color(M.STONE.darkened(0.2), 0.75)
		for i in 8:
			var za: float = hs[i]
			var zb: float = hs[i + 1]
			var ya: float = head.call(za)
			var yb: float = head.call(zb)
			b.face(Vector3(x0, ya, za), Vector3(x1, ya, za), Vector3(x1, yb, zb), Vector3(x0, yb, zb), Color(dim, 0.5), Vector3(0, -1, (hm - (za + zb) * 0.5)))
			b.face(Vector3(x0, 0, za), Vector3(x0, 0, zb), Vector3(x0, yb, zb), Vector3(x0, ya, za), dim, Vector3(s, 0, 0))
		for z: float in [hz0, hz1]:
			var xj := s * 1.75      # (as far as the jamb stones' own sides, which stand in this plane: over them it flickered)
			b.face(Vector3(x0, 0, z), Vector3(xj, 0, z), Vector3(xj, head.call(z), z), Vector3(x0, head.call(z), z), dim, Vector3(0, 0, hm - z))
		var xf := Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(s, 0, 0)), Vector3(s * 1.8, 0, hm))
		var o := {"r": hr, "spring": 0.66, "rise": 0.14}
		for i in 5:
			prism(b, _wedge(o, PI * i / 5.0, PI * (i + 1) / 5.0, 0.19 + (0.04 if i == 2 else d.r(-0.015, 0.015))), -0.05, d.r(0.026, 0.04), 0.012, tone(d.f(), 0.1), xf, [], Vector2.ZERO, false)
		for q: float in [-1.0, 1.0]:
			prism(b, rect(q * hr, q * (hr + 0.2), 0.0, 0.36), -0.05, 0.034, 0.012, tone(d.f(), 0.08), xf, [], Vector2.ZERO, false)
			prism(b, rect(q * hr, q * (hr + 0.15), 0.36, 0.66), -0.05, 0.027, 0.012, tone(d.f(), 0.08), xf, [], Vector2.ZERO, false)
	b.face(Vector3(-1.8, 0, -2.75), Vector3(1.8, 0, -2.75), Vector3(1.8, 2.986, -2.75), Vector3(-1.8, 2.986, -2.75), wall, Vector3.FORWARD)
	# the balustrades: a curb, turned balusters, a heavy rail in long stones
	var rz := []
	var rc := []
	var cuts := [2.33, 1.55, 0.62, -0.35, -1.3, -2.2, -2.62]
	for i in cuts.size() - 1:
		var za: float = cuts[i]
		var zb: float = cuts[i + 1]
		var m := 4 if i < 2 else 1
		for k in m:
			rz.append(lerpf(za, zb, float(k) / m))
	rz.append(cuts[cuts.size() - 1])
	for i in rz.size():
		rc.append(tone(fposmod(float(int(i / 4.0) if i < 8 else i) * 0.37, 1.0), 0.13))
	for s: float in [-1.0, 1.0]:
		var w := _rail_way(s, rz)
		carried(b, w[0], w[1], [[-0.165, -0.3], [-0.165, 0.065], [-0.14, 0.095], [0.145, 0.095], [0.178, 0.065], [0.178, -0.1], [0.14, -0.135]], rc, false)
		carried(b, w[0], w[1], [[-0.095, 0.685], [0.095, 0.685], [0.105, 0.715], [0.14, 0.735], [0.14, 0.8], [0.115, 0.832], [0.05, 0.85], [-0.05, 0.85], [-0.115, 0.832], [-0.14, 0.8], [-0.14, 0.735], [-0.105, 0.715]], rc)
		var n := 16
		for i in n:
			var z := lerpf(1.94, -2.26, float(i) / (n - 1))
			var at := Vector3(s * (stair_half(z) - BAL_W * 0.5), stair_line(z) - 0.01, z)
			turned(t, at, [[0.066, 0.0], [0.066, 0.165, 1], [0.042, 0.19], [0.06, 0.265], [0.073, 0.34], [0.062, 0.435], [0.038, 0.55], [0.04, 0.585], [0.056, 0.6], [0.056, 0.625], [0.042, 0.64], [0.066, 0.69, 1], [0.066, 0.775]], 8, tone(fposmod(i * 0.41, 1.0), 0.12), i)
		# the posts at the head
		box(b, s * 1.46, s * 1.822, 2.86, 3.76, -2.75, -2.4, 0.016, tone(0.2, 0.1), [2])
		box(b, s * 1.44, s * 1.842, 3.76, 3.855, -2.75, -2.38, 0.022, tone(0.05, 0.15))
		# the newels at the foot, a ball on each
		var prof := [[0.292, 0.0], [0.3, 0.015], [0.3, 0.13], [0.284, 0.15, 1], [0.27, 0.156, 1], [0.286, 0.172], [0.29, 0.195], [0.28, 0.22], [0.25, 0.235, 1], [0.236, 0.29], [0.232, 0.56], [0.236, 0.84], [0.25, 0.856, 1], [0.27, 0.866], [0.272, 0.888], [0.258, 0.9, 1], [0.292, 0.925], [0.3, 0.945], [0.3, 0.995], [0.285, 1.012, 1], [0.15, 1.035], [0.105, 1.055], [0.1, 1.085, 1]]
		for e: Array in prof:
			e[1] += 0.19 if float(e[1]) > 0.8 else 0.0   # (as high as the rail that runs into it)
		for i in 9:
			var a := lerpf(-1.03, PI * 0.5, i / 8.0)
			prof.append([0.2 * cos(a) if i < 8 else 0.0, 1.452 + 0.2 * sin(a)])
		turned(t, Vector3(s * NEWEL.x, 0, NEWEL.y), prof, 22, tone(0.05, 0.12), 3)
	var out := [["Stone", b.mesh(), "stone"], ["Turned", t.mesh(), "column"]]
	if look == 1:
		var r := Bag.new()
		var rods: SurfaceTool = P.begin()
		var run := 0.0
		for i in STEPS:
			var line := _step_line(i, 0.009)
			var front := 0.0
			for q in 5:
				front += Vector2(line[q][0], line[q][1]).distance_to(Vector2(line[q + 1][0], line[q + 1][1]))
			for q in line.size() - 1:
				var p0 := Vector2(line[q][0], line[q][1])
				var p1 := Vector2(line[q + 1][0], line[q + 1][1])
				# (two whole diamonds of its border up each riser, three along each tread: none is cut by a fold)
				var long := p0.distance_to(p1) * 0.24 / front if q < 5 else (0.36 if i < STEPS - 1 else 0.48)
				var up3 := Vector3(0, p1.x - p0.x, p0.y - p1.y).normalized() * -1.0
				if q == 0 or q == 3:
					up3 = Vector3.BACK
				elif q == 1:
					up3 = Vector3(0, -1, 0)
				elif q == 5:
					up3 = Vector3.UP
				else:
					up3 = Vector3(0, 0.7 if q == 4 else -0.7, 0.7)
				var xs := [-0.8, -0.52, -0.17, 0.17, 0.52, 0.8]
				var worn := Color(0.0 if q == 0 else (1.0 if q in [3, 4] else 0.45), 0, 0)
				for k in 5:
					var ps := []
					for e: Array in [[xs[k], p0, q, run], [xs[k + 1], p0, q, run], [xs[k + 1], p1, q + 1, run + long], [xs[k], p1, q + 1, run + long]]:
						var x: float = e[0]
						var v: Vector2 = e[1]
						ps.append(Vector3(x, v.y - (_wear(x, i) * (1.0 if int(e[2]) < 6 else 0.5) if int(e[2]) >= 2 else (_wear(x, i - 1) * 0.5 if int(e[2]) == 0 and i > 0 else 0.0)), v.x))
					var from := r.v.size()
					r.face(ps[0], ps[1], ps[2], ps[3], worn, up3)
					if k == 0:
						r.face(ps[0], ps[3], (ps[3] as Vector3) - up3 * 0.02, (ps[0] as Vector3) - up3 * 0.02, worn, Vector3.LEFT)
					elif k == 4:
						r.face(ps[1], ps[2], (ps[2] as Vector3) - up3 * 0.02, (ps[1] as Vector3) - up3 * 0.02, worn, Vector3.RIGHT)
					for m in range(from, r.v.size()):
						var p3 := r.v[m]
						r.u[m] = Vector2(p3.x, run if (Vector2(p3.z, p3.y) - p0).length() < (Vector2(p3.z, p3.y) - p1).length() else run + long)
				run += long
			if i > 0:
				var y := STAIR_H / STEPS * i
				P.tube(rods, [Vector3(-0.86, y + 0.012, FOOT_Z - i * GOING + 0.022), Vector3(0.86, y + 0.012, FOOT_Z - i * GOING + 0.022)], 0.009, Color(0.42, 0.31, 0.14), 6)
				for s: float in [-1.0, 1.0]:
					P.hbox(rods, Vector3(s * 0.85, y + 0.014, FOOT_Z - i * GOING + 0.018), Vector3(0.03, 0.04, 0.036), Color(0.36, 0.27, 0.13))
		out.append(["Runner", r.mesh(), "runner"])
		out.append(["Rods", CP._end(rods, true), "iron"])
	return out


# ---------------------------------------------------------------- the long carpet

# The stair's runner carried on over a floor: 3 m of it. Everything about it comes round again after 3 m, so copies laid end to end
# are one carpet (the shader sees to its wear). fringed: its +z end is hemmed and knotted off.
static func _carpet(fringed: bool) -> Bag:
	var b := Bag.new()
	var d := Dice.new(91)
	const ROWS := 32
	var last := 1.42 if fringed else 1.5
	var sect := [[-0.803, 0.0], [-0.797, 0.013], [-0.76, 0.018], [-0.28, 0.018], [0.28, 0.018], [0.76, 0.018], [0.797, 0.013], [0.803, 0.0]]
	var bend := func(y: float, x: float) -> Vector2:   # (how far its edge strays, how much it ripples)
		var t := TAU * y / 3.0
		return Vector2(0.007 * sin(t * 2.0 + x) + 0.004 * sin(t * 5.0 + x * 3.0) + 0.002 * sin(t * 11.0), 0.0022 * sin(t * 3.0 + x * 2.6) + 0.0015 * sin(t * 7.0 - x * 4.0))
	var g := []
	var cols := []
	for i in ROWS + 1:
		var y := lerpf(0.0, last + 1.5, float(i) / ROWS)
		var line := PackedVector3Array()
		for q: Array in sect:
			var e: Vector2 = bend.call(y, q[0])
			line.append(Vector3(float(q[0]) + e.x * absf(float(q[0])) / 0.8, float(q[1]) + (e.y if float(q[1]) > 0.0 else 0.0), y - 1.5))
		g.append(line)
		cols.append(Color(0.45, 1.0, 0.7 if fringed and i == ROWS - 1 else 0.0))
	skin(b, g, cols, func(_i: int, j: int) -> Vector3: return Vector3(signf(j - 3.5) if j in [0, 7] else 0.0, 1.0 if j > 0 and j < 7 else 0.2, 0), false, {}, func(i: int, j: int) -> Vector2: return Vector2(sect[j][0], (last + 1.5) * i / ROWS))
	b.uv = Vector2(0.3, 1.0)
	for e in 2:   # (the cut ends)
		var line: PackedVector3Array = g[0 if e == 0 else ROWS]
		var o := Vector3.FORWARD if e == 0 else Vector3.BACK
		for j in range(1, 7):
			b.tri(line[0], o, line[j], o, line[j + 1], o, Color(0.0, 1.0, 0.0))
	if fringed:
		const N := 58
		for i in N:
			var x := lerpf(-0.785, 0.785, float(i) / (N - 1)) + d.r(-0.004, 0.004)
			var at := Vector3(x, 0.009, last - 0.006)
			var w := d.r(0.0075, 0.0105)
			var far := d.r(0.066, 0.084)
			var side := d.r(-0.016, 0.016)
			b.uv = Vector2(i * 0.31, 1.0)
			var from: Array = [at + Vector3(-w, -0.007, 0), at + Vector3(0, 0.005, 0), at + Vector3(w, -0.007, 0)]
			for k in 2:
				var m := at + (Vector3(side * 0.3, -0.001, far * 0.5) if k == 0 else Vector3(side, -0.004, far))
				var ww := w * (1.0 if k == 0 else 0.55)
				var to := [Vector3(m.x - ww, 0.001, m.z), m + Vector3(0, 0.003, 0), Vector3(m.x + ww, 0.001, m.z)]
				for q in 2:
					b.face(from[q], from[q + 1], to[q + 1], to[q], Color(0.3, 1.0, 1.0), Vector3(-0.6 if q == 0 else 0.6, 1, 0))
				from = to
			b.tri(from[0], Vector3.BACK, from[1], Vector3.BACK, from[2], Vector3.BACK, Color(0.3, 1.0, 1.0))
	return b


# ---------------------------------------------------------------- the great hearth

static func _hearth() -> Array:
	var b := Bag.new()
	var hot := Bag.new()
	var wood := Bag.new()
	var iron: SurfaceTool = P.begin()
	var fire: SurfaceTool = FlameFX.begin()
	var d := Dice.new(63)
	var rough := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, j: float) -> Array:   # (a block none of whose front corners are quite where they should be)
		var c := corners(x0, x1, y0, y1, z0, z1)
		for i in [4, 5, 6, 7]:
			c[i] += Vector3(0, 0, d.r(-j, j))
		return c
	# jambs: four big blocks each, the third a smooth one with the carving
	for s: float in [-1.0, 1.0]:
		var ys := [0.0, 0.36, 0.56, 1.14, 1.32] if s < 0.0 else [0.0, 0.3, 0.56, 1.14, 1.32]
		for i in 4:
			var pane := i == 2
			var x0 := minf(s * 0.98, s * 1.5)
			var x1 := maxf(s * 0.98, s * 1.5)
			if pane or i == 3:
				block(b, rough.call(x0, x1, ys[i], ys[i + 1], -0.6, 0.436 if pane else 0.44, 0.0 if pane else 0.006), 0.026, tone(d.f(), 0.16 if pane else 0.05))
			else:
				var cut_x := s * (1.27 if i == 0 else 1.2)
				block(b, rough.call(x0, maxf(cut_x, x0) if s > 0.0 else cut_x, ys[i], ys[i + 1], -0.6, 0.44, 0.012), 0.026, tone(d.f(), 0.03))
				block(b, rough.call(cut_x if s > 0.0 else cut_x, x1, ys[i], ys[i + 1], -0.6, 0.436, 0.012), 0.026, tone(d.f(), 0.03))
		# a corbel under the mantel's end
		var c := corners(s * 1.24 - 0.2, s * 1.24 + 0.2, 1.1, 1.33, 0.38, 0.56)
		for i in [4, 5]:
			c[i].z = 0.44
		block(b, c, 0.018, tone(d.f(), 0.12), [4])
	# carved: a horn on one side, a halo and its rays on the other
	var horn := []
	for i in 12:
		var q := i / 11.0
		var a := lerpf(-0.75, 3.7, q)
		var r := lerpf(0.215, 0.07, q)
		horn.append([Vector3(-1.245 + cos(a) * r * 0.86, 0.79 + sin(a) * r, 0.436 + 0.02 * sin(q * PI)), 0.062 * pow(1.0 - q, 0.75) + 0.006])
	_horn(b, horn, tone(0.05, 0.3), 9, 0.14)
	var ring := []
	const RN := 28
	for i in 9:
		var a := TAU * (i % 8) / 8.0
		var line := PackedVector3Array()
		for j in RN + 1:
			var c := TAU * (j % RN) / RN
			var r := 0.13 + cos(a) * 0.03
			line.append(Vector3(1.245 + cos(c) * r, 0.85 + sin(c) * r, 0.44 + sin(a) * 0.034))
		ring.append(line)
	skin(b, ring, tone(0.05, 0.32), func(i: int, j: int) -> Vector3: return Vector3(cos(TAU * j / RN) * cos(TAU * i / 8.0), sin(TAU * j / RN) * cos(TAU * i / 8.0), sin(TAU * i / 8.0)), true)
	for i in 12:
		var a := TAU * i / 12.0
		var o := Vector2(cos(a), sin(a))
		var w := Vector2(-o.y, o.x)
		var far := 0.248 if i % 2 == 0 else 0.215
		var m := Vector2(1.245, 0.85)
		prism(b, PackedVector2Array([m + o * 0.176 + w * 0.019, m + o * 0.176 - w * 0.019, m + o * far]), 0.42, 0.449, 0.006, tone(0.05, 0.28), Transform3D.IDENTITY, [], Vector2.ZERO, false)
	# the hearthstone: three slabs, the front one worn
	for e: Array in [[-0.98, -0.31], [-0.31, 0.42], [0.42, 0.98]]:
		box(b, e[0], e[1], 0.0, 0.07 + d.r(-0.004, 0.0), -0.52, 0.6, 0.014, tone(d.f(), 0.0))
	# the fire box: brick-black, its sides splayed in to the back, its throat going up into the dark
	var soot := Color(0.085, 0.078, 0.075, 0.75)
	var pitch := Color(0.03, 0.028, 0.027, 0.5)
	for s: float in [-1.0, 1.0]:
		b.face(Vector3(s * 0.984, 0.05, 0.4), Vector3(s * 0.74, 0.05, -0.5), Vector3(s * 0.74, 1.6, -0.5), Vector3(s * 0.984, 1.6, 0.4), soot, Vector3(-s, 0, 0.2))
	b.face(Vector3(-0.75, 0.05, -0.5), Vector3(0.75, 0.05, -0.5), Vector3(0.75, 1.6, -0.5), Vector3(-0.75, 1.6, -0.5), soot, Vector3.BACK)
	b.face(Vector3(-1.0, 1.6, -0.52), Vector3(1.0, 1.6, -0.52), Vector3(1.0, 1.6, 0.42), Vector3(-1.0, 1.6, 0.42), pitch, Vector3.DOWN)
	# the mantel: an oak beam hewn with an adze, never quite straight, and a stone shelf on it
	const BN := 14
	var beam := func(i: int, k: int) -> Vector3:
		var x := lerpf(-1.485, 1.485, float(i) / BN)
		var h1 := sin(i * 2.1) * 0.6 + sin(i * 3.7) * 0.4
		var h2 := sin(i * 1.7 + 2.0) * 0.6 + sin(i * 4.3) * 0.4
		return [Vector3(x, 1.32, 0.28), Vector3(x, 1.32 + h1 * 0.006, 0.44), Vector3(x, 1.324 + h1 * 0.009, 0.505 + h2 * 0.008), Vector3(x, 1.352 + h1 * 0.01, 0.545 + h2 * 0.009), Vector3(x, 1.57 + h2 * 0.005, 0.552 + h1 * 0.009), Vector3(x, 1.604, 0.53 + h1 * 0.006), Vector3(x, 1.63, 0.46)][k]
	var hewn := []
	for k in 7:
		var line := PackedVector3Array()
		for i in BN + 1:
			line.append(beam.call(i, k))
		hewn.append(line)
	skin(wood, hewn, [OAK.darkened(0.7), OAK.darkened(0.4), OAK.darkened(0.12), OAK, OAK.darkened(0.08), OAK.darkened(0.2)], func(k: int, _i: int) -> Vector3: return [Vector3(0, -1, 0), Vector3(0, -1, 0), Vector3(0, -0.7, 0.5), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0.7, 0.7), Vector3(0, 1, 0.4)][k],
			false, {3: true}, func(k: int, i: int) -> Vector2: return Vector2([0.0, 0.16, 0.23, 0.27, 0.49, 0.53, 0.6][k], 2.97 * i / BN))
	for s: float in [-1.0, 1.0]:
		wood.face(Vector3(s * 1.485, 1.32, -0.6), Vector3(s * 1.485, 1.33, 0.53), Vector3(s * 1.485, 1.6, 0.53), Vector3(s * 1.485, 1.63, -0.6), OAK.darkened(0.3), Vector3(s, 0, 0))
	wood.face(Vector3(-0.99, 1.32, 0.28), Vector3(0.99, 1.32, 0.28), Vector3(0.99, 1.62, 0.28), Vector3(-0.99, 1.62, 0.28), OAK.darkened(0.85), Vector3.FORWARD)
	for e: Array in [[-1.5, -0.62], [-0.62, 0.55], [0.55, 1.5]]:
		box(b, e[0], e[1], 1.618, 1.7 - d.r(0.0, 0.004), -0.6, 0.58, 0.016, tone(d.f(), 0.12))
	# the hood: five courses drawing in
	var at := func(q: float) -> Vector2: return Vector2(lerpf(1.36, 0.72, q), lerpf(0.42, 0.06, q))   # (half width, front)
	var y := 1.69
	for i in 5:
		var y1 := [1.95, 2.2, 2.43, 2.66, 2.86][i] as float
		var lo: Vector2 = at.call((y - 1.7) / 1.2)
		var hi: Vector2 = at.call((y1 - 1.7) / 1.2)
		var n: int = [5, 4, 4, 3, 3][i]
		var xs := [-1.0]
		for k in range(1, n):
			xs.append(-1.0 + 2.0 * k / n + d.r(-0.09, 0.09))
		xs.append(1.0)
		for k in n:
			var c := [Vector3(xs[k] * lo.x, y, -0.6), Vector3(xs[k + 1] * lo.x, y, -0.6), Vector3(xs[k] * hi.x, y1, -0.6), Vector3(xs[k + 1] * hi.x, y1, -0.6),
					Vector3(xs[k] * lo.x, y, lo.y), Vector3(xs[k + 1] * lo.x, y, lo.y), Vector3(xs[k] * hi.x, y1, hi.y), Vector3(xs[k + 1] * hi.x, y1, hi.y)]
			for q in [4, 5, 6, 7]:
				c[q].z += d.r(-0.008, 0.008)
			var skip := []
			if k > 0: skip.append(0)
			if k < n - 1: skip.append(1)
			block(b, c, 0.02, tone(d.f(), -0.02), skip)
		y = y1
	var end: Vector2 = at.call(0.97)
	box(b, -end.x - 0.045, end.x + 0.045, 2.83, 2.9, -0.6, end.y + 0.05, 0.016, tone(0.3, 0.12))
	b.face(Vector3(-1.485, 0.0, -0.592), Vector3(1.485, 0.0, -0.592), Vector3(1.485, 1.66, -0.592), Vector3(-1.485, 1.66, -0.592), Color(M.DARK, 0.5), Vector3.FORWARD)
	# iron dogs, logs across them, coals
	var ic: Color = M.IRON
	for s: float in [-1.0, 1.0]:
		var x := s * 0.4
		P.tube(iron, [Vector3(x, 0.06, 0.2), Vector3(x, 0.44, 0.2)], 0.019, ic, 6)
		P.tube(iron, [Vector3(x, 0.17, 0.2), Vector3(x, 0.17, -0.42)], 0.017, ic, 6)
		P.tube(iron, [Vector3(x - 0.1, 0.065, 0.22), Vector3(x, 0.13, 0.2), Vector3(x + 0.1, 0.065, 0.22)], 0.016, ic, 6)
		P.blob(iron, Vector3(x, 0.47, 0.2), Vector3.ONE * 0.042, ic.lightened(0.05), 0.0, 0.0, Color(-1, 0, 0), 6)
	for e: Array in [[Vector3(-0.63, 0.25, 0.09), Vector3(0.6, 0.255, 0.07), 0.082, 0.42], [Vector3(-0.58, 0.25, -0.13), Vector3(0.64, 0.25, -0.1), 0.076, 0.7], [Vector3(-0.55, 0.25, -0.33), Vector3(0.57, 0.25, -0.32), 0.08, 0.6], [Vector3(-0.5, 0.39, 0.0), Vector3(0.47, 0.375, -0.04), 0.07, 0.66], [Vector3(-0.44, 0.375, -0.2), Vector3(0.52, 0.4, -0.23), 0.066, 0.75]]:
		_log(hot, e[0], e[1], e[2], e[3], d)
	for i in 34:
		var a := i * 2.39996
		var q := sqrt((i + 0.5) / 34.0)
		var m := Vector3(cos(a) * q * 0.56, 0.075 + 0.05 * (1.0 - q * q), -0.13 + sin(a) * q * 0.27)
		var r := d.r(0.034, 0.055)
		var c := corners(-r, r, -r * 0.7, r * 0.7, -r * 0.8, r * 0.8)
		var bas := Basis(Vector3(d.r(-1, 1), 1, d.r(-1, 1)).normalized(), d.f() * TAU)
		for k in CORNERS:
			c[k] = m + bas * ((c[k] as Vector3) * d.r(0.75, 1.15))
		hot.uv = Vector2(i * 1.7, i * 0.9)
		var from := hot.v.size()
		block(hot, c, r * 0.3, Color(0.09, 0.08, 0.075, lerpf(1.0, 0.45, q)))
		for k in range(from, hot.v.size()):
			hot.u[k] = Vector2(hot.v[k].x + hot.v[k].y * 0.7, hot.v[k].z + hot.v[k].y * 0.6)
	FlameFX.bed(fire, Vector3(0.0, 0.3, -0.12), 0.3, 0.14, 0.74, 0.41, {"embers": 0.5, "n": 7})
	FlameFX.row(fire, Vector3(-0.44, 0.29, -0.06), Vector3(0.44, 0.29, -0.1), 0.42, 0.73)
	return [["Stone", b.mesh(), "hung"], ["Mantel", wood.mesh(), "oak"], ["Dogs", CP._end(iron, true), "iron"], ["Logs", hot.mesh(), "char"], ["Flames", fire.commit(), "flame:fire"]]


# A log in the fire from a to b, r thick, not quite round or straight; hot: how far it glows at its middle.
static func _log(b: Bag, a: Vector3, e: Vector3, r: float, hot: float, d: Dice) -> void:
	const RN := 9
	const LN := 7
	var ax := (e - a).normalized()
	var s0 := ax.cross(Vector3.UP).normalized()
	var s1 := s0.cross(ax)
	var g := []
	var cols := []
	var ph := d.f() * 10.0
	for i in LN + 3:
		var q := clampf((i - 1.0) / LN, 0.0, 1.0)
		var line := PackedVector3Array()
		var rr := r * (1.0 + 0.09 * sin(q * 9.0 + ph)) * (0.0 if i == 0 or i == LN + 2 else 1.0)
		var m := a.lerp(e, q) + s1 * 0.012 * sin(q * 5.0 + ph)
		for j in RN + 1:
			var c := TAU * (j % RN) / RN
			line.append(m + (s0 * cos(c) + s1 * sin(c)) * rr * (1.0 + 0.07 * sin(c * 3.0 + ph)))
		g.append(line)
		if i < LN + 2:
			var end := i == 0 or i == LN + 1
			var h := hot * sin(clampf(q, 0.06, 0.94) * PI)
			cols.append(Color(0.34, 0.25, 0.16, 0.0) if end else Color(0.2, 0.15, 0.115, 0.0).lerp(Color(0.07, 0.062, 0.06, 0.0), minf(h * 1.6, 1.0)))
			cols[cols.size() - 1].a = 0.12 if end else h
	skin(b, g, cols, func(i: int, j: int) -> Vector3: return (ax * (-1.0 if i <= 1 else 1.0)) if i in [0, LN + 2] else s0 * cos(TAU * j / RN) + s1 * sin(TAU * j / RN) + (ax * (-0.4 if i == 1 else 0.4) if i in [1, LN + 1] else Vector3.ZERO), true, {1: true, LN + 1: true},
			func(i: int, j: int) -> Vector2: return Vector2(TAU * r * j / RN + ph, i * 0.17))


# ---------------------------------------------------------------- the candle niche

static func _niche(look: int) -> Array:
	var b := Bag.new()
	var d := Dice.new(71 + look)
	const R := 0.245
	const SPRING := 0.7
	var o := {"r": R, "spring": SPRING, "rise": R}
	var dull := Color(M.DARK, 0.5)   # (its back, against the wall)
	# the corbel: three stones drawing in to a knob, and the sill on it
	var last := [0.36, 0.265, 0.262]
	for e: Array in [[0.32, 0.2, 0.18], [0.24, 0.135, 0.09], [0.13, 0.075, 0.03]]:
		var c := []
		for i in CORNERS:
			var hi := (i & 2) != 0
			var w: float = last[0] if hi else e[0]
			c.append(Vector3(w if i & 1 else -w, last[2] if hi else e[2], (last[1] if hi else e[1]) if i & 4 else 0.0))
		block(b, c, 0.014, tone(d.f(), 0.06))
		last = [float(e[0]) - 0.012, float(e[1]) - 0.008, float(e[2]) + 0.004]
	turned(b, Vector3(0, 0, 0.049), [[0.0, 0.0], [0.034, 0.01], [0.046, 0.03], [0.036, 0.052]], 10, tone(0.05, 0.12))
	box(b, -0.4, 0.4, 0.255, 0.345, 0.0, 0.3, 0.018, tone(0.33, 0.16))
	# the surround: two jamb stones a side, seven wedges
	for s: float in [-1.0, 1.0]:
		for i in 2:
			prism(b, rect(s * R, s * (R + [0.135, 0.105][i]), [0.34, 0.54][i], [0.54, SPRING][i]), 0.0, 0.272 - 0.008 * i, 0.012, tone(d.f(), 0.1), Transform3D.IDENTITY, [], Vector2(d.r(-0.003, 0.003), 0), false)
	for i in 7:
		var key := i == 3
		prism(b, _wedge(o, PI * i / 7.0, PI * (i + 1) / 7.0, 0.152 if key else d.r(0.112, 0.135)), 0.0, 0.284 if key else 0.264 + d.r(0.0, 0.008), 0.012, tone(d.f(), 0.14 if key else 0.08), Transform3D.IDENTITY, [], Vector2.ZERO, false)
	# the back, smoked by years of candles
	var pts := PackedVector3Array()
	for i in 13:
		pts.append(Vector3(cos(PI * i / 12.0) * (R + 0.02), SPRING + sin(PI * i / 12.0) * (R + 0.02), 0.02))
	pts.append(Vector3(-R - 0.02, 0.33, 0.02))
	pts.append(Vector3(R + 0.02, 0.33, 0.02))
	var rim := PackedVector3Array([Vector3(0.38, 0.34, 0)])   # (and behind the surround, against the wall)
	for i in 13:
		rim.append(Vector3(cos(PI * i / 12.0) * 0.38, SPRING + sin(PI * i / 12.0) * 0.385, 0))
	rim.append(Vector3(-0.38, 0.34, 0))
	for i in rim.size():
		b.tri(Vector3(0, 0.5, 0), Vector3.FORWARD, rim[i], Vector3.FORWARD, rim[(i + 1) % rim.size()], Vector3.FORWARD, dull)
	var mid := Vector3(0, 0.62, 0.02)
	for i in pts.size():
		b.tri(mid, Vector3.BACK, pts[i], Vector3.BACK, pts[(i + 1) % pts.size()], Vector3.BACK, Color(M.STONE.darkened(0.4), 0.5))
	# the candles
	var k := {}
	var fire: SurfaceTool = FlameFX.begin()
	var set_out: Array = [[Vector3(-0.135, 0.345, 0.15), 0.052, 0.17, 0.2], [Vector3(0.012, 0.345, 0.115), 0.058, 0.285, 0.55], [Vector3(0.148, 0.345, 0.165), 0.047, 0.115, 0.8]] if look == 0 else [[Vector3(0.03, 0.345, 0.15), 0.056, 0.062, 0.35]]
	for e: Array in set_out:
		var tip := _candle(k, e[0], e[1], e[2], look == 1, e[3])
		FlameFX.add(fire, tip, 0.075 if look == 0 else 0.055, 0.014, {"seed": e[3], "cards": 1})
	return [["Stone", b.mesh(), "fine"], ["Wax", CP._end(k["x_wax"], true), "x_wax"], ["Wicks", CP._end(k["x_moist"], true), "x_moist"], ["Flames", fire.commit(), "flame:candle"]]


# fine_ware.gd's poured candle with fewer corners (this one hangs in every hall), standing at `at`. Gives back where its flame goes.
static func _candle(k: Dictionary, at: Vector3, r: float, h: float, low: bool, seed: float) -> Vector3:
	var c := Color(0.95, 0.9, 0.76, 0.05)
	var thin := Color(0.955, 0.905, 0.77, 0.9)
	var half := Color(c, 0.4)
	var prof := [[r * 1.6, 0.0, c], [r * 1.72, 0.008], [r * 1.45, 0.02], [r * 1.08, h * 0.55], [r * 1.0, h * 0.86, half], [r * 0.95, h, thin], [r * 0.8, h * 0.985], [r * 0.5, h * 0.9], [0.0, h * 0.87]] if low else [[r * 1.12, 0.0, c], [r * 1.16, 0.008], [r * 1.03, 0.022], [r, h * 0.5], [r, h * 0.84, half], [r * 1.0, h * 0.97, thin], [r * 0.92, h], [r * 0.76, h - r * 0.07], [r * 0.4, h - r * 0.22], [0.0, h - r * 0.26]]
	FK.into(FK.s(k, "x_wax"), Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		FK.turn(t, prof, 16, seed, func(v: float, a: float) -> float: return 1.0 + 0.016 * sin(a * 2.0 + v * 5.0 + seed * 30.0) + (0.07 * sin(a * 3.0 + seed * 30.0) * (1.0 - smoothstep(0.0, 0.4, v)) if low else 0.0)))
	var y := h * 0.87 if low else h - r * 0.26
	FK.into(FK.s(k, "x_moist"), Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		FK.sweep(t, [Vector3(0, y, 0), Vector3(0.001, y + 0.02, 0), Vector3(0.009, y + 0.036, 0.002)], [0.0042, 0.004, 0.0026], [Color(0.42, 0.36, 0.28, 0.1), Color(0.1, 0.08, 0.07, 0.1), Color(0.2, 0.09, 0.05, 0.1)], 5, seed))
	return at + Vector3(0.004, y + 0.036, 0)


# ---------------------------------------------------------------- the wine rack

const GLASS := [Color(0.07, 0.14, 0.075), Color(0.13, 0.19, 0.07), Color(0.05, 0.1, 0.09), Color(0.2, 0.11, 0.045), Color(0.13, 0.075, 0.04)]
const WAX := [Color(0.34, 0.07, 0.06), Color(0.1, 0.09, 0.09), Color(0.5, 0.36, 0.13), Color(0.16, 0.26, 0.15)]


static func _wine(look: int) -> Array:
	var wood := Bag.new()
	var iron: SurfaceTool = P.begin()
	var glass := Bag.new()
	var slate := Bag.new()
	var d := Dice.new(83)
	var oak := OAK
	const X := 1.1          # the bins' half width
	const Y0 := 0.16
	const Y1 := 1.88
	# the case
	for s: float in [-1.0, 1.0]:
		plank(wood, Vector3(s * 1.15, 1.01, 0.2), Vector3(0.1, 2.02, 0.1), 1, oak.lightened(0.04), Basis(), 0.01)
		plank(wood, Vector3(s * 1.16, 1.022, -0.05), Vector3(0.05, 1.956, 0.42), 1, oak.darkened(0.12))
	plank(wood, Vector3(0, 2.045, 0), Vector3(2.4, 0.11, 0.55), 0, oak.lightened(0.06), Basis(), 0.014)
	plank(wood, Vector3(0, 1.935, 0.185), Vector3(2.2, 0.11, 0.05), 0, oak.darkened(0.06), Basis(), 0.008)
	plank(wood, Vector3(0, 0.085, 0), Vector3(2.2, 0.15, 0.47), 0, oak.darkened(0.1), Basis(), 0.01)
	plank(wood, Vector3(0, 1.025, -0.2495), Vector3(2.36, 1.944, 0.009), 1, oak.darkened(0.5))
	# the boards crossing: four each way
	var w := X * 2.0 / 3.0
	var h := (Y1 - Y0) / 2.0
	for way in 2:
		for m in range(1, 5):
			# (x / w + y / h = m one way, x / w - y / h = m - 3 the other; x from the left edge)
			var ends := []
			for q in 21:
				var x := q * 0.15 * w
				var y: float = (m - x / w) * h if way == 0 else (x / w - m + 3.0) * h
				if y >= -0.001 and y <= 2.0 * h + 0.001 and x <= 3.0 * w + 0.001:
					ends.append(Vector2(x - X, y + Y0))
			var a: Vector2 = ends[0]
			var e: Vector2 = ends[ends.size() - 1]
			# (exact ends: where the line leaves the case)
			var dir := (e - a).normalized()
			var t0 := minf((a.x + X) / maxf(dir.x, 1e-6), ((a.y - Y0) if dir.y > 0.0 else (Y1 - a.y)) / maxf(absf(dir.y), 1e-6))
			var t1 := minf((X - e.x) / maxf(dir.x, 1e-6), ((Y1 - e.y) if dir.y > 0.0 else (e.y - Y0)) / maxf(absf(dir.y), 1e-6))
			a -= dir * (t0 + 0.012)
			e += dir * (t1 + 0.012)
			var c := (a + e) * 0.5
			plank(wood, Vector3(c.x, c.y, -0.02 - way * 0.004), Vector3(a.distance_to(e), 0.024, 0.41), 0, oak.darkened(0.04 * m), Basis(Vector3.BACK, atan2(dir.y, dir.x)))
	# iron: a strap over each crossing of post and rail, studs
	for s: float in [-1.0, 1.0]:
		for y: float in [0.09, 1.02, 1.935]:
			P.sb(iron, Vector3(s * 1.15, y, 0.252), Vector3(0.108, 0.05, 0.012), 0.004, M.IRON, Basis(), 1)
			P.hbox(iron, Vector3(s * 1.15, y, 0.26), Vector3(0.022, 0.022, 0.014), M.IRON.lightened(0.1), Basis(Vector3.BACK, PI * 0.25))
	# the bottles, lying in the foot of each bin
	const R := 0.05
	var d1 := Vector2(w, h).normalized()
	var d2 := Vector2(-w, h).normalized()
	var up0 := (R + 0.013) / sin(atan2(w, h))
	var id := 0
	for e: Array in [[0.5, 0.5], [1.5, 0.5], [2.5, 0.5], [1.0, 1.0], [2.0, 1.0], [0.5, 1.5], [1.5, 1.5], [2.5, 1.5], [1.0, 0.0], [2.0, 0.0], [0.0, 1.0], [3.0, 1.0]]:
		var foot := Vector2(-X + float(e[0]) * w, Y0 + float(e[1]) * h - h * 0.5)
		id += 1
		var full: Array
		if float(e[1]) == 0.0:   # (on the case's own floor)
			full = [[-2, 0], [-1, 0], [0, 0], [1, 0], [-1, 1], [0, 1], [-2, 1]] if look == 0 else ([[-1, 0], [0, 0]] if id == 9 else [[1, 0]])
			for q: Array in full:
				_bottle(glass, Vector2(foot.x + (float(q[0]) + 0.5 + (0.5 if q[1] == 1 else 0.0)) * R * 2.12, Y0 + R + 0.002 + float(q[1]) * R * 1.76), R, d, float(q[0]) + id)
			continue
		if float(e[0]) == 0.0 or float(e[0]) == 3.0:   # (half a bin, against the side)
			var sd := 1.0 if float(e[0]) == 0.0 else -1.0
			if look == 0:
				for q in 3:
					_bottle(glass, Vector2(sd * (-X + R + 0.004), foot.y + up0 * 1.55 + q * R * 2.06), R, d, q + id)
			continue
		if look == 0:
			full = []
			for q in 10:   # (a heap ten high, a few drunk from its top row, one bin half gone, one empty)
				var row: int = [0, 1, 1, 2, 2, 2, 3, 3, 3, 3][q]
				var on: int = q - [0, 1, 3, 6][row]
				if id != 5 and not (id == 7 and q > 4) and not (row == 3 and d.f() < 0.3):
					full.append([on, row - on])
		else:
			full = [[[0, 0], [1, 0], [0, 1]], [], [[0, 0], [0, 1], [1, 0], [1, 1]], [[0, 0]], [[0, 0], [1, 0], [0, 1], [2, 0]], [], [[0, 0], [1, 0], [0, 1], [1, 1], [0, 2]], [[0, 0], [0, 1]]][id - 1]
		for q: Array in full:
			_bottle(glass, foot + Vector2(0, up0) + d1 * (float(q[0]) * R * 2.04) + d2 * (float(q[1]) * R * 2.04), R, d, float(q[0]) * 3.0 + float(q[1]) + id)
	# the cellarer's verdict, chalked on a slate
	var sc := Vector3(0.0, 1.8, 0.226)
	var tip := Basis(Vector3.BACK, 0.035 if look == 0 else -0.05)
	var word: String = "BAD YEAR" if look == 0 else "GOOD YEAR"
	var sw := 0.6
	slate.uv = Vector2.ZERO
	var c := corners(-sw * 0.5, sw * 0.5, -0.075, 0.075, -0.008, 0.008)
	for i in CORNERS:
		c[i] = sc + tip * (c[i] as Vector3)
	block(slate, c, 0.004, Color(0.13, 0.145, 0.16, 0.0), [4])
	for e: Array in [[0.0, 0.083, sw + 0.03, 0.02], [0.0, -0.083, sw + 0.03, 0.02], [-sw * 0.5 - 0.005, 0.0, 0.02, 0.17], [sw * 0.5 + 0.005, 0.0, 0.02, 0.17]]:
		plank(wood, sc + tip * Vector3(e[0], e[1], 0.002 if absf(float(e[1])) > 0.01 else 0.0), Vector3(e[2], e[3], 0.026), 0 if float(e[2]) > 0.1 else 1, oak.lightened(0.12), tip)
	for s: float in [-1.0, 1.0]:
		P.tube(iron, [sc + tip * Vector3(s * 0.2, 0.08, 0.0), Vector3(s * 0.2, 1.93, 0.214)], 0.004, M.IRON, 5)
	_chalk(slate, word, sc, tip, 0.054, d)
	var out := [["Case", wood.mesh(), "oak"], ["Iron", CP._end(iron, true), "iron"], ["Bottles", glass.mesh(), "glass"], ["Slate", slate.mesh(), "chalk"]]
	if look == 1:
		var kit := WebKit.new()
		Cobweb.web(kit, Vector3(X, Y1, 0.19), Vector3.LEFT, Vector3.DOWN, 0.34, 0.36, Vector3.BACK)
		Cobweb.web(kit, Vector3(-X, Y1, 0.17), Vector3.RIGHT, Vector3.DOWN, 0.22, 0.26, Vector3.BACK)
		out.append(["Web", CP._end(kit.k["cobweb"], true), "web"])
	return out


# (what cobweb.gd asks of the kit it draws into)
class WebKit:
	var k := {}

	func st(bucket: String) -> SurfaceTool:
		return FK.s(k, bucket)

	func grp(t: SurfaceTool) -> void:
		FK.grp(t)


# A bottle lying front to back at x, y: some neck out, some butt out.
static func _bottle(b: Bag, at: Vector2, r: float, d: Dice, id: float) -> void:
	var col: Color = GLASS[int(d.f() * 4.99)]
	var wax: Color = WAX[int(d.f() * 3.99)]
	var z := d.r(-0.012, 0.012)
	var neck := d.f() < 0.4
	var N := 6 if neck else 8
	var rows: Array     # [radius, z, wax?]
	if neck:
		rows = [[1.0, -0.06, 0], [1.0, 0.018, 0], [0.42, 0.08, 0], [0.32, 0.125, 1], [0.4, 0.13, 1], [0.39, 0.176, 1], [0.0, 0.184, 1]]
	else:
		rows = [[1.0, -0.06, 0], [1.0, 0.135, 0], [0.8, 0.15, 0], [0.0, 0.118, 0]]
	var turn := d.f() * TAU
	var g := []
	var cols := []
	var hard := {}
	for i in rows.size():
		var line := PackedVector3Array()
		for j in N + 1:
			var a := turn + TAU * (j % N) / N
			line.append(Vector3(at.x + cos(a) * r * float(rows[i][0]), at.y + sin(a) * r * float(rows[i][0]), z + float(rows[i][1])))
		g.append(line)
		var c := wax if rows[i][2] else col
		c.a = 0.4 if rows[i][2] else 1.0
		cols.append(c)
		if neck and i in [3, 4, 5]:
			hard[i] = true
	b.uv = Vector2(id * 0.37, at.y)
	skin(b, g, cols, func(i: int, j: int) -> Vector3:
		var a := turn + TAU * j / N
		return Vector3(cos(a), sin(a), 0.6 if i >= rows.size() - 2 else 0.0) if i < rows.size() - 1 else Vector3.BACK, true, hard)


# Words drawn in chalk strokes on a plane at `at` turned by `bas`, letters h high.
const LETTERS := {
	"A": [[0, 0, 0.45, 1], [0.45, 1, 0.9, 0], [0.18, 0.38, 0.74, 0.38]], "B": [[0, 0, 0, 1], [0, 1, 0.55, 0.95], [0.55, 0.95, 0.6, 0.62], [0.6, 0.62, 0, 0.53], [0, 0.53, 0.72, 0.42], [0.72, 0.42, 0.68, 0.06], [0.68, 0.06, 0, 0]],
	"D": [[0, 0, 0, 1], [0, 1, 0.5, 0.9], [0.5, 0.9, 0.78, 0.52], [0.78, 0.52, 0.5, 0.08], [0.5, 0.08, 0, 0]], "E": [[0, 0, 0, 1], [0, 1, 0.65, 0.98], [0, 0.52, 0.5, 0.53], [0, 0, 0.68, 0.02]],
	"G": [[0.76, 0.82, 0.42, 1], [0.42, 1, 0.05, 0.75], [0.05, 0.75, 0.03, 0.27], [0.03, 0.27, 0.4, 0], [0.4, 0, 0.78, 0.15], [0.78, 0.15, 0.78, 0.46], [0.78, 0.46, 0.45, 0.45]],
	"O": [[0.42, 1, 0.06, 0.76], [0.06, 0.76, 0.04, 0.26], [0.04, 0.26, 0.42, 0], [0.42, 0, 0.8, 0.25], [0.8, 0.25, 0.78, 0.76], [0.78, 0.76, 0.42, 1]],
	"R": [[0, 0, 0, 1], [0, 1, 0.55, 0.93], [0.55, 0.93, 0.58, 0.6], [0.58, 0.6, 0, 0.5], [0.22, 0.5, 0.7, 0]], "Y": [[0, 1, 0.42, 0.5], [0.86, 1, 0.42, 0.5], [0.42, 0.5, 0.4, 0]],
}


static func _chalk(b: Bag, word: String, at: Vector3, bas: Basis, h: float, d: Dice) -> void:
	var total := 0.0
	for c in word:
		total += 0.5 if c == " " else 1.12
	var x := -total * h * 0.5
	for c in word:
		if c == " ":
			x += 0.5 * h
			continue
		var dy := d.r(-0.05, 0.05) * h
		for s: Array in LETTERS[c]:
			var p := Vector2(x + float(s[0]) * h, (float(s[1]) - 0.5) * h + dy)
			var q := Vector2(x + float(s[2]) * h, (float(s[3]) - 0.5) * h + dy)
			var e := (q - p).normalized()
			p -= e * 0.003
			q += e * 0.003
			var n := Vector2(-e.y, e.x)
			var w0 := d.r(0.0032, 0.0046)
			var w1 := d.r(0.0028, 0.0044)
			var zz := 0.0125 + d.f() * 0.0008
			var from := b.v.size()
			b.face(at + bas * Vector3(p.x + n.x * w0, p.y + n.y * w0, zz), at + bas * Vector3(p.x - n.x * w0, p.y - n.y * w0, zz), at + bas * Vector3(q.x - n.x * w1, q.y - n.y * w1, zz), at + bas * Vector3(q.x + n.x * w1, q.y + n.y * w1, zz), Color(0.86, 0.85, 0.8, 1.0), bas * Vector3.BACK)
			for k in range(from, b.v.size()):
				b.u[k] = Vector2(b.v[k].x, b.v[k].y)
		x += 1.12 * h


# ---------------------------------------------------------------- all of them

# kind, look -> [[mesh's name, mesh, material (undercroft_shaders.gd)], ...]
static func build(kind: String, look: int) -> Array:
	match kind:
		"uc_vault": return [["Stone", _vault(look).mesh(), "hung"]]
		"uc_column": return [["Stone", _column(3.0, 0.575).mesh(), "column"]]
		"uc_column_tall": return [["Stone", _column(6.0, 0.7).mesh(), "column"]]
		"uc_arch": return [["Stone", _arch().mesh(), "stone"]]
		"uc_crawl": return [["Stone", _crawl().mesh(), "stone"]]
		"uc_door_arch": return _portal()
		"uc_stair": return _stair(look)
		"uc_runner": return [["Runner", _carpet(look == 1).mesh(), "runner"]]
		"uc_hearth": return _hearth()
		"uc_niche": return _niche(look)
		"uc_wine_rack": return _wine(look)
	return []
