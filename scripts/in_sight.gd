# Does somebody really see somebody else's body, from where their view is? The host asks it for Skin Swap (net_game.gd "a borrowed skin"): the name over a
# borrowed skin is shown only where the body under it can be seen, and nothing of it through a wall (Ted, Jan 1).
#
# Anything solid is in the way: walls, ground, shut doors, props, and disguises just as the props they look like. People in their own bodies aren't, nor
# whoever is invisible (that would tell where they are), nor what the camera looks past (the meta "see_through"). Bushes as thick as stops a blessing are.
# A part of the body is enough: a post or a railing hides nobody.
extends RefCounted

const Bodies = preload("res://scripts/bodies.gd")
const Brush = preload("res://scripts/brush.gd")

const EYES := 0.9          # of the height (player.gd _apply_camera)
const OVER_HEAD := 0.45    # m, in third person (player.CAMERA_ABOVE_HEAD)...
const BEHIND := 3.5        # ...and behind (player.THIRD_PERSON_DISTANCE)
const SIDE := 0.22         # m: a shoulder
const PARTS := [Vector3(0, 0.93, 0), Vector3(SIDE, 0.78, 0), Vector3(-SIDE, 0.78, 0), Vector3(0, 0.55, 0), Vector3(0, 0.15, 0)]   # (up: of the height)


# An angel's height just now.
static func tall(ducked: bool) -> float:
	return Bodies.height_for("angel") * (Bodies.CROUCH_SHARE if ducked else 1.0)


# Where an angel sees from: their eyes, or the camera behind them. `yaw` and `look` are what their game says of them (player.gd shown_yaw, shown_look).
static func view(space: PhysicsDirectSpaceState3D, feet: Vector3, yaw: float, look: Vector2, ducked: bool, third_person: bool) -> Vector3:
	var h := tall(ducked)
	if not third_person:
		return feet + Vector3.UP * h * EYES
	var hangs := _as_far(space, feet + Vector3.UP * h * 0.5, feet + Vector3.UP * (h + OVER_HEAD))
	return _as_far(space, hangs, hangs + Basis.from_euler(Vector3(look.x, yaw + look.y, 0)).z * BEHIND)


# Any part of an angel's body that stands there, from that spot?
static func sees(space: PhysicsDirectSpaceState3D, from: Vector3, feet: Vector3, ducked: bool) -> bool:
	var across := (feet - from).cross(Vector3.UP).normalized()
	var h := tall(ducked)
	return PARTS.any(func(part: Vector3) -> bool: return _open(space, from, feet + Vector3.UP * part.y * h + across * part.x))


static func _open(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	if not _hit(space, from, to).is_empty():
		return false
	var q := PhysicsRayQueryParameters3D.create(from, to, Brush.THICK_LAYER)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	return space.intersect_ray(q).is_empty()


static func _as_far(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Vector3:
	var hit := _hit(space, from, to)
	return to if hit.is_empty() else (hit["position"] as Vector3).move_toward(from, 0.2)


# The first thing in the way.
static func _hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var skip: Array[RID] = []
	for i in 24:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, skip))
		if hit.is_empty() or not _looked_past(hit["collider"]):
			return hit
		skip.append(hit["rid"])
	return {"position": from}   # (a crowd like that: no)


static func _looked_past(c: Object) -> bool:
	if c == null or c.has_meta("see_through") or c.get("_vanished") == true:
		return true
	var form = c.get("possessed_type")   # (player.gd; remote_player.gd and minion.gd: form)
	if form == null:
		form = c.get("form")
	return c is CharacterBody3D and form == null or form is String and form == "" and (c is CharacterBody3D or c is AnimatableBody3D)
