# The Tutorial's clip for Unholy Mending (Dec 24). About 6 seconds:
#   1. A demon on the run is hit, and little of its health is left. It ducks behind the crates.
#   2. The angel looks in the wrong place, the demon sneaks over to the power-up, and half its health is back.
#   3. Fit again, it cheers, and is off as the angel turns round.
# The hit and the healing are the game's own numbers (projectile.gd, powerups.gd).
extends "res://scripts/tutorial_stage.gd"

const Player = preload("res://scripts/player.gd")

const START := Vector3(1.9, 0.0, 1.2)
const ANGEL_FROM := Vector3(5.2, 0.0, 1.3)
const BEHIND := Vector3(-0.75, 0.0, 0.35)    # out of the angel's sight, not of ours
const GEM := Vector3(-2.8, 0.0, 0.8)
const PROPS := [["crate", Vector3(0.35, 0, 0.0), 0.1], ["crate", Vector3(0.38, 0.9, 0.02), -0.12], ["barrel", Vector3(0.3, 0, -1.05), 0.0],
		["pumpkin", Vector3(-3.9, 0, -1.6), 0.9]]
const LOW := 0.3                             # what the hit leaves it (1: as much as it started with)

static var _chime: AudioStreamWAV

var demon: Node3D
var angel: Node3D
var _bar: Dictionary
var _healed := false


func _set_up() -> void:
	length = 5.9
	loud = 4.0
	if _chime == null:                       # (main.gd's "powerup": what the one who takes it hears)
		_chime = Sfx.voice([[660, 990, 0.12, 0.8, 0.0], [990, 1320, 0.18, 0.7, 0.0]], 0.2, 0.0, 0.02, 0.02)
	demon = cast("demon", START, PI / 2)
	angel = cast("angel", ANGEL_FROM, PI / 2)


func _play() -> Array:
	_healed = false
	for p in PROPS:
		prop(p[0], p[1], p[2])
	pickup("heal", GEM)
	_bar = bar(demon, "health", LOW + Projectile.blessing_damage() / 100.0)
	shot(Vector3(0.6, 2.1, 8.0), Vector3(0.55, 1.05, 0.0))
	go(demon, Vector3(0.6, 0.0, 1.35), PropLib.speed("") * 0.6)
	go(angel, Vector3(4.0, 0.0, 1.3), Player.ANGEL_SPEED)
	return [
		[0.35, _hit],
		[0.65, func(): go(demon, BEHIND, PropLib.speed(""))],
		[1.0, _duck],
		[0.95, func(): go(angel, Vector3(2.2, 0.0, 0.9), Player.ANGEL_SPEED)],
		[1.7, func(): turn_to(angel, Vector3(3.5, 0.0, 4.0))],
		[2.1, func(): turn_to(angel, Vector3(4.0, 0.0, -3.0))],
		[2.3, func(): go(angel, Vector3(3.3, 0.0, -2.6), Player.ANGEL_SPEED * 0.6)],
		[1.7, func(): shot(Vector3(-1.0, 1.9, 6.6), Vector3(-0.75, 1.0, 0.0), 38.0, 1.3)],
		[2.15, func(): go(demon, GEM, PropLib.speed("") * Player.SNEAK_MULTIPLIER)],
		[3.2, _cheer],
		[3.4, func(): turn_to(angel, Vector3(8.0, 0.0, -3.4))],
		[4.4, _noticed],
		[5.25, func(): go(demon, Vector3(-9.0, 0.0, 1.2), PropLib.speed(""))],
		[4.95, func(): go(angel, Vector3(0.9, 0.0, 1.8), Player.ANGEL_SPEED)],
	]


func _hit() -> void:
	act(angel, "Throw", 0.45)
	blessing(angel.position + Vector3(-0.4, 1.45, 0.0), demon.position + Vector3.UP * 0.35, 0.8)
	SkillFx.show(self, "hit_blast", [w(demon.position + Vector3.UP * 0.6)])
	flinch(demon)
	pop(demon, "-%d" % Projectile.blessing_damage())
	_bar["value"] = LOW


func _duck() -> void:
	demon.crouching = true
	turn_to(demon, Vector3(4.0, 0.0, 0.5))


# (net_game.gd heal_player)
func _heal() -> void:
	_healed = true
	take()
	_play_at(_chime, w(demon.position + Vector3.UP), 1.0)
	demon.crouching = false
	_bar["value"] = minf(LOW + PowerUps.heal_amount(), PowerUps.MAX_HEALTH)
	pop(demon, "+%d" % roundi(PowerUps.heal_amount() * 100.0), "good", 1.6)


func _cheer() -> void:
	turn_to(demon, Vector3(-2.2, 0.0, 6.0))
	act(demon, "Cheer", 1.6)


func _noticed() -> void:
	stop(angel)
	turn_to(angel, demon.position)
	pop(angel, "!", "angel", 0.8)


func _tick(_delta: float) -> void:
	if not _healed and demon.position.distance_to(GEM) < 0.45:
		_heal()
