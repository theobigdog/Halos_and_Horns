# The Tutorial's clip for the Hatred Neutralizer (Dec 24). About 5.3 seconds:
#   1. A demon takes off and hangs in the air, out of reach, its Hatred burning.
#   2. The angel's pulse washes over it: the bar is empty at once, the flames go out, and it drops.
#   3. It runs off on foot, while the angel has to wait for the Blessing to come back.
# Every number is the game's own (skills.gd, player.gd), and what is seen and heard is the round's own (skill_fx.gd). That
# the angel is worn out only shows on their own screen in a round (no Blessing, no throwing, the "Exhausted" icon): here
# it is the bar over their head.
extends "res://scripts/tutorial_stage.gd"

const FlySound = preload("res://scripts/fly_sound.gd")
const NeutralizeFx = preload("res://scripts/neutralize_fx.gd")

const START := Vector3(-6.4, 0.0, 1.2)
const STAND := Vector3(-4.0, 0.0, 0.9)
const DEMON_AT := Vector3(-0.4, 0.0, 0.2)
const HANG := Vector3(1.9, 2.4, -0.1)       # where it hangs in the air
const OFF := 0.3                             # it takes off
const PRESS := 1.95
const EYES := 1.5                            # the pulse leaves from the angel's head
# player.gd: a full bar 100; Hatred comes back 4 a second and flying burns 22; Blessing comes back 18 a second
const HATRED_BACK := 0.04
const HATRED_BURN := 0.22
const BLESSING_BACK := 0.18

var angel: Node3D
var demon: Node3D
var _hatred := {}
var _blessing := {}
var _flier: Node3D                           # (carries the demon's flames and their roar)
var _flames: Node
var _wings: Node
var _hit_at := INF


func _set_up() -> void:
	length = 5.3
	loud = -0.5
	angel = cast("angel", START, -PI / 2)
	demon = cast("demon", DEMON_AT, PI / 2)


func _play() -> Array:
	_hit_at = INF
	_flier = Node3D.new()
	put(_flier, DEMON_AT)
	_own.append(_flier)
	_flames = Effects.fly_flames()
	_flier.add_child(_flames)
	_flames.position.y = 0.1
	Effects.flame_body(_flames, func() -> Array: return [demon, ""])
	Effects.tint_flames(_flames, Characters.trail_color("demon", look_of("demon")))
	_wings = FlySound.new()
	_wings.setup(true, -8.0)   # (softer than in a round: the camera is close, and the pulse should stand out)
	_flier.add_child(_wings)
	_hatred = bar(demon, "hatred")
	go(angel, STAND)
	shot(Vector3(-1.0, 2.1, 9.4), Vector3(-1.0, 1.85, 0.0), 36.0)
	return [
		[OFF, func(): _fly(true)],
		[1.1, func(): turn_to(demon, STAND)],
		[1.4, func(): _blessing = bar(angel, "blessing")],
		[PRESS, _pulse],
		[2.75, func(): tag(angel, "out of breath", PRESS + Skills.exhaust_time() - t + 0.25, "plain")],
		[3.0, func(): go(demon, Vector3(12.0, 0.0, 0.6), PropLib.speed(""))],
		[3.3, func(): shot(Vector3(-2.9, 1.8, 6.6), Vector3(-3.0, 1.25, 0.0), 36.0, 0.9)],
	]


# As everyone sees a demon fly (remote_player.gd set_flying).
func _fly(on: bool) -> void:
	demon.flying = on
	_flames.emitting = on
	_wings.on = on


# main.gd _neutralize.
func _pulse() -> void:
	press("skill", angel.position + Vector3(1.0, 2.75, 0.0), 0.6)   # (clear of the bar and of the pulse)
	act(angel, ["Spellcast_Shoot", "Throw"], 0.8)
	var from := angel.position + Vector3.UP * EYES
	var aim := (demon.position + Vector3.UP * 0.6 - from).normalized()
	var wait := NeutralizeFx.front_delay((demon.position - from).dot(aim), Skills.neutralize_range())
	SkillFx.show(self, "neutralized", [w(demon.position), Bodies.height_for("demon"), wait])
	SkillFx.show(self, "neutralize", [w(from), aim * Skills.neutralize_range()])
	_hit_at = t + wait
	_blessing["value"] = 0.0


func _washed() -> void:
	_hit_at = INF
	_hatred["value"] = 0.0
	_fly(false)
	hop(demon, 0.0)


func _tick(delta: float) -> void:
	if t >= _hit_at:
		_washed()
	if demon.flying:
		var k := smoothstep(0.0, 1.0, clampf((t - OFF) / 1.15, 0.0, 1.0))
		demon.position = DEMON_AT.lerp(HANG, k) + Vector3.UP * sin((t - OFF) * 4.2) * 0.12 * k
		_hatred["value"] = maxf(_hatred["value"] - (HATRED_BURN - HATRED_BACK) * delta, 0.0)
	elif t > PRESS:
		_hatred["value"] = minf(_hatred["value"] + HATRED_BACK * delta, 1.0)
	_flier.position = demon.position
	if t > PRESS + Skills.exhaust_time():
		_blessing["value"] = minf(_blessing["value"] + BLESSING_BACK * delta, 1.0)
