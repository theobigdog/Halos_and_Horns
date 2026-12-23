# Pulling a big ground block bigger with the mouse on hilly land doesn't stop Creative at every move (audit, Dec 22: 1.4 s
# a move at 200 m): it is drawn roughly while the mouse has it and made properly as it is let go, the same as ever.
# And what the mouse is doing is in the log before anything heavy happens, so a crash says what it was in.
#   godot --headless --fixed-fps 60 -s res://tests/test_ground_pull.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Terrain = preload("res://scripts/terrain.gd")

var main: Node
var ed: Node
var failures := 0


func _initialize() -> void:
	seed(20261222)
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


func _run() -> void:
	await frames(5)
	main.open_editor()
	await frames(5)
	ed = main.editor
	var m := MapData.empty_map("Hills")
	m["size"] = 40.0
	m["terrain"] = Terrain.generate("highlands", 40.0, 7)
	m["pieces"].append_array([
		{"type": "ground", "pos": [2, 0, 1], "rot": [0, 20, 0], "size": [4, 0.3, 4], "look": 0, "grow": 6},
		{"type": "ground", "pos": [-9, 0, 4], "size": [4, 0.3, 4], "look": 0, "edge": 6.0},
		{"type": "ground", "pos": [12, 0, -9], "size": [4, 0.3, 4], "look": 2},
		{"type": "ground", "pos": [3, 0, 8], "size": [4, 0.3, 4], "look": 0, "round": 100},   # (Dec 22: ground_outline.gd)
		{"type": "ground", "pos": [-3, 0, -8], "size": [4, 0.3, 4], "look": 0, "edge": 2.0, "round": 100, "crop": [0, 1, 0, 0]},
		{"type": "block", "pos": [0, 9, 0], "size": [1, 1, 1], "rot": [0, 0, 0], "color": "#888888"}])
	ed.enter(MapData.clean(m))
	await frames(3)
	var first: int = ed.map["pieces"].size() - 6

	var worst := {}
	for n in 4:
		var i: int = first + [0, 1, 3, 4][n]
		var name: String = ["grass, bent over hills", "a block with ragged edges", "a circle of grass", "a ragged circle, one side cropped"][n]
		worst[name] = await _pull(i, name)
	# the edge pulled by its tab, two blocks at once, and Esc
	await _together(first)
	await _diary(first)
	print("[pull] longest move of the mouse: ", worst)
	print("test_ground_pull: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


# A node's place in the piece (names given by the engine have a number that never repeats).
func _place(n: Node, g: Node) -> String:
	var at := PackedStringArray()
	while g != n:
		at.append(str(g.get_index()))
		g = g.get_parent()
	return "/".join(at)


# Everything the renderer is given for a piece: its meshes' corners, and what grows on it.
func _shape(n: Node) -> Array:
	var out := []
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		if g is MeshInstance3D and g.mesh != null:
			for s in g.mesh.get_surface_count():
				var a: Array = g.mesh.surface_get_arrays(s)
				out.append([_place(n, g), g.position, (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array().hex_encode().md5_text(), a[Mesh.ARRAY_VERTEX].size()])
		elif g is MultiMeshInstance3D and g.multimesh != null:
			out.append([g.multimesh.instance_count, g.multimesh.buffer.to_byte_array().hex_encode().md5_text()])
	for c: CollisionShape3D in n.find_children("*", "CollisionShape3D", true, false):
		out.append([c.shape.get_class(), c.position])
	return out


func _same_as_made_new(i: int) -> bool:
	var fresh: Node3D = ed._make_node(ed.piece(i), i)
	var same := str(_shape(ed.nodes[i])) == str(_shape(fresh))
	fresh.free()
	return same


func _pull(i: int, name: String) -> float:
	ed.select(i)
	ed.begin("scale")
	var worst := 0.0
	var worst_at := 0.0
	var wide := 0.0
	for s in 24:
		var t := Time.get_ticks_usec()
		ed.drag_update(Vector3(0, 50, 30), Vector3(0, -1, -0.5).normalized(), ed._drag_mouse + Vector2(60.0 * pow(s + 1, 1.8), 0))
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		wide = float(ed.piece(i)["size"][0])
		print("[pull] %s, %.0f m: %.0f ms" % [name, wide, ms])
		if ms > worst:
			worst = ms
			worst_at = wide
		if s % 6 == 0:
			await process_frame
	check(wide > 150.0, "%s: pulled to %.0f m" % [name, wide])
	check(worst < 500.0, "...no move of the mouse stops the game for long (the longest %.0f ms, at %.0f m)" % [worst, worst_at])
	var t := Time.get_ticks_usec()
	ed._end_drag(true)
	print("[pull] %s let go: %.0f ms" % [name, (Time.get_ticks_usec() - t) / 1000.0])
	check(not ed.nodes[i].has_meta("rough") and _same_as_made_new(i), "...and let go it is just what making it from the map gives")
	ed.undo()
	check(is_equal_approx(float(ed.piece(i)["size"][0]), 4.0) and _same_as_made_new(i), "...one Ctrl+Z takes it back")
	return worst


func _together(first: int) -> void:
	ed.select(first)
	ed.members = [first + 2]
	ed.begin("scale")
	for s in 6:
		ed.drag_update(Vector3(0, 50, 30), Vector3(0, -1, -0.5).normalized(), ed._drag_mouse + Vector2(700.0 * (s + 1), 0))
	check(ed.nodes[first + 2].has_meta("rough"), "two blocks pulled together: the other one is drawn roughly too (%.0f m)" % float(ed.piece(first + 2)["size"][0]))
	ed._end_drag(true)
	check(_same_as_made_new(first) and _same_as_made_new(first + 2), "...and both are made properly at the end")
	ed.undo()
	ed.select(first)
	ed.begin("scale")
	for s in 6:
		ed.drag_update(Vector3(0, 50, 30), Vector3(0, -1, -0.5).normalized(), ed._drag_mouse + Vector2(700.0 * (s + 1), 0))
	ed._end_drag(false)
	check(is_equal_approx(float(ed.piece(first)["size"][0]), 4.0) and _same_as_made_new(first), "Esc in the middle of it puts it back as it was")


func _diary(first: int) -> void:
	var said := []
	ed.select(first)
	for kind in ["move", "scale"]:
		ed.begin(kind)
		said.append(ed._diary_said)
		ed.drag_update(Vector3(0, 50, 30), Vector3(0, -1, -0.5).normalized(), ed._drag_mouse + Vector2(200.0, 0))
		var size := "%.2v" % MapData.vec(ed.piece(first)["size"])
		ed._end_drag(kind == "move")
		said.append(ed._diary_said)
		check(said[-2].begins_with(kind + " begins: ground grass, size (4.00") and said[-1].begins_with(kind + (" lets go" if kind == "move" else " called off")) and said[-1].contains(size),
				"the log says a %s as it begins and as it ends (\"%s\", \"%s\")" % [kind, said[-2], said[-1]])
	ed._diary_mem_at = -1000000
	ed._diary("", true)
	check(absi(ed._diary_free - int(OS.get_memory_info()["free"]) / 1048576) < 2000,
			"...and how much memory is free is the PC's own, not with its page file (%d MB; with it %d MB)" % [ed._diary_free, int(OS.get_memory_info()["available"]) / 1048576])
