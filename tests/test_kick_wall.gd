# Holy Kick: how far it reaches, how much it hurts, and that a demon kicked into something solid is hurt more: a wall, close by or a few meters on,
# whatever they look like; never a loose prop, somebody else or a slope.
#   godot --headless --fixed-fps 60 -s res://tests/test_kick_wall.gd
extends "res://tests/test_rules.gd"

var heard := []


func _run() -> void:
	await frames(5)
	main.load_map(MapData.clean({"name": "Kicks", "size": 40, "ceiling": 60, "pieces": []}))
	main.start_practice()
	main._start_hunting()
	main.time_left = 10000.0
	player = main.player
	player.set_role("angel")
	await frames(5)
	node_added.connect(func(n: Node) -> void:
		if n is AudioStreamPlayer3D:
			_hear.call_deferred(n))
	check(Skills.KICK_RANGE > 2.8 and Skills.KICK_DAMAGE > 16, "further and harder than it was (%.1f m, %d)" % [Skills.KICK_RANGE, Skills.KICK_DAMAGE])
	var desc: String = Skills.SKILLS["kick"]["desc"]
	check("for %d damage" % Skills.KICK_DAMAGE in desc and "takes %d more" % Skills.KICK_SLAM in desc, "...and its words say so")
	for form: String in ["barrel", "pumpkin", "lamp"]:
		var open := await _kicked(form, [])
		check(open[0] == Skills.KICK_DAMAGE and absf(open[1] - Skills.KICK_PUSH) < 0.3 and not open[2], "a %s in the open: %d damage, %.1f m" % [form, open[0], open[1]])
		for off: float in [0.5, 3.0, 6.5]:
			var w := await _kicked(form, [_wall(off, 3.0)])
			check(w[0] == Skills.KICK_DAMAGE + Skills.KICK_SLAM and w[2], "...a wall %.1f m behind it: %d damage, and heard" % [off, w[0]])
			check(w[1] < off + 0.1, "...and it stays on our side of it (%.1f m on)" % w[1])
	var past := await _kicked("barrel", [_wall(Skills.KICK_PUSH + 1.5, 3.0)])
	check(past[0] == Skills.KICK_DAMAGE and not past[2], "a wall out of the kick's way does nothing")
	var step := await _kicked("barrel", [_wall(3.0, 0.15)])
	check(step[0] == Skills.KICK_DAMAGE, "a curb isn't a wall")
	main._spawn_prop("crate", SPOT + Vector3(0, -0.1, -4.6), Vector3.ZERO)
	var loose := await _kicked("barrel", [])
	check(loose[0] == Skills.KICK_DAMAGE and not loose[2], "a loose crate isn't a wall")
	main.props[-1].global_position += Vector3(12, 0, 0)
	# how close
	for d: float in [Skills.KICK_RANGE + 0.5, Skills.KICK_RANGE + 0.9]:
		var bot := await demon_ahead(d)
		main.authority_skill(player, 0, "kick", player.global_position + Vector3.UP * 1.4, Vector3(0, 0, -1), Vector3.ZERO, -1)
		check((bot.health < LOTS) == (d < Skills.KICK_RANGE + 0.6), "a demon %.1f m off is %s" % [d, "reached" if bot.health < LOTS else "too far"])
	print("%d failures" % failures)
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


func _hear(n: AudioStreamPlayer3D) -> void:
	if is_instance_valid(n) and n.stream == preload("res://scripts/sfx.gd").file("stomp_1"):
		heard.append(n.global_position)


func _wall(behind: float, high: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(4, high, 0.3)
	b.add_child(cs)
	main.world_root.add_child(b)
	b.global_position = SPOT + Vector3(0, high * 0.5 - 0.1, -1.6 - behind - 0.15)
	return b


# [damage, how far on, was the wall heard]
func _kicked(form: String, walls: Array) -> Array:
	for b in get_nodes_in_group("demon"):
		b.free()
	await stand()
	main._spawn_bot(form, SPOT + Vector3(0, -0.1, -1.6))
	var bot: Node3D = main.round_root.get_child(-1)
	bot.health = LOTS
	await frames(3)
	heard.clear()
	var from := bot.global_position
	main.authority_skill(player, 0, "kick", player.global_position + Vector3.UP * 1.4, Vector3(0, 0, -1), Vector3.ZERO, -1)
	await frames(45)
	var out := [LOTS - bot.health, from.z - bot.global_position.z, not heard.is_empty()]
	for w in walls:
		w.free()
	return out
