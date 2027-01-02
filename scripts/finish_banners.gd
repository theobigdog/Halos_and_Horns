# Banners, flags and arms at close-up quality (Ted, Dec 23: "the same level of finish" as the new halos and horns): the dungeon's
# banners and its shields with swords. refined_dungeon.gd and refined_stonework.gd (pillar_decorated) send their pieces here.
#
# Built on fine_kit.gd. Five substances of its own in fine_shaders.gd (modes 65-69):
#   x_damask   heavy cloth with its pattern in the weave     UV metres across and down; alpha how strongly the pattern shows
#   x_galloon  gold lace, woven in a strip                   UV x metres along, y -1..1 across
#   x_stitch   embroidery in satin stitch                    UV metres along the thread and across it; alpha how much metal thread
#   x_bullion  twisted cord, fringe, tassels                 UV x once round, y metres along; alpha the cord's thickness, m x 10
#   x_boards   a shield's boards                             UV metres across and up; alpha 1 painted, 0.5 bare, under 0.3 a rubbed edge
#
# The devices are ours: for the blue cloths a star between two feathered wings, for the red a pitchfork between two bat's wings.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const TS = preload("res://scripts/tool_shapes.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")

const BLUE := Color(0.2, 0.4, 0.76, 0.9)
const RED := Color(0.7, 0.115, 0.105, 0.9)
const WHITE := Color(0.88, 0.85, 0.77, 0.8)
const GOLD := Color(0.9, 0.68, 0.26, 1.0)
const CREAM := Color(0.95, 0.91, 0.8, 0.15)
const MAROON := Color(0.24, 0.035, 0.05, 0.1)
const NAVY := Color(0.07, 0.11, 0.3, 0.1)
const OAK := Color(0.4, 0.26, 0.15)
const IRON := Color(0.32, 0.33, 0.35, 0.45)
const IRON_W := Color(0.4, 0.41, 0.43, 0.3)
const GILT := Color(0.9, 0.68, 0.27, 0.0)
const SOFT := ["x_bullion", "x_stitch", "x_galloon"]   # (nothing stands on these: the cloth under them is what is solid)
const Give = preload("res://scripts/cloth_give.gd")
const HUNG := ["x_damask", "x_galloon", "x_bullion", "x_stitch"]   # what a hanging banner is sewn of: not solid at all (Ted, Jan 1: "more like fabric"), bucket "...:hung"
const ROD_Y := 2.34      # (every hanging banner's rod, and where its cloth starts and ends)
const CLOTH_TOP := 2.285
const CLOTH_FOOT := 0.1

static var _arm: GDScript
static var _coarse := 1.0   # (over 1: fewer triangles in what is sewn on, for the flags, which carry it on both sides)


static func _armoury() -> GDScript:
	if _arm == null:
		_arm = load("res://scripts/armoury.gd")
	return _arm


# One piece of the dungeon set, put under root: one mesh a bucket, named after it.
static func piece(root: Node3D, id: String) -> void:
	var made: Array = RM._cached("fb_" + id, func() -> Array:
		var k := {}
		_compose(k, id.get_slice("/", 1))
		var out := []
		for b: String in k:
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				out.append([b, mesh])
		return out)
	var banner_here := "/banner_" in id
	if banner_here:
		root.set_meta("solid", _hard(id))
	for e: Array in made:
		var b: String = e[0]
		var mi := RM._put(root, e[1], mat(b), not banner_here and not b in SOFT)
		mi.name = "m_" + b.replace(":", "_")
		if FK.owns(b):
			FK.dress(mi, b)


static func mat(b: String) -> Material:
	if b.ends_with(":hung"):
		return Give.give(mat(b.get_slice(":", 0)), CLOTH_TOP, CLOTH_FOOT)
	return FK.material(b) if FK.owns(b) else _armoury()._mat(b)


# What is hard of a hanging banner, as plain shapes: its rod, and the shield one carries. (Triangles, for models.gd _collect.)
static func _hard(id: String) -> PackedVector3Array:
	var w := 2.6 if "triple" in id else 0.62 if "thin" in id else 1.12 if "shield" in id else 1.02
	var out := _prism([Vector2(-w * 0.5, ROD_Y - 0.02), Vector2(-w * 0.5, ROD_Y + 0.02), Vector2(w * 0.5, ROD_Y + 0.02), Vector2(w * 0.5, ROD_Y - 0.02)], 0.01, 0.05)
	if "shield" in id:
		out.append_array(_prism([Vector2(0, 0.9), Vector2(-0.24, 1.17), Vector2(-0.36, 1.5), Vector2(-0.36, 1.77), Vector2(0.36, 1.77), Vector2(0.36, 1.5), Vector2(0.24, 1.17)], 0.06, 0.19))
	return out


static func _prism(outline: Array, z0: float, z1: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := outline.size()
	for i in n:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		out.append_array([Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)])
		if i > 0 and i < n - 1:
			for z: float in [z0, z1]:
				out.append_array([Vector3(outline[0].x, outline[0].y, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z)])
	return out


static func _compose(k: Dictionary, name: String) -> void:
	if name.begins_with("banner_"):
		var colour := name.get_slice("_", name.get_slice_count("_") - 1)
		if "triple" in name:
			rod(k, Vector3(0, 2.34, 0.03), 2.6, [-1.15, -0.45, 0.45, 1.15])
			for x: float in [-0.9, 0.0, 0.9]:
				var side := x != 0.0
				banner(k, Transform3D(Basis(), Vector3(x, 0.5 if side else 0.0, 0)), 0.7 if side else 0.9, 1.9 if side else 2.4, colour, "", false)
		elif "thin" in name:
			banner(k, Transform3D.IDENTITY, 0.6, 2.4, colour)
		elif "shield" in name:
			banner(k, Transform3D.IDENTITY, 1.1, 2.4, colour, "bare")
			for sx: float in [-1.0, 1.0]:
				sword(k, Transform3D(Basis(Vector3.BACK, -0.75 * sx), Vector3(0.5 * sx, 1.77, 0.105 + 0.012 * sx)), 1.5)
			shield(k, Transform3D(Basis(), Vector3(0, 1.35, 0.12)), 0.72, 0.9)
		else:
			banner(k, Transform3D.IDENTITY, 1.0, 2.4, colour, name.get_slice("_", 1).trim_prefix("pattern") if "pattern" in name else "")
		for b: String in HUNG:   # (all there is of these by now is cloth, cords and fringes: what is hard has other stuffs)
			if k.has(b):
				k[b + ":hung"] = k[b]
				k.erase(b)
		return
	var gold := name.ends_with("_gold")
	var broken := name.ends_with("_broken")
	if broken:
		sword(k, Transform3D(Basis(Vector3.BACK, 0.3), Vector3(-0.2, 1.25, 0.04)), 1.55, gold, true)
	else:
		for sx: float in [-1.0, 1.0]:
			sword(k, Transform3D(Basis(Vector3.BACK, -0.9 * sx), Vector3(0.575 * sx, 0.96, 0.04 + 0.012 * sx)), 1.62, gold)
	shield(k, Transform3D(Basis().scaled(Vector3.ONE * 1.03), Vector3(0, 0.62, 0.08)), 0.9, 1.15, gold, broken)


# ---------------------------------------------------------------- the kit

static func _h(i: float, s := 0.0) -> float:   # (a number 0..1 of its own for each i)
	return fposmod(sin(i * 12.9898 + s * 78.233 + 0.7) * 43758.547, 1.0)


# A sheet (rows x cols, at.call(i, j) -> [place, colour, uv]) turned to face `out` (a Vector3, or out.call(place)).
static func _sheet(st: SurfaceTool, rows: int, cols: int, at: Callable, out, seed := 0.1) -> void:
	var i := rows / 2 if rows > 1 else 0
	var j := cols / 2 if cols > 1 else 0
	var a: Vector3 = at.call(i, j)[0]
	var b: Vector3 = at.call(i + 1, j)[0]
	var c: Vector3 = at.call(i + 1, j + 1)[0]
	var o: Vector3 = out.call((a + c) * 0.5) if out is Callable else out
	FK.sheet(st, rows, cols, at, (b - a).cross(c - a).dot(o) > 0.0, seed)


# A twisted cord r thick through pts (closed: joined up on itself). UV y in metres.
static func cord(st: SurfaceTool, pts: Array, r: float, col: Color, closed := false, n := 5, seed := 0.1) -> void:
	var m := pts.size()
	if closed:
		pts = pts.duplicate()
		pts.append(pts[0])
		m += 1
	var c := Color(col.r, col.g, col.b, r * 20.0)
	var along := 0.0
	var sd := Vector3.RIGHT
	var rings := []
	for i in m:
		var prev: Vector3 = pts[i - 1] if i > 0 else (pts[m - 2] if closed else pts[0])
		var next: Vector3 = pts[i + 1] if i < m - 1 else (pts[1] if closed else pts[m - 1])
		var t := (next - prev).normalized()
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		# (its frame taken from the way it faces, not carried along: a closed one meets itself)
		sd = t.cross(Vector3.BACK)
		if sd.length() < 0.05:
			sd = t.cross(Vector3.RIGHT)
		sd = sd.normalized()
		var up := t.cross(sd)
		var ring := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			ring.append([(pts[i] as Vector3) + (sd * cos(a) + up * sin(a)) * r, c, Vector2(float(j) / n, along)])
		rings.append(ring)
	FK.grp(st, seed)
	for i in m - 1:
		for j in n:
			var a: Array = rings[i][j]
			var q: Array = rings[i + 1][j + 1]
			FK.quad(st, a, rings[i + 1][j], q, rings[i][j + 1], ((a[0] as Vector3) - (pts[i] as Vector3)) + ((q[0] as Vector3) - (pts[i + 1] as Vector3)))


# A smooth line through pts (n steps a stretch), closed or not. Vector2s.
static func smooth(pts: Array, n := 5, closed := true) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := pts.size()
	for i in (m if closed else m - 1):
		var g := func(q: int) -> Vector2: return pts[posmod(q, m)] if closed else pts[clampi(q, 0, m - 1)]
		for j in n:
			out.append((g.call(i) as Vector2).cubic_interpolate(g.call(i + 1), g.call(i - 1), g.call(i + 2), float(j) / n))
	if not closed:
		out.append(pts[m - 1])
	return out


# No side longer than `step`.
static func _fine(poly: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := maxi(1, ceili(a.distance_to(b) / step))
		for j in n:
			out.append(a.lerp(b, float(j) / n))
	return out


# A patch sewn on: the outline `poly` (metres on the cloth) laid by lay.call(p, height), its rim rounded down to the cloth, t thick,
# stitched along `dir`. It is cut in squares of `grid`, so it goes over the folds with the cloth. An edge cord unless edge is 0.
static func patch(k: Dictionary, poly: PackedVector2Array, lay: Callable, col: Color, dir := Vector2.DOWN, base := 0.0, t := 0.004, edge := 0.0032, edge_col := GOLD, grid := 0.034, bucket := "x_stitch") -> void:
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	grid *= _coarse
	poly = _fine(poly, grid * 0.72)
	var n := poly.size()
	var rim := t * 1.1
	var ins := PackedVector2Array()
	for i in n:
		var a := (poly[i] - poly[posmod(i - 1, n)]).normalized()
		var b := (poly[(i + 1) % n] - poly[i]).normalized()
		var nm := (Vector2(-a.y, a.x) + Vector2(-b.y, b.x))
		nm = nm.normalized() if nm.length() > 0.05 else Vector2(-a.y, a.x)
		ins.append(poly[i] + nm * rim)
	var st := FK.s(k, bucket)
	var perp := Vector2(-dir.y, dir.x)
	var seed := _h(poly[0].x * 31.0 + poly[0].y * 17.0)
	var uv := func(p: Vector2) -> Vector2: return Vector2(p.dot(dir), p.dot(perp))
	var dark := col.darkened(0.35)
	FK.grp(st, seed)
	for i in n:
		var q := (i + 1) % n
		var a: Vector3 = lay.call(poly[i], base)
		var out: Vector3 = lay.call(poly[i], base + 0.05) - a
		FK.quad(st, [a, dark, uv.call(poly[i])], [lay.call(poly[q], base), dark, uv.call(poly[q])], [lay.call(ins[q], base + t), col, uv.call(ins[q])], [lay.call(ins[i], base + t), col, uv.call(ins[i])], out)
	var box := Rect2(ins[0], Vector2.ZERO)
	for p in ins:
		box = box.expand(p)
	for gx in range(floori(box.position.x / grid), ceili(box.end.x / grid)):
		for gy in range(floori(box.position.y / grid), ceili(box.end.y / grid)):
			var o := Vector2(gx, gy) * grid
			for part: PackedVector2Array in Geometry2D.intersect_polygons(ins, PackedVector2Array([o, o + Vector2(grid, 0), o + Vector2(grid, grid), o + Vector2(0, grid)])):
				var tr := Geometry2D.triangulate_polygon(part)
				for i in range(0, tr.size(), 3):
					var c := []
					for j in 3:
						var p := part[tr[i + j]]
						c.append([lay.call(p, base + t), col, uv.call(p)])
					if ((c[1][0] as Vector3) - c[0][0]).cross((c[2][0] as Vector3) - c[0][0]).length() > 1e-8:
						FK.tri(st, c[0], c[1], c[2], (lay.call(o, base + 0.05) as Vector3) - lay.call(o, base))
	if edge > 0.0:
		_seam(FK.s(k, "x_bullion"), poly, lay, edge, edge_col, base, true, seed)


# A line of cord laid on the cloth.
static func laid(k: Dictionary, pts, lay: Callable, r: float, col := GOLD, base := 0.0, closed := false) -> void:
	_seam(FK.s(k, "x_bullion"), pts, lay, r, col, base, closed)


# (the same cord without the side that lies on the cloth, which nobody sees)
static func _seam(st: SurfaceTool, pts, lay: Callable, r: float, col: Color, base := 0.0, closed := false, seed := 0.1) -> void:
	var m: int = pts.size()
	var c := Color(col.r, col.g, col.b, r * 20.0)
	var at := []
	for p: Vector2 in pts:
		at.append(lay.call(p, base))
	var rings := []
	var along := 0.0
	for i in m + (1 if closed else 0):
		var q := i % m
		var fore: Vector3 = at[(q + 1) % m] if closed or q < m - 1 else at[q]
		var aft: Vector3 = at[posmod(q - 1, m)] if closed or q > 0 else at[q]
		var out: Vector3 = ((lay.call(pts[q], base + 0.05) as Vector3) - at[q]).normalized()
		var sd := (fore - aft).cross(out).normalized()
		if i > 0:
			along += (at[q] as Vector3).distance_to(at[posmod(q - 1, m)])
		rings.append([[(at[q] as Vector3) + sd * r * 1.05 - out * r * 0.1, c, Vector2(0.0, along)], [(at[q] as Vector3) + out * r * 1.6, c, Vector2(0.25, along)], [(at[q] as Vector3) - sd * r * 1.05 - out * r * 0.1, c, Vector2(0.5, along)], out, sd])
	FK.grp(st, seed)
	for i in rings.size() - 1:
		for j in 2:
			FK.quad(st, rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1], (rings[i][3] as Vector3) + (rings[i][4] as Vector3) * (1.0 if j == 0 else -1.0))


static func _cut(poly: PackedVector2Array, over: float, above: bool) -> Array:   # (the part of poly over, or under, the line y = over)
	var y0 := over if above else over - 9.0
	return Geometry2D.intersect_polygons(poly, PackedVector2Array([Vector2(-9, y0), Vector2(9, y0), Vector2(9, y0 + 9.0), Vector2(-9, y0 + 9.0)]))


# ---------------------------------------------------------------- the devices, about the origin, some 0.5 m across

static func _star(r: float, thin := 0.3) -> PackedVector2Array:   # (eight rays, every other one short)
	var out := PackedVector2Array()
	for i in 16:
		var a := PI * 0.5 + TAU * i / 16.0
		out.append(Vector2(cos(a), sin(a)) * r * (thin if i % 2 == 1 else (1.0 if i % 4 == 0 else 0.62)))
	return out


# One feather: from `root`, bending through `mid` to `tip`, w wide each side.
static func _feather(root: Vector2, mid: Vector2, tip: Vector2, w: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := 8 if _coarse == 1.0 else 6
	for i in n + 1:
		var t := float(i) / n
		var p := root.lerp(mid, t).lerp(mid.lerp(tip, t), t)
		var d := (mid - root).lerp(tip - mid, t).normalized()
		var hw := w * (0.35 + 0.65 * sin(minf(t * 1.25, 1.0) * PI * 0.5)) * sqrt(maxf(1.0 - pow(maxf(t - 0.72, 0.0) / 0.28, 2.0), 0.0))
		left.append(p + Vector2(-d.y, d.x) * hw)
		if i > 0 and i < n:
			right.append(p - Vector2(-d.y, d.x) * hw)
	right.reverse()
	left.append_array(right)
	return left


static func _pitchfork() -> PackedVector2Array:   # (three barbed tines on a short staff)
	var h := [Vector2(0.013, -0.27), Vector2(0.012, -0.035), Vector2(0.06, -0.03), Vector2(0.098, 0.005), Vector2(0.104, 0.07), Vector2(0.101, 0.13), Vector2(0.126, 0.128),
			Vector2(0.09, 0.225), Vector2(0.056, 0.128), Vector2(0.079, 0.13), Vector2(0.08, 0.07), Vector2(0.07, 0.022), Vector2(0.045, 0.004), Vector2(0.013, 0.003), Vector2(0.012, 0.165),
			Vector2(0.04, 0.163), Vector2(0.0, 0.275)]
	var out := PackedVector2Array([Vector2(0, -0.285)])
	for p: Vector2 in h:
		out.append(p)
	for i in range(h.size() - 2, -1, -1):
		out.append(Vector2(-h[i].x, h[i].y))
	return out


# The whole device at `c`, `s` times its size. main: its wings; metal: the rest. split: [height on the cloth, wings' colour under it].
static func device(k: Dictionary, lay: Callable, c: Vector2, s: float, red: bool, main: Color, metal: Color, edge_col := GOLD, split := []) -> void:
	var put := func(poly: PackedVector2Array, sx := 1.0) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in poly:
			out.append(c + Vector2(p.x * sx, p.y) * s)
		return out
	var sew := func(poly: PackedVector2Array, col: Color, dir: Vector2, base: float, low: Color) -> void:
		if split.is_empty():
			patch(k, poly, lay, col, dir, base, 0.004, 0.0032, edge_col)
			return
		for above: bool in [true, false]:
			for part: PackedVector2Array in _cut(poly, split[0], above):
				patch(k, part, lay, col if above else low, dir, base, 0.004, 0.0, edge_col)
		laid(k, _fine(poly, 0.026), lay, 0.0032, edge_col, base, true)
	var low: Color = split[1] if split.size() > 1 else main
	for sx: float in [-1.0, 1.0]:
		if red:
			# a bat's wing: its arm, three fingers, the skin between them scalloped
			var wrist := Vector2(0.15, 0.135)
			var tips := [Vector2(0.315, 0.1), Vector2(0.29, -0.07), Vector2(0.2, -0.185)]
			var root := Vector2(0.045, -0.13)
			var arc := func(a: Vector2, b: Vector2, deep: float) -> Array:
				var o := []
				for i in 7:
					var t := i / 6.0
					o.append(a.lerp(b, t) + (wrist * 0.55 - (a + b) * 0.5).normalized() * deep * sin(t * PI))
				return o
			var out := PackedVector2Array([Vector2(0.045, -0.03), Vector2(0.09, 0.055), Vector2(0.128, 0.11), Vector2(0.142, 0.178), Vector2(0.168, 0.14), Vector2(0.235, 0.135)])
			for q: Array in [[tips[0], tips[1], 0.036], [tips[1], tips[2], 0.034], [tips[2], root, 0.04]]:
				var line: Array = arc.call(q[0], q[1], q[2])
				line.pop_back()
				out.append_array(PackedVector2Array(line))
			out.append(root)
			sew.call(put.call(out, sx), main, Vector2(0.5 * sx, 0.866), 0.0005, low)
			for tip: Vector2 in tips:
				var mid := wrist.lerp(tip, 0.5) + Vector2(0.02, 0.018)
				var bone := PackedVector2Array()
				for i in 9:
					var t := i / 8.0
					bone.append(wrist.lerp(mid, t).lerp(mid.lerp(tip * 0.985, t), t))
				laid(k, put.call(bone, sx), lay, 0.0042 * minf(s, 1.0), edge_col, 0.0035)
			laid(k, put.call(smooth([Vector2(0.05, -0.07), Vector2(0.095, 0.03), wrist], 6, false), sx), lay, 0.0055 * minf(s, 1.0), edge_col, 0.0035)
		else:
			# a wing: long feathers fanned out behind, short ones over their roots
			for f: Array in [[-6.0, 0.225, 0.026], [13.0, 0.265, 0.028], [32.0, 0.3, 0.029], [50.0, 0.315, 0.029], [67.0, 0.3, 0.027]]:
				var a := deg_to_rad(f[0])
				var root := Vector2(0.05, -0.12)
				var tip := root + Vector2(cos(a), sin(a)) * float(f[1])
				var mid := root + Vector2(cos(a - 0.34), sin(a - 0.34)) * float(f[1]) * 0.55
				sew.call(put.call(_feather(root, mid, tip, f[2]), sx), main, Vector2(cos(a) * sx, sin(a)), 0.0004 + 0.0013 * (float(f[0]) + 6.0) / 18.0, low)
			for f: Array in [[4.0, 0.12, 0.022], [30.0, 0.14, 0.024], [55.0, 0.15, 0.024]]:
				var a := deg_to_rad(f[0])
				var root := Vector2(0.035, -0.125)
				sew.call(put.call(_feather(root, root + Vector2(cos(a - 0.3), sin(a - 0.3)) * float(f[1]) * 0.5, root + Vector2(cos(a), sin(a)) * f[1], f[2]), sx), main.lerp(metal, 0.0 if split.size() else 0.75), Vector2(cos(a) * sx, sin(a)), 0.0075 + 0.0012 * (float(f[0]) - 4.0) / 25.0, low)
	if red:
		sew.call(put.call(_pitchfork()), metal, Vector2(0.94, 0.34), 0.006, split[2] if split.size() > 2 else metal)
	else:
		sew.call(put.call(_moved(_star(0.135), Vector2(0, 0.1))), metal, Vector2(0.8, 0.6), 0.003, split[2] if split.size() > 2 else metal)
		sew.call(put.call(PackedVector2Array([Vector2(0, -0.085), Vector2(0.03, -0.135), Vector2(0, -0.23), Vector2(-0.03, -0.135)])), metal, Vector2(0.8, 0.6), 0.0125, split[2] if split.size() > 2 else metal)


static func _moved(poly: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * poly


static func _flame() -> PackedVector2Array:   # (a small charge for the red cloths' quarters: three licking tongues)
	return smooth([Vector2(0.0, -0.115), Vector2(0.055, -0.09), Vector2(0.078, -0.035), Vector2(0.066, 0.012), Vector2(0.074, 0.05), Vector2(0.098, 0.088), Vector2(0.055, 0.066), Vector2(0.036, 0.032), Vector2(0.03, 0.075),
			Vector2(0.036, 0.115), Vector2(0.012, 0.17), Vector2(0.004, 0.125), Vector2(-0.022, 0.09), Vector2(-0.032, 0.045), Vector2(-0.046, 0.07), Vector2(-0.076, 0.105), Vector2(-0.066, 0.06), Vector2(-0.083, 0.02), Vector2(-0.082, -0.035), Vector2(-0.056, -0.09)], 3)


static func _heart() -> PackedVector2Array:   # (what burns inside it)
	return smooth([Vector2(0.0, -0.092), Vector2(0.034, -0.072), Vector2(0.038, -0.035), Vector2(0.02, -0.004), Vector2(0.008, 0.045), Vector2(-0.012, 0.004), Vector2(-0.037, -0.03), Vector2(-0.034, -0.072)], 3)


# A small charge at `at`, `s` times its size: a flame with its heart, or a star.
static func charge(k: Dictionary, lay: Callable, at: Vector2, s: float, red: bool, col: Color, inner: Color) -> void:
	var put := Transform2D(0.0, Vector2.ONE * s, 0.0, at)
	patch(k, put * (_flame() if red else _star(0.125, 0.34)), lay, col, Vector2(0.3, 0.954) if red else Vector2(0.8, 0.6))
	patch(k, put * (_heart() if red else _star(0.05, 0.5)), lay, inner, Vector2(0.954, -0.3), 0.004, 0.003, 0.0)


# ---------------------------------------------------------------- a banner

# Hung from a rod by loops, its bottom middle at xf, facing +z: w wide, h tall, cut to a swallow tail. pattern: "" plain with
# its device, "bare" without, "A" quartered with white, "B" white over colour, "C" a coloured chief on white. hang: its own rod.
static func banner(k: Dictionary, xf: Transform3D, w: float, h: float, colour: String, pattern := "", hang := true) -> void:
	var red := colour == "red"
	var col := RED if red else BLUE
	var kk := {}
	var top := h - 0.115
	var tabs := maxi(4, roundi(w / 0.155))
	var gap := (w - 0.07) / (tabs - 1)
	var fr := 0.062   # (the fringe's length: its tips are where the old cloth ended)
	var foot := func(x: float) -> float: return 0.04 + fr + 0.2 * (1.0 - absf(x) / (w * 0.5))
	var head := func(x: float) -> float: return top - 0.014 * absf(sin(PI * (x + w * 0.5 - 0.035) / gap)) * smoothstep(w * 0.5, w * 0.5 - 0.05, absf(x))
	var waves := maxf(2.0, w / 0.33)
	var fold := func(x: float, y: float) -> float:
		var v := clampf((top - y) / (top - 0.1), 0.0, 1.0)
		var u := x / w
		return (0.026 * sin(u * TAU * waves + v * 1.6 + 0.4) + 0.012 * sin(u * TAU * waves * 1.9 - v * 2.6 + 1.0)) * (0.3 + 0.7 * v) + 0.007 * sin(v * 9.0 + u * 5.0) * v
	var lay := func(p: Vector2, up: float) -> Vector3:
		var v := clampf((top - p.y) / top, 0.0, 1.0)
		var e := 0.004
		var z: float = fold.call(p.x, p.y)
		var nm := Vector3(z - float(fold.call(p.x + e, p.y)), z - float(fold.call(p.x, p.y + e)), e).normalized()
		return Vector3(p.x * (1.0 - 0.035 * v), p.y, 0.03 + z) + nm * up
	var shade := func(c: Color, x: float, y: float) -> Color:   # (deeper in the folds)
		var z: float = fold.call(x, y)
		var d := smoothstep(0.012, -0.034, z) * 0.34 + 0.12 * smoothstep(0.05, 0.0, top - y)
		return Color(c.r * (1.0 - d), c.g * (1.0 - d), c.b * (1.0 - d), c.a)

	# the cloth, in the pieces it is sewn from: [x from, x to, y from (1 the head), y to (0 the foot), colour]
	var hw := w * 0.5
	var mid := lerpf(top, 0.3, 0.5)
	var third := lerpf(top, 0.3, 0.33)
	var bits := []
	match pattern:
		"A": bits = [[-hw, 0.0, INF, mid, col], [0.0, hw, INF, mid, WHITE], [-hw, 0.0, mid, -INF, WHITE], [0.0, hw, mid, -INF, col]]
		"B": bits = [[-hw, 0.0, INF, mid, WHITE], [0.0, hw, INF, mid, WHITE], [-hw, 0.0, mid, -INF, col], [0.0, hw, mid, -INF, col]]
		"C": bits = [[-hw, 0.0, INF, third, col], [0.0, hw, INF, third, col], [-hw, 0.0, third, -INF, WHITE], [0.0, hw, third, -INF, WHITE]]
		_: bits = [[-hw, 0.0, INF, -INF, col], [0.0, hw, INF, -INF, col]]
	for b: Array in bits:
		var cols := maxi(8, roundi(w * 0.5 / 0.034))
		var tall := absf((top if is_inf(b[2]) else b[2]) - (0.2 if is_inf(b[3]) else b[3]))
		var rows := maxi(4, roundi(tall / 0.12))
		for side: float in [1.0, -1.0]:
			_sheet(FK.s(kk, "x_damask"), rows, cols, func(i: int, j: int) -> Array:
				var x := lerpf(b[0], b[1], float(j) / cols)
				var y := lerpf(float(head.call(x)) if is_inf(b[2]) else b[2], float(foot.call(x)) if is_inf(b[3]) else b[3], float(i) / rows)
				var c: Color = shade.call(b[4], x, y)
				return [lay.call(Vector2(x, y), 0.0016 * side), c if side > 0.0 else c.darkened(0.3), Vector2(x + hw, y)], Vector3(0, 0, side), 0.2 if red else 0.6)

	# gold lace down both sides, along the foot, and over the seams
	var bw := 0.042 if w > 0.8 else 0.034
	var lace := func(line: Callable, rows: int, across: Callable) -> void:   # line(t) -> the strip's middle, across(t) -> its half width
		var run := [0.0]
		for i in range(1, rows + 1):
			run.append(float(run[i - 1]) + (line.call(float(i) / rows) as Vector2).distance_to(line.call(float(i - 1) / rows)))
		_sheet(FK.s(kk, "x_galloon"), rows, 2, func(i: int, j: int) -> Array:
			var p: Vector2 = line.call(float(i) / rows) + (across.call(float(i) / rows) as Vector2) * (j - 1.0)
			return [lay.call(p, 0.0042), shade.call(GOLD, p.x, p.y), Vector2(run[i], j - 1.0)], Vector3.BACK, 0.3)
	for sx: float in [-1.0, 1.0]:
		var x0 := sx * (hw - bw * 0.5)
		lace.call(func(t: float) -> Vector2: return Vector2(x0, lerpf(top - 0.002, float(foot.call(hw)), t)), roundi(h / 0.1), func(_t: float) -> Vector2: return Vector2(bw * 0.5, 0.0))
		lace.call(func(t: float) -> Vector2: return Vector2(sx * lerpf(hw - bw, 0.0, t), float(foot.call(lerpf(hw - bw, 0.0, t))) + bw * 0.55), maxi(8, roundi(w * 0.5 / 0.034)), func(_t: float) -> Vector2: return Vector2(0.0, bw * 0.54))
		if pattern in ["A", "B", "C"]:
			var y0 := third if pattern == "C" else mid
			lace.call(func(t: float) -> Vector2: return Vector2(sx * lerpf(hw - bw, 0.0, t), y0), maxi(8, roundi(w * 0.5 / 0.034)), func(_t: float) -> Vector2: return Vector2(0.0, 0.017))
	if pattern == "A":
		for q: Array in [[top - 0.016, mid + 0.017], [mid - 0.017, float(foot.call(0.0)) + bw * 1.1]]:
			lace.call(func(t: float) -> Vector2: return Vector2(0.0, lerpf(q[0], q[1], t)), roundi((q[0] - q[1]) / 0.1), func(_t: float) -> Vector2: return Vector2(0.017, 0.0))

	# the edges bound in cord, and a fringe along the foot
	var bul := FK.s(kk, "x_bullion")
	for sx: float in [-1.0, 1.0]:
		var line := []
		for i in 25:
			line.append(lay.call(Vector2(sx * hw, lerpf(top - 0.004, float(foot.call(hw)), i / 24.0)), 0.0))
		cord(bul, line, 0.0048, GOLD, false, 4)
	var heading := []
	for i in 41:
		var x := lerpf(-hw, hw, i / 40.0)
		heading.append(lay.call(Vector2(x, float(foot.call(x)) - 0.001), 0.001))
	cord(bul, heading, 0.0062, GOLD, false, 5)
	var strands := roundi(w * 1.09 / 0.0125)
	for i in strands:
		var x := lerpf(-hw + 0.005, hw - 0.005, (i + 0.5) / strands)
		var y: float = foot.call(x)
		var a: Vector3 = lay.call(Vector2(x, y - 0.003), 0.001)
		var len := fr - 0.004 - 0.007 * _h(i, 0.3)
		var lean := Vector3(0.006 * (_h(i, 0.1) - 0.5), 0, 0.012 * (_h(i, 0.7) - 0.4))
		var c := GOLD.lightened(0.12 * (_h(i, 0.5) - 0.3)) if _h(i, 0.5) > 0.3 else GOLD.darkened(0.15)
		cord(bul, [a, a + Vector3(0, -len * 0.5, 0) + lean * 0.4, a + Vector3(0, -len, 0) + lean], 0.0058, c, false, 3, _h(i))

	# loops over the rod, each held with a gilt button
	var rd := Vector3(0, h - 0.06, 0.03)
	for i in tabs:
		var x := -hw + 0.035 + gap * i
		var tw := 0.03
		var c := col if pattern in ["", "bare", "C"] or (pattern == "A" and x < 0.0) else WHITE
		var path := []
		for j in 4:
			path.append(lay.call(Vector2(x, top - 0.055 + 0.05 * j / 3.0), 0.0052) - Vector3(x * 0.0, 0, 0))
		for j in 9:
			var a := lerpf(-0.35, PI + 0.35, j / 8.0)
			path.append(rd + Vector3(x, sin(a) * 0.0255, cos(a) * 0.0255))
		path.append(lay.call(Vector2(x, top - 0.02), -0.004))
		var run := 0.0
		var runs := []
		for j in path.size():
			run += (path[j] as Vector3).distance_to(path[maxi(j - 1, 0)])
			runs.append(run)
		_sheet(FK.s(kk, "x_damask"), path.size() - 1, 4, func(q: int, j: int) -> Array:
			var across := (j / 2.0 - 1.0)
			var p: Vector3 = path[q]
			var drop := 0.022 * (1.0 - absf(across)) if q == 0 else 0.0   # (its end cut to a point)
			return [Vector3(p.x + across * tw, p.y - drop, p.z), Color(c.r, c.g, c.b, 0.0).darkened(0.1 if absf(across) < 0.9 else 0.35), Vector2(across * tw + 0.5 * i, runs[q])], func(p: Vector3) -> Vector3: return (p - rd) * Vector3(0, 1, 1), 0.4)
		for sx: float in [-1.0, 1.0]:
			cord(bul, path.slice(0, 11).map(func(p: Vector3) -> Vector3: return p + Vector3(sx * tw, 0, 0.0)), 0.0027, GOLD, false, 3)
		TS._turn(FK.s(kk, "x_coin"), lay.call(Vector2(x, top - 0.045), 0.005), Vector3.BACK, [[0.0135, 0.0, GILT], [0.0145, 0.003], [0.011, 0.0065], [0.0085, 0.006], [0.005, 0.0095], [0.0, 0.0105]], 14)

	# what is sewn on it
	if pattern != "bare":
		var cy := lerpf(top, 0.3, 0.5)
		var ink := Color(col.r, col.g, col.b, 0.1).darkened(0.12)
		var s := minf(1.4, (w - 2.0 * bw) / 0.66)
		match pattern:
			"": device(kk, lay, Vector2(0, cy + 0.12), s, red, MAROON if red else CREAM, GOLD)
			"B": device(kk, lay, Vector2(0, mid), s, red, Color(col.r, col.g, col.b, 0.1), Color(col.r, col.g, col.b, 0.1), GOLD, [mid, CREAM, CREAM])
			"C":
				device(kk, lay, Vector2(0, lerpf(third, 0.3, 0.46)), s, red, Color(col.r, col.g, col.b, 0.1), GOLD)
				for x: float in [-0.26, 0.0, 0.26]:
					charge(kk, lay, Vector2(x * w, (top + third) * 0.5 - 0.02), 0.85, red, GOLD if x == 0.0 else CREAM, ink if x == 0.0 else GOLD)
			"A":
				for q: Array in [[-0.23, 0.76, true], [0.23, 0.76, false], [-0.23, 0.27, false], [0.23, 0.27, true]]:
					charge(kk, lay, Vector2(float(q[0]) * w, lerpf(0.3, top, q[1])), 1.35, red, GOLD if q[2] else ink, ink if q[2] else GOLD)
	if hang:
		var at := []
		for i: int in [0, tabs - 2]:   # (the brackets stand between two loops)
			at.append(-hw + 0.035 + gap * (i + 0.5))
		rod(kk, rd, w + 0.02, at)
		for sx: float in [-1.0, 1.0]:
			tassel(kk, rd + Vector3(sx * (hw + 0.004), 0, 0), 0.4 if w > 0.8 else 0.32, sx)
	FK.place(k, xf, func(q: Dictionary) -> void: q.merge(kk))


# A cord knotted round the rod at `at`, a tassel on its end `drop` below.
static func tassel(k: Dictionary, at: Vector3, drop: float, sx := 1.0) -> void:
	var bul := FK.s(k, "x_bullion")
	for i in 2:
		var ring := []
		for j in 11:
			var a := TAU * j / 11.0
			ring.append(at + Vector3(sx * (0.009 * i - 0.005), sin(a) * 0.027, cos(a) * 0.027))
		cord(bul, ring, 0.005, GOLD, true, 4)
	var end := at + Vector3(sx * 0.006, -drop, 0.03)
	cord(bul, [at + Vector3(0, -0.01, 0.029), at + Vector3(sx * 0.002, -0.06, 0.034), at + Vector3(sx * 0.005, -drop * 0.5, 0.032), end], 0.0052, GOLD, false, 6)
	var g := Color(GOLD.r, GOLD.g, GOLD.b, 0.12)
	TS._turn(bul, end, Vector3.DOWN, [[0.0, -0.012, g], [0.011, -0.008], [0.017, 0.004], [0.017, 0.012], [0.01, 0.021]], 14)
	cord(bul, range(10).map(func(j: int) -> Vector3: return end + Vector3(cos(TAU * j / 10.0) * 0.0115, -0.023, sin(TAU * j / 10.0) * 0.0115)), 0.0036, GOLD.darkened(0.1), true, 4)
	TS._turn(bul, end, Vector3.DOWN, [[0.01, 0.03, GOLD.darkened(0.45)], [0.0165, 0.06], [0.0165, 0.098], [0.0, 0.1]], 10)   # (what fills the skirt)
	for i in 14:
		var a := TAU * i / 14.0
		var d := Vector3(cos(a), 0, sin(a))
		cord(bul, [end + d * 0.009 + Vector3(0, -0.024, 0), end + d * 0.017 + Vector3(0, -0.055, 0), end + d * (0.0165 + 0.004 * _h(i)) + Vector3(0, -0.105 - 0.008 * _h(i, 0.4), 0)], 0.0046, GOLD.darkened(0.12 * _h(i, 0.2)), false, 4, _h(i))


# The rod (its middle at c, len long): turned oak, a gilt bud on each end, on forged brackets at the places in `at` along it.
static func rod(k: Dictionary, c: Vector3, len: float, at: Array) -> void:
	TS._turn(FK.s(k, "x_plank"), c - Vector3(len * 0.5, 0, 0), Vector3.RIGHT, [[0.0, 0.0, OAK], [0.021, 0.0], [0.0215, len * 0.5], [0.021, len], [0.0, len]], 16)
	for sx: float in [-1.0, 1.0]:
		TS._turn(FK.s(k, "x_coin"), c + Vector3(sx * (len * 0.5 - 0.006), 0, 0), Vector3(sx, 0, 0), FK.curve([[0.0, -0.002, GILT], [0.0245, -0.001, GILT, false, true], [0.027, 0.004], [0.0235, 0.009, GILT, false, true],
				[0.016, 0.0125, GILT, false, true], [0.029, 0.026], [0.033, 0.036], [0.024, 0.049], [0.0085, 0.058], [0.0, 0.066]], 3), 20, 0.1, func(v: float, a: float) -> float: return 1.0 + 0.05 * cos(a * 8.0) * smoothstep(0.42, 0.62, v) * smoothstep(1.0, 0.8, v))
	for x: float in at:
		var p := Vector3(c.x + x, c.y, c.z)
		var ir := FK.s(k, "x_iron")
		FK.chunk(ir, Vector3(p.x, p.y, -0.123), Vector3(0.05, 0.106, 0.011), 0.004, IRON, Basis(), 0.3, 2)
		for sy: float in [-1.0, 1.0]:
			TS._rivet(ir, Vector3(p.x, p.y + 0.037 * sy, -0.1175), Vector3.BACK, 0.0085)
		# the arm: out from the plate, down under the rod and up in front of it to a curl
		var arm := [Vector3(p.x, p.y - 0.012, -0.118), Vector3(p.x, p.y - 0.018, -0.07), Vector3(p.x, p.y - 0.026, -0.02)]
		for i in 7:
			var a := lerpf(PI + 0.75, TAU + 0.35, i / 6.0)
			arm.append(p + Vector3(0, sin(a) * 0.03, cos(a) * 0.03))
		arm.append_array([p + Vector3(0, 0.026, 0.036), p + Vector3(0, 0.032, 0.045), p + Vector3(0, 0.026, 0.051)])
		var rr := []
		for i in arm.size():
			rr.append(Vector2(0.0085 if i < arm.size() - 3 else 0.0065, 0.0058))
		FK.sweep(ir, arm, rr, IRON, 8, 0.4)


# ---------------------------------------------------------------- a shield with swords

# A sword hanging point down, its cross at xf, L long.
static func sword(k: Dictionary, xf: Transform3D, L := 1.5, gold := false, broken := false) -> void:
	var grip := L * 0.155
	var kk := {}
	_armoury().g_sword(kk, Transform3D(Basis(Vector3.BACK, PI), Vector3(0, 0.064 + grip, 0)), L, grip, 0.037, 0.3, "gold" if gold else "iron", false, "pear" if gold else "wheel")
	# (the grip's wrap and the collar over it are open ends: a core shuts them, tests/test_faces.gd)
	TS._turn(FK.s(kk, "x_iron"), Vector3(0, 0.064 + grip, 0), Vector3.DOWN, [[0.0, 0.0434, IRON], [0.0128, 0.0434, IRON], [0.0128, 0.0552], [0.0142, 0.0552], [0.0142, 0.0575], [0.012, 0.06], [0.012, 0.042 + grip], [0.0157, 0.0445 + grip], [0.0157, 0.0465 + grip], [0.0157, 0.0555 + grip], [0.0, 0.0555 + grip]], 12)
	if broken:   # snapped a hand below the cross
		var arr: Array = (kk["polish"] as SurfaceTool).commit_to_arrays()
		kk.erase("polish")
		_snap(kk, arr, -L * 0.17)
	FK.place(k, xf, func(q: Dictionary) -> void: q.merge(kk))


# The blade in `arr` (hanging down y) without what is below a jagged break at y.
static func _snap(kk: Dictionary, arr: Array, y: float) -> void:
	var st := FK.s(kk, "polish")
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in range(0, v.size(), 3):
		if maxf(v[i].y, maxf(v[i + 1].y, v[i + 2].y)) < y:
			continue
		for j in 3:
			var p := v[i + j]
			if p.y < y:
				p = Vector3(p.x * 0.96, y + 0.05 * p.x / 0.037 * absf(p.x / 0.037) - 0.02, p.z)
			st.set_smooth_group(int(g[i + j].x))
			st.set_uv2(g[i + j])
			st.set_uv(u[i + j])
			st.set_color(c[i + j])
			st.add_vertex(p)
	var torn := []   # (the raw end)
	var thick := []
	for i in 11:
		var x := lerpf(-1.0, 1.0, i / 10.0)
		torn.append(Vector3(x * 0.0345, y + 0.05 * x * absf(x) - 0.02, 0))
		thick.append(Vector2(lerpf(0.0098, 0.0022, absf(x)), 0.0065))
	FK.sweep(st, torn, thick, Color(0.55, 0.56, 0.6, 1.0), 8, 0.2, Vector3.BACK)


# What refined_stonework.gd's pillar_decorated wears: a small banner, two swords and a shield. The armoury's buckets are
# marked "fb_" there, so its _mat can ask ours for them.
static func pillar(k: Dictionary) -> void:
	var kk := {}
	banner(kk, Transform3D(Basis(), Vector3(0, 0.55, 0.375)), 0.62, 1.85, "red", "bare")
	for sx: float in [-1.0, 1.0]:
		sword(kk, Transform3D(Basis(Vector3.BACK, -0.8 * sx), Vector3(0.53 * sx, 1.75, 0.47 + 0.012 * sx)), 1.45)
	shield(kk, Transform3D(Basis(), Vector3(0, 1.5, 0.55)), 0.72, 0.86)
	for b: String in kk:
		k[b if FK.owns(b) else "fb_" + b] = kk[b]


# A heater shield, its middle at xf, facing +z: boards, bound and strapped with metal, a boss at its heart.
static func shield(k: Dictionary, xf: Transform3D, w: float, h: float, gold := false, broken := false) -> void:
	var kk := {}
	var hw := w * 0.5
	var gash := w * 0.13   # (broken: where the blow took it off, from here to its right edge)
	var head := func(x: float) -> float:
		var a := absf(x) / hw
		var y := h * 0.5 - h * 0.05 * sin(a * PI) * (1.0 if a < 1.0 else 0.0) - h * 0.012 * (1.0 - a)
		if broken and x > gash:
			var u := (x - gash) / (hw - gash)
			y = minf(y, h * (0.4 - 0.36 * pow(u, 0.75)) + 0.035 * (absf(fposmod(x * 31.0, 2.0) - 1.0) - 0.5) + 0.022 * (absf(fposmod(x * 83.0, 2.0) - 1.0) - 0.5))
		return y
	var foot := func(x: float) -> float: return h * 0.1 - h * 0.6 * sqrt(maxf(1.0 - pow(minf(absf(x) / hw, 1.0), 2.0), 0.0))
	var bow := func(x: float, y: float) -> float: return 0.018 + 0.034 * (1.0 - pow(absf(x) / hw, 2.0)) * (1.0 - 0.35 * pow(y / (h * 0.5), 2.0))
	var on := func(p: Vector2, up: float) -> Vector3:
		var e := 0.004
		var z: float = bow.call(p.x, p.y)
		return Vector3(p.x, p.y, z) + Vector3(z - float(bow.call(p.x + e, p.y)), z - float(bow.call(p.x, p.y + e)), e).normalized() * up
	var field := Color(0.6, 0.38, 0.22, 0.5)
	var red := Color(0.7, 0.12, 0.09, 1.0)
	# the boards
	var n := 7
	for i in n:
		var x0 := lerpf(-hw, hw, float(i) / n)
		var x1 := lerpf(-hw, hw, float(i + 1) / n)
		var tone := 0.16 * (_h(i, 0.4) - 0.5)
		var base: Color = (red if i % 2 == 0 else red.darkened(0.2)) if gold else field
		base = base.lightened(tone) if tone > 0.0 else base.darkened(-tone)
		base.a = 1.0 if gold else 0.5
		var hacked := broken and x1 > gash
		var fr := [0.0, 0.05, 0.35, 0.65, 0.95, 1.0]
		if hacked:
			fr = [0.0, 0.05, 0.14, 0.23, 0.32, 0.41, 0.5, 0.59, 0.68, 0.77, 0.86, 0.95, 1.0]
		var last := fr.size() - 1
		var sprung := func(p: Vector3) -> Vector3:   # (one board split off its neighbor from the top down)
			return p + Vector3(-0.03, 0.0, 0.012) * smoothstep(-0.15, 0.5, p.y / h) if broken and i == 2 else p
		if hacked:   # the raw ends of the boards
			_sheet(FK.s(kk, "x_boards"), 1, last, func(r: int, j: int) -> Array:
				var x := lerpf(x0, x1, fr[j])
				return [on.call(Vector2(x, float(head.call(x)) + 0.006 * r), -0.02 * r), Color(0.86, 0.66, 0.42, 0.5), Vector2(x, r * 0.02)], Vector3.UP, 0.3)
			_sheet(FK.s(kk, "x_boards"), 1, last, func(r: int, j: int) -> Array:   # (and down behind, over the back's top edge)
				var x := lerpf(x0, x1, fr[j])
				return [on.call(Vector2(x, float(head.call(x)) + (0.006 if r == 0 else -0.045)), -0.02 - 0.0045 * r), Color(0.7, 0.52, 0.32, 0.5), Vector2(x, r * 0.05)], Vector3.FORWARD, 0.3)
		_sheet(FK.s(kk, "x_boards"), 14, last, func(r: int, j: int) -> Array:
			var x := lerpf(x0, x1, fr[j])
			var lip := j == 0 or j == last
			var y := lerpf(head.call(x), foot.call(x), r / 14.0)
			var c := base.darkened(0.3) if lip else base
			c.a = 0.15 if lip else base.a
			if hacked and r == 0:
				c = Color(0.86, 0.66, 0.42, base.a)
			return [sprung.call(on.call(Vector2(x, y), -0.004 if lip else 0.0)), c, Vector2(x, y)], Vector3.BACK, _h(i, 0.8))
	for sx: float in [-1.0, 1.0]:   # its back
		var bc := 30 if broken and sx > 0.0 else 6
		_sheet(FK.s(kk, "x_boards"), 10, bc, func(r: int, j: int) -> Array:
			var x := sx * hw * j / bc
			return [Vector3(x, lerpf(head.call(x), foot.call(x), r / 10.0), float(bow.call(x, 0.0)) - 0.02), OAK.darkened(0.2) * Color(1, 1, 1, 0.5), Vector2(x, r * 0.1)], Vector3.FORWARD, 0.4)
	# its rim: a strip of metal folded over the edge all round
	var mb := "x_coin" if gold else "x_iron"
	var mc := GILT if gold else IRON
	var hi := GILT.lightened(0.08) if gold else IRON_W
	var edge := []
	var whole := func(x: float) -> float: return h * 0.5 - h * 0.05 * sin(absf(x) / hw * PI) - h * 0.012 * (1.0 - absf(x) / hw)
	for i in 13:
		var x := lerpf(-hw, hw, i / 12.0)
		edge.append(Vector2(x, whole.call(x)))
	edge.append(Vector2(hw, h * 0.3))
	for i in 25:
		var a := PI * i / 24.0
		edge.append(Vector2(hw * cos(a), h * 0.1 - h * 0.6 * sin(a)))
	edge.append(Vector2(-hw, h * 0.3))
	var m := edge.size()
	var ins := []
	for i in m:
		var a := ((edge[i] as Vector2) - (edge[posmod(i - 1, m)] as Vector2)).normalized()
		var b := ((edge[(i + 1) % m] as Vector2) - (edge[i] as Vector2)).normalized()
		var nm := (Vector2(a.y, -a.x) + Vector2(b.y, -b.x)).normalized()
		ins.append(nm / maxf(nm.dot(Vector2(a.y, -a.x)), 0.55))
	var sect := [[0.052, 0.0015], [0.047, 0.007], [0.012, 0.0085], [-0.004, 0.003], [-0.006, -0.01], [-0.004, -0.024], [0.02, -0.026]]
	var from := 15 if broken else 0   # (it is gone from the peak of the head round to below the corner)
	var many := m - 8 if broken else m
	var folded := func(ii: int, j: int, thick: float) -> Array:
		var i := (ii + from) % m
		var p: Vector2 = (edge[i] as Vector2) + (ins[i] as Vector2) * lerpf(sect[j][0], 0.022, thick)
		var z: float = float(bow.call(clampf(p.x, -hw, hw), p.y)) + lerpf(sect[j][1], -0.009, thick)
		if broken:   # (both its torn ends bent out)
			var bent := pow(maxf(1.0 - minf(ii, many - ii) / 2.0, 0.0), 1.5)
			z += 0.05 * bent
			p += (ins[i] as Vector2) * -0.02 * bent
		return [Vector3(p.x, p.y, z), hi if j in [2, 3] else mc, Vector2.ZERO]
	_sheet(FK.s(kk, mb), many, sect.size() - 1, func(ii: int, j: int) -> Array: return folded.call(ii, j, 0.0), Vector3.BACK, 0.2)
	if broken:   # (its torn ends stand open: their inside too)
		for e: int in [0, many - 3]:
			_sheet(FK.s(kk, mb), 3, sect.size() - 1, func(ii: int, j: int) -> Array:
				var q: Array = folded.call(ii + e, j, 0.0 if ii + e == 0 or ii + e == many else 0.1)
				return [q[0], IRON.darkened(0.3), q[2]], Vector3.FORWARD, 0.2)
	for i in m:
		if i % 2 == 0 and not (broken and posmod(i - from, m) > many - 1):
			TS._rivet(FK.s(kk, mb), on.call((edge[i] as Vector2) + (ins[i] as Vector2) * 0.029, 0.008), Vector3.BACK, 0.0105, hi)
	# straps down and across it, flaring where they meet the rim, and the boss over their crossing
	var cy := h * 0.17
	var strap := func(a: Vector2, b: Vector2, wide: float) -> void:
		var d := (b - a).normalized()
		var pr := Vector2(-d.y, d.x)
		var cut := [[-1.0, 0.0008], [-0.86, 0.0075], [-0.3, 0.0082], [0.0, 0.0105], [0.3, 0.0082], [0.86, 0.0075], [1.0, 0.0008]]
		_sheet(FK.s(kk, mb), 16, 6, func(i: int, j: int) -> Array:
			var t := i / 16.0
			var p := a.lerp(b, t) + pr * float(cut[j][0]) * wide * (0.82 + 0.5 * pow(absf(t * 2.0 - 1.0), 3.0))
			return [on.call(p, cut[j][1]), hi if j in [1, 3, 5] else mc, Vector2.ZERO], Vector3.BACK, 0.5)
		for t: float in [0.1, 0.27, 0.73, 0.9]:
			TS._rivet(FK.s(kk, mb), on.call(a.lerp(b, t), 0.0095), Vector3.BACK, 0.0115, hi)
	strap.call(Vector2(0, h * 0.5 - 0.055), Vector2(0, -h * 0.5 + 0.06), w * 0.048)
	strap.call(Vector2(-hw + 0.045, cy), Vector2(w * 0.235 if broken else hw - 0.045, cy), w * 0.048)
	var r := w * 0.135
	TS._turn(FK.s(kk, mb), on.call(Vector2(0, cy), 0.0), Vector3.BACK, [[r * 1.12, 0.004, mc], [r * 1.12, 0.013, hi], [r * 1.06, 0.0155, mc], [r * 0.8, 0.0155], [r * 0.78, 0.019, hi], [r * 0.74, 0.034, mc], [r * 0.6, 0.05],
			[r * 0.36, 0.062], [r * 0.16, 0.0665, hi], [r * 0.12, 0.071], [0.0, 0.074]], 32)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		TS._rivet(FK.s(kk, mb), (on.call(Vector2(0, cy), 0.0155) as Vector3) + Vector3(cos(a), sin(a), 0) * r * 0.93, Vector3.BACK, 0.0085, hi)
	FK.place(k, xf, func(q: Dictionary) -> void: q.merge(kk))


# ---------------------------------------------------------------- a flag on its pole (refined_village_c.gd)

# (r, g, b as the old cloths had them, so old maps read the same)
const FLAG_COLS := {"blue": Color(0.17, 0.28, 0.6, 0.7), "green": Color(0.2, 0.42, 0.2, 0.7), "red": Color(0.66, 0.13, 0.1, 0.7), "yellow": Color(0.87, 0.67, 0.17, 0.6)}
const FLAG_TOP := 1.565
const FLAG_H := 0.65
const FLAG_LEN := 1.385
const FLAG_NOTCH := 0.24
const FLAG_Z := 0.6    # (where the cloth starts, 6 cm off the pole's middle)

# The kit's own cloths, but swinging: each colour in its own time, more the further out from the pole, small folds running along
# it. All that is sewn on moves with it, for it is worked out from the place on the cloth alone.
# Never by where the flag stands (stay_put.gd): somebody can be in it, and the wind in its cloth would race or stop as it is carried
# along. Two of a colour side by side swing together; that is the price.
const FLY := """
uniform float ph = 0.0;
uniform float grown = 0.0;
float fly(vec2 p) {
	float k = smoothstep(0.0, 0.45, p.x);
	float o = (sin(TIME * 2.3 - p.x * 4.2 + ph) * 0.045 + sin(TIME * 3.7 - p.x * 7.0 + p.y * 2.5 + ph * 1.7) * 0.016) * k;
	o += sin(p.x * 17.0 + p.y * 5.0 - TIME * 3.1 + ph) * 0.0075 * smoothstep(0.05, 0.6, p.x);
	return o + 0.012 * exp(-p.x * 5.0) * sin(p.y * 29.0 + p.x * 9.0) * smoothstep(0.0, 0.1, p.x);
}
void vertex() {
	lp = VERTEX;
	vec2 p = vec2(FLAGZ - VERTEX.z, FLAGTOP - VERTEX.y);
	float o = fly(p);
	float du = (fly(p + vec2(0.01, 0.0)) - o) * 100.0;
	float dv = (fly(p + vec2(0.0, 0.01)) - o) * 100.0;
	VERTEX.x += o;
	VERTEX.y -= p.x * p.x * 0.025;
	NORMAL = normalize(vec3(NORMAL.x, NORMAL.y + NORMAL.x * dv, NORMAL.z + NORMAL.x * du));
	ln = NORMAL;
	VERTEX += NORMAL * grown;
}"""
const FLY_TIME := {"blue": 0.0, "green": 1.9, "red": 3.4, "yellow": 5.2}
static var _fly := {}

# The line round what you're about to become (player.gd _set_hover: its color and width), swinging with the cloth. The usual one stood
# still, and swallowed half the emblem as the cloth swung through it.
const RIM := """
shader_type spatial;
render_mode unshaded, cull_front;
uniform vec3 color : source_color;
varying vec3 lp;
varying vec3 ln;
void vertex() {}
void fragment() { ALBEDO = color; }
"""
const RIM_COLOR := Color(1.0, 0.35, 0.1)


static func _flying(b: String, colour: String) -> Material:
	var key := b + " " + colour
	if not _fly.has(key):
		var m: ShaderMaterial = mat(b).duplicate()
		var sk := "@%d" % int(m.get_shader_parameter("mode"))   # (a cloth's shader draws that cloth only: fine_kit.gd `slim`)
		if not _fly.has(sk):
			_fly[sk] = load("res://scripts/shader_ahead.gd").of(_swung(m.shader.code))
		m.shader = _fly[sk]
		m.set_shader_parameter("ph", FLY_TIME[colour])
		_fly[key] = m
	return _fly[key]


static func rim(colour: String) -> Material:
	var key := "rim " + colour
	if not _fly.has(key):
		if not _fly.has("@rim"):
			_fly["@rim"] = load("res://scripts/shader_ahead.gd").of(_swung(RIM))
		var m := ShaderMaterial.new()
		m.shader = _fly["@rim"]
		m.set_shader_parameter("ph", FLY_TIME[colour])
		m.set_shader_parameter("grown", 0.04)
		m.set_shader_parameter("color", RIM_COLOR)
		_fly[key] = m
	return _fly[key]


# A cloth's shader with FLY in place of its whole vertex(), whatever is in there. (It used to look for that function word for word, and
# when a line was added to it, Dec 24, nothing was swapped any more: every flag stood still. tests/test_models.gd looks now.)
static func _swung(code: String) -> String:
	code = code.replace("\r", "")
	var was := RegEx.create_from_string("(?m)^void vertex\\(\\) ?\\{(.*\\}$|[\\s\\S]*?^\\})").search(code)
	if was == null:
		push_error("finish_banners: no vertex() in the flag's cloth: it would stand still")
		return code
	return code.left(was.get_start()) + FLY.replace("\r", "").replace("FLAGZ", str(FLAG_Z)).replace("FLAGTOP", str(FLAG_TOP)) + code.substr(was.get_end())


static func flag(root: Node3D, id: String) -> void:
	var colour := id.get_slice("_", 1)
	for part: String in ["pole", colour]:
		var made: Array = RM._cached("fb_flag_" + part, func() -> Array:
			var k := {}
			if part == "pole":
				_flagpole(k)
			else:
				_flagcloth(k, colour)
			var out := []
			for b: String in k:
				out.append([b, CP._end(k[b], true)])
			return out)
		for e: Array in made:
			var b: String = e[0]
			var cloth: bool = part != "pole"
			var mi := RM._put(root, e[1], _flying(b, colour) if cloth else mat(b), not b in SOFT and b != "x_rope")
			mi.name = ("Cloth" if b == "x_damask" else "Cloth_" + b) if cloth else "m_" + b
			FK.dress(mi, b)
			if cloth:
				mi.set_meta("no_grime", true)   # (nothing laid over it: a layer lies still, and snow hung in the air where the cloth had been)
				mi.set_meta("outline", rim(colour))


static func _flagpole(k: Dictionary) -> void:
	var at := Vector3(0, 0, FLAG_Z + 0.06)
	var oak := Color(0.46, 0.31, 0.19)
	FK.place(k, Transform3D(Basis(), at), func(kk: Dictionary) -> void:
		var wood := FK.s(kk, "x_wood")
		# a turned foot: a square-edged plinth, a hollow, a round, then the shaft to the top
		FK.turn(wood, FK.curve([[0.0, 0.0, oak.darkened(0.3)], [0.096, 0.0, oak.darkened(0.3), false, true], [0.1, 0.006, oak.darkened(0.1), false, true], [0.1, 0.034, oak, false, true], [0.095, 0.04, oak, false, true]], 1), 20, 0.2)
		FK.turn(wood, FK.curve([[0.095, 0.04, oak], [0.083, 0.05], [0.077, 0.066], [0.079, 0.08, oak, false, true]], 2), 20, 0.3)
		FK.turn(wood, FK.curve([[0.076, 0.128, oak, false, true], [0.072, 0.15], [0.066, 0.18, oak, false, true], [0.074, 0.194], [0.0755, 0.205], [0.074, 0.216], [0.064, 0.23, oak, false, true], [0.061, 0.3], [0.0565, 0.75], [0.0535, 1.2],
				[0.0505, 1.562, oak, false, true]], 2), 20, 0.4)
		# its iron shoe, riveted on
		var ir := FK.s(kk, "x_iron")
		FK.turn(ir, FK.curve([[0.074, 0.078, IRON], [0.083, 0.079, IRON_W, false, true], [0.0855, 0.083, IRON], [0.0845, 0.104], [0.0855, 0.125, IRON_W], [0.083, 0.129, IRON_W, false, true], [0.07, 0.13]], 1), 22, 0.3)
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0
			TS._rivet(ir, Vector3(cos(a) * 0.084, 0.104, sin(a) * 0.084), Vector3(cos(a), 0, sin(a)), 0.0065)
		# a collar under the bud, the bud: gilt, eight-lobed
		FK.turn(FK.s(kk, "x_coin"), FK.curve([[0.045, 1.556, GILT], [0.0565, 1.558, GILT, false, true], [0.059, 1.567], [0.0565, 1.576, GILT, false, true], [0.036, 1.582], [0.03, 1.59, GILT, false, true], [0.045, 1.607], [0.0485, 1.622], [0.036, 1.645],
				[0.014, 1.656], [0.0, 1.665]], 2), 32, 0.2, func(v: float, a: float) -> float: return 1.0 + 0.06 * cos(a * 8.0) * smoothstep(0.42, 0.6, v) * smoothstep(1.0, 0.85, v))
		# the rings the cloth is laced to, the staples they hang in
		for y: float in [0.98, 1.27, 1.53]:
			var ring := []
			for j in 15:
				var a := TAU * j / 14.0
				ring.append(Vector3(cos(a) * 0.06, y + 0.004 * cos(a), sin(a) * 0.06 - 0.003))
			FK.sweep(ir, ring, ring.map(func(_p: Vector3) -> float: return 0.0055), IRON_W, 5, 0.6, Vector3.UP, false)
		# the halyard: down the far side, made fast on a cleat, what is left over hung on it in a coil
		var hemp := Color(0.74, 0.62, 0.42)
		var rope := FK.s(kk, "x_bullion")
		for sx: float in [-1.0, 1.0]:
			cord(rope, [Vector3(0.008 * sx, 1.575, 0.05), Vector3(0.012 * sx, 1.5, 0.057), Vector3(0.01 * sx, 1.0, 0.062), Vector3(0.007 * sx, 0.68, 0.072)], 0.0042, hemp, false, 5)
		var cl := Vector3(0, 0.62, 0.064)
		FK.chunk(ir, cl + Vector3(0, 0, -0.002), Vector3(0.024, 0.05, 0.014), 0.004, IRON, Basis(), 0.4, 2)
		FK.sweep(ir, [cl + Vector3(0.002, 0.062, 0.021), cl + Vector3(0, 0.034, 0.0135), cl + Vector3(0, 0, 0.011), cl + Vector3(0, -0.034, 0.0135), cl + Vector3(0.002, -0.062, 0.021)], [0.0045, 0.0065, 0.0075, 0.0065, 0.0045], IRON, 8, 0.5)
		for i in 3:
			var ring := []
			for j in 13:
				var a := TAU * j / 12.0
				ring.append(cl + Vector3(sin(a * 2.0) * 0.0115, cos(a) * (0.036 + 0.004 * i), 0.016 + 0.004 * i + 0.003 * cos(a * 2.0)))
			cord(rope, ring, 0.0042, hemp, false, 4)
			var loop := []
			var drop := 0.1 + 0.018 * i
			for j in 17:
				var a := TAU * j / 16.0
				var y := -drop + cos(a) * drop
				loop.append(cl + Vector3(sin(a) * (0.03 + 0.004 * i) * (0.55 - 0.45 * cos(a)) + 0.006 * (i - 1), y + 0.02, 0.014 + 0.004 * absf(i - 1.0) - 0.006 * (1.0 - cos(a))))
			cord(rope, loop, 0.0042, hemp.darkened(0.06 * i), false, 4))


static func _oak_leaf(root: Vector2, way: float, len: float, w: float) -> PackedVector2Array:   # (four round lobes a side)
	var d := Vector2.from_angle(way)
	var s := Vector2(-d.y, d.x)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 37:
		var t := i / 36.0
		var body := pow(sin(pow(t, 0.62) * PI * 0.94 + 0.06 * PI * t), 0.75) if i > 0 and i < 36 else 0.0
		var lobe := pow(absf(sin(clampf((t - 0.08) / 0.92, 0.0, 1.0) * PI * 4.0)), 0.55)   # (round lobes, narrow bays between them)
		var hw := w * body * (0.5 + 0.5 * lobe) * smoothstep(0.02, 0.2, t) + 0.0035 * (1.0 - t)
		if t > 0.77:
			hw = w * 0.62 * sqrt(maxf(1.0 - pow((t - 0.86) / 0.14, 2.0), 0.0)) * (1.0 if t > 0.8 else 0.8)
		var p := root + d * len * t
		left.append(p + s * hw)
		if i > 0 and i < 36:
			right.append(p - s * hw)
	right.reverse()
	left.append_array(right)
	return left


static func _flagcloth(k: Dictionary, colour: String) -> void:
	var col: Color = FLAG_COLS[colour]
	var dark := Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, 0.0)
	var fr := 0.042
	var end := func(y: float) -> float: return FLAG_LEN - fr - FLAG_NOTCH * (1.0 - absf(y) / (FLAG_H * 0.5))   # (y from the middle, up)
	var lay_on := func(side: float) -> Callable:
		return func(p: Vector2, up: float) -> Vector3: return Vector3(side * up, FLAG_TOP - FLAG_H * 0.5 + p.y, FLAG_Z - p.x)
	var hh := FLAG_H * 0.5
	var flat: Callable = lay_on.call(1.0)
	# sewn from a field and a border of darker cloth down the hoist and along both edges: [y from, y to, rows, x from, x to, columns, colour]
	var hoist := 0.075
	var bw := 0.052
	for q: Array in [[hh - bw, bw - hh, 10, hoist, 9.0, 24, col], [hh, hh - bw, 1, hoist, 9.0, 24, dark], [bw - hh, -hh, 1, hoist, 9.0, 24, dark], [hh, -hh, 10, 0.0, hoist, 2, dark]]:
		_sheet(FK.s(k, "x_damask"), q[2], q[5], func(i: int, j: int) -> Array:
			var y := lerpf(q[0], q[1], float(i) / q[2])
			var x := lerpf(q[3], minf(q[4], end.call(y)), float(j) / q[5])
			return [flat.call(Vector2(x, y), 0.0), q[6], Vector2(x, y)], Vector3.RIGHT, 0.3)
	for side: float in [-1.0, 1.0]:
		var lay: Callable = lay_on.call(side)
		var out := Vector3(side, 0, 0)
		# a gold cord where they are sewn together
		laid(k, range(11).map(func(i: int) -> Vector2: return Vector2(hoist, lerpf(hh - bw, -hh + bw, i / 10.0))), lay, 0.0036)
		for sy: float in [-1.0, 1.0]:
			laid(k, range(21).map(func(j: int) -> Vector2: return Vector2(lerpf(hoist, float(end.call(hh - bw)), j / 20.0), sy * (hh - bw))), lay, 0.0036)
			# gold lace along the forked end
			var top := Vector2(end.call(hh), sy * hh)
			var fork := Vector2(end.call(0.0), 0.0)
			var len := top.distance_to(fork)
			var inward := Vector2((top - fork).y, -(top - fork).x).normalized()
			inward *= -signf(inward.x)
			_sheet(FK.s(k, "x_galloon"), 8, 2, func(i: int, j: int) -> Array:
				var p := fork.lerp(top, i / 8.0) + Vector2(-0.036 / absf(inward.x), 0.0) * (j / 2.0)
				return [lay.call(p, 0.003), GOLD, Vector2(len * i / 8.0, j - 1.0)], out, 0.4)
		_coarse = 1.5
		_flag_device(k, lay, colour)
		_coarse = 1.0
		# eyelets, worked round in gold
		for y: float in [0.98, 1.27, 1.53]:
			var o := Vector2(0.03, y - FLAG_TOP + hh)
			laid(k, range(8).map(func(j: int) -> Vector2: return o + Vector2.from_angle(TAU * j / 8.0) * 0.0095), lay, 0.0034, GOLD, 0.001, true)
	# a rope round its edge, the fringe on its fork, the ties through its eyelets
	var bul := FK.s(k, "x_bullion")
	for sy: float in [-1.0, 1.0]:
		cord(bul, range(25).map(func(j: int) -> Vector3: return flat.call(Vector2(float(end.call(hh)) * j / 24.0, sy * hh), 0.0)), 0.0048, GOLD, false, 3)
		var n := 25
		for i in n:
			var y := sy * hh * (i + 0.5) / n
			var a: Vector3 = flat.call(Vector2(float(end.call(y)) - 0.003, y), 0.0)
			var l := fr - 0.005 * _h(i, 0.3)
			var lean := Vector3(0.006 * (_h(i, 0.1) - 0.5), 0.007 * (_h(i, 0.7) - 0.5), 0)
			cord(bul, [a, a + Vector3(0, 0, -l * 0.5) + lean * 0.4, a + Vector3(0, 0, -l) + lean], 0.0056, GOLD.darkened(0.16 * _h(i, 0.5)), false, 3, _h(i))
		cord(bul, range(9).map(func(i: int) -> Vector3:
			var y := sy * hh * i / 8.0
			return flat.call(Vector2(float(end.call(y)), y), 0.0)), 0.0052, GOLD, false, 4)
	cord(bul, range(9).map(func(i: int) -> Vector3: return flat.call(Vector2(0.0, lerpf(hh, -hh, i / 8.0)), 0.0)), 0.006, GOLD, false, 5)
	for y: float in [0.98, 1.27, 1.53]:
		for q in 2:
			var ring := []
			for j in 12:
				var a := TAU * j / 12.0
				ring.append(Vector3(sin(a) * 0.0085, y + 0.005 * (q * 2 - 1) + 0.003 * sin(a), FLAG_Z - 0.0085 + cos(a) * 0.0215))
			cord(bul, ring, 0.0034, Color(0.8, 0.7, 0.5), true, 4)


# What each colour carries: a star on wings, a pitchfork on wings, an oak sprig, a sheaf of wheat.
static func _flag_device(k: Dictionary, lay: Callable, colour: String) -> void:
	var c := Vector2(0.57, 0.0)
	match colour:
		"blue": device(k, lay, c, 0.98, false, CREAM, GOLD)
		"red": device(k, lay, c, 0.9, true, MAROON, GOLD)
		"green":
			var leaf := Color(0.93, 0.86, 0.62, 0.15)
			for q: Array in [[Vector2(-0.012, -0.1), PI * 0.5 + 1.02, 0.25, 0.074, 0.0], [Vector2(0.012, -0.1), PI * 0.5 - 1.02, 0.25, 0.074, 0.0], [Vector2(0, -0.09), PI * 0.5, 0.31, 0.088, 0.0045]]:
				var root: Vector2 = c + q[0]
				var d := Vector2.from_angle(q[1])
				var s := Vector2(-d.y, d.x)
				patch(k, _oak_leaf(root, q[1], q[2], q[3]), lay, leaf, d.rotated(0.5), q[4])
				laid(k, [root, root + d * float(q[2]) * 0.45, root + d * float(q[2]) * 0.9], lay, 0.0036, GOLD, float(q[4]) + 0.0035)
				for i in 3:
					for ss: float in [-1.0, 1.0]:   # (a vein into each lobe)
						var a: Vector2 = root + d * float(q[2]) * (0.13 + 0.22 * i)
						laid(k, [a, a + (d * 0.75 + s * ss) * float(q[3]) * (0.55 if i < 2 else 0.4)], lay, 0.0026, GOLD, float(q[4]) + 0.0035)
			for sx: float in [-1.0, 1.0]:   # two acorns on the stalk
				var o := c + Vector2(0.062 * sx, -0.165)
				var tilt := 0.35 * sx
				var nut := PackedVector2Array()
				var cup := PackedVector2Array()
				for i in 12:
					var a := TAU * i / 12.0
					nut.append(o + Vector2(cos(a) * 0.027, sin(a) * 0.04 - 0.012 - (0.008 if i == 9 else 0.0)).rotated(tilt))
				for i in 9:
					var a := PI * i / 8.0
					cup.append(o + Vector2(cos(a) * 0.034, sin(a) * 0.03 + 0.004).rotated(tilt))
				patch(k, nut, lay, GOLD, Vector2(0.3, 0.95), 0.0)
				patch(k, cup, lay, Color(0.5, 0.28, 0.12, 0.2), Vector2(0.95, 0.3), 0.0035)
				laid(k, smooth([o + Vector2(0, 0.034).rotated(tilt), c + Vector2(0.03 * sx, -0.12), c + Vector2(0, -0.095)], 4, false), lay, 0.0052, GOLD, 0.001)
			laid(k, [c + Vector2(0, -0.09), c + Vector2(0.004, -0.15), c + Vector2(-0.006, -0.225)], lay, 0.0064, GOLD, 0.001)
		"yellow":
			var straw := Color(0.42, 0.16, 0.06, 0.15)
			var tie := c + Vector2(0, -0.075)
			for i in 7:   # the stalks: spread at the foot, drawn in by the band, spread again under the ears
				var f := (i - 3) / 3.0
				laid(k, smooth([c + Vector2(f * 0.105, -0.225 + 0.012 * absf(f)), tie + Vector2(f * 0.026, 0), c + Vector2(f * 0.085, 0.045)], 5, false), lay, 0.0056, straw.lightened(0.1 * (i % 2)), 0.0015)
			for q: Array in [[-1.0, 0.0], [1.0, 0.0], [-0.52, 0.002], [0.52, 0.002], [0.0, 0.004]]:
				var f: float = q[0]
				var root := c + Vector2(f * 0.1, 0.03 - 0.035 * absf(f))
				var d := Vector2.from_angle(PI * 0.5 - f * 0.72)
				var s := Vector2(-d.y, d.x)
				var left := PackedVector2Array([root])
				var right := PackedVector2Array()
				for i in 6:   # an ear: grains up both sides, each with its point
					var hw := 0.03 * sin(PI * (0.3 + 0.55 * i / 5.0))
					var y := 0.012 + 0.029 * i
					for e: Array in [[0.55, 0.0], [1.0, 0.012], [1.12, 0.031]]:
						left.append(root + d * (y + float(e[1])) + s * hw * float(e[0]))
						right.append(root + d * (y + float(e[1])) - s * hw * float(e[0]))
				left.append(root + d * 0.215)
				right.reverse()
				left.append_array(right)
				patch(k, left, lay, straw, (d + s * 0.6).normalized(), q[1])
				laid(k, [root, root + d * 0.1, root + d * 0.2], lay, 0.0028, GOLD.lightened(0.15), float(q[1]) + 0.0035)
			patch(k, PackedVector2Array([tie + Vector2(-0.046, -0.02), tie + Vector2(0.046, -0.02), tie + Vector2(0.043, 0.0), tie + Vector2(0.046, 0.02), tie + Vector2(-0.046, 0.02), tie + Vector2(-0.043, 0.0)]), lay, Color(0.62, 0.1, 0.08, 0.2), Vector2(1, 0), 0.008)


# ---------------------------------------------------------------- a baker's apron on its peg

# Both the ones on the bakery's wall (bakery.gd) and the props (sundry_props.gd): they have to be the same thing, or nobody
# could hide among them. Hung as bakery.gd's _apron hung them: `peg` is where the peg leaves the wall, the wall faces +x, x is
# out from it, z across. Drawn by bakery.gd's own "apron" shader (flour, checks, the floury hand) with a little more in it:
# UV in metres; UV2 x what it is (0 plain, 1 butcher stripe, 2 gingham, 3 tape, its stitching either side: UV x across it,
# UV y along; 4 cord; 5 brass), UV2 y which hand + how deep in a fold it lies, 0 to 0.9; COLOR.a flour.

static func apron_code(base: String) -> String:
	var out := base.replace("int hk = int(UV2.y + 0.5);", "int hk = int(UV2.y + 0.02);")
	out = out.replace("	float w = COLOR.a;\n", """	float w = COLOR.a;
	float deep = clamp(fract(UV2.y + 0.02) - 0.02, 0.0, 0.9);
	if (kind == 3) {
		float st = abs(abs(p.x) - 0.7);
		float ax = max(fwidth(p.x), 1e-4);
		float dash = smoothstep(0.32, 0.22, abs(fract(p.y / 0.0055) - 0.5));
		col = mix(col, mix(vec3(0.99, 0.97, 0.92), col * 0.45, step(0.62, dot(col, vec3(0.34)))), (1.0 - smoothstep(0.07, 0.07 + ax, st)) * dash * (1.0 - smoothstep(0.0012, 0.003, fwidth(p.y))));
		col *= 1.0 - 0.18 * smoothstep(0.86, 1.0, abs(p.x));
	} else if (kind == 4) {
		float t = fract(p.x * 2.0 + p.y / 0.011);
		col *= mix(0.9, 0.62 + 0.46 * sqrt(max(sin(t * 3.14159), 0.0)), 1.0 - smoothstep(0.002, 0.006, fwidth(p.y)));
		w *= 0.3;
	} else if (kind == 5) {
		w = 0.0;
	}
""")
	return out.replace("	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));\n", "	col *= 1.0 - 0.62 * deep * vec3(0.86, 1.0, 1.0);\n	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));\n").replace("	ROUGHNESS = 0.93;\n	SPECULAR = 0.2;\n", "	ROUGHNESS = kind == 5 ? 0.32 : 0.93;\n	SPECULAR = kind == 5 ? 0.6 : 0.2;\n	METALLIC = kind == 5 ? 0.45 : 0.0;\n")


# (plain: a coarser grid for its cloth, for a building that counts its triangles; the folds are the same)
static func apron(st: SurfaceTool, peg: Vector3, col: Color, trim: Color, pattern: int, hand: int, ph: float, plain := false) -> void:
	var half := func(y: float) -> float:   # (half its width: the bib, cut away under the arms, the skirt)
		if y > -0.3:
			return lerpf(0.064, 0.078, (-0.07 - y) / 0.23)
		var s := clampf((-0.3 - y) / 0.075, 0.0, 1.0)
		return lerpf(0.078, 0.162, s * s * (3.0 - 2.0 * s)) + 0.012 * clampf((-0.375 - y) / 0.555, 0.0, 1.0)
	# how far out from the wall, and how deep in a fold (0 on a crest): soft folds of unlike widths, growing to the hem
	var hang := func(x: float, y: float) -> Vector2:
		var t := clampf((-0.38 - y) / 0.55, 0.0, 1.0)
		var u := x / 0.17
		var f := 0.5 + 0.5 * sin(u * 11.5 + ph + 0.9 * sin(u * 2.6 + ph * 1.7) + t * 0.7)
		f = lerpf(f, f * f * (3.0 - 2.0 * f), 0.5)
		var under := smoothstep(0.125, 0.095, absf(x)) * smoothstep(-0.43, -0.47, y) * smoothstep(-0.7, -0.64, y)   # (held flatter where the pocket is sewn on)
		var skirt := (0.004 + 0.037 * pow(t, 0.8)) * f * (1.0 - 0.72 * under) * smoothstep(-0.36, -0.41, y)
		var gather := 0.0035 * (0.5 + 0.5 * sin(u * 19.0 + ph)) * smoothstep(-0.375, -0.4, y) * smoothstep(-0.56, -0.41, y) * (1.0 - under)
		var bib := smoothstep(-0.4, -0.3, y) * (0.004 + 0.007 * (0.5 + 0.5 * sin(u * 8.0 + y * 13.0 + ph)) + 0.012 * u * u * smoothstep(-0.3, -0.1, y))
		var rail := 0.03 * smoothstep(-0.66, -0.84, y)   # (out over the bakery's chair rail)
		return Vector2(0.006 + rail + skirt + gather + bib, clampf(pow(1.0 - f, 0.8) * (0.25 + 0.75 * t) * (1.0 - 0.7 * under) * smoothstep(-0.38, -0.46, y) + 0.5 * smoothstep(-0.42, -0.396, y) * smoothstep(-0.36, -0.38, y), 0.0, 0.88))   # (and shaded close under the band)
	var at := func(x: float, y: float, lift := 0.0) -> Vector3:
		var t := clampf((-0.38 - y) / 0.55, 0.0, 1.0)
		var h: Vector2 = hang.call(x, y)
		return peg + Vector3(h.x + lift, y + 0.012 * t * t * (0.5 - h.y), x)
	var flour := func(x: float, y: float) -> float:   # (most where she leans on the bench)
		return clampf(0.26 + 0.6 * exp(-pow((y + 0.6) / 0.17, 2.0)) * (1.0 - 0.5 * absf(x) / 0.17) + 0.12 * (1.0 - float(hang.call(x, y).y)), 0.12, 1.0)
	# a grid of [place, uv, uv2, colour], drawn both sides, its front to `outs` (one for all of it, or one a row)
	var grid := func(rows: int, cols: int, get: Callable, outs) -> void:
		st.set_smooth_group(0)
		for i in rows:
			var out: Vector3 = outs[i] if outs is Array else outs
			for j in cols:
				var q := [get.call(i, j), get.call(i, j + 1), get.call(i + 1, j + 1), get.call(i + 1, j)]
				for tri: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
					var o: Vector3 = tri[0][0]
					var n := ((tri[1][0] as Vector3) - o).cross((tri[2][0] as Vector3) - o)
					if n.length() < 1e-9:
						continue
					for e: Array in ([tri[0], tri[2], tri[1]] if n.dot(out) > 0.0 else tri):
						st.set_color(e[3])
						st.set_uv(e[1])
						st.set_uv2(e[2])
						st.add_vertex(e[0])
	# a tape along pts (its face to outs[i]), w wide, stitched down both edges; folded: its edges turned back
	var tape := func(pts: Array, outs: Array, w: float, c: Color, kind := 3.0, fl := 0.3, forked := false) -> void:
		var run := [0.0]
		for i in range(1, pts.size()):
			run.append(float(run[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
		var m := pts.size() - 1
		grid.call(m, 2, func(i: int, j: int) -> Array:
			var t := ((pts[mini(i + 1, m)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var side := t.cross(outs[i] as Vector3).normalized()
			var v := j - 1.0
			var e := t * (-0.014 * (1.0 - absf(v)) if forked and i == m else 0.0)
			return [(pts[i] as Vector3) + side * v * w * 0.5 + e - (outs[i] as Vector3) * 0.0016 * absf(v) * absf(v), Vector2(v, run[i]), Vector2(kind, 0.0), Color(c.r, c.g, c.b, fl)], outs)
	# a round cord along pts
	var piping := func(pts: Array, r: float, c: Color, closed := false) -> void:
		var m := pts.size()
		var along := [0.0]
		for i in range(1, m + 1):
			along.append(float(along[i - 1]) + (pts[i % m] as Vector3).distance_to(pts[i - 1]))
		for side: int in 2:   # (its front half: the other lies on the cloth)
			var faces := []
			for i in m:
				var t := ((pts[(i + 1) % m if closed else mini(i + 1, m - 1)] as Vector3) - (pts[posmod(i - 1, m) if closed else maxi(i - 1, 0)] as Vector3)).normalized()
				faces.append(Vector3.RIGHT * cos(PI * 0.5 * (side - 0.5)) + t.cross(Vector3.RIGHT).normalized() * sin(PI * 0.5 * (side - 0.5)))
			grid.call(m if closed else m - 1, 1, func(i: int, j: int) -> Array:
				var t := ((pts[(i + 1) % m if closed else mini(i + 1, m - 1)] as Vector3) - (pts[posmod(i - 1, m) if closed else maxi(i - 1, 0)] as Vector3)).normalized()
				var sd := t.cross(Vector3.RIGHT).normalized()
				var a := PI * 0.5 * (side + j - 1)
				return [(pts[i % m] as Vector3) + (Vector3.RIGHT * cos(a) + sd * sin(a)) * r, Vector2((side + j) / 4.0, along[i]), Vector2(4, 0), Color(c.r, c.g, c.b, 0.2)], faces)

	# the cloth
	var top := -0.07
	var foot := -0.93
	var rows_n := 16 if plain else 20   # (16: a row where each of the side tape's points lies)
	var cols_h := 8 if plain else 13
	grid.call(rows_n, cols_h * 2, func(i: int, j: int) -> Array:
		var y := lerpf(top, foot, float(i) / rows_n)
		var x := float(half.call(y)) * (float(j) / cols_h - 1.0)
		return [at.call(x, y), Vector2(x, -y), Vector2(pattern, hand + float(hang.call(x, y).y)), Color(col.r, col.g, col.b, flour.call(x, y))], Vector3.RIGHT)
	# bound down both sides and over the top with the other cloth
	for sx: float in [-1.0, 1.0]:
		var pts := []
		for i in 17:
			var y := lerpf(top, foot, i / 16.0)
			pts.append(at.call(sx * (float(half.call(y)) - 0.0045), y, 0.0016))
		tape.call(pts, pts.map(func(_p: Vector3) -> Vector3: return Vector3.RIGHT), 0.0115, trim)
	var lip := range(7).map(func(i: int) -> Vector3: return at.call(0.066 * (i / 3.0 - 1.0), top - 0.0055, 0.0026))
	tape.call(lip, lip.map(func(_p: Vector3) -> Vector3: return Vector3.RIGHT), 0.0145, trim)
	# the frill: pleated on under the hem, its edge corded
	var hw: float = half.call(foot)
	var pleats := 17.0
	var frill := func(x01: float, v: float) -> Array:   # (x01 -1..1 across, v 0 at the seam, 1 at its edge)
		var x := x01 * hw * (1.0 + 0.05 * v)
		var p: Vector3 = at.call(clampf(x, -hw, hw), foot)
		var w := cos(x01 * PI * pleats + 0.6 * sin(x01 * 7.0 + ph))
		return [Vector3(p.x + (0.0015 + 0.0085 * v) * (w * 0.5 + 0.5), p.y - 0.081 * v + 0.0045 * v * w, peg.z + x + 0.003 * v * sin(x01 * PI * pleats)), minf((0.5 - 0.5 * w) * (0.45 + 0.4 * v) + 0.3 * (1.0 - v), 0.88)]
	var deep := 1 if plain else 2   # (the pleats run straight from seam to edge)
	grid.call(deep, 68, func(i: int, j: int) -> Array:
		var q: Array = frill.call(j / 34.0 - 1.0, float(i) / deep)
		return [q[0], Vector2(j * 0.0051, 0.93 + 0.081 * i / deep), Vector2(0, q[1]), Color(trim.r, trim.g, trim.b, 0.4)], Vector3.RIGHT)
	piping.call(range(69).map(func(j: int) -> Vector3: return frill.call(j / 34.0 - 1.0, 1.0)[0]), 0.0017, col if pattern == 1 else trim.darkened(0.2))
	var seam := range(19).map(func(i: int) -> Vector3: return at.call(hw * (i / 9.0 - 1.0), foot + 0.002, 0.0048))
	tape.call(seam, seam.map(func(_p: Vector3) -> Vector3: return Vector3.RIGHT), 0.011, trim)
	# the waistband, its ends drawn out into ties that hang at the sides, each cut to a fork
	var ww: float = half.call(-0.378)
	var band := range(15).map(func(i: int) -> Vector3: return at.call(ww * (i / 7.0 - 1.0), -0.378, 0.0075))
	tape.call(band, band.map(func(_p: Vector3) -> Vector3: return Vector3.RIGHT), 0.032, trim)
	for sx: float in [-1.0, 1.0]:
		var line := []
		var outs := []
		var len := 0.43 if sx < 0.0 else 0.37
		for i in 12:
			var f := i / 11.0
			var y := -0.378 - len * f
			var x := sx * (ww + 0.006 - 0.02 * smoothstep(0.0, 0.3, f) + 0.007 * sin(f * 8.0 + ph * sx))
			line.append(at.call(x, y, 0.0095 + 0.003 * sin(f * 6.0 + ph)))
			outs.append(Vector3(1.0, 0.0, sx * (0.4 * sin(f * 5.0 + ph) * smoothstep(0.05, 0.35, f))).normalized())
		tape.call(line, outs, 0.024, trim, 3.0, 0.3, true)
		# where a tie is sewn to the band: a square of stitching, a button
		var c: Vector3 = at.call(sx * (ww - 0.012), -0.378, 0.0092)
		grid.call(2, 8, func(i: int, j: int) -> Array:
			var a := TAU * j / 8.0
			var r: float = [0.0, 0.0062, 0.0075][i]
			return [c + Vector3([0.0022, 0.0026, -0.001][i], cos(a) * r, sin(a) * r), Vector2.ZERO, Vector2(5, 0.0 if i else 0.35), Color(0.9, 0.7, 0.32, 0.0)], Vector3.RIGHT)
	# the pocket: round-cornered, corded, its mouth bound and gaping a little; a stitched line makes two of it
	var pw := 0.1
	var py := -0.468
	var ph2 := 0.168
	var pocket := func(u: float, v: float) -> Vector2:   # (u -1..1, v 0 mouth to 1 foot, on the apron)
		var cut := smoothstep(0.72, 1.0, v)
		return Vector2(u * (pw - 0.026 * cut * cut), py - ph2 * v + 0.012 * cut * u * u)
	var sewn := func(u: float, v: float, lift := 0.0) -> Vector3:
		var q: Vector2 = pocket.call(u, v)
		var gape := 0.009 * (1.0 - smoothstep(0.0, 0.45, v)) * (1.0 - u * u) * (0.55 + 0.45 * absf(sin(u * PI)))
		return at.call(q.x, q.y, 0.0042 + gape + lift)
	grid.call(6, 12, func(i: int, j: int) -> Array:
		var u := j / 6.0 - 1.0
		var q: Vector2 = pocket.call(u, i / 6.0)
		return [sewn.call(u, i / 6.0), Vector2(q.x, -q.y), Vector2(0, 0.25 * exp(-pow(u / 0.09, 2.0)) + 0.5 * float(hang.call(q.x, q.y).y)), Color(trim.r, trim.g, trim.b, 0.7 * float(flour.call(q.x, q.y)))], Vector3.RIGHT)
	var rim := []
	for i in 7:
		rim.append(sewn.call(-1.0, i / 6.0, 0.0008))
	for j in range(1, 12):
		rim.append(sewn.call(j / 6.0 - 1.0, 1.0, 0.0008))
	for i in range(6, -1, -1):
		rim.append(sewn.call(1.0, i / 6.0, 0.0008))
	var cord_col := col if pattern == 1 else col.darkened(0.12)
	piping.call(rim, 0.0022, cord_col)
	var mouth := range(13).map(func(j: int) -> Vector3: return sewn.call(j / 6.0 - 1.0, 0.045, 0.0022))
	tape.call(mouth, mouth.map(func(_p: Vector3) -> Vector3: return Vector3.RIGHT), 0.019, cord_col)
	var split := range(7).map(func(i: int) -> Vector3: return sewn.call(0.0, 0.12 + 0.88 * i / 6.0, 0.001))
	tape.call(split, split.map(func(_p: Vector3) -> Vector3: return Vector3.RIGHT), 0.006, trim)
	# a heart sewn on the bib
	var heart := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0
		heart.append(Vector2(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) * 0.00165)
	var hc := Vector2(0, -0.185)
	grid.call(2, 22, func(i: int, j: int) -> Array:
		var p: Vector2 = hc + heart[j % 22] * [0.0, 0.7, 1.0][i]
		return [at.call(p.x, p.y, [0.0042, 0.0038, 0.0016][i]), p, Vector2(0, 0), Color(trim.r, trim.g, trim.b, 0.25)], Vector3.RIGHT)
	piping.call(range(22).map(func(j: int) -> Vector3: return at.call(hc.x + heart[j].x, hc.y + heart[j].y, 0.0022)), 0.0016, trim.darkened(0.22) if pattern == 1 else col.darkened(0.25), true)
	# the neck strap: up from a brass ring at each corner of the bib and over the peg
	var strap := []
	var faces := []
	var path := [at.call(-0.054, -0.082, 0.003), peg + Vector3(0.026, -0.052, -0.041), peg + Vector3(0.036, -0.012, -0.0205), peg + Vector3(0.043, 0.0085, -0.007), peg + Vector3(0.043, 0.0085, 0.007), peg + Vector3(0.036, -0.012, 0.0205), peg + Vector3(0.026, -0.052, 0.041), at.call(0.054, -0.082, 0.003)]
	for i in 7:
		for s in 3:
			var t := s / 3.0
			var p0: Vector3 = path[maxi(i - 1, 0)]
			var p1: Vector3 = path[i]
			strap.append(p1.cubic_interpolate(path[i + 1], p0, path[mini(i + 2, 7)], t))
	strap.append(path[7])
	for i in strap.size():
		var over := smoothstep(-0.05, 0.004, (strap[i] as Vector3).y - peg.y)
		faces.append(Vector3(1.0 - over * 0.86, over, 0).normalized())
	tape.call(strap, faces, 0.018, trim if pattern == 2 else col.lightened(0.08))
	for sx: float in [-1.0, 1.0]:
		var c: Vector3 = at.call(sx * 0.054, -0.083, 0.0062)
		var ring := range(12).map(func(i: int) -> Vector3: return c + Vector3(0, cos(TAU * i / 12.0) * 0.0085, sin(TAU * i / 12.0) * 0.0115))
		for side: int in [0, 1]:   # (the side one sees)
			grid.call(12, 1, func(i: int, j: int) -> Array:
				var o := ((ring[i % 12] as Vector3) - c).normalized()
				var a := TAU * (side + j) / 4.0
				return [(ring[i % 12] as Vector3) + (o * cos(a) + Vector3.RIGHT * sin(a)) * 0.0019, Vector2.ZERO, Vector2(5, 0.0), Color(0.9, 0.7, 0.32, 0.0)], range(12).map(func(i: int) -> Vector3: return ((ring[i] as Vector3) - c).normalized() * cos(TAU * (side + 0.5) / 4.0) + Vector3.RIGHT * sin(TAU * (side + 0.5) / 4.0)))
