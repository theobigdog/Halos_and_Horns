# A demon takes over a real prop that stands well inside something solid (Dec 29). The map is an early layout of the Ash Island: a ribcage, a table and a
# big box, each 0.7 m in a stone ledge. However they do it, standing, out of the air, on the move, flying, shoved, they are never under the floor and
# stay where the prop stood till they move; they can walk out of there, never further in; and once they are out the stone is solid. Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_in_stone.gd            -- --only=0,1,2,house,host    some of it
extends SceneTree

const InItsPlace = preload("res://tests/in_its_place.gd")
const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Checks = preload("res://tests/test_host_checks.gd")
const WHERE := [["halloween/ribcage", Vector3(-1.6, 0, -31.6)], ["dungeon/table_medium_broken", Vector3(31.6, 0, 9.0)], ["dungeon/box_large", Vector3(-28.6, 0, -20.4)]]
const SUNK := 0.02           # m under where the prop stood: nobody may be further down
const SHOVES := [Vector3(4, 1, 0), Vector3(-4, 1, 0), Vector3(0, 1, 4), Vector3(0, 1, -4)]

var main: Node
var player: CharacterBody3D
var failures := 0
var only := PackedStringArray()


func _initialize() -> void:
	seed(20261229)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func part(id: String) -> bool:
	return only.is_empty() or id in only


func _run() -> void:
	while main.world_root == null or main.player == null or main.menus == null or not main._settings_loaded:
		await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	await frames(3)
	main.role = "demon"
	main.load_map(MapData.load_file("res://tests/test_stone_row.json"), "")
	await frames(3)
	main.start_practice()
	await frames(20)
	player = main.player
	for bot in main.round_root.get_children().filter(func(n: Node) -> bool: return n.has_signal("caught")):
		bot.queue_free()
	for i in WHERE.size():
		if part(str(i)):
			await _in_a_ledge(WHERE[i][0], WHERE[i][1])
	if part("house"):
		await _in_a_house()
	if part("host"):
		await _seen_by_the_host()
	print("%d failures" % failures)
	quit(1 if failures > 0 else 0)


# The real prop, standing there (again).
func real(type: String, at: Vector3, turn: Vector3) -> Node3D:
	for q in main.props:
		if is_instance_valid(q) and q.is_in_group("prop") and q.get_meta("prop_type") == type and q.global_position.distance_to(at) < 0.01:
			return q
	main._spawn_prop(type, at, turn)
	return main.props[-1]


func gone(prop: Node3D) -> void:
	if is_instance_valid(prop):
		prop.remove_from_group("prop")
		prop.queue_free()


func turn_of(at: Vector3) -> Vector3:
	for p in main.map_data["pieces"]:
		if p["type"] == "prop" and MapData.vec(p["pos"]).distance_to(at) < 0.01:
			return MapData.vec(p.get("rot", [0, 0, 0])) * PI / 180.0
	return Vector3.ZERO


# How far in does it stand: what the engine would move it by to have it out.
func deep(prop: Node3D) -> float:
	var box: CollisionShape3D = prop.get_children().filter(func(c: Node) -> bool: return c is CollisionShape3D)[0]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box.shape
	q.transform = box.global_transform
	q.exclude = [prop.get_rid()]
	var met := prop.get_world_3d().direct_space_state.collide_shape(q, 64)
	var out := 0.0
	for i in range(0, met.size() - 1, 2):
		if (met[i + 1] - met[i]).normalized().y < 0.6:
			out = maxf(out, met[i].distance_to(met[i + 1]))
	return out


# Take `prop` over, with these keys held from then on. `from`: "stand" (on the ground 3 m off), "air" (3 m up there), "going" (as "stand", but with the
# keys held before that already). -> how low they got from there in `n` steps, and where they are then
func take(prop: Node3D, from: String, keys: Dictionary, n := 40) -> Dictionary:
	var at := prop.global_position
	main.time_left = main.HUNT_TIME
	player.hatred = player.HATRED_MAX
	player.test_input = {"dir": Vector2.ZERO}
	if player.possessed_type != "":
		player.possessed_type = ""
		player._apply_form()
	player.rotation.y = 0.0
	player.teleport_to(at - Vector3(at.x, 0, at.z).normalized() * 3.0 + Vector3.UP * (3.0 if from == "air" else 0.05))
	await frames(2 if from == "air" else 10)
	player.test_input = keys if from == "going" else {"dir": Vector2.ZERO}
	if from == "going":
		await frames(8)
	player.test_input = keys
	InItsPlace.put(main, prop.get_meta("prop_index"))
	var out := {"taken": player.possessed_type != "", "low": INF, "far": 0.0}
	for i in n:
		await frames(1)
		out["low"] = minf(out["low"], player.global_position.y - at.y)
		out["far"] = maxf(out["far"], player.global_position.distance_to(at))
	out["end"] = player.global_position - at
	return out


func leave(prop: Node3D) -> void:
	player.test_input = {"dir": Vector2.ZERO}
	gone(prop)
	await frames(1)


func _in_a_ledge(type: String, at: Vector3) -> void:
	print("--- ", type)
	var turn := turn_of(at)
	var prop := real(type, at, turn)
	await frames(2)
	check(deep(prop) > 0.5, "(it stands %.2f m in the stone)" % deep(prop))
	var sunk := []
	var moved := []
	for from: String in ["stand", "air", "going"]:
		var got := await take(real(type, at, turn), from, {"dir": Vector2.ZERO}, 60)
		if not got["taken"] or got["far"] > 0.001:
			moved.append([from, got["far"]])
		await leave(real(type, at, turn))
		for keys: Dictionary in [{"sneak": true}, {"jump": true}, {"fly": true}, {"dir": Vector2(0, -1), "run": true}, {"dir": Vector2(1, 0), "fly": true}]:
			got = await take(real(type, at, turn), from, keys)
			if not got["taken"] or got["low"] < -SUNK:
				sunk.append([from, keys, got["low"]])
			await leave(real(type, at, turn))
	check(moved.is_empty(), "taken over, they stay exactly where it stood %s" % [moved])
	var ways := []
	for i in 8:
		var dir := Vector2(0, -1).rotated(i * PI / 4.0)
		var got := await take(real(type, at, turn), "stand" if i % 2 == 0 else "air", {"dir": dir}, 70)
		if not got["taken"] or got["low"] < -SUNK:
			sunk.append(["walking", dir, got["low"]])
		var out: Vector3 = got["end"]
		if player._stone.is_empty() and Vector2(out.x, out.z).length() > 1.0:
			ways.append(dir)
			# (and back at it, with all we have)
			var stands := at + out
			player.test_input = {"dir": -dir, "run": true}
			var in_it := 0
			for k in 60:
				await frames(1)
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = preload("res://scripts/unstick.gd")._slimmer(player.shape_node.shape, 0.05)
				q.transform = player.shape_node.global_transform.translated(Vector3.UP * 0.1)
				q.exclude = [player.get_rid()]
				in_it += int(player.get_world_3d().direct_space_state.intersect_shape(q, 8).any(func(h: Dictionary) -> bool: return not h["collider"].is_in_group("prop")))
			if in_it > 0 or player.global_position.y < at.y - SUNK:
				sunk.append(["back into the stone", dir, in_it, stands])
		await leave(real(type, at, turn))
	check(ways.size() >= 3, "they walk out of there, %d of 8 ways" % ways.size())
	var unlike := []
	for push: Vector3 in SHOVES:
		prop = real(type, at, turn)
		main.knock_prop(prop.get_meta("prop_index"), push)
		await frames(80)
		var goes := prop.global_transform * (Vector3.UP * PropLib.height(type) * 0.5) - at   # (its middle: it may have gone over)
		await leave(prop)
		prop = real(type, at, turn)
		await take(prop, "stand", {"dir": Vector2.ZERO}, 5)
		player.shove(push)
		var low := 0.0
		for i in 80:
			await frames(1)
			low = minf(low, player.global_position.y - at.y)
		var we: Vector3 = player.solid_shape()[1].origin - at
		if low < -SUNK:
			sunk.append(["shoved", push, low])
		if we.distance_to(goes) > 0.15:
			unlike.append([push, goes.snapped(Vector3.ONE * 0.01), we.snapped(Vector3.ONE * 0.01)])
		await leave(prop)
	check(sunk.is_empty(), "never under the floor, and never in the stone again %s" % [sunk])
	check(unlike.is_empty(), "shoved, they go where the real one goes %s" % [unlike])


# In the wall of a house whose floor they stand on, all of it one body: that can't let them by. Not under the floor all the same.
func _in_a_house() -> void:
	print("--- in the wall of a house")
	var at := Vector3(0, 6.0, 0)
	var house := StaticBody3D.new()
	for b: Array in [[Vector3(0, -0.5, 0), Vector3(12, 1, 12)], [Vector3(2.0, 1.5, 0), Vector3(4, 3, 12)]]:
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		cs.shape.size = b[1]
		cs.position = b[0]
		house.add_child(cs)
	main.world_root.add_child(house)
	house.global_position = at
	await frames(2)
	for into: float in [0.05, 0.75]:
		var stands := at + Vector3(-0.5625 + into, 0.0, 0.0)
		var sunk := []
		var far := 0.0
		for from: String in ["stand", "air"]:
			for keys: Dictionary in [{"dir": Vector2.ZERO}, {"jump": true}, {"fly": true}, {"dir": Vector2(-1, 0)}, {"dir": Vector2(1, 0)}, {"dir": Vector2(0, 1), "run": true}]:
				var prop := real("dungeon/box_large", stands, Vector3.ZERO)
				var got := await take(prop, from, keys)
				if not got["taken"] or got["low"] < -SUNK:
					sunk.append([from, keys, got["low"]])
				if keys.get("dir", Vector2.ONE) == Vector2.ZERO:
					far = maxf(far, got["far"])
				await leave(prop)
		check(sunk.is_empty() and far < 0.001, "a big box %.2f m in it: stays where it stood (%.4f m), and never under the floor %s" % [into, far, sunk])
	house.queue_free()
	await frames(1)


# The ways they really go, sitting there first and then walking off, as reports of somebody who has joined: an honest player to the host, all of it.
# (Under the floor they were not: that is what gave this away.)
func _seen_by_the_host() -> void:
	print("--- as the host sees it")
	var went := []   # [type, name, where they were each step]
	for w: Array in WHERE:
		for i in 9:
			var dir := Vector2(0, -1).rotated(i * PI / 4.0) if i < 8 else Vector2.ZERO
			var prop := real(w[0], w[1], turn_of(w[1]))
			await take(prop, "stand", {"dir": Vector2.ZERO}, 5)
			var spots := PackedVector3Array()
			player.test_input = {"dir": dir, "run": i % 2 == 1}
			for k in 80:
				await frames(1)
				spots.append(player.global_position)
			went.append([w[0], dir, spots])
			await leave(prop)
		went.append([w[0], "under the floor", PackedVector3Array([w[1] + Vector3.DOWN * (PropLib.height(w[0]) + 0.02)])])
	player.possessed_type = ""
	player._apply_form()
	player.global_position = Vector3(0, 0.1, 20)
	var net := Checks.Host.new()
	net.main = main
	net.is_host = true
	net.phase = "hunting"
	net.any_copy = true
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	await frames(1)
	var blamed := []
	var caught := 0
	for g: Array in went:
		var spots: PackedVector3Array = g[2]
		net.clock += 100.0
		var rec: Dictionary = net._new_record("Test")
		rec["role"] = "demon"
		net._new_body(rec)
		rec["in_round"] = true
		net._reset_round_mirrors(rec)
		net._place(rec, spots[0])
		rec["form"] = g[0]
		net.peers = {0: rec}
		var r: Node = net._get_or_make_remote(rec["eid"])
		r.snap = true
		r.net = net
		r.apply_state(spots[0], 0.0, g[0], "demon")
		net._reset_round_mirrors(rec)
		rec["grace_until"] = 0.0
		net.cheat_log.clear()
		for k in 30 * 12 + spots.size() / 2:   # (12 s where it stood, then off)
			net.clock += 1.0 / 30.0
			net.c_state(spots[maxi(k - 30 * 12, 0) * 2 if spots.size() > 1 else 0], 0.0, g[0], false)
		if g[1] is String:
			caught += int(not net.cheat_log.is_empty())
		elif not net.cheat_log.is_empty():
			blamed.append([g[0], g[1], net.cheat_log.duplicate()])
		r.free()
		net.remotes.clear()
	check(blamed.is_empty(), "it takes none of the %d ways for a cheat %s" % [went.size() - WHERE.size(), blamed.slice(0, 4)])
	check(caught == WHERE.size(), "(under the floor it would: %d of %d)" % [caught, WHERE.size()])
	net.queue_free()
