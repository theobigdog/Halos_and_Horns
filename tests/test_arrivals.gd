# The hunt begins with the angels falling out of the sky onto where they waited, a demon's round with it climbing out of the ground (arrivals.gd): in
# practice, under a roof, and as the host sees an honest guest do it, on a good line, a slow one and one that stops for a moment.
#   godot --headless --fixed-fps 60 -s res://tests/test_arrivals.gd
extends "res://tests/test_cheaters.gd"

const Arrivals = preload("res://scripts/arrivals.gd")


func _run() -> void:
	for i in 5:
		await physics_frame
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": []}))
	for i in 5:
		await physics_frame
	await _practice()
	await _hosted()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _shafts() -> int:
	return main.fx_parent().find_children("Shaft*", "MeshInstance3D", true, false).size()


func _practice() -> void:
	main.role = "angel"
	main.start_practice()
	var p: CharacterBody3D = main.player
	var feet: Vector3 = main.ANGEL_SPAWN
	check(p.global_position.y > feet.y + 20.0 and absf(p.global_position.x - feet.x) < 0.01, "an angel's hunt begins in the sky (%.0f m up)" % (p.global_position.y - feet.y))
	check(_shafts() == 1, "...down a shaft of light")
	var took := 0
	while not p.is_on_floor() and took < 300:
		await physics_frame
		took += 1
	var due := Arrivals.fall_time(24.0, p.gravity * p.tuning["gravity_scale"] * p.tuning["fall_multiplier"]) * 60.0
	check(absf(took - due) < 6 and p.global_position.distance_to(feet) < 0.6, "...and lands where the round put it, %.1f s later (the light is for %.1f)" % [took / 60.0, due / 60.0])
	check(main._drop_of(p, 21.0) == main.Skills.STOMP_BASE_HEIGHT and main._drop_of(p, 3.0) == 3.0, "...a Cloud Stomp out of that fall is an ordinary one")
	main._falls_in[p.get_instance_id()] = Time.get_ticks_msec() - 1
	check(main._drop_of(p, 21.0) == 21.0, "...one from a roof later on is as hard as ever")
	for i in 40:
		await physics_frame
	check(_shafts() == 0, "...the light goes")
	# a demon
	main.role = "demon"
	main.start_practice()
	for i in 3:
		await physics_frame
	var rig = main.player._rig
	var look: Node3D = rig.anim.get_parent()
	var y0: float = look.position.y
	check(rig._climb_left > 0.5 and y0 < -0.5, "a demon's begins down in the ground (%.1f)" % y0)
	check(main.player.global_position.y > -0.2, "...its own body, which is all the rules know of, on top of it")
	for i in 90:
		await physics_frame
	check(absf(rig.anim.get_parent().position.y - rig._climb_y) < 0.001 and rig._climb_left == 0.0, "...and a second later it stands on it")
	main.start_practice()
	for i in 3:
		await physics_frame
	main.player.test_input = {"dir": Vector2(0, -1), "run": true, "sneak": false, "jump": false, "fly": false, "shoot": false}
	for i in 36:
		await physics_frame
	check(main.player._rig._climb_left == 0.0, "...sooner when it runs off")
	main.player.test_input = {}
	# under a roof, a branch, a low sky
	var roof := block(Vector3(0, 9, 0), Vector3(4, 0.3, 4))
	var post := block(Vector3(20.5, 14, 0), Vector3(0.2, 0.2, 0.2))
	await physics_frame
	await physics_frame
	check(Arrivals.height_over(Vector3.ZERO, 60.0, main._ray, []) == 0.0, "under a roof nobody falls")
	check(Arrivals.height_over(Vector3(20, 0, 0), 60.0, main._ray, []) == 0.0, "...nor onto a branch beside the way down")
	check(is_equal_approx(Arrivals.height_over(Vector3(-20, 0, 0), 15.0, main._ray, []), 12.0) and Arrivals.height_over(Vector3(-20, 0, 0), 7.0, main._ray, []) == 0.0, "...a low sky is a shorter way, a very low one none")
	roof.free()
	post.free()


func _hosted() -> void:
	net = Host.new()
	net.main = main
	net.is_host = true
	net.touch_wait = 0.0
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	main.net = net
	wire = Wire.new()
	set_multiplayer(wire, net.get_path())
	var g: float = net._gravity()
	# [what, s the word of it takes there and back, s its game says nothing from 0.3 s in]
	for line: Array in [["a good line", 0.05, 0.0], ["a slow one", 0.4, 0.0], ["one that stops for a second", 0.1, 1.0], ["one that stops till it has landed and on", 0.1, 2.2],
			["word of it two seconds late", 2.0, 0.0], ["word of it six seconds late", 6.0, 0.0]]:
		table(2, {3: "demon"})
		var feet := Vector3(0, 0, 24)
		stand(2, feet)
		stand(3, Vector3(10, 0, 24))
		net.phase = "hiding"
		wire.sent.clear()
		net._set_phase("hunting", 300.0)
		var tp := sent(2, "s_teleport")
		if not tp.size() == 1:
			check(false, "sent up over %s" % line[0])
			continue
		var up: float = tp[0][2][0].y - feet.y
		if line[0] == "a good line":
			check(up > 20.0 and sent(3, "s_teleport").is_empty(), "the host sends its angels up (%.0f m), nobody else" % up)
			var light := sent(3, "s_fx").filter(func(m): return m[2][0] == "descend")
			check(light.size() >= 1 and sent(2, "s_phase").size() == 1, "...and the demons are told of the light it comes down (%d)" % light.size())
		wire.sender = 2
		var walked := 0.0
		var seen_at := 0.0
		for i in 150 + int(line[1] * RATE):
			var t := i / RATE
			var since: float = t - line[1]
			net.clock += 1.0 / RATE
			var silent: bool = line[2] > 0.0 and t > 0.3 and t < 0.3 + line[2]
			var at := feet
			if since > 0.0:
				var y: float = up - 0.5 * g * since * since
				if y <= 0.0:
					walked += 6.0 / RATE   # (off it goes at once)
				at = feet + Vector3(walked, maxf(y, 0.0), 0)
			if not silent:
				net.c_state(at, 0.0, "", false)
			if net.peers[2]["pos"].distance_to(at) > 1.0 and since > 0.0 and not silent:
				seen_at = t
		check(net.cheat_log.is_empty() and sent(2, "s_correct").is_empty(), "%s: an honest fall is an honest fall %s" % [line[0], net.cheat_log])
		check(seen_at < 1.2 + line[2] + line[1], "...and the host has it where it is (again from %.1f s on)" % seen_at)
	# ...but that is good once, over that spot, and not for long
	for cheat: Array in [["a second time", Vector3(0, 15, 0), 2.0, true], ["somewhere else", Vector3(8, 15, 0), 0.0, false], ["much later", Vector3(0, 15, 0), 11.0, false]]:
		table(2, {3: "demon"})
		var feet := Vector3(0, 0, 24)
		stand(2, feet)
		net.phase = "hiding"
		net.cheat_log.clear()
		net._set_phase("hunting", 300.0)
		wire.sender = 2
		for i in int((2.0 + cheat[2]) * RATE):
			net.clock += 1.0 / RATE
			net.c_state(feet + (Vector3(0, 15, 0) if cheat[3] and i == int(1.9 * RATE) else Vector3.ZERO), 0.0, "", false)
		var before: int = net.cheat_log.size()
		for i in 5:
			net.clock += 1.0 / RATE
			net.c_state(feet + cheat[1], 0.0, "", false)
		check(before == 0 and net.cheat_log.size() > 0, "up in the sky %s: no %s" % [cheat[0], net.cheat_log.slice(0, 1)])
	# ...nor does it lead through walls: a shut room beside that spot stays shut, for a late word and after a silence
	for b: Array in [[Vector3(0, 2, 8), Vector3(4, 4, 0.2)], [Vector3(0, 2, 12), Vector3(4, 4, 0.2)], [Vector3(-2, 2, 10), Vector3(0.2, 4, 4)], [Vector3(2, 2, 10), Vector3(0.2, 4, 4)], [Vector3(0, 4.1, 10), Vector3(4.4, 0.2, 4.4)]]:
		block(b[0], b[1])
	for i in 3:
		await physics_frame
	for quiet: float in [0.0, 1.0, 1.25, 1.3, 1.5, 1.7]:
		table(2, {3: "demon"})
		stand(3, Vector3(20, 0, 24))
		var feet := Vector3(0, 0, 7.2 if quiet == 0.0 else 2.0)
		stand(2, feet)
		net.phase = "hiding"
		net.cheat_log.clear()
		net._set_phase("hunting", 300.0)
		net.peers[2]["blind_at"] = net.clock
		wire.sender = 2
		if quiet == 0.0:
			for i in int(3.0 * RATE):
				net.clock += 1.0 / RATE
				net.c_state(feet, 0.0, "", false)
		net.clock += maxf(quiet, 1.0 / RATE)
		net.c_state(Vector3(0, 1.2, 9.8) if quiet == 0.0 else Vector3(0, 0, 10), 0.0, "", false)
		check(net.peers[2]["valid_pos"].z < 8.0, "a shut room stays shut, %s" % ("late from the sky" if quiet == 0.0 else "%.2f s without a word" % quiet))
	net.cheat_log.clear()
	# asleep behind the loading screen; a round tried out in Creative
	table(2, {3: "demon"})
	net.phase = "hiding"
	net.test_round = true
	wire.sent.clear()
	net._set_phase("hunting", 300.0)
	check(sent(2, "s_teleport").is_empty(), "trying out a map in Creative nobody is sent up")
	net.test_round = false
	net.queue_free()
