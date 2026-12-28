# Where everybody starts a round: each their own free spot round their team's start.
#
# There were 8 starts, a fixed pattern, and players took them in one count over both teams: with 14 or more, two demons could
# be put in one spot (Dec 24), and any of the 8 could be inside a wall or a barrel. Now the ground round the start is walked
# once for each map, as a body of that team's size walks it (unstick.gd `_step`): out from the start over whatever floor it can
# reach, so never through a wall nor onto a roof. Kept: what stands on the ground, inside the map, clear of its pieces, its
# placed props, portals and pads, and far enough from the spots before it. The old 8 come first wherever they are free.
#
# Never by who stands where: a spot that kept clear of a disguised demon, or was given up because of one, would tell of them.
# (net_game.start_round leaves out what the round's scattered props will cover. Nobody hides yet then.)
extends RefCounted

const Unstick = preload("res://scripts/unstick.gd")
const Bodies = preload("res://scripts/bodies.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const DeepWater = preload("res://scripts/water_deep.gd")
const MapDeal = preload("res://scripts/map_deal.gd")

# (first guesses)
const WIDE_STEP := 1.5    # m: a step of the first walk (where the old starts were: a spot to a step, and quick)...
const STEP := 0.75        # ...and of the one after it, where that doesn't find enough: up stairs, between things
const APART := 1.4        # m between two middles, where there is room for that (at least 2 bodies and a bit)
const TIGHT := [1.0, 0.75]   # ...and in a room too small for it
const LEAST := 17         # spots there have to be: the largest lobby (a host and 16 more)
const ENOUGH := 26        # ...and to look for: the round's scatter may cover some
const CELLS := 700        # looked at before it makes do with what it has
const FAR := 16.0         # m: nobody starts further out than this
const OLD := [Vector2(0, 0), Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5), Vector2(1.5, 1.5), Vector2(-1.5, 1.5), Vector2(1.5, -1.5)]


# All the spots for a team, the best first: at least one, LEAST or more wherever the map has room for them.
static func find(main: Node, role: String) -> Array[Vector3]:
	var base: Vector3 = main.ANGEL_SPAWN if role == "angel" else main.DEMON_SPAWN
	var inside: Vector2 = main.EDGE.pull_in(Vector2(base.x, base.z), 0.5)   # (a start by the edge: nobody begins in the wall or past it)
	base = Vector3(inside.x, base.y, inside.y)
	var space: PhysicsDirectSpaceState3D = main.get_viewport().find_world_3d().direct_space_state
	var body := Bodies.make_shape(role)
	var rel := Transform3D(Basis(), Vector3(0.0, body.height * 0.5, 0.0))
	var keep_off := _keep_off(main, base)
	var deepest := maxf(main.KNEE_DEEP, DeepWater.depth_at(main.get_tree(), base) + 0.3)   # (nobody starts in over their knees, unless the start itself is in deep water)
	var doors := []
	for d in main.get_tree().get_nodes_in_group("door"):
		for leaf in d.leaves:
			doors.append((leaf[0] as CollisionObject3D).get_rid())
	var most: Array[Vector3] = []
	for look: Array in [[WIDE_STEP, [], [APART]], [STEP, [], [APART] + TIGHT], [STEP, doors, [APART] + TIGHT]]:   # (last through the doors too: a start in a small room)
		if look[1].is_empty() and is_same(look[1], doors):
			break
		var ground := _walk(main, space, body, rel, base, look[0], look[1], keep_off, deepest)
		for gap: float in look[2]:
			var out := _pick(ground, maxf(gap, body.radius * 2.0 + 0.1))
			if out.size() > most.size():
				most = out
			if most.size() >= (LEAST if look[0] == STEP else ENOUGH):
				return most
	if most.is_empty():
		most.append(base)
	return most


# The good spots on the floor that can be walked to from the start: how far out (x, z) -> where the feet are.
static func _walk(main: Node, space: PhysicsDirectSpaceState3D, body: Shape3D, rel: Transform3D, base: Vector3, step: float, skip: Array, keep_off: Array, deepest: float) -> Dictionary:
	var first := base
	if not Unstick.fits(space, body, rel, base, skip):
		var to = Unstick.way_out(space, body, rel, base, skip, main.EDGE)
		if to == null:
			return {}
		first = to
	else:
		first = _drop(space, body, rel, base, skip)
	var found := {}
	var seen := {Vector2i.ZERO: true}
	var line := [[Vector2i.ZERO, first]]
	var looked := 0
	var want := ENOUGH * (1 if step >= APART else 5)   # (4 places to a spot, and some)
	while looked < line.size() and looked < CELLS and found.size() < want:
		var at: Vector2i = line[looked][0]
		var feet: Vector3 = line[looked][1]
		looked += 1
		if _good(main, space, body, rel, feet, skip, keep_off, deepest):
			found[Vector2(at) * step] = feet
		for way: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next := at + way
			if seen.has(next):
				continue
			if Vector2(next).length() * step > FAR:
				continue
			var to = Unstick._step(space, body, rel, feet, Vector3(way.x, 0.0, way.y) * step, skip)
			if to == null or not main.EDGE.within(to.x, to.z, 0.5) or main.lost_at(to):
				continue
			if step > STEP and not _nothing_between(space, body, rel, feet, to, skip):
				continue
			seen[next] = true
			line.append([next, to])
	return found


# (a long step can slip through a wall where two of its pieces meet: nothing solid half way, nor to either side of the line)
static func _nothing_between(space: PhysicsDirectSpaceState3D, body: CapsuleShape3D, rel: Transform3D, from: Vector3, to: Vector3, skip: Array) -> bool:
	var high := Vector3.UP * (maxf(from.y, to.y) + 0.1)
	var a := Vector3(from.x, 0.0, from.z) + high
	var b := Vector3(to.x, 0.0, to.z) + high
	if not Unstick.fits(space, body, rel, (a + b) * 0.5, skip):
		return false
	var side := (b - a).cross(Vector3.UP).normalized() * body.radius * 0.8
	for off: Vector3 in [side, -side]:
		if not Unstick.clear_line(space, a + rel.origin + off, b + rel.origin + off, skip):
			return false
	return true


# Down onto the floor from a start that hangs in the air.
static func _drop(space: PhysicsDirectSpaceState3D, body: Shape3D, rel: Transform3D, feet: Vector3, skip: Array) -> Vector3:
	var q := Unstick._query(body, rel, feet, skip)
	q.motion = Vector3.DOWN * 40.0
	var f: float = space.cast_motion(q)[0]
	return feet if f >= 1.0 else feet + q.motion * f


# What to keep clear of, round about: [where, how far from its middle, how high]
static func _keep_off(main: Node, base: Vector3) -> Array:
	var out := []
	var most := {}   # (props dealt anew each round, map_deal.gd: a group -> how wide and how high the largest of it are)
	for pp: Array in main.PLACED_PROPS:
		if pp.size() > MapDeal.AT and PropLib.TYPES.has(pp[0]):
			var was: Vector2 = most.get(pp[MapDeal.AT][0], Vector2.ZERO)
			most[pp[MapDeal.AT][0]] = was.max(Vector2(PropLib.half_width(pp[0]), PropLib.height(pp[0])))
	for pp: Array in main.PLACED_PROPS:
		if pp.size() > MapDeal.AT and most.has(pp[MapDeal.AT][0]):   # (any of its group may lie here, as far off as it may stray: the starts are found once, for every round)
			var m: Vector2 = most[pp[MapDeal.AT][0]]
			out.append([pp[1], m.x + float(pp[MapDeal.AT][1]), m.y])
		elif PropLib.TYPES.has(pp[0]):
			out.append([pp[1], PropLib.half_width(pp[0]), PropLib.height(pp[0])])
	for g: Dictionary in main.PORTALS:
		out.append([(g["xf"] as Transform3D).origin + Vector3.DOWN * float(g["r"]), float(g["r"]), float(g["r"]) * 2.0])
	for list: Array in [main.BOUNCIES, main.ONE_USE_BOUNCIES, main.SUPER_BOUNCIES]:
		for at: Vector3 in list:
			out.append([at, 0.9, 1.0])
	return out.filter(func(k: Array) -> bool: return Vector2(k[0].x - base.x, k[0].z - base.z).length() < FAR + float(k[1]) + 1.0)


static func _good(main: Node, space: PhysicsDirectSpaceState3D, body: CapsuleShape3D, rel: Transform3D, feet: Vector3, skip: Array, keep_off: Array, deepest: float) -> bool:
	if not Unstick.fits(space, body, rel, feet, skip):
		return false
	if DeepWater.depth_at(main.get_tree(), feet) > deepest:
		return false
	# ground right under it (not half over a ledge, nor on the way down from one), and dry
	var down := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.5, feet + Vector3.DOWN * 0.35, Unstick.MASK, skip)
	if space.intersect_ray(down).is_empty() or main.stand_height(Vector2(feet.x, feet.z), feet.y) > feet.y + 0.03:
		return false
	for k: Array in keep_off:
		var at: Vector3 = k[0]
		if Vector2(at.x - feet.x, at.z - feet.z).length() < float(k[1]) + body.radius + 0.1 and at.y < feet.y + body.height and at.y + float(k[2]) > feet.y:
			return false
	return true


# The old starts first, then by how far they are from the start; none within `gap` of another.
static func _pick(found: Dictionary, gap: float) -> Array[Vector3]:
	var cells := found.keys()
	cells.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		var ia := OLD.find(a)
		var ib := OLD.find(b)
		if ia >= 0 or ib >= 0:
			return ib < 0 or (ia >= 0 and ia < ib)
		var da := a.length_squared()
		var db := b.length_squared()
		return da < db or (da == db and (a.x < b.x or (a.x == b.x and a.y < b.y))))
	var out: Array[Vector3] = []
	for c: Vector2 in cells:
		var feet: Vector3 = found[c]
		if clear_of(feet, out, gap):
			out.append(feet + Vector3.UP * 0.06)   # (as a start piece stands: it comes down onto the floor)
			if out.size() >= ENOUGH:
				break
	return out


static func clear_of(at: Vector3, taken: Array, gap: float) -> bool:
	for t: Vector3 in taken:
		if Vector2(at.x - t.x, at.z - t.z).length() < gap - 0.001 and absf(at.y - t.y) < 2.5:
			return false
	return true


# A spot for each of these teams (["angel", "demon", ...]), all different, none where the round's scattered props will be
# (`covered`: [[where (flat), how wide], ...]).
static func deal(main: Node, roles: Array, covered: Array) -> Array[Vector3]:
	var taken: Array[Vector3] = []
	var out: Array[Vector3] = []
	var spots := {}
	var next := {}
	for role: String in roles:
		if not spots.has(role):
			var wide := Bodies.BODY_RADIUS * Bodies.scale_for(role)
			var all: Array[Vector3] = main.start_spots(role)
			var free := all.filter(func(s: Vector3) -> bool: return not covered.any(func(c: Array) -> bool:
					return Vector2(s.x, s.z).distance_to(c[0]) < float(c[1]) + wide))
			spots[role] = free + all.filter(func(s: Vector3) -> bool: return not s in free)   # (a covered one before a shared one)
			next[role] = 0
		var list: Array = spots[role]
		var at: Vector3 = list[int(next[role]) % list.size()]
		for i in list.size():
			var s: Vector3 = list[(int(next[role]) + i) % list.size()]
			if clear_of(s, taken, 0.7):
				at = s
				next[role] = int(next[role]) + i
				break
		next[role] = int(next[role]) + 1
		taken.append(at)
		out.append(at)
	return out
