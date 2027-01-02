# An angel on top of a prop that is a demon goes along when it does, flying too (prop_riding.gd): on a guest's screen and on the host's own; scraped off by
# what is in the way; not taken along by one that is only shoved; the demon isn't held down by it; everybody else is told and draws them there; and
# the host lets a rider be where that prop was, and nobody else.
#   godot --headless -s res://tests/test_prop_riding.gd   (by the real clock: no --fixed-fps)
extends "res://tests/test_cheaters.gd"

const PropRiding = preload("res://scripts/prop_riding.gd")
const RemotePlayer = preload("res://scripts/remote_player.gd")
const FORM := "crate"

var tick := 0


func _run() -> void:
	for i in 5:
		await physics_frame
	main.load_map(MapData.clean({"size": 80, "ceiling": 60, "random_props": 0, "pieces": []}))
	for i in 5:
		await physics_frame
	main.role = "angel"
	main.start_practice()
	await physics_frame
	check(PropLib.TYPES.has(FORM), "there is a %s" % FORM)
	for snap in [false, true]:
		await _rides(snap)
	await _carries()
	await _hosted()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func copy(at: Vector3, snap: bool, form := FORM, who := "demon", eid := 70) -> RemotePlayer:
	var r := RemotePlayer.new()
	r.eid = eid
	r.snap = snap
	main.add_child(r)
	r.apply_state(at, 0.0, form, who, NetGame.tick_time())
	return r


# So many seconds of it going so fast, told 30 times a second. Gives how far off its back we ever were, and how far down we hung behind.
func go(r: RemotePlayer, v: Vector3, secs: float, turn := 0.0) -> float:
	var worst := 0.0
	var at: Vector3 = r._target_pos
	var yaw: float = r._target_yaw
	for i in int(secs * 60.0):
		at += v / 60.0
		yaw += turn / 60.0
		if i % 2 == 1:
			r.apply_state(at, yaw, r.form, r.role, NetGame.tick_time())
		await physics_frame
		await process_frame
		if main.player.prop_ride.on != null:
			worst = maxf(worst, absf(main.player.global_position.y - r.drawn_now().origin.y - PropLib.height(FORM)))
		else:
			worst = 99.0
	return worst


func _rides(snap: bool) -> void:
	var where := "on the host's own screen" if snap else "on a guest's"
	var p: CharacterBody3D = main.player
	var r := copy(Vector3(5, 0, 5), snap)
	for i in 20:
		await physics_frame
	p.global_position = Vector3(5.05, PropLib.height(FORM) + 0.3, 5)
	p.velocity = Vector3.ZERO
	p.test_input = {"dir": Vector2.ZERO, "run": false, "sneak": false, "jump": false, "fly": false, "shoot": false}
	for i in 40:
		await physics_frame
	var stood := p.global_position
	check(p.is_on_floor() and absf(stood.y - PropLib.height(FORM)) < 0.03 and Vector2(stood.x - 5.05, stood.z - 5.0).length() < 0.01, "%s: it stands on the crate as on a real one" % where)
	var off: float = await go(r, Vector3(8, 0, 0), 1.5)
	check(off < 0.06 and p.global_position.x > 14.0, "...goes along when it runs (%.1f m, never more than %.2f off its top)" % [p.global_position.x - 5.0, off])
	off = await go(r, Vector3(-3, 6, 2), 1.5)
	check(off < 0.2 and p.global_position.y > 8.0, "...up into the air (%.1f m up, %.2f)" % [p.global_position.y, off])
	off = await go(r, Vector3(-6, -3, 0), 1.0, 2.0)
	check(off < 0.25, "...round and down again (%.2f)" % off)
	for i in 30:
		await physics_frame
	p.test_input["jump"] = true
	for i in 12:
		await physics_frame
	p.test_input["jump"] = false
	check(p.prop_ride.on == null and p.global_position.y > r.global_position.y + PropLib.height(FORM) + 0.3, "...and jumps off it")
	for i in 90:
		await physics_frame
	# a low roof over the way
	r.queue_free()
	r = copy(Vector3(0, 0, 20), snap)
	var beam := block(Vector3(6, 2.2, 20), Vector3(1, 1.0, 6))
	for i in 20:
		await physics_frame
	p.global_position = Vector3(0, PropLib.height(FORM) + 0.1, 20)
	p.velocity = Vector3.ZERO
	for i in 20:
		await physics_frame
	check(p.prop_ride.on == r, "...on it again (%s, %s, floor %s)" % [p.global_position, r.global_position, p.is_on_floor()])
	await go(r, Vector3(8, 0, 0), 1.5)
	check(p.prop_ride.on == null and p.global_position.x < 6.0 and r.global_position.x > 9.0, "...a beam takes it off its back (%.1f, the crate is at %.1f)" % [p.global_position.x, r.global_position.x])
	check(not p._in_something() if p.has_method("_in_something") else true, "...and it is clear")
	beam.free()
	# shoved, not going by itself
	r.queue_free()
	r = copy(Vector3(0, 0, 20), snap)
	for i in 20:
		await physics_frame
	p.global_position = Vector3(0, PropLib.height(FORM) + 0.1, 20)
	for i in 20:
		await physics_frame
	check(PropRiding.ridable(r), "...that could be ridden")
	r._going = RefCounted.new()
	check(not PropRiding.ridable(r), "...not while it is being shoved about: a real one slides from under you")
	r._going = null
	# changes back
	r.apply_state(r.global_position, 0.0, "", "demon", NetGame.tick_time())
	for i in 3:
		await physics_frame
	check(p.prop_ride.on == null and p.prop_ride.said() == null, "...the demon is itself again: no ride")
	r.queue_free()
	p.test_input = {}
	check(p.collision_mask & PropRiding.LAYER == 0 and main.find_children("RideStand*", "", true, false).filter(func(n): return not n.is_queued_for_deletion()).is_empty(), "...and nothing is left of it")
	for i in 3:
		await physics_frame


# The other side: we are the crate, with an angel on our back.
class Table extends RefCounted:
	var main: Node
	var my_eid := 7
	var remotes := {}


func _carries() -> void:
	main.role = "demon"
	main.start_practice()
	var p: CharacterBody3D = main.player
	p.loadout["demon"] = ["possess", "fly"]
	p.become_possessed(FORM, Vector3(0, 0, -10), 0.0, -1)
	p.test_input = {"dir": Vector2.ZERO, "run": false, "sneak": false, "jump": false, "fly": false, "shoot": false}
	for i in 20:
		await physics_frame
	var table_ := Table.new()
	table_.main = main
	var a := copy(p.global_position + Vector3.UP * PropLib.height(FORM), false, "", "angel", 71)
	a.game = table_
	table_.remotes[71] = a
	a.rides([7, Vector3(0, PropLib.height(FORM), 0)])
	for i in 20:
		await physics_frame
	p.hatred = 100.0
	p.test_input["fly"] = true
	var worst := 0.0
	for i in 90:
		p.hatred = 100.0
		a.apply_state(p.global_position + Vector3.UP * (PropLib.height(FORM) - 0.8), 0.0, "", "angel", NetGame.tick_time())   # (what its own game says is always a little behind)
		await physics_frame
		await process_frame
		worst = maxf(worst, absf(a.global_position.y - p.drawn_now().origin.y - PropLib.height(FORM)))
	check(p.global_position.y > 5.0, "a demon with an angel on its back flies up as ever (%.1f m)" % p.global_position.y)
	check(worst < 0.4, "...and sees it up there (%.2f off at most)" % worst)
	p.test_input = {}
	a.rides([])
	check(a.ridden_on == null, "...until it is off")
	a.queue_free()
	for i in 5:
		await physics_frame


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
	var tall := PropLib.height(FORM)
	for late: float in [0.1, 0.5]:
		table(3, {3: "demon"})
		net.peers[3]["loadout"]["demon"] = ["possess", "fly"]
		net.peers[3]["form"] = FORM
		stand(3, Vector3(0, 0, 10))
		stand(2, Vector3(0, tall, 10))
		stand(4, Vector3(20, 0, 10))
		var eid: int = net.peers[3]["eid"]
		var way := []
		for i in int(4.0 * RATE):
			net.clock += 1.0 / RATE
			var s := i / RATE
			var at := Vector3(0, minf(s * 5.0, 8.0) if s < 3.0 else maxf(8.0 - (s - 3.0) * 6.0, 0.0), 10 - 9.0 * s)
			way.append(at)
			net.peers[3]["hatred"] = 100.0
			wire.sender = 3
			net.c_state(at, 0.0, FORM, s < 3.0)
			wire.sender = 2
			var then: Vector3 = way[maxi(i - int(late * RATE), 0)]
			net.c_state(then + Vector3.UP * tall, 0.0, "", false, false, Transform3D.IDENTITY, -1.0, -1.0, Vector2.ZERO, [eid, Vector3(0, tall, 0)])
		check(net.cheat_log.is_empty() and sent(2, "s_correct").is_empty(), "the host: a rider is where the prop was %.1f s ago, and that is fine %s" % [late, net.cheat_log.slice(0, 3)])
		check(net.peers[2]["pos"].distance_to(way[-1 - int(late * RATE)] + Vector3.UP * tall) < 0.1, "...and there the host has it")
		var row: Array = net._states_for(4).filter(func(r): return r[0] == net.peers[2]["eid"])[0]
		check(row[8] is Array and row[8][1] == eid, "...the others are told what it rides")
		check(net._states_for(4).any(func(r): return r[0] == eid and r[3] == FORM), "...which they have in front of them as what it is")
		net.peers[3]["vanish_until"] = net.clock + 5.0
		net._rides_one(net.peers[2], net.peers[2]["pos"], [eid, Vector3.ZERO], net.clock)
		check(net._look_of(net.peers[2]) == null, "...but nothing of one that is out of sight")
		net.peers[3]["vanish_until"] = 0.0
		# off it, and down
		net.cheat_log.clear()
		wire.sent.clear()
		var from: Vector3 = net.peers[2]["pos"]
		wire.sender = 2
		for i in 40:
			net.clock += 1.0 / RATE
			net.c_state(from + Vector3(5.0 * i / RATE, maxf(-4.9 * pow(i / RATE, 2.0), -from.y), 0), 0.0, "", false)
		check(net.cheat_log.is_empty(), "...off its back it is itself again %s" % [net.cheat_log.slice(0, 3)])
	# no faster round one than it goes itself: it stands still, they run to and fro over it, 2.4 m at a time
	for turns: bool in [false, true]:
		table(3, {3: "demon"})
		net.peers[3]["form"] = "wagon"
		stand(3, Vector3(-15, 0, -20))
		stand(2, Vector3(-15 + 1.2, 0.3, -20))
		var on_it := [net.peers[3]["eid"], Vector3(0, 0.3, 0)]
		var went := 0.0
		net.cheat_log.clear()
		for i in int(3.0 * RATE):
			net.clock += 1.0 / RATE
			# (round once in half a second, and who sits at its edge with it)
			var yaw: float = wrapf(i / RATE * TAU * 2.0, -PI, PI) if turns else 0.0
			wire.sender = 3
			net.c_state(Vector3(-15, 0, -20), yaw, "wagon", false)
			wire.sender = 2
			var was: Vector3 = net.peers[2]["valid_pos"]
			var off := Vector3(1.2, 0.3, 0).rotated(Vector3.UP, yaw) if turns else Vector3(1.2 if i % 2 == 0 else -1.2, 0.3, 0)
			net.c_state(Vector3(-15, 0, -20) + off, 0.0, "", false, false, Transform3D.IDENTITY, -1.0, -1.0, Vector2.ZERO, on_it)
			went += was.distance_to(net.peers[2]["valid_pos"])
		if turns:
			check(net.cheat_log.is_empty() and went > 35.0, "the host: one that whirls round takes them round with it (%.0f m) %s" % [went, net.cheat_log.slice(0, 3)])
		else:
			check(not net.cheat_log.is_empty() and went < 50.0, "...to and fro over one that stands still they are no faster than on the ground (%.0f m in 3 s)" % went)
	# and nothing is saved up on its back
	table(3, {3: "demon"})
	net.peers[3]["form"] = FORM
	stand(3, Vector3(-20, 0, -20))
	stand(2, Vector3(-20, tall, -20))
	for i in int(3.5 * RATE):
		net.clock += 1.0 / RATE
		wire.sender = 3
		net.c_state(Vector3(-20, 0, -20), 0.0, FORM, false)
		wire.sender = 2
		net.c_state(Vector3(-20, tall, -20), 0.0, "", false, false, Transform3D.IDENTITY, -1.0, -1.0, Vector2.ZERO, [net.peers[3]["eid"], Vector3(0, tall, 0)])
	net.clock += 1.0 / RATE
	net.c_state(Vector3(-5, 0, -20), 0.0, "", false)
	check(net.peers[2]["valid_pos"].x < -19.0, "...and off its back after a while nobody is 15 m away at once")
	# says so, but isn't
	for lie: Array in [["of one far away", Vector3(0, 0, -30)], ["of one it left behind", Vector3(0, 0, 10)]]:
		table(3, {3: "demon"})
		net.peers[3]["form"] = FORM
		stand(3, lie[1])
		stand(2, Vector3(0, 0, 10))
		var eid: int = net.peers[3]["eid"]
		for i in int(2.0 * RATE):
			net.clock += 1.0 / RATE
			wire.sender = 3
			net.c_state(lie[1], 0.0, FORM, false)
			wire.sender = 2
			net.c_state(net.peers[2]["valid_pos"] + Vector3(1.5, 0.3, 0), 0.0, "", false, false, Transform3D.IDENTITY, -1.0, -1.0, Vector2.ZERO, [eid, Vector3(0, tall, 0)])
		check(not net.cheat_log.is_empty() and net.peers[2]["pos"].distance_to(Vector3(0, 0, 10)) < 45.0 * 0.7, "a game that only says it rides, %s: the usual checks say no (%.0f m)" % [lie[0], net.peers[2]["pos"].distance_to(Vector3(0, 0, 10))])
	for junk in [null, 5, "x", [], [1], [1, 2], ["a", Vector3.ZERO], [1, Vector3(INF, 0, 0)], [1, Vector3(1e6, 0, 0)], [1, Vector3.ZERO, 3]]:
		if not PropRiding.clean(junk).is_empty():
			check(false, "junk is taken for a ride: %s" % [junk])
	check(PropRiding.clean([3, Vector3.ONE]) == [3, Vector3.ONE], "junk about rides is no ride")
	net.queue_free()
