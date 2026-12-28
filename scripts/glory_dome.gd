# The golden-domed rotunda and its little sister, the cupola (Dec 23 2026: the map Cloud Nine). Both open pavilions you walk
# through; front +z, origin the bottom middle.
#   glory_rotunda  two marble steps to an inlaid floor (0.35), eight pairs of fluted columns with feathered capitals, arches with a
#                  winged halo in every corner, a frieze of vines, a drum of sixteen small warm windows, a dome covered in gold
#                  relief, and on its lantern golden wings round a halo ("the winged tower"). Open to the front, the back and both
#                  sides; a filigree rail (0.95) in the four corners between. A painted vault of stars inside.
#   glory_cupola   one step (0.18), six slim columns, round arches, a bell of golden plumage, the same wings, small.
# Looks: 0 white marble and gold, 1 rose marble and rose gold, 2 basalt and brass (flames for feathers, horns for wings).
# One bay is made and stamped round (glory_dome_shapes.gd); two surfaces, so two draws (glory_dome_shaders.gd).
extends RefCounted

const S = preload("res://scripts/glory_dome_shapes.gd")
const M = preload("res://scripts/glory_dome_shaders.gd")
const CH = preload("res://scripts/cloud_houses.gd")

const KINDS := {"glory_rotunda": "Golden-domed rotunda (open pavilion)", "glory_cupola": "Golden cupola (small open turret)"}
const SIZES := {"glory_rotunda": Vector3(10.0, 13.5, 10.0), "glory_cupola": Vector3(4.4, 8.6, 4.4)}   # x, y, z in meters; origin = bottom middle, front +z
const LOOKS := {"glory_rotunda": ["White marble and gold", "Rose marble and rose gold", "Hellish: basalt and brass"], "glory_cupola": ["White marble and gold", "Rose marble and rose gold", "Hellish: basalt and brass"]}

# Vertex colors, as seen: polished gold, the darker gold behind the relief (the marble's are in the shader)
const PALETTES := [
	{"gold": Color(1.0, 0.795, 0.38), "deep": Color(0.95, 0.68, 0.28), "hell": false},
	{"gold": Color(0.97, 0.74, 0.61), "deep": Color(0.87, 0.58, 0.46), "hell": false},
	{"gold": Color(0.9, 0.66, 0.32), "deep": Color(0.62, 0.4, 0.18), "hell": true}]

const STAR := [0.0, 1.0, 0.62, 0.3, 0.0]   # (a ray, closed at both ends)

static var _built := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(_kind: String) -> Array:
	return ["Buildings", "Heavenly garden"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return M.materials()


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, PALETTES.size() - 1)
	var key := "%s_%d" % [kind, look]
	if not _built.has(key):
		var k := S.Kit.new()
		var P: Dictionary = PALETTES[look].duplicate()
		P["look"] = look
		P["shape"] = S.FLAME if P["hell"] else S.FEATHER
		if kind == "glory_cupola":
			_cupola(k, P)
		else:
			_rotunda(k, P)
		_built[key] = {"mesh": k.commit(M.material), "shapes": k.shapes}
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _built[key]["mesh"]
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in _built[key]["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var ns := CH.NightSync.new()
	ns.name = "NightSync"
	ns.mats = M.night_materials()
	root.add_child(ns)
	return root


# A color with the pattern its surface wears (glory_dome_shaders.gd).
static func _c(col: Color, pattern := 10) -> Color:
	return Color(col.r, col.g, col.b, pattern / 10.0)


static func _inlay(P: Dictionary, pattern: int) -> Color:
	return Color(P["look"] * 0.5, 1.0, 1.0, pattern / 10.0)


# Marble, 1 or its slightly darker courses 0; inside, out of the sun, it catches more light from the floor.
static func _stone(P: Dictionary, shade := 1.0, inside := false) -> Color:
	return Color(P["look"] * 0.5, shade, 1.0 if inside else 0.8, 0.2)


static func _v2(list: Array) -> Array:
	var out := []
	for i in range(0, list.size(), 2):
		out.append(Vector2(list[i], list[i + 1]))
	return out


# ---------------------------------------------------------------- the rotunda

const N := 8
const HALF := PI / N        # half a bay
const RING := 4.0           # the piers' middles
const FLOOR := 0.35
const BUD_R := 4.635        # the golden buds on the cornice

static func _rotunda(k, P: Dictionary) -> void:
	_steps(k, P, [[5.0, 0.0, 0.175], [4.6, 0.175, FLOOR]], 72, 4.6)
	var bay := S.Kit.new()
	var pier := S.Kit.new()
	_pier(pier, P)
	bay.stamp(pier, Transform3D(Basis(Vector3.UP, HALF), Vector3.ZERO))
	_arch(bay, P, {"half": HALF, "ring": RING, "t": 0.23, "ys": 3.62, "top": 4.97, "edge": deg_to_rad(15.75), "segs": 14, "band": 1.0, "s": 1.0, "cy": 0.93, "strip": 0.12, "reps": 7.0})
	_entablature(bay, P)
	_drum(bay, P)
	_dome(bay, P)
	_vault(bay, P)
	for i in N:
		k.stamp(bay, Transform3D(Basis(Vector3.UP, TAU * i / N), Vector3.ZERO))
	var rail := S.Kit.new()
	_filigree(rail, P)
	for i in 4:
		var turn := Basis(Vector3.UP, TAU * (i + 0.5) / 4.0)
		k.stamp(rail, Transform3D(turn, Vector3.ZERO))
		for s: float in [-1.0, 1.0]:
			var b := turn * Basis(Vector3.UP, 0.152 * s)
			k.solid_box(b * Vector3(0, FLOOR + 0.475, RING - 0.012), Vector3(1.235, 0.95, 0.12), b)
	_lantern(k, P)
	if P["hell"]:
		_horns(k, P, Vector3(0, 12.44, 0), 1.0)
	else:
		_wings(k, P, Vector3(0, 12.44, 0), 1.0)
	_rotunda_solids(k)


# Round steps with softened edges and a gold line let into each tread, and the inlaid floor. rows: [radius, foot, top].
static func _steps(k, P: Dictionary, rows: Array, segs: int, floor_r: float) -> void:
	for i in rows.size():
		var r: float = rows[i][0]
		var y0: float = rows[i][1]
		var y1: float = rows[i][2]
		var last: bool = i == rows.size() - 1
		k.lathe("inlay", _v2([r, y0, r, y1 - 0.028]), 0, TAU, segs, _stone(P, 0.0))
		k.lathe("inlay", _v2([r, y1 - 0.028, r - 0.03, y1]), 0, TAU, segs, _stone(P))
		if not last:
			k.lathe("inlay", _v2([r - 0.03, y1, float(rows[i + 1][0]) - 0.02, y1]), 0, TAU, segs, _stone(P))
	var top: float = rows[-1][2]
	var d = k.b("inlay")
	var mid: int = d.put(Vector3(0, top, 0), Vector3.UP, _inlay(P, 10), Vector2.ZERO)
	var rr: float = floor_r - 0.03
	for j in segs + 1:
		var a := TAU * j / segs
		var q := Vector2(sin(a), cos(a)) * rr
		d.put(Vector3(q.x, top, q.y), Vector3.UP, _inlay(P, 10), q * 4.6 / floor_r)
	for j in segs:
		d.tri(mid, mid + 1 + j, mid + 2 + j)


# A pier, at z = RING: a paneled pedestal, a pair of fluted columns with feathered capitals, a block for the arches to stand on.
static func _pier(k, P: Dictionary) -> void:
	var st := _stone(P)
	var c := Vector3(0, 0, RING)
	k.cbox("inlay", c + Vector3(0, 0.4, 0), Vector3(0.94, 0.11, 0.54), 0.018, _stone(P, 0.0), Basis(), "b")
	k.cbox("inlay", c + Vector3(0, 0.58, 0), Vector3(0.86, 0.27, 0.46), 0.014, st, Basis(), "bt")
	k.cbox("inlay", c + Vector3(0, 0.74, 0), Vector3(0.93, 0.066, 0.53), 0.016, st, Basis())
	for s: float in [1.0, -1.0]:
		_panel(k, c + Vector3(0, 0.58, 0.23 * s), Basis() if s > 0.0 else Basis(Vector3.UP, PI), 0.66, 0.165, 2.0, P)
		_column(k, P, c + Vector3(0.26 * s, 0, 0), 0.768, 3.385, 0.145, 0.125, 0.215)
	k.cbox("gold", c + Vector3(0, 3.406, 0), Vector3(0.97, 0.056, 0.5), 0.014, _c(P["gold"]))
	k.cbox("inlay", c + Vector3(0, 3.49, 0), Vector3(0.93, 0.13, 0.47), 0.012, st, Basis(), "bt")
	k.cbox("inlay", c + Vector3(0, 3.59, 0), Vector3(1.02, 0.076, 0.57), 0.018, st)


# A sunken-edged gold panel with a vine on it, standing on a flat face.
static func _panel(k, c: Vector3, b: Basis, w: float, h: float, reps: float, P: Dictionary) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return c + b * Vector3(x, y, z)
	var x := w * 0.5
	var y := h * 0.5
	var u := [Vector2(0, 0), Vector2(reps, 0), Vector2(reps, 1), Vector2(0, 1)]
	k.quad("gold", at.call(-x, -y, 0.01), at.call(x, -y, 0.01), at.call(x, y, 0.01), at.call(-x, y, 0.01), b.z, _c(P["gold"], 7), u)
	var o := 0.016
	var e := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i in 4:
		var p: Vector2 = e[i]
		var q: Vector2 = e[(i + 1) % 4]
		var m := ((p + q) * 0.5)
		k.quad("gold", at.call(p.x * x, p.y * y, 0.01), at.call(q.x * x, q.y * y, 0.01), at.call(q.x * (x + o), q.y * (y + o), -0.004), at.call(p.x * (x + o), p.y * (y + o), -0.004),
				b * Vector3(m.x, m.y, 0.7).normalized(), _c(P["gold"]))


# A column from y0 to y1 (its capital's top): base, gold ring, fluted shaft r0 to r1, a bell of upright feathers rc wide.
static func _column(k, P: Dictionary, at: Vector3, y0: float, y1: float, r0: float, r1: float, rc: float) -> void:
	var g := _c(P["gold"])
	var f := r0 / 0.145
	k.lathe("inlay", [Vector2(r0 + 0.035 * f, y0), Vector2(r0 + 0.052 * f, y0 + 0.03 * f), Vector2(r0 + 0.012 * f, y0 + 0.075 * f)], 0, TAU, 14, _stone(P), false, false, at)
	k.lathe("gold", [Vector2(r0 + 0.008 * f, y0 + 0.07 * f), Vector2(r0 + 0.032 * f, y0 + 0.092 * f), Vector2(r0 - 0.004, y0 + 0.118 * f)], 0, TAU, 14, g, false, false, at)
	var cap := 0.42 * f   # (how tall the capital is)
	var ys := y0 + 0.11 * f
	var ye := y1 - cap
	k.lathe("inlay", [Vector2(r0, ys), Vector2(r1, ye + 0.01)], 0, TAU, 36, _stone(P), false, false, at, 0, 1, [12, [0.026 * f, 0.022 * f]])
	k.lathe("gold", [Vector2(r1 - 0.004, ye), Vector2(r1 + 0.024 * f, ye + 0.022 * f), Vector2(r1 - 0.002, ye + 0.045 * f)], 0, TAU, 12, g, false, false, at)
	var bell := PackedVector2Array([Vector2(r1 - 0.006, ye + 0.04 * f), Vector2(lerpf(r1, rc, 0.16), ye + cap * 0.55), Vector2(rc, y1)])
	k.lathe("gold", Array(bell), 0, TAU, 12, _c(P["deep"]), false, false, at)
	var board := S.Surf.new(bell, TAU / 16.0)
	var on := func(p: Vector2, h: float) -> Vector3: return at + board.at(p, h)
	for i in 8:
		k.plume("gold", on, Vector2(i * 2.0, 0.12), PI * 0.5, board.top * 0.93, 0.92, 0.5, _c(P["gold"], 9), 0.0, 4, P["shape"], 0.16)


# One bay of the arcade, its opening in the middle: both faces of the wall, the gilded underside, moldings, a keystone, and in the
# corner over the pier (at +half) a winged halo. G: half a bay, ring, half thickness, spring, top, the opening's edge (radians)...
static func _arch(k, P: Dictionary, G: Dictionary) -> void:
	var half: float = G["half"]
	var ring: float = G["ring"]
	var ys: float = G["ys"]
	var top: float = G["top"]
	var edge: float = G["edge"]
	var n: int = G["segs"]
	var bd: float = G["band"]
	var ar := ring * sin(edge)
	var ro: float = ring + G["t"]
	var ri: float = ring - G["t"]
	var st := _stone(P)
	# a place on the arch: t round it (PI left foot, 0 right foot), w out from its edge, at radius r
	var pt := func(t: float, w: float, r: float) -> Vector3:
		var a := asin((ar + w) * cos(t) / ring)
		return Vector3(sin(a) * r, ys + (ar + w) * sin(t), cos(a) * r)
	var s: float = G["s"]
	var cy: float = ys + float(G["cy"])
	for side: float in [1.0, -1.0]:
		var r := ro if side > 0.0 else ri
		var m = k.b("inlay" if side > 0.0 else "inlay")
		var cols := [Vector2(-half, ys), Vector2(-edge, ys)]
		for i in range(1, n):
			var t := PI * (1.0 - float(i) / n)
			cols.append(Vector2(asin(ar * cos(t) / ring), ys + ar * sin(t)))
		cols.append_array([Vector2(edge, ys), Vector2(half, ys)])
		var base: int = m.v.size()
		for q: Vector2 in cols:
			var out := Vector3(sin(q.x), 0, cos(q.x))
			for y: float in [q.y, top]:
				m.put(Vector3(out.x * r, y, out.z * r), out * side, st if side > 0.0 else _inlay(P, 3), Vector2((half - absf(q.x)) * ri, y - cy) / s)
		for i in cols.size() - 1:
			m.tri(base + i * 2, base + i * 2 + 1, base + i * 2 + 3)
			m.tri(base + i * 2, base + i * 2 + 3, base + i * 2 + 2)
	# the underside: marble, a gilded strip, marble
	var sw: float = G["strip"]
	for e: Array in [["inlay", ri, ring - sw, _stone(P, 1.0, true)], ["gold", ring - sw, ring + sw, _c(P["gold"], 7)], ["inlay", ring + sw, ro + 0.03 * bd, _stone(P, 1.0, true)]]:
		var d = k.b(e[0])
		var base: int = d.v.size()
		for i in n + 1:
			var t := PI * i / n
			var a := asin(ar * cos(t) / ring)
			var nn := -(Vector3(cos(a), 0, -sin(a)) * cos(t) + Vector3.UP * sin(t))
			for j in 2:
				d.put(pt.call(t, 0.0, e[1 + j]), nn, e[3], Vector2(float(i) / n * float(G["reps"]), j))
		for i in n:
			d.tri(base + i * 2, base + i * 2 + 1, base + i * 2 + 3)
			d.tri(base + i * 2, base + i * 2 + 3, base + i * 2 + 2)
	# moldings: a marble band and a gold bead outside, a gold bead inside
	for e: Array in [["inlay", ro, 1.0, [0.0, 0.03, 0.09, 0.03], Vector3.BACK, st],
			["gold", ro, 1.0, [0.086, 0.02, 0.118, 0.066, 0.155, -0.012], Vector3.BACK, _c(P["gold"], 6)],
			["gold", ri, -1.0, [0.0, 0.0, 0.045, 0.045, 0.1, -0.01], Vector3.FORWARD, _c(P["gold"], 6)]]:
		var rows := []
		var uvs := []
		for i in n + 1:
			var line := PackedVector3Array()
			var ul := PackedVector2Array()
			for j in range(0, e[3].size(), 2):
				line.append(pt.call(PI * i / n, float(e[3][j]) * bd, float(e[1]) + float(e[2]) * float(e[3][j + 1]) * bd))
				ul.append(Vector2(float(j) / (e[3].size() - 2), i * 0.8))
			rows.append(line)
			uvs.append(ul)
		k.sheet(e[0], rows, uvs, e[5], e[4])
	# the keystone, a feather on it
	var ky := ys + ar
	k.cbox("inlay", Vector3(0, ky + 0.2 * bd, ro + 0.03 * bd), Vector3(0.27, 0.48, 0.17) * bd, 0.02 * bd, st)
	var face := func(p: Vector2, h: float) -> Vector3: return Vector3(p.x, p.y, ro + 0.115 * bd + h)
	k.plume("gold", face, Vector2(0, ky + 0.0 * bd), PI * 0.5, 0.4 * bd, 0.085 * bd, 0.035 * bd, _c(P["gold"], 9), 0.0, 5, P["shape"], 0.008)
	# the winged halo over the pier
	var on := func(p: Vector2, h: float) -> Vector3:
		var a := half + p.x * s / ro
		return Vector3(sin(a) * (ro + h * s), cy + p.y * s, cos(a) * (ro + h * s))
	var g := _c(P["gold"])
	var fe := _c(P["gold"], 9)
	k.ring("gold", on, Vector2.ZERO, 0.2, 0.034, 0.045, 20, g)
	k.boss("gold", on, Vector2.ZERO, 0.105, 0.05, 10, g)
	for e: Array in [[-90.0, 0.62, 0.075], [-112.0, 0.44, 0.06], [-68.0, 0.44, 0.06]]:   # a tail hanging down between the arches
		k.plume("gold", on, Vector2.from_angle(deg_to_rad(e[0])) * 0.235, deg_to_rad(e[0]), e[1], e[2], 0.045, fe, 0.0, 4, P["shape"])
	for sx: float in [-1.0, 1.0]:
		for e: Array in [[38.0, 0.3, 0.06, 0.0], [22.0, 0.52, 0.07, -0.1], [4.0, 0.78, 0.075, 0.38]]:
			var a := deg_to_rad(e[0])
			k.plume("gold", on, Vector2(cos(a) * 0.225 * sx, sin(a) * 0.225 + 0.02), a if sx > 0.0 else PI - a, e[1], e[2], 0.045, fe, float(e[3]) * sx, 5, P["shape"])


# The ring the arches carry: fasciae, a gold bead, a frieze of vines, blocks under a wide cornice; and its inside.
static func _entablature(k, P: Dictionary) -> void:
	var st := _stone(P)
	var g := _c(P["gold"])
	var a0 := -HALF
	k.lathe("inlay", _v2([4.22, 4.95, 4.28, 4.95, 4.28, 5.05, 4.315, 5.05, 4.315, 5.15]), a0, HALF, 8, st, true)
	k.lathe("gold", _v2([4.31, 5.145, 4.362, 5.162, 4.362, 5.188, 4.29, 5.212]), a0, HALF, 8, g)
	k.lathe("gold", _v2([4.294, 5.205, 4.294, 5.53]), a0, HALF, 8, _c(P["gold"], 7), false, false, Vector3.ZERO, 0.0, 5.0)
	k.lathe("inlay", _v2([4.288, 5.525, 4.37, 5.555, 4.41, 5.625]), a0, HALF, 8, st)
	k.lathe("inlay", _v2([4.41, 5.625, 4.41, 5.72, 4.64, 5.72, 4.64, 5.812]), a0, HALF, 8, st, true)
	k.lathe("gold", _v2([4.634, 5.806, 4.672, 5.84, 4.728, 5.895, 4.735, 5.95]), a0, HALF, 8, _c(P["gold"], 4), false, false, Vector3.ZERO, 0.0, 22.0)
	k.lathe("inlay", _v2([4.735, 5.95, 3.7, 5.95]), a0, HALF, 8, _stone(P, 0.0))
	for i in 9:
		var b := Basis(Vector3.UP, a0 + (i + 0.5) * HALF / 4.5)
		var e := [Vector3(-0.075, 5.626, 4.4), Vector3(0.075, 5.626, 4.4), Vector3(0.075, 5.65, 4.6), Vector3(-0.075, 5.65, 4.6), Vector3(-0.075, 5.725, 4.4), Vector3(0.075, 5.725, 4.4), Vector3(0.075, 5.725, 4.6), Vector3(-0.075, 5.725, 4.6)]
		for f: Array in [[0, 1, 2, 3, Vector3(0, -1, 0.1)], [3, 2, 6, 7, Vector3(0, 0, 1)], [1, 2, 6, 5, Vector3(1, 0, 0)], [0, 3, 7, 4, Vector3(-1, 0, 0)]]:
			k.quad("inlay", b * e[f[0]], b * e[f[1]], b * e[f[2]], b * e[f[3]], b * (f[4] as Vector3).normalized(), st)
	# a golden bud on the cornice over every pier
	var at := Vector3(sin(HALF), 0, cos(HALF)) * BUD_R
	k.lathe("inlay", _v2([0.088, 5.946, 0.084, 6.03, 0.05, 6.05]), 0, TAU, 8, st, true, false, at)
	k.lathe("gold", _v2([0.045, 6.045, 0.118, 6.19, 0.1, 6.33, 0.04, 6.45, 0.0, 6.6]), 0, TAU, 10, g, false, false, at)
	# inside
	k.lathe("inlay", _v2([3.775, 4.95, 3.72, 4.95, 3.72, 5.085]), a0, HALF, 8, _stone(P, 1.0, true), true, true)
	k.lathe("gold", _v2([3.725, 5.08, 3.685, 5.1, 3.685, 5.122, 3.735, 5.146]), a0, HALF, 8, g, false, true)
	k.lathe("gold", _v2([3.73, 5.14, 3.73, 5.42]), a0, HALF, 8, _c(P["gold"], 7), false, true, Vector3.ZERO, 0.0, 5.0)
	k.lathe("inlay", _v2([3.735, 5.415, 3.64, 5.54, 3.4, 5.6]), a0, HALF, 8, _stone(P, 1.0, true), false, true)
	k.lathe("gold", _v2([3.405, 5.595, 3.36, 5.622, 3.405, 5.655]), a0, HALF, 8, g, false, true)


# The drum: a foot, sixteen round windows between slim pilasters that each wear a long feather, a crown; its painted inside.
static func _drum(k, P: Dictionary) -> void:
	var st := _stone(P)
	var g := _c(P["gold"])
	k.lathe("inlay", _v2([3.83, 5.945, 3.83, 6.1, 3.79, 6.13, 3.71, 6.14]), -HALF, HALF, 8, st, true)
	k.lathe("inlay", _v2([3.72, 6.135, 3.72, 7.29]), -HALF, HALF, 8, st)
	k.lathe("gold", _v2([3.71, 7.275, 3.772, 7.312, 3.72, 7.35]), -HALF, HALF, 8, g)
	k.lathe("inlay", _v2([3.72, 7.345, 3.93, 7.375, 3.95, 7.375, 3.95, 7.46]), -HALF, HALF, 8, st, true)
	k.lathe("gold", _v2([3.945, 7.455, 3.97, 7.505, 3.9, 7.55]), -HALF, HALF, 8, g)
	k.lathe("inlay", _v2([3.9, 7.55, 3.62, 7.55]), -HALF, HALF, 8, _stone(P, 0.0))
	var y := 6.72
	var on := func(p: Vector2, h: float) -> Vector3:
		var a := p.x / 3.72
		return Vector3(sin(a) * (3.72 + h), y + p.y, cos(a) * (3.72 + h))
	for s: float in [-0.5, 0.5]:
		var c := Vector2(HALF * s * 3.72, 0)
		k.boss("inlay", on, c, 0.4, 0.008, 20, _inlay(P, 4), true)   # (its gold ring is the shader's)
	for a: float in [0.0, HALF]:
		var b := Basis(Vector3.UP, a)
		k.cbox("inlay", b * Vector3(0, 6.71, 3.735), Vector3(0.2, 1.16, 0.09), 0.016, _stone(P, 0.0), b, "bt")
		var face := func(p: Vector2, h: float) -> Vector3: return b * Vector3(p.x, p.y, 3.78 + h)
		k.plume("gold", face, Vector2(0, 6.22), PI * 0.5, 0.98, 0.062, 0.03, _c(P["gold"], 9), 0.0, 5, P["shape"], 0.008)
	# inside: windows, panels and feathers, all inlaid
	var d = k.b("inlay")
	var n0: int = d.uv.size()
	k.lathe("inlay", _v2([3.4, 5.645, 3.4, 7.31]), -HALF, HALF, 8, _inlay(P, 7), false, true, Vector3.ZERO, -1.0, 1.0)
	for i in range(n0, d.uv.size()):
		d.uv[i] = Vector2(d.uv[i].x, d.v[i].y - y)
	k.lathe("gold", _v2([3.41, 7.295, 3.335, 7.33, 3.27, 7.385, 3.33, 7.4]), -HALF, HALF, 8, g, false, true)


# A Surf's own mesh between x0 and x1, every step-th point of its profile a row; UV the Surf's.
static func _skin(k, name: String, surf, step: int, x0: float, x1: float, segs: int, col: Color) -> void:
	var d = k.b(name)
	var base: int = d.v.size()
	var rows := 0
	for i in range(0, surf.prof.size(), step):
		var m: Vector2 = surf._nrm(i)
		for j in segs + 1:
			var x := lerpf(x0, x1, float(j) / segs)
			var a: float = x * surf.half
			var r: float = surf.prof[i].x
			d.put(Vector3(sin(a) * r, surf.prof[i].y, cos(a) * r), Vector3(sin(a) * m.x, m.y, cos(a) * m.x), col, Vector2(x, surf.iso[i]))
		rows += 1
	for i in rows - 1:
		for j in segs:
			var p := base + i * (segs + 1) + j
			d.tri(p, p + segs + 1, p + segs + 2)
			d.tri(p, p + segs + 2, p + 1)


# A rib up a Surf at x, w half across it.
static func _rib(k, surf, x: float, y0: float, y1: float, w: float, h: float, n: int, col: Color) -> void:
	var rows := []
	var uvs := []
	for i in n + 1:
		var y := lerpf(y0, y1, float(i) / n)
		if i == 1:
			y = y0 + 0.08
		var line := PackedVector3Array()
		var ul := PackedVector2Array()
		for e: Vector2 in [Vector2(-1, -0.02), Vector2(-0.6, h * 0.8), Vector2(0, h), Vector2(0.6, h * 0.8), Vector2(1, -0.02)]:
			line.append(surf.at(Vector2(x + e.x * w, y), e.y if i > 0 and i < n else -0.02))   # (both ends sink in)
			ul.append(Vector2(e.x * 0.5 + 0.5, y * 3.0))
		rows.append(line)
		uvs.append(ul)
	var mid := Vector2(x, (y0 + y1) * 0.5)
	k.sheet("gold", rows, uvs, col, surf.at(mid, 1.0) - surf.at(mid, 0.0))


const DOME_R := 3.6
const DOME_H := 3.25
const DOME_Y := 7.55

# One panel of the dome: engraved plumage, and on it a winged halo over vine scrolls, one great plume climbing to the lantern; a corded rib.
static func _dome(k, P: Dictionary) -> void:
	var g := _c(P["gold"])
	var fe := _c(P["gold"], 9)
	var sh: Array = P["shape"]
	k.lathe("gold", _v2([3.7, 7.545, 3.735, 7.6, 3.69, 7.665, 3.57, 7.7]), -HALF, HALF, 8, _c(P["gold"], 4), false, false, Vector3.ZERO, 0.0, 18.0)
	var dome = S.Surf.new(S.ellipse(DOME_R, DOME_H, DOME_Y, 0.72, 61), HALF)
	_skin(k, "gold", dome, 6, -1.0, 1.0, 8, _c(P["deep"], 8))
	_rib(k, dome, 1.0, 0.06, dome.top, 0.085, 0.07, 12, _c(P["gold"], 6))
	var on: Callable = dome.at
	# the halo, a star of rays in it
	var c := Vector2(0, 1.12)
	k.ring("gold", on, c, 0.29, 0.045, 0.06, 18, g)
	k.boss("gold", on, c, 0.1, 0.07, 10, g)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		k.plume("gold", on, c + Vector2.from_angle(a) * 0.08, a, 0.17, 0.036, 0.045, g, 0.0, 3, S.FLAME)
	for sx: float in [-1.0, 1.0]:
		# wings: five feathers a side
		for e: Array in [[66.0, 0.4, 0.075, 0.1], [47.0, 0.56, 0.085, 0.0], [28.0, 0.6, 0.085, -0.05], [10.0, 0.54, 0.08, -0.1], [-9.0, 0.4, 0.07, -0.1]]:
			var a := deg_to_rad(e[0])
			k.plume("gold", on, c + Vector2(cos(a) * 0.3 * sx, sin(a) * 0.3), a if sx > 0.0 else PI - a, e[1], e[2], 0.055, fe, float(e[3]) * sx, 5, sh)
		# vine scrolls under them, a leaf or two on each
		var coil := S.scroll(Vector2(0.52 * sx, 0.42), 0.23, 0.05, PI * 0.5, -1.35 * sx, 21)
		var stem := S.bezier(Vector2(0.0, 0.2), Vector2(0.06 * sx, 0.5), Vector2(0.28 * sx, 0.68), coil[0], 5)
		stem.pop_back()
		var w := []
		for i in stem.size() + coil.size():
			w.append(lerpf(0.045, 0.024, float(i) / 24.0))
		k.vine("gold", on, stem + coil, w, 0.05, g)
		k.boss("gold", on, Vector2(0.52 * sx, 0.42), 0.07, 0.05, 8, g)
		for e: Array in [[0.2, 0.52, 118.0, 0.24], [0.76, 0.56, 48.0, 0.22], [0.77, 0.3, -30.0, 0.17]]:
			var a := deg_to_rad(e[2])
			k.plume("gold", on, Vector2(float(e[0]) * sx, e[1]), a if sx > 0.0 else PI - a, e[3], 0.055, 0.045, fe, 0.4 * sx, 4, sh)
		# the great plume's barbs
		for i in 5:
			var y := 1.72 + i * 0.58
			k.plume("gold", on, Vector2(0.02 * sx, y), deg_to_rad(90.0 - 34.0 * sx), 0.74 - i * 0.02, 0.105, 0.05, fe, -0.3 * -sx, 4, sh)
	k.vine("gold", on, [Vector2(0, 1.5), Vector2(0, 2.2), Vector2(0, 2.9), Vector2(0, 3.6), Vector2(0, 4.3), Vector2(0, 4.9)], [0.045], 0.075, g)


# The painted vault: sky, clouds, stars and rays (the shader), slim gold ribs.
static func _vault(k, P: Dictionary) -> void:
	var vault = S.Surf.new(S.ellipse(3.3, 2.85, 7.36, 0.5, 41), TAU / 16.0, true)
	_skin(k, "inlay", vault, 5, -1.0, 1.0, 7, _inlay(P, 8))
	_rib(k, vault, 1.0, 0.0, vault.top, 0.075, 0.075, 7, _c(P["gold"], 6))


# The lantern: a warm light in a ring of little columns, a bell cap, a stem for the wings. And the sun that shows inside, under it.
static func _lantern(k, P: Dictionary) -> void:
	var st := _stone(P)
	var g := _c(P["gold"])
	k.lathe("gold", _v2([0.82, 10.66, 0.86, 10.73, 0.8, 10.8, 0.68, 10.82]), 0, TAU, 18, g)
	k.lathe("inlay", _v2([0.69, 10.815, 0.69, 10.9, 0.66, 10.92, 0.3, 10.92]), 0, TAU, 18, st, true)
	k.lathe("inlay", _v2([0.4, 10.915, 0.4, 11.43]), 0, TAU, 12, _inlay(P, 5))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		k.lathe("inlay", _v2([0.052, 10.915, 0.042, 11.43]), 0, TAU, 6, st, false, false, Vector3(sin(a), 0, cos(a)) * 0.57)
	k.lathe("inlay", _v2([0.3, 11.425, 0.68, 11.425, 0.7, 11.45, 0.7, 11.52]), 0, TAU, 18, st, true)
	k.lathe("gold", _v2([0.695, 11.515, 0.735, 11.545, 0.6, 11.63, 0.44, 11.8, 0.2, 11.92, 0.085, 12.03, 0.05, 12.12]), 0, TAU, 18, g)
	var d = k.b("inlay")
	var mid: int = d.put(Vector3(0, 10.2, 0), Vector3.DOWN, _inlay(P, 5), Vector2.ZERO)
	for j in 17:
		var q := Vector2.from_angle(TAU * j / 16.0)
		d.put(Vector3(q.x * 0.46, 10.2, q.y * 0.46), Vector3.DOWN, _inlay(P, 5), q)
	for j in 16:
		d.tri(mid, mid + 1 + j, mid + 2 + j)
	k.lathe("gold", _v2([0.6, 10.15, 0.55, 10.08, 0.46, 10.08, 0.42, 10.21]), 0, TAU, 20, g, false, true)


# Golden wings round a halo with a star in it, seen from both sides; they sweep back a little. c the halo's middle, s the scale.
static func _wings(k, P: Dictionary, c: Vector3, s: float) -> void:
	var g := _c(P["gold"])
	var fe := _c(P["gold"], 9)
	_halo(k, P, c, s)
	for sx: float in [-1.0, 1.0]:
		var at := func(p: Vector2) -> Vector3: return c + Vector3(p.x * sx, p.y, -0.13 * p.x * p.x) * s
		var arm := [Vector2(0.24, -0.33), Vector2(0.36, -0.24), Vector2(0.5, -0.05), Vector2(0.68, 0.14), Vector2(0.88, 0.27), Vector2(1.04, 0.31), Vector2(1.14, 0.27)]
		var bar := []
		for p: Vector2 in arm:
			bar.append(at.call(p))
		k.rod("gold", bar, [0.0, 0.055 * s, 0.07 * s, 0.072 * s, 0.066 * s, 0.05 * s, 0.0], 6, g, Vector3.BACK)
		for row in 2:
			var many := 8 if row == 0 else 6
			for i in many:
				var f := float(i) / (many - 1)
				var u := (1.0 - 0.84 * f) * (arm.size() - 2)
				var j := int(u)
				var foot: Vector2 = (arm[j] as Vector2).lerp(arm[mini(j + 1, arm.size() - 1)], u - j)
				var a := deg_to_rad(lerpf(76.0, -40.0, pow(f, 0.95)) + (4.0 if row == 1 else 0.0))
				var ln: float = [0.7, 0.87, 0.93, 0.9, 0.81, 0.69, 0.55, 0.42][i] if row == 0 else 0.46 - 0.18 * f
				var dir: Vector3 = ((at.call(foot + Vector2.from_angle(a) * 0.1) as Vector3) - (at.call(foot) as Vector3)).normalized()
				var thin := Vector3.BACK.rotated(dir, deg_to_rad(9.0) * sx)
				k.blade("gold", at.call(foot) + Vector3(0, 0, (0.012 if i % 2 == 0 else -0.012) * s), dir, thin, ln * s, (0.088 if row == 0 else 0.08) * s, (0.022 if row == 0 else 0.055) * s, fe, 0.22 * sx, [], 5 if row == 0 else 4)


static func _halo(k, P: Dictionary, c: Vector3, s: float) -> void:
	var g := _c(P["gold"])
	var pts := []
	for i in 22:
		var a := TAU * i / 22.0
		pts.append(c + Vector3(cos(a), sin(a), 0) * 0.33 * s)
	k.rod("gold", pts, [0.042 * s], 6, g, Vector3.BACK, true)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), sin(a), 0)
		k.blade("gold", c + d * 0.012 * s, d, Vector3.BACK, (0.31 if i % 2 == 0 else 0.19) * s, 0.045 * s, 0.04 * s, g, 0.0, STAR, 3)


# The hellish finial: the halo between two ridged horns.
static func _horns(k, P: Dictionary, c: Vector3, s: float) -> void:
	_halo(k, P, c, s)
	for sx: float in [-1.0, 1.0]:
		var pts := []
		var rad := []
		var line := S.bezier(Vector2(0.2, -0.3), Vector2(1.35, -0.6), Vector2(1.72, 0.42), Vector2(0.86, 1.04), 23)
		for i in line.size():
			var p: Vector2 = line[i]
			var f := float(i) / (line.size() - 1)
			pts.append(c + Vector3(p.x * sx, p.y, -0.1 * p.x * p.x) * s)
			rad.append(0.0 if i == 0 or f == 1.0 else 0.215 * s * pow(1.0 - f, 0.7) * (1.0 if i % 2 == 0 or f > 0.78 else 0.87))
		k.rod("gold", pts, rad, 8, _c(P["gold"]), Vector3.BACK)


# The gilded rail between two piers, 0.95 m high: a winged halo in the middle, scrolls either side, all openwork.
static func _filigree(k, P: Dictionary) -> void:
	var g := _c(P["gold"])
	var a := 0.312
	k.lathe("gold", _v2([3.955, 1.25, 4.045, 1.25, 4.058, 1.277, 4.045, 1.3, 3.955, 1.3, 3.942, 1.277, 3.955, 1.25]), -a, a, 7, g)
	k.lathe("gold", _v2([3.97, 0.43, 4.03, 0.43, 4.03, 0.475, 3.97, 0.475, 3.97, 0.43]), -a, a, 6, g, true)
	var on := func(p: Vector2) -> Vector3: return Vector3(sin(p.x / RING) * RING, 0.865 + p.y, cos(p.x / RING) * RING)
	var rod := func(pts: Array, r: Array, closed := false) -> void:
		var q := []
		for p: Vector2 in pts:
			q.append(on.call(p))
		k.rod("gold", q, r, 3, g, Vector3.BACK, closed)
	var circle := []
	for i in 20:
		circle.append(Vector2.from_angle(TAU * i / 20.0) * 0.2)
	rod.call(circle, [0.024], true)
	for i in 6:   # a star in the halo
		var d := Vector2.from_angle(TAU * (i + 0.5) / 6.0)
		k.blade("gold", on.call(Vector2.ZERO), Vector3(d.x, d.y, 0), Vector3.BACK, 0.19, 0.03, 0.02, g, 0.0, STAR, 3)
	rod.call([Vector2(0, -0.4), Vector2(0, -0.19)], [0.018])
	rod.call([Vector2(0, 0.19), Vector2(0, 0.4)], [0.018])
	for sx: float in [-1.0, 1.0]:
		for e: Array in [[30.0, 0.34, 0.045], [8.0, 0.36, 0.05], [-15.0, 0.3, 0.045]]:
			var t := deg_to_rad(e[0])
			var foot := Vector2(cos(t) * sx, sin(t)) * 0.2
			var dir: Vector3 = ((on.call(foot * 1.2) as Vector3) - (on.call(foot) as Vector3)).normalized()
			k.blade("gold", on.call(foot), dir, Vector3.BACK, e[1], e[2], 0.02, _c(P["gold"], 9), 0.25 * sx, P["shape"], 4)
		for e: Array in [[0.7, 0.17, 0.185, 1.0], [0.62, -0.2, 0.165, -1.0]]:
			var up: float = e[3]
			var mid := Vector2(float(e[0]) * sx, e[1])
			var coil := S.scroll(mid, e[2], 0.035, 0.0 if sx > 0.0 else PI, 1.3 * up * sx, 20)
			var foot := Vector2(1.06 * sx, -0.39 * up)
			var stem := S.bezier(foot, foot + Vector2(0.0, 0.25 * up), coil[0] - Vector2(0.0, 0.16 * up), coil[0], 6)
			stem.pop_back()
			var r := []
			for i in stem.size() + coil.size():   # (thinner as it winds in, a bud at its end)
				var f := i / 24.0
				r.append(0.0 if i == 24 else lerpf(0.022, 0.015, f / 0.8) if f < 0.8 else lerpf(0.015, 0.032, (f - 0.8) * 5.0))
			rod.call(stem + coil, r)
		rod.call([Vector2(1.12 * sx, -0.4), Vector2(1.12 * sx, 0.4)], [0.018])


static func _rotunda_solids(k) -> void:
	k.solid_cyl(Vector3(0, 0.0875, 0), 4.995, 0.175)
	k.solid_cyl(Vector3(0, FLOOR * 0.5, 0), 4.595, FLOOR)
	for i in N:
		var b := Basis(Vector3.UP, HALF + TAU * i / N)
		k.solid_box(b * Vector3(0, 0.561, RING), Vector3(0.935, 0.424, 0.535), b)
		for s: float in [-1.0, 1.0]:
			k.solid_cyl(b * Vector3(0.26 * s, 2.09, RING), 0.142, 2.66)
		k.solid_box(b * Vector3(0, 3.505, RING), Vector3(0.98, 0.25, 0.53), b)
	_arch_solids(k, N, RING, 0.23, 3.62, 4.97, deg_to_rad(15.75))
	k.solid_ring(16, _v2([3.7, 4.95, 4.3, 4.95, 4.735, 5.75, 4.735, 5.95, 3.4, 5.95, 3.4, 5.6]), 2)
	k.solid_ring(16, _v2([3.38, 5.9, 3.74, 5.9, 3.74, 7.4, 3.38, 7.4]), 2)
	k.solid_ring(16, _v2([3.38, 7.37, 3.95, 7.37, 3.95, 7.55, 3.38, 7.55]), 2)
	var out := S.ellipse(DOME_R + 0.02, DOME_H + 0.02, DOME_Y, 0.72, 16)   # (between the relief and the bare panel)
	var inn := S.ellipse(3.34, 2.85, 7.36, 0.5, 4)
	k.solid_ring(16, [inn[0], Vector2(3.73, 7.54), Vector2(3.7, 7.65), Vector2(3.58, 7.7), inn[1]] + Array(out.slice(1, 6)), 2)
	for i in [1, 2]:
		k.solid_ring(16, [inn[i], inn[i + 1]] + Array(out.slice(i * 5, i * 5 + 6)), 2)
	for i in N:
		var a := HALF + TAU * i / N
		k.solid_cyl(Vector3(sin(a) * BUD_R, 6.23, cos(a) * BUD_R), 0.1, 0.62)
	k.solid_cyl(Vector3(0, 10.86, 0), 0.7, 1.32)
	k.solid_cyl(Vector3(0, 10.71, 0), 0.82, 0.18)
	k.solid_turned(16, _v2([0.7, 11.45, 0.735, 11.545, 0.6, 11.64, 0.44, 11.8, 0.2, 11.92, 0.085, 12.03]))
	k.solid_box(Vector3(0, 12.6, -0.05), Vector3(2.7, 1.3, 0.2))


# The wall over the arches: four wedges a bay, which leave the opening open.
static func _arch_solids(k, n: int, ring: float, t: float, ys: float, top: float, edge: float) -> void:
	var ar := ring * sin(edge)
	for i in n:
		var mid := TAU * i / n
		for s: float in [-1.0, 1.0]:
			var c := [Vector2(PI / n, ys), Vector2(edge, ys), Vector2(asin(ar * cos(PI * 0.25) / ring), ys + ar * sin(PI * 0.25)), Vector2(0.0, ys + ar)]
			for e: Array in [[c[0], c[1], c[2], Vector2(c[2].x, top), Vector2(PI / n, top)], [c[2], c[3], Vector2(0.0, top), Vector2(c[2].x, top)]]:
				var pts := PackedVector3Array()
				for q: Vector2 in e:
					for r: float in [ring - t, ring + t]:
						pts.append(Vector3(sin(mid + q.x * s) * r, q.y, cos(mid + q.x * s) * r))
				k.hull(pts)


# ---------------------------------------------------------------- the cupola

const C_N := 6
const C_HALF := PI / 6.0
const C_RING := 1.72
const C_FLOOR := 0.18

static func _cupola(k, P: Dictionary) -> void:
	var st := _stone(P)
	var g := _c(P["gold"])
	_steps(k, P, [[2.2, 0.0, C_FLOOR]], 48, 2.2)
	var bay := S.Kit.new()
	var pier := S.Kit.new()
	var c := Vector3(0, 0, C_RING)
	pier.cbox("inlay", c + Vector3(0, 0.26, 0), Vector3(0.36, 0.17, 0.36), 0.014, st, Basis(), "b")
	_column(pier, P, c, 0.343, 2.93, 0.108, 0.09, 0.165)
	pier.cbox("gold", c + Vector3(0, 2.945, 0), Vector3(0.345, 0.044, 0.33), 0.01, g)
	pier.cbox("inlay", c + Vector3(0, 2.995, 0), Vector3(0.38, 0.066, 0.35), 0.014, st)
	bay.stamp(pier, Transform3D(Basis(Vector3.UP, C_HALF), Vector3.ZERO))
	_arch(bay, P, {"half": C_HALF, "ring": C_RING, "t": 0.12, "ys": 3.02, "top": 4.0, "edge": deg_to_rad(25.0), "segs": 14, "band": 0.62, "s": 0.52, "cy": 0.66, "strip": 0.07, "reps": 8.0})
	# the ring the arches carry
	bay.lathe("inlay", _v2([1.835, 3.98, 1.87, 3.98, 1.87, 4.08]), -C_HALF, C_HALF, 7, st, true)
	bay.lathe("gold", _v2([1.866, 4.075, 1.9, 4.088, 1.9, 4.104, 1.858, 4.12]), -C_HALF, C_HALF, 7, g)
	bay.lathe("gold", _v2([1.86, 4.115, 1.86, 4.315]), -C_HALF, C_HALF, 7, _c(P["gold"], 7), false, false, Vector3.ZERO, 0.0, 5.0)
	bay.lathe("inlay", _v2([1.855, 4.31, 1.91, 4.33, 1.93, 4.37, 2.06, 4.375, 2.06, 4.44]), -C_HALF, C_HALF, 7, st, true)
	bay.lathe("gold", _v2([2.056, 4.435, 2.085, 4.465, 2.1, 4.5, 2.08, 4.52]), -C_HALF, C_HALF, 7, _c(P["gold"], 4), false, false, Vector3.ZERO, 0.0, 20.0)
	bay.lathe("inlay", _v2([2.08, 4.52, 1.66, 4.52]), -C_HALF, C_HALF, 7, _stone(P, 0.0))
	bay.lathe("inlay", _v2([1.68, 4.515, 1.68, 4.68]), -C_HALF, C_HALF, 7, st)
	bay.lathe("inlay", _v2([1.605, 3.98, 1.57, 3.98, 1.57, 4.05]), -C_HALF, C_HALF, 7, _stone(P, 1.0, true), true, true)
	bay.lathe("gold", _v2([1.575, 4.045, 1.575, 4.225]), -C_HALF, C_HALF, 7, _c(P["gold"], 7), false, true, Vector3.ZERO, 0.0, 5.0)
	bay.lathe("gold", _v2([1.58, 4.22, 1.53, 4.24, 1.51, 4.27, 1.47, 4.29, 1.52, 4.3]), -C_HALF, C_HALF, 7, g, false, true)
	# a golden bud over every column
	var at := Vector3(sin(C_HALF), 0, cos(C_HALF)) * 1.97
	bay.lathe("gold", _v2([0.05, 4.516, 0.045, 4.55, 0.025, 4.565, 0.062, 4.62, 0.055, 4.68, 0.022, 4.75, 0.0, 4.84]), 0, TAU, 8, g, false, false, at)
	# the bell: three rows of long feathers, each tip hanging between two of the row below (they taper, so none cuts another)
	var bell := PackedVector2Array()
	var prof := _v2([1.79, 4.655, 1.7, 4.76, 1.56, 4.92, 1.49, 5.12, 1.475, 5.35, 1.44, 5.6, 1.33, 5.87, 1.12, 6.14, 0.83, 6.38, 0.53, 6.58, 0.3, 6.78, 0.17, 7.0, 0.12, 7.22])
	for i in (prof.size() - 1) * 3 + 1:
		var j := mini(i / 3, prof.size() - 2)
		var f := i / 3.0 - j
		bell.append((prof[j] as Vector2).cubic_interpolate(prof[j + 1], prof[maxi(j - 1, 0)], prof[mini(j + 2, prof.size() - 1)], f))
	var hang = S.Surf.new(bell, TAU / 24.0)
	_skin(bay, "gold", hang, 3, -2.0, 2.0, 7, _c(P["deep"], 8))
	bay.lathe("gold", _v2([1.6, 4.668, 1.79, 4.655]), -C_HALF, C_HALF, 7, _c(P["deep"]))   # (the lip from below)
	var on: Callable = hang.at
	for e: Array in [[3.55, 0.0, 3.4], [6.6, 1.0, 3.8], [10.4, 0.0, 4.4]]:   # [where a row's feathers start, offset, length]
		for x: float in ([-1.0, 1.0] if e[1] == 0.0 else [0.0, 2.0]):
			bay.plume("gold", on, Vector2(x, e[0]), -PI * 0.5, e[2], 0.97, 0.26, _c(P["gold"], 9), 0.0, 8, [0.6, 0.88, 1.0, 0.97, 0.84, 0.62, 0.4, 0.0] if not P["hell"] else [0.8, 1.0, 0.8, 0.42, 0.0], 0.05, 1.5)
	# the vault inside
	var vault = S.Surf.new(S.ellipse(1.5, 1.15, 4.275, 0.2, 31), TAU / 16.0, true)
	_skin(bay, "inlay", vault, 5, -4.0 / 3.0, 4.0 / 3.0, 7, _inlay(P, 8))
	for i in C_N:
		k.stamp(bay, Transform3D(Basis(Vector3.UP, TAU * i / C_N), Vector3.ZERO))
	var d = k.b("inlay")
	var mid: int = d.put(Vector3(0, 5.4, 0), Vector3.DOWN, _inlay(P, 5), Vector2.ZERO)
	for j in 13:
		var q := Vector2.from_angle(TAU * j / 12.0)
		d.put(Vector3(q.x * 0.22, 5.4, q.y * 0.22), Vector3.DOWN, _inlay(P, 5), q)
	for j in 12:
		d.tri(mid, mid + 1 + j, mid + 2 + j)
	k.lathe("gold", _v2([0.27, 5.41, 0.24, 5.365, 0.2, 5.365, 0.18, 5.41]), 0, TAU, 12, g, false, true)
	# collar, ball, wings
	k.lathe("gold", _v2([0.115, 7.19, 0.19, 7.23, 0.115, 7.28, 0.07, 7.33, 0.15, 7.42, 0.17, 7.5, 0.13, 7.59, 0.05, 7.66, 0.035, 7.76]), 0, TAU, 14, g)
	if P["hell"]:
		_horns(k, P, Vector3(0, 7.96, 0), 0.6)
	else:
		_wings(k, P, Vector3(0, 7.96, 0), 0.6)
	# solids
	k.solid_cyl(Vector3(0, C_FLOOR * 0.5, 0), 2.195, C_FLOOR)
	for i in C_N:
		var b := Basis(Vector3.UP, C_HALF + TAU * i / C_N)
		k.solid_box(b * Vector3(0, 0.262, C_RING), Vector3(0.355, 0.165, 0.355), b)
		k.solid_cyl(b * Vector3(0, 1.65, C_RING), 0.106, 2.62)
		k.solid_box(b * Vector3(0, 2.97, C_RING), Vector3(0.36, 0.1, 0.34), b)
		k.solid_cyl(b * Vector3(0, 4.66, 1.97), 0.055, 0.3)
	_arch_solids(k, C_N, C_RING, 0.12, 3.02, 4.0, deg_to_rad(25.0))
	k.solid_ring(12, _v2([1.5, 3.98, 1.88, 3.98, 2.09, 4.36, 2.09, 4.52, 1.5, 4.52]), 2)
	for e: Array in [[1.68, 4.5, 1.68, 4.66], [1.79, 4.655, 1.715, 4.77], [1.715, 4.77, 1.58, 4.93], [1.58, 4.93, 1.515, 5.13], [1.515, 5.13, 1.5, 5.36, 1.465, 5.61, 1.355, 5.89, 1.145, 6.165, 0.85, 6.41, 0.55, 6.605],
			[0.55, 6.605, 0.31, 6.79], [0.31, 6.79, 0.175, 7.0]]:   # (the bell is solid, halfway up its feathers)
		k.solid_turned(24, _v2(e))
	k.solid_cyl(Vector3(0, 7.38, 0), 0.16, 0.8)
	k.solid_box(Vector3(0, 8.05, -0.03), Vector3(1.6, 0.8, 0.12))
