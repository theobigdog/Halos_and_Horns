# Where a thing starts that is thrown, poured or shouted from somewhere about a body (Dec 25: ducked under a stone stair, Hellfire
# lit on its other side). Every one of them starts at a hand's height, some way ahead, and nothing looked at what is in between.
#
# From the middle of the body straight up to the hand, then ahead: in the open that is the very spot it always was. What stands
# in the way (a wall, a roof, a shut door) stops it a little short, on the body's own side. Two short ways rather than one slanted
# one, so that throwing over a wall no higher than your chest works as it did.
#
# Loose props, disguised demons, players and rides never stop it, all of them alike: what is thrown meets them a moment later
# anyway, and a prop that behaved differently from a disguise here would tell on somebody.
#
# The host works these out itself, from where it has the body (main.authority_skill, net_game.c_throw), so no game can say
# otherwise.
extends RefCounted

const Bodies = preload("res://scripts/bodies.gd")
const PropLib = preload("res://scripts/prop_library.gd")

const GAP := 0.12        # m kept from the stone (first guess)
const CROUCHED := 0.62   # as player.CROUCH_SHARE: ducked, the hand is lower by as much as the head
const MASK := 1


# How tall somebody stands just now, disguise and crouch and all: our own player, another's (remote_player.gd), a minion or a bot.
# (A disguise on its side is as high as it lies: tipping.gd.)
static func tall(who: Node) -> float:
	var h = who.get("_form_height")
	for k: String in ["possessed_type", "form", "prop_type"]:
		var form = who.get(k)
		if form != null and str(form) != "":
			var pose = who.prop_pose() if who.has_method("prop_pose") else who.get("_pose_to")
			var stands: float = h if h != null else PropLib.height(form)
			return minf(stands, PropLib.half_tall(form, PropLib.lying(pose.basis)) * 2.0) if pose is Transform3D else stands
	if h != null:
		return h
	return Bodies.height_for("angel" if str(who.get("role")) == "angel" else "demon") * (CROUCHED if ducked(who) else 1.0)


static func ducked(who: Node) -> bool:
	if who.get("crouched") != null:
		return who.crouched and str(who.get("possessed_type")) == ""
	var body = who.get("_visual")
	return is_instance_valid(body) and body.get("crouching") == true and str(who.get("form")) == ""


# The start itself: `hand` up from the feet and `ahead` from there. `gap`: what it needs around it, `over`: above it.
static func of(who: Node3D, hand: float, ahead := Vector3.ZERO, gap := GAP, over := GAP) -> Vector3:
	return at(who.get_world_3d().direct_space_state, who.global_position, tall(who), hand, ahead, gap, over)


static func at(space: PhysicsDirectSpaceState3D, feet: Vector3, height: float, hand: float, ahead := Vector3.ZERO, gap := GAP, over := GAP) -> Vector3:
	var mid := feet + Vector3.UP * minf(height * 0.5, hand)
	var up := feet + Vector3.UP * hand
	var hit := _stone(space, mid, up + Vector3.UP * over)
	if not hit.is_empty():
		up.y = clampf(hit["position"].y - over, feet.y + 0.1, up.y)
	var to := reach(space, up, up + ahead, gap)
	if gap > 0.2 and ahead.length() > 0.001:   # (something wide: past what its sides would catch on, too)
		var side := ahead.cross(Vector3.UP).normalized() * gap
		for s: Vector3 in [side, -side]:
			var by := reach(space, up + s, up + s + ahead, gap) - s
			if up.distance_squared_to(by) < up.distance_squared_to(to) and open(space, up, up + s):
				to = by
	return to


# As far as one gets from `from` toward `to`: all the way, or `gap` short of the first thing that would stop it.
static func reach(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, gap := GAP) -> Vector3:
	var far := from.distance_to(to)
	if far < 0.001:
		return to
	var dir := (to - from) / far
	var hit := _stone(space, from, to + dir * gap)
	return to if hit.is_empty() else from + dir * clampf(from.distance_to(hit["position"]) - gap, 0.0, far)


# For main.ground_below, which looks down from half a meter over what it is given: from `over`, or from under the roof between
# there and `air` (a spot known to be in the open air).
static func under_roof(space: PhysicsDirectSpaceState3D, air: Vector3, over: Vector3) -> Vector3:
	return reach(space, air, over) + Vector3.DOWN * 0.5


static func open(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	return _stone(space, from, to).is_empty()


static func _stone(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var skip: Array[RID] = []
	for i in 16:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, MASK, skip))
		if hit.is_empty() or never_moves(hit["collider"]) or shut(hit["collider"]):
			return hit
		skip.append(hit["rid"])
	return {}


# Is this spot inside the stone?
static func buried(space: PhysicsDirectSpaceState3D, spot: Vector3, mask := MASK) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = spot
	q.collision_mask = mask
	return space.intersect_point(q, 8).any(func(h: Dictionary) -> bool: return never_moves(h["collider"]))


# Part of the map: not a prop, a disguise, a player, a door or a ride.
static func never_moves(c: Object) -> bool:
	if not c is StaticBody3D or c is AnimatableBody3D or c.has_method("take_hit"):
		return false
	var n := c as Node
	for i in 6:
		if n == null:
			break
		if n.is_in_group("prop") or n.is_in_group("door") or n.is_in_group("rides"):
			return false
		n = n.get_parent()
	return true


# A door that is shut, and done shutting (door_leaf.gd): by then it is shut on every screen.
static func shut(c: Object) -> bool:
	var n := c as Node
	for i in 3:
		if n == null:
			return false
		if n.is_in_group("door"):
			return n.get("open") == false and not n.is_moving()
		n = n.get_parent()
	return false
