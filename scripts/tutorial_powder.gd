# The Tutorial's clip for Blinding Powder (Dec 24). About 7 seconds:
#   1. An angel is after a demon. Running through a gap in the hedge, the demon leaves its cloud there.
#   2. The angel runs into it: a flash.
#   3. Through the angel's own eyes: white, then the world comes slowly back, and there is no demon, only props (and one
#      of them is the demon).
# What a blinded angel sees is the round's own white-out (blind_powder.gd WHITE_SHADER), by its own clock.
extends "res://scripts/tutorial_stage.gd"

const BlindPowder = preload("res://scripts/blind_powder.gd")

const GAP := Vector3(0.0, 0.0, -0.4)         # the middle of the gap
const HIDES := Vector3(1.0, 0.0, -4.0)       # where the demon turns into a barrel
const DEMON_FROM := Vector3(-3.7, 0.0, 3.0)
const ANGEL_FROM := Vector3(-8.6, 0.0, 8.2)
const PROPS := [["crate", Vector3(-1.5, 0.0, -4.5), 0.35], ["hay", Vector3(3.0, 0.0, -4.7), -0.3], ["pumpkin", Vector3(-0.5, 0.0, -3.7), 0.6]]

var angel: Node3D
var demon: Node3D
var _barrel: Loose
var _cloud := 0.0                            # when it was left (seconds into the clip; 0: not yet)
var _blinded := 0.0                          # seconds of it left
var _flashed := 0.0                          # when it went off (0: not yet)
var _white_layer: CanvasLayer
var _white: ColorRect
var _yaw := 0.0                              # the way the angel looks


func _set_up() -> void:
	length = 7.0
	loud = 8.5
	angel = cast("angel", ANGEL_FROM, toward(ANGEL_FROM, GAP))
	demon = cast("demon", DEMON_FROM, toward(DEMON_FROM, GAP))
	_white_layer = CanvasLayer.new()
	add_child(_white_layer)
	_white = ColorRect.new()
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.material = BlindPowder.white_material().duplicate()   # (the round's own is the round's)
	_white_layer.add_child(_white)


func _more_scenery() -> Array:
	var out := []
	for side in [-1.0, 1.0]:
		out.append(func() -> Node3D:
			var g: Node3D = GroundBlock.make("hedge_tall_thorn", Vector3(5.0, 2.0, 0.9))
			g.position = Vector3(side * 4.2, -0.05, GAP.z)
			return g)
	return out


func _play() -> Array:
	_cloud = 0.0
	_blinded = 0.0
	_flashed = 0.0
	_white_layer.visible = false
	for p in PROPS:
		prop(p[0], p[1], p[2])
	shot(Vector3(2.0, 2.7, 8.2), Vector3(-0.3, 0.95, 0.0))
	go(demon, GAP, PropLib.speed(""))
	go(angel, GAP)
	return [
		[GAP.distance_to(DEMON_FROM) / PropLib.speed(""), _leave_it],
	]


func _leave_it() -> void:
	press("skill", demon, 0.5)
	_cloud = t
	SkillFx.show(self, "powder", [w(GAP + Vector3.UP * Skills.POWDER_HEIGHT), Skills.powder_radius(), Skills.powder_lifetime()])
	go(demon, Vector3(3.7, 0.0, -3.4), PropLib.speed(""))      # (on, and out of sight behind the hedge)


func _tick(delta: float) -> void:
	var chest := angel.position + Vector3.UP * Skills.POWDER_HEIGHT
	if _cloud > 0.0 and _flashed == 0.0 and t > _cloud + Skills.POWDER_ARM \
			and chest.distance_to(GAP + Vector3.UP * Skills.POWDER_HEIGHT) <= Skills.powder_radius():
		_flashed = t
		_blinded = Skills.blind_hold() + Skills.blind_fade()
		SkillFx.show(self, "powder_flash", [w(chest)])
		act(angel, "Hit_A", 0.6)
		go(angel, angel.position + (GAP - angel.position).normalized() * 0.5, 2.5)
	elif _flashed > 0.0:
		_blinded = maxf(_blinded - delta, 0.0)
		if t > _flashed + 0.38 and not _white_layer.visible:
			_look_out()
	if _white_layer.visible:
		_yaw = 0.42 * sin((t - _cloud) * 1.15 + 1.0)
		var eye := angel.position + Vector3.UP * 1.53
		shot(eye, eye + Vector3(-sin(_yaw), -0.13, -cos(_yaw)) * 4.0, 75.0)
		var sight := Skills.blind_look(_blinded, Skills.blind_fade())
		_white.material.set_shader_parameter("white", sight.x)
		_white.material.set_shader_parameter("grey", sight.y)


# From here on we see what the angel sees. It gropes its way on through the gap; meanwhile the demon hides.
func _look_out() -> void:
	angel.visible = false
	_white_layer.visible = true
	go(angel, GAP + Vector3(0.0, 0.0, -0.9), 1.2)
	demon.position = HIDES
	_barrel = hide_as(demon, "barrel", 0.4)
	tag(_barrel, "a demon")["from"] = t + Skills.blind_hold() + Skills.blind_fade() * 0.75


func draw_over(over: Control) -> void:
	if _white_layer.visible:
		over.text_tag(Vector2(over.size.x / 2.0, 44.0), "the angel's view", Color(0.32, 0.22, 0.02, 0.85), Color(1.0, 0.92, 0.68))
