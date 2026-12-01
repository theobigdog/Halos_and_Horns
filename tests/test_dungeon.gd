# The rebuilt dungeon props and furnishings (refined_dungeon.gd):
#   godot --headless -s res://tests/test_dungeon.gd
# Every piece builds, is about the size of the KayKit piece it replaces, stays in the triangle budget, and its E
# action still finds what it needs (lids, flames, corks, coins, plates, bedding, a bite of food, the keg's tap).
extends SceneTree

const Models = preload("res://scripts/models.gd")
const Refined = preload("res://scripts/refined_models.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")

const PROP_TRIANGLES := 14000

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var b: AABB = Models._to_holder(mi, n) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _tris(n: Node3D) -> int:
	var t := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		for si in mi.mesh.get_surface_count():
			t += mi.mesh.surface_get_array_index_len(si) / 3
	return t


func pressed(id: String, n := 1) -> Node:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	for k in n:
		PropAnims.press(v, id, k + 1)
	return v.get_node("PropAnim")


func _run() -> void:
	await frames(3)
	var dungeon: GDScript = Refined.dungeon()
	var was_live: bool = dungeon.live
	dungeon.live = false
	check(not Refined.has("dungeon/barrel_large"), "one switch takes the game back to the KayKit dungeon props")
	dungeon.live = true
	check(Refined.has("dungeon/barrel_large") and Refined.has("dungeon/wall") and Refined.has("dungeon/floor_tile_small") and Models.ids().all(func(id): return not id.begins_with("dungeon/") or Refined.has(id)),
			"every piece of the dungeon is the rebuilt one: props, walls, floors and stairs (switch %s in the game)" % ("on" if was_live else "off"))
	var ids: Array = dungeon.BUILDERS.keys()
	check(ids.size() == 93 and ids.all(func(id): return Models.has(id)), "93 dungeon pieces have builders, every one a piece in the catalog (%d)" % ids.size())
	var wrong_size := []
	var heavy := []
	var off_ground := []
	var empty := []
	var heaviest := ""
	var most := 0
	for id: String in ids:
		var n: Node3D = Models.instance(id)
		root.add_child(n)
		var box := _box(n)
		var want := Models.size(id)
		var tris := _tris(n)
		if tris == 0:
			empty.append(id)
		if tris > most:
			most = tris
			heaviest = id
		if tris > (PROP_TRIANGLES if Models.entry(id)["kind"] == "prop" else 40000):   # (a structure's budget: the treasure heaps)
			heavy.append(id)
		var off := (box.size - want).abs()
		# (things that hang flat on a wall may be thinner than the KayKit ones)
		if off.x > maxf(0.14, want.x * 0.25) or off.y > maxf(0.14, want.y * 0.45) or off.z > maxf(0.2, want.z * 0.25):
			wrong_size.append("%s %s (catalog %s)" % [id.get_slice("/", 1), box.size.snapped(Vector3.ONE * 0.01), want.snapped(Vector3.ONE * 0.01)])
		if absf(box.position.y) > 0.02 or absf(box.get_center().x) > 0.03 or absf(box.get_center().z) > 0.03:
			off_ground.append(id.get_slice("/", 1))
		n.free()
	check(empty.is_empty(), "every rebuilt piece has something in it %s" % [empty])
	check(wrong_size.is_empty(), "...is about the size of the piece it replaces %s" % [wrong_size])
	check(off_ground.is_empty(), "...stands on the ground, centred %s" % [off_ground])
	check(heavy.is_empty(), "...and is under %d triangles, a structure under 40000 (the heaviest: %s, %d) %s" % [PROP_TRIANGLES, heaviest.get_slice("/", 1), most, heavy])

	# ---- E actions ----
	var a = pressed("dungeon/chest")
	check(a._p.has("pivot") and (a._p["pivot"] as Node3D).get_child_count() == 2 and (a._p["pivot"] as Node3D).position.z < -0.4,
			"the chest's lid (boards and ironwork together) lifts on its back edge")
	a = pressed("dungeon/trunk_medium_B")
	check(a._p.has("pivot") and (a._p["pivot"] as Node3D).get_child_count() == 2 and not a._p.has("src"), "a trunk's lid lifts the same way")
	for light: Array in [["dungeon/candle", 1], ["dungeon/candle_lit", 1], ["dungeon/candle_triple", 3], ["dungeon/table_small_decorated_A", 1], ["dungeon/torch", 1], ["dungeon/torch_lit", 1]]:
		a = pressed(light[0])
		var flames: Array = a._p.get("flames", [])
		check(flames.size() == light[1] and flames.all(func(f): return (f as Node3D).visible), "%s lights %d flame(s) (%d)" % [str(light[0]).get_slice("/", 1), light[1], flames.size()])
	a = pressed("dungeon/torch_lit")
	check((a._p["flames"][0] as Node3D).position.y > 0.6, "...a torch's at the top of its head")
	for bottle: String in ["dungeon/bottle_A_brown", "dungeon/bottle_A_labeled_green", "dungeon/bottle_B_green", "dungeon/bottle_C_brown"]:
		a = pressed(bottle)
		check(a._p.get("cork") is MeshInstance3D, "%s pops its cork" % bottle.get_slice("/", 1))
	for coins: Array in [["dungeon/table_small_decorated_B", 68]]:   # (the coin stacks are scenery since Nov 29)
		a = pressed(coins[0])
		check(a._p.get("parts", []).size() == coins[1], "%s spills its %d coins, each on its own (%d)" % [str(coins[0]).get_slice("/", 1), coins[1], a._p.get("parts", []).size()])
	a = pressed("dungeon/plate_stack")
	check(a._p.get("parts", []).size() == 4, "the stack's four plates hop")
	a = pressed("dungeon/plate_food_A")
	check(a._p.get("tris", []).size() > 100 and a._p.get("bites", []).size() == 1, "a bite comes out of the roast (%d triangles of food)" % a._p.get("tris", []).size())
	check(not a._p["tris"].any(func(tr): return (tr["col"] as Color).s < 0.2), "...and never out of the pewter or the bone")
	a = pressed("dungeon/keg")
	check(a._p.has("stream") and (a._p["stream"] as Node3D).position.z > 0.6 and (a._p["stream"] as Node3D).position.y < 0.5, "the keg pours from its tap at the front")
	for bed: String in ["dungeon/bed_frame", "dungeon/bed_decorated"]:
		a = pressed(bed)
		check(a._p.get("pillows", []).size() == 1 and a._p.get("blankets", []).size() == 1, "%s: the pillow and blanket get rumpled" % bed.get_slice("/", 1))
	await frames(3)
	dungeon.live = was_live

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
