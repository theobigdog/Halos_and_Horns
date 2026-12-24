# The Tutorial's clip for Hellfire (Dec 24). About 7 seconds:
#   1. Two angels run at a demon.
#   2. It flings a ball of hellfire at them: it bursts at their feet and splashes into more pools, as in a round. The
#      angels slow down and can't walk a straight line.
#   3. Through the eyes of one of them: the whole view swims, and the demon laughs.
# Who burns, for how long, how slowly and how crookedly they walk are the round's own rules (main._check_burning,
# player.gd "burning"), and so is what a burning angel sees (main.HEAT_SHADER and the orange glow over it).
extends "res://scripts/tutorial_stage.gd"

const DEMON_AT := Vector3(4.4, 0.0, 0.9)
const SPOT := Vector3(-1.3, 0.0, -0.5)       # where the ball lands
const PRESS := 0.95
const EYES := 4.0                            # from here on through the angel's eyes
# Where each blob of the splash hops to: [off its even share of the circle (radians, up to 0.3), how far (2.5 to 5 m)]:
# a round's dice, thrown once so that no pool stands in front of the angels. As many as the rules say.
const TURN := 0.24
const DICE := [[0.0, 3.0], [0.28, 2.9], [0.2, 3.2], [-0.2, 4.1], [0.1, 3.6], [-0.1, 4.4], [0.25, 3.3], [0.0, 4.0]]
# Where each angel is trying to get to, and until when: the demon first, then only out of here.
const WANTS := {"angel": [[1.8, DEMON_AT], [3.1, Vector3(-0.2, 0.0, 2.6)], [EYES, Vector3(1.0, 0.0, 2.6)],
				[5.4, Vector3(1.0, 0.0, 2.6)], [INF, Vector3(0.2, 0.0, 2.4)]],
		"other": [[1.5, DEMON_AT], [2.5, Vector3(-3.4, 0.0, 2.2)], [INF, Vector3(-2.2, 0.0, 2.4)]]}

var angel: Node3D
var other: Node3D
var demon: Node3D
var _pools: Array = []                       # every Fire of this loop
var _burning := {}                           # body -> seconds left of it
var _heading := {}                           # body -> the way it is trying to go
var _sees: CanvasLayer                       # what a burning angel sees, over the picture
var _heat: ColorRect
var _glow: ColorRect


func _set_up() -> void:
	length = 7.2
	loud = 8.5
	angel = cast("angel", Vector3(-8.5, 0.0, 0.6), -PI / 2)
	other = cast("angel", Vector3(-10.0, 0.0, -1.0), -PI / 2)
	demon = cast("demon", DEMON_AT, toward(DEMON_AT, SPOT))
	_sees = CanvasLayer.new()
	add_child(_sees)
	var swim := ShaderMaterial.new()
	swim.shader = Shader.new()
	swim.shader.code = load("res://scripts/main.gd").HEAT_SHADER
	_heat = _over_all(swim)
	_glow = _over_all()


func _over_all(look: Material = null) -> ColorRect:
	var r := ColorRect.new()
	r.material = look
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sees.add_child(r)
	return r


# (the end of the garden, for the angel's own look at it)
func _more_scenery() -> Array:
	return [_hedge.bind(16.0, Vector3(10.5, -0.05, 1.0), PI / 2), _hedge.bind(9.0, Vector3(6.9, -0.05, 8.4), 0.0)]


func _hedge(wide: float, at: Vector3, yaw: float) -> Node3D:
	var g: Node3D = GroundBlock.make("hedge_tall_thorn", Vector3(wide, 2.4, 1.4))
	g.position = at
	g.rotation.y = yaw
	return g


func _play() -> Array:
	_pools.clear()
	_burning = {angel: 0.0, other: 0.0}
	_heading = {angel: Vector3.RIGHT, other: Vector3.RIGHT}
	_sees.visible = false
	shot(Vector3(-0.2, 3.3, 9.7), Vector3(-0.2, 0.95, 0.0))
	return [
		[PRESS - 0.6, func(): act(demon, "Throw", 1.0)],       # (its hand lets go 0.68 s into the move)
		[PRESS, _fling],
		[PRESS + 1.3, func(): act(demon, "Cheer", 1.6)],
		[EYES, func():
			angel.visible = false
			_sees.visible = true
			go(demon, Vector3(4.4, 0.0, 2.1), 1.6)],
		[EYES + 1.0, func():
			turn_to(demon, angel.position)
			act(demon, "Cheer", 2.0)],
	]


func _fling() -> void:
	press("skill", DEMON_AT + Vector3.UP * 1.95)      # (over its horns: beside them it would hit the edge)
	var from := DEMON_AT + Vector3.UP * 1.3 + (SPOT - DEMON_AT).normalized() * 0.6
	var ball := fireball(from, SPOT)
	ball.radius = Skills.FIRE_RADIUS * GameRules.f("fire_radius")
	_pools.append(ball)
	tween().tween_callback(_splash).set_delay(ball.flight_time)


# main._fire_splash: smaller blobs hop out of the first pool and light pools of their own.
func _splash() -> void:
	for body in [angel, other]:
		act(body, "Hit_A", 0.5)
	var n := GameRules.splashes()
	for i in n:
		var a: float = TURN + TAU * i / n + DICE[i % DICE.size()][0]
		var to: Vector3 = SPOT + Vector3(cos(a), 0.0, sin(a)) * DICE[i % DICE.size()][1] * GameRules.f("blast")
		var f := Fire.new()
		f.from = w(SPOT + Vector3.UP * 0.4)
		f.to = w(to)
		f.flight_time = Skills.FIRE_SPLASH_HOP
		f.vel = (f.to - f.from) / f.flight_time + Vector3.UP * 0.5 * Skills.FIRE_GRAVITY * f.flight_time
		f.radius = Skills.FIRE_RADIUS * GameRules.f("fire_radius") * GameRules.f("splash_size")
		f.life_time = Skills.fire_lifetime() * GameRules.f("splash_time")
		_fx.add_child(f)
		_pools.append(f)


func _tick(delta: float) -> void:
	_walk(angel, "angel", 3.0, delta)
	_walk(other, "other", 0.0, delta)
	if _sees.visible:
		var eye := angel.position + Vector3.UP * 1.53
		var yaw := toward(angel.position, demon.position) + 0.16 * sin(t * 2.3) + 0.05 * sin(t * 7.0)
		shot(eye, eye + Vector3(-sin(yaw), -0.12 + 0.04 * sin(t * 4.1), -cos(yaw)) * 4.0, 75.0)
		_heat.material.set_shader_parameter("strength", clampf(_burning[angel] / Skills.fire_linger(), 0.25, 1.0))
		_glow.color = Color(1.0, 0.45, 0.05, 0.18 + sin(t * 20.0) * 0.05)


func _walk(body: Node3D, who: String, phase: float, delta: float) -> void:
	for f in _pools:
		if is_instance_valid(f) and f.is_lit():
			var off: Vector3 = w(body.position) - f.global_position
			if Vector2(off.x, off.z).length() <= f.radius:
				_burning[body] = maxf(_burning[body], Skills.fire_linger())
	var goal: Vector3 = WANTS[who].filter(func(g): return t < g[0])[0][1]
	var way := Vector3(goal.x - body.position.x, 0.0, goal.z - body.position.z)
	if way.length() > 0.5:
		_heading[body] = (_heading[body] as Vector3).slerp(way.normalized(), 1.0 - exp(-7.0 * delta)).normalized()
	var ahead: Vector3 = _heading[body]
	var moving := ahead
	var speed := 6.0
	if _burning[body] > 0.0:
		_burning[body] -= delta
		speed *= Skills.FIRE_SLOW
		# (player.gd: on fire you flail about, and can't walk a straight line)
		var tt := t + phase
		var push_by := Vector2(1.3 * sin(tt * 2.1) + 0.6 * sin(tt * 7.3 + 1.3), -1.0 + 0.6 * sin(tt * 4.3 + 2.0)).limit_length(1.0)
		moving = Vector3(-ahead.z, 0.0, ahead.x) * push_by.x - ahead * push_by.y
	body.position += moving * speed * delta
	_turns[body] = toward(Vector3.ZERO, (ahead + moving).normalized() if (ahead + moving).length() > 0.2 else ahead)


func draw_over(over: Control) -> void:
	if _sees.visible:
		over.text_tag(Vector2(over.size.x / 2.0, 44.0), "the angel's view", Color(0.32, 0.22, 0.02, 0.85), Color(1.0, 0.92, 0.68))
