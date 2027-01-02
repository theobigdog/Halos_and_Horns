# The Tutorial's clip for Wing and a Prayer (Jan 1). About 6.5 seconds:
#   1. An angel stands before a tall hedge. What goes on behind it, nobody can see from down there.
#   2. The key: up it goes, wings and arms and legs all at once, and hangs there.
#   3. The camera comes up with it: behind the hedge a demon is tiptoeing off. A blessing from above.
# How high and how long is skills.gd's.
extends "res://scripts/tutorial_stage.gd"

const HoverFlap = preload("res://scripts/hover_flap.gd")

const HERE := Vector3(-1.6, 0.0, 2.2)
const SNEAKS := Vector3(3.6, 0.0, -3.4)      # the demon, behind the hedge...
const OFF_TO := Vector3(-0.4, 0.0, -3.4)     # ...and where it is going
const PRESS := 1.0
const PROPS := [["crate", Vector3(-3.4, 0, 0.9), 0.3], ["pumpkin", Vector3(1.4, 0, 1.5), 0.9], ["barrel", Vector3(-2.3, 0, -3.9), 0.0], ["crate", Vector3(5.2, 0, -4.0), -0.25]]

var angel: Node3D
var demon: Node3D
var _hovers := 0.0
var _up := false
var _high := 0.0


func _set_up() -> void:
	length = 6.6
	loud = 9.0
	angel = cast("angel", HERE, toward(HERE, Vector3(0.2, 0.0, -3.0)))
	demon = cast("demon", SNEAKS, toward(SNEAKS, OFF_TO))


func _more_scenery() -> Array:
	return [func() -> Node3D:
		var g: Node3D = GroundBlock.make("hedge_tall_thorn", Vector3(13.0, 2.6, 0.9))
		g.position = Vector3(0.0, -0.05, -1.2)
		return g]


func _play() -> Array:
	_hovers = 0.0
	_up = false
	_high = 0.0
	angel.hovering = false
	for p in PROPS:
		prop(p[0], p[1], p[2])
	return [
		[0.5, func(): go(demon, OFF_TO, 1.5)],
		[PRESS, _press],
		[PRESS + 1.5, func(): tag(demon, "there!", 1.2)],
		[PRESS + 1.9, _throw_one],
		[PRESS + 2.45, _hit],
	]


func _press() -> void:
	press("skill", angel, 0.45)
	hop(angel, Skills.hover_launch(GRAVITY))
	SkillFx.leap_of(self, angel)
	_up = true
	_hovers = Skills.hover_time()
	angel.hovering = true
	HoverFlap.sounds(angel, _hovers + 0.7, stands_off)


func _throw_one() -> void:
	act(angel, "Throw", 0.45)
	blessing(angel.position + Vector3(0.3, 1.3, -0.3), demon.position + Vector3(-0.8, 0.8, 0.0))


func _hit() -> void:
	flinch(demon)
	pop(demon, "-%d" % Projectile.blessing_damage())
	go(demon, Vector3(-9.0, 0.0, -4.6), PropLib.speed(""))


func _tick(delta: float) -> void:
	if _up and _falls.has(angel) and _falls[angel] <= 0.0 and _hovers > 0.0:
		_hovers -= delta
		_falls[angel] = Skills.HOVER_BOB * sin(TAU * _hovers * 2.0 / HoverFlap.LENGTH) - Skills.HOVER_SINK
		if _hovers <= 0.0:
			angel.hovering = false
	_high = lerpf(_high, angel.position.y, 1.0 - exp(-5.0 * delta))
	var h := _high / Skills.HOVER_RISE
	shot(Vector3(0.9 * h, 1.9 + 4.0 * h, 9.0 + 1.5 * h), Vector3(-0.2, 1.3 + 0.55 * h, -1.2 * h))
