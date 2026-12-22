# Ted 3 (Dec 21): the Painting prop. Its choices as map keys (defaults, clamping, what the host keeps), the type each
# painting becomes (the same from the same keys on every screen), that it hangs, its pictures and its triangles. Headless:
#   godot --headless -s res://tests/test_paintings.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const PT = preload("res://scripts/paintings.gd")
const Settle = preload("res://scripts/prop_settle.gd")
const PaletteCats = preload("res://scripts/palette_cats.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# keys: defaults left out, out-of-range clamped, junk dropped, never on other props
	var m := MapData.clean({"pieces": [
		{"type": "prop", "prop": "painting", "pos": [0, 1, 0]},
		{"type": "prop", "prop": "painting", "pos": [1, 1, 0], "canvas": 4, "frame": 5, "picture": 20},
		{"type": "prop", "prop": "painting", "pos": [2, 1, 0], "canvas": 99, "frame": -3, "picture": "x"},
		{"type": "prop", "prop": "barrel", "pos": [3, 0, 0], "canvas": 4, "frame": 2},
	]})
	var ps: Array = m["pieces"].filter(func(p): return p["type"] == "prop")
	check(not ps[0].has("canvas") and not ps[0].has("frame") and not ps[0].has("picture"), "a plain painting keeps no keys")
	check(int(ps[1]["canvas"]) == 4 and int(ps[1]["frame"]) == 5 and int(ps[1]["picture"]) == 20, "chosen keys kept")
	check(int(ps[2]["canvas"]) == PT.SIZES.size() - 1 and int(ps[2].get("frame", PT.DEF_FRAME)) == 0 and not ps[2].has("picture"), "out of range clamped, junk dropped")
	check(not ps[3].has("canvas") and not ps[3].has("frame"), "keys never kept on another prop")
	# the type: the same name from the same keys, registered, hanging, sized by its canvas and frame
	var t0 := PropLib.of_piece(ps[0])
	var t1 := PropLib.of_piece(ps[1])
	check(t0 == "painting" and t1 == "painting=4-5-20", "type names (%s, %s)" % [t0, t1])
	check(PropLib.TYPES.has(t1) and PropLib.of_piece(ps[1].duplicate()) == t1, "registered, and the same again")
	check(PropLib.hangs(t0) and PropLib.hangs(t1) and PropLib.hangs(PropLib.with_fixed(PropLib.scaled(t1, 1.5), false)), "paintings hang (scaled too)")
	check(PropLib.dims(t1).is_equal_approx(PT.outer(4, 5)) and PropLib.dims(t1).x > PropLib.dims(t0).x, "its box is its canvas and frame")
	check(PropLib.base_type(PropLib.with_fixed(PropLib.scaled(t1, 1.5), true)) == t1, "base_type keeps the choices")
	check(not t1 in PropLib.type_names() and "painting" in PropLib.type_names(), "only plain painting in type_names (palette, thumbs, solids)")
	check(not Settle.kind(t1).is_empty(), "the settler gives a variant a shape")
	check("Decorations" in PaletteCats.cats("painting"), "listed under Decorations")
	# every choice builds; every picture loads at 512 px or less; triangles
	var worst := 0
	for f in PT.FRAMES.size():
		for c in PT.SIZES.size():
			var v := PropLib.make_visual(PT.type_of([c, f, (c + f) % PT.PICTURES.size()]))
			var tris := 0
			for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
				tris += mi.mesh.get_faces().size() / 3
			worst = maxi(worst, tris)
			var box := AABB()
			var first := true
			for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
				var b: AABB = (mi.global_transform if mi.is_inside_tree() else _xf(mi)) * mi.mesh.get_aabb()
				box = b if first else box.merge(b)
				first = false
			var want := PT.outer(c, f)
			if box.size.x > want.x + 0.01 or box.size.y > want.y + 0.01 or box.size.z > want.z + 0.006 or box.position.y < -0.01:
				check(false, "frame %d size %d fits its box (%s in %s)" % [f, c, str(box.size), str(want)])
			v.free()
		print("frame %s: up to %d triangles" % [PT.FRAMES[f], worst])
	check(worst < 6000, "triangles at most %d (under 6000)" % worst)
	var big := 0
	for i in PT.PICTURES.size():
		var tex := PT.picture_texture(i)
		if tex == null or tex.get_width() > 512:
			big += 1
	check(big == 0, "all %d pictures load, 512 px at most" % PT.PICTURES.size())
	check(PT.parts().size() == 3 and (PT.parts()[2][1] as Array).size() == PT.PICTURES.size(), "chooser parts")
	await _creative()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


# In Creative: placing one opens the chooser; ticking a size, frame or picture sets that key alone, and the next one placed
# comes the same.
func _creative() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	for f in 5:
		await physics_frame
	main.open_editor()
	for f in 5:
		await physics_frame
	var ed = main.editor
	check(ed != null, "Creative opens")
	if ed == null:
		return
	check(ed._palette_buttons.any(func(e): return e[4] == "prop:painting" and (e[0] as Button).icon != null), "Painting is in the palette, with its picture")
	var i: int = ed.place("prop:painting", Vector3(0, 1.5, 0))
	for f in 3:
		await physics_frame
	check(i >= 0 and ed._style_box.visible and ed._style_btn.visible, "placing a painting opens its chooser")
	check(ed._style_checks.size() == 3 and (ed._style_checks[2] as Array).size() == PT.PICTURES.size(), "...size, frame and a grid of the pictures")
	(ed._style_checks[2][7] as BaseButton).button_pressed = true
	(ed._style_checks[1][4] as BaseButton).button_pressed = true
	(ed._style_checks[0][5] as BaseButton).button_pressed = true
	var p: Dictionary = ed.piece(i)
	check(int(p.get("picture", -1)) == 7 and int(p.get("frame", -1)) == 4 and int(p.get("canvas", -1)) == 5, "ticks set the keys (%s)" % [p])
	check(PropLib.TYPES.has("painting=5-4-7") and (ed._style_checks[2][7] as BaseButton).button_pressed and not (ed._style_checks[2][0] as BaseButton).button_pressed, "...registered, and the tick shows")
	var j: int = ed.place("prop:painting", Vector3(3, 1.5, 0))
	check(int(ed.piece(j).get("picture", -1)) == 7 and int(ed.piece(j).get("canvas", -1)) == 5, "the next painting comes as the last was chosen")
	main.queue_free()


func _xf(n: Node3D) -> Transform3D:
	var x := n.transform
	var p := n.get_parent()
	while p is Node3D:
		x = (p as Node3D).transform * x
		p = p.get_parent()
	return x
