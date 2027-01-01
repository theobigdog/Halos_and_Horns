# Lava slows angels and holy water demons (slow_ground.gd): run through for real, hopped through, over a plank and in a moat; and the host lets nobody
# go faster through it than it lets them, while an honest guest on a good line or a slow one has nothing to say to it.
#   godot --headless --fixed-fps 60 -s res://tests/test_slow_ground.gd
extends "res://tests/test_cheaters.gd"

const SlowGround = preload("res://scripts/slow_ground.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const GB = preload("res://scripts/ground_block.gd")
const LAVA := Vector3(-20, 0.1, 0)
const HOLY := Vector3(20, 0.1, 0)
const SHARE := 0.4


func _run() -> void:
	for i in 5:
		await physics_frame
	var kinds: Array = GB.KINDS.keys()
	var pieces := [{"type": "ground", "look": kinds.find("lava_pool"), "pos": [-20, 0, 0], "size": [12, 0.1, 50]},
			{"type": "ground", "look": kinds.find("holy_pool"), "pos": [20, 0, 0], "size": [12, 0.1, 50]},
			{"type": "ground", "look": kinds.find("lava_flags"), "pos": [0, 0, 20], "size": [12, 0.1, 8]},
			{"type": "building", "kind": "lava_moat", "look": 0, "pos": [0, 0, -24], "repeat": 2}]
	main.load_map(MapData.clean({"size": 70, "ceiling": 40, "random_props": 0, "pieces": pieces}))
	for i in 5:
		await physics_frame
	check(kinds[-1] == "holy_pool", "holy water is the last ground kind: a map keeps a kind's place in the list")
	await _feet()
	await _running()
	await _hosted()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func under(who: String, at: Vector3) -> float:
	return SlowGround.takes(main.get_world_3d().direct_space_state, who, at)


func _feet() -> void:
	check(under("angel", LAVA) == SHARE and under("demon", LAVA) == 0.0, "lava: angels only")
	check(under("demon", HOLY) == SHARE and under("angel", HOLY) == 0.0, "holy water: demons only")
	check(under("angel", LAVA + Vector3.UP * 0.5) == 0.0 and under("angel", Vector3(0, 0.1, 20)) == 0.0 and under("angel", Vector3(0, 0, 5)) == 0.0, "not over it, nor on the flagstones, nor on plain ground")
	var plank := block(LAVA + Vector3(0, 0.05, 12), Vector3(1, 0.1, 3))
	await physics_frame
	await physics_frame
	check(under("angel", LAVA + Vector3(0, 0.1, 12)) == 0.0, "nor on a plank over it")
	plank.free()
	var BB = load("res://scripts/bone_bridge.gd")
	check(under("angel", Vector3(0, BB.LAVA_Y, -24)) == SHARE and under("angel", Vector3(BB.SEC, BB.LAVA_Y, -24)) == SHARE, "the moat's lava, in each of its sections")
	check(under("angel", Vector3(0, 0.64, -22)) == 0.0, "...not its bank")
	GameRules.current["lava_slow"] = 0.0
	check(under("angel", LAVA) == 0.0, "a host can have it do nothing")
	GameRules.current["lava_slow"] = SHARE


# How fast our own runs (or hops) through it, m/s.
func pace(from: Vector3, form := "", jump := false) -> float:
	var p: CharacterBody3D = main.player
	p.global_position = from
	p.velocity = Vector3.ZERO
	if form != "":
		p.become_possessed(form, from, 0.0, -1)
	p.test_input = {"dir": Vector2(0, -1), "run": true, "sneak": false, "jump": jump, "fly": false, "shoot": false}
	for i in 50:
		p.sprint_stamina = p.SPRINT_MAX
		await physics_frame
	var a := p.global_position
	for i in 60:
		p.sprint_stamina = p.SPRINT_MAX
		p.test_input["jump"] = jump and (i / 6) % 2 == 0
		await physics_frame
	p.test_input = {}
	return Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length()


func _running() -> void:
	for who: String in ["angel", "demon"]:
		main.role = who
		main.start_practice()

		var dry: float = await pace(Vector3(6, 0.1, 15))
		var lava: float = await pace(LAVA + Vector3(0, 0, 18))
		var holy: float = await pace(HOLY + Vector3(0, 0, 18))
		var own := lava if who == "angel" else holy
		var other := holy if who == "angel" else lava
		check(absf(own / dry - (1.0 - SHARE)) < 0.03, "%s %s: %.1f m/s, %.1f without" % ["an angel in lava" if who == "angel" else "a demon in holy water", "runs slower", own, dry])
		check(absf(other / dry - 1.0) < 0.03, "...in the other one as fast as ever (%.1f)" % other)
		if who == "angel":
			var hop: float = await pace(LAVA + Vector3(0, 0, 18), "", true)
			check(hop < dry * 0.85, "...hopping doesn't spare it much (%.1f)" % hop)
			var out: float = await pace(Vector3(6, 0.1, 15))
			check(absf(out / dry - 1.0) < 0.03, "...and out of it, it is as fast as before (%.1f)" % out)
		else:
			var prop: float = await pace(HOLY + Vector3(0, 0, 18), "furniture/lamp_standing")
			var free: float = await pace(Vector3(6, 0.1, 15))
			check(main.player.possessed_type != "" and absf(prop / free - (1.0 - SHARE)) < 0.05, "...as a prop too (%.1f, %.1f without)" % [prop, free])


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
	await physics_frame
	for who: String in ["angel", "demon"]:
		var at := (LAVA if who == "angel" else HOLY) + Vector3(0, 0, 22)
		for form: String in (["", "furniture/lamp_standing"] if who == "demon" else [""]):
			var fast: float = net.run_speed(who, form)
			table(1, {2: who})
			net.peers[2]["form"] = form
			stand(2, at)
			for i in int(5.0 * RATE):   # run off the dry ground beside it: slowed from the first step
				say(at + Vector3(0, 0, -fast * (1.0 - SHARE) * i / RATE), form)
			check(net.cheat_log.is_empty() and sent(2, "s_correct").is_empty(), "%s%s slowed by it: nothing to say %s" % [who, " as a prop" if form != "" else "", net.cheat_log])
			table(1, {2: who})
			net.peers[2]["form"] = form
			stand(2, at)
			for i in int(5.0 * 4):   # ...on a line that only gets four words a second through
				say(at + Vector3(0, 0, -fast * (1.0 - SHARE) * i / 4.0), form, 0.25)
			check(net.cheat_log.is_empty() and sent(2, "s_correct").is_empty(), "...nor on a bad line %s" % [net.cheat_log])
			table(1, {2: who})
			net.peers[2]["form"] = form
			stand(2, at)
			var far := 0.0
			for i in int(12.0 * RATE):   # (up and down it)
				var was: Vector3 = net.peers[2]["valid_pos"]
				say(was + Vector3(0, 0, -fast / RATE * (1.0 if int(i / RATE / 3.0) % 2 == 0 else -1.0)), form)
				far += was.distance_to(net.peers[2]["valid_pos"])
			check(far < fast * 12.0 * 0.92 and got("moving too fast"), "a game that doesn't slow down in it gets %.0f m in 12 s, not %.0f" % [far, fast * 12.0])
	net.queue_free()
