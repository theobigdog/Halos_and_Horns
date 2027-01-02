# Wing and a Prayer (hover_flap.gd): how high, how long, what ends it; what the others see; and the host: an honest one is let be, good line or bad, and
# nobody goes higher or stays up longer on the strength of it.
#   godot --headless --fixed-fps 60 -s res://tests/test_hover.gd
extends "res://tests/test_cheaters.gd"

const GameRules = preload("res://scripts/game_rules.gd")
const HERE := Vector3(0, 0.1, 10)


func _run() -> void:
	for i in 5:
		await physics_frame
	main.load_map(MapData.clean({"size": 70, "ceiling": 60, "random_props": 0, "pieces": []}))
	for i in 5:
		await physics_frame
	await _ours()
	await _hosted()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


# What our own does from `from` with the key pressed there: [how high it got over that, s in the air, s near the top, how far sideways]
func flight(from: Vector3, keys := {}, sneak_at := INF) -> Array:
	var p: CharacterBody3D = main.player
	p.global_position = from
	p.velocity = Vector3.ZERO
	p.skill_cd.clear()
	p.hover_left = 0.0
	for i in (3 if from.y > 1.0 else 20):
		await physics_frame
	var start := p.global_position
	p.test_input = {"dir": Vector2.ZERO, "run": false, "sneak": false, "jump": false, "fly": false, "shoot": false}.merged(keys, true)
	if not p.use_skill(0):
		p.test_input = {}
		return []
	var heights := []
	while heights.size() < 60 * 12:
		await physics_frame
		heights.append(p.global_position.y - start.y)
		p.test_input["sneak"] = heights.size() > sneak_at * 60
		if p.is_on_floor() and heights.size() > 5:
			break
	p.test_input = {}
	var top: float = heights.max()
	return [top, heights.size() / 60.0, heights.filter(func(h): return h > top - 1.1).size() / 60.0, Vector2(p.global_position.x - start.x, p.global_position.z - start.z).length()]


func _ours() -> void:
	main.role = "angel"
	main.loadout["angel"] = ["hover", "dash"]
	main.start_practice()
	var p: CharacterBody3D = main.player
	p.loadout["angel"] = ["hover", "dash"]
	var f: Array = await flight(HERE)
	check(absf(f[0] - Skills.HOVER_RISE) < 0.25, "up it goes, %.1f m (%.1f)" % [f[0], Skills.HOVER_RISE])
	check(f[2] > Skills.HOVER_TIME and f[2] < Skills.HOVER_TIME + 1.3, "...and stays about there for %.1f s" % f[2])
	check(p.hover_left == 0.0 and p.skill_cd["hover"] > 5.0 and not p.use_skill(0), "...then down, and it isn't ready again at once")
	check(p._rig == null or not p._rig.hovering, "...and its wings are folded again")
	var g: Array = await flight(HERE, {"dir": Vector2(0, -1), "run": true})
	check(g[3] < p.ANGEL_SPEED * p.RUN_MULTIPLIER * g[1] * 0.85, "it drifts more than it flies (%.1f m in %.1f s)" % [g[3], g[1]])
	var s: Array = await flight(HERE, {}, 1.2)
	check(s[1] < f[1] - 1.0, "crouching gives up early (%.1f s, not %.1f)" % [s[1], f[1]])
	var h: Array = await flight(HERE + Vector3.UP * 12.0)
	check(h.size() == 4 and absf(h[0] - Skills.HOVER_RISE) < 0.3, "in mid-air it is a push up from there (%.1f m)" % (h[0] if not h.is_empty() else -1.0))
	GameRules.current["gravity"] = 0.5
	GameRules.current["hover_time"] = 2.0
	var w: Array = await flight(HERE)
	check(absf(w[0] - Skills.HOVER_RISE) < 0.3 and w[2] > Skills.HOVER_TIME * 1.8, "with the rules changed: as high in half the gravity, and twice as long (%.1f m, %.1f s)" % [w[0], w[2]])
	GameRules.current["gravity"] = 1.0
	GameRules.current["hover_time"] = 1.0
	# (a dash takes over)
	p.global_position = HERE
	p.skill_cd.clear()
	for i in 20:
		await physics_frame
	p.test_input = {"dir": Vector2(0, -1)}
	p.use_skill(0)
	for i in 50:
		await physics_frame
	check(p.hover_left > 0.0 and p.use_skill(1), "(a dash from up there)")
	for i in 3:
		await physics_frame
	check(p.hover_left == 0.0, "...ends the hover")
	p.test_input = {}


# The way an honest one goes, t s after the key: m over where it stood.
func way(t: float) -> float:
	var g: float = net._gravity()
	var v := Skills.hover_launch(g)
	var up := v / g
	if t < up:
		return v * t - g * t * t / 2.0
	t -= up
	if t < Skills.hover_time():
		return Skills.HOVER_RISE - Skills.HOVER_SINK * t
	t -= Skills.hover_time()
	return maxf(Skills.HOVER_RISE - Skills.HOVER_SINK * Skills.hover_time() - g * 1.5 * t * t / 2.0, 0.0)


func fresh() -> void:
	table(1, {2: "angel"})
	net.peers[2]["loadout"]["angel"] = ["hover", "kick"]
	stand(2, HERE)
	for i in 10:
		say(HERE)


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
	for every: float in [1.0 / RATE, 0.25]:
		for late: float in [0.0, 0.3]:
			fresh()
			var told := false
			var t := 0.0
			while t < 6.0:
				if not told and t >= late:
					told = true
					check(net._skill_allowed(2, "hover", HERE + Vector3.UP * (1.3 + way(t - late))), "(the host lets it)")
				say(HERE + Vector3.UP * way(t), "", every)
				t += every
			check(net.cheat_log.is_empty() and sent(2, "s_correct").is_empty(), "an honest one, %.2f s between words, the key %.1f s late: nothing to say %s" % [every, late, net.cheat_log])
			check(not net._skill_allowed(2, "hover", HERE + Vector3.UP * 1.3) or t > Skills.cooldown("hover"), "...and not again so soon")
	# ...without the word: nobody hangs in the air
	fresh()
	for i in int(6.0 * RATE):
		say(HERE + Vector3.UP * minf(way(minf(float(i) / RATE, 1.0)), 3.4))
	check(got("floating"), "a game that hangs up there without the skill is told off %s" % [net.cheat_log.slice(0, 2)])
	fresh()
	net._skill_allowed(2, "hover", HERE + Vector3.UP * 1.3)
	for i in int(10.0 * RATE):
		say(HERE + Vector3.UP * minf(way(minf(float(i) / RATE, 1.0)), 3.4))
	check(got("floating"), "...and so is one that never comes down after it")
	fresh()
	net._skill_allowed(2, "hover", HERE + Vector3.UP * 1.3)
	var top := 0.0
	for i in int(3.0 * RATE):
		say(HERE + Vector3.UP * 6.0 * i / RATE)
		top = maxf(top, net.peers[2]["valid_pos"].y)
	check(top < Skills.HOVER_RISE + 5.0, "...and one that goes on up gets no higher than %.1f m" % top)
	net.peers[2]["loadout"]["angel"] = ["dash", "kick"]
	check(not net._skill_allowed(2, "hover", net.peers[2]["pos"] + Vector3.UP * 1.3), "not picked: no")
	# what the others see
	fresh()
	table(2, {2: "angel", 3: "demon"})
	stand(2, HERE)
	stand(3, HERE + Vector3(5, 0, 0))
	net.peers[2]["loadout"]["angel"] = ["hover", "kick"]
	var two: int = net.peers[2]["eid"]
	var three: int = net.peers[3]["eid"]
	net._get_or_make_remote(two).apply_state(HERE, 0.0, "", "angel")
	net._get_or_make_remote(three).apply_state(HERE + Vector3(5, 0, 0), 0.0, "", "demon")
	wire.sent.clear()
	main.mode = "online"
	main.authority_skill(net.remotes[two], 2, "hover", HERE, Vector3.FORWARD, HERE, -1)
	main.mode = "practice"
	check(net.remotes[two]._hovers > 2.0 and net.remotes[two].has_node("HoverFlap"), "everybody else sees and hears them flap")
	check(not sent(3, "s_fx").is_empty() and sent(2, "s_fx").is_empty(), "...the other guests too; their own game knows")
	net.remotes[two]._flap_on(5.0)
	check(net.remotes[two]._hovers <= 0.0, "...for as long as it lasts")
	main.fx("hover", [three, 3.0])
	check(net.remotes[three]._hovers <= 0.0, "(a demon never does)")
	net.queue_free()
