# The Tutorial's clip for the Holy Scripture (Dec 24). About 5 seconds:
#   1. A demon runs off behind a pile of crates.
#   2. The angel throws the book past them (slowed down while it flies): it bends round the crates after the demon.
#   3. It lands with a pillar of light: the props fly, the demon is hurt and thrown aside.
#   4. The angel runs up to the dazed demon and cheers.
# The book is the round's own, and so is the way it picks and follows its demon (projectile.gd, main.gd _book_target).
extends "res://scripts/tutorial_stage.gd"

const HERE := Vector3(-5.1, 0.0, 2.1)        # the angel
const RUN := -2.0                            # the demon runs along this line, behind the crates...
const START_X := -3.4                        # ...from here...
const AT_PRESS := 1.3                        # ...and is here when the book leaves the hand
const PRESS := 1.35
const AWAY := Vector3(0.88, 0.0, 0.47)       # which way the demon is thrown
const THERE := Vector3(3.5, 0.0, 0.25)       # where the angel runs to when it has landed
const PROPS := [["crate", Vector3(0.2, 0, -0.75), 0.12], ["crate", Vector3(1.2, 0, -0.7), -0.1], ["barrel", Vector3(2.2, 0, -0.9), 0.0],
		["pumpkin", Vector3(5.6, 0, 0.9), 0.9], ["crate", Vector3(6.1, 0, -2.5), 0.4]]

static var _tink: AudioStreamWAV              # what a round plays to whoever lands a hit (main.gd "hit")

var angel: Node3D
var demon: Node3D
var _book: Projectile
var _landed := INF                           # when the book did
var _solid: StaticBody3D                     # the demon as the book finds it (a round's demon is a body of its own)


func _set_up() -> void:
	length = 5.6
	loud = -8.0
	if _tink == null:
		_tink = Sfx.hit_sound()
	angel = cast("angel", HERE, -PI / 2)
	demon = cast("demon", Vector3(START_X, 0.0, RUN), -PI / 2)


func _play() -> Array:
	_book = null
	_solid = null
	_landed = INF
	for p in PROPS:
		prop(p[0], p[1], p[2])
	shot(Vector3(-1.8, 4.6, 9.9), Vector3(-1.6, 0.65, -0.2))
	return [
		[PRESS - (AT_PRESS - START_X) / PropLib.speed(""), func(): go(demon, Vector3(12.0, 0.0, RUN), PropLib.speed(""))],
		[PRESS - 0.2, _wind_up],
		[PRESS, _hurl],
		[PRESS + 0.1, func(): shot(Vector3(2.5, 4.3, 7.0), Vector3(3.2, 0.6, -1.7), 38.0, 0.4)],
		[3.6, func(): turn_to(angel, demon.position)],
		[3.85, func(): act(angel, "Cheer", 1.6)],
	]


func _wind_up() -> void:
	act(angel, "Throw", 0.9)
	if angel.get("anim") != null:
		angel.anim.seek(0.5)


func _hurl() -> void:
	rate = 0.3
	press("skill", HERE + Vector3(-0.1, 2.55, 0.0), 0.2)   # (over his head: the book leaves beside it)
	var shape := CollisionShape3D.new()
	shape.shape = Bodies.make_shape("demon")
	shape.position.y = Bodies.height_for("demon") / 2.0
	_solid = StaticBody3D.new()
	_solid.add_child(shape)
	put(_solid, demon.position)
	_own.append(_solid)
	var dir := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(-4.0))
	_book = book(angel.position + Vector3.UP * 1.45 + dir * 0.6, dir, _land, _target)
	_book.set_physics_process(false)         # (it flies by the clip's clock: _tick)


# What the book flies at (main.gd _book_target): a demon near enough and ahead of it.
func _target(at: Vector3, velocity: Vector3):
	var there := w(demon.position + Vector3.UP * 0.5)
	return there if at.distance_to(there) < Skills.SEEK_RANGE and velocity.angle_to(there - at) < Skills.SEEK_CONE else null


# It landed (main.gd _smite), right on the demon: the blow and the light both hurt it.
func _land(at: Vector3) -> void:
	rate = 1.0
	_solid.queue_free()
	SkillFx.show(self, "smite", [w(at)])
	SkillFx.show(self, "hit_blast", [w(at)])
	_play_at(_tink, w(at), 1.0)
	var off := Vector3(demon.position.x - at.x, 0.0, demon.position.z - at.z)
	var smite := roundi(lerpf(Skills.SMITE_DAMAGE, Skills.SMITE_MIN_DAMAGE, minf(off.length() / Skills.smite_radius(), 1.0)) * GameRules.f("smite_damage"))
	stop(demon)
	flinch(demon)
	pop(demon, "-%d" % (smite + roundi(Skills.SCRIPTURE_DAMAGE * GameRules.f("scripture_damage"))))
	var out := AWAY   # (a round throws it straight away from where the book lands: here so near that it would be another way each time)
	demon.rotation.y = toward(demon.position, demon.position - out)
	act(demon, "Death_A", 1.5)
	_landed = t
	go(angel, THERE)
	shove(demon, demon.position + out * Skills.SMITE_PUSH)


# It sits up, dazed (the two moves are a little apart: the body goes along).
func _sit_up() -> void:
	_landed = INF
	var ahead := Vector3(-sin(demon.rotation.y), 0.0, -cos(demon.rotation.y))
	act(demon, "Sit_Floor_Down", 4.0)
	if demon.get("anim") != null:
		demon.anim.seek(0.35)
	var there := demon.position - ahead * 0.75
	tween().tween_property(demon, "position", there, 0.1)
	var mid := (there + THERE) / 2.0
	shot(mid + Vector3(-0.3, 1.8, 6.4), mid + Vector3(0.0, 0.85, 0.0), 38.0, 0.9)


func _tick(delta: float) -> void:
	if t > _landed + 1.0:
		_sit_up()
	if is_instance_valid(_book):
		if is_instance_valid(_solid):
			_solid.position = demon.position
		_book._physics_process(delta)
