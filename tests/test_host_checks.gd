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


# Someone new in the round, standing at `at` for a second already. (A report handed over like this has no sender: 0.)
func someone(role: String, at: Vector3, form := "", skills := []) -> Dictionary:
	net.clock += 100.0
	var rec: Dictionary = net._new_record("Test")
	rec["role"] = role
	rec["eid"] = net._new_eid()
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
