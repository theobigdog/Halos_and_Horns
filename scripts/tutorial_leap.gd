# The Tutorial's clip for Leap of Faith and its Cloud Stomp (the sample, Dec 23). About 8 seconds:
#   1. A demon turns into a barrel among other props.
#   2. The angel jumps and presses the key straight away: too low, a puff and nothing else.
#   3. Another jump, waiting for the top this time (slowed down for a moment), the key, and down onto the pile: everything
#      flies, and the barrel that is a demon is hurt, shoved and stunned.
#   4. The demon gives up hiding and runs, the angel after it.
# Every number is the game's own (skills.gd: how high the jump, how fast the slam, how far it reaches, what it does), so a change to the skill changes the clip. The landing itself is main.gd fx "stomp", copied here: before the
# other clips are made, that part of main.gd should move into a file both use, so it can never differ.
extends "res://scripts/tutorial_stage.gd"

const StompSounds = preload("res://scripts/stomp_sounds.gd")

const START := Vector3(-3.9, 0.0, 0.9)       # where the angel stands
const PILE := Vector3(-0.35, 0.0, 0.2)       # ...and comes down
const DEMON_AT := Vector3(1.15, 0.0, 0.75)   # the barrel that is a demon
const PROPS := [["crate", Vector3(-1.75, 0, -0.75), 0.3], ["barrel", Vector3(-0.35, 0, -1.55), 0.0],
		["crate", Vector3(1.25, 0, -1.15), -0.25], ["pumpkin", Vector3(-1.1, 0, 1.6), 0.9]]
const HIDE := 0.95
const EARLY_JUMP := 1.75
const EARLY_PRESS := 1.93                    # about 1.9 m up
const JUMP := 3.35
const PRESS := 4.33                          # just past the top
const SLOW := [4.05, 4.33, 0.32]             # from, to, how fast the clock runs meanwhile
const OUT := 6.35                            # the demon gives up hiding

var peak := 0.0                              # the highest it got this jump (what the stomp counts)
var _y := 0.0
var _vy := 0.0
var _up := false
var _slam := false
var _barrel: Loose
var _run := -1.0                             # since when the demon has been running
var _hop: Tween
var _shake := 0.0
var _wide := 0.0                             # ...and standing back for the shockwave
var _high := 0.0                             # the camera's height, following the angel's


func _set_up() -> void:
	length = 7.9
	angel = Bodies.make("angel", Characters.default_outfit("angel"))
	demon = Bodies.make("demon", Characters.default_outfit("demon"))
	put(angel, START, 0.0)
	put(demon, DEMON_AT, 0.0)
	_camera(0.0)


func _play() -> Array:
	peak = 0.0
	_y = 0.0
	_vy = 0.0
	_up = false
	_slam = false
	_run = -1.0
	_wide = 0.0
	angel.position = START
	angel.rotation.y = -PI / 2 - 0.5    # (a body faces -Z: toward the pile, and a little toward us)
	demon.position = DEMON_AT
	demon.rotation.y = PI + 0.5
	demon.visible = true
	for p in PROPS:
		prop(p[0], p[1], p[2])
	return [
		[HIDE, _hide],
		[EARLY_JUMP, _jump],
		[EARLY_PRESS, _press],
		[JUMP, _jump],
		[PRESS, _press],
		[OUT, _give_up],
	]


func _hide() -> void:
	Effects.transform_poof(_stage, _stage.to_global(DEMON_AT), Bodies.height_for("demon"))
	demon.visible = false
	_barrel = prop("barrel", DEMON_AT, 0.0)
	say("hidden")


func _jump() -> void:
	_up = true
	_vy = Skills.LEAPER_JUMP
	peak = 0.0
	say("press:jump")


func _press() -> void:
	_slam = true
	_vy = -Skills.STOMP_SPEED
	say("press:skill")


func _give_up() -> void:
	if not is_instance_valid(_barrel):
		return
	var at := _barrel.position
	at.y = 0.0
	_barrel.queue_free()
	_barrel = null
	Effects.transform_poof(_stage, _stage.to_global(at), Bodies.height_for("demon"))
	demon.position = at
	demon.rotation.y = -PI / 2
	demon.visible = true
	_run = t + 0.25
	say("found")


# The landing: main.gd's "stomp" (who it hurts) and its fx (what everyone sees), with the game's own numbers.
func _land() -> void:
	var at := Vector3(angel.position.x, 0.0, angel.position.z)
	var drop := peak
	if drop < Skills.stomp_min_drop():
		Effects.dust(_stage, _stage.to_global(at), 0.8, 8)
		say("sound:thud")
		say("low")
		return
	var reach := Skills.stomp_radius(drop)
	var k := clampf(drop / Skills.STOMP_FULL_HEIGHT, 0.0, 1.0)
	var here := _stage.to_global(at)
	Effects.puff(_stage, here + Vector3.UP * 0.2, Color(1.0, 1.0, 1.0, 0.75), reach * 1.2)
	for i in 10:
		var a := TAU * i / 10.0
		Effects.puff(_stage, here + Vector3(cos(a), 0.3, sin(a)) * reach * 0.8, Color(1.0, 0.97, 0.8, 0.6), 1.6)
	Effects.puff(_stage, here + Vector3.UP * 0.6, Color(1.0, 0.95, 0.7, 0.6), 2.0)
	Effects.dust(_stage, here, reach * 0.5, 24)
	_shake = 0.3 + 0.5 * k
	say("sound:boom")
	say("boom:%.2f" % reach)
	# the demon: hurt (most in the middle), and shoved outward
	var off := DEMON_AT - at
	var dmg := Skills.stomp_damage(Vector2(off.x, off.z).length(), drop)
	if is_instance_valid(_barrel):
		_own.erase(_barrel)                  # (the shove below is its own: not the blast's as well)
		blast(at, Skills.stomp_prop_radius(drop), 5.0 + 5.0 * k)
		_own.append(_barrel)
		var hit := DemonBlast.new()
		hit.small = true
		_stage.add_child(hit)
		hit.position = DEMON_AT + Vector3.UP * 0.4
		var to := DEMON_AT + Vector3(off.x, 0.0, off.z).normalized() * Skills.stomp_push()
		var tw := _barrel.create_tween()
		tw.tween_property(_barrel, "position", to, 0.3)
		var look: Node3D = _barrel.get_child(0)
		var full := look.scale
		var sq := _barrel.create_tween()     # (the squash a hit demon gives: bot_demon.take_hit)
		sq.tween_property(look, "scale", full * Vector3(1.15, 0.85, 1.15), 0.06)
		sq.tween_property(look, "scale", full, 0.1)
		say("hurt:%d" % dmg)


func _tick(delta: float) -> void:
	rate = SLOW[2] if t >= SLOW[0] and t < SLOW[1] else 1.0
	if _up:
		if _slam:
			_vy = -Skills.STOMP_SPEED
		else:
			_vy -= GRAVITY * (FALL_MULT if _vy < 0.0 else 1.0) * delta
			if t > JUMP:                     # (steering over the pile on the way up)
				var f := smoothstep(0.0, 1.0, clampf((t - JUMP) / (PRESS - 0.08 - JUMP), 0.0, 1.0))
				angel.position.x = lerpf(START.x, PILE.x, f)
				angel.position.z = lerpf(START.z, PILE.z, f)
		_y += _vy * delta
		peak = maxf(peak, _y)
		if _y <= 0.0:
			_y = 0.0
			_up = false
			if _slam:
				_slam = false
				_land()
		angel.position.y = _y
	if _run >= 0.0 and t > _run:
		demon.position.x += PropLib.speed("") * delta
		if t > _run + 0.25:
			angel.position.x += 6.0 * delta
			angel.position.z = lerpf(angel.position.z, demon.position.z, 1.0 - exp(-3.0 * delta))
	_camera(delta)


func _camera(delta: float) -> void:
	_high = lerpf(_high, _y, 1.0 - exp(-11.0 * delta)) if delta > 0.0 else 0.0
	_wide = move_toward(_wide, 1.0 if t > PRESS else 0.0, delta * 2.5) if delta > 0.0 else 0.0
	var h := maxf(_high / 5.45, smoothstep(0.0, 1.0, _wide) * 0.3)
	var from := Vector3(-0.25 * (1.0 - h), 2.5 + 0.9 * h, 9.9 + 3.6 * h)
	var at := Vector3(-0.25 * (1.0 - h), 1.15 + 2.65 * _high / 5.45 + 0.1 * h, 0.0)
	_shake = maxf(_shake - delta * 1.6, 0.0)
	var s := Vector3(sin(t * 71.0), sin(t * 93.0 + 1.0), 0.0) * _shake * _shake * 0.35
	cam.fov = 38.0
	cam.position = from + s
	cam.look_at(_stage.to_global(at + s * 0.6))
