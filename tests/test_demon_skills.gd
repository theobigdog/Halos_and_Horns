# Paying for a demon's skill, and what it leaves behind (audit, Dec 22):
#  - a Teleport aimed at the wall, past it or above the map's ceiling lands you at the nearest spot inside instead of
#    nowhere, and one that is still refused costs no Hatred and starts no cooldown;
#  - no rule makes a skill cost more than the whole Hatred bar;
#  - E pressed while the Invisibility power-up hides you leaves the prop looking as E left it, not see-through or bare.
#   godot --headless --fixed-fps 60 -s res://tests/test_demon_skills.gd
extends SceneTree

const Skills = preload("res://scripts/skills.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")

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
	await _costs()
	await _hidden_e()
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


func _costs() -> void:
	check(Skills.FULL_BAR == p.HATRED_MAX, "the most a skill can cost is the whole Hatred bar (%.0f)" % Skills.FULL_BAR)
	var was: Dictionary = GameRules.current.duplicate(true)
	var over := []
	for id in Skills.SKILLS:
		var key := "hc_" + str(id)
		if not GameRules.RULES.has(key):
			continue
		var usual := Skills.hatred_cost(id)
		GameRules.current[key] = 3.0   # (as high as the slider goes)
		if Skills.hatred_cost(id) > p.HATRED_MAX or Skills.hatred_cost(id) < usual:
			over.append("%s %.0f" % [id, Skills.hatred_cost(id)])
		GameRules.current[key] = was.get(key, 1.0)
	check(over.is_empty(), "with every cost rule at its highest, a full bar pays for any skill%s" % ("" if over.is_empty() else ": not " + ", ".join(over)))
	GameRules.current["hc_teleport"] = 3.0
	var r: Array = await _jump(main.DEMON_SPAWN + Vector3.UP * 0.1, Vector2.ZERO)
	check(r[0] and p.hatred == 0.0, "...Teleport too, for all of it")
	GameRules.current = was


# What each part of the prop we are is drawn with, by its place in the prop.
func _looks() -> Dictionary:
	var out := {}
	var v: Node = p.visual_root.get_child(p.visual_root.get_child_count() - 1)
	for g: GeometryInstance3D in v.find_children("*", "GeometryInstance3D", true, false):
		var m = g.material_override
		var how := "its own"
		if m == p.ghost_material():
			how = "see-through"
		elif m is StandardMaterial3D:
			how = "%s, glow %s" % [m.albedo_color.to_html(), m.emission_enabled]
		elif m is ShaderMaterial:
			how = "shader %d" % hash(m.shader.code)
		var at := PackedStringArray([g.get_class()])   # (names the engine gives have a number that never repeats)
		var n: Node = g
		while n != v:
			at.append(str(n.get_index()))
			n = n.get_parent()
		out["/".join(at)] = how if g.visible else how + ", hidden"
	return out


func _hidden_e() -> void:
	for q in get_nodes_in_group("prop"):
		if q.global_position.length() < 7.0:
			q.queue_free()
	await frames(3)
	for t: String in ["beehive", "party_disco_ball", "furniture/lamp_table", "furniture/lamp_standing", "server_rack", "potion_test_tubes"]:
		if not PropAnims.TABLE.has(t):
			check(false, "%s is still a prop with an E" % t)
			continue
		var got := []
		for hidden in [false, true]:
			p.possessed_type = ""
			p._apply_form()
			await frames(2)
			p.teleport_to(Vector3(0, 0.2, 0))
			p.force_possess(t)
			await frames(2)
			if hidden:
				p.vanish_time = 0.8
			await frames(5)
			if hidden:
				check(p._ghost_on and p.vanish_time > 0.0, "%s: invisible as E is pressed" % t)
			for press in 2:
				p._anim_cd = 0.0
				p.try_animate()
				await frames(280)   # (4.7 s: over, and visible again)
				got.append(_looks())
		for i in 2:
			var diffs := []
			for k in got[i]:
				if got[i + 2].get(k, "(not there)") != got[i][k]:
					diffs.append("%s is %s, not %s" % [k, got[i + 2].get(k, "(not there)"), got[i][k]])
			for k in got[i + 2]:
				if not got[i].has(k):
					diffs.append("%s is left over" % k)
			check(diffs.is_empty(), "%s: %s, every part looks as it does when you were seen all along (%d parts)%s" % [t, ["E while invisible", "...and after E once more"][i],
					got[i].size(), "" if diffs.is_empty() else ": %d differ, %s" % [diffs.size(), diffs[0]]])
	check(not p._ghost_on, "and the see-through look is over")
