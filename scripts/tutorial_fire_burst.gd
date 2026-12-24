# The Tutorial's clip for Fire Burst (Dec 24). About 6 seconds:
#   1. Three angels close in on a demon from every side; the power-up lies between them.
#   2. The demon touches it, and it goes off at once: fire all round, the props fly, the ring shows how far it reaches.
#   3. The angels burn and stagger, and the demon laughs and walks out between them.
# What is seen is the round's own (skill_fx.gd "fire_burst"); the angels burn as long as main.gd give_powerup says, and
# walk as player.gd walks a burning angel.
extends "res://scripts/tutorial_stage.gd"

const Player = preload("res://scripts/player.gd")

const START := Vector3(-1.4, 0.0, 0.8)
const GEM := Vector3(0.35, 0.0, 0.6)
# The angels: where they come from, where they get to, and how far into their stagger they start (or they'd sway in step)
const HUNTERS := [[Vector3(-5.4, 0, 0.6), Vector3(-2.6, 0, 0.3), 0.8], [Vector3(5.4, 0, -0.3), Vector3(2.75, 0, 0.0), 0.0],
		[Vector3(-0.1, 0, -5.0), Vector3(0.1, 0, -2.3), 1.2]]
const PROPS := [["crate", Vector3(-1.5, 0, -2.5), 0.3], ["barrel", Vector3(2.3, 0, -2.5), 0.0],
		["pumpkin", Vector3(-0.6, 0, 2.1), 0.9], ["pot", Vector3(-2.7, 0, -2.0), -0.4]]
const RUNS := 1.05                           # the demon makes for the power-up
const CAM_Z := 10.4                          # far enough off that the ring lies in front of the camera

static var _chime: AudioStreamWAV

var demon: Node3D
var angels: Array = []
var _burst_at := -1.0                        # when it went off, else -1
var _smokes := 0


func _set_up() -> void:
	length = 6.3
	loud = 4.5
	if _chime == null:                       # (main.gd's "powerup": what the one who takes it hears)
		_chime = Sfx.voice([[660, 990, 0.12, 0.8, 0.0], [990, 1320, 0.18, 0.7, 0.0]], 0.2, 0.0, 0.02, 0.02)
	demon = cast("demon", START, PI)
	angels.clear()
	for h in HUNTERS:
		angels.append(cast("angel", h[0], toward(h[0], START)))


func _play() -> Array:
	_burst_at = -1.0
	_smokes = 0
	for p in PROPS:
		prop(p[0], p[1], p[2])
	pickup("fire_burst", GEM)
	shot(Vector3(0.0, 2.8, CAM_Z), Vector3(0.0, 0.95, 0.0), 26.5)
	return [
		[0.05, _close_in],
		[0.15, func(): turn_to(demon, HUNTERS[0][1])],
		[0.6, func(): turn_to(demon, HUNTERS[1][1])],
		[RUNS, func(): go(demon, GEM, PropLib.speed(""))],
		[2.0, func(): shot(Vector3(0.0, 2.6, CAM_Z), Vector3(0.0, 0.95, 0.0), 29.5, 1.0)],
		[2.1, _gloat],
		[3.9, func(): go(demon, Vector3(-0.85, 0.0, 3.3), 2.2)],      # (between two of them, in nobody's way)
		[5.3, func(): turn_to(demon, Vector3(-0.2, 0.0, 9.0))],
	]


func _close_in() -> void:
	for i in angels.size():
		go(angels[i], HUNTERS[i][1], 2.6)


func _gloat() -> void:
	turn_to(demon, Vector3(0.75, 0.0, 9.0))
	act(demon, "Cheer", 1.6)


# (main.gd give_powerup "fire_burst")
func _go_off() -> void:
	_burst_at = t
	take()
	_play_at(_chime, w(demon.position + Vector3.UP), 1.0)
	var at := GEM + Vector3.UP * PowerUps.REST_HEIGHT
	SkillFx.show(self, "fire_burst", [w(at)])
	if PowerUps.burst_radius() < CAM_Z - GEM.z - 1.0:   # (a Custom rule's could reach behind the camera)
		ring(GEM, PowerUps.burst_radius(), 1.5)
	shot(Vector3(0.0, 4.2, CAM_Z), Vector3(0.2, 0.6, 0.0), 44.0, 0.3)


func _tick(delta: float) -> void:
	if _burst_at < 0.0:
		if demon.position.distance_to(GEM) < 0.45:
			_go_off()
		return
	var since := t - _burst_at
	if since > Skills.fire_linger() * 2.0:
		return
	for i in angels.size():
		if angels[i].position.distance_to(GEM) <= PowerUps.burst_radius():
			_stagger(angels[i], HUNTERS[i][1], since + HUNTERS[i][2], delta)
	# Nobody but the angel itself sees that it burns (its screen glows at the edges): here, a little smoke and fire off it.
	if since > _smokes * 0.1:
		var a: Node3D = angels[_smokes % angels.size()]
		var side := Vector3(sin(_smokes * 2.4), 0.0, cos(_smokes * 2.4)) * 0.25
		Effects.puff(_fx, w(a.position + side + Vector3.UP * (0.5 + 0.35 * (_smokes % 3))), Color(1.0, 0.45, 0.05, 0.85), 0.8)
		Effects.smoke(_fx, w(a.position + side + Vector3.UP * 1.3), Color(0.25, 0.12, 0.08), 0.7)
		_smokes += 1


# A burning angel goes slower and can't keep a straight line (player.gd `burning`): it wants to stand its ground at `home`.
func _stagger(angel: Node3D, home: Vector3, clock: float, delta: float) -> void:
	stop(angel)
	var facing := Basis(Vector3.UP, angel.rotation.y)
	var back := facing.inverse() * (home - angel.position)
	var want := Vector2(back.x, back.z).limit_length(1.0)
	want += Vector2(1.3 * sin(clock * 2.1) + 0.6 * sin(clock * 7.3 + 1.3), 0.6 * sin(clock * 4.3 + 2.0))
	var speed := Player.ANGEL_SPEED * GameRules.f("angel_speed") * maxf(1.0 - (1.0 - Skills.FIRE_SLOW) * GameRules.f("fire_slow"), 0.1)
	angel.position += (facing * Vector3(want.x, 0.0, want.y)).normalized() * speed * delta
