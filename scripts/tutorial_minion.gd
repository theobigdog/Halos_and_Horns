# The Tutorial's clip for Minion (Dec 24). About 7 seconds:
#   1. A demon crouches behind the corner of a wall; an angel is out there, looking for it.
#   2. It points round the corner and presses: a copy of it stands there. The key held, the copy runs wherever the
#      crosshair goes, with the angel after it.
#   3. The angel hits the copy (a blessing, then a swing: what it takes in a round), and it pops. The real one never moved.
# As in minion.gd: it runs as fast as its owner would, to half a meter from the crosshair.
extends "res://scripts/tutorial_stage.gd"

const Models = preload("res://scripts/models.gd")

const HIDE := Vector3(-3.45, 0.0, 1.35)
const WALL_X := -2.35
const ANGEL_FROM := Vector3(6.0, 0.0, -1.9)
const ANGEL_AT := Vector3(3.2, 0.0, -1.9)
# Where the crosshair goes while the key is held: the first is where the copy appears.
const ROUTE := [Vector3(-1.0, 0.0, 1.5), Vector3(-0.1, 0.0, 2.2), Vector3(1.3, 0.0, 2.3), Vector3(3.1, 0.0, 1.5)]
const PRESS := 1.25
const STEER := 2.0                           # the crosshair starts to move
const STEER_SPEED := 3.6
const BEHIND := Vector3(-1.1, 0.0, -0.35)    # where the angel runs to: behind the copy, so that both are seen
const NEAR := 0.5                            # (minion.gd: near enough to where it was sent)

var angel: Node3D
var demon: Node3D
var copy: Node3D
var _target: StaticBody3D                    # what a blessing hits, where the copy is
var _aim := {}
var _aim_at := Vector3.ZERO
var _key := {}
var _gone := 0.0                             # how far along ROUTE the crosshair is (m)
var _chasing := false
var _thrown: Node3D
var _threw_at := -1.0
var _landed := false                         # the blessing has hit the copy
var _swung := false


func _set_up() -> void:
	length = 7.0
	loud = 12.0
	angel = cast("angel", ANGEL_FROM, PI / 2)
	demon = cast("demon", HIDE, -PI / 2)
	copy = cast("demon", ROUTE[0], -PI / 2)
	_target = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = Bodies.make_shape("demon")
	shape.position.y = Bodies.height_for("demon") / 2.0
	_target.add_child(shape)
	put(_target, Vector3(0.0, -20.0, 0.0))


# The wall it hides behind, its end toward us.
func _more_scenery() -> Array:
	return [func() -> Node3D:
		var wall := Models.make_row("dungeon/wall", Vector3(1.0, 0.8, 1.0), 2)
		wall.rotation.y = PI / 2
		wall.position = Vector3(WALL_X, 0.0, -1.2)    # (the first of the row: the other goes back from it)
		return wall,
	func() -> Node3D:
		var post := Models.instance("dungeon/pillar", Vector3(0.75, 0.85, 0.75))
		post.position = Vector3(WALL_X, 0.0, 0.65)
		return post]


func _play() -> Array:
	_gone = 0.0
	_chasing = false
	_thrown = null
	_threw_at = -1.0
	_landed = false
	_swung = false
	_target.position.y = -20.0
	copy.visible = false
	demon.crouching = true
	shot(Vector3(-0.4, 4.0, 8.2), Vector3(-0.1, 0.75, 0.2))
	return [
		[0.0, func(): go(angel, ANGEL_AT, 4.0)],
		[0.55, func():
			_aim_at = ROUTE[0]
			_aim = aim(_aim_at, 9.0)
			turn_to(demon, _aim_at)],
		[0.8, func(): turn_to(angel, Vector3(3.6, 0.0, 4.0))],
		[PRESS, _make_copy],
		[2.0, func(): _chasing = true],
		[4.7, func():
			turn_to(angel, angel.position + Vector3(3.0, 0.0, 1.5))
			pop(angel, "?", "angel", 1.8)],
		[4.95, func(): shot(Vector3(-1.3, 3.3, 7.6), Vector3(-0.75, 0.8, 0.2), 38.0, 0.9)],
		[5.4, func(): turn_to(angel, angel.position + Vector3(-0.5, 0.0, 4.0))],
		[5.15, func():
			demon.crouching = false
			act(demon, "Cheer", 1.5)],
	]


# (no puff and no sound: it is simply there, facing as its owner does)
func _make_copy() -> void:
	_key = press("skill", demon, 9.0, true)
	copy.rotation.y = demon.rotation.y
	copy.visible = true
	tag(copy, "a copy")
	turn_to(angel, ROUTE[0])


# The crosshair, this far along its way.
func _along(gone: float) -> Vector3:
	for i in ROUTE.size() - 1:
		var leg: float = ROUTE[i].distance_to(ROUTE[i + 1])
		if gone <= leg:
			return ROUTE[i].lerp(ROUTE[i + 1], gone / leg)
		gone -= leg
	return ROUTE[-1]


func _tick(delta: float) -> void:
	if not copy.visible:
		return
	if t > STEER and t < _key["to"]:
		_gone += STEER_SPEED * delta
		_aim_at = _along(_gone)
		_aim["at"] = _aim_at
		turn_to(demon, _aim_at)
		if _aim_at == ROUTE[-1] and copy.position.distance_to(_aim_at) < NEAR + 0.05:
			_key["to"] = t
			_aim["to"] = t
	var off := _aim_at - copy.position
	if off.length() > NEAR:
		copy.position += off.normalized() * minf(PropLib.speed("") * delta, off.length() - NEAR + 0.02)
		copy.rotation.y = lerp_angle(copy.rotation.y, toward(copy.position, _aim_at), 1.0 - exp(-10.0 * delta))
	_target.position = copy.position
	if _chasing:
		_chase()


# After the copy: one blessing on the way, then a swing as soon as it is in reach.
func _chase() -> void:
	var off := copy.position - angel.position
	var way := off.normalized()
	var behind := copy.position + BEHIND
	if angel.position.distance_to(behind) > 0.15:
		go(angel, behind)
	elif not _swung:
		turn_to(angel, copy.position)
	if _threw_at < 0.0 and t > 3.05:
		_threw_at = t
		act(angel, "Throw", 0.45)
		_thrown = blessing(angel.position + Vector3.UP * 1.3 + way * 0.5, copy.position + Vector3.UP * 0.6, 0.6)
	elif _threw_at > 0.0 and not _landed and not is_instance_valid(_thrown):
		_landed = true
		_hurt(Projectile.blessing_damage())
	elif _landed and not _swung and off.length() < 1.5 and t > _threw_at + 0.75:
		_swung = true
		turn_to(angel, copy.position)
		act(angel, ["Unarmed_Melee_Attack_Punch_A", "Throw"], 0.6)
		var tw := tween()
		tw.tween_interval(0.2)
		tw.tween_callback(_swing)


func _hurt(damage: int) -> void:
	SkillFx.show(self, "hit_blast", [w(copy.position + Vector3.UP * 0.5)])
	flinch(copy)
	pop(copy, "-%d" % damage)


func _swing() -> void:
	var way := (copy.position - angel.position).normalized()
	SkillFx.show(self, "swing", [w(angel.position + Vector3.UP * 0.9), 1])
	Effects.swing(_fx, w(angel.position + Vector3.UP * 0.9), way)
	_chasing = false
	stop(angel)
	pop(copy.position + Vector3.UP * 1.3, "-%d" % Skills.melee_damage())
	SkillFx.show(self, "minion_pop", [w(copy.position)])
	copy.visible = false
	_target.position.y = -20.0
	marks = marks.filter(func(m): return m["who"] != copy)
	_key["to"] = minf(_key["to"], t)
	_aim["to"] = minf(_aim["to"], t)
