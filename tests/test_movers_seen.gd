# How the others see somebody who rides the conveyor belt, the big wheel (Dec 25), the carousel or the merry-go-round (Dec 26). Run (NOT with --fixed-fps: other players are drawn by the
# real clock):
#   godot --headless -s res://tests/test_movers_seen.gd
# The goods go by the clock, a player by word of them that is a tenth of a second old and more: here the real player rides beside the real
# goods, a host hears of it, passes it on, and two games draw it, one on a good line and one on a bad one. All of it in one world, picture by
# picture: they are to be drawn where they are among the goods, held up where a real one is, and the host's own copy of them, which hits are
# judged on, with them.
extends SceneTree

const ORG := Vector3(4, 0, 6)   # (the middle of a ride, on a bare map)
const MapData = preload("res://scripts/map_data.gd")
const Rides = preload("res://scripts/rides.gd")
const Belt = preload("res://scripts/conveyor_belt.gd")
const Wheel = preload("res://scripts/big_wheel.gd")
const MerryGoRound = preload("res://scripts/merry_go_round.gd")
const RemotePlayer = preload("res://scripts/remote_player.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Bodies = preload("res://scripts/bodies.gd")
const NetGame = preload("res://scripts/net_game.gd")
const PLAYER := 3

var main: Node
var player
var failures := 0
var host: Node
var wire: Wire
var games := []        # [[a guest's game, [[when it hears, rows], ...], the line's quirks]]
var boxes := []
var before: Before
var after: After
var seen := Callable() # what is measured once everything is where it is drawn
var heard := Callable()   # ...and what before that, in each picture


# A host by a clock of the test's own.
class Clocked extends NetGame:
	var clock := 1000.0
	func now() -> float:
		return clock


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


# After everything else in each picture.
class Before extends Node:   # when each picture began
	var at := 0.0
	func _init() -> void:
		process_priority = -1000
	func _process(_delta: float) -> void:
		at = Time.get_ticks_usec() / 1000000.0


class After extends Node:
	var what := Callable()
	func _init() -> void:
		process_priority = 1000
	func _process(_delta: float) -> void:
		if what.is_valid():
			what.call()


func _initialize() -> void:
	seed(20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _here() -> float:
	return Time.get_ticks_usec() / 1000000.0


func ride(kind: String, at: Vector3) -> Node3D:
	var r: Node3D = load("res://scripts/hollow_buildings.gd").make(kind, 0)
	r.position = at
	main.world_root.add_child(r)
	return r


func box(c: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = s
	b.add_child(cs)
	main.world_root.add_child(b)
	b.global_position = c
	boxes.append(b)


func hatch(r: Node3D, x: float, wide: float, high: float) -> void:
	var top: float = r.path.top
	var c: Vector3 = r.global_position + Vector3(x, 0, r.path.bend)
	box(c + Vector3(0, 1.5, wide * 0.5 + 1.0), Vector3(0.2, 3.0, 2.0))
	box(c + Vector3(0, 1.5, -wide * 0.5 - 0.35), Vector3(0.2, 3.0, 0.7))
	box(c + Vector3(0, top + high + 0.6, 0), Vector3(0.2, 1.2, wide + 0.02))


func goods(kind: String, at: Transform3D) -> StaticBody3D:
	main._spawn_prop(kind, at.origin, at.basis.get_euler())
	return main.props[main.props.size() - 1]


func on_belt(r: Node3D, s: float, d := 0.0, turned := 0.0) -> Transform3D:
	return r._frame.global_transform * Transform3D(Basis(Vector3.UP, r.path.yaw(s) + turned), r.path.at(s, d, r.path.top))


func sd(r: Node3D, p: Vector3) -> Vector2:
	return r.path.along(r._frame.global_transform.affine_inverse() * p)


func ahead(r: Node3D, a: float, b: float) -> float:
	return wrapf(b - a, -r.path.loop() * 0.5, r.path.loop() * 0.5)


func clear_up(nodes: Array) -> void:
	seen = Callable()
	player.test_input = {}
	if player.possessed_type != "":
		player.unpossess()
	player.global_position = ORG + Vector3(0, 1, 18)
	for g in games:
		g[0]._clear_remotes()
		g[0].free()
	games = []
	if host != null:
		host._clear_remotes()
		host.free()
		host = null
	for n in nodes + boxes:
		if n.is_in_group("prop"):
			n.set_meta("moved_to", Vector3.ZERO)
			n.global_position = ORG + Vector3(0, 0, -400.0)
		else:
			n.free()
	boxes.clear()
	await physics_frame


func round_as(role: String) -> void:
	main.role = role
	main.start_practice()
	for i in 5:
		await physics_frame
	main.role = role
	main.start_round()   # (the hunt is on at once: Dec 25)
	for i in 6:
		await physics_frame
	main.time_left = 100000.0
	main.rescue_off = true
	main._belts_in = INF   # (nothing is shoved off here)
	player = main.player
	player.frozen = false


func be(kind: String, xf: Transform3D) -> void:
	player.global_position = ORG + Vector3(0, 25, 0)
	if kind != "":
		player.force_possess(kind)
		player.rotation.y = 0.0
		player.pivot.rotation.y = 0.0
		player.visual_root.rotation.y = xf.basis.get_euler().y
	player.velocity = Vector3.ZERO
	player.teleport_to(xf.origin)
	player.global_position = xf.origin


# A host who hears from the player, and two games that hear from it.
func watch(role: String) -> void:
	host = NetGame.new()
	host.main = main
	host.is_host = true
	host.phase = "hunting"
	host.any_copy = true
	host.auto_kick = false
	host.name = "Host"
	root.add_child(host)
	host.set_process(false)
	host.set_physics_process(false)
	wire = Wire.new()
	set_multiplayer(wire, host.get_path())
	host.peers = {1: host._new_record("Host"), 2: host._new_record("Watcher"), PLAYER: host._new_record("Rider")}
	for id in host.peers:
		var rec: Dictionary = host.peers[id]
		rec["role"] = role if id == PLAYER else "angel"
		host._new_body(rec)
		rec["in_round"] = true
		host._reset_round_mirrors(rec)
		host._place(rec, player.global_position if id == PLAYER else ORG + Vector3(id * 2.0, 0, 20))
		rec["grace_until"] = 0.0
		rec["moved_until"] = 0.0
	var body: Node3D = host._get_or_make_remote(host.peers[PLAYER]["eid"])
	body.snap = true
	body.collision_layer = 0
	body.add_collision_exception_with(player)   # (they are one and the same: only here do both stand in one world, one in the other)
	for quirks in [[0.06, 0.0, 0.0], [0.1, 0.08, 0.1]]:   # [s there, up to so much more, how many get lost]
		var g: Node = NetGame.new()
		g.main = main
		g.my_eid = host.peers[2]["eid"]
		games.append([g, [], quirks])


func drawn(n: int) -> Node3D:
	return games[n][0].remotes.get(host.peers[PLAYER]["eid"])


# The world goes on for `secs`: the player's word 30 times a second, the host's 20 times.
func go(secs: float) -> void:
	var till := _here() + secs
	var tick := 0
	while _here() < till:
		await physics_frame
		tick += 1
		if tick % 2 == 0:
			wire.sender = PLAYER
			host.c_state(player.global_position, player.shown_yaw(), player.possessed_type, player.flying, player.sneaking, player.prop_pose(), _here(), player.ride_at)
		if tick % 3 == 0:
			wire.sent.clear()
			host._relay_states()
			for m in wire.sent:
				if m[0] == 2 and m[1] == "s_states":
					for g in games:
						if randf() >= g[2][2]:
							g[1].append([_here() + g[2][0] + randf() * g[2][1], m[2][0]])
		for g in games:
			while not g[1].is_empty() and g[1][0][0] <= _here():
				g[0].s_states(g[1].pop_front()[1])
			for b in g[0].remotes.values():
				b.collision_layer = 0


func _run() -> void:
	before = Before.new()
	root.add_child(before)
	after = After.new()
	root.add_child(after)
	after.what = func() -> void:
		if seen.is_valid():
			seen.call()
	process_frame.connect(func() -> void:
		if heard.is_valid():
			heard.call())
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": []}))
	await round_as("demon")
	await _among_the_goods()
	await _held_up()
	await _comes_down()
	await _in_a_cabin()
	await _on_and_off("conveyor_belt")
	await _on_a_deck()
	await _on_and_off("merry_go_round")
	await _the_clock_put_right()
	await _rows()
	print("test_movers_seen: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


func _among_the_goods() -> void:
	for kind: String in ["crate", "bench"]:
		var r := ride("conveyor_belt", ORG)
		var s: float = sd(r, ORG + Vector3(0.5, 0, r.path.bend)).x
		var real := goods(kind, on_belt(r, s, 0.1, 0.4))
		for i in 8:
			await physics_frame
		be(kind, on_belt(r, sd(r, real.global_position).x - 2.2, 0.1, 0.4))
		player.visual_root.rotation.y = r.path.yaw(sd(r, player.global_position).x) + 0.4
		watch("demon")
		await go(1.0)
		var mine := sd(r, player.global_position)
		# (where the real one was when we last moved)
		var gap := ahead(r, sd(r, r._frame.global_transform * (r.path.place(r._riders[real.get_instance_id()][1], r.own(player.path_t)) as Transform3D).origin).x, mine.x)
		var off := [0.0, 0.0, 0.0]
		var turned := [0.0, 0.0, 0.0]
		var n := [0]
		var bad := [0]
		seen = func() -> void:
			var there := sd(r, real.global_position)
			n[0] += 1
			for k in 3:
				var b: Node3D = host.remotes[host.peers[PLAYER]["eid"]]
				var xf: Transform3D = b._visual.global_transform if k == 2 else drawn(k).global_transform
				var at := sd(r, xf.origin)
				var by := Vector2(ahead(r, there.x, at.x) - gap, at.y - mine.y).length()
				if by > 0.004:   # (this PC stood still between placing the one and the other: both look at the clock as their turn comes)
					bad[0] += 1
				off[k] = maxf(off[k], minf(by, 0.004) if by < 0.1 else by)
				turned[k] = maxf(turned[k], absf(wrapf(xf.basis.get_euler().y - r.path.yaw(at.x) - real.global_rotation.y + r.path.yaw(there.x), -PI, PI)))
		await go(8.0)
		seen = Callable()
		check(n[0] > 300 and bad[0] * 100 <= n[0] * 3 and off.max() <= 0.004 and turned.max() < 0.02, "a demon as a %s rides behind a real one, seen in %d pictures (%d as this PC hung): on a good line %.1f mm off, on a bad one %.1f, at the host's %.1f (turned %.1f deg)" % [kind, n[0], bad[0], off[0] * 1000.0, off[1] * 1000.0, off[2] * 1000.0, rad_to_deg(turned.max())])
		await clear_up([r, real])


# Somebody has just joined: their clock is half a second behind the host's, and then it is put right (rides.gd clock_measured). All that rides is
# further on in that picture, and a demon among the goods as they are, before and after.
func _the_clock_put_right() -> void:
	for kind: String in ["conveyor_belt", "merry_go_round"]:
		var r := ride(kind, ORG)
		var belt := kind == "conveyor_belt"
		var top: float = 0.0 if belt else r.path._deck[2]
		var real := goods("crate", on_belt(r, sd(r, ORG + Vector3(0.5, 0, r.path.bend)).x, 0.1) if belt else Transform3D(Basis(), ORG + Vector3(0.95, top, 0)))
		for i in 8:
			await physics_frame
		var turn: float = 0.0 if belt else r._spin.rotation.y
		be("crate", on_belt(r, sd(r, real.global_position).x - 2.2, 0.1) if belt else Transform3D(Basis(Vector3.UP, turn + PI), ORG + Vector3(0.95, top, 0).rotated(Vector3.UP, turn + PI)))
		watch("demon")
		await go(0.6)
		var b: Node3D = drawn(0)
		var solid := Rides.box_of("crate")
		var on := [Rides.aboard(self, Transform3D(Basis(Vector3.UP, player.shown_yaw()), player.global_position), solid[0], solid[1], player.path_t)]
		var placed := func(a: Array, t: float) -> Transform3D:
			a[1]["from"] = r.own(a[2])
			return r._frame.global_transform * r._place(a[1], r.own(t))
		# (from here on their game goes by a clock that is right, and we by ours)
		var between := func(p: Vector3, q: Vector3) -> Vector2:
			if belt:
				var at := sd(r, p)
				var there := sd(r, q)
				return Vector2(ahead(r, there.x, at.x), at.y - there.y)
			var inv: Transform3D = r._spin.global_transform.affine_inverse()
			var by: Vector3 = inv * p - inv * q
			return Vector2(by.x, by.z)
		var tick := [0]
		var theirs: float = b._snaps[-1][0] - _here() + 0.05   # (the clock the words so far were sent by)
		var hears := func(secs: float) -> void:
			var till := _here() + secs
			while _here() < till:
				await physics_frame
				tick[0] += 1
				if tick[0] % 3 == 0:
					var t := Rides.my_clock()
					var xf: Transform3D = placed.call(on[0], t)
					on[0] = Rides.aboard(self, xf, solid[0], solid[1], t)
					b.apply_state(xf.origin, xf.basis.get_euler().y, "crate", "demon", _here() + theirs, t)
		await hears.call(1.0)
		await process_frame
		var t := Rides.host_now()
		r._pose(t)
		var belongs: Vector2 = between.call((placed.call(on[0], t) as Transform3D).origin, (r._frame.global_transform * r._place(r._riders[real.get_instance_id()][1], r.own(t)) as Transform3D).origin)
		var n := [0, 0]
		var worst := [0.0, 0.0]   # [how far from its place among the goods, how far all of it went from one picture to the next]
		var last := [real.global_position]
		seen = func() -> void:
			var by: float = (between.call(b.global_position, real.global_position) as Vector2).distance_to(belongs)
			n[0] += 1
			if by > 0.004:   # (as this PC hung between placing the one and the other)
				n[1] += 1
			worst[0] = maxf(worst[0], minf(by, 0.004) if by < 0.03 else by)
			worst[1] = maxf(worst[1], real.global_position.distance_to(last[0]))
			last[0] = real.global_position
		t = Rides.my_clock()
		Rides.clock_starts(true)
		Rides.clock_measured(t - 0.9, t - 0.9, t)
		var behind := Rides.my_clock() - Rides.host_now()
		await hears.call(0.6)
		worst[1] = 0.0
		t = Rides.my_clock()
		Rides.clock_measured(t - 0.01, t - 0.005, t)
		var right := absf(Rides.my_clock() - Rides.host_now())
		await hears.call(1.0)
		seen = Callable()
		Rides.clock_starts(false)
		check(behind > 0.44 and right < 0.001 and worst[1] > 0.15 and n[0] > 60 and n[1] * 100 <= n[0] * 4 and worst[0] <= 0.004,
				"on the %s, as a late guest's clock is put right by %.2f s: all of it goes on by %.2f m at once, a demon as a crate stays where he is beside a real one (%.0f mm off, %d pictures, %d as this PC hung)" % [
				kind, behind, worst[1], worst[0] * 1000.0, n[0], n[1]])
		await clear_up([r, real])


func _held_up() -> void:
	var r := ride("conveyor_belt", ORG)
	hatch(r, 2.0, 1.2, 0.8)
	var s: float = sd(r, ORG + Vector3(0.0, 0, r.path.bend)).x
	var real := goods("crate", on_belt(r, s, 0.0))
	for i in 120:
		await physics_frame
	var stop := sd(r, real.global_position).x
	real.set_meta("moved_to", Vector3.ZERO)
	real.global_position = ORG + Vector3(0, 0, -400)
	be("crate", on_belt(r, stop - 2.0))
	watch("demon")
	var past := [-INF, -INF, -INF]
	seen = func() -> void:
		for k in 3:
			var b: Node3D = host.remotes[host.peers[PLAYER]["eid"]] if k == 2 else drawn(k)
			if b != null:
				past[k] = maxf(past[k], ahead(r, stop, sd(r, b.global_position).x))
	await go(3.5)
	check(past.max() < 0.006 and past.min() > -0.006, "held at a hatch, nobody sees them in the wall or short of it (%.1f, %.1f and %.1f mm from where a real one stands)" % [past[0] * 1000.0, past[1] * 1000.0, past[2] * 1000.0])
	check(host.cheat_log.is_empty(), "...and the host has nothing against it %s" % [host.cheat_log.slice(0, 2)])
	await clear_up([r])
	# in their own body: they stand there, on the others' screens too
	r = ride("conveyor_belt", ORG)
	hatch(r, 2.0, 1.2, 0.8)
	be("", on_belt(r, stop - 2.0))
	watch("demon")
	var legs := [0.0, 0.0]
	var looked := [0]
	seen = func() -> void:
		if player.ride_held > player.HELD_ON - 0.12 and player.ride_held < player.HELD_ON:
			looked[0] += 1
			for k in 2:
				legs[k] = maxf(legs[k], drawn(k)._visual._speed)
	await go(2.5)
	check(looked[0] > 3 and legs.max() < 0.3, "...in their own body they are seen standing there, not walking on the spot (%.2f and %.2f m/s)" % legs)
	await clear_up([r])


# What they stand on is shoved away: the others see them come down straight, as the real one does, and not taken along through the air.
func _comes_down() -> void:
	var r := ride("conveyor_belt", ORG)
	var s: float = sd(r, ORG + Vector3(-2.0, 0, r.path.bend)).x
	var on := Vector3.UP * PropLib.height("crate")
	var low := goods("crate", on_belt(r, s))
	var other := goods("crate", on_belt(r, s + 1.6))
	var real := goods("pot", on_belt(r, s + 1.6).translated(on))
	for i in 8:
		await physics_frame
	be("pot", Transform3D(low.global_transform.basis, low.global_position + on))
	watch("demon")
	await go(1.0)
	for c: Node3D in [low, other]:
		c.set_meta("moved_to", Vector3.ZERO)
		c.global_position = ORG + Vector3(0, 0, -400)
	main._fall_off(real)
	var from := sd(r, player.global_position).x
	var from_real := sd(r, real.global_position).x
	var fell := [0.0, 0.0, 0.0]     # how far along the belt they are drawn at most while they come down
	var n := [0, 0]
	seen = func() -> void:
		for k in 3:
			var at: Vector3 = real.global_position if k == 2 else drawn(k).global_position
			if at.y > r.global_position.y + r.path.top + 0.1 and at.y < r.global_position.y + r.path.top + on.y - 0.05:
				fell[k] = maxf(fell[k], absf(ahead(r, from_real if k == 2 else from, sd(r, at).x)))
				if k < 2:
					n[k] += 1
	await go(2.0)
	seen = Callable()
	var gap: float = ahead(r, from, from_real)
	var apart := []
	for k in 2:
		apart.append(absf(ahead(r, sd(r, drawn(k).global_position).x, sd(r, real.global_position).x) - gap))
	# (a few cm: the host may have sent on where they'd be by then, just before it heard that they fall)
	check(n.min() > 5 and fell[2] < 0.03 and maxf(fell[0], fell[1]) < 0.08 and apart.max() < 0.03,
			"the crate under them is shoved away: they are seen to come down %.0f and %.0f mm along the belt at most (a real one %.0f), and to ride on as far from that as before (%.0f and %.0f mm off)" % [fell[0] * 1000.0, fell[1] * 1000.0, fell[2] * 1000.0, apart[0] * 1000.0, apart[1] * 1000.0])
	await clear_up([r, low, other, real])


func _in_a_cabin() -> void:
	for kind: String in ["crate", ""]:
		var r := ride("big_wheel", ORG)
		await physics_frame
		var floor_at := func(i: int, t: float) -> Vector3: return r._frame.global_transform * (r.path.pin(i, r.own(t)) as Vector3) + Vector3.DOWN * Wheel.HANG
		var floor_of := func(i: int) -> Vector3: return floor_at.call(i, Rides.host_now())
		# (the cabin that goes up fastest just now)
		var cabin := 0
		for i in r.path.count:
			if (floor_of.call(i) as Vector3).x * signf((floor_of.call(0) as Vector3).x + 0.001) > (floor_of.call(cabin) as Vector3).x:
				cabin = i
		be(kind, Transform3D(Basis(), floor_of.call(cabin) + Vector3(0.1, 0.01, 0)))
		watch("demon")
		await go(0.8)
		var at: Vector3 = player.global_position - floor_at.call(cabin, player.path_t)
		var off := [0.0, 0.0]
		var held := [0, 0]
		seen = func() -> void:
			for k in 2:
				# (less what the cabin does between their turn in this picture and ours: a busy PC takes its time)
				off[k] = maxf(off[k], (drawn(k).global_position - floor_of.call(cabin)).distance_to(at) - Wheel.RIM_SPEED * (_here() - before.at))
		heard = func() -> void:   # (as it hears from them: between the physics step and the picture)
			held[1] += 1
			held[0] += 1 if NetGame._held_up(host.remotes[host.peers[PLAYER]["eid"]]) else 0
		await go(4.0)
		seen = Callable()
		heard = Callable()
		check(off.max() < 0.012, "in a cabin of the wheel %s is drawn standing on its floor (%.0f mm off it at most)" % ["a demon as a crate" if kind != "" else "one in their own body", off.max() * 1000.0])
		# (its own pictures may put the cabin's floor a hair higher than the last physics step had it: asked once in a blue moon)
		check(held[1] > 100 and held[0] >= held[1] * 0.97, "...and to the host they stand on something (%d of %d)" % held)
		check(host.cheat_log.is_empty(), "...who has nothing against it %s" % [host.cheat_log.slice(0, 2)])
		await clear_up([r])


# Round with a deck, beside a real crate that stands on it: each of them stays at its place of the deck, on every screen.
func _on_a_deck() -> void:
	for how: Array in [["carousel", "crate"], ["carousel", ""], ["merry_go_round", "crate"], ["merry_go_round", ""]]:
		var kind: String = how[0]
		var r := ride(kind, ORG)
		var out := 2.66 if kind == "carousel" else 0.95   # (clear of the figures as they come down)
		var top: float = r.path._deck[2]
		# (at an angle where neither meets a figure)
		var spot := func(a: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, a), ORG + Vector3(out, top, 0).rotated(Vector3.UP, a))
		var real := goods("crate", spot.call(-0.26))
		for i in 8:
			await physics_frame
		var turn: float = r._spin.rotation.y
		be(how[1], spot.call(turn + (0.26 if kind == "carousel" else PI)))
		watch("demon")
		await go(1.0)
		var inv: Transform3D = r._frame.global_transform.affine_inverse()
		var mine: Vector3 = r.path._on_deck(inv * player.global_position, -1, r.own(player.path_t))   # (when we last moved)
		var on_it := func(p: Vector3) -> Vector3: return r._spin.global_transform.affine_inverse() * p
		var crate_at: Vector3 = on_it.call(real.global_position)
		var off := [0.0, 0.0, 0.0, 0.0]
		var n := [0]
		var bad := [0]
		var round_it := [0.0, r._spin.rotation.y]
		seen = func() -> void:
			n[0] += 1
			round_it[0] += absf(wrapf(r._spin.rotation.y - round_it[1], -PI, PI))
			round_it[1] = r._spin.rotation.y
			for k in 4:
				var b: Node3D = real if k == 3 else drawn(k) if k < 2 else host.remotes[host.peers[PLAYER]["eid"]]._visual
				var by: float = (on_it.call(b.global_position) as Vector3).distance_to(crate_at if k == 3 else mine)
				if by > 0.004:   # (as this PC hung between placing the one and the other)
					bad[0] += 1
				off[k] = maxf(off[k], minf(by, 0.004) if by < 0.1 else by)
		await go(5.0)
		seen = Callable()
		check(n[0] > 200 and bad[0] * 100 <= n[0] * 3 and off.max() <= 0.004 and round_it[0] > 1.0, "%s, %s: seen in %d pictures as it turns by %.1f rad (%d as this PC hung), at one place of the deck on a good line (%.1f mm off), on a bad one (%.1f) and at the host's (%.1f), as the real crate is (%.1f)" % [
				kind, "a demon as a crate" if how[1] != "" else "one in their own body", n[0], round_it[0], bad[0], off[0] * 1000.0, off[1] * 1000.0, off[2] * 1000.0, off[3] * 1000.0])
		check(host.cheat_log.is_empty(), "...and the host has nothing against it %s" % [host.cheat_log.slice(0, 2)])
		await clear_up([r, real])


# Stepping onto it and off it, no picture jumps.
func _on_and_off(kind: String) -> void:
	var r := ride(kind, ORG)
	await physics_frame
	if kind == "conveyor_belt":
		be("", on_belt(r, sd(r, ORG + Vector3(-2.0, 0, r.path.bend)).x))
	else:
		be("", Transform3D(Basis(), ORG + Vector3(-0.4, MerryGoRound.TOP + 0.01, 0.85)))
	player.rotation.y = 0.0
	watch("demon")
	await go(1.0)
	var was := {}
	var jump := [0.0]
	seen = func() -> void:
		var p := drawn(0).global_position   # (on a bad line anybody jumps now and then)
		if not was.is_empty():
			# (from one picture to the next no faster than a sprint, the belt and the way back from where it had them)
			# (a picture shows them as far on as the last one took, by remote_player.gd's own even clock: Dec 26)
			var dt := maxf(maxf(_here() - float(was["t"]), RemotePlayer._moment - float(was["moment"])), 0.004)
			jump[0] = maxf(jump[0], (Vector2(p.x - was["p"].x, p.z - was["p"].z).length() - 9.5 * dt))
		was["p"] = p
		was["t"] = _here()
		was["moment"] = RemotePlayer._moment
	player.test_input = {"dir": Vector2(0, 1)}   # (backwards: off it, toward the open side)
	await go(1.0)
	player.test_input = {}
	await go(1.2)
	check(r.part_at(player.global_position, Rides.host_now()) < -1 and jump[0] < 0.05, "somebody who walks off the %s is seen to, without a jump (%.0f mm)" % ["belt" if kind == "conveyor_belt" else "merry-go-round", jump[0] * 1000.0])
	var gap := 0.0
	for k in 2:
		gap = maxf(gap, drawn(k).global_position.distance_to(player.global_position))
	check(gap < 0.02, "...and beside it is drawn where they stand (%.0f mm off)" % (gap * 1000.0))
	await clear_up([r])


# What a row says of whoever rides: nothing about their clock.
func _rows() -> void:
	var r := ride("conveyor_belt", ORG)
	host = Clocked.new()
	host.main = main
	host.is_host = true
	host.phase = "hunting"
	host.name = "Host"
	root.add_child(host)
	host.set_process(false)
	host.set_physics_process(false)
	wire = Wire.new()
	set_multiplayer(wire, host.get_path())
	host.peers = {1: host._new_record("Host"), 2: host._new_record("Watcher"), 3: host._new_record("Rider"), 4: host._new_record("Another"), 5: host._new_record("On the floor")}
	Rides.preview_time = Rides.host_now()
	var now := Rides.host_now()
	for id in host.peers:
		var rec: Dictionary = host.peers[id]
		rec["role"] = "angel" if id < 3 else "demon"
		host._new_body(rec)
		rec["in_round"] = true
		host._reset_round_mirrors(rec)
		host._place(rec, on_belt(r, id * 1.5 - 1.0).origin if id in [3, 4] else ORG + Vector3(id * 2.0, 0, 20))
		if id > 2:
			rec["form"] = "pot"
	host.peers[3]["ride_at"] = now - 0.03
	host.peers[4]["ride_at"] = now - 0.33
	var rows := {}
	for st: Array in host._states_for(2):
		for id in host.peers:
			if host.peers[id]["eid"] == st[0]:
				rows[id] = st
	check(rows[3].size() == 11 and rows[4].size() == 11 and rows[3][10] == rows[4][10] and rows[3][10] == now, "two who ride, and say so by clocks a third of a second apart, are both told of by the host's moment")
	check(absf(ahead(r, 3.5, sd(r, rows[3][1]).x) - 0.03 * Belt.SPEED) < 0.001 and absf(ahead(r, 5.0, sd(r, rows[4][1]).x) - 0.33 * Belt.SPEED) < 0.001, "...and are where the belt has them by then")
	check(rows[5].size() == 10 and rows[1].size() == 10, "...a row about anybody else is as it was")
	# a decoy's row is made as a player's is, and what its owner's game says of it is judged as strictly
	var types: Array = PropLib.type_names()
	host.minion_spawned(4, host.peers[4]["pos"], -1)
	var m: Dictionary = host.minions[4]
	m["form"] = "pot"
	var word := func(p: Vector3, at: float) -> void:
		wire.sender = 4
		host.callv("c_minion_state", [p, 0.3, _here(), at].slice(0, 4 if m.has("ride_at") else 3))
	host.clock += 0.2
	word.call(on_belt(r, 5.2).origin, now - 0.05)
	var its := func() -> Array: return host._states_for(2).filter(func(st: Array) -> bool: return st[0] == m["eid"])[0]
	var row: Array = its.call()
	check(row.size() == 11 and row.map(func(v) -> int: return typeof(v)) == rows[4].map(func(v) -> int: return typeof(v)) and row[10] == now
			and absf(ahead(r, 5.2, sd(r, row[1]).x) - 0.05 * Belt.SPEED) < 0.001, "a decoy that rides is told of just as a player who does (%d and %d entries)" % [row.size(), rows[4].size()])
	# (its owner's game says it runs along the belt, a little faster than it can: with the belt's own speed and no more)
	var ran := []
	for along: bool in [true, false]:
		var pos: Vector3 = on_belt(r, 5.2).origin if along else ORG + Vector3(-12, 0, 14)
		m["pos"] = pos
		m.erase("room")
		m.erase("room_at")
		m.erase("room_held_until")   # (nor what the word a moment ago, after 0.2 s of silence, is still good for)
		var from: Vector3 = pos
		var s := 5.2
		for i in 90:
			host.clock += 1.0 / 30.0
			s = wrapf(s + 0.8, 0.0, r.path.loop())
			var to: Vector3 = on_belt(r, s).origin if along else from + Vector3(0.8, 0, 0)
			var was: Vector3 = m["pos"]
			word.call(to, now)
			if m["pos"] == was:
				s = wrapf(s - 0.8, 0.0, r.path.loop())
			else:
				from = m["pos"]
				ran.append([along, 0.8])
	var far := [0.0, 0.0]
	for l: Array in ran:
		far[0 if l[0] else 1] += l[1]
	check(absf(far[0] - far[1] - (3.0 + host.ROOM_FOR) * Belt.SPEED) < 0.85 and far[1] > 5.0, "...on the belt the host lets it go as much faster as the belt goes, and no more (%.1f m in 3 s, %.1f m on the floor)" % far)
	# held at a hatch: the host has it pushed off by its owner's game, and a player as well (it asks for every belt and wheel of the map in turn)
	hatch(r, 2.0, 0.3, 0.2)
	var w := ride("big_wheel", ORG + Vector3(0, 0, -16))
	await physics_frame
	await physics_frame
	r.path.forget_walls()
	var there := on_belt(r, sd(r, ORG + Vector3(2.0 - 0.1 - PropLib.dims("pot").x * 0.5 - 0.01, 0, r.path.bend)).x)
	var them: Dictionary = host.peers[3]
	host._get_or_make_remote(them["eid"])
	for rec: Dictionary in [m, them]:
		rec["pos"] = there.origin
		rec["yaw"] = there.basis.get_euler().y
		rec["ride_at"] = Rides.host_now()
	for ask in [r, w]:
		host.held_disguises(ask)
	Rides.preview_time += 0.4
	m["ride_at"] = Rides.host_now()
	them["ride_at"] = Rides.host_now()
	var all: Array = host.held_disguises(w) + host.held_disguises(r)
	var held: Array = all.filter(func(h: Array) -> bool: return h[0] == host.remotes.get(m["eid"]))
	check(all.size() == 2 and held.size() == 1 and held[0][1] == "pot" and held[0][2] > 0.35, "...waiting at a hatch the host sees it wait, and a demon who looks like it (%d of them, %s s)" % [all.size(), all.map(func(h: Array) -> float: return h[2])])
	# (on a screen whose clock is still a little behind the host's, somebody who just joined: they wait where they wait, as a real one does)
	var solid := Rides.box_of("pot")
	var aboard := Rides.aboard(self, there, solid[0], solid[1], Rides.host_now())
	var back := Rides.aboard_now(aboard, Rides.host_now() - 0.16).origin.distance_to(there.origin)
	check(back < 0.002, "...and on a screen whose clock is 0.16 s behind they are seen at it, not short of it (%.0f mm)" % (back * 1000.0))
	wire.sent.clear()
	if host.has_method("shove_minion") and not held.is_empty():
		host.shove_minion(held[0][0], Vector3(0, 0, 4))
	check(wire.sent.any(func(w: Array) -> bool: return w[0] == 4 and w[1] == "s_minion_shoved") and wire.sent.all(func(w: Array) -> bool: return w[0] == 4), "...and only its owner hears that it is pushed off")
	Rides.preview_time = -1.0
	host.free()
	r.free()
	w.free()
