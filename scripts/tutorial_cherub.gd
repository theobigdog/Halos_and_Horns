# The Tutorial's clip for the Alarm Cherub (Dec 24). About 6.6 seconds:
#   1. The angel tosses the cherub into the garden and goes back to searching, the other way.
#   2. One of the barrels (a demon) creeps up. The moment it is within the cherub's reach, the horn blares and the red
#      bubble swells out over everything.
#   3. The angel whirls round and runs for the barrel, and the demon gives up hiding and flees.
# The cherub is the game's own and rolls where it rolls; what tells it of a demon is the clip's (as the host does it:
# main.gd _check_cherubs), by the same distance and just as often.
extends "res://scripts/tutorial_stage.gd"

const START := Vector3(-3.7, 0.0, 0.5)
const SEARCHED := Vector3(-4.1, 0.0, -1.7)   # what the angel goes back to
const AIM := Vector3(0.55, -0.81, 0.15)      # down at the paving just ahead: it lands and slides on
const PRESS := 0.75
const CREEP_FROM := Vector3(5.2, 0.0, -5.2)
const CREEP_TO := Vector3(2.6, 0.0, -1.6)
const PROPS := [["crate", Vector3(-4.9, 0, -2.7), 0.35], ["barrel", Vector3(-3.6, 0, -2.9), 0.0],
		["crate", Vector3(-0.8, 0, -3.0), -0.2], ["pumpkin", Vector3(-1.6, 0, -2.2), 0.7]]

var angel: Node3D
var demon: Node3D
var _barrel: Loose
var _cherub: Cherub
var _look := 0.0                             # until the host looks again (four times a second)
var _heard := -1.0                           # when the alarm went off


func _set_up() -> void:
	length = 6.6
	loud = 2.5
	angel = cast("angel", START, toward(START, START + AIM))
	demon = cast("demon", CREEP_FROM, PI / 2)


func _play() -> Array:
	_cherub = null
	_look = 0.0
	_heard = -1.0
	demon.visible = false
	for p in PROPS:
		prop(p[0], p[1], p[2])
	_barrel = prop("barrel", CREEP_FROM)
	shot(Vector3(-2.2, 2.0, 7.4), Vector3(-1.9, 1.0, 0.0), 36.0)
	return [
		[0.2, func(): act(angel, "Throw", 1.1)],   # (the wind-up: the key goes down as the hand lets go)
		[PRESS, _toss],
		[1.65, func(): go(angel, SEARCHED, 2.6)],
		[1.7, func(): shot(Vector3(-0.3, 2.5, 9.3), Vector3(0.05, 1.0, -0.5), 33.0, 1.3)],
		[1.9, _creep],
	]


func _toss() -> void:
	press("skill", START + Vector3(0.95, 2.55, 0.0), 0.6)   # (clear of the head: the throw leans into it)
	var dir := AIM.normalized()
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	_cherub = cherub(START + Vector3.UP * 1.1 + flat * 1.2, dir * Skills.CHERUB_THROW_SPEED + Vector3.UP * Skills.CHERUB_THROW_UP)


func _creep() -> void:
	tag(_barrel, "a demon")
	go(_barrel, CREEP_TO, 1.6, false)


# As the host does it (main.gd _check_cherubs): is a demon within its reach, and which way should it drift?
func _watch() -> void:
	var here := demon if demon.visible else _barrel
	var off: Vector3 = here.position - (_cherub.global_position - FAR)
	_cherub.alarmed = off.length() <= Skills.cherub_radius()
	off.y = 0.0
	_cherub.creep = off.normalized() * Skills.CHERUB_CREEP_SPEED if _cherub.alarmed and off.length() > Skills.CHERUB_CREEP_STOP else Vector3.ZERO
	if _cherub.alarmed and _heard < 0.0:
		_heard = t
		_toot()


# (what the horn says, for whoever has no sound on)
func _toot() -> void:
	pop(_cherub.global_position - FAR + Vector3.UP * 1.2, "TOOT!", "angel", 0.55)


func _tick(delta: float) -> void:
	if _cherub == null or not is_instance_valid(_cherub):
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_watch()
	if _heard < 0.0:
		return
	var since := t - _heard
	if since >= 0.25 and since - delta < 0.25:
		stop(_barrel)                        # (frozen on the spot: just a barrel, nothing to see)
	if since >= 0.45 and since - delta < 0.45:
		stop(angel)
		turn_to(angel, _barrel.position)
	if since >= 0.6 and since - delta < 0.6:
		_toot()
	if since >= 1.05 and since - delta < 1.05:
		go(angel, _barrel.position.lerp(angel.position, 0.52))
	if since >= 1.7 and since - delta < 1.7:
		marks.clear()
		unhide(demon, _barrel)
		go(demon, Vector3(3.6, 0.0, 9.0), PropLib.speed(""))
	if since >= 2.1 and since - delta < 2.1:
		go(angel, Vector3(4.6, 0.0, 2.2))
