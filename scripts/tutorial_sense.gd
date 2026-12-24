# The Tutorial's clip for the power-up Cherub Sense (Dec 24). About 7 seconds:
#   1. A demon turns into a barrel at the far end of a row of props, and an angel comes in at the other end and runs over
#      the power-up: a little cherub settles over its head.
#   2. It walks along the props, and the cherub dozes. Then the barrel is near enough: the cherub kicks and flaps, toots
#      its horn, and the red bubble swells round the angel, as the one who has it sees it.
#   3. The angel makes straight for the barrel, and the demon runs for it.
# How near is near is the standard game's (Skills.CHERUB_RADIUS: a Custom rule would spoil the story); the cherub is the round's own (sense_cherub.gd).
extends "res://scripts/tutorial_stage.gd"

const Aura = preload("res://scripts/aura.gd")
const SenseCherub = preload("res://scripts/sense_cherub.gd")
const START := Vector3(-5.3, 0.0, 1.3)
const GEM := Vector3(-3.9, 0.0, 1.2)
const DEMON_AT := Vector3(4.3, 0.0, 0.35)    # the barrel that is a demon
const PROPS := [["barrel", Vector3(-3.35, 0, -0.75), 0.4], ["crate", Vector3(-2.3, 0, -1.0), 0.25], ["pumpkin", Vector3(-1.35, 0, -0.55), 0.9],
		["crate", Vector3(3.35, 0, -1.2), -0.2], ["hay", Vector3(5.3, 0, -1.25), 0.15]]
const TOOT_EVERY := 0.8                      # (main.gd _update_sense_bubble)

static var _toot: AudioStreamWAV
static var _chime: AudioStreamWAV

var angel: Node3D
var demon: Node3D
var _barrel: Loose
var _aura: Node3D
var _cherub: Node3D
var _bubble: MeshInstance3D
var _alarm := false
var _next_toot := 0.0


func _set_up() -> void:
	length = 7.0
	loud = -1.5
	angel = cast("angel", START, -PI / 2)
	demon = cast("demon", DEMON_AT, PI + 0.4)
	_aura = Aura.new()
	angel.add_child(_aura)
	if _toot == null:                        # (main.gd's "sense" and "powerup")
		_toot = Sfx.voice([[784, 784, 0.09, 1.0, 0.02], [988, 988, 0.09, 1.0, 0.02], [1175, 1175, 0.22, 1.0, 0.0]], 0.24, 0.0, 0.03, 0.03)
		_chime = Sfx.voice([[660, 990, 0.12, 0.8, 0.0], [990, 1320, 0.18, 0.7, 0.0]], 0.2, 0.0, 0.02, 0.02)


func _play() -> Array:
	_alarm = false
	_wear("")
	_cherub = null
	_bubble = null
	for p in PROPS:
		prop(p[0], p[1], p[2])
	pickup("sense", GEM)
	shot(Vector3(-0.75, 2.4, 10.4), Vector3(-0.75, 1.1, 0))
	return [
		[0.3, _hide],
		[0.8, func(): go(angel, GEM)],
		[1.0, func(): shot(Vector3(-3.0, 1.9, 6.5), Vector3(-3.0, 1.3, 0), 38.0, 0.7)],
		[1.7, func(): turn_to(angel, PROPS[1][1])],
		[2.2, func(): go(angel, Vector3(1.6, 0.0, 1.1), 1.5)],    # (looking about: no hurry)
		[2.3, func(): shot(Vector3(0.7, 2.1, 8.3), Vector3(0.7, 1.25, 0), 38.0, 1.4)],
	]


func _hide() -> void:
	_barrel = hide_as(demon, "barrel")
	tag(_barrel, "a demon", 0.85)


# It's ours: the aura everyone sees, and the cherub over our head (main.gd _update_sense_bubble and fx "sense_cherub").
func _take() -> void:
	take()
	_play_at(_chime, w(angel.position + Vector3.UP), 1.0)
	_wear("sense")
	_cherub = SenseCherub.new()
	angel.add_child(_cherub)
	_cherub.position.y = Bodies.height_for("angel") + SenseCherub.ABOVE_HEAD
	_own.append(_cherub)


# One more moment of the story, so many seconds from now.
func _later(secs: float, what: Callable) -> void:
	_cues.append([t + secs, what])
	_cues.sort_custom(func(x, y): return x[0] < y[0])


# The aura everyone sees on an angel who holds one (remote_player.gd set_aura).
func _wear(kind: String) -> void:
	angel.remove_child(_aura)
	_aura.set_kind(kind)
	for p in _aura.get_children():           # (seeds of their own: off the round's random numbers)
		if "use_fixed_seed" in p:
			p.use_fixed_seed = true
	angel.add_child(_aura)


# A demon is near. The bubble is main.gd's own look (_update_sense_bubble), which only a round can call.
func _wake() -> void:
	_alarm = true
	_cherub.alarmed = true
	_next_toot = t
	tag(_barrel, "a demon")
	_bubble = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radial_segments = 32
	ball.rings = 16
	ball.radius = 1.0
	ball.height = 2.0
	_bubble.mesh = ball
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.15, 0.1, 0.12)
	_bubble.material_override = mat
	angel.add_child(_bubble)
	_bubble.position.y = 0.9
	_own.append(_bubble)
	stop(angel)
	turn_to(angel, _barrel.position)
	# (now it knows: straight for the barrel)
	_later(1.45, func(): go(angel, _barrel.position + Vector3(-1.6, 0.0, 0.4)))
	_later(1.75, _give_up)


func _give_up() -> void:
	marks.clear()
	unhide(demon, _barrel)
	go(demon, Vector3(18.0, 0.0, 1.2), PropLib.speed(""))
	shot(Vector3(4.9, 2.1, 8.3), Vector3(4.9, 1.25, 0), 38.0, 0.7)
	_later(0.3, func(): go(angel, Vector3(16.0, 0.0, 1.2)))


func _tick(_delta: float) -> void:
	if _cherub == null and angel.position.distance_to(GEM) < 0.5:
		_take()
	if _cherub == null:
		return
	var foe: Node3D = demon if demon.visible else _barrel
	var near: bool = is_instance_valid(foe) and angel.position.distance_to(foe.position) <= Skills.CHERUB_RADIUS
	if near and not _alarm:
		_wake()
	if not _alarm:
		return
	_cherub.alarmed = near
	_bubble.visible = near
	_bubble.scale = Vector3.ONE * Skills.CHERUB_RADIUS * (0.6 + 0.4 * absf(sin(t * 3.0)))
	if near and t >= _next_toot:
		_next_toot = t + TOOT_EVERY
		_play_at(_toot, w(angel.position + Vector3.UP * 2.2), 1.0)
		if not going(angel):
			pop(angel.position + Vector3(1.0, 2.2, 0.0), "Toot!", "angel", 0.75)
