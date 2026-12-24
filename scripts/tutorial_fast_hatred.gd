# The Tutorial's clip for Hatred Surge (Dec 24). About 7 seconds:
#   1. A demon with next to no Hatred runs over the power-up: its aura burns, and the bar shoots up.
#   2. It spends all it can, one after the other: flies (the bar goes on climbing), throws Hellfire at the angel, shrieks.
#   3. The angel stumbles out of the flames and runs for its life, the bar is filling up again already, and off it flies.
# The bar goes up and down by the game's own rates and costs (player.gd, powerups.gd, skills.gd).
extends "res://scripts/tutorial_stage.gd"

const Aura = preload("res://scripts/aura.gd")
const Player = preload("res://scripts/player.gd")
const FlySound = preload("res://scripts/fly_sound.gd")

const START := Vector3(-4.3, 0.0, 0.9)
const GEM := Vector3(-2.5, 0.0, 0.9)
const LANDS := Vector3(-0.6, 0.0, 0.7)        # where the flight ends
const ANGEL_FROM := Vector3(6.4, 0.0, -0.2)
const ANGEL_AT := Vector3(3.0, 0.0, -0.4)
const OUT := Vector3(2.5, 0.0, 2.2)          # where it gets out of the fire (this side of it: the flames stand 3 m high)
const PROPS := [["crate", Vector3(-1.5, 0, -1.9), 0.3], ["barrel", Vector3(-0.4, 0, -2.2), 0.0], ["pumpkin", Vector3(-4.5, 0, -1.3), 0.9]]
const LITTLE := 6.0                          # the Hatred it starts with (of 100)
const FLIES := 2.35
const THROWS := 3.25
const FALLS := 4.05
const SHRIEKS := 4.65
const HOVER := 1.75                          # how high it flies
# The way a frightened angel runs: [seconds since, radians off straight away] (player.gd rolls dice for it)
const SCATTER := [[0.0, -0.45], [0.35, 0.35], [0.75, 0.1], [1.1, 0.4]]

static var _chime: AudioStreamWAV

var demon: Node3D
var angel: Node3D
var _with: Node3D                            # what goes with the demon at its real size: aura, flames, wing beats
var _aura: Node3D
var _flames: Node3D
var _wings: Node3D
var _bar: Dictionary
var _hatred := 0.0
var _surging := false
var _up := 0.0                               # 0 on the ground, 1 all the way up
var _fire: Fire
var _burning := 0.0                          # seconds the angel burns on (player.gd `burning`)
var _feared := -1.0                          # seconds since the shriek, else -1


func _set_up() -> void:
	length = 7.5
	loud = -10.5                              # (a take-off this near the camera is a roar)
	if _chime == null:                       # (main.gd's "powerup": what the one who takes it hears)
		_chime = Sfx.voice([[660, 990, 0.12, 0.8, 0.0], [990, 1320, 0.18, 0.7, 0.0]], 0.2, 0.0, 0.02, 0.02)
	demon = cast("demon", START, -PI / 2)
	angel = cast("angel", ANGEL_FROM, PI / 2)
	# (as remote_player.gd puts them on: beside the body, which is scaled)
	_with = put(Node3D.new(), START)
	_aura = Aura.new()
	_with.add_child(_aura)
	_flames = Effects.fly_flames()
	_with.add_child(_flames)
	_flames.position.y = 0.1
	Effects.flame_body(_flames, func() -> Array: return [demon, ""])
	Effects.tint_flames(_flames, Characters.trail_color("demon", look_of("demon")))
	_wings = FlySound.new()
	_wings.setup(true)
	_with.add_child(_wings)


func _play() -> Array:
	_hatred = LITTLE
	_surging = false
	_up = 0.0
	_fire = null
	_burning = 0.0
	_feared = -1.0
	_wear("")
	_fly(false)
	for p in PROPS:
		prop(p[0], p[1], p[2])
	pickup("fast_hatred", GEM)
	_bar = bar(demon, "hatred", LITTLE / Player.HATRED_MAX)
	tag(demon, "Hatred", 2.1)
	shot(Vector3(-2.5, 1.9, 6.0), Vector3(-2.4, 1.05, 0.0))
	return [
		[0.3, func(): go(demon, GEM, PropLib.speed(""))],
		[0.9, _flex],
		[1.5, func(): shot(Vector3(0.0, 2.4, 8.4), Vector3(0.2, 1.6, 0.0), 38.0, 1.1)],
		[1.7, func(): go(angel, ANGEL_AT, Player.ANGEL_SPEED)],
		[FLIES, func(): _take_off(LANDS, 1.25)],
		[THROWS - 0.2, func(): act(demon, "Throw", 0.6)],
		[THROWS, _throw_fire],
		[FALLS, _come_down],
		[SHRIEKS, _scream],
		[SHRIEKS, func(): shot(Vector3(1.0, 2.3, 8.2), Vector3(1.2, 1.5, 0.0), 38.0, 0.6)],
		[5.35, _flex],
		[6.3, func(): _take_off(Vector3(1.6, 0.0, 1.6), 1.7)],
	]


# The power-up is on the demon: everybody sees its aura (main.gd, remote_player.gd).
func _taken() -> void:
	take()
	_play_at(_chime, w(demon.position + Vector3.UP), 1.0)
	_surging = true
	_wear("fast_hatred")


func _wear(kind: String) -> void:
	_with.remove_child(_aura)
	_aura.set_kind(kind)
	for p in _aura.get_children():           # (their own seed: off the round's random numbers)
		if "use_fixed_seed" in p:
			p.use_fixed_seed = true
	_with.add_child(_aura)


func _flex() -> void:
	turn_to(demon, demon.position + Vector3(0.5, 0.0, 1.0))
	act(demon, "Cheer", 0.9)


func _fly(on: bool) -> void:
	demon.flying = on
	_flames.emitting = on
	_wings.on = on


func _take_off(to: Vector3, speed: float) -> void:
	_up = 0.0
	_fly(true)
	go(demon, to, speed)


func _come_down() -> void:
	_fly(false)
	_falls[demon] = 0.0


# Hellfire at the angel's feet, flung from where the game flings it (main.gd "fire").
func _throw_fire() -> void:
	turn_to(demon, angel.position)
	_spend("fire")
	var to := Vector3(angel.position.x, 0.0, angel.position.z)
	var dir := Vector3(to.x - demon.position.x, 0.0, to.z - demon.position.z).normalized()
	_fire = fireball(demon.position + Vector3.UP * 1.3 + dir * 0.6, to)


func _scream() -> void:
	turn_to(demon, angel.position)
	_spend("fear")
	SkillFx.show(self, "fear", [w(demon.position)])
	_feared = 0.0


func _spend(id: String) -> void:
	_hatred = maxf(_hatred - Skills.hatred_cost(id), 0.0)


func _tick(delta: float) -> void:
	if not _surging and demon.position.distance_to(GEM) < 0.45:
		_taken()
	# the bar, as player.gd works it out
	_hatred += Player.HATRED_REGEN * (PowerUps.surge_mult() if _surging else 1.0) * GameRules.f("hatred_regen") * delta
	if demon.flying:
		_hatred -= Player.HATRED_FLY_DRAIN * GameRules.f("fly_drain") * delta
		_up = minf(_up + delta / 0.7, 1.0)
		demon.position.y = HOVER * smoothstep(0.0, 1.0, _up) + sin(t * 5.0) * 0.07 * _up
	_hatred = clampf(_hatred, 0.0, Player.HATRED_MAX)
	_bar["value"] = _hatred / Player.HATRED_MAX
	_with.position = demon.position
	_suffer(delta)


# The angel in the fire and after the shriek, as its own game walks it (player.gd): burning, it lurches about, slower;
# frightened, it runs.
func _suffer(delta: float) -> void:
	if is_instance_valid(_fire) and _fire.is_lit():
		var off := angel.position - (_fire.to - FAR)
		if Vector2(off.x, off.z).length() <= _fire.radius:
			if _burning <= 0.0:
				turn_to(angel, OUT)
			_burning = maxf(_burning, Skills.fire_linger())
	var speed := Player.ANGEL_SPEED * GameRules.f("angel_speed")
	if _burning > 0.0:
		_burning -= delta
		speed *= maxf(1.0 - (1.0 - Skills.FIRE_SLOW) * GameRules.f("fire_slow"), 0.1)
	if _feared >= 0.0 and _feared < Skills.fear_time():
		_feared += delta
		var bend := 0.0
		for s in SCATTER:
			if _feared >= s[0]:
				bend = s[1]
		var dir := Vector3(angel.position.x - demon.position.x, 0.0, angel.position.z - demon.position.z).normalized().rotated(Vector3.UP, bend)
		angel.position += dir * speed * Player.RUN_MULTIPLIER * delta
		_turns[angel] = atan2(-dir.x, -dir.z)
	elif _burning > 0.0:
		var lurch := Vector2(1.3 * sin(t * 2.1) + 0.6 * sin(t * 7.3 + 1.3), 0.6 * sin(t * 4.3 + 2.0))
		var facing := Basis(Vector3.UP, angel.rotation.y)
		var way := facing.inverse() * (OUT - angel.position)
		var want := Vector2(way.x, way.z).limit_length(1.0) + lurch
		angel.position += (facing * Vector3(want.x, 0.0, want.y)).normalized() * speed * delta
