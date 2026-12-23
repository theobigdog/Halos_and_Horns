# What you bump into and stand on in a row of house backs or cottage backs (Dec 22: "solids to match the houses"; until then the
# whole row was one box, so nobody could get onto a roof and a player beside a low house stood against thin air).
#
# world_border.gd `_houses` and border_cottages.gd `_cottage` say what is solid while they draw it, off the very same dice: the
# block of each house, its roof, chimney, extension or lean-to, dormers and what stands in the yard. So the solid is the drawn
# row's own, the same on every graphics setting (Low throws the same dice). A run-down row stands a little farther back, sags and
# has its rubbish out: its solid is its own too.
#
# Each solid is a "loft": the same outline (z, y) at two places along the run, 2n points in all, always convex. A bent or mitered
# row cuts every loft on the lines run_bend.gd cuts the drawn one on, so the two match there as well. Straight upright ones become
# boxes, the rest convex shapes: three or four a house, never a mesh.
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
const GUARD_TOP := 1.35      # its top's slope (53 degrees, down toward the map)


class Row:
	var lofts := []
	var guard := []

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
		var t := Transform3D(turn, Vector3.ZERO)
		return ["solid", lofts.map(func(p: PackedVector3Array) -> PackedVector3Array: return t * p), guard.map(func(p: PackedVector3Array) -> PackedVector3Array: return t * p)]


# Both slopes of a side-on roof as one outline: `wall` = (its front, its back), `eaves` and `ridge` heights to the roof's top, `lip`
# the back edge's top corner, and the one under it. The far slope is filled in as far as the guard, so there is no trench there.
static func roof(zf: float, eaves: float, zm: float, ridge: float, half: float, lip: Vector2, under: Vector2) -> Array:
	return [Vector2(zf, eaves), Vector2(maxf(zm - GUARD_BACK, zf + 0.02), ridge), Vector2(zm + half, ridge), lip, under]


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
		for s: float in w.s:
			if s > xa + 0.005 and s < xb - 0.005:
				at.append(s)
		at.append(xb)
		for i in at.size() - 1:
			var seg: int = w.seg((at[i] + at[i + 1]) * 0.5)
			var q := PackedVector3Array()
			for x: float in [at[i], at[i + 1]]:
				for k in n:
					var v := p[k].lerp(p[n + k], (x - xa) / maxf(xb - xa, 0.0001))
					var g: Vector2 = w.at(seg, x, v.z)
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
	var c := ConvexPolygonShape3D.new()
	c.points = p
	return [c, Vector3.ZERO]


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
				p = (cs.shape as ConvexPolygonShape3D).points
			for i in p.size():
				p[i] += by.call(p[i])
			var c := ConvexPolygonShape3D.new()
			c.points = p
			cs.shape = c
			cs.position = Vector3.ZERO
