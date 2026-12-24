# The Tutorial's clip for the Holy Word (Dec 24). About 6 seconds:
#   1. The angel runs at a demon: it flies up out of reach and jeers from there.
#   2. The crosshair on it, the key goes down, he shouts: the demon is struck, and drops like a stone.
#   3. It sits there stunned.
# How fast it drops and how long it is stunned are skills.gd's, the shout and the strike a round's.
extends "res://scripts/tutorial_stage.gd"

const FlySound = preload("res://scripts/fly_sound.gd")

const HERE := Vector3(-3.0, 0.0, 0.9)        # where the angel stops
const UNDER := Vector3(1.5, 0.0, -0.3)       # the demon's place on the ground...
const HIGH := 3.2                            # ...and how high above it it flies
const HEAD := Vector3(0.0, 1.5, 0.0)         # (the shout goes out from his head)
const MIDDLE := Vector3(0.0, 0.6, 0.0)       # (main.gd "word": what the shout must pass)
const TAKE_OFF := 0.55
const RISE := 0.8
const PRESS := 2.75

static var _tink: AudioStreamWAV              # what a round plays to whoever lands a hit (main.gd "hit")

var angel: Node3D
var demon: Node3D
var _wings: Node3D                           # the sound of its flight
var _flames: Node3D                          # ...and the fire under it
var _struck := false
var _down := false


func _set_up() -> void:
	length = 6.2
	loud = -8.0
	if _tink == null:
		_tink = Sfx.hit_sound()
	angel = cast("angel", HERE + Vector3(-2.6, 0.0, 0.0), -PI / 2 - 0.2)
	demon = cast("demon", UNDER, PI / 2)
	FlySound.warm()
	_wings = FlySound.new()
	_wings.setup(true)
	_stage.add_child(_wings)
	_flames = Effects.fly_flames()
	_flames.position.y = 0.1
	Effects.flame_body(_flames, func() -> Array: return [demon, ""])
	Effects.tint_flames(_flames, Characters.trail_color("demon", look_of("demon")))
	_wings.add_child(_flames)


func _play() -> Array:
	_struck = false
	_down = false
	_burn(false)
	go(angel, HERE)
	shot(Vector3(-1.4, 1.7, 8.6), Vector3(-1.3, 1.35, 0.0))
	return [
		[TAKE_OFF, _fly],
		[TAKE_OFF, func(): shot(Vector3(-0.75, 1.5, 8.9), Vector3(-0.65, 2.3, 0.0), 38.0, 0.9)],
		[0.75, func(): turn_to(angel, UNDER)],
		[TAKE_OFF + RISE, func(): act(demon, "Cheer", 1.6)],
		[PRESS - 0.75, func(): aim(demon, 0.85)],
		[PRESS - 0.1, _open_mouth],
		[PRESS, _shout],
		[PRESS + 0.09, _strike],
		[PRESS + 1.1, func(): shot(Vector3(0.2, 1.6, 6.4), Vector3(0.25, 0.95, 0.0), 38.0, 1.1)],
		[PRESS + 1.5, func(): go(angel, Vector3(0.1, 0.0, 0.1), 4.0)],
	]


func _fly() -> void:
	demon.flying = true
	_burn(true)


func _burn(on: bool) -> void:
	_wings.on = on
	_flames.emitting = on


# (a hand thrown out at it; in a round the shout has no movement of its own)
func _open_mouth() -> void:
	act(angel, "Spellcast_Shoot", 0.7)
	if angel.get("anim") != null:
		angel.anim.seek(0.14)


func _shout() -> void:
	rate = 0.45
	press("skill", angel, 0.4)
	var from := angel.position + HEAD
	SkillFx.show(self, "word", [w(from), (demon.position + MIDDLE - from).normalized() * Skills.word_range()])


# Out of the sky (main.gd "word", player.gd strike_down).
func _strike() -> void:
	_struck = true
	SkillFx.show(self, "struck", [w(demon.position)])
	_play_at(_tink, w(demon.position), 1.0)
	demon.flying = false
	_burn(false)
	act(demon, "Hit_B", 0.5)
	hop(demon, -Skills.WORD_DROP_SPEED)


func _land() -> void:
	_down = true
	rate = 1.0
	Effects.dust(_fx, w(demon.position), 0.9, 14)
	_shake = 0.35
	act(demon, "Sit_Floor_Down", 4.0)
	if demon.get("anim") != null:
		demon.anim.seek(0.25)


func _tick(_delta: float) -> void:
	if demon.flying:
		var k := smoothstep(0.0, 1.0, (t - TAKE_OFF) / RISE)
		demon.position = UNDER + Vector3(0.25 * sin(t * 1.7) * k, HIGH * k + 0.12 * sin(t * 4.0) * k, 0.0)
	elif _struck and not _down and not _falls.has(demon):
		_land()
	_wings.position = demon.position
