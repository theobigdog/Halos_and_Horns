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
const Bounce = preload("res://scripts/bounce.gd")
const Bodies = preload("res://scripts/bodies.gd")

const RATE := 30.0        # reports a second

var main: Node
var net: Node
var failures := 0
var passes := 0


class Host extends NetGame:
	var clock := 1000.0
	var looked := 0          # hit claims it has looked at
	func now() -> float:
		return clock
	func _peer_for_eid(eid: int) -> int:
		looked += 1
		return super(eid)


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
	net.any_copy = true      # (what they are disguised as is made up here; test_cheaters.gd is about that)
	root.add_child(net)
	net.set_process(false)   # (once it is in: its own _ready turns them on)
	net.set_physics_process(false)
	_speed()
	_first_words()
	_flight()
	await _off_the_top()
	await _balls()
	await _floating()
	await _in_water()
	_edge()
	_free_starts()
	await _bodies()
	await _seen()
	await _late()
	_told()
	await _plates()
	_shrine()
	_building()
	await _gone_silent()
	await _past_a_cherub()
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
		var most: float = net.run_speed("demon", "apple") * NetGame.RUN_SLACK
		check(went / 5.0 < most + (most * NetGame.ROOM_FOR + NetGame.ROOM_SPARE) / 5.0 + 0.5, "%s: they get %.0f m in 5 s, no more than anybody could run (%.1f m/s)" % [flood[2], went, went / 5.0])
	# the same for a minion
	var owner := someone("demon", Vector3(-55, 0, -55), "apple")
	net.minions[0] = {"eid": net._new_eid(), "pos": Vector3(-55, 0, -55), "yaw": 0.0, "form": "crate", "hp": 100.0, "until": INF, "last_time": net.clock}
	for i in 150:
		net.clock += 1.0 / RATE
		net.c_minion_state((net.minions[0]["pos"] as Vector3) + Vector3(1.15, 0, 0) if net.minions[0]["pos"].x < 55.0 else net.minions[0]["pos"], 0.0)
	var ran: float = net.minions[0]["pos"].x + 55.0
	check(ran / 5.0 < PropLib.speed("crate") * 1.6 * 1.2 + 0.5 and ran > 5.0, "...nor a minion (%.0f m in 5 s)" % ran)
	# (by the Custom rule for how fast demons are it walks as they do: Dec 27, it was held back)
	for rule: float in [1.0, 1.8, 0.5]:
		GameRules.current = GameRules.clean({"demon_speed": rule})
		var walks: float = PropLib.speed("crate") * rule
		for fast: float in [1.0, 4.0]:
			net.minions[0] = {"eid": net._new_eid(), "pos": Vector3(-55, 0, -55), "yaw": 0.0, "form": "crate", "hp": 100.0, "until": INF, "last_time": net.clock}
			var tells := -55.0
			for i in roundi((10.0 if fast == 1.0 else 5.0) * RATE):   # (long enough to use up what is let through on top)
				net.clock += 1.0 / RATE
				tells = minf(tells + walks * fast / RATE, 55.0)
				net.c_minion_state(Vector3(tells, 0, -55), 0.0)
				if fast > 1.0:
					tells = net.minions[0]["pos"].x
			var got: float = net.minions[0]["pos"].x + 55.0
			if fast == 1.0:
				check(absf(net.minions[0]["pos"].x - tells) < 0.01 and got > 5.0, "demons x%.1f: a minion that walks as they do is never held back (%.0f m)" % [rule, got])
			else:
				check(got / 5.0 < PropLib.speed("crate") * maxf(rule, 1.0) * 1.6 * 1.2 + 0.5, "...nor may it go four times as fast (%.0f m)" % got)
	GameRules.current = GameRules.clean({})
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


# How long until they are pulled down, reporting `way`; -1: not within `secs`.
func caught_after(way: Callable, secs: float, arrive := at_once, role := "angel", form := "", skills := ["dash", "leap"]) -> float:
	var from: float = net.clock
	for i in int(secs * RATE):
		var sent := (i + 1) / RATE
		var here: float = arrive.call(sent)
		if here < 0.0:
			continue
		net.clock = maxf(net.clock, from + here)
		net.c_state(way.call(sent), 0.0, form, false)
		if not net.cheat_log.is_empty():
			return net.clock - from
	return -1.0


# Somebody in the air already, with the host's own copy of their body, as it has in a round.
func up_there(role: String, at: Vector3, form := "", skills := []) -> Dictionary:
	var rec := someone(role, at, form, skills)
	var r: Node = net._get_or_make_remote(rec["eid"])
	r.snap = true
	r.net = net
	r.apply_state(at, 0.0, form, role)
	net._reset_round_mirrors(rec)
	rec["grace_until"] = 0.0
	net.cheat_log.clear()
	return rec


func block(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = size
	b.add_child(cs)
	main.add_child(b)
	b.global_position = at
	return b


# Somebody else, or something loose, a little in them on the host's screen (it has everybody where they were a moment ago): that takes nobody
# off what they stand on, from whichever side. And it holds nobody up who stands on nothing.
func _crowded(wall: Node3D) -> void:
	var top := Vector3(wall.global_position.x + 0.25, 6.001, 2)
	var wide: float = (Bodies.make_shape("angel") as CapsuleShape3D).radius * 2.0
	for what: String in ["somebody else", "a loose barrel"]:
		for deep: float in [0.05, 0.15, 0.4]:
			var off := []          # from which sides they were said to float...
			var late := []         # ...and what they were let get away with, with nothing under them
			for side in 8:
				var way := Vector3.RIGHT.rotated(Vector3.UP, side * TAU / 8.0)
				for air: Vector3 in [Vector3.ZERO, Vector3(0, 0, 40), Vector3(0.21, -2.0, 0)]:      # (on it, out in the open, beside it)
					var at := top + air
					up_there("angel", at)
					var other: PhysicsBody3D
					if what == "somebody else":
						other = net._get_or_make_remote(net._new_eid())
						other.snap = true
						other.net = net
						other.apply_state(at + way * (wide - deep), 0.0, "", "angel")
					else:
						other = RigidBody3D.new()
						other.freeze = true
						other.add_to_group("prop")
						var cs := CollisionShape3D.new()
						cs.shape = CylinderShape3D.new()
						(cs.shape as CylinderShape3D).radius = wide * 0.5
						cs.position.y = 1.0
						other.add_child(cs)
						main.add_child(other)
						other.global_position = at + way * (wide - deep)
					await physics_frame
					await physics_frame
					var took := caught_after(func(_t: float) -> Vector3: return at, 6.0)
					if air == Vector3.ZERO and took >= 0.0:
						off.append(side * 45)
					elif air != Vector3.ZERO and (took < 2.9 or took > 3.2):
						late.append([side * 45, air, took])
					net._clear_remotes()
					if is_instance_valid(other) and not other.is_queued_for_deletion():
						other.queue_free()
			check(off.is_empty(), "on a thin wall with %s %.2f m in them: no floating, from whichever side %s" % [what, deep, off])
			check(late.is_empty(), "...and with nothing under them, or only a wall beside them, it still is, as soon as ever %s" % [late.slice(0, 4)])


# Up at `v` m/s from `from`, and down again, as player.gd falls; `clock`: real seconds -> how much of them their game ran.
func thrown_up(from: Vector3, v: float, clock := at_once) -> Callable:
	var g: float = main.player.gravity * main.player.tuning["gravity_scale"]
	var fall: float = main.player.tuning["fall_multiplier"]
	return func(real: float) -> Vector3:
		var t: float = clock.call(real)
		var down := maxf(t - v / g, 0.0)
		var up := minf(t, v / g)
		return Vector3(from.x, maxf(from.y + v * up - 0.5 * g * up * up - 0.5 * g * fall * down * down, 0.0), from.z)


# Nothing at all from them since the host put them there, and then all of it at once: they may have run all that time, no faster.
func _first_words() -> void:
	var fast: float = net.run_speed("demon", "crate")
	for much: float in [1.0, 2.0]:
		var rec := someone("demon", Vector3(0, 0, 25), "crate")
		for k in ["room", "room_at", "rise", "rise_at", "told_at"]:
			rec.erase(k)
		net._place(rec, Vector3(0, 0, 25))
		hand_over(func(t: float) -> Vector3: return Vector3(0, 0, 25.0 - fast * much * t), 3.2, func(t: float) -> float: return maxf(t, 2.4), "crate")
		if much == 1.0:
			check(net.cheat_log.is_empty(), "their first words come 2.4 s late, all at once, from someone who ran all that time: none refused (%s)" % [net.cheat_log.slice(0, 2)])
		else:
			check(not net.cheat_log.is_empty(), "...twice as fast as anybody runs is still refused (%d)" % net.cheat_log.size())


# Up a slope while nothing comes from them, and off its far end with a jump: heard from again in mid-air, twice and more.
func _off_the_top() -> void:
	var turn := deg_to_rad(32.0)
	var far_end := 3.0 / tan(turn)
	var ramp := block(Vector3(0, 3.0 - 0.15 * cos(turn), 0), Vector3(4, 0.3, 6.0 / sin(turn)))
	ramp.rotation.x = turn
	var top := block(Vector3(0, 3, -far_end - 2.0), Vector3(4, 6, 4))
	for i in 3:
		await physics_frame
	var fast: float = net.run_speed("demon", "apple")
	var v: float = main.player.tuning["jump_velocity"]
	var foot := Vector3(0, 0.05, far_end + 1.5)
	var over: float = (foot.z + far_end + 3.8) / fast        # (s till they jump, at the end of the block)
	var jump := thrown_up(Vector3(0, 6, 0), v)
	for higher: float in [0.0, 12.0]:                        # (m/s they go on up with after that)
		var rec := someone("demon", foot, "apple", ["possess", "teleport"])
		var way := func(t: float) -> Vector3:
			var z := foot.z - fast * t
			var y: float = clampf(3.0 - z * tan(turn), 0.05, 6.0) if t < over else (jump.call(t - over) as Vector3).y
			return Vector3(0, maxf(y, 6.0 + higher * (t - over)) if higher > 0.0 and t > over else y, z)
		var highest := 0.0
		var said := func(t: float) -> float: return t if t < 0.3 or t > over + 0.15 else -1.0
		hand_over(way, over + 0.15, said, "apple")
		for i in 24:
			var t := over + 0.15 + (i + 1) / RATE
			net.clock += 1.0 / RATE
			net.c_state(way.call(t), 0.0, "apple", false)
			highest = maxf(highest, (rec["valid_pos"] as Vector3).y)
		if higher == 0.0:
			check(net.cheat_log.is_empty() and highest > 6.5, "nothing heard on their way up a slope and off its far end: none refused in the air behind it, %.1f m up (%s)" % [highest, net.cheat_log.slice(0, 2)])
		else:
			check(not net.cheat_log.is_empty() and highest < 6.0 + 2.0 * v * v / (2.0 * net._gravity()) + 0.5 + NetGame.HAND_OVER + 1.5, "...and no higher than two jumps from up there take them (%.1f m)" % highest)
	# (gravity as weak as the rules make it: up off a block in that silence, and rising for a second and more after it)
	main.GameRules.current = GameRules.clean({"gravity": 0.4})
	var g: float = net._gravity()
	var box := block(Vector3(12, 1.5, 0), Vector3(3, 3, 3))
	await physics_frame
	for on: float in [0.0, 6.0]:                             # (m/s they go on up with, where their jump would have them slow down)
		var rec := someone("demon", Vector3(12, 0.0, 6), "apple", ["possess", "teleport"])
		var up := func(t: float) -> Vector3:
			if t < 0.6:
				return Vector3(12, 0.0 if t < 0.4 else 3.0, 6.0 - 10.0 * t)
			var s := t - 0.6
			return Vector3(12 + 4.0 * s, maxf(3.0 + v * s - 0.5 * g * s * s, 3.0 + on * s if on > 0.0 else 0.0), 0)
		var highest := 0.0
		for i in int(v / g * RATE + 0.6 * RATE):
			var t := (i + 1) / RATE
			net.clock += 1.0 / RATE
			if t < 0.1 or t > 0.9:
				net.c_state(up.call(t), 0.0, "apple", false)
				highest = maxf(highest, (rec["valid_pos"] as Vector3).y)
		if on == 0.0:
			check(v / g > 1.0 and net.cheat_log.is_empty() and highest > 3.0 + v * v / (2.0 * g) - 0.2, "weak gravity, off a block in a silence and still rising %.1f s after it: none refused, %.1f m up (%s)" % [v / g - 0.3, highest, net.cheat_log.slice(0, 2)])
		else:
			for i in 60:
				net.clock += 1.0 / RATE
				net.c_state(up.call(0.6 + v / g + (i + 1) / RATE), 0.0, "apple", false)
				highest = maxf(highest, (rec["valid_pos"] as Vector3).y)
			check(not net.cheat_log.is_empty() and highest < 3.0 + 2.0 * v * v / (2.0 * g) + 0.5 + NetGame.HAND_OVER + 1.5, "...but not for ever: %.1f m, two jumps from there at most" % highest)
	main.GameRules.current = GameRules.clean({})
	box.queue_free()
	await physics_frame
	# (nothing to climb there: up in the air after just as long a silence)
	someone("demon", Vector3(12, 0, 0), "apple", ["possess", "teleport"])
	net.clock += 1.0
	net.c_state(Vector3(12, 20, 0), 0.0, "apple", false)
	check(net.cheat_log.size() == 1 and "going up too fast" in net.cheat_log[0], "after a silence, 20 m up with nothing to climb: refused as too fast %s" % [net.cheat_log])
	ramp.queue_free()
	top.queue_free()
	await physics_frame


# Somebody disguised as a ball (bounce.gd, Dec 29) comes up again after a fall, off a tall roof higher than anybody jumps: that is honest, for every kind
# and by any rule for gravity. Any higher than their ball bounces is not, nor is it for what is no ball.
func _balls() -> void:
	var kinds := {}
	for t: String in PropLib.TYPES:
		if Bounce.bounces(t) and not kinds.has(PropLib.TYPES[t]["bouncy"]):
			kinds[PropLib.TYPES[t]["bouncy"]] = t
	const ROOFS := [2.0, 4.0, 8.0, 14.0]
	var roofs := ROOFS.map(func(y: float) -> StaticBody3D: return block(Vector3(-10.0, y - 0.5, ROOFS.find(y) * 8.0 - 12.0), Vector3(8, 1, 6)))   # (their edge at x -6)
	for i in 3:
		await physics_frame
	var lines := [["at once", at_once], ["in bunches", bunches], ["some late, some lost", gaps], ["a line that freezes", freezes]]
	for gravity: float in [1.0, 0.4, 2.0]:
		main.GameRules.current = GameRules.clean({"gravity": gravity})
		for kind: String in kinds:
			var t: String = kinds[kind]
			var bad := []
			var most := 0.0
			for i in ROOFS.size():
				for line: Array in lines:
					var at := Vector3(-6.2, ROOFS[i], i * 8.0 - 12.0)
					var rec := someone("demon", at, t, ["possess", "teleport"])
					var way := bouncing(t, at, Vector3(net.run_speed("demon", t) * 0.9, 0, 0))
					hand_over(way[0], way[1] + 1.0, line[1], t)
					most = maxf(most, way[2])
					if not net.cheat_log.is_empty():
						bad.append("%s, off %.0f m: %s" % [line[0], ROOFS[i], net.cheat_log[0]])
					elif (rec["pos"] as Vector3).distance_to(way[0].call(way[1] + 1.0)) > 0.5:
						bad.append("%s, off %.0f m: left behind at %s" % [line[0], ROOFS[i], rec["pos"]])
			check(bad.is_empty(), "gravity x%.1f, a %s off roofs of 2 to 14 m, up again as high as %.1f m, on good lines and bad ones: never refused %s" % [gravity, kind, most, bad.slice(0, 3)])
	# shoved: as far and as high as the ball goes
	var wire := Wire.new()
	wire.sender = 5
	set_multiplayer(wire, net.get_path())
	for gravity: float in [1.0, 0.4]:
		main.GameRules.current = GameRules.clean({"gravity": gravity})
		for kind: String in kinds:
			var t: String = kinds[kind]
			var bad := []
			var far := 0.0
			for kick: float in [5.2, 8.3, 16.0]:
				for line: Array in lines.slice(0, 3):
					var rec := up_there("demon", Vector3(-20, 0, 25), t, ["possess", "teleport"])
					net.peers = {5: rec}
					net.shove_node(net.remotes[rec["eid"]], Vector3(kick * PropLib.shove_mass(t), 0, 0))
					var top: float = minf(kick, Bounce.of(t)["top"])
					var way := bouncing(t, Vector3(-20, 0, 25), Vector3(top, Bounce.lift_most(t, kick), 0))
					hand_over(way[0], way[1], line[1], t)
					far = maxf(far, (way[0].call(way[1]) as Vector3).x + 20.0)
					if not net.cheat_log.is_empty():
						bad.append("%s, %.1f m/s: %s" % [line[0], kick, net.cheat_log[0]])
			check(bad.is_empty(), "gravity x%.1f, a %s shoved, up to %.0f m far: never refused %s" % [gravity, kind, far, bad.slice(0, 3)])
	main.GameRules.current = GameRules.clean({})
	set_multiplayer(null, net.get_path())
	# what isn't honest
	for kind: String in kinds:
		var t: String = kinds[kind]
		var at := Vector3(-6.2, 8.0, 4.0)
		var honest := Bounce.height(t, 8.0)
		for what: Array in [["as high as it fell from", 8.0, 1], ["again and again as high as the first time", honest, 10]]:
			if what[1] < 2.8:   # (no higher than a jump is let pass anyway)
				continue
			var rec := someone("demon", at, t, ["possess", "teleport"])
			var fall := sqrt(2.0 * 8.0 / 16.0)
			var up: float = sqrt(2.0 * 16.0 * what[1])
			var highest := 0.0
			var refused := -1
			for i in int((fall + what[2] * 2.0 * up / 16.0) * RATE):
				var s := (i + 1) / RATE
				var since := s - fall
				var hops := fmod(maxf(since, 0.0), 2.0 * up / 16.0)
				net.clock += 1.0 / RATE
				net.c_state(Vector3(at.x + 1.0 + s, maxf(8.0 - 8.0 * s * s if since < 0.0 else up * hops - 8.0 * hops * hops, 0.0), at.z), 0.0, t, false)
				if refused < 0 and not net.cheat_log.is_empty():
					refused = int(since / (2.0 * up / 16.0)) + 1
				if since > 0.0:
					highest = maxf(highest, (rec["valid_pos"] as Vector3).y)
			check(refused > 0 and refused <= 5 and highest < honest + 0.5 + NetGame.HAND_OVER + NetGame.NEAR + 0.3, "a %s that comes up %s is refused (%.1f m: the %d. time; let up to %.1f, its ball gets to %.1f)" % [kind, what[0], what[1], refused, highest, honest])
	for form: String in ["pumpkin", "crate", ""]:
		var rec := someone("demon", Vector3(-6.2, 8.0, 4.0), form, ["possess", "teleport"])
		var way := bouncing("sport_basketball", Vector3(-6.2, 8.0, 4.0), Vector3(3, 0, 0))
		var highest := 0.0
		for i in 60:
			net.clock += 1.0 / RATE
			net.c_state(way[0].call((i + 1) / RATE), 0.0, form, false)
			if i > 32:
				highest = maxf(highest, (rec["valid_pos"] as Vector3).y)
		check(not net.cheat_log.is_empty(), "%s that comes up like a basketball is refused (%.1f m)" % [form if form != "" else "somebody as they are", highest])
	for r in roofs:
		r.queue_free()
	await physics_frame


# How that ball goes on its own from there, let go at `v`: [seconds -> where, how long till it is down for good, how high it comes up again].
func bouncing(t: String, from: Vector3, v: Vector3) -> Array:
	const STEP := 1.0 / 60.0
	var k := Bounce.of(t)
	var at := from
	var way := [at]
	var again := 0.0
	var secs := 0.0
	var touched := false
	var down := v.y <= 0.0 and from.y <= 0.0
	while way.size() < 60 * 60:
		var was := v.y
		if not down:
			v.y = Bounce.falls(t, was, STEP)
			at += Vector3(v.x * STEP, (was + v.y) * 0.5 * STEP, 0)
			v.x *= 1.0 - float(k["air"]) * STEP
			if at.y <= 0.0:
				v.y = Bounce.up_again(t, Bounce.lands(t, was, way[-1].y))
				v.x *= float(k["grip"])
				at.y = 0.0
				touched = true
				down = v.y <= 0.0
				secs = way.size() * STEP
			elif touched:
				again = maxf(again, at.y)
		else:
			v.x = maxf(v.x - 1.6 * STEP, 0.0)
			at.x += v.x * STEP
			secs = way.size() * STEP
			if v.x <= 0.0:
				break
		at.x = minf(at.x, 28.0)
		way.append(at)
	return [func(s: float) -> Vector3: return (way[mini(int(s * 60.0), way.size() - 1)] as Vector3).lerp(way[mini(int(s * 60.0) + 1, way.size() - 1)], fmod(s * 60.0, 1.0)), secs, again]


# Water one wades in (water_deep.gd, Dec 24): holding Jump keeps them up in it, and the host lets them for as long as IT has them
# inside a sheet of its own map. Not over it, not beside it, not in water one walks on, and not where the map has none.
func _in_water() -> void:
	const MADE := {"type": "water", "size": [6, 0.06, 6], "depth": 2.5, "wade": true, "bare": true}
	var wet: Node3D = main.make_water(MADE)
	main.world_root.add_child(wet)
	wet.global_position = Vector3(0, 12, 20)   # (no bed, and nothing under it for 12 m)
	var walked: Node3D = main.make_water({"type": "water", "size": [6, 0.06, 6], "depth": 2.5})
	main.world_root.add_child(walked)
	walked.global_position = Vector3(12, 12, 20)
	for i in 3:
		await physics_frame
	var top := 12.0 + 2.47
	var bob := func(t: float) -> Vector3: return Vector3(sin(t) * 2.0, top - 1.2 + 0.05 * sin(t * 4.0), 20)
	up_there("angel", bob.call(0.0))
	check(not net._has_ground_below(bob.call(0.0), null) and caught_after(bob, 20.0) < 0.0, "swimming for 20 s, nothing under them: no floating %s" % [net.cheat_log])
	var rec: Dictionary = net.peers[0]
	var up: float = net.highest_launch(rec)
	check(absf(rec["high_ok"] - (top + up * up / (2.0 * net._gravity()) + 0.5)) < 0.02, "...and a leap out of it counts from its surface (%.2f)" % rec["high_ok"])
	for how: Array in [["half a metre over it", Vector3(0, top + 0.5, 20)], ["beside it", Vector3(3.3, top - 1.2, 20)], ["under it", Vector3(0, 11.4, 20)],
			["the same way where the map has none", Vector3(-12, top - 1.2, 20)]]:
		up_there("angel", how[1])
		var took := caught_after(func(_t: float) -> Vector3: return how[1], 12.0)
		check(took > 2.9 and took < 3.3, "hanging %s: pulled down after %.1f s" % [how[0], took])
	check(preload("res://scripts/water_deep.gd").depth_at(self, Vector3(12, top - 1.2, 20)) == 0.0, "water one walks on is none to swim in")
	wet.free()
	up_there("angel", bob.call(0.0))
	var gone := caught_after(bob, 12.0)
	check(gone > 2.9 and gone < 3.8, "the water gone from the map, the very same swimming is floating, after %.1f s" % gone)
	walked.free()
	net._clear_remotes()


# "Floating without flying": not somebody who stands on something, falls, or whose game or line stood still for a moment;
# and still anybody who really hangs in the air, about as soon as ever (FLOAT_LIMIT, 3 s).
func _floating() -> void:
	# on something no ray from the middle, nor from 0.45 m to a side, comes down on
	var wall := block(Vector3(20, 3, 0), Vector3(0.2, 6, 12))
	var roof := block(Vector3(-20, 3, 0), Vector3(6, 6, 12))
	for i in 3:
		await physics_frame
	var bench := "park_bench" if PropLib.TYPES.has("park_bench") else "bench"
	var half: float = PropLib.dims(bench).x * 0.5
	for on: Array in [["an angel on a wall 0.2 m thick, 0.25 m off its middle", "angel", "", Vector3(20.25, 6.001, 2)],
			["a %s (%.1f m wide) over a roof's edge, its middle %.2f m past it" % [bench, half * 2.0, half - 0.15], "demon", bench, Vector3(-17.0 + half - 0.15, 6.001, 0)]]:
		var at: Vector3 = on[3]
		up_there(on[1], at, on[2])
		check(not net._has_ground_below(at, null) and caught_after(func(_t: float) -> Vector3: return at, 12.0, at_once, on[1], on[2]) < 0.0,
				"%s: no ray finds it, and it is no floating" % on[0])
		up_there(on[1], at + Vector3(0, 0, 40), on[2])
		var took := caught_after(func(_t: float) -> Vector3: return at + Vector3(0, 0, 40), 12.0, at_once, on[1], on[2])
		check(took > 2.9 and took < 3.2, "...the same with nothing there is, after %.1f s" % took)
	var beside := Vector3(20.1 + 0.36, 4.0, 0)
	up_there("angel", beside)
	var held := caught_after(func(_t: float) -> Vector3: return beside, 12.0)
	check(held > 2.9 and held < 3.2, "hanging beside a wall, touching it: after %.1f s" % held)
	await _crowded(wall)
	wall.queue_free()
	roof.queue_free()
	await physics_frame
	# falling
	main.CEILING = 60.0
	up_there("demon", Vector3(0, 48, 0), "", ["possess", "fly"])
	check(caught_after(thrown_up(Vector3(0, 48, 0), main.player.FLY_MAX_RISE), 4.0, at_once, "demon") < 0.0, "Fly let go 48 m up: they come down by themselves %s" % [net.cheat_log])
	someone("angel", Vector3.ZERO, "", ["dash", "leap"])
	main.SUPER_BOUNCIES = [Vector3(12, 0, 0)]   # (the map has one, somewhere: only then can anybody go up that fast)
	check(caught_after(thrown_up(Vector3.ZERO, 26.9), 5.0) < 0.0, "sent up by a super bouncy pad, and the host never heard they were near it %s" % [net.cheat_log])
	main.SUPER_BOUNCIES = []
	main.CEILING = 40.0
	# their game stands still for a second, twice, on the way up and near the top; or draws three pictures a second
	var hitches := func(t: float) -> float: return t - clampf(t - 0.5, 0.0, 1.0) - clampf(t - 1.8, 0.0, 1.0)
	var no_word := func(t: float) -> float: return -1.0 if (t > 0.5 and t < 1.5) or (t > 1.8 and t < 2.8) else t
	var slow := func(t: float) -> float: return floorf(t * 3.0) / 3.0 * 0.4
	var thirds := func(t: float) -> float: return t if fmod(t + 0.001, 1.0 / 3.0) < 0.02 else -1.0
	for how: Array in [["two seconds of standing still in the middle of it", hitches, no_word], ["three pictures a second all the way", slow, thirds]]:
		someone("angel", Vector3.ZERO, "", ["dash", "leap"])
		check(caught_after(thrown_up(Vector3.ZERO, Skills.LEAPER_JUMP, how[1]), 8.0, how[2]) < 0.0, "a Leap of Faith with %s %s" % [how[0], net.cheat_log])
	# those who do hang there
	var each_second := func(t: float) -> float: return t if fmod(t + 0.001, 1.0) < 0.02 else -1.0
	for how: Array in [["still", func(_t: float) -> Vector3: return Vector3(0, 12, 0), at_once, 3.2],
			["bobbing up and down a metre", func(t: float) -> Vector3: return Vector3(0, 12.0 + sin(t * 9.0), 0), at_once, 3.8],
			["dropping three metres at once now and then, and up again", func(t: float) -> Vector3: return Vector3(0, 12.0 - (3.0 if fmod(t, 0.8) > 0.7 else 0.0), 0), at_once, 4.0],
			["sinking slowly", func(t: float) -> Vector3: return Vector3(0, 20.0 - t, 0), at_once, 4.0],
			["running about up there", func(t: float) -> Vector3: return Vector3(sin(t) * 6.0, 12.0, cos(t) * 6.0 - 6.0), at_once, 3.2],
			["still, and saying so once a second", func(_t: float) -> Vector3: return Vector3(0, 12, 0), each_second, 5.1]]:
		up_there("angel", (how[1] as Callable).call(0.0))
		var took := caught_after(how[1], 20.0, how[2])
		check(took > 0.0 and took <= how[3], "hanging in the air, %s: pulled down after %.1f s" % [how[0], took])
	net._clear_remotes()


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


# Whoever comes in during the round, or is caught, starts where no team-mate stands: two in one spot slid to the map's edge.
func _free_starts() -> void:
	someone("angel", Vector3.ZERO)
	var others := {}
	for i in 5:
		var rec: Dictionary = net._new_record("Waiting %d" % i)
		rec["role"] = "angel"
		rec["in_round"] = true
		rec["pos"] = main.spawn_point("angel", i)
		others[i + 1] = rec
	net.peers.merge(others)
	var nearest := INF
	for go in 60:
		var at: Vector3 = net._free_start(0)
		for i in others:
			nearest = minf(nearest, at.distance_to(others[i]["pos"]))
	check(nearest > 1.0, "somebody who joins starts clear of the five angels who stand waiting (%.2f m)" % nearest)
	# (demons on five of the starts: any of the eight may still come up, or it would tell of them)
	for i in others:
		others[i]["role"] = "demon"
	var seen := {}
	for go in 400:
		seen[net._free_start(0)] = true
	check(seen.size() == 8, "...and a demon hiding at the start makes no difference to where (%d of 8)" % seen.size())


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


# ---- Positions and the word that somebody vanished or left come by two ways, so the older may come last ----

func _late() -> void:
	var other: Node = NetGame.new()
	other.main = main
	other.my_eid = 1
	var rows := [[500, Vector3(3, 0, 3), 0.0, "", "demon", "", false, false, null, 10.0], [501, Vector3(6, 0, 3), 0.0, "crate", "demon", "", false, false, null, 10.0]]
	other.s_states(rows)
	var r: Node = other.remotes[500]
	r.set_physics_process(false)   # (its time out of sight runs by the game's clock, which is quicker than the real one here)
	other.s_vanish(500, 6.0)
	other.s_states(rows)
	check(r._vanished and not r._visual.visible, "a position sent just before they vanished comes after: they stay out of sight")
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() < from + 600:
		await process_frame
	other.s_states(rows)
	check(not r._vanished and r._visual.visible, "...and are seen again once positions really go on")
	other.s_vanish(500, 6.0)
	other.s_states([[500, Vector3(3, 0, 3), 0.0, "", "angel", "", false, false, null, 10.1]])
	check(not r._vanished, "...or at once when they were caught")
	other.s_remove(501)
	other.s_states(rows)
	check(not other.remotes.has(501), "a position of somebody who has left makes them no new body")
	other._apply_roster([[501, "", "demon"]])
	other.s_states(rows)
	check(other.remotes.has(501) and other.remotes[501].form == "crate", "...unless they came back")
	other.s_remove(501)
	other._clear_remotes()
	other.s_states(rows)
	check(other.remotes.has(501), "...and a new round starts with nobody gone")
	other._clear_remotes()
	other.free()


# Ten in a round: the host, two more angels, seven demons.
func _ten(wire: Wire) -> void:
	set_multiplayer(wire, net.get_path())
	net.clock += 60.0
	net._clear_remotes()
	net.minions.clear()
	net.peers = {}
	for id in range(1, 11):
		var rec: Dictionary = net._new_record("P%d" % id)
		net.peers[id] = rec
		rec["role"] = "angel" if id < 4 else "demon"
		body(rec)
		rec["form"] = "" if id < 4 else "crate"
		rec["in_round"] = true
		net._reset_round_mirrors(rec)
		net._place(rec, Vector3(id * 3.0, 0, 20))
	net.phase = "hunting"
	net.cheat_log.clear()


func _told() -> void:
	var wire := Wire.new()
	_ten(wire)
	# how big an update is
	var rows: Array = net._states_for(2)
	var full := rows.map(func(row): return row.slice(0, 8) + [Transform3D.IDENTITY] + row.slice(9))
	var is_now := var_to_bytes(rows).size()
	var was := var_to_bytes(full).size()
	check(rows.all(func(row): return row[8] == null) and is_now <= was - 48 * rows.size(), "standing straight goes without saying: %d bytes for ten players, not %d" % [is_now, was])
	var lying := Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0, 0.2, 0.3))
	net.peers[5]["pose"] = lying
	rows = net._states_for(2).filter(func(row): return row[0] == net.peers[5]["eid"])
	check(rows[0][8] == lying and NetGame._clean_pose(null, "crate") == Transform3D.IDENTITY, "...and one that lies on its side is still told, and nothing means upright")
	# the hit that catches a demon also pushes: not the new angel
	net._ensure_host_remote(6)
	var r: Node = net.remotes[net.peers[6]["eid"]]
	var pushed := func() -> int:
		wire.sent.clear()
		net.affect_node(r, Vector3(5, 0, 5), 10.0, 2.0, "KICKED!")
		return wire.sent.filter(func(m): return m[1] == "s_affected").size()
	check(pushed.call() == 1, "a demon who is kicked hears of it")
	net.peers[6]["role"] = "angel"
	check(pushed.call() == 0, "...caught by that very kick, they don't: they are an angel at the angels' start")
	# a new round
	net.peers[7]["flying"] = true
	net.peers[7]["sneak"] = true
	net._reset_round_mirrors(net.peers[7])
	check(not net._is_flying(7) and not net.peers[7]["sneak"], "flying as one round ended: silent as the next begins")
	# doors
	var door: Node3D = load("res://scripts/door_leaf.gd").new()
	main.add_child(door)
	door.global_position = Vector3(24, 0, 20)
	net.c_door(door.key())       # (from nobody)
	wire.sender = 8
	net.c_door(door.key())
	check(door.open, "a door swings for somebody who stands at it")
	net.clock += 1.0
	net.peers[8]["in_round"] = false
	net.c_door(door.key())
	check(door.open, "...and for nobody who isn't in the round")
	door.free()
	# gates that swing away from whoever pushes them
	var stands: Node3D = load("res://scripts/models.gd").make_structure("yard/privacy_gate_push")
	stands.position = Vector3(24, 0, 26)
	main.add_child(stands)
	load("res://scripts/power_links.gd").round_start(main)
	main.net = net     # (nothing here waits for a frame)
	var gate: Node = load("res://scripts/door_leaf.gd").find(self, stands.position)
	net.peers[8]["in_round"] = true
	net.peers[8]["pos"] = Vector3(24, 0, 27)
	wire.sender = 99
	net.swing_ask(gate.key())
	check(gate.way == 0, "a gate doesn't open for nobody")
	wire.sender = 8
	net.peers[8]["in_round"] = false
	net.swing_ask(gate.key())
	net.peers[8]["in_round"] = true
	net.peers[8]["pos"] = Vector3(24, 0, 31)
	net.swing_ask(gate.key())
	net.swing_ask(Vector3(NAN, 0, 0))
	net.swing_ask(Vector3(INF, 0, 26))
	check(gate.way == 0, "...nor for somebody who isn't in the round, or is 5 m away, or asks for nonsense")
	net.peers[8]["pos"] = Vector3(24, 0, 25)
	wire.sent.clear()
	net.swing_ask(gate.key())
	check(gate.way == 0 and wire.sent.filter(func(m): return m[1] == "swing_set").map(func(m): return m[0]) == [8], "...who walks into it is told at once")
	net.swing_ask(gate.key())
	gate._physics_process(0.2)
	var told: Array = wire.sent.filter(func(m): return m[1] == "swing_set")
	check(told.map(func(m): return m[0]).count(8) == 1 and told.size() == net._client_ids().size(), "...and all the others once, when they see them get there (%d)" % told.size())
	check(gate.way == -1, "...it opens away from where the HOST has them")
	check(told.all(func(m): return m[2].size() == 2 and m[2][0] == gate.key() and m[2][1] == -1), "...and everyone is told where it is and which way, and not who")
	wire.sent.clear()
	for i in 20:
		net.swing_ask(gate.key())
	check(wire.sent.is_empty(), "...asking again and again does nothing more")
	# their minion runs into it, and they are far off (Dec 27: the host looked for them there, and it stayed shut)
	gate.go(0, true)
	gate._due = []
	net.peers[8]["pos"] = Vector3(24, 0, 40)
	net.swing_ask(gate.key(), true)
	check(gate.way == 0 and gate._due.is_empty(), "a gate doesn't open for a minion that isn't there")
	net.minions[8] = {"pos": Vector3(24, 0, 31), "eid": 80}
	net.swing_ask(gate.key(), true)
	check(gate.way == 0 and gate._due.is_empty(), "...nor for one that is 5 m away")
	net.minions[8]["pos"] = Vector3(24, 0, 27)
	net.swing_ask(gate.key())
	check(gate.way == 0 and gate._due.is_empty(), "...nor for whoever sent it out, who is 14 m away")
	net.swing_ask(gate.key(), true)
	gate._physics_process(0.2)
	check(gate.way == 1, "...but for one that runs into it, away from where the host has the minion")
	net.minions.erase(8)
	main.net = null
	stands.free()
	# claims of a hit
	wire.sender = 2
	net.looked = 0
	for i in 300:
		net.c_hit_claim(i, 77, Vector3.ZERO)
	check(net.looked == NetGame.CLAIMS_A_SECOND, "300 claims of a hit at once: the host looks at %d" % net.looked)
	net.clock += 1.1
	net.c_hit_claim(1, 77, Vector3.ZERO)
	check(net.looked == NetGame.CLAIMS_A_SECOND + 1 and net.cheat_log.is_empty(), "...and at the next one a second later, and calls nobody a cheat")
	# names
	net.peers[2]["name"] = "Ben"
	check(net._clean_name("ben") == "ben2" and net._clean_name("BEN") == "BEN2" and net._clean_name("Benny") == "Benny", "no two names that differ only by their capitals")


class Seen extends StaticBody3D:   # (somebody as the host sees them)
	var eid := 0


# A plate answers whoever steps on it as late as the others see them get there, and a prop knocked onto it at once (Dec 24):
# both as they are seen to touch it. A lever at once.
func _plates() -> void:
	const Power = preload("res://scripts/power_links.gd")
	const Triggers = preload("res://scripts/power_triggers.gd")
	var wire := Wire.new()
	_ten(wire)
	main.net = net
	var was := [main.mode, main.state, Power.links]
	main.mode = "online"
	main.state = main.State.HUNTING
	var plate: Node3D = Triggers.make("power_plate_modern")
	var lever: Node3D = Triggers.make("power_lever_floor_modern")
	for tr in [plate, lever]:
		tr.link = 1
		main.add_child(tr)
	plate.position = Vector3(24, 0, 30)
	lever.position = Vector3(24, 0, 34)
	Power.links = {1: {"count": 0, "triggers": [plate, lever], "targets": []}}
	var told := func() -> Array: return wire.sent.filter(func(m): return m[1] == "s_power")
	net.peers[8]["pos"] = Vector3(24, 0, 34)
	wire.sender = 8
	wire.sent.clear()
	net.c_power(lever.key())
	check(told.call().size() == net._client_ids().size() and Power.links[1]["count"] == 1, "a lever: everyone is told at once")
	net.clock += 1.0
	for i in 3:   # (the standstill of building all this is over)
		await process_frame
	net.peers[8]["pos"] = Vector3(24, 0, 30)
	wire.sent.clear()
	net.c_power(plate.key())
	var early: int = told.call().size()
	# (by the clock the wait itself goes by, that of the drawn frames. Physics steps say nothing without --fixed-fps: building the
	# plate stands the game still, and eight of them then ran in one frame: "0.15 s", on any PC. Dec 25)
	var late := 0.0
	while told.call().is_empty() and late < 1.0:
		await process_frame
		late += root.get_process_delta_time()
	check(early == 0 and told.call().size() == net._client_ids().size() and absf(late - load("res://scripts/remote_player.gd").INTERP_DELAY) < 0.04, "a plate somebody steps on: as late as they are seen there (%.2f s)" % late)
	check(told.call().all(func(m): return m[2].size() == 4 and m[2].slice(0, 3) == [1, 2, plate.key()] and m[2][3] is float), "...and nobody is told who (%s)" % [told.call()[0][2] if not told.call().is_empty() else null])
	net.clock += 1.0
	wire.sent.clear()
	net.prop_on_plate(plate)
	check(told.call().size() == net._client_ids().size() and told.call()[0][2].slice(0, 3) == [1, 3, plate.key()] and told.call()[0][2].size() == 4, "a prop knocked onto it: at once, and told the very same way")
	# (a decoy: Dec 27. A guest's the host sees as late as everybody does, his own he sees at once)
	net.clock += 1.0
	wire.sent.clear()
	net.prop_on_plate(plate, true)
	early = told.call().size()
	late = 0.0
	while told.call().is_empty() and late < 1.0:
		await process_frame
		late += root.get_process_delta_time()
	check(early == 0 and told.call().size() == net._client_ids().size() and absf(late - load("res://scripts/remote_player.gd").INTERP_DELAY) < 0.04, "the host's own decoy on it: as late as it is seen there (%.2f s)" % late)
	var seen := Seen.new()
	main.add_child(seen)
	net.minions[8] = {"eid": net._new_eid(), "pos": Vector3(24, 0, 30), "yaw": 0.0, "form": "crate", "hp": 100.0, "until": INF, "last_time": net.clock}
	for who: Array in [[net.minions[8]["eid"], true, "a guest's decoy on it: at once"], [net.peers[8]["eid"], false, "a guest himself: nothing, till his own game says so"]]:
		net.clock += 1.0
		plate._steps.clear()
		plate.set_meta("used_at", -100.0)
		seen.eid = who[0]
		wire.sent.clear()
		Power.plate_touched(plate, seen, true)
		check(told.call().size() == (net._client_ids().size() if who[1] else 0), who[2])
	net.minions.erase(8)
	seen.free()
	net.clock += 1.0
	net.peers[8]["pos"] = Vector3(24, 0, 12)
	wire.sent.clear()
	net.c_power(plate.key())
	for i in 15:
		await physics_frame
	check(told.call().is_empty(), "somebody 18 m off sets nothing off")
	Power.links = was[2]
	main.mode = was[0]
	main.state = was[1]
	main.net = null
	plate.free()
	lever.free()


func _shrine() -> void:
	var wire := Wire.new()
	_ten(wire)
	var was: Vector3 = main.SHRINE_POS
	main.SHRINE_POS = Vector3(0, 0, -20)
	main.net = net     # (nothing here waits for a frame)
	var rec: Dictionary = net.peers[5]
	wire.sender = 5
	var stand := func(z: float, form := "") -> void:
		net._place(rec, Vector3(0, 0, z))
		net.clock += 0.1
		net.c_state(Vector3(0, 0, z), 0.0, form, false)
	var swap := func(skills: Array) -> bool:
		net.cheat_log.clear()
		net.c_shrine_swap(skills)
		return rec["loadout"]["demon"] == skills
	stand.call(-19.0)
	check(not swap.call(["fire", "fly"]) and net.cheat_log.size() == 1, "a swap at the shrine without opening it: refused")
	net.c_shrine_open()
	net.clock += 1.0
	check(not swap.call(["fire", "fly"]), "...and one after a second")
	net.clock += 2.0
	check(swap.call(["fire", "fly"]) and net.cheat_log.is_empty(), "...one after three goes through %s" % [net.cheat_log])
	check(not swap.call(["possess", "fly"]), "...once")
	stand.call(-17.0)            # (what the host knows is a moment old: a step outside)
	net.c_shrine_open()
	stand.call(-18.5)
	net.clock += 60.0
	check(swap.call(["possess", "fly"]) and net.cheat_log.is_empty(), "opened with the last step still on its way, a minute spent choosing: fine %s" % [net.cheat_log])
	net.c_shrine_open()
	net.clock += 3.0
	stand.call(0.0)
	stand.call(-19.0)
	check(not swap.call(["fire", "fly"]), "opened, gone off and back: starts over")
	net.clock += 3.0
	net.c_shrine_open()
	net.clock += 3.0
	net._reset_round_mirrors(rec)
	check(not swap.call(["fire", "fly"]), "...and so it does in a new round")
	net.c_shrine_open()
	net.clock += 3.0
	stand.call(-19.0, "crate")
	check(not swap.call(["fire", "fly"]), "no swap as a prop")
	stand.call(-19.0)
	net.clock += 5.0
	wire.sent.clear()
	for i in 100:
		net.clock += 0.01
		net.c_shrine_open()
	var flares: int = wire.sent.filter(func(m): return m[0] == 2 and m[1] == "s_fx").size()
	check(flares >= 1 and flares <= 2, "a hundred times opened in a second: it flares %d time(s) for the others" % flares)
	main.net = null
	main.SHRINE_POS = was


# ---- Building together: many edits at once ----

class Ed extends RefCounted:
	var map := {"pieces": []}
	func index_of(id: String) -> int:
		for i in map["pieces"].size():
			if map["pieces"][i]["id"] == id:
				return i
		return -1


func _building() -> void:
	var wire := Wire.new()
	_ten(wire)
	net.phase = "building"
	for size: Array in [[2500, 200, "2,500 pieces moved at once"], [900, 900, "900 with a lot to say each"]]:
		var ops := []
		for i in size[0]:
			ops.append({"o": "put", "id": "p%d" % i, "p": {"id": "p%d" % i, "text": "x".repeat(size[1])}})
		wire.sent.clear()
		net.build_send_ops(ops)
		var got: Array = wire.sent.filter(func(m): return m[0] == 2 and m[1] == "s_build_ops").map(func(m): return m[2][0])
		var all := []
		for text in got:
			all.append_array(JSON.parse_string(text))
		check(all == ops and got.all(func(text): return text.length() <= NetGame.BUILD_MAX_TEXT and JSON.parse_string(text).size() <= NetGame.BUILD_MAX_OPS),
				"%s by the host: %d messages, none too big for the relay, and all of it arrives in order" % [size[2], got.size()])
	# one too big all the same: they hear how things stand
	var ed := Ed.new()
	ed.map["pieces"] = [{"id": "p0", "pos": [1, 2, 3]}]
	var kept = main.editor
	main.editor = ed
	wire.sender = 3
	wire.sent.clear()
	net.build_can[3] = true
	net.c_build_ops(JSON.stringify([{"o": "put", "id": "p0", "p": {"text": "x".repeat(210000)}}, {"o": "put", "id": "p9", "p": {}}]))
	main.editor = kept
	var back: Array = wire.sent.filter(func(m): return m[0] == 3 and m[1] == "s_build_ops")
	check(back.size() == 1 and JSON.parse_string(back[0][2][0]).size() == 2, "a message too long for the host gets an answer, not silence")
	net.phase = "hunting"


# Dec 26: a player whose game hung hung in the air for 43 s, a target nobody was behind. After QUIET_FOR they are on the
# ground, after LET_GO_AFTER the round goes on without them, and their place is kept.
func _gone_silent() -> void:
	var wire := Wire.new()
	set_multiplayer(wire, net.get_path())
	var up := Vector3(5, 8, 5)
	for w: Array in [["angel", "", "an angel"], ["demon", "crate", "a demon hidden as a crate"]]:
		var rec := up_there(w[0], up, w[1])
		rec["secret"] = "ab" + str(w[0]).md5_text()
		net.peers = {7: rec}
		rec["heard_at"] = net.clock
		rec["last_time"] = net.clock
		net.clock += net.QUIET_FOR - 0.5
		net._ticked_at = net.clock
		net._tick_silent()
		check(rec["pos"].is_equal_approx(up), "%s silent for %.1f s stays where they were" % [w[2], net.QUIET_FOR - 0.5])
		net.clock += 1.0
		net._ticked_at = net.clock
		net._tick_silent()
		var told: Array = wire.sent.filter(func(m): return m[0] == 7 and m[1] == "s_correct")
		check(absf(rec["pos"].y) < 0.1 and told.size() == 1, "...after %.1f s they stand on the ground, and their game is told (y %.2f, told %d)" % [net.QUIET_FOR + 0.5, rec["pos"].y, told.size()])
		# (awake again: they go on from there)
		rec["heard_at"] = net.clock
		var at: Vector3 = rec["pos"]
		for i in 30:
			net.clock += 1.0 / RATE
			rec["heard_at"] = net.clock
			at += Vector3(5.0 / RATE, 0, 0)
			wire.sender = 7
			net.c_state(at, 0.0, w[1], false)
		net._ticked_at = net.clock
		net._tick_silent()
		check(rec["pos"].distance_to(at) < 0.01 and not rec.has("let_go"), "...and awake again they play on")
		# (and this time for good)
		wire.sent.clear()
		net.clock += net.LET_GO_AFTER + 0.5
		net._ticked_at = net.clock
		net._tick_silent()
		var out: Array = wire.sent.filter(func(m): return m[1] == "s_kicked" and m[2][0] == net.LET_GO)
		check(out.size() == 1 and not net.peers.has(7) and net._how_gone(rec, "removed") == "lost", "...%.1f s silent and the round goes on without them, as if their line was lost" % (net.LET_GO_AFTER + 0.5))
		wire.sent.clear()
	# a big map, still being built: never
	var busy := up_there("angel", up)
	net.peers = {7: busy}
	busy["loading"] = true
	busy["heard_at"] = net.clock
	busy["last_time"] = net.clock
	net.clock += 60.0
	net._ticked_at = net.clock
	net._tick_silent()
	check(not busy.has("let_go") and wire.sent.is_empty(), "somebody still building the map is waited for")
	wire.sender = 0
	net.peers = {}
	set_multiplayer(null, net.get_path())


# An alarm cherub floating between them is no wall: it is never quite in the same place on two screens.
func _past_a_cherub() -> void:
	for i in 2:   # (those who went silent are still at the map's middle, for the engine, till it has gone on a step)
		await physics_frame
	var entry := {"origin": Vector3(0, 1.2, 10), "vel": Vector3(0, 0, -20), "g": 0.0}
	check(net._path_clear(entry, 0.8, 0, 0), "nothing in the way of a throw")
	var c = load("res://scripts/cherub.gd").new()
	c.cherub_id = 99
	main.add_child(c)
	c.launch(Vector3(0, 0.9, 2), Vector3.ZERO)
	main.cherubs[99] = c
	c.set_physics_process(false)
	await physics_frame
	await physics_frame
	var ray: Dictionary = main._ray(Vector3(0, 1.2, 10), Vector3(0, 1.2, -6), [])
	check(not ray.is_empty() and ray["collider"] == c, "(the cherub is right in its path)")
	check(net._path_clear(entry, 0.8, 0, 0), "an alarm cherub in its path is no wall")
	var b := block(Vector3(0, 1, 0), Vector3(4, 3, 0.3))
	await physics_frame
	await physics_frame
	check(not net._path_clear(entry, 0.8, 0, 0), "...a wall still is")
	b.free()
	main.cherubs.erase(99)
	c.free()
