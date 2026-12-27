# Somebody disguised as a prop is shoved: everybody else's screen has them set off with the real one beside them, and go as it goes (Dec 27: they
# were drawn only once word came back from their own game). On the same stage as test_thuds.gd: their own screen, the host's, and two guests', on a
# good line and a bad one.
#   godot --headless -s res://tests/test_shove_seen.gd        (NOT with --fixed-fps: other players go by the real clock. -- --only=crate,beside)
extends "res://tests/test_thuds.gd"

const LINE := {"the host's screen": 0.0, "another screen": 0.06, "another on a bad line": 0.1}   # s the word of a shove takes to get there, for a real prop as well (_net)


func _run() -> void:
	ears = Ears.new()
	ears.what = _listen
	root.add_child(ears)
	await frames(5)
	var pieces := []
	for z: float in LANES.values():
		pieces.append(block(Vector3(WALL + 0.2, 1.0, z), Vector3(0.4, 2.0, 4.0)))
		pieces.append(block(Vector3(LEDGE - 2.0, 0.5, z), Vector3(4.0, 1.0, 4.0)))
		pieces.append({"type": "model", "model": "yard/privacy_gate_push", "pos": [GATE, 0, z + PropLib.dims("crate").z * 0.5 + 0.15]})
	await start({"size": 60, "random_props": 0, "pieces": pieces})
	main.time_left = -1.0
	_net()
	host._get_or_make_remote(host.peers[PLAYER]["eid"]).net = host   # (as it is in a round)
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("--only="))
	var wanted := func(part: String) -> bool: return only.is_empty() or part in only[0].trim_prefix("--only=").split(",")
	for c: Array in [
			["crate", "a crate", "crate", Vector3(-4, 0, 0), 8.3, 1, false],
			["barrel", "a barrel", "barrel", Vector3(-4, 0, 0), 8.3, 1, false],
			["pumpkin", "a pumpkin, into a wall", "pumpkin", Vector3(0.5, 0, 0), 5.2, 1, false],
			["lamp", "a lamp", "lamp", Vector3(-4, 0, 0), 5.2, 1, false],
			["ledge", "a crate off a ledge", "crate", Vector3(LEDGE - 0.6, 1, 0), 8.3, 1, false],
			["again", "a crate, three times", "crate", Vector3(-3, 0, 0), 5.2, 3, false],
			["blast", "a crate, by a blast", "crate", Vector3(-4, 0, 0), 0.0, 1, false],
			["crate", "a decoy: a crate", "crate", Vector3(-4, 0, 0), 8.3, 1, true],
			["barrel", "a decoy: a barrel", "barrel", Vector3(-4, 0, 0), 8.3, 1, true]]:
		if wanted.call(c[0]):
			sent_out = c[6]
			await _at_once(c[1], c[2], c[3], c[4], c[5])
	sent_out = false
	for part: Array in [["lossy", _words_lost], ["beside", _beside], ["into", _into_another], ["gate", _into_a_gate], ["walks", _walks_off], ["stays", _stays]]:
		if wanted.call(part[0]):
			await (part[1] as Callable).call()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# A line that loses every third word: it goes over to what their game says only when they lie still there. (It did as they came by the end of their way:
# with the next word lost they went on past it, 14 cm, and came back.)
func _words_lost() -> void:
	var loses: float = games[1][4]
	games[1][4] = 0.35
	for i in 6:
		await _at_once("a crate, by a blast, every third word lost (%d)" % (i + 1), "crate", Vector3(-4, 0, 0), 0.0, 1)
	games[1][4] = loses


# m: the furthest it is drawn from one picture to the next, past what it can have gone in that time.
func jumps(name: String, fastest: float) -> float:
	var out := 0.0
	for i in range(1, ways[name].size()):
		var a: Array = ways[name][i - 1]
		var b: Array = ways[name][i]
		out = maxf(out, (b[1] as Vector3).distance_to(a[1]) - fastest * maxf(b[0] - a[0], 1.0 / 60.0))
	return out


# How far from the way that one went, at most `by` s before or after `t`? (between two pictures as well: a lamp goes 20 cm from one to the next)
func off_the_way(there: Vector3, name: String, t: float, by: float) -> float:
	var out := there.distance_to(went(name, t))
	for i in range(1, ways[name].size()):
		var a: Array = ways[name][i - 1]
		var b: Array = ways[name][i]
		if b[0] >= t - by and a[0] <= t + by:
			var at: Vector3 = there + ways[name][0][1]
			out = minf(out, at.distance_to(Geometry3D.get_closest_point_to_segment(at, a[1], b[1])))
	return out


func _at_once(what: String, type: String, at: Vector3, speed: float, times: int) -> void:
	for go in GOES:
		await ready_up(type, at)
		if speed == 0.0:
			blast(at - Vector3(1.2, 0, 0))
		for i in times:
			if speed > 0.0:
				shove(Vector3(speed, 0, 0))
			if times > 1:
				await frames(20)
		await create_timer(2.6).timeout
		if longest > BUSY and go < GOES - 1:
			print("\n%s: once more (longest picture %.0f ms)" % [what, longest * 1000.0])
			await put_away()
			continue
		print("\n%s (longest picture %.0f ms)" % [what, longest * 1000.0])
		var real_far := went("a real prop", INF).length()
		for name: String in LINE:
			var line: float = LINE[name] if speed > 0.0 else 0.0
			var late: float = stirred(name) - stirred("a real prop") - line
			var apart := 0.0
			for w: Array in ways[name]:
				apart = maxf(apart, off_the_way(w[1] - ways[name][0][1], "a real prop", w[0] - line, 0.034 + longest))   # (two steps, and what a picture leaves out)
			var end := went(name, INF).distance_to(went("a real prop", INF))
			check(stirred(name) > 0.0 and absf(late) < 0.05 + longest, "%s sets them off with the real one (%.0f ms later)" % [name, late * 1000.0])
			check(real_far > 0.2 and apart < 0.1 and end < 0.04, "...and they go as it goes (at most %.0f cm from it, %.0f mm in the end; it went %.1f m)" % [apart * 100.0, end * 1000.0, real_far])
		await put_away()
		return


# A real crate stands right against them, and that one is shoved: they don't stir.
func _beside() -> void:
	print("\na real crate beside them is shoved")
	await ready_up("crate", Vector3(-4, 0, 0))
	var gap := PropLib.dims("crate").z + 0.02
	var others := {}
	for name: String in ["the host's screen", "another screen", "another on a bad line"]:
		others[name] = real("crate", Vector3(-4, 0, LANES[name] + gap))
	await frames(5)
	quiet()
	main.net = host
	main.bump(others["the host's screen"], Vector3(5.2, 0, 0), null)
	main.net = null
	for name: String in ["another screen", "another on a bad line"]:   # (on every screen at the same spot)
		main.bump(others[name], Vector3(5.2, 0, 0), null)
	await create_timer(1.2).timeout
	for name: String in others:
		var off := 0.0
		for w: Array in ways[name]:
			off = maxf(off, (w[1] as Vector3).distance_to(ways[name][0][1]))
		check(off < 0.005 and others[name].global_position.x > -3.8, "%s: it goes (%.1f m), they stay (%.0f mm)" % [name, others[name].global_position.x + 4.0, off * 1000.0])
		others[name].queue_free()
	await put_away()


# They slide into a real crate: that goes at the same moment, and as far, as if a real one had come.
func _into_another() -> void:
	print("\nshoved into a real crate")
	for decoys: bool in [false, true]:
		sent_out = decoys
		await ready_up("crate", Vector3(-4, 0, 0))
		var next := {}
		for name: String in ["a real prop", "their own screen", "the host's screen"]:
			next[name] = real("crate", Vector3(-3.0, 0, LANES[name]))   # (nearer than it takes to tip over)
		await frames(5)
		var say := func(thing: Node, push: Vector3) -> void:   # (what their game tells the host: there it is the crate in the host's lane)
			if thing == next["their own screen"]:
				await frames(3)
				wire.sender = PLAYER
				host.c_bump(int(next["the host's screen"].get_meta("prop_index")), -1, push, sent_out)
		me.bumped.connect(say)
		quiet()
		shove(Vector3(8.3, 0, 0))
		main.net = host
		var went_at := {}
		var began := here()
		while here() - began < 2.0:
			await physics_frame
			for name: String in next:
				if not went_at.has(name) and next[name].global_position.x > -2.995:
					went_at[name] = here() - began
		main.net = null
		me.bumped.disconnect(say)
		var late: float = went_at.get("the host's screen", INF) - went_at.get("a real prop", 0.0)
		var off: float = next["the host's screen"].global_position.x - next["a real prop"].global_position.x
		check(went_at.has("a real prop") and absf(late) < 0.05 + longest and absf(off) < 0.02, "%s: the crate they slide into goes with the one a real crate slides into (%.0f ms later, %.0f mm further)"
				% ["a decoy" if decoys else "a player", late * 1000.0, off * 1000.0])
		for n: Node in next.values():
			n.queue_free()
		await put_away()
	sent_out = false


# ...and into a gate that swings: it opens as they get there.
func _into_a_gate() -> void:
	print("\nshoved into a gate")
	await ready_up("crate", Vector3(GATE, 0, 0))
	var gates := {}
	for name: String in ["a real prop", "the host's screen"]:
		gates[name] = load("res://scripts/door_leaf.gd").find(self, Vector3(GATE, 0, LANES[name] + PropLib.dims("crate").z * 0.5 + 0.15))
	quiet()
	main.net = host
	for name: String in ["a real prop", "the host's screen"]:
		main.bump(things[name], Vector3(0, 0, 8.3), null)
	main.net = null
	var opened := {}
	var began := here()
	while here() - began < 1.5:
		await physics_frame
		for name: String in gates:
			if not opened.has(name) and gates[name].way != 0:
				opened[name] = [here() - began, gates[name].way]
	var late: float = opened.get("the host's screen", [INF, 0])[0] - opened.get("a real prop", [0.0, 0])[0]
	check(opened.has("a real prop") and absf(late) < 0.05 + longest and opened["the host's screen"][1] == opened["a real prop"][1], "it opens for them as for a real crate, the same way (%.0f ms later)" % (late * 1000.0))
	await put_away()


# Shoved, and off they walk: then it is their own way that is seen, without a jump.
func _walks_off() -> void:
	print("\nshoved, and off they walk")
	await ready_up("crate", Vector3(-4, 0, 0))
	player.pivot.rotation.y = 0.0   # (hiding turned his view)
	shove(Vector3(8.3, 0, 0))
	await frames(14)
	player.test_input = {"dir": Vector2(-1, 0)}
	await frames(70)
	player.test_input = {}
	await create_timer(0.8).timeout
	for name: String in LINE:
		var end := went(name, INF).distance_to(went("their own screen", INF))
		check(end < 0.03 and went(name, INF).x < -1.0, "%s has them where they are (%.0f mm off, %.1f m the other way)" % [name, end * 1000.0, -went(name, INF).x])
		check(jumps(name, 9.0) < 0.12 + longest * 9.0, "...and never saw them jump (%.0f cm too far in one picture)" % (jumps(name, 9.0) * 100.0))
	await put_away()


# Everybody is told of a shove, and their own game knows nothing of it: they are where they say they are, and get back there without a jump.
func _stays() -> void:
	print("\na shove that their own game has nothing of")
	await ready_up("crate", Vector3(-4, 0, 0))
	for g: Array in [[host, "the host's screen"], games[0], games[1]]:
		g[0].shoved_there(middle(things[g[1]]), Vector3(5.2, 0, 0))
	await create_timer(2.6).timeout
	for name: String in LINE:
		check(went(name, INF).length() < 0.01, "%s has them where they are (%.0f mm off)" % [name, went(name, INF).length() * 1000.0])
		check(jumps(name, 9.0) < 0.05 + longest * 9.0, "...and never saw them jump (%.0f cm too far in one picture)" % (jumps(name, 9.0) * 100.0))
	await put_away()
