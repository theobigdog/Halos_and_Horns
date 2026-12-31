# Where a Teleport puts somebody down (Dec 29): where the body they have just now has room, their own or a disguise lying and turned as
# it is, as near the aimed spot as there is any. Before, only the floor under the crosshair was looked for, and whoever is wider than
# half a metre stood partly in the wall they had aimed at.
#
# Round the aimed spot, ring by ring: down onto what is there, clear of everything (walls, props, people), and in a straight line from
# the aimed spot, so never on the far side of a wall from it, nor of a ceiling. The nearest counts, but rather aside on the floor than up
# onto the crate that is in the way.
#
# The demon's own game looks before it pays (player.use_skill) and says where; the host takes that spot if a body like theirs `holds`
# there, and looks for itself if not. So both have them in the same place.
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
const Unstick = preload("res://scripts/unstick.gd")

const LIFT := 0.05       # m: player.teleport_to puts the feet this far above the spot
const RINGS := [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.75, 0.9, 1.1, 1.3, 1.6, 2.0, 2.5]   # m aside, no further (first guess)
const WAYS := [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8]   # sixteenths of a turn, from the side they come from
const UPS := [0.0, 0.25, 0.6, 1.0]   # m above the floor under its middle, and down from there: a wide body stands on a step with one side
const UP_COSTS := 2.0    # a metre up or down counts as so many aside (first guess)
const OVER := 1.0        # m above the aimed spot: from here the floor beside it is looked for, and an edge may be this far up
const BACK := [0.4, 0.8, 1.2, 1.6]   # m back from under an edge, to get round it
const GAP := 0.01        # m kept from everything
const EYE := 0.5         # m above the aimed spot (or half the body's height): from here on a spot has to be in sight
const DOWN := 41.0       # m: a floor further down is none
const RESTS := 0.08      # m: no further than this above something, or it isn't standing there
# How much further round than the host last heard a disguise may be by now, each way (first guesses), and how else it may lie.
const TURNED := [0.0, 0.1, -0.1, 0.25, -0.25, 0.5, -0.5]
const LIES := [Basis.IDENTITY, Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.BACK, PI * 0.5)]


# The floor under `top`, no lower than `down` m under it; null if there is none. (People are looked through: nobody lands on a head.)
static func floor_under(space: PhysicsDirectSpaceState3D, top: Vector3, down: float, skip: Array):
	var ex := skip.duplicate()
	for k in 8:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * down, 1, ex))
		if hit.is_empty():
			return null
		if Unstick._solid(hit["collider"]) or Unstick._is_thing(hit["collider"]):
			return hit["position"]
		ex.append(hit["rid"])
	return null


# A body: [shape, how it sits on its feet, turned as it is], and for a disguise [..., its name, which way it faces, is it going over just
# now]. player.gd and remote_player.gd (lands_as) say theirs: as wide and high as the real prop, not slimmer as one is while it is shoved.
static func disguise(form: String, yaw: float, lies: Basis, going_over := false) -> Array:
	return [PropLib.make_shape(form), _sits(form, Basis(Vector3.UP, yaw) * lies), form, yaw, going_over]


static func _sits(form: String, b: Basis) -> Transform3D:
	return Transform3D(b, Vector3.UP * PropLib.half_tall(form, b))


static func _query(body: Array, feet: Vector3, skip: Array) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	var sits: Transform3D = body[1]
	q.shape = body[0]
	q.transform = Transform3D(sits.basis, feet + sits.origin)
	q.collision_mask = Unstick.MASK
	q.exclude = skip
	return q


# Where the crosshair is (`aim`: half a metre short of what it is on, or high up where it is on nothing): the floor there, and how high up from
# that it is free. Null if there is no floor. An edge just over it, an eave say, is got round and landed on; a ceiling is not gone through.
static func floor_at(space: PhysicsDirectSpaceState3D, aim: Vector3, from: Vector3, skip: Array) -> Array:
	var over := aim + Vector3.UP * OVER
	var top := over
	if not Unstick.clear_line(space, aim, over, skip):
		var back := Vector3(from.x - aim.x, 0.0, from.z - aim.z).normalized()
		if not BACK.any(func(d: float) -> bool: return Unstick.clear_line(space, aim, aim + back * d, skip) \
				and Unstick.clear_line(space, aim + back * d, over + back * d, skip) and Unstick.clear_line(space, over + back * d, over, skip)):
			top = aim
	var f = floor_under(space, top, DOWN, skip)
	return [f if f != null else floor_under(space, over, DOWN, skip), top.y]


# The spot nearest to `aimed` where `body` has room, null if there is none that near. `high`: straight up from the aimed spot it is
# free as far as this. `from`: where they are; no spot beside the aimed one is further than `far` from there.
static func find(space: PhysicsDirectSpaceState3D, body: Array, aimed: Vector3, high: float, skip: Array, edge: RefCounted, from: Vector3, far: float):
	var best = null
	var least := INF
	var back := Vector2(from.x - aimed.x, from.z - aimed.z)
	for r: float in RINGS:
		if r >= least:
			break   # (nothing further out can be nearer than what there is)
		for k: int in (WAYS if r > 0.0 else [0]):
			var by := Vector2.from_angle(back.angle() + k * TAU / 16.0) * r
			var under := aimed
			if r > 0.0:
				if not edge.within(aimed.x + by.x, aimed.z + by.y, 1.0) or by.distance_to(back) > far:
					continue
				var f = floor_under(space, aimed + Vector3(by.x, OVER, by.y), DOWN, skip)
				if f == null:
					continue
				under = f
			var at = _stands(space, body, under, aimed, high, skip)
			if at != null and r + absf(at.y - aimed.y) * UP_COSTS < least:
				best = at
				least = r + absf(at.y - aimed.y) * UP_COSTS
	return best


# Down onto what is `under` its middle or beside it: where its feet end up. null: no room, or a wall between there and the aimed spot.
static func _stands(space: PhysicsDirectSpaceState3D, body: Array, under: Vector3, aimed: Vector3, high: float, skip: Array):
	var mid := (body[1] as Transform3D).origin + Vector3.UP * LIFT
	var eye := Vector3(aimed.x, minf(aimed.y + minf(mid.y, EYE), maxf(high, aimed.y + LIFT)), aimed.z)
	if not _sees(space, eye, under + mid, skip) and not _sees(space, eye, under + mid + Vector3.UP * UPS[-1], skip):
		return null   # (behind a wall: no need to try the body there)
	for up: float in UPS:
		var q := _query(body, under + Vector3.UP * (up + LIFT), skip)
		q.margin = GAP
		if not space.intersect_shape(q, 1).is_empty():
			continue
		q.margin = 0.0
		q.motion = Vector3.DOWN * (up + LIFT)
		var feet := under + Vector3.UP * (up + LIFT) * (1.0 - space.cast_motion(q)[0])
		# (the very place it is put: a cast can slip into a mesh, and resting at once, on a slope say, it is put higher than it was tried)
		q = _query(body, feet + Vector3.UP * LIFT, skip)
		if not space.intersect_shape(q, 1).is_empty():
			continue
		return feet if _sees(space, eye, feet + mid, skip) else null
	return null


# In a straight line from right over the aimed spot? One lower down (off a ledge): the way to above it, from where its floor was looked for.
static func _sees(space: PhysicsDirectSpaceState3D, eye: Vector3, middle: Vector3, skip: Array) -> bool:
	return Unstick.clear_line(space, eye, Vector3(middle.x, maxf(middle.y, eye.y), middle.z), skip)


# A decoy (main.gd minion_spot), turned just as `body` says, told to stand at `at`: where its feet are once it is down on what is there.
# null: it would be in a wall, or up in the air.
static func rests_at(space: PhysicsDirectSpaceState3D, body: Array, at: Vector3, skip: Array):
	if not clear_at(space, body, at + Vector3.UP * LIFT, skip):
		return null
	var q := _query(body, at + Vector3.UP * LIFT, skip)
	q.motion = Vector3.DOWN * (LIFT + RESTS)
	var down := space.cast_motion(q)[0]
	return at + Vector3.UP * LIFT + q.motion * down if down < 1.0 else null


# With its feet just there: in nothing solid?
static func clear_at(space: PhysicsDirectSpaceState3D, body: Array, feet: Vector3, skip: Array) -> bool:
	return not space.intersect_shape(_query(body, feet, skip), 32).any(func(hit: Dictionary) -> bool: return Unstick._solid(hit["collider"]))


# Host: may somebody with this body stand at `at`, where their own game has found them room? Clear of walls it has to be, and standing on
# something. What is loose their own game has looked at, and has it where it lies for them. A disguise may have turned on since we last heard,
# or stood up; one that was going over may lie any way by now.
static func holds(space: PhysicsDirectSpaceState3D, body: Array, at: Vector3, skip: Array) -> bool:
	var ways := [body]
	if body.size() > 2:
		for turn: float in TURNED:
			ways.append([body[0], _sits(body[2], Basis(Vector3.UP, turn) * (body[1] as Transform3D).basis)])
			for b: Basis in (LIES if body[4] else LIES.slice(0, 1)):
				ways.append([body[0], _sits(body[2], Basis(Vector3.UP, body[3] + turn) * b)])
	for w: Array in ways:
		var q := _query(w, at + Vector3.UP * LIFT, skip)
		if space.intersect_shape(q, 32).any(func(hit: Dictionary) -> bool: return Unstick._solid(hit["collider"])):
			continue
		q.motion = Vector3.DOWN * (LIFT + RESTS)
		if space.cast_motion(q)[0] < 1.0:
			return true
	return false
