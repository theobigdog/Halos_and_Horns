# The Tutorial's clip for Fear (Dec 24). About 5 seconds:
#   1. Three angels have a little demon surrounded, and it cowers.
#   2. It shrieks (slowed down for a moment): the ring of its reach runs out past all of them.
#   3. They scatter, each its own way, and the demon has the garden to itself.
# The panic is player.gd's ("feared"): off at a run, roughly away from the demon, and another way every half second.
extends "res://scripts/tutorial_stage.gd"

const DEMON_AT := Vector3(0.0, 0.0, 0.4)
const PRESS := 1.5
# Each angel: where it comes from, where it stops, and how far off straight away it bolts, turn by turn (radians, up to
# 1.1; a round's dice, thrown once so that they go three different ways).
const ANGELS := [
	[Vector3(-8.2, 0.0, 1.0), Vector3(-1.9, 0.0, 0.9), [0.55, -0.9, 0.7, -0.5]],
	[Vector3(8.4, 0.0, 0.2), Vector3(1.95, 0.0, 0.55), [-0.3, 0.9, -0.8, 0.4]],
	[Vector3(-5.2, 0.0, -5.0), Vector3(-0.75, 0.0, -1.75), [-1.1, -1.1, -0.9, -0.6]],
]
const TURNS := [0.35, 0.45, 0.5, 0.4]        # seconds each turn lasts (a round's: 0.3 to 0.7)

var angels: Array = []
var demon: Node3D
var _feared := 0.0                           # seconds of panic left
var _heard_at := -1.0                         # when the shriek went out
var _runs := {}                              # body -> [which turn, seconds left of it, the way]


func _set_up() -> void:
	length = 4.3
	loud = -3.0
	for a in ANGELS:
		angels.append(cast("angel", a[0], toward(a[0], a[1])))
	demon = cast("demon", DEMON_AT, PI)


func _play() -> Array:
	_feared = 0.0
	_runs.clear()
	_heard_at = -1.0
	shot(Vector3(0.0, 2.1, 7.2), Vector3(0.0, 1.05, 0.0))
	for i in angels.size():
		go(angels[i], ANGELS[i][1])
	return [
		[0.35, func(): turn_to(demon, ANGELS[0][1])],
		[0.7, func():
			demon.crouching = true
			turn_to(demon, ANGELS[1][1])],
		[1.05, func(): turn_to(demon, ANGELS[0][1] + Vector3(0.0, 0.0, 2.0))],
		[PRESS, _let_out],
		[PRESS + 0.15, _bolt],
		[PRESS + 0.35, func(): rate = 0.6],
		[2.4, func(): rate = 1.0],
		[2.45, func():
			shot(Vector3(0.0, 1.7, 6.2), Vector3(0.0, 0.8, 0.4), 38.0, 0.9)
			act(demon, "Cheer", 1.6)],
	]


func _let_out() -> void:
	rate = 0.35
	press("skill", demon, 0.28)
	demon.crouching = false
	turn_to(demon, DEMON_AT + Vector3(0.0, 0.0, 5.0))
	act(demon, "Cheer", 1.6)
	SkillFx.show(self, "fear", [w(demon.position)])
	_heard_at = t
	shot(Vector3(0.0, 4.4, 13.0), Vector3(0.0, 0.9, 0.0), 38.0, 0.6)
	for a in angels:
		stop(a)
		act(a, "Hit_A", 0.4)


func _bolt() -> void:
	_feared = Skills.fear_time()
	for i in angels.size():
		_runs[angels[i]] = [0, TURNS[0], _way(i, 0)]


func _way(i: int, turn: int) -> Vector3:
	var off: Vector3 = angels[i].position - demon.position
	return Vector3(off.x, 0.0, off.z).normalized().rotated(Vector3.UP, ANGELS[i][2][turn % 4])


func _tick(delta: float) -> void:
	if _feared <= 0.0:
		return
	_feared -= delta
	for i in angels.size():
		var run: Array = _runs[angels[i]]
		run[1] -= delta
		if run[1] <= 0.0:
			run[0] += 1
			run[1] = TURNS[(run[0] + i) % 4]
			run[2] = _way(i, run[0])
		angels[i].position += run[2] * 9.6 * delta
		_turns[angels[i]] = toward(Vector3.ZERO, run[2])


# The ring of its reach, running out over the ground as the shriek does. (The stage's own `ring` stands still at its full
# width; this one is wider than the garden, so it runs out past the angels and is gone where the hedge begins.)
func draw_over(over: Control) -> void:
	var r := (t - _heard_at) * 25.0
	if _heard_at < 0.0 or r > minf(Skills.fear_radius(), 7.0):
		return
	var line := PackedVector2Array()
	for i in 65:
		line.append(over._p(demon.position + Vector3(cos(TAU * i / 64.0) * r, 0.03, sin(TAU * i / 64.0) * r)))
	var a := 1.0 - smoothstep(5.0, 7.0, r)
	over.draw_polyline(line, Color(0, 0, 0, 0.35 * a), 6.0, true)
	over.draw_polyline(line, Color(over.RED, a), 3.5, true)
