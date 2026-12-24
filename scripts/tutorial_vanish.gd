# The Tutorial's clip for Invisibility (Dec 24). About 8.5 seconds:
#   1. An angel is right on a demon's heels. The demon touches the power-up, and is gone.
#   2. We see it as its own player does, a faint ghost: it walks past under the angel's nose, who looks everywhere and
#      then runs off the wrong way.
#   3. Its time is up: there it is again, somewhere else.
# How long it lasts is the game's own (powerups.gd vanish_time), and so is the ghost (player.gd _ghostly).
extends "res://scripts/tutorial_stage.gd"

const Player = preload("res://scripts/player.gd")

const START := Vector3(-4.3, 0.0, 0.6)
const ANGEL_FROM := Vector3(-7.4, 0.0, 0.5)
const GEM := Vector3(-0.7, 0.0, 0.6)
const STOPS := Vector3(0.4, 0.0, -0.1)        # where the angel stands and looks
const AWAY := Vector3(3.6, 0.0, 0.5)         # where the demon turns up again
const PROPS := [["barrel", Vector3(4.6, 0, -0.5), 0.0], ["crate", Vector3(3.7, 0, -1.2), 0.3], ["pumpkin", Vector3(-2.6, 0, -1.7), 0.9],
		["crate", Vector3(-3.7, 0, -1.9), -0.2]]

static var _chime: AudioStreamWAV

var demon: Node3D
var angel: Node3D
var _ghost := false
var _gone_at := -1.0                         # when it vanished, else -1
var _label: Dictionary


func _set_up() -> void:
	length = 8.6
	loud = 10.5
	if _chime == null:                       # (main.gd's "powerup": what the one who takes it hears)
		_chime = Sfx.voice([[660, 990, 0.12, 0.8, 0.0], [990, 1320, 0.18, 0.7, 0.0]], 0.2, 0.0, 0.02, 0.02)
	demon = cast("demon", START, -PI / 2)
	angel = cast("angel", ANGEL_FROM, -PI / 2)


func _play() -> Array:
	_ghostly(false)
	_gone_at = -1.0
	for p in PROPS:
		prop(p[0], p[1], p[2])
	pickup("vanish", GEM)
	shot(Vector3(-1.2, 2.6, 7.6), Vector3(-1.1, 1.0, 0.0))
	go(demon, GEM + Vector3(0.1, 0.0, 0.0), PropLib.speed(""))
	go(angel, STOPS, Player.ANGEL_SPEED * Player.RUN_MULTIPLIER)
	return [
		[0.9, func(): shot(Vector3(0.4, 2.9, 6.3), Vector3(0.4, 0.95, 0.0), 37.0, 0.9)],
		[1.1, func(): pop(angel, "?", "plain", 1.3)],
		[1.15, func(): turn_to(angel, Vector3(-4.0, 0.0, 1.5))],
		[1.2, func(): _label = tag(demon, "invisible")],
		[1.75, func(): go(demon, Vector3(1.75, 0.0, 1.4), 2.1)],     # (right under its nose)
		[2.0, func(): turn_to(angel, Vector3(2.0, 0.0, -4.0))],
		[2.85, func(): turn_to(angel, demon.position)],              # (face to face, and it sees nothing)
		[2.95, _tease],
		[3.05, func(): hop(demon, 3.4)],
		[3.75, func(): hop(demon, 3.4)],
		[3.2, func(): pop(angel, "?", "plain", 1.3)],
		[4.3, func(): go(angel, Vector3(-9.0, 0.0, 0.3), Player.ANGEL_SPEED)],
		[4.75, func(): go(demon, AWAY, 1.9)],
		[4.9, func(): shot(Vector3(3.0, 1.8, 5.4), Vector3(3.2, 0.9, 0.0), 36.0, 1.6)],
		[6.1, func(): turn_to(demon, Vector3(3.0, 0.0, 6.0))],
	]


func _tease() -> void:
	turn_to(demon, angel.position)
	act(demon, "Cheer", 1.5)


# How long the clip has it gone: the game's time, as far as the story can bend to a Custom rule.
static func _gone_for() -> float:
	return clampf(PowerUps.vanish_time(), 5.4, 6.6)


func _vanish() -> void:
	_gone_at = t
	take()
	_play_at(_chime, w(demon.position + Vector3.UP), 1.0)
	_ghostly(true)
	go(demon, Vector3(-0.6, 0.0, 1.7), PropLib.speed(""))   # (out of the way of the angel running on)


func _show_up() -> void:
	_ghostly(false)
	_label["to"] = t
	act(demon, "Cheer", 1.2)


# The look the demon's own player has while the angels see nothing: put on as player.gd _ghostly does, only for the
# renderer, so every part gets its own material back.
func _ghostly(on: bool) -> void:
	if not on and not _ghost:
		return
	_ghost = on
	for g: GeometryInstance3D in demon.find_children("*", "GeometryInstance3D", true, false):
		var m: Material = Player.ghost_material() if on else g.material_override
		RenderingServer.instance_geometry_set_material_override(g.get_instance(), m.get_rid() if m != null else RID())


func _tick(_delta: float) -> void:
	if _gone_at < 0.0:
		if demon.position.distance_to(GEM) < 0.45:
			_vanish()
	elif _ghost and t >= _gone_at + _gone_for():
		_show_up()
