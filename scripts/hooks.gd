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
const Finish = preload("res://scripts/finish_hooks.gd")   # (the shapes)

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


# Who goes along, or jumps, right under something that hangs on a hook has run into it as well (Jan 1: Well Done's hams hang a hand's width over an
# angel's head, and a halo went through them): [[what, the shove], ...]. The engine only tells of what stops them from the side (player.gd
# run_into, which asks here).
const HEADROOM := 0.2        # m over the head that still counts: a halo's height (first guess)
const KNOCK_DOWN := 2.0      # m/s it is shoved with at least, off to the side it hangs on (first guess)

static func met(who: CharacterBody3D, before: Vector3, game: Node, slowest: float, share: float) -> Array:
	var out := []
	if game == null or not game.has_method(&"hung_on_hooks") or (game.get("HOOK_SPOTS") as Array).is_empty():
		return out
	var flat := Vector3(before.x, 0.0, before.z)
	if flat.length() < slowest and before.y < slowest:
		return out
	var own := _bounds(who.shape_node.shape, who.shape_node.global_transform)
	own.size.y += HEADROOM
	for p: Node3D in game.hung_on_hooks():
		var solid: Array = game._solid_of(p)
		var box := _bounds(solid[0], solid[1])
		if box.position.y > own.end.y - HEADROOM - 0.3 and own.intersects(box):
			var push := flat * share
			if push.length() < KNOCK_DOWN:
				var way := box.get_center() - own.get_center()
				way.y = 0.0
				push = (way.normalized() if way.length() > 0.02 else Vector3.RIGHT) * KNOCK_DOWN
			out.append([p, push])
	return out


static func _bounds(shape: Shape3D, xf: Transform3D) -> AABB:
	var s: Vector3 = (shape as BoxShape3D).size if shape is BoxShape3D else Vector3(shape.radius * 2.0, shape.height, shape.radius * 2.0)   # (else a capsule or a cylinder)
	return xf * AABB(-s * 0.5, s)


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
