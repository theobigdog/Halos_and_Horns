# An angel's head turns where the angel looks, up and down and round on a free look, so that demons can tell when they may have been spotted (Ted, Dec 31).
# The head takes most of it and the chest some. character_rig.gd sets `want` and eases it in; every screen draws it the same. After the crouch and
# the turned hips, which pose the back; before the dash's lean.
extends SkeletonModifier3D

const HEAD := 0.72                 # the head's share of the way up or down...
const CHEST := 0.16                # ...and the chest's (the eyes do the rest)
const UP := deg_to_rad(48.0)       # as far as a head goes back...
const DOWN := deg_to_rad(44.0)     # ...and down (past it the chin is in the chest)
const ROUND := deg_to_rad(72.0)    # to either side
const EASE := 14.0                 # how quickly it follows (per second)

var at := Vector2.ZERO             # where it looks now: up (radians), round to its left
var share := 1.0                   # how much of it shows (less under a low ceiling, or in the middle of a punch)
var _head := -1
var _chest := -1


func follow(want: Vector2, much: float, delta: float) -> void:
	at = at.lerp(want, 1.0 - exp(-EASE * delta))
	share = move_toward(share, much, delta * 6.0)
	active = at.length() > 0.002 and share > 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _head < 0:
		_head = sk.find_bone("head")
		_chest = sk.find_bone("chest")
		if _head < 0:
			return
	var side := clampf(at.y, -ROUND, ROUND) * share
	if _chest >= 0:
		_turn(sk, _chest, at.x * CHEST * share, side * 0.2)
	_turn(sk, _head, clampf(at.x * HEAD, -DOWN, UP) * share, side * 0.8)


# About the skeleton's own up and right (it faces +Z), whatever the bone is doing.
func _turn(sk: Skeleton3D, bone: int, up: float, side: float) -> void:
	var over := Quaternion.IDENTITY
	var b := sk.get_bone_parent(bone)
	while b >= 0:
		over = sk.get_bone_pose_rotation(b) * over
		b = sk.get_bone_parent(b)
	var q := over * sk.get_bone_pose_rotation(bone)
	sk.set_bone_pose_rotation(bone, (over.inverse() * Quaternion(Vector3.UP, side) * Quaternion(Vector3.RIGHT, -up) * q).normalized())
