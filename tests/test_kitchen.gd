# The rebuilt kitchen set (refined_kitchen.gd):
#   godot --headless -s res://tests/test_kitchen.gd
# Every piece builds, is about the size of the KayKit piece it replaces, stays in the triangle budget, and its E
# action still finds what it needs (doors, burners, plates, food to bite...).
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


# A prop of this kind with its E action pressed n times: the animator (its `_p` has what it found).
func pressed(id: String, n := 1) -> Node:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	for k in n:
		PropAnims.press(v, id, k + 1)
	return v.get_node("PropAnim")


func _run() -> void:
	await frames(3)
	var kitchen: GDScript = Refined.kitchen()
	check(kitchen.live and Refined.has("restaurant/plate") and not Refined.has("restaurant/wall"),
			"the rebuilt kitchen set is switched on (its walls, floors and doors are still the KayKit ones)")
	kitchen.live = false
	check(not Refined.has("restaurant/plate"), "...and one switch takes the game back to the KayKit kitchen")
	kitchen.live = true
	var ids: Array = kitchen.BUILDERS.keys()
	check(ids.size() == 128 and ids.all(func(id): return Models.has(id)), "128 kitchen pieces have builders, every one a piece in the catalog (%d)" % ids.size())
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
		if tris > PROP_TRIANGLES:
			heavy.append(id)
		var off := (box.size - want).abs()
		if off.x > maxf(0.12, want.x * 0.2) or off.y > maxf(0.12, want.y * 0.45) or off.z > maxf(0.12, want.z * 0.2):
			wrong_size.append("%s %s (catalog %s)" % [id.get_slice("/", 1), box.size.snapped(Vector3.ONE * 0.01), want.snapped(Vector3.ONE * 0.01)])
		if absf(box.position.y) > 0.02 or absf(box.get_center().x) > 0.03 or absf(box.get_center().z) > 0.03:
			off_ground.append(id.get_slice("/", 1))
		n.free()
	check(empty.is_empty(), "every rebuilt piece has something in it %s" % [empty])
	check(wrong_size.is_empty(), "...is about the size of the piece it replaces %s" % [wrong_size])
	check(off_ground.is_empty(), "...stands on the ground, centred %s" % [off_ground])
	check(heavy.is_empty(), "...and is under %d triangles (the heaviest: %s, %d) %s" % [PROP_TRIANGLES, heaviest.get_slice("/", 1), most, heavy])
	# flat faces stay flat: a counter's side is not shaded like a pillow
	var counter: Node3D = Models.instance("restaurant/kitchencounter_straight_B")
	var flat := true
	for c in counter.find_children("*", "MeshInstance3D", true, false):
		var arr := (c as MeshInstance3D).mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in verts.size():
			if absf(verts[i].x) > 0.749 and absf(verts[i].y - 0.4) < 0.2 and absf(verts[i].z) < 0.5 and absf(nrm[i].x) < 0.98:
				flat = false
	check(flat, "a counter's flat side has flat shading (its own smoothing group)")
	counter.free()

	# ---- E actions ----
	var a = pressed("restaurant/fridge_A")
	check(a._p.get("doors", []).size() == 4 and a._p["doors"].all(func(pv): return pv.position.x > 0.6), "the fridge's two doors (and their handles) swing on their right-hand hinges")
	a = pressed("restaurant/fridge_B")
	check(a._p.get("doors", []).size() == 2, "the one-door fridge has one")
	a = pressed("restaurant/oven")
	check(a._p.has("pivot") and (a._p["pivot"] as Node3D).position.y < 0.4 and (a._p["pivot"] as Node3D).position.z > 0.6, "the oven's door drops open on its bottom edge")
	for st: Array in [["restaurant/stove_multi", 4], ["restaurant/stove_multi_decorated", 4], ["restaurant/stove_single", 1]]:
		a = pressed(st[0])
		check(a._p.get("rings", []).size() == st[1], "%s lights %d burner(s) (%d)" % [str(st[0]).get_slice("/", 1), st[1], a._p.get("rings", []).size()])
	a = pressed("restaurant/dishrack_plates")
	check(a._p.get("parts", []).size() == 4, "the dish rack's four plates hop")
	a = pressed("restaurant/kitchentable_A_large_decorated")
	check(a._p.get("parts", []).size() == 7 and a._p.get("boxes", []).size() == 7, "the prep table's seven things get knocked about")
	a = pressed("restaurant/kitchentable_sink_large_decorated")
	check(a._p.get("parts", []).size() == 7 and a._p["parts"].all(func(mi): return (mi as GeometryInstance3D).material_overlay != null), "the washing-up's seven dishes turn filthy")
	for food: String in ["restaurant/food_dinner", "restaurant/food_ingredient_ham_cooked", "restaurant/food_ingredient_ham_trash", "restaurant/table_round_A_decorated"]:
		a = pressed(food)
		var before: int = a._p.get("tris", []).size()
		check(before > 100 and a._p.get("bites", []).size() == 1, "%s: a bite comes out of the food (%d triangles of it)" % [food.get_slice("/", 1), before])
	a = pressed("restaurant/food_dinner")
	var plate_bitten: bool = a._p["tris"].any(func(tr): return (tr["col"] as Color).s < 0.25 and (tr["col"] as Color).v > 0.85)
	check(not plate_bitten, "...and never out of the plate or the bone")
	a = pressed("restaurant/knife")
	check(a._p.get("parts", []).size() == 1 and a._p["parts"][0] != null, "the knife's blade (not its handle) gets bloody")
	for sauce: String in ["restaurant/ketchup", "restaurant/mustard"]:
		a = pressed(sauce)
		check(a._drops != null and a._drop_v.size() > 10 and (a._drop_v[0][0] as Vector3).y > 0.55, "%s squirts from its nozzle" % sauce.get_slice("/", 1))
	a = pressed("restaurant/menu")
	var found_page: Array = a._page(a._p.get("isl", []))
	check(a._p.get("page") is MeshInstance3D and found_page.size() == 5 and (found_page[1] as Vector3).z > 0.8 and (found_page[2] as Vector2).x > 0.2 and (found_page[2] as Vector2).y > 0.35,
			"the menu is scribbled on its page (%s)" % [found_page[2] if found_page.size() > 2 else "none"])
	a = pressed("restaurant/papertowel")
	check(a._p.has("sheet"), "the paper towel unrolls a sheet")
	await frames(3)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
