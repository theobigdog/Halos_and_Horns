# The Tutorial's clip for the Holy Kick (Dec 24). About 8 seconds:
#   1. A demon runs at the angel, close enough to touch: the key goes down, one boot, and it flies off backward.
#   2. It gets up, turns into a barrel and has another go.
#   3. The key again (the kick is ready again by then): the barrel flies just as far, and a dazed demon tumbles out.
# The reach, the damage and how far it flies are skills.gd's, the effects a round's. (The movement of the leg is a stand-in:
# in a round only the swing and the puff are seen.)
extends "res://scripts/tutorial_stage.gd"

const HERE := Vector3(-3.1, 0.0, 0.3)        # the angel
const NEAR := 1.2                           # how close the demon gets (Skills.KICK_RANGE would do)
const FROM := Vector3(4.4, 0.0, 0.3)         # where it comes from
const FIRST := 1.45
const SECOND := 5.75                          # (over the kick's cooldown after the first)
const PROPS := [["crate", Vector3(-1.5, 0, -1.9), 0.3], ["pumpkin", Vector3(-0.3, 0, -2.2), 0.9], ["barrel", Vector3(2.6, 0, -2.0), 0.0],
		["crate", Vector3(3.7, 0, -2.3), -0.2]]

static var _tink: AudioStreamWAV              # what a round plays to whoever lands a hit (main.gd "hit")

var angel: Node3D
var demon: Node3D
var _barrel: Loose
var _slow_until := 0.0


func _set_up() -> void:
	length = 7.9
	loud = 12.0
	if _tink == null:
		_tink = Sfx.hit_sound()
	angel = cast("angel", HERE, -PI / 2 - 0.15)
	demon = cast("demon", FROM, PI / 2)


func _play() -> Array:
	_barrel = null
	_slow_until = 0.0
	for p in PROPS:
		prop(p[0], p[1], p[2])
	shot(Vector3(0.0, 2.0, 8.6), Vector3(0.05, 1.0, 0.0))
	var run := PropLib.speed("")
	var roll := PropLib.speed("barrel")
	var contact := HERE + Vector3(NEAR, 0.0, 0.0)
	var landed := contact.x + _push()
	return [
		[FIRST - (FROM.x - contact.x) / run, func(): go(demon, contact, run)],
		[FIRST - 0.16, _swing_leg],
		[FIRST, func(): _boot(demon)],
		[FIRST + 0.02, func(): shot(Vector3(1.0, 2.2, 9.7), Vector3(1.05, 1.05, 0.0), 38.0, 0.35)],
		[FIRST + 1.35, _get_up],
		[FIRST + 2.4, _hide],
		[SECOND - (landed - contact.x) / roll, func(): go(_barrel, contact, roll, false)],
		[SECOND - 0.16, _swing_leg],
		[SECOND, func(): _boot(_barrel)],
		[SECOND + 0.75, _tumble_out],
		[SECOND + 1.0, func(): act(angel, "Cheer", 1.6)],
	]


func _push() -> float:
	return Skills.KICK_PUSH * GameRules.f("kick_push")


# (from halfway through the wind-up: the foot is out as the key goes down)
func _swing_leg() -> void:
	act(angel, "Unarmed_Melee_Attack_Kick", 0.75)
	if angel.get("anim") != null:
		angel.anim.seek(0.18)


# The kick (main.gd "kick"): hurt, and off it flies.
func _boot(who: Node3D) -> void:
	rate = 0.3
	_slow_until = t + 0.11
	press("skill", HERE + Vector3(0.1, 2.6, 0.0), 0.3)   # (over his head: beside it the number comes up)
	Effects.swing(_fx, w(angel.position + Vector3.UP * 0.75), Vector3.RIGHT)
	SkillFx.show(self, "kick", [w(who.position + Vector3.UP * 0.6)])
	_play_at(_tink, w(who.position), 1.0)
	flinch(who)
	pop(who, "-%d" % roundi(Skills.KICK_DAMAGE * GameRules.f("kick_damage")))
	if who == demon:
		act(demon, "Death_A", 1.3)
	go(who, who.position + Vector3.RIGHT * _push(), _push() / 0.3, false)


# It sits up from where it fell, then stands (the two moves are a little apart: the body goes along).
func _get_up() -> void:
	act(demon, "Sit_Floor_StandUp", 1.1)
	tween().tween_property(demon, "position", demon.position + Vector3(0.75, 0.0, 0.0), 0.1)


func _hide() -> void:
	demon.position.x = HERE.x + NEAR + _push()
	_barrel = hide_as(demon, "barrel")
	tag(_barrel, "a demon")


func _tumble_out() -> void:
	marks = marks.filter(func(m): return m["what"] != "tag")
	unhide(demon, _barrel)
	demon.rotation.y = PI / 2
	act(demon, "Sit_Floor_Down", 3.0)
	if demon.get("anim") != null:
		demon.anim.seek(0.3)


func _tick(_delta: float) -> void:
	if rate < 1.0 and t >= _slow_until:
		rate = 1.0
