# The pen the pieces of office_pieces.gd are drawn with: yard_sale_pen.gd's (boards, tubes, turned things, lettering), with the large surfaces of
# office_shaders.gd beside it, each a mesh surface of its own, and panes that are solid but looked through. No random numbers but its own seeds.
extends "res://scripts/yard_sale_pen.gd"

const OS_ := preload("res://scripts/office_shaders.gd")

var big := {}        # name in office_shaders.gd -> Buf
var panes := []      # what is solid of the glass: [shape, place]


func surf(b: String) -> Buf:
	if not big.has(b):
		big[b] = Buf.new()
	return big[b]


# A flat four-sided face, from corner p along ex and ey, seen from the side `out`; UV in meters from uv0, along ex and ey.
func face(b: String, p: Vector3, ex: Vector3, ey: Vector3, out: Vector3, col: Color, uv0 := Vector2.ZERO) -> void:
	var f := surf(b)
	var ids := []
	var l := Vector2(ex.length(), ey.length())
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		ids.append(f.add(at * (p + ex * q.x + ey * q.y), (at.basis * out).normalized(), col, uv0 + q * l, Vector2.ZERO))
	f.quad(ids[0], ids[1], ids[2], ids[3])


# An upright rectangle facing +z (out = 1) or -z, less `holes` ([x0, x1, y0, y1], ...); UV is the place on it.
func upright(b: String, x0: float, x1: float, y0: float, y1: float, z: float, col: Color, holes := [], out := 1.0) -> void:
	for r: Array in cut(x0, x1, y0, y1, holes):
		face(b, Vector3(r[0], r[2], z), Vector3(r[1] - r[0], 0, 0), Vector3(0, r[3] - r[2], 0), Vector3(0, 0, out), col, Vector2(r[0], r[2]))


# A level one, facing up (out = 1) or down; UV is x and z.
func level(b: String, x0: float, x1: float, z0: float, z1: float, y: float, col: Color, holes := [], out := 1.0) -> void:
	for r: Array in cut(x0, x1, z0, z1, holes):
		face(b, Vector3(r[0], y, r[2]), Vector3(r[1] - r[0], 0, 0), Vector3(0, 0, r[3] - r[2]), Vector3(0, out, 0), col, Vector2(r[0], r[2]))


# A straight strip of any outline (points in y and z, x along it), from x0 to x1: skirtings, rails, frames, with its two ends.
func strip(prof: Array, x0: float, x1: float, col: Color, sub: int, b := Basis(), c := Vector3.ZERO) -> void:
	var id := Vector2(sub, num())
	var xf := at * Transform3D(b, c)
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		var o := (q - p).orthogonal()                               # (points are [y, z]; going up the front of a thing, the outside is +z)
		var n := Vector3(0, -o.x, -o.y).normalized()
		var ids := []
		for e: Array in [[x0, p], [x1, p], [x1, q], [x0, q]]:
			ids.append(solid.add(xf * Vector3(e[0], e[1].x, e[1].y), (xf.basis * n).normalized(), col, Vector2(e[0], e[1].x + e[1].y), id))
		solid.quad(ids[0], ids[1], ids[2], ids[3])
	for sg: float in [-1.0, 1.0]:
		var ends := []                                             # (a fan from its inner corner: at the first point's height, on the last one's wall)
		var corner := Vector2(prof[0].x, prof[-1].y)
		for p: Vector2 in ([] if corner.is_equal_approx(prof[0]) or corner.is_equal_approx(prof[-1]) else [corner]) + prof:
			ends.append(solid.add(xf * Vector3(x0 if sg < 0.0 else x1, p.x, p.y), (xf.basis * Vector3(sg, 0, 0)).normalized(), col, p, id))
		for i in range(1, ends.size() - 1):
			solid.tri(ends[0], ends[i], ends[i + 1])


# A box of paint or metal: c its middle.
func bar(c: Vector3, s: Vector3, col: Color, sub := S.GLOSS, ch := 0.004, skip := 0, b := Basis()) -> void:
	board(c, s, b, col, sub, ch, skip)


# A pane, its middle c, w x h, thick 0.02 (front along z of b); phase turns its streaks.
func pane(c: Vector3, w: float, h: float, b := Basis(), phase := 0.0, tint := Color(0.62, 0.74, 0.74)) -> void:
	var f := surf("of_glass")
	var ids := []
	for q: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]:
		ids.append(f.add(at * (c + b * Vector3(q.x * w, (q.y - 0.5) * h, 0)), (at.basis * b.z).normalized(), Color(tint, phase), Vector2(q.x * w, q.y * h), Vector2.ZERO))
	f.quad(ids[0], ids[1], ids[2], ids[3])


func pane_solid(c: Vector3, s: Vector3, b := Basis()) -> void:
	var bs := BoxShape3D.new()
	bs.size = s
	panes.append([bs, at * Transform3D(b, c)])


# (what is small: with an office's steel)
func mesh() -> ArrayMesh:
	var m := super()
	for i in m.get_surface_count():
		if m.surface_get_material(i) == S.material(false):
			m.surface_set_material(i, OS_.material("of_things"))
	return m


# What casts a shadow, and the glass, which does not: two meshes (either may be null).
func meshes() -> Array:
	var m := mesh()
	var names := big.keys()
	names.sort()
	var g: ArrayMesh = null
	for b: String in names:
		if (big[b] as Buf).ix.is_empty():
			continue
		var to := m
		if b == "of_glass":
			g = ArrayMesh.new()
			to = g
		to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (big[b] as Buf).arrays())
		to.surface_set_material(to.get_surface_count() - 1, OS_.material(b))
	return [m if m.get_surface_count() > 0 else null, g]


# A thin flat thing seen from both sides (a blind's slat, a strip of film): two faces back to back on the same four corners, looking along b's z.
func face_two(c: Vector3, w: float, h: float, b: Basis, col: Color, sub := S.GLOSS, off := 0.0) -> void:   # (off: each side that far out of the middle)
	var id := Vector2(sub, num())
	for s: float in [1.0, -1.0]:
		var ids := []
		for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			ids.append(solid.add(at * (c + b * Vector3(q.x * w, q.y * h, off * s)), (at.basis * b.z * s).normalized(), col, q * Vector2(w, h), id))
		solid.quad(ids[0], ids[1], ids[2], ids[3])
