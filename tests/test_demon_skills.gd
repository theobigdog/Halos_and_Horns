# Paying for a demon's skill, and what it leaves behind (audit, Dec 22):
#  - a Teleport aimed at the wall, past it or above the map's ceiling lands you at the nearest spot inside instead of
#    nowhere, and one that is still refused costs no Hatred and starts no cooldown;
#  - no rule makes a skill cost more than the whole Hatred bar;
#  - E pressed while the Invisibility power-up hides you leaves the prop looking as E left it, not see-through or bare.
#   godot --headless --fixed-fps 60 -s res://tests/test_demon_skills.gd
extends SceneTree

const Skills = preload("res://scripts/skills.gd")

var main: Node
var p: CharacterBody3D
var failures := 0


func _initialize() -> void:
	seed(20261222)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	await frames(5)
	main.role = "demon"
	main.start_practice()
	await frames(3)
	main.time_left = 0.0
	for i in 60:
		await frames(1)
		if main.state == main.State.HUNTING:
			break
	main.time_left = 9999.0
	p = main.player
	await _teleport()
	print("test_demon_skills: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# One use of Teleport from \`from\`, looking along \`look\` (yaw, pitch). [used, metres moved, Hatred spent]
func _jump(from: Vector3, look: Vector2) -> Array:
	p.teleport_to(from)
	p.rotation.y = look.x
	p.pivot.rotation = Vector3(look.y, 0, 0)
	p.hatred = 100.0
	p.skill_cd.clear()
	p.skill_lock = 0.0
	p.frozen = false
	await frames(2)
	p._update_boom(1.0)
	var was := p.global_position
	var used: bool = p.use_skill(0)
	return [used, p.global_position.distance_to(was), 100.0 - p.hatred]


func _teleport() -> void:
	p.loadout["demon"] = ["teleport", "fly"]
	var high: float = main.CEILING
	for ceiling: float in [high, 12.0]:
		main.CEILING = ceiling   # (aimed "as far as it goes", the spot is asked for at 20 m up)
		var uses := 0
		var wasted := 0
		var out := 0
		var near: float = main.MAP_HALF - 4.0
		for at: Vector2 in [Vector2(near, 0), Vector2(-near, near), Vector2(0, -near), Vector2(0, 0)]:
			for a in 12:
				for pitch: float in [-0.3, 0.0, 0.12]:
					var r: Array = await _jump(main.ground_below(Vector3(at.x, 10.0, at.y)) + Vector3.UP * 0.1, Vector2(TAU * a / 12.0, pitch))
					uses += int(r[0])
					wasted += int(r[1] < 0.5 and r[2] > 0.0)
					out += int(not main.EDGE.within(p.global_position.x, p.global_position.z, 0.9) or p.global_position.y > ceiling)
		check(uses == 144 and wasted == 0 and out == 0, "Teleport in every direction from four spots, the ceiling at %.0f m: %d of 144 used, %d paid for nothing, %d ended outside" % [ceiling, uses, wasted, out])
	main.CEILING = high
	# refused all the same: nothing is paid
	var asked: Callable = p.teleport_dest
	p.teleport_dest = func(_from, _to): return Vector3.INF
	var r: Array = await _jump(main.DEMON_SPAWN + Vector3.UP * 0.1, Vector2.ZERO)
	check(not r[0] and r[2] == 0.0 and not p.skill_cd.has("teleport"), "a Teleport that is refused costs no Hatred and starts no cooldown")
	p.teleport_dest = asked
	# the host still checks how far
	p.teleport_to(Vector3(0, 0.2, 0))
	await frames(2)
	var was := p.global_position
	main.authority_skill(p, 0, "teleport", was, Vector3.FORWARD, Vector3(was.x + Skills.teleport_range() + 4.0, 1.0, was.z), -1)
	check(p.global_position == was, "the host refuses a spot farther than the range")
	check(main.teleport_dest(Vector3(-200, 0, 0), Vector3(-200, 0, 0)) == Vector3.INF, "...and one that pulling inside would make farther")
