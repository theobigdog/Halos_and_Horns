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


# Where the i-th of a spine's points stands round it. (A coarse spine's middle point is a hair off centre: with an edge
# exactly down the middle, test_faces' rays along it slipped between the two facets.)
static func _turn(i: int, arc: int) -> float:
	var ang := PI - PI * i / arc
	return ang if arc == ARC else ang + 0.06 * sin(ang)


# A book for a crowded shelf (bookshelves.gd, Dec 20): the same book for a quarter of the triangles. Its spine has `arc`
# facets, and it carries what its look asks for:
#   "label" a Color: a title label; "rules" how many gilt rules (0, 1 a pair at the label's edges, 2 at head and tail);
#   "cords" how many raised bands across the spine (in its own leather); "metal" the rules' colour
static func shelved(k: Dictionary, xf: Transform3D, t: float, h: float, d: float, col: Color, look := {}, arc := 4) -> void:
	var a := t * 0.5
	var bulge := minf(t * float(look.get("round", 0.3)), 0.018)
	var zs := d * 0.5 - bulge
	var cl: SurfaceTool = k["Cloth"]
	var ring := PackedVector2Array([Vector2(-a, -d * 0.5)])
	for i in arc + 1:
		var ang := _turn(i, arc)
		ring.append(Vector2(a * cos(ang), zs + bulge * sin(ang)))
	ring.append(Vector2(a, -d * 0.5))
	var b := minf(BOARD, t * 0.16)
	ring.append(Vector2(a - b, -d * 0.5))
	ring.append(Vector2(a - b, zs))
	ring.append(Vector2(b - a, zs))
	ring.append(Vector2(b - a, -d * 0.5))
	var lo := h * float(look.get("at", 0.6))
	var hi := lo + h * float(look.get("tall", 0.15))
	if look.has("label"):
		_wall(cl, xf, ring, a, bulge, 0.0, lo, col, col, arc)
		_wall(cl, xf, ring, a, bulge, lo, hi, col, look["label"], arc)
		_wall(cl, xf, ring, a, bulge, hi, h, col, col, arc)
	else:
		_wall(cl, xf, ring, a, bulge, 0.0, h, col, col, arc)
	_cap(cl, xf, ring, 0.0, col.darkened(0.1), -1.0)
	_cap(cl, xf, ring, h, col.darkened(0.1), 1.0)
	var pa := a - b - 0.0006
	_block(k["Pages"], xf, PackedVector2Array([Vector2(-pa, -d * 0.5 + SQUARE), Vector2(pa, -d * 0.5 + SQUARE), Vector2(pa, zs - 0.0006), Vector2(-pa, zs - 0.0006)]), SQUARE, h - SQUARE, pa)
	var ys := []
	var rules: int = look.get("rules", 0)
	if rules == 1:
		ys = [lo - 0.007, hi + 0.003]
	elif rules >= 2:
		ys = [h * 0.07, h * 0.93 - 0.004]
	for y: float in ys:
		_shell(k["Gilt"], xf, a, bulge, zs, y, y + 0.004, 0.0014, look.get("metal", Color(0.95, 0.76, 0.34)), arc, 0.0006)
	var cords: int = look.get("cords", 0)
	for i in cords:
		var y := h * (0.14 + 0.72 * i / maxf(cords - 1, 1.0))
		_shell(cl, xf, a, bulge, zs, y, y + 0.007, 0.0035, col.lightened(0.05), arc, 0.0006)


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
static func _wall(st: SurfaceTool, xf: Transform3D, ring: PackedVector2Array, a: float, bulge: float, y0: float, y1: float, col: Color, spine_col: Color, arc := ARC) -> void:
	var c := ring.size()
	for i in c:
		var p := ring[i]
		var q := ring[(i + 1) % c]
		var on_spine := i >= 1 and i <= arc
		var np := _out(ring, p, q)
		var nq := np
		if on_spine:
			np = _ell(a, bulge, _turn(i - 1, arc))
			nq = _ell(a, bulge, _turn(i, arc))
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
static func _shell(st: SurfaceTool, xf: Transform3D, a: float, bulge: float, zs: float, y0: float, y1: float, e: float, col: Color, arc := ARC, sink := 0.0) -> void:
	var o := PackedVector2Array()
	var inn := PackedVector2Array()
	var ns := []
	for i in arc + 1:
		var ang := _turn(i, arc)
		var p := Vector2(a * cos(ang), zs + bulge * sin(ang))
		var n := _ell(a, bulge, ang)
		var f := e * (0.25 + 0.75 * sqrt(maxf(sin(ang), 0.0)))
		inn.append(p - Vector2(n.x, n.z) * sink)   # (sink: its open back that far inside the spine)
		o.append(p + Vector2(n.x, n.z) * f)
		ns.append(n)
	var edge := col.darkened(0.12)
	for i in arc:
		var p := o[i]
		var q := o[i + 1]
		_quad(st, xf, Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), ns[i], ns[i + 1], col)
		for y: float in [y0, y1]:
			var up := Vector3(0, 1 if y == y1 else -1, 0)
			var pi_ := inn[i]
			var qi := inn[i + 1]
			_tri(st, xf, Vector3(pi_.x, y, pi_.y), Vector3(qi.x, y, qi.y), Vector3(q.x, y, q.y), up, edge)
			_tri(st, xf, Vector3(pi_.x, y, pi_.y), Vector3(q.x, y, q.y), Vector3(p.x, y, p.y), up, edge)
	for j: int in [0, arc]:   # the two ends, facing along the board
		var side := Vector3(0, 0, -1)   # (at the ends the shell stands out sideways: its end faces the fore-edge)
		var p := inn[j]
		var q := o[j]
		_quad(st, xf, Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), side, side, edge)
