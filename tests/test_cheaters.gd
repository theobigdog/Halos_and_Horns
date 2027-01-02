# Cheaters and jerks (Dec 25): what a hacked game may try, and what becomes of it; and bans, the lock, chat and reports.
# One computer, no network: messages are handed to the host's net_game.gd as they would arrive (as in test_host_checks.gd).
# That honest players are left alone is test_honest_moves.gd's.
#   godot --headless --fixed-fps 60 -s res://tests/test_cheaters.gd
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const NetGame = preload("res://scripts/net_game.gd")
const Moderation = preload("res://scripts/moderation.gd")
const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Skills = preload("res://scripts/skills.gd")

const RATE := 30.0

var main: Node
var net: Node
var wire
var failures := 0


class Host extends NetGame:
	var clock := 1000.0
	func now() -> float:
		return clock


class Wire extends MultiplayerAPIExtension:
	var sender := 0
	var sent := []
	var line: MultiplayerPeer = null
	var reads := Callable()   # what comes in at the next poll
	func _poll() -> Error:
		if reads.is_valid():
			reads.call()
		return OK
	func _rpc(peer: int, _object: Object, method: StringName, args: Array) -> Error:
		sent.append([peer, str(method), args])
		return OK
	func _get_multiplayer_peer() -> MultiplayerPeer:
		return line
	func _get_remote_sender_id() -> int:
		return sender
	func _get_unique_id() -> int:
		return 1


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	seed(20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await physics_frame
	Moderation.BANS_PATH = "user://bans_test.cfg"
	Moderation.REPORTS_DIR = "user://reports_test"
	Moderation.SafeFile.forget(Moderation.BANS_PATH)
	for f in DirAccess.get_files_at(Moderation.REPORTS_DIR) if DirAccess.dir_exists_absolute(Moderation.REPORTS_DIR) else PackedStringArray():
		DirAccess.remove_absolute(Moderation.REPORTS_DIR.path_join(f))
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": []}))
	for i in 5:
		await physics_frame
	net = Host.new()
	net.main = main
	net.is_host = true
	net.phase = "hunting"
	net.touch_wait = 0.0   # (what they are allowed is looked at here; when it is seen, test_touch_seen.gd)
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	wire = Wire.new()
	set_multiplayer(wire, net.get_path())
	# --only=walls,heights: just those (parts of it may run side by side)
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	for part: String in ["moves", "speeds", "dashes", "silences", "heights", "walls", "underground", "possesses", "waiting_angels", "host_reads", "copies", "changes_shape", "throws", "floods", "hiding", "decoy_shoves", "unseen", "strikes", "doorstep", "steam_names", "cut_lines", "sent_away", "chat", "reports", "words"]:
		if only.is_empty() or part in only:
			await call("_" + part)
	net.queue_free()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


# The host (1), and guests 2.. in the round.
func table(guests: int, roles := {}) -> void:
	net.clock += 1000.0
	net._clear_remotes()
	net.minions.clear()
	net._sent.clear()
	net._too_much.clear()
	net.peers = {}
	net.phase = "hunting"
	net.cheat_log.clear()
	for id in range(1, guests + 2):
		var rec: Dictionary = net._new_record("P%d" % id)
		net.peers[id] = rec
		rec["role"] = roles.get(id, "angel")
		rec["keys"] = [Moderation.key("install", "%032x" % id)]
		net._new_body(rec)
		rec["in_round"] = true
		net._reset_round_mirrors(rec)
		stand(id, Vector3(id * 3.0 - 20.0, 0, 0))
	net.clock += 5.0
	wire.sent.clear()


func stand(id: int, at: Vector3) -> void:
	var rec: Dictionary = net.peers[id]
	net._place(rec, at)
	rec["last_time"] = net.clock
	net.clock += 5.0
	if id != 1:
		wire.sender = id
		for i in 20:   # (long enough to be somebody heard from all along)
			say(at, rec["form"])


func say(at: Vector3, form := "", dt := 1.0 / RATE, pose := Transform3D.IDENTITY) -> void:
	net.clock += dt
	net.c_state(at, 0.0, form, false, false, pose)


func block(middle: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	b.add_child(c)
	main.add_child(b)
	b.global_position = middle
	return b


func got(what: String) -> bool:
	return net.cheat_log.any(func(l): return what in l)


func sent(to: int, method: String) -> Array:
	return wire.sent.filter(func(m): return m[0] == to and m[1] == method)


func _moves() -> void:
	var roof := block(Vector3(0, 7.5, 20), Vector3(12, 1, 6))
	var wall := block(Vector3(0, 3, -10), Vector3(20, 6, 0.3))
	for i in 3:
		await physics_frame
	# up
	table(1)
	stand(2, Vector3(0, 0, 16))
	say(Vector3(0, 8.0, 17.02))
	check(got("going up too fast") and net.peers[2]["pos"].y < 1.0, "from the ground onto a roof at once: refused %s" % [net.cheat_log])
	check(sent(2, "s_correct").size() == 1, "...and put back")
	table(1)
	net.peers[2]["loadout"]["angel"] = ["kick", "cherub"]
	stand(2, Vector3(0, 0, 16))
	net.clock += 1.0
	for i in 20:
		say(Vector3(0, 8.0, 17.02) if i % 2 == 0 else Vector3(0, 0, 16))
	check(net.peers[2]["pos"].y < 1.0 and got("going up"), "...waiting a second first, and trying over and over")
	# walls
	table(1)
	stand(2, Vector3(0, 0, -9))
	var z := -9.0
	while z > -11.0:
		z -= 0.2
		say(Vector3(0, 0, z))
	check(got("through a wall") and net.peers[2]["valid_pos"].z > -10.0, "walking straight through a wall: refused, and still on this side of it")
	table(1)
	stand(2, Vector3(0, 0, -9))
	say(Vector3(0, 0, -12))
	check(got("through a wall"), "...jumping to the other side in one go")
	table(1)
	stand(2, Vector3(0, 0, -9))
	say(Vector3(0, 0, -12), "", 0.4)
	check(got("through a wall"), "...or keeping quiet for a moment first, 10 m from either end of it")
	table(1)
	stand(2, Vector3(9.3, 0, -9))
	say(Vector3(9.3, 0, -11), "", 0.4)
	check(net.cheat_log.is_empty(), "round the end of it with reports lost on the way: nobody's cheat %s" % [net.cheat_log])
	table(1, {2: "demon"})
	net.peers[2]["form"] = "apple"
	stand(2, Vector3(0, 0, -9))
	say(Vector3(0, 0, -11), "apple")
	check(got("through a wall"), "an apple doesn't go through it either")
	# (small ones may cut the corner of a step, up to it and off it, and not of a wall)
	var low := block(Vector3(0, 0.6, 5), Vector3(20, 1.2, 0.3))
	var step := block(Vector3(12, 0.2, 5), Vector3(3, 0.4, 3))
	await physics_frame
	await physics_frame
	for e: Array in [[Vector3(0, 0, 5.4), Vector3(0, 0, 4.6), true, "through a wall as high as its waist would be"], [Vector3(0, 0, 5.4), Vector3(0, 1.2, 5.0), true, "onto that wall in one go"],
			[Vector3(0, 0, 5.4), Vector3(0, 0.2, 4.6), true, "through it with a hop"], [Vector3(12, 0, 6.7), Vector3(12, 0.4, 6.3), false, "up a step"], [Vector3(12, 0.4, 6.3), Vector3(12, 0, 6.7), false, "off it again"]]:
		table(1, {2: "demon"})
		net.peers[2]["form"] = "apple"
		stand(2, e[0])
		say(e[1], "apple")
		check(net.cheat_log.is_empty() != e[2], "an apple %s: %s %s" % [e[3], "refused" if e[2] else "fine", net.cheat_log])
	# a table one ends up in the top of: out below is fine, out through the wall beside it is not, nor down through a floor
	var top := block(Vector3(-12, 0.45, 5), Vector3(3, 0.1, 3))
	var side := block(Vector3(-13.6, 1, 5), Vector3(0.1, 2, 3))
	var story := block(Vector3(-12, 3.0, -5), Vector3(5, 0.2, 5))
	await physics_frame
	await physics_frame
	for e: Array in [[Vector3(-12, 0.48, 5), Vector3(-12.1, 0.02, 5.1), false, "pushed out below a low table"], [Vector3(-13.3, 0.48, 5), Vector3(-13.9, 0.02, 5), true, "...and through the wall beside it"],
			[Vector3(-12, 3.08, -5), Vector3(-12.1, 2.6, -5), true, "down through a floor"]]:
		table(1, {2: "demon"})
		net.peers[2]["form"] = "apple"
		stand(2, e[0])
		say(e[1], "apple")
		check(net.cheat_log.is_empty() != e[2], "an apple %s: %s %s" % [e[3], "refused" if e[2] else "fine", net.cheat_log])
	table(1)
	stand(2, Vector3(0, 0, -9.3))
	for i in 40:
		say(Vector3(0, 0, -10.7))
		for n in 30:
			say(Vector3(0, 0, -9.3))
	check(net.cheat_log.size() == 40 and net.peers[2]["valid_pos"].z > -10.0 and float(net.peers[2].get("strikes", 0.0)) <= 1.0, "pushed at the same wall for 40 s: refused every time (%d), and held against them once" % net.cheat_log.size())
	# saying "I lie on my side" is no way through a wall, only under what a lying one fits under
	var beam := block(Vector3(20, 2.0, 5), Vector3(6, 2.6, 0.3))   # (from 0.7 m up)
	await physics_frame
	await physics_frame
	var lies := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.2, 0))
	for e: Array in [[Vector3(0, 0, -9.7), Vector3(0, 0, -10.3), lies, true, "lying, through a wall"], [Vector3(0, 0, 5.3), Vector3(0, 0, 4.7), lies, true, "lying, through a low wall"],
			[Vector3(20, 0, 5.3), Vector3(20, 0, 4.7), lies, false, "lying, under a beam it fits under"],
			[Vector3(0, 0, -9.7), Vector3(0, 0, -10.3), Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * 0.001, Vector3.ZERO), true, "with a pose shrunk to nothing, through a wall"],
			[Vector3(0, 0, -9.7), Vector3(0, 0, -10.3), Transform3D(Basis() * NAN, Vector3.ZERO), true, "with a pose that is no number, through a wall"]]:
		table(1, {2: "demon"})
		net.peers[2]["form"] = "furniture/lamp_standing"
		stand(2, e[0])
		say(e[1], "furniture/lamp_standing", 1.0 / RATE, e[2])
		check(net.cheat_log.is_empty() != e[3], "a lamp %s: %s %s" % [e[4], "refused" if e[3] else "fine", net.cheat_log])
	beam.free()
	top.free()
	side.free()
	story.free()
	low.free()
	step.free()
	roof.free()
	wall.free()
	for i in 2:
		await physics_frame


# Runs this far a second for so long, back and forth over 40 m of open ground: how far they got.
func run(speed: float, secs: float, form := "") -> float:
	var x := 0.0
	var way := 1.0
	var went := 0.0
	for i in int(secs * RATE):
		x += way * speed / RATE
		if absf(x) > 20.0:
			way = -signf(x)
			x = 20.0 * signf(x)
		var was: Vector3 = net.peers[2]["valid_pos"]
		say(Vector3(x, 0, 24), form)
		went += was.distance_to(net.peers[2]["valid_pos"])
	return went


func strikes() -> float:
	return float(net.peers[2].get("strikes", 0.0))


func _speeds() -> void:
	for e: Array in [["angel", "", 9.6, false], ["angel", "", 13.5, true], ["demon", "", 10.4, false], ["demon", "", 13.8, true]]:
		table(1, {2: e[0]})
		stand(2, Vector3(0, 0, 24))
		run(e[2], 20.0, e[1])
		check(got("moving too fast") == e[3], "%s at %.1f m/s for 20 s: %s %s" % [e[0], e[2], "refused" if e[3] else "fine", net.cheat_log.slice(0, 2)])
	var slow := ""      # (the slowest thing there is)
	for k: String in PropLib.type_names():
		if slow == "" or PropLib.speed(k) < PropLib.speed(slow):
			slow = k
	for fast: bool in [false, true]:
		table(1, {2: "demon"})
		net.peers[2]["form"] = slow
		stand(2, Vector3(0, 0, 24))
		run(10.4 if fast else PropLib.speed(slow) * 1.6, 20.0, slow)
		check(got("moving too fast") == fast, "a %s %s: %s %s" % [slow, "as fast as a demon runs" if fast else "at a run of its own", "refused" if fast else "fine", net.cheat_log.slice(0, 2)])
	NetGame.GameRules.current["angel_speed"] = 1.8
	table(1)
	stand(2, Vector3(0, 0, 24))
	run(9.6 * 1.8, 20.0)
	check(net.cheat_log.is_empty(), "angels x1.8 by the rules: as fast as that %s" % [net.cheat_log.slice(0, 2)])
	NetGame.GameRules.current.erase("angel_speed")


# The dash: once, as far as it goes, and no more often than its cooldown.
func _dashes() -> void:
	var dash := func(at: Vector3) -> bool:
		if not net._skill_allowed(2, "dash", at + Vector3.UP * 1.3):
			return false
		net.grant_dash(2)
		return true
	var dasher := func() -> void:
		table(1)
		net.peers[2]["loadout"]["angel"] = ["dash", "cherub"]
		stand(2, Vector3(0, 0, 24))
	dasher.call()
	check(dash.call(Vector3(0, 0, 24)), "a dash")
	var x := 0.0
	var going := 16.5
	for i in 60:   # (as player.gd does it, running on the ground meanwhile)
		x += (22.0 if i < 12 else 9.6 + going) / RATE
		going -= 9.0 / RATE if i >= 12 and going > 0.0 else 0.0
		say(Vector3(x * 0.6, 0, 24 - x * 0.8))
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].distance_to(Vector3(0, 0, 24)) > 30.0, "...takes them as far as it does %s" % [net.cheat_log.slice(0, 2)])
	dasher.call()
	dash.call(Vector3(0, 0, 24))
	var went := run(40.0, 4.0)
	check(got("moving too fast") and went < 110.0, "...and not on and on: at 40 m/s they are stopped (%.0f m in 4 s)" % went)
	dasher.call()
	net.peers[2]["quick_skills_until"] = net.clock + 1000.0
	var cd := Skills.cooldown("dash", true) / 3.0
	var many := 0
	for i in int(60.0 * RATE):
		say(Vector3(0, 0, 24))
		many += int(dash.call(Vector3(0, 0, 24)))
	check(many >= int(60.0 / cd) and many <= int(60.0 / cd) + 1, "asked for all the time, in a minute no more dashes than the cooldown (%.1f s) gives: %d" % [cd, many])
	# the word of one held up, the word of the next one not
	cd = Skills.cooldown("dash", true)
	dasher.call()
	say(Vector3(0, 0, 24), "", 2.0)
	check(dash.call(Vector3(0, 0, 24)), "a dash at the end of 2 s without a word: it may have been two seconds ago")
	for i in int((cd - 1.9) * RATE):
		say(Vector3(0, 0, 24))
	check(dash.call(Vector3(0, 0, 24)), "...so the next one comes 1.9 s sooner: fine")
	dasher.call()
	many = 0
	for i in 60:   # (two minutes of nothing but that)
		say(Vector3(0, 0, 24), "", 2.0)
		many += int(dash.call(Vector3(0, 0, 24)))
	check(many <= int(120.0 / cd) + 1, "going quiet before every one: no more of them than the cooldown (%.1f s) gives: %d in two minutes" % [cd, many])
	# its word comes 0.3 s late, after the places it led to
	dasher.call()
	for i in 21:
		say(Vector3(0, minf(i * 22.0 / RATE, 8.8) * 0.9, 24 - minf(i * 22.0 / RATE, 8.8) * 0.4))
		if i == 9:
			check(dash.call(Vector3(0, 0, 24)), "the word of a dash comes 0.3 s after the first places: it is taken")
	check(net.cheat_log.is_empty(), "...and nobody is refused %s" % [net.cheat_log])
	check(not dash.call(net.peers[2]["pos"]), "...and it was one dash, not two")


# As high as something takes them, and in the air as long as they fall.
func _heights() -> void:
	var up := func(role: String, loadout: Array, speed: float, secs := 6.0) -> float:
		table(1, {2: role})
		net.peers[2]["loadout"][role] = loadout
		stand(2, Vector3(0, 0, 24))
		for i in int(secs * RATE):
			say(Vector3(0, i * speed / RATE, 24))
			if not net.cheat_log.is_empty():
				break
		return net.peers[2]["valid_pos"].y
	var most: float = up.call("angel", ["kick", "cherub"], 5.0)
	check(most < 5.0 and got("higher than anything"), "up into the air bit by bit, from the ground: no higher than a jump and a pull-up (%.1f m) %s" % [most, net.cheat_log])
	most = up.call("demon", ["guise", "teleport"], 5.0)
	check(most < 3.0 and got("higher than anything"), "...a demon no higher than a jump (%.1f m)" % most)
	most = up.call("angel", ["leap", "cherub"], 5.0)
	check(most > 7.0 and most < 9.0, "...with Leap of Faith as high as that takes them (%.1f m)" % most)
	# a dash into the wall round the map
	for dashes: bool in [true, false]:
		table(1)
		stand(2, Vector3(main.MAP_HALF - 1.0, 0, 24))
		if dashes:
			net.grant_dash(2)
		say(Vector3(main.MAP_HALF + 0.47, 0, 24), "", 0.1)
		check(net.cheat_log.is_empty() == dashes, "into the wall round the map as far as their middle, %s: %s" % ["dashing" if dashes else "on foot", ("fine" if dashes else "no") + " %s" % [net.cheat_log]])
	# nothing heard since the round began: that is a silence too
	table(1)
	net._place(net.peers[2], Vector3(0, 0, 24))
	net.peers[2].erase("told_at")
	net.clock += 1.5
	say(Vector3(8, 0, 24), "", 0.0)
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].x > 7.0, "8 m from their start, 1.5 s after it, the first word there is: fine (%.1f)" % net.peers[2]["valid_pos"].x)
	# up with Fly while no word gets through, and let go of it by the first one
	for flies: bool in [true, false]:
		table(1, {2: "demon"})
		net.peers[2]["loadout"]["demon"] = ["guise", "fly" if flies else "teleport"]
		net.peers[2]["hatred"] = 90.0
		stand(2, Vector3(0, 0, 24))
		say(Vector3(4, 13, 24), "", 1.8)
		check(net.cheat_log.is_empty() == flies, "13 m up after 1.8 s without a word, %s: %s" % ["with Fly" if flies else "without Fly", "fine" if flies else "no"])
	# up a ramp 6 m high while no word gets through, and a jump at the top of it. (Without the ramp: no)
	for there: bool in [true, false]:
		var ramp := block(Vector3(40, 3, 24), Vector3(12, 0.3, 4))
		ramp.rotation.z = asin(0.5)
		var top := block(Vector3(48.2, 5.85, 24), Vector3(6, 0.3, 4))
		if not there:
			ramp.free()
			top.free()
		await physics_frame
		await physics_frame
		table(1, {2: "demon"})
		net.peers[2]["loadout"]["demon"] = ["guise", "teleport"]
		stand(2, Vector3(34.6, 0, 24))
		say(Vector3(46.5, 7.2, 24), "", 2.2)
		check(net.cheat_log.is_empty() == there, "2.2 s without a word, then 7 m up, %s: %s %s" % ["at the end of a ramp" if there else "with nothing there", "fine" if there else "no", net.cheat_log])
		check(strikes() == 0.0, "...and no strike for it either way")
		# (up it, and off its side)
		table(1, {2: "demon"})
		net.peers[2]["loadout"]["demon"] = ["guise", "teleport"]
		stand(2, Vector3(34.6, 0, 26.6))
		say(Vector3(43.5, 5.4, 26.8), "", 1.6)
		check(net.cheat_log.is_empty() == there, "1.6 s without a word, then 5 m up beside it, %s" % ["up the ramp and off its side: fine" if there else "with nothing there: no"])
		if there:
			ramp.free()
			top.free()
	# from the ground onto a roof 8 m up, and a wall to climb by
	var high := block(Vector3(0, 4, 14), Vector3(8, 8, 8))
	var low := block(Vector3(20, 1.5, 14), Vector3(8, 3, 8))
	await physics_frame
	await physics_frame
	table(1)
	net.peers[2]["loadout"]["angel"] = ["kick", "cherub"]
	stand(2, Vector3(0, 0, 19))
	for i in 60:
		say(Vector3(0, minf(i * 0.15, 8.0), 18.6 if i < 55 else 17.0))
	check(net.peers[2]["valid_pos"].y < 5.0, "onto a roof 8 m up without anything that gets them there: no (%.1f m)" % net.peers[2]["valid_pos"].y)
	table(1)
	net.peers[2]["loadout"]["angel"] = ["kick", "cherub"]
	stand(2, Vector3(20, 0, 18.6))
	for i in 40:   # (a jump, hands on the edge, and up)
		say(Vector3(20, minf(i * 0.1, 3.0), 18.6 if i < 32 else 17.5))
	for i in 20:
		say(Vector3(20, 3.0 + minf(i, 10) * 0.1, 17.5))
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].y > 3.9, "over the edge of one 3 m up, and a jump from there: fine %s" % [net.cheat_log])
	high.free()
	low.free()
	await physics_frame
	# in the air with the ground not far below: a jump is over soon
	for e: Array in [[2.0, true], [0.0, false]]:
		table(1)
		stand(2, Vector3(0, 0, 24))
		for i in 6:
			say(Vector3(0, minf(i * 0.18, 0.9), 24))
		for i in 300:
			say(Vector3((i % 60) * 0.2 if i % 120 < 60 else 12.0 - (i % 60) * 0.2, e[0], 24))
		check(got("floating") == e[1], "ten seconds' walk %.0f m over the ground: %s %s" % [e[0], "pulled down" if e[1] else "fine", net.cheat_log.slice(0, 2)])
	# leap after leap, and every time they come down the words are lost
	table(1)
	net.peers[2]["loadout"]["angel"] = ["leap", "cherub"]
	stand(2, Vector3(0, 0, 24))
	var lost := 0.0
	for i in int(4 * 1.651 * RATE):
		var s := fmod(i / float(RATE), 1.651)
		var high_up := 12.0 * s - 6.6 * s * s if s < 0.909 else 5.45 - 9.9 * (s - 0.909) * (s - 0.909)
		lost += 1.0 / RATE
		if i < 5 or high_up > 1.6:
			say(Vector3(0, maxf(high_up, 0.0), 24), "", lost)
			lost = 0.0
	check(net.cheat_log.is_empty(), "four leaps in a row, and no word from near the ground: fine %s" % [net.cheat_log.slice(0, 2)])
	table(1)
	stand(2, Vector3(0, 0, 24))
	for i in 6:
		say(Vector3(0, minf(i * 0.18, 0.9), 24))
	for i in 100:
		say(Vector3(0, 2.0, 24), "", 0.13)
	check(got("floating"), "13 s in the air 2 m up, with a word every 0.13 s: pulled down %s" % [net.cheat_log.slice(0, 1)])
	# a dash straight up, and no more than one
	table(1)
	net.peers[2]["loadout"]["angel"] = ["dash", "cherub"]
	stand(2, Vector3(0, 0, 24))
	net._skill_allowed(2, "dash", Vector3(0, 1.3, 24))
	net.grant_dash(2)
	var y := 0.0
	var v := 22.0
	for i in 110:
		y += v / RATE
		if i >= 12:
			v -= net._gravity() * (1.0 if v > 0.0 else main.player.tuning["fall_multiplier"]) / RATE
		elif i == 11:
			v = 16.5
		say(Vector3(0, maxf(y, 0.0), 24))
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].y < 0.1, "a dash straight up, and down again: fine %s" % [net.cheat_log])
	table(1)
	net.peers[2]["loadout"]["angel"] = ["dash", "cherub"]
	stand(2, Vector3(0, 0, 24))
	net._skill_allowed(2, "dash", Vector3(0, 1.3, 24))
	net.grant_dash(2)
	for i in 90:
		say(Vector3(0, minf(i * 0.6, 38.0), 24))
	check(net.peers[2]["valid_pos"].y < 28.0 and got("higher than anything"), "...38 m up with one: no (%.1f m)" % net.peers[2]["valid_pos"].y)
	# a bouncy pad, passed while nothing got through
	main.BOUNCIES.append(Vector3(3, 0, 24))
	table(1)
	net.peers[2]["loadout"]["angel"] = ["kick", "cherub"]
	stand(2, Vector3(0, 0, 24))
	say(Vector3(5, 9, 24), "", 0.8)
	check(net.cheat_log.is_empty(), "over a bouncy pad while nothing came from them for 0.8 s, and 9 m up: fine %s" % [net.cheat_log])
	main.BOUNCIES.clear()
	# on the run, through a portal, and on: all of it comes in at once
	var had: Array = main.PORTALS.duplicate()
	main.PORTALS.clear()
	main.PORTALS.append_array([{"xf": Transform3D(Basis(), Vector3(5, 1.2, 24)), "r": 1.3, "to": 1, "color": "ffffff"}, {"xf": Transform3D(Basis(), Vector3(-20, 1.2, 24)), "r": 1.3, "to": 0, "color": "ffffff"}])
	table(1, {2: "demon"})
	stand(2, Vector3(0, 0, 24))
	net.clock += 1.9
	for i in 57:
		say(Vector3(i * 0.33 if i < 15 else -20.0 + (i - 15) * 0.33, 0, 24), "", 0.0)
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].x > -7.0, "1.9 s that come in at once, through a portal on the run: fine %s" % [net.cheat_log.slice(0, 2)])
	main.PORTALS.clear()
	main.PORTALS.append_array(had)


# Through a wall, by every way there is of saying so.
func _walls() -> void:
	var wall := block(Vector3(0, 3, -10), Vector3(30, 6, 0.3))
	var gate := [block(Vector3(-9, 3, 10), Vector3(17, 6, 0.3)), block(Vector3(9, 3, 10), Vector3(17, 6, 0.3))]   # (a gap of 1 m in the middle)
	var story := block(Vector3(20, 3.0, 0), Vector3(8, 0.2, 8))
	var crate := Node3D.new()
	crate.set_meta("prop_type", "crate")
	main.add_child(crate)
	crate.global_position = Vector3(0, 0, -7)
	main.props.append(crate)
	for i in 3:
		await physics_frame
	var past := func() -> bool: return net.peers[2]["valid_pos"].z < -10.0
	table(1)
	stand(2, Vector3(0, 0, -9))
	say(Vector3(0, 0, -11), "", 0.7)
	check(not past.call() and got("through a wall") and strikes() == 0.0, "0.7 s without a word, then on the other side of a long wall: put back, and nothing held against them")
	for i in 10:
		say(Vector3(0, 0, -11), "", 0.8)
	check(not past.call(), "...again and again: still no")
	table(1)
	stand(2, Vector3(0, 0, -9.7))
	for i in 60:
		say(Vector3(0, 0, -9.7 - i * 0.019))
	check(not past.call() and got("through a wall"), "through it 1.9 cm at a time: no (z %.2f)" % net.peers[2]["valid_pos"].z)
	for kinds: Array in [["", "crate"], ["not a thing", "nor this"]]:
		table(1, {2: "demon"})
		stand(2, Vector3(0, 0, -9.4))
		for i in 12:
			say(Vector3(0, 0, -9.4 - i * 0.25), kinds[i % 2])
		check(not past.call(), "changing shape on the way (%s): no" % [kinds])
	table(1)
	stand(2, Vector3(0, 0, -30))
	net._place(net.peers[2], Vector3(0, 0, -9))
	for i in 3:
		say(Vector3(0, 0, -9))
	for i in 12:
		say(Vector3(0, 0, -9 - i * 0.25))
	check(not past.call(), "just after the host put them before it: no")
	table(1)
	stand(2, Vector3(0, 0, -9))
	net.scare_player(2, Vector3(0, 0, -5), 2.0)
	for i in 90:
		say(Vector3(0, 0, -9 - minf(i * 0.25, 2.5)))
	check(not past.call(), "running away in fear: no")
	table(1)
	stand(2, Vector3(20, 3.1, 0))
	for i in 40:
		say(Vector3(20, 3.1 - i * 0.05, 0))
	# (the middle of them decides: up to their waist in it, and no further)
	check(net.peers[2]["valid_pos"].y > 3.1 - Bodies.height_for("angel") * 0.5 - 0.05 and got("through a wall"), "down through the floor of a story, 5 cm at a time: no (%.2f m up)" % net.peers[2]["valid_pos"].y)
	# put just over the wall by the host, while words from before are still coming in; then off from there
	table(1)
	stand(2, Vector3(0, 0, -9))
	net._place(net.peers[2], Vector3(0, 0, -11.2))
	for i in 9:
		say(Vector3(0, 0, -9))
	for i in 40:
		say(Vector3(i * 0.15, 0, -11.2 - i * 0.1))
	check(past.call() and net.cheat_log.is_empty() and net.peers[2]["valid_pos"].x > 5.0, "put just over a wall by the host, with words from before still coming in: they stay there %s" % [net.cheat_log])
	# over a wall 3 m high, by steps the host knows nothing of: that may be, once in a while. Into a room with a lid: never
	var low := block(Vector3(-45, 1.5, 0), Vector3(40, 3, 0.3))
	var room := [block(Vector3(40, 2, -2), Vector3(4, 4, 0.2)), block(Vector3(40, 2, 2), Vector3(4, 4, 0.2)), block(Vector3(38, 2, 0), Vector3(0.2, 4, 4)), block(Vector3(42, 2, 0), Vector3(0.2, 4, 4)), block(Vector3(40, 4.1, 0), Vector3(4.4, 0.2, 4.4))]
	for i in 2:
		await physics_frame
	table(1)
	stand(2, Vector3(-40, 0, 1.0))
	say(Vector3(-40, 0, -1.0), "", 1.5)
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].z < 0.0, "1.5 s without a word, and over a wall 3 m high: that may be %s" % [net.cheat_log])
	say(Vector3(-40, 0, 1.0), "", 1.5)
	check(net.peers[2]["valid_pos"].z < 0.0 and strikes() == 0.0, "...and straight back the same way: no, once in 20 s will do")
	table(1)
	stand(2, Vector3(40, 0, 3.0))
	say(Vector3(40, 0, 1.0), "", 0.7)
	check(net.peers[2]["valid_pos"].z > 2.0, "0.7 s without a word, and in a closed room: no")
	for b: Node in [low] + room:
		b.free()
	await physics_frame
	await _out_by_the_door()
	# a silence, a way looked for; then put somewhere by the host, and round a wall from there while nothing gets through
	table(1)
	stand(2, Vector3(5, 0, 9))
	say(Vector3(4, 0, 11), "", 0.65)
	net._place(net.peers[2], Vector3(5, 0, 9))
	say(Vector3(4, 0, 11), "", 1.2)
	check(net.peers[2]["valid_pos"].z > 10.0, "put somewhere, then 1.2 s without a word, and round through a gap 5 m off: fine")
	# put a little aside by the host, and off through the gate: they are judged from where they are, not from where they were put
	table(1)
	stand(2, Vector3(0.0, 0, 6.2))
	net._place(net.peers[2], Vector3(3.0, 0, 6.2))
	net.peers[2]["grace_until"] = 0.0
	for i in 40:
		say(Vector3(0, 0, 6.2 + i * 0.2))
	for i in 20:   # (soon nearer to where they were put than to where they stood)
		say(Vector3(i * 0.2, 0, 14.0))
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].z > 12.0, "put a little aside, and off through the gate at once: fine %s" % [net.cheat_log.slice(0, 2)])
	# far off, and back again round the wall while nothing gets through: words that may be from before don't end that silence
	table(1)
	stand(2, Vector3(5, 0, 14))
	net._place(net.peers[2], Vector3(5, 0, 6))
	for i in 3:
		say(Vector3(4, 0, 11.5), "", 0.4)
	for i in 3:
		say(Vector3(4, 0, 9.4))
	check(net.peers[2]["valid_pos"].z > 9.0 and net.cheat_log.is_empty(), "put before a wall from behind it, and back up to it after 1.2 s: fine %s" % [net.cheat_log])
	# round it with words missing is fine
	table(1)
	stand(2, Vector3(5, 0, 9))
	say(Vector3(4, 0, 11), "", 1.2)
	check(net.cheat_log.is_empty() and net.peers[2]["valid_pos"].z > 10.0, "1.2 s without a word, and round through a gap 5 m off: fine %s" % [net.cheat_log])
	table(1)
	stand(2, Vector3(5, 0, 9))
	say(Vector3(4, 0, 11), "", 0.65)
	check(net.peers[2]["valid_pos"].z < 10.0, "...in 0.65 s: it is too far")
	table(1, {2: "demon"})
	stand(2, Vector3(0.3, 0, 8.5))
	for i in 12:
		say(Vector3(0.3 - minf(i * 0.1, 0.3), 0, 8.5 + i * 0.3), "" if i < 4 else "crate")
	check(net.cheat_log.filter(func(l: String) -> bool: return "wall" in l).is_empty(), "through the gap, changing shape: fine %s" % [net.cheat_log])
	main.props.erase(crate)
	crate.free()
	for b: Node in [wall, story] + gate:
		b.free()
	await physics_frame


# Nothing is under the ground.
func _underground() -> void:
	table(1)
	stand(2, Vector3(0, 0, 24))
	say(Vector3(0, -0.8, 24))
	say(Vector3(0, 0, 24))
	check(net.cheat_log.is_empty() and sent(2, "s_teleport").is_empty(), "under the ground for one word: nothing is done about it")
	say(Vector3(0, -0.8, 24))
	for i in 30:
		say(Vector3(0, -2.9, 24))
	check(net.peers[2]["valid_pos"].y > -0.1 and got("under the ground") and strikes() == 0.0, "under the ground: no (%.2f), and nothing held against them" % net.peers[2]["valid_pos"].y)
	table(1, {2: "demon"})
	net.peers[2]["form"] = "apple"
	stand(2, Vector3(0, 0, 24))
	wire.sender = 2
	for i in 90:
		say(Vector3(0, -0.4, 24), "apple")
		net._host_tick(1.0 / RATE)
		await physics_frame
	check(net.peers[2]["valid_pos"].y > -0.1, "an apple all the way in the ground: put on top of it (%.2f)" % net.peers[2]["valid_pos"].y)
	table(1, {2: "demon"})
	net.peers[2]["form"] = "apple"
	stand(2, Vector3(0, 0, 24))
	for i in 90:
		say(Vector3(0, -0.04, 24), "apple")
		net._host_tick(1.0 / RATE)
		await physics_frame
	check(sent(2, "s_teleport").is_empty() and net.cheat_log.is_empty(), "...one that lies 4 cm in it stays")
	net._ticked_at = -1.0


# Taking a real prop over, as a demon could up to v0.26 (Possess): nobody has that skill, and a game that asks for it all the same gets nothing.
func _possesses() -> void:
	var were := [main.mode, main.net, main.round_root]
	main.round_root = Node3D.new()
	main.add_child(main.round_root)
	main.mode = "online"
	main.net = net
	var wall := block(Vector3(0, 3, -10), Vector3(20, 6, 0.3))
	var rail := block(Vector3(0, 0.45, 5), Vector3(20, 0.9, 0.2))
	for e: Array in [[Vector3(0, 0, -11.5), Vector3(0, 0, -8), "behind a wall"], [Vector3(3, 0, -5), Vector3(0, 0, -8), "4 m off"],
			[Vector3(0, 0, 3.6), Vector3(0, 0, 6.5), "behind a rail as high as their waist, right under it"], [Vector3(0, 0, 10), Vector3(0, 0, 24), "14 m off"]]:
		var had: int = main.props.size()
		main._spawn_prop("crate", e[0], Vector3.ZERO)
		for i in 3:
			await physics_frame
		table(1, {2: "demon"})
		net.peers[2]["loadout"]["demon"] = ["guise", "fly"]
		net.peers[2]["hatred"] = 100.0
		stand(2, e[1])
		net._get_or_make_remote(net.peers[2]["eid"]).apply_state(e[1], 0.0, "", "demon")
		net.remotes[net.peers[2]["eid"]].global_position = e[1]
		await physics_frame
		await physics_frame
		wire.sender = 2
		net.c_skill("possess", Vector3(e[1]) + Vector3.UP * 1.3, Vector3.FORWARD, e[0], had)
		net.peers[2]["loadout"]["demon"] = ["possess", "fly"]   # (not even if they had it)
		net.c_skill("possess", Vector3(e[1]) + Vector3.UP * 1.3, Vector3.FORWARD, e[0], had)
		check(net.peers[2]["form"] == "" and net.peers[2]["pos"] == e[1] and main.props[had].visible and main.props[had].is_in_group("prop"), "asking to possess a crate %s: nothing happens" % e[2])
		for q in main.props.slice(had):
			if is_instance_valid(q):
				q.free()
		main.props.resize(had)
	wall.free()
	rail.free()
	main.mode = were[0]
	main.net = were[1]
	main.round_root.free()
	main.round_root = were[2]
	await physics_frame


# While the demons hide, the angels are where they were put.
func _waiting_angels() -> void:
	table(2, {3: "demon"})
	stand(2, Vector3(0, 0, 24))
	stand(3, Vector3(10, 0, 24))
	net.phase = "hiding"
	net.phase_time = 20.0
	wire.sender = 2
	for i in 60:
		net.clock += 1.0 / RATE
		net.c_state(Vector3(i * 0.2, 0, 24), i * 0.01, "", false)
	check(net.peers[2]["pos"].x <= 1.5 and absf(net.peers[2]["yaw"] - 0.59) < 0.01, "an angel walks about while the demons hide: it stays where it is (%.1f m), and looks around" % net.peers[2]["pos"].x)
	check(net.cheat_log.is_empty(), "...and nothing is held against them")
	net.c_bump(-1, net.peers[3]["eid"], Vector3(1, 0, 0))
	check(net.peers[2].get("bump_ready", {}).is_empty(), "...nor do they push anything")
	wire.sender = 3
	for i in 60:
		say(Vector3(10 + i * 0.2, 0, 24))
	check(net.peers[3]["pos"].x > 20.0, "...the demon goes where it likes")
	wire.sender = 2
	net.phase_time = 0.3
	for i in 30:
		say(Vector3(1.4 + i * 0.2, 0, 24))
	check(net.peers[2]["pos"].x > 6.0 and net.cheat_log.is_empty(), "with their own clock a little ahead of the hunt: off they go %s" % [net.cheat_log])
	net.phase = "hunting"


# The host's own standing still excuses what comes in after it. The time it takes to read what the others sent doesn't.
func _host_reads() -> void:
	var wall := block(Vector3(0, 3, -10), Vector3(20, 6, 0.3))
	await physics_frame
	await physics_frame
	wire.line = OfflineMultiplayerPeer.new()
	var read := func() -> void:
		if net.has_method("_read_guests"):
			net._reads = true
			net._reading = 1
			net._read_guests()
			net._reads = false
			net._reading = 0
		else:
			wire.poll()
	for e: Array in [[0.0, 3.0, true], [1.6, 0.0, false]]:
		table(1)
		stand(2, Vector3(0, 0, -9))
		net._ticked_at = net.clock
		net._stall_until = 0.0
		net.clock += e[0]
		wire.reads = func() -> void:
			for i in 300:   # (what they say that takes so long, and that they are where they were)
				net.clock += e[1] / 300.0
				net.c_state(Vector3(0, 0, -9), 0.0, "", false)
			net.c_state(Vector3(0, 0, -11.5), 0.0, "", false)
			net.c_state(Vector3(0, 0, -11.5), 0.0, "", false)
		read.call()
		check((net.peers[2]["valid_pos"].z > -10.0) == e[2], "%s, and somebody is past a wall: %s" % ["it takes the host 3 s to read what came" if e[2] else "the host stood still for 1.6 s", "no" if e[2] else "that is let go"])
		wire.reads = Callable()
		net._ticked_at = net.clock
		net._stall_until = 0.0
	wire.line = null
	net._ticked_at = -1.0
	wall.free()
	# a shape the map has nothing of, over and over: a look at all of its props for each, so only so many
	table(1, {2: "demon"})
	stand(2, Vector3(0, 0, 24))
	for i in 10:
		say(Vector3(0, 0, 24), "tool_trowel")
	check(net.peers[2]["form"] == "" and net._changes_left(net.peers[2], net.clock) < 1.0, "asking for a shape the map has nothing of counts like a change (%.1f left)" % net._changes_left(net.peers[2], net.clock))
	await physics_frame


# Words that don't get through: what happened meanwhile happened.
# Jumping about in a hut with a roof on it as their line goes, and in the air outside when it is back: down, out by the door and up again takes its time.
func _out_by_the_door() -> void:
	var c := Vector3(-16, 0, -16)
	var hut := [block(c + Vector3(0, 2.5, -2.15), Vector3(4.6, 5, 0.3)), block(c + Vector3(-2.15, 2.5, 0), Vector3(0.3, 5, 4.6)), block(c + Vector3(2.15, 2.5, 0), Vector3(0.3, 5, 4.6)),
			block(c + Vector3(-1.45, 2.5, 2.15), Vector3(1.7, 5, 0.3)), block(c + Vector3(1.45, 2.5, 2.15), Vector3(1.7, 5, 0.3)), block(c + Vector3(0, 3.6, 2.15), Vector3(1.5, 2.8, 0.3)),
			block(c + Vector3(0, 5.15, 0), Vector3(4.6, 0.3, 4.6))]
	for way: Array in [[1.7, "1.7 s without a word", true], [0.5, "...in 0.5 s: there was no time for it", false], [1.7, "...with the door bricked up: no way", false]]:
		if way[1].ends_with("no way"):
			hut.append(block(c + Vector3(0, 1.1, 2.15), Vector3(1.5, 2.3, 0.3)))
		for i in 2:
			await physics_frame
		table(1)
		net.peers[2]["loadout"]["angel"] = ["dash", "leap"]
		stand(2, c)
		for i in 9:   # (up in a leap)
			say(c + Vector3(0, minf(i * 0.35, 2.8), 0))
		net.peers[2]["blind_at"] = net.now()   # (no leave to come through unseen)
		var out := c + Vector3(0, 3.0, 5.2)
		say(out, "", way[0])
		check((net.peers[2]["valid_pos"].distance_to(out) < 0.1) == way[2], "from a jump in a hut, down, out by the door and up in the air again, %s (%s, at %s)" % [way[1], net.cheat_log.slice(-1), net.peers[2]["valid_pos"].snapped(Vector3.ONE * 0.1)])
	for b: Node in hut:
		b.free()
	await physics_frame


func _silences() -> void:
	table(1)
	stand(2, Vector3(-10, 0, 24))
	say(Vector3(12, 0, 24), "", 2.4)
	check(net.cheat_log.is_empty() and net.peers[2]["pos"].x > 11.0, "2.4 s without a word, and 22 m further on, running: fine %s" % [net.cheat_log])
	table(1)
	net.peers[2]["loadout"]["angel"] = ["kick", "cherub"]
	stand(2, Vector3(-20, 0, 24))
	say(Vector3(20, 0, 24), "", 2.4)
	check(got("moving too fast"), "...and 40 m further: no")
	table(1)
	net.peers[2]["loadout"]["angel"] = ["kick", "cherub"]
	stand(2, Vector3(-20, 0, 24))
	for i in 30:
		say(Vector3(-20 + minf(i, 1) * 5.0 + i * 1.2, 0, 24))
	check(got("moving too fast"), "...nor 36 m/s with nothing missing")
	table(1)
	net.peers[2]["loadout"]["angel"] = ["kick", "cherub"]
	stand(2, Vector3(0, 0, 24))
	for i in 5:
		say(Vector3(0, 0, 24 - (i + 1) * 0.7))
	for i in 12:
		say(Vector3(i + 1.0, 0, 20.5))
	var there: Vector3 = net.peers[2]["pos"]
	check(net._skill_allowed(2, "cherub", Vector3(0, 1.3, 24)) and there.x > 5.0 and net.cheat_log.is_empty(), "a skill from where they were half a second ago: its word was held up %s" % [net.cheat_log])
	check(not net._skill_allowed(2, "kick", Vector3(-20, 1.3, 0)) and got("somewhere they aren't"), "...and from the other end of the map: no")
	# in the air, at the same spot, over and over: once
	table(1)
	stand(2, Vector3(0, 0, 24))
	for n in 4:
		net.peers[2]["air_time"] = 100.0
		net.peers[2]["valid_pos"] = Vector3(0, 6, 24)
		net.peers[2]["grace_until"] = 0.0
		net.peers[2]["bounce_until"] = 0.0
		net.peers[2]["high_ok"] = 7.0
		say(Vector3(0, 6, 24))
		net.clock += 0.1
	check(got("floating") and strikes() <= 1.0, "held up in the same spot of the air by something only they have: held against them once (%d noted)" % net.cheat_log.size())
	table(1, {2: "demon"})
	stand(2, Vector3(0, 0, 24))
	net.peers[2]["hatred"] = 10.0
	say(Vector3(0, 0, 24), "", 2.5)
	check(net.peers[2]["hatred"] > 10.0 + 2.4 * 4.0 * NetGame.GameRules.f("hatred_regen"), "their Hatred fills up in 2.5 s without a word as in any other (%.1f)" % net.peers[2]["hatred"])
	table(1)
	stand(2, Vector3(0, 0, 24))
	net._shrine_swap(2, ["dash", "cherub"])
	check(got("without the shrine") and strikes() == 0.0, "a swap away from the shrine: no, and nothing held against them")


func _copies() -> void:
	var crate := Node3D.new()      # (a round's props are laid out as it starts: here one is enough)
	crate.set_meta("prop_type", "crate")
	main.add_child(crate)
	crate.global_position = Vector3(20, 0, 20)
	var were: Array = main.props
	main.props = [crate]
	table(1, {2: "demon"})
	stand(2, Vector3(20, 0, 14))
	say(Vector3(20, 0, 14), "crate")
	check(net.peers[2]["form"] == "crate" and net.cheat_log.is_empty(), "a crate 6 m off: they may turn into one")
	for i in 60:
		say(Vector3(20, 0, 14.0 - i * 0.3), "crate")
	check(net.peers[2]["form"] == "crate" and net.cheat_log.is_empty(), "...and stay one as they go far away from it %s" % [net.cheat_log])
	table(1, {2: "demon"})
	stand(2, Vector3(-20, 0, -14))
	say(Vector3(-20, 0, -14), "crate")
	check(net.peers[2]["form"] == "" and got("with none near"), "...from across the map: no")
	table(1, {2: "demon"})
	stand(2, Vector3(20, 0, 10))
	say(Vector3(20, 0, -3), "crate", 1.0)
	check(net.peers[2]["form"] == "crate" and net.cheat_log.is_empty(), "...as they ran from beside it, with a second of their words lost: yes %s" % [net.cheat_log])
	table(1, {2: "demon"})
	stand(2, Vector3(20, 0, 14))
	say(Vector3(20, 0, 14), "tool_trowel")
	check(net.peers[2]["form"] == "" and got("with none near"), "a trowel, where the map has none: no")
	main.props = were
	crate.free()


# One shape and another, over and over: a new look is built for each change, so only so many are taken.
func _changes_shape() -> void:
	var crate := Node3D.new()
	crate.set_meta("prop_type", "crate")
	main.add_child(crate)
	crate.global_position = Vector3(20, 0, 8)
	main.props.append(crate)
	for every: int in [1, 10]:
		table(1, {2: "demon"})
		stand(2, Vector3(20, 0, 14))
		var changes := 0
		var asked := 0
		var want := ""
		for i in 300:   # (10 s of a game's messages)
			if i % every == 0:
				want = "crate" if want == "" else ""
				asked += 1
			var was: String = net.peers[2]["form"]
			say(Vector3(20, 0, 14), want)
			changes += int(net.peers[2]["form"] != was)
		if every == 1:
			check(changes >= 30 and changes <= 46 and net.cheat_log.is_empty(), "a new shape with every message: %d of %d in 10 s %s" % [changes, asked, net.cheat_log])
		else:
			check(changes == asked and net.cheat_log.is_empty(), "three a second, as with the mouse wheel: all of them (%d of %d) %s" % [changes, asked, net.cheat_log])
	main.props.erase(crate)
	crate.queue_free()


func _throws() -> void:
	table(2, {3: "demon"})
	stand(2, Vector3(0, 0, 0))
	var wall := block(Vector3(0, 2, -2), Vector3(8, 4, 0.3))
	main.get_world_3d().direct_space_state   # (made: it counts from the next step on)
	await physics_frame
	await physics_frame
	wire.sender = 2
	net.clock += 1.0
	net.c_throw(Vector3(0, 1.4, -4), Vector3(0, 0, -40), "holy_water" if NetGame.Blessings.KINDS.has("holy_water") else NetGame.Blessings.KINDS.keys()[0], 4.0 * NetGame.GameRules.f("throw_drop"), 1)
	var log: Dictionary = net.peers[2].get("throw_log", {})
	check(log.has(1) and (log[1]["origin"] as Vector3).z > -1.0, "a throw that says it started behind a wall starts on their own side of it (%s)" % [log.get(1, {}).get("origin")])
	wall.free()


func _floods() -> void:
	table(2)
	wire.sender = 2
	var asked := 0
	for i in 6000:
		if net._asks() == 2:
			asked += 1
	check(asked == int(NetGame.ASKS_AT_ONCE), "6,000 messages in an instant: %d are listened to" % asked)
	check(net.peers.has(2) and not net.peers[2].has("kicked"), "...which a line that stood still might do: not thrown out yet")
	for i in 2000:
		net._asks()
	check(net.peers[2].has("kicked"), "...8,000: thrown out")
	wire.sender = 3
	check(net._asks() == 3, "...and nobody else is held up")
	table(1)
	wire.sender = 2
	var ok := true
	for i in int(60.0 * 100.0):
		net.clock += 0.01
		ok = ok and net._asks() == 2
	check(ok, "100 a second for a minute, more than any game sends: all listened to")
	for i in 20000:
		net.clock += 0.001
		net.c_bump(-1, 1000 + i, Vector3.RIGHT)
	check(net.peers[2].get("bump_ready", {}).size() <= 65 or net.peers[2]["bump_ready"].size() < 400, "20,000 shoves of things that aren't there: the host remembers %d" % net.peers[2].get("bump_ready", {}).size())


func _hiding() -> void:
	table(3, {3: "demon", 4: "demon"})
	net.minions[4] = {"pos": Vector3(0, 0, 9), "yaw": 0.0, "form": "crate", "hp": 100.0, "until": INF, "last_time": net.clock}
	net._new_body(net.minions[4])
	net.phase = "hiding"
	net.phase_time = 20.0
	var rows: Array = net._states_for(2)
	check(rows.size() == 1 and rows[0][4] == "angel", "while the demons hide, an angel's game is told where the other angels are and no demon (%d rows)" % rows.size())
	check(net._states_for(3).size() == 4, "...a demon's hears of everybody")
	wire.sent.clear()
	net.send_fx("teleport", [Vector3.ZERO, Vector3.ONE], 3)
	net.send_fx("fire", [], 3)
	check(sent(2, "s_fx").size() == 1 and sent(4, "s_fx").size() == 2, "...nor where one teleported to")
	net.phase_time = 1.9
	check(net._states_for(2).size() == 4, "...two seconds before the hunt it is, so that nothing changes before their eyes")
	net.phase = "hunting"
	check(net._states_for(2).size() == 4, "the hunt begins: now it has to be told what to draw")


# A decoy that goes with a shove shoves what it slides into, as the prop would (Dec 26). Its owner's game says so; the host only
# believes that while something has it on the move, and only of what is right beside it.
func _decoy_shoves() -> void:
	table(3, {3: "demon"})
	var hit := []
	var was: Array = main.props
	var root_was: Node = main.round_root
	var net_was: Node = main.net
	main.net = net
	main.props = []
	main.round_root = Node3D.new()
	main.add_child(main.round_root)
	for x: float in [6.0, 14.0]:
		main._spawn_prop("crate", Vector3(x, 0, 9), Vector3.ZERO)
	var knocked := func(i: int) -> bool: return main.props[i].has_node("Knock") and main.props[i].get_node("Knock").is_physics_processing()
	var m := {"pos": Vector3(5, 0, 9), "yaw": 0.0, "form": "crate", "hp": 100.0, "until": INF, "last_time": net.clock, "pushed": 0.0, "pushed_until": 0.0}
	wire.sender = 3
	net.c_bump(0, -1, Vector3(20, 0, 0), true)
	check(not knocked.call(0), "a demon says their decoy shoved a crate: not without a decoy")
	net.minions[3] = m
	net._new_body(m)
	net.clock += 5.0
	net.c_bump(1, -1, Vector3(20, 0, 0), true)
	check(not knocked.call(1), "...with one: nor a crate nine meters from it")
	net.c_bump(0, -1, Vector3(20, 0, 0), true)
	check(knocked.call(0), "...the one right beside it goes: it may have walked into that")
	var r: Node3D = net._get_or_make_remote(m["eid"])
	r.apply_state(m["pos"], 0.0, "crate", "demon")
	r.global_position = m["pos"]
	net.c_bump(-1, net.OWN_DECOY, Vector3(5, 0, 0))
	check(sent(3, "s_minion_shoved").is_empty(), "they run into their own decoy, from far away: no")
	net._place(net.peers[3], Vector3(4, 0, 9))
	net.clock += 1.0
	net.c_bump(-1, net.OWN_DECOY, Vector3(5, 0, 0))
	check(sent(3, "s_minion_shoved").size() == 1, "...from beside it: it goes, and nobody had to tell them its number")
	net.clock += 1.0
	wire.sent.clear()
	net.c_bump(-1, net.OWN_DECOY, Vector3(5, 0, 0), true)
	net.c_bump(-1, m["eid"], Vector3(5, 0, 0), true)
	check(sent(3, "s_minion_shoved").is_empty(), "...it doesn't run into itself, to get along faster than it walks")
	net.c_bump(1, 777, Vector3(20, 0, 0), true)
	net.c_bump(-1, 777, Vector3(20, 0, 0), true)
	net.c_bump(-1, net.OWN_DECOY, Vector3(NAN, 0, 0))
	wire.sender = 2
	net.c_bump(-1, net.OWN_DECOY, Vector3(5, 0, 0))   # (they have none)
	check(true, "...and junk does nothing")
	_hard_shoves(m)
	main.round_root.queue_free()
	main.round_root = root_was
	main.net = net_was
	main.props = was
	net.minions.clear()
	net._remove_remote(m["eid"])


# How hard may somebody disguised shove what they say they have slid into? As hard as the host's own shove could have them going, once, that way
# and soon after it, and as what they were then. Everything else is worth what running into it is (Dec 26), or for a decoy walking into it.
func _hard_shoves(m: Dictionary) -> void:
	const HEAVY := "restaurant/oven"
	wire.sender = 3
	var rec: Dictionary = net.peers[3]
	var walk: float = PropLib.speed("crate") * main.Player.BUMP_SHARE
	var full: float = 20.0 / PropLib.shove_mass(HEAVY) * PropLib.mass(HEAVY) * main.Knock.CHAIN_SHARE   # (of a shove of 20)
	for decoy: bool in [false, true]:
		var who: Dictionary = m if decoy else rec
		var what := "a decoy" if decoy else "a demon"
		var other := "books"
		# they say `push`, `after` s from now: how hard is the crate beside them shoved?
		var says := func(push: Vector3, after := 0.4) -> float:
			net.clock += after
			var k: Node = main.props[0].get_node_or_null("Knock")
			if k:
				main.props[0].remove_child(k)
				k.free()
			net.c_bump(0, -1, push, decoy)
			k = main.props[0].get_node_or_null("Knock")
			return (k.vel as Vector3).length() * PropLib.shove_mass("crate") if k else 0.0
		var body := func(form: String) -> Node3D:   # (they are that from now on, right beside the crate)
			net.clock += 60.0
			who["form"] = form
			who["pushed_until"] = 0.0
			who.erase("sent")
			if not decoy:
				net._place(who, Vector3(5, 0, 9))
			var r: Node3D = net._get_or_make_remote(who["eid"])
			r.apply_state(Vector3(5, 0, 9), 0.0, form, "demon")
			r.global_position = Vector3(5, 0, 9)
			return r
		var near := func(a: float, b: float) -> bool: return absf(a - b) < 0.05
		var got: Array = []
		body.call("crate")
		got = [says.call(Vector3(30, 0, 0))]
		check(near.call(got[0], walk if decoy else 10.0), "%s nobody has shoved says 30: %.1f, as %s" % [what, got[0], "it walks (%.1f)" % walk if decoy else "ever"])
		for rule: float in [0.5, 1.8] if decoy else []:   # (it walks by the Custom rule, so it shoves by it: Dec 27)
			main.GameRules.current = main.GameRules.clean({"demon_speed": rule})
			body.call("crate")
			got = [says.call(Vector3(30, 0, 0)), says.call(Vector3(walk * rule - 0.1, 0, 0))]
			check(near.call(got[0], walk * rule) and near.call(got[1], walk * rule - 0.1), "...demons x%.1f: %.1f, as it walks then, and an honest %.1f is not cut" % [rule, got[0], got[1]])
			main.GameRules.current = main.GameRules.clean({})
		main.bump(body.call(HEAVY), Vector3(20, 0, 0), null, 30.0)
		got = [says.call(Vector3(30, 0, 0)), says.call(Vector3(30, 0, 0))]
		check(near.call(got[0], full) and full > 14.0, "...one just shoved with 20 as an oven: %.1f, what the real one gives (%.1f)" % [got[0], full])
		check(near.call(got[1], 10.0), "...and that once: then %.1f" % got[1])
		main.bump(body.call(HEAVY), Vector3(20, 0, 0), null, 30.0)
		got = [says.call(Vector3(full * 0.8, 0, 0))]
		check(near.call(got[0], full * 0.8), "...what they say if it is less (%.1f)" % got[0])
		for how: Array in [["the other way", Vector3(-30, 0, 0), 0.4], ["across", Vector3(0, 0, 30), 0.4], ["five seconds later", Vector3(30, 0, 0), 5.0], ["straight up", Vector3(0, 30, 0), 0.4]]:
			main.bump(body.call(HEAVY), Vector3(20, 0, 0), null, 30.0)
			got = [says.call(how[1], how[2])]
			check(got[0] < 10.05, "...%s: no more than 10 (%.1f)" % [how[0], got[0]])
		# (twice, one right after the other: what they hit in between they may tell of late, but the second one is worth no more for it)
		main.bump(body.call(HEAVY), Vector3(20, 0, 0), null, 30.0)
		net.clock += 0.1
		main.bump(net.remotes[who["eid"]], Vector3(20, 0, 0), null, 30.0)
		got = [says.call(Vector3(30, 0, 0), 0.0), says.call(Vector3(0.5, 0, 0), 0.301), says.call(Vector3(30, 0, 0), 0.301)]
		check(near.call(got[0], minf(full * 2.0, 30.0)) and got[2] < 11.0, "...shoved twice in a row: %.1f, and that once too (a light one, then %.1f)" % [got[0], got[2]])
		main.bump(body.call(HEAVY), Vector3(20, 0, 0), null, 30.0)
		net.clock += 0.1
		main.bump(net.remotes[who["eid"]], Vector3(20, 0, 0), null, 30.0)
		got = [says.call(Vector3(full, 0, 0), 0.0), says.call(Vector3(30, 0, 0), 0.301), says.call(Vector3(30, 0, 0), 0.301)]
		check(near.call(got[0], full) and got[1] > full and got[1] < full * 1.36 and got[2] < 10.05, "...or one hit before the second and one after: %.1f, %.1f, then %.1f" % got)
		# (it goes over as well, and falls against the next one: that is a shove of its own, and there is one of it, Jan 2 2027)
		main.bump(body.call(HEAVY), Vector3(20, 0, 0), null, 30.0)
		var falls: float = net._still_tops(who) * PropLib.mass(HEAVY) * main.Knock.CHAIN_SHARE
		got = [says.call(Vector3(full, 0, 0)), says.call(Vector3(falls, 0, 0)), says.call(Vector3(30, 0, 0)), says.call(Vector3(falls, 0, 0))]
		check(near.call(got[0], full) and falls > 0.0 and near.call(got[1], minf(falls, 30.0)) and maxf(got[2], got[3]) < 10.05, "...it slides into one and falls against the next: %.1f and %.1f, each once, then %.1f and %.1f" % got)
		main.bump(body.call(HEAVY), Vector3(20, 0, 0), null, 30.0)
		got = [says.call(Vector3(18, 24, 0))]
		check(got[0] < full + 0.05 and main.props[0].get_node("Knock").vel.y < 0.05, "...slanting upward: no harder, and nothing of it up (%.1f)" % got[0])
		main.bump(body.call(HEAVY), Vector3(20, 0, 0), null, 30.0)
		who["form"] = other
		got = [says.call(Vector3(30, 0, 0))]
		check(near.call(got[0], 10.0), "...as something else by then: 10 (%.1f)" % got[0])
	# They and their decoy, each off the other for ten seconds, as hard as they like: that works neither of them up.
	for rule: float in [1.0, 2.0]:
		net.clock += 60.0
		main.GameRules.current = main.GameRules.clean({"knock": rule})
		for who: Dictionary in [rec, m]:
			who["form"] = HEAVY
			who.erase("sent")
			who["pushed_until"] = 0.0
			var r: Node3D = net._get_or_make_remote(who["eid"])
			r.apply_state(Vector3(5, 0, 9), 0.0, HEAVY, "demon")
			r.global_position = Vector3(5, 0, 9)
		var most := 0.0
		for i in 30:
			net.clock += 0.35
			net.c_bump(-1, net.OWN_DECOY, Vector3(30, 0, 0))
			net.c_bump(-1, rec["eid"], Vector3(30, 0, 0), true)
			for who: Dictionary in [rec, m]:
				most = maxf(most, net._still_going(who))
		check(most > 0.0 and most <= 10.0 * rule / PropLib.shove_mass(HEAVY) + 0.01, "they and their decoy shove each other on and on (the rule for shoves x %.0f): never faster than one such shove has them going (%.1f m/s)" % [rule, most])
	main.GameRules.current = main.GameRules.clean({})
	rec["form"] = ""
	net._remove_remote(rec["eid"])


# Who is invisible: the angels' games drop them, and their own side's are told as well, so that a door goes through them there too (Dec 26).
func _unseen() -> void:
	table(4, {3: "demon", 4: "demon"})
	net.set_vanished(3, 8.0)
	var told := range(2, 6).map(func(id: int) -> Array: return sent(id, "s_vanish").map(func(s: Array) -> bool: return (s[2] as Array).size() > 2 and s[2][2]))
	check(told == [[false], [], [true], [false]], "a demon goes invisible: the angels' games drop them, a fellow demon's only hears of it, their own is told nothing %s" % [told])


func _strikes() -> void:
	table(3)
	net._thrown_out.clear()
	net._out_of_room.clear()
	var keys: Array = net.peers[2]["keys"]
	for i in 8:
		net.clock += 10.0
		net._note_cheat(2, "a bad line")
	check(not net.peers[2].has("kicked"), "refused eight times in 80 s, as a bad line might be: nothing happens")
	for i in 400:
		net.clock += 0.01
		net._note_cheat(3, "a burst")
	check(not net.peers[3].has("kicked"), "400 in four seconds count as four: not thrown out for one bad moment")
	for i in 40:
		net.clock += 1.01
		if not net.peers[2].has("kicked"):
			net._note_cheat(2, "still at it")
	check(net.peers[2].has("kicked"), "...somebody who keeps at it for half a minute is")
	check(not keys.any(func(k): return net._out_of_room.has(k)), "...the first time they may come back")
	net.peers[2] = net._new_record("P2")
	net.peers[2]["keys"] = keys
	net._throw_out(2, "cheating")
	check(keys.all(func(k): return net._out_of_room.has(k)), "...the second time they may not")
	net.auto_kick = false
	for i in 60:
		net.clock += 1.01
		net._note_cheat(4, "at it")
	check(not net.peers[4].has("kicked") and net.peers[4].get("strike_said", false), "switched off: the host is told, and decides")
	net.auto_kick = true
	for i in 60:
		net.clock += 1.01
		net._note_cheat(1, "the host")
	check(not net.peers[1].has("kicked"), "never the host")


func hello(id: int, who: String, player_name := "Dee", extra := {}) -> bool:
	net.peers.erase(id)
	net._at_door.erase(id)
	net._told_to_go.erase(id)
	wire.sender = id
	wire.sent.clear()
	var o := {"who": who}
	o.merge(extra)
	net.c_hello(player_name, main.game_build, [], [], o)
	return net.peers.has(id)


# Their game has the map: into the round that is under way, if there is one (net_game.gd _welcome). Were they out of it till then?
func has_map(id: int) -> bool:
	var out: bool = net.peers[id].get("loading", false) and not net.peers[id]["in_round"]
	wire.sender = id
	net.c_map_ready()
	return out


func _junk_ok(junk) -> bool:
	return net._keys_of(16, {"who": junk}).is_empty()


func _doorstep() -> void:
	table(1)
	net.phase = "lobby"
	net._thrown_out.clear()
	net._out_of_room.clear()
	var dee := "d".repeat(32)
	check(hello(9, dee), "somebody new comes in")
	net.kick_by_name("Dee", "Out.")
	net.peers.erase(9)
	check(hello(10, dee), "...kicked, they may come back")
	net.ban_by_name("Dee", "being a\njerk")
	check(net.peers[10].has("kicked"), "...banned, they go")
	net.peers.erase(9)
	check(not hello(11, dee) and sent(11, "s_kicked").size() == 1, "...and aren't let back in, and are told")
	check(not hello(12, dee, "Somebody Else"), "...not under another name either")
	check(hello(13, "e".repeat(32), "Eve"), "...somebody else is")
	var on_disk := FileAccess.get_file_as_string(Moderation.BANS_PATH)
	check("Dee" in on_disk and not dee in on_disk, "the list is on disk, and says nothing they could be passed off by")
	Moderation._bans_from = ""
	check(not hello(14, dee), "...and still holds when the game is started again")
	check(Moderation.unban_name("dee") and hello(15, dee), "...let back in, they come in")
	for junk in [null, 5, "", "x".repeat(32), [dee], "d".repeat(4000)]:
		check(hello(16, "", "Junk", {}) and _junk_ok(junk), "a made-up number (%s) is no number, and does no harm" % str(junk).substr(0, 12))
		net.peers.erase(16)
	net.set_locked(true)
	check(not hello(17, "f".repeat(32), "Fay") and "locked" in str(sent(17, "s_kicked")), "the room is locked: nobody new")
	net.peers[13]["heard_at"] = net.clock - 30.0
	check(hello(18, "e".repeat(32), "Eve", {"back": [net.peers[13]["secret"]]}), "...but somebody whose game crashed has their place back")
	net.peers[18]["heard_at"] = net.clock
	check(not hello(19, "9".repeat(32), "Gus", {"back": [net.peers[18]["secret"]]}) and net._at_door.has(19), "...somebody new shows the secret of a player who is there: they wait at the door")
	net.clock += 6.0
	net.peers[18]["heard_at"] = net.clock
	net._tick_door()
	check(not net.peers.has(19) and not net._at_door.has(19) and "locked" in str(sent(19, "s_kicked")) and net.peers.has(18), "...and it stays shut: %s" % [sent(19, "s_kicked")])
	net.set_locked(false)
	check(not hello(19, "9".repeat(32), "Gus", {"back": [net.peers[18]["secret"]]}), "...unlocked, the same")
	net.clock += 6.0
	net.peers[18]["heard_at"] = net.clock
	net._tick_door()
	check(net.peers.has(19) and net.peers[19]["name"] == "Gus", "...comes in as somebody new")
	net.peers.erase(19)
	net._at_the_gate(20)
	net._at_the_gate(21)
	net.clock += 1.0
	hello(21, "a".repeat(32), "Abe")
	net._ticked_at = net.clock
	wire.sent.clear()
	net.clock += 44.5
	net._ticked_at = net.clock
	net._tick_gate()
	check(sent(20, "s_kicked").size() == 1 and sent(21, "s_kicked").is_empty(), "a connection that never says who it is loses its place; one that did doesn't")
	for ip: Array in [["127.0.0.1", false], ["192.168.1.4", false], ["10.1.2.3", false], ["172.20.0.1", false], ["172.40.0.1", true], ["::1", false], ["fe80::1", false], ["203.0.113.9", true]]:
		check(Moderation.public_ip(ip[0]) == ip[1], "%s %s say who somebody is" % [ip[0], "may" if ip[1] else "doesn't"])


# A room over Steam: every player there has an account, and Steam has a name for it, sooner or later.
class SteamRoom extends "res://scripts/room_peer.gd":
	var names := {}
	func account_of(id: int) -> int: return 7000 + id
	func name_of(id: int) -> String: return names.get(id, "")


# Over Steam everybody goes by their Steam name.
func _steam_names() -> void:
	table(1)
	net.phase = "lobby"
	net._gone.clear()
	var room := SteamRoom.new()
	room._status = MultiplayerPeer.CONNECTION_CONNECTED
	wire.line = room
	var door := func(seconds: float) -> void:
		net.clock += seconds
		net._tick_door()
	room.names = {60: "Ada Lovelace, Countess", 61: "Ada Lovelace, Countess", 63: "\u0416\u0416\u0416"}
	check(hello(60, "", "Somebody Else") and net.peers[60]["name"] == "Ada Lovelace, Co", "over Steam somebody is called what Steam calls them, whatever their game says (%s)" % net.peers[60]["name"])
	check(hello(61, "", "Bob") and net.peers[61]["name"] == "Ada Lovelace, Co2", "...a second one with that name gets a number")
	check(not hello(62, "", "Bob"), "Steam doesn't know yet: they wait at the door")
	door.call(1.0)
	room.names[62] = "Late"
	door.call(0.1)
	check(net.peers.has(62) and net.peers[62]["name"] == "Late", "...and come in when it does")
	check(hello(63, "", "Bob") and net.peers[63]["name"] == "Player", "a name with no letter this game can show: Player")
	check(not hello(64, "", "Bob"), "Steam never says:")
	door.call(net.NAME_WAIT + 0.1)
	check(net.peers.has(64) and net.peers[64]["name"] == "Player2", "...after %.0f s they come in all the same, and not by the name their game says" % net.NAME_WAIT)
	net.locked = true
	check(not hello(65, "", "Bob") and "locked" in str(sent(65, "s_kicked")), "a locked room says so at once")
	net.locked = false
	wire.line = null
	check(hello(66, "a".repeat(32), "Bob") and net.peers[66]["name"] == "Bob", "without Steam a name is what was typed")


# A line that ends in the middle of a round: the place stands, the body can be caught, and it is theirs again twice.
func _cut_lines() -> void:
	wire.line = OfflineMultiplayerPeer.new()
	var whose := func(id: int) -> String: return "%032x" % id
	var set_up := func(guests: int, roles: Dictionary) -> void:
		table(guests, roles)
		for id in net.peers:
			net.peers[id]["secret"] = "secret of %d" % id
			net.peers[id]["outfits"] = {"angel": {}, "demon": {}}
		wire.sent.clear()
	var later := func(seconds: float) -> void:
		net.clock += seconds
		net._ticked_at = net.clock
		for id in net.peers:
			if not net.peers[id].has("away"):
				net.peers[id]["heard_at"] = net.clock
		net._tick_silent()
	var told := func(method: String) -> int: return wire.sent.filter(func(m): return m[1] == method).size()
	var back := func(id: int, was: int) -> bool: return hello(id, whose.call(was % 100), "P%d" % (was % 100), {"back": [net.peers[was]["secret"]]})

	set_up.call(4, {2: "demon", 3: "demon"})
	net.peers[2]["heard_at"] = net.clock
	check(net._line_ended(2) and net._silent(2) and net._demons_left() == 2, "a demon's line ends: they are still in the round, and known to be gone")
	later.call(10.0)
	check(net.peers.has(2) and told.call("s_remove") == 0 and told.call("s_count") == 0, "...10 s on their body stands there, and no game has been told anything of it")
	var hp: float = net.peers[2]["hp"]
	net.damage_player(2, 1, 4)
	check(not net.peers.has(2) or net.peers[2]["hp"] < hp or net.peers[2]["role"] == "angel", "...and it can be hit")
	later.call(5.5)
	check(not net.peers.has(2) and told.call("s_remove") == 3 and net._gone.has("secret of 2"), "...after 15 s it goes, and the place is kept")
	set_up.call(3, {2: "demon"})
	net.peers[2]["loading"] = true
	net.peers[2]["heard_at"] = net.clock
	net._line_ended(2)
	later.call(14.5)
	check(net.peers.has(2), "the same for somebody who has just come back, and is still building the map")
	later.call(1.0)
	check(not net.peers.has(2), "...no longer than the others")
	net.phase = "lobby"
	check(not net._line_ended(3), "in the lobby they go at once")

	set_up.call(2, {2: "demon"})
	net.peers[2]["heard_at"] = net.clock
	net._line_ended(2)
	later.call(8.0)
	check(net.phase == "hunting", "the last demon's line ends: the round goes on")
	net._nobody_won = false
	for i in 20:
		net.damage_player(2, 20, 3)
	check(net.phase == "ended" and not net._nobody_won, "...caught where they stood, it is the angels' win")

	set_up.call(4, {2: "demon", 3: "demon"})
	var rec: Dictionary = net.peers[2]
	rec["stamina"] = 10.0
	rec["stamina_time"] = net.clock
	rec["fly_sprint"] = 30.0
	net._line_ended(2)
	check(back.call(102, 2) and net.peers[102] == rec and not net.peers.has(2) and told.call("s_remove") == 0, "back at once: the same body, and nobody else hears of it")
	var start: Array = sent(102, "s_round_start")
	check(start.size() == 1 and start[0][2][8]["stamina"] < 11.0 and start[0][2][8]["sprint"] == 30.0 and rec["stamina"] < 11.0, "...with the stamina they had, on both sides (%s)" % [start.map(func(m): return m[2][8].get("stamina"))])
	net._line_ended(102)
	check(back.call(202, 102) and net.peers[202] == rec and not rec.has("away"), "...a second time too")
	net._line_ended(202)
	check(back.call(302, 202) and net.peers.has(202) and net.peers[302] != rec, "the third time in one round they are somebody new, and the body stands on without them")
	check(net.peers[302].has("waits") and not net.peers[302]["in_round"] and sent(302, "s_lobby")[-1][2][1] == "wait", "...who hid with the demons, and waits for the next round")
	wire.sender = 302
	net.peers[302]["loading"] = true
	net.c_map_ready()
	check(not net.peers[302]["in_round"], "...with the map built, too")
	net._back_to_lobby()
	check(not net.peers[302].has("waits") and sent(302, "s_lobby")[-1][2][1] == "lobby", "...which begins with everybody")

	set_up.call(4, {2: "demon"})
	net.peers[3]["backs"] = net.BACKS
	net._line_ended(3)
	net.locked = true
	check(back.call(103, 3) and has_map(103) and net.peers[103]["in_round"] and net.peers[103]["role"] == "angel" and net.peers.has(3), "an angel the third time: a new angel, in a locked room as well")
	net.locked = false

	set_up.call(5, {2: "demon", 3: "demon", 5: "demon"})
	net._on_peer_disconnected(2)
	check(hello(40, whose.call(2)) and net.peers[40].has("waits"), "a demon who left and joins again without their place waits for the next round")
	check(hello(41, whose.call(41)) and has_map(41) and net.peers[41]["in_round"] and net.peers[41]["role"] == "angel", "...somebody else hunts as soon as the map is there")
	check(has_map(40) and not net.peers[40]["in_round"], "...which doesn't bring the other one in")
	net._catch(3)
	net._on_peer_disconnected(3)
	check(hello(42, whose.call(3)) and has_map(42) and net.peers[42]["in_round"], "...and so does one who had been caught")
	check(hello(43, whose.call(4)) and has_map(43) and net.peers[43]["in_round"], "...and an angel's second game")

	set_up.call(4, {2: "demon", 3: "demon"})
	net.kick(4, "Out.")
	check(net.peers[4].has("kicked"), "somebody is kicked")
	await process_frame
	check(not net.peers.has(4) and told.call("s_remove") == 3, "...and gone for the others at once, however long their line takes")
	wire.sender = 4
	net._out_of_room.clear()
	net.c_hello("P4", main.game_build, [], [], {"who": "f".repeat(32)})
	check(not net.peers.has(4), "...what they say on it after that is too late")
	net.phase = "lobby"
	wire.line = null


# What a host's game says on our own menu.
class Menu extends Node:
	var said := ""
	func online_disconnected(why: String) -> void:
		said = why
	func announce(text: String) -> void:
		said = text


func _sent_away() -> void:
	# Every reason our own game gives is known as such.
	var reasons := {}
	var find := RegEx.create_from_string("(?:_put_out|kick|ban|s_kicked\\.rpc_id)\\((?:id|old|who), (?:\"Kicked twice\", )?\"((?:[^\"\\\\]|\\\\.)+)\"|told := \"([^\"]+)\"|\telse \"(The others[^\"]+)\"")
	for file in ["net_game", "kick_vote"]:
		var src := FileAccess.get_file_as_string("res://scripts/%s.gd" % file)
		for m in find.search_all(src):
			reasons[m.get_string(1) + m.get_string(2) + m.get_string(3)] = true
	reasons[NetGame.LET_GO] = true
	reasons[NetGame.THE_LOCK] = true
	var off := []
	for r: String in reasons:
		var text := r
		if r.begins_with("Version mismatch"):
			for how in ["Let Steam update the game, at both ends.", "Download that version to join."]:
				check(NetGame.why_sent_away(r % ["0.21.1", how]) == r % ["0.21.1", how] and NetGame.why_sent_away(r % ["dev", how]) == r % ["dev", how], "\"%s\" is our own" % (r % ["0.21.1", how]))
			continue
		if "%d second%s" in r:
			text = r % [1, ""]
			if NetGame.why_sent_away(r % [600, "s"]) != r % [600, "s"]:
				off.append(r)
		elif "%d" in r:
			text = r % 30
		if NetGame.why_sent_away(text) != text:
			off.append(text)
	check(reasons.size() >= 15 and off.is_empty(), "the menu knows our own game's %d reasons for sending somebody away %s" % [reasons.size(), off])
	# ...and what isn't one of them is the host's own words, on one line and not too long.
	var there := NetGame.new()
	there.main = Menu.new()
	there.s_kicked("Your version is outdated, get it at example.com")
	check(there.main.said == "The host says: Your version is outdated, get it at example.com", "anything else: \"%s\"" % there.main.said)
	there.s_kicked("Version mismatch: the host is running version example.com. Download that version to join.")
	check(there.main.said.begins_with("The host says: "), "...nearly ours isn't ours")
	there.s_kicked("a\n\n\nb\u202Ec " + "x".repeat(100000))
	check(there.main.said.length() < 230 and not "\n" in there.main.said and not "\u202E" in there.main.said, "...one line of %d letters" % there.main.said.length())
	there.s_kicked("\u200B\n")
	check(there.main.said == "The host removed you from the game.", "...or nothing at all: \"%s\"" % there.main.said)
	there.s_kicked(NetGame.LET_GO)
	check(there.main.said == NetGame.LET_GO, "a game that stood still is told so, in our own words")
	there.s_announce("P1 was\nkicked\u202E." + "y".repeat(5000))
	check(there.main.said.begins_with("P1 was kicked.") and there.main.said.length() == 80, "news from the host: one line, 80 letters at most")
	there.main.free()
	there.free()


func _chat() -> void:
	table(2)
	wire.sender = 2
	var talk := func(text: String) -> String:
		net.clock += 20.0
		wire.sent.clear()
		net.c_chat(text, false)
		var out := sent(3, "s_chat")
		return out[0][2][2] if not out.is_empty() else ""
	check(talk.call("hello there") == "hello there", "chat goes out as it is typed")
	check(talk.call("Zoë: ça va? 你好 🙂") == "Zoë: ça va? 你好 🙂", "...in any language, faces too")
	check(talk.call("hi\n(All) P1: I cheat") == "hi (All) P1: I cheat", "...on one line: nobody can put words in another's mouth")
	check(talk.call("a\u202Eb\u200Bc\u2066d") == "abcd", "...with nothing invisible in it")
	check((talk.call("Z" + "\u0301".repeat(60) + "x") as String).length() == 4, "...and no towers of accents")
	check(talk.call("\u200B\u200B") == "", "...nothing at all isn't said")
	net.clock += 60.0
	wire.sent.clear()
	for i in 60:
		net.clock += 0.7
		net.c_chat("spam %d" % i, false)
	var n := sent(3, "s_chat").size()
	check(n <= 28 and n >= 20, "somebody typing as fast as it goes for 42 s: %d of 60 lines go out" % n)
	net.silence_by_name("P2", true)
	check(talk.call("still here") == "" and sent(2, "s_announce").size() == 1, "silenced by the host: nobody hears them, and they know")
	net.silence_by_name("P2", false)
	check(talk.call("thanks") == "thanks", "...and again when it's over")
	var lines: int = main._chat_lines.size()
	main.set_muted("P2", true)
	main.show_chat("P2", "", "blah", false)
	check(main._chat_lines.size() == lines, "muted: not on our screen")
	main.set_muted("P2", false)


func _reports() -> void:
	table(2)
	net._note_cheat(2, "going through a wall")
	main.show_chat("P2", "", "something nasty", false)
	wire.sender = 3
	for i in 10:
		net.tell_report("P2", "walks through\nwalls")
	var files := DirAccess.get_files_at(Moderation.REPORTS_DIR)
	var said := ""
	for f in files:
		var text := FileAccess.get_file_as_string(Moderation.REPORTS_DIR.path_join(f))
		if "Reported by: P3" in text:
			said = text
	check("walks through walls" in said and "going through a wall" in said and "something nasty" in said, "a report on the host's computer says who, why, what was refused and what was said")
	var of_p3 := 0
	for f in files:
		if "Reported by: P3" in FileAccess.get_file_as_string(Moderation.REPORTS_DIR.path_join(f)):
			of_p3 += 1
	check(of_p3 == 3, "ten reports at once: %d are kept" % of_p3)


# The chat commands, and the Players window.
func _words() -> void:
	table(3)
	main.net = net
	net.peers[2]["name"] = "Mean Guy"
	net.peers[3]["name"] = "Mean"
	main.online_scoreboard(net._scoreboard_for(1))
	check(main._chat_command("/silence mean guy") and net.peers[2].get("silenced", false) and not net.peers[3].get("silenced", false), "/silence takes a name with a space in it, whatever its capitals")
	check(main._chat_command("/ban Mean Guy he is mean") and net.peers[2].has("kicked") and Moderation.bans()[-1]["why"] == "he is mean", "/ban with a reason")
	check(main._chat_command("/lock") and net.locked and main._chat_command("/unlock") and not net.locked, "/lock and /unlock")
	check(not main._chat_command("/shrug"), "anything else is just chat")
	main.menus.open("main")
	main.players_panel.open()
	var buttons: Array = main.players_panel._rows.find_children("*", "Button", true, false).map(func(b): return b.text)
	check(main.menus.at("players") and main.menus.visible and "Ban" in buttons and "Kick" in buttons and "Mute" in buttons and "Report" in buttons, "the Players page has everything for the host")
	net.is_host = false
	main.menus.redraw()
	buttons = main.players_panel._rows.find_children("*", "Button", true, false).map(func(b): return b.text)
	check(not "Ban" in buttons and not "Kick" in buttons and "Mute" in buttons, "...and for a guest only what a guest may do")
	check(main._chat_command("/ban Mean") and not net.peers[3].has("kicked"), "...who can't /ban anybody")
	main.menus.back()
	check(not main.menus.at("players"), "one step back closes it")
	net.is_host = true
	# opened from Esc, and the round ends meanwhile
	main._hide_menus()
	main.mode = "online"
	main.state = main.State.HUNTING
	main.menus.open("esc")
	main.players_panel.open()
	main.menus.esc()
	check(main.menus.at("esc") and main.menus.shows("esc"), "Esc goes back to the paused menu")
	main.players_panel.open()
	main.online_back_to_lobby()
	check(main.menus.shows("lobby") and main.menus.at("lobby"), "the round ends behind it: the lobby is there, not an empty screen")
	# what Esc, the lobby and the players have to show fits on a small screen
	root.size = Vector2i(1280, 720)
	main._room_code = "KX4PZ"
	for what in ["lobby", "players", "esc"]:
		if what == "esc":
			main.state = main.State.HUNTING
			main.menus.open("esc")
			check(main.menus.button("End the round, back to the lobby") != null, "(the paused menu with every button a host can have)")
		elif what != "lobby":
			main.menus.go(what)
		for i in 4:
			await process_frame
		var out: String = main.menus.overflow()
		check(out == "", "at 1280x720 all of \"%s\" is on the screen (%s)" % [what, out])
	main._room_code = ""
	main._hide_menus()
	main.state = main.State.LOBBY
	main.mode = "menu"
	main.net = null
