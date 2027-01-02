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
	"acre_rope_bridge": "Rope-bridge, high up",
	"acre_staging": "Plank deck for a crypt's roof",
	"acre_coffin_chute": "Coffin chute (slide down)",
	"acre_catacomb": "Catacomb with two open graves (needs land to dig in)",
}
const SIZES := {
	"acre_bell_tower": Vector3(5.12, 14.7, 5.12),
	"acre_rope_bridge": Vector3(7.75, 1.94, 1.8),
	"acre_staging": Vector3(4.64, 5.0, 4.95),
	"acre_coffin_chute": Vector3(2.5, 6.75, 5.2),
	"acre_catacomb": Vector3(26.2, 0.8, 6.5),   # (what shows; its floor is 2.6 m down)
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
	if kind == "acre_catacomb":   # (it opens the land over its stairs, and keeps the land's shape out of its rooms)
		load("res://scripts/ground_mix.gd").watch(root, Shapes.k_open())
	return root


# ---------------------------------------------------------------- what is solid

static func solids(kind: String) -> Array:
	match kind:
		"acre_bell_tower": return _tower()
		"acre_rope_bridge": return _bridge()
		"acre_staging": return _staging()
		"acre_coffin_chute": return _chute()
		"acre_catacomb": return _catacomb()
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
		var p := Solid._box(e[0] - 0.06, e[0] + 0.06, e[3], e[2], e[1] - 0.06, e[1] + 0.06)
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


# The planks as one unbroken way, whatever gaps are drawn; a low wall of air in the low rope, so that nobody walks off it unmeant.
static func _bridge() -> Array:
	const S := Shapes
	var out := []
	const N := 12
	for i in N:
		var x0 := lerpf(-S.B_LONG * 0.5, S.B_LONG * 0.5, float(i) / N)
		var x1 := lerpf(-S.B_LONG * 0.5, S.B_LONG * 0.5, (i + 1.0) / N)
		# (each length runs on under the next ones, along its own slope: the way bends up, so that lies below them. Upright ends flush with the top at
		# every joint held a crate now and then)
		var on0 := x0 - (0.28 if i > 0 else 0.0)
		var on1 := x1 + (0.28 if i < N - 1 else 0.0)
		var top := func(x: float) -> float: return lerpf(Shapes.b_y(x0), Shapes.b_y(x1), (x - x0) / (x1 - x0))
		for part in 3:
			var z0: float = [-S.B_SIDE - 0.05, -S.B_SIDE - 0.03, S.B_SIDE - 0.01][part]
			var z1: float = [S.B_SIDE + 0.05, -S.B_SIDE + 0.01, S.B_SIDE + 0.03][part]
			var pts := []
			for z: float in [z0, z1]:
				for x: float in ([on0, on1] if part == 0 else [x0, x1]):
					for y: float in ([-0.12, 0.0] if part == 0 else [-0.05, S.B_LOW]):
						pts.append(Vector3(x, top.call(x) + y, z))
			out.append(Solid._hull(pts))
			if part > 0:
				out[-1].append("rail")
	for s: float in [-1.0, 1.0]:
		# (a tongue, a hair higher, runs out over what it ends at and dips into it: an upright side there held every crate that came by)
		var lip := []
		for z: float in [-S.B_SIDE - 0.05, S.B_SIDE + 0.05]:
			for e: Array in [[-0.2, S.b_y(S.B_LONG * 0.5 - 0.2)], [0.0, S.B_END + 0.012], [0.1, S.B_END + 0.012], [0.5, S.B_END - 0.03], [-0.2, S.B_END - 0.12]]:
				lip.append(Vector3(s * (S.B_LONG * 0.5 + e[0]), e[1], z))
		out.append(Solid._hull(lip))
		for z: float in [-0.74, 0.74]:
			var x := s * (S.B_LONG * 0.5 + 0.12)
			out.append(Solid._box(x - 0.06, x + 0.06, S.B_END, S.B_END + 1.28, z - 0.06, z + 0.06))
			out[-1].append("rail")
	return out


static func _staging() -> Array:
	const S := Shapes
	var out := [Solid._box(-S.D_X, S.D_X, S.D_TOP - 0.06, S.D_TOP, -S.D_Z, S.D_Z)]
	for z: float in [-1.2, 0.0, 1.2]:
		out.append(Solid._box(-S.D_X - 0.07, 1.3, S.D_TOP - 0.2, S.D_TOP - 0.06, z - 0.065, z + 0.065))
	for z: float in [-1.2, 1.2]:
		out.append(Solid._box(-S.D_X + 0.08, -S.D_X + 0.24, 0.0, S.D_TOP - 0.2, z - 0.08, z + 0.08))
	out.append(Solid._box(S.D_WALK[0], S.D_WALK[1], S.D_WALK[4] - 0.07, S.D_WALK[4], S.D_WALK[2], S.D_WALK[3]))
	for p: Vector2 in S.d_rail_posts():
		out.append(Solid._box(p.x - 0.05, p.x + 0.05, S.D_TOP, S.D_TOP + 1.05, p.y - 0.05, p.y + 0.05))
		out[-1].append("rail")
	for e: Array in S.d_rails():
		out.append(_rail(e[0], e[1], 0.05, 0.1 if e[2] else 0.07))
	return out


static func _chute() -> Array:
	const S := Shapes
	var out := []
	var way := S.c_way()
	var half := S.c_long() * 0.5
	for i in way.size() - 1:
		var a := way[i]
		var c := way[i + 1]
		var t := (c - a).normalized()
		var n := Vector2(-t.y, t.x)
		for part in 3:
			var x0: float = [-S.C_WIDE * 0.5 - 0.05, -S.C_WIDE * 0.5 - 0.05, S.C_WIDE * 0.5][part]
			var x1: float = [S.C_WIDE * 0.5 + 0.05, -S.C_WIDE * 0.5, S.C_WIDE * 0.5 + 0.05][part]
			var pts := []
			for x: float in [x0, x1]:
				for p: Vector2 in [a, c]:
					for up: float in [-0.14, 0.0 if part == 0 else S.C_BOARD]:
						pts.append(Vector3(x, p.y + n.y * up, p.x + n.x * up - half))
			out.append(Solid._hull(pts))
			out[-1].append("rail")   # (nobody goes up it by steps)
	for e: Array in S.C_LEGS:
		var p := way[6].lerp(way[7], e[0])
		for s: float in [-1.0, 1.0]:
			out.append(_rail(Vector3(s * (0.68 + 0.09 * (p.y - 0.28)), 0.0, p.x - half - 0.06), Vector3(s * 0.64, p.y - 0.18, p.x - half - 0.06), 0.12, 0.12))
	return out


static func _catacomb() -> Array:
	const S := Shapes
	var out := []
	var r := S.K_ROOM
	var low := S.K_FLOOR
	var half := S.K_HALF
	var n: float = S.K_NICHE["r"]
	var deep: float = S.K_NICHE["deep"]
	var head: float = S.K_NICHE["spring"] + n
	out.append(Solid._box(-9.6, 9.6, low - 0.3, low, -1.95, 1.95))
	for zs: float in [-1.0, 1.0]:
		out.append(Solid._box(-r.x - 0.9, r.x + 0.9, low - 0.3, low, minf(zs * 1.95, zs * 3.55), maxf(zs * 1.95, zs * 3.55)))
	out.append(Solid._box(-r.x - 0.3, r.x + 0.3, S.K_CEIL, -0.05, -r.y - 0.3, r.y + 0.3))
	var root := Solid._drum(0.46, 0.42, low, S.K_CEIL, S.K_ROOT, 12)
	out.append(root)
	for s: float in [-1.0, 1.0]:
		var box := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
			out.append(Solid._box(minf(s * x0, s * x1), maxf(s * x0, s * x1), y0, y1, minf(z0, z1), maxf(z0, z1)))
		for zs: float in [-1.0, 1.0]:
			# the passage's side, its niches, the stair's side with the kerb
			for e: Array in [[r.x + 0.9, S.K_ALONG[0] - n], [S.K_ALONG[0] + n, S.K_ALONG[1] - n], [S.K_ALONG[1] + n, S.K_IN]]:
				box.call(e[0], e[1], low, -0.05, zs * half, zs * (half + deep))
			box.call(r.x + 0.9, S.K_IN, low, -0.05, zs * (half + deep), zs * (half + deep + 0.3))
			box.call(S.K_IN, S.K_OUT + 0.26, low, 0.17, zs * half, zs * (half + 0.3))
			box.call(S.K_OUT - 0.07, S.K_OUT + 0.27, 0.17, 0.56, zs * (half - 0.03), zs * (half + 0.31))
			for x: float in S.K_ALONG:
				out.append_array(_niche_head(S._facing(Vector3(0, 0, zs * half), Vector3(0, 0, -zs)), -zs * s * x, n, head, deep))
			# the room's
			var xf := S._facing(Vector3(0, 0, zs * r.y), Vector3(0, 0, -zs))
			box.call(0.0, S.K_ROUND - n, low, -0.05, zs * r.y, zs * (r.y + deep))
			box.call(S.K_ROUND + n, r.x + 0.3, low, -0.05, zs * r.y, zs * (r.y + deep))
			box.call(0.0, r.x + 0.3, low, -0.05, zs * (r.y + deep), zs * (r.y + deep + 0.3))
			out.append_array(_niche_head(xf, -zs * s * S.K_ROUND, n, head, deep))
			# the end wall with its shelves
			var z0: float = float(S.K_SHELF["z"]) - float(S.K_SHELF["half"])
			var z1: float = float(S.K_SHELF["z"]) + float(S.K_SHELF["half"])
			var back: float = r.x + float(S.K_SHELF["deep"])
			box.call(r.x, r.x + 0.9, low, -0.05, zs * half, zs * z0)
			box.call(r.x, r.x + 0.9, low, -0.05, zs * z1, zs * (r.y + 0.3))
			box.call(back, r.x + 0.9, low, -0.05, zs * z0, zs * z1)
			var y := low
			for row: Array in S.K_SHELF["rows"] + [[-0.05, 0.0]]:
				box.call(r.x, back, y, row[0], zs * z0, zs * z1)
				y = row[1]
		# the vault, and over the way into it
		for i in 7:
			var a := Vector2(cos(PI * i / 7.0) * half, S.K_SPRING + sin(PI * i / 7.0) * S.K_RISE)
			var c := Vector2(cos(PI * (i + 1) / 7.0) * half, S.K_SPRING + sin(PI * (i + 1) / 7.0) * S.K_RISE)
			var pts := []
			for x: float in [r.x, S.K_IN]:
				for p: Vector2 in [a, c, Vector2(c.x, -0.05), Vector2(a.x, -0.05)]:
					pts.append(Vector3(s * x, p.y, p.x))
			out.append(Solid._hull(pts))
		box.call(S.K_IN - 0.34, S.K_IN + 0.03, -0.05, 0.12, -half - 0.3, half + 0.3)
		box.call(S.K_IN - 0.28, S.K_IN - 0.02, 0.12, 0.72, -half - 0.1, half + 0.1)
		# the stair: a ramp over the steps' edges, that dips under the floor at its foot and lies a hair over the land at its head
		var grade := S.K_STEP.y / S.K_STEP.x
		var run := S.K_STEP.x * S.K_STEPS
		var ramp := []
		for z: float in [-half, half]:
			for e: Array in [[S.K_OUT, 0.012], [S.K_OUT + 0.15, 0.012], [S.K_OUT + 0.55, -0.03], [S.K_OUT + 0.55, -0.2], [S.K_OUT - run - 0.25, low - 0.25 * grade], [S.K_OUT - run - 0.25, low - 0.28], [S.K_OUT, low - 0.28]]:
				ramp.append(Vector3(s * float(e[0]), e[1], z))
		out.append(Solid._hull(ramp))
	return out


# What is solid over a niche's arch, as deep as it is (xf: its wall's own frame, acre_heights_shapes.gd `_facing`).
static func _niche_head(xf: Transform3D, x: float, r: float, head: float, deep: float) -> Array:
	var out := []
	for i in 6:
		var a := Vector2(x + cos(PI * i / 6.0) * r, head - r + sin(PI * i / 6.0) * r)
		var c := Vector2(x + cos(PI * (i + 1) / 6.0) * r, head - r + sin(PI * (i + 1) / 6.0) * r)
		var pts := []
		for z: float in [-deep, 0.0]:
			for p: Vector2 in [a, c, Vector2(c.x, -0.05), Vector2(a.x, -0.05)]:
				pts.append(xf * Vector3(p.x, p.y, z))
		out.append(Solid._hull(pts))
	return out
