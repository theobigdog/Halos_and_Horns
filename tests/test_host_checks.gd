# What the host makes of the reports other players' games send it: honest ones pass however the network delivers them,
# and made-up ones get nobody anywhere (Dec 22). One computer, no network: the reports are handed to net_game.c_state as
# they would arrive, by a clock of this test's own (so an hour of them takes a second).
#   godot --headless --fixed-fps 60 -s res://tests/test_host_checks.gd
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const Skills = preload("res://scripts/skills.gd")
const MapData = preload("res://scripts/map_data.gd")

const RATE := 30.0        # reports a second

var main: Node
var net: Node
var failures := 0
var passes := 0


class Host extends NetGame:
	var clock := 1000.0
	func now() -> float:
		return clock


# In place of the network: who a report is from, and what the host sends to whom.
class Wire extends MultiplayerAPIExtension:
	var sender := 0
	var sent := []       # [to, method, arguments]
	func _rpc(peer: int, _object: Object, method: StringName, args: Array) -> Error:
		sent.append([peer, str(method), args])
		return OK
	func _get_remote_sender_id() -> int:
		return sender
	func _get_unique_id() -> int:
		return 1


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


func _initialize() -> void:
	seed(20261222)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


# A round begins for them (or a minion of theirs comes): a new body.
func body(rec: Dictionary) -> void:
	if net.has_method("_new_body"):
		net._new_body(rec)
	else:
		rec["eid"] = net._new_eid()


# Someone new in the round, standing at `at` for a second already. (A report handed over like this has no sender: 0.)
func someone(role: String, at: Vector3, form := "", skills := []) -> Dictionary:
	net.clock += 100.0
	var rec: Dictionary = net._new_record("Test")
	rec["role"] = role
	body(rec)
	rec["in_round"] = true
	if not skills.is_empty():
		rec["loadout"][role] = skills
	net._reset_round_mirrors(rec)
	net._place(rec, at)
	rec["form"] = form
	net.peers = {0: rec}
	net.cheat_log.clear()
	net.clock += 5.0
	for i in 30:
		net.clock += 1.0 / RATE
		net.c_state(at, 0.0, form, false)
	return rec


# Hands over reports of `way` (seconds -> where they are) for `secs`, sent RATE times a second. `arrive`: when one sent
# at a time gets here, or -1 if it's lost.
func hand_over(way: Callable, secs: float, arrive: Callable, form := "", flying := false) -> void:
	var from: float = net.clock
	for i in int(secs * RATE):
		var sent := (i + 1) / RATE
		var here: float = arrive.call(sent)
		if here < 0.0:
			continue
		net.clock = maxf(net.clock, from + here)
		net.c_state(way.call(sent), 0.0, form, flying)
	net.clock = maxf(net.clock, from + secs)


static func at_once(sent: float) -> float:
	return sent


# Held up, and let through in bunches of three.
static func bunches(sent: float) -> float:
	return ceilf(sent * 10.0 - 0.001) / 10.0


# Every half second one that comes 0.3 s late, with the next behind it, and those between them lost.
static func gaps(sent: float) -> float:
	var k := fmod(sent, 0.5)
	if k > 0.1 and k < 0.13:
		return sent + 0.3
	return -1.0 if k >= 0.13 and k < 0.42 else sent + (0.01 if k < 0.45 else 0.0)


# The line stands still for two seconds now and then, and all of it comes at once.
static func freezes(sent: float) -> float:
	return sent if fmod(sent, 7.0) < 5.0 else (floorf(sent / 7.0) + 1.0) * 7.0


func _run() -> void:
	for i in 5:
		await physics_frame
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": []}))
	for i in 5:
		await physics_frame
	net = Host.new()
	net.main = main
	net.is_host = true
	net.phase = "hunting"
	net.set_process(false)
	net.set_physics_process(false)
	root.add_child(net)
	_speed()
	_flight()
	_edge()
	await _bodies()
	await _seen()
	net.queue_free()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


func _speed() -> void:
	# round and round, so that it fits on the map: as fast as anybody runs
	var fastest: float = PropLib.type_names().map(func(t): return PropLib.speed(t)).max() * 1.6
	var circle := func(speed: float, r := 40.0) -> Callable:
		return func(t: float) -> Vector3: return Vector3(cos(t * speed / r), 0.0, sin(t * speed / r)) * r
	for how: Array in [["at once", at_once], ["in bunches of three", bunches], ["with some late and some lost", gaps], ["with the line standing still for two seconds now and then", freezes]]:
		var rec := someone("demon", Vector3(40, 0, 0), "apple")
		hand_over(circle.call(fastest), 120.0, how[1], "apple")
		check(net.cheat_log.is_empty(), "two minutes' running as fast as anyone can (%.1f m/s), reports coming %s: none refused (%d)" % [fastest, how[0], net.cheat_log.size()])
	# a flood of reports, each a little on from the last
	for flood: Array in [[30.0, 1.9, "30 reports a second, 1.9 m on each"], [300.0, 1.5, "300 a second, 1.5 m on each"]]:
		var rec := someone("demon", Vector3(-55, 0, -55), "apple")
		var from: float = net.clock
		var went := 0.0
		var at: Vector3 = rec["valid_pos"]
		var way := 1.0
		while net.clock < from + 5.0:
			net.clock += 1.0 / float(flood[0])
			var to := at + Vector3(float(flood[1]) * way, 0, 0)
			if absf(to.x) > 55.0:
				way = -way
				continue
			net.c_state(to, 0.0, "apple", false)
			if (rec["valid_pos"] as Vector3).is_equal_approx(to):
				went += at.distance_to(to)
				at = to
		check(went / 5.0 < 14.0 + 15.5 / 5.0 + 0.5, "%s: they get %.0f m in 5 s, no more than anybody could run (%.1f m/s)" % [flood[2], went, went / 5.0])
	# the same for a minion
	var owner := someone("demon", Vector3(-55, 0, -55), "apple")
	net.minions[0] = {"eid": net._new_eid(), "pos": Vector3(-55, 0, -55), "yaw": 0.0, "form": "crate", "hp": 100.0, "until": INF, "last_time": net.clock}
	for i in 150:
		net.clock += 1.0 / RATE
		net.c_minion_state((net.minions[0]["pos"] as Vector3) + Vector3(1.15, 0, 0) if net.minions[0]["pos"].x < 55.0 else net.minions[0]["pos"], 0.0)
	var ran: float = net.minions[0]["pos"].x + 55.0
	check(ran / 5.0 < PropLib.speed("crate") * 1.6 * 1.2 + 0.5 and ran > 5.0, "...nor a minion (%.0f m in 5 s)" % ran)
	net.minions.clear()
	# shoved: an apple hit at a sprint leaves at 33 m/s and rolls off
	if net.has_method("_let_push"):
		for told in [true, false]:
			someone("demon", Vector3(-55, 0, 0), "apple")
			if told:
				net._let_push(net.peers[0], 60.0, 8.0)
			hand_over(func(t: float) -> Vector3: return Vector3(-55.0 + 33.0 * t - 0.8 * t * t, 0, 0), 3.0, bunches, "apple")
			check(net.cheat_log.is_empty() == told, "an apple rolling off at 33 m/s: %s (%d refused)" % ["fine for one that has just been shoved" if told else "not without a shove", net.cheat_log.size()])


func _flight() -> void:
	# up, round and round, and down again with a second's worth of Hatred to spare
	var secs: float = 100.0 / (NetGame.HATRED_FLY_DRAIN - NetGame.HATRED_REGEN) - 0.2
	var up := func(t: float) -> Vector3: return Vector3(cos(t) * 5.0, minf(t * 8.0, 15.0), sin(t) * 5.0)
	for how: Array in [["at once", at_once], ["in bunches of three", bunches], ["with some late and some lost", gaps]]:
		someone("demon", Vector3(5, 0, 0), "", ["possess", "fly"])
		hand_over(up, secs, how[1], "", true)
		check(net.cheat_log.is_empty(), "a flight of %.1f s, on all the Hatred there is, reports coming %s: nobody pulled down %s" % [secs, how[0], net.cheat_log])
	someone("demon", Vector3(5, 0, 0), "", ["possess", "fly"])
	hand_over(up, secs + 2.0, at_once, "", true)
	check(not net.cheat_log.is_empty(), "...but nobody flies two seconds longer than that")
	someone("demon", Vector3(5, 0, 0), "", ["possess", "fly"])
	var before: float = net.peers[0]["hatred"]
	hand_over(up, 2.0, bunches, "", true)
	check(absf(before - net.peers[0]["hatred"] - 2.0 * (NetGame.HATRED_FLY_DRAIN - NetGame.HATRED_REGEN)) < 2.5, "two seconds of it, in bunches, count as two seconds (%.0f Hatred)" % (before - net.peers[0]["hatred"]))
	# jumps, and what isn't one
	var kept: Dictionary = GameRules.current
	for rule: Array in [["the standard rules", {}], ["gravity at x0.4", {"gravity": 0.4}], ["gravity at x0.4 and every jump as high as the rules go", {"gravity": 0.4, "angel_jump": 2.0, "leap_jump": 1.6}]]:
		GameRules.current = kept.duplicate()
		for k in rule[1]:
			GameRules.current[k] = rule[1][k]
		var g: float = main.player.gravity * main.player.tuning["gravity_scale"] * GameRules.f("gravity")
		var v := Skills.LEAPER_JUMP * sqrt(GameRules.f("leap_jump") * GameRules.f("angel_jump"))
		var top := v * v / (2.0 * g)
		var leap := func(t: float) -> Vector3:
			var down := maxf(t - v / g, 0.0)
			return Vector3(0, maxf(v * t - 0.5 * g * t * t if down == 0.0 else top - 0.75 * g * down * down, 0.0), 0)
		var long := v / g + sqrt(top / (0.75 * g))
		someone("angel", Vector3.ZERO, "", ["dash", "leap"])
		main.CEILING = maxf(40.0, top + 5.0)
		hand_over(leap, long + 0.5, at_once)
		check(net.cheat_log.is_empty(), "by %s: a Leap of Faith, %.1f m up and %.1f s long, is no floating %s" % [rule[0], top, long, net.cheat_log])
		someone("angel", Vector3.ZERO, "", ["dash", "leap"])
		hand_over(func(t: float) -> Vector3: return Vector3(0, minf(t * 9.0, 8.0), 0), long + 4.2, at_once)
		check(not net.cheat_log.is_empty(), "...hanging in the air for %.1f s is" % (long + 4.2))
	GameRules.current = kept
	main.CEILING = 40.0
	# a stomp hits harder the further down it comes: not from a height nobody could have jumped to
	var rise := func(high: float) -> float:
		var rec := someone("angel", Vector3.ZERO, "", ["dash", "leap"])
		rec["leap_at"] = net.clock
		hand_over(func(t: float) -> Vector3: return Vector3(0, high * minf(t / 0.8, 1.0), 0), 1.0, at_once)
		return net.leap_drop(0, Vector3.ZERO)
	var honest: float = Skills.LEAPER_JUMP * Skills.LEAPER_JUMP / (2.0 * main.player.gravity * main.player.tuning["gravity_scale"])
	check(rise.call(honest) >= honest, "a stomp from the top of a leap (%.1f m) counts in full (%.1f)" % [honest, rise.call(honest)])
	check(rise.call(30.0) < honest + 5.0, "...one that says it leapt 30 m counts for no more than %.1f" % rise.call(30.0))


func _edge() -> void:
	var line: float = main.MAP_HALF
	var thin := ""
	for t: String in PropLib.type_names():
		if thin == "" or PropLib.dims(t).x < PropLib.dims(thin).x:
			thin = t
	for t: String in [thin, "crate"]:
		var half: float = PropLib.dims(t).x * 0.5
		var at := Vector3(line + main.EDGE.FACE - half - 0.001, 0, 0)   # (its side on the wall's face)
		someone("demon", at - Vector3(1, 0, 0), t)
		hand_over(func(_t: float) -> Vector3: return at, 2.0, at_once, t)
		check(net.cheat_log.is_empty(), "a %s (%.2f m across) right up against the map's wall isn't out of bounds %s" % [t, half * 2.0, net.cheat_log.slice(0, 1)])
	someone("demon", Vector3(line - 1.0, 0, 0), "crate")
	hand_over(func(_t: float) -> Vector3: return Vector3(line + 0.45, 0, 0), 1.0, at_once, "crate")
	check(not net.cheat_log.is_empty(), "...a crate that says it stands where only something that thin could, is")
	someone("angel", Vector3(line - 1.0, 0, 0))
	hand_over(func(_t: float) -> Vector3: return Vector3(line + 0.45, 0, 0), 1.0, at_once, thin)
	check(not net.cheat_log.is_empty(), "...and an angel who says he's a %s is" % thin)


# ---- What everybody else is told about a body: nothing that says whose it is (hiding who's a demon isn't the point: they'd
# have to be told what to draw as a prop) ----

const CLOCKS := {2: 7200.0, 3: 31.0, 4: 550.0, 5: 12000.0, 6: 90.0, 7: 3600.0, 8: 1.0}   # s each of their games has run

func _round_of(wire: Wire) -> void:
	net.clock += 60.0
	net.minions.clear()
	for id in net.peers:
		var rec: Dictionary = net.peers[id]
		rec["role"] = "angel" if id in [1, 2] else "demon"
		body(rec)
		rec["form"] = "" if id in [1, 2] else "crate"
		rec["in_round"] = true
		net._reset_round_mirrors(rec)
		net._place(rec, Vector3(id * 3.0, 0, 0))
	net.minions[5] = {"pos": Vector3(0, 0, 9), "yaw": 0.0, "form": "crate", "hp": 100.0, "until": INF, "last_time": net.clock}
	body(net.minions[5])
	wire.sent.clear()


# Everybody reports where they are, `t` seconds into the round, and the host passes it on. -> what guest 2 is sent.
func _all_report(wire: Wire, t: float) -> Array:
	for id in CLOCKS:
		wire.sender = id
		var rec: Dictionary = net.peers[id]
		net.c_state(rec["pos"], 0.0, rec["form"], false, false, Transform3D.IDENTITY, CLOCKS[id] + net.clock + t)
		if id == 5:
			if net.has_method("_new_body"):
				net.c_minion_state(net.minions[5]["pos"], 0.0, CLOCKS[id] + net.clock + t)
			else:
				net.c_minion_state(net.minions[5]["pos"], 0.0)
	wire.sent.clear()
	net._relay_states()
	return wire.sent.filter(func(m): return m[0] == 2 and m[1] == "s_states")[0][2][0]


func _bodies() -> void:
	var wire := Wire.new()
	set_multiplayer(wire, net.get_path())
	net.peers = {}
	for id in range(1, 9):
		net.peers[id] = net._new_record("P%d" % id)
	var rows_of := {}      # joiner -> which row was theirs, each round
	var roster_of := {}
	var look_of := {}
	var clock_told := {}   # joiner -> how far the time they were passed on with was from their own clock
	var minion_row: Array = []
	var player_row: Array = []
	var ran := 0.0
	for r in 60:
		_round_of(wire)
		var whose := {}
		for id in net.peers:
			whose[net.peers[id]["eid"]] = id
		var began: float = net.clock
		var first := {}
		for step in 4:
			net.clock = began + step * 0.05
			var rows := _all_report(wire, 0.0)
			for i in rows.size():
				var row: Array = rows[i]
				if not whose.has(row[0]):
					minion_row = row
					continue
				var id: int = whose[row[0]]
				if id == 1:
					continue
				player_row = row
				if step == 0:
					rows_of.get_or_add(id, []).append(i)
					clock_told.get_or_add(id, []).append(float(row[9]) - (CLOCKS[id] + net.clock))
					first[id] = float(row[9])
				elif step == 3 and id == 3:
					ran = maxf(ran, absf(float(row[9]) - float(first[id]) - 0.15))
		var roster: Array = net._roster_for(2)
		for i in roster.size():
			if whose.has(roster[i][0]):
				roster_of.get_or_add(whose[roster[i][0]], []).append(i)
		var keys: Array = net._looks().keys()
		for i in keys.size():
			if whose.has(int(keys[i])):
				look_of.get_or_add(whose[int(keys[i])], []).append(i)
	for what: Array in [[rows_of, "where everybody is"], [roster_of, "who is in the round"], [look_of, "what everybody wears"]]:
		var most := 0.0
		for id in what[0]:
			var all: Array = what[0][id]
			for i in all:
				most = maxf(most, float(all.count(i)) / all.size())
		check(most < 0.45, "%s goes out in no fixed order: nobody has the same row in more than %.0f%% of 60 rounds" % [what[1], most * 100.0])
	var tells := 0
	for id in clock_told:
		var off: Array = clock_told[id]
		for i in range(1, off.size()):
			if absf(float(off[i]) - float(off[i - 1])) < 1.0:
				tells += 1
	check(tells < 5, "the times passed on say nothing about how long a player's game has been running (%d of %d rounds do)" % [tells, 59 * 6])
	check(ran < 0.001, "...and still say how much time passed between two of them (off by %.4f s)" % ran)
	# (their game crashed, and another one takes over the same body 20 s later, its clock near nothing again)
	var body := {"at_base": 40000.0, "last_time": 0.0}
	for i in 60:
		body["last_time"] = 100.0 + i / RATE
		body["at"] = NetGame.body_time(body, 900.0 + i / RATE, body["last_time"])
	var before: float = body["at"] - body["last_time"]
	NetGame.other_clock(body)
	var worst := 0.0
	for i in 60:
		var t: float = 122.0 + i / RATE
		worst = maxf(worst, absf(NetGame.body_time(body, 7.0 + i / RATE, t) - t - before))
	check(worst < 0.001, "...and a body's time runs on when its player is back after a crash, whatever the new game's clock says (off by %.3f s)" % worst)
	check(minion_row.map(func(v): return typeof(v)) == player_row.map(func(v): return typeof(v)) and minion_row.size() == player_row.size(),
			"a minion's row is made as a player's is (%d and %d entries)" % [minion_row.size(), player_row.size()])
	check(float(minion_row[-1]) >= 0.0, "...with a time on it")


# ---- Junk that would leave a disguise where nobody can see it ----

# A demon runs along for `secs` as a crate and says `at.call(true time)` and `pose` with it. How another guest sees them:
# [how far behind they are drawn at most, once it has begun; how much of the crate shows above the floor at the end, m].
func _watched(wire: Wire, secs: float, at: Callable, pose := Transform3D.IDENTITY, form := "crate") -> Array:
	var other: Node = NetGame.new()
	other.main = main
	net.clock += 60.0
	net.peers = {1: net._new_record("Host"), 2: net._new_record("Watcher"), 3: net._new_record("Runner")}
	for id in [1, 2, 3]:
		var rec: Dictionary = net.peers[id]
		rec["role"] = "demon"
		body(rec)
		rec["form"] = form
		rec["in_round"] = true
		net._reset_round_mirrors(rec)
		net._place(rec, Vector3(-20, 0, id * 6.0))
	net.minions.clear()
	other.my_eid = net.peers[2]["eid"]
	var eid: int = net.peers[3]["eid"]
	var behind := 0.0
	var from := Time.get_ticks_usec()
	var clock: float = net.clock
	var told := 0.0
	while true:
		var t := (Time.get_ticks_usec() - from) / 1000000.0
		if t > secs:
			break
		net.clock = clock + t
		var here := Vector3(-20.0 + 4.0 * t, 0, 18)
		if t >= told:
			told = t + 1.0 / RATE
			wire.sender = 3
			net.c_state(here, 0.0, form, false, false, pose, at.call(500.0 + t))
			wire.sent.clear()
			net._relay_states()
			for m in wire.sent:
				if m[0] == 2 and m[1] == "s_states":
					other.s_states(m[2][0])
		await process_frame
		if t > 1.0 and other.remotes.has(eid):
			behind = maxf(behind, (other.remotes[eid]._smoothed()[0] as Vector3).distance_to(here))
	var out := [behind, 0.0]
	if other.remotes.has(eid):
		var look: Node3D = other.remotes[eid]._visual
		var top := -INF
		for mi: MeshInstance3D in look.find_children("*", "MeshInstance3D", true, false):
			var b: Basis = mi.global_transform.basis
			if b.is_finite() and absf(b.determinant()) > 0.000001:
				var box: AABB = mi.global_transform * mi.get_aabb()
				top = maxf(top, box.end.y)
		out[1] = maxf(top, 0.0)
	for e in other.remotes:
		other.remotes[e].queue_free()
	other.free()
	return out


func _seen() -> void:
	var wire: Wire = get_multiplayer(net.get_path())
	var honest := func(t: float) -> float: return t
	var fine: Array = await _watched(wire, 2.0, honest)
	check(fine[0] < 1.0 and fine[1] > 0.5, "a crate moving along is drawn at most %.2f m behind, %.2f m of it above the floor" % fine)
	for junk: Array in [
			["that says the end of time once", func(t: float) -> float: return 1e12 if t < 500.05 else t],
			["whose clock stands still", func(_t: float) -> float: return 500.0],
			["whose clock runs backwards", func(t: float) -> float: return 2000.0 - t],
			["whose clock is an hour ahead every other time", func(t: float) -> float: return t + (3600.0 if int(t * RATE) % 2 == 0 else 0.0)],
			["whose clock isn't a number", func(_t: float) -> float: return NAN],
			["whose clock stops after half a second", func(t: float) -> float: return minf(t, 500.5)]]:
		var got: Array = await _watched(wire, 2.0, junk[1])
		check(got[0] < 1.5, "a disguise %s doesn't freeze for the others: at most %.2f m behind" % [junk[0], got[0]])
	var on_end := Basis(Vector3.RIGHT, PI * 0.5)
	for junk: Array in [
			["a turn of all zeros", Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)],
			["a turn squashed flat", Transform3D(Basis(Vector3.RIGHT, Vector3.RIGHT, Vector3.BACK), Vector3.ZERO)],
			["a turn that isn't a number", Transform3D(Basis(Vector3.RIGHT, Vector3.UP * NAN, Vector3.BACK), Vector3.ZERO)],
			["its look 2 m down", Transform3D(Basis(), Vector3.DOWN * 2.0)],
			["its look turned, and 2 m down", Transform3D(on_end, Vector3.DOWN * 2.0)],
			["its look far off to the side", Transform3D(Basis(), Vector3(500, 0, 0))]]:
		var got: Array = await _watched(wire, 1.2, honest, junk[1])
		check(got[1] > 0.4, "a crate that sends %s can be seen all the same (%.2f m of it above the floor)" % [junk[0], got[1]])
	# ...and one that's honest is shown just as it is, whatever it is and however it goes over
	var player: Node3D = main.player
	main.role = "demon"
	player.set_role("demon")
	player.set_physics_process(false)
	var worst := 0.0
	var of := ""
	var other: Node3D = load("res://scripts/remote_player.gd").new()
	main.add_child(other)
	for t: String in ["crate", "weapon_lance", "tool_trowel", "furniture/bed_double_A", "tool_tape", "restaurant/food_dinner", "restaurant/table_round_A", "bookcase_tall_holy"]:
		player.possessed_type = t
		player._apply_form()
		other.apply_state(Vector3(0, 60, 0), 0.0, t, "demon")
		for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3(1, 0, 1).normalized()]:
			for turn: float in [0.5, 1.0, 1.5]:
				player._tumble = Basis()
				player._pose_lift = 0.0
				player._tip_axis = axis
				player._tip_left = turn * PI
				for i in 100:
					player._last_pose_pos = player.global_position
					player._update_prop_pose(1.0 / 60.0, false)
					var mine: Transform3D = player.prop_pose()
					other.set_pose(NetGame._clean_pose(mine, t))
					var off: float = mine.origin.distance_to(other._pose_to.origin)
					if off > worst:
						worst = off
						of = t
	check(worst < 0.002, "eight props going over every way are shown to the others just as they are (at most %.4f m off%s)" % [worst, "" if of == "" else ", " + of])
	player.unpossess()
