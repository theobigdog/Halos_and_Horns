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
	check(kitchen.live and Refined.has("restaurant/plate") and Refined.has("restaurant/wall"), "the rebuilt kitchen set is switched on, walls and all")
	kitchen.live = false
	check(not Refined.has("restaurant/plate"), "...and one switch takes the game back to the KayKit kitchen")
	kitchen.live = true
	var ids: Array = kitchen.BUILDERS.keys()
	check(ids.size() == 142 and ids.all(func(id): return Models.has(id)), "all 142 kitchen pieces have builders, every one a piece in the catalog (%d)" % ids.size())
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
		if tris > (40000 if Models.entry(id)["kind"] != "prop" or PropLib.RETIRED.has(id) else PROP_TRIANGLES):   # (a structure's own budget)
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
	var side_faces := 0
	for c in counter.find_children("*", "MeshInstance3D", true, false):
		var arr := (c as MeshInstance3D).mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var tri: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in range(0, tri.size(), 3):
			var across := (verts[tri[i + 1]] - verts[tri[i]]).cross(verts[tri[i + 2]] - verts[tri[i]])
			if across.length() > 0.2 and absf(across.normalized().x) > 0.999:   # (one of the big triangles its left or right side is made of)
				side_faces += 1
				for k in 3:
					flat = flat and absf(nrm[tri[i + k]].x) > 0.98
	check(flat and side_faces > 0, "a counter's flat sides have flat shading (their own smoothing group; %d triangles looked at)" % side_faces)
	counter.free()

	# ---- E actions ----
	var a = pressed("restaurant/fridge_A")
	check(a._p.get("doors", []).size() == 4 and a._p["doors"].all(func(pv): return pv.position.x > 0.36), "the fridge's two doors (and their handles) swing on their right-hand hinges")
	a = pressed("restaurant/fridge_B")
	check(a._p.get("doors", []).size() == 2, "the one-door fridge has one")
	a = pressed("restaurant/oven")
	check(a._p.has("pivot") and (a._p["pivot"] as Node3D).position.y < 0.4 and (a._p["pivot"] as Node3D).position.z > 0.6, "the oven's door drops open on its bottom edge")
	for st: Array in [["restaurant/stove_multi", 4], ["restaurant/stove_single", 1]]:
		a = pressed(st[0])
		check(a._p.get("rings", []).size() == st[1], "%s lights %d burner(s) (%d)" % [str(st[0]).get_slice("/", 1), st[1], a._p.get("rings", []).size()])
	a = pressed("restaurant/dishrack_plates")
	check(a._p.get("parts", []).size() == 4, "the dish rack's four plates hop")
	# (the decorated prep table and sink are scenery since Dec 6: PropLib.RETIRED)
	for food: String in ["restaurant/food_dinner", "restaurant/food_ingredient_ham_cooked", "restaurant/food_ingredient_ham_trash"]:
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
	# the room itself: openings where the KayKit walls have them, and no heavier than they were
	for wall: Array in [["restaurant/wall_doorway", Vector3(0, 1.0, 0), Vector3(0, 2.2, 0)], ["restaurant/wall_window_open", Vector3(0, 1.5, 0), Vector3(0, 0.5, 0)],
			["restaurant/wall_orderwindow", Vector3(0.8, 1.6, 0), Vector3(1.3, 1.6, 0)]]:
		var faces := Models.faces(wall[0])
		var through := func(at: Vector3) -> bool:   # does a line straight through the wall at `at` hit it?
			for i in range(0, faces.size(), 3):
				if Geometry3D.segment_intersects_triangle(at + Vector3(0, 0, -2), at + Vector3(0, 0, 2), faces[i], faces[i + 1], faces[i + 2]) != null:
					return true
			return false
		check(not through.call(wall[1]) and through.call(wall[2]), "%s: open where it should be, solid beside it" % str(wall[0]).get_slice("/", 1))
	var closed := Models.faces("restaurant/wall_window_closed")
	var pane := false
	for i in range(0, closed.size(), 3):
		if Geometry3D.segment_intersects_triangle(Vector3(0.2, 1.4, -2), Vector3(0.2, 1.4, 2), closed[i], closed[i + 1], closed[i + 2]) != null:
			pane = true
	check(pane, "the shut window has glass in it")
	var wall_n: Node3D = Models.instance("restaurant/wall")
	var floor_n: Node3D = Models.instance("restaurant/floor_kitchen")
	check(wall_n.find_children("*", "MeshInstance3D", true, false).size() == 1 and _tris(wall_n) <= 110 and floor_n.find_children("*", "MeshInstance3D", true, false).size() == 1 and _tris(floor_n) <= 60,
			"a wall and a floor are one mesh each and light (%d and %d triangles)" % [_tris(wall_n), _tris(floor_n)])
	check(is_equal_approx(_box(floor_n).end.y, 0.375), "the floor's top is where the old one's was (%.3f)" % _box(floor_n).end.y)
	wall_n.free()
	floor_n.free()
	await frames(3)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
