# Air conditioners for flat roofs (Ted, Dec 21: "please add air conditioning units to the roof of some of the buildings").
# Three kinds, drawn into the town buildings' own mesh kit (town_buildings.gd): metres, the unit's foot on the roof at
# the origin, +z its front, set down by PLACES:
#   condenser  a boxy one, 0.92 m square: coils behind wire guards on three sides, a service panel, one big fan under a
#              grille on top, its pipes into a hooded curb, an isolator switch on its side;
#   package    a long rooftop unit on a curb, 2.2 x 1.2 m: a coil end with two fans, a cabinet end with doors, a rain hood
#              over its fresh-air intake, and a galvanised duct out of its end and down through the roof;
#   split      a small one: a fan behind a round grille in its front, on rubber feet, pipes in foam into the roof.
# Buckets: "unit" (seen from afar), "unit_fine" (wires, grilles, pipes, handles: they fade out past FINE_END m and cast no
# shadow), "unit_fan" (the blades, turned in the vertex shader: nothing runs on the processor). What you bump into and
# stand on is boxes(): plain solid boxes down to the roof, so nothing gets under or into one.
# Town buildings A, C and E have none: their Heavenly and Hellish twins are made out of the same meshes.
extends RefCounted

const FINE_END := [28.0, 45.0, 60.0]   # by graphics quality

# Building letter -> [[kind, foot (building space: x, z), quarter turns to the left], ...]. Clear of the roof hatch and the
# vent pipes (town_buildings.gd _roof).
const PLACES := {
	"B": [["split", Vector2(1.95, 1.2), 0]],
	"D": [["package", Vector2(-1.9, -1.4), 0]],
	"F": [["condenser", Vector2(-0.5, -1.0), 0], ["condenser", Vector2(0.5, -1.0), 0]],
	"G": [["package", Vector2(-2.85, -1.72), 0], ["split", Vector2(3.4, 0.5), 0]],
	"H": [["condenser", Vector2(-0.95, 1.15), 0], ["split", Vector2(1.42, -1.4), 1]],
}
# What is solid of each: boxes from the roof up [x0, x1, z0, z1, height], the unit's own space.
const SOLID := {
	"condenser": [[-0.5, 0.5, -0.47, 0.47, 1.03], [-0.02, 0.36, -0.88, -0.47, 0.2]],
	"package": [[-1.13, 1.13, -0.63, 0.63, 1.34], [1.13, 1.88, -0.29, 0.31, 1.0], [0.24, 0.96, -0.98, -0.63, 1.1]],
	"split": [[-0.47, 0.47, -0.2, 0.2, 0.76], [0.47, 0.78, -0.17, 0.13, 0.2]],
}

# The kinds of surface (the vertex colour's alpha, in tenths: the shader's `mode`)
const SHEET := 1.0      # painted sheet steel
const COIL := 0.9       # the coil's fins
const GALV := 0.8       # galvanised steel
const WIRE := 0.7       # plastic-coated wire, black iron
const FOAM := 0.6       # pipe insulation, rubber
const COPPER := 0.5
const STICKER := 0.4    # a rating plate or a warning label, drawn from its UV
const VOID := 0.0       # the dark inside

const BEIGE := Color(0.76, 0.74, 0.68)
const GREY := Color(0.68, 0.7, 0.71)
const WHITE := Color(0.87, 0.87, 0.84)
const ZINC := Color(0.64, 0.66, 0.68)
const GUARD := Color(0.5, 0.51, 0.52)
const COILC := Color(0.27, 0.28, 0.29)
const BLACK := Color(0.09, 0.09, 0.1)
const DARK := Color(0.035, 0.035, 0.04)
const RED := Color(0.78, 0.13, 0.08)

const MESH_U := 4.5     # (town_buildings.gd U: metres to a mesh unit)

static var _mats := {}


# Every unit of a building, standing on its roof (deck: a place's x -> the height of the roof there).
static func draw(k: Dictionary, letter: String, deck: Callable) -> void:
	for p: Array in PLACES.get(letter, []):
		var xf := _stand(p, deck.call((p[1] as Vector2).x))
		match p[0]:
			"condenser": _condenser(k, xf)
			"package": _package(k, xf)
			"split": _split(k, xf)


static func _stand(p: Array, y: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5 * int(p[2])), Vector3((p[1] as Vector2).x, y, (p[1] as Vector2).y))


# What is solid, building space (metres).
static func boxes(letter: String, deck: Callable) -> Array:
	var out := []
	for p: Array in PLACES.get(letter, []):
		var xf := _stand(p, float(deck.call((p[1] as Vector2).x)) - 0.04)
		for s: Array in SOLID[p[0]]:
			var a := xf * Vector3(s[0], 0.0, s[2])
			var b := xf * Vector3(s[1], float(s[4]) + 0.04, s[3])
			out.append(AABB(a.min(b), (a - b).abs()))
	return out


# ---------------------------------------------------------------- the three

static func _condenser(k: Dictionary, xf: Transform3D) -> void:
	var w := 0.46         # half its width
	var y0 := 0.17        # the tray's top
	var y1 := 0.9         # the coils' top
	var body := _c(BEIGE, SHEET)
	var galv := _c(ZINC, GALV)
	for z: float in [-0.3, 0.3]:   # two channels to stand on
		_box(k, "unit", xf, Vector3(-0.5, 0.0, z - 0.04), Vector3(0.5, 0.1, z + 0.04), galv, "b")
	_box(k, "unit", xf, Vector3(-w - 0.01, 0.1, -w - 0.01), Vector3(w + 0.01, y0, w + 0.01), body)
	_casing(k, xf, Vector3(-w, y0, -w), Vector3(w, y1, w), body, ["l", "r", "k"])
	# the service side: a panel standing a little proud, louvres pressed in over it, its handle and its plate
	_box(k, "unit", xf, Vector3(-0.4, y0 + 0.03, w), Vector3(0.4, 0.62, w + 0.012), _c(BEIGE.lightened(0.05), SHEET), "k")
	_louvres(k, xf, Vector3(-0.38, 0.66, w), 0.76, 0.2, 5, body)
	_box(k, "unit_fine", xf, Vector3(0.27, 0.36, w + 0.012), Vector3(0.3, 0.48, w + 0.035), _c(BLACK, WIRE), "k")
	_sticker(k, xf, Vector3(-0.27, 0.47, w + 0.0135), 0.17, 0.12, 0.0)
	_sticker(k, xf, Vector3(-0.02, 0.5, w + 0.0135), 0.08, 0.07, 1.0)
	for c: Vector2 in [Vector2(-0.38, 0.22), Vector2(0.38, 0.22), Vector2(-0.38, 0.6), Vector2(0.38, 0.6)]:
		_box(k, "unit_fine", xf, Vector3(c.x - 0.008, c.y - 0.008, w + 0.012), Vector3(c.x + 0.008, c.y + 0.008, w + 0.017), galv, "k")
	# the top, the fan in it
	_box(k, "unit", xf, Vector3(-w - 0.012, y1, -w - 0.012), Vector3(w + 0.012, y1 + 0.06, w + 0.012), body, "tb")
	_under_lip(k, xf, Vector2(-w, w), w, 0.012, y1, body)
	_fan_top(k, xf, Rect2(-w - 0.012, -w - 0.012, w * 2 + 0.024, w * 2 + 0.024), [Vector2.ZERO], 0.36, y1 + 0.06, body)
	# its pipes, out of the back low down and into a hooded curb
	_curb(k, xf, Vector3(0.17, 0.0, -0.75), galv)
	_tube(k, "unit_fine", xf, [Vector3(0.12, 0.3, -w + 0.02), Vector3(0.12, 0.3, -0.66), Vector3(0.12, 0.27, -0.72), Vector3(0.12, 0.15, -0.74)], 0.032, _c(BLACK, FOAM), 8)
	_tube(k, "unit_fine", xf, [Vector3(0.21, 0.27, -w + 0.02), Vector3(0.21, 0.27, -0.68), Vector3(0.21, 0.25, -0.73), Vector3(0.21, 0.15, -0.74)], 0.011, _c(Color(0.72, 0.42, 0.26), COPPER), 6)
	# the isolator on the front, a red handle, conduit down into the tray
	_box(k, "unit_fine", xf, Vector3(0.1, 0.32, w + 0.012), Vector3(0.22, 0.5, w + 0.06), _c(GREY.darkened(0.12), SHEET), "k")
	_box(k, "unit_fine", xf, Vector3(0.147, 0.38, w + 0.06), Vector3(0.173, 0.46, w + 0.08), _c(RED, SHEET), "k")
	_tube(k, "unit_fine", xf, [Vector3(0.16, 0.33, w + 0.034), Vector3(0.16, 0.18, w + 0.034), Vector3(0.16, 0.14, w + 0.02), Vector3(0.16, 0.13, w)], 0.011, galv, 6)


static func _package(k: Dictionary, xf: Transform3D) -> void:
	var x0 := -1.1
	var xm := 0.08        # where the coil end stops and the cabinet starts
	var x1 := 1.1
	var hz := 0.6
	var y0 := 0.32
	var y1 := 1.22
	var body := _c(GREY, SHEET)
	var lite := _c(GREY.lightened(0.07), SHEET)
	var galv := _c(ZINC, GALV)
	# the curb it stands on, the base rail with its fork pockets
	_box(k, "unit", xf, Vector3(x0 + 0.08, 0.0, -hz + 0.05), Vector3(x1 - 0.08, 0.22, hz - 0.05), galv, "b")
	_box(k, "unit", xf, Vector3(x0 - 0.02, 0.2, -hz - 0.02), Vector3(x1 + 0.02, y0, hz + 0.02), galv)
	for x: float in [-0.62, 0.62]:
		for s: float in [-1.0, 1.0]:
			var a := s * (hz + 0.02)
			var b := s * (hz + 0.0225)
			_box(k, "unit_fine", xf, Vector3(x - 0.12, 0.23, minf(a, b)), Vector3(x + 0.12, 0.285, maxf(a, b)), _c(DARK, VOID), "k" if s > 0.0 else "f")
	# the coil end, the cabinet
	_casing(k, xf, Vector3(x0, y0, -hz), Vector3(xm, y1, hz), body, ["l", "f", "k"], ["r"])
	_box(k, "unit", xf, Vector3(xm, y0, -hz), Vector3(x1, y1, hz), body, "ltb")
	# its doors: two to the front, two slim panels at the back either side of the intake; two latches a door
	for d: Array in [[0.12, 0.56, 1.0], [0.6, 1.06, 1.0], [0.98, 1.07, -1.0], [0.12, 0.22, -1.0]]:
		var s: float = d[2]
		var za := minf(s * hz, s * (hz + 0.014))
		var zb := maxf(s * hz, s * (hz + 0.014))
		_box(k, "unit", xf, Vector3(d[0], y0 + 0.04, za), Vector3(d[1], y1 - 0.05, zb), lite, "k" if s > 0.0 else "f")
		if s > 0.0:
			for y: float in [0.5, 1.02]:
				var hx: float = d[0] + 0.05
				_box(k, "unit_fine", xf, Vector3(hx - 0.015, y - 0.045, hz + 0.014), Vector3(hx + 0.015, y + 0.045, hz + 0.034), _c(BLACK, WIRE), "k")
	_sticker(k, xf, Vector3(0.9, 0.98, hz + 0.0155), 0.2, 0.14, 0.0)
	_sticker(k, xf, Vector3(0.36, 0.84, hz + 0.0155), 0.09, 0.08, 1.0)
	# the lid: a lip all round, cross-broken over the cabinet, two fans over the coils
	var lx0 := x0 - 0.015
	var lx1 := x1 + 0.015
	var lz := hz + 0.015
	_box(k, "unit", xf, Vector3(lx0, y1, -lz), Vector3(lx1, y1 + 0.05, lz), body, "tb")
	_under_lip(k, xf, Vector2(x0, x1), hz, 0.015, y1, body)
	var ty := y1 + 0.05
	var mid := Vector3((xm + lx1) * 0.5, ty + 0.018, 0.0)
	var cs := [Vector3(xm, ty, -lz), Vector3(lx1, ty, -lz), Vector3(lx1, ty, lz), Vector3(xm, ty, lz)]
	for i in 4:
		_flat(k, "unit", xf, [cs[i], cs[(i + 1) % 4], mid], body, Vector3.UP)
	_box(k, "unit_fine", xf, Vector3(xm - 0.012, ty, -lz), Vector3(xm + 0.012, ty + 0.02, lz), body, "b")
	_fan_top(k, xf, Rect2(lx0, -lz, xm - lx0, lz * 2.0), [Vector2(-0.8, 0.0), Vector2(-0.22, 0.0)], 0.255, ty, body)
	# the fresh-air intake at the back: a hood over a dark mesh
	var hx0 := 0.26
	var hx1 := 0.94
	_flat(k, "unit", xf, [Vector3(hx0, 1.08, -hz), Vector3(hx1, 1.08, -hz), Vector3(hx1, 0.86, -hz - 0.34), Vector3(hx0, 0.86, -hz - 0.34)], lite, Vector3(0, 0.84, -0.54))
	_box(k, "unit", xf, Vector3(hx0, 0.78, -hz - 0.34), Vector3(hx1, 0.86, -hz - 0.32), lite, "t")
	for e: Array in [[hx0, -1.0], [hx1, 1.0]]:
		var x: float = e[0]
		for f: Array in [[0.0, e[1]], [0.012, -float(e[1])]]:   # (thin sheet: its outside and its inside)
			var xx: float = x - float(e[1]) * float(f[0])
			_flat(k, "unit", xf, [Vector3(xx, 1.08, -hz), Vector3(xx, 0.86, -hz - 0.34), Vector3(xx, 0.78, -hz - 0.34), Vector3(xx, 0.56, -hz)], lite, Vector3(f[1], 0, 0))
		var ea := Vector3(x, 0.78, -hz - 0.33)
		var eb := Vector3(x, 0.56, -hz)
		var th := Vector3(-float(e[1]) * 0.012, 0, 0)
		_flat(k, "unit", xf, [ea, eb, eb + th, ea + th], lite, Vector3(0, -0.8, -0.5))   # (the sheet's lower edge)
	_flat(k, "unit", xf, [Vector3(hx0, 0.57, -hz - 0.004), Vector3(hx1, 0.57, -hz - 0.004), Vector3(hx1, 0.795, -hz - 0.325), Vector3(hx0, 0.795, -hz - 0.325)], _c(COILC, COIL), Vector3(0, -0.8, -0.6))
	# the duct: a flanged collar, a short run, a bend, down into its own curb
	var da := 0.5         # its foot and top where it leaves the unit
	var db := 1.0
	var dz := 0.24
	_box(k, "unit", xf, Vector3(x1, da - 0.03, -dz - 0.03), Vector3(x1 + 0.03, db + 0.03, dz + 0.03), galv, "l")
	var ix := x1 + 0.14    # the bend's middle: its inner corner turns on 0.06 m, its outer on 0.56
	var iy := da - 0.06
	var rings := [[Vector2(x1 + 0.03, da), Vector2(x1 + 0.03, db)]]
	for i in 7:
		var a := PI * 0.5 * i / 6.0
		var u := Vector2(sin(a), cos(a))
		rings.append([Vector2(ix, iy) + u * 0.06, Vector2(ix, iy) + u * 0.56])
	rings.append([Vector2(ix + 0.06, 0.12), Vector2(ix + 0.56, 0.12)])
	var Z := Vector3(0, 0, dz)
	for i in rings.size() - 1:
		var p: Array = rings[i]
		var q: Array = rings[i + 1]
		var a0 := Vector3(p[0].x, p[0].y, 0)
		var a1 := Vector3(p[1].x, p[1].y, 0)
		var b0 := Vector3(q[0].x, q[0].y, 0)
		var b1 := Vector3(q[1].x, q[1].y, 0)
		var out := (a1 - a0) + (b1 - b0)
		_flat(k, "unit", xf, [a1 - Z, b1 - Z, b1 + Z, a1 + Z], galv, out)
		_flat(k, "unit", xf, [a0 - Z, b0 - Z, b0 + Z, a0 + Z], galv, -out)
		_flat(k, "unit", xf, [a0 + Z, b0 + Z, b1 + Z, a1 + Z], galv, Vector3.BACK)
		_flat(k, "unit", xf, [a0 - Z, b0 - Z, b1 - Z, a1 - Z], galv, Vector3.FORWARD)
	var dcx := ix + 0.31
	_box(k, "unit", xf, Vector3(dcx - 0.27, 0.3, -dz - 0.02), Vector3(dcx + 0.27, 0.33, dz + 0.02), galv)   # a flanged joint
	_box(k, "unit", xf, Vector3(dcx - 0.31, 0.0, -dz - 0.05), Vector3(dcx + 0.31, 0.13, dz + 0.05), _c(ZINC.darkened(0.15), GALV), "b")   # the curb round its foot
	# the condensate drain: a trap out of the front rail, down onto the roof
	var tz := hz + 0.075
	_tube(k, "unit_fine", xf, [Vector3(0.4, 0.27, hz), Vector3(0.4, 0.27, hz + 0.055), Vector3(0.4, 0.24, tz), Vector3(0.4, 0.1, tz), Vector3(0.44, 0.06, tz), Vector3(0.52, 0.06, tz),
			Vector3(0.56, 0.1, tz), Vector3(0.62, 0.1, tz), Vector3(0.66, 0.06, tz), Vector3(0.66, 0.0, tz)], 0.016, _c(Color(0.82, 0.82, 0.79), WIRE), 6)
	# the isolator on the end by the doors, its conduit down to the base
	_box(k, "unit_fine", xf, Vector3(x1, 0.72, 0.32), Vector3(x1 + 0.07, 0.98, 0.5), _c(GREY.darkened(0.15), SHEET), "l")
	_box(k, "unit_fine", xf, Vector3(x1 + 0.07, 0.82, 0.39), Vector3(x1 + 0.095, 0.92, 0.42), _c(RED, SHEET), "l")
	_tube(k, "unit_fine", xf, [Vector3(x1 + 0.035, 0.73, 0.41), Vector3(x1 + 0.035, 0.36, 0.41), Vector3(x1 + 0.01, 0.31, 0.41)], 0.013, galv, 6)


static func _split(k: Dictionary, xf: Transform3D) -> void:
	var hx := 0.43
	var hz := 0.165
	var y0 := 0.12
	var y1 := 0.74
	var body := _c(WHITE, SHEET)
	var galv := _c(ZINC, GALV)
	for x: float in [-0.3, 0.3]:   # two rubber blocks, a strap over each
		_box(k, "unit", xf, Vector3(x - 0.05, 0.0, -0.2), Vector3(x + 0.05, 0.1, 0.2), _c(Color(0.14, 0.14, 0.15), FOAM), "b")
		_box(k, "unit", xf, Vector3(x - 0.03, 0.1, -0.19), Vector3(x + 0.03, y0 + 0.004, 0.19), galv, "b")
	_box(k, "unit", xf, Vector3(-hx, y0, -hz), Vector3(hx, y0 + 0.02, hz), body, "tlrfk")   # (its underside)
	# the shell: coils round the back and the left end, a plain right end with its louvres, the front with a round mouth
	_casing(k, xf, Vector3(-hx, y0, -hz), Vector3(hx, y1, hz), body, ["k", "l"], ["f"])
	var fc := Vector2(-0.13, 0.42)
	var r := 0.245
	var lay := Basis(Vector3.RIGHT, PI * 0.5)   # (a fan top laid over to face the front: +y becomes +z, z becomes down)
	_holed(k, "unit", xf * Transform3D(lay, Vector3(0, 0, hz)), Rect2(-hx, -y1, hx * 2.0, y1 - y0), [Vector2(fc.x, -fc.y)], r, 0.0, body)
	_mouth(k, xf * Transform3D(lay, Vector3(fc.x, fc.y, hz)), r, 0.13)
	_fan(k, xf * Transform3D(lay, Vector3(fc.x, fc.y, hz - 0.06)), r - 0.02, 4)
	_grille(k, xf * Transform3D(lay, Vector3(fc.x, fc.y, hz)), r + 0.012, 5)
	_louvres(k, xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(hx, 0, 0)), Vector3(-0.12, 0.42, 0.0), 0.24, 0.24, 6, body)
	_box(k, "unit_fine", xf, Vector3(0.19, 0.14, hz), Vector3(0.195, y1 - 0.01, hz + 0.003), _c(WHITE.darkened(0.45), SHEET), "k")   # (the panels' seam)
	_sticker(k, xf, Vector3(0.31, 0.6, hz + 0.002), 0.13, 0.09, 0.0)
	_sticker(k, xf, Vector3(0.31, 0.24, hz + 0.002), 0.06, 0.055, 1.0)
	# the lid
	_box(k, "unit", xf, Vector3(-hx - 0.01, y1, -hz - 0.01), Vector3(hx + 0.01, y1 + 0.022, hz + 0.01), _c(WHITE.lightened(0.04), SHEET))
	# the valves under a cover on the right end, the pipes into the roof
	_box(k, "unit", xf, Vector3(hx, 0.17, -0.11), Vector3(hx + 0.05, 0.38, 0.05), body, "l")
	_curb(k, xf, Vector3(0.62, 0.0, -0.02), galv)
	_tube(k, "unit_fine", xf, [Vector3(hx + 0.04, 0.26, -0.05), Vector3(0.56, 0.26, -0.05), Vector3(0.61, 0.24, -0.05), Vector3(0.62, 0.15, -0.05)], 0.028, _c(Color(0.8, 0.79, 0.74), FOAM), 8)
	_tube(k, "unit_fine", xf, [Vector3(hx + 0.04, 0.22, 0.02), Vector3(0.55, 0.22, 0.02), Vector3(0.6, 0.21, 0.02), Vector3(0.62, 0.15, 0.02)], 0.01, _c(BLACK, FOAM), 6)


# ---------------------------------------------------------------- their parts

# A casing: the sides named in `coils` (l r f k: left, right, front, back) have posts and rails round a coil set back behind
# a wire guard, the others are plain sheet. skip: sides left out altogether (something else is there).
static func _casing(k: Dictionary, xf: Transform3D, lo: Vector3, hi: Vector3, col: Color, coils: Array, skip := []) -> void:
	for s: String in ["l", "r", "f", "k"]:
		if s in skip:
			continue
		var n: Vector3 = {"l": Vector3.LEFT, "r": Vector3.RIGHT, "f": Vector3.BACK, "k": Vector3.FORWARD}[s]
		var u := Vector3.UP.cross(n)
		var c := (lo + hi) * 0.5
		var hw := absf(u.dot(hi - lo)) * 0.5
		var o := Vector3(c.x, 0, c.z) + n * absf(n.dot(hi - lo)) * 0.5          # the face's middle line
		var at := func(x: float, y: float, out: float) -> Vector3:
			return o + u * x + Vector3.UP * y + n * out
		var put := func(q: Array, tone: Color, way: Vector3) -> void:
			_flat(k, "unit", xf, [at.call(q[0][0], q[0][1], q[0][2]), at.call(q[1][0], q[1][1], q[1][2]), at.call(q[2][0], q[2][1], q[2][2]), at.call(q[3][0], q[3][1], q[3][2])], tone, way)
		if not s in coils:
			put.call([[-hw, lo.y, 0.0], [hw, lo.y, 0.0], [hw, hi.y, 0.0], [-hw, hi.y, 0.0]], col, n)
			continue
		var deep := -0.035
		var a := -hw + 0.055
		var b := hw - 0.055
		var y0 := lo.y + 0.03
		var y1 := hi.y - 0.035
		for q: Array in [[-hw, a, lo.y, hi.y], [b, hw, lo.y, hi.y], [a, b, lo.y, y0], [a, b, y1, hi.y]]:
			put.call([[q[0], q[2], 0.0], [q[1], q[2], 0.0], [q[1], q[3], 0.0], [q[0], q[3], 0.0]], col, n)
		put.call([[a, y0, 0.0], [a, y1, 0.0], [a, y1, deep], [a, y0, deep]], col, u)
		put.call([[b, y0, 0.0], [b, y1, 0.0], [b, y1, deep], [b, y0, deep]], col, -u)
		put.call([[a, y0, 0.0], [b, y0, 0.0], [b, y0, deep], [a, y0, deep]], col, Vector3.UP)
		put.call([[a, y1, 0.0], [b, y1, 0.0], [b, y1, deep], [a, y1, deep]], col, Vector3.DOWN)
		put.call([[a, y0, deep], [b, y0, deep], [b, y1, deep], [a, y1, deep]], _c(COILC, COIL), n)
		# the guard: upright wires, three across over them
		var g := _c(GUARD, WIRE)
		var cnt := maxi(4, int(round((b - a) / 0.075)))
		for i in range(1, cnt):
			var x := lerpf(a, b, float(i) / cnt)
			_wire(k, xf, at.call(x, y0, -0.012), at.call(x, y1, -0.012), u, n, 0.0035, g)
		for i in 3:
			var y := lerpf(y0, y1, (i + 0.5) / 3.0)
			_wire(k, xf, at.call(a, y, -0.005), at.call(b, y, -0.005), Vector3.UP, n, 0.0035, g)


# A straight wire over a coil: three sides, closed.
static func _wire(k: Dictionary, xf: Transform3D, a: Vector3, b: Vector3, side: Vector3, n: Vector3, r: float, col: Color) -> void:
	var s := side * r
	var o := n * r
	_flat(k, "unit_fine", xf, [a - s - o, a + o, b + o, b - s - o], col, n * 0.5 - side)
	_flat(k, "unit_fine", xf, [a + s - o, a + o, b + o, b + s - o], col, n * 0.5 + side)
	_flat(k, "unit_fine", xf, [a - s - o, a + s - o, b + s - o, b - s - o], col, -n)


# Louvres pressed out of a front (from the corner `at`, right and up): n of them, each a sloping lid with its two ends, the
# dark slot under it.
static func _louvres(k: Dictionary, xf: Transform3D, at: Vector3, wide: float, tall: float, n: int, col: Color) -> void:
	var step := tall / n
	var W := Vector3(wide, 0, 0)
	for i in n:
		var y := at.y + step * i
		var a := Vector3(at.x, y + step * 0.75, at.z)
		var b := Vector3(at.x, y + step * 0.2, at.z + 0.018)
		var c := Vector3(at.x, y + step * 0.2, at.z)
		_flat(k, "unit_fine", xf, [a, a + W, b + W, b], col, Vector3(0, 0.4, 1))
		_flat(k, "unit_fine", xf, [b, b + W, c + W, c], _c(DARK, VOID), Vector3.DOWN)
		_flat(k, "unit_fine", xf, [a, b, c], col, Vector3.LEFT)
		_flat(k, "unit_fine", xf, [a + W, b + W, c + W], col, Vector3.RIGHT)


# The lid's lip seen from below: it stands `out` past the casing (xs its two ends, hz its half depth).
static func _under_lip(k: Dictionary, xf: Transform3D, xs: Vector2, hz: float, out: float, y: float, col: Color) -> void:
	for r: Array in [[xs.x - out, xs.y + out, hz, hz + out], [xs.x - out, xs.y + out, -hz - out, -hz], [xs.x - out, xs.x, -hz, hz], [xs.y, xs.y + out, -hz, hz]]:
		_flat(k, "unit", xf, [Vector3(r[0], y, r[2]), Vector3(r[1], y, r[2]), Vector3(r[1], y, r[3]), Vector3(r[0], y, r[3])], col, Vector3.DOWN)


# A lid at height y with fans in it: the plate with its round openings, and in each a rolled rim, the dark well, the blades
# and the wire grille over them.
static func _fan_top(k: Dictionary, xf: Transform3D, plate: Rect2, at: Array, r: float, y: float, col: Color) -> void:
	_holed(k, "unit", xf, plate, at, r, y, col)
	for c: Vector2 in at:
		var o := xf * Transform3D(Basis(), Vector3(c.x, y, c.y))
		_turn(k, "unit", o, [Vector2(r + 0.03, 0.0), Vector2(r + 0.024, 0.04), Vector2(r + 0.012, 0.052), Vector2(r, 0.045), Vector2(r, 0.0)], 24, col)
		_mouth(k, o, r, 0.2)
		_fan(k, o * Transform3D(Basis(), Vector3(0, -0.045, 0)), r - 0.02, 5)
		_grille(k, o * Transform3D(Basis(), Vector3(0, 0.045, 0)), r + 0.012, 4 if r < 0.3 else 5)


# A flat plate (rect: x and z) at height y facing up, with round holes of radius r (24 sides) in it: each hole has a slab of
# the plate to itself, split half way between neighbours along x.
static func _holed(k: Dictionary, b: String, xf: Transform3D, rect: Rect2, at: Array, r: float, y: float, col: Color) -> void:
	for i in at.size():
		var c: Vector2 = at[i]
		var x0 := rect.position.x if i == 0 else ((at[i - 1] as Vector2).x + c.x) * 0.5
		var x1 := rect.end.x if i == at.size() - 1 else ((at[i + 1] as Vector2).x + c.x) * 0.5
		var corner := [Vector2(x1, rect.end.y), Vector2(x0, rect.end.y), Vector2(x0, rect.position.y), Vector2(x1, rect.position.y)]
		for q in 4:   # (a quarter of the ring to each corner, a triangle to each side between two)
			var e: Vector2 = corner[q]
			for j in 6:
				var p0 := c + Vector2.from_angle(TAU * (q * 6 + j) / 24.0) * r
				var p1 := c + Vector2.from_angle(TAU * (q * 6 + j + 1) / 24.0) * r
				_flat(k, b, xf, [Vector3(p0.x, y, p0.y), Vector3(p1.x, y, p1.y), Vector3(e.x, y, e.y)], col, Vector3.UP)
			var pm := c + Vector2.from_angle(TAU * q / 4.0) * r
			var ea: Vector2 = corner[(q + 3) % 4]
			_flat(k, b, xf, [Vector3(pm.x, y, pm.y), Vector3(ea.x, y, ea.y), Vector3(e.x, y, e.y)], col, Vector3.UP)


# The well under a fan's opening: its wall and its dark floor `deep` down (space: the opening's middle, +y out of it).
static func _mouth(k: Dictionary, xf: Transform3D, r: float, deep: float) -> void:
	var wall := _c(Color(0.16, 0.16, 0.17), VOID)
	var Y := Vector3.DOWN * deep
	for i in 24:
		var d0 := _round(i, 24) * r
		var d1 := _round(i + 1, 24) * r
		_flat(k, "unit", xf, [d0, d1, d1 + Y, d0 + Y], wall, -(d0 + d1))
		_flat(k, "unit", xf, [d0 + Y, d1 + Y, Y], _c(DARK, VOID), Vector3.UP)


static func _round(i: int, n: int) -> Vector3:
	return Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))


# The blades and their hub (space: the fan's middle, +y its axis, out). One sheet a blade: the shader draws both its sides.
static func _fan(k: Dictionary, xf: Transform3D, r: float, blades: int) -> void:
	var col := _c(Color(0.42, 0.43, 0.44), WIRE)
	var hub := 0.075 if r > 0.3 else 0.055
	for i in blades:
		var rows := []
		for j in 4:
			var t := j / 3.0
			var rr := lerpf(hub * 0.8, r, t)
			var a := TAU * i / blades + 0.35 * t                  # (swept back towards the tip)
			var wide := lerpf(0.34, 0.6, t) * PI / blades         # half its width, as an angle
			var tilt := lerpf(0.035, 0.022, t)
			rows.append([Vector3(cos(a - wide) * rr, -tilt, sin(a - wide) * rr), Vector3(cos(a + wide * 0.2) * rr, tilt * 0.25, sin(a + wide * 0.2) * rr),
					Vector3(cos(a + wide) * rr, tilt, sin(a + wide) * rr)])
		for j in 3:
			for h in 2:
				for tri: Array in [[rows[j][h], rows[j][h + 1], rows[j + 1][h + 1]], [rows[j][h], rows[j + 1][h + 1], rows[j + 1][h]]]:
					_flat(k, "unit_fan", xf, tri, col, Vector3.UP)
	var U := Vector3.UP * 0.03
	for i in 12:
		var d0 := _round(i, 12) * hub
		var d1 := _round(i + 1, 12) * hub
		_flat(k, "unit_fan", xf, [d0 - U, d1 - U, d1 + U, d0 + U], _c(BLACK, WIRE), d0 + d1)
		_flat(k, "unit_fan", xf, [d0 + U, d1 + U, U * 1.25], _c(BLACK, WIRE), Vector3.UP)
		_flat(k, "unit_fan", xf, [d0 - U, d1 - U, -U], _c(BLACK, WIRE), Vector3.DOWN)


# The wire grille over a fan: rings and spokes, a little domed, a maker's disc in the middle (space: the rim's middle, +y
# out). Wires are three-sided, closed.
static func _grille(k: Dictionary, xf: Transform3D, r: float, rings: int) -> void:
	var col := _c(GUARD, WIRE)
	var w := 0.004
	var rise := func(q: float) -> float: return 0.022 * (1.0 - (q / r) * (q / r)) + 0.006
	for i in rings:
		var rr := lerpf(r, 0.09, float(i) / rings)
		var y: float = rise.call(rr)
		for j in 24:
			var e0 := _round(j, 24)
			var e1 := _round(j + 1, 24)
			var m := (e0 + e1).normalized()
			var A := [e0 * (rr - w) + Vector3.UP * (y - w), e0 * rr + Vector3.UP * (y + w), e0 * (rr + w) + Vector3.UP * (y - w)]
			var B := [e1 * (rr - w) + Vector3.UP * (y - w), e1 * rr + Vector3.UP * (y + w), e1 * (rr + w) + Vector3.UP * (y - w)]
			_flat(k, "unit_fine", xf, [A[0], B[0], B[1], A[1]], col, Vector3.UP * 0.5 - m)
			_flat(k, "unit_fine", xf, [A[1], B[1], B[2], A[2]], col, Vector3.UP * 0.5 + m)
			_flat(k, "unit_fine", xf, [A[2], B[2], B[0], A[0]], col, Vector3.DOWN)
	for j in 8:
		var e := Vector3(cos(TAU * j / 8.0 + 0.13), 0, sin(TAU * j / 8.0 + 0.13))
		var s := Vector3.UP.cross(e) * w
		var H := Vector3.UP * w * 1.5
		var pts := []
		for q: float in [0.06, r * 0.6, r]:
			pts.append(e * q + Vector3.UP * (float(rise.call(q)) - w * 1.6))
		for i in 2:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			_flat(k, "unit_fine", xf, [a - s, b - s, b + H, a + H], col, Vector3.UP - s.normalized())
			_flat(k, "unit_fine", xf, [a + s, b + s, b + H, a + H], col, Vector3.UP + s.normalized())
			_flat(k, "unit_fine", xf, [a - s, b - s, b + s, a + s], col, Vector3.DOWN)
		_flat(k, "unit_fine", xf, [pts[2] - s, pts[2] + s, pts[2] + H], col, e)
	_turn(k, "unit_fine", xf, [Vector2(0.0, 0.02), Vector2(0.066, 0.02), Vector2(0.066, 0.03), Vector2(0.05, 0.036), Vector2(0.0, 0.037)], 12, _c(Color(0.3, 0.31, 0.32), SHEET))


# A pipe curb: a little box on the roof with a lid the pipes go in through.
static func _curb(k: Dictionary, xf: Transform3D, at: Vector3, col: Color) -> void:
	_box(k, "unit", xf, at + Vector3(-0.12, 0.0, -0.1), at + Vector3(0.12, 0.157, 0.1), col, "b")
	_box(k, "unit", xf, at + Vector3(-0.15, 0.157, -0.13), at + Vector3(0.15, 0.177, 0.13), _c(Color(col).darkened(0.12), GALV))


# A label on a front face: kind 0 a rating plate, 1 a yellow warning.
static func _sticker(k: Dictionary, xf: Transform3D, c: Vector3, w: float, h: float, kind: float) -> void:
	var ps := []
	var us := []
	for e: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		ps.append(c + Vector3(e[0] * w * 0.5, e[1] * h * 0.5, 0))
		us.append(Vector2(0.01 + 0.98 * (e[0] + 1) * 0.5 + kind * 2.0, (1 - e[1]) * 0.5))
	var B := Vector3.BACK
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		_put(k, "unit_fine", xf, [ps[t[0]], ps[t[1]], ps[t[2]]], [B, B, B], _c(Color(0.88, 0.88, 0.85), STICKER), B, [us[t[0]], us[t[1]], us[t[2]]])


# ---------------------------------------------------------------- the mesh kit (into town_buildings.gd's buckets)

static func _c(col: Color, kind: float) -> Color:
	return Color(col.r, col.g, col.b, kind)


# A box; `skip`: sides left out (l r b t f k: left, right, bottom, top, front, back).
static func _box(k: Dictionary, b: String, xf: Transform3D, lo: Vector3, hi: Vector3, col: Color, skip := "") -> void:
	for f: Array in [["l", Vector3.LEFT, [[0, 0, 0], [0, 0, 1], [0, 1, 1], [0, 1, 0]]], ["r", Vector3.RIGHT, [[1, 0, 0], [1, 0, 1], [1, 1, 1], [1, 1, 0]]],
			["b", Vector3.DOWN, [[0, 0, 0], [1, 0, 0], [1, 0, 1], [0, 0, 1]]], ["t", Vector3.UP, [[0, 1, 0], [1, 1, 0], [1, 1, 1], [0, 1, 1]]],
			["f", Vector3.BACK, [[0, 0, 1], [1, 0, 1], [1, 1, 1], [0, 1, 1]]], ["k", Vector3.FORWARD, [[0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0]]]]:
		if skip.contains(f[0]):
			continue
		var pts := []
		for c: Array in f[2]:
			pts.append(Vector3(hi.x if c[0] else lo.x, hi.y if c[1] else lo.y, hi.z if c[2] else lo.z))
		_flat(k, b, xf, pts, col, f[1])


# A flat convex face of 3 or more corners, facing n.
static func _flat(k: Dictionary, b: String, xf: Transform3D, pts: Array, col: Color, n: Vector3) -> void:
	var fn: Vector3 = ((pts[1] as Vector3) - pts[0]).cross((pts[2] as Vector3) - pts[0])
	if fn.length_squared() < 1e-16:
		return
	fn = fn.normalized()
	if fn.dot(n) < 0.0:
		fn = -fn
	for i in range(1, pts.size() - 1):
		_put(k, b, xf, [pts[0], pts[i], pts[i + 1]], [fn, fn, fn], col, n)


# One triangle, its corners' normals ns, facing n (Godot's front faces wind clockwise seen from the front).
static func _put(k: Dictionary, b: String, xf: Transform3D, p: Array, ns: Array, col: Color, n: Vector3, uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]) -> void:
	var fn: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0])
	if fn.length_squared() < 1e-16:
		return
	if not k.has(b):
		k[b] = [[], [], [], [], []]
	var bag: Array = k[b]
	var mid := Vector2.ZERO
	var c := col
	if b == "unit_fan":   # (the axis' middle, mesh units, and in the alpha which way it runs: the shader turns the blades)
		var ax := xf.basis.y
		var o := xf.origin / MESH_U
		c.a = 1.0 if absf(ax.y) > 0.5 else (0.6 if absf(ax.z) > 0.5 else 0.3)
		mid = Vector2(o.x, o.z) if c.a > 0.8 else (Vector2(o.x, o.y) if c.a > 0.45 else Vector2(o.z, o.y))
	for i: int in ([0, 2, 1] if fn.dot(n) > 0.0 else [0, 1, 2]):
		(bag[0] as Array).append(xf * (p[i] as Vector3))
		(bag[1] as Array).append((xf.basis * (ns[i] as Vector3)).normalized())
		(bag[2] as Array).append(c)
		(bag[3] as Array).append(uv[i])
		(bag[4] as Array).append(mid)


# A profile (radius, height), up the outside and over the top, turned about +y: smooth round, crisp along.
static func _turn(k: Dictionary, b: String, xf: Transform3D, prof: Array, n: int, col: Color) -> void:
	for j in prof.size() - 1:
		var p: Vector2 = prof[j]
		var q: Vector2 = prof[j + 1]
		var on := Vector2(q.y - p.y, p.x - q.x).normalized()
		for i in n:
			var c0 := _round(i, n)
			var c1 := _round(i + 1, n)
			var n0 := c0 * on.x + Vector3.UP * on.y
			var n1 := c1 * on.x + Vector3.UP * on.y
			var a := c0 * p.x + Vector3.UP * p.y
			var d := c1 * p.x + Vector3.UP * p.y
			var f := c1 * q.x + Vector3.UP * q.y
			var g := c0 * q.x + Vector3.UP * q.y
			_put(k, b, xf, [a, d, f], [n0, n1, n1], col, n0 + n1)
			_put(k, b, xf, [a, f, g], [n0, n1, n0], col, n0 + n1)


# A round pipe along pts, smooth, its ends open (they go into something).
static func _tube(k: Dictionary, b: String, xf: Transform3D, pts: Array, r: float, col: Color, n := 8) -> void:
	var rings := []
	var side := Vector3.ZERO
	for i in pts.size():
		var d := ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		if side == Vector3.ZERO:
			side = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)
		side = (side - d * side.dot(d)).normalized()
		var up := d.cross(side)
		var ring := []
		for j in n:
			ring.append(side * cos(TAU * j / n) + up * sin(TAU * j / n))
		rings.append(ring)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[i + 1]
		for j in n:
			var j1 := (j + 1) % n
			var m0: Vector3 = rings[i][j]
			var m1: Vector3 = rings[i][j1]
			var o0: Vector3 = rings[i + 1][j]
			var o1: Vector3 = rings[i + 1][j1]
			_put(k, b, xf, [a + m0 * r, a + m1 * r, c + o1 * r], [m0, m1, o1], col, m0 + m1)
			_put(k, b, xf, [a + m0 * r, c + o1 * r, c + o0 * r], [m0, o1, o0], col, m0 + m1)


# ---------------------------------------------------------------- materials

static func material(bucket: String, clean := false) -> Material:
	var fan := bucket == "unit_fan"
	var key := "fan" if fan else ("unit|clean" if clean else "unit")
	if not _mats.has(key):
		var sk := "@fan" if fan else "@unit"
		if not _mats.has(sk):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(FAN_SHADER if fan else SHADER)
			_mats[sk] = sh
		var m := ShaderMaterial.new()
		m.shader = _mats[sk]
		if not fan:
			m.set_shader_parameter("clean", 1.0 if clean else 0.0)
		_mats[key] = m
	return _mats[key]


# For fx_warmup.
static func materials() -> Array:
	return [material("unit"), material("unit_fan")]


const FAN_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// A unit's blades (rooftop_units.gd): UV2 the fan's middle, COLOR.a which way its axis runs. A slow turn, each its own phase.
void vertex() {
	float a = TIME * 2.6 + dot(UV2, vec2(17.0, 31.0));
	mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	if (COLOR.a > 0.8) {
		VERTEX.xz = UV2 + m * (VERTEX.xz - UV2);
		NORMAL.xz = m * NORMAL.xz;
	} else if (COLOR.a > 0.45) {
		VERTEX.xy = UV2 + m * (VERTEX.xy - UV2);
		NORMAL.xy = m * NORMAL.xy;
	} else {
		VERTEX.zy = UV2 + m * (VERTEX.zy - UV2);
		NORMAL.zy = m * NORMAL.zy;
	}
}
void fragment() {
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.55;
	SPECULAR = 0.45;
}
"""

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
// An air conditioner (rooftop_units.gd). COLOR: the colour as seen; its alpha the kind of surface (tenths): 1 painted sheet
// steel, 0.9 a coil's fins, 0.8 galvanised, 0.7 wire, 0.6 foam and rubber, 0.5 copper, 0.4 a sticker (UV), 0 the dark inside.
// Metres, the building's own space.
uniform float clean = 0.0;
varying vec3 lp;
varying vec3 ln;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fb(vec2 p) { return vn(p) * 0.55 + vn(p * 2.3 + 11.0) * 0.3 + vn(p * 5.1 + 3.0) * 0.15; }
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * s;
	ln = NORMAL;
}
void fragment() {
	vec3 col = COLOR.rgb;
	int mode = int(COLOR.a * 10.0 + 0.5);
	vec3 an = abs(ln);
	bool top = an.y > 0.7;
	vec2 q = top ? lp.xz : vec2(an.x > an.z + 0.002 ? lp.z : lp.x, lp.y);
	float px = max(length(dFdx(lp)), length(dFdy(lp)));
	float fk = 1.0 - smoothstep(0.002, 0.012, px);
	float dirty = 1.0 - clean;
	float rough = 0.5;
	float spec = 0.45;
	float metal = 0.0;
	if (mode == 10) {
		// painted sheet: chalked by the sun, rain runs down its sides, a dusty top, rust freckles where the paint is thin
		float big = fb(q * 1.7);
		col *= 0.95 + 0.1 * big;
		if (top) {
			col = mix(col, vec3(0.5, 0.47, 0.42), smoothstep(0.45, 0.75, fb(q * 2.6 + 5.0)) * 0.3 * dirty);
		} else {
			float runs = smoothstep(0.52, 0.85, vn(vec2(q.x * 16.0, q.y * 0.9)));
			col *= 1.0 - 0.16 * runs * dirty;
		}
		float rust = smoothstep(0.79, 0.86, fb(q * 13.0 + 21.0)) * dirty;
		col = mix(col, vec3(0.42, 0.22, 0.12), rust * 0.55);
		rough = mix(0.48, 0.85, max(rust, big * 0.5));
	} else if (mode == 9) {
		// the coil: thin upright fins, bent here and there, the tubes' ghosts across them, lint
		float bend = fb(q * 7.0) * 0.012;
		float f = q.x + bend * smoothstep(0.55, 0.7, vn(q * 4.0));
		float fin = abs(fract(f / 0.011) - 0.5) * 2.0;
		float fine = 1.0 - smoothstep(0.0012, 0.005, px);
		col *= mix(1.0, 0.55 + 0.8 * fin, fine);
		col *= 0.86 + 0.2 * smoothstep(0.2, 0.5, abs(fract(q.y / 0.05) - 0.5)) * fine;
		col = mix(col, vec3(0.42, 0.4, 0.36), smoothstep(0.55, 0.8, fb(q * 3.3 + 8.0)) * 0.35 * dirty);
		rough = 0.6;
		metal = 0.25;
	} else if (mode == 8) {
		// galvanised: the spangle, white bloom where water has stood
		vec2 g = q * 34.0 + vec2(vn(q * 21.0), vn(q * 21.0 + 7.0)) * 1.3;
		col *= mix(1.0, 0.9 + 0.2 * h21(floor(g)), fk);
		col = mix(col, vec3(0.8, 0.81, 0.8), smoothstep(0.55, 0.8, fb(q * 2.9 + 2.0)) * 0.3 * dirty);
		rough = 0.45;
		metal = 0.35;
	} else if (mode == 6) {
		col *= 0.85 + 0.3 * vn(q * 90.0) * fk;
		rough = 0.95;
		spec = 0.2;
	} else if (mode == 5) {
		col = mix(col, vec3(0.3, 0.42, 0.36), smoothstep(0.6, 0.8, fb(q * 14.0)) * 0.5 * dirty);
		rough = 0.35;
		metal = 0.5;
	} else if (mode == 4) {
		vec2 u = vec2(fract(UV.x), UV.y);
		if (UV.x > 1.5) {   // a warning: yellow, a black triangle with its bolt
			float tri = step(0.16, u.y) * step(u.y, 0.86) * step(abs(u.x - 0.5), (u.y - 0.16) * 0.58);
			float bolt = step(abs(u.x - 0.5 + (u.y - 0.6) * 0.3), 0.04) * step(abs(u.y - 0.6), 0.16);
			col = mix(vec3(0.93, 0.74, 0.1), vec3(0.08), tri * (1.0 - bolt));
		} else {            // a maker's bar, rows of small print under it
			float row = fract(u.y * 9.0);
			float ink = step(0.3, row) * step(row, 0.66) * step(0.42, h21(floor(vec2(u.x * 26.0, u.y * 9.0)))) * step(0.08, u.x) * step(u.x, 0.92) * step(0.3, u.y) * step(u.y, 0.93);
			col = mix(col, vec3(0.16), ink * 0.8);
			col = mix(col, vec3(0.16, 0.3, 0.5), step(u.y, 0.22));
		}
		col *= 0.92 + 0.1 * vn(q * 40.0);
		rough = 0.4;
	} else if (mode == 0) {
		rough = 1.0;
		spec = 0.05;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
"""
