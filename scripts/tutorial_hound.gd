# The Tutorial's clip for Hound Out of Hell (Jan 1). About 6 seconds:
#   1. A demon runs, an angel close behind.
#   2. The key: down on all fours, in a burst of fire, and away. Two blessings go over its back.
#   3. It is off the other side; the angel stands there.
# How much faster and for how long is skills.gd's.
extends "res://scripts/tutorial_stage.gd"

const HoundForm = preload("res://scripts/hound_form.gd")

const DEMON_FROM := Vector3(-6.2, 0.0, 0.2)
const ANGEL_FROM := Vector3(-10.2, 0.0, 0.5)
const DEMON_TO := Vector3(15.0, 0.0, 0.2)
const ANGEL_TO := Vector3(-2.3, 0.0, 0.5)
const PRESS := 1.0
const SLOW := 0.55         # (everybody runs that much slower than in a round: it has to fit the garden)
const PROPS := [["crate", Vector3(-3.0, 0, -2.3), 0.3], ["barrel", Vector3(2.6, 0, -2.6), 0.0], ["pumpkin", Vector3(1.6, 0, 2.0), 0.9]]

var angel: Node3D
var demon: Node3D
var _flames: Node


func _set_up() -> void:
	length = 5.4
	loud = 3.0
	angel = cast("angel", ANGEL_FROM, -PI / 2)
	demon = cast("demon", DEMON_FROM, -PI / 2)
	_flames = Effects.fly_flames()
	demon.add_child(_flames)
	_flames.position.y = 0.1
	Effects.tint_flames(_flames, Characters.trail_color("demon", look_of("demon")))


func _play() -> Array:
	demon.hound = false
	_flames.emitting = false
	for p in PROPS:
		prop(p[0], p[1], p[2])
	shot(Vector3(0.0, 2.2, 8.4), Vector3(-0.2, 0.9, 0.0))
	var run := PropLib.speed("") * 1.6 * SLOW
	go(demon, DEMON_TO, run)
	go(angel, ANGEL_TO, 9.6 * SLOW)
	return [
		[PRESS, _press],
		[PRESS + 0.35, _throw_one],
		[PRESS + 0.95, _throw_one],
		[PRESS + Skills.hound_time(), _up_again],
	]


func _press() -> void:
	press("skill", demon, 0.45)
	Effects.transform_poof(_fx, w(demon.position), 1.1)
	HoundForm.growl(_fx, w(demon.position), stands_off)
	demon.hound = true
	_flames.emitting = true
	_goes[demon][1] = PropLib.speed("") * 1.6 * SLOW * Skills.hound_speed()


func _up_again() -> void:
	demon.hound = false
	_flames.emitting = false


func _throw_one() -> void:
	act(angel, "Throw", 0.45)
	blessing(angel.position + Vector3(0.5, 1.3, 0.0), demon.position + Vector3(2.4, 1.05, -0.1))
