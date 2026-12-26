# Solids that are quick to bump into (Dec 26: "Cloud Nine ... jittery for all guests", and the jitter round cars and
# the hydrant). The physics asks "may I go there?" 10 to 20 times for every step of a body that touches something, and
# what one answer costs goes with the square of a hull's corners. Measured (one answer, a body touching it): a box 0.02 ms,
# a hull of 20 corners 0.05, of 32 corners 0.09, of 48 corners 0.7, of 62 corners 1.2, of 180 corners 2.3. The clouds of
# Cloud Nine were hulls of 62 and 90 corners, the Tree of Life's foot one of 616: a step beside them took longer than the
# 1/60 s it stands for, and the game stood still. So a hull with more than MOST corners is cut into pieces that have fewer
# (a body touches one or two of them): together exactly the same shape. (Leaving corners out was tried first: a tavern's
# round roof came out 21 cm too low.) Worked out once for each shape as it is first built, from its corners
# alone (1 ms): the same on every computer and every graphics setting.
# The model lists' structures, solid as drawn, have their own: assets/model_solids.res.
# tests/test_light_solids.gd keeps an eye on both.
extends RefCounted

const MOST := 32       # corners
const SAME := 0.001    # m: this close to a cut is on it

static var _light := {}   # the corners of a hull -> the pieces used instead
static var _turn := Mutex.new()   # (a piece may be made ready off the main thread)


# Everything under `root` that is solid by a hull with too many corners gets its pieces. Gives back `root`.
static func on(root: Node) -> Node:
	if root == null:
		return root
	for cs: CollisionShape3D in root.find_children("*", "CollisionShape3D", true, false):
		if not cs.shape is ConvexPolygonShape3D or (cs.shape as ConvexPolygonShape3D).points.size() <= MOST:
			continue
		var parts := of(cs.shape)
		cs.shape = parts[0]
		for i in range(1, parts.size()):
			var more := CollisionShape3D.new()
			more.shape = parts[i]
			more.transform = cs.transform
			more.disabled = cs.disabled
			for k in cs.get_meta_list():
				more.set_meta(k, cs.get_meta(k))
			cs.get_parent().add_child(more)
	return root


static func of(s: ConvexPolygonShape3D) -> Array:
	_turn.lock()
	var p := s.points
	if not _light.has(p):
		_light[p] = pieces(p).map(func(part: PackedVector3Array) -> ConvexPolygonShape3D:
			var few := ConvexPolygonShape3D.new()
			few.points = part
			few.margin = s.margin
			return few)
	var out: Array = _light[p]
	_turn.unlock()
	return out


# The hull of `p` as hulls of MOST corners at the most: cut in two through its middle corner, the way that goes through the most
# corners (so the cut makes the fewest new ones; of two such, across its longer side), and again.
static func pieces(p: PackedVector3Array, deep := 0) -> Array:
	if p.size() <= MOST or deep > 9:
		return [p]
	var ways := []
	for n: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.UP, Vector3(1, 0, 1).normalized(), Vector3(1, 0, -1).normalized()]:
		var far := PackedFloat32Array()
		for c in p:
			far.append(n.dot(c))
		far.sort()
		var d := far[far.size() / 2]
		ways.append([far.bsearch(d + SAME) - far.bsearch(d - SAME) + (far[-1] - far[0]) * 0.001, n, d])
	ways.sort_custom(func(a, b): return a[0] > b[0])
	for w: Array in ways:
		var cut := cut_at(p, w[1], w[2])
		if maxi(cut[0].size(), cut[1].size()) < p.size():
			return pieces(cut[0], deep + 1) + pieces(cut[1], deep + 1)
	return [p]


# The two halves of a hull, on either side of a plane. The corners of the cut are the outermost of the points where lines
# from a corner on one side to one on the other go through it.
static func cut_at(p: PackedVector3Array, n: Vector3, d: float) -> Array:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var on := PackedVector2Array()
	for c in p:
		var k := n.dot(c) - d
		if absf(k) <= SAME:
			on.append(Vector2(u.dot(c), v.dot(c)))
		elif k > 0.0:
			a.append(c)
		else:
			b.append(c)
	for x in a:
		var kx := n.dot(x) - d
		for y in b:
			var c := x.lerp(y, kx / (kx - (n.dot(y) - d)))
			on.append(Vector2(u.dot(c), v.dot(c)))
	var rim := Geometry2D.convex_hull(on)
	var last := Vector2.INF
	for i in rim.size():
		# (the first comes again at the end; and none on a straight line between its neighbors)
		if i == rim.size() - 1 or (last != Vector2.INF and rim[i].distance_to(last) < SAME) \
				or absf((rim[i] - rim[i - 1 if i > 0 else rim.size() - 2]).cross(rim[i + 1] - rim[i])) < 0.000001:
			continue
		last = rim[i]
		var c := n * d + u * rim[i].x + v * rim[i].y
		a.append(c)
		b.append(c)
	return [a, b]
