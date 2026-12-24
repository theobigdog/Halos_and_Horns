# The Tutorial's clip for Possess (Dec 24). About 7 seconds:
#   1. A demon runs up to a barrel, points at it and presses: a trail of sparkles, and it is in there.
#   2. An angel comes by, takes a good look at the barrel, sees a barrel, and walks on.
#   3. Behind its back the barrel gets up and goes.
# As in a round (main.gd _authority_possess): no puff, nothing about the barrel changes, and it moves as a barrel does.
extends "res://scripts/tutorial_stage.gd"

const BARREL := Vector3(0.15, 0.0, 0.55)
const DEMON_FROM := Vector3(-5.6, 0.0, 1.0)
const DEMON_AT := Vector3(-1.75, 0.0, 1.0)
const ANGEL_FROM := Vector3(6.0, 0.0, -0.6)
const PROPS := [["crate", Vector3(1.75, 0, -1.6), 0.3], ["pumpkin", Vector3(-1.35, 0, -1.25), 0.9],
		["crate", Vector3(-2.6, 0, -1.9), -0.2]]
const KEY_AT := DEMON_AT + Vector3(-0.75, 1.15, 0.0)
const PRESS := 1.35
const SLIP := 0.45                           # (as long as the sparkles take to reach it)

var angel: Node3D
var demon: Node3D
var _barrel: Loose
var _name := {}                              # "a demon": over the demon, then over what it is in
var _in := -1.0                              # seconds since it went in, or -1


func _set_up() -> void:
	length = 6.9
	loud = 10.5
	angel = cast("angel", ANGEL_FROM, PI / 2)
	demon = cast("demon", DEMON_FROM, -PI / 2)


func _play() -> Array:
	for p in PROPS:
		prop(p[0], p[1], p[2])
	_barrel = prop("barrel", BARREL)
	_in = -1.0
	shot(Vector3(-1.0, 2.45, 5.8), Vector3(-0.95, 0.75, 0.4))
	return [
		[0.0, func():
			_name = tag(demon, "a demon")
			go(demon, DEMON_AT, PropLib.speed(""))],
		[PRESS - 0.45, func(): wait_key("skill", KEY_AT, PRESS - t)],
		[0.65, func():
			turn_to(demon, BARREL)
			aim(BARREL + Vector3.UP * 0.55, PRESS + 0.1 - t)],
		[PRESS, _climb_in],
		[1.95, func(): shot(Vector3(0.0, 3.5, 7.7), Vector3(0.0, 0.8, 0.1), 38.0, 0.8)],
		[2.0, func(): go(angel, Vector3(1.45, 0.0, -0.5), 4.2)],
		[3.1, func(): turn_to(angel, BARREL)],
		[4.0, func(): go(angel, Vector3(-3.0, 0.0, -0.6), 4.2)],
		[4.75, func(): go(_barrel, Vector3(1.1, 0.0, 0.7), PropLib.speed("barrel"), false)],
		[5.05, func():
			hop(_barrel)
			go(_barrel, Vector3(3.0, 0.0, 0.9), 2.7, false)],
		[5.75, func(): turn_to(angel, Vector3(0.0, 0.0, 1.0))],
	]


func _climb_in() -> void:
	press("skill", KEY_AT, 0.6)
	Effects.sparkle_trail(_fx, w(demon.position), w(BARREL))
	_play_at(Sfx.possess_sound(), w(BARREL), 1.0)
	demon.visible = false
	_name["at"] = demon.position + Vector3.UP * head_of(demon)
	_name["who"] = null
	_in = 0.0


# Its name goes along with the sparkles, from the body to the barrel.
func _tick(delta: float) -> void:
	if _in < 0.0 or _name["who"] != null:
		return
	_in += delta
	var from := DEMON_AT + Vector3.UP * head_of(demon)
	_name["at"] = from.lerp(BARREL + Vector3.UP * head_of(_barrel), smoothstep(0.0, SLIP, _in))
	if _in >= SLIP:
		_name["who"] = _barrel
