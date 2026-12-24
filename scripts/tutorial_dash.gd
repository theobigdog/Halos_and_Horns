# The Tutorial's clip for the Flying Dash (Dec 24). About 7 seconds:
#   1. A demon runs, the angel can't catch up: the key goes down and he flies after it, fist first (slowed down until just
#      after the punch). It's hurt and knocked on ahead.
#   2. The demon flutters up onto a wall and jeers from there, where nobody can get at it.
#   3. The key again (the dash is ready again by then): up through the air, and off the wall it goes. The angel stays up there.
# The reach, the damage and the shove are skills.gd's, the effects a round's.
extends "res://scripts/tutorial_stage.gd"

const Models = preload("res://scripts/models.gd")
const FlySound = preload("res://scripts/fly_sound.gd")

const DASH_SPEED := 22.0                     # (player.gd's tuning: "dash_speed"...
const DASH_TIME := 0.4                       # ..."dash_time")
const DASH_TRAIL := 8.8                      # (main.gd's: how far the sparkles behind a dash go)
const CHEST := Vector3(0.0, 0.9, 0.0)        # what must pass near a demon's middle (main.gd _tick_dashes)
const MIDDLE := Vector3(0.0, 0.5, 0.0)
const Z := -0.3                              # it all happens along this line
const FIRST := 0.65
const SECOND := 4.75                         # (over the dash's cooldown after the first)
const SLOW := 0.4
const PUNCH_AT := 1.0                        # where the demon is when the first punch lands
const WALL := Vector3(7.0, 0.0, Z)           # the wall: 3 m long, 3 m tall
const PERCH := Vector3(5.95, 3.0, Z)         # the demon's place on it
const FLUTTER := 2.45                        # when it flies up there...
const FLUTTER_TIME := 0.85                   # ...and how long that takes

static var _tink: AudioStreamWAV              # what a round plays to whoever lands a hit (main.gd "hit")

var angel: Node3D
var demon: Node3D
var _wings: Node3D                           # the sound of its flight
var _flames: Node3D                          # ...and the fire under it
var _dash := Vector3.ZERO                    # the way the dash goes, while it lasts...
var _left := 0.0                             # ...and for how much longer
var _hits := 0
var _carry := 0.0                            # what is left of the angel's speed after a punch
var _from := Vector3.ZERO                    # where the demon takes off
var _climb := -1.0                           # the angel pulling himself up onto the wall: how far through, 0 to 1
var _climb_from := Vector3.ZERO
var _mid := 0.0                              # the camera's middle, following the chase


func _set_up() -> void:
	length = 7.3
	loud = -8.5
	if _tink == null:
		_tink = Sfx.hit_sound()
	# (the first punch lands a quarter of a second into the dash: everybody starts where that works out)
	var into := 0.24
	var run := PropLib.speed("")
	var demon_x := PUNCH_AT - run * (FIRST + into)
	var angel_x := PUNCH_AT - Skills.dash_hit_reach() - DASH_SPEED * Skills.dash_speed_mult() * into - 6.0 * FIRST
	angel = cast("angel", Vector3(angel_x, 0.0, Z), -PI / 2)
	demon = cast("demon", Vector3(demon_x, 0.0, Z), -PI / 2)
	FlySound.warm()
	_wings = FlySound.new()
	_wings.setup(true)
	_stage.add_child(_wings)
	_flames = Effects.fly_flames()
	_flames.position.y = 0.1
	Effects.flame_body(_flames, func() -> Array: return [demon, ""])
	Effects.tint_flames(_flames, Characters.trail_color("demon", look_of("demon")))
	_wings.add_child(_flames)


func _more_scenery() -> Array:
	return [func() -> Node3D:
		var wall: Node3D = Models.instance("dungeon/wall")
		wall.position = WALL
		return wall]


func _play() -> Array:
	_dash = Vector3.ZERO
	_left = 0.0
	_hits = 0
	_carry = 0.0
	_climb = -1.0
	_mid = (angel.position.x + demon.position.x) / 2.0
	_burn(false)
	go(demon, Vector3(20.0, 0.0, Z), PropLib.speed(""))
	go(angel, Vector3(20.0, 0.0, Z))
	return [
		[FIRST, _press],
		[1.55, _get_up],
		[FLUTTER - 0.2, func(): turn_to(demon, PERCH)],
		[FLUTTER, _take_off],
		[FLUTTER + 0.1, func(): shot(Vector3(7.1, 2.0, 9.8), Vector3(5.1, 2.25, 0.0), 38.0, 1.0)],
		[FLUTTER + FLUTTER_TIME + 0.05, func(): turn_to(demon, angel.position)],
		[2.6, func(): go(angel, Vector3(2.1, 0.0, Z), 3.0)],
		[3.4, func(): act(demon, "Cheer", 1.6)],
		[SECOND, _press],
		[6.0, func(): act(angel, "Cheer", 1.6)],
	]


# The dash: straight at the demon, wherever it is.
func _press() -> void:
	stop(angel)
	rate = SLOW
	press("skill", angel.position + Vector3(-0.1, 2.75, 0.0), 0.3)   # (it stays where he took off: out of the punch's way)
	var chest := angel.position + CHEST
	var there := demon.position + MIDDLE
	_dash = (there - chest).normalized()
	_left = DASH_TIME
	angel.rotation.y = toward(angel.position, demon.position)
	Effects.sparkle_trail(_fx, w(angel.position + MIDDLE), w(angel.position + MIDDLE + _dash * DASH_TRAIL))
	# (the fist is all the way out in the middle of the "burst": as he gets there, by the wall's clock as bodies move)
	var until := (chest.distance_to(there) - Skills.dash_hit_reach()) / (DASH_SPEED * Skills.dash_speed_mult())
	if going(demon):
		until = 0.24
	if angel.has_method("dash_punch"):
		angel.dash_punch(2.0 * until / SLOW, true)


# The punch (main.gd _tick_dashes): hurt, and knocked on ahead.
func _punch() -> void:
	_hits += 1
	_left = 0.0
	var away := Vector3(_dash.x, 0.0, _dash.z).normalized()
	SkillFx.show(self, "hit_blast", [w(demon.position + MIDDLE)])
	_play_at(_tink, w(demon.position), 1.0)
	stop(demon)
	flinch(demon)
	pop(demon, "-%d" % Skills.dash_damage())
	demon.rotation.y = toward(demon.position, demon.position - away)
	act(demon, "Death_A", 1.4 if _hits == 1 else 4.0)
	go(demon, demon.position + away * Skills.dash_push(), Skills.dash_push() / 0.3, false)
	if _hits == 1:
		_carry = 7.0
	else:
		_climb = 0.0
		_climb_from = angel.position


# It sits up from where it fell, then stands (the two moves are a little apart: the body goes along).
func _get_up() -> void:
	act(demon, "Sit_Floor_StandUp", 0.95)
	tween().tween_property(demon, "position", demon.position + Vector3(0.75, 0.0, 0.0), 0.1)


func _take_off() -> void:
	_from = demon.position
	demon.flying = true
	_burn(true)


func _burn(on: bool) -> void:
	_wings.on = on
	_flames.emitting = on


func _tick(delta: float) -> void:
	if rate < 1.0 and _left <= 0.0:          # (a moment longer slowed down after the punch lands)
		rate = move_toward(rate, 1.0, delta * 5.0)
	if _left > 0.0:
		angel.position += _dash * DASH_SPEED * Skills.dash_speed_mult() * delta
		_left -= delta
		if (angel.position + CHEST).distance_to(demon.position + MIDDLE) <= Skills.dash_hit_reach():
			_punch()
	elif _carry > 0.0:
		angel.position.x += _carry * delta
		_carry = move_toward(_carry, 0.0, 20.0 * delta)
	elif _climb >= 0.0 and _climb < 1.0:
		# (caught the edge: up first, then over it, as player.gd's _mantle_step does)
		_climb = minf(_climb + delta / 0.35, 1.0)
		angel.position.y = lerpf(_climb_from.y, PERCH.y, clampf(_climb / 0.65, 0.0, 1.0))
		angel.position.x = lerpf(_climb_from.x, PERCH.x + 0.35, clampf((_climb - 0.45) / 0.55, 0.0, 1.0))
	if demon.flying:
		var k := (t - FLUTTER) / FLUTTER_TIME
		if k >= 1.0:
			demon.flying = false
			_burn(false)
			demon.position = PERCH
		else:
			k = smoothstep(0.0, 1.0, k)
			var top := Vector3(_from.x, 4.4, Z)
			demon.position = _from.lerp(top, k).lerp(top.lerp(PERCH, k), k)
	elif _hits == 2 and demon.position.x > WALL.x + 1.6 and demon.position.y > 0.0 and not _falls.has(demon):
		_falls[demon] = 0.0                   # off the end of the wall
	_wings.position = demon.position
	if t < FLUTTER:                           # the camera runs along with the chase
		_mid = lerpf(_mid, (angel.position.x + demon.position.x) / 2.0, 1.0 - exp(-9.0 * delta))
		# (a little from behind at first: the hedge ends not far to the left of where they start)
		var behind := lerpf(2.6, 0.0, smoothstep(0.2, 1.6, t))
		shot(Vector3(_mid - behind, 1.9, 8.5), Vector3(_mid + 0.3, 1.05, 0.0))
