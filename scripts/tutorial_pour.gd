# The Tutorial's clip for Liquid Fire (Dec 24). About 5.5 seconds:
#   1. An angel chases a demon and throws a blessing after it: its bar of Blessing is full.
#   2. The key goes down, and liquid fire pours out under the demon all the way round a wide curve.
#   3. The angel runs into it: its bar is empty at once. It presses to throw, and nothing comes.
# The puddles are laid as the round lays them (main._pours): one every POUR_STEP metres, the first one wider.
extends "res://scripts/tutorial_stage.gd"

const PRESS := 0.95
const STOPS := 20.0                          # metres the demon runs before it turns round to laugh
const THROWS := [0.8, 3.4, 4.1]           # when the angel presses to throw

var angel: Node3D
var demon: Node3D
var _path := Curve3D.new()                   # the demon's
var _pour := 0.0                             # seconds it keeps pouring
var _last := Vector3.INF                     # where the last puddle went
var _laid := 0
var _puddles: Array = []                     # [where, radius] of each
var _bar := {}
var _scalded := false


func _set_up() -> void:
	length = 5.6
	loud = 18.0
	angel = cast("angel", Vector3(-10.6, 0.0, -1.5), -PI / 2)
	demon = cast("demon", Vector3(-6.0, 0.0, -1.5), -PI / 2)
	_path.clear_points()
	_path.add_point(Vector3(-6.0, 0.0, -1.5))
	_path.add_point(Vector3(2.4, 0.0, -1.5), Vector3.LEFT * 2.0, Vector3.RIGHT * 2.2)
	_path.add_point(Vector3(2.4, 0.0, 2.0), Vector3.RIGHT * 2.2, Vector3.LEFT * 2.0)
	_path.add_point(Vector3(-3.3, 0.0, 0.8), Vector3(2.2, 0.0, 1.2), Vector3.LEFT)


func _play() -> Array:
	_pour = 0.0
	_last = Vector3.INF
	_laid = 0
	_puddles.clear()
	_scalded = false
	shot(Vector3(-0.3, 4.2, 9.2), Vector3(-0.3, 0.95, 0.0))
	go(angel, Vector3(0.7, 0.0, -1.3))
	_bar = bar(angel, "blessing")
	return [
		[THROWS[0], _throw_one],
		[PRESS, func():
			press("skill", demon)
			_pour = Skills.pour_time()],
		[1.95, func(): hop(angel, 3.4)],      # (hot)
		[2.3, func(): turn_to(angel, demon.position)],
		[2.55, func(): hop(angel, 3.0)],
		[THROWS[1], func(): press("shoot", angel, 0.45)],
		[THROWS[2], func(): press("shoot", angel, 0.45)],
	]


func _throw_one() -> void:
	var player = load("res://scripts/player.gd")
	press("shoot", angel, 0.45)
	act(angel, "Throw", 0.45)
	blessing(angel.position + Vector3(0.5, 1.2, 0.0), demon.position + Vector3(1.4, 1.5, -0.5))
	_bar["value"] -= player.throw_cost() / player.THROW_STAMINA_MAX


func _tick(delta: float) -> void:
	var gone := t * PropLib.speed("")
	if gone < STOPS:
		var was := demon.position
		demon.position = _path.sample_baked(gone)
		if not demon.position.is_equal_approx(was):
			_turns[demon] = toward(was, demon.position)
	elif gone - delta * PropLib.speed("") < STOPS:
		turn_to(demon, angel.position)
		act(demon, "Cheer", 1.6)
	if _pour > 0.0:
		_pour -= delta
		_lay()
	for p in _puddles:
		if Vector2(angel.position.x - p[0].x, angel.position.z - p[0].z).length() <= p[1]:
			_bar["value"] = 0.0
			if not _scalded:
				_scalded = true
				act(angel, "Hit_A", 0.5)
				pop(angel, "Blessing gone!", "angel", 1.1)


func _lay() -> void:
	var at := demon.position
	if _last.is_finite() and at.distance_to(_last) < Skills.POUR_STEP:
		return
	var r := Skills.pour_radius() * (Skills.POUR_FIRST if _laid == 0 else 1.0)
	SkillFx.show(self, "puddle", [w(at), r, Skills.pour_lifetime(), _laid])
	_puddles.append([at, r])
	_last = at
	_laid += 1
