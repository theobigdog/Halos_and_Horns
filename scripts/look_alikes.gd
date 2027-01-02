# Everybody on this screen who looks like a loose prop, as the real props meet them (Dec 26: a crate knocked onto a barrel
# came to rest on a real one and fell through a demon who looked like one, so it told who was hiding).
#
# A disguise's own body isn't what a real prop's is (it is a little slimmer, turns a step later, stands somewhere else on every
# screen), so knock.gd's rays and prop_settle.gd don't go by it. They go by the box of the very prop it looks like, right
# where it is drawn, as door_leaf.gd does: us, somebody else, a practice bot or a minion, all alike.
# Nobody has to be told anything for this: it only uses what a screen shows anyway. Somebody invisible isn't there.
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
static var DoorLeaf: GDScript:
	get:
		if DoorLeaf == null:
			DoorLeaf = load("res://scripts/door_leaf.gd")
		return DoorLeaf

static var _now := []        # everybody, as of...
static var _at := -1         # ...this physics step


# [who (may just have gone), the prop's type, where its middle is and how it lies, how far it reaches from there]
static func all(tree: SceneTree) -> Array:
	var step := Engine.get_physics_frames()
	if step != _at:
		_at = step
		_now = []
		var seen := {}
		for g: StringName in [&"snow_walker", &"demon"]:
			for n in tree.get_nodes_in_group(g):
				if not seen.has(n):
					seen[n] = true
					var e := of(n)
					if not e.is_empty():
						_now.append(e)
	return _now


# The same for one of them ([]: they don't look like a prop, or can't be seen).
static func of(n: Node) -> Array:
	var form: String = DoorLeaf.form_of(n)
	if form == "" or not n is Node3D or not n.is_inside_tree() or not PropLib.TYPES.has(form) or DoorLeaf.unseen(n):
		return []
	var mid: Transform3D
	var goes: Variant = n.goes_at() if n.has_method("goes_at") else null
	if goes != null:   # (a shove sends them off: they are where the real one would be, to the step)
		mid = middle_at(goes, form)
	elif n.has_method("solid_shape"):
		mid = n.solid_shape()[1]
	else:
		mid = middle_at(as_step_began(n), form)
	return [n, form, mid, PropLib.dims(form).length() * 0.5]


# Where it was as this physics step began, which is where the engine's rays meet it till the step is over. (Jan 2: whatever goes at the same time was
# measured where it is now, and some had gone on in this step and some not, as they come in the tree. By 2 cm a crate came off a barrel a step sooner
# or later for that, and lay leaning on it in the end or flat before it: a real one as a disguise, whichever came first.)
static func as_step_began(n: Node3D) -> Transform3D:
	if not Engine.is_in_physics_frame() or not n is PhysicsBody3D:
		return n.global_transform
	return PhysicsServer3D.body_get_state((n as PhysicsBody3D).get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM)


# Where that prop itself would be: its origin is the middle of its foot.
static func stands(e: Array) -> Transform3D:
	var mid: Transform3D = e[2]
	return Transform3D(mid.basis, mid * Vector3(0.0, PropLib.height(e[1]) * -0.5, 0.0))


# Is one of them (or a real prop: [any, type, where its middle is]) right under a prop of this type, whose middle is there?
const ON := 0.06   # m between the two: it lies on it
static func under(type: String, mid: Transform3D, e: Array) -> bool:
	if absf(e[2].origin.x - mid.origin.x) > 6.0 or absf(e[2].origin.z - mid.origin.z) > 6.0 or not PropLib.TYPES.has(e[1]):
		return false
	return DoorLeaf._into(mid.translated(Vector3.DOWN * ON), Vector3.ZERO, PropLib.dims(type) * 0.5, PropLib.make_shape(e[1]), e[2]) > 0.0


# The middle of a prop, or of anything else that stands as one does.
static func middle(n: Node3D, type: String) -> Transform3D:
	return middle_at(n.global_transform, type)


static func middle_at(xf: Transform3D, type: String) -> Transform3D:
	xf = xf.orthonormalized()
	return Transform3D(xf.basis, xf * Vector3(0.0, PropLib.height(type) * 0.5, 0.0))


# The first of them a ray meets, as intersect_ray() tells it ({}: none). `me`: the prop that asks, or somebody's stand-in
# (shoved.gd): it doesn't meet itself (nor `but`, whom a stand-in of main._push_off tries a way for). As with the engine's rays, one that starts inside a shape doesn't meet it.
static func ray(me: Node3D, from: Vector3, to: Vector3, but: Node = null) -> Dictionary:
	var out := {}
	var world := me.get_world_3d()
	for e: Array in all(me.get_tree()):
		var mid: Transform3D = e[2]
		if Geometry3D.get_closest_point_to_segment(mid.origin, from, to).distance_to(mid.origin) > e[3] \
				or not is_instance_valid(e[0]) or not e[0].is_inside_tree() or e[0] == me or e[0] == but or e[0].is_ancestor_of(me) or e[0].get_world_3d() != world:
			continue
		var hit := _meets(e[1], mid.affine_inverse() * from, mid.affine_inverse() * to)
		if not hit.is_empty():
			to = mid * (hit[0] as Vector3)   # (whoever comes next has to be nearer)
			out = {"position": to, "normal": mid.basis * (hit[1] as Vector3), "collider": e[0], "rid": RID(), "looks": e[1]}
	return out


# [where, the way it faces there], in the space of its middle; []: it goes by.
static func _meets(form: String, a: Vector3, b: Vector3) -> Array:
	var d := PropLib.dims(form)
	if PropLib.TYPES[form]["shape"] == "box":
		var box := AABB(d * -0.5, d)
		var at = null if box.has_point(a) else box.intersects_segment(a, b)
		if at == null:
			return []
		var n := Vector3.ZERO
		var most := -INF
		for i in 3:   # (the face it is on)
			var out := absf(at[i]) - d[i] * 0.5
			if out > most:
				most = out
				n = Vector3.ZERO
				n[i] = signf(at[i])
		return [at, n]
	if absf(a.y) <= d.y * 0.5 and Vector2(a.x, a.z).length() <= d.x * 0.5:
		return []
	var got := Geometry3D.segment_intersects_cylinder(Vector3(a.x, -a.z, a.y), Vector3(b.x, -b.z, b.y), d.y, d.x * 0.5)   # (theirs lies along z)
	return [] if got.is_empty() else [Vector3(got[0].x, got[0].z, -got[0].y), Vector3(got[1].x, got[1].z, -got[1].y)]
