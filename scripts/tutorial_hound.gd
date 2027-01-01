# The Tutorial's clip for Hound Out of Hell (Jan 1). About 6 seconds:
#   1. A demon runs, an angel close behind.
#   2. The key: down on all fours, in a burst of fire, and away. A blessing goes over its back.
#   3. Round it comes, right past the angel's feet: another one over its back. Off it goes, and the angel stands there.
# How much faster and for how long is skills.gd's.
extends "res://scripts/tutorial_stage.gd"

const HoundForm = preload("res://scripts/hound_form.gd")

const DEMON_FROM := Vector3(-6.0, 0.0, -0.9)
const ANGEL_FROM := Vector3(-9.0, 0.0, -0.2)
const ANGEL_TO := Vector3(-1.9, 0.0, -0.2)
const WAY := [Vector3(3.3, 0.0, -0.9), Vector3(4.0, 0.0, 0.1), Vector3(3.3, 0.0, 1.2), Vector3(-9.0, 0.0, 1.5)]
const PRESS := 0.95
const SLOW := 0.5          # (everybody runs that much slower than in a round: it has to fit the garden)
const PROPS := [["crate", Vector3(-3.6, 0, -2.4), 0.3], ["barrel", Vector3(1.0, 0, -2.6), 0.0], ["pumpkin", Vector3(5.2, 0, -1.6), 0.9]]

var angel: Node3D
var demon: Node3D
var _flames: Node
var _leg := 0


func _set_up() -> void:
	length = 5.0
	loud = 3.0
	angel = cast("angel", ANGEL_FROM, -PI / 2)
	demon = cast("demon", DEMON_FROM, -PI / 2)
	_flames = Effects.fly_flames()
	demon.add_child(_flames)
	_flames.position.y = 0.1
	Effects.flame_body(_flames, func() -> Array: return [demon, ""])
	Effects.tint_flames(_flames, Characters.trail_color("demon", look_of("demon")))


func _play() -> Array:
	demon.hound = false
	_flames.emitting = false
	_leg = 0
	for p in PROPS:
		prop(p[0], p[1], p[2])
	shot(Vector3(0.2, 2.4, 8.0), Vector3(0.2, 0.75, 0.0))
	go(demon, WAY[0], _pace())
	go(angel, ANGEL_TO, 9.6 * SLOW)
	return [
		[PRESS, _press],
		[PRESS + 0.6, _throw_one],
		[PRESS + 2.0, _throw_one],
		[PRESS + 2.9, func(): turn_to(angel, Vector3(-9, 0, 1.5))],
	]


func _pace() -> float:
	return PropLib.speed("") * 1.6 * SLOW * (Skills.hound_speed() if demon.hound else 1.0)


func _tick(_delta: float) -> void:
	if _leg < WAY.size() - 1 and not going(demon):
		_leg += 1
		go(demon, WAY[_leg], _pace())


func _press() -> void:
	press("skill", demon, 0.45)
	Effects.transform_poof(_fx, w(demon.position), 1.1)
	HoundForm.growl(_fx, w(demon.position), stands_off)
	demon.hound = true
	_flames.emitting = true
	go(demon, WAY[_leg], _pace())


# (over its back: where its chest would have been)
func _throw_one() -> void:
	var at := demon.position + Vector3(0.25 if _leg == 0 else -0.35, 0.95, 0.0)
	turn_to(angel, demon.position)
	act(angel, "Throw", 0.45)
	blessing(angel.position + (demon.position - angel.position).normalized() * 0.5 + Vector3(0, 1.3, 0), at)
