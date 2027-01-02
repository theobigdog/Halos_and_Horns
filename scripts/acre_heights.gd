# The height on Restless Acre (Ted, Dec 31: "a little verticality"): a bell tower with a stair in it, a rope-bridge from it to a deck on the
# Crooked Crypt's roof, a coffin chute down from there, a catacomb under the great oak. "building" kinds, structures you can't be. Shapes:
# acre_heights_shapes.gd; materials: undercroft_shaders.gd (the dungeon walls' stone), and the crypt's slates.
#
# Origin the bottom middle, front +z. What is solid is laid out here, by hand.
extends RefCounted

const Shapes = preload("res://scripts/acre_heights_shapes.gd")
const Mats = preload("res://scripts/undercroft_shaders.gd")
const Solid = preload("res://scripts/undercroft_pieces.gd")

const KINDS := {
	"acre_bell_tower": "Old bell tower (climb the stair)",
}
const SIZES := {
	"acre_bell_tower": Vector3(5.12, 14.7, 5.12),
}

static var _built := {}    # kind#look -> [[name, mesh, material], ...]
static var _solids := {}   # kind -> [[shape, where, which body], ...]


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(_kind: String) -> Array:
	return []


static func cats(_kind: String) -> Array:
	return ["Graveyard", "Buildings"]


static func make(kind: String, _look := 0) -> Node3D:
	if not _built.has(kind):
		_built[kind] = Shapes.build(kind, 0)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	for e: Array in _built[kind]:
		var mi := MeshInstance3D.new()
		mi.name = e[0]
		mi.mesh = e[1]
		mi.set_meta("no_collide", true)
		if e[2] == "slate":
			mi.material_override = load("res://scripts/refined_village_a.gd")._mat("slate")
		else:
			Mats.dress(mi, e[2])
		root.add_child(mi)
	if not _solids.has(kind):
		_solids[kind] = solids(kind)
	# (a second body for what nobody steps up onto by themselves: player.gd _try_step_up)
	for which in 2:
		var mine: Array = _solids[kind].filter(func(s: Array) -> bool: return (1 if s.size() > 2 else 0) == which)
		if mine.is_empty():
			continue
		var body := StaticBody3D.new()
		body.name = ["Body", "Rails"][which]
		body.collision_layer = 1
		if which == 1:
			body.set_meta("no_step", true)
		for s: Array in mine:
			var cs := CollisionShape3D.new()
			cs.shape = s[0]
			cs.position = s[1]
			body.add_child(cs)
		root.add_child(body)
	return root


# ---------------------------------------------------------------- what is solid

static func solids(kind: String) -> Array:
	match kind:
		"acre_bell_tower": return _tower()
	return []


# A box given in a frame of its own.
static func _in(xf: Transform3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var pts := []
	for c: Vector3 in Shapes.U.corners(x0, x1, y0, y1, z0, z1):
		pts.append(xf * c)
	return Solid._hull(pts)


# A timber, as acre_heights_shapes.gd draws it; one of the rails nobody steps up onto.
static func _rail(a: Vector3, c: Vector3, wide: float, thick: float) -> Array:
	var way := (c - a).normalized()
	var side := Vector3.UP.cross(way)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var out := _in(Transform3D(Basis(side, way.cross(side), way), (a + c) * 0.5), -wide * 0.5, wide * 0.5, -thick * 0.5, thick * 0.5, -a.distance_to(c) * 0.5, a.distance_to(c) * 0.5)
	out.append("rail")
	return out


static func _tower() -> Array:
	const S := Shapes
	var out := []
	for side in 4:
		var xf := S.t_side(side)
		var foot := S.T_FLOOR if side == 2 else S.T_SILL
		if side == 0:   # (the door)
			var x: float = S.T_DOOR["x"]
			var r: float = S.T_DOOR["r"]
			var sp: float = S.T_DOOR["spring"]
			out.append(_in(xf, -S.T_OUT, x - r, 0.0, sp, S.T_IN, S.T_OUT))
			out.append(_in(xf, x + r, S.T_OUT, 0.0, sp, S.T_IN, S.T_OUT))
			out.append(_in(xf, x + r, S.T_OUT, sp, 2.6, S.T_IN, S.T_OUT))
			out.append(_in(xf, -S.T_OUT, x - r, sp, 2.6, S.T_IN, S.T_OUT))
			out.append_array(_head(xf, x, r, sp, 2.6, 6))
			out.append(_in(xf, -S.T_OUT, S.T_OUT, 2.6, foot, S.T_IN, S.T_OUT))
		else:
			out.append(_in(xf, -S.T_OUT, S.T_OUT, 0.0, foot, S.T_IN, S.T_OUT))
		for s: float in [-1.0, 1.0]:
			out.append(_in(xf, minf(s * S.T_ARCH, s * S.T_OUT), maxf(s * S.T_ARCH, s * S.T_OUT), foot, S.T_SPRING, S.T_IN, S.T_OUT))
			out.append(_in(xf, minf(s * S.T_ARCH, s * S.T_OUT), maxf(s * S.T_ARCH, s * S.T_OUT), S.T_SPRING, S.T_TOP, S.T_IN, S.T_OUT))
		out.append_array(_head(xf, 0.0, S.T_ARCH, S.T_SPRING, S.T_TOP, 8))
		# the foot's slope
		for e: Array in ([[-S.T_OUT - 0.16, S.T_DOOR["x"] - 0.8], [S.T_DOOR["x"] + 0.8, S.T_OUT + 0.16]] if side == 0 else [[-S.T_OUT - 0.16, S.T_OUT + 0.16]]):
			var pts := []
			for x: float in e:
				for q: Array in [[0.0, S.T_OUT], [0.0, S.T_OUT + 0.16], [0.34, S.T_OUT + 0.16], [0.6, S.T_OUT]]:
					pts.append(xf * Vector3(clampf(x, -S.T_OUT - 0.16, S.T_OUT + 0.16) if q[1] > S.T_OUT else clampf(x, -S.T_OUT, S.T_OUT), q[0], q[1]))
			out.append(Solid._hull(pts))
	# the floor, the doorstep, the door's leaf
	out.append(Solid._box(-2.0, 2.0, -0.2, 0.05, -2.0, 2.0))
	out.append(Solid._box(S.T_DOOR["x"] - 0.56, S.T_DOOR["x"] + 0.56, -0.2, 0.05, 1.99, 2.72))
	out.append(Solid._box(-0.72, 0.42, 0.05, 2.25, 2.4, 2.67))
	# the stair: a ramp over the front edges of the steps
	for f in 6:
		var y0 := S.T_FLIGHT * f
		var y1 := y0 + S.T_FLIGHT
		var u0 := 0.0 if f < 2 else y0 - S.T_THICK
		var u1 := 0.0 if f < 2 else y1 - S.T_THICK
		var pts := []
		for w: float in [S.T_SHAFT, S.T_IN]:
			# (it runs on under the landing at its foot, and level a little way into the one at its head, whose own solid only begins there: its
			# upright side just under the ramp's top edge held every crate and barrel that came up)
			pts.append_array([S.t_at(f, 0.0, u0, w), S.t_at(f, -0.15, y0 - 0.15 * S.T_FLIGHT / 1.6, w), S.t_at(f, 1.6, y1, w), S.t_at(f, 1.95, y1, w), S.t_at(f, 1.6, u1, w)])
		out.append(Solid._hull(pts))
		var at := S.t_corner(f + 1)
		var land := []
		for w: float in [S.T_SHAFT, S.T_IN]:
			for y: float in [0.0 if f < 2 else at.y - S.T_THICK, at.y]:
				land.append_array([S.t_at(f, 1.8, y, w), S.t_at(f, 2.8, y, w)])
		out.append(Solid._hull(land))
	for e: Array in S.t_posts():
		var p := Solid._box(e[0] - 0.06, e[0] + 0.06, 0.0, e[2], e[1] - 0.06, e[1] + 0.06)
		p.append("rail")
		out.append(p)
	for e: Array in S.t_rails():
		out.append(_rail(e[0], e[1], 0.05, 0.1 if e[2] else 0.07))
	# the bell floor, the beam, the bell
	out.append(Solid._box(-2.0, 0.8, S.T_FLOOR - 0.1, S.T_FLOOR, -2.0, -0.8))
	out.append(Solid._box(-2.0, -0.8, S.T_FLOOR - 0.1, S.T_FLOOR, -0.8, 2.0))
	out.append(Solid._box(-2.0, 0.8, S.T_FLOOR - 0.23, S.T_FLOOR - 0.1, -0.97, -0.83))
	out.append(Solid._box(-0.97, -0.83, S.T_FLOOR - 0.23, S.T_FLOOR - 0.1, -0.83, 2.0))
	out.append(Solid._drum(0.57, 0.36, 8.38, 8.95, Vector3.ZERO, 12))
	out.append(Solid._box(-0.14, 0.14, 8.95, S.T_TOP, -2.0, 2.0))
	# the roof, too steep to stand on
	var eave := S.T_TOP + 0.13
	var tip := Vector3(0, S.T_TIP, 0)
	out.append(Solid._hull([Vector3(-S.T_ROOF, eave, -S.T_ROOF), Vector3(S.T_ROOF, eave, -S.T_ROOF), Vector3(S.T_ROOF, eave, S.T_ROOF), Vector3(-S.T_ROOF, eave, S.T_ROOF), tip]))
	out.append(Solid._box(-S.T_ROOF, S.T_ROOF, S.T_TOP, eave, -S.T_ROOF, S.T_ROOF))
	return out


# What is solid over a round arch (x its middle, r its half width, from `spring`), up to `top`, as thick as the tower's wall.
static func _head(xf: Transform3D, x: float, r: float, spring: float, top: float, n: int) -> Array:
	var out := []
	for i in n:
		var a := Vector2(x + cos(PI * i / n) * r, spring + sin(PI * i / n) * r)
		var c := Vector2(x + cos(PI * (i + 1) / n) * r, spring + sin(PI * (i + 1) / n) * r)
		var pts := []
		for z: float in [Shapes.T_IN, Shapes.T_OUT]:
			for p: Vector2 in [a, c, Vector2(c.x, top), Vector2(a.x, top)]:
				pts.append(xf * Vector3(p.x, p.y, z))
		out.append(Solid._hull(pts))
	return out
