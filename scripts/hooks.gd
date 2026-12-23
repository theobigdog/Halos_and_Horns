# Hooks (Ted, Nov 29: "a few different 'hooks' structures that can be used to 'hang things on the walls'... We
# should have gravity against the hooks doing most of the work... as long as it LOOKS like they're supported").
# Map pieces of type "building" (kinds below), placed, turned, raised and resized in Creative like the signs.
#
# The back of each (the side that goes against the wall) is its -z face at z = 0; the hook sticks out toward
# +z. The ceiling hook hangs down from its top. Each kind names its hanging points (`spots`, in its own
# space). In a game a placed prop with one of those points in or just above its upper half is HUNG: it does
# not drop or flop over when the round starts (main._settle_props) and stays there until something knocks
# it. Then knock.gd lets it fall like anything else, as a palm's coconuts do. So no "Fixed in place" is
# needed, and a hung thing can still be knocked down.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const Finish = preload("res://scripts/finish_hooks.gd")   # (Dec 23: the shapes; _build() below is the old ones)

const KINDS := {
	"hook_wall": "Wall hook (forged iron)",
	"hook_coat": "Coat hook (double, brass)",
	"hook_pegs": "Peg rail (four wooden pegs)",
	"hook_nail": "Nail in the wall",
	"hook_bracket": "Wall bracket (arm with a hook)",
	"hook_ceiling": "Ceiling hook on a chain",
	"hook_rail": "Butcher's rail (three S-hooks)",
}
# (as built: width, height, how far it stands out)
const SIZES := {
	"hook_wall": Vector3(0.07, 0.17, 0.115),
	"hook_coat": Vector3(0.16, 0.14, 0.1),
	"hook_pegs": Vector3(0.84, 0.13, 0.125),
	"hook_nail": Vector3(0.03, 0.05, 0.075),
	"hook_bracket": Vector3(0.11, 0.42, 0.54),
	"hook_ceiling": Vector3(0.14, 0.62, 0.16),
	"hook_rail": Vector3(1.14, 0.3, 0.14),
}
const SPOTS := {
	"hook_wall": [Vector3(0.0, 0.035, 0.07)],
	"hook_coat": [Vector3(-0.05, 0.055, 0.06), Vector3(0.05, 0.055, 0.06)],
	"hook_pegs": [Vector3(-0.3, 0.075, 0.08), Vector3(-0.1, 0.075, 0.08), Vector3(0.1, 0.075, 0.08), Vector3(0.3, 0.075, 0.08)],
	"hook_nail": [Vector3(0.0, 0.03, 0.05)],
	"hook_bracket": [Vector3(0.0, 0.03, 0.5)],
	"hook_ceiling": [Vector3(0.0, 0.03, 0.0)],
	"hook_rail": [Vector3(-0.32, 0.03, 0.11), Vector3(0.0, 0.03, 0.11), Vector3(0.32, 0.03, 0.11)],
}
# How near a prop's upper half one of those points has to be for the prop to count as hung on it.
const REACH := 0.3
# A long thing that lies flat as built (a tool, a sword), hung end up with its flat to the wall: the point is somewhere along its
# upper half (its narrow half width is all `holds` is told; the longest tool is 1.55 m).
const LONG_REACH := 0.62

const IRON := Color(0.16, 0.16, 0.17)
const IRON_L := Color(0.27, 0.27, 0.29)
const BRASS := Color(0.78, 0.6, 0.24)
const OAK := Color(0.47, 0.32, 0.18)
const OAK_L := Color(0.58, 0.42, 0.25)

static var _cache := {}


static func size(kind: String) -> Vector3:
	return SIZES.get(kind, Vector3(0.1, 0.1, 0.1))


static func spots(kind: String) -> Array:
	return SPOTS.get(kind, [])


# Is a prop standing at `xf` (its origin at its foot), `half` wide and `high` tall, hung on one of these
# points (world space)? The point has to be in the prop's upper part or just above it.
static func holds(points: Array, xf: Transform3D, half: float, high: float) -> bool:
	var inv := xf.affine_inverse()
	var end_up := signf(xf.basis.x.y) if absf(xf.basis.y.normalized().y) < 0.3 and absf(xf.basis.x.normalized().y) > 0.7 else 0.0
	for w: Vector3 in points:
		var l := inv * w
		if l.y >= high * 0.35 and l.y <= high + REACH and absf(l.x) <= half + REACH and absf(l.z) <= half + REACH:
			return true
		if end_up != 0.0 and l.y >= 0.0 and l.y <= high + REACH and l.x * end_up >= 0.0 and l.x * end_up <= half + LONG_REACH and absf(l.z) <= half + REACH:
			return true
	return false


static func make(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Hook"
	if not _cache.has(kind):
		_cache[kind] = Finish.build(kind)
	for e: Array in _cache[kind]:
		var mi := MeshInstance3D.new()
		mi.name = "m_" + str(e[0])
		mi.mesh = e[1]
		mi.material_override = _mat(e[0])
		root.add_child(mi)
	# Small and against a wall: one thin box to click on in Creative and to bump into.
	var s := size(kind)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(s.x, s.y, s.z) if kind != "hook_bracket" else Vector3(0.05, s.y, s.z)
	cs.shape = box
	cs.position = Vector3(0.0, s.y * 0.5, 0.0 if kind == "hook_ceiling" else s.z * 0.5)
	body.add_child(cs)
	root.add_child(body)
	return root


static func _mat(m: String) -> Material:
	if Finish.F.owns(m):
		return Finish.F.material(m)
	match m:
		"iron": return RM._paint(Color.WHITE, 0.55, 0.6)
		"brass": return RM._paint(Color.WHITE, 0.32, 0.45)
		"wood": return CP._vmat("wood", 0.78)
	return CP._vmat("", 0.7)


static func _st(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


# A J of round bar in the y-z plane: out of the wall at `from`, down round a bend of radius `r`, its tip
# coming back up `lift`. Returns nothing; the lowest point inside the bend is the hanging point.
static func _jhook(st: SurfaceTool, from: Vector3, out: float, r: float, lift: float, bar: float, col: Color) -> void:
	var pts := [from, from + Vector3(0.0, 0.0, out * 0.6)]
	var c := from + Vector3(0.0, -(from.y - r - bar), out)   # (the bend's centre: its bottom sits one bar above y = 0)
	c.y = r + bar
	pts.append(Vector3(from.x, from.y - (from.y - c.y) * 0.35, c.z - r * 0.9))
	pts.append_array(P.arc(Vector3(from.x, c.y, c.z), Vector3(0, 0, 1), Vector3(0, 1, 0), r, PI, TAU, 8))
	pts.append(Vector3(from.x, c.y + lift, c.z + r + lift * 0.25))
	P.tube(st, pts, bar, col)
	P.blob(st, pts[pts.size() - 1], Vector3.ONE * bar * 1.5, col, 0.0, 0.0, Color(-1, 0, 0), 5)


static func _screw(st: SurfaceTool, at: Vector3, r: float, col: Color) -> void:
	P.lathe(st, [[r, 0.0, col], [r, 0.003, col], [r * 0.6, 0.006, col], [0.0, 0.006, col]], Vector3.ZERO, 8)


# A lathe laid on its back so it faces +z, at `at`.
static func _facing(st: SurfaceTool, at: Vector3, make: Callable) -> void:
	P.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), make)


static func _plate(st: SurfaceTool, c: Vector3, w: float, h: float, t: float, col: Color) -> void:
	P.sb(st, c + Vector3(0.0, 0.0, t * 0.5), Vector3(w, h, t), minf(w, h) * 0.18, col)


# An oval chain link in the plane of `side` and up.
static func _link(st: SurfaceTool, c: Vector3, side: Vector3, w: float, h: float, bar: float, col: Color) -> void:
	var pts := []
	for i in 13:
		var a := TAU * i / 12.0
		pts.append(c + side * cos(a) * w + Vector3.UP * sin(a) * h)
	P.tube(st, pts, bar, col, 6)


static func _build(kind: String) -> Array:
	var k := {}
	match kind:
		"hook_wall":
			var st := _st(k, "iron")
			_plate(st, Vector3(0.0, 0.105, 0.0), 0.07, 0.13, 0.008, IRON)
			for y: float in [0.058, 0.152]:
				_facing(st, Vector3(0.0, y, 0.008), func(s: SurfaceTool): _screw(s, Vector3.ZERO, 0.009, IRON_L))
			_jhook(st, Vector3(0.0, 0.11, 0.006), 0.062, 0.026, 0.035, 0.0085, IRON)
		"hook_coat":
			var st := _st(k, "brass")
			_plate(st, Vector3(0.0, 0.09, 0.0), 0.16, 0.1, 0.007, BRASS)
			for x: float in [-0.062, 0.062]:
				_facing(st, Vector3(x, 0.09, 0.007), func(s: SurfaceTool): _screw(s, Vector3.ZERO, 0.007, BRASS.darkened(0.25)))
			for x: float in [-0.05, 0.05]:
				_jhook(st, Vector3(x, 0.1, 0.005), 0.05, 0.022, 0.04, 0.007, BRASS)
				P.blob(st, Vector3(x, 0.022 + 0.007 + 0.04, 0.05 + 0.022 + 0.01), Vector3.ONE * 0.014, BRASS, 0.0, 0.0, Color(-1, 0, 0), 6)
		"hook_pegs":
			var wood := _st(k, "wood")
			P.sb(wood, Vector3(0.0, 0.065, 0.0125), Vector3(0.84, 0.11, 0.025), 0.008, OAK)
			for x: float in [-0.3, -0.1, 0.1, 0.3]:
				# a turned peg, tipped up a little so nothing slides off, a knob on its end
				P.into(wood, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.22), Vector3(x, 0.06, 0.02)), func(s: SurfaceTool):
					P.lathe(s, [[0.016, 0.0, OAK_L], [0.013, 0.03, OAK_L], [0.012, 0.075, OAK_L], [0.02, 0.085, OAK_L], [0.021, 0.096, OAK_L], [0.012, 0.106, OAK_L], [0.0, 0.106, OAK_L]], Vector3.ZERO, 12))
			var iron := _st(k, "iron")
			for x: float in [-0.39, 0.39]:
				_facing(iron, Vector3(x, 0.065, 0.025), func(s: SurfaceTool): _screw(s, Vector3.ZERO, 0.008, IRON_L))
		"hook_nail":
			var st := _st(k, "iron")
			P.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.3), Vector3(0.0, 0.018, 0.0)), func(s: SurfaceTool):
				P.lathe(s, [[0.0045, 0.0, IRON_L], [0.0045, 0.064, IRON_L], [0.013, 0.066, IRON_L], [0.013, 0.07, IRON_L], [0.0, 0.071, IRON_L]], Vector3.ZERO, 8))
		"hook_bracket":
			var st := _st(k, "iron")
			_plate(st, Vector3(0.0, 0.25, 0.0), 0.08, 0.34, 0.01, IRON)
			for y: float in [0.11, 0.39]:
				_facing(st, Vector3(0.0, y, 0.01), func(s: SurfaceTool): _screw(s, Vector3.ZERO, 0.011, IRON_L))
			# the arm, a little upswept, its end curled over
			var arm := [Vector3(0.0, 0.33, 0.008), Vector3(0.0, 0.335, 0.2), Vector3(0.0, 0.345, 0.4), Vector3(0.0, 0.36, 0.5)]
			arm.append_array(P.arc(Vector3(0.0, 0.385, 0.5), Vector3(0, 0, 1), Vector3(0, 1, 0), 0.025, -PI * 0.5, PI * 0.9, 8))
			P.tube(st, arm, 0.011, IRON)
			# the scrolled brace under it
			var brace := [Vector3(0.0, 0.12, 0.008)]
			brace.append_array(P.arc(Vector3(0.0, 0.335, 0.008), Vector3(0, 0, 1), Vector3(0, -1, 0), 0.215, PI * 0.5, 0.12, 10))
			brace[brace.size() - 1] = Vector3(0.0, 0.325, 0.3)
			brace.append_array(P.arc(Vector3(0.0, 0.295, 0.3), Vector3(0, 0, 1), Vector3(0, 1, 0), 0.03, PI * 0.5, -PI, 8))
			P.tube(st, brace, 0.008, IRON)
			# an eye at the arm's end, a link, and the hook hanging from it
			_link(st, Vector3(0.0, 0.325, 0.5), Vector3(1, 0, 0), 0.016, 0.024, 0.005, IRON_L)
			var hk := [Vector3(0.0, 0.305, 0.5), Vector3(0.0, 0.1, 0.5)]
			hk.append_array(P.arc(Vector3(0.028, 0.045, 0.5), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.028, PI, TAU, 8))
			hk.append(Vector3(0.062, 0.085, 0.5))
			P.tube(st, hk, 0.008, IRON)
		"hook_ceiling":
			var st := _st(k, "iron")
			P.lathe(st, [[0.0, 0.59, IRON], [0.012, 0.59], [0.045, 0.598], [0.07, 0.612], [0.07, 0.62], [0.0, 0.62]], Vector3.ZERO, 14)
			var y := 0.565
			for i in 9:
				_link(st, Vector3(0.0, y, 0.0), Vector3(1, 0, 0) if i % 2 == 0 else Vector3(0, 0, 1), 0.014, 0.027, 0.0055, IRON_L)
				y -= 0.043
			var hk := [Vector3(0.0, y + 0.03, 0.0), Vector3(0.0, 0.1, 0.0)]
			hk.append_array(P.arc(Vector3(0.0, 0.05, 0.036), Vector3(0, 0, -1), Vector3(0, 1, 0), 0.036, 0.0, -PI, 10))
			hk.append(Vector3(0.0, 0.1, 0.078))
			P.tube(st, hk, 0.0095, IRON)
			P.blob(st, Vector3(0.0, 0.105, 0.079), Vector3.ONE * 0.013, IRON, 0.0, 0.0, Color(-1, 0, 0), 5)
		"hook_rail":
			var st := _st(k, "iron")
			for x: float in [-0.5, 0.5]:
				_plate(st, Vector3(x, 0.24, 0.0), 0.06, 0.11, 0.008, IRON)
				P.tube(st, [Vector3(x, 0.24, 0.006), Vector3(x, 0.245, 0.07), Vector3(x, 0.262, 0.11)], 0.009, IRON)
			P.tube(st, [Vector3(-0.55, 0.265, 0.11), Vector3(0.55, 0.265, 0.11)], 0.011, IRON_L, 10)
			for x: float in [-0.55, 0.55]:
				P.blob(st, Vector3(x, 0.265, 0.11), Vector3.ONE * 0.019, IRON, 0.0, 0.0, Color(-1, 0, 0), 6)
			for x: float in [-0.32, 0.0, 0.32]:
				# an S: over the rail at the top, a sharp open hook at the bottom
				var s_pts := P.arc(Vector3(x, 0.265, 0.11), Vector3(0, 0, -1), Vector3(0, 1, 0), 0.021, -0.5, PI, 8)
				s_pts.append(Vector3(x, 0.2, 0.131))
				s_pts.append(Vector3(x, 0.09, 0.128))
				s_pts.append_array(P.arc(Vector3(x, 0.05, 0.09), Vector3(0, 0, 1), Vector3(0, 1, 0), 0.04, 0.0, -PI, 9))
				s_pts.append(Vector3(x, 0.105, 0.045))
				P.tube(st, s_pts, 0.007, IRON_L)
	var out := []
	for m: String in k:
		var mesh := CP._end(k[m], true)
		if mesh.get_surface_count() > 0:
			out.append([m, mesh])
	return out
