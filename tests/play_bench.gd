# A bare floor with one player on it, for the suites about how somebody moves: no map, no round, nobody else. test_input drives them.
extends SceneTree

const Player = preload("res://scripts/player.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const Skills = preload("res://scripts/skills.gd")
const Bodies = preload("res://scripts/bodies.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")

var failures := 0
var passes := 0
var world: Node3D
var p: Node3D


func _initialize() -> void:
	preload("res://scripts/keybinds.gd").setup({})   # (the game asks for its keys every step)
	world = Node3D.new()
	root.add_child(world)
	block(Vector3(0, -0.5, 0), Vector3(400, 1, 400))
	_begin.call_deferred()


func _begin() -> void:
	p = Player.new()
	world.add_child(p)
	await frames(3)
	await _run()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	BgTasks.finish_all()
	quit(1 if failures > 0 else 0)


func _run() -> void:
	pass


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func block(at: Vector3, size: Vector3, group := "") -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	b.add_child(cs)
	b.position = at
	if group != "":
		b.add_to_group(group)
	world.add_child(b)
	return b


# Standing still there, facing -z, with everything full.
func stand(role: String, form := "", at := Vector3(0, 0.05, 0)) -> void:
	p.test_input = {}
	if p.role != role:
		p.set_role(role)
	p.frozen = false
	p.clear_dash()
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.rotation = Vector3.ZERO
	p.pivot.rotation = Vector3.ZERO
	if p.possessed_type != form:
		if form == "":
			p.unpossess()
		else:
			p.force_possess(form)
	p.hatred = p.HATRED_MAX
	p.throw_stamina = p.THROW_STAMINA_MAX
	p.sprint_stamina = p.SPRINT_MAX
	await frames(20)


func flat_speed() -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()


# What they do for so many steps, and the speed they have then.
func moves(input: Dictionary, n: int) -> float:
	p.test_input = input
	await frames(n)
	return flat_speed()
