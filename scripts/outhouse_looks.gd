# The outhouse's four dressier looks (outhouse.gd LOOKS 4 to 7), each a shape of its own round the same floor, doorway and hinge, so
# the door, the bench and the demon are the plain one's. (8 to 11 are outhouse_privies.gd's, drawn with this file's kit.)
#   TIMBER  half-timbered on a pale stone footing, blue shutters, a steep gable roof of pale blue shingles
#   HEAVEN  white and gold: a column at each corner, a cornice, a ribbed sky-blue dome, a halo over it
#   GARDEN  sage lap boards, a thick thatch lifting its brow over the door, roses climbing round it
#   SEA     half a boat stood on its end: lapped strakes for its sides and back, its stem for a peak, striped boards in its mouth
# build(k, o, look) fills outhouse.gd's buckets ("House", "Door", "" for what lies on the ground), solids(o, look) says what is
# solid in the walk-in one. The big one (o.w over 1.2) is drawn finer than the prop. All our own shapes.
extends RefCounted

const OH = preload("res://scripts/outhouse.gd")
const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const TS = preload("res://scripts/tool_shapes.gd")

const TIMBER := 4
const HEAVEN := 5
const GARDEN := 6
const SEA := 7

# What differs from outhouse.gd SMALL and BIG. eave: the wall's top and the ceiling; ridge: the top of it all (or near it)
const DIMS := {
	TIMBER: [{"eave": 1.78, "ridge": 2.5, "foot": 0.33, "ox": 0.11, "oz": 0.14}, {"eave": 2.29, "ridge": 3.39, "foot": 0.46, "ox": 0.16, "oz": 0.2}],
	HEAVEN: [{"eave": 1.8, "ridge": 2.5}, {"eave": 2.3, "ridge": 3.3}],
	GARDEN: [{"eave": 1.76, "ridge": 2.5, "ox": 0.13, "oz": 0.14}, {"eave": 2.27, "ridge": 3.3, "ox": 0.2, "oz": 0.21}],
	SEA: [{"eave": 1.72, "ridge": 2.5, "round": true}, {"eave": 2.22, "ridge": 3.3, "round": true}],   # (round: no square corners at the back)
}

const GOLD := Color(0.88, 0.66, 0.24, 0.0)
const HONEY := Color(0.73, 0.53, 0.33)
const LEAF := Color(0.25, 0.42, 0.16, 0.35)


static func dims(o: Dictionary, look: int) -> Dictionary:
	var d := o.duplicate()
	d["tilt"] = 0.0   # (these stand straight)
	d.merge(DIMS[look][1 if _big(o) else 0], true)
	return d


static func _big(o: Dictionary) -> bool:
	return float(o["w"]) > 1.2


static func build(k: Dictionary, o: Dictionary, look: int) -> void:
	k["@House"] = Transform3D()
	k["@Door"] = Transform3D(Basis(), OH._hinge(o))
	match look:
		TIMBER: _timbered(k, o)
		HEAVEN: _heaven(k, o)
		GARDEN: _garden(k, o)
		SEA: _sea(k, o)


# ---------------------------------------------------------------- the kit

static func _s(k: Dictionary, b: String, part := "House") -> SurfaceTool:
	return MS._s(k, b, part)


static func _h(i: float, s := 0.0) -> float:
	return MS._h(i, s)


# The wall on side i (0 front, 1 right, 2 back, 3 left): x along it, y up from the ground, its outer face at z = 0.
static func _wall(o: Dictionary, i: int) -> Transform3D:
	var b := Basis(Vector3.UP, i * PI * 0.5)
	return Transform3D(b, b * Vector3(0, 0, float(o["d"] if i % 2 == 0 else o["w"]) * 0.5))


static func _long(o: Dictionary, i: int) -> float:   # (half its length)
	return float(o["w"] if i % 2 == 0 else o["d"]) * 0.5


# A slat along +y of xf, from y = 0 to l, w wide, its back at z = 0 (not drawn: it lies on something), its face at z = th, its long
# edges knocked off. caps: 1 its foot, 2 its head, 4 its back after all. UVs metres along and across it; alpha 1 on the face, 0 where it is rubbed.
static func _slat(st: SurfaceTool, xf: Transform3D, l: float, w: float, th: float, col: Color, seed: float, caps := 3, e := 0.004) -> void:
	var h := w * 0.5
	e = minf(e, minf(h, th) * 0.45)
	var worn := Color(col, 0.0) if col.a > 0.95 else col
	var q := func(x: float, y: float, z: float, c: Color) -> Array: return [xf * Vector3(x, y, z), c, Vector2(y, x)]
	FK.grp(st, seed)
	FK.quad(st, q.call(-h + e, 0.0, th, col), q.call(h - e, 0.0, th, col), q.call(h - e, l, th, col), q.call(-h + e, l, th, col), xf.basis.z)
	for s: float in [-1.0, 1.0]:
		FK.grp(st, seed)
		FK.quad(st, q.call(s * (h - e), 0.0, th, col), q.call(s * h, 0.0, th - e, worn), q.call(s * h, l, th - e, worn), q.call(s * (h - e), l, th, col), xf.basis * Vector3(s, 0, 1))
		FK.grp(st, seed)
		FK.quad(st, q.call(s * h, 0.0, th - e, worn), q.call(s * h, 0.0, 0.0, col), q.call(s * h, l, 0.0, col), q.call(s * h, l, th - e, worn), xf.basis * Vector3(s, 0, 0))
	if caps & 4:
		FK.grp(st, seed)
		FK.quad(st, q.call(-h, 0.0, 0.0, col), q.call(h, 0.0, 0.0, col), q.call(h, l, 0.0, col), q.call(-h, l, 0.0, col), -xf.basis.z)
	for up in 2:
		if not caps & (1 << up):
			continue
		FK.grp(st, seed)
		var y := l * up
		var c := []
		for p: Vector2 in [Vector2(-h, 0), Vector2(h, 0), Vector2(h, th - e), Vector2(h - e, th), Vector2(-h + e, th), Vector2(-h, th - e)]:
			c.append([xf * Vector3(p.x, y, p.y), col.darkened(0.12), Vector2(100.0 + p.x, p.y)])
		for i in range(1, 5):
			FK.tri(st, c[0], c[i], c[i + 1], xf.basis.y * (up * 2.0 - 1.0))


# The same without the knocked-off edges, for the thin pieces of the small one.
static func _lath(st: SurfaceTool, xf: Transform3D, a: Vector2, b: Vector2, w: float, z: float, th: float, col: Color, seed: float, caps := 3) -> void:
	var y := (b - a).normalized()
	_box(st, xf * Transform3D(Basis(Vector3(y.x, y.y, 0), Vector3(-y.y, y.x, 0), Vector3.BACK), Vector3(a.x, a.y, z)), Vector3(0, -w * 0.5, 0), Vector3(a.distance_to(b), w * 0.5, th), col, seed, "z" + ("" if caps & 1 else "x") + ("" if caps & 2 else "X"))


# The same as _slat, from a to b in xf's x-y plane, lying at height z on it.
static func _strip(st: SurfaceTool, xf: Transform3D, a: Vector2, b: Vector2, w: float, z: float, th: float, col: Color, seed: float, caps := 3, e := 0.004) -> void:
	var y := (b - a).normalized()
	_slat(st, xf * Transform3D(Basis(Vector3(y.y, -y.x, 0), Vector3(y.x, y.y, 0), Vector3.BACK), Vector3(a.x, a.y, z)), a.distance_to(b), w, th, col, seed, caps, e)


# A plain box from a to b, without the sides named in `skip` (X its +x side, x its -x side...). UVs in metres, y up a wall. `back`
# another color for its -z side.
static func _box(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, col: Color, seed := 0.1, skip := "", back := Color(-1, 0, 0)) -> void:
	for f in 6:
		if "XxYyZz"[f] in skip:
			continue
		var ax := f / 2
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		var out := Vector3.ZERO
		out[ax] = 1.0 if f % 2 == 0 else -1.0
		var c := []
		for p: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var v := Vector3.ZERO
			v[ax] = b[ax] if f % 2 == 0 else a[ax]
			v[u] = lerpf(a[u], b[u], p.x)
			v[w] = lerpf(a[w], b[w], p.y)
			c.append([xf * v, back if f == 5 and back.r >= 0.0 else col, [Vector2(v.z, v.y), Vector2(v.x, v.z), Vector2(v.x, v.y)][ax]])
		FK.grp(st, seed)
		FK.quad(st, c[0], c[1], c[2], c[3], xf.basis * out)


# A box whose upper and upright edges are knocked off by e, its foot not drawn: steps, mouldings, slabs.
static func _slab(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, e: float, uv: Callable, col: Color, seed: float, under := false) -> void:
	var worn := Color(col, 0.0) if col.a > 0.95 else col
	var put := func(p: Array, out: Vector3) -> void:
		FK.grp(st, seed)
		var c := []
		for v: Array in p:
			c.append([xf * (v[0] as Vector3), worn if v[1] else col, uv.call(v[0])])
		if c.size() == 3:
			FK.tri(st, c[0], c[1], c[2], xf.basis * out)
		else:
			FK.quad(st, c[0], c[1], c[2], c[3], xf.basis * out)
	put.call([[Vector3(a.x + e, b.y, a.z + e), false], [Vector3(b.x - e, b.y, a.z + e), false], [Vector3(b.x - e, b.y, b.z - e), false], [Vector3(a.x + e, b.y, b.z - e), false]], Vector3.UP)
	if under:
		put.call([[Vector3(a.x, a.y, a.z), false], [Vector3(b.x, a.y, a.z), false], [Vector3(b.x, a.y, b.z), false], [Vector3(a.x, a.y, b.z), false]], Vector3.DOWN)
	for s: float in [0.0, 1.0]:
		var x := lerpf(a.x, b.x, s)
		var z := lerpf(a.z, b.z, s)
		var n := s * 2.0 - 1.0
		put.call([[Vector3(x, a.y, a.z), false], [Vector3(x, a.y, b.z), false], [Vector3(x, b.y - e, b.z), true], [Vector3(x, b.y - e, a.z), true]], Vector3(n, 0, 0))
		put.call([[Vector3(x, b.y - e, a.z), true], [Vector3(x, b.y - e, b.z), true], [Vector3(x - n * e, b.y, b.z - e), false], [Vector3(x - n * e, b.y, a.z + e), false]], Vector3(n, 1, 0))
		put.call([[Vector3(a.x, a.y, z), false], [Vector3(b.x, a.y, z), false], [Vector3(b.x, b.y - e, z), true], [Vector3(a.x, b.y - e, z), true]], Vector3(0, 0, n))
		put.call([[Vector3(a.x, b.y - e, z), true], [Vector3(b.x, b.y - e, z), true], [Vector3(b.x - e, b.y, z - n * e), false], [Vector3(a.x + e, b.y, z - n * e), false]], Vector3(0, 1, n))


# A stone (or a tile) lying on xf's x-y plane at z0: its face at z1, its four edges sloped back to the bed.
static func _stone(st: SurfaceTool, xf: Transform3D, r: Rect2, z0: float, z1: float, e: float, uv: Callable, col: Color, seed: float) -> void:
	var out := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var face := []
	var foot := []
	var i2 := r.grow(-e)
	for p: Vector2 in [i2.position, Vector2(i2.end.x, i2.position.y), i2.end, Vector2(i2.position.x, i2.end.y)]:
		face.append([xf * Vector3(p.x, p.y, z1), col, uv.call(Vector3(p.x, p.y, z1))])
	for p: Vector2 in out:
		foot.append([xf * Vector3(p.x, p.y, z0), Color(col, 0.0), uv.call(Vector3(p.x, p.y, z0))])
	FK.grp(st, seed)
	FK.quad(st, face[0], face[1], face[2], face[3], xf.basis.z)
	for i in 4:
		var j := (i + 1) % 4
		var n: Vector2 = ((out[i] as Vector2) + out[j]) * 0.5 - r.get_center()
		FK.grp(st, seed)
		FK.quad(st, foot[i], foot[j], face[j], face[i], xf.basis * Vector3(signf(n.x) if absf(n.x) > 0.0001 else 0.0, signf(n.y) if absf(n.y) > 0.0001 else 0.0, 1.0))


# A shape sawn out of a board: pts in xf's x-y plane, from z0 to z1.
static func _cut(st: SurfaceTool, xf: Transform3D, pts: PackedVector2Array, z0: float, z1: float, col: Color, seed: float, back := true, smooth := false) -> void:
	var tris := Geometry2D.triangulate_polygon(pts)
	if tris.is_empty():
		push_error("outhouse_looks: an outline crosses itself")
	for s: float in ([1.0, -1.0] if back else [1.0]):
		FK.grp(st, seed)
		for t in range(0, tris.size(), 3):
			var q := []
			for j in 3:
				var p := pts[tris[t + j]]
				q.append([xf * Vector3(p.x, p.y, z1 if s > 0.0 else z0), col, p])
			FK.tri(st, q[0], q[1], q[2], xf.basis.z * s)
	var way := signf(TS._area(Array(pts)))
	FK.grp(st, seed)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var t := (b - a).normalized()
		if not smooth:
			FK.grp(st, seed)
		var c := col.darkened(0.14)
		FK.quad(st, [xf * Vector3(a.x, a.y, z0), c, a], [xf * Vector3(b.x, b.y, z0), c, b], [xf * Vector3(b.x, b.y, z1), c, b], [xf * Vector3(a.x, a.y, z1), c, a], xf.basis * Vector3(t.y * way, -t.x * way, 0))


# A ring of round section about xf's y axis.
static func _torus(st: SurfaceTool, xf: Transform3D, r: float, t: float, n: int, m: int, col: Callable, seed := 0.2) -> void:
	MS._sheet(st, n, m, func(i: int, j: int) -> Array:
		var a := TAU * (i % n) / n
		var b := TAU * (j % m) / m
		return [xf * Vector3(cos(a) * (r + t * cos(b)), t * sin(b), sin(a) * (r + t * cos(b))), col.call(float(i) / n), Vector2(a * r, b * t)],
		func(p: Vector3) -> Vector3:
			var l := xf.affine_inverse() * p
			var c := Vector3(l.x, 0, l.z).normalized() * r
			return xf.basis * (l - c), seed)


# ---------------------------------------------------------------- what they all have: floor, ceiling, bench, door

# w0, d0: how far the floor goes out under the walls.
static func _floor(k: Dictionary, o: Dictionary, col: Color, inset := 0.004, back := Callable()) -> void:   # (back(x): how far back it goes there)
	var W: float = o["w"]
	var D: float = o["d"]
	var n := 7 if _big(o) else 5
	var hw := (W - 0.09) * 0.5 / n
	for i in n:
		var r := _h(i, 0.7)
		var x := (2.0 * i + 1.0 - n) * hw
		var ends := [D * 0.5 - 0.004, D * 0.5 - 0.004]
		if back.is_valid():
			ends = [back.call(x - hw), back.call(x + hw)]
		OH._plank(_s(k, "x_stave"), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, float(o["base"]) + 0.014, 0)), -hw + 0.0015, hw - 0.0015, -D * 0.5 + inset, ends[0], ends[1], OH.TH, col.darkened(0.14 * r), col.darkened(0.4), r, true)


static func _ceiling(k: Dictionary, o: Dictionary, col: Color, bucket := "x_stave") -> void:
	var W: float = o["w"]
	var D: float = o["d"]
	var n := 5 if _big(o) else 2
	for i in n:
		var x0 := lerpf(-W, W, float(i) / n) * 0.5
		var x1 := lerpf(-W, W, float(i + 1) / n) * 0.5
		FK.grp(_s(k, bucket), _h(i, 0.2))
		var y := float(o["eave"]) - 0.016
		var c := col.darkened(0.1 * _h(i, 0.6))
		var q := func(x: float, z: float) -> Array: return [Vector3(x, y, z), c, Vector2(z, x)]
		FK.quad(_s(k, bucket), q.call(x0, -D * 0.5), q.call(x1, -D * 0.5), q.call(x1, D * 0.5), q.call(x0, D * 0.5), Vector3.DOWN)
	var up := func(x: float, z: float) -> Array: return [Vector3(x * W * 0.499, float(o["eave"]) - 0.008, z * D * 0.499), col.darkened(0.5), Vector2(z, x)]
	FK.grp(_s(k, bucket), 0.2)   # (its upper side: nobody sees it, but the sun does)
	FK.quad(_s(k, bucket), up.call(-1.0, -1.0), up.call(1.0, -1.0), up.call(1.0, 1.0), up.call(-1.0, 1.0), Vector3.UP)


# The seat, its hole and the roll on its peg (outhouse.gd's own, with fewer corners in the prop). hx: how far it runs either side.
# wide(z): how far at that depth, where the back is round: the seat gets a shaped piece at either end then.
static func _bench(k: Dictionary, o: Dictionary, col: Color, wall: float, hx: float, wide := Callable()) -> void:
	var big := _big(o)
	var y0: float = float(o["base"]) + OH.TH + 0.002
	var s: float = o["seat"]
	var zb := -float(o["d"]) * 0.5 + wall
	var zf := zb + s
	var wood := _s(k, "x_stave")
	var n := 3 if big else 2
	var fx: float = wide.call(zf - 0.03 - OH.TH) if wide.is_valid() else hx
	for i in n:
		var high := (s - OH.TH - 0.004) / n
		var r := _h(i, 0.3)
		_strip(wood, Transform3D(Basis(), Vector3(0, 0, zf - 0.03 - OH.TH)), Vector2(-fx, y0 + high * (i + 0.5)), Vector2(fx, y0 + high * (i + 0.5)), high - 0.003, 0.0, OH.TH, col.darkened(0.08 + 0.12 * r), r, 4 if wide.is_valid() else 0)
	var hole := PackedVector2Array()
	for i in (28 if big else 18):
		var d := Vector2.from_angle(TAU * i / (28.0 if big else 18.0))
		hole.append(Vector2(d.x * 0.1375, d.y * 0.119))
	var mid := Vector3(0, y0 + s - OH.TH * 0.5, (zb + zf) * 0.5)
	# (turned a quarter, so its grain runs along the bench)
	OH._holed(wood, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), mid), Rect2(-hx, -s * 0.5 - 0.006, hx * 2.0, s), _turned(hole), OH.TH, col, col.darkened(0.6), 0.44)
	if wide.is_valid():
		for sx: float in [-1.0, 1.0]:
			var end := PackedVector2Array([Vector2(sx * (hx + 0.002), -s * 0.5 - 0.006), Vector2(sx * (hx + 0.002), s * 0.5 - 0.008)])
			for i in 7:
				var z := lerpf(zb + 0.012, zf + 0.006, i / 6.0)
				end.append(Vector2(sx * maxf(float(wide.call(z)), hx + 0.004), mid.z - z))
			_cut(wood, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), mid), end, -OH.TH * 0.5, OH.TH * 0.5, col.darkened(0.06), 0.6 + 0.2 * sx)
	FK.into(_s(k, "x_pitch"), Transform3D(Basis(), mid - Vector3(0, 0.09, 0)), func(t: SurfaceTool) -> void: FK.disc(t, 0.19, 0.0, Color(0.02, 0.018, 0.015, 0.0), 12))
	if wide.is_valid():   # (there is a way round behind it: its underside too)
		FK.into(_s(k, "x_pitch"), Transform3D(Basis(Vector3.RIGHT, PI), mid - Vector3(0, 0.094, 0)), func(t: SurfaceTool) -> void: FK.disc(t, 0.19, 0.0, Color(0.02, 0.018, 0.015, 0.0), 12))
	var pr := 0.052
	var at := Vector3(minf(hx * 0.6, 0.34), y0 + s + 0.27, zb + pr + 0.03)
	var white := Color(0.95, 0.94, 0.9)
	FK.into(_s(k, "x_towel"), Transform3D(Basis(Vector3.BACK, -PI * 0.5), at - Vector3(0.05, 0, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.019, 0.0, Color(white, 0.0)], [pr, 0.0], [pr, 0.0, white, true], [pr, 0.1], [pr, 0.1, Color(white, 0.0), true], [0.019, 0.1]], 22 if big else 12, 0.2))
	FK.sweep(wood, [at - Vector3(0.075, 0, 0), at + Vector3(0.075, 0, 0)], [0.012, 0.012], col.darkened(0.2), 8 if big else 5)
	for sx: float in [-1.0, 1.0]:
		_box(wood, Transform3D(), Vector3(at.x + sx * 0.068 - 0.008, at.y - 0.025, zb - 0.004), Vector3(at.x + sx * 0.068 + 0.008, at.y + 0.025, at.z + 0.02), col.darkened(0.25), 0.4, "z")
	if big:
		TS._loft(_s(k, "x_towel"), [[at + Vector3(0, 0.0, pr + 0.0005), 0.048, 0.0012, white], [at + Vector3(0, -0.06, pr + 0.001), 0.048, 0.0012], [at + Vector3(0, -0.13, pr + 0.006), 0.048, 0.0012], [at + Vector3(0.004, -0.17, pr + 0.016), 0.048, 0.0012]], Vector3.RIGHT, white, 0.35, 2, 8)
		return
	var sheet := [[0.0, pr + 0.0005], [-0.06, pr + 0.001], [-0.13, pr + 0.006], [-0.17, pr + 0.016]]
	MS._sheet(_s(k, "x_towel"), 3, 1, func(i: int, j: int) -> Array: return [at + Vector3((j * 2.0 - 1.0) * 0.048 + 0.001 * i, sheet[i][0], sheet[i][1] + 0.0008), white, Vector2(j * 0.1, i * 0.05)], Vector3.BACK)
	MS._sheet(_s(k, "x_towel"), 3, 1, func(i: int, j: int) -> Array: return [at + Vector3((j * 2.0 - 1.0) * 0.048 + 0.001 * i, sheet[i][0], sheet[i][1] - 0.0004), white.darkened(0.1), Vector2(j * 0.1, i * 0.05)], Vector3.FORWARD)


static func _turned(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in p:
		out.append(Vector2(v.y, v.x))
	return out


# The casing round the doorway: two uprights and (head) a board across them.
static func _casing(k: Dictionary, o: Dictionary, bucket: String, col: Color, cw: float, th := 0.02, head := true) -> void:
	var dw: float = o["dw"]
	var top: float = float(o["base"]) + float(o["dh"])
	var f := Transform3D(Basis(), Vector3(0, 0, float(o["d"]) * 0.5))
	for sx: float in [-1.0, 1.0]:
		_strip(_s(k, bucket), f, Vector2(sx * (dw + cw) * 0.5, float(o["base"]) + 0.006), Vector2(sx * (dw + cw) * 0.5, top + 0.003), cw, 0.0005, th, col, 0.3 + 0.2 * sx, 1)
	if head:
		_strip(_s(k, bucket), f, Vector2(-dw * 0.5 - cw - 0.012, top + 0.004 + cw * 0.5), Vector2(dw * 0.5 + cw + 0.012, top + 0.004 + cw * 0.5), cw, 0.0005, th + 0.004, col, 0.8, 3)


# The door, its hinge line on y at the origin, shut, as outhouse.gd _door. `d`: col, back (its inside), wood (bucket), hole (the
# shape cut through its middle board, about its middle, 1 its half height), metal (bucket), iron (color), style
static func _door(k: Dictionary, o: Dictionary, d: Dictionary) -> void:
	var w: float = float(o["dw"]) - 0.008
	var h: float = float(o["dh"]) - 0.02
	var big := _big(o)
	var n: int = d.get("boards", 5 if big else 3)
	var col: Color = d["col"]
	var back: Color = d["back"]
	var st := _s(k, d["wood"], "Door")
	var z := -0.02
	var f := z + OH.TH * 0.5
	var pw := w / n
	var hr: float = d.get("r", 0.09)
	var gap: float = d.get("gap", 0.0015)
	var hy: float = h - (0.26 if big else 0.22) - hr
	for i in n:
		var a := pw * i + gap
		var b := pw * (i + 1) - gap
		var r := _h(i, 0.66)
		var c := col.darkened(0.1 * (1.0 - r))
		if i == n / 2:
			var hole := PackedVector2Array()
			for p: Vector2 in d["hole"]:
				hole.append(Vector2((a + b) * 0.5, hy) + p * hr)
			var on_end := PackedVector2Array()   # (sawn lying down, so the brush strokes run up the door)
			for p in hole:
				on_end.append(Vector2(p.y, -p.x))
			OH._holed(st, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0, z)), Rect2(0.0, -b, h, b - a), on_end, OH.TH, c, back, r)
		else:
			OH._plank(st, Transform3D(Basis(), Vector3(0, 0, z)), a, b, 0.0, h, h, OH.TH, c, back.darkened(0.1 * r), r, true)
	var me := Transform3D(Basis(), Vector3(0, 0, f))
	var y1 := 0.3 if big else 0.24
	var y2 := hy - hr - (0.12 if big else 0.1)
	var bw := 0.11 if big else 0.085
	var trim: Color = d.get("trim", col.darkened(0.12))
	var tb: String = d.get("trim_wood", d["wood"])
	var tst := _s(k, tb, "Door")
	var metal := _s(k, d["metal"], "Door")
	var iron: Color = d["iron"]
	match d["style"]:
		"brace":   # (two battens and a brace)
			for y: float in [y1, y2]:
				_strip(tst, me, Vector2(0.012, y), Vector2(w - 0.012, y), bw, 0.0, 0.018, trim, 0.2 + y * 0.3)
			var p0 := Vector2(0.07, y1 + bw * 0.5 + 0.006)
			var p1 := Vector2(w - 0.07, y2 - bw * 0.5 - 0.006)
			var u := (p1 - p0).normalized()
			_strip(tst, me, p0 + u * bw * 0.42 * u.x / u.y, p1 - u * bw * 0.42 * u.x / u.y, bw * 0.84, 0.0, 0.015, trim.darkened(0.05), 0.71)
		"frame":   # (stiles and rails round two panels, a bead inside them)
			var sw := 0.075 if not big else 0.1
			for x: float in [sw * 0.5 + 0.004, w - sw * 0.5 - 0.004]:
				_strip(tst, me, Vector2(x, 0.004), Vector2(x, h - 0.004), sw, 0.0, 0.016, trim, 0.2 + x * 0.3)
			for y: float in [sw * 0.6 + 0.004, h * 0.46, h - sw * 0.5 - 0.004]:
				_strip(tst, me, Vector2(sw + 0.0045, y), Vector2(w - sw - 0.0045, y), sw * (1.2 if y < 0.2 else 1.0), 0.0, 0.0155, trim, 0.4 + y * 0.2, 0)
			for r2: Rect2 in [Rect2(sw + 0.005, sw * 1.2 + 0.005, w - 2.0 * sw - 0.01, h * 0.46 - sw * 1.7 - 0.01), Rect2(sw + 0.005, h * 0.46 + sw * 0.5 + 0.001, w - 2.0 * sw - 0.01, h * 0.54 - sw * 1.5 - 0.006)]:
				_bead(tst if d.get("plain", false) else metal, me, r2, 0.011 if not big else 0.014, 0.0, 0.012, trim.darkened(0.06) if d.get("plain", false) else iron)
		"ledges":   # (three battens, no brace)
			for y: float in [y1, lerpf(y1, y2, 0.5), y2]:
				_strip(tst, me, Vector2(0.012, y), Vector2(w - 0.012, y), bw * 0.86, 0.0, 0.018, trim, 0.2 + y * 0.3)
		"cross":   # (a border all round, a rail under the hole, crossed boards below it)
			var sw := 0.055 if not big else 0.078
			for x: float in [sw * 0.5 + 0.003, w - sw * 0.5 - 0.003]:
				_strip(tst, me, Vector2(x, 0.004), Vector2(x, h - 0.004), sw, 0.0, 0.0165, trim, 0.2 + x * 0.3)
			for y: float in [sw * 0.5 + 0.004, y2, h - sw * 0.5 - 0.004]:
				_strip(tst, me, Vector2(sw + 0.003, y), Vector2(w - sw - 0.003, y), sw, 0.0, 0.0155, trim, 0.4 + y * 0.2, 0)
			for s: float in [-1.0, 1.0]:   # (one a little thinner than the other, where they cross)
				var a := Vector2(w * 0.5 - s * (w * 0.5 - sw - 0.003), sw + 0.004)
				var b := Vector2(w * 0.5 + s * (w * 0.5 - sw - 0.003), y2 - sw * 0.5)
				var g := (b - a).normalized()
				_strip(tst, me, a + g * sw * 0.42, b - g * sw * 0.42, sw * 0.8, 0.0, 0.0125 if s > 0.0 else 0.0105, trim.darkened(0.05), 0.6 + 0.2 * s, 3)
	var by_strap: bool = d.get("strap", true)
	for y: float in [y1, y2]:   # strap hinges, their eyes round the pins
		var th: float = {"brace": 0.018, "ledges": 0.018}.get(d["style"], 0.0165)
		if by_strap:
			var l := w * 0.5
			var pts := PackedVector2Array([Vector2(0.004, y - 0.015), Vector2(l * 0.72, y - 0.009), Vector2(l * 0.8, y - 0.02), Vector2(l, y), Vector2(l * 0.8, y + 0.02), Vector2(l * 0.72, y + 0.009), Vector2(0.004, y + 0.015)])
			_cut(metal, me, pts, th, th + 0.005, iron, 0.3, false)
			for u: float in ([0.12, 0.4, 0.66] if big else [0.4]):
				MS._turn(metal, me * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(l * u, y, th + 0.004)), [[0.0075, 0.0, iron], [0.005, 0.0045], [0.0, 0.0055]], 7)
		var pin := Vector3(-0.004, y, f + 0.021)
		MS._turn(metal, Transform3D(Basis(), pin - Vector3(0, 0.028, 0)), [[0.0, 0.0, iron], [0.011, 0.0], [0.011, 0.056], [0.0, 0.056]], 10 if big else 7)
	var kx := w - (0.05 if d["style"] == "frame" or not big else 0.07) + (0.02 if d["style"] == "cross" else 0.0)
	var knob := me * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(kx, h * 0.52, 0.0145 if d["style"] in ["frame", "cross"] else 0.0))
	MS._turn(metal, knob, FK.curve([[0.024, 0.0, iron], [0.022, 0.005, iron, false, true], [0.009, 0.01], [0.009, 0.024], [0.023, 0.036], [0.02, 0.05], [0.0, 0.055]], 2) if big else [[0.022, 0.0, iron], [0.02, 0.006], [0.009, 0.01], [0.01, 0.022], [0.022, 0.034], [0.017, 0.048], [0.0, 0.053]], 14 if big else 8)


# A thin raised line round a rectangle of a wall.
static func _bead(st: SurfaceTool, xf: Transform3D, r: Rect2, w: float, z: float, th: float, col: Color, seed := 0.3) -> void:
	var h := w * 0.5
	_strip(st, xf, Vector2(r.position.x + h, r.position.y), Vector2(r.position.x + h, r.end.y), w, z, th, col, seed)
	_strip(st, xf, Vector2(r.end.x - h, r.position.y), Vector2(r.end.x - h, r.end.y), w, z, th, col, seed)
	_strip(st, xf, Vector2(r.position.x + w, r.position.y + h), Vector2(r.end.x - w, r.position.y + h), w, z, th * 0.96, col, seed, 0)
	_strip(st, xf, Vector2(r.position.x + w, r.end.y - h), Vector2(r.end.x - w, r.end.y - h), w, z, th * 0.96, col, seed, 0)


# The shapes cut in the doors, 1 their half height or so.
static func _moon() -> PackedVector2Array:
	return OH._moon(Vector2.ZERO, 1.0)


static func _heart() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0 + 0.02
		out.append(Vector2(0.98 * pow(sin(t), 3.0), 0.06 + (13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 15.5))
	return out


static func _cloud(s := 1.0) -> PackedVector2Array:   # (three puffs on a flat foot)
	var out := PackedVector2Array([Vector2(-1.15, -0.55) * s, Vector2(1.15, -0.55) * s])
	for c: Array in [[Vector2(0.98, -0.18), 0.4, -1.2, 1.25], [Vector2(0.38, 0.12), 0.62, 0.35, 2.0], [Vector2(-0.42, 0.08), 0.48, 1.35, 2.75], [Vector2(-1.0, -0.2), 0.37, 1.6, 4.1]]:
		for i in 6:
			out.append(((c[0] as Vector2) + Vector2.from_angle(lerpf(c[2], c[3], i / 5.0)) * float(c[1])) * s)
	var hull := PackedVector2Array()
	for p in out:
		if hull.is_empty() or hull[-1].distance_to(p) > 0.05 * s:
			hull.append(p)
	return hull


static func _round(n := 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(Vector2.from_angle(TAU * i / n))
	return out


# A board wall with a window's hole in it or none, both its faces drawn: from (x0, y0) to (x1, y1), `th` thick behind z = 0.
static func _panel(st: SurfaceTool, xf: Transform3D, r: Rect2, th: float, col: Color, inside: Color, seed: float, hole := Rect2()) -> void:
	if hole.has_area():
		OH._holed(st, xf * Transform3D(Basis(), Vector3(0, 0, -th * 0.5)), r, PackedVector2Array([hole.position, Vector2(hole.position.x, hole.end.y), hole.end, Vector2(hole.end.x, hole.position.y)]), th, col, inside, seed)
	else:
		_box(st, xf, Vector3(r.position.x, r.position.y, -th), Vector3(r.end.x, r.end.y, 0.0), col, seed, "", inside)


# The walls all four sides, front in three pieces. holes: {side: Rect2}
static func _walls(k: Dictionary, o: Dictionary, bucket: String, th: float, col: Color, inside: Color, holes := {}) -> void:
	var y0: float = float(o["base"]) + 0.002
	var E: float = o["eave"]
	var dw: float = o["dw"]
	var top: float = float(o["base"]) + float(o["dh"])
	for i in 4:
		var xf := _wall(o, i)
		var hx := _long(o, i) - (th if i % 2 == 1 else 0.0)
		if i == 0:
			for sx: float in [-1.0, 1.0]:
				_panel(_s(k, bucket), xf, Rect2(minf(sx * dw * 0.5, sx * hx), y0, hx - dw * 0.5, E - y0), th, col, inside, 0.3)
			_panel(_s(k, bucket), xf, Rect2(-dw * 0.5, top, dw, E - top), th, col, inside, 0.3)
		else:
			_panel(_s(k, bucket), xf, Rect2(-hx, y0, hx * 2.0, E - y0), th, col, inside, 0.3 + 0.1 * i, holes.get(i, Rect2()))


# ---------------------------------------------------------------- TIMBER

const BLUE := Color(0.17, 0.29, 0.62)
const SCALES := Color(0.55, 0.7, 0.87)
const GLOOM := Color(0.22, 0.145, 0.12)   # (the dark boards under its eaves)
const PLASTER := Color(0.93, 0.905, 0.88, 0.88)


static func _dirt(high: float, much := 0.7) -> Callable:   # (x_ashlar: how much dirt lies there, more of it low down)
	return func(p: Vector3) -> Vector2: return Vector2(much * pow(clampf(1.0 - p.y / high, 0.0, 1.0), 1.6), 0.0)


static func _timbered(k: Dictionary, o: Dictionary) -> void:
	var big := _big(o)
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var E: float = o["eave"]
	var P: float = o["foot"]
	var dw: float = o["dw"]
	var top := y0 + float(o["dh"])
	var th := 0.03 if not big else 0.045
	var oak := _s(k, "x_stave")
	_floor(k, o, HONEY.darkened(0.2))
	_ceiling(k, o, HONEY.darkened(0.25))
	_bench(k, o, HONEY.lightened(0.05), th + 0.001, W * 0.5 - th - 0.002)
	# plaster, a window in either side
	var ww := 0.27 if not big else 0.4
	var wh := 0.34 if not big else 0.5
	var wy := 1.0 if not big else 1.2
	var win := Rect2(-ww * 0.5, wy, ww, wh)
	_walls(k, o, "x_room", th, PLASTER, PLASTER.darkened(0.12), {1: win, 3: win} if big else {})
	# the footing: courses of pale dressed stone on a bed of mortar, a step in the doorway
	var pr := 0.034 if not big else 0.05
	var uv := _dirt(P * 0.8)
	var bed := Color(0.6, 0.58, 0.56)
	var cw := 0.07 if not big else 0.09
	var rows := 3 if not big else 4
	var stone := _s(k, "x_ashlar", "")
	for i in 4:
		var xf := _wall(o, i)
		var hx := _long(o, i) + pr - 0.008
		for part: Vector2 in ([Vector2(-hx, -dw * 0.5 - 0.004), Vector2(dw * 0.5 + 0.004, hx)] if i == 0 else [Vector2(-hx, hx)]):
			var a := Vector3(part.x, 0.0, -0.02)
			var b := Vector3(part.y, P - 0.004, pr - 0.008)
			for f: Array in [[Vector3(a.x, 0, b.z), Vector3(b.x, 0, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), Vector3.BACK], [Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), Vector3.UP]]:
				FK.grp(stone, 0.2)
				var c := []
				for j in 4:
					c.append([xf * (f[j] as Vector3), bed, uv.call(f[j])])
				FK.quad(stone, c[0], c[1], c[2], c[3], xf.basis * (f[4] as Vector3))
			if i == 0:   # (the returns in the doorway)
				var x := part.y if part.x < 0.0 else part.x
				_box(stone, xf, Vector3(x - 0.0005, 0.0, -0.02), Vector3(x + 0.0005, P - 0.004, pr - 0.008), Color(0.84, 0.82, 0.8), 0.6, "YyZz" + ("x" if part.x < 0.0 else "X"))
			for r in rows:
				var wide := 0.3 if not big else 0.36
				var n := maxi(1, roundi((part.y - part.x) / (wide * (1.0 + 0.25 * (_h(r, 0.3 + i) - 0.5)))))
				var y := P * r / rows
				var x := part.x
				for j in n:
					var x2 := part.y if j == n - 1 else lerpf(part.x, part.y, (j + 1.0) / n) + (0.05 if r % 2 == 0 else -0.05) * (1.0 if n > 1 else 0.0) + 0.05 * (_h(j + 7.0 * r, 0.1 + i) - 0.5)
					var s := _h(j + r * 5.0, 0.4 + i)
					var lum := lerpf(0.8, 0.97, s)
					_stone(stone, xf, Rect2(x + 0.003, y + 0.003, x2 - x - 0.006, P / rows - 0.006), pr - 0.0085, pr + 0.004 * _h(j + 3.0 * r, 0.8), 0.007, uv, Color(lum, lum * 0.975, lum * 0.955), s)
					x = x2
	_slab(stone, Transform3D(), Vector3(-dw * 0.5 - 0.002, 0, D * 0.5 - 0.05), Vector3(dw * 0.5 + 0.002, y0 + 0.012, D * 0.5 + pr + 0.05), 0.012, _dirt(0.14), Color(0.9, 0.88, 0.86), 0.7)
	# the timber frame: how far each kind stands out of the plaster, so none share a plane
	var u := 1.0 if not big else 1.35
	var post := 0.06 * u
	var sill := P - 0.004
	var py := top + 0.004           # (the plate, over the door too)
	var pl := 0.07 * u
	for i in 4:
		_corner(oak, o, i, sill, py + 0.01, post, 0.02 * u, HONEY.darkened(0.06 * _h(i, 0.5)), 0.2 + 0.17 * i)
	var tim := func(i: int, a: Vector2, b: Vector2, w: float, out: float, s: float, caps := 0) -> void:
		if big or out > 0.02:
			_strip(oak, _wall(o, i), a, b, w * u, -0.001, out * u + 0.001, HONEY.darkened(0.13 * _h(s, 0.5)), _h(s, 0.31), caps)
		else:
			_lath(oak, _wall(o, i), a, b, w * u, -0.001, out * u + 0.001, HONEY.darkened(0.13 * _h(s, 0.5)), _h(s, 0.31), caps)
	for i in 4:
		var hx := _long(o, i) + (0.026 * u if i % 2 == 0 else 0.0)
		if i == 0:
			for sx: float in [-1.0, 1.0]:
				tim.call(i, Vector2(sx * (dw * 0.5 + cw), sill + pl * 0.5), Vector2(sx * hx, sill + pl * 0.5), 0.07, 0.026, 3.0 + sx, 3)
		else:
			tim.call(i, Vector2(-hx, sill + pl * 0.5), Vector2(hx, sill + pl * 0.5), 0.07, 0.026, 10.0 + i, 3)
		tim.call(i, Vector2(-hx, py + pl * 0.5), Vector2(hx, py + pl * 0.5), 0.07, 0.0265, 20.0 + i, 3)
	_casing(k, o, "x_stave", HONEY.lightened(0.06), cw - 0.002, 0.022 * u, false)
	var lo := sill + pl
	for i: int in [1, 3]:
		var hx := D * 0.5 - post
		var sx := ww * 0.5 + 0.026 * u
		for s: float in [-1.0, 1.0]:
			tim.call(i, Vector2(s * sx, lo), Vector2(s * sx, py), 0.052, 0.016, 30.0 + i + s)
			tim.call(i, Vector2(s * (sx + 0.026 * u), wy - 0.02 * u), Vector2(s * hx, wy - 0.02 * u), 0.045, 0.013, 40.0 + i + s)
			tim.call(i, Vector2(s * (hx - 0.03 * u), lo + 0.016 * u), Vector2(s * (sx + 0.045 * u), wy - 0.055 * u), 0.045, 0.009, 50.0 + i + s, 3)   # (braces)
		tim.call(i, Vector2(-sx + 0.026 * u, wy - 0.024 * u), Vector2(sx - 0.026 * u, wy - 0.024 * u), 0.048, 0.02, 60.0 + i, 3)
		tim.call(i, Vector2(-sx + 0.026 * u, wy + wh + 0.024 * u), Vector2(sx - 0.026 * u, wy + wh + 0.024 * u), 0.048, 0.02, 64.0 + i, 3)
		_lattice(k, _wall(o, i), win, big, th)
		for s: float in [-1.0, 1.0]:
			_shutter(k, _wall(o, i) * Transform3D(Basis(), Vector3(s * (ww * 0.5 + 0.006), 0, 0.0225 * u)), s, ww * 0.47, wy - 0.01, wh + 0.02, big)
	var hb := W * 0.5 - post
	var my := lerpf(lo, py, 0.52)
	tim.call(2, Vector2(0, lo), Vector2(0, py), 0.055, 0.016, 70.0)
	for s: float in [-1.0, 1.0]:
		tim.call(2, Vector2(s * 0.0275 * u, my), Vector2(s * hb, my), 0.05, 0.013, 72.0 + s)
		tim.call(2, Vector2(s * (hb - 0.03 * u), lo + 0.016 * u), Vector2(s * 0.05 * u, my - 0.045 * u), 0.045, 0.009, 74.0 + s, 3)
		tim.call(2, Vector2(s * 0.05 * u, my + 0.045 * u), Vector2(s * (hb - 0.03 * u), py - 0.016 * u), 0.045, 0.009, 76.0 + s, 3)
	_blue_roof(k, o, u, big)
	_door(k, o, {"col": BLUE, "back": HONEY.darkened(0.3), "wood": "x_lacquer", "hole": _moon(), "r": 0.085 if not big else 0.086, "style": "brace", "metal": "x_iron", "iron": Color(0.25, 0.25, 0.27, 0.9), "boards": 3 if not big else 5})


# The steep roof: its ridge runs front to back, so a gable stands over the door. A deck with dark boards under it, rows of round-tailed
# shingles, broad barge boards, a roll of pale tiles along the ridge; a louvred loft light in either gable.
static func _blue_roof(k: Dictionary, o: Dictionary, u: float, big: bool) -> void:
	var W: float = o["w"]
	var D: float = o["d"]
	var E: float = o["eave"]
	var R: float = o["ridge"]
	var hx := W * 0.5 + float(o["ox"])
	var hz := D * 0.5 + float(o["oz"])
	var m := (R - E) / (W * 0.5)
	var lean := sqrt(1.0 + m * m)
	var t := 0.028 * u * lean     # (the deck, straight up through it)
	var oak := _s(k, "x_stave")
	var tile := _s(k, "x_lacquer")
	for sx: float in [-1.0, 1.0]:
		var xf := _deck(k, "x_stave", Transform3D(), Vector2(sx * hx, R - m * hx), Vector2(0, R), t, hz, GLOOM, SCALES.darkened(0.45), "x_lacquer")
		var run := hx * lean
		var rows := 10 if not big else 16
		var ex := (run + 0.01) / rows
		var n := 7 if not big else 11
		var wide := hz * 2.0 / n
		var lim := func(_y: float) -> float: return hz - 0.0005
		for r in rows:
			for j in n + (r % 2):
				var xa := -hz + (j - 0.5 * (r % 2)) * wide
				var h := _h(j + 11.0 * r, 0.35 + 0.3 * sx)
				var c := SCALES.lerp(Color(0.57, 0.65, 0.83), 0.85 * _h(floorf((j + r * 0.4) / 2.6) + 5.0 * floorf(r / 2.0), 0.7 + sx))   # (in patches, as in the village)
				_scale(tile, xf, xa + 0.001, xa + wide - 0.001, r * ex + (0.003 * (h - 0.5) if r > 0 else 0.0), minf(ex * 1.5, run - r * ex + 0.006), lim, (0.012 + 0.003 * h) * (1.0 if not big else 1.25), c.darkened(0.1 * h), h, 3 if not big else 6, 0.13)
	# the barge boards, meeting on a plumb line at the top; the end of the ridge beam under them
	var bw := 0.125 * u
	var dir := Vector2(1.0, -m) / lean
	var over := 0.017 * u
	for i: int in [0, 2]:
		var f := Transform3D(Basis(Vector3.UP, i * PI * 0.5), Basis(Vector3.UP, i * PI * 0.5) * Vector3(0, 0, hz - 0.001))
		for sx: float in [-1.0, 1.0]:
			var d := Vector2(dir.x * sx, dir.y)
			var up := Vector2(m * sx, 1.0) / lean
			var top := Vector2(0, R + t + over * lean)
			var end := top + d * (hx + 0.044 * u) * lean
			_hewn(oak, f, [top, end, end - up * bw, top - Vector2(0, bw * lean)], 0.0, 0.026 * u, d, HONEY.lightened(0.05 + 0.03 * sx), 0.33 + 0.2 * sx + 0.1 * i, 0.0045 * u, true, [3])
		var bh := 0.055 * u
		_box(oak, _wall(o, i), Vector3(-bh * 0.5, R - bh * 0.6 * m - bh, -0.002), Vector3(bh * 0.5, R - bh * 0.6 * m, float(o["oz"]) - 0.002), HONEY.darkened(0.12), 0.5, "zZ")
	# the gables, plaster to the top, a loft light with louvres in each
	for i: int in [0, 2]:
		var xf := _wall(o, i)
		_cut(_s(k, "x_room"), xf, PackedVector2Array([Vector2(-W * 0.5, E), Vector2(W * 0.5, E), Vector2(0, R + 0.004)]), -0.03, 0.0, PLASTER, 0.3, false)
		var lw := 0.15 * u
		_louvre(k, xf, Rect2(-lw * 0.5, E + 0.13 * u, lw, 0.19 * u), 5 if not big else 8, "x_stave", HONEY.lightened(0.03), HONEY.darkened(0.12), 0.03 * u, u, big)
	# ridge tiles, each lapping over the next
	var rn := 5 if not big else 7
	var pale := Color(0.74, 0.7, 0.68)
	var rs := _s(k, "x_ashlar")
	var ry := R + t - 0.004 * u
	for q in rn:
		var z0 := lerpf(-hz - 0.034 * u, hz + 0.034 * u, float(q) / rn)
		var z1 := lerpf(-hz - 0.034 * u, hz + 0.034 * u, float(q + 1) / rn) + (0.016 * u if q < rn - 1 else 0.0)
		_ridge_tile(rs, Vector3(0, ry, z0), Vector3(0, ry, z1), 0.028 * u, 0.034 * u, 0.014 * u, pale.darkened(0.12 * _h(q, 0.6)), _h(q, 0.2), 6 if not big else 10)


# One side of a roof: its underside from lo (the eaves) to hi, x and y in f, `t` thick straight up, `half` either way along f's z. Boards
# under it, whatever lies on it over a dark bed. Gives the place to lay that on: x along the eaves, y up the slope, z out of it.
static func _deck(k: Dictionary, wood: String, f: Transform3D, lo: Vector2, hi: Vector2, t: float, half: float, under: Color, bed: Color, bed_wood: String, seed := 0.3) -> Transform3D:
	var st := _s(k, wood)
	var up2 := (hi - lo).normalized()
	var way := 1.0 if hi.x < lo.x else -1.0
	var up := f.basis * Vector3(up2.x, up2.y, 0)
	var out := f.basis * Vector3(-up2.y * -way, up2.x * -way, 0)
	var run := lo.distance_to(hi)
	var n := maxi(2, roundi(run / 0.16))
	for i in n:   # (the boards run along the roof)
		var a := lo.lerp(hi, float(i) / n)
		var b := lo.lerp(hi, float(i + 1) / n)
		var c := under.darkened(0.16 * _h(i, seed))
		var v := run * i / n
		FK.grp(st, _h(i, seed + 0.4))
		FK.quad(st, [f * Vector3(a.x, a.y, -half), c, Vector2(-half, v)], [f * Vector3(a.x, a.y, half), c, Vector2(half, v)], [f * Vector3(b.x, b.y, half), c, Vector2(half, v + run / n)], [f * Vector3(b.x, b.y, -half), c, Vector2(-half, v + run / n)], -out)
	var th := Vector2(0, t)
	FK.grp(st, seed)
	FK.quad(st, [f * Vector3(lo.x, lo.y, -half), under, Vector2(-half, 0)], [f * Vector3(lo.x, lo.y, half), under, Vector2(half, 0)], [f * Vector3(lo.x, lo.y + t, half), under, Vector2(half, t)], [f * Vector3(lo.x, lo.y + t, -half), under, Vector2(-half, t)], f.basis * Vector3(way, 0, 0))
	for s: float in [-1.0, 1.0]:
		var c := []
		for p: Vector2 in [lo, hi, hi + th, lo + th]:
			c.append([f * Vector3(p.x, p.y, s * half), under, Vector2(p.dot(up2), p.y)])
		FK.grp(st, seed)
		FK.quad(st, c[0], c[1], c[2], c[3], f.basis * Vector3(0, 0, s))
	var place := Transform3D(Basis(up.cross(out), up, out), f * Vector3(lo.x, lo.y + t, 0))
	var top := _s(k, bed_wood)
	FK.grp(top, 0.1)
	FK.quad(top, [place * Vector3(-half, 0, 0), bed, Vector2.ZERO], [place * Vector3(half, 0, 0), bed, Vector2.RIGHT], [place * Vector3(half, run, 0), bed, Vector2.ONE], [place * Vector3(-half, run, 0), bed, Vector2.DOWN], out)
	return place


# A timber sawn to the outline pts (in xf's x-y plane, no inward corner), from z0 to z1, its grain along d, the edges of its face
# knocked off by e. skip: the sides nobody sees.
static func _hewn(st: SurfaceTool, xf: Transform3D, pts: Array, z0: float, z1: float, d: Vector2, col: Color, seed: float, e := 0.004, back := true, skip := []) -> void:
	var n := Vector2(-d.y, d.x)
	var m := pts.size()
	var way := signf(TS._area(pts))
	var worn := Color(col, 0.0) if col.a > 0.95 else col
	var inner := []
	for i in m:
		var a: Vector2 = ((pts[i] as Vector2) - pts[(i - 1 + m) % m]).normalized().orthogonal() * -way
		var b: Vector2 = ((pts[(i + 1) % m] as Vector2) - pts[i]).normalized().orthogonal() * -way
		inner.append((pts[i] as Vector2) + (a + b) / (1.0 + a.dot(b)) * e)
	var q := func(p: Vector2, z: float, c: Color) -> Array: return [xf * Vector3(p.x, p.y, z), c, Vector2(p.dot(d), p.dot(n))]
	FK.grp(st, seed)
	for i in range(1, m - 1):
		FK.tri(st, q.call(inner[0], z1, col), q.call(inner[i], z1, col), q.call(inner[i + 1], z1, col), xf.basis.z)
	if back:
		FK.grp(st, seed)
		for i in range(1, m - 1):
			FK.tri(st, q.call(pts[0], z0, col), q.call(pts[i], z0, col), q.call(pts[i + 1], z0, col), -xf.basis.z)
	for i in m:
		var j := (i + 1) % m
		var t: Vector2 = ((pts[j] as Vector2) - pts[i]).normalized()
		var out := Vector3(t.y * way, -t.x * way, 0)
		FK.grp(st, seed)
		FK.quad(st, q.call(inner[i], z1, col), q.call(inner[j], z1, col), q.call(pts[j], z1 - e, worn), q.call(pts[i], z1 - e, worn), xf.basis * (out + Vector3.BACK))
		if i in skip:
			continue
		var side := func(p: Vector2, z: float, c: Color) -> Array: return [xf * Vector3(p.x, p.y, z), c, Vector2(p.dot(d), z) if absf(t.dot(d)) > 0.7 else Vector2(100.0 + p.dot(n), z)]
		FK.grp(st, seed)
		FK.quad(st, side.call(pts[i], z1 - e, worn), side.call(pts[j], z1 - e, worn), side.call(pts[j], z0, col), side.call(pts[i], z0, col), xf.basis * out)


# A framed opening on a wall, `r` its hole, dark behind n slats that slope outward and down.
static func _louvre(k: Dictionary, xf: Transform3D, r: Rect2, n: int, bucket: String, frame: Color, slat: Color, deep: float, u: float, big: bool, sill := true) -> void:
	var st := _s(k, bucket)
	var dark := _s(k, "x_pitch")
	FK.grp(dark, 0.2)
	var c := []
	for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		c.append([xf * Vector3(p.x, p.y, 0.002), Color(0.05, 0.04, 0.035, 0.0), p])
	FK.quad(dark, c[0], c[1], c[2], c[3], xf.basis.z)
	var fw := 0.026 * u
	for s: float in [-1.0, 1.0]:
		var x := r.get_center().x + s * (r.size.x + fw) * 0.5
		_strip(st, xf, Vector2(x, r.position.y), Vector2(x, r.end.y), fw, 0.0, deep, frame, 0.3 + 0.2 * s, 0, 0.003 * u)
	_strip(st, xf, Vector2(r.position.x - fw, r.end.y + fw * 0.5), Vector2(r.end.x + fw, r.end.y + fw * 0.5), fw, 0.0, deep * 1.05, frame, 0.6, 3, 0.003 * u)
	var g := fw * (0.7 if sill else 0.0)
	_strip(st, xf, Vector2(r.position.x - fw - g, r.position.y - fw * 0.5), Vector2(r.end.x + fw + g, r.position.y - fw * 0.5), fw, 0.0, deep * (1.7 if sill else 1.05), frame, 0.7, 3, 0.003 * u)
	var pitch := r.size.y / n
	for i in n:
		var at := xf * Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, r.position.y + pitch * (i + 0.5), deep * 0.44))
		_box(st, at, Vector3(r.position.x, -0.0035 * u, -minf(pitch, deep) * 0.5), Vector3(r.end.x, 0.0035 * u, minf(pitch, deep) * 0.5), slat.darkened(0.1 * _h(i, 0.4)), _h(i, 0.7), "xX")


# A post at corner i, bent round it: w wide on either face and `out` proud of them, from y0 to y1.
static func _corner(st: SurfaceTool, o: Dictionary, i: int, y0: float, y1: float, w: float, out: float, col: Color, seed: float) -> void:
	var c := Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
	var hx := _long(o, i)
	var hz := _long(o, i + 1)
	var path := [Vector2(hx - w, hz), Vector2(hx - w, hz + out), Vector2(hx + out - 0.006, hz + out), Vector2(hx + out, hz + out - 0.006), Vector2(hx + out, hz - w), Vector2(hx, hz - w)]
	for j in 5:
		var a: Vector2 = path[j]
		var b: Vector2 = path[j + 1]
		var t := (b - a).normalized()
		FK.grp(st, seed)
		FK.quad(st, [c * Vector3(a.x, y0, a.y), col, Vector2(y0, 0.03 * j)], [c * Vector3(b.x, y0, b.y), col, Vector2(y0, 0.03 * j + a.distance_to(b))],
				[c * Vector3(b.x, y1, b.y), col, Vector2(y1, 0.03 * j + a.distance_to(b))], [c * Vector3(a.x, y1, a.y), col, Vector2(y1, 0.03 * j)], c.basis * Vector3(-t.y, 0, t.x))


# A half-round tile over the ridge from a to b, wider at b by its lap, `skirt` its straight sides.
static func _ridge_tile(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, skirt: float, col: Color, seed: float, n: int) -> void:
	var y := (b - a).normalized()
	var x := Vector3.UP.cross(y).normalized()
	var at := func(e: float, j: int) -> Vector3:
		var r := lerpf(ra, rb, e)
		if j == 0 or j == n + 2:
			return a.lerp(b, e) + x * r * (1.0 if j == 0 else -1.0) - Vector3.UP * skirt * 2.5
		var g := PI * (j - 1) / n
		return a.lerp(b, e) + x * cos(g) * r + Vector3.UP * sin(g) * r
	MS._sheet(st, 1, n + 2, func(i: int, j: int) -> Array: return [at.call(float(i), j), col, Vector2.ZERO], func(p: Vector3) -> Vector3: return p - a - y * (p - a).dot(y) + Vector3(0, 0.02, 0), seed)
	FK.grp(st, seed)   # (closed below: the end ones stand out past the roof)
	FK.quad(st, [at.call(0.0, 0), col.darkened(0.3), Vector2.ZERO], [at.call(0.0, n + 2), col.darkened(0.3), Vector2.ZERO], [at.call(1.0, n + 2), col.darkened(0.3), Vector2.ZERO], [at.call(1.0, 0), col.darkened(0.3), Vector2.ZERO], Vector3.DOWN)
	for e: float in [0.0, 1.0]:
		var c := [a.lerp(b, e) - Vector3.UP * skirt * 2.5, col.darkened(0.15), Vector2.ZERO]
		FK.grp(st, seed)
		for j in n + 2:
			FK.tri(st, c, [at.call(e, j), col.darkened(0.15), Vector2.ZERO], [at.call(e, j + 1), col.darkened(0.15), Vector2.ZERO], y * (e * 2.0 - 1.0))


# Leaded panes, honey-colored, in a hole or on the wall.
static func _lattice(k: Dictionary, xf: Transform3D, r: Rect2, big: bool, th: float) -> void:
	var st := _s(k, "x_glaze")
	var z := -th * 0.5 if big else 0.002
	var pane := Color(0.93, 0.72, 0.36)
	var line := Color(0.5, 0.34, 0.16)
	for s: float in ([1.0, -1.0] if big else [1.0]):
		FK.grp(st, 0.4)
		var q := func(p: Vector2, up: float, c: Color) -> Array: return [xf * Vector3(p.x, p.y, z + s * up), c, p]
		FK.quad(st, q.call(r.position, 0.0, pane), q.call(Vector2(r.end.x, r.position.y), 0.0, pane), q.call(r.end, 0.0, pane), q.call(Vector2(r.position.x, r.end.y), 0.0, pane), xf.basis.z * s)
		var n := 4 if not big else 5
		for way: float in [-1.0, 1.0]:   # (the leads, slanting both ways, cut off at the frame)
			for i in range(-n, n + 1):
				var c0 := i * r.size.x / (n - 1.0) + r.get_center().x
				var ya := r.position.y
				var yb := r.end.y
				var slope := way * 0.72
				var ends := []
				for y: float in [ya, yb]:
					ends.append(Vector2(c0 + (y - r.get_center().y) * slope, y))
				var a: Vector2 = ends[0]
				var b: Vector2 = ends[1]
				var t0 := 0.0
				var t1 := 1.0
				for lim: float in [r.position.x, r.end.x]:
					var t := (lim - a.x) / (b.x - a.x)
					var goes_in := (b.x > a.x) == (lim == r.position.x)
					if goes_in:
						t0 = maxf(t0, t)
					else:
						t1 = minf(t1, t)
				if t1 - t0 < 0.03:
					continue
				var p0 := a.lerp(b, t0)
				var p1 := a.lerp(b, t1)
				var side := (p1 - p0).normalized().orthogonal() * (0.0034 if not big else 0.0045)
				FK.grp(st, 0.4)
				var up := 0.0016 + (0.0008 if way > 0.0 else 0.0)
				FK.quad(st, q.call(p0 - side, up, line), q.call(p0 + side, up, line), q.call(p1 + side, up, line), q.call(p1 - side, up, line), xf.basis.z * s)


# A shutter folded back on the wall: xf its hinge line, going out along x by s, two boards and two ledges.
static func _shutter(k: Dictionary, xf: Transform3D, s: float, w: float, y: float, h: float, big: bool) -> void:
	var st := _s(k, "x_lacquer")
	var n := 2 if not big else 3
	for i in n:
		_strip(st, xf, Vector2(s * w * (i + 0.5) / n, y), Vector2(s * w * (i + 0.5) / n, y + h), w / n - 0.002, 0.0, 0.016, BLUE.darkened(0.1 * _h(i, 0.3)), 0.2 + 0.3 * i)
	for v: float in [0.17, 0.83]:
		var a := Vector2(s * 0.006, y + h * v)
		var b := Vector2(s * (w - 0.006), y + h * v)
		if big:
			_strip(st, xf, a, b, 0.055, 0.016, 0.01, BLUE.darkened(0.12), 0.6 + v * 0.3)
		else:
			_lath(st, xf, a, b, 0.04, 0.016, 0.01, BLUE.darkened(0.12), 0.6 + v * 0.3)
		_lath(_s(k, "x_gilt"), xf, Vector2(-s * 0.012, y + h * v), Vector2(s * w * 0.55, y + h * v), 0.013 if not big else 0.017, 0.026, 0.003, GOLD, 0.3)


# One shingle with a round tail: from xa to xb, its foot at y, `long` up the slope; cut off where the slope ends (lim(y) either side).
# round: how deep its tail is, for its width.
static func _scale(st: SurfaceTool, xf: Transform3D, xa: float, xb: float, y: float, long: float, lim: Callable, th: float, col: Color, seed: float, n: int, round := 0.3) -> void:
	var drop := (xb - xa) * round
	var foot := []
	for i in n + 1:
		var t := float(i) / n
		var yy := y + drop * (1.0 - sqrt(maxf(1.0 - pow(2.0 * t - 1.0, 2.0), 0.0)))
		foot.append(Vector2(clampf(lerpf(xa, xb, t), -float(lim.call(yy)), float(lim.call(yy))), yy))
	var ty := y + long
	var head := [Vector2(clampf(xb, -float(lim.call(ty)), float(lim.call(ty))), ty), Vector2(clampf(xa, -float(lim.call(ty)), float(lim.call(ty))), ty)]
	if (foot[n] as Vector2).x - (foot[0] as Vector2).x < 0.012:
		return
	var q := func(p: Vector2, z: float, c: Color) -> Array: return [xf * Vector3(p.x, p.y, z), c, Vector2(p.y, p.x)]
	var low := col.lightened(0.08)
	FK.grp(st, seed)
	var ring := []
	for p: Vector2 in foot:
		ring.append(q.call(p, th, Color(low, 0.75)))
	ring.append(q.call(head[0], 0.003, col.darkened(0.1)))
	ring.append(q.call(head[1], 0.003, col.darkened(0.1)))
	for i in range(1, ring.size() - 1):
		if ((ring[i][0] as Vector3) - ring[0][0]).cross((ring[i + 1][0] as Vector3) - ring[0][0]).length() > 1e-7:
			FK.tri(st, ring[0], ring[i], ring[i + 1], xf.basis.z)
	FK.grp(st, seed)
	for i in n:
		var a: Vector2 = foot[i]
		var b: Vector2 = foot[i + 1]
		if a.distance_to(b) > 0.0005:
			FK.quad(st, q.call(a, 0.0, col.darkened(0.45)), q.call(b, 0.0, col.darkened(0.45)), q.call(b, th, col.darkened(0.3)), q.call(a, th, col.darkened(0.3)), -xf.basis.y)
	for s: float in [-1.0, 1.0]:   # (cut off at a hip: its side shows there)
		var a: Vector2 = foot[0 if s < 0.0 else n]
		var b: Vector2 = head[1 if s < 0.0 else 0]
		if absf(b.x - (xa if s < 0.0 else xb)) > 0.0005:
			FK.grp(st, seed)
			FK.quad(st, q.call(a, 0.0, col.darkened(0.45)), q.call(b, 0.0, col.darkened(0.45)), q.call(b, 0.003, col.darkened(0.3)), q.call(a, th, col.darkened(0.3)), xf.basis.x * s)


# ---------------------------------------------------------------- HEAVEN

const IVORY := Color(0.965, 0.95, 0.915)
const SKY := Color(0.52, 0.72, 0.92)
const OUT := 0.025   # (how far its columns stand out of the corners: none of them shows inside)


static func _heaven(k: Dictionary, o: Dictionary) -> void:
	var big := _big(o)
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var E: float = o["eave"]
	var dw: float = o["dw"]
	var top := y0 + float(o["dh"])
	var u := 1.0 if not big else 1.45
	var th := 0.028 if not big else 0.045
	var white := _s(k, "x_lacquer")
	var gold := _s(k, "x_gilt")
	var along := func(p: Vector3) -> Vector2: return Vector2(p.x + p.z, p.y)
	var pale := Color(0.86, 0.85, 0.86)
	_floor(k, o, Color(0.8, 0.7, 0.56))
	_ceiling(k, o, SKY.lightened(0.3), "x_lacquer")
	_bench(k, o, Color(0.86, 0.78, 0.65), th + 0.001, W * 0.5 - th - 0.002)
	_walls(k, o, "x_lacquer", th, IVORY, IVORY.darkened(0.06))
	# two steps of white stone
	var stone := _s(k, "x_ashlar", "")
	var s1 := 0.12 * u
	var hf := y0 * 0.5
	for i in 2:
		var g := s1 - 0.045 * u * i
		_slab(stone, Transform3D(), Vector3(-W * 0.5 - g, hf * i, -D * 0.5 - g), Vector3(W * 0.5 + g, hf * (i + 1) - 0.002 * i, D * 0.5 + g), 0.008, _dirt(0.12, 0.45), Color(0.95, 0.94, 0.92), 0.3 + 0.2 * i)
	# the columns, standing out of the corners
	var cr := 0.05 * u
	var cy := y0
	var ch := E - 0.012 - cy
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var at := Transform3D(Basis(), Vector3(sx * (W * 0.5 + OUT * u), cy, sz * (D * 0.5 + OUT * u)))
			var n := 12 if not big else 24
			if big:
				MS._turn(white, at, [[cr * 1.45, 0.0, pale], [cr * 1.45, 0.03], [cr * 1.45, 0.03, IVORY, true], [cr * 1.3, 0.055], [cr * 1.35, 0.075], [cr * 1.08, 0.1], [cr, 0.12], [cr, 0.12, IVORY, true], [cr * 1.04, ch * 0.4], [cr * 0.86, ch - 0.14], [cr * 0.86, ch - 0.14, IVORY, true], [cr * 1.0, ch - 0.1], [cr * 1.4, ch - 0.03], [cr * 1.45, ch]], n, 0.3,
						func(v: float, a: float) -> float: return 1.0 - 0.05 * absf(sin(a * 6.0)) * smoothstep(0.08, 0.1, v) * (1.0 - smoothstep(0.9, 0.93, v)))
			else:
				MS._turn(white, at, [[cr * 1.45, 0.0, pale], [cr * 1.4, 0.03], [cr * 1.02, 0.06], [cr * 1.02, 0.06, IVORY, true], [cr * 0.86, ch - 0.09], [cr * 0.86, ch - 0.09, IVORY, true], [cr * 1.45, ch - 0.02], [cr * 1.45, ch]], n, 0.3)
			for y: float in [0.085 * u, ch - 0.095 * u]:
				if big:
					_torus(gold, at * Transform3D(Basis(), Vector3(0, y, 0)), cr * (1.03 if y < 0.5 else 0.87), 0.011, n, 6, func(_t: float) -> Color: return GOLD)
				elif y > 0.5:
					MS._turn(gold, at, [[cr * 0.84, y - 0.008, GOLD], [cr * 1.02, y], [cr * 0.84, y + 0.008]], n, 0.3)
	# arched panels of sky, a cloud in each
	for i: int in [1, 2, 3]:
		var xf := _wall(o, i)
		var hw := (0.24 if not big else 0.4)
		var py := y0 + (0.3 if not big else 0.4)
		var ph := (0.86 if not big else 1.05)
		var arch := PackedVector2Array([Vector2(-hw, py), Vector2(hw, py)])
		var m := 8 if not big else 16
		for j in m + 1:
			arch.append(Vector2(0, py + ph) + Vector2.from_angle(PI * j / m) * hw)
		FK.grp(white, 0.4)
		var tris := Geometry2D.triangulate_polygon(arch)
		for t in range(0, tris.size(), 3):
			var q := []
			for j in 3:
				var p := arch[tris[t + j]]
				q.append([xf * Vector3(p.x, p.y, 0.002), SKY.lerp(SKY.lightened(0.5), smoothstep(py + ph + hw, py, p.y)), Vector2(p.y, p.x)])
			FK.tri(white, q[0], q[1], q[2], xf.basis.z)
		var bw := 0.016 * u   # (its gold frame, one piece round the arch)
		var ring := func(j: int, r: int) -> Array:
			var p: Vector2 = arch[j % arch.size()]
			var c := Vector2(0, clampf(p.y, py + 0.0, py + ph))
			var d := (p - c).normalized() if p.y > py + ph else (Vector2(signf(p.x), 0) if p.y > py + 0.001 else Vector2(signf(p.x), -1.0))
			var e: Array = [[-0.5, 0.002], [-0.3, 0.013], [0.3, 0.013], [0.5, 0.0005]][r]
			p += d * bw * e[0]
			return [xf * Vector3(p.x, p.y, e[1] * u), GOLD, Vector2(j * 0.05, e[0] * bw)]
		MS._sheet(gold, arch.size(), 3, ring, xf.basis.z)
		var cs := hw * 0.5
		for c: Array in [[Vector2(0.0, py + ph * 0.62), 1.0, 0.006]] + ([[Vector2(-hw * 0.35, py + ph * 0.24), 0.55, 0.005], [Vector2(hw * 0.38, py + ph * 1.12), 0.5, 0.0055]] if big else []):
			var shape := PackedVector2Array()
			for p in _cloud(cs * float(c[1])):
				shape.append(p + (c[0] as Vector2))
			_cut(white, xf, shape, 0.002, float(c[2]) * u + 0.004, Color(0.99, 0.985, 0.97), 0.5, false, true)
	# architrave, a gold line, the cornice
	var c0 := cr * 1.5 + OUT * u
	var hh := _heaven_heights(o)
	var yt: float = hh["cornice"]
	var e1 := 0.05 * u
	var e2 := 0.03 * u
	_slab(white, Transform3D(), Vector3(-W * 0.5 - c0, yt, -D * 0.5 - c0), Vector3(W * 0.5 + c0, yt + e1, D * 0.5 + c0), 0.004, along, IVORY, 0.4, true)
	_slab(gold, Transform3D(), Vector3(-W * 0.5 - c0 - 0.012 * u, yt + e1, -D * 0.5 - c0 - 0.012 * u), Vector3(W * 0.5 + c0 + 0.012 * u, yt + e1 + 0.014 * u, D * 0.5 + c0 + 0.012 * u), 0.004, along, GOLD, 0.4, true)
	var g2 := c0 + 0.034 * u
	var yc := yt + e1 + 0.014 * u
	_slab(white, Transform3D(), Vector3(-W * 0.5 - g2, yc, -D * 0.5 - g2), Vector3(W * 0.5 + g2, yc + e2, D * 0.5 + g2), 0.01 * u, along, IVORY, 0.7, true)
	yc += e2
	# drum, dome, ribs, finial
	var R: float = hh["R"]
	var dn := 28 if not big else 56
	var db: float = hh["dome"]
	MS._turn(white, MS._at(Vector3.ZERO), [[R + 0.03 * u, yc - 0.002, IVORY], [R + 0.03 * u, yc + 0.02 * u], [R + 0.004, yc + 0.03 * u], [R + 0.004, yc + 0.03 * u, IVORY, true], [R + 0.004, db], [R + 0.004, db, IVORY, true], [R - 0.03, db + 0.002]], dn, 0.3)
	var H: float = hh["H"]
	var tone := SKY
	var dome := []
	var dr := 7 if not big else 14
	for i in dr + 1:   # (a little fuller than half a ball, drawn up to a point)
		var t := float(i) / dr
		var a := t * PI * 0.5
		dome.append([(R - 0.012) * pow(cos(a), 0.8) if i < dr else 0.0, db + H * (sin(a) + 0.12 * pow(t, 5.0)), tone.lerp(tone.lightened(0.35), t)])
	MS._turn(_s(k, "x_glaze"), MS._at(Vector3.ZERO), dome, dn, 0.3)
	var ribs := 8
	for i in ribs:
		var b := Basis(Vector3.UP, TAU * (i + 0.5) / ribs)
		var rs := 5 if not big else 10
		MS._sheet(gold, rs, 2, func(q: int, j: int) -> Array:
			var t := float(q) / rs * 0.94
			var a := t * PI * 0.5
			var r := (R - 0.012) * pow(cos(a), 0.8)
			var y := db + H * (sin(a) + 0.12 * pow(t, 5.0))
			var up := (0.012 * u) if j == 1 else -0.004
			var wd := 0.015 * u * (j - 1.0) * lerpf(1.0, 0.5, t)
			return [b * Vector3(wd, y + up * sin(a) * 0.9, r + up * cos(a)), GOLD, Vector2(q * 0.1, wd)], func(p: Vector3) -> Vector3: return Vector3(p.x, maxf(p.y - db, 0.02), p.z))
	var tip: float = hh["tip"]
	var fn := 10 if not big else 20
	MS._turn(gold, MS._at(Vector3(0, tip, 0)), [[0.075 * u, -0.05 * u, GOLD], [0.05 * u, -0.012 * u], [0.022 * u, 0.004 * u], [0.018 * u, 0.02 * u], [0.04 * u, 0.045 * u], [0.04 * u, 0.065 * u], [0.012 * u, 0.09 * u], [0.007 * u, 0.13 * u], [0.0, 0.215 * u]], fn, 0.2)
	_torus(gold, MS._at(Vector3(0, tip + 0.165 * u, 0), Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, 0.2)), 0.125 * u, 0.0125 * u, 22 if not big else 44, 6 if not big else 10, func(_t: float) -> Color: return Color(0.98, 0.8, 0.38, 0.0))
	for i in 3:   # (three fine arms hold it to the spire)
		var b := Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, TAU * i / 3.0 + 0.4)
		FK.sweep(gold, [Vector3(0, tip + 0.165 * u, 0), Vector3(0, tip + 0.165 * u, 0) + b * Vector3(0.12 * u, 0, 0)], [0.0035 * u, 0.0035 * u], GOLD, 4, 0.0, Vector3.UP, false)
	# the doorway: a gold line round it, and a rising sun over it, standing up against the cornice
	var cw := 0.06 if not big else 0.085
	_casing(k, o, "x_lacquer", IVORY.lightened(0.3), cw, 0.018, true)
	var f := _wall(o, 0)
	for sx: float in [-1.0, 1.0]:
		_strip(gold, f, Vector2(sx * (dw * 0.5 + 0.012 * u), y0 + 0.01), Vector2(sx * (dw * 0.5 + 0.012 * u), top + 0.001), 0.012 * u, 0.0185, 0.006, GOLD, 0.2)
	_sun(k, Transform3D(Basis(), Vector3(0, yt + 0.004, D * 0.5 + g2 + 0.001)), 0.24 * u, u, big)
	_door(k, o, {"col": Color(0.6, 0.76, 0.93), "back": IVORY.darkened(0.08), "wood": "x_lacquer", "hole": _cloud(), "r": 0.078 if not big else 0.13, "style": "frame", "trim": IVORY.lightened(0.4), "metal": "x_gilt", "iron": GOLD, "strap": false, "boards": 1})


static func _heaven_heights(o: Dictionary) -> Dictionary:
	var u := 1.0 if not _big(o) else 1.45
	var yt: float = float(o["eave"]) - 0.012
	var drum := yt + 0.05 * u + 0.014 * u + 0.03 * u
	var R := minf(o["w"], o["d"]) * 0.5 - 0.01
	return {"cornice": yt, "drum": drum, "dome": drum + 0.055 * u, "R": R, "H": R * 0.86, "tip": drum + 0.055 * u + R * 0.86 * 1.12}


# A sun coming up behind the cornice: a half disc and its rays, gilt, in front of it.
static func _sun(k: Dictionary, xf: Transform3D, r: float, u: float, big: bool) -> void:
	var gold := _s(k, "x_gilt")
	var n := 10 if not big else 20
	var pts := PackedVector2Array()
	for j in n + 1:
		pts.append(Vector2.from_angle(PI * j / n) * r * 0.42)
	_cut(gold, xf, pts, 0.0, 0.02 * u, GOLD.lightened(0.12), 0.3, true, true)
	var m := 9
	for i in m:
		var a := PI * (i + 0.5) / m
		var d := Vector2.from_angle(a)
		var s := d.orthogonal() * r * (0.062 if i % 2 == 0 else 0.045)
		var long := r * (1.0 if i % 2 == 0 else 0.8)
		_cut(gold, xf, PackedVector2Array([d * r * 0.47 - s, d * r * 0.47 + s, d * long]), -0.002, 0.012 * u, GOLD, 0.5 + 0.03 * i, true)


# ---------------------------------------------------------------- GARDEN

const SAGE := Color(0.56, 0.66, 0.5)
const CREAMY := Color(0.95, 0.93, 0.86)
const STRAW := Color(0.83, 0.67, 0.38)
const ROSES := [Color(0.86, 0.3, 0.42, 0.0), Color(0.95, 0.62, 0.68, 0.0), Color(0.93, 0.45, 0.55, 0.0)]


static func _garden(k: Dictionary, o: Dictionary) -> void:
	var big := _big(o)
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var E: float = o["eave"]
	var dw: float = o["dw"]
	var top := y0 + float(o["dh"])
	var u := 1.0 if not big else 1.4
	var th := 0.024 if not big else 0.04
	var paint := _s(k, "x_lacquer")
	_floor(k, o, Color(0.66, 0.5, 0.34))
	_ceiling(k, o, Color(0.8, 0.68, 0.5))
	_bench(k, o, Color(0.76, 0.6, 0.42), th + 0.001, W * 0.5 - th - 0.002)
	var ww := 0.3 if not big else 0.44
	var wh := 0.36 if not big else 0.52
	var wy := 1.02 if not big else 1.22
	var win := Rect2(-ww * 0.5, wy, ww, wh)
	_walls(k, o, "x_lacquer", th, SAGE.darkened(0.3), CREAMY.darkened(0.08), {1: win, 3: win} if big else {})
	# lap boards: each one's foot stands out over the head of the next
	var lap := 0.125 if not big else 0.13
	var lo := y0 - 0.01
	var n := ceili((E - lo) / lap)
	lap = (E - lo) / n
	var tr := 0.055 * u   # (the white boards at the corners and round the openings)
	for i in 4:
		var xf := _wall(o, i)
		var hx := _long(o, i) - tr + 0.01
		for r in n:
			var ya := lo + r * lap
			var spans := [Vector2(-hx, hx)]
			if i == 0:
				spans = [Vector2(-hx, -dw * 0.5 - 0.02), Vector2(dw * 0.5 + 0.02, hx)] if ya < top else [Vector2(-hx, hx)]
			elif i % 2 == 1 and big and ya + lap > win.position.y - 0.02 and ya < win.end.y + 0.02:
				spans = [Vector2(-hx, win.position.x - 0.01), Vector2(win.end.x + 0.01, hx)]
			for sp: Vector2 in spans:
				var c := SAGE.darkened(0.12 * _h(r + 9.0 * i, 0.3 + sp.x))
				var out := 0.013 * u
				var sd := _h(r + 5.0 * i, 0.6)
				FK.grp(paint, sd)
				FK.quad(paint, [xf * Vector3(sp.x, ya, out), Color(c, 0.35), Vector2(sp.x, 0)], [xf * Vector3(sp.y, ya, out), Color(c, 0.35), Vector2(sp.y, 0)], [xf * Vector3(sp.y, ya + lap, 0.003), c.darkened(0.22), Vector2(sp.y, lap)], [xf * Vector3(sp.x, ya + lap, 0.003), c.darkened(0.22), Vector2(sp.x, lap)], xf.basis.z)   # (darker up under the next one)
				FK.grp(paint, sd)
				var dk := c.darkened(0.35)
				FK.quad(paint, [xf * Vector3(sp.x, ya, out), dk, Vector2(sp.x, 0)], [xf * Vector3(sp.y, ya, out), dk, Vector2(sp.y, 0)], [xf * Vector3(sp.y, ya, 0.0), dk, Vector2(sp.y, 0.01)], [xf * Vector3(sp.x, ya, 0.0), dk, Vector2(sp.x, 0.01)], Vector3.DOWN)
	for i in 4:   # the corner boards: one on each face, the front and back ones lapping over the ends of the others
		var xf := _wall(o, i)
		var hx := _long(o, i)
		for s: float in [-1.0, 1.0]:
			var w2 := tr + (0.02 * u if i % 2 == 0 else 0.0)
			_strip(paint, xf, Vector2(s * (hx - tr + w2 * 0.5), lo - 0.004), Vector2(s * (hx - tr + w2 * 0.5), E), w2, 0.0, 0.02 * u, CREAMY, 0.2 + 0.1 * i + 0.05 * s, 0)
			if i % 2 == 0:   # (the end of it, seen from the side)
				_box(paint, xf, Vector3(minf(s * hx, s * (hx + 0.0196 * u)), lo - 0.004, -0.004), Vector3(maxf(s * hx, s * (hx + 0.0196 * u)), E, 0.0), CREAMY, 0.3, "Yyzx" if s > 0.0 else "YyzX")
				var x0 := minf(s * hx, s * (hx + 0.0199 * u))
				var q := func(x: float, y: float) -> Array: return [xf * Vector3(x, y, -0.004), CREAMY.darkened(0.1), Vector2(x, y)]
				FK.grp(paint, 0.3)   # (and its back, where it stands past the corner)
				FK.quad(paint, q.call(x0, lo - 0.004), q.call(x0 + 0.0199 * u, lo - 0.004), q.call(x0 + 0.0199 * u, E), q.call(x0, E), -xf.basis.z)
	_casing(k, o, "x_lacquer", CREAMY, 0.066 if not big else 0.085, 0.022 * u, true)
	# rounded stones along the foot
	var stone := _s(k, "x_stone", "")
	for i in 4:
		var xf := _wall(o, i)
		var hx := _long(o, i) + 0.03 * u
		var m := roundi(hx * 2.0 / (0.2 if not big else 0.19))
		for j in m:
			var a := lerpf(-hx, hx, float(j) / m)
			var b := lerpf(-hx, hx, float(j + 1) / m)
			if i == 0 and b > -dw * 0.5 and a < dw * 0.5:
				continue
			var s := _h(j + 7.0 * i, 0.4)
			var lum := lerpf(0.55, 0.78, s)
			_cobble(stone, xf * Transform3D(Basis(), Vector3((a + b) * 0.5, 0, 0)), (b - a) * 0.5 - 0.003, y0 * lerpf(0.86, 1.15, _h(j, 0.9 + i)), (0.045 + 0.02 * _h(j, 0.2 + i)) * u, Color(lum, lum * 0.97, lum * 0.9), s, big)
	_slab(stone, Transform3D(), Vector3(-dw * 0.5 - 0.05, 0, D * 0.5 - 0.06), Vector3(dw * 0.5 + 0.05, y0 - 0.002, D * 0.5 + 0.1 * u), 0.016, func(p: Vector3) -> Vector2: return Vector2(p.x, p.y / 0.1), Color(0.7, 0.68, 0.63), 0.35)
	# windows, white, with a box of flowers under each
	for i: int in [1, 3]:
		var xf := _wall(o, i)
		var glass := _s(k, "x_glaze")
		for s: float in ([1.0, -1.0] if big else [1.0]):
			var z := (-th * 0.5 + 0.001 * s) if big else 0.015
			FK.grp(glass, 0.3)
			var q := []
			for p: Vector2 in [win.position, Vector2(win.end.x, win.position.y), win.end, Vector2(win.position.x, win.end.y)]:
				q.append([xf * Vector3(p.x, p.y, z), Color(0.5, 0.66, 0.74).lerp(Color(0.78, 0.88, 0.92), (p.y - win.position.y) / win.size.y), p])
			FK.quad(glass, q[0], q[1], q[2], q[3], xf.basis.z * s)
			var back := xf if s > 0.0 else xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -th))
			var bz := 0.0 if s > 0.0 else 0.001
			var fw := 0.036 * u
			var hi := 0.024 * u if s > 0.0 else 0.012
			var r := win.grow(fw * 0.8)
			_bead(paint, back, r, fw, bz, hi, CREAMY, 0.4)
			var gz := (-th * 0.5 if big else 0.0155)
			_strip(paint, back, Vector2(0, win.position.y), Vector2(0, win.end.y), 0.017 * u, gz, 0.012, CREAMY, 0.2, 0)
			for sx: float in [-1.0, 1.0]:
				_strip(paint, back, Vector2(sx * 0.0085 * u, win.get_center().y), Vector2(sx * win.end.x, win.get_center().y), 0.017 * u, gz, 0.0115, CREAMY, 0.2, 0)
		_flower_box(k, xf * Transform3D(Basis(), Vector3(0, win.position.y - 0.04 * u, 0.02 * u)), ww * 0.62, u, big, i)
	_thatch(k, o, big, u)
	_climbers(k, o, big, u)
	_door(k, o, {"col": Color(0.8, 0.45, 0.47), "back": CREAMY.darkened(0.12), "wood": "x_lacquer", "hole": _heart(), "r": 0.072 if not big else 0.074, "style": "brace", "trim": Color(0.75, 0.4, 0.43), "metal": "x_iron", "iron": Color(0.22, 0.22, 0.24, 0.9), "boards": 3 if not big else 5})


static func _cobble(st: SurfaceTool, xf: Transform3D, hw: float, h: float, out: float, col: Color, seed: float, big: bool) -> void:
	var rows := 3 if not big else 5   # (from the ground up over it to the wall)
	var cols := 4 if not big else 6
	MS._sheet(st, rows, cols, func(i: int, j: int) -> Array:
		var a := PI * 0.5 * i / rows
		var x := (2.0 * j / cols - 1.0)
		var f := pow(1.0 - pow(absf(x), 3.0), 0.45) if absf(x) < 0.999 else 0.0
		var bump := 1.0 + 0.1 * (_h(j + i * 3.0, seed) - 0.5)
		return [xf * Vector3(x * hw, h * pow(sin(a), 0.7) * lerpf(0.55, 1.0, f) * bump, out * pow(cos(a), 0.6) * f * bump - 0.004), col, Vector2(x, float(i) / rows)], xf.basis * Vector3(0, 0.6, 1), seed)


# A leaf lying along d from `at`, its face toward `up`, bent a little down its middle.
static func _leaf(st: SurfaceTool, at: Vector3, d: Vector3, up: Vector3, l: float, w: float, col: Color, seed: float) -> void:
	d = d.normalized()
	var x := d.cross(up).normalized()
	var z := x.cross(d)
	var q := func(a: float, b: float, c: float) -> Array: return [at + d * l * b + x * w * a + z * l * c, col, Vector2(a, b)]
	FK.grp(st, seed)
	FK.quad(st, q.call(0.0, 0.0, 0.0), q.call(-1.0, 0.45, 0.1), q.call(0.0, 1.0, -0.12), q.call(0.0, 0.5, 0.0), z)
	FK.quad(st, q.call(0.0, 0.0, 0.0), q.call(0.0, 0.5, 0.0), q.call(0.0, 1.0, -0.12), q.call(1.0, 0.45, 0.1), z)


# A rose, open toward d: two or three rings of petals round a tight middle.
static func _rose(st: SurfaceTool, at: Vector3, d: Vector3, r: float, col: Color, seed: float, rings: int) -> void:
	var b := MS._to(d) * Basis(Vector3.UP, seed * 6.0)
	for i in rings:
		var t := float(i) / rings
		var rr := r * lerpf(1.0, 0.45, t)
		var n := 5
		var c := col.darkened(0.3 * t)
		for j in n:
			var a := TAU * (j + 0.5 * i) / n
			var v := func(ang: float, rad: float, up: float, w: float) -> Array: return [at + b * Vector3(cos(ang) * rad, up, sin(ang) * rad), c.lightened(0.22 * w), Vector2(0.4 * w, 0.4 + 0.5 * w)]
			FK.grp(st, seed)
			var lift := r * (0.1 + 0.4 * t)
			FK.quad(st, v.call(a, rr * 0.12, lift * 0.3, 0.0), v.call(a - 0.68, rr * 0.86, lift + r * 0.22, 0.7), v.call(a, rr * 1.06, lift + r * 0.12, 1.0), v.call(a + 0.68, rr * 0.86, lift + r * 0.22, 0.7), b.y)
	FK.grp(st, seed)
	for j in 5:
		var p := []
		for q: int in [j, j + 1]:
			var a := TAU * q / 5.0
			p.append([at + b * Vector3(cos(a) * r * 0.26, r * 0.22, sin(a) * r * 0.26), col.darkened(0.3), Vector2(0.3, 0.3)])
		FK.tri(st, p[0], p[1], [at + b * Vector3(0, r * 0.58, 0), col.darkened(0.12), Vector2(0, 0.8)], b * Vector3(cos(TAU * (j + 0.5) / 5.0), 0.5, sin(TAU * (j + 0.5) / 5.0)))


static func _flower_box(k: Dictionary, xf: Transform3D, hw: float, u: float, big: bool, seed: int) -> void:
	var paint := _s(k, "x_lacquer")
	var h := 0.085 * u
	var d := 0.085 * u
	_box(paint, xf, Vector3(-hw, -h, 0), Vector3(hw, 0, d), CREAMY.darkened(0.03), 0.4, "zY")
	_strip(paint, xf, Vector2(-hw - 0.006, -0.012 * u), Vector2(hw + 0.006, -0.012 * u), 0.022 * u, d - 0.001, 0.009, CREAMY, 0.5)
	_box(_s(k, "x_pitch"), xf, Vector3(-hw, -0.02 * u, 0.0), Vector3(hw, -0.002, d), Color(0.16, 0.1, 0.07, 0.4), 0.2, "XxyzZ")   # (earth, to the brim)
	var lf := _s(k, "x_leaf")
	var m := 9 if not big else 20
	for i in m:
		var x := lerpf(-hw * 0.9, hw * 0.9, (i + 0.5) / m)
		var r := _h(i, 0.17 * seed)
		var at := xf * Vector3(x, -0.016 * u, d * lerpf(0.3, 0.75, r))
		for j in (2 if not big else 3):
			var a := TAU * _h(i * 3.0 + j, 0.4 + seed)
			_leaf(lf, at, xf.basis * Vector3(cos(a) * 0.7, 0.9 - 0.6 * _h(i + j, 0.8), absf(sin(a)) * 0.8 + 0.1), xf.basis * Vector3(0, 0.4, 1), 0.075 * u, 0.016 * u, LEAF.lightened(0.12 * r), r)
		if i % 2 == 0 or big:
			_rose(lf, at + xf.basis * Vector3(0.0, (0.03 + 0.02 * r) * u, 0.018 * u), xf.basis * Vector3(0.3 * (r - 0.5), 0.6, 1.0), (0.024 if not big else 0.021) * u, [Color(0.97, 0.96, 0.9, 0.0), Color(0.68, 0.55, 0.86, 0.0), Color(0.98, 0.82, 0.36, 0.0)][int(_h(i, 0.23 * seed) * 2.99)], r, 1)


# How the thatch lies: (a round it, v up it) -> its surface there. Square with rounded corners at the eaves, a short ridge on top.
static func _thatch_at(o: Dictionary, a: float, v: float, out := 0.0) -> Vector3:
	var u := 1.0 if not _big(o) else 1.4
	var W: float = float(o["w"]) * 0.5 + float(o["ox"])
	var D: float = float(o["d"]) * 0.5 + float(o["oz"])
	var yl: float = float(o["eave"]) + 0.075 * u
	var H: float = float(o["ridge"]) - 0.02
	var p := lerpf(0.42, 0.8, smoothstep(0.2, 0.9, v))
	var cx := signf(cos(a)) * pow(absf(cos(a)), p)
	var cz := signf(sin(a)) * pow(absf(sin(a)), p)
	var t := pow(v, 1.3)
	var hx := lerpf(W, 0.0, t) + out
	var hz := lerpf(D, D * 0.42, t) + out
	var y := lerpf(yl, H, 1.0 - pow(1.0 - v, 1.45))
	var at := Vector3(cx * hx, y, cz * hz)
	return at + Vector3(0, _brow(o, at) * pow(1.0 - v, 2.0) + out * 0.8 * v, 0)


static func _brow(o: Dictionary, p: Vector3) -> float:   # (the eaves lift over the door)
	var u := 1.0 if not _big(o) else 1.4
	return 0.085 * u * exp(-pow(p.x / (float(o["dw"]) * 0.52), 4.0)) * smoothstep(float(o["d"]) * 0.36, float(o["d"]) * 0.52, p.z)


static func _thatch(k: Dictionary, o: Dictionary, big: bool, u: float) -> void:
	var st := _s(k, "x_straw")
	var E: float = o["eave"]
	var cols := 32 if not big else 72
	var rows := 8 if not big else 18
	var round_len := (float(o["w"]) + float(o["d"])) * 2.3
	var away := func(p: Vector3) -> Vector3: return Vector3(p.x, 0.25, p.z)
	var run := 0.62 * u
	MS._sheet(st, rows, cols, func(i: int, j: int) -> Array:
		var a := TAU * (j % cols) / cols
		var v := float(i) / rows
		var p := _thatch_at(o, a, v)
		var h := _h((j % cols) * 3.0 + i, 0.3)
		if i > 0 and i < rows:   # (not one bundle quite level with the next)
			p += Vector3(p.x, 0.0, p.z).normalized() * 0.012 * u * (h - 0.5)
		return [p, STRAW.lerp(Color(0.62, 0.47, 0.27), 0.45 * h * (1.0 - v)).darkened(0.1 * v), Vector2(-v * run, float(j) / cols * round_len)], away, 0.3)
	# the thick cut edge, and its underside back to the wall
	var edge := [[0.0, 0.0, 0.0], [0.012, -0.028, 0.1], [0.002, -0.058, 0.32], [-0.03, -0.075, 0.5]]
	MS._sheet(st, 3, cols, func(i: int, j: int) -> Array:
		var a := TAU * (j % cols) / cols
		var p := _thatch_at(o, a, 0.0, float(edge[i][0]) * u) + Vector3(0, float(edge[i][1]) * u, 0)
		return [p, STRAW.darkened(edge[i][2]), Vector2(float(edge[i][1]) * u, float(j) / cols * round_len)], away, 0.6)
	MS._sheet(st, 1, cols, func(i: int, j: int) -> Array:
		var a := TAU * (j % cols) / cols
		var p := _thatch_at(o, a, 0.0, -0.03 * u) + Vector3(0, -0.075 * u, 0)
		if i == 1:
			var s := minf((float(o["w"]) * 0.5 - 0.012) / maxf(absf(p.x), 0.001), (float(o["d"]) * 0.5 - 0.012) / maxf(absf(p.z), 0.001))
			p = Vector3(p.x * s, E - 0.002, p.z * s)
		return [p, STRAW.darkened(0.55), Vector2(i * 0.12, float(j) / cols * round_len)], Vector3.DOWN, 0.6)
	# the ridge: a thicker cap of finer straw, scalloped, pegged down with split hazel
	var pale := Color(0.72, 0.55, 0.3)
	var from := 0.62
	var lip := func(a: float) -> float: return from + 0.05 * absf(sin(a * 5.0))
	var cr := 2 if not big else 6
	MS._sheet(st, cr + 2, cols, func(i: int, j: int) -> Array:
		var a := TAU * (j % cols) / cols
		var v0: float = lip.call(a)
		var v := lerpf(v0, 1.0, clampf(i - 1.0, 0.0, cr) / cr)
		var p := _thatch_at(o, a, v, (0.02 * u) if i > 0 else -0.004)
		if i == cr + 2:   # (closed along the top)
			p = Vector3(0, p.y + 0.004 * u, p.z)
		return [p, pale.darkened(0.35 if i == 0 else 0.12 * _h((j % cols) + i, 0.7)), Vector2(-v * run, float(j) / cols * round_len)], away, 0.8)
	var rod := _s(k, "x_wood")
	var hazel := Color(0.42, 0.28, 0.17)
	if big:
		for row: float in [0.7, 0.86]:
			var pts := []
			for j in cols + 1:
				pts.append(_thatch_at(o, TAU * (j % cols) / cols, row, 0.027 * u))
			FK.sweep(rod, pts, _all(0.006 * u, pts.size()), hazel, 5, 0.2, Vector3.UP, false)
		for j in 24:
			var a := TAU * j / 24.0
			for w: float in [-1.0, 1.0]:
				var pts := []
				for q in 4:
					pts.append(_thatch_at(o, a + w * TAU / 48.0 * (q / 1.5 - 1.0), lerpf(0.7, 0.86, q / 3.0), 0.03 * u))
				FK.sweep(rod, pts, _all(0.0045 * u, 4), hazel.lightened(0.1), 4, 0.3, Vector3.UP, false)
	else:
		var pts := []
		for j in 25:
			pts.append(_thatch_at(o, TAU * (j % 24) / 24.0, 0.8, 0.026 * u))
		FK.sweep(rod, pts, _all(0.006, 25), hazel, 3, 0.2, Vector3.UP, false)
	# a bound knot of straw at each end of the ridge
	var rz := (float(o["d"]) * 0.5 + float(o["oz"])) * 0.42
	for s: float in [-1.0, 1.0]:
		MS._turn(st, MS._at(Vector3(0, float(o["ridge"]) - 0.02, s * (rz - 0.02)), Basis(Vector3.RIGHT, s * 0.22)), [[0.045 * u, -0.03 * u, pale], [0.036 * u, 0.03 * u], [0.02 * u, 0.052 * u, pale.darkened(0.4)], [0.034 * u, 0.075 * u, pale.lightened(0.1)], [0.026 * u, 0.115 * u], [0.0, 0.122 * u]], 8 if not big else 14)


static func _all(v, n: int) -> Array:
	var out := []
	out.resize(n)
	out.fill(v)
	return out


# Roses: a stem up either side of the door, over the eaves and along the brow of the thatch.
static func _climbers(k: Dictionary, o: Dictionary, big: bool, u: float) -> void:
	var W: float = o["w"]
	var D: float = o["d"]
	var E: float = o["eave"]
	var dw: float = o["dw"]
	var lf := _s(k, "x_leaf")
	var bark := _s(k, "x_wood")
	var brown := Color(0.36, 0.27, 0.17)
	var zf := D * 0.5 + 0.03 * u
	var mid := lerpf(dw * 0.5 + 0.075, W * 0.5, 0.55)
	for s: float in [-1.0, 1.0]:
		var pts := []
		var m := 7 if not big else 14
		var high := E - 0.05
		for i in m:   # (up the wall, wandering)
			var t := float(i) / (m - 1)
			pts.append(Vector3(s * (mid + 0.035 * u * sin(t * 9.0 + s)), lerpf(0.0, high, t), zf + (0.05 * u * (1.0 - t) * (1.0 - t))))
		var over := 6 if not big else 12
		var a0 := atan2(1.0, s * 0.8)
		var a1 := lerpf(a0, PI * 0.5, 0.82 if s < 0.0 else 0.5)
		for i in over:   # (out round the eaves, and along over the door)
			var t := float(i) / (over - 1)
			pts.append(_thatch_at(o, lerpf(a0, a1, t), 0.05 + 0.1 * sin(t * PI), 0.02 * u) + Vector3(0, -0.035 * u * (1.0 - smoothstep(0.0, 0.3, t)), 0))
		FK.sweep(bark, pts, range(pts.size()).map(func(i: int) -> float: return lerpf(0.0115, 0.005, float(i) / pts.size()) * u), brown, 4 if not big else 7, 0.3, Vector3.RIGHT)
		var leaves := 26 if not big else 90
		for i in leaves:
			var t := lerpf(0.06, 0.995, (i + _h(i, 0.2)) / leaves) * (pts.size() - 1)
			var p: Vector3 = (pts[int(t)] as Vector3).lerp(pts[mini(int(t) + 1, pts.size() - 1)], fposmod(t, 1.0))
			var out := Vector3(0, 0.15, 1) if t < m else Vector3(p.x * 0.4, 0.9, p.z)
			var side := Vector3(1 if i % 2 == 0 else -1, 0.8 * (_h(i, 0.5) - 0.2), 0.25)
			_leaf(lf, p + out.normalized() * 0.006, side, out, lerpf(0.045, 0.07, _h(i, 0.7)) * u, lerpf(0.013, 0.02, _h(i, 0.9)) * u, LEAF.lightened(0.16 * _h(i, 0.1)) if i % 3 > 0 else LEAF.darkened(0.15), _h(i, 0.4))
		var blooms := 8 if not big else 22
		for i in blooms:
			var t := lerpf(0.2, 0.98, (i + 0.6 * _h(i, 0.66 + s)) / blooms) * (pts.size() - 1)
			var p: Vector3 = (pts[int(t)] as Vector3).lerp(pts[mini(int(t) + 1, pts.size() - 1)], fposmod(t, 1.0))
			var out := (Vector3(0.5 * (_h(i, 0.3) - 0.5), 0.3, 1) if t < m - 1 else Vector3(p.x * 0.5, 0.8, p.z)).normalized()
			_rose(lf, p + out * 0.012 * u + Vector3(0.03 * u * (_h(i, 0.8) - 0.5), 0, 0), out, lerpf(0.03, 0.043, _h(i, 0.5)) * (u if not big else 1.15), ROSES[i % 3], _h(i, 0.9), 2 if not big else 3)


# ---------------------------------------------------------------- SEA

const CORAL := Color(0.83, 0.32, 0.25)
const NAVY := Color(0.13, 0.21, 0.38)
const TEAL := Color(0.3, 0.62, 0.64)
const SAIL := Color(0.95, 0.94, 0.89)
const DRIFT := Color(0.62, 0.55, 0.46)


# Half how wide the boat is at height y: straight sides, then drawn in to its stem.
static func _beam_at(o: Dictionary, y: float) -> float:
	var ys := float(o["eave"]) * 0.62
	var t := clampf((y - ys) / (float(o["ridge"]) - ys), 0.0, 1.0)
	return float(o["w"]) * 0.5 * (1.0 - pow(t, 2.15))


static func _deep_at(o: Dictionary, y: float) -> float:   # (and from its rail back to its keel)
	var ys := float(o["eave"]) * 0.55
	var t := clampf((y - ys) / (float(o["ridge"]) - ys), 0.0, 1.0)
	return float(o["d"]) * sqrt(1.0 - pow(t, 2.3))


# Its skin: a from -1 (one rail) through 0 (the keel) to 1, at height y, `out` further out.
static func _skin(o: Dictionary, a: float, y: float, out := 0.0) -> Vector3:
	var g := (1.0 - absf(a)) * PI * 0.5     # (0 at the rail, a quarter turn at the keel)
	var c := pow(cos(g), 0.42)
	var s := pow(sin(g), 0.42)
	var fade := clampf((float(o["ridge"]) - y) / 0.25, 0.0, 1.0)
	var n := Vector2(pow(cos(g), 1.4) + 0.001, pow(sin(g), 1.4)).normalized() * out * fade
	return Vector3(signf(a) * (_beam_at(o, y) * c + n.x), y, float(o["d"]) * 0.5 - _deep_at(o, y) * s - n.y)


# The hull's inside at the floor, `t` in from its skin: [[x, z], ...] from the keel to the rail; and one of them read off the other.
static func _inner(o: Dictionary, t: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 101:
		var p := _skin(o, i / 100.0, float(o["base"]), -t)
		out.append(Vector2(maxf(p.x, 0.0), p.z))
	return out


static func _across(inner: PackedVector2Array, at: float, x_known: bool) -> float:
	var a := 0 if x_known else 1
	for i in range(1, inner.size()):
		if inner[i][a] >= at and inner[i][a] > inner[i - 1][a]:
			return lerpf(inner[i - 1][1 - a], inner[i][1 - a], clampf(inverse_lerp(inner[i - 1][a], inner[i][a], at), 0.0, 1.0))
	return inner[-1][1 - a]


# Where the planks' edges run: so far round that each is about as wide as the next.
static func _edges(o: Dictionary, n: int) -> Array:
	var y := float(o["base"])
	var at := [0.0]
	var last := _skin(o, 0.0, y)
	for i in range(1, 201):
		var p := _skin(o, i / 200.0, y)
		at.append(float(at[i - 1]) + p.distance_to(last))
		last = p
	var out := []
	for j in n + 1:
		var want: float = float(at[200]) * j / n
		var i := 0
		while i < 199 and float(at[i + 1]) < want:
			i += 1
		out.append(clampf((i + inverse_lerp(at[i], at[i + 1], want)) / 200.0, 0.0, 1.0))
	return out


static func _sea(k: Dictionary, o: Dictionary) -> void:
	var big := _big(o)
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var H: float = o["ridge"]
	var dw: float = o["dw"]
	var top := y0 + float(o["dh"])
	var u := 1.0 if not big else 1.4
	var paint := _s(k, "x_lacquer")
	var wood := _s(k, "x_stave")
	var zf := D * 0.5
	var inner := _inner(o, 0.02 * u)
	_floor(k, o, DRIFT, 0.03, func(x: float) -> float: return -_across(inner, absf(x), true))
	var bo := o.duplicate()   # (the bench stands a little forward, clear of the round of the hull)
	bo["d"] = D - 0.07 * u
	bo["seat"] = float(o["seat"]) - 0.035
	var wide := func(z: float) -> float: return _across(inner, z, false)
	_bench(k, bo, DRIFT.lightened(0.2), 0.004, float(wide.call(-float(bo["d"]) * 0.5 + 0.01)) - 0.004, wide)
	# a cove round the floor, where its boards stop short of the hull
	var cn := 16 if not big else 36
	var fy := y0 + 0.014 + OH.TH * 0.5
	MS._sheet(wood, 2, cn, func(i: int, q: int) -> Array:
		var a := lerpf(-1.0, 1.0, float(q) / cn)
		var e: Array = [[0.03, 0.014], [0.018, 0.05], [-0.004, 0.052]][i]
		return [_skin(o, signf(a) * pow(absf(a), 1.35), fy + float(e[0]), -float(e[1]) * u), DRIFT.darkened(0.12), Vector2(q * 0.12, i * 0.03)], func(p: Vector3) -> Vector3: return Vector3(-p.x, 0.4, zf - p.z), 0.45)
	# the hull: lapped planks, outside and in
	var n := 6 if not big else 8
	var ed := _edges(o, n)
	var rows := 16 if not big else 26
	var ylow := 0.012
	var lapped := 0.012 * u
	var yat := func(i: int) -> float: return lerpf(ylow, H, 1.0 - pow(1.0 - float(i) / rows, 1.25))
	for s: float in [-1.0, 1.0]:
		for j in n:
			var a0: float = ed[j]
			var a1: float = ed[j + 1]
			var col: Color = CORAL if j < n - 2 else (SAIL if j == n - 2 else NAVY)
			col = col.darkened(0.07 * _h(j, 0.3 + 0.2 * s))
			var sd := _h(j, 0.6 + 0.1 * s)
			var cols := 1 if not big else 2
			var away := func(p: Vector3) -> Vector3: return p - Vector3(0, p.y, zf * 0.4)
			MS._sheet(paint, rows, cols, func(i: int, q: int) -> Array:
				var t := float(q) / cols
				return [_skin(o, s * lerpf(a0, a1, t), yat.call(i), lapped * (1.0 - t) + (0.0015 if j < n - 1 else 0.0)), Color(col, 1.0 if big and q == 1 else 0.6), Vector2(yat.call(i), t * 0.15)], away, sd)
			if j > 0:   # (the plank's edge, over the one below it)
				MS._sheet(paint, rows, 1, func(i: int, q: int) -> Array: return [_skin(o, s * a0, yat.call(i), lapped if q == 0 else 0.0), Color(col.darkened(0.25), 0.7), Vector2(yat.call(i), q * 0.01)], func(p: Vector3) -> Vector3: return _skin(o, s * maxf(a0 - 0.1, 0.0), p.y) - _skin(o, s * a0, p.y), sd)
	var irows := 8 if not big else 20
	var icols := 1 if not big else 2
	var strake := 0.17 if not big else 0.2   # (about how wide each one is)
	for s: float in [-1.0, 1.0]:   # inside, bare and oiled
		for j in n:
			var a0: float = ed[j]
			var a1: float = ed[j + 1]
			var col := DRIFT.lightened(0.12 * _h(j, 0.7 + 0.1 * s))
			MS._sheet(wood, irows, icols, func(i: int, q: int) -> Array:
				var y := lerpf(y0, H - 0.05, float(i) / irows)
				return [_skin(o, s * lerpf(a0, a1, float(q) / icols), y, -0.016 * u), col, Vector2(y, strake * q / icols)], func(p: Vector3) -> Vector3: return Vector3(-p.x, 0, zf - p.z + 0.05), _h(j, 0.4 + 0.2 * s))
	var knee := PackedVector2Array()   # (a shaped board across the peak, where stem, rails and planks meet)
	for q in 13:
		var p := _skin(o, lerpf(-1.0, 1.0, q / 12.0), H - 0.2 * u, -0.045 * u)
		knee.append(Vector2(p.x, maxf(-p.z, 0.024 - zf)))
	_cut(wood, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, H - 0.2 * u, 0)), knee, 0.0, 0.02 * u, DRIFT.lightened(0.05), 0.35)
	if big:   # its ribs
		for y: float in [0.95, 1.5, 2.05, 2.5]:
			var pts := []
			for q in 21:
				var aa := lerpf(-0.97, 0.97, q / 20.0)
				pts.append(_skin(o, signf(aa) * pow(absf(aa), 1.35), y, -0.03))
			FK.sweep(wood, pts, _all(0.017, 21), DRIFT.darkened(0.25), 6, 0.4, Vector3.UP, false)
	# the keel, from the ground up its back and over to the stem's head
	var keel := []
	var km := 16 if not big else 24
	for i in km + 1:
		keel.append(_skin(o, 0.0, yat.call(roundi(float(i) * rows / km)), 0.014 * u))
	keel[km] = Vector3(0, H + 0.004, zf - 0.012)
	keel.append(Vector3(0, H + 0.075 * u, zf + 0.012 * u))
	_spine(wood, keel, 0.021 * u, 0.026 * u, DRIFT.darkened(0.3))
	# rails round its mouth
	for s: float in [-1.0, 1.0]:
		var rail := []
		var rm := 16 if not big else 26
		for i in rm + 1:
			var y := lerpf(ylow, H, 1.0 - pow(1.0 - float(i) / rm, 1.5))
			rail.append(Vector3(s * (_beam_at(o, y) + 0.004), y, zf + 0.004))
		FK.sweep(paint, rail, _all(Vector2(0.026 * u, 0.023 * u), rail.size()), SAIL, 6 if not big else 10, 0.4, Vector3.BACK)
	# an iron ring through the stem's head
	_torus(_s(k, "x_iron"), MS._at(Vector3(0, H + 0.03 * u, zf + 0.03 * u), Basis(Vector3.RIGHT, 1.2)), 0.034 * u, 0.006 * u, 12 if not big else 24, 5 if not big else 8, func(_t: float) -> Color: return Color(0.36, 0.36, 0.38, 0.7))
	# the front: striped boards, cut to the boat's lines
	var foot := y0 - 0.03
	var th := 0.022
	var front := Transform3D(Basis(), Vector3(0, 0, zf - th * 0.5))
	var pw := 0.095 if not big else 0.1
	var half := W * 0.5 - 0.012
	var nb := roundi(half * 2.0 / pw)
	nb += 1 - nb % 2   # (an odd number: one in the middle, under the peak)
	pw = half * 2.0 / nb
	var head := func(x: float) -> float:   # (how high the mouth is, x from its middle)
		var lo := float(o["eave"]) * 0.62
		var hi := H
		for i in 24:
			var m := (lo + hi) * 0.5
			if _beam_at(o, m) - 0.006 > absf(x):
				lo = m
			else:
				hi = m
		return lo
	for i in nb:
		var a := -half + pw * i
		var b := a + pw
		var col := (TEAL if i % 2 == 0 else SAIL).darkened(0.08 * _h(i, 0.4))
		var spans := []
		var hx := dw * 0.5
		if b <= -hx + 0.001 or a >= hx - 0.001:
			spans = [[a, b, foot]]
		else:   # (over the door, and a sliver beside it where the doorway's edge falls inside a board)
			spans = [[maxf(a, -hx), minf(b, hx), top]]
			if a < -hx - 0.003:
				spans.append([a, -hx, foot])
			if b > hx + 0.003:
				spans.append([hx, b, foot])
		for sp: Array in spans:
			var xa: float = sp[0] + 0.0002
			var xb: float = sp[1] - 0.0002
			var cuts := [xa, xb]
			if xa < 0.0 and xb > 0.0:
				cuts = [xa, 0.0, xb]
			for c in cuts.size() - 1:
				OH._plank(paint, front, cuts[c], cuts[c + 1], sp[2], head.call(cuts[c]), head.call(cuts[c + 1]), th, col, DRIFT.lightened(0.1), _h(i, 0.7), true)
	_casing(k, o, "x_lacquer", SAIL, 0.06 if not big else 0.085, 0.02 * u, true)
	# a life ring over the door
	var rr := 0.115 * u
	var ry := top + 0.085 * u + rr + 0.045 * u
	var tr := 0.034 * u
	var at := MS._at(Vector3(0, ry, zf + tr * 0.82), Basis(Vector3.RIGHT, PI * 0.5))
	_torus(paint, at, rr, tr, 24 if not big else 48, 8 if not big else 12, func(t: float) -> Color: return Color(CORAL if fposmod(t * 4.0 + 0.25, 1.0) < 0.42 else SAIL, 1.0))
	var rope := _s(k, "x_rope")
	var hemp := Color(0.8, 0.68, 0.46, 0.08 * u)
	var pts := []
	var rn := 24 if not big else 48
	for i in rn + 1:   # (its grab line, caught at the four bands)
		var a := TAU * (i % rn) / rn
		pts.append(at * Vector3(cos(a) * (rr + tr * lerpf(1.0, 1.7, absf(sin(a * 2.0)))), -0.004, sin(a) * (rr + tr * lerpf(1.0, 1.7, absf(sin(a * 2.0))))))
	FK.sweep(rope, pts, _all(0.0055 * u, rn + 1), hemp, 4 if not big else 7, 0.2, Vector3.BACK, false)
	# pegged on the right side: an oar; a coil of rope low on the left
	var side := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(W * 0.5 + 0.004, 0, 0))
	_oar(k, side * Transform3D(Basis(Vector3.BACK, 0.05), Vector3(-0.12 * u, 0.12, 0.034 * u)), (1.42 if not big else 1.9), u, big)
	var coil := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-W * 0.5 - 0.004, 0, 0)) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.14 * u, 1.02 * (1.0 if not big else 1.2), 0.022 * u))
	for i in (2 if not big else 4):
		_torus(rope, coil * Transform3D(Basis(Vector3.BACK, 0.04 * i) , Vector3(0.004 * i, (0.0 if i % 2 == 0 else 0.012) * u, 0.006 * i)), (0.085 + 0.012 * i) * u, 0.0095 * u, 18 if not big else 32, 5 if not big else 7, func(_t: float) -> Color: return hemp)
	MS._turn(wood, coil * Transform3D(Basis(), Vector3(0, -0.02 * u, -0.085 * u)), [[0.011 * u, 0.0, DRIFT.darkened(0.3)], [0.011 * u, 0.06 * u], [0.016 * u, 0.064 * u], [0.0, 0.074 * u]], 7 if not big else 12)
	# what it stands on: two baulks of driftwood
	for sx: float in [-1.0, 1.0]:
		var x := sx * (W * 0.5 - 0.11)
		_box(_s(k, "x_beam", ""), Transform3D(), Vector3(x - 0.055, 0.0, -D * 0.5 - 0.03), Vector3(x + 0.055, y0 - 0.001, zf + 0.09), DRIFT.darkened(0.2 + 0.05 * sx), 0.4 + 0.2 * sx, "y")
	_box(wood, Transform3D(), Vector3(-dw * 0.5 + 0.002, 0.012, zf - 0.03), Vector3(dw * 0.5 - 0.002, y0 + 0.022, zf + 0.012), DRIFT.darkened(0.1), 0.3, "yz")
	_door(k, o, {"col": Color(0.95, 0.75, 0.3), "back": DRIFT.lightened(0.1), "wood": "x_lacquer", "hole": _round(20 if not big else 32), "r": 0.078 if not big else 0.08, "style": "brace", "trim": Color(0.9, 0.68, 0.25), "metal": "x_iron", "iron": Color(0.24, 0.25, 0.27, 0.9), "boards": 3 if not big else 5})
	# a brass porthole ring round the hole in the door
	var hr := 0.078 if not big else 0.08
	var hy := float(o["dh"]) - 0.02 - (0.26 if big else 0.22) - hr
	MS._turn(_s(k, "x_gilt", "Door"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((dw - 0.008) * 0.5, hy, -0.008)), [[hr + 0.022, 0.0, GOLD], [hr + 0.02, 0.012], [hr + 0.004, 0.015], [hr - 0.003, 0.009], [hr - 0.003, -0.002]], 20 if not big else 36)


# A squared timber following pts, `half` wide, `deep` either side.
static func _spine(st: SurfaceTool, pts: Array, half: float, deep: float, col: Color) -> void:
	var run := [0.0]
	for i in range(1, pts.size()):
		run.append(float(run[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var ring := func(i: int) -> Array:
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var out: Vector3 = t.cross(Vector3.RIGHT).normalized()   # (away from the boat)
		var p: Vector3 = pts[i]
		return [p + Vector3(half, 0, 0) - out * deep, p + Vector3(half, 0, 0) + out * deep, p - Vector3(half, 0, 0) + out * deep, p - Vector3(half, 0, 0) - out * deep, out]
	for side in 4:
		FK.grp(st, 0.4)
		for i in pts.size() - 1:
			var q := []
			for c: Vector2i in [Vector2i(i, 0), Vector2i(i, 1), Vector2i(i + 1, 1), Vector2i(i + 1, 0)]:
				q.append([ring.call(c.x)[(side + c.y) % 4], col, Vector2(run[c.x], c.y * half * 2.0)])
			var o: Vector3 = ring.call(i)[4]
			FK.quad(st, q[0], q[1], q[2], q[3], [Vector3.RIGHT, o, Vector3.LEFT, -o][side])
	for e: int in [0, pts.size() - 1]:
		var r: Array = ring.call(e)
		var way: Vector3 = ((pts[0] as Vector3) - pts[1]) if e == 0 else ((pts[e] as Vector3) - pts[e - 1])
		FK.grp(st, 0.5)
		FK.quad(st, [r[0], col, Vector2(100, 0)], [r[1], col, Vector2(100.05, 0)], [r[2], col, Vector2(100.05, 0.05)], [r[3], col, Vector2(100, 0.05)], way)


# An oar standing on its blade, hung flat: from the origin up, l long.
static func _oar(k: Dictionary, xf: Transform3D, l: float, u: float, big: bool) -> void:
	var n := 6 if not big else 10
	var wood := Color(0.8, 0.62, 0.4)
	var loom := []
	var rad := []
	for e: Array in [[0.3, 0.012], [0.5, 0.0135], [0.86, 0.0145], [0.88, 0.0105], [0.99, 0.012]]:
		loom.append(xf * Vector3(0, l * e[0], 0))
		rad.append(float(e[1]) * u)
	FK.sweep(_s(k, "x_wood"), loom, rad, wood, n, 0.3, xf.basis.x)
	var bl := l * 0.34
	var w := 0.05 * u
	var sts := [[xf * Vector3(0, 0, 0), w * 0.82, 0.004 * u, CORAL], [xf * Vector3(0, bl * 0.12, 0), w, 0.006 * u, CORAL], [xf * Vector3(0, bl * 0.42, 0), w * 0.92, 0.008 * u, CORAL], [xf * Vector3(0, bl * 0.421, 0), w * 0.92, 0.008 * u, SAIL], [xf * Vector3(0, bl * 0.62, 0), w * 0.66, 0.01 * u, SAIL], [xf * Vector3(0, bl * 0.86, 0), 0.016 * u, 0.012 * u, wood], [xf * Vector3(0, bl, 0), 0.0135 * u, 0.0125 * u, wood]]
	TS._loft(_s(k, "x_lacquer"), sts, xf.basis.x, SAIL, 1.0, 1, 8 if not big else 14)
	for v: float in [0.45, 0.8]:   # (the two pegs it hangs on)
		for s: float in [-1.0, 1.0]:
			MS._turn(_s(k, "x_wood"), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * 0.026 * u, l * v, -0.05 * u)), [[0.009 * u, 0.0, DRIFT.darkened(0.3)], [0.009 * u, 0.07 * u], [0.0, 0.075 * u]], 5 if not big else 10)


# ---------------------------------------------------------------- what is solid (the walk-in one)

# [[shape, place], ...] beside the floor, the bench and the door, which are the same in every look (outhouse.gd _shapes).
static func solids(o: Dictionary, look: int) -> Array:
	var out := []
	var u := 1.4
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var E: float = o["eave"]
	var H: float = o["ridge"]
	var dw: float = o["dw"]
	var top := y0 + float(o["dh"])
	var box := func(a: Vector3, b: Vector3, xf := Transform3D()) -> void:
		var s := BoxShape3D.new()
		s.size = (b - a).abs()
		out.append([s, xf * Transform3D(Basis(), (a + b) * 0.5)])
	var hull := func(pts: Array) -> void:
		var s := ConvexPolygonShape3D.new()
		s.points = PackedVector3Array(pts)
		out.append([s, Transform3D()])
	if look != SEA:
		var th := 0.05
		for sx: float in [-1.0, 1.0]:
			box.call(Vector3(sx * W * 0.5, 0, -D * 0.5), Vector3(sx * (W * 0.5 - th), E, D * 0.5))
			box.call(Vector3(sx * W * 0.5, 0, D * 0.5 - th), Vector3(sx * dw * 0.5, E, D * 0.5))
		box.call(Vector3(-W * 0.5, 0, -D * 0.5), Vector3(W * 0.5, E, -D * 0.5 + th))
		box.call(Vector3(-dw * 0.5, top, D * 0.5 - th), Vector3(dw * 0.5, E, D * 0.5))
	match look:
		TIMBER:
			_kerb(box, o, 0.05, float(o["foot"]))
			box.call(Vector3(-dw * 0.5, 0, D * 0.5 - 0.05), Vector3(dw * 0.5, y0 + 0.012, D * 0.5 + 0.1))
			var hx := W * 0.5 + float(o["ox"]) + 0.05
			var hz := D * 0.5 + float(o["oz"]) + 0.03
			var m := (H - E) / (W * 0.5)
			var t := 0.085 * sqrt(1.0 + m * m)   # (deck, shingles and barge boards)
			for sx: float in [-1.0, 1.0]:
				hull.call([Vector3(sx * hx, H - m * hx, -hz), Vector3(sx * hx, H - m * hx, hz), Vector3(sx * hx, H - m * hx + t, -hz), Vector3(sx * hx, H - m * hx + t, hz), Vector3(0, H, -hz), Vector3(0, H, hz), Vector3(0, H + t, -hz), Vector3(0, H + t, hz)])
				for sz: float in [-1.0, 1.0]:   # (the barge boards hang below it)
					var hang := []
					for p: Vector2 in [Vector2(sx * hx, H - m * hx), Vector2(0, H)]:
						for v: Vector2 in [Vector2(0, hz - 0.03), Vector2(0, hz), Vector2(0.2, hz - 0.03), Vector2(0.2, hz)]:
							hang.append(Vector3(p.x, p.y - v.x, sz * v.y))
					hull.call(hang)
			hull.call([Vector3(-W * 0.5, E, -D * 0.5), Vector3(W * 0.5, E, -D * 0.5), Vector3(0, H, -D * 0.5), Vector3(-W * 0.5, E, D * 0.5), Vector3(W * 0.5, E, D * 0.5), Vector3(0, H, D * 0.5)])   # (gables and loft)
		HEAVEN:
			var h := _heaven_heights(o)
			for i in 2:
				var g := 0.12 * 1.45 - 0.045 * 1.45 * i
				box.call(Vector3(-W * 0.5 - g, 0, -D * 0.5 - g), Vector3(W * 0.5 + g, y0 * 0.5 * (i + 1), D * 0.5 + g))
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var s := CylinderShape3D.new()
					s.radius = 0.05 * 1.45
					s.height = E - y0
					out.append([s, Transform3D(Basis(), Vector3(sx * (W * 0.5 + OUT * 1.45), (y0 + E) * 0.5, sz * (D * 0.5 + OUT * 1.45)))])
			var c0 := (0.05 * 1.5 + OUT + 0.034) * 1.45
			box.call(Vector3(-W * 0.5 - c0, h["cornice"], -D * 0.5 - c0), Vector3(W * 0.5 + c0, h["drum"], D * 0.5 + c0))
			var R: float = h["R"]
			var pts := []
			for r: Vector2 in [Vector2(R + 0.04, h["drum"]), Vector2(R, h["dome"])] + range(1, 7).map(func(i: int) -> Vector2: return Vector2((R - 0.004) * pow(cos(i / 6.0 * PI * 0.5), 0.8) if i < 6 else 0.0, float(h["dome"]) + float(h["H"]) * (sin(i / 6.0 * PI * 0.5) + 0.12 * pow(i / 6.0, 5.0)))):
				for i in (20 if r.x > 0.0 else 1):
					pts.append(Vector3(cos(TAU * i / 20.0) * r.x, r.y, sin(TAU * i / 20.0) * r.x))
			hull.call(pts)
			var tip: float = h["tip"]
			box.call(Vector3(-0.045, tip - 0.05, -0.045), Vector3(0.045, tip + 0.13, 0.045))
			box.call(Vector3(-0.012, tip, -0.012), Vector3(0.012, tip + 0.3, 0.012))
			var lean := Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, 0.2)
			for i in 12:   # (the halo)
				box.call(Vector3(-0.05, -0.018, 0.163), Vector3(0.05, 0.018, 0.2), Transform3D(lean * Basis(Vector3.UP, TAU * i / 12.0), Vector3(0, tip + 0.165 * 1.45, 0)))
			var sun := []
			for i in 9:
				for z: float in [D * 0.5 + c0, D * 0.5 + c0 + 0.03]:
					var d := Vector2.from_angle(PI * i / 8.0) * 0.3
					sun.append(Vector3(d.x, float(h["cornice"]) + d.y, z))
			hull.call(sun)
		GARDEN:
			_kerb(box, o, 0.075, y0)
			box.call(Vector3(-dw * 0.5 - 0.05, 0, D * 0.5 - 0.06), Vector3(dw * 0.5 + 0.05, y0 - 0.002, D * 0.5 + 0.14))
			var pts := []
			for i in 24:
				var a := TAU * i / 24.0
				for v: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
					pts.append(_thatch_at(o, a, v))
				var p := _thatch_at(o, a, 0.0)
				pts.append(Vector3(p.x, E, p.z))
			hull.call(pts)
			for sx: float in [-1.0, 1.0]:   # (the flower boxes)
				var hw := 0.44 * 0.62
				box.call(Vector3(sx * W * 0.5, 1.22 - 0.056 - 0.119, -hw), Vector3(sx * (W * 0.5 + 0.028 + 0.119), 1.22 - 0.056, hw))
		SEA:
			var inner := _inner(o, 0.03)
			var floor_y := y0 + OH.TH
			var bench := float(o["seat"]) - 0.035   # (as _sea moves it)
			var bz := -(D - 0.07 * u) * 0.5 + 0.004 + bench
			var deck := []
			var seat := []
			for p in inner:
				for sx: float in [-1.0, 1.0]:
					deck.append(Vector3(sx * p.x, 0.0, p.y))
					deck.append(Vector3(sx * p.x, floor_y, p.y))
					if p.y < bz:
						seat.append(Vector3(sx * p.x, floor_y, p.y))
						seat.append(Vector3(sx * p.x, floor_y + bench, p.y))
			hull.call(deck)
			hull.call(seat)
			var ys := [0.0, 1.2, 1.7, 2.1, 2.5, 2.85, 3.1, H - 0.02]
			var aa := [-1.0, -0.72, -0.5, -0.28, 0.0, 0.28, 0.5, 0.72, 1.0]
			for i in ys.size() - 1:
				for j in aa.size() - 1:
					var pts := []
					for y: float in [ys[i], ys[i + 1]]:
						for a: float in [aa[j], aa[j + 1]]:
							pts.append(_skin(o, a, y, 0.014))
							pts.append(_skin(o, a, y, -0.045))
					hull.call(pts)
			for sx: float in [-1.0, 1.0]:   # the boards round the doorway, the rail with them
				var side := []
				var over := []
				for z: float in [D * 0.5 - 0.03, D * 0.5 + 0.02]:
					side.append(Vector3(sx * dw * 0.5, 0, z))
					side.append(Vector3(sx * dw * 0.5, top, z))
					for y: float in [0.0, 1.38, 1.6, 1.85, top]:
						side.append(Vector3(sx * (_beam_at(o, y) + 0.02), y, z))
					if sx > 0.0:
						for y: float in [top, 2.4, 2.6, 2.8, 3.0, 3.15, H]:
							for s2: float in [-1.0, 1.0]:
								over.append(Vector3(s2 * (_beam_at(o, y) + 0.02), y, z))
				hull.call(side)
				if not over.is_empty():
					hull.call(over)
				var x := sx * (W * 0.5 - 0.11)
				box.call(Vector3(x - 0.055, 0, -D * 0.5 - 0.03), Vector3(x + 0.055, y0, D * 0.5 + 0.09))
			var ring := CylinderShape3D.new()
			ring.radius = (0.115 + 0.034) * u
			ring.height = 0.068 * u
			out.append([ring, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, top + (0.085 + 0.115 + 0.045) * u, D * 0.5 + 0.034 * u * 0.82))])
	return out


# What stands out along the foot of the walls, either side of the doorway.
static func _kerb(box: Callable, o: Dictionary, out: float, h: float) -> void:
	var x := float(o["w"]) * 0.5 + out
	var z := float(o["d"]) * 0.5 + out
	for sx: float in [-1.0, 1.0]:
		box.call(Vector3(sx * x, 0, -z), Vector3(sx * (x - out - 0.03), h, z))
		box.call(Vector3(sx * x, 0, z), Vector3(sx * float(o["dw"]) * 0.5, h, z - out - 0.03))
	box.call(Vector3(-x, 0, -z), Vector3(x, h, -z + out + 0.03))
