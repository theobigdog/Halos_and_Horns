# The Tutorial's clip for Fly (Dec 24). About 6 seconds:
#   1. A demon runs into a wall, an angel right behind it.
#   2. It holds the key (slowed down): up it goes on its flames, the Hatred over its head running down, and the angel
#      jumps for it in vain.
#   3. It lets go over the wall, falls, lands without a scratch, and gloats at the angel stuck on the other side.
# The flight is player.gd's own: its thrust, gravity, top speed and what a second of it costs.
extends "res://scripts/tutorial_stage.gd"

const Player = preload("res://scripts/player.gd")
const Models = preload("res://scripts/models.gd")
const FlySound = preload("res://scripts/fly_sound.gd")

const LANE := 0.6                            # the z they all run along
const DEMON_FROM := Vector3(-4.4, 0.0, LANE)
const FOOT := Vector3(-1.05, 0.0, LANE)      # the foot of the wall, on this side
const LAND := Vector3(3.0, 0.0, LANE)        # ...and where it comes down
const ANGEL_FROM := Vector3(-8.6, 0.0, LANE)
const WALL_X := 0.55
const PRESS := 1.05
const HOLD := 0.7                            # seconds of the flight's own time
const START_HATRED := 0.38                   # (it has been busy already: what a flight costs shows better)

var angel: Node3D
var demon: Node3D
var _fire: Node3D                            # at the demon's feet, like a player's: the flames and the wings' roar
var _flames: Node
var _wings: Node3D
var _key := {}
var _bar := {}
var _hatred := 1.0
var _up := -1.0                              # seconds since it took off, or -1
var _rise := 0.0                             # its speed upward (its own, not _falls: that knows no thrust)
var _high := 0.0                             # the camera's height, following the demon's


func _set_up() -> void:
	length = 5.6
	loud = -8.5
	angel = cast("angel", ANGEL_FROM, -PI / 2)
	demon = cast("demon", DEMON_FROM, -PI / 2)
	FlySound.warm()
	_fire = put(Node3D.new(), DEMON_FROM)
	_flames = Effects.fly_flames()
	_fire.add_child(_flames)
	_flames.position.y = 0.1
	Effects.flame_body(_flames, func() -> Array: return [demon, ""])
	Effects.tint_flames(_flames, Characters.trail_color("demon", look_of("demon")))
	_wings = FlySound.new()
	_wings.setup(true)
	_fire.add_child(_wings)


# A wall across the garden, its end toward us.
func _more_scenery() -> Array:
	return [func() -> Node3D:
		var wall := Models.make_row("dungeon/wall", Vector3.ONE, 3)
		wall.rotation.y = PI / 2
		wall.position = Vector3(WALL_X, 0.0, -0.4)    # (the first of the row: the rest go back from it)
		return wall,
	func() -> Node3D:
		var post := Models.instance("dungeon/pillar", Vector3(0.85, 1.05, 0.85))
		post.position = Vector3(WALL_X, 0.0, 1.45)
		return post]


func _play() -> Array:
	_up = -1.0
	_high = 0.0
	_hatred = START_HATRED
	_fly(false)
	return [
		[0.0, func(): go(demon, FOOT, PropLib.speed(""))],
		[0.0, func(): go(angel, FOOT + Vector3(-0.85, 0.0, 0.0))],
		[0.6, func(): turn_to(demon, ANGEL_FROM)],
		[0.75, func(): _bar = bar(demon, "hatred", _hatred, 4.0)],
		[PRESS, _take_off],
		[3.3, func(): turn_to(demon, angel.position)],
		[3.45, func(): act(demon, "Cheer", 1.5)],
		[3.9, func(): hop(angel)],
	]


func _fly(on: bool) -> void:
	demon.flying = on
	_flames.emitting = on
	_wings.on = on


func _take_off() -> void:
	_key = press("skill", demon, 9.0, true)
	rate = 0.5
	_up = 0.0
	_rise = 0.0
	_fly(true)
	turn_to(demon, LAND)


func _let_go() -> void:
	_key["to"] = t
	wait_key("skill", demon, 0.7)            # (the key, up again)
	rate = 0.85
	_fly(false)


# Up while the key is held, then as anything falls (player.gd _physics_step).
func _flight(delta: float) -> void:
	_up += delta
	var pull := -GRAVITY * (FALL_MULT if _rise < 0.0 and not demon.flying else 1.0)
	if demon.flying:
		pull += Player.FLY_THRUST
		_hatred -= Player.HATRED_FLY_DRAIN * delta / Player.HATRED_MAX
	demon.position.y += (_rise + 0.5 * pull * delta) * delta
	_rise = minf(_rise + pull * delta, Player.FLY_MAX_RISE)
	demon.position.x = lerpf(FOOT.x, LAND.x, smoothstep(0.5, 1.9, _up))   # (over the wall once it is high enough)
	if demon.flying and _up >= HOLD:
		_let_go()
	elif not demon.flying and demon.position.y <= 0.0:
		demon.position = LAND
		_up = -1.0
		rate = 1.0


func _tick(delta: float) -> void:
	if _up >= 0.0:
		_flight(delta)
	if t > 0.75:
		_hatred += Player.HATRED_REGEN * delta / Player.HATRED_MAX
		_bar["value"] = _hatred
	if _up > 0.45 and _up < 0.6 and not _falls.has(angel):
		hop(angel)
	_fire.position = demon.position
	# the camera goes up with the demon, standing back as it does
	_high = lerpf(_high, demon.position.y, 1.0 - exp(-9.0 * delta))
	var h := _high / 4.7
	shot(Vector3(-3.3, 3.1 + 1.3 * h, 9.0 + 2.4 * h), Vector3(-0.35 + 0.2 * h, 1.3 + 2.05 * h, 0.0))
