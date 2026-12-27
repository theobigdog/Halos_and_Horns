# The smaller machines of the map Halo Works (halo_works_pieces.gd): the foundry pot, the polishing bench, the overhead rail that carries
# finished halos through the hall, the signs. Each build fills a Dictionary of buckets (fine_kit.gd: "x_..." its own substances, "ht_..."
# those of halo_works_things_shaders.gd). The three loose props of the factory are halo_works_props.gd's.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const TS = preload("res://scripts/halo_works_things_shaders.gd")

const POT := Vector3(2.8, 3.0, 2.0)        # a pot of molten gold slung in its frame
const WHEEL := Vector3(2.0, 1.45, 0.9)     # a bench with two buffing wheels
const RAIL := Vector3(6.0, 1.3, 0.9)       # any length (x): track on top, halos hanging from it; origin the bottom middle
const LOOKS := {
	"hw_pot": ["Full, glowing", "Cooling, a crust on it", "Empty and cold"],
	"hw_wheel": ["Two wheels", "Two wheels, at rest"],
	"hw_rail": ["Halos on their way"],
	"hw_sign": ["Halo Works", "Days without a fall: 0", "Foundry", "Polishing", "Quality control", "Packing & shipping", "Rejects", "Stores", "Lockers", "Hands clear", "Belt rules", "Way out"],
}
# width, height and depth of each sign, its foot at y 0 and its back at z 0
const SIGNS := [Vector3(6.0, 1.5, 0.14), Vector3(2.4, 1.3, 0.08), Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(2.8, 0.5, 0.06),
	Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(1.2, 0.9, 0.04), Vector3(1.0, 1.3, 0.04), Vector3(1.6, 0.42, 0.05)]

# painted steel ("x_paint", alpha its gloss) and the rest, each with the alpha its substance reads
const BLUE := Color(0.3, 0.42, 0.55, 0.4)
const DEEP := Color(0.2, 0.29, 0.39, 0.4)
const DARK := Color(0.12, 0.125, 0.135, 0.25)
const RED := Color(0.72, 0.18, 0.12, 0.45)
const CREAM := Color(0.93, 0.88, 0.77, 1.0)
const GOLD := Color(0.93, 0.7, 0.32, 0.12)
const IRON := Color(0.225, 0.22, 0.225, 0.22)
const SOOT := Color(0.12, 0.112, 0.11, 0.42)
const HALO := Color(1.0, 0.8, 0.4, 1.0)
const NIGHT := Color(0.13, 0.215, 0.32, 0.4)     # the signs' enamel
const INK := Color(0.12, 0.19, 0.28, 1.0)
const PALE_GOLD := Color(0.97, 0.84, 0.53, 1.0)
const BODY := "Inter-Regular.otf"


static func owns(b: String) -> bool:
	return b.begins_with("ht_")


static func material(b: String) -> Material:
	return TS.material(b)


static func materials() -> Array:
	return TS.materials()


static func dress(mi: MeshInstance3D, b: String) -> void:
	if b == "ht_ride":
		mi.extra_cull_margin = 1.6   # (the last halo runs on past the box round them all)
	if b in ["ht_molten", "ht_crust", "ht_lit"]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func build(k: Dictionary, kind: String, look: int, d: Vector3) -> void:
	match kind:
		"hw_pot": _pot(k, look)
		"hw_wheel": _wheel(k, look)
		"hw_rail": _rail(k, d.x)
		"hw_sign": _sign(k, look)


# [[shape, where, is it glass], ...]
static func solids(kind: String, look: int, d: Vector3) -> Array:
	match kind:
		"hw_pot": return _pot_solids(look)
		"hw_wheel": return _wheel_solids()
		"hw_rail": return _rail_solids(d.x)
	return _sign_solids(look)


# ---------------------------------------------------------------- solids

static func _box(c: Vector3, s: Vector3) -> Array:
	var b := BoxShape3D.new()
	b.size = s
	return [b, c]


static func _drum(r: float, y0: float, y1: float) -> Array:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = y1 - y0
	return [c, Vector3(0, (y0 + y1) * 0.5, 0)]


static func _hull(pts: Array) -> Array:
	var h := ConvexPolygonShape3D.new()
	h.points = PackedVector3Array(pts)
	return [h, Vector3.ZERO]


# The solid of a _strut.
static func _strut_solid(a: Vector3, b: Vector3, side: Vector3, w: float, t: float) -> Array:
	var up := (b - a).normalized()
	var o := side.cross(up)
	var pts := []
	for e: Vector3 in [a, b]:
		for sx: float in [-0.5, 0.5]:
			for sz: float in [-0.5, 0.5]:
				pts.append(e + side * sx * w + o * sz * t)
	return _hull(pts)


# A wheel's or a drum's lying along x, its rim at the angles a0..a1 (from the front, up and over) as far out as r.call(a) says.
static func _wheel_solid(x: float, wide: float, at: Vector2, r: Callable, n := 10) -> Array:
	var pts := []
	for i in n:
		var a := TAU * i / n
		var q := Vector2(sin(a), cos(a)) * float(r.call(a))
		for sx: float in [-0.5, 0.5]:
			pts.append(Vector3(x + sx * wide, at.x + q.x, at.y + q.y))
	return _hull(pts)


# ---------------------------------------------------------------- shapes

static func al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# A bar from a to b, w wide along `side` and t thick.
static func _strut(st: SurfaceTool, a: Vector3, b: Vector3, side: Vector3, w: float, t: float, col: Color, bev := 0.006) -> void:
	var up := (b - a).normalized()
	F.board(st, (a + b) * 0.5, Vector3(w, a.distance_to(b), t), col, 1, bev, 0.0, Basis(side, up, side.cross(up)))


# finish_kitchen_fittings.gd's mitered frame, in the color's own alpha where its section doesn't say another.
static func _frame(st: SurfaceTool, w: float, h: float, prof: Array, col: Color, xf: Transform3D) -> void:
	F.mitred(st, w, h, prof.map(func(p: Array) -> Array: return p if p.size() > 2 else [p[0], p[1], col.a]), col, xf)


# A bar bent into a closed loop through pts (more or less in one plane), its end meeting its beginning.
static func _loop(st: SurfaceTool, pts: Array, r: float, col: Color, n := 8, seed := 0.0) -> void:
	var m := pts.size()
	var flat := Vector3.ZERO
	for i in m:
		flat += ((pts[i] as Vector3) - pts[0]).cross((pts[(i + 1) % m] as Vector3) - pts[0])
	flat = flat.normalized()
	var put := func(i: int, j: int) -> Array:
		var along: Vector3 = ((pts[(i + 1) % m] as Vector3) - pts[(i + m - 1) % m]).normalized()
		var side := (flat - along * flat.dot(along)).normalized()
		var a := TAU * (j % n) / n
		return [(pts[i % m] as Vector3) + (side * cos(a) + along.cross(side) * sin(a)) * r, col, Vector2(float(j) / n, float(i) / m)]
	FK.grp(st, seed)
	for i in m:
		for j in n:
			var a: Array = put.call(i, j)
			var c: Array = put.call(i + 1, j + 1)
			FK.quad(st, a, put.call(i + 1, j), c, put.call(i, j + 1), ((a[0] as Vector3) - pts[i]) + ((c[0] as Vector3) - pts[(i + 1) % m]))


static func _oval(c: Vector3, u: Vector3, v: Vector3, ru: float, rv: float, n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		out.append(c + u * cos(a) * ru + v * sin(a) * rv)
	return out


# A section [[x, r], ...] (closed) run round an axle along x, from angle a0 to a1 (0 the front, a quarter turn the top).
static func _round_axle(st: SurfaceTool, prof: Array, x: float, at: Vector2, a0: float, a1: float, n: int, col: Color) -> void:
	var poly := PackedVector2Array()
	for p: Array in prof:
		poly.append(Vector2(p[0], p[1]))
	var turn_ := -1.0 if Geometry2D.is_polygon_clockwise(poly) else 1.0
	var put := func(p: Vector2, a: float) -> Vector3: return Vector3(x + p.x, at.x + sin(a) * p.y, at.y + cos(a) * p.y)
	var m := poly.size()
	for i in m:
		var p := poly[i]
		var q := poly[(i + 1) % m]
		var o := Vector2(q.y - p.y, p.x - q.x).normalized() * turn_
		FK.grp(st)
		for j in n:
			var a := lerpf(a0, a1, float(j) / n)
			var b := lerpf(a0, a1, float(j + 1) / n)
			var mid := (a + b) * 0.5
			var c := []
			for e: Array in [[p, a, 0.0], [p, b, 0.0], [q, b, 1.0], [q, a, 1.0]]:
				c.append([put.call(e[0], e[1]), col, Vector2(e[1] * 0.25, (e[0] as Vector2).x + (e[0] as Vector2).y)])
			FK.quad(st, c[0], c[1], c[2], c[3], Vector3(o.x, sin(mid) * o.y, cos(mid) * o.y))
	var tris := Geometry2D.triangulate_polygon(poly)
	for sg: float in [-1.0, 1.0]:
		var a := a0 if sg < 0.0 else a1
		FK.grp(st)
		for t in range(0, tris.size(), 3):
			var c := []
			for e in 3:
				c.append([put.call(poly[tris[t + e]], a), col, poly[tris[t + e]]])
			FK.tri(st, c[0], c[1], c[2], Vector3(0, cos(a), -sin(a)) * sg)


# A flat shape (triangles, in meters, on xf's own plane) standing out of a face from z0 to z1, its front edge eased by `ease`. back: it
# can be seen from behind too; left out, z0 is inside whatever it stands on.
static func _stand(st: SurfaceTool, tris: PackedVector2Array, xf: Transform3D, z0: float, z1: float, ease: float, col: Color, back := false) -> void:
	var where := {}
	var open := {}      # an edge only one triangle has: it is on the outline (what it belongs to on its left)
	var order := []
	for i in range(0, tris.size() - 2, 3):
		var q := [tris[i], tris[i + 1], tris[i + 2]]
		if (q[1] - q[0]).cross(q[2] - q[0]) < 0.0:
			q = [q[0], q[2], q[1]]
		var ks := []
		for p: Vector2 in q:
			var key := Vector2i(roundi(p.x * 1e5), roundi(p.y * 1e5))
			where[key] = p
			ks.append(key)
		order.append(ks)
		for e in 3:
			var a: Vector2i = ks[e]
			var b: Vector2i = ks[(e + 1) % 3]
			if a == b:
				continue
			var other := Vector4i(b.x, b.y, a.x, a.y)
			if open.has(other):
				open.erase(other)
			else:
				open[Vector4i(a.x, a.y, b.x, b.y)] = true
	var from := {}
	for e: Vector4i in open:
		from.get_or_add(Vector2i(e.x, e.y), []).append(Vector2i(e.z, e.w))
	var eased := {}
	for start: Vector2i in from.keys():
		while not (from[start] as Array).is_empty():
			var loop := [start]
			var at: Vector2i = from[start].pop_back()
			while at != start and not (from.get(at, []) as Array).is_empty():
				loop.append(at)
				at = from[at].pop_back()
			if loop.size() > 2:
				_edge(st, loop.map(func(key: Vector2i) -> Vector2: return where[key]), loop, eased, xf, z0, z1, ease, col)
	FK.grp(st)
	for ks: Array in order:
		var q := []
		for key: Vector2i in ks:
			var p: Vector2 = eased.get(key, where[key])
			q.append([xf * Vector3(p.x, p.y, z1), col, p])
		FK.tri(st, q[0], q[1], q[2], xf.basis.z)
	if not back:
		return
	FK.grp(st)
	for ks: Array in order:
		var q := []
		for key: Vector2i in ks:
			var p: Vector2 = where[key]
			q.append([xf * Vector3(p.x, p.y, z0), col, p])
		FK.tri(st, q[0], q[1], q[2], -xf.basis.z)


# One outline's sides and its eased edge; eased[key]: where each corner's front is.
static func _edge(st: SurfaceTool, pts: Array, keys: Array, eased: Dictionary, xf: Transform3D, z0: float, z1: float, ease: float, col: Color) -> void:
	var n := pts.size()
	var dir := []
	for i in n:
		dir.append(((pts[(i + 1) % n] as Vector2) - pts[i]).normalized())
	var first := 0
	for i in n:
		if absf((dir[i - 1] as Vector2).angle_to(dir[i])) > 0.5:
			first = i
			break
	var inner := []
	for i in n:
		var a := Vector2(dir[i - 1].y, -dir[i - 1].x)
		var b := Vector2(dir[i].y, -dir[i].x)
		inner.append((pts[i] as Vector2) - (a + b) / maxf(1.0 + a.dot(b), 0.35) * ease)
		eased[keys[i]] = inner[i]
	for part in 2:
		if part == 1 and ease <= 0.0:
			break
		FK.grp(st)
		var along := 0.0
		for s in n:
			var i := (first + s) % n
			var j := (i + 1) % n
			if s > 0 and absf((dir[i - 1] as Vector2).angle_to(dir[i])) > 0.5:
				FK.grp(st)
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[j]
			var o := Vector3(dir[i].y, -dir[i].x, 0.0)
			var far := along + p.distance_to(q)
			var c: Array
			if part == 0:
				c = [[p, z0, along, 0.0], [q, z0, far, 0.0], [q, z1 - ease, far, z1 - z0], [p, z1 - ease, along, z1 - z0]]
			else:
				c = [[p, z1 - ease, along, 0.0], [q, z1 - ease, far, 0.0], [inner[j], z1, far, ease], [inner[i], z1, along, ease]]
				o.z = 1.0
			var v := c.map(func(e: Array) -> Array: return [xf * Vector3(e[0].x, e[0].y, e[1]), col, Vector2(e[2], e[3])])
			FK.quad(st, v[0], v[1], v[2], v[3], xf.basis * o)
			along = far


static func _cut(st: SurfaceTool, poly: PackedVector2Array, xf: Transform3D, z0: float, z1: float, ease: float, col: Color, back := false) -> void:
	var out := PackedVector2Array()
	for i in Geometry2D.triangulate_polygon(poly):
		out.append(poly[i])
	_stand(st, out, xf, z0, z1, ease, col, back)


static var _words := {}

# A word's triangles in the font's own units and their box; its curves in steps of `step` (64 to a line's height).
static func _glyphs(txt: String, font: String, step: float) -> Array:
	var key := "%s %s %s" % [font, step, txt]
	if not _words.has(key):
		var tm := TextMesh.new()
		tm.text = txt
		tm.depth = 0.0
		tm.font_size = 64
		tm.curve_step = step
		tm.font = load("res://assets/fonts/" + font)
		var arr := tm.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var out := PackedVector2Array()
		for i: int in arr[Mesh.ARRAY_INDEX]:
			out.append(Vector2(v[i].x, v[i].y))
		_words[key] = [_span(out), out]
	return _words[key]


# A word's triangles in meters, its middle at 0, capitals h high; too long for `wide`, the letters get narrower first, then smaller.
static func _letters(txt: String, h: float, wide := 0.0, font := "Inter-SemiBold.otf", broad := 1.0) -> PackedVector2Array:
	var w: Array = _glyphs(txt, font, 1.6 if h > 0.4 else (3.2 if h > 0.12 else 6.0))
	var cap: Rect2 = _glyphs("H", font, 6.0)[0]
	var box: Rect2 = w[0]
	var ky := h / cap.size.y
	var kx := ky * broad
	if wide > 0.0 and box.size.x * kx > wide:
		kx = maxf(wide / box.size.x, ky * broad * 0.84)
		if box.size.x * kx > wide:
			ky *= wide / (box.size.x * kx)
			kx = wide / box.size.x
	var mid := Vector2(box.get_center().x, cap.get_center().y)
	var out := PackedVector2Array()
	for p: Vector2 in w[1]:
		out.append((p - mid) * Vector2(kx, ky))
	return out


static func _shift(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * pts


static func _span(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


# A word standing out of xf's plane from z0 to z1, its middle at `at`.
static func _raised(st: SurfaceTool, txt: String, xf: Transform3D, at: Vector2, h: float, col: Color, z0: float, z1: float, ease: float, wide := 0.0, broad := 1.0) -> void:
	_stand(st, _shift(_letters(txt, h, wide, "Inter-SemiBold.otf", broad), at), xf, z0, z1, ease, col)


# A word painted on: flat, at height z. left: `at` is where it starts, not its middle.
static func _painted(st: SurfaceTool, txt: String, xf: Transform3D, at: Vector2, z: float, h: float, col: Color, wide := 0.0, font := "Inter-SemiBold.otf", left := false) -> void:
	var pts := _letters(txt, h, wide, font)
	if left:
		pts = _shift(pts, Vector2(-_span(pts).position.x, 0.0))
	FK.grp(st)
	for i in range(0, pts.size() - 2, 3):
		var q := []
		for j in 3:
			var p := pts[i + j] + at
			q.append([xf * Vector3(p.x, p.y, z), col, p])
		FK.tri(st, q[0], q[1], q[2], xf.basis.z)


# ---------------------------------------------------------------- the foundry pot

const LEVEL := [1.3, 1.29, 1.0]      # how high the gold stands in it; empty: its floor (a step from the rim, so nobody is stuck in it)
const SLING := 1.08                  # the pins it tips on
const FRAME_X := 1.2
const FOOT_Z := 0.86
const APEX := Vector2(2.78, 0.06)    # where the legs meet: height, z

# The pouring lip: how much further out it is at angle a.
static func _lip(a: float) -> float:
	var d := wrapf(a - PI * 0.5, -PI, PI) / 0.25
	return exp(-d * d)


static func _pot(k: Dictionary, look: int) -> void:
	_pot_frame(k)
	var ir := FK.s(k, "x_iron")
	var g := FK.s(k, "x_gilt")
	var hot := FK.s(k, ["ht_molten", "ht_crust", "x_clay"][look])
	var y0: float = LEVEL[look]
	# the pot: outside up over the rim, then its lining down into the gold
	FK.turn(ir, [[0.0, 0.34, SOOT], [0.48, 0.34], [0.56, 0.4], [0.622, 0.62, SOOT.lerp(IRON, 0.4)], [0.672, 0.9, IRON], [0.702, 1.18], [0.71, 1.335], [0.735, 1.36, IRON, true], [0.76, 1.39], [0.766, 1.42], [0.75, 1.45], [0.7, 1.462]],
			64, 0.3, func(v: float, a: float) -> float: return 1.0 + 0.2 * _lip(a) * smoothstep(0.8, 0.95, v), func(v: float, a: float) -> float: return -0.035 * _lip(a) * smoothstep(0.8, 0.95, v))
	var warm := func(h: float) -> Color: return Color(0.2, 0.17, 0.15, h if look < 2 else 0.0)
	var most: float = [0.92, 0.6, 0.0][look]
	var lining := [[0.7, 1.462, warm.call(most * 0.25)], [0.655, 1.45, warm.call(most * 0.35)], [0.632, 1.4, warm.call(most * 0.6)], [0.622, y0, warm.call(most)], [0.62, y0 - 0.05]]
	if look == 2:
		lining = [[0.7, 1.462, Color(0.2, 0.17, 0.15, 0.0)], [0.655, 1.45], [0.632, 1.4, Color(0.34, 0.27, 0.22, 0.0)], [0.622, 1.3], [0.605, 1.1, Color(0.24, 0.19, 0.16, 0.0)], [0.58, y0], [0.0, y0, null, true]]
	FK.turn(hot, lining, 64, 0.6, func(v: float, a: float) -> float: return 1.0 + 0.2 * _lip(a) * (1.0 - smoothstep(0.0, 0.5 if look < 2 else 0.12, v)),
			func(v: float, a: float) -> float: return -0.035 * _lip(a) * (1.0 - smoothstep(0.0, 0.5 if look < 2 else 0.12, v)))
	if look < 2:
		FK.grp(hot)
		var c := Color(0.95, 0.6, 0.2, 1.0)
		for j in 48:
			var p := Vector2.from_angle(TAU * j / 48.0) * 0.632
			var q := Vector2.from_angle(TAU * (j + 1) / 48.0) * 0.632
			FK.tri(hot, [Vector3(0, y0, 0), c, Vector2.ZERO], [Vector3(p.x, y0, p.y), c, p], [Vector3(q.x, y0, q.y), c, q], Vector3.UP)
	else:   # a skin of gold left on its floor
		FK.turn(g, [[0.43, y0 - 0.004, al(GOLD, 0.8)], [0.425, y0 + 0.01], [0.4, y0 + 0.016], [0.0, y0 + 0.018]], 40, 0.2, func(_v: float, a: float) -> float: return 1.0 + 0.09 * sin(a * 3.0 + 0.6) + 0.06 * sin(a * 5.0 + 2.0) + 0.025 * sin(a * 11.0))
	# its two bands, riveted
	for e: Array in [[0.66, 0.632, 0.644], [1.16, 0.702, 0.707]]:
		var y: float = e[0]
		FK.turn(ir, [[float(e[1]) - 0.004, y - 0.045, SOOT.lerp(IRON, 0.6)], [float(e[1]) + 0.012, y - 0.042], [float(e[2]) + 0.014, y + 0.042], [float(e[2]) - 0.004, y + 0.045]], 64, 0.7)
		for i in 18:
			var a := TAU * (i + 0.5) / 18.0
			var o := Vector3(cos(a), 0.0, sin(a))
			W._rivet(g, o * ((float(e[1]) + e[2]) * 0.5 + 0.012) + Vector3(0, y, 0), o, 0.016)
	# the works' mark on its belly: a halo and three rays
	var round_ := func(x: float, y: float, off: float) -> Vector3:
		var r := lerpf(0.644, 0.7, (y - 0.7) / 0.44) + off
		return Vector3(sin(x / r) * r, y, cos(x / r) * r)
	var ring := []
	for i in 28:
		var a := TAU * i / 28.0
		ring.append(round_.call(cos(a) * 0.17, 0.88 + sin(a) * 0.055, 0.008))
	_loop(g, ring, 0.016, GOLD, 8)
	for i in 3:
		var x := (i - 1) * 0.1
		var tall := 0.075 if i == 1 else 0.05
		FK.sweep(g, [round_.call(x, 0.965 - 0.01 * absf(i - 1.0), 0.004), round_.call(x * 1.25, 0.965 + tall, 0.004)], [0.012, 0.007], GOLD, 6)
	# the pins, the sling, the gear box and the wheel that tips it
	for sx: float in [-1.0, 1.0]:
		var o := Vector3(sx, 0, 0)
		var b := F._aim(o)
		FK.into(ir, Transform3D(b, Vector3(sx * 0.68, SLING, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.17, -0.03, IRON], [0.17, 0.045], [0.155, 0.06], [0.1, 0.07], [0.085, 0.085, IRON, true], [0.052, 0.09], [0.052, 0.29], [0.0, 0.29, IRON, true]], 24))
		FK.into(ir, Transform3D(b, Vector3(sx * 0.832, SLING, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.05, 0.0, IRON], [0.112, 0.0], [0.12, 0.008], [0.12, 0.048], [0.112, 0.056], [0.05, 0.056]], 24))
		for i in 6:
			var a := TAU * i / 6.0
			W._rivet(g, Vector3(sx * 0.742, SLING + sin(a) * 0.135, cos(a) * 0.135), o, 0.013)
	FK.into(g, Transform3D(F._aim(Vector3.LEFT), Vector3(-0.9, SLING, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.075, 0.0, GOLD], [0.075, 0.03], [0.06, 0.045], [0.06, 0.07, GOLD, true], [0.04, 0.086], [0.0, 0.09]], 20))
	var half := FK.curve([[0.0, 2.235], [0.2, 2.222], [0.45, 2.16], [0.69, 2.02], [0.82, 1.79], [0.858, 1.5], [0.86, 1.17]], 5)
	var sling := []
	for i in range(half.size() - 1, 0, -1):
		sling.append(Vector3(-float(half[i][0]), half[i][1], 0))
	for p: Array in half:
		sling.append(Vector3(p[0], p[1], 0))
	var radii := []
	radii.resize(sling.size())
	radii.fill(Vector2(0.052, 0.024))
	FK.sweep(ir, sling, radii, IRON, 12, 0.2, Vector3.BACK)
	F.board(ir, Vector3(0, 2.25, 0), Vector3(0.2, 0.12, 0.14), IRON, 0, 0.012, 0.0)
	_loop(ir, _oval(Vector3(0, 2.385, 0), Vector3.RIGHT, Vector3.UP, 0.06, 0.075, 16), 0.017, IRON)
	_loop(ir, _oval(Vector3(0, 2.5, 0), Vector3.BACK, Vector3.UP, 0.042, 0.068, 14), 0.014, IRON)
	_loop(ir, _oval(Vector3(0, 2.61, 0), Vector3.RIGHT, Vector3.UP, 0.042, 0.068, 14), 0.014, IRON)
	var pa := FK.s(k, "x_paint")
	FK.casing(pa, Vector3(0.985, SLING - 0.02, 0), Vector3(0.17, 0.32, 0.26), 0.03, BLUE, Basis(), Vector2.ZERO, Vector2.ZERO, 2)
	for y: float in [-0.12, 0.1]:
		for z: float in [-0.09, 0.09]:
			W._rivet(g, Vector3(1.069, SLING - 0.01 + y, z), Vector3.RIGHT, 0.011)
	var hub := Vector3(1.098, SLING, 0)
	_loop(pa, _oval(hub, Vector3.BACK, Vector3.UP, 0.26, 0.26, 36), 0.017, RED, 8)
	for i in 5:
		var a := TAU * (i + 0.25) / 5.0
		var o := Vector3(0, sin(a), cos(a))
		FK.sweep(pa, [hub + o * 0.03, hub + o * 0.14, hub + o * 0.255], [0.014, 0.01, 0.012], RED, 7, 0.0, Vector3.RIGHT, false)
	FK.into(g, Transform3D(F._aim(Vector3.RIGHT), hub - Vector3(0.035, 0, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.045, 0.0, GOLD], [0.045, 0.045], [0.036, 0.055], [0.0, 0.06]], 18))
	# what it sits on: a ring of brick-lined iron with a fire in it
	FK.turn(ir, [[0.76, 0.0, SOOT], [0.76, 0.045], [0.745, 0.06], [0.722, 0.066, IRON, true], [0.7, 0.31], [0.722, 0.318, SOOT, true], [0.726, 0.33], [0.726, 0.365], [0.712, 0.385], [0.5, 0.385, SOOT, true]], 64, 0.5)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var o := Vector3(cos(a), 0, sin(a))
		var b := Basis(Vector3.UP, atan2(o.x, o.z))
		var c := o * 0.7 + Vector3(0, 0.19, 0)
		F.board(hot, c, Vector3(0.21, 0.13, 0.036), Color(0.24, 0.15, 0.11, [0.88, 0.5, 0.0][look]), 0, 0.004, 0.0, b)
		_frame(ir, 0.27, 0.19, [[0.0, -0.03], [0.0, 0.014], [0.008, 0.02], [0.026, 0.02], [0.032, 0.0]], IRON, Transform3D(b, c + o * 0.012))
		for x: float in [-0.052, 0.0, 0.052]:
			F.board(ir, c + b * Vector3(x, 0, 0.02), Vector3(0.016, 0.15, 0.014), IRON, 1, 0.004, 0.0, b)


static func _pot_frame(k: Dictionary) -> void:
	var pa := FK.s(k, "x_paint")
	var ir := FK.s(k, "x_iron")
	var g := FK.s(k, "x_gilt")
	for sx: float in [-1.0, 1.0]:
		var x := sx * FRAME_X
		for sz: float in [-1.0, 1.0]:
			_strut(pa, Vector3(x, 0.028, sz * FOOT_Z), Vector3(x, APEX.x, sz * APEX.y), Vector3.RIGHT, 0.11, 0.12, DEEP, 0.01)
			F.board(ir, Vector3(x, 0.02, sz * FOOT_Z), Vector3(0.34, 0.04, 0.27), IRON, 0, 0.006, 0.0)
			F.board(ir, Vector3(x, 0.09, sz * (FOOT_Z - 0.012)), Vector3(0.16, 0.12, 0.17), IRON, 0, 0.012, 0.0)
			for bx: float in [-0.125, 0.125]:
				for bz: float in [-0.085, 0.085]:
					F.knob(g, Vector3(x + bx, 0.04, sz * FOOT_Z + bz), Vector3.UP, 0.012, GOLD)
		F.board(pa, Vector3(x, 1.96, 0), Vector3(0.07, 0.1, 0.62), DEEP, 2, 0.008, 0.0)
		for side: float in [-1.0, 1.0]:
			var xf := Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(x, 0, 0))
			_cut(pa, PackedVector2Array([Vector2(-0.26, 2.32), Vector2(0.26, 2.32), Vector2(0.13, 2.765), Vector2(-0.13, 2.765)]), xf, 0.04, 0.069, 0.005, BLUE, true)
			for p: Vector2 in [Vector2(-0.19, 2.37), Vector2(0.19, 2.37), Vector2(-0.1, 2.7), Vector2(0.1, 2.7), Vector2(-0.145, 2.535), Vector2(0.145, 2.535)]:
				W._rivet(g, xf * Vector3(p.x, p.y, 0.069), xf.basis.z, 0.016)
	# the beam it hangs from
	F.board(pa, Vector3(0, 2.96, 0), Vector3(2.76, 0.04, 0.26), DEEP, 0, 0.006, 0.0)
	F.board(pa, Vector3(0, 2.785, 0), Vector3(2.76, 0.04, 0.26), DEEP, 0, 0.006, 0.0)
	F.board(pa, Vector3(0, 2.872, 0), Vector3(2.74, 0.15, 0.04), BLUE, 0, 0.004, 0.0)
	for sx: float in [-1.0, 1.0]:
		F.board(g, Vector3(sx * 1.382, 2.872, 0), Vector3(0.018, 0.22, 0.27), GOLD, 1, 0.005, 0.0)
		F.board(pa, Vector3(sx * 0.98, 2.872, 0), Vector3(0.03, 0.142, 0.22), DEEP, 1, 0.004, 0.0)
	for turn_: float in [0.0, PI]:
		for e: Array in [["HALO", -0.52], ["WORKS", 0.52]]:   # (either side of the block)
			_raised(g, e[0], Transform3D(Basis(Vector3.UP, turn_), Vector3(0, 2.872, 0)), Vector2(e[1], 0.0), 0.095, GOLD, 0.018, 0.03, 0.002, 0.66, 1.2)
	F.board(ir, Vector3(0, 2.725, 0), Vector3(0.22, 0.09, 0.2), IRON, 0, 0.012, 0.0)
	for sz: float in [-1.0, 1.0]:   # (the block's cheeks, bolted over the beam's flange)
		F.board(ir, Vector3(0, 2.775, sz * 0.14), Vector3(0.16, 0.13, 0.024), IRON, 1, 0.005, 0.0)
		W._rivet(g, Vector3(0, 2.775, sz * 0.152), Vector3(0, 0, sz), 0.02)


static func _pot_solids(look: int) -> Array:
	var out := [_drum(0.745, 0.0, 0.385), _drum(0.61, 0.385, LEVEL[look])]
	for i in 12:   # its wall, in staves: open on top, down to the gold
		var pts := []
		for j in 2:
			var a := TAU * (i + j) / 12.0
			var o := Vector3(cos(a), 0, sin(a))
			for e: Vector2 in [Vector2(0.55, 0.385), Vector2(0.7, 0.95), Vector2(0.725, 1.3), Vector2(0.775, 1.39), Vector2(0.775, 1.45), Vector2(0.63, 1.46), Vector2(0.6, 0.385)]:
				pts.append(o * e.x + Vector3(0, e.y, 0))
		out.append(_hull(pts))
	out.append(_hull([Vector3(-0.2, 1.43, 0.7), Vector3(0.2, 1.43, 0.7), Vector3(-0.07, 1.43, 0.91), Vector3(0.07, 1.43, 0.91), Vector3(-0.07, 1.34, 0.86), Vector3(0.07, 1.34, 0.86), Vector3(-0.1, 1.2, 0.68), Vector3(0.1, 1.2, 0.68)]))
	for sx: float in [-1.0, 1.0]:
		var x := sx * FRAME_X
		for sz: float in [-1.0, 1.0]:
			out.append(_strut_solid(Vector3(x, 0.0, sz * FOOT_Z), Vector3(x, APEX.x, sz * APEX.y), Vector3.RIGHT, 0.11, 0.12))
		out.append(_box(Vector3(x, 2.54, 0), Vector3(0.14, 0.45, 0.34)))
		out.append(_box(Vector3(x, 1.96, 0), Vector3(0.07, 0.1, 0.5)))
		out.append(_strut_solid(Vector3(sx * 0.86, 0.98, 0), Vector3(sx * 0.86, 1.6, 0), Vector3.BACK, 0.12, 0.05))
		out.append(_strut_solid(Vector3(sx * 0.86, 1.6, 0), Vector3(sx * 0.69, 2.03, 0), Vector3.BACK, 0.104, 0.05))
		out.append(_strut_solid(Vector3(sx * 0.69, 2.03, 0), Vector3(0, 2.25, 0), Vector3.BACK, 0.104, 0.06))
	out.append(_box(Vector3(0, 2.875, 0), Vector3(2.78, 0.21, 0.26)))
	out.append(_box(Vector3(0, 2.725, 0), Vector3(0.22, 0.09, 0.3)))
	out.append(_box(Vector3(0.985, SLING - 0.02, 0), Vector3(0.17, 0.32, 0.26)))
	out.append(_wheel_solid(1.098, 0.05, Vector2(SLING, 0), func(_a: float) -> float: return 0.275, 12))
	return out


# ---------------------------------------------------------------- the polishing bench

const BUFF_X := 0.53
const TOP := 0.86

static func _wheel(k: Dictionary, look: int) -> void:
	var pa := FK.s(k, "x_paint")
	var g := FK.s(k, "x_gilt")
	var wd := FK.s(k, "x_stave")
	var axle := TS.AXLE
	# two cast pedestals, a beam between them, a rail for the feet
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.7
		F.board(pa, Vector3(x, 0.045, 0), Vector3(0.48, 0.09, 0.74), DARK, 0, 0.012, 0.0)
		FK.casing(pa, Vector3(x, 0.42, 0), Vector3(0.43, 0.68, 0.68), 0.03, BLUE, Basis(), Vector2.ZERO, Vector2.ZERO, 2)
		var xf := Transform3D(Basis(), Vector3(x, 0.44, 0.34))
		_frame(g, 0.33, 0.5, [[0.0, -0.002], [0.003, 0.007], [0.009, 0.007], [0.012, -0.002]], GOLD, xf)
		F.board(pa, xf * Vector3(0, 0, 0.002), Vector3(0.29, 0.46, 0.012), DEEP, 1, 0.004, 0.0)
		if sx > 0.0:   # a door...
			F.knob(g, xf * Vector3(-0.115, 0.03, 0.008), Vector3.BACK, 0.016, GOLD)
			for y: float in [-0.17, 0.17]:
				F.hinge(pa, xf * Vector3(0.146, y, 0.009), 0.06, DARK)
		else:          # ...and the slats the dust is drawn out through
			for i in 7:
				F.board(pa, xf * Vector3(0, -0.15 + 0.05 * i, 0.014), Vector3(0.22, 0.026, 0.02), BLUE, 0, 0.004, 0.0, Basis(Vector3.RIGHT, 0.5))
	F.board(pa, Vector3(0, 0.34, -0.2), Vector3(0.98, 0.12, 0.05), DEEP, 0, 0.008, 0.0)
	FK.sweep(pa, [Vector3(-0.48, 0.16, 0.25), Vector3(0.48, 0.16, 0.25)], [0.018, 0.018], DARK, 10)
	# the top: maple in a steel frame, a gold nosing round it
	F.board(pa, Vector3(0, 0.783, 0), Vector3(1.95, 0.056, 0.85), DEEP, 0, 0.006, 0.0)
	for i in 5:
		F.board(wd, Vector3(0, 0.835, -0.348 + 0.174 * i), Vector3(1.968, 0.05, 0.172), al(Color(0.66, 0.47, 0.28).darkened(0.05 * (i * 3 % 4)), 1.0), 0, 0.002, 0.01, Basis(), 0.13 + 0.17 * i)
	_frame(g, 2.0, 0.9, [[0.05, -0.054], [0.004, -0.054], [0.0, -0.05], [0.0, -0.004], [0.004, 0.003], [0.02, 0.003], [0.024, -0.002]], GOLD, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, TOP, 0)))
	# the motor on its cradle
	F.board(pa, Vector3(0, TOP + 0.02, axle.y), Vector3(0.4, 0.045, 0.32), DARK, 0, 0.008, 0.0)
	F.board(pa, Vector3(0, TOP + 0.08, axle.y), Vector3(0.28, 0.1, 0.2), DEEP, 0, 0.012, 0.0)
	var lying := Transform3D(F._aim(Vector3.RIGHT), Vector3(-0.25, axle.x, axle.y))
	FK.into(pa, lying, func(t: SurfaceTool) -> void:
		var prof := [[0.0, 0.0, DEEP], [0.05, 0.0], [0.06, 0.006], [0.105, 0.016], [0.138, 0.04], [0.15, 0.07], [0.15, 0.092]]
		for i in 9:
			var y := 0.1 + i * 0.034
			prof.append_array([[0.15, y, BLUE, true], [0.167, y + 0.003, BLUE, true], [0.167, y + 0.017], [0.15, y + 0.02, BLUE, true]])
		prof.append_array([[0.15, 0.408, DEEP, true], [0.15, 0.43], [0.138, 0.46], [0.105, 0.484], [0.06, 0.494], [0.05, 0.5], [0.0, 0.5]])
		FK.turn(t, prof, 36))
	for y: float in [0.076, 0.41]:
		FK.into(g, lying, func(t: SurfaceTool) -> void: FK.turn(t, [[0.148, y, GOLD], [0.158, y + 0.002], [0.158, y + 0.012], [0.148, y + 0.014]], 36))
	F.board(pa, Vector3(0, axle.x + 0.182, axle.y), Vector3(0.12, 0.06, 0.1), DEEP, 0, 0.008, 0.0)
	FK.into(pa, Transform3D(Basis(), Vector3(0, axle.x + 0.212, axle.y)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.028, 0.0, RED], [0.028, 0.014], [0.022, 0.021], [0.0, 0.023]], 18))
	F.board(g, Vector3(0, axle.x, axle.y + 0.166), Vector3(0.15, 0.085, 0.014), GOLD, 0, 0.003, 0.0)
	_raised(pa, "No. 2", Transform3D(Basis(), Vector3(0, axle.x, axle.y + 0.173)), Vector2.ZERO, 0.036, DARK, -0.002, 0.002, 0.0, 0.12)
	# the wheels, what clamps them, the guard behind each and the pipe that takes the fluff away
	var sp := FK.s(k, "ht_spin" if look == 0 else "ht_rest")
	var cotton := Color(0.93, 0.89, 0.8, 1.0)
	var steel := Color(0.72, 0.73, 0.75, 0.0)
	for sx: float in [-1.0, 1.0]:
		var o := Vector3(sx, 0, 0)
		var xf := Transform3D(F._aim(o), Vector3(sx * BUFF_X, axle.x, axle.y))
		FK.into(sp, xf, func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.04, -0.024, cotton], [0.062, -0.036], [0.135, -0.046], [0.198, -0.05], [0.222, -0.045], [0.234, -0.032], [0.229, -0.016], [0.235, 0.0], [0.229, 0.016], [0.234, 0.032], [0.222, 0.045], [0.198, 0.05], [0.135, 0.046], [0.062, 0.036], [0.04, 0.024]],
					72, 0.0, func(v: float, a: float) -> float: return 1.0 - 0.022 * (0.5 + 0.5 * cos(a * 24.0)) * smoothstep(0.1, 0.4, 0.5 - absf(v - 0.5))))
		FK.into(sp, xf, func(t: SurfaceTool) -> void:
			for y: float in [-0.043, 0.031]:
				FK.turn(t, [[0.02, y, steel], [0.064, y], [0.068, y + 0.003], [0.068, y + 0.009], [0.064, y + 0.012], [0.02, y + 0.012]], 24)
			FK.turn(t, [[0.022, -0.3, steel], [0.022, -0.04]], 14)
			FK.turn(t, [[0.036, 0.042, steel], [0.036, 0.066, steel], [0.03, 0.071, steel, true], [0.018, 0.071]], 6)
			FK.turn(t, [[0.018, 0.066, steel], [0.018, 0.09], [0.02, 0.095], [0.016, 0.1], [0.018, 0.108], [0.014, 0.115], [0.016, 0.123], [0.012, 0.131], [0.013, 0.139], [0.008, 0.15], [0.0, 0.162]], 14))
		_round_axle(pa, [[-0.078, 0.205], [-0.078, 0.266], [0.078, 0.266], [0.078, 0.205], [0.071, 0.205], [0.071, 0.259], [-0.071, 0.259], [-0.071, 0.205]], sx * BUFF_X, axle, deg_to_rad(72.0), deg_to_rad(250.0), 26, BLUE)
		var x := sx * BUFF_X
		FK.sweep(pa, [Vector3(x, 1.075, -0.288), Vector3(x, 1.045, -0.325), Vector3(x, 0.99, -0.356), Vector3(x, 0.93, -0.368), Vector3(x, 0.85, -0.37)], [0.042, 0.042, 0.042, 0.042, 0.042], DEEP, 14)
		FK.into(g, Transform3D(Basis(), Vector3(x, TOP - 0.002, -0.37)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.064, 0.0, GOLD], [0.064, 0.012], [0.05, 0.02], [0.04, 0.024]], 20))
	_bench_lamp(k)
	_bench_tray(k)


static func _bench_lamp(k: Dictionary) -> void:
	var pa := FK.s(k, "x_paint")
	var g := FK.s(k, "x_gilt")
	FK.into(pa, Transform3D(Basis(), Vector3(0.9, TOP - 0.002, -0.36)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.062, 0.0, DARK], [0.062, 0.012], [0.05, 0.022], [0.018, 0.03], [0.014, 0.045], [0.0, 0.045]], 20))
	var arm := []
	for p: Array in FK.curve([[0.0, 0.03], [0.004, 0.22], [0.03, 0.41], [0.13, 0.52], [0.25, 0.545], [0.35, 0.515]], 4):   # (how far forward, how high)
		arm.append(Vector3(0.9 - 0.1 * float(p[0]) / 0.35, TOP + p[1], -0.36 + p[0]))
	var radii := []
	radii.resize(arm.size())
	radii.fill(0.009)
	FK.sweep(g, arm, radii, GOLD, 8)
	var down := Vector3(-0.35, -1.0, 0.25).normalized()
	var xf := Transform3D(F._aim(down), arm[-1] - down * 0.012)
	FK.into(pa, xf, func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.108, 0.098, al(CREAM, 0.4)], [0.106, 0.095], [0.06, 0.05], [0.03, 0.028], [0.0, 0.026]], 28)
		FK.turn(t, [[0.0, -0.008, DEEP], [0.022, -0.006], [0.03, 0.004], [0.03, 0.02], [0.038, 0.028, DEEP, true], [0.066, 0.046], [0.108, 0.09], [0.112, 0.098], [0.108, 0.098]], 28))
	FK.into(FK.s(k, "ht_lit"), Transform3D(xf.basis, xf * Vector3(0, 0.055, 0)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.026, 0.032, 0.026), Color(1.0, 0.86, 0.58, 0.95), 7, 12))


# A steel tray let into the top: two cakes of polish and a folded rag in it. Another rag over the edge.
static func _bench_tray(k: Dictionary) -> void:
	var pa := FK.s(k, "x_paint")
	var g := FK.s(k, "x_gilt")
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	var c := Vector3(-0.62, TOP, 0.325)
	F.board(pa, c + Vector3(0, 0.002, 0), Vector3(0.6, 0.012, 0.17), DARK, 0, 0.002, 0.0)
	_frame(g, 0.62, 0.19, [[0.0, -0.006], [0.0, 0.028], [0.004, 0.032], [0.01, 0.032], [0.014, 0.028], [0.014, 0.0]], GOLD, Transform3D(flat, c))
	for e: Array in [[-0.22, Color(0.55, 0.16, 0.1, 0.12), 0.05], [-0.075, Color(0.8, 0.74, 0.6, 0.12), -0.08]]:
		var b := Basis(Vector3.UP, float(e[2]))
		FK.chunk(pa, c + Vector3(e[0], 0.028, 0.0), Vector3(0.115, 0.046, 0.07), 0.008, e[1], b)
		FK.chunk(pa, c + Vector3(e[0], 0.028, 0.0) + b * Vector3(-0.022, 0, 0), Vector3(0.062, 0.049, 0.073), 0.004, al(CREAM, 0.1), b)   # (its paper band)
	var cl := FK.s(k, "x_cloth")
	for i in 3:
		var b := Basis(Vector3.UP, 0.06 * (i - 1))
		FK.chunk(cl, c + Vector3(0.15, 0.02 + 0.017 * i, 0.0), Vector3(0.2 - 0.008 * i, 0.017, 0.122 - 0.006 * i), 0.0084, Color(0.84, 0.76, 0.6, 0.35).darkened(0.06 * (i % 2)), b, 0.2 * i, 3, 0.02)
	F.cloth(k, Transform3D(Basis(), Vector3(0.12, 0, 0)), 0.27, [Vector2(0.25, 0.8665), Vector2(0.32, 0.867), Vector2(0.4, 0.8675), Vector2(0.438, 0.868), Vector2(0.4535, 0.861), Vector2(0.4555, 0.84), Vector2(0.4555, 0.8), Vector2(0.4555, 0.76), Vector2(0.4555, 0.72), Vector2(0.4555, 0.68)], 0.8, Color(0.3, 0.42, 0.55))


static func _wheel_solids() -> Array:
	var axle := TS.AXLE
	var out := [_box(Vector3(0, 0.81, 0), Vector3(2.0, 0.1, 0.9)), _box(Vector3(0, 0.34, -0.2), Vector3(0.98, 0.12, 0.05))]
	for sx: float in [-1.0, 1.0]:
		out.append(_box(Vector3(sx * 0.7, 0.38, 0), Vector3(0.44, 0.76, 0.69)))
		out.append(_wheel_solid(sx * BUFF_X, 0.15, axle, func(a: float) -> float: return 0.27 if a > 1.2 and a < 4.4 else 0.24, 14))
		out.append(_box(Vector3(sx * BUFF_X, 0.96, -0.34), Vector3(0.09, 0.2, 0.14)))
	out.append(_wheel_solid(0.0, 0.48, axle, func(_a: float) -> float: return 0.17, 12))
	out.append(_box(Vector3(0, 0.91, axle.y), Vector3(0.36, 0.12, 0.28)))
	out.append(_box(Vector3(0, axle.x + 0.18, axle.y), Vector3(0.12, 0.09, 0.1)))
	out.append(_box(Vector3(0.77, 1.335, 0.005), Vector3(0.2, 0.11, 0.2)))
	return out


# ---------------------------------------------------------------- the overhead rail

const HOOD := Vector3(0.68, 1.12, 0.64)     # a housing at each end: what goes in never comes out where you can see it
const HOOD_Y := 0.61
const TRACK := Vector2(0.965, 1.12)
const HANG := 0.42                          # the middle of a halo

static func _rail(k: Dictionary, w: float) -> void:
	var pa := FK.s(k, "x_paint")
	var g := FK.s(k, "x_gilt")
	var ir := FK.s(k, "x_iron")
	var free := w - HOOD.x * 2.0
	# the track: a box beam, two lips under it with a slot between, a gold line down each side
	F.board(pa, Vector3(0, 1.065, 0), Vector3(free + 0.04, 0.11, 0.12), BLUE, 0, 0.008, 0.0)
	for sz: float in [-1.0, 1.0]:
		F.board(pa, Vector3(0, 0.99, sz * 0.049), Vector3(free + 0.04, 0.05, 0.022), DEEP, 0, 0.004, 0.0)
		F.board(pa, Vector3(0, 0.9735, sz * 0.031), Vector3(free + 0.034, 0.012, 0.034), DEEP, 0, 0.002, 0.0)
		F.board(g, Vector3(0, 1.065, sz * 0.06), Vector3(free + 0.03, 0.026, 0.012), GOLD, 0, 0.004, 0.0)
	# its hangers, and each housing's: they end in a coupling at the piece's own top, for a rod from the ceiling to screw into
	for x: float in rail_hangers(w):
		if absf(x) > free * 0.5:
			_hanger(ir, g, Vector3(x, 0, 0), HOOD_Y + HOOD.y * 0.5)
			continue
		F.board(ir, Vector3(x, 1.052, 0), Vector3(0.06, 0.156, 0.15), IRON, 1, 0.006, 0.0)
		_hanger(ir, g, Vector3(x, 0, 0), 1.12)
	# the halos: as many as fit between the housings, a place apart
	var run := w - HOOD.x
	var n := maxi(roundi(run / 0.86), 1)
	var step := run / n
	var ride := FK.s(k, "ht_ride")
	for i in n:
		_riding(ride, -run * 0.5 + step * i, step)
	for sx: float in [-1.0, 1.0]:
		_hood(k, sx, w * 0.5)


# Where along a rail w long its hangers are: at their tops (RAIL.y) a map's rods go on up.
static func rail_hangers(w: float) -> Array:
	var free := w - HOOD.x * 2.0
	var m := maxi(ceili(free / 3.0), 1)
	var out := [-(w - HOOD.x) * 0.5, (w - HOOD.x) * 0.5]
	for i in m:
		out.append(-free * 0.5 + free * (i + 0.5) / m)
	return out


static func _hanger(ir: SurfaceTool, g: SurfaceTool, at: Vector3, from: float) -> void:
	FK.sweep(ir, [at + Vector3(0, from - 0.01, 0), at + Vector3(0, 1.25, 0)], [0.013, 0.013], IRON, 8, 0.0, Vector3.RIGHT, false)
	FK.into(g, Transform3D(Basis(), at + Vector3(0, from, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.028, 0.0, GOLD], [0.028, 0.02], [0.022, 0.026], [0.0, 0.026]], 6))
	FK.into(ir, Transform3D(Basis(), at), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 1.225, IRON], [0.024, 1.225], [0.027, 1.229], [0.027, 1.295], [0.022, 1.3], [0.0, 1.3]], 6))


# One halo at x, its trolley and its hook. Everything of it carries the distance to the next.
static func _riding(st: SurfaceTool, x: float, step: float) -> void:
	var steel := Color(0.5, 0.52, 0.55, 0.0)
	var yaw := 0.5
	var o := Vector3(sin(yaw), 0, cos(yaw))
	F.board(st, Vector3(x, 0.95, 0), Vector3(0.1, 0.03, 0.05), steel, 0, 0.004, 0.0, Basis(), step)
	F.board(st, Vector3(x, 0.99, 0), Vector3(0.07, 0.08, 0.014), steel, 0, 0.002, 0.0, Basis(), step)
	var pts := []
	for e: Vector2 in [Vector2(0, 0.94), Vector2(0, 0.84), Vector2(0.012, 0.79), Vector2(0.042, 0.745), Vector2(0.053, 0.69), Vector2(0.046, 0.635), Vector2(0.02, 0.606), Vector2(-0.014, 0.604), Vector2(-0.042, 0.63), Vector2(-0.05, 0.665)]:
		pts.append(Vector3(x, e.y, 0) + o * e.x)
	FK.sweep(st, pts, [0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.01, 0.008], steel, 6, step, Basis(Vector3.UP, PI * 0.5) * o)
	FK.into(st, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, HANG, 0)), func(t: SurfaceTool) -> void: ring(t, 0.28, 0.07, 0.056, HALO, 36, step))


# A finished halo lying round the y axis, its middle at the origin: r its outer edge, w across the metal, h high.
static func ring(st: SurfaceTool, r: float, w: float, h: float, col: Color, n := 36, seed := 0.0, rad := Callable()) -> void:
	var prof := []
	for e: Array in [[0.0, -0.5], [0.35, -0.37], [0.5, 0.0], [0.35, 0.37], [0.0, 0.5], [-0.35, 0.37], [-0.5, 0.0], [-0.35, -0.37], [0.0, -0.5]]:
		prof.append([r - w * 0.5 + w * float(e[0]), h * float(e[1]), col])
	FK.turn(st, prof, n, seed, rad)


static func _hood(k: Dictionary, sx: float, far: float) -> void:
	var pa := FK.s(k, "x_paint")
	var g := FK.s(k, "x_gilt")
	var c := Vector3(sx * (far - HOOD.x * 0.5), HOOD_Y, 0)
	var b := Basis(Vector3.UP, -sx * PI * 0.5)       # (its mouth looks along the rail)
	var hole := Vector2(0.44, 0.84)
	var hole_y := 0.125 + hole.y * 0.5 - HOOD_Y
	FK.casing(pa, c, Vector3(HOOD.z, HOOD.y, HOOD.x), 0.045, BLUE, b, hole, Vector2(0, hole_y))
	var face := Transform3D(b, c + b * Vector3(0, hole_y, HOOD.x * 0.5))
	_frame(g, hole.x + 0.07, hole.y + 0.07, [[0.0, -0.002], [0.0, 0.008], [0.004, 0.012], [0.03, 0.012], [0.036, 0.006], [0.036, -0.03]], GOLD, face)
	for e: Array in [[-1.0, -0.012, 0.235], [1.0, -0.019, 0.225]]:   # two brushes across it
		F.board(FK.s(k, "x_bristle"), face * Vector3(float(e[0]) * (hole.x * 0.5 - float(e[2]) * 0.5 + 0.006), 0, e[1]), Vector3(e[2], hole.y + 0.01, 0.006), Color(0.2, 0.17, 0.15, 0.0), 0, 0.001, 0.0, b)
	for i in 5:       # slats low on its two sides
		for sz: float in [-1.0, 1.0]:
			F.board(pa, c + Vector3(0, -0.3 + 0.07 * i, sz * (HOOD.z * 0.5 + 0.002)), Vector3(0.36, 0.034, 0.02), DEEP, 0, 0.004, 0.0, Basis(Vector3.RIGHT, sz * 0.45))
	for sz: float in [-1.0, 1.0]:   # the works' mark over them
		_loop(g, _oval(c + Vector3(0, 0.3, sz * (HOOD.z * 0.5 + 0.004)), Vector3.RIGHT, Vector3.UP, 0.13, 0.045, 24), 0.011, GOLD, 6)


static func _rail_solids(w: float) -> Array:
	var out := [_box(Vector3(0, (TRACK.x + TRACK.y) * 0.5, 0), Vector3(w - HOOD.x * 2.0, TRACK.y - TRACK.x, 0.12))]
	for sx: float in [-1.0, 1.0]:
		out.append(_box(Vector3(sx * (w - HOOD.x) * 0.5, HOOD_Y, 0), HOOD))
	return out


# ---------------------------------------------------------------- the signs

static func _sign_solids(look: int) -> Array:
	var s: Vector3 = SIGNS[look]
	if look > 0:
		return [_box(Vector3(0, s.y * 0.5, s.z * 0.5), s)]
	var out := [_box(Vector3(0, 0.53, 0.05), Vector3(5.5, 1.06, 0.1)), _box(Vector3(0, 0.46, 0.0275), Vector3(6.0, 0.8, 0.055)), _box(Vector3(0, 1.23, 0.06), Vector3(1.18, 0.34, 0.12)), _box(Vector3(0, 1.43, 0.027), Vector3(0.56, 0.1, 0.054))]
	for e: Vector2 in [Vector2(1.65, 1.131), Vector2(1.31, 1.203), Vector2(0.97, 1.275)]:   # (its feathers)
		out.append(_box(Vector3(0, (1.05 + e.y) * 0.5, 0.035), Vector3(e.x * 2.0, e.y - 1.05, 0.07)))
	return out


# An enameled plate w x h, its middle at xf's origin, its back at z 0, its face at z; a gold rim standing 1 cm over it, a screw in each corner.
static func _plate(k: Dictionary, xf: Transform3D, w: float, h: float, z: float, col: Color, screws := true) -> void:
	F.board(FK.s(k, "x_enamel"), xf * Vector3(0, 0, z * 0.5), Vector3(w - 0.012, h - 0.012, z), col, 0, 0.003, 0.0, xf.basis)
	_frame(FK.s(k, "x_gilt"), w, h, [[0.012, 0.003], [0.002, 0.003], [0.0, 0.005], [0.0, z + 0.005], [0.005, z + 0.01], [0.018, z + 0.01], [0.026, z + 0.006, 0.12, true], [0.03, z - 0.002]], GOLD, xf)
	if screws:
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				F.screw(FK.s(k, "x_gilt"), xf * Vector3(sx * (w * 0.5 - 0.055), sy * (h * 0.5 - 0.055), z), xf.basis.z, 0.013, GOLD, sx * 0.7 + sy)


# A round boss for a department's mark, its face at the returned height.
static func _boss(k: Dictionary, xf: Transform3D, at: Vector2, r: float, z: float, col: Color) -> float:
	var t0 := Transform3D(xf.basis * Basis(Vector3.RIGHT, PI * 0.5), xf * Vector3(at.x, at.y, z))
	FK.into(FK.s(k, "x_gilt"), t0, func(t: SurfaceTool) -> void: FK.turn(t, [[r, -0.002, GOLD], [r, 0.007], [r - 0.004, 0.011], [r - 0.012, 0.011], [r - 0.017, 0.006], [r - 0.017, -0.002]], 40))
	FK.into(FK.s(k, "x_enamel"), t0, func(t: SurfaceTool) -> void: FK.disc(t, r - 0.014, 0.004, col, 40))
	return z + 0.004


static func _sign(k: Dictionary, look: int) -> void:
	var s: Vector3 = SIGNS[look]
	var xf := Transform3D(Basis(), Vector3(0, s.y * 0.5, 0))
	match look:
		0: _grand(k)
		1: _fall_count(k, xf, s)
		6: _rejects(k, s)
		9: _hands_clear(k, xf, s)
		10: _belt_rules(k, xf, s)
		11: _way_out(k, xf, s)
		_:
			var words: Array = {2: ["FOUNDRY", "mind the glow"], 3: ["POLISHING", "shine responsibly"], 4: ["QUALITY CONTROL", "close enough isn't"], 5: ["PACKING & SHIPPING", "this side up"],
				7: ["STORES", "sign for it"], 8: ["LOCKERS", "hang up your wings"]}[look]
			var z := 0.034
			_plate(k, xf, s.x, s.y, z, NIGHT)
			var at := Vector2(-s.x * 0.5 + 0.27, 0.0)
			var top := _boss(k, xf, at, 0.165, z, al(BLUE, 0.4))
			_mark(k, look, xf * Transform3D(Basis(), Vector3(at.x, at.y, top)))
			var x := (-s.x * 0.5 + 0.48 + s.x * 0.5 - 0.1) * 0.5
			var wide := s.x - 0.62
			var la := FK.s(k, "x_lacquer")
			_raised(la, words[0], xf, Vector2(x, 0.075), 0.17, CREAM, z - 0.002, z + 0.012, 0.0025, wide, 1.06)
			_painted(la, words[1], xf, Vector2(x, -0.115), z + 0.0012, 0.092, PALE_GOLD, wide)


static func _smooth(pts: Array, n: int, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := pts.size()
	for i in m:
		for j in n:
			out.append((pts[i] as Vector2).cubic_interpolate(pts[(i + 1) % m], pts[i - 1], pts[(i + 2) % m], float(j) / n) * by)
	return out


# A department's mark, gold on its boss (about 12 cm either way from xf's origin).
static func _mark(k: Dictionary, look: int, xf: Transform3D) -> void:
	var g := FK.s(k, "x_gilt")
	var t := 0.012
	match look:
		2:   # a flame, a smaller one in it
			_cut(g, _smooth([Vector2(0.02, 1.0), Vector2(0.16, 0.62), Vector2(0.4, 0.34), Vector2(0.5, -0.12), Vector2(0.36, -0.52), Vector2(0.0, -0.7), Vector2(-0.36, -0.52), Vector2(-0.5, -0.1), Vector2(-0.38, 0.28), Vector2(-0.2, 0.18), Vector2(-0.14, 0.6)], 5, 0.115), xf, -0.001, t, 0.003, GOLD)
			_cut(FK.s(k, "x_lacquer"), _smooth([Vector2(0.03, 0.22), Vector2(0.2, -0.12), Vector2(0.2, -0.42), Vector2(0.0, -0.56), Vector2(-0.2, -0.42), Vector2(-0.16, -0.1)], 5, 0.115), xf, t - 0.001, t + 0.003, 0.001, CREAM)
		3:   # a gleam, two small ones by it
			for e: Array in [[Vector2(-0.018, -0.012), 0.115], [Vector2(0.075, 0.07), 0.045], [Vector2(0.07, -0.085), 0.03]]:
				var p := PackedVector2Array()
				for i in 8:
					p.append((e[0] as Vector2) + Vector2.from_angle(TAU * i / 8.0) * float(e[1]) * (1.0 if i % 2 == 0 else 0.27))
				_cut(g, p, xf, -0.001, t, 0.002, GOLD)
		4:   # a tick
			_cut(g, PackedVector2Array([Vector2(-0.108, 0.0), Vector2(-0.076, 0.034), Vector2(-0.032, -0.012), Vector2(0.078, 0.092), Vector2(0.108, 0.058), Vector2(-0.032, -0.08)]), xf, -0.001, t, 0.003, GOLD)
		5:   # two arrows up, a line under them
			for x: float in [-0.05, 0.05]:
				_cut(g, PackedVector2Array([Vector2(x - 0.013, -0.045), Vector2(x + 0.013, -0.045), Vector2(x + 0.013, 0.03), Vector2(x + 0.04, 0.03), Vector2(x, 0.092), Vector2(x - 0.04, 0.03), Vector2(x - 0.013, 0.03)]), xf, -0.001, t, 0.0025, GOLD)
			F.board(g, xf * Vector3(0, -0.075, t * 0.5), Vector3(0.18, 0.02, t), GOLD, 0, 0.003, 0.0, xf.basis)
		6:   # a halo with a piece out of it
			for e: Array in [[2.05, 7.15, Vector2.ZERO], [1.15, 1.75, Vector2(0.012, 0.024)]]:
				var pts := []
				var radii := []
				for i in 21:
					var a := lerpf(e[0], e[1], i / 20.0)
					pts.append(xf * Vector3(cos(a) * 0.088 + (e[2] as Vector2).x, sin(a) * 0.088 + (e[2] as Vector2).y, 0.004))
					radii.append(0.0145)
				FK.sweep(g, pts, radii, GOLD, 8)
		7:   # a key
			_loop(g, _oval(xf * Vector3(-0.062, 0, 0.004), xf.basis.x, xf.basis.y, 0.036, 0.036, 20), 0.012, GOLD, 8)
			F.board(g, xf * Vector3(0.036, 0, 0.004), Vector3(0.14, 0.02, 0.016), GOLD, 0, 0.004, 0.0, xf.basis)
			for e: Vector2 in [Vector2(0.095, 0.045), Vector2(0.062, 0.035)]:
				F.board(g, xf * Vector3(e.x, -e.y * 0.5 - 0.005, 0.004), Vector3(0.018, e.y, 0.014), GOLD, 1, 0.003, 0.0, xf.basis)
		8:   # a hanger
			_loop(g, [Vector2(0, 0.024), Vector2(-0.05, -0.012), Vector2(-0.104, -0.05), Vector2(-0.108, -0.063), Vector2(-0.098, -0.07), Vector2(0, -0.07), Vector2(0.098, -0.07), Vector2(0.108, -0.063), Vector2(0.104, -0.05), Vector2(0.05, -0.012)].map(func(p: Vector2) -> Vector3: return xf * Vector3(p.x, p.y, 0.004)), 0.0095, GOLD, 8)
			var hook := [xf * Vector3(0, 0.022, 0.004), xf * Vector3(0, 0.044, 0.004)]
			for i in 9:
				var a := lerpf(-1.3, 3.2, i / 8.0)
				hook.append(xf * Vector3(cos(a) * 0.022, 0.074 + sin(a) * 0.022, 0.004))
			FK.sweep(g, hook, hook.map(func(_p: Vector3) -> float: return 0.0085), GOLD, 8)


# The big one over the way in: gilded letters, a halo over them that glows, rays behind it and two wings of three feathers.
static func _grand(k: Dictionary) -> void:
	var en := FK.s(k, "x_enamel")
	var g := FK.s(k, "x_gilt")
	var la := FK.s(k, "x_lacquer")
	for sx: float in [-1.0, 1.0]:   # the ends step down
		_plate(k, Transform3D(Basis(), Vector3(sx * 2.7, 0.46, 0)), 0.6, 0.8, 0.045, al(BLUE, 0.4), false)
		for y: float in [-0.24, 0.0, 0.24]:
			F.screw(g, Vector3(sx * 2.88, 0.46 + y, 0.045), Vector3.BACK, 0.028, GOLD, y * 9.0 + sx)
	var xf := Transform3D(Basis(), Vector3(0, 0.53, 0))
	F.board(en, Vector3(0, 0.53, 0.03775), Vector3(5.47, 1.03, 0.0645), NIGHT, 0, 0.004, 0.0)
	_frame(g, 5.5, 1.06, [[0.02, 0.004], [0.004, 0.004], [0.0, 0.008], [0.0, 0.085], [0.008, 0.095], [0.03, 0.095], [0.042, 0.084, 0.12, true], [0.05, 0.08, 0.5], [0.062, 0.086, 0.12, true], [0.07, 0.08], [0.076, 0.068]], GOLD, xf)
	_raised(g, "HALO WORKS", xf, Vector2(0, 0.115), 0.5, GOLD, 0.066, 0.118, 0.014, 5.0, 1.12)
	_painted(la, "every head deserves one", xf, Vector2(0, -0.325), 0.0712, 0.125, PALE_GOLD, 3.2)
	for sx: float in [-1.0, 1.0]:   # a line either side of it, a boss at its inner end
		F.board(g, xf * Vector3(sx * 1.78, -0.325, 0.073), Vector3(1.1, 0.018, 0.012), GOLD, 0, 0.004, 0.0)
		FK.into(g, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), xf * Vector3(sx * 1.2, -0.325, 0.068)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.03, 0.0, GOLD], [0.028, 0.012], [0.015, 0.02], [0.0, 0.022]], 18))
	# the crest: a dark half round with the rays on it
	var half := PackedVector2Array()
	for i in 25:
		half.append(Vector2.from_angle(PI * i / 24.0) * 0.36)
	half.append_array([Vector2(-0.36, -0.03), Vector2(0.36, -0.03)])
	var crest := Transform3D(Basis(), Vector3(0, 1.062, 0))
	_cut(en, half, crest, 0.001, 0.04, 0.004, NIGHT, true)
	for i in 11:
		var a := PI * (0.06 + 0.88 * i / 10.0)
		var d := Vector2.from_angle(a)
		var o := d.orthogonal()
		var long := 0.42 if i % 2 == 1 else 0.375
		_cut(g, PackedVector2Array([d * 0.12 - o * 0.008, d * 0.12 + o * 0.008, d * long + o * 0.026, d * (long + 0.012), d * long - o * 0.026]), crest, 0.006, 0.054, 0.005, GOLD, true)
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var long: float = [1.62, 1.28, 0.94][i]
			var y := 1.1 + 0.072 * i
			var p := PackedVector2Array([Vector2(0.3, y - 0.031), Vector2(long - 0.06, y - 0.031)])
			for j in 7:
				p.append(Vector2(long - 0.06, y) + Vector2(0.09, 0.031) * Vector2.from_angle(lerpf(-1.2, 1.2, j / 6.0)))
			p.append_array([Vector2(long - 0.06, y + 0.031), Vector2(0.3, y + 0.031)])
			if sx < 0.0:
				for j in p.size():
					p[j].x = -p[j].x
			_cut(g, p, Transform3D(), 0.003, 0.075 - 0.008 * i, 0.007, GOLD, true)
	# the halo: seen a little from below, round the crest
	var lit := FK.s(k, "ht_lit")
	var pts := []
	for i in 56:
		var a := TAU * i / 56.0
		pts.append(Vector3(cos(a) * 0.56, 1.235 + sin(a) * 0.13, 0.085 - 0.022 * sin(a)))
	_loop(lit, pts, 0.033, Color(1.0, 0.78, 0.35, 0.95), 14)


# How long since the last one. The number is on two flaps, as on a station clock.
static func _fall_count(k: Dictionary, xf: Transform3D, s: Vector3) -> void:
	var z := 0.04
	_plate(k, xf, s.x, s.y, z, NIGHT)
	var la := FK.s(k, "x_lacquer")
	var pa := FK.s(k, "x_paint")
	var g := FK.s(k, "x_gilt")
	for e: Array in [["DAYS", 0.41], ["WITHOUT", 0.145], ["A FALL:", -0.12]]:
		_raised(la, e[0], xf, Vector2(-0.46, e[1]), 0.185, CREAM, z - 0.002, z + 0.012, 0.0025, 1.18, 1.04)
	_painted(la, "and counting", xf, Vector2(-0.46, -0.395), z + 0.0012, 0.11, PALE_GOLD, 1.18)
	var c := Vector2(0.67, 0.0)
	F.board(pa, xf * Vector3(c.x, c.y, z + 0.004), Vector3(0.84, 1.04, 0.012), DARK, 1, 0.004, 0.0)
	_frame(g, 0.86, 1.06, [[0.0, z - 0.002], [0.0, z + 0.016], [0.006, z + 0.022], [0.02, z + 0.022], [0.026, z + 0.016], [0.026, z + 0.008]], GOLD, xf * Transform3D(Basis(), Vector3(c.x, c.y, 0)))
	for sy: float in [-1.0, 1.0]:
		F.board(FK.s(k, "x_enamel"), xf * Vector3(c.x, sy * 0.238, z + 0.015), Vector3(0.7, 0.456, 0.014), al(CREAM, 0.4), 0, 0.004, 0.0)
	_painted(la, "0", xf, c, z + 0.0232, 0.7, INK, 0.58)
	F.board(pa, xf * Vector3(c.x, 0, z + 0.017), Vector3(0.71, 0.014, 0.017), DARK, 0, 0.002, 0.0)
	for sx: float in [-1.0, 1.0]:
		F.board(g, xf * Vector3(c.x + sx * 0.362, 0, z + 0.017), Vector3(0.036, 0.11, 0.022), GOLD, 1, 0.005, 0.0)


# It hangs a little crooked, a screw is gone and a letter has slipped. Nobody's perfect.
static func _rejects(k: Dictionary, s: Vector3) -> void:
	var z := 0.034
	var xf := Transform3D(Basis(Vector3.BACK, deg_to_rad(-1.9)), Vector3(0, s.y * 0.5, 0))
	var w := 2.36
	var h := 0.415
	_plate(k, xf, w, h, z, al(CREAM, 0.4), false)
	for p: Vector2 in [Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2(-1.0, -1.0)]:
		F.screw(FK.s(k, "x_gilt"), xf * Vector3(p.x * (w * 0.5 - 0.055), p.y * (h * 0.5 - 0.055), z), xf.basis.z, 0.013, GOLD, p.x + p.y * 2.0)
	var la := FK.s(k, "x_lacquer")
	FK.into(la, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(w * 0.5 - 0.055, -h * 0.5 + 0.055, z)), func(t: SurfaceTool) -> void: FK.disc(t, 0.009, 0.0008, Color(0.07, 0.06, 0.06, 1.0), 14))
	var at := Vector2(-w * 0.5 + 0.24, 0.0)
	var top := _boss(k, xf, at, 0.145, z, al(BLUE, 0.4))
	_mark(k, 6, xf * Transform3D(Basis(), Vector3(at.x, at.y, top)))
	var x := 0.17
	var parts := ["REJ", "E", "CTS"]
	var set_ := parts.map(func(p: String) -> PackedVector2Array: return _letters(p, 0.145, 0.0, "Inter-SemiBold.otf", 1.12))
	var gap := 0.022
	var total := gap * 2.0
	for p: PackedVector2Array in set_:
		total += _span(p).size.x
	var from := x - total * 0.5
	for i in 3:
		var box := _span(set_[i])
		var mid := Vector2(from + box.size.x * 0.5, 0.06)
		var turned := Transform2D(0.0 if i != 1 else -0.17, mid + (Vector2.ZERO if i != 1 else Vector2(0.003, -0.016)))
		_stand(la, turned * set_[i], xf, z - 0.002, z + 0.012, 0.0025, INK)
		from += box.size.x + gap
	_painted(la, "nobody's perfect", xf, Vector2(x, -0.105), z + 0.0012, 0.08, Color(0.5, 0.3, 0.07, 1.0), 1.7)


static func _hands_clear(k: Dictionary, xf: Transform3D, s: Vector3) -> void:
	var z := 0.02
	_plate(k, xf, s.x, s.y, z, al(CREAM, 0.4))
	var en := FK.s(k, "x_enamel")
	var la := FK.s(k, "x_lacquer")
	F.board(en, xf * Vector3(0, 0.245, z + 0.002), Vector3(0.96, 0.25, 0.008), al(RED, 0.4), 0, 0.003, 0.0)
	_painted(la, "HANDS CLEAR", xf, Vector2(0, 0.245), z + 0.0072, 0.125, CREAM, 0.84)
	_painted(la, "OF THE", xf, Vector2(0.245, -0.045), z + 0.0012, 0.105, INK, 0.52)
	_painted(la, "PRESS", xf, Vector2(0.245, -0.235), z + 0.0012, 0.16, Color(0.66, 0.13, 0.09, 1.0), 0.54)
	# a hand, and what is on its way down
	var at := Vector2(-0.3, -0.12)
	_cut(la, PackedVector2Array([Vector2(-0.17, 0.2), Vector2(0.17, 0.2), Vector2(0.17, 0.135), Vector2(-0.17, 0.135)]), xf * Transform3D(Basis(), Vector3(at.x, at.y, 0)), z - 0.001, z + 0.005, 0.0015, Color(0.66, 0.13, 0.09, 1.0))
	for x: float in [-0.1, 0.1]:
		_cut(la, PackedVector2Array([Vector2(x - 0.032, 0.118), Vector2(x + 0.032, 0.118), Vector2(x, 0.078)]), xf * Transform3D(Basis(), Vector3(at.x, at.y, 0)), z - 0.001, z + 0.005, 0.0015, Color(0.66, 0.13, 0.09, 1.0))
	var hand := PackedVector2Array()
	for p: Vector2 in F.P.round_rect(0.15, 0.13, 0.04, 5):
		hand.append(p + Vector2(0, -0.135))
	for e: Array in [[Vector2(-0.056, -0.11), Vector2(-0.082, 0.0), 0.0165], [Vector2(-0.021, -0.1), Vector2(-0.027, 0.042), 0.0175], [Vector2(0.017, -0.1), Vector2(0.024, 0.036), 0.0175], [Vector2(0.054, -0.11), Vector2(0.076, -0.005), 0.0165], [Vector2(0.045, -0.165), Vector2(0.125, -0.085), 0.018]]:
		var d: Vector2 = ((e[1] as Vector2) - e[0]).normalized()
		var finger := PackedVector2Array()
		for i in 9:
			finger.append((e[1] as Vector2) + d.rotated(lerpf(-PI * 0.5, PI * 0.5, i / 8.0)) * float(e[2]))
		for i in 5:
			finger.append((e[0] as Vector2) + d.rotated(lerpf(PI * 0.5, PI * 1.5, i / 4.0)) * float(e[2]))
		for part: PackedVector2Array in Geometry2D.merge_polygons(hand, finger):
			if not Geometry2D.is_polygon_clockwise(part) and part.size() > 20:
				hand = part
	_cut(la, hand, xf * Transform3D(Basis(), Vector3(at.x, at.y - 0.015, 0)), z - 0.001, z + 0.005, 0.0015, INK)


static func _belt_rules(k: Dictionary, xf: Transform3D, s: Vector3) -> void:
	var z := 0.02
	_plate(k, xf, s.x, s.y, z, al(CREAM, 0.4))
	var la := FK.s(k, "x_lacquer")
	F.board(FK.s(k, "x_enamel"), xf * Vector3(0, 0.485, z + 0.002), Vector3(0.78, 0.2, 0.008), NIGHT, 0, 0.003, 0.0)
	_painted(la, "BELT RULES", xf, Vector2(0, 0.485), z + 0.0072, 0.102, CREAM, 0.7)
	var y := 0.3
	var i := 0
	for rule: Array in [["Wings in."], ["No sitting", "on the goods."], ["Goods ride free.", "You don't."], ["If it blinks,", "tell someone."]]:
		i += 1
		_painted(la, "%d." % i, xf, Vector2(-0.415, y), z + 0.0012, 0.07, Color(0.7, 0.45, 0.1, 1.0), 0.1, "Inter-SemiBold.otf", true)
		for line: String in rule:
			_painted(la, line, xf, Vector2(-0.305, y), z + 0.0012, 0.07, INK, 0.72, "Inter-SemiBold.otf", true)
			y -= 0.112
		y -= 0.034


static func _way_out(k: Dictionary, xf: Transform3D, s: Vector3) -> void:
	var z := 0.026
	_plate(k, xf, s.x, s.y, z, al(CREAM, 0.4))
	var la := FK.s(k, "x_lacquer")
	_raised(la, "WAY OUT", xf, Vector2(0.16, 0), 0.19, INK, z - 0.002, z + 0.012, 0.0025, 1.04, 1.04)
	# a door standing open, and the light in it
	var arch := func(w: float, y0: float, y1: float) -> PackedVector2Array:
		var p := PackedVector2Array([Vector2(-w, y0), Vector2(w, y0)])
		for i in 13:
			p.append(Vector2(0, y1 - w) + Vector2.from_angle(PI * i / 12.0) * w)
		return p
	var at := xf * Transform3D(Basis(), Vector3(-0.565, 0, 0))
	_cut(la, arch.call(0.092, -0.125, 0.125), at, z - 0.001, z + 0.006, 0.0015, INK)
	_cut(FK.s(k, "x_gilt"), arch.call(0.068, -0.112, 0.102), at, z + 0.004, z + 0.009, 0.0015, GOLD)
	_cut(la, PackedVector2Array([Vector2(-0.0655, -0.112), Vector2(0.0, -0.13), Vector2(0.0, 0.09), Vector2(-0.034, 0.091), Vector2(-0.055, 0.066), Vector2(-0.0655, 0.034)]), at, z + 0.007, z + 0.014, 0.0015, INK)
