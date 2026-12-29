# The Tutorial's clip for Leap of Faith and its Cloud Stomp (Dec 23-24): the one to copy for another. About 6 seconds:
#   1. A demon turns into a barrel among other props.
#   2. The angel leaps sky high, and at the top (slowed down for a moment) presses the key: down onto the pile. Everything
#      flies, and the barrel that is a demon is hurt and shoved.
#   3. The demon gives up hiding and runs, the angel after it.
# Every number is the game's own (skills.gd), and what is seen and heard is the round's own (skill_fx.gd): a change to the
# skill changes the clip.
extends "res://scripts/tutorial_stage.gd"

const START := Vector3(-3.9, 0.0, 0.9)       # where the angel stands
const PILE := Vector3(-0.35, 0.0, 0.2)       # ...and comes down
const DEMON_AT := Vector3(1.15, 0.0, 0.75)   # the barrel that is a demon
const PROPS := [["crate", Vector3(-1.75, 0, -0.75), 0.3], ["barrel", Vector3(-0.35, 0, -1.55), 0.0],
		["crate", Vector3(1.25, 0, -1.15), -0.25], ["pumpkin", Vector3(-1.1, 0, 1.6), 0.9]]
const JUMP := 1.7
const PRESS := 2.68                          # just past the top
const TAKE_OFF := 10.0                       # dB: the take-off is that soft beside the stomp, so up with it till the key is pressed

var angel: Node3D
var demon: Node3D
var _barrel: Loose
var _peak := 0.0                             # the highest it got (what the stomp counts)
var _slam := false
var _high := 0.0                             # the camera's height, following the angel's
var _wide := 0.0                             # ...and standing back for the shockwave


func _set_up() -> void:
	length = 6.3
	loud = -7.0
	angel = cast("angel", START, -PI / 2 - 0.5)
	demon = cast("demon", DEMON_AT, PI + 0.5)


func _play() -> Array:
	_peak = 0.0
	_slam = false
	_high = 0.0
	_wide = 0.0
	_sounds_at(loud + TAKE_OFF)
	for p in PROPS:
		prop(p[0], p[1], p[2])
	return [
		[0.9, _hide],
		[JUMP, _jump],
		[JUMP + 0.45, func(): wait_key("skill", angel, PRESS - t)],
		[2.4, func(): rate = 0.32],
		[PRESS, _press],
		[4.7, _give_up],
		[5.2, func(): go(angel, Vector3(9.0, 0.0, 0.9))],
	]


func _hide() -> void:
	_barrel = hide_as(demon, "barrel")
	tag(_barrel, "a demon")


func _jump() -> void:
	hop(angel, Skills.LEAPER_JUMP)
	SkillFx.leap_of(self, angel)
	press("jump", angel, 0.45)


func _press() -> void:
	rate = 1.0
	_sounds_at(loud)
	_slam = true
	press("skill", angel, 0.2)   # (gone before the number comes up)


func _give_up() -> void:
	marks.clear()
	unhide(demon, _barrel)
	go(demon, Vector3(12.0, 0.0, 0.9), PropLib.speed(""))


# The landing (main.gd "stomp"): who it hurts here, and what everyone sees and hears.
func _land() -> void:
	_slam = false
	var at := Vector3(angel.position.x, 0.0, angel.position.z)
	var off := _barrel.position - at
	_barrel.set_meta("spared", true)         # (its shove is its own)
	SkillFx.show(self, "stomp", [w(at), _peak])
	SkillFx.show(self, "hit_blast", [w(_barrel.position + Vector3.UP * 0.4)])
	ring(at, Skills.stomp_radius(_peak))
	flinch(_barrel)
	pop(_barrel, "-%d" % Skills.stomp_damage(Vector2(off.x, off.z).length(), _peak))
	shove(_barrel, _barrel.position + Vector3(off.x, 0.0, off.z).normalized() * Skills.stomp_push())


func _tick(delta: float) -> void:
	if _falls.has(angel):
		if _slam:
			_falls[angel] = -Skills.STOMP_SPEED
		elif t > JUMP:                       # (steering over the pile on the way up)
			var f := smoothstep(0.0, 1.0, clampf((t - JUMP) / (PRESS - 0.08 - JUMP), 0.0, 1.0))
			angel.position.x = lerpf(START.x, PILE.x, f)
			angel.position.z = lerpf(START.z, PILE.z, f)
		_peak = maxf(_peak, angel.position.y)
	elif _slam:
		_land()
	# the camera goes up with the angel, and stands back for the landing
	_high = lerpf(_high, angel.position.y, 1.0 - exp(-11.0 * delta))
	_wide = move_toward(_wide, 1.0 if t > PRESS else 0.0, delta * 2.5)
	var h := maxf(_high / 5.45, smoothstep(0.0, 1.0, _wide) * 0.3)
	shot(Vector3(-0.25 * (1.0 - h), 2.5 + 0.9 * h, 9.9 + 3.6 * h), Vector3(-0.25 * (1.0 - h), 1.15 + 2.65 * _high / 5.45 + 0.1 * h, 0.0))
