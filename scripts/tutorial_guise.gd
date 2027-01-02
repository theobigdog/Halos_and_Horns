# The Tutorial's clip for Skin Swap (Jan 1). About 7 seconds:
#   1. An angel is after a demon, which runs behind the crates.
#   2. The key: out comes a second angel, the very same one. The first looks at it, and turns to look elsewhere.
#   3. It throws a blessing along with the other. Nobody gets hurt.
#   4. The time is up (sooner than in a round), behind the angel's back.
extends "res://scripts/tutorial_stage.gd"

const DEMON_FROM := Vector3(-4.6, 0.0, 0.6)
const ANGEL_FROM := Vector3(-8.4, 0.0, 0.9)
const BEHIND := Vector3(0.9, 0.0, -1.5)
const OUT := Vector3(2.5, 0.0, 0.5)
const STAND := Vector3(-1.6, 0.0, 0.8)
const PRESS := 1.35
const OVER := 5.7
const PROPS := [["crate", Vector3(0.2, 0, -0.5), 0.1], ["crate", Vector3(1.25, 0, -0.4), -0.2], ["barrel", Vector3(-0.7, 0, -0.9), 0.0], ["barrel", Vector3(5.2, 0, -0.7), 0.0], ["pumpkin", Vector3(5.6, 0, 0.6), 0.9]]

var angel: Node3D
var demon: Node3D
var double: Node3D


func _set_up() -> void:
	length = 7.0
	angel = cast("angel", ANGEL_FROM, -PI / 2)
	demon = cast("demon", DEMON_FROM, -PI / 2)
	double = cast("angel", BEHIND, -PI / 2)


func _play() -> Array:
	demon.visible = true
	double.visible = false
	for p in PROPS:
		prop(p[0], p[1], p[2])
	shot(Vector3(0.6, 2.3, 8.6), Vector3(0.4, 0.95, 0.0))
	go(demon, BEHIND, 7.0)
	go(angel, STAND, 5.0)
	return [
		[PRESS, _press],
		[1.9, func(): go(double, OUT, 4.0)],
		[2.9, func(): turn_to(double, STAND)],
		[2.6, func(): turn_to(angel, OUT)],
		[3.5, func(): turn_to(angel, PROPS[3][1])],
		[3.7, func(): turn_to(double, PROPS[3][1])],
		[4.1, func(): _throws(angel)],
		[4.4, func(): _throws(double)],
		[OVER - 0.5, func(): turn_to(angel, Vector3(-8, 0, 1))],
		[OVER, _off],
		[OVER + 0.25, func(): act(demon, "Cheer", 1.0)],
	]


func _press() -> void:
	press("skill", demon, 0.45)
	poof(demon.position, 1.7)
	demon.visible = false
	double.visible = true


func _off() -> void:
	demon.position = double.position
	demon.rotation.y = PI
	demon.visible = true
	double.visible = false
	poof(demon.position)


func _throws(who: Node3D) -> void:
	act(who, "Throw", 0.45)
	blessing(who.position + Vector3(0.5, 1.3, 0.0), PROPS[3][1] + Vector3(0, 0.5, 0))
