# The gate you push open (Dec 23: privacy_gate.gd, swing_gate.gd). It swings away from whoever walks into it, waits for
# anything in its way, comes back by itself, throws nobody, and does exactly the same for a real prop, for a practice bot
# who looks like one and for a player who does (else it would point the demons out). Also the shut and the open gate.
#   godot --headless --fixed-fps 60 -s res://tests/test_push_gate.gd
# Between games, and through a relay: tests/test_gate_net.sh. What a joined player may ask of the host: test_host_checks.gd.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Models = preload("res://scripts/models.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")
const SwingGate = preload("res://scripts/swing_gate.gd")
const Gate = preload("res://scripts/privacy_gate.gd")
const Fence = preload("res://scripts/privacy_fence.gd")
const Power = preload("res://scripts/power_links.gd")

var main: Node
var player: Node
var failures := 0
var passes := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261223)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func gate(x: float) -> Node:
	return DoorLeaf.find(self, Vector3(x, 0, 0))


func blocked(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return not main.get_viewport().find_world_3d().direct_space_state.intersect_ray(q).is_empty()


func real(type_name: String, at: Vector3, turn := 0.0) -> Node3D:
	main._spawn_prop(type_name, at, Vector3(0.0, turn, 0.0))
	return main.props[-1]


func bot(type_name: String, at: Vector3, turn := 0.0) -> Node3D:
	main._spawn_bot(type_name, at)
	var b: Node3D = main.demon_targets().back()
	b.quiet = true
	b.rotation.y = turn
	b._fidget_timer = 1000.0
	return b


func body_at(at: Vector3) -> void:
	player.unpossess()
	player.test_input = {}
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.global_position = at + Vector3.UP * 0.02


func hide_as(type_name: String, at: Vector3, turn := 0.0) -> void:
	body_at(at)
	player.force_possess(type_name)
	player.visual_root.rotation.y = turn
	player.global_position = at + Vector3.UP * 0.02
	await frames(12)


# Where each of these gates is, every step, for `steps`.
func watch(gates: Array, steps: int) -> Array:
	var out := gates.map(func(_g): return [])
	for i in steps:
		await physics_frame
		for j in gates.size():
			(out[j] as Array).append(gates[j]._at)
	return out


# The furthest two of them ever were apart, if one may be `late` steps behind the other.
func apart(a: Array, b: Array, late := 0) -> float:
	var worst := 0.0
	for i in a.size():
		var best := INF
		for j in range(maxi(i - late, 0), mini(i + late, b.size() - 1) + 1):
			best = minf(best, absf(float(a[i]) - float(b[j])))
		worst = maxf(worst, best)
	return worst


func _run() -> void:
	await frames(3)
	var pieces := [{"type": "demon_spawn", "pos": [0, 0.1, 20]}, {"type": "angel_spawn", "pos": [0, 0.1, -20]}]
	for i in 6:
		pieces.append({"type": "model", "model": Gate.PUSH, "pos": [i * 5.0 - 12.5, 0, 0], "style": i * 4})
	pieces.append({"type": "model", "model": Gate.SHUT, "pos": [-19, 0, 0], "style": 3})
	pieces.append({"type": "model", "model": Gate.OPEN, "pos": [19, 0, 0], "style": 24})
	pieces.append({"type": "model", "model": Gate.PUSH, "pos": [25, 0, 0], "power": 3})
	pieces.append({"type": "building", "kind": "power_lever_floor_medieval", "pos": [27, 0, 2], "power": 3})
	var map := MapData.clean({"name": "Gates", "size": 34, "ceiling": 30, "random_props": 0, "pieces": pieces})
	check((map["pieces"] as Array).filter(func(p): return str(p.get("model", "")).begins_with("yard/")).map(func(p): return int(p.get("style", 0))) == [0, 4, 8, 12, 16, 20, 3, 24, 0],
			"a map keeps the gates and which style each is")
	main.load_map(map)
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(3)
	if "--only=decoys" in OS.get_cmdline_user_args():
		await _decoys_walk_in()
		done()
		return
	if "--only=unseen" in OS.get_cmdline_user_args():
		await _nobody_there()
		done()
		return

	# ---- the three of them
	check(Gate.styles().size() == Fence.STYLES.size() * Fence.WOODS.size() and Models.styles(Gate.PUSH) == Fence.styles()
			and Gate.parts_of()[0][1].size() * Gate.parts_of()[1][1].size() == Gate.styles().size(), "a gate comes in all the fence's styles and woods (%d)" % Gate.styles().size())
	for h: float in [0.2, 1.0, 1.7]:
		check(blocked(Vector3(-19, h, 2), Vector3(-19, h, -2)) and not blocked(Vector3(19, h, 2), Vector3(19, h, -2)) and blocked(Vector3(-12.5, h, 2), Vector3(-12.5, h, -2)),
				"%.1f m up, the shut gate and the push gate are shut, and the open one is open" % h)
	check(DoorLeaf.all(self).size() == 7, "only the gates you push are doors (%d of 7)" % DoorLeaf.all(self).size())
	body_at(Vector3(19, 0, 2.2))
	player.test_input = {"dir": Vector2(0, -1)}
	await frames(80)
	check(player.global_position.z < -1.0, "you walk through the open gate (to %.1f)" % player.global_position.z)

	# ---- walking into it, from either side
	for side: float in [1.0, -1.0]:
		var g: Node = gate(-12.5)
		body_at(Vector3(-12.3, 0, 2.2 * side))
		player.rotation.y = 0.0 if side > 0.0 else PI
		await frames(5)
		player.test_input = {"dir": Vector2(0, -1), "run": side < 0.0}
		var most := 0.0
		var up := 0.0
		var fast := 0.0
		var before: Vector3 = player.global_position
		for i in 110:
			await physics_frame
			most = maxf(most, absf(g._at))
			up = maxf(up, player.global_position.y)
			fast = maxf(fast, player.global_position.distance_to(before) * 60.0)
			before = player.global_position
			if player.global_position.z * side < -2.0:
				player.test_input = {}
		check(g.way == int(side) and player.global_position.z * side < -1.8, "walk into it from %s and it swings away from you, and you are through (at %.2f)" % ["the nice side" if side > 0.0 else "behind", player.global_position.z])
		check(most > 0.99 and up < 0.1 and fast < 10.6, "...right open, nobody lifted (%.2f m) or thrown (%.1f m/s at most)" % [up, fast])
		check(not blocked(Vector3(-12.5, 1, 2), Vector3(-12.5, 1, -2)), "...and the way is clear")
		player.global_position = Vector3(-12.5, 0.02, -8.0 * side)
		await frames(int((SwingGate.HOLD + SwingGate.CLOSING) * 60.0) + 90)
		check(g.way == 0 and is_zero_approx(g._at) and blocked(Vector3(-12.5, 1, 2), Vector3(-12.5, 1, -2)), "...it comes back and is shut by itself")

	# ---- somebody in the doorway
	var g0: Node = gate(-12.5)
	g0.worked(Vector3(-12.5, 0, 3))
	await frames(45)
	body_at(Vector3(-12.3, 0, -0.35))
	await frames(60 * 6)
	var kept: Vector3 = player.global_position
	check(g0.way != 0 and g0._at > 0.2, "it stays open for somebody in the doorway (%.2f)" % g0._at)
	check(Vector2(kept.x + 12.3, kept.z + 0.35).length() < 0.05 and kept.y < 0.1, "...and doesn't push them about")
	player.global_position = Vector3(-12.5, 0.02, 6.0)
	await frames(60 * 5)
	check(g0.way == 0 and is_zero_approx(g0._at), "...and shuts when they have gone")
	g0.worked(Vector3(-12.5, 0, 3))
	await frames(int(60 * (0.5 + SwingGate.HOLD)) + 30)
	check(g0.way == 0 and g0._at > 0.2, "on its way back...")
	body_at(Vector3(-12.3, 0, -0.3))   # (they step into its way)
	await frames(100)
	kept = player.global_position
	var there: float = g0._at
	await frames(60)
	check(there > 0.02 and is_equal_approx(there, g0._at) and Vector2(kept.x + 12.3, kept.z + 0.3).length() < 0.05, "...it waits for somebody who steps into it (%.2f), and shuts nobody in" % there)
	player.global_position = Vector3(-12.5, 0.02, 6.0)
	await frames(90)
	check(is_zero_approx(g0._at), "...then shuts")

	# ---- E, and a lever
	g0.worked(Vector3(-12.5, 0, -3))
	await frames(40)
	check(g0.way == -1 and g0._at < -0.99, "E swings it away from you too")
	g0.worked(Vector3(-12.5, 0, -3))
	await frames(90)
	check(g0.way == 0 and is_zero_approx(g0._at), "...and shut again")
	var gl: Node = gate(25.0)
	var lever: Node = null
	for t in main.world_root.find_children("*", "Node3D", true, false):
		if t.has_method("reach_point"):
			lever = t
	Power.host_fire(lever)
	await frames(60 * 7)
	check(gl.way == 1 and gl.held and is_equal_approx(gl._at, 1.0), "a lever opens it and it stays open")
	Power.host_fire(lever)
	await frames(110)
	check(gl.way == 0 and is_zero_approx(gl._at), "...till the lever is thrown back")
	check(SwingGate.states(self).is_empty(), "every gate is shut: a joiner is told of none")
	gate(25.0).go(-1)
	var told := SwingGate.states(self)
	check(told.size() == 1 and told[0].size() == 2 and told[0][1] == -1, "one stands open: a joiner is told where it stands and which way it went, and nothing else %s" % [told])
	gate(25.0).go(0, true)
	SwingGate.put(self, told + [["x", 1], [Vector3(25, 0, 0)], [Vector3.ZERO, 1], 5])
	check(gate(25.0).way == -1 and gate(25.0)._at == -1.0, "...and theirs is put so, at once (and junk does nothing)")
	gate(25.0).go(0, true)

	# ---- what it says: its way open, its way back and its latch, the same to either side; a door keeps its own
	var sfx: GDScript = load("res://scripts/sfx.gd")
	var says := []
	for w: int in [1, -1, 0]:
		g0.go(w, true)
		says.append([g0._voice(true), g0._voice(false)])
	check(says == [[sfx.file("gate_open"), sfx.file("gate_shut")], [sfx.file("gate_open"), sfx.file("gate_shut")], [sfx.file("gate_back"), sfx.file("gate_shut")]],
			"it creaks as it opens, whichever way, longer as it comes back, and falls to")
	check(sfx.file("gate_open").get_length() < SwingGate.OPENING + 0.5 and sfx.file("gate_back").get_length() < SwingGate.CLOSING + 0.2, "...and neither creaks on long after it has got there")
	var door: Node = load("res://scripts/door_leaf.gd").new()
	root.add_child(door)
	check(door._voice(false) in door.SLAMS["wood"].map(sfx.file) and door._voice(true) in door.CREAKS["wood"][1].map(sfx.file), "a door has sounds of its own")
	door.free()

	# ---- a real prop, a bot who looks like one, a player who does: knocked into it
	check(is_equal_approx(SwingGate.SEEN_LATE, load("res://scripts/remote_player.gd").INTERP_DELAY), "online a gate a player runs into starts as much later as the player is seen later")
	for type: String in ["crate", "barrel", "books", "restaurant/oven"]:
		for speed: float in [1.5, 4.0, 5.0, 6.0, 9.0]:
			var three := [gate(-7.5), gate(-2.5), gate(2.5)]
			for g in three:
				g.go(0, true)
			var them := [real(type, Vector3(-7.4, 0, 1.3), 0.3), bot(type, Vector3(-2.4, 0, 1.3), 0.3), player]
			await hide_as(type, Vector3(2.6, 0, 1.3), 0.3)
			for it in them:
				main.bump(it, Vector3(0, 0, -speed) * load("res://scripts/prop_library.gd").shove_mass(type), null)
			var seen: Array = await watch(three, 150)
			var moved := (seen[0] as Array).any(func(v): return absf(v) > 0.01)
			check(apart(seen[0], seen[1], 2) < 0.03 and apart(seen[0], seen[2], 4) < 0.05, "%s at %.1f m/s: the gate %s, the same for the real one, a bot and a player (%.3f and %.3f apart)" % [
					type, speed, "opens" if moved else "stays shut", apart(seen[0], seen[1], 2), apart(seen[0], seen[2], 4)])
			for it in [them[0], them[1]]:
				it.free()
			player.unpossess()
			player.global_position = Vector3(2.6, 0.02, 12)
			for g in three:
				g.go(0, true)
			await frames(3)

	# ---- off to one side of it: against its post, or half past it
	for x: float in [-0.65, -0.45, -0.3, -0.15, 0.3, 0.45, 0.65]:
		var three := [gate(-7.5), gate(-2.5), gate(2.5)]
		for g in three:
			g.go(0, true)
		var them := [real("crate", Vector3(-7.5 + x, 0, 1.3), 0.0), bot("crate", Vector3(-2.5 + x, 0, 1.3), 0.0), player]
		await hide_as("crate", Vector3(2.5 + x, 0, 1.3), 0.0)
		for it in them:
			main.bump(it, Vector3(0, 0, -9.0) * load("res://scripts/prop_library.gd").shove_mass("crate"), null)
		var seen: Array = await watch(three, 150)
		var moved := (seen[0] as Array).any(func(v): return absf(v) > 0.01)
		check(apart(seen[0], seen[1], 2) < 0.03 and apart(seen[0], seen[2], 4) < 0.05, "a crate %.2f m to one side: the gate %s, the same for all three (%.3f and %.3f apart)" % [
				x, "opens" if moved else "stays shut", apart(seen[0], seen[1], 2), apart(seen[0], seen[2], 4)])
		for it in [them[0], them[1]]:
			it.free()
		player.unpossess()
		player.global_position = Vector3(2.6, 0.02, 12)
		for g in three:
			g.go(0, true)
		await frames(3)

	# ---- and standing in its way
	for type: String in ["crate", "barrel", "books", "restaurant/fridge_A"]:
		for z: float in [-0.75, -1.15] if type != "restaurant/fridge_A" else [-1.95, -2.2]:
			var three := [gate(-7.5), gate(-2.5), gate(2.5)]
			var them := [real(type, Vector3(-7.1, 0, z), 0.3), bot(type, Vector3(-2.1, 0, z), 0.3), player]
			await hide_as(type, Vector3(2.9, 0, z), 0.3)
			for g in three:
				g.worked(g.global_position + Vector3(0, 0, 3))
			var seen: Array = await watch(three, 420)
			var far: float = (seen[0] as Array).max()
			check(apart(seen[0], seen[1]) < 0.001 and apart(seen[0], seen[2]) < 0.02, "a %s %.2f m behind it: it opens %d%% and goes back, the same for all three (%.4f and %.4f apart)" % [
					type, -z, roundi(far * 100.0), apart(seen[0], seen[1]), apart(seen[0], seen[2])])
			for it in [them[0], them[1]]:
				it.free()
			player.unpossess()
			player.global_position = Vector3(2.6, 0.02, 12)
			for g in three:
				g.go(0, true)
			await frames(3)
	await _nobody_there()
	await _decoys_walk_in()
	done()


# A decoy that walks into one (Dec 27: it stood before a shut gate, and whoever sent it out goes through): it opens just as for them, and lets it through.
func _decoys_walk_in() -> void:
	const PropLib = preload("res://scripts/prop_library.gd")
	for type: String in ["", "crate", "barrel"]:
		for side: float in [1.0, -1.0]:
			var two := [gate(2.5), gate(-7.5)]   # (his, its)
			for g in two:
				g.go(0, true)
			var turn := 0.0 if side > 0.0 else PI
			if type == "":
				body_at(Vector3(2.7, 0, 2.2 * side))
			else:
				await hide_as(type, Vector3(2.7, 0, 2.2 * side), turn)
			main._spawn_my_minion(Vector3(-7.3, 0.05, 2.2 * side), PropLib.type_names().find(type))
			var m: Node3D = player.minion
			m.rotation.y = turn
			m._fidget_timer = INF
			m._hop_timer = INF
			player.pivot.rotation.y = 0.0
			await frames(10)
			check(two.all(func(g): return g.way == 0), "nobody at either gate: shut")
			player.test_input = {"dir": Vector2(0, -side)}
			m.walk_to(Vector3(-7.3, 0, -6.0 * side))
			create_timer(1.6, true, true).timeout.connect(func() -> void:
				player.test_input = {}
				m.stop()
				m._fidget_timer = INF)
			var seen: Array = await watch(two, 420)
			var what := type if type != "" else "their own body"
			check(absf(seen[1].max() if side > 0.0 else seen[1].min()) > 0.99 and apart(seen[0], seen[1], 4) < 0.05, "a decoy, %s, walks into a gate from %s: it opens away from it as from him (%.2f and %.2f, %.3f apart)" % [
					what, "in front" if side > 0.0 else "behind", seen[1].max() + seen[1].min(), seen[0].max() + seen[0].min(), apart(seen[0], seen[1], 4)])
			check(m.global_position.z * side < -1.0 and player.global_position.z * side < -1.0, "...and it gets through, as he does (to %.1f, he to %.1f)" % [m.global_position.z, player.global_position.z])
			check(two.all(func(g): return is_zero_approx(g._at)), "...and both come back")
			# standing at it, or sent there and stopped short, it opens nothing
			m.global_position = Vector3(-7.3, 0.02, 0.75 * side)
			m.stop()
			m._fidget_timer = INF
			await frames(60)
			check(two[1].way == 0, "...one that only stands at it opens nothing")
			m.queue_free()
			body_at(Vector3(2.6, 0, 12))
			await frames(3)


func done() -> void:
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	quit(1 if failures > 0 else 0)


# An invisible demon in its way (Dec 26: it stopped at them and waited, in front of nobody): it opens, stands and comes back as with nobody
# there, on an angel's screen, on a fellow demon's and on their own, and moves nobody. 0: nobody; 1: a copy of somebody else; 2: we ourselves.
func _nobody_there() -> void:
	for type: String in ["barrel", "crate", ""]:
		for side: String in ["an angel's", "a fellow demon's"]:
			var three := [gate(-7.5), gate(-2.5), gate(2.5)]
			for g in three:
				g.go(0, true)
			var other: Node3D = load("res://scripts/remote_player.gd").new()
			other.eid = 77
			main.add_child(other)
			other.apply_state(Vector3(-2.1, 0, -0.75), 0.0, type, "demon")
			if type == "":
				body_at(Vector3(2.9, 0, -0.75))
			else:
				await hide_as(type, Vector3(2.9, 0, -0.75))
			await frames(5)
			if side == "an angel's":
				other.vanish(60.0)
			else:
				other.set("unseen_for", 60.0)
			player.vanish_time = 60.0
			var at: Vector3 = player.global_position
			for g in three:
				g.worked(g.global_position + Vector3(0, 0, 3))
			var seen: Array = await watch(three, 420)
			var far: float = (seen[0] as Array).max()
			var what := type if type != "" else "their own body"
			check(far > 0.99 and is_zero_approx(seen[0][-1]) and apart(seen[0], seen[1]) < 0.001, "%s, invisible, behind the gate: it goes as with nobody there on %s screen (%d%%, %.3f apart)" % [
					what, side, roundi(float((seen[1] as Array).max()) * 100.0), apart(seen[0], seen[1])])
			if side == "an angel's":
				check(apart(seen[0], seen[2]) < 0.001 and player.global_position.distance_to(at) < 0.03, "...and on their own (%.3f apart), without moving them (%.2f m)" % [apart(seen[0], seen[2]), player.global_position.distance_to(at)])
			other.queue_free()
			player.vanish_time = 0.0
			body_at(Vector3(2.6, 0, 12))
			await frames(3)
