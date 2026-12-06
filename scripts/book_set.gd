# Books: the furniture set's "Book set" (five standing, the last leaning on its neighbour) and "Book single",
# built here from scratch (Ted, Dec 6: the books clipped into each other, and the gold lines across each spine
# were straight strips floating over a round spine).
# A book is a case and a page block. The case is ONE extruded outline (both boards and the rounded spine,
# capped top and bottom), so nothing overlaps. The boards stand a few millimetres proud of the pages at the top,
# bottom and fore-edge, as on a real hardback. The page block's faces carry fine page lines (PAPER_SHADER, UV.x =
# metres across the block). Gilt rules and the title label are thin shells laid ON the spine's own curve, ending
# where the spine meets the boards. The leaning book stands on its lower corner with its top corner against its
# neighbour, worked out exactly, so they touch and never cross.
# Same sizes as the catalog (book_set 0.58 x 0.38 x 0.27, book_single 0.2 x 0.38 x 0.27).
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")

const ARC := 10        # segments round a spine
const BOARD := 0.006   # board and spine thickness
const SQUARE := 0.005  # how far the boards stand proud of the pages
const GAP := 0.003     # between two standing books
const LEAN := 0.2      # the last book's lean (radians)

const PAPER_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform vec3 paper : source_color = vec3(0.93, 0.89, 0.79);
void fragment() {
	// UV.x: metres across the block; one page every 0.8 mm, softened where they are smaller than a pixel.
	float u = UV.x / 0.0008;
	float w = fwidth(u);
	float line = smoothstep(0.5 - w, 0.5 + w, abs(fract(u) - 0.5) * 2.0);
	float fade = clamp(w * 1.5, 0.0, 1.0);
	float shade = mix(0.82 + 0.18 * line, 0.9, fade);
	ALBEDO = paper * COLOR.rgb * shade;
	ROUGHNESS = 0.92;
}
"""

static var _paper_mat: ShaderMaterial


static func _materials() -> Dictionary:
	if _paper_mat == null:
		var sh := Shader.new()
		sh.code = PAPER_SHADER
		_paper_mat = ShaderMaterial.new()
		_paper_mat.shader = sh
	return {"Cloth": CP._vmat("cloth", 0.9), "Pages": _paper_mat, "Gilt": RM._paint(Color.WHITE, 0.32, 0.45)}


static func make(root: Node3D, id: String) -> void:
	var parts: Array = RM._cached("book_" + id, func() -> Array:
		var k := {"Cloth": CP._begin(), "Pages": CP._begin(), "Gilt": CP._begin()}
		if id == "furniture/book_single":
			_book(k, Transform3D(), 0.2, 0.38, 0.265, Color(0.42, 0.12, 0.1), 0)
		else:
			_five(k)
		var out := []
		for m in ["Cloth", "Pages", "Gilt"]:
			out.append([m, _commit(k[m])])
		return out)
	var mats := _materials()
	for p in parts:
		var mi := RM._put(root, p[1], mats[p[0]])
		mi.name = p[0]   # (the same name on every copy)


static func _commit(st: SurfaceTool) -> ArrayMesh:
	return st.commit()


# Five books side by side along x, spines to the front (+z), the last one leaning back onto the fourth.
static func _five(k: Dictionary) -> void:
	var widths := [0.1, 0.12, 0.08, 0.11, 0.09]
	var heights := [0.34, 0.38, 0.3, 0.36, 0.33]
	var cols := [Color(0.62, 0.15, 0.13), Color(0.16, 0.3, 0.52), Color(0.2, 0.42, 0.24), Color(0.5, 0.3, 0.14), Color(0.4, 0.22, 0.48)]
	var x := -0.29
	for i in 4:
		var w: float = widths[i]
		_book(k, Transform3D(Basis(), Vector3(x + w * 0.5, 0, 0)), w, heights[i], 0.255, cols[i], i)
		x += w + GAP
	# The leaner pivots on its bottom corner nearest the others; its face meets the neighbour's top corner, or its
	# own top corner meets the neighbour's side, whichever comes first.
	var xn := x - GAP
	var hn: float = heights[3]
	var w4: float = widths[4]
	var h4: float = heights[4]
	var px := xn + minf(hn * tan(LEAN), h4 * sin(LEAN)) + 0.001
	var b := Basis(Vector3.BACK, LEAN)
	var o := Vector3(px, 0, 0) - b * Vector3(-w4 * 0.5, 0, 0)
	_book(k, Transform3D(b, o), w4, h4, 0.255, cols[4], 4)


# One book standing on its tail, spine to +z, centred on x and z, its foot at y = 0 (before `xf`).
static func _book(k: Dictionary, xf: Transform3D, t: float, h: float, d: float, col: Color, n: int) -> void:
	var a := t * 0.5
	var bulge := minf(t * 0.3, 0.022)
	var zs := d * 0.5 - bulge   # where the spine's curve starts
	var cl: SurfaceTool = k["Cloth"]
	# The case: one outline, outside then back along the inside.
	var outer := PackedVector2Array([Vector2(-a, -d * 0.5)])
	for i in ARC + 1:
		var ang := PI - PI * i / ARC
		outer.append(Vector2(a * cos(ang), zs + bulge * sin(ang)))
	outer.append(Vector2(a, -d * 0.5))
	var ia := a - BOARD
	var ib := bulge - BOARD
	var inner := PackedVector2Array([Vector2(ia, -d * 0.5)])
	for i in ARC + 1:
		var ang := PI * i / ARC
		inner.append(Vector2(ia * cos(ang), zs + ib * sin(ang)))
	inner.append(Vector2(-ia, -d * 0.5))
	var ring := outer + inner
	# Bands up the height: which colour the SPINE is between these heights (the boards stay plain).
	var label_lo := h * (0.56 + 0.04 * float(n % 2))
	var label_hi := label_lo + h * 0.14
	var label_col := col.darkened(0.55) if n % 2 == 0 else Color(0.85, 0.78, 0.6)
	var ys := [0.0, label_lo, label_hi, h]
	var bands := [col, label_col, col]
	for j in 3:
		_wall(cl, xf, ring, a, bulge, ys[j], ys[j + 1], col, bands[j])
	_cap(cl, xf, ring, 0.0, col.darkened(0.1), -1.0)
	_cap(cl, xf, ring, h, col.darkened(0.1), 1.0)
	# The page block: back of it set in from the fore-edge, front following the spine's inside curve.
	var pa := ia - 0.0008
	var pages := PackedVector2Array([Vector2(-pa, -d * 0.5 + SQUARE), Vector2(pa, -d * 0.5 + SQUARE)])
	for i in ARC + 1:
		var ang := PI * i / ARC
		pages.append(Vector2(pa * cos(ang), zs + (ib - 0.001) * sin(ang)))
	_block(k["Pages"], xf, pages, SQUARE, h - SQUARE, pa)
	# Gilt: a pair of rules near the head and the tail, and one either side of the label.
	var g: SurfaceTool = k["Gilt"]
	for y0: float in [h * 0.055, h * 0.075, h - h * 0.075 - 0.005, h - h * 0.055 - 0.005, label_lo - 0.009, label_hi + 0.004]:
		_shell(g, xf, a, bulge, zs, y0, y0 + 0.005, 0.0016, Color(0.95, 0.76, 0.34))


# Which way is out from the edge p -> q of a closed outline.
static func _out(ring: PackedVector2Array, p: Vector2, q: Vector2) -> Vector3:
	var e := (q - p).normalized()
	var n := Vector2(e.y, -e.x)
	if Geometry2D.is_point_in_polygon((p + q) * 0.5 + n * 0.0002, ring):
		n = -n
	return Vector3(n.x, 0, n.y)


# Outward on the spine's ellipse at angle `ang` (PI = the left board's side, 0 = the right's).
static func _ell(a: float, bulge: float, ang: float) -> Vector3:
	return Vector3(bulge * cos(ang), 0, a * sin(ang)).normalized()


# The case's sides: every edge of the closed outline pushed up from y0 to y1. The outline's points 1 .. ARC + 1
# are the spine's curve: those edges are smooth-shaded and take `spine_col`.
static func _wall(st: SurfaceTool, xf: Transform3D, ring: PackedVector2Array, a: float, bulge: float, y0: float, y1: float, col: Color, spine_col: Color) -> void:
	var c := ring.size()
	for i in c:
		var p := ring[i]
		var q := ring[(i + 1) % c]
		var on_spine := i >= 1 and i <= ARC
		var np := _out(ring, p, q)
		var nq := np
		if on_spine:
			np = _ell(a, bulge, PI - PI * (i - 1) / ARC)
			nq = _ell(a, bulge, PI - PI * i / ARC)
		_quad(st, xf, Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), np, nq,
				spine_col if on_spine else col)


# A quad p0 p1 (bottom) p2 p3 (top), normals per side, wound to face its normal; u = UV.x at each corner.
static func _quad(st: SurfaceTool, xf: Transform3D, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n0: Vector3, n1: Vector3, col: Color, u := Vector4(0, 0, 0, 0)) -> void:
	var pts := [p0, p1, p2, p3]
	var ns := [n0, n1, n1, n0]
	var us := [u.x, u.y, u.z, u.w]
	var face := (p1 - p0).cross(p3 - p0)
	var order := [0, 2, 1, 0, 3, 2] if face.dot(n0 + n1) > 0.0 else [0, 1, 2, 0, 2, 3]
	for o: int in order:
		st.set_color(col)
		st.set_normal((xf.basis * (ns[o] as Vector3)).normalized())
		st.set_uv(Vector2(us[o], 0.0))
		st.add_vertex(xf * (pts[o] as Vector3))


static func _tri(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3, col: Color, u := Vector3.ZERO) -> void:
	var flip := (b - a).cross(c - a).dot(nrm) > 0.0
	var pts := [a, c, b] if flip else [a, b, c]
	var us := [u.x, u.z, u.y] if flip else [u.x, u.y, u.z]
	for j in 3:
		st.set_color(col)
		st.set_normal((xf.basis * nrm).normalized())
		st.set_uv(Vector2(us[j], 0.0))
		st.add_vertex(xf * (pts[j] as Vector3))


# The case's top or bottom: the U-shaped outline, triangulated.
static func _cap(st: SurfaceTool, xf: Transform3D, ring: PackedVector2Array, y: float, col: Color, up: float) -> void:
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		var a := ring[idx[i]]
		var b := ring[idx[i + 1]]
		var c := ring[idx[i + 2]]
		_tri(st, xf, Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), Vector3(0, up, 0), col)


# The page block: a convex outline from y0 to y1, page lines across x (UV.x = metres from one board).
static func _block(st: SurfaceTool, xf: Transform3D, ring: PackedVector2Array, y0: float, y1: float, half: float) -> void:
	var c := ring.size()
	var cream := Color(1, 1, 1)
	for i in c:
		var p := ring[i]
		var q := ring[(i + 1) % c]
		var nrm := _out(ring, p, q)
		_quad(st, xf, Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), nrm, nrm,
				cream, Vector4(p.x + half, q.x + half, q.x + half, p.x + half))
	var mid := Vector2.ZERO
	for p in ring:
		mid += p
	mid /= c
	for y: float in [y0, y1]:
		var up := 1.0 if y == y1 else -1.0
		for i in c:
			var p := ring[i]
			var q := ring[(i + 1) % c]
			_tri(st, xf, Vector3(mid.x, y, mid.y), Vector3(p.x, y, p.y), Vector3(q.x, y, q.y), Vector3(0, up, 0), cream,
					Vector3(mid.x + half, p.x + half, q.x + half))


# A gilt rule: a thin shell on the spine's curve from y0 to y1, `e` thick in the middle and a quarter of that
# where the spine meets the boards. Outside, top, bottom and both ends: every face drawn.
static func _shell(st: SurfaceTool, xf: Transform3D, a: float, bulge: float, zs: float, y0: float, y1: float, e: float, col: Color) -> void:
	var o := PackedVector2Array()
	var inn := PackedVector2Array()
	var ns := []
	for i in ARC + 1:
		var ang := PI - PI * i / ARC
		var p := Vector2(a * cos(ang), zs + bulge * sin(ang))
		var n := _ell(a, bulge, ang)
		var f := e * (0.25 + 0.75 * sqrt(maxf(sin(ang), 0.0)))
		inn.append(p)
		o.append(p + Vector2(n.x, n.z) * f)
		ns.append(n)
	var edge := col.darkened(0.12)
	for i in ARC:
		var p := o[i]
		var q := o[i + 1]
		_quad(st, xf, Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), ns[i], ns[i + 1], col)
		for y: float in [y0, y1]:
			var up := Vector3(0, 1 if y == y1 else -1, 0)
			var pi_ := inn[i]
			var qi := inn[i + 1]
			_tri(st, xf, Vector3(pi_.x, y, pi_.y), Vector3(qi.x, y, qi.y), Vector3(q.x, y, q.y), up, edge)
			_tri(st, xf, Vector3(pi_.x, y, pi_.y), Vector3(q.x, y, q.y), Vector3(p.x, y, p.y), up, edge)
	for j: int in [0, ARC]:   # the two ends, facing along the board
		var side := Vector3(0, 0, -1)   # (at the ends the shell stands out sideways: its end faces the fore-edge)
		var p := inn[j]
		var q := o[j]
		_quad(st, xf, Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), side, side, edge)
