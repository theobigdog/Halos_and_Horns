# The Tutorial's clip for Teleport (Dec 24). About 6 seconds:
#   1. An angel drives a demon into a corner.
#   2. The demon looks up at a balcony, presses, and is there: most of its Hatred is gone.
#   3. The angel swings at the smoke, and looks everywhere but up. What a view.
extends "res://scripts/tutorial_stage.gd"

const Models = preload("res://scripts/models.gd")

const CORNER := Vector3(-2.75, 0.0, 0.75)
const FLOOR_Y := 2.55                        # the balcony's
const PERCH := Vector3(2.05, FLOOR_Y, -0.15)
const ANGEL_FROM := Vector3(6.2, 0.0, 1.35)
const ANGEL_AT := Vector3(-1.35, 0.0, 0.95)
const KEY_AT := CORNER + Vector3(-0.05, 2.1, 0.0)
const PRESS := 1.95

var angel: Node3D
var demon: Node3D
var _bar := {}


func _set_up() -> void:
	length = 6.0
	loud = 1.0
	angel = cast("angel", ANGEL_FROM, PI / 2)
	demon = cast("demon", Vector3(0.2, 0.0, 0.75), PI / 2)


# A balcony on two pillars against a wall, and the corner: a wall across the left, crates against it.
func _more_scenery() -> Array:
	return [
		_piece("dungeon/wall", Vector3(2.3, 0.0, -2.35), 0.0, Vector3(1.2, 1.2, 1.0)),
		_piece("dungeon/floor_wood_large", Vector3(2.3, FLOOR_Y - 0.113, -0.95), 0.0, Vector3(1.2, 1.0, 0.75)),
		_piece("dungeon/pillar", Vector3(0.85, 0.0, -0.2), 0.0, Vector3(0.45, (FLOOR_Y - 0.113) / 3.0, 0.45)),
		_piece("dungeon/pillar", Vector3(3.75, 0.0, -0.2), 0.0, Vector3(0.45, (FLOOR_Y - 0.113) / 3.0, 0.45)),
		_piece("dungeon/wall", Vector3(-4.1, 0.0, -1.3), PI / 2, Vector3(1.0, 0.8, 1.0)),
	]


func _piece(id: String, at: Vector3, yaw: float, size: Vector3) -> Callable:
	return func() -> Node3D:
		var m := Models.instance(id, size)
		m.position = at
		m.rotation.y = yaw
		return m


func _play() -> Array:
	prop("crate", Vector3(-3.1, 0.0, -0.75), 0.2)
	prop("crate", Vector3(-3.05, 0.9, -0.8), -0.1)
	prop("barrel", Vector3(-2.0, 0.0, -1.2))
	shot(Vector3(-0.3, 3.2, 9.6), Vector3(-0.15, 1.85, 0.0), 35.0)
	return [
		[0.0, func(): go(demon, CORNER, PropLib.speed(""))],
		[0.0, func(): go(angel, ANGEL_AT)],
		[0.55, func(): turn_to(demon, ANGEL_AT)],
		[0.7, func(): _bar = bar(demon, "hatred", 1.0)],
		[1.15, func():
			turn_to(demon, PERCH)
			aim(PERCH + Vector3.UP * 0.05, PRESS + 0.15 - t)],
		[PRESS - 0.5, func(): wait_key("skill", KEY_AT, PRESS - t)],
		[PRESS - 0.1, func(): rate = 0.6],
		[PRESS + 0.35, func(): rate = 1.0],
		[PRESS - 0.2, func(): act(angel, ["Unarmed_Melee_Attack_Punch_A", "Throw"], 0.7)],
		[PRESS, _blink],
		[PRESS + 0.06, func():
			SkillFx.show(self, "swing", [w(angel.position + Vector3.UP * 0.9), 0])
			Effects.swing(_fx, w(angel.position + Vector3.UP * 0.9), CORNER - ANGEL_AT)],
		[2.7, func(): go(angel, CORNER + Vector3(0.35, 0.0, 0.1), 3.0)],
		[3.25, func():
			turn_to(angel, angel.position + Vector3(-1.0, 0.0, 3.0))
			pop(angel, "?", "angel", 2.0)],
		[3.4, func(): turn_to(demon, Vector3(0.6, 0.0, 6.0))],
		[3.6, func(): act(demon, "Cheer", 1.6)],
		[3.85, func(): turn_to(angel, angel.position + Vector3(4.0, 0.0, 1.6))],
		[4.6, func(): turn_to(angel, angel.position + Vector3(-1.0, 0.0, 3.0))],
	]


# (the round does it the moment the key goes down)
func _blink() -> void:
	press("skill", KEY_AT, 0.6)
	SkillFx.show(self, "teleport", [w(demon.position), w(PERCH)])
	SkillFx.show(self, "teleport_out", [w(demon.position + Vector3.UP * 0.9)])
	SkillFx.show(self, "teleport_in", [w(PERCH + Vector3.UP * 0.9)])
	stop(demon)
	demon.position = PERCH
	turn_to(demon, angel.position)
	_bar["value"] = 1.0 - Skills.hatred_cost("teleport") / Skills.FULL_BAR
