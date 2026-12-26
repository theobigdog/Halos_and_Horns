# The resort pool (Dec 25; resort_hotel_pool.gd): as it comes it is what it always was; at any size it is made again and nothing on it
# is out of shape, only the basin is deeper; its bars and its sign can each be left out, and what isn't there can't be bumped into; a
# map keeps both, copies carry them, undo brings them back, and everybody building or playing gets them; at every depth, with bars and
# without, an angel, a demon and a disguise get in and out again; deep enough, its bars are a ladder. About a minute:
#   godot --headless --fixed-fps 60 -s res://tests/test_resort_pool.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Deep = preload("res://scripts/water_deep.gd")
const Pool = preload("res://scripts/resort_hotel_pool.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const DEPTHS := [0.5, 1.0, 1.4, 2.0, 3.0, 5.0, 7.5, 10.0]

var main: Node
var player: Node
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func piece(at: Array, more := {}) -> Dictionary:
	return {"type": "building", "kind": "resort_pool", "pos": at}.merged(more)


func start(pieces: Array) -> void:
	main.load_map(MapData.clean({"size": 80, "pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	player.rotation = Vector3.ZERO
	await frames(3)


func go(dir: Vector2, n: int, more := {}) -> Vector3:
	player.rotation = Vector3.ZERO
	player.pivot.rotation.y = 0.0
	player.test_input = {"dir": dir}.merged(more)
	await frames(n)
	player.test_input = {}
	return player.global_position


# Where a node stands, without a tree.
func at(n: Node3D) -> Transform3D:
	var xf := n.transform
	var up := n.get_parent() as Node3D
	while up != null:
		xf = up.transform * xf
		up = up.get_parent() as Node3D
	return xf


func part(n: Node, name: String) -> Node:
	return n.find_child(name, true, false)


# Its solids: how many boxes and hulls, and the box round them all.
func solids(n: Node, of := "Body") -> Array:
	var box := AABB()
	var many := 0
	for cs: CollisionShape3D in part(n, of).get_children() if part(n, of) != null else []:
		var b := cs.shape.get_debug_mesh().get_aabb()
		b = at(cs) * b
		box = b if many == 0 else box.merge(b)
		many += 1
	return [many, box]


func near(a: Vector3, b: Vector3, by := 0.003) -> bool:
	return (a - b).abs() < Vector3.ONE * by


func _run() -> void:
	await frames(5)
	var bad := []
	# ---- as it comes ----
	for look in 2:
		var n := HB.make("resort_pool", look)
		var tris := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			tris += mi.mesh.get_faces().size() / 3
		var box := (part(n, "Mesh") as MeshInstance3D).mesh.get_aabb()
		var s: Array = solids(n)
		if tris > 40000 or not near(box.position, Vector3(-5.515, -0.02, -3.265), 0.02) or not near(box.end, Vector3(5.515, 0.28, 3.26), 0.03) or part(n, "Bars").transform != Transform3D() \
				or part(n, "Sign").transform != Transform3D() or absf((s[1] as AABB).end.y - 1.26) > 0.001 or part(n, "Lining") != null or part(n, "Water") != null or part(n, "Ladder") != null:
			bad.append([look, tris, box, s])
		n.free()
	check(bad.is_empty() and HB.scalable("resort_pool"), "as it comes: its rim at 0.28 m, thin water, bars and sign where they were, under 40,000 triangles %s" % [bad])
	var W: GDScript = load("res://scripts/water_shaders.gd")
	check(Pool.SWALLOWS.all(func(e): return (W.SWALLOW as String).count(e[0]) == 1) and Pool.SURFACES.all(func(e): return (W.SURFACE as String).count(e[0]) == 1), "deep lava is the deep water's shader with its colors changed, each once")
	check(Pool.recolored(W.SURFACE, Pool.SURFACES).count("a = mix(0.12, 0.70, murk);") == 1, "...as clear as water")

	# ---- at any depth and size ----
	var one := HB.make("resort_pool", 0)
	for s: Vector3 in DEPTHS.map(func(y): return Vector3(1, y, 1)) + [Vector3(0.1, 0.1, 0.1), Vector3(0.4, 2, 0.4), Vector3(0.5, 1, 2), Vector3(2, 1, 1), Vector3(2.5, 3, 2.5), Vector3(10, 10, 10), Vector3(0.1, 10, 10)]:
		one.scale = s
		var d := Pool.dims(s)
		for n: Node3D in one.find_children("*", "MeshInstance3D", true, false) + one.find_children("*", "StaticBody3D", true, false) + one.find_children("*", "CollisionShape3D", true, false):
			var sc := at(n).basis.get_scale()
			var k: float = d["small"] if str(n.name) in ["Bars", "Sign"] else 1.0
			if not sc.is_equal_approx(Vector3.ONE * k):
				bad.append("at %s: %s is stretched %s" % [s, n.name, sc])
		var mesh := part(one, "Mesh") as MeshInstance3D
		var box := at(mesh) * mesh.mesh.get_aabb()
		if absf(box.end.y - 0.28 * s.y) > 0.002 or absf(box.end.x - 5.515 * s.x) > 0.03 * maxf(s.x, 1.0) or absf(box.position.z + 3.265 * s.z) > 0.03 * maxf(s.z, 1.0):
			bad.append("at %s: its rim is %s" % [s, box])
		var bars := part(one, "Bars") as MeshInstance3D
		var bb := at(bars) * bars.mesh.get_aabb()
		if absf(bb.end.y - (0.28 * s.y + 0.746 * float(d["small"]))) > 0.01 or absf(bb.position.y - (float(d["bed"]) - 0.01 * float(d["small"]))) > 0.004 or absf(bb.size.x - 0.67 * float(d["small"])) > 0.05 * float(d["small"]):
			bad.append("at %s: its bars are %s" % [s, bb])
		var sign := part(one, "Sign") as MeshInstance3D
		var sb := at(sign) * sign.mesh.get_aabb()
		if not near(sb.size, Vector3(1.5, 1.0, 0.18) * float(d["small"]), 0.05) or absf(sb.end.y - (0.28 * s.y + 0.98 * float(d["small"]))) > 0.02:
			bad.append("at %s: its sign is %s" % [s, sb])
		var w = part(one, "Water")
		if (w != null) != bool(d["deep"]) or (w != null and (not w.is_in_group(Deep.WADED) or w.depth > Deep.MOST or absf(at(w).origin.y + w.top() - float(d["top"])) > 0.002)) or float(d["h"]) - float(d["top"]) > 0.0801:
			bad.append("at %s: its water %s" % [s, d])
		if (part(one, "Lining") != null) != (float(d["h"]) - float(d["bed"]) > Pool.NO_STEP):
			bad.append("at %s: its lining" % s)
	one.scale = Vector3.ONE
	check(bad.is_empty() and part(one, "Fit") == null and Pool._sized.size() <= Pool.KEPT * 1, "at any size the rim is where the size says, bars and sign keep their shape and stand on it, the water is never more than 8 cm under it %s" % [bad])
	# ---- without bars, without a sign ----
	for s: Vector3 in [Vector3.ONE, Vector3(1, 4, 1)]:
		one.scale = s
		var h := 0.28 * s.y
		var seen := []
		for off: Dictionary in [{}, {"no_bars": true}, {"no_sign": true}, {"no_bars": true, "no_sign": true}, {}]:
			Pool.set_up(one, off)
			var got: Array = solids(one)
			seen.append([part(one, "Bars") != null, part(one, "Sign") != null, part(one, "Ladder") != null, got[0], snappedf((got[1] as AABB).end.y - h, 0.01)])
		var deep := s.y > 1.0
		var none: int = seen[3][3]
		var want := [[true, true, deep, none + (5 if deep else 3), 0.98], [false, true, false, none + 1, 0.98], [true, false, deep, none + (4 if deep else 2), 0.74], [false, false, false, none, 0.0], [true, true, deep, none + (5 if deep else 3), 0.98]]
		if str(seen) != str(want):
			bad.append([s, seen, want])
	check(bad.is_empty(), "bars and sign come and go, each with its solids %s" % [bad])
	one.free()

	# ---- on a map ----
	var got := []
	for e: Dictionary in [{}, {"no_bars": true}, {"no_sign": true, "no_bars": false}, {"no_bars": 1, "no_sign": "yes"}, {"no_bars": true, "no_sign": true, "size": [1, 3, 1]}]:
		var p: Dictionary = MapData.clean(JSON.parse_string(JSON.stringify({"size": 40, "pieces": [piece([0, 0, 0], e)]})))["pieces"][0]
		got.append("%s %s" % [p.get("no_bars", "-"), p.get("no_sign", "-")])
	check(got == ["- -", "true -", "- true", "- -", "true true"], "a map keeps both and drops junk %s" % [got])
	check(not MapData.clean({"size": 40, "pieces": [{"type": "building", "kind": "hot_tub", "pos": [0, 0, 0], "no_bars": true}]})["pieces"][0].has("no_bars"), "...on nothing else")

	# ---- in and out ----
	var all := []
	for i in DEPTHS.size():
		all.append(piece([-60 + 15 * i, 0, -12], {"size": [1, DEPTHS[i], 1]}))
		all.append(piece([-60 + 15 * i, 0, 12], {"size": [1, DEPTHS[i], 1], "no_bars": true, "no_sign": true, "look": i % 2}))
	await start(all)
	var pools: Array = main.world_root.find_children("*", "Node3D", true, false).filter(func(n): return n is Pool.Basin)
	check(pools.size() == all.size() and pools.all(func(n): return n.bars == (n.global_position.z < 0.0) and n.board == n.bars), "a game builds them as the map has them")
	for i in DEPTHS.size():
		var d := Pool.dims(Vector3(1, DEPTHS[i], 1))
		for who: String in ["angel", "demon", "crate", "sport_beachball"]:
			for z: float in ([-12.0, 12.0] if who != "crate" else [12.0]):
				var mid := Vector3(-60 + 15 * i, 0, z)
				player.unpossess()
				player.set_role("angel" if who == "angel" else "demon")
				player.velocity = Vector3.ZERO
				player.global_position = mid + Vector3(0.3, float(d["h"]) + 0.7, -0.4)
				await frames(3)
				if not who in ["angel", "demon"]:
					player.force_possess(who)
					await frames(3)
					player.global_position = mid + Vector3(0.3, float(d["h"]) + 0.7, -0.4)
				await frames(75)
				var under := Deep.depth_at(self, player.global_position)
				if (under > 0.1) != bool(d["deep"]):
					bad.append("%s at %s: %.2f m of water over its feet" % [who, DEPTHS[i], under])
				# toward the near side, by jumping only (never by the bars: they are at the far left)
				var out := false
				for k in 5:
					await go(Vector2(0, -1), 45, {"jump": k % 2 == 0, "jump_held": true})
					if player.global_position.z < mid.z - 2.62 and player.global_position.y > float(d["h"]) - 0.35 or player.global_position.z < mid.z - 3.3:
						out = true
						break
				if not out:
					bad.append("%s can't get out at %s (bars: %s): %s" % [who, DEPTHS[i], z < 0.0, player.global_position - mid])
	check(bad.is_empty(), "an angel, a demon and two disguises get in and out over the rim at %d depths, with bars and without %s" % [DEPTHS.size(), bad])

	# ---- up the ladder ----
	for look: int in [0, 1]:
		var i := DEPTHS.find(5.0)
		var h := 0.28 * 5.0
		player.unpossess()
		player.set_role("angel" if look == 0 else "demon")
		player.velocity = Vector3.ZERO
		player.global_position = Vector3(-60 + 15 * i - 3.6, 0.3, -12)
		await frames(20)
		var climbed := false
		for k in 200:
			await go(Vector2(-1, 0), 1)
			climbed = climbed or player.is_climbing()
			if player.global_position.y > h - 0.05 and not player.is_climbing() and player._mantle_time <= 0.0:
				break
		var p: Vector3 = player.global_position - Vector3(-60 + 15 * i, 0, -12)
		if not climbed or p.y < h - 0.05 or p.x > -4.7:
			bad.append([look, climbed, p])
	check(bad.is_empty(), "a deep pool's bars are a ladder, up onto the rim %s" % [bad])

	# ---- Creative ----
	main.open_editor()
	await frames(5)
	var ed = main.editor
	var i: int = ed.place("building:resort_pool", Vector3(10, 0, 10))
	ed.select(i)
	await frames(2)
	var shown := func(k: int) -> Node: return ed.nodes[k] if ed.nodes[k] is Pool.Basin else ed.nodes[k].find_children("*", "Node3D", true, false).filter(func(n): return n is Pool.Basin)[0]
	var row: bool = ed._rows["pool"].visible and ed._pool_checks["no_bars"].button_pressed and ed._pool_checks["no_sign"].button_pressed
	ed._pool_checks["no_bars"].button_pressed = false
	await frames(3)
	var p1: Dictionary = ed.piece(i).duplicate(true)
	var n1: Node = shown.call(i)
	var one_off: bool = p1.get("no_bars") == true and not p1.has("no_sign") and not n1.bars and n1.board
	ed._pool_checks["no_sign"].button_pressed = false
	ed.set_value(i, "size", Vector3(1, 6, 1))
	await frames(3)
	var n2: Node = shown.call(i)
	check(row and one_off and not n2.bars and not n2.board and n2.scale.y == 6.0 and part(n2, "Bars") == null and part(n2, "Water") != null, "Creative's two boxes take bars and sign away at once, deeper or not %s" % [ed.piece(i)])
	ed.copy_selected()
	ed._put_copy(Vector3(-14, 0, -14))
	await frames(3)
	var copy: int = ed.map["pieces"].size() - 1
	check(copy != i and ed.piece(copy).get("no_bars") == true and ed.piece(copy).get("no_sign") == true and ed.piece(copy).get("size") == ed.piece(i).get("size") and not shown.call(copy).bars, "a copy has neither, and its depth %s" % [ed.piece(copy)])
	ed.undo()
	ed.select(i)
	ed.undo()
	ed.undo()
	await frames(3)
	check(not ed.piece(i).has("no_sign") and ed.piece(i).get("no_bars") == true and shown.call(i).board and not shown.call(i).bars, "undo brings the sign back %s" % [ed.piece(i)])
	ed.select(i)
	ed._pool_checks["no_bars"].button_pressed = true
	await frames(3)
	check(not ed.piece(i).has("no_bars") and shown.call(i).bars, "...and the box the bars, which a map doesn't store")
	ed.select(ed.place("building:fountain", Vector3(-10, 0, 10)))
	await frames(2)
	check(not ed._rows["pool"].visible, "a fountain has no such boxes")
	print("FAILURES: %d" % failures if failures else "ALL PASS")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)
