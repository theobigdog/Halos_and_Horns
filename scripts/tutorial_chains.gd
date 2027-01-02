# The Tutorial's clip for Righteous Chains (Jan 1). About 6.5 seconds:
#   1. A demon runs across, an angel after it, too far behind.
#   2. The key: chains come up under the demon. It wades on at a third of its speed.
#   3. The angel catches up, and lands two blessings.
# How big, how long and how much slower is skills.gd's; the chains are the round's own (skill_fx.gd).
extends "res://scripts/tutorial_stage.gd"

const DEMON_FROM := Vector3(-3.6, 0.0, -0.9)
const DEMON_TO := Vector3(12.0, 0.0, -0.9)
const ANGEL_FROM := Vector3(-7.4, 0.0, 1.6)
const PRESS := 0.95
const PROPS := [["crate", Vector3(-3.3, 0, -3.1), 0.3], ["barrel", Vector3(4.6, 0, -3.0), 0.0], ["pumpkin", Vector3(3.9, 0, 1.9), 0.9]]

var angel: Node3D
var demon: Node3D
var _out := 0.0        # when the chains came up
var _middle := Vector3.ZERO


func _set_up() -> void:
	length = 6.6
	loud = 6.0
	angel = cast("angel", ANGEL_FROM, toward(ANGEL_FROM, DEMON_FROM))
	demon = cast("demon", DEMON_FROM, toward(DEMON_FROM, DEMON_TO))


func _play() -> Array:
	_out = 0.0
	for p in PROPS:
		prop(p[0], p[1], p[2])
	shot(Vector3(0.6, 2.9, 9.0), Vector3(0.3, 0.8, -0.4))
	go(demon, DEMON_TO, PropLib.speed("") * 0.8)
	go(angel, Vector3(-3.4, 0.0, 1.2), 4.4)
	return [
		[PRESS, _press],
		[PRESS + 1.1, func(): go(angel, Vector3(-0.9, 0.0, 1.3), 3.4)],
		[3.2, _throw_one],
		[3.45, _hit],
		[4.1, _throw_one],
		[4.35, _hit],
	]


func _press() -> void:
	press("skill", angel, 0.5)
	act(angel, "Throw", 0.45)
	_out = t
	_middle = Vector3(demon.position.x + 1.6, 0.0, demon.position.z)
	SkillFx.show(self, "chains", [w(_middle), Skills.chains_radius(), Skills.chains_time()])
	ring(_middle, Skills.chains_radius(), 1.2)


func _throw_one() -> void:
	turn_to(angel, demon.position)
	act(angel, "Throw", 0.45)
	blessing(angel.position + Vector3(0.3, 1.3, -0.3), demon.position + Vector3(0.3, 0.8, 0.0))


func _hit() -> void:
	flinch(demon)
	pop(demon, "-%d" % Projectile.blessing_damage())


func _tick(_delta: float) -> void:
	if _out > 0.0 and _goes.has(demon):
		var held := t > _out + 0.35 and demon.position.distance_to(_middle) < Skills.chains_radius()
		_goes[demon][1] = PropLib.speed("") * 0.8 * (1.0 - (Skills.chains_slow() if held else 0.0))
