# Your own disguise in a gap so tight that the camera has no room behind it: it goes faint while it fills the view, and comes
# back as the view opens up (Dec 26). Only on the screen of whoever is the disguise: the renderer alone is told, of the parts
# that player.gd draws for ourselves. No node or material changes (the real props share theirs), its shadow stays, nothing
# is sent, and nobody else's copy of us (remote_player.gd) knows of it. player.gd steps it, every physics step.
# (No class_name: use it through `const OwnFade = preload("res://scripts/own_fade.gd")`.)
extends RefCounted

# (all of these are first guesses)
const FROM := 0.28       # how much of the view it covers where it starts to go...
const FULL := 0.5        # ...and where it is as faint as it gets
const SLACK := 0.06      # it comes back when it covers this much less than where it went: a wobble in between changes nothing
const LEFT := 0.3        # how much of it is left to see then
const NEAR := 0.6        # the camera is pulled in to this share of its usual distance, or nearer: all of that counts...
const FAR := 0.9         # ...and none of it from here on: whatever is as big as that in the open is never faded
const GO := 3.5          # of the whole way per second, going
const BACK := 2.0        # ...and coming back

var now := 0.0           # 0: as it is, 1: as faint as it gets
var _goal := 0.0
var _look: Node3D
var _shown := 0.0


# `look`: what is drawn of the disguise (null: none, or not to be seen). `reach`: how far back the camera is, as a share of
# how far it wants to be. `ghost`: we're invisible, and see-through already.
func step(delta: float, look: Node3D, shape: CollisionShape3D, camera: Camera3D, reach: float, ghost := false) -> void:
	if look == null:
		now = 0.0        # (the parts it was told of are gone, or can't be seen)
		_goal = 0.0
		if is_instance_valid(_look):
			_tell(_look, 0.0)
		_look = null
		_shown = 0.0
		return
	var room := 1.0 - smoothstep(NEAR, FAR, reach)
	var covers := share(shape, camera) if room > 0.0 else 0.0
	_goal = clampf(_goal, smoothstep(FROM, FULL, covers) * room, smoothstep(FROM - SLACK, FULL - SLACK, covers) * room)
	now = move_toward(now, _goal, delta * (GO if _goal > now else BACK))
	var to := 0.0 if ghost else now * (1.0 - LEFT)
	if to > 0.0 or _shown > 0.0:   # (every step while it lasts: E adds parts)
		_tell(look, to)
	_look = look
	_shown = to


static func _tell(look: Node3D, clear: float) -> void:
	for g: GeometryInstance3D in look.find_children("*", "GeometryInstance3D", true, false):
		RenderingServer.instance_geometry_set_transparency(g.get_instance(), 1.0 - (1.0 - g.transparency) * (1.0 - clear))


# How much of the view (0 to 1) the box or cylinder we are as this prop covers. All of it with the camera inside.
static func share(shape: CollisionShape3D, camera: Camera3D) -> float:
	var rings := _rings(shape.shape)
	if rings.is_empty() or not camera.is_inside_tree():
		return 0.0
	var to_eye := camera.global_transform.affine_inverse() * shape.global_transform
	var low: Array = rings[0].map(func(p): return to_eye * p)
	var high: Array = rings[1].map(func(p): return to_eye * p)
	var size := camera.get_viewport().get_visible_rect().size
	var up := tan(deg_to_rad(camera.fov) * 0.5)
	var side := up * size.x / maxf(size.y, 1.0)
	var near := maxf(camera.near, 0.02)
	var on := PackedVector2Array()
	var n := low.size()
	for i in n:
		for edge in [[low[i], low[(i + 1) % n]], [high[i], high[(i + 1) % n]], [low[i], high[i]]]:
			var a: Vector3 = edge[0]
			var b: Vector3 = edge[1]
			if a.z > -near and b.z > -near:
				continue         # (behind us, all of it)
			if a.z > -near:
				a = b.lerp(a, (b.z + near) / (b.z - a.z))
			elif b.z > -near:
				b = a.lerp(b, (a.z + near) / (a.z - b.z))
			for p: Vector3 in [a, b]:
				on.append(Vector2(p.x / (-p.z * side), p.y / (-p.z * up)))
	if on.size() < 3:
		return 0.0
	var seen := 0.0
	for part in Geometry2D.intersect_polygons(Geometry2D.convex_hull(on), PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])):
		for i in part.size():
			seen += part[i].cross(part[(i + 1) % part.size()]) * 0.5
	return clampf(absf(seen) / 4.0, 0.0, 1.0)


# Its lower and its upper edge.
static func _rings(s: Shape3D) -> Array:
	var ring := []
	var half := 0.0
	if s is BoxShape3D:
		var h := (s as BoxShape3D).size * 0.5
		half = h.y
		ring = [Vector3(-h.x, 0, -h.z), Vector3(h.x, 0, -h.z), Vector3(h.x, 0, h.z), Vector3(-h.x, 0, h.z)]
	elif s is CylinderShape3D:
		half = (s as CylinderShape3D).height * 0.5
		for i in 10:
			ring.append(Vector3((s as CylinderShape3D).radius, 0, 0).rotated(Vector3.UP, TAU * i / 10.0))
	else:
		return []
	return [ring.map(func(p): return p - Vector3.UP * half), ring.map(func(p): return p + Vector3.UP * half)]
