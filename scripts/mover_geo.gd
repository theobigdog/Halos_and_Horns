# The kit the conveyor belt and the big wheel are built with (conveyor_model.gd, big_wheel_model.gd): ride_geo.gd's shapes, some more,
# and paint of their own (mover_glsl.gd). What it makes is dressed and recolored by ride_geo.gd `dress` like the other rides'.
extends "res://scripts/ride_geo.gd"

const Glsl = preload("res://scripts/mover_glsl.gd")

# finishes (COLOR.a), besides ride_geo.gd's PAINT, LIT, BRASS (the look's trim metal), JEWEL, TWIST, BULB (lit glass), STEEL, MATTE, STONE
const PANEL := 0.7       # the shader carves, gilds and cuts it: `carved`
const IRON := 0.6        # hammered
const BOARD := 0.2       # sawn, its grain along it: `board`
const DARK := 0.1        # inside the works; `paint`'s shade: how deep
# trim metal's mouldings along a tube or a sweep, as in ride_geo.gd: GILT_BEADS, GILT_ROPE, GILT_FLUTES, and
const GILT_EDGES := 0.15 # the color it is painted in, between two gilt edges (UV.x 0..1 across it)
const GILT_FLAT := 0.85  # a broad flat face: duller, or it blinds when the sun is in it
const GILT_LAMPLIT := 0.92   # under a cabin's roof: the lamp's light on it

# per look: the trim metal, the second and third color, the darkest, the light
const COLORS := {
	"belt": [
		[Color(0.96, 0.74, 0.16), Color(0.95, 0.92, 0.84), Color(0.3, 0.33, 0.37), Color(0.085, 0.095, 0.11), Color(1.0, 0.86, 0.6)],
		[Color(0.95, 0.78, 0.4), Color(0.98, 0.97, 0.94), Color(0.55, 0.75, 0.96), Color(0.3, 0.42, 0.6), Color(1.0, 0.95, 0.8)],
		[Color(0.72, 0.42, 0.2), Color(0.42, 0.05, 0.04), Color(0.13, 0.1, 0.105), Color(0.05, 0.035, 0.04), Color(1.0, 0.36, 0.1)],
		[Color(0.6, 0.52, 0.36), Color(0.8, 0.73, 0.55), Color(0.32, 0.29, 0.26), Color(0.12, 0.1, 0.09), Color(1.0, 0.8, 0.5)]],
	"wheel": [
		[Color(0.95, 0.76, 0.34), Color(0.97, 0.92, 0.8), Color(0.12, 0.27, 0.56), Color(0.1, 0.08, 0.09), Color(1.0, 0.8, 0.46)],
		[Color(0.96, 0.8, 0.44), Color(0.99, 0.98, 0.95), Color(0.52, 0.74, 0.97), Color(0.32, 0.42, 0.58), Color(1.0, 0.93, 0.7)],
		[Color(0.76, 0.44, 0.2), Color(0.13, 0.1, 0.11), Color(0.36, 0.035, 0.03), Color(0.045, 0.035, 0.04), Color(1.0, 0.36, 0.08)],
		[Color(0.6, 0.53, 0.4), Color(0.82, 0.74, 0.54), Color(0.36, 0.42, 0.44), Color(0.12, 0.11, 0.1), Color(1.0, 0.78, 0.45)]],
}

var kind := "belt"
var look := 0
var par := Vector4.ZERO    # CUSTOM0: what a panel or a board is told


func _init(the_kind := "belt", the_look := 0) -> void:
	super()
	kind = the_kind
	look = the_look
	for st in [solid, thin]:
		st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)


func _v(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, s := 1.0) -> void:
	st.set_custom(0, Color(par.x, par.y, par.z, par.w))
	super(st, p, n, uv, s)


func commit() -> ArrayMesh:
	var m := super()
	m.set_meta("painted_by", "res://scripts/mover_geo.gd")   # (its name, not the script itself: the mesh is kept on disk, map_cache.gd)
	m.set_meta("paint", [kind, look])
	return m


# ---------------------------------------------------------------- shapes

# A carved panel: a flat rectangle, `on` its middle: x along it, y up it, z out of it. `back`: seen from behind too (a cut-out).
func carved(on: Transform3D, half: Vector2, design: int, seed_ := 0.0, back := false) -> void:
	finish = PANEL
	par = Vector4(half.x, half.y, design, seed_)
	var a := on * Vector3(-half.x, -half.y, 0)
	var b := on * Vector3(half.x, -half.y, 0)
	var c := on * Vector3(half.x, half.y, 0)
	var d := on * Vector3(-half.x, half.y, 0)
	for n: Vector3 in ([on.basis.z, -on.basis.z] if back else [on.basis.z]):
		quad_uv(a, b, c, d, n, -half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y))


# A board (or any box with its grain along it): `size` x across, y thick, z along; its middle at `on`. The edges of its top are
# taken off by `soft`. `nails`: how far from its ends they sit (0: none).
func board(on: Transform3D, size: Vector3, seed_: float, nails := 0.0, soft := 0.0, under := true) -> void:
	finish = BOARD
	var h := size * 0.5
	par = Vector4(h.x, h.z, seed_, nails)
	var p := [Vector2(-h.x, -h.y), Vector2(-h.x, h.y - soft), Vector2(-h.x + soft, h.y), Vector2(h.x - soft, h.y), Vector2(h.x, h.y - soft), Vector2(h.x, -h.y)]
	if soft <= 0.0:
		p = [Vector2(-h.x, -h.y), Vector2(-h.x, h.y), Vector2(h.x, h.y), Vector2(h.x, -h.y)]
	var u := -h.y - h.x
	for i in p.size() - (0 if under else 1):
		var a: Vector2 = p[i]
		var b: Vector2 = p[(i + 1) % p.size()]
		var way := b - a
		var flat := is_zero_approx(way.y)
		var u0: float = a.x if flat else u
		var u1: float = b.x if flat else u + way.length()
		if not flat:
			par.w = 0.0
		var n := (on.basis * Vector3(-way.y, way.x, 0.0)).normalized()
		quad_uv(on * Vector3(a.x, a.y, -h.z), on * Vector3(b.x, b.y, -h.z), on * Vector3(b.x, b.y, h.z), on * Vector3(a.x, a.y, h.z), n,
				Vector2(u0, -h.z), Vector2(u1, -h.z), Vector2(u1, h.z), Vector2(u0, h.z))
		par.w = nails
	par.w = 0.0
	for e in [-1.0, 1.0]:   # its sawn ends
		for i in range(1, p.size() - 1):
			var a: Vector2 = p[0]
			var b: Vector2 = p[i]
			var c: Vector2 = p[i + 1]
			var n := on.basis.z * float(e)
			tri(on * Vector3(a.x, a.y, e * h.z), on * Vector3(b.x, b.y, e * h.z), on * Vector3(c.x, c.y, e * h.z), n, n, n,
					Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y))


# A plate lying on something: `on` the middle of its foot (z out of what it lies on), its front edges taken off by `soft`.
# (`back`: it is wider than what it lies on)
func plate(on: Transform3D, size: Vector3, soft := 0.004, back := false) -> void:
	var h := Vector2(size.x, size.y) * 0.5
	var z := size.z
	var rows := [[h, 0.0], [h, z - soft], [h - Vector2.ONE * soft, z]]
	for k in 2:
		for i in 4:
			var c := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
			var a: Vector2 = c[i]
			var b: Vector2 = c[(i + 1) % 4]
			var lo: Vector2 = rows[k][0]
			var hi: Vector2 = rows[k + 1][0]
			var out := (a + b) * 0.5
			var n := on.basis * Vector3(out.x, out.y, 0.0 if k == 0 else 1.0).normalized()
			quad(on * _xyz(a * lo, rows[k][1]), on * _xyz(b * lo, rows[k][1]), on * _xyz(b * hi, rows[k + 1][1]), on * _xyz(a * hi, rows[k + 1][1]), n)
	var t := h - Vector2.ONE * soft
	quad(on * Vector3(-t.x, -t.y, z), on * Vector3(t.x, -t.y, z), on * Vector3(t.x, t.y, z), on * Vector3(-t.x, t.y, z), on.basis.z)
	if back:
		quad(on * Vector3(-h.x, -h.y, 0), on * Vector3(h.x, -h.y, 0), on * Vector3(h.x, h.y, 0), on * Vector3(-h.x, h.y, 0), -on.basis.z)


static func _xyz(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


# A bolt's six-sided head, or (sides > 6) a round-headed rivet; z out of what it holds.
func bolt(on: Transform3D, r: float, sides := 6) -> void:
	var was := xf
	xf = was * on * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	if sides > 6:
		lathe([Vector2(r, 0.0), Vector2(r * 0.78, r * 0.45), Vector2(0.0, r * 0.62)], sides)
	else:
		var top := r * 0.7
		for i in 6:
			var a := TAU * i / 6.0
			var b := TAU * (i + 1) / 6.0
			var pa := Vector3(cos(a), 0, sin(a)) * r
			var pb := Vector3(cos(b), 0, sin(b)) * r
			quad(pa, pb, pb + Vector3.UP * top, pa + Vector3.UP * top, pa + pb)
			if i > 0 and i < 5:
				tri(Vector3(r, top, 0), pa + Vector3.UP * top, pb + Vector3.UP * top, Vector3.UP, Vector3.UP, Vector3.UP)
	xf = was


# Something turned, standing out of a face: `prof` [radius, out], z of `on` out of it.
func turned(on: Transform3D, prof: Array, sides: int, hint := Vector3.ZERO) -> void:
	var was := xf
	xf = was * on * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	lathe(prof, sides, Vector3.ZERO, 0.0, TAU, hint)
	xf = was


# A moulding round a rectangle (half sizes hx, hz), corners mitred: `prof` [outward from its edge, y]. `soft`: a rounded one.
# Its UV: 0..1 across it, metres along (the trim metal's ropes and beads run along it).
func rim(prof: Array, hx: float, hz: float, soft := false) -> void:
	var n := prof.size()
	var ns := []
	for i in n - 1:
		var way: Vector2 = prof[i + 1] - prof[i]
		ns.append(Vector2(-way.y, way.x).normalized())
	for i in n - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		var np: Vector2 = ns[i]
		var nq: Vector2 = ns[i]
		if soft:
			np = ((ns[i] as Vector2) + (ns[maxi(i - 1, 0)] as Vector2)).normalized()
			nq = ((ns[i] as Vector2) + (ns[mini(i + 1, n - 2)] as Vector2)).normalized()
		for s: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var side := Vector2(-s.y, s.x)
			var half := hz if s.y == 0.0 else hx
			var pts := []
			for e: Array in [[p, -1.0], [p, 1.0], [q, 1.0], [q, -1.0]]:
				var box := Vector2(hx, hz) + Vector2.ONE * (e[0] as Vector2).x
				var c := s * box + side * box * float(e[1])
				pts.append(Vector3(c.x, (e[0] as Vector2).y, c.y))
			var na := Vector3(s.x * np.x, np.y, s.y * np.x)
			var nb := Vector3(s.x * nq.x, nq.y, s.y * nq.x)
			var u0 := float(i) / (n - 1)
			var u1 := float(i + 1) / (n - 1)
			tri(pts[0], pts[1], pts[2], na, na, nb, Vector2(u0, -half), Vector2(u0, half), Vector2(u1, half))
			tri(pts[0], pts[2], pts[3], na, nb, nb, Vector2(u0, -half), Vector2(u1, half), Vector2(u1, -half))


# The sign as a shape standing out of a face (x across it, y up, z out of it): a halo over two horns. `r`: about half its height.
func sign_shape(on: Transform3D, r: float, deep: float, sides := 8) -> void:
	var was := xf
	xf = was * on
	var h := [Vector2(0.26, -0.76), Vector2(0.6741, -0.5642), Vector2(0.7825, -0.2213), Vector2(0.7747, 0.2173), Vector2(0.84, 0.7)]
	for side in [1.0, -1.0]:
		var pts := []
		for p: Vector2 in h:
			pts.append(Vector3(side * p.x * r, p.y * r, 0.0))
		var way := spline(pts, 2)
		var secs := []
		for i in way.size():
			var w := maxf(0.26 * pow(1.0 - float(i) / (way.size() - 1), 0.7), 0.008)
			secs.append([way[i], w * r, w / 0.26 * deep, Vector3.BACK])
		loft(secs, sides)
	xf = was * on * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(1.0, 1.0, 0.43)), Vector3(0.0, 0.52 * r, deep * 0.55))
	torus(0.4 * r, 0.082 * r, 0.0, 20, 6)
	xf = was


# The four corners of a lamp's face (mover_glsl.gd BULB turns it to whoever looks).
static func bulb_mesh(r: float) -> ArrayMesh:
	var g: SurfaceTool = SurfaceTool.new()
	g.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
		g.set_normal(Vector3.BACK)
		g.set_uv(Vector2(p.x, -p.y) * 0.5 + Vector2(0.5, 0.5))
		g.add_vertex(Vector3(p.x, p.y, 0.0) * r)
	return g.commit()


# ---------------------------------------------------------------- paint

static var _codes := {}


static func shader_of(key: String, code: String) -> Shader:
	if not _codes.has(key):
		_codes[key] = load("res://scripts/shader_ahead.gd").of(code)
	return _codes[key]


# (in ride_geo.gd's list: rides.gd tells everything there the time)
static func paint_of(of: String, look_: int, tint_ = null, wear_ := 0.0) -> ShaderMaterial:
	var key := "%s|%d|%s|%d" % [of, look_, (tint_ as Color).to_html(false) if tint_ is Color else "-", roundi(wear_ * 100.0)]
	if mats.has(key):
		return mats[key]
	var m := ShaderMaterial.new()
	m.shader = shader_of("%s|%d" % [of, look_], Glsl.code(of, look_))
	var c: Array = COLORS[of][look_]
	var names := ["bright", "pal_b", "pal_c", "pal_d", "pal_e"]
	for i in names.size():
		m.set_shader_parameter(names[i], seen(c[i]))
	if tint_ is Color:
		m.set_shader_parameter("tint", seen(tint_))
		m.set_shader_parameter("use_tint", 1.0)
	m.set_shader_parameter("wear", wear_)
	mats[key] = m
	return m


# A color as seen, as a Vector3 (Godot leaves those alone: the shader turns it linear).
static func seen(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static func bulb_paint(of: String, look_: int) -> ShaderMaterial:
	var key := "bulb|%s|%d" % [of, look_]
	if not mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = shader_of("bulb", Glsl.BULB)
		m.set_shader_parameter("light", seen(COLORS[of][look_][4]))
		mats[key] = m
	return mats[key]


# ride_geo.gd `dress` hands over a mesh made here.
static func put_on(mi: GeometryInstance3D, mesh: Mesh, tint_, wear_: float) -> void:
	var what: Array = mesh.get_meta("paint")
	var m := paint_of(what[0], what[1], tint_, wear_)
	if mi is MeshInstance3D:
		for i in mesh.get_surface_count():
			(mi as MeshInstance3D).set_surface_override_material(i, m)
	else:
		mi.material_override = m


# For fx_warmup.gd: one of every shader.
static func materials() -> Array:
	var out := []
	for l in 4:
		for of in COLORS:
			out.append(paint_of(of, l))
	out.append(bulb_paint("wheel", 0))
	return out
