# Doors that open and shut (Ted, Dec 6 note 9: "Doors that open/close for some structure sets, esp. Dungeon & castle
# walls"; the closest was "Wall doorway scaffold", whose door is part of the stone). Each is a dungeon wall built the
# way refined_masonry.gd builds its doorway (same size, plinth, coping and dressed stones, so it lines up in a row of
# them), with a door hung on hinges in it: a Door node (door_leaf.gd) swings the leaves, and each leaf is its own
# StaticBody3D with a box, so what you bump into is where the leaf is. E works them (player.gd); online the host says
# open or shut (net_game.gd).
#
#   dungeon/wall_door            an oak door, ledged and braced, in the round-headed doorway
#   dungeon/wall_door_scaffold   the same, with the timber scaffold against both faces
#   dungeon/wall_door_double     a castle gate: a wider arch, two studded leaves meeting in the middle
#   dungeon/wall_cell_door       a square doorway with a barred iron cell door
#
# Every leaf hangs on the wall's front face (+z) and opens outward a quarter turn; a fixed oak stop lines the
# opening behind it, so a shut door shows no daylight round its edge. Leaves are built in hinge space: the hinge
# line is x = 0, z = 0 (the wall's face), the leaf runs along x (toward the latch) and its thickness is behind, -z.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")
const DK = preload("res://scripts/door_kit.gd")   # (its keyhole plate: Ted, Dec 9, D1 + D6)

const BUILDERS := {
	"dungeon/wall_door": "_build", "dungeon/wall_door_scaffold": "_build",
	"dungeon/wall_door_double": "_build", "dungeon/wall_cell_door": "_build",
}
# For the catalog (assets/kaykit/catalog.json): every one is a 3 m dungeon wall.
const SIZES := {
	"dungeon/wall_door": Vector3(3.0, 3.0, 0.75), "dungeon/wall_door_scaffold": Vector3(3.0, 3.0, 0.75),
	"dungeon/wall_door_double": Vector3(3.0, 3.0, 0.75), "dungeon/wall_cell_door": Vector3(3.0, 3.0, 0.75),
}
const LABELS := {
	"dungeon/wall_door": "Wall with door (opens: E)", "dungeon/wall_door_scaffold": "Wall with door, scaffold (opens: E)",
	"dungeon/wall_door_double": "Wall with castle gate (opens: E)", "dungeon/wall_cell_door": "Wall with cell door (opens: E)",
}

const FACE := 0.18     # the wall's waist face (refined_masonry HALF): the hinge line
const GAP := 0.012     # round a leaf, inside the dressed stones
const STOP_W := 0.06   # how far the stop stands in from the stones
const STOP_Z := Vector2(0.03, 0.1)
# A hinge's knuckle (the strap's eye round the pintle's pin): on the pin, the axis the leaf turns on, which stands
# GAP inside the dressed stones. A fatter eye went into the stone it would have to turn against (Ted, Dec 7, note 2).
const KNUCKLE := 0.0115

# Each door: [opening width, head height, round-headed, kind, leaves], a leaf [hinge side (-1 left, +1 right), style]
const SPEC := {
	"wall_door": [1.5, 2.1, true, "wood", [[-1, "oak"]]],
	"wall_door_double": [2.3, 2.25, true, "wood", [[-1, "gate"], [1, "gate"]]],
	"wall_cell_door": [1.2, 2.1, false, "iron", [[-1, "bars"]]],
}

static var _masonry: GDScript


static func _m() -> GDScript:
	if _masonry == null:
		_masonry = load("res://scripts/refined_masonry.gd")
	return _masonry


static func _spec(id: String) -> Array:
	return SPEC[id.get_slice("/", 1).replace("_scaffold", "")]


static func _build(root: Node3D, id: String) -> void:
	var M := _m()
	var sp := _spec(id)
	var made: Array = RM._cached("door:" + id, func() -> Array:
		var k := {}
		_wall(k, sp)
		if id.ends_with("_scaffold"):
			M._scaffold(k)
		return _meshes(k))
	for e: Array in made:
		var mi := RM._put(root, e[1], M._mat(e[0]))
		mi.name = "m_" + str(e[0])
	var door := DoorLeaf.new()
	door.name = "Door"
	door.kind = sp[3]
	root.add_child(door)
	var rd: float = float(sp[0]) * 0.5 - 0.01
	var leaves: Array = sp[4]
	for i in leaves.size():
		var side: int = leaves[i][0]
		var style: String = leaves[i][1]
		var dir := -float(side)   # (which way the leaf runs from its hinge)
		var hx := side * (rd - GAP)
		var w := (2.0 * (rd - GAP)) if leaves.size() == 1 else (rd - GAP - 0.003)
		var body := StaticBody3D.new()
		body.name = "Leaf%d" % i
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector3(hx, 0, FACE)
		door.add_child(body)
		var parts: Array = RM._cached("door:%s:%d" % [id, i], func() -> Array:
			var k := {}
			_leaf(k, style, hx, dir, w, sp)
			return _meshes(k))
		for e: Array in parts:
			var mi := RM._put(body, e[1], M._mat(e[0]), false)
			mi.name = "leaf_" + str(e[0])
		var thick := 0.115 if style != "bars" else 0.1
		var c := Vector3(dir * w * 0.5, 1.05, -thick * 0.5)
		var h := Vector3(w * 0.5, 1.04, thick * 0.5)
		var cs := CollisionShape3D.new()
		cs.name = "Box"
		cs.shape = RM._cached("door:shape:%s:%d" % [id, i], func() -> Array:
			var b := BoxShape3D.new()
			b.size = h * 2.0
			return [b])[0]
		cs.position = c
		body.add_child(cs)
		door.leaves.append([body, -dir * PI * 0.5, c, h])


static func _meshes(k: Dictionary) -> Array:
	var out := []
	for m: String in k:
		if k[m] is SurfaceTool:
			var mesh := CP._end(k[m], true)
			if mesh.get_surface_count() > 0:
				out.append([m, mesh])
	return out


# ---------------------------------------------------------------- the wall, the stop, the pintles

static func _wall(k: Dictionary, sp: Array) -> void:
	var M := _m()
	var w: float = sp[0]
	var y1: float = sp[1]
	var arch: bool = sp[2]
	var st: SurfaceTool = M._s(k, "stone")
	var r := Vector3.RIGHT
	var hw := w * 0.5
	M._run(st, -r, hw, 1.5, true)
	M._run(st, r, hw, 1.5, true)
	M._run(st, r, -hw, hw, true, false)
	M._pierced(st, -1.5, 1.5, M._outline(w + 0.03, 0.0, y1 + 0.015, arch))
	M._dressed(st, w, 0.0, y1, arch, false)
	_stop(M._s(k, "wood"), w, y1, arch, STOP_Z.y + (0.019 if sp[3] == "iron" else 0.0))
	# the pintles: an iron plate let into the jamb under each knuckle, and the pin the leaf turns on
	var iron: SurfaceTool = M._s(k, "iron")
	var rd := w * 0.5 - 0.01
	for leaf: Array in sp[4]:
		var side: int = leaf[0]
		var hx := side * (rd - GAP)
		for y: float in _hinge_heights(str(leaf[1]), y1):
			rod(iron, Vector3(hx, y - 0.085, FACE), Vector3(hx, y + 0.08, FACE), 0.009, M.IRON.lightened(0.08))
			P.sb(iron, Vector3(hx + side * 0.03, y - 0.072, FACE + 0.006), Vector3(0.075, 0.018, 0.05), 0.0, M.IRON, Basis(), 1)


# The oak stop round the opening, just inside the dressed stones, behind where the leaf shuts.
# z1: its face, where the shut leaf's back lies (a cell door's bars stand further forward than an oak leaf's planks).
static func _stop(st: SurfaceTool, w: float, y1: float, arch: bool, z1: float) -> void:
	var path := _edge(w, y1, arch, STOP_W)
	var col := Color(_m().OAK.darkened(0.25))
	var z0 := STOP_Z.x
	for f: float in [z0, z1]:
		P.grp(st)
		for i in path.size() - 1:
			var a: Array = path[i]
			var b: Array = path[i + 1]
			CP._quad(st, _v(a[0], f), _v(b[0], f), _v(b[1], f), _v(a[1], f), col, Vector3(0, 0, 1 if f > z0 else -1))
	var last := Vector2.ZERO
	for i in path.size() - 1:
		var a: Vector2 = path[i][1]
		var b: Vector2 = path[i + 1][1]
		var e := (b - a).normalized()
		if last == Vector2.ZERO or e.dot(last) < 0.85:
			P.grp(st)
		last = e
		var inn := Vector2(-e.y, e.x)
		if inn.dot(Vector2(0, 1.0) - (a + b) * 0.5) < 0.0:
			inn = -inn
		CP._quad(st, _v(a, z0), _v(b, z0), _v(b, z1), _v(a, z1), col.darkened(0.05), Vector3(inn.x, inn.y, 0))
	for e: Array in [path[0], path[path.size() - 1]]:   # (its feet)
		P.grp(st)
		CP._quad(st, _v(e[0], z0), _v(e[1], z0), _v(e[1], z1), _v(e[0], z1), col, Vector3.DOWN)
	P.grp0(st)


static func _v(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


# The inner edge of the dressed stones round an opening (from the left foot, up, over and down to the right foot),
# with a point `inset` further in beside each: [[edge, inset point], ...].
static func _edge(w: float, y1: float, arch: bool, inset: float) -> Array:
	var rd := w * 0.5 - 0.01
	var out := []
	if not arch:
		var top := y1 - 0.01
		out.append([Vector2(-rd, 0), Vector2(-rd + inset, 0)])
		out.append([Vector2(-rd, top), Vector2(-rd + inset, top - inset)])
		out.append([Vector2(rd, top), Vector2(rd - inset, top - inset)])
		out.append([Vector2(rd, 0), Vector2(rd - inset, 0)])
		return out
	var rise := minf(w * 0.5, 0.5)
	var ri := rise - 0.01
	var spring := y1 - rise
	out.append([Vector2(-rd, 0), Vector2(-rd + inset, 0)])
	var n := 24
	for i in n + 1:
		var a := PI - PI * i / n
		out.append([Vector2(cos(a) * rd, spring + sin(a) * ri), Vector2(cos(a) * (rd - inset), spring + sin(a) * (ri - inset))])
	out.append([Vector2(rd, 0), Vector2(rd - inset, 0)])
	return out


# How high the inside of the opening is at x (the dressed stones' edge).
static func _head(w: float, y1: float, arch: bool, x: float) -> float:
	var rd := w * 0.5 - 0.01
	if not arch:
		return y1 - 0.01
	var rise := minf(w * 0.5, 0.5)
	return y1 - rise + (rise - 0.01) * sqrt(maxf(1.0 - pow(x / rd, 2.0), 0.0))


static func _hinge_heights(style: String, y1: float) -> Array:
	match style:
		"gate": return [0.36, 1.05, 1.62]
		"bars": return [0.3, 1.78]
	return [0.32, 1.42]


# A round rod from a to b with both ends capped (P.tube leaves its ends open).
static func rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 0) -> void:
	if n <= 0:
		n = maxi(6, P.sides(r))
	var t := (b - a).normalized()
	var s := Vector3.RIGHT - t * Vector3.RIGHT.dot(t)
	if s.length() < 0.01:
		s = t.cross(Vector3.FORWARD)
	s = s.normalized()
	var u := t.cross(s)
	P.grp(st)
	for j in n:
		var d0 := s * cos(TAU * j / n) + u * sin(TAU * j / n)
		var d1 := s * cos(TAU * (j + 1) / n) + u * sin(TAU * (j + 1) / n)
		CP._quad(st, a + d0 * r, b + d0 * r, b + d1 * r, a + d1 * r, col, d0 + d1)
	for e: Array in [[a, -t], [b, t]]:
		P.grp(st)
		for j in n:
			var d0 := s * cos(TAU * j / n) + u * sin(TAU * j / n)
			var d1 := s * cos(TAU * (j + 1) / n) + u * sin(TAU * (j + 1) / n)
			CP._tri(st, e[0], (e[0] as Vector3) + d0 * r, (e[0] as Vector3) + d1 * r, col.darkened(0.12), e[1])
	P.grp0(st)


# ---------------------------------------------------------------- the leaves

# A leaf whose hinge stands at x = hx in the wall (pivot here is x = 0), running `dir` (+1 / -1) for w.
static func _leaf(k: Dictionary, style: String, hx: float, dir: float, w: float, sp: Array) -> void:
	match style:
		"oak": _oak(k, hx, dir, w, sp, false)
		"gate": _oak(k, hx, dir, w, sp, true)
		"bars": _bars(k, hx, dir, w, sp)


# How high this leaf is at u along it (a hair under the opening's head).
static func _top(sp: Array, hx: float, dir: float, u: float) -> float:
	return _head(sp[0], sp[1], sp[2], hx + dir * u) - GAP


# A plank leaf, ledged and braced on its inside face, strap hinges outside (a gate leaf: heavier, studded, three
# straps). Planks z -0.08..-0.02, ledges and brace behind them, ironwork on the front.
static func _oak(k: Dictionary, hx: float, dir: float, w: float, sp: Array, gate: bool) -> void:
	var M := _m()
	var wood: SurfaceTool = M._s(k, "wood")
	var iron: SurfaceTool = M._s(k, "iron")
	var oak: Color = M.OAK
	var ir: Color = M.IRON
	var at := func(u: float, y: float, z: float) -> Vector3: return Vector3(dir * u, y, z)
	var y0 := GAP
	# planks, each its own tone, a hairline apart (a dark backing shows through the joints)
	var n := maxi(3, roundi(w / (0.17 if gate else 0.2)))
	for i in n:
		var ua := w * i / n + 0.002
		var ub := w * (i + 1) / n - 0.002
		var pts := PackedVector2Array()
		pts.append(Vector2(dir * ua, y0))
		pts.append(Vector2(dir * ub, y0))
		for s in 5:
			var u := lerpf(ub, ua, s / 4.0)
			pts.append(Vector2(dir * u, _top(sp, hx, dir, u)))
		var tone := oak.darkened(0.05 * ((i * 3) % 4)).lightened(0.04 * ((i * 5) % 3))
		M._slab(wood, pts, -0.08, -0.02, 0.006, tone)
	var back := PackedVector2Array([Vector2(0, y0 + 0.01), Vector2(dir * w, y0 + 0.01)])
	for s in 9:
		var u := lerpf(w, 0.0, s / 8.0)
		back.append(Vector2(dir * u, _top(sp, hx, dir, u) - 0.01))
	M._slab(wood, back, -0.07, -0.03, 0.0, oak.darkened(0.6))
	var hs: Array = _hinge_heights("gate" if gate else "oak", sp[1])
	# behind: ledges level with the straps, a brace climbing from the hinge side's foot to the latch side
	var l0 := 0.09
	var l1 := w - 0.09
	for y: float in hs:
		P.sb(wood, at.call((l0 + l1) * 0.5, y, -0.0985), Vector3(l1 - l0, 0.15, 0.037), 0.0, oak.lightened(0.03), Basis(), 1)
	for j in hs.size() - 1:
		var ya: float = hs[j] + 0.085
		var yb: float = hs[j + 1] - 0.085
		var bp := PackedVector2Array([Vector2(dir * (l0 + 0.02), ya), Vector2(dir * (l0 + 0.2), ya), Vector2(dir * (l1 - 0.02), yb), Vector2(dir * (l1 - 0.2), yb)])
		M._slab(wood, bp, -0.115, -0.08, 0.005, oak.darkened(0.07))
	# in front: strap hinges from the knuckle out over the leaf, ending in a spearhead, nailed through
	var reach := w * (0.62 if gate else 0.72)
	for y: float in hs:
		rod(iron, Vector3(0, y - 0.065, 0), Vector3(0, y + 0.065, 0), KNUCKLE, ir.lightened(0.05))
		P.hbox(iron, at.call(reach * 0.5, y, -0.0135), Vector3(reach, 0.06, 0.014), ir)
		P.hbox(iron, at.call(reach + 0.035, y, -0.0135), Vector3(0.07, 0.07, 0.014), ir, Basis(Vector3.BACK, PI * 0.25))
		for s in int(reach / 0.16):
			P.sb(iron, at.call(0.09 + s * 0.16, y, -0.0055), Vector3(0.022, 0.022, 0.012), 0.0, ir.lightened(0.12), Basis(Vector3.BACK, PI * 0.25), 1)
	if gate:
		# studs in rows between the straps, one on each plank
		for j in hs.size() - 1:
			var ys: float = (float(hs[j]) + float(hs[j + 1])) * 0.5
			for i in n:
				var u := w * (i + 0.5) / n
				if u > 0.06 and u < w - 0.05:
					P.sb(iron, at.call(u, ys, -0.012), Vector3(0.04, 0.04, 0.02), 0.0, ir.lightened(0.08), Basis(Vector3.BACK, PI * 0.25), 1)
	# a ring to pull on each face, on its rose, by the latch edge
	var hu := w - (0.1 if gate else 0.16)
	var hy := 1.3 if gate else 1.02
	for f: float in [1.0, -1.0]:
		var zf := -0.02 if f > 0.0 else -0.08
		var zo := zf + f * 0.012
		P.sb(iron, at.call(hu, hy, zf + f * 0.006), Vector3(0.09, 0.09, 0.012), 0.012, ir, Basis(), 2)
		P.sb(iron, at.call(hu, hy + 0.0, zo + f * 0.004), Vector3(0.03, 0.03, 0.02), 0.008, ir.lightened(0.1), Basis(), 2)
		P.tube(iron, P.arc(at.call(hu, hy - 0.062, zo + f * 0.006), Vector3.RIGHT, Vector3.UP, 0.058, 0.0, TAU, 20), 0.0085, ir.lightened(0.14), 8)
	# and a keyhole plate under it, outside: a real keyhole through it (a round over a flared slot), not a slit
	DK._keyplate(iron, at.call(hu, hy - 0.19, -0.02), Vector3(dir, 0, 0), Vector3.UP, Vector3.BACK, 0.025, -0.055, 0.035, 0.012, ir)


# An iron cell door: a flat-bar frame and rails, round bars through them, a lock box on the inside face, hinge
# plates out to the knuckles. Centred on z = -0.05.
static func _bars(k: Dictionary, hx: float, dir: float, w: float, sp: Array) -> void:
	var M := _m()
	var iron: SurfaceTool = M._s(k, "iron")
	var ir: Color = M.IRON
	var at := func(u: float, y: float, z: float) -> Vector3: return Vector3(dir * u, y, z)
	var y0 := GAP + 0.01
	var y1 := _top(sp, hx, dir, w * 0.5)
	var zc := -0.05
	var fb := 0.05   # flat bar, across
	var ft := 0.022  # and thick
	var h := y1 - y0
	P.sb(iron, at.call(fb * 0.5, y0 + h * 0.5, zc), Vector3(fb, h, ft), 0.0, ir, Basis(), 1)
	P.sb(iron, at.call(w - fb * 0.5, y0 + h * 0.5, zc), Vector3(fb, h, ft), 0.0, ir, Basis(), 1)
	var rails := [y0 + fb * 0.5 + 0.001, 0.55, 1.08, 1.6, y1 - fb * 0.5 - 0.001]   # (1 mm in: level with the uprights' ends they flickered)
	for y: float in rails:
		P.sb(iron, at.call(w * 0.5, y, zc), Vector3(w - 2.0 * fb + 0.004, fb, ft * 0.9), 0.0, ir.lightened(0.03), Basis(), 1)
	var nb := 7
	for i in nb:
		var u := fb + (w - 2.0 * fb) * (i + 1.0) / (nb + 1.0)
		rod(iron, at.call(u, y0 + fb * 0.8, zc), at.call(u, y1 - fb * 0.8, zc), 0.0145, ir.lightened(0.07), 10)
		for y: float in rails.slice(1, rails.size() - 1):   # (rivet heads where they pass through the rails)
			for f: float in [1.0, -1.0]:
				P.sb(iron, at.call(u, y, zc + f * 0.013), Vector3(0.026, 0.026, 0.01), 0.0, ir.lightened(0.12), Basis(), 1)
	for y: float in _hinge_heights("bars", sp[1]):
		rod(iron, Vector3(0, y - 0.065, 0), Vector3(0, y + 0.065, 0), KNUCKLE, ir.lightened(0.05))
		P.hbox(iron, at.call(0.05, y, -0.025), Vector3(0.1, 0.09, 0.016), ir, Basis(Vector3.UP, dir * 0.45))
	# the lock: a box on the inside face, a keyhole plate on the front, a ring to pull
	var lu := w - 0.14   # (its box clear of the stop the leaf shuts against)
	P.sb(iron, at.call(lu, 1.08, zc - 0.045), Vector3(0.17, 0.22, 0.06), 0.01, ir.darkened(0.15), Basis(), 2)
	DK._keyplate(iron, at.call(lu, 1.07, zc + 0.011), Vector3(dir, 0, 0), Vector3.UP, Vector3.BACK, 0.05, -0.06, 0.08, 0.01, ir)
	P.tube(iron, P.arc(at.call(lu - 0.11, 0.98, zc + 0.03), Vector3.RIGHT, Vector3.UP, 0.05, 0.0, TAU, 18), 0.008, ir.lightened(0.14), 8)
	P.sb(iron, at.call(lu - 0.11, 1.043, zc + 0.019), Vector3(0.03, 0.06, 0.022), 0.006, ir.lightened(0.1), Basis(), 2)   # (its staple up on the rail: it hung in the air)
