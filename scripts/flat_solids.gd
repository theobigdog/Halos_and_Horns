# The physics engine looks at no more than the first 16 corners of a flat face. On a round deck cut as one 24-, 48- or
# 56-cornered solid, everything with a flat foot (a crate, a cooler, a demon disguised as either) falls in until it hangs in
# the middle of it: it can't walk, can't change shape and is moved out by the host, only to fall in again (Dec 26: the frozen
# pond on Snowed In). Round things, and bodies, stand on such a face as they should, so nobody noticed.
#
# `mend` cuts every such solid of a finished piece into a few beside each other that look and feel the same.
# (ground_outline.gd has always done so for round ground.)
extends RefCounted

const TOO_MANY := 16       # corners of one flat face: what the engine can take
const MOST := 12           # ...and what each part gets at most
const FLAT := 0.0005       # m: this far from the face still lies in it

static var _turn := Mutex.new()   # (a piece may be made ready off the main thread, and light_solids.gd hands out one shape many times)


static func mend(root: Node) -> Node:
	if root == null:
		return root
	var todo: Array[Node] = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if n is CollisionShape3D and n.shape is ConvexPolygonShape3D:
			_mend(n)
	return root


static func _mend(cs: CollisionShape3D) -> void:
	var s: ConvexPolygonShape3D = cs.shape
	_turn.lock()
	if not s.has_meta("flat_parts"):   # (most are made once and used again and again)
		s.set_meta("flat_parts", parts(s.points))
	var them: Array = s.get_meta("flat_parts")
	_turn.unlock()
	if them.is_empty():
		return
	cs.shape = them[0]
	for i in range(1, them.size()):
		var more: CollisionShape3D = cs.duplicate()
		more.name = "FlatPart%d" % i   # (a copy's own name holds the engine's count of nodes: another one each time the piece is built)
		more.shape = them[i]
		cs.add_sibling(more)


# The solids to use in place of one with these corners: none if it is fine as it is.
static func parts(points: PackedVector3Array) -> Array:
	if points.size() <= TOO_MANY or worst(points)[0] <= TOO_MANY:
		return []
	return _cut(points, []).map(func(p: Array) -> ConvexPolygonShape3D:
		var s := ConvexPolygonShape3D.new()
		s.points = p[0]
		s.set_meta("flat_parts", [])
		s.set_meta("flat_cuts", p[1])
		return s)


# The flat face with the most corners, of the six that look along an axis: [how many, which axis, its corners].
# `cuts`: the faces where it meets the next part of the same solid, [axis, side, where]: nothing gets at those.
static func worst(points: PackedVector3Array, cuts := []) -> Array:
	var best := [0, 0, []]
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var far := -INF
			for p in points:
				far = maxf(far, p[axis] * side)
			if cuts.any(func(c: Array) -> bool: return c[0] == axis and c[1] == side and absf(c[2] - far * side) < FLAT):
				continue
			var on := PackedVector2Array()
			for p in points:
				if p[axis] * side > far - FLAT:
					on.append(Vector2(p[(axis + 1) % 3], p[(axis + 2) % 3]))
			if on.size() <= best[0]:
				continue
			var ring := []
			for q in Geometry2D.convex_hull(on):   # (only its corners: what lies between them the engine drops itself)
				if ring.is_empty() or q.distance_to(ring[-1]) > FLAT and q.distance_to(ring[0]) > FLAT:
					ring.append(q)
			if ring.size() > best[0]:
				best = [ring.size(), axis, ring.map(func(q: Vector2) -> Vector3:
					var p := Vector3.ZERO
					p[axis] = far * side
					p[(axis + 1) % 3] = q.x
					p[(axis + 2) % 3] = q.y
					return p)]
	return best


static func _cut(points: PackedVector3Array, cuts: Array) -> Array:
	var w := worst(points, cuts)
	if w[0] <= MOST or cuts.size() >= 8:
		return [[points, cuts]]
	# across the longer way of that face, with as many of its corners on one side as on the other
	var box := AABB(w[2][0], Vector3.ZERO)
	for p: Vector3 in w[2]:
		box = box.expand(p)
	var along: int = [1, 0, 0][w[1]]
	var other: int = [2, 2, 1][w[1]]
	if box.size[other] > box.size[along]:
		along = other
	var at: Array = w[2].map(func(p: Vector3) -> float: return p[along])
	at.sort()
	var cut: float = (at[at.size() / 2 - 1] + at[at.size() / 2]) * 0.5
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for p in points:
		(low if p[along] < cut else high).append(p)
	if low.is_empty() or high.is_empty():
		return [[points, cuts]]
	# (the section of a convex body: what every line between a corner of one side and one of the other goes through)
	var flat := PackedVector2Array()
	var u := (along + 1) % 3
	var v := (along + 2) % 3
	for a in low:
		for b in high:
			var c := a.lerp(b, (cut - a[along]) / (b[along] - a[along]))
			flat.append(Vector2(c[u], c[v]))
	for c in Geometry2D.convex_hull(flat):
		var p := Vector3.ZERO
		p[along] = cut
		p[u] = c.x
		p[v] = c.y
		low.append(p)
		high.append(p)
	return _cut(low, cuts + [[along, 1.0, cut]]) + _cut(high, cuts + [[along, -1.0, cut]])
