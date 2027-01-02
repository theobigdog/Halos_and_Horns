# What a knocked prop meets beside it: other loose props, and whoever looks like one (Jan 1: lockers shot over lay in one another. knock.gd felt other
# props with one ray through its middle, so whatever stood a little to one side was slid into, and as a prop went over nothing but the map's walls was
# there for it). knock.gd asks here for real props, practice bots, players and decoys alike, and both kinds of neighbor are measured by one rule: the
# box or cylinder of the prop, where it is drawn (look_alikes.gd).
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
const LookAlikes = preload("res://scripts/look_alikes.gd")

# All first guesses.
const TOUCH := 0.01          # m in each other before it counts as a meeting
const WELL_IN := 0.06        # m: further in than this to begin with, they are left to get out of each other (chairs under a table; knock.gd OVERLAP_IN)
const LEANS := 0.02          # m a falling one may sink into what it comes down on, before it lies against that
const DEEP := 0.045          # m in something as it comes to rest: the host works out where it goes from there (prop_settle.gd STUCK_ROUND)
const ON_TOP := 0.1          # m below its top: what stands from there up lies on it
const PUSHED_UP := 3.0       # rad/s at most, by something that comes at it while it lies against that
const OVER_US := 0.05        # m above its foot: what goes over there doesn't hold it up
const TILTS := 0.5           # m/s, the top of it: as fast as it must fall against something to shove that


# Everything loose within reach of a box with its middle at `mid`: [[who, type, where its middle is], ...].
static func near(k: Node, mid: Vector3, reach: float) -> Array:
	var out := []
	var prop: Node3D = k.prop
	var belts: Array = k.Rides.with_paths(prop.get_tree())
	var t: float = k.Rides.host_now()
	var rides := func(at: Vector3) -> bool: return belts.any(func(r: Node) -> bool: return r.part_at(at, t) > -2)
	var half := PropLib.half_width(k.type_name) if PropLib.TYPES.has(k.type_name) else 0.0
	if not belts.is_empty() and [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK].any(func(way: Vector3) -> bool: return rides.call(k.pos + way * half)):
		return out   # (pushed off a belt or out of a cabin: whatever lies beside that doesn't keep it on there, till it is clear of it)
	var ball := SphereShape3D.new()
	ball.radius = reach
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform.origin = mid
	q.collision_mask = 1
	q.exclude = [(prop as PhysicsBody3D).get_rid()]
	for hit in prop.get_world_3d().direct_space_state.intersect_shape(q, 24):
		var c: Node = hit["collider"]
		if c.is_in_group("prop") and PropLib.TYPES.has(c.get_meta("prop_type", "")):
			out.append([c, c.get_meta("prop_type"), LookAlikes.middle_at(LookAlikes.as_step_began(c), c.get_meta("prop_type"))])
	for e: Array in LookAlikes.all(prop.get_tree()):
		if is_instance_valid(e[0]) and e[0].is_inside_tree() and e[0] != prop and e[0] != k._as and not e[0].is_ancestor_of(prop) and e[2].origin.distance_to(mid) < reach + e[3] + 0.2:
			var now := LookAlikes.of(e[0])   # (somebody may have changed since that list was made)
			if not now.is_empty() and now[2].origin.distance_to(mid) < reach + now[3]:
				out.append([now[0], now[1], now[2]])
	# (goods on a belt go their own way, one close behind another: what is pushed off in front of them doesn't take them along)
	return out if belts.is_empty() else out.filter(func(e: Array) -> bool: return not rides.call(e[0].global_position))


# How deep are two of them in each other (less than 0: that far apart)? `lift`: so much of the first one's underside doesn't count.
static func into(type: String, mid: Transform3D, other: Array, lift := 0.0) -> float:
	var half := PropLib.dims(type) * 0.5
	var mine := PropLib.make_shape(type)
	var its := PropLib.make_shape(other[1])
	if lift > 0.0:
		var up := 1
		for i: int in [0, 2]:
			if absf(mid.basis[i].y) > absf(mid.basis[up].y):
				up = i
		if mine is BoxShape3D or up == 1:
			lift = minf(lift, half[up] * 2.0 - 0.02)
			half[up] -= lift * 0.5
			mid.origin.y += lift * 0.5
			if not mine is BoxShape3D:
				mine.height -= lift
	if mine is BoxShape3D:
		return LookAlikes.DoorLeaf._into(mid, Vector3.ZERO, half, its, other[2])
	if its is BoxShape3D or absf(mid.basis.y.y) < 0.9 or absf((other[2] as Transform3D).basis.y.y) < 0.9:
		return LookAlikes.DoorLeaf._into(other[2], Vector3.ZERO, PropLib.dims(other[1]) * 0.5, mine, mid)
	var off: Vector3 = (other[2] as Transform3D).origin - mid.origin   # (two that stand: barrels)
	return minf(mine.radius + its.radius - Vector2(off.x, off.z).length(), (mine.height + its.height) * 0.5 - absf(off.y))


# Sliding by `move`, does it run into the side of something its ray went past? As knock.gd _cast tells it, {} if not.
static func meets(k: Node, move: Vector3, lift: float) -> Dictionary:
	var type: String = k.type_name
	if not PropLib.TYPES.has(type):
		return {}
	var mid: Transform3D = Transform3D(k.basis, k.pos + k.basis * Vector3(0.0, PropLib.height(type) * 0.5, 0.0))
	var to := mid.translated(move)
	for e: Array in near(k, to.origin, PropLib.dims(type).length() * 0.5):
		var now := into(type, to, e, lift)
		if now < TOUCH:
			continue
		var was := into(type, mid, e, lift)
		if was > WELL_IN or now <= was + 0.0001:
			continue
		var n := Vector3(into(type, to.translated(Vector3(-0.01, 0, 0)), e, lift) - into(type, to.translated(Vector3(0.01, 0, 0)), e, lift), 0.0,
				into(type, to.translated(Vector3(0, 0, -0.01)), e, lift) - into(type, to.translated(Vector3(0, 0, 0.01)), e, lift))
		n = n.normalized() if n.length() > 0.001 else -move.normalized()
		if n.dot(move) >= 0.0:
			continue
		var hit := {"normal": n, "collider": e[0]}
		if not (e[0] as Node).is_in_group("prop"):
			hit["looks"] = e[1]
		return hit
	return {}


# Going over, from how it stands now (`from`) to a little further (`to`, both where its middle is): what does it come down against?
# ([]: nothing. What lies on top of it goes with it.) `stood`: where its middle was before it began.
static func falls_on(k: Node, stood: Transform3D, from: Transform3D, to: Transform3D) -> Array:
	var type: String = k.type_name
	if not PropLib.TYPES.has(type):
		return []
	for e: Array in near(k, to.origin, PropLib.dims(type).length() * 0.5):
		var now := into(type, to, e)
		if now < LEANS:
			continue
		if now <= into(type, from, e) + 0.0001 or into(type, stood, e) > WELL_IN \
				or e[2].origin.y - PropLib.half_tall(e[1], e[2].basis) > stood.origin.y + PropLib.half_tall(type, stood.basis) - ON_TOP:
			continue
		return e
	return []


# Lying still, is it well into something loose that lies still as well? (What is on the move looks to that itself, once it has come to rest. And whoever
# walks about as a prop walks right into others: that is no fall. Nor is it this one that goes out from under what lies on it.)
static func in_one(k: Node) -> bool:
	var type: String = k.type_name
	if not PropLib.TYPES.has(type):
		return false
	var mid: Transform3D = Transform3D(k.basis, k.pos + k.basis * Vector3(0.0, PropLib.height(type) * 0.5, 0.0))
	return near(k, mid.origin, PropLib.dims(type).length() * 0.5).any(func(e: Array) -> bool: return not on_the_move(e[0]) and not e[0].get("_lies_as_left") == false \
			and e[2].origin.y - PropLib.half_tall(e[1], e[2].basis) < mid.origin.y and into(type, mid, e) > DEEP)


# Going over, and held up by something itself (knock.gd _held_by)? Of somebody who looks like a prop his stand-in knows (shoved.gd).
static func held(n: Node) -> bool:
	var it := _knock_of(n)
	return it != null and it.get("held") == true


static func goes_over(n: Node) -> bool:
	var it := _knock_of(n)
	return it != null and float(it.get("_tilt_vel")) > 0.0


static func _knock_of(n: Node) -> Node:
	var it: Node = n.get_node_or_null("Knock")
	if it == null and n.get("_shove") != null:
		it = n.get("_shove").get("_k")
	elif it == null and n.has_method("goes_by_knock"):
		it = n.goes_by_knock()
	elif it != null and not it.is_physics_processing():
		return null
	return it if is_instance_valid(it) else null


static func on_the_move(n: Node) -> bool:
	var it: Node = n.get_node_or_null("Knock")
	return it != null and it.is_physics_processing() or n.has_method("goes_with_a_shove") and n.goes_with_a_shove()
