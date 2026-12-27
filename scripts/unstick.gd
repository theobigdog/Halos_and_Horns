# Shut inside something solid, and the way out (Ted, Dec 17: "As a demon, I used a portal that clipped me into the
# blacksmith building (which has no entrance/exit) and I was just stuck there").
# A walk-in building's walls are a hollow mesh, so a body that ends up INSIDE a closed one touches nothing: no overlap
# test sees it. What tells is that it can't get anywhere. `shut_in` walks the body's own collision shape (a person's
# capsule, or a disguise's box, turned the way it lies) outward over the floor from where it stands, a step at a time
# (up a stair, off a ledge), and asks whether it ever gets SHUT_ESCAPE m away. In the open it walks straight out in a
# few steps; in a room with a door it finds the door; shut in a closed room it runs out of floor.
# Used by portal.gd (is there room at the other side?), by the host (net_game._check_trapped: anyone standing still
# inside a closed structure is moved out) and by main.gd for practice rounds. Numbers are first guesses.
# There is a second way to be stuck (Dec 22): `wedged`, held fast between two solid things out in the open.
extends RefCounted

const LIFT := 0.04         # m: a shape is tried this far off the floor (so the floor itself doesn't count)
const MASK := 1 | 2        # the world, and the map's own walls and ceiling
const STEP := 0.75         # m: one step of the walk
const CLIMB := 0.7         # m: a step up it may take (a stair, a kerb)
const DROP := 1.6          # m: a step down it may take; deeper than that is a ledge (dropping off it is a way out)
const SHUT_ESCAPE := 6.0   # m from the start: got out
const SHUT_STEPS := 160    # spots looked at before giving up and calling it open (a big hall)
const BOX_REACH := 8.0     # m: rays round about that all hit one structure this near = boxed in (worth the walk)
const DIRS := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1),
		Vector3(0.7071, 0, 0.7071), Vector3(-0.7071, 0, 0.7071), Vector3(0.7071, 0, -0.7071), Vector3(-0.7071, 0, -0.7071)]


# Solid for these purposes: anything but people (players, disguised demons, cherubs) and loose props. (take_hit: the host's
# stand-ins for joined players and the practice demons, which are no CharacterBody3D.)
static func _solid(c: Object) -> bool:
	return c is PhysicsBody3D and not c is CharacterBody3D and not c.has_method("take_hit") and not (c as Node).is_in_group("prop")


static func _query(shape: Shape3D, rel: Transform3D, feet: Vector3, skip: Array) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(rel.basis, feet + rel.origin + Vector3.UP * LIFT)
	q.collision_mask = MASK
	q.exclude = skip
	return q


# The body's shape (`rel`: where it sits relative to the feet, turned as it lies) with its feet at `feet`: clear of
# everything solid?
static func fits(space: PhysicsDirectSpaceState3D, shape: Shape3D, rel: Transform3D, feet: Vector3, skip: Array = []) -> bool:
	for hit in space.intersect_shape(_query(shape, rel, feet, skip), 16):
		if _solid(hit.get("collider")):
			return false
	return true


# Is there a clear line from `from` to `to` (people and loose props don't block it)?
static func clear_line(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, skip: Array = []) -> bool:
	var ex := skip.duplicate()
	for k in 6:
		var q := PhysicsRayQueryParameters3D.create(from, to, MASK, ex)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return true
		if _solid(hit["collider"]):
			return false
		ex.append(hit["rid"])
	return false


# One step of the walk: from `feet` by `move` (flat). Where the feet end up, or null if it can't go that way.
static func _step(space: PhysicsDirectSpaceState3D, shape: Shape3D, rel: Transform3D, feet: Vector3, move: Vector3, skip: Array):
	for lift in [0.0, CLIMB]:
		var start: Vector3 = feet + Vector3.UP * lift
		if lift > 0.0 and not fits(space, shape, rel, start, skip):
			continue
		var q := _query(shape, rel, start, skip)
		q.motion = move
		if space.cast_motion(q)[0] < 0.999:
			continue
		# (a cast that starts touching a mesh's face can slip through it: the far spot must be clear too, and so must a
		# straight line between the two, or a closed room's wall was walked through)
		var mid := start + rel.origin + Vector3.UP * LIFT
		if not fits(space, shape, rel, start + move, skip) or not clear_line(space, mid, mid + move, skip):
			continue
		# (then down onto whatever is there: a stair, the floor, or nothing near: a ledge)
		var down := _query(shape, rel, start + move, skip)
		down.motion = Vector3.DOWN * (lift + DROP)
		var f: float = space.cast_motion(down)[0]
		return start + move + Vector3.DOWN * (lift + DROP) * f
	return null


# Shut in: can't walk SHUT_ESCAPE m away from `feet` (see the top). Also true if it can't move at all.
static func shut_in(space: PhysicsDirectSpaceState3D, shape: Shape3D, rel: Transform3D, feet: Vector3, skip: Array = []) -> bool:
	var seen := {_key(feet): true}
	var open := [feet]
	var looked := 0
	while not open.is_empty():
		var bi := 0   # (the furthest out first: in the open it heads straight out)
		for i in open.size():
			if _flat(open[i] - feet) > _flat(open[bi] - feet):
				bi = i
		var cur: Vector3 = open[bi]
		open.remove_at(bi)
		looked += 1
		if looked > SHUT_STEPS:
			return false
		for d: Vector3 in DIRS:
			var nxt = _step(space, shape, rel, cur, d * STEP, skip)
			if nxt == null:
				continue
			if _flat(nxt - feet) >= SHUT_ESCAPE:
				return false
			var k := _key(nxt)
			if not seen.has(k):
				seen[k] = true
				open.append(nxt)
	return true


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


static func _key(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x / STEP), roundi(p.z / STEP), roundi(p.y / 0.5))


# Rays all round (and up) from the body's middle all hit ONE solid thing nearby: the cheap first look. A body inside
# a solid's convex part (a building's core box) counts too: the middle is in it.
static func boxed(space: PhysicsDirectSpaceState3D, middle: Vector3, skip: Array = []) -> bool:
	var pq := PhysicsPointQueryParameters3D.new()
	pq.position = middle
	pq.collision_mask = MASK
	pq.exclude = skip
	for hit in space.intersect_point(pq, 8):
		if _solid(hit.get("collider")):
			return true
	var one: Object = null
	for k in 17:
		var dir := Vector3.UP if k == 16 else Vector3(cos(k * TAU / 16.0), 0.0, sin(k * TAU / 16.0))
		var q := PhysicsRayQueryParameters3D.create(middle, middle + dir * BOX_REACH, MASK, skip)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or not _solid(hit["collider"]):
			return false
		if one != null and hit["collider"] != one:
			return false
		one = hit["collider"]
	return true


# A body's shape and how it sits relative to its feet (`feet`: where the body stands), for the functions here.
# [shape, rel, height]
static func body_of(shape_node: CollisionShape3D, feet: Vector3, height: float) -> Array:
	if shape_node == null or shape_node.shape == null or not shape_node.is_inside_tree():
		return []
	return [shape_node.shape, Transform3D(shape_node.global_basis, shape_node.global_position - feet), height]


# The walk is done with a small person-shaped probe, not the body's own shape: a closed room is closed for any size,
# and a big disguise that came in through a door on its edge (player._fit_to_gaps), or a long one that had to turn to
# fit, must not look shut in where it stands now. (A body the probe can't stand in, a cup in a nook: its own shape.)
static var _probe: CapsuleShape3D
const PROBE_REL := Transform3D(Basis(), Vector3(0, 0.45, 0))


static func probe() -> CapsuleShape3D:
	if _probe == null:
		_probe = CapsuleShape3D.new()
		_probe.radius = 0.25
		_probe.height = 0.9
	return _probe


static func _walk_shut(space: PhysicsDirectSpaceState3D, shape: Shape3D, rel: Transform3D, feet: Vector3, skip: Array) -> bool:
	if fits(space, probe(), PROBE_REL, feet, skip):
		return shut_in(space, probe(), PROBE_REL, feet, skip)
	return shut_in(space, shape, rel, feet, skip)


# Trapped: boxed in, and the walk can't get out.
static func trapped(space: PhysicsDirectSpaceState3D, shape: Shape3D, rel: Transform3D, feet: Vector3, height: float, skip: Array = []) -> bool:
	return how_trapped(space, shape, rel, feet, height, skip) != FREE


# FREE, in a ROOM (a person's walk can't get out of it: sure), or in a NOOK (no room for a person where it is, and its own
# shape's coarse walk finds no way either: not sure at all). A prop on a shelf, under a table or behind a counter looks
# just like the second (Dec 20: 18 of the 773 props Ted's and his wife's maps place stand in spots that did, so a demon
# sitting there as one was "moved out" again and again): a nook only counts for somebody who is pushing to get out
# (player.trying_to_get_out).
# A shut door doesn't shut anybody in: it opens.
enum { FREE, ROOM, NOOK }
const DOORS_NEAR := 14.0


static func how_trapped(space: PhysicsDirectSpaceState3D, shape: Shape3D, rel: Transform3D, feet: Vector3, height: float, skip: Array = []) -> int:
	var open := skip.duplicate()
	var tree := Engine.get_main_loop() as SceneTree
	for d in (tree.get_nodes_in_group("door") if tree != null else []):
		if (d as Node3D).global_position.distance_to(feet) < DOORS_NEAR:
			for leaf in d.leaves:
				open.append((leaf[0] as CollisionObject3D).get_rid())
	if not boxed(space, feet + Vector3.UP * height * 0.5, open):
		return FREE
	if fits(space, probe(), PROBE_REL, feet, open):
		return ROOM if shut_in(space, probe(), PROBE_REL, feet, open) else FREE
	return NOOK if shut_in(space, shape, rel, feet, open) else FREE


# The nearest spot round about `feet` where the body stands clear and isn't shut in; null if none within 12 m.
# `edge`: the map's (main.EDGE), to stay inside it (a bent wall can have floor beyond it: Dec 22).
static func way_out(space: PhysicsDirectSpaceState3D, shape: Shape3D, rel: Transform3D, feet: Vector3, skip: Array = [], edge: RefCounted = null):
	for above in [1.0, 4.0]:   # (the floor round about first; a roof or a ledge only if there's none)
		for r in [1.5, 2.5, 3.5, 5.0, 7.0, 9.0, 12.0]:
			for k in 16:
				var a := k * TAU / 16.0
				var at: Vector3 = feet + Vector3(cos(a), 0.0, sin(a)) * r
				if edge != null and not edge.within(at.x, at.z):
					continue
				var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * above, at + Vector3.DOWN * 30.0, MASK, skip)
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					continue
				var spot: Vector3 = hit["position"] + Vector3.UP * 0.02
				if fits(space, shape, rel, spot, skip) and not _walk_shut(space, shape, rel, spot, skip):
					return spot
	return null


# ---------------------------------------------------------------- wedged

# Held fast between two solid things: a notch between two stones of a heap, a pillar and the map's wall, a roof and its
# chimney (Dec 22: an angel running about the ash island at random ended like that every 3 minutes, for good). The body
# has slid a centimetre into both, and the physics moves nothing that starts out overlapping: each pushes it into the other,
# and no key, dash or leap shifts it. `boxed` can't see that: there is open air all round.
# Nobody is moved for looking wedged. It takes somebody who has been pushing to get out for about 6 s and hasn't moved a hand's
# width meanwhile (the callers keep count), and then the body itself, tried here every way there is, can't move either.
# Somebody in their own body never counts as holding anybody: they'll walk on. A prop does, and so does a disguised demon,
# both alike: "the thing in front of me had me moved out, so it's a real one" would tell an angel something.
const WEDGE_PUSH := 5.0    # s, counted from the first second of it (player.STRUGGLE_FOR): 6 in all
const WEDGE_STILL := 0.1   # m
const WEDGE_FREE := 0.15   # m: it can move this far some way: not wedged
const SLIM := 0.04         # m: a body this much slimmer all round is mostly clear of what holds it (1 to 3 cm; 6 on a roof)
const HOP := 1.15          # m: about as high as a plain jump
const SHUT_MOST := 12      # spots found shut in before it's taken that all of them are (each look walks the whole place)


# A prop, or somebody disguised as one.
static func _is_thing(c: Object) -> bool:
	if (c as Node).is_in_group("prop"):
		return true
	for form: String in ["form", "possessed_type", "prop_type"]:   # (remote_player.gd and minion.gd, player.gd, bot_demon.gd)
		if c.get(form) is String and c.get(form) != "":
			return true
	return false


# Everything near that isn't solid (_solid), to leave out of a look: people, and with `things` props and disguises too.
static func _loose(space: PhysicsDirectSpaceState3D, middle: Vector3, reach: float, skip: Array, things: bool) -> Array[RID]:
	var out: Array[RID] = []
	out.assign(skip)
	var ball := SphereShape3D.new()
	ball.radius = reach
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform.origin = middle
	q.collision_mask = MASK
	q.exclude = out
	for hit in space.intersect_shape(q, 128):
		if not _solid(hit.get("collider")) and (things or not _is_thing(hit.get("collider"))):
			out.append(hit["rid"])
	return out


# From a shape's middle to its furthest point.
static func _girth(shape: Shape3D) -> float:
	if shape is CapsuleShape3D:
		return shape.height * 0.5
	if shape is CylinderShape3D:
		return Vector2(shape.radius, shape.height * 0.5).length()
	return shape.size.length() * 0.5 if shape is BoxShape3D else 1.0


# The same shape, `by` slimmer all round.
static func _slimmer(shape: Shape3D, by: float) -> Shape3D:
	var s: Shape3D = shape.duplicate()
	if s is CapsuleShape3D:
		s.radius = maxf(s.radius - by, 0.02)
		s.height = maxf(s.height - by * 2.0, s.radius * 2.0)
	elif s is CylinderShape3D:
		s.radius = maxf(s.radius - by, 0.02)
		s.height = maxf(s.height - by * 2.0, 0.02)
	elif s is BoxShape3D:
		s.size = (s.size - Vector3.ONE * by * 2.0).max(Vector3.ONE * 0.02)
	return s


# Can't move any way at all? Tried the way the game moves a body (the same sweep move_and_slide makes, sliding along what
# it meets): sixteen ways level, and if it stands on something the same upward, and straight up. `shape`, `rel`, `feet` as
# everywhere here.
static func wedged(world: World3D, shape: Shape3D, rel: Transform3D, feet: Vector3, skip: Array = []) -> bool:
	var mid := feet + rel.origin
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_KINEMATIC)
	PhysicsServer3D.body_set_collision_layer(body, 0)   # (nothing can feel it)
	PhysicsServer3D.body_set_collision_mask(body, MASK)
	PhysicsServer3D.body_add_shape(body, shape.get_rid(), rel)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(), feet))
	PhysicsServer3D.body_set_space(body, world.space)
	var p := PhysicsTestMotionParameters3D.new()
	p.exclude_bodies = _loose(world.direct_space_state, mid, _girth(shape) + 0.5, skip, false)
	var got := PhysicsTestMotionResult3D.new()
	var free := false
	# (up counts only from something it could jump off: hung between two edges the jump key does nothing)
	p.from = Transform3D(Basis(), feet)
	p.motion = Vector3.DOWN * 0.05
	var stands := PhysicsServer3D.body_test_motion(body, p, got) and got.get_collision_normal().y > 0.64
	for k in (33 if stands else 16):
		var dir := Vector3.UP
		if k < 32:
			dir = Vector3(cos(k * TAU / 16.0), 0.0 if k < 16 else 1.0, sin(k * TAU / 16.0)).normalized()
		var at := feet
		for step in 4:
			var left := dir * 0.1
			for slide in 4:
				p.from = Transform3D(Basis(), at)
				p.motion = left
				var hit := PhysicsServer3D.body_test_motion(body, p, got)
				at += got.get_travel()
				if not hit:
					break
				left = got.get_remainder().slide(got.get_collision_normal())
				if left.length() < 0.002:
					break
		if at.distance_to(feet) >= WEDGE_FREE:
			free = true
			break
	PhysicsServer3D.free_rid(body)
	return not free


# The first help, long before anybody is moved out (Dec 26: between two ribs of the giant rib cage): a body that has slid a few mm
# into both sides of a notch, or that a leaning rib has pressed into the floor, isn't stuck by its shape, only by the engine, which
# moves nothing that starts out held from two sides. So it is taken that hair back out, the way it is being pushed if that will do.
# A barrel on its side the engine throws up to half a metre at once into a gap narrower than itself, 4 to 7 cm into either rib: no clear
# spot that near then, so back to where it last stood clear (`clear`: where it did, the newest last; player.gd _note_clear).
# How far: Vector3.ZERO if it isn't in anything or can still back out (so not for pushing at a wall), or there is no clear spot at all.
const WRIGGLE := [0.01, 0.02, 0.03, 0.05, 0.08, 0.12]   # m, sideways (first guesses)
const WRIGGLE_UP := [0.0, 0.01, 0.03, 0.05, 0.08]       # m
const WRIGGLE_BACK := 0.03                              # m: it can't go even that far back
const CLEAR_REACH := 1.0                                # m: no further back than this to where it last stood clear (first guess)
const HAIR := Vector3(0, 0.01, 0)                       # so the floor it stands on doesn't count
const TOUCH := 0.002                                    # m: this near is touching (the engine keeps a body 1 mm off, and holds it at that as well)


# Would the body touch nothing at all, moved by `by`?
static func touches_nothing(who: PhysicsBody3D, body: CollisionShape3D, by: Vector3) -> bool:
	if body == null or body.shape == null or body.disabled:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body.shape
	q.transform = body.global_transform.translated(by)
	q.margin = TOUCH
	q.collision_mask = MASK
	q.exclude = [who.get_rid()]
	return who.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# Is it held so: in something, and unable to back out of it?
static func held(who: PhysicsBody3D, body: CollisionShape3D, way: Vector3) -> bool:
	return body != null and body.shape != null and not body.disabled and who.test_move(who.global_transform, -way.normalized() * WRIGGLE_BACK) \
			and not touches_nothing(who, body, Vector3.ZERO)


# (Up to 480 looks when there is no clear spot: player.gd asks a few times, and then no more till they have moved.)
static func wriggle(who: PhysicsBody3D, body: CollisionShape3D, way: Vector3, clear: Array[Vector3] = []) -> Vector3:
	if not held(who, body, way):
		return Vector3.ZERO
	var space := who.get_world_3d().direct_space_state
	var skip: Array = [who.get_rid()]
	var at := body.global_transform
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body.shape
	q.margin = TOUCH
	q.collision_mask = MASK
	q.exclude = skip
	var first := atan2(way.z, way.x)
	for far: float in WRIGGLE:
		for k: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8]:
			for up: float in WRIGGLE_UP:
				var by := Vector3(cos(first + k * TAU / 16.0) * far, up, sin(first + k * TAU / 16.0) * far)
				q.transform = Transform3D(at.basis, at.origin + by)
				if space.intersect_shape(q, 1).is_empty() and clear_line(space, at.origin, at.origin + by, skip):
					return by
	for i in range(clear.size() - 1, -1, -1):
		var back := clear[i] + HAIR - who.global_position
		if back.length() < CLEAR_REACH and touches_nothing(who, body, back) and clear_line(space, at.origin, at.origin + back, skip):
			return back
	return Vector3.ZERO


# Where somebody wedged goes: the nearest open spot the body could have got to from where it hangs if it were a hair (SLIM)
# slimmer: straight across from where it is or from a hop up (no higher than a jump), and down. So never through a wall, into
# anywhere closed or over anything it couldn't hop. null: nowhere near like that (then it's back to their side's start).
static func pull_free(world: World3D, shape: Shape3D, rel: Transform3D, feet: Vector3, skip: Array = [], edge: RefCounted = null):
	var space := world.direct_space_state
	var slim := _slimmer(shape, SLIM)
	var sits := Transform3D(rel.basis, rel.origin - Vector3.UP * LIFT)   # (it's off the floor as it is, being slimmer)
	var mid := rel.origin + Vector3.UP * LIFT
	var ex: Array = _loose(space, feet + mid, 6.0, skip, true)
	# (Where it hangs it may be in one of them deeper than SLIM; from `high` on it is clear of everything.)
	var ways := []   # [from, which way]: each is dropped where something stops it
	for up: float in [0.0, 0.25, 0.7, HOP]:
		var high := feet + Vector3.UP * up
		if _swept(space, slim, sits, feet, high, ex):
			for k in 16:
				ways.append([high, Vector3(cos(k * TAU / 16.0), 0.0, sin(k * TAU / 16.0))])
	var shut: Array[Vector3] = []
	for r: float in [0.8, 1.2, 1.7, 2.5, 3.5, 5.0]:
		ways = ways.filter(func(w: Array) -> bool: return _swept(space, slim, sits, w[0], w[0] + w[1] * r, ex))
		for w: Array in ways:
			var over: Vector3 = w[0] + w[1] * r
			if edge != null and not edge.within(over.x, over.z):
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over + mid, over + Vector3.DOWN * 30.0, MASK, ex))
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.8:
				continue   # (nothing under it, or too steep to stay on)
			var spot: Vector3 = hit["position"] + Vector3.UP * 0.02
			if not _swept(space, slim, sits, over, spot, ex):
				continue
			# (come out along a wall it's still a hair too close to that: a step aside then)
			for side: Vector3 in [Vector3.ZERO] + DIRS:
				var to := spot + side * 0.1
				# (nobody is put into a prop or a person either: the whole look, nothing left out but the body itself)
				if not _swept(space, slim, sits, spot, to, ex) or not space.intersect_shape(_query(shape, rel, to, skip), 1).is_empty() or wedged(world, shape, rel, to, skip):
					continue
				if not shut.any(func(q: Vector3) -> bool: return q.distance_to(to) < 0.8):   # (right by one that was: the same place)
					if not _walk_shut(space, shape, rel, to, skip):
						return to
					shut.append(to)
					if shut.size() >= SHUT_MOST:
						return null
				break
	return null


# Straight from one spot to another with nothing solid in the way, the far end clear too (see _step for why all three).
static func _swept(space: PhysicsDirectSpaceState3D, shape: Shape3D, rel: Transform3D, from: Vector3, to: Vector3, skip: Array) -> bool:
	var q := _query(shape, rel, from, skip)
	q.motion = to - from
	var mid := rel.origin + Vector3.UP * LIFT
	return space.cast_motion(q)[0] > 0.999 and fits(space, shape, rel, to, skip) and clear_line(space, from + mid, to + mid, skip)
