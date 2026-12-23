# Kitchen ware and appliances at the finish of the new halos and horns (Ted, Dec 23: "The same level of finish please"): plates,
# pots and the fridge. refined_kitchen.gd sends its BUILDERS here through _ware(); sizes, standing heights and the
# names the E actions look for are the old pieces' own (the list at the top of that file).
#
# Built with fine_kit.gd (FK). The substances are fine_shaders.gd's SOLID, modes 50 to 54, put into FK's materials by ready().
# What each reads of UV and alpha:
#   x_ware_china   u once round, v 0 the middle to 1 the rim; a well or a floor has flat UVs, 10 added; v 2 and up its
#                  underside; alpha 0 bare clay (the foot)
#   x_ware_metal   u once round, v 0 the foot to 1 the rim, 2 the rim to 3 the middle inside, 5 a cast handle or a rivet;
#                  alpha 1 bright metal, 0 dark anodized
#   x_ware_sheet   worktop steel: alpha 1 brushed, in the flat; 0 rubbed bright (an edge, a ground bevel)
#   x_ware_enamel  alpha 1 in the flat, 0 on an edge (where it chips)
#   x_ware_rubber  alpha 0 rubber, 1 seasoned cast iron
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FF = preload("res://scripts/fine_food.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const MODES := {"x_ware_china": 50, "x_ware_metal": 51, "x_ware_sheet": 52, "x_ware_enamel": 53, "x_ware_rubber": 54}

const IVORY := Color(0.93, 0.915, 0.875)
const CLAY := Color(0.86, 0.8, 0.7, 0.0)
const STEEL := Color(0.82, 0.83, 0.85, 1.0)
const COPPER := Color(0.87, 0.5, 0.31, 1.0)
const ANODIZED := Color(0.27, 0.28, 0.31, 0.0)
const CHROME := Color(0.9, 0.915, 0.94, 0.45)
const BRUSHED := Color(0.8, 0.81, 0.83, 0.0)
const RUBBER := Color(0.2, 0.205, 0.215, 0.0)
const MINT := Color(0.33, 0.74, 0.64)
const LINER := Color(0.92, 0.935, 0.94, 0.8)
const IRON := Color(0.17, 0.165, 0.165, 1.0)
const BLACK := Color(0.075, 0.072, 0.07, 0.95)
const BRASS := Color(0.86, 0.68, 0.36, 0.6)
const RED := Color(0.72, 0.13, 0.1)
const SOOT := Color(0.13, 0.13, 0.15, 0.0)   # (the inside of an oven: matt)
const FOUR_RINGS := [[-0.38, -0.36, 0.2], [0.38, -0.36, 0.25], [-0.38, 0.34, 0.25], [0.38, 0.34, 0.2]]


# Puts this file's materials among fine_kit's (it looks in _mats before its own MODES).
static func ready() -> void:
	if FK._mats.has("x_ware_china"):
		return
	FK.material("x_steel")   # (makes the shader they share)
	for b: String in MODES:
		var m := ShaderMaterial.new()
		m.shader = FK._solid
		m.set_shader_parameter("mode", MODES[b])
		FK._mats[b] = m


static func build(k: Dictionary, id: String) -> void:
	var name := id.get_slice("/", 1)
	match name:
		"plate", "plate_small", "plate_dirty":
			plate(FK.s(k, "x_ware_china"), 0.79 if name == "plate_small" else 1.0)
			if name == "plate_dirty":
				leftovers(k, 0.0205)
		"bowl", "bowl_small", "bowl_dirty", "food_stew":
			bowl(FK.s(k, "x_ware_china"), 0.79 if name == "bowl_small" else 1.0)
			if name == "bowl_dirty":
				dregs(k)
			if name == "food_stew":
				FF.stew(k, Vector3(0, 0.17, 0), 0.315, 3)
		"pot_A", "pot_A_stew": pot(k, 0.375, 0.38, STEEL)
		"pot_B", "pot_B_stew": pot(k, 0.375, 0.38, ANODIZED)
		"pot_large": pot(k, 0.45, 0.56, COPPER, 1.18)
		"pan_A": pan(k, 0.375, 0.13, 0.37, STEEL, true)
		"pan_B": skillet(k, 0.375, 0.13, 0.37)
		"pan_006": pan(k, 0.28, 0.24, 0.4, STEEL)
		"lid_A": lid(k, 0.375, 0.15, STEEL)
		"lid_B": lid(k, 0.375, 0.15, ANODIZED)
		"lid_large": lid(k, 0.45, 0.23, COPPER, 1.24)
		"knife": knife(k)
		"fridge_A", "fridge_A_decorated", "fridge_B": fridge(k, name)
		"oven": oven(k)
		"stove_multi", "stove_multi_decorated": cooker(k, FOUR_RINGS)
		"stove_single": cooker(k, [[0.0, 0.0, 0.42]])
		_: work_table(k, name)
	if name in ["pot_A_stew", "pot_B_stew"]:
		FF.stew(k, Vector3(0, 0.28, 0), 0.355, 3 if name == "pot_A_stew" else 8)
	if name == "stove_multi_decorated":   # supper on the go: a pot of stew at the back, a skillet of diced steak at the front
		FK.place(k, Transform3D(Basis(), Vector3(-0.38, 0.93, -0.36)), func(kk: Dictionary) -> void: pot(kk, 0.3, 0.3, STEEL, 1.02, true), "PotOn")
		FF.stew(k, Vector3(-0.38, 0.93 + 0.22, -0.36), 0.28, 4)
		FK.place(k, Transform3D(Basis(Vector3.UP, -0.7), Vector3(0.38, 0.93, 0.34)), func(kk: Dictionary) -> void: skillet(kk, 0.3, 0.1, 0.36))
		FK.place(k, Transform3D(Basis(), Vector3(0.38, 0.95, 0.34)), func(kk: Dictionary) -> void: FF.steak_cubes(kk, 0.2, 7, true))


# ---------------------------------------------------------------- shapes

static func _same(a: Array, b: Array) -> bool:
	return (a[0] as Vector3).is_equal_approx(b[0])


static func _face(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	if _same(a, b) or _same(b, c) or _same(a, c):
		return
	FK._v(st, a)
	FK._v(st, b)
	FK._v(st, c)


# Turned round y, as FK.turn, with its v and its sides told ring by ring: prof [[radius, height, colour or null, v, new group?, sides?], ...],
# up the outside and back down the inside. A ring may have half or twice the sides of the one before. flat: what is drawn in to
# the middle takes flat UVs, this radius to 1, 10 added.
static func spin(st: SurfaceTool, prof: Array, n: int, seed := 0.0, flat := 0.0) -> void:
	var rings := []
	var col := Color.WHITE
	for e: Array in prof:
		if e[2] != null:
			col = e[2]
		var m: int = e[5] if e.size() > 5 else n
		var ring := []
		for j in m + 1:
			var a := TAU * (j % m) / m
			ring.append([Vector3(cos(a) * float(e[0]), e[1], sin(a) * float(e[0])), col, Vector2(float(j) / m, e[3])])
		rings.append(ring)
	FK.grp(st, seed)
	for i in prof.size() - 1:
		if i > 0 and prof[i].size() > 4 and prof[i][4]:
			FK.grp(st, seed)
		var lo: Array = rings[i]
		var hi: Array = rings[i + 1]
		if flat > 0.0 and (float(prof[i][0]) < 0.00001 or float(prof[i + 1][0]) < 0.00001):
			var level := func(ring: Array) -> Array: return ring.map(func(q: Array) -> Array: return [q[0], q[1], Vector2((q[0] as Vector3).x, (q[0] as Vector3).z) / flat + Vector2(10, 10)])
			lo = level.call(lo)
			hi = level.call(hi)
		var nl := lo.size() - 1
		var nh := hi.size() - 1
		if nl == nh:
			for j in nl:
				_face(st, lo[j], hi[j + 1], hi[j])
				_face(st, lo[j], lo[j + 1], hi[j + 1])
		elif nh == nl * 2:
			for j in nl:
				_face(st, lo[j], hi[j * 2 + 1], hi[j * 2])
				_face(st, lo[j], lo[j + 1], hi[j * 2 + 1])
				_face(st, lo[j + 1], hi[j * 2 + 2], hi[j * 2 + 1])
		else:
			for j in nh:
				_face(st, lo[j * 2], lo[j * 2 + 1], hi[j])
				_face(st, lo[j * 2 + 1], hi[j + 1], hi[j])
				_face(st, lo[j * 2 + 1], lo[j * 2 + 2], hi[j + 1])


# FK.into, with every corner's v made the same (a cast handle on a spun pot).
static func as_v(dst: SurfaceTool, xf: Transform3D, v: float, make: Callable) -> void:
	var tmp := FK.begin()
	make.call(tmp)
	var arr := tmp.commit_to_arrays()
	var at: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in at.size():
		dst.set_smooth_group(int(g[i].x))
		dst.set_uv2(g[i])
		dst.set_uv(Vector2(u[i].x, v))
		dst.set_color(c[i])
		dst.add_vertex(xf * at[i])


static func _toward(out: Vector3) -> Basis:   # (y turned to `out`)
	var d := out.normalized()
	if absf(d.y) > 0.999:
		return Basis() if d.y > 0.0 else Basis(Vector3.RIGHT, PI)
	return Basis(Vector3.UP.cross(d).normalized(), Vector3.UP.angle_to(d))


# A domed head on a face: a rivet, or with `slot` a screw.
static func rivet(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color, slot := false, n := 10) -> void:
	as_v(st, Transform3D(_toward(out), at), 5.0, func(t: SurfaceTool) -> void:
		FK.turn(t, [[r, -r * 0.1, col], [r * 0.96, r * 0.22], [r * 0.62, r * 0.52], [0.0, r * 0.62]], n)
		if slot:
			P.hbox(t, Vector3(0, r * 0.6, 0), Vector3(r * 1.3, r * 0.08, r * 0.2), Color(0.12, 0.12, 0.13, col.a)))


# FK.casing's housing with its wear told in the alpha: 0 on the rolled edges, 1 from `wide` in from them. skip: the faces
# (0 +x, 1 -x, 2 +y, 3 -y, 4 +z, 5 -z) whose flat the caller draws. Returns nothing; a flat is s - 2r across.
static func shell(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, wide := 0.05, steps := 2, skip := []) -> void:
	var h := s * 0.5
	var lip := minf(r * 0.12, 0.004)
	FK.grp(st)
	var roll := FK._group
	for f in 6:
		var ax := f / 2
		var sg := 1.0 if f % 2 == 0 else -1.0
		var ui := (ax + 1) % 3 if ax != 2 else 0
		var wi := (ax + 2) % 3 if ax != 2 else 1
		var out := Vector3.ZERO
		out[ax] = sg
		var cuts := func(half: float) -> Array:
			var q := []
			for i in range(steps, 0, -1):
				q.append(-(half - r) - r * tan(PI * 0.25 * i / steps))
			q.append_array([-(half - r), -(half - r) + lip, (half - r) - lip, half - r])
			for i in range(1, steps + 1):
				q.append((half - r) + r * tan(PI * 0.25 * i / steps))
			return q
		var cu: Array = cuts.call(h[ui])
		var cw: Array = cuts.call(h[wi])
		var pt := func(a: float, b: float, al: float) -> Array:
			var p := Vector3.ZERO
			p[ax] = sg * h[ax]
			p[ui] = a
			p[wi] = b
			var core := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
			return [c + core + (p - core).normalized() * r, Color(col.r, col.g, col.b, al), Vector2(a, b)]
		var mid := steps + 1
		st.set_smooth_group(roll)
		st.set_uv2(Vector2(roll, 0.0))
		for i in cu.size() - 1:
			for j in cw.size() - 1:
				if i != mid or j != mid:
					FK.quad(st, pt.call(cu[i], cw[j], 0.0), pt.call(cu[i + 1], cw[j], 0.0), pt.call(cu[i + 1], cw[j + 1], 0.0), pt.call(cu[i], cw[j + 1], 0.0), out)
		if f in skip:
			continue
		FK.grp(st)
		var gu := [cu[mid], float(cu[mid]) + wide, float(cu[mid + 1]) - wide, cu[mid + 1]]
		var gw := [cw[mid], float(cw[mid]) + wide, float(cw[mid + 1]) - wide, cw[mid + 1]]
		for i in 3:
			for j in 3:
				var q := []
				for e: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					q.append(pt.call(gu[e.x], gw[e.y], 1.0 if e.x in [1, 2] and e.y in [1, 2] else 0.1))
				FK.quad(st, q[0], q[1], q[2], q[3], out)


# A flat of w x h, its middle at c, facing bas.z, with a panel pressed in it: loops [[in from the edge, corner radius, how far out, alpha, new group?], ...]
# from its edge inward, the last one filled. hole: a square-cornered opening of this size left in the middle instead.
static func pressed(st: SurfaceTool, c: Vector3, bas: Basis, w: float, h: float, loops: Array, col: Color) -> void:
	var rings := []
	for e: Array in loops:
		rings.append(P.round_rect(w - float(e[0]) * 2.0, h - float(e[0]) * 2.0, float(e[1]), 4).map(func(p: Vector2) -> Array:
			return [c + bas * Vector3(p.x, p.y, e[2]), Color(col.r, col.g, col.b, e[3]), p]))
	var n: int = rings[0].size()
	for i in rings.size() - 1:
		if i == 0 or loops[i].size() > 4 and loops[i][4]:
			FK.grp(st)
		for j in n:
			var q := [rings[i][j], rings[i][(j + 1) % n], rings[i + 1][(j + 1) % n], rings[i + 1][j]]
			if not _same(q[2], q[3]):
				FK.tri(st, q[0], q[2], q[3], bas.z)
			if not _same(q[0], q[1]):
				FK.tri(st, q[0], q[1], q[2], bas.z)
	var last: Array = loops[-1]
	FK.grp(st)
	var hub := [c + bas * Vector3(0, 0, last[2]), Color(col.r, col.g, col.b, last[3]), Vector2.ZERO]
	for j in n:
		if not _same(rings[-1][j], rings[-1][(j + 1) % n]):
			FK.tri(st, hub, rings[-1][j], rings[-1][(j + 1) % n], bas.z)


# A closed bead round a w x h rectangle with corners of r, lying across bas.z.
static func bead(st: SurfaceTool, c: Vector3, bas: Basis, w: float, h: float, r: float, thick: Vector2, col: Color, n := 6) -> void:
	var pts := P.round_rect(w, h, r, 3).map(func(p: Vector2) -> Vector3: return c + bas * Vector3(p.x, p.y, 0.0))
	pts.append(pts[0])
	FK.sweep(st, pts, pts.map(func(_p): return thick), col, n, 0.0, bas.z, false)


# ---------------------------------------------------------------- china

# A dinner plate 0.71 across (k: how wide; its well is always 2 cm up): a turned foot left bare, a flat well, a raised rim.
static func plate(st: SurfaceTool, k := 1.0, seed := 0.1, col := IVORY) -> void:
	var u := col.darkened(0.03)
	var e := (0.064 * k - 0.01) / 0.054   # (a small plate is a shallower one: its well stays at 2 cm, its rim comes down)
	spin(st, [[0.0, 0.007, u, 2.0], [0.206 * k, 0.007, u, 2.3], [0.214 * k, 0.0, CLAY, 2.35, true], [0.236 * k, 0.0, null, 2.4, false, 48], [0.246 * k, 0.0115, u, 2.45, true, 48], [0.3515 * k, 0.02 + 0.043 * e, null, 2.95, false, 48], [0.3555 * k, 0.02 + 0.0495 * e, null, 3.0, false, 48]], 24, seed)
	spin(st, [[0.3555 * k, 0.02 + 0.0495 * e, col, 1.0], [0.3525 * k, 0.02 + 0.054 * e, null, 0.988], [0.345 * k, 0.02 + 0.0522 * e, null, 0.965], [0.284 * k, 0.02 + 0.0205 * e, null, 0.79], [0.267 * k, 0.02 + 0.0105 * e, null, 0.745], [0.254 * k, 0.02 + 0.0032 * e, null, 0.71], [0.24 * k, 0.02, null, 0.676], [0.0, 0.02, null, 0.0]], 48, seed, 0.355 * k)


# What was left on a plate: gravy dragged about by a fork, crumbs, two peas, the end of a crust.
static func leftovers(k: Dictionary, y: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var wet := FK.s(k, "x_moist")
	var gravy := Color(0.4, 0.19, 0.08, 0.95)
	for e: Array in [[Vector3(-0.07, y, 0.04), 0.085, 1.0], [Vector3(0.1, y, -0.09), 0.045, 4.0]]:
		FK.into(wet, Transform3D(Basis(Vector3.UP, e[2]), e[0]), func(t: SurfaceTool) -> void:
			var wob := func(_v: float, a: float) -> float: return 1.0 + 0.16 * sin(a * 2.0 + float(e[2])) + 0.09 * sin(a * 5.0 + 1.0) + 0.03 * sin(a * 8.0)
			FK.turn(t, [[float(e[1]), -0.001, gravy.darkened(0.15)], [float(e[1]) * 0.95, 0.0028, gravy], [float(e[1]) * 0.78, 0.0022, gravy.lightened(0.05)], [0.0, 0.0012, gravy.lightened(0.1)]], 40, 0.2, wob))
	for i in 4:   # the fork's four tracks through it
		var pts := []
		var thick := []
		for j in 7:
			var t := j / 6.0
			var a := lerpf(2.75, 1.0, t)
			var r := 0.125 + 0.013 * i + 0.02 * t
			pts.append(Vector3(cos(a) * r, y + 0.0006, sin(a) * r))
			thick.append(Vector2(lerpf(0.0048, 0.0012, t * t), 0.0016))
		FK.sweep(wet, pts, thick, gravy.lightened(0.06), 5, 0.1 * i, Vector3.RIGHT, false)
	for i in 11:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.05, 0.25)
		var s := rng.randf_range(0.004, 0.0095)
		FK.into(FK.s(k, "x_bun"), Transform3D(Basis(Vector3.UP, a * 3.0), Vector3(cos(a) * d, y + s * 0.5 + maxf(d - 0.235, 0.0) * 0.4, sin(a) * d)), func(t: SurfaceTool) -> void:
			FK.egg(t, Vector3(s * 1.3, s * 0.8, s), Color(0.78, 0.55, 0.27, 0.3).darkened(rng.randf() * 0.25), 3, 6, rng.randf()))
	FK.place(k, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.12), Vector3(0.115, y + 0.013, 0.1)), func(kk: Dictionary) -> void:
		var bread := FK.s(kk, "x_bun")
		FK.chunk(bread, Vector3.ZERO, Vector3(0.115, 0.024, 0.03), 0.007, func(p: Vector3) -> Color: return Color(0.72, 0.43, 0.18, 1.0) if p.z > 0.006 else Color(0.95, 0.86, 0.66, 0.0), Basis(), 0.4, 2, 0.05))
	FF.peas(k, Vector3(0.0, y, -0.15), 0.012, 3, 0.03)


# ---------------------------------------------------------------- pots

# A pot, r its body's radius, h its height: a thick base let into the foot, a rolled rim, two cast loops riveted on through plates.
static func pot(k: Dictionary, r: float, h: float, col: Color, reach := 1.02, plain := false) -> void:
	var st := FK.s(k, "x_ware_metal")
	var n := 32 if plain else 48
	var base := Color(STEEL.r, STEEL.g, STEEL.b, 1.0) if col.a > 0.5 else Color(0.6, 0.61, 0.63, 1.0)
	var t := r * 0.035
	spin(st, [[0.0, 0.004, base, 0.0], [r * 0.83, 0.004, null, 0.0], [r * 0.85, 0.0, null, 0.0], [r * 0.915, 0.0, null, 0.0], [r * 0.93, 0.004, null, 0.01, true], [r * 0.93, 0.0215, null, 0.05], [r * 0.922, 0.0245, col, 0.06, true],
			[r * 0.95, 0.028, null, 0.075], [r * 0.985, 0.045, null, 0.12], [r, 0.075, null, 0.2], [r, h - 0.03, null, 0.92], [r + t * 0.25, h - 0.023, null, 0.94], [r + t * 0.85, h - 0.0165, null, 0.96], [r + t * 1.15, h - 0.008, null, 0.98],
			[r + t * 0.8, h - 0.0012, null, 0.99], [r + t * 0.2, h, null, 1.0], [r - t * 0.6, h - 0.0035, null, 1.01], [r - t * 0.95, h - 0.013, null, 1.03]], n, 0.1)
	var inn := Color(STEEL.r, STEEL.g, STEEL.b, 1.0) if col.a > 0.5 else col   # (copper is lined with steel)
	spin(st, [[r - t * 0.95, h - 0.013, inn, 2.0], [r - t, 0.075, null, 2.6], [r - t - 0.012, 0.042, null, 2.66], [r - t - 0.035, 0.0225, null, 2.72], [r - t - 0.065, r * 0.042, null, 2.78], [0.0, r * 0.042, null, 3.0]], n, 0.1)
	var y := h - r * 0.2
	var hold := col if col.a < 0.5 or col.r < 0.86 else Color(0.8, 0.62, 0.34, 1.0)   # (brass on the copper one)
	for sx: float in [-1.0, 1.0]:
		var pts := []
		var thick := []
		var w := r * 0.3
		for i in 13:
			var a := lerpf(-PI * 0.5, PI * 0.5, i / 12.0)
			var pinch := pow(absf(sin(a)), 6.0)
			pts.append(Vector3(sx * (r - 0.022 * pinch + cos(a) * w * reach), y + 0.012 * cos(a), sin(a) * w))
			thick.append(Vector2(lerpf(0.0155, 0.0115, pinch), lerpf(0.0125, 0.0115, pinch)))
		as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sweep(q, pts, thick, hold, 7 if plain else 10, 0.2, Vector3.UP, false))
		for sz: float in [-1.0, 1.0]:
			var ang := asin(w / r)
			var out := Vector3(sx * cos(ang), 0.0, sz * sin(ang))
			var bas := Basis(out.cross(Vector3.DOWN).normalized(), Vector3.UP, out)
			as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.chunk(q, out * (r + 0.002) + Vector3.UP * y, Vector3(r * 0.125, r * 0.235, 0.012), 0.0055, hold, bas, 0.3, 2))
			for sy: float in [-1.0, 1.0]:
				var up := Vector3.UP * (y + sy * r * 0.078)
				rivet(st, out * (r + 0.008) + up, out, 0.0088, hold, false, 6 if plain else 10)
				if not plain:
					rivet(st, out * (r - t) + up, -out, 0.0088, inn, false, 8)


# ---------------------------------------------------------------- the fridge

static func fridge(k: Dictionary, name: String) -> void:
	var W := 1.5
	var H := 1.86
	var D := 1.38
	var front := D * 0.5
	var e := FK.s(k, "x_ware_enamel")
	var s := FK.s(k, "x_steel")
	var rub := FK.s(k, "x_ware_rubber")
	var mid_y := H * 0.5 + 0.03
	var hole := Vector2(W - 0.22, H - 0.24)
	# the cabinet: 3 cm short at the back, where its coil hangs; a groove pressed round each side
	var box := Vector3(W, H - 0.04, D - 0.03)
	var c := Vector3(0.0, mid_y, 0.015)
	var r := 0.085
	shell(e, c, box, r, MINT, 0.06, 3, [0, 1, 4])
	var groove := [[0.0, 0.0, 0.0, 0.1], [0.03, 0.0, 0.0, 0.9], [0.06, 0.07, 0.0, 0.9, true], [0.066, 0.066, -0.0045, 0.35], [0.08, 0.058, -0.0045, 0.35], [0.086, 0.054, 0.0, 0.9], [0.11, 0.04, 0.0, 1.0, true]]
	for sx: float in [-1.0, 1.0]:
		pressed(e, c + Vector3(sx * W * 0.5, 0, 0), Basis(Vector3.UP, sx * PI * 0.5), box.z - r * 2.0, box.y - r * 2.0, groove, MINT)
	# its front, a frame round the opening
	var fx := W * 0.5 - r
	var fy := box.y * 0.5 - r
	FK.grp(e)
	for sx: float in [-1.0, 1.0]:
		var q := []
		for p: Vector2 in [Vector2(sx * fx, -fy), Vector2(sx * fx, fy), Vector2(sx * hole.x * 0.5, hole.y * 0.5), Vector2(sx * hole.x * 0.5, -hole.y * 0.5)]:
			q.append([Vector3(p.x, mid_y + p.y, front), Color(MINT.r, MINT.g, MINT.b, 0.9), p])
		FK.quad(e, q[0], q[1], q[2], q[3], Vector3.BACK)
		q = []
		for p: Vector2 in [Vector2(-fx, sx * fy), Vector2(fx, sx * fy), Vector2(hole.x * 0.5, sx * hole.y * 0.5), Vector2(-hole.x * 0.5, sx * hole.y * 0.5)]:
			q.append([Vector3(p.x, mid_y + p.y, front), Color(MINT.r, MINT.g, MINT.b, 0.9), p])
		FK.quad(e, q[0], q[1], q[2], q[3], Vector3.BACK)
	_fridge_inside(k, mid_y, front, hole, D - 0.24)
	# leveling feet: a rubber pad, a stem, a nut
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var at := Transform3D(Basis(), Vector3(sx * (W * 0.5 - 0.14), 0.0, sz * (D * 0.5 - 0.15)))
			FK.into(rub, at, func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, RUBBER], [0.036, 0.0], [0.04, 0.006], [0.036, 0.014], [0.016, 0.018]], 12))
			FK.into(s, at, func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.012, 0.016, BRUSHED], [0.012, 0.06]], 8)
				FK.turn(t, [[0.012, 0.032, BRUSHED], [0.023, 0.032], [0.023, 0.044, null, true], [0.012, 0.044, null, true]], 6))
	# the kick grille: a dark box, a bright frame, slats leaning out
	P.hbox(rub, Vector3(0.0, 0.112, front - 0.05), Vector3(W - 0.24, 0.085, 0.1), Color(0.08, 0.08, 0.085, 0.0))
	bead(s, Vector3(0.0, 0.112, front + 0.002), Basis(), W - 0.24, 0.088, 0.012, Vector2(0.006, 0.006), CHROME, 6)
	for i in 5:
		P.hbox(s, Vector3(0.0, 0.082 + 0.0152 * i, front - 0.001), Vector3(W - 0.26, 0.0022, 0.016), BRUSHED, Basis(Vector3.RIGHT, 0.75))
	for i in 3:
		P.hbox(s, Vector3(-0.42 + 0.42 * i, 0.112, front - 0.003), Vector3(0.007, 0.08, 0.01), BRUSHED)
	_fridge_back(k, D)
	# the doors: each hangs on its right-hand edge (its mesh's own origin is the hinge)
	var doors := [["door_low", 0.178, 1.2], ["door_top", 1.24, 1.82]] if not name.ends_with("fridge_B") else [["door_low", 0.178, 1.82]]
	if doors.size() > 1:   # (the rail between the two doors: without it the gap looked into the shut fridge)
		P.hbox(e, Vector3(0.0, 1.22, front - 0.02), Vector3(hole.x + 0.01, 0.07, 0.036), MINT.darkened(0.12))
	for d: Array in doors:
		var hinge := Vector3(W * 0.5 - 0.03, 0.0, front + 0.006)
		k["@" + str(d[0])] = hinge
		k["@" + str(d[0]) + "_trim"] = hinge
		_fridge_door(k, d[0], W - 0.06, d[1], d[2], name)
		for y: float in [float(d[1]) + 0.12, float(d[2]) - 0.12]:   # the cabinet's half of each hinge
			FK.chunk(s, Vector3(W * 0.5 - 0.0185, y, front - 0.012), Vector3(0.013, 0.036, 0.075), 0.004, CHROME, Basis(), 0.1, 2)


static func _fridge_door(k: Dictionary, part: String, w: float, y0: float, y1: float, name: String) -> void:
	var e := FK.s(k, "x_ware_enamel:" + part)
	var lin := FK.s(k, "x_enamel:" + part)
	var s := FK.s(k, "x_steel:%s_trim" % part)
	var h := y1 - y0
	var mid := Vector3(-w * 0.5, (y0 + y1) * 0.5, 0.0)
	var r := 0.042
	shell(e, mid + Vector3(0, 0, 0.068), Vector3(w, h, 0.108), r, MINT, 0.04, 2, [4])
	pressed(e, mid + Vector3(0, 0, 0.122), Basis(), w - r * 2.0, h - r * 2.0, [[0.0, 0.0, 0.0, 0.1], [0.012, 0.0, 0.0, 0.85], [0.026, 0.06, 0.0, 0.8, true], [0.031, 0.058, 0.0015, 0.3], [0.039, 0.054, 0.0065, 0.15],
			[0.047, 0.05, 0.008, 0.5], [0.075, 0.035, 0.008, 1.0, true]], MINT)
	# the seal: a ribbed grey rubber all round, shut between the door and the cabinet
	var rub := FK.s(k, "x_ware_rubber:%s_trim" % part)
	bead(rub, mid + Vector3(0, 0, 0.0065), Basis(), w - 0.03, h - 0.03, 0.03, Vector2(0.0065, 0.009), Color(0.36, 0.375, 0.39, 0.0))
	bead(rub, mid + Vector3(0, 0, 0.0065), Basis(), w - 0.062, h - 0.062, 0.02, Vector2(0.0065, 0.008), Color(0.36, 0.375, 0.39, 0.0))
	# inside: a moulded lining and its racks
	var ly0 := maxf(y0 + 0.07, 0.215)
	var ly1 := minf(y1 - 0.07, 1.76)
	FK.chunk(lin, Vector3(mid.x, (ly0 + ly1) * 0.5, -0.008), Vector3(w - 0.24, ly1 - ly0, 0.05), 0.02, LINER, Basis(), 0.0, 2)
	var racks := [ly0 + 0.1, ly0 + 0.5] if h > 0.8 else [ly0 + 0.08]
	if h > 1.3:
		racks.append(ly0 + 0.95)
	for y: float in racks:
		FK.chunk(lin, Vector3(mid.x, y, -0.07), Vector3(w - 0.34, 0.018, 0.1), 0.006, LINER, Basis(), 0.0, 2)
		for up: float in [0.045, 0.085]:
			P.hbox(s, Vector3(mid.x, y + up, -0.117), Vector3(w - 0.34, 0.007, 0.007), CHROME)
		for sx: float in [-1.0, 1.0]:
			P.hbox(lin, Vector3(mid.x + sx * (w - 0.34) * 0.5, y + 0.045, -0.075), Vector3(0.012, 0.1, 0.092), LINER)
	for i in (5 if part == "door_low" else 0):
		FK.into(FK.s(k, "x_moist:" + part), Transform3D(Basis(), Vector3(mid.x - 0.3 + 0.062 * i, float(racks[-1]) + 0.043, -0.07)), func(t: SurfaceTool) -> void:
			FK.egg(t, Vector3(0.025, 0.034, 0.025), Color(0.9, 0.76, 0.62, 0.35), 5, 8, 0.1 * i))
	# the handle: a cast grip standing out from two plates, screwed on
	var hx := -w + 0.15
	var tall := h > 0.9
	var hy0 := lerpf(y0, y1, 0.3 if tall else 0.22)
	var hy1 := lerpf(y0, y1, 0.72 if tall else 0.78)
	var face := 0.13
	var pts := []
	var thick := []
	for q: Array in [[0.0, 0.0, 0.019, 0.011], [0.035, 0.018, 0.0165, 0.0115], [0.085, 0.042, 0.016, 0.0115], [0.16, 0.0565, 0.018, 0.012], [0.3, 0.061, 0.0205, 0.0125], [0.5, 0.0625, 0.0215, 0.013], [0.7, 0.061, 0.0205, 0.0125], [0.84, 0.0565, 0.018, 0.012], [0.915, 0.042, 0.016, 0.0115], [0.965, 0.018, 0.0165, 0.0115], [1.0, 0.0, 0.019, 0.011]]:
		pts.append(Vector3(hx, lerpf(hy0, hy1, q[0]), face + 0.006 + float(q[1])))
		thick.append(Vector2(q[2], q[3]))
	FK.sweep(s, pts, thick, CHROME, 10, 0.2, Vector3.RIGHT)
	for q: Array in [[hy0, -1.0], [hy1, 1.0]]:
		FK.chunk(s, Vector3(hx, float(q[0]) + float(q[1]) * 0.02, face + 0.004), Vector3(0.058, 0.105, 0.012), 0.0055, CHROME, Basis(), 0.0, 2)
		rivet(s, Vector3(hx, float(q[0]) + float(q[1]) * 0.052, face + 0.0098), Vector3.BACK, 0.0085, CHROME, true)
	# hinges: a barrel with ball ends down the right edge, its leaf let into the door's side
	for y: float in [y0 + 0.12, y1 - 0.12]:
		FK.into(s, Transform3D(Basis(), Vector3(0.0125, y, 0.012)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0, -0.066, CHROME], [0.0085, -0.06], [0.0075, -0.05], [0.0135, -0.048], [0.0135, -0.018], [0.0112, -0.018], [0.0112, 0.018], [0.0135, 0.018], [0.0135, 0.048], [0.0075, 0.05], [0.0085, 0.06], [0.0, 0.066]], 10))
		FK.chunk(s, Vector3(0.001, y, 0.056), Vector3(0.007, 0.078, 0.076), 0.003, CHROME, Basis(), 0.0, 2)
		for q: Vector2 in [Vector2(0.024, 0.045), Vector2(-0.024, 0.045), Vector2(0.024, 0.078), Vector2(-0.024, 0.078)]:
			rivet(s, Vector3(0.0042, y + q.x, q.y), Vector3.RIGHT, 0.0065, CHROME, true, 6)
	if part == "door_top":
		_snow_badge(s, FK.s(k, "x_ware_enamel:%s_trim" % part), Vector3(mid.x + 0.07, mid.y, face))
	else:
		var by := y1 - 0.2 if h < 1.3 else y1 - 0.34
		FK.casing(s, Vector3(mid.x, by, face + 0.003), Vector3(0.36, 0.11, 0.012), 0.005, CHROME, Basis(), Vector2.ZERO, Vector2.ZERO, 1)
		var pr := FK.s(k, "x_print:%s_trim" % part)
		FK.card(pr, Vector3(mid.x, by, face + 0.0096), Vector2(0.32, 0.081), "badge")
		if h > 1.3:
			_snow_badge(s, FK.s(k, "x_ware_enamel:%s_trim" % part), Vector3(mid.x, y1 - 0.2, face), false)
		if name.ends_with("_decorated"):   # notes under magnets
			for nt: Array in [["note_1", -0.5, 0.8, 0.2, 0.26, -0.05], ["note_2", -0.95, 0.62, 0.28, 0.21, 0.07], ["note_3", -0.62, 0.43, 0.16, 0.2, -0.03]]:
				FK.card(pr, Vector3(nt[1], nt[2], face + 0.0018), Vector2(nt[3], nt[4]), nt[0], Basis(Vector3.BACK, nt[5]))
				FK.into(FK.s(k, "x_ware_enamel:%s_trim" % part), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(float(nt[1]), float(nt[2]) + float(nt[4]) * 0.41, face + 0.0018)), func(t: SurfaceTool) -> void:
					FK.turn(t, [[0.0, 0.0, Color(0.8, 0.16, 0.12, 1.0)], [0.02, 0.0], [0.022, 0.004], [0.02, 0.01], [0.0, 0.012]], 16))


# A round chrome badge with a snowflake on dark enamel, and three bright lines running out from each side of it.
static func _snow_badge(s: SurfaceTool, e: SurfaceTool, at: Vector3, lines := true) -> void:
	var up := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)
	FK.into(s, up, func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, -0.001, CHROME], [0.071, -0.001], [0.071, 0.006, null, true], [0.067, 0.0105], [0.062, 0.0105], [0.058, 0.007], [0.0, 0.0068, null, true]], 32))
	FK.into(e, up, func(t: SurfaceTool) -> void: FK.turn(t, [[0.0578, 0.0072, Color(0.07, 0.2, 0.27, 1.0)], [0.0, 0.0088]], 32))
	for i in 6:
		var b := Basis(Vector3.BACK, TAU * i / 6.0)
		P.hbox(s, at + b * Vector3(0, 0.025, 0.0095), Vector3(0.0052, 0.05, 0.005), CHROME, b)
		for sx: float in [-1.0, 1.0]:
			for q: Vector2 in [Vector2(0.026, 0.017), Vector2(0.038, 0.012)]:
				var arm := b * Basis(Vector3.BACK, sx * -0.95)
				P.hbox(s, at + b * Vector3(0, q.x, 0.0092) + arm * Vector3(0, q.y * 0.5, 0), Vector3(0.0038, q.y, 0.004), CHROME, arm)
	if not lines:
		return
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var y := at.y + 0.027 * (i - 1)
			var far := 0.4 if i == 1 else 0.32
			FK.sweep(s, [Vector3(at.x + sx * 0.079, y, at.z + 0.001), Vector3(at.x + sx * 0.1, y, at.z + 0.002), Vector3(at.x + sx * far * 0.75, y, at.z + 0.002), Vector3(at.x + sx * far, y, at.z + 0.0005)],
					[Vector2(0.0035, 0.004), Vector2(0.0058, 0.0055), Vector2(0.0042, 0.005), Vector2(0.0008, 0.001)], CHROME, 6, 0.0, Vector3.UP)


# Opened, it shows an empty inside: a white-lined compartment, glass shelves on runners, a crisper, a lamp.
static func _fridge_inside(k: Dictionary, mid_y: float, front: float, hole: Vector2, deep: float) -> void:
	var s := FK.s(k, "x_steel")
	var lin := FK.s(k, "x_enamel")
	P.cavity(lin, Vector3(0.0, mid_y, front), hole.x, hole.y, deep, LINER)
	for y: float in [0.62, 1.02, 1.42]:
		P.hbox(FK.s(k, "x_glass"), Vector3(0.0, y, front - deep * 0.5 - 0.06), Vector3(hole.x - 0.012, 0.01, deep - 0.16), Color(0.78, 0.9, 0.9, 0.12))
		P.hbox(s, Vector3(0.0, y + 0.002, front - 0.15), Vector3(hole.x - 0.012, 0.022, 0.018), CHROME)
		for sx: float in [-1.0, 1.0]:
			P.hbox(lin, Vector3(sx * (hole.x * 0.5 - 0.009), y - 0.014, front - deep * 0.5), Vector3(0.018, 0.012, deep - 0.06), LINER.darkened(0.12))
	var cy0 := mid_y - hole.y * 0.5
	P.hbox(lin, Vector3(0.0, cy0 + 0.2, front - deep * 0.5 - 0.06), Vector3(hole.x - 0.03, 0.012, deep - 0.16), LINER.darkened(0.06))
	P.hbox(FK.s(k, "x_glass"), Vector3(0.0, cy0 + 0.1, front - 0.17), Vector3(hole.x - 0.05, 0.17, 0.012), Color(0.7, 0.88, 0.86, 0.2))
	FK.chunk(lin, Vector3(0.0, cy0 + 0.18, front - 0.158), Vector3(hole.x * 0.5, 0.022, 0.024), 0.008, LINER.darkened(0.1), Basis(), 0.0, 2)
	FK.into(FK.s(k, "x_wax"), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.0, mid_y + hole.y * 0.5, front - 0.3)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.05, 0.0, Color(1.0, 0.95, 0.8, 1.0)], [0.045, 0.02], [0.0, 0.03]], 16))


# Behind: the coil that sheds its heat, on a frame of wires, and the flex.
static func _fridge_back(k: Dictionary, D: float) -> void:
	var st := FK.s(k, "x_ware_rubber")
	var black := Color(0.13, 0.13, 0.14, 1.0)
	var z := -D * 0.5 + 0.0145
	var pts := []
	for i in 9:
		var y := 0.42 + 0.14 * i
		var sx := 1.0 if i % 2 == 0 else -1.0
		pts.append(Vector3(-sx * 0.52, y, z))
		pts.append(Vector3(sx * 0.52, y, z))
		if i < 8:
			for j in range(1, 6):
				var a := -PI * 0.5 + PI * j / 6.0
				pts.append(Vector3(sx * (0.52 + 0.06 * cos(a)), y + 0.07 + 0.07 * sin(a), z))
	FK.sweep(st, pts, pts.map(func(_p): return 0.0075), black, 6, 0.0, Vector3.BACK)
	for i in 13:
		P.hbox(st, Vector3(-0.48 + 0.08 * i, 0.98, z - 0.0095), Vector3(0.0045, 1.22, 0.0045), black)
	FK.chunk(st, Vector3(-0.4, 0.24, z), Vector3(0.26, 0.17, 0.028), 0.01, black, Basis(), 0.0, 2)
	FK.sweep(st, [Vector3(-0.4, 0.16, z), Vector3(-0.41, 0.08, z), Vector3(-0.44, 0.02, z + 0.004), Vector3(-0.5, 0.008, z + 0.01), Vector3(-0.62, 0.008, z + 0.012)], [0.008, 0.008, 0.008, 0.008, 0.008], RUBBER, 6)


# ---------------------------------------------------------------- bowls

# A bowl 0.71 across (k: how wide): a bare clay foot, the painted band round its outside, two lines inside the rim.
static func bowl(st: SurfaceTool, k := 1.0, seed := 0.1, col := IVORY) -> void:
	var u := col.darkened(0.03)
	spin(st, [[0.0, 0.012, u, 2.0], [0.138 * k, 0.012, null, 2.2], [0.146 * k, 0.0, CLAY, 2.25, true], [0.178 * k, 0.0, null, 2.3], [0.186 * k, 0.0125, u, 2.35, true], [0.23 * k, 0.036, null, 2.5], [0.27 * k, 0.07, null, 2.6],
			[0.299 * k, 0.107, null, 2.7], [0.3185 * k, 0.14, null, 2.8], [0.3185 * k, 0.14, null, 0.73], [0.334 * k, 0.1725, null, 0.83], [0.3465 * k, 0.206, null, 0.932], [0.3535 * k, 0.2225, null, 0.985], [0.355 * k, 0.2265, null, 1.0]], 44, seed)
	spin(st, [[0.355 * k, 0.2265, col, 1.0], [0.3525 * k, 0.2302, null, 0.99], [0.347 * k, 0.229, null, 0.975], [0.3405 * k, 0.2165, null, 0.9255], [0.3405 * k, 0.2165, null, 2.0], [0.3335 * k, 0.2, null, 2.03], [0.311 * k, 0.15, null, 2.2],
			[0.283 * k, 0.11, null, 2.3], [0.25 * k, 0.075, null, 2.4], [0.205 * k, 0.0505, null, 2.5], [0.16 * k, 0.0345, null, 2.6], [0.14 * k, 0.031, null, 2.65], [0.0, 0.03, null, 0.0]], 44, seed, 0.355 * k)


# The end of a bowl of soup: a shallow pool, splashes dried up the side, two peas and a coin of carrot.
static func dregs(k: Dictionary) -> void:
	var wet := FK.s(k, "x_moist")
	var soup := Color(0.7, 0.4, 0.14, 0.95)
	FK.turn(wet, [[0.205, 0.0405, soup.darkened(0.12)], [0.172, 0.0428, soup], [0.0, 0.0415, soup.lightened(0.06)]], 36, 0.3)
	for e: Array in [[0.5, 0.098, 0.034, 1.0], [0.95, 0.118, 0.016, 2.0], [2.6, 0.09, 0.026, 3.0], [3.5, 0.13, 0.02, 4.0], [4.9, 0.105, 0.036, 5.0], [5.5, 0.085, 0.015, 6.0]]:
		var a: float = e[0]
		var y: float = e[1]
		var r := lerpf(0.25, 0.311, (y - 0.075) / 0.075)
		var out := Vector3(-cos(a) * 0.78, 0.62, -sin(a) * 0.78)
		FK.into(wet, Transform3D(_toward(out), Vector3(cos(a) * r, y, sin(a) * r)), func(t: SurfaceTool) -> void:
			var wob := func(_v: float, b: float) -> float: return 1.0 + 0.22 * sin(b * 2.0 + float(e[3])) + 0.1 * sin(b * 5.0 + float(e[3]) * 2.0)
			FK.turn(t, [[float(e[2]), -0.004, soup.darkened(0.18)], [float(e[2]) * 0.9, 0.0022, soup.darkened(0.08)], [0.0, 0.0026, soup]], 18, 0.2, wob))
	FF.peas(k, Vector3(-0.07, 0.04, 0.05), 0.017, 2, 0.03)
	FK.place(k, Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0.075, 0.045, -0.04)), func(kk: Dictionary) -> void: FF.carrot_coin(kk, 0.034, 0.016, 0.2, 14))


# ---------------------------------------------------------------- pans and lids

# A pan of spun steel (deep: a saucepan), its handle a strap riveted on, out along +z: r its rim, h its height, reach the
# handle's. grip: a black grip on the strap.
static func pan(k: Dictionary, r: float, h: float, reach: float, col: Color, grip := false) -> void:
	var st := FK.s(k, "x_ware_metal")
	var base := Color(STEEL.r, STEEL.g, STEEL.b, 1.0).darkened(0.05)
	var t := maxf(r * 0.024, 0.0065)
	var deep := h > r * 0.6
	var fl := r * (0.94 if deep else 0.82)
	var bow := 0.0 if deep else 0.18
	var wall := func(q: float) -> float: return lerpf(fl, r, q + bow * sin(q * PI))   # (its radius, q up the wall)
	var y0 := h * 0.12
	var y1 := h - 0.012
	var o := [[0.0, 0.003, base, 0.0], [fl * 0.88, 0.003, null, 0.0], [fl * 0.9, 0.0, null, 0.0], [fl * 0.945, 0.0, null, 0.01], [fl * 0.978, h * 0.035, col, 0.05], [fl, y0, null, 0.14]]
	for i in range(1, 5):
		o.append([wall.call(i / 4.0), lerpf(y0, y1, i / 4.0), null, lerpf(0.14, 0.93, i / 4.0)])
	o.append_array([[r + t * 0.6, h - 0.0085, null, 0.96], [r + t * 0.95, h - 0.0038, null, 0.985], [r + t * 0.6, h - 0.0004, null, 1.0], [r, h, null, 1.0], [r - t * 0.6, h - 0.002, null, 1.01], [r - t, h - 0.009, null, 1.03]])
	spin(st, o, 48, 0.1)
	var i := [[r - t, h - 0.009, col, 2.0]]
	for q: float in [0.7, 0.4, 0.12]:
		i.append([float(wall.call(q)) - t, lerpf(y0, y1, q) + 0.004, null, 2.0 + 0.55 * (1.0 - q)])
	i.append_array([[fl - t - 0.004, 0.021, null, 2.62], [fl - t - 0.014, 0.0135, null, 2.66], [fl - t - 0.03, 0.0115, null, 2.72], [0.0, 0.0115, null, 3.0]])
	spin(st, i, 48, 0.1)
	# the handle: a plate on the wall, a strap drawn in and spread again, an eye to hang it by
	var ya := h - (0.05 if deep else 0.036)
	var q := (ya - y0) / (y1 - y0)
	var lean := atan2(r - fl, y1 - y0)
	var out := Vector3(0.0, -sin(lean), cos(lean))
	var at := Vector3(0.0, ya, wall.call(q))
	as_v(st, Transform3D(), 5.0, func(s: SurfaceTool) -> void: FK.chunk(s, at + out * 0.002, Vector3(0.074, 0.046, 0.012), 0.005, col, Basis(Vector3.RIGHT, lean), 0.3, 2))
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var up := Vector3(sx * 0.0265, 0.0, 0.0) + Vector3(0.0, cos(lean), sin(lean)) * sy * 0.0125
			rivet(st, at + out * 0.008 + up, out, 0.0062, col, false, 8)
			rivet(st, at - out * (t + 0.0005) + up, -out, 0.0062, col, false, 8)
	var z1 := r + 0.04 + 0.987 * (reach - 0.06)
	var yb := h - 0.018 + 0.159 * (reach - 0.06)
	var on := func(f: float) -> Vector3: return Vector3(0.0, lerpf(at.y, yb, f) + 0.012 * sin(f * PI), lerpf(at.z + 0.003, z1, f))
	var pts := []
	var thick := []
	for e: Array in [[0.0, 0.0155, 0.006], [0.07, 0.0125, 0.0058], [0.16, 0.0108, 0.0058], [0.3, 0.0112, 0.006], [0.48, 0.0138, 0.0064], [0.68, 0.0165, 0.0066], [0.86, 0.017, 0.0062], [0.95, 0.0145, 0.0058], [1.0, 0.0095, 0.005]]:
		pts.append(on.call(e[0]))
		thick.append(Vector2(e[1], e[2]))
	as_v(st, Transform3D(), 5.0, func(s: SurfaceTool) -> void: FK.sweep(s, pts, thick, col, 10, 0.2))
	var eye := []
	var lie := Basis(Vector3.RIGHT, -0.13)
	for j in 15:
		var a := TAU * j / 14.0
		eye.append(on.call(1.0) + lie * Vector3(sin(a) * 0.0125, 0.0, 0.009 - cos(a) * 0.0125))
	as_v(st, Transform3D(), 5.0, func(s: SurfaceTool) -> void: FK.sweep(s, eye, eye.map(func(_p): return 0.0034), col, 6, 0.2, Vector3.UP, false))
	if grip:
		var gp := []
		var gt := []
		for e: Array in [[0.3, 0.0128, 0.009], [0.33, 0.0155, 0.0115], [0.45, 0.0168, 0.0125], [0.6, 0.0188, 0.0132], [0.78, 0.0205, 0.0128], [0.89, 0.0195, 0.0118], [0.925, 0.016, 0.0088]]:
			gp.append(on.call(e[0]))
			gt.append(Vector2(e[1], e[2]))
		FK.sweep(FK.s(k, "x_plastic"), gp, gt, BLACK, 12, 0.0)
		for f: float in [0.42, 0.8]:
			rivet(FK.s(k, "x_steel"), (on.call(f) as Vector3) + lie * Vector3(0.0, 0.0125, 0.0), lie * Vector3.UP, 0.0058, CHROME, false, 8)


# A cast-iron skillet all in one piece: two pouring lips, a teardrop eye at the end of its handle.
static func skillet(k: Dictionary, r: float, h: float, reach: float) -> void:
	var st := FK.s(k, "x_ware_rubber")
	var fl := r * 0.82
	var m := fl + (r - fl) * 0.42
	var lips := func(v: float, a: float) -> float:   # (v 0.52 is the rim)
		var side := minf(absf(a), minf(absf(a - PI), absf(a - TAU)))
		return 1.0 + 0.032 * exp(-pow((v - 0.52) / 0.045, 2.0)) * exp(-pow(side / 0.13, 2.0))
	FK.turn(st, [[0.0, 0.004, IRON], [fl * 0.9, 0.004], [fl * 0.915, 0.0], [fl * 0.965, 0.0], [fl, 0.006], [m, h * 0.42], [r - 0.004, h * 0.8], [r, h * 0.84], [r + 0.005, h * 0.88], [r + 0.0055, h - 0.004], [r + 0.0025, h], [r - 0.006, h],
			[r - 0.0095, h - 0.004], [r - 0.014, h * 0.8], [m - 0.0105, h * 0.44], [fl - 0.006, 0.022], [fl - 0.018, 0.0135], [fl - 0.034, 0.0115], [0.0, 0.0115]], 48, 0.2, lips)
	var z1 := r + 0.04 + 0.987 * (reach - 0.06)
	var yb := h - 0.018 + 0.159 * (reach - 0.06)
	var on := func(f: float) -> Vector3: return Vector3(0.0, lerpf(h * 0.74, yb, f) + 0.01 * sin(f * PI), lerpf(r - 0.012, z1, f))
	var pts := []
	var thick := []
	for e: Array in [[0.0, 0.034, 0.014], [0.06, 0.024, 0.0125], [0.14, 0.0155, 0.0105], [0.26, 0.0125, 0.0095], [0.42, 0.0135, 0.0092], [0.6, 0.0165, 0.0092], [0.74, 0.0185, 0.009], [0.83, 0.0175, 0.0082], [0.86, 0.013, 0.007]]:
		pts.append(on.call(e[0]))
		thick.append(Vector2(e[1], e[2]))
	FK.sweep(st, pts, thick, IRON, 10, 0.2)
	var eye := []
	var lie := Basis(Vector3.RIGHT, -0.14)
	for j in 17:
		var a := TAU * j / 16.0
		eye.append((on.call(0.93) as Vector3) + lie * Vector3(sin(a) * 0.0145 * (1.0 - 0.18 * cos(a)), 0.0, -cos(a) * 0.027))
	FK.sweep(st, eye, eye.map(func(_p): return Vector2(0.0068, 0.0066)), IRON, 8, 0.2, Vector3.UP, false)


# A lid: a rolled rim that hooks over the pot's, a step, a dome with a ring pressed in it, a steam vent, a knob on a flange.
# across: how much wider it is along x.
static func lid(k: Dictionary, r: float, h: float, col: Color, across := 1.0) -> void:
	var st := FK.s(k, "x_ware_metal")
	var inn := STEEL if col.a > 0.5 else col
	FK.into(st, Transform3D(Basis().scaled(Vector3(across, 1.0, 1.0)), Vector3.ZERO), func(t: SurfaceTool) -> void:
		spin(t, [[0.0, h * 0.5, inn, 2.62], [r * 0.32, h * 0.46, null, 2.5], [r * 0.68, h * 0.3, null, 2.3], [r * 0.88, 0.02, null, 2.15], [r * 0.905, 0.006, null, 2.1], [r * 0.915, 0.0, null, 2.1], [r * 0.985, 0.0, col, 1.06], [r * 0.998, 0.0035, null, 1.025],
				[r, 0.008, null, 0.99], [r * 0.99, 0.0125, null, 1.025], [r * 0.96, 0.0135, null, 1.05]], 48, 0.1)
		spin(t, [[r * 0.96, 0.0135, col, 1.05], [r * 0.942, 0.016, null, 1.06], [r * 0.925, 0.0235, null, 1.08], [r * 0.895, h * 0.215 + 0.004, null, 1.11], [r * 0.79, h * 0.31, null, 1.18], [r * 0.775, h * 0.31 + 0.0035, null, 1.19], [r * 0.755, h * 0.33 + 0.0035, null, 1.2],
				[r * 0.74, h * 0.345, null, 1.21], [r * 0.55, h * 0.445, null, 1.29], [r * 0.32, h * 0.52, null, 1.38], [0.0, h * 0.56, null, 1.48]], 48, 0.1))
	# the knob, screwed down through a flange
	var metal := BRASS if col == COPPER else CHROME
	var s := FK.s(k, "x_steel")
	var y := h * 0.545
	FK.turn(s, [[r * 0.115, y - 0.004, metal], [r * 0.112, y + 0.003], [r * 0.07, y + 0.006], [r * 0.052, y + 0.014], [r * 0.05, h * 0.72], [0.0, h * 0.72]], 18)
	var head := [[0.0, h * 0.7, null], [r * 0.075, h * 0.7], [r * 0.125, h * 0.755], [r * 0.15, h * 0.83], [r * 0.147, h * 0.9], [r * 0.115, h * 0.965], [r * 0.06, h * 0.985]]
	if col == COPPER:
		head[0][2] = metal
		FK.turn(s, head + [[0.0, h * 0.99]], 20)
	else:
		head[0][2] = BLACK
		FK.turn(FK.s(k, "x_plastic"), head + [[0.0, h * 0.985]], 20)
	rivet(s, Vector3(0.0, h * 0.984, 0.0), Vector3.UP, r * 0.036, metal, true, 12)
	# the vent: an eyelet with a dark hole
	var vx := r * 0.47
	FK.into(s, Transform3D(Basis(Vector3.BACK, -0.17), Vector3(vx * across, h * 0.478, 0.0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0105, -0.002, metal], [0.0105, 0.002], [0.0085, 0.0036], [0.0055, 0.0032], [0.005, 0.001], [0.0, 0.001, Color(0.03, 0.03, 0.03, 0.0), true]], 12))


# ---------------------------------------------------------------- the knife

# Rounded slabs joined end to end up the y axis: rings [[y, middle x, width x, depth z], ...], closed at both ends.
static func loft(st: SurfaceTool, rings: Array, col: Color, round := 0.4, per := 3) -> void:
	var g := []
	for e: Array in rings:
		g.append(P.round_rect(e[2], e[3], minf(e[2], e[3]) * round, per).map(func(p: Vector2) -> Array: return [Vector3(float(e[1]) + p.x, e[0], p.y), col, Vector2(p.x, e[0])]))
	var n: int = g[0].size()
	FK.grp(st, 0.3)
	for i in g.size() - 1:
		for j in n:
			var q := [g[i][j], g[i][(j + 1) % n], g[i + 1][(j + 1) % n], g[i + 1][j]]
			var out: Vector3 = (q[0][0] + q[1][0]) * 0.5 - Vector3(rings[i][1], rings[i][0], 0.0)
			FK.quad(st, q[0], q[1], q[2], q[3], out)
	for i: int in [0, g.size() - 1]:
		FK.grp(st, 0.3)
		var hub := [Vector3(rings[i][1], rings[i][0], 0.0), col, Vector2.ZERO]
		for j in n:
			FK.tri(st, hub, g[i][j], g[i][(j + 1) % n], Vector3.DOWN if i == 0 else Vector3.UP)


# A cook's knife standing on its handle: the tang between two walnut scales, a bolster, a blade ground thin to a bright edge.
static func knife(k: Dictionary, h := 0.86) -> void:
	var b := FK.s(k, "x_ware_sheet")
	var s := FK.s(k, "x_steel")
	var hh := h * 0.33
	var walnut := Color(0.24, 0.155, 0.11)
	loft(s, [[0.0, 0.0, 0.05, 0.03], [0.0025, 0.0, 0.0585, 0.0385], [0.013, 0.0, 0.0605, 0.0405], [0.0145, 0.0, 0.0595, 0.0395]], CHROME)
	var grip := [[0.0135, 0.0, 0.0605, 0.0385], [0.03, 0.001, 0.063, 0.0405], [0.075, -0.0012, 0.0575, 0.0405], [0.13, -0.002, 0.0535, 0.0385], [0.185, 0.0, 0.0565, 0.0385], [0.235, 0.002, 0.0605, 0.0375], [0.274, 0.0025, 0.0605, 0.0345]]
	loft(FK.s(k, "x_wood"), grip, walnut)
	loft(s, grip.map(func(e: Array) -> Array: return [e[0], e[1], float(e[2]) + 0.0012, 0.0046]), CHROME, 0.1, 1)   # (the tang, a hair proud of the wood)
	for y: float in [0.062, 0.142, 0.222]:
		for sz: float in [-1.0, 1.0]:
			rivet(s, Vector3(0.0, y, sz * (0.0196 if y < 0.1 else 0.0188)), Vector3(0, 0, sz), 0.0072, BRASS, false, 12)
	loft(s, [[0.268, 0.003, 0.0615, 0.0365], [0.2745, 0.0045, 0.066, 0.0385], [0.287, 0.006, 0.069, 0.034], [0.299, 0.0065, 0.0685, 0.0205], [0.309, 0.0065, 0.066, 0.0125]], CHROME)
	# the blade, in strips from spine to edge: a bevelled spine, the flat, the ground bevel
	var y0 := hh + 0.016
	var rows := []
	var n := 20
	for i in n + 1:
		var t := float(i) / n
		t = t + 0.06 * sin(t * PI)   # (closer together toward the point, where it bends)
		var back := lerpf(-0.028, 0.0125, pow(clampf((t - 0.62) / 0.38, 0.0, 1.0), 2.0))
		var edge := lerpf(0.153, 0.0125, pow(t, 2.5))
		var th := lerpf(0.0052, 0.0014, t)
		var w := edge - back
		if i == n:
			rows.append([[back, 0.0], [back, 0.0], [back, 0.0], [back, 0.0]])
		else:
			rows.append([[back, th * 0.7], [back + minf(0.003, w * 0.1), th], [edge - minf(0.0125, w * 0.3), th * 0.36], [edge, 0.0]])
		rows[-1].append(lerpf(y0, h, t))
	for sz: float in [-1.0, 1.0]:
		for c in 3:
			FK.grp(b, 0.3)
			var col: Color = [Color(0.86, 0.87, 0.89, 0.0), Color(0.77, 0.78, 0.8, 1.0), Color(1.0, 1.0, 1.0, 0.0)][c]
			for i in n:
				var q := []
				for e: Vector2i in [Vector2i(i, c), Vector2i(i, c + 1), Vector2i(i + 1, c + 1), Vector2i(i + 1, c)]:
					q.append([Vector3(rows[e.x][e.y][0], rows[e.x][4], float(rows[e.x][e.y][1]) * sz), col, Vector2(10.0 + float(rows[e.x][e.y][0]), rows[e.x][4])])
				if not _same(q[2], q[3]):
					FK.tri(b, q[0], q[2], q[3], Vector3(0, 0, sz))
				FK.tri(b, q[0], q[1], q[2], Vector3(0, 0, sz))
	FK.grp(b, 0.3)
	var bright := Color(0.88, 0.89, 0.91, 0.0)
	for i in n:   # along the spine
		var q := []
		for e: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
			q.append([Vector3(rows[e[0]][0][0], rows[e[0]][4], float(rows[e[0]][0][1]) * float(e[1])), bright, Vector2(10.0, rows[e[0]][4])])
		if i < n - 1:
			FK.quad(b, q[0], q[1], q[2], q[3], Vector3.LEFT + Vector3.UP * 0.2)
		else:
			FK.tri(b, q[0], q[1], q[2], Vector3.LEFT + Vector3.UP * 0.2)
	FK.grp(b, 0.3)
	for c in 3:   # across the heel
		var q := []
		for e: Array in [[c, -1.0], [c, 1.0], [c + 1, 1.0], [c + 1, -1.0]]:
			q.append([Vector3(rows[0][e[0]][0], y0, float(rows[0][e[0]][1]) * float(e[1])), bright, Vector2(10.0 + float(rows[0][e[0]][0]), e[1])])
		FK.tri(b, q[0], q[1], q[2], Vector3.DOWN)
		if c < 2:
			FK.tri(b, q[0], q[2], q[3], Vector3.DOWN)


# ---------------------------------------------------------------- steel tables and sinks

# Bands between rounded rectangles, each with a middle of its own: loops [[middle, w, h, corner radius, alpha, new group?], ...] in the
# plane of bas.x and bas.y, their faces turned toward `out`; fill: the last one closed.
static func bands(st: SurfaceTool, loops: Array, col: Color, bas: Basis, out: Vector3, fill := true, per := 4) -> void:
	var g := []
	for e: Array in loops:
		g.append(P.round_rect(e[1], e[2], e[3], per).map(func(p: Vector2) -> Array: return [(e[0] as Vector3) + bas * Vector3(p.x, p.y, 0.0), Color(col.r, col.g, col.b, e[4]), p]))
	var n: int = g[0].size()
	for i in g.size() - 1:
		if i == 0 or loops[i].size() > 5 and loops[i][5]:
			FK.grp(st)
		for j in n:
			var q := [g[i][j], g[i][(j + 1) % n], g[i + 1][(j + 1) % n], g[i + 1][j]]
			if not _same(q[2], q[3]):
				FK.tri(st, q[0], q[2], q[3], out)
			if not _same(q[0], q[1]):
				FK.tri(st, q[0], q[1], q[2], out)
	if not fill:
		return
	var last: Array = loops[-1]
	FK.grp(st)
	var hub := [last[0], Color(col.r, col.g, col.b, last[4]), Vector2.ZERO]
	for j in n:
		if not _same(g[-1][j], g[-1][(j + 1) % n]):
			FK.tri(st, hub, g[-1][j], g[-1][(j + 1) % n], out)


# Four round legs in sockets under the top, on bullet feet, folded aprons between them and a shelf low down.
static func _legs(k: Dictionary, w: float, d: float) -> void:
	var st := FK.s(k, "x_ware_sheet")
	var s := FK.s(k, "x_steel")
	var dim := Color(STEEL.r, STEEL.g, STEEL.b, 1.0).darkened(0.07)
	var lx := w * 0.5 - 0.07
	var lz := d * 0.5 - 0.07
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var at := Vector3(sx * lx, 0.0, sz * lz)
			FK.into(st, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.0205, 0.044, STEEL], [0.0205, 0.69]], 14)
				FK.turn(t, [[0.0205, 0.606, dim], [0.029, 0.61], [0.0305, 0.616], [0.0305, 0.684], [0.05, 0.688, null, true], [0.053, 0.692], [0.053, 0.7005]], 14)
				FK.turn(t, [[0.0205, 0.155, dim], [0.0285, 0.16], [0.0285, 0.187]], 14)
				FK.turn(t, [[0.0285, 0.213, dim], [0.0285, 0.232], [0.0205, 0.237]], 14))
			FK.into(s, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.0, 0.0, CHROME], [0.0185, 0.0], [0.0215, 0.004], [0.0205, 0.018], [0.0205, 0.021], [0.026, 0.024, null, true], [0.026, 0.04], [0.0205, 0.045]], 12))
			rivet(s, at + Vector3(sx * 0.0302, 0.65, 0.0), Vector3(sx, 0, 0), 0.0068, CHROME, true, 8)
		P.hbox(st, Vector3(sx * lx, 0.655, 0.0), Vector3(0.022, 0.078, d - 0.2), dim)
		P.hbox(st, Vector3(sx * (lx - 0.014), 0.6205, 0.0), Vector3(0.036, 0.007, d - 0.203), dim)
	for sz: float in [-1.0, 1.0]:
		P.hbox(st, Vector3(0.0, 0.655, sz * lz), Vector3(w - 0.2, 0.078, 0.022), dim)
		P.hbox(st, Vector3(0.0, 0.6205, sz * (lz - 0.014)), Vector3(w - 0.203, 0.007, 0.036), dim)
		for sx: float in [-1.0, 1.0]:
			rivet(s, Vector3(sx * (lx - 0.06), 0.655, sz * (lz + 0.0108)), Vector3(0, 0, sz), 0.0075, CHROME, false, 8)
	shell(st, Vector3(0.0, 0.2, 0.0), Vector3(w - 0.12, 0.03, d - 0.12), 0.009, STEEL.darkened(0.04), 0.05, 2)


static func work_table(k: Dictionary, name: String) -> void:
	var large := "_large" in name
	var w := 2.25 if large else 1.5
	var d := 1.5
	var st := FK.s(k, "x_ware_sheet")
	var s := FK.s(k, "x_steel")
	_legs(k, w, d)
	if "sink" in name:
		_sink_top(k, w, d, large)
	elif "kitchentable_B" in name:   # enamelled mint green, banded in steel
		shell(FK.s(k, "x_ware_enamel"), Vector3(0.0, 0.725, 0.0), Vector3(w - 0.012, 0.05, d - 0.012), 0.013, MINT, 0.05, 3)
		shell(st, Vector3(0.0, 0.722, 0.0), Vector3(w, 0.03, d), 0.0055, STEEL, 0.02, 1, [2])
		var n := 5 if large else 4
		for i in n:
			for sz: float in [-1.0, 1.0]:
				rivet(s, Vector3(lerpf(-w * 0.5 + 0.12, w * 0.5 - 0.12, i / (n - 1.0)), 0.722, sz * (d * 0.5 - 0.0004)), Vector3(0, 0, sz), 0.006, CHROME, true, 8)
	else:
		shell(st, Vector3(0.0, 0.725, 0.0), Vector3(w, 0.05, d), 0.015, STEEL, 0.05, 3)


# The top with a bowl pressed in it at (bx, 0.1): 0.26 deep, its floor 0.82 of its mouth. Draining ribs on the large one.
static func _sink_top(k: Dictionary, w: float, d: float, large: bool) -> void:
	var st := FK.s(k, "x_ware_sheet")
	var s := FK.s(k, "x_steel")
	var bw := 0.8 if large else 0.9
	var bd := 0.62
	var bx := 0.55 if large else 0.0
	var r := 0.015
	var rim := r * 2.24   # where the shell leaves off: its roll and its lip, both sides
	var level := Basis(Vector3.RIGHT, -PI * 0.5)
	shell(st, Vector3(0.0, 0.725, 0.0), Vector3(w, 0.05, d), r, STEEL, 0.05, 3, [2, 3])
	var at := func(y: float) -> Vector3: return Vector3(bx, y, 0.1)
	var fw := bw * 0.82
	var fd := bd * 0.82
	bands(st, [[Vector3(0, 0.75, 0), w - rim, d - rim, 0.0, 0.1], [Vector3(0, 0.75, 0), w - r * 2.0 - 0.09, d - r * 2.0 - 0.09, 0.0, 1.0], [at.call(0.75), bw + 0.05, bd + 0.05, 0.09, 1.0], [at.call(0.75), bw + 0.022, bd + 0.022, 0.078, 0.3]], STEEL, level, Vector3.UP, false)
	bands(st, [[at.call(0.75), bw + 0.022, bd + 0.022, 0.078, 0.1], [at.call(0.7478), bw + 0.009, bd + 0.009, 0.073, 0.0], [at.call(0.7415), bw, bd, 0.07, 0.0], [at.call(0.72), bw - 0.01, bd - 0.01, 0.068, 0.7], [at.call(0.64), lerpf(bw, fw, 0.4), lerpf(bd, fd, 0.4), 0.072, 1.0],
			[at.call(0.53), fw + 0.034, fd + 0.034, 0.08, 1.0], [at.call(0.503), fw + 0.012, fd + 0.012, 0.075, 0.7], [at.call(0.4925), fw - 0.03, fd - 0.03, 0.06, 0.7], [at.call(0.4915), fw - 0.075, fd - 0.075, 0.05, 1.0], [at.call(0.4905), 0.12, 0.12, 0.0599, 1.0]], STEEL.darkened(0.05), level, Vector3.UP + Vector3.ZERO)
	# its outside, down through the underside of the top
	bands(st, [[Vector3(0, 0.7, 0), w - rim, d - rim, 0.0, 1.0], [at.call(0.7), bw + 0.012, bd + 0.012, 0.075, 1.0], [at.call(0.7), bw + 0.012, bd + 0.012, 0.075, 1.0, true], [at.call(0.52), fw + 0.045, fd + 0.045, 0.085, 1.0], [at.call(0.492), fw + 0.02, fd + 0.02, 0.08, 1.0],
			[at.call(0.483), fw - 0.03, fd - 0.03, 0.06, 1.0]], STEEL.darkened(0.12), level, Vector3.DOWN)
	# the drain: a bright flange, a dark strainer with a cross in it; under it the trap, and the waste down to the floor
	FK.into(s, Transform3D(Basis(), at.call(0.4903)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.05, 0.0, CHROME], [0.0475, 0.0035], [0.036, 0.0042], [0.031, 0.0012], [0.0, 0.0012, Color(0.05, 0.05, 0.055, 0.0), true]], 20)
		for i in 2:
			P.hbox(t, Vector3(0, 0.0026, 0), Vector3(0.062, 0.0024, 0.0075), CHROME, Basis(Vector3.UP, PI * 0.5 * i + 0.4)))
	var dn := Vector3(bx, 0.0, 0.1)
	var pipe := [dn + Vector3(0, 0.484, 0), dn + Vector3(0, 0.37, 0)]
	for i in range(1, 9):
		var a := PI * i / 8.0
		pipe.append(dn + Vector3(0.0, 0.37 - 0.055 * sin(a), -0.055 + 0.055 * cos(a)))
	pipe.append_array([dn + Vector3(0, 0.4, -0.11), dn + Vector3(0, 0.425, -0.118), dn + Vector3(0, 0.434, -0.14), dn + Vector3(0, 0.434, -0.2), dn + Vector3(0, 0.425, -0.222), dn + Vector3(0, 0.4, -0.23), dn + Vector3(0, 0.0, -0.23)])
	FK.sweep(s, pipe, pipe.map(func(_p): return 0.0175), Color(0.84, 0.85, 0.87, 0.25), 10, 0.0, Vector3.RIGHT, false)
	for e: Array in [[Vector3(0, 0.455, 0), 0.024], [Vector3(0, 0.372, -0.11), 0.024], [Vector3(0, 0.216, -0.23), 0.04], [Vector3(0, 0.001, -0.23), 0.045]]:
		FK.into(s, Transform3D(Basis(), dn + (e[0] as Vector3)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0174, 0.0, CHROME], [float(e[1]), 0.0], [float(e[1]), 0.006 if float(e[1]) > 0.03 else 0.022, null, true], [0.0174, 0.012 if float(e[1]) > 0.03 else 0.028]], 12))
	tap(k, Vector3(bx, 0.75, -0.45), 0.6, 0.34)
	if large:
		for i in 9:   # the draining board's ribs
			var x := -0.95 + 0.11 * i
			FK.sweep(st, [Vector3(x, 0.7495, -0.21), Vector3(x, 0.7497, -0.18), Vector3(x, 0.7497, 0.38), Vector3(x, 0.7495, 0.41)], [Vector2(0.006, 0.001), Vector2(0.019, 0.0062), Vector2(0.019, 0.0062), Vector2(0.006, 0.001)], Color(STEEL.r, STEEL.g, STEEL.b, 0.55), 10, 0.1)
	shell(st, Vector3(0.0, 0.783, -d * 0.5 + 0.0165), Vector3(w - 0.004, 0.124, 0.027), 0.008, STEEL.darkened(0.03), 0.03, 2)   # an upstand at the back


# A mixer tap: a deck plate, two valves with levers (red and blue), a swan neck pouring toward +z.
static func tap(k: Dictionary, at: Vector3, h: float, reach: float) -> void:
	var s := FK.s(k, "x_steel")
	FK.into(s, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		FK.casing(t, Vector3(0, 0.0065, 0), Vector3(0.45, 0.014, 0.084), 0.006, CHROME, Basis(), Vector2.ZERO, Vector2.ZERO, 2)
		FK.turn(t, [[0.037, 0.012, CHROME], [0.037, 0.02], [0.029, 0.03], [0.026, 0.07], [0.031, 0.073, null, true], [0.031, 0.088], [0.0225, 0.097], [0.017, 0.099]], 18)
		var pts := [Vector3(0, 0.09, 0), Vector3(0, h - reach * 0.5, 0)]
		for i in range(1, 13):
			var a := PI * i / 12.0
			pts.append(Vector3(0.0, h - reach * 0.5 + sin(a) * reach * 0.5, reach * 0.5 - cos(a) * reach * 0.5))
		pts.append(Vector3(0, h - reach * 0.5 - 0.075, reach))
		FK.sweep(t, pts, pts.map(func(_p): return 0.0165), CHROME, 12, 0.0, Vector3.RIGHT, false)
		var m := h - reach * 0.5
		FK.into(t, Transform3D(Basis(), Vector3(0, m - 0.1, reach)), func(q: SurfaceTool) -> void:   # (the aerator, its mouth a dark mesh)
			FK.turn(q, [[0.0, 0.002, Color(0.06, 0.06, 0.065, 0.0)], [0.0165, 0.002], [0.018, 0.0, CHROME, true], [0.0215, 0.0], [0.0225, 0.003], [0.0225, 0.03], [0.0165, 0.036]], 14))
		for sx: float in [-1.0, 1.0]:
			FK.into(t, Transform3D(Basis(), Vector3(sx * 0.16, 0, 0)), func(q: SurfaceTool) -> void:
				FK.turn(q, [[0.034, 0.012, CHROME], [0.034, 0.018], [0.025, 0.028], [0.0225, 0.058], [0.0275, 0.061, null, true], [0.0275, 0.076], [0.02, 0.085], [0.0, 0.087]], 16)
				FK.sweep(q, [Vector3(0, 0.077, 0), Vector3(sx * 0.035, 0.084, 0.006), Vector3(sx * 0.07, 0.092, 0.015), Vector3(sx * 0.1, 0.095, 0.022)], [Vector2(0.011, 0.0075), Vector2(0.0085, 0.006), Vector2(0.0095, 0.0055), Vector2(0.0105, 0.005)], CHROME, 8, 0.0, Vector3.BACK)))
	for sx: float in [-1.0, 1.0]:
		FK.into(FK.s(k, "x_plastic"), Transform3D(Basis(), at + Vector3(sx * 0.16, 0.0862, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0095, -0.001, Color(0.75, 0.12, 0.1) if sx < 0.0 else Color(0.13, 0.3, 0.68)], [0.0085, 0.0022], [0.0, 0.003]], 12))


# ---------------------------------------------------------------- the oven and the cookers

# Both sides of a housing (shell's, its +x and -x left out), a groove pressed round each.
static func _flanks(e: SurfaceTool, c: Vector3, box: Vector3, r: float, col: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		pressed(e, c + Vector3(sx * box.x * 0.5, 0, 0), Basis(Vector3.UP, sx * PI * 0.5), box.z - r * 2.0, box.y - r * 2.0,
				[[0.0, 0.0, 0.0, 0.1], [0.03, 0.0, 0.0, 0.9], [0.06, 0.07, 0.0, 0.9, true], [0.066, 0.066, -0.0045, 0.35], [0.08, 0.058, -0.0045, 0.35], [0.086, 0.054, 0.0, 0.9], [0.11, 0.04, 0.0, 1.0, true]], col)


static func _feet(k: Dictionary, x: float, z: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var at := Transform3D(Basis(), Vector3(sx * x, 0.0, sz * z))
			FK.into(FK.s(k, "x_ware_rubber"), at, func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, RUBBER], [0.036, 0.0], [0.04, 0.006], [0.036, 0.014], [0.016, 0.018]], 12))
			FK.into(FK.s(k, "x_steel"), at, func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.014, 0.016, BRUSHED], [0.014, 0.07]], 8)
				FK.turn(t, [[0.014, 0.032, BRUSHED], [0.025, 0.032], [0.025, 0.044, null, true], [0.014, 0.044, null, true]], 6))


# An oven door built round its bottom hinge (0, 0, 0): a pressed front, a window in a rubber seal and a bright frame, a rail on
# two posts, a steel lining behind. part: ":oven_door" to make it a mesh of its own.
static func _oven_door(k: Dictionary, part: String, w: float, h: float, col: Color) -> void:
	var e := FK.s(k, "x_ware_enamel" + part)
	var s := FK.s(k, "x_steel" + part)
	var r := 0.026
	var f := 0.07
	shell(e, Vector3(0.0, h * 0.5, 0.035), Vector3(w, h, 0.07), r, col, 0.04, 2, [4])
	var ww := w * 0.74
	var wh := h * 0.52
	var c := Vector3(0.0, h * 0.44, 0.0)
	var z := func(d: float) -> Vector3: return c + Vector3(0, 0, d)
	var mid := Vector3(0.0, h * 0.5, f)
	bands(e, [[mid, w - r * 2.0, h - r * 2.0, 0.0, 0.1], [mid, w - r * 2.0 - 0.02, h - r * 2.0 - 0.02, 0.012, 0.9], [z.call(f), ww + 0.05, wh + 0.05, 0.05, 0.9, true], [z.call(f + 0.005), ww + 0.036, wh + 0.036, 0.046, 0.3], [z.call(f + 0.005), ww + 0.012, wh + 0.012, 0.036, 0.3]], col, Basis(), Vector3.BACK, false)
	bead(s, z.call(f + 0.0045), Basis(), ww + 0.008, wh + 0.008, 0.034, Vector2(0.007, 0.0055), CHROME, 6)
	bead(FK.s(k, "x_ware_rubber" + part), z.call(f + 0.002), Basis(), ww - 0.006, wh - 0.006, 0.028, Vector2(0.006, 0.005), Color(0.1, 0.1, 0.105, 0.0), 6)
	var g := FK.s(k, "x_enamel" + part)
	bands(g, [[z.call(f + 0.001), ww + 0.004, wh + 0.004, 0.032, 1.0], [z.call(f + 0.001), ww * 0.87, wh * 0.8, 0.03, 1.0]], Color(0.06, 0.065, 0.075), Basis(), Vector3.BACK, false)
	bands(g, [[z.call(f + 0.001), ww * 0.87, wh * 0.8, 0.03, 1.0]], Color(0.15, 0.165, 0.18), Basis(), Vector3.BACK)
	var hy := h * 0.86 if h > 0.8 else h * 0.875
	FK.sweep(s, [Vector3(-w * 0.43, hy, f + 0.068), Vector3(w * 0.43, hy, f + 0.068)], [0.0155, 0.0155], CHROME, 14, 0.0, Vector3.UP, false)
	for sx: float in [-1.0, 1.0]:
		FK.into(s, Transform3D(_toward(Vector3(sx, 0, 0)), Vector3(sx * w * 0.43, hy, f + 0.068)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0155, -0.001, CHROME], [0.0195, 0.0, null, true], [0.0195, 0.008], [0.014, 0.015], [0.0, 0.0165]], 14))
		FK.into(s, Transform3D(_toward(Vector3.BACK), Vector3(sx * w * 0.36, hy, f - 0.001)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.025, 0.0, CHROME], [0.025, 0.006], [0.014, 0.012], [0.0105, 0.03], [0.0115, 0.066]], 14))
		FK.into(s, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(sx * w * 0.36, 0.002, f + 0.004)), func(t: SurfaceTool) -> void:   # (a hinge's barrel)
			FK.turn(t, [[0.0, -0.05, CHROME], [0.0095, -0.048], [0.0095, -0.017], [0.0078, -0.016], [0.0078, 0.016], [0.0095, 0.017], [0.0095, 0.048], [0.0, 0.05]], 10))
	if part != "":
		shell(FK.s(k, "x_ware_sheet" + part), Vector3(0.0, h * 0.5 - 0.0, -0.004), Vector3(w * 0.86, h * 0.86, 0.018), 0.006, STEEL.darkened(0.2), 0.03, 1)


# Marks printed round a dial on a face looking along +z.
static func _ticks(st: SurfaceTool, at: Vector3, r: float, n: int, col: Color) -> void:
	for i in n:
		var b := Basis(Vector3.BACK, lerpf(2.3, -2.3, i / (n - 1.0)))
		FK.card(st, at + b * Vector3(0.0, r * 1.36, 0.0), Vector2(0.0036, 0.017 if i % 2 == 0 else 0.01), "", b, col)


static func oven(k: Dictionary) -> void:
	var W := 1.5
	var H := 1.5
	var D := 1.52
	var front := D * 0.5
	var e := FK.s(k, "x_ware_enamel")
	var st := FK.s(k, "x_ware_sheet")
	var s := FK.s(k, "x_steel")
	var mid_y := H * 0.5 + 0.03
	var mouth := Vector3(-0.17, 0.75, front + 0.012)
	var box := Vector3(W, H - 0.06, D)
	var c := Vector3(0.0, mid_y, 0.0)
	shell(e, c, box, 0.05, RED, 0.05, 3, [0, 1, 4])
	_flanks(e, c, box, 0.05, RED)
	bands(e, [[Vector3(0, mid_y, front), W - 0.1, box.y - 0.1, 0.0, 0.2], [Vector3(mouth.x, mouth.y, front), 0.96, 0.96, 0.0, 0.9]], RED, Basis(), Vector3.BACK, false)
	_feet(k, W * 0.5 - 0.14, D * 0.5 - 0.14)
	# the steel fascia round the mouth, the chamber behind it, the controls down the right
	var fw := W - 0.1
	var fh := H - 0.16
	shell(st, Vector3(0.0, mid_y, front + 0.004), Vector3(fw, fh, 0.02), 0.007, STEEL, 0.04, 2, [4, 5])
	bands(st, [[Vector3(0, mid_y, front + 0.014), fw - 0.014, fh - 0.014, 0.0, 0.1], [Vector3(0, mid_y, front + 0.014), fw - 0.06, fh - 0.06, 0.0, 1.0], [Vector3(mouth.x, mouth.y, front + 0.014), 0.965, 0.965, 0.0, 1.0], [Vector3(mouth.x, mouth.y, front + 0.012), 0.96, 0.96, 0.0, 0.2, true]], STEEL, Basis(), Vector3.BACK, false)
	var deep := D - 0.3
	var cham := FK.s(k, "x_enamel")
	P.cavity(cham, mouth, 0.96, 0.96, deep, SOOT)
	var rz := mouth.z - deep * 0.5 - 0.02
	for y: float in [0.52, 0.86]:   # two wire racks on runners
		for sx: float in [-1.0, 1.0]:
			P.hbox(cham, Vector3(mouth.x + sx * 0.468, y - 0.016, rz), Vector3(0.024, 0.012, deep - 0.06), Color(0.2, 0.2, 0.22, 0.0))
			FK.sweep(s, [Vector3(mouth.x - 0.45, y, rz + sx * (deep * 0.5 - 0.06)), Vector3(mouth.x + 0.45, y, rz + sx * (deep * 0.5 - 0.06))], [0.006, 0.006], CHROME, 6, 0.0, Vector3.UP)
		for i in 13:
			var x := mouth.x - 0.42 + 0.07 * i
			FK.sweep(s, [Vector3(x, y, rz - deep * 0.5 + 0.06), Vector3(x, y, rz + deep * 0.5 - 0.06)], [0.004, 0.004], CHROME, 5, 0.0, Vector3.UP, false)
	var coil := []   # the element along the floor
	for i in 6:
		var cx := mouth.x - 0.36 + 0.144 * i
		for q: float in ([-1.0, 1.0] if i % 2 == 0 else [1.0, -1.0]):
			coil.append(Vector3(cx, 0.32, rz + q * deep * 0.36))
	FK.sweep(FK.s(k, "x_ware_rubber"), coil, coil.map(func(_p): return 0.0085), IRON, 6, 0.0, Vector3.UP)
	FK.into(FK.s(k, "x_wax"), Transform3D(_toward(Vector3.BACK), Vector3(mouth.x + 0.38, mouth.y + 0.38, mouth.z - deep)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.035, -0.001, Color(1.0, 0.95, 0.8, 1.0)], [0.03, 0.018], [0.0, 0.024]], 14))
	# the display and three dials on a dark glass strip
	var px := 0.525
	FK.casing(s, Vector3(px, 1.2, front + 0.016), Vector3(0.31, 0.13, 0.01), 0.004, CHROME, Basis(), Vector2.ZERO, Vector2.ZERO, 2)
	FK.card(FK.s(k, "x_enamel"), Vector3(px, 1.2, front + 0.0216), Vector2(0.285, 0.105), "", Basis(), Color(0.05, 0.055, 0.06, 1.0))
	FK.card(FK.s(k, "x_print"), Vector3(px, 1.2, front + 0.0222), Vector2(0.24, 0.08), "display", Basis(), Color(1, 1, 1, 0))
	for i in 3:
		var at := Vector3(px, 0.95 - 0.24 * i, front + 0.0135)
		FK.dial(s, at, Vector3.BACK, 0.062, Color(0.2, 0.205, 0.22, 0.6))
		_ticks(cham, at + Vector3(0, 0, 0.0011), 0.062, 9, Color(0.12, 0.12, 0.13, 0.3))
	_flame_badge(k, Vector3(px, 0.225, front + 0.0135))
	for i in 8:   # louvers along the top
		var at := Vector3(-0.525 + 0.15 * i, H - 0.122, front + 0.014)
		P.hbox(cham, at + Vector3(0, -0.004, 0.0006), Vector3(0.104, 0.012, 0.0012), Color(0.03, 0.03, 0.033, 0.0))
		FK.chunk(st, at + Vector3(0, 0.006, 0.002), Vector3(0.112, 0.014, 0.012), 0.005, STEEL, Basis(Vector3.RIGHT, 0.5), 0.0, 1)
	k["@oven_door"] = Vector3(-0.17, 0.25, front + 0.014)
	_oven_door(k, ":oven_door", 1.0, 1.0, RED.darkened(0.04))


# The fridge's badge's twin: a chrome ring, dark enamel, a flame.
static func _flame_badge(k: Dictionary, at: Vector3) -> void:
	var up := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)
	FK.into(FK.s(k, "x_steel"), up, func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, -0.001, CHROME], [0.071, -0.001], [0.071, 0.006, null, true], [0.067, 0.0105], [0.062, 0.0105], [0.058, 0.007], [0.0, 0.0068, null, true]], 32))
	FK.into(FK.s(k, "x_ware_enamel"), up, func(t: SurfaceTool) -> void: FK.turn(t, [[0.0578, 0.0072, Color(0.16, 0.05, 0.05, 1.0)], [0.0, 0.0088]], 32))
	var g := FK.s(k, "x_enamel")
	for e: Array in [[1.0, 0.0098, Color(0.86, 0.35, 0.1)], [0.55, 0.0108, Color(0.97, 0.74, 0.28)]]:
		var half := []   # (up one side of the tongue: how far along, how wide, how far it leans)
		for i in 9:
			var t := i / 8.0
			half.append([t, 0.021 * pow(sin(PI * pow(1.0 - t, 1.5) * 0.93 + 0.2 * (1.0 - t)), 0.9) if i < 8 else 0.0, 0.006 * sin(t * 5.0)])
		FK.grp(g)
		for i in 8:
			var q := []
			for p: Array in [[half[i], -1.0], [half[i], 1.0], [half[i + 1], 1.0], [half[i + 1], -1.0]]:
				var y := -0.036 + float(p[0][0]) * 0.074 * (1.0 if float(e[0]) == 1.0 else 0.55)
				q.append([at + Vector3((float(p[0][1]) * float(p[1]) + float(p[0][2])) * float(e[0]), y + (0.0 if float(e[0]) == 1.0 else 0.006), e[1]), e[2], Vector2.ZERO])
			FK.tri(g, q[0], q[1], q[2], Vector3.BACK)
			if i < 7:
				FK.tri(g, q[0], q[2], q[3], Vector3.BACK)


# A range: an enamelled body, a steel hob with its burners, dials along the front, an oven door under them.
static func cooker(k: Dictionary, burners: Array) -> void:
	var W := 1.5
	var D := 1.5
	var front := D * 0.5
	var e := FK.s(k, "x_ware_enamel")
	var st := FK.s(k, "x_ware_sheet")
	var s := FK.s(k, "x_steel")
	var c := Vector3(0.0, 0.45, 0.0)
	var box := Vector3(W, 0.78, D)
	shell(e, c, box, 0.035, RED, 0.05, 2, [0, 1])
	_flanks(e, c, box, 0.035, RED)
	P.hbox(FK.s(k, "x_ware_rubber"), Vector3(0.0, 0.035, -0.02), Vector3(W - 0.08, 0.07, D - 0.12), Color(0.09, 0.09, 0.095, 0.0))
	shell(st, Vector3(0.0, 0.865, 0.0), Vector3(W + 0.004, 0.05, D + 0.004), 0.014, STEEL, 0.05, 2)
	shell(st, Vector3(0.0, 0.908, -front + 0.032), Vector3(W - 0.004, 0.064, 0.05), 0.012, STEEL, 0.02, 2)
	shell(st, Vector3(0.0, 0.76, front + 0.004), Vector3(W - 0.06, 0.13, 0.016), 0.005, STEEL, 0.03, 1)
	var n := maxi(burners.size(), 1) + 1
	for i in n:
		var at := Vector3(lerpf(-0.55, 0.55, i / (n - 1.0)), 0.76, front + 0.012)
		FK.dial(s, at, Vector3.BACK, 0.043, Color(0.13, 0.13, 0.14))
		_ticks(FK.s(k, "x_enamel"), at + Vector3(0, 0, 0.0006), 0.043, 7, Color(0.55, 0.1, 0.08, 0.3) if i == n - 1 else Color(0.12, 0.12, 0.13, 0.3))
	FK.place(k, Transform3D(Basis(), Vector3(0.0, 0.1, front)), func(kk: Dictionary) -> void: _oven_door(kk, "", W - 0.16, 0.58, RED.darkened(0.04)))
	for i in burners.size():
		_burner(k, i, Vector3(burners[i][0], 0.89, burners[i][1]), burners[i][2])


# A gas burner: a drip ring let into the hob and colored by the heat, a brass crown, the flat dark-red cap that the E action
# lights (a mesh of its own), a cast-iron trivet whose fingers stand 4.4 cm over the hob.
static func _burner(k: Dictionary, i: int, at: Vector3, r: float) -> void:
	var put := Transform3D(Basis(), at)
	FK.into(FK.s(k, "x_ware_metal"), put, func(t: SurfaceTool) -> void:
		spin(t, [[r * 1.1, -0.001, STEEL, 0.62], [r * 1.09, 0.0035, null, 0.56], [r * 1.05, 0.0042, null, 0.5], [r * 0.95, 0.0016, null, 0.34], [r * 0.78, 0.0012, null, 0.24]], 36, 0.1 * i))
	FK.into(FK.s(k, "x_enamel:cap%d" % i), put, func(t: SurfaceTool) -> void: FK.turn(t, [[r * 0.8, 0.0, Color(0.62, 0.16, 0.12, 0.7)], [r * 0.8, 0.008], [r * 0.74, 0.014], [0.0, 0.014]], 32))
	var ports := func(v: float, a: float) -> float: return 1.0 - (0.1 if v > 0.1 and v < 0.62 and int(roundf(a / TAU * 32.0)) % 2 == 0 else 0.0)
	FK.into(FK.s(k, "x_steel"), put, func(t: SurfaceTool) -> void: FK.turn(t, [[r * 0.3, 0.013, BRASS.darkened(0.12)], [r * 0.3, 0.015], [r * 0.3, 0.025], [r * 0.27, 0.028], [0.0, 0.028]], 32, 0.0, ports))
	var ir := FK.s(k, "x_ware_rubber")
	FK.into(ir, put, func(t: SurfaceTool) -> void:
		FK.turn(t, [[r * 0.25, 0.027, IRON], [r * 0.25, 0.034], [r * 0.2, 0.0375], [0.0, 0.0365]], 20)
		var ring := []
		for j in 33:
			ring.append(Vector3(cos(TAU * j / 32.0) * r, 0.03, sin(TAU * j / 32.0) * r))
		FK.sweep(t, ring, ring.map(func(_p): return Vector2(0.0085, 0.0125)), IRON, 6, 0.1, Vector3.UP, false)
		for j in 6:
			var b := Basis(Vector3.UP, -TAU * j / 6.0)
			FK.sweep(t, [b * Vector3(r * 1.0, 0.032, 0), b * Vector3(r * 0.86, 0.0345, 0), b * Vector3(r * 0.42, 0.0345, 0), b * Vector3(r * 0.33, 0.032, 0)], [Vector2(0.0075, 0.0115), Vector2(0.0072, 0.0098), Vector2(0.006, 0.0095), Vector2(0.0045, 0.0055)], IRON, 6, 0.1 * j, b * Vector3.BACK)
			if j % 2 == 0:
				P.hbox(t, b * Vector3(r, 0.01, 0), Vector3(0.018, 0.024, 0.018), IRON, b))
