# What you bump into and stand on in a row of house backs or cottage backs (Dec 22: the shape of the houses; until then the
# whole row was one box, so nobody could get onto a roof and a player beside a low house stood against thin air).
#
# world_border.gd `_houses` and border_cottages.gd `_cottage` say what is solid while they draw it, off the very same dice: the
# block of each house, its roof, chimney, extension or lean-to, dormers and what stands in the yard. So the solid is the drawn
# row's own, the same on every graphics setting (Low throws the same dice). A run-down row stands a little farther back, sags and
# has its rubbish out: its solid is its own too.
#
# Each solid is a "loft": the same outline (z, y) at two places along the run, 2n points in all, always convex. A bent or mitered
# row cuts every loft on the lines run_bend.gd cuts the drawn one on, so the two match there as well. Upright level ones become
# boxes; a sloping or bent one is ONE closed skin of a dozen triangles or a few more, however many lines it crosses (cut into a
# shape a line, a body pushed at a seam sank in between two of them, and came out behind the row).
#
# The guard: from the ridge outward, and GUARD_UP over it, an invisible wall on the layer the map's own walls are on (it stops
# bodies; shots, throws and the camera go through). The back half of every roof, the ridge and the chimneys are yours; the far
# slope, which looks out of the map, isn't, so nobody drops down behind the row. Its top is too steep to stand on. It is only
# there where the row is the map's border (`Guard`): over a street of houses inside the map people fly as they always could.
#
# The parts of a row (GroundBlock._edge_cache) end with an entry that is no mesh: ["solid", lofts, guard lofts, the core], and,
# once `shape` has been over it, ["solid", [[Shape3D, where], ...], the guard's]. `fill` hangs those on the piece.
extends RefCounted

const RunBend = preload("res://scripts/run_bend.gd")
const Crowns = preload("res://scripts/tree_crowns.gd")

const KINDS := ["border_houses", "border_cottages"]
const GUARD_LAYER := 2       # (main.gd BOUNDS_LAYER)
const GUARD_BACK := 0.35     # m past the ridge the guard starts: a grown player can stand square on the ridge, no farther
const GUARD_UP := 9.0        # m over the ridge: more than Holy Leap clears off the tallest chimney (a first guess)
const SLIVER := 0.3          # m: the least a bent row's solids are cut into
const GUARD_TOP := 1.35      # its top's slope (53 degrees, down toward the map)
const BORDER := 5.0          # m: a house whose far side is no further than this inside the map's line stands at its border (a first guess)
const LENGTH := 1.0          # m: how often an edging's solid is set on hilly land
const UNDER := 0.05          # m under a skin its filling starts
const FOOT := 2.0            # m further down it goes: a thick border lies straight across a dip in the land, with room under it for a small prop


# The wall over the far slopes. Each house's part of it is only there if the house stands at the map's line (main.gd EDGE) with
# its far side turned out of the map. With no map round it (a test, a picture): all of it.
class Guard extends StaticBody3D:
	func _enter_tree() -> void:
		var up := get_parent()
		while up != null and not up.get("EDGE") is RefCounted:
			up = up.get_parent()
		if up == null:
			return
		var edge: RefCounted = up.get("EDGE")
		for cs: CollisionShape3D in get_children():
			var far: Vector3 = global_transform * (cs.get_meta("far") as Vector3)      # (the foot of its far side, and of the ridge)
			var near: Vector3 = global_transform * (cs.get_meta("near") as Vector3)
			var past: float = edge.past(far.x, far.z)
			cs.disabled = past < -BORDER or past - edge.past(near.x, near.z) < 0.3 * Vector2(far.x - near.x, far.z - near.z).length()


class Row:
	var lofts := []
	var guard := []
	var core := []       # [from x, to x, its front, how far back, how high]: what every house of the row has at least
	var ends := []       # (each house's own ends, x)

	# One house's block. All of them share a core in one piece: where two blocks only touch, a body pushed at the seam sank in.
	func block(xa: float, xb: float, tall: float, zf: float, zb: float) -> void:
		box(xa, xb, 0.0, tall, zf, zb)
		core = [xa, xb, zf, zb, tall] if core.is_empty() else [minf(core[0], xa), maxf(core[1], xb), zf, minf(core[3], zb), minf(core[4], tall)]
		for x: float in [xa, xb]:
			if ends.all(func(e: float) -> bool: return absf(e - x) > 0.01):
				ends.append(x)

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
		var c := PackedVector3Array()      # (an outline of it at every house's end: on hills it bends where they do)
		if not core.is_empty():
			ends.sort()
			for x: float in ends:
				c.append_array([Vector3(x, 0.0, core[2]), Vector3(x, core[4] - 0.01, core[2]), Vector3(x, core[4] - 0.01, core[3] - 0.01), Vector3(x, 0.0, core[3] - 0.01)])
		var t := Transform3D(turn, Vector3.ZERO)
		return ["solid", lofts.map(func(p: PackedVector3Array) -> PackedVector3Array: return t * p), guard.map(func(p: PackedVector3Array) -> PackedVector3Array: return t * p), t * c]


# Both slopes of a side-on roof as one outline: `wall` = (its front, its back), `eaves` and `ridge` heights to the roof's top, `lip`
# the back edge's top corner, and the one under it. The far slope is filled in level under the guard, so there is no trench there.
static func roof(zf: float, eaves: float, zm: float, ridge: float, half: float, lip: Vector2, under: Vector2) -> Array:
	return [Vector2(zf, eaves), Vector2(maxf(zm - GUARD_BACK - 0.6, zf + 0.02), ridge), Vector2(zm + half, ridge), lip, under]


# The parts of a row just built (or bent): its lofts become shapes, once for every copy of it.
static func shape(parts: Array, secs := []) -> void:
	var e: Array = parts[-1]
	var w = null if secs.is_empty() else RunBend.Warp.new(secs)
	parts[-1] = ["solid", _shapes(e[1], w), _shapes(e[2], w)]
	for i in e[2].size():
		var p: PackedVector3Array = e[2][i]
		var ends := [(p[0] + p[4]) * 0.5, (p[3] + p[7]) * 0.5]
		(parts[-1][2][i] as Array).append_array(ends if w == null else ends.map(func(v: Vector3) -> Vector3: return w.p3(v)))
	var c: PackedVector3Array = e[3]
	if c.is_empty():
		return
	var core: Array = _shapes([c.slice(0, 4) + c.slice(-4)], w)[0]
	core.append(c if w == null else _bent(c, 4, w, c))      # (what `lift` makes it from on hills)
	parts[-1][1].append(core)


static func _shapes(lofts: Array, w) -> Array:
	var out := []
	for p: PackedVector3Array in lofts:
		if w == null:
			out.append(_shape(p))
			continue
		var n := p.size() / 2
		out.append([_skin(_bent(p, n, w), n), Vector3.ZERO])
	return out


# The outlines of a loft from its first `n` corners to its last, bent: one at every line it crosses (and at those in `more`).
static func _bent(p: PackedVector3Array, n: int, w, more := PackedVector3Array()) -> PackedVector3Array:
	var xa := p[0].x
	var xb := p[-1].x
	var at := [xa]
	for s: float in w.s:      # (never a sliver: a body pressed into one is let out sideways, and through)
		if s > xa + SLIVER and s < xb - SLIVER:
			at.append(s)
	at.append(xb)
	for i in range(0, more.size(), n):
		if at.all(func(s: float) -> bool: return absf(s - more[i].x) > SLIVER):
			at.append(more[i].x)
	at.sort()
	var q := PackedVector3Array()
	for x: float in at:
		for k in n:
			var v := p[k].lerp(p[p.size() - n + k], (x - xa) / maxf(xb - xa, 0.0001))
			var g: Vector2 = w.at(w.seg(x), x, v.z)
			q.append(Vector3(g.x, v.y, g.y))
	return q


# [the shape, where its middle is]
static func _shape(p: PackedVector3Array) -> Array:
	var b := AABB(p[0], Vector3.ZERO)
	for v in p:
		b = b.expand(v)
	if p.size() == 8 and Array(p).all(func(v: Vector3) -> bool: return range(3).all(func(i: int) -> bool: return minf(absf(v[i] - b.position[i]), absf(v[i] - b.end[i])) < 0.0005)):
		var box := BoxShape3D.new()
		box.size = b.size
		return [box, b.get_center()]
	return [_skin(p, p.size() / 2), Vector3.ZERO]


# Outlines of `n` corners one after another along the run, as one closed skin. Not a convex shape: against a tilted one of
# those a cylinder (what a barrel or a lamp is to the engine) is held fast in every corner, and can't even jump.
static func _skin(p: PackedVector3Array, n: int) -> ConcavePolygonShape3D:
	var f := PackedVector3Array()
	var z := p.size() - n
	for a in range(0, z, n):
		for i in n:
			var j := (i + 1) % n
			f.append_array([p[a + i], p[a + j], p[a + n + j], p[a + i], p[a + n + j], p[a + n + i]])
	for i in range(1, n - 1):
		f.append_array([p[0], p[i], p[i + 1], p[z], p[z + i + 1], p[z + i]])
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true      # (solid from both sides: from outside only, a walk trial had ten times the jams)
	s.set_faces(f)
	return s


# What fills a skin of outlines of 4 corners (foot, top, top, foot): a skin alone is hollow, and a body that ended up in one touched
# nothing, so unstick.gd never knew (its rays run along a long border and meet no end, or meet a slope). In blocks, and just under
# the skin: nobody outside ever touches one, or a tilted one would hold a cylinder fast.
static func _filling(p: PackedVector3Array) -> Array:
	var out := []
	for i in range(0, p.size() - 4, 4):
		var o := p.slice(i, i + 8)
		var along := (o[4] + o[7] - o[0] - o[3]) * 0.5
		if along.length() < 0.01 or o[1].y - o[0].y < UNDER * 4.0:
			continue
		var end := along.normalized() * minf(UNDER, along.length() * 0.25)
		if i == 0:
			for k in 4:
				o[k] += end
		if i == p.size() - 8:
			for k in 4:
				o[4 + k] -= end
		var down := UNDER + absf(o[1].y + o[6].y - o[2].y - o[5].y) * 0.5      # (a top that twists bulges when it's a block's)
		for k: int in [0, 4]:
			var across := Vector3(o[k + 3].x - o[k].x, 0.0, o[k + 3].z - o[k].z)
			if across.length() < UNDER * 4.0:
				return []
			across = across.normalized() * UNDER
			for side: Array in [[k, across - Vector3.UP * FOOT], [k + 1, across - Vector3.UP * down], [k + 2, -across - Vector3.UP * down], [k + 3, -across - Vector3.UP * FOOT]]:
				o[side[0]] += side[1]
		var b := ConvexPolygonShape3D.new()
		b.points = o
		out.append(b)
	return out


static func _fill_up(body: Node, p: PackedVector3Array) -> void:
	for s: Shape3D in _filling(p):
		var cs := CollisionShape3D.new()
		cs.shape = s
		cs.set_meta("filling", true)
		body.add_child(cs)


# Hangs a row's solids on it, and gives back the parts there are to draw.
static func fill(root: Node3D, body: StaticBody3D, parts: Array) -> Array:
	var e: Array = parts[-1]
	var guard := Guard.new()
	guard.name = "Guard"
	guard.collision_layer = GUARD_LAYER
	guard.collision_mask = 0
	root.add_child(guard)
	for i in 2:
		for s: Array in e[1 + i]:
			var cs := CollisionShape3D.new()
			cs.shape = s[0]
			cs.position = s[1]
			if i == 1:
				cs.set_meta("far", s[2])
				cs.set_meta("near", s[3])
			elif s.size() > 2:
				cs.set_meta("lie", s[2])
			(body if i == 0 else guard).add_child(cs)
			if cs.has_meta("lie") and cs.shape is ConcavePolygonShape3D:
				_fill_up(body, s[2])
	return parts.slice(0, -1)


# The tree line (border_trees): a solid wall of trunks and undergrowth up to here, and over it the crowns, solid as they are drawn (one
# box to the top of the tallest tree until Dec 24: you stood up to 6 m over the leaves). The crowns reach down to it, so
# there is no hollow in the leaves to stand in unseen.
static func under_crowns(tall: float) -> float:
	return minf(Crowns.LOW + 0.3, tall)


# Hangs those crowns on it (the parts end with ["crowns", their leaf clumps]), and gives back the parts there are to draw.
static func crowns(body: StaticBody3D, parts: Array, bent: Array) -> Array:
	var e: Array = parts[-1]
	if e.size() < 3:      # (once for every copy of it)
		var w = null if bent.is_empty() else RunBend.Warp.new(bent)
		var spots := []
		for s: Array in e[1]:
			if (s[0] as Vector3).y + float(s[2]) > Crowns.LOW + 0.4:
				spots.append([s[0] if w == null else w.p3(s[0]), s[1], s[2]])
		e.append(Crowns.shell(spots, Crowns.GAP, true))
	if e[2] != null:
		var cs := CollisionShape3D.new()
		cs.name = "Crown"
		cs.shape = e[2]
		body.add_child(cs)
	return parts.slice(0, -1)


# Any other edging or border on hilly land (drape.gd): one closed skin with an outline every LENGTH m of its run, each lying on
# the land under it, and filled (_fill_up): a skin has no inside.
static func lie(root: Node3D, by: Callable) -> void:
	var how: Array = root.get_meta("run")
	var size: Vector3 = how[0]
	var secs: Array = how[1]
	var along_x := not secs.is_empty() or size.x >= size.z
	var h := (size.z if along_x else size.x) * 0.5
	if secs.is_empty():
		secs = RunBend.sections(size.x if along_x else size.z, h * 2.0)
	var turn := Basis() if along_x else Basis(Vector3.UP, PI / 2.0)
	var w := RunBend.Warp.new(secs)
	var p := PackedVector3Array()
	for i in secs.size() - 1:
		var n := maxi(1, ceili((w.s[i + 1] - w.s[i]) / LENGTH - 0.001))
		for j in n + int(i == secs.size() - 2):
			var x := lerpf(w.s[i], w.s[i + 1], float(j) / n)
			for c: Vector2 in [Vector2(-h, 0), Vector2(-h, size.y), Vector2(h, size.y), Vector2(h, 0)]:
				var g := w.at(i, x, c.x)
				var v := turn * Vector3(g.x, c.y, g.y)
				p.append(v + by.call(v))
	var body := root.get_node("Body")
	for c in body.get_children():
		if c.name != "Crown":
			c.free()
			continue
		var up := (c.shape as ConcavePolygonShape3D).get_faces()      # (the tree line's crowns: each point goes up or down with the land under it)
		for i in up.size():
			up[i] += by.call(up[i])
		c.shape = ConcavePolygonShape3D.new()      # (a new one: the old is shared by every copy of the row)
		c.shape.backface_collision = true
		c.shape.set_faces(up)
	var cs := CollisionShape3D.new()
	cs.shape = _skin(p, 4)
	body.add_child(cs)
	_fill_up(body, p)


# A row of houses on hilly land (drape.gd): every corner goes up or down with the land under it, as the drawn ones do. `by`: a point of the
# piece -> how far.
static func lift(root: Node3D, by: Callable) -> void:
	for n in ["Body", "Guard"]:
		for cs: CollisionShape3D in root.get_node(n).get_children():
			if cs.has_meta("filling"):
				cs.free()
				continue
			var s := ConcavePolygonShape3D.new()   # (a new one: the old is shared by every copy of the row)
			s.backface_collision = true
			var p := PackedVector3Array()
			if cs.has_meta("lie"):      # (the core: by its own corners it lay straight from one end of the row to the other, over the roofs in a dip)
				p = _skin(cs.get_meta("lie"), 4).get_faces()
				var o: PackedVector3Array = cs.get_meta("lie").duplicate()
				for i in o.size():
					o[i] += by.call(o[i])
				_fill_up(root.get_node(n), o)
			elif cs.shape is BoxShape3D:
				var h: Vector3 = (cs.shape as BoxShape3D).size * 0.5
				var o := PackedVector3Array()
				for x in [-h.x, h.x]:
					for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
						o.append(cs.position + Vector3(x, c.y * h.y, c.x * h.z))
				p = _skin(o, 4).get_faces()
			else:
				p = (cs.shape as ConcavePolygonShape3D).get_faces()
			for i in p.size():
				p[i] += by.call(p[i])
			s.set_faces(p)
			cs.shape = s
			cs.position = Vector3.ZERO
