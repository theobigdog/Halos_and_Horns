# What you bump into and stand on in a row of house backs or cottage backs (Dec 22: "solids to match the houses"; until then the
# whole row was one box, so nobody could get onto a roof and a player beside a low house stood against thin air).
#
# world_border.gd `_houses` and border_cottages.gd `_cottage` say what is solid while they draw it, off the very same dice: the
# block of each house, its roof, chimney, extension or lean-to, dormers and what stands in the yard. So the solid is the drawn
# row's own, the same on every graphics setting (Low throws the same dice). A run-down row stands a little farther back, sags and
# has its rubbish out: its solid is its own too.
#
# Each solid is a "loft": the same outline (z, y) at two places along the run, 2n points in all, always convex. A bent or mitered
# row cuts every loft on the lines run_bend.gd cuts the drawn one on, so the two match there as well. Upright level ones become
# boxes (convex shapes where the row bends), a sloping one a closed skin of a dozen triangles: a handful a house.
#
# The guard: from the ridge outward, and GUARD_UP over it, an invisible wall on the layer the map's own walls are on (it stops
# bodies; shots, throws and the camera go through). The back half of every roof, the ridge and the chimneys are yours; the far
# slope, which looks out of the map, isn't, so nobody drops down behind the row. Its top is too steep to stand on.
#
# The parts of a row (GroundBlock._edge_cache) end with an entry that is no mesh: ["solid", lofts, guard lofts], and, once
# `shape` has been over it, ["solid", [[Shape3D, where], ...], the guard's]. `fill` hangs those on the piece.
extends RefCounted

const RunBend = preload("res://scripts/run_bend.gd")

const KINDS := ["border_houses", "border_cottages"]
const GUARD_LAYER := 2       # (main.gd BOUNDS_LAYER)
const GUARD_BACK := 0.35     # m past the ridge the guard starts: a grown player can stand square on the ridge, no farther
const GUARD_UP := 9.0        # m over the ridge: more than Holy Leap clears off the tallest chimney (a first guess)
const SLIVER := 0.3          # m: the least a bent row's solids are cut into
const GUARD_TOP := 1.35      # its top's slope (53 degrees, down toward the map)


class Row:
	var lofts := []
	var guard := []
	var core := []       # [from x, to x, its front, how far back, how high]: what every house of the row has at least

	# One house's block. All of them share a core in one piece: where two blocks only touch, a body pushed at the seam sank in.
	func block(xa: float, xb: float, tall: float, zf: float, zb: float) -> void:
		box(xa, xb, 0.0, tall, zf, zb)
		core = [xa, xb, zf, zb, tall] if core.is_empty() else [minf(core[0], xa), maxf(core[1], xb), zf, minf(core[3], zb), minf(core[4], tall)]

	# `a` at `xa` and `b` at `xb`: the same number of corners (z, y), going the same way round.
	func loft(xa: float, a: Array, xb: float, b: Array) -> void:
		lofts.append(_points(xa, a, xb, b))

	func prism(xa: float, xb: float, outline: Array) -> void:
		loft(xa, outline, xb, outline)

	func box(xa: float, xb: float, y0: float, y1: float, z0: float, z1: float) -> void:
		prism(xa, xb, [Vector2(z0, y0), Vector2(z0, y1), Vector2(z1, y1), Vector2(z1, y0)])

	# Over one house's far slope: `zf` its front, `ridge` where its ridge runs (z) and how high, `foot` a little under its eaves.
	func keep_in(xa: float, xb: float, zf: float, ridge: Vector2, foot: float) -> void:
		var z := maxf(ridge.x - GUARD_BACK, zf + 0.1)
		var top := ridge.y + GUARD_UP
		var o := [Vector2(zf, foot), Vector2(zf, top + (z - zf) * GUARD_TOP), Vector2(z, top), Vector2(z, foot)]
		guard.append(_points(xa, o, xb, o))

	static func _points(xa: float, a: Array, xb: float, b: Array) -> PackedVector3Array:
		var out := PackedVector3Array()
		for v: Vector2 in a:
			out.append(Vector3(xa, v.y, v.x))
		for v: Vector2 in b:
			out.append(Vector3(xb, v.y, v.x))
		return out

	func entry(turn: Basis) -> Array:
		if not core.is_empty():
			box(core[0], core[1], 0.0, core[4] - 0.01, core[2], core[3] - 0.01)
		var t := Transform3D(turn, Vector3.ZERO)
		return ["solid", lofts.map(func(p: PackedVector3Array) -> PackedVector3Array: return t * p), guard.map(func(p: PackedVector3Array) -> PackedVector3Array: return t * p)]


# Both slopes of a side-on roof as one outline: `wall` = (its front, its back), `eaves` and `ridge` heights to the roof's top, `lip`
# the back edge's top corner, and the one under it. The far slope is filled in level under the guard, so there is no trench there.
static func roof(zf: float, eaves: float, zm: float, ridge: float, half: float, lip: Vector2, under: Vector2) -> Array:
	return [Vector2(zf, eaves), Vector2(maxf(zm - GUARD_BACK - 0.6, zf + 0.02), ridge), Vector2(zm + half, ridge), lip, under]


# The parts of a row just built (or bent): its lofts become shapes, once for every copy of it.
static func shape(parts: Array, secs := []) -> void:
	var e: Array = parts[-1]
	var w = null if secs.is_empty() else RunBend.Warp.new(secs)
	parts[-1] = ["solid", _shapes(e[1], w), _shapes(e[2], w)]


static func _shapes(lofts: Array, w) -> Array:
	var out := []
	for p: PackedVector3Array in lofts:
		if w == null:
			out.append(_shape(p))
			continue
		var n := p.size() / 2
		var xa := p[0].x
		var xb := p[n].x
		var at := [xa]
		for s: float in w.s:      # (never a sliver: a body pressed into one is let out sideways, and through)
			if s > xa + SLIVER and s < xb - SLIVER:
				at.append(s)
		at.append(xb)
		for i in at.size() - 1:
			var q := PackedVector3Array()
			for x: float in [at[i], at[i + 1]]:
				for k in n:
					var v := p[k].lerp(p[n + k], (x - xa) / maxf(xb - xa, 0.0001))
					var g: Vector2 = w.at(w.seg(x), x, v.z)      # (a line of its own, the same from both sides)
					q.append(Vector3(g.x, v.y, g.y))
			out.append(_shape(q))
	return out


# [the shape, where its middle is]
static func _shape(p: PackedVector3Array) -> Array:
	var b := AABB(p[0], Vector3.ZERO)
	for v in p:
		b = b.expand(v)
	if p.size() == 8 and Array(p).all(func(v: Vector3) -> bool: return range(3).all(func(i: int) -> bool: return minf(absf(v[i] - b.position[i]), absf(v[i] - b.end[i])) < 0.0005)):
		var box := BoxShape3D.new()
		box.size = b.size
		return [box, b.get_center()]
	return [_level(p) if _is_level(p) else _shell(p), Vector3.ZERO]


# Upright with a level top?
static func _is_level(p: PackedVector3Array) -> bool:
	var n := p.size() / 2
	return n == 4 and range(4).all(func(i: int) -> bool: return absf(p[i].y - p[n + i].y) < 0.0005) and absf(p[1].y - p[2].y) < 0.0005 and absf(p[0].y - p[3].y) < 0.0005


static func _level(p: PackedVector3Array) -> ConvexPolygonShape3D:
	var c := ConvexPolygonShape3D.new()
	c.points = p
	return c


# Anything with a slope: the same outline as a closed skin of a dozen triangles. Not a convex shape: against a tilted one of
# those a cylinder (what a barrel or a lamp is to the engine) is held fast in every corner, and can't even jump.
static func _shell(p: PackedVector3Array) -> ConcavePolygonShape3D:
	var n := p.size() / 2
	var f := PackedVector3Array()
	for i in n:
		var j := (i + 1) % n
		f.append_array([p[i], p[j], p[n + j], p[i], p[n + j], p[n + i]])
	for i in range(1, n - 1):
		f.append_array([p[0], p[i], p[i + 1], p[n], p[n + i + 1], p[n + i]])
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	return s


# Hangs a row's solids on it, and gives back the parts there are to draw.
static func fill(root: Node3D, body: StaticBody3D, parts: Array) -> Array:
	var e: Array = parts[-1]
	var guard := StaticBody3D.new()
	guard.name = "Guard"
	guard.collision_layer = GUARD_LAYER
	guard.collision_mask = 0
	root.add_child(guard)
	for i in 2:
		for s: Array in e[1 + i]:
			var cs := CollisionShape3D.new()
			cs.shape = s[0]
			cs.position = s[1]
			(body if i == 0 else guard).add_child(cs)
	return parts.slice(0, -1)


# On hilly land (drape.gd): every corner goes up or down with the land under it, as the drawn ones do. `by`: a point of the
# piece -> how far.
static func lift(root: Node3D, by: Callable) -> void:
	for n in ["Body", "Guard"]:
		for cs: CollisionShape3D in root.get_node(n).get_children():
			var p := PackedVector3Array()
			if cs.shape is BoxShape3D:
				var h: Vector3 = (cs.shape as BoxShape3D).size * 0.5
				for i in 8:
					p.append(cs.position + Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
			else:
				p = cs.shape.points if cs.shape is ConvexPolygonShape3D else (cs.shape as ConcavePolygonShape3D).get_faces()
			for i in p.size():
				p[i] += by.call(p[i])
			if cs.shape is ConcavePolygonShape3D:
				var s := cs.shape.duplicate() as ConcavePolygonShape3D   # (shared by every copy of the row)
				s.set_faces(p)
				cs.shape = s
				continue
			cs.shape = _level(p)
			cs.position = Vector3.ZERO
